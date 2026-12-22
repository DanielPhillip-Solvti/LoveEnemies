-- The Leaper: what is under it when it lands? Trick it onto an armed spring.
local Combat = require("src.combat")
local Boss = require("src.bosses.base")

local Leaper = Boss.extend()
local STATES = Leaper.STATES
local sign = Boss.sign

Leaper.netHint = "shoot the bell to drop the net on its lair"

Leaper.MOVE_HINTS = {
    skip = "crouching low: this leap is short and quick",
    high = "a big one: it hangs in the air, then jump the shockwaves",
}

function Leaper:enragedHint()
    return "it's furious: keep moving, and let the springs throw it"
end

function Leaper:roundHint()
    if self.round == 1 then
        return "it lands where you were standing: stand by a spring, then move"
    elseif self.round == 2 then
        return "the springs are off: shoot the bell once it is in the air"
    end
    return "it dodges springs now: stay near one and bark while it's in the air"
end

-- The nearest armed spring under x (within reach of the boss's body).
function Leaper:springNear(x, margin)
    local best
    for _, h in ipairs(self.hazards.list) do
        if h.kind == "bounce" and self.hazards:getChannelActive(h)
           and math.abs(h.x - x) < h.w * 0.5 + self.enemy.halfW + margin
           and (not best or math.abs(h.x - x) < math.abs(best.x - x)) then
            best = h
        end
    end
    return best
end

function Leaper:clampTarget(x)
    if self.enraged then
        return x
    end
    local a = self:area()
    return math.max(a.x1 + 40, math.min(a.x2 - 40, x))
end

-- Mid-leap it has nothing to brace against: a bark makes it fluff the landing and
-- come down on the nearest armed spring, whichever side the bark came from. With
-- no spring close by, it is only shoved away.
function Leaper:onEcho()
    if self.state == "LEAP" then
        if not self.shoved then
            self.shoved = true
            local spring = self:springNear(self.targetX, self.def.startleReach)
            self.targetX = spring and spring.x
                or self:clampTarget(self.targetX + sign(self.targetX - self.playerX) * self.def.shove)
        end
        return true
    end
end

-- leap, skip (low and quick) or high (long hang time, lands with shockwaves).
function Leaper:startMove(targetX, duration, chained)
    local opener
    self.move, opener = self:drawMove()
    if not chained then
        self.chain = self:rollChain(opener)
    end
    self:beginWindup(targetX, self:windup(duration), chained)
end

function Leaper:leapDef()
    return self.def.leaps[self.move or "leap"]
end

function Leaper:beginWindup(targetX, duration, second)
    self.second = second == true
    self.targetX = self:clampTarget(targetX)
    self.dir = sign(self.targetX - self.enemy.x)
    self.windupTime = duration
    self:setState("WINDUP")
end

function Leaper:takeoff(player)
    local e, d = self.enemy, self.def
    if not self.excited then
        local lead = self.enraged and player.vx * d.enraged.lead or 0
        self.targetX = self:clampTarget(player.x + lead)
    end
    local dx = self.targetX - e.x
    self.targetX = e.x + math.max(-d.maxLeap, math.min(d.maxLeap, dx))
    if self:roundDef().avoids and not self.excited and not self.enraged then
        local spring = self:springNear(self.targetX, 12)
        if spring then
            local side = sign(e.x - spring.x)
            self.targetX = self:clampTarget(spring.x + side * (spring.w * 0.5 + e.halfW + 14))
        end
    end
    self.dir = sign(self.targetX - e.x)
    self.groundY = e.y
    self.falling, self.shoved, self.hitPlayer = false, false, false
    e.vy = -self:leapDef().vy
    e.onGround = false
    self:setState("LEAP")
end

-- Horizontal speed that puts it over the target exactly when it touches down.
function Leaper:airIntent()
    local e = self.enemy
    local drop = math.max(0, self.groundY - e.y)
    local left = (-e.vy + math.sqrt(e.vy * e.vy + 2 * Boss.GRAVITY * drop)) / Boss.GRAVITY
    local dx = self.targetX - e.x
    e.movement.moveSpeed = math.min(900, math.abs(dx) / math.max(left, 1 / 60))
    e.dropThroughTimer = 0.1 -- no ledge is a safe perch
    return { moveX = math.abs(dx) < 1 and 0 or sign(dx) }
end

function Leaper:land(player)
    local d = self.def.slam
    local leap = self:leapDef()
    local dx = player.x - self.enemy.x
    if player.alive and player.onGround and not self.hitPlayer
       and math.abs(dx) <= leap.radius and math.abs(player.y - self.enemy.y) <= 90 then
        Combat.applyDamage(player, d.damage, sign(dx), -0.8, d.knockback)
    end
    if leap.waves then
        self:spawnWaves(self.enemy.x, self.enemy.y + self.enemy.halfH, leap.radius)
    end
    self.excited = false
    self:setState("BRAKE")
end

function STATES.PROWL(self, ctx)
    local r, e, p = self:roundDef(), self.enemy, ctx.player
    local a = self:area()
    if not self:playerInReach(p) or e.x < a.x1 or e.x > a.x2 then
        self.timer = 0
        return (self:goTo((a.x1 + a.x2) * 0.5, self.def.prowlSpeed))
    end
    self.dir = sign(p.x - e.x)
    if e.onGround and self:noticeLure(ctx.lure) then
        self:startMove(self.targetX, r.windup)
    elseif e.onGround and self:prowled() then
        self:startMove(p.x, r.windup)
    end
    return { moveX = 0 }
end

function STATES.WINDUP(self, ctx)
    if not self.excited then
        if self:noticeLure(ctx.lure) then
            self:beginWindup(self.targetX, self.windupTime, self.second)
        else
            self.targetX = self:clampTarget(ctx.player.x) -- the marker follows until takeoff
        end
    end
    if self.timer >= self.windupTime then
        self:takeoff(ctx.player)
        return self:airIntent()
    end
    return { moveX = 0 }
end

function STATES.LEAP(self, ctx)
    local e = self.enemy
    if self.falling and e.bounceCooldown > 0 then
        self.excited = false
        self:setState("FLUNG")
        return { moveX = 0 }
    end
    self:strike(ctx.player)
    if not self.falling and e.vy > 0 then
        self.falling = true
        e.bounceCooldown = 0 -- from here on, an armed spring catches it
    end
    if e.onGround and self.timer > 0.1 then
        self:land(ctx.player)
        return { moveX = 0 }
    end
    return self:airIntent()
end

-- Thrown by a spring: helpless until it hits the ground, which is the crash.
function STATES.FLUNG(self, ctx)
    self.enemy.dropThroughTimer = 0.1
    if self.enemy.onGround and self.timer > 0.1 then
        self:crash(ctx.player)
    end
    return { moveX = 0 }
end

function STATES.BRAKE(self, ctx)
    if self.timer >= self.def.brakeTime then
        local r = self:roundDef()
        if self.enraged then
            self:setState("ENRAGED")
        elseif (self.chain or 0) > 0 and self:playerInReach(ctx.player) then
            self.chain = self.chain - 1
            self:startMove(ctx.player.x, r.secondWindup, true)
        else
            self:setState("PROWL")
        end
    end
    return { moveX = 0 }
end

function STATES.ENRAGED(self, ctx)
    local e, p, r = self.enemy, ctx.player, self.def.enraged
    local fetch = self:fetchBone(ctx)
    if fetch then
        return fetch
    end
    if not p.alive then
        return { moveX = 0 }
    end
    if e.onGround and self.timer >= self:pace(r.rest) then
        if self:noticeLure(ctx.lure) or math.abs(p.x - e.x) <= r.chargeRange then
            self:startMove(self.excited and self.targetX or p.x, r.windup)
            return { moveX = 0 }
        end
    end
    return (self:goTo(p.x, r.runSpeed))
end

-- Springs only catch it on the way down from a leap, never while walking.
function Leaper:afterState()
    self.enemy.hearing = self.state == "LEAP" and self.def.hearing or 0
    if not (self.state == "LEAP" and self.falling) and self.state ~= "FLUNG" then
        self.enemy.bounceCooldown = 0.3
    elseif self.state == "FLUNG" then
        self.enemy.bounceCooldown = math.max(self.enemy.bounceCooldown, 0.3)
    end
end

function Leaper:draw()
    if self.state ~= "WINDUP" and self.state ~= "LEAP" then
        return
    end
    local leap = self:leapDef()
    local r = leap.radius
    local floor = (self.state == "LEAP" and self.groundY or self.enemy.y) + self.enemy.halfH
    if leap.waves then
        self:drawWaveZone(self.targetX, floor, self.state == "LEAP" and 1 or self.timer / self.windupTime)
    end
    self.drawZone(self.targetX - r, floor - 14, r * 2, 14, self.state == "LEAP" and 1 or self.timer / self.windupTime)
    self.drawZone(self.targetX - self.enemy.halfW, floor - self.enemy.size, self.enemy.size, self.enemy.size, 0)
end

return Leaper
