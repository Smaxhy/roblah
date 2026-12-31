--[[
	THE ATTACKS OF THE SHATTERED SKY (BitLeveling, shared), as its pack drew them: shapes, sizes and warning times are the
	pack's own (tools/blender/sources/sky/attacks.json). Written as the Night Carnival's are (Hunter/CarnivalAttacks says
	what each word means), landed by server/HunterLive/CarnivalMoves, marked by client/CarnivalFx, drawn by client/SkyFx,
	moved by client/SkyAnim. What you see on the floor is what hits.

		SkyAttacks.LIST[id], .BY[kind], .of(kind) -> { id }     as CarnivalAttacks'
]]
local Show = require(script.Parent:WaitForChild("CarnivalAttacks")) :: any
local Attacks = {}

local LIST: { [string]: any } = {}
local BY: { [string]: { string } } = {}
Attacks.LIST = LIST
Attacks.BY = BY

local C = {
	pollen = { 255, 214, 92 }, leaf = { 126, 214, 104 }, root = { 150, 104, 66 }, straw = { 240, 206, 120 }, petal = { 250, 246, 226 }, teal = { 44, 150, 130 },
	glass = { 62, 204, 214 }, foam = { 226, 250, 250 }, deep = { 48, 84, 176 }, coral = { 240, 124, 126 }, pearl = { 252, 240, 214 },
	plum = { 118, 52, 136 }, amber = { 244, 156, 62 }, rose = { 222, 68, 132 }, dusk = { 76, 48, 112 },
	snow = { 240, 248, 255 }, ice = { 128, 206, 246 }, navy = { 40, 84, 156 }, sun = { 255, 206, 96 }, ruby = { 220, 58, 76 }, noon = { 255, 246, 216 }, violet = { 92, 62, 128 },
	hot = { 255, 176, 72 }, coal = { 226, 84, 48 }, char = { 96, 62, 74 }, ash = { 214, 190, 176 },
}
Attacks.COLORS = C

local function A(by: string, id: string, name: string, shape: string, size: any, t: number, c1: any, c2: any, o: any)
	local a = o
	a.look = "sk_" .. a.look
	a.id, a.by, a.name, a.shape, a.t, a.c = "sk_" .. id, by, name, shape, t, { c1, c2 }
	for k, v in size do
		a[k] = v
	end
	if shape == "circle" and not a.at then
		a.at = "you"
	end
	a.mult = a.mult or 1.2
	a.cd = a.cd or 8
	assert(not LIST[a.id], "two attacks called " .. a.id)
	LIST[a.id] = a
	BY[by] = BY[by] or {}
	table.insert(BY[by], a.id)
end

-- ── E: Downnest ──
A("burrowbud", "roll", "Pollen Roll", "line", { len = 13, wide = 3 }, 1.0, C.pollen, C.leaf, { go = "run", mult = 1.3, cd = 7, look = "roll" })
A("burrowbud", "seed", "Seed Drop", "circle", { r = 4 }, 1.2, C.root, C.pollen, { range = 20, mult = 1.1, cd = 8, look = "seed" })
A("burrowbud", "husk", "Husk Spray", "cone", { len = 7, angle = 76 }, 0.8, C.straw, C.leaf, { mult = 1, cd = 6, look = "husk" })
A("burrowbud", "cuff", "Root Cuff", "ring", { inner = 3, r = 8 }, 1.4, C.root, C.leaf, { mult = 1, cd = 11, look = "roots" })
A("millseed", "stem", "Straight Stem", "line", { len = 18, wide = 2 }, 1.1, C.teal, C.petal, { follow = 0.55, mult = 1.2, cd = 6, look = "stem" })
A("millseed", "fan", "Straw Fan", "cone", { len = 11, angle = 90 }, 1.3, C.straw, C.petal, { mult = 1.2, cd = 8, look = "fan" })
A("millseed", "plant", "Plant Again", "circle", { r = 5 }, 0.95, C.leaf, C.petal, { go = "leap", follow = 0.35, range = 26, mult = 1.3, cd = 9, look = "plant" })
A("millseed", "chaff", "Chaff Front", "line", { len = 16, wide = 11 }, 1.5, C.petal, C.straw, { mult = 1.2, cd = 11, look = "chaff" })

