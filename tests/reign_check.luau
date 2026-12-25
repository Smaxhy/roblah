--[[
	EACH MONARCH IS THEIR OWN CLASS (Hunter/Reign, server/HunterLive/Reigns), on the live server:
	  1. the data: every reign has its steps, its cost, its widget and six moves that exist; no two
	     share a name, a rule, a play or a form's words
	  2. it grows: S+ holds the first rule, SS+ the second, SSS+ the moves
	  3. each Monarch's own rules do what they say
	  4. sixteen Hunters at once stay under the caps
	Run: lune run tests/reign_check
]]
local process = require("@lune/process")
local Rig = require("./scaling_rig")
local rig = Rig.new({ cframe = true })
local env, A = rig.env, rig.Abilities
local V3 = env.roblox.Vector3
local Reign = A.Reign
local player = rig.player
local send = env.serverLog.onServer
local failed = 0
-- (say a number for one part alone)
local ONE = if process.args[1] and process.args[1] ~= "--" then process.args[1] else nil -- (some of them: "3" or "17,18")
local function want(n: number): boolean
	return ONE == nil or string.find("," .. ONE .. ",", "," .. n .. ",", 1, true) ~= nil
end
local function check(ok: any, name: string, extra: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. name .. (if not ok and extra ~= nil then " (" .. tostring(extra) .. ")" else ""))
	if not ok then
		failed += 1
	end
end

