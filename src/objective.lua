local Collision = require("src.collision")
local Tilemap = require("src.tilemap")

local Objective = {}
Objective.__index = Objective

Objective.GRAVITY = 1150
Objective.PICKUP_DELAY = 0.45
Objective.ENEMY_REGRAB_DELAY = 0.95
Objective.CARRY_SPEED_MUL = 0.9
Objective.WATER_RESPAWN_TIME = 2.5
Objective.UNREACHABLE_RESPAWN_TIME = 6.0
Objective.REACHABLE_NODE_DIST = 96
Objective.DOGHOUSE_HALF_W = Tilemap.TILE_SIZE * 1.5
Objective.DOGHOUSE_HALF_H = Tilemap.TILE_SIZE * 1.75

local function clamp(v, lo, hi)
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

local function now()
    if love and love.timer and love.timer.getTime then
        return love.timer.getTime()
    end
    return os.clock()
end

function Objective.new(opts)
    opts = opts or {}
    local self = setmetatable({}, Objective)
    self.enabled = opts.enabled ~= false
    self.carrierIndex = opts.carrierIndex or 1
    self.startWithPlayer = opts.startWithPlayer == true
    self.doghouseTile = opts.doghouse or opts.doghouseTile or nil

    self.state = "disabled" -- "disabled", "carried", "loose", "delivered"
    self.holder = nil
    self.carrier = nil
    self.bone = nil
    self.doghouse = nil
    self.player = nil
    self.tilemap = nil
    self.platforms = nil
    self.navgraph = nil
    self.enemies = nil
    self.spawnPos = nil

    self.pickupTimer = 0
    self.enemyPickupTimer = 0
    self.recoverTimer = 0
    self.waterTimer = 0
    self.foresightPath = nil
    self.lastHolderX = nil
    self.lastHolderY = nil
    self.deliveredAt = nil

    self._onDamaged = function(actor)
        -- A boss keeps its grip until a net holds it.
        if actor.gripsBone and not actor.captured then
            return
        end
        if (self.gripTimer or 0) > 0 and actor == self.player then
            return
        end
        if self.state == "carried" and self.holder == actor then
            self:dropFrom(actor)
        end
    end
    return self
end

