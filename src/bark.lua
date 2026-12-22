local Bark = {}
Bark.__index = Bark

Bark.MAX_CHARGE_TIME = 1.0
Bark.RING_SPEED = 430
Bark.BASE_RADIUS = 150
Bark.CHARGE_RADIUS = 95
Bark.ECHO_DELAY = 0.28
Bark.TIER2_CHARGE = 0.35
Bark.TIER3_CHARGE = 0.70
Bark.PUSH_BASE = 260
Bark.PUSH_PER_TIER = 110
Bark.STEAL_INTERRUPT = 1.2
Bark.LINGER_BASE = 2.6
Bark.LINGER_CHARGE = 1.8
Bark.LINGER_ECHO = 0.4
Bark.STAGGER_TIME = 0.55
Bark.MIN_RADIUS = 18

local function clamp(v, lo, hi)
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

local function dist(x1, y1, x2, y2)
    local dx, dy = x2 - x1, y2 - y1
    return math.sqrt(dx * dx + dy * dy)
end

function Bark.new()
    local self = setmetatable({}, Bark)
    self.charging = false
    self.charge = 0
    self.rings = {}
    self.nextRingId = 1
    return self
end

function Bark:reset()
    self.charging = false
    self.charge = 0
    self.rings = {}
    self.nextRingId = 1
end

function Bark.tierForCharge(charge)
    if charge >= Bark.TIER3_CHARGE then
        return 3
    elseif charge >= Bark.TIER2_CHARGE then
        return 2
    end
    return 1
end

function Bark:getCharge()
    return self.charge or 0
end

function Bark:getChargeFraction()
    return clamp((self.charge or 0) / Bark.MAX_CHARGE_TIME, 0, 1)
end

function Bark:isCharging()
    return self.charging == true
end

function Bark:emit(x, y, charge)
    charge = clamp(charge or 0, 0, 1)
    local tier = Bark.tierForCharge(charge)
    for i = 1, tier do
        local maxRadius = Bark.BASE_RADIUS + Bark.CHARGE_RADIUS * charge + (i - 1) * 18
        local expandTime = maxRadius / Bark.RING_SPEED
        local lingerTime = Bark.LINGER_BASE + Bark.LINGER_CHARGE * charge + (i - 1) * Bark.LINGER_ECHO
        local life = expandTime + lingerTime
        self.rings[#self.rings + 1] = {
            id = self.nextRingId,
            x = x,
            y = y,
            age = -(i - 1) * Bark.ECHO_DELAY,
            life = life,
            expand = expandTime,
            linger = lingerTime,
            lingering = false,
            maxRadius = maxRadius,
            radius = 0,
            prevRadius = 0,
            strength = 0,
            tier = tier,
            delay = (i - 1) * Bark.ECHO_DELAY,
            hit = {},
        }
        self.nextRingId = self.nextRingId + 1
    end
    return tier
end

function Bark:update(dt, player, barkHeld, actors, hazards)
    if not player or not player.alive then
        self.charging = false
        self.charge = 0
    else
        if barkHeld then
            self.charging = true
            self.charge = math.min(Bark.MAX_CHARGE_TIME, self.charge + dt)
        elseif self.charging then
            self:emit(player.x, player.y, self.charge)
            self.charging = false
            self.charge = 0
        else
            self.charge = 0
        end
    end

    actors = actors or {}
    for i = #self.rings, 1, -1 do
        local ring = self.rings[i]
        ring.age = ring.age + dt
        if ring.age >= ring.life then
            table.remove(self.rings, i)
        else
            if ring.age < 0 then
                ring.radius = 0
                ring.prevRadius = 0
                ring.strength = 0
            else
                local prevRadius = ring.radius
                ring.prevRadius = prevRadius
                if ring.age < ring.expand then
                    local p = clamp(ring.age / ring.expand, 0, 1)
                    ring.radius = math.max(Bark.MIN_RADIUS, ring.maxRadius * p)
                    ring.strength = 1
                    ring.lingering = false
                else
                    local lp = clamp((ring.age - ring.expand) / math.max(0.001, ring.life - ring.expand), 0, 1)
                    ring.radius = ring.maxRadius
                    ring.strength = math.max(0, 1 - (lp ^ 1.6) * 0.9)
                    ring.lingering = true
                end

                if hazards and hazards.triggerEchoFront then
                    hazards:triggerEchoFront(ring.x, ring.y, ring.radius, ring.prevRadius)
                end

                if ring.prevRadius < ring.radius then
                    for _, actor in ipairs(actors) do
                        if actor.alive and actor.team == "enemy" and not ring.hit[actor.id] then
                            local d = math.max(0, dist(ring.x, ring.y, actor.x, actor.y) - (actor.hearing or 0))
                            -- ring.hit already limits this to once per ring. Do not also ask
                            -- for d > prevRadius: something rushing in can skip past the edge.
                            if d <= ring.radius then
                                ring.hit[actor.id] = true
                                self:pushActor(ring, actor)
                            end
                        end
                    end
                end
            end
        end
    end
