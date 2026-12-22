-- The Burrower: where will it come up? Slam the lid on the hole it has chosen.
-- While `enemy.burrowed` is set the actor is parked, unseen and untouchable, and
-- `tunnelX` is where the boss really is.
local Collision = require("src.collision")
local Combat = require("src.combat")
local Boss = require("src.bosses.base")

local Burrower = Boss.extend()
local STATES = Burrower.STATES
local sign = Boss.sign

Burrower.netHint = "it can't dig: bark at the lair bell to drop the net"

Burrower.MOVE_HINTS = {
    ambush = "it's hunting you and no lid will stop it: keep running",
    quake = "shut the lid, or jump the shockwaves",
    rocks = "shut the lid, or step into a gap between the rocks and stay put",
}

function Burrower:attacking()
    return self.state == "WINDUP" or #self.rocks > 0
        or (self.state == "BRAKE" and self.move == "ambush" and (self.strikes or 1) > 1)
end

function Burrower:enragedHint()
    return "it's furious and digs up ahead of you: stop or double back"
end

function Burrower:roundHint()
    if self.round == 1 then
        return "when a hole rumbles, pull its lever to shut the lid on it"
    elseif self.round == 2 then
        return "it feints now: bark at the bell once it settles on a hole"
    end
    return "it chains strikes: shoot the bell above the rumbling hole"
end

function Burrower:onAttach()
    self.homeY = self.enemy.y
    self.tunnelX = self.enemy.x
    self:dig()
end

function Burrower:dig()
    self.enemy.burrowed = true
    self.tunnelX = self.enemy.x
    self.hole = nil
end

function Burrower:surface(x)
    local e = self.enemy
    e.x, e.y = x, self.homeY
    e.vx, e.vy = 0, 0
    e.burrowed = false
    self.tunnelX = x
end

function Burrower:lidShut(hole)
    return self.hazards.channelOn[hole.channel] == true
end

function Burrower:pickHole(x, avoid)
    local a = self:area()
    local best
    for _, h in ipairs(self.holes) do
        if h ~= avoid and h.x > a.x1 and h.x < a.x2 and not self:lidShut(h)
           and (not best or math.abs(h.x - x) < math.abs(best.x - x)) then
            best = h
        end
    end
    return best
end

-- Moves underground; stumps are no obstacle. Returns true on arrival.
function Burrower:tunnel(x, speed, dt)
    local dx = x - self.tunnelX
    local step = speed * dt
    if math.abs(dx) <= step then
        self.tunnelX = x
        return true
    end
    self.dir = sign(dx)
    self.tunnelX = self.tunnelX + self.dir * step
    return false
end

function Burrower:rumble(x, duration)
    self.targetX = x
    self.windupTime = duration
    self:setState("WINDUP")
end

-- Each attack asks for a different movement:
--   hole    from a lidded hole              shut the lid, or stay clear
--   quake   the same, with shockwaves       jump them
--   rocks   the same, with falling rocks    one step into a gap, then stay put
--   ambush  strikes under you, no lid       keep running
function Burrower:chooseMove()
    local opener
    self.move, opener = self:drawMove()
    local ambush = self.move == "ambush"
    self.chain = ambush and 0 or self:rollChain(opener)
    self.feints = 0
    self.strikes = ambush and self:roundDef().strikes or 1
    if self:roundDef().feints and not ambush then
        self.feints = opener and 1 or love.math.random(0, 2)
    end
end

function Burrower:erupt(player)
    local d, e = self.def.charge, self.enemy
    self:surface(self.targetX)
    local dx = player.x - e.x
    local radius = self.move == "ambush" and d.ambushRadius or d.radius
    if player.alive and math.abs(dx) <= radius and math.abs(player.y - e.y) <= d.height then
        Combat.applyDamage(player, d.damage, sign(dx), -1, d.knockback)
    end
    if self.move == "quake" then
        self:spawnWaves(e.x, e.y + e.halfH, d.radius)
    elseif self.move == "rocks" then
        self:throwRocks(player)
    end
    self:setState("BRAKE")
end