function Objective:bind(player, enemies, tilemap, platforms, navgraph)
    self.player = player
    self.enemies = enemies
    self.tilemap = tilemap
    self.platforms = platforms
    self.navgraph = navgraph

    self.state = "disabled"
    self.holder = nil
    self.carrier = nil
    self.bone = nil
    self.spawnPos = nil
    self.pickupTimer = 0
    self.enemyPickupTimer = 0
    self.recoverTimer = 0
    self.waterTimer = 0
    self.foresightPath = nil
    self.lastHolderX = nil
    self.lastHolderY = nil
    self.deliveredAt = nil

    if not tilemap then
        return
    end

    local dtx = (self.doghouseTile and self.doghouseTile.tx) or 1
    local dty = (self.doghouseTile and self.doghouseTile.ty) or 1
    local cx, cy = tilemap:tileToWorldCenter(dtx, dty)
    self.doghouse = {
        x = cx,
        y = cy,
        halfW = Objective.DOGHOUSE_HALF_W,
        halfH = Objective.DOGHOUSE_HALF_H,
    }

    if not self.enabled then
        return
    end

    if self.startWithPlayer then
        if self.player and self.player.alive then
            self.spawnPos = self:findSafeSpawn(self.player.x, self.player.y)
            self:attachHolder(self.player)
        end
        return
    end

    local carrier = nil
    if enemies and #enemies > 0 then
        local idx = clamp(math.floor(self.carrierIndex or 1), 1, #enemies)
        carrier = enemies[idx]
        if not carrier or not carrier.alive then
            for _, e in ipairs(enemies) do
                if e.alive then
                    carrier = e
                    break
                end
            end
        end
    end
    if not carrier then
        -- No enemies: no bone objective, keep legacy clear-all win condition.
        return
    end

    self.spawnPos = self:findSafeSpawn(carrier.x, carrier.y)
    self:attachHolder(carrier)
end

function Objective:findSafeSpawn(x, y)
    local tm = self.tilemap
    local hw = 7
    if not tm or not Collision.overlapsSolid(tm, x, y, hw, hw) then
        return { x = x, y = y }
    end
    local yy = y
    for _ = 1, 20 do
        yy = yy - Tilemap.TILE_SIZE * 0.5
        if not Collision.overlapsSolid(tm, x, yy, hw, hw) then
            return { x = x, y = yy }
        end
    end
    if self.doghouse then
        return { x = self.doghouse.x, y = self.doghouse.y - Tilemap.TILE_SIZE }
    end
    return { x = x, y = y }
end

function Objective:isWon()
    return self.state == "delivered"
end

function Objective:getDoghouseCenter()
    if not self.doghouse then
        return nil
    end
    return self.doghouse.x, self.doghouse.y
end

function Objective:getStatus()
    if self.state == "disabled" then
        return "OFF"
    elseif self.state == "delivered" then
        return "DELIVERED"
    elseif self.state == "loose" then
        return "LOOSE"
    elseif self.holder and self.holder.team == "player" then
        return "YOU"
    end
    return "CARRIER"
end

function Objective:isInsideDoghouse(actor)
    local dh = self.doghouse
    if not dh or not actor then
        return false
    end
    return math.abs(actor.x - dh.x) <= dh.halfW and math.abs(actor.y - dh.y) <= dh.halfH
end

function Objective:detachHolder(actor)
    if not actor then
        return
    end
    actor.hasBone = false
    actor.speedMul = nil
    if actor.onDamaged == self._onDamaged then
        actor.onDamaged = nil
    end
    if actor.ai and actor.ai.setCarrier then
        actor.ai:setCarrier(false)
    end
    if self.holder == actor then
        self.holder = nil
    end
    if self.carrier == actor then
        self.carrier = nil
    end
end

function Objective:attachHolder(actor)
    if self.state == "delivered" or not actor or not actor.alive then
        return
    end
    if self.holder and self.holder ~= actor then
        self:detachHolder(self.holder)
    end
    self.holder = actor
    self.carrier = actor.ai and actor or nil
    actor.hasBone = true
    actor.onDamaged = self._onDamaged
    if actor.team == "player" then
        actor.speedMul = Objective.CARRY_SPEED_MUL
    else
        actor.speedMul = nil
    end
    if actor.ai and actor.ai.setCarrier then
        actor.ai:setCarrier(true)
    end
    self.state = "carried"
    self.gripTimer = (self.chase and actor == self.player) and self.chase.GRIP_TIME or 0
    self.bone = nil
    self.pickupTimer = 0
    self.enemyPickupTimer = 0
    self.recoverTimer = 0
    self.waterTimer = 0
    self.foresightPath = nil
    self.lastHolderX = actor.x
    self.lastHolderY = actor.y
end

function Objective:setLoose(x, y, vx, vy)
    self.bone = {
        x = x,
        y = y,
        vx = vx or 0,
        vy = vy or 0,
        halfW = 7,
        halfH = 7,
        onGround = false,
        onCeiling = false,
        onWallLeft = false,
        onWallRight = false,
        dropThroughTimer = 0,
        standingPlatform = nil,
        standingOnOneWay = false,
    }
    self.state = "loose"
    self.pickupTimer = Objective.PICKUP_DELAY
    self.enemyPickupTimer = Objective.ENEMY_REGRAB_DELAY
    self.recoverTimer = 0
    self.waterTimer = 0
    self.foresightPath = nil
    self.flight = nil
end

function Objective:dropFrom(actor, nx, ny)
    if self.state == "delivered" or not actor or self.holder ~= actor then
        return
    end
    local baseVx = (actor.vx or 0) * 0.35
    local baseVy = math.min((actor.vy or 0) * 0.3, 0) - 150
    if nx or ny then
        baseVx = baseVx + (nx or 0) * 170
        baseVy = baseVy + (ny or 0) * 80
    end
    local dropX, dropY = actor.x, actor.y
    self:detachHolder(actor)
    if self.chase then
        self:fumble(dropX, dropY)
        return
    end
    self:setLoose(dropX, dropY, clamp(baseVx, -300, 300), clamp(baseVy, -420, 120))
end

-- Chase levels: the bone sails to safe ground ahead instead of dropping here.
-- The arc ignores terrain and ends exactly on the landing spot.
function Objective:fumble(x, y)
    local spot = self.chase:landingSpot(x)
    local t = self.chase.FUMBLE_TIME
    self:setLoose(x, y, (spot.x - x) / t, (spot.y - y) / t - 0.5 * Objective.GRAVITY * t)
    self.flight = { left = t, x = spot.x, y = spot.y }
    self.pickupTimer = t
end

function Objective:respawnLoose()
    if self.chase and self.bone then
        self:fumble(self.bone.x, self.bone.y)
        return
    end
    local pos = self.spawnPos
    if not pos then
        local dh = self.doghouse
        pos = dh and { x = dh.x, y = dh.y } or { x = 0, y = 0 }
    end
    local safe = self:findSafeSpawn(pos.x, pos.y)
    self:setLoose(safe.x, safe.y, 0, 0)
    self.pickupTimer = 0.3
    self.enemyPickupTimer = 0.9
end

function Objective:deliver()
    if self.holder then
        self:detachHolder(self.holder)
    end
    self.state = "delivered"
    self.bone = nil
    self.foresightPath = nil
    self.deliveredAt = now()
end

function Objective:update(dt, actors, tilemap, platforms, hazards)
    if self.state == "disabled" or self.state == "delivered" then
        return
    end
    if tilemap then
        self.tilemap = tilemap
    end
    if platforms then
        self.platforms = platforms
    end
    actors = actors or self.enemies

    self.pickupTimer = math.max(0, self.pickupTimer - dt)
    self.gripTimer = math.max(0, (self.gripTimer or 0) - dt)
    self.enemyPickupTimer = math.max(0, self.enemyPickupTimer - dt)

    if self.state == "carried" then
        local holder = self.holder
        if not holder or not holder.alive or not holder.hasBone then
            if holder and self.holder == holder then
                local lx = holder.x or self.lastHolderX or 0
                local ly = holder.y or self.lastHolderY or 0
                self:detachHolder(holder)
                self:setLoose(lx, ly, 0, -140)
            else
                self:setLoose(self.lastHolderX or 0, self.lastHolderY or 0, 0, -140)
            end
            return
        end
        self.lastHolderX, self.lastHolderY = holder.x, holder.y

        if holder == self.carrier and holder.ai then
            local path = holder.ai.path
            if path and #path > 0 then
                local cached = {}
                local start = math.max(1, holder.ai.pathIndex or 1)
                for i = start, #path do
                    cached[#cached + 1] = path[i]
                end
                if #cached > 0 then
                    self.foresightPath = cached
                end
            end
        else
            self.foresightPath = nil
        end

        if holder.team == "player" and holder.alive and self:isInsideDoghouse(holder) then
            self:deliver()
        end
        return
    end

    if self.state ~= "loose" or not self.bone then
        return
    end

    local b = self.bone
    local tm = self.tilemap
    if self.flight then
        local f = self.flight
        f.left = f.left - dt
        b.vy = b.vy + Objective.GRAVITY * dt
        b.x = b.x + b.vx * dt
        b.y = b.y + b.vy * dt
        if f.left > 0 then
            return
        end
        b.x, b.y, b.vx, b.vy = f.x, f.y, 0, 0
        self.flight = nil
    end
    local inWater = hazards and hazards.isPointInWater and hazards:isPointInWater(b.x, b.y) or false

    b.vy = b.vy + Objective.GRAVITY * dt
    if inWater then
        local drag = math.exp(-2.5 * dt)
        b.vx = b.vx * drag
        b.vy = b.vy * drag
        if b.vy > 140 then
            b.vy = 140
        end
        self.waterTimer = self.waterTimer + dt
    else
        self.waterTimer = 0
        if b.vy > 780 then
            b.vy = 780
        end
    end

    if tm then
        Collision.resolveTilemap(b, tm, dt, self.platforms)
    end

    if b.onGround then
        local damp = math.exp(-7.0 * dt)
        b.vx = b.vx * damp
        if math.abs(b.vx) < 4 then
            b.vx = 0
        end
    end

    -- A bone buried under a netted (immovable) body could never be reached
    -- or grabbed. Squeeze it out to whichever side is clear of other captured
    -- bodies and solid tiles.
    if b.onGround and actors then
        for _, a in ipairs(actors) do
            if a.alive and a.captured
               and Collision.aabbOverlap(b.x, b.y, b.halfW, b.halfH, a.x, a.y, a.halfW, a.halfH) then
                local function clear(x)
                    if tm and Collision.overlapsSolid(tm, x, b.y, b.halfW, b.halfH) then
                        return false
                    end
                    for _, o in ipairs(actors) do
                        if o.alive and o.captured
                           and Collision.aabbOverlap(x, b.y, b.halfW + 4, b.halfH, o.x, o.y, o.halfW, o.halfH) then
                            return false
                        end
                    end
                    return true
                end
                local first = (b.x <= a.x) and -1 or 1
                for step = 1, 8 do
                    local placed = false
                    for _, side in ipairs({ first, -first }) do
                        local x = a.x + side * (a.halfW + b.halfW + 4 + (step - 1) * 24)
                        if clear(x) then
                            b.x = x
                            b.vx = side * 60
                            placed = true
                            break
                        end
                    end
                    if placed then
                        break
                    end
                end
                break
            end
        end
    end

    local worldW = tm and tm.width or 0
    local worldH = tm and tm.height or 0
    if b.x - b.halfW < 0 then
        b.x = b.halfW
        b.vx = math.abs(b.vx) * 0.3
    end
    if worldW > 0 and b.x + b.halfW > worldW then
        b.x = worldW - b.halfW
        b.vx = -math.abs(b.vx) * 0.3
    end

    if self.pickupTimer <= 0 and actors then
        local picked = nil
        local p = self.player
        if p and p.alive and not p.hasBone
           and Collision.aabbOverlap(b.x, b.y, b.halfW + 6, b.halfH + 6, p.x, p.y, p.halfW, p.halfH) then
            picked = p
        elseif self.enemyPickupTimer <= 0 then
            local best, bestD = nil, math.huge
            for _, actor in ipairs(actors) do
                -- Netted enemies cannot grab a bone (capturing a carrier drops it).
                if actor ~= p and actor.alive and actor.ai and actor.team == "enemy" and not actor.hasBone
                   and not actor.captured and not actor.burrowed and not actor.ignoresBone then
                    if Collision.aabbOverlap(b.x, b.y, b.halfW + 8, b.halfH + 8, actor.x, actor.y, actor.halfW, actor.halfH) then
                        local dx = actor.x - b.x
                        local dy = actor.y - b.y
                        local d = dx * dx + dy * dy
                        if d < bestD then
                            bestD = d
                            best = actor
                        end
                    end
                end
            end
            picked = best
        end
        if picked then
            self:attachHolder(picked)
            return
        end
    end

    local outOfBounds = (worldH > 0 and b.y > worldH + 120)
        or b.x < -64
        or (worldW > 0 and b.x > worldW + 64)
    if outOfBounds or self.waterTimer >= Objective.WATER_RESPAWN_TIME then
        self:respawnLoose()
        return
    end

    local unreachable = false
    if self.navgraph and tm and b.onGround and not self.chase then
        local node = self.navgraph:findNearestNode(b.x, b.y, "walk_jump", true)
        if not node then
            unreachable = true
        else
            local dx = node.x - b.x
            local dy = node.y - b.y
            if dx * dx + dy * dy > Objective.REACHABLE_NODE_DIST * Objective.REACHABLE_NODE_DIST then
                unreachable = true
            end
        end
    end
    if unreachable then
        self.recoverTimer = self.recoverTimer + dt
        if self.recoverTimer >= Objective.UNREACHABLE_RESPAWN_TIME then
            self:respawnLoose()
        end
    else
        self.recoverTimer = 0
    end
end

local function drawBoneShape(x, y, scale, alpha)
    scale = scale or 1
    alpha = alpha or 1
    local halfLen = 6 * scale
    local knob = 2.8 * scale
    local off = 2.5 * scale
    love.graphics.setColor(1.0, 0.95, 0.78, alpha)
    love.graphics.rectangle("fill", x - halfLen, y - off, halfLen * 2, off * 2, off, off)
    love.graphics.circle("fill", x - halfLen, y - off, knob)
    love.graphics.circle("fill", x - halfLen, y + off, knob)
    love.graphics.circle("fill", x + halfLen, y - off, knob)
    love.graphics.circle("fill", x + halfLen, y + off, knob)
    love.graphics.setColor(0.12, 0.10, 0.08, alpha * 0.8)
    love.graphics.circle("line", x - halfLen, y - off, knob)
    love.graphics.circle("line", x - halfLen, y + off, knob)
    love.graphics.circle("line", x + halfLen, y - off, knob)
    love.graphics.circle("line", x + halfLen, y + off, knob)
end

function Objective:drawDoghouse()
    local dh = self.doghouse
    if not dh or self.state == "disabled" then
        return
    end
    local delivered = self.state == "delivered"
    local x0 = dh.x - dh.halfW
    local y0 = dh.y - dh.halfH
    local w, h = dh.halfW * 2, dh.halfH * 2

    love.graphics.setColor(0.35, 0.95, 0.55, delivered and 0.12 or 0.07)
    love.graphics.rectangle("fill", x0, y0, w, h, 8, 8)
    love.graphics.setColor(0.35, 0.95, 0.55, delivered and 0.9 or 0.45)
    love.graphics.setLineWidth(2)
    love.graphics.rectangle("line", x0, y0, w, h, 8, 8)
    love.graphics.setLineWidth(1)

    local hx = dh.x
    local hy = dh.y + dh.halfH - 22
    love.graphics.setColor(0.35, 0.95, 0.55, delivered and 0.95 or 0.7)
    love.graphics.rectangle("line", hx - 14, hy - 12, 28, 20, 2, 2)
    love.graphics.polygon("line", hx - 18, hy - 12, hx, hy - 26, hx + 18, hy - 12)
    love.graphics.circle("fill", hx, hy + 2, 5)
end

function Objective:drawForesight()
    if self.state ~= "carried" then
        return
    end
    local holder = self.holder
    local path = self.foresightPath
    if not holder or holder ~= self.carrier or not path or #path == 0 then
        return
    end
    local t = now()
    local alpha = 0.45 + 0.22 * math.sin(t * 6.0)
    local r, g, b = 1.0, 0.62, 0.9

    love.graphics.setLineWidth(2)
    local prevX, prevY = holder.x, holder.y
    for i = 1, #path do
        local n = path[i].node
        love.graphics.setColor(r, g, b, alpha)
        love.graphics.line(prevX, prevY, n.x, n.y)
        love.graphics.circle("fill", n.x, n.y, 3)
        prevX, prevY = n.x, n.y
    end
    local last = path[#path].node
    love.graphics.setColor(r, g, b, 0.9)
    love.graphics.circle("line", last.x, last.y, 10 + math.sin(t * 6.0) * 1.5)
    love.graphics.setLineWidth(1)
end

function Objective:drawBoneAndCarrier()
    if self.state == "disabled" or self.state == "delivered" then
        return
    end
    local t = now()

    if self.state == "carried" and self.holder then
        local h = self.holder
        if h.burrowed then
            return
        end
        local bob = math.sin(t * 4.0) * 1.5
        drawBoneShape(h.x, h.y - h.halfH - 13 + bob, 0.9, 1.0)
        if h == self.carrier then
            local ringR = math.max(h.halfW, h.halfH) + 7 + math.sin(t * 5.0) * 1.5
            love.graphics.setColor(1.0, 0.62, 0.9, 0.85)
            love.graphics.setLineWidth(2)
            love.graphics.circle("line", h.x, h.y, ringR)
            love.graphics.setLineWidth(1)
        elseif h.team == "player" then
            local ringR = math.max(h.halfW, h.halfH) + 7
            love.graphics.setColor(0.35, 0.95, 1.0, 0.75)
            love.graphics.setLineWidth(2)
            love.graphics.circle("line", h.x, h.y, ringR)
            love.graphics.setLineWidth(1)
        end
    elseif self.state == "loose" and self.bone then
        local b = self.bone
        local pulse = 0.5 + 0.3 * math.sin(t * 6.0)
        love.graphics.setColor(1.0, 0.90, 0.45, pulse * 0.6)
        love.graphics.circle("fill", b.x, b.y, 13)
        drawBoneShape(b.x, b.y, 1.0, 1.0)
        love.graphics.setColor(1.0, 0.90, 0.45, 0.85)
        love.graphics.circle("line", b.x, b.y, 11 + math.sin(t * 6.0) * 1.5)
    end
end

return Objective
