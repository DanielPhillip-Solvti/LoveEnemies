local Collision = require("src.collision")

local Autoplayer = {}

local BossBot = require("src.boss_bot")
local ChaseBot = require("src.chase_bot")

local function dist(x1, y1, x2, y2)
    local dx, dy = x2 - x1, y2 - y1
    return math.sqrt(dx * dx + dy * dy)
end

local function sign(v)
    if v > 0 then return 1 elseif v < 0 then return -1 end
    return 0
end

local movementIdOf

local BOUNCE_GRAVITY = 1150
local BOUNCE_DT = 1 / 60

local function approachValue(v, target, maxDelta)
    if v < target then
        return math.min(v + maxDelta, target)
    elseif v > target then
        return math.max(v - maxDelta, target)
    end
    return target
end

local function isLatchedTrigger(h)
    if not h or not h.channel or h.channel == "" then
        return false
    end
    if (h.pulse or 0) > 0 then
        return false
    end
    return h.kind == "lever" or h.kind == "echo_sensor" or h.kind == "attack_switch"
end

-- Find a latched trigger for `channel` that can be operated from a node in
-- the reachable navgraph distance map. Returns { hazard, node } or nil.
-- Is one of the player's shots still flying? A second shot at an attack
-- switch before the first lands toggles it straight back off.
local function playerShotInFlight(sim)
    local p = sim.player
    for _, proj in ipairs(sim.combat.projectiles) do
        if proj.alive and proj.team == p.team then
            return true
        end
    end
    return false
end

local function segmentDist(px, py, ax, ay, bx, by)
    local dx, dy = bx - ax, by - ay
    local len2 = dx * dx + dy * dy
    local t = len2 > 0 and math.max(0, math.min(1, ((px - ax) * dx + (py - ay) * dy) / len2)) or 0
    return dist(px, py, ax + dx * t, ay + dy * t)
end

-- Opportunistic fire while busy with something else (waiting on a catapult):
-- shoot the nearest visible non-sturdy enemy, never `spare` (a ringer whose
-- investigation damage would end) and never along a line passing near it.
local function fireAtNearestThreat(sim, intent, spare)
    local p = sim.player
    if p.attack.id ~= "ranged" or p.attackCooldown > 0 then
        return false
    end
    local best, bestD = nil, math.huge
    for _, e in ipairs(sim.enemies) do
        if e.alive and not e.captured and e ~= spare and not e.guard then
            local d = dist(p.x, p.y, e.x, e.y)
            if d <= 520 and d < bestD and Collision.hasLineOfSight(sim.tilemap, p.x, p.y, e.x, e.y)
               and not (spare and segmentDist(spare.x, spare.y, p.x, p.y, e.x, e.y) < 56) then
                best, bestD = e, d
            end
        end
    end
    if not best then
        return false
    end
    local t = bestD / math.max(1, p.attack.projectileSpeed or 520)
    intent.aimX = best.x + (best.vx or 0) * t
    intent.aimY = best.y + (best.vy or 0) * t
    intent.attackPressed = true
    return true
end

local function findTriggerInArea(sim, channel, distMap)
    local nav = sim.navgraph
    local best, bestScore = nil, math.huge
    for _, h in ipairs(sim.hazards.list) do
        if h.channel == channel and isLatchedTrigger(h) then
            for id, travel in pairs(distMap) do
                if travel < math.huge then
                    local node = nav.nodes[id]
                    if node then
                        local d = dist(node.x, node.y, h.x, h.y)
                        local ok = false
                        if h.kind == "lever" then
                            ok = d <= 72
                        elseif h.kind == "echo_sensor" then
                            ok = d <= 180
                        elseif h.kind == "attack_switch" then
                            ok = d <= 460
                                and Collision.hasLineOfSight(sim.tilemap, node.x, node.y, h.x, h.y)
                        end
                        if ok then
                            local score = d + travel * 0.05
                            if score < bestScore then
                                best = { hazard = h, node = node }
                                bestScore = score
                            end
                        end
                    end
                end
            end
        end
    end
    return best
end

-- Find a reachable standing node on the launch edge of a bounce pad.
local function findPadLaunchNode(sim, pad, distMap, side, p)
    local nav = sim.navgraph
    local floorTop = pad.y + pad.h * 0.5
    local launchX = pad.x + side * (pad.w * 0.5 + p.halfW)
    local launchY = floorTop - p.halfH
    local best, bestScore = nil, math.huge
    for id, travel in pairs(distMap) do
        if travel < math.huge then
            local node = nav.nodes[id]
            if node and node.kind == "ground"
               and math.abs(node.y - (floorTop - 12)) <= 6 then
                local dx = math.abs(node.x - launchX)
                if dx <= 24 then
                    local score = dx + travel * 0.001
                    if score < bestScore then
                        best = node
                        bestScore = score
                    end
                end
            end
        end
    end
    if not best then
        return nil, launchX, launchY
    end
    return best, launchX, launchY
end

-- Predict where a fixed midair steering policy lands after launching from a
-- pad. This mirrors Actor's airborne horizontal acceleration and gravity so
-- the planner can match real landings without special-casing any level.
local function predictBounceLanding(sim, pad, launchX, launchY, steerDir, p, mv, angleDeg)
    local nav = sim.navgraph
    local tm = sim.tilemap
    local speed = (p.movement.moveSpeed or 245) * (p.speedMul or 1)
    local airAccel = p.movement.airAccel or 800
    local ang = math.rad(angleDeg)
    local vx = math.cos(ang) * pad.strength
    local vy = math.sin(ang) * pad.strength
    local targetVx = steerDir * speed
    local x, y = launchX, launchY
    local hw = math.max(4, p.halfW - 2)
    local hh = math.max(4, p.halfH - 2)
    for _ = 1, 240 do
        vx = approachValue(vx, targetVx, airAccel * BOUNCE_DT)
        local prevY = y
        vy = vy + BOUNCE_GRAVITY * BOUNCE_DT
        x = x + vx * BOUNCE_DT
        y = y + vy * BOUNCE_DT
        if x < 0 or x > tm.width or y < 0 or y > tm.height + 120 then
            return nil
        end
        if vy > 0 then
            local bestNode, bestDx = nil, math.huge
            for _, n in ipairs(nav.nodes) do
                if n.kind == "ground" and nav:isNodeValidForMovement(n, mv) then
                    local standY = n.y + 1
                    if prevY <= standY + 0.5 and y >= standY - 0.5 then
                        local dx = math.abs(x - n.x)
                        if dx <= 22 and dx < bestDx then
                            bestNode = n
                            bestDx = dx
                        end
                    end
                end
            end
            if bestNode then
                return bestNode
            end
        end
        if Collision.overlapsSolid(tm, x, y - 1, hw, hh) then
            return nil
        end
    end
    return nil
end

local function targetReachableFromArea(sim, distMap, mv, tx, ty, maxGoalDist)
    local nav = sim.navgraph
    local goal = nav:findNearestNode(tx, ty, mv, true)
    if not goal then
        return false
    end
    if dist(goal.x, goal.y, tx, ty) > (maxGoalDist or 140) then
        return false
    end
    local travel = distMap[goal.id]
    return travel ~= nil and travel < math.huge
end

