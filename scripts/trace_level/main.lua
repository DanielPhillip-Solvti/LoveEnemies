-- Headless single-level trace for debugging the autoplayer on one level.
-- Usage (from repo root): love scripts/trace_level <level_id> [options]
--   --max <s>      stop after this many simulated seconds (default: the level's
--                  autoplayTimeLimit, else 60)
--   --every <n>    print a state line every n frames (default 60 = 1s)
--   --seed <n>     random seed (default 12345, same as the playthrough test)
--   --quiet        only print the summary, events and bot log
--   --list         list built-in level ids
-- Each state line shows the player, objective, bot mission/focus/device,
-- channels (on/latched), gates, lure, and every enemy's position/AI state.
-- The summary prints playthrough events and the bot's decision log
-- (`bot.log`: device picks, remote presses, ...). Exit code 0 on win, 1 otherwise.
local repoRoot = love.filesystem.getSource() .. "/../.."
package.path = repoRoot .. "/?.lua;" .. package.path

local Levels = require("src.levels")
local Sim = require("src.sim")
local Autoplayer = require("src.autoplayer")

local function parseArgs(arg)
    local opts = { max = nil, every = 60, seed = 12345, quiet = false }
    local i = 1
    while i <= #arg do
        local a = arg[i]
        if a == "--max" then opts.max = tonumber(arg[i + 1]); i = i + 1
        elseif a == "--every" then opts.every = tonumber(arg[i + 1]); i = i + 1
        elseif a == "--seed" then opts.seed = tonumber(arg[i + 1]); i = i + 1
        elseif a == "--quiet" then opts.quiet = true
        elseif a == "--list" then opts.list = true
        elseif a:sub(1, 2) ~= "--" and not opts.id then opts.id = a
        end
        i = i + 1
    end
    return opts
end

local function stateLine(sim, bot)
    local p = sim.player
    local obj = sim.objective
    local hz = sim.hazards
    local ch = {}
    for _, c in ipairs({ "A", "B", "C", "D" }) do
        if hz.channelOn[c] or hz.latched[c] then
            ch[#ch + 1] = c .. (hz.channelOn[c] and "+" or "-") .. (hz.latched[c] and "L" or "")
        end
    end
    local gates = {}
    for _, h in ipairs(hz.list) do
        if h.kind == "gate" then
            gates[#gates + 1] = string.format("%s%s:%s", h.channel ~= "" and h.channel or "?",
                h.invert and "i" or "", h.open and "open" or "shut")
        end
    end
    local lure = sim.lure
    local lureStr = "-"
    if lure and lure:isEnabled() then
        lureStr = string.format("%s left=%d%s", lure.flying and "fly" or (lure.active and "on" or "idle"),
            lure.usesLeft, (lure.flying or lure.active) and string.format("@%.0f,%.0f", lure.x, lure.y) or "")
    end
    local es = {}
    for i, e in ipairs(sim.enemies) do
        if e.alive then
            es[#es + 1] = string.format("e%d(%.0f,%.0f %s%s%s)", i, e.x, e.y, e.boss and e.boss:describe() or e.ai and e.ai.state or "?",
                e.captured and " CAUGHT" or "", obj.holder == e and " BONE" or "")
        else
            es[#es + 1] = string.format("e%d(dead)", i)
        end
    end
    local focus = bot.lastFocus
    return string.format("t=%5.1f p=(%.0f,%.0f) hp=%.0f grd=%s obj=%s m=%s focus=%s dev=%s ch=[%s] gates=[%s] lure=%s | %s",
        sim.elapsed, p.x, p.y, p.hp, p.onGround and "y" or "n", tostring(obj.state),
        tostring(bot.lastMissionKind), focus and string.format("%.0f,%.0f", focus.x, focus.y) or "-",
        bot.device and (bot.device.kind .. ":" .. tostring(bot.device.channel)) or "-",
        table.concat(ch, " "), table.concat(gates, " "), lureStr,
        (sim.chase and sim.chase:describe() .. " | " or "") .. table.concat(es, " "))
end

function love.load(arg)
    local opts = parseArgs(arg)
    if opts.list or not opts.id then
        for _, e in ipairs(Levels.builtinEntries()) do
            print(e.id)
        end
        if not opts.id and not opts.list then
            print("usage: love scripts/trace_level <level_id> [--max s] [--every frames] [--seed n] [--quiet]")
        end
        love.event.quit(opts.list and 0 or 1)
        return
    end
    local data = Levels.builtinData(opts.id)
    -- default: the level's own autoplay budget (multi-act levels declare a longer one)
    opts.max = opts.max or (data and data.autoplayTimeLimit) or 60
    if not data then
        print("unknown level id: " .. opts.id .. " (use --list)")
        love.event.quit(1)
        return
    end
    love.math.setRandomSeed(opts.seed)
    local sim = Sim.new(data)
    local bot = Autoplayer.new(sim)
    local dt = 1 / 60
    local frame, lastState = 0, sim.objective.state
    local events = {}
    local activeSeen = {}
    while sim.elapsed < opts.max and not sim.objective:isWon() and sim.player.alive do
        sim:step(dt, bot:update(dt))
        frame = frame + 1
        for _, c in ipairs({ "A", "B", "C", "D" }) do
            local on = sim.hazards.channelOn[c] == true
            if on ~= (activeSeen[c] or false) then
                activeSeen[c] = on
                events[#events + 1] = string.format("%.2fs channel %s %s", sim.elapsed, c, on and "ON" or "OFF")
            end
        end
        if sim.objective.state ~= lastState then
            events[#events + 1] = string.format("%.2fs objective %s -> %s", sim.elapsed, lastState, sim.objective.state)
            lastState = sim.objective.state
        end
        if not opts.quiet and frame % opts.every == 0 then
            print(stateLine(sim, bot))
        end
    end
    local won = sim.objective:isWon()
    local status = won and "WON" or (sim.player.alive and "STUCK" or "DEFEATED")
    print(string.format("RESULT %s %s t=%.1fs hp=%.0f/%d", opts.id, status, sim.elapsed, sim.player.hp, sim.player.maxHp))
    print(stateLine(sim, bot))
    for _, ev in ipairs(events) do
        print("  EVENT " .. ev)
    end
    for _, l in ipairs(bot.log) do
        print("  BOT " .. l)
    end
    love.event.quit(won and 0 or 1)
end
