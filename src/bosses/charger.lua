-- The Charger: where do you stand? Bait a charge into a stump.
local Combat = require("src.combat")
local Boss = require("src.bosses.base")

local Charger = Boss.extend()
local STATES = Charger.STATES
local sign = Boss.sign

Charger.netHint = "net it in its lair with the lever"

Charger.MOVE_HINTS = {
    stomp = "it's rearing up: jump each shockwave, in rhythm",
    lunge = "a short lane is a false start: hold your jump, a faster charge follows",
    gore = "horns up, too tall to jump: back away or slip behind it",
    pounce = "it's crouching to pounce: stay low and run out from under it",
}

function Charger:enragedHint()
    return "it's furious: make it crash and keep running"
end

function Charger:roundHint()
    if self.round == 1 then
        return "stand near a stump and jump its charge"
    elseif self.round == 2 then
        return "it brakes now: bark mid-charge, or toss the toy by a stump"
    end
    return "it chains charges: bark at the first, or make a later one crash"
end

-- A bark mid-charge spooks it: it can no longer brake.
function Charger:onEcho()
    if self.state == "CHARGE" then
        self.spooked = true
        self.enemy.vx = self.dir * self.chargeSpeed
        return true
    end
end

-- Each attack asks for a different movement on a different beat:
--   charge  down the lane              jump over it, late
--   lunge   a false start, then faster hold the jump, then go early
--   stomp   waves on a beat            jump in rhythm
--   gore    stalks, then a tall swipe  back away, or get behind it
--   pounce  a high arc onto the player stay low and leave the marker
function Charger:startMove(player, duration)
    local opener
    self.move, opener = self:drawMove()
    self.chain = self.move == "charge" and self:rollChain(opener) or 0
    if self.move == "gore" then
        self:setState("STALK")
        return
    end
    self:beginWindup(player.x, self:windup(duration * (self.def.windupScale[self.move] or 1)))
end

-- The toy always gets a plain charge.
function Charger:chargeToy(duration)
    self.move = "charge"
    self.chain = self:rollChain(true)
    self:beginWindup(self.targetX, self:windup(duration))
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
        * (self.fast and self.def.lungeBoost or 1)
    self.fast = false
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
        self:chargeToy(r.windup)
        return { moveX = 0 }
    end
    if self:prowled() then
        self:startMove(p, r.windup)
        return { moveX = 0 }
    end
    self.dir = sign(p.x - e.x)
    if math.abs(p.x - e.x) > self.def.prowlDistance then
        e.movement.moveSpeed = self.def.prowlSpeed
        return { moveX = self.dir }
    end
    return { moveX = 0 }
end

-- Closes in before a swipe. Outrun it and it settles for a charge.
function STATES.STALK(self, ctx)
    local e, p, g = self.enemy, ctx.player, self.def.gore
    self.dir = sign(p.x - e.x)
    if math.abs(p.x - e.x) <= g.startRange then
        self:beginWindup(p.x, self:windup(g.windup))
    elseif self.timer >= g.stalkTime or not self:playerInReach(p) then
        self.move = "charge"
        self:beginWindup(p.x, self:windup(self:roundDef().windup))
    else
        e.movement.moveSpeed = g.stalkSpeed
        return { moveX = self.dir }
    end
    return { moveX = 0 }
end

-- A swipe in front only: too tall to jump, but its back is safe.
function Charger:gore(player)
    local e, g = self.enemy, self.def.gore
    local ahead = (player.x - e.x) * self.dir
    if player.alive and ahead > -player.halfW and ahead < e.halfW + g.reach + player.halfW
       and player.y > e.y + e.halfH - g.height then
        Combat.applyDamage(player, g.damage, self.dir, -0.7, g.knockback)
    end
    self:setState("BRAKE")
end

function Charger:pounce(player)
    local e, d = self.enemy, self.def.pounce
    local x = player.x + (self.enraged and player.vx * d.lead or 0)
    if not self.enraged then
        local a = self:area()
        x = math.max(a.x1 + 40, math.min(a.x2 - 40, x))
    end
    self.targetX = e.x + math.max(-d.range, math.min(d.range, x - e.x))
    self.dir = sign(self.targetX - e.x)
    self.airTime = 2 * d.vy / Boss.GRAVITY
    self.hitPlayer = false
    e.vy = -d.vy
    e.onGround = false
    e.movement.moveSpeed = math.abs(self.targetX - e.x) / self.airTime
    self:setState("POUNCE")
