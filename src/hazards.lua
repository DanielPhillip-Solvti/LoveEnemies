local Combat = require("src.combat")
local Collision = require("src.collision")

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

Hazards.CHANNELS = { "A", "B", "C", "D" }
Hazards.CHANNEL_COLORS = {
    A = { 0.98, 0.45, 0.42 },
    B = { 0.44, 0.76, 1.00 },
    C = { 0.42, 0.92, 0.62 },
    D = { 1.00, 0.84, 0.36 },
}
Hazards.TELEGRAPH_TIME = 0.35
Hazards.BOUNCE_TURN_SPEED = 220
Hazards.INTERACT_RANGE = 56
Hazards.ECHO_COOLDOWN = 0.75
Hazards.ATTACK_SWITCH_COOLDOWN = 0.45
Hazards.HEAT_COOLDOWN = 0.7       -- seconds between burns on one actor
Hazards.SHIFTER_WARN = 0.4        -- a shifter shakes this long before it moves
Hazards.FIREBALL_WARN = 0.4       -- embers show this long before a fireball leaps

local CHANNEL_LOOKUP = {}
for _, ch in ipairs(Hazards.CHANNELS) do
    CHANNEL_LOOKUP[ch] = true
end

local function normalizeChannel(value, fallback)
    if type(value) == "string" then
        local up = value:upper()
        if CHANNEL_LOOKUP[up] then
            return up
        end
        if value == "" then
            return ""
        end
    end
    return fallback or ""
end

local function normalizeAngle(value, fallback)
    local base = (type(value) == "number") and value or (fallback or 0)
    local a = base % 360
    if a < 0 then a = a + 360 end
    return a
end

local function rotateToward(current, target, maxStep)
    current = normalizeAngle(current, 0)
    target = normalizeAngle(target, 0)
    local diff = ((target - current + 180) % 360) - 180
    if math.abs(diff) <= maxStep then
        return target
    end
    local nextAngle = current + (diff > 0 and maxStep or -maxStep)
    nextAngle = nextAngle % 360
    if nextAngle < 0 then nextAngle = nextAngle + 360 end
    return nextAngle
end

local function channelColor(h)
    local c = Hazards.CHANNEL_COLORS[h.channel]
    return c or { 0.75, 0.78, 0.85 }
