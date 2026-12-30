--[[
	THE GATE ARMS AND THE GATE CLOTHES (Hunter/WeaponsGate, Hunter/WearablesGate; server/HunterLive/GateGear):
	  1. the lists: each has a drawing of its own, a line of its own, and what it does in plain words; whatever
	     only one kind of place has comes out of that kind of place and nowhere else
	  2. each weapon does what its card says, on the live server, and nothing else sets it off
	  3. each set does it with all five on and not with four, each companion by itself
	  4. what any of it adds to a second of fighting stays a small share of a Hunter's own blows
		lune run tests/gate_gear_check
	Exit code 1 on any failure. (How it looks: tests/gate_gear_fx_check; on the body: tests/gear_on_body_check.)
]]
local process = require("@lune/process")
local Rig = require("./scaling_rig")
local rig = Rig.new({ players = 2 })
local env = rig.env
local check, L, shared, S = env.check, env.Loader, env.shared, env.S
local Weapons, Traits, Wear = rig.Weapons, L.require(shared.Hunter.WeaponTraits), rig.Wear
local Arms, Clothes = L.require(shared.Hunter.WeaponsGate), L.require(shared.Hunter.WearablesGate)
local Forge = L.require(shared.Hunter.Forge)
local Garb = L.require(shared.Hunter.Garb)
local Accessories = L.require(shared.Hunter.Accessories)
local PW = S.HunterLive.power
local X, H, G = PW.traits, PW.playHelpers, PW.gear
local player = rig.player
local V3, CF = env.roblox.Vector3, env.roblox.CFrame

