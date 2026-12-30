--[[
	THE KETTLEKIN'S ATTACKS (BitLeveling, shared; the lava arc, docs/LAVA_ARC.md): written as the Night Carnival's are
	(Hunter/CarnivalAttacks says what each word means), landed by the same server/HunterLive/CarnivalMoves, marked by
	the same client/CarnivalFx, drawn by client/LavaFx. What you see on the floor is what hits.

		LavaAttacks.LIST[id], .BY[kind], .of(kind) -> { id }     as CarnivalAttacks'
	Those of a kind that its own way of fighting starts (server/HunterLive/LavaKinWays: a drum's three beats, a moth's
	last flash) are `held`: `of` leaves them out, nothing else would ever start them.

	They read like the mountain: what is round and orange burns where it lands, what is long comes at you, what is a
	ring leaves its middle free. An ice or a water move puts out any pool (server/HunterLive/IslandLava.cold).
]]
local Show = require(script.Parent:WaitForChild("CarnivalAttacks")) :: any
local Attacks = {}

local LIST: { [string]: any } = {}
local BY: { [string]: { string } } = {}
Attacks.LIST = LIST
Attacks.BY = BY
Attacks.HELD = {} :: { string }

local C = {
	hot = { 255, 206, 92 }, lava = { 255, 138, 44 }, red = { 214, 66, 30 }, crust = { 150, 134, 128 }, ash = { 196, 186, 178 },
	steam = { 226, 236, 240 }, copper = { 214, 136, 80 }, sea = { 84, 190, 180 }, bone = { 240, 228, 200 },
	amber = { 240, 164, 62 }, teal = { 70, 180, 172 }, plum = { 176, 84, 134 }, mirror = { 210, 230, 238 }, dusk = { 150, 160, 190 },
}
Attacks.COLORS = C

local function A(by: string, id: string, name: string, shape: string, size: any, t: number, c1: any, c2: any, o: any)
	local a = o
	a.look = "kv_" .. a.look
	a.id, a.by, a.name, a.shape, a.t, a.c = "kv_" .. id, by, name, shape, t, { c1, c2 }
	for k, v in size do
		a[k] = v
	end
	if shape == "circle" and not a.at then
		a.at = "you"
	end
	a.mult = a.mult or 1.3
	a.cd = a.cd or 8
	assert(not LIST[a.id], "two attacks called " .. a.id)
	LIST[a.id] = a
	BY[by] = BY[by] or {}
	table.insert(if a.held then Attacks.HELD else BY[by], a.id)
end

-- ── what the mountain made ──
A("kk_slagling", "spit", "Hot Spit", "circle", { r = 3.5 }, 0.95, C.lava, C.red, { range = 22, mult = 1.1, cd = 7, pool = { 3, 1, 0.3 }, status = "burn", look = "spit" })
A("kk_slagling", "hop", "Belly Flop", "circle", { r = 4 }, 0.8, C.hot, C.crust, { go = "stamp", range = 13, mult = 1.3, cd = 6, look = "stomp" })

A("kk_crustback", "hammer", "Hammer Claw", "circle", { r = 6 }, 1.05, C.crust, C.lava, { go = "stamp", range = 15, mult = 1.6, cd = 6, status = "stun", look = "hammer" })
A("kk_crustback", "scuttle", "Shell Rush", "line", { len = 24, wide = 6 }, 1.2, C.lava, C.crust, { go = "run", mult = 1.5, cd = 9, look = "scrape" })
A("kk_crustback", "snap", "Shield Shove", "cone", { len = 10, angle = 100 }, 0.85, C.crust, C.bone, { mult = 1.3, cd = 7, look = "shove" })

A("kk_candlewing", "dive", "Moth Dive", "line", { len = 22, wide = 4 }, 1.0, C.lava, C.hot, { go = "run", dive = true, mult = 1.4, cd = 7, status = "burn", look = "streak" })
A("kk_candlewing", "drip", "Hot Wax", "circle", { r = 5 }, 1.15, C.hot, C.bone, { range = 26, mult = 1.1, cd = 8, pool = { 4, 0.9, 0.3 }, status = "burn", look = "spit" })
A("kk_candlewing", "flash", "Last Light", "circle", { r = 13 }, 1.7, C.hot, C.lava, { at = "self", mult = 2.2, cd = 60, status = "blind", look = "flare", held = true })

