--[[
	UNLOCKS (BitLeveling): what clothes and gear a player owns for their character.

	A new player starts with a small free set of basics (STARTER: a few tops, bottoms, shoes,
	haircuts, eyes and faces), and every colour, mouth, brow and build. Everything else is earned by
	playing, or bought:
	  rank      a life reaching a Hunter rank (E 1 .. S 6). A class's RANK SET (Looks.GEAR_SETS) is
	            unlocked whole when a life of that class reaches that rank: its armour, top, boots,
	            gloves, helm and back piece (a short moment says so: server/HunterLive)
	  age       a life reaching an age (a school uniform at 6, a suit at 18)
	  crown     a Monarch's outfit (Hunter/CrownSets): holding that crown, once, in any life
	  career    a life working that job (a medic's coat, a chef's whites)
	  quest     a Journal quest done (Games/BitLeveling/JourneyQuests): the showpieces
	  shop      an accessory bought in a life's shop (it's a charm there, with its stats)
	  mana      bought with Mana (the meta currency: data.glow), or with the life's own money
	            (won: million won, from the life on the go)
	A piece can have more than one way (a robe: reach E-rank, or 3 Mana). What's owned is kept for
	the player across lives, in data.cosmetics ("r6:<field>:<id>", "r6:acc:<id>", and each rank
	set seen as "r6set:<class>:<rank>"). A look is only saved with what's owned (restrict); a
	player who had a look before this keeps every piece of it (grandfather).

		Unlocks.FIELDS                       the fields that are owned piece by piece
		Unlocks.key(field, id) / accKey(id) / setKey(class, rank)
		Unlocks.rule(field, id) -> rule      { free } | { rank, class?, set? , age, career, quest, mana, won }
		Unlocks.accRule(id) -> rule          an accessory's
		Unlocks.owns(owned, field, id) -> boolean       (owned: data.cosmetics, or the client's copy)
		Unlocks.ownsAcc(owned, id) -> boolean
		Unlocks.why(rule) -> string          how to get it, in a few short words
		Unlocks.price(rule) -> mana?, won?
		Unlocks.grant(owned, info) -> pieces, sets     what a life has earned now (info: rank,
		                                     class, age, career, quests = { [id] = true }, bought)
		Unlocks.restrict(look, owned) -> look, changed  a look with only what's owned
		Unlocks.grandfather(owned, look)     every piece of a look owned
		Unlocks.starterLook(seed) -> look    a look dealt from the starter set
		Unlocks.gift(owned, rng) -> piece?   one piece they don't have, out of what Mana buys (the
		                                     seventh day in a row: server/init's dailyCheck)
		Unlocks.audit() -> counts            (tools/avatar/gear_audit)
]]

local Looks = require(script.Parent:WaitForChild("Looks"))
local Accessories = require(script.Parent:WaitForChild("Accessories"))

local Unlocks = {}

Unlocks.FIELDS = { "top", "bottom", "shoes", "gloves", "headwear", "extra", "back", "armor", "aura", "marks", "eyeGlow", "hair", "face", "eyeShape" }
local GATED: { [string]: boolean } = {}
for _, f in Unlocks.FIELDS do
	GATED[f] = true
end
Unlocks.GATED = GATED
Unlocks.RANKS = { "E", "D", "C", "B", "A", "S" }
local RANK_OF = { E = 1, D = 2, C = 3, B = 4, A = 5, S = 6 }
local CLASS_NAMES = { fighter = "Fighter", mage = "Mage", assassin = "Assassin", tanker = "Tanker", ranger = "Ranger", healer = "Healer" }
Unlocks.CLASS_NAMES = CLASS_NAMES
-- (a won price is this many million won a Mana)
Unlocks.WON_PER_MANA = 4

