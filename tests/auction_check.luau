--[[
	THE AUCTION HOUSE, ACROSS SERVERS (server/AuctionHouse):
		lune run tests/auction_check              (FUZZ=<ops> SEEDS=<n> to change the fuzz)

	Several simulated servers share fake Roblox services that keep Roblox's semantics:
	  - DataStore: UpdateAsync runs its transform on a copy of the stored value, may run it again
	    when another server wrote first (a conflict), cancels on nil, round-trips every value
	    through JSON (a mixed or sparse table is an error), can fail before it writes or AFTER it
	    wrote (the ambiguous error), has a per-server request budget; GetAsync is cached for 4s
	    on each server
	  - OrderedDataStore: integer values, sorted pages
	  - MemoryStore SortedMap / HashMap: TTLs on the virtual clock, a memory quota, a request
	    budget, a range read of at most 200, failures
	  - MessagingService: best effort (messages are dropped)
	  - ProfileStore: a session-locked profile per player; Save() writes after a delay and fires
	    OnAfterSave with what was saved; a crashed server's unsaved changes are lost
	Every server call yields on a virtual clock, and a scheduler interleaves the servers' threads
	(randomly in the fuzz), so two servers really do race. A server can CRASH at any point (its
	threads stop, its memory is gone, its players' locks are released).

	  - list, buy out, bid, outbid refunds, a win, an expiry, cancel (and cancel refused once bid)
	  - an offline seller paid on their next join, on another server
	  - two servers buying the same listing at once: exactly one wins, the other gets their money
	  - a server crashing between every pair of steps (sell: after the save, after the create;
	    buy: after the save, after the listing took it, after the delivery, before the ack): the
	    next server to touch it finishes the job, nothing doubled, nothing lost
	  - the ambiguous error (it wrote, then failed): the retry sees its own work
	  - the fee taken (10%), the deposit back on a sale and kept otherwise
	  - enchants, stars and shine kept through a sale
	  - search: kind, class, family, grade, stars, shiny, enchant, element, price range, sorts,
	    pages
	  - the old market's escrow and wallet come home
	  - the per-server stand-in works, and says so; a live server without stores is closed
	  - the city's stand: built on the real Market Street, its prompt (B) opens the house, and it
	    stands clear of every stall and the gate
	  - FUZZ: random lists, bids, buyouts, cancels, opens, time jumps, players moving between
	    servers, crashes and store faults, then everything settled: every weapon exists exactly
	    once, every crystal and core is there, and the money is what it was less the fees and the
	    kept deposits
]]

local roblox = require("@lune/roblox")
local process = require("@lune/process")
local serde = require("@lune/serde")
local Loader = require("./loader")

local fails = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if ok or detail == nil then "" else ": " .. tostring(detail)))
	if not ok then
		fails += 1
	end
end
local errors = {}
local warnings = {}

-- ── a seeded random ─────────────────────────────────────────────────────────
local seedState = 12345
local function rnd(): number
	seedState = (seedState * 1103515245 + 12345) % 2147483648
	return seedState / 2147483648
end
local function rint(a: number, b: number): number
	return a + math.floor(rnd() * (b - a + 1))
