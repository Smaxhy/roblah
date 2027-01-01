--[[
	THINGS WITH WEIGHT (BitLeveling, client): what the plays of blade and body put into the world. A sword
	six times its size, a shield as tall as a house, a slab that tips, a post with its chains: each is
	built here from wedges, tubes and bars of steel, stone or ice, with one line of the move's light along
	its edge. No mesh and no picture is asked for, so it is the same thing on every device.

		local G = Kit.join(K, T)                    K, T: client/PlayFxBlades
		local s = G.make(I, "sword", life)          its parts, made small and out of sight
		G.set(s, cf, size)                          put there, `size` studs from its grip to its point
		G.parts(s, s2, ...)                         all their parts in one list, for T.stand
		G.chain(I, n, life)  G.layChain(s, a, b, sag)
		G.slab(I, at, long, wide, life)             a piece of the floor it stands on
		G.act(d, I, style, seconds, contact, wait)  the caster's own body: client/PlayerAnim's clips
		G.sound(id, at, volume, pitch)              client/WorldSfx, by name
		G.foe(at, within)                           whose body stands there now (to follow it)
		G.hide(model, seconds) -> back()            nobody sees them, for so long

	How a shape lies: its grip at the origin, its point up +Y, the way it cuts +Z, its flat side X. A shield
	and a fist look along -Z.
]]
local Kit = {}
local Watch = require(script.Parent:WaitForChild("FxWatch")) :: any

local V = Vector3.new
local F, A = CFrame.new, CFrame.Angles
local pi, sin, cos, max, min, clamp, floor = math.pi, math.sin, math.cos, math.max, math.min, math.clamp, math.floor
local X_, Y_, Z_ = V(1, 0, 0), V(0, 1, 0), V(0, 0, 1)
local rgb = Color3.fromRGB
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)

-- what it is made of, by the move's element: { body, darker, grip, trim, material }
local SKIN: { [string]: any } = {
	physical = { rgb(206, 214, 226), rgb(140, 150, 166), rgb(74, 56, 46), rgb(206, 164, 84), "Metal" },
	fire = { rgb(150, 126, 120), rgb(88, 66, 64), rgb(44, 32, 30), rgb(214, 120, 54), "Metal" },
	frost = { rgb(196, 230, 246), rgb(128, 178, 214), rgb(70, 96, 120), rgb(226, 244, 252), "Ice" },
	lightning = { rgb(172, 184, 222), rgb(104, 112, 160), rgb(52, 54, 84), rgb(214, 222, 255), "Metal" },
	wind = { rgb(206, 230, 222), rgb(134, 168, 160), rgb(70, 92, 84), rgb(226, 246, 236), "Metal" },
	earth = { rgb(150, 128, 104), rgb(98, 82, 68), rgb(66, 52, 40), rgb(196, 150, 94), "Slate" },
	water = { rgb(150, 194, 232), rgb(82, 126, 178), rgb(44, 64, 96), rgb(206, 232, 250), "Ice" },
	holy = { rgb(244, 236, 214), rgb(196, 178, 138), rgb(132, 98, 54), rgb(240, 200, 106), "Marble" },
	void = { rgb(142, 124, 184), rgb(76, 58, 112), rgb(34, 24, 50), rgb(120, 84, 176), "Metal" },
	venom = { rgb(140, 166, 104), rgb(76, 98, 58), rgb(38, 46, 30), rgb(178, 208, 96), "Metal" },
	life = { rgb(150, 122, 84), rgb(102, 80, 54), rgb(70, 54, 36), rgb(132, 176, 92), "Wood" },
	mana = { rgb(168, 190, 232), rgb(96, 116, 172), rgb(48, 56, 92), rgb(200, 220, 255), "Metal" },
	sound = { rgb(214, 202, 236), rgb(150, 134, 184), rgb(82, 68, 110), rgb(236, 226, 252), "Marble" },
	grave = { rgb(228, 216, 186), rgb(160, 146, 116), rgb(46, 56, 54), rgb(70, 178, 146), "Limestone" },
}

-- one piece: what it is, its size, where it lies, whose colour. o(at, look, up): turned so that a wedge
-- runs out thin toward `look`, its flat side away from `up`
local function o(at: Vector3, look: Vector3, up: Vector3): CFrame
	return CFrame.lookAt(at, at + look, up)
end
local UPRIGHT = A(0, 0, pi / 2) -- (a tube, stood up)
local LONGWAYS = A(0, pi / 2, 0) -- (a tube, laid along Z)
type Piece = { any }
local SHAPES: { [string]: () -> { Piece } } = {}
-- (4 long from the grip to the point; the edges at -Z and +Z)
local function blade(from: number, to: number, core: number, bevel: number, tip: number, thick: number): { Piece }
	local mid, len = (from + to) / 2, to - from
	local w = core / 2 + bevel
	return {
		{ "block", V(thick, len, core), F(0, mid, 0), 1 },
		{ "wedge", V(len, thick, bevel), o(V(0, mid, core / 2 + bevel / 2), Z_, X_), 1 },
		{ "wedge", V(len, thick, bevel), o(V(0, mid, -core / 2 - bevel / 2), -Z_, -X_), 1 },
		{ "wedge", V(thick, tip, w), o(V(0, to + tip / 2, w / 2), Z_, Y_), 1 },
		{ "wedge", V(thick, tip, w), o(V(0, to + tip / 2, -w / 2), -Z_, Y_), 1 },
		-- (the hollow down its middle, and the light along its edges)
		{ "block", V(thick * 1.16, len * 0.86, core * 0.3), F(0, mid - len * 0.05, 0), 2 },
		{ "glow", V(0, from, w), V(0, to, w), 0.075 },
		{ "glow", V(0, from, -w), V(0, to, -w), 0.075 },
		{ "glow", V(0, to, w), V(0, to + tip, 0), 0.075 },
		{ "glow", V(0, to, -w), V(0, to + tip, 0), 0.075 },
	}
end
local function with(...: { Piece }): { Piece }
	local out = {}
	for _, l in { ... } do
		for _, p in l do
			table.insert(out, p)
		end
	end
	return out
end
function SHAPES.sword()
	return with({
		{ "tube", V(0.95, 0.2, 0.2), F(0, -0.05, 0) * UPRIGHT, 3 },
		{ "ball", V(0.36, 0.36, 0.36), F(0, -0.62, 0), 4 },
		{ "block", V(0.3, 0.2, 1.5), F(0, 0.5, 0), 4 },
		{ "wedge", V(0.3, 0.3, 0.3), o(V(0, 0.68, 0.62), -Z_, Y_), 4 },
		{ "wedge", V(0.3, 0.3, 0.3), o(V(0, 0.68, -0.62), Z_, Y_), 4 },
	}, blade(0.6, 2.85, 0.4, 0.23, 1.15, 0.22))
end
function SHAPES.knife()
	return with({
		{ "tube", V(1.1, 0.24, 0.24), F(0, 0, 0) * UPRIGHT, 3 },
		{ "tube", V(0.16, 0.5, 0.5), F(0, 0.56, 0) * UPRIGHT, 4 },
	}, blade(0.62, 2.3, 0.3, 0.2, 1.7, 0.18))
end
function SHAPES.spear()
	return with({
		{ "tube", V(3.6, 0.16, 0.16), F(0, 0.9, 0) * UPRIGHT, 3 },
		{ "tube", V(0.34, 0.3, 0.3), F(0, 2.62, 0) * UPRIGHT, 4 },
		{ "wedge", V(0.16, 0.42, 0.36), o(V(0, 2.62, 0.3), Z_, -Y_), 4 },
		{ "wedge", V(0.16, 0.42, 0.36), o(V(0, 2.62, -0.3), -Z_, -Y_), 4 },
	}, blade(2.8, 3.3, 0.24, 0.16, 0.8, 0.16))
