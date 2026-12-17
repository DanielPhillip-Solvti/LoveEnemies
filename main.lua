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
local Objective = require("src.objective")
local UI = require("src.ui")

local tilemap
local navgraph
local combat
local setup
local platforms
local hazards
local decor
local objective
local player
local actors
local enemies
local mode = "menu" -- "menu", "setup" or "playing"
local foresightHeld = false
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

local function spawnEnemy(archetypeId, tx, ty, stats, patrolCfg)
    local def = Archetypes.get(archetypeId)
    local x, y = Setup.getWorldPos(def.id, tx, ty, tilemap)
    local enemy = Actor.new(def, x, y, "enemy", stats)
    Collision.clampToTilemap(enemy, tilemap)
    local pcfg = patrolCfg or {}
    local ts = Tilemap.TILE_SIZE
    local tx1 = pcfg.tx1 or (tx - 4)
    local ty1 = pcfg.ty1 or (ty - 3)
    local tx2 = pcfg.tx2 or (tx + 4)
    local ty2 = pcfg.ty2 or (ty + 3)
    if tx1 > tx2 then tx1, tx2 = tx2, tx1 end
    if ty1 > ty2 then ty1, ty2 = ty2, ty1 end
    local patrol = {
        x1 = (tx1 - 1) * ts,
        y1 = (ty1 - 1) * ts,
        x2 = tx2 * ts,
        y2 = ty2 * ts,
        aggro = pcfg.aggro or 340,
        aggroCooldown = pcfg.aggroCooldown or 5.0,
    }
    enemy.ai = AI.new(enemy, navgraph, patrol)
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
        spawnEnemy(sp.archetype, sp.tx, sp.ty, sp.stats, sp.patrol)
    end

    local objCfg = setup.objective
    objective = Objective.new({
        enabled = objCfg and objCfg.enabled,
        carrierIndex = objCfg and objCfg.carrierIndex,
        doghouse = objCfg and objCfg.doghouse,
    })
    objective:bind(player, enemies, tilemap, platforms, navgraph)

    jumpQueued = false
    attackQueued = false
    foresightHeld = false
    snapCamera()
    mode = "playing"
end

local function enterSetupMode()
    combat:clear()
    platforms:reset()
    actors = {}
    enemies = {}
    objective = nil
    jumpQueued = false
    attackQueued = false
    foresightHeld = false
    mode = "setup"
end

local function enterMenuMode()
    combat:clear()
    actors = {}
    enemies = {}
    objective = nil
    player = nil
    camX, camY = 0, 0
    jumpQueued = false
    attackQueued = false
    foresightHeld = false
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

    foresightHeld = love.keyboard.isDown("f") and player ~= nil and player.alive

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
            local eIntent = enemy.ai:update(dt, player, enemies, tilemap, combat, objective)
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

    -- 5. Bone objective: pickups, delivery, recoverable failure
    if objective then
        objective:update(dt, actors, tilemap, platforms, hazards)
    end

    -- 6. Smooth follow camera
    updateCamera(dt)
end