A("kk_tumbler", "roll", "Rock Ride", "line", { len = 40, wide = 7 }, 1.3, C.lava, C.crust, { go = "run", mult = 1.7, cd = 8, status = "stun", look = "roll" })
A("kk_tumbler", "gravel", "Gravel Kick", "cone", { len = 17, angle = 60 }, 0.95, C.crust, C.lava, { mult = 1.2, cd = 6, look = "stones" })

A("kk_slaghulk", "ladle", "Full Ladle", "circle", { r = 9 }, 1.45, C.lava, C.red, { range = 26, mult = 1.6, cd = 8, pool = { 4, 1, 0.35 }, status = "burn", look = "splash" })
A("kk_slaghulk", "set", "Setting Weight", "ring", { inner = 7, r = 17 }, 1.55, C.crust, C.lava, { mult = 1.6, cd = 10, status = "stun", look = "quake" })
A("kk_slaghulk", "pour", "Slow Pour", "line", { len = 30, wide = 8 }, 1.6, C.red, C.hot, { follow = 0.45, mult = 1.5, cd = 9, status = "burn", look = "lavaline" })

A("kk_cindereel", "leap", "Lava Leap", "circle", { r = 7 }, 1.25, C.lava, C.hot, { go = "leap", follow = 0.5, range = 44, mult = 1.7, cd = 8, status = "burn", look = "splash" })
A("kk_cindereel", "lash", "Tail Lash", "cone", { len = 16, angle = 120 }, 0.95, C.red, C.crust, { mult = 1.3, cd = 6, look = "lash" })
A("kk_cindereel", "stream", "River Spit", "line", { len = 34, wide = 5 }, 1.3, C.hot, C.lava, { follow = 0.5, mult = 1.5, cd = 9, status = "burn", look = "lavaline" })

A("kk_ashcoat", "pounce", "Out of the Ash", "circle", { r = 6 }, 0.85, C.ash, C.lava, { go = "leap", follow = 0.35, range = 30, mult = 1.6, cd = 7, status = "bleed", look = "pounce" })
A("kk_ashcoat", "rake", "Glass Teeth", "cone", { len = 10, angle = 90 }, 0.7, C.bone, C.ash, { hits = 2, gap = 0.22, mult = 0.9, cd = 5, status = "bleed", look = "claws" })
A("kk_ashcoat", "coat", "Shake the Coat", "circle", { r = 11 }, 1.1, C.ash, C.crust, { at = "self", mult = 0.7, cd = 14, status = "blind", look = "ash" })

-- ── what Lowharbor left ──
A("kk_paneknight", "thrust", "Splinter Thrust", "line", { len = 17, wide = 4 }, 0.8, C.amber, C.plum, { follow = 0.4, mult = 1.5, cd = 5, status = "bleed", look = "shard" })
A("kk_paneknight", "panes", "Broken Window", "cone", { len = 20, angle = 85 }, 1.2, C.teal, C.amber, { mult = 1.4, cd = 8, status = "bleed", look = "panes" })
A("kk_paneknight", "press", "Shield Press", "line", { len = 22, wide = 8 }, 1.3, C.plum, C.mirror, { go = "run", mult = 1.6, cd = 10, status = "stun", look = "shove" })

A("kk_lamplighter", "relight", "Light It Again", "circle", { r = 7 }, 1.6, C.hot, C.sea, { at = "ally", mend = 0.28, mult = 0.8, cd = 8, look = "relight" })
A("kk_lamplighter", "wick", "Long Wick", "line", { len = 32, wide = 3 }, 1.15, C.hot, C.copper, { follow = 0.55, mult = 1.3, cd = 6, status = "burn", look = "wick" })
A("kk_lamplighter", "oil", "Lamp Oil", "circle", { r = 7 }, 1.35, C.copper, C.lava, { range = 34, mult = 1.1, cd = 10, pool = { 5, 0.9, 0.32 }, status = "burn", look = "splash" })