end
function SHAPES.axe()
	return {
		{ "tube", V(4.1, 0.2, 0.2), F(0, 1.45, 0) * UPRIGHT, 3 },
		{ "tube", V(0.5, 0.3, 0.3), F(0, -0.5, 0) * UPRIGHT, 4 },
		{ "block", V(0.3, 0.9, 1.15), F(0, 2.95, 0.55), 1 },
		{ "wedge", V(0.24, 0.8, 1.2), o(V(0, 3.75, 0.62), -Z_, Y_), 1 },
		{ "wedge", V(0.24, 0.8, 1.2), o(V(0, 2.15, 0.62), -Z_, -Y_), 1 },
		{ "wedge", V(2.5, 0.26, 0.42), o(V(0, 2.95, 1.4), Z_, X_), 1 },
		{ "tube", V(0.62, 0.46, 0.46), F(0, 2.95, -0.24) * LONGWAYS, 2 },
		{ "wedge", V(0.26, 0.42, 0.8), o(V(0, 3, -0.8), -Z_, Y_), 2 },
		{ "wedge", V(0.26, 0.42, 0.8), o(V(0, 2.72, -0.8), -Z_, -Y_), 2 },
		{ "glow", V(0, 1.72, 1.6), V(0, 4.18, 1.6), 0.09 },
		{ "glow", V(0.17, 2.6, 0.3), V(0.17, 3.3, 0.9), 0.06 },
		{ "glow", V(-0.17, 2.6, 0.3), V(-0.17, 3.3, 0.9), 0.06 },
	}
end
function SHAPES.hammer()
	return {
		{ "tube", V(3.9, 0.22, 0.22), F(0, 1.3, 0) * UPRIGHT, 3 },
		{ "tube", V(0.5, 0.34, 0.34), F(0, -0.5, 0) * UPRIGHT, 4 },
		{ "tube", V(1.9, 1.24, 1.24), F(0, 3.35, 0) * LONGWAYS, 2 },
		{ "tube", V(0.34, 1.52, 1.52), F(0, 3.35, 1) * LONGWAYS, 1 },
		{ "tube", V(0.34, 1.52, 1.52), F(0, 3.35, -1) * LONGWAYS, 1 },
		{ "tube", V(0.36, 1.36, 1.36), F(0, 3.35, 0) * LONGWAYS, 4 },
		{ "wedge", V(0.3, 0.5, 0.5), o(V(0, 4.2, 0.22), Z_, Y_), 4 },
		{ "wedge", V(0.3, 0.5, 0.5), o(V(0, 4.2, -0.22), -Z_, Y_), 4 },
		{ "glow", V(0.64, 3.35, -0.8), V(0.64, 3.35, 0.8), 0.1 },
		{ "glow", V(-0.64, 3.35, -0.8), V(-0.64, 3.35, 0.8), 0.1 },
		{ "glow", V(0, 2.72, -0.8), V(0, 2.72, 0.8), 0.1 },
	}
end
-- (its face to -Z, 4 tall, its middle at the origin)
function SHAPES.shield()
	return {
		{ "block", V(1.1, 3.3, 0.26), F(0, 0.25, 0), 1 },
		{ "block", V(1, 3.1, 0.22), F(-0.98, 0.25, 0.14) * A(0, 0.28, 0), 1 },
		{ "block", V(1, 3.1, 0.22), F(0.98, 0.25, 0.14) * A(0, -0.28, 0), 1 },
		{ "wedge", V(0.24, 0.9, 1.4), o(V(0.7, -1.78, 0.1), X_, -Y_), 1 },
		{ "wedge", V(0.24, 0.9, 1.4), o(V(-0.7, -1.78, 0.1), -X_, -Y_), 1 },
		{ "block", V(3, 0.22, 0.4), F(0, 1.96, 0.04), 4 },
		{ "block", V(0.2, 3.3, 0.36), F(-1.5, 0.25, 0.26), 4 },
		{ "block", V(0.2, 3.3, 0.36), F(1.5, 0.25, 0.26), 4 },
		{ "tube", V(0.3, 1.3, 1.3), F(0, 0.35, -0.2) * LONGWAYS, 4 },
		{ "tube", V(0.3, 0.86, 0.86), F(0, 0.35, -0.36) * LONGWAYS, 2 },
		{ "glow", V(0, -1.9, -0.2), V(0, 1.8, -0.2), 0.1 },
		{ "glow", V(-1.36, 0.35, -0.06), V(1.36, 0.35, -0.06), 0.1 },
	}
end
-- (knuckles to -Z, 2 wide)
function SHAPES.fist()
	local out: { Piece } = {
		-- (the hand across, the back of it, the cuff and its two rings)
		{ "tube", V(1.72, 1.34, 1.34), F(0, 0, 0.05), 1 },
		{ "block", V(1.6, 0.4, 1.5), F(0, 0.52, 0.42), 4 },
		{ "tube", V(1.5, 1.2, 1.2), F(0, 0, 1.3) * LONGWAYS, 2 },
		{ "tube", V(0.3, 1.5, 1.5), F(0, 0, 0.86) * LONGWAYS, 4 },
		{ "tube", V(0.34, 1.7, 1.7), F(0, 0, 1.96) * LONGWAYS, 1 },
		{ "wedge", V(0.44, 0.5, 1.3), o(V(-0.8, -0.5, -0.3), V(0.3, 0, -1), -Y_), 2 },
	}
	for i = 1, 4 do
		-- (a finger: folded, its knuckle a ball)
		local x = (i - 2.5) * 0.43
		table.insert(out, { "tube", V(0.92, 0.42, 0.42), F(x, -0.05, -0.62) * UPRIGHT, 1 })
		table.insert(out, { "ball", V(0.46, 0.46, 0.46), F(x, 0.4, -0.6), 2 })
		table.insert(out, { "glow", V(x, 0.66, -0.5), V(x, 0.66, 0.4), 0.08 })
	end
	return out
end
-- (a boot of steel: its top at the origin, its sole at +Y 4, its toe to +Z)
function SHAPES.boot()
	return {
		{ "tube", V(2.2, 1.3, 1.3), F(0, 1.4, -0.35) * UPRIGHT, 1 },
		{ "tube", V(0.34, 1.7, 1.7), F(0, 0.4, -0.35) * UPRIGHT, 4 },
		{ "tube", V(0.26, 1.44, 1.44), F(0, 1.9, -0.35) * UPRIGHT, 2 },
		{ "tube", V(1.3, 1.2, 1.2), F(0, 2.9, -0.2), 1 },
		{ "wedge", V(1.2, 0.86, 1.2), o(V(0, 3.0, 1.35), Z_, -Y_), 1 },
		{ "block", V(1.44, 0.36, 2.5), F(0, 3.62, 0.5), 2 },
		{ "wedge", V(1.3, 0.34, 0.7), o(V(0, 3.62, 2.05), Z_, -Y_), 2 },
		{ "block", V(1.5, 0.3, 0.8), F(0, 3.9, -0.4), 4 },
		{ "glow", V(0.68, 3.4, -0.6), V(0.68, 3.4, 1.7), 0.1 },
		{ "glow", V(-0.68, 3.4, -0.6), V(-0.68, 3.4, 1.7), 0.1 },
		{ "glow", V(0, 0.7, 0.34), V(0, 2.4, 0.34), 0.08 },
	}
end
-- (stands on the floor: its foot at the origin, 4 tall)
function SHAPES.nail()
	return {
		{ "tube", V(2.7, 0.42, 0.42), F(0, 2.2, 0) * UPRIGHT, 1 },
		{ "tube", V(0.32, 1.15, 1.15), F(0, 3.65, 0) * UPRIGHT, 2 },
		{ "tube", V(0.2, 0.7, 0.7), F(0, 3.88, 0) * UPRIGHT, 4 },
		{ "wedge", V(0.4, 0.95, 0.21), o(V(0, 0.4, 0.105), Z_, -Y_), 1 },
		{ "wedge", V(0.4, 0.95, 0.21), o(V(0, 0.4, -0.105), -Z_, -Y_), 1 },
		{ "glow", V(0.22, 0.9, 0), V(0.22, 3.4, 0), 0.08 },
		{ "glow", V(-0.22, 0.9, 0), V(-0.22, 3.4, 0), 0.08 },
	}
