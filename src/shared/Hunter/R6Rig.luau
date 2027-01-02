--[[
	R6 RIG: builds a real R6 character (Humanoid, the six classic parts, Motor6D joints, the standard
	attachments) from a look (Hunter/Looks.luau). Every person in the game is this one: the creator's
	preview, the life's screens, the city's people, police, shopkeepers, the party, the players.

		local model = R6Rig.build(look, { name = "Ari", npc = true })
		    -- more opts: civilian (no armour, weapon, aura or combat gear), rank (the Rank aura),
		    -- weapon ({ base, stars, shiny } or false), accessories ({ id } drawn on top of the
		    -- look's own: a life's equipped charm, Hunter/Accessories.luau), bootsGear (the boots equipped: GarbSets.WORN_BOOTS), armorGear (the armour
		    -- equipped on the Gear page: GarbSets.WORN_ARMOR)
		    -- opts.class and opts.rank: the life's class and Hunter rank (1 E .. 6 S). A look whose
		    -- gear is "rank" wears its class's gear tier at that rank (Looks.gearSet); and unless its
		    -- presence is "plain", the rank shows (R6Rig.presence): an aura from faint (E) to intense
		    -- (S) in the class's colour (opts.element tints it), and the model's attributes
		    -- PresenceRank / PresenceColor for the client's mana trails (client/PlayerFx)
		R6Rig.pose(model, CFrame.new(...))     -- move the whole rig (keeps the joints)
		R6Rig.ANIMS                            -- the R6 animation ids (idle, walk, run, jump, fall)
		R6Rig.FACE                             -- where the face's zones and eyes are on the head

	THE BODY AND ALL THAT'S WORN are modelled pieces (tools/blender/garb), each riding one limb:
	Hunter/Outfit chooses them (Hunter/GarbSets has the recipes) and Hunter/Garb builds them on the
	client; the build (slim to heavy) and the figure shape the body and every piece on it. The hair is
	one of the sculpted cuts (tools/blender/hair_locks.py, R6Rig.HAIR), with block hair where meshes
	can't be made. No hands, no nose, no ears: the head is the classic round one with the face drawn
	on it (FaceBit parts, so it shows in a ViewportFrame too), and a weapon is held at the arm's end.
	tests/one_body_check makes sure nothing else is ever built.

	The rig stands with its feet on y = 0, faces -Z, before it's moved.
]]

local Looks = require(script.Parent:WaitForChild("Looks"))
local Weapons = require(script.Parent:WaitForChild("Weapons"))
local WeaponModels = require(script.Parent:WaitForChild("WeaponModels"))
local MeshLibrary = require(script.Parent:WaitForChild("MeshLibrary"))
local Face = require(script.Parent:WaitForChild("Face"))
local Outfit = require(script.Parent:WaitForChild("Outfit"))
local Garb = require(script.Parent:WaitForChild("Garb"))
local GarbFit: any = require(script.Parent:WaitForChild("GarbFit"))
local GarbSets = require(script.Parent:WaitForChild("GarbSets"))

local R6Rig = {}

-- Roblox's own R6 animations (public, by Roblox)
R6Rig.ANIMS = {
	idle = "rbxassetid://180435571",
	idle2 = "rbxassetid://180435792",
	walk = "rbxassetid://180426354",
	run = "rbxassetid://180426354",
	jump = "rbxassetid://125750702",
	fall = "rbxassetid://180436148",
	climb = "rbxassetid://180436334",
	sit = "rbxassetid://178130996",
	tool = "rbxassetid://182393478",
}

local HEAD = 1.25

local function c3(rgb: { number }?, fallback: { number }?): Color3
	local c = rgb or fallback or { 200, 200, 200 }
	return Color3.fromRGB(c[1], c[2], c[3])
end
local function shade(c: Color3, f: number): Color3
	return Color3.new(math.clamp(c.R * f, 0, 1), math.clamp(c.G * f, 0, 1), math.clamp(c.B * f, 0, 1))
end

local function newPart(props: any): BasePart
	local p = Instance.new("Part")
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Massless = true
	p.CastShadow = true
	for k, v in props do
		(p :: any)[k] = v
	end
	return p
end

local function attach(part: Instance, name: string, pos: Vector3)
	local a = Instance.new("Attachment")
	a.Name = name
	a.Position = pos
	a.CFrame = CFrame.new(pos) -- (the same in Roblox; Lune keeps the two apart)
	a.Parent = part
	return a
end

local function motor(name: string, p0: BasePart, p1: BasePart, c0: CFrame, c1: CFrame, parent: Instance)
	local m = Instance.new("Motor6D")
	m.Name = name
	m.Part0 = p0
	m.Part1 = p1
	m.C0 = c0
	m.C1 = c1
	m.MaxVelocity = 0.1
	m.Parent = parent
	return m
end

-- a shell welded to a limb: `offset` is from the limb's centre, in the limb's space
local function shell(model: Model, limb: BasePart, name: string, size: Vector3, offset: CFrame, color: Color3, material: Enum.Material?, shape: Enum.PartType?)
	local p = newPart({
		Name = name,
		Size = size,
		Color = color,
		Material = material or Enum.Material.SmoothPlastic,
		CFrame = limb.CFrame * offset,
	})
	if shape then
		p.Shape = shape
	end
	local w = Instance.new("WeldConstraint")
	w.Part0 = limb
	w.Part1 = p
	w.Parent = p
	p.Parent = model
	return p
end
R6Rig.shell = shell

local function colorOf(look: any, field: string, fallback: { number }): Color3
	return c3(Looks.color("PALETTE", look[field]), fallback)
end

-- ── the plain face, in parts ───────────────────────────────────────────────────
--[[ THE FACE EVERYBODY WEARS IS Hunter/Face (modelled shapes, many choices). This one, out of thin
	parts, is what a client that can't make meshes draws instead (R6Rig.plainFace). The head is the classic round one (a SpecialMesh Head) and the face is drawn on it the way an
	anime character's is, out of thin parts laid on the head's curve (FaceBit: a flat oval, a
	SpecialMesh ball squashed thin, or a flat bar). Parts, not a SurfaceGui: a ViewportFrame never
	draws a SurfaceGui, so a face drawn in one was missing from every menu's figure (the creator,
	the life screens, the fights), and an expression picked there changed nothing you could see.
	Parts draw the same everywhere: the city, every viewport, a cutscene.
	  the eyes   big and a little taller than wide: a white, an iris in the person's eye colour
	             (darker at the top, the colour itself below), a pupil and two highlights; the
	             upper lid (skin) cuts the eye where the mood puts it, a thick lash line along it
	             that thickens toward the outer corner, a fine lower one; a lower lid lifts in a
	             smile
	  the brows  thin, in the hair's colour, the style's (Looks.BROWS) set by the mood
	  the mouth  small, and it carries the mood: a line that turns up or down, a smile, a smirk
	             (one corner up), open (the teeth along the top; a snarl shows both rows)
	No nose and no ears: the round head is the classic Roblox one, and the face is the eyes, the
	brows and the mouth (glasses, masks and face extras sit where the eyes and the mouth are).
	A feature is placed by where it is on the face: u across it (studs along the head's curve, +
	toward the side seen on the right), y up from the head's centre (R6Rig.FACE). Each sits a hair
	off the head (its layer: what's drawn over what), turned to face out from it, welded to it.
	Every expression is a set of numbers here:
		lid     how far the upper lid comes down over the eye (0 open .. 0.5 heavy)
		tilt    the lid's angle (+ fierce, the inner corner down; - worried)
		under   the lower lid lifting (a smile reaches the eyes)
		brow    { lift, tilt } added to the brow style's own
		mouth   { w, y, curve (+ up), open, lift (one corner up: a smirk) } ]]
local EXPRESSIONS = {
    curious={lid=.025,tilt=-3,brow={.025,-3},raise=true,mouth={w=.16,y=.75,curve=.12}},
    daring={lid=.17,tilt=9,brow={.015,7},raise=true,mouth={w=.25,y=.745,curve=.54,lift=1}},
	calm = { lid = 0.1, brow = { 0, 0 }, mouth = { w = 0.2, y = 0.75, curve = 0.35 } },
	focused = { lid = 0.26, tilt = 6, brow = { -0.015, 8 }, mouth = { w = 0.15, y = 0.75 } },
	smile = { lid = 0.06, under = 0.28, brow = { 0.015, -4 }, mouth = { w = 0.26, y = 0.73, curve = 1 } },
	grin = { lid = 0.02, under = 0.36, brow = { 0.02, -6 }, mouth = { w = 0.3, y = 0.72, curve = 1, open = 0.1 } },
	stern = { lid = 0.24, tilt = 10, brow = { -0.02, 14 }, mouth = { w = 0.22, y = 0.76, curve = -0.7 } },
	tired = { lid = 0.42, tilt = -6, brow = { 0.01, -10 }, mouth = { w = 0.17, y = 0.77, curve = -0.5 }, bags = true },
	fierce = { lid = 0.24, tilt = 18, brow = { -0.03, 20 }, mouth = { w = 0.27, y = 0.735, curve = -0.6, open = 0.07 } },
	soft = { lid = 0.14, under = 0.16, brow = { 0.02, -8 }, mouth = { w = 0.16, y = 0.745, curve = 0.7 }, blush = true },
	smirk = { lid = 0.18, tilt = 4, brow = { 0.0, 4 }, raise = true, mouth = { w = 0.2, y = 0.745, curve = 0.15, lift = 1 } },
	resolute = { lid = 0.2, tilt = 12, brow = { -0.01, 10 }, mouth = { w = 0.21, y = 0.755, curve = -0.2 } },
}
local BROWS = {
	straight = { t = 0.035, tilt = 0 },
	arched = { t = 0.035, tilt = -10, lift = 0.02 },
	thick = { t = 0.06, tilt = 0 },
	thin = { t = 0.02, tilt = 0 },
	angled = { t = 0.04, tilt = 16 },
}
R6Rig.EXPRESSIONS = EXPRESSIONS

