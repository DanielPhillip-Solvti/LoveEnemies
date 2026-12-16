local Archetypes = require("src.archetypes")
local Collision = require("src.collision")
local Levels = require("src.levels")
local Tilemap = require("src.tilemap")
local Platforms = require("src.platforms")
local Hazards = require("src.hazards")
local Decor = require("src.decor")

local Setup = {}
Setup.__index = Setup

Setup.DEFAULT_PLAYER_SPAWN = {
    tx = 11,
    ty = 21,
    archetype = "walk_jump_ranged",
}

Setup.DEFAULT_ENEMY_SPAWNS = {
    { archetype = "walk_melee",       tx = 35, ty = 21 },
    { archetype = "walk_ranged",      tx = 16, ty = 10 },
    { archetype = "jump_melee",       tx = 36, ty = 17 },
    { archetype = "walk_jump_ranged", tx = 35, ty = 8  },
    { archetype = "fly_ranged",       tx = 12, ty = 4  },
    { archetype = "fly_melee",        tx = 29, ty = 4  },
}

-- Editable per-actor stats shown on the config screen
Setup.STATS = {
    { key = "maxHp",   label = "Max HP",     step = 5,    min = 10,  max = 999, decimals = 0 },
    { key = "moveSpeed", label = "Move Speed", step = 10, min = 20,  max = 600, decimals = 0 },
    { key = "damage",  label = "Damage",      step = 2,    min = 0,   max = 200, decimals = 0 },
    { key = "cooldown", label = "Atk Cooldown", step = 0.04, min = 0.05, max = 3.0, decimals = 2 },
}

-- HUD button hitboxes (screen coordinates)
Setup.BTN_CLEAR   = { x = 884,  y = 4, w = 70,  h = 24 }
Setup.BTN_DEFAULT = { x = 958,  y = 4, w = 92,  h = 24 }
Setup.BTN_SAVE    = { x = 1054, y = 4, w = 92,  h = 24 }
Setup.BTN_START   = { x = 1152, y = 4, w = 120, h = 24 }

Setup.STAT_PANEL = { x = 876, y = 300, w = 392, h = 208 }
local STAT_ROW_H = 28

local function statRowRect(i)
    local p = Setup.STAT_PANEL
    return { x = p.x + 10, y = p.y + 34 + (i - 1) * STAT_ROW_H, w = p.w - 20, h = STAT_ROW_H - 4 }
end

local function statButtonRects(i)
    local r = statRowRect(i)
    local minus = { x = r.x + r.w - 104, y = r.y - 1, w = 22, h = r.h + 2 }
    local plus = { x = r.x + r.w - 44, y = r.y - 1, w = 22, h = r.h + 2 }
    return minus, plus
end

local function pointInRect(px, py, r)
    if not r then return false end
    return px >= r.x and px <= r.x + r.w and py >= r.y and py <= r.y + r.h
end

Setup.TOOLS = { "actors", "tiles", "platforms", "hazards", "decor" }
Setup.BTN_ACTORS = { x = 8, y = 34, w = 98, h = 22 }
Setup.BTN_TILES = { x = 110, y = 34, w = 86, h = 22 }
Setup.BTN_PLATFORMS = { x = 200, y = 34, w = 120, h = 22 }
Setup.BTN_HAZARDS = { x = 324, y = 34, w = 104, h = 22 }
Setup.BTN_DECOR = { x = 632, y = 34, w = 106, h = 22 }
Setup.BTN_ADD_COLS = { x = 436, y = 34, w = 92, h = 22 }
Setup.BTN_ADD_ROWS = { x = 532, y = 34, w = 92, h = 22 }

Setup.VIEW_W = 1280
Setup.VIEW_H = 704
Setup.GROW_STEP = 8
Setup.PAN_SPEED = 64

Setup.TILE_PANEL = { x = 876, y = 300, w = 392, h = 240 }
Setup.PLATFORM_PANEL = { x = 876, y = 300, w = 392, h = 300 }
Setup.PLATFORM_BTN_ADD_GLIDE = { x = 886, y = 334, w = 118, h = 22 }
Setup.PLATFORM_BTN_ADD_SWING = { x = 1008, y = 334, w = 118, h = 22 }
Setup.PLATFORM_BTN_DELETE = { x = 1130, y = 334, w = 128, h = 22 }

Setup.PLATFORM_FIELDS = {
    glide = {
        { key = "w",      label = "Width",  step = 4,    min = 16, max = 320, decimals = 0 },
        { key = "period", label = "Period", step = 0.2,  min = 0.4, max = 20, decimals = 1 },
        { key = "phase",  label = "Phase",  step = 0.05, min = 0,   max = 1,  decimals = 2 },
    },
    swing = {
        { key = "w",        label = "Width",     step = 4,    min = 16,  max = 320, decimals = 0 },
        { key = "length",   label = "Length",    step = 8,    min = 32,  max = 420, decimals = 0 },
        { key = "maxAngle", label = "Max Angle", step = 0.02, min = 0.05, max = 1.4, decimals = 2 },
        { key = "omega",    label = "Omega",     step = 0.05, min = 0.2, max = 6,   decimals = 2 },
    },
}

Setup.HAZARD_PANEL = { x = 876, y = 300, w = 392, h = 320 }
Setup.HAZARD_BTN_ADD_BOUNCE = { x = 886, y = 334, w = 92, h = 22 }
Setup.HAZARD_BTN_ADD_SPIKE = { x = 982, y = 334, w = 82, h = 22 }
Setup.HAZARD_BTN_ADD_WATER = { x = 1068, y = 334, w = 82, h = 22 }
Setup.HAZARD_BTN_DELETE = { x = 1154, y = 334, w = 104, h = 22 }

Setup.HAZARD_FIELDS = {
    bounce = {
        { key = "w",        label = "Width",    step = 8,  min = 16, max = 512, decimals = 0 },
        { key = "h",        label = "Height",   step = 4,  min = 8,  max = 128, decimals = 0 },
        { key = "angle",    label = "Angle",    step = 15, min = 0,  max = 360, decimals = 0, wrap = 360 },
        { key = "strength", label = "Strength", step = 50, min = 100, max = 2400, decimals = 0 },
    },
    spike = {
        { key = "w",      label = "Width",  step = 8,  min = 16, max = 512, decimals = 0 },
        { key = "h",      label = "Height", step = 4,  min = 8,  max = 128, decimals = 0 },
        { key = "damage", label = "Damage", step = 5,  min = 0,  max = 200, decimals = 0 },
    },
    water = {
        { key = "w",        label = "Width",     step = 8,  min = 24,  max = 640, decimals = 0 },
        { key = "h",        label = "Height",    step = 8,  min = 24,  max = 400, decimals = 0 },
        { key = "buoyancy", label = "Buoyancy",  step = 50, min = 50,  max = 2400, decimals = 0 },
    },
}

Setup.DECOR_PANEL = { x = 876, y = 300, w = 392, h = 340 }
Setup.DECOR_BTN_ADD_HILL = { x = 886,  y = 334, w = 78,  h = 22 }
Setup.DECOR_BTN_ADD_TREE = { x = 968,  y = 334, w = 78,  h = 22 }
Setup.DECOR_BTN_ADD_STAR = { x = 1050, y = 334, w = 78,  h = 22 }
Setup.DECOR_BTN_DELETE   = { x = 1132, y = 334, w = 126, h = 22 }
Setup.DECOR_BTN_LAYER_BG = { x = 886,  y = 362, w = 118, h = 22 }
Setup.DECOR_BTN_LAYER_MG = { x = 1008, y = 362, w = 118, h = 22 }
Setup.DECOR_BTN_LAYER_FG = { x = 1130, y = 362, w = 128, h = 22 }

local function clamp(value, lo, hi)
    if value < lo then return lo end
    if value > hi then return hi end
    return value
end
local function roundTo(value, decimals)
    local mult = 10 ^ (decimals or 0)
    return math.floor(value * mult + 0.5) / mult
end

local function numberOr(value, fallback)
    if type(value) == "number" then return value end
    return fallback
end

local function copyTable(src)
    local out = {}
    for k, v in pairs(src) do
        out[k] = v
    end
    return out
end

local function copyStringList(list)
    local out = {}
    for i, v in ipairs(list) do
        out[i] = v
    end
    return out
end

local function normalizeLayout(layout)
    if Tilemap.validateLayout(layout) then
        return copyStringList(layout)
    end
    return Tilemap.defaultLayout()
end

local function normalizePlatformConfig(cfg, worldW, worldH)
    if type(cfg) ~= "table" then return nil end
    worldW = worldW or Tilemap.MAX_COLS * Tilemap.TILE_SIZE
    worldH = worldH or Tilemap.MAX_ROWS * Tilemap.TILE_SIZE
    if cfg.kind == "swing" then
        return {
            kind = "swing",
            pivotX = clamp(numberOr(cfg.pivotX, worldW * 0.5), 0, worldW),
            pivotY = clamp(numberOr(cfg.pivotY, 64), 0, worldH),
            length = clamp(numberOr(cfg.length, 148), 32, 420),
            maxAngle = clamp(numberOr(cfg.maxAngle, 0.5), 0.05, 1.4),
            omega = clamp(numberOr(cfg.omega, 1.85), 0.2, 6),
            phase = clamp(numberOr(cfg.phase, 0), 0, 1),
            w = clamp(numberOr(cfg.w, 64), 16, 320),
            h = clamp(numberOr(cfg.h, 12), 4, 64),
            oneWay = cfg.oneWay ~= false,
        }
    elseif cfg.kind == "glide" then
        return {
            kind = "glide",
            x1 = clamp(numberOr(cfg.x1, worldW * 0.4), 0, worldW),
            y1 = clamp(numberOr(cfg.y1, worldH * 0.4), 0, worldH),
            x2 = clamp(numberOr(cfg.x2, worldW * 0.6), 0, worldW),
            y2 = clamp(numberOr(cfg.y2, worldH * 0.4), 0, worldH),
            w = clamp(numberOr(cfg.w, 64), 16, 320),
            h = clamp(numberOr(cfg.h, 12), 4, 64),
            period = clamp(numberOr(cfg.period, 4.5), 0.4, 20),
            phase = clamp(numberOr(cfg.phase, 0), 0, 1),
            oneWay = cfg.oneWay ~= false,
        }
    end
    return nil
end