end
function SHAPES.post()
	return {
		{ "tube", V(0.5, 1.7, 1.7), F(0, 0.25, 0) * UPRIGHT, 2 },
		{ "tube", V(0.3, 1.25, 1.25), F(0, 0.6, 0) * UPRIGHT, 4 },
		{ "tube", V(3, 0.72, 0.72), F(0, 2, 0) * UPRIGHT, 1 },
		{ "tube", V(0.3, 1.1, 1.1), F(0, 3.3, 0) * UPRIGHT, 4 },
		{ "tube", V(0.36, 1.3, 1.3), F(0, 3.62, 0) * UPRIGHT, 2 },
		{ "wedge", V(0.5, 0.6, 0.3), o(V(0, 4.05, 0.15), Z_, Y_), 4 },
		{ "wedge", V(0.5, 0.6, 0.3), o(V(0, 4.05, -0.15), -Z_, Y_), 4 },
		{ "glow", V(0.38, 0.8, 0), V(0.38, 3.1, 0), 0.08 },
		{ "glow", V(-0.38, 0.8, 0), V(-0.38, 3.1, 0), 0.08 },
		{ "glow", V(0, 0.8, 0.38), V(0, 3.1, 0.38), 0.08 },
		{ "glow", V(0, 0.8, -0.38), V(0, 3.1, -0.38), 0.08 },
	}
end
-- (its mouth down at the origin, 4 tall)
function SHAPES.bell()
	return {
		{ "tube", V(0.5, 3.7, 3.7), F(0, 0.3, 0) * UPRIGHT, 4 },
		{ "tube", V(0.7, 3.2, 3.2), F(0, 0.85, 0) * UPRIGHT, 1 },
		{ "tube", V(1, 2.7, 2.7), F(0, 1.6, 0) * UPRIGHT, 1 },
		{ "tube", V(0.24, 2.84, 2.84), F(0, 2, 0) * UPRIGHT, 4 },
		{ "tube", V(0.7, 2.3, 2.3), F(0, 2.4, 0) * UPRIGHT, 1 },
		{ "tube", V(0.5, 1.6, 1.6), F(0, 2.95, 0) * UPRIGHT, 2 },
		{ "tube", V(0.6, 0.6, 0.6), F(0, 3.4, 0) * UPRIGHT, 4 },
		{ "ball", V(0.9, 0.9, 0.9), F(0, 0.05, 0), 2 },
		{ "glow", V(-1.42, 1.3, 0), V(-1.2, 2.6, 0), 0.1 },
		{ "glow", V(1.42, 1.3, 0), V(1.2, 2.6, 0), 0.1 },
		{ "glow", V(0, 1.3, -1.42), V(0, 2.6, -1.2), 0.1 },
	}
end
-- (its foot at the origin, 4 tall: three flat spires through one another, so it comes to a point from
-- wherever you look, and small ones leaning out round its foot)
function SHAPES.crystal()
	local out: { Piece } = {}
	local function spire(t: CFrame, tall: number, w: number, thick: number, c: number)
		local body = tall * 0.52
		table.insert(out, { "block", V(thick, body, w), t * F(0, body / 2, 0), c })
		table.insert(out, { "wedge", V(thick, tall - body, w / 2), t * o(V(0, (tall + body) / 2, w / 4), Z_, Y_), c })
		table.insert(out, { "wedge", V(thick, tall - body, w / 2), t * o(V(0, (tall + body) / 2, -w / 4), -Z_, Y_), c })
	end
	for i = 0, 2 do
		spire(A(0, i * pi / 3 + 0.4, 0), 4 - i * 0.24, 1.36, 0.42, if i == 1 then 2 else 1)
	end
	for i = 1, 4 do
		local a = i * 1.62 + 0.5
		spire(F(cos(a) * 0.62, 0, sin(a) * 0.62) * A(0, -a, 0) * A(0, 0, -0.5 - (i % 2) * 0.16), 1.5 + (i % 3) * 0.42, 0.62, 0.3, if i % 2 == 0 then 1 else 2)
	end
	table.insert(out, { "glow", V(0.1, 0.3, 0.72), V(0.1, 2.1, 0.72), 0.09 })
	table.insert(out, { "glow", V(0.1, 2.1, 0.72), V(0, 4, 0), 0.09 })
	table.insert(out, { "glow", V(0.62, 0.3, -0.4), V(0.62, 2, -0.4), 0.09 })
	table.insert(out, { "glow", V(0.62, 2, -0.4), V(0, 3.7, 0), 0.09 })
	return out
end

-- (a giant of stone from the hips up: its hips at the origin, its crown at +Y 4, looking along +Z)
function SHAPES.torso()
	local out: { Piece } = {
		{ "tube", V(1, 1.2, 1.2), F(0, 0.42, 0) * UPRIGHT, 2 },
		{ "tube", V(0.24, 1.44, 1.44), F(0, 0.1, 0) * UPRIGHT, 4 },
		{ "tube", V(2.1, 1.36, 1.36), F(0, 1.42, 0), 1 },
		-- (the chest comes forward and narrows down to the belly)
		{ "wedge", V(1.9, 0.5, 1.2), o(V(0, 1.34, 0.72), -Y_, Z_), 1 },
		{ "wedge", V(1.9, 0.5, 1.2), o(V(0, 1.34, -0.72), -Y_, -Z_), 2 },
		{ "tube", V(0.5, 0.8, 0.8), F(0, 2.1, 0) * UPRIGHT, 2 },
		-- (the head, its brow, its jaw, the crest)
		{ "tube", V(0.8, 1, 1), F(0, 2.72, 0.06) * UPRIGHT, 1 },
		{ "wedge", V(0.86, 0.3, 0.6), o(V(0, 2.98, 0.46), Z_, Y_), 4 },
		{ "wedge", V(0.92, 0.36, 0.5), o(V(0, 3.2, 0.26), Z_, Y_), 1 },
		{ "wedge", V(0.92, 0.36, 0.4), o(V(0, 3.2, -0.2), -Z_, Y_), 1 },
		{ "wedge", V(0.7, 0.3, 0.34), o(V(0, 2.5, 0.6), Z_, -Y_), 2 },
		{ "wedge", V(0.2, 0.7, 1.3), o(V(0, 3.62, -0.1), -Z_, Y_), 4 },
		{ "glow", V(-0.32, 2.86, 0.54), V(-0.08, 2.8, 0.55), 0.1 },
		{ "glow", V(0.32, 2.86, 0.54), V(0.08, 2.8, 0.55), 0.1 },
		{ "glow", V(-0.8, 1.86, 1.0), V(0, 1.1, 0.86), 0.08 },
		{ "glow", V(0.8, 1.86, 1.0), V(0, 1.1, 0.86), 0.08 },
	}
	for _, x in { -1, 1 } do
		-- (shoulders: two slabs, one over the other)
		table.insert(out, { "wedge", V(1.5, 0.74, 0.95), o(V(1.42 * x, 1.94, 0), X_ * x, Y_), 4 })
		table.insert(out, { "wedge", V(1.2, 0.5, 0.8), o(V(1.36 * x, 1.42, 0), X_ * x, -Y_), 2 })
	end
	return out
