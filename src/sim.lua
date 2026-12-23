local Archetypes = require("src.archetypes")
local Tilemap = require("src.tilemap")
local Collision = require("src.collision")
local NavCache = require("src.navcache")
local Platforms = require("src.platforms")
local Hazards = require("src.hazards")
local Actor = require("src.actor")
local AI = require("src.ai")
local Boss = require("src.boss")
local Combat = require("src.combat")
local Objective = require("src.objective")
local Bark = require("src.bark")
local Lure = require("src.lure")
local Chase = require("src.chase")
local Setup = require("src.setup")

local Sim = {}
Sim.__index = Sim

function Sim.new(data, opts)
    opts = opts or {}
    Actor.resetIds()
    local self = setmetatable({}, Sim)
    local setup = Setup.new()
    if data then
        setup:fromData(data)
    elseif opts.setup then
        setup = opts.setup
    end
    self.setup = setup
    self.tilemap = Tilemap.new({ layout = setup.tileLayout })
    self.platforms = Platforms.new(setup.platformConfigs)
    self.hazards = Hazards.new(setup.hazardConfigs)
    self.hazards:syncSolids(self.tilemap)
    self.navgraphDirty = false
    self.navCache = NavCache.new(self.tilemap, self.platforms)
    self.navgraph = self.navCache:get()
    -- Seconds per step spent pre-baking nav graphs for nearby gate layouts
    -- (main.lua does this every frame; headless runs default to off).
    self.navPrebakeBudget = opts.navPrebakeBudget or 0
    self.combat = Combat.new()
    self.bark = Bark.new()
    self.lure = Lure.new(setup.lureConfig)

    local pSpawn = setup.playerSpawn
    local pDef = Archetypes.get(pSpawn.archetype)
    local px, py = Setup.getWorldPos(pDef.id, pSpawn.tx, pSpawn.ty, self.tilemap)
    self.player = Actor.new(pDef, px, py, "player", pSpawn.stats)
    Collision.clampToTilemap(self.player, self.tilemap)

    self.actors = { self.player }
    self.enemies = {}
    for _, sp in ipairs(setup.enemySpawns) do
        local def = Archetypes.get(sp.archetype)
        local ex, ey = Setup.getWorldPos(def.id, sp.tx, sp.ty, self.tilemap)
        local enemy = Actor.new(def, ex, ey, "enemy", sp.stats)
        enemy.guard = sp.guard == true
        enemy.ignoresBone = sp.ignoresBone == true
        Collision.clampToTilemap(enemy, self.tilemap)
        local pcfg = sp.patrol or {}
        local ts = Tilemap.TILE_SIZE
        local tx1 = pcfg.tx1 or (sp.tx - 4)
        local ty1 = pcfg.ty1 or (sp.ty - 3)
        local tx2 = pcfg.tx2 or (sp.tx + 4)
        local ty2 = pcfg.ty2 or (sp.ty + 3)
        if tx1 > tx2 then tx1, tx2 = tx2, tx1 end
        if ty1 > ty2 then ty1, ty2 = ty2, ty1 end
        local patrol = {
            x1 = (tx1 - 1) * ts,
            y1 = (ty1 - 1) * ts,
            x2 = tx2 * ts,
            y2 = ty2 * ts,
            aggro = pcfg.aggro or 340,
            aggroCooldown = pcfg.aggroCooldown or 5.0,
            requiresLOS = pcfg.requiresLOS == true,
        }
        enemy.ai = AI.new(enemy, self.navgraph, patrol)
        enemy.ai.anchored = sp.anchored == true
        Boss.attach(enemy, sp.boss, self.tilemap)
        self.actors[#self.actors + 1] = enemy
        self.enemies[#self.enemies + 1] = enemy
    end

    local objCfg = setup.objective or {}
    self.objective = Objective.new({
        enabled = opts.enabled ~= nil and opts.enabled or objCfg.enabled,
        carrierIndex = opts.carrierIndex or objCfg.carrierIndex,
        startWithPlayer = opts.startWithPlayer ~= nil and opts.startWithPlayer or objCfg.startWithPlayer,
        doghouse = opts.doghouse or objCfg.doghouse,
    })
    self.objective:bind(self.player, self.enemies, self.tilemap, self.platforms, self.navgraph)

    self.chase = Chase.new(setup.chaseConfig, self.player, self.objective, self.hazards, self.tilemap, self.enemies)

    if self.navPrebakeBudget > 0 then
        self.navCache:prebake(self.hazards, NavCache.START_BUDGET)
    end

    self.time = 0
    self.elapsed = 0
    return self
end

function Sim:rebuildNavgraph()
    self.navgraph = self.navCache:get()
    self.navgraphDirty = false
    for _, enemy in ipairs(self.enemies) do
        if enemy.ai then
            enemy.ai.navgraph = self.navgraph
        end
    end
    if self.objective then
        self.objective.navgraph = self.navgraph
    end
end

function Sim:step(dt, intent)
    intent = intent or {}
    dt = math.min(dt or (1 / 60), 1 / 30)
    self.elapsed = self.elapsed + dt

    if intent.interact and self.player.alive then
        -- Nav geometry only changes when a gate moves; refreshChannels flags
        -- that via consumeGeometryChanged below.
        if self.hazards:interact(self.player) then
            self.hazards:syncSolids(self.tilemap)
        end
    end

    self.platforms:update(dt)
    if not self.navgraphDirty and (not self.chase or #self.enemies > 0) then
        self.navgraph:updatePlatforms(dt)
    end

    if self.hazards:consumeGeometryChanged() then
        self.navgraphDirty = true
    end
    self.hazards:syncSolids(self.tilemap)
    if self.navgraphDirty then
        self:rebuildNavgraph()
    end
    self.hazards:applyWater(self.actors)

    if self.player.alive then
        self.player:update(dt, intent, self.tilemap, self.combat, self.platforms)
    end

    self.lure:update(dt, self.player, intent, self.tilemap)
    self.bark:update(dt, self.player, intent.barkHeld and self.player.alive, self.actors, self.hazards)
    if self.hazards:consumeGeometryChanged() then
        self.navgraphDirty = true
    end
    self.hazards:syncSolids(self.tilemap)
    if self.navgraphDirty then
        self:rebuildNavgraph()
    end

    local threats = self.bark:getThreats()
    for _, enemy in ipairs(self.enemies) do
        if enemy.alive and not enemy.captured then
            local eIntent = enemy.ai:update(dt, self.player, self.enemies, self.tilemap,
                self.combat, self.objective, threats, self.lure, self.hazards)
            enemy:update(dt, eIntent, self.tilemap, self.combat, self.platforms)
        elseif enemy.captured then
            enemy.vx = 0
            enemy.vy = 0
        end
    end

    Collision.resolveActorOverlaps(self.actors, self.tilemap)
    self.hazards:applyContacts(self.actors, self.combat)
    self.hazards:update(dt)
    if self.hazards:consumeGeometryChanged() then
        self.navgraphDirty = true
    end
    self.hazards:syncSolids(self.tilemap)
    if self.navgraphDirty then
        self:rebuildNavgraph()
    end

    self.combat:update(dt, self.tilemap, self.actors)
    if self.chase then
        self.chase:update(dt)
    end
    self.objective:update(dt, self.actors, self.tilemap, self.platforms, self.hazards)
    if self.navPrebakeBudget > 0 then
        self.navCache:prebake(self.hazards, self.navPrebakeBudget)
    end
end

return Sim
