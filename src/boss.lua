-- Turns an ordinary enemy into a boss. Shared rules live in src/bosses/base.lua,
-- each fight in src/bosses/<id>.lua, and all tuning in data/bosses.lua.
local Collision = require("src.collision")
local Tilemap = require("src.tilemap")

local Boss = {}

Boss.DEFS = require("data.bosses")
local KINDS = {}
for id in pairs(Boss.DEFS) do
    KINDS[id] = require("src.bosses." .. id)
end

-- Shared by main.lua and src/sim.lua.
-- cfg = { id, areas = { { tx1, tx2 }, ... }, lair = tx, holes = { { tx, channel }, ... } }
-- (tile columns; holes are only used by the Burrower)
function Boss.attach(enemy, cfg, tilemap)
    local def = cfg and Boss.DEFS[cfg.id]
    if not def then
        return false
    end
    enemy.y = enemy.y + enemy.halfH - def.size * 0.5
    enemy.size = def.size
    enemy.halfW = def.size * 0.5
    enemy.halfH = def.size * 0.5
    enemy.movement.airAccel = 3000
    enemy.guard = true
    enemy.gripsBone = true   -- hits do not shake the bone loose (src/objective.lua)
    enemy.netProof = true    -- rips through nets until worn out (src/hazards.lua)
    enemy.passThrough = true -- never shoves or pins the player (src/collision.lua)
    Collision.clampToTilemap(enemy, tilemap)

    local ts = Tilemap.TILE_SIZE
    local self = setmetatable({}, KINDS[cfg.id])
    self.id = cfg.id
    self.enemy = enemy
    self.def = def
    self.areas = {}
    for i, a in ipairs(cfg.areas) do
        self.areas[i] = { x1 = (a.tx1 - 1) * ts, x2 = a.tx2 * ts }
    end
    self.lairX = (cfg.lair - 0.5) * ts
    self.holes = {}
    for i, h in ipairs(cfg.holes or {}) do
        self.holes[i] = { x = (h.tx - 0.5) * ts, channel = h.channel }
    end
    self.round = 1
    self.puff = def.rounds[1].puff
    self.enraged = false
    self.dir = -1
    self.crashes = 0
    self.waves = {}
    self.rocks = {}
    self.bag = {}
    self:setState("PROWL")
    if self.onAttach then
        self:onAttach(tilemap)
    end
    enemy.ai = self
    enemy.boss = self
    return true
end

return Boss
