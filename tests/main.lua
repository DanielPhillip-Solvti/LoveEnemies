local repoRoot = love.filesystem.getSource() .. "/.."
package.path = repoRoot .. "/?.lua;" .. package.path

local Archetypes = require("src.archetypes")
local Tilemap = require("src.tilemap")
local Collision = require("src.collision")
local NavGraph = require("src.navgraph")
local Platforms = require("src.platforms")
local Hazards = require("src.hazards")
local Actor = require("src.actor")
local AI = require("src.ai")
local Combat = require("src.combat")
local Objective = require("src.objective")
local Setup = require("src.setup")

local tests = {}
local function test(name, fn)
    tests[#tests + 1] = { name = name, fn = fn }
end

local function expect(cond, msg)
    if not cond then
        error(msg or "assertion failed", 2)
    end
end

local function dist(x1, y1, x2, y2)
    local dx, dy = x2 - x1, y2 - y1
    return math.sqrt(dx * dx + dy * dy)
end

local function makeWorld(opts)
    opts = opts or {}
    local setup = Setup.new()
    if opts.doghouse then
        setup.objective.doghouse.tx = opts.doghouse.tx
        setup.objective.doghouse.ty = opts.doghouse.ty
    end
    local tilemap = Tilemap.new({ layout = setup.tileLayout })
    local platforms = Platforms.new(setup.platformConfigs)
    local navgraph = NavGraph.new(tilemap, platforms)
    local combat = Combat.new()

    local pSpawn = setup.playerSpawn
    local pDef = Archetypes.get(pSpawn.archetype)
    local px, py = Setup.getWorldPos(pDef.id, pSpawn.tx, pSpawn.ty, tilemap)
    local player = Actor.new(pDef, px, py, "player", pSpawn.stats)
    Collision.clampToTilemap(player, tilemap)

    local enemies = {}
    if not opts.noEnemies then
        local limit = opts.enemyLimit or #setup.enemySpawns
        for i = 1, limit do
            local sp = setup.enemySpawns[i]
            if sp then
                local def = Archetypes.get(sp.archetype)
                local ex, ey = Setup.getWorldPos(def.id, sp.tx, sp.ty, tilemap)
                local e = Actor.new(def, ex, ey, "enemy", sp.stats)
                Collision.clampToTilemap(e, tilemap)
                e.ai = AI.new(e, navgraph, nil)
                enemies[#enemies + 1] = e
            end
        end
    end
    local actors = { player }
    for _, e in ipairs(enemies) do
        actors[#actors + 1] = e
    end

    local objective = Objective.new({
        enabled = opts.enabled ~= false,
        carrierIndex = opts.carrierIndex or 1,
        doghouse = opts.doghouse or setup.objective.doghouse,
    })
    objective:bind(player, enemies, tilemap, platforms, navgraph)

    return {
        setup = setup,
        tilemap = tilemap,
        platforms = platforms,
        navgraph = navgraph,
        combat = combat,
        player = player,
        enemies = enemies,
        actors = actors,
        objective = objective,
    }
end

local function stepWorld(w, dt, seconds, opts)
    opts = opts or {}
    local steps = math.floor((seconds or 0) / dt + 0.5)
    for _ = 1, steps do
        if opts.updatePlayer and w.player.alive then
            w.player:update(dt, { moveX = 0, moveY = 0 }, w.tilemap, w.combat, w.platforms)
        end
        for _, enemy in ipairs(w.enemies) do
            if enemy.alive and enemy.ai then
                local intent = enemy.ai:update(dt, w.player, w.enemies, w.tilemap, w.combat, w.objective)
                enemy:update(dt, intent, w.tilemap, w.combat, w.platforms)
            end
        end
        if opts.hazards then
            opts.hazards:applyContacts(w.actors, w.combat)
        end
        w.combat:update(dt, w.tilemap, w.actors)
        w.objective:update(dt, w.actors, w.tilemap, w.platforms, opts.hazards)
    end
end

local function stepObjective(w, dt, seconds, hazards)
    local steps = math.floor((seconds or 0) / dt + 0.5)
    for _ = 1, steps do
        w.objective:update(dt, w.actors, w.tilemap, w.platforms, hazards)
    end
end

test("setup objective defaults to enabled at player spawn and round-trips", function()
    local setup = Setup.new()
    expect(setup.objective ~= nil, "setup.objective missing")
    expect(setup.objective.enabled == true, "objective should default enabled")
    expect(setup.objective.carrierIndex == 1, "default carrier should be enemy 1")
    expect(setup.objective.doghouse.tx == setup.playerSpawn.tx, "doghouse tx should default to player spawn")
    expect(setup.objective.doghouse.ty == setup.playerSpawn.ty, "doghouse ty should default to player spawn")

    local data = setup:toData()
    expect(type(data.objective) == "table", "toData should serialize objective")
    expect(data.objective.enabled == true, "serialized objective should be enabled")
    expect(data.objective.doghouse.tx == setup.playerSpawn.tx, "serialized doghouse mismatch")

    data.objective.enabled = false
    data.objective.carrierIndex = 2
    local s2 = Setup.new()
    s2:fromData(data)
    expect(s2.objective.enabled == false, "disabled objective should round-trip")
    expect(s2.objective.carrierIndex == 2, "carrierIndex should round-trip")

    local legacy = setup:toData()
    legacy.objective = nil
    legacy.playerSpawn.tx = 14
    legacy.playerSpawn.ty = 18
    local s3 = Setup.new()
    s3:fromData(legacy)
    expect(s3.objective.enabled == true, "legacy saves should default objective enabled")
    expect(s3.objective.doghouse.tx == 14 and s3.objective.doghouse.ty == 18,
        "legacy saves should derive doghouse from player spawn")
end)

test("goal editor helpers move doghouse and cycle carrier", function()
    local setup = Setup.new()
    setup:setTool("goal")
    expect(setup.tool == "goal", "goal tool should activate")
    setup:setDoghouseTile(10, 17)
    expect(setup.objective.doghouse.tx == 10 and setup.objective.doghouse.ty == 17,
        "doghouse tile should move")
    setup:setDoghouseTile(-50, 9999)
    local cols, rows = Tilemap.dimensions(setup.tileLayout)
    expect(setup.objective.doghouse.tx == 1 and setup.objective.doghouse.ty == rows,
        "doghouse tile should clamp to map bounds")
    setup:cycleCarrier(1)
    expect(setup.objective.carrierIndex == 2, "carrier should advance")
    setup:cycleCarrier(-1)
    setup:cycleCarrier(-1)
    expect(setup.objective.carrierIndex == #setup.enemySpawns,
        "carrier should wrap backwards")
    setup:resetDoghouseToPlayer()
    expect(setup.objective.doghouse.tx == setup.playerSpawn.tx
        and setup.objective.doghouse.ty == setup.playerSpawn.ty,
        "doghouse should reset to player spawn")
    setup.objective.enabled = false
    local data = setup:toData()
    expect(data.objective.enabled == false, "toggle should persist")
end)

test("bind attaches bone to carrier and carrier flees away", function()
    local w = makeWorld({ enemyLimit = 1 })
    local carrier = w.enemies[1]
    expect(w.objective.state == "carried", "objective should start carried")
    expect(w.objective.holder == carrier, "carrier should hold bone")
    expect(carrier.hasBone == true, "carrier.hasBone should be true")
    expect(carrier.ai.state == "KEEP_AWAY", "carrier should enter KEEP_AWAY")
    expect(carrier.ai.carrier == true, "carrier flag should be set")

    local startDist = dist(carrier.x, carrier.y, w.player.x, w.player.y)
    stepWorld(w, 1 / 60, 1.5, { updatePlayer = true })

    expect(carrier.ai.state == "KEEP_AWAY", "carrier should remain in KEEP_AWAY")
    expect(carrier.ai.goalNode ~= nil, "carrier should pick a keep-away goal")
    expect(w.objective.state == "carried" and w.objective.holder == carrier,
        "carrier should keep the bone while fleeing")
    expect(w.objective.foresightPath ~= nil and #w.objective.foresightPath >= 1,
        "foresight path should be cached")

    local endDist = dist(carrier.x, carrier.y, w.player.x, w.player.y)
    expect(endDist >= startDist - 24, "carrier should not run toward the player")

    local goalDist = dist(carrier.ai.goalNode.x, carrier.ai.goalNode.y, w.player.x, w.player.y)
    expect(goalDist >= startDist * 0.9, "keep-away goal should not be closer to the player")
end)

test("damage drops the bone; pickup delay then player pickup slows player", function()
    local w = makeWorld({ enemyLimit = 1 })
    local carrier = w.enemies[1]
    Combat.applyDamage(carrier, 5, 1, 0, 40)
    expect(carrier.alive, "carrier should survive non-lethal hit")
    expect(w.objective.state == "loose", "damage should knock bone loose")
    expect(w.objective.holder == nil, "holder should be cleared")
    expect(not carrier.hasBone, "carrier.hasBone should be cleared")
    expect(carrier.ai.state ~= "KEEP_AWAY", "carrier should leave KEEP_AWAY without bone")
    expect(carrier.ai.carrier == false, "carrier flag should be cleared")
    expect(w.objective.bone ~= nil, "loose bone body should exist")

    carrier.ai = nil
    carrier.x = 40
    carrier.y = 40

    w.player.x = w.objective.bone.x
    w.player.y = w.objective.bone.y
    stepObjective(w, 1 / 60, 0.2)
    expect(w.objective.state == "loose", "pickup delay should prevent instant pickup")

    for _ = 1, 90 do
        if w.objective.bone then
            w.player.x = w.objective.bone.x
            w.player.y = w.objective.bone.y
        end
        stepObjective(w, 1 / 60, 1 / 60)
        if w.objective.state == "carried" then
            break
        end
    end
    expect(w.objective.state == "carried", "player should pick up loose bone after delay")
    expect(w.objective.holder == w.player, "player should hold the bone")
    expect(w.player.hasBone == true, "player.hasBone should be set")
    expect(w.player.speedMul == Objective.CARRY_SPEED_MUL, "player should be slowed while carrying")
    expect(w.objective:getStatus() == "YOU", "status should report YOU")
end)

test("player drops bone on damage; enemy can steal after regrab delay", function()
    local w = makeWorld({ enemyLimit = 2 })
    local carrier = w.enemies[1]
    local thief = w.enemies[2]

    w.objective:attachHolder(w.player)
    expect(w.player.hasBone and w.player.speedMul == Objective.CARRY_SPEED_MUL, "player should carry bone")
    expect(not carrier.hasBone and carrier.ai.state ~= "KEEP_AWAY", "old carrier should be released")

    Combat.applyDamage(w.player, 1, 1, 0, 10)
    expect(w.objective.state == "loose", "player damage should drop the bone")
    expect(w.player.speedMul == nil, "slow should clear when player drops bone")
    expect(not w.player.hasBone, "player.hasBone should clear on drop")

    carrier.ai = nil
    carrier.x = 40
    carrier.y = 40
    w.player.x = 40
    w.player.y = 40

    thief.x = w.objective.bone.x
    thief.y = w.objective.bone.y
    stepObjective(w, 1 / 60, 0.3)
    expect(w.objective.state == "loose", "enemy should not grab during pickup delay")

    for _ = 1, 90 do
        if w.objective.bone then
            thief.x = w.objective.bone.x
            thief.y = w.objective.bone.y
        end
        stepObjective(w, 1 / 60, 1 / 60)
        if w.objective.state == "carried" then
            break
        end
    end
    expect(w.objective.state == "carried", "enemy should grab loose bone after delay")
    expect(w.objective.holder == thief, "thief should hold the bone")
    expect(thief.ai.state == "KEEP_AWAY" and thief.ai.carrier == true, "new carrier should flee")
    expect(w.objective:getStatus() == "CARRIER", "status should report CARRIER")
end)

test("dropper cannot instantly regrab; carrier does after regrab delay", function()
    local w = makeWorld({ enemyLimit = 1 })
    local carrier = w.enemies[1]
    Combat.applyDamage(carrier, 5, 1, 0, 20)
    expect(w.objective.state == "loose", "bone should drop")

    w.player.x = 40
    w.player.y = 40
    for _ = 1, 100 do
        if w.objective.bone then
            carrier.x = w.objective.bone.x
            carrier.y = w.objective.bone.y
        end
        stepObjective(w, 1 / 60, 1 / 60)
        if w.objective.state == "carried" then
            break
        end
    end
    expect(w.objective.holder == carrier, "original carrier should regrab after enemy delay")
    expect(carrier.ai.state == "KEEP_AWAY", "regrabbing carrier should flee again")
end)

test("nearby enemy switches to STEAL and grabs a loose bone", function()
    local w = makeWorld({ enemyLimit = 3 })
    local carrier = w.enemies[1]
    local farEnemy = w.enemies[2]
    local thief = w.enemies[3]

    Combat.applyDamage(carrier, 5, 1, 0, 20)
    expect(w.objective.state == "loose", "bone should drop from carrier")
    carrier.ai = nil
    carrier.x, carrier.y = 40, 40
    w.player.x, w.player.y = 40, 40

    local bone = w.objective.bone
    thief.x = bone.x - 120
    thief.y = bone.y
    Collision.clampToTilemap(thief, w.tilemap)

    local sawThiefSteal = false
    local sawFarSteal = false
    for _ = 1, 240 do
        for _, enemy in ipairs(w.enemies) do
            if enemy.alive and enemy.ai then
                local intent = enemy.ai:update(1 / 60, w.player, w.enemies, w.tilemap, w.combat, w.objective)
                if enemy == thief and enemy.ai.state == "STEAL" then
                    sawThiefSteal = true
                elseif enemy == farEnemy and enemy.ai.state == "STEAL" then
                    sawFarSteal = true
                end
                enemy:update(1 / 60, intent, w.tilemap, w.combat, w.platforms)
            end
        end
        w.combat:update(1 / 60, w.tilemap, w.actors)
        w.objective:update(1 / 60, w.actors, w.tilemap, w.platforms, nil)
        if w.objective.holder == thief then
            break
        end
    end

    expect(sawThiefSteal, "nearby enemy should enter STEAL for a loose bone")
    expect(not sawFarSteal, "distant enemy should ignore a loose bone out of range")
    expect(w.objective.state == "carried" and w.objective.holder == thief,
        "nearby enemy should reach and grab the loose bone")
    expect(thief.ai.state == "KEEP_AWAY", "thief should flee after grabbing the bone")
    expect(w.objective:getStatus() == "CARRIER", "status should return to CARRIER")
end)

test("delivering at doghouse wins; disabled and empty levels stay legacy", function()
    local w = makeWorld({ enemyLimit = 1 })
    w.objective:attachHolder(w.player)
    expect(w.enemies[1].ai.state ~= "KEEP_AWAY", "enemy should stop fleeing when player has bone")
    w.player.x = w.objective.doghouse.x
    w.player.y = w.objective.doghouse.y
    w.objective:update(1 / 60, w.actors, w.tilemap, w.platforms, nil)
    expect(w.objective.state == "delivered", "player at doghouse should deliver")
    expect(w.objective:isWon() == true, "isWon should be true")
    expect(w.player.speedMul == nil, "slow should clear after delivery")
    expect(w.objective:getStatus() == "DELIVERED", "status should report DELIVERED")

    local w2 = makeWorld({ enabled = false })
    expect(w2.objective.state == "disabled", "disabled objective should stay disabled")
    expect(w2.objective:isWon() == false, "disabled objective should not win")

    local w3 = makeWorld({ noEnemies = true })
    expect(w3.objective.state == "disabled", "empty level should fall back to legacy")
end)

test("hazard damage knocks the bone loose", function()
    local w = makeWorld({ enemyLimit = 1 })
    local carrier = w.enemies[1]
    local spikes = Hazards.new({
        { kind = "spike", x = carrier.x, y = carrier.y, w = 64, h = 32, damage = 5 },
    })
    spikes:applyContacts(w.actors, w.combat)
    expect(w.objective.state == "loose", "spike contact should drop the bone")
    expect(not carrier.hasBone, "carrier flag should clear after spike hit")
end)

test("loose bone recovers when it falls out of bounds or sits in water", function()
    local w = makeWorld({ enemyLimit = 1 })
    local carrier = w.enemies[1]
    carrier.ai = nil
    Combat.applyDamage(carrier, 5, 1, 0, 0)
    expect(w.objective.state == "loose", "bone should be loose")
    carrier.x = 40
    carrier.y = 40
    w.player.x = 40
    w.player.y = 40

    local spawnX, spawnY = w.objective.spawnPos.x, w.objective.spawnPos.y
    w.objective:setLoose(120, w.tilemap.height + 300, 0, 0)
    w.objective:update(1 / 60, w.actors, w.tilemap, w.platforms, nil)
    expect(w.objective.state == "loose", "respawned bone should be loose")
    expect(dist(w.objective.bone.x, w.objective.bone.y, spawnX, spawnY) < 96,
        "out-of-bounds bone should respawn near its spawn point")

    local water = Hazards.new({
        { kind = "water", x = 600, y = 480, w = 120, h = 400 },
    })
    w.objective:setLoose(600, 500, 0, 0)
    expect(water:isPointInWater(600, 500), "helper should detect water")
    stepObjective(w, 1 / 60, 3.0, water)
    expect(dist(w.objective.bone.x, w.objective.bone.y, spawnX, spawnY) < 96,
        "water-submerged bone should respawn near its spawn point")
end)

test("keep-away nav goal rewards distance from the player and avoids the doghouse", function()
    local w = makeWorld()
    local carrier = w.enemies[1]
    local node, path = w.navgraph:findBestKeepAwayNode(carrier, w.player, nil, w.objective.doghouse)
    expect(node ~= nil and path ~= nil and #path >= 1, "keep-away search should return a goal")
    local dSelf = dist(carrier.x, carrier.y, w.player.x, w.player.y)
    local dNode = dist(node.x, node.y, w.player.x, w.player.y)
    expect(dNode >= dSelf * 0.9, "goal should not be closer to the player than the carrier")
    local dDog = dist(node.x, node.y, w.objective.doghouse.x, w.objective.doghouse.y)
    expect(dDog > 80, "goal should stay away from the doghouse")
end)

function love.load()
    local passed, failed = 0, 0
    for _, t in ipairs(tests) do
        local ok, err = pcall(t.fn)
        if ok then
            passed = passed + 1
            print("PASS " .. t.name)
        else
            failed = failed + 1
            print("FAIL " .. t.name .. "\n  " .. tostring(err))
        end
    end
    print(("Tests: %d passed, %d failed"):format(passed, failed))
    love.event.quit(failed > 0 and 1 or 0)
end
