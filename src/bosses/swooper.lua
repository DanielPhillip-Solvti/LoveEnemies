-- The Swooper: who else is in the way? Get a hedgehog into its flight path.
local Collision = require("src.collision")
local Boss = require("src.bosses.base")

local Swooper = Boss.extend()
local STATES = Swooper.STATES
local sign = Boss.sign

Swooper.netHint = "hold the plate down to drop the net: you, or a hedgehog and the toy"

function Swooper:enragedHint()
    return "it's furious: jump its swoops, or let it hit a stump"
end

function Swooper:roundHint()
    if self.round == 1 then
        return "keep a hedgehog in the marked lane, and jump clear yourself"
    elseif self.round == 2 then
        return "it looks first: leave the hedgehog behind, let it walk in after the lane is marked"
    end
    return "it swoops twice and only looks once: use the second pass, or the toy"
end

function Swooper:onAttach(tilemap)
    local e = self.enemy
    local tx, ty = tilemap:worldToTile(e.x, e.y)
    while ty < tilemap.rows and not tilemap:isFullSolidTile(tx, ty) do
        ty = ty + 1
    end
    self.floorY = select(2, tilemap:tileToWorldTopLeft(tx, ty))
    e.movement.flyAccel = 1e6 -- flight speed is set directly, so lanes are exact
end

function Swooper:playerInReach(player)
    if not player.alive then
        return false
    end
    local a = self:area()
    return self.enraged or (player.x > a.x1 - 48 and player.x < a.x2 + 48)
end

-- Straight flight to a point. Returns the intent and whether it has arrived.
function Swooper:flyTo(x, y, speed)
    local e = self.enemy
    local dx, dy = x - e.x, y - e.y
    local d = math.sqrt(dx * dx + dy * dy)
    e.dropThroughTimer = 0.1
    if d <= 6 then
        return self:hold(), true
    end
    e.movement.moveSpeed = math.min(speed, d * 30)
    return { moveX = dx / d, moveY = dy / d }, false
end

function Swooper:hold()
    self.enemy.vx, self.enemy.vy = 0, 0
    return { moveX = 0, moveY = 0 }
end

-- Shared RETREAT/WORN states call goTo; worn out, it flutters low over the plate.
function Swooper:goTo(x, speed)
    self.dir = sign(x - self.enemy.x)
    local height = self.state == "WORN" and self.def.limpHeight or self.def.hoverHeight
    return self:flyTo(x, self.floorY - height, speed)
end

