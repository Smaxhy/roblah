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
-- (its foot at the origin, 4 tall)
function SHAPES.crystal()
	local out: { Piece } = {}
	for i = 0, 1 do
		local t = A(0, i * pi / 2 + 0.4, 0)
		table.insert(out, { "block", V(0.7, 2.3, 1.2), t * F(0, 1.15, 0), 1 })
		table.insert(out, { "wedge", V(0.7, 1.7, 0.6), t * o(V(0, 3.15, 0.3), Z_, Y_), 1 })
		table.insert(out, { "wedge", V(0.7, 1.7, 0.6), t * o(V(0, 3.15, -0.3), -Z_, Y_), 2 })
	end
	for i = 1, 3 do
		local a = i * 2.1 + 0.5
		local t = F(cos(a) * 0.7, 0, sin(a) * 0.7) * A(0, -a, 0) * A(0, 0, -0.42)
		table.insert(out, { "wedge", V(0.4, 1.7, 0.34), t * o(V(0, 0.8, 0.17), Z_, Y_), 2 })
		table.insert(out, { "wedge", V(0.4, 1.7, 0.34), t * o(V(0, 0.8, -0.17), -Z_, Y_), 1 })
	end
	table.insert(out, { "glow", V(0, 0.3, 0.7), V(0, 2.3, 0.7), 0.1 })
	table.insert(out, { "glow", V(0, 2.3, 0.7), V(0, 4, 0), 0.1 })
	table.insert(out, { "glow", V(0.6, 0.3, -0.36), V(0.6, 2.3, -0.36), 0.1 })
	return out
end
-- how long each is from its origin to its end, in its own numbers (G.set's `size` is that)
local LONG: { [string]: number } = { shield = 4, fist = 2 }
Kit.SHAPES = SHAPES
-- which of them a weapon of that family is (the first that its name holds)
local AS: { { string } } = {
	{ "shield", "shield" }, { "buckler", "shield" }, { "axe", "axe" }, { "scythe", "axe" }, { "sickle", "axe" }, { "halberd", "axe" }, { "bardiche", "axe" }, { "pick", "axe" },
	{ "hammer", "hammer" }, { "mace", "hammer" }, { "maul", "hammer" }, { "flail", "hammer" }, { "club", "hammer" }, { "gauntlet", "fist" }, { "tonfa", "fist" },
	{ "spear", "spear" }, { "trident", "spear" }, { "lance", "spear" }, { "glaive", "spear" }, { "javelin", "spear" }, { "staff", "spear" },
	{ "dagger", "knife" }, { "sai", "knife" }, { "katar", "knife" }, { "claws", "knife" }, { "kunai", "knife" }, { "tanto", "knife" }, { "shuriken", "knife" },
}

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
				local c = skin[x[4]]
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

	-- a piece of the floor: `long` along +Z, its top at the origin
	function G.slab(I: any, at: Vector3, long: number, wide: number, life: number): any
		local stone, mat = rgb(128, 124, 120), Enum.Material.Slate
		pcall(function()
			local X = require(script.Parent:WaitForChild("FxPieces")) :: any
			stone = X.floorColor(at):Lerp(rgb(140, 134, 128), 0.45)
		end)
		local s: any = { parts = {}, rel = {}, size = {}, glow = {}, long = 1, k = 1 }
		local n = clamp(math.ceil(long / (wide * 0.5)), 3, 9)
		local step = long / n
		local thick = clamp(wide * 0.22, 0.5, 1.3)
		for i = 1, n do
			local z = (i - 0.5) * step - long / 2
			local u = math.abs((i - 0.5) / n * 2 - 1)
			local w = wide * (1 - u * u * 0.26)
			local x = wide * 0.04 * ((i * 7) % 5 - 2)
			local size = V(w, thick * (1 + (i % 2) * 0.16), step * 1.03)
			local cf = F(x, -size.Y / 2 + (i % 2) * 0.06, z)
			table.insert(s.parts, piece("block", size, F(at) * cf, stone:Lerp(BLACK, 0.07 * (i % 3)), mat, life))
			table.insert(s.rel, cf)
			table.insert(s.size, size)
			-- (broken off at the sides, not sawn)
			for _, side in { -1, 1 } do
				local size2 = V(step * 0.94, size.Y, wide * (0.13 + ((i + side) % 3) * 0.05))
				local cf2 = o(V(x + side * (w / 2 + size2.Z / 2 - 0.05), -size.Y / 2 + (i % 2) * 0.06, z), X_ * side, -Y_)
				table.insert(s.parts, piece("wedge", size2, F(at) * cf2, stone:Lerp(BLACK, 0.18), mat, life))
				table.insert(s.rel, cf2)
				table.insert(s.size, size2)
			end
		end
		-- (both ends run out thin)
		for _, e in { -1, 1 } do
			local size = V(wide * 0.66, thick * 0.9, step * 0.7)
			local cf = o(V(0, -size.Y / 2, e * (long / 2 + size.Z / 2 - 0.04)), Z_ * e, -Y_)
			table.insert(s.parts, piece("wedge", size, F(at) * cf, stone:Lerp(BLACK, 0.12), mat, life))
			table.insert(s.rel, cf)
			table.insert(s.size, size)
		end
		return s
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