-- BFS over bounce-pad hops. Each hop records a pad, an accessible latched
-- trigger if the pad channel is off, a launch side, and the steering input
-- held during the flight.
local function buildBouncePlan(sim, tx, ty, maxGoalDist)
    local nav = sim.navgraph
    local p = sim.player
    local mv = movementIdOf(p)
    local startNode = nav:findNearestNode(p.x, p.y, mv, true)
    if not startNode then
        return nil
    end
    local pads = {}
    for _, h in ipairs(sim.hazards.list) do
        if h.kind == "bounce" then
            pads[#pads + 1] = h
        end
    end
    if #pads == 0 then
        return nil
    end
    local baseChannels = {}
    for _, ch in ipairs({ "A", "B", "C", "D" }) do
        baseChannels[ch] = sim.hazards.channelOn[ch] == true
    end
    local startDist = nav:computeDistancesFrom(startNode.id, mv)
    local queue = {
        {
            landingId = startNode.id,
            distMap = startDist,
            channels = baseChannels,
            steps = {},
        },
    }
    local visited = { [startNode.id] = true }
    local head = 1
    local maxHops = 4
    while head <= #queue do
        local state = queue[head]
        head = head + 1
        if targetReachableFromArea(sim, state.distMap, mv, tx, ty, maxGoalDist) then
            return state.steps
        end
        if #state.steps >= maxHops then
            -- stop expanding this branch
        else
            for _, pad in ipairs(pads) do
                local angleDeg
                if pad.channel ~= "" then
                    angleDeg = pad.redirectAngle or pad.angle
                else
                    angleDeg = pad.angle
                end
                local channel = pad.channel
                local channelOn = (channel == "" or state.channels[channel] == true)
                local triggerInfo = nil
                local nextChannels = state.channels
                if not channelOn then
                    triggerInfo = findTriggerInArea(sim, channel, state.distMap)
                    if triggerInfo then
                        nextChannels = {}
                        for k, v in pairs(state.channels) do nextChannels[k] = v end
                        nextChannels[channel] = true
                    end
                end
                if channelOn or triggerInfo then
                    local preferredSide
                    if triggerInfo then
                        preferredSide = (triggerInfo.hazard.x <= pad.x) and -1 or 1
                    else
                        preferredSide = (p.x <= pad.x) and -1 or 1
                    end
                    local sides = preferredSide < 0 and { -1, 1 } or { 1, -1 }
                    for _, side in ipairs(sides) do
                        local launchNode, launchX, launchY = findPadLaunchNode(sim, pad, state.distMap, side, p)
                        if launchNode then
                            for _, policy in ipairs({ 0, -1, 1 }) do
                                local landing = predictBounceLanding(sim, pad, launchX, launchY, policy, p, mv, angleDeg)
                                if landing and not visited[landing.id]
                                   and not (state.distMap[landing.id] and state.distMap[landing.id] < math.huge) then
                                    local newDist = nav:computeDistancesFrom(landing.id, mv)
                                    local steps = {}
                                    for i, st in ipairs(state.steps) do steps[i] = st end
                                    steps[#steps + 1] = {
                                        pad = pad,
                                        trigger = triggerInfo,
                                        landing = landing,
                                        launchX = launchX,
                                        launchY = launchY,
                                        side = side,
                                        steerDir = policy,
                                    }
                                    visited[landing.id] = true
                                    queue[#queue + 1] = {
                                        landingId = landing.id,
                                        distMap = newDist,
                                        channels = nextChannels,
                                        steps = steps,
                                    }
                                    if targetReachableFromArea(sim, newDist, mv, tx, ty, maxGoalDist) then
                                        return steps
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    return nil
end

local function hazardAhead(sim, player, dir)
    if dir == 0 then
        return false
    end
    local hy = player.y
    for _, h in ipairs(sim.hazards.list) do
        if h.kind == "bounce" or h.kind == "spike" then
            local active = sim.hazards:getChannelActive(h)
            local harmless = false
            if h.kind == "bounce" then
                harmless = not active
            else
                harmless = (h.channel ~= "")
                    and not (active and (h.armedTimer or 0) >= 0.35)
            end
            if not harmless and h.y >= hy - 20 then
                local x1 = h.x - h.w * 0.5
                local x2 = h.x + h.w * 0.5
                local right = player.x + player.halfW
                local left = player.x - player.halfW
                if dir > 0 then
                    if right > x1 - 72 and left < x2 + 4 then
                        return true
                    end
                else
                    if left < x2 + 72 and right > x1 - 4 then
                        return true
                    end
                end
            end
        end
    end
    return false
end

local Bot = {}
Bot.__index = Bot

function Bot.new(sim)
    local self = setmetatable({}, Bot)
    self.sim = sim
    self.player = sim.player
    self.path = nil
    self.pathIndex = 1
    self.pathTimer = 0
    self.pathTargetX = nil
    self.pathTargetY = nil
    self.pathKind = nil
    self.device = nil
    self.deviceNode = nil
    self.devicePath = nil
    self.barkReleaseWait = 0
    self.stuckTimer = 0
    self.lastX = self.player.x
    self.lastY = self.player.y
    self.unstickTimer = 0
    self.pathMode = false
    self.pathModeKind = nil
    self.pathModeTimer = 0
    self.focusEnemy = nil
    self.focusMode = nil
    self.focusMission = nil
    self.clearTimer = 0
    self.clearEnemy = nil
    self.clearMission = nil
    self.gateCheckTimer = 0
    self.bounceCheckTimer = 0
    self.bouncePlan = nil
    self.bounceStep = nil
    self.bouncePhase = nil
    self.bounceMissionKind = nil
    self.bounceAirFrames = 0
    self.bounceBarkWait = 0
    self.bounceBarkHold = 0
    self.log = {}
    return self
end

movementIdOf = function(player)
    return player and player.movement and player.movement.id or "walk_jump"
end

local function playerPathTo(sim, tx, ty, maxGoalDist)
    local nav = sim.navgraph
    local p = sim.player
    local mv = movementIdOf(p)
    local start = nav:findNearestNode(p.x, p.y, mv, true)
    if not start then
        return nil, nil, false
    end
    local goal = nav:findNearestNode(tx, ty, mv, true)
    if not goal then
        return nil, nil, false
    end
    local directPath = nav:findPath(start.id, goal.id, mv)
    local near = dist(goal.x, goal.y, tx, ty) <= (maxGoalDist or 140)
    if directPath and near then
        return directPath, goal, true, true
    end
    local _, approachPath = nav:findBestApproachNode(start.id, tx, ty, mv)
    return approachPath or directPath, goal, false, directPath ~= nil
end

local function blockedByGate(sim)
    for _, h in ipairs(sim.hazards.list) do
        if h.kind == "gate" and h.channel and h.channel ~= "" then
            local on = sim.hazards.channelOn[h.channel] == true
            if h.invert then
                -- Closed inverted gate: channel must be switched off.
                if not h.open then
                    return true
                end
                -- Retracted inverted bridge: activating the channel extends it.
                if h.open and not on then
                    return true
                end
            elseif not h.open and not on then
                return true
            end
        end
    end
    return false
end

local function gateAheadOf(h, p, targetX, targetY)
    if not targetX then
        return true
    end
    local dxT = targetX - p.x
    local dyT = (targetY or p.y) - p.y
    if math.abs(dxT) >= math.abs(dyT) then
        if math.abs(dxT) < 24 then
            return true
        end
        return (h.x - p.x) * dxT >= -16
    else
        if math.abs(dyT) < 24 then
            return true
        end
        return (h.y - p.y) * dyT >= -16
    end
end

-- Seconds the player needs to run from a plate back to the gate it holds.
local function plateRunTime(sim, plate, gate)
    local p = sim.player
    local speed = ((p.movement and p.movement.moveSpeed) or 270) * (p.speedMul or 1)
    return dist(plate.x, plate.y, gate.x, gate.y) / math.max(1, speed)
end

local function findDeviceTarget(sim, targetX, targetY)
    local nav = sim.navgraph
    local p = sim.player
    local mv = movementIdOf(p)
    local start = nav:findNearestNode(p.x, p.y, mv, true)
    if not start then
        return nil
    end
    local neededOn = {}
    local neededOff = {}
    local anyClosedAhead = false
    for _, h in ipairs(sim.hazards.list) do
        if h.kind == "gate" and h.channel and h.channel ~= "" and not h.open
           and gateAheadOf(h, p, targetX, targetY) then
            anyClosedAhead = true
            if h.invert then
                neededOff[h.channel] = true
            else
                neededOn[h.channel] = true
            end
        end
    end
    if not anyClosedAhead then
        -- A retracted inverted gate/bridge may be why navigation failed.
        for _, h in ipairs(sim.hazards.list) do
            if h.kind == "gate" and h.channel and h.channel ~= ""
               and h.invert and h.open and gateAheadOf(h, p, targetX, targetY) then
                neededOn[h.channel] = true
            end
        end
    end
    local best = nil
    for _, h in ipairs(sim.hazards.list) do
        local kindOk = h.kind == "lever" or h.kind == "echo_sensor" or h.kind == "attack_switch"
            or (h.kind == "plate" and (h.pulse or 0) > 0)
        if kindOk and h.kind == "plate" then
            -- A pulse plate only helps if its linger covers the run back to
            -- a gate it holds; otherwise it needs a remote press.
            for _, g in ipairs(sim.hazards.list) do
                if g.kind == "gate" and g.channel == h.channel and not g.open
                   and h.pulse < plateRunTime(sim, h, g) * 1.15 then
                    kindOk = false
                    break
                end
            end
        end
        if kindOk and h.channel and h.channel ~= "" then
            local isOn = sim.hazards.channelOn[h.channel] == true
            local needOn = neededOn[h.channel] and not isOn
            local needOff = neededOff[h.channel] and isOn
            local canToggleOff = (h.kind == "lever" or h.kind == "echo_sensor" or h.kind == "attack_switch")
                and (h.pulse or 0) <= 0
            if needOn or (needOff and canToggleOff) then
                local maxReach = 70
                if h.kind == "echo_sensor" then
                    maxReach = 200
                elseif h.kind == "attack_switch" then
                    maxReach = 430
                elseif h.kind == "plate" then
                    maxReach = 90
                end
                local node, path = nav:findBestApproachNode(start.id, h.x, h.y, mv)
                if node and path and dist(node.x, node.y, h.x, h.y) <= maxReach then
                    local valid = true
                    if h.kind == "attack_switch" then
                        valid = Collision.hasLineOfSight(sim.tilemap, node.x, node.y, h.x, h.y)
                    end
                    if valid then
                        local score = dist(p.x, p.y, node.x, node.y)
                        if not best or score < best.score then
                            best = {
                                device = h,
                                node = node,
                                path = path,
                                score = score,
                                maxReach = maxReach,
                                desiredOn = needOn and true or false,
                            }
                        end
                    end
                end
            end
        end
    end
    return best
end

-- Lure relay hops for a ringer to reach a plate: walk the ringer's own
-- navgraph path and cut it into waypoints each within `hopR` of the previous
-- one, ending on the plate. Returns nil if the ringer cannot path there.
local RELAY_HOP_FRACTION = 0.75
-- Looser radius for picking the next throw from where the ringer stands now
-- (only the toy's short flight needs margin).
local RELAY_NOTICE_FRACTION = 0.85
local function relayHops(sim, ringer, plate, hopR)
    local nav = sim.navgraph
    local mv = movementIdOf(ringer)
    local start = nav:findNearestNode(ringer.x, ringer.y, mv, mv ~= "fly")
    local goal = nav:findNearestNode(plate.x, plate.y, mv, mv ~= "fly")
    if not start or not goal or dist(goal.x, goal.y, plate.x, plate.y) > plate.w then
        return nil
    end
    -- The ringer must be able to get onto the plate at all (a walker cannot
    -- reach a plate in a walled cup, however close the toy lands).
    local path = nav:findPath(start.id, goal.id, mv)
    if not path then
        return nil
    end
    if dist(ringer.x, ringer.y, plate.x, plate.y) <= hopR then
        return { { x = plate.x, y = plate.y - 4 } }
    end
    local hops = {}
    local ax, ay = ringer.x, ringer.y
    local lastIn = nil
    for _, step in ipairs(path) do
        local n = step.node
        if dist(ax, ay, n.x, n.y) <= hopR then
            lastIn = n
        else
            if not lastIn then
                return nil
            end
            hops[#hops + 1] = { x = lastIn.x, y = lastIn.y }
            ax, ay = lastIn.x, lastIn.y
            if dist(ax, ay, n.x, n.y) > hopR then
                return nil
            end
            lastIn = n
        end
        if dist(ax, ay, plate.x, plate.y) <= hopR then
            break
        end
    end
    if dist(ax, ay, plate.x, plate.y) > hopR then
        if lastIn and dist(lastIn.x, lastIn.y, plate.x, plate.y) <= hopR then
            hops[#hops + 1] = { x = lastIn.x, y = lastIn.y }
        else
            return nil
        end
    end
    hops[#hops + 1] = { x = plate.x, y = plate.y - 4 }
    return hops
end

-- Remote plate press: a closed gate held by a plate the player cannot both
-- press and still reach the gate through (no pulse linger, or a linger
-- shorter than the run). A non-carrier enemy is lured onto that plate to
-- "ring the doorbell", leading it there in several lure hops when its post
-- is outside the toy's notice radius.
local function findRemotePress(sim, targetX, targetY)
    local lure = sim.lure
    if not (lure and lure:isEnabled() and (lure.usesLeft > 0 or lure.active or lure.flying)) then
        return nil
    end
    local p = sim.player
    local carrier = sim.objective and sim.objective.carrier or nil
    local hopR = lure.config.noticeRadius * RELAY_HOP_FRACTION
    local budget = lure.usesLeft + ((lure.active or lure.flying) and 1 or 0)
    local best = nil
    for _, gate in ipairs(sim.hazards.list) do
        if gate.kind == "gate" and not gate.invert and not gate.open and gate.channel and gate.channel ~= ""
           and gateAheadOf(gate, p, targetX, targetY) then
            for _, plate in ipairs(sim.hazards.list) do
                if plate.kind == "plate" and plate.channel == gate.channel
                   and (plate.pulse or 0) < plateRunTime(sim, plate, gate) * 1.15 then
                    for _, e in ipairs(sim.enemies) do
                        if e.alive and not e.captured and e ~= carrier and e ~= p then
                            local hops = relayHops(sim, e, plate, hopR)
                            if hops and #hops <= budget then
                                local score = #hops * 1000 + dist(p.x, p.y, gate.x, gate.y)
                                if not best or score < best.score then
                                    best = {
                                        kind = "remotePress", gate = gate, plate = plate,
                                        ringer = e, hops = hops, hopR = hopR, score = score,
                                        noticeR = lure.config.noticeRadius * RELAY_NOTICE_FRACTION,
                                    }
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    return best
end

-- Catapult press: the plate holding a closed gate is somewhere a ringer
-- cannot walk to (a walled cup on a shelf), but a bounce pad lies between the
-- ringer and the plate. A ringer walking straight at an unreachable toy
-- crosses the pad, is launched, and steers toward the toy in midair. Predict
-- that launch with the ringer's own air control; if it lands on the plate,
-- arm the pad (via a reachable latching trigger) and toss the toy onto the
-- plate. A walk-only ringer that lands in a cup is trapped on the plate.
-- Can the player walk to the near side of `gate` (where they would wait)?
local function gateApproachReachable(sim, gate)
    local p = sim.player
    local side = (p.x >= gate.x) and 1 or -1
    local ax = gate.x + side * (gate.w * 0.5 + 40)
    local ay = gate.y + gate.h * 0.5 - (p.halfH or 16)
    local _, _, ok = playerPathTo(sim, ax, ay, 96)
    return ok == true
end

local function findCatapultPress(sim, targetX, targetY)
    local lure = sim.lure
    if not (lure and lure:isEnabled() and (lure.usesLeft > 0 or lure.active or lure.flying)) then
        return nil
    end
    local p = sim.player
    local nav = sim.navgraph
    local carrier = sim.objective and sim.objective.carrier or nil
    local noticeR = lure.config.noticeRadius * 0.9
    local pmv = movementIdOf(p)
    local pStart = nav:findNearestNode(p.x, p.y, pmv, true)
    local pDist = pStart and nav:computeDistancesFrom(pStart.id, pmv) or nil
    for _, gate in ipairs(sim.hazards.list) do
        if gate.kind == "gate" and not gate.invert and not gate.open and gate.channel and gate.channel ~= ""
           and gateAheadOf(gate, p, targetX, targetY) then
            for _, plate in ipairs(sim.hazards.list) do
                if plate.kind == "plate" and plate.channel == gate.channel
                   and (plate.pulse or 0) < plateRunTime(sim, plate, gate) * 1.15 then
                    local toyX, toyY = plate.x, plate.y - 14
                    for _, e in ipairs(sim.enemies) do
                        local mv = movementIdOf(e)
                        if e.alive and not e.captured and e ~= carrier and mv ~= "fly"
                           and dist(e.x, e.y, toyX, toyY) <= noticeR then
                            local eStart = nav:findNearestNode(e.x, e.y, mv, true)
                            for _, pad in ipairs(sim.hazards.list) do
                                local dir = (plate.x >= pad.x) and 1 or -1
                                if pad.kind == "bounce" and eStart and (e.x - pad.x) * dir < -pad.w * 0.5 then
                                    local padNode = nav:findNearestNode(pad.x, pad.y - 16, mv, true)
                                    local walkable = padNode and dist(padNode.x, padNode.y, pad.x, pad.y) <= pad.w
                                        and nav:findPath(eStart.id, padNode.id, mv) ~= nil
                                    local trigger = nil
                                    local armed = pad.channel == "" or sim.hazards.channelOn[pad.channel] == true
                                    if not armed and pDist then
                                        trigger = findTriggerInArea(sim, pad.channel, pDist)
                                    end
                                    if walkable and (armed or trigger) then
                                        local angle = (pad.channel ~= "" and pad.redirectAngle) or pad.angle or 270
                                        local launchY = pad.y - pad.h * 0.5 - e.halfH
                                        local land = predictBounceLanding(sim, pad, pad.x, launchY, dir, e, mv, angle)
                                        if land and math.abs(land.x - plate.x) <= plate.w * 0.5 + 8
                                           and math.abs(land.y - (plate.y - plate.h * 0.5 - e.halfH)) <= 24 then
                                            return {
                                                kind = "catapult", gate = gate, plate = plate, ringer = e,
                                                pad = pad, trigger = trigger and trigger.hazard or nil,
                                                triggerNode = trigger and trigger.node or nil,
                                                toyX = toyX, toyY = toyY, land = land,
                                            }
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    return nil
end

-- Catapult trap: toss the toy so `enemy`, walking straight at it, crosses an
-- armed bounce pad and is launched somewhere (predicted with its own air
-- control) from which it cannot walk back to (homeX, homeY), e.g. a walled cup.
-- Returns { thief, x, y, trap = pad } or nil.
local function findCatapultTrap(sim, enemy, homeX, homeY, relaxed)
    local lure = sim.lure
    if not (lure and lure:isEnabled() and (relaxed and lure.usesLeft > 0 or lure:canThrow())) then
        return nil
    end
    local p = sim.player
    local nav = sim.navgraph
    local mv = movementIdOf(enemy)
    if mv == "fly" then
        return nil
    end
    local eStart = nav:findNearestNode(enemy.x, enemy.y, mv, true)
    local homeNode = nav:findNearestNode(homeX, homeY, mv, true)
    if not eStart or not homeNode then
        return nil
    end
    for _, pad in ipairs(sim.hazards.list) do
        if pad.kind == "bounce" and (pad.channel == "" or sim.hazards.channelOn[pad.channel] == true)
           and math.abs(enemy.x - pad.x) > pad.w * 0.5 + 8 then
            local dir = (enemy.x <= pad.x) and 1 or -1
            local padNode = nav:findNearestNode(pad.x, pad.y - 16, mv, true)
            if padNode and dist(padNode.x, padNode.y, pad.x, pad.y) <= pad.w
               and nav:findPath(eStart.id, padNode.id, mv) then
                local angle = (pad.channel ~= "" and (pad.curAngle or pad.redirectAngle)) or pad.angle or 270
                local land = predictBounceLanding(sim, pad, pad.x, pad.y - pad.h * 0.5 - enemy.halfH,
                    dir, enemy, mv, angle)
                if land and (land.x - pad.x) * dir > 0 and not nav:findPath(land.id, homeNode.id, mv)
                   and (relaxed or (dist(enemy.x, enemy.y, land.x, land.y) <= lure.config.noticeRadius * 0.9
                   and dist(p.x, p.y, land.x, land.y) <= lure.config.range * 0.95)) then
                    return { thief = enemy, x = land.x, y = land.y - 8, trap = pad }
                end
            end
        end
    end
    return nil
end

-- Thief distraction: when the bone is loose and a sturdy enemy (which
-- shooting cannot clear) will beat the player to it, toss the lure away
-- from the bone, beyond the thief. A bone-stealing enemy is not a carrier, so
-- it investigates the toy and ignores the bone until the toy expires.
local function findThiefDecoy(sim)
    local lure = sim.lure
    local obj = sim.objective
    if not (lure and lure:isEnabled() and lure:canThrow() and not lure.active)
       or obj.state ~= "loose" or not obj.bone then
        return nil
    end
    local p = sim.player
    local b = obj.bone
    local pd = dist(p.x, p.y, b.x, b.y)
    local thief, td = nil, math.huge
    for _, e in ipairs(sim.enemies) do
        if e.alive and not e.captured and e.guard and not (e.ai and e.ai.carrier)
           and e.ai and e.ai.state ~= "INVESTIGATE" then
            local d = dist(e.x, e.y, b.x, b.y)
            if d < 300 and d < pd * 1.1 + 40 and d < td then
                thief, td = e, d
            end
        end
    end
    if not thief then
        return nil
    end
    -- Best: a catapult trap that removes the thief for good.
    local trap = findCatapultTrap(sim, thief, b.x, b.y)
    if trap then
        return trap
    end
    if lure.usesLeft < 2 and lure:isEnabled() then
        -- Last toy: keep it for a trap rather than a temporary distraction.
        for _, pad in ipairs(sim.hazards.list) do
            if pad.kind == "bounce" then
                return nil
            end
        end
    end
    local reach = math.min(lure.config.noticeRadius * 0.8, lure.config.range * 0.9 - dist(p.x, p.y, thief.x, thief.y))
    if reach < 120 then
        return nil
    end
    local tm = sim.tilemap
    for _, side in ipairs({ (thief.x >= b.x) and 1 or -1, (thief.x >= b.x) and -1 or 1 }) do
        local tx = thief.x + side * reach
        local ty = thief.y
        if tx > 40 and tx < tm.width - 40 and math.abs(tx - b.x) > 220
           and Collision.hasLineOfSight(tm, thief.x, thief.y - 8, tx, ty - 8) then
            return { thief = thief, x = tx, y = ty }
        end
    end
    return nil
end

-- Pursuer trap: a net on a channel that drives no gate or plate (a pure
-- holding net) plus a lever that latches it. Threats are sturdy, mobile
-- (non-anchored) guards: shooting cannot remove them, so the bot arms the
-- net and makes them cross it. Only offered while the player can actually
-- walk to the lever and net (same navgraph region).
local function channelDrivesRoute(sim, ch)
    for _, h in ipairs(sim.hazards.list) do
        if h.channel == ch and (h.kind == "gate" or h.kind == "plate") then
            return true
        end
    end
    return false
end

local function findNetTrap(sim)
    local hz = sim.hazards
    local p = sim.player
    local best = nil
    for _, net in ipairs(hz.list) do
        if net.kind == "net" and net.channel and net.channel ~= ""
           and not channelDrivesRoute(sim, net.channel) then
            local lever = nil
            for _, h in ipairs(hz.list) do
                if h.kind == "lever" and h.channel == net.channel and (h.pulse or 0) <= 0 then
                    lever = h
                    break
                end
            end
            local threats = {}
            for _, e in ipairs(sim.enemies) do
                if e.alive and not e.captured and e.guard and not (e.ai and e.ai.anchored)
                   and dist(e.x, e.y, net.x, net.y) <= 1100 then
                    threats[#threats + 1] = e
                end
            end
            local armed = hz.channelOn[net.channel] == true
            -- A route plate (one driving a gate) under the net: a threat caught
            -- standing on it holds that gate open, so bait first, arm second.
            local routePlate = nil
            for _, h in ipairs(hz.list) do
                if h.kind == "plate" and h.channel ~= "" and h.channel ~= net.channel
                   and math.abs(h.x - net.x) * 2 < (h.w + net.w) and math.abs(h.y - net.y) * 2 < (h.h + net.h) then
                    for _, g in ipairs(hz.list) do
                        if g.kind == "gate" and g.channel == h.channel then
                            routePlate = h
                            break
                        end
                    end
                end
                if routePlate then break end
            end
            if #threats > 0 and (armed or lever) then
                local _, _, netOk = playerPathTo(sim, net.x, net.y, net.w * 0.5 + 60)
                local leverOk = armed or select(3, playerPathTo(sim, lever.x, lever.y, 70))
                if netOk and leverOk then
                    local score = dist(p.x, p.y, net.x, net.y)
                    if not best or score < best.score then
                        best = { kind = "netTrap", net = net, lever = lever, threats = threats, score = score,
                                 plate = routePlate }
                    end
                end
            end
        end
    end
    return best
end

function Bot:computeTarget()
    local sim = self.sim
    local obj = sim.objective
    local p = sim.player
    if obj.state == "disabled" then
        local best, bestD = nil, math.huge
        for _, e in ipairs(sim.enemies) do
            if e.alive then
                local d = dist(p.x, p.y, e.x, e.y)
                if d < bestD then
                    best, bestD = e, d
                end
            end
        end
        if best then
            return { kind = "clear", x = best.x, y = best.y, actor = best, maxGoalDist = 170 }
        end
        return nil
    end
    if obj.state == "carried" then
        if obj.holder == p then
            local dh = obj.doghouse
            return { kind = "deliver", x = dh.x, y = dh.y, maxGoalDist = 80 }
        elseif obj.holder then
            local h = obj.holder
            return { kind = "attackCarrier", x = h.x, y = h.y, actor = h, maxGoalDist = 180 }
        end
    elseif obj.state == "loose" and obj.bone then
        local b = obj.bone
        return {
            kind = "pickup",
            x = b.x,
            y = b.y,
            maxGoalDist = b.onGround and 120 or 400,
            airborne = not b.onGround,
        }
    end
    return nil
end

function Bot:chooseAim(sim, mission)
    local p = sim.player
    local candidates = {}
    if mission.kind == "attackCarrier" and mission.actor and mission.actor.alive then
        candidates[1] = mission.actor
    end
    if self.device and not self.deviceDone then
        local d = self.device
        local isOn = sim.hazards.channelOn[d.channel] == true
        local want = d.desiredOn ~= false
        if d.kind == "attack_switch" and isOn ~= want then
            return d.x, d.y, true
        end
    end
    for _, e in ipairs(sim.enemies) do
        if e.alive then
            candidates[#candidates + 1] = e
        end
    end
    local best, bestD = nil, math.huge
    for _, e in ipairs(candidates) do
        local d = dist(p.x, p.y, e.x, e.y)
        local los = Collision.hasLineOfSight(sim.tilemap, p.x, p.y, e.x, e.y)
        local score = d - (los and 120 or 0)
        if d <= 560 and score < bestD then
            best, bestD = e, score
        end
    end
    if not best then
        return p.x + p.facing * 40, p.y, false
    end
    local d = dist(p.x, p.y, best.x, best.y)
    local los = Collision.hasLineOfSight(sim.tilemap, p.x, p.y, best.x, best.y)
    local t = d / math.max(1, p.attack.projectileSpeed or 520)
    local ax = best.x + (best.vx or 0) * t
    local ay = best.y + (best.vy or 0) * t
    return ax, ay, los and p.attackCooldown <= 0 and d <= 620 and (p.attack.id == "ranged" or d <= 64)
end

function Bot:followPath(dt, path, targetX, targetY)
    local sim = self.sim
    local p = sim.player
    local intent = { moveX = 0, moveY = 0 }
    if not path then
        intent.moveX = sign(targetX - p.x)
        return intent
    end
    self.pathIndex = math.min(self.pathIndex or 1, #path)
    local step = path[self.pathIndex]
    if step then
        local node = step.node
        local d = dist(p.x, p.y, node.x, node.y)
        local reachR = (node.kind == "platform") and 26 or 18
        while step and d < reachR do
            self.pathIndex = self.pathIndex + 1
            step = path[self.pathIndex]
            if step then
                node = step.node
                d = dist(p.x, p.y, node.x, node.y)
                reachR = (node.kind == "platform") and 26 or 18
            end
        end
    end
    if not step then
        intent.moveX = sign(targetX - p.x)
        return intent
    end
    local node = step.node
    local edge = step.edge
    local dx = node.x - p.x
    local dy = node.y - p.y
    local mv = p.movement
    local edgeType = edge and edge.type or nil

    if math.abs(dx) > 8 then
        intent.moveX = sign(dx)
    elseif math.abs(targetX - p.x) > 12 and math.abs(dy) < 26 then
        intent.moveX = sign(targetX - p.x)
    end

    local canGroundJump = p.onGround or (p.coyoteTimer or 0) > 0
    local airJumps = p.airJumpsLeft or 0
    if edgeType == "jump" or edgeType == "double_jump" or edgeType == "wall_jump" then
        if canGroundJump then
            intent.jumpPressed = true
            intent.jumpHeld = true
        elseif edgeType == "double_jump" and airJumps > 0 and p.vy > -25 then
            intent.jumpPressed = true
            intent.jumpHeld = true
        elseif dy < -12 and airJumps > 0 and p.vy > -25 then
            intent.jumpPressed = true
            intent.jumpHeld = true
        elseif (p.onWallLeft or p.onWallRight or (p.wallCoyoteTimer or 0) > 0) then
            intent.jumpPressed = true
            intent.jumpHeld = true
        end
    elseif dy < -20 and canGroundJump then
        intent.jumpPressed = true
        intent.jumpHeld = true
    elseif not p.onGround and dy < -16 and airJumps > 0 and p.vy > -25 then
        intent.jumpPressed = true
        intent.jumpHeld = true
    end
    if intent.jumpPressed or (not p.onGround and p.vy < 0 and (dy < -10 or edgeType == "jump" or edgeType == "double_jump" or edgeType == "wall_jump")) then
        intent.jumpHeld = true
    end
    if edgeType == "drop" and p.onGround and p.standingOnOneWay and math.abs(dx) < 12 and dy > 16 then
        intent.dropPressed = true
    end

    if mv and not mv.canWalk and not mv.canFly and p.onGround and math.abs(dx) > 6 then
        intent.moveX = sign(dx)
    end
    return intent
end


local function rectsOverlap(a, b)
    return (a.x - a.w * 0.5) < (b.x + b.w * 0.5)
       and (a.x + a.w * 0.5) > (b.x - b.w * 0.5)
       and (a.y - a.h * 0.5) < (b.y + b.h * 0.5)
       and (a.y + a.h * 0.5) > (b.y - b.h * 0.5)
end

local function actorOverlapsHazard(actor, h, pad)
    pad = pad or 1
    return (actor.x + actor.halfW) > (h.x - h.w * 0.5 - pad)
       and (actor.x - actor.halfW) < (h.x + h.w * 0.5 + pad)
       and (actor.y + actor.halfH) > (h.y - h.h * 0.5 - pad)
       and (actor.y - actor.halfH) < (h.y + h.h * 0.5 + pad)
end

-- Can `actor` walk (with its own movement) to near (x, y) on the navgraph?
local function actorCanReach(sim, actor, x, y, maxGoalDist)
    local nav = sim.navgraph
    local mv = movementIdOf(actor)
    local start = nav:findNearestNode(actor.x, actor.y, mv, mv ~= "fly")
    local goal = nav:findNearestNode(x, y, mv, mv ~= "fly")
    if not start or not goal or dist(goal.x, goal.y, x, y) > (maxGoalDist or 48) then
        return false
    end
    return nav:findPath(start.id, goal.id, mv) ~= nil
end

local function findStrategy(sim)
    local obj = sim.objective
    local carrier = obj and obj.carrier or nil
    for _, gate in ipairs(sim.hazards.list) do
        if gate.kind == "gate" and not gate.open then
            if not gate.invert then
                local plate, net = nil, nil
                for _, h in ipairs(sim.hazards.list) do
                    if h.kind == "plate" and h.channel == gate.channel then
                        plate = h
                        break
                    end
                end
                if plate then
                    for _, h in ipairs(sim.hazards.list) do
                        if h.kind == "net" and h.channel == gate.channel and rectsOverlap(h, plate) then
                            net = h
                            break
                        end
                    end
                end
                if plate and net then
                    local guard, bestD = nil, math.huge
                    for _, e in ipairs(sim.enemies) do
                        if e.alive and not e.captured and e ~= carrier then
                            local d = dist(e.x, e.y, plate.x, plate.y)
                            if d < bestD then
                                guard, bestD = e, d
                            end
                        end
                    end
                    -- Only a plate the guard can walk onto; an unreachable one
                    -- (e.g. a caged cup) needs a catapult instead.
                    if guard and actorCanReach(sim, guard, plate.x, plate.y - 8, plate.w * 0.5 + 16) then
                        return { kind = "plateCatch", gate = gate, plate = plate, net = net, guard = guard }
                    end
                end
                -- Two-channel contraptions: a plate channel (gate) and a
                -- separately armed net channel overlapping the plate. The
                -- net holds a guard on the plate once it is armed.
                if plate then
                    local trapNet = nil
                    for _, h in ipairs(sim.hazards.list) do
                        if h.kind == "net" and h.channel ~= "" and h.channel ~= gate.channel
                           and rectsOverlap(h, plate) then
                            trapNet = h
                            break
                        end
                    end
                    if trapNet then
                        local lever, echo = nil, nil
                        for _, h in ipairs(sim.hazards.list) do
                            if h.channel == trapNet.channel then
                                if h.kind == "lever" then lever = h
                                elseif h.kind == "echo_sensor" then echo = h end
                            end
                        end
                        local guard, bestD = nil, math.huge
                        for _, e in ipairs(sim.enemies) do
                            if e.alive and not e.captured and e ~= carrier then
                                local d = dist(e.x, e.y, plate.x, plate.y)
                                if d < bestD then
                                    guard, bestD = e, d
                                end
                            end
                        end
                        if guard and lever then
                            return {
                                kind = "boneBait", gate = gate, plate = plate,
                                net = trapNet, lever = lever, guard = guard,
                                carrier = carrier,
                            }
                        elseif guard and echo then
                            return {
                                kind = "echoSnare", gate = gate, plate = plate,
                                net = trapNet, sensor = echo, guard = guard,
                                carrier = carrier,
                            }
                        end
                    end
                end
            else
                local guard, plate = nil, nil
                for _, h in ipairs(sim.hazards.list) do
                    if h.kind == "plate" and h.channel == gate.channel then
                        for _, e in ipairs(sim.enemies) do
                            if e.alive and e ~= carrier and actorOverlapsHazard(e, h, 1) then
                                guard, plate = e, h
                                break
                            end
                        end
                        if guard then break end
                    end
                end
                if guard and plate then
                    local net = nil
                    for _, h in ipairs(sim.hazards.list) do
                        if h.kind == "net" and h.channel ~= "" and h.channel ~= gate.channel
                           and not rectsOverlap(h, plate) then
                            net = h
                            break
                        end
                    end
                    if net then
                        local lever = nil
                        for _, h in ipairs(sim.hazards.list) do
                            if h.kind == "lever" and h.channel == net.channel then
                                lever = h
                                break
                            end
                        end
                        return {
                            kind = "offPost", gate = gate, plate = plate,
                            net = net, guard = guard, lever = lever,
                        }
                    end
                end
            end
        end
    end
    return nil
end

function Bot:walkStraight(intent, targetX, dt, avoidX)
    local sim = self.sim
    local p = sim.player
    local dx = (targetX or p.x) - p.x
    intent.moveX = (math.abs(dx) > 8) and sign(dx) or 0
    local probeX = p.x + intent.moveX * (p.halfW + 7)
    local blocked = Collision.overlapsSolid(sim.tilemap, probeX, p.y, p.halfW * 0.55, p.halfH * 0.9)
    if avoidX and intent.moveX ~= 0 and math.abs(avoidX - p.x) < 46 and math.abs(avoidX - targetX) > 24 then
        blocked = true
    end
    if blocked and p.onGround then
        intent.jumpPressed = true
        intent.jumpHeld = true
    end
    -- Swimming: hold jump to rise to the surface while pushing into the bank,
    -- so the body slides over its lip. Never press jump while touching the
    -- bank (that is a wall jump straight back into the water); tap it only
    -- when clear of the wall, where it is a surfacing kick or an air jump.
    if p.inWater and intent.moveX ~= 0 then
        intent.jumpHeld = true
        self.swimKick = (self.swimKick or 0) + dt
        local onWall = p.onWallLeft or p.onWallRight
        if blocked and not onWall and self.swimKick >= 0.3 then
            self.swimKick = 0
            intent.jumpPressed = true
        end
        if onWall then
            intent.jumpPressed = false
        end
    end
end

function Bot:runStrategy(dt, intent, task)
    local sim = self.sim
    local p = sim.player
    self.strategy = task
    self.lastMissionKind = "strategy:" .. task.kind
    self.lastFocus = task.guard
    intent.attackPressed = false
    intent.barkHeld = false
    self.herdHold = self.herdHold or 0
    self.herdBarkCooldown = self.herdBarkCooldown or 0
    if self.herdBarkCooldown > 0 then
        self.herdBarkCooldown = math.max(0, self.herdBarkCooldown - dt)
    end
    if self.herdHold > 0 then
        self.herdHold = math.max(0, self.herdHold - dt)
        intent.barkHeld = true
        if self.herdHold <= 0 then
            self.herdBarkCooldown = 0.75
        end
        return intent
    end

    if task.kind == "plateCatch" then
        local lure = sim.lure
        local plate = task.plate
        if lure and lure:isEnabled() and (lure.usesLeft > 0 or lure.active or lure.flying) then
            if lure.flying or lure.active then
                intent.moveX = 0
                return intent
            end
            if lure.cooldown > 0 then
                intent.moveX = 0
                return intent
            end
            local dPlate = dist(p.x, p.y, plate.x, plate.y)
            local maxThrow = lure.config.range * 0.9
            if dPlate > maxThrow then
                self:walkStraight(intent, plate.x, dt, task.guard.x)
            else
                intent.moveX = 0
                intent.aimX = plate.x
                intent.aimY = plate.y - 2
                intent.lurePressed = true
            end
            return intent
        end

        local g = task.guard
        local side = (g.x >= plate.x) and 1 or -1
        local desiredX = g.x + side * 95
        local gd = dist(p.x, p.y, g.x, g.y)
        local onSide = side * (p.x - g.x) >= 55
        intent.aimX = g.x
        intent.aimY = g.y
        if not onSide then
            self:walkStraight(intent, desiredX, dt, g.x)
            if gd < 72 and p.onGround then
                intent.jumpPressed = true
                intent.jumpHeld = true
            end
        else
            if gd < 68 then
                intent.moveX = side
            elseif gd > 150 then
                intent.moveX = -side
            else
                intent.moveX = 0
            end
            local towardPlate = side * (g.x - plate.x) > 6
            if towardPlate and gd <= 158 and self.herdBarkCooldown <= 0 and p.onGround then
                self.herdHold = 0.06
                intent.barkHeld = true
            end
        end
        return intent
    elseif task.kind == "offPost" then
        local hz = sim.hazards
        local net = task.net
        local lever = task.lever
        local lure = sim.lure
        local netOn = hz.channelOn[net.channel] == true
        if not netOn then
            if lever then
                local dLever = dist(p.x, p.y, lever.x, lever.y)
                if dLever <= 48 then
                    intent.moveX = 0
                    intent.interact = true
                else
                    self:walkStraight(intent, lever.x, dt, task.guard.x)
                end
                return intent
            end
            return intent
        end
        if lure and lure:isEnabled() and (lure.usesLeft > 0 or lure.active or lure.flying) then
            if lure.flying or lure.active then
                intent.moveX = 0
                return intent
            end
            if lure.cooldown > 0 then
                intent.moveX = 0
                return intent
            end
            local dNet = dist(p.x, p.y, net.x, net.y)
            if dNet > lure.config.range * 0.9 then
                self:walkStraight(intent, net.x, dt, task.guard.x)
            else
                intent.moveX = 0
                intent.aimX = net.x
                intent.aimY = net.y + 20
                intent.lurePressed = true
            end
            return intent
        end
        return intent
    elseif task.kind == "boneBait" then
        local hz = sim.hazards
        local obj = sim.objective
        local lever = task.lever
        local netOn = hz.channelOn[task.net.channel] == true
        if not netOn then
            local dLever = dist(p.x, p.y, lever.x, lever.y)
            if dLever <= 48 then
                intent.moveX = 0
                intent.interact = true
            else
                self:walkStraight(intent, lever.x, dt)
            end
            return intent
        end
        local guard = task.guard
        local target = nil
        if obj.state == "carried" and obj.holder and obj.holder ~= p then
            target = obj.holder
        end
        if target and target.alive then
            local dGuard = dist(target.x, target.y, guard.x, guard.y)
            local dPlayer = dist(p.x, p.y, target.x, target.y)
            if dGuard > 285 or dPlayer > 330 then
                -- Herd / approach from the left; stop before crossing the
                -- barrier/plate so the guard stays the one to reach the bait.
                local tx = math.min(target.x, task.plate.x - 190)
                self:walkStraight(intent, tx, dt)
            else
                intent.moveX = 0
                if dPlayer > 560 then
                    self:walkStraight(intent, target.x, dt)
                end
                local t = dPlayer / math.max(1, p.attack.projectileSpeed or 520)
                local ax = target.x + (target.vx or 0) * t
                local ay = target.y + (target.vy or 0) * t
                if (not target.onGround) and target.movement and not target.movement.canFly then
                    ay = ay + 0.5 * 1150 * t * t
                end
                intent.aimX = ax
                intent.aimY = ay
                local los = Collision.hasLineOfSight(sim.tilemap, p.x, p.y, target.x, target.y)
                if los and dPlayer <= 620 and p.attackCooldown <= 0 then
                    intent.attackPressed = true
                end
            end
            return intent
        end
        -- Bone is loose: wait for the guard to take the bait and be caught
        -- before collecting it (picking it up early calls off STEAL).
        if obj.state == "loose" then
            intent.moveX = 0
            return intent
        end
        if obj.state == "carried" and obj.holder == p then
            local dh = obj.doghouse
            self:walkStraight(intent, dh.x, dt)
            return intent
        end
        return intent
    elseif task.kind == "echoSnare" then
        local hz = sim.hazards
        local guard = task.guard
        local sensor = task.sensor
        if guard.captured then
            intent.moveX = 0
            return intent
        end
        if self.echoTrapWait and self.echoTrapWait > 0 then
            self.echoTrapWait = self.echoTrapWait - dt
            intent.moveX = 0
            return intent
        end
        local standX = sensor.x - 38
        if sensor.x >= guard.x then
            standX = guard.x - 110
        end
        local dx = standX - p.x
        if math.abs(dx) > 10 then
            self:walkStraight(intent, standX, dt)
            return intent
        end
        intent.moveX = 0
        local netOn = hz.channelOn[task.net.channel] == true
        if not netOn then
            self.herdHold = 0.04
            intent.barkHeld = true
            self.echoTrapWait = 1.0
        end
        return intent
    end
    return intent
end

-- Execute a remote plate press: stage at the closest reachable point to the
-- gate, then lob the lure along the relay hops (always to the furthest hop the
-- ringer can currently notice) until it investigates on the plate. Never shoot
-- the ringer, which would end its investigation. Normal routing resumes once
-- the gate is open.
function Bot:runRemotePress(dt, intent, task)
    local sim = self.sim
    local p = sim.player
    local lure = sim.lure
    local plate, gate, ringer = task.plate, task.gate, task.ringer
    self.lastMissionKind = "remotePress"
    self.lastFocus = ringer
    intent.attackPressed = false
    intent.barkHeld = false
    if self.remoteGate ~= gate or (self.remoteStageTimer or 0) <= 0 then
        self.remoteGate = gate
        self.remoteStageTimer = 0.5
        local nav = sim.navgraph
        local mv = movementIdOf(p)
        local start = nav:findNearestNode(p.x, p.y, mv, true)
        self.remoteStage, self.remotePath = nil, nil
        if start then
            self.remoteStage, self.remotePath = nav:findBestApproachNode(start.id, gate.x, gate.y, mv)
        end
        self.pathIndex = 1
    end
    self.remoteStageTimer = self.remoteStageTimer - dt
    local stage = self.remoteStage
    local stageX = stage and stage.x or p.x
    local stageY = stage and stage.y or p.y
    local range = lure.config.range * 0.95
    local atStage = dist(p.x, p.y, stageX, stageY) < 40 and p.onGround

    local function goStage()
        if atStage or not stage then
            intent.moveX = 0
            return
        end
        local mvIntent = self:followPath(dt, self.remotePath, stageX, stageY)
        intent.moveX, intent.jumpPressed, intent.jumpHeld, intent.dropPressed =
            mvIntent.moveX, mvIntent.jumpPressed, mvIntent.jumpHeld, mvIntent.dropPressed
    end

    -- Furthest hop along the chain the ringer would notice from where it is.
    local hops = task.hops
    local hop = hops[1]
    for i = #hops, 1, -1 do
        if dist(ringer.x, ringer.y, hops[i].x, hops[i].y) <= task.noticeR then
            hop = hops[i]
            break
        end
    end
    local finalHop = hops[#hops]
    local lureOnHop = (lure.flying or lure.active)
        and dist(lure.targetX, lure.targetY, hop.x, hop.y) < 24
    -- While the ringer is still walking to an intermediate toy, let it arrive
    -- before moving the toy on (unless it can already notice the plate).
    local settled = dist(ringer.x, ringer.y, lure.x, lure.y) <= 48
        and math.abs(ringer.vx or 0) < 30
    local walkingToToy = lure.active and hop ~= finalHop and not settled
    if lure.flying or lureOnHop or walkingToToy then
        -- Toy is already where the ringer needs it: wait at the gate when
        -- the bell is about to ring, otherwise hold position.
        if hop == finalHop then
            goStage()
        else
            intent.moveX = 0
        end
        intent.aimX, intent.aimY = plate.x, plate.y
        return intent
    end
    if dist(p.x, p.y, hop.x, hop.y) > range then
        -- Next hop is out of throwing range: edge toward it.
        self:walkStraight(intent, hop.x, dt)
        return intent
    end
    if hop == finalHop and not atStage and stage
       and dist(stageX, stageY, hop.x, hop.y) <= range and not lure.active then
        -- Ring from the gate so the window is spent crossing, not running.
        goStage()
        return intent
    end
    intent.moveX = 0
    intent.aimX = hop.x
    intent.aimY = hop.y
    if lure:canThrow() then
        intent.lurePressed = true
        self.log[#self.log + 1] = string.format("%.2fs remote press ch=%s hop %.0f,%.0f%s from %.0f,%.0f ringer %.0f,%.0f",
            sim.elapsed, tostring(plate.channel), hop.x, hop.y, hop == finalHop and " (plate)" or "",
            p.x, p.y, ringer.x, ringer.y)
    end
    return intent
end

-- Execute a catapult press: arm the pad, toss the toy onto the plate, then
-- wait at the gate (clear of the ringer's run-up) for the plate to be held.
function Bot:runCatapult(dt, intent, task)
    local sim = self.sim
    local p = sim.player
    local hz = sim.hazards
    local lure = sim.lure
    local pad, trig = task.pad, task.trigger
    self.lastMissionKind = "catapult"
    self.lastFocus = task.ringer
    intent.attackPressed = false
    intent.barkHeld = false
    local armed = pad.channel == "" or hz.channelOn[pad.channel] == true
    if not armed and trig then
        local d = dist(p.x, p.y, trig.x, trig.y)
        if trig.kind == "lever" then
            if hz:findNearbyLever(p) == trig then
                intent.moveX = 0
                intent.interact = true
                if not self.catapultArmLogged then
                    self.catapultArmLogged = true
                    self.log[#self.log + 1] = string.format("%.2fs catapult: arm pad ch=%s lever %.0f,%.0f",
                        sim.elapsed, tostring(pad.channel), trig.x, trig.y)
                end
            else
                self:walkStraight(intent, trig.x, dt, pad.x)
            end
        elseif trig.kind == "echo_sensor" then
            if d > 170 then
                self:walkStraight(intent, trig.x, dt, pad.x)
            elseif sim.bark:getCharge() >= 0.96 then
                intent.barkHeld = false
            else
                intent.moveX = 0
                intent.barkHeld = true
            end
        elseif trig.kind == "attack_switch" then
            intent.aimX, intent.aimY = trig.x, trig.y
            if Collision.hasLineOfSight(sim.tilemap, p.x, p.y, trig.x, trig.y) and d <= 460 then
                intent.moveX = 0
                intent.attackPressed = p.attackCooldown <= 0 and not playerShotInFlight(sim)
                return intent -- lined up on the switch: every shot is for it
            else
                self:walkStraight(intent, trig.x, dt, pad.x)
            end
        end
        if not intent.interact and not intent.barkHeld then
            fireAtNearestThreat(sim, intent, task.ringer)
        end
        return intent
    end
    self.catapultArmLogged = false
    local throwing = lure.flying or (lure.active and dist(lure.targetX, lure.targetY, task.toyX, task.toyY) < 24)
    local ringerNear = dist(task.ringer.x, task.ringer.y, task.toyX, task.toyY) <= lure.config.noticeRadius * 0.9
    if not throwing and ringerNear and lure:canThrow()
       and dist(p.x, p.y, task.toyX, task.toyY) <= lure.config.range * 0.95 then
        intent.moveX = 0
        intent.aimX, intent.aimY = task.toyX, task.toyY
        intent.lurePressed = true
        self.log[#self.log + 1] = string.format("%.2fs catapult: toy %.0f,%.0f via pad %.0f,%.0f ringer %.0f,%.0f -> lands %.0f,%.0f",
            sim.elapsed, task.toyX, task.toyY, pad.x, pad.y, task.ringer.x, task.ringer.y, task.land.x, task.land.y)
        return intent
    end
    -- Wait by the gate, out of the run-up between ringer and pad.
    local gate = task.gate
    local side = (p.x >= gate.x) and 1 or -1
    local waitX = gate.x + side * (gate.w * 0.5 + 40)
    local ringer = task.ringer
    local lo, hi = math.min(ringer.x, pad.x) - 40, math.max(ringer.x, pad.x) + 40
    if p.x > lo and p.x < hi then
        waitX = gate.x - side * 0 + side * (gate.w * 0.5 + 40)
    end
    self:walkStraight(intent, waitX, dt, pad.x)
    fireAtNearestThreat(sim, intent, ringer)
    return intent
end

-- Bait-then-arm: the trap net covers a route plate. Wait at the lever with
-- the net off, toss the lure onto the plate, and pull the lever the moment a
-- threat stands on the plate so it is held there (keeping the gate open)
-- instead of being caught at the net's rim.
function Bot:runPlateFirstTrap(dt, intent, task)
    local sim = self.sim
    local p = sim.player
    local hz = sim.hazards
    local net, lever, plate = task.net, task.lever, task.plate
    local lure = sim.lure
    local threat, td = nil, math.huge
    local onPlate = false
    for _, e in ipairs(task.threats) do
        local d = dist(e.x, e.y, plate.x, plate.y)
        if d < td then
            threat, td = e, d
        end
        -- Overlapping and actually weighing it (edge clips do not press).
        if actorOverlapsHazard(e, plate, 2) and plate.pressed then
            onPlate = true
        end
    end
    self.lastFocus = threat
    local nearLever = hz:findNearbyLever(p) == lever
    if onPlate then
        if nearLever then
            intent.moveX = 0
            if not self.trapLeverPulled then
                intent.interact = true
                self.trapLeverPulled = true
                self.log[#self.log + 1] = string.format("%.2fs net trap: threat on plate %.0f,%.0f, arm ch=%s",
                    sim.elapsed, plate.x, plate.y, tostring(net.channel))
            end
        else
            self:walkStraight(intent, lever.x, dt)
        end
        return intent
    end
    self.trapLeverPulled = false
    local noticeR = (lure and lure:isEnabled()) and lure.config.noticeRadius * RELAY_NOTICE_FRACTION or 0
    local baiting = lure and (lure.flying or lure.active)
        and dist(lure.targetX, lure.targetY, plate.x, plate.y) < plate.w
    if not baiting and lure and lure:canThrow() and td <= noticeR
       and dist(p.x, p.y, plate.x, plate.y) <= lure.config.range * 0.95 then
        intent.aimX = plate.x
        intent.aimY = plate.y - 4
        intent.lurePressed = true
        self.log[#self.log + 1] = string.format("%.2fs net trap: bait plate %.0f,%.0f (net off) threat %.0f,%.0f",
            sim.elapsed, plate.x, plate.y, threat.x, threat.y)
    end
    local engaged = threat.ai and (threat.ai.state == "CHASE" or threat.ai.state == "VANTAGE"
        or threat.ai.state == "INVESTIGATE" or threat.ai.engaged)
    if not baiting and not engaged and td > noticeR then
        self:walkStraight(intent, threat.x, dt)
        return intent
    end
    if nearLever then
        intent.moveX = 0
    else
        self:walkStraight(intent, lever.x, dt)
    end
    return intent
end

-- Execute a pursuer trap: latch the net's lever, wake idle threats by
-- stepping into their aggro range, then hold a stand point just past the net
-- on the side away from the threats so their chase path crosses it, and drop
-- the lure inside the net when a threat is close enough to notice it.
function Bot:runNetTrap(dt, intent, task)
    local sim = self.sim
    local p = sim.player
    local hz = sim.hazards
    local net, lever = task.net, task.lever
    local lure = sim.lure
    self.lastMissionKind = "netTrap"
    intent.attackPressed = false
    intent.barkHeld = false
    if task.plate and hz.channelOn[net.channel] ~= true and lever then
        return self:runPlateFirstTrap(dt, intent, task)
    end
    if hz.channelOn[net.channel] ~= true then
        self.lastFocus = nil
        local near = hz:findNearbyLever(p)
        if near == lever then
            intent.moveX = 0
            if not self.trapLeverPulled then
                intent.interact = true
                self.trapLeverPulled = true
                self.log[#self.log + 1] = string.format("%.2fs net trap: arm ch=%s lever %.0f,%.0f",
                    sim.elapsed, tostring(net.channel), lever.x, lever.y)
            end
        else
            self.trapLeverPulled = false
            self:walkStraight(intent, lever.x, dt)
        end
        return intent
    end
    self.trapLeverPulled = false
    -- Nearest threat drives the plan; stand on the far side of the net.
    local threat, td = nil, math.huge
    local sumX = 0
    for _, e in ipairs(task.threats) do
        sumX = sumX + e.x
        local d = dist(p.x, p.y, e.x, e.y)
        if d < td then
            threat, td = e, d
        end
    end
    self.lastFocus = threat
    local meanX = sumX / #task.threats
    local side = (meanX >= net.x) and -1 or 1
    local standX = net.x + side * (net.w * 0.5 + 90)
    local engaged = threat.ai and (threat.ai.state == "CHASE" or threat.ai.state == "VANTAGE"
        or threat.ai.state == "INVESTIGATE" or threat.ai.engaged)
    local noticeR = lure and lure:isEnabled() and lure.config.noticeRadius * RELAY_NOTICE_FRACTION or 0
    if lure and lure:isEnabled() and lure:canThrow() and not lure.active
       and dist(threat.x, threat.y, net.x, net.y) <= noticeR
       and dist(p.x, p.y, net.x, net.y) <= lure.config.range * 0.95 then
        intent.aimX = net.x
        intent.aimY = net.y + net.h * 0.5 - 10
        intent.lurePressed = true
        self.log[#self.log + 1] = string.format("%.2fs net trap: bait net %.0f,%.0f threat %.0f,%.0f",
            sim.elapsed, net.x, net.y, threat.x, threat.y)
    end
    if not engaged and not (lure and lure.active) and dist(threat.x, threat.y, net.x, net.y) > noticeR then
        -- Wake it: walk toward it (past the net) until it gives chase.
        self:walkStraight(intent, threat.x, dt)
        return intent
    end
    self:walkStraight(intent, standX, dt)
    return intent
end

function Bot:clearBouncePlan()
    self.bounceOnSide = nil
    self.bouncePlan = nil
    self.bounceStep = nil
    self.bouncePhase = nil
    self.bounceMissionKind = nil
    self.bounceAirFrames = 0
    self.bounceBarkWait = 0
    self.bounceBarkHold = 0
end

function Bot:runBouncePlan(dt, mission)
    local sim = self.sim
    local p = sim.player
    local hz = sim.hazards
    local steps = self.bouncePlan
    local idx = self.bounceStep or 1
    local step = steps and steps[idx]
    if not step then
        self:clearBouncePlan()
        return nil
    end
    local intent = {
        moveX = 0,
        moveY = 0,
        jumpPressed = false,
        jumpHeld = false,
        attackPressed = false,
        aimX = p.x + p.facing * 40,
        aimY = p.y,
        barkHeld = false,
        interact = false,
        lurePressed = false,
    }
    -- Opportunistic fire keeps the carrier honest while crossing platforms.
    local function fireAtThreat()
        if p.attack.id ~= "ranged" or p.attackCooldown > 0 then
            return
        end
        local best, bestD = nil, math.huge
        for _, e in ipairs(sim.enemies) do
            if e.alive and not e.captured then
                local d = dist(p.x, p.y, e.x, e.y)
                if d <= 520 and d < bestD
                   and Collision.hasLineOfSight(sim.tilemap, p.x, p.y, e.x, e.y) then
                    best, bestD = e, d
                end
            end
        end
        if best then
            local t = bestD / math.max(1, p.attack.projectileSpeed or 520)
            local ax = best.x + (best.vx or 0) * t
            local ay = best.y + (best.vy or 0) * t
            if (not best.onGround) and best.movement and not best.movement.canFly then
                ay = ay + 0.5 * BOUNCE_GRAVITY * t * t
            end
            intent.aimX, intent.aimY = ax, ay
            intent.attackPressed = true
        end
    end

    self.bouncePhase = self.bouncePhase or "trigger"

    if self.bouncePhase == "toPad" then
        local pad = step.pad
        -- A real launch is fast; a hop over the pad to reach the launch side is not.
        if not p.onGround and p.y <= step.launchY + 6
           and math.abs(p.x - pad.x) <= pad.w * 0.5 + p.halfW + 24
           and (p.vy or 0) < -(pad.strength or 900) * 0.4 then
            self.bouncePhase = "air"
            self.bounceAirFrames = 0
        elseif not p.onGround and p.vy > 120 and p.y > step.launchY + 40 then
            -- knocked / fell off during setup; recover by replanning after landing
            self:clearBouncePlan()
            self.bounceCheckTimer = 0.15
            return nil
        end
    end

    if self.bouncePhase == "air" then
        self.bounceOnSide = nil
        self.bounceAirFrames = (self.bounceAirFrames or 0) + 1
        intent.moveX = step.steerDir or 0
        -- Jump-capable actors fall faster while rising unless jump is held;
        -- the landing prediction assumes full height, so hold it.
        if (p.vy or 0) < 0 then
            intent.jumpHeld = true
        end
        if p.onGround and math.abs(p.vy or 0) < 60 and self.bounceAirFrames > 4 then
            local landingY = step.landing.y + 1
            if math.abs(p.y - landingY) > 80 then
                self:clearBouncePlan()
                self.bounceCheckTimer = 0.15
                return nil
            end
            if idx >= #steps then
                self:clearBouncePlan()
                self.bounceCheckTimer = 0.1
                return nil
            end
            self.bounceStep = idx + 1
            self.bouncePhase = "trigger"
            self.bounceAirFrames = 0
            self.bounceBarkWait = 0
            self.bounceBarkHold = 0
            return intent
        end
        fireAtThreat()
        return intent
    end

    if self.bouncePhase == "trigger" then
        local trig = step.trigger
        local channel = step.pad.channel
        if not trig or channel == "" or hz.channelOn[channel] == true then
            self.bouncePhase = "toPad"
        else
            local h = trig.hazard
            if h.kind == "lever" then
                local lev = hz:findNearbyLever(p)
                if lev and lev.channel == channel then
                    intent.moveX = 0
                    intent.interact = true
                else
                    self:walkStraight(intent, h.x, dt)
                end
            elseif h.kind == "echo_sensor" then
                if self.bounceBarkWait > 0 then
                    self.bounceBarkWait = math.max(0, self.bounceBarkWait - dt)
                    intent.moveX = 0
                elseif self.bounceBarkHold > 0 then
                    self.bounceBarkHold = self.bounceBarkHold - dt
                    intent.moveX = 0
                    if self.bounceBarkHold <= 0 then
                        self.bounceBarkWait = 0.8
                    else
                        intent.barkHeld = true
                    end
                elseif dist(p.x, p.y, h.x, h.y) <= 140 then
                    intent.moveX = 0
                    self.bounceBarkHold = 0.05
                    intent.barkHeld = true
                else
                    self:walkStraight(intent, trig.node.x, dt)
                end
            elseif h.kind == "attack_switch" then
                local d = dist(p.x, p.y, h.x, h.y)
                local los = Collision.hasLineOfSight(sim.tilemap, p.x, p.y, h.x, h.y)
                if los and d <= 460 then
                    intent.moveX = 0
                    intent.aimX, intent.aimY = h.x, h.y
                    if p.attackCooldown <= 0 and not playerShotInFlight(sim) then
                        intent.attackPressed = true
                    end
                else
                    self:walkStraight(intent, trig.node.x, dt)
                end
            end
            return intent
        end
    end

    if self.bouncePhase == "toPad" then
        local pad = step.pad
        local channel = pad.channel
        -- Wait for a redirected pad to finish rotating before stepping on it.
        if channel ~= "" and hz.channelOn[channel] == true
           and pad.curAngle and pad.redirectAngle
           and math.abs(((pad.curAngle - pad.redirectAngle + 180) % 360) - 180) > 12 then
            intent.moveX = 0
            return intent
        end
        -- The landing prediction assumes a launch from the planned side's
        -- edge; arriving from the other side launches far off the predicted
        -- arc. Get to the launch side first, hopping over the pad.
        local side = step.side or 0
        local wrongSide = side ~= 0 and (p.x - pad.x) * side < pad.w * 0.5
        if not self.bounceOnSide and side ~= 0 then
            -- Commit only once standing at the planned launch edge.
            if p.onGround and not wrongSide and math.abs(p.x - step.launchX) <= 20 then
                self.bounceOnSide = true
            end
        end
        if (wrongSide or not p.onGround) and not self.bounceOnSide and side ~= 0 then
            self:walkStraight(intent, step.launchX + side * 12, dt)
            local nearPad = math.abs(p.x - pad.x) < pad.w * 0.5 + p.halfW + 34
            if nearPad and p.onGround and (p.x - pad.x) * side < 0 then
                intent.jumpPressed = true
                intent.jumpHeld = true
            elseif not p.onGround and p.vy < 0 then
                intent.jumpHeld = true
            end
            return intent
        end
        if side ~= 0 and not self.bounceOnSide then
            self:walkStraight(intent, step.launchX, dt)
            return intent
        end
        self:walkStraight(intent, pad.x, dt)
        fireAtThreat()
        return intent
    end

    return nil
end

function Bot:updateBounceControl(dt, mission)
    local sim = self.sim
    local p = sim.player
    if self.bouncePlan then
        return self:runBouncePlan(dt, mission)
    end
    self.bounceCheckTimer = (self.bounceCheckTimer or 0) - dt
    if self.bounceCheckTimer > 0 then
        return nil
    end
    self.bounceCheckTimer = 0.25
    if not p.onGround or mission.airborne or mission.kind == "device" then
        return nil
    end
    if blockedByGate(sim) then
        return nil
    end
    local hasBounce = false
    for _, h in ipairs(sim.hazards.list) do
        if h.kind == "bounce" then
            hasBounce = true
            break
        end
    end
    if not hasBounce then
        return nil
    end
    local _, _, ok, directReachable = playerPathTo(sim, mission.x, mission.y, mission.maxGoalDist)
    if ok or directReachable then
        return nil
    end
    local plan = buildBouncePlan(sim, mission.x, mission.y, mission.maxGoalDist or 140)
    if plan and #plan > 0 then
        self.bouncePlan = plan
        self.bounceStep = 1
        self.bouncePhase = "trigger"
        self.bounceMissionKind = mission.kind
        self.bounceAirFrames = 0
        self.bounceBarkWait = 0
        self.bounceBarkHold = 0
        self.pathMode = false
        local first = plan[1]
        self.log[#self.log + 1] = string.format("%.2fs bounce route hops=%d first pad %.0f,%.0f -> landing %.0f,%.0f steer=%d",
            sim.elapsed, #plan, first.pad.x, first.pad.y, first.landing.x, first.landing.y, first.steerDir or 0)
    end
    return nil
end

function Bot:decide(dt)
    local sim = self.sim
    local p = sim.player
    local intent = {
        moveX = 0,
        moveY = 0,
        jumpPressed = false,
        jumpHeld = false,
        attackPressed = false,
        aimX = p.x + p.facing * 40,
        aimY = p.y,
        barkHeld = false,
        interact = false,
        lurePressed = false,
    }
    if not p.alive then
        return intent
    end

    -- Escape-with-bone levels that provide a lure: toss it away from the
    -- doghouse to pull nearby pursuers off the escape route.
    local decoyObj = sim.objective
    if decoyObj.state == "carried" and decoyObj.holder == p
       and sim.lure and sim.lure:isEnabled()
       and sim.setup and sim.setup.objective and sim.setup.objective.startWithPlayer
       and sim.lure:canThrow() and not sim.lure.active and not sim.lure.flying then
        local threat = nil
        for _, e in ipairs(sim.enemies) do
            if e.alive and not e.captured then
                if dist(p.x, p.y, e.x, e.y) <= 470 then
                    threat = e
                    break
                end
            end
        end
        if threat then
            local dh = decoyObj.doghouse
            local dx, dy = p.x - dh.x, p.y - dh.y
            local len = math.sqrt(dx * dx + dy * dy)
            if len < 1 then dx, dy, len = 1, 0, 1 end
            local throwDist = math.min(sim.lure.config.range * 0.9, 470)
            intent.aimX = p.x + dx / len * throwDist
            intent.aimY = p.y + dy / len * throwDist - 20
            intent.lurePressed = true
            self.lastMissionKind = "decoy"
            self.lastFocus = threat
            return intent
        end
    end

    local strategy = findStrategy(sim)
    if not strategy and self.strategy then
        self.strategy = nil
    end
    if strategy then
        return self:runStrategy(dt, intent, strategy)
    end

    self.trapCheckTimer = (self.trapCheckTimer or 0) - dt
    if self.trapCheckTimer <= 0 then
        self.trapCheckTimer = 0.25
        self.netTrap = findNetTrap(sim)
    end
    if self.netTrap then
        return self:runNetTrap(dt, intent, self.netTrap)
    end

    local obj = sim.objective
    local mission = self:computeTarget()
    local nav = sim.navgraph
    local mv = movementIdOf(p)

    if not mission then
        return intent
    end

    -- Chaser kite: a sturdy, mobile enemy is chasing and a catapult trap
    -- exists for it. Lead it across the pad (standing on the landing side,
    -- hopping armed pads) and toss the toy at the trap's landing once the
    -- chaser is within notice, so its launch steers into the trap.
    self.kiteCheckTimer = (self.kiteCheckTimer or 0) - dt
    if self.kiteCheckTimer <= 0 then
        self.kiteCheckTimer = 0.25
        self.kiteTask = nil
        local lure = sim.lure
        if lure and lure:isEnabled() and lure.usesLeft > 0 and not lure.active and not lure.flying then
            for _, e in ipairs(sim.enemies) do
                if e.alive and not e.captured and e.guard and not (e.ai and e.ai.anchored)
                   and not (e.ai and e.ai.carrier) and e.ai
                   and (e.ai.state == "CHASE" or e.ai.state == "VANTAGE")
                   and dist(p.x, p.y, e.x, e.y) <= 600 then
                    local trap = findCatapultTrap(sim, e, p.x, p.y, true)
                    if trap then
                        self.kiteTask = { enemy = e, trap = trap }
                        break
                    end
                end
            end
        end
    end
    if self.kiteTask and self.kiteTask.enemy.alive and not self.kiteTask.enemy.captured then
        local e = self.kiteTask.enemy
        local pad = self.kiteTask.trap.trap
        local strict = findCatapultTrap(sim, e, p.x, p.y)
        self.lastMissionKind = "chaserKite"
        self.lastFocus = e
        if strict then
            intent.aimX, intent.aimY = strict.x, strict.y
            intent.lurePressed = true
            self.kiteTask = nil
            self.log[#self.log + 1] = string.format("%.2fs chaser kite: toy %.0f,%.0f via pad %.0f,%.0f for %.0f,%.0f",
                sim.elapsed, strict.x, strict.y, pad.x, pad.y, e.x, e.y)
            return intent
        end
        local side = (e.x >= pad.x) and 1 or -1
        local standX = pad.x - side * (pad.w * 0.5 + 90)
        local dir = sign(standX - p.x)
        if math.abs(standX - p.x) > 12 then
            self:walkStraight(intent, standX, dt)
            if p.onGround and hazardAhead(sim, p, dir) then
                intent.jumpPressed = true
                intent.jumpHeld = true
            elseif not p.onGround and (p.vy or 0) < 0 then
                intent.jumpHeld = true
            end
        else
            intent.moveX = 0
        end
        return intent
    end

    if mission.kind == "deliver" and sim.lure and sim.lure:isEnabled() and sim.lure:canThrow()
       and not sim.lure.active then
        for _, e in ipairs(sim.enemies) do
            if e.alive and not e.captured and e.guard and not (e.ai and e.ai.anchored)
               and e.ai and e.ai.state ~= "INVESTIGATE" and dist(p.x, p.y, e.x, e.y) <= 450 then
                local trap = findCatapultTrap(sim, e, p.x, p.y)
                if trap then
                    intent.moveX = sign(mission.x - p.x)
                    intent.aimX, intent.aimY = trap.x, trap.y
                    intent.lurePressed = true
                    self.lastMissionKind = "chaserTrap"
                    self.lastFocus = e
                    self.log[#self.log + 1] = string.format("%.2fs chaser catapult trap: toy %.0f,%.0f via pad %.0f,%.0f for %.0f,%.0f",
                        sim.elapsed, trap.x, trap.y, trap.trap.x, trap.trap.y, e.x, e.y)
                    return intent
                end
            end
        end
    end

    if mission.kind == "pickup" then
        local decoy = findThiefDecoy(sim)
        if decoy then
            intent.moveX = sign(mission.x - p.x)
            intent.aimX, intent.aimY = decoy.x, decoy.y
            intent.lurePressed = true
            self.lastMissionKind = "thiefDecoy"
            self.lastFocus = decoy.thief
            self.log[#self.log + 1] = string.format("%.2fs thief %s: toy %.0f,%.0f pulls thief %.0f,%.0f off bone %.0f,%.0f",
                sim.elapsed, decoy.trap and "catapult trap" or "decoy", decoy.x, decoy.y,
                decoy.thief.x, decoy.thief.y, mission.x, mission.y)
            return intent
        end
    end

    -- Remote plate press: lure a nearby enemy onto a plate whose gate the
    -- player could not reach in time after pressing it themselves.
    if not mission.airborne then
        self.remoteCheckTimer = (self.remoteCheckTimer or 0) - dt
        if self.remoteCheckTimer <= 0 then
            self.remoteCheckTimer = 0.25
            self.remoteTask = nil
            -- Price both ways to ring the plate in toys: a relay spends one
            -- per hop, a catapult one toy plus a free trigger.
            local relay = findRemotePress(sim, mission.x, mission.y)
            local cat = findCatapultPress(sim, mission.x, mission.y)
            local rp = relay
            if cat and (not relay or #relay.hops > 1) then
                rp = cat
            end
            -- A chosen catapult stays chosen while its ringer is free: a
            -- patrolling ringer drifts out of notice range and comes back.
            local prev = self.lastCatapult
            if prev and not prev.gate.open and prev.ringer.alive and not prev.ringer.captured
               and (not rp or rp.kind ~= "catapult") then
                rp = prev
            end
            self.lastCatapult = (rp and rp.kind == "catapult") and rp or nil
            -- Only for a gate whose near side we can reach: earlier gates first.
            if rp and not gateApproachReachable(sim, rp.gate) then
                rp = nil
            end
            if rp then
                local _, _, ok, directReachable = playerPathTo(sim, mission.x, mission.y, mission.maxGoalDist)
                if not ok and not directReachable then
                    self.remoteTask = rp
                end
            end
        end
        local rp = self.remoteTask
        if rp and not rp.gate.open and rp.ringer.alive and not rp.ringer.captured then
            self.device = nil
            if rp.kind == "catapult" then
                return self:runCatapult(dt, intent, rp)
            end
            return self:runRemotePress(dt, intent, rp)
        end
    end

    -- Device repair step when a closed gate blocks the objective route.
    if self.device and self.deviceDone then
        self.device = nil
        self.deviceNode = nil
        self.devicePath = nil
        self.path = nil
        self.deviceDone = false
    end
    if self.device then
        local isOn = sim.hazards.channelOn[self.device.channel] == true
        local want = self.device.desiredOn ~= false
        if isOn == want then
            self.device = nil
            self.deviceNode = nil
            self.devicePath = nil
            self.path = nil
            self.gateCheckTimer = 0
        end
    end

    if not self.device and not mission.airborne then
        self.gateCheckTimer = self.gateCheckTimer - dt
        if self.gateCheckTimer <= 0 then
            self.gateCheckTimer = 0.25
            local _, _, ok, directReachable = playerPathTo(sim, mission.x, mission.y, mission.maxGoalDist)
            if not ok and not directReachable and blockedByGate(sim) then
                local pick = findDeviceTarget(sim, mission.x, mission.y)
                if pick then
                    pick.device.desiredOn = pick.desiredOn
                    self.log[#self.log + 1] = string.format("%.2fs pick %s ch=%s at %.0f,%.0f node %.0f,%.0f want=%s",
                        sim.elapsed, pick.device.kind, tostring(pick.device.channel),
                        pick.device.x, pick.device.y, pick.node.x, pick.node.y,
                        pick.desiredOn and "on" or "off")
                    self.device = pick.device
                    self.deviceNode = pick.node
                    self.devicePath = pick.path
                    self.path = nil
                    self.pathTimer = 0
                    self.pathIndex = 1
                    self.gateCheckTimer = 0
                end
            end
        end
    end
    if self.device then
        mission = { kind = "device", x = self.device.x, y = self.device.y }
    end
    self.hopGoalX = mission.x

    if self.bouncePlan and (not mission or mission.kind == "device"
       or (self.bounceMissionKind and mission.kind ~= self.bounceMissionKind)) then
        self:clearBouncePlan()
    end
    if not self.device and mission and mission.kind ~= "device" then
        local bounceIntent = self:updateBounceControl(dt, mission)
        if bounceIntent then
            self.lastMissionKind = "bounce"
            self.lastFocus = nil
            return bounceIntent
        end
    end

    -- Combat focus selection. A human clears nearby enemies before picking up
    -- a loose bone, then kites at range while shooting; this avoids the
    -- drop -> instant-regrab -> drop damage loop.
    local focus = nil
    local combatMode = nil
    if not self.device then
        if mission.kind == "pickup" and sim.objective.bone then
            local b = sim.objective.bone
            local best, bestD = nil, math.huge
            for _, e in ipairs(sim.enemies) do
                if e.alive then
                    local dToBone = dist(e.x, e.y, b.x, b.y)
                    local dToP = dist(p.x, p.y, e.x, e.y)
                    local los = Collision.hasLineOfSight(sim.tilemap, p.x, p.y, e.x, e.y)
                    if los and (dToBone <= 200 or dToP <= 170) then
                        if dToP < bestD then
                            best, bestD = e, dToP
                        end
                    end
                end
            end
            if best and self.clearEnemy ~= best or (best and self.clearTimer < 2.5) then
                if best then
                    focus = best
                    combatMode = "clear"
                end
            end
        elseif mission.kind == "attackCarrier" and mission.actor and mission.actor.alive then
            local carrier = mission.actor
            local cd = dist(p.x, p.y, carrier.x, carrier.y)
            local cLos = Collision.hasLineOfSight(sim.tilemap, p.x, p.y, carrier.x, carrier.y)
            local nearThreat, nearD = nil, math.huge
            for _, e in ipairs(sim.enemies) do
                if e.alive and e ~= carrier then
                    local d = dist(p.x, p.y, e.x, e.y)
                    if d <= 250 and d < nearD
                       and Collision.hasLineOfSight(sim.tilemap, p.x, p.y, e.x, e.y) then
                        nearThreat, nearD = e, d
                    end
                end
            end
            if nearThreat then
                focus = nearThreat
                combatMode = "clear"
            elseif cLos and cd <= 700 then
                focus = carrier
            else
                local best, bestD = nil, math.huge
                for _, e in ipairs(sim.enemies) do
                    if e.alive then
                        local d = dist(p.x, p.y, e.x, e.y)
                        if d <= 420 and d < bestD
                           and Collision.hasLineOfSight(sim.tilemap, p.x, p.y, e.x, e.y) then
                            best, bestD = e, d
                        end
                    end
                end
                focus = best
            end
        elseif mission.kind == "deliver" then
            local best, bestD = nil, math.huge
            for _, e in ipairs(sim.enemies) do
                if e.alive then
                    local d = dist(p.x, p.y, e.x, e.y)
                    if d <= 420 and d < bestD
                       and Collision.hasLineOfSight(sim.tilemap, p.x, p.y, e.x, e.y) then
                        best, bestD = e, d
                    end
                end
            end
            focus = best
        elseif mission.kind == "clear" then
            focus = mission.actor
            combatMode = "clear"
        end
    end

    -- Commit to one target until it dies or leaves sight/range so shots are
    -- not split across several dodging enemies. Objective priority targets
    -- (the carrier, or a reopened bone) always take over.
    if not self.device then
        local prev = self.focusEnemy
        local keep = false
        if prev and prev.alive and self.focusMission == mission.kind then
            local plos = Collision.hasLineOfSight(sim.tilemap, p.x, p.y, prev.x, prev.y)
            local pd = dist(p.x, p.y, prev.x, prev.y)
            if mission.kind == "pickup" then
                local b = sim.objective.bone
                if plos and (pd <= 220 or (b and dist(prev.x, prev.y, b.x, b.y) <= 260)) then
                    keep = true
                end
            elseif plos and pd <= ((mission.kind == "attackCarrier") and 700 or 600) then
                keep = true
            end
        end
        if mission.kind == "attackCarrier" and mission.actor and focus == mission.actor and prev ~= mission.actor then
            keep = false
        end
        if keep then
            focus = prev
            combatMode = self.focusMode
        else
            self.focusEnemy = focus
            self.focusMode = combatMode
            self.focusMission = focus and mission.kind or nil
        end
    else
        self.focusEnemy = nil
        self.focusMode = nil
        self.focusMission = nil
    end

    -- Cap how long the bot tries to clear a dodging enemy before moving on;
    -- otherwise projectile-jumping enemies can stall the whole run.
    if self.clearMission ~= mission.kind then
        self.clearMission = mission.kind
        self.clearEnemy = nil
        self.clearTimer = 0
    end
    if combatMode == "clear" and focus then
        if self.clearEnemy ~= focus then
            self.clearEnemy = focus
            self.clearTimer = 0
        end
        self.clearTimer = self.clearTimer + dt
        if self.clearTimer > 2.5 then
            combatMode = nil
        end
    elseif not focus then
        self.clearEnemy = nil
        self.clearTimer = 0
    end

    -- Vertical traversal mode: when the objective (or the player after a
    -- knockback) is on a different level, follow navgraph waypoints up/down
    -- platforms instead of only ground-running.
    local usePathMode = false
    if combatMode ~= "clear" and mission.kind ~= "device" then
        if self.pathMode and self.pathModeKind ~= mission.kind then
            self.pathMode = false
        end
        if self.pathMode then
            local targetAbove = mission.y and mission.y < p.y - 35
            local farX = mission.x and math.abs(mission.x - p.x) > 900
            if not targetAbove or farX or dist(p.x, p.y, mission.x, mission.y) < 36 then
                self.pathMode = false
            end
        end
        local canShootFromHere = (mission.kind == "attackCarrier" and focus == mission.actor)
            and focus and dist(p.x, p.y, focus.x, focus.y) <= 700
            and Collision.hasLineOfSight(sim.tilemap, p.x, p.y, focus.x, focus.y)
        local highAbove = mission.y and mission.y < p.y - 140
        local horizLimit = highAbove and 900 or 320
        if not self.pathMode and not canShootFromHere and mission.y and mission.y < p.y - 70
           and math.abs((mission.x or p.x) - p.x) < horizLimit then
            self.pathMode = true
            self.pathModeKind = mission.kind
            self.pathModeTimer = 0
            self.path = nil
            self.pathTargetX = nil
            self.pathTargetY = nil
        end
        if self.pathMode then
            self.pathModeTimer = self.pathModeTimer - dt
            local movedTarget = (not self.pathTargetX)
                or dist(mission.x, mission.y, self.pathTargetX, self.pathTargetY) > 50
            if not self.path or self.pathModeTimer <= 0 or movedTarget then
                local path = playerPathTo(sim, mission.x, mission.y, mission.maxGoalDist or 140)
                self.path = path
                if path and #path > 1 then
                    self.pathIndex = 2
                else
                    self.pathIndex = 1
                end
                self.pathModeTimer = 0.3
                self.pathTargetX, self.pathTargetY = mission.x, mission.y
            end
            usePathMode = true
        end
    else
        self.pathMode = false
    end

    -- Ground-run movement: walk toward the mission (or kite around a target
    -- enemy) and jump over solid obstacles.
    local dx = mission.x - p.x
    local dir = (math.abs(dx) > 6) and sign(dx) or 0
    local wantJumpAtWall = true
    if usePathMode then
        local follow = self:followPath(dt, self.path, mission.x, mission.y)
        intent.moveX = follow.moveX
        intent.moveY = follow.moveY
        intent.jumpPressed = follow.jumpPressed
        intent.jumpHeld = follow.jumpHeld
        intent.dropPressed = follow.dropPressed
        dir = 0
        wantJumpAtWall = false
    elseif combatMode == "clear" and focus and focus.alive then
        local e = focus
        local d = dist(p.x, p.y, e.x, e.y)
        local away = (e.x >= p.x) and -1 or 1
        local want = 0
        if d < 250 then
            want = away
        elseif d > 340 then
            want = -away
        end
        if want ~= 0 then
            local probeX = p.x + want * (p.halfW + 7)
            local blocked = Collision.overlapsSolid(sim.tilemap, probeX, p.y, p.halfW * 0.55, p.halfH * 0.9)
            if blocked then
                if d < 150 then
                    -- Cornered: hop over the enemy toward open ground.
                    intent.jumpPressed = true
                    intent.jumpHeld = true
                    want = -away
                    wantJumpAtWall = false
                else
                    want = 0
                end
            end
        end
        dir = want
    end
    if not usePathMode then
        intent.moveX = dir
        if dir ~= 0 and wantJumpAtWall then
            local danger = hazardAhead(sim, p, dir)
            if danger then
                if p.onGround or (p.coyoteTimer or 0) > 0 then
                    intent.jumpPressed = true
                    intent.jumpHeld = true
                elseif (p.airJumpsLeft or 0) > 0 and p.vy > 10 then
                    intent.jumpPressed = true
                    intent.jumpHeld = true
                end
                if p.vy < 120 then
                    intent.jumpHeld = true
                end
            end
            local probeX = p.x + dir * (p.halfW + 7)
            local blocked = Collision.overlapsSolid(sim.tilemap, probeX, p.y, p.halfW * 0.55, p.halfH * 0.9)
            if blocked then
                if p.onGround or (p.coyoteTimer or 0) > 0 then
                    intent.jumpPressed = true
                    intent.jumpHeld = true
                elseif (p.airJumpsLeft or 0) > 0 and p.vy > -30 then
                    intent.jumpPressed = true
                    intent.jumpHeld = true
                end
                if p.vy < 150 then
                    intent.jumpHeld = true
                end
            end
        end
        if mission.y and mission.y < p.y - 40 and p.onGround and math.abs(dx) < 70 then
            intent.jumpPressed = true
            intent.jumpHeld = true
        end
        if mission.y and mission.y > p.y + 40 and p.onGround
           and math.abs(mission.x - p.x) < 16 and p.standingOnOneWay then
            intent.dropPressed = true
        end
    end

    -- Local stuck recovery: hop in place.
    local moved = dist(p.x, p.y, self.lastX, self.lastY)
    if moved < 12 * dt then
        self.stuckTimer = self.stuckTimer + dt
    else
        self.stuckTimer = 0
    end
    self.lastX, self.lastY = p.x, p.y
    if self.stuckTimer > 0.8 and not (self.device and self.device.kind == "echo_sensor") then
        self.stuckTimer = 0
        self.pathTimer = 0
        self.unstickTimer = 0.25
        intent.jumpPressed = true
        intent.jumpHeld = true
    end
    if self.unstickTimer and self.unstickTimer > 0 then
        self.unstickTimer = self.unstickTimer - dt
        intent.jumpPressed = true
        intent.jumpHeld = true
    end

    -- Device actions.
    if self.device then
        local dev = self.device
        local dDev = dist(p.x, p.y, dev.x, dev.y)
        local isOn = sim.hazards.channelOn[dev.channel] == true
        local want = dev.desiredOn ~= false
        if dev.kind == "lever" then
            local lever = sim.hazards:findNearbyLever(p)
            if lever and lever.channel == dev.channel and isOn ~= want then
                intent.interact = true
            elseif dDev < 72 then
                intent.moveX = sign(dev.x - p.x)
            end
        elseif dev.kind == "echo_sensor" then
            if isOn ~= want then
                if self.barkReleaseWait > 0 then
                    self.barkReleaseWait = self.barkReleaseWait - dt
                    intent.moveX = 0
                    intent.jumpPressed = false
                    intent.jumpHeld = false
                elseif dDev <= 195 then
                    intent.moveX = 0
                    if sim.bark:getCharge() >= 0.96 then
                        intent.barkHeld = false
                        self.barkReleaseWait = 0.55
                    else
                        intent.barkHeld = true
                    end
                end
            end
        elseif dev.kind == "attack_switch" then
            if isOn ~= want then
                local hasLOS = Collision.hasLineOfSight(sim.tilemap, p.x, p.y, dev.x, dev.y)
                if hasLOS and dDev <= 470 then
                    intent.aimX = dev.x
                    intent.aimY = dev.y
                    if p.attackCooldown <= 0 and not playerShotInFlight(sim) then
                        intent.attackPressed = true
                    end
                end
            end
        end
    end

    -- Combat aiming for non-device missions (and the carrier reflex).
    if not self.device then
        if focus and focus.alive then
            local fd = dist(p.x, p.y, focus.x, focus.y)
            local los = Collision.hasLineOfSight(sim.tilemap, p.x, p.y, focus.x, focus.y)
            local t = fd / math.max(1, p.attack.projectileSpeed or 520)
            intent.aimX = focus.x + (focus.vx or 0) * t
            local ay = focus.y + (focus.vy or 0) * t
            if (not focus.onGround) and focus.movement and not focus.movement.canFly then
                ay = ay + 0.5 * 1150 * t * t
            end
            intent.aimY = ay
            if los and p.attackCooldown <= 0 and fd <= 620
               and (p.attack.id == "ranged" or fd <= 64) then
                intent.attackPressed = true
            end
        else
            local ax, ay, shouldAttack = self:chooseAim(sim, mission)
            intent.aimX = ax
            intent.aimY = ay
            if shouldAttack then
                intent.attackPressed = true
            end
        end
    end

    -- Dodge incoming enemy projectiles with a jump (or air jump).
    for _, proj in ipairs(sim.combat.projectiles) do
        if proj.alive and proj.team ~= p.team then
            local rx = p.x - proj.x
            local ry = p.y - proj.y
            -- Relative velocity accounts for the bot's own movement (enemy
            -- shots are aimed ahead of a moving player).
            local rvx = (p.vx or 0) - proj.vx
            local rvy = (p.vy or 0) - proj.vy
            local speedSq = rvx * rvx + rvy * rvy
            if speedSq > 1 then
                local t = -(rx * rvx + ry * rvy) / speedSq
                if t > 0 and t < 0.5 then
                    local cx = rx + rvx * t
                    local cy = ry + rvy * t
                    if math.sqrt(cx * cx + cy * cy) < p.halfW + proj.radius + 18 then
                        if p.onGround or (p.coyoteTimer or 0) > 0 then
                            intent.jumpPressed = true
                            intent.jumpHeld = true
                        elseif (p.airJumpsLeft or 0) > 0 and p.vy > 20 then
                            intent.jumpPressed = true
                            intent.jumpHeld = true
                        end
                        break
                    end
                end
            end
        end
    end

    self.lastMissionKind = mission.kind
    self.lastFocus = focus
    return intent
end

-- Captured enemies are immovable bodies; walking into one (or a stack of
-- them in a net) blocks the player like a wall. Hop over them whatever the
-- current plan is, using the air jump to clear a stack.
function Bot:hopCapturedActors(intent)
    local sim = self.sim
    local p = sim.player
    if not intent or (intent.moveX or 0) == 0 then
        return intent
    end
    local dir = intent.moveX > 0 and 1 or -1
    local goalX = self.hopGoalX
    local topY = nil
    for _, e in ipairs(sim.enemies) do
        -- Only hop when the goal lies beyond the captured body, not at it
        -- (e.g. a bone resting against a netted guard).
        if e.alive and e.captured and (not goalX or (goalX - e.x) * dir > 24) then
            local ahead = (e.x - p.x) * dir
            local reach = p.halfW + e.halfW + 26
            if ahead > 0 and ahead < reach and e.y > p.y - 120 and e.y < p.y + 20 then
                local top = e.y - e.halfH
                if not topY or top < topY then
                    topY = top
                end
            end
        end
    end
    if not topY then
        return intent
    end
    local feet = p.y + p.halfH
    if p.onGround or (p.coyoteTimer or 0) > 0 then
        intent.jumpPressed = true
        intent.jumpHeld = true
    elseif feet > topY - 4 then
        intent.jumpHeld = true
        if p.vy > -40 and (p.airJumpsLeft or 0) > 0 then
            intent.jumpPressed = true
        end
    end
    return intent
end

function Bot:update(dt)
    self.hopGoalX = nil
    local intent = self:decide(dt)
    return self:hopCapturedActors(intent)
end

function Autoplayer.new(sim)
    if sim.chase then
        return ChaseBot.new(sim)
    end
    for _, e in ipairs(sim.enemies) do
        if e.boss then
            return BossBot.new(sim, e.boss)
        end
    end
    return Bot.new(sim)
end

return Autoplayer