function Swooper:helpers(enemies)
    local out = {}
    for _, o in ipairs(enemies) do
        if o ~= self.enemy and o.alive then
            o.hp = o.maxHp -- the fight needs them: they cannot be shot out of it
            out[#out + 1] = o
        end
    end
    return out
end

function Swooper:laneBlocked(enemies)
    local e = self.enemy
    local x1, x2 = math.min(self.laneX0, self.laneX1), math.max(self.laneX0, self.laneX1)
    for _, o in ipairs(self:helpers(enemies)) do
        if o.x + o.halfW > x1 - e.halfW and o.x - o.halfW < x2 + e.halfW
           and math.abs(o.y - self.laneY) < e.halfH + o.halfH then
            return true
        end
    end
    return false
end

-- Marks a level lane through the target; it is fixed from this moment on.
function Swooper:markLane(player, duration, second)
    local e, d = self.enemy, self.def
    self.second = second == true
    local tx = self.excited and self.targetX or player.x
    self.dir = sign(tx - e.x)
    -- Skims the ground, so creatures can block it, unless you are up on a ledge.
    local onLedge = player.onGround and not self.excited
    self.laneY = (onLedge and math.min(self.floorY, player.y + player.halfH) or self.floorY) - e.halfH
    local past = self.enraged and d.enraged.overshoot or d.laneAfter
    self.laneX0 = self.second and e.x or tx - self.dir * d.laneBefore
    self.laneX1 = tx + self.dir * past
    if not self.enraged then
        local a = self:area()
        local lo, hi = a.x1 + e.halfW + 4, a.x2 - e.halfW - 4
        self.laneX0 = math.max(lo, math.min(hi, self.laneX0))
        self.laneX1 = math.max(lo, math.min(hi, self.laneX1))
    end
    self.windupTime = duration
    self.hitPlayer = false
    self:setState("WINDUP")
end

function Swooper:tangle(ctx)
    local e = self.enemy
    for _, o in ipairs(self:helpers(ctx.enemies)) do
        if Collision.aabbOverlap(e.x, e.y, e.halfW, e.halfH, o.x, o.y, o.halfW, o.halfH) then
            o.vx, o.vy = self.dir * 160, -220
            self:hold()
            self:crash(ctx.player)
            return true
        end
    end
    return false
end

function STATES.PROWL(self, ctx)
    local r, e, p = self:roundDef(), self.enemy, ctx.player
    local a = self:area()
    if not self:playerInReach(p) then
        self.timer = 0
        return (self:goTo((a.x1 + a.x2) * 0.5, self.def.prowlSpeed))
    end
    if self.timer >= r.prowlTime then
        local toy = self:noticeLure(ctx.lure)
        self:markLane(p, r.windup)
        -- It checks the lane as it picks it. The toy makes it forget to.
        if r.looks and not toy and self:laneBlocked(ctx.enemies) then
            self:setState("BRAKE")
        end
        return self:hold()
    end
    local side = sign(e.x - p.x)
    local x = p.x + side * self.def.prowlDistance
    if x < a.x1 + 40 or x > a.x2 - 40 then
        x = p.x - side * self.def.prowlDistance
    end
    return (self:goTo(x, self.def.prowlSpeed))
end

function STATES.WINDUP(self)
    if self.timer >= self.windupTime then
        self:setState("DIVE")
    end
    return self:hold()
end

function STATES.DIVE(self, ctx)
    self:strike(ctx.player)
    if self:tangle(ctx) then
        return self:hold()
    end
    local intent, arrived = self:flyTo(self.laneX0, self.laneY, self:speed())
    if arrived or self.timer > 1.5 then
        self:setState("CHARGE")
    end
    return intent
end

function Swooper:speed()
    return (self.enraged and self.def.enraged or self:roundDef()).speed
end

function STATES.CHARGE(self, ctx)
    self:strike(ctx.player)
    if self:tangle(ctx) then
        return self:hold()
    end
    if self:wallAhead(ctx.tilemap, self.dir, 4) then
        self:crash(ctx.player) -- lanes stop short of stumps unless it is furious
        return self:hold()
    end
    local intent, arrived = self:flyTo(self.laneX1, self.laneY, self:speed())
    if arrived or self.timer > 2.5 then
        self.excited = false
        local r = self:roundDef()
        if self.enraged then
            self:setState("ENRAGED")
        elseif r.double and not self.second and self:playerInReach(ctx.player) then
            self:markLane(ctx.player, r.secondWindup, true)
        else
            self:setState("BRAKE")
        end
        return self:hold()
    end
    return intent
end

function STATES.BRAKE(self)
    if self.timer >= self.def.brakeTime then
        self:setState("PROWL")
    end
    return self:hold()
end

-- Knocked out of the air: drop to the ground, then the shared dizzy rules.
function STATES.DIZZY(self, ctx)
    Boss.STATES.DIZZY(self, ctx)
    local e = self.enemy
    return (self:flyTo(e.x, self.floorY - e.halfH - 1, 320))
end

function STATES.ENRAGED(self, ctx)
    local e, p, r = self.enemy, ctx.player, self.def.enraged
    local obj = ctx.objective
    if obj and obj.state == "loose" and obj.bone then
        return (self:flyTo(obj.bone.x, math.min(obj.bone.y, self.floorY - e.halfH - 1), r.fetchSpeed))
    end
    if not p.alive then
        return self:hold()
    end
    if self.timer >= r.rest and (math.abs(p.x - e.x) <= r.chargeRange or self:noticeLure(ctx.lure)) then
        self:markLane(p, r.windup)
        return self:hold()
    end
    return (self:goTo(p.x - sign(p.x - e.x) * 200, r.runSpeed))
end

function Swooper:draw()
    local st = self.state
    if st ~= "WINDUP" and st ~= "DIVE" and st ~= "CHARGE" then
        return
    end
    local e = self.enemy
    local x1, x2 = math.min(self.laneX0, self.laneX1), math.max(self.laneX0, self.laneX1)
    self.drawZone(x1 - e.halfW, self.laneY - e.halfH, x2 - x1 + e.size, e.size, st == "WINDUP" and self.timer / self.windupTime or 0)
    if st ~= "CHARGE" then
        love.graphics.line(e.x, e.y, self.laneX0, self.laneY)
    end
end

return Swooper
