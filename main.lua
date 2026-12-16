local Archetypes = require("src.archetypes")
local Tilemap = require("src.tilemap")
local Collision = require("src.collision")
local NavGraph = require("src.navgraph")
local Combat = require("src.combat")
local Actor = require("src.actor")
local AI = require("src.ai")
local Setup = require("src.setup")
local Platforms = require("src.platforms")
local Hazards = require("src.hazards")
local Decor = require("src.decor")
local Levels = require("src.levels")

local tilemap
local navgraph
local combat
local setup
local platforms
local hazards
local decor
local player
local actors
local enemies
local mode = "menu" -- "menu", "setup" or "playing"
local menuEntries = {}
local menuIndex = 1
local showFullDebug = false
local showStateLabels = true
local jumpQueued = false
local attackQueued = false
local currentArchetypeIdx = 6 -- Default: Walk + Jump, Ranged

local BTN_SETUP = { x = 1176, y = 4, w = 96, h = 24 }

local navgraphDirty = false

local camX, camY = 0, 0
local CAMERA_STIFFNESS = 7.0
local CAMERA_LOOKAHEAD_X = 0.18
local CAMERA_LOOKAHEAD_Y = 0.10
local CAMERA_LOOKAHEAD_MAX_X = 90
local CAMERA_LOOKAHEAD_MAX_Y = 70

local function cameraTarget()
    if not player or not tilemap then
        return nil
    end
    local vw, vh = love.graphics.getDimensions()
    vh = vh - 16 -- bottom HUD strip
    local lookX = math.max(-CAMERA_LOOKAHEAD_MAX_X, math.min(CAMERA_LOOKAHEAD_MAX_X, (player.vx or 0) * CAMERA_LOOKAHEAD_X))
    local lookY = math.max(-CAMERA_LOOKAHEAD_MAX_Y, math.min(CAMERA_LOOKAHEAD_MAX_Y, (player.vy or 0) * CAMERA_LOOKAHEAD_Y))
    local tx = player.x + lookX - vw * 0.5
    local ty = player.y + lookY - vh * 0.5
    local maxX = math.max(0, tilemap.width - vw)
    local maxY = math.max(0, tilemap.height - vh)
    tx = math.max(0, math.min(maxX, tx))
    ty = math.max(0, math.min(maxY, ty))
    return tx, ty
end

local function snapCamera()
    local tx, ty = cameraTarget()
    if tx then
        camX, camY = tx, ty
    end
end

local function updateCamera(dt)
    local tx, ty = cameraTarget()
    if not tx then
        return
    end
    -- Frame-rate independent exponential smoothing for a pleasant pan.
    local k = 1 - math.exp(-CAMERA_STIFFNESS * dt)
    camX = camX + (tx - camX) * k
    camY = camY + (ty - camY) * k
end

local function refreshGeometryFromSetup()
    tilemap = Tilemap.new({ layout = setup.tileLayout })
    platforms = Platforms.new(setup.platformConfigs)
    hazards = Hazards.new(setup.hazardConfigs)
    decor = Decor.new(setup.decorConfigs, tilemap.width, tilemap.height)
    navgraphDirty = true
end

local function ensureNavgraph()
    if navgraphDirty then
        navgraph = NavGraph.new(tilemap, platforms)
        navgraphDirty = false
    end
end

