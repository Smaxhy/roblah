--[[
	OUTFIT: tailored clothes as smooth meshes, one piece per limb.

	Every garment is a fitted shell made from rings (a loft): the shirt's body on the torso, each
	sleeve on its arm, each trouser leg on its leg, shoes on the feet, and the details (collars,
	hoods, belts, buttons, lapels, ties, pockets, cuffs, hems) as their own small meshes. A piece is
	welded to the limb it sits on, so it moves with that limb: a robe or a coat's tails are two
	halves, one on each leg, so a stride swings them apart instead of the legs cutting through.

	Layers keep a fixed distance off the body so nothing goes through anything else:
	  skin 0 | shirt and trousers +0.05 | coats and vests +0.09 | details on top of their layer.

	The server (and any rig built anywhere) makes plain invisible Parts carrying the piece's shape
	(attribute OutfitShape) and tags them OutfitPiece; the limbs themselves take the clothes'
	colours, so with no meshes at all the character is a clean classic R6 in its outfit's colours.
	Each client builds the meshes once (EditableMesh, a few hundred triangles each) and lays one over
	every tagged part it sees: the city, NPCs, menus and viewports.

		Outfit.dress(ctx, lib)        -- from R6Rig.build: puts the look's top, bottom and shoes on
		Outfit.startClient()          -- on each client, once: build the meshes and dress the tag
		Outfit.shape(key) -> data     -- the rings and triangles of a shape (also for tests)
]]

local function service(name: string): any
	local ok, s = pcall(function() return game:GetService(name) end)
	return if ok then s else nil
end
local CollectionService = service("CollectionService")
local RunService = service("RunService")
local function onClient(): boolean
	local ok, v = pcall(function() return RunService:IsClient() end)
	return ok and v == true
end

local Garb = require(script.Parent:WaitForChild("Garb"))
local GarbSets = require(script.Parent:WaitForChild("GarbSets"))

local Outfit = {}
Outfit.TAG = "OutfitPiece"
Outfit.ready = false

local V = Vector3.new

-- ── shapes ──────────────────────────────────────────────────────────────────
-- a ring: { y, hw, hd, cz, cx, n } (n: how square the cross-section is: 2 round .. 8 boxy)
local function R(y: number, hw: number, hd: number?, cz: number?, cx: number?, n: number?)
	return { y = y, hw = hw, hd = hd or hw, cz = cz or 0, cx = cx or 0, n = n }
end