-- ── D: Clinker Rise ──
A("kilnclaw", "tongs", "Tongs", "cone", { len = 10, angle = 82 }, 0.95, C.coal, C.char, { mult = 1.4, cd = 6, look = "tongs" })
A("kilnclaw", "plug", "Plug Blow", "circle", { r = 6 }, 1.6, C.hot, C.coal, { range = 26, mult = 1.4, cd = 9, status = "burn", look = "plug" })
A("kilnclaw", "rail", "Crab Rail", "line", { len = 21, wide = 6 }, 1.35, C.char, C.hot, { go = "run", mult = 1.5, cd = 9, look = "rail" })
A("kilnclaw", "coil", "Cooling Coil", "ring", { inner = 5, r = 13 }, 1.7, C.ash, C.coal, { mult = 1.3, cd = 11, look = "coil" })
A("coalskip", "train", "Coal Train", "line", { len = 27, wide = 4 }, 1.3, C.coal, C.hot, { go = "run", mult = 1.5, cd = 8, status = "burn", look = "train" })
A("coalskip", "knot", "Hot Knot", "circle", { r = 6 }, 1.1, C.hot, C.char, { at = "self", mult = 1.3, cd = 8, status = "burn", look = "knot" })
A("coalskip", "skim", "Cinder Skim", "line", { len = 24, wide = 12 }, 1.5, C.char, C.hot, { mult = 1.3, cd = 11, look = "skim" })
A("coalskip", "bite", "Tinder Bite", "cone", { len = 9, angle = 64 }, 0.85, C.coal, C.ash, { mult = 1.3, cd = 5, look = "bite" })

-- ── C: Glasswater Reach ──
A("prismray", "sheet", "Salt Sheet", "line", { len = 30, wide = 23 }, 1.65, C.glass, C.foam, { mult = 1.3, cd = 11, look = "sheet" })
A("prismray", "mirror", "Mirror Dive", "line", { len = 35, wide = 4 }, 1.35, C.foam, C.glass, { go = "run", mult = 1.5, cd = 8, look = "mirror" })
A("prismray", "glitter", "Tail Glitter", "cone", { len = 16, angle = 105 }, 1.2, C.coral, C.foam, { mult = 1.2, cd = 6, look = "glitter" })
A("prismray", "focus", "Focus Pool", "circle", { r = 7 }, 1.5, C.foam, C.glass, { range = 30, follow = 0.5, mult = 1.3, cd = 9, look = "focus" })
A("coilfin", "loop", "Brine Loop", "ring", { inner = 6, r = 14 }, 1.35, C.glass, C.deep, { mult = 1.3, cd = 10, look = "loop" })
A("coilfin", "pipette", "Pipette", "line", { len = 32, wide = 3 }, 1.15, C.foam, C.glass, { follow = 0.55, mult = 1.35, cd = 6, look = "pipette" })
A("coilfin", "pearls", "Pearl Rain", "circle", { r = 8 }, 1.8, C.pearl, C.coral, { range = 30, hits = 3, gap = 0.28, mult = 0.6, cd = 10, look = "pearls" })
A("coilfin", "spines", "Spine Cast", "cone", { len = 14, angle = 100 }, 1.3, C.coral, C.deep, { mult = 1.3, cd = 7, look = "spines" })
-- (the guardian of the reef: stood up by the reef itself, server/HunterLive/SkyGuard)
A("breakwater", "sluice", "Sluice Run", "line", { len = 48, wide = 12 }, 2.0, C.deep, C.foam, { go = "run", mult = 1.6, cd = 12, look = "sluice" })
A("breakwater", "stopper", "Well Stopper", "circle", { r = 13 }, 1.9, C.foam, C.glass, { at = "self", mult = 1.4, cd = 11, look = "stopper" })
A("breakwater", "breakers", "Breakers", "cone", { len = 28, angle = 110 }, 1.6, C.glass, C.foam, { mult = 1.4, cd = 8, look = "breakers" })
A("breakwater", "mark", "Water Mark", "ring", { inner = 12, r = 33 }, 2.1, C.glass, C.deep, { mult = 1.3, cd = 14, look = "mark" })
A("breakwater", "oldsea", "Old Sea", "line", { len = 46, wide = 34 }, 2.0, C.deep, C.foam, { mult = 1.4, cd = 16, look = "oldsea" })
A("breakwater", "backwash", "Backwash", "cone", { len = 25, angle = 144 }, 1.7, C.coral, C.foam, { mult = 1.4, cd = 10, look = "backwash" })

