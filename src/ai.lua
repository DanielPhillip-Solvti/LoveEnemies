local Collision = require("src.collision")

local AI = {}
AI.__index = AI

local function dist(x1, y1, x2, y2)
    local dx = x2 - x1
    local dy = y2 - y1
    return math.sqrt(dx * dx + dy * dy)
end

local function edgeKey(edge)
    if not edge then
        return nil
    end
    return edge.from .. ">" .. edge.to .. ":" .. edge.type
end

local function isJumpEdge(edge)
    return edge ~= nil and (edge.type == "jump" or edge.type == "double_jump" or edge.type == "wall_jump")
end

local function clamp(v, lo, hi)
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

function AI.new(enemy, navgraph)
    local self = setmetatable({}, AI)
    self.enemy = enemy
    self.navgraph = navgraph
    self.state = "CHASE" -- "CHASE", "VANTAGE", "EVADE"
    self.stateTimer = 0
    self.decisionTimer = love.math.random() * 0.15
    self.repathTimer = love.math.random() * 0.2
    self.path = nil
    self.pathIndex = 2
    self.vantageNode = nil
    self.evadeNode = nil
    self.goalNode = nil
    self.hasLOS = false
    self.stuckTimer = 0
    self.lastPosX = enemy.x
    self.lastPosY = enemy.y
    self.strafeDir = (enemy.id % 2 == 0) and 1 or -1
    self.strafeTimer = 1.0
    self.dodgeCooldown = 0
    -- Traversal failure tracking so a broken wall-jump / jump isn't retried forever
    self.clock = 0
    self.avoidEdges = {}
    self.failCounts = {}
    self.progressKey = nil
    self.progressDist = nil
    self.progressTimer = 0
    return self
end

-- Snapshot of currently-blacklisted edges (prunes expired entries).
function AI:pruneAvoid()
    local out = {}
    for key, expiry in pairs(self.avoidEdges) do
        if expiry > self.clock then
            out[key] = true
        else
            self.avoidEdges[key] = nil
        end
    end
    return out
end

-- Blacklist an edge for a while (longer each repeated failure) and force a replan.
function AI:markEdgeFailed(edge)
    local key = edgeKey(edge)
    if not key then
        return
    end
    self.failCounts[key] = (self.failCounts[key] or 0) + 1
    local duration = math.min(2.0 * self.failCounts[key], 8.0)
    self.avoidEdges[key] = self.clock + duration
    self.path = nil
    self.pathIndex = 2
    self.repathTimer = 0
    self.progressKey = nil
    self.progressDist = nil
    self.progressTimer = 0
end

-- Runtime check for incoming hostile projectiles threatening this enemy
function AI:detectIncomingProjectile(combat)
    local e = self.enemy
    local bestThreat = nil
    local bestTime = 0.40

    for _, p in ipairs(combat.projectiles) do
        if p.alive and p.team ~= e.team then
            local rx = e.x - p.x
            local ry = e.y - p.y
            local speedSq = p.vx * p.vx + p.vy * p.vy
            if speedSq > 1 then
                local projT = (rx * p.vx + ry * p.vy) / speedSq
                if projT > 0 and projT < bestTime then
                    local closestX = p.x + p.vx * projT
                    local closestY = p.y + p.vy * projT
                    local missDist = dist(e.x, e.y, closestX, closestY)
                    if missDist < e.halfW + p.radius + 16 then
                        bestTime = projT
                        bestThreat = {
                            proj = p,
                            time = projT,
                            cx = closestX,
                            cy = closestY,
                        }
                    end
                end
            end
        end
    end
    return bestThreat
end

