-- Nav graph cache keyed by gate layout.
--
-- A full NavGraph bake costs 5-45ms (it samples collision along thousands of
-- jump/fly arcs), and gates change the layout every time a lever, plate, net
-- capture or pulse flips a channel. Rebuilding on every flip caused visible
-- frame hitches. The tile layout is fixed while playing, so a graph depends
-- only on which gates are closed: cache one graph per closed-gate set, and
-- pre-bake (time-sliced, in a coroutine) the layouts one gate channel flip
-- away so the next flip just swaps graphs.
--
-- A cached graph is re-activated against the live tilemap and platforms, so it
-- is identical to what NavGraph.new would build at that moment.
local NavGraph = require("src.navgraph")

local NavCache = {}
NavCache.__index = NavCache

NavCache.MAX_ENTRIES = 32
-- Seconds of synchronous pre-bake allowed at level start.
NavCache.START_BUDGET = 0.3

local function now()
    if love and love.timer and love.timer.getTime then
        return love.timer.getTime()
    end
    return os.clock()
end

function NavCache.key(solids)
    if not solids or #solids == 0 then
        return ""
    end
    local parts = {}
    for i, r in ipairs(solids) do
        parts[i] = string.format("%.2f,%.2f,%.2f,%.2f", r.x1, r.y1, r.x2, r.y2)
    end
    return table.concat(parts, ";")
end

function NavCache.new(tilemap, platforms)
    local self = setmetatable({}, NavCache)
    self.tilemap = tilemap
    self.platforms = platforms
    self.entries = {}
    self.order = {}
    self.jobs = {}      -- key -> { co = coroutine, solids = ... }
    self.jobOrder = {}
    self.deadline = math.huge
    self.stats = { bakes = 0, hits = 0, prebakes = 0, finishedJobs = 0 }
    return self
end

function NavCache:store(key, graph)
    if not self.entries[key] then
        self.order[#self.order + 1] = key
        while #self.order > NavCache.MAX_ENTRIES do
            local old = table.remove(self.order, 1)
            self.entries[old] = nil
        end
    end
    self.entries[key] = graph
end

function NavCache:runJob(key, deadline)
    local job = self.jobs[key]
    if not job then
        return nil
    end
    self.deadline = deadline
    local ok, err = coroutine.resume(job.co)
    self.deadline = math.huge
    if not ok then
        self.jobs[key] = nil
        error(err)
    end
    if coroutine.status(job.co) == "dead" then
        self.jobs[key] = nil
        for i, k in ipairs(self.jobOrder) do
            if k == key then
                table.remove(self.jobOrder, i)
                break
            end
        end
        self:store(key, job.graph)
        self.stats.finishedJobs = self.stats.finishedJobs + 1
        return job.graph
    end
    return nil
end

function NavCache:startJob(key, solids)
    if self.entries[key] or self.jobs[key] then
        return
    end
    local tilemap = self.tilemap
    -- Bake against a view of the tilemap with the hypothetical gate solids.
    local view = setmetatable({ dynamicSolids = solids }, { __index = tilemap })
    local job = { solids = solids }
    local cache = self
    local function yieldFn()
        if now() >= cache.deadline then
            coroutine.yield()
        end
    end
    job.co = coroutine.create(function()
        job.graph = NavGraph.new(view, self.platforms, { yield = yieldFn })
        job.graph.tilemap = tilemap
    end)
    self.jobs[key] = job
    self.jobOrder[#self.jobOrder + 1] = key
end

-- Graph for the live gate layout (tilemap.dynamicSolids). Returns the graph and
-- whether it came from the cache (or a finished pre-bake) rather than a
-- synchronous full bake.
function NavCache:get()
    local key = NavCache.key(self.tilemap.dynamicSolids)
    local graph = self.entries[key]
    local cached = graph ~= nil
    if not graph and self.jobs[key] then
        -- Already part-baked in the background: finish it now.
        graph = self:runJob(key, math.huge)
        cached = true
    end
    if graph then
        self.stats.hits = self.stats.hits + 1
    else
        graph = NavGraph.new(self.tilemap, self.platforms)
        self.stats.bakes = self.stats.bakes + 1
        self:store(key, graph)
    end
    graph:activate(self.tilemap)
    self.active = graph
    return graph, cached
end

-- Queue pre-bakes for every layout one or two gate-channel flips away from
-- the current channel state, then spend up to `budget` seconds advancing them.
-- Call with a larger budget once at level start (a loading moment).
function NavCache:prebake(hazards, budget)
    if not hazards or not budget or budget <= 0 then
        return
    end
    local channelOn = hazards.channelOn or {}
    local sig = {}
    for _, ch in ipairs(hazards:gateChannels()) do
        sig[#sig + 1] = ch .. (channelOn[ch] and "1" or "0")
    end
    sig = table.concat(sig)
    if sig ~= self.lastSig then
        self.lastSig = sig
        -- Single flips first (a lever, plate or capture), then pairs (one
        -- bark can ring two sensors; a plate press can also latch a pulse).
        local chans = hazards:gateChannels()
        local flipSets = {}
        for i = 1, #chans do
            flipSets[#flipSets + 1] = { chans[i] }
        end
        for i = 1, #chans do
            for j = i + 1, #chans do
                flipSets[#flipSets + 1] = { chans[i], chans[j] }
            end
        end
        for _, set in ipairs(flipSets) do
            local flipped = {}
            for k, v in pairs(channelOn) do
                flipped[k] = v
            end
            for _, ch in ipairs(set) do
                flipped[ch] = not channelOn[ch]
            end
            local solids = hazards:predictGateSolids(flipped)
            local key = NavCache.key(solids)
            if not self.entries[key] and not self.jobs[key] then
                self:startJob(key, solids)
                self.stats.prebakes = self.stats.prebakes + 1
            end
        end
    end
    local deadline = now() + budget
    while #self.jobOrder > 0 and now() < deadline do
        self:runJob(self.jobOrder[1], deadline)
    end
    -- A background bake re-points platforms at its own nodes; restore them.
    if self.active then
        for _, node in ipairs(self.active.platformNodes) do
            node.platform.navNode = node
        end
    end
end

function NavCache:pendingJobs()
    return #self.jobOrder
end

return NavCache
