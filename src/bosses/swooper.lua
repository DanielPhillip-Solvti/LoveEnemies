-- The Swooper: who else is in the way? Get a hedgehog into its flight path.
local Collision = require("src.collision")
local Boss = require("src.bosses.base")

local Swooper = Boss.extend()
local STATES = Swooper.STATES
local sign = Boss.sign

Swooper.netHint = "hold the plate down to drop the net: you, or a hedgehog and the toy"

Swooper.MOVE_HINTS = {
    drop = "it's diving straight down: sidestep once the mark stops, or leave a hedgehog there",
    feathers = "a stream of feathers, all aimed at you: keep running",
    loop = "high pass first: stay down, then jump the low one coming back",
}

function Swooper:attacking()
    local st = self.state
    return st == "WINDUP" or st == "VOLLEY" or st == "DROP"
        or (self.move == "loop" and (st == "DIVE" or st == "CHARGE"))
end

function Swooper:enragedHint()
    return "it's furious: jump its swoops, or let it hit a stump"
end

function Swooper:roundHint()
    if self.round == 1 then
        return "keep a hedgehog in the marked lane, and jump clear yourself"
    elseif self.round == 2 then
        return "it looks first: leave the hedgehog behind, let it walk in after the lane is marked"
    end
    return "it chains swoops and only looks before the first: use a later pass, or the toy"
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
    self.highPass = false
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

-- Each attack asks for a different movement:
--   swoop     along a lane on the ground       jump it, or leave a hedgehog in it
--   drop      straight down                    sidestep once the mark stops
--   feathers  a stream aimed where you are     keep running
--   loop      a high pass, then a low return   stay down, then jump
function Swooper:startMove(ctx, duration, toy)
    local p = ctx.player
    local opener = true
    self.move = "swoop"
    if not toy then
        self.move, opener = self:drawMove()
    end
    if self.move == "swoop" then
        self.chain = self:rollChain(opener)
        self:markLane(p, self:windup(duration))
        -- It checks the lane as it picks it. The toy makes it forget to.
        if not self.enraged and self:roundDef().looks and not toy and self:laneBlocked(ctx.enemies) then
            self:setState("BRAKE")
        end
        return
    end
    self.chain = 0
    if self.move == "loop" then
        self:markLane(p, self:windup(duration))
        self.laneY = self.floorY - self.def.loopHeight
        self.highPass = true
        return
    end
    self.windupTime = self:windup(duration)
    self.dropX = self:dropTarget(p)
    self.hitPlayer = false
    self:setState("WINDUP")
end

function Swooper:dropTarget(player)
    if self.enraged then
        return player.x + player.vx * 0.5
    end
    local a = self:area()
    return math.max(a.x1 + 40, math.min(a.x2 - 40, player.x))
end

function Swooper:throwFeather(ctx)
    local e, f, p = self.enemy, self.def.feathers, ctx.player
    local a = math.atan2(p.y - e.y, p.x - e.x)
    local c, s = math.cos(a), math.sin(a)
    ctx.combat.projectiles[#ctx.combat.projectiles + 1] = {
        owner = e, team = e.team, x = e.x + c * e.halfW, y = e.y + s * e.halfW,
        vx = c * f.speed, vy = s * f.speed, radius = 6, damage = f.damage, knockback = 90,
        life = 2.5, color = { 1.0, 0.85, 0.45 }, alive = true,
    }
end

-- One feather after another, each aimed at where the player is right then.
function STATES.VOLLEY(self, ctx)
    if self.timer >= self.def.feathers.gap then
        self:throwFeather(ctx)
        self.volley = self.volley - 1
        self:setState(self.volley > 0 and "VOLLEY" or "BRAKE")
    end
    return self:hold()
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
    if self:prowled() then
        self:startMove(ctx, r.windup, self:noticeLure(ctx.lure))
        return self:hold()
    end
    local side = sign(e.x - p.x)
    local x = p.x + side * self.def.prowlDistance
    if x < a.x1 + 40 or x > a.x2 - 40 then
        x = p.x - side * self.def.prowlDistance
    end
    return (self:goTo(x, self.def.prowlSpeed))
