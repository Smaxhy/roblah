--[[
	THE WAYS ON (docs/EARLY_MID.md 3): a cleared Gate has two doors beside EXIT, each a real Gate with what its board
	says really in it, and the pay on the board really in a chest at its end. The words and the choice (Hunter/WaysOn)
	are drawn a few thousand times; every kind is then walked into on the whole server (server/HunterLive/DungeonWays,
	NextGate): what is in there is looked for, the boss is put down, the chest is opened, and what the life has more of
	is what the board said.
		lune run tests/ways_on_check            all of it (about a minute)
		lune run tests/ways_on_check pure       the draws alone (a second)
		lune run tests/ways_on_check vein rival     only those kinds
]]
local process = require("@lune/process")
local Rig = require("./work_rig")
local args = process.args
local only: { [string]: boolean }? = nil
for _, a in args do
	if a ~= "pure" then
		only = only or {};
		(only :: any)[a] = true
	end
end

Rig.run("ways_on_check", { hunters = { { "Hana", 501, 3, "fighter" } }, maxSeconds = 4000 }, function(t)
	local h, S, check, wait, sim = t.h, t.S, t.check, t.wait, t.sim
	local WaysOn = h.require(h.sharedRoot.Hunter.WaysOn)
	local Shapes = h.require(h.sharedRoot.Hunter.WayShapes)
	local Goals = t.Dungeon.Turns and h.require(h.serverRoot.HunterLive.DungeonGoals)
	local V3 = t.Vector3
	local function dice(seed: number): any
		local x = seed
		local function roll(): number
			x = (x * 48271) % 2147483647
			return x / 2147483647
		end
		return { NextNumber = function(_)
			return roll()
		end, NextInteger = function(_, a: number, b: number)
			return a + math.floor(roll() * (b - a + 1))
		end }
	end

	-- ── 1. the words and the choice ──
	local words, bad = 0, nil
	for _, id in WaysOn.order do
		local d = WaysOn.DEFS[id]
		words += 1
		local name, line = WaysOn.words(id, "Min-seo")
		if not d or #name > 26 or #line > 74 or string.find(name .. line, "[{}]") then
			bad = id
		end
		for r = d.ranks[1], d.ranks[2] do
			local pay = WaysOn.pay(id, r, "mage")
			local said = WaysOn.payWords(pay, function(n)
				return n .. " million won"
			end, { sc_mend = "Scroll of Mending" })
			if next(pay) == nil or #said < 5 or #said > 60 then
				bad = id .. " " .. r .. " " .. said
			end
		end
		if not Shapes.LIST[id] or #Shapes.LIST[id] > 16 or not d.start or not d.last or not d.chest then
			bad = id .. " (its sign, or its lines)"
		end
	end
	check(words >= 12 and bad == nil, string.format("%d kinds of way: each has a name, a line, a sign, a first and a last word, and says what it pays", words), bad)
	for r = 1, 6 do
		local n = 0
		for _, id in WaysOn.order do
			n += if WaysOn.fits(id, { rank = r, rival = {}, known = {} }) then 1 else 0
		end
		if n < 12 then
			check(false, "twelve kinds at every rank", r .. ": " .. n)
		end
	end
	local rng = dice(77)
	local last, was, seen, twice, same, alike = nil, nil, {}, 0, 0, 0
	for _ = 1, 4000 do
		local two = WaysOn.pair({ rank = 1, rival = {}, known = {}, owed = {}, last = last, was = was, seen = {} }, rng)
		local a, b = two[1], two[2]
		if last and WaysOn.key(a, b) == WaysOn.key(last[1], last[2]) then
			twice += 1
		end
		same += if a == b or a == was or b == was then 1 else 0
		alike += if WaysOn.DEFS[a].pays == WaysOn.DEFS[b].pays then 1 else 0
		seen[a], seen[b] = (seen[a] or 0) + 1, (seen[b] or 0) + 1
		last, was = two, two[rng:NextInteger(1, 2)]
	end
	local least = math.huge
	for _, id in WaysOn.order do
		if WaysOn.DEFS[id].ranks[1] == 1 then
			least = math.min(least, seen[id] or 0)
		end
	end
	check(twice == 0, "4000 pairs: never the same two twice in a row", twice)
	check(same == 0, "never the one just walked, never two of one kind", same)
	check(alike == 0, "the two never pay the same sort of thing: there is something to choose", alike)
	check(least >= 250, "every kind comes up, none of them seldom", least)
	local function share(need: any, seenIds: any, id: string): number
		local n = 0
		local r2 = dice(5)
		for _ = 1, 1500 do
			local two = WaysOn.pair({ rank = 2, rival = {}, known = {}, need = need, seen = seenIds }, r2)
			n += if two[1] == id or two[2] == id then 1 else 0
		end
		return n / 1500
	end
	local all = {}
	for _, id in WaysOn.order do
		all[id] = 2
	end
	local plain, wants = share({}, all, "arms"), share({ weapon = true }, all, "arms")
	check(wants > plain * 1.8, string.format("a Hunter who needs a weapon meets the armed band more often (%d%% of the time, %d%% else)", wants * 100, plain * 100))
	plain, wants = share({}, all, "champion"), share({ rank = true }, all, "champion")
	check(wants > plain * 1.7, string.format("one close to a rank meets the champion more often (%d%%, %d%% else)", wants * 100, plain * 100))
	local some = 0
	for _ = 1, 600 do
		local two = WaysOn.pair({ rank = 2, rival = {}, known = {}, alone = WaysOn.ALONE, seen = all }, rng)
		some += if WaysOn.PEOPLE[two[1]] or WaysOn.PEOPLE[two[2]] then 1 else 0
	end
	check(some == 600, "after three Gates with nobody in them, one of the two has somebody in it", some)
	local book, picked, old = {}, 0, 0
	local w0, l0 = nil, nil
	for _ = 1, 13 do
		local two = WaysOn.pair({ rank = 2, rival = {}, known = {}, owed = {}, seen = book, was = w0, last = l0 }, rng)
		local one = if not book[two[1]] then two[1] else two[2]
		old += if book[one] then 1 else 0
		book[one], w0, l0, picked = 1, one, two, picked + 1
	end
	check(old <= 1, "thirteen doors in a row, and something never seen behind one of the two each time", old)
	local new = table.clone(all)
	new.stones = 0
	plain, wants = share({}, all, "stones"), share({}, new, "stones")
	check(wants > plain * 1.5, string.format("a kind they have never seen comes sooner (%d%%, %d%% else)", wants * 100, plain * 100))
	-- (a hall the board promised is one everybody walks through: no fork, no wing of its own, whatever the place)
	local Builder = h.require(h.serverRoot.HunterLive.DungeonBuilder)
	local lost, plans = "", 0
	for _, event in { "rescue", "vault" } do
		for r = 1, 6 do
			for k, theme in Builder.themes do
				for try = 1, 3 do
					local ok, rooms = pcall(Builder.plan, { event = event, rank = r, kind = "raid", seed = r * 971 + k * 37 + try * 7919, theme = theme, stages = { { kind = "halls", boss = "halls_c" }, { kind = "boss", boss = "minotaur" } } })
					local there, all = 0, ""
					for _, st in ok and rooms or {} do
						all ..= " " .. tostring(st.event or (if st.mid then "mid" elseif st.branch then "fork" else "-"))
						there += if st.event == event and not st.branch and st.kind == "halls" then 1 else 0
					end
					plans += 1
					if there == 0 and #lost < 160 then
						lost ..= string.format(" %s in %s at rank %d (%s:%s);", event, theme, r, if ok and rooms[1] then tostring(rooms[1].layout) else tostring(rooms), all)
					end
				end
			end
		end
	end
	check(lost == "", string.format("the cage and the hall on no map are on everybody's way in %d Gates", plans), lost)
	if args[1] == "pure" then
		return
	end

	-- ── 2. in the Gate ──
	local hana = t.who[1]
	local p, life = hana.p, hana.life
	local D, G = S.HunterLive.dungeons, S.HunterLive.gates
	local W = D.ways
	check(W ~= nil, "the ways' hands are in")
	-- (this life's own monster comes after a boss when it likes, and stays its time: got_away_check has it. Here it
	-- would stand between fifteen Gates and their chests)
	if D.gotAway then
		D.gotAway.plan = function()
			return { what = "none" }
		end
	end
	-- (somebody of their own: a friend, a rival, somebody they got out once)
	local pal = sim:addRelation(life, { kind = "friend", first = "Min-seo", bond = 60, age = 25 })
	pal.first = "Min-seo"
	local people = W.people(sim, life)
	check(people.known and people.known.name == "Min-seo" and people.known.rel == pal.id, "whoever is trapped is somebody out of their own life", people.known and people.known.name)
	check(people.rival and #people.rival.name > 1, "and the rival has a name", people.rival and people.rival.name)
	people.owed = people.owed or { name = "A bus driver" }
	local CG = t.HW.state(life)
	CG.counts.raids, CG.counts.won = 9, 9
	t.walk(hana)
	-- (out of the last one, and in the city again: not while the way home is still being walked)
	local function walk()
		for _ = 1, 20 do
			local r = t.walk(hana)
			if r and r.ok ~= false then
				break
			end
			wait(1)
		end
	end
	local function clean()
		life.pending, life.queue = nil, {}
	end
	-- straight to the last hall, and what is in it falls
	-- (what a hall has going on besides, but for one made for a new move)
	local function loud(inst: any): string
		local out = ""
		for _, id in inst.turns or {} do
			out ..= if string.sub(id, 1, 5) == "made_" then "" else " " .. id
		end
		return out
	end
	local function finish(inst: any)
		-- (as the mod menu goes to a boss: what stood in the halls between goes. server/AdminTools/Gates toRoom)
		for i = 1, #inst.rooms - 1 do
			local room = inst.rooms[i]
			if room.state ~= "cleared" then
				room.state = "cleared"
				for _, m in table.clone(room.monsters or {}) do
					pcall(S.HunterLive.npcs.removeMonster, m)
				end
				room.monsters = {}
			end
			if room.door then
				pcall(function()
					room.door:Destroy()
				end)
				room.door = nil
			end
		end
		inst.at, inst.entryReadyAt = #inst.rooms, 0
		local room = inst.rooms[#inst.rooms]
		for _ = 1, 120 do
			if inst.done then
				break
			end
			t.put(p, V3.new(room.layout.center.X, (room.layout.floorY or room.layout.center.Y) + 3, room.layout.center.Z))
			pcall(function() -- (between two bodies there is none to mend)
				local hum = p.Character:FindFirstChildOfClass("Humanoid")
				hum.Health = hum.MaxHealth
			end)
			if room.state == "active" and not room.holdUntil then
				for _, m in table.clone(room.monsters) do
					if m.hum.Parent then -- (the boss's fall takes the last of them with it)
						m.hum.Health = 0
					end
				end
			end
			wait(0.3)
		end
		return inst.done
	end
	-- into a Gate of the city by its own door, alone
	local function goIn(inc: any, w: any): (any, any)
		local r = nil
		for _ = 1, 8 do -- (a Gate just left: its door asks nothing for a few seconds)
			hana.session.wayOn = w
			t.put(p, inc.pos + V3.new(22, 3, 0))
			r = hana.call("hwRespond", { id = inc.id })
			wait(1.2)
			if not D.of(p) then -- (one that asks first, a fee or who comes along)
				r = hana.call("raidChoice", { mode = "solo" })
				wait(1.2)
			end
			if D.of(p) then
				break
			end
			wait(1.5)
		end
		return D.of(p), r
	end
	local function chestOf(inst: any): any
		for _, c in inst.chests or {} do
			if c.way then
				return c
			end
		end
		return nil
	end
	local function have(): any
		local o = S.opened.have(life)
		return { money = life.money, crystals = o.crystals, parts = o.parts, items = o.items, xp = S.HunterLive.progress.xpOf(hana.session), bond = pal.bond, cores = o.cores }
	end
	local TELLS: { [string]: (any) -> (any, string) } = {
		vein = function(inst)
			local n = #t.named("Vein")
			local v = inst.way.things and inst.way.things[1]
			local got = 0
			if v then
				t.put(p, v.at + V3.new(0, 3, 0))
				wait(0.5)
				got = inst.way.n or 0
			end
			return n >= 2 and got >= 1, "veins stand in the first hall, and running into one breaks it (" .. n .. ")"
		end,
		arms = function(inst)
			local n = 0
			for _, m in inst.rooms[1].monsters or {} do
				n += if m.elite then 1 else 0
			end
			return n >= 1 or inst.rooms[2].band, "elites in the halls the band holds (" .. n .. ")"
		end,
		known = function(inst)
			local room = nil
			for _, r in inst.rooms do
				room = if r.event == "rescue" then r else room
			end
			local who = W.captive(inst)
			return room ~= nil and room.layout.cage ~= nil and who and who.name == "Min-seo", "a hall with a cage in it, and Min-seo is who sits in it"
		end,
		rival = function(inst)
			local v = W.view(inst)
			return inst.way.ends ~= nil and v and v.now and string.find(v.now, "hall 1 of", 1, true) ~= nil, "the race is on: " .. tostring(v and v.now)
		end,
		unmapped = function(inst)
			local room = nil
			for _, r in inst.rooms do
				room = if r.event == "vault" then r else room
			end
			return room ~= nil and room.name == "The hall on no map" and inst.secretBoth == true, "a hall that is on no map, with its keepers and chests, and both of the stone's lights"
		end,
		breaking = function(inst)
			local v = W.view(inst)
			return v and v.left and v.left > 120 and v.left < 500, "the clock runs: " .. tostring(v and v.left) .. " s"
		end,
		quiet = function(inst)
			return #t.named("OreHeap") >= 1 and inst.mood and inst.mood.id == "asleep" and (inst.rooms[1].total or 99) <= 8 and loud(inst) == "", "ore on the floor, few of them (" .. tostring(inst.rooms[1].total) .. "), nobody shouting" .. loud(inst) .. ", and the boss is asleep"
		end,
		hunt = function(inst)
			return inst.goal and inst.goal.id == "hunt", "its goal is the hunt"
		end,
		captives = function(inst)
			return inst.goal and inst.goal.id == "captives", "its goal is the captives"
		end,
		hoard = function(inst)
			return inst.goal and inst.goal.id == "hoard", "its goal is the hoard"
		end,
		pup = function(inst)
			return inst.goal and inst.goal.id == "pup", "its goal is the pup"
		end,
		owed = function(inst)
			local a = inst.allies and inst.allies[1]
			return a and a.ally.name == people.owed.name, "somebody fights beside them: " .. tostring(a and a.ally.name)
		end,
		champion = function(inst)
			local n = 0
			for _, r in inst.rooms do
				n += if r.turn and r.turn.id == "duel" then 1 else 0
			end
			return n >= 1, "a hall where one steps forward"
		end,
		stones = function(inst)
			return inst.goal and inst.goal.id == "stones", "its goal is the stones"
		end,
		feud = function(inst)
			return inst.goal and inst.goal.id == "feud", "its goal is the feud"
		end,
	}
	local site = 0
	for _, id in WaysOn.order do
		if only and not (only :: any)[id] then
			continue
		end
		clean()
		local rank = math.clamp(if id == "pup" then 2 else 3, WaysOn.DEFS[id].ranks[1], WaysOn.DEFS[id].ranks[2])
		site = site % #S.HunterLive.sites + 1
		local inc = nil
		for _ = 1, #S.HunterLive.sites do
			inc = S.HunterLive.spawn({ site = S.HunterLive.sites[site], rank = rank, kind = "gate", posted = true })
			if inc then
				break
			end
			site = site % #S.HunterLive.sites + 1
		end
		if not inc then
			check(false, id .. ": a Gate opens for it")
			continue
		end
		wait(1)
		walk()
		local w = W.make(sim, life, id, people)
		hana.session.wayOn = w
		t.put(p, inc.pos + V3.new(22, 3, 0))
		wait(0.2)
		local since = t.mark()
		local inst, r = goIn(inc, w)
		if not inst or inst.way == nil then
			local why = { tostring(r and (r.error or r.ok)), tostring(life.pending), tostring(#life.queue) }
			for _, d in t.fxTo(p, "toast", since) do
				table.insert(why, tostring(d.toast))
			end
			check(false, id .. ": in the Gate it was picked for", inst and "no way in it" or table.concat(why, " / "))
			continue
		end
		check(hana.session.wayOn == nil and #t.named("WayMark") >= 1, string.format("%s (%s): its sign stands inside the way in", id, WaysOn.words(id, w.who and w.who.name)))
		-- (what the plate at the top right goes by. The mark for the way through the halls wrote over it once, and it said NIL)
		wait(1)
		local views = t.fxTo(p, "dungeon", since)
		local told = nil
		for _, v in views do
			told = if type(v.dungeon) == "table" then v.dungeon else told
		end
		check(told and type(told.picked) == "table" and type(told.picked.name) == "string", "    the plate knows what it was picked for", told and tostring(told.picked and told.picked.name))
		-- (the first hall wakes)
		local r1 = inst.rooms[1]
		for _ = 1, 40 do
			if r1.state ~= "wait" then
				break
			end
			t.put(p, (r1.layout.near or r1.layout.center):Lerp(r1.layout.center, 0.35) + V3.new(0, 3, 0))
			wait(0.4)
		end
		local hum = p.Character:FindFirstChildOfClass("Humanoid")
		hum.Health = hum.MaxHealth
		wait(0.3)
		local ok, said = TELLS[id](inst)
		check(ok, "    " .. said)
		wait(5)
		hum.Health = hum.MaxHealth
		local shown = false
		for _, d in t.fxTo(p, "dungeon", since) do
			shown = shown or type(d.dungeon) == "table" and type(d.dungeon.picked) == "table" and d.dungeon.picked.name == inst.way.name
		end
		check(shown, "    the corner of their screen is told what it is")
		check(t.said(p, since, WaysOn.say(WaysOn.DEFS[id].start[2], w.who and w.who.name)), "    and it says so as they come in")
		check(finish(inst) and inst.state == "won", "    the boss falls", inst.state)
		local c = chestOf(inst)
		if not c then
			check(false, "    a chest of its own beside the boss's")
			continue
		end
		local before = have()
		local pay = W.payOf(inst, "fighter")
		D.openChest(c, p)
		local after = have()
		local wrong = nil
		local function more(what: string, a: number, b: number)
			if b - a < (pay[what] or 0) or (pay[what] == nil and b ~= a and what ~= "money") then
				wrong = string.format("%s %s, not %s", what, tostring(b - a), tostring(pay[what]))
			end
		end
		more("money", before.money, after.money)
		more("crystals", before.crystals, after.crystals)
		more("xp", before.xp, after.xp)
		more("bond", before.bond, after.bond)
		for part, n in pay.parts or {} do
			if (after.parts[part] or 0) - (before.parts[part] or 0) ~= n then
				wrong = part
			end
		end
		if pay.scroll and (after.parts["scroll:" .. pay.scroll] or 0) - (before.parts["scroll:" .. pay.scroll] or 0) ~= 1 then
			wrong = "no scroll"
		end
		if pay.core and after.cores[inst.rank] - before.cores[inst.rank] ~= 1 then
			wrong = "no core"
		end
		if pay.weapon or pay.wear then
			local got = nil
			for item, n in after.items do
				got = if n > (before.items[item] or 0) then item else got
			end
			local Weapons = h.require(h.sharedRoot.Hunter.Weapons)
			local base, stars = Weapons.parse(got)
			if not got or pay.weapon and not (base and stars >= 2 and Weapons.byId[base].class == "fighter") then
				wrong = "it held " .. tostring(got)
			end
		end
		check(wrong == nil, string.format("    its chest holds what its board said: %s", W.payWords(id, inst.rank, life)), wrong)
		check(D.openChest(c, p) == false, "    once")
		-- the doors
		if id == "vein" or only then
			local ways = inst.ways
			check(ways and #ways == 2 and ways[1].inc ~= ways[2].inc and ways[1].id ~= ways[2].id, "two real Gates stand open for the two ways on")
			local doors, exits = t.named("WayDoor"), t.named("ExitGate")
			check(#doors == 2 and #exits == 1, "two doors, and one EXIT", #doors .. ", " .. #exits)
			if ways and #doors == 2 then
				local e = exits[1].CFrame.Position
				local far, apart = math.huge, 0
				for _, d in inst.wayDoors do
					far = math.min(far, V3.new(d.at.X - e.X, 0, d.at.Z - e.Z).Magnitude)
					for _, ch in inst.chests do
						local q = ch.body.CFrame.Position
						apart = math.max(apart, 7 - V3.new(q.X - d.at.X, 0, q.Z - d.at.Z).Magnitude)
					end
				end
				local a1, a2 = inst.wayDoors[1].at, inst.wayDoors[2].at
				local d1, d2 = V3.new(a1.X - e.X, 0, a1.Z - e.Z).Magnitude, V3.new(a2.X - e.X, 0, a2.Z - e.Z).Magnitude
				check(math.abs(d1 - d2) < 0.5 and inst.exitPrompt.MaxActivationDistance + inst.wayDoors[1].prompt.MaxActivationDistance < d1, "as far from EXIT as each other, and only one of them asks at a time", string.format("%.1f, %.1f", d1, d2))
				check(far >= 12 and apart <= 0, "neither of them on EXIT or on a chest", string.format("%.0f, %.0f", far, apart))
				local board = doors[1]:FindFirstChild("Name", true)
				local view = G.next.view(p, inst)
				check(board and view.ways and #view.ways == 2 and view.ways[1].pay and #view.ways[1].pay > 5 and view.ways[2].line, "the boards and the results' cards say the same", view.ways and view.ways[1].pay)
				-- the second one, by its card
				clean()
				local want, other = ways[2], ways[1].inc
				hana.call("hunterEvent", {}) -- (no such thing: nothing happens)
				D.goOn(p, nil, nil, 7)
				D.goOn(p, nil, nil, 2)
				wait(2)
				local b = D.of(p)
				check(b and b ~= inst and b.way and b.way.id == want.id, "a press on the second card is the second way: " .. want.id, b and b.way and b.way.id)
				check(other.closing == true or not ways[1].posted, "the one that wasn't taken closes")
				local book = t.HW.state(life).ways
				check(book.was == want.id and (book.seen[want.id] or 0) >= 1 and #book.last == 2, "and the life remembers what it has walked")
				if b then
					D.leave(p)
					wait(0.6)
				end
				continue
			end
		end
		clean()
		D.leave(p)
		wait(0.6)
	end
	-- ── 3. the race lost, the clock run out: a third of the money, and nobody is locked out ──
	if not only then
		for _, id in { "rival", "breaking" } do
			local pay = WaysOn.pay(id, 3, "fighter")
			local less = WaysOn.part(pay, WaysOn.LATE)
			check(less.money >= 1 and less.money < pay.money * 0.4, id .. ": too late pays about a third (" .. less.money .. " of " .. pay.money .. ")")
		end
	end
	-- ── 4. one Gate only: one light, as ever ──
	if not only then
		S.HunterLive.oneWay = true
		clean()
		local inc = S.HunterLive.spawn({ site = S.HunterLive.sites[2], rank = 3, kind = "gate" })
		if inc then
			walk()
			local inst = goIn(inc, nil)
			check(inst and inst.way == nil and #t.named("WayMark") == 0, "a Gate walked up to in the city is as it was")
			if inst and finish(inst) then
				check(inst.ways == nil and #t.named("WayDoor") == 0 and inst.nextPrompt and inst.nextPrompt.Parent == inst.exitGate, "only one to be had: one light")
				check(chestOf(inst) == nil, "and only the boss's own chest")
			end
		end
		S.HunterLive.oneWay = nil
	end
end)
