-- Chase demon: a full-height front that sweeps right through anything, eats the
-- level behind it, destroys any creature it touches and ends the run when it
-- reaches the player or a loose bone.
-- It is not an `enemies` actor: nothing blocks, hurts, nets or scares it.
-- Level data: chase = { startX, delay, gap, minSpeed, maxSpeed,
--                       sections = { { tx = first column, speed = px/s }, ... } }
local Tilemap = require("src.tilemap")

local Chase = {}
Chase.__index = Chase

Chase.GAP_GAIN = 0.35       -- px/s of extra speed per px the player is ahead of `gap`
Chase.FUMBLE_MIN_TILES = 3  -- a fumbled bone lands at least this far ahead
Chase.FUMBLE_TIME = 0.75    -- seconds the fumbled bone is in the air
Chase.GRIP_TIME = 1.0       -- after picking the bone up, hits cannot shake it loose this long

local function clamp(v, lo, hi)
    return math.max(lo, math.min(hi, v))
end

function Chase.normalizeConfig(cfg)
    if type(cfg) ~= "table" then
        return nil
    end
    local out = {
        startX = clamp(tonumber(cfg.startX) or -200, -2000, 8000),
        delay = clamp(tonumber(cfg.delay) or 1.5, 0, 30),
        gap = clamp(tonumber(cfg.gap) or 420, 50, 2000),
        minSpeed = clamp(tonumber(cfg.minSpeed) or 170, 0, 1000),
        maxSpeed = clamp(tonumber(cfg.maxSpeed) or 300, 0, 1000),
        sections = {},
    }
    for _, s in ipairs(type(cfg.sections) == "table" and cfg.sections or {}) do
        out.sections[#out.sections + 1] = {
            tx = tonumber(s.tx) or 1,
            speed = clamp(tonumber(s.speed) or 205, 0, 1000),
        }
    end
    if #out.sections == 0 then
        out.sections[1] = { tx = 1, speed = 205 }
    end
    return out
end

-- Returns nil for ordinary levels.
function Chase.new(cfg, player, objective, hazards, tilemap, enemies)
    cfg = Chase.normalizeConfig(cfg)
    if not cfg then
        return nil
    end
    local self = setmetatable({}, Chase)
    self.cfg = cfg
    self.player = player
    self.objective = objective
    self.hazards = hazards
    self.tilemap = tilemap
    self.enemies = enemies or {}
    self.devoured = 0
    self.x = cfg.startX
    self.speed = 0
    self.delay = cfg.delay
    self.eaten = 0       -- columns already removed
    self.debris = {}
    self.caught = nil    -- "player" or "bone" once the run is lost
    if objective then
        objective.chase = self
    end
    return self
end

function Chase:gap()
    return self.player.x - self.player.halfW - self.x
end

function Chase:sectionSpeed(x)
    local tx = x / Tilemap.TILE_SIZE + 1
    local speed = self.cfg.sections[1].speed
    for _, s in ipairs(self.cfg.sections) do
        if tx >= s.tx then
            speed = s.speed
        end
    end
    return speed
end

-- Fixed ground at column tx: { x, y } for a small body resting there, or nil.
-- Lava, anything a shifter sweeps through and ground under a one-way catwalk
-- (out of reach for a player up there) do not count.
function Chase:restingSpot(tx)
    local tm = self.tilemap
    local ts = tm.tileSize
    for ty = 1, tm.rows do
        if tm:isOneWayTile(tx, ty) then
            return nil
        end
    end
    for ty = tm.rows, 3, -1 do
        if tm:isFullSolidTile(tx, ty) and tm:getTileId(tx, ty - 1) == 0 and tm:getTileId(tx, ty - 2) == 0 then
            local x, y = (tx - 0.5) * ts, (ty - 1) * ts - 7
            if not self.hazards:isHotOrMoving(x, y - 20, ts * 0.5, 26) then
                return { x = x, y = y, ty = ty }
            end
        end
    end
    return nil
end

-- Where a bone fumbled at x comes down: safe ground ahead with room to run up.
-- Never behind the player, even when it is shaken out of a thief back there.
function Chase:landingSpot(x)
    x = math.max(x, self.player.x)
    local first = math.floor(x / Tilemap.TILE_SIZE) + 1 + Chase.FUMBLE_MIN_TILES
    for tx = first, self.tilemap.cols - 1 do
        local spot = self:restingSpot(tx)
        local before = spot and self:restingSpot(tx - 1)
        if before and before.ty == spot.ty then
            return spot
        end
    end
    -- Nothing ahead: the kennel is always reachable.
    local dh = self.objective.doghouse
    return { x = dh.x, y = dh.y }
