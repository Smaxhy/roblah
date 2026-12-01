--[[
	HUNTER SCENES: BitLeveling's own banner art, the picture at the top of every event card.

	The kit's banners (client/SceneArt.luau) are another game's places: a pixel street of
	shopfronts, a Nest, a Wing. This game's are its own: Seoul at night in layers (the far towers
	in haze, apartment blocks with their stairwells lit, the street's signs and cables up close),
	and above all Gates, drawn the way client/GateVfx.luau draws them in 3D: a tall whirlpool of
	light standing on its edge, a ragged rim, arms winding into a dark eye, its light on the
	street. Everything is GUI primitives (Frames, UICorner, UIGradient, UIStroke, TextLabels):
	no images, nothing to upload or lose.

		HunterScenes.draw(parent, scene, seed?, opts?) -> Frame
			A Frame that fills `parent` (Size 1,0,1,0, ClipsDescendants) holding the picture.
			An unknown scene draws HunterScenes.fallback. `seed` varies the details the same way
			every time (which windows are lit, the signs, who stands where, which take of the
			place). opts:
				fade    Color3 of the soft fade into the card at the bottom edge
				card    the pending card ({ id, title, text }): a Gate incident card
				        ("hw_break_B_h") draws its own kind of place, state and rank
				place   an incident place type ("street", "station", "park"...), for the Gate scenes
				state   "open" | "raid" | "break"
				rank    1-6 (E to S): the ring round the Gate, and how big it stands
				kind    "gate" | "red" | "double"
		HunterScenes.animate(frame) -> stop()
			Ambient motion on the parts tagged for it: the Gate turns, sirens beat, signs
			flicker, snow falls, a train passes. One Heartbeat connection at about 30 Hz; it stops
			by itself when the frame leaves the game, and stop() puts everything back.
		HunterScenes.scenes -> { string }      the scene ids
		HunterScenes.placeTypes -> { string }  the incident place types a Gate scene can be set in
		HunterScenes.resolve(scene, opts?) -> id, params     which picture a call draws

	Every scene is drawn on a 360 x 100 stage that keeps its shape: it is sized by the banner's
	height and centred, so a phone's card (about 360 x 128) shows the middle 280 of it and a
	desktop card (about 690 x 128) shows 540: the scenery runs on past the stage on both sides
	(X_MIN to X_MAX), and what a picture is about stays in the middle.

	TWO RULES every scene keeps (Roblox draws them differently from a browser):
	  - a rotated frame is never clipped by ClipsDescendants, so anything turned (a cable, a
	    crane's stay, the Gate's arms) stays inside the part of the stage every screen shows
	    (SAFE_MIN to SAFE_MAX); slopes that run to the edge are cut with a gradient instead
	    (Brush:tri), which is not a rotation
	  - nothing thinner than about a pixel (0.8 of a unit)
]]

local RunService = game:GetService("RunService")

local Theme = require(script.Parent:WaitForChild("UI"):WaitForChild("Theme"))

local HunterScenes = {}

-- the stage, and how far the scenery runs past it
local W, H = 360, 100
local X_MIN, X_MAX = -124, 484
local SAFE_MIN, SAFE_MAX = 46, 314

-- ── colours ─────────────────────────────────────────────────────────────────
local colorCache: { [number]: Color3 } = {}
local function rgb(n: number): Color3
	local c = colorCache[n]
	if not c then
		c = Color3.fromRGB(bit32.rshift(n, 16), bit32.band(bit32.rshift(n, 8), 255), bit32.band(n, 255))
		colorCache[n] = c
	end
	return c
end
local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)

-- the night the game is set in: navy, never grey
local INK = {
	skyTop = rgb(0x050816),
	skyMid = rgb(0x0c1330),
	skyLow = rgb(0x1c2452),
	glow = rgb(0x3a3470), -- the city's own light on the bottom of the sky
	far = rgb(0x232d60), -- the far towers, in haze
	mid = rgb(0x111a3c),
	near = rgb(0x080b1c),
	front = rgb(0x03050c), -- what stands closest: almost black
	road = rgb(0x0b1024),
	roadLit = rgb(0x151c3a),
	warm = rgb(0xffcf8a), -- a lit window
	cool = rgb(0x9fd2ff),
	lamp = rgb(0xffe2a8),
	tape = rgb(0xffd23e),
	siren = rgb(0xff3b4a),
	sirenBlue = rgb(0x3f7bff),
}
-- neon, for signs
local NEON = { rgb(0x4fe3ff), rgb(0xff5fa8), rgb(0xffb347), rgb(0x7dff9e), rgb(0xb18cff), rgb(0xff6b5e), rgb(0xfff07a) }

-- the Gate's colours (client/GateVfx.luau's): blue, or a Red Gate's; a Double Dungeon's second
-- door is the violet the card's own badge uses
local GATE = {
	gate = { rim = rgb(0x78beff), armOuter = rgb(0x326eff), armInner = rgb(0xbee6ff), horizon = rgb(0xdcf5ff), eye = rgb(0x04081a), halo = rgb(0x3c78ff), light = rgb(0x5aa0ff) },
	red = { rim = rgb(0xff6e64), armOuter = rgb(0xc8141e), armInner = rgb(0xffbeaa), horizon = rgb(0xffdcd2), eye = rgb(0x180204), halo = rgb(0xdc1e28), light = rgb(0xff463c) },
	double = { rim = rgb(0xc9a8ff), armOuter = rgb(0x6a3cff), armInner = rgb(0xe6d8ff), horizon = rgb(0xf2eaff), eye = rgb(0x0a0418), halo = rgb(0x7a4cff), light = rgb(0xa684ff) },
}

-- ── a seed's random numbers (Park-Miller, scrambled so that seeds next to each other differ) ──
local MOD = 2147483647
local function hashString(s: string): number
	local h = 0
	for i = 1, #s do
		h = (h * 31 + string.byte(s, i)) % MOD
	end
	return h
end
local function newRandom(seed: number?, salt: string)
	local n = 1
	if type(seed) == "number" and seed == seed and math.abs(seed) < 2 ^ 52 then
		n = seed
	end
	local state = (math.floor(math.abs(n)) % 2147483646 * 16807 + hashString(salt) + 1) % MOD
	state = (state * 48271) % MOD
	state = bit32.bxor(state, bit32.rshift(state, 11))
	state = (state * 16807 + 12345) % MOD
	state = bit32.bxor(state, bit32.rshift(state, 7))
	state = (state * 48271) % MOD
	if state <= 0 then
		state = 1
	end
	local R = {}
	function R.unit(): number
		state = (state * 48271) % MOD
		return (state - 1) / 2147483646
	end
	function R.num(lo: number, hi: number): number
		return lo + (hi - lo) * R.unit()
	end
	function R.int(lo: number, hi: number): number
		return math.min(hi, lo + math.floor(R.unit() * (hi - lo + 1)))
	end
	function R.chance(p: number): boolean
		return R.unit() < p
	end
	function R.pick(list: { any }): any
		return list[math.min(#list, 1 + math.floor(R.unit() * #list))]
	end
	R.unit()
	R.unit()
	return R
end

-- ── the brush: a few shapes on a box measured in its own units ────────────────
-- A brush with `flip` set draws its picture mirrored left to right (words still read the right
-- way): every place has a mirror image for free.
local Brush = {}
Brush.__index = Brush

local function newBrush(parent: Instance, uw: number, uh: number, flip: boolean?): any
	return setmetatable({ parent = parent, uw = uw, uh = uh, z = 0, flip = flip == true }, Brush)
end

-- `centred`: x, y is the middle of the shape, not its top left corner
function Brush:make(class: string, x: number, y: number, w: number, h: number, centred: boolean?): any
	self.z += 1
	local f = Instance.new(class) :: any
	f.BorderSizePixel = 0
	f.ZIndex = self.z
	if centred then
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromScale((if self.flip then self.uw - x else x) / self.uw, y / self.uh)
	else
		f.Position = UDim2.fromScale((if self.flip then self.uw - x - w else x) / self.uw, y / self.uh)
	end
	f.Size = UDim2.fromScale(w / self.uw, h / self.uh)
	f.Parent = self.parent
	return f
end

-- a rectangle
function Brush:box(x: number, y: number, w: number, h: number, color: Color3, alpha: number?): Frame
	local f = self:make("Frame", x, y, w, h)
	f.BackgroundColor3 = color
	if alpha and alpha < 1 then
		f.BackgroundTransparency = 1 - alpha
	end
	return f
end

local function corner(f: Instance, r: number?)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(r or 0.5, 0)
	c.Parent = f
end

-- a rectangle with round corners (r: a share of its shorter side; 0.5 is a pill)
function Brush:round(x: number, y: number, w: number, h: number, color: Color3, alpha: number?, r: number?): Frame
	local f = self:box(x, y, w, h, color, alpha)
	corner(f, r)
	return f
end

function Brush:disc(cx: number, cy: number, r: number, color: Color3, alpha: number?): Frame
	return self:round(cx - r, cy - r, r * 2, r * 2, color, alpha, 0.5)
end

-- an outline (a stroke's thickness is in pixels: keep it for thin lines)
function Brush:ring(x: number, y: number, w: number, h: number, color: Color3, alpha: number?, thick: number?, r: number?): Frame
	local f = self:make("Frame", x, y, w, h)
	f.BackgroundTransparency = 1
	corner(f, r)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Transparency = 1 - (alpha or 1)
	s.Thickness = thick or 1
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = f
	return f
end

-- a bar of a length, turned about its middle (SAFE_MIN..SAFE_MAX only: see the rules above)
function Brush:bar(cx: number, cy: number, len: number, thick: number, deg: number, color: Color3, alpha: number?): Frame
	local f = self:make("Frame", cx, cy, len, thick, true)
	f.BackgroundColor3 = color
	if alpha and alpha < 1 then
		f.BackgroundTransparency = 1 - alpha
	end
	if deg ~= 0 then
		f.Rotation = if self.flip then -deg else deg
	end
	return f
end

-- a straight line between two points: a turned bar
function Brush:line(x1: number, y1: number, x2: number, y2: number, thick: number, color: Color3, alpha: number?): Frame
	local dx, dy = x2 - x1, y2 - y1
	return self:bar((x1 + x2) / 2, (y1 + y2) / 2, math.sqrt(dx * dx + dy * dy), thick, math.deg(math.atan2(dy, dx)), color, alpha)
end

local function sequence(list: { any }, asAlpha: boolean): any
	local keys = {}
	local n = #list
	for i, v in list do
		local t, value
		if type(v) == "table" then
			t, value = v[1], v[2]
		else
			t, value = if n > 1 then (i - 1) / (n - 1) else 0, v
		end
		if asAlpha then
			table.insert(keys, NumberSequenceKeypoint.new(t, 1 - value))
		else
			table.insert(keys, ColorSequenceKeypoint.new(t, value))
		end
	end
	return if asAlpha then NumberSequence.new(keys) else ColorSequence.new(keys)
end

-- a gradient on a shape: colors and alphas are lists of values (spread evenly) or { time, value }
-- pairs; rot 0 runs left to right, 90 top to bottom. A color gradient multiplies the shape's own
-- color, so a shape that takes one is drawn white.
function Brush:grad(f: Instance, rot: number, colors: { any }?, alphas: { any }?): UIGradient
	local g = Instance.new("UIGradient")
	g.Rotation = if self.flip then 180 - rot else rot
	if colors then
		g.Color = sequence(colors, false)
	end
	if alphas then
		g.Transparency = sequence(alphas, true)
	end
	g.Parent = f
	return g
end

-- a rectangle filled top to bottom (or along rot) with colors
function Brush:wash(x: number, y: number, w: number, h: number, colors: { any }, rot: number?, alphas: { any }?): Frame
	local f = self:box(x, y, w, h, WHITE)
	self:grad(f, rot or 90, colors, alphas)
	return f
end

-- a rectangle of one color that fades along rot (alphas as in grad)
function Brush:fade(x: number, y: number, w: number, h: number, color: Color3, rot: number, alphas: { any }): Frame
	local f = self:box(x, y, w, h, color)
	self:grad(f, rot, nil, alphas)
	return f
end

-- a right triangle: the half of the box that holds the corner named ("bl" is a ramp that
-- falls from the top left to the bottom right corner). Cut with a gradient, so it clips.
local HALF_LOW = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.499, 0), NumberSequenceKeypoint.new(0.501, 1), NumberSequenceKeypoint.new(1, 1) })
local HALF_HIGH = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.499, 1), NumberSequenceKeypoint.new(0.501, 0), NumberSequenceKeypoint.new(1, 0) })
local MIRRORED = { tl = "tr", tr = "tl", bl = "br", br = "bl" }
function Brush:tri(x: number, y: number, w: number, h: number, at: string, color: Color3, alpha: number?): Frame
	local f = self:box(x, y, w, h, color, alpha)
	if self.flip then
		at = MIRRORED[at] or at
	end
	local g = Instance.new("UIGradient")
	g.Rotation = if at == "tl" or at == "br" then 45 else 135
	g.Transparency = if at == "tl" or at == "tr" then HALF_LOW else HALF_HIGH
	g.Parent = f
	return f
