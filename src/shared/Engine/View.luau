--[[
	THE VIEW (v0.12, moved out of Sim.luau, which is at the type checker's limit): everything the
	screen is told about a life, built fresh after every action. Sim:view(life) calls View.view.
]]

local Util = require(script.Parent.Util)
local Conditions = require(script.Parent.Conditions)
local Renown = require(script.Parent.Renown)
local Avatar = require(script.Parent.Avatar)
local Expedition = require(script.Parent.Expedition)
local Jobs = require(script.Parent.Jobs)
local Bag = require(script.Parent.Bag)
local Market: any = require(script.Parent.Market) :: any
local Money = require(script.Parent.Money)
-- (v0.19) the party (pack.party): nil everywhere for a pack without one
local Party: any = require(script.Parent.Party) :: any
-- a card that's played: what can be pressed now, and what it shows (Engine/Scenes)
local Battle: any = require(script.Parent.Battle) :: any
local Scenes: any = require(script.Parent.Scenes) :: any

local View = {}

local GRADE_LETTERS = { "E", "D", "C", "B", "A", "S" }

-- a deterministic roll from a string (the same as Sim's): looks for people with no stored look
local function hashRoll(key: string)
	local h = 5381
	for i = 1, #key do
		h = (h * 33 + string.byte(key, i)) % 2147483647
	end
	if h == 0 then
		h = 1
	end
	return function(n: number): number
		h = (h * 48271) % 2147483647
		return (h % n) + 1
	end
end

-- (the DO tab) an emblem the client already knows, for when it can't draw an activity's own
-- `icon` yet: the pack's emblem for the activity's heading (pack.activityEmblems), else the
-- engine's own guess from what the activity gives
local function activityEmblem(self: any, act: any): string
	local byCategory = self.pack.activityEmblems
	local own = byCategory and byCategory[act.category or ""]
	if type(own) == "string" then
		return own
	end
	return self:activityIcon({ category = act.category, result = act.result, win = act.win })
end

-- one row of the shop (nil: not for sale to this life this year). The shop's screen and the Forge's
-- BUY tab (server/HunterForge) both list these, so they never disagree on stock or price.
function View.shopRow(self: any, life: any, id: string): any?
	local pack = self.pack
	local g = pack.gear and pack.gear[id]
	if not g then
		return nil
	end
	-- boss drops and other unique items aren't for sale (unless the shop's shelf has it
	-- this year: Sim:onShelf)
	local shelf = g.unique and self:onShelf(life, id, g)
	if g.unique and not shelf then
		return nil
	end
	local owned = (life.gear ~= nil and life.gear[g.slot] == id) or (life.stash ~= nil and table.find(life.stash, id) ~= nil)
	local ok, why = true, nil
	if g.minAge and life.age < g.minAge then
		ok, why = false, "Age " .. g.minAge .. "+"
	end
	if ok then
		ok, why = Conditions.check(g.requires, life, pack, { noChance = true })
	end
	local listed = (if shelf then g.shelfPrice else g.price) or 0
	local price = self:priceFor(life, listed, g.slot)
	-- (pack.ways) why it costs this much here, and what they'd let you pay later
	local _, because = nil, nil
	local later = nil
	if pack.ways then
		_, because = pack.ways.off(life, g.slot)
	end
	if ok and life.money < price then
		local owe, word = 0, nil
		if pack.ways then
			owe, word = pack.ways.slate(life)
		end
		if price - math.max(0, life.money) <= owe then
			later = string.format("Pay %s now, the rest later. %s", Money.say(math.max(0, life.money), pack.meta.currency), word or "")
		else
			ok, why = false, "Needs " .. Money.say(price, pack.meta.currency)
		end
	end
	-- (a card waiting doesn't close the shop: the walked city keeps one waiting most of the time)
	if ok and (not life.alive or life.run) then
		ok, why = false, if life.run then "Not now" else "This life is over"
	end
	return {
		id = id,
		name = g.name,
		slot = g.slot,
		price = price,
		listPrice = if price ~= listed then listed else nil,
		desc = g.desc or "",
		effect = g.effect or "",
		enabled = ok,
		reason = why,
		owned = owned,
		rarity = g.rarity or "common",
		look = g.look,
		minAge = g.minAge,
		set = g.set,
		-- (a weapon: its class and grade, for the shop's filters; shelf: this year only)
		class = g.weapon and g.weapon.class or nil,
		rank = g.weapon and g.weapon.grade or g.rank or nil,
		grade = if g.weapon then GRADE_LETTERS[g.weapon.grade] elseif g.rank then GRADE_LETTERS[g.rank] else nil,
		shelf = shelf or nil,
		because = because,
		later = later,
	}
end

-- the card in front of a life, on its own (Sim:cardView asks for no more than this)
function View.pending(self: any, life: any): any?
	local pack = self.pack
	local v: any = {}
	if life.pending then
		local event = self.eventsById[life.pending]
		local choices = {}
		-- a scene with someone: the bond it promises is the bond with them
		local sceneCtx = nil
		if life.sceneRel and event.social then
			local rel = self:relationById(life, life.sceneRel)
			if rel then
				sceneCtx = { target = rel }
			end
		end
		-- (a card you play, Engine/Scenes, unless this time it's one to read)
		local plays = event.play ~= nil and Scenes.plays(self, life, event)
		for i, c in event.choices do
			local ok, why = Conditions.check(c.requires, life, pack, { noChance = true })
			-- (an answer only some lives have: the others aren't shown a locked button)
			if (c.hide and not ok) or (c.played and not plays) then
				continue
			end
			-- (v0.19) your party in this fight: who's there and what they add, on the hint; the
			-- chips are what you'd really get (their shares out, what they take off a loss)
			local partyLine: string? = nil
			local shown = c
			-- the boss this choice fights (one, or one of a list: then it's a surprise until the room)
			local bossDef = nil
			if type(c.battle) == "table" then
				bossDef = if #c.battle > 0 and pack.bosses and pack.bosses[c.battle[1]] then { name = if #c.battle > 1 then true else pack.bosses[c.battle[1]].name } else nil
			elseif c.battle and pack.bosses then
				bossDef = pack.bosses[c.battle]
			end
			if c.clash and c.clash.party and ok then
				local sup = Party.support(self, life, c.clash)
				partyLine = Party.supportText(self, sup)
				if bossDef and sup then
					partyLine = (partyLine or "") .. " In the boss room they fight beside you, every turn."
				end
				shown = Party.displayChoice(self, life, c)
			end
			local hint = if bossDef
				then ((if c.hint then self:render(life, c.hint) .. " " else "") .. (if pack.raid and pack.raid.auto then "You go in and it plays out; when it pauses, push on or pull out." else "A battle in turns: every turn, you choose."))
				elseif c.hint then self:render(life, c.hint)
				else nil
			if partyLine then
				hint = (if hint then hint .. " " else "") .. partyLine
			end
			local clash = if c.clash and ok then self:clashPreview(life, c.clash) else nil
			-- (a story Gate that is walked, and knows how hard its own fight is: the pack's word for it, Games/BitLeveling/GotAwayCards)
			local level = if clash and clash.threat and c.story and pack.gotAway then pack.gotAway.threat(self, life, c.story) else nil
			if level then
				clash.threat = Battle.threatAt(level)
			end
			table.insert(choices, {
				index = i,
				label = self:render(life, c.label),
				hint = hint,
				-- (say: what comes of it is written on the button, not only on its tip. A phone has no hover)
				say = if c.say and c.hint then self:render(life, c.hint) else nil,
				enabled = ok,
				reason = why,
				clash = clash,
				stakes = if c.clash and ok then self:stakesView(shown, life, sceneCtx) else nil,
				-- (v0.16) a battle in turns: the way you fight is picked every turn, not here
				battle = if bossDef then (bossDef.name or true) else nil,
				-- (raid mode) the way into a Gate: one button, and the stages it leads through
				go = if c.go then true else nil,
				stages = if c.go and pack.raid and pack.raid.auto then (function()
					local list = {}
					for _, id in (if type(c.halls) == "table" then c.halls elseif c.halls then { c.halls } else {}) :: { any } do
						local d = pack.bosses and pack.bosses[id]
						table.insert(list, (d and d.kind) or "halls")
					end
					local first = if type(c.battle) == "table" then c.battle[1] else c.battle
					local d = first and pack.bosses and pack.bosses[first]
					table.insert(list, (d and d.kind) or "boss")
					return list
				end)() else nil,
				-- a plain choice says what it gives too
				gains = if not c.clash and c.result then self:stakesOf(c.result, nil, nil, life, sceneCtx) else nil,
			})
		end
		local tone = nil
		for _, tag in event.tags or {} do
			if tag == "danger" or tag == "crime" then
				tone = "danger"
			elseif (tag == "strange" or tag == "tidetouched") and tone == nil then
				tone = "strange"
			end
		end
		v.pending = {
			id = event.id,
			title = self:render(life, event.title),
			text = self:render(life, event.text) .. (if self.cardNote then self.cardNote(life, event) else "") .. (pack.childhood and pack.childhood.note(life, event) or ""),
			choices = choices,
			tone = tone,
			art = event.art,
			dialogue = if event.dialogue then self:dialogueView(life, event.dialogue) else nil,
			story = if event.story and self.storylinesById[event.story] then { name = self.storylinesById[event.story].name, tone = self.storylinesById[event.story].tone } else nil,
			terms = self:termsIn(life, event),
			why = self:whyOf(life, event),
			thread = self:threadOf(life, event),
			-- (somebody of the family stands next to you in the picture: Games/BitLeveling/Family)
			with = if pack.family then pack.family.beside(self, life, event.id) else nil,
			-- (Rank Day: who else is in the hall for you, Games/BitLeveling/Childhood)
			guests = if pack.childhood and pack.childhood.guests then pack.childhood.guests(self, life, event) else nil,
			linked = event.when ~= nil and (event.when.linked == true or event.when.linkedRough == true),
			-- (v0.13) a card of an episode shows where it is in it; a card can have a look of its own
			episode = self:episodeTag(event),
			theme = event.theme or (event.episode and pack.episodes and pack.episodes[event.episode] and pack.episodes[event.episode].theme) or nil,
			rare = event.rare == true or nil,
			-- (a story moment is another kind of card: Validate lists the kinds)
			special = event.special,
			-- (it's somebody in the walked city who tells it: the card may come up out there)
			street = event.street == true or nil,
			-- (v0.14) a cutscene played before the card (client/UI/Stage.luau)
			scene = self:sceneView(life, event),
		}
		if v.pending.linked then
			local friend = self:focusLinked(life, event.when.linkedRough == true)
			if friend then
				v.pending.friend = {
					name = friend.first .. (if friend.last ~= "" then " " .. friend.last else ""),
					appearance = friend.appearance,
				}
			end
		end
		if plays then
			Scenes.dress(self, life, event, v.pending)
		end
		-- (a moment of a childhood that is walked: Games/BitLeveling/Childhood)
		v.pending.walk = if pack.childhood then pack.childhood.view(self, life, event) else nil
	end
	return v.pending
end

function View.view(self: any, life: any): any
	self:settlePending(life)
	local pack = self.pack
	local district = self:districtDef(life)
	local side = self:sideDef(life)
	local form = pack.forms[life.form]
	local v = {
		id = life.id,
		alive = life.alive,
		first = life.first,
		last = life.last,
		age = life.age,
		year = life.year,
		-- (BitLeveling) a calendar can say how a year is written (pack.calendar.label)
		yearLabel = if type(pack.calendar.label) == "function" then pack.calendar.label(life.year) else nil,
		bornYear = life.bornYear,
		bornEra = life.bornEra,
		-- the age this life opens in: the one it was born into, or, for a life that starts
		-- grown (a mode), the one the City is in on its first day
		openingEra = life.bornEra or (pack.calendar.openingByWorld and pack.calendar.openingByWorld[life.world.era]) or nil,
		money = life.money,
		sanity = if pack.noSanity then nil else life.sanity,
		-- (a game with a mana pool: sim.mpOf says how much this life holds)
		mp = if self.mpOf then self.mpOf(self, life) else nil,
		stats = Util.deepCopy(life.stats),
		actionsLeft = life.actionsLeft,
		actionsPerYear = self:actionsPerYear(life),
		district = {
			id = life.district,
			name = district.name or life.district,
			number = district.number or 0,
			corp = district.corp,
			-- (a pack with countries) the country and city it's in
			country = district.country,
			city = district.city,
		},
		-- (a pack with countries) where this life was born, and whether the creator picked it
		born = if life.bornDistrict then { district = life.bornDistrict, country = life.bornCountry, picked = life.bornPicked == true } else nil,
		side = { id = life.side, name = side.name or life.side, short = side.short or life.side, rich = life.side == pack.sides.order[1] },
		zone = self:zoneLabel(life),
		livingCost = self:livingCost(life),
		wageMult = math.floor(self:wageMult(life) * 100 + 0.5) / 100,
		form = { id = life.form, name = if form then form.name else life.form, desc = if form then form.desc else "" },
		cause = life.cause,
		heirOf = life.heirOf,
		fileNo = tonumber(life.id) and (tonumber(life.id) % 9000 + 1000) or 1000,
		gear = {},
		conditions = {},
		appearance = self:appearance(life),
		generation = life.generation or 1,
		score = self:score(life),
		ambitions = {},
		run = self:runView(life),
		episodes = self:episodesView(life),
		onCrewRun = life.run ~= nil and life.run.crew == true,
		-- (v0.16) a turn-based fight against a big boss: this life's own (the server fills in
		-- a fight with friends, and the one you joined, from every fighter's life)
		battle = if life.battle then self:battleView(life) elseif life.battleWith then { joined = life.battleWith } else nil,
		battleDone = life.battleDone,
		quests = self:questsView(life),
		expeditions = Expedition.list(self, life),
		traits = self:traitsView(life),
		talent = self:talentView(life),
		affinities = self:affinitiesView(life),
		books = self:booksView(life),
		mode = life.mode,
		style = self:styleView(life),
		daily = self:dailyView(life),
		chapter = self:chapterView(life),
		origin = self:originView(life),
		-- (pack.variety) what the birth reveal shows of this life's own world
		reveal = if pack.variety then pack.variety.revealView(self, life) else nil,
		maxHealth = self:maxHealthOf(life),
		renown = Renown.view(self, life),
		office = Renown.officeView(self, life),
		hold = Renown.holdOf(self, life.district),
		markets = self:marketsView(life),
		home = self:homeView(life),
		-- (pack.homes.shop) the homes the shop sells
		homes = Market.homesView(self, life),
		crisis = self:crisisView(life),
		mood = self:moodView(life),
		-- (v0.18) what the life is about right now (Engine/Focus.luau)
		focus = (require(script.Parent.Focus) :: any).view(self, life),
		household = if life.household then { owns = life.household.owns, business = life.household.business, office = life.household.office } else nil,
		story = self:storyView(life),
		known = self:knownView(life),
		perkTrait = if life.perkTrait and self:traitDef(life.perkTrait) then self:traitDef(life.perkTrait).name else nil,
		-- (v0.19) your party, for the life screen's PARTY button (Engine/Party)
		party = Party.summary(self, life),
	}
	for _, a in life.ambitions or {} do
		local def = self:ambitionDef(a.id)
		if def then
			local progress, have, need, of = self:ambitionProgress(life, def)
			table.insert(v.ambitions, { id = a.id, name = def.name, desc = def.desc, progress = progress, have = have, need = need, of = of })
		end
	end
	local wear = pack.wearables
	for _, g in self:gearIn(life) do
		-- (builds) what's worn has a page of its own (v.wearables)
		if not (wear and wear.isWearable(g.id)) then
			table.insert(v.gear, { slot = g.slot, id = g.id, name = g.def.name, grade = g.def.weapon and g.def.weapon.word or nil, desc = g.def.desc, effect = g.def.effect, rarity = g.def.rarity, unique = g.def.unique == true, look = g.def.look, set = g.def.set, level = if type(pack.gearLevel) == "function" then pack.gearLevel(life, g.id) else nil })
		end
	end
	-- (builds) the life's build and archetype (pack.builds), and what it wears (pack.wearables)
	if pack.builds then
		v.build = pack.builds.view(self, life)
		-- the class it awakened into (the life screen shows it by the name: HunterUi.lifeClass)
		if pack.builds.classOf then
			v.hunterClass = pack.builds.classOf(life)
		end
	end
	if wear then
		v.wearables = wear.view(self, life)
	end
	for _, c in life.conditions or {} do
		local def = pack.conditions and pack.conditions[c.id]
		if def then
			table.insert(v.conditions, { id = c.id, name = def.name, desc = def.desc, years = c.years, good = def.good == true or nil })
		end
	end
	if pack.gear then
		v.shop = {}
		for _, id in pack.gear.order or {} do
			local row = View.shopRow(self, life, id)
			if row then
				table.insert(v.shop, row)
			end
		end
	end
	if life.career then
		local def = pack.careers[life.career.id]
		v.career = {
			id = life.career.id,
			name = self:careerName(life),
			rank = def.ranks[life.career.rank],
			rankIndex = life.career.rank,
			rankCount = #def.ranks,
			salary = self:salaryOf(life),
			years = life.career.years,
			nextAt = if def.promoteAt then def.promoteAt[life.career.rank] else nil,
			promoteStat = def.promoteStat or self.roles.work,
			-- what the next rank is waiting on
			nextRank = def.ranks[life.career.rank + 1],
			statNow = life.stats[def.promoteStat or self.roles.work] or 0,
			rankYears = life.career.rankYears or 0,
			yearsNeed = def.yearsPerRank or 2,
			jobs = life.career.jobs or 0,
			jobsNeed = if pack.jobs then (pack.jobs.perRank or 2) else nil,
		}
	end
	v.world = {}
	for _, var in pack.world do
		local value = life.world[var.key]
		if var.hide and value and var.hide[value] then
			continue -- not something anyone could know about yet
		end
		table.insert(v.world, {
			key = var.key,
			name = var.name or var.key,
			value = value,
			label = if var.labels and value then var.labels[value] else tostring(value),
			note = if var.notes and value then var.notes[value] else nil,
		})
	end
	v.relations = {}
	local partyOn = Party.enabled(self)
	for _, rel in life.relations do
		local def = pack.relationKinds[rel.kind] or {}
		if partyOn and rel.userId == nil then
			Party.ensure(self, life, rel)
		end
		local doable = if rel.alive then self:interactionsFor(life, rel) else nil
		table.insert(v.relations, {
			-- (pack.bonds) the step, what they give now, what's next, the best thing to do together
			bn = if (pack :: any).bonds then (pack :: any).bonds.row(self, life, rel, doable) else nil,
			-- (v0.19) who they are as a Hunter, and whether they're in your party
			rank = if partyOn then rel.rank else nil,
			rankLetter = if partyOn and (rel.rank or 0) > 0 then Party.letter(rel.rank) else nil,
			className = if partyOn and (rel.rank or 0) > 0 then Party.CLASS_NAMES[rel.class or "fighter"] else nil,
			inParty = if partyOn and Party.memberOf(life, rel.id) then true else nil,
			roster = rel.roster,
			id = rel.id,
			kind = rel.kind,
			kindName = if rel.userId then "Linked friend" elseif rel.married and pack.marriage and pack.marriage.on then (pack.marriage.word or "Spouse") elseif rel.formerRival then "Friend (once a rival)" else (def.name or rel.kind),
			married = rel.married == true or nil,
			formerRival = rel.formerRival == true or nil,
			name = rel.first .. (if rel.last ~= "" then " " .. rel.last else ""),
			age = rel.age,
			bond = rel.bond,
			alive = rel.alive,
			fate = rel.fate,
			job = rel.job,
			jobShort = rel.jobShort,
			role = rel.role,
			sheet = if rel.userId then rel.sheet else nil,
			heir = def.heir == true,
			linked = rel.userId ~= nil,
			online = rel.online == true,
			player = rel.player,
			userId = rel.userId,
			interactions = doable,
			-- linked friends send their real, current look; everyone else has a stored one
			appearance = if rel.userId and rel.appearance
				then rel.appearance
				else {
					look = rel.look or Avatar.randomLook(pack, hashRoll(tostring(life.id) .. ":" .. tostring(rel.id))),
					age = rel.age,
					form = "human",
					-- (BitLeveling) who they are, for their R6 look: the party screen's (Party.lookOf)
					person = if partyOn and rel.userId == nil then Party.lookOf(self, life, rel) else nil,
				},
		})
	end
	v.pending = View.pending(self, life)
	v.activities = {}
	local workCtx = self:workCtx(life)
	-- (pack.doList caps) a capped set, like the class skills, lists only its first few: the
	-- ones you can do now first
	local caps = pack.activityCategories and pack.activityCategories.doCaps
	local capped: { [string]: { any } } = {}
	if caps then
		for _, act in pack.activities do
			if act.listCap and caps[act.listCap] and not act.unlisted then
				local visible, enabled = self:activityState(life, act)
				if visible then
					capped[act.listCap] = capped[act.listCap] or {}
					table.insert(capped[act.listCap], { act = act, on = enabled })
				end
			end
		end
	end
	local capKeep: { [string]: boolean } = {}
	for key, list in capped do
		local n = 0
		for pass = 1, 2 do
			for _, c in list do
				if n < caps[key] and (c.on == (pass == 1)) then
					n += 1
					capKeep[c.act.id] = true
				end
			end
		end
	end
	for _, act in pack.activities do
		local visible, enabled, why = self:activityState(life, act)
		-- (pack.doList) only what the DO tab lists: an `unlisted` activity is still in the
		-- content (cards, quests and the server can use it), just not offered here, and a kept
		-- one may be listed only between two ages (listFrom, listTo)
		if visible and (act.unlisted or (act.listFrom and life.age < act.listFrom) or (act.listTo and life.age > act.listTo)) then
			visible = false
		end
		if visible and act.listCap and caps and caps[act.listCap] and not capKeep[act.id] then
			visible = false
		end
		if visible then
			table.insert(v.activities, {
				id = act.id,
				name = self:render(life, act.name) .. (if act.caseId then (self:caseLabel(life, act.caseId) or "") else ""),
				caseId = act.caseId,
				turf = act.turfFoe == true or nil,
				desc = self:render(life, act.desc),
				category = act.doGroup or act.category,
				icon = self:activityIcon(act),
				emblem = activityEmblem(self, act),
				done = life.actUsed[act.id] == life.age,
				gains = if act.result then self:stakesOf(act.result, nil, nil, life, workCtx) elseif act.win then self:stakesOf(act.win, nil, nil, life, workCtx) else nil,
				-- a risk: what each way of going in would win or cost
				stakes = if act.clash and enabled then self:stakesView(act, life, workCtx) else nil,
				family = act.family == true,
				move = act.move,
				shop = act.shop == true,
				market = act.market,
				daily = act.daily == true,
				cost = self:activityCost(life, act),
				paid = if pack.family then pack.family.paid(life, act) else nil, -- ("Mum pays")
				enabled = enabled,
				reason = why,
				clash = if act.clash and enabled then self:clashPreview(life, act.clash) else nil,
			})
		end
	end
	-- (pack.doList trim) the whole list stays short: past the game's limit the least needed
	-- are left off for this year
	local doTrim = pack.doTrim
	if doTrim then
		local entries = {}
		for _, a in v.activities do
			table.insert(entries, { id = a.id, enabled = a.enabled, shop = a.shop or a.market ~= nil })
		end
		local off = doTrim(entries)
		if next(off) ~= nil then
			local kept = {}
			for _, a in v.activities do
				if not off[a.id] then
					table.insert(kept, a)
				end
			end
			v.activities = kept
		end
	end
	-- what comes with the years: the next few of the list that only wait for your age (the DO tab
	-- shows them while a childhood has little to do)
	if #v.activities < 7 and life.alive and life.age < 18 then
		local soon = {}
		for _, act in pack.activities do
			local at = math.max(act.minAge or 0, act.listFrom or 0)
			if at > life.age and at <= 18 and not act.unlisted and not (act.shop or act.market or act.move) and not (act.listTo and act.listTo < at) and Conditions.check(act.when, life, pack, { noChance = true }) then
				table.insert(soon, { id = act.id, name = self:render(life, act.name), at = at, emblem = activityEmblem(self, act) })
			end
		end
		table.sort(soon, function(a, b)
			return if a.at ~= b.at then a.at < b.at else a.id < b.id
		end)
		v.soon = table.move(soon, 1, math.min(#soon, 5), 1, {})
	end
	v.careers = {}
	for _, id in pack.careers.order do
		local def = pack.careers[id]
		if not (def.company and not district.corp) then
			local ok, why = self:careerState(life, id)
			table.insert(v.careers, {
				id = id,
				name = if def.company then (district.corp or def.name) else def.name,
				desc = def.desc,
				firstRank = def.ranks[1],
				salary = self:salaryFor(life, id, 1),
				enabled = ok,
				reason = if ok then nil else why,
				because = if ok then why else nil, -- (pack.ways: they'd have you, and why)
				current = life.career ~= nil and life.career.id == id,
			})
		end
	end
	v.rep = self:repView(life)
	local diff = self:difficultyDef(life)
	v.difficulty = if diff then { id = life.difficulty, name = diff.name, color = diff.color, lives = self:livesOf(life), loot = self:lootMult(life) } else nil
	v.socialLeft = life.socialLeft
	v.socialPerYear = self:socialPerYear(life)
	v.jobs = Jobs.view(self, life)
	-- (v0.13) the long game: streets, cases, feats, what part of life this is, what you own
	v.turf = self:turfView(life)
	v.cases = self:casesView(life)
	v.feats = self:featsView(life)
	v.phase = self:phaseView(life)
	v.stash = self:stashView(life)
	v.loadouts = self:loadoutsView(life)
	v.bag = Bag.view(life)
	local weak, weakPay = self:weakGear(life)
	v.weak = if #weak > 1 then { n = #weak, pay = weakPay } else nil
	v.sets = {}
	for _, s in self:activeSets(life) do
		table.insert(v.sets, { id = s.id, name = s.name, pieces = s.pieces, desc = s.bonus.desc })
	end
	v.caps = {}
	for _, key in pack.stats.order or {} do
		if key ~= self.vital then
			v.caps[key] = self:statCap(life, key)
		end
	end
	-- (v0.17) how long this body is good for; a Bloodfiend's blood and its years
	v.lifespan = self:lifespanOf(life)
	v.bloodStage = self:bloodStageName(life)
	v.trainer = self:trainerView(life)
	-- what your stats are doing for you
	v.perks = self:perksView(life)
	local natureId = self:nature(life)
	local natureDef = natureId and pack.stats.natures[natureId]
	v.nature = if natureDef then { stat = natureId, name = natureDef.name, desc = natureDef.desc } else nil
	v.death = life.death
	-- (BitLeveling) the life's mystery thread, and the NEXT GOAL: one clear thing to do, and why
	-- (Games/BitLeveling/Opening.luau; the server adds what only the account's record knows)
	if pack.opening then
		v.opening = pack.opening.view(self, life)
		-- (pack.lifeLoops) home, work, money, body: the life's bars and what comes first
		v.loops = if pack.lifeLoops then pack.lifeLoops.view(self, life) else nil
		v.nextGoal = pack.opening.nextGoal(self, life, nil)
		-- (pack.birthday) what the next years hold, and what this one brought (Games/BitLeveling/Birthday.luau)
		v.birthday = if pack.birthday then pack.birthday.view(self, life) else nil
	end
	-- (BitLeveling) the Association's standing and what the life owns, for the profile
	if pack.estate then
		v.estate = pack.estate.view(self, life)
	end
	-- (BitLeveling) the FAMILY page: who they are, what they do for you, what they need
	if pack.family then
		v.family = pack.family.view(self, life, v.relations)
	end
	if not life.alive then
		v.heirs = {}
		for _, rel in self:heirs(life) do
			table.insert(v.heirs, { id = rel.id, name = rel.first .. " " .. rel.last, age = rel.age })
		end
	end
	return v
end

return View