function AI:chooseState(player, threat, allEnemies)
    local e = self.enemy
    local d = dist(e.x, e.y, player.x, player.y)
    local hpRatio = e.hp / e.maxHp
    local isRanged = (e.attack.id == "ranged")
    local mvId = e.movement.id

    -- Hysteresis: keep current state briefly unless urgent threat occurs
    local urgentEvade = (threat ~= nil and hpRatio < 0.85)
        or (isRanged and d < 115)
        or (hpRatio <= 0.28 and d < 240)

    if urgentEvade then
        if self.state ~= "EVADE" then
            self.state = "EVADE"
            self.stateTimer = 0.65
            self.repathTimer = 0
        end
        return
    end

    if self.stateTimer > 0 then
        return
    end

    if isRanged then
        -- Ranged units strongly prefer VANTAGE when at healthy range, EVADE if too close, CHASE if no vantage LOS
        if d < 145 then
            self.state = "EVADE"
            self.stateTimer = 0.70
            self.repathTimer = 0
        else
            local vantage, _ = self.navgraph:findBestVantageNode(e, player, allEnemies)
            if vantage then
                if self.state ~= "VANTAGE" then
                    self.state = "VANTAGE"
                    self.stateTimer = 0.85
                    self.repathTimer = 0
                end
            else
                if self.state ~= "CHASE" then
                    self.state = "CHASE"
                    self.stateTimer = 0.55
                    self.repathTimer = 0
                end
            end
        end
    else
        -- Melee units CHASE aggressively, but agile jumpers/flyers can use VANTAGE to flank/ambush from above,
        -- and wounded melee units briefly EVADE before re-engaging
        if hpRatio <= 0.30 and d < 220 then
            self.state = "EVADE"
            self.stateTimer = 0.75
            self.repathTimer = 0
        elseif (mvId == "jump" or mvId == "walk_jump" or mvId == "fly")
           and d > 250 and not self.hasLOS and (e.id % 2 == 0) then
            local vantage, _ = self.navgraph:findBestVantageNode(e, player, allEnemies)
            if vantage and vantage.y < player.y - 32 then
                self.state = "VANTAGE"
                self.stateTimer = 0.90
                self.repathTimer = 0
            else
                self.state = "CHASE"
                self.stateTimer = 0.50
            end
        else
            if self.state ~= "CHASE" then
                self.state = "CHASE"
                self.stateTimer = 0.50
                self.repathTimer = 0
            end
        end
    end
end

function AI:recomputePath(player, allEnemies)
    local e = self.enemy
    local mvId = e.movement.id
    local avoid = self:pruneAvoid()
    local startNode = self.navgraph:findNearestNode(e.x, e.y, mvId, mvId ~= "fly")
    if not startNode then
        self.path = nil
        return
    end

    self.vantageNode = nil
    self.evadeNode = nil
    self.goalNode = nil

    if self.state == "VANTAGE" then
        local vNode, vPath = self.navgraph:findBestVantageNode(e, player, allEnemies, avoid)
        if vNode and vPath then
            self.vantageNode = vNode
            self.goalNode = vNode
            self.path = vPath
            self.pathIndex = 2
            return
        end
    elseif self.state == "EVADE" then
        local eNode, ePath = self.navgraph:findBestEvadeNode(e, player, avoid)
        if eNode and ePath then
            self.evadeNode = eNode
            self.goalNode = eNode
            self.path = ePath
            self.pathIndex = 2
            return
        end
    end

    -- Default / CHASE pathing
    local goalNode = self.navgraph:findNearestNode(player.x, player.y, mvId, mvId ~= "fly")
    if goalNode then
        local path = self.navgraph:findPath(startNode.id, goalNode.id, mvId, avoid)
        if path then
            self.goalNode = goalNode
            self.path = path
            self.pathIndex = 2
            return
        end
    end

    -- Fallback when player is on an unreachable platform (e.g. for walk-only enemies):
    -- route to the closest/best-LOS reachable node!
    local appNode, appPath = self.navgraph:findBestApproachNode(startNode.id, player.x, player.y, mvId, avoid)
    self.goalNode = appNode
    self.path = appPath
    self.pathIndex = 2
end