-- ── B: Vesper Groves ──
A("nightpome", "windfall", "Windfall", "circle", { r = 8 }, 1.6, C.plum, C.amber, { go = "leap", follow = 0.35, range = 34, mult = 1.4, cd = 9, look = "windfall" })
A("nightpome", "drowsy", "Drowsy Call", "cone", { len = 20, angle = 95 }, 1.4, C.rose, C.dusk, { mult = 1.1, cd = 10, status = "chill", look = "drowsy" })
A("nightpome", "bell", "Orchard Bell", "ring", { inner = 7, r = 17 }, 1.7, C.amber, C.plum, { mult = 1.3, cd = 11, look = "bell" })
A("nightpome", "branch", "Low Branch", "line", { len = 29, wide = 6 }, 1.25, C.amber, C.rose, { go = "run", mult = 1.4, cd = 8, look = "branch" })
A("sicklestem", "sweep", "Harvest Sweep", "cone", { len = 17, angle = 126 }, 1.2, C.rose, C.amber, { mult = 1.4, cd = 6, look = "sweep" })
A("sicklestem", "split", "Stem Split", "line", { len = 26, wide = 4 }, 0.95, C.rose, C.dusk, { mult = 1.4, cd = 6, look = "split" })
A("sicklestem", "spores", "Cap Spores", "circle", { r = 7 }, 1.45, C.amber, C.plum, { range = 28, mult = 0.9, cd = 10, pool = { 3, 0.7, 0.25 }, look = "spores" })
A("sicklestem", "sheaf", "Cut Sheaf", "line", { len = 25, wide = 21 }, 1.65, C.plum, C.rose, { mult = 1.4, cd = 12, look = "sheaf" })

