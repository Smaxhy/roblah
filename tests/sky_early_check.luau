--[[
	KESSA'S ROUND (Hunter/SkyRules.EARLY; server/HunterLive/SkyEarly, SkyPlay): what an E-rank does alone in the Shattered
	Sky from the first quest on, one job after another, till all ten islands of Downnest are known.
		lune run tests/sky_early_check
	  1. there is always a light over the next thing, and each job begins by itself
	  2. a fall sets you back on the stone you stood on; a knock-out on the same island
	  3. the six jobs, done the way somebody does them, and what they pay
	  4. after them the light goes from new island to new island, and then somebody says what comes next
	  5. how long it takes: from the wharf to the last island, by the beast's own speed
]]
local Rig = require("./work_rig")

Rig.run("sky_early_check", { hunters = { { "Hana", 501, 1, "fighter" } }, maxSeconds = 3000 }, function(t)
	local check, S, V3 = t.check, t.S, t.Vector3
	local hana = t.who[1]
	local X = S.HunterLive.arcs.sky
	local Land, Rules, P, D = X.land, X.rules, X.play, X.deeds
	X.whale.path.time = t.h.now
	local function run(seconds: number)
		local left = seconds
		while left > 0 do
			t.wait(0.1)
			left -= 0.1
		end
	end
	-- (how long the ways are: a leap 80 studs in 0.98 s and a moment on each stone, on land the Longwake's own speed)
	local spent, at0 = 0, nil
	local PACE = 44
	local function ride(from: string, to: string)
		if from ~= to then
			local far = 0
			local R = Land.way(from, to)
			while R and from ~= to do
				local steps = Land.steps(R)
				spent += (#steps - 1) * 1.25
				local nextIsle = if R.from == from then R.to else R.from
				far += Land.BY[nextIsle].r
				from = nextIsle
				R = Land.way(from, to)
			end
			spent += far / PACE
		end
	end
	local function put(id: string, x: number, z: number, up: number?)
		local I = Land.BY[id]
		if at0 then
			ride(at0, id)
		end
		at0 = id
		X.ground.need(I.x + x, I.z + z, t.h.now())
		t.put(hana.p, Land.world(I.x + x, I.y + (up or 3), I.z + z))
	end
	local function to(at: any)
		t.put(hana.p, at)
	end
	local function hum(): any
		return hana.p.Character:FindFirstChildOfClass("Humanoid")
	end
	local function isle(): string?
		local x, _, z = Land.of(t.rootPos(hana.p))
		local I = Land.at(x, z)
		return I and I.id
	end
	local function said(needle: string, since: number): boolean
		return t.said(hana.p, since, needle)
	end
	hana.life.form = "hunter_e"
	hana.life.flags = hana.life.flags or {}
	t.walk(hana)
	local first = t.mark()
	check(X.board(hana.p).ok, "she goes there")
	run(1)
	check(P.goal[hana.p] ~= nil and P.goal[hana.p].name == "Kessa", "a light over Kessa from the first moment", P.goal[hana.p] and P.goal[hana.p].name)
	run(14)
	check(said("She waits under the blue light", first), "once the first film is over a card says where to go")
	put("I01", -96, 10)
	P.talk(hana.p, "Kessa")
	do
		-- (at the edge, never having leapt: somebody says how)
		local e = Land.lanes(Land.BY.I01)[1]
		local m = t.mark()
		local was = hana.p.Character:GetAttribute("Mounted")
		check(was ~= nil, "Kessa puts her on the beast", was)
		hana.p.Character:SetAttribute("Mounted", nil) -- (she got off again)
		put("I01", e.x * 0.94, e.z * 0.94)
		run(1.2)
		check(said("too far on foot", m), "at the edge on foot: get on your beast")
		hana.p.Character:SetAttribute("Mounted", was)
		run(14.5)
		check(said("keep jump held", m), "and on it: how to leap")
	end
	put("I02", 6, 0)
	run(0.6)
	put("I01", -96, 10)

	print("1. it goes on by itself")
	local since = t.mark()
	check(P.talk(hana.p, "Kessa") == "done", "the bundle is back")
	local q, k = P.quest(hana.p)
	check(q.id == "K1" and k == 1, "and the next thing is there at once", q.id)
	check(P.goal[hana.p].isle == "I03", "with a light over it", P.goal[hana.p].isle)
	run(6)
	check(said("Burrowbuds chew my ropes", since), "Kessa says what it is")
	local card = X.view(hana.p, hana.p.Character.HumanoidRootPart)
	check(card.title == "Rope thieves" and card.progress and card.progress.need == 6, "it stands at the top right, with how many are left", card.title)

	check(card.line == "To Flax Steps", "from far off its line says where to go", card.line)
	local long = {}
	for _, list in { Rules.EARLY, Rules.QUESTS } do
		for _, q in list do
			for _, s in q.steps do
				if s.there and #string.format(s.there, 9, 12) > 20 then
					table.insert(long, s.there)
				end
			end
		end
	end
	check(#long == 0, "what to do at each place fits on the line", table.concat(long, ", "))

	print("2. a fall, and a knock-out")
	local R = Land.way("I01", "I03")
	local stone = Land.ORIGIN + R.stones[4].p
	to(stone + V3.new(0, 5, 0))
	run(0.4)
	to(stone + V3.new(24, -60, 0))
	run(0.3)
	to(stone + V3.new(30, -400, 10))
	run(0.4)
	check((t.rootPos(hana.p) - stone).Magnitude < 12, "a fall: back on the stone she stood on", math.floor((t.rootPos(hana.p) - stone).Magnitude))
	put("I03", 0, 0)
	run(1.5)
	local nest = P.nests.I03
	check(nest ~= nil and nest.up and #nest.list == 3, "three of them are up on Flax Steps", nest and #nest.list)
	check(X.view(hana.p, hana.p.Character.HumanoidRootPart).line == "End them: 0 of 6", "and there it says what to do, and how many are left", X.view(hana.p, hana.p.Character.HumanoidRootPart).line)
	local h = hum()
	check(nest.list[1].onLethal(nest.list[1], hana.p, h) == true and isle() == "I03" and h.Health > h.MaxHealth * 0.7, "knocked out: up again on the same island", isle())

	print("3. the six jobs")
	local paid = {}
	local function line(): (string, any)
		local c = X.view(hana.p, hana.p.Character.HumanoidRootPart)
		return tostring(c.line), c.left
	end
	local function done(id: string, f: () -> ())
		local a = P.quest(hana.p)
		local money, xp, since = hana.life.money, S.sessions[hana.p].profile.Data.hunterXp, t.mark()
		check(a and a.id == id, id .. " is what she is at", a and a.id)
		f()
		local b = P.quest(hana.p)
		check(b.id ~= id, id .. " is done", b.id)
		table.insert(paid, string.format("%s +%d", id, hana.life.money - money))
		run(7)
		check(said(a.done .. (if b.early then " " .. b.ask else ""), since), "her thanks" .. (if b.early then " and what is next stand" else " stands") .. " on one card that waits its turn")
	end
	local function fell(m: any)
		-- (the way a last blow ends one)
		m.hum.Health = 0
		for _, f in S.HunterLive.killHooks do
			pcall(f, m, hana.life)
		end
	end
	done("K1", function()
		spent += 35 -- (three of them, for a level 5)
		for _ = 1, 2 do
			check(#nest.list == 3, "three of them stand up", #nest.list)
			for _, m in table.clone(nest.list) do
				fell(m)
				run(0.2)
			end
			run(5.5)
		end
	end)
	done("K2", function()
		local spots = D.spots(Rules.EARLY[2].steps[1])
		check(#spots == 9, "nine flags", #spots)
		for i = 4, #spots do
			local x, _, z = Land.of(spots[i])
			local I = Land.BY.I05
			check(Land.within(I, x - I.x, z - I.z) > 12, "flag " .. i .. " flies over the island, not past its edge", Land.within(I, x - I.x, z - I.z))
		end
		for i, s in spots do
			if i == 4 then
				put("I05", 0, 0)
				run(0.3)
			end
			to(s)
			run(0.25)
			if i == 5 then
				check(line() == "Flags: 5 of 9", "how many flags she has stands on the line", line())
			end
		end
		spent += 20
		run(0.3)
	end)
	done("K3", function()
		put("I08", 40, 10)
		run(2.5)
		local m = D.old.m
		check(m ~= nil and m.model:GetAttribute("BossName") == "Old Mossback", "the big old one gets up")
		if not m then
			return
		end
		print(string.format("        Old Mossback: %d Health, hits for %d (a small one: %d Health); size %.1f", m.hum.MaxHealth, m.def.dmg, (nest.list[1] and nest.list[1].hum.MaxHealth) or 0, m.def.size))
		local hh = hum()
		check(m.onLethal(m, hana.p, hh) == true and isle() == "I08", "who loses gets up on the same island")
		spent += 60
		fell(m)
		run(1.5)
		check(D.old.m == nil, "and it is gone")
	end)
	done("K4", function()
		put("I01", 0, 0)
		run(0.3)
		check(P.goal[hana.p].name == "The first ring", "the light stands over the first ring", P.goal[hana.p].name)
		local spots = D.spots(Rules.EARLY[4].steps[1])
		for i, s in spots do
			if i ~= 3 then
				to(s)
				run(1.7)
				if i == 1 then
					check(line() == "Rings: 1 of 12", "how many rings she has too", line())
				end
			end
		end
		local best = hana.life.flags.sky_run
		check(type(best) == "number" and best > 15 and best < 36, "one ring missed costs two seconds, and the time is kept", best)
		spent += (best or 30) + 6
		at0 = "I06"
	end)
	done("K5", function()
		put("I04", 6, -4)
		run(0.4)
		local _, s = P.quest(hana.p)
		check(s == 2 and P.goal[hana.p].isle == "I10", "the milk is on her back", s)
		local words, left = line()
		check(words == "To Leeward Yard" and left and left > 50 and left <= 55, "with a clock beside the way there", words .. " " .. tostring(left))
		put("I01", 0, 0)
		run(Rules.EARLY[5].steps[2].secs + 2)
		_, s = P.quest(hana.p)
		check(s == 1, "too slow, and it is cold", s)
		put("I04", 6, -4)
		run(0.4)
		local before = spent
		put("I10", -120, 20)
		print(string.format("        the milk: %.0f s to ride, %d s to do it in", spent - before, Rules.EARLY[5].steps[2].secs))
		check(spent - before < Rules.EARLY[5].steps[2].secs * 0.75, "there is time for a mistake on the way")
		run(0.4)
	end)
	done("K6", function()
		put("I09", 0, -6)
		local m = t.mark()
		run(1)
		local film = false
		for _, d in t.pushesTo(hana.p, m) do
			film = film or (type(d) == "table" and (d.film == "stair" or type(d.sky) == "table" and d.sky.film == "stair"))
		end
		run(11)
		spent += 11
	end)
	print("        " .. table.concat(paid, ", "))

	print("4. what is left")
	q = P.quest(hana.p)
	check(q.id == "Q02" and P.goal[hana.p].isle == "I07" or P.goal[hana.p].isle == "I06", "the light goes to an island she has not been to", P.goal[hana.p].isle)
	card = X.view(hana.p, hana.p.Character.HumanoidRootPart)
	check(string.sub(card.title, 1, 11) == "Next island", "and the card says so", card.title)
	since = t.mark()
	for _ = 1, 4 do
		local id = P.goal[hana.p].isle
		if id then
			put(id, 0, 0)
			run(1)
		end
	end
	local n, all = P.stamps(hana.p, "low")
	check(n == all, "all ten islands", n)
	check(P.goal[hana.p].at == nil, "and the light is out", P.goal[hana.p].isle)
	run(8)
	check(said("Varo waits for you at rank D", since), "somebody says what comes next")
	check(hana.life.flags.sky_early == 6 and hana.life.flags.sky_quest == 1, "it is written down")

	-- (the mod menu's button: once more from the start, for a Hunter of any rank)
	hana.life.form = "hunter_s"
	local why, words = X.menu(hana.p, "round")
	run(3)
	check(why == nil and P.quest(hana.p).id == "K1" and P.goal[hana.p].isle == "I03" and isle() == "I01", "the menu's Kessa's round begins it again, for an S-rank too", tostring(why) .. " " .. tostring(words) .. " " .. tostring(P.quest(hana.p).id))
	hana.life.form = "hunter_e"

	print("5. how long")
	local talk = 7 * 6 -- (reading what she says)
	print(string.format("        about %.0f minutes of riding, fighting and reading, without chests", (spent + talk + 25) / 60))
	check(spent + talk > 60 * 7 and spent + talk < 60 * 16, "between seven and sixteen minutes", spent + talk)
end)
