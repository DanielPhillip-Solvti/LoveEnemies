local Platforms = {}
Platforms.__index = Platforms

Platforms.DEFAULT_CONFIGS = {
    {
        kind = "glide",
        x1 = 420, y1 = 284, x2 = 860, y2 = 284,
        w = 72, h = 12, period = 5.0, phase = 0.0, oneWay = true,
    },
    {
        kind = "glide",
        x1 = 384, y1 = 588, x2 = 384, y2 = 368,
        w = 52, h = 12, period = 4.4, phase = 0.0, oneWay = true,
    },
    {
        kind = "glide",
        x1 = 896, y1 = 588, x2 = 896, y2 = 368,
        w = 52, h = 12, period = 4.4, phase = 0.5, oneWay = true,
    },
    {
        kind = "swing",
        pivotX = 176, pivotY = 32, length = 148, maxAngle = 0.50,
        omega = 1.85, phase = 0.0, w = 68, h = 12, oneWay = true,
    },
    {
        kind = "swing",
        pivotX = 1104, pivotY = 32, length = 148, maxAngle = 0.50,
        omega = 1.85, phase = math.pi, w = 68, h = 12, oneWay = true,
    },
}

local function copyConfig(cfg)
    local out = {}
    for k, v in pairs(cfg) do
        out[k] = v
    end
    return out
end

function Platforms.defaultConfigs()
    local out = {}
    for i, cfg in ipairs(Platforms.DEFAULT_CONFIGS) do
        out[i] = copyConfig(cfg)
    end
    return out
end

function Platforms.new(configs)
    local self = setmetatable({}, Platforms)
    self.time = 0
    self.list = {}
    if configs then
        self:setConfigs(configs)
    else
        self:initDefaults()
    end
    return self
end

