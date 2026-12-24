--[[
	THE FACE: what a look's face is made of, put on the round head as modelled shapes (tools/blender/
	garb/p_face.py, in Hunter/GarbPack). Seven choices, each a list in Hunter/Looks:

		eyeShape   EYE_SHAPES   the eyes' cut (big and bright, narrow, cat, sleepy, one scarred shut...)
		eyes       EYES         their colour; eyes2 (EYES2): the other eye's, when it isn't the same
		face       FACE         the mood: how far the lids come down, how the brows sit, and the mouth
		                        when none is picked
		mouth      MOUTHS       a mouth of its own ("auto": the mood's)
		nose       NOSES        a little shade ("auto": what suits the eyes)
		brows      BROWS        in the hair's colour, lifted and turned by the mood
		marks      MARKS        scars, freckles, paint

		Face.draw(ctx, look, Looks)      -- from R6Rig.build: the pieces, welded to the head
		Face.parts(look, Looks) -> { { piece, paints, o } }    -- the same as data
		Face.MOODS                       -- the moods
	Client/FaceMoves blinks them, and swaps them for a wince or a shout.
	Where no mesh can be made (Hunter/GarbClient), R6Rig.drawPlainFace draws a simple one in parts.
]]

local Garb = require(script.Parent:WaitForChild("Garb"))

local Face = {}

local BLACK = Color3.new(0, 0, 0)
local WHITE = Color3.new(1, 1, 1)
local rgb = Color3.fromRGB

--[[ eye: which of a shape's four lids (open, keen: down at the nose, glad: the lower ones up, low);
	lift, tilt: the brows (tilt + is the inner end down); raise: one brow higher; mouth ]]
Face.MOODS = {
	calm = { eye = "open", mouth = "soft" },
	smile = { eye = "open", lift = 0.012, tilt = -3, mouth = "smile" },
	joy = { eye = "glad", lift = 0.02, tilt = -6, mouth = "laugh" },
	grin = { eye = "glad", lift = 0.012, tilt = -3, mouth = "grin" },
	soft = { eye = "open", lift = 0.012, tilt = -8, mouth = "soft", blush = true },
	shy = { eye = "low", lift = 0.012, tilt = -12, mouth = "pout", blush = true },
	curious = { eye = "open", lift = 0.014, tilt = -3, raise = true, mouth = "small" },
	surprised = { eye = "open", lift = 0.03, tilt = -4, mouth = "gasp" },
	playful = { eye = "glad", lift = 0.01, raise = true, mouth = "tongue" },
	smirk = { eye = "open", tilt = 4, raise = true, mouth = "smirk" },
	daring = { eye = "keen", tilt = 7, raise = true, mouth = "smirk" },
	focused = { eye = "keen", lift = -0.010, tilt = 7, mouth = "line" },
	resolute = { eye = "keen", lift = -0.006, tilt = 9, mouth = "firm" },
	stern = { eye = "keen", lift = -0.014, tilt = 13, mouth = "frown" },
	fierce = { eye = "keen", lift = -0.020, tilt = 18, mouth = "grit" },
	tired = { eye = "low", tilt = -9, mouth = "line", bags = true },
	sad = { eye = "low", lift = 0.01, tilt = -16, mouth = "frown" },
	bored = { eye = "low", tilt = 2, mouth = "line" },
}
-- the shapes with one set of lids
local FIXED = { happy = "fe_happy", dot = "fe_dot", dotlash = "fe_dotlash", closed = "fe_shut", squeezed = "fe_wince" }
-- the nose that suits each shape of eyes, when none is picked (the others: a soft one)
local NOSE_FOR: { [string]: string } = {
	dot = "none", dotlash = "none",
	round = "button", button = "button", doe = "button", puppy = "button", glassy = "button", heart = "button", lashes = "button",
	sharp = "straight", narrow = "straight", cat = "straight", slit = "straight", void = "straight", cross = "straight", hex = "straight", flame = "straight",
	fierce = "sharp", wedge = "sharp", fox = "sharp", square = "snub", tiny = "snub",
	tired = "long", hooded = "long", squint = "long", closed = "long",
}

local function c3(t: { number }?, fallback: { number }): Color3
	local c = t or fallback
	return rgb(c[1], c[2], c[3])
end