-- ── A: Rimewake ──
A("sleetback", "plow", "Plow Run", "line", { len = 40, wide = 8 }, 1.6, C.ice, C.snow, { go = "run", mult = 1.6, cd = 9, look = "plow" })
A("sleetback", "hook", "Hook Turn", "cone", { len = 19, angle = 120 }, 1.3, C.snow, C.ice, { mult = 1.4, cd = 6, look = "hook" })
A("sleetback", "mantle", "Frozen Mantle", "ring", { inner = 9, r = 20 }, 1.8, C.ice, C.navy, { mult = 1.4, cd = 11, status = "chill", look = "mantle" })
A("sleetback", "bank", "Hard Landing", "line", { len = 32, wide = 24 }, 1.75, C.snow, C.ice, { mult = 1.4, cd = 12, look = "bank" })
A("chimeveil", "chord", "Falling Chord", "circle", { r = 10 }, 1.7, C.ice, C.snow, { range = 36, hits = 2, gap = 0.3, mult = 0.8, cd = 9, look = "chord" })
A("chimeveil", "skirt", "Ice Skirt", "ring", { inner = 8, r = 22 }, 1.65, C.snow, C.ice, { mult = 1.4, cd = 11, status = "chill", look = "skirt" })
A("chimeveil", "string", "Blue String", "line", { len = 42, wide = 5 }, 1.2, C.ice, C.navy, { follow = 0.55, mult = 1.4, cd = 6, look = "string" })
A("chimeveil", "tassels", "Loose Tassels", "cone", { len = 24, angle = 88 }, 1.4, C.snow, C.navy, { mult = 1.4, cd = 7, look = "tassels" })
-- (the guardian of the snow: whoever stands behind a fir is out of its needle's way, server/HunterLive/SkyGuard)
A("snowquill", "stitch", "Straight Stitch", "line", { len = 60, wide = 6 }, 1.4, C.snow, C.ice, { follow = 0.5, mult = 1.6, cd = 6, look = "stitch" })
A("snowquill", "shear", "Sail Shear", "cone", { len = 35, angle = 100 }, 1.8, C.ice, C.navy, { mult = 1.5, cd = 9, look = "shear" })
A("snowquill", "hem", "Hem of Snow", "ring", { inner = 14, r = 35 }, 2.0, C.snow, C.ice, { mult = 1.4, cd = 13, status = "chill", look = "hem" })
A("snowquill", "pinfall", "Pin Fall", "circle", { r = 12 }, 1.6, C.sun, C.snow, { range = 60, follow = 0.45, mult = 1.5, cd = 9, look = "pinfall" })
A("snowquill", "front", "Folded Front", "line", { len = 48, wide = 39 }, 1.95, C.snow, C.navy, { mult = 1.4, cd = 15, look = "front" })
A("snowquill", "back", "Return Stitch", "line", { len = 46, wide = 10 }, 1.6, C.navy, C.snow, { go = "run", mult = 1.6, cd = 10, look = "back" })
-- (the old pump at the very top. Three parts, five of these at a time: SkyRules.GUARDS.loadbearer.moves. It is as high as a house: seven tenths of the pack's own size, and so are these)
A("loadbearer", "test", "Foundation Test", "circle", { r = 12 }, 2.0, C.ruby, C.sun, { range = 120, follow = 0.4, mult = 1.7, cd = 7, look = "palm" })
A("loadbearer", "plumb", "Plumb Drop", "line", { len = 72, wide = 10 }, 1.9, C.sun, C.noon, { follow = 0.5, mult = 1.6, cd = 7, look = "plumb" })
A("loadbearer", "roofs", "Weight of Roofs", "cone", { len = 44, angle = 105 }, 2.0, C.violet, C.sun, { mult = 1.6, cd = 10, look = "roofs" })
A("loadbearer", "flood", "First Flood", "ring", { inner = 17, r = 41 }, 2.3, C.ice, C.navy, { far = 60, mult = 1.5, cd = 14, look = "flood" })
A("loadbearer", "eastsail", "East Sail", "line", { len = 78, wide = 48 }, 2.25, C.noon, C.ruby, { mult = 1.5, cd = 13, look = "eastsail" })
A("loadbearer", "shutters", "Open Shutters", "cone", { len = 56, angle = 130 }, 2.1, C.ruby, C.sun, { mult = 1.5, cd = 11, look = "shutters" })
A("loadbearer", "spoke", "Spoke Cast", "line", { len = 116, wide = 9 }, 1.8, C.sun, C.noon, { follow = 0.5, mult = 1.6, cd = 7, look = "spoke" })
A("loadbearer", "landing", "False Landing", "circle", { r = 15 }, 2.4, C.ruby, C.violet, { range = 190, follow = 0.35, mult = 1.6, cd = 8, look = "landing" })
A("loadbearer", "blocks", "Rising Blocks", "ring", { inner = 25, r = 58 }, 2.5, C.violet, C.sun, { far = 76, mult = 1.5, cd = 16, look = "blocks" })
A("loadbearer", "eye", "Open Eye", "line", { len = 122, wide = 12 }, 2.0, C.noon, C.ice, { follow = 0.55, mult = 1.8, cd = 8, look = "eye" })
A("loadbearer", "updraft", "Last Updraft", "line", { len = 86, wide = 58 }, 2.45, C.noon, C.ice, { mult = 1.6, cd = 15, look = "updraft" })
A("loadbearer", "crown", "Crown Shadow", "cone", { len = 62, angle = 94 }, 2.15, C.violet, C.ruby, { mult = 1.6, cd = 11, look = "crown" })
A("loadbearer", "carry", "Carry Everything", "ring", { inner = 13, r = 51 }, 2.65, C.sun, C.violet, { far = 70, mult = 1.7, cd = 17, look = "carry" })
A("loadbearer", "quiet", "The Quiet Beat", "circle", { r = 16 }, 2.2, C.noon, C.ice, { at = "self", far = 170, mult = 1.5, cd = 12, look = "quiet" })

-- ── S: the Noon Works ──
A("oathcoil", "oath", "Divided Oath", "cone", { len = 25, angle = 78 }, 1.2, C.ruby, C.violet, { mult = 1.5, cd = 6, look = "oath" })
A("oathcoil", "lock", "Coil Lock", "ring", { inner = 9, r = 26 }, 1.7, C.sun, C.violet, { mult = 1.5, cd = 11, look = "lock" })
A("oathcoil", "fang", "White Fang", "line", { len = 46, wide = 6 }, 1.3, C.noon, C.ruby, { go = "run", follow = 0.5, mult = 1.6, cd = 7, look = "fang" })
A("oathcoil", "wake", "Royal Wake", "line", { len = 34, wide = 27 }, 1.8, C.sun, C.noon, { mult = 1.5, cd = 13, look = "wake" })
A("sunvice", "weight", "Counterweight", "circle", { r = 11 }, 1.6, C.ruby, C.sun, { range = 34, follow = 0.45, mult = 1.6, cd = 8, look = "weight" })
A("sunvice", "beam", "Balance Beam", "line", { len = 44, wide = 9 }, 1.3, C.noon, C.sun, { follow = 0.55, mult = 1.5, cd = 7, look = "beam" })
A("sunvice", "dial", "Dial Fall", "ring", { inner = 11, r = 29 }, 1.9, C.sun, C.ruby, { mult = 1.5, cd = 12, look = "dial" })
A("sunvice", "swing", "Pendulum", "line", { len = 38, wide = 31 }, 1.75, C.violet, C.sun, { mult = 1.5, cd = 13, look = "swing" })

function Attacks.of(kind: string): { string }
	return BY[kind] or {}
end

table.insert(Show.MORE, LIST)
return Attacks