A("kk_whistlepot", "spout", "Spout", "cone", { len = 20, angle = 55 }, 1.15, C.steam, C.copper, { hits = 3, gap = 0.3, mult = 0.65, cd = 7, status = "burn", look = "steam" })
A("kk_whistlepot", "boilover", "Boil Over", "ring", { inner = 4, r = 13 }, 1.4, C.steam, C.lava, { mult = 1.4, cd = 9, status = "burn", look = "steamring" })
A("kk_whistlepot", "lid", "Flying Lid", "line", { len = 36, wide = 5 }, 1.25, C.copper, C.steam, { follow = 0.5, mult = 1.5, cd = 9, status = "stun", look = "lid" })

A("kk_hookhand", "haul", "Haul In", "line", { len = 34, wide = 4 }, 1.1, C.sea, C.copper, { follow = 0.45, mult = 1.3, cd = 8, pull = 22, look = "hook" })
A("kk_hookhand", "boots", "Lead Boots", "circle", { r = 9 }, 1.2, C.copper, C.crust, { at = "self", mult = 1.6, cd = 7, status = "stun", look = "quake" })
A("kk_hookhand", "hose", "Torn Hose", "cone", { len = 18, angle = 60 }, 1.1, C.lava, C.hot, { hits = 2, gap = 0.4, mult = 0.9, cd = 9, status = "burn", look = "torch" })

A("kk_thumper", "sticks", "Two Sticks", "circle", { r = 7 }, 0.95, C.bone, C.lava, { range = 17, hits = 2, gap = 0.4, mult = 1, cd = 5, look = "beat" })
A("kk_thumper", "march", "Quick March", "line", { len = 28, wide = 8 }, 1.4, C.copper, C.lava, { go = "run", mult = 1.6, cd = 10, status = "stun", look = "shove" })
A("kk_thumper", "beat1", "First Beat", "circle", { r = 9 }, 0.9, C.hot, C.lava, { at = "self", mult = 1.4, look = "beat", held = true })
A("kk_thumper", "beat2", "Second Beat", "ring", { inner = 9, r = 18 }, 0.9, C.lava, C.red, { mult = 1.4, look = "beat", held = true })
A("kk_thumper", "beat3", "Third Beat", "ring", { inner = 18, r = 28 }, 0.9, C.red, C.hot, { mult = 1.4, look = "beat", held = true })

-- ── the guardians ──
A("kk_rivermaw", "surge", "River in Flood", "line", { len = 56, wide = 12 }, 1.7, C.lava, C.hot, { go = "run", mult = 1.7, cd = 9, status = "stun", look = "lavaline" })
A("kk_rivermaw", "spew", "Mouth of the River", "cone", { len = 38, angle = 75 }, 1.7, C.red, C.hot, { mult = 1.5, cd = 9, status = "burn", look = "torch" })
A("kk_rivermaw", "coil", "Coil", "ring", { inner = 10, r = 26 }, 1.6, C.crust, C.lava, { mult = 1.6, cd = 9, status = "stun", look = "quake" })
A("kk_rivermaw", "under", "Under and Up", "circle", { r = 13 }, 1.9, C.hot, C.red, { go = "leap", follow = 0.55, range = 80, mult = 1.9, cd = 11, status = "burn", pool = { 4, 1, 0.3 }, look = "splash" })

A("kk_glazier", "pipe", "The Long Pipe", "line", { len = 52, wide = 6 }, 1.25, C.amber, C.hot, { follow = 0.5, mult = 1.6, cd = 7, status = "burn", look = "shard" })
A("kk_glazier", "gather", "Glass Bubble", "circle", { r = 12 }, 1.85, C.hot, C.amber, { follow = 0.6, range = 90, mult = 1.8, cd = 9, status = "burn", look = "bubble" })
A("kk_glazier", "rack", "Every Window", "cone", { len = 42, angle = 110 }, 1.75, C.teal, C.plum, { mult = 1.6, cd = 10, status = "bleed", look = "panes" })
A("kk_glazier", "twin", "Two Panes", "line", { len = 50, wide = 9, lanes = 2, gap = 8 }, 1.5, C.plum, C.teal, { mult = 1.6, cd = 9, status = "bleed", look = "panes" })
A("kk_glazier", "ring", "Shatter", "ring", { inner = 11, r = 27 }, 1.55, C.mirror, C.teal, { mult = 1.5, cd = 10, status = "bleed", look = "shatter" })

