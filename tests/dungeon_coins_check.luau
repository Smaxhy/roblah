--[[
	THREE LUCKY COINS (server/HunterLive/DungeonCoins): in every kind of place they lie where somebody can walk up to them, off
	the straight way through; and on the live server all of them bring a chest down.
		lune run tests/dungeon_coins_check          both       built / live     one of them
	Exit code 1 on any failure.
]]
local process = require("@lune/process")
process.env.LIFESIM_PACK = "BitLeveling"
local WHAT = process.args[1]

if WHAT == "live" then
	local Rig = require("./work_rig")
	local GateRig = require("./gate_rig")
	Rig.run("dungeon_coins_check live", { maxSeconds = 6000, hunters = { { "Mina", 501, 2, "fighter" }, { "Kai", 502, 2, "healer" }, { "Jun", 503, 2, "mage" } } }, function(t)
		local D = t.S.HunterLive.dungeons
		local V3 = t.Vector3
		local R = GateRig(t)
		local mina = t.who[1]
		D.forceLayout, D.forceDrop, D.forceRide = "linear", false, false
		local inst = R.start(mina, {})
		if not inst then
			return
		end
		local s = inst.coins
		t.check(s ~= nil and s.of >= 2 and s.of <= 3, "a D-rank Gate has them", s and s.of)
		if not s then
			return
		end
		local m0 = t.mark()
		local function cues(what: string): number
			local n = 0
			for _, d in t.pushesTo(mina.p, m0) do
				n += if type(d) == "table" and d.fx == "own" and d.what == what then 1 else 0
			end
			return n
		end
		local function said(words: string): number
			local n = 0
			for _, d in t.pushesTo(mina.p, m0) do
				n += if type(d) == "table" and d.fx == "story" and type(d.line) == "string" and string.find(d.line, words, 1, true) then 1 else 0
			end
			return n
		end
		local chests, hurt = 0, nil
		for k, z in s.list do
			if z.room > inst.at then
				R.toHall(inst, z.room, { mina })
			end
			local room = inst.rooms[z.room]
			t.put(mina.p, room.layout.near + V3.new(0, 3, -14))
			t.wait(2)
			for _ = 1, 200 do
				if room.state == "cleared" then
					break
				end
				for _, m in room.monsters do
					if D.hpOf(m) > 0 then
						m.hum.Health = 0
					end
				end
				t.wait(0.25)
			end
			t.wait(1)
			t.check(s.n == k - 1 and z.m.Parent ~= nil, "coin " .. k .. " (hall " .. z.room .. ") is there, and nobody has it by walking past")
			local hum = mina.p.Character:FindFirstChildOfClass("Humanoid")
			hum.Health = hum.MaxHealth * 0.5
			hurt = hum.Health
			chests = #(inst.chests or {})
			t.put(mina.p, z.at)
			t.wait(1)
			t.check(z.got and s.n == k and z.m.Parent == nil and hum.Health > hurt, "she walks into it: it is hers, and it does her good", string.format("%s %d, %.0f from %.0f", tostring(z.got), s.n, hum.Health, hurt))
			t.check(#(inst.chests or {}) == chests + (if k == s.of then 1 else 0), if k == s.of then "all of them: a chest" else "no chest yet", #(inst.chests or {}) .. " from " .. chests)
		end
		t.check(cues("got") == s.of and cues("coin") >= s.of - 1, "each is seen turning, and rings", cues("coin") .. ", " .. cues("got"))
		t.check(said("lucky coin") == 1 and said("Here's your chest") == 1, "one line at the first and one at the last", said("lucky coin") .. ", " .. said("Here's your chest"))
		local c = inst.chests[#inst.chests]
		t.check(c ~= nil and D.openChest(c, mina.p), "and it opens")
		t.check(R.toEnd(inst, { mina }) and inst.state == "won", "and on to the end of the Gate", inst.state)
		R.home(inst, { mina })
	end)
	return
end

local failures = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and detail ~= nil then ": " .. tostring(detail) else ""))
	failures += if ok then 0 else 1
