--[[
	WHAT THE MOD MENU GIVES STAYS GIVEN (BitLeveling): on the real server and the real ProfileStore
	(tests/saves_rig), with a DataStore that keeps text, as Roblox's does.

	  rows     every row of the menu that gives or changes something: pressed, left at once, come back:
	           everything it changed is in the life as it was, and on the menu's own page of it
	  ways     a Monarch, money, a weapon, a level and the wallet, given one after another, and then
	           every way out: from the city, from inside a Gate, from the title, another life picked,
	           a life begun and ended, moved to another server, the server closed (Studio's Stop:
	           whichever hears it first), the server gone without a word, the stores down for a while
	  studio   no DataStores (a place nobody published, the switch in Game Settings off): said on the
	           screen; with them: nothing is said

		lune run tests/mod_saves_check [rows | ways | close- | studio | unpublished] [only=text]
]]
local process = require("@lune/process")
local serde = require("@lune/serde")
local stdio = require("@lune/stdio")

local only, want = nil, nil
for _, a in process.args do
	if string.sub(a, 1, 5) == "only=" then
		want = string.sub(a, 6)
	else
		only = a
	end
end
local fails, passes = 0, 0
local function check(ok: any, what: string, detail: any?)
	if ok then
		passes += 1
		print("  ok    " .. what)
	else
		fails += 1
		print("  FAIL  " .. what .. (if detail ~= nil then "\n          " .. tostring(detail) else ""))
	end
	return ok
end

local Saves = require("./saves_rig")
local copy = Saves.copy

-- what differs between two saves: { [path] = { was, is } }
local function diff(a: any, b: any, path: string, out: { [string]: any })
	if type(a) == "table" and type(b) == "table" then
		for k, x in a do
			diff(x, b[k], path .. "." .. tostring(k), out)
		end
		for k, y in b do
			if a[k] == nil then
				diff(nil, y, path .. "." .. tostring(k), out)
			end
		end
	elseif a ~= b and not (type(a) == "number" and type(b) == "number" and math.abs(a - b) <= 1e-9 * math.max(1, math.abs(a))) then
		out[path] = { was = a, is = b }
	end
end
local function words(d: { [string]: any }, most: number): string
	local list = {}
	for path, v in d do
		local function short(x: any): string
			return if type(x) == "table" then "{...}" else string.sub(tostring(x), 1, 40)
		end
		table.insert(list, path .. ": " .. short(v.was) .. " -> " .. short(v.is))
	end
	table.sort(list)
	local n = #list
	return table.concat(list, "\n          ", 1, math.min(n, most)) .. (if n > most then "\n          ... and " .. n - most .. " more" else "")
end

-- ── a grown Hunter to begin with ──
local function grown(R: any, who: any)
	local S = R.S
	assert(who.call("newLife", { confirm = true, first = "Ann" }).ok, "no life")
	local life = who.data.life
	life.age, life.pending, life.queue = 24, nil, {}
	for _, k in { "licensed", "class_fighter", "classKitIssued", "awakened", "aw_done", "rank_day" } do
		life.flags[k] = true
	end
	for id, f in S.sim.pack.forms do
		if f.hunterRank == 3 then
			life.form = id
		end
	end
	life.stats[S.sim.vital] = S.sim:maxHealthOf(life)
	return life
end
-- the same save for somebody else
local function lend(R: any, from: number, to: number)
	R.cloud[R.store .. "/Player_" .. to] = R.cloud[R.store .. "/Player_" .. from]
