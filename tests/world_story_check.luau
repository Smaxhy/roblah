--[[
	THE WORLD'S STORY (BitLeveling: WorldStory.luau, WorldServer.luau, Events/WS_*.luau):
	  1. the server's world events and the chronicle: every one well formed, its opening card
	     there, its live event a kind the walked city knows, other players' deeds heard about
	  2. the arcs (Saltwind Island, the Old Crowns): dealt to about half of lives, stage by
	     stage, a card for every rank, walked Gates with their bosses, relics, news, epilogue
	  3. catastrophes at home and calls from abroad
	  4. guild wars and the Hunters who can kill an S-rank
	  5. the year's stories, family that matters, and people who ask you along (the one who
	     asks goes into the fight beside you)
	  6. dying: see tests/abilities_check (the city) and the death screen's lines here
		lune run tests/world_story_check
]]

local process = require("@lune/process")
local fs = require("@lune/fs")
local V = require("./variety_lib")
local Loader = require("./loader")

local ctx = V.boot()
local sim, pack, Rng, HW, Engine = ctx.sim, ctx.pack, ctx.Rng, ctx.HW, ctx.Engine
local ws = pack.worldStory

local failures = 0
local function check(ok: any, msg: string, detail: string?)
	if ok then
		print("  ok    " .. msg)
	else
		failures += 1
		print("  FAIL  " .. msg .. (if detail and detail ~= "" then ": " .. detail else ""))
	end
end
local function info(msg: string)
	print("  ..    " .. msg)