end
local function pick(list: { any }): any
	return list[rint(1, #list)]
end

local function deepCopy(v: any): any
	if type(v) ~= "table" then
		return v
	end
	local o = {}
	for k, x in v do
		o[k] = deepCopy(x)
	end
	return o
end
-- what Roblox's stores do to a value: JSON, and back. A table that is neither an array nor a
-- string-keyed dictionary (or holds a function, NaN, a sparse array) is refused, like Roblox does
local function storable(v: any, path: string)
	local t = type(v)
	if t == "number" then
		assert(v == v and v ~= math.huge and v ~= -math.huge, "a NaN or infinite number at " .. path)
	elseif t == "table" then
		local n, strings, ints = 0, 0, 0
		for k in v do
			n += 1
			if type(k) == "string" then
				strings += 1
			elseif type(k) == "number" and k == math.floor(k) and k >= 1 then
				ints += 1
			else
				error("a key that is neither a string nor an array index at " .. path)
			end
		end
		assert(strings == 0 or ints == 0, "a mixed table at " .. path)
		if ints > 0 then
			assert(#v == ints, "a sparse array at " .. path)
		end
		for k, x in v do
			storable(x, path .. "." .. tostring(k))
		end
	elseif t ~= "string" and t ~= "boolean" and t ~= "nil" then
		error("a " .. t .. " at " .. path)
	end
end
local function roundTrip(v: any): (any, number)
	if v == nil then
		return nil, 0
	end
	storable(v, "value")
	local json = serde.encode("json", v)
	return serde.decode("json", json), #json
end

-- ── the virtual clock and the scheduler ─────────────────────────────────────
local BASE_TIME = 1800000000
local Sched = { now = 0, waiting = {}, seq = 0, random = false, steps = 0 }
local current: any = nil
local defaultServer: any = { name = "main", alive = true }
local function resume(th: any, ...)
	local prev = current
	current = th
	local ok, err = coroutine.resume(th.co, ...)
	current = prev
	if not ok then
		table.insert(errors, tostring(err) .. "\n" .. debug.traceback(th.co))
	end
end
local function newThread(server: any, fn: any): any
	Sched.seq += 1
	return { co = if type(fn) == "thread" then fn else coroutine.create(fn), server = server, wake = Sched.now, seq = Sched.seq }
end
-- yield this thread for dt (the main thread can't: it just goes on)
local function hop(dt: number)
	local th = current
	if not th or not coroutine.isyieldable() then
		return
	end
	th.wake = Sched.now + dt
	Sched.seq += 1
	th.seq = Sched.seq
	table.insert(Sched.waiting, th)
	coroutine.yield()
	if not th.server.alive then
		-- (a crashed server's threads never come back)
		coroutine.yield()
	end
end
local function spawnOn(server: any, fn: any, ...)
	local th = newThread(server, fn)
	resume(th, ...)
	return th
end
local Task = {}
function Task.spawn(fn: any, ...)
	local th = spawnOn(if current then current.server else defaultServer, fn, ...)
	return th.co
end
function Task.defer(fn: any, ...)
	local th = newThread(if current then current.server else defaultServer, fn)
	local args = table.pack(...)
	th.start = args
	table.insert(Sched.waiting, th)
	return th.co
end
function Task.delay(t: number, fn: any, ...)
	local th = newThread(if current then current.server else defaultServer, fn)
	th.wake = Sched.now + (t or 0)
	th.start = table.pack(...)
	table.insert(Sched.waiting, th)
	return th.co
end
function Task.wait(t: number?): number
	hop(math.max(0.001, tonumber(t) or 0.03))
	return t or 0
end
function Task.cancel() end
-- run until nothing is left to run (or until(), or the step limit)
function Sched.run(untilFn: (() -> boolean)?, maxSteps: number?): boolean
	local limit = maxSteps or 200000
	for _ = 1, limit do
		if untilFn and untilFn() then
			return true
		end
		local best, bestAt = nil, nil
		local runnable = {}
		local minWake = math.huge
		for i = #Sched.waiting, 1, -1 do
			local th = Sched.waiting[i]
			if not th.server.alive or coroutine.status(th.co) == "dead" then
				table.remove(Sched.waiting, i)
			elseif th.wake <= Sched.now then
				table.insert(runnable, i)
			elseif th.wake < minWake then
				minWake = th.wake
			end
		end
		if #runnable == 0 then
			if minWake == math.huge then
				return if untilFn then untilFn() else true
			end
			Sched.now = minWake
		else
			if Sched.random then
				best = runnable[rint(1, #runnable)]
			else
				for _, i in runnable do
					local th = Sched.waiting[i]
					if not bestAt or th.wake < bestAt.wake or (th.wake == bestAt.wake and th.seq < bestAt.seq) then
						best, bestAt = i, th
					end
				end
			end
			local th = table.remove(Sched.waiting, best)
			Sched.steps += 1
			if th.start then
				local args = th.start
				th.start = nil
				resume(th, table.unpack(args, 1, args.n))
			else
				resume(th)
			end
		end
	end
	return false
end
-- time passes (the threads waiting wake as it does)
function Sched.advance(seconds: number)
	local target = Sched.now + seconds
	Sched.run(function()
		local soonest = math.huge
		for _, th in Sched.waiting do
			if th.server.alive and coroutine.status(th.co) ~= "dead" then
				soonest = math.min(soonest, th.wake)
			end
		end
		return soonest > target
	end)
	Sched.now = math.max(Sched.now, target)
end
local function osTime(): number
	return BASE_TIME + math.floor(Sched.now)
end
local function osClock(): number
	return Sched.now
end
local function latency(): number
	return 0.02 + rnd() * 0.18
end

-- ── a signal (ProfileStore's OnAfterSave) ───────────────────────────────────
local function signal()
	local s = { fns = {} }
	function s:Connect(fn)
		local entry = { fn = fn }
		table.insert(self.fns, entry)
		return {
			Disconnect = function()
				local at = table.find(s.fns, entry)
				if at then
					table.remove(s.fns, at)
				end
			end,
		}
	end
	function s:Fire(...)
		for _, e in table.clone(self.fns) do
			e.fn(...)
		end
	end
	return s
end

-- ── the shared fakes of Roblox's services ───────────────────────────────────
local World = {
	ds = { data = {}, version = {} }, -- DataStore
	ordered = {}, -- OrderedDataStore
	maps = {}, -- MemoryStore sorted maps / hash maps: [name] = { [key] = entry }
	mem = { used = 0, quota = 64 * 1024 + 1024 * 40, requests = 0, minute = -1 },
	subs = {}, -- MessagingService
	faults = { dsBefore = 0, dsAfter = 0, mem = 0, drop = 0 },
	hook = nil, -- hook(server, key, phase) -> "crash" | nil
	stats = { updates = 0, conflicts = 0, ambiguous = 0, refusedBefore = 0, dropped = 0, memFail = 0, throttled = 0 },
}

local crashServer -- forward
-- a thread on a server that has just crashed stops here, forever
local function die(server: any)
	crashServer(server)
	if current and coroutine.isyieldable() then
		coroutine.yield()
	end
	error("crashed")
end

local function fakeDataStore(server: any)
	local cache = {} -- GetAsync's 4-second cache on this server
	local ds = {}
	local function budget()
		local minute = math.floor(Sched.now / 60)
		if server.budgetMinute ~= minute then
			server.budgetMinute = minute
			server.budgetLeft = 60 + 10 * 10
		end
		if server.budgetLeft <= 0 then
			World.stats.throttled += 1
			error("DataStore request was throttled (budget)")
		end
		server.budgetLeft -= 1
	end
	function ds.UpdateAsync(_, key: string, fn: (any, any) -> any)
		assert(type(key) == "string" and #key <= 50, "a DataStore key of at most 50 characters")
		budget()
		hop(latency())
		if World.hook and World.hook(server, key, "before") == "crash" then
			die(server)
		end
		if rnd() < World.faults.dsBefore then
			World.stats.refusedBefore += 1
			error("DataStore request failed (before it wrote)")
		end
		for _ = 1, 20 do
			local v0 = World.ds.version[key] or 0
			local stored = World.ds.data[key]
			local new = fn(deepCopy(stored), nil)
			-- (the trip to write: another server may get there first)
			hop(latency())
			if not server.alive then
				coroutine.yield()
			end
			if (World.ds.version[key] or 0) ~= v0 then
				World.stats.conflicts += 1
				continue
			end
			if new == nil then
				return nil
			end
			local saved, size = roundTrip(new)
			assert(size <= 4 * 1024 * 1024, "a DataStore value of at most 4MB")
			World.ds.data[key] = saved
			World.ds.version[key] = v0 + 1
			World.stats.updates += 1
			cache[key] = { at = Sched.now, v = deepCopy(saved) }
			if World.hook and World.hook(server, key, "after") == "crash" then
				die(server)
			end
			if rnd() < World.faults.dsAfter then
				World.stats.ambiguous += 1
				error("DataStore request timed out (it wrote)")
			end
			return deepCopy(saved)
		end
		error("DataStore UpdateAsync: too many conflicts")
	end
	function ds.GetAsync(_, key: string)
		budget()
		local c = cache[key]
		if c and Sched.now - c.at < 4 then
			return deepCopy(c.v)
		end
		hop(latency())
		if rnd() < World.faults.dsBefore then
			error("DataStore request failed")
		end
		local v = deepCopy(World.ds.data[key])
		cache[key] = { at = Sched.now, v = deepCopy(v) }
		return v
	end
	return ds
end

local function fakeOrdered(server: any)
	local o = {}
	function o.SetAsync(_, key: string, value: number)
		assert(value == math.floor(value), "an OrderedDataStore value is an integer")
		hop(latency())
		World.ordered[key] = value
	end
	function o.RemoveAsync(_, key: string)
		hop(latency())
		World.ordered[key] = nil
	end
	function o.GetSortedAsync(_, ascending: boolean, pageSize: number, minValue: number?, maxValue: number?)
		assert(pageSize >= 1 and pageSize <= 100, "a page of 1 to 100")
		hop(latency())
		local rows = {}
		for k, v in World.ordered do
			if (minValue == nil or v >= minValue) and (maxValue == nil or v <= maxValue) then
				table.insert(rows, { key = k, value = v })
			end
		end
		table.sort(rows, function(a, b)
			if a.value ~= b.value then
				return if ascending then a.value < b.value else a.value > b.value
			end
			return a.key < b.key
		end)
		local page = {}
		for i = 1, math.min(pageSize, #rows) do
			page[i] = rows[i]
		end
		return { IsFinished = #rows <= pageSize, GetCurrentPage = function()
			return page
		end }
	end
	return o
end

local function memRequest()
	local minute = math.floor(Sched.now / 60)
	if World.mem.minute ~= minute then
		World.mem.minute = minute
		World.mem.requests = 0
	end
	World.mem.requests += 1
	if World.mem.requests > 1000 + 100 * 40 then
		World.stats.throttled += 1
		error("MemoryStore: RequestThrottled")
	end
	if rnd() < World.faults.mem then
		World.stats.memFail += 1
		error("MemoryStore: InternalError")
	end
end
local function memSize(key: string, value: any): number
	local _, size = roundTrip(value)
	return #key + size + 16
end
local function mapOf(name: string)
	World.maps[name] = World.maps[name] or {}
	return World.maps[name]
end
local function memLive(map: any, key: string): any
	local e = map[key]
	if e and e.expires <= Sched.now then
		World.mem.used -= e.size
		map[key] = nil
		return nil
	end
	return e
end
local function memPut(map: any, key: string, value: any, ttl: number, sortKey: any?)
	assert(type(key) == "string" and #key <= 128, "a MemoryStore key of at most 128 characters")
	assert(ttl >= 1 and ttl <= 3888000, "a MemoryStore expiration of 1s to 45 days")
	local saved, json = roundTrip(value)
	assert(json <= 32 * 1024, "a MemoryStore value of at most 32KB")
	local size = #key + json + 16
	local old = map[key]
	local grow = size - (if old then old.size else 0)
	if World.mem.used + grow > World.mem.quota then
		World.stats.memFail += 1
		error("MemoryStore: the experience's memory quota is used up")
	end
	World.mem.used += grow
	map[key] = { value = saved, sortKey = sortKey, expires = Sched.now + ttl, size = size }
end
local function fakeSortedMap(name: string)
	local m = {}
	function m.SetAsync(_, key: string, value: any, ttl: number, sortKey: any?)
		memRequest()
		hop(latency())
		memPut(mapOf(name), key, value, ttl, sortKey)
		return true
	end
	function m.GetAsync(_, key: string)
		memRequest()
		hop(latency())
		local e = memLive(mapOf(name), key)
		return if e then deepCopy(e.value) else nil, if e then e.sortKey else nil
	end
	function m.RemoveAsync(_, key: string)
		memRequest()
		hop(latency())
		local map = mapOf(name)
		local e = map[key]
		if e then
			World.mem.used -= e.size
			map[key] = nil
		end
	end
	function m.UpdateAsync(_, key: string, fn: any, ttl: number)
		memRequest()
		hop(latency())
		local map = mapOf(name)
		for _ = 1, 10 do
			local e = memLive(map, key)
			local before = e
			local new, sortKey = fn(if e then deepCopy(e.value) else nil, if e then e.sortKey else nil)
			hop(latency())
			if map[key] ~= before then
				World.stats.conflicts += 1
				continue
			end
			if new == nil then
				return nil
			end
			memPut(map, key, new, ttl, sortKey)
			return deepCopy(new), sortKey
		end
		error("MemoryStore UpdateAsync: too many conflicts")
	end
	function m.GetRangeAsync(_, _dir: any, count: number, lower: any?, upper: any?)
		assert(count >= 1 and count <= 200, "a range of 1 to 200")
		memRequest()
		hop(latency())
		local map = mapOf(name)
		local rows = {}
		for k in table.clone(map) do
			local e = memLive(map, k)
			if e then
				table.insert(rows, { key = k, value = e.value, sortKey = e.sortKey })
			end
		end
		local function less(a: any, b: any): boolean
			if a.sortKey ~= b.sortKey then
				if a.sortKey == nil then
					return false
				elseif b.sortKey == nil then
					return true
				end
				return a.sortKey < b.sortKey
			end
			return a.key < b.key
		end
		table.sort(rows, less)
		local out = {}
		for _, r in rows do
			if (lower == nil or less(lower, r)) and (upper == nil or less(r, upper)) then
				table.insert(out, { key = r.key, value = deepCopy(r.value), sortKey = r.sortKey })
				if #out >= count then
					break
				end
			end
		end
		return out
	end
	return m
end
local function fakeHashMap(name: string)
	local m = fakeSortedMap(name)
	local h = {}
	function h.UpdateAsync(_, key: string, fn: any, ttl: number)
		return m.UpdateAsync(m, key, function(old: any)
			return fn(old), nil
		end, ttl)
	end
	function h.GetAsync(_, key: string)
		return (m.GetAsync(m, key))
	end
	return h
end
local function fakeMessaging(server: any)
	local ms = {}
	function ms.PublishAsync(_, topic: string, message: any)
		local _, size = roundTrip(message)
		assert(size <= 1024, "a message of at most 1KB")
		hop(latency())
		for _, s in World.subs do
			if s.topic == topic and s.server.alive then
				if rnd() < World.faults.drop then
					World.stats.dropped += 1
				else
					local copy = roundTrip(message)
					local th = newThread(s.server, function()
						s.fn({ Data = copy, Sent = osTime() })
					end)
					th.wake = Sched.now + latency()
					table.insert(Sched.waiting, th)
				end
			end
		end
	end
	function ms.SubscribeAsync(_, topic: string, fn: any)
		hop(latency())
		table.insert(World.subs, { topic = topic, fn = fn, server = server })
		return { Disconnect = function() end }
	end
	return ms
end
local function services(server: any): any
	return {
		mode = "worldwide",
		dataStore = fakeDataStore(server),
		ordered = fakeOrdered(server),
		index = fakeSortedMap("Index"),
		sales = fakeSortedMap("Sales"),
		leases = fakeHashMap("Leases"),
		messaging = fakeMessaging(server),
		budget = function(): number
			local minute = math.floor(Sched.now / 60)
			if server.budgetMinute ~= minute then
				return 60 + 10 * 10
			end
			return server.budgetLeft
		end,
	}
end

-- ── the game's code ─────────────────────────────────────────────────────────
Loader.globals = {
	Instance = roblox.Instance,
	UDim = roblox.UDim,
	UDim2 = roblox.UDim2,
	Vector2 = roblox.Vector2,
	Vector3 = roblox.Vector3,
	CFrame = roblox.CFrame,
	Color3 = roblox.Color3,
	Enum = roblox.Enum,
	Font = roblox.Font,
	NumberSequence = roblox.NumberSequence,
	NumberSequenceKeypoint = roblox.NumberSequenceKeypoint,
	NumberRange = roblox.NumberRange,
	ColorSequence = roblox.ColorSequence,
	ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	TweenInfo = { new = function(...)
		return { ... }
	end },
	task = Task,
	os = setmetatable({ time = function(t)
		if t ~= nil then
			return os.time(t)
		end
		return osTime()
	end, clock = osClock }, { __index = os }),
	warn = function(...)
		local parts = {}
		for i = 1, select("#", ...) do
			table.insert(parts, tostring((select(i, ...))))
		end
		table.insert(warnings, table.concat(parts, " "))
	end,
	game = { GetService = function(_, name)
		if name == "DataStoreService" then
			return { stub = true } -- (no GetDataStore: a test)
		elseif name == "RunService" then
			return { IsStudio = function()
				return false
			end }
		end
		return {}
	end, JobId = "test" },
	Random = { new = function(seed)
		local st = { s = (seed or 7) % 2147483647 + 1 }
		function st:NextNumber(a, b)
			self.s = (self.s * 48271) % 2147483647
			return (a or 0) + self.s / 2147483647 * ((b or 1) - (a or 0))
		end
		function st:NextInteger(a, b)
			return a + math.floor(self:NextNumber() * (b - a + 1))
		end
		return st
	end },
}

local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
process.env.LIFESIM_PACK = "BitLeveling"
local Config = Loader.require(shared.Config)
Config.pack = "BitLeveling"
local Engine = Loader.require(shared.Engine)
local pack = Loader.pack(shared)
local sim = Engine.Sim.new(pack)
local Weapons = Loader.require(shared.Hunter.Weapons)
local Forge = Loader.require(shared.Hunter.Forge)
local serverRoot = Loader.preload(Loader.node("src/server", "Server", nil))
local AuctionHouse = Loader.require(serverRoot.AuctionHouse)
local Stores, Ledger = AuctionHouse.Stores, AuctionHouse.Ledger
local HunterMarket = Loader.require(serverRoot.HunterMarket)
local CFG = AuctionHouse.CONFIG
-- (a trace of every item into and out of a life, to name the step if one is ever doubled)
local trace = {}
do
	local bind = AuctionHouse.Items.bind
	AuctionHouse.Items.bind = function(...)
		local lib = bind(...)
		local give, take = lib.give, lib.take
		lib.give = function(life, item)
			local ok = give(life, item)
			table.insert(trace, string.format("%8.1f give %s -> %s (%s) %s", Sched.now, tostring(item.g or item.k), tostring(life.tag), tostring(ok), debug.traceback("", 2)))
			return ok
		end
		lib.take = function(life, item)
			local ok = take(life, item)
			table.insert(trace, string.format("%8.1f take %s <- %s (%s)", Sched.now, tostring(item.g or item.k), tostring(life.tag), tostring(ok)))
			return ok
		end
		return lib
	end
end

-- ── the profile store (session-locked; a crash loses what wasn't saved) ─────
-- (like ProfileStore: one session a key; a session that ended never saves again, even on the
-- same server; a save after the lock moved writes nothing and reports what's really there)
local Profiles = { durable = {}, owner = {} }
local function openProfile(server: any, uid: number, template: any?): any?
	local key = "Player_" .. uid
	local o = Profiles.owner[key]
	if o and o.server.alive and not o.ended then
		return nil
	end
	local data = deepCopy(Profiles.durable[key]) or deepCopy(template) or {}
	local profile = { Data = data, OnAfterSave = signal(), key = key, server = server, ended = false }
	Profiles.owner[key] = profile
	function profile:IsActive(): boolean
		return Profiles.owner[key] == self and not self.ended and server.alive
	end
	function profile:Save()
		if not self:IsActive() then
			return
		end
		local p = self
		spawnOn(server, function()
			hop(latency())
			if p:IsActive() then
				Profiles.durable[key] = (roundTrip(p.Data))
			end
			p.OnAfterSave:Fire(deepCopy(Profiles.durable[key]))
		end)
	end
	function profile:EndSession()
		if self:IsActive() then
			Profiles.durable[key] = (roundTrip(self.Data))
		end
		self.ended = true
		if Profiles.owner[key] == self then
			Profiles.owner[key] = nil
		end
	end
	return profile
end

-- ── servers, players, requests ──────────────────────────────────────────────
local serverCount = 0
local idCount = 0
local servers = {}
local players = {} -- [uid] = { uid, name, player = <Player>, server = <server>? }
local pushes = {} -- [uid] = { payloads }

local function newServer(opts: any?): any
	serverCount += 1
	local server = { name = "s" .. serverCount, alive = true, budgetLeft = 160, budgetMinute = -1 }
	local S = {
		Content = pack,
		sim = sim,
		Engine = Engine,
		Config = Config,
		handlers = {},
		sessions = {},
		pushTo = function(p: any, payload: any)
			pushes[p.UserId] = pushes[p.UserId] or {}
			table.insert(pushes[p.UserId], payload)
		end,
		lifeResponse = function()
			return {}
		end,
	}
	server.S = S
	local svc = (opts and opts.services) or services(server)
	local store = Stores.wrap(svc, { now = osTime, wait = Task.wait, log = function(...)
		table.insert(warnings, server.name .. ": " .. table.concat({ ... }, " "))
	end })
	spawnOn(server, function()
		server.ah = AuctionHouse.new(S, {
			store = store,
			-- (this is the players' ledger: the city's own people are tests/city_market_check. One part
			-- below has them, where they ask about what a player listed)
			city = if opts and opts.city then nil else false,
			now = osTime,
			clock = osClock,
			jobId = server.name,
			newId = function(prefix: string): string
				idCount += 1
				return string.format("%s%s%07d", prefix, server.name, idCount)
			end,
		})
		local ah = server.ah
		for name, fn in { mkOpen = ah.open, mkSearch = ah.search, mkSell = ah.sell, mkQuick = ah.quickSell, mkCancel = ah.cancel, mkBuy = ah.buy, mkBid = ah.bid, mkClaim = ah.claimNow, mkAnswer = ah.answer, mkCity = ah.citySale } do
			S.handlers[name] = fn
		end
	end)
	Sched.run(function()
		return server.ah ~= nil
	end)
	table.insert(servers, server)
	return server
end
function crashServer(server: any)
	if not server.alive then
		return
	end
	server.alive = false
	for uid, p in players do
		if p.server == server then
			p.server = nil
		end
	end
	for key, o in Profiles.owner do
		if o.server == server then
			o.ended = true
			Profiles.owner[key] = nil
		end
	end
	for i = #Sched.waiting, 1, -1 do
		if Sched.waiting[i].server == server then
			table.remove(Sched.waiting, i)
		end
	end
	for i = #World.subs, 1, -1 do
		if World.subs[i].server == server then
			table.remove(World.subs, i)
		end
	end
end
local function liveServers(): { any }
	local out = {}
	for _, s in servers do
		if s.alive then
			table.insert(out, s)
		end
	end
	return out
end

-- a life with what it needs here: money, a hand, a stash, materials
local function newLifeData(money: number, weapons: { string }?, crystals: number?, cores: { number }?): any
	local life = { alive = true, money = money, gear = {}, stash = {}, mats = { crystals = crystals or 0, cores = cores or { 0, 0, 0, 0, 0, 0 } }, first = "Test", last = "Hunter", age = 30 }
	for i, g in weapons or {} do
		if i == 1 then
			life.gear.weapon = g
		else
			table.insert(life.stash, g)
		end
	end
	return { life = life }
end
local function addPlayer(uid: number, name: string, template: any)
	if template.life then
		template.life.tag = uid
	end
	Profiles.durable["Player_" .. uid] = (roundTrip(template))
	players[uid] = { uid = uid, name = name, player = { UserId = uid, Name = name, DisplayName = name } }
end
local function join(server: any, uid: number): boolean
	local p = players[uid]
	if p.server and p.server.alive then
		return p.server == server
	end
	local profile = openProfile(server, uid)
	if not profile then
		return false
	end
	local session = { openingFinished = true, profile = profile, player = p.player, busy = false }
	server.S.sessions[p.player] = session
	p.server = server
	p.session = session
	spawnOn(server, function()
		server.ah.join(p.player, session)
	end)
	return true
end
local function leave(uid: number)
	local p = players[uid]
	local server = p.server
	if not server or not server.alive then
		p.server = nil
		return
	end
	server.S.sessions[p.player] = nil
	p.session.profile:EndSession()
	p.server = nil
end
local function request(uid: number, action: string, payload: any?): any
	local p = players[uid]
	local fut = { done = false, action = action }
	local server = p.server
	if not server or not server.alive then
		fut.done, fut.res = true, { ok = false, error = "offline" }
		return fut
	end
	local session = p.session
	spawnOn(server, function()
		if session.busy then
			fut.res = { ok = false, error = "busy" }
			fut.done = true
			return
		end
		session.busy = true
		local ok, res = pcall(server.S.handlers[action], p.player, session, payload)
		session.busy = false
		if not ok then
			table.insert(errors, action .. ": " .. tostring(res))
			res = { ok = false, error = "ERROR " .. tostring(res) }
		end
		fut.res = res
		fut.done = true
	end)
	return fut
end
-- a request, run to its answer
local function ask(uid: number, action: string, payload: any?): any
	local fut = request(uid, action, payload)
	Sched.run(function()
		return fut.done
	end)
	return fut.res or { ok = false, error = "no answer" }
end
local function lifeOf(uid: number): any
	local p = players[uid]
	if p.server and p.server.alive and p.session then
		return p.session.profile.Data.life
	end
	local d = Profiles.durable["Player_" .. uid]
	return d and d.life
end
local function dataOf(uid: number): any
	local p = players[uid]
	if p.server and p.server.alive and p.session then
		return p.session.profile.Data
	end
	return Profiles.durable["Player_" .. uid]
end
local function stepAll(rounds: number?)
	for _ = 1, rounds or 1 do
		for _, s in liveServers() do
			spawnOn(s, function()
				s.ah.step()
			end)
		end
		Sched.run()
	end
end
-- time passes with every server doing its background work
local function passTime(seconds: number)
	local target = Sched.now + seconds
	while Sched.now < target do
		local stepSize = math.min(10, target - Sched.now)
		Sched.advance(stepSize)
		stepAll()
	end
end
local function owns(uid: number, gear: string): boolean
	local life = lifeOf(uid)
	return life ~= nil and (life.gear and life.gear.weapon == gear or table.find(life.stash or {}, gear) ~= nil)
end
local function findListing(res: any, gear: string?): any
	for _, r in (res and res.market and res.market.browse and res.market.browse.rows) or {} do
		if gear == nil or r.gear == gear then
			return r
		end
	end
	return nil
end
local function listingRecord(id: string): any
	return World.ds.data["L_" .. id]
end
local function fee(price: number): number
	return (Forge.marketCut(price))
end

local function resetWorld()
	World.ds = { data = {}, version = {} }
	World.ordered = {}
	World.maps = {}
	World.mem.used = 0
	World.subs = {}
	World.faults = { dsBefore = 0, dsAfter = 0, mem = 0, drop = 0 }
	World.hook = nil
	for _, s in servers do
		s.alive = false
	end
	servers = {}
	players = {}
	pushes = {}
	Profiles.durable = {}
	Profiles.owner = {}
	Sched.waiting = {}
	Sched.random = false
end

-- weapons: one of each id (so a duplicate is plain to see)
local GEARS = {}
for _, w in Weapons.list do
	if #GEARS >= 400 then
		break
	end
	for stars = 1, 3 do
		table.insert(GEARS, Weapons.gearId(w.id, stars, false))
	end
end
local ENCHANTED = "w_starfall_edge_3_s+infuse_void5+keen5+leech4+precision5"
assert(Weapons.parse(ENCHANTED), "the enchanted test weapon parses")

print("\n── the ledger's transforms are idempotent ──")
do
	local cut = Forge.marketCut
	local L = Ledger.newListing({ id = "Lx", seller = 1, sname = "A", item = { k = "w", g = GEARS[1] }, mode = "auction", start = 100, buyout = 500, dep = 2, now = 1000, hours = 12 })
	local made, o1 = Ledger.create(nil, L)
	local again, o2 = Ledger.create(deepCopy(made), L)
	check(made and o1 == "created" and again == nil and o2 == "exists", "create makes it once; again, it's there")
	local tomb = Ledger.voidIfMissing(nil, "Ly", 1, 1000)
	local _, o3 = Ledger.create(tomb, Ledger.newListing({ id = "Ly", seller = 1, sname = "A", item = { k = "c", q = 5 }, mode = "fixed", start = 10, dep = 1, now = 1000, hours = 12 }))
	check(o3 == "void", "a tombstone keeps a late listing from ever being made")
	local b1 = Ledger.bid(deepCopy(made), { id = "B1", u = 2, n = "B", a = 100 }, 1100, cut)
	local _, oAgain = Ledger.bid(deepCopy(b1), { id = "B1", u = 2, n = "B", a = 100 }, 1100, cut)
	check(b1 and b1.high.u == 2 and oAgain == "accepted", "a bid goes in once; the same bid again is seen as in")
	local _, oLow = Ledger.bid(deepCopy(b1), { id = "B2", u = 3, n = "C", a = 104 }, 1100, cut)
	local b2, oOk = Ledger.bid(deepCopy(b1), { id = "B3", u = 3, n = "C", a = 105 }, 1100, cut)
	check(oLow == "low" and oOk == "bid" and Ledger.minBid(b1) == 105, "the next bid beats the high bid by 5% (105 over 100)")
	check(#b2.dl == 1 and b2.dl[1].id == "r:B1" and b2.dl[1].money == 100 and b2.dl[1].to == 2, "the beaten bid is owed back at once (a delivery r:<bid>)")
	-- (the detail view's bid chart: the last bids' amounts, kept short, in the index's summary)
	local many = deepCopy(b2)
	for i = 1, 12 do
		many = Ledger.bid(many, { id = "BH" .. i, u = 10 + i, n = "H", a = Ledger.minBid(many) }, 1100, cut) or many
	end
	local sum = Ledger.summary(b2, "x")
	local sumMany = Ledger.summary(many, "x")
	check(sum.bh and #sum.bh == 2 and sum.bh[1] == 100 and sum.bh[2] == 105 and sum.st == 100
		and #sumMany.bh == Ledger.BID_HISTORY and sumMany.bh[#sumMany.bh] == many.high.a,
		string.format("a listing keeps its last %d bids for the chart (in its summary), oldest first", Ledger.BID_HISTORY))
	local v1, ov = Ledger.voidBid(deepCopy(b2), "B9", "Lx", 1100)
	local _, ov2 = Ledger.voidBid(deepCopy(b2), "B3", "Lx", 1100)
	local _, ovLate = Ledger.bid(deepCopy(v1), { id = "B9", u = 4, n = "D", a = 400 }, 1100, cut)
	check(ov == "void" and ov2 == "ok" and ovLate == "void", "a bid made void can never go in; one that went in says so")
	local ended, oe = Ledger.expire(deepCopy(b2), 1000 + 12 * 3600, cut)
	local _, oe2 = Ledger.expire(deepCopy(ended), 1000 + 12 * 3600 + 5, cut)
	check(oe == "sold" and ended.winner == 3 and ended.price == 105 and ended.fee == fee(105) and oe2 == "sold", "the end sells to the high bidder once")
	local box = Ledger.inboxAdd(nil, ended.dl)
	local _, same = Ledger.inboxAdd(deepCopy(box), ended.dl)
	local acked = Ledger.inboxAck(deepCopy(box), { "i:Lx" }, 5000)
	check(box and same == "same" and acked.items["i:Lx"] == nil and acked.items["p:Lx"] ~= nil and acked.done["i:Lx"], "an inbox takes a delivery once; taking one out remembers it")
	local re, readd = Ledger.inboxAdd(deepCopy(acked), { ended.dl[1] })
	check(re == nil and readd == "same", "...and a delivery already taken out isn't put back (a sale settled twice pays once)")
	local _, oc = Ledger.cancel(deepCopy(b2), 1, 1200)
	local c1, oc2 = Ledger.cancel(deepCopy(made), 1, 1200)
	local _, oc3 = Ledger.cancel(deepCopy(c1), 1, 1201)
	check(oc == "bids" and oc2 == "cancelled" and oc3 == "cancelled", "cancel: refused once bid on; done once")
	local okStore = pcall(roundTrip, b2)
	check(okStore, "a listing is a value the DataStore takes (JSON, no mixed tables)")
end

do
print("\n── the basics, on three servers ──")
resetWorld()
local A, B, Cs = newServer(), newServer(), newServer()
local SELL, BUY, BID2 = 101, 102, 103
addPlayer(SELL, "Seller", newLifeData(100000, { GEARS[10], ENCHANTED, GEARS[11], GEARS[12] }, 500, { 0, 0, 0, 20, 0, 0 }))
addPlayer(BUY, "Buyer", newLifeData(2000000, {}))
addPlayer(BID2, "Bidder", newLifeData(2000000, { GEARS[40] }))
join(A, SELL)
join(B, BUY)
join(Cs, BID2)
Sched.run()
-- a fixed price, an enchanted shiny ★★★
local worth = Forge.worth(ENCHANTED)
local dep48 = math.max(1, math.floor(worth * 0.01 * 4 + 0.5))
local m0 = lifeOf(SELL).money
local sold = ask(SELL, "mkSell", { item = { kind = "weapon", gear = ENCHANTED }, mode = "fixed", price = 1000000, hours = 48 })
check(sold.ok and not owns(SELL, ENCHANTED) and lifeOf(SELL).money == m0 - dep48, "a weapon listed leaves the life, and the deposit (4% of its worth for 48h) is taken", sold.error)
local opId = sold.listing
check(dataOf(SELL).auction.out[opId] and dataOf(SELL).auction.out[opId].st == "placed" and Profiles.durable["Player_" .. SELL].auction.out[opId] ~= nil, "the escrow is in the seller's saved profile before the listing exists (placed now)")
local rec = listingRecord(opId)
check(rec and rec.st == "listed" and rec.item.g == ENCHANTED and rec.buyout == 1000000, "the listing is in the DataStore (the truth)")
-- another server sees it
local seen = ask(BUY, "mkOpen", { catalog = true })
local row = findListing(seen, ENCHANTED)
check(row and row.shiny and row.stars == 3 and #row.enchants == 4 and row.price == 1000000 and seen.market.worldwide and seen.market.catalog ~= nil, "another server's browse shows it, stars, shine and four enchants", row and row.price)
-- buy it out from server B
local bm = lifeOf(BUY).money
local bought = ask(BUY, "mkBuy", { id = opId })
Sched.run()
check(bought.ok and owns(BUY, ENCHANTED) and lifeOf(BUY).money == bm - 1000000, "bought out on another server: the weapon is the buyer's, enchants and all, and the price is paid", bought.error)
stepAll(2)
local f = fee(1000000)
check(lifeOf(SELL).money == m0 - dep48 + dep48 + 1000000 - f, string.format("the seller, on server A, is paid the price less the 10%% fee (%d kept) and the deposit back", f), lifeOf(SELL).money - m0)
check(listingRecord(opId).st == "settled" and listingRecord(opId).fee == f, "the listing is settled, and its fee written down")
check(dataOf(SELL).auction.out[opId] == nil and next(dataOf(BUY).auction.out) == nil, "both sides' escrows are closed")
check(not owns(SELL, ENCHANTED) and #dataOf(SELL).auction.locker == 0, "the seller was paid, and only paid (the weapon is the buyer's alone)")
local inboxS = World.ds.data["U_" .. SELL]
check(inboxS and next(inboxS.items) == nil and inboxS.done["p:" .. opId], "the seller's inbox is empty, and remembers the delivery it took")

-- an auction: start 100, buyout 1000, 12h; a bid, a low bid refused, an outbid refund, the win
local g10 = GEARS[10]
local auc = ask(SELL, "mkSell", { item = { kind = "weapon", gear = g10 }, mode = "auction", price = 100, buyout = 1000, hours = 12 })
check(auc.ok, "an auction listed (start 100, buyout 1000, 12 hours)", auc.error)
local aid = auc.listing
Sched.advance(5)
local b1m = lifeOf(BUY).money
local bid1 = ask(BUY, "mkBid", { id = aid, amount = 100 })
check(bid1.ok and lifeOf(BUY).money == b1m - 100, "a bid of 100: the money is held", bid1.error)
Sched.advance(5)
local c0 = lifeOf(BID2).money
local low = ask(BID2, "mkBid", { id = aid, amount = 104 })
check(not low.ok and lifeOf(BID2).money == c0 and string.find(low.error or "", "105", 1, true) ~= nil, "a bid under the minimum (105) is refused with the minimum shown, and nothing is held", low.error)
Sched.advance(2)
local bid2 = ask(BID2, "mkBid", { id = aid, amount = 150 })
Sched.run()
stepAll(2)
check(bid2.ok and lifeOf(BID2).money == c0 - 150 and lifeOf(BUY).money == b1m, "outbid: 150 beats 100, and the first bidder's 100 comes straight back (on their own server)", bid2.error)
local cancelBid = ask(SELL, "mkCancel", { id = aid })
check(not cancelBid.ok and listingRecord(aid).st == "listed", "the seller can't take it back once it's bid on", cancelBid.error)
passTime(12 * 3600 + 60)
check(owns(BID2, g10) and listingRecord(aid).st == "settled" and listingRecord(aid).price == 150, "at the end the high bidder wins it (a sweep on any server ends it)", listingRecord(aid).st)
-- expiry: no bids, it comes back; cancel with no bids works
local g11, g12 = GEARS[11], GEARS[12]
local e1 = ask(SELL, "mkSell", { item = { kind = "weapon", gear = g11 }, mode = "auction", price = 50, hours = 12 })
Sched.advance(2)
local e2 = ask(SELL, "mkSell", { item = { kind = "weapon", gear = g12 }, mode = "fixed", price = 80, hours = 24 })
check(e1.ok and e2.ok and not owns(SELL, g11) and not owns(SELL, g12), "two more listed", e1.error or e2.error)
local mBefore = lifeOf(SELL).money
Sched.advance(2)
local cx = ask(SELL, "mkCancel", { id = e2.listing })
Sched.run()
check(cx.ok and owns(SELL, g12) and lifeOf(SELL).money == mBefore and listingRecord(e2.listing).st == "settled", "cancel with no bids: the weapon comes back, the deposit is kept", cx.error)
passTime(12 * 3600 + 60)
check(owns(SELL, g11) and listingRecord(e1.listing).st == "settled" and listingRecord(e1.listing).why == nil, "no bids by the end: it comes back to the seller")
local hist = ask(SELL, "mkOpen", {}).market.history
local whys = {}
for _, h in hist do
	whys[h.why] = (whys[h.why] or 0) + 1
end
check(whys.sold and whys.expired and whys.cancelled, "the seller's history has the sale, the unsold one and the one taken back")
local hb = ask(BUY, "mkOpen", {}).market.history
local hbw = {}
for _, h in hb do
	hbw[h.why] = true
end
check(hbw.won and hbw.outbid, "the buyer's history has the win and the outbid refund")

-- materials: crystals and cores
local cr0 = lifeOf(SELL).mats.crystals
local mat = ask(SELL, "mkSell", { item = { kind = "crystals", qty = 120 }, mode = "fixed", price = 300, hours = 12 })
Sched.advance(2)
local core = ask(SELL, "mkSell", { item = { kind = "cores", grade = 4, qty = 5 }, mode = "fixed", price = 700, hours = 12 })
check(mat.ok and core.ok and lifeOf(SELL).mats.crystals == cr0 - 120 and lifeOf(SELL).mats.cores[4] == 15, "materials listed: 120 crystals, 5 B-rank cores, out of the life", mat.error or core.error)
Sched.advance(2)
local bc = ask(BUY, "mkBuy", { id = mat.listing })
Sched.advance(2)
local bo = ask(BUY, "mkBuy", { id = core.listing })
Sched.run()
check(bc.ok and bo.ok and lifeOf(BUY).mats.crystals == 120 and lifeOf(BUY).mats.cores[4] == 5, "bought: the crystals and the cores are the buyer's", bc.error or bo.error)

print("\n── SELL NOW: the house buys it on the spot ──")
do
	local QS = 104
	addPlayer(QS, "Quick", newLifeData(100, { GEARS[13] }, 300, { 0, 4, 0, 0, 0, 0 }))
	join(A, QS)
	Sched.run()
	local open = ask(QS, "mkOpen", {})
	local w = nil
	for _, v in (open.market and open.market.sellables and open.market.sellables.weapons) or {} do
		if v.gear == GEARS[13] then
			w = v
		end
	end
	check(w and type(w.quick) == "number" and w.quick >= 1 and w.quick < (w.suggest and w.suggest.worth or math.huge) + 1, "the SELL tab says what SELL NOW pays for each piece (half its worth)", w and w.quick)
	local m0 = lifeOf(QS).money
	local res = ask(QS, "mkQuick", { item = { kind = "weapon", gear = GEARS[13] } })
	check(res.ok and not owns(QS, GEARS[13]) and lifeOf(QS).money == m0 + (w and w.quick or -1), "SELL NOW: the weapon leaves, the money comes in at once (no listing, no deposit)", res.error)
	local again = ask(QS, "mkQuick", { item = { kind = "weapon", gear = GEARS[13] } })
	check(not again.ok, "and it can't be sold twice", again.error)
	local c0, m1 = Forge.mats(lifeOf(QS)).crystals, lifeOf(QS).money
	passTime(3)
	local mats = ask(QS, "mkQuick", { item = { kind = "crystals", qty = 100 } })
	check(mats.ok and Forge.mats(lifeOf(QS)).crystals == c0 - 100 and lifeOf(QS).money > m1, "crystals sell on the spot too", mats.error)
	local hist = dataOf(QS).auction.hist
	check(hist and #hist >= 1 and hist[#hist].why == "quick", "and HISTORY remembers it")
end

print("\n── an offline seller is paid on their next join ──")
local gOff = GEARS[60]
lifeOf(SELL).stash = lifeOf(SELL).stash or {}
table.insert(lifeOf(SELL).stash, gOff)
Sched.advance(2)
local off = ask(SELL, "mkSell", { item = { kind = "weapon", gear = gOff }, mode = "fixed", price = 5000, hours = 24 })
check(off.ok, "listed", off.error)
stepAll(2) -- (what the seller was owed for the materials comes in first)
leave(SELL)
local offMoney = Profiles.durable["Player_" .. SELL].life.money
Sched.advance(2)
local boff = ask(BUY, "mkBuy", { id = off.listing })
Sched.run()
check(boff.ok and owns(BUY, gOff), "bought while the seller is offline", boff.error)
check(World.ds.data["U_" .. SELL] and World.ds.data["U_" .. SELL].items["p:" .. off.listing] ~= nil and Profiles.durable["Player_" .. SELL].life.money == offMoney, "the pay waits in the seller's inbox (their profile untouched)")
passTime(30)
join(Cs, SELL)
Sched.run()
stepAll()
local offDep = Ledger and dataOf(SELL) and nil
local _ = offDep
check(lifeOf(SELL).money == offMoney + 5000 - fee(5000) + math.max(1, math.floor(Forge.worth(gOff) * 0.01 * 2 + 0.5)) and next(World.ds.data["U_" .. SELL].items) == nil, "the seller joins another server and is paid at once (price less the fee, deposit back)", lifeOf(SELL).money - offMoney)

print("\n── two servers buy the same listing at once ──")
local gRace = GEARS[61]
table.insert(lifeOf(SELL).stash, gRace)
Sched.advance(2)
local race = ask(SELL, "mkSell", { item = { kind = "weapon", gear = gRace }, mode = "fixed", price = 7000, hours = 24 })
check(race.ok, "listed", race.error)
Sched.advance(5)
local ma, mb = lifeOf(BUY).money, lifeOf(BID2).money
-- both see it, both press BUY at the same moment on their own servers
for _ = 1, 2 do
	ask(BUY, "mkOpen", {})
	ask(BID2, "mkOpen", {})
end
Sched.advance(2)
local f1 = request(BUY, "mkBuy", { id = race.listing })
local f2 = request(BID2, "mkBuy", { id = race.listing })
Sched.random = true
Sched.run(function()
	return f1.done and f2.done
end)
Sched.random = false
Sched.run()
stepAll()
local wins = (if f1.res.ok then 1 else 0) + (if f2.res.ok then 1 else 0)
local holders = (if owns(BUY, gRace) then 1 else 0) + (if owns(BID2, gRace) then 1 else 0)
local paid = (ma - lifeOf(BUY).money) + (mb - lifeOf(BID2).money)
check(wins == 1 and holders == 1 and paid == 7000, "exactly one wins; the weapon exists once; 7000 paid once (the other's money came straight back)", string.format("%d wins, %d holders, %d paid (%s / %s)", wins, holders, paid, tostring(f1.res.error), tostring(f2.res.error)))
check(World.stats.conflicts > 0, string.format("(the two UpdateAsyncs really raced: %d conflicts so far)", World.stats.conflicts))

print("\n── a server crashes between steps ──")
local function crashAt(server: any, keyPrefix: string, phase: string, nth: number?)
	local count = 0
	World.hook = function(srv: any, key: string, ph: string): string?
		if srv == server and ph == phase and string.sub(key, 1, #keyPrefix) == keyPrefix then
			count += 1
			if count >= (nth or 1) then
				World.hook = nil
				return "crash"
			end
		end
		return nil
	end
end
-- the buyer's server dies after the buyer's money left (and was saved), before the listing took the bid
local gC1 = GEARS[62]
table.insert(lifeOf(SELL).stash, gC1)
Sched.advance(2)
local lc1 = ask(SELL, "mkSell", { item = { kind = "weapon", gear = gC1 }, mode = "fixed", price = 3000, hours = 24 })
Sched.advance(2)
local buyerServer = players[BUY].server
local before1 = lifeOf(BUY).money
crashAt(buyerServer, "L_", "before")
local fc = request(BUY, "mkBuy", { id = lc1.listing })
Sched.run()
check(not buyerServer.alive and not fc.done, "(server " .. buyerServer.name .. " crashed mid-buy)")
local saved1 = Profiles.durable["Player_" .. BUY]
check(saved1.life.money == before1 - 3000 and next(saved1.auction.out) ~= nil, "the money's escrow was saved before the crash")
local D = newServer()
passTime(10)
join(D, BUY)
Sched.run()
stepAll()
check(lifeOf(BUY).money == before1 and next(dataOf(BUY).auction.out) == nil and listingRecord(lc1.listing).st == "listed", "the next join asks the listing, finds the bid never went in, makes sure it never will, and gives the money back")
-- the same, but after the listing took it (sold), before anything was delivered
local before2 = lifeOf(BUY).money
local sellMoney2 = lifeOf(SELL).money
crashAt(D, "L_", "after")
local fd = request(BUY, "mkBuy", { id = lc1.listing })
Sched.run()
check(not D.alive and listingRecord(lc1.listing).st == "sold" and #Ledger.pending(listingRecord(lc1.listing)) == 2, "(crashed just after the listing sold: two deliveries owed, none made)")
local E = newServer()
passTime(10)
join(E, BUY)
Sched.run()
stepAll(2)
check(owns(BUY, gC1) and lifeOf(BUY).money == before2 - 3000 and listingRecord(lc1.listing).st == "settled", "the buyer's next join finds the bid in, finishes the sale, and the weapon is theirs (paid once)")
check(lifeOf(SELL).money == sellMoney2 + 3000 - fee(3000) + math.max(1, math.floor(Forge.worth(gC1) * 0.01 * 2 + 0.5)), "and the seller, online elsewhere, is paid once")
-- the seller's server dies after the seller's save, before the listing was made
local gC2 = GEARS[63]
table.insert(lifeOf(SELL).stash, gC2)
local sellerServer = players[SELL].server
Sched.advance(2)
crashAt(sellerServer, "L_", "before")
local fs1 = request(SELL, "mkSell", { item = { kind = "weapon", gear = gC2 }, mode = "fixed", price = 900, hours = 24 })
Sched.run()
check(not sellerServer.alive and not fs1.done, "(the seller's server crashed mid-list, after the save)")
local savedS = Profiles.durable["Player_" .. SELL]
check(table.find(savedS.life.stash, gC2) == nil, "the weapon's escrow was saved (it's out of the saved life)")
local F = newServer()
passTime(10)
join(F, SELL)
Sched.run()
stepAll()
check(owns(SELL, gC2) and next(dataOf(SELL).auction.out) == nil, "the next join finds no listing, leaves a tombstone, and the weapon comes back")
check(listingRecord(next(savedS.auction.out) or "?") and listingRecord(next(savedS.auction.out)).st == "void", "(the tombstone: a late attempt to make that listing can't)")
-- ...after the listing was made, before the profile said so
local gC3 = GEARS[64]
table.insert(lifeOf(SELL).stash, gC3)
Sched.advance(2)
crashAt(F, "L_", "after")
local fs2 = request(SELL, "mkSell", { item = { kind = "weapon", gear = gC3 }, mode = "fixed", price = 950, hours = 24 })
Sched.run()
local G = newServer()
passTime(10)
join(G, SELL)
Sched.run()
stepAll()
local placed3 = nil
for id, op in dataOf(SELL).auction.out do
	if op.item and op.item.g == gC3 then
		placed3 = op
	end
end
check(not F.alive and not fs2.done and placed3 and placed3.st == "placed" and not owns(SELL, gC3), "after the listing was made: the next join finds it and keeps it listed (not given back too)")
-- (the bidder was on the seller's server, which crashed: back on another)
if not (players[BID2].server and players[BID2].server.alive) then
	join(G, BID2)
	Sched.run()
end
Sched.advance(CFG.browseFresh + 1)
local seenC3 = ask(BID2, "mkOpen", {})
check(findListing(seenC3, gC3) ~= nil, "and it's in the index, for sale")
-- a delivery applied and saved, the server dies before the inbox is cleared: taken once
-- (the bidder on a server of their own, so its crash takes nobody else)
local BS = newServer()
leave(BID2)
join(BS, BID2)
Sched.run()
local bidServer = players[BID2].server
local mBid = lifeOf(BID2).money
local holdBid = World.hook
local _ = holdBid
crashAt(bidServer, "U_" .. BID2, "before", 2)
local fb3 = request(BID2, "mkBuy", { id = placed3.L })
Sched.run()
local H = newServer()
passTime(10)
join(H, BID2)
Sched.run()
stepAll(2)
local copies = 0
local lifeB = lifeOf(BID2)
if lifeB.gear.weapon == gC3 then
	copies += 1
end
for _, g in lifeB.stash do
	if g == gC3 then
		copies += 1
	end
end
check(copies == 1 and lifeOf(BID2).money == mBid - 950 and next(World.ds.data["U_" .. BID2].items) == nil, "a crash between saving a claim and clearing the inbox: the weapon is taken in once, paid for once", string.format("%d copies, %s %s %s, money %d", copies, tostring(fb3.done), tostring(fb3.res and fb3.res.error), tostring(bidServer.alive), lifeOf(BID2).money - mBid))

print("\n── the ambiguous error: it wrote, then failed ──")
World.faults.dsAfter = 1
local gAmb = GEARS[65]
table.insert(lifeOf(SELL).stash, gAmb)
Sched.advance(2)
local amb = ask(SELL, "mkSell", { item = { kind = "weapon", gear = gAmb }, mode = "fixed", price = 400, hours = 12 })
World.faults.dsAfter = 0
check(World.stats.ambiguous > 0, "(UpdateAsync wrote, then errored)")
local listedOnce = 0
for key, v in World.ds.data do
	if string.sub(key, 1, 2) == "L_" and v.item and v.item.g == gAmb and v.st == "listed" then
		listedOnce += 1
	end
end
check(amb.ok and listedOnce == 1, "the retry sees its own listing: listed once, and the seller is told it worked", amb.error)
World.faults.dsAfter = 0.5
Sched.advance(2)
local mAmb = lifeOf(BUY).money
local bamb = ask(BUY, "mkBuy", { id = amb.listing })
Sched.run()
World.faults.dsAfter = 0
stepAll(3)
check(bamb.ok and owns(BUY, gAmb) and lifeOf(BUY).money == mAmb - 400, "a buy through ambiguous errors: bought once, paid once", bamb.error)

end

do
print("\n── search ──")
resetWorld()
local SA, SB = newServer(), newServer()
local sellers = { 201, 202, 203 }
local catalog = {}
local function want(gear: string)
	table.insert(catalog, gear)
	return gear
end
local fire = want("w_frostbite_saber_2+infuse_fire2+keen1")
local shinyS = want(Weapons.gearId("starfall_edge", 1, true))
local mageStaff = nil
for _, w in Weapons.list do
	if w.class == "mage" and w.grade == 2 and not mageStaff then
		mageStaff = want(Weapons.gearId(w.id, 2, false))
	end
end
local healer = nil
for _, w in Weapons.list do
	if w.class == "healer" and w.grade == 6 and not healer then
		healer = want(Weapons.gearId(w.id, 3, false, { { id = "vigor", lv = 2 } }))
	end
end
local n = 0
for _, w in Weapons.list do
	if w.class == "fighter" and w.grade <= 3 then
		n += 1
		want(Weapons.gearId(w.id, 1, false))
		if n >= 16 then
			break
		end
	end
end
for i, uid in sellers do
	local mine = {}
	for j = i, #catalog, #sellers do
		table.insert(mine, catalog[j])
	end
	addPlayer(uid, "S" .. i, newLifeData(1000000, mine, 1000, { 5, 5, 5, 5, 5, 5 }))
	join(if i == 1 then SA else SB, uid)
end
addPlayer(299, "Looker", newLifeData(10, {}))
join(SB, 299)
Sched.run()
local listedN = 0
for i, uid in sellers do
	for j = i, #catalog, #sellers do
		Sched.advance(2.5)
		local gear = catalog[j]
		local price = 100 + j * 10
		local r = ask(uid, "mkSell", { item = { kind = "weapon", gear = gear }, mode = if j % 2 == 0 then "auction" else "fixed", price = price, hours = if j % 3 == 0 then 12 else 48 })
		if r.ok then
			listedN += 1
		end
	end
end
Sched.advance(2)
ask(201, "mkSell", { item = { kind = "crystals", qty = 50 }, mode = "fixed", price = 90, hours = 12 })
Sched.advance(2)
ask(202, "mkSell", { item = { kind = "cores", grade = 5, qty = 2 }, mode = "fixed", price = 800, hours = 12 })
Sched.advance(15)
local function look(q: any): any
	local r = ask(299, "mkSearch", q)
	return r.market.browse
end
local all = look({})
check(listedN == #catalog and all.total == #catalog + 2 and all.pages == 2 and #all.rows == CFG.pageSize, string.format("everything for sale: %d listings in pages of %d", all.total, CFG.pageSize), string.format("%d listed, %d total, %d pages", listedN, all.total, all.pages))
local p2 = look({ page = 2 })
check(#p2.rows == all.total - CFG.pageSize and p2.page == 2, "page 2 holds the rest")
local function ids(b: any): { [string]: boolean }
	local s = {}
	for _, r in b.rows do
		s[r.gear or r.kind] = true
	end
	return s
end
local byKind = look({ kind = "crystals" })
check(byKind.total == 1 and byKind.rows[1].kind == "crystals" and byKind.rows[1].qty == 50, "kind: crystals")
local cores5 = look({ kind = "cores", grade = 5 })
check(cores5.total == 1 and cores5.rows[1].qty == 2, "kind and grade: A-rank cores")
local mages = look({ class = "mage" })
check(mages.total == 1 and ids(mages)[mageStaff], "class: mage")
local shinyOnly = look({ shiny = true })
check(shinyOnly.total == 1 and ids(shinyOnly)[shinyS], "shiny only")
local fires = look({ element = "fire" })
check(ids(fires)[fire] and fires.total >= 1, "element: fire (an Infusion counts)")
local keen = look({ enchant = "keen" })
check(keen.total == 1 and ids(keen)[fire], "enchant: keen")
local twoStar = look({ stars = 2 })
local allTwo = true
for _, r in twoStar.rows do
	allTwo = allTwo and r.stars == 2
end
check(twoStar.total >= 2 and allTwo, "stars: ★★ only")
local sGrade = look({ grade = 6 })
local allS = true
for _, r in sGrade.rows do
	allS = allS and r.grade == "S"
end
check(sGrade.total >= 2 and allS, "grade: S (the shiny blade and the healer's weapon)")
local fam = Weapons.byId[Weapons.parse(mageStaff)].family
check(look({ class = "mage", family = fam }).total == 1 and look({ class = "mage", family = "sword" }).total == 0, "family")
local cheap = look({ max = 150 })
local allCheap = true
for _, r in cheap.rows do
	allCheap = allCheap and r.price <= 150
end
check(cheap.total >= 1 and allCheap, "price range: at most 150")
local range = look({ min = 200, max = 260 })
local inRange = true
for _, r in range.rows do
	inRange = inRange and r.price >= 200 and r.price <= 260
end
check(range.total >= 1 and inRange, "price range: 200 to 260")
local function sorted(b: any, key: string, desc: boolean?): boolean
	for i = 2, #b.rows do
		local a, c = b.rows[i - 1][key], b.rows[i][key]
		if (desc and a < c) or (not desc and a > c) then
			return false
		end
	end
	return true
end
check(sorted(look({ sort = "price" }), "price"), "sort: price, low to high")
check(sorted(look({ sort = "price_desc" }), "price", true), "sort: price, high to low")
check(sorted(look({ sort = "ending" }), "ends"), "sort: ending soonest")
check(sorted(look({ sort = "newest" }), "made", true), "sort: newest")
local junk = look({ kind = "rocket", class = 5, grade = 99, stars = "x", sort = "worst", page = -3, min = "lots" })
check(junk.total == all.total, "a search with nonsense in it is just everything")
local mine = ask(201, "mkSearch", { mine = true }).market.browse
local allMine = true
for _, r in mine.rows do
	allMine = allMine and r.mine
end
check(mine.total >= 1 and allMine, "my own, in BROWSE")
local lim = ask(201, "mkOpen", {}).market.limits
check(lim.listed >= 1 and lim.listings == CFG.maxListings, "limits shown")
-- the per-player listing limit (a minute on, so the write limit doesn't speak first)
Sched.advance(61)
local overflow = nil
for k = 1, 12 do
	Sched.advance(2.5)
	overflow = ask(202, "mkSell", { item = { kind = "crystals", qty = 1 }, mode = "fixed", price = 5, hours = 12 })
	if not overflow.ok then
		break
	end
end
check(overflow and not overflow.ok and string.find(overflow.error or "", tostring(CFG.maxListings), 1, true) ~= nil, string.format("at most %d listings a player", CFG.maxListings), overflow and overflow.error)
local fast = ask(203, "mkSell", { item = { kind = "crystals", qty = 1 }, mode = "fixed", price = 5, hours = 12 })
local fast2 = ask(203, "mkSell", { item = { kind = "crystals", qty = 1 }, mode = "fixed", price = 5, hours = 12 })
check(fast.ok and not fast2.ok and fast2.error == "One moment...", "a write every couple of seconds (and a dozen a minute) a player")
local bad = {
	ask(203, "mkSell", { item = { kind = "crystals", qty = 99999 }, mode = "fixed", price = 5 }),
	ask(203, "mkSell", { item = { kind = "weapon", gear = "w_nothing_9" }, price = 5 }),
	ask(203, "mkSell", { item = { kind = "crystals", qty = 1 }, price = 0 }),
	ask(203, "mkSell", { item = { kind = "crystals", qty = 1 }, mode = "auction", price = 50, buyout = 40 }),
	ask(203, "mkBid", { id = "L../../x", amount = 5 }),
	ask(203, "mkBuy", { id = 42 }),
}
local allRefused = true
for _, r in bad do
	allRefused = allRefused and r.ok == false and type(r.error) == "string"
end
check(allRefused, "nonsense from a client is refused, with a reason")

end

print("\n── suggested prices ──")
do
	table.insert(lifeOf(201).stash, GEARS[350])
	local view = ask(201, "mkOpen", {}).market
	local w = view.sellables.weapons[1]
	check(w and w.suggest and w.suggest.worth == Forge.worth(w.gear), "a weapon's suggestion starts at its worth (Hunter/Forge, enchants and all)")
	check(view.sellables.crystalSuggest.worth >= 1 and view.sellables.coreSuggest[6].worth > view.sellables.coreSuggest[1].worth, "materials: a crystal, and a core worth more the higher its grade")
	-- a few sales of one weapon, and the suggestion follows them
	local base = "w_" .. Weapons.list[1].id .. "_1"
	local items = AuctionHouse.Items.bind(Weapons, Forge, pack.gear)
	local key, r1 = items.saleKey({ k = "w", g = base }, items.worth({ k = "w", g = base }) * 3)
	check(string.sub(key, 1, 2) == "w:" and math.abs(r1 - 3) < 0.01 and items.fromSales({ k = "w", g = base }, { 3, 3, 2 }) == items.worth({ k = "w", g = base }) * 3, "recent sales: a weapon's price over its worth, and the median of them suggests the next")
end

-- (builds) a wearable: listed (a worn one comes off), found under WEARABLES, its view whole (slot,
-- grade, rarity, set; no {token}, no "nil" in any of its words), bought into the wardrobe
do
print("\n── a wearable, listed and bought ──")
resetWorld()
local WA, WB = newServer(), newServer()
local wearer = newLifeData(100000, {})
wearer.life.gear.ring = "wr_nightveil_ring"
wearer.life.wardrobe = { "wr_starlit_signet" }
addPlayer(501, "Wearer", wearer)
addPlayer(502, "Shopper", newLifeData(100000, {}))
join(WA, 501)
join(WB, 502)
Sched.run()
-- every string in a view: no raw {token}, no stray nil
local function cleanWords(v: any, path: string, bad: { string })
	for k, x in v do
		if type(x) == "string" then
			if string.match(x, "{%a%w*}") or string.find(x, "%f[%w]nil%f[%W]") then
				table.insert(bad, path .. "." .. tostring(k) .. " = " .. x)
			end
		elseif type(x) == "table" then
			cleanWords(x, path .. "." .. tostring(k), bad)
		end
	end
end
local mine = ask(501, "mkOpen", {}).market
local wears = mine and mine.sellables and mine.sellables.accessories or {}
local byGear = {}
for _, v in wears do
	byGear[v.gear] = v
end
local sig, nv = byGear["wr_starlit_signet"], byGear["wr_nightveil_ring"]
check(#wears == 2 and sig and nv and sig.equipped == false and nv.equipped == true, "the SELL tab's wearables: the wardrobe's (not worn) and the worn ring (worn)", #wears)
check(sig and sig.kind == "accessory" and sig.slot == "ring" and sig.grade == "B" and sig.rarity == "rare" and sig.class == "mage" and type(sig.setName) == "string" and type(sig.visual) == "string" and (sig.value or 0) > 0 and sig.suggest and sig.suggest.worth > 0, "a wearable's view: its slot, grade, rarity, class, set, look and worth", sig and sig.slot)
local listed = ask(501, "mkSell", { item = { kind = "accessory", gear = "wr_nightveil_ring" }, mode = "fixed", price = 120, hours = 24 })
Sched.advance(2)
local listed2 = ask(501, "mkSell", { item = { kind = "accessory", gear = "wr_starlit_signet" }, mode = "auction", price = 200, buyout = 600, hours = 24 })
Sched.advance(15)
check(listed.ok and listed2.ok and lifeOf(501).gear.ring == nil and #lifeOf(501).wardrobe == 0, "listed: the worn ring comes off, the wardrobe's leaves it", listed.error or listed2.error)
local wb = ask(502, "mkSearch", { kind = "accessory" }).market.browse
local row = findListing({ market = { browse = wb } }, "wr_starlit_signet")
check(wb.total == 2 and row ~= nil and row.kind == "accessory" and row.slot == "ring" and row.grade == "B" and row.rarity == "rare" and row.mode == "auction" and row.buyout == 600, "WEARABLES (kind accessory) finds both, the signet an auction with its buyout", wb.total)
local bad = {}
for _, r in wb.rows do
	cleanWords(r, r.gear or "?", bad)
end
cleanWords(wears, "sellables", bad)
check(#bad == 0, "no wearable's words show a {token} or nil", bad[1])
check(ask(502, "mkSearch", { kind = "accessory", class = "mage" }).market.browse.total == 1, "a class filter keeps the mage's signet (and leaves out the assassin's ring)")
local bm = lifeOf(502).money
local got = ask(502, "mkBuy", { id = listed.listing })
Sched.run()
stepAll(2)
check(got.ok and table.find(lifeOf(502).wardrobe or {}, "wr_nightveil_ring") ~= nil and lifeOf(502).money == bm - 120, "bought: the ring is in the buyer's wardrobe and the price is paid", got.error)
end

do
print("\n── the old market's escrow comes home ──")
resetWorld()
local MA = newServer()
local oldData = newLifeData(100, { GEARS[200] })
oldData.marketEscrow = { GEARS[201], GEARS[202] }
oldData.marketWallet = 77
addPlayer(301, "Old", oldData)
join(MA, 301)
Sched.run()
check(owns(301, GEARS[201]) and owns(301, GEARS[202]) and lifeOf(301).money == 177 and dataOf(301).marketEscrow == nil and (dataOf(301).marketWallet or 0) == 0, "the old escrow's weapons are back in the life and the wallet is paid in")
local full = newLifeData(0, { GEARS[210] })
-- (a full stash: Engine/Bag's room for a new life, 40)
for k = 1, 40 do
	table.insert(full.life.stash, GEARS[220 + k])
end
full.marketEscrow = { GEARS[215] }
addPlayer(302, "Full", full)
join(MA, 302)
Sched.run()
check(#dataOf(302).auction.locker == 1 and dataOf(302).auction.locker[1].item.g == GEARS[215] and not owns(302, GEARS[215]), "a full stash: it waits in the auction locker")
table.remove(lifeOf(302).stash, 1)
local claimRes = ask(302, "mkClaim", {})
check(claimRes.ok and owns(302, GEARS[215]) and #dataOf(302).auction.locker == 0, "make room, CLAIM, and it's yours")
local noLife = { life = nil, marketEscrow = { GEARS[230] } }
addPlayer(303, "NoLife", noLife)
join(MA, 303)
Sched.run()
check(#dataOf(303).auction.locker == 1, "no life: it waits too (nothing is lost)")

end

do
print("\n── the stand-in, and closed ──")
resetWorld()
local LS = newServer({ services = Stores.services.memory(osTime) })
addPlayer(401, "Solo", newLifeData(10000, { GEARS[300], GEARS[301] }))
addPlayer(402, "Other", newLifeData(10000, {}))
join(LS, 401)
join(LS, 402)
Sched.run()
local lo = ask(401, "mkSell", { gear = GEARS[301], price = 500 })
check(lo.ok and lo.market.mode == "local" and not lo.market.worldwide, "the per-server stand-in lists (the old market's { gear, price } still works), and says it's this server only", lo.error)
local lb = ask(402, "mkBuy", { id = lo.listing })
check(lb.ok and owns(402, GEARS[301]) and lifeOf(401).money == 10000 + 500 - fee(500), "...and sells", lb.error)
do
	local S0 = { Content = pack, sim = sim, Engine = Engine, handlers = {}, sessions = {}, pushTo = function() end }
	local closed = AuctionHouse.new(S0, { store = nil, now = osTime, clock = osClock })
	local sess = { openingFinished = true, profile = { Data = newLifeData(5, {}) } }
	local r = closed.open({ UserId = 9, DisplayName = "X" }, sess, {})
	local r2 = closed.sell({ UserId = 9, DisplayName = "X" }, sess, { gear = GEARS[1], price = 5 })
	check(r.ok and r.market.closed and not r2.ok, "with no stores on a live server the house is closed (it says so), and keeps nothing in memory")
	local live = Stores.isLiveServer()
	check(live == false, "a test's stub DataStoreService isn't a live server")
end

end

do
print("\n── messaging dropped: the poll pays the seller anyway ──")
resetWorld()
local PA, PB = newServer(), newServer()
addPlayer(501, "Seller", newLifeData(1000, { GEARS[310] }))
addPlayer(502, "Buyer", newLifeData(10000, {}))
join(PA, 501)
join(PB, 502)
Sched.run()
World.faults.drop = 1
local pl = ask(501, "mkSell", { gear = GEARS[310], price = 900 })
Sched.advance(3)
local pm = lifeOf(501).money
local pbuy = ask(502, "mkBuy", { id = pl.listing })
Sched.run()
stepAll()
check(pbuy.ok and lifeOf(501).money == pm, "(every message dropped: the seller's server hasn't heard)")
passTime(CFG.claimEvery + 20)
check(lifeOf(501).money == pm + 900 - fee(900) + math.max(1, math.floor(Forge.worth(GEARS[310]) * 0.01 * 4 + 0.5)), "within a couple of minutes the seller's server looks in their inbox and pays them")
World.faults.drop = 0
-- the MemoryStore down: the listing is still made, and the house still trades
World.faults.mem = 1
table.insert(lifeOf(501).stash, GEARS[311])
Sched.advance(2)
local nomem = ask(501, "mkSell", { gear = GEARS[311], price = 300 })
check(nomem.ok and listingRecord(nomem.listing).st == "listed", "the MemoryStore down: the listing is still made (the DataStore is the truth)", nomem.error)
World.faults.mem = 0
passTime(CFG.claimEvery + 20)
leave(501)
join(PA, 501)
Sched.run()
stepAll(2)
Sched.advance(CFG.browseFresh + 1)
local back = ask(502, "mkSearch", {})
check(findListing(back, GEARS[311]) ~= nil, "once it's back, the seller's next join puts the listing back in the index")

end

print("\n── somebody of the city asks about what you listed ──")
do
	-- (what they pay never touches the ledger: the listing is taken down as by TAKE BACK, and when it
	-- comes back the sale is one step in the seller's own profile)
	resetWorld()
	local H = newServer({ city = true })
	local ANA, BEN = 701, 702
	addPlayer(ANA, "Ana", newLifeData(9000, { GEARS[5] }))
	addPlayer(BEN, "Ben", newLifeData(900000))
	join(H, ANA)
	join(H, BEN)
	Sched.run()
	local function put(gear: string, mode: string, share: number): (string, number, number)
		table.insert(lifeOf(ANA).stash, gear)
		Sched.advance(3)
		local before = lifeOf(ANA).money
		local price = math.max(1, math.floor(Forge.worth(gear) * share))
		local r = ask(ANA, "mkSell", { item = { kind = "weapon", gear = gear }, mode = mode, price = price, hours = 24 })
		check(r.ok, "(listed: " .. gear .. ")", r.error)
		return r.listing, before - lifeOf(ANA).money, price
	end
	-- the offer on a listing, once somebody asks
	local function offerOn(id: string, most: number): (any, number, any)
		local waited = 0
		while true do
			Sched.advance(2)
			local res = ask(ANA, "mkOpen", {})
			for _, r in (res.market and res.market.myListings) or {} do
				if r.id == id and r.ask then
					return r.ask, waited, res
				end
			end
			if waited >= most then
				return nil, waited, res
			end
			passTime(30)
			waited += 30
		end
	end
	local g1 = GEARS[121]
	local id1, dep1, price1 = put(g1, "fixed", 1)
	local m1 = lifeOf(ANA).money
	pushes[ANA] = {}
	local o1, w1, r1 = offerOn(id1, 900)
	local ceil1 = H.ah.city.ceil({ k = "w", g = g1 })
	check(o1 ~= nil, "within a quarter of an hour somebody asks about it (" .. w1 .. " s)")
	if o1 then
		local _, net = Forge.marketCut(o1.a)
		check(o1.a >= 1 and o1.a <= ceil1 and o1.a <= price1 and o1.gets == net + dep1 and type(o1.look) == "table" and #o1.name > 2 and #o1.line > 5 and r1.market.asks == 1, "with a face, a reason and a price: never over the most they pay; what you'd get is said, the deposit too", string.format("%d of %d, gets %s", o1.a, ceil1, tostring(o1.gets)))
		local told = 0
		for _, p in pushes[ANA] do
			told += if type(p.toast) == "string" and string.find(p.toast, " offers ", 1, true) then 1 else 0
		end
		check(told == 1, "one notice for it", told)
		-- somebody else can't answer for you
		Sched.advance(3)
		check(ask(BEN, "mkAnswer", { id = id1, yes = true }).ok == false and listingRecord(id1).st == "listed", "nobody else can answer for you")
		-- no thanks: it stays up, and nothing moved
		Sched.advance(3)
		local no = ask(ANA, "mkAnswer", { id = id1, yes = false })
		check(no.ok and listingRecord(id1).st == "listed" and lifeOf(ANA).money == m1 and offerOn(id1, 0) == nil, "NO THANKS: they go, the listing stays", no.error)
		-- and later somebody else asks: SELL
		local o2, w2 = offerOn(id1, 4000)
		check(o2 ~= nil, "somebody else asks later (" .. w2 .. " s)")
		Sched.advance(3)
		local yes = ask(ANA, "mkAnswer", { id = id1, yes = true })
		check(yes.ok and yes.sold == id1 and not owns(ANA, g1) and lifeOf(ANA).money == m1 + o2.gets, "SELL: it's theirs, and the price less the fee, and your deposit, is yours at once", string.format("%s %d + %d = %d", tostring(yes.error), m1, o2.gets, lifeOf(ANA).money))
		check(next(dataOf(ANA).auction.out) == nil and listingRecord(id1).st == "settled" and listingRecord(id1).price == nil, "the listing is off every server, and the ledger never saw a sale")
		local h = yes.market.history[1]
		check(h.why == "sold" and h.by and h.by.name == o2.name and type(h.by.look) == "table", "the history says who has it")
		Sched.advance(3)
		check(ask(ANA, "mkAnswer", { id = id1, yes = true }).ok == false and lifeOf(ANA).money == m1 + o2.gets, "pressed twice: paid once")
	end
	-- taken back by hand while somebody asks: it comes back to you, not to them
	local g2 = GEARS[123]
	local id2 = put(g2, "fixed", 1.2)
	offerOn(id2, 4000)
	local m2 = lifeOf(ANA).money
	Sched.advance(3)
	check(ask(ANA, "mkCancel", { id = id2 }).ok and owns(ANA, g2) and lifeOf(ANA).money == m2, "TAKE BACK is still TAKE BACK, whoever asked")
	-- an auction, and a player on another server bids while you say SELL
	local g3 = GEARS[126]
	local id3 = put(g3, "auction", 0.3)
	local o3 = offerOn(id3, 4000)
	local H2 = newServer({ city = true })
	leave(BEN)
	Sched.run()
	join(H2, BEN)
	Sched.run()
	Sched.advance(3)
	local m3 = lifeOf(ANA).money
	local bid = ask(BEN, "mkBid", { id = id3, amount = Ledger.minBid(listingRecord(id3)) })
	Sched.advance(3)
	local late = ask(ANA, "mkAnswer", { id = id3, yes = true })
	check(o3 ~= nil and bid.ok and not late.ok and listingRecord(id3).st == "listed" and lifeOf(ANA).money == m3 and not owns(ANA, g3), "a player's bid comes first: it stays up", tostring(late.error))
	passTime(25 * 3600)
	stepAll(3)
	check(owns(BEN, g3) and listingRecord(id3).st == "settled", "and goes to that player at the end")
	-- its time runs out while somebody stands there with the price you asked
	local g4 = GEARS[129]
	local id4, dep4, price4 = put(g4, "fixed", 0.7)
	local m4 = lifeOf(ANA).money
	passTime(23.9 * 3600)
	dataOf(ANA).auction.city.asks[id4] = { n = 1, nx = osTime() + 9e5, w = "f:mansu", a = price4, ask = price4, s = 1, e = osTime() + 3000 }
	passTime(1200)
	stepAll(3)
	local _, net4 = Forge.marketCut(price4)
	check(not owns(ANA, g4) and lifeOf(ANA).money == m4 + net4 + dep4 and next(dataOf(ANA).auction.out) == nil, "unsold at the end, and somebody stands there with your price: sold to them", string.format("%d + %d + %d = %d", m4, net4, dep4, lifeOf(ANA).money))
	-- the server dies in the middle, at every step of it: the weapon is sold or it is back, never both
	-- and never neither
	local lost, n = nil, 0
	local home = H
	local function dieAt(server: any, keyPrefix: string, phase: string, nth: number?)
		local count = 0
		World.hook = function(srv: any, key: string, ph: string): string?
			if srv == server and ph == phase and string.sub(key, 1, #keyPrefix) == keyPrefix then
				count += 1
				if count >= (nth or 1) then
					World.hook = nil
					return "crash"
				end
			end
			return nil
		end
	end
	for i, at in { { "L_", "before" }, { "L_", "after" }, { "U_", "before" }, { "U_", "after" }, { "L_", "after", 2 }, { "U_", "after", 2 } } :: { any } do
		local g = GEARS[140 + i * 2]
		local id = put(g, "fixed", 1)
		local offer = offerOn(id, 5000)
		if not offer then
			continue
		end
		n += 1
		-- (what's been done so far is saved, as it is every few minutes)
		players[ANA].session.profile:Save()
		Sched.run()
		Sched.advance(3)
		local before = lifeOf(ANA).money
		dieAt(home, at[1], at[2], at[3])
		request(ANA, "mkAnswer", { id = id, yes = true })
		Sched.run()
		World.hook = nil
		if home.alive then
			crashServer(home) -- (it was past that step already)
		end
		home = newServer({ city = true })
		passTime(10)
		join(home, ANA)
		Sched.run()
		passTime(60)
		stepAll(3)
		-- (a listing whose taking down never went in is still up: then it comes back by hand)
		if dataOf(ANA).auction.out[id] then
			Sched.advance(3)
			ask(ANA, "mkCancel", { id = id })
			stepAll(2)
		end
		local has = owns(ANA, g)
		local paid = lifeOf(ANA).money - before
		if has and paid ~= 0 then
			lost = lost or string.format("%s %s: it's back and %d was paid", at[1], at[2], paid)
		elseif not has and paid ~= offer.gets then
			lost = lost or string.format("%s %s: it's gone and %d was paid, not %d", at[1], at[2], paid, offer.gets)
		end
	end
	check(n >= 5 and lost == nil, "the server dies at any step of it (" .. n .. " ways): sold and paid, or back with you", lost)
	check(#errors == 0, "no handler failed", errors[1])
end

print("\n── the stand on Market Street ──")
do
	-- the real city, on @lune/roblox instances; the stand's own pieces through a proxy that
	-- stands in for Roblox's events (a prompt's Triggered)
	local REAL = setmetatable({}, { __mode = "k" })
	local function unwrap(v: any): any
		return REAL[v] or v
	end
	local triggered = nil
	local function wrap(real: any): any
		local proxy = {}
		REAL[proxy] = real
		return setmetatable(proxy, {
			__index = function(_, k)
				if k == "Triggered" then
					return { Connect = function(_, fn)
						triggered = fn
						return { Disconnect = function() end }
					end }
				end
				local v = real[k]
				if type(v) == "function" then
					return function(_, ...)
						local args = table.pack(...)
						for i = 1, args.n do
							args[i] = unwrap(args[i])
						end
						return v(real, table.unpack(args, 1, args.n))
					end
				end
				return v
			end,
			__newindex = function(_, k, v)
				real[k] = unwrap(v)
			end,
		})
	end
	local live = roblox.Instance.new("Folder")
	live.Name = "BitLevelingLive"
	-- (the court's corner shop is drawn from the shared folder)
	local plainGame = Loader.globals.game
	Loader.globals.game = { GetService = function(self, name)
		if name == "ReplicatedStorage" then
			return { WaitForChild = function()
				return shared
			end }
		end
		return plainGame.GetService(self, name)
	end }
	local Map = Loader.require(serverRoot.HunterLive.Map)
	local okMap, errMap = pcall(Map.build, live)
	Loader.globals.Instance = { new = function(className: string)
		return wrap(roblox.Instance.new(className))
	end }
	Loader.globals.game = { GetService = function(_, name)
		if name == "Workspace" then
			return { FindFirstChild = function(_, n)
				return if n == "BitLevelingLive" then live else nil
			end }
		end
		return {}
	end }
	local Stand = Loader.require(serverRoot.AuctionHouse.Stand)
	local used = nil
	local okStand, errStand = pcall(Stand.build, function(p)
		used = p
	end)
	local street = live:FindFirstChild("MarketStreet", true)
	local stand = street and street:FindFirstChild("AuctionHouseStand")
	local prompt = stand and stand:FindFirstChild("AuctionPrompt", true)
	check(okMap and okStand and stand ~= nil and prompt ~= nil, "the stand builds on Market Street, a prompt on its lectern", tostring(errMap or errStand))
	if prompt then
		check(prompt.KeyboardKeyCode == roblox.Enum.KeyCode.B and prompt.GamepadKeyCode == roblox.Enum.KeyCode.DPadLeft and prompt.ActionText == "Auction House", "its key is B (the d-pad's left): clear of the fight's keys and the Forge's J")
		if triggered then
			triggered({ UserId = 1 })
		end
		check(used ~= nil and used.UserId == 1, "using it opens the Auction House for that player")
	end
	-- it stands clear of the stalls, the gate's pillars and the avenue
	local function box(p: any): (any, any)
		local h = p.Size / 2
		return p.Position - h, p.Position + h
	end
	local function overlaps(a: any, b: any): boolean
		local okA, a0, a1 = pcall(box, a)
		local okB, b0, b1 = pcall(box, b)
		if not (okA and okB) then
			return false -- (a part whose box Lune can't read: not one of the street's own)
		end
		return a0.X < b1.X and a1.X > b0.X and a0.Y < b1.Y and a1.Y > b0.Y and a0.Z < b1.Z and a1.Z > b0.Z
	end
	local clash, paving = nil, nil
	if stand and street then
		for _, d in street:GetDescendants() do
			if d.Name == "Paving" and d:IsA("BasePart") then
				paving = d
			end
		end
		for _, part in stand:GetDescendants() do
			if part:IsA("BasePart") then
				for _, other in street:GetDescendants() do
					if other:IsA("BasePart") and not other:IsDescendantOf(stand) and other.Name ~= "Paving" and overlaps(part, other) then
						clash = part.Name .. " in " .. other.Name
					end
				end
				if paving then
					local p0, p1 = box(paving)
					local s0, s1 = box(part)
					if s0.X < p0.X or s1.X > p1.X or s0.Z < p0.Z or s1.Z > p1.Z then
						clash = part.Name .. " off the paving"
					end
				end
			end
		end
	end
	check(stand ~= nil and paving ~= nil and clash == nil, "it stands on the street's paving, clear of every stall (the weaponsmith's too) and the gate's pillars", clash)
	Loader.globals.Instance = roblox.Instance
end

-- ── THE FUZZ ────────────────────────────────────────────────────────────────
local FUZZ = tonumber(process.env.FUZZ) or 1000
local SEEDS = tonumber(process.env.SEEDS) or 6
print(string.format("\n── the fuzz: %d seeds x %d operations, servers crashing, stores failing ──", SEEDS, FUZZ))
local totalOps, totalCrashes, totalSales = 0, 0, 0
local tally = {} -- [action] = { asked, ok }
for seed = 1, SEEDS do
	resetWorld()
	seedState = 7919 * seed + 17
	Sched.random = true
	World.faults = { dsBefore = 0.03, dsAfter = 0.03, mem = 0.03, drop = 0.3 }
	for _ = 1, 3 do
		newServer()
	end
	local uids = {}
	local startMoney, startCrystals, startCores = 0, 0, { 0, 0, 0, 0, 0, 0 }
	local startGears = {}
	local gi = 0
	for k = 1, 9 do
		local uid = 1000 * seed + k
		local mine = {}
		for _ = 1, 6 do
			gi += 1
			local g = GEARS[(gi * 7 + seed) % #GEARS + 1]
			while startGears[g] do
				gi += 1
				g = GEARS[(gi * 7 + seed) % #GEARS + 1]
			end
			startGears[g] = true
			table.insert(mine, g)
		end
		local money = rint(2000, 40000)
		local cores = { rint(0, 6), rint(0, 6), rint(0, 6), rint(0, 4), rint(0, 3), rint(0, 2) }
		local crystals = rint(0, 400)
		startMoney += money
		startCrystals += crystals
		for r = 1, 6 do
			startCores[r] += cores[r]
		end
		addPlayer(uid, "P" .. k, newLifeData(money, mine, crystals, cores))
		table.insert(uids, uid)
	end
	for i, uid in uids do
		join(liveServers()[(i % #liveServers()) + 1], uid)
	end
	Sched.run()
	local known = {} -- listing ids anyone has seen
	local inflight = {}
	local crashes = 0
	for op = 1, FUZZ do
		totalOps += 1
		local uid = pick(uids)
		local p = players[uid]
		local roll = rnd()
		if not p.server or not p.server.alive then
			-- (offline: come back somewhere)
			local live = liveServers()
			if #live > 0 and rnd() < 0.6 then
				join(pick(live), uid)
			end
		elseif roll < 0.22 then
			local life = lifeOf(uid)
			if life and life.alive then
				local item
				local r2 = rnd()
				if r2 < 0.6 then
					local gs = {}
					if life.gear.weapon then
						table.insert(gs, life.gear.weapon)
					end
					for _, g in life.stash do
						table.insert(gs, g)
					end
					if #gs > 0 then
						item = { kind = "weapon", gear = pick(gs) }
					end
				elseif r2 < 0.8 and life.mats.crystals > 0 then
					item = { kind = "crystals", qty = rint(1, math.max(1, life.mats.crystals)) }
				else
					local g = rint(1, 6)
					if life.mats.cores[g] > 0 then
						item = { kind = "cores", grade = g, qty = rint(1, life.mats.cores[g]) }
					end
				end
				if item then
					local auction = rnd() < 0.5
					local price = rint(5, 3000)
					table.insert(inflight, request(uid, "mkSell", { item = item, mode = if auction then "auction" else "fixed", price = price, buyout = if auction and rnd() < 0.5 then price + rint(1, 3000) else nil, hours = pick({ 12, 24, 48 }) }))
				end
			end
		elseif roll < 0.42 then
			local id = pick(#known > 0 and known or { "Lnone" })
			-- (mostly the live auctions, so bids race each other)
			local live = {}
			for _, k in known do
				local r = listingRecord(k)
				if r and r.st == "listed" and r.mode == "auction" then
					table.insert(live, k)
				end
			end
			if #live > 0 and rnd() < 0.75 then
				id = pick(live)
			end
			local rec = listingRecord(id)
			local amount = if rec and rec.st ~= "void" and rec.start then Ledger.minBid(rec) + rint(0, 40) else rint(1, 500)
			table.insert(inflight, request(uid, "mkBid", { id = id, amount = amount }))
		elseif roll < 0.55 then
			local id = pick(#known > 0 and known or { "Lnone" })
			local live = {}
			for _, k in known do
				local r = listingRecord(k)
				if r and r.st == "listed" and r.buyout then
					table.insert(live, k)
				end
			end
			if #live > 0 and rnd() < 0.6 then
				id = pick(live)
			end
			table.insert(inflight, request(uid, "mkBuy", { id = id }))
			-- (and sometimes a second buyer, on another server, at the same moment)
			local other = pick(uids)
			if rnd() < 0.3 and other ~= uid and players[other].server and players[other].server.alive then
				table.insert(inflight, request(other, "mkBuy", { id = id }))
			end
		elseif roll < 0.6 then
			local d = dataOf(uid)
			local mineIds = {}
			for id, o in (d and d.auction and d.auction.out) or {} do
				if o.k == "list" then
					table.insert(mineIds, id)
				end
			end
			if #mineIds > 0 then
				table.insert(inflight, request(uid, "mkCancel", { id = pick(mineIds) }))
			end
		elseif roll < 0.7 then
			table.insert(inflight, request(uid, pick({ "mkOpen", "mkSearch", "mkClaim" }), { sort = pick({ "price", "ending", "newest" }) }))
		elseif roll < 0.78 then
			-- move to another server
			leave(uid)
			local live = liveServers()
			if #live > 0 then
				join(pick(live), uid)
			end
		elseif roll < 0.8 then
			leave(uid)
		elseif roll < 0.815 then
			-- a crash, mid-whatever, and a new server
			local live = liveServers()
			if #live > 1 then
				local victim = pick(live)
				Sched.run(nil, rint(0, 40))
				crashServer(victim)
				crashes += 1
				newServer()
			end
		elseif roll < 0.9 then
			stepAll()
		else
			Sched.advance(pick({ 1, 5, 30, 300, 3600, 6 * 3600 }))
			stepAll()
		end
		-- the requests run for a while (several at once, interleaved)
		Sched.run(nil, rint(5, 120))
		for i = #inflight, 1, -1 do
			local fut = inflight[i]
			if fut.done then
				table.remove(inflight, i)
				local res = fut.res
				local t = tally[fut.action] or { 0, 0 }
				tally[fut.action] = t
				t[1] += 1
				if res and res.ok then
					t[2] += 1
				end
				if res and res.ok and res.listing then
					table.insert(known, res.listing)
				end
			end
		end
		-- (and what's for sale, as an index read sees it)
		if op % 25 == 0 then
			for key in World.ds.data do
				if string.sub(key, 1, 2) == "L_" and not table.find(known, string.sub(key, 3)) then
					table.insert(known, string.sub(key, 3))
				end
			end
		end
	end
	totalCrashes += crashes
	-- ── everything settles ──
	World.faults = { dsBefore = 0, dsAfter = 0, mem = 0, drop = 0 }
	Sched.random = false
	Sched.run()
	Sched.advance(49 * 3600 + Ledger.SNIPE * 2)
	if #liveServers() == 0 then
		newServer()
	end
	for _, uid in uids do
		if not players[uid].server then
			join(pick(liveServers()), uid)
		end
	end
	Sched.run()
	for _ = 1, 6 do
		passTime(CFG.claimEvery + 10)
		for _, uid in uids do
			local d = dataOf(uid)
			if d and d.auction and #d.auction.locker > 0 then
				ask(uid, "mkClaim", {})
			end
		end
	end
	for _, uid in uids do
		leave(uid)
	end
	Sched.run()
	-- ── and is counted ──
	local gears, crystals, cores, money = {}, 0, { 0, 0, 0, 0, 0, 0 }, 0
	local dupes, openOps, pendingInbox = {}, 0, 0
	local function addItem(item: any)
		if item.k == "w" then
			if gears[item.g] then
				table.insert(dupes, item.g)
			end
			gears[item.g] = true
		elseif item.k == "c" then
			crystals += item.q
		elseif item.k == "o" then
			cores[item.r] += item.q
		end
	end
	for _, uid in uids do
		local d = Profiles.durable["Player_" .. uid]
		local life = d.life
		if life then
			money += life.money
			if life.gear.weapon then
				addItem({ k = "w", g = life.gear.weapon })
			end
			for _, g in life.stash do
				addItem({ k = "w", g = g })
			end
			crystals += life.mats.crystals
			for r = 1, 6 do
				cores[r] += life.mats.cores[r]
			end
		end
		money += d.marketWallet or 0
		for _, e in (d.auction and d.auction.locker) or {} do
			addItem(e.item)
		end
		for _ in (d.auction and d.auction.out) or {} do
			openOps += 1
		end
		local box = World.ds.data["U_" .. uid]
		for _ in (box and box.items) or {} do
			pendingInbox += 1
		end
	end
	local sink, sales, unsettled = 0, 0, 0
	for key, L in World.ds.data do
		if string.sub(key, 1, 2) == "L_" and L.st ~= "void" then
			if L.st ~= "settled" then
				unsettled += 1
			end
			if L.price then
				sink += L.fee
				sales += 1
			elseif L.dep then
				sink += L.dep
			end
		end
	end
	totalSales += sales
	local missing = {}
	for g in startGears do
		if not gears[g] then
			table.insert(missing, g)
		end
	end
	local extra = 0
	for g in gears do
		if not startGears[g] then
			extra += 1
		end
	end
	local coresOk = true
	for r = 1, 6 do
		coresOk = coresOk and cores[r] == startCores[r]
	end
	check(#errors == 0, string.format("seed %d: no handler or thread failed", seed), errors[1])
	if #dupes > 0 and process.env.TRACE then
		for _, line in trace do
			if string.find(line, dupes[1], 1, true) then
				print(line)
			end
		end
	end
	trace = {}
	check(#dupes == 0 and #missing == 0 and extra == 0, string.format("seed %d: every weapon exists exactly once (%d weapons)", seed, #(function()
		local l = {}
		for g in startGears do
			table.insert(l, g)
		end
		return l
	end)()), string.format("%d doubled (%s), %d missing (%s), %d new", #dupes, tostring(dupes[1]), #missing, tostring(missing[1]), extra))
	check(crystals == startCrystals and coresOk, string.format("seed %d: every crystal and core is there (%d crystals)", seed, startCrystals), string.format("%d crystals of %d", crystals, startCrystals))
	check(money + sink == startMoney, string.format("seed %d: money in = money out + fees + kept deposits (%d sales, %d crashes, %d sunk)", seed, sales, crashes, sink), string.format("%d + %d vs %d (%+d)", money, sink, startMoney, money + sink - startMoney))
	check(openOps == 0 and pendingInbox == 0 and unsettled == 0, string.format("seed %d: everything settled: no escrow left open, no delivery waiting, every listing settled", seed), string.format("%d open ops, %d in inboxes, %d unsettled", openOps, pendingInbox, unsettled))
	errors = {}
end
local parts = {}
for _, a in { "mkSell", "mkBid", "mkBuy", "mkCancel", "mkOpen", "mkSearch", "mkClaim" } do
	local t = tally[a] or { 0, 0 }
	table.insert(parts, string.format("%s %d/%d", a, t[2], t[1]))
end
print("        fuzz requests (ok/asked): " .. table.concat(parts, ", "))
print(string.format("        fuzz: %d operations, %d server crashes, %d sales; %d UpdateAsync writes, %d conflicts, %d ambiguous errors, %d refused before writing, %d messages dropped, %d MemoryStore failures", totalOps, totalCrashes, totalSales, World.stats.updates, World.stats.conflicts, World.stats.ambiguous, World.stats.refusedBefore, World.stats.dropped, World.stats.memFail))

-- ── the strings ─────────────────────────────────────────────────────────────
check(#errors == 0, "no thread failed", errors[1])

if fails > 0 then
	print(string.format("\nauction_check: %d failed", fails))
	process.exit(1)
end
print("\nauction_check: all held")
