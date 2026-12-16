local Decor = {}
Decor.__index = Decor

-- Decoration layers. Both background and midground render behind the level,
-- foreground renders in front of it. The parallax factor controls how fast a
-- layer scrolls relative to the camera (1.0 == locked to the world).
Decor.LAYERS = { "background", "midground", "foreground" }
Decor.LAYER_LABELS = {
    background = "Background",
    midground = "Midground",
    foreground = "Foreground",
}
Decor.PARALLAX = {
    background = 0.25,
    midground = 1.0,
    foreground = 1.35,
}

Decor.KINDS = { "hill", "tree", "star" }
Decor.KIND_LABELS = {
    hill = "Hill",
    tree = "Tree",
    star = "Star",
}

-- Atmospheric tint per layer so distant objects read as further away.
local LAYER_TINT = {
    background = { 0.55, 0.66, 0.90, 0.90 },
    midground  = { 0.82, 0.90, 1.00, 0.97 },
    foreground = { 1.00, 1.00, 1.00, 1.00 },
}

-- Uniform bounding half-extents per kind (at scale 1). Used for hit testing
-- and the editor selection box.
local KIND_BOUNDS = {
    hill = { hw = 90, hh = 55 },
    tree = { hw = 58, hh = 82 },
    star = { hw = 28, hh = 28 },
}

local function clamp(value, lo, hi)
    if value < lo then return lo end
    if value > hi then return hi end
    return value
end

local function numberOr(value, fallback)
    if type(value) == "number" then return value end
    return fallback
end

local function validLayer(layer)
    return layer == "background" or layer == "midground" or layer == "foreground"
end

local function validKind(kind)
    return kind == "hill" or kind == "tree" or kind == "star"
end

function Decor.bounds(kind, scale)
    local b = KIND_BOUNDS[kind] or KIND_BOUNDS.tree
    scale = scale or 1
    return b.hw * scale, b.hh * scale
end

function Decor.normalizeConfig(cfg, worldW, worldH)
    if type(cfg) ~= "table" then
        return nil
    end
    worldW = worldW or 8192
    worldH = worldH or 8192
    local kind = validKind(cfg.kind) and cfg.kind or "tree"
    local layer = validLayer(cfg.layer) and cfg.layer or "midground"
    return {
        kind = kind,
        layer = layer,
        x = clamp(numberOr(cfg.x, worldW * 0.5), 0, worldW),
        y = clamp(numberOr(cfg.y, worldH * 0.5), 0, worldH),
        scale = clamp(numberOr(cfg.scale, 1), 0.2, 5),
        flip = cfg.flip == true,
    }
end

function Decor.normalizeList(list, worldW, worldH)
    local out = {}
    for _, cfg in ipairs(list or {}) do
        local norm = Decor.normalizeConfig(cfg, worldW, worldH)
        if norm then
            out[#out + 1] = norm
        end
    end
    return out
end

function Decor.defaultConfigs()
    return {
        { kind = "hill", layer = "background", x = 180,  y = 620, scale = 1.8 },
        { kind = "hill", layer = "background", x = 760,  y = 650, scale = 2.4 },
        { kind = "hill", layer = "background", x = 1130, y = 610, scale = 1.6 },
        { kind = "star", layer = "background", x = 300,  y = 90,  scale = 0.8 },
        { kind = "star", layer = "background", x = 620,  y = 60,  scale = 0.6 },
        { kind = "star", layer = "background", x = 980,  y = 120, scale = 0.9 },
        { kind = "tree", layer = "midground",  x = 120,  y = 610, scale = 1.0 },
        { kind = "tree", layer = "midground",  x = 1170, y = 630, scale = 1.2 },
        { kind = "tree", layer = "foreground", x = 60,   y = 700, scale = 1.4 },
    }
end

local function drawHill(x, y, s, tint)
    local hw, hh = 90 * s, 55 * s
    love.graphics.setColor(0.16 * tint[1], 0.36 * tint[2], 0.24 * tint[3], tint[4])
    love.graphics.ellipse("fill", x, y + hh * 0.35, hw, hh * 0.65)
    love.graphics.setColor(0.24 * tint[1], 0.48 * tint[2], 0.32 * tint[3], tint[4])
    love.graphics.ellipse("fill", x - hw * 0.28, y + hh * 0.02, hw * 0.52, hh * 0.45)
end

local function drawTree(x, y, s, tint)
    local hw, hh = 58 * s, 82 * s
    local trunkW = hw * 0.34
    local rootY = y + hh
    local trunkTop = y - hh * 0.15
    love.graphics.setColor(0.30 * tint[1], 0.20 * tint[2], 0.12 * tint[3], tint[4])
    love.graphics.rectangle("fill", x - trunkW * 0.5, trunkTop, trunkW, rootY - trunkTop)

    local cx, cy = x, y - hh * 0.20
    local r = hw * 0.78
    love.graphics.setColor(0.13 * tint[1], 0.38 * tint[2], 0.20 * tint[3], tint[4])
    love.graphics.circle("fill", cx - hw * 0.42, cy + hh * 0.16, r * 0.70)
    love.graphics.circle("fill", cx + hw * 0.42, cy + hh * 0.16, r * 0.70)
    love.graphics.setColor(0.18 * tint[1], 0.50 * tint[2], 0.28 * tint[3], tint[4])
    love.graphics.circle("fill", cx, cy, r)
    love.graphics.setColor(0.25 * tint[1], 0.62 * tint[2], 0.35 * tint[3], tint[4])
    love.graphics.circle("fill", cx - r * 0.25, cy - r * 0.28, r * 0.50)
end

local function drawStar(x, y, s, tint)
    local outer = 28 * s
    local inner = outer * 0.45
    local pts = {}
    for i = 0, 9 do
        local ang = -math.pi * 0.5 + i * math.pi / 5
        local rad = (i % 2 == 0) and outer or inner
        pts[#pts + 1] = x + math.cos(ang) * rad
        pts[#pts + 1] = y + math.sin(ang) * rad
    end
    love.graphics.setColor(1.00 * tint[1], 0.90 * tint[2], 0.45 * tint[3], tint[4])
    love.graphics.polygon("fill", pts)
    love.graphics.setColor(1.00 * tint[1], 0.98 * tint[2], 0.78 * tint[3], tint[4])
    love.graphics.polygon("line", pts)
end

local DRAW = {
    hill = drawHill,
    tree = drawTree,
    star = drawStar,
}

function Decor.new(configs, worldW, worldH)
    local self = setmetatable({}, Decor)
    self.list = Decor.normalizeList(configs or {}, worldW, worldH)
    return self
end

function Decor:setConfigs(configs, worldW, worldH)
    self.list = Decor.normalizeList(configs or {}, worldW, worldH)
end

function Decor:drawAll()
    for _, d in ipairs(self.list) do
        local tint = LAYER_TINT[d.layer] or LAYER_TINT.midground
        local fn = DRAW[d.kind]
        if fn then
            fn(d.x, d.y, d.scale, tint)
        end
    end
end

-- Draw a single parallax layer in screen space.
function Decor:drawLayer(layer, camX, camY)
    local p = Decor.PARALLAX[layer] or 1
    local tint = LAYER_TINT[layer] or LAYER_TINT.midground
    love.graphics.push()
    love.graphics.translate(-camX * p, -camY * p)
    for _, d in ipairs(self.list) do
        if d.layer == layer then
            local fn = DRAW[d.kind]
            if fn then
                fn(d.x, d.y, d.scale, tint)
            end
        end
    end
    love.graphics.pop()
end

return Decor
