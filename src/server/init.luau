--[[
	LifeSim server.
	Server-authoritative: the client only ever asks for actions; every roll,
	stat change and save happens here.

	Remotes (in ReplicatedStorage.LifeSim.Remotes):
		Request (RemoteFunction)  client -> server: Request:InvokeServer(action, payload) -> response
		Push    (RemoteEvent)     server -> client: live updates (linked friends, invites, toasts)
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local ProfileStore = require(script.ProfileStore)
local Leaderboards = require(script.Leaderboards)
local Crews = require(script.Crews)
local WorldEvents = require(script.WorldEvents)
local Store = require(script.Store)
local Codes = require(script.Codes)
local City = require(script.City)
local Surnames = require(script.Surnames)
local Admin = require(script.Admin)
local Progress = require(script.Progress)
local Guide = require(script.Guide)
local Duels = require(script.Duels)
local Battles = require(script.Battles)
local HunterLive = require(script.HunterLive)
local HunterMarket = require(script.HunterMarket)
local HunterForge = require(script.HunterForge)

local Server = {}

local started = false

local TEMPLATE = {
	version = 2,
	lanterns = {},
	fates = {}, -- (BitLeveling) [fate id] = times this player's lives ended in it
	glow = 0,
	unlocked = {},
	livesPlayed = 0,
	bestAge = 0,
	links = {}, -- [tostring(userId)] = { name = displayName, since = os.time() }
	records = {}, -- [recordId] = os.time() when first earned
	cosmetics = {}, -- ["category:id"] = true for cosmetics unlocked (Glow, store, streaks)
	lastLook = nil, -- the look picked for the last life (the creator starts from it)
	authority = nil, -- (BitLeveling) the Authority THE SYSTEM left somebody: the player's, for every life (HunterLive/Authority)
	owned = {}, -- [store item key] = true
	receipts = {}, -- recent store PurchaseIds, so a receipt is never granted twice
	daily = { lastDay = 0, streak = 0 },
	bests = {}, -- personal bests already sent to the leaderboards
	settings = { rough = false, music = true, musicVolume = 0.6, sfxVolume = 0.8, uiScale = "auto", effects = true, intro = "short" },
	codex = {}, -- [lore entry id] = os.time() when first found (lore is kept across lives)
	surname = nil, -- { name, tier } once rolled; new lives carry it
	pendingSurname = nil, -- a roll waiting to be kept or passed on
	rolls = 3, -- surname rolls in hand (earned by playing, never sold)
	pity = 0, -- rolls since the last Rare or better
	lunacy = 0, -- the premium currency (earned a little by playing, bought in the store)
	pendingTalent = nil, -- the talent the next life is born with (rolled before it starts)
	talentFree = nil, -- { day, used }: today's free talent rerolls
	talentPity = 0, -- Rare-or-better rerolls since the last Legendary or better
	affinities = {}, -- up to two sins the player leans toward (shape talent rolls)
	dailyEventDay = 0, -- the day today's City event was last done
	stories = {}, -- [storyline id] = { lives = n, endings = { [ending] = true } }: the stories this player has lived
	recentStories = {}, -- the last few storyline ids (so the next birth rolls a different one)
	recentEvents = {}, -- what the last few lives met: those events are much rarer in the next
	difficulty = nil, -- the difficulty last picked (the start screen remembers it)
	flags = {}, -- seenIntro, tutorialDone
	-- dailyGoals = nil (today's three goals: Games/BitLeveling/DailyGoals, server/Opening)
	-- guild = nil (the guild this player founded: name, logo, members; server/HunterLive/GuildBook)
	-- opening = nil (what the last life handed down to the next: Games/BitLeveling/Opening)
	-- life = nil (the current life lives here once started)
}

local LOG_TAIL = 150
local RATE_WINDOW = 1 -- seconds
local RATE_MAX = 8 -- requests per window
local MAX_LINKS = 8
local INVITE_TTL = 120 -- seconds
local DAILY_GLOW = { 1, 1, 2, 1, 2, 2, 4 } -- Glow for days 1-7 of a login streak (then it repeats)

local function tail(list, n: number)
	local out = {}
	for i = math.max(1, #list - n + 1), #list do
		table.insert(out, list[i])
	end
	return out
end

local function titleCase(s: string): string
	return (string.gsub(string.lower(s), "(%a)([%w'%-]*)", function(a, b)
		return string.upper(a) .. b
	end))
end

-- Player-typed names must go through Roblox's text filter before anyone sees them.
-- (one text as everybody may see it; it errors when the filter can't be reached)
local function throughFilter(player: Player, text: string): string
	local filtered = TextService:FilterStringAsync(text, player.UserId, Enum.TextFilterContext.PublicChat)
	return filtered:GetNonChatStringForBroadcastAsync()
end
local function filterName(player: Player, raw: any): string?
	if type(raw) ~= "string" then
		return nil
	end
	local cleaned = string.gsub(raw, "[^%a%-' ]", "")
	cleaned = string.gsub(cleaned, "^%s+", "")
	cleaned = string.gsub(cleaned, "%s+$", "")
	cleaned = string.sub(cleaned, 1, 16)
	if #cleaned < 2 then
		return nil
	end
	local ok, result = pcall(throughFilter, player, cleaned)
	if not ok or type(result) ~= "string" or string.find(result, "#", 1, true) then
		return nil
	end
	return titleCase(result)
end

-- (v0.18) an Office's name or motto: letters, digits, spaces and a little punctuation, then
-- Roblox's filter. Anything it hashes out isn't used.
local function filterOfficeText(player: Player, raw: any, maxLen: number): string?
	if type(raw) ~= "string" then
		return nil
	end
	local cleaned = string.gsub(raw, "[^%w%-'&%.,!%? ]", "")
	cleaned = string.gsub(cleaned, "%s+", " ")
	cleaned = string.gsub(cleaned, "^%s+", "")
	cleaned = string.gsub(cleaned, "%s+$", "")
	cleaned = string.sub(cleaned, 1, maxLen)
	if #cleaned < 2 then
		return nil
	end
	local ok, result = pcall(throughFilter, player, cleaned)
	if not ok or type(result) ~= "string" or string.find(result, "#", 1, true) then
		return nil
	end
	return result
end

function Server.start()
	if started then
		return
	end
	started = true

	local Shared = (_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim"))
	local Pause = require(Shared:WaitForChild("Pause")) -- (the start in bites: Roblox kills ten seconds in one go)
	Pause.start()
	local Engine = require(Shared:WaitForChild("Engine"))
	Pause.give()
	local Content = require(Shared:WaitForChild("Pack"))
	Leaderboards.setCurrency(Content.meta.currency)
	local Config = require(Shared:WaitForChild("Config"))

	-- Validate the content pack so authoring mistakes show up in Output right away.
	Pause.give()
	local issues = Engine.Validate.run(Content)
	Pause.give()
	for _, e in issues.errors do
		warn("[LifeSim] content error: " .. e)
	end
	if Config.verboseValidation then
		for _, w in issues.warnings do
			warn("[LifeSim] content warning: " .. w)
		end
	end
	print(string.format("[LifeSim] %s loaded: %d events, %d errors, %d warnings", Content.meta.title, #Content.events, #issues.errors, #issues.warnings))

	local sim = Engine.new(Content)
	Pause.give()
	sim.playStrict = true -- (Engine/Scenes: a card that's played is played, step by step)
	local Avatar = Engine.Avatar

	-- the stories this player has lived: every storyline, named only once it's been lived
	local function storiesView(data)
		local list, lived = {}, 0
		for _, sl in Content.storylines or {} do
			local rec = data.stories and data.stories[sl.id]
			if rec then
				lived += 1
				local endings = {}
				for ending in rec.endings or {} do
					table.insert(endings, ending)
				end
				table.sort(endings)
				table.insert(list, { id = sl.id, name = sl.name, tone = sl.tone, lives = rec.lives or 1, endings = endings })
			end
		end
		return { total = #(Content.storylines or {}), lived = lived, list = list }
	end

	local function originInfo(data)
		local list = {}
		for _, o in Content.origins do
			table.insert(list, {
				id = o.id,
				name = o.name,
				desc = o.desc,
				side = if o.side then (Content.sides[o.side] or {}).short else nil,
				cost = o.glowCost or 0,
				unlocked = (o.glowCost or 0) <= 0 or data.unlocked[o.id] == true,
			})
		end
		return list
	end

	-- Static info the UI needs (names, colors, labels). Sent once on hello.
	local info = {
		meta = Content.meta,
		stats = { order = Content.stats.order, defs = {}, sanity = Content.stats.sanity, vital = Content.stats.vital or "fortitude", roles = Content.stats.roles or {}, word = Content.stats.word or "virtue" },
		city = sim:cityInfo(),
		categories = Content.activityCategories,
		approaches = {},
		-- (a game with no Sanity meter: nothing on screen should show one)
		noSanity = Content.noSanity == true or nil,
		-- (a game whose places are built from parts, never drawn as flat pictures)
		noFlatArt = Content.noFlatArt == true or nil,
		-- (a game's own scene kit: its card banners and fight cutscenes, client/UI/Stage.useKit)
		sceneKit = if type(Content.sceneKit) == "string" then Content.sceneKit else nil,
		-- (fights in plain numbers, no coins: Engine/Battle's raid mode)
		plainFights = (Content.raid ~= nil and Content.raid.auto == true) or nil,
	}
	for _, id in (Content.approaches and Content.approaches.order) or {} do
		info.approaches[id] = Content.approaches[id].name
	end
	-- (a pack's own words for the kit's, in what the server says: BitLeveling's crew is a team
	-- with a leader, its expeditions raids. Engine/Sim:say, pack.kitWords)
	local function say(text: any): any
		return sim:say(text)
	end
	-- the difficulties a life can be started on (the start screen)
	if Content.difficulties then
		info.difficulties = { default = Content.difficulties.default, list = {} }
		for _, id in Content.difficulties.order do
			local d = Content.difficulties[id]
			table.insert(info.difficulties.list, { id = id, name = d.name, desc = d.desc, color = d.color })
		end
	end
	info.socialPerYear = Content.meta.socialPerYear
	-- what the client needs to draw avatars: the cosmetics catalog and the looks
	-- of gear, conditions and forms (not the whole content pack)
	info.avatar = { cosmetics = Content.cosmetics, gear = {}, conditions = {}, forms = {} }
	for id, g in Content.gear or {} do
		if type(g) == "table" and g.look then
			info.avatar.gear[id] = { look = g.look, slot = g.slot }
		end
	end
	for id, c in Content.conditions or {} do
		if c.look then
			info.avatar.conditions[id] = { look = c.look }
		end
	end
	for id, f in Content.forms or {} do
		if f.look then
			info.avatar.forms[id] = { look = f.look }
		end
	end
	for _, key in Content.stats.order do
		local s = Content.stats[key]
		info.stats.defs[key] = { name = s.name, short = s.short, color = s.color, desc = s.desc }
	end
	-- (v0.13) the names of the Workshop lines sold as sets
	info.gearSets = {}
	-- (v0.20) the gear slots this pack carries (BitLeveling: weapon, armor, charm)
	info.gearSlots = Content.gear and Content.gear.slots
	-- (builds) the slots for what's worn (Hunter/Wearables): the gear page draws them apart
	info.wearSlots = Content.wearables and Content.wearables.Wearables.slotIds() or nil
	for id, s in (Content.gear and Content.gear.sets) or {} do
		info.gearSets[id] = s.name
	end
	-- the build screen: pickable traits, fighting styles, bonus stat points
	info.traitPicks = Content.traitPicks or 2
	-- eras of birth the player can pick in the creator
	info.eras = {}
	for _, e in (Content.calendar and Content.calendar.eras) or {} do
		table.insert(info.eras, { id = e.id, name = e.name, desc = e.desc, years = e.years, default = e.default == true, has = e.has, opening = e.opening, year = e.year })
	end
	-- (with calendar.rollEra, picking no age lets the City decide)
	info.rollEra = Content.calendar ~= nil and Content.calendar.rollEra == true
	-- sins are dealt at birth, not picked; weapons are found in play, not in the creator
	info.affinityPick = not Content.affinityRoll
	info.schools = Content.schools ~= nil
	info.creatorWeapons = Content.schools == nil
	info.traits = {}
	for _, id in (Content.traits and Content.traits.order) or {} do
		local t = Content.traits[id]
		table.insert(info.traits, { id = id, name = t.name, desc = t.desc, pick = t.pick == true, rarity = t.rarity, category = t.category, talent = t.talent, style = t.style })
	end
	info.styles = {}
	for _, id in (Content.styles and Content.styles.order) or {} do
		local st = Content.styles[id]
		table.insert(info.styles, { id = id, name = st.name, desc = st.desc, color = st.color, status = st.status or id })
	end
	info.statuses = Content.statuses
	info.build = Content.build
	info.buildPresets = Content.buildPresets
	info.modernCreator = Content.modernCreator == true -- (blueprint) Base packs: the one-screen creator
	info.maxMastery = Content.maxMastery or 5
	info.quickChecks = Content.quickChecks == true
	-- v0.8: rolled births (no origin, District or build picks), Cantos, Intervallos, approaches
	info.creatorPicks = Content.creatorPicks ~= false
	info.chapterWord = Content.chapterWord
	info.interludeWord = Content.interludeWord
	info.cantos = Content.chapters
	info.intervallos = Content.intervallos
	info.approachDefs = Content.approaches -- (info.approaches stays id -> name, which the fight screen reads)
	info.fanWork = Content.fanWork == true
	info.intro = Content.intro
	-- (blueprint) the game's look (Base.build: spec.theme, spec.places, spec.vfx, spec.backdrop)
	info.theme = Content.theme
	-- (a scene's parts mix a list with named fields: packed to cross the remote whole, Wire.luau)
	-- (BitLeveling) how many halls a walked Gate has by rank, so a raid card counts its rooms
	pcall(function()
		local hl = script:FindFirstChild("HunterLive")
		local db = hl and hl:FindFirstChild("DungeonBuilder")
		if db then
			info.walkedHalls = (require(db :: ModuleScript) :: any).HALLS
		end
	end)
	local wire = Shared:FindFirstChild("Wire")
	info.places = if wire then require(wire :: ModuleScript).pack(Content.places) else Content.places
	info.vfx = Content.vfx
	info.backdrop = Content.backdrop
	info.tutorial = Content.tutorial
	-- the lore panel: titles and categories (the text comes once an entry is found)
	if Content.codex then
		info.codex = { categories = Content.codex.categories, entries = {} }
		for _, e in Content.codex.entries do
			table.insert(info.codex.entries, { id = e.id, category = e.category, title = e.title, secret = e.secret == true })
		end
	end

	-- (what players can reach: server/ServerKeep keeps the rest of Shared to the server)
	local public = ReplicatedStorage:WaitForChild("LifeSim")
	local remotes = public:FindFirstChild("Remotes")
	if not remotes then
		remotes = Instance.new("Folder")
		remotes.Name = "Remotes"
		remotes.Parent = public
	end
	local request = Instance.new("RemoteFunction")
	request.Name = "Request"
	request.Parent = remotes
	local push = Instance.new("RemoteEvent")
	push.Name = "Push"
	push.Parent = remotes

	local store = ProfileStore.New(Config.dataStoreName, TEMPLATE)
	-- (in Studio a place saves only when it is published and lets Studio at its DataStores: with either missing
	-- everything plays and nothing is kept, and only the Output said so. Why, or nil; client/UI/SaveNotice)
	local function notSaved(): string?
		local state = ProfileStore.DataStoreState
		if state == "NoInternet" then
			return "internet"
		elseif state == "NoAccess" then
			return if (tonumber(game.GameId) or 0) == 0 then "publish" else "switch"
		end
		return nil
	end
	local sessions: { [Player]: any } = {}
	-- players on their way to another server (server/FriendServers): their save is let go here,
	-- so nothing is read or written for them until they're gone, or back: { session, open }
	local moving: { [Player]: any } = {}
	local invites: { [number]: { [number]: number } } = {} -- [toUserId][fromUserId] = os.clock()

	-- (v0.15) the stories everyone on this server is living right now: a new life (or a second
	-- story) rolls one of these far less, so two players don't get the same story
	sim.storiesInPlayFn = function()
		local set = {}
		for _, s in sessions do
			local l = s.profile and s.profile.Data and s.profile.Data.life
			if l and l.alive and type(l.story) == "string" then
				set[l.story] = true
			end
		end
		return set
	end

	local function sessionOf(userId: number)
		local p = Players:GetPlayerByUserId(userId)
		if p then
			return sessions[p], p
		end
		return nil, nil
	end

	local function metaView(data)
		local records = {}
		for _, r in Content.records or {} do
			table.insert(records, { id = r.id, name = r.name, desc = r.desc, unlocked = data.records[r.id] ~= nil })
		end
		return {
			glow = data.glow,
			livesPlayed = data.livesPlayed,
			bestAge = data.bestAge,
			-- (v0.13) every feat this player has ever earned, in any life
			featsEver = data.featsEver,
			lanterns = data.lanterns,
			origins = originInfo(data),
			records = records,
			cosmetics = data.cosmetics,
			lastLook = data.lastLook,
			difficulty = data.difficulty,
			owned = data.owned,
			settings = data.settings,
			bests = data.bests,
			daily = data.daily,
			codex = data.codex or {},
			surname = data.surname,
			rolls = data.rolls or 0,
			premiumRolls = data.premiumRolls or 0,
			perks = data.perks or {},
			pendingBoosts = #(data.pendingBoosts or {}),
			flags = data.flags or {},
			dailyEventDay = data.dailyEventDay or 0,
			lunacy = data.lunacy or 0,
			stories = storiesView(data),
			modes = Progress.modesUnlocked(data),
			talentFree = if Progress.enabled() then Progress.freeLeft(data) else 0,
			otherLives = (function()
				-- (the lives that wait in their own places: MY LIVES on the title)
				local n = 0
				for _, l in data.characterSlots or {} do
					if type(l) == "table" and l.alive then
						n += 1
					end
				end
				return n
			end)(),
		}
	end

	local function canUseCosmetic(data)
		return function(category, option)
			return Avatar.usable(category, option, data.cosmetics, data.records)
		end
	end

	local function lanternFor(data, lifeId)
		for _, l in data.lanterns do
			if l.id == lifeId then
				return l
			end
		end
		return nil
	end

	-- ── linked friends ──────────────────────────────────────────────────────

	-- Refreshes the linked-friend relations in this player's life from the
	-- friends' current lives (name, age, online, rough play).
	local function syncLinks(session)
		local data = session.profile.Data
		local life = data.life
		if not life or not life.alive then
			return
		end
		local myRough = data.settings and data.settings.rough == true
		local linkedIds = {}
		for key, link in data.links do
			local userId = tonumber(key)
			if userId then
				linkedIds[userId] = true
				local other = sessionOf(userId)
				local otherLife = other and other.profile.Data.life
				if other and otherLife and otherLife.alive then
					local theirRough = other.profile.Data.settings and other.profile.Data.settings.rough == true
					sim:linkFriend(life, {
						userId = userId,
						first = otherLife.first,
						last = otherLife.last,
						age = otherLife.age,
						online = true,
						rough = myRough and theirRough,
						player = link.name,
						appearance = sim:appearance(otherLife),
						sheet = sim:friendSheet(otherLife),
					})
				else
					for _, rel in life.relations do
						if rel.userId == userId then
							rel.online = false
						end
					end
				end
			end
		end
		for _, rel in life.relations do
			if rel.userId and not linkedIds[rel.userId] then
				sim:unlinkFriend(life, rel.userId)
			end
		end
	end

	local function pushTo(player: Player?, payload)
		if player and player.Parent == Players then
			push:FireClient(player, payload)
		end
	end

	local recordDeath -- forward declaration

	-- Delivers effects that one player's event sent to a linked friend.
	local function deliver(fromPlayer: Player, outbox)
		for _, msg in outbox do
			local target, targetPlayer = sessionOf(msg.userId)
			local targetLife = target and target.profile.Data.life
			local linked = target and target.profile.Data.links[tostring(fromPlayer.UserId)] ~= nil
			if target and targetLife and targetLife.alive and linked then
				syncLinks(target)
				local report = sim:applyLinked(targetLife, msg.result, msg.from, { userId = fromPlayer.UserId, title = msg.title, choice = msg.choice })
				local payload = {
					life = sim:view(targetLife),
					entries = report.entries,
					toast = if msg.title then msg.from .. ": " .. msg.title else "Something from " .. msg.from .. " came your way.",
				}
				if not targetLife.alive then
					recordDeath(target, targetLife)
					payload.lantern = lanternFor(target.profile.Data, targetLife.id)
					payload.meta = metaView(target.profile.Data)
				end
				pushTo(targetPlayer, payload)
			end
		end
	end

	-- Tells linked friends (who are online) that this player's character died.
	local function notifyDeath(session, player: Player, life)
		for key in session.profile.Data.links do
			local userId = tonumber(key)
			local other, otherPlayer = nil, nil
			if userId then
				other, otherPlayer = sessionOf(userId)
			end
			local otherLife = other and other.profile.Data.life
			if other and otherLife and otherLife.alive then
				local extra = {}
				for _, rel in otherLife.relations do
					if rel.userId == player.UserId and rel.alive then
						sim:relationDied(otherLife, rel, extra, "Your linked friend " .. life.first .. " " .. life.last .. " " .. sim:endingPhrase(life) .. ", at " .. life.age .. ".")
						rel.fate = (sim:endingOf(life) or {}).short
					end
				end
				local report = sim.newReport()
				for _, e in extra do
					sim:push(otherLife, report, e)
				end
				pushTo(otherPlayer, { life = sim:view(otherLife), entries = report.entries })
			end
		end
	end

	-- Tells online linked friends what just happened in this player's life (news
	-- lines go into their log) and refreshes how this character looks to them.
	local function shareWithFriends(player: Player, session, news)
		local data = session.profile.Data
		local life = data.life
		if not life then
			return
		end
		for key in data.links do
			local userId = tonumber(key)
			local other, otherPlayer = nil, nil
			if userId then
				other, otherPlayer = sessionOf(userId)
			end
			local otherLife = other and other.profile.Data.life
			if other and otherLife and otherLife.alive and other.profile.Data.links[tostring(player.UserId)] then
				syncLinks(other)
				local report = sim.newReport()
				for _, line in news or {} do
					sim:push(otherLife, report, { kind = "friend", name = life.first .. " " .. life.last, userId = player.UserId, text = line })
				end
				pushTo(otherPlayer, { life = sim:view(otherLife), entries = report.entries })
			end
		end
	end

	function recordDeath(session, life)
		local data = session.profile.Data
		if lanternFor(data, life.id) then
			return
		end
		-- the story this life lived, and how it ended (the player's collection)
		if life.story then
			data.stories = data.stories or {}
			local rec = data.stories[life.story] or { lives = 0, endings = {} }
			rec.lives = (rec.lives or 0) + 1
			if life.storyEnding then
				rec.endings = rec.endings or {}
				rec.endings[life.storyEnding] = true
			end
			data.stories[life.story] = rec
		end
		local lantern = sim:lantern(life)
		-- records earned for the first time pay out 1 Glow each
		local fresh = {}
		for _, id in sim:checkRecords(life) do
			if not data.records[id] then
				data.records[id] = os.time()
				data.glow = (data.glow or 0) + 1
				for _, r in Content.records do
					if r.id == id then
						table.insert(fresh, r.name)
					end
				end
			end
		end
		if #fresh > 0 then
			lantern.records = fresh
		end
		-- (BitLeveling) the fates this player has found: a new one pays 1 Glow
		if life.fate then
			data.fates = data.fates or {}
			if data.fates[life.fate] == nil then
				lantern.newFate = true
				data.glow = (data.glow or 0) + 1
			end
			data.fates[life.fate] = (data.fates[life.fate] or 0) + 1
			-- (pack.story) the other endings this life had earned are found too (no Glow for those)
			if Content.story and Content.story.alsoEarned then
				local ok, also = pcall(Content.story.alsoEarned, sim, life)
				for _, fid in (if ok and type(also) == "table" then also else {}) do
					data.fates[fid] = (data.fates[fid] or 0) + 1
				end
			end
			if Config.chatNews ~= false and (lantern.fateRarity or 0) >= 4 then
				City.news(string.format("%s %s's life ended as %s.", life.first, life.last, lantern.title or life.fate), "good", not life.tested)
			end
		end
		lantern.lunacy = Progress.onLifeEnd(data, #fresh)
		-- (BitLeveling) the Hunter's Journey: renown, heirlooms, perks, the collection book (Legacy.luau)
		lantern.legacy = if Content.legacy then Content.legacy.onLifeEnd(sim, life, data) else nil
		-- (BitLeveling) what this life met goes into the player's record, so the next ones meet new things
		if Content.variety then
			Content.variety.onLifeEnd(sim, life, data)
		end
		table.insert(data.lanterns, 1, lantern)
		-- every finished life earns a surname roll
		data.rolls = (data.rolls or 0) + 1
		if Config.chatNews ~= false and life.age >= 95 then
			City.news(string.format("%s %s %s at %d. %s", life.first, life.last, sim:endingPhrase(life), life.age, lantern.title or (if Content.hunterWorld then "A long life, well lived." else "A long life in the City.")), "good", not life.tested)
		end
		while #data.lanterns > (Config.maxLanterns or 60) do
			local removed = false
			for i = #data.lanterns, 1, -1 do
				if data.lanterns[i].released then
					table.remove(data.lanterns, i)
					removed = true
					break
				end
			end
			if not removed then
				table.remove(data.lanterns)
			end
		end
		data.bestAge = math.max(data.bestAge or 0, life.age)
		-- the rankings: only personal bests are sent
		local player = session.player
		if player then
			data.bests = data.bests or {}
			local bests = data.bests
			local recordCount = 0
			for _ in data.records do
				recordCount += 1
			end
			local card = {
				name = player.DisplayName,
				life = lantern.name,
				title = lantern.title,
				detail = string.format("%d years  ·  %s", lantern.age, lantern.zone),
				patron = data.owned ~= nil and (data.owned.pass_patron == true or data.owned.pack_gilded == true),
			}
			local function submit(board: string, key: string, value: number)
				-- (a life the mod menu changed counts on no board)
				if value > (bests[key] or -1) and not life.tested then
					bests[key] = value
					Leaderboards.submit(board, player.UserId, value, card)
				end
			end
			submit("best", "score", lantern.score or 0)
			local week = Leaderboards.weekNumber()
			if bests.week ~= week then
				bests.week = week
				bests.weekScore = -1
			end
			submit("week", "weekScore", lantern.score or 0)
			submit("oldest", "age", lantern.age or 0)
			submit("richest", "money", lantern.peakMoney or 0)
			submit("lines", "generation", lantern.generation or 1)
			submit("records", "records", recordCount)
			if (lantern.fixerGrade or 0) > 0 then
				submit("fixers", "fixer", lantern.fixerGrade * 1000 + math.min(lantern.fightsWon or 0, 999))
			end
			if (lantern.fightsWon or 0) > 0 then
				submit("fights", "fights", lantern.fightsWon)
			end
			lantern.personalBest = bests.score == lantern.score
			local ok, board = pcall(Leaderboards.view, "best", player.UserId)
			if ok and board then
				local rank = 1
				for _, e in board.entries do
					if e.value > (lantern.score or 0) then
						rank += 1
					end
				end
				lantern.rank = if rank <= 50 then rank else nil
			end
		end
		session.profile:Save()
		if session.player then
			notifyDeath(session, session.player, life)
		end
	end

	local function friendsView(session, player: Player)
		local data = session.profile.Data
		local links = {}
		for key, link in data.links do
			local userId = tonumber(key)
			if userId then
				local other = sessionOf(userId)
				local otherLife = other and other.profile.Data.life
				local character = nil
				if otherLife then
					character = {
						first = otherLife.first,
						last = otherLife.last,
						age = otherLife.age,
						alive = otherLife.alive,
						zone = sim:zoneLabel(otherLife),
						appearance = sim:appearance(otherLife),
						career = if otherLife.career then sim:careerName(otherLife) else nil,
					}
				end
				table.insert(links, { userId = userId, name = link.name, online = other ~= nil, character = character })
			end
		end
		local others = {}
		for _, p in Players:GetPlayers() do
			if p ~= player and sessions[p] and not data.links[tostring(p.UserId)] then
				table.insert(others, { userId = p.UserId, name = p.DisplayName })
			end
		end
		local pending = {}
		for fromId, at in invites[player.UserId] or {} do
			local p = Players:GetPlayerByUserId(fromId)
			if p and os.clock() - at < INVITE_TTL then
				table.insert(pending, { userId = fromId, name = p.DisplayName })
			end
		end
		return { links = links, players = others, invites = pending, rough = data.settings.rough == true, max = MAX_LINKS }
	end

	-- ── responses ───────────────────────────────────────────────────────────

	-- A short title for chat tags: the rank you hold in this life ("Grade 7 Fixer"), or what
	-- you've become. It's made from game data, never from anything a player typed.
	local function chatTag(life): string?
		if not life or not life.alive then
			return nil
		end
		if life.form and life.form ~= "human" and Content.forms and Content.forms[life.form] then
			return Content.forms[life.form].name
		end
		local c = life.career and Content.careers[life.career.id]
		if c and c.ranks then
			return c.ranks[life.career.rank] or c.name
		end
		if life.age < 18 then
			return if life.age < 13 then "Kid" else "Teen"
		end
		return nil
	end
	local function setChatTag(player: Player?, life, data)
		if player then
			local tag = chatTag(life)
			if tag and data and data.perks and data.perks.vip then
				tag = "★ " .. tag
			end
			if player:GetAttribute("LifeSimTag") ~= tag then
				player:SetAttribute("LifeSimTag", tag)
			end
		end
	end

	-- (fn(session, res) on every life response: server/HunterLive adds what the life unlocked)
	local responseHooks: { (any, any) -> () } = {}
	local function lifeResponse(session, report)
		local data = session.profile.Data
		local life = data.life
		pcall(setChatTag, session.player, life, data)
		local res = {
			ok = true,
			life = if life then sim:view(life) else nil,
			entries = if report then report.entries else nil,
			clash = if report then report.clash else nil,
			codexNew = if report then report.codexNew else nil,
		}
		if res.life and life and life.flags then
            local f,ws=life.flags,life.ws or {}
            local title,why,nextStep
            if f.world_rewritten then
                title,why,nextStep="A world without Gates","You changed history. The monsters never came.","Live this life or restore the Gates in More."
            elseif ws.crown and not ws.crown.done then
                title,why,nextStep="The Old Crowns","An army is crossing the Gates. Your city's districts are under attack.","Answer the call. Your choices decide who gets through the shelter door."
            elseif ws.isle and not ws.isle.done then
                title,why,nextStep="Saltwind has gone quiet","The island has stopped answering. A swarm has cut off the escape boats.","Follow the rescue call. Listen for clues from the ferry."
            elseif life.age<12 then
                title,why,nextStep="Before Rank Day","Gates are doors to worlds full of monsters. Hunters enter them to protect people.","Age up to 12. Your choices shape the Hunter you become."
            elseif not f.licensed then
                title,why,nextStep="Your first license","You need a license to enter Gates.","Rank Day gives you a rank, and your license with it. If you left it there, press GET MY LICENSE."
            elseif ws.crown and ws.crown.done then
                title,why,nextStep="After the exchange","The Crowns have found another way into Seoul.","Take a public raid in More, or see the Ferry Harbor's board for the next island arc."
            elseif ws.isle and ws.isle.done then
                title,why,nextStep="The quiet after Saltwind","The rescue is over. The next threat will reach the mainland.","Upgrade equipment in the forge. Age up to continue."
            else
                title,why,nextStep="First patrol","Protect the city by clearing Gates before the monsters escape. Raid invites are optional.","Enter City and find a Gate. Age up to advance the story."
            end
            if f.invasion_won and f.ws_crown_end and not f.world_rewritten then
                title,why="The last district","You stopped the Borrowed Voice at the plaza. The shelter doors are open again."
            elseif f.ws_crown_end and not f.world_rewritten then
                why=if f.ws_crown_sealed then "You silenced the Borrowed Voice and warned your younger self." else "The exchange went dark. The city is rebuilding."
            elseif f.ws_isle_end and not f.world_rewritten and not ws.crown then
                why=if f.ws_isle_sealed then "The ferry made it home. Remember channel 30 when the phone rings." else "The pier was lost. Remember emergency channel 30."
            end
            if f.ws_isle_end and not f.world_rewritten and (not ws.crown or ws.crown.done) and not f[if f.ws_crown_end then "ws_last_message" else "ws_ferry_message"] then
                nextStep="Go to the Ferry Harbor (Taxi). Follow the lanterns to the radio and open Taxi → Story journal."
            end
            if f.ws_isle_end and not f.crossingMedal and not f.world_rewritten and (f.ws_last_message or (f.ws_ferry_message and not ws.crown)) then
                nextStep="Try Night Crossing at the Ferry Harbor. Play alone or bring up to five friends."
            end
            local rewards={}
            if f.ws_crown_end and f.invasion_won and not f.world_rewritten then
                if not f.channelChoice then
                    title,why,nextStep="One last call","The Borrowed Voice is gone. A familiar voice is still on channel 30.","Enter City → Defend City. Answer the call from your younger self."
                elseif f.channelChoice=="strike" then table.insert(rewards,"Crown breaker · +20% during siege charges")
                else table.insert(rewards,"Shelter crew · rescues repair 22 ward HP") end
            end
            if f.ws_crown_end and not f.invasion_won and not f.world_rewritten then nextStep="Enter City → Defend City. Save two districts with friends, then stop the Borrowed Voice in the plaza." end
            if f.invasion_won then table.insert(rewards,"Defender of Seoul") end
            if f.crossingMedal then table.insert(rewards,"Night Crossing medal") end
            if f.ws_compass then table.insert(rewards,"Compass · 6% shorter cooldowns") end
            if f.ws_jacket then table.insert(rewards,"Jacket · 6% less damage") end
            if f.ws_dial then table.insert(rewards,"Dial · 7% attack") end
            if f.ws_second then table.insert(rewards,"Second hand · +5% crit") end
            -- (one life, one story) the chapter this life is in heads the sheet; a big arc that's
            -- running right now, or a city left to defend, still says so itself (LifeStory.header)
            local spine=Content.lifeStory
            local arcNow=(ws.isle and not ws.isle.done) or (ws.crown and not ws.crown.done) or (f.ws_crown_end and not f.invasion_won)
            local head=if spine and not arcNow then spine.header(sim,life) else nil
            if head then title,why,nextStep=head[1],head[2],head[3] end
            res.life.chapter={title,why,nextStep}
            local pages={}
            local function page(heading,line)table.insert(pages,{heading,line}) end
            if spine then
                for _,p in spine.storyPages(life) do page(p[1],p[2]) end
            end
            if f.ot_open then
                local clue=if f.ot_t_locket then "A locket hummed three notes. Your baby monitor played a fourth."
                    elseif f.ot_t_letter then "Someone knew your birthday and mailed a letter from the coast without a stamp."
                    elseif f.ot_t_mark then "The mark on your hand used to fade whenever the nursery door closed."
                    elseif f.ot_t_compass then "Your compass always found the sea, even as a baby."
                    elseif f.ot_t_licence then "A bell is scratched into the license of someone your family lost." else nil
                if clue then page("The first clue",clue) end
            end
            if f.hc_by_the_book or f.hc_ujin_first or f.hc_noticed then page("The eighth voice","Seven rookies went to probation. A radio with no battery counted eight. It sounded just like you.") end
            if f.ws_fam_hunter_line then page("Family history","Someone in your family held a Hunter’s license in the first years of the Gates.") end
            if f.ws_isle_on or f.ws_isle_end then page("Saltwind",if f.ws_isle_sealed then "Min and the other children made it back. Their number, thirty, is how you recognize a real voice." elseif f.ws_isle_end then "You lost the pier. A voice on the emergency radio told you to remember channel 30." else "Min called from the school roof. Thirty children need a way off the island.") end
            if f.ws_crown_on or f.ws_crown_end then page("Three lost kingdoms",if f.ws_crown_end then "The Crowns heard their own people calling from Seoul. A fourth ruler copied those voices to lure their armies here." else "Crowns appeared over sea, mountain and forest. The voice on your phone knew when the harbor would go dark.") end
            if f.ws_crown_end then page("The old exchange",if f.ws_crown_sealed then "You sent a warning into your own past. Copies of the Borrowed Voice survived inside the bells." else "The district went dark. The fourth Crown still had a way into the city.") end
            if f.invasion_won then page("The plaza","The Borrowed Voice fell in Seoul."..(if f.channelSaved then " The shelters counted "..f.channelSaved.." people from your rescue teams." else "")) end
            if f.ws_rollcall then page("The roll call","You gave a thousand lost families one last minute together. The herald finally found the boy who owned the shoes.") end
            if f.ending1 then page("The last table",f.ending1) end
            if f.ending2 then page("Side B",f.ending2) end
            if f.licensed then page("After hours","City → Stories lets you run a noodle stall or play a street concert. No birthday needed.") end
            for i,name in {"The Last Train","Dead Air","The Badge Market","The Ninth Bell"} do
                if f["lineReport"..i] then page("Line Nine • "..name,f["lineReport"..i]) end
            end
            if f.lineNinePath then page("The missing tape",if f.lineNinePath=="hunter" then "Hunter HQ found a weak point. You deal 14% more damage to rogue leaders in Street War." else "The station crew showed you a shortcut. Your team fills Street War objectives 22% faster when you help.") end
            for _,note in (life.ws and life.ws.casePages) or {} do page(note[1],note[2]) end
            res.life.storyPages=pages
            if #rewards>0 then table.insert(res.life.chapter,"Story rewards  •  "..table.concat(rewards," / ")) end
        end
        if report and (report.codexNew or (report.rolls or 0) > 0) then
			res.meta = metaView(data)
		end
		if life and not life.alive then
			recordDeath(session, life)
			res.lantern = lanternFor(data, life.id)
			res.meta = metaView(data)
		end
		for _, fn in responseHooks do
			local ok, err = pcall(fn, session, res)
			if not ok then
				warn("[BitLeveling] a response hook failed: " .. tostring(err))
			end
		end
		return res
	end

	-- Runs one life action with linked friends kept fresh before and after.
	local liveS: any = nil -- (the shared table S, made further down)
	local function lifeAction(player, session, fn)
		local life = session.profile.Data.life
		if not life then
			return { ok = false, error = "Start a life first." }
		end
		syncLinks(session)
		local lookBefore = Avatar.signature(sim:appearance(life))
		local wasLicensed = life.flags.licensed
		-- (what this does to a Hunter's own blow and Health, in one line under it: a year, a training,
		-- a job, a thing put on. server/HunterLive/Power.hands)
		local PW = liveS and liveS.HunterLive and liveS.HunterLive.power
		local okHands, was = pcall(function()
			return PW and PW.hands(session)
		end)
        local report, err = fn(life)
		if not report then
			return { ok = false, error = err }
		end
		City.afterReport(player, session, report)
		-- (v0.13) feats are kept for the player, across lives (whatever path earned them)
		if life.feats then
			local data = session.profile.Data
			data.featsEver = data.featsEver or {}
			for id, age in life.feats do
				data.featsEver[id] = data.featsEver[id] or age
			end
		end
		local news = sim:takeNews(life)
		if not life.alive then
			news = {} -- a death is announced by notifyDeath
		end
		if not wasLicensed and life.flags.licensed and not (life.gear and life.gear.weapon) then
            local base="jr_licence_blade"
            for class,id in {mage="apprentice_wand",assassin="alley_twins",healer="field_lantern",ranger="hunting_bow",tanker="riot_shield"} do
                if life.flags["class_"..class] then base=id break end
            end
            if sim:giveGear(life,"w_"..base.."_1",report.entries) then life.flags.classKitIssued=true end
        end
		local did: string? = nil
		if okHands and was and life.alive and report.entries then
			local okLine, line = pcall(function()
				return PW.handsLine(was, PW.hands(session))
			end)
			if okLine and line then
				table.insert(report.entries, { kind = "log", age = life.age, text = "In your hands: " .. line .. ".", hands = true })
				did = line
			end
		end
        local res = lifeResponse(session, report)
		res.did = did -- (the Gear page says it where the thing was put on)
        if not wasLicensed and life.flags.licensed and res.life and res.life.hw then
            res.grade = res.life.hw.rank
            if res.grade == "S" then
                for _, other in Players:GetPlayers() do
                    pushTo(other,{toast = "HUNTER NEWS   /   @" .. player.Name .. " earned an S rank!"})
                end
            end
        end
        if report.outbox and #report.outbox > 0 then
			task.defer(deliver, player, report.outbox)
		end
		if #news > 0 or Avatar.signature(sim:appearance(life)) ~= lookBefore then
			task.defer(shareWithFriends, player, session, news)
		end
		return res
	end

	local handlers = {}

	-- once per calendar day (UTC): a login streak reward. A pack can say what every seventh day in a
	-- row gives (S.dailyPrize.give(session) -> { name, ... }, already given; server/HunterLive)
	local dailyPrize: { give: ((any) -> any)? } = {}
	local function dailyCheck(session)
		local data = session.profile.Data
		local today = math.floor(os.time() / 86400)
		data.daily = data.daily or { lastDay = 0, streak = 0 }
		if data.daily.lastDay == today then
			return nil
		end
		data.daily.streak = if data.daily.lastDay == today - 1 then data.daily.streak + 1 else 1
		data.daily.lastDay = today
		local day = (data.daily.streak - 1) % #DAILY_GLOW + 1
		local glow = DAILY_GLOW[day]
		data.glow = (data.glow or 0) + glow
		local unlocked, prize = nil, nil
		if dailyPrize.give then
			if day == #DAILY_GLOW then
				local ok, got = pcall(dailyPrize.give, session)
				prize = if ok then got else nil
				if not ok then
					warn("[LifeSim] the seventh day's prize failed: " .. tostring(got))
				end
			end
		elseif data.daily.streak >= 7 and not data.cosmetics["hairColor:lamplit"] then
			data.cosmetics["hairColor:lamplit"] = true
			unlocked = "Lamplit hair color"
		end
		-- a surname roll for showing up
		local dailyRolls = if data.perks and data.perks.vip then 2 else 1
		data.rolls = (data.rolls or 0) + dailyRolls
		local lunacy = Progress.dailyLunacy(data)
		return {
			streak = data.daily.streak, day = day, glow = glow, rewards = DAILY_GLOW, unlocked = unlocked, rolls = dailyRolls, lunacy = lunacy,
			prize = prize, prizeDay = if dailyPrize.give then #DAILY_GLOW else nil,
		}
	end

	-- what a pack adds to a life as it begins (server/HunterLive: the R6 look the player made),
	-- before the first answer goes back: fn(player, session, life, payload?)
	local lifeStartHooks: { (any, any, any, any) -> () } = {}
	local function lifeStarted(player: Player, session, life, payload)
		for _, fn in lifeStartHooks do
			local ok, err = pcall(fn, player, session, life, payload)
			if not ok then
				warn("[LifeSim] a life-start hook failed: " .. tostring(err))
			end
		end
	end
	-- (and as a player arrives, for a life begun before the pack added it)
	local helloHooks: { (any, any) -> () } = {}

	local function startHunterRecord(data)
        local legacy = data.hunterHonors or {}
        local titles = data.hlProg and data.hlProg.titles or {}
        for _,id in {"gate_50","wboss_10","wboss_top"} do
            if titles[id] then legacy[id] = true end
        end
        data.hunterHonors = legacy
        data.hlProg = {xp=0, titles=table.clone(legacy)}
        data.hlBounty = nil
    end

    local slotPassId=tonumber(game:GetService("ReplicatedStorage"):GetAttribute("ExtraSlotsPassId")) or 75089933405510
    -- (Roblox can take its time, or never answer: two seconds, then what was known last. The
    -- answer is kept when it comes, so SLOTS opens at once and nothing else is held up by it)
    local ownsSlots={}
    local function extraSlots(player)
        if slotPassId<=0 then return false end
        local id=player.UserId
        if ownsSlots[id]==true then return true end
        local done=false
        task.spawn(function()
            local service=game:GetService("MarketplaceService")
            local ok,owns=pcall(service.UserOwnsGamePassAsync,service,id,slotPassId)
            if ok then ownsSlots[id]=owns==true end
            done=true
        end)
        local by=os.clock()+2
        while not done and os.clock()<by do task.wait(.05) end
        return ownsSlots[id]==true
    end
    -- SEVERAL LIVES, a place each: data.life is the one being lived, the rest wait in characterSlots
    -- exactly as they were left. This puts it back in its own place and takes another's (or none) out
    local function switchSlot(data, target: number)
        local active = data.activeSlot or 1
        if target == active then return end
        local slots = data.characterSlots or {}
        slots[tostring(active)] = data.life
        data.hunterSlots = data.hunterSlots or {}
        data.hunterSlots[tostring(active)] = {prog=data.hlProg,bounty=data.hlBounty,bar=if type(data.hlBar)=="table" then table.clone(data.hlBar) else false}
        local record = data.hunterSlots[tostring(target)] or {}
        data.hunterSlots[tostring(target)] = nil
        data.hlProg, data.hlBounty = record.prog, record.bounty
        -- (the moves each of them put on their keys: one life's picks never replace another's. A
        -- place left before that was kept has no `bar`: it goes on with the one you have)
        if record.bar~=nil then data.hlBar=record.bar or nil elseif not slots[tostring(target)] then data.hlBar=nil end
        data.life = slots[tostring(target)]
        slots[tostring(target)] = nil
        data.characterSlots, data.activeSlot = slots, target
    end
    -- a place for one more: an empty one, else one whose life is over
    local function freeSlot(player, data): number?
        local slots, active = data.characterSlots or {}, data.activeSlot or 1
        local function look(from: number, to: number): number?
            local over = nil
            for i = from, to do
                local l = slots[tostring(i)]
                if i ~= active and not l then return i end
                if i ~= active and l and not l.alive then over = over or i end
            end
            return over
        end
        return look(1, 3) or (if extraSlots(player) then look(4, 6) else nil)
    end
    -- why a new life can't begin right now, in words (nil: it can). `who` is how the player is called
    local function noRoom(player, data): string?
        if not (Content.keepLives and data.life and data.life.alive) then return nil end
        if player.Character then return "Leave the city first." end
        if not freeSlot(player, data) then return "All your places hold a life. Clear one in MY LIVES first." end
        return nil
    end
    function handlers.characterSlots(player, session, payload)
        local needsPass=type(payload)~="table" or type(payload.slot)~="number" or payload.slot>3
        local limit=if needsPass and extraSlots(player) then 6 else 3
		local data = session.profile.Data
		local slots = data.characterSlots or {}
		local active = data.activeSlot or 1
		local target = type(payload) == "table" and payload.slot
		if target then
			if type(target)~="number" or target%1~=0 or target<1 or target>limit then return {ok=false,error="Invalid slot."} end
			local l = data.life
			-- (friends who only share a server are no reason to wait: server/FriendServers)
			local crew = Crews.crewOf(player.UserId)
			local inCrew = crew ~= nil and (crew.syncAge ~= false or crew.run ~= nil or crew.lobby ~= nil or crew.together ~= nil)
			-- (clearing a place nobody is living in is fine at any time: a friends' lobby may need one)
			if not payload.wipe and (player.Character or inCrew or (l and (l.battle or l.battleWith or l.duel or l.run))) then
				-- (which of them it is: the way out differs. A choice your life waits for is kept with
				-- it, as when you leave the game: every newborn has one, and it kept you in the slot)
				local why = if player.Character then "Leave the city first." elseif inCrew then "Leave your crew first." else "Finish what you're doing first."
				return {ok=false,error=why}
			end
			if payload.wipe then
                local id=tostring(target)
                local old=slots[id]
                if target==active or not old or payload.lifeId~=tostring(old.id) or payload.wipe~=string.format("%s %s  /  %d%s",old.first,old.last,old.age,if old.alive then "" else " (ended)") then
                    return {ok=false,error="That life changed. Open MY LIVES again."}
                end
                slots[id]=nil
                if data.hunterSlots then data.hunterSlots[id]=nil end
                return {ok=true}
            end
            switchSlot(data, target)
			return handlers.hello(player,session)
		end
		local rows,ids,lives = {},{},{}
        for i=1,math.max(active,limit) do
			local l = if i==active then data.life else slots[tostring(i)]
			if l then
				ids[tostring(i)]=tostring(l.id)
				-- (who they are, for MY LIVES)
				local okR, rank = pcall(Engine.HunterWorld.playerRank, sim, l)
				local okA, ap = pcall(sim.appearance, sim, l) -- (their face, for the title and MY LIVES)
				lives[tostring(i)] = {name=string.format("%s %s",l.first,l.last),age=l.age,alive=l.alive==true,ap=if okA and type(ap)=="table" then ap else nil,rank=if okR and type(rank)=="number" and rank>0 then Engine.HunterWorld.rankLetter(rank) else nil}
			end
            rows[i] = if l then string.format("%s %s  /  %d%s",l.first,l.last,l.age,if l.alive then "" else " (ended)") else "Empty"
		end
		return {ok=true,rows=rows,ids=ids,lives=lives,active=active,limit=limit,passId=slotPassId,free=not (data.life and data.life.alive) or freeSlot(player,data)~=nil}
	end

	-- (the app's first word when your save was fetched ahead of it: the opening is over)
	function handlers.openingDone(_player, _session)
		return { ok = true }
	end

	function handlers.hello(player, session)
		local data = session.profile.Data
		for _, fn in helloHooks do
			pcall(fn, player, session)
		end
		syncLinks(session)
		local res = lifeResponse(session, nil)
		res.info = info
		-- (kept for the whole visit: a slow line can ask twice, and the first answer may be the one that's lost)
		session.daily = dailyCheck(session) or session.daily
		res.daily = session.daily
		res.meta = metaView(data)
		res.log = if data.life then tail(data.life.log, LOG_TAIL) else {}
		res.world = WorldEvents.currentFor(data.life)
		res.crew = Crews.viewFor(player.UserId)
		res.chronicle = City.chronicleView()
		res.holds = City.holdsView()
		res.dailyEvent = City.dailyInfo()
		res.surnames = Surnames.state(data)
		res.isAdmin = Admin.isAdmin(player)
		res.notSaved = notSaved()
		res.talent = Progress.talentState(player, session)
		return res
	end

	-- Starts a new life for a player. `shared` (from a crew starting out together) fixes
	-- the district, the birth year and some flags so their lives begin side by side.
	local function startLife(player: Player, session, payload, shared)
		local data = session.profile.Data
		payload = if type(payload) == "table" then payload else {}
		-- (a pack with countries: the creator's WHERE step picks the birthplace, and its FAMILY
		-- and TALENT spins must both be done before the birth; the creator says so with `spins`)
		local picked = if Content.countries and not shared and type(payload.district) == "string" and Content.districts[payload.district] then payload.district else nil
		if payload.spins == true and not shared then
			local d = picked and Content.districts[picked]
			if not d then
				return { ok = false, error = "Pick where you're born first." }
			end
			if not Surnames.spunFor(data, d.country) then
				return { ok = false, error = "Spin your family name first.", need = "family" }
			end
			if Progress.enabled() and data.talentSpun ~= true then
				return { ok = false, error = "Spin your talent first.", need = "talent" }
			end
		end
		local current = data.life
		if current and current.alive then
			if payload.confirm ~= true then
				return { ok = false, error = "Your current life isn't over." }
			end
			-- (a new life never ends the one you have: that one waits in its own place, MY LIVES. Only
			-- when every place holds somebody living is there nowhere to put it, and then you're told)
			if Content.keepLives then
				local why = noRoom(player, data)
				if why then
					return { ok = false, error = why, need = "slot" }
				end
				switchSlot(data, freeSlot(player, data) :: number)
			else
				sim:kill(current, nil, (Content.deathCauses and Content.deathCauses.walkedAway) or "Walked away from this life", true)
				recordDeath(session, current)
			end
		end
		-- what the last life met goes on the list of things the next lives see far less of, so
		-- no two lives in a row read alike
		if current and type(current.history) == "table" then
			data.recentEvents = data.recentEvents or {}
			local have = {}
			for _, id in data.recentEvents do
				have[id] = true
			end
			for id in current.history do
				if not have[id] then
					table.insert(data.recentEvents, id)
				end
			end
			while #data.recentEvents > 450 do
				table.remove(data.recentEvents, 1)
			end
		end
		-- the difficulty: picked on the start screen, remembered for next time
		local difficulty = if type(payload.difficulty) == "string" and Content.difficulties and type(Content.difficulties[payload.difficulty]) == "table" then payload.difficulty else nil
		if difficulty then
			data.difficulty = difficulty
		end
		-- v0.8 (packs with creatorPicks = false): you don't pick your family, District or side.
		-- They're rolled at birth from the families you've unlocked (Light adds rarer ones).
		local rolled = Content.creatorPicks == false
		local originId = if type(payload.origin) == "string" and not rolled then payload.origin else nil
		local origin = nil
		for _, o in Content.origins do
			if o.id == originId then
				origin = o
			end
		end
		origin = origin or Content.origins[1]
		if (origin.glowCost or 0) > 0 and not data.unlocked[origin.id] then
			return { ok = false, error = "That origin is still locked." }
		end
		local allowedOrigins = nil
		if rolled then
			allowedOrigins = {}
			for _, o in Content.origins do
				if (o.glowCost or 0) <= 0 or data.unlocked[o.id] then
					table.insert(allowedOrigins, o.id)
				end
			end
		end
		local first = filterName(player, payload.first)
		local district = if shared and shared.district then shared.district elseif picked then picked elseif not rolled and type(payload.district) == "string" and Content.districts[payload.district] then payload.district else nil
		-- the look is checked against what this player has unlocked
		local look = if type(payload.look) == "table" then Avatar.sanitize(Content, payload.look, canUseCosmetic(data)) else nil
		-- no weapon at the start in a pack where weapons are found, bought or issued in a life
		-- (whatever the client sent)
		if look and Content.schools ~= nil then
			look.weapon = Avatar.defaultLook(Content).weapon
		end
		-- the build (traits, style, stat points): the engine enforces the limits
		local traits = {}
		if type(payload.traits) == "table" and not rolled then
			for i, t in payload.traits do
				if type(t) == "string" and i <= 6 then
					table.insert(traits, t)
				end
			end
		end
		local alloc = nil
		if type(payload.alloc) == "table" and not rolled then
			alloc = {}
			for _, key in Content.stats.order do
				alloc[key] = tonumber(payload.alloc[key]) or 0
			end
		end
		-- the game mode (pack.modes): a crew start uses the captain's
		local modeId = nil
		local wantMode = if shared then shared.mode else payload.mode
		if type(wantMode) == "string" and wantMode ~= "" then
			local mode = Progress.modeDef(wantMode)
			if not mode then
				return { ok = false, error = "No such game mode." }
			end
			if not Progress.modeUnlocked(data, mode) then
				return { ok = false, error = mode.name .. " is still locked. " .. (mode.unlockText or "") }
			end
			modeId = mode.id
		end
		-- (BitLeveling) a house of renown may choose where its next life is born (Legacy.luau);
		-- a birthplace picked in the creator wins over it
		district = if Content.legacy and not shared and not picked then Content.legacy.birthplace(data, district, Content.districts) else district
		local seed = (os.time() * 7919 + player.UserId * 104729 + math.random(1, 1000000)) % 2147483646 + 1
		local lifeOpts = {
			seed = seed,
			originId = origin.id,
			rollOrigin = rolled,
			allowedOrigins = allowedOrigins,
			first = first,
			district = district,
			side = shared and shared.side,
			look = look,
			traits = traits,
			style = if type(payload.style) == "string" and not rolled then payload.style else nil,
			alloc = alloc,
			-- (a lobby's host picks the age for everyone)
			birthEra = if shared and type(shared.era) == "string" then shared.era elseif type(payload.era) == "string" then payload.era else nil,
			extraTraitPicks = if data.perks and data.perks.extraTrait then 1 else 0,
			extraPoints = if data.perks and data.perks.bonusPoints then 4 else 0,
			year = shared and shared.year,
			flags = shared and shared.flags,
			dailyDay = data.dailyEventDay,
			mode = modeId,
			affinities = if Content.affinityRoll then nil else Progress.affinitiesFor(data),
			talent = Progress.takeTalent(data),
			avoidStories = data.recentStories,
			stale = data.recentEvents,
			difficulty = (shared and shared.difficulty) or difficulty or data.difficulty,
		}
		-- (BitLeveling) a life of its own: its era and Gate Year, and what this player met lately (Variety.luau)
		if Content.variety then
			Content.variety.lifeOpts(data, lifeOpts)
		end
		-- the family name: a pack with countries spins it from the birth country's names, so the
		-- birthplace is settled first (rolled here when nothing chose one)
		if Content.countries then
			if not (lifeOpts.district and Content.districts[lifeOpts.district]) then
				local total = 0
				for _, id in Content.districts.order do
					total += Content.districts[id].birthWeight or 1
				end
				local r = math.random() * total
				for _, id in Content.districts.order do
					r -= Content.districts[id].birthWeight or 1
					if r <= 0 then
						lifeOpts.district = id
						break
					end
				end
				lifeOpts.district = lifeOpts.district or Content.districts.order[1]
			end
			lifeOpts.last, lifeOpts.bonusTraits = Surnames.forBirth(data, Content.districts[lifeOpts.district].country)
		else
			lifeOpts.last, lifeOpts.bonusTraits = Surnames.forLife(data)
		end
		local life, report = sim:newLife(lifeOpts)
		-- (BitLeveling) the class picked in the creator, by name: Rank Day gives this one (HunterWorld.pickedClass)
		if Content.hunterWorld then
			life.chosenClass = if type(payload.hunterClass) == "string" then payload.hunterClass else nil
			life.chosenClass = Engine.HunterWorld.pickedClass(sim, life)
			life.affinities = if life.chosenClass then { life.chosenClass } else {}
		end
        if payload.raidPath=="Vanguard" or payload.raidPath=="Scout" or payload.raidPath=="Arcanist" then
            life.flags.raidPath=payload.raidPath
        end
startHunterRecord(data)
        data.life = life
		-- (the reveal knows the place was chosen in the creator, not rolled)
		if picked and life.district == picked then
			life.bornPicked = true
		end
		-- (BitLeveling) what the house hands down: perks, an heirloom (Legacy.luau)
		if Content.legacy then
			Content.legacy.onLifeStart(sim, life, data, report)
		end
		lifeStarted(player, session, life, payload)
		-- the sins this life was dealt lean the family's next talent the same way
		if Content.affinityRoll and life.affinities then
			data.affinities = table.clone(life.affinities)
		end
		-- remember the last few stories so the next birth rolls something else
		if life.story then
			data.recentStories = data.recentStories or {}
			table.insert(data.recentStories, life.story)
			while #data.recentStories > 6 do
				table.remove(data.recentStories, 1)
			end
		end
		if Store.applyPending then
			Store.applyPending(data, report)
		end
		data.lastLook = table.clone(life.look)
		if Content.childhood and (data.livesPlayed or 0) > 0 then
			Content.childhood.again(life) -- (they've lived before: what is walked may be read instead)
		end
		data.livesPlayed = (data.livesPlayed or 0) + 1
		syncLinks(session)
		sim:takeNews(life)
		task.defer(shareWithFriends, player, session, { player.DisplayName .. " started a new life as " .. life.first .. " " .. life.last .. ", in " .. sim:zoneLabel(life) .. "." })
		local res = lifeResponse(session, report)
		res.log = tail(life.log, LOG_TAIL)
		res.meta = metaView(data)
		res.talent = Progress.talentState(player, session)
		-- (the birth used this creator's spins up: the next creator starts with none)
		res.surnames = Surnames.state(data)
		return res
	end

	function handlers.newLife(player, session, payload)
		return startLife(player, session, payload, nil)
	end

	-- lore: the text of every entry this player has found
	function handlers.codex(_player, session)
		local found = session.profile.Data.codex or {}
		local entries = {}
		for _, e in (Content.codex and Content.codex.entries) or {} do
			if found[e.id] then
				entries[e.id] = { title = e.title, text = e.text, category = e.category, secret = e.secret == true }
			end
		end
		return { ok = true, entries = entries }
	end

	-- one-time flags the client keeps on the account (seen the intro, done the tutorial)
	local FLAG_KEYS = { seenIntro = true, tutorialDone = true, skyHintDone = true, stringsKnown = true,
		-- (client/UI/FirstTips: one line the first time, once per account)
		tipYear = true, tipLicence = true, tipCity = true, tipGate = true, tipFight = true, tipLevel = true, tipForge = true, tipCrown = true, tipTrial = true }
	function handlers.setFlag(_player, session, payload)
		if type(payload) ~= "table" or not FLAG_KEYS[payload.key] then
			return { ok = false, error = "Bad request." }
		end
		local data = session.profile.Data
		data.flags = data.flags or {}
		data.flags[payload.key] = payload.value == true
		return { ok = true }
	end

	local function ageUpNow(player, session)
		local was = nil
		local out = lifeAction(player, session, function(life)
			was = life.age
			return sim:ageUp(life)
		end)
		-- (a year in the field: a little Hunter XP, HunterLive/Progress.year)
		local prog = liveS and liveS.HunterLive and liveS.HunterLive.progress
		if was and type(out) == "table" and out.ok and prog and prog.year then
			pcall(prog.year, player, session, was)
		end
		return out
	end

	-- in a crew that ages together, Age Up is a ready check (server/Crews.luau)
	function handlers.skipChildhood(player, session)
		-- (a crew that grows up together, or is off on a run. Friends who only share a server aren't one)
		local with = Crews.crewOf(player.UserId)
		if with and (with.syncAge ~= false or with.run) then return {ok=false,error="Leave the crew before skipping years."} end
		return lifeAction(player,session,function(life)
			return sim:skipChildhood(life)
		end)
	end

	function handlers.restoreTimeline(player,session)
        return lifeAction(player,session,function(life)
            if not life.alive or not life.flags.world_rewritten then return nil,"This timeline is already active." end
            if life.pending or life.battle or life.battleWith or life.run or life.duel then return nil,"Finish your current event first." end
            local old=life.returnToGates
            local form=old and old.form
            if not form and life.flags.licensed and life.age>=12 then
                for id,def in sim.pack.forms do if def.hunterRank==1 then form=id break end end
            end
            local report=sim.newReport()
            local lines={}
            if form and sim.pack.forms[form] and life.age>=12 then
                sim:setForm(life,form,lines)
                if old and old.licensed then life.flags.licensed=true end
            end
            life.flags.world_rewritten=nil
            life.flags.world_line_kept=true
            life.returnToGates=nil
            for _,e in lines do sim:push(life,report,e) end
            sim:push(life,report,{kind="log",text="The Gates have returned. Your age and memories are unchanged."})
            return report
        end)
    end
    -- GET MY LICENCE (the owner: "be able to get ur license at 12 with no other hassle"): one
    -- press, from the life screen or the Association's; no exam, no fee, no action spent. The class
    -- weapon and the "licensed" moment follow as from any card (lifeAction).
    function handlers.getLicence(player, session)
        return lifeAction(player,session,function(life)
            if life.battle or life.battleWith or life.run or life.duel then return nil,"Finish the fight first." end
            local report = sim.newReport()
            local ok, why = Engine.HunterWorld.getLicence(sim,life,report)
            if not ok then return nil,why end
            return report
        end)
    end
    function handlers.publicRaid(player, session, payload)
        return lifeAction(player,session,function(life)
            local closed=if life.alive then Engine.HunterWorld.cityClosed(sim,life) else "Start a life first."
            if closed then return nil,closed end
            if life.pending or life.run or life.battle or life.battleWith or life.duel or #life.queue > 0 then return nil,"Finish your current event first." end
            if type(payload)=="table" and payload.double then return nil,"Double gates only appear by chance." end
            if (life.actionsLeft or 0)<1 then return nil,"Age up to restore actions." end
            if not Engine.HunterWorld.seekRaid(sim,life,{public=true,offset=-1}) then
                return nil,"No Gate available in this year. Check your timeline."
            end
            life.actionsLeft -= 1
            local report = sim.newReport()
            sim:advance(life,report)
            return report
        end)
    end
    function handlers.ageUp(player, session)
		local synced = Crews.ageUp and Crews.ageUp(player, session)
		if synced then
			return synced
		end
		return ageUpNow(player, session)
	end

	function handlers.choose(player, session, payload)
		if type(payload) ~= "table" or type(payload.index) ~= "number" then
			return { ok = false, error = "Bad request." }
		end
		local approach = if type(payload.approach) == "string" then payload.approach else nil
		local index = math.floor(payload.index)
		local hands = if type(payload.hands) == "table" then payload.hands else nil
		-- (a card that's played, Engine/Scenes: a step of it changes nothing but the card, so the card
		-- is all that goes back)
		local now = session.profile.Data.life
		local card = now and now.alive and now.pending and sim.eventsById[now.pending]
		if card and card.play and not hands and Engine.Scenes.plays(sim, now, card) and Engine.Scenes.step(now, card, index) then
			local going, why = sim:choose(now, index)
			if not going then
				return { ok = false, error = why }
			elseif going.step then
				return { ok = true, step = sim:cardView(now).pending }
			end
		end
		return lifeAction(player, session, function(life)
			return sim:choose(life, index, approach, hands)
		end)
	end

	function handlers.activity(player, session, payload)
		if type(payload) ~= "table" or type(payload.id) ~= "string" then
			return { ok = false, error = "Bad request." }
		end
		local arg = if type(payload.arg) == "string" then payload.arg else nil
		local approach = if type(payload.approach) == "string" then payload.approach else nil
		return lifeAction(player, session, function(life)
			return sim:doActivity(life, payload.id, arg, approach)
		end)
	end

	-- a job off this year's board (Engine/Jobs)
	function handlers.job(player, session, payload)
		if type(payload) ~= "table" or type(payload.index) ~= "number" then
			return { ok = false, error = "Bad request." }
		end
		local approach = if type(payload.approach) == "string" then payload.approach else nil
		return lifeAction(player, session, function(life)
			return sim:doJob(life, math.floor(payload.index), approach)
		end)
	end

	function handlers.expeditionStart(player, session, payload)
		if type(payload) ~= "table" or type(payload.id) ~= "string" then
			return { ok = false, error = "Bad request." }
		end
		local crew = Crews.crewOf(player.UserId)
		if crew and #crew.members > 1 then
			return { ok = false, error = say("You're in a crew. The captain proposes expeditions from the Crew screen.") }
		end
		return lifeAction(player, session, function(life)
			return sim:startExpedition(life, payload.id)
		end)
	end

	function handlers.expeditionChoose(player, session, payload)
		if type(payload) ~= "table" or type(payload.index) ~= "number" then
			return { ok = false, error = "Bad request." }
		end
		local approach = if type(payload.approach) == "string" then payload.approach else nil
		return lifeAction(player, session, function(life)
			return sim:chooseExpedition(life, math.floor(payload.index), approach)
		end)
	end

	function handlers.leaderboard(player, _session, payload)
		local id = if type(payload) == "table" and type(payload.board) == "string" then payload.board else "best"
		return { ok = true, board = Leaderboards.view(id, player.UserId), boards = Leaderboards.list() }
	end

	function handlers.setSetting(_player, session, payload)
		local data = session.profile.Data
		if type(payload) ~= "table" or type(payload.key) ~= "string" then
			return { ok = false, error = "Bad request." }
		end
		if payload.key == "music" and type(payload.value) == "boolean" then
			data.settings.music = payload.value
		elseif (payload.key == "musicVolume" or payload.key == "sfxVolume" or payload.key == "uiVolume") and type(payload.value) == "number" and payload.value == payload.value then
			data.settings[payload.key] = math.clamp(payload.value, 0, 1)
		elseif payload.key == "uiScale" and (payload.value == "auto" or payload.value == "small" or payload.value == "big" or payload.value == "huge") then
			data.settings.uiScale = payload.value
		elseif payload.key == "effects" and type(payload.value) == "boolean" then
			data.settings.effects = payload.value
		elseif payload.key == "intro" and (payload.value == "full" or payload.value == "short" or payload.value == "off") then
			data.settings.intro = payload.value
		elseif payload.key == "cutscenes" and (payload.value == "full" or payload.value == "short" or payload.value == "fights" or payload.value == "off") then
			-- (v0.14) the 3D cutscenes: all of them, fights only, or none
			data.settings.cutscenes = payload.value
            data.settings.cineLength=if payload.value=="short" or payload.value=="fights" then "short" else "full"
		elseif payload.key == "cineLength" and (payload.value == "full" or payload.value == "short") then
			-- (BitLeveling) the live cutscenes: whole, or cut short
			data.settings.cineLength = payload.value
		elseif payload.key == "graphics" and (payload.value == "auto" or payload.value == "low" or payload.value == "medium" or payload.value == "high") then
			-- (BitLeveling) the Graphics level (client/Graphics): Auto measures and picks
			data.settings.graphics = payload.value
		elseif payload.key == "camShake" and (payload.value == "full" or payload.value == "gentle" or payload.value == "off") then
			-- (BitLeveling) how hard the camera shakes
			data.settings.camShake = payload.value
		elseif payload.key == "controls" and type(payload.value) == "table" then
			-- (BitLeveling) the player's own keys and camera options: cleaned by the shared rules
			-- (Hunter/Controls), and only what differs from the defaults is kept
			local okC, Controls = pcall(function()
				return require(Shared.Hunter.Controls)
			end)
			if not okC then
				return { ok = false, error = "Controls can't be saved here." }
			end
			data.settings.controls = Controls.diff(Controls.sanitize(payload.value))
		elseif payload.key == "notices" and (payload.value == "all" or payload.value == "important" or payload.value == "quiet") then
			-- (client/Notices) what may come up on the screen by itself
			data.settings.notices = payload.value
		elseif payload.key == "auras" and type(payload.value) == "boolean" then
			-- (client/CrownAura) what upgraded Hunters carry all the time
			data.settings.auras = payload.value
		elseif payload.key == "tips" and type(payload.value) == "boolean" then
			-- (client/UI/FirstTips) the lines that say what to do the first time
			data.settings.tips = payload.value
		elseif payload.key == "storyClock" and type(payload.value) == "boolean" then
			-- (client/UI/PlayedCard) the clock on a card that has to be answered in time
			data.settings.storyClock = payload.value
		elseif payload.key == "motion" and (payload.value == "full" or payload.value == "reduced") then
			-- (client/UI/Motion) the menus' animations: all of them, or reduced
			data.settings.motion = payload.value
		elseif payload.key == "vfx" and (payload.value == "full" or payload.value == "lite" or payload.value == "flat") then
			-- (v0.18) the 3D stage under fights: everything, fewer particles, or the flat screens
			data.settings.vfx = payload.value
		elseif payload.key == "frame" and type(payload.value) == "string" then
			local option = Avatar.option(Content, "frame", payload.value)
			if not option or not canUseCosmetic(data)("frame", option) then
				return { ok = false, error = "That file card is locked." }
			end
			if data.life then
				data.life.look = data.life.look or {}
				data.life.look.frame = payload.value
			end
			data.lastLook = data.lastLook or {}
			data.lastLook.frame = payload.value
		else
			return { ok = false, error = "Unknown setting." }
		end
		return { ok = true, meta = metaView(data), life = if data.life then sim:view(data.life) else nil }
	end

	-- (v0.18) your own Office: hire your people, move into a bigger building, fit out rooms, run
	-- the lab (Engine/Office.luau)
	function handlers.officeAct(player, session, payload)
		if type(payload) ~= "table" or type(payload.op) ~= "string" then
			return { ok = false, error = "Bad request." }
		end
		local arg = payload.arg
		if type(arg) == "number" then
			arg = math.floor(arg)
		elseif type(arg) ~= "string" then
			arg = nil
		end
		return lifeAction(player, session, function(life)
			return sim:officeAct(life, payload.op, arg)
		end)
	end

	-- (v0.18) the name on the sign and the line under it: typed by the player, so both go
	-- through Roblox's text filter first (a name that doesn't pass isn't used)
	function handlers.officeName(player, session, payload)
		if type(payload) ~= "table" then
			return { ok = false, error = "Bad request." }
		end
		local name, motto = nil, nil
		if payload.name ~= nil then
			name = filterOfficeText(player, payload.name, 24)
			if not name then
				return { ok = false, error = "That name can't be used. Try another." }
			end
		end
		if type(payload.motto) == "string" then
			if string.match(payload.motto, "^%s*$") then
				motto = ""
			else
				motto = filterOfficeText(player, payload.motto, 60)
				if not motto then
					return { ok = false, error = "That motto can't be used. Try another." }
				end
			end
		end
		local color = if type(payload.color) == "string" then payload.color else nil
		return lifeAction(player, session, function(life)
			return sim:officeRename(life, name, motto, color)
		end)
	end

	function handlers.interact(player, session, payload)
		if type(payload) ~= "table" or type(payload.relId) ~= "number" or type(payload.id) ~= "string" then
			return { ok = false, error = "Bad request." }
		end
		local approach = if type(payload.approach) == "string" then payload.approach else nil
		return lifeAction(player, session, function(life)
			return sim:interact(life, math.floor(payload.relId), payload.id, approach)
		end)
	end

	function handlers.buyGear(player, session, payload)
		if type(payload) ~= "table" or type(payload.id) ~= "string" then
			return { ok = false, error = "Bad request." }
		end
		return lifeAction(player, session, function(life)
			return sim:buyGear(life, payload.id)
		end)
	end

	function handlers.buyMarket(player, session, payload)
		if type(payload) ~= "table" or type(payload.market) ~= "string" or type(payload.good) ~= "string" then
			return { ok = false, error = "Bad request." }
		end
		return lifeAction(player, session, function(life)
			return sim:buyMarket(life, payload.market, payload.good)
		end)
	end

	-- (v-grips) the gear changes in the city or in a Gate (between blows, not in the middle of
	-- one), and the weapon in the hand and all that is worn change with it at once, on the body
	-- that is walking (server/HunterLive refreshGear)
	local function swinging(player): boolean
		local hl = liveS and liveS.HunterLive
		return hl ~= nil and type(hl.midSwing) == "function" and hl.midSwing(player) == true
	end
	local function gearChanged(player, session, res)
		local hl = liveS and liveS.HunterLive
		if res and res.ok ~= false and hl and type(hl.refreshGear) == "function" then
			pcall(hl.refreshGear, player, session)
		end
		return res
	end
	function handlers.equipGear(player, session, payload)
		if type(payload) ~= "table" or type(payload.id) ~= "string" then
			return { ok = false, error = "Bad request." }
		end
		if swinging(player) then
			return { ok = false, error = "Finish your swing first." }
		end
		return gearChanged(player, session, lifeAction(player, session, function(life)
			return sim:equipGear(life, payload.id)
		end))
	end

	function handlers.sellGear(player, session, payload)
		if type(payload) ~= "table" or type(payload.id) ~= "string" then
			return { ok = false, error = "Bad request." }
		end
		return lifeAction(player, session, function(life)
			return sim:sellGear(life, payload.id)
		end)
	end
	-- (everything weaker than what you carry, in one press: Engine/Sim.sellWeak says what is left alone)
	function handlers.sellWeak(player, session)
		return lifeAction(player, session, function(life)
			return sim:sellWeak(life)
		end)
	end

	-- a bigger bag (Engine/Bag): more room in the stash and the wardrobe
	function handlers.upgradeBag(player, session)
		return lifeAction(player, session, function(life)
			return sim:upgradeBag(life)
		end)
	end

	function handlers.dropGear(player, session, payload)
		if type(payload) ~= "table" or type(payload.slot) ~= "string" then
			return { ok = false, error = "Bad request." }
		end
		if swinging(player) then
			return { ok = false, error = "Finish your swing first." }
		end
		return gearChanged(player, session, lifeAction(player, session, function(life)
			return sim:dropGear(life, payload.slot)
		end))
	end
	-- (v-grips) LOADOUTS: up to three saved sets of what you carry, swapped in one tap (the Gear
	-- page; between blows in a Gate too)
	function handlers.saveLoadout(player, session, payload)
		if type(payload) ~= "table" or type(payload.n) ~= "number" then
			return { ok = false, error = "Bad request." }
		end
		return lifeAction(player, session, function(life)
			return sim:saveLoadout(life, payload.n)
		end)
	end
	function handlers.useLoadout(player, session, payload)
		if type(payload) ~= "table" or type(payload.n) ~= "number" then
			return { ok = false, error = "Bad request." }
		end
		if swinging(player) then
			return { ok = false, error = "Finish your swing first." }
		end
		return gearChanged(player, session, lifeAction(player, session, function(life)
			return sim:useLoadout(life, payload.n)
		end))
	end

	-- (builds) what's worn (Hunter/Wearables): put on from the wardrobe, take off, buy from the
	-- Jeweller, sell to it
	local function wearHandler(what: string, field: string)
		return function(player, session, payload)
			local W = Content.wearables
			if not W or type(payload) ~= "table" or type(payload[field]) ~= "string" then
				return { ok = false, error = "Bad request." }
			end
			return gearChanged(player, session, lifeAction(player, session, function(life)
				return W.act(sim, life, what, payload)
			end))
		end
	end
	handlers.wearEquip = wearHandler("equip", "id")
	handlers.wearRemove = wearHandler("remove", "slot")
	handlers.wearHide = wearHandler("hide", "slot") -- { slot, on = bool }: left off the model, still counted
	handlers.wearBuy = wearHandler("buy", "id")
	handlers.wearSell = wearHandler("sell", "id")
	handlers.wearBest = wearHandler("best", "id") -- (id "all"): every place its best piece, in one press

	function handlers.joinCareer(player, session, payload)
		if type(payload) ~= "table" or type(payload.id) ~= "string" then
			return { ok = false, error = "Bad request." }
		end
		return lifeAction(player, session, function(life)
			return sim:joinCareer(life, payload.id)
		end)
	end

	function handlers.leaveCareer(player, session)
		return lifeAction(player, session, function(life)
			return sim:leaveCareer(life)
		end)
	end

	function handlers.continueHeir(player, session, payload)
		local data = session.profile.Data
		local parent = data.life
		if not parent or parent.alive or type(payload) ~= "table" or type(payload.id) ~= "number" then
			return { ok = false, error = "No heir to continue as." }
		end
		recordDeath(session, parent)
		local seed = (os.time() * 31 + player.UserId * 7 + math.random(1, 1000000)) % 2147483646 + 1
		local life, report = sim:newLifeFromHeir(parent, payload.id, seed)
		if not life then
			return { ok = false, error = "That heir can't continue." }
		end
startHunterRecord(data)
        data.life = life
		if Content.legacy then
			Content.legacy.onLifeStart(sim, life, data, report)
		end
		if Content.childhood then
			Content.childhood.again(life)
		end
		lifeStarted(player, session, life, nil)
		data.livesPlayed = (data.livesPlayed or 0) + 1
		syncLinks(session)
		sim:takeNews(life)
		task.defer(shareWithFriends, player, session, { player.DisplayName .. " carried on as " .. life.first .. " " .. life.last .. ", age " .. life.age .. "." })
		local res = lifeResponse(session, report)
		res.log = tail(life.log, LOG_TAIL)
		res.meta = metaView(data)
		return res
	end

	function handlers.releaseLantern(player, session, payload)
		local data = session.profile.Data
		if type(payload) ~= "table" or type(payload.id) ~= "string" then
			return { ok = false, error = "Bad request." }
		end
		local lantern = lanternFor(data, payload.id)
		if not lantern then
			return { ok = false, error = "No such " .. string.lower(Content.meta.lanternName or "lantern") .. "." }
		end
		if data.life and data.life.id == lantern.id and data.life.alive then
			return { ok = false, error = "That life isn't over." }
		end
		if lantern.released then
			return { ok = false, error = "Already released." }
		end
		lantern.released = true
		data.glow = (data.glow or 0) + (lantern.glow or 1) + (if data.perks and data.perks.vip then 1 else 0)
		return { ok = true, meta = metaView(data) }
	end

	function handlers.unlockOrigin(player, session, payload)
		local data = session.profile.Data
		if type(payload) ~= "table" or type(payload.id) ~= "string" then
			return { ok = false, error = "Bad request." }
		end
		local origin = nil
		for _, o in Content.origins do
			if o.id == payload.id then
				origin = o
			end
		end
		if not origin then
			return { ok = false, error = "Unknown origin." }
		end
		if data.unlocked[origin.id] or (origin.glowCost or 0) <= 0 then
			return { ok = true, meta = metaView(data) }
		end
		if (data.glow or 0) < origin.glowCost then
			return { ok = false, error = "Not enough " .. Content.meta.glowName .. "." }
		end
		data.glow -= origin.glowCost
		data.unlocked[origin.id] = true
		return { ok = true, meta = metaView(data) }
	end

	function handlers.unlockCosmetic(player, session, payload)
		local data = session.profile.Data
		if type(payload) ~= "table" or type(payload.category) ~= "string" or type(payload.id) ~= "string" then
			return { ok = false, error = "Bad request." }
		end
		local option = Avatar.option(Content, payload.category, payload.id)
		if not option then
			return { ok = false, error = "Unknown cosmetic." }
		end
		if option.record then
			return { ok = false, error = "Earn that Record to unlock it." }
		end
		local key = Avatar.unlockKey(payload.category, payload.id)
		if not option.glow or option.glow <= 0 or data.cosmetics[key] then
			return { ok = true, meta = metaView(data) }
		end
		if (data.glow or 0) < option.glow then
			return { ok = false, error = "Not enough " .. Content.meta.glowName .. "." }
		end
		data.glow -= option.glow
		data.cosmetics[key] = true
		return { ok = true, meta = metaView(data) }
	end

	-- ── friends handlers ────────────────────────────────────────────────────

	function handlers.friends(player, session)
		syncLinks(session)
		return { ok = true, friends = friendsView(session, player), life = if session.profile.Data.life then sim:view(session.profile.Data.life) else nil }
	end

	function handlers.linkRequest(player, session, payload)
		if type(payload) ~= "table" or type(payload.userId) ~= "number" then
			return { ok = false, error = "Bad request." }
		end
		local target, targetPlayer = sessionOf(payload.userId)
		if not target or targetPlayer == player then
			return { ok = false, error = "That player isn't here." }
		end
		local data = session.profile.Data
		if data.links[tostring(payload.userId)] then
			return { ok = false, error = "You're already linked." }
		end
		local count = 0
		for _ in data.links do
			count += 1
		end
		if count >= MAX_LINKS then
			return { ok = false, error = "You can link with up to " .. MAX_LINKS .. " friends." }
		end
		invites[payload.userId] = invites[payload.userId] or {}
		invites[payload.userId][player.UserId] = os.clock()
		pushTo(targetPlayer, { invite = { userId = player.UserId, name = player.DisplayName } })
		return { ok = true, friends = friendsView(session, player), toast = "Invite sent to " .. targetPlayer.DisplayName .. "." }
	end

	function handlers.linkRespond(player, session, payload)
		if type(payload) ~= "table" or type(payload.userId) ~= "number" then
			return { ok = false, error = "Bad request." }
		end
		local mine = invites[player.UserId]
		local at = mine and mine[payload.userId]
		if mine then
			mine[payload.userId] = nil
		end
		if not at or os.clock() - at > INVITE_TTL then
			return { ok = false, error = "That invite expired." }
		end
		local other, otherPlayer = sessionOf(payload.userId)
		if not other then
			return { ok = false, error = "They left the server." }
		end
		if payload.accept ~= true then
			pushTo(otherPlayer, { toast = player.DisplayName .. " declined your invite." })
			return { ok = true, friends = friendsView(session, player) }
		end
		session.profile.Data.links[tostring(payload.userId)] = { name = otherPlayer.DisplayName, since = os.time() }
		other.profile.Data.links[tostring(player.UserId)] = { name = player.DisplayName, since = os.time() }
		syncLinks(session)
		syncLinks(other)
		local function announce(s, p: Player, withName: string)
			local life = s.profile.Data.life
			if life and life.alive then
				local report = sim.newReport()
				sim:push(life, report, { kind = "system", tone = "good", text = "You linked lives with " .. withName .. "." })
				return { life = sim:view(life), entries = report.entries }
			end
			return {}
		end
		local theirs = announce(other, otherPlayer, player.DisplayName)
		theirs.toast = player.DisplayName .. " linked lives with you."
		pushTo(otherPlayer, theirs)
		local mineRes = announce(session, player, otherPlayer.DisplayName)
		mineRes.ok = true
		mineRes.friends = friendsView(session, player)
		return mineRes
	end

	-- (v0.12) A link is for good: nobody can unlink. The action is refused, not missing, so a
	-- client that still asks gets a plain answer and nothing changes on either side.
	function handlers.unlink(_player, _session, _payload)
		return { ok = false, error = "Linked lives stay linked." }
	end

	function handlers.setRough(player, session, payload)
		if type(payload) ~= "table" or type(payload.on) ~= "boolean" then
			return { ok = false, error = "Bad request." }
		end
		session.profile.Data.settings.rough = payload.on
		syncLinks(session)
		return { ok = true, friends = friendsView(session, player) }
	end

	-- ── crews, world events, the store ──────────────────────────────────────
	local S = {
		ageUpNow = ageUpNow,
		Crews = Crews,
		Leaderboards = Leaderboards,
		sim = sim,
		Content = Content,
		Config = Config,
		Expedition = Engine.Expedition,
		Engine = Engine,
		handlers = handlers,
		sessions = sessions,
		notSaved = notSaved,
		moving = moving,
		sessionOf = sessionOf,
		pushTo = pushTo,
		metaView = metaView,
		recordDeath = recordDeath,
		lanternFor = lanternFor,
		shareWithFriends = shareWithFriends,
		syncLinks = syncLinks,
		startLife = startLife,
		noRoom = noRoom,
		lifeStartHooks = lifeStartHooks,
		helloHooks = helloHooks,
		dailyPrize = dailyPrize,
		responseHooks = responseHooks,
		filterName = filterName,
		filterText = throughFilter,
		Avatar = Avatar,
		canUseCosmetic = canUseCosmetic,
		lifeResponse = lifeResponse,
		say = say,
		WorldEvents = WorldEvents,
		City = City,
	}
	liveS = S
	-- links two players' lives as friends (what accepting a link invite does)
	function S.linkPlayers(a: Player, aSession, b: Player, bSession)
		if a == b then
			return
		end
		aSession.profile.Data.links[tostring(b.UserId)] = { name = b.DisplayName, since = os.time() }
		bSession.profile.Data.links[tostring(a.UserId)] = { name = a.DisplayName, since = os.time() }
		syncLinks(aSession)
		syncLinks(bSession)
	end
	-- every system starts through Hunter/Health (a pcall each: one that breaks can't stop the
	-- rest, the request plumbing below least of all); the client's Studio block lists them
	local Health: any = nil
	pcall(function()
		local mod = Shared:FindFirstChild("Hunter") and Shared.Hunter:FindFirstChild("Health")
		if mod then
			Health = require(mod)
		end
	end)
	if not Health then
		Health = { run = function(_n: string, fn: any, ...: any) return pcall(fn, ...) end, ok = function() end, fail = function() end, entries = function() return {} end, studio = function() return false end }
	end
	Health.side = "server"
	S.Health = Health
	local function install(name: string, fn: () -> ())
		Pause.give()
		local ok, err = Health.run(name, fn)
		if not ok then
			warn("[BitLeveling] " .. name .. " failed to start: " .. tostring(err))
		end
	end
	-- the Studio plugin dragged into the place (not the Plugins folder): it can't run from there,
	-- and the person thinks it's installed. Say so, in the Output and in the health block.
	pcall(function()
		local at = Health.misplacedPlugin and Health.misplacedPlugin(game)
		if at then
			warn("[BitLeveling] " .. tostring(Health.PLUGIN_ADVICE) .. " (found at " .. at .. ")")
			Health.fail("studio plugin", "inside the place at " .. at .. ": delete it there, install it as a plugin (HOW_TO)")
		elseif Health.misplacedPlugin then
			Health.ok("studio plugin", "not inside the place")
		end
	end)
	install("opened", function() require(script.Opened).install(S) end) -- (a chest, a box, a gift: one pop-up says what was in it)
	install("city", function() City.install(S) end)
	install("crews", function() Crews.install(S) end)
	install("world events", function() WorldEvents.install(S) end)
	install("store", function()
		Store.install(S)
		S.Store = Store
	end)
	install("codes", function() Codes.install(S) end) -- (v0.17) redeem codes: Config.codes and the mod menu's
	install("progress", function()
		Progress.install(S)
		S.Progress = Progress
	end)
	install("guide", function() Guide.install(S) end)
	install("duels", function() Duels.install(S) end)
	-- (v0.16) turn-based boss fights, alone or with the crew (after Crews: it wraps choose)
	install("battles", function() Battles.install(S) end)
	pcall(function()
		info.modes = Progress.modesInfo()
		info.affinities = Progress.affinitiesInfo()
		info.talentTiers = if Progress.enabled() then sim:talentOdds(nil) else nil
	end)
	info.affinityResonance = Content.affinityResonance
	-- (BitLeveling) what a pack calls its affinities (the kit's own word is "sins")
	info.affinityWord = Content.affinityWord
	info.affinityTab = Content.affinityTab
	info.affinityLabel = Content.affinityLabel
	info.lunacy = Content.meta.premiumName or "Lunacy"
	info.storeOpen = Store.enabled == true
	install("surnames", function() Surnames.install(S) end)
	install("admin", function() Admin.install(S) end)
	-- (what the first answer, a birth and a year ask of the systems above. One that didn't start has none of
	-- these, and each was an error in everybody's first screen: a quiet one stands in, and its part is missing)
	for _, part in {
		{ WorldEvents, "currentFor" },
		{ Crews, "crewOf", "viewFor", "ageUp", "leave" },
		{ City, "news", "afterReport", "chronicleView", "holdsView", "dailyInfo", "record" },
		{ Surnames, "state", "forLife", "forBirth", "migrate" },
		{ Admin, "isAdmin" },
		{ Store, "applyPending", "owns", "grant", "checkPasses" },
	} do
		for k = 2, #part do
			if part[1][part[k]] == nil then
				part[1][part[k]] = function() return nil end
			end
		end
	end
	if Surnames.spunFor == nil then
		Surnames.spunFor = function() return true end -- (nobody is held up by a reel that can't be spun)
	end
	-- (BitLeveling) the live city: Gates on a clock, R6 characters, NPCs (server/HunterLive)
	-- (like every other system: were it to fail, the lives and every screen still answer. What answers the
	-- players is set up further down, and an error here kept everybody on the loading screen)
	install("live city", function() HunterLive.install(S) end)
	-- (BitLeveling) the three moments of a childhood that are walked (server/HunterLive/Childhood)
	install("childhood", function() require(script.HunterLive.Childhood).install({ S = S, sim = sim, handlers = handlers, lifeAction = lifeAction }) end)
	if game:GetService("RunService"):IsStudio() then
 local b=Instance.new("BindableFunction",script)
 b.Name="Probe"
 b.OnInvoke=function(n,a)
 local p=Players:GetPlayers()[1]
 local s=S.sessions[p]
 local life=s.profile.Data.life
 if n=="init" then
 s.openingFinished=true
 if not life then local r=handlers.newLife(p,s,{confirm=true}) if not r.ok then return r.error end life=s.profile.Data.life end
 life.age=18 life.flags.licensed=true life.flags.class_fighter=true life.stats[sim.vital]=sim:maxHealthOf(life) life.pending=nil life.queue={} life.actionsLeft=5
 for id,f in sim.pack.forms do if f.hunterRank==4 then life.form=id break end end
 life.stats[sim.vital]=sim:maxHealthOf(life)
 return {life.form,life.year}
 elseif n=="boss" then
 local d=S.HunterLive.dungeons.of(p)
 local room=d.rooms[#d.rooms]
 d.at=#d.rooms
 p.Character:PivotTo(CFrame.new(room.layout.center+Vector3.new(0,4,0)))
 return {room.kind,room.state}
 elseif n=="state" then
 local d=S.HunterLive.dungeons.of(p)
 return {pending=life.pending and life.pending.id,battle=life.battle and life.battle.boss,physical=life.battle and life.battle.physical,room=d and d.at,status=d and d.rooms[d.at] and d.rooms[d.at].state}
 end
 if n=="hwGuildHome" or n=="hwPlaces" then return handlers[n](p,s,a or {}) end
 local r=handlers[n](p,s,a or {})
 return {ok=r.ok,error=r.error,dungeon=r.dungeon}
 end
end
	-- (BitLeveling) the Hunters' Market: weapons between players (server/HunterMarket)
	install("market", function() HunterMarket.install(S) end)
	-- (BitLeveling) the Forge: stars and enchants for your weapons (server/HunterForge)
	install("forge", function() HunterForge.install(S) end)
	-- (BitLeveling) the Association's desk, crafting with mana crystals, and assets (server/HunterEstate)
	install("estate", function() require(script.HunterEstate).install(S) end)
	-- (BitLeveling) bonds with everyone you meet, and a party of NPCs (server/HunterParty)
	install("party", function() require(script.HunterParty).install(S) end)
	-- (BitLeveling) trading between players, the party finder, the solo spotlight (server/Together)
	install("together", function() require(script.Together).install(S) end)
	-- (BitLeveling) the Hunter's Journey: the Journal and the Legacy book (server/HunterJourney)
	install("journey", function() require(script.HunterJourney).install(S) end)
	-- (BitLeveling) the opening: NEXT GOAL with the account's skill tree in it, and the daily
	-- goals (server/Opening)
	install("opening", function() require(script.Opening).install(S) end)
	-- (Studio) the server's half of the health block: what started, what didn't (client/HealthChecks)
	function handlers.health(_player, _session)
		if not Health.studio() then
			return { ok = false }
		end
		return { ok = true, entries = Health.entries() }
	end

	-- ── request plumbing ────────────────────────────────────────────────────

	request.OnServerInvoke = function(player: Player, action: any, payload: any)
		if type(action) ~= "string" or handlers[action] == nil then
			return { ok = false, error = "Unknown action." }
		end
		local session = sessions[player]
		local waited = 0
		while not session and waited < 20 and player.Parent == Players do
			task.wait(0.25)
			waited += 0.25
			session = sessions[player]
		end
		if moving[player] then
			return { ok = false, error = "Changing servers." }
		end
		if not session then
			return { ok = false, error = "Your save is still loading. Try again in a moment." }
		end
		if (action == "hello" or action == "openingDone") and type(payload) == "table" and payload.openingFinished == true then
			session.openingFinished = true
		end
		if not session.openingFinished and (action == "hwWalk" or action == "meetFriend" or action == "dungeonEnter" or action == "publicRaid" or action == "choose" or action == "ageUp" or action == "skipChildhood" or action == "chStart" or action == "newLife") then
			return {ok=false,error="Finish or skip the opening first."}
		end
		local now = os.clock()
		if now - session.windowStart > RATE_WINDOW then
			session.windowStart = now
			session.windowCount = 0
		end
		session.windowCount += 1
		if session.windowCount > RATE_MAX then
			return { ok = false, error = "Slow down a little." }
		end
		-- (one at a time. One that hasn't come back in half a minute never will: it doesn't lock
		-- the player out of everything for good)
		if session.busy and now - (session.busyAt or 0) < 30 then
			return { ok = false, error = "Still working on your last move." }
		end
		local turn = {}
		session.busy, session.busyAt, session.turn = true, now, turn
		local ok, res = pcall(handlers[action], player, session, payload)
		if session.turn == turn then
			session.busy = false
		end
		if not ok then
			warn("[LifeSim] " .. action .. " failed for " .. player.Name .. ": " .. tostring(res))
			-- (Studio's health block: a request that broke, by name, with its error)
			pcall(Health.fail, "request " .. action, res)
			return { ok = false, error = "Something went wrong. Your save is safe." }
		end
		return res
	end

	-- a save opened, let go before a move to another server, and opened again if the move fails
	-- (server/SaveMoves)
	-- (a save left inside the dream Gate six-year-olds used to walk: awake, with their own things)
	function S.wakeDream(data: any)
		local life = data.life
		if life and life.battle and life.battle.dream then
			if life.gear then
				life.gear.weapon = life.battle.dreamWas
			end
			life.battle = nil
		end
	end
	local openProfile = require(script.SaveMoves).install(S, {
		store = store,
		opened = function(player: Player, data: any)
			-- lives from an older engine version can't be continued safely
			if data.life and data.life.v ~= Engine.Sim.LIFE_VERSION then
				data.life = nil
			end
			S.wakeDream(data)
			-- (a place in a friends' Gate, and whom they were with: HunterLive/GateSeats, WithFriends)
			for _, name in { "GateSeats", "WithFriends" } do
				local okC, errC = pcall(function()
					(require((script :: any).HunterLive[name]) :: any).clean(data)
				end)
				if not okC then
					warn("[BitLeveling] cleaning a save: " .. tostring(errC))
				end
			end
			if data.life and Content.gotAway then
				pcall(Content.gotAway.clean, data.life) -- (this life's own monster)
			end
			-- a crew run doesn't survive the server it was on
			if data.life and data.life.run and data.life.run.crew then
				data.life.run = nil
			end
			task.spawn(Store.checkPasses, player, data)
		end,
	})

	-- (BitLeveling) news, deeds and the guilds' season, the same on every server (server/Worldwide)
	install("worldwide", function()
		if Content.hunterWorld then
			require(script.Worldwide).install(S)
		end
	end)
	-- (BitLeveling) a server of your own with your friends (server/FriendServers)
	install("friend servers", function()
		if Content.hunterWorld then
			require(script.FriendServers).install(S)
		end
	end)

	Pause.on = false
	local admitted = {}
    Players.PlayerRemoving:Connect(function(p) admitted[p]=nil end)
    local function onPlayerAdded(player: Player)
        if admitted[player] then return end
        local n=0
        for _ in admitted do n+=1 end
        if n>=16 then player:Kick("City full (16). Please join another server.") return end
        admitted[player]=true
		local profile = openProfile(player)
		if not profile then
			return
		end
		if player.Parent ~= Players then
			profile:EndSession()
			return
		end
		local session: any = { profile = profile, player = player, busy = false, windowStart = 0, windowCount = 0 }
		sessions[player] = session
		-- (with friends, from another server: no title in the way, straight to where they were)
		if S.FriendServers then
			local okTrip, to = pcall(S.FriendServers.arrived, player, session)
			if okTrip and to then
				player:SetAttribute("Arrived", to)
			elseif not okTrip then
				warn("[BitLeveling] arriving with friends: " .. tostring(to))
			end
		end
        local prefs=profile.Data.settings or {}
        -- (the opening, seven seconds, every time they come in, unless it's turned off: client/OpeningSeven. What the cut is called
        -- here only says that it plays; the older story film is watched from the settings)
        local newHere=not (profile.Data.flags and profile.Data.flags.seenIntro)
        -- (somebody who joined to be with a friend gets to them: no film, or its seven seconds the first time)
        local okFriend,followed=pcall(function() return player.FollowUserId end)
        local toFriend=okFriend and (tonumber(followed) or 0)~=0
        player:SetAttribute("IntroPref",if prefs.intro=="off" then "off" elseif toFriend or player:GetAttribute("Arrived") or (profile.Data.life and profile.Data.life.gateSeat) then (if newHere then "short" else "off") elseif newHere then "full" else prefs.intro or "short")
        player:SetAttribute("EffectsVolume",prefs.sfxVolume or .8)
        player:SetAttribute("IntroMusic",if prefs.music==false then 0 else prefs.musicVolume or .6)
	end

	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end

	Players.PlayerRemoving:Connect(function(player)
		local session = sessions[player]
		invites[player.UserId] = nil
		if session then
			-- (what has to be settled while their save is still open: the Gate they are in)
			for _, fn in S.leaving or {} do
				local ok, err = pcall(fn, player, session)
				if not ok then
					warn("[LifeSim] leaving: " .. tostring(err))
				end
			end
			if S.adminLeft then
				pcall(S.adminLeft, player, session) -- (its fight switches end; what it gave stays)
			end
			sessions[player] = nil
			session.profile:EndSession()
		end
		-- (kept a moment: other systems ask whether they left or moved)
		task.delay(5, function()
			moving[player] = nil
		end)
	end)
end

return Server
