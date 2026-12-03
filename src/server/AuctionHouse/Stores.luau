--[[
	THE AUCTION HOUSE'S STORES (server/AuctionHouse): Roblox's services, wrapped so that every
	call is in a pcall, tried again with a backoff, and kept inside its budget; and a stand-in
	that keeps the same things in this server's memory when the real ones can't be reached.

	WHAT EACH ONE HOLDS
		DataStore "<name>"               THE TRUTH. "L_<id>" a listing, "U_<userId>" an inbox.
		                                 Only ever changed with UpdateAsync (Ledger's transforms).
		OrderedDataStore "<name>_Ends"   when each open listing ends: the durable schedule any
		                                 server sweeps (a listing is never lost to it)
		MemoryStore SortedMap "<name>_Index"  the searchable index: one short summary a listing,
		                                 sorted by when it ends (fast, and only a copy: it can be
		                                 rebuilt from the truth, and nothing trusts it)
		MemoryStore SortedMap "<name>_Sales"  recent sale prices, by item (the suggested prices)
		MemoryStore HashMap "<name>_Leases"   short claims ("this server is sweeping that one"):
		                                 they save work, they don't keep anything safe
		MessagingService "<name>"        "a delivery is waiting for user X", "the index changed":
		                                 best effort only

	local store = Stores.open(name, opts)   -> the store, and its mode:
		"worldwide"  every server shares it (DataStore and MemoryStore both answered)
		"local"      this server's memory (Studio without API access, the tests, the screen rig)
		"closed"     a live server whose DataStore didn't answer: try again later (Stores.open
		             again); nothing is kept in memory on a live server, where a profile is real
	store:update(key, fn)         -> ok, value, outcome   fn(old) -> (new | nil, outcome); retried
	                                 (every fn is idempotent, so a retry after an error that
	                                 might have written is safe). value: what was written, or
	                                 what was there when nothing was
	store:get(key)                -> ok, value            (GetAsync: may be up to 4s old)
	store:fresh(key)              -> ok, value            (the latest: an UpdateAsync that writes nothing)
	store:schedulePut(id, ends), store:scheduleRemove(id), store:scheduleDue(now, n) -> { id }
	store:indexPut(id, summary, ends), store:indexRemove(id), store:indexScan(max) -> { {id, v} }
	store:salesAdd(key, number), store:salesScan() -> { [key] = { numbers } }
	store:lease(key, seconds)     -> true when this server got it
	store:publish(msg), store:subscribe(fn)
	store:budget()                -> UpdateAsync requests left this minute (huge when local)

	Stores.services.memory()      the stand-in's raw services (Roblox's own API on tables), which
	                              Stores.wrap takes like the real ones
]]

local Stores = {}

Stores.INDEX_TTL_EXTRA = 2 * 86400 -- an index entry outlives its listing's end by two days
Stores.SALES_TTL = 3 * 86400
Stores.SALES_KEEP = 8
Stores.SCAN_PAGE = 200 -- MemoryStore's most a range read gives
Stores.MAX_TTL = 3888000 -- MemoryStore's longest expiration (45 days)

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
Stores.deepCopy = deepCopy

-- ── the stand-in: Roblox's APIs on this server's tables ─────────────────────
local Memory = {}

function Memory.dataStore()
	local data = {}
	local ds = {}
	function ds.UpdateAsync(_, key: string, fn: (any, any) -> any)
		local new = fn(deepCopy(data[key]), nil)
		if new == nil then
			return nil
		end
		data[key] = deepCopy(new)
		return deepCopy(new)
	end
	function ds.GetAsync(_, key: string)
		return deepCopy(data[key])
	end
	function ds.SetAsync(_, key: string, value: any)
		data[key] = deepCopy(value)
	end
	function ds.RemoveAsync(_, key: string)
		local v = data[key]
		data[key] = nil
		return v
	end
	ds._data = data
	return ds
end

function Memory.orderedStore()
	local data = {}
	local os_ = {}
	function os_.SetAsync(_, key: string, value: number)
		data[key] = math.floor(value)
	end
	function os_.RemoveAsync(_, key: string)
		data[key] = nil
	end
	function os_.GetSortedAsync(_, ascending: boolean, pageSize: number, minValue: number?, maxValue: number?)
		local rows = {}
		for k, v in data do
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
		return {
			IsFinished = #rows <= pageSize,
			GetCurrentPage = function()
				return page
			end,
			AdvanceToNextPageAsync = function() end,
		}
	end
	os_._data = data
	return os_
