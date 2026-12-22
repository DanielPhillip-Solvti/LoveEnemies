-- Rules every boss shares: puff, rounds, retreating, being worn out, netted and
-- furious. A kind (src/bosses/<id>.lua) inherits from this and adds its own
-- attack states. A boss stands in for an enemy's `ai` and uses no nav graph. Its
-- choice of attack and pauses are random; what an attack does never is.
local Collision = require("src.collision")
local Combat = require("src.combat")

local Boss = {}
Boss.__index = Boss
Boss.STATES = {}

Boss.GRAVITY = 1150
Boss.HOP_VY = 500
Boss.STEP_CLEARANCE = 20 -- walls lower than this are steps, not something to crash into

local function sign(v)
    return v < 0 and -1 or 1
end
Boss.sign = sign

-- New kind: inherits methods from Boss and states from Boss.STATES.
function Boss.extend()
    local kind = setmetatable({}, { __index = Boss })
    kind.__index = kind
    kind.STATES = setmetatable({}, { __index = Boss.STATES })
    return kind
end

function Boss:setState(state)
    self.state = state
    self.timer = 0
    self.wait = nil
end

---------------------------------------------------------------------------
-- Variety and pace

-- Next attack from a shuffled bag of the round's `moves`. Every bag holds the
-- signature attack (moves[1]), so the way to tire it always comes round again,
-- and a round opens with it so the lesson is seen first.
-- Returns the move and whether it is that opener.
function Boss:drawMove()
    local moves = (self.enraged and self.def.enraged or self:roundDef()).moves
    local key = self.enraged and "enraged" or self.round
    local opener = self.bagKey ~= key
    if opener or #self.bag == 0 then
        self.bagKey = key
        self.bag = {}
        for i = opener and 2 or 1, #moves do
            table.insert(self.bag, love.math.random(#self.bag + 1), moves[i])
        end
        -- The next one is taken from the end: no special attack twice running.
        if #self.bag > 1 and self.bag[#self.bag] == self.move and self.move ~= moves[1] then
            self.bag[1], self.bag[#self.bag] = self.bag[#self.bag], self.bag[1]
        end
        if opener then
            -- Something special comes second, so no round is over before it shows.
            for i, move in ipairs(self.bag) do
                if move ~= moves[1] then
                    self.bag[i], self.bag[#self.bag] = self.bag[#self.bag], move
                    break
                end
            end
            self.specials = 0
            return moves[1], true
        end
    end
    -- However many specials a round has, never more than three before the
    -- signature gives the player another chance to tire it.
    local signature = moves[1]
    if (self.specials or 0) >= 3 and self.bag[#self.bag] ~= signature then
        self.specials = 0
        for i, move in ipairs(self.bag) do
            if move == signature then
                table.remove(self.bag, i)
                break
            end
        end
        return signature, false
    end
    local move = table.remove(self.bag)
    self.specials = move == signature and 0 or (self.specials or 0) + 1
    return move, false
end

-- 0 when fresh, 1 when nearly worn out (or late in the chase home).
function Boss:heat()
    if self.enraged then
        return math.min(1, (self.chaseTime or 0) / self.def.enraged.heatTime)
    end
    local max = self:maxPuff()
    return max > 1 and math.min(1, (max - self.puff) / (max - 1)) or 0
end

-- Scales a pause: hotter bosses wait less.
function Boss:pace(seconds)
    return seconds * (1 - 0.45 * self:heat())
end

Boss.MIN_WINDUP = 0.6 -- however angry it gets, every attack can be read
function Boss:windup(seconds)
    return math.max(Boss.MIN_WINDUP, seconds * (1 - 0.2 * self:heat()))
end

-- The pause before its next attack: uneven, so it cannot be timed by rote.
function Boss:prowled()
    self.wait = self.wait or self:pace(self:roundDef().prowlTime) * (0.7 + 0.6 * love.math.random())
    return self.timer >= self.wait
end

-- How many extra attacks follow straight on, in rounds that chain them.
function Boss:rollChain(opener)
    if self.enraged or not self:roundDef().double then
        return 0
    end
    return opener and 1 or love.math.random(1, 2)
end

---------------------------------------------------------------------------
-- Shockwaves: low ripples along the ground, to be jumped

-- Stumps stop a wave, so they are cover.
local function waveBlocked(tilemap, x, floorY)
    return Collision.overlapsSolid(tilemap, x, floorY - 14, 4, 8)
end

function Boss:spawnWaves(x, floorY, offset)
    for _, dir in ipairs({ -1, 1 }) do
        self.waves[#self.waves + 1] = { x = x + dir * offset, y = floorY, dir = dir, left = self.def.wave.reach }
    end
end

function Boss:updateWaves(dt, player, tilemap)
    local w = self.def.wave
    for i = #self.waves, 1, -1 do
        local wave = self.waves[i]
        local step = w.speed * dt
        wave.x = wave.x + wave.dir * step
        wave.left = wave.left - step
        if player.alive and not wave.hit and math.abs(player.x - wave.x) < 10 + player.halfW
           and player.y + player.halfH > wave.y - w.height and player.y < wave.y then
            wave.hit = true
            Combat.applyDamage(player, w.damage, wave.dir, -0.7, w.knockback)
        end
        if wave.left <= 0 or waveBlocked(tilemap, wave.x, wave.y) then
            table.remove(self.waves, i)
        end
    end
end

function Boss:drawWaves()
    for _, wave in ipairs(self.waves) do
        local h = self.def.wave.height
        love.graphics.setColor(1.0, 0.72, 0.30, 0.9)
        love.graphics.polygon("fill", wave.x - 12, wave.y, wave.x + 12, wave.y, wave.x + wave.dir * 6, wave.y - h)
    end
end

-- The tell for waves: a low band along the ground on both sides.
-- How far something can travel along the ground before a wall stops it.
function Boss:groundReach(x, floorY, dir, maxDist)
    local d = 0
    while d < maxDist and not waveBlocked(self.tilemap, x + dir * d, floorY) do
        d = d + 8
    end
    return math.min(d, maxDist)
end

function Boss:drawWaveZone(x, floorY, progress)
    local w = self.def.wave
    local left, right = self:groundReach(x, floorY, -1, w.reach), self:groundReach(x, floorY, 1, w.reach)
    self.drawZone(x - left, floorY - w.height, left + right, w.height, progress)
end

function Boss:roundDef()
    return self.def.rounds[self.round]
end

function Boss:maxPuff()
    return self:roundDef().puff
end

function Boss:area()
    return self.areas[math.min(self.round, #self.areas)]
end

function Boss:describe()
    return string.format("%s r%d puff%d%s", self.state, self.round, self.puff, self.enraged and " enraged" or "")
end

-- Shared hints; kinds answer for their own rounds in roundHint/enragedHint.
Boss.MOVE_HINTS = {} -- shown while winding up a special attack

-- True while the current attack still has to be dodged, so its hint stays up.
function Boss:attacking()
    return self.state == "WINDUP"
end

function Boss:hint()
    local st = self.state
    if st == "NETTED" then
        return "the net won't hold for long: grab the bone and run home"
    elseif self.enraged then
        return self:attacking() and self.MOVE_HINTS[self.move] or self:enragedHint()
    elseif st == "WORN" then
        return "worn out! " .. self.netHint
    elseif st == "DIZZY" then
        return "dizzy: hit it or bark to tire it further"
    elseif st == "RETREAT" then
        return "it's falling back: follow it"
    elseif self:attacking() and self.MOVE_HINTS[self.move] then
        return self.MOVE_HINTS[self.move]
    end
    return self:roundHint()
end

---------------------------------------------------------------------------
-- Hooks other modules call on an enemy's `ai`

function Boss:setCarrier(flag)
    if not flag and self.enemy.captured then
        self.waves, self.rocks = {}, {}
        self:setState("NETTED")
    elseif flag and self.enraged then
        -- It got the bone back: one puff left, back to the last area.
        self.enraged = false
        self.chaseTime = 0
        self.round = #self.def.rounds
        self.puff = 1
        self:setState("RETREAT")
    end
end

function Boss:punish()
    if self.state == "DIZZY" and not self.punished and not self.enraged then
        self.punished = true
        self.puff = math.max(0, self.puff - 1)
    end
end

function Boss:provoke()
    self:punish()
end

function Boss:reactToEcho()
    -- Too heavy to shove: undo the push the bark just applied.
    local e = self.enemy
    e.vx = self.lastVx or 0
    e.vy = self.lastVy or 0
    if not self:onEcho() then
        self:punish()
    end
end

-- Kinds return true when the bark did something other than a dizzy punish.
function Boss:onEcho() end

function Boss:interruptSteal() end

function Boss:drawDebug() end

---------------------------------------------------------------------------
-- Senses

-- Distance to the next real wall ahead, or nil if there is none within maxDist.
function Boss:wallAhead(tilemap, dir, maxDist)
    local e = self.enemy
    local halfH = e.halfH - Boss.STEP_CLEARANCE * 0.5
    local y = e.y - Boss.STEP_CLEARANCE * 0.5
    local d = 2
    while true do
        if Collision.overlapsSolid(tilemap, e.x + dir * d, y, e.halfW, halfH) then
            return d
        end
        if d >= maxDist then
            return nil
        end
        d = math.min(maxDist, d + 12)
    end
end

function Boss:noticeLure(lure)
    if lure and lure.active and lure.id ~= self.usedLure
       and math.abs(lure.x - self.enemy.x) <= lure:getNoticeRadius() then
        self.usedLure = lure.id
        self.excited = true
        self.targetX = lure.x
        return true
    end
    return false
end

function Boss:playerInReach(player)
    if not player.alive or math.abs(player.y - self.enemy.y) > self.def.laneHeight then
        return false
    end
    if self.enraged then
        return true
    end
    local a = self:area()
    return player.x > a.x1 - 48 and player.x < a.x2 + 48
end

---------------------------------------------------------------------------
-- Actions

function Boss:crash(player)
    self.crashes = self.crashes + 1
    self.punished = false
    self.excited = false
    self.enemy.vx = 0
    if not self.enraged then
        self.puff = math.max(0, self.puff - 1)
    end
    local c = self.def.crash
    local e = self.enemy
    local dx = player.x - (e.x + self.dir * e.halfW)
    if player.alive and player.onGround and not self.hitPlayer
       and math.abs(dx) <= c.radius and math.abs(player.y - e.y) <= c.radius then
        Combat.applyDamage(player, c.damage, sign(dx), -0.6, c.knockback)
    end
    self:setState("DIZZY")
end

-- Body contact while attacking; lands at most once per attack.
function Boss:strike(player)
    local e = self.enemy
    if not self.hitPlayer and player.alive
       and Collision.aabbOverlap(e.x, e.y, e.halfW, e.halfH, player.x, player.y, player.halfW, player.halfH) then
        self.hitPlayer = true
        Combat.applyDamage(player, self.def.charge.damage, self.dir, -0.5, self.def.charge.knockback)
    end
end

-- Walks or runs towards x, hopping stumps. Returns the intent and whether it arrived.
function Boss:goTo(x, speed)
    local e = self.enemy
    if math.abs(x - e.x) <= 10 then
        return { moveX = 0 }, true
    end
    local dir = sign(x - e.x)
    self.dir = dir
    e.movement.moveSpeed = speed
    local blocked = (dir > 0 and e.onWallRight) or (dir < 0 and e.onWallLeft)
    if blocked and e.onGround then
        e.vy = -Boss.HOP_VY
        e.onGround = false
    end
    return { moveX = dir }, false
end

-- Furious bosses go for a loose bone first. Returns an intent, or nil.
function Boss:fetchBone(ctx)
    local obj = ctx.objective
    if obj and obj.state == "loose" and obj.bone and math.abs(obj.bone.x - self.enemy.x) > 12 then
        return (self:goTo(obj.bone.x, self.def.enraged.fetchSpeed))
    end
end

---------------------------------------------------------------------------
-- States: each returns an intent

local STATES = Boss.STATES

function STATES.DIZZY(self)
    local limit = self.enraged and self.def.enraged.dizzyTime or self.def.dizzyTime
    if self.timer >= limit then
        if self.enraged then
            self:setState("ENRAGED")
        elseif self.puff > 0 then
            self:setState("PROWL")
        elseif self.round < #self.def.rounds then
            self.round = self.round + 1
            self.puff = self:maxPuff()
            self:setState("RETREAT")
        else
            self.restTime = 0
            self:setState("WORN")
        end
    end
    return { moveX = 0 }
end

function STATES.RETREAT(self)
    local a = self:area()
    local intent, arrived = self:goTo((a.x1 + a.x2) * 0.5, self.def.retreatSpeed)
    if arrived then
        self:setState("PROWL")
    end
    return intent
end

function STATES.WORN(self, ctx)
    local intent, arrived = self:goTo(self.lairX, self.def.limpSpeed)
    if arrived then
        self.restTime = self.restTime + ctx.dt
        if self.restTime >= self.def.lairRest then
            self.puff = 1
            self:setState("RETREAT")
        end
    end
    return intent
end

-- Only runs once the net has let go: captured enemies are not updated.
function STATES.NETTED(self)
    self.enraged = true
    self.excited = false
    self:setState("ENRAGED")
    return { moveX = 0 }
end

-- Same signature as AI:update (plus hazards) so the enemy loop does not need to know.
function Boss:update(dt, player, enemies, tilemap, combat, objective, _, lure, hazards)
    local e = self.enemy
    e.hp = e.maxHp -- a boss is tired out and netted, never shot down
    self.timer = self.timer + dt
    self.hazards = hazards
    self.tilemap = tilemap
    self.player = player
    self.playerX, self.playerY = player.x, player.y
    if self.enraged then
        self.chaseTime = (self.chaseTime or 0) + dt
    end
    local intent = self.STATES[self.state](self, {
        dt = dt, player = player, enemies = enemies, tilemap = tilemap, objective = objective, lure = lure, combat = combat,
    })
    self:updateWaves(dt, player, tilemap)
    e.netProof = self.state ~= "WORN"
    self:afterState(dt)
    self.lastVx, self.lastVy = e.vx, e.vy
    intent.aimX = e.x + self.dir * 50
    intent.aimY = e.y
    return intent
end

function Boss:afterState() end

---------------------------------------------------------------------------
-- Placeholder drawing

-- A marked danger area; brightens as `progress` (0..1) reaches the attack.
function Boss.drawZone(x, y, w, h, progress)
    love.graphics.setColor(1.0, 0.35, 0.25, 0.08 + 0.22 * math.max(0, math.min(1, progress)))
    love.graphics.rectangle("fill", x, y, w, h)
    love.graphics.setColor(1.0, 0.45, 0.30, 0.8)
    love.graphics.rectangle("line", x, y, w, h)
end

function Boss:drawPips()
    if self.enraged or self.state == "NETTED" then
        return
    end
    local e = self.enemy
    local n = self:maxPuff()
    for i = 1, n do
        local x = e.x + (i - (n + 1) * 0.5) * 14
        love.graphics.setColor(1.0, 0.80, 0.35, 1.0)
        love.graphics.circle(i <= self.puff and "fill" or "line", x, e.y - e.halfH - 44, 5)
    end
end

return Boss
