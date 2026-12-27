--[[
	A GATE'S FIGHT BEGINS WITH ITS MODELS THERE (server/HunterLive/GateReady, client/KitDresser.tellReady,
	Hunter/MonsterKit).
		lune run tests/gate_ready_check
	Gates of every rank as the server lays them out (kinds and bosses out of the game's own lists), one
	player's device beside it, at 60 pictures a second, every kind's meshes made as in the game: 3 ms of a
	picture at a time, by this machine's own clock, and its data over a line of 4 Mbit.
	  1. how many of those who stand there when the fight begins are still in their stand-in shapes
	  2. nobody waits longer than the seconds it says, whatever a device does or doesn't say
]]
local roblox = require("@lune/roblox")
local Loader = require("./loader")
local I, CF, V3 = roblox.Instance, roblox.CFrame, roblox.Vector3
local failures = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and detail ~= nil then ": " .. tostring(detail) else ""))
	if not ok then
		failures += 1
	end
end
local FRAME = 1 / 60
local now = 0
local threads: { any } = {}
local spent = 0 -- (this machine's seconds in the picture that is being made)
local real = os.clock
local mark = 0
local function clock(): number
	return now + (real() - mark)
end
local function step(co: thread, ...)
	local ok, wait = coroutine.resume(co, ...)
	if not ok then
		check(false, "a thread failed", wait)
	elseif coroutine.status(co) ~= "dead" then
		table.insert(threads, { co = co, at = now + (tonumber(wait) or 0) })
	end
end
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local client = Loader.preload(Loader.node("src/client", "Client", nil))
roblox.implementMethod("Instance", "GetAttributeChangedSignal", function()
	return { Connect = function()
		return { Disconnect = function() end }
	end }
end)
-- the way from the client to the server
local heard: any = nil
local toServer = 0
local player: any = { UserId = 1, _a = {} }
function player:GetAttribute(k: string): any
	return self._a[k]
end
function player:SetAttribute(k: string, v: any)
	self._a[k] = v
end
local event = { OnServerEvent = { Connect = function(_, fn)
	heard = fn
end }, FireServer = function(_, ...)
	toServer += 1
	if heard then
		heard(player, ...)
	end
end }
local remotes = { FindFirstChild = function()
	return event
end, WaitForChild = function()
	return event
end }
local rs = { WaitForChild = function()
	return setmetatable({ WaitForChild = function(_, name: string)
		return if name == "Remotes" then remotes else (shared :: any)[name]
	end, FindFirstChild = function(_, name: string)
		return if name == "Remotes" then remotes else (shared :: any)[name]
	end }, { __index = function(_, name)
		return (shared :: any)[name]
	end })
end, FindFirstChild = function()
	return nil
end }
Loader.globals = {
	Instance = I, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = V3, CFrame = CF, Color3 = roblox.Color3,
	Enum = roblox.Enum, Font = roblox.Font, ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	workspace = I.new("Folder"), warn = function() end, print = function() end,
	task = {
		spawn = function(f, ...)
			step(coroutine.create(f), ...)
		end,
		defer = function(f, ...)
			step(coroutine.create(f), ...)
		end,
		delay = function(t, f, ...)
			local args = table.pack(...)
			table.insert(threads, { co = coroutine.create(function()
				f(table.unpack(args, 1, args.n))
			end), at = now + (t or 0) })
		end,
		wait = function(t)
			return coroutine.yield(t)
		end,
	},
	os = setmetatable({ clock = clock }, { __index = os }),
	game = { GetService = function(_, name)
		if name == "RunService" then
			return { IsClient = function()
				return true
			end, IsServer = function()
				return false
			end, IsStudio = function()
				return false
			end }
		elseif name == "ReplicatedStorage" then
			return rs
		elseif name == "Players" then
			return { PlayerRemoving = { Connect = function() end }, LocalPlayer = player }
		end
		return {}
	end },
}
local From = Loader.require(shared.Hunter.KitFromData)
local MB = 0.5 -- megabytes a second
local MAKE = 0.004 -- seconds the engine takes to make a mesh of it, about
From.extra = function(entries: any)
	local m = I.new("Model")
	for _, e in entries do
		local p = I.new("MeshPart")
		p.Name = e[1]
		p.Parent = m
		spent += MAKE
		if spent > 0.008 then
			spent = 0
			coroutine.yield(0)
		end
	end
	return m, {}
end
local Kit = Loader.require(shared.Hunter.MonsterKit)
local Dresser = Loader.require(client.KitDresser)
local GateReady = Loader.require(server.HunterLive.GateReady)
-- (the server keeps the models' data: a kind's comes over the line first)
local PackParts = Loader.require(shared.Hunter.PackParts)
local lineFree = 0
PackParts.away = function(pack)
	return pack ~= nil and pack.Name == "MonsterPack"
end
PackParts.want = function() end
local come: { [string]: number } = {}
PackParts.text = function(_, mod: string, key: string, size: number?)
	if not come[key] then
		lineFree = math.max(lineFree, now) + (size or 4000) * 1.25 / (MB * 1e6)
		come[key] = lineFree + 0.08
	end
	while now < come[key] do
		coroutine.yield(0)
	end
	return Loader.require(shared.Hunter.MonsterPack[mod])[key]
end
Dresser.useMonsters(Kit)

-- the game's own Gates: some of each rank
local Monsters = Loader.require(shared.Hunter.Monsters)
local BossSets: { { string } } = {}
for _, id in Kit.ids() do
	local r = string.match(id, "^mid_") and 1 or string.match(id, "^tb_") and 2
	if r then
		BossSets[r] = BossSets[r] or {}
		table.insert(BossSets[r], id)
	end
end
local byRank: { [number]: { string } } = {}
for id, d in Monsters.DEFS do
	if Kit.has(id) then
		byRank[d.rank] = byRank[d.rank] or {}
		table.insert(byRank[d.rank], id)
	end
end
for _, list in byRank do
	table.sort(list)
end
local seed = 7
local function pick(list: { string }): string
	seed = (seed * 48271) % 2147483647
	return list[seed % #list + 1]
end
local function gate(rank: number): any
	local kinds = {}
	for _ = 1, 4 do
		table.insert(kinds, pick(byRank[rank] or byRank[1]))
	end
	return { rank = rank, kinds = kinds, players = { [player] = "in" }, rooms = {
		{ kind = "fight", kinds = { kinds[1], kinds[2], kinds[3] } },
		{ kind = "fight", bossId = pick(BossSets[1]) },
		{ kind = "boss", bossId = pick(BossSets[2]) },
	} }
end
local function kindsIn(inst: any): string
	local out = table.clone(inst.kinds)
	for _, r in inst.rooms do
		if r.bossId then
			table.insert(out, r.bossId)
		end
	end
	return table.concat(out, ",")
end
local function advance(seconds: number, each: (() -> boolean)?): number
	local to = now + seconds
	while now < to do
		now += FRAME
		mark = real()
		spent = 0
		local due = {}
		for i = #threads, 1, -1 do
			if threads[i].at <= now then
				table.insert(due, 1, table.remove(threads, i))
			end
		end
		for _, t in due do
			mark = real()
			step(t.co, FRAME)
		end
		mark = real()
		if each and each() then
			break
		end
	end
	return now
end
local function waited(inst: any, k: number, most: number): number
	local from = now
	advance(most, function()
		return not GateReady.waiting(inst, inst.rooms[k], now)
	end)
	return now - from
end

print("1. who is still in stand-in shapes when the fight begins")
local short, longest, asked = {}, 0, 0
for rank = 1, 6 do
	for n = 1, 3 do
		local inst = gate(rank)
		local list = kindsIn(inst)
		player:SetAttribute("GateKinds", list)
		Kit.expect(string.split(list, ","))
		Loader.globals.task.spawn(Dresser.tellReady, player, list, event)
		advance(3) -- (the way in: Dungeon's ENTRY_WAIT)
		local t = waited(inst, 1, 60)
		longest = math.max(longest, t)
		for _, id in GateReady.kindsOf(inst, inst.rooms[1]) do
			asked += 1
			local done, all = Kit.ready({ id })
			if done < all then
				table.insert(short, string.format("%s (rank %d)", id, rank))
			end
		end
		-- (the first two halls take a while; then its boss)
		advance(20)
		local b = waited(inst, 3, 60)
		longest = math.max(longest, b)
		for _, id in GateReady.kindsOf(inst, inst.rooms[3]) do
			asked += 1
			local done, all = Kit.ready({ id })
			if done < all then
				table.insert(short, id .. " (boss)")
			end
		end
	end
end
check(#short == 0, string.format("18 Gates, %d kinds and bosses: all of them in their models; the longest wait at a door %.1f s", asked, longest), table.concat(short, ", "))
check(toServer < 18 * 12, string.format("and the server heard of it %d times", toServer), toServer)

print("2. never longer than it says")
do
	local inst = gate(3)
	GateReady.told(player, {})
	player:SetAttribute("GateKinds", kindsIn(inst))
	local t = waited(inst, 1, 60)
	check(math.abs(t - GateReady.HOLD) < 0.1, string.format("a device that gets none of them made: %.1f s, then the fight starts", t), t)
	local b = waited(inst, 3, 60)
	check(math.abs(b - GateReady.BOSS) < 0.1, string.format("and %.1f s at its boss's door", b), b)
	check(waited(inst, 1, 60) < 0.1, "a hall that has begun is never held again")
	local quiet: any = { UserId = 2, GetAttribute = function()
		return kindsIn(inst)
	end }
	local alone = gate(5)
	alone.players = { [quiet] = "in" }
	check(waited(alone, 1, 60) < 0.1, "a device that never says a word isn't waited for")
	player:SetAttribute("GateKinds", "nobody")
	check(waited(gate(4), 1, 60) < 0.1, "and nobody waits for a model a device was never asked for")
	GateReady.told(player, "goblin")
	GateReady.told(player, { 5, {}, string.rep("x", 500) })
	check(true, "nonsense from a client is no fault")
	local empty = { kinds = {}, players = {}, rooms = { { kind = "fight", kinds = {} } } }
	check(waited(empty, 1, 60) < 0.1, "a hall with nobody in it holds nobody")
end
print(if failures == 0 then "== all ok" else "== " .. failures .. " FAILED")
if failures > 0 then
	require("@lune/process").exit(1)
end