end
-- (its arm: the shoulder at the origin, the knuckles at +Y 4)
function SHAPES.limb()
	return {
		{ "tube", V(1.5, 0.86, 0.86), F(0, 0.7, 0) * UPRIGHT, 2 },
		{ "ball", V(1, 1, 1), F(0, 1.5, 0), 4 },
		{ "tube", V(1.3, 1, 1), F(0, 2.3, 0) * UPRIGHT, 1 },
		{ "wedge", V(0.9, 0.34, 1.3), o(V(0, 2.3, 0.6), -Y_, Z_), 1 },
		{ "wedge", V(0.9, 0.34, 1.3), o(V(0, 2.3, -0.6), -Y_, -Z_), 2 },
		{ "tube", V(0.26, 1.24, 1.24), F(0, 2.86, 0) * UPRIGHT, 4 },
		-- (the fist: a roll of stone and four knuckles)
		{ "tube", V(1.4, 1.12, 1.12), F(0, 3.42, 0), 1 },
		{ "ball", V(0.5, 0.5, 0.5), F(-0.5, 3.86, 0.16), 2 },
		{ "ball", V(0.5, 0.5, 0.5), F(-0.17, 3.9, 0.16), 2 },
		{ "ball", V(0.5, 0.5, 0.5), F(0.17, 3.9, 0.16), 2 },
		{ "ball", V(0.5, 0.5, 0.5), F(0.5, 3.86, 0.16), 2 },
		{ "glow", V(0.5, 1.8, 0.52), V(0.5, 2.9, 0.52), 0.07 },
		{ "glow", V(-0.5, 1.8, 0.52), V(-0.5, 2.9, 0.52), 0.07 },
	}
end
-- (something great that swims: its tail at the origin, its nose at +Y 4, its belly +Z)
function SHAPES.whale()
	local out: { Piece } = {
		{ "tube", V(1.6, 1.24, 1.24), F(0, 2.28, -0.02) * UPRIGHT, 2 },
		{ "wedge", V(0.86, 0.3, 1.7), o(V(0, 2.3, 0.66), -Y_, Z_), 1 },
		{ "tube", V(0.9, 0.9, 0.9), F(0, 1.1, 0) * UPRIGHT, 2 },
		{ "wedge", V(1.24, 0.62, 1), o(V(0, 3.55, -0.31), Y_, -Z_), 2 },
		{ "wedge", V(1.24, 0.5, 0.94), o(V(0, 3.52, 0.25), Y_, Z_), 1 },
		{ "wedge", V(1, 0.6, 1.3), o(V(0, 0.92, -0.3), -Y_, -Z_), 2 },
		{ "wedge", V(1, 0.46, 1.3), o(V(0, 0.92, 0.23), -Y_, Z_), 1 },
		{ "block", V(0.4, 0.9, 0.3), F(0, 0.5, 0), 2 },
		{ "wedge", V(0.2, 0.62, 0.9), o(V(0, 2.1, -0.9), -Y_, -Z_), 4 },
		{ "glow", V(0.64, 3.5, 0.02), V(0.64, 1.5, 0.02), 0.07 },
		{ "glow", V(-0.64, 3.5, 0.02), V(-0.64, 1.5, 0.02), 0.07 },
		{ "ball", V(0.2, 0.2, 0.2), F(0.6, 3.2, -0.2), 4 },
		{ "ball", V(0.2, 0.2, 0.2), F(-0.6, 3.2, -0.2), 4 },
	}
	for _, x in { -1, 1 } do
		table.insert(out, { "wedge", V(0.84, 0.2, 1.2), o(V(0.72 * x, 0.2, 0), V(x, -0.35, 0), -Z_), 4 })
		table.insert(out, { "wedge", V(0.76, 0.18, 1.3), o(V(1.1 * x, 2.4, 0.3), V(x, -0.7, 0.2), -Z_), 1 })
	end
	return out
end
-- (a spark with a body: six points, 4 from tip to tip)
function SHAPES.star()
	local out: { Piece } = {}
	for i = 1, 6 do
		local way = if i == 1 then Y_ elseif i == 2 then -Y_ elseif i == 3 then X_ elseif i == 4 then -X_ elseif i == 5 then Z_ else -Z_
		local up = if i <= 2 then X_ elseif i <= 4 then Z_ else Y_
		table.insert(out, { "wedge", V(0.7, 0.36, 1.9), o(way * 1.05 + up * 0.17, way, up), if i % 2 == 0 then 1 else 4 })
		table.insert(out, { "wedge", V(0.7, 0.36, 1.9), o(way * 1.05 - up * 0.17, way, -up), if i % 2 == 0 then 4 else 1 })
		table.insert(out, { "glow", way * 0.2, way * 2, 0.12 })
	end
	return out
end
-- (a Hunter's double, in pieces: 4 is life-size. Broad shoulders, thin at the waist, a hood, a line of light
-- for its eyes, its breast and its back. An arm and a leg hang from the origin)
function SHAPES.chest()
	return {
		{ "wedge", V(2, 0.58, 2.1), o(V(0, 0.02, -0.28), -Y_, -Z_), 1 },
		{ "wedge", V(2, 0.58, 2.1), o(V(0, 0.02, 0.28), -Y_, Z_), 2 },
		{ "tube", V(1.5, 0.8, 0.8), F(0, -0.8, 0), 2 },
		{ "ball", V(1.02, 1.02, 1.02), F(1.42, 0.72, 0), 4 },
		{ "ball", V(1.02, 1.02, 1.02), F(-1.42, 0.72, 0), 4 },
		{ "glow", V(-0.72, 0.86, -0.6), V(0, -0.15, -0.36), 0.12 },
		{ "glow", V(0.72, 0.86, -0.6), V(0, -0.15, -0.36), 0.12 },
		{ "glow", V(0, 0.95, 0.62), V(0, -0.75, 0.2), 0.14 },
	} :: { Piece }
end
function SHAPES.head()
	return {
		{ "ball", V(1.2, 1.2, 1.2), F(0, 0, 0), 1 },
		{ "wedge", V(1.06, 0.56, 1.3), o(V(0, 0.42, 0.2), Z_ - Y_ * 0.5, Y_), 2 },
		{ "glow", V(-0.4, 0.06, -0.58), V(0.4, 0.06, -0.58), 0.15 },
	} :: { Piece }
end
function SHAPES.arm()
	return {
		{ "tube", V(1.6, 0.66, 0.66), F(0, -0.86, 0) * UPRIGHT, 1 },
		{ "ball", V(0.8, 0.8, 0.8), F(0, -1.75, 0), 4 },
	} :: { Piece }
end
function SHAPES.leg()
	return {
		{ "tube", V(1.6, 0.74, 0.74), F(0, -0.8, 0) * UPRIGHT, 2 },
		{ "wedge", V(0.86, 0.56, 1.3), o(V(0, -1.72, -0.2), -Z_, Y_), 4 },
	} :: { Piece }
end
-- (a flower open on the floor: six broad petals round a bud; its middle at the origin, 4 from tip to tip)
function SHAPES.flower()
	local out: { Piece } = { { "ball", V(1, 0.8, 1), F(0, 0.62, 0), 4 } }
	for i = 1, 6 do
		local a = i / 6 * 2 * pi
		local way = V(cos(a), 0, sin(a))
		local along = way + Y_ * 0.5
		table.insert(out, { "wedge", V(1.25, 0.3, 1.8), o(way * 1.12 + Y_ * 0.5, along, Y_), if i % 2 == 0 then 1 else 2 })
	end
	return out
end