end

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
        local angle = normalizeAngle(cfg.angle, 270)
        return {
            kind = "bounce",
            x = clamp(numberOr(cfg.x, worldW * 0.5), 0, worldW),
            y = clamp(numberOr(cfg.y, worldH * 0.5), 0, worldH),
            w = clamp(numberOr(cfg.w, 96), 16, 512),
            h = clamp(numberOr(cfg.h, 16), 8, 128),
            angle = angle,
            redirectAngle = normalizeAngle(cfg.redirectAngle, angle),
            strength = clamp(numberOr(cfg.strength, 900), 100, 2400),
            channel = normalizeChannel(cfg.channel, ""),
        }
    elseif cfg.kind == "spike" then
        return {
            kind = "spike",
            x = clamp(numberOr(cfg.x, worldW * 0.5), 0, worldW),
            y = clamp(numberOr(cfg.y, worldH * 0.5), 0, worldH),
            w = clamp(numberOr(cfg.w, 64), 16, 512),
            h = clamp(numberOr(cfg.h, 16), 8, 128),
            damage = clamp(numberOr(cfg.damage, 20), 0, 200),
            channel = normalizeChannel(cfg.channel, ""),
        }
    elseif cfg.kind == "net" then
        return {
            kind = "net",
            x = clamp(numberOr(cfg.x, worldW * 0.5), 0, worldW),
            y = clamp(numberOr(cfg.y, worldH * 0.5), 0, worldH),
            w = clamp(numberOr(cfg.w, 80), 24, 512),
            h = clamp(numberOr(cfg.h, 64), 24, 256),
            channel = normalizeChannel(cfg.channel, "A"),
        }
    elseif cfg.kind == "gate" then
        return {
            kind = "gate",
            x = clamp(numberOr(cfg.x, worldW * 0.5), 0, worldW),
            y = clamp(numberOr(cfg.y, worldH * 0.5), 0, worldH),
            w = clamp(numberOr(cfg.w, 32), 8, 512),
            h = clamp(numberOr(cfg.h, 96), 8, 512),
            channel = normalizeChannel(cfg.channel, "A"),
            invert = cfg.invert == true or cfg.mode == "inverted",
        }
    elseif cfg.kind == "lever" or cfg.kind == "plate" or cfg.kind == "echo_sensor" or cfg.kind == "attack_switch" then
        local dw, dh = 28, 36
        if cfg.kind == "plate" then
            dw, dh = 64, 12
        elseif cfg.kind == "echo_sensor" then
            dw, dh = 28, 28
        elseif cfg.kind == "attack_switch" then
            dw, dh = 28, 28
        end
        return {
            kind = cfg.kind,
            x = clamp(numberOr(cfg.x, worldW * 0.5), 0, worldW),
            y = clamp(numberOr(cfg.y, worldH * 0.5), 0, worldH),
            w = clamp(numberOr(cfg.w, dw), 8, 256),
            h = clamp(numberOr(cfg.h, dh), 8, 256),
            channel = normalizeChannel(cfg.channel, "A"),
            pulse = clamp(numberOr(cfg.pulse, 0), 0, 30),
        }
    elseif cfg.kind == "lava" then
        return {
            kind = "lava",
            x = clamp(numberOr(cfg.x, worldW * 0.5), 0, worldW),
            y = clamp(numberOr(cfg.y, worldH * 0.5), 0, worldH),
            w = clamp(numberOr(cfg.w, 128), 16, 2048),
            h = clamp(numberOr(cfg.h, 32), 8, 512),
            damage = clamp(numberOr(cfg.damage, 15), 0, 200),
            launch = clamp(numberOr(cfg.launch, 560), 0, 1200),
        }
    elseif cfg.kind == "fireball" then
        local flight = clamp(numberOr(cfg.flight, 1.2), 0.3, 6)
        return {
            kind = "fireball", -- leaps `rise` px up from (x, y) and back once per period
            x = clamp(numberOr(cfg.x, worldW * 0.5), 0, worldW),
            y = clamp(numberOr(cfg.y, worldH * 0.5), 0, worldH),
            w = clamp(numberOr(cfg.w, 24), 8, 128),
            h = clamp(numberOr(cfg.h, 24), 8, 128),
            rise = clamp(numberOr(cfg.rise, 180), 16, 800),
            flight = flight,
            period = math.max(flight, clamp(numberOr(cfg.period, 2.4), 0.3, 20)),
            phase = clamp(numberOr(cfg.phase, 0), 0, 1),
            damage = clamp(numberOr(cfg.damage, 15), 0, 200),
        }
    elseif cfg.kind == "shifter" then
        return {
            kind = "shifter", -- solid block that moves by (dx, dy) once the player passes triggerX
            x = clamp(numberOr(cfg.x, worldW * 0.5), 0, worldW),
            y = clamp(numberOr(cfg.y, worldH * 0.5), 0, worldH),
            w = clamp(numberOr(cfg.w, 64), 8, 1024),
            h = clamp(numberOr(cfg.h, 64), 8, 1024),
            dx = clamp(numberOr(cfg.dx, 0), -2048, 2048),
            dy = clamp(numberOr(cfg.dy, 0), -2048, 2048),
            time = clamp(numberOr(cfg.time, 0.6), 0.05, 20),
            triggerX = clamp(numberOr(cfg.triggerX, 0), 0, worldW),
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
            elseif norm.kind == "net" then
                norm.held = {}
            end
            if norm.kind == "shifter" then
                norm.homeX, norm.homeY = norm.x, norm.y
            end
            norm.id = #self.list + 1
            self.list[#self.list + 1] = norm
        end
    end
    self.latched = {}
    self.plateAny = {}
    self.pulseTimer = {}
    self.channelOn = {}
    self.lastActors = nil
    self.geometryChanged = false
    self:reset()
end

function Hazards:isActuator(kind)
    return kind == "bounce" or kind == "spike" or kind == "gate" or kind == "net"
end

function Hazards:getChannelActive(h)
    if not h.channel or h.channel == "" then
        return true
    end
    return self.channelOn[h.channel] == true
end

function Hazards:rectOf(h, pad)
    pad = pad or 0
    return h.x - h.w * 0.5 - pad, h.y - h.h * 0.5 - pad,
        h.x + h.w * 0.5 + pad, h.y + h.h * 0.5 + pad
end

function Hazards:rectOverlapsActors(h, pad)
    local x0, y0, x1, y1 = self:rectOf(h, pad or 1)
    for _, a in ipairs(self.lastActors or {}) do
        if a.alive and (a.x + a.halfW) > x0 and (a.x - a.halfW) < x1
           and (a.y + a.halfH) > y0 and (a.y - a.halfH) < y1 then
            return true
        end
    end
    return false
end

function Hazards:refreshChannels()
    local prev = self.channelOn or {}
    local nextOn = {}
    for _, ch in ipairs(Hazards.CHANNELS) do
        nextOn[ch] = (self.latched[ch] == true)
            or (self.plateAny[ch] == true)
            or ((self.pulseTimer and self.pulseTimer[ch] or 0) > 0)
    end
    self.channelOn = nextOn
    for _, h in ipairs(self.list) do
        if h.kind == "gate" then
            local active = false
            if h.channel ~= "" then
                active = nextOn[h.channel] == true
            end
            local desiredOpen = h.invert and (not active) or ((not h.invert) and active)
            if h.open and not desiredOpen and self:rectOverlapsActors(h, 1) then
                -- Never crush an actor: refuse to close while someone is inside.
                desiredOpen = true
            end
            if h.open ~= desiredOpen then
                h.open = desiredOpen
                self.geometryChanged = true
            end
        end
    end
    for _, h in ipairs(self.list) do
        if h.kind == "net" then
            local active = (h.channel ~= "") and (nextOn[h.channel] == true)
            if not active and h.held then
                for id, actor in pairs(h.held) do
                    if actor.capturedNet == h.id then
                        actor.captured = false
                        actor.capturedNet = nil
                        actor.vx = 0
                        actor.vy = 0
                    end
                    h.held[id] = nil
                end
            end
        end
    end
    if prev ~= nextOn then
        for _, h in ipairs(self.list) do
            if h.kind == "lever" and h.channel ~= "" then
                h.latchedVisual = self.latched[h.channel] == true or (self.pulseTimer and (self.pulseTimer[h.channel] or 0) > 0)
            elseif (h.kind == "echo_sensor" or h.kind == "attack_switch") and h.channel ~= "" then
                h.latchedVisual = self.latched[h.channel] == true or (self.pulseTimer and (self.pulseTimer[h.channel] or 0) > 0)
            end
        end
    end
end

function Hazards:toggleChannel(ch)
    if not CHANNEL_LOOKUP[ch] then
        return
    end
    self.latched[ch] = not self.latched[ch]
    self:refreshChannels()
end

function Hazards:setChannelPulse(ch, seconds)
    if not CHANNEL_LOOKUP[ch] or not seconds or seconds <= 0 then
        return
    end
    self.pulseTimer = self.pulseTimer or {}
    self.pulseTimer[ch] = math.max(self.pulseTimer[ch] or 0, seconds)
    self:refreshChannels()
end

function Hazards:syncSolids(tilemap)
    if not tilemap then
        return
    end
    local solids = {}
    for _, h in ipairs(self.list) do
        if h.kind == "gate" and not h.open then
            local x0, y0, x1, y1 = self:rectOf(h)
            solids[#solids + 1] = { x1 = x0, y1 = y0, x2 = x1, y2 = y1, gate = h }
        elseif h.kind == "shifter" then
            local x0, y0, x1, y1 = self:rectOf(h)
            solids[#solids + 1] = { x1 = x0, y1 = y0, x2 = x1, y2 = y1 }
        end
    end
    tilemap.dynamicSolids = solids
    self.tilemap = tilemap
end

---------------------------------------------------------------------------
-- Lava, fireballs and shifters (chase levels)

-- Centre of a fireball at time t, or nil while it is down. A pure function of
-- time, so its rhythm can be learned (and predicted by the autoplayer).
function Hazards.fireballAt(h, t)
    local s = ((t / h.period + h.phase) % 1) * h.period / h.flight
    if s >= 1 then
        return nil
    end
    return h.x, h.y - 4 * h.rise * s * (1 - s)
end

-- The lava or fireball touching this actor, if any.
function Hazards:heatTouching(a)
    for _, h in ipairs(self.list) do
        if h.kind == "lava" then
            if Collision.aabbOverlap(a.x, a.y, a.halfW, a.halfH, h.x, h.y, h.w * 0.5, h.h * 0.5) then
                return h
            end
        elseif h.kind == "fireball" and math.abs(h.x - a.x) < a.halfW + h.w then
            local x, y = Hazards.fireballAt(h, self.time)
            -- Slightly smaller than drawn: near misses should feel earned.
            if x and Collision.aabbOverlap(a.x, a.y, a.halfW, a.halfH, x, y, h.w * 0.4, h.h * 0.4) then
                return h
            end
        end
    end
    return nil
end

-- True where lava, spikes, a bounce pad or the path a shifter sweeps overlaps the box.
function Hazards:isHotOrMoving(x, y, halfW, halfH)
    for _, h in ipairs(self.list) do
        if h.kind == "lava" or h.kind == "spike" or h.kind == "bounce" then
            if Collision.aabbOverlap(x, y, halfW, halfH, h.x, h.y, h.w * 0.5, h.h * 0.5) then
                return true
            end
        elseif h.kind == "shifter" then
            if Collision.aabbOverlap(x, y, halfW, halfH, h.homeX + h.dx * 0.5, h.homeY + h.dy * 0.5,
                (h.w + math.abs(h.dx)) * 0.5, (h.h + math.abs(h.dy)) * 0.5) then
                return true
            end
        end
    end
    return false
end

function Hazards:applyHeat(actors)
    for _, a in ipairs(actors) do
        local h = a.alive and not a.captured and self:heatTouching(a)
        if h then
            if (a.hazardCooldown or 0) <= 0 then
                a.hazardCooldown = Hazards.HEAT_COOLDOWN
                Combat.applyDamage(a, h.damage, 0, -1, 0)
            end
            if h.kind == "lava" and a.alive then
                -- Thrown back out with the air jump restored: a fall costs time.
                a.vy = -h.launch
                a.onGround = false
                a.standingPlatform = nil
                a.coyoteTimer = 0
                a.airJumpsLeft = a.movement.maxAirJumps or 0
            end
        end
    end
end

-- Move one shifter by (mx, my), carrying riders and pushing bodies aside.
-- Returns false, with everything put back, if that would crush someone.
function Hazards:moveShifter(h, mx, my, bodies)
    local x0, y0, x1 = self:rectOf(h)
    local moved = {}
    h.x, h.y = h.x + mx, h.y + my
    local nx0, ny0, nx1, ny1 = self:rectOf(h)
    self:syncSolids(self.tilemap)
    for _, a in ipairs(bodies) do
        local left, right = a.x - a.halfW, a.x + a.halfW
        local bottom = a.y + a.halfH
        local ax, ay = a.x, a.y
        if right > x0 and left < x1 and bottom <= y0 + 3 and bottom > ny0 - 3 and (a.vy or 0) >= 0 then
            ax, ay = a.x + mx, ny0 - a.halfH -- riding on top
        elseif right > nx0 and left < nx1 and bottom > ny0 and a.y - a.halfH < ny1 then
            if bottom <= y0 + 3 then
                ay = ny0 - a.halfH
            elseif mx > 0 then
                ax = nx1 + a.halfW
            elseif mx < 0 then
                ax = nx0 - a.halfW
            elseif my > 0 then
                ay = ny1 + a.halfH
            end
        end
        if ax ~= a.x or ay ~= a.y then
            moved[#moved + 1] = { a, a.x, a.y }
            a.x, a.y = ax, ay
            if Collision.overlapsSolid(self.tilemap, ax, ay, a.halfW - 0.5, a.halfH - 0.5) then
                for _, m in ipairs(moved) do
                    m[1].x, m[1].y = m[2], m[3]
                end
                h.x, h.y = h.x - mx, h.y - my
                self:syncSolids(self.tilemap)
                return false
            end
        end
    end
    return true
end

function Hazards:updateShifters(dt)
    if not self.tilemap then
        return
    end
    local bodies
    for _, h in ipairs(self.list) do
        if h.kind == "shifter" and h.progress < 1 then
            if not bodies then
                bodies = {}
                for _, a in ipairs(self.lastActors or {}) do
                    if a.alive then
                        bodies[#bodies + 1] = a
                    end
                end
                bodies[#bodies + 1] = self.looseBody
            end
            if not h.warn then
                for _, a in ipairs(bodies) do
                    if a.team == "player" and a.x >= h.triggerX then
                        h.warn = Hazards.SHIFTER_WARN
                    end
                end
            elseif h.warn > 0 then
                h.warn = h.warn - dt
            else
                local step = math.min(1 - h.progress, dt / h.time)
                if self:moveShifter(h, h.dx * step, h.dy * step, bodies) then
                    h.progress = h.progress + step
                end
            end
        end
    end
end

-- Gate solids (same shape/order as syncSolids) for a hypothetical channel
-- state, ignoring the never-crush refusal. Used to pre-bake nav graphs for the
-- gate layouts one channel flip away.
function Hazards:predictGateSolids(channelOn)
    local solids = {}
    for _, h in ipairs(self.list) do
        if h.kind == "gate" then
            local active = h.channel ~= "" and channelOn[h.channel] == true
            local open = h.invert and (not active) or ((not h.invert) and active)
            if not open then
                local x0, y0, x1, y1 = self:rectOf(h)
                solids[#solids + 1] = { x1 = x0, y1 = y0, x2 = x1, y2 = y1, gate = h }
            end
        end
    end
    return solids
end

-- Channels that drive at least one gate (flipping any other channel never
-- changes nav geometry).
function Hazards:gateChannels()
    local seen, out = {}, {}
    for _, h in ipairs(self.list) do
        if h.kind == "gate" and h.channel ~= "" and not seen[h.channel] then
            seen[h.channel] = true
            out[#out + 1] = h.channel
        end
    end
    return out
end

function Hazards:consumeGeometryChanged()
    local changed = self.geometryChanged
    self.geometryChanged = false
    return changed
end

function Hazards:findNearbyLever(actor)
    if not actor or not actor.alive then
        return nil
    end
    local best, bestD = nil, Hazards.INTERACT_RANGE
    for _, h in ipairs(self.list) do
        if h.kind == "lever" and h.channel ~= "" then
            local x0, y0, x1, y1 = self:rectOf(h)
            local px = clamp(actor.x, x0, x1)
            local py = clamp(actor.y, y0, y1)
            local dx, dy = actor.x - px, actor.y - py
            local d = math.sqrt(dx * dx + dy * dy)
            if d <= bestD then
                bestD = d
                best = h
            end
        end
    end
    return best
end

function Hazards:interact(actor)
    local lever = self:findNearbyLever(actor)
    if not lever then
        return nil
    end
    if (lever.pulse or 0) > 0 then
        self:setChannelPulse(lever.channel, lever.pulse)
    else
        self:toggleChannel(lever.channel)
    end
    lever.flash = 0.25
    return lever
end

function Hazards:triggerEchoFront(cx, cy, radius, prevRadius)
    local count = 0
    local prevR = prevRadius or 0
    for _, h in ipairs(self.list) do
        if h.kind == "echo_sensor" and h.channel ~= "" and (h.cooldown or 0) <= 0 then
            local dx, dy = h.x - cx, h.y - cy
            local d = math.sqrt(dx * dx + dy * dy)
            local crossed = (d <= radius) and (d > prevR or (d <= 0.001 and prevR <= 0.001))
            if crossed then
                if (h.pulse or 0) > 0 then
                    self.pulseTimer = self.pulseTimer or {}
                    self.pulseTimer[h.channel] = math.max(self.pulseTimer[h.channel] or 0, h.pulse)
                else
                    self.latched[h.channel] = not self.latched[h.channel]
                end
                h.cooldown = Hazards.ECHO_COOLDOWN
                h.flash = 0.35
                count = count + 1
            end
        end
    end
    if count > 0 then
        self:refreshChannels()
    end
    return count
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
    self.latched = {}
    self.plateAny = {}
    self.pulseTimer = {}
    self.channelOn = {}
    self.lastActors = nil
    self.looseBody = nil
    self.time = 0
    for _, h in ipairs(self.list) do
        if h.kind == "net" and h.held then
            for _, actor in pairs(h.held) do
                if actor.capturedNet == h.id then
                    actor.captured = false
                    actor.capturedNet = nil
                end
            end
            h.held = {}
        end
    end
    for _, ch in ipairs(Hazards.CHANNELS) do
        self.channelOn[ch] = false
        self.pulseTimer[ch] = 0
    end
    for _, h in ipairs(self.list) do
        h.cooldown = 0
        h.flash = 0
        if h.kind == "water" then
            for _, s in ipairs(h.samples) do
                s.y = s.baseY
                s.vy = 0
            end
            h.inside = {}
        elseif h.kind == "shifter" then
            h.x, h.y = h.homeX, h.homeY
            h.progress = 0
            h.warn = nil
        elseif h.kind == "bounce" then
            h.curAngle = normalizeAngle(h.angle, 270)
        elseif h.kind == "spike" then
            h.armedTimer = (h.channel == "") and Hazards.TELEGRAPH_TIME or 0
        elseif h.kind == "gate" then
            h.open = false
        elseif h.kind == "plate" then
            h.pressed = false
        elseif h.kind == "net" then
            h.held = {}
        elseif h.kind == "lever" then
            h.latchedVisual = false
        end
    end
    -- Keep the current geometry flag clear on a full reset; callers rebuild nav.
    self:refreshChannels()
    self.geometryChanged = false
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

function Hazards:applyAttackContacts(combat)
    if not combat then
        return
    end
    for _, h in ipairs(self.list) do
        if h.kind == "attack_switch" and h.channel ~= "" and (h.cooldown or 0) <= 0 then
            local x0, y0, x1, y1 = self:rectOf(h, 2)
            local hit = false
            for _, p in ipairs(combat.projectiles or {}) do
                if p.alive and p.team == "player"
                   and (p.x + p.radius) > x0 and (p.x - p.radius) < x1
                   and (p.y + p.radius) > y0 and (p.y - p.radius) < y1 then
                    p.alive = false
                    hit = true
                    break
                end
            end
            if not hit then
                for _, sw in ipairs(combat.meleeSwings or {}) do
                    if sw.alive and sw.team == "player"
                       and (sw.x + sw.halfW) > x0 and (sw.x - sw.halfW) < x1
                       and (sw.y + sw.halfH) > y0 and (sw.y - sw.halfH) < y1 then
                        sw.hitDevices = sw.hitDevices or {}
                        if not sw.hitDevices[h.id] then
                            sw.hitDevices[h.id] = true
                            hit = true
                        end
                    end
                end
            end
            if hit then
                if (h.pulse or 0) > 0 then
                    self:setChannelPulse(h.channel, h.pulse)
                else
                    self:toggleChannel(h.channel)
                end
                h.cooldown = Hazards.ATTACK_SWITCH_COOLDOWN
                h.flash = 0.3
            end
        end
    end
end

function Hazards:captureNets(actors)
    for _, h in ipairs(self.list) do
        if h.kind == "net" and self:getChannelActive(h) then
            local x0, y0, x1, y1 = self:rectOf(h, 1)
            h.held = h.held or {}
            for _, a in ipairs(actors) do
                if a.alive and a.team == "enemy" and not a.capturedNet and not a.netProof
                   and (a.x + a.halfW) > x0 and (a.x - a.halfW) < x1
                   and (a.y + a.halfH) > y0 and (a.y - a.halfH) < y1 then
                    a.captured = true
                    a.capturedNet = h.id
                    a.vx = 0
                    a.vy = 0
                    a.onGround = false
                    a.coyoteTimer = 0
                    a.standingPlatform = nil
                    a.standingOnOneWay = false
                    h.held[a.id] = a
                    h.flash = 0.35
                    if a.onDamaged then
                        a.onDamaged(a, 0, 0, 0, 0)
                    end
                end
            end
        end
    end
end

function Hazards:applyContacts(actors, combat)
    actors = actors or {}
    self.lastActors = actors

    -- Pressure plates: momentary channel input while any living actor stands on them.
    local plateAny = {}
    for _, h in ipairs(self.list) do
        if h.kind == "plate" then
            local x0, y0, x1, y1 = self:rectOf(h, 1)
            local pressed = false
            for _, a in ipairs(actors) do
                if a.alive
                   and (a.x + a.halfW) > x0 and (a.x - a.halfW) < x1
                   and (a.y + a.halfH) > y0 and (a.y - a.halfH) < y1 then
                    pressed = true
                    break
                end
            end
            h.pressed = pressed
            if pressed and h.channel ~= "" then
                plateAny[h.channel] = true
                if (h.pulse or 0) > 0 then
                    self.pulseTimer = self.pulseTimer or {}
                    self.pulseTimer[h.channel] = math.max(self.pulseTimer[h.channel] or 0, h.pulse)
                end
            end
        end
    end
    self.plateAny = plateAny
    self:refreshChannels()
    self:captureNets(actors)

    self:applyAttackContacts(combat)
    self:applyHeat(actors)

    for _, h in ipairs(self.list) do
        if h.kind == "bounce" or h.kind == "spike" then
            local x0 = h.x - h.w * 0.5
            local x1 = h.x + h.w * 0.5
            local y0 = h.y - h.h * 0.5
            local y1 = h.y + h.h * 0.5
            local active = self:getChannelActive(h)
            local angle = h.angle or 270
            if h.kind == "bounce" and h.channel ~= "" then
                angle = h.curAngle or h.angle or 270
            end
            local harmlessSpike = h.kind == "spike" and h.channel ~= ""
                and not (active and (h.armedTimer or 0) >= Hazards.TELEGRAPH_TIME)
            if h.kind == "bounce" and not active then
                harmlessSpike = true
            end
            if not harmlessSpike then
                for _, a in ipairs(actors) do
                    if a.alive and not a.captured then
                        local overlaps = (a.x + a.halfW) > x0 and (a.x - a.halfW) < x1
                            and (a.y + a.halfH) > y0 and (a.y - a.halfH) < y1
                        if overlaps then
                            if h.kind == "bounce" then
                                if (a.bounceCooldown or 0) <= 0 then
                                    local ang = math.rad(angle)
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
end

function Hazards:update(dt)
    self.time = self.time + dt
    self:updateShifters(dt)
    local pulseExpired = false
    for _, ch in ipairs(Hazards.CHANNELS) do
        local t = (self.pulseTimer and self.pulseTimer[ch]) or 0
        if t > 0 then
            local nt = math.max(0, t - dt)
            self.pulseTimer[ch] = nt
            if nt <= 0 then
                pulseExpired = true
            end
        end
    end
    if pulseExpired then
        self:refreshChannels()
    end
    for _, h in ipairs(self.list) do
        if h.cooldown and h.cooldown > 0 then
            h.cooldown = math.max(0, h.cooldown - dt)
        end
        if h.flash and h.flash > 0 then
            h.flash = math.max(0, h.flash - dt)
        end
        if h.kind == "spike" then
            if h.channel == "" then
                h.armedTimer = Hazards.TELEGRAPH_TIME
            elseif self.channelOn[h.channel] then
                h.armedTimer = math.min(Hazards.TELEGRAPH_TIME, (h.armedTimer or 0) + dt)
            else
                h.armedTimer = 0
            end
        elseif h.kind == "bounce" then
            local target = h.angle or 270
            if h.channel ~= "" and self.channelOn[h.channel] then
                target = h.redirectAngle or h.angle or 270
            end
            h.curAngle = rotateToward(h.curAngle or h.angle or 270, target, Hazards.BOUNCE_TURN_SPEED * dt)
        elseif h.kind == "water" then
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
                angle = h.angle, redirectAngle = h.redirectAngle,
                strength = h.strength, channel = h.channel,
            }
        elseif h.kind == "spike" then
            out[i] = {
                kind = "spike", x = h.x, y = h.y, w = h.w, h = h.h,
                damage = h.damage, channel = h.channel,
            }
        elseif h.kind == "water" then
            local cfg = {
                kind = "water", x = h.x, y = h.y, w = h.w, h = h.h,
                buoyancy = h.buoyancy,
            }
            if not h.isRect then
                cfg.points = copyPoints(h.polygon)
            end
            out[i] = cfg
        elseif h.kind == "gate" then
            out[i] = {
                kind = "gate", x = h.x, y = h.y, w = h.w, h = h.h,
                channel = h.channel, invert = h.invert == true,
            }
        elseif h.kind == "lava" then
            out[i] = { kind = "lava", x = h.x, y = h.y, w = h.w, h = h.h, damage = h.damage, launch = h.launch }
        elseif h.kind == "fireball" then
            out[i] = {
                kind = "fireball", x = h.x, y = h.y, w = h.w, h = h.h, rise = h.rise,
                flight = h.flight, period = h.period, phase = h.phase, damage = h.damage,
            }
        elseif h.kind == "shifter" then
            out[i] = {
                kind = "shifter", x = h.homeX, y = h.homeY, w = h.w, h = h.h,
                dx = h.dx, dy = h.dy, time = h.time, triggerX = h.triggerX,
            }
        elseif h.kind == "net" then
            out[i] = {
                kind = "net", x = h.x, y = h.y, w = h.w, h = h.h,
                channel = h.channel,
            }
        else
            local cfg = {
                kind = h.kind, x = h.x, y = h.y, w = h.w, h = h.h,
                channel = h.channel,
            }
            if h.pulse and h.pulse > 0 then
                cfg.pulse = h.pulse
            end
            out[i] = cfg
        end
    end
    return out
end

local function drawChannelBadge(h, cx, cy, active)
    if not h.channel or h.channel == "" then
        return
    end
    local c = channelColor(h)
    love.graphics.setColor(0.05, 0.06, 0.09, 0.85)
    love.graphics.circle("fill", cx, cy, 8)
    love.graphics.setColor(c[1], c[2], c[3], active and 1.0 or 0.55)
    love.graphics.setLineWidth(2)
    love.graphics.circle("line", cx, cy, 8)
    love.graphics.setLineWidth(1)
    love.graphics.setColor(c[1], c[2], c[3], active and 1.0 or 0.75)
    love.graphics.printf(h.channel, cx - 8, cy - 6, 16, "center")
end

local function drawArrow(x, y, angleDeg, len, color)
    local ang = math.rad(angleDeg or 270)
    local dx, dy = math.cos(ang), math.sin(ang)
    local x1 = x + dx * len
    local y1 = y + dy * len
    love.graphics.setColor(color[1], color[2], color[3], 1.0)
    love.graphics.line(x - dx * len * 0.5, y - dy * len * 0.5, x1, y1)
    local head = 7
    love.graphics.line(x1, y1, x1 - dx * head - dy * head * 0.7, y1 - dy * head + dx * head * 0.7)
    love.graphics.line(x1, y1, x1 - dx * head + dy * head * 0.7, y1 - dy * head - dx * head * 0.7)
end

local function drawBounce(h, active)
    local x0 = h.x - h.w * 0.5
    local y0 = h.y - h.h * 0.5
    local angle = (h.channel ~= "" and (h.curAngle or h.angle)) or h.angle or 270
    local dim = (h.channel ~= "" and not active) and 0.35 or 1.0

    love.graphics.setColor(0.52, 0.32, 0.10, dim)
    love.graphics.rectangle("fill", x0, y0, h.w, h.h)
    love.graphics.setColor(1.0, 0.68, 0.20, dim)
    love.graphics.rectangle("line", x0 + 0.5, y0 + 0.5, h.w - 1, h.h - 1)

    local len = math.min(34, math.max(14, h.w * 0.35))
    drawArrow(h.x, h.y, angle, len, active and { 1.0, 0.92, 0.55 } or { 0.55, 0.50, 0.42 })
    if h.channel ~= "" and active and math.abs(normalizeAngle((h.redirectAngle or 270) - angle, 0)) > 1 then
        -- Faint ghost arrow hinting at the redirect target.
        local ra = math.rad(h.redirectAngle or 270)
        love.graphics.setColor(1.0, 0.85, 0.45, 0.28)
        love.graphics.setLineWidth(1)
        love.graphics.line(h.x, h.y, h.x + math.cos(ra) * len, h.y + math.sin(ra) * len)
    end
    drawChannelBadge(h, x0 + 8, y0 - 8, active)
end

local function drawSpike(h, selfRef)
    local x0 = h.x - h.w * 0.5
    local y0 = h.y - h.h * 0.5
    local y1 = h.y + h.h * 0.5
    local active = selfRef:getChannelActive(h)
    local ext = 0
    if h.channel == "" then
        ext = 1
    elseif active then
        ext = math.min(1, (h.armedTimer or 0) / Hazards.TELEGRAPH_TIME)
    end
    local telegraph = h.channel ~= "" and active and ext < 1

    love.graphics.setColor(0.16, 0.14, 0.18, 1.0)
    love.graphics.rectangle("fill", x0, y1 - h.h * 0.35, h.w, h.h * 0.35)
    local border = telegraph and { 1.0, 0.82, 0.35 } or { 1.0, 0.45, 0.40 }
    if ext <= 0.01 then
        border = { 0.48, 0.52, 0.60 }
    end
    love.graphics.setColor(border[1], border[2], border[3], ext <= 0.01 and 0.55 or 1.0)
    love.graphics.rectangle("line", x0 + 0.5, y0 + 0.5, h.w - 1, h.h - 1)

    local count = math.max(1, math.floor(h.w / 14))
    local cw = h.w / count
    for i = 0, count - 1 do
        local sx = x0 + i * cw
        if ext > 0.01 then
            local tipY = y1 - (h.h * 0.92) * ext
            love.graphics.setColor(0.82, 0.84, 0.90, 0.55 + 0.45 * ext)
            love.graphics.polygon("fill", sx, y1, sx + cw, y1, sx + cw * 0.5, tipY)
            love.graphics.setColor(0.52, 0.20, 0.22, 1.0)
            love.graphics.line(sx + cw * 0.5, tipY, sx, y1)
        else
            love.graphics.setColor(0.42, 0.45, 0.52, 0.8)
            love.graphics.rectangle("fill", sx + 2, y1 - 3, cw - 4, 3)
        end
    end
    if telegraph then
        local pulse = 0.45 + 0.35 * math.sin((h.armedTimer or 0) * 30)
        love.graphics.setColor(1.0, 0.78, 0.30, pulse)
        love.graphics.rectangle("line", x0 - 2, y0 - 2, h.w + 4, h.h + 4)
    end
    drawChannelBadge(h, x0 + 8, y0 - 8, active)
end

local function drawGate(h, open, pulse, active)
    local x0 = h.x - h.w * 0.5
    local y0 = h.y - h.h * 0.5
    local c = channelColor(h)
    local horizontal = h.w > h.h * 1.5

    -- Frame posts always visible.
    love.graphics.setColor(0.16, 0.18, 0.24, 0.9)
    love.graphics.rectangle("line", x0, y0, h.w, h.h)

    if open then
        love.graphics.setColor(c[1], c[2], c[3], 0.28)
        love.graphics.setLineWidth(1)
        if horizontal then
            for i = 1, 3 do
                local xx = x0 + h.w * (i / 4)
                love.graphics.line(xx, y0 + 3, xx, y0 + h.h - 3)
            end
        else
            for i = 1, 3 do
                local yy = y0 + h.h * (i / 4)
                love.graphics.line(x0 + 3, yy, x0 + h.w - 3, yy)
            end
        end
        love.graphics.setColor(c[1], c[2], c[3], 0.65)
        love.graphics.rectangle("line", x0 + 2, y0 + 2, h.w - 4, h.h - 4)
    else
        love.graphics.setColor(0.20, 0.22, 0.30, 1.0)
        love.graphics.rectangle("fill", x0, y0, h.w, h.h)
        love.graphics.setColor(c[1], c[2], c[3], 0.95)
        love.graphics.setLineWidth(2)
        love.graphics.rectangle("line", x0 + 1, y0 + 1, h.w - 2, h.h - 2)
        if horizontal then
            local planks = math.max(2, math.floor(h.w / 18))
            for i = 1, planks - 1 do
                local xx = x0 + h.w * (i / planks)
                love.graphics.setColor(c[1], c[2], c[3], 0.55)
                love.graphics.line(xx, y0 + 4, xx, y0 + h.h - 4)
            end
        else
            local bars = math.max(2, math.floor(h.h / 14))
            for i = 1, bars - 1 do
                local yy = y0 + h.h * (i / bars)
                love.graphics.setColor(c[1], c[2], c[3], 0.55)
                love.graphics.line(x0 + 4, yy, x0 + h.w - 4, yy)
            end
        end
        if pulse and pulse > 0 then
            love.graphics.setColor(1, 1, 1, pulse)
            love.graphics.setLineWidth(2)
            love.graphics.rectangle("line", x0 - 3, y0 - 3, h.w + 6, h.h + 6)
        end
        love.graphics.setLineWidth(1)
    end
    drawChannelBadge(h, x0 + 4, y0 - 9, active == true)
end

local function drawLever(h)
    local c = channelColor(h)
    local lit = h.latchedVisual == true
    local baseY = h.y + h.h * 0.35
    love.graphics.setColor(0.22, 0.24, 0.30, 1.0)
    love.graphics.rectangle("fill", h.x - h.w * 0.4, baseY - 4, h.w * 0.8, 8, 2, 2)
    love.graphics.setColor(0.85, 0.88, 0.95, 1.0)
    local tilt = lit and -0.55 or 0.55
    local hx = math.sin(tilt) * h.h * 0.42
    local hy = -math.cos(tilt) * h.h * 0.42
    love.graphics.setLineWidth(3)
    love.graphics.line(h.x, baseY - 2, h.x + hx, baseY - 2 + hy)
    love.graphics.setLineWidth(1)
    love.graphics.setColor(c[1], c[2], c[3], 1.0)
    love.graphics.circle("fill", h.x + hx, baseY - 2 + hy, 5)
    if h.flash and h.flash > 0 then
        love.graphics.setColor(1, 1, 1, h.flash * 2.5)
        love.graphics.circle("line", h.x, h.y, 22)
    end
    drawChannelBadge(h, h.x - h.w * 0.5 - 2, h.y - h.h * 0.5 - 2, lit)
end

local function drawPlate(h)
    local c = channelColor(h)
    local pressed = h.pressed == true
    local x0 = h.x - h.w * 0.5
    local y0 = h.y - h.h * 0.5
    local drop = pressed and 4 or 0
    love.graphics.setColor(0.16, 0.18, 0.24, 1.0)
    love.graphics.rectangle("fill", x0, y0, h.w, h.h)
    love.graphics.setColor(c[1], c[2], c[3], pressed and 1.0 or 0.7)
    love.graphics.rectangle("fill", x0 + 3, y0 + drop, h.w - 6, math.max(2, h.h - drop - 3), 2, 2)
    drawChannelBadge(h, x0 + 8, y0 - 9, pressed)
end

local function drawEchoSensor(h)
    local c = channelColor(h)
    local active = h.latchedVisual == true
    local r = math.min(h.w, h.h) * 0.42
    love.graphics.setColor(0.10, 0.12, 0.17, 0.95)
    love.graphics.circle("fill", h.x, h.y, r)
    love.graphics.setColor(c[1], c[2], c[3], 0.95)
    love.graphics.setLineWidth(2)
    love.graphics.circle("line", h.x, h.y, r)
    love.graphics.setLineWidth(1)
    local pulse = h.flash and h.flash > 0 and h.flash * 3 or 0
    love.graphics.setColor(c[1], c[2], c[3], active and 0.75 or 0.35)
    love.graphics.arc("line", "open", h.x, h.y, r + 4 + pulse, -1.0, 1.0)
    love.graphics.arc("line", "open", h.x, h.y, r + 8 + pulse, -0.8, 0.8)
    drawChannelBadge(h, h.x, h.y - r - 9, active)
end

local function drawAttackSwitch(h)
    local c = channelColor(h)
    local active = h.latchedVisual == true
    local r = math.min(h.w, h.h) * 0.36
    love.graphics.setColor(0.18, 0.17, 0.20, 1.0)
    love.graphics.circle("fill", h.x, h.y, r)
    love.graphics.setColor(active and 0.45 or 0.95, active and 1.0 or 0.9, active and 0.55 or 0.85, 1.0)
    love.graphics.setLineWidth(2)
    love.graphics.circle("line", h.x, h.y, r)
    love.graphics.circle("line", h.x, h.y, r * 0.5)
    love.graphics.setLineWidth(1)
    if h.flash and h.flash > 0 then
        love.graphics.setColor(1, 1, 1, h.flash * 2.5)
        love.graphics.circle("line", h.x, h.y, r + 8)
    end
    drawChannelBadge(h, h.x, h.y - r - 9, active)
end

local function drawNet(h, selfRef)
    local x0 = h.x - h.w * 0.5
    local y0 = h.y - h.h * 0.5
    local active = selfRef:getChannelActive(h)
    local c = channelColor(h)
    local held = 0
    if h.held then
        for _ in pairs(h.held) do held = held + 1 end
    end
    love.graphics.setColor(0.12, 0.14, 0.19, active and 0.55 or 0.28)
    love.graphics.rectangle("fill", x0, y0, h.w, h.h)
    love.graphics.setColor(c[1], c[2], c[3], active and 1.0 or 0.5)
    love.graphics.setLineWidth(active and 2 or 1)
    love.graphics.rectangle("line", x0 + 0.5, y0 + 0.5, h.w - 1, h.h - 1)
    local step = 12
    for gx = x0 + step, x0 + h.w - 2, step do
        love.graphics.setColor(c[1], c[2], c[3], active and 0.75 or 0.3)
        love.graphics.line(gx, y0 + 2, gx, y0 + h.h - 2)
    end
    for gy = y0 + step, y0 + h.h - 2, step do
        love.graphics.setColor(c[1], c[2], c[3], active and 0.75 or 0.3)
        love.graphics.line(x0 + 2, gy, x0 + h.w - 2, gy)
    end
    if held > 0 then
        local pulse = 0.55 + 0.35 * math.sin((h.flash or 0) * 16 + love.timer.getTime() * 7)
        love.graphics.setColor(1.0, 0.92, 0.55, pulse)
        love.graphics.setLineWidth(2)
        love.graphics.rectangle("line", x0 - 2, y0 - 2, h.w + 4, h.h + 4)
        love.graphics.setLineWidth(1)
    end
    love.graphics.setLineWidth(1)
    drawChannelBadge(h, x0 + 8, y0 - 8, active)
end

local function drawLava(h)
    local x0, y0 = h.x - h.w * 0.5, h.y - h.h * 0.5
    love.graphics.setColor(0.86, 0.26, 0.08, 0.9)
    love.graphics.rectangle("fill", x0, y0, h.w, h.h)
    love.graphics.setColor(1.0, 0.78, 0.25, 1)
    love.graphics.rectangle("fill", x0, y0, h.w, 3)
end

local function drawFireball(h, time)
    local x, y = Hazards.fireballAt(h, time)
    if x then
        love.graphics.setColor(1.0, 0.55, 0.12, 1)
        love.graphics.circle("fill", x, y, h.w * 0.5)
        love.graphics.setColor(1.0, 0.92, 0.55, 1)
        love.graphics.circle("fill", x, y, h.w * 0.25)
    elseif Hazards.fireballAt(h, time + Hazards.FIREBALL_WARN) then
        love.graphics.setColor(1.0, 0.75, 0.25, 0.9)
        for i = -1, 1 do
            love.graphics.rectangle("fill", h.x + i * 8 - 2, h.y - 6 - 8 * math.abs(math.sin(time * 14 + i)), 4, 4)
        end
    end
end

local function drawShifter(h, time)
    local shake = (h.warn and h.warn > 0) and math.sin(time * 70) * 3 or 0
    local x0, y0 = h.x - h.w * 0.5 + shake, h.y - h.h * 0.5
    love.graphics.setColor(0.34, 0.24, 0.24, 1)
    love.graphics.rectangle("fill", x0, y0, h.w, h.h)
    love.graphics.setColor(0.95, 0.55, 0.30, shake ~= 0 and 1 or 0.7)
    love.graphics.rectangle("line", x0 + 0.5, y0 + 0.5, h.w - 1, h.h - 1)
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

    -- Fill as a triangle strip of vertical columns (surface point, bottom point).
    -- love.graphics.polygon("fill") fans triangles from the first vertex and is
    -- only correct for convex shapes; a wavy surface made overlapping slivers
    -- that showed as streaks from the bottom corner through the translucent body.
    local count = #smooth -- two vertices (top + bottom) per surface point
    local mesh = h.fillMesh
    if not mesh or h.fillMeshCount ~= count then
        mesh = love.graphics.newMesh(count, "strip", "stream")
        h.fillMesh = mesh
        h.fillMeshCount = count
    end
    for i = 1, count / 2 do
        local x, y = smooth[i * 2 - 1], smooth[i * 2]
        mesh:setVertex(i * 2 - 1, x, y)
        mesh:setVertex(i * 2, x, bottomY)
    end

    love.graphics.setColor(0.12, 0.42, 0.72, 0.38)
    love.graphics.draw(mesh)
    love.graphics.setColor(0.62, 0.95, 1.0, 0.95)
    love.graphics.line(smooth)
end

function Hazards:draw()
    for _, h in ipairs(self.list) do
        if h.kind == "water" then
            self:drawWater(h)
        elseif h.kind == "bounce" then
            drawBounce(h, self:getChannelActive(h))
        elseif h.kind == "spike" then
            drawSpike(h, self)
        elseif h.kind == "gate" then
            drawGate(h, h.open == true, h.flash, self:getChannelActive(h))
        elseif h.kind == "net" then
            drawNet(h, self)
        elseif h.kind == "lever" then
            drawLever(h)
        elseif h.kind == "plate" then
            drawPlate(h)
        elseif h.kind == "echo_sensor" then
            drawEchoSensor(h)
        elseif h.kind == "attack_switch" then
            drawAttackSwitch(h)
        elseif h.kind == "lava" then
            drawLava(h)
        elseif h.kind == "fireball" then
            drawFireball(h, self.time)
        elseif h.kind == "shifter" then
            drawShifter(h, self.time)
        end
    end
end

function Hazards:drawInteractPrompt(actor)
    local lever = self:findNearbyLever(actor)
    if not lever then
        return
    end
    local text = "[E] " .. (lever.channel or "?")
    local font = love.graphics.getFont()
    local tw = font:getWidth(text)
    local bx = lever.x - tw * 0.5 - 6
    local by = lever.y - lever.h * 0.5 - 30
    love.graphics.setColor(0.05, 0.06, 0.09, 0.86)
    love.graphics.rectangle("fill", bx, by, tw + 12, 18, 3, 3)
    local c = channelColor(lever)
    love.graphics.setColor(c[1], c[2], c[3], 0.9)
    love.graphics.rectangle("line", bx, by, tw + 12, 18, 3, 3)
    love.graphics.setColor(0.92, 0.96, 1.0, 1.0)
    love.graphics.print(text, bx + 6, by + 2)
end

return Hazards