-- ── the starter set: free for everyone ──────────────────────────────────────
local STARTER: { [string]: { any } } = {
	top = { "tee", "graphic_tee", "longsleeve", "tank", "turtleneck", "hoodie", "jacket" },
	bottom = { "jeans", "slacks", "cargo", "joggers", "shorts", "skirt" },
	shoes = { "sneakers", "runners", "boots", "sandals", "dress" },
	gloves = { "none", "fingerless" },
	headwear = { "none", "bandana", "headphones", "hairpin", "ribbon" },
	extra = { "none", "glasses", "round_glasses", "headband", "cap", "beanie", "earrings", "necklace" },
	back = { "none", "pack", "school_bag" },
	armor = { "none" },
	aura = { "none" },
	marks = { "none", "freckles", "beauty", "mole_eye", "blush", "dark_circles", "plasters", "star", "heart", "nose_plaster", "whiskers", "glitter", "moon" },
	eyeGlow = { "none" },
	face = { "calm", "smile", "focused", "soft", "grin", "curious", "daring", "joy", "shy", "surprised", "playful", "bored", "sad" },
	eyeShape = { "bright", "round", "almond", "gentle", "narrow", "sharp", "bold", "lashes", "cat", "sleepy", "tired", "wide", "button", "fierce", "happy", "dot", "dotlash", "slit", "doe", "fox", "hooded", "puppy", "square", "tall", "tiny", "wedge", "squint", "jewel", "glassy", "closed", "squeezed" },
	hair = { 0, "k_messy", 63690008, 9243992729, 9244021842, "k_pixie", 7193401217, 62234425, 13477818, "k_buzz", "k_crew", "k_quiff", "k_slick", "k_side_swept", "k_tousled", "k_cowlick", 20372960, 498747460, 212967757, "k_spiky", 376524487, "k_hedgehog", "k_bob", "k_curtain", 9244089488, "k_shaggy", 20573078, "k_wolf", "k_lob", "k_wavy_bob", "k_long_straight", "k_long_wavy", 451221329, 376526888, 7193448258, "k_ponytail_low", 7193442167, "k_pony_short", 11913660, "k_bun_low", 451220849, 3814476174, "k_cornrows", 7193452166, "k_coily_short", 7193405096, 7193450455, "k_afro_puffs", "k_locs", "k_twists_short", "k_undercut", 3814474927, "k_two_block", "k_long_layers", "k_butterfly", "k_page", "k_two_curtains", "k_half_knot_long", "k_half_pony_long", "k_side_bun", "k_high_plait" },
}
Unlocks.STARTER = STARTER
local starterSet: { [string]: { [string]: boolean } } = {}
for f, ids in STARTER do
	starterSet[f] = {}
	for _, id in ids do
		starterSet[f][tostring(id)] = true
	end
end

-- ── the rank sets: which set first gives each piece ──────────────────────────
local SET_FIELDS = { "top", "bottom", "shoes", "gloves", "headwear", "extra", "back", "armor" }
local fromSet: { [string]: { [string]: { cls: string, rank: number, name: string } } } = {}
for _, g in Looks.GEAR_SETS or {} do
	local r = RANK_OF[g.rank] or 1
	for _, f in SET_FIELDS do
		local id = g.look[f]
		if id ~= nil and id ~= "none" and not (starterSet[f] and starterSet[f][tostring(id)]) then
			fromSet[f] = fromSet[f] or {}
			local had = fromSet[f][tostring(id)]
			-- (the lowest rank that gives it)
			if not had or r < had.rank then
				fromSet[f][tostring(id)] = { cls = g.cls, rank = r, name = g.name }
			end
		end
	end
end