function Platforms:addGlide(cfg)
    local p = {
        id = #self.list + 1,
        kind = "glide",
        x1 = cfg.x1,
        y1 = cfg.y1,
        x2 = cfg.x2,
        y2 = cfg.y2,
        w = cfg.w or 64,
        h = cfg.h or 12,
        halfW = (cfg.w or 64) * 0.5,
        halfH = (cfg.h or 12) * 0.5,
        period = cfg.period or 4.5,
        phase = cfg.phase or 0,
        oneWay = (cfg.oneWay ~= false),
        x = cfg.x1,
        y = cfg.y1,
        prevX = cfg.x1,
        prevY = cfg.y1,
        dx = 0,
        dy = 0,
    }
    self.list[#self.list + 1] = p
    return p
end

function Platforms:addSwing(cfg)
    local p = {
        id = #self.list + 1,
        kind = "swing",
        pivotX = cfg.pivotX,
        pivotY = cfg.pivotY,
        length = cfg.length or 140,
        maxAngle = cfg.maxAngle or 0.5,
        omega = cfg.omega or 1.9,
        phase = cfg.phase or 0,
        w = cfg.w or 64,
        h = cfg.h or 12,
        halfW = (cfg.w or 64) * 0.5,
        halfH = (cfg.h or 12) * 0.5,
        oneWay = (cfg.oneWay ~= false),
        angle = 0,
        x = cfg.pivotX,
        y = cfg.pivotY + (cfg.length or 140),
        prevX = cfg.pivotX,
        prevY = cfg.pivotY + (cfg.length or 140),
        dx = 0,
        dy = 0,
    }
    self.list[#self.list + 1] = p
    return p
end

-- Single use: shakes once an actor stands on it, then falls away.
Platforms.CRUMBLE_DELAY = 0.35
Platforms.CRUMBLE_GRAVITY = 1400

function Platforms.crumbleOffset(t)
    local fall = math.max(0, (t or 0) - Platforms.CRUMBLE_DELAY)
    return math.min(4000, 0.5 * Platforms.CRUMBLE_GRAVITY * fall * fall)
end

function Platforms:addCrumble(cfg)
    local p = {
        id = #self.list + 1,
        kind = "crumble",
        homeX = cfg.x,
        homeY = cfg.y,
        w = cfg.w or 64,
        h = cfg.h or 12,
        halfW = (cfg.w or 64) * 0.5,
        halfH = (cfg.h or 12) * 0.5,
        oneWay = true,
        x = cfg.x,
        y = cfg.y,
        prevX = cfg.x,
        prevY = cfg.y,
        dx = 0,
        dy = 0,
        ridden = false, -- set by src/collision.lua when an actor stands on it
        crumbleTime = nil,
    }
    self.list[#self.list + 1] = p
    return p
end

function Platforms:initDefaults()
    self:setConfigs(Platforms.defaultConfigs())
end

function Platforms:setConfigs(configs)
    self.list = {}
    self.time = 0
    for _, cfg in ipairs(configs or {}) do
        if cfg.kind == "swing" then
            self:addSwing(cfg)
        elseif cfg.kind == "glide" then
            self:addGlide(cfg)
        elseif cfg.kind == "crumble" then
            self:addCrumble(cfg)
        end
    end
    self:evaluatePositions(false)
end

function Platforms:toConfigs()
    local out = {}
    for i, p in ipairs(self.list) do
        if p.kind == "swing" then
            out[i] = {
                kind = "swing",
                pivotX = p.pivotX, pivotY = p.pivotY,
                length = p.length, maxAngle = p.maxAngle, omega = p.omega,
                phase = p.phase, w = p.w, h = p.h, oneWay = p.oneWay,
            }
        elseif p.kind == "crumble" then
            out[i] = { kind = "crumble", x = p.homeX, y = p.homeY, w = p.w, h = p.h }
        else
            out[i] = {
                kind = "glide",
                x1 = p.x1, y1 = p.y1, x2 = p.x2, y2 = p.y2,
                w = p.w, h = p.h, period = p.period, phase = p.phase,
                oneWay = p.oneWay,
            }
        end
    end
    return out
end

function Platforms:reset()
    self.time = 0
    for _, p in ipairs(self.list) do
        p.ridden = false
        p.crumbleTime = nil
    end
    self:evaluatePositions(false)
end

function Platforms:evaluatePositions(trackDelta)
    for _, p in ipairs(self.list) do
        if trackDelta then
            p.prevX = p.x
            p.prevY = p.y
        end

        if p.kind == "glide" then
            -- Cosine ping-pong easing: zero velocity & smooth acceleration at both endpoints
            local u = (self.time / p.period + p.phase) % 1.0
            local alpha = 0.5 - 0.5 * math.cos(u * 2.0 * math.pi)
            p.x = p.x1 + (p.x2 - p.x1) * alpha
            p.y = p.y1 + (p.y2 - p.y1) * alpha
        elseif p.kind == "swing" then
            local angle = p.maxAngle * math.sin(p.omega * self.time + p.phase)
            p.angle = angle
            p.x = p.pivotX + math.sin(angle) * p.length
            p.y = p.pivotY + math.cos(angle) * p.length
        elseif p.kind == "crumble" then
            p.x = p.homeX
            p.y = p.homeY + Platforms.crumbleOffset(p.crumbleTime)
        end

        if trackDelta then
            p.dx = p.x - p.prevX
            p.dy = p.y - p.prevY
        else
            p.prevX = p.x
            p.prevY = p.y
            p.dx = 0
            p.dy = 0
        end
    end
end

function Platforms:update(dt)
    self.time = self.time + dt
    for _, p in ipairs(self.list) do
        if p.kind == "crumble" and p.ridden then
            p.crumbleTime = (p.crumbleTime or 0) + dt
        end
    end
    self:evaluatePositions(true)
end

function Platforms:draw()
    for _, p in ipairs(self.list) do
        if p.kind == "glide" then
            -- Travel track & endpoint squares
            love.graphics.setColor(0.95, 0.72, 0.25, 0.18)
            love.graphics.line(p.x1, p.y1, p.x2, p.y2)
            love.graphics.rectangle("fill", p.x1 - 2, p.y1 - 2, 4, 4)
            love.graphics.rectangle("fill", p.x2 - 2, p.y2 - 2, 4, 4)

            -- Gliding platform rectangle
            local x0 = p.x - p.halfW
            local y0 = p.y - p.halfH
            love.graphics.setColor(0.32, 0.26, 0.16, 1.0)
            love.graphics.rectangle("fill", x0, y0, p.w, p.h)
            love.graphics.setColor(0.96, 0.74, 0.28, 1.0)
            love.graphics.rectangle("line", x0 + 0.5, y0 + 0.5, p.w - 1, p.h - 1)
            love.graphics.rectangle("fill", x0, y0, p.w, 2.5)
        elseif p.kind == "crumble" then
            local shake = p.crumbleTime and math.sin(p.crumbleTime * 80) * 2 or 0
            local x0, y0 = p.x - p.halfW + shake, p.y - p.halfH
            love.graphics.setColor(0.36, 0.30, 0.26, 1.0)
            love.graphics.rectangle("fill", x0, y0, p.w, p.h)
            love.graphics.setColor(0.86, 0.66, 0.50, 1.0)
            love.graphics.rectangle("line", x0 + 0.5, y0 + 0.5, p.w - 1, p.h - 1)
            love.graphics.line(x0 + p.w * 0.35, y0, x0 + p.w * 0.45, y0 + p.h)
            love.graphics.line(x0 + p.w * 0.7, y0, x0 + p.w * 0.62, y0 + p.h)
        elseif p.kind == "swing" then
            -- Pendulum arm & pivot/joint circles
            love.graphics.setColor(0.75, 0.52, 0.96, 0.45)
            love.graphics.line(p.pivotX, p.pivotY, p.x, p.y - p.halfH)
            love.graphics.setColor(0.85, 0.65, 1.0, 0.85)
            love.graphics.circle("fill", p.pivotX, p.pivotY, 4)
            love.graphics.circle("fill", p.x, p.y - p.halfH, 3)

            -- Swinging platform rectangle
            local x0 = p.x - p.halfW
            local y0 = p.y - p.halfH
            love.graphics.setColor(0.28, 0.20, 0.36, 1.0)
            love.graphics.rectangle("fill", x0, y0, p.w, p.h)
            love.graphics.setColor(0.82, 0.55, 1.0, 1.0)
            love.graphics.rectangle("line", x0 + 0.5, y0 + 0.5, p.w - 1, p.h - 1)
            love.graphics.rectangle("fill", x0, y0, p.w, 2.5)
        end
    end
end

return Platforms