end

function STATES.POUNCE(self, ctx)
    local e = self.enemy
    self:strike(ctx.player)
    e.dropThroughTimer = 0.1
    if e.onGround and self.timer > 0.1 then
        self:setState("BRAKE")
        return { moveX = 0 }
    end
    return { moveX = math.abs(self.targetX - e.x) < 3 and 0 or self.dir }
end

-- Waves on a steady beat.
function STATES.STOMP(self)
    if self.timer >= self.def.stompGap then
        self:stomp()
    end
    return { moveX = 0 }
end

function Charger:stomp()
    local e = self.enemy
    self:spawnWaves(e.x, e.y + e.halfH, e.halfW)
    self.beats = self.beats - 1
    self:setState(self.beats > 0 and "STOMP" or "BRAKE")
end

function STATES.WINDUP(self, ctx)
    if not self.excited and self:noticeLure(ctx.lure) then
        -- A new target gets a full wind-up of its own, so it stays readable.
        self.move = "charge"
        self:beginWindup(self.targetX, self.windupTime, self.second)
    elseif self.timer >= self.windupTime and self.move == "stomp" then
        self.beats = self.enraged and 1 or self:roundDef().beats
        self:stomp()
    elseif self.timer >= self.windupTime and self.move == "gore" then
        self:gore(ctx.player)
    elseif self.timer >= self.windupTime and self.move == "pounce" then
        self:pounce(ctx.player)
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
    local falseStart = self.move == "lunge" and math.abs(e.x - self.chargeStartX) >= self.def.lungeRun
    if wallNear or falseStart or past >= self.def.overshoot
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
        elseif self.move == "lunge" then
            self.move, self.fast = "charge", true
            self:beginWindup(ctx.player.x, Boss.MIN_WINDUP, true) -- committed: it cannot brake
        elseif (self.chain or 0) > 0 and self:playerInReach(ctx.player) then
            self.chain = self.chain - 1
            self:beginWindup(ctx.player.x, self:windup(r.secondWindup), true)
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
    if self:playerInReach(p) and e.onGround and self.timer >= self:pace(r.rest) then
        if self:noticeLure(ctx.lure) then
            self:chargeToy(r.windup)
            return { moveX = 0 }
        elseif math.abs(p.x - e.x) <= r.chargeRange then
            self:startMove(p, r.windup)
            return { moveX = 0 }
        end
    end
    if not p.alive then
        return { moveX = 0 }
    end
    return (self:goTo(p.x, r.runSpeed))
end

function Charger:draw(tilemap)
    local st, e = self.state, self.enemy
    if st == "STOMP" then
        self:drawWaveZone(e.x, e.y + e.halfH, self.timer / self.def.stompGap)
        return
    elseif st == "POUNCE" or (st == "WINDUP" and self.move == "pounce") then
        -- The marker follows the player until it takes off.
        local x = st == "POUNCE" and self.targetX or self.playerX
        local floor = st == "POUNCE" and self.floorY or e.y + e.halfH
        self.floorY = floor
        self.drawZone(x - e.halfW, floor - e.size, e.size, e.size, st == "POUNCE" and 1 or self.timer / self.windupTime)
        return
    elseif st ~= "WINDUP" and st ~= "CHARGE" then
        return
    end
    if self.move == "stomp" then
        self:drawWaveZone(e.x, e.y + e.halfH, self.timer / self.windupTime)
        return
    elseif self.move == "gore" then
        local g = self.def.gore
        local w = e.halfW + g.reach
        self.drawZone(self.dir > 0 and e.x or e.x - w, e.y + e.halfH - g.height, w, g.height, self.timer / self.windupTime)
        return
    end
    local reach = math.max(0, (self.targetX - e.x) * self.dir) + self.def.overshoot
    reach = math.min(reach, self.move == "lunge" and self.def.lungeRun or self.def.maxCharge)
    reach = self:wallAhead(tilemap, self.dir, reach) or reach
    local x = self.dir > 0 and (e.x + e.halfW) or (e.x - e.halfW - reach)
    self.drawZone(x, e.y - e.halfH, reach, e.size, self.state == "CHARGE" and 0 or self.timer / self.windupTime)
end

return Charger