end
local function list(t: { string }, n: number?): string
	return table.concat(t, ", ", 1, math.min(#t, n or 8))
end

local LETTERS = { "e", "d", "c", "b", "a", "s" }
local byId = sim.eventsById

-- a licensed Hunter of a rank, of an age, in a year
local function hunter(seed: number, rank: number, age: number?, year: number?): any
	local life = sim:newLife({ seed = seed, difficulty = "normal" })
	life.age, life.year, life.form = age or 26, year or 8, "hunter_" .. LETTERS[rank]
	life.flags.awakened, life.flags.licensed, life.flags.class_fighter = true, true, true
	life.pending, life.queue, life.scheduled = nil, {}, {}
	for _, key in { "strength", "agility", "intelligence", "willpower", "charisma" } do
		life.stats[key] = math.floor(sim:statCap(life, key) * 0.5)
	end
	life.stats.vitality = sim:maxHealthOf(life)
	HW.state(life).mode = "normal"
	return life
end
-- show a card now and answer it with choice i; fights are fought out
local function play(life: any, id: string, i: number): any
	life.pending, life.queue = nil, { id }
	local report = sim.newReport()
	sim:advance(life, report)
	if life.pending ~= id then
		return nil
	end
	local r = sim:choose(life, i)
	if life.battle then
		Loader.finishBattle(sim, life)
	end
	if life.duel and life.duel.npc then
		local rounds = 0
		while life.alive and life.duel and life.duel.npc and rounds < 40 do
			rounds += 1
			if not sim:sparAct(life, "attack", { timing = { hit = 0.9, guard = 0.9 } }) then
				break
			end
		end
		if life.duel and life.duel.npc then
			sim:sparAct(life, "yield")
			life.duel = nil
		end
	end
	return r or {}
end

-- ══ 1. THE SERVER ══════════════════════════════════════════════════════════════
print("== 1. the server's world events and the chronicle")
do
	local we = pack.worldEvents
	local LIVE = { ["break"] = true, gateStorm = true, crystalRain = true, redAlarm = true, worldBoss = true, patrol = true }
	local bad = {}
	for _, id in (we and we.order) or {} do
		local d = we[id]
		if type(d) ~= "table" then
			table.insert(bad, id .. ": missing")
			continue
		end
		local e = byId[d.startEvent or ""]
		if not e then
			table.insert(bad, id .. ": no opening card")
		elseif (e.weight or 1) ~= 0 then
			table.insert(bad, id .. ": its opening card comes by itself")
		end
		if d.live and not LIVE[d.live.kind] then
			table.insert(bad, id .. ": live kind " .. tostring(d.live.kind))
		end
	end
	check(we and #we.order >= 8 and #bad == 0, string.format("%d world events for the whole server, each with its opening card (weight 0) and a live kind the city knows", we and #we.order or 0), list(bad))
	local nLive = 0
	for _, id in we.order do
		if we[id].live then
			nLive += 1
		end
	end
	check(nLive >= 6, string.format("%d of them start a live event in the walked city", nLive))
	-- the live hookup (server/WorldEvents -> server/HunterLive/Events.start, titled)
	local src = fs.readFile("src/server/WorldEvents.luau")
	local evs = fs.readFile("src/server/HunterLive/Events.luau")
	check(string.find(src, "hl.events.start, live.kind", 1, true) ~= nil and string.find(evs, "opts.title", 1, true) ~= nil, "a world event with `live` starts its live event, under its own title")
	-- a world event's cards: start one, and its opening card can be played by anyone
	local okPlay, why = true, ""
	for i, id in we.order do
		local life = hunter(700 + i, 3)
		sim:setWorldEvent(id, true)
		local r = play(life, we[id].startEvent, 1)
		sim:setWorldEvent(id, false)
		if r == nil then
			okPlay, why = false, id
		end
	end
	check(okPlay, "every world event's opening card plays for a licensed Hunter", why)
	-- the chronicle: every act defined, and heard about in other lives
	local acts, heard = 0, {}
	for act in pack.chronicle or {} do
		if string.sub(act, 1, 3) == "ws_" then
			acts += 1
		end
	end
	for _, e in pack.events do
		local c = e.when and e.when.chronicle
		if c and string.sub(e.id, 1, 7) == "ws_chr_" then
			heard[c] = true
		end
	end
	local deaf = {}
	for act in pack.chronicle do
		if string.sub(act, 1, 3) == "ws_" and not heard[act] then
			table.insert(deaf, act)
		end
	end
	check(acts >= 6 and #deaf == 0, string.format("%d deeds go on the server's chronicle, and every one is heard about in other players' lives", acts), list(deaf))
	-- the chronicle reaches another life: someone else's deed, and the card about it can come up
	local other = hunter(733, 2)
	Engine.Conditions.chronicle[pack] = { { act = "ws_rogue_stopped", lifeId = "someone-else", name = "Test Hunter" } }
	check(sim:eligible(other, byId.ws_chr_rogue), "another player's deed brings its card into a life on the same server")
	Engine.Conditions.chronicle[pack] = {}
	check(not sim:eligible(other, byId.ws_chr_rogue), "and without it, the card never comes")
	local yrs = 0
	for _, e in pack.events do
		if string.sub(e.id, 1, 6) == "ws_yr_" then
			yrs += 1
		end
	end
	check(yrs >= 8, string.format("%d new cards for the world's own years", yrs))
end

-- ══ 2. THE ARCS ═══════════════════════════════════════════════════════════════
print("== 2. the arcs: Saltwind Island and the Old Crowns")
-- a year passes for the director (and nothing else): the stage it queues, if any
-- (an arc's next card is asked at once, right after the one before: it is `pending`, or first in line)
local function tick(life: any): { string }
	life.scheduled = {}
	local now = life.pending or (life.queue and life.queue[1])
	life.pending, life.queue = nil, {}
	if type(now) == "string" and (string.sub(now, 1, 8) == "ws_isle_" or string.sub(now, 1, 9) == "ws_crown_") then
		return { now }
	end
	ws.year(sim, life, sim.newReport())
	local out = {}
	for _, s in life.scheduled do
		table.insert(out, s.event)
	end
	return out
end
local function nextYear(life: any)
	life.year += 1
	life.age += 1
end
do
	-- every ranked card, at every rank, with its boss and its walked Gate
	local missing = {}
	local function need(id: string)
		if not byId[id] then
			table.insert(missing, id)
		end
	end
	for _, id in { "ws_isle_dark_h", "ws_isle_dark_c", "ws_isle_after_won", "ws_isle_after_help", "ws_isle_after_none", "ws_crown_omen_h", "ws_crown_omen_c", "ws_crown_war_all", "ws_crown_after_won", "ws_crown_after" } do
		need(id)
	end
	local badGo = {}
	for _, l in LETTERS do
		for _, id in { "ws_isle_land_" .. l, "ws_isle_heart_" .. l, "ws_crown_herald_" .. l, "ws_crown_war_" .. l } do
			need(id)
			for _, c in (byId[id] and byId[id].choices) or {} do
				if c.go then
					local b = pack.bosses[c.battle]
					local d = pack.storyDungeons[c.story or ""]
					if not b or b.enemy ~= "gate_" .. l then
						table.insert(badGo, id .. ": boss " .. tostring(c.battle))
					end
					if not d or #d.rooms ~= #(c.halls or {}) + 1 then
						table.insert(badGo, id .. ": walked Gate " .. tostring(c.story))
					end
					if not (c.lose and c.lose.cause) then
						table.insert(badGo, id .. ": a lost raid has no cause")
					end
				end
			end
		end
	end
	check(#missing == 0, "both arcs have every stage, and a card of every rank for each fight", list(missing))
	check(#badGo == 0, "every raid of the arcs is a walked Gate of its own with a boss of the card's rank, and can end the life", list(badGo))

	-- dealt to about half of lives, in a year that can have them
	local isle, crown, badYear = 0, 0, {}
	for i = 1, 300 do
		local life = sim:newLife({ seed = 4000 + i })
		local st = ws.state(life)
		ws.year(sim, life, sim.newReport())
		if st.isleY then
			isle += 1
			if st.isleY < 3 or st.isleY == 12 then
				table.insert(badYear, "isle " .. st.isleY)
			end
		end
		if st.crownY then
			crown += 1
			if st.crownY < 3 or st.crownY == 12 then
				table.insert(badYear, "crowns " .. st.crownY)
			end
			if st.isleY and math.abs(st.isleY - st.crownY) < 5 then
				table.insert(badYear, "too close")
			end
		end
	end
	info(string.format("of 300 lives: %d dealt Saltwind Island, %d the Old Crowns", isle, crown))
	-- (islands are for one special event: Saltwind is rare, and LifeStory hangs chapter 5 on the Crowns)
	check(isle >= 40 and isle <= 110 and crown >= 70 and crown <= 170, "Saltwind comes to about one life in four, the Old Crowns to about one in three")
	check(#badYear == 0, "never before Gate Year 3, never in the war year, never two arcs at once", list(badYear))

	-- a C-rank Hunter through the island, stage by stage
	local life = hunter(4501, 3, 24, 7)
	local st = ws.state(life)
	ws.year(sim, life, sim.newReport())
	st.isleY, st.crownY = 8, nil
	life.flags.ws_salt_3 = true -- (its three signs have been: tests/life_story_check)
	st.isle = nil
	nextYear(life)
	local q = tick(life)
	check(table.find(q, "ws_isle_dark_h") ~= nil, "the island's year: a licensed Hunter gets the call", list(q))
	play(life, "ws_isle_dark_h", 1)
	check(life.flags.ws_isle_on and life.flags.ws_isle_in, "signing up puts you in the relief force")
	local news = HW.state(life).news
	check(news[#news] and string.find(news[#news].text, "Saltwind", 1, true) ~= nil, "and the island going dark is on the news at once")
	nextYear(life)
	q = tick(life)
	check(table.find(q, "ws_isle_land_c") ~= nil, "a year on: the landing, at your own rank", list(q))
	-- the beach is a walked Gate's fight; here, held the boats
	life.flags.ws_isle_boats = true
	nextYear(life)
	q = tick(life)
	check(table.find(q, "ws_isle_heart_c") ~= nil, "then the hive heart", list(q))
	-- the Queen's spoils, on a win
	local heart = byId.ws_isle_heart_c
	local before = #(life.stash or {}) + (if life.gear and life.gear.weapon then 1 else 0)
	local rep = sim.newReport()
	sim:applyResult(life, heart.choices[1].win, rep)
	check(life.flags.ws_isle_won and table.find(life.traits, "relic_ws_glass_crown") ~= nil, "winning in the hive frees the island and gives the Glass Crown (a relic)")
	local lootLine = false
	for _, e in rep.entries or {} do
		if type(e.text) == "string" and string.find(e.text, "LOOT:", 1, true) then
			lootLine = true
		end
	end
	check(lootLine, "and a rare arm (a rank up, three stars, the top grade)")
	local _ = before
	nextYear(life)
	q = tick(life)
	check(table.find(q, "ws_isle_signal2") ~= nil, "the island isn't done: a signal from the old pier", list(q))
	nextYear(life)
	q = tick(life)
	check(table.find(q, "ws_isle_risk_c") ~= nil or table.find(q, "ws_isle_hunt_c") ~= nil, "and somebody has to go in for it, at your rank", list(q))
	nextYear(life)
	q = tick(life)
	check(table.find(q, "ws_isle_aftermath") ~= nil or table.find(q, "ws_isle_reward") ~= nil, "then what came of it", list(q))
	local said = false
	for _, n in HW.state(life).news do
		if string.find(n.text, "Glasswing Queen is down", 1, true) then
			said = true
		end
	end
	check(said, "the island freed is on the news, with your name")
	local epi = pack.story.epilogue(sim, life)
	check(table.find(epi, "You were in the hive the day Saltwind Island was freed.") ~= nil, "and in the life's story at the end")

	-- the raid itself, fought out (life screens: a turn fight in stages, with its own boss)
	local fighter = hunter(4502, 4, 30, 9)
	fighter.flags.ws_isle_in = true
	for _, key in { "strength", "agility", "intelligence", "willpower" } do
		fighter.stats[key] = sim:statCap(fighter, key)
	end
	fighter.stats.vitality = sim:maxHealthOf(fighter)
	fighter.pending, fighter.queue = nil, { "ws_isle_land_b" }
	sim:advance(fighter, sim.newReport())
	sim:choose(fighter, 1)
	local b = fighter.battle
	check(b and b.story == "ws_isle_beach" and b.stages and #b.stages == 3 and b.stages[3].boss == "ws_isle_knight_b", "taking the beach is a raid in stages, its walked Gate the beach, its boss the Glasswing Knight")
	Loader.finishBattle(sim, fighter)
	check(not fighter.alive or fighter.flags.ws_isle_beach or fighter.flags.ws_isle_landed, "and it ends one way or the other (won, lost or pulled out)")

	-- a civilian gets the island too, as one of everyone else
	local civ = sim:newLife({ seed = 4503 })
	civ.age, civ.year = 20, 8
	civ.pending, civ.queue, civ.scheduled = nil, {}, {}
	local cst = ws.state(civ)
	ws.year(sim, civ, sim.newReport())
	cst.isleY, cst.crownY, cst.isle = 9, nil, nil
	civ.flags.ws_salt_3 = true
	nextYear(civ)
	q = tick(civ)
	check(table.find(q, "ws_isle_dark_c") ~= nil, "someone who isn't a Hunter gets the island's call as everyone else does", list(q))

	-- the Old Crowns, for a B-rank: the omen, the herald, the war (three fronts), the end
	local k = hunter(4510, 4, 30, 5)
	local kst = ws.state(k)
	ws.year(sim, k, sim.newReport())
	kst.isleY, kst.crownY, kst.crown = nil, 6, nil
	nextYear(k)
	q = tick(k)
	check(table.find(q, "ws_crown_omen_h") ~= nil, "the crowns in the sky", list(q))
	play(k, "ws_crown_omen_h", 1)
	nextYear(k)
	q = tick(k)
	check(table.find(q, "ws_crown_herald_b") ~= nil, "the herald's camp, at your rank", list(q))
	nextYear(k)
	q = tick(k)
	check(table.find(q, "ws_crown_war_b") ~= nil, "the war", list(q))
	local fronts = 0
	for _, c in byId.ws_crown_war_b.choices do
		if c.go then
			fronts += 1
		end
	end
	check(fronts == 3, "three fronts to choose from, each with its Crown at the end")
	sim:applyResult(k, byId.ws_crown_war_b.choices[2].win, sim.newReport())
	check(k.flags.ws_crown_slayer and table.find(k.traits, "relic_ws_crown_shard") ~= nil, "bringing a Crown down gives a Shard of an Old Crown")
	nextYear(k)
	q = tick(k)
	local last = list(q)
	for _ = 1, 3 do
		if string.find(last, "ws_crown_aftermath", 1, true) or string.find(last, "ws_crown_reward", 1, true) then
			break
		end
		nextYear(k)
		last = list(tick(k))
	end
	check(string.find(last, "ws_crown_aftermath", 1, true) ~= nil or string.find(last, "ws_crown_reward", 1, true) ~= nil, "and the end of the war remembers you", last)

	-- none of it in the rewritten world, and none in the war year
	local rw = hunter(4520, 3, 30, 14)
	rw.flags.world_rewritten = true
	local rst = ws.state(rw)
	ws.year(sim, rw, sim.newReport())
	rst.isleY, rst.crownY, rst.isle, rst.crown = 15, nil, nil, nil
	nextYear(rw)
	q = tick(rw)
	check(#q == 0 or table.find(q, "ws_isle_dark_h") == nil, "the rewritten world has no Gates, and no arcs")
	local kept = hunter(4521, 3, 30, 14)
	kept.flags.world_line_kept = true
	local view = sim:render(kept, byId.ws_isle_dark_h.title)
	check(string.find(view, "(non-canon)", 1, true) ~= nil, "on the kept world line after the war year, an arc card says (non-canon)", view)
end

-- (every world-story boss stands up in its walked Gate as a real monster, at its size: BossScenes;
-- its own look is BossLooks.WORLD_STORY, checked in tests/unique_models_check)
do
	local BossScenes = Loader.require(ctx.root.Games.BitLeveling.BossScenes)
	local noScene, n = {}, 0
	for id, b in pack.bosses do
		if string.sub(id, 1, 3) == "ws_" and type(b) == "table" and b.kind ~= "halls" and b.kind ~= "break" then
			n += 1
			local sc = BossScenes.bosses[id]
			if not (sc and type(sc.kind) == "string" and type(sc.scale) == "number" and sc.scale > 0.3 and sc.rank) then
				table.insert(noScene, id)
			end
		end
	end
	check(n >= 72 and #noScene == 0, string.format("all %d world-story bosses stand up in their walked Gates (a monster, a size, a place)", n), list(noScene))
end

-- ══ 3. CATASTROPHES AND CALLS FROM ABROAD ═══════════════════════════════════
print("== 3. catastrophes at home, and calls from abroad")
do
	local bad, n = {}, 0
	for _, l in LETTERS do
		for _, place in ws.FAR do
			local id = "ws_far_" .. place .. "_" .. l
			local e = byId[id]
			n += 1
			if not e then
				table.insert(bad, id .. " missing")
				continue
			end
			local c = e.choices[1]
			if not (c.go and pack.bosses[c.battle] and pack.bosses[c.battle].enemy == "gate_" .. l and pack.storyDungeons[c.story] and c.lose.cause) then
				table.insert(bad, id .. ": its raid")
			end
			if not (c.win.chronicle and c.win.addTrait and c.win.loot and c.win.schedule) then
				table.insert(bad, id .. ": its spoils")
			end
		end
		local b = byId["ws_cat_break_" .. l]
		if not (b and b.choices[1].go and pack.bosses[b.choices[1].battle] and b.choices[1].halls[1] == "break_" .. l) then
			table.insert(bad, "ws_cat_break_" .. l)
		end
	end
	check(#bad == 0, string.format("%d calls from abroad (five far disasters at every rank), each a walked Gate of its own, and a Dungeon Break at home at every rank", n), list(bad))
	local cats = 0
	for _, id in { "ws_cat_quake", "ws_cat_storm", "ws_cat_flood", "ws_cat_fire", "ws_cat_break_all", "ws_cat_rebuild", "ws_cat_inquiry", "ws_far_appeal" } do
		if byId[id] then
			cats += 1
		end
	end
	check(cats == 8, "city-scale disasters for everyone (a Gate quake, a mana storm, a Gate flood, the Ember Night, a Break), the rebuilding and the inquiry after")

	-- the director calls a licensed Hunter abroad now and then
	local calls, lives = 0, 0
	for i = 1, 40 do
		local life = hunter(5000 + i, 1 + (i % 6), 20, 4)
		local st = ws.state(life)
		ws.year(sim, life, sim.newReport())
		st.isleY, st.crownY = nil, nil
		lives += 1
		for _ = 1, 20 do
			nextYear(life)
			if life.year == 12 then
				nextYear(life)
			end
			for _, id in tick(life) do
				if string.sub(id, 1, 7) == "ws_far_" then
					calls += 1
					life.history[id] = life.age
				end
			end
		end
	end
	info(string.format("%d calls from abroad over 20 years for %d Hunters", calls, lives))
	check(calls >= lives * 0.8 and calls <= lives * 4.5, "a Hunter is called abroad every few years, not every year")

	-- answering: the country's thanks (house renown, the medal, the letter, the news, the server)
	local life = hunter(5101, 5, 32, 9)
	life.jr = life.jr or { c = { rep = 0 } }
	life.jr.c = life.jr.c or { rep = 0 }
	local rep0 = life.jr.c.rep or 0
	local win = byId.ws_far_flood_a.choices[1].win
	local report = sim.newReport()
	sim:applyResult(life, win, report)
	ws.postNews(sim, life)
	check(life.flags.ws_far_flood_won and table.find(life.traits, "relic_ws_far_medal") ~= nil, "a disaster abroad won: the Far Medal")
	check((life.jr.c.rep or 0) == rep0 + 6, "and renown for the family house", tostring(life.jr.c.rep))
	local sched = false
	for _, s in life.scheduled do
		if s.event == "ws_far_flood_thanks" then
			sched = true
		end
	end
	check(sched, "and a letter of thanks from the country, two years on")
	local said = false
	for _, nw in HW.state(life).news do
		if nw.tag == "world" and string.find(nw.text, "Seravan", 1, true) then
			said = true
		end
	end
	check(said, "the world news tells it")
	local epi = ws.epilogue(sim, life)
	check(epi[#epi] and string.find(epi[#epi], "crossed the sea", 1, true) ~= nil, "and the life's story remembers it")

	-- a Break at home: a raid at the Break, its keeper at your rank
	local h = hunter(5102, 2, 25, 9)
	h.pending, h.queue = nil, { "ws_cat_break_d" }
	sim:advance(h, sim.newReport())
	sim:choose(h, 1)
	local b = h.battle
	check(b and b.stages and b.stages[1].kind == "break" and b.stages[#b.stages].boss == "ws_break_d", "a Dungeon Break at home is fought in the street, then its keeper")
	Loader.finishBattle(sim, h)
	-- and everyone else in it
	local civ = sim:newLife({ seed = 5103 })
	civ.age, civ.year = 30, 9
	local r = play(civ, "ws_cat_break_all", 2)
	check(r ~= nil, "someone who isn't a Hunter lives through the same Break")
end

-- ══ 4. GUILD WARS, AND THE HUNTERS WHO KILL HUNTERS ══════════════════════════
print("== 4. guild wars, and Hunters who can kill an S-rank")
do
	local missing = {}
	for r, l in LETTERS do
		for _, id in { "ws_gw_start_" .. l, "ws_gw_fight_" .. l, "ws_gw_won_" .. l, "ws_gw_lost_" .. l } do
			if not byId[id] then
				table.insert(missing, id)
			end
		end
		if r >= 3 and not byId["ws_rogue_" .. l] then
			table.insert(missing, "ws_rogue_" .. l)
		end
		if r >= 2 and not byId["ws_smiler_" .. l] then
			table.insert(missing, "ws_smiler_" .. l)
		end
		if r >= 4 and not byId["ws_needle_" .. l] then
			table.insert(missing, "ws_needle_" .. l)
		end
	end
	check(#missing == 0, "a guild war at every rank, and three original killers of Hunters (the Gray Wind, the Smiling One, the Glass Needle)", list(missing))

	-- real danger: a duel against someone stronger, and losing it can end even an S-rank's life
	local weak = {}
	for _, id in { "ws_rogue_s", "ws_needle_s", "ws_smiler_s", "ws_gw_fight_s" } do
		local c = byId[id].choices[1]
		if not (c.spar and c.spar.strength >= 1.2 and c.lose and c.lose.cause) then
			table.insert(weak, id)
		end
	end
	check(#weak == 0, "every killer is fought in a duel against someone stronger than you (1.2x to 1.3x), and losing names how the life ended", list(weak))
	-- losing a duel to a killer leaves you at their mercy, and that can end any life, an S-rank's too
	local s6 = hunter(6001, 6, 34, 9)
	s6.queue = {}
	sim:applyResult(s6, byId.ws_rogue_s.choices[1].lose, sim.newReport())
	check(s6.alive and (s6.pending == "ws_rogue_mercy_s" or table.find(s6.queue, "ws_rogue_mercy_s") ~= nil), "an S-rank who loses to the Gray Wind lies at its feet (the next card, at once)")
	local mercy = byId.ws_rogue_mercy_s
	local allDie = true
	for _, c in mercy.choices do
		if not (c.clash and c.lose and c.lose.die) then
			allDie = false
		end
	end
	check(allDie, "every way out of it is a chance, and failing it ends the life")
	sim:applyResult(s6, mercy.choices[1].lose, sim.newReport())
	check(not s6.alive and string.find(tostring(s6.cause or s6.deathCause or ""), "Gray Wind", 1, true) ~= nil, "an S-rank can die at the Gray Wind's hands, and the death says so", tostring(s6.cause or s6.deathCause))
	local mercies = 0
	for _, id in { "ws_smiler_mercy_s", "ws_needle_mercy_s", "ws_rogue_mercy_c", "ws_smiler_mercy_d", "ws_needle_mercy_b" } do
		if byId[id] then
			mercies += 1
		end
	end
	check(mercies == 5, "each killer has their own moment of mercy, at every rank they come at")
	-- the duel itself is fought in turns (the same screen as a boss fight)
	local d = hunter(6100, 5, 30, 9)
	d.pending, d.queue = nil, { "ws_rogue_a" }
	sim:advance(d, sim.newReport())
	sim:choose(d, 1)
	check(d.duel and d.duel.npc and d.duel.state, "facing the Gray Wind is a duel in turns")
	d.duel = nil

	-- the war, start to end: only the ending that fits comes
	local g = hunter(6200, 3, 28, 9)
	g.flags.gd_member = true
	play(g, "ws_gw_start_c", 1)
	local fight = false
	for _, s2 in g.scheduled do
		if s2.event == "ws_gw_fight_c" then
			fight = true
		end
	end
	check(g.flags.ws_gw_in and fight, "standing with the guild brings the fight at the Gate a year on")
	g.scheduled = {}
	play(g, "ws_gw_fight_c", 3)
	local due = {}
	for _, s2 in g.scheduled do
		table.insert(due, s2.event)
	end
	check(table.find(due, "ws_gw_won_c") and table.find(due, "ws_gw_lost_c"), "both endings wait for next year", list(due))
	check(not sim:eligible(g, byId.ws_gw_won_c) and Engine.Conditions.check(byId.ws_gw_lost_c.when, g, pack, { noChance = true }), "and only the one that fits comes: reporting them loses the river")
end

-- ══ 5. THE YEAR'S STORIES, FAMILY, AND PEOPLE WHO ASK YOU ALONG ══════════════
print("== 5. the year's stories, family that matters, and people who ask you along")
do
	-- an invitation for everyone who can ask, at every rank, and saying yes takes them in with you
	local missing, noWith = {}, {}
	for _, l in LETTERS do
		for _, who in { "friend", "family", "mentor", "rival", "guild", "stranger" } do
			local e = byId["ws_inv_" .. who .. "_" .. l]
			if not e then
				table.insert(missing, who .. "_" .. l)
			elseif not (e.choices[1].go and e.choices[1].with and e.choices[1].battle) then
				table.insert(noWith, e.id)
			end
		end
	end
	check(#missing == 0, "six kinds of people ask you along on raids, at every rank", list(missing))
	check(#noWith == 0, "saying yes is a raid with them at your side (a walked Gate, with `with`)", list(noWith))

	-- a friend who is a Hunter: the director asks on their behalf, now and then
	local asked, total, byFriend = {}, 0, 0
	for seed = 1, 10 do
		local life = hunter(7000 + seed, 3, 27, 6)
		local friend = sim:addRelation(life, { kind = "friend", age = { 27, 27 } })
		friend.prof, friend.rank, friend.class, friend.bond = 1, 3, "fighter", 60
		for _ = 1, 30 do
			for _, id in tick(life) do
				if string.sub(id, 1, 7) == "ws_inv_" then
					total += 1
					table.insert(asked, id)
					if id == "ws_inv_friend_c" and life.ws.inviter == friend.id then
						byFriend += 1
					end
				end
			end
			nextYear(life)
		end
	end
	info(string.format("asked along %.1f times in 30 years (10 lives): %s", total / 10, list(asked, 6)))
	check(total / 10 >= 3 and total / 10 <= 12, "a licensed Hunter is asked along every few years (not every year)", tostring(total / 10))
	check(byFriend > 0 and byFriend < total, "by a friend who hunts, and by others", byFriend .. " of " .. total)

	-- yes: the friend is in the fight beside you, and you're closer for it
	life = hunter(7002, 3, 27, 6)
	friend = sim:addRelation(life, { kind = "friend", age = { 27, 27 } })
	friend.prof, friend.rank, friend.class, friend.bond = 1, 3, "fighter", 60
	ws.state(life).inviter = friend.id
	life.pending, life.queue = nil, { "ws_inv_friend_c" }
	sim:advance(life, sim.newReport())
	check(life.pending == "ws_inv_friend_c", "the invitation shows")
	local text = sim:render(life, byId.ws_inv_friend_c.text)
	check(string.find(text, friend.first, 1, true) ~= nil, "it names who asks", text)
	sim:choose(life, 1)
	local b = life.battle
	local beside = false
	for _, a in (b and b.allies) or {} do
		if a.rel == friend.id then
			beside = true
		end
	end
	check(b ~= nil and beside, "going in makes a raid with " .. friend.first .. " among its allies (they walk the Gate with you)")
	if life.battle then
		Loader.finishBattle(sim, life)
	end
	check((friend.bond or 0) > 60, "and saying yes brings you closer", tostring(friend.bond))

	-- no: it costs a little
	local life2 = hunter(7003, 3, 27, 6)
	local f2 = sim:addRelation(life2, { kind = "friend", age = { 27, 27 } })
	f2.prof, f2.rank, f2.class, f2.bond = 1, 3, "fighter", 60
	ws.state(life2).inviter = f2.id
	play(life2, "ws_inv_friend_c", 2)
	check(f2.bond < 60, "saying no costs a little", tostring(f2.bond))

	-- a stranger: someone new, met at the Gate, who stays in your life
	local life3 = hunter(7004, 4, 30, 7)
	local before = #life3.relations
	life3.pending, life3.queue = nil, { "ws_inv_stranger_b" }
	sim:advance(life3, sim.newReport())
	sim:choose(life3, 1)
	local st = sim:relationById(life3, life3.ws.inviter)
	local withThem = false
	for _, a in (life3.battle and life3.battle.allies) or {} do
		if st and a.rel == st.id then
			withThem = true
		end
	end
	check(#life3.relations == before + 1 and st and (st.rank or 0) > 0 and withThem, "a stranger who asks becomes someone you know, a Hunter, at your side in the raid")
	if life3.battle then
		Loader.finishBattle(sim, life3)
	end

	-- family that matters: a death in the family is mourned the next year, by name
	local fl = hunter(7100, 2, 30, 8)
	local mum = sim:addRelation(fl, { kind = "mother", age = { 58, 58 } })
	tick(fl)
	mum.alive = false
	nextYear(fl)
	local due = tick(fl)
	-- (any of its words: which one comes is another every life, WorldStory)
	local felt = false
	for _, id in due do
		felt = felt or string.sub(id, 1, 12) == "ws_fam_mourn"
	end
	check(felt, "a death in the family is felt the next year (its own card)", list(due))
	-- (the whole card, as it's read: {lost} is what you called her, {lostWho} is her name with it)
	local said = sim:render(fl, sim.eventsById.ws_fam_mourn.text)
	check(fl.ws.lost == mum.id and string.find(said, "since your mom " .. mum.first .. " died", 1, true) ~= nil and sim:render(fl, "{lost}") == "Mom", "and it says who", said)
	local again = tick(fl)
	check(not table.find(again, "ws_fam_mourn") and not table.find(again, "ws_fam_mourn_hunter"), "once for each of them")
	local hunterMourn = byId.ws_fam_mourn_hunter
	local relic = false
	for _, c in hunterMourn.choices do
		if c.result and c.result.addTrait == "relic_ws_heirloom" then
			relic = true
		end
	end
	check(relic, "a Hunter in the family leaves their weapon, if you'll carry it (an heirloom)")

	-- family bonds move the life: someone close lifts you; a silence weighs on you
	local warm = hunter(7200, 3, 30, 8)
	local sis = sim:addRelation(warm, { kind = "sibling", age = { 28, 28 } })
	sis.prof, sis.rank, sis.class, sis.bond = 1, 3, "fighter", 95
	local wBefore = warm.stats.willpower + warm.stats.charisma
	local lifted = false
	for _ = 1, 8 do
		local report = sim.newReport()
		ws.year(sim, warm, report)
		for _, e in report.entries do
			if e.kind == "log" and string.find(tostring(e.text), sis.first, 1, true) then
				lifted = true
			end
		end
		nextYear(warm)
	end
	check(lifted and warm.stats.willpower + warm.stats.charisma > wBefore, "a close sibling who hunts lifts you (Willpower, Charisma) and trains with you", tostring(warm.stats.willpower + warm.stats.charisma - wBefore))
	local coldLife = hunter(7300, 3, 30, 8)
	local dad = sim:addRelation(coldLife, { kind = "father", age = { 60, 60 } })
	dad.bond = 5
	local cBefore = coldLife.stats.willpower + coldLife.stats.charisma
	for _ = 1, 8 do
		ws.year(sim, coldLife, sim.newReport())
		nextYear(coldLife)
	end
	check(coldLife.stats.willpower + coldLife.stats.charisma < cBefore, "a father you don't talk to weighs on you", tostring(coldLife.stats.willpower + coldLife.stats.charisma - cBefore))

	-- the family's own stories: asking for help, a will, a Gate with a sibling in it
	local famIds = { "ws_fam_dinner", "ws_fam_old_licence", "ws_fam_sibling_wakes", "ws_fam_shop", "ws_fam_trapped", "ws_fam_will", "ws_fam_feud", "ws_fam_child_hunter", "ws_fam_reunion", "ws_fam_old_parent" }
	local nofam = {}
	for _, id in famIds do
		if not (byId[id] and byId[id].weight > 0) then
			table.insert(nofam, id)
		end
	end
	check(#nofam == 0, "ten family stories come by themselves", list(nofam))
	local tl = hunter(7400, 3, 30, 8)
	sim:addRelation(tl, { kind = "sibling", age = { 26, 26 } })
	local function siblings(l: any): number
		local n = 0
		for _, r in l.relations do
			if r.kind == "sibling" and r.alive then
				n += 1
			end
		end
		return n
	end
	local sibs = siblings(tl)
	sim:applyResult(tl, byId.ws_fam_trapped.choices[1].lose, sim.newReport())
	check(siblings(tl) == sibs - 1, "going in too late for a sibling costs them their life")
	local wl = hunter(7500, 3, 30, 8)
	local gran = sim:addRelation(wl, { kind = "grandparent", age = { 84, 84 } })
	sim:applyResult(wl, byId.ws_fam_will.choices[2].result, sim.newReport())
	check(not gran.alive and wl.traits and (wl.traits.relic_ws_heirloom or table.find(wl.traits, "relic_ws_heirloom")), "a will: a grandparent's death leaves you something (the heirloom)")

	-- the year's other stories: school, love, rivals, mentors, work, scandals, a case, politics
	local lifeIds = {}
	for id in byId do
		if string.sub(id, 1, 8) == "ws_life_" then
			table.insert(lifeIds, id)
		end
	end
	check(#lifeIds >= 18, "at least eighteen other stories a year can bring", tostring(#lifeIds))
	local kid = sim:newLife({ seed = 7600, difficulty = "normal" })
	kid.age, kid.year = 13, 5
	local teen, adult = 0, 0
	for _, id in lifeIds do
		if sim:eligible(kid, byId[id]) then
			teen += 1
		end
	end
	local grown = hunter(7601, 3, 34, 9)
	for _, id in lifeIds do
		if Engine.Conditions.check(byId[id].when, grown, pack, { noChance = true }) then
			adult += 1
		end
	end
	info(string.format("ws_life stories open to a 13-year-old: %d, to a 34-year-old Hunter: %d", teen, adult))
	check(teen >= 4 and adult >= 6, "a child and a grown Hunter both have several open")
	-- the case: digging in brings the broker's secret book a year later, and the ending has consequences
	local cl = hunter(7700, 3, 30, 8)
	play(cl, "ws_life_case_1", 1)
	local nextOne = false
	for _, s2 in cl.scheduled do
		if s2.event == "ws_life_case_2" then
			nextOne = true
		end
	end
	check(nextOne and cl.flags.ws_case_open, "digging into the missing porters brings the broker's secret book a year on")
	play(cl, "ws_life_case_2", 2)
	check(cl.flags.ws_bribed and not cl.flags.ws_case_closed, "and taking his money is remembered")
end

-- ══ 6. DYING OUT IN THE CITY ══════════════════════════════════════════════════
print("== 6. going down out in the walked city: a death that says so, or a knock-out with a bill")
do
	-- a fall in a fight: the life ends, and its record says how, what it cost and what carries on
	local life = hunter(8001, 3, 29, 9)
	-- (an old fight from a card, still on the life: the record must not blame that)
	life.lastClash = { fight = true, foe = "an old card's foe", won = true, pBase = 1, pCoins = 1, pCoinPower = 1, pHeads = 50, fBase = 1, fCoins = 1, fCoinPower = 1 }
	life.lastHit = { amount = 3, before = 90 }
	local report = sim.newReport()
	local cause = HW.fellInFight(sim, life, report, { rank = 3, where = "the market" })
	check(not life.alive and cause == "Fell fighting a C-rank monster at the market" and life.cause == cause, "a fall in a fight ends the life, and says how and where", tostring(life.cause))
	local d = life.death or {}
	local text = table.concat(d.lines or {}, " | ")
	check(d.check == nil and d.hit == nil and string.find(text, "old card", 1, true) == nil, "the record blames the city's monster, not the last card's fight")
	check(string.find(text, "One life is one life", 1, true) ~= nil and string.find(text, HW.FELL_COST, 1, true) ~= nil and string.find(text, HW.FELL_KEEP, 1, true) ~= nil, "and says plainly what it costs (this life: its money, rank, gear, people) and what carries on", text)
	check(#(d.tips or {}) >= 3 and d.walked and d.walked.where == "the market", "with what would have helped next time")
	check(report.died == true, "the report says the life ended (the life's own end plays)")
	local an = hunter(8002, 1, 19, 9)
	HW.fellInFight(sim, an, sim.newReport(), { rank = 1 })
	check(an.cause == "Fell fighting an E-rank monster in the street", "an E-rank's article, and the street", tostring(an.cause))
	local gate = hunter(8003, 4, 31, 9)
	HW.fellInFight(sim, gate, sim.newReport(), { rank = 4, where = "a B-rank Gate", inGate = true, cause = "Fell inside a B-rank Gate, and nobody reached them in time", how = "You went down inside the Gate, and nobody reached you in time." })
	check(not gate.alive and string.find(gate.cause, "nobody reached", 1, true) ~= nil and string.find(table.concat(gate.death.lines, " "), "went down inside the Gate", 1, true) ~= nil, "down in a Gate with nobody to reach you: the same record, its own words")

	-- no blow did it (a reset, a fall out of the world): a knock-out, with a clinic bill
	local ko = hunter(8100, 3, 29, 9)
	ko.money = 80
	local r2 = sim.newReport()
	local bill, line = HW.knockedOut(sim, ko, r2)
	check(ko.alive and bill == 4 and ko.money == 76 and string.find(line, "clinic", 1, true) ~= nil and string.find(line, "4 million won", 1, true) ~= nil, "a knock-out isn't a death, but the clinic's bill comes out of the money (5%)", line)
	local logged = false
	for _, e in r2.entries do
		if e.text == line and e.deltas and e.deltas.money == -bill then
			logged = true
		end
	end
	check(logged, "and the life's log says so")
	local rich = hunter(8101, 6, 40, 9)
	rich.money = 100000
	check(select(1, HW.knockedOut(sim, rich, sim.newReport())) == HW.KNOCKOUT_CAP, "the bill has a cap")
	local broke = hunter(8102, 1, 18, 9)
	broke.money = 0
	local b0, l0 = HW.knockedOut(sim, broke, sim.newReport())
	check(b0 == 0 and broke.money == 0 and string.find(l0, "let you off", 1, true) ~= nil, "nobody goes into debt for it", l0)
	check(HW.state(ko).knockouts == 1, "the knock-outs are counted")

	-- the screen's words (client/UI/FellScreen): simple, and they say the penalty
	local src = fs.readFile("src/client/UI/FellScreen.luau")
	for _, want in { "YOU DIED", "THIS LIFE IS OVER", "LEFT BEHIND", "CARRIES ON", "KNOCKED OUT", "money, rank, level, gear and people", "family name" } do
		check(string.find(src, want, 1, true) ~= nil, "the death screen says: " .. want)
	end
end

if failures > 0 then
	print(string.format("\n%d check(s) failed.", failures))
	process.exit(1)
end
print("\nWORLD STORY OK")