local FACE_R = HEAD / 2 -- (the round head's radius)
local FACE_GAP = 0.027 -- (the face's first layer, just off the head)
local FACE_STEP = 0.005 -- (each layer over the one under it)
local FACE_T = 0.003 -- (each piece's thickness)
local EYE_U, EYE_Y = 0.235, -0.03 -- (where the eyes are: glasses, goggles and masks sit on them)
local EYE_W, EYE_H = 0.25, 0.29
R6Rig.FACE = { radius = FACE_R, eyeU = EYE_U, eyeY = EYE_Y, eyeW = EYE_W, eyeH = EYE_H }
-- the layers, back to front
-- (the lashes, the brows, a scar or a blush across an eye are on a layer above it)
local LAYER = { white = 1, iris = 2, irisLo = 3, pupil = 4, shine = 5, lash = 7, brow = 7, mouth = 1, mouthIn = 2, mouthTop = 3, mark = 7, markTop = 8, blush = 7 }

local WHITE_PURE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)

-- the round head's radius at a height (as headRadius below: round about Y, its top and bottom
-- rounded off)
local function faceRim(y: number): number
	local t = math.min(1, math.abs(y) / FACE_R)
	return FACE_R * (1 - t ^ (2 / 0.45)) ^ (0.45 / 2)
end

-- the face being drawn: the head it's on, and the model the pieces go in
type FaceCtx = { head: BasePart, model: Model, n: number }

--[[ one piece of the face at (u, y), w x h studs, turned `rot` degrees (clockwise as you look at
	the face), on a layer; "oval" (the default), "bar" (square ends) or "dot". t: see-through.
	kind: what it is (FaceKind: white, iris, pupil, shine, lid, lash, brow, mouth, mark, glow...) ]]
local function bit(F: FaceCtx, kind: string, u: number, y: number, w: number, h: number, color: Color3, layer: number, rot: number?, t: number?, shape: string?, glow: boolean?): BasePart
	local r = faceRim(y) + FACE_GAP + layer * FACE_STEP
	local a = u / FACE_R
	-- (+u is the side seen on the right: the head's -X; the piece's front faces out from the head)
	local cf = F.head.CFrame * CFrame.new(-r * math.sin(a), y, -r * math.cos(a)) * CFrame.Angles(0, a, 0) * CFrame.Angles(0, 0, math.rad(rot or 0))
	local p = newPart({
		Name = "FaceBit",
		Size = Vector3.new(math.max(w, 0.006), math.max(h, 0.006), FACE_T),
		Color = color,
		Material = if glow then Enum.Material.Neon else Enum.Material.SmoothPlastic,
		Transparency = t or 0,
		CastShadow = false,
		CFrame = cf,
	})
	if shape ~= "bar" then
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = p
	end
	p:SetAttribute("FaceKind", kind)
	if t and t > 0 then
		-- (what it goes back to after a fade: server/HunterLive/Npcs)
		p:SetAttribute("BaseT", t)
	end
	local wc = Instance.new("WeldConstraint")
	wc.Part0 = F.head
	wc.Part1 = p
	wc.Parent = p
	p.Parent = F.model
	F.n += 1
	return p
end
-- a point (du, dy) from (u0, y0), turned by `rot` degrees clockwise as seen
local function turned(u0: number, y0: number, du: number, dy: number, rot: number): (number, number)
	local a = math.rad(rot)
	-- (clockwise on the face: +u is to the right, +y up)
	return u0 + du * math.cos(a) + dy * math.sin(a), y0 - du * math.sin(a) + dy * math.cos(a)
end

-- one eye (side -1: the one seen on the left, the character's right; +1 the other)
local function drawEye(F: FaceCtx, side: number, ex: any, look: any, eye: Color3, skin: Color3, lash: Color3, browCol: Color3, glowC: Color3?): number
	local u0 = side * EYE_U
	local lid, under = ex.lid or 0, (ex.under or 0) * 0.8
	-- (the lid's angle as seen: + clockwise; + tilt brings the inner corner down)
	local tilt = -(ex.tilt or 0) * side
	local slope = math.tan(math.rad(tilt))
	local top = EYE_Y + EYE_H / 2 - lid * EYE_H
	local bottom = EYE_Y - EYE_H / 2 + under * EYE_H
	-- the eye is what the lids leave open: no skin laid over it (a skin-coloured piece on the
	-- round head shows as a patch in the light), the white itself is cut to the opening and turned a
	-- little with the lid's angle; the iris, the pupil and the lights shrink with it
	local openH = math.max(top - bottom, EYE_H * 0.3)
	local midY = (top + bottom) / 2
	local k = openH / EYE_H
	local eyeRot = tilt * 0.55
	bit(F, "white", u0, midY, EYE_W, openH, Color3.fromRGB(250, 250, 252), LAYER.white, eyeRot)
	-- the iris, looking a touch inward: dark at the top, its colour below, the pupil, two lights
	local base = glowC or eye
	local iu, iy = u0 - side * 0.012, midY - 0.006 * k
	local irisW, irisH = EYE_W * 0.8, openH * 0.93
	local ik = math.min(1, 0.45 + k * 0.55)
	irisW *= ik * 0.95
	bit(F, if glowC then "glow" else "iris", iu, iy, irisW, irisH, base:Lerp(BLACK, if glowC then 0.2 else 0.5), LAYER.iris, eyeRot, nil, nil, glowC ~= nil)
	bit(F, if glowC then "glow" else "iris", iu, iy - irisH * 0.1, irisW * 0.84, irisH * 0.66, base, LAYER.irisLo, eyeRot, nil, nil, glowC ~= nil)
	bit(F, "pupil", iu, iy + irisH * 0.02, irisW * 0.4, irisH * 0.46, if glowC then glowC:Lerp(WHITE_PURE, 0.6) else Color3.fromRGB(16, 12, 18), LAYER.pupil, eyeRot, nil, nil, glowC ~= nil)
	-- (the light from the upper left, the same in both eyes)
	bit(F, "shine", iu - irisW * 0.18, iy + irisH * 0.22, irisW * 0.34, irisH * 0.27, WHITE_PURE, LAYER.shine)
	bit(F, "shine", iu + irisW * 0.2, iy - irisH * 0.2, irisW * 0.15, irisH * 0.12, WHITE_PURE, LAYER.shine)
	-- the upper lash line along the lid: thicker toward the outer corner, a flick
	local T = 0.04
	top = midY + openH / 2
	bottom = midY - openH / 2
	local lu, ly = turned(u0, top, 0, 0.004, tilt)
	bit(F, "lash", lu, ly, EYE_W * 1.02, T, lash, LAYER.lash, tilt)
	local ou, oy = turned(u0, top, side * EYE_W * 0.4, -0.008, tilt)
	bit(F, "lash", ou, oy, EYE_W * 0.4, T * 1.25, lash, LAYER.lash, tilt + side * 14)
	local fu, fy = turned(u0, top, side * (EYE_W / 2 + 0.02), -0.022, tilt)
	bit(F, "lash", fu, fy, 0.075, T * 0.7, lash, LAYER.lash, tilt - side * 34)
	-- the lower lid's line: a fine line at the outer half, or (in a smile) along the lifted lid
	if under > 0 then
		bit(F, "lash", u0, bottom + 0.004, EYE_W * 0.7, 0.016, lash, LAYER.lash, 0, 0.25)
	else
		bit(F, "lash", u0 + side * EYE_W * 0.2, bottom + 0.008, EYE_W * 0.44, 0.012, lash, LAYER.lash, -side * 4, 0.35)
	end
	if ex.bags then
		bit(F, "mark", u0, EYE_Y - EYE_H / 2 - 0.035, EYE_W * 0.62, 0.016, shade(skin, 0.76), LAYER.mark, 0, 0.3)
	end
	-- the brow: thin, the inner end fuller, the tail thinner and turned down
	local b = BROWS[look.brows or "straight"] or BROWS.straight
	if (look.brows or "straight") ~= "none" then
		local raised = if ex.raise and side == 1 then 0.035 else 0
		local by = EYE_Y + 0.235 + (b.lift or 0) * 0.8 + (ex.brow and ex.brow[1] or 0) + raised
		-- (however high they're raised, they stay under the hairline and the fringes)
		by = EYE_Y + 0.235 + (if by > EYE_Y + 0.235 then math.min(0.02, (by - EYE_Y - 0.235) * 0.3) else by - EYE_Y - 0.235)
		local brot = -(b.tilt + (ex.brow and ex.brow[2] or 0)) * side
		local bslope = math.tan(math.rad(brot))
		local bt = b.t * 0.62
		bit(F, "brow", u0 - side * 0.045, by + side * 0.045 * bslope, 0.13, bt * 1.15, browCol, LAYER.brow, brot)
		bit(F, "brow", u0 + side * 0.065, by - side * 0.065 * bslope - 0.006, 0.11, bt * 0.8, browCol, LAYER.brow, brot + side * 12)
	end
	-- how open it is (the lids' gap)
	return top - bottom - math.abs(slope) * EYE_W * 0.4
end

-- the mouth: small, and it carries the mood
local function drawMouth(F: FaceCtx, ex: any, skin: Color3)
	local m = ex.mouth
	local w = m.w * 0.62
	local y = -0.31 + (0.75 - m.y) * 0.5
	local dark = Color3.fromRGB(78, 34, 40):Lerp(skin, 0.1)
	local curve = m.curve or 0
	if m.open then
		-- open: the top flat and the bottom round, the teeth along the top (a snarl shows both
		-- rows), the tongue below
		local oh = m.open * 0.7 + 0.04
		local yc = y + 0.012 - oh / 2
		local inside = Color3.fromRGB(110, 30, 40)
		bit(F, "mouth", 0, yc, w + 0.012, oh + 0.012, dark, LAYER.mouth)
		bit(F, "mouth", 0, yc, w, oh, inside, LAYER.mouthIn)
		bit(F, "mouth", 0, yc - oh * 0.2, w * 0.55, oh * 0.42, Color3.fromRGB(226, 112, 120), LAYER.mouthTop)
		bit(F, "mouth", 0, yc + oh / 2 - 0.016, w * 0.8, 0.024, Color3.fromRGB(250, 248, 244), LAYER.mouthTop, 0, nil, "bar")
		if curve < 0 then
			bit(F, "mouth", 0, yc - oh / 2 + 0.016, w * 0.66, 0.02, Color3.fromRGB(250, 248, 244), LAYER.mouthTop, 0, nil, "bar")
		end
		-- (the corners: up in a grin, down in a snarl)
		for _, s in { -1, 1 } do
			bit(F, "mouth", s * (w / 2 + 0.008), y + 0.006 + curve * 0.012, 0.034, 0.016, dark, LAYER.mouth, -s * curve * 30)
		end
		return
	end
	-- closed: a line in three strokes, its ends turned up (a smile) or down; a smirk lifts one
	local mid = w * 0.46
	local endLen = w * 0.34
	local aL, aR, aM = curve * 28, -curve * 28, 0
	if m.lift then
		aL, aR, aM = 4, -36, -5
	end
	-- (thick enough to read in a 120 px portrait and across the street)
	local thick = if curve >= 0.6 then 0.032 else 0.028
	bit(F, "mouth", 0, y, mid, thick, dark, LAYER.mouth, aM)
	local yL = y + (mid / 2) * math.tan(math.rad(aM)) + 0.5 * endLen * math.sin(math.rad(aL))
	local yR = y - (mid / 2) * math.tan(math.rad(aM)) + 0.5 * endLen * math.sin(math.rad(-aR))
	bit(F, "mouth", -(mid / 2 + endLen * 0.42), yL, endLen, thick * 0.92, dark, LAYER.mouth, aL)
	bit(F, "mouth", mid / 2 + endLen * 0.42, yR, endLen, thick * 0.92, dark, LAYER.mouth, aR)
	if m.lift then
		-- (the corner pulled up: a small dimple beside it)
		bit(F, "mouth", mid / 2 + endLen * 0.95, yR + 0.024, 0.014, 0.03, shade(skin, 0.7), LAYER.mouth, -20, 0.3)
	elseif curve >= 0.6 then
		-- (a smile's lower lip, a hint of it)
		bit(F, "mouth", 0, y - 0.024, w * 0.3, 0.014, skin:Lerp(Color3.fromRGB(200, 100, 110), 0.35), LAYER.mouth, 0, 0.35)
	end
end

-- scars, freckles, paint, and the mana glow
local function drawMarks(F: FaceCtx, look: any, skin: Color3, squinting: boolean)
	local mark = look.marks or "none"
	local scar = shade(skin, 0.7):Lerp(Color3.fromRGB(150, 80, 80), 0.25)
	-- (a mark sits over the face, under the eyes' lids where it crosses an eye)
	local function line(u: number, y: number, w: number, h: number, rot: number, color: Color3, t: number?)
		return bit(F, "mark", u, y, w, h, color, LAYER.mark, rot, t)
	end
	local function dot(u: number, y: number, r: number, color: Color3, t: number?)
		return bit(F, "mark", u, y, r, r * 1.1, color, LAYER.mark, 0, t)
	end
	if mark == "scar_eye" then
		-- (over the lid: a scar across a closed eye shows on the lid too)
		bit(F, "mark", 0.25, 0.01, 0.03, 0.44, scar, LAYER.lash, 8)
		for k = -1, 1 do
			bit(F, "mark", 0.25 + k * 0.008, 0.01 + k * 0.12, 0.08, 0.016, scar, LAYER.lash, 8, 0.25)
		end
	elseif mark == "scar_cheek" then
		line(-0.29, -0.16, 0.036, 0.18, 35, scar)
	elseif mark == "scar_nose" then
		line(0, -0.085, 0.3, 0.03, -8, scar)
	elseif mark == "scar_cross" then
		line(0.27, -0.17, 0.034, 0.2, 45, scar)
		line(0.27, -0.17, 0.034, 0.2, -45, scar)
	elseif mark == "scar_lip" then
		bit(F, "mark", 0.075, -0.31, 0.028, 0.13, scar, LAYER.mouthTop, 10)
	elseif mark == "claw" then
		for k = 0, 2 do
			line(-0.33 + k * 0.07, -0.13, 0.024, 0.26, 18, scar)
		end
	elseif mark == "burn" then
		local burn = skin:Lerp(Color3.fromRGB(170, 86, 76), 0.45)
		dot(-0.34, -0.12, 0.2, burn, 0.25)
		dot(-0.38, -0.24, 0.14, burn, 0.3)
		dot(-0.3, -0.02, 0.1, burn, 0.35)
	elseif mark == "freckles" then
		for _, uy in { { -0.16, -0.13 }, { -0.12, -0.17 }, { -0.21, -0.17 }, { 0.16, -0.13 }, { 0.12, -0.17 }, { 0.21, -0.17 }, { -0.05, -0.135 }, { 0.05, -0.135 } } do
			dot(uy[1], uy[2], 0.022, shade(skin, 0.7))
		end
	elseif mark == "beauty" then
		dot(0.17, -0.235, 0.03, Color3.fromRGB(50, 30, 26))
	elseif mark == "blush" then
		for _, u in { -0.29, 0.29 } do
			bit(F, "blush", u, -0.17, 0.17, 0.07, Color3.fromRGB(240, 120, 130), LAYER.blush, 0, 0.55)
		end
	elseif mark == "dark_circles" then
		for _, u in { -EYE_U, EYE_U } do
			line(u, -0.2, 0.18, 0.035, 0, shade(skin, 0.74), 0.3)
		end
	elseif mark == "war_paint" then
		local paint = c3(Looks.color("PALETTE", look.trim), { 160, 28, 36 })
		for _, u in { -EYE_U, EYE_U } do
			line(u - 0.035, -0.24, 0.04, 0.13, 0, paint)
			line(u + 0.035, -0.24, 0.04, 0.13, 0, paint)
		end
	elseif mark == "tear" then
		dot(-EYE_U, -0.21, 0.04, Color3.fromRGB(40, 60, 120))
	end

	-- veins of mana by the eyes (they glow), and the light the glow gives off
	local glow = Looks.color("EYE_GLOW", look.eyeGlow)
	local veins = mark == "mana_veins"
	if not glow and not veins then
		return
	end
	local gc = c3(glow or { 90, 180, 255 })
	if veins then
		for _, side in { -1, 1 } do
			local u = side * EYE_U
			bit(F, "glow", u + side * 0.06, -0.21, 0.018, 0.15, gc, LAYER.markTop, side * -20, 0.15, nil, true)
			bit(F, "glow", u + side * 0.12, -0.18, 0.016, 0.11, gc, LAYER.markTop, side * -50, 0.2, nil, true)
			bit(F, "glow", u - side * 0.02, -0.23, 0.014, 0.1, gc, LAYER.markTop, side * 15, 0.25, nil, true)
		end
	end
	local light = Instance.new("PointLight")
	light.Name = "EyeLight"
	light.Color = gc
	light.Range = 4
	light.Brightness = if squinting then 0.6 else 0.8
	light.Parent = F.head
end

-- the whole plain face on the head -> how many pieces it took (the real one is Hunter/Face)
local function drawPlainFace(head: BasePart, look: any, model: Model): number
	local F: FaceCtx = { head = head, model = model, n = 0 }
	local eye = c3(Looks.color("EYES", look.eyes), { 70, 44, 28 })
	local skin = c3(Looks.color("SKIN", look.skin), { 234, 196, 160 })
	local ex = EXPRESSIONS[look.face or "calm"] or EXPRESSIONS.calm
	local hairRgb = Looks.color("HAIR_DYES", look.hairDye) or { 40, 30, 24 }
	local browCol = c3(hairRgb):Lerp(Color3.fromRGB(30, 22, 18), 0.3)
	local lash = Color3.fromRGB(30, 22, 24):Lerp(c3(hairRgb), 0.12)
	local glowRgb = Looks.color("EYE_GLOW", look.eyeGlow)
	local glowC = if glowRgb then c3(glowRgb) else nil
	local open = 0
	for _, side in { -1, 1 } do
		open = drawEye(F, side, ex, look, eye, skin, lash, browCol, glowC)
	end
	drawMouth(F, ex, skin)
	if ex.blush then
		for _, side in { -1, 1 } do
			bit(F, "blush", side * 0.29, -0.175, 0.13, 0.05, Color3.fromRGB(240, 120, 130), LAYER.blush, 0, 0.6)
		end
	end
	drawMarks(F, look, skin, open < EYE_H * 0.6)
	model:SetAttribute("FaceDrawn", look.face or "calm")
	return F.n
end
R6Rig.drawPlainFace = drawPlainFace
-- where no mesh is (yet): the same face in parts, on the model or in `into` (Hunter/GarbWedges)
function R6Rig.plainFace(model: Model, into: Instance?)
	local head, text = model:FindFirstChild("Head"), model:GetAttribute("FaceLook")
	if not head or type(text) ~= "string" or (into or model):FindFirstChild("FaceBit") then
		return
	end
	local v = string.split(text, "|")
	drawPlainFace(head :: BasePart, { face = v[1], eyes = v[2], brows = v[3], hairDye = v[4], skin = v[5], eyeGlow = v[6], marks = v[7], trim = v[8] }, (into or model) :: any)
end

-- ── block hair, for "no accessory" styles and when a mesh can't load ──────
--[[ Each style is anime hair made of the shapes Roblox has built in (nothing to upload):
	the crown   a ball stretched over the top of the head (HairCap) and one round the back of it,
	            a shade darker (HairBack)
	locks       long thin wedges lying on the head, each one a point: the fringe's, stopping above
	            the brows , the side locks framing the face, the nape's
	tufts       wedges standing out of the hair (spikes, a crest, a cowlick)
	features    tails, buns, braids and curls: balls and stretched balls, under the kit's names for
	            them (HairTail, HairBun, HairSpike ...: with the kit and no sculpted cut, the kit's
	            plain hair draws them), and the points at their ends
	Every piece but a feature stands in for the kit's sculpted hair (CoveredBy = "HairShell"); with
	a sculpted cut of the kit's own (kitRole) every piece does. A style with its sides bare (bare =
	true: the mohawk, the top knot) has no such stand-in when it isn't standing in for its own cut:
	the kit's plain hair would cover the head, so the kit draws its pieces one by one (under a lid,
	where a sculpted cut too tall for it is swapped for its block style, and for Roblox hair that
	can't load). R6Rig.BLOCK_STYLES lists the styles
	(each a close stand-in for one of the kit's cuts, Looks.HAIR's fallback); none is over 20 parts. ]]

-- the round head's radius at a height (round about Y, its top and bottom rounded off)
local function headRadius(y: number): number
	local R = HEAD / 2
	local t = math.min(1, math.abs(y) / R)
	return R * (1 - t ^ (2 / 0.45)) ^ (0.45 / 2)
end
-- a point on the round head: `a` degrees round from the middle of the face (+ toward +X), at height
-- y, `out` off it; and the way out of the head there
local function onHead(a: number, y: number, out: number): (Vector3, Vector3)
	y = math.clamp(y, -0.6, 0.6)
	local slope = (headRadius(y + 0.01) - headRadius(y - 0.01)) / 0.02
	local s, c = math.sin(math.rad(a)), math.cos(math.rad(a))
	local n = Vector3.new(s, -slope, -c).Unit
	local r = headRadius(y)
	return Vector3.new(r * s, y, -r * c) + n * out, n
end
-- a lock: a long thin wedge (a right triangle, `t` thick) from its root edge, `w` wide about
-- `root`, to its point at `tip` (in the head's space), turned so the two run straight between them.
-- Its back lies on the line from root to point, `n` the way it's thick (lift 0.5: centred on the
-- line, a tuft standing out); `hand` the side its straight edge is on
local function lockFrame(root: Vector3, tip: Vector3, n: Vector3, w: number, t: number, hand: number, lift: number): (Vector3, CFrame)
	local axis = tip - root
	local D = math.max(axis.Magnitude, 0.02)
	local d = axis / D
	local nn = n - d * n:Dot(d)
	nn = if nn.Magnitude > 1e-4 then nn.Unit else Vector3.xAxis
	local q = d:Cross(nn) * hand
	local hz = w / 2
	local hy = math.sqrt(math.max(D * D - hz * hz, 1e-4)) / 2
	local phi = math.atan2(hz, 2 * hy)
	local ey = d * math.cos(phi) - q * math.sin(phi)
	local ez = d * math.sin(phi) + q * math.cos(phi)
	local centre = root + ey * hy + nn * (t * (0.5 - lift))
	return Vector3.new(t, hy * 2, w), CFrame.fromMatrix(centre, ey:Cross(ez), ey, ez)
end

local BLOCK_STYLES: { [string]: any } = {}
R6Rig.BLOCK_STYLES = BLOCK_STYLES
-- (the styles in the order a list shows them)
R6Rig.BLOCK_ORDER = {}
local function hairStyle(name: string, def: any)
	BLOCK_STYLES[name] = def
	table.insert(R6Rig.BLOCK_ORDER, name)
end

-- the crown: the cap over the top of the head (o.cap: its size, o.at: its middle, o.tilt: its
-- front up by that many degrees), and the back of the head down to the nape (o.back = false: none)
local function crown(B: any, o: any)
	B.ell("Cap", o.cap or Vector3.new(1.48, 0.84, 1.4), CFrame.new(o.at or Vector3.new(0, 0.34, 0.08)) * CFrame.Angles(math.rad(o.tilt or 12), 0, 0))
	if o.back ~= false then
		B.ell("Back", o.back or Vector3.new(1.38, 1.1, 1.3), CFrame.new(o.backAt or Vector3.new(0, -0.04, 0.1)), nil, B.under)
	end
end
-- locks lying on the head: each { a, y1, lean, w, y0, ro, to } (its point a degrees round at
-- height y1, `to` off the head; its root `lean` degrees back the other way at y0, `ro` off it: on
-- the cap there), the rest from o; o.hand: every one's straight edge that side (else its lean's)
local function locks(B: any, list: { any }, o: any)
	for _, l in list do
		local lean = l[3] or 0
		B.lock({ a = l[1], y1 = l[2], lean = lean, w = l[4] or o.w, y0 = l[5] or o.y0, rootOut = l[6] or o.ro, out = l[7] or o.to, t = o.t,
			hand = o.hand or (if lean >= 0 then 1 else -1), name = o.name, cover = o.cover, tint = o.tint })
	end
end
-- the fringe over the brow (its points over the brows stop above them)
local function fringe(B: any, list: { any }, o: any?)
	o = o or {}
	locks(B, list, { y0 = o.y0 or 0.56, w = o.w or 0.34, t = o.t or 0.07, ro = o.ro or 0.03, to = o.to or 0.012, hand = o.hand })
end
-- the side locks framing the face, a pair (from y0 down to y1, a degrees round; lean: the point
-- that many degrees nearer the face)
local function frame(B: any, o: any)
	local lean = o.lean or 6
	for _, s in { -1, 1 } do
		B.lock({ a = s * ((o.a or 64) - lean), y1 = o.y1 or -0.12, lean = -s * lean, y0 = o.y0 or 0.45, w = o.w or 0.28, t = o.t or 0.07,
			rootOut = o.ro or 0.1, out = o.to or 0.012, hand = -s, name = o.name, cover = o.cover })
	end
end
-- the locks down the back of the head: n of them, from y0 (on the cap) down to y1, their points
-- spreading `splay` of their angle round
local function nape(B: any, o: any)
	local n = o.n or 4
	for i = 1, n do
		local a = 180 + (i - (n + 1) / 2) * (o.spread or 26)
		local lean = (a - 180) * (o.splay or 0.2)
		B.lock({ a = a, y1 = o.y1 or -0.45, lean = -lean, y0 = o.y0 or 0.32, w = o.w or 0.36, t = o.t or 0.08, rootOut = o.ro or 0.12,
			out = o.to or 0.03, hand = if lean >= 0 then -1 else 1, name = o.name, cover = o.cover })
	end
end
-- tufts standing out of the crown: each { a, y, len, up, twist, w } (from the hair at a degrees
-- round and height y, `len` out along the way out of the head there tipped `up` degrees toward the
-- top; flat across the way round, turned `twist` degrees about its length)
local function tufts(B: any, list: { any }, o: any?)
	o = o or {}
	for _, l in list do
		B.tuftAt({ a = l[1], y = l[2], len = l[3], up = l[4] or 0, twist = l[5] or 0, w = l[6] or o.w or 0.26, t = o.t or 0.09,
			depth = o.depth, name = o.name, cover = o.cover })
	end
end

-- hair cropped close (a buzz cut, shaved sides): a cap a shade darker, over the whole head above
-- its hairline (round the head's flat top, which a cap any closer would leave bare), and the back
local function shaved(B: any, back: boolean?)
	B.ell("Cap", Vector3.new(1.36, 1.0, 1.4), CFrame.new(0, 0.26, 0.08) * CFrame.Angles(math.rad(16), 0, 0), nil, B.shaved)
	if back ~= false then
		B.ell("Back", Vector3.new(1.3, 0.96, 1.24), CFrame.new(0, -0.06, 0.1), nil, B.shaved)
	end
end

-- ── the styles ──
-- (fringes: { a, y1, lean, w, y0 } each. Over the brows (11 to 33 degrees round) a point stops at
-- 0.26 or higher; between them it may come lower)
local F_EVEN = { { -42, 0.3, -5 }, { -21, 0.27, -2 }, { 0, 0.21, 0 }, { 21, 0.27, 2 }, { 42, 0.3, 5 } }
local F_SWEPT = { { -46, 0.33, 14 }, { -26, 0.28, 14 }, { -6, 0.235, 14 }, { 14, 0.265, 14 }, { 34, 0.255, 16 } }
local F_SPIKY = { { -44, 0.29, -14 }, { -22, 0.265, -8 }, { 0, 0.2, 6 }, { 22, 0.265, 10 }, { 44, 0.29, 16 } }
local F_MESSY = { { -46, 0.27, -10 }, { -28, 0.265, 8 }, { -10, 0.22, -6 }, { 8, 0.23, 10 }, { 27, 0.27, -5 }, { 46, 0.29, 12 } }
local F_PARTED = { { -48, 0.08, -16, 0.36, 0.58 }, { -24, 0.275, -14, 0.32 }, { 24, 0.275, 14, 0.32 }, { 48, 0.08, 16, 0.36, 0.58 } }
local F_SHORT = { { -36, 0.33, -4 }, { -12, 0.3, 4 }, { 12, 0.3, -4 }, { 36, 0.33, 4 } }

-- (a piece along a line, its Y from p0 to p1; `side` the way its X lies)
local function along(p0: Vector3, p1: Vector3, side: Vector3?): CFrame
	local y = (p1 - p0).Unit
	local x = side or Vector3.xAxis
	x = x - y * x:Dot(y)
	x = if x.Magnitude > 1e-3 then x.Unit else (Vector3.zAxis - y * y.Z).Unit
	return CFrame.fromMatrix((p0 + p1) / 2, x, y, x:Cross(y))
end
-- a stretched ball from p0 to p1, w wide (across `side`) and d deep
local function span(B: any, name: string, p0: Vector3, p1: Vector3, w: number, d: number, cover: any, side: Vector3?): BasePart
	local size = Vector3.new(w, (p1 - p0).Magnitude, d)
	if cover == true then
		return B.feature(name, size, along(p0, p1, side))
	end
	return B.ell(name, size, along(p0, p1, side), cover)
end
-- a point at the end of a feature: a wedge from `root` to `tip`, flat across `n`, hidden with the
-- feature when the kit draws it
local function point(B: any, of: string, root: Vector3, tip: Vector3, n: Vector3, w: number, t: number, hand: number?): BasePart
	return B.tuft(of .. "Tip", root, tip, n, w, t, hand, "Hair" .. of)
end
-- a blunt-cut band of hair on the head: n straight panels round it from a0 to a1 degrees, from y0
-- down to y1 (their lower edges level), `t` thick
local function bluntBand(B: any, a0: number, a1: number, n: number, y0: number, y1: number, t: number)
	for i = 1, n do
		local a = a0 + (i - 0.5) * (a1 - a0) / n
		local r = headRadius((y0 + y1) / 2)
		local w = 2 * r * math.sin(math.rad(math.abs(a1 - a0) / n / 2)) + 0.05
		local top = onHead(a, y0, 0.035)
		local bot = onHead(a, y1, 0.035)
		local mid = (top + bot) / 2
		local up = (top - bot).Unit
		local outward = Vector3.new(math.sin(math.rad(a)), 0, -math.cos(math.rad(a)))
		local right = up:Cross(outward).Unit
		local back = right:Cross(up) -- (the way out of the head: the panel's face on the line, set off
		-- the head enough that the forehead's curve between its edges stays under it)
		B.block("Lock", Vector3.new(w, (top - bot).Magnitude, t), CFrame.fromMatrix(mid - back * (t / 2), right, up, back))
	end
end

hairStyle("crop", {
	build = function(B)
		crown(B, {})
		fringe(B, F_EVEN)
		frame(B, { y1 = -0.1 })
		nape(B, {})
		tufts(B, { { 170, 0.56, 0.2, 35, 20 } })
	end,
})
hairStyle("buzz", {
	build = function(B)
		-- (cropped close all over, a shade darker)
		shaved(B)
	end,
})
hairStyle("pixie", {
	build = function(B)
		crown(B, { cap = Vector3.new(1.46, 0.84, 1.4) })
		fringe(B, F_SWEPT)
		frame(B, { y1 = 0.02, lean = 4 })
		nape(B, { n = 3, y1 = -0.32, w = 0.32 })
		tufts(B, { { 150, 0.55, 0.18, 30, -20 } })
	end,
})
hairStyle("messy", {
	build = function(B)
		crown(B, {})
		fringe(B, F_MESSY)
		frame(B, { y1 = -0.14, lean = -4 })
		nape(B, { splay = 0.45 })
		tufts(B, { { 140, 0.5, 0.2, 10, 30 }, { 190, 0.56, 0.22, 35, -10 }, { 235, 0.48, 0.2, 5, -30 } })
	end,
})
hairStyle("shaggy", {
	build = function(B)
		crown(B, { cap = Vector3.new(1.5, 0.86, 1.44) })
		fringe(B, { { -44, 0.25, -8 }, { -22, 0.26, 6 }, { 0, 0.2, -4 }, { 22, 0.26, 8 }, { 44, 0.25, 10 } }, { w = 0.36 })
		frame(B, { y1 = -0.34, w = 0.3 })
		for _, s in { -1, 1 } do
			B.lock({ a = s * 104, y1 = -0.4, lean = s * -10, y0 = 0.4, w = 0.34, t = 0.08, rootOut = 0.12, out = 0.03, hand = s })
		end
		nape(B, { n = 5, spread = 22, y1 = -0.6, splay = 0.3 })
		tufts(B, { { 175, 0.55, 0.18, 30, 15 } })
	end,
})
hairStyle("wolf", {
	build = function(B)
		crown(B, { cap = Vector3.new(1.52, 0.9, 1.46), at = Vector3.new(0, 0.36, 0.09) })
		fringe(B, F_SPIKY)
		frame(B, { y1 = -0.26, lean = 2 })
		-- (the back long and flicked out: a mullet's)
		nape(B, { n = 5, spread = 24, y1 = -0.72, splay = 0.55, y0 = 0.3, w = 0.34 })
		tufts(B, { { 120, 0.42, 0.24, -5, 20 }, { 180, 0.55, 0.24, 30, 0 }, { 240, 0.42, 0.24, -5, -20 } })
	end,
})
hairStyle("spiky", {
	build = function(B)
		crown(B, {})
		fringe(B, F_SPIKY)
		frame(B, { y1 = -0.08, lean = -6 })
		-- (big spikes up and back: the kit draws them as its spikes)
		for i, s in { { 150, 0.52, 0.5, 40 }, { 210, 0.52, 0.5, 40 }, { 180, 0.3, 0.46, 0 }, { 108, 0.46, 0.32, 34 }, { 252, 0.46, 0.32, 34 }, { 180, 0.6, 0.5, 70 } } do
			B.tuftAt({ a = s[1], y = s[2], len = s[3], up = s[4], twist = (i % 2) * 40 - 20, w = 0.34, t = 0.14, depth = 0.0, name = "Spike" .. i, cover = false })
		end
	end,
})
hairStyle("mohawk", {
	bare = true,
	build = function(B)
		-- (only a strip down the middle, from the hairline over the top to the nape, the sides bare
		-- as the kit's cut has them: the crest on top with spikes along it, flat across the head,
		-- and the strip lying on the head in front of it and down the back)
		span(B, "Strip", (onHead(0, 0.4, 0.03)), Vector3.new(0, 0.66, -0.2), 0.3, 0.2)
		span(B, "Strip", Vector3.new(0, 0.66, 0.25), (onHead(180, 0.38, 0.03)), 0.3, 0.2)
		span(B, "Strip", (onHead(180, 0.42, 0.03)), (onHead(180, -0.2, 0.03)), 0.3, 0.2)
		B.ell("Crest", Vector3.new(0.42, 0.56, 1.42), CFrame.new(0, 0.7, 0.06) * CFrame.Angles(math.rad(10), 0, 0))
		for i, s in { { 0.58, -0.46, 0.82, -0.66 }, { 0.74, -0.18, 1.12, -0.24 }, { 0.76, 0.1, 1.14, 0.16 }, { 0.68, 0.38, 1.0, 0.56 }, { 0.42, 0.6, 0.56, 0.88 } } do
			B.tuft("Spike" .. i, Vector3.new(0, s[1], s[2]), Vector3.new(0, s[3], s[4]), Vector3.xAxis, 0.34, 0.2, 1, false)
		end
	end,
})
hairStyle("slick", {
	tied = true,
	build = function(B)
		crown(B, { cap = Vector3.new(1.42, 0.8, 1.42), at = Vector3.new(0, 0.33, 0.1), tilt = 20 })
		-- (combed back: locks over the top toward the crown, and one loose over the brow)
		for _, a in { -40, -14, 14, 40 } do
			B.lock({ a = a, y1 = 0.56, lean = 0, y0 = 0.4, w = 0.32, t = 0.06, rootOut = 0.005, out = 0.1, hand = if a > 0 then 1 else -1 })
		end
		B.lock({ a = 14, y1 = 0.27, lean = -10, y0 = 0.5, w = 0.14, t = 0.05, rootOut = 0.03, out = 0.012 })
		nape(B, { n = 3, y1 = -0.34, splay = 0.1 })
	end,
})
hairStyle("pompadour", {
	build = function(B)
		crown(B, { cap = Vector3.new(1.4, 0.8, 1.42), at = Vector3.new(0, 0.32, 0.1), tilt = 16 })
		-- (the quiff: swept up and back off the brow)
		B.feature("Swoop", Vector3.new(1.0, 0.5, 0.86), CFrame.new(0, 0.62, -0.2) * CFrame.Angles(math.rad(-22), 0, 0))
		for i, s in { { -22, 0.72, 0.34, 60, -20 }, { 0, 0.78, 0.38, 70, 0 }, { 22, 0.72, 0.34, 60, 20 } } do
			local root = Vector3.new(math.sin(math.rad(s[1])) * 0.36, s[2], -0.36)
			local dir = Vector3.new(math.sin(math.rad(s[5])) * 0.2, math.sin(math.rad(s[4])), math.cos(math.rad(s[4])) * 0.6).Unit
			point(B, "Swoop", root, root + dir * s[3], Vector3.xAxis, 0.3, 0.1)
		end
		frame(B, { y1 = 0.0, w = 0.24 })
		nape(B, { n = 3, y1 = -0.36 })
	end,
})
hairStyle("undercut", {
	build = function(B)
		-- (shaved close at the sides and the back, a shade darker; the top long and swept over)
		shaved(B)
		B.feature("Swoop", Vector3.new(1.06, 0.4, 1.36), CFrame.new(0.05, 0.6, 0.04) * CFrame.Angles(math.rad(8), 0, math.rad(-6)))
		locks(B, { { -40, 0.33, 18 }, { -18, 0.27, 18 }, { 4, 0.25, 20 }, { 26, 0.29, 22 } }, { y0 = 0.62, w = 0.36, t = 0.08, ro = 0.08, to = 0.02, hand = 1 })
	end,
})
hairStyle("sidecut", {
	build = function(B)
		-- (one side shaved, a shade darker; the rest long and swept to the other)
		shaved(B, false)
		B.ell("Swoop", Vector3.new(1.18, 0.86, 1.44), CFrame.new(0.14, 0.36, 0.08) * CFrame.Angles(math.rad(12), 0, math.rad(-8)))
		B.ell("Back", Vector3.new(1.0, 1.0, 1.2), CFrame.new(0.2, -0.02, 0.12))
		locks(B, { { -24, 0.29, 20 }, { -4, 0.25, 22 }, { 18, 0.27, 22 }, { 40, 0.2, 18 } }, { y0 = 0.6, w = 0.36, t = 0.08, ro = 0.06, to = 0.014, hand = 1 })
		B.lock({ a = 62, y1 = -0.3, lean = -8, y0 = 0.45, w = 0.3, t = 0.08, rootOut = 0.1, out = 0.012, hand = -1 })
		nape(B, { n = 3, y1 = -0.45, spread = 26, splay = 0.2 })
	end,
})
hairStyle("sideswept", {
	build = function(B)
		crown(B, {})
		fringe(B, { { -46, 0.33, 16 }, { -28, 0.29, 18 }, { -10, 0.25, 18 }, { 8, 0.255, 18 }, { 26, 0.26, 18 }, { 44, 0.14, 14 } }, { hand = 1 })
		frame(B, { y1 = -0.18 })
		nape(B, { n = 3, y1 = -0.42 })
		tufts(B, { { 200, 0.55, 0.18, 30, 10 } })
	end,
})
hairStyle("curtain", {
	build = function(B)
		crown(B, {})
		fringe(B, F_PARTED)
		frame(B, { y1 = -0.34, a = 66, lean = 8 })
		nape(B, { n = 4, y1 = -0.6, splay = 0.15 })
	end,
})
hairStyle("bob", {
	build = function(B)
		crown(B, { cap = Vector3.new(1.5, 0.86, 1.44) })
		bluntBand(B, -50, 50, 3, 0.5, 0.27, 0.07)
		for _, s in { -1, 1 } do
			B.feature(if s < 0 then "SideL" else "SideR", Vector3.new(0.3, 1.0, 0.98), CFrame.new(s * 0.58, -0.02, 0.12) * CFrame.Angles(0, 0, math.rad(s * 6)))
		end
		B.ell("Back", Vector3.new(1.36, 1.1, 1.3), CFrame.new(0, -0.06, 0.1), nil, B.under)
		frame(B, { y1 = -0.46, a = 58, lean = 6, w = 0.3, ro = 0.08 })
		nape(B, { n = 3, y1 = -0.54, y0 = 0.2, splay = 0.05 })
	end,
})
hairStyle("hime", {
	build = function(B)
		crown(B, { back = Vector3.new(1.38, 1.2, 1.3), backAt = Vector3.new(0, -0.06, 0.1) })
		-- (cut straight across: the fringe at the brow, the side locks at the cheek, the back at the waist)
		bluntBand(B, -48, 48, 3, 0.52, 0.265, 0.07)
		-- (the side locks hang straight past the cheeks to the jaw)
		for _, s in { -1, 1 } do
			B.ell("Lock", Vector3.new(0.16, 0.9, 0.36), CFrame.new(s * 0.63, -0.03, -0.16))
		end
		-- (the fall down the back, rounded over the head, then hanging straight in three long locks
		-- round it, their ends level)
		B.feature("Fall", Vector3.new(1.32, 1.7, 0.34), CFrame.new(0, -0.36, 0.6))
		for _, a in { 150, 180, 210 } do
			local r = 0.66
			local cf = CFrame.new(r * math.sin(math.rad(a)), -0.78, -r * math.cos(math.rad(a))) * CFrame.Angles(0, -math.rad(a), 0)
			B.ell("FallEnd", Vector3.new(0.5, 1.0, 0.24), cf, "HairFall")
		end
	end,
})
hairStyle("long", {
	build = function(B)
		crown(B, {})
		fringe(B, F_EVEN)
		-- (in front of the shoulders, the locks from the temples; behind, the fall down the back, in
		-- three long locks)
		for _, s in { -1, 1 } do
			span(B, "Lock", (onHead(s * 64, 0.3, 0.05)), Vector3.new(s * 0.62, -1.02, -0.58), 0.22, 0.15)
		end
		B.feature("Fall", Vector3.new(1.24, 1.9, 0.26), CFrame.new(0, -0.48, 0.66))
		for i = -1, 1 do
			B.wedge("FallLock", Vector3.new(i * 0.34, 0.3, 0.68), Vector3.new(i * 0.48, if i == 0 then -1.62 else -1.46, 0.74 - math.abs(i) * 0.04),
				Vector3.new(i * 0.6, 0, 1).Unit, 0.52, 0.09, if i < 0 then 1 else -1, 0, "HairFall")
		end
	end,
})
hairStyle("wavy", {
	build = function(B)
		crown(B, {})
		fringe(B, F_PARTED)
		-- (in front of the shoulders, two waves each side; behind, the fall and its curls)
		for _, s in { -1, 1 } do
			span(B, "Wave", (onHead(s * 66, 0.2, 0.04)), Vector3.new(s * 0.7, -0.4, -0.42), 0.3, 0.28)
			span(B, "Wave", Vector3.new(s * 0.7, -0.36, -0.42), Vector3.new(s * 0.6, -0.95, -0.62), 0.32, 0.26)
		end
		B.feature("Fall", Vector3.new(1.4, 1.8, 0.36), CFrame.new(0, -0.4, 0.68))
		for _, s in { -1, 1 } do
			span(B, "Wave", Vector3.new(s * 0.52, 0.06, 0.52), Vector3.new(s * 0.68, -0.9, 0.5), 0.32, 0.3)
			B.ball("Curl", 0.5, Vector3.new(s * 0.42, -1.25, 0.7))
		end
		B.ball("Curl", 0.46, Vector3.new(0, -1.35, 0.72))
	end,
})
hairStyle("ponytail", {
	tied = true,
	build = function(B)
		crown(B, { tilt = 16 })
		fringe(B, F_EVEN)
		frame(B, { y1 = -0.06, w = 0.24 })
		-- (tied at the nape and hanging down the back)
		B.ball("Tie", 0.26, Vector3.new(0, -0.22, 0.66))
		B.feature("Tail", Vector3.new(0.4, 1.0, 0.34), CFrame.new(0, -0.78, 0.78) * CFrame.Angles(math.rad(-6), 0, 0))
		point(B, "Tail", Vector3.new(0, -1.15, 0.8), Vector3.new(0.04, -1.5, 0.8), Vector3.new(0, 0, 1), 0.34, 0.12)
	end,
})
hairStyle("ponytail_high", {
	tied = true,
	build = function(B)
		crown(B, { tilt = 16 })
		fringe(B, F_EVEN)
		frame(B, { y1 = -0.06, w = 0.24 })
		-- (tied high at the back of the crown, the tail arcing out and down)
		B.ball("Tie", 0.28, Vector3.new(0, 0.46, 0.62))
		B.feature("Tail", Vector3.new(0.46, 0.7, 0.42), CFrame.new(0, 0.28, 0.9) * CFrame.Angles(math.rad(-40), 0, 0))
		span(B, "TailEnd", Vector3.new(0, 0.12, 1.02), Vector3.new(0, -0.62, 1.0), 0.4, 0.34, "HairTail")
		point(B, "Tail", Vector3.new(0, -0.5, 1.0), Vector3.new(0.05, -0.95, 0.96), Vector3.new(0, 0, 1), 0.34, 0.12)
	end,
})
hairStyle("bun", {
	tied = true,
	build = function(B)
		crown(B, { tilt = 16 })
		fringe(B, F_SHORT, { y0 = 0.54 })
		frame(B, { y1 = 0.0, w = 0.22 })
		B.ball("Bun", 0.62, Vector3.new(0, 0.5, 0.56))
		B.ball("Tie", 0.36, Vector3.new(0, 0.42, 0.42))
	end,
})
hairStyle("topknot", {
	tied = true,
	bare = true,
	build = function(B)
		-- (hair on top only, the sides and back bare as the kit's cut has them, drawn back into a
		-- knot at the back of the crown)
		B.ell("Top", Vector3.new(1.12, 0.5, 1.24), CFrame.new(0, 0.5, 0.04))
		B.ball("Bun", 0.46, Vector3.new(0, 0.8, 0.4))
		B.feature("Tie", Vector3.new(0.34, 0.16, 0.34), CFrame.new(0, 0.66, 0.3) * CFrame.Angles(math.rad(40), 0, 0))
	end,
})
hairStyle("twin_buns", {
	build = function(B)
		crown(B, {})
		fringe(B, F_EVEN)
		frame(B, { y1 = -0.2 })
		for _, s in { -1, 1 } do
			B.ball("Bun", 0.58, Vector3.new(s * 0.42, 0.8, 0.14))
		end
		nape(B, { n = 3, y1 = -0.4 })
	end,
})
hairStyle("braid", {
	tied = true,
	build = function(B)
		crown(B, { tilt = 16 })
		fringe(B, F_EVEN)
		frame(B, { y1 = -0.1, w = 0.24 })
		-- (one braid down the back: its knots alternate side to side, smaller as it goes)
		B.ball("Tie", 0.26, Vector3.new(0, -0.24, 0.68))
		for i = 0, 4 do
			local d = 0.32 - i * 0.025
			B.feature("Braid", Vector3.new(d * 1.1, d * 1.05, d), CFrame.new((i % 2 * 2 - 1) * 0.04, -0.46 - i * 0.24, 0.74) * CFrame.Angles(0, 0, math.rad((i % 2 * 2 - 1) * 20)))
		end
		point(B, "Braid", Vector3.new(0, -1.5, 0.74), Vector3.new(0.02, -1.8, 0.74), Vector3.new(0, 0, 1), 0.24, 0.1)
	end,
})
hairStyle("twintails", {
	build = function(B)
		crown(B, {})
		fringe(B, F_EVEN)
		frame(B, { y1 = -0.16, w = 0.24 })
		for _, s in { -1, 1 } do
			B.ball("Tie", 0.26, Vector3.new(s * 0.62, 0.34, 0.26))
			local top, bot = Vector3.new(s * 0.78, 0.24, 0.36), Vector3.new(s * 0.86, -0.95, 0.66)
			B.feature("Twin", Vector3.new(0.38, (bot - top).Magnitude, 0.34), along(top, bot))
			point(B, "Twin", bot + (top - bot).Unit * 0.12, bot + (bot - top).Unit * 0.32, Vector3.new(0, 0, 1), 0.3, 0.1)
		end
	end,
})
hairStyle("curls", {
	build = function(B)
		crown(B, {})
		-- (curls all over: balls round the crown, the sides and the back, and over the brow)
		local i = 0
		for _, c in { { 0, 0.42, 0.3 }, { -28, 0.38, 0.28 }, { 28, 0.38, 0.28 }, { -60, 0.3, 0.34 }, { 60, 0.3, 0.34 }, { -100, 0.1, 0.38 }, { 100, 0.1, 0.38 },
			{ -145, 0.15, 0.4 }, { 145, 0.15, 0.4 }, { 180, 0.05, 0.4 }, { -40, 0.6, 0.36 }, { 40, 0.6, 0.36 }, { 180, 0.5, 0.42 } } do
			i += 1
			B.ball("Curl", c[3], (onHead(c[1], c[2], c[3] * 0.25)))
		end
	end,
})
hairStyle("afro", {
	build = function(B)
		-- (a round cloud of curls: a big ball over the head, and curls round its outline, half in it)
		-- (round to the ears at the sides, framing the face)
		local at = Vector3.new(0, 0.52, 0.16)
		B.ell("Cap", Vector3.new(1.84, 1.28, 1.72), CFrame.new(at) * CFrame.Angles(math.rad(10), 0, 0))
		B.ell("Back", Vector3.new(1.7, 1.2, 1.42), CFrame.new(0, 0.04, 0.2), nil, B.under)
		for _, c in { { 62, 0 }, { 34, -38 }, { 34, 38 }, { 8, -72 }, { 8, 72 }, { -30, -100 }, { -30, 100 }, { 18, -136 }, { 18, 136 }, { -16, 180 }, { 40, 180 }, { 70, 120 }, { 70, -120 } } do
			local la, lo = math.rad(c[1]), math.rad(c[2])
			B.ball("Curl", 0.5, at + Vector3.new(math.cos(la) * math.sin(lo) * 0.92, math.sin(la) * 0.64, -math.cos(la) * math.cos(lo) * 0.86) * 0.76)
		end
	end,
})
hairStyle("locs", {
	build = function(B)
		crown(B, {})
		-- (locs hanging round the head to the shoulders, and a few over the brow's sides)
		for _, a in { -62, -88, -115, -142, 180, 142, 115, 88, 62 } do
			local root = onHead(a, 0.28, 0.06)
			local tip = onHead(a, -0.5, 0.18)
			span(B, "Tail", root, tip, 0.18, 0.18, true)
		end
		locks(B, { { -38, 0.27, -8 }, { -12, 0.3, -4 }, { 12, 0.3, 4 }, { 38, 0.27, 8 } }, { y0 = 0.56, w = 0.2, t = 0.09, ro = 0.03, to = 0.014 })
	end,
})

-- the hair of shapes Roblox has built in: only where a client can't make meshes (Hunter/GarbClient)
local function blockHair(model: Model, head: BasePart, style: string, color: Color3)
	if style == "none" then
		return
	end
	local def = BLOCK_STYLES[style] or BLOCK_STYLES.crop
	-- (a piece in the head's space; `cover`: what it stands in for with the kit: the sculpted hair,
	-- or for a feature's detail the feature; nil for a feature, which the kit draws by its name)
	local function piece(class: string, name: string, size: Vector3, cf: CFrame, cover: string?, tint: Color3?): BasePart
		local p = Instance.new(class) :: BasePart
		p.Name = "Hair" .. name
		p.Size = size
		p.Color = tint or color
		p.Material = Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.CanCollide, p.CanTouch, p.CanQuery, p.Massless, p.CastShadow = false, false, false, true, true
		local front=cf.Position.Z<-.39 and cf.Position.Y>-.13 and cf.Position.Y<.34
  p.CFrame=head.CFrame*(if front then cf+Vector3.new(0,.085,.035) else cf)
  -- (with a sculpted cut (kitRole) every piece stands in for it, features too: the cut has its own
  -- spikes, tail or bun, so the kit drawing the block ones as well put a second set over it)
  local by = if cover == "HairShell" then nil else cover
		if by then
			p:SetAttribute("CoveredBy", by)
		end
		local w = Instance.new("WeldConstraint")
		w.Part0 = head
		w.Part1 = p
		w.Parent = p
		p.Parent = model
		return p
	end
	local function coverOf(cover: any): string?
		return if cover == false then nil elseif cover == nil then "HairShell" else cover
	end
	local function sphere(p: BasePart): BasePart
		local sm = Instance.new("SpecialMesh")
		sm.MeshType = Enum.MeshType.Sphere
		sm.Parent = p
		return p
	end
	-- (the layers underneath a shade darker, and hair shaved close darker still: over pale hair, a
	-- touch of the skin under it would show, so it's greyed toward a mid tone)
	local B: any = { color = color, under = shade(color, 0.84), shaved = shade(color, 0.7):Lerp(Color3.fromRGB(96, 84, 76), 0.25) }
	-- (a ball stretched to its box, standing in for the sculpted hair)
	function B.ell(name: string, size: Vector3, cf: CFrame, cover: string?, tint: Color3?): BasePart
		return sphere(piece("Part", name, size, cf, coverOf(cover), tint))
	end
	-- (a feature, a ball stretched to its box: the kit draws it by its name)
	function B.feature(name: string, size: Vector3, cf: CFrame, tint: Color3?): BasePart
		return sphere(piece("Part", name, size, cf, nil, tint))
	end
	function B.ball(name: string, d: number, pos: Vector3, cover: string?, tint: Color3?): BasePart
		local p = piece("Part", name, Vector3.new(d, d, d), CFrame.new(pos), cover, tint) :: Part
		p.Shape = Enum.PartType.Ball
		return p
	end
	function B.block(name: string, size: Vector3, cf: CFrame, cover: string?, tint: Color3?): BasePart
		return piece("Part", name, size, cf, coverOf(cover), tint)
	end
	function B.wedge(name: string, root: Vector3, tip: Vector3, n: Vector3, w: number, t: number, hand: number, lift: number, cover: string?, tint: Color3?): BasePart
		local size, cf = lockFrame(root, tip, n, w, t, hand, lift)
		return piece("WedgePart", name, size, cf, cover, tint)
	end
	-- a lock lying on the head: its root at (a - lean, y0), its point at (a, y1)
	function B.lock(o: any): BasePart
		local root, n0 = onHead(o.a - (o.lean or 0), o.y0, o.rootOut or 0.02)
		local tip, n1 = onHead(o.a, o.y1, o.out or 0.01)
		return B.wedge(o.name or "Lock", root, tip, (n0 + n1).Unit, o.w or 0.28, o.t or 0.07, o.hand or 1, 0, coverOf(o.cover), o.tint)
	end
	-- a tuft standing out of the hair at (a, y) on the head (see tufts)
	function B.tuftAt(o: any): BasePart
		local root, n = onHead(o.a, o.y, o.depth or 0.04)
		local side = Vector3.yAxis:Cross(n)
		side = if side.Magnitude > 1e-3 then side.Unit else Vector3.xAxis
		local upward = n:Cross(side).Unit
		local up, tw = math.rad(o.up or 0), math.rad(o.twist or 0)
		local dir = n * math.cos(up) + upward * math.sin(up)
		local flat = side * math.cos(tw) + dir:Cross(side) * math.sin(tw)
		return B.tuft(o.name or "Lock", root, root + dir * o.len, dir:Cross(flat), o.w or 0.26, o.t or 0.09, o.hand, o.cover)
	end
	-- a tuft standing out of the hair: from `root` toward `tip` (head space), flat across `n`
	function B.tuft(name: string, root: Vector3, tip: Vector3, n: Vector3, w: number, t: number, hand: number?, cover: string?, tint: Color3?): BasePart
		return B.wedge(name, root, tip, n, w, t, hand or 1, 0.5, coverOf(cover), tint)
	end
	def.build(B)
end
R6Rig.blockHair = blockHair

-- the sculpted cut (tools/blender/hair_locks.py and hair_cuts.py, packed with the clothes): one mesh, its
-- second colour (dyed tips, streaks: Looks.HAIR_TINTS) in its paint
local function sculptedHair(ctx: any, look: any, style: string, color: Color3, kit: string)
	local tint = look.hairTint
	local second = if tint and tint ~= "none" then Looks.color("HAIR_DYES", look.hairDye2) else nil
	for _, p in Garb.put(ctx, ctx.parts.Head, kit, { main = { color = color } }) do
		p.Name = "HairShell"
		p.Size *= Vector3.new(1.015, 1.018, 1.025)
		if second then
			p:SetAttribute("GarbTint", tint .. ";" .. c3(second):ToHex())
		end
	end
	ctx.model:SetAttribute("HairStyle", style)
end
-- (Hunter/GarbClient, where no mesh can be made)
function R6Rig.plainHair(model: Instance)
	local head, shell, style = model:FindFirstChild("Head"), model:FindFirstChild("HairShell"), model:GetAttribute("HairStyle")
	if head and shell and style and not model:FindFirstChild("HairPlain") then
		local mark = Instance.new("Folder")
		mark.Name = "HairPlain"
		mark.Parent = model
		blockHair(model :: Model, head :: BasePart, style, (shell :: BasePart).Color)
	end
end

-- ── what's carried and worn ────────────────────────────────────────────────
-- the armours whose cuirass covers the whole front of the top
local COVERS_CHEST = { plate = true, heavy = true, brigandine = true, scale = true, dragon_scale = true, full_plate = true, holy_plate = true, spiked = true, chainmail = true, leather_armor = true, shadow_leather = true }

-- the weapon a rig carries: a real weapon (opts.weapon = { base, stars, shiny }, from a life's
-- equipped gear) or the look's own pick (a workshop weapon, ★)
local function weaponOn(model: Model, _parts: any, look: any, item: any?)
	if type(item) == "table" and item.base then
		WeaponModels.attach(model, item.base, item.stars, item.shiny)
	else
		local kind = look.weapon or "none"
		if kind ~= "none" then
			WeaponModels.attach(model, kind, 1, false)
		end
	end
	-- (WeaponModels.attach holds it at the arm's end itself, and gives a pole its wrist)
end

-- accessories (Hunter/Accessories.luau): up to Accessories.MAX_WORN in eight slots, each a modelled
-- piece at its spot (Hunter/GarbSets.jewel). A second ring or bracer goes on the left. No hands and
-- no ears: a ring is worn at the arm's end, and the "ears" slot's jewels go in the hair at the sides
-- of the face, in pairs. Wardrobe pieces (gloves, masks, capes, wings) are put on the look before
-- it's dressed (R6Rig.build) and drawn with it.
local Accessories = Looks.Accessories
-- where an accessory's pieces sit on what's under them (Hunter/GarbFit), worked out once a limb. (an armband
-- under a plate has its place there already: Garb.under)
local function fitOf(ctx: any, pieces: { string }, spot: string): (limb: string, placed: boolean?) -> (Vector3?, Vector3?)
	local known: { [string]: { any } } = {}
	return function(limb: string, placed: boolean?)
		if placed or limb == "Head" then
			return nil, nil
		end
		local k = known[limb]
		if not k then
			local ok, shift, scale = pcall(GarbFit.fit, ctx, limb, pieces, spot)
			k = if ok then { shift, scale } else {}
			known[limb] = k
		end
		return k[1], k[2]
	end
end
local function accessoryOn(ctx: any, a: any, n: number)
	if a.wear then
		return -- (a piece of the look: drawn with it)
	end
	local parts, pad = ctx.parts, ctx.pad
	if a.pieces then
		-- (a Gate's own things, Hunter/WearablesGate: every colour is the piece's own)
		if not ctx.garb then
			return
		end
		local paints: any = {}
		for slot, t in a.paint do
			paints[slot] = Garb.paint(ctx, t)
		end
		local chest = a.spot == "neck" or a.spot == "chest"
		local out = if chest then math.min(0, (ctx.chestZ or -0.62) + 0.60) else 0
		local wide = if a.spot == "head" and not a.cap then Outfit.bandWide(ctx) else 1
		local bald = a.spot == "head" and a.cap ~= nil and (Looks.find("HAIR", ctx.look.hair) or {}).id == 0 -- (a hat made for hair under it)
		-- (a chest rig is strapped out over a suit of armour, as Hunter/BodyGear's own are)
		local far = if a.spot == "rig" then math.max(0.62, -(ctx.chestZ or -0.62) + 0.02) / 0.62 else 1
		local fitted = fitOf(ctx, a.pieces, a.spot)
		for _, name in a.pieces do
			local d = Garb.info(name)
			if not d then
				continue
			end
			local on = if d.limb == "torso" then { "Torso" } elseif d.limb == "head" then { "Head" } else { "Right " .. (if d.limb == "arm" then "Arm" else "Leg"), "Left " .. (if d.limb == "arm" then "Arm" else "Leg") }
			for i, limb in on do
				if #on == 2 and (a.side == "L" and i == 1 or a.side == "R" and i == 2 or a.spot == "hand" and i == (if n > 1 then 1 else 2)) then
					continue
				end
				local down, big = nil, nil
				if a.spot == "band" then down, big = Garb.under(ctx, parts[limb], name) end
				local fs, fk = fitted(limb, down ~= nil)
				if fs or fk then
					Garb.put(ctx, parts[limb], name, paints, { shift = fs or down, scale = fk })
					continue
				end
				Garb.put(ctx, parts[limb], name, paints, { shift = if chest then Vector3.new(0, 0, out) else down, fit = if d.limb == "head" then "stiff" else nil,
					scale = if bald then Vector3.new(0.9, 0.92, 0.9) elseif wide > 1 then Vector3.new(wide, 1, wide) elseif far > 1 then Vector3.new(1.03, 1, far) else big })
			end
		end
		return
	end
	local c = c3(a.color)
	local glow = if a.glow then c3(a.glow) else nil
	-- the modelled piece (Hunter/GarbSets.jewel), in its own colour, out on whatever is under it
	local pieces = if ctx.garb then GarbSets.jewel(a.spot, a.kind) else nil
	if pieces and a.body then
		-- (body gear: in its own colours; a rig strapped out over a suit of armour)
		local g = glow or shade(c, 1.35)
		local paints: any = {
			main = { color = c, reflect = 0.05 }, gem = { color = g, glow = true }, gold = Garb.paint(ctx, "gold~m"), metal = Garb.paint(ctx, "steel~m"),
			leather = Garb.paint(ctx, "leather"), dark = Garb.paint(ctx, "ink"), white = Garb.paint(ctx, "white"),
		}
		local far = math.max(0.62, -(ctx.chestZ or -0.62) + 0.02) / 0.62
		local both = a.spot == "pads" or a.kind == "thigh_plate" or a.kind == "thigh_wrap"
		local fitted = fitOf(ctx, pieces, a.spot)
		for _, name in pieces do
			local d = Garb.info(name)
			if not d then continue end
			if d.limb == "torso" then
				local fs, fk = fitted("Torso")
				Garb.put(ctx, parts.Torso, name, paints, { shift = fs, scale = if fk then fk elseif a.spot == "rig" and far > 1 then Vector3.new(1.03, 1, far) else nil })
			else
				local limb = if d.limb == "arm" then " Arm" else " Leg"
				for _, s in if both then { "Left", "Right" } elseif d.limb == "arm" then { "Left" } else { "Right" } do
					local down, big = nil, nil
					if a.spot == "band" then down, big = Garb.under(ctx, parts[s .. limb], name) end
					local fs, fk = fitted(s .. limb, down ~= nil)
					Garb.put(ctx, parts[s .. limb], name, paints, { shift = fs or down, scale = fk or big })
				end
			end
		end
		return
	end
	if pieces then
		local metal = a.spot ~= "waist" and a.kind ~= "ribbon" and a.kind ~= "beads" and a.kind ~= "wrap" and a.kind ~= "fur"
		local paints: any = {
			main = if metal then { color = c, reflect = 0.08 } else { color = c },
			gem = if glow then { color = glow, glow = true } else { color = shade(c, 1.35), reflect = 0.12 },
			trim = { color = glow or Color3.fromRGB(232, 184, 92) },
			metal = { color = c, reflect = 0.08 }, glow = { color = glow or Color3.fromRGB(255, 226, 150), glow = true },
			gold = Garb.paint(ctx, "gold~m"), leather = Garb.paint(ctx, "leather"), dark = Garb.paint(ctx, "ink"), white = Garb.paint(ctx, "white"),
		}
		if a.spot == "shoulder" and (a.kind == "spaulder" or a.kind == "bastion") and ctx.tier and ctx.tier.chest then
			-- (over a suit of armour it's one of the suit: its metal, its edges, only the gem its own)
			paints.main, paints.gold = { color = ctx.armorCol, reflect = 0.08 }, { color = ctx.trim, reflect = 0.08 }
		end
		local out = if (a.spot == "neck" or a.spot == "chest") and a.kind ~= "torc" and a.kind ~= "choker" then math.min(0, (ctx.chestZ or -0.62) + 0.60) else 0
		local fitted = fitOf(ctx, pieces, if a.kind == "torc" or a.kind == "choker" then "collar" else a.spot)
		for _, name in pieces do
			local d = Garb.info(name)
			if not d then continue end
			local where = if d.limb == "arm" then (if n > 1 then "Left Arm" elseif a.spot == "shoulder" then "Left Arm" else "Right Arm") elseif d.limb == "leg" then nil elseif d.limb == "head" then "Head" else "Torso"
			if d.limb == "arm" and a.kind == "mantle" or a.kind == "veil" and d.limb == "arm" or d.limb == "leg" then
				-- (what goes on both sides)
				local pair = if d.limb == "leg" then { "Left Leg", "Right Leg" } else { "Left Arm", "Right Arm" }
				for _, l in pair do Garb.put(ctx, parts[l], name, paints) end
			elseif where then
				local fs, fk = fitted(where)
				if a.kind == "halo" and ctx.hairTop then
					-- (a hand over the hair, however high that stands: over a crop it hung in the sky)
					local e = d[1]
					fs = Vector3.new(0, math.max(0.62, ctx.hairTop) + 0.14 - (e[8] - e[11] / 2), 0)
				end
				Garb.put(ctx, parts[where], name, paints, { shift = fs or Vector3.new(0, 0, out), fit = if d.limb == "head" then "stiff" else nil,
					scale = if fk then fk elseif a.spot == "head" and a.kind ~= "halo" and a.kind ~= "hairpin" then Vector3.new(Outfit.bandWide(ctx), 1, Outfit.bandWide(ctx)) else nil })
			end
		end
		return
	end
end
-- what a list of ids wears together (Accessories.fit: each slot up to its max, each spot up to its
-- cap, MAX_WORN in all), the life's own charm first
local function wornList(look: any, extra: { string }?): { any }
	local ids: { string } = table.clone(extra or {})
	for _, id in look.accessories or {} do
		local a = Accessories.find(id)
		if not (a and a.body) then -- (body gear is worn by equipping it, not by a look)
			table.insert(ids, id)
		end
	end
	local out = {}
	for _, id in Accessories.fit(ids, math.max(Accessories.MAX_WORN, #(extra or {})), extra ~= nil) do
		table.insert(out, Accessories.find(id))
	end
	return out
end
local function accessoriesOn(ctx: any)
	local n: { [string]: number } = {}
	local worn = {}
	for _, a in ctx.worn or {} do
		n[a.spot] = (n[a.spot] or 0) + 1
		accessoryOn(ctx, a, n[a.spot])
		table.insert(worn, a.id)
	end
	if #worn > 0 then
		ctx.model:SetAttribute("Accessories", table.concat(worn, ","))
	end
end

-- ── presence: what the life's rank shows on the body ───────────────────────
--[[ An awakened Hunter's rank shows on them (unless their look's presence is "plain"): mana motes
	rising round the feet that grow from a faint few at E to a storm at S, in the class's colour
	(tinted by the weapon's element); wisps of it and a light from B, sparks at S; the eyes glow
	from B (unless the look picked a glow of its own). The model carries PresenceRank and
	PresenceColor for the client (client/PlayerFx: mana trails at A and S, the vfx setting). ]]
local PRESENCE_RATE = { 2, 4, 7, 11, 18, 28 }
local CLASS_GLOW = { fighter = "red", mage = "blue", assassin = "violet", tanker = "white", ranger = "green", healer = "gold" }
local ELEMENT_GLOW = { fire = "red", frost = "white", lightning = "gold", venom = "green", void = "violet", holy = "gold", wind = "green", earth = "gold" }
function R6Rig.presence(class: string?, rank: number?, element: string?): (Color3, string)
	local cls = class and Looks.find("CLASSES", class)
	local base = c3(if cls then cls.color else Looks.RANK_COLORS[math.clamp(rank or 1, 0, 6)])
	local el = element and element ~= "none" and Weapons.ELEMENTS[element]
	local color = if el then base:Lerp(c3(el.color), 0.55) else base
	local glow = (if el then ELEMENT_GLOW[element :: string] else nil) or (class and CLASS_GLOW[class]) or "blue"
	return color, glow
end
local function presenceOn(model: Model, parts: any, look: any, rank: number, color: Color3)
	local torso: BasePart = parts.Torso
	local r = math.clamp(rank, 1, 6)
	model:SetAttribute("PresenceRank", r)
	model:SetAttribute("PresenceColor", color)
	local function emitter(name: string, at: Vector3, props: any): ParticleEmitter
		local att = Instance.new("Attachment")
		att.Name = name .. "Attachment"
		att.Position = at
		att.Parent = torso
		local p = Instance.new("ParticleEmitter")
		p.Name = name
		p.LightEmission = 1
		p.LightInfluence = 0
		p.EmissionDirection = Enum.NormalId.Top
		for k, v in props do
			(p :: any)[k] = v
		end
		p.Parent = att
		return p
	end
	-- the motes at the feet, rising (the look's own aura replaces them)
	if (look.aura or "none") == "none" then
		emitter("RankAura", Vector3.new(0, -2.6, 0), {
			Texture = "rbxasset://textures/particles/sparkles_main.dds",
			Color = ColorSequence.new(color, color:Lerp(Color3.new(1, 1, 1), 0.5)),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.18 + r * 0.05), NumberSequenceKeypoint.new(1, 0) }),
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55 - r * 0.06), NumberSequenceKeypoint.new(1, 1) }),
			Lifetime = NumberRange.new(0.9, 1.4 + r * 0.15),
			Rate = PRESENCE_RATE[r],
			Speed = NumberRange.new(1 + r * 0.25, 2 + r * 0.5),
			SpreadAngle = Vector2.new(35, 35),
			Acceleration = Vector3.new(0, 1 + r * 0.4, 0),
			ZOffset = 0.5,
		})
	end
	-- wisps of mana licking up the body from B, and its light
	if r >= 4 then
		emitter("RankWisps", Vector3.new(0, -1.4, 0), {
			Texture = "rbxasset://textures/particles/fire_main.dds",
			Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.35), color),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5 + (r - 4) * 0.3), NumberSequenceKeypoint.new(1, 0.1) }),
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.75 - (r - 4) * 0.12), NumberSequenceKeypoint.new(1, 1) }),
			Lifetime = NumberRange.new(0.5, 0.9),
			Rate = ({ 4, 9, 16 })[r - 3],
			Speed = NumberRange.new(1.5, 3),
			SpreadAngle = Vector2.new(20, 20),
			Acceleration = Vector3.new(0, 3, 0),
			Shape = Enum.ParticleEmitterShape.Box,
		}).ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		local light = Instance.new("PointLight")
		light.Name = "RankLight"
		light.Color = color
		light.Range = 6 + (r - 4) * 3
		light.Brightness = 0.35 + (r - 4) * 0.4
		light.Parent = torso
	end
	-- sparks crackling off an S-rank
	if r >= 6 then
		emitter("RankSparks", Vector3.new(0, 0, 0), {
			Texture = "rbxasset://textures/particles/fire_sparks_main.dds",
			Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.6)),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 0) }),
			Lifetime = NumberRange.new(0.3, 0.6),
			Rate = 6,
			Speed = NumberRange.new(4, 7),
			SpreadAngle = Vector2.new(180, 180),
			Drag = 4,
		})
	end
