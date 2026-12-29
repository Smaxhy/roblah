--[[
	HOW MOVES PLAY (Hunter/MovePlay, Hunter/MovePlays, server/HunterLive/Plays):
	  1. every play and form goes off on the live server without an error, ends by itself, and its
	     damage on one foe is the move's own, never more than a fifth over it, played well or not
	  2. what a second press, letting go, a blow landed and a blow taken do
	  3. within one Hunter's reach no two moves on a key play alike (the same behaviour with fewer
	     than two of: form, timing, what it asks, what it does to foes, what it does for you)
	  4. every subclass and every weapon family has moves that play like nobody else's
	Run: lune run tests/move_play_check [table]
	     lune run tests/move_play_check alike        sections 3 and 4 only (seconds)
	     lune run tests/move_play_check beats FILE   section 1's messages to the client, for
	                                                 tests/play_fx_check to draw
]]
local process = require("@lune/process")
local Rig = require("./scaling_rig")
local rig = Rig.new({ cframe = true })
local env, A, V3 = rig.env, rig.Abilities, rig.env.roblox.Vector3
local MP = A.MovePlay
local player = rig.player
local send = env.serverLog.onServer
local failed = 0
local function check(ok: any, name: string, extra: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. name .. (if not ok and extra ~= nil then " (" .. tostring(extra) .. ")" else ""))
	if not ok then
		failed += 1
	end
end