-- Local runtime separation vector to prevent clumping while pathing
function AI:computeLocalSeparation(allEnemies)
    local e = self.enemy
    local sx, sy = 0, 0
    for _, other in ipairs(allEnemies) do
        if other ~= e and other.alive and other.team == e.team then
            local dx = e.x - other.x
            local dy = e.y - other.y
            local d = math.sqrt(dx * dx + dy * dy)
            local desired = 42
            if d > 0.001 and d < desired then
                local strength = (desired - d) / desired
                sx = sx + (dx / d) * strength
                sy = sy + (dy / d) * strength
            elseif d <= 0.001 then
                sx = sx + ((e.id < other.id) and -1 or 1)
            end
        end
    end
    return sx, sy
end

function AI:stepPathFollowing(intent, tilemap)
    local e = self.enemy
    local mv = e.movement

    if not self.path or self.pathIndex > #self.path then
        return false
    end

    local step = self.path[self.pathIndex]
    local target = step.node
    local edge = step.edge
    local prevNode = (self.pathIndex > 1) and self.path[self.pathIndex - 1].node or nil

    -- Advance waypoint if reached
    local dx = target.x - e.x
    local dy = target.y - e.y
    local d = math.sqrt(dx * dx + dy * dy)
    local reachRadius = (mv.canFly) and 22 or 18
    if d <= reachRadius then
        self.pathIndex = self.pathIndex + 1
        if self.pathIndex > #self.path then
            return true
        end
        step = self.path[self.pathIndex]
        target = step.node
        edge = step.edge
        prevNode = self.path[self.pathIndex - 1].node
        dx = target.x - e.x
        dy = target.y - e.y
        d = math.sqrt(dx * dx + dy * dy)
    end

    if mv.canFly then
        if d > 1 then
            intent.moveX = dx / d
            intent.moveY = dy / d
        end
        return true
    end

    -- Moving-platform target: chase the live platform position and board it.
    if target.kind == "platform" then
        local absDx = math.abs(dx)
        if e.standingPlatform == target.platform then
            -- Riding: drift toward center until the reach check advances the path.
            if absDx > 4 then
                intent.moveX = (dx > 0) and 1 or -1
            end
            return true
        end

        if absDx > 4 then
            intent.moveX = (dx > 0) and 1 or -1
        end
        if mv.canJump then
            if (e.onGround or e.coyoteTimer > 0) and target.y < e.y - 10 and absDx < 150 then
                intent.jumpPressed = true
                intent.jumpHeld = true
            elseif mv.canDoubleJump and not e.onGround and e.airJumpsLeft > 0
                   and e.y > target.y + 12 and e.vy > -35 and absDx < 170 then
                intent.jumpPressed = true
                intent.jumpHeld = true
            end
        end
        return true
    end

    local edgeType = edge and edge.type or "walk"

    if edgeType == "walk" or edgeType == "hop" or edgeType == "drop" then
        if math.abs(dx) > 4 then
            intent.moveX = (dx > 0) and 1 or -1
        end
        -- Dismount: when the path drops straight down from a one-way tile or
        -- moving platform, drop through it instead of standing still.
        if edgeType == "drop" and dy > 0 and e.standingOnOneWay and e.onGround
           and math.abs(dx) < 24 then
            intent.dropPressed = true
        end
        -- Local runtime jump assist if a jumper encounters a small ledge/step while walking
        if mv.canJump and e.onGround and math.abs(dx) > 10 then
            local dir = (dx > 0) and 1 or -1
            -- Only jump obstacles taller than the 17px auto-step height
            local wallAhead = Collision.overlapsSolid(tilemap, e.x + dir * (e.halfW + 8), e.y - 8, 4, 3)
            local clearAbove = not Collision.overlapsSolid(tilemap, e.x + dir * (e.halfW + 10), e.y - 26, 4, 8)
            if wallAhead and clearAbove then
                intent.jumpPressed = true
                intent.jumpHeld = true
            end
        end
    elseif edgeType == "jump" or edgeType == "double_jump" then
        -- If still on ground and far from takeoff node, run toward takeoff first
        if e.onGround and prevNode and math.abs(e.x - prevNode.x) > 22 and prevNode.kind == "ground" then
            intent.moveX = (prevNode.x > e.x) and 1 or -1
        else
            if math.abs(dx) > 4 then
                intent.moveX = (dx > 0) and 1 or -1
            end
            if e.onGround or e.coyoteTimer > 0 then
                intent.jumpPressed = true
                intent.jumpHeld = true
            elseif not e.onGround and e.airJumpsLeft > 0 then
                -- Runtime mid-air calculation: trigger double jump if below target height and apex passed
                if e.y > target.y + 12 and e.vy > -35 then
                    intent.jumpPressed = true
                    intent.jumpHeld = true
                end
            end
        end
    elseif edgeType == "wall_jump" then
        -- Aim horizontally toward wall node or target until wall contact
        if prevNode and prevNode.kind == "wall" and not (e.onWallLeft or e.onWallRight) and math.abs(e.x - prevNode.x) > 14 then
            intent.moveX = (prevNode.x > e.x) and 1 or -1
        else
            if math.abs(dx) > 4 then
                intent.moveX = (dx > 0) and 1 or -1
            end
        end

        if (e.onWallLeft or e.onWallRight or e.wallCoyoteTimer > 0) and not e.onGround then
            -- Kick off the wall when aligned or below target
            if e.y > target.y - 20 then
                intent.jumpPressed = true
                intent.jumpHeld = true
                -- Steer away from wall toward target
                if e.onWallLeft then
                    intent.moveX = 1
                elseif e.onWallRight then
                    intent.moveX = -1
                end
            end
        elseif not e.onGround and e.airJumpsLeft > 0 and e.y > target.y + 16 and e.vy > 20 then
            intent.jumpPressed = true
            intent.jumpHeld = true
        elseif e.onGround and target.y < e.y - 12 then
            intent.jumpPressed = true
            intent.jumpHeld = true
        end
    end

    -- Keep jump held while ascending toward higher waypoint for full jump arc
    if e.vy < -20 and target.y < e.y then
        intent.jumpHeld = true
    end

    return true