-- ── Thrum: he strikes on the beat you hear (server/HunterLive/IslandDrum) ──
A("kk_thrum", "one", "On the One", "circle", { r = 12 }, 1.56, C.bone, C.lava, { follow = 0.5, range = 200, mult = 1.6, status = "stun", look = "hammer", held = true })
A("kk_thrum", "drumroll", "Drum Roll", "circle", { r = 9 }, 1.56, C.hot, C.red, { range = 200, hits = 3, gap = 0.39, mult = 0.8, look = "beat", held = true })
A("kk_thrum", "two", "Off the Rim", "ring", { inner = 13, r = 30 }, 1.56, C.lava, C.bone, { mult = 1.6, look = "beat", held = true })
A("kk_thrum", "close", "Close In", "circle", { r = 17 }, 1.56, C.hot, C.lava, { at = "self", mult = 1.7, look = "beat", held = true })
A("kk_thrum", "lane", "Down the Aisle", "line", { len = 70, wide = 13 }, 1.56, C.lava, C.hot, { mult = 1.7, status = "burn", look = "lavaline", held = true })
A("kk_thrum", "lanes", "Both Aisles", "line", { len = 70, wide = 14, lanes = 2, gap = 11 }, 1.56, C.lava, C.hot, { mult = 1.7, status = "burn", look = "lavaline", held = true })
A("kk_thrum", "fan", "Half the House", "cone", { len = 58, angle = 130 }, 1.95, C.red, C.bone, { mult = 1.7, look = "quake", held = true })

-- ── Old Bellows (server/HunterLive/IslandBellows) ──
A("kk_bellows", "fist", "Headland", "circle", { r = 19 }, 2.0, C.crust, C.lava, { follow = 0.3, range = 200, mult = 1.8, status = "stun", look = "fist", held = true })
A("kk_bellows", "left", "Headland", "circle", { r = 19 }, 2.0, C.crust, C.lava, { follow = 0.3, range = 200, mult = 1.8, status = "stun", look = "fist", held = true })
A("kk_bellows", "weight", "The Whole Mountain", "circle", { r = 31 }, 2.9, C.red, C.hot, { range = 200, mult = 2.2, status = "stun", look = "fist", held = true })
A("kk_bellows", "lean", "He Leans In", "circle", { r = 11 }, 2.0, C.red, C.lava, { range = 200, mult = 1.4, status = "stun", look = "fist", held = true })
A("kk_bellows", "fists", "Both Headlands", "circle", { r = 16 }, 2.0, C.crust, C.lava, { range = 200, mult = 1.7, status = "stun", look = "fist", held = true })
A("kk_bellows", "sweep", "Clear the Table", "ring", { inner = 46, r = 114 }, 2.3, C.red, C.crust, { mult = 1.7, status = "stun", look = "quake", held = true })
A("kk_bellows", "breath", "The Whole Breath", "cone", { len = 118, angle = 46 }, 2.6, C.lava, C.hot, { hits = 3, gap = 0.5, mult = 0.9, status = "burn", look = "torch", held = true })
A("kk_bellows", "seam", "Split the Floor", "line", { len = 120, wide = 13, lanes = 2, gap = 16 }, 2.0, C.lava, C.red, { mult = 1.6, status = "burn", look = "lavaline", held = true })
A("kk_bellows", "brand", "Yours Alone", "circle", { r = 15 }, 4.2, C.red, C.hot, { follow = 0.8, range = 200, mult = 1.7, status = "burn", look = "fist", held = true })
A("kk_bellows", "boil", "Boil Over", "ring", { inner = 34, r = 66 }, 2.1, C.hot, C.red, { mult = 1.6, status = "burn", look = "quake", held = true })

function Attacks.of(kind: string): { string }
	return BY[kind] or {}
end

table.insert(Show.MORE, LIST)
return Attacks