print("1. the lists")
do
	local bad, seen, lines = {}, {}, {}
	local kinds: any = {}
	for _, w in Weapons.list do
		if not w.gate then
			lines[w.desc or ""] = w.id
		end
	end
	for _, w in Arms.LIST do
		if seen[w.id] or lines[w.desc] or #w.desc > 120 or #w.desc < 12 then
			table.insert(bad, w.id .. " (its name or its line)")
		end
		seen[w.id], lines[w.desc] = true, w.id
		if not Weapons.FAMILIES[w.family] then
			table.insert(bad, w.id .. " (no such family)")
		end
		local class = Weapons.byId[w.id].class
		kinds[class] = (kinds[class] or 0) + 1
	end
	check(#bad == 0, #Arms.LIST .. " arms: a name and a line of their own", table.concat(bad, ", "))
	local n, less = {}, 99
	for _, c in Weapons.CLASSES do
		table.insert(n, c .. " " .. (kinds[c] or 0))
		less = math.min(less, kinds[c] or 0)
	end
	check(less >= 3, "every class has some: " .. table.concat(n, ", "))
	-- what they do, in words
	bad = {}
	local had: { [string]: string } = {}
	for id, trait in Arms.TRAIT_OF do
		local t = Traits.of(id)
		if not t or not seen[id] then
			table.insert(bad, id .. " has no passive " .. trait)
			continue
		end
		-- (the two banks of the bridge are one weapon in two hands: they share it)
		if had[trait] and trait ~= "span" then
			table.insert(bad, trait .. " twice")
		end
		had[trait] = id
		for r = 1, 3 do
			local s = Traits.words(t, r)
			if string.find(s, "%%s") or string.find(s, "nan") or #s > 200 then
				table.insert(bad, trait .. ": " .. s)
			end
		end
		-- (what a creature of the Night Carnival carries has a small one of its own at any grade: Hunter/CarnivalItems)
		if Weapons.byId[id].foe and Weapons.byId[id].grade < 3 then
			if not t.pct or t.v[1] > 0.4 then
				table.insert(bad, id .. " is under C-grade and does more than a little")
			end
		elseif Weapons.byId[id].grade < 3 then
			table.insert(bad, id .. " is under C-grade")
		end
	end
	local high, with = 0, 0
	for _, w in Arms.LIST do
		if w.grade >= 3 then
			high += 1
			with += if Arms.TRAIT_OF[w.id] then 1 else 0
		end
		if w.grade >= 5 and not Traits.of(w.id) then
			table.insert(bad, w.id .. " is A or S and has no passive")
		end
	end
	check(#bad == 0 and with >= high * 0.6, string.format("%d of the %d from C-grade up do something of their own", with, high), table.concat(bad, ", "))
end
do
	-- where they come from
	local rand = L.globals.Random.new(11)
	local function roll(rank: number, theme: string?): string
		return (Weapons.roll(rank, function(k)
			return rand:NextInteger(1, k)
		end, function()
			return rand:NextNumber()
		end, { theme = theme }))
	end
	local out, none = {}, 0
	for i = 1, 6000 do
		local w = Weapons.byId[roll(i % 6 + 1)]
		if w.place then
			table.insert(out, w.id)
		end
	end
	for theme in { mine = 1, cavern = 1 } do
		for i = 1, 400 do
			none += if Weapons.byId[roll(i % 6 + 1, theme)].place then 1 else 0
		end
	end
	check(#out == 0 and none == 0, "a Gate of another kind never has them", table.concat(out, ", ", 1, math.min(4, #out)))
	local places, lost, odd = 0, {}, {}
	for theme, list in Weapons.PLACE do
		places += 1
		local rank = list[1].grade
		local got, others = 0, 0
		for _ = 1, 500 do
			local w = Weapons.byId[roll(rank, theme)]
			if w.place then
				got += 1
				if not table.find(w.place, theme) then
					table.insert(odd, w.id .. " in " .. theme)
				end
			else
				others += 1
			end
		end
		if got < 100 or others < 200 then
			table.insert(lost, theme .. " " .. got)
		end
	end
	check(#lost == 0 and #odd == 0, places .. " kinds of place have some of their own, one weapon in three there", table.concat(lost, ", ") .. table.concat(odd, ", "))
	-- a place that is really in the game
	local themes = {}
	for _, m in env.server.HunterLive.Themes:GetChildren() do
		themes[m.Name] = true
		themes[string.lower(m.Name)] = true
	end
	for _, id in { "mine", "cavern", "crypt", "ruin", "forge", "hive", "nest", "ice", "snowfield", "ridge", "throne", "lair", "grove", "street", "fort" } do
		themes[id] = true
	end
	local wrong = {}
	for theme in Weapons.PLACE do
		if not themes[theme] then
			table.insert(wrong, theme)
		end
	end
	for _, s in Clothes.SETS do
		for _, t in s.themes or {} do
			if not themes[t] then
				table.insert(wrong, s.id .. ":" .. t)
			end
		end
	end
	for _, p in Clothes.PIECES do
		for _, t in p[11] or {} do
			if not themes[t] then
				table.insert(wrong, p[1] .. ":" .. t)
			end
		end
	end
	check(#wrong == 0, "each of those places can open", table.concat(wrong, ", "))
	-- not on a shelf
	local shelf = {}
	for _, list in Forge.shelfPools() do
		for _, id in list do
			if Weapons.byId[id].place then
				table.insert(shelf, id)
			end
		end
	end
	check(#shelf == 0, "no shop sells what only a place has", table.concat(shelf, ", "))
	local sold = 0
	for _, list in Forge.shelfPools() do
		for _, id in list do
			sold += if Weapons.byId[id].gate then 1 else 0
		end
	end
	check(sold > 0, "the others come round on the shelf")
end
do
	-- the clothes
	local bad, looks, drawn = {}, {}, 0
	for name, look in Clothes.LOOKS do
		local a = Accessories.find("acc_" .. name)
		if not a or not a.pieces or #a.pieces == 0 then
			table.insert(bad, name .. " isn't drawn")
			continue
		end
		for _, piece in a.pieces do
			drawn += 1
			if not Garb.info(piece) then
				table.insert(bad, piece .. " isn't in the pack")
			end
		end
		looks[name] = 0
	end
	local n = 0
	for _, w in Wear.all and Wear.all() or Wear.list or {} do
		local name = type(w.look) == "string" and string.sub(w.look, 5) or ""
		if looks[name] then
			looks[name] += 1
			n += 1
		end
	end
	for name, k in looks do
		if k ~= 1 then
			table.insert(bad, name .. " is worn by " .. k)
		end
	end
	check(#bad == 0, n .. " things to wear, a look each and no two alike", table.concat(bad, ", ", 1, math.min(8, #bad)))
	local acts = {}
	for _, s in Clothes.SETS do
		local act = s.tiers[5] and s.tiers[5].act
		if not act or not Clothes.ACTS[act] or #s.pieces ~= 5 then
			table.insert(acts, s.id)
		end
	end
	check(#acts == 0, #Clothes.SETS .. " sets of five, each with something to see at the fifth", table.concat(acts, ", "))
end

-- ── the fight ──
local function clock(n: number)
	for _ = 1, math.floor(n / 0.1 + 0.5) do
		env.tick(0.1)
		G.step(env.now())
	end
end
local function home()
	player.Character:PivotTo(CF.new(3000, 4, 3000))
end
local function foe(d: number?, more: boolean?, x: number?): any
	local m = if more then rig.Npcs.spawnMonster(rig.o.rank, V3.new(3000 + (x or 5), 1, 3000 - (d or 6)), 1, "orc", true) else rig.dummy(rig.o.rank, d or 6)
	m.rank = rig.o.rank
	m.hum.MaxHealth, m.hum.Health = 1e9, 1e9
	m.def = table.clone(m.def)
	m.def.dmg = 0
	return m
end
-- (what these alone took from it: a class's own way may join in, and the first blow on a whole foe is worth more)
local took: any = setmetatable({}, { __mode = "k" })
do
	local hurt = H.hurt
	H.hurt = function(m: any, amount: number, ...: any): any
		if debug.info(2, "s"):find("GateGear", 1, true) then
			took[m] = (took[m] or 0) + amount
		end
		return hurt(m, amount, ...)
	end
end
local function lost(m: any): number
	return took[m] or 0
end
local function unit(): number
	return PW.unit(rig.life, "attack")
end
local function blow(m: any, o: any?)
	local q = { first = true, last = false, amount = 1000, light = true, fresh = 1, heavy = false }
	for k, v in o or {} do
		q[k] = v
	end
	X.landed(player, rig.life, m, q)
end
local function near(a: number, b: number, by: number?): boolean
	return math.abs(a - b) <= (by or b * 0.04)
end
local function has(name: string): any
	return player.Character:GetAttribute(name)
end
local drawn: { [string]: boolean } = {}
local function heal(share: number?)
	local list = H.playersIn(player.Character.HumanoidRootPart.Position, 8)
	H.as(player, function()
		H.healPlayer(list[1], share or 0.05)
	end)
end
local function saw(from: number, how: string): any
	for i = from, #env.serverLog.all do
		local e = env.serverLog.all[i]
		if e.fx == "gear" and e.how == how then
			return e
		end
	end
	return nil
end
local LETTERS: any = { fighter = 1, mage = 1, assassin = 1, tanker = 1, ranger = 1, healer = 1 }
local tried = {}
local function arm(id: string, fn: (v: number, from: number) -> (any, string?))
	local w = Weapons.byId[id]
	rig.dress({ class = w.class, rank = math.max(4, w.grade), kind = "typical", stats = 0.75, weapon = Weapons.gearId(id, 2, false, nil) })
	home()
	for _ = 1, 3 do
		env.tick(0.5)
	end
	X.clear(player)
	local t, v = X.of(player, rig.life)
	if not t or t.id ~= Arms.TRAIT_OF[id] then
		check(false, id .. ": its passive is awake", t and t.id or "none")
		return
	end
	tried[id] = true
	clock(0.3)
	local from = #env.serverLog.all + 1
	local ok, good, what = pcall(fn, v, from)
	check(ok and good, w.name .. ", " .. t.name .. ": " .. Traits.words(t, 1), if ok then what else good)
	for i = from, #env.serverLog.all do
		local e = env.serverLog.all[i]
		if e.fx == "gear" then
			drawn[tostring(e.how)] = true
		end
	end
	X.clear(player)
end
local _ = LETTERS

print("2. each weapon")
arm("antler_axe", function(v, from)
	local m, b = foe(5), foe(9, true, 0.5)
	X.swing(player, rig.life, { heavy = false, wind = 0.2 })
	blow(m)
	local none = lost(m)
	X.dashed(player, rig.life)
	X.swing(player, rig.life, { heavy = false, wind = 0.2 })
	blow(m)
	local one = lost(m)
	X.swing(player, rig.life, { heavy = false, wind = 0.2 })
	blow(m)
	return none == 0 and near(one, unit() * v) and lost(m) == one and lost(b) > unit() * v * 0.5 and saw(from, "rush") ~= nil, string.format("%.0f then %.0f of %.0f, behind it %.0f", none, one, unit() * v, lost(b))
end)
arm("skiff_anchor", function(v, from)
	local m = foe(6)
	m.hum.WalkSpeed = m.def.speed
	blow(m, { last = true })
	local free = m.hum.WalkSpeed
	blow(m, { last = true, heavy = true })
	local held = m.hum.WalkSpeed
	clock(v - 0.4)
	local still = m.hum.WalkSpeed
	clock(1)
	return free > 1 and held < free * 0.1 and still < free * 0.1 and m.hum.WalkSpeed > held * 5 and saw(from, "anchor") ~= nil, string.format("%.1f, %.2f, %.2f, %.1f", free, held, still, m.hum.WalkSpeed)
end)
arm("nave_candlestick", function(v, from)
	local m = foe(8)
	local hum = player.Character:FindFirstChildOfClass("Humanoid")
	hum.Health = hum.MaxHealth * 0.3
	heal()
	clock(0.5)
	heal()
	clock(0.5)
	local two, none = has("GearFlames"), lost(m)
	heal()
	clock(2.4)
	return two == 2 and none == 0 and near(lost(m), unit() * v * 3) and has("GearFlames") == 0 and saw(from, "flame") ~= nil and saw(from, "warm") ~= nil, string.format("%s flames, %.0f of %.0f", tostring(two), lost(m), unit() * v * 3)
end)
arm("wardrobe_shears", function(v, from)
	local m = foe(5)
	blow(m, { last = true })
	local none = lost(m)
	blow(m, { last = true, heavy = true })
	clock(0.3)
	local open = has("GearOpen")
	blow(m, { last = true })
	local one = lost(m)
	clock(0.3)
	blow(m, { last = true })
	local again = lost(m)
	m.hum.Health = m.hum.MaxHealth * 0.2
	local at = m.hum.Health
	blow(m, { last = true, heavy = true })
	blow(m, { last = true })
	return none == 0 and open == 1 and near(one, unit() * v) and again == one and at > m.hum.Health and near(lost(m) - one, one * 1.5) and has("GearOpen") == 0 and saw(from, "snip") ~= nil, string.format("%.0f of %.0f, low %.0f", one, unit() * v, lost(m) - one)
end)
arm("field_guide", function(v, from)
	local was = X.moment(player, rig.life)
	local m = foe(5)
	for i = 1, 9 do
		m.kind = "kind" .. (i % 8)
		X.killed(player, rig.life, m)
		X.killed(player, rig.life, m)
	end
	clock(0.4)
	local full, pages = X.moment(player, rig.life) - was, has("GearGrow")
	H.walking[player].dungeon = "another"
	clock(0.4)
	local after = X.moment(player, rig.life) - was
	H.walking[player].dungeon = nil
	return near(full, v * 6, 0.001) and pages == 6 and near(after, 0, 0.001) and saw(from, "page") ~= nil, string.format("%.3f with %s pages, %.3f in the next Gate", full, tostring(pages), after)
end)
arm("toadstool_parasol", function(v, from)
	local m, far = foe(5), foe(30, true, 0)
	heal()
	clock(6.6)
	local all = lost(m)
	clock(1)
	return near(all, unit() * v * 6, unit() * v * 1.1) and lost(far) == 0 and lost(m) == all and saw(from, "ring") ~= nil, string.format("%.0f of %.0f", all, unit() * v * 6)
end)
arm("mainspring_bow", function(v, from)
	local m = foe(18)
	clock(3)
	local turns = has("GearWind")
	X.swing(player, rig.life, { heavy = false, wind = 0.2 })
	clock(2.4)
	local one = lost(m)
	X.swing(player, rig.life, { heavy = false, wind = 0.2 })
	clock(0.4)
	return turns == 3 and near(one, unit() * v * 3) and lost(m) == one and saw(from, "bolts") ~= nil and saw(from, "wind") ~= nil, string.format("%s turns, %.0f of %.0f", tostring(turns), one, unit() * v * 3)
end)
arm("lantern_on_a_chain", function(v, from)
	local m = foe(9)
	local s0 = X.swing(player, rig.life, {})
	X.killed(player, rig.life, m)
	clock(0.4)
	local s1 = X.swing(player, rig.life, {})
	X.dashed(player, rig.life)
	player.Character:PivotTo(CF.new(3000, 4, 2992))
	clock(0.4)
	local s2 = X.swing(player, rig.life, {})
	local s3 = X.swing(player, rig.life, {})
	return not (s0 and s0.behind) and not (s1 and s1.behind) and s2 and s2.behind and near(s2.edge, v, 0.001) and not (s3 and s3.behind) and saw(from, "light") ~= nil and saw(from, "lightTaken") ~= nil, tostring(s2 and s2.edge)
end)
arm("bell_jelly_lamp", function(v, from)
	local m = foe(5)
	X.struck(player, rig.life, m, 10)
	local none = lost(m)
	heal()
	X.struck(player, rig.life, m, 10)
	local one = lost(m)
	clock(9)
	X.struck(player, rig.life, m, 10)
	return none == 0 and near(one, unit() * v) and lost(m) == one and saw(from, "jelly") ~= nil and saw(from, "sting") ~= nil, string.format("%.0f of %.0f", one, unit() * v)
end)
arm("first_key", function(v, from)
	local m = foe(9)
	local n = 0
	for i = 1, 8 do
		local s = X.swing(player, rig.life, { heavy = false, wind = 0.2 })
		blow(m)
		n += if s and s.behind then 1 else 0
		if i == 3 and (n > 0 or lost(m) > 0) then
			return false, "before the fourth"
		end
	end
	return n == 2 and near(lost(m), unit() * v * 2) and saw(from, "door") ~= nil, string.format("%d of eight, %.0f of %.0f", n, lost(m), unit() * v * 2)
end)
-- (the second lot: server/HunterLive/GateGearMore. An ender of a string, light and heavy, is what most of them wait for)
local END, HEAVY = { last = true }, { last = true, heavy = true }
local function of(x: number, want: number): string
	return string.format("%.0f of %.0f", x, want)
end
-- (they shuffle about: put back in line before the blow that counts)
local function put(m: any, x: number, d: number)
	m.model:PivotTo(CF.new(3000 + x, m.model:GetPivot().Position.Y, 3000 - d))
end
local function pace(m: any): number
	m.hum.WalkSpeed = m.def.speed
	return m.hum.WalkSpeed
end
arm("rainline", function(v, from)
	local m = foe(6)
	blow(m, END)
	clock(1.2)
	local none = lost(m)
	blow(m, HEAVY)
	clock(1.2)
	-- (it stands at the first line of rain; the last one is nine studs on)
	return none == 0 and lost(m) >= unit() * v * 0.96 and lost(m) <= unit() * v * 3.1 and saw(from, "rain") ~= nil, of(lost(m), unit() * v)
end)
arm("school_slate", function(v, from)
	local m = foe(6)
	for _ = 1, 4 do
		blow(m)
	end
	clock(0.4)
	local none, four = lost(m), has("GearGrow")
	blow(m)
	clock(0.4)
	local five = lost(m)
	clock(0.6)
	return none == 0 and four == 4 and near(five, unit() * v) and has("GearGrow") == 0 and saw(from, "tally").n == 1, of(five, unit() * v)
end)
arm("fishbone_longbow", function(v, from)
	local m, b, side = foe(14), foe(20, true, 0), foe(14, true, 14)
	blow(m)
	blow(m)
	clock(0.5)
	local none = lost(m)
	put(m, 0, 14)
	put(b, 0, 20)
	blow(m)
	clock(0.5)
	return none == 0 and near(lost(m), unit() * v) and near(lost(b), unit() * v) and lost(side) == 0 and saw(from, "shoal") ~= nil, of(lost(b), unit() * v)
end)
arm("anvil_maul", function(v, from)
	local m, b = foe(6), foe(9, true, 4)
	blow(m, END)
	local none = lost(m)
	for _ = 1, 4 do
		X.struck(player, rig.life, m, 10)
		clock(0.7)
	end
	blow(m, END)
	local one = lost(b)
	blow(m, END)
	return none == 0 and near(one, unit() * v * 3) and lost(b) == one and saw(from, "heat").n == 1 and saw(from, "ringout").n == 3, of(one, unit() * v * 3)
end)
arm("moth_daggers", function(v, from)
	local m = foe(5)
	blow(m)
	clock(0.5)
	local none = lost(m)
	X.dashed(player, rig.life)
	clock(0.2)
	local open = has("GearOpen")
	blow(m)
	clock(0.5)
	local one = lost(m)
	clock(4)
	blow(m)
	clock(0.5)
	return none == 0 and open == 1 and near(one, unit() * v) and lost(m) == one and has("GearOpen") == 0 and saw(from, "moth") ~= nil, of(one, unit() * v)
end)
arm("stag_katars", function(v, from)
	local m = foe(5)
	local free, open = pace(m), has("GearOpen")
	blow(m, END)
	local held, shut, one = m.hum.WalkSpeed, has("GearOpen"), lost(m)
	blow(m, END)
	local again = lost(m)
	clock(4.2)
	return open == 1 and shut == 0 and held < free * 0.1 and near(one, unit() * v) and again == one and has("GearOpen") == 1 and m.hum.WalkSpeed > free * 0.5 and saw(from, "pinch") ~= nil, of(one, unit() * v)
end)
arm("kaleidoscope", function(v, from)
	local m, far = foe(8), foe(60, true, 0)
	local list = {}
	for i = 1, 6 do
		list[i] = foe(10 + i, true, -6 + i * 2)
	end
	blow(m, END)
	clock(0.5)
	local none = lost(list[1])
	blow(m, HEAVY)
	clock(0.5)
	local n = 0
	for _, x in list do
		n += if near(lost(x), unit() * v) then 1 else 0
	end
	return none == 0 and n == 5 and lost(far) == 0 and #saw(from, "facets").ends == 5, n .. " foes"
end)
arm("paperknife", function(v, from)
	local a, b = foe(5), foe(9, true, 6)
	blow(a, END)
	blow(b, END)
	clock(0.5)
	local none = lost(a) + lost(b)
	blow(a, END)
	clock(0.5)
	return none == 0 and near(lost(a), unit() * v * 2) and near(lost(b), unit() * v) and saw(from, "ink").n == 1 and saw(from, "fullstop") ~= nil, of(lost(b), unit() * v)
end)
arm("portcullis", function(v, from)
	local m = foe(5)
	local free = pace(m)
	local half = X.struck(player, rig.life, m, 100)
	local held, one = m.hum.WalkSpeed, lost(m)
	local all = X.struck(player, rig.life, m, 100)
	clock(7.2)
	local later_ = X.struck(player, rig.life, m, 100)
	return half == 50 and all == 100 and later_ == 50 and held < free * 0.1 and near(one, unit() * v) and saw(from, "gatefall") ~= nil, string.format("%s, %s, %s", tostring(half), tostring(all), tostring(later_))
end)
arm("boiler_fists", function(v, from)
	local m = foe(6)
	blow(m, HEAVY)
	local none = lost(m)
	for _ = 1, 7 do
		blow(m)
	end
	clock(0.2)
	local full = has("GearGrow")
	blow(m, HEAVY)
	clock(0.2)
	local one = lost(m)
	blow(m)
	blow(m, HEAVY)
	return none == 0 and full == 5 and near(one, unit() * v) and near(lost(m) - one, unit() * v / 5) and saw(from, "steam").n == 5, of(one, unit() * v)
end)
arm("late_bloomer", function(v, from)
	local m = foe(6)
	for _ = 1, 5 do
		heal(0.01)
		clock(0.6)
	end
	local five, none = has("GearGrow"), lost(m)
	heal(0.01)
	clock(0.2)
	return five == 5 and none == 0 and near(lost(m), unit() * v) and has("GearGrow") == 0 and saw(from, "bloom") ~= nil, of(lost(m), unit() * v)
end)
arm("leaf_axes", function(v, from)
	local m, b = foe(14), foe(7, true, 0)
	for _ = 1, 3 do
		blow(m)
	end
	clock(0.6)
	local none = lost(b)
	blow(m)
	clock(0.6)
	return none == 0 and near(lost(b), unit() * v) and saw(from, "fall") ~= nil, of(lost(b), unit() * v)
end)
arm("night_shutters", function(v, from)
	local m = foe(5)
	local free = pace(m)
	X.dashed(player, rig.life)
	player.Character:PivotTo(CF.new(3000, 4, 3020))
	clock(0.5)
	local none = lost(m)
	clock(0.5)
	return none == 0 and near(lost(m), unit() * v) and m.hum.WalkSpeed < free * 0.8 and saw(from, "shutter") ~= nil and #saw(from, "hands").ends == 1, of(lost(m), unit() * v)
end)
arm("thin_moon", function(v, from)
	local m, b = foe(6), foe(10, true, 4)
	for _ = 1, 4 do
		blow(m)
	end
	blow(m, END)
	clock(0.6)
	local none, part = lost(m), has("GearMoon")
	for _ = 1, 3 do
		blow(m)
	end
	clock(0.2)
	local full = has("GearMoon")
	blow(m, END)
	clock(0.6)
	return none == 0 and part == 5 and full == 8 and near(lost(b), unit() * v) and has("GearMoon") == 0 and saw(from, "moonfall") ~= nil, of(lost(b), unit() * v)
end)
do
	-- (nobody else is in this place: a friend is stood on the other bank, first without the other half, then with it)
	local npcs, players = H.npcAlliesIn, H.playersIn
	local there = CF.new(3000, 4, 2982)
	arm("near_bank", function(v, from)
		local m, side = foe(9, true, 0), foe(9, true, 12)
		blow(m)
		clock(1.1)
		local alone = lost(m)
		H.npcAlliesIn = function()
			return { { root = { CFrame = there, Position = there.Position } } }
		end
		clock(2)
		H.npcAlliesIn = npcs
		-- (half of it twice a second, as nobody holds the far bank)
		return alone == 0 and near(lost(m), unit() * v * 0.5 * 4, unit() * v * 0.6) and lost(side) == 0 and saw(from, "span") ~= nil, of(lost(m), unit() * v * 2)
	end)
	arm("far_bank", function(v, from)
		local m = foe(9, true, 0)
		blow(m)
		clock(1.1)
		H.npcAlliesIn = function()
			return { { root = { CFrame = there, Position = there.Position } } }
		end
		clock(2)
		H.npcAlliesIn = npcs
		return near(lost(m), unit() * v * 0.5 * 4, unit() * v * 0.6) and saw(from, "span") ~= nil, of(lost(m), unit() * v * 2)
	end)
	H.npcAlliesIn, H.playersIn = npcs, players
end
arm("organ_harp", function(v, from)
	local m = foe(6)
	blow(m)
	local none = lost(m)
	heal(0.01)
	for _ = 1, 5 do
		blow(m)
		clock(0.3)
	end
	return none == 0 and near(lost(m), unit() * v * 3) and saw(from, "hymn") ~= nil and saw(from, "chord").n == 1, of(lost(m), unit() * v * 3)
end)
arm("waiting_noon", function(v, from)
	local m, far = foe(6), foe(30, true, 0)
	clock(1)
	local none = lost(m)
	blow(m)
	clock(4)
	local one = lost(m)
	blow(m)
	clock(4)
	return none == 0 and near(one, unit() * v, unit() * v * 0.2) and lost(m) == one and lost(far) == 0 and saw(from, "noon") ~= nil, of(one, unit() * v)
end)
arm("stopped_hour", function(v, from)
	local m = foe(5)
	local free = pace(m)
	blow(m, HEAVY)
	local held = m.hum.WalkSpeed
	blow(m, { amount = unit() * 2 })
	clock(1)
	local none = lost(m)
	clock(1.4)
	local one = lost(m)
	blow(m, HEAVY)
	blow(m, { amount = unit() * 1000 })
	clock(2.4)
	local soon = lost(m)
	clock(7)
	blow(m, HEAVY)
	blow(m, { amount = unit() * 1000 })
	clock(2.4)
	-- (two blows' worth of it, and never more than three however much was done)
	return none == 0 and held < free * 0.1 and near(one, unit() * math.max(0.4, 2 * v)) and soon == one and near(lost(m) - one, unit() * 3) and saw(from, "stop") ~= nil and saw(from, "ticktock") ~= nil, string.format("%.0f, then %.0f of %.0f", one, lost(m) - one, unit() * 3)
end)
arm("tide_and_moon", function(v, from)
	local m, b = foe(6), foe(12, true, 3)
	blow(m, END)
	clock(0.3)
	local pulled, none = lost(b), lost(m)
	blow(m, HEAVY)
	clock(0.4)
	return none == 0 and near(pulled, unit() * v * 0.4) and near(lost(m), unit() * v) and saw(from, "moonpull") ~= nil and saw(from, "wave") ~= nil, of(lost(m), unit() * v)
end)
do
	local record, bosses = H.record, 0
	H.record = function(p: any, what: string, ...: any): any
		if what == "bosses" then
			return bosses
		end
		return if record then record(p, what, ...) else 0
	end
	arm("tally_cleaver", function(v, from)
		local m = foe(5)
		clock(2.1)
		blow(m, HEAVY)
		clock(1.1)
		local none = lost(m)
		bosses = 40
		clock(2.1)
		local four = has("GearGrow")
		blow(m, HEAVY)
		clock(1)
		return none == 0 and four == 4 and near(lost(m), unit() * v * 4) and saw(from, "notch").n == 4 and saw(from, "notches").n == 4, of(lost(m), unit() * v * 4)
	end)
	H.record = record
end
arm("drawbridge", function(v, from)
	local m, b, side = foe(6), foe(20, true, 0), foe(12, true, 14)
	local free = pace(b)
	put(m, 0, 6)
	put(b, 0, 20)
	blow(m, HEAVY)
	clock(0.4)
	local open, held = has("GearOpen"), b.hum.WalkSpeed
	blow(m, END)
	clock(0.2)
	return open == 1 and has("GearOpen") == 0 and near(lost(b), unit() * v) and held < free * 0.1 and lost(side) == 0 and saw(from, "bridge") ~= nil, of(lost(b), unit() * v)
end)
arm("grafted_branch", function(v, from)
	for _ = 1, 8 do
		heal(0.01)
		clock(0.8)
	end
	local six = has("GearGrow")
	H.walking[player].dungeon = "another"
	clock(0.4)
	local none = has("GearGrow")
	H.walking[player].dungeon = nil
	return six == 6 and none == 0 and saw(from, "leaf") ~= nil, tostring(six) .. " sprays, " .. tostring(none) .. " in the next Gate"
end)
-- (the Night Carnival's six: server/HunterLive/CarnivalGear)
arm("paperfang", function(v, from)
	local m, b, far = foe(6), foe(6, true, 3), foe(20, true, 0)
	put(b, 3, 6)
	blow(m)
	clock(0.6)
	local none = lost(m)
	put(m, 0, 6)
	put(b, 3, 6)
	blow(m, END)
	clock(0.6)
	return none == 0 and near(lost(m), unit() * v) and near(lost(b), unit() * v) and lost(far) == 0 and saw(from, "seam") ~= nil, of(lost(b), unit() * v)
end)
arm("interval", function(v, from)
	local m, b, side = foe(6), foe(12, true, 0), foe(6, true, 9)
	blow(m, END)
	blow(m, END)
	clock(0.4)
	local none = lost(m)
	put(m, 0, 6)
	put(b, 0, 12)
	blow(m, HEAVY)
	clock(0.4)
	local one = lost(m)
	blow(m, HEAVY)
	clock(0.4)
	return none == 0 and near(one, unit() * v) and lost(m) == one and near(lost(b), unit() * v) and lost(side) == 0 and saw(from, "eyeopen") ~= nil, of(one, unit() * v)
end)
arm("downbeat", function(v, from)
	local m, b, far = foe(6), foe(9, true, 3), foe(24, true, 0)
	blow(m, END)
	clock(0.7)
	local none = lost(m)
	blow(m, HEAVY)
	clock(0.3)
	local one = lost(m)
	clock(0.5)
	return none == 0 and near(one, unit() * v) and near(lost(m), unit() * v * 2) and lost(b) > 0 and lost(far) == 0 and saw(from, "twoskins") ~= nil, of(lost(m), unit() * v * 2)
end)
arm("antlerbow", function(v, from)
	local m, a, b, far = foe(14), foe(16, true, 9), foe(16, true, -9), foe(60, true, 0)
	blow(m)
	blow(m)
	clock(0.4)
	local none = lost(a) + lost(b)
	blow(m)
	clock(0.4)
	return none == 0 and lost(m) == 0 and near(lost(a), unit() * v) and near(lost(b), unit() * v) and lost(far) == 0 and #saw(from, "threepaths").ends == 2, of(lost(a), unit() * v)
end)
arm("pipeburst", function(v, from)
	local m = foe(14)
	for _ = 1, 3 do
		blow(m)
	end
	clock(0.6)
	local none = lost(m)
	blow(m)
	clock(0.6)
	return none == 0 and near(lost(m), unit() * v * 3) and saw(from, "threepipes") ~= nil, of(lost(m), unit() * v * 3)
end)
arm("paradehook", function(v, from)
	local m, b = foe(6), foe(8, true, 4)
	put(m, 0, 6) -- (it comes in a little to one side each time, and the tags lie either side of where it is struck)
	blow(m, END)
	clock(0.6)
	local none = lost(m) + lost(b)
	put(m, -4.4, 8)
	put(b, 4.4, 8)
	blow(m, END)
	clock(0.6)
	return none == 0 and near(lost(m), unit() * v) and near(lost(b), unit() * v) and saw(from, "tags") ~= nil and #saw(from, "tagsBack").ends == 2, of(lost(b), unit() * v)
end)
do
	local left = {}
	for id in Arms.TRAIT_OF do
		if not tried[id] then
			table.insert(left, id)
		end
	end
	check(#left == 0, "that was all of them", table.concat(left, ", "))
end

print("3. what they wear")
local function setOf(id: string): any
	for _, s in Clothes.SETS do
		if s.id == id then
			return s
		end
	end
	return nil
end
local wears: { [string]: string } = {}
for _, s in Clothes.SETS do
	wears[s.tiers[5].act] = s.id
end
local function dress(rank: number, ids: { string })
	rig.dress({ class = "fighter", rank = rank, kind = "typical" })
	home()
	local slots: any = {}
	for _, id in ids do
		local w = Wear.find(id)
		for _, s in Wear.SLOTS do
			if s.kind == w.slot and not slots[s.id] then
				slots[s.id] = true
				rig.life.gear[s.id] = id
				break
			end
		end
	end
	X.clear(player)
	clock(2.4)
end
local function pieces(id: string): { string }
	local out = {}
	for _, w in Wear.all and Wear.all() or Wear.list or {} do
		if w.set == id then
			table.insert(out, w.id)
		end
	end
	return out
end
local function act(id: string, fn: (v: number, from: number) -> (any, string?), ids: { string })
	local a = Clothes.ACTS[id]
	local from = #env.serverLog.all + 1
	local ok, good, what = pcall(fn, a.v, from)
	check(ok and good, Clothes.actText(id), if ok then what else good)
	tried["act:" .. id] = true
	for i = from, #env.serverLog.all do
		local e = env.serverLog.all[i]
		if e.fx == "gear" then
			drawn[tostring(e.how)] = true
		end
	end
	local _ = ids
end
local DO: { [string]: (number, number) -> (any, string?) } = {
	hive = function(v, from)
		local m = foe(6)
		X.struck(player, rig.life, m, 10)
		X.struck(player, rig.life, m, 10)
		clock(0.6)
		return near(lost(m), unit() * v) and saw(from, "bees") ~= nil, string.format("%.0f of %.0f", lost(m), unit() * v)
	end,
	night_post = function(v, from)
		local m, b = foe(5), foe(9, true, 8)
		for _ = 1, 4 do
			blow(m)
		end
		clock(0.6)
		local none = lost(b)
		blow(m)
		clock(0.6)
		return none == 0 and near(lost(b), unit() * v) and saw(from, "post") ~= nil, string.format("%.0f of %.0f", lost(b), unit() * v)
	end,
	diver = function(v, from)
		local m = foe(6)
		local hum = player.Character:FindFirstChildOfClass("Humanoid")
		hum.Health = hum.MaxHealth
		-- (each blow on a Fighter rouses their Fury, and that softens the next one too, for six seconds: it is waited out)
		local whole = X.struck(player, rig.life, m, 10)
		clock(6.2)
		hum.Health = hum.MaxHealth * 0.3
		local four = X.struck(player, rig.life, m, 10)
		local again = X.struck(player, rig.life, m, 10)
		clock(4.4)
		local one = lost(m)
		clock(2)
		local out = X.struck(player, rig.life, m, 10)
		hum.Health = hum.MaxHealth
		return whole == 10 and near(four, 4) and near(again, 4) and out == 10 and near(one, unit() * v) and saw(from, "bubble") ~= nil and saw(from, "pop") ~= nil, string.format("%s, %s, %.0f of %.0f", tostring(whole), tostring(four), one, unit() * v)
	end,
	garden = function(_v, from)
		local m = foe(5)
		local free = m.def.speed
		m.hum.WalkSpeed = free
		local hum = player.Character:FindFirstChildOfClass("Humanoid")
		hum.Health = hum.MaxHealth * 0.4
		clock(3)
		local own = hum.Health / hum.MaxHealth - 0.4 -- (what mends by itself)
		hum.Health = hum.MaxHealth * 0.4
		m.hum.WalkSpeed = free
		heal(0.01)
		local low = hum.Health
		clock(3)
		local up, slow = (hum.Health - low) / hum.MaxHealth - own, m.hum.WalkSpeed
		clock(5)
		hum.Health = hum.MaxHealth
		return up > 0.02 and up < 0.08 and slow < free * 0.85 and saw(from, "garden") ~= nil, string.format("%.1f%% in three seconds, %.1f of %.1f", up * 100, slow, free)
	end,
	puppet = function(v, from)
		local m = foe(5)
		blow(m)
		X.dashed(player, rig.life)
		player.Character:PivotTo(CF.new(3000, 4, 3030))
		clock(1)
		local none = lost(m)
		clock(0.6)
		return none == 0 and near(lost(m), unit() * v) and saw(from, "puppet") ~= nil, string.format("%.0f of %.0f", lost(m), unit() * v)
	end,
	forge = function(v, from)
		local m, b = foe(5), foe(8, true, 4)
		for _ = 1, 9 do
			blow(m)
		end
		clock(0.3)
		local none = lost(b)
		blow(m)
		clock(0.3)
		return none == 0 and near(lost(b), unit() * v) and saw(from, "sparks") ~= nil and saw(from, "heat") ~= nil, string.format("%.0f of %.0f", lost(b), unit() * v)
	end,
	winter = function(v, from)
		local m = foe(5)
		m.hum.WalkSpeed = m.def.speed
		for _ = 1, 7 do
			blow(m)
		end
		local none, free = lost(m), m.hum.WalkSpeed
		blow(m)
		local held = m.hum.WalkSpeed
		return none == 0 and near(lost(m), unit() * v) and held < free * 0.1 and saw(from, "freeze") ~= nil, string.format("%.0f of %.0f, %.2f of %.1f", lost(m), unit() * v, held, free)
	end,
	tap = function(v, from)
		local m, b = foe(5), foe(8, true, 4)
		for _ = 1, 11 do
			blow(m)
		end
		clock(1.5)
		local none = lost(b)
		blow(m)
		clock(0.9)
		local three = lost(b)
		clock(0.7)
		return none == 0 and near(three, unit() * v * 3) and near(lost(b), unit() * v * 4) and saw(from, "tap") ~= nil, string.format("%.0f, then %.0f of %.0f", three, lost(b), unit() * v * 4)
	end,
	stars = function(v, from)
		local m = foe(5)
		for _ = 1, 6 do
			blow(m, { crit = true })
		end
		blow(m)
		clock(1.2)
		local none, six = lost(m), has("GearStars")
		blow(m, { crit = true })
		clock(1.4)
		return none == 0 and six == 6 and near(lost(m), unit() * v * 7) and has("GearStars") == 0 and saw(from, "starfall") ~= nil, string.format("%.0f of %.0f", lost(m), unit() * v * 7)
	end,
	storm = function(v, from)
		local m = foe(8)
		clock(3)
		local none = lost(m)
		blow(m)
		clock(4.6)
		local one = lost(m)
		return none == 0 and one >= unit() * v * 0.6 and one <= unit() * v * 3 and saw(from, "storm") ~= nil, string.format("%.0f of %.0f", one, unit() * v)
	end,
}
for id, set in wears do
	local all = pieces(set)
	local four = table.clone(all)
	table.remove(four)
	local rank = setOf(set).grade
	dress(rank, four)
	local none = table.find(Wear.acts(rig.life), id) == nil
	dress(rank, all)
	check(#all == 5 and none and table.find(Wear.acts(rig.life), id) ~= nil, set .. ": with the fifth on, not with four")
	if DO[id] then
		act(id, DO[id], all)
	else
		check(false, id .. " is tried here")
	end
end
for _, p in Clothes.PIECES do
	local id = p[12]
	if not id then
		continue
	end
	local w = nil
	for _, x in Wear.all and Wear.all() or Wear.list or {} do
		if x.act == id then
			w = x
		end
	end
	dress(math.max(4, w.grade), { w.id })
	if Clothes.ACTS[id].who then
		-- (the companions that go and do it: each with its own drawing)
		act(id, function(v, from)
			local m = foe(8)
			blow(m)
			clock(3)
			local one = lost(m)
			blow(m)
			clock(1)
			return near(one, unit() * v) and saw(from, id) ~= nil, string.format("%.0f of %.0f", one, unit() * v)
		end, { w.id })
	elseif id == "snail" then
		act(id, function(_v, from)
			local m = foe(6)
			m.hum.WalkSpeed = m.def.speed
			clock(2)
			local free = m.hum.WalkSpeed
			blow(m)
			clock(2)
			return m.hum.WalkSpeed < free * 0.9 and m.hum.WalkSpeed > free * 0.7 and saw(from, "snail") ~= nil, string.format("%.1f of %.1f", m.hum.WalkSpeed, free)
		end, { w.id })
	else
		check(false, id .. " is tried here")
	end
end
do
	local read = require("@lune/fs").readFile
	local src = if env.fs then "" else read("src/client/GearFx.luau") .. read("src/client/GearFxMore.luau") .. read("src/client/CarnivalGearFx.luau")
	local missing = {}
	for how in drawn do
		if not string.find(src, "\n%s*ON%." .. how .. " = ") then
			table.insert(missing, how)
		end
	end
	check(#missing == 0, "whatever they do is drawn (client/GearFx, GearFxMore, CarnivalGearFx)", table.concat(missing, ", "))
end

print("4. how much it is")
do
	-- (what each adds to ten seconds of blows, five strings of four, against the blows themselves: about 26)
	local most = 0
	for _, a in Clothes.ACTS do
		local each = if a.count then a.v * (a.beats or 1) * 20 / a.count elseif a.every and a.every > 1 then a.v * 10 / a.every else 0
		most = math.max(most, each)
	end
	check(most / 26 < 0.13, string.format("no set's own strike is more than %d%% of what a Hunter does anyway", math.floor(most / 26 * 100 + 0.5)))
end

print(if env.fails() == 0 then "\ngate_gear_check: all passed" else "\ngate_gear_check: " .. env.fails() .. " failed")
process.exit(if env.fails() == 0 then 0 else 1)
