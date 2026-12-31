--[[
	SCHOOL TOMORROW, A GATE TONIGHT (Games/BitLeveling/AfterSchool, Events/After_School, server/HunterLive/AfterSchool).
	The words: every card of every story after every answer and however it went. The rules: when a life gets one, what it
	asks for, and that it ends with school. And the Gate: each kind of thing asked for is done, and done badly, in a real one.
		lune run tests/after_school_check            all of it (about a minute)
		lune run tests/after_school_check pure       the words and the rules alone (some seconds)
]]
local process = require("@lune/process")
local Rig = require("./work_rig")
local GateRig = require("./gate_rig")
local pure = table.find(process.args, "pure") ~= nil

Rig.run("after_school_check", { hunters = { { "Mina", 501, 3, "fighter" }, { "Kai", 502, 3, "healer" }, { "Jun", 503, 3, "mage" } }, maxSeconds = 9000 }, function(t)
	local S, check, wait, sim = t.S, t.check, t.wait, t.sim
	local pack = sim.pack
	local X = pack.afterSchool

	print("THE WORDS")
	local seen, bad, long, cards = 0, "", 0, 0
	local function child(seed: number): any
		local life = sim:newLife({ seed = seed, birthEra = "under" })
		life.age, life.year, life.form = 13, 8, "hunter_e"
		life.flags.awakened, life.flags.licensed, life.flags.rank_day = true, true, true
		life.pending, life.queue, life.scheduled = nil, {}, {}
		for _, role in { "pal", "rival" } do
			pack.lifeStory.ensure(sim, life, role)
		end
		return life
	end
	local function look(life: any, id: string): any
		life.pending, life.queue = id, {}
		local v = sim:view(life).pending
		seen += 1
		local all = tostring(v and v.title) .. " " .. tostring(v and v.text)
		for _, c in (v and v.choices) or {} do
			all ..= " " .. tostring(c.label) .. " " .. tostring(c.hint or "")
		end
		local n = 0
		for _ in string.gmatch(tostring(v and v.text), "%S+") do
			n += 1
		end
		long = math.max(long, n)
		if not v or #v.choices < 2 or string.find(all, "[{}]") or string.find(all, "  ", 1, true) or n < 20 then
			bad ..= " " .. id
		end
		return v
	end
	for i, id in X.ORDER do
		local s = X.STORIES[id]
		for step = 1, 3 do
			local card = sim.eventsById["as_" .. id .. "_" .. step]
			cards += if card then 1 else 0
			for a = 1, if step == 1 then 1 else 3 do
				for q = 0, if step == 1 then 0 else 2 do
					local life = child(300 + i)
					life.asch = { s = id, step = step, ans = { a, a }, res = { q, q }, done = {}, open = true }
					local v = look(life, "as_" .. id .. "_" .. step)
					if process.args[1] == "say" and v and step > 1 then
						print(string.format("  %s %d after answer %d, %d: %s", id, step, a, q, v.text))
					end
				end
			end
			-- (what is asked for on the card is something the Gate knows how to do)
			for n = 1, 3 do
				local ask = step < 3 and s.asks[step][n]
				local hint = card and card.choices[n] and card.choices[n].hint or ""
				local pocket = step < 3 and s.pocket and s.pocket[step] and s.pocket[step][n]
				if (ask or pocket) and (string.sub(hint, 1, 9) ~= "Next Gate" or (ask and not s.note[step][n])) or (pocket and not pack.carry.KEY[pocket]) or (step < 3 and not ask and not pocket and string.find(hint, "Next Gate", 1, true)) then
					bad ..= " " .. id .. step .. "/" .. n
				end
			end
		end
	end
	-- (and years later: each of them is waiting for a life that finished their story, and has something for its next Gate)
	do
		local met = 0
		for id, row in X.LATER do
			local life = child(77)
			life.asch = { s = string.sub(id, 10), step = 3, ans = { 1, 1 }, res = { 2, 2 }, done = {}, open = true }
			life.pending = "as_" .. string.sub(id, 10) .. "_3"
			sim:choose(life, 1)
			local waits = false
			for _, s in life.scheduled do
				waits = waits or (s.event == id and s.age >= 20)
			end
			life.age, life.asch = 24, nil
			look(life, id)
			sim:choose(life, 1)
			local p = pack.carry.state(life).pocket
			met += if waits and p and p.k == row.pocket and pack.carry.KEY[p.k] then 1 else 0
		end
		check(met == 2, "Wim and Mrs. Dot again, years later, with something for a Gate", met)
	end
	check(cards == #X.ORDER * 3 and bad == "", string.format("%d cards, read in %d ways: no gaps in them, and what they promise for the next Gate is there", cards, seen), bad)
	check(long <= 95, "none is longer than a page", long)

	print("THE RULES")
	local function gate(life: any, won: boolean?)
		X.gate(sim, life, won ~= false)
		sim:advance(life, sim.newReport(), true)
	end
	local had: { [string]: number } = {}
	do
		local wrong, two = "", 0
		for i = 1, 24 do
			local life = child(4000 + i)
			local n, ids, gates = 0, {}, 0
			while life.age <= 18 do
				for _ = 1, 3 do
					local ask = X.ask(sim, life)
					if ask and i % 3 > 0 then
						X.result(life, i % 3)
					end
					gate(life)
					gates += 1
					for _ = 1, 4 do
						local id = life.pending
						if not id then
							break
						end
						if string.sub(id, 1, 3) == "as_" then
							n += 1
							table.insert(ids, id)
							if life.age > 17 then
								wrong ..= " " .. id .. " at " .. life.age
							end
							if n == 1 and gates ~= 1 then
								wrong ..= " the first after " .. gates .. " Gates"
							end
							if string.sub(id, -2) == "_1" then
								had[string.sub(id, 4, -3)] = (had[string.sub(id, 4, -3)] or 0) + 1
							end
						end
						sim:choose(life, (i + n) % 3 + 1 <= #sim.eventsById[id].choices and (i + n) % 3 + 1 or 1)
						sim:advance(life, sim.newReport(), true)
					end
				end
				life.age += 1
			end
			two += if n == 6 then 1 else 0
			if n > 6 or n < 3 then
				wrong ..= string.format(" life %d: %d cards", i, n)
			end
			local once = {}
			for _, id in ids do
				if once[id] then
					wrong ..= " " .. id .. " twice"
				end
				once[id] = true
			end
			if life.asch and life.asch.s then
				wrong ..= " still asking at 18"
			end
		end
		check(wrong == "", "a story from the first Gate on, a second from fourteen, no card twice, none after school", wrong)
		check(two >= 16, "most lives of a school-year's Gates have both", two)
		local all = true
		for _, id in X.ORDER do
			all = all and (had[id] or 0) >= 4
		end
		check(all, "and all four come round", string.format("%d %d %d %d", had.band or 0, had.paper or 0, had.dare or 0, had.soup or 0))
		-- a child without a license, a grown life, an old save
		local a, b, c = child(1), child(2), child(3)
		a.flags.licensed = nil
		b.age = 30
		gate(a)
		gate(b)
		c.asch = nil
		check(#a.queue == 0 and a.pending == nil and #b.queue == 0 and b.pending == nil and X.ask(sim, c) == nil and X.goal(c) == nil, "nobody without a license, and nobody grown")
		-- not found in two Gates: the next card says so
		local d = child(9)
		d.asch = { s = "band", step = 1, ans = {}, res = {}, done = {}, open = true }
		d.pending = "as_band_1"
		sim:choose(d, 1)
		check(X.ask(sim, d) ~= nil and X.goal(d) ~= nil, "what was asked is a goal on the life screen", X.goal(d) and X.goal(d).text)
		gate(d)
		check(d.pending == nil and #d.queue == 0 and X.ask(sim, d) ~= nil, "one Gate without it: nobody asks yet")
		gate(d)
		check(d.pending == "as_band_2" and string.find(sim:view(d).pending.text, "hose and a funnel", 1, true) ~= nil, "after a second one the story goes on without it", d.pending)
		-- something of school in your pocket: said at the door, once, and gone after that Gate
		sim:choose(d, 2)
		local line = pack.carry.enter(d, 1, 1)
		local edge = pack.lifeLoops.edge(d)
		pack.carry.leave(d)
		check(line and string.find(line.line, "tune in your head", 1, true) ~= nil and (edge.heal or 0) >= 0.08 and pack.carry.state(d).pocket == nil, "her tune goes into the next Gate with you, and only into that one", line and line.line)
		gate(d)
		check(d.pending == "as_band_3", "and the story ends", d.pending)
		sim:choose(d, 1)
		local got = false
		for _, id in d.gear or {} do
			got = got or id == "wr_kid_mouthpiece"
		end
		check(got or (d.gear and d.gear.wr_kid_mouthpiece ~= nil), "with something to wear")
	end
	if pure then
		return
	end

	print("THE GATE")
	local D = S.HunterLive.dungeons
	local R = GateRig(t)
	local mina, kai = t.who[1], t.who[2]
	local Vector3 = t.Vector3
	local function into(story: string, step: number, answer: number): (any, any)
		for _, w in { mina, kai } do
			if D.of(w.p) then
				D.leave(w.p)
				wait(0.5)
			end
		end
		local life = R.begin(mina)
		life.age, life.form = 14, "hunter_c"
		for _, role in { "pal", "rival" } do
			pack.lifeStory.ensure(sim, life, role)
		end
		local s = X.STORIES[story]
		life.asch = { s = story, step = step, ans = { if step == 1 then answer else 1, if step == 2 then answer else nil }, res = {}, done = {}, ask = table.clone(s.asks[step][answer]) }
		t.walk(mina)
		local inst = R.enter(mina, {})
		return inst, life
	end
	local function q(life: any): any
		return life.asch and life.asch.ask and life.asch.ask.q
	end
	local function lines(since: number, words: string): number
		return R.lines(mina, since, words)
	end
	local function things(inst: any): { any }
		return inst.school and inst.school[mina.p] and inst.school[mina.p].things or {}
	end
	local function take(inst: any): number
		local n = 0
		for _, th in table.clone(things(inst)) do
			t.put(mina.p, th.at + Vector3.new(0, 3, 0))
			wait(0.6)
			n += 1
		end
		return n
	end
	-- every hall, and what stands in it is picked up on the way
	local function through(inst: any, each: ((number) -> ())?)
		for i = inst.at, #inst.rooms do
			local room = inst.rooms[i]
			for _ = 1, 60 do
				if room.state ~= "wait" then
					break
				end
				t.put(mina.p, room.layout.center + Vector3.new(0, 3, 0))
				wait(0.4)
			end
			if each then
				each(i)
			end
			if inst.done or not R.clear(inst, i, { mina }) then
				break
			end
		end
		wait(0.6)
	end
	local function blow(share: number)
		local hum = mina.p.Character:FindFirstChildOfClass("Humanoid")
		D.took(mina.p, hum.MaxHealth * share)
		wait(0.6)
	end

	do -- the trumpet: found, and not one dent
		local since = t.mark()
		local inst, life = into("band", 1, 1)
		check(inst ~= nil and inst.school ~= nil, "Wim's trumpet: the Gate knows")
		if inst then
			local found, parts = 0, 0
			through(inst, function()
				for _, th in things(inst) do
					parts = #th.m:GetDescendants()
				end
				found += take(inst)
			end)
			check(found == 1 and parts > 12, "it stands in a hall, a real one, and is picked up by walking to it", found .. " of " .. parts .. " parts")
			check(inst.state == "won" and lines(since, "WIM.") == 1 and lines(since, "The trumpet! It goes") == 1 and lines(since, "Not one dent") == 1, "her note, the trumpet, and not one dent at the end")
			wait(8)
			check(lines(since, "Wim is waiting at your desk") == 1, "somebody says so before they leave")
			check(life.asch.open == true and life.asch.res[1] == 2, "and the next card is on its way as the Gate is over", tostring(life.asch.res[1]))
		end
	end
	do -- both, and hit on the way
		local since = t.mark()
		local inst, life = into("band", 1, 2)
		if inst then
			local found, hit = 0, false
			through(inst, function()
				found += take(inst)
				if found > 0 and not hit then
					hit = true
					blow(0.1)
				end
			end)
			check(found >= 1 and lines(since, "HONK. That was a dent.") == 1 and life.asch.res[1] == 1, "hit with it in your hands: HONK, and it has a dent", found .. " / " .. tostring(life.asch.res[1]))
		end
	end
	do -- its hall is cleared: it's wrapped up, and no blow gets at it after that
		local since = t.mark()
		local inst, life = into("band", 1, 1)
		if inst then
			local safe, late = 0, 0
			through(inst, function(i)
				if life.asch.ask and life.asch.ask.q and lines(since, "wrap it up in your jacket") == 1 then
					late += 1
					blow(0.1)
				end
				safe += take(inst)
			end)
			check(safe == 1 and late >= 1 and lines(since, "HONK") == 0 and life.asch.res[1] == 2, "clear the hall with it, and it's safe: a blow after that is only a blow", string.format("%d found, %d blows, %d, %s", safe, late, lines(since, "HONK"), tostring(life.asch.res[1])))
			check(lines(since, "Something gold shines in this hall") == 1, "and somebody says which hall it shines in", lines(since, "Something gold"))
		end
	end
	do -- mushrooms, and a pepper before the boss falls
		local inst, life = into("soup", 1, 1)
		if inst then
			local n = 0
			for _, room in inst.rooms do
				n += if room.kind == "halls" then 1 else 0
			end
			local found = 0
			through(inst, function()
				found += take(inst)
			end)
			check(found == math.min(3, n) and life.asch.res[1] == 2, "blue mushrooms, one in each hall", found .. " in " .. n .. " halls, " .. tostring(life.asch.res[1]))
		end
		inst, life = into("soup", 1, 2)
		if inst then
			local before, there = 0, 0
			through(inst, function(i)
				before += if i < #inst.rooms then #things(inst) else 0
				there += if i == #inst.rooms then #things(inst) else 0
				if i == #inst.rooms then
					take(inst)
				end
			end)
			check(before == 0 and there == 1 and life.asch.res[1] == 2, "the pepper grows by the boss, and nowhere else", there .. ", " .. tostring(life.asch.res[1]))
		end
		local since = t.mark()
		inst, life = into("soup", 1, 2)
		if inst then
			through(inst)
			check(lines(since, "turns to ash") == 1 and life.asch.res[1] == nil and life.asch.ask ~= nil and not life.asch.open, "the boss falls first: ash, and there's another Gate to try it in")
		end
	end
	do -- a hall without a scratch, and with one
		local since = t.mark()
		local inst, life = into("dare", 1, 1)
		if inst then
			through(inst)
			check(lines(since, "Not one scratch!") == 1 and life.asch.res[1] == 2, "the first hall without a hit: that's what was asked")
		end
		inst, life = into("dare", 1, 2)
		if inst then
			local once = false
			through(inst, function()
				if not once then
					once = true
					blow(0.05)
				end
			end)
			check(life.asch.res[1] == 1, "one hit in it, and it's told another way", tostring(life.asch.res[1]))
		end
		inst, life = into("dare", 2, 1)
		if inst then
			through(inst, function(i)
				if i == #inst.rooms then
					for _ = 1, 7 do
						blow(0.03)
					end
				end
			end)
			check(life.asch.res[2] == 1, "a boss that hits you seven times is two too many", tostring(life.asch.res[2]))
		end
	end
	do -- in time, and late
		local inst, life = into("dare", 2, 2)
		if inst then
			local w = inst.school[mina.p]
			through(inst)
			check(w.lasts >= 120 and life.asch.res[2] == 2, "in time", tostring(life.asch.res[2]))
		end
		inst, life = into("band", 2, 1)
		if inst then
			through(inst, function(i)
				if i == #inst.rooms then
					inst.school[mina.p].ends = 0 -- (long ago)
					wait(0.6)
				end
			end)
			check(life.asch.res[2] == 1, "and late: only the last note", tostring(life.asch.res[2]))
		end
	end
	do -- a picture of the boss: from far, and then its teeth
		local since = t.mark()
		local inst, life = into("paper", 1, 1)
		if inst then
			local far, near = nil, nil
			through(inst, function(i)
				if i == #inst.rooms then
					for _ = 1, 40 do
						if inst.boss and not inst.boss.mid and inst.boss.m.model.PrimaryPart then
							break
						end
						wait(0.4)
					end
					local m = inst.boss.m
					local root = m.model.PrimaryPart
					m.hum.MaxHealth *= 50
					m.hum.Health = m.hum.MaxHealth
					local function stand(d: number)
						for _ = 1, 14 do
							local at = root.Position
							local hum = mina.p.Character:FindFirstChildOfClass("Humanoid")
							hum.Health = hum.MaxHealth
							root.CFrame = t.CFrame.new(at.X, at.Y, at.Z)
							t.put(mina.p, inst.rooms[i].layout.center + Vector3.new(0, 3, 0))
							root.CFrame = t.CFrame.new(inst.rooms[i].layout.center + Vector3.new(d + math.max(root.Size.X, root.Size.Z) / 2, at.Y - inst.rooms[i].layout.center.Y, 0))
							wait(0.3)
							if q(life) then
								return
							end
						end
					end
					stand(22)
					far = q(life)
					for _ = 1, 14 do
						local hum = mina.p.Character:FindFirstChildOfClass("Humanoid")
						hum.Health = hum.MaxHealth
						t.put(mina.p, inst.rooms[i].layout.center + Vector3.new(0, 3, 0))
						root.CFrame = t.CFrame.new(inst.rooms[i].layout.center + Vector3.new(8 + math.max(root.Size.X, root.Size.Z) / 2, root.Position.Y - inst.rooms[i].layout.center.Y, 0))
						wait(0.3)
						if q(life) == 2 then
							break
						end
					end
					near = q(life)
				end
			end)
			check(far == 1 and near == 2 and lines(since, "count its teeth") == 1, "stand still: click, from far off; closer, and it's a better one", tostring(far) .. ", " .. tostring(near))
			local clicks, aims, good = 0, 0, false
			for _, e in t.fxTo(mina.p, "fx", since) do
				clicks += if e.fx == "schoolShot" and e.k == "click" then 1 else 0
				aims += if e.fx == "schoolShot" and e.k == "aim" then 1 else 0
				good = good or (e.k == "click" and e.good == true and e.model ~= nil)
			end
			check(clicks == 2 and aims >= 2 and good, "and it's seen: the finder, the flash, and the picture", clicks .. " clicks, " .. aims .. " aims")
		end
	end
	-- whoever wasn't asked for anything finds a Gate like any other
	do
		if D.of(mina.p) then
			D.leave(mina.p)
			wait(0.5)
		end
		R.begin(mina)
		t.walk(mina)
		local inst = R.enter(mina, {})
		check(inst ~= nil and inst.school == nil, "nobody asked: nothing of it in the Gate")
	end
end)