end

-- ── the aura: mana coming off the body (particles and a light, both cheap) ──
local function auraOn(model: Model, parts: any, look: any, rank: number?)
	local a = look.aura or "none"
	if a == "none" then
		return
	end
	local rgb = if a == "rank" then Looks.RANK_COLORS[math.clamp(rank or 0, 0, 6)] else Looks.color("AURA", a)
	local color = c3(rgb or { 90, 170, 255 })
	local torso: BasePart = parts.Torso
	local att = Instance.new("Attachment")
	att.Name = "AuraAttachment"
	att.Position = Vector3.new(0, -0.6, 0)
	att.Parent = torso
	local p = Instance.new("ParticleEmitter")
	p.Name = "Aura"
	p.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	p.Color = ColorSequence.new(color, color:Lerp(Color3.new(1, 1, 1), 0.4))
	p.LightEmission = 1
	p.LightInfluence = 0
	p.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
	p.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
	p.Lifetime = NumberRange.new(0.8, 1.6)
	p.Rate = 10 + 4 * (rank or 0)
	p.Speed = NumberRange.new(1.5, 3.5)
	p.SpreadAngle = Vector2.new(25, 25)
	p.Acceleration = Vector3.new(0, 2, 0)
	p.EmissionDirection = Enum.NormalId.Top
	p.Parent = att
	local light = Instance.new("PointLight")
	light.Name = "AuraLight"
	light.Color = color
	light.Range = 8
	light.Brightness = 0.7
	light.Parent = torso
	model:SetAttribute("Aura", a)
	model:SetAttribute("AuraRank", rank)
