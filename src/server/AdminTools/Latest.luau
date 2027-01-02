--[[
	WHAT IS NEW, ONE PRESS AWAY (the mod menu's page "New", server). Things that come by themselves
	only now and then in a life, brought about at once, so each of them can be looked at.

		L = Latest.new(env)      L.ops.<op>(who, payload) -> error?, words?      L.catalog(cat)

	street   somebody in the walked city has a story for you, a "!" over them   (HunterLive/LifePeople)
	road     one of your people walks up and tells you about a land: the sky, Jeju, the steppe, Kettlehorn   (HunterLive/RoadOut)
	power    you are asked which power to keep                                  (HunterLive/KeepPower)
	streets  how the part of the city you stand in is: chaos, uneasy, calm      (HunterLive/CityOrder, Fallout)
	leave    a Gate beside you that nobody goes to if you press LEAVE IT          (HunterLive/CityOrder)
	dailySeven   day seven of the daily reward, the next time they join         (server/init dailyCheck)
	isle     Saltwind Island as a story, from any of its four acts, or one of its films at once: the island
	         opens, you are taken there, and what comes before that act is over (HunterLive/IslandActs)
	measure  the Monarchs against the Measure, act one: its first card, its halls, its boss, or the raid after it
	         (act = 2: The Debt, the same four)
	         (Games/BitLeveling/MeasureArc, HunterLive/Measure)
	carnival the Night Carnival's story: the card it stands at, or the card of one of its two Gates (Games/BitLeveling/Carnival)
	skyStory the Shattered Sky's story in a life: the card it stands at, or its last question (Games/BitLeveling/SkyStory)
	childhood  one of the three walked moments of a childhood, for a life of any age (Games/BitLeveling/Childhood,
	         HunterLive/Childhood)
	kidBack  whoever finds you in the city for what you did as a child: who = pal, bo, pip, kin, ryu, hunter, warden, rival
	school   what somebody at school wants out of a Gate, from 12 to 17: one of the four stories from its first card, or an
	         E-rank's Gate with something of theirs in it (Games/BitLeveling/AfterSchool, HunterLive/AfterSchool)
	gotAway  the one that got away: its first coming, its signs, its strike, its card and its den (HunterLive/GotAway)
	down     you go down, or whoever stands nearest does: the clock, the ring, and being helped up (HunterLive/Downed)
	levelerWay  the Leveler's own rules: today's three, one of them done, a wall reached or broken (HunterLive/Leveler)
	heir     THE SYSTEM's heir, on the account until "away": a step, a trial's Gate, a mission's, a roll (HunterLive/Authority)
	The stories you play and the glowing cards are ordinary cards: `catalog` lists them, and the menu
	starts them with the op every card is started with (event).
]]

local Latest = {}

Latest.KIND = { story = "Story", turn = "Turning point", family = "Family", loss = "Loss", wonder = "Once in a life", crown = "The top" }
Latest.STREETS = { chaos = 100, uneasy = 45, calm = 0 }

function Latest.new(env: any): any
	local S, sim, Content = env.S, env.sim, env.Content
	local L: any = { ops = {}, tests = {} }
	local ops = L.ops

	local function live(who: any): (any, any)
		local HL = S.HunterLive
		local ch = who.target.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		local out = HL and root and ch:GetAttribute("HunterLive") == true
		return if out then HL else nil, root
	end
	local OUT = "Walk the city first."

	L.tests.street = true
	function ops.street(who: any, a: any): (string?, string?)
		local HL = live(who)
		local people, pack, life = HL and HL.people, sim.pack, who.data.life
		if not people or not pack.streetTales or not pack.tales then
			return OUT
		end
		local D = HL.dungeons
		if D and D.of(who.target) then
			return "Not inside a Gate."
		end
		env.clearBusy(life)
		life.run, life.queue, life.playedAt = nil, {}, nil
		-- (each of them again, and the next one now)
		local st = pack.tales.state(life)
		st.street = st.street or {}
		st.street.at = nil
		local all, was = pack.streetTales.LIST, 0
		for i, row in all do
			life.history[row.first] = nil
			was = if row.id == L.last then i else was
		end
		local pick = all[was % #all + 1]
		for _, row in all do
			pick = if row.first == a.id then row else pick
		end
		st.street.next = pick.id
		people.drop(who.target)
		people.skip[who.target], people.nextFor[who.target] = nil, 0
		local ok, one = pcall(people.start, who.target)
		-- (somebody your own story sent comes before a stranger: for this once they wait. And where there was no
		-- room for one of them, the street is asked again: it looks at eight corners each time, not at all of them)
		for _ = 1, 24 do
			if not ok or (type(one) == "table" and one.want.card) then
				break
			end
			if type(one) == "table" then
				people.skip[who.target].keys[one.want.key] = true
				people.drop(who.target)
			end
			ok, one = pcall(people.start, who.target)
		end
		if not ok or type(one) ~= "table" or not one.want.card then
			people.drop(who.target)
			return "Nobody could stand near you here. Walk on a bit and press it again."
		end
		L.last = one.want.card -- (pressed again: the one after)
		return nil, one.want.name .. " has a story for you. Look for the blue \"!\"."
	end

	-- one of their own people walks up and tells them about a land (Games/BitLeveling/RoadOut)
	L.tests.road = true
	function ops.road(who: any, a: any): (string?, string?)
		local HL = live(who)
		local people, pack, life = HL and HL.people, sim.pack, who.data.life
		local road = pack.roads and (pack.roads.byId[a.to] or pack.roads.LIST[1])
		if not people or not road then
			return OUT
		elseif HL.dungeons and HL.dungeons.of(who.target) then
			return "Not inside a Gate."
		elseif not (HL.roads and HL.roads.open(road.to)) then
			return "No boat goes there just now."
		end
		env.clearBusy(life)
		life.run, life.queue = nil, {}
		life.rd = if type(life.rd) == "table" then life.rd else { at = 0, told = {}, who = {}, paid = {} }
		life.rd.ask = road.id
		people.drop(who.target)
		people.skip[who.target], people.nextFor[who.target] = nil, 0
		local ok, one = false, nil
		for _ = 1, 30 do
			ok, one = pcall(people.start, who.target)
			if not ok or (type(one) == "table" and one.want.travel == road.to) then
				break
			elseif type(one) == "table" then
				-- (somebody else had a word for them: for this once they wait)
				people.skip[who.target].keys[one.want.key] = true
				people.drop(who.target)
			end
		end
		if not ok or type(one) ~= "table" or one.want.travel ~= road.to then
			people.drop(who.target)
			life.rd.ask = nil
			return "Nobody of theirs could stand near you here. Walk on a bit and press it again."
		end
		return nil, one.want.name .. " walks up to you. Talk to them."
	end

	L.tests.power = true
	function ops.power(who: any): (string?, string?)
		local HL = live(who)
		local K = HL and HL.power and HL.power.keep
		local P = env.mod("Progression")
		local class = env.classOf(who.data.life)
		if not HL then
			return OUT
		elseif not K or not P or not class then
			return "Give them a class first."
		end
		local st = P.clean(who.data.hlProg)
		who.data.hlProg = st
		local key = P.classKey(class)
		local have = type(st.keep) == "table" and type(st.keep[key]) == "table" and #st.keep[key] or 0
		local need = K.P.KEEP_AT[have + 1]
		if not need then
			-- (all of them are picked: from the start again)
			st.keep[key], have, need = nil, 0, K.P.KEEP_AT[1]
		end
		if P.levelOf(tonumber(st.xp) or 0) < need then
			st.xp = P.totalFor(need)
		end
		K.hurry(who.target)
		env.tools.refresh(who.target, who.session, nil)
		return nil, "Pick a power you keep in every Gate. It comes up in a moment."
	end

	L.tests.beast = true
	function ops.beast(who: any, a: any): (string?, string?)
		local HL = live(who)
		local up = HL and HL.upgrades
		local P = env.mod("Progression")
		local R = env.mod("Rides")
		local class = env.classOf(who.data.life)
		if not HL then
			return OUT
		elseif not up or not P or not R or not class then
			return "Give them a class first."
		end
		local st = P.clean(who.data.hlProg)
		who.data.hlProg = st
		local need = if a.great == true then R.GREAT else R.FIRST
		if P.levelOf(tonumber(st.xp) or 0) < need then
			st.xp = P.totalFor(need)
		end
		env.tools.refresh(who.target, who.session, nil)
		local b = up.beastOf(who.session)
		if not b then
			return if up.classKey(who.session) == up.FLY_CLASS then (if a.great == true then nil else "A Mage has no beast: a Mage flies, from Level 250.") else "Give them a class first.",
				if a.great == true then "A Mage flies: press V." else nil
		end
		-- (the first one: also for somebody who has the great one already it's the level that says which)
		up.getOff(who.target, who.session)
		local r = up.callBeast(who.target, who.session)
		return if r.ok then nil else r.error, if r.ok then (b.name .. " is here. V lets it go and calls it again.") else nil
	end

	L.tests.streets = true
	function ops.streets(who: any, a: any): (string?, string?)
		local HL, root = live(who)
		local to = Latest.STREETS[a.how]
		if not HL or not HL.order then
			return OUT
		elseif not to then
			return "Chaos, uneasy or calm."
		end
		local _, Map = env.cityMods()
		local district = Map and Map.districtAt(root.Position)
		if not district then
			return "Not here: go into a part of the city."
		end
		HL.order.shake(district.id, -100)
		if to > 0 then
			HL.order.shake(district.id, to, "the Gate you let go", root.Position)
		end
		-- (and in the life: the News, CHOICES, what people say)
		local life, F = who.data.life, sim.pack.fallout
		if F then
			F.shake(sim, life, life.district, -100, nil, nil)
			if to > 0 then
				F.shake(sim, life, life.district, to, "this street", nil)
			end
			env.pushLife(who.target, who.session, nil, nil)
		end
		return nil, (district.name or "This part of the city") .. (if to == 0 then " is calm again." elseif to >= 90 then " is in chaos. Look around you." else " is uneasy.")
	end

	-- going down and being helped up (HunterLive/Downed): you, or the nearest of the city's people or Hunters.
	-- Yours costs what it costs without the menu too: "Put my life back" is there for that
	L.tests.down = true
	function ops.down(who: any, a: any): (string?, string?)
		local HL, root = live(who)
		local Npcs = HL and HL.npcs
		if not HL or not Npcs then
			return OUT
		end
		if a.who ~= "near" then
			local hum = who.target.Character:FindFirstChildOfClass("Humanoid")
			if not hum or hum.Health <= 0 or who.target.Character:GetAttribute("Down") then
				return "Already down."
			end
			hum.Health = 0
			return nil, "Down. Somebody near can help you up while the clock runs."
		end
		local D = HL.dungeons
		local inst = D and D.of(who.target)
		local best, bd, folk = nil, 60, false
		local function look(list: { any }, ofFolk: boolean)
			for _, o in list do
				local rr = o.model and o.model.Parent and (o.model.PrimaryPart or o.model:FindFirstChild("HumanoidRootPart"))
				if rr and o.hum and o.hum.Health > 0 and not o.knocked and o.state ~= "down" and o.dungeon == (inst and inst.id) and (ofFolk or o.ally or o.falls) then
					local d = (rr.CFrame.Position - root.CFrame.Position).Magnitude
					if d < bd then
						best, bd, folk = o, d, ofFolk
					end
				end
			end
		end
		look(Npcs.responders, false)
		if not inst then
			look(Npcs.civilians, true)
		end
		if not best then
			return "Nobody within 60 studs. Go where people are."
		end
		if folk then
			Npcs.knockDown(best)
		else
			Npcs.hurtAlly(best, 1e9)
		end
		return nil, "Somebody near you is down. Walk up and hold the button."
	end

	-- what walks behind you (client/SmallFriend): on your hand at once
	L.tests.friend = true
	function ops.friend(who: any, a: any): (string?, string?)
		local tern = a.who == "tern"
		local life, id, wear = who.data.life, if tern then "wr_little_tern" else "wr_little_grandfather", sim.pack.wearables
		if not life or not life.alive or not wear or not (sim.pack.gear and sim.pack.gear[id]) then
			return "Start a life first."
		end
		local function on(): boolean
			for _, one in life.gear or {} do
				if one == id then
					return true
				end
			end
			return false
		end
		local why = nil
		if not on() then
			if not table.find(life.wardrobe or {}, id) then
				sim:giveGear(life, id, {})
			end
			if not on() then
				local ok, words = wear.equip(sim, life, id)
				why = if ok then nil else words
			end
		end
		env.pushLife(who.target, who.session, nil, nil)
		if why then
			return why
		end
		return nil, if tern then "Put on. Look up, and then stand still." else "Put on. Walk a few steps and look behind you."
	end

	-- (its card's LEAVE IT: the city would roll whether somebody else goes, here nobody does)
	function ops.leave(who: any): (string?, string?)
		local HL, root = live(who)
		local D = HL and HL.dungeons
		if not HL or not HL.order then
			return OUT
		elseif D and D.of(who.target) then
			return "Not inside a Gate."
		end
		local site, best = nil, math.huge
		for _, sd in HL.sites or {} do
			local d, taken = (sd.pos - root.Position).Magnitude, false
			for _, other in HL.incidents or {} do
				taken = taken or other.site == sd
			end
			if not taken and d > 30 and d < best then
				site, best = sd, d
			end
		end
		local inc = site and HL.spawn({ site = site, kind = "gate", rank = math.clamp((env.rankOf(who.data.life) or 1) - 1, 1, 4) })
		if not inc then
			return "No free spot for a Gate here."
		end
		inc.nobody = true
		return nil, string.format("A Gate opens at %s. Walk up to it and press LEAVE IT: it breaks in about a minute.", tostring(inc.label))
	end

	-- the small quest that wakes an S-rank's form (Hunter/Forms.QUEST): from its start, at its boss, or done
	L.tests.wake = true
	function ops.wake(who: any, a: any): (string?, string?)
		local HL, life = live(who), who.data.life
		local F = HL and HL.power and HL.power.reigns and HL.power.reigns.forms
		if not F then
			return OUT
		end
		if a.to == "start" then
			F.sleep(who.session)
		elseif a.to == "boss" then
			F.sleep(who.session)
			life.hlForm = { at = #F.Data.QUEST, k = 0 }
		else
			F.wake(who.session)
		end
		local word = if a.to == "start" then "The quest starts again." elseif a.to == "boss" then "Only the boss is left: fight one down to half." else "The form is awake: Z."
		return nil, word .. (if (env.rankOf(life) or 0) < 6 then " It needs S-rank: set that too." else "")
	end

	-- the Arch Monarch's six elements lit at once, while the form is on: its ultimate becomes Six Living Lands
	L.tests.archLit = true
	function ops.archLit(who: any, _a: any): (string?, string?)
		local HL = live(who)
		local F = HL and HL.power and HL.power.reigns and HL.power.reigns.forms
		if not F then
			return OUT
		elseif not F.arch.all(who.target, who.session) then
			return "Take the Arch Monarch's form first: Z."
		end
		return nil, "All six are lit. G is Six Living Lands."
	end

	-- the Night Carnival's story, whoever's life it is: the card it stands at, or one of its two Gates' cards
	-- (its halls and its host without the story: the row's other buttons, op gateIn)
	L.tests.carnival = true
	function ops.carnival(who: any, a: any): (string?, string?)
		local cv, life = sim.pack.carnival, who.data.life
		if not cv then
			return "This game has no Carnival."
		elseif life.run then
			return "They're on an expedition."
		elseif (life.age or 0) < 6 then
			return "The fair comes when you are six."
		end
		local to = if a.to == "maze" then "a18" elseif a.to == "ring" then "a29" else nil
		if to and not cv.rank(life) then
			return "Only a grown Hunter with a license goes in there. Set a rank first."
		end
		env.clearBusy(life)
		life.queue = {}
		if not cv.has(life) or life.cv.fin then
			cv.begin(life)
		end
		if to then
			life.cv.at = to
		else
			-- (the years before this one are remembered)
			cv.skipTo(sim, life, sim.newReport())
		end
		local card = cv.byId[life.cv.at]
		life.cv.due = math.min(life.cv.due or life.age, life.age)
		local report, err = sim:forceEvent(life, cv.cardOf(life, card))
		if not report then
			return err
		end
		return nil, "The card is waiting in your life: " .. card.title .. "."
	end

	-- the Shattered Sky's story, whoever's life it is: the card it stands at, or its last question
	L.tests.skyStory = true
	function ops.skyStory(who: any, a: any): (string?, string?)
		local sy, life = sim.pack.skyStory, who.data.life
		if not sy then
			return "This game has no story of the Sky."
		elseif life.run then
			return "They're on an expedition."
		elseif (life.age or 0) < 14 then
			return "The story of the Sky begins at fourteen."
		end
		local cv = sim.pack.carnival
		if cv and cv.has(life) and not life.cv.fin then
			return "This life has the Night Carnival's story. One long story a life."
		end
		env.clearBusy(life)
		life.queue = {}
		if not sy.has(life) or life.sy.fin then
			sy.begin(life)
		end
		if a.to == "end" then
			life.sy.at = "a29"
		else
			-- (the years before this one are remembered)
			sy.skipTo(sim, life, sim.newReport())
		end
		local card = sy.byId[life.sy.at]
		life.sy.due = math.min(life.sy.due or life.age, life.age)
		local report, err = sim:forceEvent(life, "sy_" .. card.id)
		if not report then
			return err
		end
		return nil, "The card is waiting in your life: " .. card.title .. "."
	end

	-- a moment of a childhood, walked: at five, eight or eleven, whichever street. A grown life remembers it
	L.tests.childhood = true
	function ops.childhood(who: any, a: any): (string?, string?)
		local kid, life = sim.pack.childhood, who.data.life
		if not kid then
			return "This game has no childhood to walk."
		elseif life.run then
			return "They're on an expedition."
		end
		local list = kid.plays[tostring(a.moment or "siren")] or kid.plays.siren
		local play = list[math.clamp(math.floor(tonumber(a.v) or 1), 1, #list)]
		env.clearBusy(life)
		life.queue = {}
		local k = kid.state(life)
		k.seen, k.did[play.moment] = nil, nil
		k.again = a.ask == true or nil
		if life.history then
			life.history[play.id] = nil
		end
		local report, err = sim:forceEvent(life, play.id)
		if not report then
			return err
		end
		return nil, "It begins on your life screen" .. (if live(who) then ": press LIFE." else ".")
	end

	-- who finds you in the city later, for what you did as a child (Games/BitLeveling/ChildhoodLater). who: one of
	-- BACK. Their day is put into this life as it has to be for them to come, unless it already is
	local BACK = {
		pal = { m = "street", role = "pal" }, rival = { m = "race", role = "rival" }, hunter = { m = "siren", n = 1 }, warden = { m = "siren", n = 3 },
		bo = { m = "siren", v = 1, n = 2 }, pip = { m = "siren", v = 2, n = 2 }, kin = { m = "siren", v = 3, n = 2, role = "kin" }, ryu = { m = "siren", v = 4, n = 2 },
	}
	L.tests.kidBack = true
	function ops.kidBack(who: any, a: any): (string?, string?)
		local HL = live(who)
		local people, life, kid = HL and HL.people, who.data.life, sim.pack.childhood
		local row = BACK[a.who]
		if not people then
			return OUT
		elseif not kid or not sim.pack.childhoodLater or not row then
			return "Nobody by that name."
		elseif (life.age or 0) < 12 then
			return "They find you when you're a Hunter. Be twelve or older first."
		elseif HL.dungeons and HL.dungeons.of(who.target) then
			return "Not inside a Gate."
		end
		env.clearBusy(life)
		life.run, life.queue, life.playedAt = nil, {}, nil
		if row.role then
			sim.pack.lifeStory.ensure(sim, life, row.role)
		end
		local k = kid.state(life)
		local d = kid.did(life, row.m)
		if not d or (row.n and d.n ~= row.n) or (row.v and d.v ~= row.v) then
			local v = row.v or (d and d.v) or 1
			k.did[row.m] = { n = row.n or 1, v = v, age = kid.AGES[row.m], hunter = kid.plays[row.m][v].hunter, how = "menu" }
		end
		k.back = type(k.back) == "table" and k.back or {}
		k.back[row.m], k.first = nil, row.m
		people.drop(who.target)
		people.skip[who.target], people.nextFor[who.target] = nil, 0
		local ok, one = false, nil :: any
		for _ = 1, 24 do
			-- (it looks at eight corners each time, not at all of them)
			ok, one = pcall(people.start, who.target)
			if not ok or one then
				break
			end
		end
		k.first = nil
		if not ok or type(one) ~= "table" or one.want.key ~= "kid:" .. row.m then
			people.drop(who.target)
			return "Nobody could stand near you here. Walk on a bit and press it again."
		end
		k.first = row.m -- (until you've talked)
		return nil, one.want.name .. " is looking for you. Walk up to them and talk."
	end

	-- somebody at school wants something out of a Gate: s which of the four, gate: straight into one with it (n: which answer)
	L.tests.school = true
	function ops.school(who: any, a: any): (string?, string?)
		local X, life = sim.pack.afterSchool, who.data.life
		if not X then
			return "This game has no school."
		elseif (life.age or 0) < 12 or not life.flags.licensed then
			return "It's for a Hunter with a license. Be twelve or older first."
		elseif life.run then
			return "They're on an expedition."
		end
		local id = if X.STORIES[a.s] then a.s else "band"
		local step = if a.step == 2 then 2 else 1
		env.clearBusy(life)
		life.queue = {}
		local st: any = { s = id, step = step, ans = if step == 2 then { 1 } else {}, res = if step == 2 then { 2 } else {}, done = {}, n = 0, open = true }
		life.asch = st
		local young = life.age <= 17
		if a.gate then
			local n = math.clamp(math.floor(tonumber(a.n) or 1), 1, 3)
			local ask = X.STORIES[id].asks[step][n]
			if not ask then
				return "That answer asks for nothing."
			end
			env.tools.gates.leaveOld(who.target)
			st.ans[step], st.open, st.ask = n, nil, table.clone(ask)
			local err = select(1, env.tools.gates.ops.gateIn(who, { rank = 1, goal = "clear", layout = "linear", turn = nil }))
			if err then
				return err
			end
			return nil, "The note says what there is to do." .. (if young then "" else " (The card after it only comes up to 17.)")
		end
		local report, err = sim:forceEvent(life, "as_" .. id .. "_" .. step)
		if not report then
			return err
		end
		return nil, "The card is waiting in your life." .. (if young then "" else " (The ones after it only come up to 17.)")
	end

	-- the one that got away (HunterLive/GotAway): a Gate where it comes at once, or its cards. id: which of the
	-- twelve ("next": the one after this life's), else the one this life has
	L.tests.gotAway = true
	function ops.gotAway(who: any, a: any): (string?, string?)
		local GA, HL, life = sim.pack.gotAway, S.HunterLive, who.data.life
		local D = HL and HL.dungeons
		if not (GA and D and D.gotAway) then
			return "The city isn't running."
		elseif (life.age or 0) < 12 then
			return "It comes to a Hunter with a license. Be twelve or older first."
		end
		env.tools.gates.leaveOld(who.target)
		env.clearBusy(life)
		life.queue = {}
		local to = if GA.MENU[a.to] then a.to else "e"
		local row = GA.menu(life, to, a.id, D.gotAway.gatesOf(life))
		local rank = GA.MENU[to].rank
		if (env.rankOf(life) or 0) < rank then
			env.Admin.lifeOps.rank(life, { rank = rank }, { player = who.target, session = who.session, data = who.data })
			env.clearBusy(life)
			life.queue = {}
		end
		if to == "c" or to == "den" then
			GA.person(sim, life)
			local report, err = sim:forceEvent(life, GA.cardId(life, if to == "c" then "c" else "b"))
			if not report then
				return err
			end
			return nil, row.name .. ": the card is waiting in your life."
		end
		local err = select(1, env.tools.gates.ops.gateIn(who, { rank = rank, goal = "clear", layout = "linear", turn = nil }))
		local inst = D.of(who.target)
		if err or not inst then
			return err or "The Gate won't open."
		end
		inst.gaPlan = { player = who.target, life = life, what = if to == "d" then "strike" else to }
		if to ~= "e" then
			D.gotAway.hallFor(inst, 2)
		end
		env.tools.gates.toRoom(who.target, if to == "e" then "boss" else 2)
		return nil, row.name .. (if to == "e" then ": it comes when this Gate's boss is down." elseif to == "sign" then ": its marks are in this hall once it is clear." else ": it strikes when half of this hall is down.")
	end

	-- the Measure, act one: from its first card, from the way in, at the Weigher himself, or as the raid
	L.tests.measure = true
	function ops.measure(who: any, a: any): (string?, string?)
		local HL = live(who)
		local measure = HL and HL.upgrades and HL.upgrades.measure
		local D = HL and HL.dungeons
		if not (measure and D) then
			return OUT
		end
		local to, life = tostring(a.to or "card"), who.data.life
		if to == "call" then
			-- (wherever they are, a Gate too: one of the four may come again today)
			life.flags = life.flags or {}
			measure.Arc.last.menu(life, to)
			measure.call.tell(who.target, life)
			return nil, "A Monarch will come if they call. At a boss, hold FORM."
		end
		if life.run then
			return "They're on an expedition."
		end
		local old = D.of(who.target)
		if old then
			pcall(D.abandon, old)
		end
		env.clearBusy(life)
		life.flags = life.flags or {}
		life.flags.licensed = true
		-- (act 2, The Debt: its own cards, halls and boss)
		local debt = tonumber(a.act) == 2
		if to == "halls" then
			life.flags[if debt then "td_filmed" else "tm_filmed"] = nil -- (its opening again as well)
		end
		local card = if to == "card" then "tm_number" elseif to == "raid" then "tm_again" else "tm_centre"
		if debt then
			card = if to == "card" then "td_name" elseif to == "raid" then "td_again" else "td_ledger"
		end
		-- (act 3, Kings Without Worlds: `king` who it is, `pact` "trust", "pay" or "away")
		local kings = tonumber(a.act) == 3 and measure.Arc.kings or nil
		if kings then
			card = kings.menu(life, to, a.king, a.pact)
		end
		-- (act 4, The Climb: `floor` which one; its raid is that floor again)
		local climb = tonumber(a.act) == 4 and measure.Arc.climb or nil
		local floor = math.clamp(math.floor(tonumber(a.floor) or 1), 1, 5)
		if climb then
			card = if to == "card" then "tc_go_1" elseif to == "raid" then "tc_again_" .. floor else "tc_go_" .. floor
		end
		-- (act 5, Nobody's Number: some of its rows are only a card)
		local last = tonumber(a.act) == 5 and measure.Arc.last or nil
		if last then
			card = last.menu(life, to)
		end
		life.history[card] = nil
		local r = measure.open(who.target, who.session, card)
		if not r.ok then
			return r.error
		elseif to == "card" then
			return nil, "The morning is waiting in your life."
		elseif last and card ~= "te_door" and card ~= "te_again" then
			return nil, "Its card is waiting in your life."
		end
		-- (its first choice is the way in)
		local ok, went = pcall(S.handlers.choose, who.target, who.session, { index = 1 })
		if not ok or not life.battle then
			return "Its Gate won't open: " .. string.sub(tostring(if ok then type(went) == "table" and went.error or "no fight" else went), 1, 120)
		end
		if not D.of(who.target) and not HL.enterDungeon(who.target, who.session) then
			life.battle = nil
			return "Its Gate won't open."
		end
		if to == "boss" then
			local err = env.tools.gates.toRoom(who.target, "boss")
			if err then
				return err
			end
			return nil, if climb then climb.FLOORS[floor].name .. ". " .. climb.TIPS[climb.FLOORS[floor].own][1] elseif kings then "The Plumb Line. Stand between its lines." elseif debt then "The Auditor. Never the same move twice." else "The Weigher. Hit him from both sides of the white line."
		end
		return nil, if climb then "The stair: floor " .. floor .. (if to == "raid" then ", again." else ".") elseif to == "raid" then "The raid: the same halls, and more in them." elseif last then "The last step, and the door." elseif kings then "A finished world: three halls, and the Plumb Line." elseif debt then "The Ledger Halls: three of them, and the Auditor." else "The exam center, folded: three halls, and the Weigher."
	end

	-- THE SYSTEM (server/HunterLive/Beneath): `to` "arm": its weapon for their class, in the hand; "quest": its hidden quest, in this Gate or the next; "found": the next Gate they win has the way down behind its boss;
	-- "down": its first stretch; "doors": in front of the doors; "boss": the film, and the fight
	L.tests.beneath = true
	function ops.beneath(who: any, a: any): (string?, string?)
		local HL = live(who)
		local D = HL and HL.dungeons
		local B = D and D.beneath
		if not B then
			return OUT
		end
		local to, life = tostring(a.to or "down"), who.data.life
		if to == "ready" then
			-- (whoever goes down there has every star, move and piece of gear of their class, and Level 700)
			local class = env.classOf(life) or "fighter"
			local Sub, P, Ladder = env.mod("Subclasses"), env.mod("Progression"), env.mod("Ladder")
			local key = P.classKey(class)
			local st: any = who.data.hlProg
			local tier = st and st.up and tonumber(st.up[key]) or 0
			local own = if st then Ladder.subclassOf(st, key, P, Sub) else nil
			local crown = own and Sub.byId[own]
			crown = if crown and crown.monarch then crown else nil
			for _, s in Sub.list do
				if P.classKey(s.class) == key and s.monarch then
					crown = crown or s
				end
			end
			if not crown then
				return "Give them a class first."
			end
			if life.run or D.of(who.target) then
				return "Not while they're in a Gate."
			end
			-- (who wears a crown already keeps it, and how high it is, and the Arch Monarch's wings with it: until January 2027
			-- everybody under Level 600 got the first crown of their class at SS+ here, and the wings were gone)
			local said = ""
			if tier >= 2 then
				st.xp = math.max(st.xp or 0, P.totalFor(700))
				;(require(script.Parent:WaitForChild("Climb")) :: any).sky(st, key, crown, P)
				said = "Your own crown stays."
			else
				local err, words = env.tools.ops.monarch(who, { id = crown.monarch.id, tier = 2 })
				if err then
					return err
				end
				said = tostring(words)
				st = who.data.hlProg
				st.xp = math.max(st.xp or 0, P.totalFor(700))
			end
			-- (and the form on Z is awake and full: its quest is another evening's)
			pcall(function()
				local F = S.HunterLive.power.reigns.forms
				F.wake(who.session)
				F.gauge(who.session, 100)
			end)
			return nil, "Ready: Level 700, everything of their class. " .. said
		end
		-- (nobody is put down there with a Hunter who falls at the first blow)
		local function strong()
			if (env.mod("Progression").levelOf((who.data.hlProg or {}).xp or 0)) < 600 then
				ops.beneath(who, { to = "ready" })
			end
		end
		if to == "arm" then
			-- (the weapon of their class as it is handed over down there, finished, and straight into the hand)
			local Gate = require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("BeneathGate")) :: any
			local base = Gate.ARM[env.classOf(life) or ""]
			if not base then
				return "Give them a class first."
			end
			if life.run or D.of(who.target) then
				return "Not while they're in a Gate."
			end
			life.flags = life.flags or {}
			life.flags.armFinished = true
			-- (the one they have already, if they do: nobody could sell a second)
			local Weapons, id = env.mod("Weapons"), nil
			for _, x in { (life.gear or {}).weapon or false, table.unpack(life.stash or {}) } do
				id = id or (x and Weapons.parse(x) == base and x or nil)
			end
			id = id or env.mod("Forge").finished(base, Gate.STARS, false)
			sim:giveGear(life, id, {}, true)
			return nil, tostring(Content.gear[id] and Content.gear[id].name or base) .. " is in your hand."
		end
		if to == "quest" then
			local inst = D.of(who.target)
			if inst then
				return if B.way.give(inst) then nil else "Not in this Gate. Try an ordinary one.", "The hidden quest is here."
			end
			B.way.forceQuest = true
			return nil, "It comes in your next Gate, after the first room."
		end
		if to == "found" then
			strong()
			-- (a Gate that is won already: its way out is gone, and then it comes. Nobody fights a boss to see a wall move)
			B.way.force = true
			local err = env.tools.ops.wayGate(who, { doors = true })
			if err then
				B.way.force = false
			end
			return err, "You have just won a Gate. Now look for the way out."
		end
		if life.run then
			return "They're on an expedition."
		end
		if to == "ending" or to == "all" then
			if D.of(who.target) then
				return "Not while they're in a Gate."
			end
			if to == "all" then
				B.show(who.target, { "system", 47 }, { "systemend", 13.6 })
				return nil, "From the doors to the end of it."
			end
			B.show(who.target, { "systemend", 13.6 })
			return nil, "How it ends."
		end
		local old = D.of(who.target)
		if old then
			pcall(D.abandon, old)
		end
		env.clearBusy(life)
		strong()
		life.flags = life.flags or {}
		life.flags.licensed = true
		local err = B.way.enter(who.target)
		if err then
			return err
		end
		-- (into the fight, and on to its powers, its failure or its last sphere)
		local later = if to == "powers" or to == "breaks" or to == "last" then to else nil
		to = if later then "boss" else to
		if to == "boss" or to == "doors" then
			if a.film or later == "last" then
				life.flags.bn_saw_systemend = nil
			end
			if a.film then
				life.flags.bn_saw_system = nil
			end
			local inst = D.of(who.target)
			inst.noFilm = to == "boss"
			local bad = env.tools.gates.toRoom(who.target, if to == "boss" then "boss" else 3)
			if bad then
				return bad
			end
			inst.systemSkip = later
			local at = inst.layout.doorsAt
			if to == "doors" and at then
				pcall(function()
					who.target.Character:PivotTo(CFrame.new(at.Position + Vector3.new(0, 4, 48)))
				end)
			end
			return nil, if later then ({ powers = "THE SYSTEM stands up.", breaks = "THE SYSTEM breaks apart.", last = "The last sphere. Break its core." })[later] elseif to == "boss" then "THE SYSTEM." else "Walk up to the doors."
		end
		return nil, "No Record: the first stretch."
	end

	-- ── the Leveler's own rules, and THE SYSTEM's heir (Hunter/Leveler, Hunter/Authority; docs/LEVELER.md) ──
	-- to: on, tasks, day, week, wallTo, wall, off. Their life is put back with "Put my life back", as after every test
	L.tests.levelerWay = true
	function ops.levelerWay(who: any, a: any): (string?, string?)
		local Lv, life = S.HunterLive and S.HunterLive.leveler, who.data.life
		if not (Lv and Lv.hand) then
			return "The city isn't running."
		elseif not env.classOf(life) then
			return "Give them a class first."
		end
		local to, heir = tostring(a.to or "on"), S.HunterLive.authority
		if to == "off" then
			if heir and heir.Authority.awake(who.session) then
				return "They are THE SYSTEM's heir. Take that away first."
			end
			life.flags.leveler = nil
			env.tools.refresh(who.target, who.session, nil)
			return nil, "A Hunter like any other."
		end
		local was = life.flags.leveler
		life.flags.leveler, life.flags.licensed = true, true
		if to == "on" and was then
			to = "tasks"
		end
		local ok, said = true, nil :: string?
		if to ~= "on" then
			ok, said = Lv.hand(who.target, who.session, if to == "wallTo" then "to" else to)
		else
			Lv.day(who.target, who.session)
		end
		env.tools.refresh(who.target, who.session, nil)
		if not ok then
			return said
		end
		return nil, if to == "on" then "The Leveler. Their page is in the Hunter record." elseif to == "tasks" then "Three new tasks for today." elseif to == "wallTo" then "At the wall: " .. tostring(said) .. "." elseif to == "wall" then "The wall is down: " .. tostring(said) .. "." else tostring(said) .. ": done."
	end

	-- (put my life back: an heir made here is part of what the menu changed)
	function L.restored(who: any)
		local W = S.HunterLive and S.HunterLive.authority
		if W and W.Authority.giveBack(who.session) then
			W.arts.tell(who.target)
		end
	end
	-- to: make, away, trial, mission, step (n = 1..5), roll (chance: this one press's own; none: the real one)
	-- It stays on the account until "away", which gives back what was there before, a real one too
	L.tests.heir = true
	function ops.heir(who: any, a: any): (string?, string?)
		local W = S.HunterLive and S.HunterLive.authority
		local A = W and W.Authority
		local life, session, player = who.data.life, who.session, who.target
		if not A then
			return "The city isn't running."
		end
		local to = tostring(a.to or "make")
		local function shown(said: string): (string?, string?)
			W.arts.tell(player)
			env.tools.refresh(player, session, nil)
			return nil, said
		end
		if to == "away" then
			local D = S.HunterLive.dungeons
			local inst = D and D.of(player)
			if inst and inst.storyDef and inst.storyDef.heir then
				pcall(D.abandon, inst)
			end
			if not A.giveBack(session) then
				return "Nothing was given here."
			end
			return shown(if A.has(session) then "Back to what was there before: an heir all the same." else "Taken away. The account is as it was.")
		elseif not env.classOf(life) then
			return "Give them a class first."
		end
		if to == "film" then
			local D = S.HunterLive.dungeons
			if D and D.of(player) or not (D and D.beneath and live(who)) then
				return "In the city, and not in a Gate."
			end
			D.beneath.show(player, { "inherit", 14 })
			return nil, "What only an heir sees. Nothing was given."
		end
		if to == "roll" then
			if A.has(session) then
				return "They are the heir already. Take it away first."
			end
			local chance = math.clamp(tonumber(a.chance) or A.chance(), 0, 1)
			A.borrow(session)
			local won = A.rollWith(player, session, chance)
			if not won then
				A.giveBack(session)
			end
			return shown(string.format("One roll at %s%%: %s", string.format("%g", chance * 100), if won then "CHOSEN. It stays on the account." else "not this time."))
		end
		-- (whoever isn't one yet is made one; whose life hasn't taken it up, does)
		A.borrow(session)
		life.flags = life.flags or {}
		life.flags.licensed = true
		if not A.has(session) then
			A.grant(player, session, "test")
		elseif not A.awake(session) then
			A.take(player, session, false)
		end
		session.heirTest = true
		local Data = env.mod("Authority")
		if to == "step" then
			local n = math.clamp(math.floor(tonumber(a.n) or 1), 1, Data.STEPS)
			W.testStep(player, session, n)
			return shown(string.format("The first %s of the five: %s is on your key.", if n == 1 then "one" else tostring(n), Data.ABILITIES[n].name))
		elseif to ~= "trial" and to ~= "mission" then
			return shown("THE SYSTEM's heir. It stays on the account.")
		end
		-- into a Gate: strong enough for it first
		local HL = live(who)
		if not HL then
			shown("")
			return OUT
		elseif life.run then
			return "They're on an expedition."
		end
		local P = env.mod("Progression")
		local function strong(level: number): string?
			local err = nil
			if P.levelOf((who.data.hlProg or {}).xp or 0) < math.min(level, 600) then
				err = ops.beneath(who, { to = "ready" })
			end
			local st = who.data.hlProg
			st.xp = math.max(st.xp or 0, P.totalFor(level))
			return err
		end
		env.tools.gates.leaveOld(player)
		if to == "trial" then
			local n = math.min(Data.STEPS, A.record(session).step + 1)
			local t = Data.TRIALS[n]
			local err = strong(t.level + 20)
			if err then
				return err
			end
			env.clearBusy(life)
			local report, no = sim:forceEvent(life, "bl_" .. t.id)
			if not report then
				return tostring(no or "The door stays shut.")
			end
			err = env.tools.gates.goIn(who)
			return err, string.format("Door %d of 5: %s.", n, t.name)
		end
		local err = strong(700)
		if err then
			return err
		end
		local m = W.testMission(player, session)
		-- (a hall full of them, a boss, or a Gate above S: where this one can be done)
		local gate: any = { rank = 6, kind = "raid", goal = "clear", boss = m.what == "readBoss" or m.what == "weakSide" or m.what == "midWord" or m.what == "undone" or m.what == "lastOrder" }
		if m.what == "lastOrder" or m.what == "backAbove" then
			for _, t in (env.Content.hunterWorld.dungeons or {}).list or {} do
				if t.plus == 1 then
					gate.dungeon = t.id
					break
				end
			end
		end
		err = env.tools.ops.gateIn(who, gate)
		W.arts.tell(player)
		return err, string.format("%s: %s Only the last time is left. Press again for the next mission.", m.name, m.say)
	end

	-- the Hollow Steppe, at the place picked (server/HunterLive/Steppe)
	L.tests.steppe = true
	function ops.steppe(who: any, a: any): (string?, string?)
		local HL = live(who)
		local X = HL and HL.arcs and HL.arcs.steppe
		if not X then
			return OUT
		end
		local err, words = X.menu(who.target, a.to)
		return err, words
	end

	-- the Shattered Sky, at the place picked (server/HunterLive/Sky)
	L.tests.shattered = true
	function ops.shattered(who: any, a: any): (string?, string?)
		local HL = live(who)
		local X = HL and HL.arcs and HL.arcs.sky
		if not X then
			return OUT
		end
		local err, words = X.menu(who.target, a.to)
		return err, words
	end

	-- (the stage of the operation an act begins with; 0: on the boat. And the act each film belongs to)
	local STAGE = { 0, 1, 3, 4 }
	local FILM = { crossing = 1, tide = 2, grey = 2, wings = 3, stair = 3, eruption = 3, wakes = 4, home = 4, away = 4 }
	-- (which island: Saltwind if nothing is said; and the ferry each has)
	local ISLE = { saltwind = "Tern", jeju = "Mandarin", kettlehorn = "Long Patience" }
	L.tests.isle = true
	function ops.isle(who: any, a: any): (string?, string?)
		local HL = live(who)
		local E, R = HL and HL.events, HL and HL.arcs and HL.arcs.islands
		if not (E and R) then
			return OUT
		end
		local arc = if ISLE[a.arc] then a.arc else "saltwind"
		if R.run and R.run.arc ~= arc then
			return "Another island is open. End it first."
		end
		local film = if FILM[a.film] then a.film else nil
		local act = if film then FILM[film] else math.clamp(math.floor(tonumber(a.act) or 1), 1, 4)
		local want = if film == "tide" or film == "grey" then 2 else STAGE[act]
		local player = who.target
		local function stage(): number
			local run = R.run
			return if not (run and run.ev and run.ops) or run.ev.phase == "call" then 0 else run.ops.stage or 0
		end
		-- (it is further than that already: from the start again)
		local was = R.run
		if was and (was.over or stage() > want or want == 0 and stage() == 0 and was.ev and was.ops.acts.landed) then
			R.stop()
		end
		if not R.run and not E.start(arc, { wait = 2 }) then
			return "The island can't open right now. Press it again in a moment."
		end
		local run, turn = R.run, {}
		L.isle = turn -- (a newer press wins)
		local function on(): boolean
			return L.isle == turn and R.run == run and not run.over and player.Parent ~= nil
		end
		task.spawn(function()
			for _ = 1, 300 do
				if not on() then
					return
				elseif run.built and run.ev then
					break
				end
				task.wait(0.5)
			end
			if not run.ev then
				return
			end
			run.out[player.UserId] = nil
			if not table.find(R.players(arc), player) then
				local r = R.board(player, arc)
				if not (r and r.ok) then
					pcall(S.pushTo, player, { toast = r and r.error or "The boat couldn't take you." })
					return
				end
				task.wait(0.6)
			end
			for _ = 1, 90 do
				if not on() or stage() >= want then
					break
				elseif not run.ops.acts.filming() then
					-- (everybody saved: who comes to help at the end, and who stands on the quay)
					if a.all == true and want == 4 and stage() == 3 then
						run.ops.acts.saveAll()
					end
					R.skip()
				end
				task.wait(0.8)
			end
			if not on() then
				return
			end
			-- (to where it happens; the wings and the queen are a long way from the boats)
			if want >= 3 and run.ops.front then
				R.lead(player, run.ops.front, run.ev.at)
			end
			if (film == "tide" or film == "grey") and not run.ops.acts[film].start(os.clock()) then
				run.ops.acts.film(film)
			elseif film == "home" or film == "away" then
				-- (she is up: then she falls, or the time is over)
				for _ = 1, 40 do
					if not on() or run.ops.bossUp() and not run.ops.acts.filming() then
						break
					end
					task.wait(0.5)
				end
				task.wait(1)
				if on() then
					if film == "home" then
						run.ops.skip()
					else
						run.ops.timeUp()
					end
				end
			end
		end)
		return nil, if act == 1 then string.format("The %s casts off as soon as the island stands: about half a minute.", ISLE[arc]) else "You're taken there: about half a minute."
	end

	-- Kettlehorn on a quiet day (server/HunterLive/IslandDay, IslandWild). to: film (as somebody who has never been
	-- there: the great film, then the rock) | walk | bellows (up in the crater, and the drum is beaten)
	L.tests.kettle = true
	function ops.kettle(who: any, a: any): (string?, string?)
		local HL = live(who)
		local R = HL and HL.arcs and HL.arcs.islands
		local D = R and R.day
		if not D then
			return OUT
		elseif R.run then
			return "An island's story is running. End it first."
		end
		local player, id, turn = who.target, "kettlehorn", {}
		local to = if a.to == "film" or a.to == "bellows" then a.to else "walk"
		L.isle = turn
		if to == "film" then
			if who.data.islandDay then
				who.data.islandDay[id .. "_born"] = nil
			end
			if D.of(player) then
				R.home(player)
			end
		else
			D.bear(player, id)
		end
		if not (D.visits[id] and D.of(player) == D.visits[id]) then
			local r = R.board(player, id)
			if not (r and r.ok) then
				return r and r.error or "The boat couldn't take you."
			end
		end
		if to == "bellows" then
			task.spawn(function()
				for _ = 1, 300 do
					local v = D.visits[id]
					if L.isle ~= turn or not player.Parent then
						return
					elseif v and v.wild and v.ashore[player] then
						if v.wild.state ~= "fight" then
							v.wild.up(player)
							task.wait(1)
							local why = v.wild.wake(player)
							if why then
								pcall(S.pushTo, player, { toast = why })
							end
						end
						return
					end
					task.wait(0.4)
				end
			end)
		end
		local there = D.visits[id] and D.visits[id].dressed
		return nil, (if to == "film" then "First the film, then the rock before the wave." elseif to == "bellows" then "Up to the crater. He wakes." else "Kettlehorn, on a quiet day.") .. (if there then "" else " About half a minute.")
	end

	function ops.dailySeven(who: any): (string?, string?)
		local d = who.data
		d.daily = { lastDay = math.floor(os.time() / 86400) - 1, streak = 6 }
		return nil, "Leave and come back: it's day seven of the daily reward."
	end

	-- (their names: the same as in the list of all cards, a word for what kind it is in front)
	function L.catalog(cat: any)
		local byId, title = {}, {}
		for _, e in Content.events or {} do
			byId[e.id] = e
		end
		for _, row in cat.events or {} do
			title[row.id] = row.name
		end
		local function list(rows: any, into: string)
			cat[into] = {}
			for _, row in rows or {} do
				if title[row.first] then
					table.insert(cat[into], { id = row.first, name = title[row.first], sub = row.who and row.who.name or nil })
				end
			end
		end
		local pack = sim.pack
		list(pack.tales and pack.tales.LIST, "tales")
		list(pack.streetTales and pack.streetTales.LIST, "streetTales")
		cat.glowing = {}
		for id, name in title do
			local kind = byId[id] and Latest.KIND[byId[id].special]
			if kind then
				table.insert(cat.glowing, { id = id, name = name, sub = kind })
			end
		end
		table.sort(cat.glowing, function(a, b)
			return if a.sub ~= b.sub then a.sub < b.sub elseif a.name ~= b.name then a.name < b.name else a.id < b.id
		end)
	end
	return L
end

return Latest
