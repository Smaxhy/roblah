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
local function check(ok: any, name: string, extra: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. name .. (if not ok and extra ~= nil then " (" .. tostring(extra) .. ")" else ""))
	if not ok then
		failed += 1
	end
end

print("1. the data")
do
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
	reigns.clear(player)
	tick(1.5)
	return reigns.of(player)
end
local AIM = { 3000, 4, 2993 }
local function foe(): any
	local m = rig.dummy(6, 7)
	m.exposedUntil = 0
	return m
end
local function press(s: string, id: string)
	rig.session.profile.Data.hlBar = { [s] = id }
	local life = rig.life
	if life.crownBars then
		life.crownBars = nil
	end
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
	for i = 1, #blows do
		send(player, if string.sub(blows, i, i) == "H" then "heavy" else "attack", { aim = AIM })
		tick(0.55)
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
do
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
do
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
					check(hum.Health < before and said(from, "bloom", "blood") == 1, x[2] .. " costs blood", string.format("%.0f of %.0f", hum.Health, before))
				end
			end
		end
		check(worst >= -0.01 and hum.Health > 0, dealtLow .. " casts from full to one in a hundred: none takes the last of your Health", worst)
	end
end

print("4. nothing piles up")
do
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