-- a folded hem: the open end turns in and goes back up inside, so the cloth has a thickness
local function hemDown(rings: { any }, depth: number, up: number)
	local r = rings[#rings]
	table.insert(rings, R(r.y - 0.012, r.hw - depth * 0.5, r.hd - depth * 0.5, r.cz, r.cx, r.n))
	table.insert(rings, R(r.y, r.hw - depth, r.hd - depth, r.cz, r.cx, r.n))
	table.insert(rings, R(r.y + up, r.hw - depth, r.hd - depth, r.cz, r.cx, r.n))
	return rings
end
local function hemUp(rings: { any }, depth: number, down: number)
	local r = rings[1]
	table.insert(rings, 1, R(r.y + 0.012, r.hw - depth * 0.5, r.hd - depth * 0.5, r.cz, r.cx, r.n))
	table.insert(rings, 1, R(r.y, r.hw - depth, r.hd - depth, r.cz, r.cx, r.n))
	table.insert(rings, 1, R(r.y - down, r.hw - depth, r.hd - depth, r.cz, r.cx, r.n))
	return rings
end
-- a band (a belt, a cuff, a hem): a closed ring of cloth with a thickness, top to bottom
local function band(y0: number, y1: number, hw: number, hd: number, th: number, cz: number?, n: number?)
	return {
		R(y0, hw - th, hd - th, cz, 0, n), R(y0 + 0.01, hw - th * 0.3, hd - th * 0.3, cz, 0, n),
		R(y0 - 0.006, hw, hd, cz, 0, n), R(y1 + 0.006, hw, hd, cz, 0, n),
		R(y1 - 0.01, hw - th * 0.3, hd - th * 0.3, cz, 0, n), R(y1, hw - th, hd - th, cz, 0, n),
	}
end
-- a slab lying on a surface (a pocket, a lapel, a tie, a panel): front-facing, rounded edges
local function slab(rows: { { number } }, cz: number, d: number, n: number?)
	-- rows: { y, hw, cx } top to bottom; it's lofted along y with a thin cross-section
	local rings = {}
	for _, r in rows do
		local ring = R(r[1], r[2], d, cz, r[3] or 0, n or 6)
		ring.flat = true
		table.insert(rings, ring)
	end
	return rings
end

local SHAPES: { [string]: any } = {}
local LIMB = "torso" -- which body part the shapes being defined sit on
local function def(key: string, d: any)
	d.limb = d.limb or LIMB
	SHAPES[key] = d
end

-- the torso (2 x 2 x 1; front is -Z); arm and leg pieces are on a 1 x 2 x 1 limb
do
	local function body(t: number, bottom: number, chest: number)
		local w, d = 1 + t, 0.5 + t
		return hemDown({
			R(0.955, 0.37, 0.28), R(1.03, 0.385, 0.295), R(1.05, 0.54, 0.4),
			R(1.04, 0.82, d - 0.04), R(0.99, w - 0.04, d - 0.01), R(0.88, w, d),
			R(0.4, w, d + chest), R(-0.2, w - 0.006, d + chest * 0.4), R(-0.75, w, d),
			R(bottom, w + 0.012, d + 0.012),
		}, 0.05, 0.12)
	end
	def("body_torso", { rings = { R(1.12, 0.2, 0.2), R(1.1, 0.3, 0.26), R(1.02, 0.36, 0.3), R(1.0, 0.6, 0.4), R(0.96, 0.9, 0.47), R(0.85, 1.0, 0.5), R(-1.0, 1.0, 0.5), R(-1.12, 0.9, 0.48), R(-1.18, 0.5, 0.3) }, n = 3, capTop = true, capBottom = true })
	def("hips", { rings = { R(-0.8, 1.0, 0.5), R(-0.82, 1.046, 0.546), R(-1.05, 1.046, 0.546), R(-1.17, 0.95, 0.5), R(-1.23, 0.55, 0.32) }, n = 3, capBottom = true })
	def("shirt", { rings = body(0.05, -1.0, 0.03), n = 5 })
	def("coat", { rings = body(0.095, -1.06, 0.035), n = 5 })
	def("vest", { rings = body(0.12, -0.98, 0.03), n = 5 })
	def("robe_top", { rings = body(0.1, -1.04, 0.04), n = 4.5 })
	-- the rib or knit band at a top's hem
	-- sculpted detail: a shoulder yoke, princess seams, a placket line and a back seam
	def("yoke", { rings = slab({ { 1.02, 0.96 }, { 0.98, 1.0 }, { 0.74, 0.98 }, { 0.7, 0.9 } }, -0.585, 0.018), n = 8, capTop = true, capBottom = true })
	def("seam_l", { rings = slab({ { 0.72, 0.016, -0.48 }, { 0.2, 0.016, -0.4 }, { -0.95, 0.016, -0.44 } }, -0.587, 0.012), n = 6, capTop = true, capBottom = true })
	def("seam_r", { rings = slab({ { 0.72, 0.016, 0.48 }, { 0.2, 0.016, 0.4 }, { -0.95, 0.016, 0.44 } }, -0.587, 0.012), n = 6, capTop = true, capBottom = true })
	def("back_seam", { rings = slab({ { 0.98, 0.016 }, { -0.98, 0.016 } }, 0.587, 0.012), n = 6, capTop = true, capBottom = true })
	def("coat_vent", { rings = slab({ { -0.2, 0.02 }, { -1.05, 0.03 } }, 0.632, 0.014), n = 6, capTop = true, capBottom = true })
	def("hem_rib", { rings = band(-0.84, -1.04, 1.075, 0.575, 0.05, 0, 5), n = 5 })
	def("belt", { rings = band(-0.7, -0.9, 1.115, 0.615, 0.06, 0, 5), n = 5 })
	def("sash", { rings = band(-0.62, -0.95, 1.12, 0.62, 0.06, 0, 4.5), n = 4.5 })
	def("rope_belt", { rings = band(-0.76, -0.86, 1.11, 0.61, 0.04, 0, 3), n = 3 })
	def("buckle", { rings = { R(-0.69, 0.1, 0.02, -0.64), R(-0.7, 0.15, 0.04, -0.645), R(-0.9, 0.15, 0.04, -0.645), R(-0.91, 0.1, 0.02, -0.64) }, n = 6, capTop = true, capBottom = true })
	def("sash_knot", { rings = slab({ { -0.72, 0.1, 0.8 }, { -0.85, 0.13, 0.82 }, { -1.35, 0.11, 0.86 }, { -1.5, 0.05, 0.86 } }, -0.6, 0.04), n = 4, capTop = true, capBottom = true })
	def("bands_puffer", { rings = band(0.42, 0.18, 1.115, 0.62, 0.05, 0, 4), n = 4 })
	def("bands_puffer2", { rings = band(-0.25, -0.49, 1.115, 0.62, 0.05, 0, 4), n = 4 })
	-- collars
	def("collar_fold", { rings = hemDown({ R(1.2, 0.43, 0.33, 0.04), R(1.1, 0.5, 0.39, 0.03), R(1.04, 0.66, 0.48), R(0.95, 0.78, 0.56) }, 0.04, 0.08), n = 3.5, gap = 0.5, both = true })
	def("collar_stand", { rings = band(1.24, 1.0, 0.47, 0.37, 0.05, 0.02, 3.5), n = 3.5, gap = 0.28 })
	def("collar_high", { rings = band(1.38, 1.0, 0.5, 0.4, 0.05, 0.03, 3.5), n = 3.5, gap = 0.34 })
	def("collar_flare", { rings = hemDown({ R(1.42, 0.6, 0.5, 0.08), R(1.2, 0.5, 0.4, 0.04), R(1.02, 0.55, 0.42) }, 0.04, 0.1), n = 3.5, gap = 0.6, both = true })
	def("turtleneck", { rings = band(1.3, 0.98, 0.45, 0.36, 0.06, 0.02, 3), n = 3 })
	def("collar_fur", { rings = { R(1.18, 0.5, 0.4, 0.05), R(1.22, 0.66, 0.5, 0.05), R(1.12, 0.86, 0.62, 0.04), R(0.96, 0.95, 0.66, 0.03), R(0.84, 0.86, 0.6, 0.02), R(0.86, 0.7, 0.5) }, n = 3, wob = { 0.035, 9 } })
	def("collar_sailor", { rings = slab({ { 1.02, 0.7 }, { 0.6, 0.72 }, { 0.32, 0.72 }, { 0.3, 0.6 } }, 0.62, 0.025), n = 8, capTop = true, capBottom = true })
	def("hood_down", { rings = { R(0.78, 0.55, 0.1, 0.56), R(0.92, 0.74, 0.2, 0.6), R(1.12, 0.78, 0.27, 0.6), R(1.3, 0.66, 0.26, 0.56), R(1.42, 0.42, 0.18, 0.5), R(1.47, 0.2, 0.1, 0.46) }, n = 2.6, capTop = true, capBottom = true })
	def("mantle", { rings = hemDown({ R(1.08, 0.5, 0.4), R(1.09, 0.85, 0.6), R(1.0, 1.25, 0.7), R(0.75, 1.42, 0.78), R(0.5, 1.5, 0.82) }, 0.05, 0.12), n = 3.6 })
	def("epaulette", { rings = { R(1.075, 0.2, 0.24), R(1.09, 0.3, 0.33), R(1.02, 0.32, 0.35), R(1.0, 0.26, 0.3) }, n = 6, capTop = true, capBottom = true })
	-- fronts: the shirt showing down an open coat, lapels, a zip, a tie, pockets, a badge, a panel
	def("open_front", { rings = slab({ { 1.0, 0.36 }, { 0.6, 0.25 }, { -0.2, 0.2 }, { -1.02, 0.2 } }, -0.605, 0.02), n = 8, capTop = true, capBottom = true })
	def("lapel_r", { rings = slab({ { 1.04, 0.09, 0.42 }, { 0.85, 0.17, 0.4 }, { 0.5, 0.12, 0.27 }, { 0.18, 0.02, 0.21 } }, -0.64, 0.025), n = 6, capTop = true, capBottom = true })
	def("lapel_l", { rings = slab({ { 1.04, 0.09, -0.42 }, { 0.85, 0.17, -0.4 }, { 0.5, 0.12, -0.27 }, { 0.18, 0.02, -0.21 } }, -0.64, 0.025), n = 6, capTop = true, capBottom = true })
	def("zip", { rings = slab({ { 1.02, 0.035 }, { -1.0, 0.035 } }, -0.6, 0.02), n = 6, capTop = true, capBottom = true })
	def("placket", { rings = slab({ { 1.0, 0.07 }, { -0.98, 0.07 } }, -0.602, 0.018), n = 6, capTop = true, capBottom = true })
	def("tie", { rings = slab({ { 0.96, 0.06 }, { 0.86, 0.085 }, { -0.35, 0.12 }, { -0.47, 0.06 }, { -0.52, 0.01 } }, -0.625, 0.02), n = 5, capTop = true, capBottom = true })
	def("button", { rings = { R(0.035, 0.03, 0.006, -0.6), R(0.02, 0.05, 0.016, -0.606), R(-0.02, 0.05, 0.016, -0.606), R(-0.035, 0.03, 0.006, -0.6) }, n = 2, capTop = true, capBottom = true })
	def("pocket_kanga", { rings = slab({ { -0.28, 0.46 }, { -0.36, 0.52 }, { -0.86, 0.56 } }, -0.6, 0.025), n = 6, capTop = true, capBottom = true })
	def("pocket_chest", { rings = slab({ { 0.58, 0.2 }, { 0.2, 0.2 }, { 0.15, 0.17 } }, -0.6, 0.02), n = 6, capTop = true, capBottom = true })
	def("badge", { rings = { R(0.67, 0.05, 0.01, -0.6), R(0.64, 0.14, 0.02, -0.607), R(0.46, 0.14, 0.02, -0.607), R(0.43, 0.05, 0.01, -0.6) }, n = 2.4, capTop = true, capBottom = true })
	def("tabard", { rings = slab({ { 0.98, 0.42 }, { 0.5, 0.48 }, { -1.0, 0.52 }, { -1.9, 0.54 }, { -1.98, 0.5 } }, -0.635, 0.03), n = 8, capTop = true, capBottom = true })
	def("tabard_back", { rings = slab({ { 0.98, 0.42 }, { 0.5, 0.48 }, { -1.0, 0.52 }, { -1.9, 0.54 }, { -1.98, 0.5 } }, 0.635, 0.03), n = 8, capTop = true, capBottom = true })
	def("apron", { rings = slab({ { 0.6, 0.42 }, { 0.3, 0.5 }, { -1.0, 0.66 }, { -1.75, 0.7 }, { -1.8, 0.66 } }, -0.64, 0.025), n = 8, capTop = true, capBottom = true })
	def("stole_l", { rings = slab({ { 1.06, 0.09, -0.32 }, { 0.6, 0.11, -0.3 }, { -1.5, 0.12, -0.3 }, { -1.6, 0.08, -0.3 } }, -0.63, 0.025), n = 6, capTop = true, capBottom = true })
	def("stole_r", { rings = slab({ { 1.06, 0.09, 0.32 }, { 0.6, 0.11, 0.3 }, { -1.5, 0.12, 0.3 }, { -1.6, 0.08, 0.3 } }, -0.63, 0.025), n = 6, capTop = true, capBottom = true })
	def("strap_cross", { rings = slab({ { 1.0, 0.07, -0.62 }, { 0.0, 0.07, 0 }, { -0.85, 0.07, 0.55 } }, -0.625, 0.02), n = 6, capTop = true, capBottom = true })
end

-- the arms: a sleeve rounds over the top of the shoulder; the bottom is the arm's end
do
	LIMB = "arm"
	def("body_arm", { rings = { R(1.06, 0.2), R(1.03, 0.38), R(0.95, 0.5), R(0.7, 0.5), R(-0.9, 0.5), R(-1.0, 0.44), R(-1.04, 0.25) }, n = 2.4, capTop = true, capBottom = true })
	def("glove", { rings = { R(-0.5, 0.5), R(-0.52, 0.548), R(-0.95, 0.548), R(-1.03, 0.47), R(-1.07, 0.26) }, n = 2.4, capBottom = true })
	def("glove_long", { rings = { R(-0.02, 0.5), R(-0.04, 0.548), R(-0.95, 0.548), R(-1.03, 0.47), R(-1.07, 0.26) }, n = 2.4, capBottom = true })
	def("gauntlet", { rings = { R(-0.2, 0.52), R(-0.22, 0.6), R(-0.5, 0.58), R(-0.95, 0.6), R(-1.04, 0.5), R(-1.08, 0.28) }, n = 2.6, capBottom = true })
	local function sleeve(rows: { any }, depth: number?, up: number?)
		local rings = { R(1.075, 0.22), R(1.06, 0.4), R(1.0, 0.535) }
		for _, r in rows do
			table.insert(rings, r)
		end
		return hemDown(rings, depth or 0.045, up or 0.1)
	end
	def("sleeve_long", { rings = sleeve({ R(0.85, 0.556), R(0.55, 0.548), R(0.12, 0.552), R(0.0, 0.566), R(-0.07, 0.548), R(-0.14, 0.56), R(-0.22, 0.545), R(-0.5, 0.54), R(-0.66, 0.55) }), n = 4.5, capTop = true, wob = { 0.012, 5 } })
	def("sleeve_short", { rings = sleeve({ R(0.8, 0.56), R(0.35, 0.575), R(0.16, 0.59) }), n = 4.5, capTop = true })
	def("sleeve_rolled", { rings = sleeve({ R(0.8, 0.555), R(0.1, 0.555), R(-0.04, 0.56) }), n = 4.5, capTop = true })
	def("sleeve_roll", { rings = band(0.1, -0.12, 0.6, 0.6, 0.05, 0, 3.5), n = 3.5 })
	def("sleeve_puffy", { rings = sleeve({ R(0.78, 0.63), R(0.52, 0.58), R(0.28, 0.65), R(0.02, 0.6), R(-0.26, 0.64), R(-0.6, 0.575) }), n = 3, capTop = true })
	def("sleeve_bell", { rings = sleeve({ R(0.7, 0.58), R(0.1, 0.63), R(-0.45, 0.73), R(-0.92, 0.82) }, 0.04, 0.16), n = 3.4, capTop = true, wob = { 0.018, 7 } })
	def("sleeve_wide", { rings = sleeve({ R(0.7, 0.6), R(0.0, 0.68), R(-0.6, 0.74), R(-0.8, 0.76) }, 0.04, 0.14), n = 3.6, capTop = true })
	def("cuff", { rings = band(-0.56, -0.78, 0.58, 0.58, 0.05, 0, 4), n = 4 })
	def("cuff_wide", { rings = band(-0.62, -0.84, 0.79, 0.79, 0.05, 0, 3.6), n = 3.6 })
	def("cuff_fur", { rings = { R(-0.4, 0.56), R(-0.36, 0.66), R(-0.5, 0.72), R(-0.68, 0.7), R(-0.74, 0.6), R(-0.72, 0.52) }, n = 3, wob = { 0.03, 9 } })
	def("arm_stripe", { rings = slab({ { 1.0, 0.07 }, { -0.6, 0.07 } }, 0, 0.02), n = 6, capTop = true, capBottom = true, turn = 90 })
end

-- the legs: from the hip (the top of the leg) down
do
	LIMB = "leg"
	def("body_leg", { rings = { R(1.03, 0.3), R(1.0, 0.46), R(0.9, 0.5), R(-0.93, 0.5), R(-1.0, 0.42) }, n = 2.4, capTop = true, capBottom = true })
	local function leg(rows: { any }, depth: number?, up: number?)
		local rings = { R(1.02, 0.5), R(1.0, 0.54) }
		for _, r in rows do
			table.insert(rings, r)
		end
		return hemDown(rings, depth or 0.045, up or 0.1)
	end
	def("pants", { rings = leg({ R(0.6, 0.55), R(0.1, 0.54), R(0.0, 0.556), R(-0.08, 0.538), R(-0.16, 0.552), R(-0.5, 0.536), R(-0.72, 0.546), R(-0.8, 0.552) }), n = 4.5, capTop = true, wob = { 0.01, 4 } })
	def("pants_wide", { rings = leg({ R(0.6, 0.57), R(-0.2, 0.62), R(-0.8, 0.67) }, 0.04, 0.14), n = 3.8, capTop = true, wob = { 0.012, 6 } })
	def("pants_cuffed", { rings = leg({ R(0.6, 0.548), R(-0.25, 0.538), R(-0.6, 0.53), R(-0.66, 0.5) }), n = 4.5, capTop = true })
	def("shorts", { rings = leg({ R(0.6, 0.56), R(0.1, 0.585) }), n = 4.5, capTop = true })
	def("leg_cuff", { rings = band(-0.58, -0.76, 0.56, 0.56, 0.05, 0, 4), n = 4 })
	-- a skirt or robe's half on one leg (the halves meet in the middle; the stride parts them)
	local function skirt(bottom: number, flare: number, pleats: number?)
		return {
			rings = hemDown({ R(1.02, 0.52), R(1.0, 0.6, 0.6), R(0.3, 0.62 + flare * 0.3, 0.62 + flare * 0.3),
				R(bottom, 0.62 + flare, 0.62 + flare) }, 0.045, 0.14),
			n = 3.2, capTop = true, wob = if pleats then { 0.02, pleats } else { 0.01, 5 }, limb = "skirt",
		}
	end
	def("skirt_pleat", skirt(0.12, 0.12, 12))
	def("skirt_long", skirt(-0.9, 0.16))
	def("robe_knee", skirt(-0.05, 0.12))
	def("robe_long", skirt(-0.95, 0.2))
	def("robe_floor", skirt(-1.06, 0.24))
	def("skirt_mail", skirt(-0.35, 0.1))
	-- a coat's tails: open at the front, over the outer side and the back of the leg
	local function tails(bottom: number, flare: number)
		return {
			rings = hemDown({ R(1.04, 0.6, 0.6), R(0.5, 0.63, 0.63), R(bottom, 0.64 + flare, 0.64 + flare) }, 0.04, 0.12),
			n = 3.6, gap = 1.25, both = true, limb = "skirt",
		}
	end
	def("tails_knee", tails(-0.05, 0.08))
	def("tails_long", tails(-0.9, 0.14))
	def("tails_tatter", { rings = hemDown({ R(1.04, 0.6), R(0.5, 0.63), R(-0.7, 0.7) }, 0.04, 0.12), n = 3.6, gap = 1.25, both = true, wob = { 0.05, 5 }, limb = "skirt" })
	-- leg details
	def("pocket_cargo", { rings = { R(0.42, 0.02, 0.2, 0, 0.555), R(0.4, 0.035, 0.24, 0, 0.56), R(-0.12, 0.035, 0.24, 0, 0.56), R(-0.14, 0.02, 0.2, 0, 0.555) }, n = 6, capTop = true, capBottom = true })
	def("kneepad", { rings = slab({ { 0.2, 0.3 }, { 0.12, 0.36 }, { -0.2, 0.36 }, { -0.28, 0.3 } }, -0.58, 0.05), n = 3, capTop = true, capBottom = true })
	def("greave", { rings = slab({ { 0.32, 0.3 }, { 0.1, 0.4 }, { -0.62, 0.42 }, { -0.72, 0.36 } }, -0.6, 0.05), n = 3, capTop = true, capBottom = true })
	def("pocket_welt", { rings = slab({ { 0.86, 0.02, 0.05 }, { 0.62, 0.02, 0.24 }, { 0.58, 0.015, 0.26 } }, -0.565, 0.012), n = 6, capTop = true, capBottom = true })
	def("pocket_welt_l", { rings = slab({ { 0.86, 0.02, -0.05 }, { 0.62, 0.02, -0.24 }, { 0.58, 0.015, -0.26 } }, -0.565, 0.012), n = 6, capTop = true, capBottom = true })
	def("fly_line", { rings = slab({ { 1.0, 0.014, -0.4 }, { 0.62, 0.014, -0.4 }, { 0.5, 0.014, -0.48 } }, -0.565, 0.01), n = 6, capTop = true, capBottom = true })
	def("knee_crease", { rings = slab({ { 0.06, 0.24 }, { 0.0, 0.3 }, { -0.04, 0.22 } }, -0.566, 0.01), n = 3, capTop = true, capBottom = true })
	def("pocket_cargo_l", { rings = { R(0.42, 0.02, 0.2, 0, -0.555), R(0.4, 0.035, 0.24, 0, -0.56), R(-0.12, 0.035, 0.24, 0, -0.56), R(-0.14, 0.02, 0.2, 0, -0.555) }, n = 6, capTop = true, capBottom = true })
	def("leg_stripe_l", { rings = { R(1.0, 0.02, 0.08, 0, -0.553), R(-0.78, 0.02, 0.08, 0, -0.553) }, n = 6, capTop = true, capBottom = true })
	def("leg_stripe", { rings = { R(1.0, 0.02, 0.08, 0, 0.553), R(-0.78, 0.02, 0.08, 0, 0.553) }, n = 6, capTop = true, capBottom = true })
	def("leg_wrap", { rings = band(0.35, -0.55, 0.565, 0.565, 0.03, 0, 4), n = 4 })
	-- shoes and boots: the foot is the bottom of the leg, the toe a little forward
	local function shoe(top: number, collar: number)
		local rings = {
			R(top, collar - 0.03, collar - 0.03), R(top - 0.012, collar, collar), R(top - 0.08, 0.56, 0.56),
		}
		if top > -0.4 then
			table.insert(rings, R(-0.5, 0.565, 0.57))
		end
		table.insert(rings, R(-0.7, 0.57, 0.62, -0.06))
		table.insert(rings, R(-0.84, 0.575, 0.67, -0.11))
		table.insert(rings, R(-0.93, 0.57, 0.68, -0.12))
		return { rings = rings, n = 3, capTop = true, capBottom = true, limb = "foot" }
	end
	LIMB = "foot"
	def("shoe", shoe(-0.58, 0.54))
	def("shoe_high", shoe(-0.38, 0.56))
	def("boot", shoe(0.02, 0.585))
	def("boot_knee", shoe(0.42, 0.6))
	def("shoe_low", { rings = { R(-0.78, 0.5, 0.5, -0.02), R(-0.8, 0.555, 0.6, -0.08), R(-0.88, 0.57, 0.66, -0.11), R(-0.94, 0.57, 0.68, -0.12) }, n = 4, capTop = true, capBottom = true })
	def("sole", { rings = { R(-0.9, 0.575, 0.69, -0.12), R(-0.92, 0.59, 0.705, -0.12), R(-1.0, 0.59, 0.705, -0.12), R(-1.02, 0.57, 0.685, -0.12) }, n = 4.5, capTop = true, capBottom = true })
	def("sole_thick", { rings = { R(-0.86, 0.58, 0.7, -0.12), R(-0.88, 0.6, 0.72, -0.12), R(-1.04, 0.6, 0.72, -0.12), R(-1.06, 0.58, 0.7, -0.12) }, n = 6, capTop = true, capBottom = true })
	def("boot_cuff", { rings = band(0.1, -0.08, 0.63, 0.63, 0.05, 0, 3.5), n = 3.5 })
	def("boot_cuff_knee", { rings = band(0.5, 0.3, 0.645, 0.645, 0.05, 0, 3.5), n = 3.5 })
	def("toecap", { rings = { R(-0.66, 0.4, 0.06, -0.66), R(-0.7, 0.5, 0.1, -0.7), R(-0.92, 0.52, 0.12, -0.72), R(-0.95, 0.44, 0.08, -0.7) }, n = 3, capTop = true, capBottom = true })
	def("shoe_strap", { rings = band(-0.7, -0.78, 0.6, 0.66, 0.03, -0.06, 4), n = 4 })
end
Outfit.SHAPES = SHAPES

-- ── the figure: every shape is drawn on the square R6 box, then pulled onto a shaped body ──
-- (broad shoulders, a chest, a narrower waist; arms and legs that taper; round, not square)
local function lerpKeys(keys: { { number } }, y: number, i: number): number
	if y >= keys[1][1] then
		return keys[1][i]
	end
	for k = 2, #keys do
		if y >= keys[k][1] then
			local a, b = keys[k - 1], keys[k]
			local t = (y - b[1]) / (a[1] - b[1])
			return b[i] + (a[i] - b[i]) * t
		end
	end
	return keys[#keys][i]
end
-- { y, width, depth } from the top down
local TORSO = { { 1.0, 1.0, 0.9 }, { 0.5, 0.98, 1.0 }, { -0.35, 0.84, 0.84 }, { -1.0, 0.95, 0.92 } }
local ARM = { { 0.6, 0.86, 0.86 }, { 0.0, 0.74, 0.74 }, { -1.0, 0.64, 0.64 } }
local LEG = { { 1.0, 0.92, 0.92 }, { 0.0, 0.8, 0.8 }, { -0.8, 0.7, 0.7 } }
local ROUND = { torso = 3.0, arm = 2.5, leg = 2.5, foot = 3.0, skirt = 3.4 }
local function onSurface(v: number, half: number, n: number): number
	local t = math.min(math.abs(v) / half, 0.97)
	return (1 - t ^ n) ^ (1 / n)
end
local function figure(limb: string, y: number): (number, number)
	if limb == "torso" then
		return lerpKeys(TORSO, y, 2), lerpKeys(TORSO, y, 3)
	elseif limb == "arm" then
		local f = lerpKeys(ARM, y, 2)
		return f, f
	elseif limb == "leg" then
		local f = lerpKeys(LEG, y, 2)
		return f, f
	elseif limb == "foot" then
		return 0.8, 0.82
	end
	return 1, 1
end
Outfit.figure = figure
-- a point of a flat detail (a pocket, a lapel): bent to lie on the round body, then shaped
local function bend(limb: string, x: number, z: number, front: boolean): (number, number)
	if limb == "torso" then
		if front then
			return x, z * onSurface(x, 1.08, 3)
		end
		return x * onSurface(z, 0.58, 3), z
	elseif limb == "arm" or limb == "leg" then
		if front then
			return x, z * onSurface(x, 0.57, 2.5)
		end
		return x * onSurface(z, 0.57, 2.5), z
	end
	return x, z
end

-- the shape's points and faces (cached)
local built: { [string]: any } = {}
function Outfit.shape(key: string): any
	if built[key] then
		return built[key]
	end
	local d = SHAPES[key]
	if not d then
		return nil
	end
	local seg = d.seg or 28
	local gap = d.gap
	local ringsOut = {}
	local pts = {}
	local lo, hi = V(math.huge, math.huge, math.huge), V(-math.huge, -math.huge, -math.huge)
	local count = if gap then seg + 1 else seg
	local rings = d.rings
	if ROUND[d.limb or "torso"] then
		rings = {}
		for i, r in d.rings do
			local q = d.rings[i - 1]
			if q then
				local steps = math.min(8, math.floor(math.abs(q.y - r.y) / 0.3))
				for k = 1, steps do
					local t = k / (steps + 1)
					table.insert(rings, {
						y = q.y + (r.y - q.y) * t, hw = q.hw + (r.hw - q.hw) * t, hd = q.hd + (r.hd - q.hd) * t,
						cz = q.cz + (r.cz - q.cz) * t, cx = q.cx + (r.cx - q.cx) * t, n = r.n, flat = r.flat and q.flat,
					})
				end
			end
			table.insert(rings, r)
		end
	end
	for i, r in rings do
		local ring = {}
		local limb = d.limb or "torso"
		local flat = r.flat == true or math.abs(r.cz) > 0.35 or math.abs(r.cx) > 0.35
		local n = r.n or d.n or 4
		if not flat and ROUND[limb] then
			n = math.min(n, ROUND[limb])
		end
		local e = 2 / n
		local fx, fz = figure(limb, r.y)
		for j = 0, count - 1 do
			local a
			if gap then
				-- an open loop: from beside the front, all the way round, to the other side of it
				a = math.pi / 2 + gap / 2 + (2 * math.pi - gap) * j / seg
			else
				a = 2 * math.pi * j / seg
			end
			local c, s = math.cos(a), math.sin(a)
			local x = math.sign(c) * math.abs(c) ^ e
			local z = math.sign(s) * math.abs(s) ^ e
			local k = 1
			if d.wob then
				-- folds in the cloth, deeper toward the hem
				local depth = math.clamp((rings[1].y - r.y) / 1.6, 0, 1)
				k = 1 + d.wob[1] * depth * math.sin(d.wob[2] * a + i * 0.6)
			end
			local px, pz = r.cx + r.hw * x * k, r.cz - r.hd * z * k
			if flat then
				px, pz = bend(limb, px, pz, math.abs(r.cz) >= math.abs(r.cx))
			end
			local p = V(px * fx, r.y, pz * fz)
			if d.turn then
				p = CFrame.Angles(0, math.rad(d.turn), 0) * p
			end
			if d.pitch then
				p = CFrame.Angles(math.rad(d.pitch), 0, 0) * p
			end
			table.insert(pts, p)
			lo = lo:Min(p)
			hi = hi:Max(p)
			ring[j + 1] = #pts
		end
		ringsOut[i] = ring
	end
	local quads = {}
	for i = 1, #ringsOut - 1 do
		local a, b = ringsOut[i], ringsOut[i + 1]
		local last = if gap then count - 1 else count
		for j = 1, last do
			local j2 = if j == count then 1 else j + 1
			table.insert(quads, { a[j], a[j2], b[j2], b[j] })
		end
	end
	local caps = {}
	local function cap(ring: { number }, top: boolean)
		local c = V(0, 0, 0)
		for _, idx in ring do
			c += pts[idx]
		end
		c /= #ring
		table.insert(pts, c)
		local ci = #pts
		local last = if gap then count - 1 else count
		for j = 1, last do
			local j2 = if j == count then 1 else j + 1
			if top then
				table.insert(caps, { ci, ring[j2], ring[j] })
			else
				table.insert(caps, { ci, ring[j], ring[j2] })
			end
		end
	end
	if d.capTop then
		cap(ringsOut[1], true)
	end
	if d.capBottom then
		cap(ringsOut[#ringsOut], false)
	end
	local out = { pts = pts, quads = quads, caps = caps, both = d.both == true, lo = lo, hi = hi, size = hi - lo, centre = (hi + lo) / 2 }
	built[key] = out
	return out
end

-- ── dressing a rig (R6Rig.build, server or client) ──────────────────────────
local WHITE = Color3.fromRGB(236, 236, 232)
local DARK = Color3.fromRGB(34, 34, 40)
local LEATHER = Color3.fromRGB(92, 62, 40)
local GOLD = Color3.fromRGB(212, 172, 72)
local STEEL = Color3.fromRGB(150, 156, 166)
local ROPE = Color3.fromRGB(196, 170, 120)
local FUR_LIGHT = Color3.fromRGB(214, 204, 186)
local FUR_DARK = Color3.fromRGB(70, 56, 46)
-- what things are made of: cloth is soft and matt (no plastic shine), leather has its grain,
-- armour is real metal that catches the light
local CLOTH = Enum.Material.Rubber
local LEATHER_MADE = {
	belt = true, belt_armour = true, shoe = true, shoe_high = true, boot = true, boot_knee = true, shoe_low = true, boot_cuff = true,
	boot_cuff_knee = true, glove = true, glove_long = true, strap_cross = true, strap_cross2 = true, pouch = true, cuirass_leather = true,
	pauldron_leather = true, book = true, shoe_strap = true, bracer = true, kneepad = true, leg_wrap = true, rope_belt = true,
}
local LEATHER_COAT = { coat = true, sleeve_long = true, collar_fold = true, lapel_l = true, lapel_r = true, cuff = true, tails_knee = true, tails_long = true }

local function shade(c: Color3, f: number): Color3
	return Color3.new(math.clamp(c.R * f, 0, 1), math.clamp(c.G * f, 0, 1), math.clamp(c.B * f, 0, 1))
end
local function luma(c: Color3): number
	return c.R * 0.3 + c.G * 0.59 + c.B * 0.11
end
Outfit.shade = shade

-- one piece on a limb: an invisible Part the size of the shape (scaled for the build), welded
-- to the limb; the client lays the mesh over it
local function piece(ctx: any, limb: BasePart, key: string, color: Color3, o: any?): BasePart?
	local s = Outfit.shape(key)
	if not s then
		return nil
	end
	o = o or {}
	local sx, sz = 1, 1
	if limb.Name == "Torso" then
		sx, sz = 1 + (ctx.pad or 0), 1 + 2 * (ctx.pad or 0)
	end
	local scale = V(sx, 1, sz)
	local p = Instance.new("Part")
	p.Name = "Fit_" .. key
	p.Size = (s.size * scale):Max(V(0.05, 0.05, 0.05))
	local turn = if o.turn then CFrame.Angles(0, math.rad(o.turn), 0) else CFrame.identity
	local centre = s.centre
	if o.shift and limb.Name == "Torso" then
		-- (moved over the torso: back onto the square box, moved, then onto the figure there)
		local fx0, fz0 = figure("torso", centre.Y)
		local raw = V(centre.X / fx0, centre.Y, centre.Z / fz0) + o.shift
		local fx1, fz1 = figure("torso", raw.Y)
		local bz = if math.abs(raw.Z) > 0.3 then onSurface(raw.X, 1.08, 3) / onSurface(centre.X / fx0, 1.08, 3) else 1
		centre = V(raw.X * fx1, raw.Y, raw.Z * fz1 * bz)
	elseif o.shift then
		centre += o.shift
	end
	p.CFrame = limb.CFrame * turn * CFrame.new(centre * scale)
	p.Color = color
	local metal = (o.reflect or 0) >= 0.15
	p.Material = o.material or (if metal then Enum.Material.Metal
		elseif LEATHER_MADE[key] or (ctx.leatherTop and LEATHER_COAT[key]) then Enum.Material.Leather
		else CLOTH)
	p.Reflectance = if metal then math.min(0.45, (o.reflect or 0) + 0.14) else (o.reflect or 0)
	if o.sway then
		p:SetAttribute("OutfitSway", o.sway) -- (cloth that swings: the client moves its mesh)
	end
	p.Transparency = 1
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Massless = true
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p:SetAttribute("OutfitShape", key)
	p:SetAttribute("Dressed", true) -- (Hunter/MeshLibrary leaves it alone)
	p:SetAttribute("KitOnly", true)
	if o.body then
		p:SetAttribute("OutfitBody", true) -- (its mesh takes the place of the square limb)
	end
	local w = Instance.new("WeldConstraint")
	w.Name = "Fit"
	w.Part0 = limb
	w.Part1 = p
	w.Parent = p
	p.Parent = ctx.model
	if CollectionService then pcall(function() CollectionService:AddTag(p, Outfit.TAG) end) end
	if Outfit.ready and onClient() then
		Outfit.dressPart(p)
	end
	return p
end
Outfit.piece = piece

local SIDES = { "Left", "Right" }

-- the modelled clothes (Hunter/Garb), when every piece of the look has a recipe
local function modelled(ctx: any, Looks: any): boolean
	local look = ctx.look
	local topDef = ctx.top
	local hwDef = Looks.find("HEADWEAR", look.headwear)
	local tier = ctx.tier or GarbSets.ARMOR_FLAGS[look.armor]
	if ctx.civilian then tier = nil end
	local set = tier or {}
	local gloved = look.gloves == "gauntlets" or look.gloves == "rune_gauntlets" or look.gloves == "claws" or look.gloves == "shade_claws" or look.gloves == "bracers" or look.gloves == "tor_bracers"
	local color = Looks.color("PALETTE", look.topColor)
	local top = GarbSets.top(topDef, {
		armoured = ctx.wornArmor ~= nil or ctx.armoured or (set.chest ~= nil and set.chest ~= "breast") or set.vest == true,
		noHood = hwDef ~= nil and hwDef.hidesHair == true and not ctx.civilian,
		bracers = set.bracers ~= nil or gloved, belt = set.belt ~= nil, color = color,
	})
	local bottom = GarbSets.bottom(ctx.bottom, { robed = topDef.robe ~= nil })
	local shoes = GarbSets.shoes(look.shoes)
	if set.chest then
		ctx.chestZ = -0.78 -- (what's worn on the chest sits on the plate)
	end
	if topDef.robe then ctx.robe = if topDef.robe == "knee" then 1 else 2 end
	ctx.model:SetAttribute("Outfit", 4)
	ctx.garb = true
	ctx.body = Garb.body(look.build, look.figure)
	-- the figure: a shaped body under the clothes (the square limbs go unseen once its mesh is up)
	local skin = { main = ctx.skin }
	Garb.put(ctx, ctx.parts.Torso, "body_torso", skin, { body = true })
	for _, side in { "Left", "Right" } do
		Garb.put(ctx, ctx.parts[side .. " Arm"], "body_arm", skin, { body = true })
		Garb.put(ctx, ctx.parts[side .. " Leg"], "body_leg", skin, { body = true })
	end
	for _, limb in ctx.parts do
		if limb.Name ~= "Head" then
			limb:SetAttribute("Dressed", true)
		end
	end
	-- the armour equipped on the Gear page, over them (or in the top's place): it takes the place of
	-- the look's own armour, and of a glove, a cape or greaves it has its own of
	local worn = ctx.wornArmor
	if worn then
		local has = function(pattern: string): boolean
			for _, r in worn.pieces do
				if string.find(r[1], pattern) then return true end
			end
			return false
		end
		worn.arms = has("bracer") or has("fist") or has("_arm$")
		worn.cape = has("cape")
		ctx.model:SetAttribute("WornArmor", ctx.wornArmorId or true)
		ctx.chestZ = -0.78
		if worn.arms then
			-- (a sleeve's own bracer or cuff would come through it)
			local keep = {}
			for _, r in top do
				if r[1] ~= "w_cuff" and r[1] ~= "a_bracer_leather" and r[1] ~= "w_wraps_arm" and r[1] ~= "w_cuff_fur" then table.insert(keep, r) end
			end
			top = keep
		end
	end
	if not (worn and worn.top) then
		Garb.wear(ctx, top)
	end
	if worn then
		Garb.wear(ctx, worn.pieces)
	end
	Garb.wear(ctx, bottom)
	Garb.wear(ctx, shoes)
	-- (what the limbs show with no meshes at all)
	ctx.parts.Torso.Color = ctx.col
	for _, side in { "Left", "Right" } do
		if ctx.top.sleeves ~= "none" and ctx.top.sleeves ~= "short" then
			ctx.parts[side .. " Arm"].Color = ctx.col
		end
		ctx.parts[side .. " Leg"].Color = ctx.bottomCol
	end
	return true
end

function Outfit.dress(ctx: any, Looks: any)
	if modelled(ctx, Looks) then
		return true
	end
	local model, parts = ctx.model, ctx.parts
	local torso: BasePart = parts.Torso
	local look = ctx.look
	local top = ctx.top
	local bottom = ctx.bottom
	local col, trim, skin = ctx.col, ctx.trim, ctx.skin
	local bcol = ctx.bottomCol
	model:SetAttribute("Outfit", 3)
	ctx.leatherTop = top.leather == true
	-- the figure itself: a shaped body under the clothes (the square limbs go unseen once a
	-- client has its mesh; the kit's own body meshes are not laid over them)
	piece(ctx, torso, "body_torso", skin, { body = true })
	for _, side in SIDES do
		piece(ctx, parts[side .. " Arm"], "body_arm", skin, { body = true })
		piece(ctx, parts[side .. " Leg"], "body_leg", skin, { body = true })
	end
	for _, limb in { torso, parts["Left Arm"], parts["Right Arm"], parts["Left Leg"], parts["Right Leg"] } do
		limb:SetAttribute("Dressed", true)
	end

	-- (under a cuirass the front of the top doesn't show)
	if ctx.armoured then
		top = table.clone(top)
		for _, k in { "buttons", "zips", "pockets", "pocket", "emblem", "badge", "letter", "print", "crest", "strings", "cross", "laces", "tie", "open", "straps", "apron", "tabard", "stole" } do
			top[k] = nil
		end
	end
	local hwDef = Looks.find("HEADWEAR", look.headwear)
	if top.hood and hwDef and hwDef.hidesHair and not ctx.civilian then
		top = table.clone(top)
		top.hood = nil
	end
	local tier = ctx.tier
	if tier then
		top = table.clone(top)
		if tier.belt then
			top.belt = nil
		end
		if tier.shoulders or tier.mantle or tier.fur then
			top.mantle, top.cloak, top.epaulettes = nil, nil, nil
		end
		if tier.gorget then
			top.collar = nil
		end
	end

	local mail = top.sleeves == "mail"
	local shirtCol = if top.shirt == "white" then WHITE elseif top.shirt == "black" then DARK elseif top.shirt == "col" then shade(col, 0.5) else trim
	local fur = if luma(col) > 0.55 then FUR_DARK else FUR_LIGHT
	local edge = shade(col, 0.78)

	-- ── the body ──
	local coatish = top.open or top.tails or top.coatSkirt or top.bulk or top.leather
	if top.robe then
		torso.Color = col
		piece(ctx, torso, "robe_top", col)
	elseif top.vest or top.waistcoat then
		torso.Color = col
		piece(ctx, torso, "shirt", if top.waistcoat then WHITE else trim)
		piece(ctx, torso, "vest", col)
		piece(ctx, torso, "placket", shade(col, 0.8))
		for k = 0, 3 do
			piece(ctx, torso, "button", GOLD, { shift = V(0, 0.55 - k * 0.38, -0.08), reflect = 0.15 })
		end
	elseif top.surcoat then
		torso.Color = STEEL
		piece(ctx, torso, "shirt", STEEL, { reflect = 0.1 })
		piece(ctx, torso, "tabard", col)
		piece(ctx, torso, "tabard_back", col)
	elseif coatish then
		torso.Color = col
		if top.open then
			piece(ctx, torso, "shirt", shirtCol)
		end
		piece(ctx, torso, "coat", col)
	else
		torso.Color = if mail then STEEL else col
		piece(ctx, torso, "shirt", torso.Color, { reflect = if mail then 0.1 else 0 })
	end
	-- (sculpted detail on every top: the yoke and seams in a shade of the cloth)
	if not top.robe and not top.surcoat and not ctx.armoured then
		local sc = shade(torso.Color, 0.86)
		local z = if coatish or top.vest or top.waistcoat then -0.075 else 0
		piece(ctx, torso, "yoke", shade(torso.Color, 0.93), { shift = V(0, 0, z) })
		if not top.open then
			piece(ctx, torso, "seam_l", sc, { shift = V(0, 0, z) })
			piece(ctx, torso, "seam_r", sc, { shift = V(0, 0, z) })
		end
		piece(ctx, torso, "back_seam", sc, { shift = V(0, 0, -z) })
		if top.tails or top.coatSkirt then
			piece(ctx, torso, "coat_vent", shade(torso.Color, 0.7))
		end
	end
	-- (the coat's front: open shows the shirt and lapels; closed shows its zip or buttons)
	if top.open and not top.robe then
		piece(ctx, torso, "open_front", shirtCol, { shift = V(0, 0, -0.045) })
		piece(ctx, torso, "lapel_l", edge, { shift = V(0, 0, -0.02) })
		piece(ctx, torso, "lapel_r", edge, { shift = V(0, 0, -0.02) })
	elseif top.zips and not top.robe then
		piece(ctx, torso, "zip", shade(col, 0.6), { shift = V(0, 0, -0.045) })
	end
	if top.buttons == "single" or top.buttons == "edge" then
		for k = 0, 3 do
			piece(ctx, torso, "button", if luma(col) > 0.5 then DARK else WHITE, { shift = V(0, 0.6 - k * 0.42, -0.05) })
		end
	elseif top.buttons == "double" then
		for _, x in { -0.3, 0.3 } do
			for k = 0, 2 do
				piece(ctx, torso, "button", GOLD, { shift = V(x, 0.5 - k * 0.42, -0.05), reflect = 0.15 })
			end
		end
	end
	if top.tie then
		piece(ctx, torso, "tie", if top.shirt == "white" or top.waistcoat then Color3.fromRGB(150, 34, 44) else shade(trim, 0.8), { shift = V(0, 0, if coatish then -0.05 else 0) })
	end
	if top.pocket then
		piece(ctx, torso, "pocket_kanga", shade(col, 0.9), { shift = V(0, 0, -0.01) })
	end
	if top.pockets then
		for _, x in { -0.5, 0.5 } do
			piece(ctx, torso, "pocket_chest", shade(col, 0.88), { shift = V(x, 0, if coatish then -0.045 else -0.005) })
		end
	end
	if top.emblem or top.badge or top.crest or top.cross or top.letter or top.print then
		piece(ctx, torso, "badge", trim, { shift = V(-0.45, 0, if coatish then -0.05 else 0) })
	end
	if top.straps then
		piece(ctx, torso, "strap_cross", LEATHER, { shift = V(0, 0, if coatish then -0.05 else 0) })
	end
	if top.apron then
		piece(ctx, torso, "apron", if luma(col) > 0.7 then DARK else WHITE)
	end
	if top.tabard then
		piece(ctx, torso, "tabard", trim)
	end
	if top.stole then
		piece(ctx, torso, "stole_l", trim)
		piece(ctx, torso, "stole_r", trim)
	end
	if top.bands then
		piece(ctx, torso, "bands_puffer", shade(col, 0.92))
		piece(ctx, torso, "bands_puffer2", shade(col, 0.92))
	end
	-- the hem: a belt or sash where there is one, a ribbed band on knits
	local belt = top.belt
	if belt == "sash" then
		piece(ctx, torso, "sash", trim)
		piece(ctx, torso, "sash_knot", trim)
	elseif belt == "rope" then
		piece(ctx, torso, "rope_belt", ROPE)
	elseif belt then
		piece(ctx, torso, "belt", if luma(col) < 0.2 then Color3.fromRGB(60, 44, 34) else DARK)
		piece(ctx, torso, "buckle", GOLD, { reflect = 0.2 })
	elseif (top.rib or top.hood or top.colorblock or top.id == "tracksuit" or top.id == "longsleeve" or top.id == "turtleneck") and not top.robe then
		piece(ctx, torso, "hem_rib", shade(col, 0.82))
	end
	-- the neck: a collar, a hood lying on the back
	local collar = top.collar
	if top.highNeck then
		piece(ctx, torso, "turtleneck", col)
	elseif collar == "mandarin" or collar == "rib" then
		piece(ctx, torso, "collar_stand", if collar == "rib" then shade(col, 0.8) else edge)
	elseif collar == "high" then
		piece(ctx, torso, "collar_high", edge)
	elseif collar == "flare" then
		piece(ctx, torso, "collar_flare", trim)
	elseif collar == "fur" then
		piece(ctx, torso, "collar_fur", fur)
	elseif collar == "sailor" then
		piece(ctx, torso, "collar_sailor", Color3.fromRGB(40, 56, 110))
		piece(ctx, torso, "collar_fold", WHITE)
	elseif collar == "hanbok" then
		piece(ctx, torso, "collar_fold", WHITE)
	elseif collar then
		piece(ctx, torso, "collar_fold", if top.open then edge else shade(col, 0.9))
	end
	if top.hood then
		piece(ctx, torso, "hood_down", shade(col, 0.95))
	end
	if top.mantle or top.cloak then
		piece(ctx, torso, "mantle", shade(col, 0.82))
	end
	if top.epaulettes then
		for _, x in { -0.78, 0.78 } do
			piece(ctx, torso, "epaulette", GOLD, { shift = V(x, 0, 0), reflect = 0.15 })
		end
	end

	-- ── the sleeves ──
	local sleeveCol = if top.sleeveTrim or top.vest then trim elseif mail then STEEL else col
	if top.waistcoat then
		sleeveCol = WHITE
	end
	local cuffCol = if top.cuffs == "trim" or top.cuffs == "rune" then trim
		elseif top.cuffs == "white" then WHITE
		else shade(sleeveCol, 0.8)
	local underArmour = (ctx.armoured or ctx.tier ~= nil) and (top.sleeves == "none" or top.sleeves == "short" or top.sleeves == "rolled")
	if underArmour then
		sleeveCol = shade(col, 0.66) -- (armour is worn over a full undersuit)
	end
	for _, side in SIDES do
		local arm: BasePart = parts[side .. " Arm"]
		local s = if underArmour then "long" else top.sleeves
		if s == "none" then
			arm.Color = skin
		elseif s == "short" then
			arm.Color = skin
			piece(ctx, arm, "sleeve_short", col)
		elseif s == "rolled" then
			arm.Color = skin
			piece(ctx, arm, "sleeve_rolled", sleeveCol)
			piece(ctx, arm, "sleeve_roll", shade(sleeveCol, 0.9))
		elseif s == "bell" or s == "layered" then
			arm.Color = sleeveCol
			piece(ctx, arm, "sleeve_bell", col)
			ctx.sleeved[side] = true
		elseif s == "wide" then
			arm.Color = col
			piece(ctx, arm, "sleeve_wide", col)
			piece(ctx, arm, "cuff_wide", cuffCol)
			ctx.sleeved[side] = true
		elseif s == "puffy" then
			arm.Color = col
			piece(ctx, arm, "sleeve_puffy", col)
			ctx.sleeved[side] = true
		else -- long, mail
			arm.Color = sleeveCol
			piece(ctx, arm, "sleeve_long", sleeveCol, { reflect = if mail then 0.1 else 0 })
			if top.cuffs == "fur" then
				piece(ctx, arm, "cuff_fur", fur)
			elseif top.cuffs or top.rib or top.id == "tracksuit" or top.id == "hoodie" then
				piece(ctx, arm, "cuff", cuffCol)
			end
			ctx.sleeved[side] = true
		end
		arm.Material = CLOTH
	end
	torso.Material = CLOTH

	-- ── the coat's tails and a robe's skirt (on the legs, so they move with them) ──
	local function onLegs(key: string, c: Color3, o: any?)
		for _, side in SIDES do
			piece(ctx, parts[side .. " Leg"], key, c, o)
		end
	end
	local robeLen = 0
	if top.robe then
		local key = if top.robe == "knee" then "robe_knee" elseif top.robe == "split" then "tails_long" else "robe_long"
		onLegs(key, col)
		robeLen = if top.robe == "knee" then 1.1 else 1.95
	elseif top.tails == "tatter" then
		onLegs("tails_tatter", shade(col, 0.95))
	elseif top.tails == "knee" or top.coatSkirt == "knee" then
		onLegs("tails_knee", col)
	elseif top.tails == "ankle" or top.coatSkirt == "long" then
		onLegs("tails_long", col)
	end
	ctx.robe = math.max(ctx.robe or 0, robeLen)

	-- ── the bottoms ──
	local b = bottom
	-- (the seat: over the hip joints, so a stride never opens a gap)
	piece(ctx, torso, "hips", if robeLen > 0 then col else bcol)
	for _, side in SIDES do
		local leg: BasePart = parts[side .. " Leg"]
		local o = if side == "Left" then -1 else 1
		leg.Material = CLOTH
		if b.short then
			leg.Color = skin
			piece(ctx, leg, "shorts", bcol)
		elseif b.skirt == "pleat" then
			leg.Color = skin
			if robeLen == 0 then
				piece(ctx, leg, "skirt_pleat", bcol)
			end
		elseif b.skirt == "long" then
			leg.Color = shade(bcol, 0.9)
			if robeLen == 0 then
				piece(ctx, leg, "skirt_long", bcol)
			end
		elseif b.robe then
			leg.Color = shade(bcol, 0.85)
			if robeLen == 0 then
				local key = if b.robe == "floor" then "robe_floor" elseif b.robe == "split" then "tails_long" else "robe_long"
				piece(ctx, leg, key, bcol)
				if b.robe == "split" then
					piece(ctx, leg, "pants", shade(bcol, 0.6))
				end
			else
				piece(ctx, leg, "pants", shade(bcol, 0.85))
			end
		else
			leg.Color = bcol
			local key = if b.wide or b.hakama then "pants_wide" elseif b.cuffs then "pants_cuffed" else "pants"
			piece(ctx, leg, key, bcol, { reflect = if b.plates then 0.05 else 0 })
			if b.cuffs then
				piece(ctx, leg, "leg_cuff", shade(bcol, 0.78))
			end
		end
		if not b.short and not b.skirt and not b.robe and not b.plates then
			local dc = shade(bcol, 0.78)
			piece(ctx, leg, if o < 0 then "pocket_welt_l" else "pocket_welt", dc)
			piece(ctx, leg, "knee_crease", shade(bcol, 0.9))
			if o > 0 then
				piece(ctx, leg, "fly_line", dc)
			end
		end
		if b.pockets and not b.skirt then
			piece(ctx, leg, if o < 0 then "pocket_cargo_l" else "pocket_cargo", shade(bcol, 0.85))
		end
		if b.kneepads then
			piece(ctx, leg, "kneepad", DARK)
		end
		if b.plates then
			piece(ctx, leg, "greave", STEEL, { reflect = 0.15 })
		end
		if b.stripes then
			piece(ctx, leg, if o < 0 then "leg_stripe_l" else "leg_stripe", trim)
		end
		if b.wraps or b.straps then
			piece(ctx, leg, "leg_wrap", shade(bcol, 1.3))
		end
		if b.mail then
			piece(ctx, leg, "skirt_mail", STEEL, { reflect = 0.12 })
		end
		if b.tassets then
			piece(ctx, leg, "skirt_mail", STEEL, { reflect = 0.15 })
		end
	end

	-- ── the shoes ──
	local shoe = Looks.find("SHOES", look.shoes) or Looks.SHOES[1]
	local id = shoe.id
	local sc = if id == "sneakers" or id == "hightops" then Color3.fromRGB(232, 232, 228)
		elseif id == "sandals" then Color3.fromRGB(120, 86, 56)
		elseif shoe.metal then STEEL
		elseif shoe.wood then Color3.fromRGB(150, 110, 70)
		elseif shoe.trimSole then Color3.fromRGB(40, 42, 50)
		elseif shoe.loafer or shoe.knee then Color3.fromRGB(58, 38, 28)
		elseif shoe.tabi then Color3.fromRGB(34, 34, 40)
		elseif shoe.curled then shade(col, 0.7)
		else Color3.fromRGB(30, 28, 28)
	local soleCol = if id == "sneakers" or id == "hightops" or id == "runners" then WHITE
		elseif shoe.trimSole then trim
		elseif shoe.wood then Color3.fromRGB(120, 86, 52)
		else shade(sc, 0.55)
	for _, side in SIDES do
		local leg: BasePart = parts[side .. " Leg"]
		local key = if shoe.knee then "boot_knee"
			elseif shoe.tall then "boot"
			elseif shoe.high then "shoe_high"
			elseif shoe.low then "shoe_low"
			else "shoe"
		if id ~= "sandals" and id ~= "geta" then
			piece(ctx, leg, key, sc, { reflect = if shoe.metal then 0.15 elseif id == "dress" or id == "loafers" then 0.08 else 0 })
		end
		piece(ctx, leg, if shoe.wood or shoe.metal then "sole_thick" else "sole", soleCol)
		if id == "sandals" or id == "geta" then
			piece(ctx, leg, "shoe_low", skin)
			piece(ctx, leg, "shoe_strap", if shoe.wood then Color3.fromRGB(160, 30, 36) else sc)
		end
		if id == "hightops" then
			piece(ctx, leg, "leg_cuff", trim, { shift = V(0, -0.1, 0) })
		end
		if shoe.metal then
			piece(ctx, leg, "toecap", shade(sc, 1.15), { reflect = 0.2 })
		end
		if shoe.furCuff then
			piece(ctx, leg, "boot_cuff_knee", FUR_LIGHT:Lerp(sc, 0.3))
		elseif shoe.knee then
			piece(ctx, leg, "boot_cuff_knee", shade(sc, 0.8))
		elseif shoe.tall then
			piece(ctx, leg, "boot_cuff", shade(sc, 0.8))
		end
	end
	return true
end

-- ── capes and cloaks: a draped fall of cloth from the shoulders, swinging as you move ──
do
	LIMB = "cape"
	local function cape(bottom: number, flare: number, fold: number)
		return {
			rings = hemDown({ R(1.04, 0.9, 0.6, 0.02), R(0.8, 1.0, 0.66, 0.03), R(0.2, 1.06 + flare * 0.3, 0.72, 0.06),
				R(bottom * 0.5, 1.1 + flare * 0.6, 0.78, 0.1), R(bottom, 1.14 + flare, 0.84, 0.14) }, 0.03, 0.1),
			n = 2.6, gap = 3.7, both = true, wob = { fold, 9 },
		}
	end
	def("cape_half", cape(-0.7, 0.04, 0.03))
	def("cape", cape(-2.0, 0.12, 0.04))
	def("cape_long", cape(-2.75, 0.2, 0.05))
	def("cape_tatter", cape(-2.3, 0.14, 0.09))
	def("cape_clasp", { rings = { R(1.0, 0.03, 0.02, -0.56, 0.62), R(0.96, 0.11, 0.05, -0.58, 0.62), R(0.8, 0.11, 0.05, -0.58, 0.62), R(0.76, 0.03, 0.02, -0.56, 0.62) }, n = 2, capTop = true, capBottom = true, limb = "torso" })
	def("cape_clasp_l", { rings = { R(1.0, 0.03, 0.02, -0.56, -0.62), R(0.96, 0.11, 0.05, -0.58, -0.62), R(0.8, 0.11, 0.05, -0.58, -0.62), R(0.76, 0.03, 0.02, -0.56, -0.62) }, n = 2, capTop = true, capBottom = true, limb = "torso" })
	def("cape_yoke", { rings = band(1.08, 0.86, 1.0, 0.62, 0.05, 0.02, 2.8), n = 2.8, limb = "torso" })
end
local CAPES = {
	cape = { "cape" }, long_cape = { "cape_long" }, half_cape = { "cape_half" }, tattered = { "cape_tatter" },
	hooded_cloak = { "cape_long", hood = true }, hood_cloak = { "cape", hood = true }, fur_cape = { "cape", fur = true },
	war_cape = { "cape_long", fur = true }, rune_cape = { "cape", trim = true }, star_cloak = { "cape_long", trim = true },
	shade_shroud = { "cape_tatter", hood = true }, feather_cloak = { "cape_long", fur = true }, dawn_cape = { "cape_long", trim = true },
}
function Outfit.back(ctx: any): boolean
	do
		if ctx.wornArmor and ctx.wornArmor.cape and string.find(ctx.look.back or "", "cape") then return true end
		local r = GarbSets.back(ctx.look.back or "none", ctx.look.headwear)
		if r then
			ctx.body = ctx.body or Garb.body(ctx.look.build, ctx.look.figure)
			Garb.wear(ctx, r)
			return true
		end
	end
	local id = ctx.look.back or "none"
	if id == "none" then
		return true
	end
	local c = CAPES[id]
	if not c then
		return false -- (a pack, a quiver, a weapon, wings: the old parts draw those)
	end
	local torso: BasePart = ctx.parts.Torso
	local col = ctx.backCol or ctx.col
	piece(ctx, torso, c[1], col, { sway = 1 })
	piece(ctx, torso, "cape_yoke", shade(col, 0.85))
	piece(ctx, torso, "cape_clasp", GOLD, { reflect = 0.2 })
	piece(ctx, torso, "cape_clasp_l", GOLD, { reflect = 0.2 })
	if c.hood and not (ctx.look.headwear and string.find(ctx.look.headwear, "hood")) then
		piece(ctx, torso, "hood_down", shade(col, 0.92))
	end
	if c.fur then
		piece(ctx, torso, "collar_fur", FUR_LIGHT)
	end
	return true
end

-- ── gloves: the arm's end in the glove's colour ──
local GLOVE_COLORS = {
	gloves = { 30, 28, 30 }, leather = { 92, 60, 38 }, fingerless = { 34, 32, 36 }, work = { 186, 160, 110 },
	silk = { 242, 242, 238 }, medical = { 200, 222, 240 }, wraps = { 232, 224, 204 }, long = { 26, 24, 30 },
	mage = { 40, 34, 60 }, claws = { 36, 34, 40 }, shade_claws = { 26, 22, 34 }, ward_gloves = { 244, 242, 236 },
}
function Outfit.gloves(ctx: any): boolean
	do
		if ctx.wornArmor and ctx.wornArmor.arms and string.find(ctx.look.gloves or "", "bracer") then return true end
		local r = GarbSets.gloves(ctx.look.gloves or "none")
		if r then
			ctx.body = ctx.body or Garb.body(ctx.look.build, ctx.look.figure)
			Garb.wear(ctx, r)
			return true
		end
	end
	local g = ctx.look.gloves or "none"
	local gc = GLOVE_COLORS[g]
	local color = if gc then Color3.fromRGB(gc[1], gc[2], gc[3]) else DARK
	for _, side in SIDES do
		local arm: BasePart = ctx.parts[side .. " Arm"]
		local covers = true
		if g == "none" then
			covers = false
		elseif g == "bracers" then
			covers = false
			piece(ctx, arm, "bracer", LEATHER)
			piece(ctx, arm, "bracer_rim", shade(LEATHER, 0.7))
		elseif g == "gauntlets" or g == "rune_gauntlets" or g == "claws" or g == "shade_claws" then
			local clawed = g == "claws" or g == "shade_claws"
			piece(ctx, arm, "gauntlet", if clawed then color else ctx.armorCol, { reflect = 0.18 })
			piece(ctx, arm, "bracer_rim", if g == "gauntlets" then shade(ctx.armorCol, 1.2) else ctx.trim, { reflect = 0.2 })
		elseif g == "long" then
			piece(ctx, arm, "glove_long", color)
		else
			piece(ctx, arm, "glove", color)
			if g == "mage" or g == "ward_gloves" or g == "leather" or g == "work" then
				piece(ctx, arm, "cuff", if g == "mage" then ctx.trim elseif g == "ward_gloves" then GOLD else shade(color, 0.8), { shift = V(0, 0.12, 0) })
			end
		end
		ctx.gloved[side] = covers
	end
	return true
end

-- ── armour: the class rank sets and the plain armours, as fitted meshes ──────
do
	LIMB = "torso"
	local function cuirass(t: number, chest: number, bottom: number)
		local w, d = 1 + t, 0.5 + t
		return hemDown({
			R(1.0, 0.44, 0.34), R(1.06, 0.5, 0.38), R(1.08, 0.66, 0.46),
			R(1.05, 0.9, d - 0.05), R(0.95, w - 0.03, d - 0.01), R(0.6, w, d + chest),
			R(0.15, w - 0.01, d + chest * 0.7), R(-0.35, w - 0.05, d + chest * 0.2), R(bottom, w - 0.02, d),
		}, 0.05, 0.1)
	end
	def("cuirass", { rings = cuirass(0.15, 0.05, -0.7), n = 4.2 })
	def("cuirass_muscle", { rings = cuirass(0.16, 0.11, -0.72), n = 3.6 })
	def("cuirass_leather", { rings = cuirass(0.13, 0.04, -0.68), n = 4.8 })
	def("cuirass_rim", { rings = band(-0.6, -0.76, 1.17, 0.67, 0.05, 0, 4.2), n = 4.2 })
	def("breastplate", { rings = slab({ { 0.92, 0.6 }, { 0.75, 0.86 }, { 0.2, 0.92 }, { -0.25, 0.8 }, { -0.32, 0.6 } }, -0.66, 0.07), n = 2.6, capTop = true, capBottom = true })
	def("chest_ridge", { rings = slab({ { 0.95, 0.04 }, { 0.3, 0.06 }, { -0.6, 0.04 } }, -0.725, 0.03), n = 3, capTop = true, capBottom = true })
	def("gorget", { rings = hemDown({ R(1.3, 0.5, 0.4, 0.02), R(1.22, 0.56, 0.45, 0.02), R(1.05, 0.72, 0.55), R(0.92, 0.86, 0.62) }, 0.04, 0.1), n = 3.4 })
	def("core_gem", { rings = { R(0.42, 0.01, 0.01, -0.73), R(0.3, 0.13, 0.05, -0.74), R(0.18, 0.01, 0.01, -0.73) }, n = 1, capTop = true, capBottom = true })
	def("buckle_big", { rings = { R(-0.6, 0.12, 0.02, -0.66), R(-0.62, 0.2, 0.05, -0.67), R(-0.94, 0.2, 0.05, -0.67), R(-0.96, 0.12, 0.02, -0.66) }, n = 3, capTop = true, capBottom = true })
	def("belt_armour", { rings = band(-0.66, -0.92, 1.19, 0.69, 0.06, 0, 4.4), n = 4.4 })
	def("pouch", { rings = { R(-0.68, 0.14, 0.1, -0.64), R(-0.7, 0.17, 0.12, -0.65), R(-1.02, 0.17, 0.12, -0.65), R(-1.04, 0.14, 0.1, -0.64) }, n = 5, capTop = true, capBottom = true })
	def("book", { rings = { R(-0.62, 0.05, 0.18, 0, 1.2), R(-0.64, 0.08, 0.22, 0, 1.22), R(-1.06, 0.08, 0.22, 0, 1.22), R(-1.08, 0.05, 0.18, 0, 1.2) }, n = 8, capTop = true, capBottom = true })
	def("strap_cross2", { rings = slab({ { 1.0, 0.07, 0.62 }, { 0.0, 0.07, 0 }, { -0.85, 0.07, -0.55 } }, -0.67, 0.02), n = 6, capTop = true, capBottom = true })
	def("vest_tac", { rings = cuirass(0.14, 0.03, -0.82), n = 5.5 })
	-- on the arms: pauldrons over the shoulder, bracers on the forearm
	LIMB = "arm"
	def("pauldron", { rings = hemDown({ R(1.3, 0.1), R(1.26, 0.3), R(1.16, 0.48), R(1.0, 0.58), R(0.78, 0.6) }, 0.05, 0.12), n = 2.2, capTop = true })
	def("pauldron_low", { rings = hemDown({ R(0.84, 0.55, 0.55), R(0.78, 0.63, 0.62), R(0.56, 0.65, 0.63) }, 0.05, 0.1), n = 2.3 })
	def("pauldron_round", { rings = hemDown({ R(1.2, 0.18), R(1.16, 0.4), R(1.06, 0.58), R(0.82, 0.64) }, 0.05, 0.1), n = 2.2, capTop = true })
	def("pauldron_leather", { rings = hemDown({ R(1.14, 0.2), R(1.12, 0.42, 0.46), R(1.02, 0.6, 0.62), R(0.72, 0.64, 0.64) }, 0.04, 0.1), n = 3.4, capTop = true })
	def("pauldron_wing_r", { rings = slab({ { 1.95, 0.02, 0.62 }, { 1.7, 0.1, 0.55 }, { 1.35, 0.16, 0.42 }, { 1.12, 0.2, 0.3 } }, 0.15, 0.05), n = 3, capTop = true, capBottom = true })
	def("pauldron_wing_l", { rings = slab({ { 1.95, 0.02, -0.62 }, { 1.7, 0.1, -0.55 }, { 1.35, 0.16, -0.42 }, { 1.12, 0.2, -0.3 } }, 0.15, 0.05), n = 3, capTop = true, capBottom = true })
	def("bracer", { rings = band(-0.12, -0.72, 0.6, 0.6, 0.05, 0, 3.6), n = 3.6 })
	def("bracer_rim", { rings = band(-0.08, -0.17, 0.63, 0.63, 0.03, 0, 3.6), n = 3.6 })
	def("bracer_wrap", { rings = band(-0.2, -0.7, 0.575, 0.575, 0.03, 0, 3), n = 3, wob = { 0.02, 6 } })
	-- on the legs: greaves, knee guards, tassets hanging from the belt
	LIMB = "leg"
	def("kneecop", { rings = { R(0.3, 0.2, 0.04, -0.6), R(0.22, 0.34, 0.12, -0.62), R(-0.06, 0.36, 0.14, -0.62), R(-0.16, 0.22, 0.06, -0.6) }, n = 2.4, capTop = true, capBottom = true })
	def("tasset", { rings = hemDown({ R(1.04, 0.6, 0.6), R(0.7, 0.66, 0.66), R(0.3, 0.7, 0.7) }, 0.04, 0.1), n = 4, gap = 2.4, both = true, limb = "skirt" })
end

-- the plain armours (Looks.ARMOR without a tier set) as sets of the same pieces
local PLAIN_ARMOR = {
	vest = { vest = true }, harness = { straps = 2 }, leather_armor = { chest = "leather", shoulders = "leather", bracers = "leather" },
	shadow_leather = { chest = "shadow", straps = 1 }, archer_guard = { one = true, shoulders = "leather", bracers = "leather" },
	mage_bracers = { bracers = "rune" }, cloak = { mantle = "cloth" }, pauldrons = { shoulders = "plate" },
	single_pauldron = { one = true, shoulders = "plate" }, breastplate = { chest = "breast" }, chainmail = { chest = "mail" },
	brigandine = { chest = "brigandine", belt = "plain" }, scale = { chest = "brigandine", shoulders = "plate" },
	plate = { chest = "plate", shoulders = "plate", gorget = true }, heavy = { chest = "plate", shoulders = "layered", gorget = true, greaves = "plate", tassets = "plate" },
	full_plate = { chest = "plate", shoulders = "layered", gorget = true, greaves = "plate", tassets = "plate", bracers = "plate" },
	holy_plate = { chest = "ornate", sun = true, shoulders = "round", gorget = true, trim = "metal" }, spiked = { chest = "plate", shoulders = "winged" },
	dragon_scale = { chest = "muscle", shoulders = "layered", trim = "metal" }, bone = { chest = "leather", shoulders = "round" },
}

function Outfit.armor(ctx: any, Looks: any): boolean
	do
		if ctx.wornArmor then return true end
		local r = GarbSets.armor(Looks.find("ARMOR", ctx.look.armor) or { id = "none" })
		if r then
			ctx.body = ctx.body or Garb.body(ctx.look.build, ctx.look.figure)
			Garb.wear(ctx, r)
			return true
		end
	end
	local look = ctx.look
	local adef = Looks.find("ARMOR", look.armor)
	local set = if adef and adef.set then adef.set elseif adef then PLAIN_ARMOR[adef.id] else nil
	if not set then
		return adef == nil or adef.id == "none"
	end
	local parts = ctx.parts
	local torso: BasePart = parts.Torso
	local ac = ctx.armorCol
	local trimC = if set.trim then ctx.trim else shade(ac, 1.25)
	local metal = { reflect = 0.18 }
	local leatherC = Color3.fromRGB(96, 64, 42)
	-- the chest
	local chest = set.chest
	if chest == "leather" or chest == "shadow" then
		piece(ctx, torso, "cuirass_leather", if chest == "shadow" then shade(ac, 0.7) else (if luma(ac) > 0.45 then leatherC else ac))
	elseif chest == "mail" then
		piece(ctx, torso, "cuirass_leather", STEEL, { reflect = 0.12 })
	elseif chest == "breast" then
		piece(ctx, torso, "breastplate", ac, metal)
	elseif chest == "muscle" or chest == "ornate" then
		piece(ctx, torso, "cuirass_muscle", ac, metal)
		piece(ctx, torso, "chest_ridge", shade(ac, 1.2), metal)
	elseif chest then -- plate, brigandine
		piece(ctx, torso, "cuirass", ac, metal)
		if chest == "brigandine" then
			for _, x in { -0.55, 0.55 } do
				for k = 0, 3 do
					piece(ctx, torso, "button", GOLD, { shift = V(x, 0.62 - k * 0.38, -0.15), reflect = 0.2 })
				end
			end
		end
	end
	if chest and chest ~= "breast" and chest ~= "mail" then
		piece(ctx, torso, "cuirass_rim", trimC, metal)
	end
	if chest then
		ctx.chestZ = -(0.5 + (ctx.pad or 0)) - 0.17 -- (what's worn on the chest sits on the plate)
	end
	if set.vest then
		piece(ctx, torso, "vest_tac", Color3.fromRGB(52, 58, 50))
		for _, x in { -0.5, 0.5 } do
			piece(ctx, torso, "pocket_chest", Color3.fromRGB(44, 50, 42), { shift = V(x, -0.1, -0.1) })
		end
	end
	if set.core or set.sun then
		piece(ctx, torso, "core_gem", if set.sun then GOLD else trimC, { reflect = 0.3 })
	end
	if set.gorget then
		piece(ctx, torso, "gorget", shade(ac, 1.08), metal)
	end
	if set.fur then
		piece(ctx, torso, "collar_fur", FUR_LIGHT)
	end
	if set.mantle then
		piece(ctx, torso, "mantle", shade(ctx.col, 0.8))
	end
	local straps = tonumber(set.straps) or 0
	if straps >= 1 then
		piece(ctx, torso, "strap_cross", leatherC, { shift = V(0, 0, -0.07) })
	end
	if straps >= 2 then
		piece(ctx, torso, "strap_cross2", leatherC)
	end
	-- the belt
	local belt = set.belt
	if belt then
		piece(ctx, torso, "belt_armour", if belt == "ornate" then shade(ac, 0.8) else leatherC, if belt == "ornate" then metal else nil)
		piece(ctx, torso, if belt == "ornate" then "buckle_big" else "buckle", if belt == "ornate" then trimC else GOLD, { reflect = 0.25 })
		if belt == "pouches" then
			for _, x in { -0.62, 0.62 } do
				piece(ctx, torso, "pouch", shade(leatherC, 0.9), { shift = V(x, 0, 0) })
			end
		elseif belt == "book" then
			piece(ctx, torso, "book", Color3.fromRGB(90, 40, 46))
		end
	end
	-- the shoulders and arms
	local sh = set.shoulders
	for _, side in SIDES do
		local arm: BasePart = parts[side .. " Arm"]
		local o = if side == "Left" then -1 else 1
		local one = set.one and side == "Right"
		if sh and not one then
			if sh == "leather" then
				piece(ctx, arm, "pauldron_leather", if luma(ac) > 0.45 then leatherC else ac)
			elseif sh == "round" then
				piece(ctx, arm, "pauldron_round", ac, metal)
			else
				piece(ctx, arm, "pauldron", ac, metal)
				if sh == "layered" or sh == "winged" then
					piece(ctx, arm, "pauldron_low", shade(ac, 0.86), metal)
				end
				if sh == "winged" then
					piece(ctx, arm, if o < 0 then "pauldron_wing_l" else "pauldron_wing_r", trimC, { reflect = 0.2 })
				end
			end
		end
		local br = set.bracers
		if br then
			if br == "wrap" then
				piece(ctx, arm, "bracer_wrap", Color3.fromRGB(220, 214, 196))
			else
				piece(ctx, arm, "bracer", if br == "leather" then leatherC else ac, if br == "leather" then nil else metal)
				piece(ctx, arm, "bracer_rim", if br == "rune" then trimC else shade(ac, 1.2), metal)
			end
		end
	end
	-- the legs
	for _, side in SIDES do
		local leg: BasePart = parts[side .. " Leg"]
		if set.greaves then
			piece(ctx, leg, "greave", if set.greaves == "leather" then leatherC else ac, if set.greaves == "leather" then nil else metal)
		end
		if set.greaves or set.knees then
			piece(ctx, leg, "kneecop", if set.knees and not set.greaves then Color3.fromRGB(40, 40, 46) else shade(ac, 1.12), metal)
		end
		if set.tassets then
			piece(ctx, leg, "tasset", if set.tassets == "leather" then leatherC else shade(ac, 0.95), if set.tassets == "leather" then nil else metal)
		end
	end
	return true
end

-- ── headwear: hoods, helmets, crowns, caps and hats, fitted to the round head ──
-- (head-local: the head's centre is 0, its top about 0.63, the eyes at about y -0.03, front -Z)
do
	LIMB = "head"
	local function dome(bottom: number, w: number, top: number)
		return { R(bottom, w, w), R(bottom + 0.25, w, w), R(top - 0.22, w * 0.9, w * 0.9), R(top - 0.07, w * 0.58, w * 0.58), R(top, w * 0.18, w * 0.18) }
	end
	def("hood_up", { rings = hemUp({ R(0.98, 0.16, 0.18, 0.12), R(0.92, 0.42, 0.44, 0.08), R(0.72, 0.68, 0.7, 0.04), R(0.35, 0.78, 0.78, 0.04), R(-0.1, 0.8, 0.8, 0.06), R(-0.55, 0.84, 0.82, 0.1), R(-0.75, 0.9, 0.86, 0.12) }, 0.05, 0.12), n = 2.4, gap = 1.9, both = true, capTop = true })
	def("hood_peak", { rings = { R(1.22, 0.04, 0.04, 0.5), R(1.08, 0.2, 0.22, 0.3), R(0.92, 0.44, 0.46, 0.12), R(0.72, 0.68, 0.7, 0.05), R(0.35, 0.78, 0.78, 0.04), R(-0.1, 0.8, 0.8, 0.06), R(-0.55, 0.84, 0.82, 0.1), R(-0.75, 0.9, 0.86, 0.12) }, n = 2.4, gap = 1.9, both = true, capTop = true })
	def("cowl_wrap", { rings = band(-0.12, -0.5, 0.71, 0.71, 0.05, 0, 2.4), n = 2.4 })
	def("veil", { rings = hemDown({ R(0.78, 0.5, 0.5, 0.06), R(0.62, 0.7, 0.7, 0.06), R(0.2, 0.76, 0.76, 0.08), R(-0.5, 0.82, 0.8, 0.14), R(-0.95, 0.88, 0.84, 0.18) }, 0.03, 0.1), n = 2.4, gap = 2.2, both = true, capTop = true })
	def("helm_dome", { rings = hemDown(dome(0.12, 0.72, 0.86), 0.05, 0.1), n = 2.3, capTop = true })
	def("helm_full", { rings = { R(0.86, 0.14), R(0.82, 0.48), R(0.68, 0.7), R(0.4, 0.75), R(-0.3, 0.75), R(-0.62, 0.72), R(-0.7, 0.66) }, n = 2.6, capTop = true, capBottom = true })
	def("visor_slit", { rings = slab({ { 0.12, 0.46 }, { -0.0, 0.5 }, { -0.06, 0.46 } }, -0.735, 0.03), n = 4, capTop = true, capBottom = true })
	def("helm_rim", { rings = band(0.2, 0.08, 0.755, 0.755, 0.05, 0, 2.3), n = 2.3 })
	def("helm_skirt", { rings = hemDown({ R(0.16, 0.74, 0.74), R(-0.05, 0.86, 0.86), R(-0.3, 0.98, 0.98) }, 0.04, 0.1), n = 2.4, gap = 2.0, both = true })
	def("nose_guard", { rings = slab({ { 0.2, 0.06 }, { -0.2, 0.05 }, { -0.28, 0.03 } }, -0.75, 0.03), n = 4, capTop = true, capBottom = true })
	def("crest", { rings = { R(1.2, 0.04, 0.02, 0.15), R(1.12, 0.06, 0.42, 0.15), R(0.86, 0.06, 0.62, 0.1), R(0.8, 0.04, 0.5, 0.1) }, n = 3, capTop = true, capBottom = true })
	def("helm_wing_r", { rings = slab({ { 0.95, 0.02, 1.05 }, { 0.78, 0.08, 0.95 }, { 0.5, 0.12, 0.85 }, { 0.3, 0.06, 0.78 } }, 0.15, 0.04), n = 3, capTop = true, capBottom = true })
	def("helm_wing_l", { rings = slab({ { 0.95, 0.02, -1.05 }, { 0.78, 0.08, -0.95 }, { 0.5, 0.12, -0.85 }, { 0.3, 0.06, -0.78 } }, 0.15, 0.04), n = 3, capTop = true, capBottom = true })
	def("horn_r", { rings = { R(0.42, 0.12, 0.12, 0, 0.62), R(0.62, 0.1, 0.1, 0.02, 0.82), R(0.86, 0.07, 0.07, 0.06, 0.94), R(1.1, 0.03, 0.03, 0.12, 0.98), R(1.22, 0.005, 0.005, 0.16, 0.98) }, n = 2, capTop = true, capBottom = true })
	def("horn_l", { rings = { R(0.42, 0.12, 0.12, 0, -0.62), R(0.62, 0.1, 0.1, 0.02, -0.82), R(0.86, 0.07, 0.07, 0.06, -0.94), R(1.1, 0.03, 0.03, 0.12, -0.98), R(1.22, 0.005, 0.005, 0.16, -0.98) }, n = 2, capTop = true, capBottom = true })
	def("spike", { rings = { R(0.84, 0.08, 0.08), R(1.12, 0.03, 0.03), R(1.2, 0.004, 0.004) }, n = 2, capTop = true, capBottom = true })
	-- crowns and circlets (high, over the hair)
	def("circlet", { rings = band(0.4, 0.3, 0.76, 0.76, 0.03, 0, 2.3), n = 2.3 })
	def("crown", { rings = band(0.66, 0.36, 0.76, 0.76, 0.04, 0, 2.3), n = 2.3, wob = { 0.0, 1 } })
	def("crown_point", { rings = { R(0.62, 0.09, 0.03, -0.77), R(0.84, 0.05, 0.025, -0.775), R(0.95, 0.005, 0.01, -0.77) }, n = 2, capTop = true, capBottom = true })
	def("gem_front", { rings = { R(0.44, 0.01, 0.01, -0.79), R(0.36, 0.08, 0.04, -0.8), R(0.28, 0.01, 0.01, -0.79) }, n = 1, capTop = true, capBottom = true })
	def("halo", { rings = band(1.0, 0.95, 0.52, 0.52, 0.04, 0.12, 2), n = 2 })
	-- caps and hats
	def("cap_dome", { rings = hemDown(dome(0.28, 0.74, 0.9), 0.04, 0.08), n = 2.3, capTop = true })
	def("cap_visor", { rings = slab({ { 0.32, 0.4 }, { 0.3, 0.44 }, { 0.26, 0.42 } }, -0.9, 0.17), n = 2, capTop = true, capBottom = true })
	def("brim", { rings = { R(0.34, 0.7), R(0.36, 0.98), R(0.31, 1.0), R(0.3, 0.7) }, n = 2, capTop = true, capBottom = true })
	def("brim_wide", { rings = { R(0.36, 0.7), R(0.38, 1.3), R(0.33, 1.32), R(0.32, 0.7) }, n = 2, capTop = true, capBottom = true })
	def("hat_tall", { rings = { R(1.12, 0.42), R(1.14, 0.46), R(0.36, 0.5), R(0.34, 0.46) }, n = 2.2, capTop = true, capBottom = true })
	def("hat_cone", { rings = { R(1.55, 0.01, 0.01, 0.35), R(1.35, 0.12, 0.12, 0.2), R(1.0, 0.3, 0.3, 0.06), R(0.62, 0.55, 0.55), R(0.36, 0.68, 0.68) }, n = 2, capTop = true, capBottom = true })
	def("hat_sedge", { rings = { R(0.95, 0.02), R(0.62, 0.7), R(0.36, 1.28), R(0.33, 1.26) }, n = 2, capTop = true, capBottom = true })
	def("mitre", { rings = { R(1.42, 0.04, 0.2), R(1.25, 0.34, 0.4), R(0.8, 0.62, 0.6), R(0.34, 0.72, 0.72) }, n = 2.4, capTop = true, capBottom = true })
	def("beret", { rings = { R(0.98, 0.3, 0.3, 0.05, 0.12), R(0.9, 0.74, 0.7, 0.05, 0.12), R(0.62, 0.8, 0.76, 0.03, 0.08), R(0.5, 0.7, 0.7) }, n = 2.2, capTop = true, capBottom = true })
	def("fur_hat", { rings = { R(1.05, 0.3), R(1.0, 0.7), R(0.62, 0.86), R(0.25, 0.86), R(0.2, 0.74) }, n = 2.2, capTop = true, capBottom = true, wob = { 0.04, 11 } })
	def("bandana", { rings = band(0.5, 0.26, 0.735, 0.735, 0.03, 0, 2.3), n = 2.3 })
	def("knot_back", { rings = slab({ { 0.42, 0.08 }, { 0.2, 0.12, 0.08 }, { -0.1, 0.1, 0.12 }, { -0.16, 0.04, 0.12 } }, 0.76, 0.03), n = 3, capTop = true, capBottom = true })
	def("phones_arc", { rings = band(0.07, -0.07, 0.8, 0.8, 0.025, 0, 2), n = 2, gap = math.pi, pitch = -90 })
	def("ear_cup", { rings = { R(0.18, 0.06, 0.2, 0, 0.73), R(0.17, 0.12, 0.24, 0, 0.78), R(-0.17, 0.12, 0.24, 0, 0.78), R(-0.18, 0.06, 0.2, 0, 0.73) }, n = 2, capTop = true, capBottom = true })
	def("goggle", { rings = { R(0.5, 0.18, 0.04, -0.72, 0.22), R(0.48, 0.21, 0.08, -0.75, 0.22), R(0.24, 0.21, 0.08, -0.75, 0.22), R(0.22, 0.18, 0.04, -0.72, 0.22) }, n = 2, capTop = true, capBottom = true })
	def("goggle_l", { rings = { R(0.5, 0.18, 0.04, -0.72, -0.22), R(0.48, 0.21, 0.08, -0.75, -0.22), R(0.24, 0.21, 0.08, -0.75, -0.22), R(0.22, 0.18, 0.04, -0.72, -0.22) }, n = 2, capTop = true, capBottom = true })
	def("ribbon", { rings = { R(0.7, 0.03, 0.04, 0.3, 0.3), R(0.82, 0.22, 0.06, 0.35, 0.3), R(0.62, 0.24, 0.06, 0.35, 0.3), R(0.56, 0.03, 0.04, 0.3, 0.3) }, n = 1.4, capTop = true, capBottom = true })
	def("mask_side", { rings = { R(0.42, 0.04, 0.2, -0.3, 0.68), R(0.36, 0.06, 0.32, -0.3, 0.72), R(-0.1, 0.06, 0.32, -0.3, 0.72), R(-0.18, 0.04, 0.2, -0.3, 0.68) }, n = 2.2, capTop = true, capBottom = true })
	def("face_wrap", { rings = band(-0.22, -0.62, 0.705, 0.705, 0.04, 0, 2.3), n = 2.3 })
end

-- which pieces each headwear is: { shape, colour role, extra }
local HEADWEAR = {
	bandana = { { "bandana", "trim" }, { "knot_back", "trim" } },
	headphones = { { "phones_arc", "dark" }, { "ear_cup", "dark" }, { "ear_cup", "dark", mirror = true } },
	ribbon = { { "ribbon", "trim" } },
	bucket_hat = { { "cap_dome", "col" }, { "brim", "col" } },
	beret = { { "beret", "trim" } },
	fur_hat = { { "fur_hat", "fur" } },
	gat = { { "hat_tall", "dark" }, { "brim_wide", "dark" } },
	sedge_hat = { { "hat_sedge", "straw" } },
	festival_mask = { { "mask_side", "white" } },
	hardhat = { { "cap_dome", "yellow" }, { "brim", "yellow" } },
	goggles = { { "bandana", "dark" }, { "goggle", "glass" }, { "goggle_l", "glass" } },
	officer_cap = { { "cap_dome", "col" }, { "cap_visor", "dark" }, { "circlet", "gold" } },
	feather_cap = { { "cap_dome", "col" }, { "brim", "col" }, { "crest", "trim" } },
	mage_hat = { { "hat_cone", "col" }, { "brim_wide", "col" }, { "circlet", "trim" } },
	pointed_hat = { { "hat_cone", "col" }, { "brim", "col" } },
	circlet = { { "circlet", "gold" }, { "gem_front", "trim" } },
	ornate_circlet = { { "circlet", "gold" }, { "gem_front", "trim" }, { "crown_point", "gold" } },
	leaf_circlet = { { "circlet", "leaf" }, { "crown_point", "leaf", turn = -25 }, { "crown_point", "leaf", turn = 25 } },
	tiara = { { "circlet", "silver" }, { "crown_point", "silver" }, { "gem_front", "trim" } },
	crown = { { "crown", "gold" }, { "crown_point", "gold" }, { "crown_point", "gold", turn = 50 }, { "crown_point", "gold", turn = -50 }, { "crown_point", "gold", turn = 130 }, { "crown_point", "gold", turn = -130 }, { "gem_front", "trim" } },
	war_crown = { { "crown", "armor" }, { "crown_point", "armor" }, { "crown_point", "armor", turn = 45 }, { "crown_point", "armor", turn = -45 }, { "horn_r", "bone" }, { "horn_l", "bone" } },
	star_crown = { { "circlet", "silver" }, { "crown_point", "trim" }, { "crown_point", "trim", turn = 35 }, { "crown_point", "trim", turn = -35 } },
	dawn_crown = { { "circlet", "gold" }, { "halo", "gold" }, { "gem_front", "trim" } },
	spectral_crown = { { "crown", "trim" }, { "crown_point", "trim" }, { "crown_point", "trim", turn = 60 }, { "crown_point", "trim", turn = -60 } },
	halo = { { "halo", "gold" } },
	healer_veil = { { "veil", "white" }, { "circlet", "gold" } },
	mitre = { { "mitre", "white" }, { "circlet", "gold" } },
	hood = { { "hood_up", "col" } },
	cowl = { { "hood_up", "col" }, { "cowl_wrap", "dark" } },
	peaked_hood = { { "hood_peak", "col" } },
	shade_hood = { { "hood_peak", "dark" }, { "face_wrap", "dark" } },
	feather_hood = { { "hood_up", "col" }, { "crest", "trim" } },
	assassin_wrap = { { "hood_up", "dark" }, { "face_wrap", "dark" } },
	horns = { { "horn_r", "dark" }, { "horn_l", "dark" } },
	raid_helmet = { { "helm_dome", "armor" }, { "helm_rim", "trim" } },
	half_helm = { { "helm_dome", "armor" }, { "helm_rim", "armor2" }, { "nose_guard", "armor" } },
	kabuto = { { "helm_dome", "armor" }, { "helm_skirt", "armor2" }, { "crown_point", "gold" } },
	winged_helm = { { "helm_dome", "armor" }, { "helm_rim", "trim" }, { "helm_wing_r", "white" }, { "helm_wing_l", "white" } },
	horned_helm = { { "helm_dome", "armor" }, { "helm_rim", "armor2" }, { "horn_r", "bone" }, { "horn_l", "bone" } },
	spiked_helm = { { "helm_dome", "armor" }, { "helm_rim", "armor2" }, { "spike", "steel" } },
	crested_helm = { { "helm_dome", "armor" }, { "helm_rim", "armor2" }, { "crest", "trim" }, { "nose_guard", "armor" } },
	champion_helm = { { "helm_dome", "armor" }, { "helm_rim", "gold" }, { "crest", "trim" }, { "helm_wing_r", "gold" }, { "helm_wing_l", "gold" } },
	knight_helm = { { "helm_full", "armor" }, { "visor_slit", "dark" }, { "crest", "trim" } },
	great_helm = { { "helm_full", "armor" }, { "visor_slit", "dark" } },
	bastion_helm = { { "helm_full", "armor" }, { "visor_slit", "dark" }, { "helm_rim", "trim" } },
	aegis_helm = { { "helm_full", "armor" }, { "visor_slit", "trim" }, { "helm_wing_r", "gold" }, { "helm_wing_l", "gold" } },
}
Outfit.HEADWEAR = HEADWEAR

-- glasses, masks, scarves, tags, caps (Looks.EXTRAS)
function Outfit.extra(ctx: any, Looks: any): boolean
	local hw = Looks.find("HEADWEAR", ctx.look.headwear)
	if ctx.civilian and hw and hw.combat then hw = nil end
	local r, onChest = GarbSets.extra(ctx.look.extra or "none", hw)
	if not r then
		return false
	end
	ctx.body = ctx.body or Garb.body(ctx.look.build, ctx.look.figure)
	if onChest and ctx.chestZ then
		-- (over a breastplate: out on it)
		for i, e in r do
			local c = table.clone(e)
			c.shift = { 0, 0, math.min(0, ctx.chestZ + 0.60) }
			r[i] = c
		end
	end
	Garb.wear(ctx, r)
	return true
end

function Outfit.headwear(ctx: any, Looks: any): boolean
	do
		local r = GarbSets.headwear(ctx.look.headwear or "none")
		if r then
			ctx.body = ctx.body or Garb.body(ctx.look.build, ctx.look.figure)
			Garb.wear(ctx, r)
			return true
		end
	end
	local id = ctx.look.headwear or "none"
	if id == "none" then
		return true
	end
	local list = HEADWEAR[id]
	if not list then
		return false -- (one we haven't made: the old parts draw it)
	end
	local head: BasePart = ctx.parts.Head
	local ac = ctx.armorCol
	local colors = {
		armor = ac, armor2 = shade(ac, 0.8), trim = ctx.trim, gold = GOLD, col = ctx.col, back = ctx.backCol or ctx.col,
		dark = DARK, white = WHITE, leather = LEATHER, steel = STEEL, silver = Color3.fromRGB(206, 210, 218),
		fur = FUR_LIGHT, bone = Color3.fromRGB(226, 216, 192), straw = Color3.fromRGB(200, 170, 110),
		yellow = Color3.fromRGB(240, 196, 40), glass = Color3.fromRGB(120, 190, 220), leaf = Color3.fromRGB(110, 170, 80),
	}
	local shiny = { armor = true, armor2 = true, gold = true, steel = true, silver = true, glass = true }
	for _, e in list do
		local c = colors[e[2]] or ctx.col
		local o = { reflect = if shiny[e[2]] then 0.18 else 0 }
		if e.mirror then
			o.turn = 180
		elseif e.turn then
			o.turn = e.turn
		end
		piece(ctx, head, e[1], c, o)
	end
	return true
end

-- ── the client: build the meshes and lay them over the tagged parts ─────────
local templates: { [string]: MeshPart } = {}
local AssetService = service("AssetService")

local function makeMesh(key: string): MeshPart?
	local s = Outfit.shape(key)
	if not s then
		return nil
	end
	local em = AssetService:CreateEditableMesh()
	if not em then
		return nil
	end
	local ids = table.create(#s.pts)
	for i, p in s.pts do
		ids[i] = em:AddVertex(p - s.centre)
	end
	for _, q in s.quads do
		em:AddTriangle(ids[q[1]], ids[q[4]], ids[q[3]])
		em:AddTriangle(ids[q[1]], ids[q[3]], ids[q[2]])
	end
	for _, t in s.caps do
		em:AddTriangle(ids[t[1]], ids[t[3]], ids[t[2]])
	end
	if s.both then
		-- (an open panel: its inside, as its own vertices so its shading faces the other way)
		local back = table.create(#s.pts)
		for i, p in s.pts do
			back[i] = em:AddVertex(p - s.centre)
		end
		for _, q in s.quads do
			em:AddTriangle(back[q[1]], back[q[3]], back[q[4]])
			em:AddTriangle(back[q[1]], back[q[2]], back[q[3]])
		end
	end
	local content = Content.fromObject(em)
	-- (baked into opaque content, so the EditableMesh can be let go: editable meshes have a small
	-- memory budget on every device, and the kit's and the effects' share it)
	local okO, result, opaque = pcall(function()
		return AssetService:CreateDataModelContentAsync(content)
	end)
	local baked = okO and opaque ~= nil and result == Enum.CreateContentResult.Success
	local ok, part = pcall(function()
		return AssetService:CreateMeshPartAsync(if baked then opaque else content, { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise })
	end)
	if baked or not ok or not part then
		em:Destroy()
	end
	if not ok or not part then
		warn("[BitLeveling] outfit: couldn't build " .. key .. ": " .. tostring(part))
		return nil
	end
	part.Name = key
	return part
end
Outfit.makeMesh = makeMesh

function Outfit.dressPart(p: Instance)
	if not p:IsA("BasePart") or p:GetAttribute("OutfitDressed") then
		return
	end
	local key = p:GetAttribute("OutfitShape")
	local t = type(key) == "string" and templates[key]
	if not t then
		return
	end
	local m = t:Clone()
	m.Name = p.Name .. "Mesh"
	m.Anchored = false
	m.CanCollide = false
	m.CanTouch = false
	m.CanQuery = false
	m.Massless = true
	m.CastShadow = true
	m.Size = p.Size
	m.CFrame = p.CFrame
	m.Color = p.Color
	m.Material = p.Material
	m.Reflectance = p.Reflectance
	m.Transparency = 0
	m:SetAttribute("OutfitMesh", true)
	m:SetAttribute("Dressed", true)
	m:SetAttribute("KitOnly", true)
	if p:GetAttribute("OutfitSway") then
		-- (hung from its top edge on a weld the sway loop turns)
		local w = Instance.new("Weld")
		w.Part0 = p
		w.Part1 = m
		w.Parent = m
		table.insert(Outfit.swaying, { part = p, weld = w, top = p.Size.Y / 2, pitch = 0, vel = 0, seed = math.random() * 6 })
	else
		local w = Instance.new("WeldConstraint")
		w.Part0 = p
		w.Part1 = m
		w.Parent = m
	end
	m.Parent = p
	p:SetAttribute("OutfitDressed", true)
	if p:GetAttribute("OutfitBody") then
		local fit = p:FindFirstChild("Fit")
		local limb = fit and fit:IsA("WeldConstraint") and fit.Part0
		if limb and limb:IsA("BasePart") then
			-- (the square limb goes unseen; a fade put on it later is shown by the mesh instead)
			local function hide()
				local t = limb.Transparency
				if t < 1 then
					m.Transparency = t
					limb.Transparency = 1
				end
			end
			limb.Transparency = 1
			limb:GetPropertyChangedSignal("Transparency"):Connect(hide)
		end
	end
	-- (a colour change on the part: the mesh follows)
	p:GetPropertyChangedSignal("Color"):Connect(function()
		m.Color = (p :: BasePart).Color
	end)
end

-- (also for Studio previews in edit mode: build the meshes right here, now)
function Outfit.buildAll()
	local made, failed = 0, 0
	for key in SHAPES do
		if not templates[key] then
			local ok, m = pcall(makeMesh, key)
			if ok and m then
				templates[key] = m
				made += 1
			else
				failed += 1
			end
		end
	end
	Outfit.ready = next(templates) ~= nil
	return made, failed
end

-- capes swing: back as you run, up as you fall, a slow breath of wind standing still
Outfit.swaying = {}
local function swayStep(dt: number)
	local now = os.clock()
	local list = Outfit.swaying
	for i = #list, 1, -1 do
		local e = list[i]
		local part: BasePart = e.part
		if not part.Parent or not e.weld.Parent then
			table.remove(list, i)
			continue
		end
		local v = part.AssemblyLinearVelocity
		local loc = part.CFrame:VectorToObjectSpace(v)
		-- (forward is -Z: running forward lifts the cape back; falling lifts it too)
		local target = math.clamp(-loc.Z * 0.045 + math.max(0, -v.Y) * 0.02, -0.08, 1.1)
		target += math.sin(now * 1.7 + e.seed) * 0.035 + math.sin(now * 3.1 + e.seed * 2) * 0.012 * (1 + math.abs(loc.Z) * 0.1)
		-- a soft spring
		e.vel += ((target - e.pitch) * 60 - e.vel * 9) * dt
		e.pitch += e.vel * dt
		local roll = math.clamp(loc.X * 0.02, -0.25, 0.25)
		e.weld.C0 = CFrame.new(0, e.top, 0) * CFrame.Angles(-e.pitch, 0, roll) * CFrame.new(0, -e.top, 0)
	end
end
Outfit.swayStep = swayStep

function Outfit.startClient()
	Garb.startClient()
	if Outfit.started or not onClient() then
		return
	end
	Outfit.started = true
	RunService.RenderStepped:Connect(function(dt)
		swayStep(math.min(dt, 1 / 20))
	end)
	task.spawn(function()
		local t0 = os.clock()
		local made, failed = 0, 0
		for key in SHAPES do
			local ok, m = pcall(makeMesh, key)
			if ok and m then
				templates[key] = m
				made += 1
			else
				failed += 1
			end
			if made % 6 == 0 then
				task.wait()
			end
		end
		Outfit.ready = made > 0
		print(string.format("[BitLeveling] outfit: %d garment meshes built in %.2f s (%d failed)", made, os.clock() - t0, failed))
		if not Outfit.ready then
			return
		end
		for _, p in CollectionService:GetTagged(Outfit.TAG) do
			Outfit.dressPart(p)
		end
		CollectionService:GetInstanceAddedSignal(Outfit.TAG):Connect(function(p)
			task.defer(Outfit.dressPart, p)
		end)
	end)
end

return Outfit
