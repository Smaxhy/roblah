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

if failures > 0 then
	print(string.format("\n%d check(s) failed.", failures))
	process.exit(1)
end
print("\nWORLD STORY OK")
