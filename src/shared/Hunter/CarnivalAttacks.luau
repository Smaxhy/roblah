--[[
	THE NIGHT CARNIVAL'S 56 ATTACKS (BitLeveling, shared): each one's shape on the floor, its size in studs, how
	long it is shown, and what it does. One table for all of them: server/HunterLive/CarnivalMoves lands them,
	client/CarnivalFx draws them and client/CarnivalAnim moves the body with them, so what you see on the floor
	is what hits.

		CarnivalAttacks.LIST[id] = {
			id, by (the creature's kind), name,
			shape = "circle" { r } | "ring" { inner, r } | "line" { len, wide (all of it), lanes?, gap? } | "cone" { len, angle (all of it) },
			t        how long it is shown before it lands (seconds)
			c        its two colors
			at       where: "you" (a circle where you stand) | "self" | "ally" (round one of its own)
			follow   the mark follows you this share of `t`, then stands still
			go       its body goes too: "run" (down the line) | "leap" (to the circle) | "stamp" (a short hop to it)
			hits     how often it lands, `gap` seconds apart
			mult     times the kind's own blow      cd   seconds between two of it
			pull     drags whoever it catches this many studs its way
			pool     { ticks, every, mult }: it lies there and burns
			coat     seconds of a shell on the ally      mend  the share of its Health the ally gets back
			         (both can be broken: strike the caster while the circle closes)
			call     { kind, n, cap }: who comes out of it
			status   what it leaves on a Hunter (server/HunterLive's STATUS)
			look     how client/CarnivalFx draws it
		}
		CarnivalAttacks.of(kind) -> { id }   in the order written
		CarnivalAttacks.inside(a, from, dir, p) -> boolean      flat: is p in it (from: its middle or its start)
]]
local Attacks = {}

local LIST: { [string]: any } = {}
local BY: { [string]: { string } } = {}
Attacks.LIST = LIST
Attacks.BY = BY
-- (others that fight by the same rules, each its own list: Hunter/LavaAttacks puts itself in)
Attacks.MORE = {} :: { { [string]: any } }
function Attacks.find(id: any): any?
	local a = LIST[id]
	if not a then
		for _, more in Attacks.MORE do
			a = a or more[id]
		end
	end
	return a
end

-- the pack's colors
local C = {
	ticket = { 232, 89, 83 }, card = { 255, 228, 183 }, berry = { 152, 50, 75 }, mint = { 67, 255, 226 },
	coal = { 255, 71, 106 }, tin = { 73, 178, 162 }, wax = { 233, 160, 68 }, cream = { 252, 229, 172 },
	plank = { 205, 128, 64 }, board = { 255, 228, 175 }, croc = { 87, 163, 136 }, slate = { 52, 98, 107 }, hat = { 255, 83, 112 },
	velvet = { 182, 86, 131 }, amber = { 235, 166, 82 }, pearl = { 255, 234, 194 }, ice = { 91, 255, 255 },
	hide = { 233, 165, 69 }, gilt = { 233, 168, 74 }, ivory = { 249, 229, 196 }, rose = { 201, 73, 87 }, star = { 86, 244, 253 }, plum = { 112, 53, 85 },
	bill = { 255, 102, 65 }, straw = { 237, 176, 96 }, teal = { 50, 164, 156 }, quill = { 246, 236, 215 },
	gold = { 255, 189, 75 }, flame = { 237, 99, 59 }, leaf = { 255, 233, 180 }, tail = { 129, 254, 250 },
	tag = { 247, 227, 175 }, leather = { 219, 135, 64 }, toad = { 38, 150, 136 }, bell = { 255, 194, 43 }, dusk = { 88, 54, 110 },
	brass = { 234, 163, 72 }, foot = { 90, 255, 242 }, glove = { 216, 56, 80 }, page = { 255, 240, 205 }, curtain = { 101, 40, 79 },
}
Attacks.COLORS = C

local function A(by: string, id: string, name: string, shape: string, size: any, t: number, c1: any, c2: any, o: any)
	local a = o
	a.id, a.by, a.name, a.shape, a.t, a.c = "cv_" .. id, by, name, shape, t, { c1, c2 }
	for k, v in size do
		a[k] = v
	end
	if shape == "circle" and not a.at then
		a.at = "you"
	end
	a.mult = a.mult or 1.3
	a.cd = a.cd or 8
	LIST[a.id] = a
	BY[by] = BY[by] or {}
	table.insert(BY[by], a.id)
end

-- ── E ──
A("stubbit", "punch", "Punch Out", "circle", { r = 3 }, 0.85, C.ticket, C.card, { go = "stamp", range = 14, mult = 1.4, cd = 6, look = "punch" })
A("stubbit", "tear", "Tear Here", "line", { len = 9, wide = 2 }, 0.7, C.berry, C.card, { go = "run", mult = 1.3, cd = 7, look = "tear" })
A("stubbit", "clip", "Clip Clip", "cone", { len = 5, angle = 75 }, 0.6, C.ticket, C.mint, { hits = 2, gap = 0.16, mult = 0.7, cd = 5, look = "clip" })
A("wickskate", "thread", "Hot Thread", "line", { len = 15, wide = 2 }, 1.0, C.coal, C.tin, { follow = 0.6, mult = 1.3, cd = 5, status = "burn", look = "thread" })
A("wickskate", "wax", "Wax Drop", "circle", { r = 4 }, 1.2, C.coal, C.wax, { range = 22, mult = 1.1, cd = 9, pool = { 3, 1, 0.3 }, status = "burn", look = "wax" })
A("wickskate", "draft", "Draft", "ring", { inner = 3, r = 7 }, 1.1, C.tin, C.cream, { mult = 1.1, cd = 8, look = "draft" })
-- ── D ──
A("ratchet", "plank", "Plank Snap", "cone", { len = 10, angle = 80 }, 1.1, C.plank, C.board, { mult = 1.5, cd = 7, look = "planks" })
A("ratchet", "sweep", "Sweep Hand", "ring", { inner = 5, r = 11 }, 1.25, C.croc, C.slate, { mult = 1.3, cd = 8, look = "tail" })
A("ratchet", "track", "Track Jump", "line", { len = 17, wide = 5 }, 1.4, C.hat, C.plank, { go = "run", jump = true, mult = 1.6, cd = 10, look = "rails" })
A("vesperlace", "coat", "Dust Coat", "circle", { r = 6 }, 1.5, C.velvet, C.amber, { at = "ally", coat = 2.6, mult = 0.8, cd = 13, status = "blind", look = "silk" })
A("vesperlace", "dawn", "False Dawn", "cone", { len = 14, angle = 55 }, 1.05, C.pearl, C.ice, { mult = 1.2, cd = 9, status = "blind", look = "scales" })
A("vesperlace", "stripe", "Pinstripe", "line", { len = 19, wide = 3 }, 1.3, C.velvet, C.ice, { go = "run", dive = true, mult = 1.5, cd = 8, status = "bleed", look = "seam" })
-- ── C ──
A("drub", "downbeat", "Downbeat", "ring", { inner = 6, r = 13 }, 1.45, C.hide, C.ticket, { mult = 1.4, cd = 9, look = "drum" })
A("drub", "solo", "Solo", "circle", { r = 5 }, 0.95, C.ticket, C.hide, { range = 15, hits = 2, gap = 0.42, mult = 0.95, cd = 6, look = "beaters" })
A("drub", "parade", "Parade Front", "line", { len = 22, wide = 5 }, 1.55, C.mint, C.card, { go = "run", mult = 1.6, cd = 11, look = "carpet" })
A("selvage", "loose", "Loose End", "line", { len = 21, wide = 3 }, 1.2, C.pearl, C.velvet, { mult = 1.1, cd = 8, pull = 10, look = "string" })
A("selvage", "mend", "Quick Mend", "circle", { r = 6 }, 1.6, C.velvet, C.ice, { at = "ally", mend = 0.25, mult = 0.8, cd = 9, look = "stitch" })
A("selvage", "needle", "Needle Fan", "cone", { len = 12, angle = 95 }, 1.25, C.amber, C.pearl, { mult = 1.4, cd = 7, status = "bleed", look = "needles" })
-- ── B ──
A("hushpipe", "roof", "Roof Note", "circle", { r = 7 }, 1.9, C.wax, C.coal, { range = 46, mult = 1.6, cd = 7, look = "cork" })
A("hushpipe", "valve", "Stop Valve", "line", { len = 31, wide = 5 }, 1.6, C.coal, C.tin, { follow = 0.55, mult = 1.6, cd = 9, look = "pipe" })
A("hushpipe", "press", "Back Pressure", "ring", { inner = 7, r = 15 }, 1.55, C.tin, C.wax, { mult = 1.3, cd = 9, status = "chill", look = "steam" })
A("giltstride", "rail", "Rail Break", "line", { len = 28, wide = 5 }, 1.35, C.gilt, C.ivory, { go = "run", mult = 1.6, cd = 9, status = "stun", look = "rails" })
A("giltstride", "fork", "Velvet Fork", "cone", { len = 11, angle = 120 }, 1.1, C.rose, C.gilt, { mult = 1.4, cd = 6, status = "bleed", look = "antlers" })
A("giltstride", "saddle", "Saddle Star", "circle", { r = 6 }, 1.4, C.star, C.plum, { go = "leap", follow = 0.55, range = 24, mult = 1.5, cd = 8, look = "hooves" })
A("tollbelly", "claim", "Claim Check", "cone", { len = 22, angle = 95 }, 1.65, C.tag, C.leather, { mult = 1.3, cd = 9, pull = 14, look = "tags" })
A("tollbelly", "deposit", "Heavy Deposit", "circle", { r = 10 }, 1.8, C.leather, C.toad, { go = "leap", follow = 0.5, range = 40, mult = 1.9, cd = 10, look = "pad" })
A("tollbelly", "bell", "Closing Bell", "ring", { inner = 9, r = 21 }, 1.55, C.bell, C.leather, { mult = 1.5, cd = 9, look = "bell" })
A("tollbelly", "number", "Wrong Number", "line", { len = 27, wide = 6 }, 1.25, C.toad, C.leather, { mult = 1.4, cd = 7, look = "keys" })
-- ── A ──
A("sundial", "brakes", "No Brakes", "line", { len = 34, wide = 8 }, 1.65, C.hide, C.ticket, { go = "run", mult = 1.8, cd = 10, status = "stun", look = "wheel" })
A("sundial", "noon", "High Noon", "ring", { inner = 8, r = 17 }, 1.4, C.card, C.hide, { mult = 1.5, cd = 9, status = "burn", look = "spokes" })
A("sundial", "catch", "Catch Rail", "cone", { len = 14, angle = 110 }, 1.2, C.ticket, C.mint, { mult = 1.5, cd = 7, pull = 6, look = "hands" })
A("snips", "cut", "Long Cut", "line", { len = 25, wide = 3 }, 0.9, C.bill, C.straw, { mult = 1.6, cd = 6, status = "bleed", look = "shears" })
A("snips", "file", "Feather File", "cone", { len = 16, angle = 70 }, 1.05, C.teal, C.quill, { mult = 1.4, cd = 7, look = "feathers" })
A("snips", "stilt", "Stilt Point", "circle", { r = 6 }, 1.35, C.straw, C.bill, { range = 18, follow = 0.4, mult = 1.6, cd = 8, look = "stilt" })
A("votive", "first", "First Voice", "line", { len = 32, wide = 5 }, 1.25, C.pearl, C.velvet, { mult = 1.4, cd = 7, look = "chalk" })
A("votive", "answer", "Answering Voice", "cone", { len = 25, angle = 105 }, 1.7, C.velvet, C.amber, { mult = 1.5, cd = 9, look = "ripples" })
A("votive", "waxsolo", "Wax Solo", "circle", { r = 8 }, 1.9, C.pearl, C.ice, { at = "ally", coat = 3, mult = 1.1, cd = 15, look = "seal" })
A("votive", "rest", "Rest Bar", "ring", { inner = 10, r = 23 }, 1.65, C.amber, C.dusk, { mult = 1.2, cd = 11, status = "hush", look = "gutter" })
A("votive", "loft", "Choir Loft", "circle", { r = 9 }, 1.6, C.ice, C.velvet, { range = 40, hits = 2, gap = 1.1, mult = 1.1, cd = 9, look = "singers" })
-- ── S ──
A("pavilion", "stake", "Stake Line", "ring", { inner = 8, r = 21 }, 1.65, C.pearl, C.velvet, { mult = 1.6, cd = 9, status = "root", look = "stakes" })
A("pavilion", "carpet", "Carpet Pull", "cone", { len = 22, angle = 85 }, 1.45, C.amber, C.velvet, { mult = 1.3, cd = 9, pull = 14, look = "canvas" })
A("pavilion", "side", "Side Show", "circle", { r = 7 }, 1.8, C.velvet, C.ice, { range = 34, mult = 1.3, cd = 16, call = { kind = "stubbit", n = 2, cap = 4 }, look = "roof" })
A("pavilion", "seam", "Center Seam", "line", { len = 32, wide = 6 }, 1.4, C.ice, C.pearl, { mult = 1.7, cd = 7, look = "whip" })
A("brassmaw", "hoop", "Fire Hoop", "circle", { r = 9 }, 1.55, C.gold, C.flame, { go = "leap", follow = 0.5, range = 36, mult = 1.7, cd = 9, status = "burn", look = "hoop" })
A("brassmaw", "roar", "Gilt Roar", "cone", { len = 23, angle = 100 }, 1.65, C.leaf, C.gold, { mult = 1.6, cd = 10, status = "burn", look = "leaf" })
A("brassmaw", "chase", "Star Chase", "line", { len = 30, wide = 6 }, 1.15, C.flame, C.tail, { go = "run", mult = 1.6, cd = 8, look = "streak" })
A("brassmaw", "sparks", "Spent Sparks", "ring", { inner = 5, r = 16 }, 1.4, C.flame, C.leaf, { mult = 1.4, cd = 9, status = "burn", look = "embers" })
A("last_guest", "admit", "Admit One", "line", { len = 44, wide = 7 }, 1.6, C.brass, C.foot, { mult = 1.5, look = "stars" })
A("last_guest", "house", "House Left", "cone", { len = 29, angle = 95 }, 1.65, C.glove, C.page, { mult = 1.5, look = "glove" })
A("last_guest", "seat", "Reserved Seat", "circle", { r = 10 }, 1.95, C.page, C.brass, { follow = 0.62, range = 120, mult = 1.6, look = "stool" })
A("last_guest", "standing", "Standing Room", "ring", { inner = 12, r = 26 }, 1.8, C.glove, C.foot, { mult = 1.5, look = "rope" })
A("last_guest", "gale", "Paper Gale", "cone", { len = 34, angle = 120 }, 1.85, C.brass, C.page, { mult = 1.6, look = "programs" })
A("last_guest", "double", "Double Booking", "line", { len = 50, wide = 8, lanes = 2, gap = 7 }, 1.55, C.foot, C.glove, { mult = 1.6, look = "fans" })
A("last_guest", "applause", "Empty Applause", "circle", { r = 11 }, 1.75, C.curtain, C.foot, { range = 120, mult = 1.7, look = "clap" })
A("last_guest", "unmasked", "Unmasked", "ring", { inner = 7, r = 28 }, 2.1, C.foot, C.brass, { mult = 1.7, look = "teeth" })
A("last_guest", "train", "Last Train", "line", { len = 54, wide = 9 }, 1.9, C.foot, C.page, { follow = 0.55, mult = 1.8, look = "train" })

-- a body that runs down its line, or jumps to its circle: how long it is on its way (a run starts when the
-- warning is over; a jump is over when the warning is)
function Attacks.runFor(a: any): number
	return if a.go == "run" then math.max(0.32, a.len / 46) else 0
end
function Attacks.airFor(a: any): number
	return if a.go == "leap" then math.min(0.75, a.t * 0.42) elseif a.go == "stamp" then 0.32 else 0
end

function Attacks.of(kind: string): { string }
	return BY[kind] or {}
end

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end
-- the middles of a line's lanes, as far to its right as they lie (one lane: 0)
function Attacks.lanes(a: any): { number }
	if a.lanes == 2 then
		local off = (a.gap or 6) / 2 + a.wide / 2
		return { -off, off }
	end
	return { 0 }
end
-- is p in it? from: a circle's or a ring's middle, a line's or a cone's start; dir: flat, one long
function Attacks.inside(a: any, from: Vector3, dir: Vector3, p: Vector3): boolean
	local off = flat(p - from)
	local far = off.Magnitude
	if a.shape == "circle" then
		return far <= a.r
	elseif a.shape == "ring" then
		return far >= a.inner and far <= a.r
	elseif a.shape == "line" then
		local along = off:Dot(dir)
		if along < 0 or along > a.len then
			return false
		end
		local side = off:Dot(Vector3.new(-dir.Z, 0, dir.X))
		for _, lane in Attacks.lanes(a) do
			if math.abs(side - lane) <= a.wide / 2 then
				return true
			end
		end
		return false
	end
	-- (a cone)
	return far <= a.len and (far < 1.5 or off.Unit:Dot(dir) >= math.cos(math.rad(a.angle / 2)))
end

return Attacks
