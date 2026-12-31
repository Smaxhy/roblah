--[[
	THE ONE THAT GOT AWAY (Games/BitLeveling/GotAway*, server/HunterLive/GotAway*): every one of the twelve, every
	meeting, on the real server.
		lune run tests/got_away_check            about a minute
		lune run tests/got_away_check rules      only who, when and what a save keeps (no Gate: seconds)
	1  twelve, each with its own words, moves and body; dealt by life, never one of the last lives'; old saves
	2  it never spams: a whole career of Gates, and how many had something of it
	3  all twelve at each of the four meetings: it comes, does its moves (every blow marked, long enough to be
	   seen, none near 100,000), changes twice at its den, and goes the way it should
	4  the third Gate, really fought: held to the end; and by somebody who only stands there (nobody dies)
	5  the signs, then the strike; a Gate that gives a move has nothing of it
	6  its card, the chase: in time, too late, with help, the trade; whoever is lost is lost, whoever is saved remembers
	7  its den: each of the three ends, what it pays, the title and the page; and a Hunter who falls there
	8  a friend in the Gate: it is still there for one life, and only that one keeps anything
]]
local process = require("@lune/process")
local R = require("./got_away_rig").new({ players = 2 })
local env, S, sim, D, G, GA, HW = R.env, R.S, R.sim, R.D, R.G, R.GA, R.HW
local player, session = R.player, R.session
local started = os.clock()
local fails = 0
local function check(ok: any, msg: string, more: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and more and more ~= "" then ": " .. tostring(more) else ""))
	fails += if ok then 0 else 1
end
local LIST = GA.LIST
local STAGES = { "e", "d", "c", "b" }

