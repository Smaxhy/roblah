--[[
	WHAT A FALLEN MONARCH LEAVES BEHIND (the Monarch Invasion, BitLeveling, ORIGINAL items): armor, weapons
	and moves of the Monarch's own. They come from nowhere else: no Gate, no shop and no bench has them.
	Plain data and small sums, no Roblox globals and nothing required: the lists of the game read it.

		ARMOR    a set for each Monarch and each class: twenty-four, five pieces each (shoulders, arms, chest,
		         legs and an aura that floats behind you), S grade. In numbers each is the best set there already
		         is for that class (TWIN), so nobody gets stronger than the rules allow: what is new is how it
		         looks, and what it lets you do.                        -> Hunter/BodyGear
		WEAPONS  one for each Monarch and each class: twenty-four, S grade. Their bodies are the families'
		         own models in the Monarch's colours.                   -> Hunter/WeaponsMore, WeaponTraits
		MOVES    three for each Monarch, what it did to you itself. They are yours while you hold one of its
		         weapons, or wear four pieces of one of its sets.       -> Hunter/Abilities_Weapons, MovePlays

		Regalia.sets(base)                 the twenty-four sets, as Hunter/BodyGear writes them
		Regalia.WEAPONS, BUFFS, PASSIVE    as Hunter/WeaponsMore and Hunter/WeaponTraits write them
		Regalia.gifts()                    each Monarch's own passive, one for each class: rows of WeaponTraits.LIST
		Regalia.MOVES                      as Hunter/Abilities_Weapons writes them
		Regalia.holds(gear)                { [monarch] = true }: whose moves this gear opens
		Regalia.roll(rand, lord, class, have) -> { kind = "armor" | "weapon", id }: something of this
		                                   Monarch's for this class that you don't have yet (else nil)
]]
local Regalia = {}

Regalia.CLASSES = { "fighter", "mage", "assassin", "ranger", "tanker", "healer" }

local function rgb(r: number, g: number, b: number): { number }
	return { r, g, b }
end

-- ════════════════════════════ WHO IT CAME FROM ════════════════════════════
-- of        what everything of theirs is called after
-- color, glow   the plates, and the light in them (effects and garb: { r, g, b })
-- element   of its moves; cold: of its weapons, where that has another name (Hunter/Weapons knows no water)
-- says      a line for each place on the body
Regalia.FROM = {
	{ id = "corrow", of = "the Last Bell", name = "Corrow", color = rgb(222, 168, 72), glow = rgb(255, 238, 178), element = "holy", line = "Cast from the bell that came down over the city, and broke there.", says = {
		shoulders = "Tap one and it hums for an hour.",
		arms = "It pulls a little tighter just before something heavy lands.",
		chest = "It is still warm from the last toll.",
		legs = "Every step rings. You learn to like it.",
		aura = "It turns without a sound. That is the strange part.",
	} },
	{ id = "isaura", of = "Glass Rain", name = "Isaura", color = rgb(124, 176, 226), glow = rgb(232, 248, 255), element = "frost", line = "Picked up from the street the morning after it rained glass.", says = {
		shoulders = "Rain that landed and never melted.",
		arms = "You can see your own pulse through it.",
		chest = "There is a face in the glass. It is yours now.",
		legs = "They chime when you run.",
		aura = "It is always falling, and never lands.",
	} },
	{ id = "marrowen", of = "the Red Harvest", name = "Marrowen", color = rgb(150, 36, 48), glow = rgb(255, 150, 140), element = "fire", line = "Cut from a field that stood in the middle of the road for one hour.", says = {
		shoulders = "Red grass grows on them in spring.",
		arms = "Tied the way reapers tie it, so no sleeve gets in the way.",
		chest = "Her coat, cut again to fit you.",
		legs = "Good for long fields and long fights.",
		aura = "It sways, even when there is no wind.",
	} },
	{ id = "saverne", of = "the Drowned Crown", name = "Saverne", color = rgb(52, 122, 122), glow = rgb(140, 244, 226), element = "water", cold = "frost", line = "The tide went out and left it on the steps of the station.", says = {
		shoulders = "Bronze, from a crown that was too heavy to lift.",
		arms = "One link of the chain that let go of him.",
		chest = "It keeps one breath for you, in case.",
		legs = "They are always a little wet.",
		aura = "A small piece of the sea. It goes where you go.",
	} },
}
Regalia.byId = {} :: { [string]: any }
for i, f in Regalia.FROM do
	f.index = i
	Regalia.byId[f.id] = f