print("1. the data")
if want(1) then
	local Sub = env.Loader.require(env.shared.Hunter.Subclasses)
	local seen: { [string]: string } = {}
	local twice, holes = {}, {}
	local n = 0
	local function own(kind: string, text: any, who: string)
		local key = kind .. ":" .. string.lower(tostring(text))
		if text == nil or text == "" then
			table.insert(holes, who .. " " .. kind)
		elseif seen[key] then
			table.insert(twice, who .. " and " .. seen[key] .. ": " .. kind)
		end
		seen[key] = who
	end
	for sub, r in Reign.byId do
		n += 1
		check(Sub.byId[sub] and Sub.byId[sub].monarch.id == r.id, r.id .. " belongs to " .. sub)
		own("name", r.name, r.id)
		own("cost", r.cost, r.id)
		own("widget", r.hud.label, r.id)
		for k = 1, 3 do
			own("step", r.steps[k], r.id)
		end
		local moves, slots = 0, {}
		for _, set in { r.moves, r.crown } do
			for id, form in set do
				moves += 1
				local ab = A.byId[id]
				if not ab or ab.form ~= form or not string.find(ab.play or "", "reign_" .. r.id, 1, true) then
					table.insert(holes, r.id .. " " .. id)
				else
					slots[ab.slot] = true
					own("words", ab.desc, r.id)
				end
			end
		end
		check(moves >= 6 and slots.Q and slots.E and slots.R and slots.T and slots.G, r.id .. ": six moves, one at least on every key", moves)
	end
	check(#holes == 0, n .. " Monarchs, nothing missing", table.concat(holes, ", "))
	check(#twice == 0, "no two share a name, a rule, a cost or a move", table.concat(twice, "; "))
end

local PW = env.S.HunterLive.power
local reigns = PW.reigns
local hum: any, root: any
local function tick(n: number)
	for _ = 1, math.max(1, math.floor(n * 10 + 0.5)) do
		env.tick(0.1)
	end
end
-- a Hunter of a subclass with `up` class upgrades
local Subs = env.Loader.require(env.shared.Hunter.Subclasses)
local function be(sub: string, class: string, up: number): any
	rig.onDress = function(_life, st, _o)
		-- (charted again from the start: the shortest way to this subclass's star first)
		local P = rig.P
		local goal, was = Subs.byId[sub].node, st.alloc[class] or {}
		st.alloc[class] = {}
		local from: { [string]: any }, queue = {}, {}
		for _, id in P.trees[class].nodes do
			if P.nodes[id].root then
				from[id] = true
				table.insert(queue, id)
			end
		end
		while #queue > 0 and not from[goal] do
			local at = table.remove(queue, 1) :: string
			for _, id in P.nodes[at].links do
				if not from[id] and (id == goal or not Subs.byNode[id]) and P.nodes[id].tree == class then
					from[id] = at
					table.insert(queue, id)
				end
			end
		end
		local way, at = {}, goal
		while type(at) == "string" do
			table.insert(way, 1, at)
			at = from[at]
		end
		for _, id in way do
			P.allocate(st, class, id)
		end
		for _ = 1, 4 do
			for _, id in was do
				if P.canAllocate(st, class, id) then
					P.allocate(st, class, id)
				end
			end
		end
	end
	rig.dress({ class = class, rank = 6, kind = "typical", up = up, sub = sub })
	player.Character:PivotTo(env.roblox.CFrame.new(3000, 4, 3000))
	hum = player.Character:FindFirstChildOfClass("Humanoid")
	root = player.Character:FindFirstChild("HumanoidRootPart")
	hum.Health = hum.MaxHealth
	reigns.clear(player)
	tick(4) -- (past the grace after a new body)
	return reigns.of(player)
end
local AIM = { 3000, 4, 2993 }
local function foe(): any
	local m = rig.dummy(6, 5) -- (a knife's reach)
	m.exposedUntil = 0
	return m
end
local function press(s: string, id: string)
	rig.session.profile.Data.hlBar = { [s] = id }
	local life = rig.life
	if life.crownBars then
		life.crownBars = nil
	end
	-- (these rows are about what a move does: its MP is there. What it costs is tests/mana_check's)
	local mp = env.S.HunterLive.power.playHelpers.mana(player)
	mp.cur = mp.max
	send(player, "skill", { slot = s, aim = AIM })
end
local function dealt(from: number): number
	local t = 0
	for i = from, #env.serverLog.all do
		local e = env.serverLog.all[i]
		if e.fx == "dmg" and e.kind == "monster" then
			t += e.amount
		end
	end
	return t
end
local function said(from: number, id: string, ev: string): number
	local n = 0
	for i = from, #env.serverLog.all do
		local e = env.serverLog.all[i]
		if e.fx == "reign" and e.id == id and e.ev == ev then
			n += 1
		end
	end
	return n
end
-- a whole light string (or a heavy ending) on the foe in front
local function string_(blows: string)
	local from = #env.serverLog.all + 1
	local w = env.S.HunterLive.power.playHelpers.walking[player]
	w.strings, w.blowEnd = nil, nil
	local heavy = string.sub(blows, -1) == "H"
	for i = 1, if #blows == 1 then 1 else 8 do
		-- (every weapon's string has its own length: on until it ends)
		-- (at the foe, wherever it has stepped to: a shot goes where it is aimed)
		local m = rig.Npcs.monsters[1]
		local mp = m and m.model.PrimaryPart
		send(player, if heavy and i >= #blows then "heavy" else "attack", { aim = if mp then { mp.Position.X, 4, mp.Position.Z } else AIM })
		tick(0.55)
		if w.blowEnd == (if heavy then "heavy" else "light") then
			break
		end
	end
	if process.env.SHOW then
		print("        string " .. blows .. " -> " .. tostring(player.Character:GetAttribute("String")), "damage " .. dealt(from))
	end
	tick(0.8)
end
local strike = env.S.HunterLive.buffs.strikePlayer
local function struck(m: any, share: number): number
	tick(0.6)
	local before = hum.Health
	strike(m, player, hum.MaxHealth * share)
	return before - hum.Health
end

print("2. standing blades")
if want(2) then
	local st = be("blade_master", "fighter", 1)
	check(st and st.id == "edges" and st.tier == 1, "S+ gives it", st and st.tier)
	if st then
		foe()
		string_("LLLL")
		check(#st.blades == 1, "the end of a light string leaves one", #st.blades)
		string_("LLLL")
		string_("LLLL")
		string_("LLLL")
		check(#st.blades == 3, "three at most", #st.blades)
		local from = #env.serverLog.all + 1
		string_("LLH")
		check(#st.blades == 0 and said(from, "edges", "home") >= 1, "the end of a heavy string calls them home", #st.blades)
	end
	st = be("blade_master", "fighter", 2)
	if st then
		local m = foe()
		string_("LLLL")
		local had = #st.blades
		m.model:PivotTo(env.roblox.CFrame.new(3000, 4, 2990))
		root.CFrame = env.roblox.CFrame.new(st.blades[1].pos)
		local from = #env.serverLog.all + 1
		send(player, "dodge", {})
		tick(0.6)
		check(had == 1 and #st.blades == 0 and said(from, "edges", "thrown") == 1 and dealt(from) > 0, "SS+: a dodge beside one throws it", #st.blades)
	end
	st = be("blade_master", "fighter", 3)
	check(st ~= nil and st.tier == 3, "SSS+ is the crown")
	if st then
		local m = foe()
		local from = #env.serverLog.all + 1
		press("R", "mo_edges_blade_prison")
		tick(2)
		check(#st.blades == 5, "the prison leaves five", #st.blades)
		local bare = struck(m, 0.05)
		local open = bare
		press("T", "mo_edges_every_blade_bows")
		tick(1)
		local n = #st.blades
		local guarded = struck(m, 0.05)
		check(n == 7 and guarded == 0 and #st.blades == 6, "bowed, one blade takes one blow", string.format("%d blades, %.1f through, %d after", n, guarded, #st.blades))
		tick(8)
		local few = #st.blades
		st.blades = {}
		local plain = struck(m, 0.05)
		check(open > plain * 1.05 and few > 0, "blades standing leave you open", string.format("%.1f against %.1f", open, plain))
		-- the verdict takes them all, and your hands are empty after
		press("R", "mo_edges_blade_prison")
		tick(2)
		from = #env.serverLog.all + 1
		press("G", "mo_edges_thousand_edge_verdict")
		tick(6)
		check(#st.blades == 0 and dealt(from) > 0, "the ultimate spends them all")
		from = #env.serverLog.all + 1
		string_("LLLL")
		check(#st.blades == 0 and dealt(from) > 0, "and leaves empty hands for a while", #st.blades)
		tick(4)
		string_("LLLL")
		check(#st.blades == 1, "then they come back", #st.blades)
	end
end

print("3. living roots")
if want(3) then
	local st = be("lifebinder", "healer", 1)
	check(st and st.id == "bloom" and st.tier == 1, "S+ gives it", st and st.tier)
	if st then
		foe()
		hum.Health = hum.MaxHealth * 0.5
		local before = hum.Health
		string_("LLLL")
		tick(2)
		check(hum.Health > before, "roots under a foe give Health back", string.format("%.0f to %.0f", before, hum.Health))
		check(st.bark == 0, "S+ grows no bark", st.bark)
	end
	st = be("lifebinder", "healer", 2)
	if st then
		local m = foe()
		hum.Health = hum.MaxHealth
		string_("LLLL")
		string_("LLLL")
		tick(2)
		check(st.bark > 0 and st.bark <= hum.MaxHealth * 0.15 + 1, "SS+: Health past full grows bark", st.bark)
		local lost = struck(m, 0.01)
		check(lost == 0, "and bark takes the blow", lost)
	end
	st = be("lifebinder", "healer", 3)
	if st then
		-- never the last of it
		local worst, dealtLow = math.huge, 0
		foe()
		for _, x in { { "Q", "mo_bloom_thorned_bloom" }, { "E", "mo_bloom_petal_road" }, { "R", "mo_bloom_evergreen_grove" }, { "R", "mo_bloom_root_prison" }, { "T", "mo_bloom_bloom_unending" }, { "G", "mo_bloom_city_in_bloom" } } do
			reigns.clear(player)
			tick(30)
			for _, share in { 1, 0.13, 0.05, 0.01 } do
				tick(100)
				player.Character:PivotTo(env.roblox.CFrame.new(3000, 4, 3000))
				local mana = PW.manaOf and PW.manaOf(player)
				if mana then
					mana.cur = mana.max
				end
				hum.Health = hum.MaxHealth * share
				local before = hum.Health
				local from = #env.serverLog.all + 1
				press(x[1], x[2])
				for _ = 1, 15 do
					env.tick(0.1)
					if said(from, "bloom", "blood") > 0 then
						break
					end
				end
				worst = math.min(worst, hum.Health - math.min(before, hum.MaxHealth * 0.12))
				dealtLow += 1
				if share == 1 then
					-- (what was paid, not what is left: its own first hit may give it all back at once)
					local paid = 0
					for i = from, #env.serverLog.all do
						local e = env.serverLog.all[i]
						if e.fx == "reign" and e.id == "bloom" and e.ev == "blood" then
							paid += e.share or 0
						end
					end
					check(paid > 0.01 and said(from, "bloom", "blood") == 1, x[2] .. " costs blood", string.format("%.1f%%, %.0f of %.0f left", paid * 100, hum.Health, before))
				end
			end
		end
		check(worst >= -0.01 and hum.Health > 0, dealtLow .. " casts from full to one in a hundred: none takes the last of your Health", worst)
	end
end

print("4. held winter")
if want(4) then
	local st = be("rimeblade", "assassin", 1)
	check(st and st.id == "winter", "S+ gives it", st and st.id)
	local m = foe()
	string_("LLLL")
	check(#st.order == 1, "a light string freezes", #st.order)
	local h = st.held[m]
	local was = h and h.pool or 0
	local from = #env.serverLog.all + 1
	send(player, "attack", { aim = AIM })
	tick(0.45)
	check(h and h.pool > was, "blows on ice are held in it", h and h.pool)
	send(player, "attack", { aim = AIM })
	tick(0.45)
	send(player, "heavy", { aim = AIM })
	tick(1)
	check(#st.order == 0 and said(from, "winter", "break") == 1, "a heavy string breaks it", #st.order)
	tick(1.5)
	foe()
	string_("LLLL")
	from = #env.serverLog.all + 1
	tick(6)
	check(#st.order == 0 and said(from, "winter", "thaw") == 1 and dealt(from) == 0, "left too long it thaws, and what it held is lost", dealt(from))
	st = be("rimeblade", "assassin", 3)
	m = foe()
	press("R", "mo_winter_ice_coffin")
	tick(1)
	from = #env.serverLog.all + 1
	press("R", "mo_winter_ice_coffin")
	tick(0.6)
	check(said(from, "winter", "break") == 1 and dealt(from) > 0, "the coffin breaks on a second press")
	press("T", "mo_winter_winter_mantle")
	tick(0.6)
	struck(m, 0.05)
	check(st.held[m] ~= nil, "in the mantle, whoever strikes you freezes")
end

print("5. walking fires")
if want(5) then
	local st = be("emberwright", "mage", 1)
	check(st and st.id == "furnace", "S+ gives it", st and st.id)
	local m = foe()
	string_("LLLL")
	check(#st.fires == 1, "a light string sets a fire", #st.fires)
	m.model:PivotTo(env.roblox.CFrame.new(3000, 4, 2980))
	local at = st.fires[1] and st.fires[1].pos
	tick(1.5)
	check(st.fires[1] and (st.fires[1].pos - at).Magnitude > 3, "and it walks to a foe by itself")
	hum.Health = hum.MaxHealth * 0.5
	st.fires[1].fuel, st.fires[1].untilT = 1, st.fires[1].untilT + 1000
	if process.env.SHOW then
		print("        fire", st.fires[1].size, st.fires[1].pos, st.heartUntil)
	end
	m.model:PivotTo(env.roblox.CFrame.new(st.fires[1].pos))
	player.Character:PivotTo(env.roblox.CFrame.new(st.fires[1].pos))
	local lowest, before = hum.Health, hum.Health
	for _ = 1, 15 do
		tick(0.1)
		lowest = math.min(lowest, hum.Health)
	end
	check(lowest < before * 0.998, "your own fire burns you", lowest / before)
	hum.Health = hum.MaxHealth * 0.05
	tick(1.5)
	check(hum.Health >= hum.MaxHealth * 0.05 - 0.01, "but never the last of you", hum.Health)
	hum.Health = hum.MaxHealth
	player.Character:PivotTo(env.roblox.CFrame.new(3000, 4, 3000))
	st = be("emberwright", "mage", 3)
	foe()
	local from = #env.serverLog.all + 1
	press("R", "mo_furnace_sky_forge")
	tick(4)
	check(said(from, "furnace", "fire") >= 3 and said(from, "furnace", "grow") >= 1, "four embers stand up, and those that meet are one", string.format("%d, %d", said(from, "furnace", "fire"), said(from, "furnace", "grow")))
	press("T", "mo_furnace_forge_heart")
	tick(0.6)
	from = #env.serverLog.all + 1
	press("T", "mo_furnace_forge_heart")
	tick(0.6)
	check(#st.fires <= 1 and dealt(from) > 0, "swallowed, then breathed out", #st.fires)
end

print("6. the debt")
if want(6) then
	local st = be("bulwark", "tanker", 1)
	check(st and st.id == "bastion", "S+ gives it", st and st.id)
	local m = foe()
	local through = struck(m, 0.1)
	check(st.owed > 0, "part of a blow goes into the shield", string.format("%.3f, %.0f through", st.owed, through))
	local had = st.owed
	local from = #env.serverLog.all + 1
	string_("LLH")
	check(st.owed < had and said(from, "bastion", "paid") == 1, "a heavy string pays it back", st.owed)
	st = be("bulwark", "tanker", 3)
	m = foe()
	st.owed = 1
	st.fullAt = -math.huge
	local before, lowest = hum.Health, hum.Health
	for _ = 1, 60 do
		tick(0.1)
		lowest = math.min(lowest, hum.Health)
	end
	check(st.owed == 0 and lowest < before * 0.95, "held full too long it breaks on you", lowest / before)
	hum.Health = hum.MaxHealth
	press("R", "mo_bastion_halo_wall")
	tick(1)
	local lost = struck(m, 0.1)
	check(lost == 0 and st.owed > 0, "the wall stops what comes from the front", lost)
	root.CFrame = env.roblox.CFrame.new(3000, 4, 3000) * env.roblox.CFrame.Angles(0, math.pi, 0)
	lost = struck(m, 0.1)
	check(lost > 0, "and not what comes from behind", lost)
end

print("7. unheard")
if want(7) then
	local st = be("phantom", "assassin", 1)
	check(st and st.id == "veil", "S+ gives it", st and st.id)
	local m = foe()
	tick(3)
	local from = #env.serverLog.all + 1
	string_("L")
	check(said(from, "veil", "twice") == 1, "out of silence the first blow cuts twice")
	string_("LLLL")
	string_("LLLL")
	check(st.noise >= 70, "blows make noise", st.noise)
	local loud = struck(m, 0.05)
	tick(5)
	check(st.noise <= 25, "still hands go quiet", st.noise)
	st.noise = 0
	local soft = struck(m, 0.05)
	check(loud > soft * 1.05, "loud, blows hurt more", string.format("%.1f against %.1f", loud, soft))
	st = be("phantom", "assassin", 3)
	m = foe()
	st.noise = 60
	press("T", "mo_veil_unseen")
	tick(1)
	from = #env.serverLog.all + 1
	string_("L")
	local n = 0
	for i = from, #env.serverLog.all do
		if env.serverLog.all[i].fx == "play" and env.serverLog.all[i].ev == "first" then
			n += 1
		end
	end
	check(n == 1, "unseen ends with one big first blow", n)
end

print("8. two charges")
if want(8) then
	local st = be("tempest_weaver", "mage", 1)
	check(st and st.id == "storm", "S+ gives it", st and st.id)
	local m = foe()
	string_("LLLL")
	check(st.on[m] and st.on[m].sign == 1, "a light string leaves a plus")
	local at = m.model.PrimaryPart.Position
	local o = rig.Npcs.spawnMonster(6, env.roblox.Vector3.new(at.X + 8, 1, at.Z - 4), 1, "orc", true)
	o.hum.MaxHealth, o.hum.Health = 1e13, 1e13
	st.on[o], st.sign = { id = 9999, sign = -1, fuel = 1000, untilT = math.huge }, 1
	table.insert(st.order, o)
	local from = #env.serverLog.all + 1
	string_("LLH")
	check(said(from, "storm", "bolts") == 1 and #st.order == 0, "a heavy string joins a plus and a minus", #st.order)
	st = be("tempest_weaver", "mage", 1)
	m = foe()
	string_("LLLL")
	from = #env.serverLog.all + 1
	tick(10)
	local back = false
	for i = from, #env.serverLog.all do
		back = back or env.serverLog.all[i].ev == "off" and env.serverLog.all[i].back
	end
	check(back, "one left alone comes back to you")
	st = be("tempest_weaver", "mage", 3)
	m = foe()
	from = #env.serverLog.all + 1
	press("E", "mo_storm_static_prison")
	press("R", "mo_storm_static_prison")
	tick(5)
	check(dealt(from) > 0, "the static prison works on one foe alone")
end

print("9. standing stones")
if want(9) then
	local st = be("sentinel", "tanker", 2)
	check(st and st.id == "mountain", "SS+ gives it", st and st.id)
	local m = foe()
	local bare = struck(m, 0.05)
	string_("LLLL")
	check(#st.stones == 1, "a light string raises a stone", #st.stones)
	if st.stones[1] then
		local mp = m.model.PrimaryPart.Position
		st.stones[1].pos = (mp + root.Position) / 2
	end
	local hid = struck(m, 0.05)
	check(bare > 0 and hid == 0, "behind it, the stone takes the blow", string.format("%.1f, %.1f", bare, hid))
	local from = #env.serverLog.all + 1
	string_("LLH")
	check(#st.stones == 0 and said(from, "mountain", "thrown") == 1, "a heavy string throws it", #st.stones)
	st = be("sentinel", "tanker", 3)
	foe()
	press("T", "mo_mountain_stone_throne")
	tick(1)
	check(#st.stones == 3, "the throne has three", #st.stones)
	press("G", "mo_mountain_throne_rises")
	tick(5)
	check(#st.stones == 3, "and the mountain leaves three more", #st.stones)
end

print("10. the long breath")
if want(10) then
	local st = be("marksman", "ranger", 1)
	check(st and st.id == "horizon", "S+ gives it", st and st.id)
	rig.dummy(6, 30)
	tick(4)
	check(st.aim >= 60, "still, the aim settles", st.aim)
	player.Character:PivotTo(env.roblox.CFrame.new(3004, 4, 3000))
	tick(0.3)
	player.Character:PivotTo(env.roblox.CFrame.new(3000, 4, 3000))
	tick(0.3)
	check(st.aim <= 75, "walking loses it", st.aim)
	rig.dummy(6, 5)
	tick(6)
	check(st.aim <= 45, "and so does a foe close by", st.aim)
	st = be("marksman", "ranger", 3)
	foe()
	st.aim = 100
	local from = #env.serverLog.all + 1
	string_("LLLL")
	check(said(from, "horizon", "falls") == 1, "a settled string calls a second arrow", said(from, "horizon", "falls"))
end

print("11. hunger")
if want(11) then
	local st = be("wildheart", "fighter", 1)
	check(st and st.id == "wilds", "S+ gives it", st and st.id)
	foe()
	string_("LLLL")
	check(st.fed > 10, "blows feed you", st.fed)
	st.fed = 100
	local from = #env.serverLog.all + 1
	string_("LLLL")
	check(said(from, "wilds", "pounce") == 1, "full, a string ends in a pounce")
	st = be("wildheart", "fighter", 3)
	foe()
	press("T", "mo_wilds_heart_of_wilds")
	tick(1)
	from = #env.serverLog.all + 1
	string_("LL")
	check(said(from, "wilds", "claw") >= 2, "the beast's shape claws twice", said(from, "wilds", "claw"))
	st.fed = 0
	st.beastUntil = math.huge
	hum.Health = hum.MaxHealth * 0.13
	tick(4)
	check(hum.Health >= hum.MaxHealth * 0.119, "starving never takes the last of you", hum.Health / hum.MaxHealth)
end

print("12. the sun")
if want(12) then
	local st = be("exorcist", "healer", 2)
	check(st and st.id == "dawn", "SS+ gives it", st and st.id)
	local m = foe()
	string_("LLLL")
	check(st.sun ~= nil, "a light string hangs it")
	if st.sun then
		tick(4) -- (what the string itself left burning)
		st.sun.h = 12
		local from = #env.serverLog.all + 1
		tick(2)
		local morning = dealt(from)
		st.sun.h, st.sun.untilT = 100, math.huge
		from = #env.serverLog.all + 1
		tick(2)
		check(morning > 0 and dealt(from) > morning * 1.3, "it climbs, and noon burns harder", string.format("%.0f, %.0f", morning, dealt(from)))
		st.sun.pos += env.roblox.Vector3.new(60, 0, 0)
		string_("LLLL")
		check(st.sun.h < 60, "moved, the day starts over", st.sun.h)
	end
	local _ = m
end

print("13. the host")
if want(13) then
	local st = be("beastcaller", "ranger", 2)
	check(st and st.id == "host", "SS+ gives it", st and st.id)
	local m = foe()
	local strings = 0
	while #st.men < 2 and strings < 4 do
		strings += 1
		string_("LLLL")
	end
	check(#st.men == 2, "light strings bring guards, and they stay", #st.men .. " after " .. strings)
	local from = #env.serverLog.all + 1
	string_("LLH")
	check(said(from, "host", "sent") == 1, "a heavy string sends them")
	st.men[1].blows = 5
	st.purse, st.unit = 1e6, 1e4
	tick(3)
	local vet = false
	for _, g in st.men do
		vet = vet or g.vet
	end
	check(vet, "one who lands five blows earns a banner")
	for _ = 1, 12 do
		for _, g in st.men do
			g.pos = m.model.PrimaryPart.Position
		end
		struck(m, 0.02)
	end
	check(#st.men == 0 and st.emptyUntil > 0, "they can be driven off, and then nobody comes", #st.men)
	string_("LLLL")
	check(#st.men == 0, "for a while", #st.men)
end

print("14. the heat")
if want(14) then
	local st = be("iron_breaker", "fighter", 2)
	check(st and st.id == "anvil", "SS+ gives it", st and st.id)
	local m = foe()
	string_("LLLL")
	string_("LLLL")
	check(st.heat >= 30, "blows heat you up", st.heat)
	st.heat = 70
	local from = #env.serverLog.all + 1
	string_("LLLL")
	check(said(from, "anvil", "hammer") == 1, "glowing, a string's end brings the hammer")
	st.heat = 50
	local plain = struck(m, 0.05)
	st.heat = 100
	st.lastT = math.huge
	local soft = struck(m, 0.05)
	check(soft > plain * 1.15, "too hot, blows hurt more", string.format("%.1f, %.1f", plain, soft))
	st.lastT = 0
	tick(8)
	check(st.heat < 40, "and it cools by itself", st.heat)
end

print("15. a shape of stars")
if want(15) then
	local st = be("arcanist", "mage", 1)
	check(st and st.id == "codex", "S+ gives it", st and st.id)
	local m = foe()
	string_("LLLL")
	string_("LLLL")
	string_("LLLL")
	check(#st.stars == 3, "three light strings, three stars", #st.stars)
	local from = #env.serverLog.all + 1
	string_("LLH")
	check(#st.stars == 0 and said(from, "codex", "closed") == 1, "a heavy string closes the shape", #st.stars)
	foe()
	string_("LLLL")
	check(#st.stars == 1, "and it starts over", #st.stars)
	struck(foe(), 0.05)
	check(#st.stars == 0, "a blow blots out the newest", #st.stars)
	st = be("arcanist", "mage", 3)
	foe()
	press("R", "mo_codex_sealing_script")
	tick(0.5)
	check(#st.stars == 3, "the seal sets three", #st.stars)
	from = #env.serverLog.all + 1
	tick(1.2)
	check(#st.stars == 0 and dealt(from) > 0, "and closes round the foe inside", dealt(from))
end

print("16. the mix")
if want(16) then
	local st = be("venom_dancer", "assassin", 2)
	check(st and st.id == "venoms", "SS+ gives it", st and st.id)
	local m = foe()
	string_("LLLLL")
	check(st.sick[m] and st.sick[m].kind == "wilt", "a light string leaves WILT")
	local from = #env.serverLog.all + 1
	string_("LLLLL")
	check(not st.sick[m] and said(from, "venoms", "waste") == 1, "the same again washes it off")
	m = foe()
	string_("LLLLL")
	from = #env.serverLog.all + 1
	string_("LLH")
	check(said(from, "venoms", "mix") == 1, "a heavy string mixes it")
	st.scald = true
	m = foe()
	string_("LLLLL")
	check(st.sick[m] and st.sick[m].kind == "scald", "after a dodge the next one is SCALD", st.sick[m] and st.sick[m].kind)
end

print("17. the tide")
if want(17) then
	local st = be("tidewall", "tanker", 2)
	check(st and st.id == "tide", "SS+ gives it", st and st.id)
	local m = foe()
	local lo, hi = 100, 0
	for _ = 1, 170 do
		tick(0.1)
		lo, hi = math.min(lo, st.water), math.max(hi, st.water)
	end
	check(lo <= 10 and hi >= 90, "the water rises and falls by itself", string.format("%.0f to %.0f", lo, hi))
	local from = #env.serverLog.all + 1
	m = foe()
	send(player, "attack", { aim = AIM })
	tick(0.5)
	send(player, "attack", { aim = AIM })
	tick(0.5)
	st.water, st.way = 98, 1
	send(player, "heavy", { aim = AIM })
	tick(1)
	check(said(from, "tide", "breaks") == 1 and st.way == -1, "turned at the top, it breaks", st.way)
	st.water, st.way = 80, 1
	local high = struck(m, 0.05)
	st.water, st.way = 20, -1
	local low = struck(m, 0.05)
	check(high > low * 1.1, "low water softens blows", string.format("%.1f, %.1f", high, low))
end

print("18. never still")
if want(18) then
	local st = be("pathfinder", "ranger", 2)
	check(st and st.id == "sky", "SS+ gives it", st and st.id)
	for i = 1, 30 do
		player.Character:PivotTo(env.roblox.CFrame.new(3000 + (i % 2) * 5, 4, 3000))
		tick(0.26)
	end
	check(st.wind >= 80, "running gathers wind", st.wind)
	local had = st.wind
	tick(1)
	check(st.wind <= had - 40, "standing drops it", st.wind)
	foe()
	local from = #env.serverLog.all + 1
	st.wind, st.keepUntil = 100, math.huge
	player.Character:PivotTo(env.roblox.CFrame.new(3000, 4, 3000))
	string_("LLLL")
	check(said(from, "sky", "blade") >= 1, "with the wind up, a string's end goes on through")
	st.keepUntil = 0
end

print("19. on the beat")
if want(19) then
	local st = be("choirwarden", "healer", 1)
	check(st and st.id == "choir", "S+ gives it", st and st.id)
	foe()
	st.sureUntil = math.huge
	string_("LLLL")
	string_("LLLL")
	check(st.voices == 2, "on the beat, voices join", st.voices)
	st.sureUntil = 0
	local from = #env.serverLog.all + 1
	string_("LLH")
	check(said(from, "choir", "sing") == 1 and st.voices <= 1, "a heavy string sings them all", st.voices)
	st.voices = 3
	tick(14)
	check(st.voices == 0, "silent, they all leave", st.voices)
	-- (how wide the beat is: what a phone 150 ms away still lands)
	local hit, off = 0, 0
	st = be("choirwarden", "healer", 3)
	for k = 1, 18 do
		tick(0.1 * (k % 9 + 1))
		st.voices = 3
		press("Q", "mo_choir_stone_breaking_note")
		if st.voices == 4 then
			hit += 1
		elseif st.voices == 2 then
			off += 1
		end
		tick(9)
	end
	check(hit >= 6 and off >= 4, "about half the beat counts, half doesn't", hit .. " on, " .. off .. " off")
end

print("20. nothing piles up")
if want(20) then
	local st = be("blade_master", "fighter", 3)
	foe()
	for _ = 1, 8 do
		st.emptyUntil = 0
		press("R", "mo_edges_blade_prison")
		tick(12)
	end
	check(#st.blades <= 10, "never more than ten blades a Hunter", #st.blades)
	local from = #env.serverLog.all + 1
	tick(60)
	check(#st.blades == 0, "and none stays for good", #st.blades)
	local sent = 0
	for i = from, #env.serverLog.all do
		if env.serverLog.all[i].fx == "reign" then
			sent += 1
		end
	end
	check(sent < 20, "a Monarch standing still sends next to nothing", sent)
	reigns.clear(player)
	check(reigns.of(player) == nil, "cleared with its Hunter")
end

-- (the owner: "some ultimates city-sized") cast in the streets, a crown's last move is 500 to 700 studs
-- wide: the server says so, not the client; in a Gate, on an island and in a duel it is as it was
print("21. over the city")
if want(21) then
	local H = env.S.HunterLive.power.playHelpers
	local C = A.ULT.city
	local Npcs = rig.Npcs
	local CF = env.roblox.CFrame.new
	local ID = "mo_edges_thousand_edge_verdict"
	-- `where`: they cast it there, with a foe at each of `gaps` studs; what each lost, and what was said
	local function cast(where: any, gaps: { number }, dress: ((any, number) -> ())?): ({ number }, any)
		player.Character:PivotTo(CF(where.X, 4, where.Z))
		tick(1)
		hum.Health = hum.MaxHealth
		for i = #Npcs.monsters, 1, -1 do
			table.remove(Npcs.monsters, i)
		end
		local foes = {}
		for i, g in gaps do
			local m = Npcs.spawnMonster(6, V3.new(where.X, 1, where.Z - g), 1, "orc", true)
			m.hum.MaxHealth, m.hum.Health = 2 ^ 27, 2 ^ 27
			m.nextAttack, m.exposedUntil, m.weakUntil = os.clock() + 999, 0, 0
			if dress then
				dress(m, i)
			end
			foes[i] = m
		end
		local from = #env.serverLog.all + 1
		reigns.of(player).nextT = 0
		H.walking[player].lastAttack = 0
		press("G", ID)
		for _ = 1, 40 do
			for i, m in foes do -- (they stay where they were put)
				m.model:PivotTo(CF(where.X, 4, where.Z - gaps[i]))
			end
			tick(0.1)
		end
		local lost, wide = {}, nil
		for i, m in foes do
			lost[i] = 2 ^ 27 - m.hum.Health
		end
		for i = from, #env.serverLog.all do
			local e = env.serverLog.all[i]
			if e.fx == "play" and e.radius then
				wide = wide or { city = e.city, radius = e.radius }
			end
		end
		for i = #Npcs.monsters, 1, -1 do
			table.remove(Npcs.monsters, i)
		end
		tick(60) -- (its rest)
		return lost, wide
	end
	local st = be("blade_master", "fighter", 3)
	check(st ~= nil and st.tier == 3 and A.byId[ID] and A.byId[ID].slot == "G", "a Monarch at SSS+", ID)
	if st then
		-- (eight at each distance, so that a lucky blow doesn't decide it)
		local gaps, lost = {}, { 0, 0, 0, 0 }
		for _ = 1, 8 do
			for _, g in { 40, 480, 620, 900 } do
				table.insert(gaps, g)
			end
		end
		local each, wide = cast(V3.new(-74, 0, 74), gaps)
		for i, x in each do
			lost[(i - 1) % 4 + 1] += x / 8
		end
		local said_ = string.format("%.0f, %.0f, %.0f, %.0f; said %s", lost[1], lost[2], lost[3], lost[4], tostring(wide and wide.radius) .. " and " .. tostring(wide and wide.city))
		check(wide and wide.city and wide.city >= 500 and wide.city <= 700 and wide.radius < wide.city * 0.75, "in the streets it goes 500 to 700 studs, and says both sizes", said_)
		check(lost[1] > 0 and lost[2] > 0 and lost[3] > 0 and lost[4] == 0, "it reaches foes 480 and 620 studs away, not 900", said_)
		check(lost[1] > lost[2] and lost[2] > lost[3], "the further off, the less it does", said_)
		local crowd = {}
		for i = 1, C.foes + 12 do
			crowd[i] = 20 + i * 5
		end
		lost = cast(V3.new(-74, 0, 74), crowd)
		local n, inOrder = 0, true
		for i, x in lost do
			if x > 0 then
				n += 1
				inOrder = inOrder and i <= C.foes
			end
		end
		check(n == C.foes and inOrder, "the nearest " .. C.foes .. " foes and no more", n)
		lost = cast(V3.new(-74, 0, 74), { 30, 60, 90, 120 }, function(m, i)
			m.dungeon, m.rival, m.watcher = if i == 1 then 77 else nil, i == 2 or nil, i == 3 or nil
		end)
		check(lost[1] == 0 and lost[2] == 0 and lost[3] == 0 and lost[4] > 0, "never one of a Gate's, a duel's rival or a watcher", table.concat(lost, ", "))
		-- (out of the streets: on open ground as far off as the islands are)
		local was = wide and wide.radius
		lost, wide = cast(V3.new(3000, 0, 3000), { 40, 480 })
		check(lost[1] > 0 and lost[2] == 0 and wide and wide.city == nil and wide.radius == was, "past the city's edge it is as it was", string.format("%.0f, %.0f, said %s %s", lost[1], lost[2], tostring(wide and wide.radius), tostring(wide and wide.city)))
		-- (a mastered one is wider than ULT.city.over by itself: a Gate's monsters must still feel it)
		local w = H.walking[player]
		w.dungeon = 77
		lost, wide = cast(V3.new(3000, 0, 3000), { 40, 200 }, function(m)
			m.dungeon = 77
		end)
		check(not H.inStreets(player) and lost[1] > 0 and lost[2] > 0 and wide and wide.city == nil, "in a Gate it is as it was, and finds the Gate's monsters", string.format("%.0f, %.0f, said %s %s", lost[1], lost[2], tostring(wide and wide.radius), tostring(wide and wide.city)))
		w.dungeon = nil
		player.Character:PivotTo(CF(-74, 4, 74))
		check(H.inStreets(player) and not H.cityAt(V3.new(-4300, 4, 2400)) and not H.cityAt(V3.new(6000, -1590, 6000)), "the islands and the halls are not the city")
	end
end
local warned = {}
for _, w in env.warnings or {} do
	if string.find(w, "Reigns", 1, true) or string.find(w, "Plays", 1, true) then
		warned[w] = true
	end
end
local list = {}
for w in warned do
	table.insert(list, w)
end
check(#list == 0, "no errors on the way", table.concat(list, " | "))
print(if failed == 0 then "\nreign_check: all good" else "\nreign_check: " .. failed .. " failed")
process.exit(if failed == 0 then 0 else 1)