-- A row of rocks with one right over the player, so a small step finds a gap.
function Burrower:throwRocks(player)
    local r, a = self.def.rocks, self:area()
    for i = -r.each, r.each do
        local x = player.x + i * r.spacing
        if self.enraged or (x > a.x1 and x < a.x2) then
            self.rocks[#self.rocks + 1] = { x = x, t = 0 }
        end
    end
end

function Burrower:afterState(dt)
    local r = self.def.rocks
    local p, floor = self.player, self.homeY + self.enemy.halfH
    for i = #self.rocks, 1, -1 do
        local rock = self.rocks[i]
        rock.t = rock.t + dt
        local fall = (rock.t - r.delay) / r.fall
        rock.y = floor - r.size - r.from * (1 - math.max(0, fall))
        if fall > 0 and p.alive and not rock.hit and math.abs(p.x - rock.x) < r.size + p.halfW
           and math.abs(p.y - rock.y) < r.size + p.halfH then
            rock.hit = true
            Combat.applyDamage(p, r.damage, sign(p.x - rock.x), -0.3, r.knockback)
        end
        if fall >= 1 then
            table.remove(self.rocks, i)
        end
    end
end

-- PROWL is the tunnelling state: choose a hole, go there, then rumble.
function STATES.PROWL(self, ctx)
    local r, p = self:roundDef(), ctx.player
    if not self.enemy.burrowed then
        self:dig()
    end
    if not self:playerInReach(p) then
        self.timer, self.hole = 0, nil
        local a = self:area()
        self:tunnel((a.x1 + a.x2) * 0.5, self.def.tunnelSpeed, ctx.dt)
        return { moveX = 0 }
    end
    if not self.move then
        self:chooseMove()
    end
    if self:noticeLure(ctx.lure) then
        self.excited = false
        self.move = self.move == "ambush" and "hole" or self.move
        self.hole = self:pickHole(self.targetX)
    end
    if self.move == "ambush" then
        local a = self:area()
        local x = math.max(a.x1 + 40, math.min(a.x2 - 40, p.x))
        if self:tunnel(x, self.def.tunnelSpeed, ctx.dt) and self:prowled() and self:clearAt(ctx.tilemap, x) then
            self:rumble(x, self:windup(r.windup * self.def.ambushScale))
        end
        return { moveX = 0 }
    end
    if self.hole and self:lidShut(self.hole) then
        self.hole = nil -- shut too early: it notices and goes elsewhere
    end
    self.hole = self.hole or self:pickHole(p.x, self.avoid) or self:pickHole(p.x)
    if self.hole and self:tunnel(self.hole.x, self.def.tunnelSpeed, ctx.dt) and (self.second or self:prowled()) then
        self:rumble(self.hole.x, self:windup(self.second and r.secondWindup or r.windup))
    end
    return { moveX = 0 }
end

function STATES.WINDUP(self, ctx)
    local r = self:roundDef()
    if self.enraged then
        if self.timer >= self.windupTime then
            self:erupt(ctx.player)
        end
        return { moveX = 0 }
    end
    if (self.feints or 0) > 0 and self.timer >= self.windupTime * 0.6 then
        self.feints = self.feints - 1
        local other = self:pickHole(ctx.player.x, self.hole)
        if other then
            self.hole = other
            self:setState("PROWL")
            return { moveX = 0 }
        end
    end
    if self.timer >= self.windupTime then
        if self.move ~= "ambush" and self:lidShut(self.hole) then
            self.second, self.avoid, self.move = false, nil, nil
            self:surface(self.hole.x)
            self:crash(ctx.player)
        else
            self:erupt(ctx.player)
        end
    end
    return { moveX = 0 }
end

function STATES.BRAKE(self, ctx)
    if self.move == "ambush" and (self.strikes or 1) > 1 and self.timer >= self.def.ambushPause then
        -- Straight back under, and up again wherever the player is now.
        local a = self:area()
        local x = ctx.player.x
        if not self.enraged then
            x = math.max(a.x1 + 40, math.min(a.x2 - 40, x))
        end
        if ctx.player.alive and self:clearAt(ctx.tilemap, x) then
            self.strikes = self.strikes - 1
            self:dig()
            self.tunnelX = x
            self:rumble(x, Boss.MIN_WINDUP)
            return { moveX = 0 }
        end
    end
    if self.timer >= self.def.brakeTime then
        self.second = not self.enraged and (self.chain or 0) > 0
        self.avoid = self.second and self.hole or nil
        if self.second then
            self.chain = self.chain - 1 -- follows without a pause
        else
            self.move = nil
        end
        self:dig()
        self:setState(self.enraged and "ENRAGED" or "PROWL")
    end
    return { moveX = 0 }
end

function STATES.RETREAT(self, ctx)
    if not self.enemy.burrowed then
        self:dig()
    end
    self.second, self.avoid, self.move = false, nil, nil
    local a = self:area()
    if self:tunnel((a.x1 + a.x2) * 0.5, self.def.retreatSpeed, ctx.dt) then
        self:setState("PROWL")
    end
    return { moveX = 0 }
end

function STATES.ENRAGED(self, ctx)
    local e, p, r = self.enemy, ctx.player, self.def.enraged
    local obj = ctx.objective
    if obj and obj.state == "loose" and obj.bone then
        if not e.burrowed then
            return (self:goTo(obj.bone.x, r.fetchSpeed))
        elseif self:tunnel(obj.bone.x, r.fetchSpeed, ctx.dt) and self:clearAt(ctx.tilemap, self.tunnelX) then
            self:surface(self.tunnelX)
        end
        return { moveX = 0 }
    end
    if not e.burrowed then
        self:dig()
    end
    if p.alive then
        if not self.move then
            -- Usually where you will be if you just keep running, sometimes short of it.
            self.move = self:drawMove()
            self.strikes = 1
            self.lead = love.math.random() < 0.7 and 1 or 0.35
        end
        local ahead = p.x + p.vx * r.windup * self.lead
        local close = math.abs(ahead - self.tunnelX) <= r.chargeRange
        self:tunnel(ahead, r.runSpeed, ctx.dt)
        if close and self.timer >= self:pace(r.rest) and self:clearAt(ctx.tilemap, ahead) then
            self.tunnelX = ahead
            self:rumble(ahead, r.windup)
        end
    end
    return { moveX = 0 }
end

function Burrower:clearAt(tilemap, x)
    return not Collision.overlapsSolid(tilemap, x, self.homeY - 1, self.enemy.halfW, self.enemy.halfH - 1)
end

function Burrower:draw()
    local e = self.enemy
    local floor = self.homeY + e.halfH
    for _, h in ipairs(self.holes) do
        love.graphics.setColor(0.05, 0.04, 0.03, 1.0)
        love.graphics.ellipse("fill", h.x, floor + 4, 40, 9)
        love.graphics.setColor(0.62, 0.44, 0.26, 1.0)
        if self.hazards and self:lidShut(h) then
            love.graphics.rectangle("fill", h.x - 44, floor - 6, 88, 10, 3, 3)
        else
            love.graphics.rectangle("fill", h.x + 40, floor - 34, 8, 36, 3, 3)
        end
        love.graphics.print(h.channel, h.x - 4, floor + 14)
    end
    if e.burrowed then
        love.graphics.setColor(0.50, 0.36, 0.22, 1.0)
        love.graphics.ellipse("fill", self.tunnelX, floor, 26, 10)
    end
    for _, rock in ipairs(self.rocks) do
        local r = self.def.rocks
        self.drawZone(rock.x - r.size, floor - 10, r.size * 2, 10, rock.t / r.delay)
        if rock.y and rock.t > r.delay then
            love.graphics.setColor(0.60, 0.55, 0.50, 1.0)
            love.graphics.rectangle("fill", rock.x - r.size, rock.y - r.size, r.size * 2, r.size * 2, 5, 5)
        end
    end
    if self.state == "WINDUP" then
        local d = self.def.charge
        local radius = self.move == "ambush" and d.ambushRadius or d.radius
        if self.move == "quake" then
            self:drawWaveZone(self.targetX, floor, self.timer / self.windupTime)
        end
        if self.move == "rocks" then
            self.drawZone(self.targetX - 14, floor - d.height - 60, 28, 60, self.timer / self.windupTime)
        end
        self.drawZone(self.targetX - radius, floor - d.height, radius * 2, d.height, self.timer / self.windupTime)
    end
end

return Burrower
