-- Autoplayer for chase levels. Same surface as the main Bot; Autoplayer.new
-- picks it. It never stops to think: a few times a second it tries a handful of
-- jump timings on a copy of the player, using the real movement, platform and
-- hazard code (springs and spikes included), and follows the one that gets furthest without being burnt.
local Hazards = require("src.hazards")
local Platforms = require("src.platforms")
local Collision = require("src.collision")

local ChaseBot = {}
ChaseBot.__index = ChaseBot

local DT = 1 / 60
-- Hazards that act on their own; channel devices are not used in chase levels.
local GHOST_KINDS = { lava = true, fireball = true, shifter = true, spike = true, bounce = true }
local HORIZON = 100     -- frames looked ahead
local REPLAN = 8        -- frames between plans
local FIRE_RANGE = 520
local BODY_FRAMES = 45  -- how far ahead an enemy's course is worth guessing
local BODY_COST = 130   -- px of progress worth giving up to stay clear of an enemy

local function copy(t)
    local out = {}
    for k, v in pairs(t) do
        out[k] = v
    end
    return setmetatable(out, getmetatable(t))
end

-- Plans are { wait, jump, hold, second }: frames to stand still, then frame of
-- the first jump, how long to hold it, and frames until the air jump.
local PLANS = {}
for _, wait in ipairs({ 0, 14, 30 }) do
    PLANS[#PLANS + 1] = { wait = wait }
    for _, jump in ipairs({ 0, 6, 12, 20 }) do
        for _, hold in ipairs({ 6, 30 }) do
            PLANS[#PLANS + 1] = { wait = wait, jump = wait + jump, hold = hold }
            for _, second in ipairs({ 16, 28, 42 }) do
                PLANS[#PLANS + 1] = { wait = wait, jump = wait + jump, hold = hold, second = second }
            end
        end
    end
end

function ChaseBot.new(sim)
    return setmetatable({
        sim = sim, log = {}, lastMissionKind = "run",
        plan = nil, age = 0,
    }, ChaseBot)
end

function ChaseBot:note(text)
    self.log[#self.log + 1] = string.format("%.2fs %s", self.sim.elapsed or 0, text)
end

local function planIntent(plan, frame, dir, out)
    out.moveX = frame >= plan.wait and dir or 0
    out.jumpPressed, out.jumpHeld = false, false
    if plan.jump then
        local t = frame - plan.jump
        out.jumpPressed = t == 0 or (plan.second ~= nil and t == plan.second)
        out.jumpHeld = (t >= 0 and t < plan.hold) or (plan.second ~= nil and t >= plan.second and t < plan.second + 30)
    end
    return out
end

-- Everything near the player, copied once per plan so trying it changes nothing.
local function ghostWorld(sim)
    local p = sim.player
    local x0, x1 = p.x - 250, p.x + 750
    local ghost = copy(p)
    ghost.onDamaged = nil
    local platforms = setmetatable({ list = {}, time = sim.platforms.time }, Platforms)
    for _, plat in ipairs(sim.platforms.list) do
        if plat.x + plat.halfW > x0 and plat.x - plat.halfW < x1 or plat == p.standingPlatform then
            local c = copy(plat)
            platforms.list[#platforms.list + 1] = c
            if plat == p.standingPlatform then
                ghost.standingPlatform = c
            end
        end
    end
    local hazards = setmetatable({ list = {}, time = sim.hazards.time, lastActors = { ghost },
        latched = {}, plateAny = {}, pulseTimer = {}, channelOn = {} }, Hazards)
    for _, h in ipairs(sim.hazards.list) do
        if GHOST_KINDS[h.kind] and h.x + h.w * 0.5 > x0 and h.x - h.w * 0.5 < x1 then
            hazards.list[#hazards.list + 1] = h.kind == "shifter" and copy(h) or h
        end
    end
    local view = setmetatable({}, { __index = sim.tilemap })
    hazards:syncSolids(view)
    return ghost, platforms, hazards, view
end

function ChaseBot:goal()
    local obj = self.sim.objective
    if obj.state == "loose" and obj.bone then
        local f = obj.flight
        return f and f.x or obj.bone.x, f and f.y or obj.bone.y, f and f.left or obj.pickupTimer
    end
    return nil
end

-- Enemy shots and bodies near the player, as { x, y, vx, vy, halfW, halfH }.
function ChaseBot:threats()
    local p = self.sim.player
    local shots, bodies = {}, {}
    for _, s in ipairs(self.sim.combat.projectiles) do
        if s.alive and s.team ~= "player" and math.abs(s.x - p.x) < 800 then
            shots[#shots + 1] = { x = s.x, y = s.y, vx = s.vx, vy = s.vy, half = s.radius + 2 }
        end
    end
    for _, e in ipairs(self.sim.enemies) do
        if e.alive and math.abs(e.x - p.x) < 600 then
            local reach = e.attack.id == "melee" and e.attack.range * 0.7 or 4
            bodies[#bodies + 1] = { x = e.x, y = e.y, vx = e.vx, half = e.halfW + reach }
        end
    end
    return shots, bodies
end

function ChaseBot:try(plan, from)
    local shots, bodies = self.shots, self.bodies
    local cost = 0
    local ghost, platforms, hazards, view = ghostWorld(self.sim)
    local boneX, boneY, boneWait = self:goal()
    local intent, actors = {}, { ghost }
    for i = 1, HORIZON do
        local dir = (boneX and boneX < ghost.x) and -1 or 1
        platforms:update(DT)
        ghost:update(DT, planIntent(plan, from + i - 1, dir, intent), view, nil, platforms)
        local hp = ghost.hp
        hazards:applyContacts(actors, nil)
        if ghost.hp < hp then
            return -2000 + i * 5
        end
        local t = i * DT
        for _, s in ipairs(shots) do
            if Collision.aabbOverlap(ghost.x, ghost.y, ghost.halfW, ghost.halfH, s.x + s.vx * t, s.y + s.vy * t, s.half, s.half) then
                return -2000 + i * 5
            end
        end
        if cost == 0 and i <= BODY_FRAMES then
            for _, b in ipairs(bodies) do
                if Collision.aabbOverlap(ghost.x, ghost.y, ghost.halfW, ghost.halfH, b.x + b.vx * t, b.y, b.half, b.half) then
                    cost = BODY_COST
                    break
                end
            end
        end
        hazards.time = hazards.time + DT
        hazards:updateShifters(DT)
        if boneX and i * DT > boneWait and Collision.aabbOverlap(ghost.x, ghost.y, ghost.halfW, ghost.halfH, boneX, boneY, 13, 13) then
            return 3000 - i - cost
        end
    end
    local score = boneX and -math.abs(boneX - ghost.x) or ghost.x - self.sim.player.x
    -- Still in the air at the horizon: whatever comes next is unknown.
    return score - cost - (ghost.onGround and 0 or 40)
end

-- Shoot while running: the bone thief first, then whatever is nearest ahead.
function ChaseBot:shoot(intent)
    local sim = self.sim
    local p = sim.player
    if p.attack.id ~= "ranged" or p.attackCooldown > 0 then
        return
    end
    local best, bestD = nil, math.huge
    for _, e in ipairs(sim.enemies) do
        local thief = sim.objective.holder == e
        if e.alive and (thief or not e.guard) and e.x > p.x - (thief and FIRE_RANGE or 60) then
            local d = math.sqrt((e.x - p.x) ^ 2 + (e.y - p.y) ^ 2)
            if d <= FIRE_RANGE and Collision.hasLineOfSight(sim.tilemap, p.x, p.y, e.x, e.y) then
                d = thief and d - 1000 or d
                if d < bestD then
                    best, bestD = e, d
                end
            end
        end
    end
    if best then
        local t = math.sqrt((best.x - p.x) ^ 2 + (best.y - p.y) ^ 2) / p.attack.projectileSpeed
        intent.aimX, intent.aimY = best.x + best.vx * t, best.y + best.vy * t
        intent.attackPressed = true
    end
end

function ChaseBot:update()
    local sim = self.sim
    if not sim.player.alive or sim.objective:isWon() then
        return {}
    end
    local boneX, boneY = self:goal()
    self.lastMissionKind = boneX and "fetch" or "run"
    self.lastFocus = boneX and { x = boneX, y = boneY } or nil
    if not self.plan or self.age % REPLAN == 0 then
        self.shots, self.bodies = self:threats()
        -- Sticking with the current plan wins ties.
        local best, bestScore, from = self.plan, -math.huge, self.age
        if best then
            bestScore = self:try(best, from) + 4
        end
        -- A plan that already runs flat out needs no search.
        local mv = sim.player.movement
        local flatOut = mv.moveSpeed * (sim.player.speedMul or 1) * HORIZON * DT
        if boneX or bestScore < flatOut - 25 then
            for _, plan in ipairs(PLANS) do
                local score = self:try(plan, 0)
                if score > bestScore then
                    best, bestScore, from = plan, score, 0
                end
            end
        end
        if bestScore < -1000 and not self.doomed then
            self:note(string.format("no clean way on from x=%.0f", sim.player.x))
        end
        self.doomed = bestScore < -1000
        self.plan, self.age = best, from
    end
    local intent = planIntent(self.plan, self.age, (boneX and boneX < sim.player.x) and -1 or 1, {})
    self.age = self.age + 1
    if self.age % REPLAN == 0 and self.age > 90 then
        self.plan = nil
        self.age = 0
    end
    self:shoot(intent)
    return intent
end

return ChaseBot
