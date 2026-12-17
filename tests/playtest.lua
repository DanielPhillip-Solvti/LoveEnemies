local Sim = require("src.sim")
local Autoplayer = require("src.autoplayer")

local Playtest = {}

function Playtest.run(data, opts)
    opts = opts or {}
    if love and love.math and love.math.setRandomSeed then
        love.math.setRandomSeed(opts.seed or 12345)
    end
    local sim = Sim.new(data, opts)
    local bot = Autoplayer.new(sim)
    local dt = opts.dt or (1 / 60)
    local maxTime = opts.maxTime or 75
    local frames = math.floor(maxTime / dt + 0.5)
    local events = {}
    local lastState = sim.objective.state
    local minHp = sim.player.hp
    local maxDevicesUsed = 0
    local devicesUsed = {}
    local activeChannels = {}
    local capturedSeen = {}
    local captures = 0

    for frame = 1, frames do
        local intent = bot:update(dt)
        sim:step(dt, intent)
        sim.time = frame * dt
        if sim.hazards and sim.hazards.latched then
            for _, ch in ipairs({ "A", "B", "C", "D" }) do
                if sim.hazards.latched[ch] and not devicesUsed[ch] then
                    devicesUsed[ch] = true
                    maxDevicesUsed = maxDevicesUsed + 1
                    events[#events + 1] = string.format("%.2fs channel %s LATCHED", sim.time, ch)
                end
            end
        end
        if sim.hazards and sim.hazards.channelOn then
            for _, ch in ipairs({ "A", "B", "C", "D" }) do
                if sim.hazards.channelOn[ch] and not activeChannels[ch] then
                    activeChannels[ch] = true
                    events[#events + 1] = string.format("%.2fs channel %s ACTIVE", sim.time, ch)
                end
            end
        end
        for _, enemy in ipairs(sim.enemies) do
            if enemy.captured and not capturedSeen[enemy.id] then
                capturedSeen[enemy.id] = true
                captures = captures + 1
                events[#events + 1] = string.format("%.2fs enemy#%d CAPTURED", sim.time, enemy.id)
            end
        end
        if opts.trace and (frame % 60 == 0) then
            local p = sim.player
            local obj = sim.objective
            local b = obj.bone
            local h = obj.holder
            print(string.format("    [trace %s] t=%.1f p=(%.0f,%.0f) v=(%.0f,%.0f) grd=%s hp=%.0f obj=%s holder=%s bone=%s mission=%s focus=%s dev=%s",
                opts.trace, sim.elapsed, p.x, p.y, p.vx, p.vy, tostring(p.onGround), p.hp,
                tostring(obj.state),
                h and string.format("%s@%.0f,%.0f", h.team, h.x, h.y) or "nil",
                b and string.format("%.0f,%.0f grd=%s", b.x, b.y, tostring(b.onGround)) or "nil",
                tostring(bot.lastMissionKind), bot.lastFocus and string.format("%.0f,%.0f", bot.lastFocus.x, bot.lastFocus.y) or "nil",
                bot.device and (bot.device.kind .. ":" .. tostring(bot.device.channel)) or "nil"))
        end
        local state = sim.objective.state
        if state ~= lastState then
            events[#events + 1] = string.format("%.2fs objective %s -> %s", sim.time, lastState, state)
            lastState = state
        end
        minHp = math.min(minHp, sim.player.hp)
        if sim.objective:isWon() and not opts.noEarlyStop then
            break
        end
        if not sim.player.alive and not opts.noEarlyStop then
            break
        end
    end

    local aliveEnemies = 0
    for _, e in ipairs(sim.enemies) do
        if e.alive then aliveEnemies = aliveEnemies + 1 end
    end

    return {
        won = sim.objective:isWon(),
        defeated = not sim.player.alive,
        time = sim.time,
        elapsed = sim.elapsed,
        hp = sim.player.hp,
        maxHp = sim.player.maxHp,
        minHp = minHp,
        enemiesAlive = aliveEnemies,
        enemiesTotal = #sim.enemies,
        channelsUsed = maxDevicesUsed,
        latched = devicesUsed,
        activeChannels = activeChannels,
        captures = captures,
        events = events,
        log = bot.log,
        trace = opts.trace and true or nil,
        sim = sim,
        bot = bot,
    }
end

function Playtest.newBot(sim)
    return Autoplayer.new(sim)
end

return Playtest
