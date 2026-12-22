-- The Charger: where do you stand? Bait a charge into a stump.
local Boss = require("src.bosses.base")

local Charger = Boss.extend()
local STATES = Charger.STATES
local sign = Boss.sign

Charger.netHint = "net it in its lair with the lever"

function Charger:enragedHint()
    return "it's furious: make it crash and keep running"
end

function Charger:roundHint()
    if self.round == 1 then
        return "stand near a stump and jump its charge"
    elseif self.round == 2 then
        return "it brakes now: bark mid-charge, or toss the toy by a stump"
    end
    return "it charges twice: bark at the first or make the second crash"
end

-- A bark mid-charge spooks it: it can no longer brake.
function Charger:onEcho()
    if self.state == "CHARGE" then
        self.spooked = true
        self.enemy.vx = self.dir * self.chargeSpeed
        return true
    end
end

function Charger:beginWindup(targetX, duration, second)
    self.second = second == true
    self.spooked = false
    self.dir = sign(targetX - self.enemy.x)
    self.targetX = targetX
    self.windupTime = duration
    self:setState("WINDUP")
end

function Charger:beginCharge(player)
    if not self.excited then
        self.targetX = player.x
    end
    self.hitPlayer = false
    self.chargeSpeed = (self.enraged and self.def.enraged or self:roundDef()).speed
    self.chargeStartX = self.enemy.x
    self:setState("CHARGE")
end

function Charger:canBrake()
    if self.enraged or self.spooked or self.excited then
        return false
    end
    local r = self:roundDef()
    return r.brakes and not self.second
end

function STATES.PROWL(self, ctx)
    local r = self:roundDef()
    local e, p = self.enemy, ctx.player
    local a = self:area()
    if not self:playerInReach(p) or e.x < a.x1 or e.x > a.x2 then
        self.timer = 0
        return (self:goTo((a.x1 + a.x2) * 0.5, self.def.prowlSpeed))
    end
    if self:noticeLure(ctx.lure) then
        self:beginWindup(self.targetX, r.windup)
        return { moveX = 0 }
    end
    if self.timer >= r.prowlTime then
        self:beginWindup(p.x, r.windup)
        return { moveX = 0 }
    end
    self.dir = sign(p.x - e.x)
    if math.abs(p.x - e.x) > self.def.prowlDistance then
        e.movement.moveSpeed = self.def.prowlSpeed
        return { moveX = self.dir }
    end
    return { moveX = 0 }
end

function STATES.WINDUP(self, ctx)
    if not self.excited and self:noticeLure(ctx.lure) then
        -- A new target gets a full wind-up of its own, so it stays readable.
        self:beginWindup(self.targetX, self.windupTime, self.second)
    elseif self.timer >= self.windupTime then
        self:beginCharge(ctx.player)
    end
    return { moveX = 0 }
end

function STATES.CHARGE(self, ctx)
    local e, p = self.enemy, ctx.player
    if not self.excited and ctx.lure and ctx.lure.active
       and (ctx.lure.x - e.x) * self.dir > 0 then
        self:noticeLure(ctx.lure)
    end
    self:strike(p)
    if self:wallAhead(ctx.tilemap, self.dir, 4) then
        if math.abs(e.x - self.chargeStartX) >= self.def.minCrashRun then
            self:crash(p)
        else
            -- No run-up, no crash: standing it against a wall is not a free win.
            self.excited = false
            self:setState("BRAKE")
        end
        return { moveX = 0 }
    end
    local wallNear = self:canBrake() and self:wallAhead(ctx.tilemap, self.dir, self.def.brakeDistance)
    local past = (e.x - self.targetX) * self.dir
    if wallNear or past >= self.def.overshoot
       or math.abs(e.x - self.chargeStartX) >= self.def.maxCharge then
        self.excited = false
        self:setState("BRAKE")
        return { moveX = 0 }
    end
    e.movement.moveSpeed = self.chargeSpeed
    return { moveX = self.dir }
end

function STATES.BRAKE(self, ctx)
    if self.timer >= self.def.brakeTime then
        local r = self:roundDef()
        if self.enraged then
            self:setState("ENRAGED")
        elseif r.double and not self.second and self:playerInReach(ctx.player) then
            self:beginWindup(ctx.player.x, r.secondWindup, true)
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
    if self:playerInReach(p) and e.onGround and self.timer >= r.rest then
        if self:noticeLure(ctx.lure) then
            self:beginWindup(self.targetX, r.windup)
            return { moveX = 0 }
        elseif math.abs(p.x - e.x) <= r.chargeRange then
            self:beginWindup(p.x, r.windup)
            return { moveX = 0 }
        end
    end
    if not p.alive then
        return { moveX = 0 }
    end
    return (self:goTo(p.x, r.runSpeed))
end

function Charger:draw(tilemap)
    if self.state ~= "WINDUP" and self.state ~= "CHARGE" then
        return
    end
    local e = self.enemy
    local reach = math.max(0, (self.targetX - e.x) * self.dir) + self.def.overshoot
    reach = math.min(reach, self.def.maxCharge)
    reach = self:wallAhead(tilemap, self.dir, reach) or reach
    local x = self.dir > 0 and (e.x + e.halfW) or (e.x - e.halfW - reach)
    self.drawZone(x, e.y - e.halfH, reach, e.size, self.state == "CHARGE" and 0 or self.timer / self.windupTime)
end

return Charger