local function normalizePlatformList(list, worldW, worldH)
    local out = {}
    for _, cfg in ipairs(list or {}) do
        local norm = normalizePlatformConfig(cfg, worldW, worldH)
        if norm then
            out[#out + 1] = norm
        end
    end
    return out
end

local function tilePaletteRect(i)
    local p = Setup.TILE_PANEL
    local col = (i - 1) % 4
    local row = math.floor((i - 1) / 4)
    return { x = p.x + 10 + col * 95, y = p.y + 36 + row * 58, w = 88, h = 52 }
end

local function platformListRect(i)
    local p = Setup.PLATFORM_PANEL
    return { x = p.x + 10, y = p.y + 64 + (i - 1) * 20, w = p.w - 20, h = 18 }
end

local function platformFieldRect(i)
    local p = Setup.PLATFORM_PANEL
    return { x = p.x + 10, y = p.y + 186 + (i - 1) * 24, w = p.w - 20, h = 22 }
end

local function platformFieldButtonRects(i)
    local r = platformFieldRect(i)
    local minus = { x = r.x + r.w - 104, y = r.y, w = 22, h = r.h }
    local plus = { x = r.x + r.w - 44, y = r.y, w = 22, h = r.h }
    return minus, plus
end

local function dist2(ax, ay, bx, by)
    local dx, dy = ax - bx, ay - by
    return dx * dx + dy * dy
end

local function hazardListRect(i)
    local p = Setup.HAZARD_PANEL
    return { x = p.x + 10, y = p.y + 64 + (i - 1) * 20, w = p.w - 20, h = 18 }
end

local function hazardFieldRect(i)
    local p = Setup.HAZARD_PANEL
    return { x = p.x + 10, y = p.y + 186 + (i - 1) * 24, w = p.w - 20, h = 22 }
end

local function hazardFieldButtonRects(i)
    local r = hazardFieldRect(i)
    local minus = { x = r.x + r.w - 104, y = r.y, w = 22, h = r.h }
    local plus = { x = r.x + r.w - 44, y = r.y, w = 22, h = r.h }
    return minus, plus
end

local function hazardLabel(kind)
    if kind == "bounce" then return "Bounce" end
    if kind == "spike" then return "Spike" end
    if kind == "water" then return "Water" end
    return kind or "?"
end

local function decorListRect(i)
    local p = Setup.DECOR_PANEL
    return { x = p.x + 10, y = p.y + 96 + (i - 1) * 18, w = p.w - 20, h = 16 }
end

local function defaultStats(def)
    local mv = Archetypes.MOVEMENT[def.movement]
    local atk = Archetypes.ATTACK[def.attack]
    return {
        maxHp = def.maxHp or 100,
        moveSpeed = mv.moveSpeed,
        damage = atk.damage,
        cooldown = atk.cooldown,
    }
end

local function normalizeSpawn(sp)
    local def = sp and Archetypes.get(sp.archetype)
    if not def then
        return nil
    end
    local stats = defaultStats(def)
    if type(sp.stats) == "table" then
        for _, sd in ipairs(Setup.STATS) do
            if type(sp.stats[sd.key]) == "number" then
                stats[sd.key] = sp.stats[sd.key]
            end
        end
    end
    return {
        archetype = sp.archetype,
        tx = sp.tx or def.tx,
        ty = sp.ty or def.ty,
        stats = stats,
    }
end

local function cloneEnemyList(list)
    local out = {}
    for _, sp in ipairs(list or {}) do
        local norm = normalizeSpawn(sp)
        if norm then
            out[#out + 1] = norm
        end
    end
    return out
end

function Setup.new()
    local self = setmetatable({}, Setup)
    self.playerSpawn = normalizeSpawn({
        tx = Setup.DEFAULT_PLAYER_SPAWN.tx,
        ty = Setup.DEFAULT_PLAYER_SPAWN.ty,
        archetype = Setup.DEFAULT_PLAYER_SPAWN.archetype,
    })
    self.enemySpawns = cloneEnemyList(Setup.DEFAULT_ENEMY_SPAWNS)
    self.brushIndex = 1
    self.selected = nil -- nil, "player", or integer enemy index
    self.dragging = false
    self.statIndex = 1
    self.savePrompt = false
    self.saveName = ""
    self.saveFlash = 0
    self.saveMessage = nil

    self.tool = "actors"
    self.tileLayout = Tilemap.defaultLayout()
    self.tileIndex = 2 -- start on the full solid tile
    self.platformConfigs = Platforms.defaultConfigs()
    self.platformSelected = nil
    self.platformFieldIndex = 1
    self.platformDrag = nil
    self.hazardConfigs = Hazards.defaultConfigs()
    self.hazardSelected = nil
    self.hazardFieldIndex = 1
    self.hazardDrag = nil
    local worldW, worldH = self:getWorldSize()
    self.decorConfigs = Decor.normalizeList(Decor.defaultConfigs(), worldW, worldH)
    self.decorSelected = nil
    self.decorLayer = "midground"
    self.decorBrushKind = "tree"
    self.decorDrag = nil
    self.tilePainting = nil
    self.levelDirty = false
    self.camX = 0
    self.camY = 0
    self.panDrag = nil
    self:clampCamera()
    return self
end

function Setup:setTool(tool)
    if tool == "actors" or tool == "tiles" or tool == "platforms" or tool == "hazards" or tool == "decor" then
        self.tool = tool
        self.dragging = false
        self.platformDrag = nil
        self.hazardDrag = nil
        self.decorDrag = nil
        self.tilePainting = nil
    end
end

function Setup:markLevelDirty()
    self.levelDirty = true
end

function Setup:consumeLevelDirty()
    local dirty = self.levelDirty
    self.levelDirty = false
    return dirty
end

function Setup:getWorldSize()
    local cols, rows = Tilemap.dimensions(self.tileLayout)
    return cols * Tilemap.TILE_SIZE, rows * Tilemap.TILE_SIZE
end

function Setup:clampCamera()
    local ww, wh = self:getWorldSize()
    self.camX = clamp(self.camX, 0, math.max(0, ww - Setup.VIEW_W))
    self.camY = clamp(self.camY, 0, math.max(0, wh - Setup.VIEW_H))
end

function Setup:panCamera(dx, dy)
    self.camX = self.camX + dx
    self.camY = self.camY + dy
    self:clampCamera()
end

function Setup:centerCameraOn(wx, wy)
    self.camX = wx - Setup.VIEW_W * 0.5
    self.camY = wy - Setup.VIEW_H * 0.5
    self:clampCamera()
end

function Setup:extendCols(n)
    local cols, rows = Tilemap.dimensions(self.tileLayout)
    local add = math.min(n or Setup.GROW_STEP, Tilemap.MAX_COLS - cols)
    if add <= 0 then
        return
    end
    local newLayout = {}
    for r = 1, rows do
        local row = self.tileLayout[r]
        if r == 1 or r == rows then
            newLayout[r] = row .. string.rep("#", add)
        else
            -- Open the old right border so the extension connects to the level
            if row:sub(cols, cols) == "#" then
                row = row:sub(1, cols - 1) .. "."
            end
            newLayout[r] = row .. string.rep(".", add - 1) .. "#"
        end
    end
    self.tileLayout = newLayout
    self:markLevelDirty()
end

function Setup:extendRows(n)
    local cols, rows = Tilemap.dimensions(self.tileLayout)
    local add = math.min(n or Setup.GROW_STEP, Tilemap.MAX_ROWS - rows)
    if add <= 0 then
        return
    end
    local newLayout = {}
    for r = 1, rows - 1 do
        newLayout[r] = self.tileLayout[r]
    end
    -- Open the old bottom border so the extension connects to the level
    local bottom = self.tileLayout[rows]
    if cols >= 3 then
        newLayout[rows] = bottom:sub(1, 1) .. string.rep(".", cols - 2) .. bottom:sub(cols, cols)
    else
        newLayout[rows] = bottom
    end
    for i = 1, add - 1 do
        newLayout[rows + i] = "#" .. string.rep(".", cols - 2) .. "#"
    end
    newLayout[rows + add] = string.rep("#", cols)
    self.tileLayout = newLayout
    self:markLevelDirty()
end

function Setup:setTile(tx, ty, tid)
    local cols, rows = Tilemap.dimensions(self.tileLayout)
    if tx < 1 or tx > cols or ty < 1 or ty > rows then
        return
    end
    local ch = Tilemap.TILE_TO_CHAR[tid]
    if not ch then
        return
    end
    local row = self.tileLayout[ty]
    if row:sub(tx, tx) == ch then
        return
    end
    self.tileLayout[ty] = row:sub(1, tx - 1) .. ch .. row:sub(tx + 1)
    self:markLevelDirty()
end

function Setup:currentTileId()
    return Tilemap.TILE_ORDER[self.tileIndex] or 0
end

function Setup:cycleTileBrush(dir)
    local n = #Tilemap.TILE_ORDER
    self.tileIndex = ((self.tileIndex - 1 + dir) % n) + 1
end

function Setup:getSelectedPlatform()
    if self.platformSelected and self.platformConfigs[self.platformSelected] then
        return self.platformConfigs[self.platformSelected]
    end
    return nil
end

function Setup:addPlatform(kind)
    local worldW, worldH = self:getWorldSize()
    local cfg
    if kind == "swing" then
        cfg = {
            kind = "swing",
            pivotX = worldW * 0.5,
            pivotY = 64,
            length = 148,
            maxAngle = 0.5,
            omega = 1.85,
            phase = 0,
            w = 68,
            h = 12,
            oneWay = true,
        }
    else
        cfg = {
            kind = "glide",
            x1 = worldW * 0.4,
            y1 = worldH * 0.45,
            x2 = worldW * 0.6,
            y2 = worldH * 0.45,
            w = 72,
            h = 12,
            period = 4.5,
            phase = 0,
            oneWay = true,
        }
    end
    self.platformConfigs[#self.platformConfigs + 1] = cfg
    self.platformSelected = #self.platformConfigs
    self.platformFieldIndex = 1
    self.platformDrag = nil
    self:markLevelDirty()
end

function Setup:deleteSelectedPlatform()
    if self.platformSelected and self.platformConfigs[self.platformSelected] then
        table.remove(self.platformConfigs, self.platformSelected)
        if #self.platformConfigs == 0 then
            self.platformSelected = nil
        elseif self.platformSelected > #self.platformConfigs then
            self.platformSelected = #self.platformConfigs
        end
        self.platformDrag = nil
        self:markLevelDirty()
    end
end

function Setup:cyclePlatform(dir)
    local n = #self.platformConfigs
    if n == 0 then
        self.platformSelected = nil
        return
    end
    local idx = self.platformSelected or 1
    self.platformSelected = ((idx - 1 + dir) % n) + 1
    self.platformFieldIndex = 1
end

function Setup:adjustPlatformField(dir)
    local cfg = self:getSelectedPlatform()
    if not cfg then
        return
    end
    local fields = Setup.PLATFORM_FIELDS[cfg.kind]
    local fd = fields and fields[self.platformFieldIndex]
    if not fd then
        return
    end
    local value = cfg[fd.key] or fd.min
    value = clamp(value + fd.step * dir, fd.min, fd.max)
    cfg[fd.key] = roundTo(value, fd.decimals)
    self:markLevelDirty()
end

function Setup:platformHitTest(x, y, platforms)
    if not platforms then
        return nil
    end
    for i, p in ipairs(platforms.list) do
        if p.kind == "glide" then
            if dist2(x, y, p.x1, p.y1) <= 64 then
                return i, "end1"
            end
            if dist2(x, y, p.x2, p.y2) <= 64 then
                return i, "end2"
            end
        else
            if dist2(x, y, p.pivotX, p.pivotY) <= 81 then
                return i, "pivot"
            end
        end
        if x >= p.x - p.halfW and x <= p.x + p.halfW and y >= p.y - p.halfH and y <= p.y + p.halfH then
            return i, "body"
        end
    end
    return nil
end

function Setup:updatePlatformDrag(x, y)
    local drag = self.platformDrag
    local cfg = self:getSelectedPlatform()
    if not drag or not cfg then
        return
    end
    local worldW, worldH = self:getWorldSize()
    local orig = drag.orig
    if drag.part == "body" then
        local dx = x - drag.startX
        local dy = y - drag.startY
        if cfg.kind == "glide" then
            cfg.x1 = clamp(orig.x1 + dx, 0, worldW)
            cfg.y1 = clamp(orig.y1 + dy, 0, worldH)
            cfg.x2 = clamp(orig.x2 + dx, 0, worldW)
            cfg.y2 = clamp(orig.y2 + dy, 0, worldH)
        else
            cfg.pivotX = clamp(orig.pivotX + dx, 0, worldW)
            cfg.pivotY = clamp(orig.pivotY + dy, 0, worldH)
        end
    elseif drag.part == "end1" then
        cfg.x1 = clamp(x, 0, worldW)
        cfg.y1 = clamp(y, 0, worldH)
    elseif drag.part == "end2" then
        cfg.x2 = clamp(x, 0, worldW)
        cfg.y2 = clamp(y, 0, worldH)
    elseif drag.part == "pivot" then
        cfg.pivotX = clamp(x, 0, worldW)
        cfg.pivotY = clamp(y, 0, worldH)
    end
    self:markLevelDirty()
end

function Setup:getSelectedHazard()
    if self.hazardSelected and self.hazardConfigs[self.hazardSelected] then
        return self.hazardConfigs[self.hazardSelected]
    end
    return nil
end

function Setup:addHazard(kind)
    local worldW, worldH = self:getWorldSize()
    local cfg
    if kind == "bounce" then
        cfg = {
            kind = "bounce", x = worldW * 0.5, y = worldH * 0.6,
            w = 96, h = 16, angle = 270, strength = 900,
        }
    elseif kind == "spike" then
        cfg = {
            kind = "spike", x = worldW * 0.5, y = worldH * 0.6,
            w = 64, h = 16, damage = 20,
        }
    elseif kind == "water" then
        cfg = {
            kind = "water", x = worldW * 0.5, y = worldH * 0.62,
            w = 192, h = 96, buoyancy = 700,
        }
    else
        return
    end
    self.hazardConfigs[#self.hazardConfigs + 1] = cfg
    self.hazardSelected = #self.hazardConfigs
    self.hazardFieldIndex = 1
    self.hazardDrag = nil
    self:markLevelDirty()
end

function Setup:deleteSelectedHazard()
    if self.hazardSelected and self.hazardConfigs[self.hazardSelected] then
        table.remove(self.hazardConfigs, self.hazardSelected)
        if #self.hazardConfigs == 0 then
            self.hazardSelected = nil
        elseif self.hazardSelected > #self.hazardConfigs then
            self.hazardSelected = #self.hazardConfigs
        end
        self.hazardDrag = nil
        self:markLevelDirty()
    end
end

function Setup:cycleHazard(dir)
    local n = #self.hazardConfigs
    if n == 0 then
        self.hazardSelected = nil
        return
    end
    local idx = self.hazardSelected or 1
    self.hazardSelected = ((idx - 1 + dir) % n) + 1
    self.hazardFieldIndex = 1
end

function Setup:adjustHazardField(dir)
    local cfg = self:getSelectedHazard()
    if not cfg then
        return
    end
    local fields = Setup.HAZARD_FIELDS[cfg.kind]
    local fd = fields and fields[self.hazardFieldIndex]
    if not fd then
        return
    end
    local value = (cfg[fd.key] or fd.min) + fd.step * dir
    if fd.wrap then
        value = value % fd.wrap
        if value < 0 then value = value + fd.wrap end
    else
        value = clamp(value, fd.min, fd.max)
    end
    cfg[fd.key] = roundTo(value, fd.decimals)
    if cfg.kind == "water" and (fd.key == "w" or fd.key == "h") then
        cfg.points = nil
    end
    self:markLevelDirty()
end

function Setup:hazardHitTest(x, y)
    for i, cfg in ipairs(self.hazardConfigs) do
        if cfg.kind == "bounce" then
            local ang = math.rad(cfg.angle or 270)
            local hx = cfg.x + math.cos(ang) * 32
            local hy = cfg.y + math.sin(ang) * 32
            if dist2(x, y, hx, hy) <= 100 then
                return i, "dir"
            end
        end
        local x0 = cfg.x - cfg.w * 0.5
        local x1 = cfg.x + cfg.w * 0.5
        local y0 = cfg.y - cfg.h * 0.5
        local y1 = cfg.y + cfg.h * 0.5
        if x >= x0 and x <= x1 and y >= y0 and y <= y1 then
            return i, "body"
        end
    end
    return nil
end

function Setup:updateHazardDrag(x, y)
    local drag = self.hazardDrag
    local cfg = self:getSelectedHazard()
    if not drag or not cfg then
        return
    end
    local worldW, worldH = self:getWorldSize()
    local orig = drag.orig
    if drag.part == "dir" then
        cfg.angle = math.deg(math.atan2(y - cfg.y, x - cfg.x)) % 360
    else
        local dx = x - drag.startX
        local dy = y - drag.startY
        cfg.x = clamp(orig.x + dx, 0, worldW)
        cfg.y = clamp(orig.y + dy, 0, worldH)
        if cfg.kind == "water" and orig.points then
            cfg.points = {}
            for pi, p in ipairs(orig.points) do
                cfg.points[pi] = {
                    x = clamp(p.x + dx, 0, worldW),
                    y = clamp(p.y + dy, 0, worldH),
                }
            end
        end
    end
    self:markLevelDirty()
end

function Setup:getSelectedDecor()
    if self.decorSelected and self.decorConfigs[self.decorSelected] then
        return self.decorConfigs[self.decorSelected]
    end
    return nil
end

function Setup:addDecor(kind)
    local worldW, worldH = self:getWorldSize()
    local cfg = {
        kind = kind,
        layer = self.decorLayer or "midground",
        x = clamp(self.camX + Setup.VIEW_W * 0.5, 0, worldW),
        y = clamp(self.camY + Setup.VIEW_H * 0.55, 0, worldH),
        scale = 1,
        flip = false,
    }
    local norm = Decor.normalizeConfig(cfg, worldW, worldH)
    if not norm then
        return
    end
    self.decorConfigs[#self.decorConfigs + 1] = norm
    self.decorSelected = #self.decorConfigs
    self.decorBrushKind = kind
    self.decorDrag = nil
    self:markLevelDirty()
end

function Setup:deleteSelectedDecor()
    if self.decorSelected and self.decorConfigs[self.decorSelected] then
        table.remove(self.decorConfigs, self.decorSelected)
        if #self.decorConfigs == 0 then
            self.decorSelected = nil
        elseif self.decorSelected > #self.decorConfigs then
            self.decorSelected = #self.decorConfigs
        end
        self.decorDrag = nil
        self:markLevelDirty()
    end
end

function Setup:cycleDecor(dir)
    local n = #self.decorConfigs
    if n == 0 then
        self.decorSelected = nil
        return
    end
    local idx = self.decorSelected or 1
    self.decorSelected = ((idx - 1 + dir) % n) + 1
end

function Setup:setDecorLayer(layer)
    if layer ~= "background" and layer ~= "midground" and layer ~= "foreground" then
        return
    end
    self.decorLayer = layer
    local cfg = self:getSelectedDecor()
    if cfg then
        cfg.layer = layer
        self:markLevelDirty()
    end
end

function Setup:adjustDecorScale(dir)
    local cfg = self:getSelectedDecor()
    if not cfg then
        return
    end
    cfg.scale = roundTo(clamp((cfg.scale or 1) + 0.1 * dir, 0.2, 5), 2)
    self:markLevelDirty()
end

function Setup:decorHitTest(x, y)
    for i = #self.decorConfigs, 1, -1 do
        local d = self.decorConfigs[i]
        local hw, hh = Decor.bounds(d.kind, d.scale)
        if x >= d.x - hw and x <= d.x + hw and y >= d.y - hh and y <= d.y + hh then
            return i
        end
    end
    return nil
end

function Setup:updateDecorDrag(x, y)
    local drag = self.decorDrag
    local cfg = self:getSelectedDecor()
    if not drag or not cfg then
        return
    end
    local worldW, worldH = self:getWorldSize()
    local dx = x - drag.startX
    local dy = y - drag.startY
    cfg.x = clamp(drag.orig.x + dx, 0, worldW)
    cfg.y = clamp(drag.orig.y + dy, 0, worldH)
    self:markLevelDirty()
end

function Setup.getWorldPos(archetypeId, tx, ty, tilemap)
    local def = Archetypes.get(archetypeId)
    local x, y = tilemap:tileToWorldCenter(tx, ty)
    if def.movement ~= "fly" then
        local surfaceY = tilemap:getGroundSurfaceY(tx, ty)
        y = surfaceY - def.size * 0.5
    end
    return x, y
end

function Setup.canPlaceAt(archetypeId, tx, ty, tilemap)
    if tx < 2 or tx > tilemap.cols - 1 or ty < 2 or ty > tilemap.rows - 1 then
        return false
    end
    if tilemap:isFullSolidTile(tx, ty) then
        return false
    end
    local def = Archetypes.get(archetypeId)
    local x, y = Setup.getWorldPos(archetypeId, tx, ty, tilemap)
    local half = def.size * 0.5 - 0.5
    return not Collision.overlapsSolid(tilemap, x, y, half, half)
end

function Setup:findSpawnAtTile(tx, ty)
    if self.playerSpawn.tx == tx and self.playerSpawn.ty == ty then
        return "player"
    end
    for i, sp in ipairs(self.enemySpawns) do
        if sp.tx == tx and sp.ty == ty then
            return i
        end
    end
    return nil
end

function Setup:findSpawnAtPoint(px, py, tilemap)
    local pxW, pyW = Setup.getWorldPos(self.playerSpawn.archetype, self.playerSpawn.tx, self.playerSpawn.ty, tilemap)
    if math.abs(px - pxW) <= 16 and math.abs(py - pyW) <= 16 then
        return "player"
    end
    for i, sp in ipairs(self.enemySpawns) do
        local ex, ey = Setup.getWorldPos(sp.archetype, sp.tx, sp.ty, tilemap)
        if math.abs(px - ex) <= 16 and math.abs(py - ey) <= 16 then
            return i
        end
    end
    local tx, ty = tilemap:worldToTile(px, py)
    return self:findSpawnAtTile(tx, ty)
end

function Setup:getActiveArchetypeIndex()
    if self.selected == "player" then
        return Archetypes.get(self.playerSpawn.archetype).index
    elseif type(self.selected) == "number" and self.enemySpawns[self.selected] then
        return Archetypes.get(self.enemySpawns[self.selected].archetype).index
    end
    return self.brushIndex
end

function Setup:applyArchetypeIndex(index)
    local count = #Archetypes.LIST
    if index < 1 then
        index = count
    elseif index > count then
        index = 1
    end
    local def = Archetypes.get(index)
    if self.selected == "player" then
        self.playerSpawn.archetype = def.id
        self.playerSpawn.stats = defaultStats(def)
    elseif type(self.selected) == "number" and self.enemySpawns[self.selected] then
        local sp = self.enemySpawns[self.selected]
        sp.archetype = def.id
        sp.stats = defaultStats(def)
        self.brushIndex = index
    else
        self.brushIndex = index
    end
end

-- Spawn currently being inspected/edited (player or selected enemy), or nil
function Setup:getSelectedSpawn()
    if self.selected == "player" then
        return self.playerSpawn
    elseif type(self.selected) == "number" and self.enemySpawns[self.selected] then
        return self.enemySpawns[self.selected]
    end
    return nil
end

function Setup:cycleStat(dir)
    local n = #Setup.STATS
    if n == 0 then
        return
    end
    self.statIndex = ((self.statIndex - 1 + dir) % n) + 1
end

function Setup:adjustStat(dir)
    local sp = self:getSelectedSpawn()
    if not sp then
        return
    end
    local sd = Setup.STATS[self.statIndex]
    local value = (sp.stats and sp.stats[sd.key]) or sd.min
    value = value + sd.step * dir
    if value < sd.min then value = sd.min end
    if value > sd.max then value = sd.max end
    local mult = 10 ^ (sd.decimals or 0)
    sp.stats = sp.stats or {}
    sp.stats[sd.key] = math.floor(value * mult + 0.5) / mult
end

function Setup:toData()
    local function copySpawn(sp)
        local stats = {}
        for _, sd in ipairs(Setup.STATS) do
            stats[sd.key] = sp.stats and sp.stats[sd.key] or nil
        end
        return { archetype = sp.archetype, tx = sp.tx, ty = sp.ty, stats = stats }
    end
    local enemies = {}
    for i, sp in ipairs(self.enemySpawns) do
        enemies[i] = copySpawn(sp)
    end
    local platformConfigs = {}
    for i, cfg in ipairs(self.platformConfigs) do
        platformConfigs[i] = copyTable(cfg)
    end
    local hazardConfigs = {}
    for i, cfg in ipairs(self.hazardConfigs) do
        local c = copyTable(cfg)
        if cfg.points then
            c.points = {}
            for pi, p in ipairs(cfg.points) do
                c.points[pi] = { x = p.x, y = p.y }
            end
        end
        hazardConfigs[i] = c
    end
    local decorConfigs = {}
    for i, cfg in ipairs(self.decorConfigs) do
        decorConfigs[i] = copyTable(cfg)
    end
    return {
        playerSpawn = copySpawn(self.playerSpawn),
        enemySpawns = enemies,
        tileLayout = copyStringList(self.tileLayout),
        platforms = platformConfigs,
        hazards = hazardConfigs,
        decor = decorConfigs,
    }
end

function Setup:fromData(data)
    if type(data) ~= "table" then
        self:resetAll()
        return
    end
    local player = normalizeSpawn(data.playerSpawn) or normalizeSpawn({
        tx = Setup.DEFAULT_PLAYER_SPAWN.tx,
        ty = Setup.DEFAULT_PLAYER_SPAWN.ty,
        archetype = Setup.DEFAULT_PLAYER_SPAWN.archetype,
    })
    self.playerSpawn = player
    self.enemySpawns = cloneEnemyList(data.enemySpawns)

    local layout = data.tileLayout or data.layout
    self.tileLayout = normalizeLayout(layout)
    local worldW, worldH = self:getWorldSize()

    if type(data.platforms) == "table" then
        self.platformConfigs = normalizePlatformList(data.platforms, worldW, worldH)
    else
        self.platformConfigs = normalizePlatformList(Platforms.defaultConfigs(), worldW, worldH)
    end

    if type(data.hazards) == "table" then
        self.hazardConfigs = Hazards.normalizeList(data.hazards, worldW, worldH)
    else
        self.hazardConfigs = Hazards.normalizeList(Hazards.defaultConfigs(), worldW, worldH)
    end

    if type(data.decor) == "table" then
        self.decorConfigs = Decor.normalizeList(data.decor, worldW, worldH)
    else
        self.decorConfigs = Decor.normalizeList(Decor.defaultConfigs(), worldW, worldH)
    end

    self.selected = nil
    self.dragging = false
    self.statIndex = 1
    self.platformSelected = nil
    self.platformFieldIndex = 1
    self.platformDrag = nil
    self.hazardSelected = nil
    self.hazardFieldIndex = 1
    self.hazardDrag = nil
    self.decorSelected = nil
    self.decorDrag = nil
    self.tilePainting = nil
    self.panDrag = nil
    self.camX = 0
    self.camY = 0
    local ts = Tilemap.TILE_SIZE
    self:centerCameraOn(
        (self.playerSpawn.tx - 0.5) * ts,
        (self.playerSpawn.ty - 0.5) * ts
    )
end

function Setup:resetAll()
    self.playerSpawn = normalizeSpawn({
        tx = Setup.DEFAULT_PLAYER_SPAWN.tx,
        ty = Setup.DEFAULT_PLAYER_SPAWN.ty,
        archetype = Setup.DEFAULT_PLAYER_SPAWN.archetype,
    })
    self:resetDefaults()
    self.statIndex = 1
end

function Setup:update(dt)
    if self.saveFlash > 0 then
        self.saveFlash = math.max(0, self.saveFlash - dt)
    end
end

function Setup:textinput(text)
    if self.savePrompt then
        if #self.saveName < 32 then
            self.saveName = self.saveName .. text
        end
    end
end

function Setup:openSavePrompt()
    self.savePrompt = true
    if not self.saveName or self.saveName == "" then
        self.saveName = "level_" .. os.date("%m%d_%H%M")
    end
end

function Setup:commitSave()
    local name = Levels.sanitize(self.saveName)
    local ok, result = Levels.save(name, self:toData())
    self.savePrompt = false
    if ok then
        self.saveMessage = "Saved: " .. result
    else
        self.saveMessage = "Save failed: " .. tostring(result)
    end
    self.saveFlash = 3.0
end

function Setup:resetDefaults()
    self.enemySpawns = cloneEnemyList(Setup.DEFAULT_ENEMY_SPAWNS)
    self.tileLayout = Tilemap.defaultLayout()
    self.platformConfigs = Platforms.defaultConfigs()
    self.selected = nil
    self.dragging = false
    self.platformSelected = nil
    self.platformFieldIndex = 1
    self.platformDrag = nil
    self.hazardConfigs = Hazards.defaultConfigs()
    self.hazardSelected = nil
    self.hazardFieldIndex = 1
    self.hazardDrag = nil
    local worldW, worldH = self:getWorldSize()
    self.decorConfigs = Decor.normalizeList(Decor.defaultConfigs(), worldW, worldH)
    self.decorSelected = nil
    self.decorDrag = nil
    self.decorLayer = "midground"
    self.decorBrushKind = "tree"
    self.tilePainting = nil
    self.panDrag = nil
    self:clampCamera()
    self:markLevelDirty()
end

function Setup:clearEnemies()
    self.enemySpawns = {}
    self.selected = nil
    self.dragging = false
end

function Setup:removeSelectedEnemy()
    if type(self.selected) == "number" and self.enemySpawns[self.selected] then
        table.remove(self.enemySpawns, self.selected)
        self.selected = nil
        self.dragging = false
    end
end

function Setup:keypressed(key)
    if self.savePrompt then
        if key == "return" or key == "kpenter" then
            self:commitSave()
        elseif key == "escape" then
            self.savePrompt = false
        elseif key == "backspace" then
            self.saveName = self.saveName:sub(1, -2)
        end
        return nil
    end

    if key == "left" then
        self:panCamera(-Setup.PAN_SPEED, 0)
        return nil
    elseif key == "right" then
        self:panCamera(Setup.PAN_SPEED, 0)
        return nil
    elseif key == "up" then
        self:panCamera(0, -Setup.PAN_SPEED)
        return nil
    elseif key == "down" then
        self:panCamera(0, Setup.PAN_SPEED)
        return nil
    end

    if key == "a" then
        self:setTool("actors")
        return nil
    elseif key == "t" then
        self:setTool("tiles")
        return nil
    elseif key == "p" then
        self:setTool("platforms")
        return nil
    elseif key == "h" then
        self:setTool("hazards")
        return nil
    elseif key == "g" then
        self:setTool("decor")
        return nil
    end

    if self.tool == "tiles" then
        if key == "[" then
            self:cycleTileBrush(-1)
        elseif key == "]" then
            self:cycleTileBrush(1)
        end
    elseif self.tool == "platforms" then
        if key == "[" then
            self:cyclePlatform(-1)
        elseif key == "]" then
            self:cyclePlatform(1)
        elseif key == "delete" or key == "backspace" then
            self:deleteSelectedPlatform()
        elseif key == "-" or key == "_" then
            self:adjustPlatformField(-1)
        elseif key == "=" or key == "+" then
            self:adjustPlatformField(1)
        end
    elseif self.tool == "hazards" then
        if key == "[" then
            self:cycleHazard(-1)
        elseif key == "]" then
            self:cycleHazard(1)
        elseif key == "delete" or key == "backspace" then
            self:deleteSelectedHazard()
        elseif key == "-" or key == "_" then
            self:adjustHazardField(-1)
        elseif key == "=" or key == "+" then
            self:adjustHazardField(1)
        elseif key == "escape" then
            self.hazardSelected = nil
            self.hazardDrag = nil
        end
    elseif self.tool == "decor" then
        if key == "[" then
            self:cycleDecor(-1)
        elseif key == "]" then
            self:cycleDecor(1)
        elseif key == "delete" or key == "backspace" then
            self:deleteSelectedDecor()
        elseif key == "-" or key == "_" then
            self:adjustDecorScale(-1)
        elseif key == "=" or key == "+" then
            self:adjustDecorScale(1)
        elseif key == "1" then
            self:setDecorLayer("background")
        elseif key == "2" then
            self:setDecorLayer("midground")
        elseif key == "3" then
            self:setDecorLayer("foreground")
        elseif key == "escape" then
            self.decorSelected = nil
            self.decorDrag = nil
        end
    end

    if key == "return" or key == "space" then
        self.dragging = false
        self.platformDrag = nil
        self.hazardDrag = nil
        self.decorDrag = nil
        self.tilePainting = nil
        return "start"
    elseif key == "x" and self.tool == "actors" then
        self:clearEnemies()
    elseif key == "d" then
        self:resetDefaults()
    elseif key == "s" then
        self:openSavePrompt()
    elseif key == "m" then
        return "menu"
    elseif self.tool == "actors" then
        if key == "delete" or key == "backspace" then
            self:removeSelectedEnemy()
        elseif key == "[" then
            self:cycleStat(-1)
        elseif key == "]" then
            self:cycleStat(1)
        elseif key == "-" or key == "_" then
            self:adjustStat(-1)
        elseif key == "=" or key == "+" then
            self:adjustStat(1)
        elseif key == "q" then
            self:applyArchetypeIndex(self:getActiveArchetypeIndex() - 1)
        elseif key == "e" or key == "tab" then
            self:applyArchetypeIndex(self:getActiveArchetypeIndex() + 1)
        elseif key == "escape" then
            self.selected = nil
            self.dragging = false
        else
            local num = tonumber(key)
            if num and num >= 1 and num <= #Archetypes.LIST then
                self:applyArchetypeIndex(num)
            end
        end
    elseif key == "escape" then
        self.selected = nil
        self.platformSelected = nil
        self.hazardSelected = nil
        self.dragging = false
        self.platformDrag = nil
        self.hazardDrag = nil
    end
    return nil
end

function Setup:mousepressed(x, y, button, tilemap, platforms)
    if self.savePrompt then
        return nil
    end

    if button == 3 then
        self.panDrag = { startX = x, startY = y, camX = self.camX, camY = self.camY }
        return nil
    end

    local wx, wy = x + self.camX, y + self.camY

    if button == 1 then
        if pointInRect(x, y, Setup.BTN_ACTORS) then
            self:setTool("actors")
            return nil
        elseif pointInRect(x, y, Setup.BTN_TILES) then
            self:setTool("tiles")
            return nil
        elseif pointInRect(x, y, Setup.BTN_PLATFORMS) then
            self:setTool("platforms")
            return nil
        elseif pointInRect(x, y, Setup.BTN_START) then
            self.dragging = false
            self.platformDrag = nil
            self.hazardDrag = nil
            self.decorDrag = nil
            self.tilePainting = nil
            return "start"
        elseif pointInRect(x, y, Setup.BTN_DEFAULT) then
            self:resetDefaults()
            return nil
        elseif pointInRect(x, y, Setup.BTN_CLEAR) then
            self:clearEnemies()
            return nil
        elseif pointInRect(x, y, Setup.BTN_SAVE) then
            self:openSavePrompt()
            return nil
        elseif pointInRect(x, y, Setup.BTN_HAZARDS) then
            self:setTool("hazards")
            return nil
        elseif pointInRect(x, y, Setup.BTN_DECOR) then
            self:setTool("decor")
            return nil
        elseif pointInRect(x, y, Setup.BTN_ADD_COLS) then
            self:extendCols(Setup.GROW_STEP)
            return nil
        elseif pointInRect(x, y, Setup.BTN_ADD_ROWS) then
            self:extendRows(Setup.GROW_STEP)
            return nil
        end
    end

    if self.tool == "tiles" then
        if button == 1 and pointInRect(x, y, Setup.TILE_PANEL) then
            for i = 1, #Tilemap.TILE_ORDER do
                if pointInRect(x, y, tilePaletteRect(i)) then
                    self.tileIndex = i
                    return nil
                end
            end
            return nil
        end
        if (button == 1 or button == 2) and y >= 32 and y < 704 then
            local tx, ty = tilemap:worldToTile(wx, wy)
            local tid = (button == 2) and 0 or self:currentTileId()
            self:setTile(tx, ty, tid)
            self.tilePainting = (button == 2) and "erase" or "paint"
        end
        return nil
    elseif self.tool == "platforms" then
        if button == 1 then
            if pointInRect(x, y, Setup.PLATFORM_BTN_ADD_GLIDE) then
                self:addPlatform("glide")
                return nil
            elseif pointInRect(x, y, Setup.PLATFORM_BTN_ADD_SWING) then
                self:addPlatform("swing")
                return nil
            elseif pointInRect(x, y, Setup.PLATFORM_BTN_DELETE) then
                self:deleteSelectedPlatform()
                return nil
            elseif pointInRect(x, y, Setup.PLATFORM_PANEL) then
                local shown = math.min(#self.platformConfigs, 5)
                for i = 1, shown do
                    if pointInRect(x, y, platformListRect(i)) then
                        self.platformSelected = i
                        self.platformFieldIndex = 1
                        return nil
                    end
                end
                local cfg = self:getSelectedPlatform()
                if cfg then
                    local fields = Setup.PLATFORM_FIELDS[cfg.kind]
                    for i = 1, #fields do
                        local minus, plus = platformFieldButtonRects(i)
                        if pointInRect(x, y, minus) then
                            self.platformFieldIndex = i
                            self:adjustPlatformField(-1)
                            return nil
                        elseif pointInRect(x, y, plus) then
                            self.platformFieldIndex = i
                            self:adjustPlatformField(1)
                            return nil
                        elseif pointInRect(x, y, platformFieldRect(i)) then
                            self.platformFieldIndex = i
                            return nil
                        end
                    end
                end
                return nil
            end

            local hit, part = self:platformHitTest(wx, wy, platforms)
            if hit then
                self.platformSelected = hit
                self.platformDrag = {
                    part = part,
                    startX = wx,
                    startY = wy,
                    orig = copyTable(self.platformConfigs[hit]),
                }
            else
                self.platformSelected = nil
                self.platformDrag = nil
            end
        end
        return nil
    elseif self.tool == "hazards" then
        if button == 1 then
            if pointInRect(x, y, Setup.HAZARD_BTN_ADD_BOUNCE) then
                self:addHazard("bounce")
                return nil
            elseif pointInRect(x, y, Setup.HAZARD_BTN_ADD_SPIKE) then
                self:addHazard("spike")
                return nil
            elseif pointInRect(x, y, Setup.HAZARD_BTN_ADD_WATER) then
                self:addHazard("water")
                return nil
            elseif pointInRect(x, y, Setup.HAZARD_BTN_DELETE) then
                self:deleteSelectedHazard()
                return nil
            elseif pointInRect(x, y, Setup.HAZARD_PANEL) then
                local shown = math.min(#self.hazardConfigs, 6)
                for i = 1, shown do
                    local r = hazardListRect(i)
                    if pointInRect(x, y, r) then
                        local delR = { x = r.x + r.w - 26, y = r.y, w = 22, h = r.h }
                        if pointInRect(x, y, delR) then
                            self.hazardSelected = i
                            self:deleteSelectedHazard()
                        else
                            self.hazardSelected = i
                            self.hazardFieldIndex = 1
                        end
                        return nil
                    end
                end
                local cfg = self:getSelectedHazard()
                if cfg then
                    local fields = Setup.HAZARD_FIELDS[cfg.kind]
                    for i = 1, #fields do
                        local minus, plus = hazardFieldButtonRects(i)
                        if pointInRect(x, y, minus) then
                            self.hazardFieldIndex = i
                            self:adjustHazardField(-1)
                            return nil
                        elseif pointInRect(x, y, plus) then
                            self.hazardFieldIndex = i
                            self:adjustHazardField(1)
                            return nil
                        elseif pointInRect(x, y, hazardFieldRect(i)) then
                            self.hazardFieldIndex = i
                            return nil
                        end
                    end
                end
                return nil
            end

            local hit, part = self:hazardHitTest(wx, wy)
            if hit then
                self.hazardSelected = hit
                self.hazardFieldIndex = 1
                local cfg = self:getSelectedHazard()
                local orig = {
                    x = cfg.x, y = cfg.y, w = cfg.w, h = cfg.h,
                    angle = cfg.angle, strength = cfg.strength,
                    damage = cfg.damage, buoyancy = cfg.buoyancy,
                }
                if cfg.points then
                    orig.points = {}
                    for pi, p in ipairs(cfg.points) do
                        orig.points[pi] = { x = p.x, y = p.y }
                    end
                end
                self.hazardDrag = { part = part, startX = wx, startY = wy, orig = orig }
            else
                self.hazardSelected = nil
                self.hazardDrag = nil
            end
            return nil
        elseif button == 2 then
            local hit = self:hazardHitTest(wx, wy)
            if hit then
                self.hazardSelected = hit
                self:deleteSelectedHazard()
            end
            return nil
        end
        return nil
    elseif self.tool == "decor" then
        if button == 1 then
            if pointInRect(x, y, Setup.DECOR_BTN_ADD_HILL) then
                self:addDecor("hill")
                return nil
            elseif pointInRect(x, y, Setup.DECOR_BTN_ADD_TREE) then
                self:addDecor("tree")
                return nil
            elseif pointInRect(x, y, Setup.DECOR_BTN_ADD_STAR) then
                self:addDecor("star")
                return nil
            elseif pointInRect(x, y, Setup.DECOR_BTN_DELETE) then
                self:deleteSelectedDecor()
                return nil
            elseif pointInRect(x, y, Setup.DECOR_BTN_LAYER_BG) then
                self:setDecorLayer("background")
                return nil
            elseif pointInRect(x, y, Setup.DECOR_BTN_LAYER_MG) then
                self:setDecorLayer("midground")
                return nil
            elseif pointInRect(x, y, Setup.DECOR_BTN_LAYER_FG) then
                self:setDecorLayer("foreground")
                return nil
            elseif pointInRect(x, y, Setup.DECOR_PANEL) then
                local shown = math.min(#self.decorConfigs, 8)
                for i = 1, shown do
                    local r = decorListRect(i)
                    if pointInRect(x, y, r) then
                        local delR = { x = r.x + r.w - 26, y = r.y, w = 22, h = r.h }
                        if pointInRect(x, y, delR) then
                            self.decorSelected = i
                            self:deleteSelectedDecor()
                        else
                            self.decorSelected = i
                            local d = self.decorConfigs[i]
                            self.decorBrushKind = d.kind
                            self.decorLayer = d.layer
                        end
                        return nil
                    end
                end
                return nil
            end

            local hit = self:decorHitTest(wx, wy)
            if hit then
                self.decorSelected = hit
                local d = self.decorConfigs[hit]
                self.decorBrushKind = d.kind
                self.decorLayer = d.layer
                self.decorDrag = {
                    startX = wx,
                    startY = wy,
                    orig = { x = d.x, y = d.y },
                }
            elseif y >= 32 and y < 704 then
                local worldW, worldH = self:getWorldSize()
                local cfg = {
                    kind = self.decorBrushKind,
                    layer = self.decorLayer,
                    x = wx, y = wy, scale = 1, flip = false,
                }
                local norm = Decor.normalizeConfig(cfg, worldW, worldH)
                if norm then
                    self.decorConfigs[#self.decorConfigs + 1] = norm
                    self.decorSelected = #self.decorConfigs
                    self.decorDrag = {
                        startX = wx,
                        startY = wy,
                        orig = { x = norm.x, y = norm.y },
                    }
                    self:markLevelDirty()
                end
            else
                self.decorSelected = nil
                self.decorDrag = nil
            end
            return nil
        elseif button == 2 then
            local hit = self:decorHitTest(wx, wy)
            if hit then
                self.decorSelected = hit
                self:deleteSelectedDecor()
            end
            return nil
        end
        return nil
    end

    if button == 1 then
        if self:getSelectedSpawn() and pointInRect(x, y, Setup.STAT_PANEL) then
            for i = 1, #Setup.STATS do
                local minus, plus = statButtonRects(i)
                if pointInRect(x, y, minus) then
                    self.statIndex = i
                    self:adjustStat(-1)
                    return nil
                elseif pointInRect(x, y, plus) then
                    self.statIndex = i
                    self:adjustStat(1)
                    return nil
                elseif pointInRect(x, y, statRowRect(i)) then
                    self.statIndex = i
                    return nil
                end
            end
            return nil
        elseif y >= 704 then
            local slotW = 1280 / #Archetypes.LIST
            local idx = math.floor(x / slotW) + 1
            if idx >= 1 and idx <= #Archetypes.LIST then
                self:applyArchetypeIndex(idx)
            end
            return nil
        end

        local hit = self:findSpawnAtPoint(wx, wy, tilemap)
        if hit then
            self.selected = hit
            self.dragging = true
            if type(hit) == "number" then
                self.brushIndex = Archetypes.get(self.enemySpawns[hit].archetype).index
            end
        else
            local tx, ty = tilemap:worldToTile(wx, wy)
            local def = Archetypes.get(self.brushIndex)
            if Setup.canPlaceAt(def.id, tx, ty, tilemap) then
                self.enemySpawns[#self.enemySpawns + 1] = {
                    archetype = def.id,
                    tx = tx,
                    ty = ty,
                    stats = defaultStats(def),
                }
                self.selected = #self.enemySpawns
                self.dragging = true
            else
                self.selected = nil
            end
        end
    elseif button == 2 then
        local hit = self:findSpawnAtPoint(wx, wy, tilemap)
        if type(hit) == "number" then
            table.remove(self.enemySpawns, hit)
            if self.selected == hit then
                self.selected = nil
            elseif type(self.selected) == "number" and self.selected > hit then
                self.selected = self.selected - 1
            end
            self.dragging = false
        else
            self.selected = nil
        end
    end
    return nil
end

function Setup:mousemoved(x, y, tilemap, platforms)
    if self.panDrag then
        self.camX = self.panDrag.camX - (x - self.panDrag.startX)
        self.camY = self.panDrag.camY - (y - self.panDrag.startY)
        self:clampCamera()
        return
    end
    local wx, wy = x + self.camX, y + self.camY

    if self.tool == "tiles" then
        if self.tilePainting and y >= 32 and y < 704 then
            local tx, ty = tilemap:worldToTile(wx, wy)
            local tid = (self.tilePainting == "erase") and 0 or self:currentTileId()
            self:setTile(tx, ty, tid)
        end
        return
    elseif self.tool == "platforms" then
        if self.platformDrag then
            self:updatePlatformDrag(wx, wy)
        end
        return
    elseif self.tool == "hazards" then
        if self.hazardDrag then
            self:updateHazardDrag(wx, wy)
        end
        return
    elseif self.tool == "decor" then
        if self.decorDrag then
            self:updateDecorDrag(wx, wy)
        end
        return
    end

    if not self.dragging or not self.selected or y >= 704 or y < 32 then
        return
    end
    local tx, ty = tilemap:worldToTile(wx, wy)
    local archId
    if self.selected == "player" then
        archId = self.playerSpawn.archetype
    elseif type(self.selected) == "number" and self.enemySpawns[self.selected] then
        archId = self.enemySpawns[self.selected].archetype
    else
        return
    end
    if not Setup.canPlaceAt(archId, tx, ty, tilemap) then
        return
    end

    local occupant = self:findSpawnAtTile(tx, ty)
    if occupant ~= nil and occupant ~= self.selected then
        return
    end

    if self.selected == "player" then
        self.playerSpawn.tx = tx
        self.playerSpawn.ty = ty
    elseif type(self.selected) == "number" and self.enemySpawns[self.selected] then
        self.enemySpawns[self.selected].tx = tx
        self.enemySpawns[self.selected].ty = ty
    end
end

function Setup:mousereleased(button)
    if button == 1 then
        self.dragging = false
        self.tilePainting = nil
        self.platformDrag = nil
        self.hazardDrag = nil
        self.decorDrag = nil
    elseif button == 3 then
        self.panDrag = nil
    end
end

local function drawSpawnMarker(def, x, y, isPlayer, isSelected, labelText)
    local mv = Archetypes.MOVEMENT[def.movement]
    local atk = Archetypes.ATTACK[def.attack]
    local size = def.size
    local half = size * 0.5
    local r, g, b
    if isPlayer then
        r, g, b = 0.22, 0.84, 0.98
    else
        r, g, b = def.enemyColor[1], def.enemyColor[2], def.enemyColor[3]
    end

    if mv.shape == "circle" then
        love.graphics.setColor(r, g, b, 0.92)
        love.graphics.circle("fill", x, y, half)
        love.graphics.setColor(1, 1, 1, 0.9)
        love.graphics.circle("line", x, y, half)
        love.graphics.setColor(0.08, 0.10, 0.14, 0.75)
        love.graphics.circle("line", x, y, half * 0.55)
    else
        local x0, y0 = x - half, y - half
        love.graphics.setColor(r, g, b, 0.92)
        love.graphics.rectangle("fill", x0, y0, size, size)
        love.graphics.setColor(1, 1, 1, 0.9)
        love.graphics.rectangle("line", x0, y0, size, size)
        love.graphics.setColor(0.08, 0.10, 0.14, 0.78)
        if mv.id == "jump" then
            love.graphics.rectangle("line", x0 + 5, y0 + 5, size - 10, size - 10)
        elseif mv.id == "walk_jump" then
            love.graphics.rectangle("fill", x0 + 6, y0 + 6, size - 12, size - 12)
        end
    end

    -- Attack primitive dot/square
    if atk.id == "ranged" then
        love.graphics.setColor(1.0, 0.95, 0.45, 1.0)
        love.graphics.circle("fill", x + half + 4, y, 3.5)
    else
        love.graphics.setColor(1.0, 0.42, 0.35, 1.0)
        love.graphics.rectangle("fill", x + half + 1, y - 3, 6, 6)
    end

    -- Selection ring/box
    if isSelected then
        love.graphics.setColor(1.0, 0.95, 0.35, 1.0)
        love.graphics.rectangle("line", x - half - 5, y - half - 5, size + 10, size + 10)
    end

    love.graphics.setColor(1, 1, 1, 0.95)
    love.graphics.printf(labelText, x - 48, y - half - 17, 96, "center")
end

local function drawTilePalette(setup)
    local p = Setup.TILE_PANEL
    love.graphics.setColor(0.06, 0.08, 0.12, 0.93)
    love.graphics.rectangle("fill", p.x, p.y, p.w, p.h)
    love.graphics.setColor(0.42, 0.62, 0.85, 0.9)
    love.graphics.rectangle("line", p.x, p.y, p.w, p.h)
    love.graphics.setColor(0.92, 0.96, 1.0, 1.0)
    love.graphics.print("TILE PALETTE", p.x + 12, p.y + 9)

    for i, tid in ipairs(Tilemap.TILE_ORDER) do
        local r = tilePaletteRect(i)
        local def = Tilemap.TILES[tid]
        local active = (i == setup.tileIndex)
        if active then
            love.graphics.setColor(0.20, 0.40, 0.56, 1.0)
        else
            love.graphics.setColor(0.10, 0.13, 0.18, 1.0)
        end
        love.graphics.rectangle("fill", r.x, r.y, r.w, r.h)
        love.graphics.setColor(active and 0.55 or 0.30, active and 0.85 or 0.38, active and 1.0 or 0.48, 1.0)
        love.graphics.rectangle("line", r.x, r.y, r.w, r.h)

        if tid == 0 then
            love.graphics.setColor(0.08, 0.09, 0.12, 1.0)
            love.graphics.rectangle("fill", r.x + r.w - 24, r.y + 6, 18, 18)
            love.graphics.setColor(0.35, 0.40, 0.50, 1.0)
            love.graphics.rectangle("line", r.x + r.w - 24, r.y + 6, 18, 18)
        else
            local c = def.color
            love.graphics.setColor(c[1], c[2], c[3], 1.0)
            love.graphics.rectangle("fill", r.x + r.w - 24, r.y + 6, 18, 18)
            local bc = def.border
            love.graphics.setColor(bc[1], bc[2], bc[3], 1.0)
            love.graphics.rectangle("line", r.x + r.w - 24, r.y + 6, 18, 18)
        end

        love.graphics.setColor(1, 1, 1, 0.95)
        love.graphics.print(def.name, r.x + 4, r.y + 5)
        love.graphics.setColor(0.70, 0.80, 0.92, 0.9)
        love.graphics.print("[" .. (Tilemap.TILE_TO_CHAR[tid] or "?") .. "]", r.x + 4, r.y + 26)
    end

    love.graphics.setColor(0.62, 0.72, 0.85, 0.95)
    love.graphics.print("[ ] Cycle tile    L-Paint    R-Erase", p.x + 12, p.y + p.h - 20)
end

local function drawPlatformPanel(setup, platforms)
    local p = Setup.PLATFORM_PANEL
    love.graphics.setColor(0.06, 0.08, 0.12, 0.93)
    love.graphics.rectangle("fill", p.x, p.y, p.w, p.h)
    love.graphics.setColor(0.62, 0.52, 0.90, 0.9)
    love.graphics.rectangle("line", p.x, p.y, p.w, p.h)
    love.graphics.setColor(0.92, 0.96, 1.0, 1.0)
    love.graphics.print(("PLATFORMS (%d)"):format(#setup.platformConfigs), p.x + 12, p.y + 9)

    local addButtons = {
        { rect = Setup.PLATFORM_BTN_ADD_GLIDE, label = "+ Glide", color = { 0.20, 0.38, 0.24 } },
        { rect = Setup.PLATFORM_BTN_ADD_SWING, label = "+ Swing", color = { 0.30, 0.24, 0.42 } },
        { rect = Setup.PLATFORM_BTN_DELETE, label = "Delete", color = { 0.40, 0.18, 0.20 } },
    }
    for _, b in ipairs(addButtons) do
        local r = b.rect
        love.graphics.setColor(b.color[1], b.color[2], b.color[3], 1.0)
        love.graphics.rectangle("fill", r.x, r.y, r.w, r.h)
        love.graphics.setColor(0.70, 0.82, 0.95, 1.0)
        love.graphics.rectangle("line", r.x, r.y, r.w, r.h)
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.printf(b.label, r.x, r.y + 4, r.w, "center")
    end

    local shown = math.min(#setup.platformConfigs, 5)
    if shown == 0 then
        love.graphics.setColor(0.75, 0.82, 0.92, 0.8)
        love.graphics.print("No platforms. Add a Glide or Swing.", p.x + 12, p.y + 70)
    end
    for i = 1, shown do
        local r = platformListRect(i)
        local cfg = setup.platformConfigs[i]
        local active = (i == setup.platformSelected)
        if active then
            love.graphics.setColor(0.24, 0.30, 0.46, 1.0)
        else
            love.graphics.setColor(0.10, 0.13, 0.18, 1.0)
        end
        love.graphics.rectangle("fill", r.x, r.y, r.w, r.h)
        love.graphics.setColor(active and 0.65 or 0.35, active and 0.80 or 0.42, active and 1.0 or 0.52, 1.0)
        love.graphics.rectangle("line", r.x, r.y, r.w, r.h)
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.print(("#%d  %s"):format(i, cfg.kind == "swing" and "Swing" or "Glide"), r.x + 8, r.y)
    end
    if #setup.platformConfigs > shown then
        love.graphics.setColor(0.70, 0.78, 0.90, 0.8)
        love.graphics.print(("(+%d more; select on map)"):format(#setup.platformConfigs - shown), p.x + 12, p.y + 64 + shown * 20)
    end

    local cfg = setup:getSelectedPlatform()
    if cfg then
        local fields = Setup.PLATFORM_FIELDS[cfg.kind]
        for i, fd in ipairs(fields) do
            local r = platformFieldRect(i)
            local active = (i == setup.platformFieldIndex)
            if active then
                love.graphics.setColor(0.18, 0.30, 0.44, 0.9)
                love.graphics.rectangle("fill", r.x, r.y - 1, r.w, r.h + 2)
            end
            love.graphics.setColor(1, 1, 1, 1)
            love.graphics.print(fd.label, r.x + 6, r.y + 4)
            local value = cfg[fd.key] or fd.min
            local valueStr = (fd.decimals and fd.decimals > 0)
                and (("%." .. fd.decimals .. "f"):format(value))
                or tostring(math.floor(value + 0.5))
            love.graphics.printf(valueStr, r.x + r.w - 160, r.y + 4, 50, "right")
            local minus, plus = platformFieldButtonRects(i)
            for _, b in ipairs({ minus, plus }) do
                love.graphics.setColor(0.22, 0.28, 0.38, 1.0)
                love.graphics.rectangle("fill", b.x, b.y, b.w, b.h)
                love.graphics.setColor(0.55, 0.72, 0.95, 1.0)
                love.graphics.rectangle("line", b.x, b.y, b.w, b.h)
            end
            love.graphics.setColor(1, 1, 1, 1)
            love.graphics.printf("-", minus.x, minus.y + 3, minus.w, "center")
            love.graphics.printf("+", plus.x, plus.y + 3, plus.w, "center")
        end
    else
        love.graphics.setColor(0.70, 0.78, 0.90, 0.8)
        love.graphics.print("Select a platform to edit its values.", p.x + 12, p.y + 190)
    end

    love.graphics.setColor(0.62, 0.72, 0.85, 0.95)
    love.graphics.print("[ ] Select   +/- Field   Del Remove", p.x + 12, p.y + p.h - 20)
end

function Setup:drawWorld(tilemap, showFullDebug, platforms)
    local ts = tilemap.tileSize

    -- Subtle placement grid during setup
    love.graphics.setColor(1, 1, 1, 0.04)
    for c = 1, tilemap.cols do
        local gx = (c - 1) * ts
        love.graphics.line(gx, ts, gx, tilemap.height - ts)
    end
    for r = 2, tilemap.rows - 1 do
        local gy = (r - 1) * ts
        love.graphics.line(ts, gy, tilemap.width - ts, gy)
    end

    -- Hazard previews in setup mode
    local previewHazards = Hazards.new(self.hazardConfigs)
    previewHazards:draw()
    if self.tool == "hazards" then
        for i, cfg in ipairs(self.hazardConfigs) do
            if i == self.hazardSelected then
                local x0 = cfg.x - cfg.w * 0.5
                local y0 = cfg.y - cfg.h * 0.5
                love.graphics.setColor(1.0, 0.95, 0.35, 1.0)
                love.graphics.rectangle("line", x0 - 3, y0 - 3, cfg.w + 6, cfg.h + 6)
                if cfg.kind == "bounce" then
                    local ang = math.rad(cfg.angle or 270)
                    local hx = cfg.x + math.cos(ang) * 32
                    local hy = cfg.y + math.sin(ang) * 32
                    love.graphics.setColor(1.0, 0.92, 0.45, 1.0)
                    love.graphics.circle("fill", hx, hy, 5)
                    love.graphics.setColor(0.1, 0.08, 0.04, 1.0)
                    love.graphics.circle("line", hx, hy, 5)
                end
            end
        end
    end

    -- Decoration previews in setup mode (drawn at world positions)
    local previewDecor = Decor.new(self.decorConfigs)
    previewDecor:drawAll()
    if self.tool == "decor" then
        for i, d in ipairs(self.decorConfigs) do
            if i == self.decorSelected then
                local hw, hh = Decor.bounds(d.kind, d.scale)
                love.graphics.setColor(1.0, 0.95, 0.35, 1.0)
                love.graphics.rectangle("line", d.x - hw - 3, d.y - hh - 3, hw * 2 + 6, hh * 2 + 6)
            end
        end
    end

    local mx, my = love.mouse.getPosition()
    local wx, wy = mx + self.camX, my + self.camY
    if self.tool == "actors" and my >= 32 and my < 704 then
        -- Hover preview ghost on empty open/step tile
        local tx, ty = tilemap:worldToTile(wx, wy)
        local def = Archetypes.get(self.brushIndex)
        if Setup.canPlaceAt(def.id, tx, ty, tilemap) then
            local hovered = self:findSpawnAtTile(tx, ty)
            if not hovered and not self.dragging then
                local gx, gy = Setup.getWorldPos(def.id, tx, ty, tilemap)
                love.graphics.setColor(def.enemyColor[1], def.enemyColor[2], def.enemyColor[3], 0.35)
                if def.movement == "fly" then
                    love.graphics.circle("fill", gx, gy, def.size * 0.5)
                else
                    love.graphics.rectangle("fill", gx - def.size * 0.5, gy - def.size * 0.5, def.size, def.size)
                end
                love.graphics.setColor(1, 1, 1, 0.45)
                love.graphics.rectangle("line", (tx - 1) * ts, (ty - 1) * ts, ts, ts)
            end
        end
    elseif self.tool == "tiles" and my >= 32 and my < 704 then
        local tx, ty = tilemap:worldToTile(wx, wy)
        love.graphics.setColor(0.95, 0.85, 0.35, 0.85)
        love.graphics.rectangle("line", (tx - 1) * ts, (ty - 1) * ts, ts, ts)
    end

    -- Draw Player Spawn Marker
    do
        local pDef = Archetypes.get(self.playerSpawn.archetype)
        local px, py = Setup.getWorldPos(pDef.id, self.playerSpawn.tx, self.playerSpawn.ty, tilemap)
        drawSpawnMarker(pDef, px, py, true, self.selected == "player", "PLAYER")
    end

    -- Draw Enemy Spawn Markers
    for i, sp in ipairs(self.enemySpawns) do
        local def = Archetypes.get(sp.archetype)
        local ex, ey = Setup.getWorldPos(def.id, sp.tx, sp.ty, tilemap)
        local tag = ("#%d [%s]"):format(i, def.key)
        drawSpawnMarker(def, ex, ey, false, self.selected == i, tag)
    end

    -- Platform editing handles
    if self.tool == "platforms" and platforms then
        for i, p in ipairs(platforms.list) do
            local selected = (i == self.platformSelected)
            local x0 = p.x - p.halfW
            local y0 = p.y - p.halfH
            if selected then
                love.graphics.setColor(1.0, 0.85, 0.35, 1.0)
                love.graphics.rectangle("line", x0 - 4, y0 - 4, p.w + 8, p.h + 8)
            else
                love.graphics.setColor(1, 1, 1, 0.35)
                love.graphics.rectangle("line", x0, y0, p.w, p.h)
            end

            if p.kind == "glide" then
                local function handle(hx, hy, active)
                    love.graphics.setColor(active and 1.0 or 0.95, active and 0.6 or 0.75, 0.25, 1.0)
                    love.graphics.rectangle("fill", hx - 4, hy - 4, 8, 8)
                    love.graphics.setColor(0.1, 0.08, 0.04, 1.0)
                    love.graphics.rectangle("line", hx - 4, hy - 4, 8, 8)
                end
                handle(p.x1, p.y1, selected)
                handle(p.x2, p.y2, selected)
            else
                love.graphics.setColor(selected and 1.0 or 0.85, selected and 0.75 or 0.6, 1.0, 1.0)
                love.graphics.circle("fill", p.pivotX, p.pivotY, 6)
                love.graphics.setColor(0.1, 0.06, 0.16, 1.0)
                love.graphics.circle("line", p.pivotX, p.pivotY, 6)
            end

            love.graphics.setColor(1, 1, 1, selected and 0.95 or 0.55)
            love.graphics.print(("#%d"):format(i), x0, y0 - 14)
        end
    end

end

local function drawDecorPanel(setup)
    local p = Setup.DECOR_PANEL
    love.graphics.setColor(0.06, 0.08, 0.12, 0.93)
    love.graphics.rectangle("fill", p.x, p.y, p.w, p.h)
    love.graphics.setColor(0.62, 0.82, 0.58, 0.9)
    love.graphics.rectangle("line", p.x, p.y, p.w, p.h)
    love.graphics.setColor(0.92, 0.96, 1.0, 1.0)
    love.graphics.print(("DECORATIONS (%d)"):format(#setup.decorConfigs), p.x + 12, p.y + 9)

    local addButtons = {
        { rect = Setup.DECOR_BTN_ADD_HILL, label = "+ Hill", kind = "hill" },
        { rect = Setup.DECOR_BTN_ADD_TREE, label = "+ Tree", kind = "tree" },
        { rect = Setup.DECOR_BTN_ADD_STAR, label = "+ Star", kind = "star" },
    }
    for _, b in ipairs(addButtons) do
        local r = b.rect
        local active = (setup.decorBrushKind == b.kind)
        love.graphics.setColor(active and 0.22 or 0.14, active and 0.38 or 0.24, active and 0.26 or 0.20, 1.0)
        love.graphics.rectangle("fill", r.x, r.y, r.w, r.h)
        love.graphics.setColor(active and 0.62 or 0.38, active and 0.90 or 0.60, active and 0.60 or 0.42, 1.0)
        love.graphics.rectangle("line", r.x, r.y, r.w, r.h)
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.printf(b.label, r.x, r.y + 4, r.w, "center")
    end

    local delR = Setup.DECOR_BTN_DELETE
    love.graphics.setColor(0.40, 0.18, 0.20, 1.0)
    love.graphics.rectangle("fill", delR.x, delR.y, delR.w, delR.h)
    love.graphics.setColor(0.90, 0.45, 0.45, 1.0)
    love.graphics.rectangle("line", delR.x, delR.y, delR.w, delR.h)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.printf("Delete", delR.x, delR.y + 4, delR.w, "center")

    local layerButtons = {
        { rect = Setup.DECOR_BTN_LAYER_BG, layer = "background", label = "Background" },
        { rect = Setup.DECOR_BTN_LAYER_MG, layer = "midground", label = "Midground" },
        { rect = Setup.DECOR_BTN_LAYER_FG, layer = "foreground", label = "Foreground" },
    }
    for _, b in ipairs(layerButtons) do
        local r = b.rect
        local active = (setup.decorLayer == b.layer)
        love.graphics.setColor(active and 0.22 or 0.10, active and 0.34 or 0.13, active and 0.48 or 0.18, 1.0)
        love.graphics.rectangle("fill", r.x, r.y, r.w, r.h)
        love.graphics.setColor(active and 0.60 or 0.34, active and 0.85 or 0.44, active and 1.0 or 0.56, 1.0)
        love.graphics.rectangle("line", r.x, r.y, r.w, r.h)
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.printf(b.label, r.x, r.y + 4, r.w, "center")
    end

    local shown = math.min(#setup.decorConfigs, 8)
    if shown == 0 then
        love.graphics.setColor(0.70, 0.78, 0.90, 0.8)
        love.graphics.print("No decorations. Add a Hill, Tree or Star.", p.x + 12, p.y + 96)
    end
    for i = 1, shown do
        local r = decorListRect(i)
        local d = setup.decorConfigs[i]
        local active = (i == setup.decorSelected)
        love.graphics.setColor(active and 0.22 or 0.10, active and 0.34 or 0.13, active and 0.26 or 0.18, 0.95)
        love.graphics.rectangle("fill", r.x, r.y, r.w, r.h)
        love.graphics.setColor(active and 0.62 or 0.35, active and 0.88 or 0.48, active and 0.66 or 0.56, 0.95)
        love.graphics.rectangle("line", r.x, r.y, r.w, r.h)
        love.graphics.setColor(1, 1, 1, 1)
        local label = ("#%d %s [%s]"):format(i, Decor.KIND_LABELS[d.kind], Decor.LAYER_LABELS[d.layer])
        love.graphics.print(label, r.x + 6, r.y + 2)
        local xR = { x = r.x + r.w - 26, y = r.y, w = 22, h = r.h }
        love.graphics.setColor(0.55, 0.20, 0.20, 1.0)
        love.graphics.rectangle("fill", xR.x, xR.y, xR.w, xR.h)
        love.graphics.setColor(1.0, 0.85, 0.85, 1.0)
        love.graphics.printf("X", xR.x, xR.y + 1, xR.w, "center")
    end
    if #setup.decorConfigs > shown then
        love.graphics.setColor(0.70, 0.78, 0.90, 0.8)
        love.graphics.print(("(+%d more)"):format(#setup.decorConfigs - shown), p.x + 12, decorListRect(shown).y + 20)
    end

    love.graphics.setColor(0.62, 0.72, 0.85, 0.95)
    love.graphics.print("[ ] Select  +/- Scale  Del Remove  1/2/3 Layer", p.x + 10, p.y + p.h - 20)
end

function Setup:drawUI(tilemap, showFullDebug, platforms)
    -- Tool bar
    local tools = {
        { id = "actors", rect = Setup.BTN_ACTORS, label = "[A] Actors" },
        { id = "tiles", rect = Setup.BTN_TILES, label = "[T] Tiles" },
        { id = "platforms", rect = Setup.BTN_PLATFORMS, label = "[P] Platforms" },
        { id = "hazards", rect = Setup.BTN_HAZARDS, label = "[H] Hazards" },
        { id = "decor", rect = Setup.BTN_DECOR, label = "[G] Decor" },
    }
    for _, tool in ipairs(tools) do
        local r = tool.rect
        local active = (self.tool == tool.id)
        if active then
            love.graphics.setColor(0.20, 0.42, 0.60, 0.96)
        else
            love.graphics.setColor(0.11, 0.14, 0.19, 0.90)
        end
        love.graphics.rectangle("fill", r.x, r.y, r.w, r.h)
        love.graphics.setColor(active and 0.55 or 0.32, active and 0.85 or 0.40, active and 1.0 or 0.50, 1.0)
        love.graphics.rectangle("line", r.x, r.y, r.w, r.h)
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.printf(tool.label, r.x, r.y + 4, r.w, "center")
    end

    local extendButtons = {
        { rect = Setup.BTN_ADD_COLS, label = "+ Cols" },
        { rect = Setup.BTN_ADD_ROWS, label = "+ Rows" },
    }
    for _, b in ipairs(extendButtons) do
        local r = b.rect
        love.graphics.setColor(0.16, 0.28, 0.22, 0.94)
        love.graphics.rectangle("fill", r.x, r.y, r.w, r.h)
        love.graphics.setColor(0.42, 0.82, 0.58, 0.95)
        love.graphics.rectangle("line", r.x, r.y, r.w, r.h)
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.printf(b.label, r.x, r.y + 4, r.w, "center")
    end

    -- Top Setup Bar (0..32)
    love.graphics.setColor(0.06, 0.07, 0.10, 0.92)
    love.graphics.rectangle("fill", 8, 4, 868, 24)

    local targetLabel
    if self.tool == "tiles" then
        local tid = self:currentTileId()
        local tdef = Tilemap.TILES[tid]
        targetLabel = ("Tile [%s] %s"):format(Tilemap.TILE_TO_CHAR[tid] or "?", tdef and tdef.name or "?")
    elseif self.tool == "platforms" then
        local cfg = self:getSelectedPlatform()
        if cfg then
            targetLabel = ("Platform #%d %s"):format(self.platformSelected, cfg.kind)
        else
            targetLabel = ("Platforms (%d)"):format(#self.platformConfigs)
        end
    elseif self.tool == "decor" then
        local d = self:getSelectedDecor()
        if d then
            targetLabel = ("Decor #%d %s [%s]"):format(
                self.decorSelected,
                Decor.KIND_LABELS[d.kind],
                Decor.LAYER_LABELS[d.layer]
            )
        else
            targetLabel = ("Decorations (%d)"):format(#self.decorConfigs)
        end
    elseif self.selected == "player" then
        targetLabel = "PLAYER"
    elseif type(self.selected) == "number" and self.enemySpawns[self.selected] then
        local d = Archetypes.get(self.enemySpawns[self.selected].archetype)
        targetLabel = ("Enemy #%d %s"):format(self.selected, d.name)
    else
        local d = Archetypes.get(self.brushIndex)
        targetLabel = ("Brush [%s] %s"):format(d.key, d.name)
    end

    local hint
    if self.tool == "tiles" then
        hint = "L-Paint  R-Erase  [ ] Tile"
    elseif self.tool == "platforms" then
        hint = "L-Drag Handles  [ ] Select  +/- Field"
    elseif self.tool == "decor" then
        hint = "L-Place/Drag  R-Remove  [ ] Select  1/2/3 Layer"
    else
        hint = "L-Drag Move  R-Click Remove"
    end

    love.graphics.setColor(0.92, 0.96, 1.0, 1.0)
    local topText = ("SETUP %d  |  %s  |  %s  |  [M] Menu  Nav:%s"):format(
        #self.enemySpawns,
        targetLabel,
        hint,
        showFullDebug and "ON" or "OFF"
    )
    love.graphics.print(topText, 14, 9)

    -- Clear [X] button
    love.graphics.setColor(0.32, 0.15, 0.16, 1.0)
    love.graphics.rectangle("fill", Setup.BTN_CLEAR.x, Setup.BTN_CLEAR.y, Setup.BTN_CLEAR.w, Setup.BTN_CLEAR.h)
    love.graphics.setColor(0.90, 0.45, 0.45, 1.0)
    love.graphics.rectangle("line", Setup.BTN_CLEAR.x, Setup.BTN_CLEAR.y, Setup.BTN_CLEAR.w, Setup.BTN_CLEAR.h)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.printf("[X] Clear", Setup.BTN_CLEAR.x, Setup.BTN_CLEAR.y + 5, Setup.BTN_CLEAR.w, "center")

    -- Defaults [D] button
    love.graphics.setColor(0.16, 0.22, 0.30, 1.0)
    love.graphics.rectangle("fill", Setup.BTN_DEFAULT.x, Setup.BTN_DEFAULT.y, Setup.BTN_DEFAULT.w, Setup.BTN_DEFAULT.h)
    love.graphics.setColor(0.48, 0.68, 0.90, 1.0)
    love.graphics.rectangle("line", Setup.BTN_DEFAULT.x, Setup.BTN_DEFAULT.y, Setup.BTN_DEFAULT.w, Setup.BTN_DEFAULT.h)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.printf("[D] Default", Setup.BTN_DEFAULT.x, Setup.BTN_DEFAULT.y + 5, Setup.BTN_DEFAULT.w, "center")

    -- Save [S] button
    love.graphics.setColor(0.16, 0.28, 0.20, 1.0)
    love.graphics.rectangle("fill", Setup.BTN_SAVE.x, Setup.BTN_SAVE.y, Setup.BTN_SAVE.w, Setup.BTN_SAVE.h)
    love.graphics.setColor(0.40, 0.85, 0.58, 1.0)
    love.graphics.rectangle("line", Setup.BTN_SAVE.x, Setup.BTN_SAVE.y, Setup.BTN_SAVE.w, Setup.BTN_SAVE.h)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.printf("[S] Save", Setup.BTN_SAVE.x, Setup.BTN_SAVE.y + 5, Setup.BTN_SAVE.w, "center")

    -- START button
    love.graphics.setColor(0.14, 0.52, 0.28, 1.0)
    love.graphics.rectangle("fill", Setup.BTN_START.x, Setup.BTN_START.y, Setup.BTN_START.w, Setup.BTN_START.h)
    love.graphics.setColor(0.38, 0.95, 0.58, 1.0)
    love.graphics.rectangle("line", Setup.BTN_START.x, Setup.BTN_START.y, Setup.BTN_START.w, Setup.BTN_START.h)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.printf("[Enter] START", Setup.BTN_START.x, Setup.BTN_START.y + 5, Setup.BTN_START.w, "center")

    -- Tool-specific panel
    if self.tool == "actors" then
    local sel = self:getSelectedSpawn()
    if sel then
        local p = Setup.STAT_PANEL
        love.graphics.setColor(0.06, 0.08, 0.12, 0.90)
        love.graphics.rectangle("fill", p.x, p.y, p.w, p.h)
        love.graphics.setColor(0.42, 0.62, 0.85, 0.9)
        love.graphics.rectangle("line", p.x, p.y, p.w, p.h)

        local title
        if self.selected == "player" then
            title = "PLAYER STATS"
        else
            title = ("ENEMY #%d STATS"):format(self.selected)
        end
        love.graphics.setColor(0.92, 0.96, 1.0, 1.0)
        love.graphics.print(title, p.x + 12, p.y + 9)

        for i, sd in ipairs(Setup.STATS) do
            local r = statRowRect(i)
            local active = (i == self.statIndex)
            if active then
                love.graphics.setColor(0.18, 0.30, 0.44, 0.9)
                love.graphics.rectangle("fill", r.x, r.y - 1, r.w, r.h + 2)
            end

            love.graphics.setColor(active and 1.0 or 0.82, active and 1.0 or 0.86, active and 1.0 or 0.92, 1.0)
            love.graphics.print(sd.label, r.x + 6, r.y + 5)

            local value = (sel.stats and sel.stats[sd.key]) or 0
            local valueStr = (sd.decimals and sd.decimals > 0)
                and (("%." .. sd.decimals .. "f"):format(value))
                or tostring(math.floor(value + 0.5))
            love.graphics.printf(valueStr, r.x + r.w - 160, r.y + 5, 50, "right")

            local minus, plus = statButtonRects(i)
            for _, b in ipairs({ minus, plus }) do
                love.graphics.setColor(0.22, 0.28, 0.38, 1.0)
                love.graphics.rectangle("fill", b.x, b.y, b.w, b.h)
                love.graphics.setColor(0.55, 0.72, 0.95, 1.0)
                love.graphics.rectangle("line", b.x, b.y, b.w, b.h)
            end
            love.graphics.setColor(1, 1, 1, 1)
            love.graphics.printf("-", minus.x, minus.y + 4, minus.w, "center")
            love.graphics.printf("+", plus.x, plus.y + 4, plus.w, "center")
        end

        love.graphics.setColor(0.62, 0.72, 0.85, 0.95)
        love.graphics.print("[ ] Stat   -/= Adjust   [S] Save", p.x + 12, p.y + p.h - 20)
    elseif self.selected == nil then
        love.graphics.setColor(0.75, 0.82, 0.92, 0.75)
        love.graphics.print("Select the player or an enemy to edit its stats", 892, 312)
    end
    elseif self.tool == "tiles" then
        drawTilePalette(self)
    elseif self.tool == "platforms" then
        drawPlatformPanel(self, platforms)
    elseif self.tool == "hazards" then
        love.graphics.setColor(0.12, 0.12, 0.18, 0.95)
        love.graphics.rectangle("fill", Setup.HAZARD_PANEL.x, Setup.HAZARD_PANEL.y, Setup.HAZARD_PANEL.w, Setup.HAZARD_PANEL.h)
        love.graphics.setColor(0.42, 0.62, 0.85, 0.9)
        love.graphics.rectangle("line", Setup.HAZARD_PANEL.x, Setup.HAZARD_PANEL.y, Setup.HAZARD_PANEL.w, Setup.HAZARD_PANEL.h)
        love.graphics.setColor(0.92, 0.96, 1.0, 1.0)
        love.graphics.print("HAZARDS", Setup.HAZARD_PANEL.x + 12, Setup.HAZARD_PANEL.y + 9)

        local addButtons = {
            { rect = Setup.HAZARD_BTN_ADD_BOUNCE, label = "Bounce", kind = "bounce" },
            { rect = Setup.HAZARD_BTN_ADD_SPIKE, label = "Spike", kind = "spike" },
            { rect = Setup.HAZARD_BTN_ADD_WATER, label = "Water", kind = "water" },
        }
        for _, b in ipairs(addButtons) do
            love.graphics.setColor(0.20, 0.34, 0.52, 1.0)
            love.graphics.rectangle("fill", b.rect.x, b.rect.y, b.rect.w, b.rect.h)
            love.graphics.setColor(0.55, 0.78, 1.0, 1.0)
            love.graphics.rectangle("line", b.rect.x, b.rect.y, b.rect.w, b.rect.h)
            love.graphics.setColor(1, 1, 1, 1)
            love.graphics.printf("+" .. b.label, b.rect.x, b.rect.y + 4, b.rect.w, "center")
        end
        love.graphics.setColor(0.42, 0.16, 0.16, 1.0)
        love.graphics.rectangle("fill", Setup.HAZARD_BTN_DELETE.x, Setup.HAZARD_BTN_DELETE.y, Setup.HAZARD_BTN_DELETE.w, Setup.HAZARD_BTN_DELETE.h)
        love.graphics.setColor(0.90, 0.45, 0.45, 1.0)
        love.graphics.rectangle("line", Setup.HAZARD_BTN_DELETE.x, Setup.HAZARD_BTN_DELETE.y, Setup.HAZARD_BTN_DELETE.w, Setup.HAZARD_BTN_DELETE.h)
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.printf("Delete", Setup.HAZARD_BTN_DELETE.x, Setup.HAZARD_BTN_DELETE.y + 4, Setup.HAZARD_BTN_DELETE.w, "center")

        local shown = math.min(#self.hazardConfigs, 6)
        if shown == 0 then
            love.graphics.setColor(0.70, 0.78, 0.90, 0.8)
            love.graphics.print("No hazards yet. Add one above.", Setup.HAZARD_PANEL.x + 12, Setup.HAZARD_PANEL.y + 64)
        end
        for i = 1, shown do
            local r = hazardListRect(i)
            local cfg = self.hazardConfigs[i]
            local active = (i == self.hazardSelected)
            if active then
                love.graphics.setColor(0.22, 0.38, 0.56, 0.95)
            else
                love.graphics.setColor(0.10, 0.13, 0.18, 0.95)
            end
            love.graphics.rectangle("fill", r.x, r.y, r.w, r.h)
            love.graphics.setColor(active and 0.80 or 0.35, active and 0.95 or 0.48, 1.0, 0.95)
            love.graphics.rectangle("line", r.x, r.y, r.w, r.h)
            love.graphics.setColor(1.0, 1.0, 1.0, 1.0)
            local label = ("#%d %s  w=%d h=%d"):format(i, hazardLabel(cfg.kind), math.floor(cfg.w + 0.5), math.floor(cfg.h + 0.5))
            love.graphics.print(label, r.x + 6, r.y + 3)
            local delR = { x = r.x + r.w - 26, y = r.y, w = 22, h = r.h }
            love.graphics.setColor(0.55, 0.20, 0.20, 1.0)
            love.graphics.rectangle("fill", delR.x, delR.y, delR.w, delR.h)
            love.graphics.setColor(1.0, 0.85, 0.85, 1.0)
            love.graphics.printf("X", delR.x, delR.y + 2, delR.w, "center")
        end

        local cfg = self:getSelectedHazard()
        if cfg then
            local fields = Setup.HAZARD_FIELDS[cfg.kind]
            for i, fd in ipairs(fields) do
                local r = hazardFieldRect(i)
                local active = (i == self.hazardFieldIndex)
                if active then
                    love.graphics.setColor(0.18, 0.30, 0.44, 0.9)
                    love.graphics.rectangle("fill", r.x, r.y - 1, r.w, r.h + 2)
                end
                love.graphics.setColor(active and 1.0 or 0.82, active and 1.0 or 0.86, active and 1.0 or 0.92, 1.0)
                love.graphics.print(fd.label, r.x + 6, r.y + 4)
                local value = cfg[fd.key] or fd.min
                local valueStr = (fd.decimals and fd.decimals > 0)
                    and (("%." .. fd.decimals .. "f"):format(value))
                    or tostring(math.floor(value + 0.5))
                love.graphics.printf(valueStr, r.x + r.w - 160, r.y + 4, 50, "right")
                local minus, plus = hazardFieldButtonRects(i)
                for _, b in ipairs({ minus, plus }) do
                    love.graphics.setColor(0.22, 0.28, 0.38, 1.0)
                    love.graphics.rectangle("fill", b.x, b.y, b.w, b.h)
                    love.graphics.setColor(0.55, 0.72, 0.95, 1.0)
                    love.graphics.rectangle("line", b.x, b.y, b.w, b.h)
                end
                love.graphics.setColor(1, 1, 1, 1)
                love.graphics.printf("-", minus.x, minus.y + 3, minus.w, "center")
                love.graphics.printf("+", plus.x, plus.y + 3, plus.w, "center")
            end
        else
            love.graphics.setColor(0.70, 0.78, 0.90, 0.8)
            love.graphics.print("Select a hazard to edit its values.", Setup.HAZARD_PANEL.x + 12, Setup.HAZARD_PANEL.y + 186)
        end

        love.graphics.setColor(0.62, 0.72, 0.85, 0.95)
        love.graphics.print("[ ] Select  +/- Field  Del Remove  Drag: Move/Aim", Setup.HAZARD_PANEL.x + 10, Setup.HAZARD_PANEL.y + Setup.HAZARD_PANEL.h - 20)
    elseif self.tool == "decor" then
        drawDecorPanel(self)
    end

    -- Save-name prompt / status
    if self.savePrompt then
        local bw, bh = 420, 96
        local bx, by = (1280 - bw) * 0.5, (720 - bh) * 0.5
        love.graphics.setColor(0.05, 0.06, 0.09, 0.95)
        love.graphics.rectangle("fill", bx, by, bw, bh)
        love.graphics.setColor(0.45, 0.70, 1.0, 1.0)
        love.graphics.rectangle("line", bx, by, bw, bh)
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.print("Save level as:", bx + 16, by + 14)
        love.graphics.setColor(0.35, 0.95, 1.0, 1.0)
        love.graphics.print(self.saveName .. "_", bx + 16, by + 40)
        love.graphics.setColor(0.70, 0.78, 0.90, 1.0)
        love.graphics.print("[Enter] Save    [Esc] Cancel", bx + 16, by + 68)
    elseif self.saveFlash > 0 and self.saveMessage then
        love.graphics.setColor(0.05, 0.08, 0.06, 0.90)
        love.graphics.rectangle("fill", 470, 40, 340, 28)
        love.graphics.setColor(0.45, 0.95, 0.6, 1.0)
        love.graphics.printf(self.saveMessage, 470, 46, 340, "center")
    end


    -- Bottom Archetype Bar (highlights active selection/brush type)
    if self.tool == "actors" then
    local activeIdx = self:getActiveArchetypeIndex()
    local slotW = 1280 / #Archetypes.LIST
    for i, def in ipairs(Archetypes.LIST) do
        local x = (i - 1) * slotW
        local selected = (i == activeIdx)
        if selected then
            love.graphics.setColor(0.58, 0.34, 0.18, 1.0)
        else
            love.graphics.setColor(0.11, 0.13, 0.17, 1.0)
        end
        love.graphics.rectangle("fill", x + 1, 705, slotW - 2, 14)
        love.graphics.setColor(selected and 1.0 or 0.35, selected and 0.80 or 0.40, selected and 0.35 or 0.48, 1.0)
        love.graphics.rectangle("line", x + 1, 705, slotW - 2, 14)

        love.graphics.setColor(selected and 1.0 or 0.78, selected and 1.0 or 0.82, selected and 1.0 or 0.88, 1.0)
        love.graphics.print(("[%s] %s"):format(def.key, def.name), x + 6, 705)
    end
    end
end

function Setup:draw(tilemap, showFullDebug, platforms)
    self:drawWorld(tilemap, showFullDebug, platforms)
    self:drawUI(tilemap, showFullDebug, platforms)
end

return Setup