-- ── each other piece's way ───────────────────────────────────────────────────
local SPECIAL: { [string]: { [string]: any } } = {
	headwear = {
		crown = { quest = "m_f_legend", questName = "Living Legend" },
		halo = { quest = "m_c_hero", questName = "Civilian Hero" },
		spectral_crown = { quest = "m_tw_journal", questName = "A Full Journal" },
		tiara = { quest = "m_y_adult", questName = "Coming of Age", mana = 6 },
		festival_mask = { quest = "m_y_friend", questName = "Someone to Walk Home With", mana = 2 },
		officer_cap = { career = "police", careerName = "Police", mana = 3 },
		hardhat = { career = "construction", careerName = "Builder", mana = 1 },
	},
	extra = {
		demon_mask = { quest = "m_r_dawn", questName = "The Second Dawn" },
		medical = { career = "paramedic", careerName = "Paramedic", mana = 1 },
		earpiece = { career = "assoc_surveillance", careerName = "Association watch", mana = 2 },
		headset = { career = "reporter", careerName = "Reporter", mana = 2 },
		lanyard = { career = "office", careerName = "Office work", mana = 1 },
		dog_tags = { rank = 1, mana = 2 },
	},
	back = {
		banner = { quest = "m_g_officer", questName = "An Officer's Seat" },
		mana_wings = { rank = 6 },
		shadow_wings = { rank = 6 },
		medic_pack = { career = "paramedic", careerName = "Paramedic", mana = 2 },
	},
	top = {
		uniform = { age = 6 },
		blazer = { age = 12, mana = 2 },
		sailor = { age = 6 },
		suit = { age = 18, career = "office", careerName = "Office work", mana = 3 },
		waistcoat = { age = 18, mana = 2 },
		office_shirt = { age = 16, career = "office", careerName = "Office work" },
		apron = { career = "shop", careerName = "Shop work", mana = 1 },
		chef = { career = "shop", careerName = "Shop work", mana = 2 },
		medic = { career = "paramedic", careerName = "Paramedic", mana = 3 },
		assoc = { career = "assoc_staff", careerName = "Association staff", rank = 1 },
		assoc_field = { career = "assoc_surveillance", careerName = "Association watch", rank = 2 },
		assoc_officer = { career = "assoc_staff", careerName = "Association staff", rank = 4 },
		guild = { career = "guild_hunter", careerName = "Guild Hunter", mana = 4 },
		hanbok = { age = 20, mana = 2 },
		durumagi = { age = 30, mana = 3 },
		tactical = { career = "police", careerName = "Police", rank = 1 },
	},
	-- (eyes only a strong Hunter has)
	eyeShape = {
		onescar = { rank = 2, mana = 2 },
		flower = { mana = 2 },
		heart = { mana = 2 },
		halo = { rank = 2, mana = 2 },
		flame = { rank = 3, mana = 3 },
		cross = { rank = 4, mana = 5 },
		hex = { rank = 5, mana = 6 },
		starry = { rank = 4, mana = 5 },
		rings = { rank = 5, mana = 6 },
		void = { rank = 6 },
	},
	face = {
		stern = { age = 13 },
		smirk = { age = 15, mana = 1 },
		tired = { age = 30, mana = 1 },
		fierce = { rank = 1 },
		resolute = { rank = 2, mana = 2 },
	},
}
local ARMOR_RANK = {
	vest = 1, harness = 1, leather_armor = 1, archer_guard = 1, mage_bracers = 1, cloak = 1,
	pauldrons = 2, single_pauldron = 2, breastplate = 2, chainmail = 2, shadow_leather = 2,
	brigandine = 3, scale = 3, plate = 3,
	heavy = 4, full_plate = 4, spiked = 4, bone = 4,
	holy_plate = 5, dragon_scale = 5,
}
local AURA_RULE = { rank = { rank = 3 }, mana = { rank = 4 }, crimson = { rank = 5, mana = 6 }, violet = { rank = 5, mana = 6 }, gold = { rank = 5, mana = 6 }, frost = { rank = 5, mana = 6 }, verdant = { rank = 5, mana = 6 }, ember = { rank = 5, mana = 6 }, void = { rank = 6 } }
local BACK_GEAR = { quiver = 1, bow = 1, spear = 1, sheath = 1, twin_sheaths = 2, greatsword = 2, shield = 1, round_shield = 1, tower_shield = 3, staff = 1, grimoire = 2, lantern = 1, rune_ring = 4 }

local function findDef(field: string, id: any): any
	local listName = Looks.FIELDS[field]
	local list = listName and Looks[listName]
	if type(list) ~= "table" then
		return nil
	end
	for _, d in list do
		if d.id == id or tostring(d.id) == tostring(id) then
			return d
		end
	end
	return nil
end