local function spawnEnemy(archetypeId, tx, ty, stats)
    local def = Archetypes.get(archetypeId)
    local x, y = Setup.getWorldPos(def.id, tx, ty, tilemap)
    local enemy = Actor.new(def, x, y, "enemy", stats)
    Collision.clampToTilemap(enemy, tilemap)
    enemy.ai = AI.new(enemy, navgraph)
    actors[#actors + 1] = enemy
    enemies[#enemies + 1] = enemy
    return enemy
end

local function startLevelFromSetup()
    if setup:consumeLevelDirty() then
        refreshGeometryFromSetup()
    end

    combat:clear()
    platforms:reset()
    if hazards then
        hazards:reset()
    end
    ensureNavgraph()
    actors = {}
    enemies = {}

    local pSpawn = setup.playerSpawn
    local pDef = Archetypes.get(pSpawn.archetype)
    currentArchetypeIdx = pDef.index
    local px, py = Setup.getWorldPos(pDef.id, pSpawn.tx, pSpawn.ty, tilemap)
    player = Actor.new(pDef, px, py, "player", pSpawn.stats)
    Collision.clampToTilemap(player, tilemap)
    actors[#actors + 1] = player

    for _, sp in ipairs(setup.enemySpawns) do
        spawnEnemy(sp.archetype, sp.tx, sp.ty, sp.stats)
    end

    jumpQueued = false
    attackQueued = false
    snapCamera()
    mode = "playing"
end

local function enterSetupMode()
    combat:clear()
    platforms:reset()
    actors = {}
    enemies = {}
    jumpQueued = false
    attackQueued = false
    mode = "setup"
end

local function enterMenuMode()
    combat:clear()
    actors = {}
    enemies = {}
    player = nil
    camX, camY = 0, 0
    jumpQueued = false
    attackQueued = false
    mode = "menu"
    menuEntries = { { name = "Default Level", file = nil } }
    for _, name in ipairs(Levels.list()) do
        menuEntries[#menuEntries + 1] = { name = name, file = name }
    end
    if menuIndex > #menuEntries then
        menuIndex = 1
    end
end

local function startFromMenu()
    local entry = menuEntries[menuIndex]
    if entry and entry.file then
        local data = Levels.load(entry.file)
        if data then
            setup:fromData(data)
        else
            setup:resetAll()
        end
    else
        setup:resetAll()
    end
    refreshGeometryFromSetup()
    ensureNavgraph()
    enterSetupMode()
    local pDef = Archetypes.get(setup.playerSpawn.archetype)
    local px, py = Setup.getWorldPos(pDef.id, setup.playerSpawn.tx, setup.playerSpawn.ty, tilemap)
    setup:centerCameraOn(px, py)
end

local function switchPlayerArchetype(index)
    local count = #Archetypes.LIST
    if index < 1 then
        index = count
    elseif index > count then
        index = 1
    end
    currentArchetypeIdx = index
    local def = Archetypes.get(index)
    if player then
        player.stats = nil
        player:setArchetype(def, false)
        Collision.clampToTilemap(player, tilemap)
    end
end

function love.load()
    love.graphics.setDefaultFilter("nearest", "nearest")
    love.graphics.setBackgroundColor(0.08, 0.09, 0.12)

    combat = Combat.new()
    setup = Setup.new()

    refreshGeometryFromSetup()
    ensureNavgraph()

    enterMenuMode()
end

function love.keypressed(key)
    if mode == "menu" then
        if key == "up" or key == "w" then
            menuIndex = math.max(1, menuIndex - 1)
        elseif key == "down" or key == "s" then
            menuIndex = math.min(#menuEntries, menuIndex + 1)
        elseif key == "return" or key == "space" or key == "kpenter" then
            startFromMenu()
        end
        return
    end

    if key == "v" or key == "f1" then
        showFullDebug = not showFullDebug
        return
    elseif key == "l" then
        showStateLabels = not showStateLabels
        return
    end

    if mode == "setup" then
        local action = setup:keypressed(key)
        if action == "start" then
            startLevelFromSetup()
        elseif action == "menu" then
            enterMenuMode()
        end
        return
    end

    -- Playing mode keys
    if key == "w" or key == "up" or key == "space" then
        jumpQueued = true
    elseif key == "j" or key == "return" then
        attackQueued = true
    elseif key == "r" then
        startLevelFromSetup()
    elseif key == "c" then
        enterSetupMode()
    elseif key == "f2" then
        local idx = love.math.random(1, #Archetypes.LIST)
        local def = Archetypes.LIST[idx]
        local tx = love.math.random(15, 26)
        local ty = (def.movement == "fly") and love.math.random(3, 6) or 21
        spawnEnemy(def.id, tx, ty)
    elseif key == "q" then
        switchPlayerArchetype(currentArchetypeIdx - 1)
    elseif key == "e" or key == "tab" then
        switchPlayerArchetype(currentArchetypeIdx + 1)
    else
        local num = tonumber(key)
        if num and num >= 1 and num <= #Archetypes.LIST then
            switchPlayerArchetype(num)
        end
    end
end

function love.textinput(text)
    if mode == "setup" then
        setup:textinput(text)
    end
end

local function menuEntryRect(i)
    local w = 480
    local x = (1280 - w) * 0.5
    local y = 244 + (i - 1) * 44
    return { x = x, y = y, w = w, h = 36 }
end

local function pointInRect(px, py, r)
    return px >= r.x and px <= r.x + r.w and py >= r.y and py <= r.y + r.h
end

function love.mousepressed(x, y, button)
    if mode == "menu" then
        if button == 1 then
            for i = 1, #menuEntries do
                if pointInRect(x, y, menuEntryRect(i)) then
                    menuIndex = i
                    startFromMenu()
                    return
                end
            end
        end
        return
    end

    if mode == "setup" then
        local action = setup:mousepressed(x, y, button, tilemap, platforms)
        if action == "start" then
            startLevelFromSetup()
        end
        return
    end

    if button == 1 then
        if x >= BTN_SETUP.x and x <= BTN_SETUP.x + BTN_SETUP.w and y >= BTN_SETUP.y and y <= BTN_SETUP.y + BTN_SETUP.h then
            enterSetupMode()
        elseif y >= 704 then
            local slotW = 1280 / #Archetypes.LIST
            local idx = math.floor(x / slotW) + 1
            if idx >= 1 and idx <= #Archetypes.LIST then
                switchPlayerArchetype(idx)
            end
        else
            attackQueued = true
        end
    end
end

function love.mousemoved(x, y)
    if mode == "setup" then
        setup:mousemoved(x, y, tilemap, platforms)
    end
end

function love.mousereleased(x, y, button)
    if mode == "setup" then
        setup:mousereleased(button)
    end
end

local function buildPlayerIntent()
    local moveX, moveY = 0, 0
    if love.keyboard.isDown("a") or love.keyboard.isDown("left") then
        moveX = moveX - 1
    end
    if love.keyboard.isDown("d") or love.keyboard.isDown("right") then
        moveX = moveX + 1
    end
    if love.keyboard.isDown("w") or love.keyboard.isDown("up") then
        moveY = moveY - 1
    end
    if love.keyboard.isDown("s") or love.keyboard.isDown("down") then
        moveY = moveY + 1
    end

    local mx, my = love.mouse.getPosition()
    local jumpHeld = love.keyboard.isDown("w") or love.keyboard.isDown("up") or love.keyboard.isDown("space")
    local attackHeld = love.mouse.isDown(1) or love.keyboard.isDown("j")

    local intent = {
        moveX = moveX,
        moveY = moveY,
        jumpPressed = jumpQueued,
        jumpHeld = jumpHeld,
        attackPressed = attackQueued or attackHeld,
        aimX = mx + camX,
        aimY = my + camY,
    }
    jumpQueued = false
    attackQueued = false
    return intent
end

function love.update(dt)
    dt = math.min(dt, 1 / 30)
    setup:update(dt)
    if mode == "setup" and setup:consumeLevelDirty() then
        refreshGeometryFromSetup()
    end
    platforms:update(dt)
    if not navgraphDirty then
        navgraph:updatePlatforms(dt)
    end
    if mode == "setup" and showFullDebug then
        ensureNavgraph()
    end

    if mode ~= "playing" then
        return
    end

    if hazards then
        hazards:applyWater(actors)
    end

    -- 1. Update player
    if player and player.alive then
        local pIntent = buildPlayerIntent()
        player:update(dt, pIntent, tilemap, combat, platforms)
    else
        jumpQueued = false
        attackQueued = false
    end

    -- 2. Update enemy AI + movement/attacks
    for _, enemy in ipairs(enemies) do
        if enemy.alive then
            local eIntent = enemy.ai:update(dt, player, enemies, tilemap, combat)
            enemy:update(dt, eIntent, tilemap, combat, platforms)
        end
    end

    -- 3. Resolve actor-to-actor collisions so enemies never overlap each other or stack
    Collision.resolveActorOverlaps(actors, tilemap)

    if hazards then
        hazards:applyContacts(actors, combat)
        hazards:update(dt)
    end

    -- 4. Update projectiles & melee hitboxes
    combat:update(dt, tilemap, actors)

    -- 5. Smooth follow camera
    updateCamera(dt)
end

local function drawHUD()
    local mv = player.movement
    local atk = player.attack
    local aliveEnemies = 0
    local counts = { CHASE = 0, VANTAGE = 0, EVADE = 0 }
    for _, e in ipairs(enemies) do
        if e.alive then
            aliveEnemies = aliveEnemies + 1
            local st = e.ai.state
            counts[st] = (counts[st] or 0) + 1
        end
    end

    -- Top HUD strip inside top solid wall (0..32)
    love.graphics.setColor(0.06, 0.07, 0.10, 0.85)
    love.graphics.rectangle("fill", 8, 4, 1162, 24)

    love.graphics.setColor(0.88, 0.94, 1.0, 1.0)
    local playerInfo = ("PLAYER [%d/8]: %s (%s + %s)  HP: %d/%d  AirJumps: %d"):format(
        currentArchetypeIdx,
        player.archetype.name,
        mv.label,
        atk.label,
        math.ceil(player.hp),
        player.maxHp,
        player.airJumpsLeft or 0
    )
    love.graphics.print(playerInfo, 16, 9)

    local aiInfo = ("ENEMIES: %d  |  CHASE:%d  VANTAGE:%d  EVADE:%d  |  [F1/V] Nav:%s  [F2] +Enemy  [R] Reset"):format(
        aliveEnemies,
        counts.CHASE,
        counts.VANTAGE,
        counts.EVADE,
        showFullDebug and "ON" or "OFF"
    )
    love.graphics.setColor(0.82, 0.86, 0.92, 0.95)
    love.graphics.print(aiInfo, 520, 9)

    -- [C] Setup button
    love.graphics.setColor(0.18, 0.24, 0.34, 1.0)
    love.graphics.rectangle("fill", BTN_SETUP.x, BTN_SETUP.y, BTN_SETUP.w, BTN_SETUP.h)
    love.graphics.setColor(0.55, 0.78, 1.0, 1.0)
    love.graphics.rectangle("line", BTN_SETUP.x, BTN_SETUP.y, BTN_SETUP.w, BTN_SETUP.h)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.printf("[C] Setup", BTN_SETUP.x, BTN_SETUP.y + 5, BTN_SETUP.w, "center")

    -- Bottom Archetype Switcher Bar (y = 704..720)
    local slotW = 1280 / #Archetypes.LIST
    for i, def in ipairs(Archetypes.LIST) do
        local x = (i - 1) * slotW
        local selected = (i == currentArchetypeIdx)
        if selected then
            love.graphics.setColor(0.18, 0.56, 0.72, 1.0)
        else
            love.graphics.setColor(0.11, 0.13, 0.17, 1.0)
        end
        love.graphics.rectangle("fill", x + 1, 705, slotW - 2, 14)
        love.graphics.setColor(selected and 0.85 or 0.35, selected and 0.98 or 0.40, selected and 1.0 or 0.48, 1.0)
        love.graphics.rectangle("line", x + 1, 705, slotW - 2, 14)

        love.graphics.setColor(selected and 1.0 or 0.78, selected and 1.0 or 0.82, selected and 1.0 or 0.88, 1.0)
        local label = ("[%s] %s"):format(def.key, def.name)
        love.graphics.print(label, x + 6, 705)
    end

    -- Aim reticle for player (simple circle)
    if player.alive then
        local mx, my = love.mouse.getPosition()
        if my >= 32 and my < 704 then
            love.graphics.setColor(0.45, 0.95, 1.0, 0.75)
            love.graphics.circle("line", mx, my, 5)
        end
    end

    -- End-state banner
    if not player.alive or (#enemies > 0 and aliveEnemies == 0) then
        local msg = (not player.alive)
            and "PLAYER DEFEATED — [R] Respawn  |  [C] Configure Enemies"
            or "ALL ENEMIES CLEARED — [R] Reset  |  [C] Configure Enemies  |  [F2] Spawn More"
        love.graphics.setColor(0.05, 0.06, 0.09, 0.88)
        love.graphics.rectangle("fill", 330, 320, 620, 44)
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.rectangle("line", 330, 320, 620, 44)
        love.graphics.printf(msg, 330, 335, 620, "center")
    end
end

local function drawMenu()
    love.graphics.clear(0.06, 0.07, 0.10)

    love.graphics.setColor(0.20, 0.24, 0.32, 1.0)
    love.graphics.rectangle("fill", 0, 0, 1280, 4)
    love.graphics.rectangle("fill", 0, 716, 1280, 4)

    love.graphics.setColor(0.92, 0.96, 1.0, 1.0)
    love.graphics.printf("TRAVERSAL AI — PLATFORMER SHOWCASE", 0, 90, 1280, "center")

    love.graphics.setColor(0.62, 0.72, 0.85, 1.0)
    love.graphics.printf("Select a level", 0, 128, 1280, "center")

    for i, entry in ipairs(menuEntries) do
        local r = menuEntryRect(i)
        local selected = (i == menuIndex)
        if selected then
            love.graphics.setColor(0.18, 0.40, 0.56, 1.0)
        else
            love.graphics.setColor(0.11, 0.14, 0.19, 1.0)
        end
        love.graphics.rectangle("fill", r.x, r.y, r.w, r.h)
        love.graphics.setColor(selected and 0.55 or 0.30, selected and 0.85 or 0.38, selected and 1.0 or 0.48, 1.0)
        love.graphics.rectangle("line", r.x, r.y, r.w, r.h)

        love.graphics.setColor(1, 1, 1, 1)
        local label = entry.file and ("Level: " .. entry.name) or entry.name
        love.graphics.printf(label, r.x + 16, r.y + 9, r.w - 32, "left")
        if selected then
            love.graphics.printf(">", r.x + r.w - 30, r.y + 9, 20, "left")
        end
    end

    love.graphics.setColor(0.62, 0.72, 0.85, 0.95)
    love.graphics.printf("[W/S or Up/Down] Select    [Enter] Play    Mouse: Click to select", 0, 680, 1280, "center")
end

function love.draw()
    if mode == "menu" then
        drawMenu()
        return
    end

    if mode == "setup" then
        love.graphics.push()
        love.graphics.translate(-setup.camX, -setup.camY)
        tilemap:draw()
        platforms:draw()
        if showFullDebug then
            navgraph:drawDebug()
        end
        setup:drawWorld(tilemap, showFullDebug, platforms)
        love.graphics.pop()
        setup:drawUI(tilemap, showFullDebug, platforms)
        return
    end

    -- Parallax background & midground layers render behind the level
    if decor then
        decor:drawLayer("background", camX, camY)
        decor:drawLayer("midground", camX, camY)
    end

    love.graphics.push()
    love.graphics.translate(-camX, -camY)

    -- 1. Tilemap
    tilemap:draw()

    -- 2. Moving platforms (gliders & pendulums) render beneath actors
    platforms:draw()

    if hazards then
        hazards:draw()
    end

    -- 3. Optional Prebaked NavGraph & AI Path Debug Overlay
    if showFullDebug then
        navgraph:drawDebug()
        for _, enemy in ipairs(enemies) do
            if enemy.alive then
                enemy.ai:drawDebug(player)
            end
        end
    end

    -- 4. Actors (squares & circles)
    for _, enemy in ipairs(enemies) do
        enemy:draw(showFullDebug or showStateLabels)
    end
    if player then
        player:draw(false)
    end

    -- 5. Projectiles & Melee Swings
    combat:draw()

    love.graphics.pop()

    -- Parallax foreground layer renders in front of the level
    if decor then
        decor:drawLayer("foreground", camX, camY)
    end

    -- 6. HUD & Archetype Switcher (screen space)
    drawHUD()
end