end

function Bark:pushActor(ring, actor)
    local dx = actor.x - ring.x
    local dy = actor.y - ring.y
    local len = math.sqrt(dx * dx + dy * dy)
    if len < 0.001 then
        dx, dy = 0, -1
    else
        dx, dy = dx / len, dy / len
    end
    local push = Bark.PUSH_BASE + Bark.PUSH_PER_TIER * (ring.tier or 1)
    actor.vx = (actor.vx or 0) + dx * push
    actor.vy = (actor.vy or 0) + dy * push * 0.7 - 65
    if not actor.movement or not actor.movement.canFly then
        actor.onGround = false
        actor.coyoteTimer = 0.0
    end
    actor.attackCooldown = math.max(actor.attackCooldown or 0, Bark.STAGGER_TIME)
    local reactTime = Bark.STEAL_INTERRUPT + 0.2 * (ring.tier or 1)
    if actor.ai and actor.ai.reactToEcho then
        actor.ai:reactToEcho(reactTime)
    elseif actor.ai and actor.ai.interruptSteal then
        actor.ai:interruptSteal(reactTime)
    end
    actor.barkHitFlash = 0.18
end

function Bark:getThreats()
    local out = {}
    for _, ring in ipairs(self.rings) do
        if ring.age >= 0 and ring.age < ring.life then
            out[#out + 1] = {
                x = ring.x,
                y = ring.y,
                radius = ring.radius,
                maxRadius = ring.maxRadius,
                strength = ring.strength,
                tier = ring.tier,
            }
        end
    end
    return out
end

function Bark:hasActiveRings()
    return #self.rings > 0
end

function Bark:draw()
    -- Charging ring around the player is drawn separately by main via drawCharge.
    for _, ring in ipairs(self.rings) do
        if ring.age >= 0 then
            local p = clamp(ring.age / ring.life, 0, 1)
            local remain = 1 - p
            local alpha = remain * (0.60 + 0.30 * remain)
            if ring.lingering then
                local pulse = 0.5 + 0.5 * math.sin(ring.age * 9.0)
                alpha = math.max(0.10, alpha * (0.75 + 0.25 * pulse))
            end
            love.graphics.setColor(0.65, 0.95, 1.0, alpha)
            love.graphics.setLineWidth(3)
            love.graphics.circle("line", ring.x, ring.y, ring.radius)
            love.graphics.setColor(0.92, 1.0, 1.0, alpha * 0.55)
            love.graphics.setLineWidth(1)
            love.graphics.circle("line", ring.x, ring.y, math.max(1, ring.radius - 5))
            love.graphics.setColor(0.55, 0.85, 1.0, alpha * 0.14)
            love.graphics.circle("fill", ring.x, ring.y, ring.radius)
        end
    end
    love.graphics.setLineWidth(1)
end

function Bark:drawCharge(player)
    if not player or not player.alive or not self.charging then
        return
    end
    local frac = self:getChargeFraction()
    local tier = Bark.tierForCharge(self.charge)
    local r = (player.halfW or 11) + 12 + frac * 16
    local color = tier >= 3 and { 1.0, 0.90, 0.45 } or (tier == 2 and { 0.55, 0.95, 1.0 } or { 0.72, 0.95, 1.0 })
    love.graphics.setColor(color[1], color[2], color[3], 0.85)
    love.graphics.setLineWidth(2)
    local a1 = -math.pi * 0.5
    local a2 = a1 + math.pi * 2 * frac
    love.graphics.arc("line", "open", player.x, player.y, r, a1, a2)
    love.graphics.setLineWidth(1)
end

return Bark
