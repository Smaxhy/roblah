--[[
	THE LEVELER'S OWN PROGRESSION (Hunter/Leveler, server/HunterLive/Leveler; docs/LEVELER.md part A), on the live server.
	  1. the data: every task, deed and wall is counted by something, says it in short words and can be dealt to everybody
	  2. what things are worth: the same foe and the same Gate, for a Leveler and for another Hunter; the feats
	  3. today's three: dealt by class and by what yesterday was; counted from real Gates; the chosen one pays half again
	  4. walls: the level stands still, half of the rest waits, one deed brings it down
	  5. stats: a point a level, the limit goes with the walls, every stat says where it came from
	  6. a life that was a Leveler before this loses nothing; a broken save is made whole; others notice nothing
	  7. the strength: about 15 to 25% over others at level 300, clearly more at 700, not before level 50
	Run: lune run tests/leveler_path_check [part]
]]
local process = require("@lune/process")
local Rig = require("./scaling_rig")
local rig = Rig.new({ cframe = true })
local env = rig.env
local G = require("./leveler_rig").new(rig)
local Lev = env.Loader.require(env.shared.Hunter.Leveler)
local P = rig.P
local At = env.Loader.require(env.shared.Hunter.Attributes)
local player, session = rig.player, rig.session
local S = env.S
local Lv, Prog, PW = S.HunterLive.leveler, S.HunterLive.progress, S.HunterLive.power
local only = tonumber(process.args[1] or "")
local failed = 0
local function check(ok: any, name: string, extra: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. name .. (if not ok and extra ~= nil then " (" .. tostring(extra) .. ")" else ""))
	if not ok then
		failed += 1
	end
end
local function part(n: number): boolean
	return only == nil or only == n
end
local function data(): any
	return session.profile.Data
end
local function be(class: string, rank: number, level: number, lev: boolean?, up: number?): any
	G.D.abandon(G.D.of(player) or { done = true, players = {} })
	local life = rig.dress({ class = class, rank = rank, kind = "typical", level = level, up = up })
	life.flags.leveler = if lev == false then nil else true
	data().hlProg.lev = nil
	if data().hlProg.stats then
		data().hlProg.stats.gates = 20
	end
	PW.sync(session)
	G.tick(0.6)
	return life
end
local function st(): any
	return Prog.stateOf(session)
end
local function level(): number
	return (P.levelOf(st().xp))
end
local CLASSES = { "fighter", "mage", "assassin", "tanker", "ranger", "healer" }
check(Lv ~= nil and Lv.view ~= nil, "it stands on the live server")