-- ── what else a Hunter may hold, grown (Kit.OWN says which family is which) ──
-- (a bow held by its lower end: its belly to +Z, bladed; its string a line of light)
function SHAPES.bow()
	local out: { Piece } = {}
	local R, n = 2.5, 6
	local function at(t: number): CFrame
		return F(0, 2 + R * sin(t), -1.5 + R * cos(t)) * A(-t, 0, 0)
	end
	for i = 1, n do
		local t = ((i - 0.5) / n * 2 - 1) * 0.927
		local w = 0.44 - math.abs(i - 3.5) * 0.07
		table.insert(out, { "block", V(0.26, 0.86, w), at(t), if i % 2 == 0 then 1 else 2 })
		if i ~= 3 and i ~= 4 then
			table.insert(out, { "wedge", V(0.86, 0.16, 0.34), at(t) * o(V(0, 0, w / 2 + 0.16), Z_, X_), 1 })
			table.insert(out, { "glow", (at(t) * F(0, -0.42, w / 2 + 0.33)).Position, (at(t) * F(0, 0.42, w / 2 + 0.33)).Position, 0.08 })
		end
	end
	table.insert(out, { "tube", V(1.15, 0.5, 0.5), at(0) * UPRIGHT, 3 })
	for _, x in { -1, 1 } do
		table.insert(out, { "tube", V(0.16, 0.66, 0.66), at(x * 0.25) * UPRIGHT, 4 })
		-- (the tips curl away from the string)
		table.insert(out, { "wedge", V(0.24, 0.72, 0.3), at(x * 1.02) * o(V(0, 0, 0.1), V(0, 0, 1), V(0, x, 0)), 4 })
	end
	table.insert(out, { "glow", V(0, 0.06, -0.02), V(0, 3.94, -0.02), 0.05 })
	return out
end
-- (a long haft, and a blade like a new moon at its end)
function SHAPES.scythe()
	local out: { Piece } = {
		{ "tube", V(4.1, 0.2, 0.2), F(0, 1.6, 0) * UPRIGHT, 3 },
		{ "tube", V(0.36, 0.34, 0.34), F(0, 3.5, 0) * UPRIGHT, 4 },
		{ "tube", V(0.3, 0.3, 0.3), F(0, -0.4, 0) * UPRIGHT, 4 },
		{ "tube", V(0.7, 0.16, 0.16), F(0, 1.3, 0.3) * LONGWAYS, 3 },
		{ "wedge", V(0.2, 0.5, 0.8), o(V(0, 3.72, -0.5), -Z_, Y_), 2 },
	}
	local p = { V(0, 3.7, 0), V(0, 3.96, 0.78), V(0, 3.86, 1.56), V(0, 3.46, 2.24), V(0, 2.8, 2.78) }
	local w = { 0.52, 0.48, 0.38, 0.27 }
	for i = 1, 4 do
		local a, b = p[i], p[i + 1]
		local dir = (b - a).Unit
		local mid, len = (a + b) / 2, (b - a).Magnitude
		local cf = CFrame.lookAt(mid, b, Y_)
		if i < 4 then
			table.insert(out, { "block", V(0.15, w[i], len * 1.08), cf, 1 })
			table.insert(out, { "block", V(0.2, w[i] * 0.3, len * 1.08), cf * F(0, w[i] * 0.4, 0), 2 })
		else
			table.insert(out, { "wedge", V(0.15, w[i], len * 1.1), o(mid, dir, Y_), 1 })
		end
		table.insert(out, { "glow", (cf * F(0, -w[i] / 2, len / 2)).Position, (cf * F(0, -(w[i + 1] or 0.1) / 2, -len / 2)).Position, 0.085 })
	end
	return out
end
-- (a staff: four claws round a ball)
function SHAPES.staff()
	local out: { Piece } = {
		{ "tube", V(3.5, 0.24, 0.24), F(0, 1.1, 0) * UPRIGHT, 3 },
		{ "tube", V(0.3, 0.44, 0.44), F(0, 2.7, 0) * UPRIGHT, 4 },
		{ "tube", V(0.2, 0.36, 0.36), F(0, 0.3, 0) * UPRIGHT, 4 },
		{ "ball", V(0.96, 0.96, 0.96), F(0, 3.4, 0), 2 },
		{ "glow", V(0, 3.0, 0), V(0, 3.86, 0), 0.5 },
	}
	for i = 0, 3 do
		local t = F(0, 2.8, 0) * A(0, i * pi / 2, 0)
		table.insert(out, { "wedge", V(0.2, 0.8, 0.34), t * F(0, 0.36, 0.5) * A(0.35, 0, 0) * o(V(0, 0, 0), V(0, 0, -1), -Y_), 1 })
		table.insert(out, { "wedge", V(0.18, 0.86, 0.3), t * F(0, 1.02, 0.52) * A(-0.3, 0, 0) * o(V(0, 0, 0), V(0, 0, -1), Y_), 1 })
	end
	return out
end
-- (a ball in its cage at the end of a grip: for whoever holds one)
function SHAPES.orb()
	local out: { Piece } = {
		{ "tube", V(1.5, 0.34, 0.34), F(0, 0.3, 0) * UPRIGHT, 3 },
		{ "tube", V(0.3, 0.8, 0.8), F(0, 1.05, 0) * UPRIGHT, 4 },
		{ "ball", V(2.1, 2.1, 2.1), F(0, 2.6, 0), 1 },
		{ "tube", V(0.24, 2.5, 2.5), F(0, 2.6, 0) * UPRIGHT, 4 },
		{ "tube", V(0.2, 2.44, 2.44), F(0, 2.6, 0), 2 },
		{ "wedge", V(0.3, 0.7, 0.3), o(V(0, 3.95, 0.15), Z_, Y_), 4 },
		{ "wedge", V(0.3, 0.7, 0.3), o(V(0, 3.95, -0.15), -Z_, Y_), 4 },
	}
	for i = 0, 5 do
		local a, b = i / 6 * 2 * pi, (i + 1) / 6 * 2 * pi
		table.insert(out, { "glow", V(0.14, 2.6 + cos(a) * 1.2, sin(a) * 1.2), V(0.14, 2.6 + cos(b) * 1.2, sin(b) * 1.2), 0.08 })
	end
	return out
end
-- (a book as tall as a door, held by its back)
function SHAPES.book()
	return {
		{ "tube", V(4, 0.7, 0.7), F(0, 2, 0) * UPRIGHT, 2 },
		{ "block", V(0.16, 4, 2.7), F(0.34, 2, 1.35), 1 },
		{ "block", V(0.16, 4, 2.7), F(-0.34, 2, 1.35), 1 },
		{ "block", V(0.54, 3.7, 2.46), F(0, 2, 1.28), 5 },
		{ "block", V(0.2, 0.5, 2.7), F(0.38, 3.3, 1.36), 4 },
		{ "block", V(0.2, 0.5, 2.7), F(-0.38, 3.3, 1.36), 4 },
		{ "block", V(0.2, 0.5, 2.7), F(0.38, 0.7, 1.36), 4 },
		{ "block", V(0.2, 0.5, 2.7), F(-0.38, 0.7, 1.36), 4 },
		{ "tube", V(0.96, 0.9, 0.9), F(0, 2, 1.4), 4 },
		{ "glow", V(0.44, 1.2, 1.4), V(0.44, 2.8, 1.4), 0.12 },
		{ "glow", V(-0.44, 1.2, 1.4), V(-0.44, 2.8, 1.4), 0.12 },
		{ "glow", V(0, 0.2, 2.56), V(0, 3.8, 2.56), 0.1 },
	}
end
-- (a wheel of blades: its grip across the middle)
function SHAPES.disc()
	local out: { Piece } = { { "tube", V(3, 0.24, 0.24), F(0, 2, 0) * UPRIGHT, 3 } }
	for i = 1, 8 do
		local a = i / 8 * 2 * pi
		local t = F(0, 2, 0) * A(a, 0, 0)
		table.insert(out, { "block", V(0.22, 0.5, 1.26), t * F(0, 1.45, 0), if i % 2 == 0 then 1 else 2 })
		table.insert(out, { "wedge", V(1.3, 0.2, 0.44), t * o(V(0, 1.9, 0.06), Y_, X_), 1 })
		table.insert(out, { "glow", (t * F(0, 2.12, -0.62)).Position, (t * F(0, 2.12, 0.62)).Position, 0.08 })
	end
	return out