end
local function finish(R: any, err: string?)
	check(err == nil, "it ran to the end", err)
	local bad = {}
	for b in R.bad do
		table.insert(bad, b)
	end
	table.sort(bad)
	check(#bad == 0, "nothing in a save that a DataStore can't hold", table.concat(bad, "\n          ", 1, math.min(12, #bad)))
end

-- ═════ rows ═════
-- what every op of the menu is to a save: "give" it changes what a life or an account has;
-- "world" it is about the city, a fight, a Gate or a screen; "own" it has a part of its own below
local KIND = {
	rolls = "give", glow = "give", lunacy = "give", unlockAll = "give",
	event = "give", stat = "give", money = "give", trait = "give", form = "give", talent = "give", gear = "give", weapon = "give", weaponNamed = "give",
	chest = "give", condition = "give", look = "give", limitBreak = "give", maxStats = "give", flag = "give", rank = "give", class = "give", level = "give",
	points = "give", mastery = "give", stars = "give", limit999 = "give", leveler = "give", rankDay = "give", licenceDay = "give", gateCard = "give",
	arc = "give", title = "give", home = "give", ride = "give", guild = "give", style = "give", office = "give", rep = "give", career = "give", lifespan = "give", battle = "world",
	preset = "give", presetLoad = "own", presetSave = "own", presetDrop = "own", upgrade = "give", arch = "give", subclass = "give", monarch = "give", difficulty = "give",
	years = "give", bonds = "give", person = "give", job = "give", dailySeven = "give", childhood = "give", carnival = "give", skyStory = "give", school = "give",
	heal = "give", restore = "own", kill = "own", favs = "own", mark = "own", marks = "own", marksClear = "own",
	-- (in the city only: `city` walks there first)
	power = "city", beast = "city", friend = "give", wake = "city", levelerWay = "city", heir = "city", beneath = "world", kidBack = "world", street = "world", road = "world",
	streets = "world", down = "world", leave = "world", archLit = "world", measure = "world", gotAway = "world", steppe = "world", shattered = "world", isle = "world", kettle = "world",
	clock = "world", weather = "world", eventsEnd = "world", gatesClose = "world", spot = "world", harbour = "world", goTo = "world", bring = "world", teleport = "world", abilityFx = "world",
	chestDrop = "world", gateSpawn = "world", dispatch = "world", world = "world", daily = "world", codeAdd = "world", codeRemove = "world", announce = "world", liveEvent = "world",
	switch = "world", switchOff = "world", myHealth = "world", foeHealth = "world", foe = "world", foesClear = "world", dummy = "world", tryMove = "world", bossFight = "world",
	bossAgain = "world", bossPhase = "world", gateBoss = "world", gateNext = "world", gateClear = "world", gateEnd = "world", gateRed = "world", gateEnchant = "world", gateIn = "world",
	moveGate = "world", classHall = "world", wayGate = "world", trial = "world", exam = "world", bounty = "world", quick = "world", report = "world",
}
local TYPED = { amount = 5000, value = 120, level = 300, n = 2, id = "licensed", hour = 9, text = "x", name = "Kept" }

local function rows(half: number?)
	print("rows: pressed, left at once, and back" .. (if half then " (half " .. half .. " of them)" else ""))
	local R = Saves.boot({})
	local err = Saves.run(R, function()
		local wait, spawn = R.h.vtask.wait, R.h.vtask.spawn
		wait(1)
		local a = R.join(5001)
		grown(R, a)
		local cat = a.call("adminState", { known = false }).admin.catalog
		local Index = R.h.require(R.h.clientRoot.UI.AdminIndex)
		local index = Index.build(cat)
		R.leave(a)
		local knobs = {}
		for id, k in cat.menu.knobs do
			knobs[id] = if k.at ~= nil then k.at elseif k.items then k.items[1][1] else nil
		end
		local todo, unknown, seen = {}, {}, {}
		local places = {}
		for _, e in index.all do
			if e.item then
				places[e.a] = places[e.a] or {}
				table.insert(places[e.a], e)
			end
		end
		for _, e in index.all do
			if e.a.c ~= nil or e.alone == false then
				continue
			end
			local p = Index.payload(e, knobs, if e.a.inp and (not e.patch or e.a.inp[3]) then TYPED[e.a.inp[1]] else nil)
			local kind = if p.op == "beneath" and (p.to == "arm" or p.to == "ready") or p.op == "dispatch" and p.id == "supplies" then "city" else KIND[p.op]
			if not kind then
				unknown[p.op] = true
				continue
			elseif kind == "world" or kind == "own" or (want and not string.find(e.id, want, 1, true)) then
				continue
			end
			if e.item then
				-- (of a long list its first, its last and two on the way)
				local list = places[e.a]
				local at, n = table.find(list, e) :: number, #list
				if n > 40 and at ~= 1 and at ~= n and at ~= n // 3 and at ~= n * 2 // 3 then
					continue
				end
			elseif e.a.list then
				continue
			end
			local key = serde.encode("json", p)
			if not seen[key] then
				seen[key] = true
				table.insert(todo, { e = e, p = p, city = kind == "city" })
			end
		end
		if half then
			local mine = {}
			for i, row in todo do
				if i % 2 == half - 1 then
					table.insert(mine, row)
				end
			end
			todo = mine
		end
		local strange = {}
		for op in unknown do
			table.insert(strange, op)
		end
		check(#strange == 0, "every op of the menu is sorted in this check's list", table.concat(strange, ", "))
		-- (what a visit changes by itself)
		local calm = {}
		do
			lend(R, 5001, 5002)
			local b = R.join(5002)
			local before = copy(b.data)
			b.call("adminState", { known = true })
			R.leave(b)
			b = R.join(5002)
			diff(before, copy(b.data), "", calm)
			R.leave(b)
		end
		print("        a visit by itself changes: " .. words(calm, 20))
		local lost, nothing, refused, n, at = {}, {}, {}, 0, 0
		local working, t0 = 0, os.clock()
		local function one(row: any, id: number)
			lend(R, 5001, id)
			local b = R.join(id)
			if row.city then
				b.call("hwWalk", { on = true })
				wait(1)
			end
			local before = copy(b.data)
			local r = b.admin(row.p)
			if not r.ok then
				table.insert(refused, row.e.id .. " (" .. row.e.n .. "): " .. tostring(r.error))
				R.leave(b)
				return
			end
			n += 1
			local given = copy(b.data)
			local function page(res: any): any
				for _, q in (res.admin and res.admin.players) or {} do
					if q.userId == id then
						local l = q.life and copy(q.life) or {}
						l.walking, l.pending = nil, nil
						return l
					end
				end
				return {}
			end
			local shown = page(r)
			R.leave(b)
			b = R.join(id)
			wait(0.5)
			local change, gone = {}, {}
			diff(before, given, "", change)
			local now = copy(b.data)
			local since = {}
			diff(given, now, "", since)
			-- (coming in brings things of its own: clothes of the rank, today's gift, the moves of a level. Lost is what
			-- was there and isn't, or is less, or what was taken away and is back)
			for path, v in since do
				local more = type(v.was) == "number" and type(v.is) == "number" and v.is > v.was
				local undone = v.was == nil and change[path] ~= nil and change[path].was == v.is
				-- (a row that puts you in a Gate: leaving ends that Gate, as it does for everybody)
				local gate = false
				if given.life ~= nil and given.life.battle ~= nil then
					for _, own in { "^%.life%.battle", "^%.life%.asch", "^%.life%.flags%.hw_on_hw_raid_", "^%.life%.gw%.byEvent%.hw_raid_", "^%.life%.gw%.tokens" } do
						gate = gate or string.find(path, own) ~= nil
					end
				end
				if not calm[path] and not more and not gate and (v.was ~= nil or undone) then
					gone[path] = v
				end
			end
			if next(change) == nil then
				table.insert(nothing, row.e.id)
			end
			local other = {}
			diff(shown, page(b.call("adminState", { known = true })), "page", other)
			for path, v in other do
				gone[path] = v
			end
			if next(gone) then
				table.insert(lost, row.e.id .. " (" .. row.e.n .. ")\n          " .. words(gone, 6))
			end
			R.leave(b)
		end
		for slot = 1, 12 do
			working += 1
			spawn(function()
				while at < #todo do
					at += 1
					if at % 25 == 0 then
						print(string.format("        %d of %d, %d s", at, #todo, os.clock() - t0))
					end
					local row = todo[at]
					local ok, bad = pcall(one, row, 6000 + slot)
					if not ok then
						table.insert(lost, row.e.id .. ": broke, " .. tostring(bad))
					end
				end
				working -= 1
			end)
		end
		while working > 0 do
			wait(0.2)
		end
		check(n > 200 or want or half and n > 100, n .. " rows gave something (" .. #todo .. " pressed)")
		print("        said no: " .. table.concat(refused, "\n                 "))
		print("        changed nothing: " .. table.concat(nothing, ", "))
		check(#lost == 0, "all of it is there after leaving at once and coming back: " .. #lost .. " of " .. n .. " rows lost something", table.concat(lost, "\n        ", 1, math.min(#lost, 60)))
	end)
	finish(R, err)
end

-- ═════ ways ═════
-- what somebody gives themselves in the mod menu, one after another
local GIFTS = {
	{ op = "monarch" }, { op = "money", amount = 5000 }, { op = "weaponNamed", stars = 5, shiny = true }, { op = "level", level = 900 },
	{ op = "difficulty", id = "extreme" }, { op = "home" }, { op = "lunacy", amount = 200 }, { op = "glow", amount = 10 }, { op = "rolls", amount = 5 }, { op = "title", id = "all" },
}
local function give(who: any, cat: any, list: any?): any
	for _, g in list or GIFTS do
		local p = table.clone(g)
		if p.op == "monarch" then
			p.id = cat.monarchs[#cat.monarchs].id
		elseif p.op == "weaponNamed" then
			p.base = cat.weapons[#cat.weapons // 2].id
		elseif p.op == "home" then
			p.id = cat.homes[#cat.homes].id
		end
		local r = who.admin(p)
		assert(r.ok, p.op .. ": " .. tostring(r.error))
	end
end
-- what they have, as their menu and their save say it
local LADDER: any = nil
local function have(who: any, data: any?): any
	data = data or who.data
	local life = data.life or {}
	local out: any = {
		name = life.first, form = life.form, money = life.money, weapon = life.gear and life.gear.weapon, home = life.home and life.home.id, difficulty = life.difficulty,
		stash = #(life.stash or {}), traits = #(life.traits or {}), strength = life.stats and life.stats.strength, lunacy = data.lunacy, glow = data.glow, rolls = data.rolls,
		xp = data.hlProg and data.hlProg.xp, titles = 0, stars = 0, up = "",
	}
	for _ in (data.hlProg and data.hlProg.titles) or {} do
		out.titles += 1
	end
	for key, list in (data.hlProg and data.hlProg.alloc) or {} do
		out.stars += #list
	end
	for key, n in (data.hlProg and data.hlProg.up) or {} do
		out.up ..= key .. n
	end
	if who and who.call then
		for _, q in who.call("adminState", { known = true }).admin.players do
			if q.userId == who.id and q.life then
				for _, k in { "rank", "class", "tier", "monarch", "sub", "level" } do
					out["page_" .. k] = q.life[k]
				end
				if q.life.class and data.hlProg and LADDER then
					-- (what the fights count: an upgrade that the rank doesn't hold is none)
					out.fights_as = LADDER.effective(LADDER.stored(data.hlProg, q.life.class), q.life.rank, life.flags)
				end
			end
		end
	end
	return out
end
local function same(a: any, b: any, what: string, but: { string }?): boolean
	local d = {}
	diff(a, b, "", d)
	for _, k in but or {} do
		d["." .. k] = nil
	end
	return check(next(d) == nil, what, words(d, 12))
end

local function ways()
	print("ways: everything given, and then every way out")
	local R = Saves.boot({})
	local err = Saves.run(R, function()
		local wait, spawn = R.h.vtask.wait, R.h.vtask.spawn
		wait(1)
		local a = R.join(5001)
		LADDER = R.h.require(R.h.sharedRoot.Hunter.Ladder)
		check(a.hello.notSaved == nil, "the DataStores answer: nothing is said about saving")
		grown(R, a)
		local cat = a.call("adminState", { known = false }).admin.catalog
		R.leave(a)
		local id, open = 5100, 0
		local function way(name: string, fn: (who: any) -> ())
			id += 1
			local mine = id
			open += 1
			lend(R, 5001, mine)
			spawn(function()
				local ok, bad = xpcall(function()
					fn(R.join(mine))
				end, debug.traceback)
				if not ok then
					check(false, name .. ": it broke", bad)
				end
				open -= 1
			end)
			while open >= 10 do
				wait(0.2)
			end
		end
		-- (somebody by the same id again: gone, and back in)
		local function back(who: any, turned: boolean?): any
			R.leave(who, turned)
			return R.join(who.id)
		end
		for _, turned in { false, true } do
			local order = if turned then " (the city hears it first)" else ""
			way("life screen", function(who)
				give(who, cat)
				local was = have(who)
				check(was.page_monarch ~= nil and was.page_tier == 3 and was.page_level == 900, "a Monarch of Level 900", tostring(was.page_monarch) .. " " .. tostring(was.page_level))
				who = back(who, turned)
				same(was, have(who), "left from the life screen at once" .. order)
				R.leave(who)
			end)
			way("city", function(who)
				who.call("hwWalk", { on = true })
				wait(1)
				give(who, cat)
				local was = have(who)
				who = back(who, turned)
				same(was, have(who), "left from the city at once" .. order)
				who.call("hwWalk", { on = true })
				wait(3)
				same(was, have(who), "and still there after walking it again")
				R.leave(who)
			end)
			way("gate", function(who)
				who.call("hwWalk", { on = true })
				wait(1)
				give(who, cat)
				local r = who.admin({ op = "gateIn", kind = "raid", rank = 3 })
				wait(1)
				check(r.ok and R.S.HunterLive.dungeons.of(who.player) ~= nil, "in a Gate", r.error)
				local d = who.admin({ op = "money", amount = 777 })
				local w = who.admin({ op = "weaponNamed", base = cat.weapons[3].id, stars = 3 })
				check(d.ok and w.ok, "more of it inside", tostring(d.error) .. " " .. tostring(w.error))
				local was = have(who)
				who = back(who, turned)
				local now = have(who)
				check(now.xp >= was.xp and now.xp - was.xp < 1000, "what was beaten in there is counted", now.xp - was.xp)
				same(was, now, "left from inside a Gate" .. order, { "xp" })
				check(who.data.life.alive == true, "and alive")
				R.leave(who)
			end)
		end
		-- (what the game does by itself afterwards takes nothing back either)
		local function grew(was: any, now: any, what: string)
			local d = {}
			for _, k in { "page_rank", "page_class", "page_tier", "page_monarch", "page_sub", "page_level", "fights_as", "form", "weapon", "strength", "titles", "stars", "xp", "up" } do
				local a, b = was[k], now[k]
				if a ~= b and not (type(a) == "number" and type(b) == "number" and b > a) then
					d[k] = { was = a, is = b }
				end
			end
			check(next(d) == nil, what, words(d, 12))
		end
		way("a Gate won, a scene on the way", function(who)
			who.call("hwWalk", { on = true })
			wait(1)
			local r = who.admin({ op = "upgrade", tier = 3 })
			check(r.ok, "a class upgrade, with its scene", r.error)
			for _, g in { { op = "level", level = 900 }, { op = "money", amount = 5000 }, { op = "weaponNamed", base = cat.weapons[5].id, stars = 5 }, { op = "stat", stat = "strength", value = 400 } } do
				r = who.admin(g)
				check(r.ok, "  " .. g.op .. " while it plays", r.error)
			end
			local was = have(who)
			wait(15)
			grew(was, have(who), "the scene is over: all of it stands")
			r = who.admin({ op = "gateIn", kind = "raid", rank = 3 })
			wait(2)
			who.admin({ op = "money", amount = 777 })
			who.admin({ op = "level", level = 950 })
			was = have(who)
			r = who.admin({ op = "gateEnd", how = "won" })
			wait(20)
			local now = have(who)
			grew(was, now, "the Gate is won and settled: all of it stands")
			check(now.money >= was.money, "and the money", was.money .. " -> " .. now.money)
			who = back(who)
			local after = have(who)
			check(after.money >= now.money, "  nor is any of it gone after coming back", now.money .. " -> " .. after.money)
			grew(now, after, "and after coming back")
			R.leave(who)
		end)
		way("years", function(who)
			give(who, cat)
			local was = have(who)
			for _ = 1, 6 do
				who.data.life.pending, who.data.life.queue = nil, {}
				local r = who.call("ageUp", {})
				check(r.ok, "a year goes by", r.error)
			end
			grew(was, have(who), "six years later: still the Monarch, with everything")
			who = back(who)
			grew(was, have(who), "and after coming back")
			R.leave(who)
		end)
		way("a child", function(who)
			assert(who.call("newLife", { confirm = true, first = "Kit" }).ok, "no child")
			check(who.data.life.age < 12, "a child", who.data.life.age)
			for _, g in { { op = "rank", rank = 6 }, { op = "class", id = "mage" }, { op = "level", level = 700 } } do
				local r = who.admin(g)
				check(r.ok, "  given to a child: " .. g.op, r.error)
			end
			local was = have(who)
			check(was.page_rank == 6 and was.page_class == "mage", "an S-rank Mage of a few years", tostring(was.page_rank) .. " " .. tostring(was.page_class))
			for _ = 1, 16 do
				who.data.life.pending, who.data.life.queue = nil, {}
				who.call("ageUp", {})
			end
			check(who.data.life.age >= 14, "grown past twelve", who.data.life.age)
			who = back(who)
			grew(was, have(who), "Rank Day came and went: still an S-rank Mage")
			R.leave(who)
		end)
		way("another life", function(who)
			give(who, cat)
			local was = have(who)
			local r = who.call("newLife", { confirm = true, first = "Ben" })
			check(r.ok and who.data.life.first == "Ben", "a second life begins", r.error)
			local ben = who.data.life.id
			who = back(who)
			check(who.data.life.id == ben, "left from it: that life is still the one they live", who.data.life.first)
			check(who.data.hlProg == nil or (who.data.hlProg.xp or 0) < 1000, "and it has no Monarch's record", who.data.hlProg and who.data.hlProg.xp)
			local r2 = who.admin({ op = "restore" })
			check(not r2.ok and who.data.life.id == ben, "there is nothing to put back in it", r2.toast)
			who.admin({ op = "money", amount = 50 })
			who.call("characterSlots", { slot = 1 })
			check(who.data.life.first == "Ann", "back to the first one")
			same(was, have(who), "everything given to it is there")
			who.call("characterSlots", { slot = 2 })
			r2 = who.admin({ op = "restore" })
			check(r2.ok and who.data.life.id == ben, "put my life back gives this life back, not the other", r2.error)
			who = back(who)
			who.call("characterSlots", { slot = 1 })
			same(was, have(who), "and the first is still whole")
			R.leave(who)
		end)
		way("a death", function(who)
			give(who, cat)
			local was = have(who)
			check(who.admin({ op = "kill" }).ok and not who.data.life.alive, "the life ends")
			local r = who.call("newLife", { confirm = true, first = "Cid" })
			check(r.ok, "another begins", r.error)
			who = back(who)
			check(who.data.life.first == "Cid" and who.data.lunacy >= was.lunacy and who.data.glow >= was.glow and who.data.rolls >= was.rolls and #who.data.lanterns > 0, "what the account was given outlives it", who.data.life.first .. " " .. who.data.lunacy)
			R.leave(who)
		end)
		way("put back", function(who)
			local before = have(who)
			give(who, cat)
			check(who.admin({ op = "restore" }).ok, "put my life back, pressed")
			same(before, have(who), "it is as it was")
			who.admin({ op = "money", amount = 1234 })
			local was = have(who)
			who = back(who)
			same(was, have(who), "and what is given after that stays")
			R.leave(who)
		end)
		way("moved", function(who)
			give(who, cat)
			local was = have(who)
			local ok, why = R.S.letGo(who.player)
			check(ok, "let go for another server", why)
			local rec = R.saved(who.id)
			check(rec.MetaData.ActiveSession == nil, "its lock is open")
			same(have({}, was and who.data), have({}, rec.Data), "what the other server will find is all of it")
			R.S.openSession(who.player, who.session)
			R.S.moving[who.player] = nil -- (as server/FriendServers does then)
			who.data = who.session.profile.Data
			same(was, have(who), "the move failed: opened again, all of it")
			R.leave(who)
		end)
		way("gone without a word", function(who)
			wait(3)
			give(who, cat)
			local was = have({}, who.data)
			wait(12)
			local rec = R.saved(who.id)
			same(was, have({}, rec.Data), "twelve seconds later it is in the store, with nobody leaving (the server could die now)")
			-- (one press a second for half a minute: not a save for each)
			local w0 = rec.MetaData.LastUpdate
			for _ = 1, 20 do
				who.admin({ op = "money", amount = 1 })
				wait(1)
			end
			wait(10)
			rec = R.saved(who.id)
			check(rec.Data.life.money == who.data.life.money and rec.MetaData.LastUpdate > w0, "twenty presses later too", rec.Data.life.money)
			R.leave(who)
		end)
		while open > 0 do
			wait(0.2)
		end
		-- the stores are down (for everybody: on its own)
		way("down", function(who)
			R.down = true
			give(who, cat)
			local was = have({}, who.data)
			wait(25)
			check(R.saved(who.id).Data.life.money ~= was.money, "the stores are down: nothing lands")
			R.down = false
			wait(60)
			same(was, have({}, R.saved(who.id).Data), "they answer again: it was tried until it landed")
			who.admin({ op = "money", amount = 99 })
			was = have({}, who.data)
			R.down = true
			R.h.removePlayer(who.player)
			wait(40)
			R.down = false
			wait(30)
			local rec = R.saved(who.id)
			check(rec.MetaData.ActiveSession == nil, "left while they were down: let go once they answer")
			same(was, have({}, rec.Data), "with everything in it")
		end)
		while open > 0 do
			wait(0.2)
		end
	end)
	finish(R, err)
end

-- ═════ the server is closed (Studio's Stop) ═════ each on a server of its own, and a fresh one after it
local function closing(how: string)
	local R = Saves.boot({})
	local out: any = {}
	local err = Saves.run(R, function()
		local wait = R.h.vtask.wait
		wait(1)
		local who = R.join(5001)
		grown(R, who)
		local cat = who.call("adminState", { known = false }).admin.catalog
		who.call("hwWalk", { on = true })
		wait(1)
		give(who, cat)
		if how == "gate" then
			check(who.admin({ op = "gateIn", kind = "raid", rank = 3 }).ok, "in a Gate")
			wait(1)
			check(who.admin({ op = "money", amount = 777 }).ok, "and money inside it")
		end
		out.was = have(who)
		if how == "players" then
			R.h.removePlayer(who.player)
			check(R.close(), "the players go, then the server closes, in time")
		else
			check(R.close(), "the server closes, in time")
			R.h.removePlayer(who.player)
		end
		wait(1)
	end)
	finish(R, err)
	out.cloud = R.cloud
	print("CLOUD " .. serde.encode("json", out))
end
local function fresh()
	local got = serde.decode("json", stdio.readToEnd())
	local R = Saves.boot({ cloud = got.cloud, job = "job-2" })
	local err = Saves.run(R, function()
		R.h.vtask.wait(1)
		local t0 = R.h.now()
		local who = R.join(5001)
		check(who ~= nil and R.h.now() - t0 < 6, "a new server opens the save at once", R.h.now() - t0)
		same(got.was, have(who), "with everything in it")
		who.call("hwWalk", { on = true })
		R.h.vtask.wait(3)
		same(got.was, have(who), "and after walking the city")
	end)
	finish(R, err)
end

-- ═════ studio ═════
local function studio(published: boolean)
	local R = Saves.boot({ access = false, published = published })
	local err = Saves.run(R, function()
		R.h.vtask.wait(1)
		local who = R.join(5001)
		local why = if published then "switch" else "publish"
		check(who.hello.notSaved == why, "the server says it isn't saving, and why: " .. why, who.hello.notSaved)
		grown(R, who)
		local r = who.admin({ op = "money", amount = 5 })
		check(r.ok and r.admin.notSaved == why, "and the mod menu knows after a press", r.admin and r.admin.notSaved)
		check(next(R.cloud) == nil, "and nothing was written")
		local Notice = R.h.require(R.h.clientRoot.UI.SaveNotice)
		local gui = Notice.show(R.h.gui, who.hello.notSaved)
		R.h.vtask.wait(0.5)
		local text = {}
		for _, d in R.h.realPlayerGui:GetDescendants() do
			if d:IsA("TextLabel") then
				table.insert(text, d.Text)
			end
		end
		local all = table.concat(text, " | ")
		check(gui ~= nil and string.find(all, "NOTHING IS BEING SAVED", 1, true) ~= nil and string.find(all, "Enable Studio Access to API Services", 1, true) ~= nil, "the card is on the screen, with what to do", all)
		check((string.find(all, "Publish to Roblox", 1, true) ~= nil) == not published, "publishing is asked for only where it's missing")
		check(Notice.show(R.h.gui, why) == nil, "once a visit")
	end)
	finish(R, err)
end

if only == "rows" or only == "rows1" or only == "rows2" then
	rows(tonumber(string.sub(only, 5)))
elseif only == "ways" then
	ways()
elseif only == "fresh" then
	fresh()
elseif only == "studio" or only == "unpublished" then
	studio(only == "studio")
elseif only and string.sub(only, 1, 5) == "close" then
	closing(string.sub(only, 7))
else
	-- (each on a server of its own: two at a time)
	local task = require("@lune/task")
	local bad, todo, waiting = false, { "rows1", "rows2", "ways", "close-", "close-players", "close-gate", "studio", "unpublished" }, 2
	local function run(name: string, input: string?): string
		local r = process.exec("lune", { "run", "tests/mod_saves_check", name }, { stdin = input })
		local said = string.gsub(r.stdout, "\nCLOUD [^\n]*", "")
		print("== " .. name .. "\n" .. said .. (if r.ok then "" else r.stderr))
		bad = bad or not r.ok
		return r.stdout
	end
	for _ = 1, 2 do
		task.spawn(function()
			while #todo > 0 do
				local name = table.remove(todo, 1) :: string
				local cloud = string.match(run(name), "\nCLOUD ([^\n]*)")
				if cloud then
					run("fresh", cloud)
				elseif string.sub(name, 1, 5) == "close" then
					bad = true
				end
			end
			waiting -= 1
		end)
	end
	while waiting > 0 do
		task.wait(0.2)
	end
	print(if bad then "mod_saves_check: FAILED" else "mod_saves_check: all of it passed")
	process.exit(if bad then 1 else 0)
end
print(string.format("\nmod_saves_check: %d passed, %d failed", passes, fails))
process.exit(if fails == 0 then 0 else 1)