end

-- a peak: two triangles back to back, the top at `apex` of the way across (0.5: the middle)
function Brush:peak(x: number, y: number, w: number, h: number, color: Color3, alpha: number?, apex: number?)
	local a = w * (apex or 0.5)
	self:tri(x, y, a + 0.2, h, "br", color, alpha)
	self:tri(x + a - 0.2, y, w - a + 0.2, h, "bl", color, alpha)
end

-- stripes cut into a shape: `n` lit bands with gaps between, along rot (0: side by side).
-- `duty` is the lit share of each period. Up to 5 crisp bands; more are drawn soft.
function Brush:stripes(f: Instance, n: number, duty: number?, rot: number?, lead: number?): UIGradient
	local keys = {}
	local d = duty or 0.5
	local e = 0.004
	if n <= 5 then
		local period = 1 / n
		local offset = (lead or 0.5) * period * (1 - d)
		table.insert(keys, NumberSequenceKeypoint.new(0, 1))
		for i = 0, n - 1 do
			local a = i * period + offset
			local z = a + period * d
			if a > e then
				table.insert(keys, NumberSequenceKeypoint.new(math.min(1, a - e), 1))
			end
			table.insert(keys, NumberSequenceKeypoint.new(math.min(1, a), 0))
			table.insert(keys, NumberSequenceKeypoint.new(math.min(1, z), 0))
			if z + e < 1 then
				table.insert(keys, NumberSequenceKeypoint.new(z + e, 1))
			end
		end
		if keys[#keys].Time < 1 then
			table.insert(keys, NumberSequenceKeypoint.new(1, keys[#keys].Value))
		end
	else
		-- soft: one peak a band, as wide as `duty` asks
		local m = math.min(n, 6)
		local half = math.clamp(d, 0.1, 0.9) / (2 * m)
		for i = 0, m - 1 do
			local c = (i + 0.5) / m
			table.insert(keys, NumberSequenceKeypoint.new(math.max(0, c - half * 1.6), 1))
			table.insert(keys, NumberSequenceKeypoint.new(c, 0))
			table.insert(keys, NumberSequenceKeypoint.new(math.min(1, c + half * 1.6), 1))
		end
		if keys[1].Time > 0 then
			table.insert(keys, 1, NumberSequenceKeypoint.new(0, 1))
		end
		if keys[#keys].Time < 1 then
			table.insert(keys, NumberSequenceKeypoint.new(1, 1))
		end
	end
	local g = Instance.new("UIGradient")
	g.Rotation = rot or 0
	g.Transparency = NumberSequence.new(keys)
	g.Parent = f
	return g
end

local FONTS = nil
local function fonts()
	if not FONTS then
		FONTS = { display = Theme.fonts.display, title = Theme.fonts.title, mono = Theme.fonts.mono, med = Theme.fonts.displayMed }
	end
	return FONTS
end

-- words: fitted to their box. `stack` writes them one letter a line (a sign down a wall).
function Brush:text(x: number, y: number, w: number, h: number, text: string, color: Color3, alpha: number?, font: string?, stack: boolean?): TextLabel
	local t = self:make("TextLabel", x, y, w, h) :: TextLabel
	t.BackgroundTransparency = 1
	if stack then
		local letters = {}
		for ch in string.gmatch(text, "%S") do
			table.insert(letters, ch)
		end
		text = table.concat(letters, "\n")
		t.LineHeight = 0.86
	end
	t.Text = text
	t.TextScaled = true
	t.TextWrapped = true
	t.FontFace = fonts()[font or "display"] or fonts().display
	t.TextColor3 = color
	if alpha and alpha < 1 then
		t.TextTransparency = 1 - alpha
	end
	t.AutoLocalize = false
	return t
end

-- a soft light: discs inside each other
function Brush:glow(cx: number, cy: number, r: number, color: Color3, alpha: number?, anim: string?)
	local a = alpha or 0.5
	for _, k in { { 1, 0.3 }, { 0.5, 1 } } do
		local d = self:disc(cx, cy, r * k[1], color, a * k[2])
		if anim then
			d:SetAttribute("Anim", anim)
		end
	end
end

-- a box of its own inside this one, measured in its own units (and clipped to it, if asked)
function Brush:sub(x: number, y: number, w: number, h: number, uw: number?, uh: number?, clip: boolean?, name: string?): any
	local f = self:make("Frame", x, y, w, h)
	f.BackgroundTransparency = 1
	f.ClipsDescendants = clip == true
	if name then
		f.Name = name
	end
	return newBrush(f, uw or w, uh or h, self.flip), f
end

local function tag(f: Instance, anim: string): any
	f:SetAttribute("Anim", anim)
	return f
end
-- ── pieces of the city ──────────────────────────────────────────────────────

-- the sky, top to bottom: night over a lit city (the city's own glow along its bottom edge)
local SKIES = {
	night = { rgb(0x040714), rgb(0x0a112c), rgb(0x1c2458), rgb(0x3b3378) },
	deep = { rgb(0x03050f), rgb(0x070c22), rgb(0x0f1638), rgb(0x1a1f4c) },
	dusk = { rgb(0x0b1030), rgb(0x2a1f58), rgb(0x7a3a6c), rgb(0xe08a5a) },
	alarm = { rgb(0x07060f), rgb(0x170c26), rgb(0x40142f), rgb(0x7a1c2c) },
}
local function sky(b: any, kind: string, horizon: number)
	local s = SKIES[kind] or SKIES.night
	b:wash(X_MIN, 0, X_MAX - X_MIN, horizon, { { 0, s[1] }, { 0.42, s[2] }, { 0.8, s[3] }, { 1, s[4] } }, 90)
end

local function stars(b: any, R: any, n: number, yMax: number)
	for i = 1, n do
		-- the middle of the picture gets its share whatever the screen
		local x = if i % 3 == 0 then R.num(X_MIN, X_MAX) else R.num(30, 330)
		local s = b:box(x, R.num(2, yMax), 0.9, 0.9, WHITE, R.num(0.3, 0.85))
		if i % 3 == 1 then
			tag(s, "twinkle")
		end
	end
end

-- the far towers: one row of plain blocks in haze, between x0 and x1
local function farSkyline(b: any, R: any, base: number, lo: number, hi: number, color: Color3, x0: number?, x1: number?)
	local x = (x0 or X_MIN) - R.num(0, 10)
	local stop = x1 or X_MAX
	while x < stop do
		local w = R.num(30, 56)
		local h = R.num(lo, hi)
		b:box(x, base - h, w + 0.4, h, color)
		x += w
	end
end

-- windows on a wall: lit columns cut into rows (4 instances whatever the count)
local function windows(b: any, x: number, y: number, w: number, h: number, cols: number, rows: number, wall: Color3, lit: Color3, alpha: number?)
	local f = b:box(x, y, w, h, lit, alpha or 0.85)
	b:stripes(f, cols, 0.56, 0)
	local m = b:box(x, y, w, h, wall)
	b:stripes(m, rows, 0.4, 90, 0)
end

-- an apartment block the way Seoul builds them: a tall slab, its stairwell lit top to bottom,
-- the lift room on the roof. `plain` leaves the windows as one soft sheet.
local function apartment(b: any, R: any, x: number, base: number, w: number, h: number, wall: Color3, plain: boolean?)
	local top = base - h
	b:box(x, top, w, h, wall)
	b:box(x + w * 0.38, top - 2.6, w * 0.24, 3, wall)
	local lit = if R.chance(0.7) then INK.warm else INK.cool
	local rows = math.clamp(math.floor(h / 5.4), 3, 8)
	if plain then
		local f = b:box(x + 1.5, top + 2.5, w - 3, h - 4, lit, R.num(0.2, 0.36))
		b:stripes(f, rows, 0.4, 90, 0)
	else
		windows(b, x + 1.4, top + 2.4, w - 2.8, h - 4.4, 5, rows, wall, lit, R.num(0.55, 0.8))
		-- the stairwell: a strip of landings, every one lit
		local s = b:box(x + w * 0.5 - 1, top + 2, 2, h - 3, INK.cool, 0.95)
		b:stripes(s, rows, 0.55, 90, 0)
	end
end

-- an office tower: glass, a few floors still working late
local function tower(b: any, R: any, x: number, base: number, w: number, h: number, wall: Color3, mast: boolean?)
	local top = base - h
	b:box(x, top, w, h, wall)
	local f = b:box(x + 1.2, top + 2, w - 2.4, h - 3, if R.chance(0.5) then INK.cool else INK.warm, R.num(0.22, 0.42))
	b:stripes(f, math.clamp(math.floor(h / 4.5), 4, 9), 0.4, 90, R.unit())
	if mast then
		-- a mast and its warning light
		b:box(x + w * 0.5 - 0.45, top - 7, 0.9, 7, wall)
		tag(b:box(x + w * 0.5 - 0.8, top - 8.4, 1.6, 1.6, INK.siren), "blink")
	end
end

-- Namsan and the tower on it, far off
local function namsan(b: any, cx: number, base: number, color: Color3)
	b:round(cx - 58, base - 17, 116, 46, color, 1, 0.5)
	-- the shaft, the pod two thirds up, the mast
	b:box(cx - 0.9, base - 40, 1.8, 24, color)
	b:round(cx - 3.4, base - 35.5, 6.8, 3.8, color:Lerp(INK.cool, 0.5), 1, 0.3)
	b:box(cx - 0.45, base - 50, 0.9, 11, color)
	tag(b:box(cx - 0.8, base - 51.4, 1.6, 1.6, INK.siren), "blink")
end

-- invented names for the signs (no real shop is called any of these)
local SIGN_SHORT = { "DAL", "PC", "TEA", "BBQ", "24H", "HOF", "NURI", "SOL", "BOM", "ARA", "MART", "CAFE", "SING", "TOFU" }
local SIGN_LONG = { "NAMU BOOKS", "DAL NOODLE", "BYEOL PC", "GARAM TEA", "MARU BBQ", "NOEUL CAFE", "HAEDAL MART", "DAON HAIR", "SOL MANDU", "ARA SING" }

-- a sign down a wall, lit from inside: letters one over the other (4 instances)
local function wallSign(b: any, R: any, x: number, y: number, w: number, h: number, color: Color3, word: string?): any
	local f = b:round(x, y, w, h, color:Lerp(BLACK, 0.7), 1, 0.22)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = 1.2
	s.Parent = f
	b:text(x + w * 0.08, y + h * 0.06, w * 0.84, h * 0.88, word or R.pick(SIGN_SHORT), color:Lerp(WHITE, 0.4), 1, "title", true)
	return f
end

-- a sign across a shop front (2 instances)
local function shopSign(b: any, R: any, x: number, y: number, w: number, h: number, color: Color3, words: string?): any
	local f = b:box(x, y, w, h, color:Lerp(BLACK, 0.2))
	b:text(x + 0.6, y + h * 0.1, w - 1.2, h * 0.8, words or R.pick(SIGN_LONG), rgb(0x0a0d1c), 1, "title")
	return f
end

-- a street lamp: the post, the arm, the lamp and its light on the ground (7 instances)
local function streetLamp(b: any, x: number, base: number, h: number, dir: number, color: Color3?)
	local c = color or INK.lamp
	b:box(x - 0.55, base - h, 1.1, h, INK.front)
	b:box(if dir > 0 then x else x - 7, base - h, 7.5, 1, INK.front)
	local lx = x + dir * 7
	b:round(lx - 2, base - h + 0.5, 4, 1.8, c, 1, 0.5)
	b:disc(lx, base - h + 1.4, 5.5, c, 0.18)
	b:round(lx - 13, base - 2.4, 26, 4.8, c, 0.16, 0.5)
end

-- a person, standing: a head and a body, cut out against the light (4 instances; `small`: 2)
local function person(b: any, x: number, foot: number, h: number, color: Color3, small: boolean?, w: number?)
	local bw = (w or 0.32) * h
	if small then
		b:box(x - bw / 2, foot - h * 0.8, bw, h * 0.8, color)
		b:box(x - h * 0.1, foot - h, h * 0.2, h * 0.2, color)
	else
		b:round(x - bw / 2, foot - h * 0.8, bw, h * 0.8, color, 1, 0.34)
		b:disc(x, foot - h * 0.89, h * 0.115, color)
	end
end

-- a phone held up to film: an arm and a lit screen
local function phoneUp(b: any, x: number, foot: number, h: number, color: Color3, screen: Color3, side: number)
	b:box(x + side * h * 0.13 - 0.5, foot - h * 1.02, 1, h * 0.36, color)
	b:box(x + side * h * 0.13 - 1.1, foot - h * 1.1, 2.2, 1.5, screen)
end
-- ── the Gate ────────────────────────────────────────────────────────────────
-- The whirlpool client/GateVfx.luau builds in 3D, flat: a halo behind, a rim of light with
-- ragged pieces riding it, spiral arms winding into a dark eye with a bright ring round it,
-- sparks drawn in. `torn` is a Gate that has broken: thrown wide, the eye a hole, cracks in the
-- air round it. rank (1-6) is the reading: its color rings the rim (canon draws every Gate
-- blue; only a Red Gate is named for its color), and a stronger Gate stands taller.
local function gatePalette(kind: string?)
	return GATE[kind or "gate"] or GATE.gate
end

local function swirlTag(f: Instance, kind: string, ...: number)
	local parts = {}
	for _, v in { ... } do
		table.insert(parts, string.format("%.4f", v))
	end
	f:SetAttribute("Anim", kind)
	f:SetAttribute("Swirl", table.concat(parts, ","))
end

local function drawGate(b: any, R: any, cx: number, base: number, h: number, o: any)
	local pal = gatePalette(o.kind)
	local torn = o.torn == true
	local ry = h / 2
	local rx = ry * (if torn then 0.94 else 0.78)
	local cy = base - ry - h * 0.04
	local reading = if o.kind == "red" then pal.rim elseif o.rank then Theme.rankColors[o.rank] or pal.rim else pal.rim
	local g, holder = b:sub(0, 0, W, H, W, H, false, "Gate")
	if b.flip then
		-- (a Gate is its own mirror image: it is drawn the right way round, where the mirror puts it)
		cx = W - cx
		g.flip = false
	end
	holder:SetAttribute("Kind", o.kind or "gate")
	holder:SetAttribute("Rank", o.rank or 0)
	-- the halo: its light on the air
	tag(g:round(cx - rx * 2.5, cy - ry * 1.5, rx * 5, ry * 3, pal.halo, 0.09, 0.5), "pulse")
	tag(g:round(cx - rx * 1.7, cy - ry * 1.24, rx * 3.4, ry * 2.48, pal.halo, 0.16, 0.5), "pulse")
	-- the reading's color, a ring close round the rim
	g:ring(cx - rx * 1.15, cy - ry * 1.115, rx * 2.3, ry * 2.23, reading, 0.95, 2, 0.5)
	-- the basin the arms turn on, and the rim round it
	local body = g:round(cx - rx, cy - ry, rx * 2, ry * 2, WHITE, 1, 0.5)
	g:grad(body, 90, { pal.armOuter:Lerp(pal.eye, 0.3), pal.eye:Lerp(pal.armOuter, 0.16), pal.armOuter:Lerp(pal.eye, 0.45) })
	local rim = Instance.new("UIStroke")
	rim.Color = pal.rim:Lerp(WHITE, 0.35)
	rim.Thickness = if torn then 3 else 2.4
	rim.Parent = body
	-- the arms: the outer ones slow, the inner ones fast, each a run of streaks along its spiral,
	-- brighter the further in
	local function arms(count: number, pieces: number, r0: number, r1: number, twist: number, speed: number, thick: number)
		local drho = r1 - r0
		for a = 0, count - 1 do
			local start = a / count * math.pi * 2 + R.num(0, 0.5)
			for i = 0, pieces - 1 do
				local u = (i + 0.5) / pieces
				local rho = r0 + drho * u
				local phase = start + u * twist
				local px, py = cx + rx * rho * math.cos(phase), cy + ry * rho * math.sin(phase)
				local tx = rx * (drho * math.cos(phase) - rho * twist * math.sin(phase))
				local ty = ry * (drho * math.sin(phase) + rho * twist * math.cos(phase))
				local len = math.sqrt(tx * tx + ty * ty) / pieces * 1.18
				local f = g:bar(px, py, math.max(1.4, len), math.max(0.9, thick * (1.1 - u * 0.5)), math.deg(math.atan2(ty, tx)), pal.rim:Lerp(pal.horizon, u), 0.5 + u * 0.5)
				swirlTag(f, "swirl", cx, cy, rx, ry, phase, rho, drho, twist, speed)
			end
		end
	end
	arms(3, 4, 0.9, 0.42, 2.4, 0.45, h * 0.05)
	arms(2, 3, 0.58, 0.28, 2.0, 1.1, h * 0.04)
	-- ragged pieces riding the rim, each a little different
	local flecks = if torn then 9 else 7
	for i = 1, flecks do
		local a = (i + R.num(-0.3, 0.3)) / flecks * math.pi * 2
		local out = if torn then R.num(1.06, 1.42) else R.num(1.0, 1.07)
		local px, py = cx + rx * out * math.cos(a), cy + ry * out * math.sin(a)
		local tx, ty = -rx * math.sin(a), ry * math.cos(a)
		local f = g:bar(px, py, h * R.num(0.07, 0.15), h * R.num(0.022, 0.04), math.deg(math.atan2(ty, tx)) + (if torn then R.num(-40, 40) else 0), pal.horizon, R.num(0.7, 1))
		tag(f, "shimmer")
	end
	-- the eye, and the bright ring just round it
	local e = if torn then 0.5 else 0.27
	local eye = g:round(cx - rx * e, cy - ry * e, rx * e * 2, ry * e * 2, pal.eye, 1, 0.5)
	local s = Instance.new("UIStroke")
	s.Color = pal.horizon
	s.Thickness = 1.5
	s.Transparency = if torn then 0.45 else 0.05
	s.Parent = eye
	-- sparks drawn in from the rim
	for i = 1, 4 do
		local a = R.num(0, math.pi * 2)
		local f = g:box(cx + rx * 1.1 * math.cos(a), cy + ry * 1.1 * math.sin(a), 1.2, 1.2, pal.horizon, 0.9)
		swirlTag(f, "inflow", cx, cy, rx, ry, a, 0.3 + i * 0.07)
	end
	if torn then
		-- cracks in the air where it tore: bent streaks leading away from the rim
		for i = 1, 5 do
			local a = (i + R.num(-0.3, 0.3)) / 5 * math.pi * 2 - 0.4
			local x0, y0 = cx + rx * 1.1 * math.cos(a), cy + ry * 1.06 * math.sin(a)
			local l1 = R.num(5, 9)
			local a1 = a + R.num(-0.5, 0.5)
			local x1, y1 = x0 + l1 * math.cos(a1), y0 + l1 * math.sin(a1) * 0.8
			local a2 = a + R.num(-0.8, 0.8)
			local l2 = R.num(3, 7)
			local x2, y2 = x1 + l2 * math.cos(a2), y1 + l2 * math.sin(a2) * 0.8
			tag(g:line(x0, y0, x1, y1, 1.3, pal.horizon, 0.95), "flicker")
			tag(g:line(x1, y1, x2, y2, 0.9, pal.rim, 0.8), "flicker")
		end
	end
	return { cx = cx, cy = cy, rx = rx, ry = ry, pal = pal, reading = reading }
end

-- the Gate's light on what stands round it: a wash over the walls behind it (drawn before the
-- Gate), then a pool on the ground and its long reflection toward us
local function gateWash(b: any, cx: number, base: number, h: number, o: any)
	local pal = gatePalette(o.kind)
	b:fade(cx - h * 1.5, base - h * 1.2, h * 3, h * 1.2, pal.light, 0, { 0, 0.24, 0 })
end
local function gatePool(b: any, cx: number, base: number, h: number, o: any)
	local pal = gatePalette(o.kind)
	local floor = H - base
	local pool = b:round(cx - h * 0.95, base - 2.4, h * 1.9, 6, pal.light, 0.5, 0.5)
	b:grad(pool, 0, nil, { 0, 1, 0 })
	b:fade(cx - h * 0.62, base + 1, h * 1.24, floor, pal.light, 90, { 0.3, 0 })
	b:fade(cx - h * 0.16, base + 1, h * 0.32, floor, pal.horizon, 90, { 0.45, 0 })
end
-- ── the finishing layers every banner gets: the edges fall away, the bottom fades into the card ──
local function finish(root: Frame, fade: Color3?)
	local b = newBrush(root, 100, 100)
	b.z = 500
	local v = b:fade(0, 0, 100, 100, BLACK, 0, { { 0, 0.6 }, { 0.15, 0 }, { 0.85, 0 }, { 1, 0.6 } })
	v.Name = "Vignette"
	local f = b:fade(0, 60, 100, 40, fade or Theme.colors.paper, 90, { { 0, 0 }, { 0.5, 0.3 }, { 1, 1 } })
	f.Name = "Fade"
end

-- ══ THE SCENES ═════════════════════════════════════════════════════════════
-- Each scene is { draw = function(b, k) } on the stage's brush. k: { R (the seed's random
-- numbers), take (1-3: which take of the place), state, rank, kind, place, card }.
-- What matters stands between y 0 and about 84: below that the picture fades into the card.

local SCENES: { [string]: any } = {}
local ORDER: { string } = {}
local function scene(id: string, def: any)
	def.id = id
	SCENES[id] = def
	table.insert(ORDER, id)
end

-- the city behind a place: the far towers in haze, Namsan if it shows, the blocks nearer in.
-- o: { horizon, base (where the blocks stand), hill (Namsan's x), gap = { x, half } (nothing
-- drawn there: the Gate hides it), lo, hi (how tall the blocks are), detail (how many get every
-- window), haze }
local function cityBack(b: any, k: any, o: any)
	local R = k.R
	local horizon = o.horizon or 64
	sky(b, k.sky or "night", horizon)
	stars(b, R, o.stars or 5, 24)
	farSkyline(b, R, horizon + 1, 16, 34, INK.far)
	-- the city's glow, low between the far towers and the near ones
	local haze = o.haze or 0.5
	if haze > 0 then
		b:fade(X_MIN, horizon - 24, X_MAX - X_MIN, 26, INK.glow, 90, { 0, haze })
	end
	if o.hill then
		namsan(b, o.hill, horizon - 5, INK.far:Lerp(INK.mid, 0.5))
	end
	local base = o.base or horizon + 2
	local x = X_MIN
	local detailed = 0
	while x < X_MAX do
		local w = R.num(40, 60)
		local mid = x + w / 2
		if not (o.gap and math.abs(mid - o.gap[1]) < o.gap[2]) then
			local low = o.hill ~= nil and math.abs(mid - o.hill) < 46
			local h = if low then R.num(12, 20) else R.num(o.lo or 28, o.hi or 50)
			local centre = mid > 50 and mid < 310
			if not low and centre and detailed < (o.detail or 2) and R.chance(0.75) then
				detailed += 1
				apartment(b, R, x, base, w, h, INK.mid)
			elseif low or R.chance(0.5) then
				apartment(b, R, x, base, w, h, INK.mid, true)
			else
				tower(b, R, x + w * 0.12, base, w * 0.76, h + R.num(4, 12), INK.mid, centre and R.chance(0.5))
			end
		end
		x += w + R.num(3, 10)
	end
end
-- ── Gate places: where the world's own incidents put a Gate ────────────────────
-- A place is { back = function(b, k) -> anchors, front = function(b, k, anchors)? }. back draws
-- the place and says where the Gate stands: { gx, base (the ground under it), ground (where the
-- ground begins), h (how tall a C-rank Gate stands here), people (where a crowd stands) }. The
-- Gate, what the state adds (a crowd, a raid team, a break) and front (what stands closer than
-- the Gate) are drawn over it by gateScene. k.quiet: the state wants the place emptier (a
-- cordon, a break: shutters down).
local PLACES: { [string]: any } = {}
local PLACE_ORDER = { "street", "plaza", "station", "parking", "construction", "park", "riverside", "industrial", "residential", "forest", "mountain", "farmland", "coast" }

-- the ground a city place stands on: wet, lit from its far edge
local function road(b: any, ground: number, colors: { any }?)
	b:wash(X_MIN, ground, X_MAX - X_MIN, H - ground, colors or { INK.roadLit, INK.road, INK.front }, 90)
end

-- a row of low shops along the far side of a street: some lit at the pavement, signs down their
-- walls (each sign lies in the wet road: returns where). o: { tall, wide (how many signs of each
-- kind), skip = { x, half } (nothing there), avoid = { x... } (poles the signs keep clear of) }
local function shopRow(b: any, k: any, ground: number, o: any): { any }
	local R = k.R
	local x = X_MIN + R.num(0, 12)
	local n, tall, wide = 0, 0, 0
	local wet = {}
	local skip = o.skip or { 180, 20 }
	while x < X_MAX do
		local w = R.num(24, 40)
		local h = R.num(o.lo or 9, o.hi or 19)
		local mid = x + w / 2
		if math.abs(mid - skip[1]) > skip[2] then
			n += 1
			b:box(x, ground - h, w + 0.5, h, INK.near)
			local shown = mid > -30 and mid < 390
			if shown and not k.quiet and R.chance(0.6) then
				-- the shop front: light through the glass
				local c = R.pick({ INK.warm, INK.warm, INK.cool, NEON[3] })
				local ww = w * R.num(0.45, 0.7)
				local wx = x + R.num(2, w - ww - 2)
				b:fade(wx, ground - 5.6, ww, 5.6, c, 90, { 0.95, 0.55 })
				if wide < (o.wide or 2) and mid > 20 and mid < 340 and R.chance(0.6) then
					wide += 1
					shopSign(b, R, wx - 1, ground - 9.2, ww + 2, 3.4, NEON[(n % #NEON) + 1])
				end
			end
			local clear = math.abs(mid - skip[1]) > skip[2] + 26
			for _, ax in o.avoid or {} do
				clear = clear and math.abs(mid - ax) > 16
			end
			if tall < (o.tall or 3) and mid > 44 and mid < 316 and clear then
				tall += 1
				local color = NEON[((n + k.take * 2) % #NEON) + 1]
				local sw, sh = 6.6, R.num(16, 20)
				local sx = x + R.num(1, w - sw - 1)
				local sign = wallSign(b, R, sx, ground - h - sh * 0.36, sw, sh, color)
				if tall == 2 then
					tag(sign, "flicker")
				end
				table.insert(wet, { sx, sw, color })
			elseif shown and R.chance(0.3) then
				-- a water tank on the roof
				b:box(x + R.num(2, w - 8), ground - h - 3.2, 5.5, 3.4, INK.near)
			end
		end
		x += w + (if R.chance(0.2) then R.num(2, 5) else 0)
	end
	return wet
end

-- a street: shops under apartment blocks, signs down the walls, cables, the crossing
PLACES.street = {
	back = function(b: any, k: any)
		local ground = 66
		local hillX = if k.take == 1 then 98 elseif k.take == 3 then 264 else nil
		cityBack(b, k, { horizon = 62, base = 64, hill = hillX, gap = { 180, 24 }, detail = 2 })
		local wet = shopRow(b, k, ground, { tall = 3, wide = 2, avoid = { 72, 288 } })
		-- the road, wet: every sign lies in it
		road(b, ground)
		for _, s in wet do
			b:fade(s[1], ground + 0.4, s[2], 13, s[3], 90, { 0.45, 0 })
		end
		local cross = b:box(180 - 62, ground + 5, 124, 4.6, WHITE, 0.2)
		b:stripes(cross, 5, 0.5, 0)
		return { gx = 180, base = 77, ground = ground, h = 60 }
	end,
	front = function(b: any, k: any, A: any)
		-- poles and the cables strung between them
		for _, x in { 72, 288 } do
			b:box(x - 0.6, 22, 1.3, A.ground - 22 + 6, INK.front)
			b:box(x - 5, 25.6, 10, 1, INK.front)
		end
		b:line(72, 26, 180, 30, 0.8, INK.front, 0.9)
		b:line(180, 30, 288, 26, 0.8, INK.front, 0.9)
	end,
}

-- a plaza: glass towers round an open square, the big screen, the fountain
PLACES.plaza = {
	back = function(b: any, k: any)
		local R = k.R
		local ground = 66
		cityBack(b, k, { horizon = 62, base = 64, gap = { 180, 24 }, lo = 36, hi = 58, detail = 1 })
		-- the shopping centre along the square: glass, lit from inside, its screen
		local side = if k.take == 2 then 1 else -1
		local mx = if side < 0 then -40 else 214
		b:box(mx, ground - 26, 186, 26, INK.near)
		local glass = b:box(mx + 3, ground - 22, 180, 19, INK.cool, 0.34)
		b:stripes(glass, 9, 0.5, 0)
		b:box(mx, ground - 27.4, 186, 1.6, INK.cool, 0.7)
		-- the screen: the news, or the alert
		local sx = if side < 0 then 86 else 232
		local alert = k.state == "break"
		b:box(sx - 1, ground - 43, 44, 22, INK.front)
		local screen = b:wash(sx, ground - 42, 42, 20, if alert then { rgb(0x7a1420), rgb(0xd83a44) } else { rgb(0x1c3f9c), rgb(0x6fb4ff) }, 90)
		tag(screen, "pulse")
		b:text(sx + 2, ground - 39.5, 38, 7, if alert then "EVACUATE" elseif k.state == "raid" then "CORDON" else "GATE ALERT", WHITE, 1, "title")
		b:text(sx + 2, ground - 31, 38, 4.6, R.pick({ "HUNTER NEWS LIVE", "CHANNEL 9 LIVE", "CITY NEWS LIVE" }), WHITE, 0.85, "display")
		-- the square: pale paving, lamps set into it
		road(b, ground, { rgb(0x2a3466), rgb(0x141b40), INK.front })
		local seams = b:box(X_MIN, ground, X_MAX - X_MIN, 9, INK.front, 0.3)
		b:stripes(seams, 9, 0.12, 0)
		-- the fountain, on the other side from the screen
		local fx = 180 - side * 62
		b:round(fx - 22, ground + 3.4, 44, 6.4, rgb(0x3a4680), 1, 0.4)
		b:round(fx - 19, ground + 2.6, 38, 3, rgb(0x6fb4ff), 0.55, 0.5)
		for i = -1, 1 do
			tag(b:fade(fx + i * 9 - 1, ground - 9 + math.abs(i) * 4, 2, 12 - math.abs(i) * 4, rgb(0xcfe8ff), 90, { 0.9, 0.2 }), "shimmer")
		end
		return { gx = 180, base = 78, ground = ground, h = 60 }
	end,
	front = function(b: any, k: any, A: any)
		-- lamps along the near edge of the square
		for _, x in { 96, 264 } do
			b:box(x - 0.6, A.ground - 20, 1.2, 34, INK.front)
			b:disc(x, A.ground - 21, 2.2, INK.lamp)
			b:disc(x, A.ground - 21, 6, INK.lamp, 0.16)
		end
	end,
}

-- the names a station's sign can carry (districts and streets are real; the card's own place is
-- used when it names a station)
local STATIONS = { "GURO", "HAPJEONG", "SEOLLEUNG", "SAMSEONG", "MANGWON", "GASAN", "SINCHON" }
local LINES = { rgb(0x3cb44a), rgb(0xff8a2a), rgb(0x2a7de1), rgb(0xa05ad6) }
local function stationName(k: any): string
	local text = k.card and (tostring(k.card.title or "") .. " " .. tostring(k.card.text or "")) or ""
	local name = string.match(text, "(%u%l+ ?%u?%l*) Station")
	if name and #name <= 12 then
		return string.upper(name)
	end
	return k.R.pick(STATIONS)
end

-- a subway entrance: the stairs down under their glass roof, the sign, a bus shelter
PLACES.station = {
	back = function(b: any, k: any)
		local R = k.R
		local ground = 66
		local hillX = if k.take == 3 then 268 else nil
		cityBack(b, k, { horizon = 62, base = 64, hill = hillX, gap = { 180, 24 }, detail = 1 })
		shopRow(b, k, ground, { tall = 1, wide = 1, skip = { 150, 64 }, avoid = { 244 } })
		road(b, ground)
		-- the entrance: glass walls, a roof, the stairwell's light coming up
		local ex = 96
		local line = LINES[k.take] or LINES[1]
		b:fade(ex + 2, ground - 15, 44, 21, INK.lamp, 90, { 0.15, 0.85 })
		local steps = b:box(ex + 6, ground - 4, 36, 10, INK.front, 0.5)
		b:stripes(steps, 4, 0.3, 90, 0)
		b:box(ex, ground - 16, 2.2, 22, INK.front)
		b:box(ex + 45.8, ground - 16, 2.2, 22, INK.front)
		local glassL = b:box(ex + 2.2, ground - 14, 10, 20, INK.cool, 0.22)
		b:stripes(glassL, 2, 0.84, 0)
		b:round(ex - 3, ground - 19.4, 54, 4, INK.front, 1, 0.3)
		-- the name over the stairs, in the line's color
		b:box(ex + 1, ground - 26, 46, 6.4, rgb(0xf2f4fa))
		b:box(ex + 1, ground - 26, 7.4, 6.4, line)
		b:text(ex + 1.6, ground - 25.2, 6.2, 4.8, tostring(k.take + 1), WHITE, 1, "title")
		b:text(ex + 10, ground - 25, 36, 4.6, stationName(k), rgb(0x0a0d1c), 1, "title")
		-- the pylon beside it: the line's ring
		b:box(ex - 9.6, ground - 30, 1.4, 36, INK.front)
		b:disc(ex - 9, ground - 33, 4.4, line)
		b:disc(ex - 9, ground - 33, 2.6, rgb(0xf2f4fa))
		-- a bus shelter on the far side: its roof, its lit panel
		local sx = 232
		b:box(sx, ground - 15, 34, 1.6, INK.front)
		b:box(sx + 2, ground - 15, 1.2, 19, INK.front)
		b:box(sx + 31, ground - 15, 1.2, 19, INK.front)
		tag(b:wash(sx + 20, ground - 12.4, 10, 13, { rgb(0xfff0c8), R.pick(NEON) }, 90), "pulse")
		b:box(sx + 5, ground - 3.4, 13, 1.4, INK.front)
		return { gx = 180, base = 77, ground = ground, h = 58, people = { { -44, 9, 22 }, { 50, 7, 21 }, { 70, 13, 25 } } }
	end,
}

-- a car, parked: `alarm` sets its lamps flashing (5 instances, 7 with the lamps)
local function car(b: any, x: number, foot: number, w: number, color: Color3, alarm: boolean?)
	local h = w * 0.3
	b:round(x, foot - h - 0.8, w, h, color, 1, 0.34)
	b:round(x + w * 0.2, foot - h * 1.86, w * 0.56, h * 1.2, color, 1, 0.36)
	b:box(x + w * 0.27, foot - h * 1.66, w * 0.42, h * 0.62, rgb(0x1c2850))
	if alarm then
		tag(b:box(x + 0.4, foot - h * 0.86, 1.8, 1.3, rgb(0xffb84a)), "blink")
		tag(b:box(x + w - 2.2, foot - h * 0.86, 1.8, 1.3, rgb(0xffb84a)), "blink")
	end
end

-- a car park: the decks behind, rows of cars with every alarm going, the lamps on their masts
PLACES.parking = {
	back = function(b: any, k: any)
		local R = k.R
		local ground = 64
		cityBack(b, k, { horizon = 60, base = 62, gap = { 180, 24 }, detail = 1, lo = 30, hi = 48 })
		-- the parking decks: open floors, a car's lamps here and there
		local side = if k.take == 2 then 1 else -1
		local dx = if side < 0 then 24 else 218
		b:box(dx, ground - 30, 118, 30, INK.near)
		local decks = b:box(dx + 2, ground - 27, 114, 24, rgb(0x1a2550))
		b:stripes(decks, 4, 0.52, 90, 0)
		local lamps = b:box(dx + 6, ground - 26, 106, 1.2, INK.warm, 0.8)
		b:stripes(lamps, 9, 0.2, 0)
		-- the sign: a white P on blue
		local px = if side < 0 then dx + 100 else dx + 4
		b:box(px + 5.4, ground - 44, 1.4, 16, INK.near)
		b:round(px, ground - 47, 12, 12, rgb(0x2a57c8), 1, 0.2)
		b:text(px + 1.5, ground - 46, 9, 10, "P", WHITE, 1, "title")
		-- the lot: bays painted on it
		road(b, ground, { rgb(0x1c2448), rgb(0x10163a), INK.front })
		local bays = b:box(180 - 150, ground + 1, 300, 5, WHITE, 0.2)
		b:stripes(bays, 9, 0.1, 0)
		-- the far row of cars, their alarms all going
		local colors = { rgb(0x2a3566), rgb(0x3c4470), rgb(0x1a2244), rgb(0x54305a), rgb(0x20405a) }
		for i, x in { 62, 96, 232, 266, 300 } do
			car(b, x + R.num(-2, 2), ground + 5, 26, colors[(i + k.take) % #colors + 1], not k.quiet or i % 2 == 0)
		end
		return { gx = 180, base = 78, ground = ground, h = 58, people = { { -52, 12, 24 }, { 58, 10, 23 } } }
	end,
	front = function(b: any, k: any, A: any)
		-- the masts and their lamps
		for _, x in { 130, 236 } do
			b:box(x - 0.6, 8, 1.3, A.ground - 2, INK.front)
			b:box(x - 6, 8, 12, 1.2, INK.front)
			b:round(x - 7, 9.2, 5, 1.8, rgb(0xdff0ff), 1, 0.4)
			b:round(x + 2, 9.2, 5, 1.8, rgb(0xdff0ff), 1, 0.4)
			b:fade(x - 14, 11, 28, 40, rgb(0xdff0ff), 90, { 0.14, 0 })
		end
		-- the nearest cars, dark against it all
		car(b, 84, A.base + 14, 34, INK.front, true)
		car(b, 248, A.base + 15, 36, INK.front, true)
	end,
}

-- a building site: the frame going up, the crane over it, the pit the Gate stands in
local SITE = { concrete = rgb(0x39447a), crane = rgb(0xd29a2c), earth = rgb(0x3a3158), board = rgb(0xf2f4fa) }
PLACES.construction = {
	back = function(b: any, k: any)
		local R = k.R
		local ground = 66
		cityBack(b, k, { horizon = 62, base = 64, gap = { 180, 24 }, detail = 0, lo = 24, hi = 42 })
		-- the frame: floors and columns, nothing between them yet
		local fx, fw, fh = 40, 86, 50
		local floors = b:box(fx, ground - fh, fw, fh, SITE.concrete)
		b:stripes(floors, 5, 0.2, 90, 0)
		local cols = b:box(fx, ground - fh, fw, fh, SITE.concrete)
		b:stripes(cols, 5, 0.13, 0, 0)
		b:box(fx + fw - 2.2, ground - fh, 2.2, fh, SITE.concrete)
		-- netting over one corner, and a lamp on a floor that's working late
		b:box(fx, ground - fh * 0.62, fw * 0.4, fh * 0.62, rgb(0x2fa87c), 0.36)
		tag(b:disc(fx + fw * 0.7, ground - fh * 0.7, 1.7, INK.lamp), "pulse")
		b:disc(fx + fw * 0.7, ground - fh * 0.7, 7, INK.lamp, 0.2)
		-- the crane: its mast, the long arm out over the site, the hook hanging
		local cx = fx + fw + 12
		local mast = b:box(cx - 1.8, 7, 3.6, ground - 7, SITE.crane:Lerp(BLACK, 0.3))
		b:stripes(mast, 9, 0.7, 90)
		b:box(cx - 30, 5.4, 196, 1.8, SITE.crane)
		b:box(cx - 0.8, 0.6, 1.6, 5, SITE.crane)
		b:line(cx, 1, cx + 84, 5.6, 0.8, SITE.crane, 0.8)
		b:line(cx, 1, cx - 27, 5.6, 0.8, SITE.crane, 0.8)
		b:box(cx - 31, 7, 10, 4.6, SITE.concrete)
		b:box(cx + 2, 7, 6.4, 5, rgb(0x8a651c))
		local hx = cx + R.num(96, 150)
		b:box(hx - 0.45, 7, 0.9, R.num(8, 14), SITE.crane, 0.9)
		tag(b:box(cx - 0.9, -0.4, 1.8, 1.8, INK.siren), "blink")
		-- the hoarding along the street: its warning band, the board every site hangs up
		b:box(X_MIN, ground - 8.5, X_MAX - X_MIN, 8.5, rgb(0x212b5a))
		local band = b:box(X_MIN, ground - 8.5, X_MAX - X_MIN, 1.9, INK.tape, 0.95)
		b:stripes(band, 9, 0.5, 0)
		b:box(238, ground - 15.4, 44, 7.6, SITE.board)
		b:text(240, ground - 14.4, 40, 5.6, "SAFETY FIRST", rgb(0x157a4c), 1, "title")
		-- the site's ground, and the pit with the earth thrown up round it
		road(b, ground, { rgb(0x2c2646), rgb(0x171430), INK.front })
		for _, m in { { -84, 30, 9 }, { 56, 34, 11 } } do
			b:round(180 + m[1], ground + 5 - m[3] * 0.6, m[2], m[3], SITE.earth, 1, 0.5)
		end
		b:round(180 - 60, ground + 3.4, 120, 12, rgb(0x05060d), 1, 0.5)
		-- a digger at the edge of it: tracks, the cab, the arm folded over
		local dx = 252
		b:round(dx, ground + 2, 26, 4.6, INK.front, 1, 0.5)
		b:box(dx + 3, ground - 6, 19, 8.4, SITE.crane)
		b:box(dx + 12, ground - 11.6, 9, 6, SITE.crane:Lerp(BLACK, 0.2))
		b:box(dx + 13.6, ground - 10.4, 5.8, 3.6, rgb(0x1c2850))
		b:line(dx + 6, ground - 5, dx - 10, ground - 22, 2, SITE.crane)
		b:line(dx - 10, ground - 22, dx - 20, ground - 4, 1.7, SITE.crane)
		b:box(dx - 23.4, ground - 5, 5.6, 4.4, INK.front)
		return { gx = 180, base = 79, ground = ground, h = 60, people = { { -62, 10, 23 }, { 44, 9, 22 } } }
	end,
	front = function(b: any, k: any, A: any)
		-- a work lamp on its stand, each side of the pit
		for _, s in { -1, 1 } do
			local x = A.gx + s * 100
			b:box(x - 0.6, A.ground - 11, 1.2, 22, INK.front)
			b:box(x - 3.2, A.ground - 14.4, 6.4, 3.8, rgb(0xfff2c0))
			b:disc(x, A.ground - 12.5, 8, rgb(0xfff2c0), 0.2)
		end
	end,
}

-- a tree: a trunk and a crown (4 instances; `tall`: a second crown, 6)
local function tree(b: any, x: number, base: number, h: number, crown: Color3, trunk: Color3?, tall: boolean?)
	b:box(x - h * 0.035, base - h * 0.5, h * 0.07, h * 0.5, trunk or INK.front)
	b:round(x - h * 0.3, base - h, h * 0.6, h * 0.66, crown, 1, 0.5)
	if tall then
		b:round(x - h * 0.42, base - h * 0.74, h * 0.5, h * 0.42, crown, 1, 0.5)
	end
end

-- a park: the trees with the city over their tops, a pavilion, lamps along the path
PLACES.park = {
	back = function(b: any, k: any)
		local R = k.R
		local ground = 66
		sky(b, k.sky or "night", 62)
		stars(b, R, 7, 26)
		farSkyline(b, R, 62, 22, 40, INK.far)
		b:fade(X_MIN, 36, X_MAX - X_MIN, 28, INK.glow, 90, { 0, 0.5 })
		for _, t in { { 30, 52 }, { 118, 44 }, { 250, 48 }, { 330, 56 } } do
			tower(b, R, t[1] + R.num(-8, 8), 62, 22, t[2], INK.mid, false)
		end
		-- the tree line: crowns run together, darker than the sky
		local leaf = rgb(0x0c1a2c)
		local x = X_MIN
		while x < X_MAX do
			local w = R.num(30, 52)
			b:round(x, ground - R.num(18, 30), w, 40, leaf, 1, 0.5)
			x += w * 0.72
		end
		-- the grass, and the path across it
		road(b, ground, { rgb(0x14283a), rgb(0x0b1626), INK.front })
		b:round(X_MIN, ground + 6, X_MAX - X_MIN, 7, rgb(0x2a3458), 0.7, 0.5)
		-- the pavilion: a tiled roof on four posts
		if k.take ~= 3 then
			local px = if k.take == 1 then 104 else 256
			b:peak(px - 23, ground - 25, 46, 9, INK.front)
			b:box(px - 25, ground - 16.6, 50, 1.8, INK.front)
			for i = 0, 3 do
				b:box(px - 17 + i * 11, ground - 15, 1.4, 14, INK.front)
			end
			b:box(px - 20, ground - 2.4, 40, 2.6, INK.front)
		end
		-- birds going up off the trees
		if k.state ~= "raid" then
			for i = 1, 5 do
				local bx, by = 180 + R.num(-70, 70), R.num(8, 30)
				tag(b:bar(bx, by, 3.4, 0.9, if i % 2 == 0 then 24 else -24, INK.front, 0.9), "rise:0.12")
			end
		end
		return { gx = 180, base = 78, ground = ground, h = 58, people = { { -56, 11, 23 }, { 60, 9, 22 } } }
	end,
	front = function(b: any, k: any, A: any)
		-- the trees nearest us, lit along the side that faces the Gate
		local pal = gatePalette(k.kind)
		for _, t in { { -128, 60 }, { 122, 66 } } do
			local x = A.gx + t[1]
			tree(b, x, A.base + 12, t[2], rgb(0x060f1c), INK.front, true)
			b:box(x + (if t[1] < 0 then 1.2 else -2.2), A.base + 12 - t[2] * 0.5, 1, t[2] * 0.5, pal.rim, 0.7)
		end
		-- a lamp on the path
		local lx = if k.take == 1 then 262 else 98
		b:box(lx - 0.6, A.ground - 22, 1.2, 30, INK.front)
		b:disc(lx, A.ground - 23, 2.4, INK.lamp)
		b:disc(lx, A.ground - 23, 7, INK.lamp, 0.16)
	end,
}

-- the riverside: the Han, a bridge's arches and lamps, the far bank's towers lying in the water
PLACES.riverside = {
	back = function(b: any, k: any)
		local R = k.R
		local bank, ground = 50, 68
		local hillX = if k.take == 1 then 96 elseif k.take == 2 then 262 else nil
		sky(b, k.sky or "night", bank)
		stars(b, R, 7, 22)
		farSkyline(b, R, bank, 14, 28, INK.far)
		b:fade(X_MIN, bank - 20, X_MAX - X_MIN, 20, INK.glow, 90, { 0, 0.5 })
		if hillX then
			namsan(b, hillX, bank - 3, INK.far:Lerp(INK.mid, 0.5))
		end
		-- the far bank: towers, and each one's light lying in the river
		local lights = {}
		local x = X_MIN
		while x < X_MAX do
			local w = R.num(22, 34)
			local mid = x + w / 2
			if not (hillX and math.abs(mid - hillX) < 40) then
				local h = R.num(14, 30)
				tower(b, R, x, bank, w, h, INK.mid, false)
				if mid > 20 and mid < 340 and #lights < 4 and math.abs(mid - 180) > 40 then
					table.insert(lights, { x + w * 0.3, w * 0.4 })
				end
			end
			x += w + R.num(6, 22)
		end
		-- the river
		b:wash(X_MIN, bank, X_MAX - X_MIN, ground - bank, { rgb(0x2c3a84), rgb(0x16205a), rgb(0x0b1132) }, 90)
		for i, l in lights do
			b:fade(l[1], bank, l[2], 16, if i % 2 == 0 then INK.cool else INK.warm, 90, { 0.7, 0 })
		end
		-- the bridge: piers, the deck, an arch over every span, lamps along it
		local deck = bank + 1.5
		for i = -3, 3 do
			local px = 180 + i * 78 + 39
			b:box(px - 2, deck, 4, 9, INK.near)
			if i >= -2 and i <= 0 then
				-- an arch is the top of a ring, cut off at the deck
				local s, clip = b:sub(px + 2, deck - 15, 74, 15, 74, 15, true)
				local _ = clip
				s:ring(-13, 2, 100, 100, INK.near, 1, 2, 0.5)
			end
		end
		b:box(X_MIN, deck - 0.6, X_MAX - X_MIN, 2.6, INK.near)
		local lamps = b:box(180 - 160, deck - 1.8, 320, 1.2, INK.lamp, 0.95)
		b:stripes(lamps, 9, 0.12, 0)
		local glints = b:box(180 - 160, deck + 9, 320, 5, INK.lamp, 0.28)
		b:stripes(glints, 9, 0.1, 0)
		-- the Gate lies in the river too, either side of where it stands
		b:fade(180 - 76, bank + 3, 152, 12, gatePalette(k.kind).light, 0, { 0, 0.35, 0 })
		-- our bank: the path, the rail along the water
		road(b, ground, { rgb(0x1e2750), rgb(0x10173a), INK.front })
		b:box(X_MIN, ground - 5, X_MAX - X_MIN, 0.9, INK.front)
		local posts = b:box(X_MIN, ground - 5, X_MAX - X_MIN, 5, INK.front)
		b:stripes(posts, 9, 0.06, 0)
		return { gx = 180, base = 79, ground = ground, h = 60, people = { { -58, 10, 23 }, { 52, 8, 22 }, { 74, 13, 25 } } }
	end,
	front = function(b: any, k: any, A: any)
		-- a lamp on the path
		local lx = if k.take == 3 then 100 else 262
		streetLamp(b, lx, A.ground + 8, 34, if lx > 180 then -1 else 1)
	end,
}
-- ── what a state puts in front of the Gate ──────────────────────────────────

-- the Gate's light along the side of a figure that faces it
local function rimLight(b: any, x: number, foot: number, h: number, side: number, color: Color3)
	b:box(x + side * h * 0.15 - 0.45, foot - h * 0.76, 0.9, h * 0.44, color, 0.85)
end

-- a Gate just opened: people backing away from it, phones up
local function crowd(b: any, k: any, A: any)
	local R = k.R
	local pal = gatePalette(k.kind)
	local spots = A.people or { { -64, 12, 25 }, { -45, 7, 21 }, { 50, 9, 22 }, { 70, 14, 26 } }
	for i, s in spots do
		local x, foot, h = A.gx + s[1] + R.num(-3, 3), A.base + s[2], s[3]
		local side = if s[1] < 0 then 1 else -1
		person(b, x, foot, h, INK.front)
		rimLight(b, x, foot, h, side, pal.rim)
		if i % 2 == 1 then
			phoneUp(b, x, foot, h, INK.front, pal.horizon, side)
		end
	end
end

-- an Association van: the measurement team's, its light turning (9 instances)
local function van(b: any, x: number, foot: number, dir: number, light: Color3)
	local w, h = 34, 15
	b:round(x, foot - h - 2, w, h, rgb(0xcfd6e6), 1, 0.16)
	b:box(x, foot - h * 0.6, w, 2.4, rgb(0x2a57c8))
	local cab = if dir > 0 then x + w - 10.4 else x + 1.6
	b:box(cab, foot - h - 0.4, 8.8, 5.4, rgb(0x0a1124))
	b:disc(x + 7, foot - 2.6, 2.9, INK.front)
	b:disc(x + w - 7, foot - 2.6, 2.9, INK.front)
	tag(b:box(x + w * 0.5 - 2.5, foot - h - 3.9, 5, 2, light), "blink")
end

-- the raid assembling: the cordon, the Association's van, the team with their backs to us
local function raid(b: any, k: any, A: any)
	local R = k.R
	local pal = gatePalette(k.kind)
	local foot = A.base + 11
	van(b, A.gx - 104, A.base + 5, 1, pal.rim)
	-- the team: a tank with a shield, blades, a mage's staff, a healer's hood
	local team = { { -31, 23, "shield" }, { -15, 25, "blade" }, { 0, 23.5, "staff" }, { 16, 25.5, "blade" }, { 31, 22, "hood" } }
	for i, m in team do
		local x = A.gx + m[1] + R.num(-1.5, 1.5)
		local h = m[2]
		local f = foot + (i % 2) * 2.5
		person(b, x, f, h, INK.front, false, 0.36)
		if m[3] == "shield" then
			b:round(x - h * 0.46, f - h * 0.72, h * 0.34, h * 0.5, INK.front, 1, 0.3)
		elseif m[3] == "blade" then
			b:bar(x + 1, f - h * 0.62, h * 0.9, 1.1, if i == 2 then -58 else -122, INK.front)
		elseif m[3] == "staff" then
			b:box(x + h * 0.26, f - h * 1.2, 1, h * 1.2, INK.front)
			tag(b:disc(x + h * 0.26 + 0.5, f - h * 1.24, 1.7, pal.horizon), "pulse")
		else
			b:round(x - h * 0.18, f - h * 1.05, h * 0.36, h * 0.32, INK.front, 1, 0.5)
		end
	end
	-- the tape between us and them
	local tape = b:box(A.gx - 90, foot - 4, 180, 1.8, INK.tape, 0.95)
	b:stripes(tape, 9, 0.5, 0)
	for _, x in { A.gx - 90, A.gx + 90 } do
		b:box(x - 0.7, foot - 6, 1.4, 12, INK.front)
	end
end

-- a monster, cut out: a heavy one that walks upright, or a low one on four legs. Shapes and
-- lit eyes, nothing else.
local function monster(b: any, x: number, foot: number, h: number, kind: string, dir: number, eyes: Color3)
	if kind == "brute" then
		b:round(x - h * 0.3, foot - h * 0.9, h * 0.6, h * 0.9, INK.front, 1, 0.42)
		b:round(x + dir * h * 0.12 - h * 0.15, foot - h * 1.02, h * 0.3, h * 0.27, INK.front, 1, 0.4)
		b:box(x + dir * h * 0.3 - 1.4, foot - h * 0.7, 3, h * 0.56, INK.front)
		b:box(x + dir * h * 0.13, foot - h * 0.93, 1.5, 1.2, eyes)
		b:box(x + dir * h * 0.13 + dir * 2.4, foot - h * 0.93, 1.5, 1.2, eyes)
	else
		b:round(x - h * 0.8, foot - h * 0.74, h * 1.6, h * 0.56, INK.front, 1, 0.5)
		b:round(x + dir * h * 0.74 - h * 0.26, foot - h * 0.98, h * 0.52, h * 0.46, INK.front, 1, 0.4)
		b:box(x - h * 0.6, foot - h * 0.3, 1.7, h * 0.3, INK.front)
		b:box(x + h * 0.5, foot - h * 0.3, 1.7, h * 0.3, INK.front)
		b:box(x + dir * h * 0.84, foot - h * 0.82, 1.5, 1.2, eyes)
	end
end

-- a Dungeon Break: the Gate torn open, things loose in the street, sirens
local function breakOut(b: any, k: any, A: any)
	local R = k.R
	local eyes = rgb(0xff6a3d)
	-- the sirens' light on the walls: red one side, blue the other, turn about
	tag(b:fade(X_MIN, 14, A.gx - 34 - X_MIN, A.ground - 14, INK.siren, 0, { 0.05, 0.32, 0 }), "siren:0")
	tag(b:fade(A.gx + 34, 14, X_MAX - A.gx - 34, A.ground - 14, INK.sirenBlue, 0, { 0, 0.32, 0.05 }), "siren:1")
	-- smoke going up behind the roofs
	for _, sx in { A.gx - 78, A.gx + 104 } do
		for i = 0, 2 do
			tag(b:disc(sx + i * 4 + R.num(-2, 2), A.ground - 16 - i * 12, 7 + i * 3, rgb(0x1c1a34), 0.55 - i * 0.13), "drift")
		end
	end
	-- a patrol car, its bar lit
	local cx, cf = A.gx - 112, A.base + 6
	b:round(cx, cf - 9, 28, 7.4, rgb(0xe8ecf4), 1, 0.3)
	b:round(cx + 6.5, cf - 13.4, 14, 5.6, rgb(0x10182e), 1, 0.3)
	b:disc(cx + 6, cf - 2.2, 2.5, INK.front)
	b:disc(cx + 22, cf - 2.2, 2.5, INK.front)
	tag(b:box(cx + 9, cf - 15.2, 4.4, 1.9, INK.siren), "siren:0")
	tag(b:box(cx + 13.8, cf - 15.2, 4.4, 1.9, INK.sirenBlue), "siren:1")
	-- what came out
	monster(b, A.gx + 50 + R.num(-4, 4), A.base + 12, 30, "brute", 1, eyes)
	monster(b, A.gx - 46 + R.num(-4, 4), A.base + 10, 13, "hound", -1, eyes)
	monster(b, A.gx + 92 + R.num(-4, 4), A.base + 5, 9, "hound", 1, eyes)
end

local STATES = { open = crowd, raid = raid, ["break"] = breakOut }

local function gateScene(b: any, k: any, place: string?)
	local P = PLACES[place or k.place or "street"] or PLACES.street
	k.sky = if k.state == "break" then "alarm" else "night"
	k.quiet = k.state ~= "open"
	local A = P.back(b, k)
	local o = { kind = k.kind, rank = k.rank, torn = k.state == "break" }
	local h = (A.h or 60) * (0.85 + 0.05 * (k.rank or 3))
	A.gh = h
	gateWash(b, A.gx, A.base, h, o)
	gatePool(b, A.gx, A.base, h, o)
	drawGate(b, k.R, A.gx, A.base, h, o);
	(STATES[k.state] or crowd)(b, k, A)
	if P.front and k.state ~= "break" then
		P.front(b, k, A)
	end
end

for _, place in PLACE_ORDER do
	scene("gate_" .. place, {
		draw = function(b: any, k: any)
			gateScene(b, k, place)
		end,
	})
end
-- ══ OTHER SCENES ══════════════════════════════════════════════════════════
-- ══ DRAWING ═══════════════════════════════════════════════════════════════

HunterScenes.fallback = "gate_street"
HunterScenes.placeTypes = PLACE_ORDER
HunterScenes.scenes = ORDER

function HunterScenes.resolve(sceneId: string?, opts: any?): (string, any)
	local id = if sceneId and SCENES[sceneId] then sceneId else HunterScenes.fallback
	local o = opts or {}
	return id, { state = o.state or "open", rank = o.rank, kind = o.kind or "gate", place = o.place }
end

function HunterScenes.draw(parent: Instance, sceneId: string, seed: number?, opts: any?): Frame
	local id, params = HunterScenes.resolve(sceneId, opts)
	local def = SCENES[id]
	local R = newRandom(seed, id)
	local root = Instance.new("Frame")
	root.Name = "SceneArt"
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundColor3 = INK.skyTop
	root.BorderSizePixel = 0
	root.ClipsDescendants = true
	root:SetAttribute("Scene", id)
	root:SetAttribute("Art", "hunter")
	if parent:IsA("GuiObject") then
		root.ZIndex = (parent :: GuiObject).ZIndex
	end
	local stage = Instance.new("Frame")
	stage.Name = "Stage"
	stage.BackgroundTransparency = 1
	stage.BorderSizePixel = 0
	stage.AnchorPoint = Vector2.new(0.5, 0.5)
	stage.Position = UDim2.fromScale(0.5, 0.5)
	stage.SizeConstraint = Enum.SizeConstraint.RelativeYY
	stage.Size = UDim2.fromScale(W / H, 1)
	stage.Parent = root
	-- a seed picks one of a place's three takes, and whether it is seen in the mirror
	local take = R.int(1, 3)
	local b = newBrush(stage, W, H, R.chance(0.5))
	local k = { R = R, take = take, state = params.state, rank = params.rank, kind = params.kind, place = params.place, card = opts and opts.card }
	def.draw(b, k)
	finish(root, opts and opts.fade)
	root.Parent = parent
	return root
end

-- ── ambient motion ──────────────────────────────────────────────────────────
-- The "Anim" attribute on a part says how it moves:
--   swirl      a piece of a Gate's arm, carried round its spiral ("Swirl": the spiral's numbers)
--   inflow     a spark drawn into a Gate from its rim
--   shimmer    a piece of a Gate's rim, brightening as the light runs round it
--   pulse      a light breathing            twinkle    a star
--   flicker    a failing tube               blink      a warning light
--   siren:n    a patrol car's bar: n 0 and 1 take turns
--   drift      smoke, dust, a firefly       sway       something hanging
--   fall:s     rain or snow (s: how fast)   rise:s     embers, steam
--   scroll:s   a train, a car, a cloud: s widths of its box a second, wrapping
function HunterScenes.animate(frame: Frame): () -> ()
	local items = {}
	for _, d in frame:GetDescendants() do
		local anim = d:GetAttribute("Anim")
		if type(anim) == "string" and d:IsA("GuiObject") then
			local kind, arg = string.match(anim, "^(%a+):?(.*)$")
			local it = {
				inst = d,
				kind = kind or anim,
				arg = tonumber(arg) or 0,
				position = d.Position,
				rotation = d.Rotation,
				back = d.BackgroundTransparency,
				text = if d:IsA("TextLabel") then (d :: TextLabel).TextTransparency else nil,
				phase = #items * 1.73,
				p = nil :: { number }?,
			}
			local numbers = d:GetAttribute("Swirl")
			if type(numbers) == "string" then
				local p = {}
				for n in string.gmatch(numbers, "[^,]+") do
					table.insert(p, tonumber(n) or 0)
				end
				it.p = p
			end
			table.insert(items, it)
		end
	end
	local conn: RBXScriptConnection? = nil
	local function restore()
		for _, it in items do
			local inst = it.inst
			inst.Position = it.position
			inst.Rotation = it.rotation
			inst.BackgroundTransparency = it.back
			if it.text then
				(inst :: TextLabel).TextTransparency = it.text
			end
		end
	end
	local function stop()
		if conn then
			conn:Disconnect()
			conn = nil
			if frame.Parent then
				restore()
			end
		end
	end
	if #items == 0 then
		return stop
	end
	-- amount 0: as drawn; 1: gone
	local function fadeTo(it, amount: number)
		local inst = it.inst
		inst.BackgroundTransparency = it.back + (1 - it.back) * amount
		if it.text then
			(inst :: TextLabel).TextTransparency = it.text + (1 - it.text) * amount
		end
	end
	local clock, since = 0, 0
	conn = RunService.Heartbeat:Connect(function(dt: number)
		if not frame.Parent then
			stop()
			return
		end
		clock += dt
		since += dt
		if since < 1 / 30 then
			return
		end
		since = 0
		for _, it in items do
			local kind = it.kind
			local pos = it.position
			local p = it.p
			if kind == "swirl" and p then
				-- p: cx, cy, rx, ry, phase, rho, drho, twist, speed
				local a = p[5] + clock * p[9]
				local cos, sin = math.cos(a), math.sin(a)
				it.inst.Position = UDim2.fromScale((p[1] + p[3] * p[6] * cos) / W, (p[2] + p[4] * p[6] * sin) / H)
				it.inst.Rotation = math.deg(math.atan2(p[4] * (p[7] * sin + p[6] * p[8] * cos), p[3] * (p[7] * cos - p[6] * p[8] * sin)))
			elseif kind == "inflow" and p then
				-- p: cx, cy, rx, ry, angle, speed
				local u = (clock * p[6] + it.phase * 0.31) % 1
				local rho = 1.15 - 0.85 * u
				local a = p[5] + u * 1.7
				it.inst.Position = UDim2.fromScale((p[1] + p[3] * rho * math.cos(a)) / W, (p[2] + p[4] * rho * math.sin(a)) / H)
				fadeTo(it, 1 - math.sin(math.pi * u))
			elseif kind == "shimmer" then
				fadeTo(it, 0.55 * (0.5 + 0.5 * math.sin(clock * 3.2 + it.phase)))
			elseif kind == "pulse" then
				fadeTo(it, 0.3 * (0.5 + 0.5 * math.sin(clock * 1.9 + it.phase)))
			elseif kind == "twinkle" then
				fadeTo(it, 0.7 * (0.5 + 0.5 * math.sin(clock * 0.9 + it.phase * 3.1)))
			elseif kind == "flicker" then
				local n = math.noise(clock * 3.3 + it.phase, it.phase * 0.37)
				fadeTo(it, if n > 0.28 then 0.85 elseif n > 0.2 then 0.4 else 0)
			elseif kind == "blink" then
				fadeTo(it, if (clock + it.phase) % 1.6 < 0.8 then 0 else 1)
			elseif kind == "siren" then
				fadeTo(it, if math.floor(clock * 2.6) % 2 == it.arg then 0 else 0.9)
			elseif kind == "drift" then
				it.inst.Position = pos + UDim2.fromScale(math.sin(clock * 0.35 + it.phase) * 0.012, math.sin(clock * 0.5 + it.phase * 2) * 0.03)
			elseif kind == "sway" then
				it.inst.Rotation = it.rotation + math.sin(clock * 1.2 + it.phase) * 2.5
			elseif kind == "fall" then
				local speed = if it.arg > 0 then it.arg else 0.9
				local y = (pos.Y.Scale + clock * speed + it.phase * 0.1) % 1.2 - 0.1
				it.inst.Position = UDim2.fromScale(pos.X.Scale + math.sin(clock * 0.8 + it.phase) * 0.004, y)
			elseif kind == "rise" then
				local speed = if it.arg > 0 then it.arg else 0.2
				local u = (clock * speed + it.phase * 0.17) % 1
				it.inst.Position = UDim2.fromScale(pos.X.Scale + math.sin(clock * 0.9 + it.phase) * 0.006, pos.Y.Scale - u * 0.22)
				fadeTo(it, u)
			elseif kind == "scroll" then
				local x = (pos.X.Scale + clock * it.arg + 0.5) % 2 - 0.5
				it.inst.Position = UDim2.fromScale(x, pos.Y.Scale)
			end
		end
	end)
	return stop
end

return HunterScenes