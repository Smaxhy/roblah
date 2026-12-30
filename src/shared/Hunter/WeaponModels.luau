--[[
	WEAPON MODELS (BitLeveling): every weapon in Hunter/Weapons.luau as a 3D model on an R6
	rig, built from Parts, WedgeParts, Balls and Cylinders welded to the hand (or both hands, or
	the left arm for a shield, or the torso for a quiver or a bandolier). (v-kit) Every weapon now has a
	Blender design (Hunter/WeaponKit), which attach builds; the part builders below are what a family
	without one falls back to. One builder per family
	(Weapons.FAMILIES); each weapon's colours and shape knobs (Weapons.list c and p) make it its
	own. Every part is named "Weapon<Piece>".

		WeaponModels.attach(model, base, stars, shiny)   -- on a rig built by R6Rig; returns the parts
		WeaponModels.enchant(model, enchants)             -- (v0.20) the enchanted look over it: a glow,
		                                                  -- motes and a rune per enchant in their colours;
		                                                  -- an Infusion turns its element (Hunter/Enchants)
		WeaponModels.detach(model)                        -- take a weapon (and its effects) off again
		WeaponModels.FAMILY_LIST                          -- the families it can draw
		WeaponModels.MESH_ROLES                           -- the MeshRole values it asks the mesh kit for

	RARITY AND ELEMENT, SHOWN (runs on the server and the client; kept cheap: low rates, small
	particles, at most one light):
		★      the element breathes a little (one faint emitter), no light
		★★     edges glow, a second emitter, a dim light
		★★★    obvious: busier emitters and a real light
		Shiny  gold trim, gold sparkles, a gold-tinged light, and a gold swing trail
	Each element has its own particles: fire embers and flame licks, frost mist and glints,
	lightning sparks, venom drips and haze, void motes and dark haze, holy motes and a glow,
	wind streaks and leaves, earth dust and grit; "none" only glints (★★ up).
	Every weapon also gets a swing trail: Attachments "TrailTop" / "TrailBottom" along the blade
	or head and a Trail "WeaponTrail" between them, DISABLED (client/WeaponFx switches it on
	for a swing), element-coloured, longer and brighter with stars, gold when Shiny.
	Emitters are "WeaponAura", "WeaponAura2", "WeaponShine"; the light is "WeaponLight".

	On the rig model, attach stamps attributes the client reads (client/WeaponFx):
		WeaponBase, WeaponFamily, WeaponElement, WeaponStars, WeaponShiny, WeaponClass,
		WeaponGrade, WeaponStyle (Weapons.FAMILIES[f].fx: slash, smash, thrust, shot, ...)

	THE MESH KIT (Hunter/MeshLibrary): part names the kit already knows (Grip, Guard, Blade,
	Point, Haft, Shaft, Head, Shield, Bit, Crescent) are kept where the shape matches. A part can
	also ASK for a mesh with the attribute MeshRole (MESH_ROLES below), always sized and turned
	so its own box matches that mesh (X right, Y up, -Z forward in the part's space).
	Where the parts-only look of a piece can't be one box (a trident's prongs, a crescent, a fan,
	a caged orb, a flanged head, a double axe, a kite shield, a leaf point), the MeshRole part is
	a SOCKET: its box is the whole piece, it has a SpecialMesh "FallbackShape" scaled to nothing
	(so it's invisible as parts), and an attribute MeshId. The parts that draw the piece without
	the kit carry MeshCover = that MeshId: when the kit dresses the socket, they should hide.
]]

local Weapons = require(script.Parent:WaitForChild("Weapons"))
local Enchants = require(script.Parent:WaitForChild("Enchants"))
local MeshLibrary = require(script.Parent:WaitForChild("MeshLibrary"))
local WeaponGrips = require(script.Parent:WaitForChild("WeaponGrips"))
local GripRoom = require(script.Parent:WaitForChild("GripRoom")) :: any
local WeaponKit = require(script.Parent:WaitForChild("WeaponKit"))
local Holsters = require(script.Parent:WaitForChild("Holsters"))

local WeaponModels = {}
-- (tools/blender/dump_layout sets this to lay weapons out as a place with the mesh kit has them:
-- gauntlets and claws worn on the kit's fists)
WeaponModels.MESH_LAYOUT = false

local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
local FIRE_TEX = "rbxasset://textures/particles/fire_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"

-- the mesh roles a part may ask for, and the shape its box must have (thin: the thinnest axis;
-- square: these two axes are equal; cube: all three equal)
WeaponModels.MESH_ROLES = {
	shield_round = { thin = "X", square = "YZ" },
	shield_kite = { thin = "X" },
	shield_tower = { thin = "X" },
	shield_buckler = { thin = "X", square = "YZ" },
	blade_curved = { thin = "X", long = "Z" },
	blade_wide = { thin = "X", long = "Z" },
	axe_double = { thin = "X", long = "Z" },
	spear_leaf = { thin = "X", long = "Y" },
	trident_head = { thin = "X", long = "Y" },
	mace_flanged = { square = "XZ" },
	orb_cage = { cube = true },
	staff_crescent = { thin = "X" },
	fan_blade = { thin = "X" },
}

local function c3(t: { number }): Color3
	return Color3.fromRGB(t[1], t[2], t[3])
end

-- one piece of a weapon, welded to a limb. offset is from the limb's centre, in its space.
local function piece(model: Model, limb: BasePart, name: string, size: Vector3, offset: CFrame, color: Color3, material: Enum.Material?, kind: string?): BasePart
	local p: BasePart
	if kind == "wedge" then
		p = Instance.new("WedgePart")
	else
		p = Instance.new("Part")
		if kind == "ball" then
			(p :: Part).Shape = Enum.PartType.Ball
		elseif kind == "cyl" then
			(p :: Part).Shape = Enum.PartType.Cylinder
		end
	end
	p.Name = "Weapon" .. name
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Massless = true
    p.CastShadow=size.Magnitude>1.3 and p.Material~=Enum.Material.Neon
    if p.Material==Enum.Material.Metal then p.Reflectance=.14 end
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CFrame = limb.CFrame * offset
	p:SetAttribute("WeaponPiece", true)
	local w = Instance.new("WeldConstraint")
	w.Part0 = limb
	w.Part1 = p
	w.Parent = p
	p.Parent = model
	return p
end

-- the hand: the bottom of an arm, the blade pointing forward and a little down
local HAND = CFrame.new(0, -1.05, -0.15)
local FORWARD = HAND * CFrame.Angles(math.rad(-22), 0, 0)
-- held upright: a staff or a spear stands in front of the hand (the fist round it, the wrist
-- bent forward: R6Rig.gripFists), clear of the forearm
local UPRIGHT = CFrame.new(0, -1.0, -0.6) * CFrame.Angles(math.rad(-8), 0, 0)
-- a bow held at the side in front of the left fist, its string turned outward, clear of the arm
local BOW = CFrame.new(0, -1.0, -0.62) * CFrame.Angles(0, math.rad(-90), 0)
-- a long two-hander, held nearer level
local LEVEL = HAND * CFrame.Angles(math.rad(-12), 0, 0)
-- a short club or scepter, raised: the head forward and up, in front of the chest
local RAISED = HAND * CFrame.Angles(math.rad(-50), 0, 0)

local METAL = Enum.Material.Metal
local NEON = Enum.Material.Neon
local WOOD = Enum.Material.Wood
local FABRIC = Enum.Material.Fabric
local LEATHER = Enum.Material.Leather
local GLASS = Enum.Material.Glass
local SLATE = Enum.Material.Slate

local R90 = math.rad(90)

-- a CFrame at `from` whose -Z looks at `to` (CFrame.lookAt, written out: the same on every
-- runtime, the offline sheets included)
local function aim(from: Vector3, to: Vector3): CFrame
	local look = (to - from).Unit
	local up = if math.abs(look.Y) > 0.99 then Vector3.new(1, 0, 0) else Vector3.new(0, 1, 0)
	local right = look:Cross(up).Unit
	local up2 = right:Cross(look)
	return CFrame.new(from.X, from.Y, from.Z, right.X, up2.X, -look.X, right.Y, up2.Y, -look.Y, right.Z, up2.Z, -look.Z)
end

-- ── shape helpers ──────────────────────────────────────────────────────────
-- a disc (a short cylinder) whose axis runs along `at`'s Z (default), Y or X
local function disc(ctx, limb, name: string, at: CFrame, d: number, thick: number, color: Color3, mat: Enum.Material?, axis: string?): BasePart
	local rot = if axis == "y" then CFrame.Angles(0, 0, R90) elseif axis == "x" then CFrame.new() else CFrame.Angles(0, R90, 0)
	return ctx.piece(limb, name, Vector3.new(thick, d, d), at * rot, color, mat, "cyl")
end
-- a round rod along `at`'s Z (default), Y or X
local function rod(ctx, limb, name: string, at: CFrame, len: number, d: number, color: Color3, mat: Enum.Material?, axis: string?): BasePart
	return disc(ctx, limb, name, at, d, len, color, mat, axis)
end
-- a ring of n short bars around `at`'s X axis (in its Y-Z plane), from angle a0 to a1 (degrees;
-- 0 is -Z, 90 is +Y)
local function hoop(ctx, limb, name: string, at: CFrame, r: number, thick: number, n: number, color: Color3, mat: Enum.Material?, a0: number?, a1: number?): { BasePart }
	local from, to = a0 or 0, a1 or 360
	local span = math.rad(to - from)
	local seg = math.abs(span) * r / n * 1.12
	local out = {}
	for k = 0, n - 1 do
		local a = math.rad(from) + span * (k + 0.5) / n
		table.insert(out, ctx.piece(limb, name .. k, Vector3.new(thick, seg, thick), at * CFrame.Angles(a, 0, 0) * CFrame.new(0, 0, -r), color, mat))
	end
	return out
end
-- a symmetric point running out along `base`'s -Z: two wedges back to back (width along Y)
local function point2(ctx, limb, name: string, base: CFrame, width: number, len: number, thick: number, color: Color3, mat: Enum.Material?)
	ctx.piece(limb, name .. "A", Vector3.new(thick, width / 2, len), base * CFrame.new(0, width / 4, -len / 2), color, mat, "wedge")
	ctx.piece(limb, name .. "B", Vector3.new(thick, width / 2, len), base * CFrame.new(0, -width / 4, -len / 2) * CFrame.Angles(0, 0, math.pi), color, mat, "wedge")
end
-- the same point standing up along `base`'s +Y (width along Z)
local function spike(ctx, limb, name: string, base: CFrame, width: number, len: number, thick: number, color: Color3, mat: Enum.Material?)
	point2(ctx, limb, name, base * CFrame.Angles(R90, 0, 0), width, len, thick, color, mat)
end
-- wrap bands along a grip (z from z0 to z1 in `at`'s space)
local function wraps(ctx, limb, at: CFrame, z0: number, z1: number, n: number, d: number, color: Color3)
	for k = 1, n do
		disc(ctx, limb, "Wrap" .. k, at * CFrame.new(0, 0, z0 + (z1 - z0) * k / (n + 1)), d, 0.06, color, FABRIC)
	end
end
local function darker(c: Color3, t: number): Color3
	return c:Lerp(Color3.new(0, 0, 0), t)
end

-- ── blades ─────────────────────────────────────────────────────────────────
-- a straight blade along -Z from the hand: grip, guard, body, a wedge for the point
local function blade(ctx, limb, at: CFrame, len: number, width: number, opts: any?)
	opts = opts or {}
	local P = ctx.piece
	local c = ctx.colors
    local function form(p,key)
        return p
    end
    local long=len>2
    local thick=opts.thick or (if long then .125 else .09)
    local gripLen=opts.grip or .94
    if not opts.noGuard then     at=at*CFrame.new(0,.035,-.26)*CFrame.Angles(math.rad(if long then 10 else 4),0,math.rad(19)) end
    form(P(limb,"Grip",Vector3.new(.19,.19,gripLen),at*CFrame.new(0,0,gripLen/2-.15),c.grip,LEATHER),"Grip")
    form(P(limb,"Pommel",Vector3.new(.28,.28,.23),at*CFrame.new(0,0,gripLen-.09),c.trim,METAL,"ball"),"Collar")
    form(P(limb,"Ferrule",Vector3.new(.235,.235,.14),at*CFrame.new(0,0,-.116),c.trim,METAL),"Collar")
	if opts.wrap then
		wraps(ctx, limb, at, -0.1, gripLen - 0.25, opts.wrap, 0.23, darker(c.grip, 0.35))
	end
	if not opts.noGuard then
        local span=opts.guard or math.clamp(width*2.35+.46,.55,2.1)
        form(P(limb,"Guard",Vector3.new(.28,span,.38),at*CFrame.new(0,0,-.278),c.trim,METAL),"Quillon")
        form(P(limb,"Socket",Vector3.new(.31,width*.92,.29),at*CFrame.new(0,0,-.32),darker(c.trim,.53),METAL),"Collar")
        if long then
            for _,side in {-1,1} do
                form(P(limb,"SigilStone",Vector3.new(.095,.21,.17),at*CFrame.new(side*.157,0,-.312),c.glow,if ctx.edge then NEON else METAL),"Crystal")
            end
        end
	end
	local bodyLen = len * 0.86
	local body = at * CFrame.new(0, 0, -0.32 - bodyLen / 2)
	if opts.curve and opts.curve > 0 then
		-- a curved blade: three segments, each turned a little more
		local seg = bodyLen / 3
		local cf = at * CFrame.new(0, 0, -0.32)
		local first
		for k = 1, 3 do
			cf = cf * CFrame.Angles(math.rad(opts.curve * 9), 0, 0)
			local b = P(limb, "Blade" .. k, Vector3.new(thick, width, seg + 0.05), cf * CFrame.new(0, 0, -seg / 2), c.blade, METAL)
			first = first or b
			if ctx.edge then
				P(limb, "Edge" .. k, Vector3.new(thick * 0.6, 0.05, seg), cf * CFrame.new(0, -width / 2, -seg / 2), c.glow, NEON)
			end
			cf = cf * CFrame.new(0, 0, -seg)
		end
		local tipCf = cf * CFrame.Angles(math.rad(opts.curve * 9), 0, 0)
		form(P(limb, "Point", Vector3.new(thick, width, len * 0.16), tipCf * CFrame.new(0, 0, -len * 0.08), c.blade, METAL, "wedge"),"Point")
		if opts.gem then
			P(limb, "Gem", Vector3.new(0.24, 0.24, 0.24), at * CFrame.new(0, 0, -0.25), c.glow, NEON, "ball")
		end
		ctx.trail(limb, first, tipCf * CFrame.new(0, -width * 0.3, -len * 0.14), at * CFrame.new(0, 0, -0.45))
		ctx.focus(first)
		return
	end
	local main = P(limb, "Blade", Vector3.new(thick, width, bodyLen), body, c.blade, METAL)
	if opts.role then
		ctx.role(main, opts.role)
	end
	-- the point: a wedge (its tall end against the blade, its slope running out to the tip)
    form(P(limb,"Point",Vector3.new(thick*.725,width*.695,len*.182),at*CFrame.new(0,0,-.32-bodyLen-len*.089),c.blade,METAL,"wedge"),"Point")
	if opts.fuller or ctx.edge then
        P(limb,"Fuller",Vector3.new(thick+.009,width*.092,bodyLen*.71),body*CFrame.new(0,0,bodyLen*.079),if ctx.edge then c.glow else darker(c.blade,.55),if ctx.edge then NEON else METAL)
	end
	if opts.notched then
		for k = 1, 3 do
			P(limb, "Notch" .. k, Vector3.new(thick + 0.02, 0.12, 0.18), body * CFrame.new(0, width / 2, -bodyLen / 2 + k * bodyLen / 4), c.grip, METAL)
		end
	end

	if opts.wave then
		for k = 1, 4 do
			P(limb, "Wave" .. k, Vector3.new(thick + 0.01, 0.1, 0.12), body * CFrame.new(0, (if k % 2 == 0 then 1 else -1) * width * 0.45, -bodyLen / 2 + k * bodyLen / 5), c.glow, NEON)
		end
	end
	ctx.trail(limb, main, at * CFrame.new(0, 0, -0.32 - bodyLen - len * 0.14), at * CFrame.new(0, 0, -0.45))
	ctx.focus(main)
end

local BUILD = {}

BUILD.dagger = function(ctx, w)
	blade(ctx, ctx.right, FORWARD, (w.p.len or 1) * 1.1, 0.2, { grip = 0.55, guard = 0.5, curve = w.p.curve, wave = w.p.wave, wrap = 2 })
end
BUILD.daggers = function(ctx, w)
	blade(ctx, ctx.right, FORWARD, (w.p.len or 1) * 1.1, 0.18, { grip = 0.5, guard = 0.45, wrap = 2 })
	blade(ctx, ctx.left, FORWARD, (w.p.len or 1) * 1.1, 0.18, { grip = 0.5, guard = 0.45, wrap = 2 })
end
BUILD.sword = function(ctx, w)
	local width = w.p.width or 0.32
	blade(ctx, ctx.right, FORWARD, w.p.len or 3, width*1.14, { fuller = w.p.fuller, gem = w.p.gem, notched = w.p.notched, curve = w.p.curve, wrap = 2, role = if width >= 0.45 and not w.p.curve then "blade_wide" else nil })
end
BUILD.katana = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	blade(ctx, ctx.right, FORWARD, w.p.len or 3.2, 0.2, { curve = 0.35, noGuard = true, grip = 1, wrap = 3 })
	disc(ctx, ctx.right, "Tsuba", FORWARD * CFrame.new(0, 0, -0.26), 0.5, 0.06, c.trim, METAL)
	P(ctx.right, "Habaki", Vector3.new(0.13, 0.26, 0.12), FORWARD * CFrame.new(0, 0, -0.34), c.trim, METAL)
end
-- the odachi: a katana's big sibling, a long grip for two hands, held nearer level
BUILD.odachi = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local at = LEVEL * CFrame.new(0, 0, 0.3)
	blade(ctx, ctx.right, at, w.p.len or 4.6, 0.24, { curve = 0.32, noGuard = true, grip = 1.6, wrap = 5 })
	disc(ctx, ctx.right, "Tsuba", at * CFrame.new(0, 0, -0.26), 0.62, 0.07, c.trim, METAL)
	P(ctx.right, "Habaki", Vector3.new(0.14, 0.3, 0.16), at * CFrame.new(0, 0, -0.35), c.trim, METAL)
	P(ctx.right, "Cord", Vector3.new(0.05, 0.5, 0.05), at * CFrame.new(0, -0.3, 1.42), c.glow, FABRIC)
	P(ctx.right, "Tassel", Vector3.new(0.16, 0.16, 0.16), at * CFrame.new(0, -0.58, 1.42), c.glow, NEON, "ball")
	if w.p.gem then
		P(ctx.right, "Gem", Vector3.new(0.2, 0.2, 0.2), at * CFrame.new(0, 0.24, -0.26), c.glow, NEON, "ball")
	end
end
-- twin swords: a matched pair, one in each hand
BUILD.twinswords = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	for _, limb in { ctx.right, ctx.left } do
		blade(ctx, limb, FORWARD, w.p.len or 2.6, 0.26, { guard = 0.7, grip = 0.75, curve = w.p.curve, fuller = w.p.fuller, gem = w.p.gem, wrap = 2 })
		P(limb, "Ribbon", Vector3.new(0.04, 0.55, 0.1), FORWARD * CFrame.new(0, -0.3, 0.68), c.glow, FABRIC)
	end
end
BUILD.greatsword = function(ctx, w)
	blade(ctx, ctx.right, FORWARD, w.p.len or 4.4, w.p.width or 0.62, { thick = 0.14, grip = 1.2, fuller = true, gem = w.p.gem, wrap = 3, role = "blade_wide" })
end
BUILD.cleaver = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local len, wid = w.p.len or 2, w.p.width or 0.9
	P(ctx.right, "Grip", Vector3.new(0.22, 0.22, 0.9), FORWARD * CFrame.new(0, 0, 0.3), c.grip, FABRIC)
	local main = P(ctx.right, "Blade", Vector3.new(0.12, wid, len), FORWARD * CFrame.new(0, -wid / 2 + 0.1, -len / 2 - 0.1), c.blade, METAL)
	P(ctx.right, "Spine", Vector3.new(0.16, 0.12, len), FORWARD * CFrame.new(0, 0.12, -len / 2 - 0.1), c.trim, METAL)
	P(ctx.right, "Edge", Vector3.new(0.13, 0.06, len), FORWARD * CFrame.new(0, -wid + 0.13, -len / 2 - 0.1), c.glow, NEON)
	P(ctx.right, "Hole", Vector3.new(0.14, 0.22, 0.22), FORWARD * CFrame.new(0, -0.15, -len + 0.1), c.grip, METAL, "cyl")
	ctx.trail(ctx.right, main, FORWARD * CFrame.new(0, -wid + 0.13, -len), FORWARD * CFrame.new(0, -wid + 0.13, -0.2))
	ctx.focus(main)
end
BUILD.rapier = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	blade(ctx, ctx.right, FORWARD, w.p.len or 3.6, 0.1, { thick = 0.08, guard = 0.3 })
	-- the swept hilt: a cup and a knuckle bow
	disc(ctx, ctx.right, "Cup", FORWARD * CFrame.new(0, 0, -0.2), 0.55, 0.12, c.trim, METAL)
	P(ctx.right, "Bow", Vector3.new(0.06, 0.06, 0.7), FORWARD * CFrame.new(0.22, 0, 0.1), c.trim, METAL)
	P(ctx.right, "Quillon", Vector3.new(0.06, 0.5, 0.06), FORWARD * CFrame.new(0, 0, -0.26) * CFrame.Angles(math.rad(25), 0, 0), c.trim, METAL)
end

-- ── pole weapons (held upright: the shaft runs along Y through the hand) ───
local function shaft(ctx, limb, len: number, below: number?)
	local c = ctx.colors
	ctx.piece(limb, "Shaft", Vector3.new(0.17, len, 0.17), UPRIGHT * CFrame.new(0, len / 2 - (below or 1), 0), c.grip, WOOD)
	ctx.piece(limb, "Cap", Vector3.new(0.22, 0.22, 0.22), UPRIGHT * CFrame.new(0, -(below or 1), 0), c.trim, METAL, "ball")
	return UPRIGHT * CFrame.new(0, len - (below or 1), 0) -- the top of the shaft
end
-- a leaf-shaped spearhead standing on `top` (a socket for the kit's spear_leaf; parts draw a
-- diamond until then)
local function leafHead(ctx, limb, top: CFrame, width: number, h: number)
	local c = ctx.colors
	local base = 0.2
	local mid = top * CFrame.new(0, base + h * 0.28, 0)
	local leaf = ctx.socket(limb, "Leaf", Vector3.new(0.09, h, width), top * CFrame.new(0, base + h / 2, 0), "spear_leaf", c.blade, METAL)
	spike(ctx, limb, "LeafTip", mid, width, h * 0.72, 0.08, c.blade, METAL)
	point2(ctx, limb, "LeafBase", mid * CFrame.Angles(-R90, 0, 0), width, h * 0.28, 0.08, c.blade, METAL)
	ctx.cover = nil
	ctx.piece(limb, "Socket", Vector3.new(0.2, 0.32, 0.2), top * CFrame.new(0, 0.1, 0), c.trim, METAL)
	ctx.piece(limb, "Rib", Vector3.new(0.1, h * 0.75, 0.05), top * CFrame.new(0, base + h * 0.42, 0), c.glow, NEON)
	ctx.trail(limb, leaf, top * CFrame.new(0, base + h, 0), top * CFrame.new(0, base, 0))
	ctx.focus(leaf)
	return leaf
end
BUILD.spear = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local top = shaft(ctx, ctx.right, w.p.len or 6)
	if w.p.lance then
		local first
		for k = 0, 3 do
			local r = 0.7 - k * 0.15
			local p = rod(ctx, ctx.right, "Cone" .. k, top * CFrame.new(0, 0.25 + k * 0.45, 0), 0.5, r, c.blade, METAL, "y")
			first = first or p
		end
		disc(ctx, ctx.right, "Vamplate", top, 1.1, 0.12, c.trim, METAL, "y")
		ctx.trail(ctx.right, first, top * CFrame.new(0, 2, 0), top * CFrame.new(0, 0.2, 0))
		ctx.focus(first)
		return
	end
	leafHead(ctx, ctx.right, top, 0.4, 1.05)
	P(ctx.right, "Tassel", Vector3.new(0.26, 0.26, 0.26), top * CFrame.new(0, -0.15, 0), c.glow, NEON, "ball")
	if w.p.prongs then
		for _, s in { -1, 1 } do
			P(ctx.right, "Prong", Vector3.new(0.07, 0.6, 0.12), top * CFrame.new(0, 0.55, s * 0.36) * CFrame.Angles(math.rad(s * 16), 0, 0), c.glow, NEON)
		end
	end
end
-- the trident: three prongs on a crossbar (a socket for the kit's trident_head)
BUILD.trident = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local limb = ctx.right
	local top = shaft(ctx, limb, w.p.len or 5.8, 1.1)
	disc(ctx, limb, "Ferrule", top * CFrame.new(0, -0.3, 0), 0.24, 0.12, c.trim, METAL, "y")
	local fork = ctx.socket(limb, "Fork", Vector3.new(0.12, 1.55, 1.1), top * CFrame.new(0, 0.95, 0), "trident_head", c.blade, METAL)
	P(limb, "Neck", Vector3.new(0.14, 0.4, 0.16), top * CFrame.new(0, 0.38, 0), c.blade, METAL)
	P(limb, "Crossbar", Vector3.new(0.12, 0.16, 1.02), top * CFrame.new(0, 0.58, 0), c.blade, METAL)
	P(limb, "Prong", Vector3.new(0.1, 0.92, 0.13), top * CFrame.new(0, 1.07, 0), c.blade, METAL)
	spike(ctx, limb, "ProngTip", top * CFrame.new(0, 1.52, 0), 0.24, 0.2, 0.1, c.blade, METAL)
	for _, s in { -1, 1 } do
		P(limb, "SideProng", Vector3.new(0.1, 0.72, 0.12), top * CFrame.new(0, 0.97, s * 0.45), c.blade, METAL)
		spike(ctx, limb, "SideTip", top * CFrame.new(0, 1.32, s * 0.45), 0.2, 0.18, 0.1, c.blade, METAL)
		if w.p.barbs then
			P(limb, "Barb", Vector3.new(0.08, 0.22, 0.1), top * CFrame.new(0, 1.12, s * 0.54) * CFrame.Angles(math.rad(-s * 35), 0, 0), c.blade, METAL)
		end
	end
	ctx.cover = nil
	if ctx.edge then
		P(limb, "ProngGlow", Vector3.new(0.12, 0.7, 0.04), top * CFrame.new(0, 1.05, 0), c.glow, NEON)
		for _, s in { -1, 1 } do
			P(limb, "SideGlow", Vector3.new(0.12, 0.5, 0.04), top * CFrame.new(0, 0.97, s * 0.45), c.glow, NEON)
		end
	end
	P(limb, "Pearl", Vector3.new(0.22, 0.22, 0.22), top * CFrame.new(0, 0.58, 0), c.glow, NEON, "ball")
	if w.p.gem then
		P(limb, "Gem", Vector3.new(0.18, 0.18, 0.18), top * CFrame.new(0, 0.2, 0), c.glow, NEON, "ball")
	end
	ctx.trail(limb, fork, top * CFrame.new(0, 1.65, 0), top * CFrame.new(0, 0.4, 0))
	ctx.focus(fork)
end
BUILD.halberd = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local top = shaft(ctx, ctx.right, w.p.len or 6.4)
	spike(ctx, ctx.right, "Spike", top * CFrame.new(0, 0.25, 0), 0.26, 0.9, 0.08, c.blade, METAL)
	local axe = P(ctx.right, "Axe", Vector3.new(0.09, 0.95, 0.9), top * CFrame.new(0, -0.2, -0.5), c.blade, METAL)
	P(ctx.right, "AxeEdge", Vector3.new(0.1, 1, 0.08), top * CFrame.new(0, -0.2, -0.96), c.glow, NEON)
	P(ctx.right, "Hook", Vector3.new(0.08, 0.3, 0.45), top * CFrame.new(0, -0.15, 0.3), c.trim, METAL, "wedge")
	P(ctx.right, "Langet", Vector3.new(0.2, 0.7, 0.2), top * CFrame.new(0, -0.55, 0), c.trim, METAL)
	ctx.trail(ctx.right, axe, top * CFrame.new(0, 0.3, -0.96), top * CFrame.new(0, -0.7, -0.96))
	ctx.focus(axe)
end
-- the glaive: one broad, gently curved blade on a pole (the kit's blade_curved, set along the
-- shaft: the part's -Z runs up the pole and its edge, -Y, faces forward)
BUILD.glaive = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local limb = ctx.right
	local top = shaft(ctx, limb, w.p.len or 6, 1.1)
	local bl = 1.8
	local bcf = top * CFrame.new(0, 0.2 + bl / 2, -0.12) * CFrame.Angles(R90, 0, 0)
	local main = P(limb, "Blade", Vector3.new(0.1, 0.6, bl), bcf, c.blade, METAL)
	ctx.role(main, "blade_curved")
	P(limb, "Point", Vector3.new(0.1, 0.6, 0.55), bcf * CFrame.new(0, 0, -bl / 2 - 0.27), c.blade, METAL, "wedge")
	P(limb, "Edge", Vector3.new(0.12, 0.06, bl), bcf * CFrame.new(0, -0.3, 0), c.glow, NEON)
	P(limb, "Collar", Vector3.new(0.26, 0.3, 0.3), top * CFrame.new(0, 0.12, 0), c.trim, METAL)
	disc(ctx, limb, "Ring", top * CFrame.new(0, -0.15, 0), 0.26, 0.08, c.trim, METAL, "y")
	if w.p.hook then
		P(limb, "Hook", Vector3.new(0.09, 0.36, 0.42), bcf * CFrame.new(0, 0.45, 0.45), c.trim, METAL, "wedge")
	end
	if w.p.gem then
		P(limb, "Gem", Vector3.new(0.2, 0.2, 0.2), bcf * CFrame.new(0, 0.05, bl / 2 - 0.15), c.glow, NEON, "ball")
	end
	P(limb, "Tassel", Vector3.new(0.05, 0.55, 0.05), top * CFrame.new(0, -0.45, 0.12), c.glow, FABRIC)
	ctx.trail(limb, main, top * CFrame.new(0, 0.2 + bl + 0.4, -0.3), top * CFrame.new(0, 0.3, -0.3))
	ctx.focus(main)
end
-- the lance: a long cone behind a round vamplate, a pennant near the point
BUILD.lance = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local limb = ctx.right
	local len = w.p.len or 6.4
	P(limb, "Grip", Vector3.new(0.22, 1.3, 0.22), UPRIGHT * CFrame.new(0, -0.1, 0), c.grip, LEATHER)
	P(limb, "Pommel", Vector3.new(0.34, 0.34, 0.34), UPRIGHT * CFrame.new(0, -0.8, 0), c.trim, METAL, "ball")
	disc(ctx, limb, "Vamplate", UPRIGHT * CFrame.new(0, 0.62, 0), 1.35, 0.14, c.trim, METAL, "y")
	disc(ctx, limb, "Vamplate2", UPRIGHT * CFrame.new(0, 0.78, 0), 0.95, 0.2, c.blade, METAL, "y")
	local cone = len - 1.6
	local n = 6
	local first
	for k = 0, n - 1 do
		local d = 0.62 - k * 0.085
		local h = cone / n
		local p = rod(ctx, limb, "Cone" .. k, UPRIGHT * CFrame.new(0, 0.88 + h * (k + 0.5), 0), h + 0.02, d, c.blade, METAL, "y")
		first = first or p
		if ctx.edge and k % 2 == 1 then
			disc(ctx, limb, "Band" .. k, UPRIGHT * CFrame.new(0, 0.88 + h * k, 0), d + 0.06, 0.06, c.glow, NEON, "y")
		end
	end
	local tipBase = UPRIGHT * CFrame.new(0, 0.88 + cone, 0)
	spike(ctx, limb, "Tip", tipBase, 0.16, 0.5, 0.16, c.blade, METAL)
	P(limb, "Pennant", Vector3.new(0.03, 0.42, 0.8), UPRIGHT * CFrame.new(0, 0.88 + cone * 0.72, 0.5), c.trim, FABRIC)
	P(limb, "PennantTail", Vector3.new(0.03, 0.42, 0.4), UPRIGHT * CFrame.new(0, 0.88 + cone * 0.72, 1.1), c.trim, FABRIC, "wedge")
	if w.p.gem then
		P(limb, "Gem", Vector3.new(0.24, 0.24, 0.24), UPRIGHT * CFrame.new(0, 0.78, -0.45), c.glow, NEON, "ball")
	end
	ctx.trail(limb, first, tipBase * CFrame.new(0, 0.4, 0), UPRIGHT * CFrame.new(0, 1.2, 0))
	ctx.focus(first)
end
BUILD.scythe = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local top = shaft(ctx, ctx.right, w.p.len or 5.2, 1.4)
	-- the crescent: four segments sweeping forward and down
	local cf = top
	local first
	for k = 1, 4 do
		cf = cf * CFrame.Angles(math.rad(-22), 0, 0)
		local s = P(ctx.right, "Crescent" .. k, Vector3.new(0.08, 0.42 - k * 0.05, 0.75), cf * CFrame.new(0, 0, -0.38), c.blade, METAL)
		first = first or s
		P(ctx.right, "CrescentEdge" .. k, Vector3.new(0.09, 0.05, 0.75), cf * CFrame.new(0, -(0.42 - k * 0.05) / 2, -0.38), c.glow, NEON)
		cf = cf * CFrame.new(0, 0, -0.72)
	end
	P(ctx.right, "Collar", Vector3.new(0.26, 0.3, 0.26), top, c.trim, METAL)
	ctx.trail(ctx.right, first, cf, top * CFrame.new(0, 0, -0.4))
	ctx.focus(first)
end

-- ── axes and hammers ───────────────────────────────────────────────────────
-- a double-bitted head (a socket for the kit's axe_double: thin X, the bits at both Z ends)
local function doubleHead(ctx, limb, head: CFrame, s: number)
	local P, c = ctx.piece, ctx.colors
	local sock = ctx.socket(limb, "AxeHead", Vector3.new(0.14, 1.7 * s, 2.5 * s), head, "axe_double", c.blade, METAL)
	for _, side in { -1, 1 } do
		local flip = if side > 0 then CFrame.new() else CFrame.Angles(0, math.pi, 0)
		local flipDown = if side > 0 then CFrame.Angles(0, 0, math.pi) else CFrame.Angles(math.pi, 0, 0)
		P(limb, "Cheek", Vector3.new(0.12, 0.5 * s, 0.5 * s), head * CFrame.new(0, 0, side * 0.42 * s), c.blade, METAL)
		P(limb, "Wing", Vector3.new(0.1, 1.15 * s, 0.5 * s), head * CFrame.new(0, 0, side * 0.9 * s), c.blade, METAL)
		P(limb, "FlareUp", Vector3.new(0.1, 0.27 * s, 0.5 * s), head * CFrame.new(0, 0.71 * s, side * 0.9 * s) * flip, c.blade, METAL, "wedge")
		P(limb, "FlareDown", Vector3.new(0.1, 0.27 * s, 0.5 * s), head * CFrame.new(0, -0.71 * s, side * 0.9 * s) * flipDown, c.blade, METAL, "wedge")
		P(limb, "WingEdge", Vector3.new(0.12, 1.62 * s, 0.07), head * CFrame.new(0, 0, side * 1.17 * s), c.glow, NEON)
	end
	spike(ctx, limb, "Crown", head * CFrame.new(0, 0.25 * s, 0), 0.24, 0.5 * s, 0.12, c.blade, METAL)
	ctx.cover = nil
	P(limb, "Eye", Vector3.new(0.3, 0.6 * s, 0.38 * s), head, c.trim, METAL)
	return sock
end
BUILD.axe = function(ctx, w, limb, at)
	local P, c = ctx.piece, ctx.colors
	limb = limb or ctx.right
	at = at or UPRIGHT
	local len = w.p.len or 2.6
	P(limb, "Haft", Vector3.new(0.18, len, 0.18), at * CFrame.new(0, len / 2 - 0.5, 0), c.grip, WOOD)
	local head = at * CFrame.new(0, len - 0.8, 0)
	if w.p.double then
		local sock = doubleHead(ctx, limb, head, 0.7)
		if w.p.gem then
			P(limb, "Gem", Vector3.new(0.2, 0.2, 0.2), head * CFrame.new(0.16, 0, 0), c.glow, NEON, "ball")
		end
		ctx.trail(limb, sock, head * CFrame.new(0, 0.5, -0.85), head * CFrame.new(0, -0.5, -0.85))
		ctx.focus(sock)
		return
	end
	local bit = P(limb, "Bit", Vector3.new(0.1, 0.8, 0.7), head * CFrame.new(0, 0, -0.45), c.blade, METAL)
	P(limb, "BitEdge", Vector3.new(0.11, 0.85, 0.07), head * CFrame.new(0, 0, -0.82), c.glow, NEON)
	P(limb, "Beard", Vector3.new(0.1, 0.26, 0.45), head * CFrame.new(0, -0.5, -0.55) * CFrame.Angles(0, 0, math.pi), c.blade, METAL, "wedge")
	P(limb, "Eye", Vector3.new(0.26, 0.3, 0.3), head, c.trim, METAL)
	P(limb, "Poll", Vector3.new(0.2, 0.24, 0.2), head * CFrame.new(0, 0, 0.22), c.trim, METAL)
	if w.p.gem then
		P(limb, "Gem", Vector3.new(0.2, 0.2, 0.2), head * CFrame.new(0.14, 0, 0), c.glow, NEON, "ball")
	end
	ctx.trail(limb, bit, head * CFrame.new(0, 0.42, -0.82), head * CFrame.new(0, -0.42, -0.82))
	ctx.focus(bit)
end
BUILD.axes = function(ctx, w)
	BUILD.axe(ctx, w, ctx.right, UPRIGHT)
	BUILD.axe(ctx, w, ctx.left, UPRIGHT)
end
-- the greataxe: a long haft for two hands and a great double head
BUILD.greataxe = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local limb = ctx.right
	local len = w.p.len or 4.4
	P(limb, "Haft", Vector3.new(0.2, len, 0.2), UPRIGHT * CFrame.new(0, len / 2 - 1.2, 0), c.grip, WOOD)
	for k = 0, 2 do
		disc(ctx, limb, "Wrap" .. k, UPRIGHT * CFrame.new(0, -0.6 + k * 0.45, 0), 0.25, 0.08, darker(c.grip, 0.4), LEATHER, "y")
	end
	spike(ctx, limb, "Butt", UPRIGHT * CFrame.new(0, -1.2, 0) * CFrame.Angles(math.pi, 0, 0), 0.18, 0.35, 0.18, c.trim, METAL)
	local head = UPRIGHT * CFrame.new(0, len - 1.75, 0)
	local sock = doubleHead(ctx, limb, head, 1)
	P(limb, "Langet", Vector3.new(0.24, 0.8, 0.08), head * CFrame.new(0, -0.65, 0), c.trim, METAL)
	if w.p.gem then
		P(limb, "Gem", Vector3.new(0.26, 0.26, 0.26), head * CFrame.new(0.17, 0, 0), c.glow, NEON, "ball")
	end
	ctx.trail(limb, sock, head * CFrame.new(0, 0.75, -1.2), head * CFrame.new(0, -0.75, -1.2))
	ctx.focus(sock)
end
BUILD.hammer = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local len = w.p.len or 3.4
	local big = if w.p.big then 1.35 else 1
	P(ctx.right, "Haft", Vector3.new(0.2, len, 0.2), UPRIGHT * CFrame.new(0, len / 2 - 0.6, 0), c.grip, WOOD)
	local head = UPRIGHT * CFrame.new(0, len - 0.7, 0)
	local h = P(ctx.right, "Head", Vector3.new(0.8 * big, 0.8 * big, 1.5 * big), head, c.blade, METAL)
	for _, z in { -0.62, 0.62 } do
		P(ctx.right, "Band", Vector3.new(0.84 * big, 0.84 * big, 0.1), head * CFrame.new(0, 0, z * big), c.trim, METAL)
	end
	P(ctx.right, "Face", Vector3.new(0.6 * big, 0.6 * big, 0.06), head * CFrame.new(0, 0, -0.77 * big), c.glow, NEON)
	if w.p.gem then
		P(ctx.right, "Gem", Vector3.new(0.3, 0.3, 0.3), head * CFrame.new(0.42 * big, 0, 0), c.glow, NEON, "ball")
	end
	ctx.trail(ctx.right, h, head * CFrame.new(0, 0.4 * big, -0.75 * big), head * CFrame.new(0, -0.4 * big, -0.75 * big))
	ctx.focus(h)
end
-- the warhammer: a two-handed haft, a heavy face, a spike behind and one on top
BUILD.warhammer = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local limb = ctx.right
	local len = w.p.len or 4.4
	P(limb, "Haft", Vector3.new(0.22, len, 0.22), UPRIGHT * CFrame.new(0, len / 2 - 1.2, 0), c.grip, WOOD)
	for k = 0, 3 do
		disc(ctx, limb, "Wrap" .. k, UPRIGHT * CFrame.new(0, -0.8 + k * 0.32, 0), 0.27, 0.07, darker(c.grip, 0.4), LEATHER, "y")
	end
	P(limb, "Pommel", Vector3.new(0.34, 0.34, 0.34), UPRIGHT * CFrame.new(0, -1.25, 0), c.trim, METAL, "ball")
	local head = UPRIGHT * CFrame.new(0, len - 1.55, 0)
	local h = P(limb, "Head", Vector3.new(0.85, 0.85, 1.25), head * CFrame.new(0, 0, -0.2), c.blade, METAL)
	disc(ctx, limb, "Face", head * CFrame.new(0, 0, -0.86), 0.8, 0.12, c.trim, METAL)
	disc(ctx, limb, "FaceGlow", head * CFrame.new(0, 0, -0.93), 0.56, 0.04, c.glow, NEON)
	P(limb, "Band", Vector3.new(0.9, 0.9, 0.12), head * CFrame.new(0, 0, -0.2), c.trim, METAL)
	point2(ctx, limb, "Beak", head * CFrame.new(0, 0, 0.42) * CFrame.Angles(0, math.pi, 0), 0.5, 0.95, 0.3, c.blade, METAL)
	spike(ctx, limb, "Crown", head * CFrame.new(0, 0.42, -0.2), 0.3, 0.45, 0.3, c.trim, METAL)
	for _, s in { -1, 1 } do
		P(limb, "Langet", Vector3.new(0.06, 1, 0.26), head * CFrame.new(s * 0.13, -0.85, 0), c.trim, METAL)
	end
	if w.p.gem then
		P(limb, "Gem", Vector3.new(0.3, 0.3, 0.3), head * CFrame.new(0.44, 0, -0.2), c.glow, NEON, "ball")
	end
	ctx.trail(limb, h, head * CFrame.new(0, 0.45, -0.9), head * CFrame.new(0, -0.45, -0.9))
	ctx.focus(h)
end
-- a flanged mace head (a socket for the kit's mace_flanged: flanges around Y)
local function flangedHead(ctx, limb, head: CFrame, s: number)
	local P, c = ctx.piece, ctx.colors
	local sock = ctx.socket(limb, "Flanges", Vector3.new(0.95 * s, 1 * s, 0.95 * s), head, "mace_flanged", c.blade, METAL)
	rod(ctx, limb, "Core", head, 0.85 * s, 0.4 * s, c.blade, METAL, "y")
	for k = 0, 5 do
		local a = k / 6 * math.pi * 2
		P(limb, "Flange" .. k, Vector3.new(0.07, 0.82 * s, 0.3 * s), head * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -0.32 * s), c.blade, METAL)
	end
	ctx.cover = nil
	if ctx.edge then
		for k = 0, 5 do
			local a = k / 6 * math.pi * 2
			ctx.piece(limb, "FlangeEdge" .. k, Vector3.new(0.08, 0.7 * s, 0.04), head * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -0.475 * s), c.glow, NEON)
		end
	end
	spike(ctx, limb, "Crown", head * CFrame.new(0, 0.5 * s, 0), 0.2, 0.3, 0.2, c.trim, METAL)
	disc(ctx, limb, "Collar", head * CFrame.new(0, -0.5 * s, 0), 0.32, 0.12, c.trim, METAL, "y")
	return sock
end
BUILD.mace = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local len = w.p.len or 2.4
	P(ctx.right, "Haft", Vector3.new(0.18, len, 0.18), RAISED * CFrame.new(0, len / 2 - 0.5, 0), c.grip, WOOD)
	disc(ctx, ctx.right, "Wrap", RAISED * CFrame.new(0, -0.3, 0), 0.24, 0.3, darker(c.grip, 0.4), LEATHER, "y")
	local head = RAISED * CFrame.new(0, len - 0.4, 0)
	local core
	if w.p.flanged then
		core = flangedHead(ctx, ctx.right, head, 1)
		if w.p.gem then
			P(ctx.right, "Gem", Vector3.new(0.22, 0.22, 0.22), head * CFrame.new(0, 0.7, 0), c.glow, NEON, "ball")
		end
	else
		core = P(ctx.right, "Ball", Vector3.new(0.75, 0.75, 0.75), head, c.blade, METAL, "ball")
		local n = if w.p.spikes then 8 else 4
		for k = 0, n - 1 do
			local a = k / n * math.pi * 2
			P(ctx.right, "Spike" .. k, Vector3.new(0.12, 0.34, 0.18), head * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -0.42) * CFrame.Angles(math.rad(-90), 0, 0), c.trim, METAL, "wedge")
		end
		if w.p.spikes then
			P(ctx.right, "Crown", Vector3.new(0.14, 0.36, 0.14), head * CFrame.new(0, 0.45, 0), c.trim, METAL)
		end
	end
	ctx.trail(ctx.right, core, head * CFrame.new(0, 0.45, 0), head * CFrame.new(0, -0.45, 0))
	ctx.focus(core)
end
-- the flail: a handle, a hanging chain, a spiked ball resting near the ground
local function flailHead(ctx, limb, from: Vector3, drop: number, lean: number, w, s: number): BasePart
	local P, c = ctx.piece, ctx.colors
	local links = 6
	for k = 1, links do
		local pos = from + Vector3.new(0, -drop * k / (links + 1), -lean * k / (links + 1))
		disc(ctx, limb, "Link" .. k, CFrame.new(pos) * CFrame.Angles(0, if k % 2 == 0 then R90 else 0, 0), 0.2, 0.05, c.trim, METAL, "x")
	end
	local at = CFrame.new(from + Vector3.new(0, -drop, -lean))
	local ball = P(limb, "Ball", Vector3.new(0.72, 0.72, 0.72) * s, at, c.blade, METAL, "ball")
	if w.p.spikes then
		for k = 0, 5 do
			local a = k / 6 * math.pi * 2
			P(limb, "Spike" .. k, Vector3.new(0.1, 0.3, 0.16) * s, at * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -0.4 * s) * CFrame.Angles(math.rad(-90), 0, 0), c.trim, METAL, "wedge")
		end
		spike(ctx, limb, "SpikeTop", at * CFrame.new(0, 0.3 * s, 0), 0.16 * s, 0.3 * s, 0.16 * s, c.trim, METAL)
		spike(ctx, limb, "SpikeLow", at * CFrame.new(0, -0.3 * s, 0) * CFrame.Angles(math.pi, 0, 0), 0.16 * s, 0.3 * s, 0.16 * s, c.trim, METAL)
	end
	if ctx.edge or w.p.big then
		for k = 0, 2 do
			P(limb, "Crack" .. k, Vector3.new(0.05, 0.5, 0.05) * s, at * CFrame.Angles(k * 1.1, k * 2.1, k * 0.7) * CFrame.new(0, 0, -0.34 * s), c.glow, NEON)
		end
	end
	return ball
end
BUILD.flail = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local limb = ctx.right
	P(limb, "Handle", Vector3.new(0.2, 0.2, 1.3), FORWARD * CFrame.new(0, 0, -0.25), c.grip, WOOD)
	P(limb, "Pommel", Vector3.new(0.28, 0.28, 0.28), FORWARD * CFrame.new(0, 0, 0.45), c.trim, METAL, "ball")
	local capCf = FORWARD * CFrame.new(0, 0, -0.95)
	P(limb, "Cap", Vector3.new(0.26, 0.26, 0.26), capCf, c.trim, METAL)
	local from = capCf.Position
	local s = if w.p.big then 1.3 else 1
	local ball = flailHead(ctx, limb, from, 1.25, 0.25, w, s)
	if w.p.twin then
		flailHead(ctx, limb, from + Vector3.new(0.05, 0, 0.05), 0.95, -0.25, w, 0.8)
	end
	ctx.trail(limb, ball, CFrame.new(from + Vector3.new(0, -1.25, -0.25 - 0.4 * s)), CFrame.new(from + Vector3.new(0, -1.25, -0.25 + 0.4 * s)))
	ctx.focus(ball)
end

-- ── magic ──────────────────────────────────────────────────────────────────
local function orbTrail(ctx, limb, part: BasePart, at: CFrame, r: number)
	ctx.trail(limb, part, at * CFrame.new(0, r, 0), at * CFrame.new(0, -r, 0))
	ctx.focus(part)
end
BUILD.staff = function(ctx, w, limb)
	local P, c = ctx.piece, ctx.colors
	limb = limb or ctx.right
	local top = shaft(ctx, limb, w.p.len or 5, 1.2)
	local orb = P(limb, "Orb", Vector3.new(0.55, 0.55, 0.55), top * CFrame.new(0, 0.5, 0), c.glow, NEON, "ball")
	-- a crown of prongs holding the orb
	for k = 0, 3 do
		local a = k / 4 * math.pi * 2
		P(limb, "Prong" .. k, Vector3.new(0.08, 0.6, 0.08), top * CFrame.Angles(0, a, 0) * CFrame.new(0, 0.35, -0.22) * CFrame.Angles(math.rad(-18), 0, 0), c.trim, METAL)
	end
	if w.p.prongs then
		for _, s in { -1, 1 } do
			P(limb, "Horn", Vector3.new(0.08, 0.9, 0.16), top * CFrame.new(s * 0.35, 0.3, 0) * CFrame.Angles(0, 0, math.rad(-s * 24)), c.blade, METAL, "wedge")
		end
	end
	if w.p.rings then
		for k = 1, 3 do
			disc(ctx, limb, "Ring" .. k, top * CFrame.new(0, 0.5, 0) * CFrame.Angles(math.rad(k * 50), math.rad(k * 35), 0), 0.95 + k * 0.18, 0.06, c.trim, NEON, "x").Transparency = 0.45
		end
	end
	orbTrail(ctx, limb, orb, top * CFrame.new(0, 0.5, 0), 0.35)
end
BUILD.rod = function(ctx, w)
	BUILD.staff(ctx, w)
end
BUILD.wand = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local len = w.p.len or 1.6
	local wand = P(ctx.right, "Wand", Vector3.new(0.12, 0.12, len), FORWARD * CFrame.new(0, 0, -len / 2 + 0.3), c.blade, WOOD)
	P(ctx.right, "Band", Vector3.new(0.16, 0.16, 0.12), FORWARD * CFrame.new(0, 0, 0.05), c.trim, METAL)
	P(ctx.right, "Band2", Vector3.new(0.15, 0.15, 0.08), FORWARD * CFrame.new(0, 0, -len + 0.4), c.trim, METAL)
	local crystal = P(ctx.right, "Crystal", Vector3.new(0.18, 0.18, 0.4), FORWARD * CFrame.new(0, 0, -len + 0.1), c.glow, NEON)
	ctx.trail(ctx.right, wand, FORWARD * CFrame.new(0, 0, -len - 0.1), FORWARD * CFrame.new(0, 0, -len * 0.4))
	ctx.focus(crystal)
end
BUILD.orb = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local s = w.p.size or 0.8
	local at = HAND * CFrame.new(0, -0.6, -0.5)
	local orb = P(ctx.right, "Orb", Vector3.new(s, s, s), at, c.glow, NEON, "ball")
	orb.Transparency = 0.15
	P(ctx.right, "Shell", Vector3.new(s * 1.15, s * 1.15, s * 1.15), at, c.blade, GLASS, "ball").Transparency = 0.6
	disc(ctx, ctx.right, "Halo", at * CFrame.Angles(0, 0, math.rad(70)), s * 1.6, 0.05, c.trim, NEON, "x").Transparency = 0.3
	orbTrail(ctx, ctx.right, orb, at, s * 0.6)
end
-- the crystal focus: a crystal core in a gyroscope cage, floating under the hand (a socket for
-- the kit's orb_cage)
BUILD.crystal = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local limb = ctx.right
	local s = w.p.size or 0.85
	local at = HAND * CFrame.new(0, -0.95, -0.55)
	local cage = ctx.socket(limb, "Cage", Vector3.new(s * 1.5, s * 1.5, s * 1.5), at, "orb_cage", c.trim, METAL, "ball")
	hoop(ctx, limb, "Band", at, s * 0.72, 0.07, 10, c.trim, METAL)
	hoop(ctx, limb, "BandB", at * CFrame.Angles(0, R90, 0), s * 0.72, 0.07, 10, c.trim, METAL)
	ctx.cover = nil
	local core = P(limb, "Core", Vector3.new(s * 0.5, s * 0.5, s * 0.5), at * CFrame.Angles(math.rad(45), 0, math.rad(45)), c.glow, NEON)
	P(limb, "Crystal", Vector3.new(s * 0.3, s * 0.85, s * 0.3), at, c.blade, GLASS).Transparency = 0.25
	P(limb, "Hook", Vector3.new(0.07, 0.45, 0.07), at * CFrame.new(0, s * 0.75 + 0.2, 0), c.trim, METAL)
	disc(ctx, limb, "Loop", at * CFrame.new(0, s * 0.75 + 0.45, 0), 0.22, 0.05, c.trim, METAL, "x")
	if w.p.rings then
		hoop(ctx, limb, "Orbit", at * CFrame.Angles(0, math.rad(45), math.rad(20)), s * 1.05, 0.05, 12, c.glow, NEON)
	end
	ctx.trail(limb, cage, at * CFrame.new(0, s * 0.6, 0), at * CFrame.new(0, -s * 0.6, 0))
	ctx.focus(core)
end
BUILD.tome = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local s = w.p.size or 1
	local at = HAND * CFrame.new(0, -0.3, -0.45) * CFrame.Angles(math.rad(-60), 0, 0)
	local cover = P(ctx.right, "Cover", Vector3.new(0.9 * s, 1.15 * s, 0.32 * s), at, c.blade, LEATHER)
	P(ctx.right, "Pages", Vector3.new(0.82 * s, 1.07 * s, 0.26 * s), at * CFrame.new(0.05, 0, 0), Color3.fromRGB(238, 228, 200))
	local rune = P(ctx.right, "Rune", Vector3.new(0.4 * s, 0.4 * s, 0.04), at * CFrame.new(0, 0, -0.17 * s), c.glow, NEON)
	P(ctx.right, "Clasp", Vector3.new(0.1, 0.3 * s, 0.36 * s), at * CFrame.new(0.46 * s, 0, 0), c.trim, METAL)
	for _, y in { -0.5, 0.5 } do
		P(ctx.right, "Corner", Vector3.new(0.92 * s, 0.1, 0.34 * s), at * CFrame.new(0, y * s, 0), c.trim, METAL)
	end
	ctx.trail(ctx.right, cover, at * CFrame.new(0, 0.6 * s, 0), at * CFrame.new(0, -0.6 * s, 0))
	ctx.focus(rune)
end
-- the floating grimoire: open in the air in front of the hand, pages fanning, a sigil above it
BUILD.codex = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local limb = ctx.right
	local s = (w.p.size or 1) * 1.3
	local at = HAND * CFrame.new(0, 0.5, -1.3) * CFrame.Angles(math.rad(30), 0, 0)
	local paper = Color3.fromRGB(240, 232, 208)
	local covers = {}
	for _, side in { -1, 1 } do
		local hinge = at * CFrame.Angles(0, 0, side * math.rad(-12))
		table.insert(covers, P(limb, "Cover", Vector3.new(0.6 * s, 0.06, 0.84 * s), hinge * CFrame.new(side * 0.3 * s, 0, 0), c.blade, LEATHER))
		P(limb, "Pages", Vector3.new(0.54 * s, 0.1, 0.76 * s), hinge * CFrame.new(side * 0.29 * s, 0.07, 0), paper)
		for k = 1, 2 do
			P(limb, "Line" .. k, Vector3.new(0.34 * s, 0.03, 0.04), hinge * CFrame.new(side * 0.29 * s, 0.13, -0.2 * s + k * 0.16 * s), c.glow, NEON)
		end
	end
	rod(ctx, limb, "Spine", at, 0.86 * s, 0.12, c.trim, METAL)
	for k = 1, 3 do
		P(limb, "Page" .. k, Vector3.new(0.5 * s, 0.015, 0.72 * s), at * CFrame.Angles(0, 0, math.rad(-35 + k * 22)) * CFrame.new(0.25 * s, 0.03, 0), paper)
	end
	local sigil = disc(ctx, limb, "Sigil", at * CFrame.new(0, 0.55, 0), 0.7 * s, 0.03, c.glow, NEON, "y")
	sigil.Transparency = 0.35
	for k = 0, 2 do
		local a = k / 3 * math.pi * 2
		P(limb, "Glyph" .. k, Vector3.new(0.1, 0.1, 0.1), at * CFrame.new(math.cos(a) * 0.65 * s, 0.35, math.sin(a) * 0.65 * s) * CFrame.Angles(a, a, 0), c.glow, NEON)
	end
	P(limb, "Ribbon", Vector3.new(0.06, 0.6, 0.02), at * CFrame.new(0, -0.3, 0.38 * s), c.trim, FABRIC)
	ctx.trail(limb, covers[1], at * CFrame.new(-0.6 * s, 0, 0), at * CFrame.new(0.6 * s, 0, 0))
	ctx.focus(sigil)
end
-- the rune tablet: a stone slab held up, runes burning in it
BUILD.tablet = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local limb = ctx.right
	local s = if w.p.big then 1.2 else 1
	local at = HAND * CFrame.new(0, -0.55, -0.55) * CFrame.Angles(math.rad(-12), 0, 0)
	local slab = P(limb, "Slab", Vector3.new(0.95 * s, 1.15 * s, 0.16), at, c.blade, SLATE)
	disc(ctx, limb, "Arch", at * CFrame.new(0, 0.575 * s, 0), 0.95 * s, 0.16, c.blade, SLATE, "z")
	P(limb, "FrameL", Vector3.new(0.07, 1.15 * s, 0.2), at * CFrame.new(-0.47 * s, 0, 0), c.trim, METAL)
	P(limb, "FrameR", Vector3.new(0.07, 1.15 * s, 0.2), at * CFrame.new(0.47 * s, 0, 0), c.trim, METAL)
	P(limb, "FrameB", Vector3.new(0.98 * s, 0.08, 0.2), at * CFrame.new(0, -0.575 * s, 0), c.trim, METAL)
	-- the runes: a few strokes each, on the face
	local strokes = {
		{ -0.22, 0.3, 0.05, 0.3, 0 }, { -0.22, 0.3, 0.22, 0.05, 0 }, { 0.18, 0.32, 0.05, 0.26, 30 },
		{ 0.18, 0.32, 0.05, 0.26, -30 }, { -0.2, -0.05, 0.28, 0.05, 45 }, { 0.2, -0.05, 0.05, 0.3, 0 },
		{ 0, -0.34, 0.5, 0.05, 0 }, { 0, -0.24, 0.05, 0.16, 0 },
	}
	for k, st in strokes do
		P(limb, "Rune" .. k, Vector3.new(st[3] * s, st[4] * s, 0.04), at * CFrame.new(st[1] * s, st[2] * s, -0.08) * CFrame.Angles(0, 0, math.rad(st[5])), c.glow, NEON)
	end
	P(limb, "Crack", Vector3.new(0.04, 0.5 * s, 0.03), at * CFrame.new(0.32 * s, -0.25 * s, -0.08) * CFrame.Angles(0, 0, math.rad(20)), darker(c.blade, 0.6))
	if w.p.gem then
		P(limb, "Gem", Vector3.new(0.22, 0.22, 0.22), at * CFrame.new(0, 0.66 * s, -0.08), c.glow, NEON, "ball")
	end
	if w.p.big then
		for k, off in { Vector3.new(0.75, 0.4, 0), Vector3.new(-0.72, -0.3, 0.1) } do
			P(limb, "Shard" .. k, Vector3.new(0.18, 0.24, 0.1), at * CFrame.new(off) * CFrame.Angles(0.4 * k, 0.3, 0.8 * k), c.blade, SLATE)
			P(limb, "ShardRune" .. k, Vector3.new(0.05, 0.14, 0.11), at * CFrame.new(off) * CFrame.Angles(0.4 * k, 0.3, 0.8 * k), c.glow, NEON)
		end
	end
	ctx.trail(limb, slab, at * CFrame.new(0, 0.7 * s, 0), at * CFrame.new(0, -0.6 * s, 0))
	ctx.focus(slab)
end
-- the war fan: ribs spread in a fan from the hand (a socket for the kit's fan_blade: thin X,
-- the fan spread in its Y-Z plane)
BUILD.warfan = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local limb = ctx.right
	local r = 1.05 * (w.p.size or 1.3)
	local pivot = HAND * CFrame.new(0, 0.05, -0.15) * CFrame.Angles(math.rad(-18), 0, 0)
	local spread, ribs = 62, 7
	local sock = ctx.socket(limb, "Fan", Vector3.new(0.1, 2 * r * math.sin(math.rad(spread)) + 0.2, r + 0.3), pivot * CFrame.new(0, 0, -r / 2 + 0.15), "fan_blade", c.blade, FABRIC)
	for k = 0, ribs - 1 do
		local a = math.rad(-spread + 2 * spread * k / (ribs - 1))
		local outer = k == 0 or k == ribs - 1
		P(limb, "Rib" .. k, Vector3.new(if outer then 0.08 else 0.05, if outer then 0.08 else 0.05, r), pivot * CFrame.Angles(a, 0, 0) * CFrame.new(0, 0, -r / 2), if outer then c.trim else c.grip, if outer then METAL else WOOD)
		if k < ribs - 1 then
			local m = math.rad(-spread + 2 * spread * (k + 0.5) / (ribs - 1))
			local wseg = 2 * math.sin(math.rad(spread) / (ribs - 1)) * r * 0.78
			P(limb, "Panel" .. k, Vector3.new(0.03, wseg, r * 0.58), pivot * CFrame.Angles(m, 0, 0) * CFrame.new(0, 0, -r * 0.62), if k % 2 == 0 then c.blade else c.blade:Lerp(c.trim, 0.25), FABRIC)
		end
	end
	ctx.cover = nil
	for k = 0, ribs - 1, 2 do
		local a = math.rad(-spread + 2 * spread * k / (ribs - 1))
		if w.p.tips then
			point2(ctx, limb, "Tip" .. k, pivot * CFrame.Angles(a, 0, 0) * CFrame.new(0, 0, -r), 0.14, 0.28, 0.05, c.glow, NEON)
		else
			P(limb, "Dot" .. k, Vector3.new(0.06, 0.12, 0.12), pivot * CFrame.Angles(a, 0, 0) * CFrame.new(0, 0, -r * 0.92), c.glow, NEON)
		end
	end
	P(limb, "Rivet", Vector3.new(0.2, 0.2, 0.2), pivot, c.trim, METAL, "ball")
	P(limb, "Cord", Vector3.new(0.04, 0.45, 0.04), pivot * CFrame.new(0, -0.25, 0.1), c.glow, FABRIC)
	P(limb, "Tassel", Vector3.new(0.14, 0.14, 0.14), pivot * CFrame.new(0, -0.5, 0.1), c.glow, NEON, "ball")
	if w.p.gem then
		P(limb, "Gem", Vector3.new(0.16, 0.16, 0.16), pivot * CFrame.new(0.06, 0, -0.25), c.glow, NEON, "ball")
	end
	ctx.trail(limb, sock, pivot * CFrame.Angles(math.rad(spread), 0, 0) * CFrame.new(0, 0, -r), pivot * CFrame.Angles(math.rad(-spread), 0, 0) * CFrame.new(0, 0, -r))
	ctx.focus(sock)
end
BUILD.censer = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local s = if w.p.big then 1.2 else 1
	for k = 0, 3 do
		P(ctx.right, "Chain" .. k, Vector3.new(0.06, 0.22, 0.06), HAND * CFrame.new(0, -0.15 - k * 0.22, -0.1), c.trim, METAL)
	end
	local lamp = HAND * CFrame.new(0, -1.15 - 0.4 * s, -0.1)
	local cage = P(ctx.right, "Cage", Vector3.new(0.6, 0.75, 0.6) * s, lamp, c.blade, GLASS)
	cage.Transparency = 0.35
	local flame = P(ctx.right, "Flame", Vector3.new(0.32, 0.42, 0.32) * s, lamp, c.glow, NEON, "ball")
	P(ctx.right, "Top", Vector3.new(0.7 * s, 0.12, 0.7 * s), lamp * CFrame.new(0, 0.42 * s, 0), c.trim, METAL)
	P(ctx.right, "Base", Vector3.new(0.7 * s, 0.12, 0.7 * s), lamp * CFrame.new(0, -0.42 * s, 0), c.trim, METAL)
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			P(ctx.right, "Post", Vector3.new(0.06, 0.75 * s, 0.06), lamp * CFrame.new(x * 0.3 * s, 0, z * 0.3 * s), c.trim, METAL)
		end
	end
	spike(ctx, ctx.right, "Finial", lamp * CFrame.new(0, 0.48 * s, 0), 0.3 * s, 0.22, 0.3 * s, c.trim, METAL)
	orbTrail(ctx, ctx.right, flame, lamp, 0.4 * s)
end
-- the thurible: a censer swung on three chains, light leaking through its vents
BUILD.thurible = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local limb = ctx.right
	local s = if w.p.big then 1.2 else 1
	local hand = HAND * CFrame.new(0, -0.05, -0.12)
	local body = HAND * CFrame.new(0, -1.55, -0.2)
	disc(ctx, limb, "Ring", hand, 0.3, 0.06, c.trim, METAL, "x")
	for k = 0, 2 do
		local a = k / 3 * math.pi * 2
		local from = hand.Position
		local to = (body * CFrame.new(math.cos(a) * 0.28 * s, 0.36 * s, math.sin(a) * 0.28 * s)).Position
		local len = (to - from).Magnitude
		P(limb, "Chain" .. k, Vector3.new(0.04, 0.04, len), aim((from + to) / 2, to), c.trim, METAL)
	end
	local bowl = P(limb, "Bowl", Vector3.new(0.7, 0.7, 0.7) * s, body * CFrame.new(0, -0.05 * s, 0), c.blade, METAL, "ball")
	P(limb, "Lid", Vector3.new(0.56, 0.56, 0.56) * s, body * CFrame.new(0, 0.2 * s, 0), c.trim, METAL, "ball")
	disc(ctx, limb, "Rim", body * CFrame.new(0, 0.07 * s, 0), 0.76 * s, 0.08, c.trim, METAL, "y")
	for k = 0, 5 do
		local a = k / 6 * math.pi * 2
		P(limb, "Vent" .. k, Vector3.new(0.1, 0.1, 0.1) * s, body * CFrame.new(math.cos(a) * 0.3 * s, 0.17 * s, math.sin(a) * 0.3 * s), c.glow, NEON, "ball")
	end
	spike(ctx, limb, "Spire", body * CFrame.new(0, 0.45 * s, 0), 0.16 * s, 0.3 * s, 0.16 * s, c.trim, METAL)
	disc(ctx, limb, "Foot", body * CFrame.new(0, -0.42 * s, 0), 0.34 * s, 0.1, c.trim, METAL, "y")
	if w.p.gem then
		P(limb, "Gem", Vector3.new(0.16, 0.16, 0.16), body * CFrame.new(0, 0.62 * s, 0), c.glow, NEON, "ball")
	end
	orbTrail(ctx, limb, bowl, body, 0.4 * s)
end
-- the handbell: a handle in the fist, the bell hanging under it
BUILD.bell = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local limb = ctx.right
	local s = w.p.size or 1
	rod(ctx, limb, "Handle", HAND * CFrame.new(0, 0.05, -0.1), 0.6, 0.16, c.grip, WOOD, "y")
	P(limb, "Knob", Vector3.new(0.22, 0.22, 0.22), HAND * CFrame.new(0, 0.38, -0.1), c.trim, METAL, "ball")
	local top = HAND * CFrame.new(0, -0.3, -0.1)
	P(limb, "Crown", Vector3.new(0.26, 0.26, 0.26) * s, top, c.blade, METAL, "ball")
	local body
	for k = 1, 4 do
		local d = (0.32 + k * 0.1) * s
		local p = rod(ctx, limb, "Bell" .. k, top * CFrame.new(0, -0.08 * s - k * 0.15 * s, 0), 0.16 * s, d, c.blade, METAL, "y")
		body = body or p
	end
	disc(ctx, limb, "Lip", top * CFrame.new(0, -0.8 * s, 0), 0.86 * s, 0.08, c.trim, METAL, "y")
	disc(ctx, limb, "Band", top * CFrame.new(0, -0.45 * s, 0), 0.62 * s, 0.05, c.glow, NEON, "y")
	P(limb, "Clapper", Vector3.new(0.2, 0.2, 0.2) * s, top * CFrame.new(0, -0.9 * s, 0), c.trim, METAL, "ball")
	if w.p.chimes then
		for k = 0, 2 do
			local a = k / 3 * math.pi * 2 + 0.5
			rod(ctx, limb, "Chime" .. k, top * CFrame.new(math.cos(a) * 0.55 * s, -0.2, math.sin(a) * 0.55 * s), 0.45, 0.07, c.trim, METAL, "y")
			P(limb, "ChimeCord" .. k, Vector3.new(0.02, 0.2, 0.02), top * CFrame.new(math.cos(a) * 0.55 * s, 0.1, math.sin(a) * 0.55 * s), c.glow, FABRIC)
		end
		disc(ctx, limb, "ChimeRing", top * CFrame.new(0, 0.2, 0), 1.15 * s, 0.04, c.trim, METAL, "y").Transparency = 0.2
	end
	if w.p.gem then
		P(limb, "Gem", Vector3.new(0.14, 0.14, 0.14), top * CFrame.new(0, 0.12 * s, -0.12 * s), c.glow, NEON, "ball")
	end
	orbTrail(ctx, limb, body, top * CFrame.new(0, -0.5 * s, 0), 0.45 * s)
end
-- the scepter: a short rod with a sun in a halo, wings for the higher ones
BUILD.scepter = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local limb = ctx.right
	local len = w.p.len or 2
	local at = RAISED
	rod(ctx, limb, "Shaft", at * CFrame.new(0, len / 2 - 0.55, 0), len, 0.14, c.grip, METAL, "y")
	for k = 0, 1 do
		disc(ctx, limb, "Wrap" .. k, at * CFrame.new(0, -0.3 + k * 0.4, 0), 0.19, 0.08, c.trim, METAL, "y")
	end
	P(limb, "Butt", Vector3.new(0.22, 0.22, 0.22), at * CFrame.new(0, -0.6, 0), c.trim, METAL, "ball")
	local top = at * CFrame.new(0, len - 0.55, 0)
	P(limb, "Knop", Vector3.new(0.28, 0.28, 0.28), top, c.trim, METAL, "ball")
	local headAt = top * CFrame.new(0, 0.5, 0)
	hoop(ctx, limb, "Halo", headAt, 0.34, 0.07, 10, c.trim, METAL)
	local sun = P(limb, "Sun", Vector3.new(0.34, 0.34, 0.34), headAt, c.glow, NEON, "ball")
	for k = 0, 7 do
		local a = k / 8 * math.pi * 2
		P(limb, "Ray" .. k, Vector3.new(0.05, 0.06, 0.18), headAt * CFrame.Angles(a, 0, 0) * CFrame.new(0, 0, -0.5), c.blade, METAL)
	end
	if w.p.wings then
		for _, side in { -1, 1 } do
			for k = 0, 2 do
				P(limb, "Feather" .. k, Vector3.new(0.05, 0.14, 0.42 - k * 0.08), top * CFrame.new(0, 0.2 + k * 0.12, side * (0.3 + k * 0.06)) * CFrame.Angles(math.rad(side * (30 + k * 18)), 0, 0) * CFrame.new(0, 0, side * 0.12), c.blade, METAL)
			end
		end
	end
	if w.p.gem then
		P(limb, "Gem", Vector3.new(0.16, 0.16, 0.16), headAt * CFrame.new(0, 0.5, 0), c.glow, NEON, "ball")
	end
	orbTrail(ctx, limb, sun, headAt, 0.45)
end
-- the crescent staff: a moon opening upward at the top, an orb in its bowl (a socket for the
-- kit's staff_crescent: thin X, the crescent in its Y-Z plane, opening toward +Y)
BUILD.crescent = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local limb = ctx.right
	local top = shaft(ctx, limb, w.p.len or 5.2, 1.2)
	local r = 0.62
	local center = top * CFrame.new(0, 0.78, 0)
	-- the arc runs around the bottom from one horn to the other (angles about X: 0 is -Z, 90 is +Y)
	local a0, a1 = -195, 15
	local moon = ctx.socket(limb, "Moon", Vector3.new(0.12, 1.24, 1.5), top * CFrame.new(0, 0.63, 0), "staff_crescent", c.trim, METAL)
	local n = 8
	for k = 0, n - 1 do
		local t = (k + 0.5) / n
		local a = a0 + (a1 - a0) * t
		local fat = 1 - math.abs(t - 0.5) * 1.6
		P(limb, "Arc" .. k, Vector3.new(0.1, 2 * math.pi * r * ((a1 - a0) / 360) / n * 1.15, 0.07 + 0.22 * fat), center * CFrame.Angles(math.rad(a), 0, 0) * CFrame.new(0, 0, -r), c.trim, METAL)
	end
	for _, side in { -1, 1 } do
		local horn = math.rad(a1)
		spike(ctx, limb, "Horn", center * CFrame.new(0, r * math.sin(horn), side * r * math.cos(horn)), 0.1, 0.28, 0.08, c.trim, METAL)
	end
	ctx.cover = nil
	if ctx.edge then
		hoop(ctx, limb, "Inner", center, r - 0.14, 0.04, 7, c.glow, NEON, a0 + 25, a1 - 25)
	end
	local orb = P(limb, "Orb", Vector3.new(0.42, 0.42, 0.42), center * CFrame.new(0, 0.05, 0), c.glow, NEON, "ball")
	if w.p.rings then
		hoop(ctx, limb, "Halo", center * CFrame.new(0, 0.05, 0) * CFrame.Angles(0, 0, R90), 0.36, 0.04, 10, c.glow, NEON)
	end
	disc(ctx, limb, "Collar", top * CFrame.new(0, -0.05, 0), 0.26, 0.14, c.trim, METAL, "y")
	P(limb, "Tassel", Vector3.new(0.05, 0.6, 0.05), top * CFrame.new(0, -0.4, 0.12), c.glow, FABRIC)
	if w.p.vines then
		for k = 0, 3 do
			P(limb, "Sprig" .. k, Vector3.new(0.04, 0.12, 0.26), top * CFrame.new(0, -0.6 - k * 0.6, 0) * CFrame.Angles(0, k * 1.6, 0) * CFrame.new(0, 0, -0.16) * CFrame.Angles(math.rad(25), 0, 0), c.glow, Enum.Material.Grass)
		end
	end
	if w.p.gem then
		P(limb, "Gem", Vector3.new(0.18, 0.18, 0.18), top * CFrame.new(0, 0.14, -0.1), c.glow, NEON, "ball")
	end
	ctx.trail(limb, moon, center * CFrame.new(0, 0.2, -0.75), center * CFrame.new(0, 0.2, 0.75))
	ctx.focus(orb)
end

-- ── ranged ─────────────────────────────────────────────────────────────────
local function quiver(ctx, w, arrows: number, s: number?)
	local P, c = ctx.piece, ctx.colors
	if not ctx.torso then
		return
	end
	local at = CFrame.new(0.5, 0.25, 0.72) * CFrame.Angles(0, 0, math.rad(-20))
	P(ctx.torso, "Quiver", Vector3.new(0.45, 1.6 * (s or 1), 0.45), at, c.grip, LEATHER)
	disc(ctx, ctx.torso, "QuiverRim", at * CFrame.new(0, 0.8 * (s or 1), 0), 0.5, 0.08, c.trim, METAL, "y")
	for k = 1, arrows do
		local off = CFrame.new((k - (arrows + 1) / 2) * 0.12, 0.8 * (s or 1) + 0.2, (k % 2) * 0.1 - 0.05)
		P(ctx.torso, "Fletch" .. k, Vector3.new(0.03, 0.28, 0.14), at * off * CFrame.new(0, 0.05, 0), c.glow, if ctx.edge then NEON else FABRIC)
	end
end
BUILD.bow = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local len = w.p.len or 3.6
	local limb = ctx.left
	local grip = BOW
	P(limb, "Grip", Vector3.new(0.18, 0.5, 0.2), grip, c.grip, LEATHER)
	-- each limb of the bow: three segments bending back
	for _, dir in { 1, -1 } do
		local cf = grip * CFrame.new(0, dir * 0.25, 0)
		local seg = (len / 2 - 0.25) / 3
		for k = 1, 3 do
			cf = cf * CFrame.Angles(math.rad(dir * 11), 0, 0)
			P(limb, "Limb" .. dir .. k, Vector3.new(0.12, seg + 0.04, 0.16), cf * CFrame.new(0, dir * seg / 2, 0), c.blade, WOOD)
			cf = cf * CFrame.new(0, dir * seg, 0)
		end
		P(limb, "Tip" .. dir, Vector3.new(0.14, 0.18, 0.18), cf, c.trim, METAL)
	end
	local string = P(limb, "String", Vector3.new(0.03, len * 0.9, 0.03), grip * CFrame.new(0, 0, 0.55), c.glow, NEON)
	quiver(ctx, w, 3)
	ctx.trail(limb, string, grip * CFrame.new(0, len * 0.42, 0.3), grip * CFrame.new(0, -len * 0.42, 0.3))
	ctx.focus(string)
end
-- the longbow: taller, four segments a limb and recurved tips, an arrow on the string
BUILD.longbow = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local len = w.p.len or 5.2
	local limb = ctx.left
	-- (leaning outward, so its lower tip stays above the ground)
	local grip = BOW * CFrame.Angles(math.rad(38), 0, 0)
	P(limb, "Grip", Vector3.new(0.2, 0.6, 0.22), grip, c.grip, LEATHER)
	P(limb, "Rest", Vector3.new(0.22, 0.08, 0.26), grip * CFrame.new(0, 0.32, 0), c.trim, METAL)
	local half = len / 2 - 0.3
	local seg = half / 4
	local tips = {}
	for _, dir in { 1, -1 } do
		local cf = grip * CFrame.new(0, dir * 0.3, 0)
		for k = 1, 4 do
			cf = cf * CFrame.Angles(math.rad(dir * (if k == 4 then -24 else 9)), 0, 0)
			P(limb, "Limb" .. dir .. k, Vector3.new(0.12, seg + 0.04, 0.15 - k * 0.015), cf * CFrame.new(0, dir * seg / 2, 0), c.blade, WOOD)
			if k == 2 and ctx.edge then
				P(limb, "LimbGlow" .. dir, Vector3.new(0.13, seg * 0.8, 0.04), cf * CFrame.new(0, dir * seg / 2, -0.07), c.glow, NEON)
			end
			cf = cf * CFrame.new(0, dir * seg, 0)
		end
		P(limb, "Nock" .. dir, Vector3.new(0.14, 0.12, 0.14), cf, c.trim, METAL)
		tips[dir] = cf
	end
	local a, b = (tips[1] * CFrame.new(0, 0, 0.04)).Position, (tips[-1] * CFrame.new(0, 0, 0.04)).Position
	P(limb, "String", Vector3.new(0.03, 0.03, (b - a).Magnitude), aim((a + b) / 2, b), c.glow, NEON)
	if w.p.gem then
		P(limb, "Gem", Vector3.new(0.16, 0.16, 0.16), grip * CFrame.new(-0.1, 0, 0), c.glow, NEON, "ball")
	end
	quiver(ctx, w, 4, 1.15)
	local ref = P(limb, "Riser", Vector3.new(0.14, 0.9, 0.14), grip, c.blade, WOOD)
	ctx.trail(limb, ref, tips[1], tips[-1])
	ctx.focus(ref)
end
BUILD.crossbow = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local s = if w.p.small then 0.7 else 1
	local at = FORWARD * CFrame.new(0, 0.1, -0.3)
	P(ctx.right, "Stock", Vector3.new(0.22, 0.26, 2 * s), at * CFrame.new(0, 0, -0.5 * s), c.grip, WOOD)
	local prod = P(ctx.right, "Prod", Vector3.new(2.2 * s, 0.14, 0.16), at * CFrame.new(0, 0.05, -1.3 * s), c.blade, METAL)
	P(ctx.right, "String", Vector3.new(2.1 * s, 0.03, 0.03), at * CFrame.new(0, 0.05, -0.9 * s), c.glow, NEON)
	P(ctx.right, "Bolt", Vector3.new(0.06, 0.06, 1.4 * s), at * CFrame.new(0, 0.18, -1 * s), c.trim, METAL)
	point2(ctx, ctx.right, "BoltHead", at * CFrame.new(0, 0.18, -1.7 * s), 0.14, 0.2, 0.05, c.glow, NEON)
	if not w.p.small then
		P(ctx.right, "Magazine", Vector3.new(0.3, 0.35, 0.8), at * CFrame.new(0, 0.32, -0.6), c.trim, METAL)
	end
	P(ctx.right, "Trigger", Vector3.new(0.06, 0.2, 0.08), at * CFrame.new(0, -0.2, 0.1), c.trim, METAL)
	ctx.trail(ctx.right, prod, at * CFrame.new(1.05 * s, 0.05, -1.3 * s), at * CFrame.new(-1.05 * s, 0.05, -1.3 * s))
	ctx.focus(prod)
end
-- the arbalest: a heavy crossbow, a steel prod swept back, a windlass at the butt
BUILD.arbalest = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local limb = ctx.right
	local s = if w.p.big then 1.15 else 1
	local at = FORWARD * CFrame.new(0, 0.12, -0.2)
	P(limb, "Stock", Vector3.new(0.28, 0.32, 2.3 * s), at * CFrame.new(0, 0, -0.55 * s), c.grip, WOOD)
	P(limb, "Butt", Vector3.new(0.32, 0.55, 0.45), at * CFrame.new(0, -0.08, 0.62 * s), c.grip, WOOD)
	P(limb, "Rail", Vector3.new(0.12, 0.06, 1.9 * s), at * CFrame.new(0, 0.19, -0.75 * s), c.trim, METAL)
	local front = at * CFrame.new(0, 0.06, -1.62 * s)
	local prods = {}
	for _, side in { -1, 1 } do
		table.insert(prods, P(limb, "Prod", Vector3.new(1.3 * s, 0.18, 0.2), front * CFrame.new(side * 0.62 * s, 0, 0.12) * CFrame.Angles(0, math.rad(-side * 16), 0), c.blade, METAL))
		P(limb, "ProdTip", Vector3.new(0.16, 0.26, 0.22), front * CFrame.new(side * 1.24 * s, 0, 0.32 * s), c.trim, METAL)
		local tip = (front * CFrame.new(side * 1.24 * s, 0.02, 0.36 * s)).Position
		local nut = (at * CFrame.new(0, 0.2, -0.75 * s)).Position
		P(limb, "String" .. side, Vector3.new(0.03, 0.03, (nut - tip).Magnitude), aim((tip + nut) / 2, nut), c.glow, NEON)
	end
	P(limb, "Stirrup", Vector3.new(0.5, 0.06, 0.06), front * CFrame.new(0, 0, -0.42), c.trim, METAL)
	for _, side in { -1, 1 } do
		P(limb, "StirrupSide", Vector3.new(0.06, 0.06, 0.4), front * CFrame.new(side * 0.22, 0, -0.22), c.trim, METAL)
	end
	P(limb, "Bolt", Vector3.new(0.07, 0.07, 1.5 * s), at * CFrame.new(0, 0.26, -1.1 * s), c.grip, WOOD)
	point2(ctx, limb, "BoltHead", at * CFrame.new(0, 0.26, -1.85 * s), 0.2, 0.3, 0.06, c.glow, NEON)
	rod(ctx, limb, "Windlass", at * CFrame.new(0, 0.05, 0.9 * s), 0.7, 0.24, c.trim, METAL, "x")
	for _, side in { -1, 1 } do
		P(limb, "Crank", Vector3.new(0.06, 0.4, 0.06), at * CFrame.new(side * 0.36, -0.12, 0.9 * s), c.trim, METAL)
	end
	if w.p.gem then
		P(limb, "Gem", Vector3.new(0.2, 0.2, 0.2), at * CFrame.new(0.16, 0, -0.4), c.glow, NEON, "ball")
	end
	ctx.trail(limb, prods[2], front * CFrame.new(1.24 * s, 0, 0.32 * s), front * CFrame.new(-1.24 * s, 0, 0.32 * s))
	ctx.focus(prods[2])
end
-- javelins: one in the hand, more in a case on the back
BUILD.javelin = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local limb = ctx.right
	local len = w.p.len or 4.2
	local top = shaft(ctx, limb, len, 1.3)
	disc(ctx, limb, "Grip", UPRIGHT * CFrame.new(0, 0, 0), 0.22, 0.5, darker(c.grip, 0.3), LEATHER, "y")
	leafHead(ctx, limb, top, 0.34, 0.8)
	if w.p.gem then
		P(limb, "Gem", Vector3.new(0.16, 0.16, 0.16), top * CFrame.new(0, 0.05, -0.12), c.glow, NEON, "ball")
	end
	if ctx.torso then
		local at = CFrame.new(-0.45, 0.2, 0.72) * CFrame.Angles(0, 0, math.rad(18))
		P(ctx.torso, "Case", Vector3.new(0.5, 1.5, 0.4), at, c.grip, LEATHER)
		for k = 1, 2 do
			local x = (k - 1.5) * 0.16
			P(ctx.torso, "Spare" .. k, Vector3.new(0.08, 1, 0.08), at * CFrame.new(x, 1.1, 0), c.grip, WOOD)
			spike(ctx, ctx.torso, "SpareTip" .. k, at * CFrame.new(x, 1.6, 0), 0.18, 0.32, 0.05, c.blade, METAL)
		end
	end
end
-- throwing knives: a kunai in the hand, more on a strap across the chest
BUILD.kunai = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local limb = ctx.right
	local at = FORWARD
	disc(ctx, limb, "Ring", at * CFrame.new(0, 0, 0.62), 0.3, 0.05, c.trim, METAL, "x")
	disc(ctx, limb, "RingHole", at * CFrame.new(0, 0, 0.62), 0.16, 0.06, darker(c.grip, 0.5), METAL, "x")
	P(limb, "Grip", Vector3.new(0.12, 0.12, 0.55), at * CFrame.new(0, 0, 0.22), c.grip, FABRIC)
	wraps(ctx, limb, at, -0.02, 0.48, 3, 0.15, c.trim)
	local b = P(limb, "Blade", Vector3.new(0.06, 0.32, 0.5), at * CFrame.new(0, 0, -0.3), c.blade, METAL)
	point2(ctx, limb, "Tip", at * CFrame.new(0, 0, -0.55), 0.32, 0.4, 0.06, c.blade, METAL)
	P(limb, "Rib", Vector3.new(0.08, 0.05, 0.6), at * CFrame.new(0, 0, -0.4), c.glow, NEON)
	if ctx.torso then
		local strap = CFrame.new(0, 0, -0.56) * CFrame.Angles(0, 0, math.rad(38))
		P(ctx.torso, "Strap", Vector3.new(0.24, 2.6, 0.08), strap, c.grip, LEATHER)
		for k = 1, 5 do
			local y = -0.9 + k * 0.32
			local hold = strap * CFrame.new(0, y, -0.06)
			P(ctx.torso, "Sheath" .. k, Vector3.new(0.18, 0.12, 0.1), hold, c.trim, METAL)
			P(ctx.torso, "Hilt" .. k, Vector3.new(0.07, 0.3, 0.07), hold * CFrame.new(0.14, 0.05, 0) * CFrame.Angles(0, 0, math.rad(-90)), c.grip, FABRIC)
			disc(ctx, ctx.torso, "Pommel" .. k, hold * CFrame.new(0.32, 0.05, 0), 0.13, 0.03, c.trim, METAL, "z")
			if ctx.edge then
				P(ctx.torso, "Glint" .. k, Vector3.new(0.05, 0.05, 0.11), hold * CFrame.new(-0.1, 0, 0), c.glow, NEON)
			end
		end
		if w.p.gem then
			P(ctx.torso, "Gem", Vector3.new(0.18, 0.18, 0.18), strap * CFrame.new(0, 0.85, -0.08), c.glow, NEON, "ball")
		end
	end
	ctx.trail(limb, b, at * CFrame.new(0, 0, -0.95), at * CFrame.new(0, 0, -0.1))
	ctx.focus(b)
end

-- ── hands ──────────────────────────────────────────────────────────────────
-- With the mesh kit a rig has real fists (R6Rig's kit-only RightFist / LeftFist: the back of the
-- hand out, the knuckles along its Z), so a gauntlet is worn on them: an armoured sleeve on the
-- forearm, the fist itself in the weapon's metal, a glowing guard across the knuckles, studs or
-- claws out of them (each piece Rides the fist: Hunter/MeshLibrary moves it onto the fist's mesh).
-- With no kit there are no fists to wear it on, and it's the box gauntlet it always was.
local function ride(p: BasePart, host: string, at: Vector3, turn: Vector3?)
	p:SetAttribute("Rides", host)
	p:SetAttribute("RideAt", at)
	if turn then
		p:SetAttribute("RideTurn", turn)
	end
end
local function fist(ctx, limb, w, claws: boolean)
	local P, c = ctx.piece, ctx.colors
	local big = if w.p.big then 1.2 else 1
	local side = if limb == ctx.left then "Left" else "Right"
	local out = if side == "Left" then -1 else 1
	local hand = ctx.model and ctx.model:FindFirstChild(side .. "Fist")
	if hand and hand:IsA("BasePart") and (MeshLibrary.ready() or WeaponModels.MESH_LAYOUT) then
		local host = side .. "Fist"
		-- the sleeve: flared toward the elbow, a rolled band at its top
		-- (the kit's vambrace: it wraps the forearm, a rolled rim at each end and a ridge down the front)
		local g = P(limb, "Gauntlet", Vector3.new(1.16 * big, 0.8, 1.16 * big), CFrame.new(0, -0.52, 0), c.blade, METAL)
		ctx.role(g, "tube_plate")
		ctx.role(P(limb, "Cuff", Vector3.new(1.2 * big, 0.16, 1.2 * big), CFrame.new(0, -0.1, 0), c.trim, METAL), "band")
		-- the fist in the weapon's metal (WeaponModels.detach gives the hand back its own look)
		if hand:GetAttribute("BareColor") == nil then
			hand:SetAttribute("BareColor", hand.Color)
			hand:SetAttribute("BareMaterial", hand.Material.Name)
		end
		hand.Color = c.blade
		hand.Material = METAL
		local worn = ctx.model:FindFirstChild(host .. "Mesh")
		if worn and worn:IsA("BasePart") then
			worn.Color = c.blade
			worn.Material = METAL
		end
		-- across the knuckles (the fist's +X is the back of the hand; mirrored on the left)
		local k1 = P(limb, "Knuckle", Vector3.new(0.14, 0.2 * big, 0.84), CFrame.new(0, -0.95, -0.5), c.glow, NEON)
		ctx.role(k1, "strip")
		ride(k1, host, Vector3.new(out * 0.37, -0.05, 0.08))
		if w.p.studs then
			for k = -1, 1 do
				local stud = P(limb, "Stud" .. k, Vector3.new(0.2, 0.2, 0.2), CFrame.new(k * 0.32, -0.95, -0.62), c.trim, METAL, "ball")
				ride(stud, host, Vector3.new(out * 0.46, -0.05, 0.08 + k * 0.26))
			end
		end
		if claws then
			for k = -1, 1 do
				-- a curved claw out of each knuckle, down past the fingers and a little outward
				local claw = P(limb, "Claw" .. k, Vector3.new(0.17, 1.0, 0.2), CFrame.new(k * 0.32, -1.45, -0.35), c.trim, METAL)
				ctx.role(claw, "horn_y")
				ride(claw, host, Vector3.new(out * 0.4, -0.56, 0.08 + k * 0.26), Vector3.new(180, 0, out * 9))
			end
		end
		ctx.trail(limb, g, CFrame.new(0, -1.5, -0.3), CFrame.new(0, -0.7, -0.3))
		ctx.focus(k1)
		return
	end
	local g = P(limb, "Gauntlet", Vector3.new(1.14 * big, 0.95, 1.14 * big), CFrame.new(0, -0.6, 0), c.blade, METAL)
	P(limb, "Cuff", Vector3.new(1.18 * big, 0.14, 1.18 * big), CFrame.new(0, -0.12, 0), c.trim, METAL)
	local k1 = P(limb, "Knuckle", Vector3.new(1.18 * big, 0.22, 0.3), CFrame.new(0, -0.95, -0.5 * big), c.glow, NEON)
	if w.p.studs then
		for k = -1, 1 do
			P(limb, "Stud" .. k, Vector3.new(0.18, 0.18, 0.18), CFrame.new(k * 0.32, -0.95, -0.62), c.trim, METAL, "ball")
		end
	end
	if claws then
		for k = -1, 1 do
			P(limb, "Claw" .. k, Vector3.new(0.1, 0.8, 0.22), CFrame.new(k * 0.32, -1.45, -0.35) * CFrame.Angles(math.rad(20), 0, 0), c.trim, METAL, "wedge")
		end
	end
	ctx.trail(limb, g, CFrame.new(0, -1.1, -0.6), CFrame.new(0, -0.5, -0.6))
	ctx.focus(k1)
end
BUILD.gauntlets = function(ctx, w)
	fist(ctx, ctx.right, w, false)
	fist(ctx, ctx.left, w, false)
end
BUILD.claws = function(ctx, w)
	fist(ctx, ctx.right, w, true)
	fist(ctx, ctx.left, w, true)
end
-- katars: a broad triangular blade straight out of the fist, on an H-shaped grip
BUILD.katar = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local len = w.p.len or 1.3
	for _, limb in { ctx.right, ctx.left } do
		local at = HAND * CFrame.new(0, 0.05, -0.05) * CFrame.Angles(math.rad(-72), 0, 0)
		for _, side in { -1, 1 } do
			P(limb, "Bar", Vector3.new(0.07, 0.12, 0.95), at * CFrame.new(side * 0.36, 0, 0.42), c.trim, METAL)
		end
		P(limb, "Grip", Vector3.new(0.66, 0.13, 0.13), at * CFrame.new(0, 0, 0.3), c.grip, LEATHER)
		P(limb, "Grip2", Vector3.new(0.66, 0.11, 0.11), at * CFrame.new(0, 0, 0.55), c.grip, LEATHER)
		P(limb, "Forte", Vector3.new(0.8, 0.12, 0.2), at * CFrame.new(0, 0, -0.04), c.trim, METAL)
		local bl = len * 0.55
		local b = P(limb, "Blade", Vector3.new(0.1, 0.46, bl), at * CFrame.new(0, 0, -0.14 - bl / 2), c.blade, METAL)
		point2(ctx, limb, "Tip", at * CFrame.new(0, 0, -0.14 - bl), 0.46, len * 0.45, 0.1, c.blade, METAL)
		P(limb, "Fuller", Vector3.new(0.12, 0.08, bl + len * 0.2), at * CFrame.new(0, 0, -0.14 - (bl + len * 0.2) / 2), c.glow, NEON)
		if w.p.notched then
			for k = 1, 2 do
				P(limb, "Notch" .. k, Vector3.new(0.12, 0.1, 0.12), at * CFrame.new(0, (if k == 1 then 1 else -1) * 0.22, -0.14 - bl * 0.6), c.grip, METAL)
			end
		end
		if w.p.gem then
			P(limb, "Gem", Vector3.new(0.16, 0.16, 0.16), at * CFrame.new(0, 0, -0.04), c.glow, NEON, "ball")
		end
		ctx.trail(limb, b, at * CFrame.new(0, 0, -0.14 - bl - len * 0.45), at * CFrame.new(0, 0, -0.14))
		ctx.focus(b)
	end
end
-- sai: a round prong and two curled tines, one in each hand
BUILD.sai = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local len = w.p.len or 1.7
	for _, limb in { ctx.right, ctx.left } do
		local at = FORWARD
		P(limb, "Grip", Vector3.new(0.16, 0.16, 0.62), at * CFrame.new(0, 0, 0.2), c.grip, FABRIC)
		wraps(ctx, limb, at, -0.05, 0.45, 2, 0.19, darker(c.grip, 0.4))
		P(limb, "Pommel", Vector3.new(0.22, 0.22, 0.22), at * CFrame.new(0, 0, 0.56), c.trim, METAL, "ball")
		P(limb, "Hilt", Vector3.new(0.16, 0.22, 0.16), at * CFrame.new(0, 0, -0.1), c.trim, METAL)
		local prong = rod(ctx, limb, "Prong", at * CFrame.new(0, 0, -0.18 - len / 2), len, 0.1, c.blade, METAL)
		point2(ctx, limb, "Tip", at * CFrame.new(0, 0, -0.18 - len), 0.1, 0.16, 0.1, c.blade, METAL)
		for _, side in { -1, 1 } do
			P(limb, "Tine", Vector3.new(0.07, 0.34, 0.08), at * CFrame.new(0, side * 0.24, -0.1) * CFrame.Angles(math.rad(side * 20), 0, 0), c.blade, METAL)
			P(limb, "TineUp", Vector3.new(0.07, 0.08, 0.42), at * CFrame.new(0, side * 0.4, -0.34) * CFrame.Angles(math.rad(side * -12), 0, 0), c.blade, METAL)
		end
		if ctx.edge then
			P(limb, "Glow", Vector3.new(0.12, 0.04, len * 0.8), at * CFrame.new(0, 0, -0.18 - len * 0.45), c.glow, NEON)
		end
		if w.p.gem then
			P(limb, "Gem", Vector3.new(0.14, 0.14, 0.14), at * CFrame.new(0, 0, -0.1) * CFrame.new(0.09, 0, 0), c.glow, NEON, "ball")
		end
		ctx.trail(limb, prong, at * CFrame.new(0, 0, -0.18 - len - 0.12), at * CFrame.new(0, 0, -0.3))
		ctx.focus(prong)
	end
end
BUILD.shield = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local big = if w.p.big then 1.25 else 1
	local face = CFrame.new(-0.65, -0.5, -0.1)
	local main
	if w.p.round then
		-- a round shield: the kit's shield_round (thin X, the face in Y-Z)
		local d = 2.3
		main = P(ctx.left, "Shield", Vector3.new(0.2, d, d), face, c.blade, WOOD, "cyl")
		ctx.role(main, "shield_round")
		disc(ctx, ctx.left, "Rim", face * CFrame.new(0.05, 0, 0), d + 0.14, 0.14, c.trim, METAL, "x")
		P(ctx.left, "Boss", Vector3.new(0.6, 0.6, 0.6), face * CFrame.new(-0.12, 0, 0), c.trim, METAL, "ball")
		for _, a in { 0, 90 } do
			P(ctx.left, "Strap" .. a, Vector3.new(0.22, d * 0.92, 0.14), face * CFrame.Angles(math.rad(a), 0, 0), c.grip, LEATHER)
		end
		disc(ctx, ctx.left, "BossGlow", face * CFrame.new(-0.4, 0, 0), 0.3, 0.04, c.glow, NEON, "x")
		-- a hand axe in the other hand
		BUILD.axe(ctx, { p = { len = 2.2 } }, ctx.right, UPRIGHT)
	elseif w.p.kite then
		-- a kite shield: a socket for the kit's shield_kite; parts draw a plate and a point
		local h, wd = 3, 1.7
		main = ctx.socket(ctx.left, "Shield", Vector3.new(0.22, h, wd), face * CFrame.new(0, -0.3, 0), "shield_kite", c.blade, METAL)
		P(ctx.left, "Plate", Vector3.new(0.22, 1.9, wd), face * CFrame.new(0, 0.25, 0), c.blade, METAL)
		P(ctx.left, "PointL", Vector3.new(0.22, 1.1, wd / 2), face * CFrame.new(0, -1.25, -wd / 4) * CFrame.Angles(0, 0, math.pi), c.blade, METAL, "wedge")
		P(ctx.left, "PointR", Vector3.new(0.22, 1.1, wd / 2), face * CFrame.new(0, -1.25, wd / 4) * CFrame.Angles(math.pi, 0, 0), c.blade, METAL, "wedge")
		ctx.cover = nil
		P(ctx.left, "RimTop", Vector3.new(0.26, 0.12, wd + 0.04), face * CFrame.new(0, 1.2, 0), c.trim, METAL)
		P(ctx.left, "Stripe", Vector3.new(0.25, 2.4, 0.18), face * CFrame.new(0, -0.15, 0), c.trim, METAL)
		P(ctx.left, "Band", Vector3.new(0.25, 0.18, wd), face * CFrame.new(0, 0.6, 0), c.trim, METAL)
		P(ctx.left, "Emblem", Vector3.new(0.27, 0.36, 0.36), face * CFrame.new(-0.02, 0.6, 0) * CFrame.Angles(math.rad(45), 0, 0), c.glow, NEON)
		-- an arming sword in the other hand
		blade(ctx, ctx.right, FORWARD, 2.6, 0.28, { guard = 0.8, wrap = 2 })
		ctx.focus(main)
		return
	else
		-- the rectangular ones (riot, tower, bulwark): the kit's shield_tower
		main = P(ctx.left, "Shield", Vector3.new(0.22, 2.4 * big, 1.6 * big), face, c.blade, METAL)
		ctx.role(main, "shield_tower")
		P(ctx.left, "Rim", Vector3.new(0.26, 2.5 * big, 0.14), face * CFrame.new(0, 0, 0.8 * big), c.trim, METAL)
		P(ctx.left, "Rim2", Vector3.new(0.26, 2.5 * big, 0.14), face * CFrame.new(0, 0, -0.8 * big), c.trim, METAL)
		P(ctx.left, "Boss", Vector3.new(0.3, 0.6, 0.6), face * CFrame.new(-0.1, 0, 0), c.glow, NEON)
		if w.p.gem then
			P(ctx.left, "Crest", Vector3.new(0.28, 1.2 * big, 0.12), face * CFrame.new(-0.08, 0.2, 0), c.trim, NEON)
		end
		-- and something to hit with in the other hand
		P(ctx.right, "Baton", Vector3.new(0.2, 0.2, 1.8), FORWARD * CFrame.new(0, 0, -0.6), c.grip, METAL)
		P(ctx.right, "BatonGrip", Vector3.new(0.24, 0.24, 0.5), FORWARD * CFrame.new(0, 0, 0.15), darker(c.grip, 0.3), FABRIC)
	end
	ctx.trail(ctx.left, main, face * CFrame.new(-0.2, 1.1, 0), face * CFrame.new(-0.2, -1.1, 0))
	ctx.focus(main)
end
-- buckler and a short sword: the kit's shield_buckler (a small disc, thin X)
BUILD.buckler = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local d = w.p.size or 1.35
	local face = CFrame.new(-0.62, -0.6, -0.05)
	local main = P(ctx.left, "Shield", Vector3.new(0.16, d, d), face, c.blade, METAL, "cyl")
	ctx.role(main, "shield_buckler")
	disc(ctx, ctx.left, "Rim", face * CFrame.new(0.05, 0, 0), d + 0.12, 0.12, c.trim, METAL, "x")
	P(ctx.left, "Boss", Vector3.new(0.46, 0.46, 0.46), face * CFrame.new(-0.1, 0, 0), c.trim, METAL, "ball")
	disc(ctx, ctx.left, "BossRing", face * CFrame.new(-0.09, 0, 0), 0.62, 0.03, c.glow, NEON, "x")
	if w.p.studs then
		for k = 0, 7 do
			local a = k / 8 * math.pi * 2
			P(ctx.left, "Stud" .. k, Vector3.new(0.12, 0.12, 0.12), face * CFrame.new(-0.08, math.sin(a) * d * 0.37, math.cos(a) * d * 0.37), c.trim, METAL, "ball")
		end
	end
	if w.p.gem then
		P(ctx.left, "Gem", Vector3.new(0.2, 0.2, 0.2), face * CFrame.new(-0.3, 0, 0), c.glow, NEON, "ball")
	end
	blade(ctx, ctx.right, FORWARD, w.p.len or 2.1, 0.3, { guard = 0.7, grip = 0.6, wrap = 2, gem = w.p.gem })
	ctx.focus(main)
end
-- the tower shield (a pavise) and a mace: the kit's shield_tower
BUILD.towershield = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local big = if w.p.big then 1.12 else 1
	local h, wd = 3.4 * big, 1.9 * big
	local face = CFrame.new(-0.68, -0.75, -0.1)
	local main = P(ctx.left, "Shield", Vector3.new(0.26, h, wd), face, c.blade, METAL)
	ctx.role(main, "shield_tower")
	for _, z in { -1, 1 } do
		P(ctx.left, "Rim" .. z, Vector3.new(0.3, h, 0.14), face * CFrame.new(0, 0, z * wd / 2), c.trim, METAL)
	end
	P(ctx.left, "RimTop", Vector3.new(0.3, 0.14, wd), face * CFrame.new(0, h / 2, 0), c.trim, METAL)
	P(ctx.left, "RimLow", Vector3.new(0.3, 0.14, wd), face * CFrame.new(0, -h / 2, 0), c.trim, METAL)
	P(ctx.left, "Slit", Vector3.new(0.3, 0.1, wd * 0.45), face * CFrame.new(0, h * 0.36, 0), Color3.fromRGB(12, 12, 16))
	P(ctx.left, "Spine", Vector3.new(0.3, h * 0.62, 0.16), face * CFrame.new(-0.01, -h * 0.08, 0), c.trim, METAL)
	P(ctx.left, "Emblem", Vector3.new(0.32, 0.5, 0.5), face * CFrame.new(-0.02, h * 0.08, 0) * CFrame.Angles(math.rad(45), 0, 0), c.glow, NEON)
	for _, y in { -1, 1 } do
		for _, z in { -1, 1 } do
			P(ctx.left, "Rivet", Vector3.new(0.12, 0.12, 0.12), face * CFrame.new(-0.13, y * h * 0.4, z * wd * 0.36), c.trim, METAL, "ball")
		end
	end
	if w.p.gem then
		P(ctx.left, "Gem", Vector3.new(0.24, 0.24, 0.24), face * CFrame.new(-0.2, h * 0.08, 0), c.glow, NEON, "ball")
	end
	-- the mace
	local len = 2.2
	P(ctx.right, "Haft", Vector3.new(0.16, len, 0.16), UPRIGHT * CFrame.new(0, len / 2 - 0.5, 0), c.grip, WOOD)
	local head = UPRIGHT * CFrame.new(0, len - 0.4, 0)
	P(ctx.right, "Ball", Vector3.new(0.55, 0.55, 0.55), head, c.trim, METAL, "ball")
	for k = 0, 3 do
		P(ctx.right, "Flange" .. k, Vector3.new(0.06, 0.5, 0.22), head * CFrame.Angles(0, k * R90, 0) * CFrame.new(0, 0, -0.28), c.trim, METAL)
	end
	ctx.trail(ctx.left, main, face * CFrame.new(-0.2, h / 2, 0), face * CFrame.new(-0.2, -h / 2, 0))
	ctx.focus(main)
end

-- ── chains and lashes ──────────────────────────────────────────────────────
BUILD.chainblade = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	blade(ctx, ctx.right, FORWARD, w.p.len or 2.4, 0.26, { guard = 0.6 })
	for k = 0, 5 do
		P(ctx.right, "Link" .. k, Vector3.new(0.12, 0.22, 0.12), HAND * CFrame.new(0.15, 0.25 + k * 0.2, 0.25) * CFrame.Angles(0, math.rad(k * 90), 0), c.trim, METAL)
	end
end
BUILD.chakram = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local s = w.p.size or 1.1
	for _, limb in { ctx.right, ctx.left } do
		-- held flat against the outside of the hand, the ring's face to the side
		local side = if limb == ctx.right then 1 else -1
		local at = HAND * CFrame.new(side * 0.22, -0.25, -0.25)
		local ring = disc(ctx, limb, "Ring", at, s, 0.08, c.blade, METAL, "x")
		disc(ctx, limb, "Hole", at, s * 0.62, 0.09, c.grip, METAL, "x")
		P(limb, "Glint", Vector3.new(0.1, s * 1.04, 0.05), at, c.glow, NEON)
		P(limb, "Grip", Vector3.new(0.12, 0.1, s * 0.6), at * CFrame.new(0, s * 0.36, 0), c.grip, LEATHER)
		if w.p.rays then
			for k = 0, 5 do
				local a = k / 6 * math.pi * 2
				P(limb, "Ray" .. k, Vector3.new(0.06, 0.18, 0.06), at * CFrame.Angles(a, 0, 0) * CFrame.new(0, s * 0.57, 0), c.glow, NEON)
			end
		end
		ctx.trail(limb, ring, at * CFrame.new(0, s * 0.5, 0), at * CFrame.new(0, -s * 0.5, 0))
		ctx.focus(ring)
	end
end
BUILD.kusarigama = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	-- the sickle in the right hand, the weight in the left, the chain between
	P(ctx.right, "Handle", Vector3.new(0.18, 0.18, 1.2), FORWARD * CFrame.new(0, 0, -0.3), c.grip, WOOD)
	local sickle = P(ctx.right, "Sickle", Vector3.new(0.08, 0.9, 0.24), FORWARD * CFrame.new(0, 0.4, -0.85) * CFrame.Angles(math.rad(-30), 0, 0), c.blade, METAL, "wedge")
	P(ctx.right, "SickleEdge", Vector3.new(0.09, 0.85, 0.04), FORWARD * CFrame.new(0, 0.38, -0.97) * CFrame.Angles(math.rad(-30), 0, 0), c.glow, NEON)
	for k = 0, 4 do
		P(ctx.left, "Link" .. k, Vector3.new(0.1, 0.2, 0.1), HAND * CFrame.new(0, 0.2 + k * 0.18, 0.2), c.trim, METAL)
	end
	P(ctx.left, "Weight", Vector3.new(0.35, 0.35, 0.35), HAND * CFrame.new(0, -0.25, -0.1), c.trim, METAL, "ball")
	ctx.trail(ctx.right, sickle, FORWARD * CFrame.new(0, 0.8, -1), FORWARD * CFrame.new(0, 0, -0.9))
	ctx.focus(sickle)
end
-- the whip: a handle, and a lash that falls forward and curls on the ground
BUILD.whip = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local limb = ctx.right
	local len = w.p.len or 5.5
	P(limb, "Handle", Vector3.new(0.18, 0.18, 0.95), FORWARD * CFrame.new(0, 0, 0.05), c.grip, LEATHER)
	P(limb, "Knob", Vector3.new(0.26, 0.26, 0.26), FORWARD * CFrame.new(0, 0, 0.55), c.trim, METAL, "ball")
	disc(ctx, limb, "Keeper", FORWARD * CFrame.new(0, 0, -0.42), 0.24, 0.1, c.trim, METAL)
	local n = 10
	local seg = len / n
	local bends = { -18, -16, -14, -8, -2, 6, 14, 20, 26, 30 }
	local cf = FORWARD * CFrame.new(0, 0, -0.45)
	local first
	for k = 1, n do
		cf = cf * CFrame.Angles(math.rad(bends[k]), math.rad(if k % 2 == 0 then 5 else -5), 0)
		local t = 0.13 - k * 0.008
		local p
		if w.p.chain then
			p = P(limb, "Link" .. k, Vector3.new(t * 0.6, t * 1.4, seg * 0.95), cf * CFrame.new(0, 0, -seg / 2) * CFrame.Angles(0, 0, if k % 2 == 0 then R90 else 0), c.blade, METAL)
		else
			p = P(limb, "Lash" .. k, Vector3.new(t, t, seg + 0.04), cf * CFrame.new(0, 0, -seg / 2), c.blade, LEATHER)
		end
		if w.p.thorns and k % 2 == 1 then
			P(limb, "Thorn" .. k, Vector3.new(0.05, 0.14, 0.1), cf * CFrame.new(0, t / 2 + 0.05, -seg / 2), c.glow, METAL, "wedge")
		end
		first = first or p
		cf = cf * CFrame.new(0, 0, -seg)
	end
	if w.p.chain then
		point2(ctx, limb, "Dart", cf, 0.24, 0.4, 0.06, c.trim, METAL)
	end
	P(limb, "Popper", Vector3.new(0.12, 0.12, 0.12), cf, c.glow, NEON, "ball")
	if w.p.gem then
		P(limb, "Gem", Vector3.new(0.16, 0.16, 0.16), FORWARD * CFrame.new(0, 0, 0.72), c.glow, NEON, "ball")
	end
	ctx.trail(limb, first, cf, FORWARD * CFrame.new(0, 0, -0.5))
	ctx.focus(first)
end

-- ══ (v0.20) THE NEW FAMILIES: fifteen a class ══════════════════════════════
local V = Vector3.new
-- a line between two points (in the limb's space): a cord, a string, a cable
local function line(ctx, limb, name: string, a: Vector3, b: Vector3, d: number, color: Color3, mat: Enum.Material?): BasePart
	return ctx.piece(limb, name, V(d, d, math.max(0.05, (b - a).Magnitude)), aim((a + b) / 2, b), color, mat)
end

-- fighter: the falchion, a broad single edge that widens toward a clipped point
BUILD.falchion = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local limb, at = ctx.right, FORWARD
	local len, wid = w.p.len or 2.8, w.p.width or 0.48
	P(limb, "Grip", V(0.2, 0.2, 0.7), at * CFrame.new(0, 0, 0.2), c.grip, FABRIC)
	wraps(ctx, limb, at, -0.1, 0.45, 2, 0.23, darker(c.grip, 0.35))
	P(limb, "Pommel", V(0.28, 0.28, 0.28), at * CFrame.new(0, 0, 0.6), c.trim, METAL, "ball")
	P(limb, "Guard", V(0.18, 0.62, 0.16), at * CFrame.new(0, -0.05, -0.2), c.trim, METAL)
	local l1, l2 = len * 0.5, len * 0.36
	local top = 0.1
	local b1 = P(limb, "Blade", V(0.09, wid * 0.7, l1), at * CFrame.new(0, top - wid * 0.35, -0.28 - l1 / 2), c.blade, METAL)
	P(limb, "Belly", V(0.09, wid, l2), at * CFrame.new(0, top - wid / 2, -0.28 - l1 - l2 / 2), c.blade, METAL)
	-- the clipped point: the spine falls away to a point on the edge
	P(limb, "Point", V(0.09, wid, len * 0.16), at * CFrame.new(0, top - wid / 2, -0.28 - l1 - l2 - len * 0.08), c.blade, METAL, "wedge")
	P(limb, "Spine", V(0.11, 0.06, l1 + l2), at * CFrame.new(0, top, -0.28 - (l1 + l2) / 2), c.trim, METAL)
	P(limb, "Edge", V(0.1, 0.05, l1), at * CFrame.new(0, top - wid * 0.7, -0.28 - l1 / 2), c.glow, NEON)
	P(limb, "Edge2", V(0.1, 0.05, l2), at * CFrame.new(0, top - wid, -0.28 - l1 - l2 / 2), c.glow, NEON)
	if w.p.gem then
		P(limb, "Gem", V(0.22, 0.22, 0.22), at * CFrame.new(0, 0, -0.2), c.glow, NEON, "ball")
	end
	ctx.trail(limb, b1, at * CFrame.new(0, top - wid, -0.28 - l1 - l2), at * CFrame.new(0, top - wid * 0.5, -0.4))
	ctx.focus(b1)
end

-- tanker: the war pick, a hammer's face behind and a long curved spike in front
BUILD.warpick = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local limb = ctx.right
	local len = w.p.len or 3
	P(limb, "Haft", V(0.2, len, 0.2), UPRIGHT * CFrame.new(0, len / 2 - 0.6, 0), c.grip, WOOD)
	disc(ctx, limb, "Wrap", UPRIGHT * CFrame.new(0, -0.2, 0), 0.25, 0.4, darker(c.grip, 0.4), LEATHER, "y")
	local head = UPRIGHT * CFrame.new(0, len - 0.75, 0)
	P(limb, "Socket", V(0.32, 0.55, 0.36), head, c.trim, METAL)
	local cf = head * CFrame.new(0, 0, -0.18)
	local first
	for k = 1, 3 do
		cf = cf * CFrame.Angles(math.rad(-9), 0, 0)
		local h = 0.24 - k * 0.04
		local seg = P(limb, "Pick" .. k, V(0.16 - k * 0.025, h, 0.42), cf * CFrame.new(0, 0, -0.21), c.blade, METAL)
		first = first or seg
		P(limb, "PickEdge" .. k, V(0.06, 0.04, 0.42), cf * CFrame.new(0, -h / 2, -0.21), c.glow, NEON)
		cf = cf * CFrame.new(0, 0, -0.42)
	end
	point2(ctx, limb, "PickTip", cf * CFrame.Angles(math.rad(-9), 0, 0), 0.12, 0.34, 0.08, c.blade, METAL)
	disc(ctx, limb, "Face", head * CFrame.new(0, 0, 0.32), 0.42, 0.34, c.blade, METAL)
	disc(ctx, limb, "FaceRim", head * CFrame.new(0, 0, 0.5), 0.46, 0.06, c.trim, METAL)
	spike(ctx, limb, "Crown", head * CFrame.new(0, 0.27, 0), 0.2, 0.3, 0.2, c.trim, METAL)
	for _, s in { -1, 1 } do
		P(limb, "Langet", V(0.05, 0.8, 0.22), head * CFrame.new(s * 0.12, -0.6, 0), c.trim, METAL)
	end
	if w.p.gem then
		P(limb, "Gem", V(0.22, 0.22, 0.22), head * CFrame.new(0.18, 0, 0), c.glow, NEON, "ball")
	end
	ctx.trail(limb, first, cf, head * CFrame.new(0, 0, -0.3))
	ctx.focus(first)
end
-- the bardiche: a tall crescent axe-blade along the top of a long pole
BUILD.bardiche = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local limb = ctx.right
	local top = shaft(ctx, limb, w.p.len or 5.8, 1.1)
	local h = 1.9
	local mid = top * CFrame.new(0, -0.35, -0.5)
	local main = P(limb, "Blade", V(0.09, h, 0.66), mid, c.blade, METAL)
	P(limb, "Belly", V(0.09, h * 0.66, 0.34), mid * CFrame.new(0, 0, -0.48), c.blade, METAL)
	spike(ctx, limb, "Tip", mid * CFrame.new(0, h / 2, -0.05), 0.76, 0.6, 0.09, c.blade, METAL)
	spike(ctx, limb, "Heel", mid * CFrame.new(0, -h / 2, 0.1) * CFrame.Angles(math.pi, 0, 0), 0.46, 0.5, 0.09, c.blade, METAL)
	P(limb, "Edge", V(0.1, h * 0.66, 0.05), mid * CFrame.new(0, 0, -0.66), c.glow, NEON)
	P(limb, "EdgeTop", V(0.1, h * 0.3, 0.05), mid * CFrame.new(0, h * 0.42, -0.36) * CFrame.Angles(math.rad(-25), 0, 0), c.glow, NEON)
	for k, y in { 0.45, -1.05 } do
		P(limb, "Lug" .. k, V(0.14, 0.16, 0.24), top * CFrame.new(0, y, -0.1), c.trim, METAL)
	end
	spike(ctx, limb, "Spike", top, 0.18, 0.45, 0.16, c.trim, METAL)
	if w.p.gem then
		P(limb, "Gem", V(0.2, 0.2, 0.2), mid * CFrame.new(0.05, -0.2, 0.1), c.glow, NEON, "ball")
	end
	ctx.trail(limb, main, mid * CFrame.new(0, h / 2 + 0.4, -0.3), mid * CFrame.new(0, -h / 2, -0.3))
	ctx.focus(main)
end
-- the spiked arm-shield: a plate strapped along the left forearm, a spike out of its boss, and a
-- push dagger in the right fist
BUILD.spikeshield = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local big = if w.p.big then 1.22 else 1
	local face = CFrame.new(-0.62, -0.42, -0.05)
	local main = P(ctx.left, "Shield", V(0.18, 1.7 * big, 1.05 * big), face, c.blade, METAL)
	for _, z in { -1, 1 } do
		P(ctx.left, "Rim" .. z, V(0.22, 1.74 * big, 0.1), face * CFrame.new(0, 0, z * 0.52 * big), c.trim, METAL)
	end
	for _, y in { -1, 1 } do
		P(ctx.left, "Cap" .. y, V(0.22, 0.1, 1.05 * big), face * CFrame.new(0, y * 0.85 * big, 0), c.trim, METAL)
	end
	disc(ctx, ctx.left, "Boss", face * CFrame.new(-0.12, 0, 0), 0.6 * big, 0.12, c.trim, METAL, "x")
	disc(ctx, ctx.left, "BossGlow", face * CFrame.new(-0.19, 0, 0), 0.42 * big, 0.03, c.glow, NEON, "x")
	-- the spike, outward (-X): two crossed points
	local out = face * CFrame.new(-0.18, 0, 0) * CFrame.Angles(0, R90, 0)
	point2(ctx, ctx.left, "Spike", out, 0.32 * big, 0.85 * big, 0.12, c.trim, METAL)
	point2(ctx, ctx.left, "SpikeB", out * CFrame.Angles(0, 0, R90), 0.32 * big, 0.85 * big, 0.12, c.trim, METAL)
	if w.p.spikes then
		for k = -2, 2 do
			for _, y in { -1, 1 } do
				P(ctx.left, "Quill" .. k .. y, V(0.07, 0.34, 0.07), face * CFrame.new(-0.02, y * (0.95 * big + 0.12), k * 0.2 * big) * CFrame.Angles(0, 0, math.rad(y * 8)), c.trim, METAL, "wedge")
			end
		end
	end
	for _, y in { -0.5, 0.5 } do
		P(ctx.left, "Strap" .. y, V(1.12, 0.14, 1.12), CFrame.new(0, y * big - 0.42, 0), c.grip, LEATHER)
	end
	if w.p.gem then
		P(ctx.left, "Gem", V(0.2, 0.2, 0.2), face * CFrame.new(-0.12, 0.5 * big, 0), c.glow, NEON, "ball")
	end
	-- the push dagger: a T grip in the fist, the blade straight out of the knuckles
	local fist = HAND * CFrame.new(0, -0.05, -0.1)
	P(ctx.right, "PunchGrip", V(0.5, 0.15, 0.15), fist, c.grip, LEATHER)
	P(ctx.right, "PunchBase", V(0.2, 0.3, 0.12), fist * CFrame.new(0, 0, -0.14), c.trim, METAL)
	point2(ctx, ctx.right, "Punch", fist * CFrame.new(0, 0, -0.2), 0.3, 0.6, 0.07, c.blade, METAL)
	ctx.trail(ctx.left, main, face * CFrame.new(-0.9, 0, 0), face * CFrame.new(-0.2, -0.8, 0))
	ctx.focus(main)
end
-- the round shield and axe: a planked round shield, painted, an iron rim and boss; a bearded axe
BUILD.roundshield = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local d = 2.5
	local r = d / 2
	local face = CFrame.new(-0.66, -0.5, -0.1)
	local main = P(ctx.left, "Shield", V(0.18, d, d), face, c.blade, WOOD, "cyl")
	ctx.role(main, "shield_round")
	-- the planks: dark seams across the face (each as long as the circle is wide there)
	for k = -2, 2 do
		local z = k * 0.42
		local chord = 2 * math.sqrt(math.max(0, r * r - z * z)) * 0.96
		P(ctx.left, "Seam" .. k, V(0.19, chord, 0.04), face * CFrame.new(-0.01, 0, z), darker(c.blade, 0.45), WOOD)
	end
	-- the paint: two bands crossing
	for k, a in { 45, -45 } do
		P(ctx.left, "Paint" .. k, V(0.195, d * 0.9, 0.24), face * CFrame.new(-0.015, 0, 0) * CFrame.Angles(math.rad(a), 0, 0), c.trim:Lerp(c.blade, 0.25), FABRIC)
	end
	disc(ctx, ctx.left, "Rim", face * CFrame.new(0.04, 0, 0), d + 0.14, 0.16, darker(c.trim, 0.2), METAL, "x")
	P(ctx.left, "Boss", V(0.62, 0.62, 0.62), face * CFrame.new(-0.12, 0, 0), c.trim, METAL, "ball")
	disc(ctx, ctx.left, "BossGlow", face * CFrame.new(-0.42, 0, 0), 0.28, 0.04, c.glow, NEON, "x")
	if w.p.studs then
		for k = 0, 11 do
			local a = k / 12 * math.pi * 2
			P(ctx.left, "Stud" .. k, V(0.12, 0.12, 0.12), face * CFrame.new(-0.08, math.sin(a) * r * 0.9, math.cos(a) * r * 0.9), c.trim, METAL, "ball")
		end
	end
	if w.p.gem then
		P(ctx.left, "Gem", V(0.2, 0.2, 0.2), face * CFrame.new(-0.44, 0, 0), c.glow, NEON, "ball")
	end
	BUILD.axe(ctx, { p = { len = 2.5, gem = w.p.gem } }, ctx.right, UPRIGHT)
	ctx.trail(ctx.left, main, face * CFrame.new(-0.2, r, 0), face * CFrame.new(-0.2, -r, 0))
	ctx.focus(main)
end
-- the war club: a long eight-sided club of wood or iron, thicker toward the top, studded
BUILD.warclub = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local limb = ctx.right
	local len = w.p.len or 3.4
	P(limb, "Grip", V(0.2, 1, 0.2), UPRIGHT * CFrame.new(0, -0.35, 0), c.grip, LEATHER)
	P(limb, "Pommel", V(0.32, 0.32, 0.32), UPRIGHT * CFrame.new(0, -0.9, 0), c.trim, METAL, "ball")
	disc(ctx, limb, "Collar", UPRIGHT * CFrame.new(0, 0.18, 0), 0.34, 0.12, c.trim, METAL, "y")
	local n = 4
	local y0 = 0.22
	local seg = (len - 1) / n
	local top
	for k = 0, n - 1 do
		local d = 0.32 + k * 0.1
		local y = y0 + seg * (k + 0.5)
		top = rod(ctx, limb, "Body" .. k, UPRIGHT * CFrame.new(0, y, 0) * CFrame.Angles(0, math.rad(22.5), 0), seg + 0.02, d, c.blade, if w.p.studs then METAL else WOOD, "y")
		if w.p.studs then
			for j = 0, 5 do
				local a = j / 6 * math.pi * 2 + k * 0.5
				P(limb, "Stud" .. k .. j, V(0.13, 0.13, 0.13), UPRIGHT * CFrame.new(0, y, 0) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -d / 2), c.trim, METAL, "ball")
			end
		end
	end
	local tip = UPRIGHT * CFrame.new(0, y0 + seg * n, 0)
	disc(ctx, limb, "Cap", tip, 0.66, 0.1, c.trim, METAL, "y")
	if ctx.edge then
		for k = 0, 2 do
			P(limb, "Crack" .. k, V(0.04, seg * 0.9, 0.04), UPRIGHT * CFrame.new(0, y0 + seg * (k + 1.5), 0) * CFrame.Angles(0, k * 2.1, 0) * CFrame.new(0, 0, -(0.36 + k * 0.1) / 2 - 0.01) * CFrame.Angles(0, 0, math.rad(12)), c.glow, NEON)
		end
	end
	if w.p.gem then
		P(limb, "Gem", V(0.24, 0.24, 0.24), tip * CFrame.new(0, 0.14, 0), c.glow, NEON, "ball")
	end
	ctx.trail(limb, top, tip * CFrame.new(0, 0.1, 0), UPRIGHT * CFrame.new(0, y0 + seg, 0))
	ctx.focus(top)
end
-- the shield and spear: a broad round bronze shield with a wide rim, and a spear held upright
BUILD.shieldspear = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local d = 2.4
	local face = CFrame.new(-0.68, -0.45, -0.1)
	local main = P(ctx.left, "Shield", V(0.24, d, d), face, c.blade, METAL, "cyl")
	ctx.role(main, "shield_round")
	disc(ctx, ctx.left, "Rim", face * CFrame.new(0.02, 0, 0), d + 0.22, 0.2, c.trim, METAL, "x")
	disc(ctx, ctx.left, "Dish", face * CFrame.new(-0.08, 0, 0), d * 0.7, 0.1, darker(c.blade, 0.12), METAL, "x")
	-- the emblem: a glowing crescent and a star
	hoop(ctx, ctx.left, "Emblem", face * CFrame.new(-0.16, 0, 0), 0.42, 0.06, 7, c.glow, NEON, 120, 420)
	P(ctx.left, "Star", V(0.08, 0.26, 0.26), face * CFrame.new(-0.16, 0, 0) * CFrame.Angles(math.rad(45), 0, 0), c.glow, NEON)
	if w.p.gem then
		P(ctx.left, "Gem", V(0.2, 0.2, 0.2), face * CFrame.new(-0.2, 0.75, 0), c.glow, NEON, "ball")
	end
	local top = shaft(ctx, ctx.right, w.p.len or 5.4, 1.2)
	leafHead(ctx, ctx.right, top, 0.34, 0.9)
	spike(ctx, ctx.right, "Butt", UPRIGHT * CFrame.new(0, -1.2, 0) * CFrame.Angles(math.pi, 0, 0), 0.16, 0.3, 0.16, c.trim, METAL)
	ctx.trail(ctx.left, main, face * CFrame.new(-0.2, d / 2, 0), face * CFrame.new(-0.2, -d / 2, 0))
	ctx.focus(main)
end

-- assassin: the tanto, a short straight blade with a round guard
BUILD.tanto = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local len = (w.p.len or 1.2) * 1.15
	blade(ctx, ctx.right, FORWARD, len, 0.22, { grip = 0.62, noGuard = true, wrap = 2, thick = 0.1 })
	disc(ctx, ctx.right, "Tsuba", FORWARD * CFrame.new(0, 0, -0.25), 0.44, 0.06, c.trim, METAL)
	P(ctx.right, "Habaki", V(0.13, 0.26, 0.1), FORWARD * CFrame.new(0, 0, -0.32), c.trim, METAL)
	P(ctx.right, "Spine", V(0.11, 0.04, len * 0.8), FORWARD * CFrame.new(0, 0.11, -0.32 - len * 0.4), darker(c.blade, 0.3), METAL)
	if w.p.gem then
		P(ctx.right, "Gem", V(0.14, 0.14, 0.14), FORWARD * CFrame.new(0, 0, 0.5), c.glow, NEON, "ball")
	end
end
-- karambits: a curved claw of a blade out of the bottom of each fist, a ring at the back
BUILD.karambit = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	for _, limb in { ctx.right, ctx.left } do
		local at = HAND * CFrame.new(0, -0.05, -0.05)
		P(limb, "Handle", V(0.15, 0.18, 0.5), at, c.grip, LEATHER)
		disc(ctx, limb, "Ring", at * CFrame.new(0, 0, 0.36), 0.32, 0.06, c.trim, METAL, "x")
		disc(ctx, limb, "RingHole", at * CFrame.new(0, 0, 0.36), 0.18, 0.07, darker(c.grip, 0.5), METAL, "x")
		local cf = at * CFrame.new(0, 0, -0.25)
		local first
		for k = 1, 3 do
			cf = cf * CFrame.Angles(math.rad(-26), 0, 0)
			local h = 0.2 - k * 0.035
			local seg = P(limb, "Blade" .. k, V(0.06, h, 0.3), cf * CFrame.new(0, 0, -0.15), c.blade, METAL)
			first = first or seg
			P(limb, "Edge" .. k, V(0.07, 0.035, 0.3), cf * CFrame.new(0, -h / 2, -0.15), c.glow, NEON)
			cf = cf * CFrame.new(0, 0, -0.3)
		end
		point2(ctx, limb, "Tip", cf * CFrame.Angles(math.rad(-20), 0, 0), 0.1, 0.22, 0.06, c.blade, METAL)
		if w.p.gem then
			P(limb, "Gem", V(0.12, 0.12, 0.12), at * CFrame.new(0.09, 0, 0), c.glow, NEON, "ball")
		end
		ctx.trail(limb, first, cf, at * CFrame.new(0, 0, -0.25))
		ctx.focus(first)
	end
end
-- hook swords: straight blades that end in a hook, a crescent guard over each fist
BUILD.hookswords = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local len = w.p.len or 2.6
	for _, limb in { ctx.right, ctx.left } do
		local at = FORWARD
		P(limb, "Grip", V(0.17, 0.17, 0.6), at * CFrame.new(0, 0, 0.2), c.grip, FABRIC)
		spike(ctx, limb, "Pommel", at * CFrame.new(0, 0, 0.5) * CFrame.Angles(-R90, 0, 0), 0.16, 0.3, 0.06, c.trim, METAL)
		-- the crescent guard, an arc in front of the knuckles with a point at each end
		hoop(ctx, limb, "Crescent", at * CFrame.new(0, -0.05, 0.05), 0.42, 0.06, 6, c.blade, METAL, 170, 370)
		if ctx.edge then
			hoop(ctx, limb, "CrescentGlow", at * CFrame.new(0, -0.05, 0.05), 0.48, 0.03, 6, c.glow, NEON, 175, 365)
		end
		local bl = len * 0.72
		local body = P(limb, "Blade", V(0.08, 0.2, bl), at * CFrame.new(0, 0, -0.18 - bl / 2), c.blade, METAL)
		P(limb, "Edge", V(0.09, 0.04, bl), at * CFrame.new(0, -0.1, -0.18 - bl / 2), c.glow, NEON)
		-- the hook: turning up and back over the spine
		local cf = at * CFrame.new(0, 0, -0.18 - bl)
		for k = 1, 3 do
			cf = cf * CFrame.Angles(math.rad(55), 0, 0)
			P(limb, "Hook" .. k, V(0.08, 0.18, 0.22), cf * CFrame.new(0, 0, -0.11), c.blade, METAL)
			cf = cf * CFrame.new(0, 0, -0.22)
		end
		if w.p.gem then
			P(limb, "Gem", V(0.14, 0.14, 0.14), at * CFrame.new(0, 0, -0.12), c.glow, NEON, "ball")
		end
		ctx.trail(limb, body, at * CFrame.new(0, 0.2, -0.3 - bl), at * CFrame.new(0, 0, -0.3))
		ctx.focus(body)
	end
end
-- twin sickles: a short wooden handle and a blade bent down from its end, one in each hand
BUILD.sickles = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	for _, limb in { ctx.right, ctx.left } do
		local at = FORWARD
		P(limb, "Handle", V(0.16, 0.16, 1.05), at * CFrame.new(0, 0, -0.18), c.grip, WOOD)
		P(limb, "Cap", V(0.2, 0.2, 0.2), at * CFrame.new(0, 0, 0.36), c.trim, METAL, "ball")
		local head = at * CFrame.new(0, 0, -0.72)
		P(limb, "Collar", V(0.2, 0.24, 0.16), head, c.trim, METAL)
		local cf = head * CFrame.Angles(math.rad(-90), 0, 0) * CFrame.new(0, 0, -0.05)
		local first
		for k = 1, 4 do
			cf = cf * CFrame.Angles(math.rad(22), 0, 0)
			local h = 0.22 - k * 0.03
			local seg = P(limb, "Blade" .. k, V(0.06, h, 0.24), cf * CFrame.new(0, 0, -0.12), c.blade, METAL)
			first = first or seg
			P(limb, "Edge" .. k, V(0.07, 0.035, 0.24), cf * CFrame.new(0, h / 2, -0.12), c.glow, NEON)
			cf = cf * CFrame.new(0, 0, -0.24)
		end
		point2(ctx, limb, "Tip", cf * CFrame.Angles(math.rad(20), 0, 0), 0.1, 0.2, 0.06, c.blade, METAL)
		if w.p.gem then
			P(limb, "Gem", V(0.13, 0.13, 0.13), head * CFrame.new(0.1, 0, 0), c.glow, NEON, "ball")
		end
		ctx.trail(limb, first, cf, head)
		ctx.focus(first)
	end
end
-- shuriken: a four-pointed star between the fingers, a pouch of them at the hip
local function star(ctx, limb, at: CFrame, s: number, w)
	local P, c = ctx.piece, ctx.colors
	local hub = disc(ctx, limb, "Hub", at, 0.34 * s, 0.06, c.blade, METAL, "x")
	for k = 0, 3 do
		point2(ctx, limb, "Point" .. k, at * CFrame.Angles(k * R90 + math.rad(45), 0, 0) * CFrame.new(0, 0, -0.1 * s), 0.22 * s, 0.42 * s, 0.05, c.blade, METAL)
	end
	disc(ctx, limb, "Hole", at, 0.12 * s, 0.07, darker(c.grip, 0.5), METAL, "x")
	if ctx.edge then
		hoop(ctx, limb, "Ring", at, 0.2 * s, 0.03, 8, c.glow, NEON)
	end
	return hub
end
BUILD.shuriken = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local s = if w.p.big then 1.7 else 1
	local at = HAND * CFrame.new(0.05, -0.3, -0.38)
	local hub = star(ctx, ctx.right, at, s, w)
	if w.p.gem then
		P(ctx.right, "Gem", V(0.14, 0.14, 0.14), at * CFrame.new(-0.05, 0, 0), c.glow, NEON, "ball")
	end
	if ctx.torso then
		local pouch = CFrame.new(0.55, -0.82, -0.56)
		P(ctx.torso, "Pouch", V(0.46, 0.4, 0.2), pouch, c.grip, LEATHER)
		P(ctx.torso, "Flap", V(0.48, 0.14, 0.22), pouch * CFrame.new(0, 0.18, 0), darker(c.grip, 0.3), LEATHER)
		for k = 0, 1 do
			disc(ctx, ctx.torso, "Spare" .. k, pouch * CFrame.new(-0.1 + k * 0.2, 0.28, 0.02), 0.22, 0.04, c.blade, METAL, "z")
		end
	end
	ctx.trail(ctx.right, hub, at * CFrame.new(0, 0.45 * s, 0), at * CFrame.new(0, -0.45 * s, 0))
	ctx.focus(hub)
end
-- blade tonfas: a baton along each forearm, held by its side handle, a blade down its outer edge
BUILD.tonfa = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	for _, limb in { ctx.right, ctx.left } do
		local out = if limb == ctx.right then 1 else -1
		local body = CFrame.new(out * 0.64, -0.5, -0.05)
		local baton = P(limb, "Baton", V(0.2, 2, 0.24), body, c.grip, WOOD)
		P(limb, "Handle", V(0.42, 0.16, 0.16), CFrame.new(out * 0.38, -1.15, -0.05), c.grip, LEATHER)
		P(limb, "Knob", V(0.24, 0.24, 0.24), body * CFrame.new(0, -1.05, 0), c.trim, METAL, "ball")
		local bl = P(limb, "Blade", V(0.2, 1.75, 0.06), body * CFrame.new(out * 0.18, 0.08, 0), c.blade, METAL)
		spike(ctx, limb, "Tip", body * CFrame.new(out * 0.18, 0.95, 0), 0.06, 0.4, 0.2, c.blade, METAL)
		P(limb, "Edge", V(0.05, 1.6, 0.07), body * CFrame.new(out * 0.29, 0.08, 0), c.glow, NEON)
		for _, y in { -0.5, 0.5 } do
			P(limb, "Band" .. y, V(0.24, 0.1, 0.28), body * CFrame.new(0, y, 0), c.trim, METAL)
		end
		if w.p.gem then
			P(limb, "Gem", V(0.14, 0.14, 0.14), body * CFrame.new(0, 0, -0.14), c.glow, NEON, "ball")
		end
		ctx.trail(limb, bl, body * CFrame.new(out * 0.3, 1, 0), body * CFrame.new(out * 0.3, -0.8, 0))
		ctx.focus(baton)
	end
end

-- ranger: the recurve bow, its tips curling forward away from the string
BUILD.recurve = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local len = w.p.len or 3.8
	local limb = ctx.left
	local grip = BOW
	P(limb, "Grip", V(0.18, 0.5, 0.22), grip, c.grip, LEATHER)
	P(limb, "Shelf", V(0.2, 0.06, 0.26), grip * CFrame.new(0, 0.28, 0), c.trim, METAL)
	local tips = {}
	for _, dir in { 1, -1 } do
		local cf = grip * CFrame.new(0, dir * 0.25, 0)
		local seg = (len / 2 - 0.45) / 3
		for k = 1, 3 do
			cf = cf * CFrame.Angles(math.rad(dir * 13), 0, 0)
			P(limb, "Limb" .. dir .. k, V(0.12, seg + 0.04, 0.17 - k * 0.02), cf * CFrame.new(0, dir * seg / 2, 0), c.blade, WOOD)
			cf = cf * CFrame.new(0, dir * seg, 0)
		end
		-- the recurve: the last part bends hard the other way
		cf = cf * CFrame.Angles(math.rad(-dir * 48), 0, 0)
		P(limb, "Curl" .. dir, V(0.11, 0.42, 0.12), cf * CFrame.new(0, dir * 0.2, 0), c.trim, METAL)
		if ctx.edge then
			P(limb, "CurlGlow" .. dir, V(0.12, 0.34, 0.04), cf * CFrame.new(0, dir * 0.2, -0.06), c.glow, NEON)
		end
		tips[dir] = cf * CFrame.new(0, dir * 0.38, 0)
	end
	local a, b = (tips[1] * CFrame.new(0, 0, 0.03)).Position, (tips[-1] * CFrame.new(0, 0, 0.03)).Position
	local string = line(ctx, limb, "String", a, b, 0.03, c.glow, NEON)
	if w.p.gem then
		P(limb, "Gem", V(0.16, 0.16, 0.16), grip * CFrame.new(-0.1, 0, 0), c.glow, NEON, "ball")
	end
	quiver(ctx, w, 3)
	ctx.trail(limb, string, tips[1], tips[-1])
	ctx.focus(string)
end
-- the compound bow: a metal riser, short limbs, cams at their ends, cables, a sight
BUILD.compound = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local limb = ctx.left
	local s = (w.p.len or 3.6) / 3.6
	local grip = BOW
	local riser = P(limb, "Riser", V(0.16, 1.7 * s, 0.24), grip * CFrame.new(0, 0, -0.04), c.blade, METAL)
	P(limb, "Grip", V(0.2, 0.42, 0.26), grip * CFrame.new(0, -0.05, 0.04), c.grip, LEATHER)
	local cams = {}
	for _, dir in { 1, -1 } do
		local cf = grip * CFrame.new(0, dir * 0.82 * s, -0.04) * CFrame.Angles(math.rad(dir * 32), 0, 0)
		for side = -1, 1, 2 do
			P(limb, "Limb" .. dir .. side, V(0.05, 0.95 * s, 0.14), cf * CFrame.new(side * 0.05, dir * 0.45 * s, 0), darker(c.blade, 0.4), METAL)
		end
		local camAt = cf * CFrame.new(0, dir * 0.95 * s, 0)
		disc(ctx, limb, "Cam" .. dir, camAt, 0.34, 0.1, c.trim, METAL, "x")
		cams[dir] = camAt
	end
	local a, b = (cams[1] * CFrame.new(0, 0, 0.16)).Position, (cams[-1] * CFrame.new(0, 0, 0.16)).Position
	line(ctx, limb, "String", a, b, 0.03, c.glow, NEON)
	local a2, b2 = (cams[1] * CFrame.new(0.04, 0, -0.1)).Position, (cams[-1] * CFrame.new(0.04, 0, -0.1)).Position
	line(ctx, limb, "Cable", a2, b2, 0.025, darker(c.trim, 0.3), METAL)
	P(limb, "Sight", V(0.06, 0.26, 0.3), grip * CFrame.new(-0.12, 0.34, -0.12), c.trim, METAL)
	P(limb, "SightPin", V(0.05, 0.05, 0.05), grip * CFrame.new(-0.12, 0.34, -0.28), c.glow, NEON, "ball")
	rod(ctx, limb, "Stabilizer", grip * CFrame.new(0, -0.32, -0.55), 0.8, 0.09, c.trim, METAL)
	if w.p.gem then
		P(limb, "Gem", V(0.16, 0.16, 0.16), grip * CFrame.new(-0.1, -0.35, -0.04), c.glow, NEON, "ball")
	end
	quiver(ctx, w, 4)
	ctx.trail(limb, riser, cams[1], cams[-1])
	ctx.focus(riser)
end
-- paired crossbows: a little crossbow in each hand
local function smallCrossbow(ctx, limb, s: number, w)
	local P, c = ctx.piece, ctx.colors
	local at = FORWARD * CFrame.new(0, 0.1, -0.25)
	P(limb, "Stock", V(0.18, 0.22, 1.5 * s), at * CFrame.new(0, 0, -0.35 * s), c.grip, WOOD)
	P(limb, "Butt", V(0.2, 0.34, 0.3), at * CFrame.new(0, -0.08, 0.42 * s), c.grip, WOOD)
	local prod = P(limb, "Prod", V(1.7 * s, 0.1, 0.12), at * CFrame.new(0, 0.05, -1 * s), c.blade, METAL)
	for _, side in { -1, 1 } do
		P(limb, "ProdTip" .. side, V(0.12, 0.16, 0.14), at * CFrame.new(side * 0.85 * s, 0.05, -0.96 * s), c.trim, METAL)
		line(ctx, limb, "String" .. side, (at * CFrame.new(side * 0.85 * s, 0.07, -0.92 * s)).Position, (at * CFrame.new(0, 0.07, -0.55 * s)).Position, 0.025, c.glow, NEON)
	end
	P(limb, "Bolt", V(0.05, 0.05, 1.1 * s), at * CFrame.new(0, 0.15, -0.75 * s), c.trim, METAL)
	point2(ctx, limb, "BoltHead", at * CFrame.new(0, 0.15, -1.3 * s), 0.12, 0.16, 0.04, c.glow, NEON)
	if w.p.gem then
		P(limb, "Gem", V(0.14, 0.14, 0.14), at * CFrame.new(0.11, 0, -0.3), c.glow, NEON, "ball")
	end
	ctx.trail(limb, prod, at * CFrame.new(0.85 * s, 0.05, -1 * s), at * CFrame.new(-0.85 * s, 0.05, -1 * s))
	ctx.focus(prod)
end
BUILD.handbows = function(ctx, w)
	smallCrossbow(ctx, ctx.right, 0.78, w)
	smallCrossbow(ctx, ctx.left, 0.78, w)
end
-- the sling: two cords from the fist, a pouch with a stone swinging under it; a bag of stones
BUILD.sling = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local limb = ctx.right
	local hand = HAND * CFrame.new(0, -0.05, -0.12)
	local pouchAt = HAND * CFrame.new(0, -1.55, -0.4)
	disc(ctx, limb, "Loop", hand, 0.24, 0.05, c.trim, METAL, "x")
	for _, side in { -1, 1 } do
		line(ctx, limb, "Cord" .. side, (hand * CFrame.new(0, 0, side * 0.05)).Position, (pouchAt * CFrame.new(0, 0.1, side * 0.22)).Position, 0.04, c.grip, FABRIC)
	end
	local pouch = P(limb, "Pouch", V(0.14, 0.22, 0.48), pouchAt, c.grip, LEATHER)
	local stone = P(limb, "Stone", V(0.32, 0.32, 0.32), pouchAt * CFrame.new(0, 0.1, 0), if w.p.gem then c.glow else c.blade, if w.p.gem then NEON else SLATE, "ball")
	if ctx.edge then
		P(limb, "StoneGlow", V(0.42, 0.42, 0.42), pouchAt * CFrame.new(0, 0.1, 0), c.glow, NEON, "ball").Transparency = 0.6
	end
	if ctx.torso then
		local bag = CFrame.new(0.58, -0.85, -0.5)
		P(ctx.torso, "Bag", V(0.42, 0.46, 0.3), bag, darker(c.grip, 0.1), LEATHER)
		for k = 0, 2 do
			P(ctx.torso, "Spare" .. k, V(0.16, 0.16, 0.16), bag * CFrame.new(-0.12 + k * 0.12, 0.26, 0), c.blade, SLATE, "ball")
		end
	end
	ctx.trail(limb, pouch, pouchAt * CFrame.new(0, 0, -0.3), pouchAt * CFrame.new(0, 0, 0.3))
	ctx.focus(stone)
end
-- the boomerang: a bent flat blade held by one wing, edged and polished
BUILD.boomerang = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local limb = ctx.right
	local at = HAND * CFrame.new(0, -0.2, -0.35)
	local wings = {}
	for k, a in { 52, -52 } do
		local cf = at * CFrame.Angles(math.rad(a), 0, 0)
		table.insert(wings, P(limb, "Wing" .. k, V(0.08, 0.28, 1.15), cf * CFrame.new(0, 0, -0.55), c.blade, if c.blade.R > 0.6 and c.blade.G > 0.6 and c.blade.B > 0.6 then METAL else WOOD))
		disc(ctx, limb, "WingEnd" .. k, cf * CFrame.new(0, 0, -1.12), 0.28, 0.08, c.blade, WOOD, "x")
		P(limb, "WingEdge" .. k, V(0.09, 0.05, 1), cf * CFrame.new(0, -0.14, -0.6), c.glow, NEON)
	end
	disc(ctx, limb, "Elbow", at, 0.34, 0.09, c.trim, METAL, "x")
	if w.p.gem then
		P(limb, "Gem", V(0.16, 0.16, 0.16), at * CFrame.new(-0.06, 0, 0), c.glow, NEON, "ball")
	end
	ctx.trail(limb, wings[1], at * CFrame.Angles(math.rad(52), 0, 0) * CFrame.new(0, 0, -1.1), at * CFrame.Angles(math.rad(-52), 0, 0) * CFrame.new(0, 0, -1.1))
	ctx.focus(wings[1])
end
-- throwing axes: a hatchet in the hand, two more on the belt
BUILD.throwingaxes = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	BUILD.axe(ctx, { p = { len = 1.9, gem = w.p.gem } }, ctx.right, UPRIGHT)
	if ctx.torso then
		for k, x in { -0.5, 0.5 } do
			local hang = CFrame.new(x, -0.75, -0.56) * CFrame.Angles(0, 0, math.rad(x * 30))
			P(ctx.torso, "SpareHaft" .. k, V(0.1, 0.85, 0.1), hang, c.grip, WOOD)
			P(ctx.torso, "SpareBit" .. k, V(0.36, 0.3, 0.06), hang * CFrame.new(x * 0.25, 0.32, 0), c.blade, METAL)
			if ctx.edge then
				P(ctx.torso, "SpareEdge" .. k, V(0.05, 0.3, 0.07), hang * CFrame.new(x * 0.44, 0.32, 0), c.glow, NEON)
			end
		end
	end
end
-- the blowgun: a long tube held forward, bands along it, darts in a case at the hip
BUILD.blowgun = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local limb = ctx.right
	local len = w.p.len or 3.2
	local at = FORWARD * CFrame.new(0, 0.05, 0)
	local tube = rod(ctx, limb, "Tube", at * CFrame.new(0, 0, -len / 2 + 0.55), len, 0.15, c.blade, WOOD)
	disc(ctx, limb, "Mouth", at * CFrame.new(0, 0, 0.6), 0.22, 0.12, c.trim, METAL)
	disc(ctx, limb, "Muzzle", at * CFrame.new(0, 0, -len + 0.55), 0.2, 0.1, c.trim, METAL)
	for k = 1, 3 do
		disc(ctx, limb, "Band" .. k, at * CFrame.new(0, 0, 0.55 - len * k / 4), 0.19, 0.07, if ctx.edge then c.glow else c.trim, if ctx.edge then NEON else METAL)
	end
	if w.p.gem then
		P(limb, "Gem", V(0.14, 0.14, 0.14), at * CFrame.new(0, 0.1, -len / 2 + 0.55), c.glow, NEON, "ball")
	end
	if ctx.torso then
		local case = CFrame.new(-0.55, -0.7, -0.56) * CFrame.Angles(0, 0, math.rad(-15))
		P(ctx.torso, "DartCase", V(0.22, 0.8, 0.22), case, c.grip, LEATHER)
		for k = 0, 2 do
			P(ctx.torso, "Dart" .. k, V(0.04, 0.3, 0.04), case * CFrame.new(-0.06 + k * 0.06, 0.5, 0), c.trim, METAL)
			P(ctx.torso, "Fletch" .. k, V(0.07, 0.08, 0.07), case * CFrame.new(-0.06 + k * 0.06, 0.66, 0), c.glow, if ctx.edge then NEON else FABRIC, "ball")
		end
	end
	ctx.trail(limb, tube, at * CFrame.new(0, 0, -len + 0.4), at * CFrame.new(0, 0, -0.2))
	ctx.focus(tube)
end
-- bolas: three weights on three cords knotted in the fist
BUILD.bolas = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local limb = ctx.right
	local knot = HAND * CFrame.new(0, -0.1, -0.12)
	P(limb, "Knot", V(0.2, 0.2, 0.2), knot, c.trim, METAL, "ball")
	local ends = { V(0, -1.15, -0.55), V(0.42, -0.95, 0.12), V(-0.42, -1.05, 0.05) }
	local first
	for k, off in ends do
		local pos = (knot * CFrame.new(off)).Position
		line(ctx, limb, "Cord" .. k, knot.Position, pos, 0.04, c.grip, FABRIC)
		local wgt = P(limb, "Weight" .. k, V(0.34, 0.34, 0.34), CFrame.new(pos), if w.p.gem then c.glow else c.blade, if w.p.gem then NEON else METAL, "ball")
		first = first or wgt
		if ctx.edge and not w.p.gem then
			disc(ctx, limb, "WeightBand" .. k, CFrame.new(pos), 0.36, 0.05, c.glow, NEON, "y")
		end
	end
	ctx.trail(limb, first, knot * CFrame.new(ends[1]), knot * CFrame.new(ends[2]))
	ctx.focus(first)
end

-- mage: the spellblade, a straight sword with burning runes down the blade
BUILD.spellblade = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local len = w.p.len or 2.8
	blade(ctx, ctx.right, FORWARD, len, 0.28, { guard = 0.9, wrap = 2, fuller = true, gem = w.p.gem })
	for k = 1, 4 do
		P(ctx.right, "Sigil" .. k, V(0.11, 0.12, 0.1), FORWARD * CFrame.new(0, if k % 2 == 0 then 0.05 else -0.05, -0.45 - k * len * 0.17) * CFrame.Angles(0, 0, math.rad(45)), c.glow, NEON)
	end
	disc(ctx, ctx.right, "SigilRing", FORWARD * CFrame.new(0, 0, -0.36), 0.75, 0.025, c.glow, NEON).Transparency = 0.4
end
-- twin orbs: a sphere floating under each hand, ringed
BUILD.twinorbs = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local s = w.p.size or 0.6
	for _, limb in { ctx.right, ctx.left } do
		local at = HAND * CFrame.new(0, -0.55, -0.45)
		local orb = P(limb, "Orb", V(s, s, s), at, c.glow, NEON, "ball")
		orb.Transparency = 0.1
		P(limb, "Shell", V(s * 1.2, s * 1.2, s * 1.2), at, c.blade, GLASS, "ball").Transparency = 0.6
		hoop(ctx, limb, "Halo", at * CFrame.Angles(0, 0, math.rad(65)), s * 0.85, 0.04, 10, c.trim, METAL)
		if w.p.rings then
			hoop(ctx, limb, "Orbit", at * CFrame.Angles(math.rad(40), math.rad(30), 0), s * 1.05, 0.035, 12, c.glow, NEON)
		end
		orbTrail(ctx, limb, orb, at, s * 0.6)
	end
end
-- the prism: a three-sided crystal floating over a small plinth, rays fanning out of it
BUILD.prism = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local limb = ctx.right
	local s = w.p.size or 0.8
	local at = HAND * CFrame.new(0, -0.75, -0.6)
	local base = at * CFrame.new(0, -0.5 * s, 0)
	spike(ctx, limb, "Crystal", base, 0.75 * s, 1.1 * s, 0.6 * s, c.blade, GLASS)
	local core = P(limb, "Core", V(0.26 * s, 0.26 * s, 0.26 * s), at * CFrame.new(0, -0.1 * s, 0), c.glow, NEON, "ball")
	disc(ctx, limb, "Plinth", base * CFrame.new(0, -0.08, 0), 0.7 * s, 0.08, c.trim, METAL, "y")
	for k = -1, 1 do
		local ray = P(limb, "SigilRay" .. k, V(0.04, 0.04, 0.8 * s), at * CFrame.new(0, -0.1 * s, 0) * CFrame.Angles(math.rad(-10 + k * 14), math.rad(k * 10), 0) * CFrame.new(0, 0, -0.65 * s), c.glow:Lerp(c.trim, 0.3 + k * 0.25), NEON)
		ray.Transparency = 0.25
	end
	if w.p.rings then
		hoop(ctx, limb, "Orbit", at * CFrame.Angles(0, 0, R90), 0.75 * s, 0.04, 12, c.trim, METAL)
	end
	orbTrail(ctx, limb, core, at, 0.5 * s)
end
-- the hourglass: two glass bulbs in a frame of three posts, glowing sand inside
BUILD.hourglass = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local limb = ctx.right
	local s = w.p.size or 0.85
	local at = HAND * CFrame.new(0, -0.85, -0.5)
	for _, y in { -1, 1 } do
		disc(ctx, limb, "Plate" .. y, at * CFrame.new(0, y * 0.62 * s, 0), 0.72 * s, 0.1, c.trim, METAL, "y")
		P(limb, "Bulb" .. y, V(0.5 * s, 0.5 * s, 0.5 * s), at * CFrame.new(0, y * 0.3 * s, 0), c.blade, GLASS, "ball").Transparency = 0.45
	end
	rod(ctx, limb, "Neck", at, 0.2 * s, 0.1 * s, c.blade, GLASS, "y").Transparency = 0.3
	for k = 0, 2 do
		local a = k / 3 * math.pi * 2
		rod(ctx, limb, "Post" .. k, at * CFrame.new(math.cos(a) * 0.3 * s, 0, math.sin(a) * 0.3 * s), 1.2 * s, 0.06, c.trim, METAL, "y")
	end
	local sand = P(limb, "CoreSand", V(0.34 * s, 0.34 * s, 0.34 * s), at * CFrame.new(0, -0.34 * s, 0), c.glow, NEON, "ball")
	P(limb, "CoreGrain", V(0.18 * s, 0.18 * s, 0.18 * s), at * CFrame.new(0, 0.24 * s, 0), c.glow, NEON, "ball")
	P(limb, "CoreStream", V(0.03, 0.5 * s, 0.03), at, c.glow, NEON)
	if w.p.gem then
		P(limb, "Gem", V(0.16, 0.16, 0.16), at * CFrame.new(0, 0.72 * s, 0), c.glow, NEON, "ball")
	end
	P(limb, "Hook", V(0.05, 0.35, 0.05), at * CFrame.new(0, 0.62 * s + 0.2, 0), c.trim, METAL)
	orbTrail(ctx, limb, sand, at, 0.6 * s)
end
-- the rune quill: a long feather pen, its nib burning, runes hanging in the air ahead of it
BUILD.quill = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local limb = ctx.right
	local len = w.p.len or 2
	local at = FORWARD * CFrame.new(0, 0, 0.1)
	local stem = rod(ctx, limb, "Stem", at * CFrame.new(0, 0, len * 0.05), len, 0.07, c.trim, METAL)
	P(limb, "Vane", V(0.03, 0.34, len * 0.62), at * CFrame.new(0, 0.18, len * 0.22), c.blade, FABRIC)
	P(limb, "VaneLow", V(0.03, 0.18, len * 0.5), at * CFrame.new(0, -0.1, len * 0.26), darker(c.blade, 0.1), FABRIC)
	P(limb, "VaneTip", V(0.03, 0.34, 0.3), at * CFrame.new(0, 0.18, len * 0.53 + 0.15) * CFrame.Angles(0, math.pi, 0), c.blade, FABRIC, "wedge")
	P(limb, "Ferrule", V(0.1, 0.1, 0.22), at * CFrame.new(0, 0, -len * 0.42), c.trim, METAL)
	point2(ctx, limb, "SigilNib", at * CFrame.new(0, 0, -len * 0.5), 0.1, 0.28, 0.05, c.glow, NEON)
	for k = 1, 3 do
		P(limb, "SigilGlyph" .. k, V(0.04, 0.16, 0.16), at * CFrame.new(0, 0.1 * (k - 2), -len * 0.5 - 0.3 - k * 0.22) * CFrame.Angles(math.rad(k * 30), 0, 0), c.glow, NEON).Transparency = 0.2
	end
	if w.p.gem then
		P(limb, "Gem", V(0.14, 0.14, 0.14), at * CFrame.new(0, 0, -len * 0.3), c.glow, NEON, "ball")
	end
	ctx.trail(limb, stem, at * CFrame.new(0, 0, -len * 0.6), at * CFrame.new(0, 0, -len * 0.2))
	ctx.focus(stem)
end
-- the rune gauntlet: one gauntlet, runes burning on the sleeve, a spell circle before the palm
BUILD.runegauntlet = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	fist(ctx, ctx.right, w, false)
	local big = if w.p.big then 1.2 else 1
	for k = 0, 3 do
		local a = k / 4 * math.pi * 2 + math.rad(45)
		P(ctx.right, "SigilRune" .. k, V(0.16, 0.22, 0.06), CFrame.new(0, -0.5, 0) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -0.61 * big), c.glow, NEON)
	end
	local circle = disc(ctx, ctx.right, "SigilCircle", HAND * CFrame.new(0, -0.3, -0.8), 1 * big, 0.03, c.glow, NEON)
	circle.Transparency = 0.35
	hoop(ctx, ctx.right, "SigilInner", HAND * CFrame.new(0, -0.3, -0.81) * CFrame.Angles(0, R90, 0), 0.32 * big, 0.03, 8, c.trim, NEON)
	if w.p.gem then
		P(ctx.right, "Gem", V(0.16, 0.16, 0.16), HAND * CFrame.new(0, -0.3, -0.82), c.glow, NEON, "ball")
	end
end
-- runestones: five carved stones circling the wrist like slow moons
BUILD.runestones = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local limb = ctx.right
	local center = HAND * CFrame.new(0, -0.45, -0.15) * CFrame.Angles(math.rad(14), 0, math.rad(-10))
	local first
	local n = 5
	for k = 0, n - 1 do
		local a = k / n * math.pi * 2
		local at = center * CFrame.Angles(0, a, 0) * CFrame.new(0, math.sin(a * 2) * 0.1, -0.95)
		local st = P(limb, "Stone" .. k, V(0.2, 0.32, 0.26), at * CFrame.Angles(0.3, a, 0.2), c.blade, SLATE)
		first = first or st
		P(limb, "SigilRune" .. k, V(0.21, 0.16, 0.08), at * CFrame.Angles(0.3, a, 0.2), c.glow, NEON)
	end
	local ring = hoop(ctx, limb, "Orbit", center * CFrame.Angles(0, 0, R90), 0.95, 0.025, 16, c.glow, NEON)
	for _, p in ring do
		p.Transparency = 0.6
	end
	if w.p.gem then
		P(limb, "Core", V(0.24, 0.24, 0.24), center, c.glow, NEON, "ball")
	end
	ctx.trail(limb, first, center * CFrame.new(0, 0, -0.95), center * CFrame.new(0, 0, 0.95))
	ctx.focus(first)
end

-- healer: the lotus staff, a carved lotus opening on top, leaves under it
BUILD.lotus = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local limb = ctx.right
	local top = shaft(ctx, limb, w.p.len or 5, 1.2)
	local cup = top * CFrame.new(0, 0.18, 0)
	disc(ctx, limb, "Calyx", cup, 0.36, 0.14, c.blade, WOOD, "y")
	local first
	for k = 0, 7 do
		local a = k / 8 * math.pi * 2
		local p = P(limb, "Petal" .. k, V(0.05, 0.46, 0.26), cup * CFrame.Angles(0, a, 0) * CFrame.new(0, 0.18, -0.2) * CFrame.Angles(math.rad(-34), 0, 0), c.trim, Enum.Material.SmoothPlastic)
		first = first or p
	end
	for k = 0, 5 do
		local a = (k + 0.5) / 6 * math.pi * 2
		P(limb, "Inner" .. k, V(0.05, 0.34, 0.18), cup * CFrame.Angles(0, a, 0) * CFrame.new(0, 0.2, -0.1) * CFrame.Angles(math.rad(-16), 0, 0), c.trim:Lerp(Color3.new(1, 1, 1), 0.35), Enum.Material.SmoothPlastic)
	end
	local core = P(limb, "Core", V(0.22, 0.22, 0.22), cup * CFrame.new(0, 0.22, 0), c.glow, NEON, "ball")
	for _, s in { -1, 1 } do
		P(limb, "Leaf" .. s, V(0.04, 0.12, 0.5), top * CFrame.new(0, -0.35, s * 0.25) * CFrame.Angles(math.rad(s * 30), 0, 0), c.blade, Enum.Material.Grass)
	end
	if w.p.gem then
		P(limb, "Gem", V(0.16, 0.16, 0.16), top * CFrame.new(0, -0.1, -0.12), c.glow, NEON, "ball")
	end
	ctx.trail(limb, first, cup * CFrame.new(0, 0.6, 0), top * CFrame.new(0, -0.3, 0))
	ctx.focus(core)
end
-- the sun disc: a polished round face on a short handle, rays around it, a light at its heart
BUILD.sundisc = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local limb = ctx.right
	local s = w.p.size or 1.2
	rod(ctx, limb, "Handle", RAISED * CFrame.new(0, 0.2, 0), 0.9, 0.14, c.grip, LEATHER, "y")
	P(limb, "Pommel", V(0.2, 0.2, 0.2), RAISED * CFrame.new(0, -0.28, 0), c.trim, METAL, "ball")
	local head = CFrame.new((RAISED * CFrame.new(0, 0.7 + s * 0.5, 0)).Position)
	local face = disc(ctx, limb, "Face", head, s, 0.1, c.blade, METAL)
	disc(ctx, limb, "Rim", head * CFrame.new(0, 0, 0.02), s + 0.1, 0.08, c.trim, METAL)
	disc(ctx, limb, "Sun", head * CFrame.new(0, 0, -0.06), s * 0.42, 0.04, c.glow, NEON)
	local n = if w.p.rays then 12 else 8
	for k = 0, n - 1 do
		local a = k / n * math.pi * 2
		P(limb, "Ray" .. k, V(0.07, if k % 2 == 0 then 0.32 else 0.2, 0.05), head * CFrame.Angles(0, 0, a) * CFrame.new(0, s / 2 + 0.16, 0), if w.p.rays then c.glow else c.trim, if w.p.rays then NEON else METAL)
	end
	if w.p.gem then
		P(limb, "Gem", V(0.16, 0.16, 0.16), head * CFrame.new(0, 0, -0.1), c.glow, NEON, "ball")
	end
	orbTrail(ctx, limb, face, head, s * 0.5)
end
-- mending beads: a loop of beads hanging from the fist, a big bead and a tassel at the bottom,
-- a few turns of them around the wrist
BUILD.beads = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local limb = ctx.right
	local center = HAND * CFrame.new(0, -0.78, -0.25)
	local n = 16
	local r = 0.6
	local first
	for k = 0, n - 1 do
		local a = k / n * math.pi * 2
		local pos = center * CFrame.new(0, math.cos(a) * r, math.sin(a) * r * 0.55)
		local b = P(limb, "Bead" .. k, V(0.15, 0.15, 0.15), pos, if w.p.gem and k % 4 == 0 then c.glow else c.blade, if w.p.gem and k % 4 == 0 then NEON else Enum.Material.SmoothPlastic, "ball")
		first = first or b
	end
	local bottom = center * CFrame.new(0, -r - 0.14, 0)
	local big = P(limb, "Orb", V(0.3, 0.3, 0.3), bottom, c.glow, NEON, "ball")
	P(limb, "Tassel", V(0.08, 0.45, 0.08), bottom * CFrame.new(0, -0.35, 0), c.trim, FABRIC)
	P(limb, "TasselEnd", V(0.16, 0.12, 0.16), bottom * CFrame.new(0, -0.6, 0), c.trim, FABRIC)
	for k = 0, 9 do
		local a = k / 10 * math.pi * 2
		P(limb, "Wrist" .. k, V(0.13, 0.13, 0.13), CFrame.new(math.cos(a) * 0.58, -0.62 + math.sin(a * 3) * 0.03, math.sin(a) * 0.58), c.blade, Enum.Material.SmoothPlastic, "ball")
	end
	ctx.trail(limb, first, center * CFrame.new(0, r, 0), bottom)
	ctx.focus(big)
end
-- the light vessel: a lidded bowl held out, light spilling from under its lid
BUILD.vessel = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local limb = ctx.right
	local s = if w.p.big then 1.2 else 1
	local at = HAND * CFrame.new(0, -0.78, -0.42)
	disc(ctx, limb, "Foot", at * CFrame.new(0, -0.3 * s, 0), 0.42 * s, 0.1, c.trim, METAL, "y")
	local body = rod(ctx, limb, "Body", at * CFrame.new(0, -0.12 * s, 0), 0.3 * s, 0.78 * s, c.blade, METAL, "y")
	rod(ctx, limb, "Shoulder", at * CFrame.new(0, 0.08 * s, 0), 0.12 * s, 0.66 * s, c.blade, METAL, "y")
	disc(ctx, limb, "Band", at * CFrame.new(0, -0.1 * s, 0), 0.82 * s, 0.06, c.trim, METAL, "y")
	local light = disc(ctx, limb, "Core", at * CFrame.new(0, 0.17 * s, 0), 0.6 * s, 0.06, c.glow, NEON, "y")
	disc(ctx, limb, "Lid", at * CFrame.new(0, 0.26 * s, 0), 0.7 * s, 0.08, c.trim, METAL, "y")
	P(limb, "Knob", V(0.16, 0.16, 0.16) * s, at * CFrame.new(0, 0.36 * s, 0), c.trim, METAL, "ball")
	for _, side in { -1, 1 } do
		hoop(ctx, limb, "Handle" .. side, at * CFrame.new(side * 0.42 * s, -0.08 * s, 0) * CFrame.Angles(0, R90, 0) * CFrame.Angles(0, 0, 0), 0.12 * s, 0.04, 4, c.trim, METAL, 0, 180)
	end
	local glow = P(limb, "CoreGlow", V(0.7 * s, 0.7 * s, 0.7 * s), at * CFrame.new(0, 0.2 * s, 0), c.glow, NEON, "ball")
	glow.Transparency = 0.82
	if w.p.gem then
		P(limb, "Gem", V(0.14, 0.14, 0.14), at * CFrame.new(0, -0.1 * s, -0.42 * s), c.glow, NEON, "ball")
	end
	orbTrail(ctx, limb, body, at, 0.4 * s)
	ctx.focus(light)
end
-- the dew wand: a short rod topped with a pierced ball that scatters drops of light
BUILD.dewwand = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local limb = ctx.right
	local len = w.p.len or 1.8
	local at = RAISED
	rod(ctx, limb, "Shaft", at * CFrame.new(0, len / 2 - 0.5, 0), len, 0.12, c.grip, METAL, "y")
	disc(ctx, limb, "Wrap", at * CFrame.new(0, -0.25, 0), 0.17, 0.35, darker(c.grip, 0.3), LEATHER, "y")
	local top = at * CFrame.new(0, len - 0.4, 0)
	disc(ctx, limb, "Collar", top, 0.2, 0.08, c.trim, METAL, "y")
	local ball = P(limb, "Ball", V(0.46, 0.46, 0.46), top * CFrame.new(0, 0.26, 0), c.blade, METAL, "ball")
	for k = 0, 7 do
		local a = k / 8 * math.pi * 2
		P(limb, "Vent" .. k, V(0.07, 0.07, 0.07), top * CFrame.new(0, 0.26 + (if k % 2 == 0 then 0.08 else -0.06), 0) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -0.22), c.glow, NEON, "ball")
	end
	for k = 1, 3 do
		P(limb, "SigilDrop" .. k, V(0.08, 0.12, 0.08), top * CFrame.new((k - 2) * 0.16, 0.1 - k * 0.22, -0.3), c.glow, NEON, "ball").Transparency = 0.25
	end
	if w.p.gem then
		P(limb, "Gem", V(0.14, 0.14, 0.14), top * CFrame.new(0, 0.55, 0), c.glow, NEON, "ball")
	end
	orbTrail(ctx, limb, ball, top * CFrame.new(0, 0.26, 0), 0.3)
end
-- the healing harp: a lyre's frame held up, shining strings between its arms
BUILD.harp = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local limb = ctx.right
	local s = w.p.size or 1
	local at = HAND * CFrame.new(0, -0.5, -0.5)
	local base = P(limb, "Base", V(0.18, 0.2, 0.8 * s), at * CFrame.new(0, -0.45 * s, 0), c.blade, WOOD)
	local tops = {}
	for _, side in { -1, 1 } do
		local cf = at * CFrame.new(0, -0.45 * s, side * 0.34 * s)
		for k = 1, 3 do
			cf = cf * CFrame.Angles(math.rad(side * (if k == 3 then -28 else 14)), 0, 0)
			P(limb, "Arm" .. side .. k, V(0.12, 0.42 * s, 0.14), cf * CFrame.new(0, 0.21 * s, 0), c.blade, WOOD)
			cf = cf * CFrame.new(0, 0.42 * s, 0)
		end
		P(limb, "Scroll" .. side, V(0.16, 0.16, 0.16), cf, c.trim, METAL, "ball")
		tops[side] = cf
	end
	local yTop = 0.55 * s
	P(limb, "Yoke", V(0.12, 0.1, 0.98 * s), at * CFrame.new(0, yTop, 0), c.trim, METAL)
	for k = -2, 2 do
		P(limb, "String" .. k, V(0.02, yTop + 0.38 * s, 0.02), at * CFrame.new(0, (yTop - 0.38 * s) / 2 - 0.04, k * 0.12 * s), c.glow, NEON)
	end
	if w.p.gem then
		P(limb, "Gem", V(0.16, 0.16, 0.16), at * CFrame.new(-0.08, -0.45 * s, 0), c.glow, NEON, "ball")
	end
	P(limb, "Grip", V(0.18, 0.4, 0.18), at * CFrame.new(0, -0.72 * s, 0), c.grip, LEATHER)
	ctx.trail(limb, base, tops[1], tops[-1])
	ctx.focus(base)
end
-- the feather fan: long feathers spread from a handle
BUILD.featherfan = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local limb = ctx.right
	local r = 1.0 * (w.p.size or 1.2)
	local pivot = HAND * CFrame.new(0, 0.05, -0.18) * CFrame.Angles(math.rad(-18), 0, 0)
	rod(ctx, limb, "Handle", pivot * CFrame.new(0, 0, 0.35), 0.7, 0.14, c.grip, WOOD)
	P(limb, "Pommel", V(0.18, 0.18, 0.18), pivot * CFrame.new(0, 0, 0.72), c.trim, METAL, "ball")
	local spread, n = 55, 7
	local first
	for k = 0, n - 1 do
		local a = math.rad(-spread + 2 * spread * k / (n - 1))
		local len = r * (if k == 0 or k == n - 1 then 0.85 else 1)
		local cf = pivot * CFrame.Angles(a, 0, 0)
		P(limb, "Quill" .. k, V(0.03, 0.03, len), cf * CFrame.new(0, 0, -len / 2), c.trim, METAL)
		local f = P(limb, "Feather" .. k, V(0.025, 0.22, len * 0.7), cf * CFrame.new(0, 0, -len * 0.6), c.blade, FABRIC)
		first = first or f
		P(limb, "FeatherTip" .. k, V(0.025, 0.22, 0.2), cf * CFrame.new(0, 0, -len * 0.95 - 0.1), c.blade, FABRIC, "wedge")
		if ctx.edge and k % 2 == 1 then
			P(limb, "Eye" .. k, V(0.03, 0.1, 0.1), cf * CFrame.new(0, 0, -len * 0.8), c.glow, NEON, "ball")
		end
	end
	disc(ctx, limb, "Collar", pivot, 0.3, 0.12, c.trim, METAL)
	if w.p.gem then
		P(limb, "Gem", V(0.15, 0.15, 0.15), pivot * CFrame.new(0.06, 0, 0), c.glow, NEON, "ball")
	end
	ctx.trail(limb, first, pivot * CFrame.Angles(math.rad(spread), 0, 0) * CFrame.new(0, 0, -r), pivot * CFrame.Angles(math.rad(-spread), 0, 0) * CFrame.new(0, 0, -r))
	ctx.focus(first)
end
-- the moon mirror: a round mirror on a long handle, an ornate frame, a crescent on top
BUILD.mirror = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local limb = ctx.right
	local s = w.p.size or 1
	rod(ctx, limb, "Handle", RAISED * CFrame.new(0, 0.15, 0), 1.1, 0.13, c.grip, METAL, "y")
	disc(ctx, limb, "Wrap", RAISED * CFrame.new(0, -0.1, 0), 0.17, 0.4, darker(c.grip, 0.3), LEATHER, "y")
	local head = CFrame.new((RAISED * CFrame.new(0, 0.75 + 0.45 * s, 0)).Position)
	local glass = disc(ctx, limb, "Glass", head, 0.82 * s, 0.06, c.blade:Lerp(Color3.new(1, 1, 1), 0.5), GLASS)
	glass.Transparency = 0.1
	hoop(ctx, limb, "Frame", head * CFrame.Angles(0, R90, 0), 0.46 * s, 0.09, 14, c.trim, METAL)
	local halo = disc(ctx, limb, "Halo", head * CFrame.new(0, 0, -0.04), 0.6 * s, 0.02, c.glow, NEON)
	halo.Transparency = 0.55
	-- a crescent moon on top, and little knots round the frame
	hoop(ctx, limb, "Moon", head * CFrame.new(0, 0.62 * s, 0) * CFrame.Angles(0, R90, 0), 0.16 * s, 0.06, 5, c.glow, NEON, 200, 400)
	for k = 0, 3 do
		local a = k / 4 * math.pi * 2 + math.rad(45)
		P(limb, "Knot" .. k, V(0.11, 0.11, 0.11), head * CFrame.new(math.cos(a) * 0.48 * s, math.sin(a) * 0.48 * s, 0), c.trim, METAL, "ball")
	end
	if w.p.gem then
		P(limb, "Gem", V(0.15, 0.15, 0.15), head * CFrame.new(0, -0.5 * s, -0.04), c.glow, NEON, "ball")
	end
	orbTrail(ctx, limb, glass, head, 0.45 * s)
end
-- the parasol: an open canopy of panels on a long shaft, a crystal at its tip
BUILD.parasol = function(ctx, w)
	local P, c = ctx.piece, ctx.colors
	local limb = ctx.right
	local len = 3.3
	rod(ctx, limb, "Shaft", UPRIGHT * CFrame.new(0, len / 2 - 0.8, 0), len, 0.1, c.grip, WOOD, "y")
	P(limb, "Crook", V(0.12, 0.12, 0.36), UPRIGHT * CFrame.new(0, -0.85, 0.14), c.grip, WOOD)
	local top = UPRIGHT * CFrame.new(0, len - 0.8, 0)
	local R = 1.55
	local n = 8
	local first
	for k = 0, n - 1 do
		local a = k / n * math.pi * 2
		local cf = top * CFrame.Angles(0, a, 0) * CFrame.Angles(math.rad(-24), 0, 0)
		-- a triangle of the canopy: wide at the rim, to a point at the top (two wedges back to back)
		local col = if k % 2 == 0 then c.blade else c.blade:Lerp(c.trim, 0.3)
		point2(ctx, limb, "Canopy" .. k, cf * CFrame.new(0, 0, -R) * CFrame.Angles(0, math.pi, 0) * CFrame.Angles(0, 0, R90), 2 * R * math.sin(math.pi / n) * 1.04, R, 0.05, col, FABRIC)
		local panel = P(limb, "CanopyRim" .. k, V(2 * R * math.sin(math.pi / n) * 1.04, 0.06, 0.08), cf * CFrame.new(0, 0, -R + 0.04), c.trim, FABRIC)
		first = first or panel
		P(limb, "Rib" .. k, V(0.04, 0.05, R), top * CFrame.Angles(0, a + math.pi / n, 0) * CFrame.Angles(math.rad(-24), 0, 0) * CFrame.new(0, -0.03, -R / 2), c.trim, METAL)
		if ctx.edge then
			P(limb, "Tassel" .. k, V(0.06, 0.06, 0.06), top * CFrame.Angles(0, a + math.pi / n, 0) * CFrame.Angles(math.rad(-24), 0, 0) * CFrame.new(0, -0.06, -R), c.glow, NEON, "ball")
		end
	end
	P(limb, "Crystal", V(0.16, 0.36, 0.16), top * CFrame.new(0, 0.2, 0), c.glow, NEON)
	if w.p.gem then
		P(limb, "Gem", V(0.16, 0.16, 0.16), top * CFrame.new(0, -0.08, 0), c.glow, NEON, "ball")
	end
	ctx.trail(limb, first, top * CFrame.new(0, -0.6, -R), top * CFrame.new(0, -0.6, R))
	ctx.focus(first)
end

WeaponModels.FAMILY_LIST = {}
for id in BUILD do
	table.insert(WeaponModels.FAMILY_LIST, id)
end
table.sort(WeaponModels.FAMILY_LIST)
WeaponModels.BUILDERS = BUILD

-- ── effects ────────────────────────────────────────────────────────────────
local function cs(a: Color3, b: Color3): ColorSequence
	return ColorSequence.new(a, b)
end
local function ns(a: number, b: number): NumberSequence
	return NumberSequence.new(a, b)
end
local function emitter(part: BasePart, name: string, o: any): ParticleEmitter
	local pe = Instance.new("ParticleEmitter")
	pe.Name = name
	pe.Texture = o.tex or SPARKLE
	pe.Color = o.color
	pe.LightEmission = o.emission or 1
	pe.LightInfluence = o.influence or 0
	pe.Rate = o.rate
	pe.Lifetime = NumberRange.new(o.life[1], o.life[2])
	pe.Speed = NumberRange.new(o.speed[1], o.speed[2])
	pe.SpreadAngle = Vector2.new(o.spread or 180, o.spread or 180)
	pe.Size = o.size
	pe.Transparency = o.transp or ns(0.15, 1)
	pe.Acceleration = o.accel or Vector3.zero
	pe.Drag = o.drag or 0
	pe.Rotation = NumberRange.new(0, 360)
	pe.RotSpeed = NumberRange.new(-(o.spin or 40), o.spin or 40)
	pe.EmissionDirection = o.dir or Enum.NormalId.Top
	if o.streak then
		pe.Orientation = Enum.ParticleOrientation.VelocityParallel
	end
	pe.Parent = part
	return pe
end

-- what each element throws off: { primary, secondary (★★ and up) }, at stars-scaled size k and
-- rate r. col/deep/light: the element's colours; glow: the weapon's own glow.
local AURA = {
	fire = function(k, r, e)
		return {
			{ tex = FIRE_TEX, color = cs(e.light, e.deep), size = ns(0.3 * k, 0.04), life = { 0.3, 0.6 }, speed = { 0.3, 0.9 }, accel = Vector3.new(0, 3.5, 0), rate = r, spread = 14, transp = ns(0.25, 1) },
			{ color = cs(e.color, e.deep), size = ns(0.13 * k, 0), life = { 0.6, 1.2 }, speed = { 0.6, 1.6 }, accel = Vector3.new(0, 2.5, 0), rate = r * 0.8, spread = 60, drag = 1 },
		}
	end,
	frost = function(k, r, e)
		return {
			{ tex = SMOKE, color = cs(e.light, e.color), size = ns(0.25 * k, 0.6 * k), life = { 1, 1.6 }, speed = { 0.1, 0.4 }, accel = Vector3.new(0, -0.6, 0), rate = r * 0.8, emission = 0.25, transp = ns(0.65, 1) },
			{ color = cs(e.light, e.light), size = ns(0.16 * k, 0), life = { 0.4, 0.8 }, speed = { 0, 0.3 }, rate = r * 0.7 },
		}
	end,
	lightning = function(k, r, e)
		return {
			{ color = cs(e.light, e.color), size = ns(0.14 * k, 0), life = { 0.06, 0.16 }, speed = { 4, 8 }, rate = r * 1.3, streak = true },
			{ color = cs(e.deep, e.light), size = ns(0.3 * k, 0), life = { 0.05, 0.1 }, speed = { 0, 0.2 }, rate = r * 0.6 },
		}
	end,
	venom = function(k, r, e)
		return {
			{ color = cs(e.light, e.color), size = ns(0.14 * k, 0.05), life = { 0.5, 0.9 }, speed = { 0, 0.2 }, accel = Vector3.new(0, -7, 0), rate = r, emission = 0.6, spread = 20, dir = Enum.NormalId.Bottom },
			{ tex = SMOKE, color = cs(e.color, e.deep), size = ns(0.2 * k, 0.5 * k), life = { 0.8, 1.4 }, speed = { 0.1, 0.3 }, accel = Vector3.new(0, 0.5, 0), rate = r * 0.5, emission = 0.3, transp = ns(0.75, 1) },
		}
	end,
	void = function(k, r, e)
		return {
			{ color = cs(e.light, e.color), size = ns(0.2 * k, 0), life = { 0.9, 1.5 }, speed = { 0.2, 0.6 }, accel = Vector3.new(0, 0.6, 0), rate = r, emission = 0.8, spin = 120 },
			{ tex = SMOKE, color = cs(e.color, e.deep), size = ns(0.3 * k, 0.7 * k), life = { 0.8, 1.3 }, speed = { 0, 0.3 }, rate = r * 0.5, emission = 0, transp = ns(0.6, 1) },
		}
	end,
	holy = function(k, r, e)
		return {
			{ color = cs(e.light, e.color), size = ns(0.2 * k, 0), life = { 1, 1.8 }, speed = { 0.2, 0.5 }, accel = Vector3.new(0, 1.4, 0), rate = r },
			{ color = cs(e.light, e.deep), size = ns(0.45 * k, 0), life = { 0.3, 0.5 }, speed = { 0, 0.1 }, rate = r * 0.5, transp = ns(0.5, 1) },
		}
	end,
	wind = function(k, r, e)
		return {
			{ color = cs(e.light, e.color), size = ns(0.1 * k, 0), life = { 0.25, 0.45 }, speed = { 3, 5 }, rate = r * 1.2, spread = 30, dir = Enum.NormalId.Front, streak = true, emission = 0.6, transp = ns(0.3, 1) },
			{ color = cs(e.color, e.deep), size = ns(0.12 * k, 0.1 * k), life = { 0.8, 1.2 }, speed = { 1, 2 }, accel = Vector3.new(0, -0.5, 0), rate = r * 0.4, emission = 0.4, spin = 200 },
		}
	end,
	earth = function(k, r, e)
		return {
			{ tex = SMOKE, color = cs(e.light, e.deep), size = ns(0.18 * k, 0.4 * k), life = { 0.6, 1 }, speed = { 0.1, 0.4 }, accel = Vector3.new(0, -2.5, 0), rate = r * 0.8, emission = 0, transp = ns(0.55, 1) },
			{ color = cs(e.color, e.deep), size = ns(0.12 * k, 0), life = { 0.5, 1 }, speed = { 0.3, 0.8 }, accel = Vector3.new(0, -3, 0), rate = r * 0.6, emission = 0.8 },
		}
	end,
	none = function(k, r, e)
		return {
			{ color = cs(e.glow, e.light), size = ns(0.15 * k, 0), life = { 0.5, 1 }, speed = { 0.1, 0.4 }, rate = r * 0.5 },
		}
	end,
}
WeaponModels.AURA_ELEMENTS = AURA

local K_SIZE = { 0.75, 1, 1.3, 1.38, 1.45 }
local K_RATE = { 1.5, 3.5, 8, 8, 8 }
local TRAIL_LIFE = { 0.12, 0.2, 0.3, .32, .35 }
local TRAIL_ALPHA = { 0.55, 0.35, 0.15, .13, .1 }
-- the families whose weapon is itself a light (a lamp, a censer, a crystal): a faint light at ★
local LAMPS = { censer = true, thurible = true, crystal = true, orb = true }

local function addTrail(part: BasePart, top: Attachment, bottom: Attachment, stars: number, shiny: boolean, e: any, gold: Color3)
	local t = Instance.new("Trail")
	t.Name = "WeaponTrail"
	t.Attachment0 = top
	t.Attachment1 = bottom
	t.Enabled = false
	t.FaceCamera = false
	t.Lifetime = TRAIL_LIFE[stars] + (if shiny then 0.06 else 0)
	t.MinLength = 0.05
	t.LightEmission = math.min(1,0.5 + stars * 0.17)
	t.LightInfluence = 0
	t.Color = if shiny then cs(gold, e.color) else cs(e.light, e.color)
	t.Transparency = ns(TRAIL_ALPHA[stars], 1)
	t.WidthScale = ns(if stars>=4 then 1.15 else 1, 0.25)
	if stars>=4 then t.Color=cs(if stars==5 then Color3.fromRGB(255,134,183) else Color3.fromRGB(86,248,236),if shiny then gold else e.light) end
	t.Parent = part
	return t
end

-- R6 has no hands: a weapon is held at the bottom of the arm, where Roblox's RightGripAttachment
-- is. The builders stand a staff, a bow or a slab a little in front of the arm's end (where a fist
-- used to be); each arm's pieces slide back along the arm until the nearest is within GRIP_REACH
-- of the grip point, but never so far that a shaft, a riser or a bow's limb runs up into the
-- forearm. (A shield strapped on the forearm's side stays where it is.)
local GRIP_REACH = 0.3
local HELD = { Grip = true, Shaft = true, Haft = true, Handle = true, Riser = true, Stock = true }
local function intoForearm(arm: BasePart, pieces: { BasePart }, shift: Vector3): boolean
	for _, p in pieces do
		local s = p.Size
		local long = math.max(s.X, s.Y, s.Z)
		local mid = s.X + s.Y + s.Z - long - math.min(s.X, s.Y, s.Z)
		local name = string.sub(p.Name, 7)
		if (HELD[name] or string.sub(name, 1, 4) == "Limb") and long >= 1.8 * mid and mid <= 0.34 and long >= 0.4 then
			local axis = if long == s.X then p.CFrame.RightVector elseif long == s.Y then p.CFrame.UpVector else p.CFrame.LookVector
			for k = 0, 8 do
				local q = arm.CFrame:PointToObjectSpace(p.CFrame.Position + shift + axis * (long * (k / 8 - 0.5)))
				if math.abs(q.X) < 0.41 and math.abs(q.Z) < 0.41 and q.Y > -0.57 and q.Y < 0.95 then
					return true
				end
			end
		end
	end
	return false
end
local function gripGap(arm: BasePart, pieces: { BasePart }): (number, Vector3)
	local grip = (arm.CFrame * CFrame.new(0, -1, 0)).Position
	local best, off = math.huge, Vector3.zero
	for _, p in pieces do
		if p.Transparency < 0.95 then
			local q = p.CFrame:PointToObjectSpace(grip)
			local hs = p.Size / 2
			local c = Vector3.new(math.clamp(q.X, -hs.X, hs.X), math.clamp(q.Y, -hs.Y, hs.Y), math.clamp(q.Z, -hs.Z, hs.Z))
			local d = (q - c).Magnitude
			if d < best then
				best = d
				off = arm.CFrame:VectorToObjectSpace(p.CFrame:VectorToWorldSpace(c - q))
			end
		end
	end
	return best, off
end
local function holdAtArmEnd(model: Model)
	for _, side in { "Right", "Left" } do
		local arm = model:FindFirstChild(side .. " Arm")
		if not (arm and arm:IsA("BasePart")) then
			continue
		end
		local mine = {}
		for _, p in model:GetChildren() do
			local wc = p:IsA("BasePart") and p:GetAttribute("WeaponPiece") and p:FindFirstChildOfClass("WeldConstraint")
			if wc and wc.Part0 == arm then
				table.insert(mine, p)
			end
		end
		for _ = 1, 3 do
			local d, off = gripGap(arm, mine)
			-- (only what stands in front of the arm's end comes back; not what's beside it)
			if d == math.huge or d <= GRIP_REACH + 0.02 or off.Z >= 0 or -off.Z < math.abs(off.X) then
				break
			end
			local back = math.min(d - GRIP_REACH, -off.Z)
			while back > 0.01 and intoForearm(arm, mine, arm.CFrame:VectorToWorldSpace(Vector3.new(0, 0, back))) do
				back -= 0.02
			end
			if back <= 0.01 then
				break
			end
			local shift = arm.CFrame:VectorToWorldSpace(Vector3.new(0, 0, back))
			for _, p in mine do
				local old = p:FindFirstChildOfClass("WeldConstraint")
				if old then
					old:Destroy()
				end
				p.CFrame = p.CFrame + shift
				local w = Instance.new("WeldConstraint")
				w.Part0 = arm
				w.Part1 = p
				w.Parent = p
			end
		end
	end
end


-- (v-models) THE WRIST. R6 has no wrist, so a weapon welded to the arm turned with the whole arm:
-- a spear held upright pointed at the sky when the arm came forward to thrust, a sword's blade
-- ended a slash pointing behind the head, and a mace ended its smash pointing up. (v-grips) EVERY
-- held weapon now gets a wrist on each arm that holds a piece of it: an unseen part at the arm's
-- end ("WeaponWristRight"), joined to the arm by a Motor6D ("Right Wrist", C0 at the arm's end),
-- and the weapon's pieces welded to it instead of the arm. As built it changes nothing (the joint
-- is straight); client/PlayerAnim turns it in a fight so the weapon points where the blow goes
-- (Hunter/WeaponGrips says which families aim: a lantern hangs, a shield stays strapped).
-- The wrist carries what PlayerAnim needs, in its own space (measured from the pieces):
--   GripAxis    the weapon's line, from the grip to its farthest point (its tip or its head)
--   GripFlat    the way its flat side faces (its thinnest way, across the line)
--   GripEdge    the way its edge faces (GripOneEdge: an axe's bit, a scythe's blade: only one)
--   GripTip     how far its tip is from the grip; GripTail how far its butt or pommel is behind
--   GripAims    whether a fight points it (WeaponGrips.aims)
--   GripSit     what is held up, not pointed: the middle of its underside (the wrist's space), and
--   GripGap     how far over the fist that stands (under 0: in it, a mirror's handle)
--   GripSupport (two-handed) where the other hand holds it
-- and a second, switched-off joint ("Right Carry": Torso to the wrist) that puts the weapon on
-- the back or the hip by its family (WeaponGrips.CARRY) when it is put away: WeaponModels.sheathe.
-- The model's WeaponAim attribute is the weapon's own pitch with the arm hanging (its tip's angle
-- above level ahead, in degrees).
local WRIST_MIN = 15
WeaponModels.WRIST_MIN = WRIST_MIN
local function giveWrist(model: Model, limb: BasePart, side: string)
	local wrist = Instance.new("Part")
	wrist.Name = "WeaponWrist" .. side
	wrist.Size = Vector3.new(0.2, 0.2, 0.2)
	wrist.Transparency = 1
	wrist.CanCollide = false
	wrist.CanTouch = false
	wrist.CanQuery = false
	wrist.Massless = true
	wrist.CastShadow = false
	wrist.CFrame = limb.CFrame * CFrame.new(0, -1, 0)
	wrist:SetAttribute("WeaponWrist", side)
	local joint = Instance.new("Motor6D")
	joint.Name = side .. " Wrist"
	joint.Part0 = limb
	joint.Part1 = wrist
	joint.C0 = CFrame.new(0, -1, 0)
	joint.C1 = CFrame.new()
	joint.Parent = wrist
	-- (every piece on this arm now rides the wrist)
	for _, p in model:GetChildren() do
		local wc = p:IsA("BasePart") and p:GetAttribute("WeaponPiece") and p:FindFirstChildOfClass("WeldConstraint")
		if wc and wc.Part0 == limb then
			wc:Destroy()
			local w = Instance.new("WeldConstraint")
			w.Part0 = wrist
			w.Part1 = p
			w.Parent = p
		end
	end
	-- (and what floats over it: its pivots' joints)
	for _, p in model:GetChildren() do
		local j = p:GetAttribute("WeaponPivot") and p:FindFirstChildOfClass("Motor6D")
		if j and j.Part0 == limb then
			j.Part0 = wrist
			j.C0 = CFrame.new(0, 1, 0) * j.C0 -- (the wrist is a stud below the arm's middle)
		end
	end
	wrist.Parent = model
	return wrist
end
-- the pieces a wrist (or a limb) holds
local function heldBy(model: Model, host: BasePart): { BasePart }
	local out = {}
	for _, p in model:GetChildren() do
		local wc = p:IsA("BasePart") and p:GetAttribute("WeaponPiece") and p:FindFirstChildOfClass("WeldConstraint")
		if wc and wc.Part0 == host then
			table.insert(out, p)
		end
	end
	return out
end
-- what floats over a wrist: its pivots and the pieces on them
local function floating(model: Model, host: BasePart): { BasePart }
	local out = {}
	for _, p in model:GetChildren() do
		local j = p:GetAttribute("WeaponPivot") and p:FindFirstChildOfClass("Motor6D")
		if j and j.Part0 == host then
			table.insert(out, p)
			for _, q in heldBy(model, p) do
				table.insert(out, q)
			end
		end
	end
	return out
end
-- every corner of each piece's box, in `frame`'s space
local function corners(pieces: { BasePart }, frame: CFrame): { Vector3 }
	local out = {}
	for _, p in pieces do
		local h = p.Size / 2
		for _, sx in { -1, 1 } do
			for _, sy in { -1, 1 } do
				for _, sz in { -1, 1 } do
					table.insert(out, frame:PointToObjectSpace(p.CFrame:PointToWorldSpace(Vector3.new(h.X * sx, h.Y * sy, h.Z * sz))))
				end
			end
		end
	end
	return out
end
-- the weapon's line, flat side and length from its pieces (in the wrist's space, the grip at 0)
local function measure(pieces: { BasePart }, wristCF: CFrame): (Vector3, Vector3, number, number)
	local pts = corners(pieces, wristCF)
	local far, tip = Vector3.new(0, 0, -1), 0
	for _, q in pts do
		local d = q.Magnitude
		if d > tip then
			tip, far = d, q
		end
	end
	local axis = if tip > 1e-3 then far.Unit else Vector3.new(0, 0, -1)
	local tail = 0
	for _, q in pts do
		tail = math.max(tail, -q:Dot(axis))
	end
	-- (the thinnest way across the line: tried every 10 degrees round it)
	local ref = if math.abs(axis.X) < 0.9 then Vector3.new(1, 0, 0) else Vector3.new(0, 1, 0)
	local u = (ref - axis * ref:Dot(axis)).Unit
	local v = axis:Cross(u)
	local best, flat = math.huge, u
	for k = 0, 17 do
		local a = math.rad(k * 10)
		local n = u * math.cos(a) + v * math.sin(a)
		local lo, hi = math.huge, -math.huge
		for _, q in pts do
			local x = q:Dot(n)
			lo, hi = math.min(lo, x), math.max(hi, x)
		end
		if hi - lo < best - 1e-4 then
			best, flat = hi - lo, n
		end
	end
	return axis, flat, tip, tail
end
-- the way its edge faces (across the line, along the flat): the side it reaches out to further
-- (an axe's bit, a scythe's blade); one-edged when the other side reaches out much less
local function edgeOf(pts: { Vector3 }, axis: Vector3, flat: Vector3): (Vector3, boolean)
	local e = axis:Cross(flat)
	if e.Magnitude < 1e-4 then
		return Vector3.new(0, 0, -1), false
	end
	e = e.Unit
	local hi, lo = 0, 0
	for _, q in pts do
		local x = q:Dot(e)
		hi, lo = math.max(hi, x), math.max(lo, -x)
	end
	local one = math.max(hi, lo) > 0.25 and math.min(hi, lo) < 0.55 * math.max(hi, lo)
	return if hi >= lo then e else -e, one
end
-- THE CARRY JOINTS, FITTED (Hunter/Holsters): each wrist's weapon laid on the back or the hip by its
-- family's slot (WeaponGrips.CARRY) until it touches. bare: against the body alone (as it's drawn,
-- cheap: attach runs for every Hunter in the city); otherwise against everything worn (sheathe).
local function fitCarry(model: Model, bare: boolean?)
	local solids: { any }? = nil
	for _, side in { "Right", "Left" } do
		local wrist = model:FindFirstChild("WeaponWrist" .. side)
		local joint = wrist and wrist:FindFirstChild(side .. " Carry")
		if not (wrist and wrist:IsA("BasePart") and joint and joint:IsA("Motor6D")) then
			continue
		end
		local axis, flat = wrist:GetAttribute("GripAxis"), wrist:GetAttribute("GripFlat")
		if typeof(axis) ~= "Vector3" or typeof(flat) ~= "Vector3" then
			continue
		end
		-- (its own boxes, where it holds them: GripRel)
		local boxes, hung = {}, {}
		local function add(into: { any }, p: BasePart)
			local rel = p:GetAttribute("GripRel")
			if typeof(rel) == "CFrame" and not p:GetAttribute("KitWeapon") and not p:GetAttribute("WeaponPivot") then
				table.insert(into, { cf = rel, half = p.Size / 2 })
			end
		end
		for _, p in heldBy(model, wrist) do
			add(boxes, p)
		end
		-- (what hangs from it is carried with it; what floats round it isn't laid on anything, but it
		-- counts for how high the weapon may sit under the arm)
		local all = table.clone(boxes)
		for _, p in floating(model, wrist) do
			local wc = p:FindFirstChildOfClass("WeldConstraint")
			local f = wc and wc.Part0 and wc.Part0:FindFirstChildOfClass("Motor6D")
			local about = f and model:GetAttribute("WeaponFamily") ~= "runestones" and model:GetAttribute("WeaponBase") ~= "eclipse_orb" and (string.find(f.Name, "Ring") or string.find(f.Name, "Shards") or string.find(f.Name, "Halo"))
			if f and not about and f:GetAttribute("Rest") == nil then
				add(boxes, p)
			end
			add(hung, p)
			add(all, p)
		end
		if #boxes == 0 then
			boxes = hung
		end
		local across = joint:GetAttribute("Flat")
		if typeof(across) == "Vector3" then
			flat = across
		end
		if #boxes == 0 then
			continue
		end
		local slot = WeaponGrips.carryOf(model:GetAttribute("WeaponFamily") :: any, side, joint:GetAttribute("Own") :: any, joint:GetAttribute("Length") :: any)
		if not slot then
			continue
		end
		local on = solids or Holsters.solids(model, bare)
		solids = on
		-- (a shield built from parts stands straight on the back, its narrow way across)
		if slot.upright and not joint:GetAttribute("Exact") then
			local best, turn = math.huge, 0
			for k = -18, 18 do
				local r = CFrame.fromAxisAngle(slot.flat, math.rad(k * 5))
				local f = Holsters.fit({ dir = r * slot.dir, flat = slot.flat, place = slot.place }, axis, flat, { boxes[1] }, {})
				local lo, hi = math.huge, -math.huge
				for _, b in boxes do
					for _, sx in { -1, 1 } do
						for _, sy in { -1, 1 } do
							for _, sz in { -1, 1 } do
								local x = (f * b.cf * CFrame.new(b.half.X * sx, b.half.Y * sy, b.half.Z * sz)).X
								lo, hi = math.min(lo, x), math.max(hi, x)
							end
						end
					end
				end
				if hi - lo < best - 1e-3 then
					best, turn = hi - lo, k * 5
				end
			end
			slot.dir = CFrame.fromAxisAngle(slot.flat, math.rad(turn)) * slot.dir
		end
		-- (a blade at the hip or across the small of the back: its edge down)
		local edge = wrist:GetAttribute("GripEdge")
		if (slot.slot == "hipL" or slot.slot == "lowBack") and typeof(edge) == "Vector3" then
			local rot = Holsters.turn(slot, axis, flat)
			if rot:VectorToWorldSpace(edge).Y > 0 then
				flat = -flat
			end
		end
		local c0, gap = Holsters.fit(slot, axis, flat, boxes, on, all)
		joint.C0 = c0
		joint:SetAttribute("Slot", slot.slot)
		joint:SetAttribute("Gap", math.floor(gap * 100 + 0.5) / 100)
		-- (the second of a pair, or the shield over the sword, lies over this one)
		for _, b in boxes do
			table.insert(on, { cf = c0 * b.cf, half = b.half })
		end
	end
end
WeaponModels.fitCarry = fitCarry
local function giveCarry(model: Model, wrist: BasePart, side: string, family: string, own: string?, len: number, exact: boolean, across: Vector3?)
	local torso = model:FindFirstChild("Torso")
	if not (torso and torso:IsA("BasePart") and WeaponGrips.carryOf(family, side, own, len)) then
		return
	end
	local joint = Instance.new("Motor6D")
	joint.Name = side .. " Carry"
	joint.Part0 = torso
	joint.Part1 = wrist
	joint.C1 = CFrame.new()
	joint.Enabled = false
	joint:SetAttribute("Own", own)
	joint:SetAttribute("Length", len)
	joint:SetAttribute("Exact", exact)
	joint:SetAttribute("Flat", across)
	joint.Parent = wrist
end
-- the joint that holds a wrist in the hand (not its carry joint)
local function handJoint(wrist: Instance): Motor6D?
	for _, j in wrist:GetChildren() do
		if j:IsA("Motor6D") and string.sub(j.Name, -6) == " Wrist" then
			return j
		end
	end
	return nil
end
WeaponModels.handJoint = handJoint
-- the arm a weapon piece is held by (through its wrist, if it has one)
function WeaponModels.armOf(p: Instance): BasePart?
	local wc = p:FindFirstChildOfClass("WeldConstraint")
	local host = wc and wc.Part0
	if p:GetAttribute("WeaponPivot") then
		host = p -- (what floats or grows: its own joint says it)
	end
	if host and host:GetAttribute("WeaponPivot") then
		local f = host:FindFirstChildOfClass("Motor6D")
		host = f and f.Part0
	end
	if host and host:GetAttribute("WeaponWrist") then
		local j = handJoint(host)
		host = j and j.Part0
	end
	return if host and host:IsA("BasePart") then host else nil
end

-- (v-grips) PUT IT AWAY / TAKE IT OUT: a weapon goes from the hand to its carry slot (the back,
-- the hip) and back, by switching its wrists' joints: nothing is rebuilt, so the kit's meshes,
-- the enchant's glow and the element's sparks go with it. A worn weapon (gauntlets, claws)
-- stays on. Stamps the model's Sheathed attribute (client/PlayerAnim drops the stance).
function WeaponModels.sheathe(model: Model, on: boolean): boolean
	local moved = false
	if on then
		pcall(fitCarry, model) -- (over what is worn now: a cape put on since is under it)
	end
	for _, d in model:GetChildren() do
		if d:IsA("BasePart") and d:GetAttribute("WeaponWrist") then
			local hand = handJoint(d)
			local carry = d:FindFirstChild((d:GetAttribute("WeaponWrist") :: string) .. " Carry")
			if hand and carry and carry:IsA("Motor6D") then
				carry.Enabled = on
				hand.Enabled = not on
				-- (a rig nobody simulates, a viewport's: put the wrist where its joint says)
				local j = if on then carry else hand
				if j.Part0 then
					d.CFrame = j.Part0.CFrame * j.C0 * j.C1:Inverse()
					local with = heldBy(model, d)
					for _, p in floating(model, d) do
						table.insert(with, p)
					end
					for _, p in with do
						local rel = p:GetAttribute("GripRel")
						if typeof(rel) == "CFrame" then
							p.CFrame = d.CFrame * rel
						end
					end
				end
				moved = true
			end
		end
	end
	model:SetAttribute("Sheathed", on)
	return moved
end
-- whether a weapon on this model is put away
function WeaponModels.sheathed(model: Model): boolean
	return model:GetAttribute("Sheathed") == true
end

-- take a weapon off a rig: its parts, the kit's meshes over them, its attributes
-- every part a weapon is drawn with: its plain blocks, the meshes on them, and where a place may not build
-- meshes each shape that stands in for one (Hunter/SolidKit: the first on a piece carries the others)
function WeaponModels.pieces(model: Model): { BasePart }
	local out = {}
	for _, d in model:GetChildren() do
		if d:IsA("BasePart") then
			local weld = d:FindFirstChildOfClass("WeldConstraint") or d:FindFirstChildOfClass("Weld")
			local over = weld and (weld :: any).Part0
			local solid = d:GetAttribute("WorldPiece") == "solid"
			if d:GetAttribute("WeaponPiece") or ((solid or d:IsA("MeshPart")) and over and over:GetAttribute("WeaponPiece")) then
				table.insert(out, d)
				for _, c in if solid then d:GetChildren() else {} do
					if c:IsA("BasePart") then
						table.insert(out, c)
					end
				end
			end
		end
	end
	return out
end

function WeaponModels.detach(model: Model)
	-- (all of it found first, then taken: a mesh is known by the piece it lies on, so the piece must still be there)
	local gone = WeaponModels.pieces(model)
	for _, d in model:GetChildren() do
		if d:IsA("BasePart") and (d:GetAttribute("WeaponWrist") or d:GetAttribute("WeaponPivot")) then
			table.insert(gone, d)
		end
	end
	for _, d in gone do
		d:Destroy()
	end
	for _, key in { "WeaponAim", "Sheathed", "WeaponBase", "WeaponFamily", "WeaponElement", "WeaponStars", "WeaponShiny", "WeaponClass", "WeaponGrade", "WeaponStyle", "WeaponEnchant", "WeaponEnchantColor", "WeaponEnchantLevel" } do
		model:SetAttribute(key, nil)
	end
	-- a fist that wore a gauntlet gets its own look back
	for _, side in { "Right", "Left" } do
		local hand = model:FindFirstChild(side .. "Fist")
		local bare = hand and hand:GetAttribute("BareColor")
		if hand and hand:IsA("BasePart") and typeof(bare) == "Color3" then
			local okM, material = pcall(function()
				return (Enum.Material :: any)[hand:GetAttribute("BareMaterial")]
			end)
			hand.Color = bare
			if okM and material then
				hand.Material = material
			end
			local worn = model:FindFirstChild(side .. "FistMesh")
			if worn and worn:IsA("BasePart") then
				worn.Color = bare
				if okM and material then
					worn.Material = material
				end
			end
			hand:SetAttribute("BareColor", nil)
			hand:SetAttribute("BareMaterial", nil)
		end
	end
end

-- put a weapon in a rig's hands; returns the pieces
function WeaponModels.attach(model: Model, base: string, stars: number?, shiny: boolean?): { BasePart }
	local w = Weapons.byId[base]
	local right = model:FindFirstChild("Right Arm") :: BasePart?
	local left = model:FindFirstChild("Left Arm") :: BasePart?
	if not w or not right or not left then
		return {}
	end
	if model:GetAttribute("WeaponBase") ~= nil then
		WeaponModels.detach(model)
	end
	local nStars = math.clamp(math.floor(stars or 1), 1, 5)
	local isShiny = shiny == true
	local fam = Weapons.FAMILIES[w.family]
	local made: { BasePart } = {}
	local gold = Color3.fromRGB(255, 214, 110)
	local colors = {
		blade = c3(w.c[1]),
		grip = c3(w.c[2]),
		trim = if isShiny then gold else c3(w.c[3]),
		glow = c3(w.c[4]),
	}
	local el = Weapons.ELEMENTS[w.element] or Weapons.ELEMENTS.none
	local elementColors = {
		color = if w.element == "none" then colors.glow else c3(el.color),
		deep = if w.element == "none" then colors.glow:Lerp(Color3.new(0, 0, 0), 0.4) else c3(el.deep),
		light = c3(el.light),
		glow = colors.glow,
	}
	local trails, foci = {}, {}
	local sockets = 0
	local ctx: any = {
		model = model,
		right = right,
		left = left,
		torso = model:FindFirstChild("Torso"),
		colors = colors,
		edge = nStars >= 2,
		cover = nil,
	}
	ctx.piece = function(limb, name, size, offset, color, material, kind)
		-- a ★ weapon's glow parts are muted; ★★ and up burn (lamps and cores always glow)
		local mat = material
		if mat == NEON and nStars == 1 and not isShiny then
			local keep = false
			for _, k in { "Orb", "Flame", "Crystal", "Core", "Sun", "Vent", "Sigil" } do
				if string.find(name, k, 1, true) then
					keep = true
					break
				end
			end
			if not keep then
				mat = METAL
			end
		end
		local p = piece(model, limb, name, size, offset, color, mat, kind)
		if ctx.cover then
			p:SetAttribute("MeshCover", ctx.cover)
		end
		table.insert(made, p)
		return p
	end
	ctx.role = function(p: BasePart, role: string)
		p:SetAttribute("MeshRole", role)
	end
	ctx.socket = function(limb, name, size, offset, role, color, material, kind)
		local p = ctx.piece(limb, name, size, offset, color, material, kind)
		sockets += 1
		local id = name .. sockets
		p:SetAttribute("MeshRole", role)
		p:SetAttribute("MeshId", id)
		local sm = Instance.new("SpecialMesh")
		sm.Name = "FallbackShape"
		sm.MeshType = Enum.MeshType.Brick
		sm.Scale = Vector3.new(0.001, 0.001, 0.001) -- drawn by its MeshCover parts until the kit dresses it
		sm.Parent = p
		ctx.cover = id
		return p
	end
	ctx.trail = function(limb, p: BasePart, tip: CFrame, root: CFrame)
		local top = Instance.new("Attachment")
		top.Name = "TrailTop"
		top.CFrame = CFrame.new(p.CFrame:PointToObjectSpace((limb.CFrame * tip).Position))
		top.Parent = p
		local bottom = Instance.new("Attachment")
		bottom.Name = "TrailBottom"
		bottom.CFrame = CFrame.new(p.CFrame:PointToObjectSpace((limb.CFrame * root).Position))
		bottom.Parent = p
		table.insert(trails, { part = p, top = top, bottom = bottom })
	end
	ctx.focus = function(p: BasePart)
		table.insert(foci, p)
	end
	ctx.shiny = isShiny
	ctx.quiver = function(of)
		quiver(ctx, of, 3)
	end
	-- the weapon's own Blender design (Hunter/WeaponKit), or its family's part builder
	local design = if model:GetAttribute("PlainWeapon") then nil else WeaponKit.of(w)
	if design then
		WeaponKit.build(ctx, w, design)
	else
		local build = BUILD[w.family] or BUILD.sword
		build(ctx, w)
	end
	ctx.cover = nil

	-- the swing trail(s)
	if #trails == 0 and #made > 0 then
		local p = made[1]
		local top = Instance.new("Attachment")
		top.Name = "TrailTop"
		top.CFrame = CFrame.new(0, 0, -p.Size.Z / 2)
		top.Parent = p
		local bottom = Instance.new("Attachment")
		bottom.Name = "TrailBottom"
		bottom.CFrame = CFrame.new(0, 0, p.Size.Z / 2)
		bottom.Parent = p
		table.insert(trails, { part = p, top = top, bottom = bottom })
	end
	for _, t in trails do
		addTrail(t.part, t.top, t.bottom, nStars, isShiny, elementColors, gold)
	end
	-- the aura: the element's emitters on the focus part(s), split between them
	if #foci == 0 and #made > 0 then
		table.insert(foci, made[#made])
	end
	for _, f in foci do
		f:SetAttribute("WeaponFocus", true)
	end
	local specs = (AURA[w.element] or AURA.none)(K_SIZE[nStars], K_RATE[nStars], elementColors)
	local count = if w.element == "none" then (if nStars >= 2 then 1 else 0) else (if nStars >= 2 then 2 else 1)
	for i = 1, math.min(count, #specs) do
		for _, f in foci do
			local spec = table.clone(specs[i])
			spec.rate = spec.rate / #foci
			emitter(f, if i == 1 then "WeaponAura" else "WeaponAura2", spec)
		end
	end
	local core = foci[1]
	if core and isShiny then
		emitter(core, "WeaponShine", { color = cs(gold, elementColors.color), size = ns(0.3, 0), life = { 0.5, 1 }, speed = { 0.5, 1.5 }, rate = 4 + nStars * 2 })
	end
	-- the light: dim at ★★, real at ★★★, gold-tinged when shiny (lamps glow at ★ too)
	if core and (nStars >= 2 or isShiny or LAMPS[w.family]) then
		local light = Instance.new("PointLight")
		light.Name = "WeaponLight"
		light.Shadows = false
		light.Color = if isShiny then elementColors.color:Lerp(gold, 0.5) else elementColors.color
		light.Range = if isShiny then 10 elseif nStars >= 3 then 8 elseif nStars == 2 then 5 else 4
		light.Brightness = if isShiny then 2 elseif nStars >= 3 then 1.6 elseif nStars == 2 then 0.7 else 0.5
		light.Parent = core
	end

	-- held at the arm's end (where Roblox's grip point is); (v-grips) every arm that holds a piece
	-- gets its wrist (aimed in a fight or not, Hunter/WeaponGrips) and its carry joint
	if not design then
		holdAtArmEnd(model) -- (a design is made to sit there)
	end
	local aim: number? = nil
	local grip = WeaponGrips.of(w.family)
	local torso = model:FindFirstChild("Torso")
	for _, side in { "Right", "Left" } do
		local limb = if side == "Right" then right else left
		local mine = heldBy(model, limb)
		local hung = floating(model, limb)
		if #mine == 0 and #hung == 0 then
			continue
		end
		local wrist = giveWrist(model, limb, side)
		-- (a design's boxes are what it's measured by: a socket's box holds a whole crescent's air)
		local solid = {}
		for _, p in mine do
			if not p:GetAttribute("KitWeapon") and not p:GetAttribute("WeaponPivot") then
				table.insert(solid, p)
			end
		end
		if #solid == 0 then
			solid = hung
		end
		if #solid == 0 then
			solid = mine
		end
		local hang = 0
		local pts = corners(solid, wrist.CFrame)
		local axis, flat, tip, tail = measure(solid, wrist.CFrame)
		local edge, oneEdge = edgeOf(pts, axis, flat)
		if design and design.hold ~= "worn" and design.hold ~= "shieldfist" then
			-- (it knows its own line: +Y to the tip, X the flat, -Z the edge)
			local f = wrist.CFrame:ToObjectSpace(limb.CFrame * WeaponKit.frame(design, if side == "Left" and not design.both then "L" else "R"))
			axis, flat, edge = f.UpVector, f.RightVector, f.LookVector
			oneEdge = design.oneEdge == true
			local o = f.Position
			tip, tail = 0, 0
			for _, q in pts do
				local s = (q - o):Dot(axis)
				tip, tail = math.max(tip, s), math.max(tail, -s)
			end
			tip += o:Dot(axis)
			-- (a flail's ball, a whip's coil: how far past the end it hangs)
			for _, q in corners(hung, wrist.CFrame) do
				hang = math.max(hang, math.min(1.2, q:Dot(axis) - tip))
			end
		end
		wrist:SetAttribute("GripAxis", axis)
		wrist:SetAttribute("GripFlat", flat)
		wrist:SetAttribute("GripEdge", edge)
		wrist:SetAttribute("GripOneEdge", oneEdge)
		wrist:SetAttribute("GripTip", math.floor(tip * 100 + 0.5) / 100)
		wrist:SetAttribute("GripTail", math.floor(tail * 100 + 0.5) / 100)
		wrist:SetAttribute("GripAims", WeaponGrips.aims(w.family, side))
		if grip.twoHanded and side == "Right" and grip.support then
			wrist:SetAttribute("GripSupport", axis * grip.support)
		end
		-- (v-hold) an orb, a book, a harp is held up, not pointed: where its underside is, so it stands on the
		-- fist whatever the arm does (client/PlayerAnim); how far over it: an orb floats, a mirror's handle is in it
		local sit: Vector3?, gap: number? = nil, nil
		if grip.stance == "focus" and axis.Y > 0.3 and #pts > 0 then
			local low, x0, x1, z0, z1 = math.huge, math.huge, -math.huge, math.huge, -math.huge
			for _, q in pts do
				low = math.min(low, q.Y)
				x0, x1 = math.min(x0, q.X), math.max(x1, q.X)
			end
			for _, q in pts do
				if q.Y < low + 0.4 then
					z0, z1 = math.min(z0, q.Z), math.max(z1, q.Z)
				end
			end
			sit = Vector3.new((x0 + x1) / 2, low, (z0 + z1) / 2)
			local how = design and design.hold
			gap = if how == "hover" then 0.24 elseif w.family == "mirror" and how ~= "book" then -0.55 elseif how == "palmpair" then 0.2 else 0.03
		end
		wrist:SetAttribute("GripSit", sit)
		wrist:SetAttribute("GripGap", gap)
		-- (v-arm) how it lies clear of the arm that holds it, standing and walking (client/PlayerAnim)
		if sit then
			wrist:SetAttribute("GripUnder", GripRoom.under(pts, sit))
		elseif design == nil or (design.hold ~= "worn" and design.hold ~= "shieldfist") then
			local boxes = GripRoom.boxes(solid, wrist.CFrame, axis, flat, if oneEdge then edge else flat, oneEdge)
			wrist:SetAttribute("GripLay", GripRoom.lay(boxes))
			wrist:SetAttribute("GripOpen", GripRoom.open(boxes))
			wrist:SetAttribute("GripStub", GripRoom.stub(boxes))
		end
		for _, p in mine do
			p:SetAttribute("GripRel", wrist.CFrame:ToObjectSpace(p.CFrame))
		end
		for _, p in floating(model, wrist) do
			p:SetAttribute("GripRel", wrist.CFrame:ToObjectSpace(p.CFrame))
		end
		local pitch = math.deg(math.atan2(axis.Y, -axis.Z))
		if side == "Right" or aim == nil then
			aim = pitch
		end
		if torso and torso:IsA("BasePart") then
			giveCarry(model, wrist, side, w.family, design and WeaponKit.carry(design), tip + tail + hang, design ~= nil, design and design.flat == "z" and edge or nil)
		end
	end
	model:SetAttribute("WeaponAim", if aim then math.floor(aim + 0.5) else nil)
	model:SetAttribute("Sheathed", nil)
	model:SetAttribute("WeaponBase", w.id)
	model:SetAttribute("WeaponFamily", w.family)
	model:SetAttribute("WeaponElement", w.element)
	model:SetAttribute("WeaponStars", nStars)
	model:SetAttribute("WeaponShiny", isShiny)
	model:SetAttribute("WeaponClass", w.class)
	model:SetAttribute("WeaponGrade", w.grade)
	model:SetAttribute("WeaponStyle", if fam then fam.fx else "slash")
	fitCarry(model, true)
	return made
end

-- (v0.20) AN ENCHANTED WEAPON LOOKS IT (Hunter/Enchants). On a rig that already carries the weapon
-- (attach, or R6Rig.build with a weapon), after the mesh kit has dressed it:
--   an Infusion turns its element: the glowing parts, the element's particles, the trail, the light
--   a glow and slow motes in the strongest enchant's colour, busier the more levels it carries
--   a glowing rune chip on the weapon for every enchant, each in its own colour
--   the trail takes on the enchant's colour; attributes WeaponEnchant (its key),
--   WeaponEnchantColor, WeaponEnchantLevel (the levels together) for client/WeaponFx
--	WeaponModels.enchant(model, enchants)   enchants: the list Weapons.parse gives (nil/{} clears)
local weaponParts = WeaponModels.pieces
local function infuse(model: Model, el: string, stars: number, shiny: boolean)
	local e = Weapons.ELEMENTS[el]
	if not e then
		return
	end
	local ec = { color = c3(e.color), deep = c3(e.deep), light = c3(e.light), glow = c3(e.color) }
	local parts = weaponParts(model)
	local foci = {}
	for _, p in parts do
		if p.Material == NEON then
			p.Color = ec.color
		end
		if p:GetAttribute("WeaponFocus") then
			table.insert(foci, p)
		end
		for _, d in p:GetChildren() do
			if d:IsA("ParticleEmitter") and (d.Name == "WeaponAura" or d.Name == "WeaponAura2") then
				d:Destroy()
			elseif d:IsA("Trail") and d.Name == "WeaponTrail" and not shiny then
				d.Color = cs(ec.light, ec.color)
			elseif d:IsA("PointLight") and d.Name == "WeaponLight" then
				d.Color = if shiny then ec.color:Lerp(Color3.fromRGB(255, 214, 110), 0.5) else ec.color
			end
		end
	end
	local specs = AURA[el](K_SIZE[stars], K_RATE[stars], ec)
	local count = if stars >= 2 then 2 else 1
	for i = 1, math.min(count, #specs) do
		for _, f in foci do
			local spec = table.clone(specs[i])
			spec.rate = spec.rate / #foci
			emitter(f, if i == 1 then "WeaponAura" else "WeaponAura2", spec)
		end
	end
	model:SetAttribute("WeaponElement", el)
end
function WeaponModels.enchant(model: Model, list: { any }?): { BasePart }
	-- (an earlier enchant's look comes off first)
	for _, d in model:GetChildren() do
		if d:IsA("BasePart") and d:GetAttribute("EnchantPiece") then
			d:Destroy()
		end
	end
	for _, d in model:GetDescendants() do
		if d:IsA("ParticleEmitter") and (d.Name == "EnchantGlow" or d.Name == "EnchantMotes") then
			d:Destroy()
		end
	end
	model:SetAttribute("WeaponEnchant", nil)
	model:SetAttribute("WeaponEnchantColor", nil)
	model:SetAttribute("WeaponEnchantLevel", nil)
	model:SetAttribute("WeaponEnchantFamily", nil)
	model:SetAttribute("WeaponEnchantPrime", nil)
	local base = model:GetAttribute("WeaponBase")
	if not list or #list == 0 or type(base) ~= "string" then
		return {}
	end
	local stars = math.clamp(tonumber(model:GetAttribute("WeaponStars")) or 1, 1, 5)
	local shiny = model:GetAttribute("WeaponShiny") == true
	local el = Enchants.element(list)
	if el and el ~= model:GetAttribute("WeaponElement") then
		infuse(model, el, stars, shiny)
	end
	local prim = Enchants.primary(list)
	local col = c3(Enchants.color(prim))
	local total = math.min(Enchants.total(list),20) -- Cap particles at the old shiny maximum.
	local parts = weaponParts(model)
	local foci = {}
	for _, p in parts do
		if p:GetAttribute("WeaponFocus") then
			table.insert(foci, p)
		end
	end
	if #foci == 0 and #parts > 0 then
		table.insert(foci, parts[1])
	end
	local white = Color3.new(1, 1, 1)
	for _, f in foci do
		emitter(f, "EnchantGlow", { color = cs(col:Lerp(white, 0.35), col), size = ns(0.1 + total * 0.012, 0), life = { 0.5, 1.1 }, speed = { 0.2, 0.8 }, rate = (2 + total * 0.9) / #foci, spin = 160 })
		emitter(f, "EnchantMotes", { color = cs(col, col:Lerp(white, 0.5)), size = ns(0.05, 0.16 + total * 0.008), life = { 1.2, 2 }, speed = { 0.05, 0.25 }, accel = Vector3.new(0, 0.5, 0), rate = (1 + total * 0.35) / #foci, transp = ns(0.3, 1), emission = 0.8 })
		for _, d in f:GetChildren() do
			if d:IsA("Trail") and d.Name == "WeaponTrail" then
				d.Color = cs(col:Lerp(white, 0.3), d.Color.Keypoints[#d.Color.Keypoints].Value)
			end
		end
	end
	-- THE MARKS: each enchant has its own length of the blade (or of the shaft), and its family's
	-- mark on it: a line for Edge, claw strokes for Hunt, bands for Guard, a wave for Flow, a stone
	-- for an Infusion, a cut diamond between two strokes for a great one. Each piece goes right
	-- through the blade, so both faces show it. Short and dark at level I, long and bright at V.
	local made = {}
	local host = foci[1]
	for _, p in parts do
		if p:GetAttribute("RuneHost") then
			host = p
			break
		end
	end
	if host then
		local sz = host.Size
		-- (the long way, the wide way and through)
		local axes = { { sz.X, Vector3.xAxis }, { sz.Y, Vector3.yAxis }, { sz.Z, Vector3.zAxis } }
		table.sort(axes, function(a, b)
			return a[1] > b[1]
		end)
		local long, wide, thin = axes[1][1], axes[2][1], axes[3][1]
		local along, thru = axes[1][2], axes[3][2]
		local across = thru:Cross(along)
		local rot = CFrame.fromMatrix(Vector3.zero, across, along, across:Cross(along))
		local n = #list
		local room = long * 0.84 / math.max(n, 2)
		local w = math.clamp(wide, 0.14, 0.7)
		local deep = Color3.new(0.06, 0.06, 0.09)
		-- u: along the blade, v: across it, len and thick in its plane, turn in degrees
		local function stroke(name: string, u: number, v: number, len: number, thick: number, turn: number, color: Color3, bright: boolean)
			local chip = Instance.new("Part")
			chip.Name = name
			chip.Size = Vector3.new(math.max(0.05, thick), math.max(0.05, len), thin + (if bright then 0.05 else 0.035))
			chip.Color = color
			chip.Material = if bright then NEON else Enum.Material.Metal
			chip.CanCollide = false
			chip.CanTouch = false
			chip.CanQuery = false
			chip.Massless = true
			chip.CastShadow = false
			chip.CFrame = host.CFrame * rot * CFrame.new(v, u, 0) * CFrame.Angles(0, 0, math.rad(turn))
			chip:SetAttribute("WeaponPiece", true)
			chip:SetAttribute("EnchantPiece", true)
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = host
			weld.Part1 = chip
			weld.Parent = chip
			chip.Parent = model
			table.insert(made, chip)
		end
		for i, e in Enchants.sorted(list) do
			local name = "WeaponEnchantRune" .. i
			local fam = (Enchants.familyOf[e.id] or {}).id
			local k = 0.55 + 0.09 * e.lv
			local at = ((i - 0.5) - n / 2) * room
			local L = math.min(room * 0.86, 1.5) * k
			-- (a mark at level I is only half awake)
			local c = c3(Enchants.color(e)):Lerp(deep, 0.42 - 0.084 * e.lv)
			if fam == "edge" then
				stroke(name, at, w * 0.3, L, 0.05 + 0.006 * e.lv, 0, c, true)
				if e.lv >= 3 then
					stroke(name, at, -w * 0.3, L * 0.5, 0.05, 0, c, true)
				end
			elseif fam == "hunt" then
				for s = -1, if e.lv >= 3 then 1 else 0 do
					stroke(name, at + s * L * 0.26, 0, w * 0.75 * k + 0.05, 0.05 + 0.006 * e.lv, 62, c, true)
				end
			elseif fam == "guard" then
				for s = 0, if e.lv >= 3 then 1 else 0 do
					stroke(name, at + (s - 0.5) * L * 0.36, 0, 0.05 + 0.008 * e.lv, w + 0.05, 0, c, true)
				end
			elseif fam == "flow" then
				for s = -1, if e.lv >= 3 then 1 else 0 do
					stroke(name, at + s * L * 0.3, 0, L * 0.36, 0.05 + 0.006 * e.lv, if s % 2 == 0 then 38 else -38, c, true)
				end
			elseif fam == "element" then
				local d = math.min(w * 0.62, 0.26) * k + 0.04
				stroke(name, at, 0, d + 0.07, d + 0.07, 45, deep, false)
				stroke(name, at, 0, d, d, 45, c, true)
			else
				local d = math.min(w * 0.7, 0.34) * k + 0.06
				stroke(name, at, 0, d + 0.09, d + 0.09, 45, c3({ 214, 176, 96 }), false)
				stroke(name, at, 0, d, d, 45, c, true)
				for s = -1, 1, 2 do
					stroke(name, at + s * (d * 0.75 + L * 0.2), 0, L * 0.32, 0.05 + 0.006 * e.lv, 0, c, true)
				end
			end
		end
	end
	model:SetAttribute("WeaponEnchantFamily", (Enchants.familyOf[prim.id] or {}).id)
	model:SetAttribute("WeaponEnchantPrime", prim.lv)
	model:SetAttribute("WeaponEnchant", Enchants.key(prim))
	model:SetAttribute("WeaponEnchantColor", col)
	model:SetAttribute("WeaponEnchantLevel", total)
	return made
end

return WeaponModels