end

function Memory.sortedMap(now: () -> number)
	local data = {} -- [key] = { value, sortKey, expires }
	local m = {}
	local function live(key: string)
		local e = data[key]
		if e and e.expires <= now() then
			data[key] = nil
			return nil
		end
		return e
	end
	function m.SetAsync(_, key: string, value: any, expiration: number, sortKey: any?)
		data[key] = { value = deepCopy(value), sortKey = sortKey, expires = now() + expiration }
		return true
	end
	function m.GetAsync(_, key: string)
		local e = live(key)
		if e then
			return deepCopy(e.value), e.sortKey
		end
		return nil
	end
	function m.UpdateAsync(_, key: string, fn: (any, any) -> (any, any), expiration: number)
		local e = live(key)
		local new, sortKey = fn(if e then deepCopy(e.value) else nil, if e then e.sortKey else nil)
		if new == nil then
			return nil
		end
		data[key] = { value = deepCopy(new), sortKey = sortKey, expires = now() + expiration }
		return deepCopy(new), sortKey
	end
	function m.RemoveAsync(_, key: string)
		data[key] = nil
	end
	function m.GetRangeAsync(_, _direction: any, count: number, lower: any?, upper: any?)
		local rows = {}
		for k in data do
			local e = live(k)
			if e then
				table.insert(rows, { key = k, value = e.value, sortKey = e.sortKey })
			end
		end
		local function less(a: any, b: any): boolean
			local sa, sb = a.sortKey, b.sortKey
			if sa ~= sb then
				if sa == nil then
					return false
				elseif sb == nil then
					return true
				end
				return sa < sb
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
	m._data = data
	return m
end

function Memory.hashMap(now: () -> number)
	local data = {}
	local m = {}
	function m.UpdateAsync(_, key: string, fn: (any) -> any, expiration: number)
		local e = data[key]
		if e and e.expires <= now() then
			e = nil
		end
		local new = fn(if e then deepCopy(e.value) else nil)
		if new == nil then
			return nil
		end
		data[key] = { value = deepCopy(new), expires = now() + expiration }
		return deepCopy(new)
	end
	function m.GetAsync(_, key: string)
		local e = data[key]
		return if e and e.expires > now() then deepCopy(e.value) else nil
	end
	return m
end

function Memory.messaging()
	local subs = {}
	local ms = {}
	function ms.PublishAsync(_, topic: string, message: any)
		for _, s in subs do
			if s.topic == topic then
				task.defer(s.fn, { Data = deepCopy(message), Sent = os.time() })
			end
		end
	end
	function ms.SubscribeAsync(_, topic: string, fn: (any) -> ())
		local s = { topic = topic, fn = fn }
		table.insert(subs, s)
		return {
			Disconnect = function()
				local at = table.find(subs, s)
				if at then
					table.remove(subs, at)
				end
			end,
		}
	end
	return ms
end

Stores.services = {}
function Stores.services.memory(now: (() -> number)?): any
	local clock = now or os.time
	return {
		mode = "local",
		dataStore = Memory.dataStore(),
		ordered = Memory.orderedStore(),
		index = Memory.sortedMap(clock),
		sales = Memory.sortedMap(clock),
		leases = Memory.hashMap(clock),
		messaging = Memory.messaging(),
	}
end
Stores.Memory = Memory

-- Roblox's real services, probed: nil and why when this server can't use them
function Stores.services.roblox(name: string): (any?, string?)
	local ok, res = pcall(function()
		local DSS = game:GetService("DataStoreService")
		local MSS = game:GetService("MemoryStoreService")
		local MS = game:GetService("MessagingService")
		if type(DSS) ~= "userdata" and (type(DSS) ~= "table" or type(DSS.GetDataStore) ~= "function") then
			return { missing = true }
		end
		local ds = DSS:GetDataStore(name)
		local ordered = DSS:GetOrderedDataStore(name .. "_Ends")
		-- a read of a key that isn't there: it answers, or this server has no DataStore
		ds:GetAsync("probe")
		-- (the MemoryStore is only the index: without it the house still trades, it just can't
		-- be searched until it answers)
		local index, sales, leases = nil, nil, nil
		pcall(function()
			local i = MSS:GetSortedMap(name .. "_Index")
			i:GetRangeAsync(Enum.SortDirection.Ascending, 1)
			index, sales, leases = i, MSS:GetSortedMap(name .. "_Sales"), MSS:GetHashMap(name .. "_Leases")
		end)
		return {
			mode = "worldwide",
			dataStore = ds,
			ordered = ordered,
			index = index,
			sales = sales,
			leases = leases,
			messaging = MS,
			budget = function(): number
				return DSS:GetRequestBudgetForRequestType(Enum.DataStoreRequestType.UpdateAsync)
			end,
		}
	end)
	if not ok then
		return nil, tostring(res)
	end
	if res.missing then
		return nil, "missing"
	end
	return res, nil