end
local roblox = require("@lune/roblox")
local Loader = require("./loader")
local V3 = roblox.Vector3
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
Loader.globals = {
	Instance = roblox.Instance, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = V3,
	CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font,
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	game = { GetService = function(_, name)
		if name == "ReplicatedStorage" then
			return { WaitForChild = function()
				return shared
			end }
		end
		return {}
	end },
}
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local DB = Loader.require(server.HunterLive.DungeonBuilder)
local Coins = Loader.require(server.HunterLive.DungeonCoins)
local Fall = Loader.require(server.HunterLive.DungeonFall)
print("built: where they lie, in every kind of place")
local none, short = {}, {}
local LETTER = { "E", "D", "C", "B", "A", "S" }
local bad, gates, full, coins, high, near = {}, 0, 0, 0, 0, 0
for k, t in DB.Types.list do
	if t.breakOnly or not t.ranks or not t.ranks[1] then
		continue
	end
	local rank = t.ranks[1 + k % #t.ranks]
	local lays = t.layouts or { "linear" }
	local lay = lays[1 + k % #lays]
	local seed = 71 + k * 29
	local stages = DB.plan({ theme = t.id, kind = "raid", rank = rank, seed = seed, layout = lay, stages = { { kind = "halls" }, { kind = "boss", boss = "minotaur" } } })
	local built = DB.build({ theme = t.id, rank = rank, seed = seed, stages = stages, origin = V3.new(0, 0, 0) })
	local inst: any = { id = seed, raid = true, rooms = {} }
	for i, e in built.rooms do
		local st = stages[i]
		table.insert(inst.rooms, { index = i, kind = if st.kind == "boss" then "boss" else "halls", layout = e, event = st.event, mid = st.mid, alt = e.alt })
	end
	local solid, ground = {}, {}
	for _, d in built.model:GetDescendants() do
		if d:IsA("BasePart") and d.CanCollide then
			if d:GetAttribute("Floor") == true then
				table.insert(ground, { part = d, cf = d.CFrame, half = d.Size / 2, wedge = d.ClassName == "WedgePart" })
			end
			table.insert(solid, { p = d, cf = d.CFrame, half = d.Size / 2 })
		end
	end
	local halls = Coins.halls(inst)
	if #halls == 0 then
		table.insert(none, t.id .. " " .. LETTER[rank] .. " " .. lay)
		continue
	end
	gates += 1
	local n = 0
	for q, room in halls do
		local L = room.layout
		local at = Coins.spot(L, inst.id + q, built.model)
		if not at then
			table.insert(short, string.format("%s %s %s hall %d (%s, %s, %dx%d, %d stands)", t.id, LETTER[rank], lay, room.index, tostring(L.shape), tostring(L.event), L.size.X, L.size.Y, #(L.stands or {})))
			continue
		end
		n += 1
		coins += 1
		high += if L.ledge and at.Y > L.floorY + 3 then 1 else 0
		near += math.abs(at.X - L.center.X)
		if math.abs(at.X - L.center.X) < 10 and not (L.ledge and at.Y > L.floorY + 3) then
			table.insert(bad, string.format("%s hall %d: on the straight way through", t.id, room.index))
		end
		-- (a Hunter stands there: nothing solid from the knees to the head, and something under it)
		for _, b in solid do
			local l = b.cf:PointToObjectSpace(at + V3.new(0, 3.2, 0))
			if math.abs(l.X) < b.half.X + 1 and math.abs(l.Y) < b.half.Y + 1.6 and math.abs(l.Z) < b.half.Z + 1 then
				table.insert(bad, string.format("%s hall %d: inside %s", t.id, room.index, b.p.Name))
				break
			end
		end
		local y = Fall.under(ground, at + V3.new(0, 3, 0))
		local high2 = L.ledge and at.Y > L.floorY + 3
		if not high2 and (not y or math.abs(y - at.Y) > 1.2) then
			table.insert(bad, string.format("%s hall %d: no floor under it (%s)", t.id, room.index, tostring(y and y - at.Y)))
		end
	end
	full += if n == #halls then 1 else 0
end
check(#bad == 0, string.format("%d coins in %d Gates: each on a floor, clear of everything, off the way through (%d up on the high ground, %.0f studs from the middle line)", coins, gates, high, near / math.max(1, coins)), #bad .. "\n          " .. table.concat(bad, "\n          ", 1, math.min(16, #bad)))
check(#none <= 0.2 * (gates + #none), "nearly every Gate has some", table.concat(none, ", "))
print("        without: " .. table.concat(none, ", "))
check(full >= gates * 0.95, string.format("%d of %d Gates have all of theirs", full, gates), table.concat(short, "; "))
if WHAT == nil then
	local out = process.exec("lune", { "run", "tests/dungeon_coins_check", "live" })
	print(out.stdout)
	if not out.ok then
		print(string.sub(out.stderr, 1, 600))
	end
	failures += if out.ok then 0 else 1
end
print(if failures == 0 then "\ndungeon_coins_check: all ok" else string.format("\ndungeon_coins_check: %d FAILED", failures))
process.exit(if failures == 0 then 0 else 1)