if part(1) then
	print("1. the data")
	local ON = { gate = true, boss = true, hall = true, foe = true, string = true, slip = true, turn = true, guard = true, mend = true, help = true, held = true }
	local WANT = { gap = true, alone = true, dry = true, clean = true, low = true, high = true, early = true, still = true, unhurt = true, kind = true, beneath = true, noneDown = true, bare = true, move = true, behind = true, far = true, elite = true, company = true }
	local names, bad = {}, {}
	local function look(t: any, words: string)
		if not ON[t.on] then
			table.insert(bad, t.id .. " on " .. tostring(t.on))
		end
		for k in t.want or {} do
			if not WANT[k] then
				table.insert(bad, t.id .. " wants " .. k)
			end
		end
		if #words > 92 or string.find(words, "%%d") then
			table.insert(bad, t.id .. " says too much: " .. words)
		end
	end
	for _, t in Lev.DAY do
		for r = 1, 6 do
			look(t, Lev.say(t, t.need[r]))
		end
		check(names[t.name] == nil and #t.name <= 30, "a name of its own: " .. t.name)
		names[t.name] = true
	end
	for _, t in Lev.WEEK do
		look(t, t.say)
	end
	for _, t in Lev.STAND do
		look(t, t.say)
		check(#t.need == 3 and t.need[1] < t.need[2] and t.need[2] < t.need[3], t.name .. ": three steps")
	end
	local last = 0
	for n, w in Lev.WALLS do
		check(w.at > last and #w.deeds == 2, "a wall at " .. w.at .. ", two ways through it")
		last = w.at
		for _, d in w.deeds do
			look(d, d.say)
		end
	end
	check(#bad == 0, "everything that is asked is counted, in short words", table.concat(bad, "; "))
	check(Lev.wallsOf(true) == Lev.wallsOf(false) + 2, "an heir has two walls more")
	-- dealt: three different ones, for every class and rank, a whole month of days
	local broken, same, seen = 0, 0, {}
	for _, class in { "fighter", "mage", "assassin", "tanker", "ranger", "healer", "none" } do
		for r = 1, 6 do
			local was = nil
			for day = 1, 30 do
				local list = Lev.deal(day * 7919 + r * 17, { class = class, rank = r, was = was })
				local ids, mine = {}, {}
				for _, t in list do
					ids[t.id] = true
					table.insert(mine, t.id)
					seen[t.id] = true
					local d = Lev.taskById[t.id]
					if d.class and d.class ~= class then
						broken += 1
					end
				end
				local n = 0
				for _ in ids do
					n += 1
				end
				if n ~= 3 then
					broken += 1
				end
				for _, id in was and was.tasks or {} do
					same += if ids[id] then 1 else 0
				end
				was = { day = day, tasks = mine, gates = day % 4, alone = day % 3, potions = day % 5, fell = 0 }
			end
		end
	end
	local all = 0
	for _ in seen do
		all += 1
	end
	check(broken == 0, "three different tasks every day, for every class and rank, never another class's", broken)
	check(same == 0, "never yesterday's again", same)
	check(all == #Lev.DAY, "every one of them comes up", all .. " of " .. #Lev.DAY)
	local a, b = Lev.deal(5, { class = "mage", rank = 3 }), Lev.deal(5, { class = "mage", rank = 3 })
	check(a[1].id == b[1].id and a[2].id == b[2].id and a[3].id == b[3].id, "the same three all day")
	local with, n = 0, 400
	for i = 1, n do
		for _, t in Lev.deal(i * 31, { class = "mage", rank = 4, was = { day = 1, gates = 3, alone = 3, tasks = {} } }) do
			with += if t.id == "d_with" then 1 else 0
		end
	end
	check(with / n > 0.3, "who was always alone yesterday is often asked to bring somebody", with / n)
end

if part(2) then
	print("2. what things are worth")
	local function xpOf(lev: boolean, own: number, foe: number, what: string): number
		be("fighter", own, 30, lev)
		local was = st().xp
		local m = { rank = foe, gateRank = foe, boss = what == "boss" or nil, elite = what == "elite" and "armored" or nil, hum = { MaxHealth = 10 } }
		Prog.kill(m, data().life)
		return st().xp - was
	end
	xpOf(false, 3, 3, "boss") -- (whatever a first thing of its kind pays, it has paid)
	for _, r in { { 5, 1, 0.1 }, { 3, 2, 0.25 }, { 4, 4, 0.6 }, { 3, 4, 1.5 }, { 3, 5, 2.25 }, { 2, 6, 3 } } do
		local other, mine = xpOf(false, r[1], r[2], "boss"), xpOf(true, r[1], r[2], "boss")
		check(math.abs(mine / other - r[3]) < 0.06, string.format("a boss %d ranks %s: %.2f of what another Hunter gets", math.abs(r[2] - r[1]), if r[2] >= r[1] then "over" else "under", r[3]), mine / other)
	end
	check(Lev.gap(6, 6, 1) == 1 and Lev.gap(6, 6, 3) == 3 and Lev.gap(3, 6, 0) == 3 and Lev.gap(6, 1, 0) == -5, "a mark above S counts as a rank")
	-- a whole Gate, the same one: careless, and well played
	local by: any = {}
	local note0 = G.D.noteXp
	G.D.noteXp = function(who: any, gain: number, why: string, ...: any)
		by[why] = (by[why] or 0) + gain
		return note0(who, gain, why, ...)
	end
	local grant0, hear = Prog.grant, nil :: any
	Prog.grant = function(p: any, se: any, n: number, why: string, extra: any, ...: any)
		if hear and why == "feat" and extra then
			hear(extra.feats)
		end
		return grant0(p, se, n, why, extra, ...)
	end
	local function gate(lev: boolean, o: any): (number, any)
		by, hear = {}, o.feats
		be("fighter", 4, 60, lev)
		if lev then
			st().lev = Lev.begin(60)
			st().lev.tasks = { day = math.floor(os.time() / 86400), list = {} }
			st().lev.week = { week = math.floor((math.floor(os.time() / 86400) + 3) / 7), id = "k_dry", have = 0, done = true }
		end
		local was = st().xp
		local inst = G.into({ rank = o.rank or 4 })
		G.play(inst, o)
		local got = st().xp - was
		check(inst.done and inst.outcome ~= "lost", "(a Gate played to its end)", tostring(inst.outcome))
		G.out()
		local words = {}
		for k, v in by do
			table.insert(words, k .. " " .. math.floor(v))
		end
		print("        " .. table.concat(words, ", "))
		-- (what this very Gate would have paid somebody else: no two Gates have the same foes in them)
		local whole = ((by.kill or 0) + (by.boss or 0) + (by.gate or 0)) / (if lev then Lev.worth((o.rank or 4) - 4) else 1)
		return got / math.max(1, whole), inst
	end
	local function mean(n: number, lev: boolean, o: any): number
		local sum = 0
		for i = 1, n do
			G.D.salt = 11 + 37 * i -- (the same Gates every time the check runs)
			sum += (gate(lev, o))
		end
		return sum / n
	end
	-- careless: struck in every hall, far over the boss's time, one of its blows taken, a potion drunk
	local most = 0
	local careless = mean(3, true, { secs = 500, hall = function()
		G.struck(1)
	end, boss = function(m)
		PW.traits.struck(player, data().life, m, 5) -- (one blow of the boss got through)
		player.Character:FindFirstChildOfClass("Humanoid").Health *= 0.5
		G.D.potion(player)
	end, feats = function(list: any)
		for _, f in list do
			if f.id ~= "alone" and f.id ~= "dry" then
				most += 1
			end
		end
	end })
	local well = mean(3, true, { secs = 20, hall = function(_, n)
		if n % 2 == 0 then
			G.struck(1)
		end
	end })
	local under = mean(1, true, { secs = 20, rank = 2, hall = function()
		G.struck(1)
	end })
	local above = mean(1, true, { secs = 20, rank = 5 })
	print(string.format("        of what a Gate pays another B-rank: a careless Leveler %.2f, one who played it well %.2f; in a D-rank Gate %.2f, in an A-rank one alone and unhurt %.2f", careless, well, under, above))
	-- (the same rank pays 0.6; alone is a fifth of it more, no potion a tenth, and nothing else is there to get)
	check(careless < 0.6 * (1 + 0.2 + 0.1) + 0.02, "a careless Leveler gets clearly less than another Hunter: 0.8 of it at the very most", careless)
	check(most == 0, "and no feat but having gone alone", most)
	check(well > 0.85 and well < 1.3, "one who played it well about the same, or somewhat more", well)
	check(under < careless * 0.35, "an easy Gate is hardly worth going to", under)
	check(above > 2, "a harder one, played well, is worth more than two", above)
	local f = { gap = 1, clean = 9, bossSecs = 10, par = 50, bossHits = 0, hit = 0, halls = 4, potions = 0, alone = true, low = 0.1 }
	local list, share = Lev.feats(f)
	check(#list == 7 and share <= 1.5 + 0.001, "everything at once is worth one and a half times the Gate at most", share)
end

if part(3) then
	print("3. today's three")
	be("fighter", 3, 40, true)
	local lev = Lv.day(player, session)
	check(lev and lev.tasks and #lev.tasks.list == 3 and lev.week ~= nil, "three for today, one for the week")
	local names = {}
	for _, t in lev.tasks.list do
		table.insert(names, Lev.taskById[t.id].name .. " " .. t.need)
	end
	print("        " .. table.concat(names, ", "))
	-- every task, done for real
	local function set(ids: { string }, needs: { number }?)
		lev = Lv.day(player, session)
		lev.tasks = { day = math.floor(os.time() / 86400), list = {} }
		for i, id in ids do
			table.insert(lev.tasks.list, { id = id, need = if needs then needs[i] else Lev.taskById[id].need[3], have = 0 })
		end
		lev.week = { week = math.floor((math.floor(os.time() / 86400) + 3) / 7), id = "k_bosses", have = 0 }
	end
	local function have(id: string): number
		for _, t in Lv.day(player, session).tasks.list do
			if t.id == id then
				return t.have
			end
		end
		return -1
	end
	set({ "d_halls", "d_alone", "d_dry" })
	local r = S.handlers.hwLevelerPick(player, session, { id = "d_alone" })
	check(r.ok and r.lev.tasks[2].picked and r.lev.tasks[2].xp > r.lev.tasks[1].xp, "one is chosen: it pays half again as much")
	check(not S.handlers.hwLevelerPick(player, session, { id = "d_string" }).ok and not S.handlers.hwLevelerPick(player, session, 7).ok, "only one of today's can be")
	local mark = #env.serverLog.one
	local over = st().lev.over
	G.play(G.into({ rank = 3 }), { secs = 20 })
	check(have("d_alone") == 1 and have("d_dry") == 1, "a Gate alone and with no potion: both are done", have("d_alone") .. " " .. have("d_dry"))
	check(have("d_halls") >= 2, "halls without being hit are counted", have("d_halls"))
	check(Lv.day(player, session).week.have == 1, "and the boss for the week's", Lv.day(player, session).week.have)
	check(st().lev.over > over, "what was hard is on their Overcome line", st().lev.over - over)
	G.tick(2)
	local notes = 0
	for i = mark + 1, #env.serverLog.one do
		local d = env.serverLog.one[i].data
		notes += if type(d) == "table" and d.levNote then 1 else 0
	end
	check(notes >= 1 and notes <= 2, "one short notice for all of it", notes)
	check(not S.handlers.hwLevelerPick(player, session, { id = "d_halls" }).ok, "the day's choice is done: no second one")
	G.out()
	-- with a potion, and struck
	set({ "d_halls", "d_alone", "d_dry" })
	G.play(G.into({ rank = 3 }), { secs = 400, hall = function()
		G.struck(1)
	end, boss = function()
		local h = player.Character:FindFirstChildOfClass("Humanoid")
		h.Health = h.MaxHealth * 0.4
		G.D.potion(player)
	end })
	check(have("d_dry") == 0 and have("d_halls") == 0 and have("d_alone") == 1, "hit in every hall and with a potion: neither counts", have("d_dry") .. " " .. have("d_halls"))
	G.out()
	-- what a body does
	set({ "d_slip", "d_turn", "d_help" })
	local life = data().life
	PW.traits.slipped(player, life)
	PW.traits.parried(player, life)
	Prog.help(player, session)
	env.flush()
	check(have("d_slip") == 1 and have("d_turn") == 1 and have("d_help") == 1, "a dodge at the last moment, a blow turned, somebody helped", have("d_slip") .. " " .. have("d_turn") .. " " .. have("d_help"))
	-- an easy Gate brings nothing of it
	set({ "d_halls", "d_alone", "d_early" })
	G.play(G.into({ rank = 1 }), { secs = 5 })
	check(have("d_halls") == 0 and have("d_alone") == 0 and have("d_early") == 0, "a Gate under their rank counts for none of them")
	G.out()
	-- one above, and the fights behind and from far away
	set({ "d_above", "d_over", "d_elite" })
	G.play(G.into({ rank = 4 }), { secs = 20 })
	check(have("d_above") == 1 and have("d_over") > 3, "a Gate above their rank, and everything that fell in it", have("d_above") .. " " .. have("d_over"))
	G.out()
	-- tomorrow
	local was = Lv.clock
	local now = os.time()
	Lv.clock = function()
		return now + 86400
	end
	local ids = {}
	for _, t in lev.tasks.list do
		ids[t.id] = true
	end
	local next_ = Lv.day(player, session)
	local again = 0
	for _, t in next_.tasks.list do
		again += if ids[t.id] then 1 else 0
	end
	check(next_.was and next_.was.gates >= 3 and again == 0 and next_.now.gates == 0, "tomorrow: three others, and it knows what today was like", next_.was and next_.was.gates)
	Lv.clock = was
	-- who isn't the Leveler
	be("fighter", 3, 40, false)
	G.play(G.into({ rank = 3 }), { secs = 20 })
	check(st().lev == nil and Lv.view(session) == nil and not S.handlers.hwLeveler(player, session).ok, "another Hunter has none of this")
	G.out()
end

if part(4) then
	print("4. walls")
	be("fighter", 3, 49, true)
	check(Lv.of(session).walls == 0 and Prog.leveler.stands(session) == nil, "level 49: the wall is ahead")
	Prog.grant(player, session, 1e6, "task")
	local cap = P.totalFor(51) - 1
	check(level() == 50 and st().xp == cap, "a million XP: it stops at 50", level())
	local held = st().lev.held
	check(held > 0 and held <= P.xpFor(51) + P.xpFor(52) + P.xpFor(53), "part of it waits behind the wall", held)
	check(Prog.leveler.stands(session).at == 50, "they stand at it")
	Prog.grant(player, session, 500, "task")
	check(level() == 50, "and nothing else gets through")
	local goal = Lv.goal(session)
	check(goal and goal.wall and string.find(goal.text, "The First No"), "the goal strip says it", goal and goal.text)
	local total0, cap0 = PW.allow(session)
	G.play(G.into({ rank = 3 }), { secs = 300, hall = function()
		G.struck(1)
	end, boss = function()
		local h = player.Character:FindFirstChildOfClass("Humanoid")
		h.Health = h.MaxHealth * 0.4
		G.D.potion(player)
	end })
	check(Lv.of(session).walls == 0, "a Gate of their rank with a potion: it still stands")
	G.out()
	G.play(G.into({ rank = 4 }), { secs = 300 })
	check(Lv.of(session).walls == 1 and level() > 50, "a Gate one rank above: it is down, and what waited is theirs", level())
	local total1, cap1 = PW.allow(session)
	check(total1 > total0 and cap1 == cap0 + Lev.WALL_ROOM, "points, and more room for each stat", total1 - total0)
	G.out()
	-- the streak
	local w5 = Lev.WALLS[5].deeds[1]
	be("fighter", 3, 449, true)
	st().lev = Lev.begin(449)
	Lv.did(player, session, "gate", { gap = 1, potions = 0, alone = false })
	Lv.did(player, session, "gate", { gap = 1, potions = 0, alone = false })
	check(st().lev.wall[w5.id] == 2, "two in a row with no potion")
	Lv.did(player, session, "gate", { gap = 0, potions = 2, alone = false })
	check(st().lev.wall[w5.id] == 2, "a Gate that isn't above their rank says nothing either way")
	Lv.did(player, session, "gate", { gap = 1, potions = 1, alone = false })
	check(st().lev.wall[w5.id] == nil, "one potion, and it begins again")
	-- every wall, one after the other, by either deed
	local function good(d: any): any
		local f = { gap = 0, potions = 0, hit = 0, clean = 9, alone = true, low = 0.1, bossSecs = 1, par = 9, bossHits = 0, kind = "red", beneath = true, noneDown = true }
		for k, v in d.want do
			if k == "gap" then
				f.gap = v
			elseif k == "high" then
				f.low = 1
			end
		end
		return f
	end
	for way = 1, 2 do
		be("fighter", 6, 40, true)
		for n = 1, Lev.ORDINARY do
			local wall = Lev.WALLS[n]
			st().xp = P.totalFor(wall.at)
			local d = wall.deeds[way]
			for _ = 1, d.need do
				Lv.did(player, session, d.on, good(d))
			end
			check(Lv.of(session).walls == n, string.format("the wall at %d, by its %s way: %s", wall.at, if way == 1 then "first" else "second", d.say), Lv.of(session).walls)
		end
		check(Lev.nextWall(st().lev, false) == nil and Prog.leveler.stands(session) == nil, "no wall is left")
	end
	Prog.grant(player, session, 1e9, "task")
	check(level() == P.MAX_LEVEL, "and the level goes on to the end", level())
end

if part(5) then
	print("5. stats")
	for l = 1, 1000, 37 do
		if Lev.points(l + 1, { walls = 0 }) < Lev.points(l, { walls = 0 }) + 1 or Lev.points(l, { walls = 0 }) < At.points(l) then
			check(false, "a point with every level, never fewer than others have", l)
		end
	end
	check(true, "a point with every level")
	check(Lev.cap(130, { walls = 0 }) == 130 and Lev.cap(130, { walls = 2 }) == 210 and Lev.cap(130, { walls = 4 }) >= 1000, "the limit goes with the walls")
	local last = -1
	for n = 0, 1000, 10 do
		local f = Lev.felt(n, 130)
		if f < last or f > n + 1e-9 then
			check(false, "a point more is never worth less than nothing", n)
		end
		last = f
	end
	check(Lev.felt(50, 130) == 50 and Lev.felt(1000, 130) < 180, "all of a point at first, less and less later", Lev.felt(1000, 130))
	be("mage", 6, 320, true)
	local r = S.handlers.hwBuildSpend(player, session, { stat = "intelligence", n = 50 })
	check(r.ok, "they spend them where everybody does", r.error)
	for _ = 1, 4 do
		S.handlers.hwBuildSpend(player, session, { stat = "intelligence", n = 50 })
	end
	check((st().pts[P.classKey("mage")].intelligence or 0) > 130, "past what others can", st().pts[P.classKey("mage")].intelligence)
	local v = S.handlers.hwLeveler(player, session).lev
	local int = nil
	for _, s in v.stats do
		int = if s.id == "intelligence" then s else int
	end
	check(int and math.abs(int.life + int.worn + int.felt - int.value) <= 1 and int.put > int.felt, "the page says where a stat came from", int and (int.life .. " + " .. int.worn .. " + " .. int.felt .. " = " .. int.value))
	check(#v.how == 4 and #v.tasks == 3 and v.week and v.wall and #v.stand == 6 and #v.won >= 1, "the page is never empty")
	check(v.level == 320 and v.walls == 4 and v.wall.at == 450, "level 320, four walls down, the next at 450", v.walls)
	S.handlers.hwBuildReset(player, session)
	be("mage", 6, 320, false)
	for _ = 1, 5 do
		S.handlers.hwBuildSpend(player, session, { stat = "intelligence", n = 50 })
	end
	check((st().pts[P.classKey("mage")].intelligence or 0) <= 130, "another Hunter stops where they always did")
end

if part(6) then
	print("6. lives that were Levelers before this")
	for _, l in { 3, 49, 50, 51, 199, 430, 777, 1000 } do
		be("fighter", 6, l, true)
		local xp, was = st().xp, At.points(l)
		local lev = Lv.of(session)
		local total = PW.allow(session)
		local want = 0
		for _, w in Lev.WALLS do
			want += if not w.heir and w.at < l then 1 else 0
		end
		check(lev.walls == want and st().xp == xp and total >= was and level() == l, string.format("level %d: %d walls behind them, %d points where others have %d, not one level lost", l, lev.walls, total, was))
	end
	be("fighter", 6, 430, true)
	Lv.of(session)
	Prog.grant(player, session, 5000, "task")
	check(st().xp > P.totalFor(430), "and the level goes on from there")
	-- (saved and read again)
	local serde = require("@lune/serde")
	Lv.day(player, session)
	local copy = serde.decode("json", serde.encode("json", P.clean(data().hlProg)))
	local back = P.clean(copy)
	check(back.lev and back.lev.walls == st().lev.walls and back.lev.over == st().lev.over and #back.lev.tasks.list == 3 and back.lev.week.id == st().lev.week.id, "it comes back from a save as it was")
	local odd = Lev.clean({ walls = 99, over = -5, held = 0 / 0, wall = { w1a = 50, zz = 2 }, won = { clean = "x" }, tasks = { day = 1, list = { { id = "nope" }, { id = "d_dry", need = -2, have = 1e9 }, 7 } }, week = { id = "x" }, stand = { s_dry = 9 } })
	check(odd.walls == #Lev.WALLS and odd.over == 0 and odd.held == 0 and odd.wall.w1a == 1 and odd.wall.zz == nil and #odd.tasks.list == 1 and odd.week == nil and odd.stand.s_dry == 3, "a broken one is made whole")
	check(P.clean({ xp = 5 }).lev == nil, "nobody else has one")
	-- (the mod menu, or an old life, sets a level: what lies under it is behind them)
	be("fighter", 6, 30, true)
	Lv.of(session)
	st().xp = P.totalFor(320)
	check(Lv.of(session).walls == 4, "a level given by hand brings its walls with it", Lv.of(session).walls)
end

if part(7) then
	print("7. how strong")
	local function strength(class: string, rank: number, up: number, l: number): (number, number)
		be(class, rank, l, false, up)
		local a, hp = PW.lead(session, rank), PW.health(session)
		be(class, rank, l, true, up)
		st().lev = Lev.begin(l)
		st().lev.over = Lev.usual(l)
		local total, cap = PW.allow(session)
		local m = math.min(cap, math.floor(total * 0.6))
		local n = math.min(cap, math.floor((total - m) * 0.6))
		st().pts = { [P.classKey(class)] = { [Rig.MAIN[class]] = m, [Rig.SECOND[class]] = n } }
		local own = st().pts[P.classKey(class)]
		own.luck = math.min(cap, total - m - n)
		PW.sync(session)
		return PW.lead(session, rank) / a, PW.health(session) / hp
	end
	local rows = { { 1, 0, 8, 0.9, 1.05 }, { 2, 0, 20, 0.9, 1.05 }, { 3, 0, 40, 0.9, 1.08 }, { 4, 0, 130, 1, 1.18 }, { 5, 0, 230, 1.05, 1.24 }, { 6, 0, 300, 1.1, 1.27 }, { 6, 2, 500, 1.12, 1.35 }, { 6, 3, 700, 1.22, 1.5 }, { 6, 3, 1000, 1.3, 1.7 } }
	for _, r in rows do
		local d, h, line = 0, 0, ""
		for _, class in CLASSES do
			local x, y = strength(class, r[1], r[2], r[3])
			d += x / 6
			h += y / 6
			line ..= string.format(" %.2f", x)
		end
		check(d >= r[4] and d <= r[5], string.format("level %d at %s%s: %.2f of another Hunter's blows, %.2f of their Health (%s )", r[3], Rig.LETTER[r[1]], string.rep("+", r[2]), d, h, line), d)
	end
	check(Lev.own(1e7) < 1.3, "Overcome bends for ever", Lev.own(1e7))
end

print(if failed == 0 then "\nA Leveler grows by what was hard, and by nothing else." else "\n" .. failed .. " FAILED")
process.exit(if failed == 0 then 0 else 1)
