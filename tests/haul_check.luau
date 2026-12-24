--[[
	WHAT A CLEARED GATE PAYS AND SHOWS (server/HunterLive/ClearHaul, client/UI/HaulCard), on the real
	server and client.
		lune run tests/haul_check [phone]
]]
local process = require("@lune/process")
local Rig = require("../tools/ui/rig")
local States = require("../tools/ui/states")
local Loader = require("./loader")
States.pack = "BitLeveling"
-- (lune run tests/haul_check phone: the same walk at a phone's size)
local DEVICE = require("@lune/process").args[1] or "pc"
local h = Rig.boot(DEVICE, { pack = "BitLeveling" })
local fails, finished = 0, false
local function check(ok: any, what: string, detail: any?)
	if not ok then
		fails += 1
	end
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if ok or detail == nil then "" else "  (" .. tostring(detail) .. ")"))
end

Rig.run(h, function()
	for _, s in States.list do
		if not States.forPack(s, "BitLeveling") then
			continue
		end
		pcall(h.dismissDaily)
		pcall(s.run, h)
		h.wait(s.settle or 0.6)
		if s.name == "hud" then
			break
		end
	end
	h.waitFor(function()
		return h.state.life ~= nil and h.state.life.alive
	end, 30, "no life after the birth")
	h.wait(2)
	pcall(h.dismissDaily)
	h.admin({ op = "stat", stat = "age", value = 24 })
	h.admin({ op = "rank", rank = 1 })
	h.clearPending()
	h.closeSheets()
	local S = h.S
	local me = nil
	for p in S.sessions do
		me = p
	end
	local V3, CF = h.roblox.Vector3, h.roblox.CFrame
	local Map = h.require(h.serverRoot.HunterLive.Map)
	-- (the rig has no ground to hit and no remote back to the server: both, here)
	local ground = nil
	Loader.globals.TestRaycast = function(from: any, dir: any)
		if ground and dir.Y < -100 then
			return { Position = V3.new(from.X, ground, from.Z), Normal = V3.new(0, 1, 0), Distance = from.Y - ground, Instance = nil }
		end
		return nil
	end
	local sent = {}
	h.roblox.implementMethod("RemoteEvent", "FireServer", function(_, action: any)
		table.insert(sent, action)
		if action == "leaveDungeon" then
			S.HunterLive.dungeons.leave(me)
		end
	end)
	local HL = h.require(h.clientRoot.HunterLive)
	h.vtask.spawn(function()
		local ok, err = pcall(HL.start)
		if not ok then
			check(false, "client/HunterLive starts", err)
		end
	end)
	h.vtask.spawn(function()
		local ok, err = pcall(h.require(h.clientRoot.Movement).start)
		if not ok then
			check(false, "client/Movement starts", err)
		end
	end)
	h.wait(1.5)
	local Sim = h.require(h.sharedRoot.Engine.Sim)
	local function lifeNow()
		return S.sessions[me].profile.Data.life
	end
	local function human()
		local ch = me.Character
		return ch and ch:FindFirstChildOfClass("Humanoid"), ch
	end
	local function fall()
		local hum = human()
		if not hum then
			return check(false, "a body to fall with")
		end
		hum.Health = 0
		hum.Died:Fire()
		h.wait(1)
	end
	local function city()
		h.actions.walkCity()
		h.waitFor(function()
			return HL.walking == true and me.Character ~= nil
		end, 20, "never got into the city")
		h.wait(1)
		h.call("hwGuildHome", { op = "return" }) -- (out of the flat's door)
		h.wait(0.5)
		me.Character:PivotTo(CF.new((Map.spawns[2] or Map.spawns[1]) + V3.new(14, 3, 6)))
		ground = me.Character.PrimaryPart.Position.Y - 3
	end
	local function fresh(diff: string)
		local l = lifeNow()
		l.alive, l.livesUsed, l.difficulty, l.savedOnce, l.battle, l.pending, l.death = true, nil, diff, true, nil, nil, nil
		l.stats.health = 90
	end

	print("1. the grade")
	local G = h.require(h.sharedRoot.Hunter.ClearGrade)
	local function g(seconds, taken, falls)
		return (G.of({ rooms = 3, seconds = seconds, taken = taken, health = 500, falls = falls }))
	end
	local par = G.par(3)
	check(g(par * 0.8, 200, 0) == "S", "fast, clean and standing: S")
	check(g(par * 2.5, 200, 0) == "B" and g(par * 0.8, 200, 1) == "A", "slow and clean is B, a fall costs an S", g(par * 2.5, 200, 0) .. g(par * 0.8, 200, 1))
	check(g(par * 3, 5000, 2) == "D", "slow, battered and fell: D")
	local last = 1
	for _, k in G.LETTERS do
		check(G.BONUS[k] < last, k .. " pays less than the one over it")
		last = G.BONUS[k]
	end
	check(G.streak(1) == 0 and G.streak(3) == 0.1 and G.streak(99) == 0.5, "a streak pays from the second Gate, up to half again")
	print("2. a Gate played to its end")
	fresh("crisis")
	city()
	local D = S.HunterLive.dungeons
	D.forceGoal = "clear"
	local Clears = {}
	local function play(rank: number): any
		local inc = S.HunterLive.spawn({ rank = rank })
		h.wait(0.5)
		me.Character:PivotTo(CF.new(inc.pos + V3.new(6, 3, 6)))
		h.call("hwRespond", { id = inc.id })
		h.wait(0.6)
		h.call("raidChoice", { mode = "solo" })
		h.wait(1.5)
		local inst = D.of(me)
		if not inst then
			return nil
		end
		for _ = 1, 600 do
			if inst.done then
				break
			end
			local room = inst.rooms[inst.at]
			if room then
				me.Character:PivotTo(CF.new(room.layout.center + V3.new(0, 3, 0)))
				for _, mm in room.monsters or {} do
					if D.hpOf(mm) > 0 then
						mm.hum.Health = 0
					end
				end
			end
			h.wait(0.5)
		end
		return inst
	end
	local function plate(): any
		for _, d in (h.gui.Parent):GetDescendants() do
			if d.Name == "Haul" then
				return d
			end
		end
		return nil
	end
	local Forge = h.require(h.sharedRoot.Hunter.Forge)
	local l = lifeNow()
	local c0, m0 = Forge.mats(l).crystals or 0, l.money
	local inst = play(1)
	check(inst and inst.done and inst.state == "won", "the Gate is cleared", inst and inst.state)
	h.wait(1)
	local clear = inst and inst.clears and inst.clears[me]
	check(clear and clear.haul, "the server graded it and wrote down the haul")
	if clear and clear.haul then
		check(clear.haul.crystals == (Forge.mats(l).crystals or 0) - c0 and clear.haul.crystals > 0, "the crystals it says are the crystals you got", clear.haul.crystals)
		check(clear.haul.money == l.money - m0, "and the money too", clear.haul.money .. " / " .. (l.money - m0))
		check(clear.haul.xpTo > clear.haul.xpFrom, "and it's worth XP")
		check(clear.first and clear.bonus.first and clear.streak == 1, "the first E-rank Gate of a life pays extra")
		local p = plate()
		check(p ~= nil, "the plate shows it")
		h.wait(6)
		p = plate()
		local pay = p and p:FindFirstChild("Pay")
		local n = pay and pay:FindFirstChild("CRYSTALS")
		check(n and n.Value.Text == "+" .. clear.haul.crystals, "counted up to the true number", n and n.Value.Text)
		check(p and p.Grade.Letter.Text == clear.grade and p.Grade.Letter.TextTransparency == 0, "with its grade stamped")
		check(p and p:FindFirstChild("Level") ~= nil, "and the level bar")
	end
	h.call("hwGuildHome", { op = "return" })
	D.leave(me)
	h.wait(2)
	inst = play(1)
	clear = inst and inst.clears and inst.clears[me]
	check(clear and clear.streak == 2 and not clear.first, "a second one is two in a row, and no first-time pay twice", clear and clear.streak)
	D.leave(me)
	h.wait(2)
	l.clears.streak = 4
	S.HunterLive.spawn({ rank = 1 })
	local ok, H = pcall(h.require, h.serverRoot.HunterLive.ClearHaul)
	check(ok, "server/HunterLive/ClearHaul loads")
	if ok then
		H({ S = S, lifeOf = lifeNow, Forge = Forge, xpOf = function() return 0 end }).lost(l)
		check(l.clears.streak == 0, "a fall ends the streak")
	end
	finished = true
end, nil, 1500)

if not finished then
	check(false, "the check ran to the end")
end
if fails > 0 then
	print(string.format("\nhaul_check: %d FAILED", fails))
	process.exit(1)
end
print("\nhaul_check: every check passed")
