local Collision = require("src.collision")

local NavGraph = {}
NavGraph.__index = NavGraph

local function dist(x1, y1, x2, y2)
    local dx = x2 - x1
    local dy = y2 - y1
    return math.sqrt(dx * dx + dy * dy)
end

local function edgeKey(edge)
    local key = edge.key
    if not key then
        key = edge.from .. ">" .. edge.to .. ":" .. edge.type
        edge.key = key
    end
    return key
end

-- Check if a parabolic jump arc from (x1, y1) to (x2, y2) clears solid tiles.
-- Sampled densely along both axes so narrow partial tiles (e.g. 12px pillars,
-- 8-12px ledges) cannot slip between samples and create phantom jump edges.
local function jumpArcClear(tilemap, x1, y1, x2, y2, extraApex)
    local peakY = math.min(y1, y2) - extraApex
    local hw, hh = 10, 10
    local dx = x2 - x1
    local dy = y2 - y1
    local cy = 2 * peakY - 0.5 * (y1 + y2)
    local span = math.abs(dx) + math.abs(dy) + extraApex * 2
    local steps = math.max(8, math.ceil(span / 12))
    for i = 1, steps - 1 do
        local t = i / steps
        local omt = 1 - t
        local x = x1 + dx * t
        local y = omt * omt * y1 + 2 * omt * t * cy + t * t * y2
        if Collision.overlapsSolid(tilemap, x, y, hw, hh) then
            return false
        end
    end
    return true
end

-- opts.yield: optional function called periodically during bake; NavCache
-- passes one that yields the bake coroutine so it can be time-sliced.
function NavGraph.new(tilemap, platforms, opts)
    local self = setmetatable({}, NavGraph)
    self.yieldFn = opts and opts.yield or nil
    self.tilemap = tilemap
    self.platforms = platforms
    self.nodes = {}
    self.edges = {}
    self.adj = {}
    self.platformNodes = {}
    self.dynamicAdj = {}
    self.platformEdgeTimer = 0
    self:bake()
    self.yieldFn = nil
    return self
end

-- Re-attach a cached graph to the live world: same state a fresh bake would
-- have (live tilemap, platform nodes at current positions, fresh platform edges).
function NavGraph:activate(tilemap)
    self.tilemap = tilemap
    for _, node in ipairs(self.platformNodes) do
        local p = node.platform
        p.navNode = node
        node.x = p.x
        node.y = p.y + node.yOffset
        node.tx, node.ty = tilemap:worldToTile(p.x, node.y)
    end
    self.platformEdgeTimer = 0
    self:refreshPlatformEdges()
end

function NavGraph:addNode(tx, ty, x, y, kind, wallDir, surfaceY)
    local id = #self.nodes + 1
    local node = {
        id = id,
        tx = tx,
        ty = ty,
        x = x,
        y = y,
        surfaceY = surfaceY,
        kind = kind, -- "ground", "wall", "air"
        wallDir = wallDir or 0, -- -1 = wall on left, +1 = wall on right
        isEdge = false,
    }
    self.nodes[id] = node
    self.adj[id] = {}
    return node
end