end

-- is this a live game server (not Studio, not a test)? A live server never keeps the auction
-- house in memory: its profiles are real, and a listing that died with the server would not be
function Stores.isLiveServer(): boolean
	local ok, live = pcall(function()
		local RS = game:GetService("RunService")
		local DSS = game:GetService("DataStoreService")
		if type(DSS) == "table" and type(DSS.GetDataStore) ~= "function" then
			return false -- a stub: a test
		end
		return not RS:IsStudio()
	end)
	return ok and live == true
end

-- ── the wrapper the auction house uses ──────────────────────────────────────
-- services: what Stores.services.* returns (or a test's fakes, with the same API).
-- opts: { now = fn, wait = fn (task.wait), log = fn, tries = n }
function Stores.wrap(services: any, opts: any?): any
	opts = opts or {}
	local now = opts.now or os.time
	local wait = opts.wait or function(t: number)
		task.wait(t)
	end
	local log = opts.log or function(...)
		warn("[AuctionHouse]", ...)
	end
	local TRIES = opts.tries or 4
	local ds, ordered, index, sales, leases, messaging = services.dataStore, services.ordered, services.index, services.sales, services.leases, services.messaging
	local ASC = nil
	pcall(function()
		ASC = Enum.SortDirection.Ascending
	end)

	local store = { mode = services.mode or "local", services = services }

	-- requests left (UpdateAsync) before the minute's budget runs out
	function store:budget(): number
		if services.budget then
			local ok, n = pcall(services.budget)
			if ok and type(n) == "number" then
				return n
			end
			return 0
		end
		return math.huge
	end
	-- (a player's own action waits for a little budget; background work just skips a round)
	local function waitBudget()
		for _ = 1, 20 do
			if store:budget() > 0 then
				return
			end
			wait(0.5)
		end
	end

	function store:update(key: string, fn: (any) -> (any, any)): (boolean, any, any)
		local outcome, seen = nil, nil
		local function transform(old: any)
			local new, out = fn(old)
			outcome = out
			seen = if new ~= nil then new else old
			return new
		end
		local backoff = 0.25
		for attempt = 1, TRIES do
			outcome, seen = nil, nil
			waitBudget()
			local ok, err = pcall(function()
				return ds:UpdateAsync(key, transform)
			end)
			if ok then
				return true, seen, outcome
			end
			if attempt == TRIES then
				log("UpdateAsync " .. key .. " failed: " .. tostring(err))
			end
			wait(backoff)
			backoff *= 2
		end
		return false, nil, nil
	end

	-- a read past GetAsync's 4-second cache (an UpdateAsync that writes nothing)
	function store:fresh(key: string): (boolean, any)
		local ok, value = store:update(key, function(old: any)
			return nil, "read"
		end)
		return ok, value
	end

	function store:get(key: string): (boolean, any)
		local backoff = 0.25
		for attempt = 1, 3 do
			local ok, value = pcall(function()
				return ds:GetAsync(key)
			end)
			if ok then
				return true, value
			end
			if attempt == 3 then
				log("GetAsync " .. key .. " failed: " .. tostring(value))
			end
			wait(backoff)
			backoff *= 2
		end
		return false, nil
	end

	-- the durable schedule (OrderedDataStore: integer values)
	function store:schedulePut(id: string, ends: number): boolean
		if not ordered then
			return false
		end
		local ok = pcall(function()
			ordered:SetAsync(id, math.floor(ends))
		end)
		return ok
	end
	function store:scheduleRemove(id: string): boolean
		if not ordered then
			return false
		end
		local ok = pcall(function()
			ordered:RemoveAsync(id)
		end)
		return ok
	end
	function store:scheduleDue(t: number, n: number): { string }
		local out = {}
		if not ordered then
			return out
		end
		pcall(function()
			local pages = ordered:GetSortedAsync(true, math.clamp(n, 1, 100), nil, math.floor(t))
			for _, row in pages:GetCurrentPage() do
				table.insert(out, row.key)
			end
		end)
		return out
	end

	-- the searchable index (MemoryStore SortedMap, by end time)
	function store:indexPut(id: string, summary: any, ends: number): boolean
		if not index then
			return false
		end
		local ttl = math.clamp(math.floor(ends - now() + Stores.INDEX_TTL_EXTRA), 60, Stores.MAX_TTL)
		local ok, err = pcall(function()
			index:SetAsync(id, summary, ttl, math.floor(ends))
		end)
		if not ok then
			log("index write failed: " .. tostring(err))
		end
		return ok
	end
	function store:indexRemove(id: string): boolean
		if not index then
			return false
		end
		local ok = pcall(function()
			index:RemoveAsync(id)
		end)
		return ok
	end
	-- every entry, by end time, up to max (pages of 200): { { id, v, ends } }
	function store:indexScan(max: number): ({ any }, boolean)
		local out = {}
		if not index then
			return out, false
		end
		local lower = nil
		local complete = false
		while #out < max do
			local ok, page = pcall(function()
				return index:GetRangeAsync(ASC, math.min(Stores.SCAN_PAGE, max - #out), lower, nil)
			end)
			if not ok or type(page) ~= "table" then
				return out, false
			end
			for _, row in page do
				table.insert(out, { id = row.key, v = row.value, ends = row.sortKey })
			end
			if #page < Stores.SCAN_PAGE then
				complete = true
				break
			end
			local last = page[#page]
			lower = { key = last.key, sortKey = last.sortKey }
		end
		return out, complete
	end

	-- recent sales (MemoryStore SortedMap by key: the last few numbers)
	function store:salesAdd(key: string, n: number)
		if not sales then
			return
		end
		pcall(function()
			sales:UpdateAsync(key, function(old: any)
				local list = if type(old) == "table" then old else {}
				table.insert(list, n)
				while #list > Stores.SALES_KEEP do
					table.remove(list, 1)
				end
				return list, nil
			end, Stores.SALES_TTL)
		end)
	end
	function store:salesScan(): { [string]: { number } }
		local out = {}
		if not sales then
			return out
		end
		local lower = nil
		for _ = 1, 10 do
			local ok, page = pcall(function()
				return sales:GetRangeAsync(ASC, Stores.SCAN_PAGE, lower, nil)
			end)
			if not ok or type(page) ~= "table" then
				break
			end
			for _, row in page do
				if type(row.value) == "table" then
					out[row.key] = row.value
				end
			end
			if #page < Stores.SCAN_PAGE then
				break
			end
			lower = { key = page[#page].key, sortKey = page[#page].sortKey }
		end
		return out
	end

	-- a short claim on some work (a sweep of one listing): true when this server holds it
	function store:lease(key: string, seconds: number, owner: string): boolean
		if not leases then
			return true
		end
		local got = false
		local ok = pcall(function()
			leases:UpdateAsync(key, function(old: any)
				if old ~= nil and old ~= owner then
					got = false
					return nil
				end
				got = true
				return owner
			end, seconds)
		end)
		-- (MemoryStore down: sweep anyway; the DataStore's UpdateAsync keeps it right)
		return if ok then got else true
	end

	local TOPIC = opts.topic or "AuctionHouse"
	function store:publish(msg: any)
		if not messaging then
			return
		end
		task.spawn(pcall, function()
			messaging:PublishAsync(TOPIC, msg)
		end)
	end
	function store:subscribe(fn: (any) -> ())
		if not messaging then
			return
		end
		task.spawn(pcall, function()
			messaging:SubscribeAsync(TOPIC, function(packet: any)
				local data = if type(packet) == "table" then packet.Data else nil
				if type(data) == "table" then
					fn(data)
				end
			end)
		end)
	end

	return store
end

-- the auction house's stores: the real ones if this server has them; else the stand-in where
-- it's safe (Studio, tests), else closed (a live server: open again later)
function Stores.open(name: string, opts: any?): (any?, string)
	opts = opts or {}
	if opts.services then
		return Stores.wrap(opts.services, opts), opts.services.mode or "local"
	end
	local real, why = Stores.services.roblox(name)
	if real then
		return Stores.wrap(real, opts), "worldwide"
	end
	if Stores.isLiveServer() then
		(opts.log or warn)("[AuctionHouse] DataStore/MemoryStore unavailable (" .. tostring(why) .. "): closed until they answer")
		return nil, "closed"
	end
	return Stores.wrap(Stores.services.memory(opts.now), opts), "local"
end

return Stores