end
-- (what the rank and the aura hang on the torso: redress changes them together)
local GLOWS = { "RankAuraAttachment", "RankWispsAttachment", "RankSparksAttachment", "RankLight", "AuraAttachment", "AuraLight" }
local GLOW_SAYS = { "PresenceRank", "PresenceColor", "Aura", "AuraRank" }

-- the head's size against the classic one's (1.25 across, as its head mesh draws it)
local function headScale(head: BasePart): number
	local sm = head:FindFirstChildOfClass("SpecialMesh")
	if sm and sm.MeshType == Enum.MeshType.Head then
		return math.min(head.Size.X, head.Size.Z) * sm.Scale.X / 1.25
	end
	return math.min(head.Size.X, head.Size.Z) / 1.25
end
R6Rig.headScale = headScale

-- the haircut a look shows: its block style and its sculpted cut (what's worn on the head decides:
-- a helm or a hood has the close crop under it, a hat with a brim the cut made to show under one)
local function cutOf(look: any, hairDef: any, hw: any, cap: string?): (string, string)
	local style, kit = hairDef.fallback or "messy", hairDef.kit or "hair_messy"
	if hw and hw.hidesHair or cap == "helm" then
		return "buzz", "hair_buzz"
	end
	return style, GarbSets.hatCut(if cap == "lid" then "bandana" else look.headwear, look.extra, kit, (Garb.info(kit) or {}).long) or kit
