--[[
	AFTER THE CROWN (Games/BitLeveling/CrownGates): the week's Crown Gate, its clock and its board,
	and the rival who comes to see whose crown is real. HunterLive/Upgrades installs it.

		local A = AfterCrown.install({ S, sim, lifeOf, tierOf })
		A.gateEnd(inst, outcome)        a Crown Gate walked: the time, kept if it is their best this week
		A.view(player) -> { name, oath, title, best?, place?, top = { { name, time, you? } }, days }
		A.sync(life, tier, crown?)      the flags the cards ask for (up_monarch, crown_<id>)

	The board: an OrderedDataStore a week (BL_CrownGate_<week>: UserId -> tenths of a second, the
	least first), read at most every minute; without DataStores this server's memory stands in.
	Handler hwCrownGate -> { ok, toast }: the week's card (Events/AfterCrown), for a Monarch.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AfterCrown = {}
local TOP, CACHE = 10, 60

function AfterCrown.install(L: any): any
	local S, sim = L.S, L.sim
	local Gates = require((_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("CrownGates")) :: any
	local City = require((_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("CrownCity")) :: any
	local A: any = {}
	local memory: { [number]: { [string]: number } } = {}
	local names: { [string]: string } = {}
	local cache: any = nil

	local function store(week: number): any
		local ok, s = pcall(function()
			return game:GetService("DataStoreService"):GetOrderedDataStore("BL_CrownGate_" .. week)
		end)
		return if ok then s else nil
	end
	function A.now(): (number, number, number)
		return Gates.week(os.time())
	end
	local function nameOf(key: string): string
		if not names[key] then
			local ok, n = pcall(function()
				return Players:GetNameFromUserIdAsync(tonumber(key) :: number)
			end)
			names[key] = if ok and type(n) == "string" then n else "A Monarch"
		end
		return names[key]
	end
	function A.record(player: Player, seconds: number): boolean
		local week = A.now()
		local key = tostring(player.UserId)
		names[key] = player.DisplayName
		memory[week] = memory[week] or {}
		local was = memory[week][key]
		local t = math.max(1, math.floor(seconds * 10 + 0.5))
		if was and was <= t then
			return false
		end
		memory[week][key] = t
		cache = nil
		local s = store(week)
		if s then
			task.spawn(pcall, function()
				s:UpdateAsync(key, function(old: any)
					return if type(old) == "number" and old > 0 then math.min(old, t) else t
				end)
			end)
		end
		return true
	end
	local function board(week: number): { any }
		if cache and cache.week == week and os.clock() - cache.at < CACHE then
			return cache.rows
		end
		local all: { [string]: number } = {}
		local s = store(week)
		if s then
			local ok, page = pcall(function()
				return s:GetSortedAsync(true, TOP):GetCurrentPage()
			end)
			for _, item in if ok and type(page) == "table" then page else {} do
				all[tostring(item.key)] = tonumber(item.value) or 0
			end
		end
		for key, t in memory[week] or {} do
			all[key] = math.min(all[key] or math.huge, t)
		end
		local rows = {}
		for key, t in all do
			table.insert(rows, { key = key, t = t })
		end
		table.sort(rows, function(a, b)
			return if a.t == b.t then a.key < b.key else a.t < b.t
		end)
		cache = { week = week, at = os.clock(), rows = rows }
		return rows
	end
	function A.view(player: Player?): any
		local week, turn, left = A.now()
		local def = Gates.weeks[turn]
		local out: any = { title = def.title, keeper = def.bossName, oath = def.oath.line, days = math.max(1, math.ceil(left / 86400)), top = {} }
		for i, r in board(week) do
			local you = player ~= nil and r.key == tostring(player.UserId)
			if you then
				out.best, out.place = r.t / 10, i
			end
			if i <= 5 then
				table.insert(out.top, { name = nameOf(r.key), time = r.t / 10, you = you or nil })
			end
		end
		return out
	end

	function A.sync(life: any, tier: number, crown: string?)
		if type(life) == "table" and type(life.flags) == "table" then
			life.flags.up_monarch = (tier >= 3) or nil
			-- (whose crown: the one thing only they can do for the city, Activities_Crown)
			for id in City.byId do
				life.flags["crown_" .. id] = (tier >= 3 and id == crown) or nil
			end
		end
	end
	function A.gateEnd(inst: any, outcome: string)
		local def = inst.storyDef
		if not def or outcome ~= "won" then
			return
		end
		if def.rival then
			local life = inst.trialLife
			if life and life.flags then
				life.flags.rival_beaten = (tonumber(life.flags.rival_beaten) or 0) + 1
			end
			return
		end
		if not def.crownGate or not inst.trialTook then
			return
		end
		for player, st in inst.players or {} do
			local session = S.sessions[player]
			if session and st ~= "fled" and L.tierOf(session) >= 3 then
				local best = A.record(player, inst.trialTook)
				local v = A.view(player)
				local t = inst.trialTook
				pcall(function()
					L.event:FireClient(player, { fx = "story", who = "", tone = "party", line = string.format("%d:%02d.%s%s", t // 60, math.floor(t % 60), if best then " Your best this week." else string.format(" Your best is still %d:%02d.", (v.best or t) // 60, math.floor((v.best or t) % 60)), if v.place then string.format(" That's place %d.", v.place) else "") })
				end)
			end
		end
	end
	function S.handlers.hwCrownGate(player: Player, session: any): any
		local life = L.lifeOf(session)
		if not life then
			return { ok = false, error = "No life to send." }
		end
		if L.tierOf(session) < 3 then
			return { ok = false, error = "The Crown Gate only opens for a Monarch." }
		end
		life.flags.up_monarch = true
		local report, err = sim:forceEvent(life, "bl_crown_gate")
		if not report then
			return { ok = false, error = err or "The Crown Gate is closed right now." }
		end
		if S.pushTo and S.lifeResponse then
			pcall(function()
				S.pushTo(player, S.lifeResponse(session, report))
			end)
		end
		return { ok = true, toast = "The Crown Gate's card is waiting in your life." }
	end
	return A
end

return AfterCrown
