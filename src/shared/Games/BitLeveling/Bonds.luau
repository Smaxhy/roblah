--[[
	BONDS THAT DO SOMETHING (BitLeveling, ORIGINAL GAME CONTENT): pack.bonds. One number per person as
	ever (rel.bond, 0 to 100), read as five steps, and what each step gives is written on their page
	before you have it (UI/NpcProfile, and the PEOPLE tab: UI/SidePanel).

		Stranger   nothing yet
		Friend     THEIRS: one thing by who they are and what they do (GIFT), small
		Close      the same, more; and they stand by you in one hard fight a year (pack.bondPerks), or,
		           a Hunter, one move you do together in Gates (JOINT)
		Trusted    more; and their DOOR: a move of their class, a price, a job, an exam, a weapon...
		Bound      the most of it; they save your life once; and what they leave you is yours

	Two people with the same gift don't add up: the closer one counts. A gift only ever goes through
	the caps that were there (server/HunterLive/Power BONDS; Sim priceFor, salaryFor, workCtx).

	IN A GATE nobody comes unasked: canBring says who you can ask (the Gate card's "Bring":
	GuildPeople.bonded). Somebody close fights better beside you (beside), does JOINT with you on your
	ultimate, once a Gate, and a Bound one steps in front of the blow that would end you, once, and goes
	down (server/HunterLive/Dungeon together, stepsIn; Allies joint). Left down, they are hurt and stay
	at home for the year (bnHurt), or gone (Engine/Party.afterBattle).

	It falls by neglect, slowly (REST years, then WEAR a year), and never under what it's worth to have
	met (FLOOR). News only at a step, one line. Five cards (Events/Bond_Cards): two of four in one
	life, GAP years apart, and the day a Bound person dies. The next life: one Bound person's thing, small.

	rel.bnTop = highest step told, bnSeen = the bond last year, bnAt = the age it last grew,
	bnG = what somebody without a rank does, bnDoor = age it was given, bnKeep = true (gone, and it
	stays). life.bn = { at, now = rel.id?, moves = { [ability id] = first name }, old = { g, who }? }.
	Plain data. tests/bonds_check.luau.
]]
local Money = require(script.Parent.Parent.Parent:WaitForChild("Engine"):WaitForChild("Money"))