end
-- (a fan of steel, open)
function SHAPES.fan()
	local out: { Piece } = { { "tube", V(0.5, 0.6, 0.6), F(0, 0.1, 0), 4 }, { "tube", V(1, 0.26, 0.26), F(0, -0.4, 0) * UPRIGHT, 3 } }
	for i = -2, 2 do
		local t = F(0, 0.1, 0) * A(i * 0.32, 0, 0)
		table.insert(out, { "wedge", V(0.14, 2.8, 0.44), t * o(V(0, 1.5, 0.22), Z_, -Y_), if i % 2 == 0 then 1 else 2 })
		table.insert(out, { "wedge", V(0.14, 2.8, 0.44), t * o(V(0, 1.5, -0.22), -Z_, -Y_), if i % 2 == 0 then 1 else 2 })
		table.insert(out, { "wedge", V(0.14, 0.9, 0.44), t * o(V(0, 3.35, 0.22), Z_, Y_), 4 })
		table.insert(out, { "wedge", V(0.14, 0.9, 0.44), t * o(V(0, 3.35, -0.22), -Z_, Y_), 4 })
		table.insert(out, { "glow", (t * F(0, 0.4, 0)).Position, (t * F(0, 3.7, 0)).Position, 0.08 })
	end
	return out
end
-- (a whip of blades: links that lie one behind the other)
function SHAPES.whip()
	local out: { Piece } = { { "tube", V(1, 0.3, 0.3), F(0, -0.1, 0) * UPRIGHT, 3 }, { "tube", V(0.16, 0.6, 0.6), F(0, 0.46, 0) * UPRIGHT, 4 } }
	local was = V(0, 0.6, 0)
	for i = 1, 7 do
		local y = 0.6 + i * 0.48
		local at = V(0, y, sin(i * 0.8) * 0.34)
		local mid, dir = (was + at) / 2, (at - was).Unit
		local w = 0.62 - i * 0.045
		local cf = CFrame.lookAt(mid, at, X_)
		table.insert(out, { "wedge", V(w, 0.2, 0.62), cf * F(0, 0, 0), if i % 2 == 0 then 1 else 2 })
		table.insert(out, { "glow", was, at, 0.07 })
		was = at
		if i == 7 then
			table.insert(out, { "wedge", V(0.5, 0.16, 0.9), CFrame.lookAt(at + dir * 0.4, at + dir * 2, X_), 4 })
		end
	end
	return out
end
-- (made out of the ones above: a hand on an arm, a shield held by its rim, a bell held by its ring)
local function turned(name: string, by: CFrame, k: number): { Piece }
	local out: { Piece } = {}
	for _, p in SHAPES[name]() do
		if p[1] == "glow" then
			table.insert(out, { "glow", by * (p[2] * k), by * (p[3] * k), p[4] * k })
		else
			table.insert(out, { p[1], p[2] * k, by * F(p[3].Position * k) * p[3].Rotation, p[4] })
		end
	end
	return out
end
function SHAPES.gauntlet()
	return with({
		{ "tube", V(1.5, 0.8, 0.8), F(0, 0.5, 0) * UPRIGHT, 2 },
		{ "tube", V(0.24, 1.2, 1.2), F(0, -0.1, 0) * UPRIGHT, 4 },
	}, turned("fist", F(0, 2.9, 0) * A(pi / 2, 0, 0), 0.92))
end
function SHAPES.claw()
	local out: { Piece } = {
		{ "tube", V(1.5, 0.8, 0.8), F(0, 0.4, 0) * UPRIGHT, 2 },
		{ "tube", V(0.3, 1.3, 1.3), F(0, 1.1, 0) * UPRIGHT, 4 },
		{ "tube", V(1.7, 0.7, 0.7), F(0, 1.5, 0), 1 },
	}
	for i = -1, 1 do
		local x = i * 0.58
		table.insert(out, { "block", V(0.2, 1.1, 0.5), F(x, 2.1, 0), 1 })
		table.insert(out, { "wedge", V(0.2, 1.5, 0.5), o(V(x, 3.38, 0), Z_, Y_), 1 })
		table.insert(out, { "wedge", V(0.9, 0.18, 0.2), o(V(x, 2.1, 0.34), Z_, X_), 1 })
		table.insert(out, { "glow", V(x, 1.7, 0.44), V(x, 2.6, 0.3), 0.08 })
		table.insert(out, { "glow", V(x, 2.6, 0.27), V(x, 4.1, -0.2), 0.08 })
	end
	return out
end
function SHAPES.rim()
	return turned("shield", CFrame.fromMatrix(V(0, 2, 0), -Z_, -Y_, -X_), 1)
end
function SHAPES.handbell()
	return turned("bell", F(0, 4, 0) * A(pi, 0, 0), 1)