end

-- Nothing survives the demon, sturdy or netted. A thief it eats spits the bone
-- out ahead of the player.
function Chase:devour()
    for _, e in ipairs(self.enemies) do
        if e.alive and e.x - e.halfW <= self.x then
            if self.objective.holder == e then
                self.objective:dropFrom(e)
            end
            e.hp = 0
            e.alive = false
            self.devoured = self.devoured + 1
            local c = e.archetype.enemyColor
            for i = 1, 8 do
                self.debris[#self.debris + 1] = {
                    x = e.x, y = e.y, vx = 60 + i * 45, vy = -120 - (i * 97) % 260, t = 0, size = 7, color = c,
                }
            end
        end
    end
end

function Chase:lose(what)
    self.caught = what
    self.player.hp = 0
    self.player.alive = false
end

function Chase:collapse()
    local ts = self.tilemap.tileSize
    local upTo = math.min(self.tilemap.cols, math.floor(self.x / ts))
    for tx = self.eaten + 1, upTo do
        for ty = 1, self.tilemap.rows do
            if self.tilemap:getTileId(tx, ty) ~= 0 then
                self.tilemap:setTileId(tx, ty, 0)
                if ty % 2 == 0 then
                    self.debris[#self.debris + 1] = { x = (tx - 1) * ts, y = (ty - 1) * ts, vy = -60 - ty * 6, t = 0 }
                end
            end
        end
        self.eaten = tx
    end
end

function Chase:update(dt)
    for i = #self.debris, 1, -1 do
        local d = self.debris[i]
        d.t = d.t + dt
        d.vy = d.vy + 1150 * dt
        d.x = d.x + (d.vx or 0) * dt
        d.y = d.y + d.vy * dt
        if d.t > 0.8 then
            table.remove(self.debris, i)
        end
    end

    local obj = self.objective
    self.hazards.looseBody = obj.state == "loose" and not obj.flight and obj.bone or nil
    if self.caught or obj:isWon() or not self.player.alive then
        self.speed = 0
        return
    end
    if self.delay > 0 then
        self.delay = self.delay - dt
        return
    end
    self.speed = clamp(self:sectionSpeed(self.player.x) + (self:gap() - self.cfg.gap) * Chase.GAP_GAIN,
        self.cfg.minSpeed, self.cfg.maxSpeed)
    self.x = self.x + self.speed * dt
    self:devour()
    self:collapse()

    if self:gap() <= 0 then
        self:lose("player")
    elseif obj.state == "loose" and obj.bone and not obj.flight and obj.bone.x - obj.bone.halfW <= self.x then
        self:lose("bone")
    end
end

function Chase:describe()
    return string.format("demon x=%.0f gap=%.0f v=%.0f ate=%d%s", self.x, self:gap(), self.speed, self.devoured,
        self.caught and (" CAUGHT:" .. self.caught) or "")
end

function Chase:draw()
    local h = self.tilemap.height
    love.graphics.setColor(0.30, 0.26, 0.30, 0.9)
    for _, d in ipairs(self.debris) do
        if not d.color then
            love.graphics.rectangle("fill", d.x, d.y, 18, 18)
        end
    end
    -- Body, a jagged leading edge and two eyes level with the player.
    love.graphics.setColor(0.16, 0.02, 0.05, 0.96)
    love.graphics.rectangle("fill", self.x - 1400, -200, 1376, h + 400)
    local t = love.timer.getTime()
    for y = -200, h + 200, 40 do
        local bite = 10 * math.sin(t * 9 + y)
        love.graphics.polygon("fill", self.x - 25, y, self.x - 12 + bite, y + 20, self.x - 25, y + 40)
    end
    love.graphics.setColor(0.95, 0.20, 0.16, 1)
    love.graphics.line(self.x, -200, self.x, h + 200)
    for _, d in ipairs(self.debris) do
        if d.color then
            love.graphics.setColor(d.color[1], d.color[2], d.color[3], 1)
            love.graphics.rectangle("fill", d.x, d.y, d.size, d.size)
        end
    end
    love.graphics.setColor(0.95, 0.20, 0.16, 1)
    local eyeY = self.player.y - 40
    love.graphics.rectangle("fill", self.x - 64, eyeY, 22, 10)
    love.graphics.rectangle("fill", self.x - 104, eyeY, 22, 10)
end

return Chase