local B = {}
B.STEPS = {
	{ word = "Stranger", at = 0 },
	{ word = "Friend", at = 30 },
	{ word = "Close", at = 55 },
	{ word = "Trusted", at = 75 },
	{ word = "Bound", at = 90 },
}
B.REST, B.WEAR, B.GAP = 2, 3, 3
B.MOST = 2 -- (of the four cards, in one life: which two is the life's own)
B.FLOOR = { kin = 40, other = 25 }
B.KEPT = 0.5 -- (what stays of a Bound person's gift when they're gone)
B.OLD = 0.05 -- (and what of the last life's)

-- what a person gives: n = how much at Friend, Close, Trusted, Bound; key = where it counts
local SMALL, SHARP = { 0.05, 0.08, 0.12, 0.15 }, { 0.05, 0.07, 0.09, 0.1 }
B.GIFT = {
	dmg = { gate = "dmg", n = SMALL, says = "You hit %d%% harder in Gates", thing = "a whetstone, worn hollow" },
	guard = { gate = "guardPts", n = SHARP, says = "Blows hurt you %d%% less", thing = "a dented shoulder plate" },
	mana = { gate = "mana", n = SMALL, says = "Mana comes back %d%% faster", thing = "a cracked blue crystal" },
	heal = { gate = "heal", n = SMALL, says = "Healing does %d%% more", thing = "a watch with a red second hand" },
	crit = { gate = "crit", n = SHARP, says = "%d%% more of your blows land where it hurts", thing = "a very thin knife" },
	haste = { gate = "haste", n = SHARP, says = "You strike %d%% faster", thing = "a thumb ring" },
	skill = { gate = "skill", n = SMALL, says = "Your moves hit %d%% harder", thing = "a scorebook. You're two behind" },
	hp = { gate = "hp", n = SMALL, says = "You go in fed: %d%% more Health", thing = "a soup pot" },
	fortune = { gate = "fortune", n = SMALL, says = "You find %d%% more in Gates", thing = "a magnifying glass" },
	price = { life = "price", n = SMALL, says = "Everything costs you %d%% less", thing = "a shop key" },
	wage = { life = "wage", n = { 0.05, 0.1, 0.15, 0.2 }, says = "Your job pays %d%% more", thing = "a good grey coat" },
	training = { life = "training", n = { 0.05, 0.1, 0.15, 0.2 }, says = "You learn %d%% more from training", thing = "a red pen" },
}
B.CLASS = { fighter = "dmg", tanker = "guard", mage = "mana", healer = "heal", assassin = "crit", ranger = "haste" }
B.NAME = { fighter = "Fighter", tanker = "Tanker", mage = "Mage", healer = "Healer", assassin = "Assassin", ranger = "Ranger" }
B.JOINT = { fighter = "Twin Cleave", tanker = "Two Walls", mage = "Double Storm", healer = "One Breath", assassin = "Crossed Knives", ranger = "Rain and Thunder" }

-- what somebody without a rank does, and the door they open at Trusted. words: how a role says it
B.TRADES = {
	{ id = "shop", does = "Runs a small shop", gift = "price", door = "shop", words = { "shop", "store", "merchant", "market", "stall", "dealer", "grocer", "landlord", "sells" } },
	{ id = "clerk", does = "Knows every form there is", gift = "wage", door = "exam", words = { "clerk", "association", "examiner", "office", "lawyer", "accountant", "official", "secretary", "bureau" } },
	{ id = "nurse", does = "Works nights at the clinic", gift = "heal", door = "job", job = "paramedic", words = { "nurse", "doctor", "paramedic", "medic", "clinic", "vet", "pharmac" } },
	{ id = "smith", does = "Fixes blades for a living", gift = "dmg", door = "weapon", words = { "smith", "forge", "mechanic", "tailor", "blade", "repair", "welder" } },
	{ id = "teacher", does = "Teaches, and can't stop", gift = "training", door = "lesson", words = { "teach", "coach", "trainer", "instructor", "professor", "tutor", "librar" } },
	{ id = "reporter", does = "Writes about Hunters", gift = "fortune", door = "job", job = "reporter", words = { "report", "journalis", "writer", "editor", "photograph", "camera", "stream" } },
	{ id = "scholar", does = "Studies mana", gift = "mana", door = "job", job = "researcher", words = { "research", "scien", "engineer", "analyst", "student of" } },
	{ id = "guard", does = "Holds the tape at Gates", gift = "guard", door = "job", job = "police", words = { "police", "guard", "soldier", "fire", "officer", "driver", "inspector" } },
	{ id = "porter", does = "Carries crystals out of Gates", gift = "fortune", door = "job", job = "collection_crew", words = { "porter", "miner", "collection", "crystal", "salvage" } },
	{ id = "cook", does = "Cooks for a whole street", gift = "hp", door = "mend", words = { "cook", "chef", "baker", "restaurant", "noodle", "kitchen", "cafe", "tea" } },
}
local TRADE: { [string]: any } = {}
for _, t in B.TRADES do
	TRADE[t.id] = t
end
TRADE.kid = { id = "kid", does = nil, gift = "hp", door = "none" }
TRADE.mate = { id = "mate", does = nil, gift = "training", door = "none" } -- (while you're one too)
TRADE.rival = { id = "rival", does = nil, gift = "skill", door = "lesson" }
TRADE.mentor = { id = "mentor", does = nil, gift = "training", door = "exam" }

local KIN = { mother = 1, father = 1, parent = 1, grandparent = 1, sibling = 1, partner = 1, child = 1, guardian = 1 }
local PAYS = { mother = 1, father = 1, parent = 1, grandparent = 1, guardian = 1 }
local ADULT = 16

local function hash(s: string): number
	local h = 5381
	for i = 1, #s do
		h = (h * 33 + string.byte(s, i)) % 2147483647
	end
	return h
end

function B.stepOf(bond: number?): number
	local s = 1
	for i, d in B.STEPS do
		if (bond or 0) >= d.at then
			s = i
		end
	end
	return s
end

function B.install(pack: any): any
	local api: any = { STEPS = B.STEPS, GIFT = B.GIFT, CLASS = B.CLASS, TRADES = B.TRADES, JOINT = B.JOINT, stepOf = B.stepOf }
	pack.bonds = api
	-- (a fight a year from Close on, and once a life from Bound on: Engine/Sim backerFor, saverFor)
	pack.bondPerks = { backAt = 55, saveAt = 90, saveHealth = 12, minAge = ADULT }
	local Abilities: any = nil
	do
		local folder = script.Parent.Parent.Parent:FindFirstChild("Hunter")
		local mod = folder and folder:FindFirstChild("Abilities")
		if mod then
			Abilities = require(mod) :: any
		end
	end

	local function state(life: any): any
		if type(life.bn) ~= "table" then
			life.bn = { at = -9, moves = {} }
		end
		life.bn.moves = if type(life.bn.moves) == "table" then life.bn.moves else {}
		return life.bn
	end
	api.state = state
	local function hunts(rel: any): boolean
		return (rel.rank or 0) > 0 and (rel.age or 0) >= ADULT
	end
	api.hunts = hunts

	-- ── who they are ──
	-- (somebody without a rank: what they do for a living, read off what's known of them, or given
	-- once and kept; nobody close to you already does the same, where there's a choice)
	local function tradeOf(life: any, rel: any): any
		if (rel.age or 0) < ADULT then
			return if (life.age or 0) < ADULT then TRADE.mate else TRADE.kid
		elseif rel.kind == "rival" then
			return TRADE.rival
		elseif rel.bnG and TRADE[rel.bnG] then
			return TRADE[rel.bnG]
		end
		local text = string.lower(tostring(rel.job or "") .. " " .. tostring(rel.work or "") .. " " .. tostring(rel.role or ""))
		for _, t in B.TRADES do
			for _, w in t.words do
				if string.find(text, w, 1, true) then
					rel.bnG = t.id
					return t
				end
			end
		end
		if rel.kind == "mentor" then
			return TRADE.mentor
		end
		local taken = {}
		for _, r in life.relations or {} do
			if r ~= rel and r.alive and r.bnG then
				taken[r.bnG] = true
			end
		end
		local at = hash(tostring(life.id) .. ":" .. tostring(rel.id) .. ":" .. tostring(rel.first))
		for i = 0, #B.TRADES - 1 do
			local t = B.TRADES[(at + i) % #B.TRADES + 1]
			if not taken[t.id] or i == #B.TRADES - 1 then
				rel.bnG = t.id
				return t
			end
		end
		return B.TRADES[1]
	end
	api.tradeOf = tradeOf
	function api.giftOf(life: any, rel: any): string
		if hunts(rel) and rel.kind ~= "rival" then
			return B.CLASS[rel.class or "fighter"] or "dmg"
		end
		return tradeOf(life, rel).gift
	end
	-- how much, at a step (2 to 5)
	function api.size(gift: string, step: number): number
		local g = B.GIFT[gift]
		return if g and step >= 2 then g.n[step - 1] else 0
	end
	local function says(gift: string, n: number): string
		return string.format(B.GIFT[gift].says, math.floor(n * 100 + 0.5))
	end
	api.says = says

	-- ── a move of theirs ── (their class's own, plain ones: no weapon's, no school's, no upgrade's)
	local plain: { [string]: { any } } = {}
	local function movesOf(class: string): { any }
		if not plain[class] then
			plain[class] = {}
			for _, ab in (Abilities and Abilities.list) or {} do
				if ab.class == class and (ab.slot == "E" or ab.slot == "R") and not (ab.family or ab.subclass or ab.upTier or ab.monarch or ab.technique or ab.school or ab.unlock or ab.wlevel or ab.art or ab.ascendant) then
					table.insert(plain[class], ab)
				end
			end
		end
		return plain[class]
	end
	local function classOf(life: any): string?
		for id in B.CLASS do
			if life.flags and life.flags["class_" .. id] then
				return id
			end
		end
		return nil
	end
	local function rankOf(life: any): number
		return table.find({ "e", "d", "c", "b", "a", "s" }, string.match(tostring(life.form), "^hunter_(%a)$") or "") or 0
	end
	function api.moveFrom(life: any, rel: any): any?
		if not hunts(rel) or not Abilities then
			return nil
		end
		if classOf(life) == rel.class then
			return nil -- (you know everything they do)
		end
		local list = {}
		for _, ab in movesOf(rel.class or "fighter") do
			if (ab.tier or 1) <= math.max(1, rel.rank) then
				table.insert(list, ab)
			end
		end
		return if #list > 0 then list[hash(tostring(life.id) .. ":move:" .. tostring(rel.id)) % #list + 1] else nil
	end

	-- ── their door ── what Trusted gives, in words; and the giving of it
	local function doorOf(life: any, rel: any): (string, string, any?)
		if hunts(rel) then
			local ab = api.moveFrom(life, rel)
			if ab then
				return "move", string.format("Teaches you %s, a %s's move", ab.name, B.NAME[rel.class] or "Hunter"), ab
			end
			return "exam", "Gets the examiners to look at you again, sooner"
		end
		local t = tradeOf(life, rel)
		if PAYS[rel.kind] then
			return "bail", "Pays for you, once, if you ever have nothing"
		elseif t.door == "shop" then
			return "shop", "Any shop they know: a better price, and you can pay later"
		elseif t.door == "exam" then
			return "exam", "Gets the examiners to look at you again, sooner"
		elseif t.door == "job" and pack.careers[t.job] then
			return "job", string.format("Gets you hired: %s, whatever your numbers", pack.careers[t.job].name), t.job
		elseif t.door == "weapon" then
			return "weapon", "Makes you a weapon of your own"
		elseif t.door == "mend" then
			return "mend", "Feeds you up again every year you come home hurt"
		elseif t.door == "lesson" then
			return "lesson", "Teaches you one thing a year: +2 where you're weakest"
		end
		return "none", "Nothing more. They're a kid. It's plenty"
	end
	api.doorOf = doorOf

	-- what you call them: Mum is Mum here too, not her first name
	local function nameOf(life: any, rel: any): string
		local fam = pack.family
		return if fam and fam.isKin and fam.isKin(rel) then fam.call(life, rel) else tostring(rel.first)
	end
	-- ── what counts now ── { [gift] = { n, who, rel?, step? } }, the best of each
	function api.live(life: any): { [string]: any }
		local out: { [string]: any } = {}
		local function add(gift: string, n: number, who: string, rel: any?, step: number?)
			if n > 0 and (out[gift] == nil or n > out[gift].n) then
				out[gift] = { n = n, who = who, rel = rel, step = step }
			end
		end
		if type(life) ~= "table" then
			return out
		end
		for _, rel in life.relations or {} do
			if rel.userId == nil and (rel.alive or rel.bnKeep) then
				local step = B.stepOf(rel.bond)
				if rel.alive and step >= 2 then
					local gift = api.giftOf(life, rel)
					add(gift, api.size(gift, step), nameOf(life, rel), rel, step)
				elseif rel.bnKeep then
					local gift = rel.bnKept or api.giftOf(life, rel)
					add(gift, api.size(gift, 5) * B.KEPT, nameOf(life, rel), rel)
				end
			end
		end
		local old = type(life.bn) == "table" and life.bn.old
		if type(old) == "table" and B.GIFT[old.g] then
			add(old.g, B.OLD, tostring(old.who))
		end
		return out
	end
	-- in a Gate: { [live key] = share } (server/HunterLive/Power adds it under its own caps)
	function api.gate(life: any): { [string]: number }
		local out = {}
		for gift, x in api.live(life) do
			local key = B.GIFT[gift].gate
			if key then
				-- (guard is points: so many that this share less gets through)
				out[key] = if key == "guardPts" then x.n / (1 - x.n) else x.n
			end
		end
		return out
	end
	-- in the life: "price", "wage", "training"
	function api.sum(life: any, key: string): number
		local n = 0
		for gift, x in api.live(life) do
			if B.GIFT[gift].life == key then
				n = math.max(n, x.n)
			end
		end
		return n
	end

	-- ── the move two of you do ── its name, or nil (not close, no Hunter)
	function api.joint(life: any, rel: any): string?
		if not rel or not rel.alive or rel.userId ~= nil or not hunts(rel) or B.stepOf(rel.bond) < 3 then
			return nil
		end
		return B.JOINT[rel.class or "fighter"]
	end

	-- how much better somebody fights at your side (blows and Health: server/HunterLive/Dungeon)
	function api.beside(life: any, relId: any): (number, any?)
		for _, r in (type(life) == "table" and life.relations) or {} do
			if r.id == relId and r.alive and r.userId == nil then
				local step = B.stepOf(r.bond)
				return if step >= 2 then SMALL[step - 1] else 0, r
			end
		end
		return 0, nil
	end
	-- who you can ask into a Gate (GuildPeople.bonded, the Gate card's "Bring": nobody comes unasked).
	-- Your team comes in anyway, and somebody hurt beside you this year stays at home
	function api.canBring(life: any, _prank: number?): { any }
		local out: { any } = {}
		if type(life) ~= "table" or (life.age or 0) < ADULT then
			return out
		end
		local Party = require(script.Parent.Parent.Parent:WaitForChild("Engine"):WaitForChild("Party")) :: any
		local team = {}
		for _, m in (life.party and life.party.members) or {} do
			team[m.rel] = true
		end
		for _, r in life.relations or {} do
			local step = B.stepOf(r.bond)
			if r.alive and r.userId == nil and step >= 2 and hunts(r) and (r.age or 0) <= 64 and not team[r.id] and r.bnHurt ~= life.age then
				local joint = api.joint(life, r)
				local ok, look = pcall(Party.lookOf, api.sim, life, r)
				table.insert(out, {
					key = "bond:" .. tostring(r.id), rel = r.id, name = r.first .. (if r.last and r.last ~= "" then " " .. r.last else ""),
					rank = r.rank, class = r.class or "fighter", look = if ok then look else nil, step = step, joint = joint,
					role = B.STEPS[step].word .. (if joint then ": " .. joint .. ", with you" else ""),
				})
			end
		end
		table.sort(out, function(x, y)
			return if x.step ~= y.step then x.step > y.step else x.key < y.key
		end)
		return out
	end
	do
		local mod = script.Parent:FindFirstChild("GuildPeople")
		local ok, people = pcall(function()
			return mod and require(mod) :: any
		end)
		if ok and type(people) == "table" then
			people.bonded = api.canBring
		end
	end
	-- a Gate with you is over (Engine/Party.afterBattle): somebody who isn't in your team
	function api.cameWith(life: any, rel: any, won: boolean, hurt: boolean)
		if hurt then
			rel.bnHurt = life.age
		end
		rel.bond = math.min(100, (rel.bond or 0) + (if won then 4 else 2))
	end

	-- ── their page: five steps, what each gives ──
	local function gives(life: any, rel: any, step: number): { string }
		local out = {}
		if step <= 1 then
			return { "You know their name" }
		end
		local gift = api.giftOf(life, rel)
		table.insert(out, says(gift, api.size(gift, step)))
		local grown = (rel.age or 0) >= ADULT
		if step == 3 then
			if hunts(rel) then
				table.insert(out, string.format("%s: one move you do together, once a Gate", B.JOINT[rel.class or "fighter"]))
			elseif grown then
				table.insert(out, "Can stand by you in one hard fight a year")
			end
		elseif step == 2 and hunts(rel) then
			table.insert(out, "Comes into a Gate when you ask, and fights better for it")
		elseif step == 4 then
			local _, words = doorOf(life, rel)
			table.insert(out, words)
		elseif step == 5 and grown then
			table.insert(out, if hunts(rel) then "Saves you once a Gate, at your side, and once in your life" else "Saves your life, once")
			table.insert(out, "Leaves you " .. B.GIFT[gift].thing)
		end
		return out
	end
	function api.page(sim: any, life: any, rel: any): any?
		api.sim = sim
		if rel.userId ~= nil then
			return nil
		end
		local step = B.stepOf(rel.bond)
		local rows = {}
		for i, d in B.STEPS do
			table.insert(rows, { word = d.word, at = d.at, on = i == step, had = i < step, gives = gives(life, rel, i) })
		end
		local trade = if hunts(rel) then nil else tradeOf(life, rel)
		return { step = step, rows = rows, need = if B.STEPS[step + 1] then B.STEPS[step + 1].at - (rel.bond or 0) else nil, does = trade and trade.does or nil }
	end
	-- the one thing to do together this year: what brings you closest, that needs no fight
	local SKIP = { bl_ask = true, bl_dismiss = true, bl_past = true }
	local FIT = { mentor = { "bl_lesson" }, grandparent = { "bl_grand_story", "bl_baduk" }, child = { "bl_bedtime", "bl_school_play", "bl_games" }, sibling = { "bl_games", "bl_cook_together" }, friend = { "bl_karaoke", "bl_games" }, mother = { "bl_cook_together" }, father = { "bl_baduk" } }
	function api.best(rel: any, list: { any }?): any?
		local best, bestN = nil, -1
		for _, it in list or {} do
			-- (there's nothing to be sorry for with a friend)
			if it.enabled and not it.clash and not SKIP[it.id] and not (it.id == "bl_apologise" and B.stepOf(rel.bond) >= 2) then
				local n = if it.scene then 9 else 0
				for _, g in it.gains or {} do
					if g.key == "bond" then
						n = ((g.min or 0) + (g.max or g.min or 0)) / 2
					end
				end
				-- (a present is a guess until you know what they like)
				if it.id == "bl_gift" then
					n = if (rel.knownLikes or 0) > 0 then 10 else 4
				end
				-- (and what suits who they are)
				if (hunts(rel) and it.id == "bl_train") or (FIT[rel.kind] and table.find(FIT[rel.kind], it.id)) then
					n += 5
				end
				if n > bestN then
					best, bestN = it, n
				end
			end
		end
		return best and { id = best.id, name = best.short or best.name, cost = best.cost } or nil
	end
	-- a row of the PEOPLE tab (Engine/View)
	function api.row(sim: any, life: any, rel: any, list: { any }?): any?
		api.sim = sim
		if rel.userId ~= nil then
			return nil
		end
		local step = B.stepOf(rel.bond)
		local gift = api.giftOf(life, rel)
		if not rel.alive then
			return { step = step, word = "Remembered", now = if rel.bnKeep then says(rel.bnKept or gift, api.size(rel.bnKept or gift, 5) * B.KEPT) else nil }
		end
		local nxt = B.STEPS[step + 1]
		local more = nxt and gives(life, rel, step + 1)
		return {
			step = step, word = B.STEPS[step].word,
			now = if step >= 2 then says(gift, api.size(gift, step)) else nil,
			next = nxt and nxt.word or nil, need = nxt and nxt.at - (rel.bond or 0) or nil,
			gives = more and (more[2] or more[1]) or nil,
			best = api.best(rel, list),
		}
	end

	-- ── a step up: one line, once ──
	local function push(sim: any, life: any, report: any, text: string, tone: string?)
		if type(report) == "table" and type(report.entries) == "table" then
			sim:push(life, report, { kind = "system", tone = tone or "good", thread = "people", text = text })
		end
	end
	local NEWS = { "", "%s is a friend now.", "You and %s are close now.", "You and %s trust each other now.", "You and %s are bound for life." }
	-- (the first Hunter who is Close, however they came to be: what the two of you can do now, and
	-- where. Once in a life, in the same line as the step where there is one)
	local function how(life: any, rel: any): string?
		local st = state(life)
		local move = not st.toldHunt and life.age >= ADULT and rankOf(life) >= 1 and api.joint(life, rel)
		if not move then
			return nil
		end
		st.toldHunt = true
		return string.format("You two have a move together: %s. Pick %s under BRING on a Gate's card, then use your ultimate next to them.", move, rel.first)
	end
	function api.check(sim: any, life: any, report: any)
		if type(life) ~= "table" or not life.alive then
			return
		end
		local told = false
		local st = state(life)
		for _, rel in life.relations or {} do
			if rel.alive and rel.userId == nil then
				local step = B.stepOf(rel.bond)
				if rel.bnTop == nil then
					rel.bnTop = step -- (who you were born to, or met this way: no news)
				elseif step > rel.bnTop and not told then
					told = true
					rel.bnTop = step
					local gift = api.giftOf(life, rel)
					local text = string.format(NEWS[step], nameOf(life, rel))
					-- (a child is told what a child can use)
					if life.age >= ADULT or gift == "training" then
						local g = gives(life, rel, step)
						local first = how(life, rel)
						text ..= " " .. says(gift, api.size(gift, step)) .. "." .. (if first then " " .. first elseif g[2] and step ~= 4 then " " .. g[2] .. "." else "")
					end
					if step == 3 and not hunts(rel) and life.age >= ADULT and not st.toldClose then
						st.toldClose = true
						text ..= " Under PEOPLE you can see what comes next."
					end
					push(sim, life, report, text)
				end
				local first = how(life, rel)
				if first then
					-- (on a line of its own it says who)
					push(sim, life, report, (string.gsub(first, "^You two", "You and " .. nameOf(life, rel))))
				end
			end
		end
	end

	-- ── what they do for you, over the years ──
	local function why(life: any, rel: any): string
		local who = nameOf(life, rel)
		if rel.metAt == 0 then
			return string.format("you've known %s all your life", who)
		end
		return if rel.metAt then string.format("you've known %s since you were %d", who, rel.metAt) elseif KIN[rel.kind] then "you're " .. who .. "'s own" else "you never let " .. who .. " go"
	end
	local function give(sim: any, life: any, report: any, rel: any): boolean
		local kind, _, what = doorOf(life, rel)
		local ways = pack.ways
		if kind == "move" then
			state(life).moves[what.id] = nameOf(life, rel)
			push(sim, life, report, string.format("%s taught you %s. You can put it on your bar.", nameOf(life, rel), what.name))
		elseif kind == "shop" and ways then
			ways.open(sim, life, { k = "shop", name = "the shops " .. nameOf(life, rel) .. " knows", line = "You pay a bit less, and you can pay later.", why = why(life, rel) })
		elseif kind == "exam" and ways then
			ways.open(sim, life, { k = "exam", name = "the Association", line = "Your papers are on top of the pile.", why = why(life, rel) })
		elseif kind == "job" and ways then
			ways.open(sim, life, { k = "job", id = what, name = pack.careers[what].name, line = "They'd have you tomorrow.", why = why(life, rel) })
		elseif kind == "weapon" and ways then
			if rankOf(life) < 1 or not life.flags.licensed then
				return false -- (nobody makes one for somebody who can't carry it)
			end
			ways.open(sim, life, { k = "heirloom", name = nameOf(life, rel), line = nameOf(life, rel) .. " made it for you, and won't say how long it took.", why = why(life, rel) })
		elseif kind == "none" or kind == "bail" or kind == "mend" or kind == "lesson" then
			return kind ~= "none" -- (these are done every year they can be: below)
		end
		return true
	end
	-- (what a Trusted one does year by year: at most one of each)
	local function yearly(sim: any, life: any, report: any)
		local did = {}
		for _, rel in life.relations or {} do
			if not rel.alive or rel.userId ~= nil or B.stepOf(rel.bond) < 4 then
				continue
			end
			local kind = doorOf(life, rel)
			if did[kind] then
				continue
			end
			if kind == "bail" and not rel.bnPaid and life.age >= 18 and (life.money or 0) <= 0 then
				did[kind] = true
				rel.bnPaid = life.age
				local n = math.max(3, math.floor(life.age / 4))
				life.money = (life.money or 0) + n
				push(sim, life, report, string.format("You had nothing left. %s put %s on the table, and talked about the weather.", nameOf(life, rel), Money.say(n)))
			elseif kind == "mend" and (life.stats[sim.vital] or 100) < sim:maxHealthOf(life) * 0.6 then
				did[kind] = true
				life.stats[sim.vital] = math.min(sim:maxHealthOf(life), (life.stats[sim.vital] or 0) + 15)
				push(sim, life, report, string.format("%s fed you till you could walk straight. Health +15.", nameOf(life, rel)))
			elseif kind == "lesson" and life.age >= 10 then
				did[kind] = true
				local low = nil
				for _, key in { "strength", "agility", "vitality", "intelligence", "willpower", "charisma" } do
					if type(life.stats[key]) == "number" and (low == nil or life.stats[key] < life.stats[low]) then
						low = key
					end
				end
				if low then
					life.stats[low] = math.min(math.max(life.stats[low], sim:statCap(life, low)), life.stats[low] + 2)
				end
			end
		end
	end
	-- (somebody you haven't done anything with: slowly less)
	local function wear(life: any)
		local party = {}
		for _, m in (life.party and life.party.members) or {} do
			party[m.rel] = true
		end
		for _, rel in life.relations or {} do
			if rel.alive and rel.userId == nil then
				local bond = rel.bond or 0
				if rel.bnSeen == nil or bond > rel.bnSeen then
					rel.bnAt = life.age
				end
				-- (at home, or in your team: you see them every day)
				local daily = party[rel.id] or (KIN[rel.kind] and life.age < 18) or rel.married or (type(rel.fy) == "table" and rel.fy.live)
				local floor = if KIN[rel.kind] then B.FLOOR.kin else B.FLOOR.other
				if not daily and life.age >= 18 and life.age - (rel.bnAt or life.age) > B.REST and bond > floor then
					local was = B.stepOf(bond)
					rel.bond = math.max(floor, bond - B.WEAR)
					if was >= 4 and B.stepOf(rel.bond) < was and (rel.age or 0) >= ADULT then
						rel.bnCold = life.age
					end
				end
				rel.bnSeen = rel.bond
				-- (what they'd give is settled by the year, not by the first look at their page)
				if (rel.age or 0) >= ADULT then
					api.giftOf(life, rel)
				end
			end
		end
	end

	-- ── the cards ── (Events/Bond_Cards)
	local function first(life: any, want: (any) -> boolean): any?
		local best = nil
		for _, r in life.relations or {} do
			if r.userId == nil and want(r) and (best == nil or (r.bond or 0) > (best.bond or 0)) then
				best = r
			end
		end
		return best
	end
	local function free(life: any, id: string): boolean
		return not (life.history and life.history[id])
	end
	local MINE = { "bn_away", "bn_rival", "bn_trial", "bn_cover" }
	-- (this life's two: another two the next time, and none the last lives had)
	local function mine(life: any, id: string): boolean
		if not free(life, id) then
			return false
		end
		local at, n = hash(tostring(life.id) .. ":bonds"), 0
		for i = 0, #MINE - 1 do
			local k = MINE[(at + i) % #MINE + 1]
			if not (life.stale and life.stale[k]) then
				n += 1
				if k == id then
					return n <= B.MOST
				end
			end
		end
		return false
	end
	local function deal(life: any, id: string, rel: any): boolean
		local st = state(life)
		st.now, st.at = rel.id, life.age
		table.insert(life.scheduled, { event = id, age = life.age })
		return true
	end
	local function waiting(life: any): boolean
		local function own(id: any): boolean
			return type(id) == "string" and string.sub(id, 1, 3) == "bn_"
		end
		if own(life.pending) then
			return true
		end
		for _, id in life.queue do
			if own(id) then
				return true
			end
		end
		for _, x in life.scheduled do
			if own(x.event) then
				return true
			end
		end
		return false
	end
	local function card(sim: any, life: any): boolean
		if life.age < 18 or life.age - state(life).at < B.GAP or waiting(life) then
			return false
		end
		local cold = first(life, function(r)
			return r.alive and r.bnCold ~= nil and life.age - r.bnCold <= 2
		end)
		if cold and mine(life, "bn_away") then
			cold.bnCold = nil
			return deal(life, "bn_away", cold)
		end
		local rival = first(life, function(r)
			return r.alive and r.kind == "rival" and B.stepOf(r.bond) >= 3 and (r.age or 0) >= 18
		end)
		if rival and life.age >= 22 and mine(life, "bn_rival") then
			return deal(life, "bn_rival", rival)
		end
		local teach = first(life, function(r)
			return r.alive and (r.kind == "mentor" or hunts(r)) and B.stepOf(r.bond) >= 4 and (r.age or 0) >= 24
		end)
		if teach and rankOf(life) >= 1 and mine(life, "bn_trial") then
			return deal(life, "bn_trial", teach)
		end
		local pal = first(life, function(r)
			return r.alive and B.stepOf(r.bond) >= 4 and (r.age or 0) >= 18 and r.kind ~= "partner"
		end)
		if pal and life.age >= 20 and life.career and mine(life, "bn_cover") then
			return deal(life, "bn_cover", pal)
		end
		return false
	end

	function api.year(sim: any, life: any, report: any)
		api.sim = sim
		if not life.alive then
			return
		end
		wear(life)
		if life.age >= ADULT then
			-- (one door a year, so each is news)
			for _, rel in life.relations or {} do
				if rel.alive and rel.userId == nil and not rel.bnDoor and B.stepOf(rel.bond) >= 4 and give(sim, life, report, rel) then
					rel.bnDoor = life.age
					local kind = doorOf(life, rel)
					if kind ~= "bail" and kind ~= "mend" and kind ~= "lesson" then
						break
					end
				end
			end
		end
		yearly(sim, life, report)
		card(sim, life)
		api.check(sim, life, report)
	end

	-- (a card about somebody who has died and that was still in line: they can't stand there and say it
	-- was them. Anybody's, family or not: Family.luau calls it for its own)
	function api.unsay(life: any, rel: any)
		if type(life.bn) ~= "table" or life.bn.now ~= rel.id then
			return
		end
		for _, list in { life.scheduled, life.queue } do
			for i = #list, 1, -1 do
				local id = if type(list[i]) == "table" then list[i].event else list[i]
				if type(id) == "string" and string.sub(id, 1, 3) == "bn_" and id ~= "bn_lost" then
					table.remove(list, i)
				end
			end
		end
	end
	-- somebody died (Sim:relationDied): a Bound one leaves you something, and it's a card
	function api.died(_sim: any, life: any, rel: any)
		api.unsay(life, rel)
		if rel.userId ~= nil or not life.alive or life.age < 13 or B.stepOf(rel.bond) < 5 or (rel.age or 0) < ADULT then
			return
		end
		rel.bnKept = api.giftOf(life, rel)
		rel.bnLast = true
		if free(life, "bn_lost") and not waiting(life) then
			deal(life, "bn_lost", rel)
		else
			rel.bnKeep = true -- (the second time there's no card: it simply stays with you)
		end
	end

	function api.nowRel(life: any): any?
		local id = type(life.bn) == "table" and life.bn.now
		for _, r in life.relations or {} do
			if id and r.id == id then
				return r
			end
		end
		return nil
	end
	function api.afterChoice(sim: any, life: any, event: any, choice: any, report: any)
		if event and string.sub(event.id, 1, 3) == "bn_" then
			local rel = api.nowRel(life)
			local fx = choice and type(choice.result) == "table" and choice.result.bn
			if rel and type(fx) == "table" then
				if fx.bond and rel.alive then
					rel.bond = math.clamp((rel.bond or 0) + fx.bond, 0, 100)
				end
				if fx.keep then
					rel.bnKeep = true
					push(sim, life, report, string.format("What %s gave you stays with you: %s, for good.", nameOf(life, rel), string.lower(says(rel.bnKept or "hp", api.size(rel.bnKept or "hp", 5) * B.KEPT))))
				end
				if fx.friend and rel.kind == "rival" then
					rel.kind, rel.formerRival = "friend", true
				end
				if fx.exam and pack.ways then
					pack.ways.open(sim, life, { k = "exam", name = "the Association", line = "Your papers are on top of the pile.", why = why(life, rel) })
				end
				if fx.next then
					local other = first(life, function(r)
						return r.alive and r ~= rel and B.stepOf(r.bond) >= 2
					end)
					if other then
						other.bond = math.min(100, (other.bond or 0) + fx.next)
						push(sim, life, report, string.format("%s has it now. They keep it by the door.", other.first))
					end
				end
			end
		end
		api.check(sim, life, report)
	end
	B.TOKENS = { bnWho = 1, bnThing = 1, bnStill = 1, bnOther = 1, bnYears = 1 }
	function api.fillTokens(_sim: any, life: any, ctx: any)
		local rel = api.nowRel(life)
		local gift = rel and (rel.bnKept or api.giftOf(life, rel)) or "hp"
		ctx.bnWho = if rel then nameOf(life, rel) else "somebody"
		ctx.bnThing = B.GIFT[gift].thing
		ctx.bnStill = string.lower(says(gift, api.size(gift, 5) * B.KEPT))
		local other = first(life, function(r)
			return r.alive and r ~= rel and B.stepOf(r.bond) >= 2
		end)
		ctx.bnOther = other and other.first or "whoever comes by"
		local n = rel and rel.metAt and life.age - rel.metAt or life.age
		ctx.bnYears = if n <= 1 then "a year" else tostring(n) .. " years"
	end

	-- ── into the life ──
	local story = pack.lifeStory
	if story then
		local year, after = story.year, story.afterChoice
		story.year = function(sim: any, life: any, report: any, ...)
			year(sim, life, report, ...)
			api.year(sim, life, report)
		end
		story.afterChoice = function(sim: any, life: any, event: any, choice: any, report: any, ...)
			after(sim, life, event, choice, report, ...)
			api.afterChoice(sim, life, event, choice, report)
		end
	end
	if pack.variety then
		local merged = table.clone(pack.variety.TOKENS or {})
		for k, v in B.TOKENS do
			merged[k] = v
		end
		pack.variety.TOKENS = merged
		local tokens = pack.variety.tokens
		pack.variety.tokens = function(sim: any, life: any, ctx: any, text: string?)
			tokens(sim, life, ctx, text)
			if text == nil or string.find(text, "{bn", 1, true) then
				api.fillTokens(sim, life, ctx)
			end
		end
	end
	-- ── from one life to the next: one Bound person's thing ──
	local legacy = pack.legacy
	if legacy then
		local onStart, onEnd = legacy.onLifeStart, legacy.onLifeEnd
		local wrapped = setmetatable({}, { __index = legacy })
		function wrapped.onLifeStart(sim: any, life: any, data: any, report: any): { string }
			local lines = onStart(sim, life, data, report)
			local left = type(data) == "table" and data.bondLeft or nil
			if type(left) == "table" and B.GIFT[left.g] and life.age == 0 then
				state(life).old = { g = left.g, who = left.who }
				push(sim, life, report, string.format("There's a parcel in the hall, from somebody called %s. In it: %s. %s, all your life.", left.who, B.GIFT[left.g].thing, says(left.g, B.OLD)))
				data.bondLeft = nil
			end
			return lines
		end
		function wrapped.onLifeEnd(sim: any, life: any, data: any): { string }
			local lines = onEnd(sim, life, data)
			if type(data) == "table" and type(life.relations) == "table" and not life.bnDone then
				life.bnDone = true
				local best = nil
				for _, r in life.relations do
					if r.userId == nil and (r.age or 0) >= ADULT and B.stepOf(r.bond) >= 5 and (r.alive or r.bnLast) and (best == nil or (r.alive and not best.alive) or (r.alive == best.alive and r.bond > best.bond)) then
						best = r
					end
				end
				data.bondLeft = if best then { g = best.bnKept or api.giftOf(life, best), who = best.first .. (if best.last and best.last ~= "" then " " .. best.last else "") } else nil
			end
			return lines
		end
		pack.legacy = wrapped
	end
	return api
end

return B
