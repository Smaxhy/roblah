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

function Attacks.of(kind: string): { string }
	return BY[kind] or {}
end

table.insert(Show.MORE, LIST)
return Attacks