end

-- ════════════════════════════ ARMOR ════════════════════════════
-- what each class wears: { the set's name, whose numbers it has (Hunter/BodyGear), the five pieces { name, model } }
Regalia.WEAR = {
	fighter = { "Warplates", "sunforge", { shoulders = { "Spiked Pads", "pad_spike" }, arms = { "War Bracer", "band_plate" }, chest = { "War Harness", "rig_harness" }, legs = { "Hip Guard", "thigh_holster" }, aura = { "Sword Fan", "aura_swords" } } },
	mage = { "Vestments", "ninth_sky", { shoulders = { "Crystal Pads", "pad_crystal" }, arms = { "Arm Coil", "band_coil" }, chest = { "Heart", "rig_core" }, legs = { "Vials", "thigh_vials" }, aura = { "Shards", "aura_shards" } } },
	assassin = { "Night Rig", "quiet_moon", { shoulders = { "Shawl", "pad_cloth" }, arms = { "Arm Scarf", "band_scarf" }, chest = { "Knife Rig", "rig_knives" }, legs = { "Thigh Knives", "thigh_knives" }, aura = { "Moons", "aura_orbit" } } },
	ranger = { "Hunting Rig", "quiet_moon", { shoulders = { "Leaf Pads", "pad_leaf" }, arms = { "Wing Band", "band_wing" }, chest = { "Bandolier", "rig_bandolier" }, legs = { "Pouches", "thigh_pouches" }, aura = { "Wings", "aura_wings" } } },
	tanker = { "Rampart", "world_pillar", { shoulders = { "Shield Pads", "pad_round" }, arms = { "Arm Strap", "band_strap" }, chest = { "Breastplate", "rig_guard" }, legs = { "Greaves", "thigh_plate" }, aura = { "Standing Shields", "aura_plates" } } },
	healer = { "Raiment", "white_harbour", { shoulders = { "Fur Mantle", "pad_fur" }, arms = { "Beads", "band_beads" }, chest = { "Mending Straps", "rig_cross" }, legs = { "Leg Wrap", "thigh_wrap" }, aura = { "Halo", "aura_halo" } } },
}
Regalia.PLACES = { "shoulders", "arms", "chest", "legs", "aura" }
Regalia.NEED = 4 -- (pieces of one Monarch's worn, and its moves are yours)

function Regalia.setId(lord: string, class: string): string
	return lord .. "_" .. class
end
-- (every id starts with the Monarch's name: "wr_corrow_fighter_arms", "corrow_the_striker")
local function idOf(lord: string, class: string, slot: string): string
	return lord .. "_" .. class .. "_" .. slot
end
Regalia.PIECES = {} :: { [string]: { [string]: { string } } } -- [monarch][class] = the five ids
Regalia.LORD_OF_PIECE = {} :: { [string]: string }
for _, f in Regalia.FROM do
	Regalia.PIECES[f.id] = {}
	for _, class in Regalia.CLASSES do
		local ids = {}
		for _, slot in Regalia.PLACES do
			local id = "wr_" .. idOf(f.id, class, slot)
			table.insert(ids, id)
			Regalia.LORD_OF_PIECE[id] = f.id
		end
		Regalia.PIECES[f.id][class] = ids
	end
end

-- the sets as rows of Hunter/BodyGear.SETS. base: that list; each takes the numbers of its twin in it, so
-- a mix of pieces can never add up to more than one of the best sets there are (tests/body_gear_check)
function Regalia.sets(base: { any }): { any }
	local twin = {}
	for _, s in base do
		twin[s[1]] = s
	end
	local out = {}
	for _, f in Regalia.FROM do
		for _, class in Regalia.CLASSES do
			local w = Regalia.WEAR[class]
			local t = twin[w[2]]
			local pieces = {}
			for _, p in t[14] do
				local mine = w[3][p[1]]
				table.insert(pieces, { p[1], mine[1] .. " of " .. f.of, mine[2], p[4], f.says[p[1]], idOf(f.id, class, p[1]) })
			end
			table.insert(out, {
				Regalia.setId(f.id, class), w[1] .. " of " .. f.of, string.format("Four pieces lend you %s's own three moves.", f.name), t[4], t[5], class, t[7], t[8], f.color, f.glow, f.line, {}, t[13], pieces,
				-- (who it comes from, and whose numbers it has)
				from = "monarch", lord = f.id, twin = t[1],
			})
		end
	end
	return out
end

-- ════════════════════════════ WEAPONS ════════════════════════════
local GOLD, SILVER, BRONZE = rgb(255, 210, 90), rgb(222, 226, 236), rgb(196, 150, 92)
local PAINT = {
	corrow = { rgb(236, 190, 98), rgb(44, 42, 54), GOLD, rgb(255, 244, 204) },
	isaura = { rgb(206, 232, 250), rgb(54, 70, 118), SILVER, rgb(150, 218, 255) },
	marrowen = { rgb(196, 70, 74), rgb(66, 42, 44), rgb(228, 196, 160), rgb(255, 110, 112) },
	saverne = { rgb(92, 158, 152), rgb(34, 62, 80), BRONZE, rgb(120, 236, 220) },
}
-- class, id, name, family, the family's own sizes, its buff { name, kind, numbers? } (Hunter/WeaponBuffs), and
-- what is written on it. Its passive is its Monarch's: GIFTS below
local ARMS = {
	corrow = {
		{ "fighter", "bells_tongue", "The Bell's Tongue", "greatsword", { len = 4.9, width = 0.9 }, { "One More Toll", "finisher" }, "It hung in the middle of the last bell. Swing it and something far away answers." },
		{ "mage", "toll_and_answer", "Toll and Answer", "twinorbs", {}, { "The Answer", "nova", { every = 3 } }, "Two bells with no mouths. One asks, the other one knows." },
		{ "assassin", "bellringers_rope", "The Bellringer's Rope", "chainblade", {}, { "Pulled Rope", "echo", { chance = 0.3 } }, "It used to ring the bell. The knot at the end is a blade now." },
		{ "ranger", "two_rims", "Two Rims", "chakram", {}, { "Rolling Rim", "chain", { arcs = 3 } }, "The rim broke in two clean rings. They come back when they are done." },
		{ "tanker", "the_striker", "The Striker", "mace", {}, { "Ring the Wall", "ward" }, "Whatever it hits, that is the bell now." },
		{ "healer", "quiet_bell", "The Quiet Bell", "bell", {}, { "Soft Hour", "lifesteal" }, "The only piece of the last bell that never rang for the end of anything." },
	},
	isaura = {
		{ "fighter", "long_rain", "Long Rain", "spear", { len = 6.4 }, { "Through the Drop", "mark" }, "One line of rain that forgot to stop being glass." },
		{ "mage", "face_in_the_glass", "The Face in the Glass", "prism", {}, { "Looking Back", "crit" }, "Hold it to the light. Somebody holds it back." },
		{ "assassin", "two_drops", "Two Drops", "daggers", { len = 1.4 }, { "The Second Drop", "echo", { chance = 0.3 } }, "They fell side by side and landed in your hands." },
		{ "ranger", "first_drop", "First Drop", "longbow", { len = 5.3 }, { "Long Fall", "precision" }, "The first one is always the one you hear." },
		{ "tanker", "window_and_rain", "The Window and the Rain", "shieldspear", {}, { "Behind the Glass", "ward" }, "One keeps the weather out. The other one is the weather." },
		{ "healer", "dry_under_glass", "Dry Under Glass", "parasol", {}, { "Out of the Rain", "ward" }, "There is room under it for one more. There always is." },
	},
	marrowen = {
		{ "fighter", "the_last_row", "The Last Row", "scythe", { len = 6 }, { "Clean Cut", "execute", { below = 0.2 } }, "It leans to the left. So does everything it passes." },
		{ "mage", "reapers_almanac", "The Reaper's Almanac", "tome", {}, { "Sowing Day", "nova", { every = 3 } }, "It says when to plant and when to cut. It has a page for today." },
		{ "assassin", "left_then_right", "Left, Then Right", "sickles", {}, { "Then Right", "haste" }, "In that order. She was very strict about it." },
		{ "ranger", "planting_stakes", "Planting Stakes", "javelin", { len = 5 }, { "It Takes Root", "mark" }, "Throw one. Something red comes up where it lands." },
		{ "tanker", "scarecrows_arm", "The Scarecrow's Arm", "glaive", {}, { "Nothing Gets By", "ward" }, "It stood in the field all night, every night, and never complained." },
		{ "healer", "one_white_flower", "The One White Flower", "lotus", {}, { "Late Bloom", "lifesteal" }, "It grew in the red field. Marrowen always walked around it." },
	},
	saverne = {
		{ "fighter", "low_water", "Low Water", "trident", { len = 6 }, { "Dead Calm", "finisher" }, "It was at the bottom so long that the bottom misses it." },
		{ "mage", "sea_above", "The Sea Above", "staff", { len = 5.6 }, { "Rising Water", "mana" }, "Lift it and look up. Now you know what the fish see." },
		{ "assassin", "anchor_hooks", "Anchor Hooks", "hookswords", {}, { "Snagged", "haste" }, "Two small anchors, filed very sharp by somebody with time." },
		{ "ranger", "harbor_harpoon", "The Harbor Harpoon", "arbalest", {}, { "On the Line", "precision" }, "For things that are too big to pull in, and too close to leave." },
		{ "tanker", "small_anchor", "The Small Anchor", "flail", {}, { "Hold Fast", "ward" }, "He carried the big one. This one is for people." },
		{ "healer", "breath_of_air", "A Breath of Air", "vessel", {}, { "Breathe Out", "lifesteal" }, "The last air from a sunken bell. It never quite runs out." },
	},
}

-- ════════════════════════════ GIFTS ════════════════════════════
-- What each Monarch leaves in its weapons: one passive for each of the four, the same in all six of its weapons
-- to look at, and for each class in its own way (rows of Hunter/WeaponTraits, so: three ranks, `v` the number at
-- each, %s where it goes; carried out by server/HunterLive/Invasion/Gifts, drawn by client/Invasion/Gifts).
--   corrow    a bell hangs over you. Three swings and it rings                        need: how many
--   isaura    a drop of glass grows over the foe you strike. At six it comes down     need, last: how long it hangs
--   marrowen  a red seed in the street. A breath later the grass is up                wait, radius, cd: between two
--   saverne   the water rises round your feet. At ten it is high tide                 need, last: how long it stays
-- What strikes in them is a share of one plain blow, under the same ceiling as any blow.
Regalia.GIFT = {
	corrow = { name = "Third Toll", need = 3, cd = 0.35, class = {
		fighter = { v = { 1, 1.3, 1.65 }, pct = true, radius = 14, text = "String enders and moves that land swing a bell over you. The third rings it: %s of a blow to everything within 14 studs." },
		mage = { v = { 0.9, 1.15, 1.5 }, pct = true, radius = 12, text = "String enders and moves that land swing a bell over you. The third rings it over your foe: %s of a blow to all within 12 studs of it." },
		assassin = { v = { 1.1, 1.4, 1.75 }, pct = true, text = "String enders and moves that land swing a bell over you. The third rings it right over your foe: %s of a blow to it alone." },
		ranger = { v = { 0.8, 1.05, 1.35 }, pct = true, reach = 26, text = "String enders and moves that land swing a bell over you. The third rings through your foe and on through two more: %s of a blow each." },
		tanker = { v = { 0.08, 0.105, 0.135 }, pct = true, radius = 13, last = 6, text = "String enders and moves that land swing a bell over you. The third throws back what is near, and you get a barrier of %s of your Health." },
		healer = { v = { 0.045, 0.06, 0.075 }, pct = true, radius = 25, cd = 0.8, text = "Heals, string enders and moves that land swing a bell over you. The third rings softly: %s of their Health for everyone within 25 studs." },
	} },
	isaura = { name = "The Drop Above", need = 6, last = 7, class = {
		fighter = { v = { 0.9, 1.2, 1.5 }, pct = true, text = "Every blow grows a drop of glass over that foe. The sixth brings it down, for %s of a blow." },
		mage = { v = { 0.75, 0.95, 1.25 }, pct = true, radius = 9, text = "Blows grow a drop of glass over a foe, moves twice as fast. At six it comes down: %s of a blow to all within 9 studs." },
		assassin = { v = { 0.65, 0.85, 1.05 }, pct = true, dash = 2, text = "Blows grow a drop of glass over a foe, twice as fast for two seconds after a dash. At six it comes down, for %s of a blow." },
		ranger = { v = { 0.45, 0.6, 0.75 }, pct = true, from = 22, text = "Blows grow a drop of glass over a foe, twice as fast from 22 studs away. At six it comes down, for %s of a blow." },
		tanker = { v = { 0.9, 1.2, 1.5 }, pct = true, slow = 2.5, text = "Your blows grow a drop of glass over a foe, and so do its blows on you. At six it comes down, for %s of a blow, and slows it." },
		healer = { v = { 0.05, 0.065, 0.085 }, pct = true, radius = 25, hit = 0.6, text = "Blows and heals grow a drop of glass over a foe. At six it comes down hard, and the most hurt Hunter near you gets %s of their Health." },
	} },
	marrowen = { name = "What You Sow", wait = 1, radius = 7, cd = 2.2, class = {
		fighter = { v = { 1, 1.3, 1.65 }, pct = true, text = "String enders sow a red seed under the foe. A second later the grass is up: %s of a blow to everything within 7 studs." },
		mage = { v = { 0.7, 0.9, 1.15 }, pct = true, text = "Moves that land sow a red seed under the foe. A second later the grass is up: %s of a blow to everything within 7 studs." },
		assassin = { v = { 1.1, 1.45, 1.85 }, pct = true, text = "A dash sows a red seed where you were. A second later the grass is up: %s of a blow to everything within 7 studs." },
		ranger = { v = { 0.7, 0.9, 1.15 }, pct = true, text = "Crits sow a red seed under the foe. A second later the grass is up: %s of a blow to everything within 7 studs." },
		tanker = { v = { 0.6, 0.8, 1 }, pct = true, slow = 1.5, text = "Whoever strikes you stands on a red seed. A second later the grass is up: %s of a blow to all within 7 studs, and it holds them." },
		healer = { v = { 0.7, 0.9, 1.15 }, pct = true, share = 0.02, text = "A heal sows a white flower at their feet. A second later it opens: %s of a blow to foes within 7 studs, and a little Health for friends." },
	} },
	saverne = { name = "High Tide", need = 10, last = 5, class = {
		fighter = { v = { 0.22, 0.28, 0.36 }, pct = true, text = "Blows that land raise the water round you. At ten it is high tide for five seconds: you hit %s harder." },
		mage = { v = { 0.04, 0.05, 0.065 }, pct = true, text = "Blows that land raise the water round you. At ten it is high tide for five seconds: every move gives back %s of your MP." },
		assassin = { v = { 0.1, 0.13, 0.16 }, pct = true, text = "Blows that land raise the water round you. At ten it is high tide for five seconds: every blow counts as from behind and lands %s harder." },
		ranger = { v = { 0.25, 0.32, 0.4 }, pct = true, reach = 20, cd = 0.35, text = "Blows that land raise the water round you. At ten it is high tide for five seconds: each blow sends a wave over your foe and the next one, for %s of a blow." },
		tanker = { v = { 0.2, 0.26, 0.33 }, pct = true, text = "Blows that land, and blows you take, raise the water round you. At ten it is high tide for five seconds: you take %s less." },
		healer = { v = { 0.22, 0.28, 0.36 }, pct = true, text = "Blows and heals raise the water round you. At ten it is high tide for five seconds: your heals do %s more." },
	} },
}
-- THE LID on all of them: from these gifts one foe takes at most `second` of a blow each second, and at most
-- `most` at one time. (A Hunter's own blows are about 2.6 a second: tests/regal_gifts_check)
Regalia.LID = { second = 0.6, most = 3 }
function Regalia.giftId(lord: string, class: string): string
	return "gift_" .. lord .. "_" .. class
end
-- the twenty-four of them, as Hunter/WeaponTraits writes them
function Regalia.gifts(): { any }
	local out = {}
	for _, f in Regalia.FROM do
		local g = Regalia.GIFT[f.id]
		for _, class in Regalia.CLASSES do
			local row = table.clone(g.class[class])
			for k, v in g do
				if k ~= "class" and row[k] == nil then
					row[k] = v
				end
			end
			row.id, row.regal, row.class, row.element = Regalia.giftId(f.id, class), f.id, class, f.element
			table.insert(out, row)
		end
	end
	return out
end

Regalia.WEAPONS = {} :: { any }
Regalia.BUFFS = {} :: { [string]: any }
Regalia.PASSIVE = {} :: { [string]: string }
Regalia.LORD_OF = {} :: { [string]: string } -- a weapon's id -> whose it was
Regalia.ARM = {} :: { [string]: { [string]: string } } -- [monarch][class] = its weapon's id
for _, f in Regalia.FROM do
	Regalia.ARM[f.id] = {}
	for _, a in ARMS[f.id] do
		local id = f.id .. "_" .. a[2]
		table.insert(Regalia.WEAPONS, { id = id, name = a[3], family = a[4], grade = 6, element = f.cold or f.element, c = PAINT[f.id], p = a[5], desc = a[7], unique = true, lord = f.id })
		Regalia.BUFFS[id] = a[6]
		Regalia.PASSIVE[id] = Regalia.giftId(f.id, a[1])
		Regalia.LORD_OF[id] = f.id
		Regalia.ARM[f.id][a[1]] = id
	end
end

-- ════════════════════════════ MOVES ════════════════════════════
-- (C-rank for the first, B for the second, A for the third) three of each Monarch's own attacks, for whoever holds what it left: rows of Hunter/Abilities. How each one
-- plays is a line in Hunter/MovePlays
Regalia.MOVES = {
	{ base = { class = "any", regalia = "corrow", group = "weapon", element = "holy" }, rows = {
		{ "reg_falling_bells", "Falling Bells", "Q", 3, "meteor", "Bells of light fall where you point.", {} },
		{ "reg_three_tolls", "Three Tolls", "R", 4, "nova", "Three rings of sound, each one wider.", {} },
		{ "reg_last_bell", "The Last Bell", "G", 5, "shockwave", "You ring it. The whole street hears.", {} },
	} },
	{ base = { class = "any", regalia = "isaura", group = "weapon", element = "frost" }, rows = {
		{ "reg_glass_rain", "Glass Rain", "Q", 3, "rain", "Panes of glass turn round you, then fall.", {} },
		{ "reg_walls_of_glass", "Walls of Glass", "R", 4, "wall", "Three walls of glass, and nobody walks out.", {} },
		{ "reg_sky_shatters", "The Sky Shatters", "G", 5, "meteor", "A piece of the sky comes down and breaks.", {} },
	} },
	{ base = { class = "any", regalia = "marrowen", group = "weapon", element = "fire" }, rows = {
		{ "reg_left_then_right", "Left, Then Right", "Q", 3, "slash", "You cut one side. She cuts the other.", {} },
		{ "reg_red_seeds", "Red Seeds", "R", 4, "pillar", "Red seeds in the ground. They wait for you.", {} },
		{ "reg_last_harvest", "The Last Harvest", "G", 5, "nova", "One long cut, all the way round.", {} },
	} },
	{ base = { class = "any", regalia = "saverne", group = "weapon", element = "water" }, rows = {
		{ "reg_the_anchor", "The Anchor", "Q", 3, "smite", "Throw the anchor, and haul in what it caught.", {} },
		{ "reg_whirlpool", "The Whirlpool", "R", 4, "implode", "The street turns, and everything on it.", {} },
		{ "reg_sea_above", "The Sea Above", "G", 5, "wave", "The sea comes down one street.", {} },
	} },
}

-- whose moves this gear opens: a weapon of theirs in hand, or four pieces of theirs worn.
-- gear: a life's { slot = id } (a weapon's id there is "w_<its own id>_<stars>...": Hunter/Weapons.gearId)
function Regalia.holds(gear: any): { [string]: boolean }
	local out = {}
	if type(gear) ~= "table" then
		return out
	end
	local base = type(gear.weapon) == "string" and string.match(gear.weapon, "^w_(.-)_%d") or nil
	if base and Regalia.LORD_OF[base] then
		out[Regalia.LORD_OF[base]] = true
	end
	local n = {}
	for _, slot in Regalia.PLACES do
		local lord = type(gear[slot]) == "string" and Regalia.LORD_OF_PIECE[gear[slot]] or nil
		if lord then
			n[lord] = (n[lord] or 0) + 1
			if n[lord] >= Regalia.NEED then
				out[lord] = true
			end
		end
	end
	return out
end

-- one thing of this Monarch's for this class: a weapon one time in four, else a piece of the set; never one
-- they have. have(kind, id): do they?   young: they can't wear S-grade armor yet (Wearables.requires), so it is
-- the weapon more often: that they can hold today
function Regalia.roll(rand: () -> number, lord: string, class: string, have: (string, string) -> boolean, young: boolean?): any
	local arm = Regalia.ARM[lord] and Regalia.ARM[lord][class]
	local left = {}
	for _, id in (Regalia.PIECES[lord] or {})[class] or {} do
		if not have("armor", id) then
			table.insert(left, id)
		end
	end
	local arms = arm ~= nil and not have("weapon", arm)
	if arms and (rand() < (if young then 0.6 else 0.25) or #left == 0) then
		return { kind = "weapon", id = arm }
	end
	if #left == 0 then
		return nil
	end
	return { kind = "armor", id = left[math.clamp(math.floor(rand() * #left) + 1, 1, #left)] }
end

return Regalia