end

function STATES.WINDUP(self, ctx)
    local left = self.windupTime - self.timer
    if self.move == "drop" then
        -- Follows from above, then fixes on a spot with fair warning.
        if left > Boss.MIN_WINDUP * 0.75 then
            self.dropX = self:dropTarget(ctx.player)
        elseif left <= 0 then
            self:setState("DROP")
        end
        return (self:flyTo(self.dropX, self.floorY - self.def.hoverHeight, 900))
    elseif left <= 0 then
        if self.move == "feathers" then
            self:throwFeather(ctx)
            self.volley = self.def.feathers.count - 1
            self:setState("VOLLEY")
        else
            self:setState("DIVE")
        end
    end
    return self:hold()
end

-- Straight down. It sits stunned on the ground for a moment if it misses.
function STATES.DROP(self, ctx)
    self:strike(ctx.player)
    if self:tangle(ctx) then
        return self:hold()
    end
    local intent, arrived = self:flyTo(self.dropX, self.floorY - self.enemy.halfH - 1, self.def.dropSpeed)
    if arrived or self.timer > 0.8 then
        self:setState("BRAKE")
        return self:hold()
    end
    return intent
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
        if self.highPass and ctx.player.alive then
            self:markLane(ctx.player, Boss.MIN_WINDUP, true) -- and back again, low
            self.laneY = self.floorY - self.enemy.halfH
        elseif self.enraged then
            self:setState("ENRAGED")
        elseif (self.chain or 0) > 0 and self:playerInReach(ctx.player) then
            self.chain = self.chain - 1
            self:markLane(ctx.player, self:windup(r.secondWindup), true)
        else
            self:setState("BRAKE")
        end
        return self:hold()
    end
    return intent
end

function STATES.BRAKE(self)
    if self.timer >= self.def.brakeTime then
        self:setState(self.enraged and "ENRAGED" or "PROWL")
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
    if self.timer >= self:pace(r.rest) then
        local toy = self:noticeLure(ctx.lure)
        if toy or math.abs(p.x - e.x) <= r.chargeRange then
            self:startMove(ctx, r.windup, toy)
            return self:hold()
        end
    end
    return (self:goTo(p.x - sign(p.x - e.x) * 200, r.runSpeed))
end

function Swooper:draw()
    local st = self.state
    local e = self.enemy
    if (st == "WINDUP" or st == "DROP") and self.move == "drop" then
        self.drawZone(self.dropX - e.halfW, e.y, e.size, self.floorY - e.y, st == "DROP" and 1 or self.timer / self.windupTime)
        return
    elseif st == "WINDUP" and self.move == "feathers" then
        local aim = math.atan2(self.playerY - e.y, self.playerX - e.x)
        love.graphics.setColor(1.0, 0.85, 0.45, 0.3 + 0.6 * self.timer / self.windupTime)
        love.graphics.line(e.x, e.y, self.playerX, self.playerY)
        love.graphics.circle("line", self.playerX, self.playerY, 26 - 8 * self.timer / self.windupTime)
        for i = 1, self.def.feathers.count do
            love.graphics.circle("fill", e.x + math.cos(aim) * (30 + i * 14), e.y + math.sin(aim) * (30 + i * 14), 4)
        end
        return
    elseif st ~= "WINDUP" and st ~= "DIVE" and st ~= "CHARGE" then
        return
    end
    local x1, x2 = math.min(self.laneX0, self.laneX1), math.max(self.laneX0, self.laneX1)
    self.drawZone(x1 - e.halfW, self.laneY - e.halfH, x2 - x1 + e.size, e.size, st == "WINDUP" and self.timer / self.windupTime or 0)
    if st ~= "CHARGE" then
        love.graphics.line(e.x, e.y, self.laneX0, self.laneY)
    end
end

return Swooper
