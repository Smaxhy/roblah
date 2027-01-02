--[[
	THE WORLD'S STORY (BitLeveling, ORIGINAL GAME CONTENT): pack.worldStory. What happens to the
	world around a life, and who comes to the door, on top of the life's own story (Story.luau).

	THE ARCS. Every once in a while the world has a big story of its own, over years, and a life
	can choose to be in it or not. Both are this game's own, never canon's (canon's Jeju raid and
	the war are only ever on the news):
		island   (rare: WS.ISLE_CHANCE, after the three signs ws_salt_1..3) SALTWIND ISLAND: a Gate breaks open on an island and a swarm of glass-winged
		         wasps cuts it off. The relief force lands on the beach, then goes into the hive.
		         Stages: dark (the call) -> land (the beach raid) -> heart (the hive raid) -> after.
		crowns   THE OLD CROWNS: three crowned kings and queens from beyond the Gates send a
		         herald, then come through on three fronts. Stages: omen -> herald (the camp raid)
		         -> war (a front of your choice: its Crown) -> after.
	A life is dealt each arc or not at birth (about half of lives each), in a year it lives
	through: Gate Year 3 to 11, or 13 on in a world that kept its Gates (never the war year, never
	in the rewritten world). The director queues each stage's card a year after the last, the one
	for the Hunter's own rank (ws_<arc>_<stage>_<e..s>: its Gate is a fight that fits the
	licence), or the one for everyone else.

	THE CALLS. A licensed Hunter is asked abroad now and then (ws_far_<place>_<rank>: five
	disasters in five far places), and asked along on raids by the people in their life
	(ws_inv_<who>_<rank>: a friend, family, a mentor, a rival, a guildmate or a stranger). A GO IN
	choice with `with = "inviter"` takes that person into the fight beside you (pack.allyOf: the
	life screens' turn fight and the walked Gate both).

	FAMILY. When someone in the family dies, a card comes the next year about what it meant
	(ws_fam_mourn): {lost} and {lostKind} name them, and what they were changes what it says.

	THE NEWS. What the arcs and calls did goes on the life's news (flags -> NEWS below) the moment
	a card sets them (HW.afterChoice asks api.afterChoice) and at the turn of the year.

	THE SERVER. pack.worldEvents (timed events for everyone on the server, some with a live
	event in the walked city: `live`) and pack.chronicle (a player's deed, which other players'
	lives on the server hear about: Events/WS_World.luau's ws_chr_ cards).

	tests/world_story_check.luau holds all of it.
]]

local Root = script.Parent.Parent.Parent
local Engine = Root:WaitForChild("Engine")
local Rng = require(Engine:WaitForChild("Rng"))
local Conditions = require(Engine:WaitForChild("Conditions"))

local WS = {}

WS.ISLE_CHANCE = 0.25 -- how many lives Saltwind's own arc comes to
WS.CROWN_CHANCE = 0.45 -- and the war of the Old Crowns: never to a life after one that had it, or every life ends in the same war
WS.LETTERS = { "e", "d", "c", "b", "a", "s" }
WS.TOKENS = { missingPerson=1, firstSignal=1, lastBell=1, shelterClue=1, network=1, inviter = 1, inviterWho = 1, lost = 1, lostWho = 1, lostKind = 1, isleYear = 1 }

-- the far places (Events/WS_Disasters.luau writes their cards; WorldStoryDungeons their Gates)
WS.FAR = { "ash", "flood", "frost", "sand", "silent" }

-- the names a stranger who asks you along can have (made up; nobody canon)
WS.STRANGERS = {
	"Dami Koh", "Hyeon Seol", "Yuna Pak", "Jaeil Mun", "Sora Gil", "Minjae Cho", "Rin Ahn", "Teo Byun",
	"Haneul Yeo", "Dasol Ki", "Joon Ma", "Seri Hong", "Bomin Ra", "Ian Kwak", "Nari Sim", "Woon Pyo",
}

-- ── the news: a flag a card sets, and what the news says (once a life) ──────────────
WS.NEWS = {
    {"ws_isle_sealed","national","The school ferry has docked. All thirty children are safe.","good"},
    {"ws_isle_blackout","national","Saltwind lost its pier. Volunteers have launched a night search.","bad"},
    {"ws_crown_sealed","world","The fourth ruler has gone silent. Emergency lines are clear again.","good"},
    {"ws_crown_blackout","local","The telephone exchange went dark. Shelter runners are carrying messages.","bad"},
	{ "ws_isle_on", "national", "A Gate broke open on Saltwind Island. A swarm of glass-winged wasps has cut it off, and the ferries have stopped.", "bad" },
	{ "ws_isle_beach", "national", "Hunters took the beach on Saltwind Island. The first families came home on the relief boats.", "good" },
	{ "ws_isle_boats", "national", "The relief boats got two thousand people off Saltwind Island. The Hunters who held the boats are heroes in every port.", "good" },
	{ "ws_isle_won", "national", "The Glasswing Queen is down. The hive is clear, but the final ferry has yet to return.", "good" },
	{ "ws_isle_saved", "national", "The hive was evacuated. Harbor control is tracking two identical ferries.", "good" },
	{ "ws_crown_on", "world", "Three crowns of light hang in the sky: over the sea, over the mountains, over the forest. A voice in every Gate says the Old Crowns are coming.", "strange" },
	{ "ws_crown_herald_down", "national", "The Old Crowns' herald fell in its camp in the park. {name} was one of the Hunters who brought it down.", "good" },
	{ "ws_crown_beat_tide", "world", "The Drowned Queen has fallen. The sea is going back down the streets of the harbor cities.", "good" },
	{ "ws_crown_beat_stone", "world", "The Stone King has fallen. The mountain roads are open again.", "good" },
	{ "ws_crown_beat_thorn", "world", "The Thorn Mother has fallen. The forests are letting the towns go.", "good" },
	{ "ws_crown_shelter", "local", "A shelter in {district} held all through the war of the Old Crowns. The people inside say someone never slept, all week.", "good" },
	{ "ws_far_ash_won", "world", "The burning mountain is quiet. The town below it thanks the Hunters who flew in from abroad.", "good" },
	{ "ws_far_flood_won", "world", "The water is going down in Seravan. The pumps are running again, and the city is cheering for the foreign Hunters.", "good" },
	{ "ws_far_frost_won", "world", "The Kessel Pass is open. Trucks of families are coming down out of the snow.", "good" },
	{ "ws_far_sand_won", "world", "Amberreach has stopped sinking. The desert city is building again.", "good" },
	{ "ws_far_silent_won", "world", "Valbrenne's bells are quiet, and its people are going home. The silent city has birds again.", "good" },
	{ "ws_cat_break_held", "local", "The Dungeon Break in {district} is closed. The Hunters who held the street are being thanked on every corner.", "good" },
	{ "ws_cat_quake", "local", "A Gate collapsed under {district} and the ground shook for a minute. Buildings are cracked, and the crews are out.", "bad" },
	{ "ws_cat_storm", "local", "A mana storm blew across {district}. The lights went out, and the sky glowed blue all night.", "strange" },
	{ "ws_cat_flood", "local", "A water Gate broke in the river. The low streets of {district} are under water.", "bad" },
	{ "ws_cat_fire", "local", "Fire monsters came out of a Gate in {district}. Three blocks burned before the Break was closed.", "bad" },
	{ "ws_cat_sky", "national", "A Gate opened in the sky and rained monsters on the city. Hunters held the streets till dawn.", "danger" },
	{ "ws_gw_on", "local", "Two guilds are at war in the city. The Association is asking both to stop.", "danger" },
	{ "ws_gw_won", "local", "The guild war on the river is over. {name}'s guild held its ground.", "good" },
	{ "ws_gw_lost", "local", "The guild war on the river is over. {name}'s guild lost its Gates east of the river.", "bad" },
	{ "ws_gw_peace", "local", "Two guilds that were about to go to war split the river down the middle instead. Nobody got hurt.", "good" },
	{ "ws_smiler_caught", "national", "The Hunter called the Smiling One has been caught. Three families finally know what happened in his Gates.", "good" },
	{ "ws_smiler_reported", "national", "The Association has arrested a Hunter called Ryu Hyeon. Three of his partners never came out of his Gates.", "good" },
	{ "ws_needle_caught", "world", "The hired killer called the Glass Needle has been caught, on a rooftop, by the Hunter she was paid to kill.", "good" },
	{ "ws_rogue_stopped", "national", "The rogue Hunter called the Gray Wind has been caught. {name} faced them and lived.", "good" },
	{ "ws_rogue_on", "national", "A rogue Hunter is hunting other Hunters. Three high-rank Hunters are missing. The Association says: travel in pairs.", "danger" },
	{ "ws_scandal_out", "local", "A guild's fake rank papers are all over the news. Somebody talked.", "strange" },
	{ "ws_case_closed", "local", "The case of the missing porters is closed. A crooked broker is in jail.", "good" },
	{ "ws_law_passed", "national", "The new Hunter law passed. Every Gate must be reported within the hour.", "plain" },
	{ "ws_law_failed", "national", "The new Hunter law failed by a few votes. The guilds are pleased.", "plain" },
}

-- ── the epilogue: a flag, and the line it puts in the life's story ─────────────────
WS.EPILOGUE = {
	{ "ws_isle_won", "You were in the hive the day Saltwind Island was freed." },
	{ "ws_isle_saved", "You carried the last islanders out of the hive on Saltwind." },
	{ "ws_crown_slayer", "You brought down one of the Old Crowns from beyond the Gates." },
	{ "ws_crown_herald_down", "You were at the camp the day the Old Crowns' herald fell." },
	{ "ws_crown_shelter", "You kept a shelter safe all through the war of the Old Crowns." },
	{ "ws_rogue_stopped", "You faced the Gray Wind and lived to tell it." },
	{ "ws_gw_won", "You stood for your guild when it went to war, and it held." },
	{ "ws_cat_break_held", "You held a street when the Gate broke, so others could run." },
	{ "ws_smiler_caught", "You stopped the Smiling One in a boss room, and three families got their answer." },
	{ "ws_needle_caught", "The Glass Needle came for you, and you were ready." },
}

-- ── the relics the arcs give (traits, like the Journal's) ───────────────────────────
WS.RELICS = {
    ws_breaker={name="Bell Eater's tooth",desc="The deck of a ferry, shrunk to fit on a chain.",effect={stats={vitality=7,willpower=4},toughness=.97}},
    ws_echo={name="Minute hand",desc="It runs backwards whenever your phone rings.",effect={stats={agility=6,luck=4},fight={base=1}}},
	ws_glass_crown = { name = "The Glass Crown", desc = "A circlet of wasp glass from the hive on Saltwind Island. It hums when Gates are near.", effect = { stats = { agility = 6, willpower = 6 }, toughness = 0.96 } },
	ws_crown_shard = { name = "A Shard of an Old Crown", desc = "A piece of a crown that came through a Gate on someone's head. It is always a little warm.", effect = { stats = { strength = 8, vitality = 14, charisma = 4 }, fight = { base = 1 } } },
	ws_far_medal = { name = "The Far Medal", desc = "A medal from a country you helped, on a ribbon in their colors. People abroad stand up when they see it.", effect = { stats = { charisma = 6, luck = 3 } } },
	ws_heirloom = { name = "The Family Heirloom", desc = "Something of theirs that came to you. You keep it close.", effect = { stats = { willpower = 4, luck = 2 } } },
}
-- (and what each Monarch's own Gate gives: MonarchTales.luau)
for id, r in (require(script.Parent:WaitForChild("MonarchTales")) :: any).relics do
	WS.RELICS[id] = r
end

-- the abroad wins (house renown, once each)
local FAR_REP = 6

local function djb(s: string): number
	local h = 5381
	for i = 1, #s do
		h = (h * 33 + string.byte(s, i)) % 4294967296
	end
	return h
end

local function letterOf(life: any): string?
	return string.match(tostring(life.form), "^hunter_(%a)$")
end
WS.letterOf = letterOf

local function rankOf(life: any): number
	local l = letterOf(life)
	return if l then (table.find(WS.LETTERS, l) or 0) else 0
end

-- a world with Gates in it, on a line an original arc may happen in this year
local function gatesOn(life: any, year: number?): boolean
	local y = year or life.year or 0
	local f = life.flags or {}
	if f.world_rewritten then
		return false
	end
	return y >= 3 and y ~= 12
end
WS.gatesOn = gatesOn

function WS.install(pack: any): any
	local api: any = { TOKENS = WS.TOKENS, NEWS = WS.NEWS, RELICS = WS.RELICS, FAR = WS.FAR, LETTERS = WS.LETTERS, letterOf = letterOf, gatesOn = gatesOn }
	pack.worldStory = api
	local byId: { [string]: any } = {}
	for _, e in pack.events or {} do
		byId[e.id] = e
	end
	api.byId = byId

	-- the relics are traits
	if pack.traits then
		for id, r in WS.RELICS do
			local tid = "relic_" .. id
			if pack.traits[tid] == nil then
				local def: any = { name = "Relic: " .. r.name, desc = r.desc, relic = true, flags = { "relic", tid } }
				for k, v in r.effect do
					def[k] = v
				end
				pack.traits[tid] = def
				if pack.traits.order then
					table.insert(pack.traits.order, tid)
				end
			end
		end
	end

	-- ── state ──
	local function state(life: any): any
		local ws = life.ws
		if type(ws) ~= "table" then
			ws = { v = 1, rng = Rng.seed(djb(tostring(life.id) .. ":world") + 17), told = {}, mourned = {}, far = {}, asked = 0 }
			life.ws = ws
		end
		return ws
	end
	api.state = state

	local function fits(life: any, id: string): boolean
		local e = byId[id]
		if not e or (e.once and life.history and life.history[id]) then
			return false
		end
		return e.when == nil or Conditions.check(e.when, life, pack, { noChance = true }) == true
	end
	api.fits = fits
	local function queue(life: any, id: string)
		table.insert(life.scheduled, { event = id, age = life.age })
	end

	-- the arcs' years: dealt once, the first year the director sees the life
	local function deal(life: any, ws: any)
		if ws.dealt then
            -- Bring old rolls forward once, preserving running and finished chapters.
            if not ws.signalCalendar then
                local y=life.year or 0
                local start=y+math.max(if ws.crown and not life.flags.ws_crown_end then 1 else 0,16-life.age)
                if not ws.isle and ws.isleY then ws.isleY=math.min(ws.isleY,start+2) end
                local invasion=math.max(y+2,start+5)
                if not ws.crown and ws.crownY then ws.crownY=math.min(ws.crownY,invasion+1) end
                ws.signalCalendar=true
            end
            return
		end
		ws.dealt = true
        ws.signalCalendar=true
		local born = (life.year or 0) - (life.age or 0)
		local function yearFor(lo: number, hi: number): number?
			-- an age the life is at when it comes, in a year an arc can happen in
			for _ = 1, 6 do
				local y = born + Rng.int(ws, lo, hi)
				if y == 12 then
					y = 13
				end
				if y >= 3 and y >= (life.year or 0) then
					return y
				end
			end
			return nil
		end
		-- SALTWIND IS RARE (the owner: islands are for one special, big event, never at random): about
		-- one life in four, never two of a player's lives running, and never without three signs
		-- first (ws_salt_1..3). Every other life only hears about it on the news.
		local stale = life.stale or {}
		local isleYear = yearFor(19, 21) or math.max(6,life.year or 0,born+19)
		if not (stale.ws_isle_dark_h or stale.ws_isle_dark_c) and Rng.chance(ws, WS.ISLE_CHANCE) then
			ws.isleY = isleYear
		else
			ws.isleHeardY = isleYear
		end
		ws.crownY = yearFor(23, 25) or math.max(3,life.year or 0,born+23)
		if ws.isleY and ws.crownY and math.abs(ws.isleY - ws.crownY) < 5 then
			ws.crownY = ws.isleY + 5 + Rng.int(ws, 0, 1)
		end
		if stale.ws_crown_omen_h or stale.ws_crown_omen_c or ws.isleY or not Rng.chance(ws, WS.CROWN_CHANCE) then
			ws.crownY = nil
		end
		-- (never in the war year)
		if ws.isleY == 12 then
			ws.isleY = 13
		end
		if ws.crownY == 12 then
			ws.crownY = 13
		end
		ws.strangerName = WS.STRANGERS[Rng.int(ws, 1, #WS.STRANGERS)]
	end

	-- ── the news ──
	local function postNews(sim: any, life: any)
		if not pack.hunterWorld or not sim or not life.flags then
			return
		end
		local ws = state(life)
		local HW = require(Engine:WaitForChild("HunterWorld")) :: any
		for _, n in WS.NEWS do
			local flag = n[1]
			if life.flags[flag] and not ws.told[flag] then
				ws.told[flag] = true
				local ok, text = pcall(function()
					return sim:render(life, n[3])
				end)
				HW.addNews(life, n[2], if ok then text else n[3], n[4])
			end
		end
		-- the abroad wins: house renown, and the medal on the first
		for _, id in WS.FAR do
			if life.flags["ws_far_" .. id .. "_won"] and not ws.far[id] then
				ws.far[id] = true
				ws.abroad = (ws.abroad or 0) + 1
				local jr = life.jr
				if type(jr) == "table" and type(jr.c) == "table" then
					jr.c.rep = (jr.c.rep or 0) + FAR_REP
				end
			end
		end
	end
	api.postNews = postNews

	-- ── the people who ask you along ──
	local INVITE_KINDS = { friend = "friend", partner = "friend", mother = "family", father = "family", sibling = "family", child = "family", grandparent = "family", mentor = "mentor", rival = "rival" }
	local KIND_WEIGHT = { friend = 3, family = 3, mentor = 2, rival = 1.5 }
	local Party = require(Engine:WaitForChild("Party")) :: any
	-- (Mum is Mum; and nobody posts a parcel to the next room)
	local function named(life: any, rel: any): string
		local fam = pack.family
		return if fam and fam.isKin(rel) then fam.call(life, rel) else tostring(rel.first)
	end
	local function roof(life: any, rel: any): boolean
		local fam = pack.family
		return if fam and fam.isKin(rel) then fam.under(life, rel) else (life.age or 0) < 18
	end
	local function kindWord(rel: any): string
		local k = pack.relationKinds and pack.relationKinds[rel.kind]
		return string.lower((k and k.name) or rel.kind or "friend")
	end
	-- "your sister Mina", "your friend Joon": not "your sibling", like a form
	local function whoIs(life: any, rel: any): string
		local fam = pack.family
		return if fam and fam.isKin(rel) then fam.whose(life, rel) else "your " .. kindWord(rel) .. " " .. tostring(rel.first)
	end
	-- (free(group): whether that kind of person still has something to ask: without it a year's
	-- asking was lost whenever the dice named somebody who had already asked)
	local function pickInviter(sim: any, life: any, ws: any, free: (string) -> boolean): (any, string?)
		local pool, weights = {}, {}
		for _, rel in life.relations or {} do
			local group = INVITE_KINDS[rel.kind]
			if rel.alive and group and rel.userId == nil and (rel.age or 0) >= 16 and (rel.age or 0) <= 70 then
				Party.ensure(sim, life, rel)
				if (rel.rank or 0) > 0 and free(group) then
					table.insert(pool, { rel = rel, group = group })
					table.insert(weights, KIND_WEIGHT[group] or 1)
				end
			end
		end
		if life.flags.gd_member and free("guild") and Rng.chance(ws, 0.35) then
			return nil, "guild"
		end
		if (#pool == 0 or Rng.chance(ws, 0.2)) and free("stranger") then
			return nil, "stranger"
		end
		if #pool == 0 then
			return nil, nil
		end
		local pick = pool[Rng.weighted(ws, weights) or 1]
		return pick.rel, pick.group
	end

	-- the inviter, as a person in the fight (choice.with): "inviter", or "stranger" / "guild"
	-- (someone new, met now)
	function pack.allyOf(sim: any, life: any, key: any): any
		local ws = state(life)
		if key == "stranger" or key == "guild" then
			local rel = sim:addRelation(life, {
				kind = "acquaintance",
				name = if key == "stranger" then ws.strangerName else nil,
				rank = "near",
				hunter = true,
			})
			if rel then
				Party.ensure(sim, life, rel, { rank = "near", hunter = true })
				if (rel.rank or 0) == 0 then
					rel.rank = math.max(1, rankOf(life))
					rel.class = rel.class or "fighter"
				end
				ws.inviter = rel.id
				return rel.id
			end
			return nil
		elseif key == "inviter" then
			local rel = ws.inviter and sim:relationById(life, ws.inviter)
			return if rel and rel.alive then rel.id else nil
		end
		return key
	end

	-- ── tokens ──
	function api.fillTokens(sim: any, life: any, ctx: any)
		local ws = life.ws
		local rel = ws and ws.inviter and sim and sim.relationById and sim:relationById(life, ws.inviter)
		if rel then
			ctx.inviter = rel.first
			ctx.inviterWho = whoIs(life, rel)
		else
			ctx.inviter = (ws and ws.strangerName and string.match(ws.strangerName, "^(%S+)")) or "a Hunter"
			ctx.inviterWho = ctx.inviter
		end
		local lost = ws and ws.lost and sim and sim.relationById and sim:relationById(life, ws.lost)
		local missing=ws and ws.missing and sim and sim.relationById and sim:relationById(life,ws.missing)
		-- (the card can come years after it was dealt. Whoever's been taken is somebody who's still alive)
		if missing and not missing.alive and not (life.history and life.history.ws_case_empty) then
			for _, r in life.relations or {} do
				if r.alive and r.first and pack.family and pack.family.isKin(r) then
					missing = r
					break
				end
			end
		end
        ctx.missingPerson=if missing then whoIs(life, missing) else (ws and ws.missingName) or "someone from your family"
		-- ("Dad", "your dad Daisuke", "your dad")
		ctx.lostWho = if lost then whoIs(life, lost) else "them"
        ctx.lost = if lost then (if pack.fallout then pack.fallout.callName(life, lost) else lost.first) else "them"
		ctx.lostKind = if lost then string.match(ctx.lostWho, "^your (%l+) ") or kindWord(lost) else "family"
		-- Each life recognises a different trace of the original rescue network.
        local f=life.flags or {}
        ctx.lastBell=if f.ws_rollcall then "The herald leaves a pair of small footprints in the dust beside its banner. The lost families are free. The fourth Crown still commands their armies through the city bells."
            elseif f.ws_crown_champion then "Inside the broken dial lies a brass bird. Its beak opens. Every bell in the city repeats the same word. ‘March.’"
            else "The exchange is dead. Copies of the fourth Crown’s voice are still ringing in the city bells."
        ctx.firstSignal=if f.ot_t_locket then "Your locket hums the opening notes of the distress call."
            elseif f.ot_t_letter then "The call sign matches the return address on your childhood letter."
            elseif f.ot_t_licence then "The operator reads the number on your family’s old license."
            elseif f.ot_t_mark then "The little door on your hand glows every time the child speaks."
            elseif f.ot_t_compass then "Your compass swings towards the island lighthouse."
            else "The radio hasn’t had a battery in years."
        ctx.shelterClue=if f.ws_crown_ready then "Your family left the route on the fridge. Following it, you reach the shelter before the first siren."
            elseif f.ending1 then "Mina has parked her bus across the entrance to shield the people inside."
            elseif f.hc_ujin_first then "Ujin braces the door with the same shield he dropped on your first raid."
            else "The shelter warden locks the door behind you."
        ctx.network=if f.ws_isle_sealed then "A child from Saltwind recognizes the sound. ‘That’s the thing that copied our ferry.’"
            elseif f.ws_isle_end then "It’s the same voice you heard on the raft when the pier went under."
            elseif f.ending2 then "Nari hears the same breath before every word. ‘Somebody’s playing a recording.’"
            else "Every phone in the room plays the same breath, down to the tiny cough at the end."
        ctx.isleYear = tostring((ws and ws.isleAt) or life.year or 0)
	end

	-- ── once a year ──
	local function arcStep(sim: any, life: any, ws: any, arc: string, stages: { any }, immediate: boolean?): boolean
		local st = ws[arc]
		local y = life.year or 0
		if st == nil then
			local at = ws[arc .. "Y"]
			if not at or y < at or not gatesOn(life) or life.age < 8 then
				-- (a year the arc can't happen in: it waits for the next one that can, for a while)
				if at and y >= at and y <= at + 3 and (y == 12 or y < 3) then
					ws[arc .. "Y"] = y + 1
				end
				return false
			end
			-- (Saltwind never comes before its last sign has been answered; the Crowns let it go first)
			if arc == "isle" and not life.flags.ws_salt_3 then
				return false
			end
			if arc == "crown" and at and ws.isleY and not (ws.isle and ws.isle.done) and not life.flags.ws_isle_end and y < at + 4 then
				return false
			end
			st = { n = 0, due = y, at = y }
			ws[arc] = st
			if arc == "isle" then
				ws.isleAt = y
			end
		end
		local prefix="ws_"..arc.."_"
        if life.flags[prefix.."end"] then st.done=true return false end
        -- Pre-finale saves have already seen a closing card. Resume at the
        -- emergency without replaying a cleared Gate or its loot.
        if not st.signalVersion and life.flags[prefix.."on"] and (st.n>=4 or st.done) then
            st.n,st.done,st.due=3,false,y
        end
        st.signalVersion=1
        if st.done or (not immediate and y < st.due) then
			return false
		end
		while st.n < #stages do
			st.n += 1
			local id = stages[st.n](life)
			if id and fits(life, id) then
				if immediate then table.insert(life.queue,1,id) else queue(life,id) end
                st.awaiting=id
                st.due = y + 1
				return true
			end
		end
		st.done = true
		return false
	end

	local function ranked(prefix: string): (life: any) -> string?
		return function(life: any): string?
			local l = letterOf(life)
			return if l and life.flags.licensed and life.age >= 16 then prefix .. "_" .. l else nil
		end
	end
	local ISLE = {
		function(life: any): string?
			return if letterOf(life) and life.flags.licensed and life.age >= 16 then "ws_isle_dark_h" else "ws_isle_dark_c"
		end,
		function(life: any): string?
			return if life.flags.ws_isle_in then ranked("ws_isle_land")(life) else nil
		end,
		function(life: any): string?
			return if life.flags.ws_isle_beach or life.flags.ws_isle_boats then ranked("ws_isle_heart")(life) else nil
		end,
        function(life)
            return if life.flags.ws_isle_boats or life.flags.ws_isle_saved then "ws_isle_signal2" else "ws_isle_signal1"
        end,
        function(life)
            local l=if life.flags.licensed and life.age>=16 then letterOf(life) else nil
            return (if life.flags.ws_isle_lock then "ws_isle_hunt_" else "ws_isle_risk_")..(l or "aid")
        end,
        function(life)
            return if life.flags.ws_isle_sealed then "ws_isle_reward" else "ws_isle_aftermath"
        end,
	}
	local CROWNS = {
		function(life: any): string?
			return if letterOf(life) and life.flags.licensed and life.age >= 16 then "ws_crown_omen_h" else "ws_crown_omen_c"
		end,
		function(life: any): string?
			return if life.flags.ws_crown_in then ranked("ws_crown_herald")(life) else nil
		end,
		function(life: any): string?
			if life.flags.ws_crown_in and letterOf(life) then
				return ranked("ws_crown_war")(life)
			end
			return "ws_crown_war_all"
		end,
		function(life: any): string?
			return if life.flags.ws_isle_end then "ws_crown_signal1" else "ws_crown_signal2"
        end,
        function(life)
            local l=if life.flags.licensed and life.age>=16 then letterOf(life) else nil
            return (if life.flags.ws_crown_lock then "ws_crown_hunt_" else "ws_crown_risk_")..(l or "aid")
        end,
        function(life)
            return if life.flags.ws_crown_sealed then "ws_crown_reward" else "ws_crown_aftermath"
		end,
	}
	api.ISLE, api.CROWNS = ISLE, CROWNS

	function api.year(sim: any, life: any, report: any)
		if not life.alive then
			return
		end
		local ws = state(life)
		deal(life, ws)
		postNews(sim, life)
		local flags = life.flags
		local y = life.year or 0
		local dealt = 0

		-- someone in the family died last year: what it meant (one at a time)
		local fam = {}
		for _, rel in life.relations or {} do
			local k = pack.relationKinds and pack.relationKinds[rel.kind]
			if k and k.family and rel.userId == nil then
				table.insert(fam, rel)
			end
		end
		if not ws.famSeen then
			ws.famSeen = true
			for _, rel in fam do
				if not rel.alive then
					ws.mourned[tostring(rel.id)] = true
				end
			end
		end
		for _, rel in fam do
			-- (the card is about a year on, and comes a year on; one loss at a time, each in its own words)
			if not rel.alive and not ws.mourned[tostring(rel.id)] and y > (ws.mournUntil or -99) then
				ws.mourned[tostring(rel.id)] = true
				ws.mournN = (ws.mournN or 0) + 1
				-- (every loss has words of its own: none of this life's again, and those of the lives before last)
				local words = {}
				for _, w in { "ws_fam_mourn", "ws_fam_mourn_2", "ws_fam_mourn_3", "ws_fam_mourn_4", "ws_fam_mourn_5", "ws_fam_mourn_6" } do
					if not (life.history and life.history[w]) then
						table.insert(words, w)
					end
				end
				if #words == 0 then
					words = { "ws_fam_mourn", "ws_fam_mourn_2", "ws_fam_mourn_3" }
				end
				if pack.variety and pack.variety.least then
					words = pack.variety.least(life, words)
				end
				local id = if (rel.rank or 0) > 0 then "ws_fam_mourn_hunter" else words[Rng.int(ws, 1, #words)]
				if life.age >= 6 and fits(life, id) then
					ws.lost = rel.id
					ws.mournUntil = y + 1
					-- (somebody who went at the end of a card, last year, has been gone a year already: Family)
					local gone = type(rel.fy) == "table" and tonumber(rel.fy.gone) or life.age
					table.insert(life.scheduled, { event = id, age = if gone < life.age then life.age else life.age + 1 })
					break
				end
			end
		end

		-- family bonds move the life: someone close at home lifts you (Willpower, Charisma; and a
		-- Hunter in the family trains with you); a family you don't talk to weighs on you (the same,
		-- down). Every other year at most.
		if life.age >= 8 and y - (ws.bondAt or -99) >= 2 and Rng.chance(ws, 0.45) then
			local close, cold
			for _, rel in fam do
				if rel.alive then
					if (rel.bond or 50) >= 80 and (not close or (rel.rank or 0) > (close.rank or 0)) then
						close = rel
					elseif (rel.bond or 50) <= 20 and not cold then
						cold = rel
					end
				end
			end
			local function bump(key: string, n: number, deltas: any)
				local before = life.stats[key] or 0
				life.stats[key] = math.clamp(before + n, 0, math.max(before, sim:statCap(life, key)))
				if life.stats[key] ~= before then
					deltas[key] = life.stats[key] - before
				end
			end
			if close then
				ws.bondAt = y
				local deltas = {}
				bump("willpower", 1, deltas)
				bump("charisma", 1, deltas)
				-- (said once in a while, and never the same way twice running)
				local CLOSE = {
					" saved you the crispy bit.", " still waits up, and has always just been on the way to bed.", " told a stranger all about you, on a bus, with you sitting right there.",
					" doesn't ask how it went any more. One look, and the kettle's on.",
					-- (these two only from another roof)
					" rang about nothing, and stayed on the phone for an hour.", " sent you a parcel. Socks, and a pear.",
				}
				ws.closeN = (ws.closeN or Rng.int(ws, 0, 5)) + 1
				local who = named(life, close)
				local text = who .. CLOSE[ws.closeN % (if roof(life, close) then 4 else #CLOSE) + 1]
				if (close.rank or 0) > 0 and letterOf(life) and flags.licensed then
					bump(if Rng.chance(ws, 0.5) then "strength" else "agility", 1, deltas)
					text = who .. ({ " beat you to the top of the hill on Sunday, in full Gate boots, and was sick, and denied it.", " is a Hunter too. On Sundays you train, and argue about whose turn it is to fall over.", " checked your straps without asking. You did the same." })[ws.closeN % 3 + 1]
				end
				sim:push(life, report, { kind = "log", text = text, deltas = deltas, thread = "people" })
			elseif cold then
				ws.bondAt = y
				local deltas = {}
				bump("willpower", -1, deltas)
				bump("charisma", -1, deltas)
				sim:push(life, report, { kind = "log", text = "You and " .. named(life, cold) .. " still aren't talking. " .. (if roof(life, cold) then "At supper the salt goes the long way round." else "You wrote a message, and looked at it, and put the phone down."), deltas = deltas, thread = "people" })
			end
		end

		-- the signs before Saltwind: a rumour, a line in the news, and then somebody you know
		if ws.isleY and not ws.isle and life.age >= 13 and y >= 1 and gatesOn(life) then
			for n = 1, 3 do
				if y >= ws.isleY - (4 - n) and not flags["ws_salt_" .. n] and ws.saltAt ~= y then
					ws.saltAt = y
					if fits(life, "ws_salt_" .. n) then
						queue(life, "ws_salt_" .. n)
					end
					break
				end
			end
		elseif ws.isleHeardY and pack.hunterWorld and gatesOn(life) then
			-- (a life it doesn't come to: it's something that happened far away, to other people)
			local HW = require(Engine:WaitForChild("HunterWorld")) :: any
			if y >= ws.isleHeardY and not ws.heard then
				ws.heard = y
				HW.addNews(life, "national", "Saltwind Island has stopped answering. Relief boats have left from the south coast.", "bad")
			elseif ws.heard and y > ws.heard and not ws.heardEnd then
				ws.heardEnd = true
				HW.addNews(life, "national", "Saltwind Island is quiet again. The boats are home. Most people had to look it up on a map.", "good")
			end
		end

		-- the arcs
		if arcStep(sim, life, ws, "isle", ISLE) then return end
        if arcStep(sim, life, ws, "crown", CROWNS) then return end
		        -- Rotate without replacement. Each life has its own shuffled case order.
        -- (two a life: one growing up, one grown. A life with all six is the same life every time.)
        if ws.caseFirst==nil then ws.caseFirst=Rng.int(ws,10,15) ws.caseSecond=Rng.int(ws,27,45) ws.cases=0 end
        if dealt==0 and not flags.world_rewritten and ws.cases<2 and life.age>=(if ws.cases==0 then ws.caseFirst else ws.caseSecond) then
            local pool={}
            local family={}
            for _,r in fam do
                if r.alive and r.first and r.id then table.insert(family,r) end
            end
            for _,name in {"whale","double","empty","court","auction","mutiny"} do
                local allowed=if name=="empty" then #family>0 and life.age>=13
                    elseif name=="mutiny" then flags.gd_member
                    elseif name=="court" or name=="auction" then life.age>=16 and (life.year or 0)>=2 else true
                local id="ws_case_"..name
                if allowed and fits(life,id) then table.insert(pool,id) end
            end
            if #pool>0 then
                -- (one no life of yours had, or the one from longest ago)
                if pack.variety and pack.variety.least then pool=pack.variety.least(life,pool) end
                local id=pool[Rng.int(ws,1,#pool)]
                if id=="ws_case_empty" then
                    local member=family[Rng.int(ws,1,#family)]
                    ws.missing=member.id
                    ws.missingName=member.first
                end
                ws.cases+=1
                queue(life,id)
                return
            end
        end
        if dealt >= 2 or not gatesOn(life) then
			return
		end

		local l = letterOf(life)
		local hunter = l ~= nil and flags.licensed == true
		-- a call from abroad (a licensed Hunter, now and then)
		if hunter and life.age >= 18 and life.age <= 62 and y - (ws.farAt or -99) >= 5 and Rng.chance(ws, 0.2) then
			local open = {}
			for _, id in WS.FAR do
				local cid = "ws_far_" .. id .. "_" .. l
				if not (life.history and life.history[cid]) and fits(life, cid) then
					table.insert(open, cid)
				end
			end
			if #open > 0 then
				ws.farAt = y
				queue(life, open[Rng.int(ws, 1, #open)])
				return
			end
		end
		-- someone asks you along on a raid
		if hunter and life.age >= 16 and life.age <= 66 and y - (ws.invAt or -99) >= 4 and Rng.chance(ws, 0.23) then
			local rel, group = pickInviter(sim, life, ws, function(g: string): boolean
				local cid = "ws_inv_" .. g .. "_" .. l
				return g ~= ws.lastInvite and not (life.history and life.history[cid]) and fits(life, cid)
			end)
			if not group then return end
            local id = "ws_inv_" .. group .. "_" .. l
			if rel then
				ws.inviter = rel.id
			else
				ws.inviter = nil
			end
			if fits(life, id) then
				ws.invAt = y
                ws.lastInvite=group
				ws.asked = (ws.asked or 0) + 1
				queue(life, id)
			end
		end
	end

	-- after any card (HW.afterChoice): its news at once, and what an invitation did to the bond
	function api.afterChoice(sim: any, life: any, event: any, choice: any, report: any)
		if not life.flags or not event then
			return
		end
		local ws = state(life)
		if string.sub(event.id or "",1,8)=="ws_case_" and choice and choice.result and choice.result.log and not choice.result.trigger then
            ws.casePages=ws.casePages or {}
            if #ws.casePages<12 then table.insert(ws.casePages,{event.title,choice.result.log}) end
            if ws.missing and choice.result.schedule and choice.result.schedule.event=="ws_case_keys" and sim.relationById then
                local rescued=sim:relationById(life,ws.missing)
                if rescued and rescued.alive then rescued.bond=math.min(100,(rescued.bond or 50)+14) end
                ws.missing=nil
            end
        end
        -- Both ordinary choices and resolved battles reach this hook before Sim:advance.
        -- Keep the next decision ahead of random yearly cards.
        if life.alive and not life.flags.world_rewritten then
            for arc,stages in {isle=ISLE,crown=CROWNS} do
                local st=ws[arc]
                local prefix="ws_"..arc.."_"
                if st and not st.done and life.flags[prefix.."on"] and
                    (st.awaiting==event.id or (not st.awaiting and st.n==1 and stages[1](life)==event.id)) then
                    st.awaiting=nil
                    arcStep(sim,life,ws,arc,stages,true)
                    break
                end
            end
        end
        if string.sub(tostring(event.id), 1, 7) == "ws_inv_" and choice and ws.inviter then
			local rel = sim:relationById(life, ws.inviter)
			if rel and rel.alive and not ws.bonded then
				local won = report and report.clash and report.clash.won
				local d = if choice.with then (if won == false then 4 else 8) else -5
				rel.bond = math.clamp((rel.bond or 50) + d, 0, 100)
			end
		end
		postNews(sim, life)
	end

	-- ── the epilogue ──
	function api.epilogue(sim: any, life: any): { string }
		local out = {}
		local flags = life.flags or {}
		if flags.ws_rollcall then table.insert(out,"There is a book of names beside the harbor bell. The last page holds a child’s muddy footprint.") end
        if flags.ending1 then table.insert(out,flags.ending1) end
        if flags.ending2 then table.insert(out,flags.ending2) end
        if flags.channelChoice then table.insert(out,if flags.channelChoice=="shelter" then "The shelter crew still counted the footsteps on the way out." else "Every new recruit knew when to strike a Crown. Even the youngest wrote it on their hand.") end
        if flags.ws_isle_end then
            table.insert(out,if flags.ws_isle_sealed then "Thirty children grew up knowing who answered their radio." else "The old pier never came back. The radio still worked.")
        end
        if flags.ws_crown_end then
            table.insert(out,if flags.ws_crown_sealed then "You were the voice that warned your younger self." else "You knew the long walk between the silent shelters by heart.")
        end
        for _, e in WS.EPILOGUE do
			if flags[e[1]] then
				table.insert(out, e[2])
			end
		end
		local ws = life.ws
		local n = ws and ws.abroad or 0
		if n == 1 then
			table.insert(out, "Once you crossed the sea to help strangers in a disaster, and they still say your name there.")
		elseif n > 1 then
			table.insert(out, string.format("You crossed the sea %d times to help strangers in disasters, and they still say your name there.", n))
		end
		return out
	end

	-- ── ride on the story's and the variety's hooks (no engine change) ──
	local story = pack.story
	if story then
		local year, epilogue = story.year, story.epilogue
		story.year = function(sim: any, life: any, report: any)
			if year then
				year(sim, life, report)
			end
			api.year(sim, life, report)
		end
		if epilogue then
			story.epilogue = function(sim: any, life: any): { string }
				local out = epilogue(sim, life) or {}
				for _, line in api.epilogue(sim, life) do
					table.insert(out, line)
				end
				return out
			end
		end
	end
	local variety = pack.variety
	if variety then
		local merged = table.clone(variety.TOKENS or {})
		for token in WS.TOKENS do
			merged[token] = 1
		end
		variety.TOKENS = merged
		local tokens = variety.tokens
		variety.tokens = function(sim: any, life: any, ctx: any)
			tokens(sim, life, ctx)
			api.fillTokens(sim, life, ctx)
		end
	end

	-- ── the server: timed world events, and the chronicle of players' deeds ──
	local W = require(script.Parent:WaitForChild("WorldServer"))
	pack.worldEvents = W.worldEvents
	pack.chronicle = pack.chronicle or {}
	for act, def in W.chronicle do
		pack.chronicle[act] = pack.chronicle[act] or def
	end
	return api
end

return WS