local function drawHUD()
    love.graphics.setFont(UI.font(12))

    local mv = player.movement
    local atk = player.attack
    local aliveEnemies = 0
    local counts = { CHASE = 0, VANTAGE = 0, EVADE = 0, PATROL = 0, RETURN = 0, KEEP_AWAY = 0 }
    for _, e in ipairs(enemies) do
        if e.alive then
            aliveEnemies = aliveEnemies + 1
            local st = e.ai.state
            counts[st] = (counts[st] or 0) + 1
        end
    end
    local mx, my = love.mouse.getPosition()
    local font = love.graphics.getFont()

    -- Top HUD strip (0..32)
    love.graphics.setColor(0.05, 0.06, 0.09, 0.88)
    love.graphics.rectangle("fill", 8, 4, 1162, 24, 4, 4)
    UI.setColor(UI.COLORS.accent, 0.9)
    love.graphics.rectangle("fill", 8, 8, 3, 16, 1, 1)

    -- Player summary
    local x = 18
    local playerTag = ("PLAYER [%d/8]"):format(currentArchetypeIdx)
    UI.text(x, 9, playerTag, UI.COLORS.accent)
    x = x + font:getWidth(playerTag) + 8
    UI.text(x, 9, player.archetype.name, UI.COLORS.text)
    x = x + font:getWidth(player.archetype.name)
    local roleText = (" · %s + %s"):format(mv.label, atk.label)
    UI.text(x, 9, roleText, UI.COLORS.dim)
    x = x + font:getWidth(roleText) + 16

    local hpFrac = (player.maxHp > 0) and (player.hp / player.maxHp) or 0
    local hpColor = hpFrac > 0.5 and UI.COLORS.good or (hpFrac > 0.25 and UI.COLORS.warn or UI.COLORS.danger)
    local hpText = ("HP %d/%d"):format(math.ceil(player.hp), player.maxHp)
    UI.text(x, 9, hpText, hpColor)
    x = x + font:getWidth(hpText) + 10
    local jumpText = ("Jumps %d"):format(player.airJumpsLeft or 0)
    UI.text(x, 9, jumpText, UI.COLORS.muted)
    x = x + font:getWidth(jumpText) + 14
    UI.vline(x, 9, 14, UI.COLORS.dim)
    x = x + 12

    -- Enemy state counters
    local enemyText = ("ENEMIES %d"):format(aliveEnemies)
    UI.text(x, 9, enemyText, UI.COLORS.text)
    x = x + font:getWidth(enemyText) + 12
    local stateDefs = {
        { key = "CHASE", countKey = "CHASE", color = { 1.0, 0.48, 0.48, 1.0 } },
        { key = "VANT", countKey = "VANTAGE", color = { 0.78, 0.62, 1.0, 1.0 } },
        { key = "EVADE", countKey = "EVADE", color = { 1.0, 0.82, 0.38, 1.0 } },
        { key = "PATROL", countKey = "PATROL", color = { 0.30, 0.95, 0.75, 1.0 } },
        { key = "RET", countKey = "RETURN", color = { 1.0, 0.62, 0.22, 1.0 } },
    }
    for _, sd in ipairs(stateDefs) do
        local n = counts[sd.countKey] or 0
        local label = sd.key .. " " .. n
        local c = sd.color
        UI.text(x, 9, label, { c[1], c[2], c[3], n > 0 and 1.0 or 0.45 })
        x = x + font:getWidth(label) + 10
    end

    -- Right-aligned control hints
    local rightHints = {
        { "F1", "Nav " .. (showFullDebug and "ON" or "OFF") },
        { "F2", "+Enemy" },
        { "R", "Reset" },
    }
    local rightW = UI.hintsWidth(rightHints, 14)
    UI.hints(1160 - rightW, 9, rightHints, 14)

    -- [C] Setup button
    UI.button(BTN_SETUP, "[C] Setup", { style = "ghost" })

    -- Objective status chip (below the top strip, top-left)
    if objective and objective.state ~= "disabled" then
        local status = objective:getStatus()
        local statusColor = { 1.0, 0.62, 0.9, 1.0 }
        if status == "YOU" then
            statusColor = { 0.35, 0.95, 1.0, 1.0 }
        elseif status == "DELIVERED" then
            statusColor = UI.COLORS.good
        elseif status == "LOOSE" then
            statusColor = { 1.0, 0.85, 0.35, 1.0 }
        end
        local label = ("BONE · %s"):format(status)
        local hint = ""
        if status == "CARRIER" then
            hint = "[F] hold to sniff flee path · hit carrier to drop it"
        elseif status == "LOOSE" then
            hint = "grab it before a creature does"
        elseif status == "YOU" then
            hint = "carry it to the doghouse"
        end
        local labelW = font:getWidth(label)
        local hintW = font:getWidth(hint)
        local bx, by, bh = 12, 36, 22
        local bw = labelW + hintW + 28
        love.graphics.setColor(0.05, 0.06, 0.09, 0.82)
        love.graphics.rectangle("fill", bx, by, bw, bh, 4, 4)
        love.graphics.setColor(statusColor[1], statusColor[2], statusColor[3], 0.55)
        love.graphics.rectangle("line", bx, by, bw, bh, 4, 4)
        UI.text(bx + 9, by + 5, label, statusColor)
        UI.text(bx + 9 + labelW + 10, by + 5, hint, UI.COLORS.muted)
    end

    -- Bottom archetype switcher (y = 704..720)
    local slotW = 1280 / #Archetypes.LIST
    for i, def in ipairs(Archetypes.LIST) do
        local sx = (i - 1) * slotW
        local selected = (i == currentArchetypeIdx)
        local hovered = my >= 704 and mx >= sx and mx < sx + slotW
        if selected then
            love.graphics.setColor(0.12, 0.38, 0.52, 1.0)
        elseif hovered then
            love.graphics.setColor(0.15, 0.18, 0.24, 1.0)
        else
            love.graphics.setColor(0.10, 0.12, 0.16, 1.0)
        end
        love.graphics.rectangle("fill", sx + 1, 705, slotW - 2, 14, 2, 2)
        if selected then
            love.graphics.setColor(UI.COLORS.accent)
            love.graphics.rectangle("fill", sx + 4, 705, slotW - 8, 2, 1, 1)
        end
        love.graphics.setColor(selected and UI.COLORS.accent or UI.COLORS.dim, selected and 1.0 or 0.4)
        love.graphics.rectangle("line", sx + 1, 705, slotW - 2, 14, 2, 2)
        local keyText = "[" .. def.key .. "]"
        love.graphics.setColor(selected and UI.COLORS.key or UI.COLORS.dim)
        love.graphics.print(keyText, sx + 6, 705)
        local kw = font:getWidth(keyText)
        love.graphics.setColor(selected and UI.COLORS.text or UI.COLORS.muted)
        love.graphics.print(def.name, sx + 6 + kw + 4, 705)
    end

    -- Aim reticle
    if player.alive then
        if my >= 32 and my < 704 then
            love.graphics.setColor(0.45, 0.95, 1.0, 0.75)
            love.graphics.circle("line", mx, my, 5)
        end
    end

    -- End-state banner
    local defeated = not player.alive
    local objectiveActive = objective and objective.state ~= "disabled"
    local objectiveWon = objectiveActive and objective:isWon()
    local legacyCleared = (not objectiveActive) and (#enemies > 0 and aliveEnemies == 0)
    if defeated or objectiveWon or legacyCleared then
        local accent = defeated and UI.COLORS.danger or UI.COLORS.good
        local rect = { x = 330, y = 318, w = 620, h = 64 }
        UI.panel(rect, accent)
        UI.setColor(accent)
        love.graphics.setFont(UI.font(14))
        local title = defeated and "PLAYER DEFEATED"
            or (objectiveWon and "BONE RECOVERED" or "ALL ENEMIES CLEARED")
        love.graphics.printf(title, rect.x, rect.y + 12, rect.w, "center")
        love.graphics.setFont(font)
        UI.setColor(UI.COLORS.muted)
        local actions = defeated
            and "[R] Respawn · [C] Configure Enemies"
            or "[R] Reset · [C] Configure Enemies · [F2] Spawn More"
        love.graphics.printf(actions, rect.x, rect.y + 36, rect.w, "center")
    end
end

local function drawMenu()
    love.graphics.setFont(UI.font(12))
    love.graphics.clear(0.05, 0.06, 0.09)

    -- Header band
    love.graphics.setColor(0.08, 0.11, 0.16, 0.95)
    love.graphics.rectangle("fill", 0, 0, 1280, 156)
    love.graphics.setColor(0.20, 0.26, 0.36, 1.0)
    love.graphics.rectangle("fill", 0, 0, 1280, 4)
    UI.setColor(UI.COLORS.accent, 0.55)
    love.graphics.rectangle("fill", 0, 154, 1280, 2)

    local prevFont = love.graphics.getFont()
    love.graphics.setFont(UI.font(26))
    UI.setColor(UI.COLORS.text)
    love.graphics.printf("TRAVERSAL AI", 0, 42, 1280, "center")
    love.graphics.setFont(UI.font(14))
    UI.setColor(UI.COLORS.accent)
    love.graphics.printf("PLATFORMER SHOWCASE", 0, 82, 1280, "center")
    love.graphics.setFont(prevFont)
    UI.setColor(UI.COLORS.muted)
    love.graphics.printf("Select a level to play", 0, 118, 1280, "center")

    -- Level list card
    local panel = { x = 392, y = 188, w = 496, h = #menuEntries * 44 + 60 }
    UI.panel(panel, UI.COLORS.border)
    UI.title(panel, ("LEVELS · %d"):format(#menuEntries), UI.COLORS.border)

    local mx, my = love.mouse.getPosition()
    local font = love.graphics.getFont()
    for i, entry in ipairs(menuEntries) do
        local r = menuEntryRect(i)
        local selected = (i == menuIndex)
        local hovered = mx >= r.x and mx <= r.x + r.w and my >= r.y and my <= r.y + r.h
        if selected then
            UI.setColor(UI.COLORS.rowActive)
        elseif hovered then
            UI.setColor({ 0.15, 0.18, 0.26, 0.95 })
        else
            UI.setColor(UI.COLORS.row)
        end
        love.graphics.rectangle("fill", r.x, r.y, r.w, r.h, 4, 4)
        if selected then
            UI.setColor(UI.COLORS.accent)
            love.graphics.rectangle("fill", r.x, r.y + 5, 3, r.h - 10, 1, 1)
        end
        UI.setColor(selected and UI.COLORS.accent or UI.COLORS.dim, 0.75)
        love.graphics.rectangle("line", r.x, r.y, r.w, r.h, 4, 4)

        local label = entry.file and ("Level · " .. entry.name) or entry.name
        UI.text(r.x + 20, r.y + 11, label, selected and UI.COLORS.text or UI.COLORS.muted)
        local tag = entry.file and "SAVED" or "BUILT-IN"
        local tagW = font:getWidth(tag)
        UI.text(r.x + r.w - 18 - tagW, r.y + 11, tag, selected and UI.COLORS.key or UI.COLORS.dim)
        if selected then
            UI.setColor(UI.COLORS.accent)
            love.graphics.polygon("fill",
                r.x + 10, r.y + 13,
                r.x + 10, r.y + 23,
                r.x + 17, r.y + 18)
        end
    end

    -- Controls reminder and footer hints
    UI.setColor(UI.COLORS.dim, 0.9)
    love.graphics.printf("A/D Move · W/Up/Space Jump · J/Click Attack · C Configure", 0, 636, 1280, "center")
    UI.divider(440, 660, 400, 0.30)
    local hints = {
        { "W/S", "Select" },
        { "Enter", "Play" },
        { "Mouse", "Click a level" },
    }
    local hintW = UI.hintsWidth(hints, 24)
    UI.hints((1280 - hintW) * 0.5, 672, hints, 24)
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

    if objective then
        objective:drawDoghouse()
        if foresightHeld then
            objective:drawForesight()
        end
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

    if objective then
        objective:drawBoneAndCarrier()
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
