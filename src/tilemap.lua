local Tilemap = {}
Tilemap.__index = Tilemap

Tilemap.TILE_SIZE = 32
Tilemap.COLS = 40
Tilemap.ROWS = 22

-- Levels can be larger than the viewport. These are generous safety bounds
-- (also used by the editor when growing a map) rather than a rendering limit.
Tilemap.MIN_COLS = 3
Tilemap.MIN_ROWS = 3
Tilemap.MAX_COLS = 240
Tilemap.MAX_ROWS = 120

-- Tile type definitions:
-- Each solid/partial tile specifies its AABB relative to the 32x32 tile top-left (ox, oy, w, h)
Tilemap.TILES = {
    [0] = { id = 0, name = "empty",     solid = false },
    [1] = { id = 1, name = "full",      solid = true,  oneWay = false, ox = 0,  oy = 0,  w = 32, h = 32, color = { 0.20, 0.23, 0.29 }, border = { 0.30, 0.35, 0.44 } },
    [2] = { id = 2, name = "step_half", solid = true,  oneWay = false, ox = 0,  oy = 16, w = 32, h = 16, color = { 0.26, 0.32, 0.40 }, border = { 0.46, 0.56, 0.68 } },
    [3] = { id = 3, name = "ledge",     solid = true,  oneWay = false, ox = 0,  oy = 0,  w = 32, h = 12, color = { 0.24, 0.30, 0.38 }, border = { 0.44, 0.54, 0.66 } },
    [4] = { id = 4, name = "step_qtr",  solid = true,  oneWay = false, ox = 0,  oy = 24, w = 32, h = 8,  color = { 0.28, 0.35, 0.44 }, border = { 0.48, 0.60, 0.74 } },
    [5] = { id = 5, name = "step_3qtr", solid = true,  oneWay = false, ox = 0,  oy = 8,  w = 32, h = 24, color = { 0.23, 0.28, 0.36 }, border = { 0.42, 0.50, 0.62 } },
    [6] = { id = 6, name = "pillar",    solid = true,  oneWay = false, ox = 10, oy = 0,  w = 12, h = 32, color = { 0.25, 0.29, 0.37 }, border = { 0.46, 0.54, 0.66 } },
    [7] = { id = 7, name = "oneway",    solid = true,  oneWay = true,  ox = 0,  oy = 0,  w = 32, h = 8,  color = { 0.16, 0.44, 0.52 }, border = { 0.38, 0.85, 0.96 } },
}

local CHAR_TO_TILE = {
    ["."] = 0,
    ["#"] = 1,
    ["_"] = 2,
    ["-"] = 3,
    ["^"] = 4,
    ["~"] = 5,
    ["|"] = 6,
    ["="] = 7,
}

local TILE_TO_CHAR = {}
for ch, tid in pairs(CHAR_TO_TILE) do
    TILE_TO_CHAR[tid] = ch
end

Tilemap.CHAR_TO_TILE = CHAR_TO_TILE
Tilemap.TILE_TO_CHAR = TILE_TO_CHAR
Tilemap.TILE_ORDER = { 0, 1, 2, 3, 4, 5, 6, 7 }

local LEVEL_LAYOUT = {
    "########################################", --  1
    "#......................................#", --  2
    "#......................................#", --  3
    "#................======................#", --  4  high one-way sky deck
    "#........-----............-----........#", --  5  thin 32x12 perches
    "#......................................#", --  6
    "#..............##########..............#", --  7
    "#......................................#", --  8
    "#..####..........................####..#", --  9
    "#.....#...#..................#...#.....#", -- 10
    "#.....#...#..####......####..#...#.....#", -- 11
    "#===..#...#..................#...#..===#", -- 12  outer one-way balconies
    "#.....#...#.......----.......#...#.....#", -- 13  thin 32x12 center bridge
    "#.##..#...#..................#...#..##.#", -- 14
    "#.....#...#..................#...#.....#", -- 15
    "#.....#...#..####......####..#...#.....#", -- 16
    "#............|............|............#", -- 17  narrow 12x32 pillars
    "#..----......|...======...|......----..#", -- 18  center one-way platform + ledges
    "#............|............|............#", -- 19  narrow 12x32 pillars
    "#.......##....................##.......#", -- 20
    "#.^_~#..........^_~##~_^..........#~_^.#", -- 21  walkable 8px/16px/24px/32px steps
    "########################################", -- 22
}

Tilemap.DEFAULT_LAYOUT = LEVEL_LAYOUT

function Tilemap.defaultLayout()
    local out = {}
    for i, line in ipairs(LEVEL_LAYOUT) do
        out[i] = line
    end
    return out
end

function Tilemap.validateLayout(layout)
    if type(layout) ~= "table" then
        return false
    end
    local rows = #layout
    if rows < Tilemap.MIN_ROWS or rows > Tilemap.MAX_ROWS then
        return false
    end
    local cols = nil
    for r = 1, rows do
        local line = layout[r]
        if type(line) ~= "string" then
            return false
        end
        if cols == nil then
            cols = #line
            if cols < Tilemap.MIN_COLS or cols > Tilemap.MAX_COLS then
                return false
            end
        elseif #line ~= cols then
            return false
        end
        for c = 1, cols do
            if CHAR_TO_TILE[line:sub(c, c)] == nil then
                return false
            end
        end
    end
    return true
end