end

-- ── the character ─────────────────────────────────────────────────────────
-- (where a Monarch's outfit has a piece of its own: a charm worn there stays off under it)
local CROWN_HAS = { pack = true, pads = true, head = true, shoulder = true, back = true, rig = true, chest = true, band = true, waist = true }

function R6Rig.build(rawLook: any, opts: any?): Model
	opts = opts or {}
	local look = Looks.clean(rawLook)
	-- the gear tier: the class's set at the life's rank, over the look's own outfit (it grows as
	-- the Hunter ranks up)
	local rank = tonumber(opts.rank) or 0
	if look.gear == "rank" and not opts.civilian and rank >= 1 then
		local g = Looks.gearSet(opts.class, rank)
		if g then
			look = Looks.wearSet(look, g)
			look.gear = "rank"
		end
	end
	-- the accessories it wears (the life's charm first); a wardrobe piece (gloves, a mask, a cape,
	-- wings) puts its piece of the look on over the look's own
	local worn = wornList(look, opts.accessories)
	local padded = false
	for _, acc in worn do padded = padded or acc.spot == "pads" end
	for _, acc in worn do
		if acc.wear then
			look = table.clone(look)
			for field, value in acc.wear do
				look[field] = value
			end
		end
	end
	-- (a hat of its own, Hunter/WearablesGate: in the place of the look's)
	local cap: string? = nil
	for _, acc in worn do
		if acc.cap then
			cap = acc.cap
			look = table.clone(look)
			look.headwear = "none"
		end
	end
	-- a Monarch's outfit (opts.crown: Hunter/CrownSets) goes over all of it, whole: the clothes, the
	-- armour and boots of the Gear page and whatever is worn on the head, the shoulders or the back
	local crown = if opts.civilian then nil else Looks.crownSet(opts.crown)
	if crown then
		look = Looks.crowned(look, crown.id)
		padded, cap = false, nil
		local keep = {}
		for _, acc in worn do
			if not (acc.wear or CROWN_HAS[acc.spot]) then
				table.insert(keep, acc)
			end
		end
		worn = keep
	end
	local pair = if crown then nil else GarbSets.WORN_BOOTS[opts.bootsGear or ""]
	for _, acc in worn do
		pair = if crown then nil else pair or acc.shoes
	end
	if pair then
		look = table.clone(look)
		look.shoes = pair
	end
	-- what the rank shows (R6Rig.presence): the colour
	local showRank = not opts.civilian and rank >= 1 and look.presence ~= "plain"
	local presenceColor = R6Rig.presence(opts.class, rank, opts.element)
	local faceLook = look -- (its eyes are the player's own choice: no rank or outfit lights them)
	local skin = c3(Looks.color("SKIN", look.skin))
	local model = Instance.new("Model")
	model.Name = opts.name or "Hunter"
	model:SetAttribute("CrownSet", if crown then crown.id else nil)

	local root = newPart({
		Name = "HumanoidRootPart",
		Size = Vector3.new(2, 2, 1),
		Transparency = 1,
		CFrame = CFrame.new(0, 3, 0),
		Massless = false,
		CanCollide = false,
	})
	local torsoPart = newPart({ Name = "Torso", Size = Vector3.new(2, 2, 1), Color = skin, CFrame = CFrame.new(0, 3, 0), Massless = false, CanCollide = true })
	local head = newPart({ Name = "Head", Size = Vector3.new(HEAD, HEAD, HEAD), Color = skin, CFrame = CFrame.new(0, 4 + HEAD / 2, 0), Massless = false, CanCollide = true })
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Head
	mesh.Scale = Vector3.new(1, 1, 1)
	mesh.Parent = head
	local la = newPart({ Name = "Left Arm", Size = Vector3.new(1, 2, 1), Color = skin, CFrame = CFrame.new(-1.5, 3, 0), Massless = false })
	local ra = newPart({ Name = "Right Arm", Size = Vector3.new(1, 2, 1), Color = skin, CFrame = CFrame.new(1.5, 3, 0), Massless = false })
	local buildDef = Looks.find("BUILD", look.build) or Looks.BUILD[2]
	model:SetAttribute("Build", buildDef.id)
	local ll = newPart({ Name = "Left Leg", Size = Vector3.new(1, 2, 1), Color = skin, CFrame = CFrame.new(-0.5, 1, 0), Massless = false })
	local rl = newPart({ Name = "Right Leg", Size = Vector3.new(1, 2, 1), Color = skin, CFrame = CFrame.new(0.5, 1, 0), Massless = false })
	for _, p in { root, torsoPart, head, la, ra, ll, rl } do
		p.Parent = model
	end
	model.PrimaryPart = root

	-- the classic R6 joints
	local R = CFrame.fromMatrix(Vector3.zero, Vector3.new(0, 0, -1), Vector3.new(0, 1, 0), Vector3.new(1, 0, 0)) -- (0,0,1, 0,1,0, -1,0,0)
	local L = CFrame.fromMatrix(Vector3.zero, Vector3.new(0, 0, 1), Vector3.new(0, 1, 0), Vector3.new(-1, 0, 0)) -- (0,0,-1, 0,1,0, 1,0,0)
	local N = CFrame.fromMatrix(Vector3.zero, Vector3.new(-1, 0, 0), Vector3.new(0, 0, 1), Vector3.new(0, 1, 0)) -- (-1,0,0, 0,0,1, 0,1,0)
	motor("RootJoint", root, torsoPart, N, N, root)
	motor("Neck", torsoPart, head, CFrame.new(0, 1, 0) * N, CFrame.new(0, -HEAD / 2, 0) * N, torsoPart)
	motor("Right Shoulder", torsoPart, ra, CFrame.new(1, 0.5, 0) * R, CFrame.new(-0.5, 0.5, 0) * R, torsoPart)
	motor("Left Shoulder", torsoPart, la, CFrame.new(-1, 0.5, 0) * L, CFrame.new(0.5, 0.5, 0) * L, torsoPart)
	motor("Right Hip", torsoPart, rl, CFrame.new(1, -1, 0) * R, CFrame.new(0.5, 1, 0) * R, torsoPart)
	motor("Left Hip", torsoPart, ll, CFrame.new(-1, -1, 0) * L, CFrame.new(-0.5, 1, 0) * L, torsoPart)

	-- the standard attachments (accessories find their place by these names): on the head, where the
	-- classic head has them for its size (catalog hats and hair are made for those)
	local hs = headScale(head)
	attach(head, "HairAttachment", Vector3.new(0, 0.6 * hs, 0))
	attach(head, "HatAttachment", Vector3.new(0, 0.6 * hs, 0))
	attach(head, "FaceFrontAttachment", Vector3.new(0, 0, -0.6 * hs))
	attach(head, "FaceCenterAttachment", Vector3.new(0, 0, 0))
	attach(torsoPart, "NeckAttachment", Vector3.new(0, 1, 0))
	attach(torsoPart, "BodyFrontAttachment", Vector3.new(0, 0, -0.5))
	attach(torsoPart, "BodyBackAttachment", Vector3.new(0, 0, 0.5))
	attach(torsoPart, "LeftCollarAttachment", Vector3.new(-1, 1, 0))
	attach(torsoPart, "RightCollarAttachment", Vector3.new(1, 1, 0))
	attach(torsoPart, "WaistFrontAttachment", Vector3.new(0, -1, -0.5))
	attach(torsoPart, "WaistCenterAttachment", Vector3.new(0, -1, 0))
	attach(torsoPart, "WaistBackAttachment", Vector3.new(0, -1, 0.5))
	attach(la, "LeftShoulderAttachment", Vector3.new(0, 1, 0))
	attach(ra, "RightShoulderAttachment", Vector3.new(0, 1, 0))
	attach(la, "LeftGripAttachment", Vector3.new(0, -1, 0))
	attach(ra, "RightGripAttachment", Vector3.new(0, -1, 0))
	attach(ll, "LeftFootAttachment", Vector3.new(0, -1, 0))
	attach(rl, "RightFootAttachment", Vector3.new(0, -1, 0))
	attach(root, "RootAttachment", Vector3.new(0, 0, 0))

	local humanoid = Instance.new("Humanoid")
	humanoid.RigType = Enum.HumanoidRigType.R6
	humanoid.DisplayDistanceType = if opts.npc then Enum.HumanoidDisplayDistanceType.None else Enum.HumanoidDisplayDistanceType.Viewer
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.DisplayWhenDamaged
	humanoid.Parent = model
	local animator = Instance.new("Animator")
	animator.Parent = humanoid
	local colors = Instance.new("BodyColors")
	colors.HeadColor3 = skin
	colors.TorsoColor3 = skin
	colors.LeftArmColor3 = skin
	colors.RightArmColor3 = skin
	colors.LeftLegColor3 = skin
	colors.RightLegColor3 = skin
	-- Parent only after all limb swatches are set. Roblox reapplies every channel on a change.

	local parts = { Torso = torsoPart, Head = head, ["Left Arm"] = la, ["Right Arm"] = ra, ["Left Leg"] = ll, ["Right Leg"] = rl }
	-- (everything the clothes and gear share)
	local ctx = {
		model = model, parts = parts, look = look, skin = skin, civilian = opts.civilian == true,
		wornArmor = if crown then nil else GarbSets.WORN_ARMOR[opts.armorGear or ""],
		padded = padded, -- (shoulder pads worn: the outfit's own come off)
		pad = (Looks.find("BUILD", look.build) or Looks.BUILD[2]).pad,
		col = colorOf(look, "topColor", { 52, 54, 60 }), trim = colorOf(look, "trim", { 70, 150, 255 }),
		bottomCol = colorOf(look, "bottomColor", { 24, 24, 28 }), armorCol = colorOf(look, "armorColor", { 88, 96, 108 }),
		backCol = colorOf(look, "backColor", { 52, 54, 60 }),
		top = Looks.find("TOPS", look.top) or Looks.TOPS[1], bottom = Looks.find("BOTTOMS", look.bottom) or Looks.BOTTOMS[1],
		sleeved = {}, gloved = {}, robe = 0,
		-- (a cap over the arm's end, a ring round it: as wide as the kit's forearm, a thick arm's
		-- for the thick builds)
	}
	do
		-- (a cuirass hides the top's front: its buttons and pockets are left off)
		local adef = Looks.find("ARMOR", look.armor)
		local chest = adef and adef.set and adef.set.chest
		ctx.armoured = not opts.civilian and ((chest ~= nil and chest ~= "breast") or COVERS_CHEST[look.armor] == true)
		ctx.tier = if not opts.civilian and adef then adef.set else nil
		local fur = adef and adef.cls and GarbSets.FUR[adef.cls]
		if fur then ctx.fur = Garb.paint(ctx, fur[adef.style or 1] or fur[1]).color end
	end
	Face.draw(ctx, faceLook, Looks)
	-- the clothes, the armour, what's on the head, the face and the back: modelled pieces, each
	-- riding one limb (Hunter/Outfit chooses them, Hunter/Garb builds them)
	-- (opts.headOnly: a small picture of a haircut or a pair of eyes, UI/LookPics, throws all below the
	-- neck away again: it's never made)
	if not opts.headOnly then
		Outfit.dress(ctx, Looks)
		Outfit.gloves(ctx)
	end
	if not opts.civilian then
		Outfit.armor(ctx, Looks)
		if opts.weapon ~= false then
			weaponOn(model, parts, look, opts.weapon)
		end
	end
	local hwDef = Looks.find("HEADWEAR", look.headwear)
	do
		-- (a halo floats over the hair, however high it stands)
		local hairDef = Looks.find("HAIR", look.hair) or Looks.HAIR[1]
		local _, kit = cutOf(look, hairDef, hwDef, cap)
		-- (the cut's own measures: how high it stands, and how far out over the ears)
		local cut, box = Garb.info(kit), Garb.row(kit .. ".main")
		ctx.cut = kit
		ctx.hairTop = if hairDef.id ~= 0 and box then box[8] + box[11] / 2 else 0.65
		ctx.earOut = math.max(0.62, if hairDef.id ~= 0 and cut then cut.ear or 0 else 0)
		ctx.shaved = ctx.earOut < 0.675
		ctx.jawOut = math.max(0.62, if hairDef.id ~= 0 and cut then cut.jaw or 0 else 0) -- (beside the face, in front of the ears)
		-- (at the temple; a tail or a puff that stands off the head there isn't what a piece sits on)
		local side = if hairDef.id ~= 0 and cut then cut.side or 0 else 0
		ctx.sideOut = if side - ctx.jawOut > 0.3 then ctx.jawOut else math.max(ctx.jawOut, side)
		ctx.hairBack = math.max(0.62, if hairDef.id ~= 0 and cut then cut.back or 0 else 0)
		ctx.brow = if hairDef.id ~= 0 and cut then cut.brow else nil
	end
	Outfit.extra(ctx, Looks)
	local banded = false -- (a circlet of the Gear page's in the place of the look's own)
	for _, a in worn do banded = banded or (a.spot == "head" and not a.wear and GarbSets.BAND[look.headwear] == true) end
	if not banded and not (opts.civilian and hwDef and hwDef.combat) then
		Outfit.headwear(ctx)
	end
	if not opts.headOnly then
		Outfit.back(ctx)
	end
	ctx.worn = worn
	accessoriesOn(ctx)
	ctx.hairCol = c3(Looks.color("HAIR_DYES", look.hairDye) or (Looks.find("HAIR", look.hair) or {}).natural or { 30, 24, 20 })
	if (Looks.find("EXTRAS", look.extra) or {}).coversFace ~= true or look.extra == "eyepatch" then
		Garb.wear(ctx, GarbSets.S.BEARD[look.beard])
	end
	if not opts.civilian then
		auraOn(model, parts, look, opts.rank)
	end
	if showRank then
		presenceOn(model, parts, look, rank, presenceColor)
	end
	-- the body colours follow what the clothes made of the limbs
	colors.TorsoColor3 = torsoPart.Color
	colors.LeftArmColor3 = la.Color
	colors.RightArmColor3 = ra.Color
	colors.LeftLegColor3 = ll.Color
	colors.RightLegColor3 = rl.Color
 colors.Parent=model

	-- hair: an accessory if we have one, block hair if not (or if it won't fit)
	local hairDef = Looks.find("HAIR", look.hair) or Looks.HAIR[1]
	local hw = Looks.find("HEADWEAR", look.headwear)
    -- Catalog ids retain their saved selection and use local sculpted equivalents.
	local dye = Looks.color("HAIR_DYES", look.hairDye) or hairDef.natural or { 30, 24, 20 }
	ctx.hairStyle, ctx.hairColor = hairDef.fallback or "crop", c3(dye)
    -- Use the same authored mesh roles in creator, portraits and live rigs.
    if hairDef.id~=0 then
        local style, kit = cutOf(look, hairDef, hw, cap)
        sculptedHair(ctx, look, style, c3(dye), kit)
    end
    model:SetAttribute("R6Look",true)
	if opts.civilian and opts.npc then
		model:SetAttribute("Townsfolk", true) -- (Hunter/GarbClient: a crowd is many, each of them lighter)
	end
	-- the Blender mesh kit over the gear and the weapon, if the place has it (Hunter/MeshLibrary)
	MeshLibrary.dress(model)
	return model
end

--[[ NEW CLOTHES ON A BODY THAT GOES ON LIVING (an armor, boots or a jewel put on or off, a crown, a rank,
	mid-walk or in a Gate): the figure is built again as it should look, and only what differs changes
	hands, limb by limb. The body, its joints, its health, its weapon and everything hung on it stay.
	What comes off goes a moment after what goes on, so nobody is ever seen undressed.
	-> how many pieces went on, came off ]]
function R6Rig.redress(model: Model, look: any, opts: any?): (number, number)
	local o = table.clone(opts or {})
	o.weapon, o.name = false, model.Name
	return R6Rig.change(model, R6Rig.build(look, o))
end

--[[ the same from a figure that is built already (`new`: it's used up), also for one that only stands in a picture
	(client/FigureReady.change: the creator's next haircut is one new piece on the one standing there, not
	a hundred). dressed: () -> is what went on drawn by now? Then what comes off goes that moment
	(looked at every frame, 3 seconds at most), not after a fixed wait. ]]
function R6Rig.change(model: Model, new: Model, dressed: ((on: { BasePart }) -> boolean)?): (number, number)
	local LIMBS = { "Torso", "Head", "Left Arm", "Right Arm", "Left Leg", "Right Leg" }
	local function limbOf(p: Instance): BasePart?
		local w = p:FindFirstChild("Fit")
		return if w and w:IsA("WeldConstraint") then w.Part0 else nil
	end
	-- (the same piece in the same place on the same limb: it stays, in its new colour)
	local function keyOf(p: BasePart, limb: BasePart): string
		return string.format("%s|%s|%s|%s|%.2f", p.Name, limb.Name, tostring(p:GetAttribute("GarbMesh")), p.Material.Name, p.Reflectance)
			.. tostring(p:GetAttribute("GarbClear"))
			-- (a second colour is painted into the mesh, over the first: another first is another piece)
			.. (if p:GetAttribute("GarbTint") then tostring(p:GetAttribute("GarbTint")) .. p.Color:ToHex() else "")
	end
	-- (a circlet moves out by a finger's breadth on thicker hair: that's another place)
	local function sameSpot(a: BasePart, la: BasePart, b: BasePart, lb: BasePart): boolean
		local x, y = la.CFrame:ToObjectSpace(a.CFrame), lb.CFrame:ToObjectSpace(b.CFrame)
		return (x.Position - y.Position).Magnitude < 0.02 and (a.Size - b.Size).Magnitude < 0.02 and x.LookVector:Dot(y.LookVector) > 0.999 and x.UpVector:Dot(y.UpVector) > 0.999
	end
	local had: { [string]: { BasePart } } = {}
	local off = {}
	for _, p in model:GetChildren() do
		-- (what is on its way off since a moment ago is as good as gone: put on again, it's a new piece)
		if p:IsA("BasePart") and p:GetAttribute("GarbMesh") and not p:GetAttribute("GarbLeaving") then
			local limb = limbOf(p)
			if limb then
				local k = keyOf(p, limb)
				had[k] = had[k] or {}
				table.insert(had[k], p)
				off[p] = true
			end
		end
	end
	local on, fresh = 0, {}
	for _, p in new:GetChildren() do
		if not (p:IsA("BasePart") and p:GetAttribute("GarbMesh")) then
			continue
		end
		local from = limbOf(p)
		local limb = from and model:FindFirstChild(from.Name) :: BasePart?
		if not from or not limb then
			continue
		end
		local same, old = had[keyOf(p, from)], nil :: BasePart?
		for i, q in same or {} do
			if sameSpot(q, limb, p, from) then
				old = q
				table.remove(same, i)
				break
			end
		end
		if old then
			off[old] = nil
			if old.Color ~= p.Color then
				old.Color = p.Color
			end
		else
			local at = from.CFrame:ToObjectSpace(p.CFrame)
			local fit = p:FindFirstChild("Fit") :: WeldConstraint
			fit.Parent = nil
			p.CFrame = limb.CFrame * at
			local w = Instance.new("WeldConstraint")
			w.Name, w.Part0, w.Part1, w.Parent = "Fit", limb, p, p
			p.Parent = model
			on += 1
			table.insert(fresh, p)
		end
	end
	-- (what the limbs show with no mesh, and what the outfit says of itself)
	for _, name in LIMBS do
		local a, b = new:FindFirstChild(name) :: BasePart?, model:FindFirstChild(name) :: BasePart?
		if a and b and b.Color ~= a.Color then
			b.Color = a.Color
		end
	end
	local c0, c1 = new:FindFirstChildOfClass("BodyColors"), model:FindFirstChildOfClass("BodyColors")
	if c0 and c1 then
		c0.Parent = nil
		c1:Destroy()
		c0.Parent = model
	end
	-- (what the rank gives off: its motes, its wisps and its light)
	local t0, t1 = new:FindFirstChild("Torso"), model:FindFirstChild("Torso")
	local glows = false
	for _, name in GLOW_SAYS do
		glows = glows or new:GetAttribute(name) ~= model:GetAttribute(name)
	end
	if glows and t0 and t1 then
		for _, name in GLOWS do
			local old, now = t1:FindFirstChild(name), t0:FindFirstChild(name)
			if old then
				old:Destroy()
			end
			if now then
				now.Parent = t1
			end
		end
	end
	local h0, h1 = new:FindFirstChild("Head"), model:FindFirstChild("Head")
	local e0, e1 = h0 and h0:FindFirstChild("EyeLight") :: any, h1 and h1:FindFirstChild("EyeLight") :: any
	if h1 and ((e0 == nil) ~= (e1 == nil) or e0 and e0.Color ~= e1.Color) then
		if e1 then
			e1:Destroy()
		end
		if e0 then
			e0.Parent = h1
		end
	end
	for _, list in { { "CrownSet", "WornArmor", "HairStyle", "Accessories", "FaceDrawn", "FaceLook", "Build" }, GLOW_SAYS } do
		for _, name in list do
			if model:GetAttribute(name) ~= new:GetAttribute(name) then
				model:SetAttribute(name, new:GetAttribute(name))
			end
		end
	end
	local gone = 0
	for p in off do
		gone += 1
		p:SetAttribute("GarbLeaving", true)
	end
	local function away()
		for p in off do
			p:Destroy()
		end
	end
	if gone > 0 and dressed then
		task.spawn(function()
			local by = os.clock() + 3
			while model.Parent and os.clock() < by and not dressed(fresh) do
				task.wait()
			end
			away()
		end)
	elseif gone > 0 then
		task.delay(0.45, away)
	end
	new:Destroy()
	return on, gone
end

-- move a built rig (before it's simulated): keeps every weld
function R6Rig.pose(model: Model, cf: CFrame)
	model:PivotTo(cf)
end

return R6Rig