end

function AI:update(dt, player, allEnemies, tilemap, combat)
    local e = self.enemy
    local intent = {
        moveX = 0,
        moveY = 0,
        jumpPressed = false,
        jumpHeld = false,
        attackPressed = false,
        aimX = player.x,
        aimY = player.y,
    }

    if not e.alive or not player.alive then
        return intent
    end

    self.stateTimer = math.max(0, self.stateTimer - dt)
    self.decisionTimer = self.decisionTimer - dt
    self.repathTimer = self.repathTimer - dt
    self.dodgeCooldown = math.max(0, self.dodgeCooldown - dt)
    self.strafeTimer = self.strafeTimer - dt
    self.clock = self.clock + dt
    if self.strafeTimer <= 0 then
        self.strafeDir = -self.strafeDir
        self.strafeTimer = 1.1 + love.math.random() * 0.9
    end

    self.hasLOS = Collision.hasLineOfSight(tilemap, e.x, e.y, player.x, player.y)
    local threat = self:detectIncomingProjectile(combat)

    if self.decisionTimer <= 0 or threat ~= nil then
        self.decisionTimer = 0.18
        self:chooseState(player, threat, allEnemies)
    end

    if self.repathTimer <= 0 or not self.path then
        self.repathTimer = (self.state == "EVADE") and 0.22 or 0.30
        self:recomputePath(player, allEnemies)
    end

    -- Progress watchdog for airborne traversal edges. If a jump/wall-jump edge
    -- makes no headway, blacklist it so replanning stops repeating the same move.
    local curStep = (self.path and self.pathIndex <= #self.path) and self.path[self.pathIndex] or nil
    local curEdge = curStep and curStep.edge or nil
    local curKey = edgeKey(curEdge)
    if curStep then
        local targetDist = dist(e.x, e.y, curStep.node.x, curStep.node.y)
        if self.progressKey ~= curKey then
            self.progressKey = curKey
            self.progressDist = targetDist
            self.progressTimer = 0
        elseif targetDist < (self.progressDist or targetDist) - 2.0 then
            self.progressDist = targetDist
            self.progressTimer = 0
        else
            self.progressTimer = self.progressTimer + dt
            if isJumpEdge(curEdge) and self.progressTimer > 0.9 then
                self:markEdgeFailed(curEdge)
            end
        end
    else
        self.progressKey = nil
        self.progressDist = nil
        self.progressTimer = 0
    end

    -- Local stuck detection
    local moved = dist(e.x, e.y, self.lastPosX, self.lastPosY)
    if moved < 10 * dt then
        self.stuckTimer = self.stuckTimer + dt
        if self.stuckTimer > 0.65 then
            self.stuckTimer = 0
            local stuckStep = (self.path and self.pathIndex <= #self.path) and self.path[self.pathIndex] or nil
            local stuckEdge = stuckStep and stuckStep.edge or nil
            if isJumpEdge(stuckEdge) then
                self:markEdgeFailed(stuckEdge)
            else
                self.repathTimer = 0
            end
            if e.movement.canJump and (e.onGround or e.airJumpsLeft > 0) then
                intent.jumpPressed = true
                intent.jumpHeld = true
            end
        end
    else
        self.stuckTimer = 0
    end
    self.lastPosX = e.x
    self.lastPosY = e.y

    local dToPlayer = dist(e.x, e.y, player.x, player.y)
    local mv = e.movement
    local atk = e.attack

    -- Direct local override when very close with clear LOS (crisp responsive combat)
    local useDirectChase = (self.state == "CHASE")
        and self.hasLOS
        and dToPlayer < 175
        and (mv.canFly or math.abs(player.y - e.y) < 34)

    if useDirectChase then
        local dx = player.x - e.x
        local dy = player.y - e.y
        if mv.canFly then
            local len = math.max(1, math.sqrt(dx * dx + dy * dy))
            intent.moveX = dx / len
            intent.moveY = dy / len
        else
            if math.abs(dx) > atk.preferredMaxDist * 0.75 then
                intent.moveX = (dx > 0) and 1 or -1
            end
        end
    elseif self.state == "VANTAGE" and self.vantageNode and dist(e.x, e.y, self.vantageNode.x, self.vantageNode.y) < 28 then
        -- On vantage perch: subtle local micro-positioning & hover/peek
        local anchorDx = self.vantageNode.x - e.x
        if mv.canFly then
            intent.moveX = clamp(anchorDx / 20, -0.5, 0.5) + self.strafeDir * 0.25
            intent.moveY = clamp((self.vantageNode.y - e.y) / 20, -0.5, 0.5)
        else
            if math.abs(anchorDx) > 10 then
                intent.moveX = (anchorDx > 0) and 0.6 or -0.6
            end
        end
    else
        local ok = self:stepPathFollowing(intent, tilemap)
        if not ok and self.state == "EVADE" then
            -- Fallback local flee vector away from player
            local fleeX = e.x - player.x
            local fleeY = e.y - player.y
            local len = math.max(1, math.sqrt(fleeX * fleeX + fleeY * fleeY))
            if mv.canFly then
                intent.moveX = fleeX / len
                intent.moveY = fleeY / len
            else
                intent.moveX = (fleeX >= 0) and 1 or -1
            end
        end
    end

    -- Local runtime incoming-projectile dodge reaction
    if threat and self.dodgeCooldown <= 0 then
        self.dodgeCooldown = 0.45
        if mv.canFly then
            -- Perpendicular dodge away from projectile velocity
            local p = threat.proj
            local pLen = math.max(1, math.sqrt(p.vx * p.vx + p.vy * p.vy))
            local perpX, perpY = -p.vy / pLen, p.vx / pLen
            local dot = (e.x - threat.cx) * perpX + (e.y - threat.cy) * perpY
            if dot < 0 then
                perpX, perpY = -perpX, -perpY
            end
            intent.moveX = clamp(intent.moveX * 0.4 + perpX * 0.9, -1, 1)
            intent.moveY = clamp(intent.moveY * 0.4 + perpY * 0.9, -1, 1)
        elseif mv.canJump and (e.onGround or e.airJumpsLeft > 0) then
            intent.jumpPressed = true
            intent.jumpHeld = true
        end
    end

    -- Blend local separation steering so enemies don't stack on top of each other
    local sepX, sepY = self:computeLocalSeparation(allEnemies)
    if mv.canFly then
        intent.moveX = clamp(intent.moveX + sepX * 0.55, -1, 1)
        intent.moveY = clamp(intent.moveY + sepY * 0.55, -1, 1)
    elseif math.abs(sepX) > 0.25 and math.abs(intent.moveX) < 0.2 then
        intent.moveX = clamp(sepX, -1, 1)
    end

    -- Combat aiming & attack execution
    if atk.id == "ranged" then
        -- Runtime velocity lead prediction
        local leadT = clamp(dToPlayer / atk.projectileSpeed * 0.65, 0, 0.45)
        local predX = player.x + player.vx * leadT
        local predY = player.y + player.vy * leadT * 0.5
        if Collision.hasLineOfSight(tilemap, e.x, e.y, predX, predY) then
            intent.aimX = predX
            intent.aimY = predY
        else
            intent.aimX = player.x
            intent.aimY = player.y
        end

        if self.hasLOS and dToPlayer <= 560 and e.attackCooldown <= 0 then
            intent.attackPressed = true
        end
    else
        -- Close combat
        intent.aimX = player.x
        intent.aimY = player.y
        if self.hasLOS and dToPlayer <= atk.range + 22 and e.attackCooldown <= 0 then
            intent.attackPressed = true
        end
    end

    return intent
end

function AI:drawDebug(player)
    local e = self.enemy
    if not e.alive then
        return
    end

    -- Draw planned traversal path
    if self.path and #self.path >= 2 then
        if self.state == "CHASE" then
            love.graphics.setColor(1.0, 0.35, 0.32, 0.85)
        elseif self.state == "VANTAGE" then
            love.graphics.setColor(0.84, 0.48, 1.0, 0.85)
        else
            love.graphics.setColor(1.0, 0.88, 0.28, 0.85)
        end

        local prevX, prevY = e.x, e.y
        for i = math.max(1, self.pathIndex), #self.path do
            local n = self.path[i].node
            love.graphics.line(prevX, prevY, n.x, n.y)
            love.graphics.circle("fill", n.x, n.y, 3)
            prevX, prevY = n.x, n.y
        end
    end

    -- Highlight target vantage point
    if self.vantageNode then
        love.graphics.setColor(0.84, 0.48, 1.0, 0.95)
        love.graphics.rectangle("line", self.vantageNode.x - 9, self.vantageNode.y - 9, 18, 18)
    end

    -- Highlight target evade node
    if self.evadeNode then
        love.graphics.setColor(1.0, 0.88, 0.28, 0.95)
        love.graphics.circle("line", self.evadeNode.x, self.evadeNode.y, 9)
    end

    -- Draw LOS ray to player
    if player and player.alive then
        if self.hasLOS then
            love.graphics.setColor(0.35, 0.95, 0.55, 0.25)
        else
            love.graphics.setColor(0.95, 0.30, 0.30, 0.16)
        end
        love.graphics.line(e.x, e.y, player.x, player.y)
    end
end

return AI