print("1. every play, on one foe")
rig.dress({ class = "fighter", rank = 4, kind = "typical" })
local PW = env.S.HunterLive.power
local id = "cleave"
local plain = table.clone(A.byId[id])
rig.st = rig.session.profile.Data.hlProg
local function put(play: string, form: string, touch: string?): any
	-- (a move of its own for each: the server keeps what it worked out by a move's id)
	local mine = "zz_" .. play .. "_" .. form .. (touch or "")
	if not A.byId[mine] then
		local row: any = { id = mine, name = plain.name, slot = "Q", tier = 3, class = "fighter", group = "fighter", shape = "slash", element = "physical", desc = plain.desc }
		A.MovePlays[mine] = play .. " " .. form .. (if touch then " " .. touch else "")
		A.finish(row, plain.order)
		A.MovePlays[mine] = nil
		row.job, row.words = A.SkillKit.jobOf(row), A.SkillKit.words(row)
		row.cd, row.mana = 0.5, 1
		A.byId[mine] = row
	end
	rig.session.profile.Data.hlBar = { Q = mine }
	rig.st.mastery[mine] = rig.st.mastery[id]
	return A.byId[mine]
end
local AIM = { 3000, 4, 2993 }
local BEATS = process.args[1] == "beats" and process.args[2]
local heard: any = nil
local takes: any = {}
local function home()
	player.Character:PivotTo(env.roblox.CFrame.new(3000, 4, 3000))
end
-- cast it, and let `play(t)` press what it likes every tenth of a second
local function cast(seconds: number, hands: ((number) -> ())?, foes: any?): (number, any)
	for _ = 1, 12 do
		env.tick(1)
	end
	home()
	local m = rig.dummy(4, 7)
	m.exposedUntil = 0
	for _, f in foes or {} do
		local o = env.require and nil or rig.Npcs.spawnMonster(4, V3.new(3000 + f[1], 1, 3000 + f[2]), 1, "orc", true)
		o.hum.MaxHealth, o.hum.Health = 1e13, 1e13
		o.def = table.clone(o.def)
		o.def.dmg = 0
	end
	player.Character:FindFirstChildOfClass("Humanoid").Health = player.Character:FindFirstChildOfClass("Humanoid").MaxHealth
	local at = #env.serverLog.all + 1
	send(player, "skill", { slot = "Q", aim = AIM })
	local stamped = at
	for k = 1, math.floor(seconds * 10) do
		env.tick(0.1)
		if heard then
			for i = stamped, #env.serverLog.all do
				local e = env.serverLog.all[i]
				if e.fx == "play" or e.fx == "ability" or e.fx == "reign" then
					table.insert(heard, { t = k / 10, d = e })
				end
			end
			stamped = #env.serverLog.all + 1
		end
		if hands then
			hands(k / 10)
		end
	end
	local t = 0
	for i = at, #env.serverLog.all do
		local e = env.serverLog.all[i]
		if e.fx == "dmg" and e.kind == "monster" and not e.crit then
			t += e.amount
		elseif e.fx == "dmg" and e.kind == "monster" then
			t += e.amount / (1 + (rig.crit - 1) * 0.6)
		end
	end
	return t, m
end
if process.args[1] ~= "alike" then
	local w0 = #(env.warnings or {})
	local pw = env.S.HunterLive.combatOf(rig.life)
	rig.crit = pw.critMult
	-- a plain cleave's worth, for the measure
	put("split", "behind")
	local unit = 0
	for _ = 1, 3 do
		unit = math.max(unit, (cast(2)))
	end
	unit /= MP.PLAYS.split.dmg
	local rows, odd, quiet, wide = {}, {}, {}, {}
	-- (those that need a blow landed or taken to do their work are played in section 2)
	-- (pace walk: your own steps do it, and here nobody walks. tests/magic_scenes_life walks it)
	local NEEDS = { ["pace walk"] = true, ["reign_edges bow"] = true, ["reign_horizon eye"] = true, ["reign_winter mantle"] = true, ["reign_sky spiral"] = true, stance = true, banner = true, vow = true, lives = true, link = true, brand = true, trap = true, riposte = true, shell = true, tether = true, hush = true, decoy = true, trail = true, fence = true, gates = true, swap = true, anchor = true, loose = true, facing = true, focus = true, height = true, ride = true, veil = true, skyfall = true,
		-- (the pack of blades: they need your own blows)
		kickable = true, ringed = true, spring = true, dodger = true, dance = true, windup = true, pins = true, stride = true, copycat = true, ["giant fist"] = true }
	local n = 0
	local only = process.env.PLAY_ONLY -- (a pattern, or a few with commas: just these plays, for the beats)
	local function wanted(play: string): boolean
		for _, x in string.split(only or "", ",") do
			if string.find(play, x) then
				return true
			end
		end
		return false
	end
	-- (the beats a part at a time: PLAY_PART=2/6)
	local part, of = string.match(process.env.PLAY_PART or "1/1", "^(%d+)/(%d+)$")
	local names = {}
	for play in MP.PLAYS do
		table.insert(names, play)
	end
	table.sort(names)
	for i, play in names do
		local p = MP.PLAYS[play]
		if not wanted(play) or i % (tonumber(of) :: number) ~= (tonumber(part) :: number) - 1 then
			continue
		end
		for form in p.forms do
			n += 1
			put(play, form)
			local d = A.byId["zz_" .. play .. "_" .. form]
			local long = (d.duration or 4) * 1.4 + (d.stays or 0)
			local alone = cast(long + 3)
			local pressed = 0
			heard = if BEATS then {} else nil
			local again = cast(long + 3, function(t)
				if p.timing == "hold" then
					if math.abs(t - 1.3) < 0.01 then
						send(player, "skillUp", { slot = "Q", aim = AIM })
					end
				elseif pressed < 5 and env.S.HunterLive.power.plays.waiting(player, "Q") and (play ~= "pulse" and t * 10 % 4 < 0.5 or play == "pulse" and t * 10 % 7 < 0.5) then
					pressed += 1
					send(player, "skill", { slot = "Q", aim = AIM })
				end
			end)
			if heard then
				table.insert(takes, { play = play, form = form, row = d, beats = heard })
				heard = nil
			end
			-- (a form's ultimate is worth its play's share times its own `power`: Hunter/Forms; the Arch Monarch's six
			-- lands too, measured on an S Gate's boss: ArchMonarch.POWER)
			local worth = p.dmg * (if string.sub(play, 1, 5) == "form_" or play == "arch" then d.power or 1 else 1)
			local a, b = alone / unit / worth, again / unit / worth
			if p.dmg == 0 then
				a, b = alone / unit, again / unit
			end
			table.insert(rows, string.format("%-10s %-9s %.2f alone, %.2f played", play, form, a, b))
			if p.dmg > 0 and math.max(a, b) < 0.4 and not NEEDS[play] and not NEEDS[play .. " " .. form] then
				table.insert(quiet, play .. " " .. form)
			end
			if math.max(a, b) > 1.35 then
				table.insert(wide, string.format("%s %s %.2f", play, form, math.max(a, b)))
			end
			if env.S.HunterLive.power.plays.running() > 0 then
				table.insert(odd, play .. " " .. form)
			end
		end
	end
	table.sort(rows)
	if process.args[1] == "table" then
		for _, r in rows do
			print("        " .. r)
		end
	end
	local said = {}
	for i = w0 + 1, #(env.warnings or {}) do
		if string.find(env.warnings[i], "Plays", 1, true) or string.find(env.warnings[i], "Reigns", 1, true) or string.find(env.warnings[i], "ability", 1, true) then
			said[env.warnings[i]] = true
		end
	end
	local list = {}
	for w in said do
		table.insert(list, w)
	end
	check(n >= 60 or only, n .. " forms of play go off")
	check(#list == 0, "none of them fails", table.concat(list, " | "))
	check(#odd == 0, "each ends by itself", table.concat(odd, ", "))
	check(#quiet == 0, "each does its work on one foe", table.concat(quiet, ", "))
	check(#wide == 0, "none does more than the move is worth", table.concat(wide, ", "))
end
if BEATS then
	require("@lune/fs").writeFile(BEATS, require("@lune/serde").encode("json", takes))
	process.exit(0)
end
print("2. what is pressed again, let go, struck and taken")
if process.args[1] ~= "alike" then
	local plays = env.S.HunterLive.power.plays
	local hum = player.Character:FindFirstChildOfClass("Humanoid")
	-- held longer, it does more
	put("charge", "cut")
	local function heldFor(t: number): number
		return (cast(3, function(now)
			if math.abs(now - t) < 0.01 then
				send(player, "skillUp", { slot = "Q", aim = AIM })
			end
		end))
	end
	local quick, full = heldFor(0.1), heldFor(1.4)
	check(quick > 0 and full > quick * 1.5, "a charge let go at once does less than one held to the end", string.format("%.0f, %.0f", quick, full))
	-- a stance only works through basic blows
	put("stance", "wave")
	local idle = cast(6)
	local function blows(t: number)
		if t * 10 % 5 < 0.5 then
			send(player, "attack", { aim = AIM })
		end
	end
	local with = cast(6, blows)
	put("vow", "stand")
	local without = cast(6, blows)
	-- (its first strike comes out of the cast itself: Plays, R.stance. The rest only with your blows)
	check(idle < with * 0.2 and with > without * 1.05, "a stance strikes once by itself and adds to your blows", string.format("%.0f, %.0f against %.0f", idle, with, without))
	-- a mark filled by blows is worth more than one left alone
	put("brand", "stacks")
	local lone = cast(11)
	local struck = cast(11, blows)
	check(struck > lone + without * 0.5, "a mark fills with your blows", string.format("%.0f, %.0f", lone, struck))
	-- a counter turns a blow; nothing gets through
	local function taken(play: string, form: string, at: number): (number, number)
		put(play, form)
		local lost = 0
		local total = cast(4, function(t)
			if math.abs(t - at) < 0.01 then
				local before = hum.Health
				env.strike(rig.Npcs.monsters[1], player, hum.MaxHealth * 0.2)
				lost = before - hum.Health
			end
		end)
		return lost, total
	end
	env.strike = env.S.HunterLive.buffs.strikePlayer
	do
		local bare = taken("vow", "blood", 0.5)
		local a, dealt = taken("riposte", "cut", 0.5)
		check(bare > 0 and a == 0 and dealt > 0, "a counter takes the blow and gives one back", string.format("%.0f, %.0f, %.0f", bare, a, dealt))
		local b = taken("lives", "plates", 0.5)
		check(b == 0, "a plate takes a whole blow", b)
		local c = taken("shell", "burst", 0.5)
		check(c < bare * 0.5, "a shell soaks one up", string.format("%.0f of %.0f", c, bare))
	end
	-- nothing is left when they stop walking
	put("pack", "hunt")
	cast(1)
	check(plays.running() > 0, "a pack fights on for a while")
	plays.clear(player) -- (as when they stop walking, or leave)
	for _ = 1, 4 do
		env.tick(0.5)
	end
	check(plays.running() == 0 and plays.waiting(player, "Q") == nil, "and is gone with its Hunter", plays.running())
end

print("3. no two moves alike on one key")
local L, shared = env.Loader, env.shared
local F = L.require(shared.Hunter.SkillFilter)
local W = L.require(shared.Hunter.Weapons)
local Sub = L.require(shared.Hunter.Subclasses)
-- (every skill and upgrade; not another path's or crown's, not what somebody close would have to teach
-- them first (Bonds), and not what only a form puts on a key (Hunter/Forms): nobody chooses those)
local function always(what: string): boolean
	return not (what == "@selectedCrown" or string.sub(what, 1, 7) == "@crown_" or string.sub(what, 1, 5) == "@sub_" or string.sub(what, 1, 8) == "@taught_" or string.sub(what, 1, 6) == "@form_")
end
local MOVES = { dash = true, windrun = true, grove = true, ["note ride"] = true, ["march riders"] = true, ["lantern road"] = true, flow = true, anchor = true, ride = true, veil = true, swap = true, skyfall = true, hook = true, facing = true, gates = true, trail = true, height = true, decoy = true,
	-- (the pack of blades: server/HunterLive/PlaysBlades)
	carry = true, stowaway = true, seesaw = true, slide = true, vault = true, stride = true, ["windup run"] = true, pincer = true, boost = true,
	-- (the pack of magic: server/HunterLive/PlaysMagic)
	["bond step"] = true, ["prelude free"] = true, ["prelude wide"] = true, ["poles fold"] = true, glide = true,
	-- (you run through them, faster and faster, or along a road that carries you: server/HunterLive/PlaysMagic3 and 5)
	phase = true, tread = true, current = true }
do
	for _, class in F.CLASSES do
		local fams = {}
		for _, w in W.list do
			if w.class == class or w.class == "any" or w.class == nil then
				fams[w.family] = true
			end
		end
		local bad, seen, sums, paths, dashy, stuck = {}, {}, {}, 0, {}, {}
		for _, s in Sub.byClass[class] do
			for fam in fams do
				paths += 1
				local list = F.list(F.context({ class = class, sub = s.id, family = fam, has = always }), A)
				local hidden = A.SkillKit.earlier(list)
				local by: { [string]: { any } } = {}
				for _, ab in list do
					local t = sums[ab.slot] or { all = 0, left = 0, pairs = 0, ways = 0 }
					sums[ab.slot] = t
					t.all += 1
					if not hidden[ab.id] then
						t.left += 1
						by[ab.slot] = by[ab.slot] or {}
						table.insert(by[ab.slot], ab)
					end
				end
				for slot, l in by do
					local ways = {}
					local dash, moving = 0, 0
					for i, ab in l do
						local b = MP.sigOf(ab).b
						if not ways[b] then
							ways[b] = true
							sums[slot].ways += 1
						end
						if b == "dash" then
							dash += 1
						end
						if MOVES[b] or MOVES[b .. " " .. tostring(MP.sigOf(ab).form)] then
							moving += 1
						end
						for j = i + 1, #l do
							if MP.alike(ab, l[j]) and not seen[ab.id .. l[j].id] then
								seen[ab.id .. l[j].id] = true
								table.insert(bad, slot .. " " .. ab.name .. " / " .. l[j].name)
							end
						end
					end
					if slot == "E" and dash / #l > 0.35 then
						table.insert(dashy, string.format("%s %s %d of %d", s.id, fam, dash, #l))
					elseif slot == "E" and moving / #l < 0.3 then
						table.insert(stuck, string.format("%s %s %d of %d", s.id, fam, moving, #l))
					end
				end
			end
		end
		local line = {}
		for _, slot in A.SLOTS do
			local t = sums[slot]
			table.insert(line, string.format("%s %.0f, %.0f to choose from, %.0f behaviors", slot, t.all / paths, t.left / paths, t.ways / paths))
		end
		print("        " .. class .. ": " .. table.concat(line, "; "))
		check(#bad == 0, class .. ": no two alike (" .. paths .. " paths)", #bad .. ": " .. table.concat(bad, "; ", 1, math.min(6, #bad)))
		check(#dashy == 0, class .. ": E is a plain dash no more than one time in three", dashy[1])
		check(#stuck == 0, class .. ": and still moves you nearly one time in three", stuck[1])
	end
end

print("4. every subclass and weapon family has its own")
do
	local count, of = {}, {}
	for _, ab in A.list do
		local k = MP.sigOf(ab)
		local key = k.b .. "|" .. k.form .. "|" .. k.foe .. "|" .. k.own
		count[key] = (count[key] or 0) + 1
		local g = if ab.family then "weapon " .. ab.family elseif ab.subclass and not ab.upTier then "path " .. ab.subclass else nil
		if g then
			of[g] = of[g] or {}
			table.insert(of[g], key)
		end
	end
	local short, n = {}, 0
	for g, keys in of do
		n += 1
		local mine = 0
		for _, key in keys do
			if count[key] == 1 then
				mine += 1
			end
		end
		if mine < 3 then
			table.insert(short, g .. " " .. mine)
		end
	end
	check(#short == 0, n .. " of them, three moves each that nobody else plays", table.concat(short, ", "))
	local problems = A.problems and A.problems() or {}
	check(#problems == 0, "the moves' own rules hold", table.concat(problems, "; ", 1, math.min(5, #problems)))
end
print(if failed == 0 then "\nmove_play_check: all good" else "\nmove_play_check: " .. failed .. " failed")
process.exit(if failed == 0 then 0 else 1)