function Face.parts(look: any, Looks: any): { any }
	local out: { any } = {}
	local function add(piece: string, paints: any, o: any?) table.insert(out, { piece, paints, o }) end
	local mood = Face.MOODS[look.face or "calm"] or Face.MOODS.calm
	local skin = c3(Looks.color("SKIN", look.skin), { 234, 196, 160 })
	local light = skin.R * 0.3 + skin.G * 0.59 + skin.B * 0.11
	local hairDef = Looks.find("HAIR", look.hair)
	local hair = c3(Looks.color("HAIR_DYES", look.hairDye) or (hairDef and hairDef.natural), { 40, 30, 24 })
	local eye = c3(Looks.color("EYES", look.eyes), { 126, 78, 46 })
	local other = if look.eyes2 and look.eyes2 ~= "same" then c3(Looks.color("EYES2", look.eyes2), { 126, 78, 46 }) else eye
	local glow = Looks.color("EYE_GLOW", look.eyeGlow)
	local shape = look.eyeShape or "bright"
	local fold = skin:Lerp(rgb(120, 50, 40), 0.3):Lerp(BLACK, if light < 0.4 then 0.45 else 0.18)
	-- the lashes: nearly black, a breath of the hair's colour
	local lash = rgb(28, 22, 28):Lerp(hair, 0.10)
	local function iris(c: Color3): any
		if glow then return { color = c3(glow, { 90, 180, 255 }), glow = true } end
		if shape == "void" then return { color = c:Lerp(WHITE, 0.15), glow = true } end
		return { color = c }
	end
	local dotted = shape == "dot" or shape == "dotlash"
	local eyePiece = FIXED[shape] or ("fe_" .. shape .. "_" .. mood.eye)
	if not Garb.info(eyePiece) then eyePiece = "fe_bright_" .. mood.eye end
	-- (dots lit from inside, else in ink)
	add(eyePiece, {
		white = { color = rgb(252, 251, 253) }, iris = iris(eye), iris2 = iris(other), line = { color = if shape == "onescar" then skin:Lerp(rgb(150, 62, 58), 0.6) else fold },
		dark = if dotted and glow then { color = c3(glow, { 90, 180, 255 }), glow = true } else { color = if dotted then rgb(26, 20, 24) else lash },
	})
	-- the brows
	local style = look.brows or "straight"
	if style ~= "none" and Garb.info("fb_" .. style) then
		local col = { color = hair:Lerp(rgb(34, 24, 20), 0.35) }
		for _, side in { -1, 1 } do
			-- (piece: the brow seen on the right, the head's left; flip: the other)
			local lift = (mood.lift or 0) + (if mood.raise and side == 1 then 0.022 else 0)
			add("fb_" .. style, { main = col }, { flip = side == -1, shift = Vector3.new(0, lift, 0), turn = mood.tilt or 0 })
		end
	end
	-- the nose: a shade of the skin, a light on it
	local nose = look.nose
	if nose == nil or nose == "auto" then nose = NOSE_FOR[shape] or "soft" end
	if nose ~= "none" and Garb.info("fn_" .. nose) then
		add("fn_" .. nose, {
			line = { color = skin:Lerp(rgb(140, 62, 44), 0.34):Lerp(BLACK, if light < 0.4 then 0.38 else 0.12) },
			light = { color = skin:Lerp(rgb(255, 236, 220), if light < 0.4 then 0.28 else 0.45) },
		})
	end
	-- the mouth
	local mouth = look.mouth
	if mouth == nil or mouth == "auto" or not Garb.info("fm_" .. mouth) then mouth = mood.mouth end
	add("fm_" .. mouth, {
		line = { color = if string.sub(mouth, 1, 2) == "p_" then rgb(26, 20, 24) elseif light < 0.4 then rgb(52, 22, 24) else rgb(92, 40, 44) },
		["in"] = { color = if mouth == "lips" or mouth == "lolly" then rgb(204, 78, 92) elseif mouth == "gum" then rgb(255, 142, 184) elseif mouth == "whistle" then skin:Lerp(rgb(214, 92, 96), 0.55) else rgb(236, 112, 118) },
		teeth = { color = rgb(252, 250, 246) },
	})
	-- the marks
	local pink = if light < 0.4 then skin:Lerp(rgb(206, 70, 74), 0.42) else skin:Lerp(rgb(246, 112, 122), 0.45)
	local mark = look.marks or "none"
	if mood.blush and mark ~= "blush" then add("fk_blush", { main = { color = skin:Lerp(pink, 0.8) }, light = { color = pink:Lerp(rgb(210, 70, 84), 0.4) } }) end
	if mood.bags and mark ~= "dark_circles" then add("fk_dark_circles", { main = { color = skin:Lerp(rgb(96, 62, 92), 0.32) } }) end
	if mark ~= "none" and Garb.info("fk_" .. mark) then
		local trim = c3(Looks.color("PALETTE", look.trim), { 176, 34, 42 })
		local scar = if light < 0.4 then skin:Lerp(rgb(228, 150, 130), 0.42) else skin:Lerp(rgb(150, 54, 50), 0.72)
		local main, lit = scar, skin:Lerp(rgb(255, 214, 204), if light < 0.4 then 0.35 else 0.5)
		if mark == "freckles" then main = skin:Lerp(rgb(128, 60, 32), 0.62)
		elseif mark == "beauty" or mark == "mole_eye" then main = rgb(48, 30, 28)
		elseif mark == "blush" then main, lit = pink, pink:Lerp(rgb(210, 70, 84), 0.45)
		elseif mark == "dark_circles" then main = skin:Lerp(rgb(96, 62, 92), 0.38)
		elseif mark == "burn" then main, lit = skin:Lerp(rgb(172, 72, 62), 0.5), skin:Lerp(rgb(206, 112, 96), 0.5)
		elseif mark == "war_paint" or mark == "war_hand" or mark == "war_fangs" or mark == "war_mask" or mark == "clan_lines" or mark == "star" or mark == "tiger" or mark == "scales" then main = trim
		elseif mark == "half_paint" then main, lit = trim, trim:Lerp(WHITE, 0.45)
		elseif mark == "gem" then main, lit = trim, trim:Lerp(WHITE, 0.55)
		elseif mark == "moon" then main = trim:Lerp(WHITE, 0.25)
		elseif mark == "whiskers" then main = skin:Lerp(rgb(70, 40, 34), 0.72)
		elseif mark == "glitter" then lit = rgb(255, 236, 172)
		elseif mark == "third_eye" then main, lit = lash, rgb(252, 251, 253)
		elseif mark == "tear" then main, lit = rgb(108, 178, 236), WHITE
		elseif mark == "tear_lines" then main = rgb(44, 36, 48)
		elseif mark == "heart" then main = rgb(226, 58, 92)
		elseif mark == "plasters" or mark == "nose_plaster" then main, lit = rgb(238, 200, 154), rgb(252, 238, 220)
		elseif mark == "crack" then main = skin:Lerp(BLACK, 0.6) end
		add("fk_" .. mark, { main = { color = main }, light = { color = lit }, glow = { color = c3(glow, { 90, 180, 255 }), glow = true } })
	end
	return out
end

function Face.draw(ctx: any, look: any, Looks: any): number
	local head: BasePart = ctx.parts.Head
	local n = 0
	for _, e in Face.parts(look, Looks) do
		local o = e[3]
		for _, p in Garb.put(ctx, head, e[1], e[2], if o then { flip = o.flip, shift = o.shift, turn = o.turn } else nil) do
			p:SetAttribute("Face", true) -- (client/FaceMoves)
			n += 1
		end
	end
	-- the light a glow gives off
	local glow = Looks.color("EYE_GLOW", look.eyeGlow)
	if glow or look.marks == "mana_veins" or look.marks == "crack" or look.marks == "runes" or look.marks == "third_eye" or look.eyeShape == "void" then
		local light = Instance.new("PointLight")
		light.Name = "EyeLight"
		light.Color = c3(glow or (look.eyeShape == "void" and Looks.color("EYES", look.eyes)), { 90, 180, 255 })
		light.Range = 4
		light.Brightness = 0.7
		light.Parent = head
	end
	ctx.model:SetAttribute("FaceDrawn", look.face or "calm")
	-- (what a client that can't make meshes draws it from)
	ctx.model:SetAttribute("FaceLook", table.concat({ look.face or "calm", look.eyes or "brown", look.brows or "straight", look.hairDye or "jet", look.skin or "light", look.eyeGlow or "none", look.marks or "none", look.trim or "mana" }, "|"))
	return n
end

return Face