print("1  who it is")
do
	local bad, seen = {}, { name = {}, kind = {}, title = {}, dodge = {} }
	for _, w in LIST do
		for k in seen do
			local v = if k == "dodge" then w.dodge.id or w.name else w[k]
			if v == nil or (k ~= "dodge" and seen[k][v]) then
				table.insert(bad, w.id .. "'s " .. k)
			end
			seen[k][v] = true
		end
		for _, k in { "watch", "tip", "come", "dodge", "guard", "take", "go", "hurt", "away", "sign", "flag", "strike", "den", "two", "three", "down" } do
			if type(w.see[k]) ~= "string" or #w.see[k] < 4 then
				table.insert(bad, w.id .. " has no words for " .. k)
			end
		end
		for _, how in { "far", "dodge", "guard", "friends" } do
			local a = w.answers[how]
			if not (a and a.move and #a.see > 8) then
				table.insert(bad, w.id .. " has no answer to " .. how)
			end
		end
		local t = GA.Tales[w.id]
		if not (t and t.weapon and t.trophy and t.ended and t.freed and t.lost and t.free and #t.ahead == 2) then
			table.insert(bad, w.id .. " has no tale")
		end
	end
	check(#LIST >= 10 and #bad == 0, #LIST .. " of them, each its own name, words, answers and tale", table.concat(bad, ", "))
	local Items = R.L.require(env.shared.Hunter.GotAwayItems)
	local Things = R.L.require(env.shared.Hunter.GotAwayThings)
	local Weapons = R.L.require(env.shared.Hunter.Weapons)
	local lost = {}
	for _, w in LIST do
		local id = GA.Tales[w.id].weapon.id
		local it = Weapons.byId[id]
		if not it or it.name ~= GA.Tales[w.id].weapon.name or not GA.weaponId(id) or not env.pack.gear[GA.weaponId(id)] or not Things.has(w.kind) or Things.NAMES[w.kind] ~= GA.Tales[w.id].trophy.name then
			table.insert(lost, w.id)
		end
	end
	check(#lost == 0 and #Items.LIST == #LIST, "a weapon and a thing for home off each of them", table.concat(lost, ", "))
	local bare = {}
	for _, w in LIST do
		for _, set in { w.see, GA.Tales[w.id] } do
			for _, line in set do
				if type(line) == "string" then
					local said = GA.fill(line, { id = w.id, took = { k = "ribbon" } })
					if string.find(said, "^the ribbon") or string.find(said, "[%.!%?] the ribbon") or string.find(said, "^your friend") or string.find(said, "[%.!%?] your friend") then
						table.insert(bare, w.id .. ": " .. string.sub(said, 1, 40))
					end
				end
			end
		end
	end
	check(#bare == 0, "whatever it took has a capital at the start of a sentence", table.concat(bare, " / "))
	-- dealt
	local n, count = 0, {}
	for i = 1, 600 do
		local id = GA.of({ id = "life" .. i, first = "Ada" }).id
		if not count[id] then
			n += 1
		end
		count[id] = (count[id] or 0) + 1
	end
	local rec, again = {}, 0
	for i = 1, 40 do
		local life = { id = "l" .. i, first = "Bo", age = 40, gaPast = GA.past(rec.ga) }
		local id = GA.of(life).id
		again += if table.find(life.gaPast or {}, id) then 1 else 0
		GA.remember(life, rec)
	end
	check(n == #LIST and again == 0, "every one is dealt, and none that the last five lives had", n .. " dealt, " .. again .. " again")
	local life = { id = "x", first = "Ada", age = 11 }
	local a, b = GA.look(life), GA.look(life)
	check(a.id == b.id and a.kind and a.child and a.mark and life.ga == nil, "a child of eleven can be shown it, and nothing is written")
	-- saves
	for _, g in { 5, "x", { id = "nope" }, { id = "nib", met = "a", next = 0 / 0, took = 4, how = "magic", fin = 3, c = "sell", lost = 9, kept = -4, rel = {} }, { id = "nib", met = 99, next = -3, took = { k = "charm", who = string.rep("a", 400) }, fin = "third", lost = string.rep("b", 400) } } do
		local l = { id = "y", first = "Cy", age = 30, ga = g, gaPast = { "nib", 4, "nib", "zzz" }, flags = {}, relations = {}, gear = {}, stash = {} }
		local ok, err = pcall(GA.clean, l)
		local k = l.ga
		if not ok or (k ~= nil and (k.met < 0 or k.met > 4 or k.next < 0 or k.next ~= k.next or (k.took and k.took.who and #k.took.who > 40) or (k.lost and #k.lost > 60))) or #(l.gaPast or {}) ~= 1 then
			check(false, "a broken save", err)
		end
		GA.of(l)
		GA.look(l)
	end
	check(true, "old and broken saves open")
end

print("2  how often")
do
	local worst, bad = 99, nil
	local life = { id = "w", first = "Dee", age = 22, flags = {} }
	local last, had = nil, {}
	for won = 0, 60 do
		local rank = if won < 8 then 1 elseif won < 20 then 2 elseif won < 34 then 3 elseif won < 48 then 4 else 5
		local what = GA.due(life, won, rank, true)
		if what then
			table.insert(had, what .. "@" .. won)
			if last then
				worst = math.min(worst, won - last)
			end
			last = won
			local ga = GA.state(life)
			if what == "e" then
				ga.met = 1
			elseif what == "sign" then
				ga.sign = true
			else
				ga.met, ga.sign = 2, nil
			end
			GA.rest(ga, won)
			if won < 2 then
				bad = "in one of the first two Gates"
			end
		end
	end
	check(worst >= 3 and not bad and #had == 3, "never twice in three Gates, never in the first two: " .. table.concat(had, " "), bad or worst)
	check(GA.due({ id = "k", age = 11, flags = {} }, 5, 1, true) == nil and GA.due({ id = "k", age = 30, flags = {} }, 5, 1, false) == nil and GA.due({ id = "k", age = 30, flags = {} }, 90, 5, true) == nil, "not for a child, not in a story's Gate, and not begun at A-rank")
end
if process.args[1] == "rules" then
	print(if fails == 0 then "\nTHE ONE THAT GOT AWAY: the rules hold" else "\n" .. fails .. " FAILED")
	process.exit(fails)
end

local function warned(from: number): string?
	for i = from, #env.warnings do
		if string.find(tostring(env.warnings[i]), "GotAway") then
			return tostring(env.warnings[i])
		end
	end
	return nil
end
local function skip(inst: any, room: any)
	if room.holdUntil then
		room.holdUntil = env.now()
	end
	if inst.intro then
		inst.intro.over = true
	end
end

print("3  all of them, all four meetings")
for step, stage in STAGES do
	local rank = R.RANK[stage]
	local inst, life = R.goIn(rank, "crisis", "fighter", { gates = 12, id = "nib", ga = { id = "nib", met = 4, next = 1e5, fin = "ended" } })
	R.toEnd(inst)
	for _ = 1, 30 do
		env.tick(0.1)
	end
	local room = inst.rooms[#inst.rooms]
	local real = D.telegraph
	local hum = player.Character:FindFirstChildOfClass("Humanoid")
	local bad, blowMost, quick, moves = {}, 0, math.huge, 0
	local was = #env.warnings + 1
	for i, w in LIST do
		if inst.done then
			table.insert(bad, "the Gate shut at " .. w.id)
			break
		end
		life.ga = { id = w.id, met = step - 1, next = 0, sign = stage == "d" or nil, how = if stage == "e" then nil else ({ "far", "dodge", "guard", "friends" })[i % 4 + 1], took = if stage == "e" then nil else { k = "ribbon" } }
		inst.ga, inst.gaDone, inst.gaRun = nil, nil, nil
		local seen, did = {}, 0
		D.telegraph = function(a, shape, at, opts, after, dmg, m)
			if m and m.ga then
				blowMost = math.max(blowMost, dmg)
				quick = math.min(quick, after)
				did += 1
			end
			return real(a, shape, at, opts, after, dmg, m)
		end
		if not G.start(inst, room, stage, { player = player, life = life }) then
			table.insert(bad, w.id .. " didn't come")
			continue
		end
		local ga = inst.ga
		local function untilStep(want: string, secs: number): boolean
			for _ = 1, math.floor(secs / 0.2) do
				if ga.step == want or inst.ga ~= ga then
					break
				end
				skip(inst, room)
				hum.Health = hum.MaxHealth
				env.tick(0.2)
			end
			return ga.step == want
		end
		if not untilStep("on", 8) then
			table.insert(bad, w.id .. " never got to it")
			continue
		end
		if (G.ask(inst) ~= nil) ~= (stage ~= "b") or not G.line(inst) then
			table.insert(bad, w.id .. "'s bar doesn't say what to do")
		end
		local function fightFor(n: number)
			local from = ga.n
			for _ = 1, 160 do
				if ga.n >= from + n or ga.step ~= "on" then
					break
				end
				hum.Health = hum.MaxHealth
				env.tick(0.2)
				seen[ga.moving or ""] = true
			end
			if ga.step == "on" and ga.n < from + n then
				table.insert(bad, w.id .. " stood about")
			end
		end
		fightFor(if stage == "b" then 2 else 3)
		local top = ga.m.hum.MaxHealth
		local function to(share: number)
			ga.m.hum.Health = top * share
			env.tick(0.2)
		end
		if stage == "b" then
			for p = 2, 3 do
				to(G.TUNE.phases[p - 1] - 0.003)
				env.tick(0.3)
				if ga.phase ~= p or not untilStep("on", 6) then
					table.insert(bad, w.id .. " didn't change to " .. p)
				end
				fightFor(2)
			end
			to(0.03)
			env.tick(0.3)
			if ga.step ~= "down" then
				table.insert(bad, w.id .. " didn't go down")
			end
			local r = G.choose(inst, player, i % 3 + 1)
			if not r.ok then
				table.insert(bad, w.id .. " wouldn't end")
			end
		else
			ga.from = -1e6
			to(G.TUNE[stage].floor)
		end
		local filmed = false
		for _ = 1, 60 do
			if inst.ga ~= ga then
				break
			end
			-- (it stands still for its own film: it doesn't walk on to where it was going)
			local r = ga.m.model.PrimaryPart
			if ga.step == "gone" and r and not filmed then
				filmed = true
				local goal = ga.m.hum:GetAttribute("Goal")
				if not r.Anchored or (goal and (goal - r.Position).Magnitude > 1) then
					table.insert(bad, w.id .. " walks out of its film")
				end
			end
			skip(inst, room)
			env.tick(0.2)
		end
		if inst.ga == ga then
			table.insert(bad, w.id .. " is still there")
			inst.ga = nil
		elseif stage ~= "b" and ((life.ga.met ~= step and stage ~= "c") or not life.ga.how or (stage == "e" and not life.ga.took)) then
			table.insert(bad, w.id .. " left nothing in the life")
		end
		if did < 2 then
			table.insert(bad, w.id .. " marked " .. did)
		end
		for _ in seen do
			moves += 1
		end
	end
	D.telegraph = real
	local why = warned(was)
	check(#bad == 0 and not why, string.format("%s: twelve came, %d moves in all, and went the way they should", string.upper(stage), moves), table.concat(bad, ", ") .. " " .. tostring(why or ""))
	check(quick >= 0.45 and blowMost > 1 and blowMost < 100000, string.format("%s: the quickest mark gives %.2f s; the hardest blow on Hard is %d", string.upper(stage), quick, blowMost))
	D.leave(player)
	for _ = 1, 10 do
		env.tick(0.1)
	end
end

print("4  the third Gate")
do
	local out = R.play("e", { id = "latchkey", hand = 0.65 })
	check((out.why == "held" or out.why == "hurt") and out.falls == 0 and out.life.ga.met == 1 and out.life.ga.took ~= nil and out.life.ga.next >= 5, string.format("held on: %s after %.0f s, %.2f of a bar lost; it took %s", tostring(out.why), out.secs, out.taken, GA.thing(out.life.ga)))
	check(out.state == "won" or out.inst.done, "and the Gate is won all the same", out.state)
	out = R.play("e", { id = "nobody", still = true, hand = 0, difficulty = "extreme", most = 60, level = 6 })
	check(out.why == "felled" and out.life.alive and out.life.ga.felled == true and out.life.ga.met == 1, "somebody who only stands there is put on their feet, and it goes", out.why)
end

print("5  the signs, and the strike")
do
	local inst, life = R.goIn(2, "normal", "fighter", { gates = 6, id = "shears", ga = { id = "shears", met = 1, next = 0, took = { k = "ribbon" } } })
	local plan = G.plan(inst)
	local at = nil
	for i, r in inst.rooms do
		at = at or (G.plainHall(inst, r) and i) or nil
	end
	local room = at and inst.rooms[at]
	check(plan.what == "sign" and room and room.turn == nil and room.event == nil, "a Gate with its marks in it gives them a hall of their own", plan.what)
	if room then
		for i = 1, at :: number do
			inst.rooms[i].state = "cleared"
		end
		-- (as in the game: a hall that is won is behind you at once, and the next one waits)
		inst.at = (at :: number) + 1
		G.holds(inst, room, env.now())
		check(inst.gaSign ~= nil and life.ga.sign == true and life.ga.next == 9, "they are there, and the next thing is three Gates off", life.ga.next)
		local ch = player.Character:FindFirstChild("HumanoidRootPart")
		-- (up to it, and stay: how much it said, whether it was seen in the door, and whether anything stays behind)
		local function read(help: boolean, secs: number): (number, boolean, any)
			local n, seen, body = 0, false, nil
			for _ = 1, secs * 10 do
				local s = inst.gaSign
				if not s then
					break
				end
				ch.CFrame = R.CF.new(s.at + R.V3.new(0, 3, 4))
				n = s.n
				if s.seen and not seen then
					seen, body = true, s.seen
					check(body.model:GetAttribute("OnlySeen") == true, "and nobody aims at it")
					check(body.guard(body, 1e6) == 0 and table.find(room.monsters, body) == nil, "it can't be hurt there, and the hall stays won")
				end
				if help and n == 1 then
					G.help(inst, player)
				end
				env.tick(0.1)
			end
			return n, seen, body
		end
		-- (its look in the door can be switched off: GotAway.WATCH)
		G.WATCH = true
		local n, seen, body = read(false, 60)
		check(inst.gaSign == nil and n == 3 and seen, "walked up to, it says three things, is seen in the door once, and no more", n)
		check(body and body.model.Parent == nil and life.ga.aid == nil, "then it is gone, and nobody told you anything")
		inst.gaDone, life.ga.sign = nil, nil
		G.sign(inst, room, player, life)
		n, seen, body = read(true, 60)
		check(inst.gaSign == nil and n == 3 and seen and body.model.Parent == nil and life.ga.aid == true, "helped up, they say how it fights", n)
		GA.clean(life)
		check(life.ga.aid == true, "and that is kept")
		inst.gaDone, life.ga.sign, life.ga.aid = nil, nil, nil
		G.WATCH = false
		G.sign(inst, room, player, life)
		n, seen, body = read(true, 60)
		check(inst.gaSign == nil and n == 3 and not seen and life.ga.aid == true, "without its look in the door they say it all the same, and nothing is left waiting", n)
	end
	D.leave(player)
	local out = R.play("d", { id = "shears", hand = 0.65, gates = 6 })
	check(out.why == "hurt" and out.life.ga.met == 2 and out.life.ga.sign == nil, string.format("then it strikes: gone at half its Health after %.0f s", out.secs), out.why)
	out = R.play("d", { id = "shears", hand = 0.65, gates = 6, ga = { id = "shears", met = 1, next = 0, sign = true, aid = true, how = "dodge", took = { k = "ribbon" } } })
	check(out.why == "hurt" and out.life.ga.met == 2 and out.life.ga.aid == nil, "the same with their word for it: used once", out.why)
	inst, life = R.goIn(2, "normal", "fighter", { gates = 6, id = "shears", ga = { id = "shears", met = 1, next = 0, sign = true } })
	inst.lesson = inst.lesson or {}
	inst.lesson.made = "T"
	inst.gaPlan = nil
	check(G.plan(inst).what == "none", "a Gate that gives a move has nothing of it")
	D.leave(player)
end

print("6  the chase")
do
	-- (what its buttons say of it: the walked fight, not the card's own numbers. Help makes it easier, a better rank too)
	local function says(stage: string, rank: number, diff: string): { number }
		local life = R.card(stage, { id = "latchkey", rank = rank, difficulty = diff, class = "healer" })
		local out = {}
		for _, c in sim:cardView(life).pending.choices do
			table.insert(out, c.clash and c.clash.threat.level or 0)
		end
		return out
	end
	local c, b, c5, ex = says("c", 3, "normal"), says("b", 4, "normal"), says("c", 4, "normal"), says("c", 3, "extreme")
	check(c[1] == 3 and c[2] == 2 and c[3] == 3 and b[1] == 3 and c5[1] == 2 and ex[1] == 4, "its buttons: a fair fight of that rank is never hopeless, and help is one step easier", table.concat(c, " ") .. " / " .. table.concat(b, " ") .. " / " .. table.concat(c5, " ") .. " / " .. table.concat(ex, " "))
	local seen = {}
	for i, case in { { pick = 1, id = "nib", want = "saved" }, { pick = 1, id = "raincoat", late = true, want = "lost" }, { pick = 2, id = "doorstep", want = "saved" }, { pick = 3, id = "sayagain", want = "saved" }, { pick = 1, id = "sunday", fall = true, want = "lost" }, { pick = 2, id = "thankyou", fall = true, want = "saved" } } do
		local ok, err = pcall(function()
			local late = G.CHASE.clock.run
			if case.late then
				-- (the clock waits for the two films of it going through a door: half a second is left on top of those)
				G.CHASE.clock.run = 0.5 - G.CHASE.ahead[1] - G.CHASE.ahead[2]
			end
			local inst, life = R.goDeep("c", { id = case.id, pick = case.pick, hall = 2 })
			G.CHASE.clock.run = late
			local rel = inst.testRel
			local run = inst.gaRun
			local bond = rel.bond
			assert(run and inst.ga and #inst.rooms == 3, "it isn't at the last door of three")
			local allies = #(inst.allies or {})
			local stands = run.person ~= nil
			local ga = inst.ga
			for _ = 1, 80 do
				if ga.step == "on" then
					break
				end
				skip(inst, ga.room)
				env.tick(0.2)
			end
			if case.fall then
				D.leave(player)
			else
				ga.from = -1e6
				ga.m.hum.Health = ga.m.hum.MaxHealth * G.TUNE.c.floor
				for _ = 1, 120 do
					if inst.done then
						break
					end
					skip(inst, ga.room)
					env.tick(0.2)
				end
				D.leave(player)
			end
			local keep = life.ga
			local alive = rel.alive
			local good = keep.met == 3 and (if case.want == "saved" then alive and keep.saved == rel.first and rel.bond > bond - 1 else not alive and keep.lost == rel.first)
			if case.pick == 2 and allies ~= 2 then
				error("two should have come: " .. allies)
			elseif case.pick ~= 2 and allies ~= 0 then
				error("nobody should have come: " .. allies)
			elseif stands ~= not case.late then
				error("somebody stands there who shouldn't, or doesn't who should")
			elseif not good then
				error(string.format("met %s, alive %s, saved %s, lost %s, seen %d", tostring(keep.met), tostring(alive), tostring(keep.saved), tostring(keep.lost), #run.seen))
			end
			seen[i] = true
		end)
		check(ok, ({ "in time, alone: they come home", "too late: they don't", "with help: two of them, and they come home", "the trade: they walk free at the first door", "you fall, alone: they are lost", "you fall, with help: they are not" })[i], err)
		if D.of(player) then
			D.leave(player)
		end
	end
end

print("7  its den")
do
	for n, fin in { "ended", "freed", "third" } do
		local id = ({ "threecount", "tumbledown", "sevenlights" })[n]
		local ok, err = pcall(function()
			local inst, life = R.goDeep("b", { id = id, hall = 2, c = if n == 2 then "trade" else "run" })
			local ga = inst.ga
			assert(ga and inst.gaRun, "it isn't in its den")
			local stash = #(life.stash or {})
			for _ = 1, 80 do
				if ga.step == "on" then
					break
				end
				skip(inst, ga.room)
				env.tick(0.2)
			end
			for _, share in { 0.67, 0.33, 0.03 } do
				ga.m.hum.Health = ga.m.hum.MaxHealth * share
				env.tick(0.5)
				for _ = 1, 60 do
					env.tick(0.2)
					skip(inst, ga.room)
					if ga.step == "on" or ga.step == "down" then
						break
					end
				end
			end
			assert(ga.step == "down", "it isn't down: " .. tostring(ga.step))
			local r = S.handlers.lifeTalk(player, session, { key = "ga:" .. inst.id, n = n })
			assert(r and r.ok, "the panel wasn't heard: " .. tostring(r and r.error))
			for _ = 1, 120 do
				if inst.done then
					break
				end
				skip(inst, ga.room)
				env.tick(0.2)
			end
			D.leave(player)
			local keep = life.ga
			local want = GA.weaponId(GA.tale(life).weapon.id)
			assert(keep.met == 4 and keep.fin == fin, "the life keeps " .. tostring(keep.met) .. " " .. tostring(keep.fin))
			assert(life.gear.weapon == want or table.find(life.stash or {}, want) or keep.owed == want, "no weapon (" .. stash .. ")")
			-- (and one for the hand of a fighter, who can do nothing much with a hammer or a staff)
			local Weapons = R.L.require(env.shared.Hunter.Weapons)
			local fits = false
			for _, g in life.stash or {} do
				local base = Weapons.parse(g)
				local w = base and Weapons.byId[base]
				fits = fits or (w ~= nil and w.class == "fighter" and w.grade == 4)
			end
			assert(fits, "nothing for their own class")
			assert(life.estate and life.estate.trophies["ga_" .. id], "nothing for home")
			assert(life.flags["title_ga_" .. fin], "no title")
			assert(GA.card(sim, life) == nil and GA.due(life, 99, 4, true) == nil, "it comes again")
		end)
		check(ok, fin .. ": it pays its weapon, its thing for home, a title and a page, and is over", err)
		if D.of(player) then
			D.leave(player)
		end
	end
	local inst, life = R.goDeep("b", { id = "nib", hall = 2 })
	D.leave(player)
	check(life.ga.met == 3 and life.ga.fin == nil and (life.ga.tries or 0) == 1 and life.alive, "whoever leaves its den can go back to it", life.ga.met)
end

-- what stands before the lens is seen through, and then as it was: a block that wears a shaped skin stays hidden
do
	local Fight = R.L.require(R.L.node("src/client/GotAwayFight.luau", "GotAwayFight", nil))
	local function part(was: number, marks: any, kids: any?): any
		return { LocalTransparencyModifier = was, GetChildren = function()
			return kids or {}
		end, IsA = function()
			return true
		end, GetAttribute = function(_, name)
			return marks[name]
		end }
	end
	local piece = part(0, { WorldPiece = "solid" })
	local block, plain, faint = part(1, { KitHidden = true }, { piece }), part(0, {}), part(0.3, {})
	local held = true
	for _ = 1, 2 do
		for _, q in { block, plain, faint } do
			Fight.veil(q, 0.8)
			Fight.veil(q, 0.8)
		end
		held = held and block.LocalTransparencyModifier == 1 and piece.LocalTransparencyModifier == 0.8 and plain.LocalTransparencyModifier == 0.8 and faint.LocalTransparencyModifier == 0.8
		for _, q in { block, plain, faint } do
			Fight.unveil(q)
		end
		held = held and block.LocalTransparencyModifier == 1 and piece.LocalTransparencyModifier == 0 and plain.LocalTransparencyModifier == 0 and faint.LocalTransparencyModifier == 0.3
	end
	check(held, "a hidden block stays hidden behind its own model, its pieces come back, and everything else gets back what it had")
end

print("8  with a friend")
do
	local out = R.play("e", { id = "threecount", with = 2, hand = 0.7, difficulty = "normal" })
	check(out.life.ga.met == 1 and out.life.ga.took and out.life.ga.took.k == "charm", "it takes your friend's charm: " .. GA.thing(out.life.ga))
	check(R.friend ~= nil and R.friend.ga == nil, "and their own life keeps nothing of it")
end
local why = warned(1)
check(why == nil, "nothing went wrong quietly", why)
print(if fails == 0 then string.format("\nTHE ONE THAT GOT AWAY: all of it holds (%.0f s)", os.clock() - started) else "\n" .. fails .. " FAILED")
process.exit(fails)
