local Collision = require("src.collision")

local Lure = {}
Lure.__index = Lure

local function clamp(v, lo, hi)
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

Lure.DEFAULT = {
    enabled = false,
    uses = 3,
    cooldown = 1.0,
    lifetime = 6.0,
    range = 520,
    noticeRadius = 560,
    flightSpeed = 760,
}

function Lure.normalizeConfig(cfg)
    local src = (type(cfg) == "table") and cfg or {}
    return {
        enabled = src.enabled == true,
        uses = math.floor(clamp(tonumber(src.uses) or Lure.DEFAULT.uses, 0, 99) + 0.5),
        cooldown = clamp(tonumber(src.cooldown) or Lure.DEFAULT.cooldown, 0, 30),
        lifetime = clamp(tonumber(src.lifetime) or Lure.DEFAULT.lifetime, 0.2, 60),
        range = clamp(tonumber(src.range) or Lure.DEFAULT.range, 48, 4000),
        noticeRadius = clamp(tonumber(src.noticeRadius) or Lure.DEFAULT.noticeRadius, 40, 4000),
        flightSpeed = clamp(tonumber(src.flightSpeed) or Lure.DEFAULT.flightSpeed, 120, 4000),
    }
end

function Lure.new(config)
    local self = setmetatable({}, Lure)
    self.config = Lure.normalizeConfig(config)
    self.nextId = 0
    self:reset()
    return self
end

function Lure:reset()
    self.id = 0
    self.flying = false
    self.active = false
    self.x = 0
    self.y = 0
    self.startX = 0
    self.startY = 0
    self.targetX = 0
    self.targetY = 0
    self.flightT = 0
    self.flightTime = 0.3
    self.flightDist = 0
    self.remaining = 0
    self.usesLeft = self.config.enabled and self.config.uses or 0
    self.cooldown = 0
    self.landFlash = 0
end

function Lure:isEnabled()
    return self.config.enabled == true
end

function Lure:canThrow()
    return self.config.enabled and self.usesLeft > 0 and self.cooldown <= 0 and not self.flying
end

function Lure:getStatusText()
    if not self.config.enabled then
        return nil
    end
    if self.cooldown > 0 then
        return string.format("LURE  [G]  %.1fs", self.cooldown)
    end
    return string.format("LURE  [G]  %d left", self.usesLeft)
end

function Lure:_pickTarget(px, py, aimX, aimY, tilemap)
    local dx, dy = aimX - px, aimY - py
    local len = math.sqrt(dx * dx + dy * dy)
    if len < 1 then
        dx, dy, len = 1, 0, 1
    end
    local dist = clamp(len, 28, self.config.range)
    local tx = px + dx / len * dist
    local ty = py + dy / len * dist

    local worldW = (tilemap and tilemap.width) or 0
    local worldH = (tilemap and tilemap.height) or 0
    if worldW > 0 then
        tx = clamp(tx, 12, worldW - 12)
    end
    if worldH > 0 then
        ty = clamp(ty, 12, worldH - 12)
    end

    if tilemap then
        for _ = 1, 24 do
            if not Collision.overlapsSolid(tilemap, tx, ty, 7, 7) then
                break
            end
            ty = ty - 8
        end
    end
    return tx, ty
end

function Lure:throw(player, aimX, aimY, tilemap)
    if not self:canThrow() or not player or not player.alive then
        return false
    end
    local tx, ty = self:_pickTarget(player.x, player.y, aimX, aimY, tilemap)
    self.nextId = self.nextId + 1
    self.id = self.nextId
    self.startX = player.x
    self.startY = player.y - player.halfH * 0.5
    self.targetX = tx
    self.targetY = ty
    self.x = self.startX
    self.y = self.startY
    self.flightDist = math.sqrt((tx - self.startX) ^ 2 + (ty - self.startY) ^ 2)
    self.flightTime = clamp(self.flightDist / self.config.flightSpeed, 0.18, 0.9)
    self.flightT = 0
    self.flying = true
    self.active = false
    self.remaining = 0
    self.usesLeft = math.max(0, self.usesLeft - 1)
    self.cooldown = self.config.cooldown
    self.landFlash = 0
    return true
end

function Lure:update(dt, player, intent, tilemap)
    if self.cooldown > 0 then
        self.cooldown = math.max(0, self.cooldown - dt)
    end
    if self.landFlash > 0 then
        self.landFlash = math.max(0, self.landFlash - dt)
    end
    if intent and intent.lurePressed and player and player.alive then
        self:throw(player, intent.aimX or (player.x + player.facing * 120), intent.aimY or player.y, tilemap)
    end
    if self.flying then
        self.flightT = self.flightT + dt
        local p = clamp(self.flightT / math.max(0.01, self.flightTime), 0, 1)
        self.x = self.startX + (self.targetX - self.startX) * p
        local arc = math.min(84, self.flightDist * 0.28)
        self.y = self.startY + (self.targetY - self.startY) * p - arc * 4 * p * (1 - p)
        if p >= 1 then
            self.flying = false
            self.active = true
            self.x = self.targetX
            self.y = self.targetY
            self.remaining = self.config.lifetime
            self.landFlash = 0.35
        end
    elseif self.active then
        self.remaining = self.remaining - dt
        if self.remaining <= 0 then
            self.remaining = 0
            self.active = false
        end
    end
end

function Lure:getNoticeRadius()
    return self.config.noticeRadius
end

function Lure:draw()
    if not self.config.enabled then
        return
    end
    if self.flying then
        love.graphics.setColor(0.06, 0.07, 0.10, 0.85)
        love.graphics.circle("fill", self.x, self.y, 8)
        love.graphics.setColor(1.0, 0.62, 0.88, 1.0)
        love.graphics.setLineWidth(2)
        love.graphics.circle("line", self.x, self.y, 7)
        love.graphics.line(self.x - 4, self.y + 1, self.x + 4, self.y - 1)
        love.graphics.setLineWidth(1)
    elseif self.active then
        local pulse = 0.5 + 0.5 * math.sin(self.remaining * 9)
        love.graphics.setColor(1.0, 0.50, 0.82, 0.20 + 0.12 * pulse)
        love.graphics.circle("fill", self.x, self.y, 18 + pulse * 4)
        love.graphics.setColor(1.0, 0.62, 0.88, 0.95)
        love.graphics.setLineWidth(2)
        love.graphics.circle("line", self.x, self.y, 10 + pulse * 3)
        love.graphics.circle("fill", self.x, self.y, 5)
        love.graphics.setLineWidth(1)
        local frac = clamp(self.remaining / math.max(0.01, self.config.lifetime), 0, 1)
        love.graphics.setColor(0.08, 0.09, 0.12, 0.8)
        love.graphics.rectangle("fill", self.x - 18, self.y - 24, 36, 4)
        love.graphics.setColor(1.0, 0.62, 0.88, 0.95)
        love.graphics.rectangle("fill", self.x - 18, self.y - 24, 36 * frac, 4)
    end
end

return Lure
