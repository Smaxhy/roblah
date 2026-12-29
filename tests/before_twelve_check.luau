--[[
	NOTHING OF A HUNTER BEFORE TWELVE, AND THE CLASS YOU PICKED (the owner: "you do a dungeon and unlock your
	rank without being 12", "you unlock all abilities", "it changes your class as you awaken").
		lune run tests/before_twelve_check            lives   played year by year, thousands of cards
		lune run tests/before_twelve_check game       the real server and client: the class picked in the
		                                              creator, the dream at six, a friend's Gate, an old save
		                                              left inside the dream Gate, Rank Day at twelve
]]
local process = require("@lune/process")
local what = process.args[1] or "lives"
local fails, finished = 0, false
local function check(ok: any, words: string, detail: any?)
	fails += if ok then 0 else 1
	print((if ok then "  ok    " else "  FAIL  ") .. words .. (if ok or detail == nil then "" else "  (" .. tostring(detail) .. ")"))
end

-- what a life has of a Hunter's, in words (nil: nothing)
local CLASSES = { "fighter", "mage", "assassin", "tanker", "ranger", "healer" }
local function hunterOf(HW: any, sim: any, life: any): string?
	local out = {}
	if HW.playerRank(sim, life) > 0 then
		table.insert(out, "rank " .. HW.playerRank(sim, life))
	end
	for _, f in { "licensed", "awakened", "aw_done", "rank_day", "leveler" } do
		if life.flags[f] then
			table.insert(out, f)
		end
	end
	for _, c in CLASSES do
		if life.flags["class_" .. c] then
			table.insert(out, "class " .. c)
		end
	end
	if life.battle then
		table.insert(out, "a fight (" .. tostring(life.battle.boss) .. ")")
	end
	return if #out > 0 then table.concat(out, ", ") else nil
end

if what == "lives" then
	local V = require("./variety_lib")
	local ctx = V.boot()
	local sim, pack = ctx.sim, ctx.pack
	local HW = ctx.Engine and ctx.Engine.HunterWorld or sim.HunterWorld
	local Loader = require("./loader")
	local Conditions = ctx.Engine and ctx.Engine.Conditions
	local cfg = HW.config(pack)

	-- 1. years of childhood, every choice taken in turn
	local lives, cards, bad, dreams = 0, 0, {}, 0
	for i = 1, 90 do
		local life = sim:newLife({ seed = 41000 + i * 13, birthEra = ({ "under", "first_gen", "gate_year" })[i % 3 + 1], district = ({ "daegu", "seoul_gangnam" })[i % 2 + 1], affinities = { CLASSES[i % 6 + 1] } })
		lives += 1
		for _ = 1, 60 do
			if not life.alive or life.age >= 12 then
				break
			end
			for turn = 1, 25 do
				if not life.pending then
					break
				end
				local ev = sim.eventsById[life.pending]
				if life.pending == "kid_dream" then
					dreams += 1
				end
				local open = {}
				for k, c in (ev and ev.choices) or {} do
					if not Conditions or Conditions.check(c.requires, life, pack, { noChance = true }) then
						table.insert(open, k)
					end
				end
				if #open == 0 then
					life.pending = nil
					break
				end
				cards += 1
				local id, k = life.pending, open[(i + turn + life.age) % #open + 1]
				if life.age >= 12 then
					break
				end
				sim:choose(life, k, nil)
				local got = hunterOf(HW, sim, life)
				if got and life.age < 12 and #bad < 12 then
					table.insert(bad, string.format("%s, choice %d, at %d: %s", id, k, life.age, got))
				end
			end
			if life.age >= 12 or (not Loader.ageUp(sim, life) and not life.pending) then
				break
			end
		end
	end
	check(#bad == 0, string.format("%d childhoods, %d cards answered: no rank, no license, no class, no fight before 12", lives, cards), table.concat(bad, " | "))
	check(dreams > 20, "the dream still comes, as a card", dreams)
	local dream = sim.eventsById.kid_dream
	local plain = dream ~= nil
	for _, c in (dream and dream.choices) or {} do
		plain = plain and c.battle == nil and c.go == nil and c.story == nil
	end
	check(plain, "and none of its answers is a fight")

	-- 2. every card there is, every answer, forced on a child: no result gives a rank
	local ranked, forced = {}, 0
	for _, e in pack.events do
		for i, c in e.choices or {} do
			for _, k in { "result", "win", "lose", "fled" } do
				local r = c[k]
				local form = type(r) == "table" and r.form and pack.forms[r.form]
				if form and (form.hunterRank or 0) > 0 then
					local life = sim:newLife({ seed = 77, birthEra = "under", district = "daegu" })
					life.age = 8
					forced += 1
					ctx.Engine.Effects.apply(sim, life, r, sim.newReport())
					if HW.playerRank(sim, life) > 0 then
						table.insert(ranked, e.id .. " " .. i .. " " .. k)
					end
				end
			end
		end
	end
	check(forced > 10 and #ranked == 0, string.format("%d results that give a rank, forced on a child of eight: none does", forced), table.concat(ranked, " "))

	-- 3. the class picked is the class they get: Rank Day, every class, hundreds of lives; the Leveler too
	local wrong, seen, levelers = {}, 0, 0
	for _, class in CLASSES do
		for i = 1, 400 do
			local life = sim:newLife({ seed = 90000 + i * 7, birthEra = "under", district = "daegu", affinities = { class } })
			if i % 2 == 0 then
				life.chosenClass = class -- (a new life keeps it by name; one from before has only its leaning)
			end
			life.age, life.year, life.pending, life.queue, life.scheduled = 12, 15, nil, {}, {}
			local c2 = cfg
			if i % 10 == 0 then
				c2 = table.clone(cfg)
				c2.awakening = table.clone(cfg.awakening)
				c2.awakening.rankDay = table.clone(cfg.awakening.rankDay)
				c2.awakening.rankDay.leveler = 1
			end
			HW.awakening(sim, life, c2)
			local id = nil
			for _, q in life.queue do
				if string.sub(q, 1, 11) == "aw_rankday_" or q == "aw_leveler" then
					id = q
				end
			end
			if id then
				levelers += if id == "aw_leveler" then 1 else 0
				life.pending, life.queue = id, {}
				HW.onShow(sim, life, sim.eventsById[id])
				local said = sim:render(life, "{gClass}")
				sim:choose(life, 1, nil)
				local got = {}
				for _, c in CLASSES do
					if life.flags["class_" .. c] then
						table.insert(got, c)
					end
				end
				seen += 1
				if #got ~= 1 or got[1] ~= class or HW.state(life).class ~= class or string.lower(said) ~= class then
					table.insert(wrong, class .. " got " .. table.concat(got, "+") .. " (the card said " .. said .. ")")
				end
			end
		end
	end
	check(seen > 2300 and #wrong == 0, string.format("%d Rank Days, six classes, %d Levelers: always the class picked", seen, levelers), (wrong[1] or "") .. " x" .. #wrong)
	-- nobody picked one: every class still comes
	local free = {}
	for i = 1, 600 do
		local life = sim:newLife({ seed = 190000 + i * 7, birthEra = "under", district = "daegu" })
		life.age, life.year, life.pending, life.queue, life.scheduled = 12, 15, nil, {}, {}
		HW.awakening(sim, life, cfg)
		local c = HW.state(life).class
		if c then
			free[c] = (free[c] or 0) + 1
		end
	end
	local kinds, words = 0, {}
	for c, n in free do
		kinds += 1
		table.insert(words, c .. " " .. n)
	end
	check(kinds == 6, "none picked: Rank Day decides, all six come up (" .. table.concat(words, ", ") .. ")", kinds)
	print(if fails == 0 then "\nbefore_twelve_check: all ok" else "\nbefore_twelve_check: " .. fails .. " FAILED")
	process.exit(if fails == 0 then 0 else 1)
end

-- ── the real server and client ──
local Rig = require("../tools/ui/rig")
local States = require("../tools/ui/states")
States.pack = "BitLeveling"
local h = Rig.boot(process.args[2] or "pc", { pack = "BitLeveling" })
local function play()
	-- 1. the creator: the class page, one press on MAGE, born
	local PICK = "mage"
	local pressed, words = false, nil
	for _, s in States.list do
		if not States.forPack(s, "BitLeveling") then
			continue
		end
		pcall(h.dismissDaily)
		if s.name == "creator-class-picked" then
			continue -- (that one takes its pick back)
		end
		pcall(s.run, h)
		h.wait(s.settle or 0.6)
		if s.name == "creator-class" and h.has("Sin_" .. PICK) then
			local w = h.find("PickWords")
			words = w and w.Text
			h.press("Sin_ranger")
			h.wait(0.4)
			h.press("Sin_" .. PICK) -- (changed their mind: the last one pressed)
			h.wait(0.4)
			pressed = true
		end
		if s.name == "hud" then
			break
		end
	end
	check(pressed, "the creator's class page: MAGE pressed")
	check(words ~= nil and string.find(words, "Rank Day", 1, true) ~= nil, "and it says what a pick is worth", words)
	h.waitFor(function()
		return h.state.life ~= nil and h.state.life.alive
	end, 30, "no life after the birth")
	h.wait(2)
	pcall(h.dismissDaily)
	local S = h.S
	local me = next(S.sessions)
	local session = S.sessions[me]
	local HW, sim = S.Engine.HunterWorld, S.sim
	local life = session.profile.Data.life
	check(life.chosenClass == PICK, "born with the pick kept by name", life.chosenClass)
	-- (and their own screen says so: "Mage at 12", not "No class yet")
	local tag = h.find("ClassTag")
	local word = tag and tag:FindFirstChild("ClassName")
	check(word ~= nil and word.Text == "Mage at 12", "a baby's own screen names the class they picked", word and word.Text)
	local HL = h.require(h.clientRoot.HunterLive)
	h.vtask.spawn(function()
		pcall(HL.start)
	end)
	h.wait(1.5)
	h.clearPending()
	h.closeSheets()

	-- 2. six: the dream is a card, and nothing opens
	life.age, life.pending, life.queue = 5, nil, {}
	life.flags.vx_nodream = nil
	h.actions.ageUp()
	h.settle()
	local function toCard(id: string)
		for _ = 1, 24 do
			if life.pending == nil or life.pending == id then
				break
			end
			if h.has("SkipDialogue") then
				h.press("SkipDialogue")
				h.wait(0.2)
			end
			if not h.pickChoice() then
				h.wait(0.3)
			end
			h.settle()
		end
	end
	toCard("kid_dream")
	check(life.pending == "kid_dream", "six years old: the dream", life.pending)
	local strength, took = life.stats.strength or 0, false
	for _ = 1, 20 do
		if h.has("SkipDialogue") then
			h.press("SkipDialogue")
			h.wait(0.2)
		end
		took = h.choice("sword")
		if took then
			break
		end
		h.wait(0.3)
	end
	h.wait(3)
	local D = S.HunterLive.dungeons
	local function slotsOpen(): number
		local ch, n = me.Character, 0
		for _, slot in { "Q", "E", "R", "T", "G" } do
			n += if ch and ch:GetAttribute("AbilityId" .. slot) then 1 else 0
		end
		return n
	end
	check(took and life.battle == nil and D.of(me) == nil and HL.walking ~= true, "one press, and it's morning: no Gate, no fight")
	check(hunterOf(HW, sim, life) == nil, "no rank, no class, no license", hunterOf(HW, sim, life))
	check(slotsOpen() == 0, "and no moves", slotsOpen())
	check((life.stats.strength or 0) == strength + 1, "a point of strength is what's left of it", (life.stats.strength or 0) - strength)

	-- 3. whatever asks a child in: a fight on their life, a friend's Gate
	h.clearPending()
	life.battle = { v = 1, boss = "goblin_chief", hp = 10, maxHp = 10, phase = 1, turn = 1, fighters = {}, physical = true, story = "practice_e" }
	check(S.HunterLive.enterDungeon(me, session) == false and D.of(me) == nil, "the Gate's own door stays shut for a child")
	life.battle = nil
	local res = S.handlers.battleJoin(me, session, { host = me.UserId + 1 })
	check(res and res.ok == false and string.find(tostring(res.error), "12", 1, true) ~= nil, "and so does a friend's: \"" .. tostring(res and res.error) .. "\"")

	-- 4. twelve: Rank Day, the class picked, a licence, and only the first slot
	life.age, life.pending, life.queue = 11, nil, {}
	life.year = math.max(life.year or 0, 15)
	h.actions.ageUp()
	h.settle()
	local card = nil
	for _ = 1, 60 do
		if type(life.pending) == "string" and (string.sub(life.pending, 1, 11) == "aw_rankday_" or life.pending == "aw_leveler") then
			card = life.pending
			break
		end
		if h.has("SkipDialogue") then
			h.press("SkipDialogue")
			h.wait(0.2)
		end
		if life.pending == nil or not h.pickChoice() then
			h.wait(0.3)
		end
		h.settle()
	end
	check(card ~= nil, "twelve: Rank Day", life.pending)
	for _ = 1, 60 do
		if life.pending ~= card then
			break
		end
		if h.has("SkipDialogue") then
			h.press("SkipDialogue")
			h.wait(0.2)
		end
		if not h.pickChoice() then
			h.wait(0.5)
		end
		h.settle()
	end
	h.wait(1)
	check(life.flags["class_" .. PICK] == true and HW.state(life).class == PICK, "and the class is the one picked in the creator", HW.state(life).class)
	check(h.state.life.hunterClass == PICK, "on the screen too", h.state.life.hunterClass)
	check(HW.playerRank(sim, life) >= 1 and life.flags.licensed == true, "with a rank and a license", HW.playerRank(sim, life))
	h.clearPending()
	h.wait(1)
	-- (out into the city: what is on the keys there)
	local out = S.handlers.hwWalk(me, session, { on = true })
	h.waitFor(function()
		return me.Character ~= nil and me.Character:GetAttribute("AbilityIdQ") ~= nil
	end, 20, "no moves in the city: " .. tostring(out and out.error))
	local ids = {}
	for _, slot in { "Q", "E", "R", "T", "G" } do
		local id = me.Character:GetAttribute("AbilityId" .. slot)
		if id then
			table.insert(ids, slot .. " " .. id)
		end
	end
	check(#ids == 1, "in the city at level 1: one move, the others open as they level up", table.concat(ids, ", "))
	local Abilities = h.require(h.sharedRoot.Hunter.Abilities)
	local first = Abilities.byId[me.Character:GetAttribute("AbilityIdQ")]
	check(first ~= nil and (first.classes == nil or table.find(first.classes, PICK) ~= nil), "and it is one of that class's own", ids[1])

	-- 5. a save left inside the dream Gate of before: awake when it opens, with its own things
	life.gear = life.gear or {}
	local own = life.gear.weapon
	life.battle = { v = 1, boss = "goblin_chief", dream = "assassin", dreamWas = own, hp = 5, maxHp = 5 }
	life.gear.weapon = "w_alley_twins_1"
	if S.wakeDream then
		S.wakeDream(session.profile.Data)
	end
	check(life.battle == nil and life.gear.weapon == own, "an old save left inside the dream Gate wakes up with its own things", tostring(life.gear.weapon))
	finished = true
end
Rig.run(h, function()
	local ok, err = pcall(play)
	if not ok then
		print("  (it broke: " .. tostring(err) .. ")")
	end
end, nil, 600)
check(finished, "it ran to its end")
print(if fails == 0 then "\nbefore_twelve_check: all ok" else "\nbefore_twelve_check: " .. fails .. " FAILED")
process.exit(if fails == 0 then 0 else 1)
