--[[
	A CHILDHOOD YOU PLAY (docs/EARLY_MID.md part 1): the three walked moments, at five, eight and eleven.
		lune run tests/childhood_check          everything, about a minute
		lune run tests/childhood_check rules    lives year by year: dealt, answered like cards, remembered, 28 plain cards at most
		lune run tests/childhood_check play     the real server and client: walked, skipped, read, left in the middle
]]
local process = require("@lune/process")
local what = process.args[1] or "all"
local fails = 0
local function check(ok: any, words: string, detail: any?)
	fails += if ok then 0 else 1
	print((if ok then "  ok    " else "  FAIL  ") .. words .. (if ok or detail == nil then "" else "  (" .. tostring(detail) .. ")"))
end
local MOMENTS = { { "street", 5 }, { "siren", 8 }, { "race", 11 } }

if what == "all" or what == "rules" then
	local V = require("./variety_lib")
	local Loader = require("./loader")
	local ctx = V.boot()
	local sim, pack = ctx.sim, ctx.pack
	local HW = ctx.Engine.HunterWorld
	local kid = pack.childhood
	local Plays = kid.plays
	print("RULES")
	-- 1. the data: every play has its card, its endings, its people and its spots
	local bad = {}
	for id, play in Plays.byId do
		local e = sim.eventsById[id]
		if not e then
			table.insert(bad, id .. ": no card")
		elseif #e.choices ~= #play.ends then
			table.insert(bad, id .. ": " .. #e.choices .. " choices, " .. #play.ends .. " endings")
		elseif #play.ends[#play.ends] ~= 0 then
			table.insert(bad, id .. ": its last ending asks for something")
		end
		for _, keys in play.ends do
			for _, k in keys do
				if not play.marks[k] then
					table.insert(bad, id .. ": no mark " .. k)
				end
			end
		end
	end
	check(#bad == 0, "every play has a card with as many choices as it has endings", table.concat(bad, "; "))
	for _, m in MOMENTS do
		check(#Plays[m[1]] >= 3, string.format("%d versions of %s", #Plays[m[1]], m[1]))
	end

	-- 2. lives, year by year. n: which ending is taken, in turn
	local LIVES, LATER = if what == "rules" and tonumber(process.args[2]) then tonumber(process.args[2]) :: number else 36, 4
	local had, versions, plain, most, hunter, wrong, undone = 0, {}, 0, 0, {}, {}, {}
	local notes, back, said, stood = 0, {}, 0, 0
	for i = 1, LIVES do
		local life = V.startLife(ctx, V.newProfile("Yoon"), 61000 + i * 37, { birthEra = ({ "under", "first_gen", "gate_year" })[i % 3 + 1] })
		local cards = 0
		local function clear()
			for _ = 1, 30 do
				local id = life.pending
				if not id then
					return
				end
				local play = Plays.byId[id]
				local v = sim:view(life)
				local n = nil
				if play then
					had += 1
					versions[id] = (versions[id] or 0) + 1
					local w = v.pending.walk
					-- (the siren needs Gates: somebody born before them waits for it, up to ten)
					local late = life.age - kid.AGES[play.moment]
					if not w or w.moment ~= play.moment or w.age ~= life.age or late < 0 or late > (if play.moment == "siren" then 2 else 0) then
						table.insert(wrong, id .. " has no walk, at " .. life.age)
					end
					for key, p in (w and w.people) or {} do
						if type(p.name) ~= "string" or p.name == "" or string.find(p.name, "{", 1, true) then
							table.insert(wrong, id .. ": nobody is " .. key)
						end
					end
					if string.find(v.pending.text, "{", 1, true) then
						table.insert(wrong, id .. ": " .. v.pending.text)
					end
					n = (i + life.age) % #play.ends + 1
				else
					if life.age < 12 then
						cards += 1
					end
					local text = v.pending and v.pending.text or ""
					if string.find(text, "day of the siren", 1, true) then
						notes += 1
						local g = v.pending.guests
						stood += if g and g.friend and g.hunter and g.hunter.appearance then 1 else 0
					end
					-- (whichever of the year's cards it is)
					if string.sub(id, 1, 8) == "ch_echo_" then
						back[id] = (back[id] or 0) + 1
						if string.find(text, "{", 1, true) then
							table.insert(wrong, id .. ": " .. text)
						end
					end
					for _, c in (v.pending and v.pending.choices) or {} do
						if c.enabled then
							n = n or c.index
						end
					end
				end
				if not n or not sim:choose(life, n) then
					life.pending = nil
				end
				if play then
					local d = kid.did(life, play.moment)
					if not d or d.n ~= n or d.age ~= life.age then
						table.insert(undone, id)
					end
				end
				if life.battle then
					Loader.finishBattle(sim, life)
				end
				if life.run then
					Loader.finishRun(sim, life)
				end
				life.duel = nil
			end
		end
		clear()
		while life.alive and life.age < 12 do
			life.stats.vitality = math.max(life.stats.vitality, 60)
			Loader.ageUp(sim, life)
			if life.age < 12 and (HW.playerRank(sim, life) > 0 or life.flags.licensed or life.flags.awakened or life.battle) then
				table.insert(hunter, life.age)
			end
			clear()
		end
		plain += cards
		most = math.max(most, cards)
		for _, m in MOMENTS do
			if life.alive and not kid.did(life, m[1]) and not (m[1] == "siren" and (life.year or 0) < 2) then
				table.insert(wrong, "no " .. m[1] .. " in life " .. i)
			end
		end
		if i <= LATER then
			-- (what comes back, later. Grown years cost twenty times as much as a child's: a few lives do)
			while life.alive and life.age < 24 do
				life.stats.vitality = math.max(life.stats.vitality, 70)
				Loader.ageUp(sim, life)
				clear()
			end
		end
		for _, role in { "pal", "rival" } do
			local rel = pack.lifeStory.cast(sim, life, role)
			local n, text = nil, nil
			if rel then
				n, text = pack.lifeStreet.line(life, role, rel)
			end
			if n and pack.lifeStreet.SAY[role][n][1].kid then
				said += 1
				if string.find(text, "{", 1, true) then
					table.insert(wrong, text)
				end
			end
		end
	end
	check(had >= LIVES * 3 - 2, string.format("three moments in each of %d lives (%d in all)", LIVES, had), had)
	check(#wrong == 0, "each at its age, with this life's own people in it", wrong[1])
	local seen = 0
	for _ in versions do
		seen += 1
	end
	local all = 0
	for _ in Plays.byId do
		all += 1
	end
	check(seen >= math.min(all - 1, LIVES), string.format("%d of the %d versions were dealt", seen, all))
	check(#undone == 0, "what you did is on the life", undone[1])
	check(#hunter == 0, "nothing of a Hunter before twelve", hunter[1])
	check(plain / LIVES <= 28, string.format("%.1f plain cards before twelve, a life (%d at most in one)", plain / LIVES, most))
	check(notes > LIVES * 0.5, "whoever came for you says so on Rank Day", notes)
	check(stood >= notes, "and stands in the hall, with your friend", stood .. " of " .. notes)
	local e = 0
	for _, c in back do
		e += c
	end
	check(e >= LATER - 1, string.format("%d cards about it, years later, in %d lives", e, LATER))
	check(said >= LIVES, "the friend and the rival talk about it", said)

	-- 3. every one of the walks, with every ending it has: somebody who was there comes back once, says what you did and
	-- has something for you to wear; and the siren and the bell come back as a card about that very ending
	local none, given = {}, {}
	local walks, things = 0, 0
	for _, m in MOMENTS do
		for v, play in Plays[m[1]] do
			for n = 1, #play.ends do
				walks += 1
				local tag = play.id .. ", ending " .. n
				local life = sim:newLife({ seed = 5000 + walks * 31 })
				life.year, life.age = 6, m[2]
				life.queue, life.pending, life.scheduled = {}, play.id, {}
				for _, w in play.people do
					if w.role then
						pack.lifeStory.ensure(sim, life, w.role)
					end
				end
				if not sim:choose(life, n) then
					table.insert(none, tag .. ": can't be answered")
					continue
				end
				if m[1] ~= "street" then
					local card = nil
					for _, s in life.scheduled do
						card = if string.sub(s.event, 1, 8) == "ch_echo_" then sim.eventsById[s.event] else card
					end
					local words = card and sim:view(life) and card.text
					if not card then
						table.insert(none, tag .. ": no card comes of it")
					else
						life.pending = card.id
						life.age = 20
						words = sim:view(life).pending.text
						if string.find(words, "{", 1, true) then
							table.insert(none, tag .. ": " .. words)
						end
						life.pending = nil
					end
				end
				local text, who = nil, nil
				for age = 12, 16 do
					life.age = age
					local want = pack.lifeStreet.next(sim, life)
					if want and string.sub(want.key, 1, 4) == "kid:" then
						who = want.name
						text = pack.lifeStreet.answer(sim, life, want.key, 1, { entries = {} })
						-- (once: nobody says it twice)
						if pack.lifeStreet.answer(sim, life, want.key, 1, { entries = {} }) then
							table.insert(none, tag .. ": said twice")
						end
						break
					end
				end
				if not text or string.find(text, "{", 1, true) or not who then
					table.insert(none, tag .. ": nobody comes, or " .. tostring(text))
				else
					local row = pack.childhoodLater.row(life, m[1])
					local on = pack.wearables.isWearable(row.give) and table.find(life.wardrobe or {}, row.give) ~= nil
					for _, id in life.gear or {} do
						on = on or id == row.give
					end
					things += if on then 1 else 0
					if not on then
						table.insert(given, tag .. ": " .. tostring(row.give))
					end
				end
			end
		end
	end
	check(#none == 0, string.format("after each of the %d walks and endings somebody comes back for you", walks), table.concat(none, "; "))
	check(#given == 0, string.format("with something to wear (%d of %d)", things, walks), table.concat(given, "; "))

	-- 4. an old save: a life that began before there was any of this
	local life = V.startLife(ctx, V.newProfile("Yoon"), 999, {})
	life.kid, life.pending, life.queue = nil, nil, {}
	life.age = 12
	local ok, why = pcall(function()
		sim:view(life)
		for _ = 1, 6 do
			for _ = 1, 20 do
				if not life.pending then
					break
				end
				if not sim:choose(life, 1) then
					life.pending = nil
				end
			end
			Loader.ageUp(sim, life)
		end
	end)
	check(ok and kid.did(life, "siren") == nil, "an old save goes on, without what it never had", why)
	life.kid = "?"
	check(pcall(kid.state, life) and type(life.kid) == "table", "and a broken one is mended")
end

local function over()
	if fails > 0 then
		print("childhood_check: " .. fails .. " FAILED")
		process.exit(1)
	end
	print("childhood_check: all good")
	process.exit(0)
end
if what == "rules" then
	over()
end

-- ── the real server and client ──────────────────────────────────────────────
print("PLAYED")
local Rig = require("../tools/ui/rig")
local h = Rig.boot(process.args[2] or "pc", { pack = "BitLeveling" })
local function play()
	h.keepWalks = true
	h.startApp()
	local S = h.S
	local me, session = next(S.sessions)
	local sim, kid = S.sim, S.sim.pack.childhood
	local HW = S.Engine.HunterWorld
	local Client = h.require(h.clientRoot.Childhood)
	local Data = kid.plays
	session.openingFinished = true
	Client.STEP = 0.1 -- (ten pictures a second are enough for a test)
	local life: any = nil
	-- a life with that card up. again: somebody who has lived before
	local function begin(id: string, again: boolean?)
		life = S.sim:newLife({ seed = 77 })
		life.first = "Rowan"
		life.age, life.year = kid.AGES[Data.byId[id].moment], 9
		life.pending, life.queue, life.scheduled = nil, {}, {}
		for _, role in { "pal", "rival" } do
			sim.pack.lifeStory.ensure(sim, life, role)
		end
		life.kid = { again = again }
		life.pending = id
		session.profile.Data.life = life
		h.vtask.spawn(h.pushLife) -- (it waits until the screen is still, and this one won't be)
	end
	local function waitWalk(): any
		h.waitFor(function()
			return Client.now ~= nil and (Client.now.people ~= nil or Client.now.asking ~= nil)
		end, 20, "the walk never began")
		return Client.now
	end
	local pulls = 0
	-- walk it: straight at whatever the play asks for, as fast as a child runs, up onto things (no walls here: the
	-- pictures of tools/ingame walk round them)
	local function walk(X: any, choose: string, seconds: number): number
		local t, pulled = 0, -9
		while Client.now == X and t < seconds do
			-- (a bag to pull, a hand to take: the button, like anybody)
			if X.presser and t - pulled > 0.3 then
				pulled = t
				pulls += 1
				h.press("Press")
			end
			local ch = me.Character
			local r = ch and ch.PrimaryPart
			X.choose = choose
			if choose == "wait" and X.choice then
				-- (stands still: the time runs out)
			elseif r and X.target and X.at and not X.keysOff and not X.filming then
				local x, s, y = X.target()
				local at = r.CFrame.Position
				local to = X.world(x, s, (y or X.ground(x)) + 3 * X.size)
				local d = to - at
				local go = math.min(d.Magnitude, 20 * 0.1)
				if go > 0.01 then
					ch:PivotTo(ch:GetPivot() + d.Unit * go)
				end
			end
			h.wait(0.1)
			t += 0.1
		end
		return t
	end
	local function clean(): string?
		local pg = h.gui.Parent and h.gui
		local lighting = h.service("Lighting")
		if pg and pg:FindFirstChild("ChildhoodGui") then
			return "its screen is still there"
		end
		for _, n in { "ChildhoodSet" } do
			if h.service("Workspace"):FindFirstChild(n) then
				return n .. " is still there"
			end
		end
		if lighting:FindFirstChild("ChildhoodGrade") then
			return "its light is still there"
		end
		return nil
	end
	h.wait(1)
	local turn = 0
	for _, m in MOMENTS do
		for v, p in Data[m[1]] do
			turn += 1
			local n = turn % #p.ends + 1
			local choose = if m[1] == "siren" then ({ "a", "b", "door" })[n] elseif n == 1 then "a" elseif n == 2 then "b" else "wait"
			begin(p.id)
			local X = waitWalk()
			-- (nothing of a Hunter: no weapon in the hand, no rank, no moves, none of the fight's screens)
			local ch = me.Character
			local bad = nil
			if not ch or ch:GetAttribute("Child") ~= life.age then
				bad = "not a child's body"
			elseif ch:FindFirstChildOfClass("Tool") or ch:GetAttribute("HunterLive") or ch:GetAttribute("Weapon") or ch:GetAttribute("AbilityIdQ") then
				bad = "something of a Hunter on it"
			end
			-- (light enough for a phone)
			local parts = 0
			for _, c in X.place:GetDescendants() do
				parts += if c:IsA("BasePart") then 1 else 0
			end
			if parts < 100 or parts > 1500 then
				bad = parts .. " parts in the street"
			end
			local t = walk(X, choose, 170)
			h.wait(1)
			local d = kid.did(life, m[1])
			check(bad == nil and Client.now == nil and d ~= nil and d.n == n and life.pending ~= p.id, string.format("%s (%s): walked to ending %d of %d in %d seconds", p.id, p.game or "siren", n, #p.ends, t), bad or (d and "ending " .. d.n) or life.pending)
			local left = clean()
			check(left == nil and me.Character ~= ch, "  and nothing of it is left standing", left)
		end
	end
	local _ = HW

	-- skipped: at the start, and in the middle. The card is there
	for i, id in { "ch_siren_2", "ch_street_1", "ch_race_3" } do
		begin(id)
		local X = waitWalk()
		if i > 1 then
			walk(X, "a", 9)
		end
		h.press("Skip")
		h.waitFor(function()
			return Client.now == nil
		end, 10, "SKIP did nothing")
		h.wait(1.5)
		check(life.pending == id and kid.did(life, Data.byId[id].moment) == nil and #h.findAll("Choice") >= 1, id .. ": SKIP, and the card is there", life.pending)
		if h.has("SkipDialogue") then
			h.press("SkipDialogue")
			h.wait(0.3)
		end
		h.pickChoice()
		h.settle()
		check(kid.did(life, Data.byId[id].moment) ~= nil and life.pending ~= id, "  and answers the same thing", life.pending)
	end
	-- somebody who has lived before is asked
	begin("ch_siren_1", true)
	waitWalk()
	check(h.has("PlayIt") and h.has("ReadIt"), "lived before: PLAY IT or READ IT INSTEAD")
	h.press("ReadIt")
	h.waitFor(function()
		return Client.now == nil
	end, 10, "READ IT INSTEAD did nothing")
	h.wait(1)
	check(life.pending == "ch_siren_1" and #h.findAll("Choice") >= 1, "READ IT INSTEAD: the card", life.pending)
	begin("ch_siren_3", true)
	local X = waitWalk()
	h.press("PlayIt")
	h.waitFor(function()
		return X.people ~= nil
	end, 20, "PLAY IT did nothing")
	-- the client says it went back for somebody; the server saw where it stood
	h.wait(3)
	local res = h.call("chEnd", { n = 1 })
	check(res.ok and kid.did(life, "siren").n == 3, "who says they were there and wasn't gets the ending that asks for nothing", kid.did(life, "siren") and kid.did(life, "siren").n)
	h.wait(3)
	check(Client.now == nil and clean() == nil, "  and the street comes down", clean())
	-- the street can't be built: the card
	begin("ch_street_2")
	life.kid.seen = "ch_street_2" -- (left in the middle, last time)
	h.pushLife()
	h.wait(2)
	check(Client.now == nil and #h.findAll("Choice") >= 1, "left in the middle last time: the card is there")
	-- the server's half, when somebody goes
	begin("ch_street_3")
	waitWalk()
	local SC = h.require(h.serverRoot.HunterLive.Childhood)
	SC.drop(me)
	h.wait(3)
	local n = 0
	for _, c in h.service("Workspace"):GetChildren() do
		if string.sub(c.Name, 1, 9) == "Childhood" then
			n += 1
		end
	end
	check(n == 0 and Client.now == nil, "gone in the middle: street and all come down", n)
end
local good, why = pcall(Rig.run, h, play)
if not good then
	check(false, "the game ran", why)
end
over()