function NavGraph:addEdge(fromId, toId, edgeType, cost)
    for _, e in ipairs(self.adj[fromId]) do
        if e.to == toId and e.type == edgeType then
            if cost < e.cost then
                e.cost = cost
            end
            return
        end
    end
    local edge = {
        from = fromId,
        to = toId,
        type = edgeType, -- "walk", "hop", "drop", "jump", "double_jump", "wall_jump", "fly"
        cost = cost,
    }
    self.edges[#self.edges + 1] = edge
    self.adj[fromId][#self.adj[fromId] + 1] = edge
end

function NavGraph:bake()
    local tm = self.tilemap
    local ts = tm.tileSize

    local groundByCol = {} -- tx -> sorted list (top to bottom) of ground nodes
    local occupied = {}    -- "tx,ty" -> true

    for tx = 1, tm.cols do
        groundByCol[tx] = {}
    end

    -- 1. Ground nodes: placed on the actual top surface of any standable solid, partial, or one-way tile AABB
    for ty = 2, tm.rows do
        for tx = 2, tm.cols - 1 do
            local bx1, by1, bx2, _, def = tm:getTileAABB(tx, ty)
            if bx1 and (bx2 - bx1) >= 16 then
                local standX = (bx1 + bx2) * 0.5
                local standY = by1 - 12 -- standing center for ~24px tall actor
                if standY > ts and not Collision.overlapsSolid(tm, standX, standY, 10, 11) then
                    local standTx, standTy = tm:worldToTile(standX, standY)
                    local node = self:addNode(standTx, standTy, standX, standY, "ground", 0, by1)
                    node.isOneWay = (def and def.oneWay == true)
                    local list = groundByCol[tx]
                    list[#list + 1] = node
                    occupied[standTx .. "," .. standTy] = true
                end
            end
        end
    end

    -- 2. Wall-jump anchor nodes along tall solid/partial vertical wall faces
    for ty = 3, tm.rows - 2 do
        for tx = 1, tm.cols do
            local bx1, by1, bx2, by2 = tm:getTileAABB(tx, ty)
            if bx1 and (by2 - by1) >= 24 then
                for _, dir in ipairs({ -1, 1 }) do
                    local airTx = tx + dir
                    if airTx >= 2 and airTx <= tm.cols - 1 then
                        local wallFaceX = (dir == 1) and bx2 or bx1
                        local nodeX = wallFaceX + dir * 12
                        local nodeY = (by1 + by2) * 0.5
                        local key = airTx .. "," .. ty
                        if not occupied[key]
                           and (ty % 2 == 0 or not tm:isSolidTile(tx, ty - 1))
                           and not Collision.overlapsSolid(tm, nodeX, nodeY, 10, 10)
                           and not Collision.overlapsSolid(tm, nodeX, nodeY + ts * 0.6, 8, 6) then
                            self:addNode(airTx, ty, nodeX, nodeY, "wall", -dir, nil)
                            occupied[key] = true
                        end
                    end
                end
            end
        end
    end

    -- 3. Air nodes on a coarse grid + ledge overhangs for flying and aerial pathing
    local yieldFn = self.yieldFn
    for ty = 2, tm.rows - 2 do
        if yieldFn then yieldFn() end
        for tx = 2, tm.cols - 1 do
            local key = tx .. "," .. ty
            if not occupied[key] then
                local onCoarseGrid = (tx % 3 == 2) and (ty % 3 == 2)
                local nearPlatformEdge = false
                if tm:isSolidTile(tx - 1, ty + 1) and not tm:isSolidTile(tx, ty + 1) and not tm:isSolidTile(tx - 1, ty) then
                    nearPlatformEdge = true
                elseif tm:isSolidTile(tx + 1, ty + 1) and not tm:isSolidTile(tx, ty + 1) and not tm:isSolidTile(tx + 1, ty) then
                    nearPlatformEdge = true
                end
                if onCoarseGrid or nearPlatformEdge then
                    local x, y = tm:tileToWorldCenter(tx, ty)
                    if not Collision.overlapsSolid(tm, x, y, 10, 10) then
                        self:addNode(tx, ty, x, y, "air", 0, nil)
                        occupied[key] = true
                    end
                end
            end
        end
    end

    -- 4. Walk, Step-Up, Hop, and Drop edges between ground nodes in adjacent columns
    for _, node in ipairs(self.nodes) do
        if yieldFn then yieldFn() end
        if node.kind == "ground" then
            local tx = node.tx
            for _, dir in ipairs({ -1, 1 }) do
                local nx = tx + dir
                if nx >= 2 and nx <= tm.cols - 1 then
                    local adjGround = nil
                    -- Check for a walkable/step-compatible ground node in adjacent column
                    for _, cand in ipairs(groundByCol[nx]) do
                        local stepRise = node.surfaceY - cand.surfaceY
                        if stepRise <= 17 and stepRise >= -24 then
                            local checkY = math.min(node.y, cand.y)
                            if Collision.segmentClearForBox(tm, node.x, checkY, cand.x, checkY, 10, 10)
                               and Collision.segmentClearForBox(tm, cand.x, checkY, cand.x, cand.y, 10, 10) then
                                adjGround = cand
                                break
                            end
                        end
                    end

                    if adjGround then
                        local stepCost = dist(node.x, node.y, adjGround.x, adjGround.y)
                        self:addEdge(node.id, adjGround.id, "walk", stepCost)
                        self:addEdge(node.id, adjGround.id, "hop", stepCost * 1.15)
                    else
                        -- Potential drop-off edge: find highest reachable ground node below in column nx
                        node.isEdge = true
                        local dropStartX = node.x + dir * ts
                        if Collision.segmentClearForBox(tm, node.x, node.y, dropStartX, node.y, 10, 10) then
                            for _, cand in ipairs(groundByCol[nx]) do
                                if cand.surfaceY > node.surfaceY + 17 then
                                    if Collision.segmentClearForBox(tm, dropStartX, node.y, cand.x, cand.y, 10, 10) then
                                        local d = dist(node.x, node.y, cand.x, cand.y)
                                        self:addEdge(node.id, cand.id, "drop", d * 1.1)
                                    end
                                    break
                                end
                            end
                        end

                        -- Wider running drop (nx + dir)
                        local nx2 = nx + dir
                        if nx2 >= 2 and nx2 <= tm.cols - 1 then
                            local drop2X = node.x + dir * ts * 2
                            if Collision.segmentClearForBox(tm, node.x, node.y, drop2X, node.y, 10, 10) then
                                for _, cand in ipairs(groundByCol[nx2]) do
                                    if cand.surfaceY > node.surfaceY + 17 then
                                        if Collision.segmentClearForBox(tm, drop2X, node.y, cand.x, cand.y, 10, 10) then
                                            local d = dist(node.x, node.y, cand.x, cand.y)
                                            self:addEdge(node.id, cand.id, "drop", d * 1.15)
                                        end
                                        break
                                    end
                                end
                            end
                        end
                    end
                end
            end

            -- One-way platforms allow dropping straight down to the ground surface below
            if node.isOneWay then
                for _, cand in ipairs(groundByCol[tx]) do
                    if cand.surfaceY > node.surfaceY + 17 then
                        if Collision.segmentClearForBox(tm, node.x, node.y, cand.x, cand.y, 10, 10) then
                            local d = dist(node.x, node.y, cand.x, cand.y)
                            self:addEdge(node.id, cand.id, "drop", d * 1.05)
                        end
                        break
                    end
                end
            end
        end
    end

    -- 5. Jump, Double-Jump, Wall-Jump, and Fly edges
    local numNodes = #self.nodes
    for i = 1, numNodes do
        if yieldFn then yieldFn() end
        local a = self.nodes[i]
        for j = 1, numNodes do
            if i ~= j then
                local b = self.nodes[j]
                local dx = b.x - a.x
                local dy = b.y - a.y -- negative = upward
                local absDx = math.abs(dx)
                local d = math.sqrt(dx * dx + dy * dy)

                local sameAdjacentGround = (a.kind == "ground" and b.kind == "ground"
                    and math.abs(a.tx - b.tx) == 1
                    and math.abs(a.surfaceY - b.surfaceY) <= 24)

                if not sameAdjacentGround then
                    if d <= 165 then
                        if Collision.segmentClearForBox(tm, a.x, a.y, b.x, b.y, 10, 10) then
                            self:addEdge(a.id, b.id, "fly", d)
                        end
                    end

                    if a.kind == "ground" and (b.kind == "ground" or b.kind == "wall") then
                        if absDx <= 185 and dy >= -100 and dy <= 170 then
                            local apex = (dy < 0) and 20 or 32
                            if jumpArcClear(tm, a.x, a.y, b.x, b.y, apex) then
                                self:addEdge(a.id, b.id, "jump", d * 1.25 + 12)
                            end
                        elseif absDx <= 265 and dy >= -175 and dy <= 210 then
                            local apex = (dy < 0) and 32 or 44
                            if jumpArcClear(tm, a.x, a.y, b.x, b.y, apex) then
                                self:addEdge(a.id, b.id, "double_jump", d * 1.45 + 24)
                            end
                        end
                    end

                    if a.kind == "wall" and (b.kind == "wall" or b.kind == "ground") then
                        local kicksAway = (dx * (-a.wallDir) > 8)
                        local climbsTopLedge = (b.kind == "ground" and absDx <= 48 and dy >= -72 and dy < 0)
                        if (kicksAway and absDx <= 170 and dy >= -125 and dy <= 140)
                           or climbsTopLedge then
                            if jumpArcClear(tm, a.x, a.y, b.x, b.y, 18) then
                                self:addEdge(a.id, b.id, "wall_jump", d * 1.2 + 10)
                            end
                        end
                    end
                end
            end
        end
    end

    self:addPlatformNodes()
    self:refreshPlatformEdges()
end

-- Moving platforms get one live node each so A* can route onto/off them.
function NavGraph:addPlatformNodes()
    if not self.platforms then
        return
    end
    for _, p in ipairs(self.platforms.list) do
        local node = self:addNode(0, 0, p.x, 0, "platform", 0, nil)
        node.platform = p
        node.yOffset = -p.halfH - 12
        node.y = p.y + node.yOffset
        node.tx, node.ty = self.tilemap:worldToTile(p.x, node.y)
        node.isOneWay = true
        p.navNode = node
        self.platformNodes[#self.platformNodes + 1] = node
    end
end

-- Called every frame: keep platform node positions live so tracked paths follow
-- the moving platform; rebuild platform adjacency periodically as positions shift.
function NavGraph:updatePlatforms(dt)
    if not self.platforms then
        return
    end
    for _, node in ipairs(self.platformNodes) do
        local p = node.platform
        node.x = p.x
        node.y = p.y + node.yOffset
        node.tx, node.ty = self.tilemap:worldToTile(p.x, node.y)
    end
    self.platformEdgeTimer = self.platformEdgeTimer - dt
    if self.platformEdgeTimer <= 0 then
        self.platformEdgeTimer = 0.20
        self:refreshPlatformEdges()
    end
end

function NavGraph:refreshPlatformEdges()
    self.dynamicAdj = {}
    if #self.platformNodes == 0 then
        return
    end

    local function standable(n)
        return n.kind == "ground" or n.kind == "platform"
    end

    local function addDyn(a, b, edgeType, cost)
        local adj = self.dynamicAdj[a.id]
        if not adj then
            adj = {}
            self.dynamicAdj[a.id] = adj
        end
        for _, e in ipairs(adj) do
            if e.to == b.id and e.type == edgeType then
                if cost < e.cost then
                    e.cost = cost
                end
                return
            end
        end
        adj[#adj + 1] = { from = a.id, to = b.id, type = edgeType, cost = cost }
    end

    local all = self.nodes
    for _, pn in ipairs(self.platformNodes) do
        for _, other in ipairs(all) do
            if other.id ~= pn.id then
                local dx, dy = other.x - pn.x, other.y - pn.y
                local absDx = math.abs(dx)
                local d = math.sqrt(dx * dx + dy * dy)
                if d <= 210 and Collision.segmentClearForBox(self.tilemap, pn.x, pn.y, other.x, other.y, 10, 10) then
                    addDyn(pn, other, "fly", d)
                    addDyn(other, pn, "fly", d)
                end
                if standable(other) then
                    self:addPlatformTraversal(pn, other, dx, dy, absDx, d, addDyn)
                    self:addPlatformTraversal(other, pn, -dx, -dy, absDx, d, addDyn)
                end
            end
        end
    end
end

function NavGraph:addPlatformTraversal(fromNode, toNode, dx, dy, absDx, d, addDyn)
    local tm = self.tilemap

    -- Step / hop directly across (used when a platform is level with a ledge)
    if absDx <= 60 and math.abs(dy) <= 20 then
        if Collision.segmentClearForBox(tm, fromNode.x, fromNode.y, toNode.x, toNode.y, 10, 10) then
            addDyn(fromNode, toNode, "walk", d)
            addDyn(fromNode, toNode, "hop", d * 1.15)
        end
    end

    -- Step/run off the edge and fall down onto a lower target
    if dy > 17 and dy <= 220 and absDx <= 150 then
        if Collision.segmentClearForBox(tm, fromNode.x, fromNode.y, toNode.x, toNode.y, 10, 10) then
            addDyn(fromNode, toNode, "drop", d * 1.1)
        end
    end

    -- Jump / double-jump across the gap
    if absDx <= 185 and dy >= -100 and dy <= 170 then
        local apex = (dy < 0) and 20 or 32
        if jumpArcClear(tm, fromNode.x, fromNode.y, toNode.x, toNode.y, apex) then
            addDyn(fromNode, toNode, "jump", d * 1.25 + 12)
        end
    elseif absDx <= 265 and dy >= -175 and dy <= 210 then
        local apex = (dy < 0) and 32 or 44
        if jumpArcClear(tm, fromNode.x, fromNode.y, toNode.x, toNode.y, apex) then
            addDyn(fromNode, toNode, "double_jump", d * 1.45 + 24)
        end
    end
end

-- Merged adjacency (static + live platform edges) for search.
function NavGraph:neighbors(id)
    local out = {}
    local base = self.adj[id]
    if base then
        for _, e in ipairs(base) do
            out[#out + 1] = e
        end
    end
    local dyn = self.dynamicAdj[id]
    if dyn then
        for _, e in ipairs(dyn) do
            out[#out + 1] = e
        end
    end
    return out
end

function NavGraph.canTraverseEdge(edgeType, movementId)
    if movementId == "walk" then
        return edgeType == "walk" or edgeType == "drop"
    elseif movementId == "jump" then
        return edgeType == "hop"
            or edgeType == "drop"
            or edgeType == "jump"
            or edgeType == "double_jump"
            or edgeType == "wall_jump"
    elseif movementId == "walk_jump" then
        return edgeType == "walk"
            or edgeType == "drop"
            or edgeType == "jump"
            or edgeType == "double_jump"
            or edgeType == "wall_jump"
    elseif movementId == "fly" then
        return edgeType == "fly" or edgeType == "walk" or edgeType == "drop"
    end
    return false
end

function NavGraph:isNodeValidForMovement(node, movementId)
    if movementId == "walk" then
        return node.kind == "ground" or node.kind == "platform"
    elseif movementId == "jump" or movementId == "walk_jump" then
        return node.kind == "ground" or node.kind == "wall" or node.kind == "platform"
    elseif movementId == "fly" then
        return true
    end
    return false
end

function NavGraph:findNearestNode(x, y, movementId, preferGround)
    local bestNode = nil
    local bestScore = math.huge
    -- Score = distance + 220 without line of sight + 24 for wall nodes. Every
    -- candidate scores at most d + wall + 220, so the best is <= the smallest
    -- such bound; nodes whose d + wall already exceeds it cannot win. Skipping
    -- them avoids one long LOS raycast per node in the graph, with the same
    -- result (including first-in-order tie breaks).
    local bound = math.huge
    for _, node in ipairs(self.nodes) do
        if self:isNodeValidForMovement(node, movementId)
           and ((not preferGround) or node.kind == "ground" or node.kind == "platform") then
            local ub = dist(x, y, node.x, node.y) + 220 + ((node.kind == "wall") and 24 or 0)
            if ub < bound then
                bound = ub
            end
        end
    end
    for _, node in ipairs(self.nodes) do
        if self:isNodeValidForMovement(node, movementId) then
            if ((not preferGround) or node.kind == "ground" or node.kind == "platform")
               and dist(x, y, node.x, node.y) + ((node.kind == "wall") and 24 or 0) <= bound then
                local d = dist(x, y, node.x, node.y)
                local score = d
                if not Collision.hasLineOfSight(self.tilemap, x, y, node.x, node.y) then
                    score = score + 220
                end
                if node.kind == "wall" then
                    score = score + 24
                end
                if score < bestScore then
                    bestScore = score
                    bestNode = node
                end
            end
        end
    end
    if not bestNode and preferGround then
        return self:findNearestNode(x, y, movementId, false)
    end
    return bestNode
end

-- Binary min-heap of (dist, id) pairs, ordered by dist then id: pops nodes in
-- exactly the order a linear "lowest dist, then lowest index" scan would.
local function heapLess(hd, hi, a, b)
    local da, db = hd[a], hd[b]
    return da < db or (da == db and hi[a] < hi[b])
end

local function heapPush(hd, hi, n, d, id)
    n = n + 1
    hd[n], hi[n] = d, id
    local c = n
    while c > 1 do
        local p = math.floor(c / 2)
        if heapLess(hd, hi, c, p) then
            hd[c], hd[p] = hd[p], hd[c]
            hi[c], hi[p] = hi[p], hi[c]
            c = p
        else
            break
        end
    end
    return n
end

local function heapPop(hd, hi, n)
    local d, id = hd[1], hi[1]
    hd[1], hi[1] = hd[n], hi[n]
    hd[n], hi[n] = nil, nil
    n = n - 1
    local p = 1
    while true do
        local l, r = p * 2, p * 2 + 1
        local m = p
        if l <= n and heapLess(hd, hi, l, m) then m = l end
        if r <= n and heapLess(hd, hi, r, m) then m = r end
        if m == p then
            break
        end
        hd[m], hd[p] = hd[p], hd[m]
        hi[m], hi[p] = hi[p], hi[m]
        p = m
    end
    return d, id, n
end

function NavGraph:computeDistancesFrom(startId, movementId, avoid)
    local distMap = {}
    local prevEdge = {}
    local visited = {}
    for i = 1, #self.nodes do
        distMap[i] = math.huge
    end
    distMap[startId] = 0

    local hd, hi, hn = {}, {}, 0
    hn = heapPush(hd, hi, hn, 0, startId)
    while hn > 0 do
        local d, u
        d, u, hn = heapPop(hd, hi, hn)
        if not visited[u] and d == distMap[u] then
        visited[u] = true

        for _, edge in ipairs(self:neighbors(u)) do
            if NavGraph.canTraverseEdge(edge.type, movementId)
               and not (avoid and avoid[edgeKey(edge)]) then
                local v = edge.to
                local alt = distMap[u] + edge.cost
                if alt < distMap[v] then
                    distMap[v] = alt
                    prevEdge[v] = edge
                    if not visited[v] then
                        hn = heapPush(hd, hi, hn, alt, v)
                    end
                end
            end
        end
        end
    end

    return distMap, prevEdge
end

function NavGraph.reconstructPath(nodes, prevEdge, startId, goalId)
    if startId == goalId then
        return { { node = nodes[startId], edge = nil } }
    end
    if not prevEdge[goalId] then
        return nil
    end
    local rev = {}
    local cur = goalId
    local safety = 0
    while cur and cur ~= startId and safety < 300 do
        safety = safety + 1
        local edge = prevEdge[cur]
        if not edge then
            return nil
        end
        rev[#rev + 1] = { node = nodes[cur], edge = edge }
        cur = edge.from
    end
    if cur ~= startId then
        return nil
    end
    rev[#rev + 1] = { node = nodes[startId], edge = nil }

    local path = {}
    for i = #rev, 1, -1 do
        path[#path + 1] = rev[i]
    end
    return path
end

function NavGraph:findPath(startId, goalId, movementId, avoid)
    if not startId or not goalId then
        return nil
    end
    if startId == goalId then
        return { { node = self.nodes[startId], edge = nil } }
    end

    local goalNode = self.nodes[goalId]
    local gScore = {}
    local fScore = {}
    local prevEdge = {}
    local openSet = { [startId] = true }
    local closedSet = {}

    for i = 1, #self.nodes do
        gScore[i] = math.huge
        fScore[i] = math.huge
    end
    gScore[startId] = 0
    fScore[startId] = dist(self.nodes[startId].x, self.nodes[startId].y, goalNode.x, goalNode.y)

    while true do
        local current = nil
        local bestF = math.huge
        for id in pairs(openSet) do
            if fScore[id] < bestF then
                bestF = fScore[id]
                current = id
            end
        end
        if not current then
            return nil
        end
        if current == goalId then
            return NavGraph.reconstructPath(self.nodes, prevEdge, startId, goalId)
        end

        openSet[current] = nil
        closedSet[current] = true

        for _, edge in ipairs(self:neighbors(current)) do
            if NavGraph.canTraverseEdge(edge.type, movementId)
               and not (avoid and avoid[edgeKey(edge)]) then
                local neighbor = edge.to
                if not closedSet[neighbor] then
                    local tentativeG = gScore[current] + edge.cost
                    if tentativeG < gScore[neighbor] then
                        prevEdge[neighbor] = edge
                        gScore[neighbor] = tentativeG
                        local nNode = self.nodes[neighbor]
                        fScore[neighbor] = tentativeG + dist(nNode.x, nNode.y, goalNode.x, goalNode.y)
                        openSet[neighbor] = true
                    end
                end
            end
        end
    end
end

function NavGraph:findBestApproachNode(startId, targetX, targetY, movementId, avoid)
    local distMap, prevEdge = self:computeDistancesFrom(startId, movementId, avoid)
    local bestNode = nil
    local bestCost = math.huge
    for _, node in ipairs(self.nodes) do
        local gDist = distMap[node.id]
        if gDist < math.huge then
            local toTarget = dist(node.x, node.y, targetX, targetY)
            local losBonus = Collision.hasLineOfSight(self.tilemap, node.x, node.y, targetX, targetY) and -75 or 0
            local score = toTarget + gDist * 0.12 + losBonus
            if score < bestCost then
                bestCost = score
                bestNode = node
            end
        end
    end
    if not bestNode then
        return nil, nil
    end
    return bestNode, NavGraph.reconstructPath(self.nodes, prevEdge, startId, bestNode.id)
end

function NavGraph:findBestVantageNode(enemy, player, allEnemies, avoid)
    local movementId = enemy.movement.id
    local attackId = enemy.attack.id
    local startNode = self:findNearestNode(enemy.x, enemy.y, movementId, movementId ~= "fly")
    if not startNode then
        return nil, nil
    end

    local distMap, prevEdge = self:computeDistancesFrom(startNode.id, movementId, avoid)
    local idealMin = (attackId == "ranged") and 180 or 70
    local idealMax = (attackId == "ranged") and 390 or 200

    local bestNode = nil
    local bestScore = -math.huge

    for _, node in ipairs(self.nodes) do
        local travelCost = distMap[node.id]
        if travelCost < math.huge and node.kind ~= "wall" then
            if movementId == "fly" or node.kind == "ground" or node.kind == "platform" then
                local dToPlayer = dist(node.x, node.y, player.x, player.y)
                local hasLOS = Collision.hasLineOfSight(self.tilemap, node.x, node.y, player.x, player.y)

                if hasLOS and dToPlayer >= 85 and dToPlayer <= 560 then
                    local score = 0
                    local heightAdv = player.y - node.y
                    if heightAdv > 16 then
                        score = score + math.min(heightAdv * 0.75, 190)
                    elseif heightAdv < -20 then
                        score = score - 60
                    end

                    if dToPlayer >= idealMin and dToPlayer <= idealMax then
                        score = score + 140
                    else
                        local rangeErr = (dToPlayer < idealMin) and (idealMin - dToPlayer) or (dToPlayer - idealMax)
                        score = score - rangeErr * 0.65
                    end

                    score = score - travelCost * 0.18

                    for _, other in ipairs(allEnemies) do
                        if other ~= enemy and other.alive and other.ai and other.ai.vantageNode then
                            local allyDist = dist(node.x, node.y, other.ai.vantageNode.x, other.ai.vantageNode.y)
                            if allyDist < 90 then
                                score = score - (90 - allyDist) * 1.4
                            end
                        end
                    end

                    if enemy.ai and enemy.ai.vantageNode and enemy.ai.vantageNode.id == node.id then
                        score = score + 38
                    end

                    if score > bestScore then
                        bestScore = score
                        bestNode = node
                    end
                end
            end
        end
    end

    if not bestNode then
        return nil, nil
    end
    return bestNode, NavGraph.reconstructPath(self.nodes, prevEdge, startNode.id, bestNode.id)
end

function NavGraph:findBestEvadeNode(enemy, player, avoid, threats)
    local movementId = enemy.movement.id
    local startNode = self:findNearestNode(enemy.x, enemy.y, movementId, movementId ~= "fly")
    if not startNode then
        return nil, nil
    end

    local distMap, prevEdge = self:computeDistancesFrom(startNode.id, movementId, avoid)
    local bestNode = nil
    local bestScore = -math.huge

    for _, node in ipairs(self.nodes) do
        local travelCost = distMap[node.id]
        if travelCost < math.huge and node.kind ~= "wall" then
            if movementId == "fly" or node.kind == "ground" or node.kind == "platform" then
                local dToPlayer = dist(node.x, node.y, player.x, player.y)
                local hasLOS = Collision.hasLineOfSight(self.tilemap, node.x, node.y, player.x, player.y)
                local score = dToPlayer * 0.9 - travelCost * 0.25

                if not hasLOS then
                    score = score + 110
                end
                if node.y < player.y then
                    score = score + 35
                end
                if node.tx <= 3 or node.tx >= self.tilemap.cols - 2 then
                    score = score - 45
                end
                if threats then
                    for _, t in ipairs(threats) do
                        local strength = t.strength or 1
                        local dThreat = dist(node.x, node.y, t.x, t.y)
                        local dangerR = t.radius or 0
                        if dThreat < dangerR then
                            score = score - (dangerR - dThreat) * 1.25 * strength
                        end
                        local nearR = (t.maxRadius or dangerR) + 120
                        if dThreat < nearR then
                            score = score - (nearR - dThreat) * 0.45 * strength
                        end
                    end
                end

                if score > bestScore then
                    bestScore = score
                    bestNode = node
                end
            end
        end
    end

    if not bestNode then
        return nil, nil
    end
    return bestNode, NavGraph.reconstructPath(self.nodes, prevEdge, startNode.id, bestNode.id)
end

-- Flee goal for a bone carrier: get far from the player, break line of sight,
-- keep travel short, and avoid running toward the doghouse or dead-end corners.
function NavGraph:findBestKeepAwayNode(enemy, player, avoid, avoidPoint, avoidRadius, threats)
    local movementId = enemy.movement.id
    local startNode = self:findNearestNode(enemy.x, enemy.y, movementId, movementId ~= "fly")
    if not startNode then
        return nil, nil
    end

    local distMap, prevEdge = self:computeDistancesFrom(startNode.id, movementId, avoid)
    local bestNode = nil
    local bestScore = -math.huge
    local avoidR = avoidRadius or 170

    for _, node in ipairs(self.nodes) do
        local travelCost = distMap[node.id]
        if travelCost < math.huge and node.kind ~= "wall" then
            if movementId == "fly" or node.kind == "ground" or node.kind == "platform" then
                local dToPlayer = dist(node.x, node.y, player.x, player.y)
                local hasLOS = Collision.hasLineOfSight(self.tilemap, node.x, node.y, player.x, player.y)
                local score = dToPlayer - travelCost * 0.35

                if not hasLOS then
                    score = score + 140
                end
                if avoidPoint then
                    local dAvoid = dist(node.x, node.y, avoidPoint.x, avoidPoint.y)
                    if dAvoid < avoidR then
                        score = score - (avoidR - dAvoid) * 0.9
                    end
                    if dAvoid < 64 then
                        score = score - 400
                    end
                end
                if threats then
                    for _, t in ipairs(threats) do
                        local strength = t.strength or 1
                        local dThreat = dist(node.x, node.y, t.x, t.y)
                        local dangerR = t.radius or 0
                        if dThreat < dangerR then
                            score = score - (dangerR - dThreat) * 1.8 * strength
                        end
                        local nearR = (t.maxRadius or dangerR) + 140
                        if dThreat < nearR then
                            score = score - (nearR - dThreat) * 0.55 * strength
                        end
                    end
                end
                if node.tx <= 3 or node.tx >= self.tilemap.cols - 2 then
                    score = score - 70
                end
                if node.ty <= 3 then
                    score = score - 40
                end

                local degree = 0
                for _, e in ipairs(self:neighbors(node.id)) do
                    if NavGraph.canTraverseEdge(e.type, movementId) then
                        degree = degree + 1
                    end
                end
                if degree <= 1 then
                    score = score - 120
                end
                if node.y < player.y then
                    score = score + 35
                end

                if score > bestScore then
                    bestScore = score
                    bestNode = node
                end
            end
        end
    end

    if not bestNode then
        return nil, nil
    end
    return bestNode, NavGraph.reconstructPath(self.nodes, prevEdge, startNode.id, bestNode.id)
end

function NavGraph:drawDebug()
    for _, edge in ipairs(self.edges) do
        local a = self.nodes[edge.from]
        local b = self.nodes[edge.to]
        if edge.type == "walk" or edge.type == "hop" then
            love.graphics.setColor(0.35, 0.70, 0.95, 0.16)
        elseif edge.type == "drop" then
            love.graphics.setColor(0.95, 0.65, 0.25, 0.16)
        elseif edge.type == "jump" or edge.type == "double_jump" then
            love.graphics.setColor(0.45, 0.95, 0.55, 0.16)
        elseif edge.type == "wall_jump" then
            love.graphics.setColor(0.92, 0.38, 0.85, 0.22)
        else
            love.graphics.setColor(0.60, 0.80, 1.00, 0.08)
        end
        love.graphics.line(a.x, a.y, b.x, b.y)
    end

    -- Live platform edges (rebuilt as platforms move)
    love.graphics.setColor(0.98, 0.80, 0.30, 0.30)
    for fromId, dyn in pairs(self.dynamicAdj) do
        local a = self.nodes[fromId]
        for _, edge in ipairs(dyn) do
            local b = self.nodes[edge.to]
            love.graphics.line(a.x, a.y, b.x, b.y)
        end
    end

    for _, node in ipairs(self.nodes) do
        if node.kind == "ground" then
            love.graphics.setColor(0.35, 0.80, 1.0, 0.55)
            love.graphics.rectangle("fill", node.x - 2, node.y - 2, 4, 4)
        elseif node.kind == "platform" then
            love.graphics.setColor(1.0, 0.85, 0.30, 0.95)
            love.graphics.rectangle("fill", node.x - 3, node.y - 3, 6, 6)
        elseif node.kind == "wall" then
            love.graphics.setColor(0.95, 0.45, 0.85, 0.75)
            love.graphics.rectangle("fill", node.x - 2.5, node.y - 2.5, 5, 5)
        else
            love.graphics.setColor(0.65, 0.95, 0.75, 0.45)
            love.graphics.circle("fill", node.x, node.y, 2)
        end
    end
end

return NavGraph
