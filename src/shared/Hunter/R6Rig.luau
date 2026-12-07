--[[
	R6 RIG: builds a real R6 character (Humanoid, the six classic parts, Motor6D joints,
	the standard attachments) from a look (Hunter/Looks.luau), entirely out of Parts: the
	clothes and the Hunter gear are shells welded to each limb, the face is drawn on the round
	head (three plates on its curve), and the hair is a Roblox hair accessory (or block hair if it
	can't load). Runs on the server (players' characters, NPCs) and on the client (the creator's
	preview, in a ViewportFrame's WorldModel).

		local model = R6Rig.build(look, { name = "Ari", hair = accessoryOrNil, npc = true })
		    -- more opts: civilian (no armour, weapon, aura or combat gear), rank (the Rank aura),
		    -- weapon ({ base, stars, shiny } or false), accessories ({ id } drawn on top of the
		    -- look's own: a life's equipped charm, Hunter/Accessories.luau)
		R6Rig.pose(model, CFrame.new(...))     -- move the whole rig (keeps the joints)
		R6Rig.wearHair(model, accessory, dye)  -- put a hair accessory on
		R6Rig.ANIMS                            -- the R6 animation ids (idle, walk, run, jump, fall)
		R6Rig.FACE                             -- where the face's plates and eyes are on the head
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

-- ── the face: drawn on the round head ──────────────────────────────────────────
--[[ The head is the classic round one (a SpecialMesh Head) and the face is drawn on it the way an
	anime character's is, all in Frames (UICorner, UIStroke: nothing to upload):
	  the eyes   big and a little taller than wide: a white, an iris in the person's eye colour
	             (darker at the top, lighter below, a dark rim), a pupil and two highlights; a
	             thick upper lash line that thickens toward the outer corner and ends in a flick,
	             a fine lower one, a crease above an open eye
	  the brows  thin, in the hair's colour, the style's (Looks.BROWS) set by the mood
	  the mouth  small, and it carries the mood: a line that turns up or down, a smile, a smirk
	             (one corner up), open (the teeth along the top; a snarl shows both rows)
	No nose and no ears: the round head is the classic Roblox one, and the face is the eyes, the
	brows and the mouth (glasses, masks and face extras sit where the eyes and the mouth are).
	The head is round, so the face isn't one flat plate: three thin plates, each named FacePlate
	(FaceZone C, L, R), each touching the head where it sits: the middle one (the mouth) and one
	at each eye (the eye, its brow, the cheek under it). A feature is placed by where it is
	on the face: u across it (studs along the head's curve, + toward the side seen on the right),
	y up from the head's centre (R6Rig.FACE).
	Every expression is a set of numbers here:
		lid     how far the upper lid comes down over the eye (0 open .. 0.5 heavy)
		tilt    the lid's angle (+ fierce, the inner corner down; - worried)
		under   the lower lid lifting (a smile reaches the eyes)
		brow    { lift, tilt } added to the brow style's own
		mouth   { w, y, curve (+ up), open, lift (one corner up: a smirk) } ]]
local EXPRESSIONS = {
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
local FACE_PPS = 240 -- (canvas pixels to a stud)
local FACE_GAP = 0.012 -- (the drawn side, just off the head)
local EYE_U, EYE_Y = 0.235, -0.03 -- (where the eyes are: glasses, goggles and masks sit on them)
local EYE_W, EYE_H = 0.25, 0.29
-- the plates: each one's middle on the face (u, y) and its size
local FACE_ZONES = {
	C = { u = 0, y = -0.235, w = 0.36, h = 0.47 },
	L = { u = -EYE_U, y = 0.01, w = 0.42, h = 0.58 },
	R = { u = EYE_U, y = 0.01, w = 0.42, h = 0.58 },
}
R6Rig.FACE = { zones = FACE_ZONES, radius = FACE_R, eyeU = EYE_U, eyeY = EYE_Y, eyeW = EYE_W, eyeH = EYE_H }

local BLACK = Color3.new(0, 0, 0)
local WHITE_PURE = Color3.new(1, 1, 1)

-- a Frame on a gui (or inside another Frame), at (x, y) its centre, w x h, in its parent's scale
local function faceFrame(parent: Instance, x: number, y: number, w: number, h: number, color: Color3, r: number?, rot: number?, t: number?): Frame
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(x, y)
	f.Size = UDim2.fromScale(w, h)
	f.Rotation = rot or 0
	f.BackgroundColor3 = color
	f.BackgroundTransparency = t or 0
	if r then
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(r, 0)
		c.Parent = f
	end
	f.Parent = parent
	return f
end
local function stroke(f: Frame, color: Color3, px: number, t: number?)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = px
	s.Transparency = t or 0
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = f
end

-- the three plates, welded to the head, each touching it where it sits
local function facePlates(head: BasePart, model: Model): any
	local plates = {}
	for _, key in { "C", "L", "R" } do
		local z = FACE_ZONES[key]
		local plate = newPart({
			Name = "FacePlate",
			Size = Vector3.new(z.w, z.h, 0.02),
			Transparency = 1,
			CastShadow = false,
			-- (turned round the head to where it sits; its drawn side FACE_GAP off the head)
			CFrame = head.CFrame * CFrame.Angles(0, z.u / FACE_R, 0) * CFrame.new(0, z.y, -(FACE_R + FACE_GAP - 0.01)),
		})
		plate:SetAttribute("FaceZone", key)
		local w = Instance.new("WeldConstraint")
		w.Part0 = head
		w.Part1 = plate
		w.Parent = plate
		plate.Parent = model
		local gui = Instance.new("SurfaceGui")
		gui.Name = "Face"
		gui.Face = Enum.NormalId.Front
		gui.CanvasSize = Vector2.new(math.floor(z.w * FACE_PPS + 0.5), math.floor(z.h * FACE_PPS + 0.5))
		gui.LightInfluence = 1
		gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		gui.Parent = plate
		plates[key] = { plate = plate, gui = gui, zone = z }
	end
	return plates
end
-- the plate's unlit gui for glowing eyes and mana (made when it's needed)
local function glowGui(pl: any): SurfaceGui
	if pl.glow then
		return pl.glow
	end
	local g = Instance.new("SurfaceGui")
	g.Name = "Glow"
	g.Face = Enum.NormalId.Front
	g.CanvasSize = pl.gui.CanvasSize
	g.LightInfluence = 0
	g.Brightness = 2.5
	g.AlwaysOnTop = false
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.Parent = pl.plate
	pl.glow = g
	return g
end
-- a shape at (u, y) on the face, w x h studs, on a plate (its "Face" gui, or `gui`)
local function put(pl: any, u: number, y: number, w: number, h: number, color: Color3, r: number?, rot: number?, t: number?, gui: Instance?): Frame
	local z = pl.zone
	return faceFrame(gui or pl.gui, 0.5 + (u - z.u) / z.w, 0.5 - (y - z.y) / z.h, w / z.w, h / z.h, color, r, rot, t)
end
-- the plate a mark at (u, y) falls on
local function plateAt(P: any, u: number, y: number): any
	if math.abs(u) < 0.12 or y < -0.27 then
		return P.C
	end
	return if u < 0 then P.L else P.R
end

-- one eye (side -1: the one seen on the left, the character's right; +1 the other)
local function drawEye(P: any, side: number, ex: any, look: any, eye: Color3, skin: Color3, lash: Color3, browCol: Color3, glowC: Color3?)
	local pl = if side < 0 then P.L else P.R
	local u0 = side * EYE_U
	local lid, under = ex.lid or 0, (ex.under or 0) * 0.8
	-- (the lid's angle as the Frames turn: + clockwise; + tilt brings the inner corner down)
	local tilt = -(ex.tilt or 0) * side
	local slope = math.tan(math.rad(tilt))
	local top = EYE_Y + EYE_H / 2 - lid * EYE_H
	local bottom = EYE_Y - EYE_H / 2 + under * EYE_H
	-- the white, as much of it as the lids leave open (cut level with the lid's lower end)
	local wTop = top - math.abs(slope) * EYE_W * 0.4
	local h = math.max(0.035, wTop - bottom)
	local wy = (wTop + bottom) / 2
	local white = put(pl, u0, wy, EYE_W, h, Color3.fromRGB(250, 250, 252), 0.42)
	white.ClipsDescendants = true
	-- the iris, as if the eye were wide open (the lids cut it), looking a touch inward
	local irisW, irisH = EYE_W * 0.8, EYE_H * 0.92
	local ix, iy = 0.5 - side * 0.012 / EYE_W, 0.5 - ((EYE_Y - 0.008) - wy) / h
	local base = glowC or eye
	local iris = faceFrame(white, ix, iy, irisW / EYE_W, irisH / h, base:Lerp(BLACK, if glowC then 0.2 else 0.45), 1)
	stroke(iris, base:Lerp(BLACK, 0.65), 1.5)
	faceFrame(iris, 0.5, 0.62, 0.88, 0.62, base, 1)
	faceFrame(iris, 0.5, 0.82, 0.6, 0.26, base:Lerp(WHITE_PURE, 0.4), 1, 0, 0.15)
	faceFrame(iris, 0.5, 0.47, 0.42, 0.5, if glowC then glowC:Lerp(WHITE_PURE, 0.6) else Color3.fromRGB(16, 12, 18), 1)
	-- two highlights, the light from the upper left (the same in both eyes)
	faceFrame(iris, 0.31, 0.27, 0.36, 0.3, WHITE_PURE, 1)
	faceFrame(iris, 0.7, 0.72, 0.17, 0.14, WHITE_PURE, 1, 0, 0.1)
	-- the upper lash line: along the lid at its angle, thicker toward the outer corner, a flick
	local T = 0.042
	local function seg(du: number, dy: number, len: number, thick: number, turn: number, t: number?): Frame
		return put(pl, u0 + du, top + dy - du * slope, len, thick, lash, 1, tilt + turn, t)
	end
	seg(0, 0.004, EYE_W * 0.62, T, 0)
	seg(side * EYE_W * 0.36, -0.006, EYE_W * 0.36, T * 1.18, side * 14)
	seg(-side * EYE_W * 0.37, -0.011, EYE_W * 0.3, T * 0.72, -side * 16)
	seg(side * (EYE_W / 2 + 0.022), -0.02, 0.07, T * 0.7, -side * 34)
	-- the crease above an open eye
	if lid < 0.2 then
		seg(side * 0.012, 0.048, EYE_W * 0.56, 0.011, side * 5, 0.45).BackgroundColor3 = shade(skin, 0.68)
	end
	-- the lower lid: a fine line at the outer half, or (in a smile) curving up under the eye
	if under > 0 then
		put(pl, u0, bottom + 0.002, EYE_W * 0.62, 0.016, lash, 1, 0, 0.25)
		for _, o in { -1, 1 } do
			put(pl, u0 + o * EYE_W * 0.36, bottom - 0.006, EYE_W * 0.18, 0.014, lash, 1, o * 22, 0.35)
		end
	else
		put(pl, u0 + side * EYE_W * 0.2, bottom - 0.002, EYE_W * 0.42, 0.012, lash, 1, -side * 4, 0.4)
	end
	if ex.bags then
		put(pl, u0, bottom - 0.04, EYE_W * 0.62, 0.016, shade(skin, 0.76), 1, 0, 0.35)
	end
	-- the brow: thin, the inner end fuller, the tail thinner and turned down
	local b = BROWS[look.brows or "straight"] or BROWS.straight
	local raised = if ex.raise and side == 1 then 0.035 else 0
	local by = EYE_Y + 0.235 + (b.lift or 0) * 0.8 + (ex.brow and ex.brow[1] or 0) + raised
	local brot = -(b.tilt + (ex.brow and ex.brow[2] or 0)) * side
	local bslope = math.tan(math.rad(brot))
	local bt = b.t * 0.62
	put(pl, u0 - side * 0.045, by + side * 0.045 * bslope, 0.125, bt * 1.1, browCol, 1, brot)
	put(pl, u0 + side * 0.065, by - side * 0.065 * bslope - 0.006, 0.11, bt * 0.78, browCol, 1, brot + side * 12)
	-- glowing eyes: the iris lit (unlit by the world: it shines), and a halo round the eye
	if glowC then
		local g = glowGui(pl)
		local clip = put(pl, u0, wy, EYE_W, h, glowC, 0.42, 0, 1, g)
		clip.ClipsDescendants = true
		faceFrame(clip, ix, iy, irisW / EYE_W, irisH / h, glowC, 1, 0, 0.1)
		put(pl, u0, EYE_Y, EYE_W * 1.55, EYE_H * 1.15, glowC, 1, 0, 0.78, g)
	end
	return h
end

-- the mouth (on the middle plate): small, and it carries the mood
local function drawMouth(P: any, ex: any, skin: Color3)
	local pl = P.C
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
		local o = put(pl, 0, yc, w, oh, inside, 1)
		stroke(o, dark, 1.2)
		put(pl, 0, yc + oh / 4, w, oh / 2, inside, 0.2)
		put(pl, 0, yc - oh * 0.2, w * 0.55, oh * 0.42, Color3.fromRGB(226, 112, 120), 1)
		put(pl, 0, yc + oh / 2 - 0.013, w * 0.84, 0.022, Color3.fromRGB(250, 248, 244), 0.3)
		if curve < 0 then
			put(pl, 0, yc - oh / 2 + 0.013, w * 0.7, 0.02, Color3.fromRGB(250, 248, 244), 0.3)
		end
		-- (the corners: up in a grin, down in a snarl)
		for _, s in { -1, 1 } do
			put(pl, s * (w / 2 + 0.008), y + 0.006 + curve * 0.012, 0.03, 0.014, dark, 1, -s * curve * 30)
		end
		return
	end
	-- closed: a line in three strokes, its ends turned up (a smile) or down; a smirk lifts one
	local mid = w * 0.44
	local endLen = w * 0.32
	local aL, aR, aM = curve * 28, -curve * 28, 0
	if m.lift then
		aL, aR, aM = 4, -36, -5
	end
	-- (thick enough to read in a 120 px portrait and across the street)
	local thick = if curve >= 0.6 then 0.03 else 0.026
	put(pl, 0, y, mid, thick, dark, 1, aM)
	local yL = y + (mid / 2) * math.tan(math.rad(aM)) + 0.5 * endLen * math.sin(math.rad(aL))
	local yR = y - (mid / 2) * math.tan(math.rad(aM)) + 0.5 * endLen * math.sin(math.rad(-aR))
	put(pl, -(mid / 2 + endLen * 0.42), yL, endLen, thick * 0.92, dark, 1, aL)
	put(pl, mid / 2 + endLen * 0.42, yR, endLen, thick * 0.92, dark, 1, aR)
	if m.lift then
		-- (the corner pulled up: a small dimple beside it)
		put(pl, mid / 2 + endLen * 0.95, yR + 0.024, 0.012, 0.03, shade(skin, 0.7), 1, -20, 0.3)
	elseif curve >= 0.6 then
		-- (a smile's lower lip, a hint of it)
		put(pl, 0, y - 0.022, w * 0.3, 0.012, skin:Lerp(Color3.fromRGB(200, 100, 110), 0.35), 1, 0, 0.35)
	end
end

-- scars, freckles, paint, and the mana glow (unlit)
local function drawMarks(P: any, look: any, skin: Color3, squinting: boolean)
	local mark = look.marks or "none"
	local scar = shade(skin, 0.7):Lerp(Color3.fromRGB(150, 80, 80), 0.25)
	local function line(u: number, y: number, w: number, h: number, rot: number, color: Color3, t: number?)
		return put(plateAt(P, u, y), u, y, w, h, color, 1, rot, t)
	end
	local function dot(u: number, y: number, r: number, color: Color3, t: number?)
		return put(plateAt(P, u, y), u, y, r, r * 1.1, color, 1, 0, t)
	end
	if mark == "scar_eye" then
		line(0.25, 0.01, 0.03, 0.44, 8, scar)
		for k = -1, 1 do
			line(0.25 + k * 0.008, 0.01 + k * 0.12, 0.08, 0.016, 8, scar, 0.25)
		end
	elseif mark == "scar_cheek" then
		line(-0.29, -0.16, 0.036, 0.18, 35, scar)
	elseif mark == "scar_nose" then
		line(0, -0.085, 0.3, 0.03, -8, scar)
	elseif mark == "scar_cross" then
		line(0.27, -0.17, 0.034, 0.2, 45, scar)
		line(0.27, -0.17, 0.034, 0.2, -45, scar)
	elseif mark == "scar_lip" then
		line(0.075, -0.31, 0.028, 0.13, 10, scar)
	elseif mark == "claw" then
		for k = 0, 2 do
			line(-0.33 + k * 0.07, -0.13, 0.024, 0.26, 18, scar)
		end
	elseif mark == "burn" then
		local burn = skin:Lerp(Color3.fromRGB(170, 86, 76), 0.45)
		dot(-0.32, 0.06, 0.22, burn, 0.25)
		dot(-0.36, -0.08, 0.16, burn, 0.3)
		dot(-0.26, 0.16, 0.14, burn, 0.35)
	elseif mark == "freckles" then
		for _, uy in { { -0.16, -0.1 }, { -0.12, -0.15 }, { -0.21, -0.15 }, { 0.16, -0.1 }, { 0.12, -0.15 }, { 0.21, -0.15 }, { -0.05, -0.115 }, { 0.05, -0.115 } } do
			dot(uy[1], uy[2], 0.02, shade(skin, 0.7))
		end
	elseif mark == "beauty" then
		dot(0.17, -0.235, 0.028, Color3.fromRGB(50, 30, 26))
	elseif mark == "blush" then
		for _, u in { -0.29, 0.29 } do
			put(plateAt(P, u, -0.15), u, -0.15, 0.17, 0.07, Color3.fromRGB(240, 120, 130), 1, 0, 0.55)
		end
	elseif mark == "dark_circles" then
		for _, u in { -EYE_U, EYE_U } do
			line(u, -0.19, 0.18, 0.035, 0, shade(skin, 0.74), 0.3)
		end
	elseif mark == "war_paint" then
		local paint = c3(Looks.color("PALETTE", look.trim), { 160, 28, 36 })
		for _, u in { -EYE_U, EYE_U } do
			line(u - 0.035, -0.17, 0.04, 0.15, 0, paint)
			line(u + 0.035, -0.17, 0.04, 0.15, 0, paint)
		end
	elseif mark == "tear" then
		dot(-EYE_U, -0.2, 0.04, Color3.fromRGB(40, 60, 120))
	end

	-- veins of mana by the eyes (unlit), and the light the glow gives off
	local glow = Looks.color("EYE_GLOW", look.eyeGlow)
	local veins = mark == "mana_veins"
	if not glow and not veins then
		return
	end
	local gc = c3(glow or { 90, 180, 255 })
	if veins then
		for _, side in { -1, 1 } do
			local pl = if side < 0 then P.L else P.R
			local g = glowGui(pl)
			local u = side * EYE_U
			put(pl, u + side * 0.06, -0.19, 0.018, 0.15, gc, 1, side * -20, 0.15, g)
			put(pl, u + side * 0.12, -0.16, 0.016, 0.11, gc, 1, side * -50, 0.2, g)
			put(pl, u - side * 0.02, -0.21, 0.014, 0.1, gc, 1, side * 15, 0.25, g)
		end
	end
	local light = Instance.new("PointLight")
	light.Color = gc
	light.Range = 4
	light.Brightness = if squinting then 0.6 else 0.8
	light.Parent = P.C.plate
end

local function drawFace(head: BasePart, look: any, model: Model): BasePart
	local P = facePlates(head, model)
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
		open = drawEye(P, side, ex, look, eye, skin, lash, browCol, glowC)
	end
	drawMouth(P, ex, skin)
	if ex.blush then
		for _, side in { -1, 1 } do
			local pl = if side < 0 then P.L else P.R
			local u = side * 0.29
			put(pl, u, -0.155, 0.13, 0.05, Color3.fromRGB(240, 120, 130), 1, 0, 0.62)
			for k = -1, 1 do
				put(pl, u + k * 0.03, -0.155, 0.01, 0.04, Color3.fromRGB(226, 96, 110), 1, 20, 0.45)
			end
		end
	end
	drawMarks(P, look, skin, open < EYE_H * 0.6)
	return P.C.plate
end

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
	["hair_wolf"] = { size = Vector3.new(1.4454, 1.3980, 1.5876), centre = Vector3.new(-0.0013, 0.0546, 0.0862) },
	["hair_undercut"] = { size = Vector3.new(1.4147, 1.2157, 1.4556), centre = Vector3.new(0, 0.1915, -0.0403) },
	["hair_pompadour"] = { size = Vector3.new(1.5087, 1.1332, 1.5324), centre = Vector3.new(0, 0.3072, -0.0728) },
	["hair_curtain"] = { size = Vector3.new(1.4432, 1.3027, 1.4393), centre = Vector3.new(0, 0.0734, 0.0329) },
	["hair_long_straight"] = { size = Vector3.new(1.5256, 2.2997, 1.4694), centre = Vector3.new(-0.0021, -0.4261, 0.0370) },
	["hair_long_wavy"] = { size = Vector3.new(1.5436, 2.1793, 1.6124), centre = Vector3.new(0.0035, -0.3481, 0.0941) },
	["hair_bob"] = { size = Vector3.new(1.4427, 1.2747, 1.4566), centre = Vector3.new(0, 0.0965, -0.0042) },
	["hair_pixie"] = { size = Vector3.new(1.3365, 1.0017, 1.3711), centre = Vector3.new(0, 0.2023, -0.0174) },
	["hair_spiky"] = { size = Vector3.new(1.5873, 1.3849, 1.6680), centre = Vector3.new(0.0051, 0.3934, 0.1262) },
	["hair_messy"] = { size = Vector3.new(1.4108, 1.0530, 1.5899), centre = Vector3.new(-0.0014, 0.2278, 0.0896) },
	["hair_buzz"] = { size = Vector3.new(1.2897, 0.9591, 1.2521), centre = Vector3.new(0.0006, 0.1820, 0.0234) },
	["hair_mohawk"] = { size = Vector3.new(1.2794, 1.1691, 1.2306), centre = Vector3.new(0, 0.2842, 0.0233) },
	["hair_ponytail_high"] = { size = Vector3.new(1.3503, 1.2626, 1.6105), centre = Vector3.new(0.0010, 0.0788, 0.1903) },
	["hair_ponytail_low"] = { size = Vector3.new(1.3684, 2.0319, 1.6358), centre = Vector3.new(-0.0007, -0.3135, 0.1254) },
	["hair_twin_buns"] = { size = Vector3.new(1.3506, 1.0976, 1.3869), centre = Vector3.new(0, 0.2931, -0.0131) },
	["hair_braid"] = { size = Vector3.new(1.3510, 2.1783, 1.4383), centre = Vector3.new(0, -0.3849, 0.1030) },
	["hair_hime"] = { size = Vector3.new(1.4143, 2.3464, 1.4489), centre = Vector3.new(-0.0012, -0.4517, 0.0441) },
	["hair_afro"] = { size = Vector3.new(1.8839, 1.4691, 1.7594), centre = Vector3.new(-0.0075, 0.4250, 0.0763) },
	["hair_locs"] = { size = Vector3.new(1.4343, 1.7324, 1.4652), centre = Vector3.new(0, -0.1405, 0.0694) },
	["hair_topknot"] = { size = Vector3.new(1.2918, 1.0573, 1.2433), centre = Vector3.new(-0.0008, 0.4887, 0.0297) },
	["hair_slick"] = { size = Vector3.new(1.3436, 0.9781, 1.3543), centre = Vector3.new(0, 0.2303, 0.0112) },
	["hair_twintails"] = { size = Vector3.new(2.2461, 1.8353, 1.3952), centre = Vector3.new(0.0023, -0.2118, -0.0083) },
	["hair_side_swept"] = { size = Vector3.new(1.4005, 1.2599, 1.4548), centre = Vector3.new(0.0084, 0.1041, 0.0230) },
	["hair_shaggy"] = { size = Vector3.new(1.4313, 1.5801, 1.5908), centre = Vector3.new(-0.0021, -0.0474, 0.0754) },
}

-- ── block hair, for "no accessory" styles and when a mesh can't load ──────
local function blockHair(model: Model, head: BasePart, style: string, color: Color3, kitRole: string?)
	if style == "none" then
		return
	end
	local H = HEAD / 2
	local function hp(name, size, offset, shapeType)
		local p = shell(model, head, "Hair" .. name, size, offset, color, Enum.Material.SmoothPlastic, shapeType)
		if kitRole then
			-- (a sculpted haircut of the kit's own: every block piece stands in for it)
			p:SetAttribute("CoveredBy", "HairShell")
		end
		return p
	end
	-- (with the mesh kit, a whole sculpted haircut: tools/blender/kit.py hair_shell_mesh, or one of
	-- the kit's own styles (kitRole: Looks.HAIR's kit); the cap, the back and the fringe stand in
	-- for it as parts)
	local tied = style == "ponytail" or style == "bun" or style == "braid" or style == "slick"
	local box = (kitRole and R6Rig.HAIR[kitRole]) or (if tied then R6Rig.HAIR.tied else R6Rig.HAIR.shell)
	local hairShell = newPart({ Name = "HairShell", Size = box.size, Color = color, Material = Enum.Material.SmoothPlastic, Transparency = 1, CFrame = head.CFrame * CFrame.new(box.centre) })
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
	-- every style has a cap
	covered(hp("Cap", Vector3.new(HEAD + 0.16, 0.86, HEAD + 0.18), CFrame.new(0, 0.3, 0.04)), "HairShell")
	covered(hp("Back", Vector3.new(HEAD + 0.12, 0.92, 0.74), CFrame.new(0, 0.04, 0.27)), "HairShell")
	if style == "messy" or style == "spiky" then
		for i = -2, 2 do
			hp("Spike" .. i, Vector3.new(0.3, if style == "spiky" then 0.72 else 0.56, 0.32), CFrame.new(i * 0.22, H + 0.02, 0.08 + math.abs(i) * 0.03) * CFrame.Angles(math.rad(28 + (i % 2) * 8), 0, math.rad(-i * 16)))
		end
	elseif style == "long" or style == "bob" then
		local len = if style == "long" then 1.6 else 0.8
		hp("SideL", Vector3.new(0.36, len, HEAD * 0.72), CFrame.new(-H + 0.06, H - len / 2 - 0.05, 0.12))
		hp("SideR", Vector3.new(0.36, len, HEAD * 0.72), CFrame.new(H - 0.06, H - len / 2 - 0.05, 0.12))
		hp("Fall", Vector3.new(HEAD + 0.06, len, 0.46), CFrame.new(0, H - len / 2 - 0.05, H - 0.08))
		covered(hp("Fringe", Vector3.new(HEAD + 0.08, 0.2, 0.14), CFrame.new(0, H - 0.18, -H - 0.02)), "HairShell")
	elseif style == "ponytail" then
		hp("Tie", Vector3.new(0.3, 0.3, 0.3), CFrame.new(0, H - 0.1, H + 0.12), Enum.PartType.Ball)
		hp("Tail", Vector3.new(0.28, 1.2, 0.28), CFrame.new(0, H - 0.75, H + 0.24))
	elseif style == "bun" then
		hp("Bun", Vector3.new(0.6, 0.6, 0.6), CFrame.new(0, H + 0.2, H * 0.4), Enum.PartType.Ball)
	elseif style == "braid" then
		for i = 0, 3 do
			hp("Braid" .. i, Vector3.new(0.3, 0.3, 0.3), CFrame.new(0, H - 0.5 - i * 0.3, H + 0.16), Enum.PartType.Ball)
		end
	elseif style == "twintails" then
		for _, s in { -1, 1 } do
			hp("Twin" .. s, Vector3.new(0.3, 1.1, 0.3), CFrame.new(s * (H + 0.18), H - 0.7, 0.1))
		end
	elseif style == "curls" then
		for i = 0, 6 do
			local a = i / 7 * math.pi * 2
			hp("Curl" .. i, Vector3.new(0.42, 0.42, 0.42), CFrame.new(math.cos(a) * 0.5, H + 0.02, math.sin(a) * 0.5), Enum.PartType.Ball)
		end
	elseif style == "sidecut" or style == "slick" then
		hp("Swoop", Vector3.new(HEAD * 0.78, 0.46, HEAD + 0.14), CFrame.new(if style == "sidecut" then 0.16 else 0, H - 0.02, 0) * CFrame.Angles(0, 0, math.rad(-6)))
	elseif style == "crop" then
		covered(hp("Fringe", Vector3.new(HEAD + 0.06, 0.16, 0.12), CFrame.new(0, H - 0.12, -H - 0.02)), "HairShell")
	end
	-- (as parts: every block a soft round lock; and over the brow a jagged fringe of wedges)
	for _, c in model:GetChildren() do
		if c:IsA("Part") and c.Shape == Enum.PartType.Block and string.sub(c.Name, 1, 4) == "Hair" and c.Name ~= "HairShell" and c.Transparency == 0 then
			local sm = Instance.new("SpecialMesh")
			sm.MeshType = Enum.MeshType.Sphere
			sm.Scale = if c.Name == "HairFringe" then Vector3.new(1, 1.4, 1.2) else Vector3.one
			sm.Parent = c
		end
	end
	local jag = ({ crop = 5, messy = 5, spiky = 4, long = 6, bob = 6, sidecut = 4, curls = 0 })[style]
	if jag and jag > 0 then
		local R = HEAD / 2
		for k = 1, jag do
			local x = -0.5 + (k - 0.5) / jag
			local len = 0.2 + 0.08 * ((k * 7) % 3) + (if style == "long" or style == "bob" then 0.06 else 0)
			local a = math.asin(math.clamp(x / R, -0.95, 0.95))
			local z = -math.sqrt(math.max(0, R * R - x * x)) - 0.045
			-- (a lock: a soft spindle hanging from the hairline toward the brow, each leaning its way)
			local lock = Instance.new("Part")
			lock.Name = "HairLock"
			lock.Size = Vector3.new(1 / jag + 0.1, len + 0.08, 0.16)
			lock.Color = color
			lock.Material = Enum.Material.SmoothPlastic
			lock.CanCollide, lock.CanTouch, lock.CanQuery, lock.Massless = false, false, false, true
			local lean = if style == "sidecut" then 18 else ((k % 2) * 2 - 1) * 9 + x * 14
			lock.CFrame = head.CFrame * CFrame.new(x, 0.44 - len / 2, z) * CFrame.Angles(0, -a, 0) * CFrame.Angles(math.rad(-8), 0, math.rad(lean))
			local lm = Instance.new("SpecialMesh")
			lm.MeshType = Enum.MeshType.Sphere
			lm.Parent = lock
			lock:SetAttribute("CoveredBy", "HairShell")
			local w = Instance.new("WeldConstraint")
			w.Part0 = head
			w.Part1 = lock
			w.Parent = lock
			lock.Parent = model
		end
	end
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
	if mail then
		torso.Material = MET
	end
	if (top.bulk or top.open or top.vest) and not ctx.armoured then
		T("Body", V(2.02 + pad * 2, 2.04, 1.02 + pad * 2), at(0, 0.02, 0), if top.vest then trim else col, cloth)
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
			A("Sleeve", V(1.07, 0.74, 1.07), at(0, 0.64, 0), col, cloth)
			if top.cuffs then
				A("SleeveCuff", V(1.09, 0.1, 1.09), at(0, 0.3, 0), cuffCol)
			end
		elseif s == "rolled" then
			arm.Color = skin
			A("Sleeve", V(1.06, 1.02, 1.06), at(0, 0.5, 0), sleeveCol, cloth)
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
				garmentOn(ctx, if side == "Left" then "sleeve_loose_l" else "sleeve_loose_r", side .. "LooseSleeve", col, cloth, made)
			end
			ctx.sleeved[side] = true
		else -- long, mail, puffy
			arm.Color = sleeveCol
			if mail then
				arm.Material = MET
			end
			if top.cuffs == "fur" then
				A("FurCuff", V(1.2, 0.3, 1.2), at(0, -0.5, 0), fur)
			else
				A("Cuff", V(1.08, 0.14, 1.08), at(0, -0.62, 0), cuffCol, if top.cuffs == "rune" then NEON else nil)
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
		T("Shirt", V(0.62, 1.98, 0.04), at(0, 0, FZ - 0.015), shirt)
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
		T("Pocket", V(1.2, 0.45, 0.05), at(0, -0.62, FZ - 0.02), shade(col, 0.82))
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
			T("String", V(0.05, 0.56, 0.04), at(x, 0.62, FZ - 0.02), WHITE)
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
		local y = -0.95 - len / 2
		if top.tails == "tatter" then
			for k, l in { 2.2, 2.6, 1.8 } do
				T("RobeTail", V(0.72, l, 0.08), at(-0.7 + (k - 1) * 0.7, -0.95 - l / 2, BZ + 0.06) * rot(-4, 0, (k % 2) * 4 - 2), shade(col, 1 - (k % 2) * 0.08))
			end
		else
			T("RobeTail", V(2.06 + pad * 2, len, 0.1), at(0, y, BZ + 0.04) * rot(-4, 0, 0), col, cloth)
		end
		for _, o in { -1, 1 } do
			if top.tails == "tatter" then
				-- (a tattered coat: strips down the back and one down each front edge)
				T("RobeTail", V(0.4, len * 0.85, 0.08), at(o * (0.79 + pad), -0.95 - len * 0.42, FZ - 0.04) * rot(3, 0, o * 3), shade(col, 0.92), cloth)
				continue
			end
			T("CoatSide", V(0.1, len, 1.06 + pad * 2), at(o * (1.03 + pad), y, 0.02) * rot(0, 0, o * 3), shade(col, 0.95), cloth)
			T("CoatFront", V(0.52, len, 0.1), at(o * (0.79 + pad), y, FZ - 0.03) * rot(3, 0, 0), col, cloth)
			if top.cuffs == "rune" then
				T("CoatEdge", V(0.08, len, 0.12), at(o * (0.55 + pad), y, FZ - 0.05) * rot(3, 0, 0), trim, if top.runes then NEON else nil)
			end
		end
	end
	if top.robe then
		-- (over a robe skirt in the bottoms, a long robe stops at the calf: the layers show)
		local under = ctx.bottom.robe ~= nil or ctx.bottom.skirt == "long"
		local len = if top.robe == "knee" then 1.25 elseif under then 1.42 else 1.98
		local made = robeSkirt(ctx, len, col, trim, {
			slit = if top.robe == "split" then ctx.bottomCol else nil,
			panel = if top.tabard then trim elseif top.stole then nil else nil,
			runes = top.runes == true,
			grow = 0.04,
		})
		-- (a long robe with no plate over it, with the kit: the draped robe from the shoulders to the
		-- shins stands over the skirt; a robe skirt in the bottoms still shows under its hem. Not
		-- under a gear tier: its belt, mantle and runes would go under the cloth)
		if top.robe == "long" and not ctx.armoured and not ctx.tier then
			garmentOn(ctx, "robe_long", "RobeLong", col, cloth, made)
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
			-- a tall boot to the knee (the kit's boot: foot forward at the bottom)
			role(L("Boot", V(1.08, 1.08, 1.2), at(0, -0.47, -0.06), sc, mat), "boot")
			if shoe.metal then
				covered(L("BootKnee", V(0.7, 0.34, 0.16), at(0, 0.02, -0.62), shade(STEEL, 1.15), MET), "Boot")
			else
				L("BootCuff", V(1.14, 0.16, 1.16), at(0, 0.1, 0), shade(sc, 0.8), mat)
			end
		else
			local h = if shoe.tall then 0.7 elseif shoe.high then 0.56 elseif shoe.low then 0.16 elseif shoe.tabi then 0.5 else 0.36
			local s = L(if shoe.tall then "Boot" else "Shoe", V(1.04, h, 1.16), at(0, -1 + h / 2 - 0.01, -0.06), sc, mat)
			if shoe.tall then
				role(s, "boot")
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
	end
	if set.trim and c and c ~= "mail" and c ~= "breast" and not set.tassets then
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
	-- the belt
	local b = set.belt
	if b and not (b == "plain" and ctx.top.belt) then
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
	if set.tassets then
		local tm = if set.tassets == "leather" then LEA else MET
		styled(T("Tassets", V(2.34 + pad * 2, 0.86, 1.34 + pad * 2), at(0, -1.24, 0), shade(col, 0.95), tm), "tassets")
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

-- R6 has no hands: a weapon is held at the bottom of the arm, where Roblox's RightGripAttachment
-- is. WeaponModels stands a staff, a bow or a slab a little in front of the arm's end (where a fist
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
local function holdWeapon(model: Model)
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
	holdWeapon(model)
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
		for _, s in { -1, 1 } do
			K("Lens", V(0.34, 0.24, 0.04), at(s * 0.24, 0.0, -H - 0.06), if e == "shades" then dark else Color3.fromRGB(200, 220, 240), GLASS).Transparency = if e == "shades" then 0 else 0.6
		end
		K("Bridge", V(1.3, 0.05, 0.05), at(0, 0.14, -H - 0.06), dark, SMOOTH)
	elseif e == "round_glasses" then
		for _, s in { -1, 1 } do
			K("Lens", V(0.03, 0.3, 0.3), at(s * 0.24, 0.0, -H - 0.06) * rot(0, 90, 0), Color3.fromRGB(210, 225, 240), GLASS, CYL).Transparency = 0.6
			K("LensRim", V(0.02, 0.34, 0.34), at(s * 0.24, 0.0, -H - 0.05) * rot(0, 90, 0), GOLD, MET, CYL)
		end
		K("Bridge", V(1.3, 0.04, 0.04), at(0, 0.17, -H - 0.06), GOLD, MET)
	elseif e == "visor" then
		K("Visor", V(HEAD * 0.96, 0.26, 0.06), at(0, 0.02, -H - 0.08), trim:Lerp(Color3.new(0.1, 0.1, 0.12), 0.4), GLASS).Transparency = 0.45
		for _, s in { -1, 1 } do
			K("VisorMount", V(0.12, 0.2, 0.3), at(s * (H + 0.04), 0.02, -0.4), dark)
		end
	elseif e == "mask" then
		K("Mask", V(HEAD * 0.86, 0.5, 0.08), at(0, -0.3, -H - 0.04), Color3.fromRGB(30, 30, 34))
	elseif e == "headband" then
		K("Band", V(HEAD + 0.06, 0.16, HEAD + 0.06), at(0, 0.32, 0), trim)
		K("BandTail", V(0.14, 0.5, 0.04), at(0.12, 0.1, H + 0.06) * rot(0, 0, 14), trim)
	elseif e == "earpiece" then
		-- (no ears: a small comm unit on the side of the head, its light on)
		K("CommUnit", V(0.1, 0.24, 0.2), at(H + 0.03, -0.02, 0.05), dark, SMOOTH)
		K("CommLight", V(0.04, 0.06, 0.06), at(H + 0.09, 0.04, 0.05), trim, NEON)
	elseif e == "headset" then
		K("HeadsetBand", V(HEAD + 0.12, 0.08, 0.14), at(0, H + 0.02, 0), dark, SMOOTH)
		K("HeadsetCup", V(0.14, 0.4, 0.4), at(H + 0.06, 0, 0), dark, SMOOTH)
		K("MicBoom", V(0.04, 0.04, 0.6), at(H + 0.02, -0.3, -0.36) * rot(0, -12, 0), dark, SMOOTH)
	elseif e == "scarf" then
		T("Scarf", V(1.5, 0.36, 1.3), at(0, 1.05, 0), trim)
		role(T("Scarf", V(0.34, 0.9, 0.1), at(0.4, 0.5, FZ - 0.12), trim), "scarf_skinned")
	elseif e == "gaiter" then
		T("Gaiter", V(1.34, 0.36, 1.16), at(0, 1.1, 0), shade(trim, 0.6))
	elseif e == "cap" then
		K("Cap", V(HEAD + 0.12, 0.4, HEAD + 0.12), at(0, H - 0.02, 0), dark)
		K("Brim", V(HEAD * 0.9, 0.08, 0.6), at(0, H - 0.18, -H - 0.2), dark)
	elseif e == "beanie" then
		K("Beanie", V(HEAD + 0.12, 0.6, HEAD + 0.12), at(0, H - 0.1, 0), trim)
		K("BeanieFold", V(HEAD + 0.16, 0.18, HEAD + 0.16), at(0, H - 0.34, 0), shade(trim, 0.85))
	elseif e == "eyepatch" then
		K("Patch", V(0.34, 0.3, 0.05), at(0.24, 0.0, -H - 0.05), dark)
		K("PatchStrap", V(HEAD + 0.06, 0.05, HEAD + 0.06), at(0, 0.14, 0) * rot(0, 0, -14), dark)
	elseif e == "bandage" then
		K("Bandage", V(0.3, 0.2, 0.04), at(-0.3, -0.16, -H - 0.04), Color3.fromRGB(244, 236, 220))
	elseif e == "choker" then
		T("Choker", V(1.0, 0.14, 0.9), at(0, 1.04, 0), dark)
		T("ChokerGem", V(0.12, 0.12, 0.06), at(0, 1.0, -0.47), trim, NEON)
	elseif e == "earrings" then
		-- (no ears: a gold pin in the hair at each side of the head)
		for _, s in { -1, 1 } do
			K("JewelPin", V(0.05, 0.3, 0.05), at(s * (H + 0.02), 0.2, -0.04) * rot(0, 0, -s * 35), GOLD, MET)
			K("JewelStud", V(0.12, 0.12, 0.12), at(s * (H + 0.04), 0.12, -0.04), GOLD, MET, BALL)
		end
	elseif e == "crystal_earring" then
		-- (a mana crystal on a pin in the hair, at the side of the head)
		K("JewelCrystal", V(0.1, 0.3, 0.1), at(H + 0.05, 0.26, 0.02) * rot(0, 45, -20), trim, NEON)
		K("JewelPin", V(0.05, 0.12, 0.05), at(H + 0.03, 0.08, 0.02), GOLD, MET)
	elseif e == "ear_cuffs" then
		-- (metal cuffs round a lock of hair at the side of the head)
		for k = 0, 1 do
			K("JewelCuff", V(0.06, 0.1, 0.14), at(H + 0.03, 0.22 - k * 0.16, 0.04), Color3.fromRGB(210, 212, 220), MET)
		end
	elseif e == "monocle" then
		K("Monocle", V(0.32, 0.32, 0.03), at(0.24, 0.0, -H - 0.06), Color3.fromRGB(210, 230, 250), GLASS).Transparency = 0.55
		K("MonocleRim", V(0.36, 0.05, 0.04), at(0.24, 0.17, -H - 0.06), GOLD, MET)
		K("MonocleChain", V(0.03, 0.5, 0.03), at(0.42, -0.26, -H - 0.04) * rot(0, 0, 15), GOLD, MET)
	elseif e == "half_mask" then
		-- (cloth over the lower face: round without the kit, the kit's half mask with it)
		styled(K("HalfMask", V(HEAD * 0.96, 0.56, 0.3), at(0, -0.3, -H + 0.04), Color3.fromRGB(40, 40, 46), LEA), "mask_half")
		K("MaskLine", V(HEAD * 0.66, 0.04, 0.05), at(0, -0.22, -H - 0.12), trim, NEON)
	elseif e == "demon_mask" then
		K("DemonMask", V(HEAD * 0.92, 0.5, 0.1), at(0, -0.3, -H - 0.05), Color3.fromRGB(120, 24, 30))
		for _, s in { -1, 1 } do
			K("Fang", V(0.08, 0.18, 0.04), at(s * 0.16, -0.46, -H - 0.11), BONE)
		end
		K("MaskLine", V(HEAD * 0.6, 0.04, 0.11), at(0, -0.2, -H - 0.06), trim, NEON)
	elseif e == "face_veil" then
		-- (light cloth over the mouth, round like the half mask)
		styled(K("Veil", V(HEAD * 0.94, 0.48, 0.26), at(0, -0.33, -H + 0.05), trim:Lerp(WHITE, 0.6), FAB), "mask_half")
		K("VeilBand", V(HEAD + 0.06, 0.05, HEAD + 0.06), at(0, -0.08, 0), GOLD, MET)
	elseif e == "respirator" then
		K("Respirator", V(0.7, 0.42, 0.18), at(0, -0.32, -H - 0.07), Color3.fromRGB(40, 42, 46))
		for _, s in { -1, 1 } do
			K("Filter", V(0.2, 0.26, 0.26), at(s * 0.4, -0.38, -H - 0.1) * rot(0, s * 30, 0), Color3.fromRGB(70, 74, 80), nil, CYL)
		end
	elseif e == "medical" then
		K("Medical", V(HEAD * 0.8, 0.42, 0.06), at(0, -0.3, -H - 0.03), Color3.fromRGB(236, 240, 244))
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
	local function hat(name, size, cf, color, material, shape)
		return K(name, size, cf, color, material or FAB, shape)
	end
	local up = rot(0, 0, 90) -- (a cylinder stood on its end)
	-- a cap of top, back and sides around the head that leaves the face open
	local function dome(name: string, color: Color3, material: Enum.Material, grow: number)
		local g = grow
		K(name .. "Top", V(HEAD + g, 0.2, HEAD + g), at(0, H + 0.04, 0.02), color, material)
		K(name .. "Back", V(HEAD + g, HEAD + 0.1, 0.16), at(0, 0.02, H + 0.04), color, material)
		for _, x in { -1, 1 } do
			K(name .. "Side", V(0.14, HEAD + 0.1, HEAD + g * 0.5), at(x * (H + 0.04), 0.02, 0.04), color, material)
		end
	end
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
		dome("Helmet", armor, MET, 0.18)
		K("Visor", V(HEAD * 0.94, 0.34, 0.06), at(0, 0.36, -H - 0.08), trim:Lerp(Color3.new(0.1, 0.1, 0.12), 0.5), GLASS).Transparency = 0.35
		K("VisorStrip", V(HEAD * 0.94, 0.04, 0.07), at(0, 0.52, -H - 0.08), trim, NEON)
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
		dome("Wrap", shade(cloth, 0.7), FAB, 0.14)
		K("WrapFace", V(HEAD * 0.92, 0.52, 0.08), at(0, -0.3, -H - 0.04), shade(cloth, 0.7), FAB)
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
			K("HatString", V(0.03, 0.9, 0.03), at(x * (H + 0.02), -0.2, -0.1), dark)
		end
	elseif hw == "gat" then
		local black = Color3.fromRGB(20, 20, 24)
		hat("GatBrim", V(0.04, 2.5, 2.5), at(0, H + 0.04, 0) * up, black, FAB, CYL).Transparency = 0.25
		hat("GatCrown", V(0.62, 0.86, 0.86), at(0, H + 0.36, 0) * up, black, FAB, CYL).Transparency = 0.15
		hat("GatBand", V(0.1, 0.88, 0.88), at(0, H + 0.1, 0) * up, shade(black, 1.6), FAB, CYL)
		for _, x in { -1, 1 } do
			K("GatString", V(0.05, 1.0, 0.05), at(x * (H + 0.02), -0.2, -0.05), Color3.fromRGB(140, 90, 60))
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
			-- (soft fur flaps hanging at the sides, rounded)
			hat("HatFlap", V(0.2, 0.6, 0.52), at(x * (H + 0.06), -0.1, 0.1), FUR_LIGHT, FAB, BALL)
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
		K("Circlet", V(HEAD + 0.06, 0.08, HEAD + 0.06), at(0, 0.36, 0), Color3.fromRGB(220, 186, 96), MET)
		K("CircletGem", V(0.14, 0.14, 0.05), at(0, 0.36, -H - 0.05) * rot(0, 0, 45), trim, NEON)
	elseif hw == "tiara" then
		K("Tiara", V(HEAD + 0.06, 0.08, HEAD + 0.06), at(0, 0.42, 0), Color3.fromRGB(214, 220, 232), MET)
		K("TiaraPeak", V(0.26, 0.26, 0.05), at(0, 0.56, -H - 0.04) * rot(0, 0, 45), Color3.fromRGB(214, 220, 232), MET)
		K("TiaraGem", V(0.12, 0.12, 0.06), at(0, 0.56, -H - 0.06) * rot(0, 0, 45), trim, NEON)
		for _, x in { -1, 1 } do
			K("TiaraPeak", V(0.14, 0.14, 0.05), at(x * 0.3, 0.5, -H - 0.04) * rot(0, 0, 45), Color3.fromRGB(214, 220, 232), MET)
		end
	elseif hw == "crown" then
		local crown = role(K("Crown", V(HEAD + 0.12, 0.32, HEAD + 0.12), at(0, H + 0.04, 0), GOLD, MET), "crown")
		local _ = crown
		for k = 0, 3 do
			local a = math.rad(k * 90)
			covered(K("CrownPoint", V(0.2, 0.36, 0.2), at(math.sin(a) * 0.6, H + 0.36, -math.cos(a) * 0.6) * rot(0, -k * 90, 45), GOLD, MET), "Crown")
		end
		K("CrownGem", V(0.16, 0.16, 0.06), at(0, H + 0.04, -H - 0.1) * rot(0, 0, 45), trim, NEON)
	elseif hw == "spectral_crown" then
		for k = 0, 6 do
			local a = math.rad(k * 360 / 7)
			K("Shard", V(0.12, 0.5, 0.12), at(math.sin(a) * 0.72, H + 0.46, -math.cos(a) * 0.72) * rot(0, k * 360 / 7, math.sin(a) * 10), trim, NEON).Transparency = 0.15
		end
	elseif hw == "halo" then
		for k = 0, 7 do
			local a = math.rad(k * 45)
			K("Halo", V(0.46, 0.07, 0.1), at(math.cos(a) * 0.58, H + 0.5, math.sin(a) * 0.58) * rot(0, -k * 45 + 90, 0), trim:Lerp(WHITE, 0.4), NEON)
		end
	elseif hw == "horns" then
		for _, x in { -1, 1 } do
			K("Horn", V(0.24, 0.6, 0.24), at(x * 0.42, H + 0.16, -0.05) * rot(-10, 0, -22 * x), Color3.fromRGB(40, 36, 40))
			K("HornTip", V(0.14, 0.42, 0.14), at(x * 0.56, H + 0.6, 0.05) * rot(-25, 0, -8 * x), shade(trim, 0.8))
		end
	elseif hw == "festival_mask" then
		K("FestivalMask", V(0.12, 0.78, 0.66), at(H + 0.1, 0.12, 0.12) * rot(0, 0, -6), WHITE)
		K("MaskPaint", V(0.13, 0.08, 0.4), at(H + 0.11, 0.24, 0.12), Color3.fromRGB(200, 40, 50))
		K("MaskPaint", V(0.13, 0.3, 0.06), at(H + 0.11, -0.06, 0.12), Color3.fromRGB(200, 40, 50))
		K("MaskStrap", V(HEAD + 0.08, 0.06, HEAD + 0.08), at(0, 0.34, 0) * rot(0, 0, -6), dark)
	elseif hw == "ribbon" then
		for _, x in { -1, 1 } do
			K("RibbonLoop", V(0.42, 0.3, 0.08), at(x * 0.24, H - 0.04, H + 0.1) * rot(0, 0, x * -16), trim)
			K("Sash", V(0.12, 0.6, 0.05), at(x * 0.12, H - 0.4, H + 0.12) * rot(0, 0, x * 10), trim)
		end
		K("RibbonKnot", V(0.16, 0.18, 0.1), at(0, H - 0.04, H + 0.12), shade(trim, 0.8))
	elseif hw == "healer_veil" then
		local veil = Color3.fromRGB(244, 244, 248)
		K("VeilTop", V(HEAD + 0.14, 0.12, HEAD + 0.14), at(0, H + 0.03, 0), veil, FAB)
		K("VeilBack", V(HEAD + 0.2, 1.5, 0.08), at(0, -0.22, H + 0.07), veil, FAB).Transparency = 0.12
		K("VeilBand", V(HEAD + 0.08, 0.1, HEAD + 0.08), at(0, 0.4, 0), trim)
	elseif hw == "bandana" then
		K("Bandana", V(HEAD + 0.06, 0.22, HEAD + 0.06), at(0, 0.34, 0), trim, FAB)
		for _, x in { -1, 1 } do
			K("BandanaTail", V(0.18, 0.42, 0.05), at(x * 0.12, 0.08, H + 0.08) * rot(0, 0, 18 * x), trim, FAB)
		end
	elseif hw == "goggles" then
		K("GoggleStrap", V(HEAD + 0.06, 0.1, HEAD + 0.06), at(0, 0.44, 0), dark)
		for _, x in { -1, 1 } do
			K("Goggle", V(0.36, 0.26, 0.12), at(x * 0.24, 0.46, -H - 0.07), trim, GLASS).Transparency = 0.2
		end
	elseif hw == "headphones" then
		K("PhoneBand", V(HEAD + 0.24, 0.12, 0.22), at(0, H + 0.07, 0), dark)
		for _, x in { -1, 1 } do
			K("PhoneCup", V(0.2, 0.48, 0.48), at(x * (H + 0.09), 0, 0), dark)
			K("PhoneRing", V(0.21, 0.3, 0.3), at(x * (H + 0.1), 0, 0), trim, NEON)
		end
	elseif hw == "hairpin" then
		K("Hairpin", V(0.12, 0.36, 0.12), at(0.46, 0.42, -0.2) * rot(0, 0, -30), trim, NEON)
		K("HairpinBead", V(0.14, 0.14, 0.14), at(0.56, 0.58, -0.2), GOLD, MET, BALL)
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
		styled(K("Crown", V(HEAD + 0.22, 0.62, HEAD + 0.22), at(0, H + 0.12, 0), GOLD:Lerp(armor, 0.25), MET), "crown_spiked")
		for _, x in { -1, 1 } do
			styled(K("Horn", V(0.26, 0.8, 0.26), at(x * (H + 0.14), H + 0.2, 0.08) * rot(-12, 0, -34 * x), Color3.fromRGB(46, 40, 44)), "horn_y")
		end
		K("CrownGem", V(0.2, 0.2, 0.07), at(0, H + 0.02, -H - 0.14) * rot(0, 0, 45), trim, NEON)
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
			K("MaskLine", V(HEAD * 0.7, 0.04, 0.05), at(0, -0.06, -H - 0.12), trim, NEON)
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
		styled(K("Circlet", V(HEAD + 0.12, 0.34, HEAD + 0.12), at(0, 0.36, 0.02), metalCol, MET), "circlet_ornate")
		K("CircletGem", V(0.15, 0.15, 0.06), at(0, 0.38, -H - 0.07) * rot(0, 0, 45), trim, NEON)
		if hw == "star_crown" then
			for k = -1, 1 do
				K("Shard", V(0.12, 0.5 - math.abs(k) * 0.1, 0.12), at(k * 0.36, H + 0.42 - math.abs(k) * 0.06, -0.42 + math.abs(k) * 0.12) * rot(0, 0, -k * 14), trim, NEON).Transparency = 0.1
			end
		elseif hw == "leaf_circlet" then
			for k, x in { -1, 1 } do
				styled(K("Leaf", V(0.08, 0.5, 0.26), at(x * (H + 0.06), 0.5, -0.1) * rot(0, 0, -x * 40), Color3.fromRGB(90, 170, 90), if k == 1 then NEON else FAB), "petal")
			end
		elseif hw == "dawn_crown" then
			styled(K("HaloRing", V(1.5, 0.12, 1.5), at(0, H + 0.36, 0.5) * rot(-64, 0, 0), trim:Lerp(WHITE, 0.5), NEON), "halo_ring")
		end
	elseif hw == "mitre" then
		local m = Color3.fromRGB(244, 240, 228)
		styled(K("Mitre", V(HEAD * 0.9, 1.15, HEAD * 0.74), at(0, H + 0.42, 0.04), m, FAB), "mitre")
		K("MitreBand", V(HEAD + 0.06, 0.14, HEAD + 0.06), at(0, H - 0.04, 0.02), GOLD, MET)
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
		T("PackCrossV", V(0.22, 0.7, 0.04), at(0, 0.05, Z + 0.64), Color3.fromRGB(200, 40, 50))
		T("PackCrossH", V(0.7, 0.22, 0.04), at(0, 0.05, Z + 0.64), Color3.fromRGB(200, 40, 50))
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
			if k == "stud" then
				K("JewelStud" .. e, V(0.12, 0.12, 0.12), at(x, 0.14, -0.04), c, MET, BALL)
			elseif k == "hoop" then
				-- (a ring clipped to the hair, hanging from its pin)
				K("JewelPin" .. e, V(0.08, 0.08, 0.08), at(x, 0.16, 0.02), GOLD, MET, BALL)
				styled(K("JewelHoop" .. e, V(0.06, 0.26, 0.26), at(x + o * 0.01, 0.0, 0.02), c, MET, CYL), "ring_band")
				if glow then
					K("JewelGem" .. e, V(0.08, 0.08, 0.08), at(x + o * 0.02, -0.13, 0.02), glow, NEON, BALL)
				end
			elseif k == "cuff" then
				-- (a cuff round a lock of hair)
				styled(K("JewelCuff" .. e, V(0.06, 0.22, 0.22), at(x, 0.12, 0.06), c, MET, CYL), "loop_x")
				K("JewelGem" .. e, V(0.07, 0.07, 0.07), at(x + o * 0.03, 0.12, -0.02), gem, gemMat, BALL)
			elseif k == "feather" then
				-- (tucked into the hair, standing up and back)
				K("JewelFeather" .. e, V(0.04, 0.44, 0.14), at(x, 0.32, 0.12) * rot(-16, 0, -8 * o), c)
				K("JewelStud" .. e, V(0.08, 0.08, 0.08), at(x, 0.12, 0.06), GOLD, MET, BALL)
			else -- a drop hanging from a pin in the hair
				K("JewelHook" .. e, V(0.05, 0.12, 0.05), at(x, 0.12, 0.0), GOLD, MET)
				styled(K("JewelDrop" .. e, V(0.11, 0.2, 0.11), at(x, -0.04, 0.0), gem, gemMat, BALL), "pendant_drop")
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
			covered(K("GoggleStrap", V(0.12, HEAD + 0.05, HEAD + 0.05), at(0, FACE_Y + 0.02, 0.02) * rot(0, 0, 90), shade(c, 0.6), LEA, CYL), host.Name)
		elseif k == "visor" then
			-- (the kit's head is flat in front, its face at -H: the band wraps it a little in
			-- front of the face, out to the temples)
			local host = kitPiece(ctx, parts.Head, "Visor", V(HEAD + 0.05, 0.24, 0.36), at(0, FACE_Y, -H - 0.075 + 0.18), c, MET, "visor_band")
			local band = K("VisorBand", V(0.22, HEAD + 0.1, HEAD + 0.1), at(0, FACE_Y, 0) * rot(0, 0, 90), gem, gemMat, CYL)
			band.Transparency = if glow then 0.2 else 0
			covered(band, host.Name)
			covered(K("VisorRim", V(0.05, HEAD + 0.12, HEAD + 0.12), at(0, FACE_Y + 0.12, 0) * rot(0, 0, 90), c, MET, CYL), host.Name)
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
			K("Pin", V(0.62, 0.05, 0.05), pin, c, MET, CYL)
			K("PinGem", V(0.15, 0.15, 0.15), pin * at(0.33, 0, 0), gem, gemMat, BALL)
			K("PinTassel", V(0.04, 0.26, 0.04), pin * at(0.33, -0.16, 0), gem, gemMat)
		elseif k == "halo" then
			-- a ring of light over the head (as parts, beads of it)
			local host = kitPiece(ctx, parts.Head, "Halo", V(1.06, 0.08, 1.06), at(0, H + 0.42, 0.12) * rot(-12, 0, 0), gem, NEON, "halo_ring")
			for i = 0, 9 do
				local an = math.rad(i * 36)
				covered(K("HaloBead", V(0.12, 0.12, 0.12), at(0, H + 0.42, 0.12) * rot(-12, 0, 0) * at(math.cos(an) * 0.5, 0, math.sin(an) * 0.5), gem, NEON, BALL), host.Name)
			end
		elseif k == "laurel" then
			-- a crown of leaves (as parts, a band and leaves round it)
			local host = kitPiece(ctx, parts.Head, "Laurel", V(HEAD + 0.14, 0.3, HEAD + 0.14), at(0, 0.42, 0.02), c, MET, "leaf_crown")
			covered(K("LaurelBand", V(0.06, HEAD + 0.08, HEAD + 0.08), at(0, 0.38, 0.02) * rot(0, 0, 90), c, MET, CYL), host.Name)
			for i = 0, 5 do
				local an = math.rad(-150 + i * 60 + (if i >= 3 then 0 else 0))
				local cf = at(math.sin(an) * (H + 0.06), 0.45, -math.cos(an) * (H + 0.06) + 0.02) * CFrame.Angles(0, -an, 0) * rot(0, 0, if i % 2 == 0 then 30 else -30)
				oval(K("LaurelLeaf", V(0.24, 0.1, 0.06), cf, if glow and i % 2 == 0 then glow else c, if glow and i % 2 == 0 then NEON else MET), host.Name)
			end
		else -- circlet, diadem
			K("Circlet", V(HEAD + 0.08, 0.07, HEAD + 0.08), at(0, 0.46, 0), c, MET)
			if k == "diadem" then
				local host = kitPiece(ctx, parts.Head, "Diadem", V(HEAD + 0.12, 0.34, HEAD + 0.12), at(0, 0.5, 0), c, MET, "circlet_ornate")
				covered(K("DiademPeak", V(0.06, 0.3, 0.3), at(0, 0.56, -H - 0.04) * rot(0, 90, 0), c, MET, CYL), host.Name)
				for _, o in { -1, 1 } do
					K("DiademGem", V(0.1, 0.1, 0.1), at(o * 0.3, 0.48, -H - 0.01), gem, gemMat, BALL)
				end
				K("CircletGem", V(0.17, 0.17, 0.17), at(0, 0.56, -H - 0.1), gem, gemMat, BALL)
			else
				K("CircletGem", V(0.14, 0.14, 0.14), at(0, 0.46, -H - 0.06), gem, gemMat, BALL)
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
-- put an accessory on by its attachment (works on any rig, server or client)
function R6Rig.wearHair(model: Model, accessory: Instance, dye: string?)
	local handle = accessory:FindFirstChild("Handle")
	if not handle or not handle:IsA("BasePart") then
		accessory:Destroy()
		return false
	end
	local fit: Attachment? = nil
	for _, a in handle:GetChildren() do
		if a:IsA("Attachment") then
			local target = model:FindFirstChild(a.Name, true)
			if target and target:IsA("Attachment") and target.Parent ~= handle then
				fit = a
				local part = target.Parent :: BasePart
				handle.CFrame = target.WorldCFrame * a.CFrame:Inverse()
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
		for _, d in handle:GetDescendants() do
			if d:IsA("SurfaceAppearance") then
				d:Destroy()
			elseif d:IsA("SpecialMesh") then
				d.TextureId = ""
				d.VertexColor = Vector3.new(1, 1, 1)
			end
		end
		if handle:IsA("MeshPart") then
			handle.TextureID = ""
		end
		handle.Color = c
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
			sphereMesh(p, Vector3.new(1.04, 1.06, 1.04))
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
	-- what the rank shows (R6Rig.presence): the colour, and eyes that glow from B
	local showRank = not opts.civilian and rank >= 1 and look.presence ~= "plain"
	local presenceColor, presenceGlow = R6Rig.presence(opts.class, rank, opts.element)
	local faceLook = look
	if showRank and rank >= 4 and (look.eyeGlow or "none") == "none" then
		faceLook = table.clone(look)
		faceLook.eyeGlow = presenceGlow
	end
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

	-- the standard attachments (accessories find their place by these names)
	attach(head, "HairAttachment", Vector3.new(0, HEAD / 2 - 0.05, 0))
	attach(head, "HatAttachment", Vector3.new(0, HEAD / 2 - 0.05, 0))
	attach(head, "FaceFrontAttachment", Vector3.new(0, 0, -HEAD / 2))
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
	colors.Parent = model

	local parts = { Torso = torsoPart, Head = head, ["Left Arm"] = la, ["Right Arm"] = ra, ["Left Leg"] = ll, ["Right Leg"] = rl }
	-- (no kit in the place: the body and the clothes take rounded shapes from parts)
	local smooth = opts.smooth ~= false and not MeshLibrary.ready()
	drawFace(head, faceLook, model)
	-- (everything the clothes and gear share)
	local ctx = {
		model = model, parts = parts, look = look, skin = skin, civilian = opts.civilian == true,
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
	dressTop(ctx)
	dressBottom(ctx)
	shoesOn(ctx)
	glovesOn(ctx)
	kitParts(ctx)
	if not opts.civilian then
		armorOn(ctx)
		if opts.weapon ~= false then
			weaponOn(model, parts, look, opts.weapon)
		end
	end
	extraOn(ctx)
	local hwDef = Looks.find("HEADWEAR", look.headwear)
	if not (opts.civilian and hwDef and hwDef.combat) then
		headwearOn(ctx)
	end
	backOn(ctx)
	ctx.worn = worn
	accessoriesOn(ctx)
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

	-- hair: an accessory if we have one, block hair if not (or if it won't fit)
	local hairDef = Looks.find("HAIR", look.hair) or Looks.HAIR[1]
	local hw = Looks.find("HEADWEAR", look.headwear)
	local worn = false
	if hw and hw.hidesHair then
		worn = true -- (under the helmet or hood)
	elseif opts.hair and hairDef.id ~= 0 then
		worn = R6Rig.wearHair(model, opts.hair, look.hairDye)
	end
	if not worn then
		local dye = Looks.color("HAIR_DYES", look.hairDye) or hairDef.natural or { 30, 24, 20 }
		blockHair(model, head, hairDef.fallback or "crop", c3(dye), hairDef.kit)
	end
	-- (a hood up in a draped cloak: with the kit, the hair goes under it. The sculpted haircut
	-- isn't made; the block hair that stood in for it stands in for the cloak instead)
	local hood = ctx.garments and ctx.garments.cloak_hooded
	if hood then
		local shellPart = model:FindFirstChild("HairShell")
		if shellPart then
			shellPart:Destroy()
		end
		for _, p in model:GetDescendants() do
			if p:IsA("BasePart") and (string.sub(p.Name, 1, 4) == "Hair" or p.Name == "Handle") then
				p:SetAttribute("CoveredBy", hood.Name)
			end
		end
	end
	model:SetAttribute("R6Look", true)
	if smooth then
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
