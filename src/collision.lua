local Collision = {}

local EPS = 0.01
local MAX_STEP_HEIGHT = 17.0

local function getTileRange(tilemap, left, top, right, bottom)
    local ts = tilemap.tileSize
    local minTx = math.floor((left + EPS) / ts) + 1
    local maxTx = math.floor((right - EPS) / ts) + 1
    local minTy = math.floor((top + EPS) / ts) + 1
    local maxTy = math.floor((bottom - EPS) / ts) + 1
    return minTx, maxTx, minTy, maxTy
end

local function aabbIntersects(ax1, ay1, ax2, ay2, bx1, by1, bx2, by2)
    return ax1 < (bx2 - EPS) and ax2 > (bx1 + EPS)
       and ay1 < (by2 - EPS) and ay2 > (by1 + EPS)
end

local function overlapsDynamicSolid(tilemap, ax1, ay1, ax2, ay2)
    local dyn = tilemap and tilemap.dynamicSolids
    if not dyn then
        return false
    end
    for _, r in ipairs(dyn) do
        if aabbIntersects(ax1, ay1, ax2, ay2, r.x1, r.y1, r.x2, r.y2) then
            return true
        end
    end
    return false
end

function Collision.overlapsSolid(tilemap, x, y, halfW, halfH)
    local ax1, ay1, ax2, ay2 = x - halfW, y - halfH, x + halfW, y + halfH
    local minTx, maxTx, minTy, maxTy = getTileRange(tilemap, ax1, ay1, ax2, ay2)
    for ty = minTy, maxTy do
        for tx = minTx, maxTx do
            local bx1, by1, bx2, by2 = tilemap:getSolidTileAABB(tx, ty)
            if bx1 and aabbIntersects(ax1, ay1, ax2, ay2, bx1, by1, bx2, by2) then
                return true
            end
        end
    end
    return overlapsDynamicSolid(tilemap, ax1, ay1, ax2, ay2)
end

function Collision.clampToTilemap(actor, tilemap)
    local hw, hh = actor.halfW, actor.halfH

    for _ = 1, 2 do
        local minTx, maxTx, minTy, maxTy = getTileRange(
            tilemap,
            actor.x - hw,
            actor.y - hh,
            actor.x + hw,
            actor.y + hh
        )
        local function resolveSolidBox(bx1, by1, bx2, by2)
            local ax1, ay1, ax2, ay2 = actor.x - hw, actor.y - hh, actor.x + hw, actor.y + hh
            if aabbIntersects(ax1, ay1, ax2, ay2, bx1, by1, bx2, by2) then
                local tileCx = (bx1 + bx2) * 0.5
                local tileCy = (by1 + by2) * 0.5
                local tileHalfW = (bx2 - bx1) * 0.5
                local tileHalfH = (by2 - by1) * 0.5
                local dx = actor.x - tileCx
                local dy = actor.y - tileCy
                local overlapX = (hw + tileHalfW) - math.abs(dx)
                local overlapY = (hh + tileHalfH) - math.abs(dy)
                if overlapX > 0 and overlapY > 0 then
                    if overlapX < overlapY then
                        actor.x = actor.x + ((dx >= 0) and overlapX or -overlapX)
                    else
                        actor.y = actor.y + ((dy >= 0) and overlapY or -overlapY)
                    end
                end
            end
        end
        for ty = minTy, maxTy do
            for tx = minTx, maxTx do
                local bx1, by1, bx2, by2 = tilemap:getSolidTileAABB(tx, ty)
                if bx1 then
                    resolveSolidBox(bx1, by1, bx2, by2)
                end
            end
        end
        local dyn = tilemap.dynamicSolids
        if dyn then
            for _, r in ipairs(dyn) do
                resolveSolidBox(r.x1, r.y1, r.x2, r.y2)
            end
        end
    end
end

