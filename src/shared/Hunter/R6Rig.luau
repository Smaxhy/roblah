--[[
	R6 RIG: builds a real R6 character (Humanoid, the six classic parts, Motor6D joints,
	the standard attachments) from a look (Hunter/Looks.luau), entirely out of Parts: the
	clothes and the Hunter gear are shells welded to each limb, the face is drawn on the round
	head in thin parts (FaceBit: they show in a ViewportFrame too), and the hair is a Roblox hair accessory (or block hair if it
	can't load). Runs on the server (players' characters, NPCs) and on the client (the creator's
	preview, in a ViewportFrame's WorldModel).

		local model = R6Rig.build(look, { name = "Ari", hair = accessoryOrNil, npc = true })
		    -- more opts: civilian (no armour, weapon, aura or combat gear), rank (the Rank aura),
		    -- weapon ({ base, stars, shiny } or false), accessories ({ id } drawn on top of the
		    -- look's own: a life's equipped charm, Hunter/Accessories.luau)
		R6Rig.pose(model, CFrame.new(...))     -- move the whole rig (keeps the joints)
		R6Rig.wearHair(model, accessory, dye)  -- put a hair accessory on
		R6Rig.ANIMS                            -- the R6 animation ids (idle, walk, run, jump, fall)
		R6Rig.FACE                             -- where the face's zones and eyes are on the head
		    -- opts.class and opts.rank: the life's class and Hunter rank (1 E .. 6 S). A look whose
		    -- gear is "rank" wears its class's gear tier at that rank (Looks.gearSet); and unless its
		    -- presence is "plain", the rank shows (R6Rig.presence): an aura from faint (E) to intense
		    -- (S) in the class's colour (opts.element tints it), eyes glowing from B, and the model's
		    -- attributes PresenceRank / PresenceColor for the client's mana trails (client/PlayerFx)

	No hands, no nose, no ears. The head is the classic round Roblox head (a SpecialMesh Head) with
	the face drawn on it; the arms end at the bottom of the arm, and a weapon is held there, where
	Roblox's RightGripAttachment is (as a Roblox tool is). A glove, or the skin below a sleeve, is
	a cap over the arm's end (the kit's arm_cap), never a hand.
	With the Blender mesh kit (Hunter/MeshLibrary) the rig becomes a smooth R6 avatar: the torso,
	arms and legs, clothes and gear wear meshes (the head stays the round head), and a few KitOnly
	parts (invisible as parts) are drawn only by the kit: Hips (over the hip joints), HairShell (a
	sculpted haircut for block hair, R6Rig.HAIR), the gloves' caps and the draped garments.

	The rig stands with its feet on y = 0, faces -Z, before it's moved.
]]

local Looks = require(script.Parent:WaitForChild("Looks"))
local Weapons = require(script.Parent:WaitForChild("Weapons"))
local WeaponModels = require(script.Parent:WaitForChild("WeaponModels"))
local MeshLibrary = require(script.Parent:WaitForChild("MeshLibrary"))
local Outfit = require(script.Parent:WaitForChild("Outfit"))
local Garb = require(script.Parent:WaitForChild("Garb"))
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

-- ── the face: drawn on the round head, in parts ────────────────────────────────
--[[ The head is the classic round one (a SpecialMesh Head) and the face is drawn on it the way an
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
-- the printed faces: two tall dots and a drawn line, black on the skin (brow: its tilt; lash;
-- mouth: { half width, how deep it curves (+ a smile), a smirk's lift })
local PRINTED = {
	print_smile = { mouth = { 0.17, 0.10 } },
	print_calm = { mouth = { 0.10, 0 } },
	print_smirk = { brow = 24, mouth = { 0.11, -0.015, 0.06 } },
	print_lash = { lash = true, mouth = { 0.13, 0.075 } },
	print_stern = { brow = 26, mouth = { 0.13, -0.05 } },
	print_grin = { mouth = { 0.17, 0.10 }, open = true },
}
for id in PRINTED do
	EXPRESSIONS[id] = { lid = 0.1, brow = { 0, 0 }, mouth = { w = 0.2, y = 0.75, curve = 0.35 }, printed = true }
end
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
-- (the face's zones, kept for what sits on it: the mouth's middle, and each eye with its brow)
local FACE_ZONES = {
	C = { u = 0, y = -0.235, w = 0.36, h = 0.47 },
	L = { u = -EYE_U, y = 0.01, w = 0.42, h = 0.58 },
	R = { u = EYE_U, y = 0.01, w = 0.42, h = 0.58 },
}
R6Rig.FACE = { zones = FACE_ZONES, radius = FACE_R, eyeU = EYE_U, eyeY = EYE_Y, eyeW = EYE_W, eyeH = EYE_H, gap = FACE_GAP, step = FACE_STEP }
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
    local eyeType=look.eyes
    if eyeType=="glacier" then lid+=.12 under+=.04
    elseif eyeType=="rose" then lid=math.max(0,lid-.13) end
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
    irisW *= ik*(if eyeType=="rose" then 1.08 elseif eyeType=="glacier" then .84 else .95)
    local pupilWidth=if eyeType=="serpent" then .18 elseif eyeType=="rose" then .53 else .4
	bit(F, if glowC then "glow" else "iris", iu, iy, irisW, irisH, base:Lerp(BLACK, if glowC then 0.2 else 0.5), LAYER.iris, eyeRot, nil, nil, glowC ~= nil)
	bit(F, if glowC then "glow" else "iris", iu, iy - irisH * 0.1, irisW * 0.84, irisH * 0.66, base, LAYER.irisLo, eyeRot, nil, nil, glowC ~= nil)
	bit(F, "pupil", iu, iy + irisH * 0.02, irisW * pupilWidth, irisH * (if eyeType=='serpent' then .76 else .46), if glowC then glowC:Lerp(WHITE_PURE, 0.6) else Color3.fromRGB(16, 12, 18), LAYER.pupil, eyeRot, nil, nil, glowC ~= nil)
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

-- a printed face -> how open its eyes are
local function drawPrinted(F: FaceCtx, id: string, glowC: Color3?, browless: boolean): number
	local P = PRINTED[id]
	local ink = Color3.fromRGB(22, 18, 20)
	local u0, y0, w, h = 0.165, 0.045, 0.085, 0.225
	for _, side in { -1, 1 } do
		bit(F, if glowC then "glow" else "pupil", side * u0, y0, w, h, glowC or ink, LAYER.pupil, 0, nil, nil, glowC ~= nil)
		if P.brow and not browless then
			-- (a slab over the eye, its inner end down)
			bit(F, "brow", side * (u0 + 0.02), y0 + h * 0.5 + 0.05, 0.19, 0.042, ink, LAYER.brow, -side * P.brow, nil, "bar")
		end
		if P.lash then
			for k = 0, 2 do
				bit(F, "lash", side * (u0 + 0.05 + k * 0.012), y0 + h * 0.42 - k * 0.045, 0.07, 0.018, ink, LAYER.lash, -side * (38 - k * 22), nil, "bar")
			end
		end
	end
	local m = P.mouth
	local y, hw, dip, lift = -0.215, m[1], m[2], m[3] or 0
	local n = 7
	local function at(t: number): (number, number)
		return hw * t, y - dip * (1 - t * t) + lift * math.max(0, t) ^ 1.5
	end
	for i = 1, n do
		local ua, ya = at(-1 + 2 * (i - 1) / n)
		local ub, yb = at(-1 + 2 * i / n)
		local len = math.sqrt((ub - ua) ^ 2 + (yb - ya) ^ 2)
		bit(F, "mouth", (ua + ub) / 2, (ya + yb) / 2, len + 0.02, 0.028, ink, LAYER.mouth, -math.deg(math.atan2(yb - ya, ub - ua)))
	end
	if P.open then
		bit(F, "mouth", 0, y - dip * 0.42, hw * 1.5, dip * 0.95, Color3.fromRGB(120, 34, 42), LAYER.mouthIn - 1)
		bit(F, "mouth", 0, y - dip * 0.12, hw * 1.55, 0.032, Color3.fromRGB(250, 248, 244), LAYER.mouthTop, 0, nil, "bar")
	end
	return h
end

-- the whole face on the head -> how many pieces it took
local function drawFace(head: BasePart, look: any, model: Model): number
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
	if ex.printed then
		open = EYE_H
		drawPrinted(F, look.face, glowC, look.brows == "none")
	else
		for _, side in { -1, 1 } do
			open = drawEye(F, side, ex, look, eye, skin, lash, browCol, glowC)
		end
		drawMouth(F, ex, skin)
	end
	if ex.blush then
		for _, side in { -1, 1 } do
			bit(F, "blush", side * 0.29, -0.175, 0.13, 0.05, Color3.fromRGB(240, 120, 130), LAYER.blush, 0, 0.6)
		end
	end
	drawMarks(F, look, skin, open < EYE_H * 0.6)
	model:SetAttribute("FaceDrawn", look.face or "calm")
	return F.n
end
R6Rig.drawFace = drawFace

-- (a part that only stands in for detail another part's mesh has: Hunter/MeshLibrary hides it
-- once that part wears its mesh)
local function covered(p: BasePart, by: string): BasePart
	p:SetAttribute("CoveredBy", by)
	return p
end

-- the kit's sculpted haircuts (tools/blender/kit.py shell_box: their box in the head's space)
R6Rig.HAIR = {
	shell = { size = Vector3.new(1.3307, 1.0911, 1.2979), centre = Vector3.new(0, 0.1895, 0.0367) },
	tied = { size = Vector3.new(1.3049, 0.9857, 1.2635), centre = Vector3.new(0, 0.1922, 0.0322) },
	["hair_wolf"] = { size = Vector3.new(2.2292, 1.8078, 2.1190), centre = Vector3.new(0.0503, 0.0509, 0.0373) },
	["hair_undercut"] = { size = Vector3.new(1.3256, 1.2991, 1.4990), centre = Vector3.new(0.0000, 0.3742, -0.0761) },
	["hair_pompadour"] = { size = Vector3.new(1.6036, 1.4593, 1.6568), centre = Vector3.new(-0.0001, 0.4543, -0.0271) },
	["hair_curtain"] = { size = Vector3.new(1.8467, 1.3821, 1.7046), centre = Vector3.new(0.0130, 0.2656, 0.0283) },
	["hair_long_straight"] = { size = Vector3.new(1.8894, 2.5679, 1.7772), centre = Vector3.new(-0.0001, -0.5006, 0.0671) },
	["hair_long_wavy"] = { size = Vector3.new(2.0873, 2.6458, 1.8855), centre = Vector3.new(0.0117, -0.3838, 0.1245) },
	["hair_bob"] = { size = Vector3.new(1.8658, 1.4141, 1.7580), centre = Vector3.new(0.0024, 0.2063, 0.0573) },
	["hair_pixie"] = { size = Vector3.new(1.7865, 1.2968, 1.6728), centre = Vector3.new(0.0071, 0.2668, 0.0152) },
	["hair_spiky"] = { size = Vector3.new(1.9001, 1.9225, 1.8602), centre = Vector3.new(0.0000, 0.5350, 0.0852) },
	["hair_messy"] = { size = Vector3.new(2.0556, 1.3799, 2.0010), centre = Vector3.new(-0.0352, 0.2861, -0.0775) },
	["hair_hat"] = { size = Vector3.new(1.7147, 1.0207, 1.7011), centre = Vector3.new(0.0000, 0.1269, 0.0194) },
	["hair_hat_long"] = { size = Vector3.new(1.8129, 2.1471, 1.7686), centre = Vector3.new(0.0000, -0.4363, 0.0532) },
	["hair_buzz"] = { size = Vector3.new(1.2675, 0.9477, 1.2649), centre = Vector3.new(-0.0001, 0.1811, 0.0085) },
	["hair_mohawk"] = { size = Vector3.new(1.2710, 1.5561, 1.8107), centre = Vector3.new(0.0000, 0.5027, 0.1568) },
	["hair_ponytail_high"] = { size = Vector3.new(1.5727, 2.2427, 2.3330), centre = Vector3.new(0.0000, 0.0117, 0.3422) },
	["hair_ponytail_low"] = { size = Vector3.new(1.5736, 2.6010, 1.9408), centre = Vector3.new(-0.0000, -0.4369, 0.1819) },
	["hair_twin_buns"] = { size = Vector3.new(1.9529, 1.7745, 1.5609), centre = Vector3.new(-0.0079, 0.2867, -0.0050) },
	["hair_braid"] = { size = Vector3.new(1.5795, 3.5217, 2.0588), centre = Vector3.new(0.0000, -0.7819, 0.2172) },
	["hair_hime"] = { size = Vector3.new(1.8450, 2.5231, 1.7697), centre = Vector3.new(0.0000, -0.4789, 0.0427) },
	["hair_afro"] = { size = Vector3.new(1.9794, 1.5889, 1.7647), centre = Vector3.new(-0.0071, 0.3023, 0.1630) },
	["hair_locs"] = { size = Vector3.new(1.6009, 1.7902, 1.4836), centre = Vector3.new(0.0005, -0.0949, 0.0670) },
	["hair_topknot"] = { size = Vector3.new(1.3435, 1.6464, 1.3440), centre = Vector3.new(-0.0000, 0.5478, 0.0096) },
	["hair_slick"] = { size = Vector3.new(1.6045, 1.4256, 1.4591), centre = Vector3.new(0.0000, 0.2326, 0.0630) },
	["hair_twintails"] = { size = Vector3.new(2.8398, 2.1507, 1.5776), centre = Vector3.new(0.0185, -0.2461, -0.0329) },
	["hair_side_swept"] = { size = Vector3.new(1.9379, 1.2093, 1.8306), centre = Vector3.new(-0.0030, 0.3540, 0.0664) },
	["hair_shaggy"] = { size = Vector3.new(2.1569, 1.7257, 1.9675), centre = Vector3.new(-0.0127, 0.0944, 0.0371) },
}

-- ── block hair, for "no accessory" styles and when a mesh can't load ──────
--[[ Each style is anime hair made of the shapes Roblox has built in (nothing to upload):
	the crown   a ball stretched over the top of the head (HairCap) and one round the back of it,
	            a shade darker (HairBack)
	locks       long thin wedges lying on the head, each one a point: the fringe's, stopping above
	            the brows (R6Rig.FIT's browClear), the side locks framing the face, the nape's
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
-- the fringe over the brow (its points over the brows stop above them: R6Rig.FIT's browClear)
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

local function blockHair(model: Model, head: BasePart, style: string, color: Color3, kitRole: string?)
	if style == "none" then
		return
	end
	local def = BLOCK_STYLES[style] or BLOCK_STYLES.crop
	-- (with the mesh kit, a whole sculpted haircut: tools/blender/kit.py hair_shell_mesh, or one of
	-- the kit's own styles (kitRole: Looks.HAIR's kit); the block pieces stand in for it as parts)
	local tied = def.tied == true
	-- (sides bare and no cut of its own: no plain hair over the whole head, see above)
	local bare = def.bare == true and not kitRole
	if not bare then
		local box = (kitRole and R6Rig.HAIR[kitRole]) or (if tied then R6Rig.HAIR.tied else R6Rig.HAIR.shell)
		local hairShell = newPart({ Name = "HairShell", Size = box.size*Vector3.new(1.015,1.018,1.025), Color = color, Material = Enum.Material.SmoothPlastic, Transparency = 1, CFrame = head.CFrame * CFrame.new(box.centre) })
		hairShell:SetAttribute("KitOnly", true)
		hairShell:SetAttribute("MeshRole", if tied then "hair_tied" else "hair_shell")
		if kitRole then
			hairShell:SetAttribute("MeshStyle", kitRole)
		end
		local hw = Instance.new("WeldConstraint")
		hw.Part0 = head
		hw.Part1 = hairShell
		hw.Parent = hairShell
		hairShell.Parent = model
	end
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
  local by = if kitRole then "HairShell" elseif bare and cover == "HairShell" then nil else cover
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

-- ── clothes and gear ───────────────────────────────────────────────────────
--[[ Every piece is a shell welded to a limb (offsets in the limb's own space: X right, Y up,
	-Z forward). A few names mean something to other code:
		Cape, RobeTail, Scarf, Sash   long cloth that may swing (cloth physics)
		Cape, Pauldron, Cuirass, Helm, Horn, Shield, Sheath, Staff, Quiver, Crystal ...
		                              the Blender mesh kit's roles by name (Hunter/MeshLibrary)
	and two attributes:
		MeshRole = "<role>"           ask the kit for that mesh on this part (its box fits it)
		CoveredBy = "<part name>"     a part that only stands in for detail the named part's
		                              mesh already has (the kit can hide it once that's dressed) ]]
local V = Vector3.new
local at = CFrame.new
local function rot(x: number, y: number, z: number): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end
local FAB, LEA, MET, NEON, GLASS, WOOD, SMOOTH = Enum.Material.Fabric, Enum.Material.Leather, Enum.Material.Metal, Enum.Material.Neon, Enum.Material.Glass, Enum.Material.Wood, Enum.Material.SmoothPlastic
local BALL, CYL = Enum.PartType.Ball, Enum.PartType.Cylinder
local GOLD = Color3.fromRGB(214, 180, 90)
local STEEL = Color3.fromRGB(150, 156, 166)
local DARK = Color3.fromRGB(26, 26, 30)
local LEATHER = Color3.fromRGB(86, 58, 38)
local WHITE = Color3.fromRGB(238, 238, 234)
local ROPE = Color3.fromRGB(196, 170, 120)
local BONE = Color3.fromRGB(226, 216, 192)
local FUR_LIGHT = Color3.fromRGB(214, 204, 186)
local FUR_DARK = Color3.fromRGB(70, 56, 46)
local SKIN_SIDES = { "Left", "Right" }

local function role(p: BasePart, r: string): BasePart
	p:SetAttribute("MeshRole", r)
	return p
end
-- the kit mesh a part would rather wear (MeshLibrary: an older kit gives it its name's mesh)
local function styled(p: BasePart, r: string): BasePart
	p:SetAttribute("MeshStyle", r)
	return p
end
-- a kit-only piece (unseen as a part) that the kit draws with its style; `covers` are the parts
-- that stand in for it without the kit
local function kitPiece(ctx: any, limb: BasePart, name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, style: string, covers: { BasePart }?): BasePart
	local p = shell(ctx.model, limb, name, size, cf, color, material or FAB)
	p.Transparency = 1
	p:SetAttribute("KitOnly", true)
	p:SetAttribute("MeshStyle", style)
	for _, c in covers or {} do
		c:SetAttribute("CoveredBy", name)
	end
	return p
end
local function luma(c: Color3): number
	return c.R * 0.3 + c.G * 0.59 + c.B * 0.11
end
-- a shell-maker for one limb
local function on(ctx: any, limb: BasePart): (string, Vector3, CFrame, Color3, Enum.Material?, Enum.PartType?) -> BasePart
	return function(name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, shape: Enum.PartType?): BasePart
		return shell(ctx.model, limb, name, size, cf, color, material or FAB, shape)
	end
end
local function sideOf(side: string): number
	return if side == "Left" then -1 else 1
end
-- how a piece worn on the head meets the hair (R6Rig.fitHead): "lid", "ring", "spot", "float" or
-- "arch"; `with`: the piece it rides on, and moves with
local function fitAs(p: BasePart, kind: string?, with: string?): BasePart
	if kind then
		p:SetAttribute("HatFit", kind)
	end
	if with then
		p:SetAttribute("FitWith", with)
	end
	return p
end
-- a piece on the round face: `u` along the head's curve from the middle of the face (+ toward the
-- right, as R6Rig.FACE), at height y, its middle `out` off the head, turned to face out from it
local function faceAt(u: number, y: number, out: number): CFrame
	local r = headRadius(y) + out
	local a = u / (HEAD / 2)
	return CFrame.new(r * math.sin(a), y, -r * math.cos(a)) * CFrame.Angles(0, -a, 0)
end
-- a wide piece over the face in `n` panels round the head's curve (a flat one's sides would stand
-- off the round head): w along the curve, h tall, d thick
local function facePanels(K: any, name: string, w: number, h: number, d: number, y: number, out: number, color: Color3, material: Enum.Material?, n: number): { BasePart }
	local list = {}
	for i = 1, n do
		local u = (i - (n + 1) / 2) * w / n
		table.insert(list, K(name, Vector3.new(w / n + 0.02, h, d), faceAt(u, y, out), color, material))
	end
	return list
end
-- a band over the head from ear to ear (headphones): n straight pieces round an arc of radius r
-- about the ears' level, each along it and over its neighbours' ends by its thickness (so the
-- joins close), ending at the cups (R6Rig.fitHead rounds it out over the hair)
local function archBand(K: any, name: string, cups: string, r: number, n: number, thick: number, depth: number, color: Color3, material: Enum.Material?): { BasePart }
	local list = {}
	for i = 1, n do
		local a = -90 + (i - 0.5) * 180 / n
		local p = K(name, Vector3.new(2 * r * math.sin(math.rad(90 / n)) + thick, thick, depth),
			CFrame.new(r * math.sin(math.rad(a)), r * math.cos(math.rad(a)), 0) * CFrame.Angles(0, 0, math.rad(-a)), color, material)
		p:SetAttribute("HatFit", "arch")
		p:SetAttribute("FitWith", cups)
		p:SetAttribute("ArchAt", a)
		p:SetAttribute("ArchN", n)
		table.insert(list, p)
	end
	return list
end
local function seeThrough(list: { BasePart }, t: number): { BasePart }
	for _, p in list do
		p.Transparency = t
	end
	return list
end

-- a kit-only part: unseen as a part, the kit draws it with its MeshRole (the fists, the hips, the
-- draped garments)
local function kitOnly(model: Model, limb: BasePart, name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, meshRole: string): BasePart
	local p = newPart({ Name = name, Size = size, Color = color, Material = material or SMOOTH, Transparency = 1, CFrame = cf })
	p:SetAttribute("KitOnly", true)
	p:SetAttribute("MeshRole", meshRole)
	local w = Instance.new("WeldConstraint")
	w.Part0 = limb
	w.Part1 = p
	w.Parent = p
	p.Parent = model
	return p
end

-- the kit's draped garments (tools/blender/garments.py: GarmentCode sewing patterns, sewn and draped
-- on the R6 body; kit.py's ninth set): each one's part and its box there, for the R6 proxy (a
-- 2 x 2 x 1 torso, 1 x 2 x 1 arms). tests/live_build_check compares them with out/kit.json.
R6Rig.GARMENT = {
	robe_long = { part = "Torso", size = Vector3.new(2.6195, 3.8473, 1.8815), centre = Vector3.new(-0.0051, -0.7371, -0.0004) },
	cloak_hooded = { part = "Torso", size = Vector3.new(4.8626, 5.2438, 2.3984), centre = Vector3.new(-0.0420, -0.2594, -0.0016) },
	coat_skirt_draped = { part = "Torso", size = Vector3.new(2.8456, 1.7917, 1.8088), centre = Vector3.new(-0.0131, -1.6801, 0.0865) },
	cape_draped = { part = "Torso", size = Vector3.new(2.7664, 3.9539, 0.6564), centre = Vector3.new(-0.1316, -0.8420, 0.7947) },
	sleeve_loose_r = { part = "Right Arm", size = Vector3.new(1.9918, 2.0109, 1.8328), centre = Vector3.new(0.0701, -0.0269, 0.0107) },
	sleeve_loose_l = { part = "Left Arm", size = Vector3.new(1.9918, 2.0109, 1.8328), centre = Vector3.new(-0.0701, -0.0269, 0.0107) },
}
-- (drawn narrower than draped, about their part's axis: the loose sleeves hung half a stud past
-- the arm and made a robe a block)
R6Rig.GARMENT_NARROW = { sleeve_loose_r = 0.8, sleeve_loose_l = 0.8 }
-- put on a draped garment: a kit-only part on its R6 part (a torso garment widened in X and Z for
-- the build: the clothes stand `pad` off the torso), drawn by the kit; `covers` are the parts that
-- stand in for it without the kit (or with a kit that hasn't got it). Static: it moves with its part.
local function garmentOn(ctx: any, role: string, name: string, color: Color3, material: Enum.Material?, covers: { BasePart }?): BasePart?
	local g = R6Rig.GARMENT[role]
	local limb = g and ctx.parts[g.part]
	if not limb then
		return nil
	end
	local sx, sz = 1, 1
	if g.part == "Torso" then
		sx, sz = 1 + ctx.pad, 1 + 2 * ctx.pad
	end
	local narrow = R6Rig.GARMENT_NARROW[role] or 1
	sx, sz = sx * narrow, sz * narrow
	-- Keep fitted sleeves outside the arm even with a broad build.
 if g.part=="Right Arm" or g.part=="Left Arm" then
  sx=math.max(sx,(limb.Size.X+.06)/g.size.X)
  sz=math.max(sz,(limb.Size.Z+.06)/g.size.Z)
 end
 local size = Vector3.new(g.size.X * sx, g.size.Y, g.size.Z * sz)
	local centre = Vector3.new(g.centre.X * sx, g.centre.Y, g.centre.Z * sz)
	local p = kitOnly(ctx.model, limb, name, size, limb.CFrame * CFrame.new(centre), color, material or FAB, role)
	for _, c in covers or {} do
		c:SetAttribute("CoveredBy", name)
	end
	ctx.garments = ctx.garments or {}
	ctx.garments[role] = p
	return p
end

-- a robe's skirt from the waist, `len` long (the kit's robe_skirt bell goes over the core; as
-- parts: the core, a wider flare above a heavy hem band, a front panel or slit, runes). It returns
-- what it made, for a draped robe to stand over.
local function robeSkirt(ctx: any, len: number, color: Color3, hem: Color3, opts: any): { BasePart }
	local T = on(ctx, ctx.parts.Torso)
	local pad = ctx.pad
	local grow = opts.grow or 0
	local w, d = 2.12 + pad * 2 + grow, 1.14 + pad * 2 + grow
	local top = -0.9
	local bottom = top - len
	local made = {}
	local core = role(T(opts.name or "RobeSkirt", V(w, len, d), at(0, top - len / 2, 0), color), "robe_skirt")
	table.insert(made, core)
	-- (the flare: a wider fall of cloth over the lower half, the hem wider still)
	local fh = math.min(len * 0.5, 0.95)
	table.insert(made, covered(T("RobeFlare", V(w + 0.26, fh, d + 0.26), at(0, bottom + fh / 2 + 0.06, 0), shade(color, 0.95)), opts.name or "RobeSkirt"))
	table.insert(made, T("RobeHem", V(w + 0.4, 0.16, d + 0.4), at(0, bottom + 0.06, 0), hem, opts.hemMat))
	local fz = -(d + 0.26) / 2 - 0.02
	if opts.panel then
		table.insert(made, T("RobePanel", V(0.56, len - 0.2, 0.04), at(0, top - len / 2 - 0.04, fz) * rot(2, 0, 0), opts.panel))
	end
	if opts.slit then
		table.insert(made, T("RobeSlit", V(0.42, len * 0.7, 0.03), at(0, bottom + len * 0.35 + 0.1, fz), opts.slit))
	end
	if opts.runes then
		for k = -1, 1 do
			table.insert(made, T("Rune", V(0.12, 0.12, 0.04), at(k * 0.5, bottom + 0.42, fz - 0.03) * rot(0, 0, 45), hem, NEON))
		end
	end
	ctx.robe = math.max(ctx.robe, len)
	return made
end

-- ── the top ──
local function dressTop(ctx: any)
	local top = ctx.top
	local parts, pad = ctx.parts, ctx.pad
	local col, trim, skin = ctx.col, ctx.trim, ctx.skin
	local torso: BasePart = parts.Torso
	local T = on(ctx, torso)
	local FZ, BZ = -(0.5 + pad), 0.5 + pad -- the front and the back of the clothes
	local cloth = if top.leather then LEA else FAB
	local fur = if luma(col) > 0.55 then FUR_DARK else FUR_LIGHT
	local shirt = if top.shirt == "white" then WHITE elseif top.shirt == "black" then DARK elseif top.shirt == "col" then shade(col, 0.5) else trim
	-- (under a cuirass the front of the top doesn't show: its small details are left off)
	if ctx.armoured then
		top = table.clone(top)
		for _, k in { "buttons", "zips", "pockets", "pocket", "emblem", "badge", "letter", "print", "crest", "strings", "cross", "laces", "tie", "open", "straps" } do
			top[k] = nil
		end
	end
	-- (a hood up on the head: the top's own hood isn't lying on the back as well)
	local hwDef = Looks.find("HEADWEAR", ctx.look.headwear)
	if top.hood and hwDef and hwDef.hidesHair and not ctx.civilian then
		top = table.clone(top)
		top.hood = nil
	end
	-- (a gear tier's belt, shoulders and gorget take the place of the top's own)
	local tier = ctx.tier
	if tier then
		top = table.clone(top)
		if tier.belt then
			top.belt = nil
		end
		if tier.shoulders or tier.mantle or tier.fur then
			top.mantle, top.cloak, top.epaulettes = nil, nil, nil
		end
		if tier.gorget and (top.collar == true or top.collar == "mandarin" or top.collar == "rib") then
			top.collar = nil
		end
	end
	local mail = top.sleeves == "mail"
	-- the torso: the cloth itself (under a vest or surcoat, the shirt or the mail)
	torso.Color = if top.vest then trim elseif top.surcoat then STEEL elseif top.waistcoat then trim else col
    torso.Material=if mail then MET else cloth
	if not ctx.armoured and not mail and not top.vest and not top.surcoat and not top.waistcoat then
   local edge=shade(col,.63)
   local piping=trim:Lerp(col,.32)
   local z=FZ-.045
   local w=1+pad
   local body=role(T("TailoredBody" ,V(2*w+.018,1.995,1+2*pad+.024),at(0,.01,0),col,cloth),"torso_shell")
   body:SetAttribute("Profile",if top.open or top.belt or top.collar then "Coat" else "Pullover")
   torso:SetAttribute("CoveredBy","TailoredBody")
   if top.id~='tee' and top.id~='tank' and not top.open and not top.buttons and not top.zips and not top.print and not top.strings and not top.emblem then
    for _,side in {-1,1} do
     T("ShoulderYoke",V(.64,.16,.036),at(side*(w-.43),.72,z)*rot(0,0,side*12),edge,Enum.Material.Leather)
     T("EdgeStitch",V(.66,.035,.048),at(side*(w-.37),.61,z)*rot(0,0,side*12),piping,cloth)
     T("WaistDart",V(.095,.74,.04),at(side*(w-.15),-.39,z)*rot(0,0,-side*9),edge,cloth)
    end
    if not top.collar then
     for _,side in {-1,1} do
      T("NeckBinding",V(.49,.095,.055),at(side*.21,.86,z)*rot(0,0,side*27),edge,cloth)
     end
    end
   end
   if top.id=="tee" or top.id=="tank" then
    T("ChestPocket",V(.41,.37,.036),at(-.47,.26,z),shade(col,.84),FAB)
    T("PocketLip",V(.435,.054,.047),at(-.47,.45,z-.012),shade(col,1.16),FAB)
    T("WovenTag",V(.086,.126,.037),at(-.59,.195,z-.033),trim,FAB)
   end
   if not top.belt and not tier then T("RibHem",V(2*w+.06,.135,1.065+2*pad),at(0,-.911,0),edge,cloth) end
  elseif (top.bulk or top.open or top.vest) and not ctx.armoured then
		T("Body", V(2.02 + pad * 2, 2.04, 1.02 + pad * 2), at(0, 0.02, 0), if top.vest then trim else col, cloth)
	elseif pad > 0 then
		-- (the build's chest: the kit's torso mesh is as deep as the build, the plain Torso part is
		-- not; without it a waistcoat's panels, buttons and prints stood off the chest with a gap)
		covered(T("BodyFill", V(2 + pad * 2, 2, 1 + pad * 2), at(0, 0, 0), torso.Color, if mail then MET else cloth), "Torso")
	end

	-- the sleeves (and what's worn on the arms)
	local sleeveCol = if top.sleeveTrim or top.vest then trim elseif mail then STEEL else col
	local cuffCol = if top.cuffs == "trim" or top.cuffs == "rune" then trim
		elseif top.cuffs == "white" then WHITE
		elseif top.cuffs == "fur" then fur
		else shade(sleeveCol, 0.76)
	for _, side in SKIN_SIDES do
		local arm: BasePart = parts[side .. " Arm"]
		local o = sideOf(side)
		local A = on(ctx, arm)
		local s = top.sleeves
		if s == "none" then
			arm.Color = skin
		elseif s == "short" then
			arm.Color = skin
            role(A("Sleeve",V(1.16,.94,1.16),at(0,.56,0),col,cloth),"sleeve_cap")
            if not top.cuffs then A("RolledHem",V(1.09,.075,1.09),at(0,.145,0),shade(col,.76),cloth) end
			if top.cuffs then
				A("SleeveCuff", V(1.09, 0.1, 1.09), at(0, 0.145, 0), cuffCol)
			end
		elseif s == "rolled" then
			arm.Color = skin
			A("Sleeve", V(1.115, 1.02, 1.115), at(0, 0.5, 0), sleeveCol, cloth)
			A("Roll", V(1.12, 0.2, 1.12), at(0, -0.02, 0), shade(sleeveCol, 0.88), cloth)
		elseif s == "bell" or s == "layered" or s == "wide" then
			local made
			if s == "bell" then
				arm.Color = sleeveCol
				made = {
					role(A("BellSleeve", V(1.4, 1.0, 1.4), at(0, -0.46, 0), col), "robe_sleeve"),
					A("BellTrim", V(1.44, 0.1, 1.44), at(0, -0.92, 0), trim, if top.runes then NEON else nil),
				}
			elseif s == "layered" then
				arm.Color = col
				made = {
					role(A("BellSleeve", V(1.34, 1.16, 1.34), at(0, -0.54, 0), shade(col, 0.68)), "robe_sleeve"),
					role(A("OuterSleeve", V(1.58, 0.92, 1.58), at(0, -0.22, 0), col), "robe_sleeve"),
					A("OuterTrim", V(1.62, 0.1, 1.62), at(0, -0.64, 0), trim, if top.runes then NEON else nil),
				}
			else
				arm.Color = col
				made = {
					role(A("WideSleeve", V(1.32, 1.3, 1.32), at(0, -0.2, 0), col), "robe_sleeve"),
					A("WideCuff", V(1.36, 0.18, 1.36), at(0, -0.78, 0), cuffCol),
				}
			end
			-- (a robe's sleeves, with the kit: the draped loose sleeve from the shoulder, over them all;
			-- not under a gear tier, whose bracers and shoulders it would hide)
			if top.robe and not ctx.armoured and not ctx.tier then
				-- Retain the flared cuffs and the wrist gap.
    A("BraidedCuff",V(1.13,.09,1.13),at(0,-.865,0),trim,MET)
			end
			ctx.sleeved[side] = true
		else -- long, mail, puffy
			arm.Color = sleeveCol
            arm.Material=cloth
			if not mail and s ~= "puffy" and not ctx.armoured and not ctx.tier then
				local fitted=role(A("TailoredSleeve", V(1.066, 1.55, 1.066), at(0, .218, 0), sleeveCol, cloth), "sleeve_long")
                fitted:SetAttribute("Profile","Sleeve")
			end
			if mail then
				arm.Material = MET
			end
			if top.cuffs == "fur" then
				A("FurCuff", V(1.2, 0.3, 1.2), at(0, -0.5, 0), fur)
			else
				A("Cuff", V(1.105, 0.16, 1.105), at(0, -0.62, 0), cuffCol, if top.cuffs == "rune" then NEON else nil)
			end
			if s == "puffy" then
				for k, y in { 0.52, -0.08 } do
					A("Puff" .. k, V(1.18, 0.42, 1.18), at(0, y, 0), shade(col, 1 - k * 0.04), cloth)
				end
			end
			ctx.sleeved[side] = true
		end
		if top.bracers and ctx.look.gloves ~= "bracers" then
			A("Bracer", V(1.13, 0.6, 1.13), at(0, -0.46, 0), LEATHER, LEA)
		end
		if top.wraps then
			for k = 0, 1 do
				A("ArmWrap", V(1.08, 0.08, 1.08), at(0, -0.28 - k * 0.26, 0) * rot(0, 0, if k % 2 == 0 then 7 else -7), shade(trim, 0.85))
			end
		end
		if top.stripes then
			A("Stripe", V(0.06, 1.86, 0.36), at(o * 0.52, 0.02, 0), trim)
		end
		if top.colorblock then
			A("Block", V(1.07, 0.62, 1.07), at(0, 0.68, 0), trim, cloth)
		end
		if top.epaulettes then
			A("Epaulette", V(1.16, 0.14, 0.9), at(o * 0.02, 1.03, 0), GOLD, MET)
		end
		if top.armband and side == "Left" then
			A("Armband", V(1.09, 0.28, 1.09), at(0, 0.36, 0), trim)
			A("ArmbandStripe", V(1.1, 0.06, 1.1), at(0, 0.36, 0), WHITE, NEON)
		end
		if top.mantle == true or top.mantle == "short" then
			local ms = A("MantleShoulder", V(1.2, 0.48, 1.2), at(o * 0.04, 0.8, 0) * rot(0, 0, -8 * o), shade(col, 0.88))
			local loose = ctx.garments and ctx.garments[if side == "Left" then "sleeve_loose_l" else "sleeve_loose_r"]
			if loose then
				covered(ms, loose.Name) -- (the loose sleeve hangs from the shoulder over it)
			end
		elseif top.mantle == "plate" then
			A("Pauldron", V(1.24, 0.42, 1.24), at(o * 0.06, 0.9, 0) * rot(0, 0, -12 * o), ctx.armorCol, MET)
			A("PauldronTrim", V(1.26, 0.07, 1.26), at(o * 0.06, 0.7, 0) * rot(0, 0, -12 * o), trim, NEON)
		end
		if top.cloak then
			A("CloakShoulder", V(1.18, 0.52, 1.18), at(o * 0.03, 0.78, 0), shade(col, 0.82))
		end
		if top.lamellar and not (ctx.tier and ctx.tier.shoulders) then
			A("Sode", V(1.2, 0.4, 1.18), at(o * 0.07, 0.84, 0) * rot(0, 0, -10 * o), col)
			A("Sode", V(1.24, 0.4, 1.22), at(o * 0.1, 0.46, 0) * rot(0, 0, -10 * o), shade(col, 0.86))
		end
	end

	-- the front
	if top.open then
        local lining=if top.shirt then shirt else (if luma(col)>.56 then Color3.fromRGB(35,42,55) else Color3.fromRGB(205,211,217))
        T("Shirt",V(.55,1.83,.038),at(0,.075,FZ-.035),lining,FAB)
        T("CrewNeck",V(.59,.105,.055),at(0,.894,FZ-.059),shade(lining,.74),FAB)
        if top.rib then
            for _,side in {-1,1} do
                T("JacketBinding",V(.042,1.22,.052),at(side*.329,-.29,FZ-.05),shade(col,.58),cloth)
                T("PocketEdge",V(.34,.055,.05),at(side*.645,-.43,FZ-.055)*rot(0,0,side*38),shade(col,.54),LEA)
            end
            T("ZipPull",V(.065,.14,.045),at(.334,.09,FZ-.098),trim,MET)
        end
		for _, o in { -1, 1 } do
			T("Lapel", V(0.2, 1.08, 0.06), at(o * 0.4, 0.44, FZ - 0.03) * rot(0, 0, o * -14), shade(col, 0.72), cloth)
		end
	end
	if top.vest then
		for _, o in { -1, 1 } do
			T("VestFront", V(0.76, 1.9, 0.07), at(o * 0.64, -0.02, FZ - 0.03), col, LEA)
		end
		T("VestBack", V(2.06 + pad * 2, 1.9, 0.07), at(0, -0.02, BZ + 0.03), col, LEA)
	end
	if top.waistcoat then
		for _, side in SKIN_SIDES do
			(parts[side .. " Arm"] :: BasePart).Color = trim
		end
		for _, x in { -0.55, 0.55 } do
			T("Waistcoat", V(0.9, 1.7, 0.06), at(x, -0.12, FZ - 0.02), col)
		end
		T("WaistcoatBack", V(2.04 + pad * 2, 1.7, 0.06), at(0, -0.12, BZ + 0.02), col)
		for k = 0, 2 do
			T("Button", V(0.08, 0.08, 0.04), at(0.14, -0.35 - k * 0.3, FZ - 0.06), GOLD, MET)
		end
	end
	if top.wrap then
		T("WrapUnder", V(0.5, 0.7, 0.03), at(0, 0.62, FZ - 0.008), if top.cuffs == "white" then WHITE else shade(col, 0.82))
		T("WrapEdge", V(0.16, 2.0, 0.05), at(-0.12, 0.08, FZ - 0.03) * rot(0, 0, -30), shade(col, 0.84))
		T("WrapEdge", V(0.16, 1.2, 0.05), at(0.28, 0.48, FZ - 0.02) * rot(0, 0, 30), shade(col, 0.9))
	end
	if top.surcoat then
		-- a tabard over mail: front and back panels to the knees, the emblem on the chest
		T("Tabard", V(1.5, 1.96, 0.05), at(0, -0.02, FZ - 0.03), col)
		T("RobeTail", V(1.5, 1.4, 0.05), at(0, -1.68, FZ - 0.07) * rot(4, 0, 0), col)
		T("TabardBack", V(1.5, 1.96, 0.05), at(0, -0.02, BZ + 0.03), col)
		T("RobeTail", V(1.5, 1.4, 0.05), at(0, -1.68, BZ + 0.07) * rot(-4, 0, 0), col)
		T("TabardHem", V(1.56, 0.1, 0.07), at(0, -2.33, FZ - 0.12) * rot(4, 0, 0), trim)
		if top.surcoat == "cross" then
			T("CrossV", V(0.22, 1.0, 0.04), at(0, 0.2, FZ - 0.06), trim)
			T("CrossH", V(0.7, 0.22, 0.04), at(0, 0.38, FZ - 0.06), trim)
		else
			T("Emblem", V(0.66, 0.66, 0.04), at(0, 0.25, FZ - 0.06) * rot(0, 0, 45), trim)
			T("EmblemCore", V(0.3, 0.3, 0.05), at(0, 0.25, FZ - 0.07) * rot(0, 0, 45), shade(col, 0.6))
		end
	end
	if top.lamellar then
		-- rows of lacquered plates, laced in the trim, and plates hanging over the hips
		for k, y in { 0.62, 0.1, -0.42 } do
			T("Lamella", V(2.08 + pad * 2, 0.46, 1.08 + pad * 2), at(0, y, 0), shade(col, 1 - (k % 2) * 0.12))
		end
		for _, y in { 0.36, -0.16 } do
			T("Lace", V(2.1 + pad * 2, 0.06, 1.1 + pad * 2), at(0, y, 0), trim)
		end
		for _, x in { -0.52, 0.52 } do
			T("Kusazuri", V(0.98, 0.82, 0.1), at(x, -1.32, FZ - 0.06) * rot(5, 0, 0), shade(col, 0.92))
		end
		T("Kusazuri", V(2.08, 0.82, 0.1), at(0, -1.32, BZ + 0.06) * rot(-5, 0, 0), shade(col, 0.92))
		T("KusazuriLace", V(2.16 + pad * 2, 0.08, 1.16 + pad * 2), at(0, -0.98, 0), trim)
	end
	if top.bands then
		for k, y in { 0.58, 0.0, -0.58 } do
			T("PuffBand", V(2.14 + pad * 2, 0.46, 1.14 + pad * 2), at(0, y, 0), shade(col, 1 - (k % 2) * 0.05), cloth)
		end
	end
	if top.quilt then
		for _, y in { 0.5, 0.05, -0.4 } do
			T("Quilt", V(2.06 + pad * 2, 0.05, 1.06 + pad * 2), at(0, y, 0), shade(col, 0.72))
		end
		T("QuiltSeam", V(0.05, 1.8, 0.03), at(0, -0.05, FZ - 0.03), shade(col, 0.72))
	end
	if top.colorblock then
		T("Block", V(2.04 + pad * 2, 0.66, 1.04 + pad * 2), at(0, 0.62, 0), trim)
		T("BlockLine", V(2.06 + pad * 2, 0.08, 1.06 + pad * 2), at(0, 0.26, 0), WHITE)
	end
	if top.print then
		T("Print", V(1.0, 0.9, 0.03), at(0, 0.18, FZ - 0.01), trim)
		T("PrintRing", V(0.03, 0.66, 0.66), at(0, 0.18, FZ - 0.03) * rot(0, 90, 0), DARK, nil, CYL)
		T("PrintCore", V(0.03, 0.4, 0.4), at(0, 0.18, FZ - 0.045) * rot(0, 90, 0), shade(trim, 1.25), NEON, CYL)
	end
	if top.letter then
		T("Letter", V(0.42, 0.5, 0.04), at(-0.5, 0.38, FZ - 0.02), trim)
		T("LetterCore", V(0.22, 0.3, 0.05), at(-0.5, 0.38, FZ - 0.03), col)
	end
	if top.crest then
		T("Crest", V(0.34, 0.4, 0.05), at(-0.56, 0.42, FZ - 0.04), trim)
		T("CrestStar", V(0.14, 0.14, 0.06), at(-0.56, 0.44, FZ - 0.06) * rot(0, 0, 45), GOLD, MET)
	end
	if top.emblem == true then
		T("Emblem", V(0.42, 0.42, 0.04), at(-0.5, 0.45, FZ - 0.03) * rot(0, 0, 45), trim, NEON)
		T("EmblemCore", V(0.22, 0.22, 0.05), at(-0.5, 0.45, FZ - 0.04) * rot(0, 0, 45), shade(col, 0.6))
	elseif top.emblem == "big" then
		T("Emblem", V(0.8, 0.8, 0.04), at(0, 0.25, FZ - 0.03) * rot(0, 0, 45), trim)
		T("EmblemCore", V(0.36, 0.36, 0.05), at(0, 0.25, FZ - 0.04) * rot(0, 0, 45), shade(col, 0.6))
	elseif top.emblem == "circle" then
		T("Emblem", V(0.04, 0.7, 0.7), at(0, 0.35, FZ - 0.03) * rot(0, 90, 0), trim, NEON, CYL)
		T("EmblemCore", V(0.05, 0.5, 0.5), at(0, 0.35, FZ - 0.04) * rot(0, 90, 0), shade(col, 0.7), nil, CYL)
	elseif top.emblem == "cross" then
		T("CrossV", V(0.14, 0.5, 0.04), at(0.5, 0.42, FZ - 0.04), trim, NEON)
		T("CrossH", V(0.5, 0.14, 0.04), at(0.5, 0.42, FZ - 0.04), trim, NEON)
	elseif top.emblem == "sun" then
		T("Sun", V(0.04, 0.42, 0.42), at(0, 0.5, FZ - 0.05) * rot(0, 90, 0), GOLD, MET, CYL)
		T("SunRays", V(0.8, 0.08, 0.04), at(0, 0.5, FZ - 0.04), GOLD, MET)
		T("SunRays", V(0.08, 0.8, 0.04), at(0, 0.5, FZ - 0.04), GOLD, MET)
	end
	if top.badge then
		T("Badge", V(0.22, 0.28, 0.05), at(-0.62, 0.42, FZ - 0.06), GOLD, MET)
		T("BadgeStar", V(0.1, 0.1, 0.06), at(-0.62, 0.44, FZ - 0.08) * rot(0, 0, 45), Color3.fromRGB(255, 240, 200), NEON)
	end
	if top.cross then
		T("CrossV", V(0.12, 0.42, 0.05), at(0.55, 0.45, FZ - 0.06), trim, NEON)
		T("CrossH", V(0.42, 0.12, 0.05), at(0.55, 0.45, FZ - 0.06), trim, NEON)
	end
	if top.buttons then
		local bc = if luma(col) > 0.6 then DARK elseif top.buttons == "double" then GOLD else shade(trim, 1)
		if top.buttons == "double" then
			for k = 0, 1 do
				for _, x in { -0.3, 0.3 } do
					T("Button", V(0.1, 0.1, 0.05), at(x, 0.45 - k * 0.55, FZ - 0.03), bc, MET)
				end
			end
		elseif top.buttons == "edge" then
			for k = 0, 3 do
				T("Button", V(0.08, 0.08, 0.05), at(0.38, 0.6 - k * 0.42, FZ - 0.05), bc)
			end
		else
			for k = 0, 2 do
				T("Button", V(0.08, 0.08, 0.05), at(0, 0.55 - k * 0.5, FZ - 0.03), bc)
			end
		end
	end
	if top.pocket then
        T("Pocket",V(1.19,.47,.07),at(0,-.55,FZ-.055),shade(col,.81),cloth)
        for _,side in {-1,1} do
            T("PocketRib",V(.064,.41,.035),at(.5*side,-.52,FZ-.108)*rot(0,0,side*22),shade(col,1.23),cloth)
        end
	end
	if top.pockets then
		for _, x in { -0.5, 0.5 } do
			T("ChestPocket", V(0.5, 0.42, 0.06), at(x, 0.36, FZ - 0.03), shade(col, 0.8))
		end
	end
	if top.zips then
		T("Zip", V(0.05, 1.8, 0.05), at(if top.open then 0.32 else 0, 0, FZ - 0.03), Color3.fromRGB(190, 190, 196), MET)
	end
	if top.strings then
		for _, x in { -0.18, 0.18 } do
			T("String", V(0.05, 0.56, 0.04), at(x, 0.62, FZ - 0.056), WHITE)
            T("CordTip",V(.056,.097,.05),at(x,.32,FZ-.057),trim,MET)
		end
	end
	if top.tie then
		T("Tie", V(0.18, 1.2, 0.05), at(0, 0.3, FZ - 0.03), if top.open or top.waistcoat then trim else shade(trim, 0.9))
		T("TieKnot", V(0.22, 0.16, 0.06), at(0, 0.88, FZ - 0.04), shade(trim, 0.8))
	end
	if top.apron then
		T("Apron", V(1.7, 2.3, 0.05), at(0, -0.4, FZ - 0.04), trim)
		T("ApronTie", V(2.08 + pad * 2, 0.12, 1.08 + pad * 2), at(0, -0.35, 0), shade(trim, 0.85))
		T("ApronPocket", V(0.8, 0.36, 0.06), at(0, -0.65, FZ - 0.07), shade(trim, 0.88))
	end
	if top.stole then
		local len = if top.robe or top.tails then 2.5 else 1.9
		for _, o in { -1, 1 } do
			T("Sash", V(0.24, len, 0.05), at(o * 0.3, 1.0 - len / 2, FZ - 0.05) * rot(2, 0, 0), trim)
		end
	end
	if top.tabard then
		T("TabardPanel", V(0.62, 2.0, 0.04), at(0, 0, FZ - 0.02), trim)
	end
	if top.kesa then
		T("Kesa", V(0.56, 2.7, 1.16 + pad * 2), at(0.05, 0.05, 0) * rot(0, 0, 34), shade(trim, 0.95))
		T("KesaRing", V(0.04, 0.26, 0.26), at(-0.42, 0.52, FZ - 0.09) * rot(0, 90, 0), GOLD, MET, CYL)
	end
	if top.straps then
		T("StrapA", V(0.2, 2.4, 1.12 + pad * 2), at(0, 0, 0) * rot(0, 0, 38), shade(col, 0.6), LEA)
		T("StrapB", V(0.2, 2.4, 1.12 + pad * 2), at(0, 0, 0) * rot(0, 0, -38), shade(col, 0.6), LEA)
		T("StrapRing", V(0.24, 0.24, 0.06), at(0, 0, FZ - 0.08) * rot(0, 0, 45), trim, NEON)
	end
	if top.laces then
		T("LaceGap", V(0.16, 1.1, 0.03), at(0, 0.45, FZ - 0.06), shade(trim, 0.85))
		for k = 0, 2 do
			T("Lace", V(0.36, 0.05, 0.04), at(0, 0.78 - k * 0.3, FZ - 0.08), ROPE)
		end
	end
	if top.highNeck then
		T("HighNeck", V(1.3, 0.42, 1.0 + pad), at(0, 1.12, 0), shade(col, 0.92))
	end

	-- the collar (the front stays low: the face is never covered)
	local c = top.collar
	if c == true then
		T("Collar", V(1.46, 0.24, 1.12 + pad), at(0, 1.02, 0.02), shade(col, 0.82), cloth)
	elseif c == "mandarin" then
		T("Collar", V(1.34, 0.28, 1.08 + pad), at(0, 1.1, 0.02), shade(col, 0.84), cloth)
	elseif c == "rib" then
		T("Collar", V(1.4, 0.2, 1.1 + pad), at(0, 1.02, 0.02), shade(col, 0.8))
		T("CollarStripe", V(1.42, 0.05, 1.12 + pad), at(0, 1.02, 0.02), trim)
	elseif c == "high" or c == "flare" then
		-- a stand-up collar round the back of the head, open at the front
		local big = c == "flare"
		local h = if big then 1.1 else 0.72
		local w = if big then 2.0 else 1.6
		local tilt = if big then -16 else -8
		T("CollarBack", V(w, h, 0.1), at(0, 0.92 + h / 2, 0.72) * rot(tilt, 0, 0), shade(col, 0.82), cloth)
		if big or top.runes == true then
			T("CollarEdge", V(w + 0.04, 0.07, 0.13), at(0, 0.92 + h - 0.04, 0.72 + math.sin(math.rad(-tilt)) * h / 2) * rot(tilt, 0, 0), trim, if top.runes then NEON else nil)
		end
		for _, o in { -1, 1 } do
			T("CollarSide", V(0.1, h * 0.82, 0.86), at(o * (if big then 0.92 else 0.78), 0.92 + h * 0.4, 0.26) * rot(0, o * (if big then 18 else 6), o * (if big then -14 else -5)), shade(col, 0.78), cloth)
		end
	elseif c == "fur" then
		T("FurCollar", V(1.96, 0.44, 1.26 + pad), at(0, 1.0, 0.06), fur)
		for k, p in { { -0.66, 1.1, 0.24, 0.66 }, { 0.66, 1.1, 0.24, 0.66 } } do
			T("FurPuff" .. k, V(p[4], p[4], p[4]), at(p[1], p[2], p[3]), fur, FAB, BALL)
		end
		for _, o in { -1, 1 } do
			T("FurLapel", V(0.32, 1.25, 0.16), at(o * 0.44, 0.34, FZ - 0.08), fur)
		end
	elseif c == "sailor" then
		T("SailorBack", V(1.72, 0.92, 0.05), at(0, 0.56, BZ + 0.02), trim)
		T("SailorStripe", V(1.6, 0.05, 0.06), at(0, 0.2, BZ + 0.03), WHITE)
		for _, o in { -1, 1 } do
			T("SailorFront", V(0.24, 1.02, 0.05), at(o * 0.32, 0.5, FZ - 0.02) * rot(0, 0, o * -26), trim)
		end
		T("Neckerchief", V(0.34, 0.34, 0.06), at(0, 0.02, FZ - 0.04) * rot(0, 0, 45), Color3.fromRGB(190, 40, 50))
		T("Sash", V(0.16, 0.5, 0.05), at(0, -0.3, FZ - 0.05), Color3.fromRGB(190, 40, 50))
	elseif c == "hanbok" then
		-- the white collar band (dongjeong) and the ribbon tie (goreum), in the trim
		T("HanbokCollar", V(0.2, 1.2, 0.05), at(-0.1, 0.5, FZ - 0.02) * rot(0, 0, -36), WHITE)
		T("HanbokCollar", V(0.2, 0.7, 0.05), at(0.38, 0.76, FZ - 0.015) * rot(0, 0, 32), shade(WHITE, 0.94))
		T("GoreumKnot", V(0.26, 0.2, 0.07), at(0.26, 0.12, FZ - 0.05), trim)
		T("Sash", V(0.14, 1.3, 0.04), at(0.2, -0.62, FZ - 0.05) * rot(0, 0, 4), trim)
		T("Sash", V(0.14, 1.0, 0.04), at(0.36, -0.48, FZ - 0.045) * rot(0, 0, -7), shade(trim, 0.9))
	end
	if top.hood then
		T("HoodDown", V(1.4, 0.74, 0.44), at(0, 0.72, BZ + 0.2) * rot(-8, 0, 0), shade(col, 0.88), cloth)
		T("HoodRim", V(1.5, 0.2, 0.5), at(0, 1.08, BZ + 0.12), shade(col, 0.76), cloth)
	end

	-- the belt
	local b = top.belt
	local by = -0.66
	if b == "sash" then
		T("SashBand", V(2.1 + pad * 2, 0.34, 1.1 + pad * 2), at(0, -0.64, 0), trim)
		T("SashKnot", V(0.34, 0.28, 0.1), at(0.55, -0.64, FZ - 0.06), shade(trim, 0.85))
		T("Sash", V(0.26, 1.05, 0.06), at(0.6, -1.25, FZ - 0.1) * rot(4, 0, -5), shade(trim, 0.92))
	elseif b == "rope" then
		T("RopeBelt", V(2.1 + pad * 2, 0.12, 1.1 + pad * 2), at(0, by, 0), ROPE)
		T("RopeKnot", V(0.22, 0.22, 0.22), at(-0.42, by, FZ - 0.08), ROPE, FAB, BALL)
		T("Sash", V(0.08, 0.85, 0.08), at(-0.42, by - 0.5, FZ - 0.08) * rot(0, 0, 5), ROPE)
	elseif b then
		T("Belt", V(2.08 + pad * 2, 0.2, 1.08 + pad * 2), at(0, by, 0), shade(LEATHER, 0.7), LEA)
		T("Buckle", V(0.28, 0.24, 0.06), at(0, by, FZ - 0.07), GOLD, MET)
		if b == "pouches" then
			for _, o in { -1, 1 } do
				role(T("BeltPouch", V(0.4, 0.38, 0.22), at(o * 0.72, by - 0.16, FZ - 0.13), LEATHER, LEA), "belt_pouch")
			end
		end
	end

	-- below the waist: coat tails, a robe, a waist cloth, a cloak
	if top.coatSkirt then
		-- a long coat's skirt, open at the front and split at the back, to the knee or the shin
		-- (one kit mesh; as parts, the back and the sides of the skirt)
		local len = if top.coatSkirt == "long" then 2.5 else 1.75
		local y = -0.9 - len / 2
		local back = T("RobeTail", V(2.06 + pad * 2, len, 0.1), at(0, y, BZ + 0.05) * rot(-4, 0, 0), col, cloth)
		local sides = {}
		for _, o in { -1, 1 } do
			table.insert(sides, T("CoatSide", V(0.1, len, 1.06 + pad * 2), at(o * (1.04 + pad), y, 0.02) * rot(0, 0, o * 4), shade(col, 0.95), cloth))
		end
		local hem = T("CoatSkirtHem", V(2.4 + pad * 2, 0.08, 1.46 + pad * 2), at(0, -0.9 - len + 0.06, 0.04), trim)
		if top.coatSkirt == "long" or (ctx.tier and ctx.tier.tassets) then
			kitPiece(ctx, torso, "CoatSkirt", V(2.36 + pad * 2, len, 1.42 + pad * 2), at(0, y + 0.02, 0.04), col, cloth, "coat_skirt", { back, sides[1], sides[2] })
		else
			-- (to the knee: the draped coat skirt, open at the front, its hem in the cloth)
			garmentOn(ctx, "coat_skirt_draped", "CoatSkirt", col, cloth, { back, sides[1], sides[2], hem })
		end
		ctx.robe = math.max(ctx.robe, len * 0.6)
	end
	if top.tails then
		local len = if top.tails == "ankle" then 2.7 elseif top.tails == "tatter" then 2.3 else 1.6
        if top.tails~="tatter" then
            local skirt=T("SplitDrape",V(2.48+pad*2,len+.15,1.46+pad*2),at(0,-.864-len/2,.055),col,cloth)
            skirt.Transparency=1
            skirt:SetAttribute("KitOnly",true)
            skirt:SetAttribute("Profile","Drape")
        end
		local y = -0.95 - len / 2
		if top.tails == "tatter" then
			for k, l in { 2.2, 2.6, 1.8 } do
				T("RobeTail", V(0.72, l, 0.08), at(-0.7 + (k - 1) * 0.7, -0.95 - l / 2, BZ + 0.06) * rot(-4, 0, (k % 2) * 4 - 2), shade(col, 1 - (k % 2) * 0.08))
			end
		else
			covered(T("RobeTail", V(2.06 + pad * 2, len, 0.1), at(0, y, BZ + 0.04) * rot(-4, 0, 0), col, cloth),"SplitDrape")
		end
		for _, o in { -1, 1 } do
			if top.tails == "tatter" then
				-- (a tattered coat: strips down the back and one down each front edge)
				T("RobeTail", V(0.4, len * 0.85, 0.08), at(o * (0.79 + pad), -0.95 - len * 0.42, FZ - 0.04) * rot(3, 0, o * 3), shade(col, 0.92), cloth)
				continue
			end
            covered(T("CoatSide", V(0.1, len, 1.06 + pad * 2), at(o * (1.03 + pad), y, 0.02) * rot(0, 0, o * 3), shade(col, 0.95), cloth),"SplitDrape")
            covered(T("CoatFront", V(0.52, len, 0.1), at(o * (0.79 + pad), y, FZ - 0.03) * rot(3, 0, 0), col, cloth),"SplitDrape")
			if top.cuffs == "rune" then
				T("CoatEdge", V(0.08, len, 0.12), at(o * (0.55 + pad), y, FZ - 0.05) * rot(3, 0, 0), trim, if top.runes then NEON else nil)
			end
		end
	end
	if top.robe then
		-- (over a robe skirt in the bottoms, a long robe stops at the calf: the layers show)
		local under = ctx.bottom.robe ~= nil or ctx.bottom.skirt == "long"
		local len = if top.robe == "knee" then 1.25 elseif under then 1.42 else 1.98
		local made = robeSkirt(ctx, len, col, trim, { -- keep the contrasting hem
			slit = if top.robe == "split" then ctx.bottomCol else nil,
			panel = if top.tabard then trim elseif top.stole then nil else nil,
			runes = top.runes == true,
			grow = 0.04,
		})
		-- (a long robe with no plate over it, with the kit: the draped robe from the shoulders to the
		-- shins stands over the skirt; a robe skirt in the bottoms still shows under its hem. Not
		-- under a gear tier: its belt, mantle and runes would go under the cloth)
		if top.robe == "long" and not ctx.armoured and not ctx.tier then
			-- Follow the fitted skirt instead of hiding the sash and chest under a second full robe.
   local front=-(.68+pad)
   for _,side in {-1,1} do
    T("Braid",V(.062,len,.043),at(side*.27,-.9-len/2,front),trim,Enum.Material.Fabric)
   end
   T("WovenTabard",V(.46,len-.09,.05),at(0,-.9-len/2,front),shade(col,.74),Enum.Material.Fabric)
		end
	end
	if top.trail then
		-- a robe's train: cloth from the waist to the floor and behind, that swings (cloth physics)
		T("RobeTail", V(1.9 + pad * 2, 2.6, 0.1), at(0, -2.05, BZ + 0.26) * rot(-14, 0, 0), shade(col, 0.92), cloth)
	end
	if top.waistCloth or top.sidePanel then
		T("RobeTail", V(0.72, 1.2, 0.06), at(0, -1.36, FZ - 0.08) * rot(4, 0, 0), shade(col, 0.84))
		T("WaistClothHem", V(0.76, 0.08, 0.08), at(0, -1.92, FZ - 0.12) * rot(4, 0, 0), trim)
	end
	if top.cloak then
		local cape = role(T("Cape", V(2.16 + pad * 2, 3.5, 0.1), at(0, -0.72, BZ + 0.12) * rot(-4, 0, 0), shade(col, 0.82)), "cape_skinned")
		-- (with the kit: the draped cape, gathered into a band at the shoulders)
		garmentOn(ctx, "cape_draped", "CloakDrape", shade(col, 0.82), cloth, { cape })
		for _, o in { -1, 1 } do
			T("CloakFront", V(0.44, 1.95, 0.08), at(o * (0.8 + pad), 0.04, FZ - 0.06), shade(col, 0.82))
		end
		T("CloakClasp", V(0.2, 0.2, 0.06), at(0.52, 0.86, FZ - 0.11) * rot(0, 0, 45), GOLD, MET)
	end
	if top.mantle == true or top.mantle == "short" then
		-- (over a draped robe, as parts too: a mantle wide enough to lie over the robe's shoulders)
		local robed = ctx.garments and ctx.garments.robe_long
		local mw, md = if robed then 2.7 else 2.36, if robed then 1.8 else 1.36
		T("Mantle", V(mw + pad * 2, 0.56, md + pad * 2), at(0, 0.8, 0.02), shade(col, 0.88), cloth)
		T("MantleTrim", V(mw + 0.04 + pad * 2, 0.08, md + 0.04 + pad * 2), at(0, 0.54, 0.02), trim, if top.runes then NEON else nil)
	end
	if top.runes == true then
		for k = 0, 0 do
			for _, o in { -1, 1 } do
				T("Rune", V(0.11, 0.11, 0.04), at(o * 0.44, 0.5 - k * 0.6, FZ - 0.06) * rot(0, 0, 45), trim, NEON)
			end
		end
	elseif top.runes == "small" then
		for _, o in { -1, 1 } do
			T("Rune", V(0.12, 0.12, 0.04), at(o * 0.56, 0.62, FZ - 0.05) * rot(0, 0, 45), trim, NEON)
		end
	elseif top.runes == "column" then
		T("RuneLine", V(0.05, 1.7, 0.04), at(0, -0.05, FZ - 0.05), shade(trim, 1.3), NEON)
		for k = 0, 2 do
			T("Rune", V(0.16, 0.16, 0.04), at(0, 0.55 - k * 0.55, FZ - 0.06) * rot(0, 0, 45), shade(trim, 1.3), NEON)
		end
	end
end

-- ── the bottoms, the shoes ──
local function dressBottom(ctx: any)
	local b = ctx.bottom
	local col = ctx.bottomCol
	local skin = ctx.skin
	local parts = ctx.parts
	local T = on(ctx, parts.Torso)
	local mat = if b.leather then LEA else FAB
	for _, side in SKIN_SIDES do
		local leg: BasePart = parts[side .. " Leg"]
		local o = sideOf(side)
		local L = on(ctx, leg)
		if b.short or b.skirt == "pleat" then
			leg.Color = skin
			if b.short then
				L("Short", V(1.05, 0.9, 1.05), at(0, 0.56, 0), col)
				L("ShortHem", V(1.07, 0.1, 1.07), at(0, 0.14, 0), shade(col, 0.8))
			else
				-- (knee socks under a pleated skirt)
				L("Sock", V(1.03, 0.7, 1.03), at(0, -0.58, 0), Color3.fromRGB(30, 30, 36))
			end
		else
			leg.Color = col
			leg.Material = mat
            if not b.wide and not b.skirt then leg:SetAttribute("Profile","Trouser") end
    if not b.wide and not b.rips and not b.skirt and not ctx.armoured then

     L("PocketWelt",V(.38,.052,.054),at(o*.238,.67,-.533)*rot(0,0,-o*26),shade(col,.64),mat)
     L("Outseam",V(.035,.74,.064),at(o*.482,.55,.07),shade(col,.72),mat)
    end
		end
		if b.seams then
			L("Seam", V(0.04, 1.9, 0.04), at(o * 0.51, 0.02, 0), shade(col, 1.25))
		end
		if b.crease then
			L("Crease", V(0.04, 1.8, 0.02), at(0, 0.02, -0.51), shade(col, 0.8))
		end
		if b.rips then
			L("Rip", V(0.44, 0.2, 0.04), at(0.05, 0.05, -0.51), skin)
			L("Rip2", V(0.28, 0.12, 0.04), at(-0.12, -0.42, -0.51), skin)
		end
		if b.wide then
			L("Wide", V(1.26, 1.72, 1.26), at(0, -0.1, 0), col)
		end
		if b.ties then
			L("AnkleTie", V(1.12, 0.16, 1.12), at(0, -0.8, 0), WHITE)
		end
		if b.hakama then
			L("Hakama", V(1.32, 1.86, 1.32), at(o * 0.04, -0.06, 0) * rot(0, 0, o * 2), col)
			L("Pleat", V(0.05, 1.7, 0.05), at(0.2, -0.1, -0.67), shade(col, 0.75))
		end
		if b.pockets and not b.skirt then
			L("CargoPocket", V(0.06, 0.5, 0.5), at(o * 0.52, 0.1, 0), shade(col, 0.82))
		end
		if b.kneepads then
			L("Kneepad", V(0.78, 0.4, 0.16), at(0, -0.05, -0.56), DARK)
		end
		if b.holster and side == "Right" then
			L("Holster", V(0.12, 0.6, 0.5), at(0.55, 0.3, 0), DARK, LEA)
			L("HolsterStrap", V(1.06, 0.1, 1.06), at(0, 0.1, 0), DARK, LEA)
		end
		if b.laces then
			L("LaceSeam", V(0.06, 1.6, 0.08), at(o * 0.52, 0.1, 0), shade(col, 0.6), LEA)
			for k = 0, 1 do
				L("Lace", V(0.08, 0.05, 0.3), at(o * 0.53, 0.5 - k * 0.6, 0), ROPE)
			end
		end
		if b.straps then
			for _, y in { 0.55, 0.15 } do
				L("ThighStrap", V(1.06, 0.1, 1.06), at(0, y, 0), LEATHER, LEA)
			end
			L("ThighPouch", V(0.12, 0.34, 0.36), at(o * 0.56, 0.35, 0), LEATHER, LEA)
		end
		if b.wraps then
			for k = 0, 3 do
				L("LegWrap", V(1.06, 0.09, 1.06), at(0, 0.3 - k * 0.3, 0) * rot(0, 0, if k % 2 == 0 then 8 else -8), shade(col, 1.35))
			end
		end
		if b.stripes then
			L("Stripe", V(0.06, 1.9, 0.32), at(o * 0.52, 0, 0), ctx.trim)
		end
		if b.cuffs then
			L("Cuff", V(1.04, 0.16, 1.04), at(0, -0.62, 0), shade(col, 0.75))
		end
		if b.plates then
			L("Greave", V(0.86, 0.9, 0.12), at(0, -0.25, -0.55), STEEL, MET)
			L("Knee", V(0.7, 0.36, 0.16), at(0, 0.3, -0.56), shade(STEEL, 1.12), MET)
			if b.cuisses then
				L("Cuisse", V(1.1, 0.62, 1.1), at(0, 0.6, 0), shade(STEEL, 0.92), MET)
			end
		end
	end
	-- skirts and robes hang from the torso (a robe the top already has is the outer layer)
	if b.skirt == "pleat" and ctx.robe == 0 then
		T("Skirt", V(2.2, 1.0, 1.2), at(0, -1.35, 0), col)
		for k = -2, 2 do
			T("SkirtPleat", V(0.05, 0.92, 0.05), at(k * 0.36, -1.38, -0.62), shade(col, 0.78))
		end
		if b.pockets then
			for _, x in { -1.12, 1.12 } do
				T("SkirtPouch", V(0.14, 0.45, 0.5), at(x, -1.3, 0), shade(col, 0.8))
			end
			T("SkirtBelt", V(2.24, 0.16, 1.24), at(0, -0.9, 0), shade(col, 0.6))
		end
	elseif b.skirt == "long" then
		robeSkirt(ctx, 1.75, col, shade(col, 0.82), { name = "LongSkirt", grow = -0.06 })
	elseif b.robe then
		local outer = ctx.robe > 0
		local len = if b.robe == "floor" then 2.02 elseif b.robe == "split" then 1.55 else 1.86
		robeSkirt(ctx, len, col, shade(col, 0.75), {
			name = if outer then "UnderRobe" else "RobeSkirt",
			grow = if outer then -0.1 else 0,
			slit = if b.robe == "split" then shade(col, 0.5) else nil,
		})
	end
	if b.tassets then
		for k, x in { -0.55, 0.55 } do
			T("Tasset", V(0.96, 0.9, 0.1), at(x, -1.38, -(0.62 + ctx.pad)) * rot(6, 0, 0), STEEL, MET)
			T("TassetRivet" .. k, V(0.1, 0.1, 0.05), at(x, -1.06, -(0.69 + ctx.pad)), GOLD, MET)
		end
		T("Tasset", V(2.06, 0.9, 0.1), at(0, -1.38, 0.62 + ctx.pad) * rot(-6, 0, 0), STEEL, MET)
		for _, o in { -1, 1 } do
			T("Tasset", V(0.1, 0.9, 1.1), at(o * (1.1 + ctx.pad), -1.38, 0) * rot(0, 0, o * 6), shade(STEEL, 0.9), MET)
		end
		T("TassetBelt", V(2.2 + ctx.pad * 2, 0.16, 1.24 + ctx.pad * 2), at(0, -0.92, 0), LEATHER, LEA)
	end
	if b.mail then
		T("MailSkirt", V(2.18 + ctx.pad * 2, 1.15, 1.18 + ctx.pad * 2), at(0, -1.5, 0), STEEL, MET)
		T("MailHem", V(2.2 + ctx.pad * 2, 0.08, 1.2 + ctx.pad * 2), at(0, -2.05, 0), shade(STEEL, 0.8), MET)
	end
	if b.hakama then
		T("HakamaBand", V(2.12 + ctx.pad * 2, 0.24, 1.12 + ctx.pad * 2), at(0, -0.9, 0), shade(col, 0.85))
	end
end

local function shoesOn(ctx: any)
	local shoe = Looks.find("SHOES", ctx.look.shoes) or Looks.SHOES[1]
	local trim = ctx.trim
	for _, side in SKIN_SIDES do
		local L = on(ctx, ctx.parts[side .. " Leg"])
		local id = shoe.id
		local sc = if id == "sneakers" or id == "hightops" then Color3.fromRGB(230, 230, 226)
			elseif id == "sandals" then Color3.fromRGB(120, 86, 56)
			elseif shoe.metal then STEEL
			elseif shoe.wood then Color3.fromRGB(150, 110, 70)
			elseif shoe.trimSole then Color3.fromRGB(40, 42, 50)
			elseif shoe.loafer or shoe.knee then Color3.fromRGB(54, 36, 26)
			elseif shoe.tabi then Color3.fromRGB(34, 34, 40)
			elseif shoe.curled then shade(ctx.col, 0.7)
			else Color3.fromRGB(28, 26, 26)
		local mat = if id == "dress" or id == "loafers" then GLASS elseif shoe.metal then MET elseif shoe.wood then WOOD elseif shoe.knee then LEA else nil
		if shoe.knee then
			-- a tall boot to the knee (the kit's tall boot, its shaft to the knee; an older kit's boot)
			styled(role(L("Boot", V(1.08, 1.08, 1.2), at(0, -0.47, -0.06), sc, mat), "boot"), "boot_tall")
			if shoe.metal then
				covered(L("BootKnee", V(0.7, 0.34, 0.16), at(0, 0.02, -0.62), shade(STEEL, 1.15), MET), "Boot")
			else
				L("BootCuff", V(1.14, 0.16, 1.16), at(0, 0.1, 0), shade(sc, 0.8), mat)
			end
		else
			local h = if shoe.tall then 0.7 elseif shoe.high then 0.56 elseif shoe.low then 0.16 elseif shoe.tabi then 0.5 else 0.36
			local s = L(if shoe.tall then "Boot" else "Shoe", V(1.04, h, 1.16), at(0, -1 + h / 2 - 0.01, -0.06), sc, mat)
            if not shoe.low and not shoe.wood and not shoe.tabi and not shoe.metal then
                s:SetAttribute("Profile","Boot")
                s.Material=LEA
                if shoe.tall then
                    L("BootWelt",V(1.047,.062,1.18),at(0,-.912,-.064),shade(sc,1.5),LEA)
                    for i=0,2 do
                        L("Lace",V(.42,.039,.045),at(0,-.67+i*.092,-.54+i*.045)*rot(0,0,if i%2==0 then 8 else -8),shade(sc,1.72),FAB)
                    end
                end
            end
			if shoe.tall then
				role(s, "boot")
			elseif shoe.low then
				-- (a slipper, a flat: the kit's low shoe, the instep showing)
				styled(s, "shoe_low")
			end
		end
		if id == "sneakers" or id == "hightops" or shoe.trimSole then
			L("Sole", V(1.06, 0.1, 1.18), at(0, -0.96, -0.06), if shoe.trimSole then trim else Color3.fromRGB(250, 250, 250), if shoe.trimSole then NEON else nil)
		end
		if id == "hightops" then
			L("Ankle", V(1.06, 0.16, 1.06), at(0, -0.6, 0.02), trim)
		end
		if shoe.metal and not shoe.knee then
			covered(L("ToeCap", V(0.9, 0.24, 0.2), at(0, -0.86, -0.62), shade(sc, 1.2), MET), "Boot")
		end
		if shoe.wood then
			L("Strap", V(0.5, 0.08, 0.5), at(0, -0.82, -0.2), Color3.fromRGB(160, 30, 36))
		end
		if shoe.tabi then
			L("TabiWrap", V(1.07, 0.08, 1.07), at(0, -0.62, 0) * rot(0, 0, 8), Color3.fromRGB(70, 70, 80))
		end
		if shoe.curled then
			L("CurlToe", V(0.4, 0.22, 0.4), at(0, -0.82, -0.66) * rot(28, 0, 0), trim)
		end
		if shoe.loafer then
			L("LoaferBand", V(0.7, 0.06, 0.1), at(0, -0.84, -0.6), GOLD, MET)
		end
		if shoe.straps then
			L("TabiWrap", V(1.07, 0.08, 1.07), at(0, -0.42, 0) * rot(0, 0, -8), Color3.fromRGB(70, 70, 80))
			L("LegWrap", V(1.06, 0.07, 1.06), at(0, -0.22, 0) * rot(0, 0, 9), shade(trim, 0.7))
		end
		if shoe.furCuff then
			L("FurCuff", V(1.2, 0.26, 1.22), at(0, 0.08, 0), FUR_LIGHT:Lerp(sc, 0.3))
			L("BootStrap", V(1.11, 0.07, 1.13), at(0, -0.36, -0.02), shade(sc, 0.7), LEA)
		end
		if shoe.rune then
			L("KneeRune", V(0.16, 0.16, 0.05), at(0, 0.0, -0.68) * rot(0, 0, 45), trim, NEON)
		end
	end
end

-- ── the kit's own parts: unseen as parts, drawn only by the mesh kit (Hunter/MeshLibrary) ──
--[[ The hips (the seat of the trousers over the tops of both legs, so a stride never shows the hip
	joints). KitOnly = true: with no kit it stays invisible and the rig looks exactly as it does
	in parts. (No fists: R6 has no hands. A weapon is held at the bottom of the arm.) ]]
local function kitParts(ctx: any)
	local torso: BasePart = ctx.parts.Torso
	local legs: BasePart = ctx.parts["Right Leg"]
	kitOnly(ctx.model, torso, "Hips", V(2.06, 0.5, 1.06), torso.CFrame * at(0, -1.06, 0), ctx.bottomCol, legs.Material, "body_hips")
end

-- ── gloves, and the skin below a sleeve: a cap over the arm's end, never a hand ──
--[[ R6 has no hands: the arm ends at its bottom. A glove is the arm's end in the glove's colour,
	and a sleeve that reaches the wrist leaves the arm's end in skin. Each is a cap: with the kit,
	the kit's arm_cap fitted round the kit's forearm (a kit-only part, ctx.capW across); without it,
	a band round the arm's end that stands in for it (round, from R6Rig smoothPass). ]]
local function armCap(ctx: any, arm: BasePart, name: string, h: number, top: number, color: Color3, material: Enum.Material?): BasePart
	local y = -1.0 - 0.015 + h / 2 + top
	local w = ctx.capW
	local band = shell(ctx.model, arm, name, V(1.05, h, 1.05), at(0, y, 0), color, material or FAB)
	band:SetAttribute("ArmEnd", arm.Name)
	kitPiece(ctx, arm, name .. "Cap", V(w, h, w), at(0, y, 0), color, material, "arm_cap", { band })
	return band
end
local GLOVE_COLORS = {
	gloves = { 30, 28, 30 }, leather = { 92, 60, 38 }, fingerless = { 34, 32, 36 }, work = { 186, 160, 110 },
	silk = { 242, 242, 238 }, medical = { 200, 222, 240 }, wraps = { 232, 224, 204 }, long = { 26, 24, 30 },
	mage = { 40, 34, 60 }, claws = { 36, 34, 40 }, shade_claws = { 26, 22, 34 },
}
local function glovesOn(ctx: any)
	local g = ctx.look.gloves or "none"
	for _, side in SKIN_SIDES do
		local arm: BasePart = ctx.parts[side .. " Arm"]
		local A = on(ctx, arm)
		local o = sideOf(side)
		local gc = GLOVE_COLORS[g]
		local color = if gc then Color3.fromRGB(gc[1], gc[2], gc[3]) else DARK
		local covers = true
		-- the glove: the arm's end in its colour (h tall; `top` raises it off the very end)
		local function glove(h: number, c: Color3?, material: Enum.Material?, top: number?): BasePart
			return armCap(ctx, arm, "Glove", h, top or 0, c or color, material)
		end
		if g == "none" then
			covers = false
		elseif g == "gloves" or g == "medical" then
			glove(0.44, nil, if g == "gloves" then LEA else nil)
		elseif g == "leather" or g == "work" then
			glove(0.42, nil, LEA)
			A("GloveCuff", V(1.14, 0.2, 1.14), at(0, -0.56, 0), shade(color, 0.8), LEA)
		elseif g == "silk" then
			glove(0.56)
		elseif g == "fingerless" then
			-- (the skin at the very end, the glove's band above it)
			covers = false
			armCap(ctx, arm, "SkinEnd", 0.14, 0, ctx.skin, SMOOTH)
			glove(0.26, nil, LEA, 0.12)
		elseif g == "wraps" then
			glove(0.46)
			A("WrapBand", V(1.07, 0.07, 1.07), at(0, -0.66, 0) * rot(0, 0, 10), shade(color, 0.85))
		elseif g == "long" then
			-- (a long glove: the arm's end, and the glove up the forearm to the elbow)
			glove(0.5, nil, LEA)
			A("GloveSleeve", V(1.06, 0.62, 1.06), at(0, -0.2, 0), color, LEA)
			A("GloveCuff", V(1.08, 0.08, 1.08), at(0, 0.06, 0), ctx.trim)
		elseif g == "mage" then
			glove(0.5, nil, LEA)
			A("GloveCuff", V(1.08, 0.08, 1.08), at(0, -0.5, 0), ctx.trim, NEON)
			A("GloveRune", V(0.04, 0.2, 0.2), at(o * 0.53, -0.8, 0) * rot(45, 0, 0), ctx.trim, NEON)
		elseif g == "bracers" then
			covers = false
			A("Bracer", V(1.14, 0.62, 1.14), at(0, -0.42, 0), LEATHER, LEA)
			A("BracerLace", V(0.04, 0.5, 0.2), at(o * 0.58, -0.42, 0), ROPE)
		elseif g == "ward_gloves" then
			glove(0.56, Color3.fromRGB(244, 242, 236))
			A("GloveCuff", V(1.1, 0.1, 1.1), at(0, -0.44, 0), GOLD, MET)
			A("GloveRune", V(0.04, 0.2, 0.2), at(o * 0.53, -0.8, 0) * rot(45, 0, 0), ctx.trim, NEON)
		elseif g == "gauntlets" or g == "claws" or g == "rune_gauntlets" or g == "shade_claws" then
			local clawed = g == "claws" or g == "shade_claws"
			local mc = if clawed then color else ctx.armorCol
			-- (the plated sleeve over the forearm, down over the arm's end)
			role(A("Gauntlet", V(1.14, 0.78, 1.14), at(0, -0.62, 0), mc, MET), "gauntlet")
			if g == "rune_gauntlets" then
				A("GloveRune", V(0.04, 0.2, 0.2), at(o * 0.58, -0.8, 0) * rot(45, 0, 0), ctx.trim, NEON)
			end
			if clawed then
				-- (blades out of the bottom of the arm, forward and down)
				for _, k in { -1, 1 } do
					A("Claw", V(0.07, 0.56, 0.08), at(k * 0.22, -1.18, -0.36) * rot(-18, 0, 0), if g == "shade_claws" then ctx.trim else STEEL, if g == "shade_claws" then NEON else MET)
				end
			else
				covered(A("GauntletCuff", V(1.26, 0.14, 1.26), at(0, -0.24, 0), shade(mc, 1.15), MET), "Gauntlet")
				A("GuardPlate", V(0.84, 0.16, 0.2), at(0, -0.84, -0.48), shade(mc, 0.8), MET)
			end
		end
		ctx.gloved[side] = covers
		-- a sleeve that reaches the wrist leaves the arm's end in skin
		if not covers and ctx.sleeved[side] and g ~= "fingerless" then
			armCap(ctx, arm, "SkinEnd", 0.3, 0, ctx.skin, SMOOTH)
		end
	end
end

-- the armours whose cuirass covers the whole front of the top
local COVERS_CHEST = { plate = true, heavy = true, brigandine = true, scale = true, dragon_scale = true, full_plate = true, holy_plate = true, spiked = true, chainmail = true, leather_armor = true, shadow_leather = true }

-- ── a gear tier's armour: a recipe of pieces (Looks.ARMOR's `set`, see TIER_ARMOR in Looks) ──
local function tierArmor(ctx: any, set: any)
	local parts, pad = ctx.parts, ctx.pad
	local col, trim = ctx.armorCol, ctx.trim
	local torso: BasePart = parts.Torso
	local T = on(ctx, torso)
	local FZ, BZ = -(0.5 + pad), 0.5 + pad
	local metal = set.chest ~= "leather" and set.chest ~= "shadow" and set.chest ~= "padded"
	local trimCol = if set.trim == "neon" then trim else shade(col, 1.28)
	local trimMat = if set.trim == "neon" then NEON else MET
	local runeAt: { any } = {}
	local function arms(f: (A: any, o: number, side: string) -> ())
		for _, side in SKIN_SIDES do
			f(on(ctx, parts[side .. " Arm"]), sideOf(side), side)
		end
	end
	local function legs(f: (L: any, o: number) -> ())
		for _, side in SKIN_SIDES do
			f(on(ctx, parts[side .. " Leg"]), sideOf(side))
		end
	end
	-- the chest
	local c = set.chest
	if c then
		ctx.chestZ = FZ - 0.16
	end
	if c == "leather" or c == "shadow" then
		local lc = if c == "shadow" then shade(col, 0.8) else col
		styled(T("Cuirass", V(2.1 + pad * 2, 1.7, 1.16 + pad * 2), at(0, 0.12, 0), lc, LEA), "cuirass_muscle")
		T("LeatherBand", V(2.14 + pad * 2, 0.08, 1.2 + pad * 2), at(0, -0.62, 0), shade(lc, 0.6), LEA)
	elseif c == "brigandine" then
		T("Brigandine", V(2.1 + pad * 2, 1.76, 1.14 + pad * 2), at(0, 0.1, 0), col)
		for _, k in { -1, 1 } do
			T("Rivet", V(0.09, 0.09, 0.04), at(k * 0.5, 0.45, FZ - 0.09), GOLD, MET)
		end
	elseif c == "mail" then
		T("MailShirt", V(2.08 + pad * 2, 2.0, 1.08 + pad * 2), at(0, 0, 0), STEEL, MET)
		T("MailSkirt", V(2.16 + pad * 2, 0.7, 1.16 + pad * 2), at(0, -1.3, 0), shade(STEEL, 0.94), MET)
	elseif c == "plate" then
		T("Cuirass", V(2.12 + pad * 2, 1.82, 1.18 + pad * 2), at(0, 0.08, 0), col, MET)
		T("Ridge", V(0.16, 1.7, 0.08), at(0, 0.08, FZ - 0.12), shade(col, 1.25), MET)
	elseif c == "muscle" then
		styled(T("Cuirass", V(2.14 + pad * 2, 1.84, 1.2 + pad * 2), at(0, 0.08, 0), col, MET), "cuirass_muscle")
	elseif c == "ornate" then
		styled(T("Cuirass", V(2.18 + pad * 2, 1.88, 1.24 + pad * 2), at(0, 0.08, 0), col, MET), "cuirass_ornate")
	elseif c == "breast" then
		T("Cuirass", V(1.9, 1.5, 0.3), at(0, 0.22, FZ - 0.08), col, MET)
		T("Ridge", V(0.12, 1.4, 0.08), at(0, 0.22, FZ - 0.24), shade(col, 1.25), MET)
	elseif c == "lamellar" then
		-- rows of small plates laced together (a general's coat of plates): the coat, dark lacing
		-- between the rows, a stud at each row's front
		T("Cuirass", V(2.12 + pad * 2, 1.78, 1.18 + pad * 2), at(0, 0.1, 0), col, MET)
		for k = 0, 2 do
			T("Lacing", V(2.16 + pad * 2, 0.06, 1.22 + pad * 2), at(0, 0.56 - k * 0.46, 0), shade(col, 0.5), LEA)
		end
		for k = 0, 1 do
			T("Stud", V(0.1, 0.1, 0.04), at(0, 0.33 - k * 0.46, FZ - 0.1) * rot(0, 0, 45), trimCol, MET)
		end
	elseif c == "carrier" then
		-- a plate carrier (the Association's field kit): plates front and back on a strap round
		-- the middle, three pouches and a patch in the trim colour
		T("Carrier", V(1.66, 1.3, 0.24), at(0, 0.2, FZ - 0.08), col)
		T("CarrierBack", V(1.66, 1.36, 0.2), at(0, 0.18, BZ + 0.07), col)
		T("CarrierBand", V(2.12 + pad * 2, 0.36, 1.16 + pad * 2), at(0, -0.32, 0), shade(col, 0.82))
		T("MagPouch", V(1.3, 0.4, 0.16), at(0, -0.2, FZ - 0.27), shade(col, 0.9))
		T("CarrierPatch", V(0.46, 0.22, 0.04), at(0.42, 0.62, FZ - 0.22), trim)
	end
	if set.trim and c and c ~= "mail" and c ~= "breast" and c ~= "carrier" and not set.tassets then
		T("PlateTrim", V(2.2 + pad * 2, 0.08, 1.26 + pad * 2), at(0, -0.8, 0), trimCol, trimMat)
	end
	if set.vest then
		T("Vest", V(2.06 + pad * 2, 1.7, 1.12 + pad * 2), at(0, 0.1, 0), col)
		for _, i in { -1, 1 } do
			T("Pouch" .. i, V(0.4, 0.34, 0.12), at(i * 0.55, -0.45, FZ - 0.12), shade(col, 0.8))
		end
		T("Patch", V(0.5, 0.26, 0.04), at(-0.5, 0.5, FZ - 0.13), trim, NEON)
	end
	if set.guard then
		T("ChestGuard", V(0.95, 0.95, 0.14), at(-0.5, 0.45, FZ - 0.07), col, LEA)
	end
	-- round the neck and over the shoulders
	if set.gorget then
		styled(T("Gorget", V(1.6, 0.4, 1.3 + pad * 2), at(0, 1.02, 0), shade(col, 0.9), if metal then MET else LEA), "gorget")
	end
	if set.fur then
		T("FurMantle", V(2.5 + pad * 2, 0.5, 1.5 + pad * 2), at(0, 0.98, 0.06), if luma(col) > 0.5 then FUR_DARK else FUR_LIGHT)
	end
	if set.mantle then
		local mc = if set.mantle == "feather" then shade(ctx.backCol, 0.9) else shade(ctx.col, 0.9)
		T("Mantle", V(2.36 + pad * 2, 0.56, 1.36 + pad * 2), at(0, 0.84, 0.02), mc)
		if set.mantle == "feather" then
			for k, x in { -0.8, 0, 0.8 } do
				styled(T("Feather", V(0.08, 0.9, 0.34), at(x, 0.48, BZ + 0.12) * rot(-12, 90, (k - 2) * 14), shade(mc, 1.1 - k * 0.05)), "feather_y")
			end
		else
			T("MantleTrim", V(2.4 + pad * 2, 0.08, 1.4 + pad * 2), at(0, 0.56, 0.02), trimCol, trimMat)
		end
	end
	-- the shoulders (one: the left only)
	local sh = set.shoulders
	if sh then
		local big = set.big or 1
		arms(function(A, o, side)
			if set.one and side ~= "Left" then
				return
			end
			local mat = if sh == "leather" or (sh == "layered" and not metal) then LEA else MET
			local pc = if mat == LEA then shade(col, 0.9) else col
			if sh == "leather" or sh == "round" then
				styled(A("Pauldron", V(1.24 * big, 0.48 * big, 1.24 * big), at(0.06 * o, 0.92, 0) * rot(0, 0, -12 * o), pc, mat), "pauldron_round")
			elseif sh == "plate" then
				A("Pauldron", V(1.3 * big, 0.5 * big, 1.3 * big), at(0.07 * o, 0.9, 0) * rot(0, 0, -13 * o), pc, mat)
			elseif sh == "layered" then
				styled(A("Pauldron", V(1.44 * big, 0.78 * big, 1.38 * big), at(0.1 * o, 0.76, 0) * rot(0, 0, -14 * o), pc, mat), "pauldron_layered")
			elseif sh == "winged" then
				styled(A("Pauldron", V(1.62 * big, 1.02 * big, 1.5 * big), at(0.16 * o, 0.92, 0.02) * rot(0, 0, -16 * o), pc, mat), "pauldron_winged")
			end
			if set.trim == "neon" and sh ~= "leather" and sh ~= "winged" then
				A("PauldronTrim", V(1.36 * big, 0.07, 1.36 * big), at(0.08 * o, if sh == "layered" then 0.4 else 0.68, 0) * rot(0, 0, -13 * o), trimCol, trimMat)
			end
			if (set.runes or 0) >= 4 then
				table.insert(runeAt, { A = A, cf = at(0.12 * o + o * 0.62 * big, 0.86, 0) * rot(0, 90 * o, 45) })
			end
		end)
	end
	-- the forearms (a gauntlet from the gloves covers them already)
	local gl = ctx.look.gloves or "none"
	local gauntleted = gl == "gauntlets" or gl == "claws" or gl == "rune_gauntlets" or gl == "shade_claws" or gl == "bracers"
	if set.bracers and not gauntleted and not ctx.top.bracers then
		arms(function(A)
			if set.bracers == "plate" then
				A("Vambrace", V(1.14, 0.8, 1.14), at(0, -0.38, 0), shade(col, 0.95), MET)
			elseif set.bracers == "rune" then
				A("Bracer", V(1.14, 0.66, 1.14), at(0, -0.42, 0), col, MET)
				A("BracerRune", V(1.16, 0.06, 1.16), at(0, -0.6, 0), trim, NEON)
			elseif set.bracers == "wrap" then
				for k = 0, 1 do
					A("ArmWrap", V(1.08, 0.08, 1.08), at(0, -0.3 - k * 0.26, 0) * rot(0, 0, if k == 0 then 7 else -7), shade(col, 0.9))
				end
			else
				A("Bracer", V(1.13, 0.6, 1.13), at(0, -0.46, 0), LEATHER, LEA)
			end
		end)
	end
	-- straps across the chest, knives on them
	if set.straps then
		T("StrapA", V(0.2, 2.4, 1.14 + pad * 2), at(0, 0, 0) * rot(0, 0, 38), shade(col, 0.6), LEA)
		if set.straps >= 2 then
			T("StrapB", V(0.2, 2.4, 1.14 + pad * 2), at(0, 0, 0) * rot(0, 0, -38), shade(col, 0.6), LEA)
			T("StrapRing", V(0.24, 0.24, 0.06), at(0, 0, FZ - 0.08) * rot(0, 0, 45), trim, if (set.runes or 0) > 0 then NEON else MET)
		end
	end
	if set.knives then
		for i = 0, 1 do
			T("Knife", V(0.06, 0.36, 0.06), at(0.24 + i * 0.18, 0.52 - i * 0.14, FZ - 0.14) * rot(0, 0, 38), STEEL, MET)
		end
	end
	-- (the outfit pass) cloth and plate that change the outline: a sash across the chest, a band
	-- on the arm, plates at the elbows, a holster on the leg, a tabard from the belt to the knees.
	-- The cloth is the back piece's colour (the set's second colour), its edge the trim
	local cloth = ctx.backCol
	if set.sash then
		T("SashWrap", V(0.3, 2.46, 1.18 + pad * 2), at(0, 0.02, 0) * rot(0, 0, -36), cloth)
		T("SashKnot", V(0.34, 0.3, 0.16), at(0.66, -0.58, FZ - 0.08) * rot(0, 0, 20), shade(cloth, 0.85))
		T("Sash", V(0.24, 0.86, 0.05), at(0.74, -1.06, FZ - 0.1) * rot(4, 0, 8), cloth)
	end
	if set.armband then
		on(ctx, parts["Left Arm"])("Armband", V(1.08, 0.2, 1.08), at(0, 0.42, 0), trim)
	end
	if set.elbows then
		arms(function(A, o)
			A("Couter", V(0.18, 0.5, 0.56), at(o * 0.55, -0.04, 0.04), shade(col, 0.92), if metal or set.chest == "carrier" then MET else LEA)
		end)
	end
	if set.holster then
		local L = on(ctx, parts["Right Leg"])
		L("ThighStrap", V(1.08, 0.12, 1.08), at(0, 0.5, 0), shade(LEATHER, 0.7), LEA)
		L("Holster", V(0.2, 0.62, 0.5), at(0.6, 0.3, 0), shade(col, 0.7), LEA)
	end
	if set.tabard then
		-- (named RobeTail: with the kit it's the cloth that swings)
		T("RobeTail", V(0.84, 1.5, 0.05), at(0, -1.5, FZ - 0.06) * rot(3, 0, 0), cloth)
		T("TabardEdge", V(0.88, 0.08, 0.07), at(0, -2.22, FZ - 0.1) * rot(3, 0, 0), trimCol, if set.trim == "neon" then FAB else trimMat)
		if set.tabard == "both" then
			T("RobeTail", V(0.84, 1.5, 0.05), at(0, -1.5, BZ + 0.06) * rot(-3, 0, 0), cloth)
			T("TabardEdge", V(0.88, 0.08, 0.07), at(0, -2.22, BZ + 0.1) * rot(-3, 0, 0), trimCol, if set.trim == "neon" then FAB else trimMat)
		end
	end
	-- the belt
	local b = set.belt
	if b == "obi" then
		-- a wide cloth belt, knotted at the side, its ends hanging
		T("Obi", V(2.16 + pad * 2, 0.42, 1.18 + pad * 2), at(0, -0.7, 0), cloth)
		T("ObiKnot", V(0.34, 0.3, 0.16), at(-0.62, -0.7, FZ - 0.1), shade(cloth, 0.85))
		T("Sash", V(0.2, 0.7, 0.05), at(-0.66, -1.16, FZ - 0.12) * rot(3, 0, -6), cloth)
	elseif b and not (b == "plain" and ctx.top.belt) then
		if b == "ornate" then
			styled(T("Belt", V(2.2 + pad * 2, 0.32, 1.2 + pad * 2), at(0, -0.74, 0), shade(col, 0.82), if metal then MET else LEA), "belt_ornate")
			T("BuckleGem", V(0.16, 0.16, 0.06), at(0, -0.74, -(0.6 + pad) - 0.08) * rot(0, 0, 45), trim, if set.trim == "neon" then NEON else MET)
		else
			T("Belt", V(2.12 + pad * 2, 0.2, 1.12 + pad * 2), at(0, -0.72, 0), shade(LEATHER, 0.7), LEA)
			T("Buckle", V(0.28, 0.24, 0.06), at(0, -0.72, FZ - 0.08), GOLD, MET)
		end
		if b == "pouches" then
			for _, o in { -1, 1 } do
				role(T("BeltPouch", V(0.4, 0.38, 0.22), at(o * 0.74, -0.88, FZ - 0.13), LEATHER, LEA), "belt_pouch")
			end
		elseif b == "book" then
			local hip = 1.06 + pad
			T("HipBook", V(0.16, 0.52, 0.42), at(hip + 0.08, -1.04, 0.06), shade(ctx.col, 0.7), LEA)
			T("HipBookSigil", V(0.04, 0.18, 0.18), at(hip + 0.17, -1.04, 0.06) * rot(45, 0, 0), trim, NEON)
		end
	end
	-- over the hips and down the legs
	if set.tassets == "cloth" then
		-- (the skirt's flaps: front and back, split at the sides)
		T("RobeTail", V(1.9, 0.9, 0.05), at(0, -1.38, FZ - 0.08) * rot(4, 0, 0), shade(cloth, 0.92))
		T("RobeTail", V(1.9, 0.9, 0.05), at(0, -1.38, BZ + 0.08) * rot(-4, 0, 0), shade(cloth, 0.92))
	elseif set.tassets then
		local tm = if set.tassets == "leather" then LEA else MET
		styled(T("Tassets", V(2.34 + pad * 2, 0.86, 1.34 + pad * 2), at(0, -1.24, 0), shade(col, 0.95), tm), "tassets")
		if set.tassets == "lamellar" then
			T("Lacing", V(2.38 + pad * 2, 0.06, 1.38 + pad * 2), at(0, -1.24, 0), shade(col, 0.5), LEA)
		end
	end
	if set.greaves or set.knees then
		legs(function(L)
			if set.greaves then
				styled(L("Greave", V(1.1, 1.06, 1.14), at(0, -0.4, -0.04), shade(col, 0.96), if set.greaves == "plate" then MET else LEA), "greave")
			else
				L("Knee", V(0.62, 0.42, 0.2), at(0, 0.02, -0.56), shade(col, 0.9), LEA)
			end
		end)
		if (set.runes or 0) >= 6 and set.greaves then
			legs(function(L)
				L("KneeRune", V(0.14, 0.14, 0.05), at(0, -0.04, -0.66) * rot(0, 0, 45), trim, NEON)
			end)
		end
	end
	-- the glow: runes inlaid in the plate, a burning heart, a holy sun
	local n = set.runes or 0
	local chest = { { 0, 0.5 }, { -0.5, 0.2 }, { 0.5, 0.2 }, { 0, -0.3 } }
	local onChest = math.min(n, 2) - (if set.core then 1 else 0)
	if set.core then
		styled(T("Gem", V(0.42, 0.42, 0.1), at(0, 0.48, (ctx.chestZ or FZ) - 0.02) * rot(0, 0, 45), trim, NEON), "core_rune")
	end
	for i = 1, onChest do
		local xy = chest[if set.core or set.sun then i + 1 else i]
		if xy then
			T("Rune", V(0.13, 0.13, 0.05), at(xy[1], xy[2], (ctx.chestZ or FZ) - 0.01) * rot(0, 0, 45), trim, NEON)
		end
	end
	for _, r in runeAt do
		r.A("Rune", V(0.05, 0.14, 0.14), r.cf, trim, NEON)
	end
	if set.sun then
		T("Sun", V(0.06, 0.6, 0.6), at(0, 0.4, (ctx.chestZ or FZ) - 0.02) * rot(0, 90, 0), GOLD, MET, CYL)
		if not set.core then
			T("SunCore", V(0.07, 0.32, 0.32), at(0, 0.4, (ctx.chestZ or FZ) - 0.04) * rot(0, 90, 0), trim, NEON, CYL)
		end
	end
end

-- ── armour over the clothes ──
local function armorOn(ctx: any)
	local a = ctx.look.armor or "none"
	if a == "none" then
		return
	end
	local parts, pad = ctx.parts, ctx.pad
	local col, trim = ctx.armorCol, ctx.trim
	local torso: BasePart = parts.Torso
	local T = on(ctx, torso)
	local FZ, BZ = -(0.5 + pad), 0.5 + pad
	local function arms(f: (A: any, o: number, side: string) -> ())
		for _, side in SKIN_SIDES do
			f(on(ctx, parts[side .. " Arm"]), sideOf(side), side)
		end
	end
	local function legs(f: (L: any, o: number) -> ())
		for _, side in SKIN_SIDES do
			f(on(ctx, parts[side .. " Leg"]), sideOf(side))
		end
	end
	-- (chest pieces and pendants sit on top of anything worn over the chest)
	if a ~= "pauldrons" and a ~= "single_pauldron" and a ~= "mage_bracers" and a ~= "archer_guard" and a ~= "cloak" and a ~= "harness" then
		ctx.chestZ = FZ - 0.14
	end
	local def = Looks.find("ARMOR", a)
	if def and def.set then
		tierArmor(ctx, def.set)
		return
	end
	local function cuirass(color: Color3, name: string?)
		T(name or "Cuirass", V(2.12 + pad * 2, 1.82, 1.18 + pad * 2), at(0, 0.08, 0), color, MET)
	end
	local function pauldron(A: any, o: number, color: Color3, big: number?)
		local s = big or 1
		A("Pauldron", V(1.3 * s, 0.5 * s, 1.3 * s), at(0.07 * o, 0.9, 0) * rot(0, 0, -13 * o), color, MET)
	end
	if a == "vest" then
		T("Vest", V(2.06 + pad * 2, 1.7, 1.12 + pad * 2), at(0, 0.1, 0), col)
		for i = -1, 1 do
			T("Pouch" .. i, V(0.4, 0.34, 0.12), at(i * 0.55, -0.45, FZ - 0.12), shade(col, 0.8))
		end
		T("Patch", V(0.5, 0.26, 0.04), at(-0.5, 0.5, FZ - 0.13), trim, NEON)
		T("VestCollar", V(1.6, 0.2, 1.2 + pad * 2), at(0, 0.98, 0), shade(col, 0.8))
	elseif a == "plate" or a == "heavy" then
		cuirass(col)
		T("Ridge", V(0.16, 1.7, 0.08), at(0, 0.08, FZ - 0.12), shade(col, 1.25), MET)
		arms(function(A, o)
			pauldron(A, o, col)
			if a == "heavy" then
				A("Vambrace", V(1.12, 0.9, 1.12), at(0, -0.4, 0), shade(col, 0.9), MET)
			end
		end)
		if a == "heavy" then
			legs(function(L)
				L("Tasset", V(1.1, 0.7, 1.14), at(0, 0.55, 0), col, MET)
			end)
		end
		T("Gem", V(0.24, 0.24, 0.06), at(0, 0.5, FZ - 0.16), trim, NEON)
	elseif a == "pauldrons" then
		arms(function(A, o)
			A("Pauldron", V(1.28, 0.46, 1.28), at(0.06 * o, 0.92, 0) * rot(0, 0, -14 * o), col, MET)
			A("PauldronTrim", V(1.3, 0.08, 1.3), at(0.06 * o, 0.7, 0) * rot(0, 0, -14 * o), trim, NEON)
		end)
		T("PauldronStrap", V(1.7, 0.12, 1.16 + pad * 2), at(0, 0.88, 0), LEATHER, LEA)
	elseif a == "single_pauldron" then
		arms(function(A, o, side)
			if side == "Left" then
				A("Pauldron", V(1.42, 0.56, 1.42), at(-0.1, 0.92, 0) * rot(0, 0, 16), col, MET)
				A("PauldronLame", V(1.36, 0.36, 1.36), at(-0.14, 0.58, 0) * rot(0, 0, 16), shade(col, 0.88), MET)
				A("PauldronTrim", V(1.44, 0.07, 1.44), at(-0.1, 0.66, 0) * rot(0, 0, 16), trim, NEON)
			end
		end)
		T("PauldronStrap", V(0.22, 2.5, 1.14 + pad * 2), at(0, 0, 0) * rot(0, 0, 40), LEATHER, LEA)
	elseif a == "harness" then
		T("StrapA", V(0.22, 2.4, 1.1 + pad * 2), at(0, 0, 0) * rot(0, 0, 38), col, LEA)
		T("StrapB", V(0.22, 2.4, 1.1 + pad * 2), at(0, 0, 0) * rot(0, 0, -38), col, LEA)
		T("Buckle", V(0.3, 0.3, 0.08), at(0, 0, FZ - 0.1), GOLD, MET)
		T("HarnessBelt", V(2.1 + pad * 2, 0.16, 1.1 + pad * 2), at(0, -0.8, 0), col, LEA)
	elseif a == "cloak" then
		T("Mantle", V(2.3 + pad * 2, 0.4, 1.3 + pad * 2), at(0, 0.9, 0), col)
		role(T("Cape", V(2.1 + pad * 2, 2.8, 0.1), at(0, -0.4, BZ + 0.12), col), "cape_skinned")
		T("Clasp", V(0.26, 0.26, 0.08), at(0.6, 0.85, FZ - 0.12), trim, NEON)
	elseif a == "breastplate" then
		T("Cuirass", V(1.9, 1.5, 0.3), at(0, 0.22, FZ - 0.08), col, MET)
		T("Ridge", V(0.12, 1.4, 0.08), at(0, 0.22, FZ - 0.24), shade(col, 1.25), MET)
		T("PlateStrap", V(2.08 + pad * 2, 0.14, 1.08 + pad * 2), at(0, -0.4, 0), LEATHER, LEA)
		T("PlateTrim", V(1.92, 0.08, 0.32), at(0, -0.5, FZ - 0.08), trim)
	elseif a == "chainmail" then
		T("MailShirt", V(2.08 + pad * 2, 2.0, 1.08 + pad * 2), at(0, 0, 0), STEEL, MET)
		T("MailSkirt", V(2.16 + pad * 2, 0.7, 1.16 + pad * 2), at(0, -1.3, 0), shade(STEEL, 0.94), MET)
		T("MailBelt", V(2.12 + pad * 2, 0.18, 1.12 + pad * 2), at(0, -0.8, 0), LEATHER, LEA)
		arms(function(A)
			A("MailSleeve", V(1.08, 1.0, 1.08), at(0, 0.48, 0), STEEL, MET)
		end)
		T("Coif", V(1.5, 0.3, 1.2 + pad * 2), at(0, 1.02, 0.02), shade(STEEL, 0.9), MET)
	elseif a == "leather_armor" or a == "shadow_leather" then
		local dark = a == "shadow_leather"
		T("Cuirass", V(2.1 + pad * 2, 1.7, 1.14 + pad * 2), at(0, 0.12, 0), col, LEA)
		if not dark then
			T("LeatherBand", V(2.12 + pad * 2, 0.08, 1.16 + pad * 2), at(0, 0.2, 0), shade(col, 0.7), LEA)
		end
		arms(function(A, o, side)
			if side == "Left" or dark then
				A("Pauldron", V(1.2, 0.4, 1.2), at(0.05 * o, 0.92, 0) * rot(0, 0, -12 * o), shade(col, 0.9), LEA)
			end
			if dark then
				A("Bracer", V(1.12, 0.6, 1.12), at(0, -0.45, 0), col, LEA)
			end
		end)
		if dark then
			T("StrapA", V(0.16, 2.4, 1.18 + pad * 2), at(0, 0, 0) * rot(0, 0, 36), shade(col, 0.6), LEA)
			T("Rune", V(0.14, 0.14, 0.05), at(-0.42, 0.42, FZ - 0.12) * rot(0, 0, 45), trim, NEON)
		end
	elseif a == "archer_guard" then
		T("ChestGuard", V(0.95, 0.95, 0.14), at(-0.5, 0.45, FZ - 0.07), col, LEA)
		T("GuardStrap", V(0.18, 2.5, 1.14 + pad * 2), at(0, 0, 0) * rot(0, 0, -38), shade(col, 0.7), LEA)
		arms(function(A, o, side)
			if side == "Left" then
				A("ArmGuard", V(1.14, 0.8, 1.14), at(0, -0.38, 0), col, LEA)
				A("ArmGuardTrim", V(1.16, 0.06, 1.16), at(0, -0.02, 0), trim)
			end
		end)
	elseif a == "mage_bracers" then
		arms(function(A, o)
			A("Bracer", V(1.14, 0.7, 1.14), at(0, -0.42, 0), col, MET)
			A("BracerRune", V(1.16, 0.06, 1.16), at(0, -0.6, 0), trim, NEON)
			A("BracerGem", V(0.06, 0.18, 0.18), at(o * 0.58, -0.42, 0) * rot(45, 0, 0), trim, NEON)
		end)
	elseif a == "brigandine" then
		T("Brigandine", V(2.1 + pad * 2, 1.76, 1.14 + pad * 2), at(0, 0.1, 0), col)
		for r = 0, 1 do
			for _, k in { -1, 1 } do
				T("Rivet", V(0.09, 0.09, 0.04), at(k * 0.5, 0.45 - r * 0.6, FZ - 0.09), GOLD, MET)
			end
		end
		T("BrigandineCollar", V(1.5, 0.24, 1.2 + pad * 2), at(0, 0.98, 0), shade(col, 0.8))
		for _, x in { -0.5, 0.5 } do
			T("Tasset", V(0.9, 0.6, 0.1), at(x, -1.2, FZ - 0.08) * rot(5, 0, 0), shade(col, 0.9))
		end
		arms(function(A, o)
			pauldron(A, o, STEEL, 0.92)
		end)
	elseif a == "scale" or a == "dragon_scale" then
		local dragon = a == "dragon_scale"
		cuirass(col)
		for k, y in { 0.56, 0.04, -0.48 } do
			T("ScaleRow", V(2.16 + pad * 2, 0.44, 1.22 + pad * 2), at(0, y, 0) * rot(-4, 0, 0), shade(col, 0.82 + (k % 2) * 0.14), MET)
		end
		arms(function(A, o)
			pauldron(A, o, shade(col, 0.9), if dragon then 1.08 else 0.96)
			if dragon then
				A("Horn", V(0.18, 0.62, 0.18), at(0.36 * o, 1.3, 0.12) * rot(-20, 0, -30 * o), BONE)
			end
		end)
		if dragon then
			T("Gem", V(0.3, 0.3, 0.06), at(0, 0.5, FZ - 0.16) * rot(0, 0, 45), trim, NEON)
			T("Gorget", V(1.5, 0.3, 1.24 + pad * 2), at(0, 1.02, 0), shade(col, 0.75), MET)
		end
	elseif a == "full_plate" or a == "holy_plate" then
		local holy = a == "holy_plate"
		local edge = if holy then GOLD else shade(col, 1.25)
		cuirass(col)
		T("Ridge", V(0.14, 1.7, 0.08), at(0, 0.08, FZ - 0.12), edge, MET)
		T("Gorget", V(1.5, 0.32, 1.24 + pad * 2), at(0, 1.02, 0), shade(col, 0.85), MET)
		for k, y in { -1.0, -1.28 } do
			T("Fauld" .. k, V(2.16 + pad * 2 + k * 0.06, 0.3, 1.22 + pad * 2 + k * 0.06), at(0, y, 0), shade(col, 0.95 - k * 0.05), MET)
		end
		arms(function(A, o)
			pauldron(A, o, col, 1.06)
			A("Vambrace", V(1.12, 0.8, 1.12), at(0, -0.36, 0), shade(col, 0.92), MET)
			if holy then
				A("PauldronTrim", V(1.4, 0.06, 1.4), at(0.07 * o, 0.68, 0) * rot(0, 0, -13 * o), GOLD, MET)
			end
		end)
		if holy then
			T("Sun", V(0.06, 0.6, 0.6), at(0, 0.35, FZ - 0.14) * rot(0, 90, 0), GOLD, MET, CYL)
			T("SunCore", V(0.07, 0.32, 0.32), at(0, 0.35, FZ - 0.16) * rot(0, 90, 0), trim, NEON, CYL)
		else
			T("Gem", V(0.24, 0.24, 0.06), at(0, 0.5, FZ - 0.16) * rot(0, 0, 45), trim, NEON)
		end
	elseif a == "spiked" then
		cuirass(col)
		T("Ridge", V(0.16, 1.7, 0.08), at(0, 0.08, FZ - 0.12), shade(col, 0.7), MET)
		arms(function(A, o)
			local p = A("Pauldron", V(1.34, 0.56, 1.34), at(0.08 * o, 0.92, 0) * rot(0, 0, -14 * o), col, MET)
			role(p, "pauldron_spiked")
			for _, k in { -1, 1 } do
				covered(A("Spike", V(0.16, 0.56, 0.16), at(0.2 * o, 1.3, k * 0.3) * rot(0, 0, -30 * o), STEEL, MET), "Pauldron")
			end
		end)
		T("Gem", V(0.26, 0.26, 0.06), at(0, 0.5, FZ - 0.16) * rot(0, 0, 45), trim, NEON)
	elseif a == "bone" then
		for k = 0, 3 do
			T("Rib", V(1.7 - math.abs(k - 1.5) * 0.12, 0.12, 0.1), at(0, 0.6 - k * 0.32, FZ - 0.07), BONE)
		end
		T("Sternum", V(0.16, 1.2, 0.12), at(0, 0.15, FZ - 0.1), shade(BONE, 0.9))
		T("BoneStrap", V(0.18, 2.4, 1.12 + pad * 2), at(0, 0, 0) * rot(0, 0, 38), LEATHER, LEA)
		arms(function(A, o)
			A("Skull", V(0.8, 0.8, 0.8), at(0.12 * o, 1.05, 0), BONE, nil, BALL)
			A("Horn", V(0.16, 0.5, 0.16), at(0.4 * o, 1.42, 0) * rot(0, 0, -40 * o), shade(BONE, 0.85))
		end)
	end
end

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

-- ── on the face and round the neck ──
local function extraOn(ctx: any)
	local e = ctx.look.extra or "none"
	local parts = ctx.parts
	local head: BasePart = parts.Head
	local H = HEAD / 2
	local dark = Color3.fromRGB(22, 22, 26)
	local trim = ctx.trim
	local K = on(ctx, head)
	local T = on(ctx, parts.Torso)
	local FZ = -(0.5 + ctx.pad)
	if e == "glasses" or e == "shades" then
		-- (on the round face: the lenses on the eyes, the frame's bar round the curve over them)
		for _, s in { -1, 1 } do
			K("Lens", V(0.285, 0.19, 0.035), faceAt(s * EYE_U, EYE_Y, 0.06), if e == "shades" then dark else Color3.fromRGB(200, 220, 240), GLASS).Transparency = if e == "shades" then 0 else 0.6
		end
		facePanels(K, "Bridge", .89, 0.05, 0.05, 0.14, 0.06, dark, SMOOTH, 5)
	elseif e == "round_glasses" then
		for _, s in { -1, 1 } do
			K("Lens", V(0.03, 0.255, 0.255), faceAt(s * EYE_U, EYE_Y, 0.06) * rot(0, 90, 0), Color3.fromRGB(210, 225, 240), GLASS, CYL).Transparency = 0.6
			-- (a thin gold loop round the lens, the kit's loop, just behind it on the face)
			styled(K("LensRim", V(0.02, .285, .285), faceAt(s * EYE_U, EYE_Y, 0.035) * rot(0, 90, 0), GOLD, MET, CYL), "loop_x")
		end
		facePanels(K, "Bridge", .89, 0.04, 0.04, 0.17, 0.06, GOLD, MET, 5)
	elseif e == "visor" then
		-- (round the face to its mounts at the temples)
		seeThrough(facePanels(K, "Visor", HEAD * 0.96, 0.26, 0.06, 0.02, 0.08, trim:Lerp(Color3.new(0.1, 0.1, 0.12), 0.4), GLASS, 5), 0.45)
		for _, s in { -1, 1 } do
			K("VisorMount", V(0.12, 0.2, 0.3), at(s * (H + 0.04), 0.02, -0.4), dark)
		end
	elseif e == "mask" then
		facePanels(K, "Mask", HEAD * 0.77, 0.41, 0.08, -0.3, 0.04, Color3.fromRGB(30, 30, 34), nil, 3)
	elseif e == "headband" then
		fitAs(K("Band", V(HEAD + 0.06, 0.16, HEAD + 0.06), at(0, 0.32, 0), trim), "ring")
		fitAs(K("BandTail", V(0.14, 0.5, 0.04), at(0.12, 0.1, H + 0.06) * rot(0, 0, 14), trim), nil, "Band")
	elseif e == "earpiece" then
		-- (no ears: a small comm unit on the side of the head, its light on)
		fitAs(K("CommUnit", V(0.1, 0.24, 0.2), at(H + 0.03, -0.02, 0.05), dark, SMOOTH), "spot")
		fitAs(K("CommLight", V(0.04, 0.06, 0.06), at(H + 0.09, 0.04, 0.05), trim, NEON), nil, "CommUnit")
	elseif e == "headset" then
		archBand(K, "HeadsetBand", "HeadsetCup", H + 0.07, 9, 0.08, 0.14, dark, SMOOTH)
		fitAs(K("HeadsetCup", V(0.14, 0.4, 0.4), at(H + 0.06, 0, 0), dark, SMOOTH), "spot")
		fitAs(K("MicBoom", V(0.04, 0.04, 0.6), at(H + 0.02, -0.3, -0.36) * rot(0, -12, 0), dark, SMOOTH), nil, "HeadsetCup")
	elseif e == "scarf" then
		T("Scarf", V(1.5, 0.36, 1.3), at(0, 1.05, 0), trim)
		role(T("Scarf", V(0.34, 0.9, 0.1), at(0.4, 0.5, FZ - 0.12), trim), "scarf_skinned")
	elseif e == "gaiter" then
		T("Gaiter", V(1.34, 0.36, 1.16), at(0, 1.1, 0), shade(trim, 0.6))
	elseif e == "cap" then
		fitAs(K("Cap", V(HEAD + 0.12, 0.4, HEAD + 0.12), at(0, H - 0.02, 0), dark), "lid")
		fitAs(K("Brim", V(HEAD * 0.9, 0.08, 0.6), at(0, H - 0.18, -H - 0.2), dark), "lid")
	elseif e == "beanie" then
		fitAs(K("Beanie", V(HEAD + 0.12, 0.6, HEAD + 0.12), at(0, H - 0.1, 0), trim), "lid")
		fitAs(K("BeanieFold", V(HEAD + 0.16, 0.18, HEAD + 0.16), at(0, H - 0.34, 0), shade(trim, 0.85)), "ring")
	elseif e == "eyepatch" then
		K("Patch", V(0.34, 0.3, 0.05), faceAt(EYE_U, 0.0, 0.05), dark)
		fitAs(K("PatchStrap", V(HEAD + 0.06, 0.05, HEAD + 0.06), at(0, 0.14, 0) * rot(0, 0, -14), dark), "ring")
	elseif e == "bandage" then
		K("Bandage", V(0.3, 0.2, 0.04), faceAt(-0.3, -0.16, 0.03), Color3.fromRGB(244, 236, 220))
	elseif e == "choker" then
		T("Choker", V(1.0, 0.14, 0.9), at(0, 1.04, 0), dark)
		T("ChokerGem", V(0.12, 0.12, 0.06), at(0, 1.0, -0.47), trim, NEON)
	elseif e == "earrings" then
		-- (no ears: a gold pin in the hair at each side of the head)
		for _, s in { -1, 1 } do
			fitAs(K("JewelStud", V(0.12, 0.12, 0.12), at(s * (H + 0.04), 0.12, -0.04), GOLD, MET, BALL), "ear")
			fitAs(K("JewelPin", V(0.05, 0.3, 0.05), at(s * (H + 0.02), 0.2, -0.04) * rot(0, 0, -s * 35), GOLD, MET), nil, "JewelStud")
		end
	elseif e == "crystal_earring" then
		-- (a mana crystal on a pin in the hair, at the side of the head)
		fitAs(K("JewelPin", V(0.05, 0.12, 0.05), at(H + 0.03, 0.08, 0.02), GOLD, MET), "ear")
		fitAs(K("JewelCrystal", V(0.1, 0.3, 0.1), at(H + 0.05, 0.26, 0.02) * rot(0, 45, -20), trim, NEON), nil, "JewelPin")
	elseif e == "ear_cuffs" then
		-- (metal cuffs round a lock of hair at the side of the head)
		for k = 0, 1 do
			fitAs(K("JewelCuff", V(0.06, 0.1, 0.14), at(H + 0.03, 0.22 - k * 0.16, 0.04), Color3.fromRGB(210, 212, 220), MET), "ear")
		end
	elseif e == "monocle" then
		K("Monocle", V(0.32, 0.32, 0.03), faceAt(EYE_U, 0.0, 0.06), Color3.fromRGB(210, 230, 250), GLASS).Transparency = 0.55
		K("MonocleRim", V(0.36, 0.05, 0.04), faceAt(EYE_U, 0.17, 0.06), GOLD, MET)
		K("MonocleChain", V(0.03, 0.5, 0.03), faceAt(0.42, -0.26, 0.03) * rot(0, 0, 15), GOLD, MET)
	elseif e == "half_mask" then
		-- (cloth over the lower face: round without the kit, the kit's half mask with it)
		styled(K("HalfMask", V(HEAD * 0.96, 0.56, 0.3), at(0, -0.3, -H + 0.04), Color3.fromRGB(40, 40, 46), LEA), "mask_half")
		-- (a short lit line across the front of the mask, on its curve)
		K("MaskLine", V(0.5, 0.04, 0.05), faceAt(0, -0.22, 0.12), trim, NEON)
	elseif e == "demon_mask" then
		styled(K("DemonMask",V(HEAD*.94,.48,.31),at(0,-.32,-H+.035),Color3.fromRGB(102,29,39),LEA),"mask_half")
		for _, s in { -1, 1 } do
			K("Fang", V(0.08, 0.18, 0.04), faceAt(s * 0.16, -0.46, 0.11), BONE)
		end
		facePanels(K, "MaskLine", HEAD * 0.6, 0.04, 0.11, -0.2, 0.06, trim, NEON, 3)
	elseif e == "face_veil" then
		-- (light cloth over the mouth, round like the half mask)
		styled(K("Veil", V(HEAD * 0.94, 0.48, 0.26), at(0, -0.33, -H + 0.05), trim:Lerp(WHITE, 0.6), FAB), "mask_half")
		fitAs(K("VeilBand", V(HEAD + 0.06, 0.05, HEAD + 0.06), at(0, -0.08, 0), GOLD, MET), "ring")
	elseif e == "respirator" then
		facePanels(K, "Respirator", 0.66, 0.42, 0.14, -0.32, 0.07, Color3.fromRGB(40, 42, 46), nil, 3)
		for _, s in { -1, 1 } do
			-- (a filter at each cheek, standing out from it)
			K("Filter", V(0.2, 0.26, 0.26), faceAt(s * 0.42, -0.38, 0.12) * rot(0, 90, 0), Color3.fromRGB(70, 74, 80), nil, CYL)
		end
	elseif e == "medical" then
		facePanels(K, "Medical", HEAD * 0.8, 0.42, 0.06, -0.3, 0.03, Color3.fromRGB(236, 240, 244), nil, 3)
		for _, s in { -1, 1 } do
			K("MaskLoop", V(0.04, 0.04, HEAD * 0.6), at(s * (H + 0.01), -0.12, -0.25), Color3.fromRGB(236, 240, 244))
		end
	elseif e == "nose_band" then
		-- (a plaster across the middle of the face)
		K("FaceTape", V(0.36, 0.1, 0.04), at(0, -0.12, -H - 0.03), Color3.fromRGB(244, 236, 220))
	elseif e == "necklace" then
		T("Chain", V(1.3, 0.05, 1.06), at(0, 0.98, 0) * rot(-10, 0, 0), GOLD, MET)
		T("Pendant", V(0.2, 0.2, 0.06), at(0, 0.55, FZ - 0.09) * rot(0, 0, 45), trim, NEON)
		T("PendantRim", V(0.26, 0.26, 0.05), at(0, 0.55, FZ - 0.07) * rot(0, 0, 45), GOLD, MET)
	elseif e == "bead_necklace" then
		T("Chain", V(1.3, 0.05, 1.06), at(0, 0.98, 0) * rot(-10, 0, 0), Color3.fromRGB(80, 50, 30))
		for k = -2, 2 do
			T("Bead", V(0.16, 0.16, 0.16), at(k * 0.16, 0.66 + math.abs(k) * 0.12, FZ - 0.08), Color3.fromRGB(110, 70, 40), WOOD, BALL)
		end
	elseif e == "dog_tags" then
		T("Chain", V(1.3, 0.04, 1.06), at(0, 0.98, 0) * rot(-10, 0, 0), STEEL, MET)
		T("Tag", V(0.18, 0.26, 0.03), at(-0.04, 0.48, FZ - 0.06) * rot(0, 0, 8), STEEL, MET)
		T("Tag", V(0.18, 0.26, 0.03), at(0.08, 0.44, FZ - 0.08) * rot(0, 0, -6), shade(STEEL, 1.1), MET)
	elseif e == "lanyard" then
		for _, o in { -1, 1 } do
			T("Lanyard", V(0.08, 0.9, 0.03), at(o * 0.2, 0.62, FZ - 0.05) * rot(0, 0, o * 14), trim)
		end
		T("IdCard", V(0.34, 0.44, 0.03), at(0, 0.0, FZ - 0.07), WHITE)
		T("IdStripe", V(0.34, 0.1, 0.035), at(0, 0.14, FZ - 0.075), trim)
	end
end

-- ── headwear ───────────────────────────────────────────────────────────────
local function headwearOn(ctx: any)
	local look = ctx.look
	local hw = look.headwear or "none"
	if hw == "none" then
		return
	end
	local head: BasePart = ctx.parts.Head
	local H = HEAD / 2
	local trim = ctx.trim
	local armor = ctx.armorCol
	local cloth = ctx.col
	local dark = Color3.fromRGB(26, 26, 30)
	local K = on(ctx, head)
	-- (a hat's crown and brim: they close over the head, and R6Rig.fitHead keeps the hair under them)
	local function hat(name, size, cf, color, material, shape)
		return fitAs(K(name, size, cf, color, material or FAB, shape), "lid")
	end
	local function ring(p: BasePart): BasePart
		return fitAs(p, "ring")
	end
	local up = rot(0, 0, 90) -- (a cylinder stood on its end)
	-- an open-face shell: the back three quarters of the head and the top (the face stays out
	-- in front of it; the kit's open helms and hoods fit this box)
	local function openShell(name: string, color: Color3, material: Enum.Material, grow: number, depth: number?): BasePart
		local d = depth or 0.8
		return K(name, V(HEAD + grow, HEAD + grow * 0.8, HEAD * d), at(0, grow * 0.3, H - HEAD * d / 2 + 0.1), color, material)
	end
	if hw == "hood" or hw == "cowl" then
		local deep = hw == "cowl"
		local hc = shade(cloth, if deep then 0.7 else 0.9)
		role(openShell("Hood", hc, FAB, if deep then 0.4 else 0.3, if deep then 0.9 else 0.8), "hood_cowl")
		local z = if deep then -H + 0.1 else -H + 0.2
		-- (the lip round the face: the kit's hood has its own rolled edge)
		covered(K("HoodLip", V(HEAD + 0.42, 0.2, 0.26), at(0, H + 0.08, z), shade(hc, 0.85), FAB), "Hood")
		for _, x in { -1, 1 } do
			covered(K("HoodLip", V(0.2, HEAD + 0.1, 0.26), at(x * (H + 0.12), -0.02, z), shade(hc, 0.85), FAB), "Hood")
		end
		if deep then
			K("CowlShade", V(HEAD + 0.2, 0.14, 0.06), at(0, H - 0.02, -H - 0.02), shade(hc, 0.4), FAB)
			on(ctx, ctx.parts.Torso)("CowlDrape", V(2.0 + ctx.pad * 2, 0.5, 1.4 + ctx.pad * 2), at(0, 0.86, 0.04), hc, FAB)
		end
	elseif hw == "raid_helmet" then
		-- (a round open shell, the kit's helm; the visor round the face's curve)
		openShell("HelmShell", armor, MET, 0.18)
		seeThrough(facePanels(K, "Visor", HEAD * 0.94, 0.34, 0.06, 0.36, 0.08, trim:Lerp(Color3.new(0.1, 0.1, 0.12), 0.5), GLASS, 3), 0.35)
		facePanels(K, "VisorStrip", HEAD * 0.94, 0.04, 0.07, 0.52, 0.08, trim, NEON, 3)
		K("HelmetBrim", V(HEAD + 0.26, 0.1, 0.3), at(0, H - 0.02, -H + 0.04), shade(armor, 0.85), MET)
	elseif hw == "knight_helm" then
		K("Helm", V(HEAD + 0.16, HEAD + 0.16, HEAD + 0.16), at(0, 0.02, 0), armor, MET)
		K("Slit", V(HEAD * 0.72, 0.08, 0.04), at(0, 0.1, -H - 0.1), dark)
		K("VisorRidge", V(0.12, HEAD * 0.8, 0.06), at(0, -0.05, -H - 0.1), shade(armor, 1.2), MET)
		for k = -2, 2 do
			K("Breath", V(0.05, 0.16, 0.04), at(k * 0.12, -0.3, -H - 0.1), dark)
		end
		K("Crest", V(0.12, 0.26, HEAD + 0.1), at(0, H + 0.2, 0), trim, NEON)
	elseif hw == "horned_helm" or hw == "winged_helm" or hw == "half_helm" or hw == "spiked_helm" or hw == "kabuto" then
		local shellPart = openShell(if hw == "half_helm" or hw == "kabuto" or hw == "spiked_helm" then "HelmShell" else "Helm", armor, MET, 0.22)
		local by = shellPart.Name
		K("BrowBand", V(HEAD + 0.26, 0.18, 0.22), at(0, 0.46, -H + 0.1), shade(armor, 1.15), MET)
		if hw == "horned_helm" then
			role(shellPart, "helm_horned")
			K("HelmBar", V(0.12, 0.5, 0.06), at(0, 0.24, -H - 0.04), armor, MET)
			for _, x in { -1, 1 } do
				covered(K("Horn", V(0.22, 0.6, 0.22), at(x * (H + 0.18), H, 0) * rot(0, 0, -40 * x), Color3.fromRGB(232, 222, 200)), by)
				covered(K("HornTip", V(0.14, 0.45, 0.14), at(x * (H + 0.42), H + 0.38, 0) * rot(0, 0, -12 * x), Color3.fromRGB(240, 234, 216)), by)
			end
		elseif hw == "winged_helm" then
			role(shellPart, "helm_winged")
			for _, x in { -1, 1 } do
				for k = 0, 1 do
					covered(K("Wing", V(0.08, 0.7 - k * 0.14, 0.3), at(x * (H + 0.16), 0.34 + k * 0.12, 0.14 + k * 0.26) * rot(-34 - k * 22, 0, -x * (24 + k * 8)), if k == 0 then WHITE else shade(WHITE, 0.88), MET), by)
				end
			end
		elseif hw == "half_helm" then
			for _, x in { -1, 1 } do
				K("CheekGuard", V(0.14, 0.62, 0.5), at(x * (H + 0.08), -0.18, -0.22), armor, MET)
			end
			K("HelmRim", V(HEAD + 0.3, 0.08, HEAD + 0.1), at(0, 0.36, 0.1), shade(armor, 0.8), MET)
		elseif hw == "spiked_helm" then
			for k = -2, 2 do
				K("Spike", V(0.12, 0.42, 0.12), at(0, H + 0.36, k * 0.24 + 0.1) * rot(k * 8, 0, 0), STEEL, MET)
			end
			K("HelmBar", V(0.12, 0.44, 0.06), at(0, 0.26, -H - 0.04), armor, MET)
		elseif hw == "kabuto" then
			-- the neck guard flaring out, the turnbacks and a crescent crest
			K("Shikoro", V(HEAD + 0.6, 0.5, 0.1), at(0, -0.12, H + 0.22) * rot(-30, 0, 0), shade(armor, 0.9), MET)
			for _, x in { -1, 1 } do
				K("Shikoro", V(0.1, 0.5, HEAD * 0.9), at(x * (H + 0.24), -0.12, 0.12) * rot(0, 0, x * 24), shade(armor, 0.85), MET)
				K("Fukigaeshi", V(0.12, 0.3, 0.3), at(x * (H + 0.18), 0.32, -0.42), trim, MET)
				K("Crest", V(0.06, 0.62, 0.06), at(x * 0.2, H + 0.24, -H + 0.04) * rot(0, 0, x * -26), GOLD, MET)
			end
			K("HelmRim", V(HEAD + 0.36, 0.08, HEAD + 0.2), at(0, 0.38, 0.06), trim, MET)
		end
	elseif hw == "assassin_wrap" then
		-- (a round wrap, the kit's hood, a little snugger than a hood: any closer and the round head
		-- shows through its brow; the cloth over the face round its curve)
		role(openShell("Wrap", shade(cloth, 0.7), FAB, 0.26), "hood_cowl")
		facePanels(K, "WrapFace", HEAD * 0.92, 0.52, 0.08, -0.3, 0.04, shade(cloth, 0.7), FAB, 3)
		role(K("WrapTail", V(0.3, 1.2, 0.06), at(0.2, -0.6, H + 0.12) * rot(10, 0, 8), shade(cloth, 0.7), FAB), "scarf_skinned")
	elseif hw == "hardhat" then
		K("HardHat", V(HEAD + 0.2, 0.46, HEAD + 0.2), at(0, H + 0.06, 0), Color3.fromRGB(240, 180, 40))
		K("HardBrim", V(HEAD + 0.46, 0.08, HEAD + 0.46), at(0, H - 0.15, 0), Color3.fromRGB(230, 170, 30))
		K("Lamp", V(0.24, 0.18, 0.1), at(0, H + 0.04, -H - 0.12), Color3.fromRGB(255, 250, 220), NEON)
	elseif hw == "mage_hat" then
		local m = shade(cloth, 0.85)
		hat("HatBrim", V(0.08, 2.5, 2.5), at(0, H - 0.05, 0) * up, m, FAB, CYL)
		hat("HatBand", V(0.18, 1.32, 1.32), at(0, H + 0.06, 0) * up, trim, NEON, CYL)
		hat("HatCone1", V(0.5, 1.26, 1.26), at(0, H + 0.3, 0) * up, m, FAB, CYL)
		hat("HatCone2", V(0.5, 0.86, 0.86), at(0, H + 0.75, 0.1) * rot(-10, 0, 0) * up, m, FAB, CYL)
		hat("HatCone3", V(0.5, 0.48, 0.48), at(0, H + 1.15, 0.28) * rot(-25, 0, 0) * up, m, FAB, CYL)
	elseif hw == "sedge_hat" then
		local straw = Color3.fromRGB(200, 170, 110)
		hat("HatBrim", V(0.08, 2.7, 2.7), at(0, H + 0.02, 0) * up, straw, FAB, CYL)
		hat("HatCone1", V(0.24, 1.9, 1.9), at(0, H + 0.14, 0) * up, shade(straw, 0.95), FAB, CYL)
		hat("HatCone2", V(0.24, 1.2, 1.2), at(0, H + 0.34, 0) * up, shade(straw, 0.9), FAB, CYL)
		hat("HatCone3", V(0.2, 0.5, 0.5), at(0, H + 0.52, 0) * up, shade(straw, 0.85), FAB, CYL)
		for _, x in { -1, 1 } do
			fitAs(K("HatString", V(0.03, 0.9, 0.03), at(x * (H + 0.02), -0.2, -0.1), dark), "ear")
		end
	elseif hw == "gat" then
		local black = Color3.fromRGB(20, 20, 24)
		hat("GatBrim", V(0.04, 2.5, 2.5), at(0, H + 0.04, 0) * up, black, FAB, CYL).Transparency = 0.25
		hat("GatCrown", V(0.62, 0.86, 0.86), at(0, H + 0.36, 0) * up, black, FAB, CYL).Transparency = 0.15
		hat("GatBand", V(0.1, 0.88, 0.88), at(0, H + 0.1, 0) * up, shade(black, 1.6), FAB, CYL)
		for _, x in { -1, 1 } do
			fitAs(K("GatString", V(0.05, 1.0, 0.05), at(x * (H + 0.02), -0.2, -0.05), Color3.fromRGB(140, 90, 60)), "ear")
		end
	elseif hw == "bucket_hat" then
		hat("BucketCrown", V(HEAD + 0.14, 0.44, HEAD + 0.14), at(0, H + 0.04, 0), trim)
		hat("BucketBrim", V(0.08, HEAD + 0.9, HEAD + 0.9), at(0, H - 0.2, 0) * up, shade(trim, 0.85), FAB, CYL)
	elseif hw == "beret" then
		hat("Beret", V(0.26, HEAD + 0.42, HEAD + 0.42), at(-0.1, H + 0.02, 0.05) * rot(0, 0, -8) * up, trim, FAB, CYL)
		hat("BeretNub", V(0.12, 0.12, 0.12), at(-0.06, H + 0.18, 0.05), shade(trim, 0.8), FAB, BALL)
	elseif hw == "fur_hat" then
		hat("FurCrown", V(HEAD + 0.14, 0.42, HEAD + 0.14), at(0, H + 0.08, 0), trim)
		hat("FurBand", V(HEAD + 0.3, 0.3, HEAD + 0.3), at(0, H - 0.16, 0.02), FUR_LIGHT)
		for _, x in { -1, 1 } do
			-- (the flaps hanging at the sides: round discs of fur flat to the head, the kit's soft
			-- disc; a smaller one over each, up under the band, so the flap runs up into the hat)
			K("HatFlap", V(0.16, 0.58, 0.58), at(x * (H + 0.07), -0.1, 0.08), FUR_LIGHT, FAB, CYL)
			K("HatFlap", V(0.15, 0.46, 0.46), at(x * (H + 0.065), 0.14, 0.06), FUR_LIGHT, FAB, CYL)
		end
	elseif hw == "officer_cap" then
		hat("CapCrown", V(0.36, 1.58, 1.58), at(0, H + 0.12, 0.04) * up, cloth, FAB, CYL)
		hat("CapBand", V(0.16, 1.4, 1.4), at(0, H - 0.08, 0.02) * up, shade(cloth, 0.6), FAB, CYL)
		K("CapVisor", V(1.0, 0.06, 0.46), at(0, H - 0.16, -H - 0.08) * rot(14, 0, 0), dark, GLASS)
		K("CapBadge", V(0.2, 0.2, 0.05), at(0, H + 0.05, -0.74) * rot(0, 0, 45), GOLD, MET)
		K("CapCord", V(0.9, 0.05, 0.05), at(0, H - 0.08, -0.7), GOLD, MET)
	elseif hw == "feather_cap" then
		hat("CapCrown", V(HEAD + 0.12, 0.38, HEAD + 0.12), at(0, H + 0.04, 0), shade(cloth, 0.8))
		hat("CapBrim", V(HEAD + 0.1, 0.06, 0.4), at(0, H - 0.14, -H - 0.14) * rot(10, 0, 0), shade(cloth, 0.7))
		K("Feather", V(0.06, 1.0, 0.26), at(0.52, H + 0.36, 0.3) * rot(-30, 0, -20), trim)
		K("FeatherQuill", V(0.04, 0.6, 0.04), at(0.48, H + 0.2, 0.2) * rot(-30, 0, -20), WHITE)
	elseif hw == "circlet" then
		ring(K("Circlet", V(HEAD + 0.06, 0.08, HEAD + 0.06), at(0, 0.36, 0), Color3.fromRGB(220, 186, 96), MET))
		fitAs(K("CircletGem", V(0.14, 0.14, 0.05), at(0, 0.36, -H - 0.05) * rot(0, 0, 45), trim, NEON), nil, "Circlet")
	elseif hw == "tiara" then
		ring(K("Tiara", V(HEAD + 0.06, 0.08, HEAD + 0.06), at(0, 0.42, 0), Color3.fromRGB(214, 220, 232), MET))
		fitAs(K("TiaraPeak", V(0.26, 0.26, 0.05), at(0, 0.56, -H - 0.04) * rot(0, 0, 45), Color3.fromRGB(214, 220, 232), MET), nil, "Tiara")
		fitAs(K("TiaraGem", V(0.12, 0.12, 0.06), at(0, 0.56, -H - 0.06) * rot(0, 0, 45), trim, NEON), nil, "Tiara")
		for _, x in { -1, 1 } do
			fitAs(K("TiaraPeak", V(0.14, 0.14, 0.05), at(x * 0.3, 0.5, -H - 0.04) * rot(0, 0, 45), Color3.fromRGB(214, 220, 232), MET), nil, "Tiara")
		end
	elseif hw == "crown" then
		ring(role(K("Crown", V(HEAD + 0.12, 0.32, HEAD + 0.12), at(0, H + 0.04, 0), GOLD, MET), "crown"))
		for k = 0, 3 do
			local a = math.rad(k * 90)
			fitAs(covered(K("CrownPoint", V(0.2, 0.36, 0.2), at(math.sin(a) * 0.6, H + 0.36, -math.cos(a) * 0.6) * rot(0, -k * 90, 45), GOLD, MET), "Crown"), nil, "Crown")
		end
		fitAs(K("CrownGem", V(0.16, 0.16, 0.06), at(0, H + 0.04, -H - 0.1) * rot(0, 0, 45), trim, NEON), nil, "Crown")
	elseif hw == "spectral_crown" then
		for k = 0, 6 do
			local a = math.rad(k * 360 / 7)
			fitAs(K("Shard", V(0.12, 0.5, 0.12), at(math.sin(a) * 0.72, H + 0.46, -math.cos(a) * 0.72) * rot(0, k * 360 / 7, math.sin(a) * 10), trim, NEON), "float").Transparency = 0.15
		end
	elseif hw == "halo" then
		for k = 0, 7 do
			local a = math.rad(k * 45)
			fitAs(K("Halo", V(0.46, 0.07, 0.1), at(math.cos(a) * 0.58, H + 0.5, math.sin(a) * 0.58) * rot(0, -k * 45 + 90, 0), trim:Lerp(WHITE, 0.4), NEON), "float")
		end
	elseif hw == "horns" then
		for _, x in { -1, 1 } do
			K("Horn", V(0.24, 0.6, 0.24), at(x * 0.42, H + 0.16, -0.05) * rot(-10, 0, -22 * x), Color3.fromRGB(40, 36, 40))
			K("HornTip", V(0.14, 0.42, 0.14), at(x * 0.56, H + 0.6, 0.05) * rot(-25, 0, -8 * x), shade(trim, 0.8))
		end
	elseif hw == "festival_mask" then
		ring(K("MaskStrap", V(HEAD + 0.08, 0.06, HEAD + 0.08), at(0, 0.34, 0) * rot(0, 0, -6), dark))
		fitAs(K("FestivalMask", V(0.12, 0.78, 0.66), at(H + 0.1, 0.12, 0.12) * rot(0, 0, -6), WHITE), nil, "MaskStrap")
		fitAs(K("MaskPaint", V(0.13, 0.08, 0.4), at(H + 0.11, 0.24, 0.12), Color3.fromRGB(200, 40, 50)), nil, "MaskStrap")
		fitAs(K("MaskPaint", V(0.13, 0.3, 0.06), at(H + 0.11, -0.06, 0.12), Color3.fromRGB(200, 40, 50)), nil, "MaskStrap")
	elseif hw == "ribbon" then
		fitAs(K("RibbonKnot", V(0.16, 0.18, 0.1), at(0, H - 0.04, H + 0.12), shade(trim, 0.8)), "spot")
		for _, x in { -1, 1 } do
			fitAs(K("RibbonLoop", V(0.42, 0.3, 0.08), at(x * 0.24, H - 0.04, H + 0.1) * rot(0, 0, x * -16), trim), nil, "RibbonKnot")
			fitAs(K("Sash", V(0.12, 0.6, 0.05), at(x * 0.12, H - 0.4, H + 0.12) * rot(0, 0, x * 10), trim), nil, "RibbonKnot")
		end
	elseif hw == "healer_veil" then
		local veil = Color3.fromRGB(244, 244, 248)
		fitAs(K("VeilTop", V(HEAD + 0.14, 0.12, HEAD + 0.14), at(0, H + 0.03, 0), veil, FAB), "lid")
		ring(K("VeilBand", V(HEAD + 0.08, 0.1, HEAD + 0.08), at(0, 0.4, 0), trim))
		fitAs(K("VeilBack", V(HEAD + 0.2, 1.5, 0.08), at(0, -0.22, H + 0.07), veil, FAB), nil, "VeilBand").Transparency = 0.12
	elseif hw == "bandana" then
		ring(K("Bandana", V(HEAD + 0.06, 0.22, HEAD + 0.06), at(0, 0.34, 0), trim, FAB))
		for _, x in { -1, 1 } do
			fitAs(K("BandanaTail", V(0.18, 0.42, 0.05), at(x * 0.12, 0.08, H + 0.08) * rot(0, 0, 18 * x), trim, FAB), nil, "Bandana")
		end
	elseif hw == "goggles" then
		ring(K("GoggleStrap", V(HEAD + 0.06, 0.1, HEAD + 0.06), at(0, 0.44, 0), dark))
		for _, x in { -1, 1 } do
			fitAs(K("Goggle", V(0.36, 0.26, 0.12), faceAt(x * EYE_U, 0.46, 0.07), trim, GLASS), nil, "GoggleStrap").Transparency = 0.2
		end
	elseif hw == "headphones" then
		archBand(K, "PhoneBand", "PhoneCup", H + 0.09, 9, 0.12, 0.22, dark)
		for _, x in { -1, 1 } do
			fitAs(K("PhoneCup", V(0.2, 0.48, 0.48), at(x * (H + 0.09), 0, 0), dark), "spot")
			fitAs(K("PhoneRing", V(0.21, 0.3, 0.3), at(x * (H + 0.1), 0, 0), trim, NEON), nil, "PhoneCup")
		end
	elseif hw == "hairpin" then
		-- (tucked above the ear, at the side: so it meets the hair there, R6Rig.fitHead's side band)
		fitAs(K("Hairpin", V(0.12, 0.36, 0.12), at(0.46, 0.42, -0.08) * rot(0, 0, -30), trim, NEON), "spot")
		fitAs(K("HairpinBead", V(0.14, 0.14, 0.14), at(0.56, 0.58, -0.08), GOLD, MET, BALL), nil, "Hairpin")
	-- (gear tiers) helms with a crest, great helms, peaked hoods, circlets, a mitre, a pointed hat
	elseif hw == "crested_helm" or hw == "champion_helm" then
		local champ = hw == "champion_helm"
		styled(openShell("Helm", armor, MET, 0.26, 0.86), "helm_crested")
		K("BrowBand", V(HEAD + 0.3, 0.16, 0.24), at(0, 0.44, -H + 0.12), shade(armor, 1.2), MET)
		styled(K("Crest", V(0.2, 0.62, HEAD + 0.3), at(0, H + 0.3, 0.12), if champ then trim else shade(armor, 0.7), FAB), "hair_crest")
		if champ then
			for _, x in { -1, 1 } do
				K("CheekGuard", V(0.14, 0.56, 0.5), at(x * (H + 0.12), -0.16, -0.2), armor, MET)
			end
			K("CircletGem", V(0.16, 0.16, 0.06), at(0, 0.44, -H - 0.04) * rot(0, 0, 45), trim, NEON)
		end
	elseif hw == "war_crown" then
		ring(styled(K("Crown", V(HEAD + 0.22, 0.62, HEAD + 0.22), at(0, H + 0.12, 0), GOLD:Lerp(armor, 0.25), MET), "crown_spiked"))
		for _, x in { -1, 1 } do
			fitAs(styled(K("Horn", V(0.26, 0.8, 0.26), at(x * (H + 0.14), H + 0.2, 0.08) * rot(-12, 0, -34 * x), Color3.fromRGB(46, 40, 44)), "horn_y"), nil, "Crown")
		end
		fitAs(K("CrownGem", V(0.2, 0.2, 0.07), at(0, H + 0.02, -H - 0.14) * rot(0, 0, 45), trim, NEON), nil, "Crown")
	elseif hw == "great_helm" or hw == "bastion_helm" or hw == "aegis_helm" then
		styled(K("Helm", V(HEAD + 0.22, HEAD + 0.26, HEAD + 0.22), at(0, 0.05, 0), armor, MET), "helm_great")
		local glow = hw ~= "great_helm"
		K("Slit", V(HEAD * 0.7, 0.07, 0.05), at(0, 0.08, -H - 0.12), if glow then trim else dark, if glow then NEON else nil)
		K("VisorRidge", V(0.12, HEAD * 0.7, 0.06), at(0, -0.08, -H - 0.12), shade(armor, 1.2), MET)
		if hw == "bastion_helm" then
			styled(K("Crest", V(0.2, 0.6, HEAD + 0.2), at(0, H + 0.34, 0.1), trim, FAB), "hair_crest")
		elseif hw == "aegis_helm" then
			for _, x in { -1, 1 } do
				styled(K("Wing", V(0.1, 1.0, 0.5), at(x * (H + 0.2), 0.42, 0.2) * rot(-38, 0, -x * 26), WHITE:Lerp(armor, 0.3), MET), "feather_y")
			end
			K("CircletGem", V(0.18, 0.18, 0.06), at(0, 0.52, -H - 0.12) * rot(0, 0, 45), trim, NEON)
		end
	elseif hw == "peaked_hood" or hw == "shade_hood" or hw == "feather_hood" then
		-- (a black cloth still shows its folds: a little lighter than the coat)
		local hc = if luma(cloth) < 0.12 then cloth:Lerp(Color3.fromRGB(70, 70, 84), 0.45) else shade(cloth, 0.78)
		local hood = styled(openShell("Hood", hc, FAB, 0.38, 0.9), "hood_peaked")
		local _ = hood
		covered(K("HoodLip", V(HEAD + 0.44, 0.2, 0.26), at(0, H + 0.08, -H + 0.12), shade(hc, 0.85), FAB), "Hood")
		if hw == "shade_hood" then
			styled(K("HalfMask", V(HEAD * 0.96, 0.56, 0.3), at(0, -0.3, -H + 0.04), shade(cloth, 0.45), LEA), "mask_half")
			K("MaskLine", V(0.5, 0.04, 0.05), faceAt(0, -0.06, 0.12), trim, NEON)
		elseif hw == "feather_hood" then
			for k, x in { -0.2, 0.05 } do
				styled(K("Feather", V(0.08, 0.8, 0.3), at(H + 0.12, 0.3 + k * 0.1, x + 0.3) * rot(-24 - k * 10, 0, -26), if k == 1 then trim else shade(trim, 0.8)), "feather_y")
			end
		end
	elseif hw == "pointed_hat" then
		-- (the kit's pointed hat; without it, the stacked cones stand in)
		local m = shade(cloth, 0.85)
		local stand = {
			hat("HatBrim", V(0.08, 2.5, 2.5), at(0, H - 0.05, 0) * up, m, FAB, CYL),
			hat("HatCone1", V(0.5, 1.26, 1.26), at(0, H + 0.3, 0) * up, m, FAB, CYL),
			hat("HatCone2", V(0.5, 0.86, 0.86), at(0, H + 0.75, 0.1) * rot(-10, 0, 0) * up, m, FAB, CYL),
			hat("HatCone3", V(0.5, 0.48, 0.48), at(0, H + 1.15, 0.28) * rot(-25, 0, 0) * up, m, FAB, CYL),
		}
		kitPiece(ctx, head, "PointedHat", V(2.6, 1.9, 2.6), at(0, H + 0.62, 0.12), m, FAB, "hat_pointed", stand)
		hat("HatBand", V(HEAD + 0.18, 0.16, HEAD + 0.18), at(0, H + 0.02, 0), trim, FAB)
	elseif hw == "ornate_circlet" or hw == "star_crown" or hw == "leaf_circlet" or hw == "dawn_crown" then
		local metalCol = if hw == "leaf_circlet" then Color3.fromRGB(176, 140, 80) elseif hw == "star_crown" then Color3.fromRGB(214, 220, 232) else GOLD
		ring(styled(K("Circlet", V(HEAD + 0.12, 0.34, HEAD + 0.12), at(0, 0.36, 0.02), metalCol, MET), "circlet_ornate"))
		fitAs(K("CircletGem", V(0.15, 0.15, 0.06), at(0, 0.38, -H - 0.07) * rot(0, 0, 45), trim, NEON), nil, "Circlet")
		if hw == "star_crown" then
			for k = -1, 1 do
				fitAs(K("Shard", V(0.12, 0.5 - math.abs(k) * 0.1, 0.12), at(k * 0.36, H + 0.42 - math.abs(k) * 0.06, -0.42 + math.abs(k) * 0.12) * rot(0, 0, -k * 14), trim, NEON), nil, "Circlet").Transparency = 0.1
			end
		elseif hw == "leaf_circlet" then
			for k, x in { -1, 1 } do
				fitAs(styled(K("Leaf", V(0.08, 0.5, 0.26), at(x * (H + 0.06), 0.5, -0.1) * rot(0, 0, -x * 40), Color3.fromRGB(90, 170, 90), if k == 1 then NEON else FAB), "petal"), nil, "Circlet")
			end
		elseif hw == "dawn_crown" then
			fitAs(styled(K("HaloRing", V(1.5, 0.12, 1.5), at(0, H + 0.36, 0.5) * rot(-64, 0, 0), trim:Lerp(WHITE, 0.5), NEON), "halo_ring"), nil, "Circlet")
		end
	elseif hw == "mitre" then
		local m = Color3.fromRGB(244, 240, 228)
		fitAs(styled(K("Mitre", V(HEAD * 0.9, 1.15, HEAD * 0.74), at(0, H + 0.42, 0.04), m, FAB), "mitre"), "lid")
		fitAs(K("MitreBand", V(HEAD + 0.06, 0.14, HEAD + 0.06), at(0, H - 0.04, 0.02), GOLD, MET), "lid")
		K("CrossV", V(0.1, 0.5, 0.04), at(0, H + 0.4, -HEAD * 0.37 - 0.04), GOLD, MET)
		K("CrossH", V(0.32, 0.1, 0.04), at(0, H + 0.48, -HEAD * 0.37 - 0.04), GOLD, MET)
	end
end

-- ── on the back ────────────────────────────────────────────────────────────
local function backOn(ctx: any)
	local look = ctx.look
	local b = look.back or "none"
	local def = Looks.find("BACK", b)
	if b == "none" or not def or (ctx.civilian and def.combat) then
		return
	end
	local parts, pad = ctx.parts, ctx.pad
	local torso: BasePart = parts.Torso
	local T = on(ctx, torso)
	local col = ctx.backCol
	local trim = ctx.trim
	local Z = 0.5 + pad
	local FZ = -Z
	local fabric, leather, metal, wood = FAB, LEA, MET, WOOD
	local GRIP = Color3.fromRGB(30, 28, 30)
	local function straps(color: Color3)
		for _, x in { -0.5, 0.5 } do
			T("PackStrap", V(0.2, 1.9, 0.05), at(x, 0, FZ - 0.03), color, fabric)
		end
	end
	if b == "cape" then
		role(T("Cape", V(2.0 + pad * 2, 2.9, 0.1), at(0, -0.45, Z + 0.1) * rot(-6, 0, 0), col, fabric), "cape_skinned")
		T("CapeHem", V(2.0 + pad * 2, 0.1, 0.12), at(0, -1.86, Z + 0.25) * rot(-6, 0, 0), trim, fabric)
		for _, x in { -0.75, 0.75 } do
			T("CapeClasp", V(0.2, 0.2, 0.06), at(x, 0.9, FZ - 0.04), trim, NEON)
		end
	elseif b == "long_cape" then
		T("Mantle", V(2.4 + pad * 2, 0.3, 1.3 + pad * 2), at(0, 0.95, 0), col, fabric)
		role(T("Cape", V(2.3 + pad * 2, 4.6, 0.1), at(0, -1.25, Z + 0.14) * rot(-7, 0, 0), col, fabric), "cape_skinned")
		T("CapeHem", V(2.3 + pad * 2, 0.14, 0.12), at(0, -3.5, Z + 0.42) * rot(-7, 0, 0), trim, NEON)
		for _, x in { -0.8, 0.8 } do
			T("CapeClasp", V(0.24, 0.24, 0.06), at(x, 0.88, FZ - 0.06) * rot(0, 0, 45), GOLD, MET)
		end
	elseif b == "half_cape" then
		role(T("Cape", V(1.3, 2.5, 0.1), at(-0.45, -0.3, Z + 0.1) * rot(-6, 0, 4), col, fabric), "cape_skinned")
		on(ctx, parts["Left Arm"])("CapeShoulder", V(1.22, 0.5, 1.22), at(0, 0.8, 0), col, fabric)
		T("CapeHem", V(1.3, 0.1, 0.12), at(-0.53, -1.54, Z + 0.24) * rot(-6, 0, 4), trim, fabric)
		T("CapeCord", V(1.4, 0.06, 0.06), at(0, 0.7, FZ - 0.05) * rot(0, 0, 18), GOLD, MET)
	elseif b == "tattered" then
		role(T("Cape", V(2.0 + pad * 2, 2.4, 0.08), at(0, -0.25, Z + 0.1) * rot(-6, 0, 0), col, fabric), "cape_skinned")
		for k, len in { 0.9, 0.5, 1.1, 0.6, 0.8 } do
			T("Tatter", V(0.36, len, 0.07), at(-0.84 + (k - 1) * 0.42, -1.45 - len / 2, Z + 0.22) * rot(-6, 0, (k % 2) * 6 - 3), shade(col, 0.9), fabric)
		end
	elseif b == "hooded_cloak" or b == "hood_cloak" then
		local made = {
			T("Mantle", V(2.4 + pad * 2, 0.5, 1.36 + pad * 2), at(0, 0.84, 0.02), col, fabric),
			role(T("Cape", V(2.3 + pad * 2, 3.9, 0.1), at(0, -0.95, Z + 0.14) * rot(-5, 0, 0), col, fabric), "cape_skinned"),
			T("HoodDown", V(1.4, 0.78, 0.46), at(0, 0.74, Z + 0.3) * rot(-10, 0, 0), shade(col, 0.88), fabric),
		}
		T("CloakClasp", V(0.22, 0.22, 0.06), at(0, 0.88, FZ - 0.16) * rot(0, 0, 45), GOLD, MET)
		-- (the hood-up cloak, with the kit: the draped cloak over the shoulders and arms, open at the
		-- front, its hood up (the hair goes under it: R6Rig.build); under a hat or a helm, or with
		-- no kit, the hooded cloak with its hood down stands in)
		local hw = Looks.find("HEADWEAR", look.headwear)
		if b == "hood_cloak" and (not hw or hw.id == "none") then
			garmentOn(ctx, "cloak_hooded", "HoodedCloak", col, fabric, made)
		end
	elseif b == "fur_cape" then
		role(T("Cape", V(2.2 + pad * 2, 3.4, 0.1), at(0, -0.8, Z + 0.14) * rot(-5, 0, 0), col, fabric), "cape_skinned")
		T("FurMantle", V(2.5 + pad * 2, 0.5, 1.5 + pad * 2), at(0, 0.92, 0.04), FUR_LIGHT, fabric)
		for k, x in { -0.9, 0, 0.9 } do
			T("FurPuff" .. k, V(0.66, 0.66, 0.66), at(x, 1.05, Z + 0.1), FUR_LIGHT, fabric, BALL)
		end
	elseif b == "long_scarf" then
		T("Scarf", V(1.5, 0.38, 1.32), at(0, 1.06, 0), col, fabric)
		for k, x in { -0.25, 0.2 } do
			role(T("Scarf", V(0.36, 2.2 + k * 0.3, 0.08), at(x, -0.1 - k * 0.15, Z + 0.16) * rot(-8, 0, (k - 1.5) * 8), shade(col, 1 - k * 0.06), fabric), "scarf_skinned")
		end
		T("ScarfStripe", V(1.52, 0.06, 1.34), at(0, 1.06, 0), trim, fabric)
	elseif b == "quiver" then
		local q = at(0.42, 0.15, Z + 0.28) * rot(0, 0, -25)
		T("Quiver", V(0.46, 1.8, 0.46), q, col, leather)
		for k = -1, 1 do
			T("Arrow", V(0.05, 0.55, 0.05), q * at(k * 0.1, 1.15, 0), Color3.fromRGB(150, 110, 70), wood)
			T("Fletch", V(0.12, 0.2, 0.02), q * at(k * 0.1, 1.4, 0), trim, NEON)
		end
		T("QuiverStrap", V(0.16, 2.5, 0.05), at(0, 0, FZ - 0.04) * rot(0, 0, -38), shade(col, 0.7), leather)
	elseif b == "bow" then
		local bw = at(0, 0.1, Z + 0.16) * rot(0, 0, 30)
		for _, s in { -1, 1 } do
			T("BowLimb", V(0.14, 1.6, 0.12), bw * at(0.12, s * 0.8, 0) * rot(0, 0, s * 10), Color3.fromRGB(110, 76, 46), wood)
		end
		T("BowGrip", V(0.2, 0.36, 0.16), bw * at(0.04, 0, 0), GRIP, leather)
		T("BowString", V(0.03, 3.1, 0.03), bw * at(-0.12, 0, 0), WHITE)
		T("QuiverStrap", V(0.12, 2.5, 0.05), at(0, 0, FZ - 0.04) * rot(0, 0, 38), LEATHER, leather)
	elseif b == "spear" then
		local sp = at(0, 0.4, Z + 0.14) * rot(0, 0, -30)
		T("Staff", V(0.12, 5.4, 0.12), sp, Color3.fromRGB(110, 76, 46), wood)
		T("SpearHead", V(0.26, 0.6, 0.06), sp * at(0, 2.95, 0), STEEL, metal)
		T("SpearTassel", V(0.14, 0.3, 0.14), sp * at(0, 2.55, 0), trim, fabric)
	elseif b == "pack" then
		T("Pack", V(1.5, 1.5, 0.6), at(0, 0, Z + 0.32), col, fabric)
		T("PackFlap", V(1.52, 0.5, 0.62), at(0, 0.56, Z + 0.33), shade(col, 0.82), fabric)
		T("PackLight", V(0.3, 0.08, 0.04), at(0, 0.3, Z + 0.64), trim, NEON)
		straps(shade(col, 0.7))
	elseif b == "school_bag" then
		T("Pack", V(1.3, 1.4, 0.5), at(0, -0.05, Z + 0.27), col, fabric)
		T("PackPocket", V(1.0, 0.6, 0.14), at(0, -0.35, Z + 0.56), shade(col, 0.85), fabric)
		T("PackZip", V(1.0, 0.05, 0.05), at(0, -0.06, Z + 0.63), trim, metal)
		straps(shade(col, 0.7))
	elseif b == "medic_pack" then
		T("Pack", V(1.5, 1.5, 0.6), at(0, 0, Z + 0.32), col, fabric)
		-- (a green first-aid cross: a red cross on white is the Red Cross's own emblem)
		T("PackCrossV", V(0.22, 0.7, 0.04), at(0, 0.05, Z + 0.64), Color3.fromRGB(46, 160, 104))
		T("PackCrossH", V(0.7, 0.22, 0.04), at(0, 0.05, Z + 0.64), Color3.fromRGB(46, 160, 104))
		straps(shade(col, 0.7))
	elseif b == "guitar_case" then
		local g = at(0.1, 0.1, Z + 0.3) * rot(0, 0, -18)
		T("CaseBody", V(1.3, 1.6, 0.4), g * at(0, -0.6, 0), col, leather)
		T("CaseNeck", V(0.5, 1.6, 0.34), g * at(0, 0.95, 0), col, leather)
		T("CaseHandle", V(0.3, 0.1, 0.1), g * at(0.62, -0.4, 0), DARK)
		T("QuiverStrap", V(0.16, 2.5, 0.05), at(0, 0, FZ - 0.04) * rot(0, 0, -38), DARK, leather)
	elseif b == "sheath" then
		local sh = at(0, 0, Z + 0.12) * rot(0, 0, 35)
		T("Sheath", V(0.3, 3.0, 0.2), sh, col, leather)
		T("SheathTip", V(0.34, 0.24, 0.24), sh * at(0, -1.5, 0), GOLD, metal)
		T("Guard", V(0.7, 0.12, 0.26), sh * at(0, 1.56, 0), GOLD, metal)
		T("Hilt", V(0.18, 0.8, 0.18), sh * at(0, 2.02, 0), GRIP, leather)
		T("Pommel", V(0.2, 0.2, 0.2), sh * at(0, 2.46, 0), trim, NEON, BALL)
	elseif b == "twin_sheaths" then
		for _, s in { -1, 1 } do
			local sh = at(0, -0.1, Z + 0.12 + (s + 1) * 0.06) * rot(0, 0, 32 * s)
			T("Sheath", V(0.22, 2.2, 0.16), sh, col, leather)
			T("Guard", V(0.44, 0.1, 0.2), sh * at(0, 1.15, 0), GOLD, metal)
			T("Hilt", V(0.14, 0.6, 0.14), sh * at(0, 1.5, 0), GRIP, leather)
		end
		T("SheathBelt", V(0.16, 2.5, 1.16 + pad * 2), at(0, 0, 0) * rot(0, 0, -40), shade(col, 0.6), leather)
	elseif b == "greatsword" then
		local gs = at(0, 0.3, Z + 0.16) * rot(0, 0, 32)
		T("GreatBlade", V(0.6, 3.6, 0.1), gs * at(0, -0.4, 0), STEEL, metal)
		T("GreatFuller", V(0.12, 3.0, 0.11), gs * at(0, -0.2, 0), shade(STEEL, 0.75), metal)
		T("Guard", V(1.2, 0.18, 0.24), gs * at(0, 1.44, 0), shade(col, 0.9), metal)
		T("Hilt", V(0.2, 0.9, 0.2), gs * at(0, 1.98, 0), GRIP, leather)
		T("Pommel", V(0.26, 0.26, 0.26), gs * at(0, 2.48, 0), trim, NEON, BALL)
		T("QuiverStrap", V(0.16, 2.5, 0.05), at(0, 0, FZ - 0.04) * rot(0, 0, -38), LEATHER, leather)
	elseif b == "shield" then
		T("Shield", V(1.7, 2.1, 0.18), at(0, 0, Z + 0.18), col, metal)
		T("ShieldRim", V(1.8, 2.2, 0.12), at(0, 0, Z + 0.12), shade(col, 0.7), metal)
		T("ShieldBoss", V(0.5, 0.5, 0.12), at(0, 0.1, Z + 0.3) * rot(0, 0, 45), trim, NEON)
	elseif b == "round_shield" then
		T("Shield", V(0.18, 2.0, 2.0), at(0, 0, Z + 0.2) * rot(0, 90, 0), col, wood, CYL)
		T("ShieldRim", V(0.12, 2.12, 2.12), at(0, 0, Z + 0.16) * rot(0, 90, 0), STEEL, metal, CYL)
		T("ShieldBoss", V(0.2, 0.56, 0.56), at(0, 0, Z + 0.32) * rot(0, 90, 0), shade(STEEL, 1.15), metal, CYL)
		T("ShieldBand", V(1.9, 0.18, 0.04), at(0, 0, Z + 0.3), trim)
	elseif b == "tower_shield" then
		T("Shield", V(2.1, 3.3, 0.2), at(0, -0.35, Z + 0.2), col, metal)
		T("ShieldRim", V(2.22, 3.42, 0.12), at(0, -0.35, Z + 0.14), shade(col, 0.7), metal)
		T("ShieldBand", V(0.3, 3.2, 0.06), at(0, -0.35, Z + 0.32), trim, metal)
		T("ShieldBand", V(2.0, 0.3, 0.06), at(0, 0.25, Z + 0.32), trim, metal)
		T("ShieldBoss", V(0.5, 0.5, 0.1), at(0, 0.25, Z + 0.37) * rot(0, 0, 45), shade(trim, 1.2), NEON)
	elseif b == "staff" then
		local st = at(0, 0.3, Z + 0.12) * rot(0, 0, -28)
		T("Staff", V(0.16, 5, 0.16), st, Color3.fromRGB(110, 76, 46), wood)
		T("StaffOrb", V(0.5, 0.5, 0.5), st * at(0, 2.7, 0), trim, NEON, BALL)
		T("StaffClaw", V(0.3, 0.3, 0.3), st * at(0, 2.4, 0), GOLD, metal)
	elseif b == "scrolls" then
		local sc = at(0.2, 0.15, Z + 0.28) * rot(0, 0, -60)
		T("ScrollCase", V(1.7, 0.5, 0.5), sc, col, leather, CYL)
		for _, x in { -0.9, 0.9 } do
			T("ScrollCap", V(0.14, 0.56, 0.56), sc * at(x, 0, 0), trim, metal, CYL)
		end
		T("QuiverStrap", V(0.12, 2.5, 0.05), at(0, 0, FZ - 0.04) * rot(0, 0, 38), shade(col, 0.7), leather)
	elseif b == "grimoire" then
		T("Grimoire", V(0.9, 1.1, 0.34), at(-0.62, -1.1, Z + 0.08) * rot(0, 0, 8), col, leather)
		T("GrimoirePages", V(0.82, 1.0, 0.36), at(-0.58, -1.1, Z + 0.06) * rot(0, 0, 8), Color3.fromRGB(230, 220, 190))
		T("GrimoireSigil", V(0.3, 0.3, 0.05), at(-0.62, -1.08, Z + 0.26) * rot(0, 0, 53), trim, NEON)
		T("GrimoireChain", V(0.06, 0.6, 0.06), at(-0.66, -0.36, Z + 0.06), STEEL, metal)
		T("GrimoireBelt", V(2.12 + pad * 2, 0.14, 1.12 + pad * 2), at(0, -0.72, 0), shade(LEATHER, 0.7), leather)
	elseif b == "lantern" then
		local pole = at(0.3, 0.6, Z + 0.14) * rot(0, 0, -20)
		T("LanternPole", V(0.1, 3.0, 0.1), pole, Color3.fromRGB(110, 76, 46), wood)
		T("LanternHook", V(0.5, 0.08, 0.08), pole * at(-0.2, 1.48, 0), GOLD, metal)
		T("Lantern", V(0.44, 0.56, 0.44), pole * at(-0.44, 1.12, 0), GOLD, metal)
		T("LanternLight", V(0.32, 0.32, 0.32), pole * at(-0.44, 1.1, 0), trim:Lerp(WHITE, 0.5), NEON, BALL)
	elseif b == "crystal_crate" then
		T("Crate", V(1.6, 1.3, 0.9), at(0, -0.1, Z + 0.48), Color3.fromRGB(122, 90, 58), wood)
		for k, x in { -0.45, 0, 0.42 } do
			T("Crystal", V(0.28, 0.6, 0.28), at(x, 0.7, Z + 0.48) * rot(0, 30 * k, 12 * (k - 2)), Color3.fromRGB(120, 200, 255), NEON)
		end
		straps(Color3.fromRGB(70, 50, 34))
	elseif b == "banner" then
		T("BannerPole", V(0.1, 5.6, 0.1), at(0.6, 1.4, Z + 0.12), Color3.fromRGB(120, 90, 60), wood)
		T("Banner", V(1.4, 1.8, 0.05), at(-0.12, 3.2, Z + 0.12), col, fabric)
		T("BannerMark", V(0.5, 0.5, 0.06), at(-0.12, 3.25, Z + 0.12) * rot(0, 0, 45), trim, NEON)
		T("BannerTop", V(0.2, 0.2, 0.2), at(0.6, 4.25, Z + 0.12), GOLD, metal, BALL)
	elseif b == "mana_wings" or b == "shadow_wings" then
		local shadow = b == "shadow_wings"
		local wc = if shadow then shade(col, 0.6) else trim
		for _, x in { -1, 1 } do
			local upper = T("WingUpper", V(2.4, 1.5, 0.06), at(x * 1.45, 0.7, Z + 0.3) * rot(0, -18 * x, 24 * x), wc, if shadow then fabric else NEON)
			upper.Transparency = if shadow then 0.1 else 0.35
			local lower = T("WingLower", V(1.8, 0.9, 0.06), at(x * 1.15, -0.15, Z + 0.3) * rot(0, -18 * x, -14 * x), wc, if shadow then fabric else NEON)
			lower.Transparency = if shadow then 0.15 else 0.45
			if shadow then
				T("WingEdge", V(2.4, 0.08, 0.08), at(x * 1.5, 1.44, Z + 0.32) * rot(0, -18 * x, 24 * x), trim, NEON)
			end
		end
	-- (gear tiers) layered capes with glowing linings that swing with them, a shroud, feathers
	elseif b == "war_cape" or b == "rune_cape" or b == "star_cloak" or b == "shade_shroud" or b == "feather_cloak" or b == "dawn_cape" then
		local long = b ~= "rune_cape"
		local len = if b == "war_cape" or b == "star_cloak" then 4.6 elseif b == "rune_cape" then 3.0 else 4.0
		local lining = if b == "dawn_cape" then GOLD elseif b == "feather_cloak" then shade(col, 0.7) else trim
		local glowing = b ~= "feather_cloak"
		-- the lining: a cape between the body and the cape, a little bigger, so its edge shows in the
		-- trim's colour round the cape (and swings with it)
		local liner = role(T("Cape", V(2.3 + pad * 2 + 0.1, len + 0.14, 0.08), at(0, 0.9 - len / 2 - 0.12, Z + 0.08) * rot(-6, 0, 0), lining, if b == "dawn_cape" then MET else fabric), "cape_skinned")
		if b == "shade_shroud" then
			liner.Transparency = 0.2
		end
		role(T("Cape", V(2.3 + pad * 2, len, 0.1), at(0, 0.9 - len / 2 - 0.05, Z + 0.17) * rot(-6, 0, 0), col, fabric), "cape_skinned")
		if b == "war_cape" or b == "shade_shroud" then
			-- a shorter second layer over the first
			role(T("Cape", V(2.4 + pad * 2, len * 0.5, 0.1), at(0, 0.9 - len * 0.25, Z + 0.25) * rot(-5, 0, 0), shade(col, if b == "war_cape" then 0.7 else 1.2), fabric), "cape_skinned")
		end
		if long and b ~= "shade_shroud" then
			T("Mantle", V(2.4 + pad * 2, 0.34, 1.32 + pad * 2), at(0, 0.96, 0.02), if b == "feather_cloak" then shade(col, 0.8) else col, fabric)
		end
		if b == "feather_cloak" then
			for k, x in { -0.75, 0, 0.75 } do
				styled(T("Feather", V(0.08, 1.0, 0.36), at(x, 0.6, Z + 0.2) * rot(-8, 90, (k - 2) * 14), shade(col, 1.15 - (k % 2) * 0.15)), "feather_y")
			end
		elseif b == "star_cloak" then
			for k, xy in { { -0.6, 0.3 }, { 0.5, -0.2 }, { -0.2, -1.0 } } do
				T("Rune", V(0.14, 0.14, 0.05), at(xy[1], xy[2] + 0.4, Z + 0.3) * rot(0, 0, 45 + k * 10), trim:Lerp(WHITE, 0.4), NEON)
			end
		elseif b == "rune_cape" then
			-- (runes across the cape's shoulders, where it barely moves)
			for _, x in { -0.55, 0.55 } do
				T("Rune", V(0.16, 0.16, 0.05), at(x, 0.42, Z + 0.24) * rot(0, 0, 45), trim, NEON)
			end
		elseif b == "dawn_cape" then
			for _, x in { -1, 1 } do
				local wing = T("WingUpper", V(1.6, 1.0, 0.06), at(x * 1.15, 0.8, Z + 0.32) * rot(0, -18 * x, 26 * x), GOLD:Lerp(WHITE, 0.5), NEON)
				wing.Transparency = 0.3
			end
		end
		T("CapeClasp", V(0.26, 0.26, 0.06), at(0, 0.86, FZ - 0.08) * rot(0, 0, 45), if glowing then trim else GOLD, if glowing then NEON else MET)
	elseif b == "rune_ring" then
		local n = 8
		for k = 0, n - 1 do
			local a = math.rad(k * 360 / n)
			T("RuneRing", V(1.2, 0.08, 0.06), at(math.cos(a) * 1.5, 0.3 + math.sin(a) * 1.5, Z + 0.7) * rot(0, 0, k * 360 / n + 90), trim, NEON)
		end
		T("RuneMark", V(0.9, 0.9, 0.04), at(0, 0.3, Z + 0.72) * rot(0, 0, 45), trim, NEON).Transparency = 0.6
	end
end

-- ── accessories (Hunter/Accessories.luau): up to Accessories.MAX_WORN in eight slots (head, face,
-- neck, ears, wrists, hands, waist, back), each drawn at its spot. A second ring or bracer goes on
-- the left. No hands and no ears: a ring is worn at the arm's end (a band round it, its stone in
-- front), and the "ears" slot's jewels go in the hair at the sides of the head, in pairs. The main shape of each piece asks for a kit mesh (the eighth
-- set: ring_band, pendant_drop, medallion, chain_v, torc, goggles, mask_domino, visor_band; or the
-- gear's: circlet_ornate, leaf_crown, halo_ring, crystal_pendant, guild_badge...) and without the
-- kit is drawn round: balls, discs, rings and ellipsoids. Wardrobe pieces (gloves, masks, capes,
-- wings) are put on the look before it's dressed (R6Rig.build) and drawn with it. ──
local Accessories = Looks.Accessories
local function mirrorX(cf: CFrame): CFrame
	local x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 = cf:GetComponents()
	return CFrame.new(-x, y, z, r00, -r01, -r02, -r10, r11, r12, -r20, r21, r22)
end
-- a maker for one limb that mirrors every place to the left when `left`
local function onSide(ctx: any, limb: BasePart, left: boolean): (string, Vector3, CFrame, Color3, Enum.Material?, Enum.PartType?) -> BasePart
	local make = on(ctx, limb)
	return function(name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, shape: Enum.PartType?): BasePart
		return make(name, size, if left then mirrorX(cf) else cf, color, material, shape)
	end
end
-- an ellipsoid (a stand-in only: the kit hides it under its host's mesh)
local function oval(p: BasePart, host: string): BasePart
	local m = Instance.new("SpecialMesh")
	m.MeshType = Enum.MeshType.Sphere
	m.Parent = p
	return covered(p, host)
end
-- a cord between two points (in the limb's space): a thin rod, square to the line
local function cordAt(p0: Vector3, p1: Vector3): (CFrame, number)
	return CFrame.lookAt((p0 + p1) / 2, p1), (p1 - p0).Magnitude
end
local FACE_Y = -0.03 -- (the eyes' height on the head)
local function accessoryOn(ctx: any, a: any, n: number)
	if a.wear then
		return -- (a piece of the look: drawn with it)
	end
	local parts, pad = ctx.parts, ctx.pad
	local c = c3(a.color)
	local glow = if a.glow then c3(a.glow) else nil
	-- the modelled piece (Hunter/GarbSets.jewel), in its own colour, out on whatever is under it
	local pieces = if ctx.garb then GarbSets.jewel(a.spot, a.kind) else nil
	if pieces then
		local metal = a.spot ~= "waist" and a.kind ~= "ribbon" and a.kind ~= "beads" and a.kind ~= "wrap" and a.kind ~= "fur"
		local paints: any = {
			main = if metal then { color = c, reflect = 0.08 } else { color = c },
			gem = if glow then { color = glow, glow = true } else { color = shade(c, 1.35), reflect = 0.12 },
			trim = { color = glow or Color3.fromRGB(232, 184, 92) },
			gold = Garb.paint(ctx, "gold~m"), leather = Garb.paint(ctx, "leather"), dark = Garb.paint(ctx, "ink"), white = Garb.paint(ctx, "white"),
		}
		local out = if (a.spot == "neck" or a.spot == "chest") and a.kind ~= "torc" and a.kind ~= "choker" then math.min(0, (ctx.chestZ or -0.62) + 0.60) else 0
		for _, name in pieces do
			local d = Garb.info(name)
			if not d then continue end
			local where = if d.limb == "arm" then (if n > 1 then "Left Arm" elseif a.spot == "shoulder" then "Left Arm" else "Right Arm") elseif d.limb == "leg" then nil elseif d.limb == "head" then "Head" else "Torso"
			if d.limb == "arm" and a.kind == "mantle" or a.kind == "veil" and d.limb == "arm" or d.limb == "leg" then
				-- (what goes on both sides)
				local pair = if d.limb == "leg" then { "Left Leg", "Right Leg" } else { "Left Arm", "Right Arm" }
				for _, l in pair do Garb.put(ctx, parts[l], name, paints) end
			elseif where then
				Garb.put(ctx, parts[where], name, paints, { shift = Vector3.new(0, 0, out), fit = if d.limb == "head" then "stiff" else nil })
			end
		end
		return
	end
	local gem = glow or shade(c, 1.2)
	local gemMat = if glow then NEON else MET
	local left = n > 1
	local sfx = if left then "-2" else "" -- (the left one: MeshLibrary reads the name without it)
	local side = if left then "Left" else "Right"
	local T = on(ctx, parts.Torso)
	local R = onSide(ctx, parts[side .. " Arm"], left)
	local K = on(ctx, parts.Head)
	local H = HEAD / 2
	local FZ, BZ = -(0.5 + pad), 0.5 + pad
	local cz = ctx.chestZ or (FZ - 0.05)
	local k, s = a.kind, a.spot
	if s == "hand" then
		-- the ring: R6 has no hands, so it's worn at the arm's end, a thin band round it (the kit's
		-- band round the kit's forearm; as parts, round the block arm) with its stone in front
		local arm = parts[side .. " Arm"]
		local w = ctx.capW + 0.06
		local band = R("RingBand" .. sfx, V(1.08, 0.06, 1.08), at(0, -0.88, 0), c, MET)
		local stone = R("RingGem" .. sfx, V(0.15, 0.15, 0.15), at(0, -0.88, -0.56), gem, gemMat, BALL)
		kitPiece(ctx, arm, "Ring" .. sfx, V(w, 0.06, w), at(0, -0.88, 0), c, MET, "band", { band })
		kitPiece(ctx, arm, "RingStone" .. sfx, V(0.14, 0.14, 0.14), at(0, -0.88, -w / 2 - 0.03), gem, gemMat, "gem", { stone })
		if k == "signet" then
			local face = R("SignetFace" .. sfx, V(0.2, 0.2, 0.04), at(0, -0.88, -0.55), shade(c, 1.1), MET)
			kitPiece(ctx, arm, "SignetPlate" .. sfx, V(0.2, 0.2, 0.04), at(0, -0.88, -w / 2 - 0.02), shade(c, 1.1), MET, "plaque", { face })
		end
	elseif s == "ear" then
		-- (no ears: the "ears" slot's jewels go in the hair at the sides of the head, a pair)
		for _, o in { -1, 1 } do
			local x = o * (H + 0.04)
			local e = if o < 0 then "" else "R"
			-- (each sits on the hair: R6Rig.fitHead moves the first piece out to it, the rest with it)
			if k == "stud" then
				fitAs(K("JewelStud" .. e, V(0.12, 0.12, 0.12), at(x, 0.14, -0.04), c, MET, BALL), "ear")
			elseif k == "hoop" then
				-- (a ring clipped to the hair, hanging from its pin)
				fitAs(K("JewelPin" .. e, V(0.08, 0.08, 0.08), at(x, 0.16, 0.02), GOLD, MET, BALL), "ear")
				fitAs(styled(K("JewelHoop" .. e, V(0.06, 0.26, 0.26), at(x + o * 0.01, 0.0, 0.02), c, MET, CYL), "ring_band"), nil, "JewelPin" .. e)
				if glow then
					fitAs(K("JewelGem" .. e, V(0.08, 0.08, 0.08), at(x + o * 0.02, -0.13, 0.02), glow, NEON, BALL), nil, "JewelPin" .. e)
				end
			elseif k == "cuff" then
				-- (a cuff round a lock of hair)
				fitAs(styled(K("JewelCuff" .. e, V(0.06, 0.22, 0.22), at(x, 0.12, 0.06), c, MET, CYL), "loop_x"), "ear")
				fitAs(K("JewelGem" .. e, V(0.07, 0.07, 0.07), at(x + o * 0.03, 0.12, -0.02), gem, gemMat, BALL), nil, "JewelCuff" .. e)
			elseif k == "feather" then
				-- (tucked into the hair, standing up and back)
				fitAs(K("JewelStud" .. e, V(0.08, 0.08, 0.08), at(x, 0.12, 0.06), GOLD, MET, BALL), "ear")
				fitAs(K("JewelFeather" .. e, V(0.04, 0.44, 0.14), at(x, 0.32, 0.12) * rot(-16, 0, -8 * o), c), nil, "JewelStud" .. e)
			else -- a drop hanging from a pin in the hair
				fitAs(K("JewelHook" .. e, V(0.05, 0.12, 0.05), at(x, 0.12, 0.0), GOLD, MET), "ear")
				fitAs(styled(K("JewelDrop" .. e, V(0.11, 0.2, 0.11), at(x, -0.04, 0.0), gem, gemMat, BALL), "pendant_drop"), nil, "JewelHook" .. e)
			end
		end
	elseif s == "face" then
		local hz = function(x: number, y: number, out: number): CFrame
			local r = H
			local ang = math.asin(math.clamp(x / r, -0.95, 0.95))
			return CFrame.new(x, y, -math.sqrt(math.max(0, r * r - x * x)) - out) * CFrame.Angles(0, -ang, 0)
		end
		if k == "goggles" then
			local host = kitPiece(ctx, parts.Head, "Goggles", V(0.96, 0.32, 0.3), at(0, FACE_Y, -H - 0.06), c, MET, "goggles")
			for _, o in { -1, 1 } do
				covered(K("GoggleRim", V(0.12, 0.31, 0.31), hz(o * 0.235, FACE_Y, 0.04) * rot(0, 90, 0), c, MET, CYL), host.Name)
				local lens = K("GoggleLens", V(0.04, 0.24, 0.24), hz(o * 0.235, FACE_Y, 0.1) * rot(0, 90, 0), gem, GLASS, CYL)
				lens.Transparency = 0.35
				covered(lens, host.Name)
			end
			fitAs(covered(K("GoggleStrap", V(0.12, HEAD + 0.05, HEAD + 0.05), at(0, FACE_Y + 0.02, 0.02) * rot(0, 0, 90), shade(c, 0.6), LEA, CYL), host.Name), "ring")
		elseif k == "visor" then
			-- (the kit's head is flat in front, its face at -H: the band wraps it a little in
			-- front of the face, out to the temples)
			local host = kitPiece(ctx, parts.Head, "Visor", V(HEAD + 0.05, 0.24, 0.36), at(0, FACE_Y, -H - 0.075 + 0.18), c, MET, "visor_band")
			local band = fitAs(K("VisorBand", V(0.22, HEAD + 0.1, HEAD + 0.1), at(0, FACE_Y, 0) * rot(0, 0, 90), gem, gemMat, CYL), "ring")
			band.Transparency = if glow then 0.2 else 0
			covered(band, host.Name)
			fitAs(covered(K("VisorRim", V(0.05, HEAD + 0.12, HEAD + 0.12), at(0, FACE_Y + 0.12, 0) * rot(0, 0, 90), c, MET, CYL), host.Name), "ring")
		else -- domino: an eye mask (as parts, a ring round each eye and a bridge)
			-- (with the kit: over the flat face, its eye holes on the eyes)
			local host = kitPiece(ctx, parts.Head, "EyeMask", V(HEAD * 0.96, 0.36, 0.3), at(0, FACE_Y + 0.06, -H - 0.075 + 0.15), c, FAB, "mask_domino")
			for _, o in { -1, 1 } do
				oval(K("EyeMaskSide", V(0.4, 0.32, 0.05), hz(o * 0.25, FACE_Y + 0.01, -0.006) * rot(0, 0, o * -10), c, FAB), host.Name)
			end
			oval(K("EyeMaskBridge", V(0.2, 0.12, 0.06), hz(0, FACE_Y + 0.04, 0.0), c, FAB), host.Name)
			if glow then
				for _, o in { -1, 1 } do
					covered(K("EyeMaskEdge", V(0.16, 0.03, 0.04), hz(o * 0.37, FACE_Y + 0.13, 0.01) * rot(0, 0, o * 24), glow, NEON), host.Name)
				end
			end
		end
	elseif s == "neck" then
		local y = 0.42
		if k == "torc" or k == "choker" then
			-- a ring round the neck (as parts, a disc round the head's base whose rim shows) with
			-- its knobbed ends at the front (a choker: thinner, and one stone)
			local thick = if k == "torc" then 0.14 else 0.09
			local host = kitPiece(ctx, parts.Torso, if k == "torc" then "Torc" else "Choker", V(1.34, thick, 1.24), at(0, 1.07, 0.02), c, MET, "torc")
			covered(T(host.Name .. "Ring", V(thick, 1.34, 1.34), at(0, 1.07, 0.02) * rot(0, 0, 90), c, if k == "torc" then MET else FAB, CYL), host.Name)
			if k == "torc" then
				for _, o in { -1, 1 } do
					covered(T("TorcEnd", V(0.16, 0.16, 0.16), at(o * 0.17, 1.07, -0.63), shade(c, 1.15), MET, BALL), host.Name)
				end
			end
			if glow or k == "choker" then
				T("ChokerGem", V(0.12, 0.12, 0.12), at(0, 1.0, -0.66), gem, gemMat, BALL)
			end
			return
		end
		-- the chain round the neck and down the chest (as parts, two cords from the collar down to
		-- the pendant)
		local heavy = k == "chain"
		local host = kitPiece(ctx, parts.Torso, "NeckChain", V(1.36, 0.62, 1.14 + pad), at(0, 0.73, 0.0), if heavy then c else shade(c, 0.85), MET, "chain_v")
		local cordCol = if k == "talisman" or k == "fang" or k == "token" then Color3.fromRGB(60, 40, 30) else (if heavy then c else shade(c, 0.85))
		local cordMat = if k == "talisman" or k == "fang" or k == "token" then FAB else MET
		local w = if heavy then 0.08 else 0.045
		for _, o in { -1, 1 } do
			local cf, len = cordAt(Vector3.new(o * 0.36, 1.01, cz + 0.02), Vector3.new(o * 0.03, y + 0.17, cz - 0.01))
			covered(T("Cord", V(w, w, len), cf, cordCol, cordMat), host.Name)
		end
		if k == "amulet" or k == "chain" then
			styled(T("Pendant", V(0.32, 0.32, 0.07), at(0, y, cz - 0.04) * rot(0, 90, 0), c, MET, CYL), "medallion")
			T("PendantGem", V(0.17, 0.17, 0.17), at(0, y, cz - 0.08), gem, gemMat, BALL)
		elseif k == "fang" then
			styled(T("Fang", V(0.1, 0.34, 0.08), at(0, y - 0.02, cz - 0.04) * rot(0, 0, 10), c), "fang")
			if glow then
				T("FangGlow", V(0.06, 0.06, 0.06), at(0, y + 0.14, cz - 0.07), glow, NEON, BALL)
			end
		elseif k == "talisman" then
			T("Talisman", V(0.24, 0.4, 0.03), at(0, y - 0.04, cz - 0.04), Color3.fromRGB(236, 226, 196))
			T("TalismanMark", V(0.06, 0.3, 0.035), at(0, y - 0.04, cz - 0.05), if glow then glow else c, if glow then NEON else nil)
		elseif k == "holy" or k == "coin" or k == "token" or k == "locket" then
			styled(T("Pendant", V(if k == "locket" then 0.09 else 0.05, 0.34, 0.34), at(0, y, cz - 0.04) * rot(0, 90, 0), c, if k == "token" then WOOD else MET, CYL), "medallion")
			if k == "holy" or k == "locket" then
				T("PendantGem", V(0.12, 0.12, 0.12), at(0, y, cz - 0.1), gem, gemMat, BALL)
			end
		elseif k == "crystal" then
			-- a mana crystal in a little cage of metal
			local cr = kitPiece(ctx, parts.Torso, "CrystalPendant", V(0.24, 0.4, 0.16), at(0, y - 0.04, cz - 0.07), gem, if glow then NEON else GLASS, "crystal_pendant")
			oval(T("CrystalDrop", V(0.22, 0.4, 0.16), at(0, y - 0.04, cz - 0.07), gem, if glow then NEON else GLASS), cr.Name)
			T("PendantRim", V(0.2, 0.08, 0.08), at(0, y + 0.18, cz - 0.05), c, MET, CYL)
		elseif k == "key" then
			T("KeyBow", V(0.04, 0.2, 0.2), at(0, y + 0.08, cz - 0.04) * rot(0, 90, 0), c, MET, CYL)
			T("KeyShaft", V(0.05, 0.36, 0.04), at(0, y - 0.16, cz - 0.04), c, MET)
			T("KeyGlow", V(0.05, 0.1, 0.1), at(0, y + 0.08, cz - 0.07) * rot(0, 90, 0), gem, gemMat, CYL)
		end
	elseif s == "chest" then
		local x, y = 0.52, 0.5
		if k == "badge" then
			T("Badge", V(0.26, 0.32, 0.05), at(x, y, cz - 0.03), c, MET)
			T("BadgeStar", V(0.12, 0.12, 0.12), at(x, y + 0.02, cz - 0.06), gem, gemMat, BALL)
		elseif k == "ribbon" then
			T("RibbonKnot", V(0.15, 0.15, 0.15), at(x, y + 0.06, cz - 0.04), c, FAB, BALL)
			for _, o in { -1, 1 } do
				T("RibbonTail", V(0.1, 0.34, 0.04), at(x + o * 0.08, y - 0.12, cz - 0.03) * rot(0, 0, o * -18), c)
			end
		elseif k == "leaf" then
			T("Leaf", V(0.18, 0.36, 0.04), at(x, y, cz - 0.04) * rot(0, 0, 35), c, if glow then NEON else nil)
			T("LeafStem", V(0.03, 0.16, 0.04), at(x + 0.1, y - 0.18, cz - 0.03) * rot(0, 0, 35), STEEL, MET)
		elseif k == "sun" then
			T("Sun", V(0.04, 0.34, 0.34), at(x, y, cz - 0.04) * rot(0, 90, 0), c, MET, CYL)
			T("SunRays", V(0.56, 0.06, 0.04), at(x, y, cz - 0.03), c, MET)
			T("SunRays", V(0.06, 0.56, 0.04), at(x, y, cz - 0.03), c, MET)
			T("SunCore", V(0.05, 0.18, 0.18), at(x, y, cz - 0.07) * rot(0, 90, 0), gem, gemMat, CYL)
		elseif k == "guild" then
			-- a guild's shield-shaped badge with its gem
			styled(T("GuildBadge", V(0.34, 0.4, 0.06), at(x, y, cz - 0.03), c, MET), "guild_badge")
			T("BadgeStar", V(0.13, 0.13, 0.13), at(x, y + 0.04, cz - 0.07), gem, gemMat, BALL)
		elseif k == "medal" then
			T("MedalRibbon", V(0.16, 0.3, 0.04), at(x, y + 0.1, cz - 0.03), Color3.fromRGB(190, 40, 50))
			styled(T("Medal", V(0.04, 0.24, 0.24), at(x, y - 0.14, cz - 0.04) * rot(0, 90, 0), c, MET, CYL), "medallion")
		else -- brooch: a round setting and its stone
			styled(T("Brooch", V(0.06, 0.3, 0.3), at(x, y, cz - 0.03) * rot(0, 90, 0), c, MET, CYL), "medallion")
			T("BroochGem", V(0.17, 0.17, 0.17), at(x, y, cz - 0.07), gem, gemMat, BALL)
		end
	elseif s == "shoulder" then
		if k == "spaulder" then
			R("Pauldron", V(1.34, 0.48, 1.34), at(0.08, 0.9, 0) * rot(0, 0, -13), c, MET)
			R("PauldronTrim", V(1.36, 0.07, 1.36), at(0.08, 0.68, 0) * rot(0, 0, -13), gem, gemMat)
		elseif k == "mantle" then
			styled(R("MantleShoulder", V(1.24, 0.5, 1.24), at(0.04, 0.82, 0) * rot(0, 0, -8), c), "pauldron_round")
			role(T("Cape", V(1.2, 2.3, 0.08), at(0.5, -0.15, BZ + 0.14) * rot(-5, 0, -3), c), "cape_skinned")
			T("CapeHem", V(1.2, 0.08, 0.1), at(0.56, -1.3, BZ + 0.24) * rot(-5, 0, -3), gem, gemMat)
		elseif k == "stole" then
			T("StoleBand", V(1.56, 0.22, 1.24 + pad), at(0, 1.0, 0.02), c)
			for _, o in { -1, 1 } do
				T("Sash", V(0.22, 1.3, 0.05), at(o * 0.42, 0.32, cz - 0.02), c)
			end
			if glow then
				T("StoleTrim", V(0.6, 0.06, 0.05), at(0, -0.3, cz - 0.03), glow, NEON)
			end
		elseif k == "fur" then
			T("FurStole", V(2.3 + pad * 2, 0.4, 1.34 + pad * 2), at(0, 0.96, 0.02), c)
			T("FurPuff", V(0.7, 0.7, 0.7), at(0.95, 1.0, 0.1), c, FAB, BALL)
		else -- veil
			local v = styled(R("Veil", V(1.26, 0.7, 1.26), at(0.04, 0.72, 0), c), "pauldron_round")
			v.Transparency = 0.35
			local dome = Instance.new("SpecialMesh") -- (a dome of gauze over the shoulder)
			dome.MeshType = Enum.MeshType.Sphere
			dome.Parent = v
			local d = T("VeilDrape", V(1.0, 1.5, 0.05), at(0.55, 0.1, BZ + 0.08), c)
			d.Transparency = 0.4
			if glow then
				R("VeilTrim", V(1.28, 0.05, 1.28), at(0.04, 0.38, 0), glow, NEON)
			end
		end
	elseif s == "wrist" then
		if k == "bracer" or k == "vambrace" then
			local long = k == "vambrace"
			local bm = if c.R > c.B * 1.4 and luma(c) < 0.45 then LEA else MET
			R("Bracer" .. sfx, V(1.15, if long then 0.84 else 0.5, 1.15), at(0, if long then -0.3 else -0.42, 0), c, bm)
			if long then
				for _, yy in { 0.1, -0.7 } do
					R("Bracelet" .. sfx, V(1.2, 0.08, 1.2), at(0, yy, 0), shade(c, 1.2), MET)
				end
			end
			R("BracerGem" .. sfx, V(0.17, 0.17, 0.17), at(0.6, if long then -0.3 else -0.42, 0), gem, gemMat, BALL)
		elseif k == "beads" then
			R("BeadCord" .. sfx, V(1.08, 0.05, 1.08), at(0, -0.6, 0), Color3.fromRGB(60, 40, 30))
			for i = -1, 1 do
				R("Bead" .. sfx, V(0.14, 0.14, 0.14), at(0.24 * i, -0.6, -0.55), if i == 0 then gem else c, if i == 0 then gemMat else WOOD, BALL)
			end
		elseif k == "wrap" then
			for i = 0, 1 do
				R("WristWrap" .. sfx, V(1.08, 0.08, 1.08), at(0, -0.5 - i * 0.14, 0) * rot(0, 0, if i == 0 then 8 else -8), c)
			end
		else -- bracelet
			for i = 0, 1 do
				R("Bracelet" .. sfx, V(1.09, 0.07, 1.09), at(0, -0.5 - i * 0.13, 0), if i == 0 then c else gem, if i == 0 then MET else gemMat)
			end
		end
	elseif s == "waist" or s == "hip" then
		local y = -0.86
		local hip = 1.06 + pad
		if k == "belt" then
			T("HipBelt", V(2.24 + pad * 2, 0.16, 1.24 + pad * 2), at(0, y, 0), c, if c.R > c.B * 1.4 and luma(c) < 0.45 then LEA else MET)
			T("HipBuckle", V(0.28, 0.22, 0.06), at(0, y, -(0.62 + pad) - 0.04), shade(c, 1.2), MET)
			if glow then
				T("BuckleGem", V(0.11, 0.11, 0.11), at(0, y, -(0.62 + pad) - 0.08), glow, NEON, BALL)
			end
		elseif k == "chain" then
			-- a belt of chain, two loops hanging in front
			T("HipChain", V(2.24 + pad * 2, 0.08, 1.24 + pad * 2), at(0, y + 0.04, 0), c, MET)
			for _, o in { -1, 1 } do
				local cf, len = cordAt(Vector3.new(o * 0.7, y + 0.02, FZ - 0.05), Vector3.new(o * 0.12, y - 0.2, FZ - 0.06))
				T("ChainLoop", V(0.05, 0.05, len), cf, c, MET)
			end
			T("ChainLink", V(0.13, 0.13, 0.13), at(0, y - 0.2, FZ - 0.07), gem, gemMat, BALL)
		elseif k == "pouch" then
			role(T("BeltPouch", V(0.4, 0.4, 0.24), at(hip + 0.1, y - 0.12, 0) * rot(0, -90, 0), c, LEA), "belt_pouch")
		elseif k == "charm" or k == "tassel" then
			T("CharmCord", V(0.04, 0.4, 0.04), at(0.72, y - 0.18, FZ - 0.08), Color3.fromRGB(60, 40, 30))
			if k == "tassel" then
				T("TasselCord", V(0.5, 0.14, 0.14), at(0.72, y - 0.62, FZ - 0.08) * rot(0, 0, 90), c, FAB, CYL)
				T("TasselKnot", V(0.16, 0.16, 0.16), at(0.72, y - 0.38, FZ - 0.08), shade(c, 0.8), FAB, BALL)
			else
				styled(T("Charm", V(0.05, 0.3, 0.3), at(0.72, y - 0.5, FZ - 0.08) * rot(0, 90, 0), c, MET, CYL), "medallion")
				if glow then
					T("CharmGlow", V(0.06, 0.14, 0.14), at(0.72, y - 0.5, FZ - 0.11) * rot(0, 90, 0), glow, NEON, CYL)
				end
			end
		elseif k == "book" then
			T("HipBook", V(0.12, 0.52, 0.42), at(hip + 0.08, y - 0.3, 0.06), c, LEA)
			T("HipBookChain", V(0.04, 0.3, 0.04), at(hip + 0.06, y + 0.04, 0.06), STEEL, MET)
			T("HipBookSigil", V(0.04, 0.18, 0.18), at(hip + 0.17, y - 0.3, 0.06) * rot(45, 0, 0), gem, gemMat)
		elseif k == "quiver" then
			local q = at(hip + 0.06, y - 0.34, 0.3) * rot(0, 0, -16)
			T("Quiver", V(0.96, 0.3, 0.3), q * rot(0, 0, 90), c, LEA, CYL)
			for i = 0, 1 do
				T("Fletch", V(0.04, 0.2, 0.1), q * at(-0.05 + i * 0.1, 0.56, 0), gem, if glow then NEON else FAB)
			end
		elseif k == "knives" then
			T("KnifeBelt", V(2.22 + pad * 2, 0.12, 1.22 + pad * 2), at(0, y, 0), shade(LEATHER, 0.7), LEA)
			for i = 0, 2 do
				T("Knife", V(0.06, 0.36, 0.06), at(-0.32 - i * 0.2, y - 0.04, -(0.61 + pad) - 0.03) * rot(0, 0, 10), c, MET)
			end
		elseif k == "dagger" then
			-- a short blade in its sheath at the hip, the grip forward
			local d = at(hip + 0.02, y - 0.3, -0.22) * rot(18, 0, -14)
			T("Sheath", V(0.16, 0.62, 0.1), d, shade(LEATHER, 0.8), LEA)
			T("DaggerGuard", V(0.3, 0.05, 0.12), d * at(0, 0.34, 0), c, MET)
			styled(T("DaggerGrip", V(0.24, 0.08, 0.08), d * at(0, 0.48, 0) * rot(0, 0, 90), shade(LEATHER, 0.6), LEA, CYL), "rod_x")
			T("DaggerPommel", V(0.12, 0.12, 0.12), d * at(0, 0.62, 0), gem, gemMat, BALL)
		elseif k == "lantern" then
			-- a little lantern on a chain at the hip, its light inside
			T("LanternChain", V(0.04, 0.3, 0.04), at(hip + 0.06, y - 0.2, -0.1), GOLD, MET)
			T("LanternCap", V(0.08, 0.26, 0.26), at(hip + 0.06, y - 0.38, -0.1) * rot(0, 0, 90), c, MET, CYL)
			local cage = T("Lantern", V(0.32, 0.26, 0.26), at(hip + 0.06, y - 0.58, -0.1) * rot(0, 0, 90), c, GLASS, CYL)
			cage.Transparency = 0.45
			T("LanternLight", V(0.16, 0.16, 0.16), at(hip + 0.06, y - 0.58, -0.1), gem, NEON, BALL)
		elseif k == "licence" then
			-- the licence card, clipped to the belt at the hip (a Hunter shows it at the cordon)
			styled(T("LicenceCard", V(0.4, 0.28, 0.05), at(0.66, y - 0.22, FZ - 0.09) * rot(0, 0, -6), c, SMOOTH), "licence_card")
			T("CardClip", V(0.1, 0.14, 0.06), at(0.66, y - 0.06, FZ - 0.1), STEEL, MET)
			T("IdStripe", V(0.3, 0.05, 0.055), at(0.66, y - 0.28, FZ - 0.115) * rot(0, 0, -6), gem, gemMat)
		elseif k == "vial" then
			for i = 0, 1 do
				local v = T("Vial", V(0.28, 0.12, 0.12), at(0.56 + i * 0.2, y - 0.2, FZ - 0.08) * rot(0, 0, 90), gem, gemMat, CYL)
				v.Transparency = 0.15
				T("VialCork", V(0.08, 0.08, 0.08), at(0.56 + i * 0.2, y - 0.04, FZ - 0.08), Color3.fromRGB(150, 110, 70), WOOD, BALL)
			end
		elseif k == "censer" then
			T("CenserChain", V(0.04, 0.46, 0.04), at(hip + 0.06, y - 0.26, -0.1), GOLD, MET)
			T("Censer", V(0.32, 0.32, 0.32), at(hip + 0.06, y - 0.6, -0.1), c, MET, BALL)
			if glow then
				T("CenserGlow", V(0.18, 0.08, 0.18), at(hip + 0.06, y - 0.46, -0.1), glow, NEON)
			end
		else -- sash
			T("HipSash", V(2.2 + pad * 2, 0.26, 1.2 + pad * 2), at(0, y + 0.02, 0), c)
			T("Sash", V(0.24, 0.95, 0.06), at(-0.7, y - 0.55, FZ - 0.08) * rot(4, 0, 4), shade(c, 0.9))
			if glow then
				T("SashGlow", V(0.26, 0.05, 0.07), at(-0.7, y - 0.98, FZ - 0.1), glow, NEON)
			end
		end
	elseif s == "head" then
		if k == "hairpin" then
			-- a pin through the hair above the right ear, a stone at its end
			local pin = at(H * 0.72, 0.36, 0.12) * rot(0, 20, 28)
			fitAs(K("PinGem", V(0.15, 0.15, 0.15), pin * at(0.33, 0, 0), gem, gemMat, BALL), "spot")
			fitAs(K("Pin", V(0.62, 0.05, 0.05), pin, c, MET, CYL), nil, "PinGem")
			fitAs(K("PinTassel", V(0.04, 0.26, 0.04), pin * at(0.33, -0.16, 0), gem, gemMat), nil, "PinGem")
		elseif k == "halo" then
			-- a ring of light over the head (as parts, beads of it)
			local host = fitAs(kitPiece(ctx, parts.Head, "Halo", V(1.06, 0.08, 1.06), at(0, H + 0.42, 0.12) * rot(-12, 0, 0), gem, NEON, "halo_ring"), "float")
			for i = 0, 9 do
				local an = math.rad(i * 36)
				fitAs(covered(K("HaloBead", V(0.12, 0.12, 0.12), at(0, H + 0.42, 0.12) * rot(-12, 0, 0) * at(math.cos(an) * 0.5, 0, math.sin(an) * 0.5), gem, NEON, BALL), host.Name), nil, "Halo")
			end
		elseif k == "laurel" then
			-- a crown of leaves (as parts, a band and leaves round it)
			local host = fitAs(kitPiece(ctx, parts.Head, "Laurel", V(HEAD + 0.14, 0.3, HEAD + 0.14), at(0, 0.42, 0.02), c, MET, "leaf_crown"), "ring")
			fitAs(covered(K("LaurelBand", V(0.06, HEAD + 0.08, HEAD + 0.08), at(0, 0.38, 0.02) * rot(0, 0, 90), c, MET, CYL), host.Name), "ring")
			for i = 0, 5 do
				local an = math.rad(-150 + i * 60 + (if i >= 3 then 0 else 0))
				local cf = at(math.sin(an) * (H + 0.06), 0.45, -math.cos(an) * (H + 0.06) + 0.02) * CFrame.Angles(0, -an, 0) * rot(0, 0, if i % 2 == 0 then 30 else -30)
				fitAs(oval(K("LaurelLeaf", V(0.24, 0.1, 0.06), cf, if glow and i % 2 == 0 then glow else c, if glow and i % 2 == 0 then NEON else MET), host.Name), nil, "LaurelBand")
			end
		else -- circlet, diadem
			fitAs(K("Circlet", V(HEAD + 0.08, 0.07, HEAD + 0.08), at(0, 0.46, 0), c, MET), "ring")
			if k == "diadem" then
				local host = fitAs(kitPiece(ctx, parts.Head, "Diadem", V(HEAD + 0.12, 0.34, HEAD + 0.12), at(0, 0.5, 0), c, MET, "circlet_ornate"), "ring")
				fitAs(covered(K("DiademPeak", V(0.06, 0.3, 0.3), at(0, 0.56, -H - 0.04) * rot(0, 90, 0), c, MET, CYL), host.Name), nil, "Circlet")
				for _, o in { -1, 1 } do
					fitAs(K("DiademGem", V(0.1, 0.1, 0.1), at(o * 0.3, 0.48, -H - 0.01), gem, gemMat, BALL), nil, "Circlet")
				end
				fitAs(K("CircletGem", V(0.17, 0.17, 0.17), at(0, 0.56, -H - 0.1), gem, gemMat, BALL), nil, "Circlet")
			else
				fitAs(K("CircletGem", V(0.14, 0.14, 0.14), at(0, 0.46, -H - 0.06), gem, gemMat, BALL), nil, "Circlet")
			end
		end
	elseif s == "float" then
		-- (floating: welded where they hover)
		if k == "orbs" then
			for _, o in { -1, 1 } do
				T("Orb", V(0.36, 0.36, 0.36), at(o * 1.95, 1.2 + (o + 1) * 0.15, 0.3), gem, gemMat, BALL)
			end
		elseif k == "orb" then
			T("Orb", V(0.46, 0.46, 0.46), at(1.95, 1.6, 0.3), gem, gemMat, BALL)
			local halo = T("OrbHalo", V(0.04, 0.7, 0.7), at(1.95, 1.6, 0.3) * rot(0, 30, 0), c, if glow then NEON else MET, CYL)
			halo.Transparency = 0.6
		elseif k == "rune" then
			for i = 0, 1 do
				local r = T("RuneHalo", V(1.0, 1.0, 0.04), at(0, 2.05, 0.95) * rot(0, 0, i * 45), gem, gemMat)
				r.Transparency = 0.55
			end
			T("RuneCore", V(0.04, 0.4, 0.4), at(0, 2.05, 0.92) * rot(0, 90, 0), c, MET, CYL)
		elseif k == "blades" then
			for _, o in { -1, 1 } do
				T("FloatBlade", V(0.14, 1.0, 0.04), at(o * 1.35, 0.7, 0.95) * rot(0, 0, o * -22), c, MET)
				T("FloatBladeEdge", V(0.04, 0.9, 0.05), at(o * 1.42, 0.72, 0.95) * rot(0, 0, o * -22), gem, gemMat)
			end
		elseif k == "feather" then
			T("SpiritFeather", V(0.08, 0.8, 0.26), at(1.95, 1.7, 0.2) * rot(10, 0, -25), gem, gemMat)
			T("SpiritQuill", V(0.04, 0.4, 0.04), at(1.85, 1.3, 0.2) * rot(10, 0, -25), c)
		else -- crystal
			local host = kitPiece(ctx, parts.Torso, "FloatCrystal", V(0.26, 0.62, 0.26), at(1.95, 1.65, 0.25) * rot(0, 45, 10), gem, gemMat, "crystal_pendant")
			oval(T("FloatCrystalCore", V(0.26, 0.62, 0.26), at(1.95, 1.65, 0.25) * rot(0, 45, 10), gem, gemMat), host.Name)
			T("FloatShard", V(0.17, 0.17, 0.17), at(2.2, 1.25, 0.1), gem, gemMat, BALL)
		end
	end
end
-- what a list of ids wears together (Accessories.fit: each slot up to its max, each spot up to its
-- cap, MAX_WORN in all), the life's own charm first
local function wornList(look: any, extra: { string }?): { any }
	local ids: { string } = table.clone(extra or {})
	for _, id in look.accessories or {} do
		table.insert(ids, id)
	end
	local out = {}
	for _, id in Accessories.fit(ids) do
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
end

-- ── hair accessories ───────────────────────────────────────────────────────
--[[ Catalog hair is made for the classic head: a 2 x 1 x 1 part whose head mesh (scale 1.25) draws
	it 1.25 across and 1.25 tall, its HairAttachment and HatAttachment 0.6 up from its middle and its
	FaceFrontAttachment 0.6 in front. The round head here is drawn the same size (a 1.25 part, the
	head mesh at scale 1: R6Rig.headScale is 1) and has its attachments where the classic one has
	them, so a catalog haircut sits on it as it was made to. A head of another size scales the hair
	with it, about the attachment (its mesh, and its attachments' offsets).
	A dye tints the hair, its texture kept: a SpecialMesh's VertexColor and a SurfaceAppearance's
	Color multiply its texture by the dye. A MeshPart with only a TextureID can't be tinted (its
	colour shows only where the texture is clear): that one is flattened to the dye. "natural"
	leaves the hair as it is. ]]

-- the head's size against the classic one's (1.25 across, as its head mesh draws it)
local function headScale(head: BasePart): number
	local sm = head:FindFirstChildOfClass("SpecialMesh")
	if sm and sm.MeshType == Enum.MeshType.Head then
		return math.min(head.Size.X, head.Size.Z) * sm.Scale.X / 1.25
	end
	return math.min(head.Size.X, head.Size.Z) / 1.25
end
R6Rig.headScale = headScale

-- put an accessory on by its attachment (works on any rig, server or client)
function R6Rig.wearHair(model: Model, accessory: Instance, dye: string?)
	local handle = accessory:FindFirstChild("Handle")
    if not handle or not handle:IsA("BasePart") or handle:FindFirstChildOfClass("WrapLayer") then
		accessory:Destroy()
		return false
	end
	-- (scaled to the head, once: its mesh and its attachments' offsets)
	local head = model:FindFirstChild("Head")
	local k = if head and head:IsA("BasePart") then headScale(head)*.96 else 1
    if not handle:FindFirstChild("HairAttachment") and not handle:FindFirstChild("HatAttachment") and accessory:IsA("Accessory") then
        local att=Instance.new("Attachment")
        att.Name="HairAttachment" att.CFrame=accessory.AttachmentPoint att.Parent=handle
    end
	if math.abs(k - 1) > 1e-3 and accessory:GetAttribute("FitScale") == nil then
		accessory:SetAttribute("FitScale", k)
		for _, d in handle:GetDescendants() do
			if d:IsA("SpecialMesh") then
				d.Scale *= k
				d.Offset *= k
			end
		end
		handle.Size *= k
		for _, att in handle:GetChildren() do
			if att:IsA("Attachment") then
				local cf = att.CFrame
				att.Position *= k
				att.CFrame = cf.Rotation + cf.Position * k
			end
		end
	end
    local hairPoint=handle:FindFirstChild("HairAttachment") or handle:FindFirstChild("HatAttachment")
    if hairPoint and hairPoint:IsA("Attachment") and hairPoint.Position.Magnitude>1.55 then
        accessory:Destroy()
        return false
    end
	local fit: Attachment? = nil
	for _, a in handle:GetChildren() do
		if a:IsA("Attachment") then
			local target = head and head:FindFirstChild(a.Name)
			if target and target:IsA("Attachment") and target.Parent ~= handle then
				for _,joint in handle:GetChildren() do
     if joint.Name=="AccessoryWeld" and joint:IsA("JointInstance") then joint:Destroy() end
    end
    handle.CanTouch=false
    handle.CanQuery=false
    fit = a
    local part = target.Parent :: BasePart
				-- (target.WorldCFrame, as the rig's part has it)
				handle.CFrame = part.CFrame * target.CFrame * a.CFrame:Inverse()
				handle.Anchored = false
				handle.CanCollide = false
				handle.Massless = true
				local weld = Instance.new("Weld")
				weld.Name = "AccessoryWeld"
				weld.Part0 = handle
				weld.Part1 = part
				weld.C0 = a.CFrame
				weld.C1 = target.CFrame
				weld.Parent = handle
				break
			end
		end
	end
	if not fit then
		accessory:Destroy()
		return false
	end
	local color = Looks.color("HAIR_DYES", dye)
	if color then
		local c = c3(color)
		local textured = false
		for _, d in handle:GetDescendants() do
			if d:IsA("SpecialMesh") then
				-- (its texture tinted by the dye; with none, the part's colour shows: the dye)
				textured = textured or d.TextureId ~= ""
				d.VertexColor = if d.TextureId ~= "" then Vector3.new(c.R, c.G, c.B) else Vector3.one
			elseif d:IsA("SurfaceAppearance") then
				textured = true
                d.Color=c:Lerp(Color3.new(1,1,1),.18)
			end
		end
        local hasMap=handle:IsA("MeshPart") and handle.TextureID~=""
        if not textured and hasMap then
            local surface=Instance.new("SurfaceAppearance")
            local ok=pcall(function()
                surface.ColorMap=handle.TextureID
                surface.Color=c:Lerp(Color3.new(1,1,1),.18)
                surface.Parent=handle
            end)
            if not ok then surface:Destroy() else textured=true end
        end
        handle.Color=if textured then Color3.new(1,1,1) else c
	end
	accessory.Parent = model
	return true
end

-- ── the look without the kit: rounded, shaped, built from what every Roblox client has ──────
--[[ The Blender kit (Hunter/MeshLibrary) turns every piece into a smooth mesh, but only once it's
	published to the place. Until then (and on any client where it fails to load) a Hunter is drawn
	from Parts alone, and this pass makes that read as a stylised Hunter, not a block figure, with
	nothing to upload: Ball, Cylinder and Wedge parts and SpecialMesh spheres.
	  the body    rounded limbs (a cylinder, a ball at the shoulder, the arm's end rounded: no hand),
	              a torso with rounded sides and sloped shoulders; the round head and its face are
	              the same with the kit or without
	  clothes     anything wrapped round a limb is a cylinder (a glove, or the skin below a sleeve,
	              is the arm's end in its colour, rounded like it); round the body, a rounded band (a
	              block between two cylinders); domes (pauldrons, helms, hoods, hats) and small round
	              things (buttons, knots, pouches) are spheres; shoes have round toes; capes taper
	              (narrow at the shoulders, wide at the hem, from wedges)
	HOW IT STAYS OUT OF THE KIT'S WAY. A piece that gets new shapes keeps its name, size and kit
	role, and becomes KitOnly (unseen as a part: the kit's mesh draws it); the shapes that stand in
	for it carry CoveredBy = its name (MeshLibrary.dress hides them once it's drawn) and Overlay
	(the first) or OverlayExtra (the rest). A SpecialMesh put inside a piece goes with the piece when
	the kit hides it. The body's own stand-ins carry BodyDetail. ]]
local SPHERE = Enum.MeshType.Sphere
local function sphereMesh(p: BasePart, scale: Vector3?)
	if p:FindFirstChildOfClass("SpecialMesh") then
		return
	end
	local m = Instance.new("SpecialMesh")
	m.MeshType = SPHERE
	m.Scale = scale or Vector3.one
	m.Parent = p
end
local function standIn(model: Model, host: BasePart, name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material, shape: Enum.PartType?, first: boolean, detail: boolean?): BasePart
	local p = newPart({ Name = name, Size = size, Color = color, Material = material, CFrame = cf, Reflectance = host.Reflectance })
	if shape then
		p.Shape = shape
	end
	p:SetAttribute("CoveredBy", host.Name)
	p:SetAttribute(if first then "Overlay" else "OverlayExtra", true)
	if detail then
		p:SetAttribute("BodyDetail", true)
	end
	local w = Instance.new("WeldConstraint")
	w.Part0 = host
	w.Part1 = p
	w.Parent = p
	p.Parent = model
	return p
end
-- the host gives way to its stand-ins (unseen as a part; the kit's mesh draws it)
local function giveWay(host: BasePart)
	host.Transparency = 1
	host:SetAttribute("KitOnly", true)
end
local UP = CFrame.Angles(0, 0, math.rad(90)) -- (a cylinder part stood on its end: its X along Y)
local CYL_NAME = "Round"

-- a vertical round band or tube in place of a block (d across, h tall)
local function roundTube(model: Model, host: BasePart, d: number, h: number, at: CFrame?, detail: boolean?)
	return standIn(model, host, host.Name .. CYL_NAME, Vector3.new(h, d, d), host.CFrame * (at or CFrame.identity) * UP, host.Color, host.Material, CYL, true, detail)
end
-- a band round the body: a block between two cylinders (rounded at the sides)
local function roundBand(model: Model, host: BasePart, detail: boolean?)
	local s = host.Size
	local w, h, d = s.X, s.Y, s.Z
	local core = math.max(0.05, w - d)
	standIn(model, host, host.Name .. "Core", Vector3.new(core, h, d), host.CFrame, host.Color, host.Material, nil, true, detail)
	for _, o in { -1, 1 } do
		standIn(model, host, host.Name .. CYL_NAME, Vector3.new(h, d, d), host.CFrame * CFrame.new(o * core / 2, 0, 0) * UP, host.Color, host.Material, CYL, false, detail)
	end
end

-- ── the body ──
local ARM_TIP = Vector3.new(0.98, 0.34, 0.98) -- (the arm's rounded end, centred 0.86 down the arm)
local function roundBody(ctx: any)
	local model, parts = ctx.model, ctx.parts
	-- the torso: rounded sides, sloped shoulders
	local torso: BasePart = parts.Torso
	local tc, tm = torso.Color, torso.Material
	giveWay(torso)
	standIn(model, torso, "TorsoCore", Vector3.new(1.0, 2.0, 1.0), torso.CFrame, tc, tm, nil, true, true)
	for _, o in { -1, 1 } do
		standIn(model, torso, "TorsoSide", Vector3.new(1.5, 1.0, 1.0), torso.CFrame * CFrame.new(o * 0.5, -0.25, 0) * UP, tc, tm, CYL, false, true)
		standIn(model, torso, "TorsoShoulder", Vector3.new(1.0, 1.0, 1.0), torso.CFrame * CFrame.new(o * 0.5, 0.5, 0), tc, tm, BALL, false, true)
	end
	-- the arms: a round arm, a ball of a shoulder, the arm's end rounded (R6 has no hands)
	for _, side in SKIN_SIDES do
		local arm: BasePart = parts[side .. " Arm"]
		local ac, am = arm.Color, arm.Material
		giveWay(arm)
		standIn(model, arm, side .. "ArmRound", Vector3.new(1.36, 0.98, 0.98), arm.CFrame * CFrame.new(0, -0.18, 0) * UP, ac, am, CYL, true, true)
		standIn(model, arm, side .. "ArmShoulder", Vector3.new(1.0, 1.0, 1.0), arm.CFrame * CFrame.new(0, 0.5, 0), ac, am, BALL, false, true)
		local tip = standIn(model, arm, side .. "ArmTip", ARM_TIP, arm.CFrame * CFrame.new(0, -0.86, 0), ac, am, nil, false, true)
		sphereMesh(tip)
	end
	-- the legs: round, the trousers' colour
	for _, side in SKIN_SIDES do
		local leg: BasePart = parts[side .. " Leg"]
		giveWay(leg)
		standIn(model, leg, side .. "LegRound", Vector3.new(1.85, 0.98, 0.98), leg.CFrame * CFrame.new(0, 0.07, 0) * UP, leg.Color, leg.Material, CYL, true, true)
	end
end

-- ── the clothes and the gear ──
local RING_ROLES = {
	band = true, band_cord = true, band_wide = true, band_flare = true, band_roll = true, tube = true, tube_plate = true, bracer = true,
	tube_flare = true, sleeve_cap = true, sleeve_long = true, torso_shell = true, cuirass = true, cuirass_muscle = true,
	cuirass_ornate = true, mantle = true, collar = true, skirt_pleat = true, robe_skirt = true, robe_sleeve = true,
	gauntlet = true, tassets = true, belt_ornate = true, gorget = true, greave = true, coat_skirt = true, robe = true,
	crown = true, crown_spiked = true, circlet_ornate = true,
}
local DOME_ROLES = {
	pauldron = true, pauldron_round = true, pauldron_layered = true, pauldron_winged = true, pauldron_spiked = true,
	helm = true, helm_crested = true, helm_great = true, helm_horned = true, helm_winged = true, hood_cowl = true, hood_peaked = true,
	dome = true, belt_pouch = true, hood_down = true, hat_pointed = true, mitre = true, hair_crest = true, mask_half = true,
}
local ROUND_SMALL = { stud = true, knot = true }
local SHOE_ROLES = { shoe = true, shoe_low = true, boot = true, boot_tall = true }
local CAPE_ROLES = { cape_skinned = true, cloth_z = true }

local function smoothPass(ctx: any)
	local model = ctx.model
	local pieces = {}
	for _, p in model:GetChildren() do
		if p:IsA("Part") and p.Shape == Enum.PartType.Block and p.Transparency == 0 and not p:GetAttribute("KitOnly")
			and string.sub(p.Name, 1, 6) ~= "Weapon" and string.sub(p.Name, 1, 4) ~= "Hair" and string.sub(p.Name, 1, 4) ~= "Face"
			and not ctx.parts[p.Name] and p.Name ~= "HumanoidRootPart" and not p:FindFirstChildOfClass("SpecialMesh") then
			table.insert(pieces, p)
		end
	end
	for _, p in pieces do
		local s = p.Size
		local role = MeshLibrary.roleOf(p)
		local free = p:GetAttribute("CoveredBy") == nil and p:GetAttribute("Rides") == nil
		if p:GetAttribute("ArmEnd") then
			-- a glove, or the skin below a sleeve: the arm's end in its colour, as round as the arm's
			-- (the rounded end when it reaches it, a round band above)
			giveWay(p)
			local arm = ctx.parts[p:GetAttribute("ArmEnd")] :: BasePart
			local y = arm.CFrame:ToObjectSpace(p.CFrame).Y
			local top, bottom = y + s.Y / 2, y - s.Y / 2
			local d = 1.02
			if bottom <= -0.99 then
				local tip = standIn(model, p, p.Name .. "Tip", Vector3.new(d, ARM_TIP.Y + 0.02, d), arm.CFrame * CFrame.new(0, -0.86, 0), p.Color, p.Material, nil, true)
				sphereMesh(tip)
				bottom = -0.86
			end
			if top - bottom > 0.02 then
				standIn(model, p, p.Name .. CYL_NAME, Vector3.new(top - bottom, d, d), arm.CFrame * CFrame.new(0, (top + bottom) / 2, 0) * UP, p.Color, p.Material, CYL, bottom ~= -0.86)
			end
		elseif role and DOME_ROLES[role] then
			-- (a pauldron as a whole ball was a balloon on the shoulder: drawn a size smaller and
			-- flatter, riding a little high, it reads as a plate over the arm's top)
			if string.sub(role, 1, 8) == "pauldron" then
				sphereMesh(p, Vector3.new(0.9, 0.78, 0.9))
				local m = p:FindFirstChildOfClass("SpecialMesh")
				if m then
					m.Offset = Vector3.new(0, s.Y * 0.08, 0)
				end
			else
				sphereMesh(p, Vector3.new(1.04, 1.06, 1.04))
			end
		elseif role and ROUND_SMALL[role] then
			sphereMesh(p)
		elseif not free then
			continue
		elseif role and SHOE_ROLES[role] then
			-- a round toe in front, the heel behind (a tall boot: a round shaft and the toe)
			giveWay(p)
			if s.Y > 0.6 then
				standIn(model, p, p.Name .. CYL_NAME, Vector3.new(s.Y, s.X * 0.98, s.X * 0.98), p.CFrame * CFrame.new(0, 0, 0.06) * UP, p.Color, p.Material, CYL, true)
				local toe = standIn(model, p, p.Name .. "Toe", Vector3.new(s.X * 0.96, 0.44, s.Z * 0.62), p.CFrame * CFrame.new(0, -s.Y / 2 + 0.2, -s.Z * 0.22), p.Color, p.Material, nil, false)
				sphereMesh(toe)
			else
				standIn(model, p, p.Name .. "Heel", Vector3.new(s.X * 0.98, s.Y, s.Z * 0.52), p.CFrame * CFrame.new(0, 0, s.Z * 0.24), p.Color, p.Material, nil, true)
				local toe = standIn(model, p, p.Name .. "Toe", Vector3.new(s.X, s.Y * 1.1, s.Z * 0.82), p.CFrame * CFrame.new(0, 0, -s.Z * 0.09), p.Color, p.Material, nil, false)
				sphereMesh(toe)
			end
		elseif role and CAPE_ROLES[role] and s.Y > s.Z * 4 and s.X > 0.8 then
			-- a cape narrow at the shoulders and wide at the hem: a block between two wedges
			giveWay(p)
			local cw, e = s.X * 0.7, s.X * 0.15
			standIn(model, p, p.Name .. "Core", Vector3.new(cw, s.Y, s.Z), p.CFrame, p.Color, p.Material, nil, true)
			for _, o in { -1, 1 } do
				local w = Instance.new("WedgePart")
				w.Name = p.Name .. "Taper"
				w.Size = Vector3.new(s.Z, s.Y, e)
				w.CFrame = p.CFrame * CFrame.new(o * (cw / 2 + e / 2), 0, 0) * CFrame.Angles(0, math.rad(-90 * o), 0)
				w.Color, w.Material = p.Color, p.Material
				w.CanCollide, w.CanTouch, w.CanQuery, w.Massless = false, false, false, true
				w.TopSurface, w.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
				w:SetAttribute("CoveredBy", p.Name)
				w:SetAttribute("OverlayExtra", true)
				local wc = Instance.new("WeldConstraint")
				wc.Part0 = p
				wc.Part1 = w
				wc.Parent = w
				w.Parent = model
			end
		elseif role and RING_ROLES[role] and math.min(s.X, s.Z) >= 0.6 and s.Y >= 0.04 then
			giveWay(p)
			if math.abs(s.X - s.Z) <= 0.28 * math.max(s.X, s.Z) then
				roundTube(model, p, math.max(s.X, s.Z), s.Y)
			elseif s.X > s.Z then
				roundBand(model, p)
			else
				p.Transparency = 0
				p:SetAttribute("KitOnly", nil)
			end
		end
	end
end
R6Rig.smoothPass = smoothPass

-- ── what's worn on the head, fitted over the hair ─────────────────────────
--[[ A piece worn on the head says how it meets the hair (its HatFit attribute, set where it's made):
		lid    it closes over the head (a hat's crown and brim, a cap, a veil's top): no hair comes
		       up through it, or out of its sides above its lower edge
		ring   a band round the head (a circlet, a crown, a strap): it sits on the hair, not in it
		spot   a small piece at the side or the back of the head (a pin, a cup, a knot): on the hair
		ear    an earring, a hat's string: on the hair, or under it where the hair is thick (it's
		       left unseen, UnderHair)
		float  something over the head (a halo, a ring of shards): above the hair
		arch   a band over the top (headphones), pieces round an arc: on the hair, out to the cups
		       (its FitWith)
	and FitWith = "<name>": a piece on another (a circlet's gem, a crown's points, a band's tails):
	it moves with the nearest piece of that name.
	R6Rig.fitHead runs once the hair is on. Under a lid, the kit's sculpted haircut is squashed a
	little about the brow line (the fringe stays where it is); if it would have to be squashed
	more, it's tucked: the cut's block style stands in for it (with the kit, the kit's plain hair
	and the style's pieces), each piece that would come through the lid shortened from its root,
	or left off. Then the rings grow out over the hair, the spots (and the earrings) move out onto it
	and the floats up above it. Without a lid nothing is trimmed: a sculpted cut only has its fringe kept off the
	brows (lifted a little, and shortened past that).
	The sculpted cuts' shapes are R6Rig.HAIR_FIT, worked out from the kit's meshes (and checked) by
	tests/player_look_check. ]]
local FIT_STEP, FIT_RINGS = 0.1, 12 -- (a shape's rings out from the head's axis)
local FIT_BAND, FIT_Y0, FIT_BANDS = 0.05, -1.2, 50 -- (and its bands up the head)
local BROW_CLEAR = 0.245 -- (a fringe stops this high over the brows: the brow's top, and some skin)
local BROW_LIFT = 0.06 -- (a sculpted cut is lifted at most this much for it; past that, shortened)
local LID_TOL = 0.05 -- (hair may reach this far past a lid's side: under its rounding)
local PROF_TOL = -0.02 -- (and past an Outfit lid's side, measured by its own rings: none, and
-- its top the same way: the cut's shape is a little rounder than its mesh, so it's kept this far in)
local SQUASH_MIN = 0.74 -- (a sculpted cut is squashed under a lid down to this, or tucked)
local EAR_MAX = 0.16 -- (an earring or a hat's string moves out onto the hair this far at most; past that it's under it)
-- (the side band: the hair straight out at each side, within this of the middle front to back, is
-- what a piece there meets (a headphone's cup and band): a quarter's furthest is further, out
-- toward the corners of a full cut)
local FIT_SIDE = 0.22
R6Rig.FIT = { step = FIT_STEP, rings = FIT_RINGS, band = FIT_BAND, y0 = FIT_Y0, bands = FIT_BANDS, browClear = BROW_CLEAR, lidTol = LID_TOL, side = FIT_SIDE }

-- the quarter of the head a point is in: 1 in front, 2 at the right (+X), 3 behind, 4 at the left
local function sectorOf(x: number, z: number): number
	local ax = math.abs(x)
	if ax <= -z then
		return 1
	elseif ax <= z then
		return 3
	end
	return if x > 0 then 2 else 4
end
R6Rig.sectorOf = sectorOf

-- a haircut's shape from points on it (in the head's space, hundredths of a stud, rounded outward):
-- t, how high it rises in each ring out from the head's axis (-900: none there); r, how far out it
-- reaches in each band up the head, in front, at the right, behind and at the left; x, how far out
-- to the right and to the left in each band, in the side band (FIT_SIDE)
function R6Rig.hairProfile(points: { Vector3 }): { t: { number }, r: { number }, x: { number } }
	local t, r, x = table.create(FIT_RINGS, -900), table.create(FIT_BANDS * 4, 0), table.create(FIT_BANDS * 2, 0)
	for _, p in points do
		local rad = math.sqrt(p.X * p.X + p.Z * p.Z)
		local i = math.floor(rad / FIT_STEP) + 1
		if i <= FIT_RINGS then
			t[i] = math.max(t[i], math.ceil(p.Y * 100 - 1e-6) + 0)
		end
		local j = math.floor((p.Y - FIT_Y0) / FIT_BAND) + 1
		if j >= 1 and j <= FIT_BANDS then
			local k = (j - 1) * 4 + sectorOf(p.X, p.Z)
			r[k] = math.max(r[k], math.ceil(rad * 100 - 1e-6))
			if math.abs(p.Z) < FIT_SIDE then
				local kx = (j - 1) * 2 + (if p.X > 0 then 1 else 2)
				x[kx] = math.max(x[kx], math.ceil(math.abs(p.X) * 100 - 1e-6))
			end
		end
	end
	return { t = t, r = r, x = x }
end

-- the kit's sculpted haircuts' shapes, in their boxes (R6Rig.hairProfile of each one's mesh; b: the
-- lowest of it over the brows, in front of the face): tests/player_look_check works them out
R6Rig.HAIR_FIT = {
	hair_wolf = { b = 27, t = { 77, 79, 80, 77, 75, 72, 69, 51, -900, -900, -900, -900 }, r = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 66, 0, 66, 71, 0, 0, 66, 0, 71, 0, 66, 70, 70, 0, 70, 70, 69, 0, 70, 69, 70, 0, 67, 79, 70, 0, 71, 79, 72, 0, 79, 76, 79, 0, 76, 76, 78, 0, 78, 76, 75, 0, 73, 76, 76, 0, 77, 76, 77, 61, 76, 77, 76, 71, 77, 77, 77, 73, 75, 77, 76, 71, 76, 76, 76, 72, 76, 76, 76, 72, 75, 76, 75, 71, 75, 75, 75, 73, 73, 74, 74, 72, 73, 70, 73, 71, 65, 71, 70, 69, 70, 69, 70, 63, 68, 66, 65, 63, 62, 62, 64, 55, 54, 49, 55, 0, 32, 32, 34, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }, x = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 64, 65, 66, 67, 59, 59, 67, 76, 77, 72, 63, 63, 74, 74, 74, 73, 66, 75, 75, 74, 75, 0, 73, 75, 75, 74, 0, 0, 73, 73, 72, 72, 61, 69, 69, 70, 67, 64, 61, 62, 53, 54, 31, 31, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 } },
	hair_undercut = { b = 31, t = { 83, 85, 85, 86, 86, 80, 75, 64, -900, -900, -900, -900 }, r = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 60, 0, 0, 61, 63, 61, 0, 64, 64, 64, 0, 64, 64, 64, 0, 64, 64, 64, 0, 64, 64, 64, 0, 64, 64, 64, 0, 64, 64, 64, 61, 64, 66, 64, 64, 71, 66, 66, 61, 75, 67, 65, 64, 69, 67, 67, 67, 70, 79, 68, 71, 72, 71, 66, 75, 76, 79, 70, 78, 76, 78, 69, 78, 74, 69, 71, 78, 74, 67, 70, 78, 74, 63, 67, 73, 69, 63, 64, 68, 62, 58, 56, 62, 61, 49, 54, 56, 51, 33, 40, 39, 29, 24, 18, 41, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }, x = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 61, 60, 64, 64, 63, 63, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 65, 66, 64, 66, 67, 63, 72, 68, 73, 68, 71, 68, 71, 66, 64, 60, 64, 61, 58, 55, 49, 48, 46, 40, 28, 15, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 } },
	hair_pompadour = { b = 25, t = { 87, 93, 91, 94, 92, 92, 87, 83, 74, -900, -900, -900 }, r = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 68, 0, 0, 0, 68, 68, 0, 68, 68, 0, 0, 67, 69, 68, 0, 68, 69, 69, 0, 70, 71, 69, 0, 71, 71, 71, 0, 71, 72, 71, 66, 73, 73, 72, 67, 72, 74, 74, 81, 74, 74, 80, 80, 72, 74, 74, 80, 74, 73, 87, 81, 89, 72, 89, 87, 68, 71, 87, 83, 87, 72, 88, 86, 88, 71, 82, 86, 80, 67, 85, 84, 79, 57, 72, 81, 70, 45, 76, 82, 74, 35, 63, 79, 68, 21, 69, 75, 55, 0, 51, 62, 50, 0, 53, 59, 29, 0, 31, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }, x = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 59, 59, 68, 68, 67, 67, 70, 70, 0, 0, 69, 69, 72, 72, 72, 72, 72, 72, 67, 67, 68, 68, 67, 67, 63, 63, 59, 59, 59, 64, 60, 69, 64, 67, 62, 58, 53, 58, 53, 41, 33, 37, 22, 26, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 } },
	hair_curtain = { b = 26, t = { 68, 75, 75, 72, 72, 72, 67, 51, -900, -900, -900, -900 }, r = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 73, 66, 0, 70, 74, 70, 0, 66, 71, 74, 0, 74, 72, 71, 0, 73, 73, 73, 0, 73, 73, 73, 0, 70, 73, 73, 0, 73, 72, 73, 0, 73, 73, 73, 0, 72, 74, 73, 0, 73, 74, 74, 61, 74, 75, 70, 70, 73, 74, 73, 69, 74, 75, 74, 74, 73, 74, 73, 72, 73, 0, 73, 73, 73, 73, 73, 75, 65, 73, 69, 73, 72, 70, 72, 73, 71, 69, 71, 71, 66, 69, 66, 67, 67, 64, 68, 64, 63, 61, 64, 61, 53, 52, 54, 52, 32, 35, 38, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }, x = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 73, 73, 0, 0, 59, 72, 72, 69, 65, 65, 63, 73, 73, 70, 64, 64, 73, 73, 70, 71, 0, 0, 73, 73, 70, 70, 0, 69, 71, 71, 67, 68, 63, 65, 67, 67, 61, 62, 53, 54, 31, 32, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 } },
	hair_long_straight = { b = 28, t = { 75, 78, 78, 76, 74, 71, 67, 51, -6, -29, -900, -900 }, r = { 0, 0, 84, 0, 0, 0, 94, 0, 0, 95, 96, 96, 0, 96, 96, 90, 0, 0, 91, 0, 0, 0, 0, 0, 0, 99, 96, 99, 0, 96, 99, 96, 0, 96, 94, 0, 0, 95, 0, 95, 0, 97, 76, 97, 0, 87, 95, 95, 0, 95, 97, 0, 0, 89, 0, 89, 0, 91, 0, 91, 0, 89, 90, 94, 0, 95, 96, 96, 0, 83, 95, 83, 0, 83, 93, 83, 0, 83, 81, 85, 0, 79, 79, 79, 0, 76, 84, 76, 0, 75, 83, 75, 0, 74, 67, 74, 0, 74, 74, 74, 61, 74, 0, 74, 0, 73, 75, 74, 72, 76, 0, 76, 61, 76, 76, 75, 71, 74, 72, 74, 65, 74, 75, 74, 73, 73, 0, 74, 72, 74, 73, 74, 70, 72, 74, 72, 70, 70, 70, 71, 69, 69, 67, 68, 64, 66, 64, 67, 61, 62, 58, 52, 46, 52, 46, 53, 0, 30, 33, 22, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }, x = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 73, 73, 74, 74, 72, 72, 59, 59, 63, 69, 74, 74, 72, 72, 72, 71, 65, 65, 73, 74, 76, 76, 71, 74, 74, 69, 66, 66, 73, 73, 69, 69, 69, 70, 70, 63, 64, 65, 66, 67, 57, 50, 51, 52, 29, 20, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 } },
	hair_long_wavy = { b = 28, t = { 76, 79, 80, 77, 75, 73, 69, 55, -5, -24, -93, -900 }, r = { 0, 104, 102, 0, 0, 0, 83, 0, 0, 94, 86, 94, 0, 98, 101, 101, 0, 0, 103, 0, 0, 103, 0, 0, 0, 0, 83, 0, 0, 100, 99, 100, 0, 88, 100, 100, 0, 100, 100, 0, 0, 98, 0, 97, 0, 96, 97, 96, 0, 89, 98, 89, 0, 92, 96, 98, 0, 96, 0, 90, 0, 81, 90, 81, 0, 93, 89, 94, 0, 94, 95, 95, 0, 83, 94, 83, 0, 80, 93, 83, 0, 82, 78, 78, 0, 76, 79, 76, 0, 82, 81, 83, 0, 77, 80, 77, 0, 74, 75, 74, 0, 75, 75, 75, 0, 74, 76, 75, 73, 76, 0, 76, 61, 76, 76, 76, 72, 75, 76, 74, 71, 75, 75, 75, 72, 74, 0, 75, 74, 74, 74, 74, 72, 74, 73, 74, 71, 71, 71, 71, 70, 70, 67, 68, 65, 67, 65, 68, 62, 62, 59, 64, 47, 52, 54, 54, 0, 30, 34, 31, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }, x = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 75, 75, 0, 0, 0, 0, 73, 73, 0, 0, 74, 74, 59, 59, 63, 63, 72, 72, 74, 74, 73, 72, 65, 65, 74, 75, 76, 76, 72, 75, 75, 69, 66, 66, 74, 74, 0, 69, 69, 71, 70, 64, 65, 66, 67, 68, 58, 59, 51, 53, 30, 31, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 } },
	hair_bob = { b = 27, t = { 72, 76, 76, 80, 76, 74, 66, 56, 39, -900, -900, -900 }, r = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 69, 0, 69, 0, 69, 0, 69, 0, 0, 0, 0, 0, 80, 61, 80, 0, 81, 69, 81, 0, 81, 65, 81, 0, 80, 82, 80, 0, 80, 0, 80, 0, 79, 78, 79, 0, 76, 77, 76, 61, 78, 0, 78, 65, 78, 79, 78, 77, 81, 0, 81, 61, 81, 68, 81, 68, 82, 82, 82, 80, 82, 0, 82, 72, 82, 76, 82, 70, 80, 80, 80, 74, 75, 65, 75, 67, 74, 72, 74, 63, 63, 71, 63, 63, 65, 61, 65, 57, 61, 61, 61, 23, 52, 50, 52, 37, 38, 49, 38, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }, x = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 68, 68, 0, 0, 66, 66, 80, 80, 79, 79, 63, 63, 80, 80, 78, 78, 0, 0, 77, 77, 67, 67, 81, 81, 81, 81, 67, 67, 64, 64, 82, 82, 0, 0, 73, 73, 74, 74, 60, 60, 64, 64, 51, 51, 52, 52, 37, 37, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 } },
	hair_pixie = { b = 29, t = { 67, 72, 74, 71, 69, 68, 66, 55, -900, -900, -900, -900 }, r = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 65, 0, 0, 0, 66, 66, 0, 0, 69, 69, 0, 66, 72, 67, 0, 71, 72, 71, 0, 73, 71, 73, 0, 73, 71, 72, 0, 72, 72, 72, 0, 71, 72, 71, 0, 72, 72, 72, 68, 72, 72, 72, 69, 71, 72, 71, 70, 72, 72, 72, 71, 71, 72, 71, 72, 73, 71, 73, 72, 72, 70, 72, 72, 69, 69, 70, 71, 67, 67, 67, 69, 66, 64, 67, 67, 61, 58, 61, 62, 53, 48, 50, 0, 24, 31, 24, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }, x = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 59, 59, 63, 63, 65, 72, 73, 63, 0, 0, 71, 71, 66, 66, 0, 72, 71, 0, 67, 67, 71, 71, 66, 66, 68, 69, 69, 66, 64, 66, 66, 67, 58, 58, 53, 46, 21, 21, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 } },
	hair_spiky = { b = 27, t = { 74, 97, 109, 113, 128, 117, 103, 106, 87, 87, 22, -900 }, r = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 72, 72, 0, 0, 0, 70, 0, 70, 70, 0, 0, 83, 69, 83, 0, 61, 77, 77, 0, 81, 73, 81, 0, 78, 73, 78, 0, 79, 74, 79, 0, 76, 73, 76, 61, 72, 73, 73, 65, 74, 75, 74, 69, 73, 108, 74, 71, 74, 104, 73, 71, 74, 99, 74, 72, 73, 93, 73, 72, 74, 86, 74, 73, 73, 70, 73, 72, 71, 71, 70, 72, 69, 66, 69, 69, 71, 66, 71, 68, 67, 76, 67, 64, 56, 80, 56, 56, 64, 76, 64, 55, 76, 83, 76, 39, 66, 94, 66, 53, 68, 100, 68, 51, 72, 26, 72, 38, 75, 28, 75, 39, 71, 33, 71, 34, 78, 39, 78, 41, 49, 45, 49, 44, 50, 51, 50, 42, 50, 0, 50, 46, 0, 0, 0 }, x = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 59, 59, 63, 63, 65, 65, 63, 68, 69, 69, 64, 69, 68, 70, 70, 70, 69, 0, 70, 71, 70, 71, 0, 0, 70, 71, 68, 0, 62, 68, 67, 67, 57, 59, 52, 52, 63, 63, 49, 49, 65, 65, 67, 67, 71, 71, 74, 74, 70, 70, 76, 76, 0, 0, 41, 41, 0, 0, 0, 0 } },
	hair_messy = { b = 28, t = { 69, 75, 91, 96, 92, 90, 66, 50, -12, -900, -900, -900 }, r = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 71, 71, 0, 70, 70, 0, 0, 67, 80, 69, 0, 81, 70, 82, 0, 81, 78, 79, 0, 79, 73, 79, 0, 79, 74, 77, 0, 71, 74, 73, 61, 75, 74, 75, 0, 73, 74, 74, 0, 73, 74, 73, 69, 74, 74, 73, 71, 71, 74, 74, 72, 73, 74, 73, 72, 72, 73, 73, 72, 73, 72, 73, 71, 71, 70, 68, 70, 68, 68, 69, 67, 66, 67, 68, 62, 65, 64, 64, 61, 56, 57, 59, 27, 42, 45, 43, 0, 30, 42, 34, 0, 31, 46, 33, 0, 31, 58, 33, 0, 33, 50, 32, 0, 0, 0, 33, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }, x = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 59, 59, 63, 63, 65, 77, 76, 63, 0, 72, 64, 64, 73, 71, 0, 72, 73, 0, 67, 72, 69, 70, 72, 70, 67, 71, 69, 66, 61, 67, 64, 68, 65, 61, 56, 59, 41, 43, 27, 29, 30, 29, 31, 30, 33, 29, 0, 32, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 } },
	hair_buzz = { b = 55, t = { 66, 66, 66, 65, 64, 60, 50, -900, -900, -900, -900, -900 }, r = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 64, 0, 0, 0, 64, 0, 0, 0, 64, 0, 0, 64, 64, 64, 0, 64, 64, 64, 0, 64, 64, 64, 0, 64, 64, 64, 0, 64, 64, 64, 0, 64, 65, 64, 64, 64, 65, 64, 64, 64, 65, 64, 63, 64, 65, 64, 63, 64, 65, 64, 63, 64, 64, 64, 62, 63, 63, 63, 60, 61, 62, 61, 58, 59, 60, 59, 52, 55, 54, 55, 45, 49, 49, 49, 17, 21, 28, 22, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }, x = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 63, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 63, 63, 63, 63, 62, 62, 60, 60, 58, 58, 53, 53, 43, 42, 21, 22, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 } },
	hair_mohawk = { b = 40, t = { 93, 112, 114, 114, 113, 108, 98, 97, 73, 70, 66, -900 }, r = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 61, 0, 0, 0, 64, 0, 0, 0, 64, 0, 0, 0, 64, 0, 0, 0, 67, 0, 0, 0, 71, 0, 0, 0, 81, 0, 0, 0, 85, 0, 0, 0, 98, 0, 0, 0, 92, 0, 78, 0, 85, 0, 78, 0, 90, 0, 81, 0, 103, 0, 87, 0, 97, 0, 90, 0, 90, 0, 92, 0, 82, 8, 73, 27, 87, 23, 68, 24, 93, 27, 76, 24, 101, 24, 71, 21, 85, 21, 77, 12, 63, 0, 72, 17, 64, 17, 73, 19, 67, 16, 69, 20, 74, 17, 65, 20, 80, 18, 40, 24, 53, 22, 33, 20, 60, 29, 0, 21, 45, 25, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }, x = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 8, 0, 8, 8, 23, 23, 19, 23, 21, 21, 20, 20, 11, 12, 13, 14, 14, 14, 16, 16, 17, 17, 18, 18, 19, 21, 20, 19, 0, 0, 0, 0, 0, 0 } },
	hair_ponytail_high = { b = 30, t = { 68, 68, 67, 77, 79, 71, 85, 81, 82, 62, -900, -900 }, r = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 86, 0, 0, 0, 77, 0, 0, 0, 0, 0, 0, 0, 89, 0, 0, 0, 90, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 93, 0, 0, 0, 94, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 95, 0, 0, 71, 0, 71, 0, 0, 0, 0, 0, 72, 0, 72, 0, 72, 95, 72, 0, 0, 65, 0, 0, 73, 70, 73, 0, 70, 94, 70, 0, 73, 96, 73, 0, 72, 73, 72, 0, 74, 73, 74, 0, 74, 93, 74, 0, 75, 96, 75, 69, 74, 74, 74, 71, 75, 74, 75, 72, 74, 92, 74, 71, 74, 95, 74, 70, 72, 72, 72, 71, 71, 71, 71, 68, 67, 92, 67, 63, 65, 95, 65, 64, 62, 93, 62, 57, 55, 85, 55, 0, 0, 87, 0, 0, 0, 87, 0, 0, 0, 84, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }, x = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 59, 59, 68, 68, 66, 66, 69, 69, 72, 72, 71, 71, 75, 75, 72, 72, 73, 73, 73, 73, 71, 71, 68, 68, 67, 67, 63, 63, 59, 59, 56, 56, 38, 38, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 } },
	hair_ponytail_low = { b = 29, t = { 70, 69, 69, 69, 70, 69, 64, 47, -5, -900, -900, -900 }, r = { 0, 0, 80, 0, 0, 0, 0, 0, 0, 0, 81, 0, 0, 0, 0, 0, 0, 0, 82, 0, 0, 0, 0, 0, 0, 0, 84, 0, 0, 0, 0, 0, 0, 0, 86, 0, 0, 0, 0, 0, 0, 0, 88, 0, 0, 0, 80, 0, 0, 0, 89, 0, 0, 0, 85, 0, 0, 0, 89, 0, 0, 0, 89, 0, 0, 69, 86, 69, 0, 0, 90, 0, 0, 71, 84, 71, 0, 0, 86, 0, 0, 72, 86, 72, 0, 65, 81, 65, 0, 73, 82, 73, 0, 70, 79, 70, 0, 74, 74, 74, 0, 75, 74, 75, 0, 75, 75, 75, 0, 75, 73, 75, 61, 75, 74, 75, 68, 74, 73, 74, 71, 73, 73, 73, 72, 71, 73, 71, 72, 72, 71, 72, 71, 71, 68, 71, 69, 67, 70, 67, 67, 67, 67, 67, 63, 64, 61, 64, 56, 56, 56, 56, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }, x = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 59, 59, 63, 63, 65, 65, 66, 66, 63, 63, 72, 72, 75, 75, 70, 70, 74, 74, 74, 74, 71, 71, 70, 70, 71, 71, 70, 70, 67, 67, 63, 63, 59, 59, 55, 55, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 } },
	hair_twin_buns = { b = 32, t = { 72, 72, 97, 100, 100, 99, 93, 45, -900, -900, -900, -900 }, r = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 69, 0, 69, 0, 0, 0, 0, 0, 71, 71, 71, 0, 61, 71, 61, 0, 72, 65, 72, 0, 65, 71, 65, 0, 73, 0, 73, 0, 65, 72, 65, 0, 72, 70, 72, 61, 70, 72, 70, 0, 72, 72, 72, 61, 73, 72, 73, 68, 72, 74, 72, 66, 74, 74, 74, 71, 73, 72, 73, 71, 73, 72, 73, 70, 70, 69, 70, 68, 68, 65, 68, 62, 66, 64, 66, 64, 64, 60, 64, 57, 67, 56, 67, 27, 69, 60, 69, 0, 68, 63, 68, 0, 68, 61, 69, 0, 66, 58, 65, 0, 62, 53, 63, 0, 58, 42, 58, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }, x = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 59, 59, 63, 63, 65, 65, 63, 63, 69, 69, 70, 70, 70, 70, 70, 70, 72, 72, 68, 68, 72, 72, 71, 71, 70, 70, 67, 67, 64, 64, 63, 63, 61, 60, 62, 61, 63, 64, 64, 63, 59, 60, 58, 57, 50, 51, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 } },
	hair_braid = { b = 25, t = { 74, 75, 75, 75, 68, 61, 54, 37, 32, -900, -900, -900 }, r = { 0, 0, 0, 0, 0, 0, 77, 0, 0, 0, 82, 0, 0, 0, 82, 0, 0, 0, 81, 0, 0, 0, 81, 0, 0, 0, 84, 0, 0, 0, 87, 0, 0, 0, 86, 0, 0, 0, 87, 0, 0, 0, 86, 0, 0, 0, 87, 0, 0, 0, 87, 0, 0, 0, 87, 0, 0, 0, 87, 0, 0, 0, 86, 0, 0, 71, 87, 71, 0, 0, 86, 0, 0, 72, 87, 72, 0, 72, 87, 72, 0, 72, 86, 72, 0, 73, 87, 73, 0, 65, 87, 65, 0, 73, 87, 73, 71, 73, 87, 73, 65, 65, 86, 65, 71, 73, 87, 73, 71, 72, 83, 72, 73, 72, 87, 72, 66, 74, 86, 74, 71, 71, 83, 71, 66, 70, 80, 70, 65, 65, 69, 65, 60, 62, 64, 62, 58, 60, 63, 60, 52, 56, 56, 56, 45, 53, 54, 53, 34, 45, 43, 45, 30, 37, 26, 37, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }, x = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 62, 62, 65, 65, 64, 64, 64, 64, 64, 64, 62, 62, 65, 65, 64, 64, 62, 62, 0, 0, 60, 60, 54, 54, 49, 49, 42, 42, 36, 36, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 } },
	hair_hime = { b = 28, t = { 75, 78, 78, 76, 74, 71, 67, 49, -6, -32, -900, -900 }, r = { 0, 93, 0, 93, 0, 95, 95, 95, 0, 95, 95, 95, 0, 0, 0, 0, 0, 0, 0, 0, 0, 98, 98, 98, 0, 80, 96, 79, 0, 95, 95, 95, 0, 97, 0, 97, 0, 99, 0, 99, 0, 80, 99, 79, 0, 95, 96, 95, 0, 93, 0, 93, 0, 93, 0, 93, 0, 0, 93, 0, 0, 94, 91, 94, 0, 95, 91, 95, 0, 82, 95, 82, 0, 85, 83, 85, 0, 84, 78, 84, 72, 77, 78, 77, 0, 78, 84, 78, 72, 75, 82, 75, 0, 74, 72, 74, 72, 75, 75, 75, 61, 74, 74, 67, 72, 76, 75, 76, 72, 77, 74, 77, 71, 75, 77, 75, 72, 75, 75, 75, 75, 75, 75, 75, 73, 74, 74, 74, 73, 74, 73, 74, 70, 73, 74, 73, 70, 68, 70, 70, 70, 69, 68, 68, 62, 67, 64, 63, 61, 62, 56, 57, 47, 53, 46, 46, 0, 31, 29, 32, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }, x = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 73, 73, 0, 0, 74, 74, 0, 0, 59, 59, 74, 74, 65, 65, 72, 72, 72, 0, 65, 65, 76, 76, 72, 72, 0, 74, 74, 69, 66, 71, 73, 74, 70, 70, 71, 71, 63, 63, 63, 67, 66, 58, 57, 54, 53, 42, 31, 31, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 } },
	hair_afro = { b = 47, t = { 110, 110, 109, 105, 103, 98, 90, 83, 78, 68, 41, -900 }, r = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 68, 0, 69, 0, 82, 80, 82, 0, 86, 87, 87, 0, 91, 88, 91, 41, 92, 93, 92, 0, 95, 96, 92, 0, 96, 97, 95, 84, 92, 99, 98, 74, 100, 102, 97, 86, 99, 104, 101, 46, 96, 103, 102, 87, 102, 103, 101, 76, 102, 104, 101, 85, 101, 103, 101, 88, 100, 105, 96, 45, 102, 102, 101, 91, 98, 100, 101, 69, 94, 101, 100, 89, 97, 101, 89, 81, 96, 97, 99, 78, 93, 96, 98, 82, 89, 90, 95, 75, 87, 92, 91, 78, 84, 91, 82, 77, 84, 86, 85, 69, 77, 81, 73, 66, 71, 79, 71, 57, 64, 68, 64, 55, 57, 59, 59, 41, 50, 53, 53, 36, 36, 43, 43, 21, 23, 27, 30, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }, x = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 63, 66, 77, 80, 84, 85, 78, 75, 89, 90, 89, 89, 93, 92, 92, 91, 79, 96, 97, 94, 90, 95, 95, 97, 98, 97, 89, 100, 97, 81, 99, 99, 96, 100, 94, 97, 94, 88, 90, 95, 89, 91, 88, 89, 84, 86, 76, 82, 84, 76, 74, 72, 63, 70, 59, 63, 56, 56, 45, 52, 33, 39, 22, 23, 0, 0, 0, 0, 0, 0, 0, 0 } },
	hair_locs = { b = 27, t = { 69, 81, 77, 80, 78, 74, 61, 55, 16, -29, -900, -900 }, r = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 83, 0, 0, 95, 81, 95, 0, 0, 83, 0, 0, 0, 0, 0, 0, 0, 86, 0, 0, 97, 97, 97, 0, 0, 86, 0, 0, 0, 85, 0, 0, 0, 85, 0, 81, 96, 96, 96, 81, 81, 85, 81, 0, 0, 77, 0, 82, 81, 85, 82, 82, 92, 95, 92, 0, 0, 95, 0, 80, 80, 79, 80, 79, 83, 75, 83, 0, 66, 85, 66, 77, 76, 79, 77, 77, 77, 77, 75, 0, 67, 77, 67, 75, 78, 78, 77, 75, 78, 82, 78, 0, 0, 82, 0, 75, 79, 79, 79, 75, 78, 0, 79, 68, 76, 0, 76, 72, 76, 75, 76, 72, 77, 73, 77, 69, 63, 67, 64, 71, 68, 70, 71, 66, 69, 67, 70, 56, 61, 65, 61, 48, 58, 53, 59, 51, 54, 53, 54, 13, 44, 32, 44, 12, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }, x = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 80, 79, 79, 80, 0, 0, 81, 79, 78, 80, 0, 0, 78, 76, 75, 77, 64, 64, 75, 74, 73, 75, 0, 0, 76, 75, 76, 76, 0, 0, 79, 77, 76, 79, 64, 64, 76, 73, 71, 74, 0, 0, 68, 67, 65, 66, 56, 55, 58, 57, 44, 44, 44, 43, 4, 4, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 } },
	hair_topknot = { b = 55, t = { 69, 70, 70, 97, 103, 103, 101, 97, -900, -900, -900, -900 }, r = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 64, 0, 0, 64, 64, 0, 0, 64, 64, 64, 61, 64, 64, 64, 64, 63, 64, 63, 63, 63, 64, 63, 63, 62, 63, 63, 61, 61, 62, 61, 56, 59, 61, 58, 54, 54, 59, 55, 45, 47, 71, 48, 32, 38, 75, 39, 0, 0, 78, 0, 0, 0, 79, 0, 0, 0, 80, 0, 0, 0, 77, 0, 0, 0, 75, 0, 0, 0, 71, 0, 0, 0, 66, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }, x = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 61, 63, 63, 63, 62, 61, 62, 60, 60, 56, 56, 52, 52, 47, 47, 30, 30, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 } },
	hair_slick = { b = 28, t = { 68, 72, 72, 72, 67, 65, 52, -900, -900, -900, -900, -900 }, r = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 64, 0, 0, 61, 67, 61, 0, 67, 64, 67, 0, 67, 65, 67, 0, 67, 65, 67, 64, 66, 68, 66, 65, 68, 66, 68, 67, 68, 0, 68, 68, 68, 0, 68, 67, 68, 68, 68, 67, 67, 0, 67, 66, 66, 66, 66, 66, 65, 63, 65, 64, 64, 62, 64, 61, 62, 61, 62, 58, 60, 56, 60, 53, 54, 52, 54, 44, 46, 38, 46, 39, 39, 34, 39, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }, x = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 57, 57, 59, 59, 66, 66, 64, 64, 66, 66, 65, 65, 68, 68, 66, 66, 67, 67, 67, 67, 66, 66, 64, 64, 64, 64, 59, 59, 58, 58, 53, 53, 45, 45, 34, 34, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 } },
	hair_twintails = { b = 28, t = { 74, 76, 76, 74, 72, 69, 64, 56, 67, 48, 49, 55 }, r = { 0, 0, 0, 0, 0, 117, 105, 119, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 121, 110, 124, 0, 0, 0, 0, 0, 0, 0, 0, 0, 113, 113, 110, 0, 124, 0, 127, 0, 0, 0, 0, 0, 0, 0, 0, 0, 115, 115, 113, 0, 129, 115, 130, 0, 0, 0, 0, 0, 0, 0, 0, 0, 121, 118, 121, 0, 133, 0, 133, 0, 70, 73, 70, 0, 118, 118, 72, 0, 123, 123, 123, 0, 136, 0, 135, 0, 65, 74, 72, 0, 117, 120, 120, 0, 123, 123, 123, 0, 119, 75, 128, 0, 136, 75, 134, 0, 114, 116, 116, 61, 118, 118, 118, 68, 73, 74, 73, 65, 123, 105, 127, 71, 129, 106, 105, 70, 106, 106, 106, 70, 109, 90, 108, 67, 113, 89, 113, 62, 87, 66, 87, 64, 87, 60, 87, 56, 87, 54, 87, 35, 48, 42, 43, 0, 0, 24, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }, x = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 59, 59, 63, 63, 65, 72, 72, 63, 0, 0, 72, 72, 66, 66, 0, 73, 73, 0, 66, 66, 72, 72, 0, 0, 70, 71, 70, 65, 62, 64, 66, 67, 58, 59, 54, 56, 42, 43, 1, 4, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 } },
	hair_side_swept = { b = 28, t = { 69, 75, 75, 73, 70, 68, 64, 58, -900, -900, -900, -900 }, r = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 68, 0, 0, 0, 74, 68, 0, 67, 74, 67, 0, 69, 74, 71, 0, 74, 72, 74, 0, 74, 72, 74, 0, 71, 73, 72, 0, 72, 73, 72, 0, 73, 74, 73, 61, 73, 74, 66, 65, 73, 73, 73, 0, 72, 74, 73, 61, 73, 73, 73, 70, 73, 74, 72, 72, 72, 73, 73, 74, 72, 72, 72, 74, 71, 71, 73, 75, 70, 70, 69, 75, 68, 68, 69, 72, 67, 65, 68, 68, 62, 60, 63, 51, 58, 54, 56, 0, 33, 39, 36, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }, x = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 66, 0, 59, 59, 74, 73, 65, 65, 68, 72, 72, 0, 69, 64, 72, 73, 0, 0, 69, 73, 72, 69, 69, 64, 67, 72, 71, 68, 67, 69, 68, 68, 63, 65, 60, 62, 57, 48, 33, 36, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 } },
	hair_shaggy = { b = 26, t = { 76, 78, 79, 76, 75, 71, 68, 50, -56, -900, -900, -900 }, r = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 88, 84, 0, 0, 67, 84, 0, 66, 74, 79, 0, 0, 77, 75, 0, 76, 68, 74, 0, 68, 74, 75, 0, 75, 69, 75, 0, 74, 73, 71, 0, 76, 73, 76, 0, 73, 79, 80, 0, 80, 73, 75, 0, 76, 76, 78, 0, 76, 74, 76, 61, 78, 75, 76, 66, 75, 75, 75, 0, 74, 76, 73, 69, 75, 76, 76, 66, 74, 74, 74, 71, 73, 76, 73, 72, 75, 73, 75, 71, 74, 74, 72, 72, 73, 72, 73, 71, 72, 72, 68, 69, 69, 68, 70, 67, 69, 67, 69, 64, 67, 63, 63, 62, 62, 59, 62, 46, 55, 48, 46, 0, 33, 30, 33, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }, x = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 63, 0, 0, 0, 0, 73, 0, 62, 65, 0, 71, 72, 65, 66, 70, 69, 63, 71, 66, 63, 78, 76, 70, 72, 73, 66, 74, 74, 71, 73, 75, 74, 73, 71, 71, 72, 74, 73, 71, 69, 72, 71, 68, 62, 69, 66, 68, 66, 60, 58, 61, 55, 44, 31, 33, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 } },
	hair_shell = { b = 24, t = { 74, 74, 73, 70, 66, 59, 50, 30, -900, -900, -900, -900 }, r = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 57, 0, 0, 0, 63, 0, 0, 0, 67, 0, 0, 67, 66, 67, 0, 68, 67, 68, 0, 68, 70, 66, 0, 70, 68, 70, 0, 69, 70, 69, 0, 72, 73, 72, 0, 73, 71, 71, 0, 74, 74, 71, 76, 73, 71, 72, 71, 73, 70, 70, 73, 72, 72, 71, 64, 70, 69, 70, 70, 68, 66, 68, 61, 65, 66, 64, 64, 64, 58, 64, 56, 58, 58, 58, 57, 55, 57, 55, 49, 48, 46, 47, 40, 42, 44, 43, 30, 29, 30, 29, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }, x = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 62, 61, 66, 66, 66, 63, 64, 66, 67, 66, 67, 66, 67, 67, 67, 66, 65, 66, 66, 65, 63, 63, 63, 64, 62, 62, 58, 58, 56, 56, 50, 50, 47, 47, 39, 39, 27, 27, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 } },
	hair_tied = { b = 28, t = { 69, 69, 68, 65, 61, 55, 47, 28, -900, -900, -900, -900 }, r = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 61, 0, 0, 0, 65, 0, 0, 0, 69, 0, 0, 70, 65, 70, 0, 69, 68, 69, 0, 69, 71, 69, 0, 71, 69, 71, 1, 66, 72, 66, 0, 72, 71, 72, 0, 69, 69, 69, 74, 74, 71, 74, 68, 69, 65, 69, 72, 72, 67, 72, 62, 66, 68, 66, 68, 68, 61, 68, 63, 63, 61, 63, 62, 59, 53, 59, 57, 55, 52, 55, 50, 50, 42, 50, 42, 41, 41, 41, 28, 29, 29, 29, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }, x = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 64, 64, 65, 65, 66, 66, 66, 66, 66, 66, 65, 65, 65, 65, 64, 65, 64, 64, 63, 62, 61, 60, 59, 58, 55, 55, 51, 51, 46, 47, 38, 38, 24, 24, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 } },
}

-- the box a sculpted cut's mesh was made for (R6Rig.HAIR), by its kit role
local function hairBoxOf(key: string): any
	return R6Rig.HAIR[key] or (if key == "hair_tied" then R6Rig.HAIR.tied elseif key == "hair_shell" then R6Rig.HAIR.shell else nil)
end
local function shellKey(shellPart: BasePart): string?
	local style = shellPart:GetAttribute("MeshStyle")
	if type(style) == "string" and R6Rig.HAIR_FIT[style] then
		return style
	end
	local r = shellPart:GetAttribute("MeshRole")
	return if type(r) == "string" and R6Rig.HAIR_FIT[r] then r else nil
end
-- (the cut's box moved up or down and shortened: a point at height y goes to a * y + c)
local function placeShell(head: BasePart, shellPart: BasePart, box: any, a: number, c: number)
	shellPart.Size = Vector3.new(box.size.X, box.size.Y * a, box.size.Z)
	shellPart.CFrame = head.CFrame * CFrame.new(box.centre.X, a * box.centre.Y + c, box.centre.Z)
end
local function shellMap(head: BasePart, shellPart: BasePart, box: any): (number, number)
	local a = shellPart.Size.Y / box.size.Y
	return a, head.CFrame:ToObjectSpace(shellPart.CFrame).Position.Y - a * box.centre.Y
end

-- a part's box in the head's space (its lowest and highest corner); a piece within 20 degrees of
-- level is measured as if level (a tilted beret is no taller for it)
local function headBox(head: BasePart, p: BasePart): (Vector3, Vector3)
	local rel = head.CFrame:ToObjectSpace(p.CFrame)
	local h = p.Size / 2
	if p:IsA("Part") and p.Shape == Enum.PartType.Ball then
		local d = math.min(h.X, h.Y, h.Z)
		h = Vector3.new(d, d, d)
	end
	local cols = { rel.RightVector, rel.UpVector, -rel.LookVector }
	local hs = { h.X, h.Y, h.Z }
	local function extent(axis: string): number
		local sum, best, bestH = 0, 0, 0
		for i = 1, 3 do
			local v = math.abs((cols[i] :: any)[axis])
			sum += v * hs[i]
			if v > best then
				best, bestH = v, hs[i]
			end
		end
		return if best >= 0.94 then bestH else sum
	end
	local e = Vector3.new(extent("X"), extent("Y"), extent("Z"))
	return rel.Position - e, rel.Position + e
end

-- the block hair pieces' shape (each one its shape in its box, R6Rig.pieceShape, in the head's space): how far out they
-- reach in each thin band up the head and each quarter (r), and to each side in the side band (x),
-- and how high in each thin ring out from the axis (t). Their surface is walked down its meridians
-- and each step counted in every band and ring it crosses, so a thin band (a visor's rim) can't
-- slip between two points of it
local PB, PB0, PBN = 0.02, -1.5, 150 -- (bands 0.02 tall, from -1.5)
local PR, PRN = 0.02, 90 -- (rings 0.02 wide)
type Pieces = { r: { [number]: number }, t: { [number]: number }, x: { [number]: number } }
local PIECE_PAD = 0.005 -- (and a little more: what the walk can miss between its points)
-- (points round a unit ball: 13 latitudes, each 16 round, south to north)
local BALL: { { number } } = {}
for la = 0, 12 do
	local a = math.rad(-90 + la * 15)
	local row = {}
	for k = 1, 16 do
		local lo = math.rad(k * 22.5)
		table.insert(row, math.cos(a) * math.cos(lo))
		table.insert(row, math.sin(a))
		table.insert(row, math.cos(a) * math.sin(lo))
	end
	BALL[la + 1] = row
end
-- with the mesh kit a block piece is drawn as its role's mesh, filling its box: fuller than a ball
-- (a pillow, a block with its edges rounded). Each one's reach out from its axis, in hundredths of
-- its half size: 13 rows up it (from its foot, a sixth of its half height apart), each 16 round
-- (BALL's), from tools/blender/out/kit_mesh.json (its points and points across its triangles,
-- each in the row and the direction nearest it; rounded up)
R6Rig.PIECE_FIT = {
	hair_cap = { 72, 77, 72, 69, 72, 77, 72, 69, 72, 77, 72, 69, 72, 77, 72, 69, 92, 98, 91, 88, 92, 98, 91, 88, 92, 98, 91, 88, 92, 98, 91, 88, 101, 106, 101, 95, 101, 106, 101, 95, 101, 106, 101, 95, 101, 106, 101, 95, 109, 110, 108, 99, 109, 110, 108, 99, 109, 110, 108, 99, 109, 110, 108, 99, 112, 113, 112, 100, 112, 113, 112, 100, 112, 113, 112, 100, 112, 113, 112, 100, 112, 113, 112, 100, 112, 113, 112, 100, 112, 113, 112, 100, 112, 113, 112, 100, 112, 113, 112, 100, 112, 113, 112, 100, 112, 113, 112, 100, 112, 113, 112, 100, 112, 113, 112, 101, 112, 113, 112, 101, 112, 113, 112, 101, 112, 113, 112, 101, 111, 113, 111, 100, 111, 113, 111, 100, 111, 113, 111, 100, 111, 113, 111, 100, 108, 110, 108, 98, 108, 110, 108, 98, 108, 110, 108, 98, 108, 110, 108, 98, 103, 105, 103, 94, 103, 105, 103, 94, 103, 105, 103, 94, 103, 105, 103, 94, 92, 94, 92, 85, 92, 94, 92, 85, 92, 94, 92, 85, 92, 94, 92, 85, 65, 66, 65, 60, 65, 66, 65, 60, 65, 66, 65, 60, 65, 66, 65, 60 },
	hair_back = { 105, 124, 112, 94, 112, 124, 105, 90, 101, 132, 93, 84, 93, 132, 101, 90, 105, 125, 118, 100, 118, 125, 105, 94, 108, 134, 109, 91, 109, 134, 108, 94, 106, 125, 118, 100, 118, 125, 106, 96, 111, 134, 109, 91, 109, 134, 111, 96, 106, 125, 118, 100, 118, 125, 106, 100, 111, 134, 109, 91, 109, 134, 111, 100, 103, 125, 118, 100, 118, 125, 103, 102, 111, 134, 109, 91, 109, 134, 111, 102, 106, 118, 0, 0, 0, 118, 106, 102, 111, 0, 0, 0, 0, 0, 111, 102, 106, 125, 118, 100, 118, 125, 106, 102, 111, 134, 109, 91, 109, 134, 111, 102, 106, 125, 118, 100, 118, 125, 106, 102, 111, 134, 109, 91, 109, 134, 111, 102, 106, 125, 118, 100, 118, 125, 106, 102, 111, 134, 109, 91, 109, 134, 111, 102, 110, 124, 116, 97, 114, 124, 110, 100, 109, 132, 96, 87, 96, 132, 109, 100, 106, 119, 109, 91, 109, 119, 106, 96, 106, 125, 90, 81, 90, 125, 106, 96, 100, 113, 90, 81, 90, 113, 100, 90, 101, 116, 81, 71, 81, 116, 101, 90, 79, 81, 53, 49, 53, 78, 76, 71, 78, 56, 44, 39, 44, 56, 75, 71 },
	hair_fringe = { 107, 116, 0, 0, 0, 116, 107, 93, 105, 116, 0, 0, 0, 116, 105, 93, 107, 123, 111, 100, 111, 123, 107, 95, 109, 123, 111, 100, 111, 123, 109, 95, 109, 123, 111, 100, 111, 123, 109, 96, 107, 123, 111, 100, 111, 123, 107, 96, 110, 120, 0, 0, 0, 121, 110, 0, 110, 121, 0, 0, 0, 120, 110, 0, 110, 123, 111, 100, 111, 123, 110, 97, 110, 123, 111, 100, 111, 123, 110, 97, 110, 123, 111, 100, 111, 123, 110, 99, 104, 123, 111, 100, 111, 123, 104, 99, 110, 123, 111, 100, 111, 123, 110, 100, 110, 123, 111, 100, 111, 123, 110, 100, 106, 123, 111, 100, 111, 123, 106, 102, 110, 123, 111, 100, 111, 123, 110, 102, 110, 123, 111, 100, 111, 123, 110, 102, 110, 123, 111, 100, 111, 123, 110, 102, 109, 120, 107, 96, 107, 119, 109, 100, 109, 119, 107, 96, 107, 120, 109, 100, 108, 113, 100, 88, 100, 113, 108, 97, 107, 113, 100, 88, 100, 113, 107, 97, 101, 107, 89, 76, 89, 107, 101, 93, 101, 107, 89, 76, 89, 107, 101, 93, 81, 59, 43, 36, 43, 59, 79, 78, 81, 59, 43, 36, 43, 59, 79, 78 },
	hair_side = { 0, 99, 101, 0, 101, 99, 0, 0, 0, 102, 101, 0, 101, 102, 0, 0, 117, 114, 106, 92, 106, 114, 117, 100, 117, 114, 106, 92, 106, 114, 117, 100, 0, 111, 106, 97, 106, 111, 0, 0, 0, 114, 106, 97, 106, 114, 0, 0, 117, 114, 106, 101, 106, 114, 117, 100, 117, 109, 106, 101, 106, 109, 117, 100, 117, 114, 104, 101, 101, 114, 117, 100, 117, 114, 101, 101, 104, 114, 117, 100, 117, 114, 106, 101, 106, 114, 117, 100, 117, 114, 106, 101, 106, 114, 117, 100, 117, 114, 106, 101, 106, 114, 117, 100, 117, 114, 106, 101, 106, 114, 117, 100, 117, 114, 106, 101, 106, 114, 117, 100, 117, 114, 106, 101, 106, 114, 117, 100, 117, 114, 106, 101, 106, 114, 117, 100, 117, 114, 106, 101, 106, 114, 117, 100, 114, 109, 103, 99, 103, 109, 114, 96, 114, 110, 103, 99, 103, 110, 114, 96, 93, 103, 101, 93, 101, 103, 93, 84, 93, 103, 101, 93, 101, 103, 93, 84, 86, 97, 94, 90, 94, 97, 86, 76, 86, 97, 94, 90, 94, 97, 86, 76, 42, 54, 72, 71, 71, 54, 42, 36, 42, 54, 72, 71, 71, 54, 42, 36 },
	hair_fall = { 90, 117, 91, 76, 104, 117, 90, 78, 87, 117, 104, 76, 91, 117, 87, 78, 94, 120, 115, 102, 115, 120, 94, 87, 95, 120, 115, 102, 115, 120, 95, 87, 103, 121, 115, 102, 115, 121, 103, 93, 103, 121, 115, 102, 115, 121, 103, 93, 105, 122, 0, 0, 115, 122, 105, 96, 104, 122, 115, 0, 0, 122, 104, 96, 106, 116, 116, 102, 113, 116, 106, 97, 105, 0, 113, 102, 116, 0, 105, 97, 103, 123, 116, 102, 116, 123, 103, 98, 106, 123, 116, 102, 116, 123, 106, 98, 107, 125, 117, 102, 116, 125, 107, 99, 107, 125, 116, 102, 117, 125, 107, 99, 108, 113, 0, 0, 0, 113, 108, 100, 101, 0, 0, 0, 0, 0, 101, 100, 109, 126, 116, 102, 117, 126, 109, 101, 108, 126, 117, 102, 116, 126, 108, 101, 110, 127, 117, 102, 117, 127, 110, 102, 110, 127, 117, 102, 117, 127, 110, 102, 106, 117, 110, 92, 108, 118, 106, 97, 106, 118, 108, 92, 110, 117, 106, 97, 99, 108, 88, 80, 88, 108, 99, 91, 99, 108, 88, 80, 88, 108, 99, 91, 74, 73, 50, 46, 50, 73, 74, 73, 74, 73, 50, 46, 50, 73, 74, 73 },
	hair_spike = { 87, 93, 86, 93, 87, 93, 87, 94, 88, 95, 89, 95, 89, 95, 88, 94, 90, 96, 89, 96, 90, 96, 90, 97, 91, 97, 91, 97, 91, 97, 90, 97, 94, 101, 94, 100, 94, 101, 94, 100, 94, 101, 94, 100, 94, 101, 94, 100, 90, 97, 91, 97, 91, 97, 90, 96, 89, 95, 89, 95, 89, 95, 89, 96, 86, 93, 88, 94, 87, 93, 86, 91, 84, 89, 82, 89, 83, 89, 84, 91, 78, 85, 81, 87, 82, 85, 79, 82, 75, 78, 71, 77, 72, 78, 74, 82, 71, 78, 75, 80, 75, 78, 71, 73, 65, 67, 60, 65, 60, 67, 65, 73, 66, 74, 71, 76, 71, 74, 66, 67, 58, 60, 52, 56, 53, 60, 58, 67, 55, 65, 64, 68, 63, 65, 55, 51, 44, 42, 36, 39, 37, 40, 44, 50, 46, 51, 56, 60, 56, 54, 45, 34, 30, 22, 20, 22, 20, 22, 30, 36, 41, 47, 53, 56, 53, 47, 41, 26, 21, 13, 12, 13, 12, 13, 21, 26, 0, 25, 42, 46, 42, 25, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 39, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 },
	hair_lock = { 0, 8, 0, 8, 10, 0, 10, 11, 10, 0, 10, 8, 0, 8, 0, 7, 32, 34, 33, 33, 36, 35, 34, 37, 34, 35, 36, 33, 33, 34, 32, 31, 53, 56, 55, 55, 59, 56, 56, 59, 55, 56, 59, 56, 55, 56, 54, 52, 63, 66, 66, 65, 69, 67, 66, 69, 65, 67, 69, 66, 66, 66, 64, 63, 73, 76, 77, 75, 79, 78, 77, 79, 76, 78, 79, 75, 77, 76, 72, 73, 81, 82, 86, 84, 86, 87, 85, 85, 82, 87, 86, 82, 86, 82, 80, 82, 83, 84, 90, 88, 87, 91, 88, 86, 86, 91, 87, 86, 90, 85, 81, 86, 87, 87, 97, 94, 90, 98, 96, 89, 93, 98, 90, 93, 97, 88, 85, 93, 93, 90, 105, 97, 94, 105, 101, 92, 101, 105, 94, 97, 105, 90, 93, 100, 90, 93, 102, 98, 96, 103, 98, 95, 102, 103, 96, 102, 102, 92, 95, 98, 90, 96, 97, 92, 99, 99, 93, 98, 98, 97, 99, 99, 97, 95, 94, 93, 93, 98, 91, 94, 102, 94, 90, 100, 95, 92, 102, 96, 91, 98, 95, 87, 81, 84, 79, 83, 88, 80, 81, 87, 79, 80, 88, 80, 79, 84, 79, 75 },
	hair_puff = { 35, 34, 35, 35, 34, 35, 34, 34, 35, 34, 35, 35, 34, 35, 34, 34, 64, 64, 66, 64, 66, 63, 64, 66, 64, 64, 66, 64, 66, 63, 64, 66, 79, 80, 80, 80, 79, 80, 80, 80, 79, 80, 80, 80, 79, 80, 80, 80, 91, 91, 89, 91, 91, 91, 91, 90, 91, 91, 89, 91, 91, 91, 91, 90, 96, 97, 100, 95, 100, 97, 96, 100, 96, 97, 100, 95, 100, 97, 96, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 102, 102, 101, 102, 101, 102, 102, 99, 102, 102, 101, 102, 101, 102, 102, 99, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 96, 97, 100, 95, 100, 97, 96, 100, 96, 97, 100, 95, 100, 97, 96, 100, 91, 91, 91, 91, 89, 91, 91, 90, 91, 91, 91, 91, 89, 91, 91, 90, 80, 80, 79, 80, 80, 80, 79, 80, 80, 80, 79, 80, 80, 80, 79, 80, 64, 63, 66, 64, 66, 64, 64, 66, 64, 63, 66, 64, 66, 64, 64, 66, 34, 35, 34, 35, 35, 34, 35, 34, 34, 35, 34, 35, 35, 34, 35, 34 },
	hair_crest = { 94, 105, 90, 79, 89, 104, 91, 78, 92, 115, 108, 95, 109, 117, 93, 79, 113, 119, 96, 85, 97, 119, 113, 99, 115, 130, 115, 100, 115, 130, 115, 99, 117, 122, 99, 87, 98, 121, 117, 101, 117, 132, 115, 102, 115, 131, 116, 102, 100, 113, 99, 89, 99, 113, 100, 91, 103, 122, 111, 99, 112, 122, 106, 90, 92, 107, 101, 91, 100, 106, 91, 80, 92, 111, 101, 94, 104, 110, 94, 82, 75, 102, 101, 94, 101, 101, 75, 72, 74, 96, 96, 87, 94, 97, 75, 73, 68, 81, 99, 97, 99, 83, 69, 63, 67, 86, 86, 80, 86, 88, 66, 65, 63, 77, 98, 98, 98, 79, 62, 56, 57, 65, 77, 74, 77, 66, 56, 57, 47, 57, 98, 100, 98, 57, 45, 49, 47, 55, 67, 67, 68, 56, 47, 49, 41, 53, 74, 101, 74, 53, 40, 0, 38, 46, 58, 60, 60, 47, 36, 0, 34, 31, 74, 75, 74, 50, 35, 0, 29, 22, 39, 37, 39, 22, 30, 0, 0, 29, 49, 50, 50, 30, 0, 0, 15, 14, 10, 9, 11, 14, 21, 0, 0, 0, 23, 50, 50, 27, 0, 0, 12, 0, 0, 0, 0, 0, 0, 0 },
}
local SHAPE: { [string]: { { number } } } = {}
for role, f in R6Rig.PIECE_FIT do
	local rows = {}
	for la = 0, 12 do
		local row = {}
		for k = 1, 16 do
			local lo, q = math.rad(k * 22.5), f[la * 16 + k] / 100
			table.insert(row, q * math.cos(lo))
			table.insert(row, -1 + la / 6)
			table.insert(row, q * math.sin(lo))
		end
		rows[la + 1] = row
	end
	-- (and the middle of its top, so a flat top counts in to its axis)
	local top = {}
	for _ = 1, 16 do
		table.insert(top, 0)
		table.insert(top, 1)
		table.insert(top, 0)
	end
	rows[14] = top
	SHAPE[role] = rows
end
-- a block hair piece's shape in its box, as drawn: "ball" (a ball, or one stretched to its box by
-- its SpecialMesh), "box", "wedge" (a WedgePart: its slope down toward -Z) or "cyl" (along X); and
-- its half size
local function pieceShape(p: BasePart): (string, Vector3)
	local h = p.Size / 2
	if p:IsA("WedgePart") then
		return "wedge", h
	elseif p:IsA("Part") then
		local shape = (p :: Part).Shape
		if shape == Enum.PartType.Ball then
			local d = math.min(h.X, h.Y, h.Z)
			return "ball", Vector3.new(d, d, d)
		elseif shape == Enum.PartType.Cylinder then
			local d = math.min(h.Y, h.Z)
			return "cyl", Vector3.new(h.X, d, d)
		end
	end
	local sm = p:FindFirstChildOfClass("SpecialMesh")
	if sm then
		h = h * sm.Scale
		if sm.MeshType == Enum.MeshType.Wedge then
			return "wedge", h
		elseif sm.MeshType == Enum.MeshType.Brick then
			return "box", h
		end
		return "ball", h
	end
	return "box", h
end
R6Rig.pieceShape = pieceShape
-- (points round each shape, as BALL's: 13 rows up it (a cylinder's, along it), each 16 round, and
-- the middle of a box's top, a wedge's ridge and a cylinder's ends)
local ROWS: { [string]: { { number } } } = { ball = BALL, box = {}, wedge = {}, cyl = {} }
do
	local function flat(x: number, y: number, z: number): { number }
		local row = {}
		for _ = 1, 16 do
			table.insert(row, x)
			table.insert(row, y)
			table.insert(row, z)
		end
		return row
	end
	for la = 0, 12 do
		local v = -1 + la / 6
		local box, wedge, cyl = {}, {}, {}
		for k = 1, 16 do
			local lo = math.rad(k * 22.5)
			local c, sn = math.cos(lo), math.sin(lo)
			local m = math.max(math.abs(c), math.abs(sn))
			-- (round the square at this height; the wedge's is the part of it behind its slope)
			table.move({ c / m, v, sn / m }, 1, 3, #box + 1, box)
			table.move({ c / m, v, (1 + v) / 2 + sn / m * (1 - v) / 2 }, 1, 3, #wedge + 1, wedge)
			table.move({ v, c, sn }, 1, 3, #cyl + 1, cyl)
		end
		ROWS.box[la + 1], ROWS.wedge[la + 1], ROWS.cyl[la + 2] = box, wedge, cyl
	end
	ROWS.box[14] = flat(0, 1, 0)
	ROWS.wedge[14] = flat(0, 1, 1)
	ROWS.cyl[1], ROWS.cyl[15] = flat(-1, 0, 0), flat(1, 0, 0)
end
local function piecesOf(head: BasePart, parts: { BasePart }, kit: boolean?): Pieces
	local pp: Pieces = { r = table.create(PBN * 4, 0), t = table.create(PRN, -9), x = table.create(PBN * 2, 0) }
	local r, t, x = pp.r, pp.t, pp.x
	-- (the last row's points: where, how far out, which quarter)
	local py, pr, ps = table.create(16, 0), table.create(16, 0), table.create(16, 1)
	local px, pz = table.create(16, 0), table.create(16, 0)
	for _, p in parts do
		local rel = head.CFrame:ToObjectSpace(p.CFrame)
		local h = p.Size / 2
		local role = kit and MeshLibrary.roleOf(p)
		local rows = role and SHAPE[role]
		if not rows then
			local kind
			kind, h = pieceShape(p)
			rows = ROWS[kind]
		end
		local x0, y0, z0, r00, r01, r02, r10, r11, r12, r20, r21, r22 = rel:GetComponents()
		local hx, hy, hz = h.X, h.Y, h.Z
		for la = 1, #rows do
			local row = rows[la]
			for k = 1, 16 do
				local ux, uy, uz = row[k * 3 - 2] * hx, row[k * 3 - 1] * hy, row[k * 3] * hz
				local bx, by, bz = x0 + r00 * ux + r01 * uy + r02 * uz, y0 + r10 * ux + r11 * uy + r12 * uz, z0 + r20 * ux + r21 * uy + r22 * uz
				local rb = math.sqrt(bx * bx + bz * bz)
				local abx = math.abs(bx)
				local sb = if abx <= -bz then 1 elseif abx <= bz then 3 elseif bx > 0 then 2 else 4
				-- (the step down the meridian from the last point to this one)
				local ay, ra, sa, ax, az = by, rb, sb, bx, bz
				if la > 1 then
					ay, ra, sa, ax, az = py[k], pr[k], ps[k], px[k], pz[k]
				end
				py[k], pr[k], ps[k], px[k], pz[k] = by, rb, sb, bx, bz
				local far, top = math.max(ra, rb) + PIECE_PAD, math.max(ay, by) + PIECE_PAD
				-- (and, if the step is in the side band, how far out to the side)
				local side = math.min(az, bz) < FIT_SIDE and math.max(az, bz) > -FIT_SIDE
				local wide = if math.abs(ax) > abx then ax else bx
				local xs, xv = if wide > 0 then 1 else 2, math.abs(wide) + PIECE_PAD
				for j = math.max(1, math.floor((math.min(ay, by) - PB0) / PB) + 1), math.min(PBN, math.floor((top - PB0) / PB) + 1) do
					local kk = (j - 1) * 4
					if r[kk + sa] < far then
						r[kk + sa] = far
					end
					if r[kk + sb] < far then
						r[kk + sb] = far
					end
					if side and x[(j - 1) * 2 + xs] < xv then
						x[(j - 1) * 2 + xs] = xv
					end
				end
				for i = math.floor(math.min(ra, rb) / PR) + 1, math.min(PRN, math.floor(far / PR) + 1) do
					if t[i] < top then
						t[i] = top
					end
				end
			end
		end
	end
	return pp
end
-- (a quick bound on a piece: its box, as far out as its furthest corner at every height it spans)
local function boxPieces(lo: Vector3, hi: Vector3): Pieces
	local pp: Pieces = { r = table.create(PBN * 4, 0), t = table.create(PRN, -9), x = table.create(PBN * 2, 0) }
	local side = lo.Z < FIT_SIDE and hi.Z > -FIT_SIDE
	local far = math.sqrt(math.max(lo.X * lo.X, hi.X * hi.X) + math.max(lo.Z * lo.Z, hi.Z * hi.Z))
	local nx = if lo.X <= 0 and hi.X >= 0 then 0 else math.min(math.abs(lo.X), math.abs(hi.X))
	local nz = if lo.Z <= 0 and hi.Z >= 0 then 0 else math.min(math.abs(lo.Z), math.abs(hi.Z))
	for j = math.max(1, math.floor((lo.Y - PB0) / PB) + 1), math.min(PBN, math.floor((hi.Y - PB0) / PB) + 1) do
		for s = 1, 4 do
			pp.r[(j - 1) * 4 + s] = far
		end
		if side then
			pp.x[(j - 1) * 2 + 1], pp.x[(j - 1) * 2 + 2] = math.max(0, hi.X), math.max(0, -lo.X)
		end
	end
	for i = math.floor(math.sqrt(nx * nx + nz * nz) / PR) + 1, math.min(PRN, math.floor(far / PR) + 1) do
		pp.t[i] = hi.Y
	end
	return pp
end

-- the hair as the fit sees it: the sculpted cut's shape (moved: a, c) and the block pieces'
type Hair = { prof: any?, a: number, c: number, pp: Pieces? }
-- (the block pieces that show: with the kit, those no mesh stands for (the sculpted shell, or a
-- feature's), which the kit draws; without it, those that aren't hidden)
local function hairPieces(model: Model, kit: boolean): { BasePart }
	local out = {}
	for _, c in model:GetChildren() do
		if (c:IsA("Part") or c:IsA("WedgePart")) and string.sub(c.Name, 1, 4) == "Hair" and c.Name ~= "HairShell" and c:GetAttribute("HatFit") == nil
			and c:GetAttribute("FitWith") == nil and (if kit then c:GetAttribute("CoveredBy") == nil else c.Transparency < 1) then
			table.insert(out, c)
		end
	end
	return out
end
local function hairOf(head: BasePart, model: Model, kit: boolean): Hair
	local hair: Hair = { a = 1, c = 0, pp = piecesOf(head, hairPieces(model, kit), kit) }
	local shellPart = model:FindFirstChild("HairShell") :: BasePart?
	local key = shellPart and shellKey(shellPart)
	if kit and shellPart and key then
		hair.prof = R6Rig.HAIR_FIT[key]
		hair.a, hair.c = shellMap(head, shellPart, hairBoxOf(key))
	end
	return hair
end
-- the highest hair between two radii out from the head's axis (-9: none)
local function hairTop(hair: Hair, r0: number, r1: number): number
	local best = -9
	local prof = hair.prof
	if prof then
		for i = math.floor(r0 / FIT_STEP + 1e-6) + 1, math.min(FIT_RINGS, math.ceil(r1 / FIT_STEP - 1e-6)) do
			if prof.t[i] > -900 then
				best = math.max(best, hair.a * prof.t[i] / 100 + hair.c)
			end
		end
	end
	local pp = hair.pp
	if pp then
		for i = math.floor(r0 / PR + 1e-6) + 1, math.min(PRN, math.ceil(r1 / PR - 1e-6)) do
			local v = pp.t[i]
			if v > best then
				best = v
			end
		end
	end
	return best
end
-- how far out from the head's axis the hair reaches between two heights (in one quarter, or any)
local function hairOut(hair: Hair, y0: number, y1: number, sector: number?): number
	local best = 0
	local prof = hair.prof
	if prof then
		local s0, s1 = (y0 - hair.c) / hair.a, (y1 - hair.c) / hair.a
		for j = math.max(1, math.floor((s0 - FIT_Y0) / FIT_BAND) + 1), math.min(FIT_BANDS, math.floor((s1 - FIT_Y0) / FIT_BAND - 1e-6) + 1) do
			for s = 1, 4 do
				if sector == nil or sector == s then
					best = math.max(best, prof.r[(j - 1) * 4 + s] / 100)
				end
			end
		end
	end
	local pp = hair.pp
	if pp then
		for j = math.max(1, math.floor((y0 - PB0) / PB) + 1), math.min(PBN, math.floor((y1 - PB0) / PB) + 1) do
			for s = 1, 4 do
				if sector == nil or sector == s then
					local v = pp.r[(j - 1) * 4 + s]
					if v > best then
						best = v
					end
				end
			end
		end
	end
	return best
end
-- how far out to one side (1: the right, +X; 2: the left) the hair reaches between two heights, in
-- the side band (FIT_SIDE): what a piece at the side meets
local function hairSide(hair: Hair, y0: number, y1: number, side: number): number
	local best = 0
	local prof = hair.prof
	if prof then
		local s0, s1 = (y0 - hair.c) / hair.a, (y1 - hair.c) / hair.a
		for j = math.max(1, math.floor((s0 - FIT_Y0) / FIT_BAND) + 1), math.min(FIT_BANDS, math.floor((s1 - FIT_Y0) / FIT_BAND - 1e-6) + 1) do
			best = math.max(best, prof.x[(j - 1) * 2 + side] / 100)
		end
	end
	local pp = hair.pp
	if pp then
		for j = math.max(1, math.floor((y0 - PB0) / PB) + 1), math.min(PBN, math.floor((y1 - PB0) / PB) + 1) do
			local v = pp.x[(j - 1) * 2 + side]
			if v > best then
				best = v
			end
		end
	end
	return best
end
R6Rig.hairTop, R6Rig.hairOut, R6Rig.hairSide, R6Rig.headBox, R6Rig.headRadius = hairTop, hairOut, hairSide, headBox, headRadius

-- the lids: each one's reach round the head's axis (f), its lower and upper edge; and the lowest
-- edge of those over the head (the rim)
-- (a dome (a cap, a beanie, the kit's dome) is lower toward its edge: its height there, as a share
-- of its own, at a share t of its reach out from the axis)
local function domeAt(t: number): number
	if t <= 0.54 then
		return 1
	elseif t <= 0.94 then
		return 1 - 0.1 * (t - 0.54) / 0.4
	end
	return math.max(0, 0.9 - 0.1 * (t - 0.94) / 0.12)
end
R6Rig.domeAt = domeAt
-- (a lid tipped a little (a beret: under 20 degrees) is measured as if level, its top over its
-- middle: lower toward the side it tips to, by its slope, as far as its middle is out from the axis
-- and the ring further)
type Lid = { f: number, lo: number, hi: number, dome: boolean, ball: boolean, slope: number, off: number, prof: any? }
-- (an Outfit lid (Hunter/Outfit: a mesh the client lofts from rings over an invisible part: a gat's
-- crown, a beret, a mage's cone, a veil) is measured by its own rings, not its box: in each quarter
-- round the head, each ring's reach out from the head's axis and its height; its top and its sides
-- run between them, and a ring closed over (capTop, capBottom) is a flat top. A quarter no ring
-- reaches (a veil's open front) is open)
local function outfitLidProf(head: BasePart, p: BasePart): any?
	local key = p:GetAttribute("OutfitShape")
	local d = if type(key) == "string" then Outfit.SHAPES[key] else nil
	local s = d and Outfit.shape(key)
	if not s then
		return nil
	end
	local count = if d.gap then (d.seg or 28) + 1 else (d.seg or 28)
	local rel = head.CFrame:ToObjectSpace(p.CFrame)
	local k = Vector3.new(p.Size.X / math.max(s.size.X, 1e-6), p.Size.Y / math.max(s.size.Y, 1e-6), p.Size.Z / math.max(s.size.Z, 1e-6))
	local rings = {}
	local open = { true, true, true, true }
	for i = 1, #d.rings do
		local sum = { { 0, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 } }
		for j = 1, count do
			local q = rel * ((s.pts[(i - 1) * count + j] - s.centre) * k)
			local e = sum[sectorOf(q.X, q.Z)]
			e[1] += math.sqrt(q.X * q.X + q.Z * q.Z)
			e[2] += q.Y
			e[3] += 1
		end
		local ring = {}
		for sec = 1, 4 do
			local e = sum[sec]
			if e[3] > 0 then
				ring[sec] = { e[1] / e[3], e[2] / e[3] }
				open[sec] = false
			end
		end
		rings[i] = ring
	end
	local segs, caps = {}, {}
	for i = 1, #rings - 1 do
		for sec = 1, 4 do
			local a, b = rings[i][sec], rings[i + 1][sec]
			if a and b then
				table.insert(segs, { sec, a[1], a[2], b[1], b[2] })
			end
		end
	end
	for _, c in { { d.capTop, 1 }, { d.capBottom, #rings } } do
		if c[1] then
			for sec = 1, 4 do
				local a = rings[c[2]][sec]
				if a then
					table.insert(caps, { sec, a[1], a[2] })
				end
			end
		end
	end
	return { segs = segs, caps = caps, open = open }
end
-- (its top at a reach out from the axis: the lowest of its quarters' (nil: it doesn't reach there))
local function profTop(pr: any, r: number): number?
	local best: { [number]: number } = {}
	for _, sg in pr.segs do
		local ra, ya, rb, yb = sg[2], sg[3], sg[4], sg[5]
		if r >= math.min(ra, rb) - 1e-6 and r <= math.max(ra, rb) + 1e-6 then
			local y = if math.abs(rb - ra) < 1e-6 then math.max(ya, yb) else ya + (yb - ya) * (r - ra) / (rb - ra)
			best[sg[1]] = math.max(best[sg[1]] or -9, y)
		end
	end
	for _, cp in pr.caps do
		if r <= cp[2] + 1e-6 then
			best[cp[1]] = math.max(best[cp[1]] or -9, cp[3])
		end
	end
	local top = nil
	for _, y in best do
		top = math.min(top or math.huge, y)
	end
	return top
end
-- (its side's furthest reach out in one quarter between two heights (nil: none there))
local function profWall(pr: any, y0: number, y1: number, sec: number): number?
	local best = nil
	for _, sg in pr.segs do
		if sg[1] == sec then
			local ra, ya, rb, yb = sg[2], sg[3], sg[4], sg[5]
			if math.max(ya, yb) >= y0 and math.min(ya, yb) <= y1 then
				local r = if math.abs(yb - ya) < 1e-6
					then math.max(ra, rb)
					else ra + (rb - ra) * (math.clamp((y0 + y1) / 2, math.min(ya, yb), math.max(ya, yb)) - ya) / (yb - ya)
				best = math.max(best or 0, r)
			end
		end
	end
	for _, cp in pr.caps do
		if cp[1] == sec and cp[3] >= y0 and cp[3] <= y1 then
			best = math.max(best or 0, cp[2])
		end
	end
	return best
end
-- (kit: the kit draws them, a dome by its mesh; without it a lid is its part's own shape, a ball
-- one rounding off toward its edge, and smooth: R6Rig.smoothPass will round a dome's part into one)
local function lidsOf(head: BasePart, parts: { BasePart }, kit: boolean, smooth: boolean?): ({ Lid }, number)
	local lids, rim = {}, math.huge
	for _, p in parts do
		local lo, hi = headBox(head, p)
		local rel = head.CFrame:ToObjectSpace(p.CFrame)
		local u = rel.RightVector
		for _, c in { rel.UpVector, rel.LookVector } do
			if math.abs(c.Y) > math.abs(u.Y) then
				u = c
			end
		end
		local s = math.sqrt(u.X * u.X + u.Z * u.Z)
		local role = MeshLibrary.roleOf(p)
		local f = math.min(hi.X, -lo.X, hi.Z, -lo.Z)
		local ball = not (kit and role) and pieceShape(p) == "ball"
		if not ball and not kit and smooth == true and role ~= nil and DOME_ROLES[role] == true then
			-- (smoothPass's sphere, a touch larger than the part: sphereMesh's 1.04, 1.06, 1.04)
			ball = true
			f *= 1.04
			local mid, half = (lo.Y + hi.Y) / 2, (hi.Y - lo.Y) / 2 * 1.06
			lo, hi = Vector3.new(lo.X, mid - half, lo.Z), Vector3.new(hi.X, mid + half, hi.Z)
		end
		local l = {
			f = f,
			lo = lo.Y,
			hi = hi.Y,
			dome = kit and role == "dome",
			ball = ball,
			slope = if s > 0.02 and math.abs(u.Y) >= 0.94 then s / math.abs(u.Y) else 0,
			off = math.sqrt(rel.Position.X ^ 2 + rel.Position.Z ^ 2),
			prof = if p:GetAttribute("OutfitShape") ~= nil then outfitLidProf(head, p) else nil,
		}
		if l.prof then
			l.slope = 0 -- (its rings are where they are: a tipped beret's are already tipped)
		end
		table.insert(lids, l)
		if l.f >= 0.3 then
			rim = math.min(rim, l.lo)
		end
	end
	return lids, rim
end
-- is the hair under the lids? Over every ring round the axis a lid covers, nothing above the highest
-- lid there; above the rim, nothing out past the lids at that height
local function lidsClear(lids: { Lid }, rim: number, hair: Hair): boolean
	for i = 1, FIT_RINGS do
		local r0, r1 = (i - 1) * FIT_STEP, i * FIT_STEP
		local ceiling = nil
		for _, l in lids do
			if l.prof then
				local a, b = profTop(l.prof, (r0 + r1) / 2), profTop(l.prof, r1 - 0.01)
				local top = if a and b then math.min(a, b) else a or b
				if top then
					ceiling = math.max(ceiling or -9, top + PROF_TOL)
				end
			elseif l.f >= (r0 + r1) / 2 then
				local top = if l.dome
					then l.lo + (l.hi - l.lo) * domeAt(r1 / l.f)
					elseif l.ball then (l.lo + l.hi) / 2 + (l.hi - l.lo) / 2 * math.sqrt(math.max(0, 1 - ((r0 + r1) / 2 / l.f) ^ 2))
					else l.hi
				ceiling = math.max(ceiling or -9, top - l.slope * (r1 + l.off))
			end
		end
		if ceiling and hairTop(hair, r0, r1) > ceiling then
			return false
		end
	end
	local y = rim
	while y < 1.3 do
		local y1 = y + FIT_BAND
		-- (in each quarter: an Outfit lid's side is its own there, and a quarter it leaves open (a
		-- veil's front) shows what's in it)
		for sec = 1, 4 do
			local out = hairOut(hair, y + 0.002, y1, sec)
			if out > 0 then
				local reach, open, tol = 0, false, LID_TOL
				for _, l in lids do
					if l.lo < y1 and l.hi > y then
						if l.prof then
							local w = profWall(l.prof, y, y1, sec)
							if w then
								-- (its sides are where its rings are: no rounding to hide under)
								if w >= reach then
									tol = PROF_TOL
								end
								reach = math.max(reach, w)
							elseif l.prof.open[sec] then
								open = true
							end
						else
							-- (a ball lid reaches out its widest at its middle; below that, where it's inside the
							-- head, hair lying on the head shows under its edge, as hair does)
							local mid, half = (l.lo + l.hi) / 2, (l.hi - l.lo) / 2
							local dy = math.max(0, math.max(y, math.min(y1, mid)) - mid, mid - math.min(y1, math.max(y, mid)))
							reach = math.max(reach, if l.ball
								then math.max(l.f * math.sqrt(math.max(0, 1 - (dy / half) ^ 2)), headRadius(math.clamp(y, -0.6, 0.6)) + 0.03)
								else l.f)
						end
					end
				end
				if out > reach + tol and not (open and reach == 0) then
					return false
				end
			end
		end
		y = y1
	end
	return true
end
R6Rig.lidsClear = function(head: BasePart, model: Model, kit: boolean): boolean
	local lp = {}
	for _, c in model:GetChildren() do
		if c:IsA("BasePart") and c:GetAttribute("HatFit") == "lid" then
			table.insert(lp, c)
		end
	end
	local lids, rim = lidsOf(head, lp, kit)
	return lidsClear(lids, rim, hairOf(head, model, kit))
end

-- a block hair piece through a lid: shortened along its most upright axis, its lower end kept (a
-- ball shrunk onto its lowest point), or left off
-- (the brows, seen from straight ahead: points just off the face along them, R6Rig.FACE)
local BROW_RAYS: { Vector3 } = {}
for _, side in { -1, 1 } do
	for _, u in { 0.14, 0.21, 0.28 } do
		for _, y in { 0.2, 0.235 } do
			local a, r = u / FACE_R, FACE_R + 0.012
			table.insert(BROW_RAYS, Vector3.new(side * r * math.sin(a), y, -r * math.cos(a)))
		end
	end
end
-- where a line (o + t d, in a piece's unit box) first meets its shape (R6Rig.pieceShape): t, or nil
local function enterShape(kind: string, o: Vector3, d: Vector3): number?
	if kind == "ball" then
		local a, b, c = d:Dot(d), 2 * o:Dot(d), o:Dot(o) - 1
		local disc = b * b - 4 * a * c
		return if disc >= 0 then (-b - math.sqrt(disc)) / (2 * a) else nil
	end
	local t0, t1 = -math.huge, math.huge
	-- (keep n + t v <= 0)
	local function clip(n: number, v: number)
		if math.abs(v) < 1e-9 then
			if n > 0 then
				t0 = math.huge
			end
		elseif v > 0 then
			t1 = math.min(t1, -n / v)
		else
			t0 = math.max(t0, -n / v)
		end
	end
	clip(o.X - 1, d.X)
	clip(-o.X - 1, -d.X)
	if kind == "cyl" then
		local a, b, c = d.Y * d.Y + d.Z * d.Z, 2 * (o.Y * d.Y + o.Z * d.Z), o.Y * o.Y + o.Z * o.Z - 1
		if a < 1e-12 then
			if c > 0 then
				return nil
			end
		else
			local disc = b * b - 4 * a * c
			if disc < 0 then
				return nil
			end
			t0, t1 = math.max(t0, (-b - math.sqrt(disc)) / (2 * a)), math.min(t1, (-b + math.sqrt(disc)) / (2 * a))
		end
	else
		clip(o.Y - 1, d.Y)
		clip(-o.Y - 1, -d.Y)
		clip(o.Z - 1, d.Z)
		clip(-o.Z - 1, -d.Z)
		if kind == "wedge" then
			clip(o.Y - o.Z, d.Y - d.Z)
		end
	end
	return if t0 <= t1 then t0 else nil
end
R6Rig.enterShape = enterShape
-- does a block hair piece (its shape, R6Rig.pieceShape) come down in front of the brows?
local function overBrows(head: BasePart, p: BasePart): boolean
	local rel = head.CFrame:ToObjectSpace(p.CFrame)
	local kind, h = pieceShape(p)
	local dir = rel:VectorToObjectSpace(Vector3.zAxis)
	local d = Vector3.new(dir.X / h.X, dir.Y / h.Y, dir.Z / h.Z)
	for _, q in BROW_RAYS do
		local o = rel:PointToObjectSpace(Vector3.new(q.X, q.Y, -3))
		local t = enterShape(kind, Vector3.new(o.X / h.X, o.Y / h.Y, o.Z / h.Z), d)
		if t and -3 + t < q.Z - 0.002 then
			return true
		end
	end
	return false
end

-- the box round a block hair piece's shape (R6Rig.pieceShape) in the head's space, all of it: a
-- tilted lock's corner can stand out of the box headBox gives it
local function shapeBox(head: BasePart, p: BasePart, kit: boolean?): (Vector3, Vector3)
	local rel = head.CFrame:ToObjectSpace(p.CFrame)
	local kind, h = pieceShape(p)
	if kit and SHAPE[MeshLibrary.roleOf(p) or ""] then
		-- (drawn as its role's mesh, filling its box)
		kind, h = "box", p.Size / 2
	end
	local ext = {}
	for i, axis in { Vector3.xAxis, Vector3.yAxis, Vector3.zAxis } do
		local u = rel:VectorToObjectSpace(axis)
		local a = Vector3.new(u.X * h.X, u.Y * h.Y, u.Z * h.Z)
		local lo, hi = math.huge, -math.huge
		if kind == "ball" then
			lo, hi = -a.Magnitude, a.Magnitude
		elseif kind == "cyl" then
			hi = math.abs(a.X) + math.sqrt(a.Y * a.Y + a.Z * a.Z)
			lo = -hi
		else
			for _, sx in { -1, 1 } do
				for _, sy in { -1, 1 } do
					for _, sz in { -1, 1 } do
						-- (a wedge's corners: those under its slope)
						if kind ~= "wedge" or sy <= sz then
							local v = sx * a.X + sy * a.Y + sz * a.Z
							lo, hi = math.min(lo, v), math.max(hi, v)
						end
					end
				end
			end
		end
		ext[i] = { lo, hi }
	end
	local c = rel.Position
	return c + Vector3.new(ext[1][1], ext[2][1], ext[3][1]), c + Vector3.new(ext[1][2], ext[2][2], ext[3][2])
end

local function trimPiece(head: BasePart, p: BasePart, lids: { Lid }, rim: number, kit: boolean)
	local function clear(): boolean
		local lo, hi = shapeBox(head, p, kit)
		return hi.Y <= rim or lidsClear(lids, rim, { a = 1, c = 0, pp = boxPieces(lo, hi) })
			or lidsClear(lids, rim, { a = 1, c = 0, pp = piecesOf(head, { p }, kit) })
	end
	if clear() then
		return
	end
	-- (a piece shortened from its top grows fuller lower down: one that then comes down over the
	-- brows backs off them, still under the lid)
	local hid = overBrows(head, p)
	local function kept(): boolean
		if not clear() then
			return false
		elseif hid or not overBrows(head, p) then
			return true
		end
		local cf = p.CFrame
		for dz = 0.03, 0.181, 0.03 do
			p.CFrame = head.CFrame * (CFrame.new(0, 0, dz) * head.CFrame:ToObjectSpace(cf))
			if not overBrows(head, p) and clear() then
				return true
			end
		end
		p.CFrame = cf
		return false
	end
	local rel = head.CFrame:ToObjectSpace(p.CFrame)
	local size0 = p.Size
	local ball = p:IsA("Part") and p.Shape == Enum.PartType.Ball
	local cols = { rel.RightVector, rel.UpVector, -rel.LookVector }
	local ax = 1
	for i = 2, 3 do
		if math.abs(cols[i].Y) > math.abs(cols[ax].Y) then
			ax = i
		end
	end
	local unit = ({ Vector3.xAxis, Vector3.yAxis, Vector3.zAxis })[ax]
	local len = ({ size0.X, size0.Y, size0.Z })[ax]
	local down = if cols[ax].Y >= 0 then -1 else 1
	for f = 0.85, 0.29, -0.08 do
		if ball then
			local d = math.min(size0.X, size0.Y, size0.Z)
			p.Size = size0 * f
			p.CFrame = head.CFrame * (CFrame.new(0, -(d / 2) * (1 - f), 0) * rel)
		else
			p.Size = size0 + unit * (len * f - len)
			p.CFrame = head.CFrame * rel * CFrame.new(unit * (down * (len - len * f) / 2))
		end
		if kept() then
			return
		end
	end
	p:Destroy()
end

-- a part grown (in the head's space: by `grow` along X and Z) and moved (by `shift`); a cylinder
-- stays round, as wide as the most it's asked for
local function growInHead(head: BasePart, p: BasePart, grow: Vector3, shift: Vector3)
	local rel = head.CFrame:ToObjectSpace(p.CFrame)
	local cols = { rel.RightVector, rel.UpVector, -rel.LookVector }
	local s = { p.Size.X, p.Size.Y, p.Size.Z }
	for _, g in { { grow.X, "X" }, { grow.Z, "Z" } } do
		if g[1] > 0 then
			local best, bi = -1, 1
			for i = 1, 3 do
				local v = math.abs((cols[i] :: any)[g[2]])
				if v > best then
					best, bi = v, i
				end
			end
			s[bi] += g[1] / math.max(best, 0.5)
		end
	end
	if p:IsA("Part") and p.Shape == Enum.PartType.Cylinder then
		local d = math.max(s[2], s[3])
		s[2], s[3] = d, d
	end
	p.Size = Vector3.new(s[1], s[2], s[3])
	p.CFrame = head.CFrame * (CFrame.new(shift) * rel)
end
local function moveInHead(head: BasePart, p: BasePart, by: Vector3)
	p.CFrame = head.CFrame * (CFrame.new(by) * head.CFrame:ToObjectSpace(p.CFrame))
end

-- the kit's sculpted cut kept off the brows: lifted, then shortened from its top down
local function browFit(head: BasePart, shellPart: BasePart)
	local key = shellKey(shellPart)
	local fit = key and R6Rig.HAIR_FIT[key]
	if not fit then
		return
	end
	local box = hairBoxOf(key :: string)
	local a, c = shellMap(head, shellPart, box)
	local f = a * fit.b / 100 + c
	local need = BROW_CLEAR - f
	if need <= 0 then
		return
	end
	local top = a * (box.centre.Y + box.size.Y / 2) + c
	local lift = math.min(need, BROW_LIFT)
	local k = math.min(1, (top + lift - BROW_CLEAR) / (top - f))
	-- (y -> top + lift - k (top - y), after the a, c it had)
	placeShell(head, shellPart, box, k * a, top + lift - k * top + k * c)
end
R6Rig.browFit = browFit

-- an Outfit hat (its lids and all that's on it: HatGroup) grows round big hair a step at a time
-- before the cut under it is squashed further or tucked: this much wider (and half that taller)
-- and this much higher each step, up to HAT_STEPS
local HAT_STEPS, HAT_GROW, HAT_RISE = 10, 0.05, 0.02
-- (an Outfit band goes no further out on one side than this past the hair on its thinnest side)
local RING_LOOSE = 0.14
-- (the round head as hair: an Outfit hat must close over the head itself too: a gat's crown made
-- narrower than the head let the head come through it)
local headPieces: Pieces? = nil
local function headAsHair(): Hair
	if not headPieces then
		local R = FACE_R
		local pp: Pieces = { r = table.create(PBN * 4, 0), t = table.create(PRN, -9), x = table.create(PBN * 2, 0) }
		for j = 1, PBN do
			local y = PB0 + (j - 0.5) * PB
			if math.abs(y) < R then
				local r = headRadius(y)
				for sec = 1, 4 do
					pp.r[(j - 1) * 4 + sec] = r
				end
				pp.x[(j - 1) * 2 + 1], pp.x[(j - 1) * 2 + 2] = r, r
			end
		end
		local p = 2 / 0.45
		for i = 1, PRN do
			local r = (i - 1) * PR
			if r < R then
				pp.t[i] = R * (1 - (r / R) ^ p) ^ (1 / p)
			end
		end
		headPieces = pp
	end
	return { a = 1, c = 0, pp = headPieces }
end
R6Rig.headAsHair = headAsHair

-- the Outfit's headwear (Hunter/Outfit) meets the hair as the old hats did: each piece's HatFit by
-- its shape. A headwear with a lid (a hat, a veil) is one group (HatGroup) that grows as one, its
-- lids measured by their rings; without one, its bands are rings, its side pieces spots, a halo a
-- float, a headphones' band a hoop out to its cups, and the small pieces ride on their band
local OUTFIT_HAT: { [string]: string } = {
	cap_dome = "lid", brim = "lid", brim_wide = "lid", hat_tall = "lid", hat_cone = "lid", hat_sedge = "lid", mitre = "lid",
	beret = "lid", fur_hat = "lid", veil = "lid", hood_up = "lid", hood_peak = "lid", helm_dome = "lid", helm_full = "lid",
	bandana = "ring", circlet = "ring", crown = "ring", helm_rim = "ring",
	ribbon = "perch", mask_side = "spot", ear_cup = "spot", halo = "float", phones_arc = "hoop",
}
local OUTFIT_RIDES: { [string]: { string } } = {
	crown_point = { "crown", "circlet" }, gem_front = { "circlet", "crown" }, horn_r = { "crown" }, horn_l = { "crown" },
	knot_back = { "bandana" }, goggle = { "bandana" }, goggle_l = { "bandana" },
}
R6Rig.OUTFIT_HAT = OUTFIT_HAT
local function outfitHatFit(model: Model): boolean
	local pieces, lid = {}, false
	for _, c in model:GetChildren() do
		local key = if c:IsA("BasePart") then c:GetAttribute("OutfitShape") else nil
		local d = if type(key) == "string" then Outfit.SHAPES[key] else nil
		if d and d.limb == "head" then
			table.insert(pieces, c)
			lid = lid or OUTFIT_HAT[key] == "lid"
		end
	end
	for _, c in pieces do
		local key = c:GetAttribute("OutfitShape") :: string
		local kind = OUTFIT_HAT[key]
		if lid then
			c:SetAttribute("HatGroup", true)
			if kind == "lid" then
				c:SetAttribute("HatFit", "lid")
			end
		elseif kind then
			c:SetAttribute("HatFit", kind)
			if kind == "hoop" then
				c:SetAttribute("FitWith", "Fit_ear_cup")
			end
		else
			for _, host in OUTFIT_RIDES[key] or {} do
				if model:FindFirstChild("Fit_" .. host) then
					c:SetAttribute("FitWith", "Fit_" .. host)
					break
				end
			end
		end
	end
	return #pieces > 0
end
R6Rig.outfitHatFit = outfitHatFit

-- once the hair is on: the hair under the lids, the rest of what's on the head onto the hair
-- (ctx.hairStyle, ctx.hairColor: the block style that stands in for a tucked sculpted cut)
local function fitHead(ctx: any, kit: boolean)
	local model, head = ctx.model, ctx.parts.Head
	local shellPart = model:FindFirstChild("HairShell") :: BasePart?
	if kit and shellPart then
		browFit(head, shellPart)
	end
	local byKind: { [string]: { BasePart } } = { lid = {}, ring = {}, spot = {}, ear = {}, float = {}, arch = {}, hoop = {}, perch = {} }
	local riders: { BasePart } = {}
	for _, c in model:GetChildren() do
		-- (an Outfit piece is drawn only where the kit is: without it, it isn't there to fit)
		if c:IsA("BasePart") and (kit or c:GetAttribute("OutfitShape") == nil) then
			local kind = c:GetAttribute("HatFit")
			if type(kind) == "string" and byKind[kind] then
				table.insert(byKind[kind], c)
			elseif c:GetAttribute("FitWith") ~= nil then
				table.insert(riders, c)
			end
		end
	end
	-- the hair under the lids
	if #byKind.lid > 0 then
		local lids, rim = lidsOf(head, byKind.lid, kit, ctx.smooth)
		local key = kit and shellPart and shellKey(shellPart)
		local tucked = false
		-- (an Outfit hat: its pieces as they were made, to grow from)
		local group = {}
		if kit then
			for _, c in model:GetChildren() do
				if c:IsA("BasePart") and c:GetAttribute("HatGroup") == true then
					table.insert(group, { part = c, size = c.Size, rel = head.CFrame:ToObjectSpace(c.CFrame) })
				end
			end
		end
		local gy0 = math.huge
		for _, e in group do
			gy0 = math.min(gy0, (headBox(head, e.part)).Y)
		end
		local function hatStep(step: number)
			local g, gy, dy = 1 + HAT_GROW * step, 1 + HAT_GROW * 0.5 * step, HAT_RISE * step
			for _, e in group do
				local q = e.rel.Position
				e.part.Size = Vector3.new(e.size.X * g, e.size.Y * gy, e.size.Z * g)
				e.part.CFrame = head.CFrame * (CFrame.new(q.X * g, gy0 + (q.Y - gy0) * gy + dy, q.Z * g) * e.rel.Rotation)
			end
			lids, rim = lidsOf(head, byKind.lid, kit, ctx.smooth)
		end
		local steps = if #group > 0 then HAT_STEPS else 0
		if key and shellPart and shellPart:GetAttribute("MeshStyle") ~= nil then
			-- a sculpted cut: squashed about the brow line (the hat grown round it a step at a time,
			-- an Outfit hat), or tucked
			local box = hairBoxOf(key)
			local a, c = shellMap(head, shellPart, box)
			local ok = false
			-- (a cut with its sides bare (a mohawk, a top knot) isn't grown round: the hat sits on the
			-- head, and the crest goes under it)
			local bareCut = BLOCK_STYLES[ctx.hairStyle or ""] ~= nil and BLOCK_STYLES[ctx.hairStyle].bare == true
			for step = 0, steps do
				if step > 0 then
					hatStep(step)
				end
				local headIn = #group == 0 or lidsClear(lids, rim, headAsHair())
				if headIn and bareCut and #group > 0 then
					local k = 1
					while k >= SQUASH_MIN - 1e-6 do
						local hair = { prof = R6Rig.HAIR_FIT[key], a = k * a, c = BROW_CLEAR + k * (c - BROW_CLEAR) }
						if lidsClear(lids, rim, hair) then
							placeShell(head, shellPart, box, hair.a, hair.c)
							ok = true
							break
						end
						k -= 0.02
					end
					break
				end
				if headIn then
					local k = 1
					while k >= SQUASH_MIN - 1e-6 do
						local hair = { prof = R6Rig.HAIR_FIT[key], a = k * a, c = BROW_CLEAR + k * (c - BROW_CLEAR) }
						if lidsClear(lids, rim, hair) then
							placeShell(head, shellPart, box, hair.a, hair.c)
							ok = true
							break
						end
						k -= 0.02
					end
				end
				if ok then
					break
				end
			end
			if not ok then
				for _, c2 in model:GetChildren() do
					if c2:IsA("BasePart") and string.sub(c2.Name, 1, 4) == "Hair" and c2:GetAttribute("HatFit") == nil and c2:GetAttribute("FitWith") == nil then
						c2:Destroy()
					end
				end
				-- (a cut with its sides bare, the mohawk's crest or the top knot's: what's left of it
				-- under the lid is bare skin, as its block style's pieces, one by one in the kit's
				-- meshes, wouldn't be)
				local style = ctx.hairStyle or "crop"
				if not (BLOCK_STYLES[style] and BLOCK_STYLES[style].bare) then
					blockHair(model, head, style, ctx.hairColor or Color3.fromRGB(30, 24, 20), nil)
				end
				shellPart = model:FindFirstChild("HairShell") :: BasePart?
				if shellPart then
					browFit(head, shellPart)
				end
				tucked = true
			end
		end
		if kit and shellPart and (tucked or shellPart:GetAttribute("MeshStyle") == nil) then
			-- the kit's plain hair: squashed as far as it must be
			local key2 = shellKey(shellPart)
			if key2 then
				local box = hairBoxOf(key2)
				local a, c = shellMap(head, shellPart, box)
				local k = 1
				local function squash(): boolean
					k = 1
					while k > 0.5 do
						if lidsClear(lids, rim, { prof = R6Rig.HAIR_FIT[key2], a = k * a, c = BROW_CLEAR + k * (c - BROW_CLEAR) }) then
							return true
						end
						k -= 0.02
					end
					return false
				end
				-- (an Outfit hat that still can't close over it grows a little further: a full afro
				-- under a pointed hat)
				local cleared = squash()
				local step = HAT_STEPS
				while not cleared and #group > 0 and step < HAT_STEPS + 4 do
					step += 1
					hatStep(step)
					cleared = squash()
				end
				placeShell(head, shellPart, box, k * a, BROW_CLEAR + k * (c - BROW_CLEAR))
			end
		end
		if #group > 0 and not key then
			-- (no cut under it (no hair): the hat round the head)
			for step = 0, steps do
				if step > 0 then
					hatStep(step)
				end
				if lidsClear(lids, rim, headAsHair()) and lidsClear(lids, rim, hairOf(head, model, kit)) then
					break
				end
			end
		end
		for _, p in hairPieces(model, kit) do
			trimPiece(head, p, lids, rim, kit)
		end
	end
	if #byKind.ring + #byKind.spot + #byKind.ear + #byKind.float + #byKind.arch + #byKind.hoop + #byKind.perch == 0 then
		return
	end
	local hair = hairOf(head, model, kit)
	-- how each piece moved (its riders move with it). (A list, found by ==: outside Roblox, as in
	-- the tests and the Blender dumps, each look at a part is a new handle on it, so a table keyed
	-- by the part never finds it again)
	local movedList: { { part: BasePart, m: any } } = {}
	local function movedOf(p: BasePart): any
		for _, e in movedList do
			if e.part == p then
				return e.m
			end
		end
		return nil
	end
	local function setMoved(p: BasePart, m: any)
		for _, e in movedList do
			if e.part == p then
				e.m = m
				return
			end
		end
		table.insert(movedList, { part = p, m = m })
	end
	local SIDES = { 2, 4, 1, 3 } -- (+X, -X, -Z, +Z: right, left, front, back)
	for _, p in byKind.ring do
		local lo, hi = headBox(head, p)
		local ext = { hi.X, -lo.X, -lo.Z, hi.Z }
		local grow = { 0, 0, 0, 0 }
		local any = false
		if p:GetAttribute("OutfitShape") ~= nil then
			-- an Outfit band (a circlet, a crown, a bandana): made for hair of some thickness, so it
			-- sits on the hair there is, out over thick hair and in over thin (a buzz, a mohawk's bare
			-- sides), just off the head where there's none
			-- (out to each side, the hair straight out there (the side band); to the front and back,
			-- its quarter's. A lock or a tail far out past the rest goes through the band, as hair
			-- comes out from under one: the band keeps within RING_LOOSE of the hair's least)
			local rHead = headRadius(math.clamp(lo.Y, -0.6, 0.6))
			local need = { hairSide(hair, lo.Y, hi.Y, 1), hairSide(hair, lo.Y, hi.Y, 2), hairOut(hair, lo.Y, hi.Y, 1), hairOut(hair, lo.Y, hi.Y, 3) }
			local least = math.max(math.min(need[1], need[2], need[3], need[4]), rHead)
			for i = 1, 4 do
				local want = math.max(math.min(need[i], least + RING_LOOSE), rHead) + 0.035
				grow[i] = want - ext[i]
				any = any or math.abs(grow[i]) > 0.002
			end
			if any then
				local wx, wz = ext[1] + ext[2], ext[3] + ext[4]
				local rel = head.CFrame:ToObjectSpace(p.CFrame)
				local sx, sz = (wx + grow[1] + grow[2]) / wx, (wz + grow[3] + grow[4]) / wz
				p.Size = Vector3.new(p.Size.X * sx, p.Size.Y, p.Size.Z * sz)
				p.CFrame = head.CFrame * (CFrame.new((grow[1] - grow[2]) / 2, 0, (grow[4] - grow[3]) / 2) * rel)
				setMoved(p, { ring = grow })
			end
			continue
		end
		for i = 1, 4 do
			local need = hairOut(hair, lo.Y, hi.Y, SIDES[i])
			if need > 0 then
				grow[i] = math.max(0, need + math.max(0.03, ext[i] - FACE_R) - ext[i])
				any = any or grow[i] > 0.002
			end
		end
		if any then
			growInHead(head, p, Vector3.new(grow[1] + grow[2], 0, grow[3] + grow[4]), Vector3.new((grow[1] - grow[2]) / 2, 0, (grow[4] - grow[3]) / 2))
			setMoved(p, { ring = grow })
		end
	end
	for _, kind in { "spot", "ear" } do
		for _, p in byKind[kind] do
			local lo, hi = headBox(head, p)
			local q = (lo + hi) / 2
			local r = math.sqrt(q.X * q.X + q.Z * q.Z)
			if r > 0.05 then
				local ux, uz = q.X / r, q.Z / r
				local half = (math.abs(ux) * (hi.X - lo.X) + math.abs(uz) * (hi.Z - lo.Z)) / 2
				-- (a piece straight out at the side, within the side band: the hair it meets there;
				-- elsewhere, its quarter's)
				local atSide = math.abs(ux) > 0.9 and math.max(-lo.Z, hi.Z) <= FIT_SIDE
				local need = if atSide then hairSide(hair, lo.Y, hi.Y, if q.X > 0 then 1 else 2) else hairOut(hair, lo.Y, hi.Y, sectorOf(q.X, q.Z))
				local d = need - math.min(0.04, half * 0.5) - (r - half)
				if kind == "ear" and d > EAR_MAX then
					-- (an earring or a hat's string under hair this thick: it's under the hair)
					setMoved(p, { hide = true })
				elseif d > 0.002 then
					local by = Vector3.new(ux * d, 0, uz * d)
					moveInHead(head, p, by)
					setMoved(p, { shift = by })
				end
			end
		end
	end
	-- the perches (an Outfit bow on top of the head, to one side): set down on the hair (or the head)
	-- there, its lower third in it
	for _, p in byKind.perch do
		local lo, hi = headBox(head, p)
		local q = (lo + hi) / 2
		local r = math.sqrt(q.X * q.X + q.Z * q.Z)
		local top = math.max(hairTop(hair, math.max(0, r - 0.08), r + 0.08), hairTop(headAsHair(), math.max(0, r - 0.08), r + 0.08))
		local dy = top - (lo.Y + (hi.Y - lo.Y) / 3)
		if math.abs(dy) > 0.002 then
			moveInHead(head, p, Vector3.new(0, dy, 0))
			setMoved(p, { shift = Vector3.new(0, dy, 0) })
		end
	end
	-- the hoops (an Outfit headphones' band: one mesh over the top, from cup to cup): as wide as its
	-- cups are now apart and tall enough that its inside clears the hair under it all the way over
	for _, p in byKind.hoop do
		local rel = head.CFrame:ToObjectSpace(p.CFrame)
		local lo, hi = headBox(head, p)
		local w0, h0 = (hi.X - lo.X) / 2, hi.Y
		local th = 0.05
		local w = w0
		for _, c in model:GetChildren() do
			if c:IsA("BasePart") and c.Name == p:GetAttribute("FitWith") then
				local clo, chi = headBox(head, c)
				w = math.max(w, math.abs((clo.X + chi.X) / 2))
			end
		end
		local h = h0
		local function clear(): boolean
			for t = 0, 80, 5 do
				local x, y = (w - th) * math.sin(math.rad(t)), (h - th) * math.cos(math.rad(t))
				if t <= 45 then
					if y < hairTop(hair, math.max(0, x - 0.05), x + 0.05) + 0.02 then
						return false
					end
				elseif x < math.max(hairSide(hair, y - 0.05, y + 0.05, 1), hairSide(hair, y - 0.05, y + 0.05, 2)) + 0.02 then
					return false
				end
			end
			return true
		end
		for _ = 1, 40 do
			if clear() then
				break
			end
			h += 0.02
		end
		if math.abs(w - w0) > 0.002 or h > h0 + 0.002 then
			-- (stretched about the head's middle: the band's ends stay at the cups' height)
			local sx, sy = w / w0, h / h0
			p.Size = Vector3.new(p.Size.X * sx, p.Size.Y * sy, p.Size.Z)
			p.CFrame = head.CFrame * (CFrame.new(rel.Position.X * sx, rel.Position.Y * sy, rel.Position.Z) * rel.Rotation)
		end
	end
	if #byKind.float > 0 then
		local dy = 0
		for _, p in byKind.float do
			local lo, hi = headBox(head, p)
			local rIn = math.sqrt(math.max(0, math.min(math.abs(lo.X), math.abs(hi.X))) ^ 2 + math.max(0, math.min(math.abs(lo.Z), math.abs(hi.Z))) ^ 2)
			local rOut = math.sqrt(math.max(lo.X * lo.X, hi.X * hi.X) + math.max(lo.Z * lo.Z, hi.Z * hi.Z))
			if lo.X < 0 and hi.X > 0 and lo.Z < 0 and hi.Z > 0 then
				rIn = 0
			end
			dy = math.max(dy, hairTop(hair, rIn, rOut) + 0.05 - lo.Y)
		end
		if dy > 0.002 then
			for _, p in byKind.float do
				moveInHead(head, p, Vector3.new(0, dy, 0))
				setMoved(p, { shift = Vector3.new(0, dy, 0) })
			end
		end
	end
	local function nearest(p: BasePart, name: string): BasePart?
		local best, bd = nil, math.huge
		for _, c in model:GetChildren() do
			if c:IsA("BasePart") and c.Name == name and c ~= p then
				local d = (c.CFrame.Position - p.CFrame.Position).Magnitude
				if d < bd then
					best, bd = c, d
				end
			end
		end
		return best
	end
	-- the arches (a band over the head): an arc from cup to cup (as they moved), raised (and, if it
	-- must be, widened, the cups out with it) till every piece of it clears the hair under it. Each
	-- side is its own half-width: out to its cup, or, with no cup on that side (a headset's one
	-- ear), the band's own reach; and that side, below the top's corners, comes down the hair's side
	-- just off it, so its end rests by the head and not out in the air
	local arcs: { [string]: { BasePart } } = {}
	for _, p in byKind.arch do
		arcs[p.Name] = arcs[p.Name] or {}
		table.insert(arcs[p.Name], p)
	end
	for _, list in arcs do
		local first = list[1]
		local n = first:GetAttribute("ArchN") :: number
		local with = first:GetAttribute("FitWith")
		local reach = head.CFrame:ToObjectSpace(first.CFrame).Position.Magnitude
		local th = first.Size.Y / 2
		local cups, cupTop = {}, -9
		local w0 = { [1] = reach, [-1] = reach } -- (by side: +X, -X)
		local free = { [1] = true, [-1] = true }
		for _, c in model:GetChildren() do
			if c:IsA("BasePart") and c.Name == with then
				table.insert(cups, c)
				local lo, hi = headBox(head, c)
				local x = (lo.X + hi.X) / 2
				local s = if x > 0 then 1 else -1
				w0[s] = math.max(w0[s], math.abs(x))
				free[s] = false
				cupTop = math.max(cupTop, hi.Y)
			end
		end
		-- (w: out to each side, h: up over the top)
		local w = { [1] = w0[1], [-1] = w0[-1] }
		local function sideOf(t: number): number
			return if t >= 0 then 1 else -1
		end
		-- (the arc is squarer than an ellipse, as a band is: up the sides, then over; at angle t
		-- (degrees from the top) its share of the way out and up)
		local function out(t: number): number
			local v = math.sin(math.rad(t))
			return math.sign(v) * math.abs(v) ^ (2 / 3)
		end
		local function up(t: number): number
			return math.abs(math.cos(math.rad(t))) ^ (2 / 3)
		end
		local h = math.max(w0[1], w0[-1])
		local d = 90 / n -- (the pieces run from corner to corner, at a +- d about their own angle a)
		-- (the band's middle at the corner at angle t, out from the axis: on the arc; or, below the
		-- top's corners on a side with no cup, just off the hair's side (or the head), as far out as it
		-- is between the corners above and below, so the pieces either side of the corner clear it.
		-- So that end comes down by the hair, not out in the air)
		local function xAt(t: number): number
			local s = sideOf(t)
			if free[s] and math.abs(t) > 45 then
				local lo, hi = h * up(math.min(90, math.abs(t) + 2 * d)) - 2 * th, h * up(math.abs(t) - 2 * d) + th
				return s * (math.max(hairSide(hair, lo, hi, if s > 0 then 1 else 2), headRadius(math.clamp(0, lo, hi))) + 0.02 + th)
			end
			return w[s] * out(t)
		end
		local function on(t: number): Vector3
			return Vector3.new(xAt(t), h * up(t), 0)
		end
		-- (does the band clear the hair, over the top and down the sides above the cups, at every
		-- corner and the middle of every piece (its side toward the head)? On which side doesn't it?)
		local function clear(): (boolean, { [number]: boolean })
			local top, side = true, { [1] = true, [-1] = true }
			for _, p in list do
				local a = p:GetAttribute("ArchAt") :: number
				local e0, e1 = on(a - d), on(a + d)
				for _, q in { { a - d, e0 }, { a, (e0 + e1) / 2 }, { a + d, e1 } } do
					local t, v = q[1], q[2]
					local s = sideOf(t)
					local x, y = v.X - th * math.sin(math.rad(t)), v.Y - th * math.cos(math.rad(t))
					if math.abs(t) <= 45 then
						top = top and y >= hairTop(hair, math.max(0, math.abs(x) - 0.05), math.abs(x) + 0.05) + 0.02
					elseif y > cupTop and not free[s] then
						side[s] = side[s] and math.abs(x) >= hairSide(hair, y - 0.05, y + 0.05, if s > 0 then 1 else 2) + 0.02
					end
				end
			end
			return top, side
		end
		for _ = 1, 50 do
			local top, side = clear()
			if top and side[1] and side[-1] then
				break
			end
			h += if top then 0 else 0.02
			for _, s in { 1, -1 } do
				w[s] += if side[s] then 0 else 0.02
			end
		end
		for _, p in list do
			local a = p:GetAttribute("ArchAt") :: number
			local e0, e1 = on(a - d), on(a + d)
			local tan = e1 - e0
			p.Size = Vector3.new(tan.Magnitude + p.Size.Y, p.Size.Y, p.Size.Z)
			p.CFrame = head.CFrame * CFrame.new((e0 + e1) / 2) * CFrame.Angles(0, 0, math.atan2(tan.Y, tan.X))
		end
		for _, c in cups do
			local x = head.CFrame:ToObjectSpace(c.CFrame).Position.X
			local s = if x > 0 then 1 else -1
			if w[s] > w0[s] + 0.002 then
				local by = Vector3.new(s * (w[s] - w0[s]), 0, 0)
				moveInHead(head, c, by)
				local was = movedOf(c)
				setMoved(c, { shift = (if was and was.shift then was.shift else Vector3.zero) + by })
			end
		end
	end
	-- the riders, with what they ride on
	for _, p in riders do
		local host = nearest(p, p:GetAttribute("FitWith") :: string)
		local m = host and movedOf(host)
		if m and m.hide then
			p.Transparency = 1
			p:SetAttribute("UnderHair", true)
		elseif m and m.shift then
			moveInHead(head, p, m.shift)
		elseif m and m.ring then
			local q = head.CFrame:ToObjectSpace(p.CFrame).Position
			local r = math.sqrt(q.X * q.X + q.Z * q.Z)
			if r > 0.05 then
				local ux, uz = q.X / r, q.Z / r
				local g = m.ring
				moveInHead(head, p, Vector3.new(if ux > 0 then g[1] * ux else g[2] * ux, 0, if uz < 0 then g[3] * uz else g[4] * uz))
			end
		end
	end
	for _, e in movedList do
		if e.m.hide then
			e.part.Transparency = 1
			e.part:SetAttribute("UnderHair", true)
		end
	end
end
R6Rig.fitHead = fitHead

-- ── the rig ────────────────────────────────────────────────────────────────
-- the width of a cap over the arm's end (a glove, the skin below a sleeve) and of a ring round it:
-- just round the kit's forearm (tools/blender/kit.py body_arm: 0.72 across at the end; a thick
-- arm's 0.8)
local ARM_CAP, ARM_CAP_THICK = 0.78, 0.87
R6Rig.ARM_CAP = { normal = ARM_CAP, thick = ARM_CAP_THICK }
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
	for _, acc in worn do
		if acc.wear then
			look = table.clone(look)
			for field, value in acc.wear do
				look[field] = value
			end
		end
	end
	-- what the rank shows (R6Rig.presence): the colour
	local showRank = not opts.civilian and rank >= 1 and look.presence ~= "plain"
	local presenceColor = R6Rig.presence(opts.class, rank, opts.element)
	local faceLook = look -- (its eyes are the player's own choice: no rank or outfit lights them)
	local skin = c3(Looks.color("SKIN", look.skin))
	local model = Instance.new("Model")
	model.Name = opts.name or "Hunter"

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
	-- (with the kit, a body for the build: a slimmer or broader torso, thicker arms)
	local buildDef = Looks.find("BUILD", look.build) or Looks.BUILD[2]
	if buildDef.torso then
		torsoPart:SetAttribute("MeshStyle", buildDef.torso)
	end
	if buildDef.arms then
		ra:SetAttribute("MeshStyle", "body_arm_r_" .. buildDef.arms)
		la:SetAttribute("MeshStyle", "body_arm_l_" .. buildDef.arms)
	end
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
	-- (no kit in the place: the body and the clothes take rounded shapes from parts)
	local smooth = opts.smooth ~= false and not MeshLibrary.ready()
	drawFace(head, faceLook, model)
	-- (everything the clothes and gear share)
	local ctx = {
		model = model, parts = parts, look = look, skin = skin, civilian = opts.civilian == true, smooth = smooth,
		wornArmor = GarbSets.WORN_ARMOR[opts.armorGear or ""],
		pad = (Looks.find("BUILD", look.build) or Looks.BUILD[2]).pad,
		col = colorOf(look, "topColor", { 52, 54, 60 }), trim = colorOf(look, "trim", { 70, 150, 255 }),
		bottomCol = colorOf(look, "bottomColor", { 24, 24, 28 }), armorCol = colorOf(look, "armorColor", { 88, 96, 108 }),
		backCol = colorOf(look, "backColor", { 52, 54, 60 }),
		top = Looks.find("TOPS", look.top) or Looks.TOPS[1], bottom = Looks.find("BOTTOMS", look.bottom) or Looks.BOTTOMS[1],
		sleeved = {}, gloved = {}, robe = 0,
		-- (a cap over the arm's end, a ring round it: as wide as the kit's forearm, a thick arm's
		-- for the thick builds)
		capW = if buildDef.arms then ARM_CAP_THICK else ARM_CAP,
	}
	do
		-- (a cuirass hides the top's front: its buttons and pockets are left off)
		local adef = Looks.find("ARMOR", look.armor)
		local chest = adef and adef.set and adef.set.chest
		ctx.armoured = not opts.civilian and ((chest ~= nil and chest ~= "breast") or COVERS_CHEST[look.armor] == true)
		ctx.tier = if not opts.civilian and adef then adef.set else nil
	end
	-- the clothes: tailored meshes, one piece per limb (Hunter/Outfit); the old part-built tops
	-- and bottoms stay below for reference but are no longer used
	local outfitOk = opts.oldClothes ~= true and Outfit.dress(ctx, Looks)
	if not outfitOk then
		dressTop(ctx)
		dressBottom(ctx)
	end
 -- Armour gets a continuous undersuit beneath its separate plates.
 if ctx.armoured or ctx.tier then
  for _,side in SKIN_SIDES do
   local arm=parts[side.." Arm"]
   local leg=parts[side.." Leg"]
   if arm.Color==skin then arm.Color=shade(ctx.col,.66) end
   if leg.Color==skin then leg.Color=shade(ctx.bottomCol,.8) end
  end
 end
 if not outfitOk then shoesOn(ctx) end
	if not (outfitOk and Outfit.gloves(ctx)) then
		glovesOn(ctx)
	end
	if not outfitOk then
		kitParts(ctx)
	end
	if not opts.civilian then
		if not (outfitOk and Outfit.armor(ctx, Looks)) then
			armorOn(ctx)
		end
		if opts.weapon ~= false then
			weaponOn(model, parts, look, opts.weapon)
		end
	end
	if not (outfitOk and Outfit.extra(ctx, Looks)) then
		extraOn(ctx)
	end
	local hwDef = Looks.find("HEADWEAR", look.headwear)
	if not (opts.civilian and hwDef and hwDef.combat) then
		if not (outfitOk and Outfit.headwear(ctx, Looks)) then
			headwearOn(ctx)
		end
	end
	if not (outfitOk and Outfit.back(ctx)) then
		backOn(ctx)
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
        local style=hairDef.fallback or "messy"
        local kit=hairDef.kit
        if not kit then
            local alias={crop="undercut",sidecut="sideswept",bun="topknot",curls="messy"}
            style=alias[style] or style
            for _,entry in Looks.HAIR do
                if entry.kit and entry.fallback==style then kit=entry.kit break end
            end
        end
        if not kit then kit="hair_messy" style="messy" end
        if hw and hw.hidesHair then
            kit="hair_buzz" style="buzz"
        elseif outfitOk then
            -- (a hat with a brim: the cut that's made to show under one)
            kit=GarbSets.hatCut(look.headwear,look.extra,kit) or kit
        end
        blockHair(model,head,style,c3(dye),kit)
    end
	-- (what's on the head, fitted over the hair: R6Rig.fitHead; opts.kit says whether the kit will
	-- dress the rig, when it isn't the place's own kit that decides)
	-- (an Outfit headwear is a mesh the client builds, as it builds the kit's sculpted cut: it's fitted
	-- to that cut wherever the rig is built, the server too)
	local outfitHat = outfitHatFit(model)
	if not (hw and hw.hidesHair) then
		fitHead(ctx, if opts.kit ~= nil then opts.kit == true else (MeshLibrary.ready() or outfitHat))
	end
    -- Keep a fitted hairline under open hoods, even before the cloth mesh loads.
    if ctx.garments and ctx.garments.cloak_hooded then
        local shell=model:FindFirstChild("HairShell")
        if shell and shell:IsA("BasePart") then shell.Size*=Vector3.new(.96,.95,.96) end
    end
    model:SetAttribute("R6Look",true)
	if smooth and not outfitOk then
		smoothPass(ctx)
		roundBody(ctx)
	end
	-- the Blender mesh kit over the gear and the weapon, if the place has it (Hunter/MeshLibrary)
	MeshLibrary.dress(model)
	return model
end

-- move a built rig (before it's simulated): keeps every weld
function R6Rig.pose(model: Model, cf: CFrame)
	model:PivotTo(cf)
end

return R6Rig
