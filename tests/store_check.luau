--[[
	THE STORE, on the real server and client: every shelf is there, what it says is what you get, and it
	never takes a Crystal for something this life can't use.
		lune run tests/store_check [phone]
]]
local process = require("@lune/process")
local Rig = require("../tools/ui/rig")
local States = require("../tools/ui/states")
States.pack = "BitLeveling"
local DEVICE = if process.args[1] == "phone" then "phone" else "pc"
local h = Rig.boot(DEVICE, { pack = "BitLeveling" })
local fails, finished = 0, false
local function check(ok: any, what: string, detail: any?)
	if not ok then
		fails += 1
	end
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if ok or detail == nil then "" else "  (" .. tostring(detail) .. ")"))
end

local function run()
	for _, s in States.list do
		if not States.forPack(s, "BitLeveling") then
			continue
		end
		pcall(h.dismissDaily)
		pcall(s.run, h)
		h.wait(s.settle or 0.6)
		pcall(s.after, h)
		if s.name == "hud" then
			break
		end
	end
	h.waitFor(function()
		return h.state.life ~= nil and h.state.life.alive
	end, 30, "no life after the birth")
	local S = h.S
	local me, session = nil, nil
	for p, s in S.sessions do
		me, session = p, s
	end
	local data = session.profile.Data
	local life = data.life
	local pack = S.sim.pack
	local function ask()
		local res = S.handlers.store(me, session, {})
		local by = {}
		for _, item in res.store do
			by[item.key] = item
		end
		return by, res
	end
	local function buy(key: string)
		local before = data.lunacy
		local res = S.handlers.storeSpend(me, session, { key = key })
		return res, before - data.lunacy
	end

	-- a child: nothing of a Hunter's is for sale to them
	data.lunacy = 1000
	life.form = "human"
	life.party = nil
	life.age = math.min(life.age, 9)
	for form, def in pack.forms do
		if type(def) == "table" and (def.hunterRank or 0) == 0 and form == "human" then
			life.form = form
		end
	end
	local by = ask()
	-- (codes) the ones in the game's description, each typed for real
	do
		local function code(c: string)
			return S.handlers.redeemCode(me, session, { code = c })
		end
		local r0, p0, c0 = data.rolls or 0, data.premiumRolls or 0, data.lunacy
		local r = code("gatecore")
		check(not r.ok and not (data.codes or {}).GATECORE, "GATECORE waits until you're a Hunter, and isn't used up", r.error)
		check(code(" newlife ").ok and data.rolls == r0 + 5, "NEWLIFE gives 5 name spins", data.rolls)
		check(not code("NEWLIFE").ok and data.rolls == r0 + 5, "once only")
		check(code("DIEAGAIN").ok and data.rolls == r0 + 8 and data.lunacy == c0 + 90, "DIEAGAIN gives 3 name spins and 3 talent spins' Crystals")
		check(code("OLDBLOOD").ok and data.premiumRolls == p0 + 1, "OLDBLOOD gives a Rare-or-better spin")
		local most = 0
		for _, k in { "strength", "agility", "intelligence" } do
			most = math.max(most, life.stats[k] or 0)
		end
		local b = code("BORNSTRONG")
		local now = 0
		for _, k in { "strength", "agility", "intelligence" } do
			now = math.max(now, life.stats[k] or 0)
		end
		check(b.ok and now == most + 3, "BORNSTRONG: +3 to the best stat", tostring(most) .. " to " .. tostring(now))
		local form = life.form
		for f, def in pack.forms do
			if type(def) == "table" and def.hunterRank == 1 then
				life.form = f
			end
		end
		local had = life.mats and life.mats.crystals
		local g = code("GATECORE")
		check(g.ok and data.codes.GATECORE, "GATECORE works for a Hunter", g.error)
		print("        crystals for the Forge: " .. tostring(had) .. " to " .. tostring(life.mats and life.mats.crystals))
		life.form = form
		data.lunacy = 1000
	end
	local shelves = {}
	for _, item in by do
		shelves[item.tier] = true
	end
	local n = 0
	for _ in shelves do
		n += 1
	end
	check(n >= 4, "four shelves or more", n)
	check(by.gift_crate.reason == "For when you're a Hunter." and by.gift_crate.buyable == false, "the Forge's goods are closed for a child, and say why", by.gift_crate.reason)
	local res, paid = buy("gift_crate")
	check(res.ok == false and paid == 0, "and take no Crystals from them", paid)
	check(by.gift_team.reason ~= nil, "a dinner for the team needs a team", by.gift_team.reason)

	-- the people at home
	local kin = {}
	for _, rel in life.relations do
		if rel.alive and table.find({ "mother", "father", "parent", "guardian", "grandparent", "sibling", "partner", "child" }, rel.kind) then
			rel.bond = 50
			table.insert(kin, rel)
		end
	end
	res, paid = buy("gift_home")
	local all = #kin > 0
	for _, rel in kin do
		all = all and rel.bond == 58
	end
	check(res.ok and paid == 25 and all, string.format("Dinner at Home: %d of them, +8 each, 25 Crystals", #kin), paid)

	-- a Hunter
	life.age = 24
	life.form = "hunter_c"
	by = ask()
	check(by.gift_crate.reason == nil and by.gift_core.reason == nil, "a Hunter can buy for the Forge")
	local Forge = pack.estate and pack.estate.Crafting and h.require(h.sharedRoot.Hunter.Forge) or h.require(h.sharedRoot.Hunter.Forge)
	local mats = Forge.mats(life)
	local c0, k0 = mats.crystals, mats.cores[3]
	res = buy("gift_crate")
	check(res.ok and Forge.mats(life).crystals == c0 + 40, "Smith's Crate: 40 crystals for the Forge", Forge.mats(life).crystals - c0)
	res = buy("gift_core")
	check(res.ok and Forge.mats(life).cores[3] == k0 + 1, "Gate Core: one of a C-rank's own rank", Forge.mats(life).cores[3] - k0)
	life.stats.strength, life.stats.agility, life.stats.intelligence = 40, 61, 30
	res = buy("gift_lesson")
	check(res.ok and life.stats.agility == 64 and life.stats.strength == 40, "A Master's Lesson: +3 to the stat you're best at", life.stats.agility)
	local most = S.sim:maxHealthOf(life)
	res = buy("gift_camp")
	check(res.ok and S.sim:maxHealthOf(life) >= most + 12, "Mountain Camp: +12 to your full Health, or more", S.sim:maxHealthOf(life) - most)

	-- not enough
	data.lunacy = 5
	res, paid = buy("gift_home")
	check(res.ok == false and paid == 0 and data.lunacy == 5, "too few Crystals: nothing is taken", res.error)

	-- what the window shows
	data.lunacy = 120
	h.closeSheets()
	h.actions.openStore()
	h.wait(1.5)
	local shown, buttons = {}, 0
	for _, d in h.gui:GetDescendants() do
		if d.Name == "StoreItem" then
			buttons += if d:FindFirstChild("Buy", true) then 1 else 0
			for _, t in d:GetDescendants() do
				if t.ClassName == "TextLabel" then
					shown[t.Text] = true
				end
			end
		end
	end
	local missing = {}
	for _, item in pack.store.items do
		if not shown[item.name] then
			table.insert(missing, item.name)
		end
	end
	check(#missing == 0, string.format("the window shows all %d of them", #pack.store.items), table.concat(missing, ", "))
	check(buttons >= 5, "with a button on each that this life can use", buttons)
	finished = true
end

Rig.run(h, function()
	local ok, err = pcall(run)
	if not ok then
		check(false, "the test ran to its end", err)
	end
end)
if not finished then
	fails += 1
	print("  FAIL  it didn't get to the end")
end
print(if fails == 0 then "\nstore: all good" else "\n" .. fails .. " FAILED")
process.exit(if fails == 0 then 0 else 1)