function Collision.resolveTilemap(actor, tilemap, dt, platforms)
    local hw, hh = actor.halfW, actor.halfH
    local wasOnGround = actor.onGround
    local dropThrough = (actor.dropThroughTimer or 0) > 0

    actor.onGround = false
    actor.onCeiling = false
    actor.onWallLeft = false
    actor.onWallRight = false
    actor.standingPlatform = nil
    actor.standingOnOneWay = false

    -- 1. Move and resolve X against solid (non-one-way) tiles with grounded step-up support
    local targetX = actor.x + actor.vx * dt
    local minTx, maxTx, minTy, maxTy = getTileRange(
        tilemap,
        targetX - hw,
        actor.y - hh,
        targetX + hw,
        actor.y + hh
    )

    local hitsX = {}
    local minHitTop = math.huge
    for ty = minTy, maxTy do
        for tx = minTx, maxTx do
            local bx1, by1, bx2, by2 = tilemap:getSolidTileAABB(tx, ty)
            if bx1 and aabbIntersects(targetX - hw, actor.y - hh, targetX + hw, actor.y + hh, bx1, by1, bx2, by2) then
                hitsX[#hitsX + 1] = { bx1 = bx1, by1 = by1, bx2 = bx2, by2 = by2 }
                if by1 < minHitTop then
                    minHitTop = by1
                end
            end
        end
    end
    if tilemap.dynamicSolids then
        for _, r in ipairs(tilemap.dynamicSolids) do
            if aabbIntersects(targetX - hw, actor.y - hh, targetX + hw, actor.y + hh, r.x1, r.y1, r.x2, r.y2) then
                hitsX[#hitsX + 1] = { bx1 = r.x1, by1 = r.y1, bx2 = r.x2, by2 = r.y2 }
                if r.y1 < minHitTop then
                    minHitTop = r.y1
                end
            end
        end
    end

    local steppedUp = false
    if #hitsX > 0 and wasOnGround and actor.movement and not actor.movement.canFly and math.abs(actor.vx) > 0.01 then
        local neededLift = (actor.y + hh) - minHitTop
        if neededLift > 0 and neededLift <= MAX_STEP_HEIGHT then
            if not Collision.overlapsSolid(tilemap, actor.x, actor.y - neededLift, hw, hh)
               and not Collision.overlapsSolid(tilemap, targetX, actor.y - neededLift, hw, hh) then
                actor.x = targetX
                actor.y = actor.y - neededLift
                actor.onGround = true
                steppedUp = true
            end
        end
    end

    if not steppedUp then
        actor.x = targetX
        for _, b in ipairs(hitsX) do
            if aabbIntersects(actor.x - hw, actor.y - hh, actor.x + hw, actor.y + hh, b.bx1, b.by1, b.bx2, b.by2) then
                if actor.vx > 0 then
                    actor.x = math.min(actor.x, b.bx1 - hw)
                    actor.vx = 0
                    actor.onWallRight = true
                elseif actor.vx < 0 then
                    actor.x = math.max(actor.x, b.bx2 + hw)
                    actor.vx = 0
                    actor.onWallLeft = true
                end
            end
        end
    end

    -- 2. Move and resolve Y against solid tiles, one-way tiles, and moving platforms
    local prevBottom = actor.y + hh
    actor.y = actor.y + actor.vy * dt
    minTx, maxTx, minTy, maxTy = getTileRange(
        tilemap,
        actor.x - hw,
        actor.y - hh,
        actor.x + hw,
        actor.y + hh
    )
    for ty = minTy, maxTy do
        for tx = minTx, maxTx do
            local bx1, by1, bx2, by2, def = tilemap:getTileAABB(tx, ty)
            if bx1 and aabbIntersects(actor.x - hw, actor.y - hh, actor.x + hw, actor.y + hh, bx1, by1, bx2, by2) then
                if def.oneWay then
                    if actor.vy >= 0 and not dropThrough and prevBottom <= by1 + 4.5 then
                        actor.y = math.min(actor.y, by1 - hh)
                        actor.vy = 0
                        actor.onGround = true
                        actor.standingOnOneWay = true
                    end
                else
                    if actor.vy > 0 then
                        actor.y = math.min(actor.y, by1 - hh)
                        actor.vy = 0
                        actor.onGround = true
                    elseif actor.vy < 0 then
                        actor.y = math.max(actor.y, by2 + hh)
                        actor.vy = 0
                        actor.onCeiling = true
                    end
                end
            end
        end
    end

    -- Closed dynamic gates / solids behave like full solid tiles
    if tilemap.dynamicSolids then
        for _, r in ipairs(tilemap.dynamicSolids) do
            if aabbIntersects(actor.x - hw, actor.y - hh, actor.x + hw, actor.y + hh, r.x1, r.y1, r.x2, r.y2) then
                if actor.vy > 0 then
                    actor.y = math.min(actor.y, r.y1 - hh)
                    actor.vy = 0
                    actor.onGround = true
                elseif actor.vy < 0 then
                    actor.y = math.max(actor.y, r.y2 + hh)
                    actor.vy = 0
                    actor.onCeiling = true
                end
            end
        end
    end

    -- Moving (gliding & swinging) one-way platform landing
    if platforms and platforms.list and actor.vy >= 0 and not dropThrough then
        for _, p in ipairs(platforms.list) do
            local pLeft = p.x - p.halfW
            local pRight = p.x + p.halfW
            local pTop = p.y - p.halfH
            local pPrevTop = p.prevY - p.halfH
            if (actor.x + hw) > (pLeft + EPS) and (actor.x - hw) < (pRight - EPS) then
                if prevBottom <= (pPrevTop + 5.5) and (actor.y + hh) >= pTop then
                    actor.y = pTop - hh
                    actor.vy = 0
                    actor.onGround = true
                    actor.standingPlatform = p
                    actor.standingOnOneWay = true
                end
            end
        end
    end

    -- 3. Sensor probes (1.5 px) for reliable contact state when stationary
    if not actor.onGround then
        actor.onGround = Collision.overlapsSolid(tilemap, actor.x, actor.y + 1.5, hw - 1.0, hh)
    end
    if not actor.onGround and not dropThrough then
        -- Probe static one-way tiles underneath
        local pMinTx, pMaxTx, pMinTy, pMaxTy = getTileRange(
            tilemap,
            actor.x - hw + 1.0,
            actor.y + hh,
            actor.x + hw - 1.0,
            actor.y + hh + 2.0
        )
        for ty = pMinTy, pMaxTy do
            for tx = pMinTx, pMaxTx do
                local bx1, by1, bx2, by2, def = tilemap:getTileAABB(tx, ty)
                if bx1 and def.oneWay and (actor.y + hh) <= by1 + 2.5
                   and aabbIntersects(actor.x - hw + 1.0, actor.y, actor.x + hw - 1.0, actor.y + hh + 2.0, bx1, by1, bx2, by2) then
                    actor.onGround = true
                    actor.standingOnOneWay = true
                end
            end
        end
    end
    if not actor.onGround and not dropThrough and platforms and platforms.list then
        for _, p in ipairs(platforms.list) do
            local pTop = p.y - p.halfH
            if (actor.x + hw) > (p.x - p.halfW + EPS) and (actor.x - hw) < (p.x + p.halfW - EPS) then
                if math.abs((actor.y + hh) - pTop) <= 2.5 then
                    actor.onGround = true
                    actor.standingPlatform = p
                    actor.standingOnOneWay = true
                    break
                end
            end
        end
    end

    -- Crumbling platforms start to fall once an actor (not a loose bone) stands on them.
    if actor.standingPlatform and actor.movement then
        actor.standingPlatform.ridden = true
    end

    if not actor.onWallLeft then
        actor.onWallLeft = Collision.overlapsSolid(tilemap, actor.x - 1.5, actor.y, hw, hh - 2.0)
    end
    if not actor.onWallRight then
        actor.onWallRight = Collision.overlapsSolid(tilemap, actor.x + 1.5, actor.y, hw, hh - 2.0)
    end
end

function Collision.resolveActorOverlaps(actors, tilemap)
    local n = #actors
    for _ = 1, 2 do
        for i = 1, n - 1 do
            local a = actors[i]
            if a.alive then
                for j = i + 1, n do
                    local b = actors[j]
                    if b.alive and not a.passThrough and not b.passThrough then
                        local dx = b.x - a.x
                        local dy = b.y - a.y
                        local minDist = (a.halfW + b.halfW) + 2.0
                        local distSq = dx * dx + dy * dy
                        if distSq < minDist * minDist then
                            local dist = math.sqrt(distSq)
                            local nx, ny
                            if dist < 0.001 then
                                nx = (a.id < b.id) and -1 or 1
                                ny = 0
                                dist = 0
                            else
                                nx = dx / dist
                                ny = dy / dist
                            end

                            local overlap = minDist - dist
                            if a.onGround and b.onGround then
                                local sign = (dx >= 0) and 1 or -1
                                if math.abs(dx) < 0.01 then
                                    sign = (a.id < b.id) and 1 or -1
                                end
                                nx = sign
                                ny = 0
                            end

                            -- A netted body is an immovable box: stand on top of it, or be
                            -- pushed out sideways. Circle normals between two netted bodies
                            -- (one caught mid-jump above) would pin a mobile actor in place.
                            if a.captured ~= b.captured then
                                local c = a.captured and a or b
                                local m = a.captured and b or a
                                if m.y >= c.y - c.halfH * 0.5 then
                                    local sign = (dx >= 0) and 1 or -1
                                    if math.abs(dx) < 0.01 then
                                        sign = (a.id < b.id) and 1 or -1
                                    end
                                    nx = sign
                                    ny = 0
                                end
                            end

                            local pushA = 0.5
                            local pushB = 0.5
                            if a.captured and b.captured then
                                pushA = 0
                                pushB = 0
                            elseif a.captured then
                                pushA = 0
                                pushB = 1
                            elseif b.captured then
                                pushA = 1
                                pushB = 0
                            elseif a.onGround and not b.onGround then
                                pushA = 0.2
                                pushB = 0.8
                            elseif b.onGround and not a.onGround then
                                pushA = 0.8
                                pushB = 0.2
                            end

                            a.x = a.x - nx * overlap * pushA
                            a.y = a.y - ny * overlap * pushA
                            b.x = b.x + nx * overlap * pushB
                            b.y = b.y + ny * overlap * pushB

                            local rvx = b.vx - a.vx
                            local rvy = b.vy - a.vy
                            local relNormal = rvx * nx + rvy * ny
                            if relNormal < 0 then
                                local impulse = relNormal * 0.5
                                a.vx = a.vx + nx * impulse * pushA
                                b.vx = b.vx - nx * impulse * pushB
                                if ny ~= 0 then
                                    a.vy = a.vy + ny * impulse * pushA
                                    b.vy = b.vy - ny * impulse * pushB
                                end
                            end
                        end
                    end
                end
            end
        end

        for i = 1, n do
            if actors[i].alive then
                Collision.clampToTilemap(actors[i], tilemap)
            end
        end
    end
end

local function rayIntersectsAABB(x1, y1, dx, dy, rx1, ry1, rx2, ry2)
    local tmin = 0.0
    local tmax = 1.0

    if math.abs(dx) < 1e-8 then
        if x1 < rx1 or x1 > rx2 then
            return false, nil
        end
    else
        local inv = 1.0 / dx
        local t1 = (rx1 - x1) * inv
        local t2 = (rx2 - x1) * inv
        if t1 > t2 then
            t1, t2 = t2, t1
        end
        if t1 > tmin then tmin = t1 end
        if t2 < tmax then tmax = t2 end
        if tmin > tmax then
            return false, nil
        end
    end

    if math.abs(dy) < 1e-8 then
        if y1 < ry1 or y1 > ry2 then
            return false, nil
        end
    else
        local inv = 1.0 / dy
        local t1 = (ry1 - y1) * inv
        local t2 = (ry2 - y1) * inv
        if t1 > t2 then
            t1, t2 = t2, t1
        end
        if t1 > tmin then tmin = t1 end
        if t2 < tmax then tmax = t2 end
        if tmin > tmax then
            return false, nil
        end
    end

    return true, tmin
end

function Collision.raycastTiles(tilemap, x1, y1, x2, y2)
    local ts = tilemap.tileSize
    local dx = x2 - x1
    local dy = y2 - y1
    local dist = math.sqrt(dx * dx + dy * dy)

    if tilemap.dynamicSolids then
        for _, r in ipairs(tilemap.dynamicSolids) do
            local hit, tHit = rayIntersectsAABB(x1, y1, dx, dy, r.x1, r.y1, r.x2, r.y2)
            if hit then
                local tt = tHit or 0
                return true, x1 + dx * tt, y1 + dy * tt, dist * tt
            end
        end
    end

    local function checkTileHit(tx, ty)
        local bx1, by1, bx2, by2 = tilemap:getSolidTileAABB(tx, ty)
        if not bx1 then
            return false, nil
        end
        return rayIntersectsAABB(x1, y1, dx, dy, bx1, by1, bx2, by2)
    end

    if dist < 0.0001 then
        local tx, ty = tilemap:worldToTile(x1, y1)
        local bx1, by1, bx2, by2 = tilemap:getSolidTileAABB(tx, ty)
        if bx1 and x1 >= bx1 and x1 <= bx2 and y1 >= by1 and y1 <= by2 then
            return true, x1, y1, 0
        end
        return false, x2, y2, 0
    end

    local tx = math.floor(x1 / ts) + 1
    local ty = math.floor(y1 / ts) + 1
    local endTx = math.floor(x2 / ts) + 1
    local endTy = math.floor(y2 / ts) + 1

    local hitStart, tStart = checkTileHit(tx, ty)
    if hitStart then
        return true, x1 + dx * tStart, y1 + dy * tStart, dist * tStart
    end

    local stepX = (dx > 0) and 1 or ((dx < 0) and -1 or 0)
    local stepY = (dy > 0) and 1 or ((dy < 0) and -1 or 0)

    local tMaxX, tDeltaX
    if stepX ~= 0 then
        local nextBoundaryX = (stepX > 0) and (tx * ts) or ((tx - 1) * ts)
        tMaxX = (nextBoundaryX - x1) / dx
        tDeltaX = ts / math.abs(dx)
    else
        tMaxX = math.huge
        tDeltaX = math.huge
    end

    local tMaxY, tDeltaY
    if stepY ~= 0 then
        local nextBoundaryY = (stepY > 0) and (ty * ts) or ((ty - 1) * ts)
        tMaxY = (nextBoundaryY - y1) / dy
        tDeltaY = ts / math.abs(dy)
    else
        tMaxY = math.huge
        tDeltaY = math.huge
    end

    local maxSteps = tilemap.cols + tilemap.rows + 4
    for _ = 1, maxSteps do
        if tx == endTx and ty == endTy then
            return false, x2, y2, dist
        end
        local tNext
        if tMaxX < tMaxY then
            tNext = tMaxX
            tMaxX = tMaxX + tDeltaX
            tx = tx + stepX
        else
            tNext = tMaxY
            tMaxY = tMaxY + tDeltaY
            ty = ty + stepY
        end
        if tNext > 1.0 then
            return false, x2, y2, dist
        end
        local hit, tHit = checkTileHit(tx, ty)
        if hit then
            return true, x1 + dx * tHit, y1 + dy * tHit, dist * tHit
        end
    end

    return false, x2, y2, dist
end

function Collision.hasLineOfSight(tilemap, x1, y1, x2, y2)
    local hit = Collision.raycastTiles(tilemap, x1, y1, x2, y2)
    return not hit
end

function Collision.segmentClearForBox(tilemap, x1, y1, x2, y2, halfW, halfH)
    local dx = x2 - x1
    local dy = y2 - y1
    local dist = math.sqrt(dx * dx + dy * dy)
    local steps = math.max(2, math.ceil(dist / 10))
    for i = 0, steps do
        local t = i / steps
        local cx = x1 + dx * t
        local cy = y1 + dy * t
        if Collision.overlapsSolid(tilemap, cx, cy, halfW, halfH) then
            return false
        end
    end
    return true
end

function Collision.aabbOverlap(ax, ay, ahw, ahh, bx, by, bhw, bhh)
    return math.abs(ax - bx) < (ahw + bhw) and math.abs(ay - by) < (ahh + bhh)
end

return Collision