local ruleCache: { [string]: any } = {}
local function ruleOf(field: string, id: any): any
	if not GATED[field] then
		return { free = true }
	end
	local sid = tostring(id)
	if starterSet[field] and starterSet[field][sid] then
		return { free = true, starter = true }
	end
	if string.sub(sid, 1, 4) == "mon_" then
		local m = Looks.crownSet(string.sub(sid, 5))
		if m then
			return { crown = m.id, crownName = m.name }
		end
	end
	local special = SPECIAL[field] and SPECIAL[field][sid]
	if special then
		return table.clone(special)
	end
	local fs = fromSet[field] and fromSet[field][sid]
	if fs then
		return { rank = fs.rank, class = fs.cls, set = fs.name }
	end
	local def = findDef(field, id)
	if def and def.raid then
		-- (the raid sets' pieces: an A rank of that class, or Mana)
		return { rank = 5, class = def.cls, mana = 12 }
	end
	if field == "armor" then
		return { rank = ARMOR_RANK[sid] or 3 }
	elseif field == "aura" then
		return table.clone(AURA_RULE[sid] or { rank = 5 })
	elseif field == "eyeGlow" then
		return if sid == "blue" then { rank = 4 } else { rank = 5, mana = 5 }
	elseif field == "marks" then
		if sid == "crack" or sid == "third_eye" then
			return { rank = 5, mana = 4 }
		elseif sid == "runes" then
			return { rank = 4, mana = 3 }
		elseif sid == "war_paint" or sid == "tear" or sid == "mana_veins" then
			return { rank = 3, mana = 2 }
		end
		return { rank = 1, mana = 1 }
	elseif field == "hair" then
		return { mana = if string.sub(sid, 1, 2) == "k_" then 2 else 1 }
	elseif field == "back" then
		if BACK_GEAR[sid] then
			return { rank = BACK_GEAR[sid], mana = BACK_GEAR[sid] + 2 }
		end
		return { mana = if def and def.combat then 4 else 2 }
	elseif field == "headwear" then
		if def and def.combat then
			return { rank = 2, mana = 4 }
		end
		return { mana = 2 }
	elseif field == "top" then
		local g = def and def.group
		if g == "Everyday" then
			return { mana = 1 }
		elseif g == "Coats" or g == "Traditional" then
			return { mana = 3 }
		elseif g == "Robes" or g == "Combat" then
			return { rank = 1, mana = 3 }
		end
		return { mana = 2 }
	elseif field == "bottom" then
		if sid == "armored" or sid == "armored_skirt" or sid == "plate_legs" or sid == "chain_skirt" then
			return { rank = 2, mana = 3 }
		end
		return { mana = 1 }
	elseif field == "shoes" then
		if sid == "sabatons" or sid == "greaves" then
			return { rank = 3, mana = 4 }
		end
		return { mana = 1 }
	elseif field == "gloves" then
		if sid == "gauntlets" or sid == "claws" or sid == "rune_gauntlets" or sid == "shade_claws" or sid == "ward_gloves" then
			return { rank = 2, mana = 3 }
		end
		return { mana = 1 }
	end
	return { mana = 2 }
end

function Unlocks.rule(field: string, id: any): any
	local k = field .. ":" .. tostring(id)
	local r = ruleCache[k]
	if r == nil then
		r = ruleOf(field, id)
		if r.mana then
			r.won = r.mana * Unlocks.WON_PER_MANA
		end
		ruleCache[k] = r
	end
	return r
end

-- an accessory: its class at its grade's rank, or bought in a life's shop, or Mana
function Unlocks.accRule(id: string): any
	local k = "acc:" .. tostring(id)
	local r = ruleCache[k]
	if r == nil then
		local a = Accessories.find(id)
		local g = a and Accessories.GRADE_OF[a.grade] or 1
		r = { rank = g, class = if a and a.class ~= "any" then a.class else nil, shop = true, mana = g + 1 }
		r.won = r.mana * Unlocks.WON_PER_MANA
		ruleCache[k] = r
	end
	return r
end

function Unlocks.key(field: string, id: any): string
	return "r6:" .. field .. ":" .. tostring(id)
end
function Unlocks.accKey(id: string): string
	return "r6:acc:" .. tostring(id)
end
function Unlocks.setKey(cls: string, rank: any): string
	local letter = if type(rank) == "number" then Unlocks.RANKS[rank] else tostring(rank)
	return "r6set:" .. cls .. ":" .. tostring(letter)
end

function Unlocks.crownKey(id: string): string
	return "r6set:crown:" .. tostring(id)
end

function Unlocks.owns(owned: any, field: string, id: any): boolean
	if not GATED[field] or id == nil then
		return true
	end
	if Unlocks.rule(field, id).free then
		return true
	end
	return type(owned) == "table" and owned[Unlocks.key(field, id)] == true
end
function Unlocks.ownsAcc(owned: any, id: string): boolean
	return type(owned) == "table" and owned[Unlocks.accKey(id)] == true
end

function Unlocks.price(rule: any): (number?, number?)
	return rule.mana, rule.won
end

-- how to get it, in a few short words ("Reach C-rank as a Mage", "Age 18", "5 Mana")
function Unlocks.why(rule: any): string
	if rule.free then
		return "Free"
	end
	if rule.crown then
		return "Become the " .. rule.crownName
	end
	local parts = {}
	if rule.rank then
		local cls = rule.class and CLASS_NAMES[rule.class]
		table.insert(parts, "Reach " .. Unlocks.RANKS[rule.rank] .. "-rank" .. (if cls then " as a " .. cls else ""))
	end
	if rule.age then
		table.insert(parts, "Turn " .. rule.age)
	end
	if rule.career then
		table.insert(parts, "Work as: " .. tostring(rule.careerName or rule.career))
	end
	if rule.quest then
		table.insert(parts, "Journal: " .. tostring(rule.questName or rule.quest))
	end
	if rule.shop then
		table.insert(parts, "Buy it in a shop")
	end
	if rule.mana then
		table.insert(parts, rule.mana .. " Mana")
	end
	return table.concat(parts, ", or ")
end

-- the same on one short line for a small card: the first way to earn it, and its price
-- ("D-rank Ranger · 3 Mana", "Age 18 · 3 Mana", "Shop work · 1 Mana"); Unlocks.why says it all
function Unlocks.short(rule: any): string
	if rule.free then
		return "Free"
	end
	if rule.crown then
		return "Become the " .. rule.crownName
	end
	local way
	if rule.rank then
		local cls = rule.class and CLASS_NAMES[rule.class]
		way = Unlocks.RANKS[rule.rank] .. "-rank" .. (if cls then " " .. cls else "")
	elseif rule.age then
		way = "Age " .. rule.age
	elseif rule.career then
		way = tostring(rule.careerName or rule.career)
	elseif rule.quest then
		way = "Journal quest"
	elseif rule.shop then
		way = "Shop"
	end
	local price = if rule.mana then rule.mana .. " Mana" else nil
	if way and price then
		return way .. " · " .. price
	end
	return way or price or "Locked"
end

-- what a life has earned now -> the new pieces { field, id, name }, the new rank sets { cls, rank, name }
-- info = { rank, class, age, career, quests = { [id] = true }, bought = { accessory ids } }
function Unlocks.grant(owned: any, info: any): ({ any }, { any })
	local pieces, sets = {}, {}
	local rank = tonumber(info.rank) or 0
	local function give(field: string, id: any, name: string?)
		local k = Unlocks.key(field, id)
		if not owned[k] then
			owned[k] = true
			table.insert(pieces, { field = field, id = id, name = name or tostring(id) })
		end
	end
	-- the class's rank sets, whole, up to the rank reached
	if info.class and rank >= 1 then
		for _, g in Looks.GEAR_SETS or {} do
			local r = RANK_OF[g.rank] or 9
			if g.cls == info.class and r <= rank then
				local sk = Unlocks.setKey(g.cls, g.rank)
				if not owned[sk] then
					owned[sk] = true
					-- (one moment for the rank: each of the class's lines has a set at it)
					local count = if Looks.gearSets then #Looks.gearSets(g.cls, r) else 1
					table.insert(sets, { cls = g.cls, rank = r, name = g.name, count = math.max(count, 1) })
				end
				for _, f in SET_FIELDS do
					local id = g.look[f]
					if id ~= nil and id ~= "none" and not Unlocks.rule(f, id).free then
						local d = findDef(f, id)
						give(f, id, d and d.name)
					end
				end
			end
		end
	end
	-- the crown held: its whole outfit, for good (said by the crowning itself, not by a notice)
	local crown = Looks.crownSet(info.crown)
	if crown and not owned[Unlocks.crownKey(crown.id)] then
		owned[Unlocks.crownKey(crown.id)] = true
		for _, f in SET_FIELDS do
			local id = crown.look[f]
			if id ~= nil and id ~= "none" and not Unlocks.rule(f, id).free then
				owned[Unlocks.key(f, id)] = true
			end
		end
	end
	-- every other piece whose way the life has met
	for _, f in Unlocks.FIELDS do
		local list = Looks[Looks.FIELDS[f]]
		for _, d in list or {} do
			local r = Unlocks.rule(f, d.id)
			if not r.free and not r.set and not r.crown and not owned[Unlocks.key(f, d.id)] then
				local met = (r.rank ~= nil and r.class == nil and rank >= r.rank)
					or (r.rank ~= nil and r.class ~= nil and r.class == info.class and rank >= r.rank)
					or (r.age ~= nil and (tonumber(info.age) or 0) >= r.age)
					or (r.career ~= nil and info.career == r.career)
					or (r.quest ~= nil and type(info.quests) == "table" and info.quests[r.quest] == true)
				if met then
					give(f, d.id, d.name)
				end
			end
		end
	end
	-- accessories: the class's at the rank reached, and any bought in a shop
	for _, a in Accessories.list do
		local k = Unlocks.accKey(a.id)
		if not owned[k] then
			local r = Unlocks.accRule(a.id)
			local met = (r.class ~= nil and r.class == info.class and rank >= r.rank)
				or (r.class == nil and rank >= r.rank + 1)
				or (type(info.bought) == "table" and table.find(info.bought, a.id) ~= nil)
			if met then
				owned[k] = true
				table.insert(pieces, { field = "accessory", id = a.id, name = a.name })
			end
		end
	end
	return pieces, sets
end

-- a look with only what's owned (each locked piece back to a starter one) -> look, changed
function Unlocks.restrict(look: any, owned: any): (any, boolean)
	if type(look) ~= "table" then
		return look, false
	end
	local out = table.clone(look)
	local changed = false
	for _, f in Unlocks.FIELDS do
		local id = out[f]
		if id ~= nil and not Unlocks.owns(owned, f, id) then
            local def = if f=="hair" then "k_side_swept" else Looks.DEFAULT[f]
			out[f] = if def ~= nil and Unlocks.owns(owned, f, def) then def else STARTER[f][1]
			changed = true
		end
	end
	if type(out.accessories) == "table" then
		local keep = {}
		for _, id in out.accessories do
			if Unlocks.ownsAcc(owned, id) then
				table.insert(keep, id)
			else
				changed = true
			end
		end
		out.accessories = keep
	end
	return out, changed
end

-- every piece of a look owned (a player who had it before the unlocks came keeps it)
function Unlocks.grandfather(owned: any, look: any)
	if type(look) ~= "table" then
		return
	end
	for _, f in Unlocks.FIELDS do
		local id = look[f]
		if id ~= nil and not Unlocks.rule(f, id).free then
			owned[Unlocks.key(f, id)] = true
		end
	end
	for _, id in (if type(look.accessories) == "table" then look.accessories else {}) do
		if type(id) == "string" then
			owned[Unlocks.accKey(id)] = true
		end
	end
end

-- a look dealt from the starter set (a new player's first, the creator's RANDOM with nothing
-- else owned)
function Unlocks.starterLook(seed: number?): any
	local rng = Random.new(seed or 1)
	local look = table.clone(Looks.DEFAULT)
	look.accessories = {}
	for _, f in { "top", "bottom", "shoes", "face", "hair" } do
		local ids = STARTER[f]
		look[f] = ids[rng:NextInteger(1, #ids)]
	end
	-- (a first face that already looks like somebody: clear eyes in a real colour, an open mood)
	local function one(list: { string }): string return list[rng:NextInteger(1, #list)] end
	look.face = one({ "calm", "smile", "soft", "curious", "daring", "grin" })
	look.eyeShape = one({ "bright", "bright", "round", "almond", "gentle", "sharp", "bold", "lashes" })
	look.eyes = one({ "honey", "amber", "hazel", "brown", "green", "teal", "blue", "glacier", "violet", "grey" })
	look.brows = one({ "straight", "soft", "arched", "angled", "thick" })
	return look
end

-- (tools/avatar/gear_audit) how every option and every rank set can be reached
-- one piece a player doesn't have yet, out of those Mana can buy: { field, id, name, key }. Not given
-- here: the caller sets owned[key]. nil when they have every one.
function Unlocks.gift(owned: any, rng: any): any
	local list = {}
	for _, field in Unlocks.FIELDS do
		local of = Looks[Looks.FIELDS[field]]
		for _, d in (if type(of) == "table" then of else {}) do
			local rule = Unlocks.rule(field, d.id)
			if rule.mana and not rule.free and type(d.name) == "string" and not Unlocks.owns(owned, field, d.id) then
				table.insert(list, { field = field, id = d.id, name = d.name, key = Unlocks.key(field, d.id) })
			end
		end
	end
	return if #list > 0 then list[rng:NextInteger(1, #list)] else nil
end

function Unlocks.audit(): any
	local out = { starter = 0, rank = 0, age = 0, career = 0, feat = 0, mana = 0, free = 0, reachable = 0, total = 0, sets = 0 }
	for f, listName in Looks.FIELDS do
		local list = Looks[listName]
		for _, d in (if type(list) == "table" then list else {}) do
			out.total += 1
			local r = Unlocks.rule(f, d.id)
			local any = false
			if r.free then
				if r.starter then
					out.starter += 1
				else
					out.free += 1
				end
				any = true
			end
			for _, k in { "rank", "age", "career", "mana" } do
				if r[k] then
					out[k] += 1
					any = true
				end
			end
			if r.quest then
				out.feat += 1
				any = true
			end
			if any then
				out.reachable += 1
			end
		end
	end
	for _ in Looks.GEAR_SETS or {} do
		out.sets += 1
	end
	out.accessories = #Accessories.list
	return out
end

return Unlocks
