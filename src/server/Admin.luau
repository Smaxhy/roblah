--[[
	The mod menu: whitelisted players can make anything happen.
	Who counts as an admin (Config.admin):
		users = { 523337247, ... }   these Roblox user ids
		owner = true                 the place's owner (for a place owned by a person)
		studio = true                anyone testing in Studio
	Every action is checked here on the server, so the menu can't be faked by a client.
	Announcements go through Roblox's text filter like any other typed text.

	The client is client/UI/AdminMenu.luau: handlers.adminState (the catalog, once) and
	handlers.admin { op, target?, ... }. Four kinds of op:
	  ops        the whole server: world events, live city events, codes, announcements
	  dataOps    the picked player's account (rolls, the store's currencies, unlock everything)
	  cityOps    the picked player's body in the walked city (BitLeveling: open a Gate by them,
	             a chest at their feet, the taxi stops, a move's effect on their screen)
	  lifeOps    the picked player's life (stats, events, rank, class, level, gear, guild...)

	(BitLeveling) The Hunter's tools: a Gate of any rank and kind opened in the city or put in
	front of the life as a card (a raid, a Red Gate, a Double Dungeon, a break), the city's own
	events (a Dungeon Break, a world boss, a Gate storm, crystal rain, a red alarm, a patrol), the
	two world arcs (Saltwind Island, the Old Crowns), rank, class, Hunter Level (to 1,000), move
	mastery (to X, awakened from V), ascendant stars, limits to 999, the Leveler, Rank Day and
	Licence Day, weapons by class, grade, stars and Shiny, chests, money in billions, titles,
	homes, rides, guilds, the taxi, healing the body, and any move's effect.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")

-- (the mod menu's door, its data, "put my life back", and its newer tools: server/AdminTools)
local Tools = require(script.Parent:WaitForChild("AdminTools")) :: any
local Guard, Actions = Tools.Guard, Tools.Actions

local Admin = {}

-- the city's own events (server/HunterLive/Events.start), as the menu names them
local LIVE_KINDS = {
	{ id = "saltwind", name = "Island arc: Saltwind" },
	{ id = "jeju", name = "Island arc: Jeju" },
	{ id = "kettlehorn", name = "Island arc: Kettlehorn" },
	{ id = "islandNext", name = "Island arc: next part" },
	{ id = "islandEnd", name = "Island arc: end it" },
	{ id = "monarch", name = "Monarch invasion" },
	{ id = "monarchNext", name = "Monarch invasion: next part" },
	{ id = "monarchEnd", name = "Monarch invasion: end it" },
	{ id = "corrow", name = "Monarch invasion: Corrow" },
	{ id = "isaura", name = "Monarch invasion: Isaura" },
	{ id = "marrowen", name = "Monarch invasion: Marrowen" },
	{ id = "saverne", name = "Monarch invasion: Saverne" },
    {id="invasion",name="Old Crowns"},
    {id="bigHunt",name="Big Hunt"},
	{ id = "break", name = "Dungeon Break" },
	{ id = "worldBoss", name = "World boss" },
	{ id = "gateStorm", name = "Gate storm" },
	{ id = "crystalRain", name = "Crystal rain" },
	{ id = "redAlarm", name = "Red Gate alarm" },
	{ id = "patrol", name = "Monster patrol" },
}
local ARCS = {
	{ id = "isle", name = "Saltwind Island" },
	{ id = "crown", name = "The Old Crowns" },
}
-- a Gate put in front of the life as a card (Engine/HunterWorld's incident cards hw_<situation>_<L>)
local GATE_CARDS = { raid = true, red = true, double = true, ["break"] = true, city = true }
local RANK_IDS = { "hunter_e", "hunter_d", "hunter_c", "hunter_b", "hunter_a", "hunter_s" }

-- an event's title as a list shows it: no {tokens}, and none that is only numbers
local function cleanTitle(title: any): string?
	local s = string.gsub(tostring(title or ""), "{[^}]*}", "")
	s = string.gsub(s, "%s+", " ")
	s = string.match(s, "^%s*(.-)%s*$") or s
	s = string.gsub(s, "[%s:,%-]+$", "")
	if not string.find(s, "%a") then
		return nil
	end
	return s
end
Admin.cleanTitle = cleanTitle

function Admin.install(S)
	local sim = S.sim
	local Content = S.Content
	local handlers = S.handlers
	local cfg = (S.Config and S.Config.admin) or {}
	local hunter = Content.hunterWorld ~= nil

	local function isAdmin(player: Player): boolean
		for _, id in cfg.users or {} do
			if id == player.UserId then
				return true
			end
		end
		if cfg.owner ~= false and game.CreatorType == Enum.CreatorType.User and game.CreatorId == player.UserId and player.UserId > 0 then
			return true
		end
		if cfg.studio ~= false and RunService:IsStudio() then
			return true
		end
		return false
	end
	Admin.isAdmin = isAdmin

	-- (BitLeveling) the shared Hunter modules (S.Hunter in a check), loaded when first asked for
	local modCache = {}
	local function hunterMod(name: string): any
		if S.Hunter and S.Hunter[name] then
			return S.Hunter[name]
		end
		if modCache[name] == nil then
			local ok, m = pcall(function()
				return require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild(name))
			end)
			modCache[name] = if ok then m else false
		end
		return modCache[name] or nil
	end
	-- the walked city's taxi and map (server/HunterLive/Travel, Map), when the city runs
	local function cityMods(): (any, any)
		local ok, T, M = pcall(function()
			local folder = script.Parent:FindFirstChild("HunterLive")
			return require(folder:FindFirstChild("Travel")), require(folder:FindFirstChild("Map"))
		end)
		if ok then
			return T, M
		end
		return nil, nil
	end
	local function guildsMod(): any
		return Content.hunterWorld and Content.hunterWorld.guilds
	end

	local function sorted(list)
		table.sort(list, function(a, b)
			return a.name < b.name
		end)
		return list
	end

	local catalog = nil
	local catalogCache = nil -- (v0.18) the content doesn't change while the server runs: built once
	local function buildCatalog()
		if catalog then
			return catalog
		end
		catalog = { stats = {}, events = {}, traits = {}, gear = {}, conditions = {}, daily = {}, worldEvents = {}, forms = {}, talents = {}, tiers = {}, looks = {}, lookOrder = {} }
		for _, catId in (Content.cosmetics and Content.cosmetics.order) or {} do
			local c = Content.cosmetics[catId]
			if c and c.options and catId ~= "frame" then
				table.insert(catalog.lookOrder, catId)
				local opts = {}
				for _, o in c.options do
					table.insert(opts, { id = o.id, name = o.name or o.id })
				end
				catalog.looks[catId] = { name = c.name or catId, options = opts }
			end
		end
		-- the talents' rarities, as this game names them (pack.talents.tiers)
		local tierRank = {}
		for i, t in (Content.talents and Content.talents.tiers) or {} do
			tierRank[t.id] = i
			local col = if type(t.color) == "table" then t.color else nil
			table.insert(catalog.tiers, { id = t.id, name = t.name or t.id, color = col })
		end
		for id, def in Content.traits or {} do
			if type(def) == "table" and def.talent then
				table.insert(catalog.talents, { id = id, name = def.name, tier = def.talent, rank = tierRank[def.talent] or 0, desc = def.desc })
			end
		end
		table.sort(catalog.talents, function(a, b)
			if a.rank ~= b.rank then
				return a.rank > b.rank
			end
			return a.name < b.name
		end)
		for id, def in Content.forms or {} do
			if type(def) == "table" and not def.terminal then
				table.insert(catalog.forms, { id = id, name = def.name or id })
			end
		end
		for _, e in Content.events do
			local name = cleanTitle(e.title)
			if name then
				-- (Saltwind as it was before it was an island you walk: a story told in cards. The owner looked for
				-- the island and got these: they say so)
				if string.sub(e.id, 1, 8) == "ws_isle_" then
					name ..= " (cards, not the island)"
				end
				table.insert(catalog.events, { id = e.id, name = name })
			end
		end
		for id, def in Content.traits or {} do
			if type(def) == "table" and def.name and not def.talent then
				table.insert(catalog.traits, { id = id, name = def.name, desc = def.desc, earned = def.earn ~= nil })
			end
		end
		for _, k in sim.coreStats do
			local def = (Content.stats or {})[k]
			table.insert(catalog.stats, { id = k, name = (type(def) == "table" and def.name) or k })
		end
		if not (Content.info and Content.info.noSanity) then
			table.insert(catalog.stats, { id = "sanity", name = if hunter then "Mana left" else "Sanity" })
		end
		table.insert(catalog.stats, { id = "money", name = "Set money to" })
		if not hunter then
			table.insert(catalog.stats, { id = "renown", name = "Renown" })
		end
		-- (a weapon has ten forms, its stars and its shine: the menu lists the weapon once)
		local Weapons = hunter and S.Engine.HunterWorld and S.Engine.HunterWorld.weapons and S.Engine.HunterWorld.weapons()
		for id, def in Content.gear or {} do
			if type(def) == "table" and def.name and not (Weapons and Weapons.parse(id)) then
				table.insert(catalog.gear, { id = id, name = def.name })
			end
		end
		if Weapons then
			catalog.weapons = {}
			for _, w in Weapons.list do
				table.insert(catalog.weapons, { id = w.id, name = w.name, grade = w.grade, sub = Weapons.gradeWord(w) .. (if w.over then "  ·  " else "-rank  ·  ") .. tostring(Weapons.CLASS_NAMES[Weapons.classOf(w.id) or ""] or "") })
			end
			table.sort(catalog.weapons, function(a, b)
				if a.grade ~= b.grade then
					return a.grade > b.grade
				end
				return a.name < b.name
			end)
		end
		for id, def in Content.conditions or {} do
			if type(def) == "table" and def.name then
				table.insert(catalog.conditions, { id = id, name = def.name })
			end
		end
		for _, id in (Content.daily and Content.daily.order) or {} do
			table.insert(catalog.daily, { id = id, name = Content.daily[id].name })
		end
		for id, def in Content.worldEvents or {} do
			if type(def) == "table" and def.name then
				local live = type(def.live) == "table" and def.live.kind
				table.insert(catalog.worldEvents, { id = id, name = def.name, live = live or nil })
			end
		end
		if hunter then
			-- (BitLeveling) what the Hunter tabs pick from
			local Abilities = hunterMod("Abilities")
			local Progression = hunterMod("Progression")
			catalog.live = LIVE_KINDS
			catalog.arcs = ARCS
			catalog.classes = {}
			for _, id in (Abilities and Abilities.CLASSES) or { "fighter", "mage", "assassin", "tanker", "ranger", "healer" } do
				local a = Content.affinities and Content.affinities[id]
				table.insert(catalog.classes, { id = id, name = (a and a.name) or id })
			end
			catalog.elements = {}
			for id, e in (Abilities and Abilities.ELEMENTS) or {} do
				table.insert(catalog.elements, { id = id, name = e.name or id })
			end
			sorted(catalog.elements)
			catalog.moves = {}
			for _, ab in (Abilities and Abilities.list) or {} do
				table.insert(catalog.moves, { id = ab.id, name = ab.name, sub = string.format("%s  ·  %s  ·  %s-rank", tostring(ab.class or "any"), tostring(ab.slot or "?"), S.Engine.HunterWorld.rankLetter(ab.tier or 1)) })
			end
			catalog.titles = {}
			for _, t in (Progression and Progression.TITLES) or {} do
				table.insert(catalog.titles, { id = t.id, name = t.name, how = t.how })
			end
			catalog.homes = {}
			for _, id in (Content.homes and Content.homes.order) or {} do
				local h = Content.homes[id]
				table.insert(catalog.homes, { id = id, name = (h and h.name) or id, price = h and h.price })
			end
			catalog.rides = {}
			for id, def in Content.gear or {} do
				if type(def) == "table" and def.slot == "ride" and def.name then
					table.insert(catalog.rides, { id = id, name = def.name, price = def.price or 0 })
				end
			end
			table.sort(catalog.rides, function(a, b)
				return a.price < b.price
			end)
			catalog.guilds = {}
			local G = guildsMod()
			for _, def in (G and G.list) or {} do
				local grade = G.gradeOf and G.gradeOf(def) or 1
				table.insert(catalog.guilds, { id = def.id, name = def.name, grade = grade })
			end
			table.sort(catalog.guilds, function(a, b)
				if a.grade ~= b.grade then
					return a.grade > b.grade
				end
				return a.name < b.name
			end)
			catalog.dungeons = {}
			local DT = Content.hunterWorld.dungeons
			for _, t in (type(DT) == "table" and DT.list) or {} do
				table.insert(catalog.dungeons, { id = t.id, name = t.name or t.id })
			end
			sorted(catalog.dungeons)
			local Travel, Map = cityMods()
			catalog.stops = {}
			for _, s in (Travel and Travel.STOPS) or {} do
				table.insert(catalog.stops, { id = s.id, name = s.name })
			end
			catalog.districts = {}
			for _, d in (Map and Map.DISTRICTS) or {} do
				table.insert(catalog.districts, { id = d.id, name = d.name })
			end
		else
			-- (the other packs) their bosses in turns, careers, factions and styles
			catalog.bosses, catalog.careers, catalog.factions, catalog.styles = {}, {}, {}, {}
			for id, def in Content.bosses or {} do
				if type(def) == "table" and def.name then
					table.insert(catalog.bosses, { id = id, name = def.name .. "  (" .. tostring(def.hp or "?") .. " HP)" })
				end
			end
			for id, def in Content.careers or {} do
				if type(def) == "table" and def.name then
					table.insert(catalog.careers, { id = id, name = def.name })
				end
			end
			for _, id in (Content.reputation and Content.reputation.order) or {} do
				table.insert(catalog.factions, { id = id, name = Content.reputation[id].name or id })
			end
			for _, id in (Content.styles and Content.styles.order) or {} do
				table.insert(catalog.styles, { id = id, name = Content.styles[id].name })
			end
		end
		local KEEP = { stats = true, weapons = true, lookOrder = true, looks = true, talents = true, tiers = true, live = true, arcs = true, classes = true, homes = true, rides = true, guilds = true, stops = true, districts = true, titles = true }
		for key, list in catalog do
			-- (the pack's own orders stay as they are)
			if not KEEP[key] then
				sorted(list)
			end
		end
		if Admin.tools then
			Admin.tools.catalog(catalog) -- (presets, foes, bosses...)
		end
		-- (what each of them does: the menu itself, AdminTools/Actions)
		catalog.menu = Actions.build(catalog, {
			hunter = hunter, studio = RunService:IsStudio(),
			premium = (Content.meta and Content.meta.premiumName) or "Lunacy",
			glow = (Content.meta and Content.meta.glowName) or "Glow",
		})
		return catalog
	end

	-- (BitLeveling) a life's class, rank and Hunter Level, for the player card
	local function classOf(life): string?
		local gw = life.gw
		if gw and type(gw.class) == "string" then
			return gw.class
		end
		for k in life.flags or {} do
			local c = string.match(k, "^class_(%a+)$")
			if c then
				return c
			end
		end
		return nil
	end
	local function rankOf(life): number
		local def = Content.forms and Content.forms[life.form or ""]
		return (def and def.hunterRank) or 0
	end
	local function hlLevel(data): number?
		local Progression = hunterMod("Progression")
		local st = data.hlProg
		if not Progression or type(st) ~= "table" then
			return nil
		end
		return (Progression.levelOf(tonumber(st.xp) or 0))
	end

	local function playersView()
		local out = {}
		for _, p in Players:GetPlayers() do
			local session = S.sessions[p]
			local data = session and session.profile.Data
			local life = data and data.life
			local entry = { userId = p.UserId, name = p.DisplayName, saved = Admin.tools ~= nil and data ~= nil and Admin.tools.snap.has(p, data) or nil }
			if life then
				local form = Content.forms and Content.forms[life.form or ""]
				entry.life = {
					first = life.first,
					last = life.last,
					age = life.age,
					year = life.year,
					alive = life.alive,
					stats = table.clone(life.stats),
					sanity = life.sanity,
					money = life.money,
					traits = table.clone(life.traits or {}),
					talent = life.talent,
					pending = life.pending ~= nil,
					form = life.form,
					formName = form and form.name or nil,
					look = table.clone(life.look or {}),
					caps = {},
					renown = life.renown or 0,
					tested = life.tested == true or nil,
				}
				for _, k in sim.coreStats do
					entry.life.caps[k] = sim:statCap(life, k)
				end
				if hunter then
					local L = entry.life
					L.rank = rankOf(life)
					L.class = classOf(life)
					L.level = hlLevel(data)
					pcall(function()
						local P = hunterMod("Progression")
						L.points = math.max(0, P.available(P.clean(data.hlProg), P.classKey(L.class)))
					end)
					L.leveler = life.flags and life.flags.leveler == true or nil
					L.licensed = life.flags and life.flags.licensed == true or nil
					L.home = life.home and life.home.id or nil
					L.difficulty = life.difficulty
					pcall(function()
						local P, Lad, Sub = hunterMod("Progression"), hunterMod("Ladder"), hunterMod("Subclasses")
						local key = P.classKey(L.class)
						L.tier = Lad.stored(data.hlProg, key)
						L.sub = Lad.subclassOf(data.hlProg, key, P, Sub)
						L.monarch = if L.tier >= 3 and L.sub then Sub.byId[L.sub].monarch.id else nil
					end)
					local G = guildsMod()
					local gdef = G and G.guildOf and G.guildOf(life)
					L.guild = gdef and gdef.name or nil
					L.walking = p.Character ~= nil and p.Character:GetAttribute("HunterLive") == true or nil
				else
					entry.life.style = life.style
					entry.life.mastery = life.mastery or 0
					entry.life.lifespan = sim:lifespanOf(life)
				end
			end
			table.insert(out, entry)
		end
		return out
	end

	local function catalogOf()
		if not catalogCache then
			catalogCache = buildCatalog()
		end
		return catalogCache
	end

	-- (v0.18) the catalog goes out when the menu opens; every action after that sends the rest
	local function state(withCatalog: boolean?, who: Player?)
		local world = S.WorldEvents and S.WorldEvents.current()
		local live = {}
		local Ev = S.HunterLive and S.HunterLive.events
		for _, ev in (Ev and Ev.list) or {} do
			table.insert(live, { kind = ev.kind, title = ev.title })
		end
		return {
			players = playersView(),
            gateCount=S.HunterLive and #S.HunterLive.incidents or 0,
            liveCount=S.HunterLive and S.HunterLive.events and #S.HunterLive.events.list or 0,
			catalog = if withCatalog then catalogOf() else nil,
			worldActive = if world then world.id else nil,
			worldName = if world then world.name else nil,
			daily = sim.dailyId,
			codes = if S.Codes then S.Codes.list() else {}, -- (v0.17)
			tools = if Admin.tools and who then Admin.tools.view(who) else nil,
			notSaved = if S.notSaved then S.notSaved() else nil, -- (Studio without DataStores: said under every press)
			hunter = hunter or nil,
			studio = RunService:IsStudio() or nil,
			liveCity = (S.HunterLive ~= nil) or nil,
			liveEvents = live,
			gates = if S.HunterLive and S.HunterLive.incidents then #S.HunterLive.incidents else nil,
		}
	end

	-- pushes a changed life to its player, handling a death
	local function pushLife(targetPlayer: Player, session, report, toast: string?)
		local data = session.profile.Data
		local life = data.life
		local payload = {
			life = if life then sim:view(life) else nil,
			entries = if report then report.entries else nil,
			toast = toast,
			meta = S.metaView(data),
		}
		if life and not life.alive then
			S.recordDeath(session, life)
			payload.lantern = S.lanternFor(data, life.id)
			payload.meta = S.metaView(data)
		end
		S.pushTo(targetPlayer, payload)
	end

	local function filterAnnouncement(player: Player, raw: any): string?
		if type(raw) ~= "string" then
			return nil
		end
		local text = string.sub(string.gsub(raw, "[%c]", " "), 1, 200)
		if #string.gsub(text, "%s", "") == 0 then
			return nil
		end
		local ok, result = pcall(function()
			local filtered = TextService:FilterStringAsync(text, player.UserId, Enum.TextFilterContext.PublicChat)
			return filtered:GetNonChatStringForBroadcastAsync()
		end)
		return if ok and type(result) == "string" then result else nil
	end

	-- whatever the life was in the middle of: an admin's card or fight replaces it
	local function clearBusy(life)
		life.battle = nil
		life.battleWith = nil
		life.duel = nil
		life.pending = nil
	end

	-- ── the whole server ──
	local ops = {}
    local nextDispatch=0
    function ops.dispatch(admin,a)
        local city=S.HunterLive
        if not city then return 'City unavailable.' end
        if game:GetService("RunService"):IsStudio() then
            local ch=admin.Character
            local h=ch and ch:FindFirstChildOfClass("Humanoid")
            local session=S.sessions[admin]
            local life=session and session.profile.Data.life
            if a.id=="inspect" then
                return nil,string.format("%d gates • %d drops • %d players",#city.incidents,#city.crystals.folder:GetChildren(),#Players:GetPlayers())
            end
            if not h or h.Health<=0 or not life then return "Enter the city first." end
            if a.id=="low" or a.id=="heal" then
                h.Health=math.max(1,h.MaxHealth*(if a.id=="low" then .15 else 1))
                return nil,"Test health updated."
            elseif a.id=="chest" or a.id=="hollow" or a.id=="bossChest" then
                local d=city.dungeons.of(admin)
                if not d or d.done then return "Enter an active dungeon first." end
                local pos=ch:GetPivot().Position+ch:GetPivot().LookVector*5
                local chest=city.dungeons.spawnChest(d,pos,pos.Y-3,a.id~="chest",if a.id=="hollow" then "hollow" else nil)
                return nil,"Chest ready. Use the prompt to open it."
            elseif a.id=="supplies" then
                local mat=require((_G.LifeSimTree or game.ReplicatedStorage.LifeSim).Hunter.Forge).mats(life)
                mat.frames=(mat.frames or 0)+20 mat.lenses=(mat.lenses or 0)+20 mat.crystals+=100
                return nil,"Workshop stocked."
            elseif a.id=="case" or a.id=="prism" or a.id=="gold" then
                local pos=ch:GetPivot().Position+ch:GetPivot().LookVector*4
                city.crystals.drop(pos,math.clamp(math.floor(tonumber(a.rank) or 1),1,6),pos.Y-3,ch:GetAttribute("Dungeon"),a.id=="gold",a.id=="case")
                return nil,"Sample placed in front of you."
            end
        end
        if not city.events then return "City is still loading." end
        if os.clock()<nextDispatch then return "Wait before dispatching another encounter." end
        local rank=tonumber(a.rank)
        if not rank or rank%1~=0 or rank<1 or rank>6 then return "Choose a rank." end
        local events={gateStorm=true,crystalRain=true,patrol=true,evacuation=true}
        local bosses={vigil=true,arcflash=true,vesper=true}
        if a.id=="gate" or a.id=="break" or a.id=="red" or a.id=="double" then
            if #city.incidents>=10 then return "Too many active gates." end
            local r=S.handlers.hwAdminSpawn(admin,nil,{rank=rank,kind=a.id,breaks=a.id=="break"})
            if not r.ok then return r.error end
            nextDispatch=os.clock()+5
            return nil,r.toast
        end
        if not events[a.id] and not bosses[a.id] then return "Unknown encounter." end
        local boss=bosses[a.id]
        local ok,ev=pcall(city.events.start,if boss then "worldBoss" else a.id,{rank=rank,boss=if boss then a.id else nil})
        if not ok or not ev then return "Encounter unavailable. Check for an active boss or event." end
        nextDispatch=os.clock()+8
        return nil,"Started "..tostring(ev.title or a.id)
    end

	function ops.world(_admin, a)
		if type(a.id) ~= "string" then
			return "Pick a world event."
		end
		if a.on == false then
			S.WorldEvents.stop()
			return nil, "World event ended."
		end
		if not S.WorldEvents.start(a.id) then
			return "Couldn't start that world event."
		end
		return nil, "World event started."
	end

	function ops.daily(_admin, a)
		if type(a.id) ~= "string" or not S.City.setDaily(a.id) then
			return "Unknown daily event."
		end
		return nil, "Today's event changed."
	end

	-- (v0.17) redeem codes (server/Codes.luau): make one, or take one away
	function ops.codeAdd(admin, a)
		local Codes = S.Codes
		if not Codes then
			return "Codes aren't running."
		end
		if type(a.code) ~= "string" or type(a.grants) ~= "string" then
			return "Type a code and what it gives."
		end
		local grants, why = Codes.parseGrants(a.grants)
		if not grants then
			return why
		end
		local note = if type(a.note) == "string" and a.note ~= "" then string.sub(a.note, 1, 120) else nil
		if note then
			note = filterAnnouncement(admin, note) or nil
		end
		local err = Codes.add(a.code, grants, note, tonumber(a.days), admin.Name)
		if err then
			return err
		end
		return nil, "Code " .. Codes.norm(a.code) .. " is live."
	end

	function ops.codeRemove(_admin, a)
		local Codes = S.Codes
		if not Codes or type(a.code) ~= "string" then
			return "Pick a code."
		end
		local err = Codes.remove(a.code)
		if err then
			return err
		end
		return nil, "Code removed."
	end

	function ops.announce(admin, a)
		local text = filterAnnouncement(admin, a.text)
		if not text then
			return "Type something to announce."
		end
		S.City.news("[ANNOUNCEMENT] " .. text, "admin")
		return nil, "Announced."
	end

	-- (BitLeveling) one of the walked city's own events, now: a Dungeon Break, a world boss...
	function ops.liveEvent(_admin, a)
		local Ev = S.HunterLive and S.HunterLive.events
		if not (Ev and Ev.start) then
			return "The live city isn't running."
		end
		local name = nil
		for _, k in LIVE_KINDS do
			if k.id == a.kind then
				name = k.name
			end
		end
		if not name then
			return "Pick a city event."
		end
		local rank = if tonumber(a.rank) then math.clamp(math.floor(tonumber(a.rank) :: number), 1, 6) else nil
		local ok, ev, inc = pcall(Ev.start, a.kind, { rank = rank })
		if not ok then
			return "It didn't start: " .. tostring(ev)
		end
		if ev == nil and inc == nil then
			return if a.kind == "worldBoss" then "A world boss is already out (or nobody is walking the city)." elseif a.kind == "islandNext" or a.kind == "islandEnd" then "No island arc is running." elseif a.kind == "saltwind" or a.kind == "jeju" or a.kind == "kettlehorn" then "An island already has its arc. End that one first." else "It couldn't start right now."
		end
		if type(ev) == "table" and ev.said then
			return nil, ev.said -- (the Monarch invasion says itself what it did)
		end
		if a.kind == "islandNext" or a.kind == "islandEnd" then
			return nil, tostring(ev.title)
		elseif a.kind == "saltwind" or a.kind == "jeju" or a.kind == "kettlehorn" then
			return nil, name .. ": the island is being built. The boats board in a few seconds; take one from the call, the taxi or the ferry harbor."
		end
		return nil, name .. " started" .. (if rank then " (" .. S.Engine.HunterWorld.rankLetter(rank) .. "-rank)." else ".")
	end

	-- ── the picked player's body in the walked city (BitLeveling) ──
	local cityOps = {}

	local function rootOf(player: Player): (Model?, BasePart?)
		local ch = player.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		return ch, root
	end
	-- a Gate in the city: by the player (the nearest free spot) or in a district
	function cityOps.gateSpawn(_admin, target, _session, a)
		if a.kind == "break" then
			a.breaks = true
		end
		local HL = S.HunterLive
		if not (HL and HL.admin and HL.admin.open) then
			return "The live city isn't running."
		end
		local free = {}
		for _, sd in HL.sites or {} do
			local taken = false
			for _, other in HL.incidents or {} do
				if other.site == sd then
					taken = true
				end
			end
			if not taken then
				table.insert(free, sd)
			end
		end
		local site = nil
		if type(a.where) == "string" and a.where ~= "near" then
			local pool = {}
			for _, sd in free do
				if sd.district == a.where then
					table.insert(pool, sd)
				end
			end
			if #pool == 0 then
				return "No free spot for a Gate there."
			end
			site = pool[math.random(1, #pool)]
		else
			local _, root = rootOf(target)
			if not root then
				return "They aren't walking the city. Pick a district instead."
			end
			local bd = math.huge
			for _, sd in free do
				local d = (sd.pos - root.Position).Magnitude
				if d < bd and d > 30 then
					site, bd = sd, d
				end
			end
		end
		local before = {}
		for _, inc in HL.incidents or {} do
			before[inc] = true
		end
		local res = HL.admin.open({ rank = a.rank, kind = a.kind, breaks = a.breaks == true }, site, "mod menu")
		if not (res and res.ok) then
			return (res and res.error) or "Couldn't open one there."
		end
		-- (a kind of place picked from the menu: DungeonTypes)
		local DT = Content.hunterWorld and Content.hunterWorld.dungeons
		local t = type(a.dungeon) == "string" and DT and DT.byId and DT.byId[a.dungeon]
		if t then
			for _, inc in HL.incidents or {} do
				if not before[inc] then
					inc.dungeon = t.id
					inc.plus = t.plus
					inc.env = t.kind or inc.env
					inc.monster = t.foes or inc.monster
				end
			end
		end
		return nil, res.toast
	end

	-- a good chest at their feet (hold J to open it)
	function cityOps.chestDrop(_admin, target, _session, a)
		local HL = S.HunterLive
		if not (HL and HL.admin and HL.admin.chest) then
			return "The live city isn't running."
		end
		local res = HL.admin.chest(target, tonumber(a.grade) or 3)
		if not (res and res.ok) then
			return (res and res.error) or "No chest."
		end
		return nil, res.toast
	end

	-- the taxi, with no wait: a stop, or home
	function cityOps.teleport(_admin, target, session, a)
		local HL = S.HunterLive
		local Travel, Map = cityMods()
		if not (HL and Travel and Map) then
			return "The live city isn't running."
		end
		local stop = Travel.byId and Travel.byId[tostring(a.to)]
		if not stop then
			return "Pick a stop."
		end
		local ch, root = rootOf(target)
		if not (ch and root) then
			return "They aren't walking the city."
		end
		if ch:GetAttribute("Dungeon") ~= nil then
			return "They're inside a Gate. Clear it or walk out first."
		end
		local home = nil
		if stop.id == "home" then
			local life = session.profile.Data.life
			if life and HL.homes and HL.homes.homeStreet then
				home = HL.homes.homeStreet(life)
			end
			if not home then
				return "They don't have a home yet (City tab: give one)."
			end
		end
		local spot = Travel.spotFor(Map, stop, home)
		if not spot then
			return "The taxi can't get there."
		end
		if HL.homes and HL.homes.isHome and HL.homes.isHome(target) then
			pcall(HL.homes.forget, target)
		end
		ch:PivotTo(CFrame.new(spot + Vector3.new(0, 3.2, 0)))
		root.AssemblyLinearVelocity = Vector3.zero
		return nil, "Sent to " .. stop.name .. "."
	end

	-- a move's effect, on their screen, at their feet: a class's move in a slot (G the ultimate),
	-- of an element, awakened (mastery V's new mode) or not. Nothing is hurt.
	function cityOps.abilityFx(_admin, target, _session, a)
		local HL = S.HunterLive
		local Abilities, Progression = hunterMod("Abilities"), hunterMod("Progression")
		if not (HL and HL.admin and HL.admin.fire and Abilities) then
			return "The live city isn't running."
		end
		local class = if type(a.class) == "string" and table.find(Abilities.CLASSES, a.class) then a.class else "fighter"
		local slot = if type(a.slot) == "string" and table.find(Abilities.SLOTS, a.slot) then a.slot else "R"
		local tier = math.clamp(math.floor(tonumber(a.tier) or 6), 1, 6)
		local element = if type(a.element) == "string" and Abilities.ELEMENTS[a.element] then a.element else nil
		local best, bestScore = nil, -math.huge
		if type(a.id) == "string" then
			best = Abilities.byId and Abilities.byId[a.id]
			if not best then
				return "No move like that."
			end
			slot, tier = best.slot or slot, best.tier or tier
		end
		for _, ab in if best then {} else Abilities.forClass(class) do
			if ab.slot == slot then
				local score = -math.abs((ab.tier or 1) - tier) * 2
				if ab.class == class then
					score += 3
				end
				if element and ab.element == element then
					score += 10
				end
				if score > bestScore then
					best, bestScore = ab, score
				end
			end
		end
		if not best then
			return "No move like that."
		end
		local ab = best
		if a.awakened == true and Progression and Progression.evolved then
			local ok, ev = pcall(Progression.evolved, ab)
			if ok and ev then
				ab = ev
			end
		end
		local ch, root = rootOf(target)
		if not (ch and root) then
			return "They aren't walking the city."
		end
		local function v3t(v: Vector3): { number }
			return { math.floor(v.X * 100 + 0.5) / 100, math.floor(v.Y * 100 + 0.5) / 100, math.floor(v.Z * 100 + 0.5) / 100 }
		end
		local pos = root.Position
		local look = root.CFrame.LookVector
		look = Vector3.new(look.X, 0, look.Z)
		look = if look.Magnitude > 1e-3 then look.Unit else Vector3.new(0, 0, -1)
		local floorY = math.floor((pos.Y - 3) * 100) / 100
		local reach = math.clamp(ab.range or ab.radius or 12, 6, 40)
		local to = pos + look * reach
		local el = element or ab.element
		local msg = {
			fx = "ability", ability = ab.id, element = el, kind = ab.kind, shape = ab.shape, tier = ab.tier, slot = slot,
			player = target.UserId, rank = tier, at = v3t(pos), dir = v3t(look), floor = floorY,
			radius = ab.radius, range = ab.range, duration = ab.duration, awakened = if ab.evolved then true else nil,
			to = v3t(to), targets = { v3t(to) }, hits = 0,
		}
		HL.admin.fire(target, { fx = "abilityCast", ability = ab.id, element = el, tier = ab.tier, slot = slot, player = target.UserId, at = v3t(pos), cast = 0.4, floor = floorY, awakened = msg.awakened })
		task.delay(0.4, function()
			HL.admin.fire(target, msg)
		end)
		return nil, string.format("%s (%s, %s%s).", tostring(ab.name), slot, tostring((Abilities.ELEMENTS[el] or {}).name or el), if msg.awakened then ", awakened" else "")
	end

	-- the rest act on one player's life (who = { player, session, data }: the picked player)
	local lifeOps = {}

	function lifeOps.event(life, a)
		if type(a.id) ~= "string" then
			return nil, "Pick an event."
		end
		if a.force == true then
			clearBusy(life)
		end
		return sim:forceEvent(life, a.id)
	end

	function lifeOps.stat(life, a)
		local value = tonumber(a.value)
		if not value then
			return nil, "Enter a number."
		end
		local report = sim.newReport()
		if table.find(sim.coreStats, a.stat) then
			-- (v0.13) up to the stat's own limit, which can be past 100. (v0.17) Past it, the limit
			-- goes up to meet it.
			value = math.clamp(math.floor(value), 0, 2000)
			if a.stat ~= sim.vital and value > sim:statCap(life, a.stat) then
				life.capBonus = life.capBonus or {}
				life.capBonus[a.stat] = (life.capBonus[a.stat] or 0) + (value - sim:statCap(life, a.stat))
			end
			life.stats[a.stat] = if a.stat == sim.vital then value else math.min(value, sim:statCap(life, a.stat))
		elseif a.stat == "sanity" then
			local sc = Content.stats.sanity
			life.sanity = math.clamp(math.floor(value), sc.min, sc.max)
		elseif a.stat == "money" then
			life.money = math.clamp(math.floor(value), 0, 1e12)
		elseif a.stat == "age" then
			life.age = math.clamp(math.floor(value), 0, 1000) -- (v0.17) lives can go on that long
		elseif a.stat == "renown" then
			-- (v0.12) renown points: grades, perks and announcements follow
			sim:addRenown(life, math.max(0, math.floor(value)) - (life.renown or 0), report)
		else
			return nil, "Unknown stat."
		end
		-- (the stat's name as the game shows it: "willpower" is Mana in BitLeveling)
		local label = tostring(a.stat)
		local def = (Content.stats or {})[a.stat]
		if type(def) == "table" and type(def.name) == "string" then
			label = string.lower(def.name)
		end
		sim:push(life, report, { kind = "system", text = "Something changed. (" .. label .. " set to " .. math.floor(value) .. ")" })
		return report
	end

	-- money on top of what they have (in the game's own unit: BitLeveling's is a million won)
	function lifeOps.money(life, a)
		local n = math.floor(tonumber(a.amount) or 0)
		if n == 0 then
			return nil, "Pick an amount."
		end
		life.money = math.max(0, (life.money or 0) + n)
		local report = sim.newReport()
		local say = S.Engine.Money and S.Engine.Money.say
		local words = if say then say(n) else tostring(n)
		sim:push(life, report, { kind = "system", tone = "good", text = "Money: +" .. words .. ".", deltas = { money = n } })
		return report, nil, "Gave " .. words .. "."
	end

	function lifeOps.heal(life, _a, who)
		local report = sim.newReport()
		life.stats[sim.vital] = math.max(life.stats[sim.vital], sim:maxHealthOf(life))
		life.sanity = math.max(life.sanity, 0)
		life.conditions = {}
		-- (BitLeveling) the body in the walked city too: full Health, back on their feet
		local healedBody = false
		-- (revive) down in a Gate: back on their feet where they fell, at full Health
		local HL = S.HunterLive
		if who and who.player and HL and HL.dungeons and HL.dungeons.reviveBy then
			local okR, up = pcall(HL.dungeons.reviveBy, who.player, "A medic", 1)
			if okR and up == true then
				sim:push(life, report, { kind = "system", tone = "good", text = "You're back on your feet." })
				return report, nil, "Revived in the Gate, at full Health."
			end
		end
		-- (and down in the street or on an island: lifted from where they lie, HunterLive/Downed)
		if who and who.player and HL then
			local okD, up = pcall(function()
				return (require(script.Parent:WaitForChild("HunterLive"):WaitForChild("Downed")) :: any).helped(who.player, "A medic", nil, 1)
			end)
			if okD and up == true then
				sim:push(life, report, { kind = "system", tone = "good", text = "You're back on your feet." })
				return report, nil, "Back on your feet, at full Health."
			end
		end
		local ch = who and who.player and who.player.Character
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		if hum then
			pcall(function()
				hum.Health = hum.MaxHealth
				healedBody = true
			end)
		end
		sim:push(life, report, { kind = "system", tone = "good", text = "You feel whole again." })
		return report, nil, if healedBody then "Healed, body and life." else "Healed."
	end

	function lifeOps.trait(life, a)
		local report = sim.newReport()
		local extra = {}
		if a.on == false then
			sim:removeTrait(life, a.id, extra)
		elseif not sim:addTrait(life, a.id, extra) then
			return nil, "Unknown trait, or they have it."
		end
		for _, e in extra do
			sim:push(life, report, e)
		end
		return report
	end

	-- what they are (BitLeveling: Unawakened, or a Hunter of a rank)
	function lifeOps.form(life, a)
		local def = type(a.id) == "string" and Content.forms and Content.forms[a.id]
		if not def or def.terminal then
			return nil, "Pick a form."
		end
		if life.form == a.id then
			return nil, "They already are."
		end
		local report = sim.newReport()
		local extra = {}
		sim:setForm(life, a.id, extra)
		for _, e in extra do
			sim:push(life, report, e)
		end
		return report
	end

	-- swap the life's talent (any rarity)
	function lifeOps.talent(life, a)
		local def = type(a.id) == "string" and Content.traits and Content.traits[a.id]
		if not def or not def.talent then
			return nil, "Pick a talent."
		end
		local report = sim.newReport()
		local extra = {}
		if life.talent and life.talent ~= a.id then
			sim:removeTrait(life, life.talent, extra)
		end
		sim:addTrait(life, a.id, extra)
		life.talent = a.id
		life.talentWake = nil -- a talent set from the mod menu is awake at once
		table.insert(extra, { kind = "system", tone = "strange", text = "Talent: " .. def.name .. "." })
		for _, e in extra do
			sim:push(life, report, e)
		end
		return report
	end

	function lifeOps.gear(life, a)
		local report = sim.newReport()
		local extra = {}
		if not (Content.gear and Content.gear[a.id]) then
			return nil, "Unknown gear."
		end
		sim:giveGear(life, a.id, extra)
		for _, e in extra do
			sim:push(life, report, e)
		end
		return report, nil, "Gave " .. tostring(Content.gear[a.id].name) .. "."
	end

	-- (BitLeveling) a weapon by its grade (1..6, E..S): of the class asked for, else the life's
	-- own class when it has one; three stars (or the stars asked for), Shiny when asked
	function lifeOps.weapon(life, a)
		local HW = S.Engine.HunterWorld
		local Weapons = HW and HW.weapons and HW.weapons()
		if not Weapons then
			return nil, "This game has no weapons."
		end
		local grade = math.clamp(math.floor(tonumber(a.grade) or 1), 1, 6)
		local stars = math.clamp(math.floor(tonumber(a.stars) or 3), 1, 5)
		local cls = if type(a.class) == "string" and table.find(Weapons.CLASSES, a.class) then a.class else nil
		if not cls then
			for _, id in Weapons.CLASSES do
				if life.flags and life.flags["class_" .. id] then
					cls = id
				end
			end
		end
		local pool, any = {}, {}
		for _, w in Weapons.list do
			local id = Weapons.gearId(w.id, stars, a.shiny == true)
			if w.grade == grade and Content.gear and Content.gear[id] then
				table.insert(any, w)
				if not cls or Weapons.classOf(w.id) == cls then
					table.insert(pool, w)
				end
			end
		end
		if #pool == 0 then
			pool = any
		end
		if #pool == 0 then
			return nil, "No weapon of that grade."
		end
		local w = pool[math.random(1, #pool)]
		local id = Weapons.gearId(w.id, stars, a.shiny == true)
		local report = sim.newReport()
		local extra = {}
		sim:giveGear(life, id, extra)
		local label = Weapons.label(w.id, stars, a.shiny == true)
		sim:push(life, report, { kind = "system", tone = "good", text = "LOOT: " .. label .. "." })
		for _, e in extra do
			sim:push(life, report, e)
		end
		return report, nil, "Gave " .. label .. "."
	end

	-- (BitLeveling) a weapon by its name (its base id), with the stars and the shine asked for
	function lifeOps.weaponNamed(life, a)
		local HW = S.Engine.HunterWorld
		local Weapons = HW and HW.weapons and HW.weapons()
		if not (Weapons and type(a.base) == "string" and Weapons.byId[a.base]) then
			return nil, "Pick a weapon."
		end
		local stars = math.clamp(math.floor(tonumber(a.stars) or 3), 1, 5)
		local id = Weapons.gearId(a.base, stars, a.shiny == true)
		if not (Content.gear and Content.gear[id]) then
			return nil, "That weapon doesn't come like that."
		end
		local report = sim.newReport()
		local extra = {}
		sim:giveGear(life, id, extra)
		local label = Weapons.label(a.base, stars, a.shiny == true)
		sim:push(life, report, { kind = "system", tone = "good", text = "LOOT: " .. label .. "." })
		for _, e in extra do
			sim:push(life, report, e)
		end
		return report, nil, "Gave " .. label .. "."
	end

	-- (BitLeveling) a good chest of a grade, opened for them: money, a weapon of two stars or more,
	-- the Forge's spoils (Engine/HunterWorld.chestResult)
	function lifeOps.chest(life, a, who)
		local HW = S.Engine.HunterWorld
		if not (HW and HW.chestResult and Content.hunterWorld) then
			return nil, "This game has no chests."
		end
		local report, had = sim.newReport(), S.opened and S.opened.have(life)
		local result = HW.chestResult(tonumber(a.grade) or 3)
		sim:applyResult(life, result, report)
		if had and who and who.player then
			S.opened.tell(who.player, life, had, { title = "CHEST OPENED", rank = tonumber(a.grade) or 3, report = report })
			report.told = true -- (theirs is the pop-up: no line beside it)
		end
		local label = HW.lootLabel(report)
		return report, nil, string.format("Chest: %s%s.", S.Engine.Money.say(result.money), if label then ", " .. label else "")
	end

	function lifeOps.condition(life, a)
		local report = sim.newReport()
		local extra = {}
		if a.on == false then
			sim:cureCondition(life, a.id, extra)
		elseif Content.conditions and Content.conditions[a.id] then
			sim:addCondition(life, a.id, extra)
		else
			return nil, "Unknown condition."
		end
		for _, e in extra do
			sim:push(life, report, e)
		end
		return report
	end

	-- ── (v0.17) character customization: any part of the look ──
	function lifeOps.look(life, a)
		local report = sim.newReport()
		life.look = life.look or {}
		if a.random then
			local Avatar = S.Engine.Avatar
			life.look = Avatar.randomLook(Content, function(n)
				return math.random(1, n)
			end)
		else
			local cat = type(a.category) == "string" and Content.cosmetics and Content.cosmetics[a.category]
			if not cat or a.category == "frame" then
				return nil, "Pick a part of the look."
			end
			local found = nil
			for _, o in cat.options do
				if o.id == a.id then
					found = o
				end
			end
			if not found then
				return nil, "Pick an option."
			end
			life.look[a.category] = found.id
		end
		sim:push(life, report, { kind = "system", text = "You look different. (" .. tostring(a.category or "everything") .. ")" })
		return report
	end

	-- every limit, or one, raised
	function lifeOps.limitBreak(life, a)
		local n = math.clamp(math.floor(tonumber(a.amount) or 0), -1000, 1000)
		if n == 0 then
			return nil, "Enter an amount."
		end
		local key = if type(a.stat) == "string" and a.stat ~= "" then a.stat else "all"
		if key ~= "all" and not table.find(sim.coreStats, key) then
			return nil, "Unknown stat."
		end
		life.capBonus = life.capBonus or {}
		life.capBonus[key] = (life.capBonus[key] or 0) + n
		local report = sim.newReport()
		sim:push(life, report, { kind = "system", tone = "good", text = string.format("A limit moved: %s %+d.", key, n) })
		return report
	end

	-- every stat at a value (the limits rise to meet it), Health to its maximum
	function lifeOps.maxStats(life, a)
		local report = sim.newReport()
		local target = math.clamp(math.floor(tonumber(a.value) or 0), 0, 2000)
		life.capBonus = life.capBonus or {}
		for _, k in sim.coreStats do
			if k ~= sim.vital then
				local want = if target > 0 then target else sim:statCap(life, k)
				if want > sim:statCap(life, k) then
					life.capBonus[k] = (life.capBonus[k] or 0) + (want - sim:statCap(life, k))
				end
				life.stats[k] = math.min(want, sim:statCap(life, k))
			end
		end
		life.stats[sim.vital] = sim:maxHealthOf(life)
		sim:push(life, report, { kind = "system", tone = "good", text = "Every stat set to " .. (if target > 0 then tostring(target) else "its limit") .. "." })
		return report
	end

	function lifeOps.flag(life, a)
		if type(a.id) ~= "string" or #a.id > 48 or not string.match(a.id, "^[%w_]+$") then
			return nil, "Type a flag."
		end
		life.flags[a.id] = if a.on == false then nil else true
		local report = sim.newReport()
		sim:push(life, report, { kind = "system", text = "Flag " .. a.id .. (if a.on == false then " cleared." else " set.") })
		return report
	end

	function lifeOps.kill(life)
		local report = sim.newReport()
		sim:kill(life, report, "Taken by something nobody saw coming", true)
		return report
	end

	-- ── (BitLeveling) the Hunter ──
	if hunter then
		local HW = S.Engine.HunterWorld

		-- the player's Hunter record (profile.Data.hlProg): changed, then worked out again and sent
		local function editProg(who, fn): (boolean, string?)
			local Progression = hunterMod("Progression")
			if not Progression then
				return false, "No Hunter record in this game."
			end
			local data = who.session.profile.Data
			local st = Progression.clean(data.hlProg)
			local err = fn(st, Progression)
			if err then
				return false, err
			end
			data.hlProg = Progression.clean(st)
			local P = S.HunterLive and S.HunterLive.progress
			if P and P.refresh then
				pcall(P.refresh, who.player, who.session)
			end
			return true, nil
		end
		local function setClass(life, id: string)
			for _, c in hunterMod("Abilities") and hunterMod("Abilities").CLASSES or {} do
				life.flags["class_" .. c] = nil
			end
			life.flags["class_" .. id] = true
			HW.state(life).class = id
		end

		-- a rank (1 E .. 6 S): awakened, ranked, licensed; a class if they had none
		function lifeOps.rank(life, a, who)
			local r = math.clamp(math.floor(tonumber(a.rank) or 0), 0, 6)
			local report = sim.newReport()
			local extra = {}
			if r == 0 then
				sim:setForm(life, "human", extra)
				for _, k in { "awakened", "licensed", "aw_done", "rank_day", "unregistered", "leveler" } do
					life.flags[k] = nil
				end
			else
				sim:setForm(life, RANK_IDS[r], extra)
				life.flags.awakened = true
				life.flags.aw_done = true
				life.flags.rank_day = true
				life.flags.licensed = true
				life.flags.unregistered = nil
				if not classOf(life) then
					setClass(life, "fighter")
				end
			end
			for _, e in extra do
				sim:push(life, report, e)
			end
			editProg(who, function() end)
			return report, nil, if r == 0 then "Unawakened now." else HW.rankLetter(r) .. "-rank Hunter now."
		end

		function lifeOps.class(life, a, who)
			local Abilities = hunterMod("Abilities")
			if type(a.id) ~= "string" or not (Abilities and table.find(Abilities.CLASSES, a.id)) then
				return nil, "Pick a class."
			end
			setClass(life, a.id)
			local name = (Content.affinities and Content.affinities[a.id] and Content.affinities[a.id].name) or a.id
			local report = sim.newReport()
			sim:push(life, report, { kind = "system", tone = "strange", text = "Class: " .. name .. "." })
			editProg(who, function() end)
			return report, nil, "Class: " .. name .. "."
		end

		-- Hunter Level (1 .. 1,000)
		function lifeOps.level(life, a, who)
			local Progression = hunterMod("Progression")
			local level = math.clamp(math.floor(tonumber(a.level) or 1), 1, (Progression and Progression.MAX_LEVEL) or 1000)
			local ok, err = editProg(who, function(st, P)
				st.xp = P.totalFor(level)
			end)
			if not ok then
				return nil, err
			end
			local report = sim.newReport()
			sim:push(life, report, { kind = "system", tone = "good", text = "Hunter Level " .. level .. "." })
			return report, nil, "Hunter Level " .. level .. "."
		end

		-- skill points to spend on stars, on top of what the level gives: so many more (less than 0
		-- takes given ones back), `every`: as many as the whole sky still needs
		function lifeOps.points(life, a, who)
			local amount = tonumber(a.amount) or 0
			if amount ~= amount then
				amount = 0
			end
			amount = math.clamp(math.floor(amount), -100000, 100000)
			local free, gave = 0, 0
			local function count(n: number): string
				local t = tostring(math.floor(n))
				return if #t > 3 then string.sub(t, 1, -4) .. "," .. string.sub(t, -3) else t
			end
			local ok, err = editProg(who, function(st, P)
				local key = P.classKey(classOf(life))
				if a.every == true then
					amount = P.lacking(st, key)
				end
				local had = tonumber(st.gift) or 0
				P.give(st, key, amount)
				gave = (tonumber(st.gift) or 0) - had
				P.fit(st, key)
				free = math.max(0, P.available(st, key))
			end)
			if not ok then
				return nil, err
			end
			local text = if gave > 0 then string.format("+%s skill point%s.", count(gave), if gave == 1 then "" else "s")
				elseif gave < 0 then string.format("%s skill points taken back.", count(-gave))
				elseif a.every == true then "Already enough skill points for every star."
				else "No skill points given."
			local report = sim.newReport()
			sim:push(life, report, { kind = "system", tone = "good", text = text })
			return report, nil, string.format("%s %s to spend now.", text, count(free))
		end

		-- every move of their class at a mastery rank (V awakens it, X is the last)
		function lifeOps.mastery(life, a, who)
			local Abilities = hunterMod("Abilities")
			local class = classOf(life)
			if not (class and Abilities) then
				return nil, "Give them a class first."
			end
			local n = 0
			local rank = 1
			local ok, err = editProg(who, function(st, P)
				local M = P.MASTERY
				rank = math.clamp(math.floor(tonumber(a.rank) or M.awaken), 1, M.ranks)
				for _, ab in Abilities.forClass(class) do
					st.mastery[ab.id] = if rank <= 1 then nil else M.need[rank]
					n += 1
				end
			end)
			if not ok then
				return nil, err
			end
			local Progression = hunterMod("Progression")
			local letter = Progression.MASTERY.letters[rank] or tostring(rank)
			local report = sim.newReport()
			sim:push(life, report, { kind = "system", tone = "good", text = string.format("Every move at mastery %s%s.", letter, if rank >= Progression.MASTERY.awaken then " (awakened)" else "") })
			return report, nil, string.format("%d moves at mastery %s.", n, letter)
		end

		-- the ascendant stars (the general sky and their class's): every star at a rank (0 .. 10)
		function lifeOps.stars(life, a, who)
			local class = classOf(life)
			local n = 0
			local ranks = 0
			local ok, err = editProg(who, function(st, P)
				ranks = math.clamp(math.floor(tonumber(a.ranks) or P.ASC_RANKS), 0, P.ASC_RANKS)
				for _, tree in { "general", class or "" } do
					for _, id in P.ASC_ORDER[tree] or {} do
						st.asc[id] = if ranks > 0 then ranks else nil
						n += 1
					end
				end
				-- (paid for: a sky that costs more than the points gives its newest stars back)
				local key = P.classKey(class)
				local short = -P.available(st, key)
				if short > 0 then
					P.give(st, key, short)
				end
			end)
			if not ok then
				return nil, err
			end
			local report = sim.newReport()
			sim:push(life, report, { kind = "system", tone = "good", text = string.format("Ascendant stars at rank %d.", ranks) })
			return report, nil, string.format("%d ascendant stars at rank %d.", n, ranks)
		end

		-- every limit up to 999 (an S-rank's limit break, for anyone), stats where they are
		function lifeOps.limit999(life)
			life.capBonus = life.capBonus or {}
			local Body = S.Engine.Body
			for _, k in sim.coreStats do
				if k ~= sim.vital then
					local normal = if Body and Body.normalCap then Body.normalCap(sim, life, k) else sim:statCap(life, k)
					if normal < 999 then
						life.capBonus[k] = (life.capBonus[k] or 0) + (999 - normal)
					end
				end
			end
			life.flags.limit_broken = true
			local report = sim.newReport()
			sim:push(life, report, { kind = "system", tone = "good", text = "LIMIT BREAK. Every stat can grow to 999 now." })
			return report, nil, "Limits at 999."
		end

		-- the Leveler: no ceiling on the Hunter Level (an Unawakened life is ranked E first)
		function lifeOps.leveler(life, a, who)
			local report = sim.newReport()
			if a.on == false then
				life.flags.leveler = nil
				sim:push(life, report, { kind = "system", text = "Not the Leveler any more." })
				editProg(who, function() end)
				return report, nil, "Not the Leveler."
			end
			if rankOf(life) == 0 then
				local extra = {}
				sim:setForm(life, RANK_IDS[1], extra)
				life.flags.awakened, life.flags.aw_done, life.flags.rank_day = true, true, true
				if not classOf(life) then
					setClass(life, "fighter")
				end
				for _, e in extra do
					sim:push(life, report, e)
				end
			end
			life.flags.leveler = true
			sim:push(life, report, { kind = "system", tone = "strange", text = "THE LEVELER. Your Hunter Level has no ceiling." })
			editProg(who, function() end)
			return report, nil, "They're the Leveler now."
		end

		-- RANK DAY again, now: the orb reads the rank asked for (or the Leveler); the class is the
		-- life's lean, as on the real day. The card comes up at once.
		function lifeOps.rankDay(life, a, who)
			local hcfg = HW.config(Content)
			local aw = hcfg and hcfg.awakening
			local rd = aw and aw.rankDay
			if not rd then
				return nil, "No Rank Day in this game."
			end
			if life.age < (rd.age or 12) then
				return nil, "Rank Day is at " .. tostring(rd.age or 12) .. ". Set their age first."
			end
			clearBusy(life)
			local want = math.clamp(math.floor(tonumber(a.rank) or 1), 1, 6)
			life.form = "human"
			for _, k in { "aw_done", "rank_day", "awakened", "licensed", "leveler", "unregistered", "rd_licence_offered" } do
				life.flags[k] = nil
			end
			for k in table.clone(life.flags) do
				if string.match(k, "^class_") or string.match(k, "^hw_on_aw_") then
					life.flags[k] = nil
				end
			end
			local gw = HW.state(life)
			gw.class = nil
			gw.rankDay = nil
			local c2 = table.clone(hcfg)
			c2.awakening = table.clone(aw)
			local rd2 = table.clone(rd)
			rd2.leveler = if a.leveler == true then 1 else 0
			rd2.fromYear = -1e9
			local w = { 0, 0, 0, 0, 0, 0 }
			w[want] = 1
			rd2.weights = w
			c2.awakening.rankDay = rd2
			local q0 = #life.queue
			HW.awakening(sim, life, c2)
			local id = nil
			for i = #life.queue, q0 + 1, -1 do
				local q = life.queue[i]
				if type(q) == "string" and (string.match(q, "^aw_rankday_") or q == (rd.levelerCard or "aw_leveler")) then
					id = q
					table.remove(life.queue, i)
				end
			end
			if not id then
				return nil, "Rank Day didn't happen."
			end
			editProg(who, function() end)
			local report, err = sim:forceEvent(life, id)
			if not report then
				return nil, err
			end
			local got = gw.rankDay and gw.rankDay.rank
			local said = if a.leveler == true then "Rank Day: the Leveler." else "Rank Day: " .. HW.rankLetter(got or want) .. "-rank."
			if got and got < want then
				said ..= " (Capped: no S-rank here before Gate Year 10.)"
			end
			return report, nil, said
		end

		-- LICENCE DAY: the Association's letter, now (a ranked life, twelve or more): the licence is
		-- taken away, and the card asks again (GET MY LICENCE is on the life screen too)
		function lifeOps.licenceDay(life)
			if rankOf(life) == 0 then
				return nil, "Rank them first."
			end
			if life.age < 12 then
				return nil, "The license comes at 12. Set their age first."
			end
			clearBusy(life)
			life.flags.rank_day = true
			life.flags.unregistered = true
			life.flags.licensed = nil
			life.flags.rd_licence_offered = true
			return sim:forceEvent(life, "rd_licence")
		end

		-- a Gate in front of the life, as a card: a raid, a Red Gate, a Double Dungeon, a break or a
		-- Gate in the street, of a rank (and a kind of place); GO IN walks into it
		function lifeOps.gateCard(life, a)
			local situation = if type(a.situation) == "string" and GATE_CARDS[a.situation] then a.situation else "raid"
			local rank = math.clamp(math.floor(tonumber(a.rank) or 3), 1, 6)
			clearBusy(life)
			local hcfg = HW.config(Content)
			local _, mode = HW.modeOf(sim, life)
			local d = sim:districtDef(life)
			local kind = if situation == "red" or situation == "double" then situation else nil
			-- (a Red Gate reads a rank under what it is, a Double Dungeon reads its outer dungeon)
			local inc = HW.spawn(life, {
				cfg = hcfg, mode = mode, year = life.year, district = d, districtId = life.district,
				rank = if kind == "red" then math.max(1, rank - 1) elseif kind == "double" then math.max(1, rank - 3) else rank,
				kind = kind, place = if situation == "city" or situation == "break" then "street" else nil,
			})
			inc.city = d.city or d.name or inc.city
			if situation == "break" then
				inc.broke, inc.broken, inc.outcome, inc.casualties = true, true, "break_contained", 3
			end
			local DT = Content.hunterWorld.dungeons
			local t = type(a.dungeon) == "string" and DT and DT.byId and DT.byId[a.dungeon]
			if t then
				inc.dungeon = t.id
				inc.plus = t.plus
				inc.env = t.kind or inc.env
				inc.monster = t.foes or inc.monster
			end
			local L = HW.rankLetter(if situation == "break" or kind then inc.rank else inc.readRank)
			local prank = HW.playerRank(sim, life)
			local id = nil
			for _, cand in { "hw_" .. situation .. "_" .. L .. (if prank > 0 then "_h" else ""), "hw_" .. situation .. "_" .. L, "hw_" .. situation .. "_" .. L .. "_c" } do
				if sim.eventsById[cand] then
					id = cand
					break
				end
			end
			if not id then
				return nil, "No card for that Gate."
			end
			-- (what the life was about to be told waits: the Gate asked for comes first)
			local waiting = life.queue or {}
			life.queue = {}
			HW.queueCard(sim, life, id, inc, if prank > 0 then "hunter" else "civilian")
			for _, q in waiting do
				table.insert(life.queue, q)
			end
			local report = sim.newReport()
			sim:advance(life, report, true)
			local words = { raid = "a Gate raid", red = "a Red Gate", double = "a Double Dungeon", ["break"] = "a Dungeon Break", city = "a Gate in the street" }
			return report, nil, string.format("%s-rank: %s%s.", L, words[situation], if t then " (" .. t.name .. ")" else "")
		end

		-- the two world arcs, now: Saltwind Island, the Old Crowns. The first part comes at once,
		-- the rest a year apart (Games/BitLeveling/WorldStory)
		function lifeOps.arc(life, a)
			local api = Content.worldStory
			if not (api and api.state and api.ISLE and api.CROWNS) then
				return nil, "No world arcs in this game."
			end
			local arc = if a.id == "crown" then "crown" else "isle"
			local stages = if arc == "crown" then api.CROWNS else api.ISLE
			local ws = api.state(life)
			ws.dealt = true
			local y = life.year or 0
			ws[arc .. "Y"] = y
			ws[arc] = { n = 1, due = y + 1, at = y }
			if arc == "isle" then
				ws.isleAt = y
			end
			local id = stages[1](life)
			if not id then
				return nil, "The arc can't start for this life."
			end
			clearBusy(life)
			local report, err = sim:forceEvent(life, id)
			if not report then
				return nil, err
			end
			return report, nil, (if arc == "crown" then "The Old Crowns" else "Saltwind Island") .. " begins."
		end

		-- a title from the Hunter record (or every one), worn
		function lifeOps.title(life, a, who)
			local name = nil
			local count = 0
			local ok, err = editProg(who, function(st, P)
				if a.id == "all" then
					for _, t in P.TITLES do
						st.titles[t.id] = st.titles[t.id] or os.time()
						count += 1
					end
					return nil
				end
				local t = type(a.id) == "string" and P.titleById[a.id]
				if not t then
					return "Pick a title."
				end
				st.titles[t.id] = st.titles[t.id] or os.time()
				st.title = t.id
				name = t.name
				return nil
			end)
			if not ok then
				return nil, err
			end
			local report = sim.newReport()
			sim:push(life, report, { kind = "system", tone = "good", text = if name then "Title: " .. name .. "." else "Every title earned." })
			return report, nil, if name then "Title: " .. name .. "." else count .. " titles earned."
		end

		-- a home of a tier (moving out of the old one)
		function lifeOps.home(life, a)
			if type(a.id) ~= "string" or not (Content.homes and Content.homes[a.id]) then
				return nil, "Pick a home."
			end
			local report = sim.newReport()
			local extra = {}
			sim:moveIntoHome(life, a.id, extra)
			for _, e in extra do
				sim:push(life, report, e)
			end
			return report, nil, "Home: " .. tostring(Content.homes[a.id].name) .. "."
		end

		-- a ride (a bike to a helicopter)
		function lifeOps.ride(life, a)
			local def = type(a.id) == "string" and Content.gear and Content.gear[a.id]
			if not (def and def.slot == "ride") then
				return nil, "Pick a ride."
			end
			return lifeOps.gear(life, a)
		end

		-- a guild: join one, leave, or found their own (the Association's form comes up)
		function lifeOps.guild(life, a)
			local G = guildsMod()
			if not G then
				return nil, "No guilds in this game."
			end
			local report = sim.newReport()
			local extra = {}
			if a.leave == true then
				if not (G.guildOf and G.guildOf(life)) then
					return nil, "They aren't in a guild."
				end
				G.leave(sim, life, extra, "You left your guild.")
				for _, e in extra do
					sim:push(life, report, e)
				end
				return report, nil, "Left the guild."
			end
			if a.found == true then
				if rankOf(life) == 0 then
					return nil, "Rank them first."
				end
				life.flags.licensed = true
				if life.age < 20 then
					life.age = 20
				end
				clearBusy(life)
				return sim:forceEvent(life, "sg_guild_found")
			end
			local def = type(a.id) == "string" and G.byId[a.id]
			if not def then
				return nil, "Pick a guild."
			end
			if rankOf(life) == 0 then
				return nil, "Rank them first."
			end
			life.flags.licensed = true
			G.join(sim, life, def.id, extra, "admin")
			for _, e in extra do
				sim:push(life, report, e)
			end
			return report, nil, "Joined " .. def.name .. "."
		end
	else
		-- ── (the other packs) their styles, careers, standing, offices, lifespans, bosses ──
		function lifeOps.style(life, a)
			local report = sim.newReport()
			local extra = {}
			sim:setStyle(life, a.id, extra)
			if a.mastery ~= nil and tonumber(a.mastery) then
				life.mastery = math.clamp(math.floor(tonumber(a.mastery) :: number), 0, Content.maxMastery or 5)
				table.insert(extra, { kind = "system", text = "Mastery set to " .. life.mastery .. "." })
			end
			for _, e in extra do
				sim:push(life, report, e)
			end
			return report
		end

		function lifeOps.office(life)
			return sim:foundOffice(life)
		end

		function lifeOps.rep(life, a)
			local value = tonumber(a.value)
			if type(a.id) ~= "string" or not (Content.reputation and Content.reputation[a.id]) or not value then
				return nil, "Pick a faction and a value."
			end
			life.rep = life.rep or {}
			life.rep[a.id] = math.clamp(math.floor(value), -100, 100)
			local report = sim.newReport()
			sim:push(life, report, { kind = "system", text = "Standing with " .. (Content.reputation[a.id].name or a.id) .. ": " .. life.rep[a.id] .. "." })
			return report
		end

		function lifeOps.career(life, a)
			if type(a.id) ~= "string" or not (Content.careers and Content.careers[a.id]) then
				return nil, "Pick a career."
			end
			local report = sim.newReport()
			local extra = {}
			sim:setCareer(life, a.id, extra)
			local rank = tonumber(a.rank)
			if rank and life.career then
				life.career.rank = math.max(0, math.floor(rank))
			end
			for _, e in extra do
				sim:push(life, report, e)
			end
			return report
		end

		function lifeOps.lifespan(life, a)
			local n = math.floor(tonumber(a.amount) or 0)
			if n == 0 then
				return nil, "Enter a number of years."
			end
			life.lifespanBonus = (life.lifespanBonus or 0) + n
			local report = sim.newReport()
			sim:push(life, report, { kind = "system", tone = "good", text = string.format("Lifespan %+d years (now about %d).", n, sim:lifespanOf(life)) })
			return report
		end
	end

	-- a boss battle in turns (the packs that fight in turns; a test's quick fight)
	function lifeOps.battle(life, a)
		local Battle = S.Engine.Battle
		if type(a.id) ~= "string" or not Battle.def(sim, a.id) then
			return nil, "Pick a boss."
		end
		if life.run then
			return nil, "They're on an expedition."
		end
		clearBusy(life)
		Battle.begin(sim, life, a.id, { title = Battle.def(sim, a.id).name })
		local report = sim.newReport()
		report.battle = true
		return report
	end

	-- account-level gifts (no life needed)
	local dataOps = {}

	function dataOps.rolls(data, a)
		data.rolls = math.max(0, (data.rolls or 0) + math.clamp(math.floor(tonumber(a.amount) or 0), -10000, 10000))
		return "Rolls: " .. data.rolls .. "."
	end

	function dataOps.glow(data, a)
		data.glow = math.max(0, (data.glow or 0) + math.clamp(math.floor(tonumber(a.amount) or 0), -10000, 10000))
		return ((Content.meta and Content.meta.glowName) or "Glow") .. ": " .. data.glow .. "."
	end

	function dataOps.lunacy(data, a)
		data.lunacy = math.max(0, (data.lunacy or 0) + math.clamp(math.floor(tonumber(a.amount) or 0), -10000, 10000))
		return ((Content.meta and Content.meta.premiumName) or "Lunacy") .. ": " .. data.lunacy .. "."
	end

	function dataOps.unlockAll(data)
		data.cosmetics = data.cosmetics or {}
		for _, catId in { "skin", "hair", "hairColor", "outfit", "mark", "frame", "accessory", "eyes", "body", "weapon" } do
			local cat = Content.cosmetics and Content.cosmetics[catId]
			for _, o in (cat and cat.options) or {} do
				data.cosmetics[catId .. ":" .. o.id] = true
			end
		end
		-- (BitLeveling) the R6 wardrobe: every part, every accessory, every class's rank sets
		local Unlocks, Looks, Accessories = hunterMod("Unlocks"), hunterMod("Looks"), hunterMod("Accessories")
		if hunter and Unlocks and Looks then
			pcall(function()
				for f, listName in Looks.FIELDS or {} do
					local list = Looks[listName]
					for _, d in (if type(list) == "table" then list else {}) do
						data.cosmetics[Unlocks.key(f, d.id)] = true
					end
				end
				for _, d in (Accessories and Accessories.list) or {} do
					data.cosmetics[Unlocks.accKey(d.id)] = true
				end
				for _, s in Looks.GEAR_SETS or {} do
					data.cosmetics[Unlocks.setKey(s.cls, s.rank)] = true
				end
				for _, cls in Looks.CLASSES do
					for _, m in Looks.crownSets(cls.id) do
						data.cosmetics[Unlocks.crownKey(m.id)] = true
					end
				end
			end)
		end
		for _, o in Content.origins or {} do
			data.unlocked[o.id] = true
		end
		for _, m in Content.modes or {} do
			data.unlocked["mode:" .. m.id] = true
		end
		return "Everything unlocked."
	end

	Admin.ops, Admin.lifeOps, Admin.cityOps, Admin.dataOps = ops, lifeOps, cityOps, dataOps

	-- the newer tools (server/AdminTools): "put my life back", and what the menu tests with
	local tools = Tools.install({
		S = S, sim = sim, Content = Content, Admin = Admin, hunterMod = hunterMod, cityMods = cityMods, pushLife = pushLife,
		rootOf = rootOf, classOf = classOf, rankOf = rankOf, clearBusy = clearBusy,
	})
	Admin.tools = tools
	local toolOps = tools.ops

	local limiter = Guard.limiter()
	pcall(function()
		Players.PlayerRemoving:Connect(function(p)
			limiter.forget(p.UserId)
		end)
	end)

	function handlers.adminState(player, _session, payload)
		if not isAdmin(player) then
			return { ok = false, error = "Not allowed." }
		end
		if not limiter.take(player.UserId) then
			return { ok = false, error = "Slow down a little." }
		end
		-- (the names are sent once: a menu that has them asks for the rest only)
		return { ok = true, admin = state(not (type(payload) == "table" and payload.known == true), player) }
	end

	function handlers.admin(player, _session, payload)
		if not isAdmin(player) then
			return { ok = false, error = "Not allowed." }
		end
		payload = Guard.clean(payload)
		if not payload then
			return { ok = false, error = "Bad request." }
		end
		if not limiter.take(player.UserId) then
			return { ok = false, error = "Slow down a little." }
		end
		local op = payload.op
		local wide = ops[op]
		local fn = toolOps[op] or dataOps[op] or cityOps[op] or lifeOps[op]
		if not (wide or fn) then
			return { ok = false, error = "Unknown action." }
		end
		local target, session, data = nil, nil, nil
		if tools.own[op] then
			payload.target = nil -- (these only ever touch the one who pressed)
		end
		if not wide then
			target = if payload.target == nil then player elseif type(payload.target) == "number" then Players:GetPlayerByUserId(payload.target) else nil
			session = target and S.sessions[target]
			if not session then
				return { ok = false, error = "Pick a player who's in the server." }
			end
			data = session.profile.Data
		end
		local ask = Guard.ask(op, payload, if target and target ~= player then target.DisplayName or target.Name else nil)
		if ask then
			return { ok = false, ask = ask, error = ask .. " Press again to do it." }
		end
		print(string.format("[LifeSim admin] %s (%d): %s %s", player.Name, player.UserId, op, tostring(payload.id or payload.stat or payload.kind or payload.target or "")))
		local hadCard = data and data.life and data.life.pending
		-- (an action that breaks says so on the menu, and never half-answers)
		local okRun, res = xpcall(function()
			if wide then
				local err, toast = wide(player, payload)
				return if err then { ok = false, error = err } else { ok = true, toast = toast }
			elseif toolOps[op] then
				local who = { admin = player, target = target, session = session, data = data }
				if tools.tests[op] then
					-- (a test: their life is kept safe first, and marked so no board counts it)
					local life = data.life
					if not life or not life.alive then
						return { ok = false, error = "Start a life first." }
					end
					tools.snap.take(target, data)
					life.tested = true
				end
				local err, toast, more = fn(who, payload)
				return if err then { ok = false, error = err } else { ok = true, toast = toast, data = more }
			elseif dataOps[op] then
				tools.snap.take(target, data)
				local toast = tools.counted(target, data, op, function()
					return fn(data, payload)
				end)
				S.pushTo(target, { meta = S.metaView(data), toast = "An admin sent you something." })
				return { ok = true, toast = toast }
			elseif cityOps[op] then
				if op == "chestDrop" and data.life then
					data.life.tested = true
				end
				local err, toast = fn(player, target, session, payload)
				if err then
					return { ok = false, error = err }
				end
				if target ~= player and toast then
					S.pushTo(target, { toast = toast })
				end
				return { ok = true, toast = toast }
			end
			local life = data.life
			if not life or not life.alive then
				return { ok = false, error = "They aren't living a life right now." }
			end
			if op ~= "heal" then
				tools.snap.take(target, data)
				life.tested = true
			end
			local report, err, said = fn(life, payload, { player = target, session = session, data = data })
			if not report then
				return { ok = false, error = err or "That didn't work." }
			end
			local told = report.told == true
			report.told = nil
			if told and target == player then
				said = nil
			end
			pushLife(target, session, report, if told then nil else said or (if Content.hunterWorld then "Something in the world shifted around you." else "Something shifted around you."))
			return { ok = true, toast = said or "Done." }
		end, function(e)
			return debug.traceback(tostring(e), 2)
		end)
		if not okRun then
			warn("[LifeSim admin] " .. op .. " broke: " .. tostring(res))
			return { ok = false, error = "It broke: " .. string.sub(string.match(tostring(res), "^[^\n]*") or "?", 1, 160) }
		end
		if res.ok and not wide and S.saveSoon then
			-- (what was given is in the store within seconds: Stop, a crash or a closed window right after loses nothing)
			S.saveSoon(target)
			if target ~= player then
				S.saveSoon(player)
			end
		end
		if res.ok then
			-- (it put a card into the admin's own life: UI/AdminMenu says where to find it)
			local card = data and data.life and data.life.pending
			if target == player and card and card ~= hadCard then
				res.card = true
			end
			res.admin = state(false, player)
		end
		return res
	end
end

return Admin
