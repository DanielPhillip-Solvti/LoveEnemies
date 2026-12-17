local Combat = require("src.combat")

local Hazards = {}
Hazards.__index = Hazards

local DEFAULT_BOUND = 8192
local SAMPLE_STEP = 8

local WATER_SPRING = 260
local WATER_DAMPING = 3
local WATER_MAX_OFFSET = 100
local WATER_TENSION = 200

local SPLASH_ENTRY_IMPULSE = 80
local SPLASH_ENTRY_VY_SCALE = 0.07
local SPLASH_ENTRY_VY_MAX = 24
local SPLASH_ENTRY_DIP = 2.5
local SPLASH_EXIT_IMPULSE = -50
local SPLASH_EXIT_VY_SCALE = 0.04
local SPLASH_EXIT_VY_MAX = 10
local SPLASH_RIPPLE_RADIUS = 4
local SPLASH_RIPPLE_FALLOFF = 0.30

local WATER_MOTION_THRESHOLD = 140
local WATER_MOTION_IMPULSE_SCALE = 0.012
local WATER_MOTION_IMPULSE_MAX = 6
local WATER_MOTION_REACH = 14

local function clamp(value, lo, hi)
    if value < lo then return lo end
    if value > hi then return hi end
    return value
end

local function numberOr(value, fallback)
    if type(value) == "number" then return value end
    return fallback
end

local function copyPoints(points)
    local out = {}
    for i, p in ipairs(points) do
        out[i] = { x = p.x, y = p.y }
    end
    return out
end

local function pointsValid(points)
    if type(points) ~= "table" or #points < 3 then
        return false
    end
    for _, p in ipairs(points) do
        if type(p) ~= "table" or type(p.x) ~= "number" or type(p.y) ~= "number" then
            return false
        end
    end
    return true
end

Hazards.POINTS_VALID = pointsValid

local SURFACE_SUBDIV = 8

local function catmullRom(p0, p1, p2, p3, t)
    local t2 = t * t
    local t3 = t2 * t
    return 0.5 * (
        2 * p1
        + (-p0 + p2) * t
        + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2
        + (-p0 + 3 * p1 - 3 * p2 + p3) * t3
    )
end