end
-- how long each is from its origin to its end, in its own numbers (G.set's `size` is that)
local LONG: { [string]: number } = { shield = 4, fist = 2 }
Kit.SHAPES = SHAPES
-- which of them a weapon of that family is (the first that its name holds)
local AS: { { string } } = {
	{ "shieldspear", "spear" }, { "shield", "shield" }, { "buckler", "shield" }, { "kusarigama", "scythe" }, { "scythe", "scythe" }, { "sickle", "scythe" }, { "karambit", "knife" },
	{ "axe", "axe" }, { "halberd", "axe" }, { "bardiche", "axe" }, { "warpick", "axe" },
	{ "hammer", "hammer" }, { "mace", "hammer" }, { "maul", "hammer" }, { "flail", "hammer" }, { "club", "hammer" }, { "gauntlet", "fist" }, { "tonfa", "fist" },
	{ "spear", "spear" }, { "trident", "spear" }, { "lance", "spear" }, { "glaive", "spear" }, { "javelin", "spear" },
	{ "dagger", "knife" }, { "sai", "knife" }, { "katar", "knife" }, { "claws", "knife" }, { "kunai", "knife" }, { "tanto", "knife" }, { "shuriken", "knife" },
}
-- and what it is when the thing itself grows: a bow stays a bow
local OWN: { { string } } = {
	{ "shieldspear", "spear" }, { "shield", "rim" }, { "buckler", "rim" }, { "gauntlet", "gauntlet" }, { "tonfa", "gauntlet" }, { "claws", "claw" },
	{ "bow", "bow" }, { "harp", "bow" }, { "compound", "bow" }, { "recurve", "bow" }, { "sling", "whip" }, { "blowgun", "staff" }, { "boomerang", "disc" },
	{ "chainblade", "whip" }, { "kusarigama", "scythe" }, { "whip", "whip" }, { "bolas", "whip" }, { "beads", "whip" },
	{ "chakram", "disc" }, { "shuriken", "disc" }, { "sundisc", "disc" }, { "crescent", "disc" }, { "mirror", "disc" }, { "fan", "fan" }, { "parasol", "fan" }, { "quill", "fan" },
	{ "staff", "staff" }, { "wand", "staff" }, { "rod", "staff" }, { "scepter", "staff" }, { "tome", "book" }, { "codex", "book" }, { "tablet", "book" },
	{ "bell", "handbell" }, { "orb", "orb" }, { "crystal", "orb" }, { "prism", "orb" }, { "runestones", "orb" }, { "censer", "orb" }, { "thurible", "orb" }, { "vessel", "orb" }, { "hourglass", "orb" }, { "lotus", "orb" },
}
Kit.OWN, Kit.AS = OWN, AS

function Kit.join(K: any, T: any): any
	local G: any = {}

	function G.skin(I: any): any
		return SKIN[I.el] or SKIN.physical
	end
	-- (a Block goes through client/FxShipped, which makes splinters of loose ones: these are parts of a whole)
	local function piece(kind: string, size: Vector3, cf: CFrame, color: Color3, mat: any, life: number): BasePart
		local shape = if kind == "tube" then Enum.PartType.Cylinder elseif kind == "ball" then Enum.PartType.Ball else Enum.PartType.Wedge
		local p = K.part({ Name = "Forged", Shape = shape, Size = size, CFrame = cf, Color = color, Material = mat }, life + 1.2)
		if kind == "block" then
			pcall(function()
				p.Shape = Enum.PartType.Block
			end)
		end
		return p
	end
	-- how a line of light lies between two points of the shape
	local function rod(a: Vector3, b: Vector3): (CFrame, number)
		local up = if math.abs((b - a).Unit.Y) > 0.98 then X_ else Y_
		return CFrame.lookAt((a + b) / 2, b, up), (b - a).Magnitude
	end
	function G.make(I: any, kind: string, life: number, more: any?): any
		local skin = (more and more.skin) or G.skin(I)
		local mat = (Enum.Material :: any)[skin[5]] or Enum.Material.Metal
		local s: any = { parts = {}, rel = {}, size = {}, glow = {}, long = LONG[kind] or 4, k = 0.05, kind = kind }
		local far = F(I.at - V(0, 60, 0))
		for _, x in SHAPES[kind]() do
			if x[1] == "glow" then
				local cf, len = rod(x[2], x[3])
				local w = x[4]
				local p = K.part({ Name = "Bar", Size = V(w, w, len) * s.k, CFrame = far, Color = if more and more.hot then I.pal.glow else I.pal.core, Material = Enum.Material.Neon }, life + 1.2)
				table.insert(s.parts, p)
				table.insert(s.rel, cf)
				table.insert(s.size, V(w, w, len))
				s.glow[#s.parts] = true
			else
				local c = if x[4] == 5 then rgb(238, 228, 204) else skin[x[4]] -- (5: paper)
				table.insert(s.parts, piece(x[1], x[2] * s.k, far, c, if x[4] == 3 then Enum.Material.Wood else mat, life))
				table.insert(s.rel, x[3])
				table.insert(s.size, x[2])
			end
		end
		return s
	end
	-- put there, `size` studs long (kept as it was if not told)
	function G.set(s: any, cf: CFrame, size: number?)
		local k = if size then max(0.02, size / s.long) else s.k
		local grown = math.abs(k - s.k) > 0.004
		s.k = k
		for i, p in s.parts do
			local rel = s.rel[i]
			if grown then
				p.Size = s.size[i] * k
			end
			p.CFrame = cf * F(rel.Position * k) * rel.Rotation
		end
	end
	function G.clear(s: any, t: number)
		for _, p in s.parts do
			p.Transparency = t
		end
	end
	function G.parts(...: any): { BasePart }
		local out = {}
		for _, s in { ... } do
			for _, p in s.parts or s do
				table.insert(out, p)
			end
		end
		return out
	end
	-- the shape a Hunter's own weapon has
	function G.weaponOf(model: any, else_: string): string
		local fam = model and model:GetAttribute("WeaponFamily")
		if type(fam) ~= "string" then
			return else_
		end
		for _, x in AS do
			if string.find(fam, x[1], 1, true) then
				return x[2]
			end
		end
		return else_
	end

	-- the same, but what they really hold: a bow, a book, a wheel of blades (for a thing that grows, not
	-- for one that must cut or fly)
	function G.ownOf(model: any, else_: string): string
		local fam = model and model:GetAttribute("WeaponFamily")
		if type(fam) == "string" then
			for _, x in OWN do
				if string.find(fam, x[1], 1, true) then
					return x[2]
				end
			end
		end
		return G.weaponOf(model, else_)
	end

	-- links that lie from one point to another, hanging `sag` studs in the middle
	function G.chain(I: any, n: number, life: number): any
		local skin = G.skin(I)
		local s: any = { parts = {} }
		for i = 1, n do
			table.insert(s.parts, piece("block", V(0.5, 0.2, 1), F(I.at - V(0, 60, 0)), skin[if i % 2 == 0 then 1 else 2], Enum.Material.Metal, life))
		end
		return s
	end
	function G.layChain(s: any, a: Vector3, b: Vector3, sag: number?, wide: number?)
		local n = #s.parts
		-- (few links on a long way are bigger ones)
		local w = (wide or 1) * clamp((b - a).Magnitude / n / 1.05, 0.8, 1.9)
		local function at(u: number): Vector3
			return a:Lerp(b, u) - V(0, sin(u * pi) * (sag or 0), 0)
		end
		for i, p in s.parts do
			local p0, p1 = at((i - 1) / n), at(i / n)
			local len = max(0.05, (p1 - p0).Magnitude)
			p.Size = V(0.5 * w, 0.2 * w, len * 1.12)
			p.CFrame = CFrame.lookAt((p0 + p1) / 2, p1 + V(0, 1e-4, 0)) * A(0, 0, (i % 2) * pi / 2)
		end
	end

	-- a piece of the floor: `long` along +Z, its top at the origin. (made small, like all the others: a big
	-- flat piece is taken for a stroke of light by client/FxShipped. G.set(s, cf, 1) gives it its size)
	function G.slab(I: any, at: Vector3, long: number, wide: number, life: number): any
		local stone, mat = rgb(128, 124, 120), Enum.Material.Slate
		pcall(function()
			local X = require(script.Parent:WaitForChild("FxPieces")) :: any
			local c, m = X.blows().surface(at)
			-- (of the floor's own stone: paler than the floor and dead flat it was a row of boards)
			stone = c:Lerp(rgb(140, 134, 128), 0.12)
			if not string.find((m :: any).Name, "Neon") and not string.find((m :: any).Name, "Glass") then
				mat = m
			end
		end)
		local s: any = { parts = {}, rel = {}, size = {}, glow = {}, long = 1, k = 0.05 }
		local function add(kind: string, size: Vector3, cf: CFrame, tone: number)
			table.insert(s.parts, piece(kind, size * s.k, F(at) * cf, stone:Lerp(BLACK, tone), mat, life))
			table.insert(s.rel, cf)
			table.insert(s.size, size)
		end
		local n = clamp(math.ceil(long / (wide * 0.5)), 3, 7)
		local step = long / n
		local thick = clamp(wide * 0.22, 0.5, 1.3)
		for i = 1, n do
			local z = (i - 0.5) * step - long / 2
			local u = math.abs((i - 0.5) / n * 2 - 1)
			local w = wide * (1 - u * u * 0.3)
			-- (two flags to a row, split off the middle, each at its own height and lean)
			local cut = wide * 0.09 * ((i * 7) % 5 - 2)
			for _, side in { -1, 1 } do
				local own = w / 2 - side * cut - 0.07
				local q = (i * 3 + side) % 5
				-- (a flag, however small the floor it came from: never as thick as a cube)
				local size = V(own, min(thick * (0.85 + q * 0.09), math.max(own, step) * 0.34), step * (0.93 + q * 0.015))
				local cf = F(side * (w / 2 - own / 2), -thick / 2 + (q - 2) * 0.08, z + (q - 2) * step * 0.02) * A(math.rad((q - 2) * 1.5), math.rad((q - 2) * side * 1.3), math.rad((2 - q) * 1.7))
				add("block", size, cf, 0.02 + 0.07 * q)
				-- (broken off at the sides, not sawn)
				local size2 = V(step * (0.6 + q * 0.07), thick * 0.9, wide * (0.1 + q * 0.035))
				add("wedge", size2, o(V(side * (w / 2 + size2.Z / 2 - 0.08), -thick / 2 + (q - 2) * 0.06, z + (q - 2) * step * 0.07), X_ * side, -Y_), 0.2 + q * 0.03)
			end
			-- (and what tore loose with it hangs under it)
			if i % 2 == 0 or n < 5 then
				add("wedge", V(w * 0.5, thick * 1.5, step * 0.9), o(V(cut * 1.6, -thick * 1.45, z), -Y_, X_ * (if i % 4 == 0 then 1 else -1)), 0.5)
			end
		end
		-- (both ends run out thin)
		for _, e in { -1, 1 } do
			local size = V(wide * 0.58, thick * 0.9, step * 0.7)
			add("wedge", size, o(V(wide * 0.05 * e, -size.Y / 2, e * (long / 2 + size.Z / 2 - 0.04)), Z_ * e, -Y_), 0.16)
		end
		return s
	end

	-- your double: somebody who is there for a moment, as solid as you are, in the move's colour, with a line of
	-- light for its eyes. G.pose(s, at, dir, { lean, step, arm, both, turn }) puts it there: leaning forward, a
	-- leg out before, its right arm (or both) raised so far
	local LIMBS = { { "chest", V(0, 0, 0) }, { "head", V(0, 1.62, 0) }, { "arm", V(-1.5, 1, 0) }, { "arm", V(1.5, 1, 0) }, { "leg", V(-0.5, -1, 0) }, { "leg", V(0.5, -1, 0) } }
	function G.figure(I: any, life: number, color: Color3?): any
		local s: any = { parts = {}, limbs = {}, cf = F(I.at) }
		local c = color or I.pal.glow
		local skin = { c:Lerp(I.pal.dark, 0.3), c:Lerp(I.pal.dark, 0.55), I.pal.dark, c:Lerp(I.pal.core, 0.35), "SmoothPlastic" }
		for i, l in LIMBS do
			local x = G.make(I, l[1], life, { skin = skin })
			s.limbs[i] = x
			for _, p in x.parts do
				table.insert(s.parts, p)
			end
		end
		return s
	end
	function G.pose(s: any, at: Vector3, dir: Vector3, o_: any?)
		local w = o_ or {}
		local cf = CFrame.lookAt(at, at + dir) * A(-(w.lean or 0), w.turn or 0, 0)
		s.cf = cf
		local arm, step = w.arm or 0, w.step or 0
		local turns = { 0, 0, if w.both then arm else -step * 0.8, if arm ~= 0 then arm else step * 0.8, step, -step }
		for i, l in LIMBS do
			-- (an arm hangs from the shoulder, a leg from the hip)
			local at_ = cf * F(l[2]) * A(turns[i], 0, 0)
			G.set(s.limbs[i], at_, 4)
			if i == 4 then
				s.hand = at_
			end
		end
	end
	-- (where its right hand is, and which way that arm points)
	function G.handOf(s: any): (Vector3, Vector3)
		local cf = s.hand or s.cf
		return cf * V(0, -1.9, 0), -cf.UpVector
	end

	-- a coil of steel from `base` along `axis`: `len` studs long, `r` wide, so many turns
	function G.coil(I: any, n: number, w: number, life: number): any
		local skin = G.skin(I)
		local s: any = { parts = {} }
		for i = 1, n do
			table.insert(s.parts, T.bar(I.at - V(0, 60, 0), I.at - V(0, 59, 0), w, skin[if i % 3 == 0 then 4 else 1], life, Enum.Material.Metal, 0))
		end
		return s
	end
	function G.layCoil(s: any, base: Vector3, axis: Vector3, len: number, r0: number, r1: number, turns: number, phase: number?)
		local y = axis.Unit
		local u = y:Cross(if math.abs(y.Y) > 0.95 then X_ else Y_).Unit
		local v = y:Cross(u)
		local n = #s.parts
		local function at(k: number): Vector3
			local a = k * turns * 2 * pi + (phase or 0)
			local r = r0 + (r1 - r0) * k
			return base + y * (len * k) + (u * cos(a) + v * sin(a)) * r
		end
		for i, p in s.parts do
			T.layBar(p, at((i - 1) / n), at(i / n + 0.004))
		end
	end

	-- the caster's own body. (after the cast's own little swing, which comes with the same message)
	local Anim: any = nil
	function G.act(d: any, _I: any, style: string, seconds: number, contact: number?, wait: number?)
		local ch = T.model(d)
		if not ch then
			return
		end
		local function go()
			Anim = Anim or require(script.Parent:WaitForChild("PlayerAnim"))
			Anim.swing(ch, { style = style, dur = seconds, contact = contact or seconds * 0.35, cast = true, fin = true })
		end
		Watch.after(wait or 0.03, function()
			Watch.try("the body in a play", go)
		end)
	end
	function G.dodge(d: any, dir: Vector3?, kind: string?)
		local ch = T.model(d)
		if ch then
			Watch.after(0.03, function()
				Watch.try("the body in a play", function()
					Anim = Anim or require(script.Parent:WaitForChild("PlayerAnim"))
					Anim.dodge(ch, dir, kind)
				end)
			end)
		end
	end

	local Sounds: any = nil
	function G.sound(id: string, at: Vector3, volume: number?, pitch: number?)
		Watch.try("a play's sound", function()
			Sounds = Sounds or require(script.Parent:WaitForChild("WorldSfx"))
			Sounds.play(id, at, { volume = volume or 0.6, pitch = pitch })
		end)
	end
	-- the ground gives under it: felt near by
	function G.shake(at: Vector3, k: number, me: boolean?)
		Watch.try("a play's shake", function()
			local C = require(script.Parent:WaitForChild("CombatFx")) :: any
			if me then
				C.shake(k)
			else
				C.shakeAt(at, k * 0.7, 45)
			end
		end)
	end
	-- whose body stands there now (what is drawn on a foe goes where it goes)
	function G.foe(at: Vector3, within: number?): any
		local ok, m = pcall(function()
			return (require(script.Parent:WaitForChild("CombatFx")) :: any).nearestModel(at, nil, within or 7)
		end)
		return if ok then m else nil
	end
	-- where it is now, or where it was
	function G.at(m: any, was: Vector3): Vector3
		if not m then
			return was
		end
		local ok, p = pcall(function()
			local r = m.PrimaryPart or m:FindFirstChild("HumanoidRootPart")
			return r.CFrame.Position
		end)
		return if ok and p then p else was
	end
	-- how big it is: half its width, and its height over the floor
	function G.bulk(m: any): (number, number)
		if not m then
			return 1.6, 5
		end
		local ok, r, h = pcall(function()
			local _, size = m:GetBoundingBox()
			return max(size.X, size.Z) / 2, size.Y
		end)
		if not ok or type(r) ~= "number" then
			return 1.6, 5
		end
		return clamp(r, 1.4, 14), clamp(h, 4, 44)
	end
	-- nobody sees them for a while. -> back() (and they are back by themselves when the time is up)
	function G.hide(model: any, seconds: number): () -> ()
		local shown = false
		local function set(x: number)
			pcall(function()
				for _, p in model:GetDescendants() do
					if p:IsA("BasePart") or p:IsA("Decal") then
						(p :: any).LocalTransparencyModifier = x
					end
				end
			end)
		end
		local function back()
			if not shown then
				shown = true
				set(0)
			end
		end
		set(1)
		Watch.after(seconds, back)
		return back, function()
			if not shown then
				set(1)
			end
		end
	end

	-- quick off the mark, slow at the end; and the other way round
	function G.out(x: number): number
		local y = 1 - clamp(x, 0, 1)
		return 1 - y * y * y
	end
	function G.into(x: number): number
		local y = clamp(x, 0, 1)
		return y * y * y
	end
	-- the way the caster looks now
	function G.look(d: any, I: any): Vector3
		local ch = T.model(d)
		local r = ch and ch:FindFirstChild("HumanoidRootPart")
		local l = if r then r.CFrame.LookVector else I.dir
		local flat = V(l.X, 0, l.Z)
		return if flat.Magnitude > 0.05 then flat.Unit else I.dir
	end
	G.WHITE, G.BLACK, G.floor = WHITE, BLACK, floor
	return G
end

return Kit