-- Returns cols, rows for a valid layout (or the default layout's dimensions).
function Tilemap.dimensions(layout)
    if Tilemap.validateLayout(layout) then
        return #layout[1], #layout
    end
    return #LEVEL_LAYOUT[1], #LEVEL_LAYOUT
end

function Tilemap.new(opts)
    opts = opts or {}
    local layout = opts.layout
    if not Tilemap.validateLayout(layout) then
        layout = LEVEL_LAYOUT
    end

    local self = setmetatable({}, Tilemap)
    self.tileSize = Tilemap.TILE_SIZE
    self.cols, self.rows = Tilemap.dimensions(layout)
    self.width = self.cols * self.tileSize
    self.height = self.rows * self.tileSize
    self.grid = {}

    for r = 1, self.rows do
        self.grid[r] = {}
        local line = layout[r]
        for c = 1, self.cols do
            local ch = line:sub(c, c)
            local tid = CHAR_TO_TILE[ch]
            assert(tid ~= nil, ("Unknown tile char '%s' at (%d, %d)"):format(ch, c, r))
            self.grid[r][c] = tid
        end
    end

    return self
end

function Tilemap:getTileId(tx, ty)
    if tx < 1 or tx > self.cols or ty < 1 or ty > self.rows then
        return 1
    end
    return self.grid[ty][tx]
end

function Tilemap:setTileId(tx, ty, tid)
    if tx < 1 or tx > self.cols or ty < 1 or ty > self.rows then
        return false
    end
    if not Tilemap.TILES[tid] then
        return false
    end
    self.grid[ty][tx] = tid
    return true
end

function Tilemap:getLayout()
    local out = {}
    for r = 1, self.rows do
        local chars = {}
        for c = 1, self.cols do
            chars[c] = Tilemap.TILE_TO_CHAR[self.grid[r][c]] or "."
        end
        out[r] = table.concat(chars)
    end
    return out
end

function Tilemap:getTileDef(tx, ty)
    return Tilemap.TILES[self:getTileId(tx, ty)]
end

function Tilemap:isSolidTile(tx, ty)
    local def = self:getTileDef(tx, ty)
    return def and def.solid and not def.oneWay
end

function Tilemap:isOneWayTile(tx, ty)
    local def = self:getTileDef(tx, ty)
    return def and def.oneWay == true
end

function Tilemap:isFullSolidTile(tx, ty)
    return self:getTileId(tx, ty) == 1
end

-- Returns world-space AABB (x1, y1, x2, y2, def) for any solid or one-way tile, or nil if empty
function Tilemap:getTileAABB(tx, ty)
    local def = self:getTileDef(tx, ty)
    if not def or not def.solid then
        return nil
    end
    local ts = self.tileSize
    local baseX = (tx - 1) * ts
    local baseY = (ty - 1) * ts
    local x1 = baseX + def.ox
    local y1 = baseY + def.oy
    return x1, y1, x1 + def.w, y1 + def.h, def
end

-- Returns world-space AABB only for blocking (non-one-way) tiles
function Tilemap:getSolidTileAABB(tx, ty)
    local x1, y1, x2, y2, def = self:getTileAABB(tx, ty)
    if not x1 or def.oneWay then
        return nil
    end
    return x1, y1, x2, y2, def
end

function Tilemap:worldToTile(x, y)
    local tx = math.floor(x / self.tileSize) + 1
    local ty = math.floor(y / self.tileSize) + 1
    return tx, ty
end

function Tilemap:tileToWorldCenter(tx, ty)
    return (tx - 0.5) * self.tileSize, (ty - 0.5) * self.tileSize
end

function Tilemap:tileToWorldTopLeft(tx, ty)
    return (tx - 1) * self.tileSize, (ty - 1) * self.tileSize
end

-- Returns standing surface Y for an actor placed in tile (tx, ty),
-- accounting for partial floor tiles inside (tx, ty) or below at (tx, ty + 1)
function Tilemap:getGroundSurfaceY(tx, ty)
    local _, y1 = self:getTileAABB(tx, ty)
    if y1 then
        return y1
    end
    local _, belowY1 = self:getTileAABB(tx, ty + 1)
    if belowY1 then
        return belowY1
    end
    return ty * self.tileSize
end

function Tilemap:draw()
    local ts = self.tileSize
    for r = 1, self.rows do
        for c = 1, self.cols do
            local tid = self.grid[r][c]
            if tid ~= 0 then
                local def = Tilemap.TILES[tid]
                local cellX = (c - 1) * ts
                local cellY = (r - 1) * ts
                local ax = cellX + def.ox
                local ay = cellY + def.oy

                -- Show faint full-tile cell guide on partial tiles to highlight smaller collision box
                if def.w < ts or def.h < ts then
                    love.graphics.setColor(0.45, 0.55, 0.70, 0.14)
                    love.graphics.rectangle("line", cellX + 0.5, cellY + 0.5, ts - 1, ts - 1)
                end

                love.graphics.setColor(def.color[1], def.color[2], def.color[3], 1.0)
                love.graphics.rectangle("fill", ax, ay, def.w, def.h)

                love.graphics.setColor(def.border[1], def.border[2], def.border[3], 1.0)
                love.graphics.rectangle("line", ax + 0.5, ay + 0.5, def.w - 1, def.h - 1)

                if def.oneWay then
                    -- Visual cue: bright top surface bar + underside notches for one-way pass-through
                    love.graphics.setColor(0.55, 0.96, 1.0, 0.95)
                    love.graphics.rectangle("fill", ax, ay, def.w, 2)
                    love.graphics.setColor(0.32, 0.72, 0.85, 0.75)
                    love.graphics.rectangle("fill", ax + 6, ay + def.h, 4, 3)
                    love.graphics.rectangle("fill", ax + def.w - 10, ay + def.h, 4, 3)
                end
            end
        end
    end
end

return Tilemap