local function smoothSampleFlat(samples)
    local valid = {}
    for _, s in ipairs(samples) do
        if s.valid then
            valid[#valid + 1] = s
        end
    end
    local n = #valid
    local flat = {}
    if n == 0 then
        return flat
    elseif n == 1 then
        flat[1], flat[2] = valid[1].x, valid[1].y
        return flat
    end
    for i = 1, n - 1 do
        local p0 = valid[i > 1 and i - 1 or 1]
        local p1 = valid[i]
        local p2 = valid[i + 1]
        local p3 = valid[i + 2 <= n and i + 2 or n]
        for k = 0, SURFACE_SUBDIV - 1 do
            local t = k / SURFACE_SUBDIV
            flat[#flat + 1] = catmullRom(p0.x, p1.x, p2.x, p3.x, t)
            flat[#flat + 1] = catmullRom(p0.y, p1.y, p2.y, p3.y, t)
        end
    end
    flat[#flat + 1] = valid[n].x
    flat[#flat + 1] = valid[n].y
    return flat
end

function Hazards.normalizeConfig(cfg, worldW, worldH)
    if type(cfg) ~= "table" then
        return nil
    end
    worldW = worldW or DEFAULT_BOUND
    worldH = worldH or DEFAULT_BOUND

    if cfg.kind == "bounce" then
        return {
            kind = "bounce",
            x = clamp(numberOr(cfg.x, worldW * 0.5), 0, worldW),
            y = clamp(numberOr(cfg.y, worldH * 0.5), 0, worldH),
            w = clamp(numberOr(cfg.w, 96), 16, 512),
            h = clamp(numberOr(cfg.h, 16), 8, 128),
            angle = numberOr(cfg.angle, 270) % 360,
            strength = clamp(numberOr(cfg.strength, 900), 100, 2400),
        }
    elseif cfg.kind == "spike" then
        return {
            kind = "spike",
            x = clamp(numberOr(cfg.x, worldW * 0.5), 0, worldW),
            y = clamp(numberOr(cfg.y, worldH * 0.5), 0, worldH),
            w = clamp(numberOr(cfg.w, 64), 16, 512),
            h = clamp(numberOr(cfg.h, 16), 8, 128),
            damage = clamp(numberOr(cfg.damage, 20), 0, 200),
        }
    elseif cfg.kind == "water" then
        local out = {
            kind = "water",
            buoyancy = clamp(numberOr(cfg.buoyancy, 700), 50, 2400),
        }
        if pointsValid(cfg.points) then
            out.points = copyPoints(cfg.points)
            local minX, maxX = math.huge, -math.huge
            local minY, maxY = math.huge, -math.huge
            for _, p in ipairs(out.points) do
                minX = math.min(minX, p.x)
                maxX = math.max(maxX, p.x)
                minY = math.min(minY, p.y)
                maxY = math.max(maxY, p.y)
            end
            out.x = (minX + maxX) * 0.5
            out.y = (minY + maxY) * 0.5
            out.w = maxX - minX
            out.h = maxY - minY
        else
            out.x = clamp(numberOr(cfg.x, worldW * 0.5), 0, worldW)
            out.y = clamp(numberOr(cfg.y, worldH * 0.5), 0, worldH)
            out.w = clamp(numberOr(cfg.w, 192), 24, 640)
            out.h = clamp(numberOr(cfg.h, 96), 24, 400)
        end
        return out
    end

    return nil
end

function Hazards.normalizeList(list, worldW, worldH)
    local out = {}
    for _, cfg in ipairs(list or {}) do
        local norm = Hazards.normalizeConfig(cfg, worldW, worldH)
        if norm then
            out[#out + 1] = norm
        end
    end
    return out
end

function Hazards.defaultConfigs()
    return {}
end

function Hazards.polygonTopAt(points, x)
    local best = nil
    local n = #points
    for i = 1, n do
        local a = points[i]
        local b = points[i % n + 1]
        if (a.x <= x and b.x >= x) or (b.x <= x and a.x >= x) then
            if a.x ~= b.x then
                local t = (x - a.x) / (b.x - a.x)
                local y = a.y + (b.y - a.y) * t
                if best == nil or y < best then
                    best = y
                end
            end
        end
    end
    return best
end

function Hazards.pointInPolygon(points, x, y)
    local inside = false
    local n = #points
    local j = n
    for i = 1, n do
        local xi, yi = points[i].x, points[i].y
        local xj, yj = points[j].x, points[j].y
        if ((yi > y) ~= (yj > y)) and (x < (xj - xi) * (y - yi) / (yj - yi) + xi) then
            inside = not inside
        end
        j = i
    end
    return inside
end

local function buildPolygon(cfg)
    if cfg.kind == "water" and cfg.points and pointsValid(cfg.points) then
        return copyPoints(cfg.points), false
    end
    local x0 = cfg.x - cfg.w * 0.5
    local y0 = cfg.y - cfg.h * 0.5
    local x1 = cfg.x + cfg.w * 0.5
    local y1 = cfg.y + cfg.h * 0.5
    return {
        { x = x0, y = y0 },
        { x = x1, y = y0 },
        { x = x1, y = y1 },
        { x = x0, y = y1 },
    }, true
end

function Hazards.new(configs)
    local self = setmetatable({}, Hazards)
    self.list = {}
    self:setConfigs(configs or {})
    return self
end

function Hazards:setConfigs(configs)
    self.list = {}
    for _, cfg in ipairs(configs or {}) do
        local norm = Hazards.normalizeConfig(cfg)
        if norm then
            norm.polygon, norm.isRect = buildPolygon(norm)
            if norm.kind == "water" then
                norm.samples = self:buildSamples(norm)
                norm.inside = {}
            end
            self.list[#self.list + 1] = norm
        end
    end
end

function Hazards:buildSamples(water)
    local minX, maxX = math.huge, -math.huge
    for _, p in ipairs(water.polygon) do
        minX = math.min(minX, p.x)
        maxX = math.max(maxX, p.x)
    end
    local count = math.max(2, math.floor((maxX - minX) / SAMPLE_STEP) + 1)
    local step = (maxX - minX) / (count - 1)
    local baseY
    if water.isRect then
        baseY = water.y - water.h * 0.5
    end

    local samples = {}
    for i = 1, count do
        local x = minX + (i - 1) * step
        local y = baseY or Hazards.polygonTopAt(water.polygon, x)
        local valid = (y ~= nil)
        samples[i] = {
            x = x,
            baseY = y or (water.y - water.h * 0.5),
            y = y or (water.y - water.h * 0.5),
            vy = 0,
            valid = valid,
        }
    end
    return samples
end

function Hazards:reset()
    for _, h in ipairs(self.list) do
        if h.kind == "water" then
            for _, s in ipairs(h.samples) do
                s.y = s.baseY
                s.vy = 0
            end
            h.inside = {}
        end
    end
end

function Hazards:splashAt(h, actor, entering)
    local idx, best = 1, math.huge
    for i, s in ipairs(h.samples) do
        if s.valid then
            local d = math.abs(s.x - actor.x)
            if d < best then
                best = d
                idx = i
            end
        end
    end
    local center = h.samples[idx]
    if not center or not center.valid then
        return
    end

    local impulse
    if entering then
        impulse = SPLASH_ENTRY_IMPULSE + clamp((actor.vy or 0) * SPLASH_ENTRY_VY_SCALE, 0, SPLASH_ENTRY_VY_MAX)
        center.y = center.y + SPLASH_ENTRY_DIP
    else
        impulse = SPLASH_EXIT_IMPULSE - clamp(-(actor.vy or 0) * SPLASH_EXIT_VY_SCALE, 0, SPLASH_EXIT_VY_MAX)
    end
    center.vy = center.vy + impulse

    for off = -SPLASH_RIPPLE_RADIUS, SPLASH_RIPPLE_RADIUS do
        if off ~= 0 then
            local n = h.samples[idx + off]
            if n and n.valid then
                n.vy = n.vy + impulse * SPLASH_RIPPLE_FALLOFF / math.abs(off)
            end
        end
    end
end

function Hazards:applyWater(actors)
    for _, a in ipairs(actors) do
        a.inWater = false
        a.waterBuoyancy = 0
    end

    for _, h in ipairs(self.list) do
        if h.kind == "water" then
            for _, a in ipairs(actors) do
                if a.alive then
                    local inside = Hazards.pointInPolygon(h.polygon, a.x, a.y)
                    local was = h.inside[a.id] == true
                    if inside then
                        a.inWater = true
                        if h.buoyancy > a.waterBuoyancy then
                            a.waterBuoyancy = h.buoyancy
                        end
                    end
                    if inside and not was then
                        self:splashAt(h, a, true)
                    elseif was and not inside then
                        self:splashAt(h, a, false)
                    elseif inside and math.abs(a.vy or 0) > WATER_MOTION_THRESHOLD then
                        local idx, best = 1, math.huge
                        for i, s in ipairs(h.samples) do
                            if s.valid then
                                local d = math.abs(s.x - a.x)
                                if d < best then best = d; idx = i end
                            end
                        end
                        local s = h.samples[idx]
                        if s and math.abs(s.x - a.x) < WATER_MOTION_REACH then
                            s.vy = s.vy + clamp(a.vy * WATER_MOTION_IMPULSE_SCALE, -WATER_MOTION_IMPULSE_MAX, WATER_MOTION_IMPULSE_MAX)
                        end
                    end
                    h.inside[a.id] = inside or nil
                end
            end
        end
    end
end

function Hazards:isPointInWater(x, y)
    for _, h in ipairs(self.list) do
        if h.kind == "water" and h.polygon and Hazards.pointInPolygon(h.polygon, x, y) then
            return true
        end
    end
    return false
end

function Hazards:applyContacts(actors, combat)
    for _, h in ipairs(self.list) do
        if h.kind == "bounce" or h.kind == "spike" then
            local x0 = h.x - h.w * 0.5
            local x1 = h.x + h.w * 0.5
            local y0 = h.y - h.h * 0.5
            local y1 = h.y + h.h * 0.5
            for _, a in ipairs(actors) do
                if a.alive then
                    local overlaps = (a.x + a.halfW) > x0 and (a.x - a.halfW) < x1
                        and (a.y + a.halfH) > y0 and (a.y - a.halfH) < y1
                    if overlaps then
                        if h.kind == "bounce" then
                            if (a.bounceCooldown or 0) <= 0 then
                                local ang = math.rad(h.angle or 270)
                                a.vx = math.cos(ang) * h.strength
                                a.vy = math.sin(ang) * h.strength
                                a.onGround = false
                                a.onCeiling = false
                                a.standingPlatform = nil
                                a.standingOnOneWay = false
                                a.coyoteTimer = 0
                                a.bounceCooldown = 0.18
                            end
                        elseif (a.hazardCooldown or 0) <= 0 then
                            local nx, ny = a.x - h.x, a.y - h.y
                            local len = math.sqrt(nx * nx + ny * ny)
                            if len < 0.001 then
                                nx, ny = 0, -1
                            else
                                nx, ny = nx / len, ny / len
                            end
                            Combat.applyDamage(a, h.damage, nx, ny, 180)
                            a.hazardCooldown = 0.7
                        end
                    end
                end
            end
        end
    end
end

function Hazards:update(dt)
    for _, h in ipairs(self.list) do
        if h.kind == "water" then
            local samples = h.samples
            local n = #samples
            local accel = {}
            for i = 1, n do
                local s = samples[i]
                if s.valid then
                    local sum, count = 0, 0
                    local l = samples[i - 1]
                    local r = samples[i + 1]
                    if l and l.valid then sum = sum + l.y; count = count + 1 end
                    if r and r.valid then sum = sum + r.y; count = count + 1 end
                    local laplace = 0
                    if count > 0 then
                        laplace = sum / count - s.y
                    end
                    accel[i] = (s.baseY - s.y) * WATER_SPRING + laplace * WATER_TENSION
                end
            end
            for i = 1, n do
                local s = samples[i]
                if s.valid then
                    s.vy = s.vy + (accel[i] - s.vy * WATER_DAMPING) * dt
                    s.y = s.y + s.vy * dt
                    if s.y < s.baseY - WATER_MAX_OFFSET then
                        s.y = s.baseY - WATER_MAX_OFFSET
                        if s.vy < 0 then s.vy = 0 end
                    elseif s.y > s.baseY + WATER_MAX_OFFSET then
                        s.y = s.baseY + WATER_MAX_OFFSET
                        if s.vy > 0 then s.vy = 0 end
                    end
                end
            end
        end
    end
end

function Hazards:toConfigs()
    local out = {}
    for i, h in ipairs(self.list) do
        if h.kind == "bounce" then
            out[i] = {
                kind = "bounce", x = h.x, y = h.y, w = h.w, h = h.h,
                angle = h.angle, strength = h.strength,
            }
        elseif h.kind == "spike" then
            out[i] = {
                kind = "spike", x = h.x, y = h.y, w = h.w, h = h.h,
                damage = h.damage,
            }
        else
            local cfg = {
                kind = "water", x = h.x, y = h.y, w = h.w, h = h.h,
                buoyancy = h.buoyancy,
            }
            if not h.isRect then
                cfg.points = copyPoints(h.polygon)
            end
            out[i] = cfg
        end
    end
    return out
end

local function drawBounce(h)
    local x0 = h.x - h.w * 0.5
    local y0 = h.y - h.h * 0.5

    love.graphics.setColor(0.52, 0.32, 0.10, 1.0)
    love.graphics.rectangle("fill", x0, y0, h.w, h.h)
    love.graphics.setColor(1.0, 0.68, 0.20, 1.0)
    love.graphics.rectangle("line", x0 + 0.5, y0 + 0.5, h.w - 1, h.h - 1)

    local ang = math.rad(h.angle or 270)
    local dx, dy = math.cos(ang), math.sin(ang)
    local len = math.min(34, math.max(14, h.w * 0.35))
    local x1 = h.x + dx * len
    local y1 = h.y + dy * len
    love.graphics.setColor(1.0, 0.92, 0.55, 1.0)
    love.graphics.line(h.x - dx * len * 0.5, h.y - dy * len * 0.5, x1, y1)
    local head = 7
    love.graphics.line(x1, y1, x1 - dx * head - dy * head * 0.7, y1 - dy * head + dx * head * 0.7)
    love.graphics.line(x1, y1, x1 - dx * head + dy * head * 0.7, y1 - dy * head - dx * head * 0.7)
end

local function drawSpike(h)
    local x0 = h.x - h.w * 0.5
    local y0 = h.y - h.h * 0.5
    local y1 = h.y + h.h * 0.5

    love.graphics.setColor(0.16, 0.14, 0.18, 1.0)
    love.graphics.rectangle("fill", x0, y1 - h.h * 0.35, h.w, h.h * 0.35)
    love.graphics.setColor(1.0, 0.45, 0.40, 1.0)
    love.graphics.rectangle("line", x0 + 0.5, y0 + 0.5, h.w - 1, h.h - 1)

    local count = math.max(1, math.floor(h.w / 14))
    local cw = h.w / count
    for i = 0, count - 1 do
        local sx = x0 + i * cw
        love.graphics.setColor(0.82, 0.84, 0.90, 1.0)
        love.graphics.polygon("fill", sx, y1, sx + cw, y1, sx + cw * 0.5, y0)
        love.graphics.setColor(0.52, 0.20, 0.22, 1.0)
        love.graphics.line(sx + cw * 0.5, y0, sx, y1)
    end
end

function Hazards:drawWater(h)
    local smooth = smoothSampleFlat(h.samples)
    if #smooth < 4 then
        return
    end

    local bottomY
    if h.isRect then
        bottomY = h.y + h.h * 0.5
    else
        bottomY = -math.huge
        for _, p in ipairs(h.polygon) do
            bottomY = math.max(bottomY, p.y)
        end
    end

    local poly = {
        smooth[1], bottomY,
        smooth[#smooth - 1], bottomY,
    }
    for i = #smooth - 1, 1, -2 do
        poly[#poly + 1] = smooth[i]
        poly[#poly + 1] = smooth[i + 1]
    end

    love.graphics.setColor(0.12, 0.42, 0.72, 0.38)
    love.graphics.polygon("fill", poly)
    love.graphics.setColor(0.62, 0.95, 1.0, 0.95)
    love.graphics.line(smooth)
end

function Hazards:draw()
    for _, h in ipairs(self.list) do
        if h.kind == "water" then
            self:drawWater(h)
        elseif h.kind == "bounce" then
            drawBounce(h)
        elseif h.kind == "spike" then
            drawSpike(h)
        end
    end
end

return Hazards
