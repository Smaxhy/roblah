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
	far = rgb(0x18224a), -- the far towers, in haze
	mid = rgb(0x0f1632),
	near = rgb(0x090d20),
	front = rgb(0x04060f), -- what stands closest: almost black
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
local Brush = {}
Brush.__index = Brush

local function newBrush(parent: Instance, uw: number, uh: number): any
	return setmetatable({ parent = parent, uw = uw, uh = uh, z = 0 }, Brush)
end

function Brush:make(class: string, x: number, y: number, w: number, h: number): any
	self.z += 1
	local f = Instance.new(class) :: any
	f.BorderSizePixel = 0
	f.ZIndex = self.z
	f.Position = UDim2.fromScale(x / self.uw, y / self.uh)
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

-- an oval, as near as two pills come to one (a corner radius can only make a pill)
function Brush:oval(cx: number, cy: number, rx: number, ry: number, color: Color3, alpha: number?)
	if rx > ry then
		self:round(cx - rx, cy - ry * 0.74, rx * 2, ry * 1.48, color, alpha, 0.5)
		self:round(cx - rx * 0.8, cy - ry, rx * 1.6, ry * 2, color, alpha, 0.5)
	else
		self:round(cx - rx * 0.74, cy - ry, rx * 1.48, ry * 2, color, alpha, 0.5)
		self:round(cx - rx, cy - ry * 0.8, rx * 2, ry * 1.6, color, alpha, 0.5)
	end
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

-- a straight line between two points: a turned bar (SAFE_MIN..SAFE_MAX only: see the rules above)
function Brush:line(x1: number, y1: number, x2: number, y2: number, thick: number, color: Color3, alpha: number?): Frame
	local dx, dy = x2 - x1, y2 - y1
	local len = math.sqrt(dx * dx + dy * dy)
	local f = self:make("Frame", (x1 + x2) / 2, (y1 + y2) / 2, len, thick)
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.BackgroundColor3 = color
	if alpha and alpha < 1 then
		f.BackgroundTransparency = 1 - alpha
	end
	f.Rotation = math.deg(math.atan2(dy, dx))
	return f
end

-- a bar of a length, turned about its middle
function Brush:bar(cx: number, cy: number, len: number, thick: number, deg: number, color: Color3, alpha: number?): Frame
	local f = self:make("Frame", cx, cy, len, thick)
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.BackgroundColor3 = color
	if alpha and alpha < 1 then
		f.BackgroundTransparency = 1 - alpha
	end
	if deg ~= 0 then
		f.Rotation = deg
	end
	return f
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
	g.Rotation = rot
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
function Brush:tri(x: number, y: number, w: number, h: number, at: string, color: Color3, alpha: number?): Frame
	local f = self:box(x, y, w, h, color, alpha)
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
		local m = math.min(n, 9)
		for i = 0, m - 1 do
			table.insert(keys, NumberSequenceKeypoint.new(i / m, 1))
			table.insert(keys, NumberSequenceKeypoint.new((i + 0.5) / m, 0))
		end
		table.insert(keys, NumberSequenceKeypoint.new(1, 1))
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
function Brush:glow(cx: number, cy: number, r: number, color: Color3, alpha: number?, tag: string?)
	local a = alpha or 0.5
	for _, k in { { 1, 0.28 }, { 0.62, 0.5 }, { 0.3, 1 } } do
		local d = self:disc(cx, cy, r * k[1], color, a * k[2])
		if tag then
			d:SetAttribute("Anim", tag)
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
	return newBrush(f, uw or w, uh or h), f
end

local function tag(f: Instance, anim: string): any
	f:SetAttribute("Anim", anim)
	return f
end

-- ── pieces of the city ──────────────────────────────────────────────────────

-- the sky: night over a lit city, and the glow along its bottom edge
local SKIES = {
	night = { rgb(0x040714), rgb(0x0a112c), rgb(0x1a2150), rgb(0x2c2a62) },
	deep = { rgb(0x03050f), rgb(0x070c22), rgb(0x0f1638), rgb(0x1a1f4c) },
	dusk = { rgb(0x0b1030), rgb(0x2a1f58), rgb(0x7a3a6c), rgb(0xe08a5a) },
	alarm = { rgb(0x06060f), rgb(0x160c24), rgb(0x3a1230), rgb(0x6a1a2c) },
}
local function sky(b: any, kind: string, horizon: number)
	local s = SKIES[kind] or SKIES.night
	b:wash(X_MIN, 0, X_MAX - X_MIN, horizon, { { 0, s[1] }, { 0.42, s[2] }, { 0.8, s[3] }, { 1, s[4] } }, 90)
end

local function stars(b: any, R: any, n: number, yMax: number)
	for i = 1, n do
		-- the middle of the picture gets its share whatever the screen
		local x = if i % 3 == 0 then R.num(X_MIN, X_MAX) else R.num(20, 340)
		local s = b:box(x, R.num(2, yMax), 0.9, 0.9, WHITE, R.num(0.25, 0.8))
		if i % 4 == 1 then
			tag(s, "twinkle")
		end
	end
end

-- the far towers: one row of plain blocks in haze, some stepped at the top
local function farSkyline(b: any, R: any, base: number, lo: number, hi: number, color: Color3, alpha: number?)
	local x = X_MIN - R.num(0, 10)
	while x < X_MAX do
		local w = R.num(15, 34)
		local h = R.num(lo, hi)
		b:box(x, base - h, w + 0.4, h, color, alpha)
		if R.chance(0.3) then
			-- a set-back top storey
			b:box(x + w * 0.2, base - h - R.num(2, 5), w * 0.55, 6, color, alpha)
		end
		x += w + (if R.chance(0.25) then R.num(2, 8) else 0)
	end
end

-- windows on a wall: lit columns cut into rows (5 instances whatever the count)
local function windows(b: any, x: number, y: number, w: number, h: number, cols: number, rows: number, wall: Color3, lit: Color3, alpha: number?)
	local f = b:box(x, y, w, h, lit, alpha or 0.85)
	b:stripes(f, cols, 0.55, 0)
	local m = b:box(x, y, w, h, wall)
	b:stripes(m, rows, 0.42, 90, 0)
end

-- an apartment block the way Seoul builds them: a tall slab, its stairwell lit top to bottom,
-- the water tank and the block's number on the roof
local function apartment(b: any, R: any, x: number, base: number, w: number, h: number, wall: Color3, detail: boolean?)
	local top = base - h
	b:box(x, top, w, h, wall)
	-- the lift room on the roof
	b:box(x + w * 0.36, top - 2.6, w * 0.28, 3, wall)
	if detail ~= false then
		local lit = if R.chance(0.7) then INK.warm else INK.cool
		local rows = math.clamp(math.floor(h / 5.2), 3, 9)
		local half = w * 0.5 - 2.4
		windows(b, x + 1.2, top + 2.4, half, h - 4.5, 3, rows, wall, lit, R.num(0.5, 0.8))
		windows(b, x + w * 0.5 + 1.2, top + 2.4, half, h - 4.5, 3, rows, wall, lit, R.num(0.35, 0.7))
		-- the stairwell: a strip of landings, every one lit
		local s = b:box(x + w * 0.5 - 0.9, top + 2, 1.8, h - 3, INK.cool, 0.9)
		b:stripes(s, rows, 0.5, 90, 0)
	end
end

-- an office tower: glass, a few floors still working
local function tower(b: any, R: any, x: number, base: number, w: number, h: number, wall: Color3)
	local top = base - h
	b:box(x, top, w, h, wall)
	local f = b:box(x + 1, top + 2, w - 2, h - 3, if R.chance(0.5) then INK.cool else INK.warm, R.num(0.22, 0.5))
	b:stripes(f, math.clamp(math.floor(h / 4), 4, 9), 0.4, 90, R.unit())
	if R.chance(0.5) then
		-- a mast and its warning light
		b:box(x + w * 0.5 - 0.4, top - 7, 0.9, 7, wall)
		tag(b:box(x + w * 0.5 - 0.7, top - 8, 1.5, 1.5, INK.siren), "blink")
	end
end

-- Namsan and the tower on it, far off
local function namsan(b: any, cx: number, base: number, color: Color3)
	b:round(cx - 62, base - 15, 124, 44, color, 1, 0.5)
	b:round(cx - 34, base - 20, 62, 30, color, 1, 0.5)
	-- the shaft, the pod two thirds up, the mast
	b:box(cx - 0.8, base - 38, 1.7, 22, color)
	b:round(cx - 3.2, base - 33.5, 6.4, 3.6, color, 1, 0.3)
	b:box(cx - 0.4, base - 47, 0.9, 10, color)
	b:box(cx - 2.6, base - 32.6, 5.2, 0.9, INK.cool, 0.9)
	tag(b:box(cx - 0.7, base - 48, 1.5, 1.5, INK.siren), "blink")
end

-- invented names for the signs (no real shop is called any of these)
local SIGN_WORDS = { "DAL", "NAMU", "BYEOL", "SOL", "NURI", "MARU", "GARAM", "BOM", "HAEDAL", "NOEUL", "ARA", "DAON" }
local SIGN_KINDS = { "MART", "NOODLE", "PC", "CAFE", "BBQ", "TEA", "HAIR", "BOOKS", "SING", "TOFU", "MANDU", "HOF", "24" }

-- a sign down a wall, lit from inside: letters one over the other
local function wallSign(b: any, R: any, x: number, y: number, w: number, h: number, color: Color3, word: string?): any
	local f = b:round(x, y, w, h, color:Lerp(BLACK, 0.72), 1, 0.2)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = 1
	s.Transparency = 0.15
	s.Parent = f
	b:text(x + w * 0.1, y + h * 0.05, w * 0.8, h * 0.9, word or R.pick(SIGN_KINDS), color:Lerp(WHITE, 0.35), 1, "title", true)
	return f
end

-- a street lamp: the post, the arm, the light it throws down
local function streetLamp(b: any, x: number, base: number, h: number, dir: number, color: Color3?)
	local c = color or INK.lamp
	b:box(x - 0.5, base - h, 1.1, h, INK.front)
	b:box(if dir > 0 then x else x - 7, base - h, 7.5, 1, INK.front)
	local lx = x + dir * 7
	b:round(lx - 1.8, base - h + 0.6, 3.6, 1.6, c, 1, 0.5)
	b:glow(lx, base - h + 1.6, 7, c, 0.2)
	-- the cone of light under it
	b:fade(lx - 9, base - h + 2, 18, h - 2, c, 90, { 0.16, 0 })
end

-- a person, standing: a head and a body, cut out against the light
local function person(b: any, x: number, foot: number, h: number, color: Color3, phone: Color3?, w: number?)
	local bw = (w or 0.3) * h
	b:round(x - bw / 2, foot - h * 0.8, bw, h * 0.8, color, 1, 0.34)
	b:disc(x, foot - h * 0.9, h * 0.12, color)
	if phone then
		-- an arm up, and the screen in the hand
		b:box(x + bw * 0.3, foot - h * 0.98, 0.9, h * 0.34, color)
		b:box(x + bw * 0.3 - 0.5, foot - h * 1.06, 1.9, 1.3, phone)
	end
end

-- ── the Gate ────────────────────────────────────────────────────────────────
-- The whirlpool client/GateVfx.luau builds in 3D, flat: a halo behind, a ragged rim of light,
-- spiral arms winding into a dark eye with a bright ring round it, sparks drawn in. `torn` is a
-- Gate that has broken: the rim split and thrown wide, cracks in the air round it, the eye a
-- hole. rank (1-6) is the reading: its color hugs the rim, and a stronger Gate stands taller.
local function gatePalette(kind: string?)
	return GATE[kind or "gate"] or GATE.gate
end

local function drawGate(b: any, R: any, cx: number, base: number, h: number, o: any)
	local pal = gatePalette(o.kind)
	local ry = h / 2
	local rx = ry * 0.6
	local cy = base - ry - h * 0.05
	local torn = o.torn == true
	local reading = if o.kind == "red" then pal.rim elseif o.rank then Theme.rankColors[o.rank] or pal.rim else pal.rim
	local g, holder = b:sub(0, 0, W, H, W, H, false, "Gate")
	holder:SetAttribute("Kind", o.kind or "gate")
	holder:SetAttribute("Rank", o.rank or 0)
	if torn then
		rx *= 1.16
	end
	-- the halo: its own light on the air, and the reading's color close round it
	tag(g:round(cx - rx * 2.5, cy - ry * 1.5, rx * 5, ry * 3, pal.halo, 0.1, 0.5), "pulse")
	tag(g:round(cx - rx * 1.75, cy - ry * 1.26, rx * 3.5, ry * 2.52, pal.halo, 0.14, 0.5), "pulse")
	g:round(cx - rx * 1.34, cy - ry * 1.13, rx * 2.68, ry * 2.26, reading, 0.34, 0.5)
	-- the basin the arms turn on
	g:oval(cx, cy, rx * 0.98, ry * 0.98, pal.eye:Lerp(pal.armOuter, 0.26), 1)
	-- the arms: outer ones slow, inner ones fast, every piece a streak along its spiral
	local function arms(count: number, pieces: number, r0: number, r1: number, twist: number, speed: number, thick: number)
		for a = 0, count - 1 do
			local start = a / count * math.pi * 2 + R.num(0, 0.4)
			for i = 0, pieces - 1 do
				local u = i / math.max(1, pieces - 1)
				local rho = r0 + (r1 - r0) * u
				local phase = start + u * twist
				local drho = (r1 - r0)
				-- where it is and which way the spiral runs there
				local px, py = cx + rx * rho * math.cos(phase), cy + ry * rho * math.sin(phase)
				local tx = rx * (drho * math.cos(phase) - rho * twist * math.sin(phase))
				local ty = ry * (drho * math.sin(phase) + rho * twist * math.cos(phase))
				local len = math.sqrt(tx * tx + ty * ty) / math.max(1, pieces - 1) * 1.25
				local f = g:bar(px, py, math.max(1.6, len), math.max(0.9, thick * (1 - u * 0.45)), math.deg(math.atan2(ty, tx)), pal.armOuter:Lerp(pal.armInner, u), 0.55 + u * 0.4)
				f:SetAttribute("Anim", "swirl")
				f:SetAttribute("Swirl", string.format("%.3f,%.3f,%.3f,%.3f,%.4f,%.4f,%.4f,%.3f,%.3f", cx, cy, rx, ry, phase, rho, drho, twist, speed))
			end
		end
	end
	arms(3, 4, 0.88, 0.42, 2.5, 0.5, h * 0.05)
	arms(2, 3, 0.56, 0.24, 2.2, 1.2, h * 0.04)
	-- the rim: a ragged ring of light, each piece a little different
	local rimN = 16
	for i = 0, rimN - 1 do
		local skip = torn and (i == 3 or i == 4 or i == 11)
		if not skip then
			local a = (i + R.num(-0.2, 0.2)) / rimN * math.pi * 2
			local out = if torn then R.num(0.98, 1.2) else R.num(0.97, 1.04)
			local px, py = cx + rx * out * math.cos(a), cy + ry * out * math.sin(a)
			local tx, ty = -rx * math.sin(a), ry * math.cos(a)
			local len = math.sqrt(tx * tx + ty * ty) * (math.pi * 2 / rimN) * 1.3
			local f = g:bar(px, py, len, h * (if torn then R.num(0.045, 0.09) else R.num(0.04, 0.062)), math.deg(math.atan2(ty, tx)) + (if torn then R.num(-16, 16) else 0), pal.rim:Lerp(WHITE, R.num(0.1, 0.5)), 1)
			tag(f, "shimmer")
		end
	end
	-- the eye, and the bright ring just round it
	local eye = g:round(cx - rx * 0.3, cy - ry * 0.3, rx * 0.6, ry * 0.6, pal.eye, 1, 0.5)
	if torn then
		eye.Size = UDim2.fromScale(rx * 1.0 / W, ry * 0.94 / H)
		eye.Position = UDim2.fromScale((cx - rx * 0.5) / W, (cy - ry * 0.47) / H)
	end
	local s = Instance.new("UIStroke")
	s.Color = pal.horizon
	s.Thickness = if torn then 1 else 1.5
	s.Transparency = if torn then 0.5 else 0.1
	s.Parent = eye
	-- sparks drawn in from the rim
	for i = 1, 4 do
		local a = R.num(0, math.pi * 2)
		local f = g:box(cx + rx * 1.12 * math.cos(a), cy + ry * 1.12 * math.sin(a), 1.2, 1.2, pal.horizon, 0.9)
		f:SetAttribute("Anim", "inflow")
		f:SetAttribute("Swirl", string.format("%.3f,%.3f,%.3f,%.3f,%.4f,%.3f", cx, cy, rx, ry, a, 0.3 + i * 0.07))
	end
	if torn then
		-- cracks in the air where it tore: each a bent streak leading away from the rim
		for i = 1, 6 do
			local a = (i + R.num(-0.3, 0.3)) / 6 * math.pi * 2
			local x0, y0 = cx + rx * 1.12 * math.cos(a), cy + ry * 1.08 * math.sin(a)
			local l1 = R.num(4, 8)
			local a1 = a + R.num(-0.5, 0.5)
			local x1, y1 = x0 + l1 * math.cos(a1), y0 + l1 * math.sin(a1) * 0.8
			local a2 = a + R.num(-0.7, 0.7)
			local l2 = R.num(3, 7)
			local x2, y2 = x1 + l2 * math.cos(a2), y1 + l2 * math.sin(a2) * 0.8
			tag(g:line(x0, y0, x1, y1, 1.2, pal.horizon, 0.95), "flicker")
			tag(g:line(x1, y1, x2, y2, 0.9, pal.rim, 0.8), "flicker")
		end
	end
	return { cx = cx, cy = cy, rx = rx, ry = ry, pal = pal, reading = reading }
end

-- the Gate's light on what stands round it: a wash over the walls behind it (drawn before the
-- Gate), then a pool on the ground and its long reflection toward us (drawn after)
local function gateWash(b: any, cx: number, base: number, h: number, o: any)
	local pal = gatePalette(o.kind)
	b:fade(cx - h * 1.9, base - h * 1.25, h * 3.8, h * 1.3, pal.light, 0, { 0, 0.2, 0 })
end
local function gatePool(b: any, cx: number, base: number, h: number, o: any, ground: number?)
	local pal = gatePalette(o.kind)
	local floor = ground or (H - base)
	local pool = b:round(cx - h * 1.25, base - 2.2, h * 2.5, 6.4, pal.light, 0.4, 0.5)
	b:grad(pool, 0, nil, { 0, 1, 0 })
	b:fade(cx - h * 0.24, base + 0.5, h * 0.48, floor, pal.horizon, 90, { 0.4, 0 })
	b:fade(cx - h * 0.9, base, h * 1.8, floor, pal.light, 90, { 0.22, 0 })
end

-- ── the finishing layers every banner gets: the edges fall away, the bottom fades into the card ──
local function finish(root: Frame, fade: Color3?)
	local b = newBrush(root, 100, 100)
	b.z = 500
	local v = b:fade(0, 0, 100, 100, BLACK, 0, { { 0, 0.62 }, { 0.16, 0 }, { 0.84, 0 }, { 1, 0.62 } })
	v.Name = "Vignette"
	local top = b:fade(0, 0, 100, 30, BLACK, 90, { 0.34, 0 })
	top.Name = "Vignette"
	local f = b:fade(0, 58, 100, 42, fade or Theme.colors.paper, 90, { { 0, 0 }, { 0.55, 0.42 }, { 1, 1 } })
	f.Name = "Fade"
end

-- ══ THE SCENES ═════════════════════════════════════════════════════════════
-- Each scene is { draw = function(b, k) } on the stage's brush. k: { R (the seed's random
-- numbers), take (1-3: which take of the place), state, rank, kind, place, card }.

local SCENES: { [string]: any } = {}
local ORDER: { string } = {}
local function scene(id: string, def: any)
	def.id = id
	SCENES[id] = def
	table.insert(ORDER, id)
end

-- ── Gate places: where the world's own incidents put a Gate ────────────────────
-- A place is { back = function(b, k) -> anchors, front = function(b, k, anchors)? }. back draws
-- the place and says where the Gate stands: { gx, base (the ground under it), people = { { x, foot,
-- h } ... } }. The Gate, what the state adds (a crowd, a raid team, a break) and front (what
-- stands closer than the Gate) are drawn over it by gateScene.
local PLACES: { [string]: any } = {}
local PLACE_ORDER = { "street", "plaza", "station", "parking", "construction", "park", "riverside", "industrial", "residential", "forest", "mountain", "farmland", "coast" }

-- a street: shops under apartment blocks, signs down the walls, cables, the crossing
PLACES.street = {
	back = function(b: any, k: any)
		local R = k.R
		local ground = 76
		sky(b, if k.state == "break" then "alarm" else "night", 64)
		stars(b, R, 9, 30)
		farSkyline(b, R, 66, 16, 34, INK.far, 1)
		if k.take ~= 2 then
			namsan(b, if k.take == 1 then 92 else 276, 58, INK.far:Lerp(INK.mid, 0.35))
		end
		-- the blocks behind the street
		local x = X_MIN
		while x < X_MAX do
			local w = R.num(26, 40)
			local gap = math.abs(x + w / 2 - 180) < 30
			if not gap then
				if R.chance(if k.take == 2 then 0.25 else 0.7) then
					apartment(b, R, x, 70, w, R.num(34, 52), INK.mid, x > -60 and x < 400)
				else
					tower(b, R, x, 70, w * 0.8, R.num(44, 66), INK.mid)
				end
			end
			x += w + R.num(3, 9)
		end
		-- haze between the blocks and the street
		b:fade(X_MIN, 46, X_MAX - X_MIN, 26, INK.skyLow, 90, { 0, 0.5 })
		-- the street's own row: low shops, lit at the pavement, signs down their walls
		x = X_MIN
		local n = 0
		while x < X_MAX do
			local w = R.num(22, 34)
			local h = R.num(14, 24)
			local near = math.abs(x + w / 2 - 180) < 36
			if not near then
				n += 1
				b:box(x, ground - h, w + 0.5, h, INK.near)
				-- the shop front: light through the glass, onto the pavement
				local c = R.pick({ INK.warm, INK.warm, INK.cool, NEON[3] })
				b:fade(x + 1.5, ground - 6.5, w - 3, 6.5, c, 90, { 0.75, 0.35 })
				b:box(x + 1.5, ground - 7.6, w - 3, 1.2, R.pick(NEON), 0.9)
				if x > -80 and x < 420 and R.chance(0.8) then
					local sw = R.num(4.6, 5.6)
					local sh = R.num(13, 19)
					local sign = wallSign(b, R, x + R.num(1, w - sw - 1), ground - h - sh * 0.35, sw, sh, NEON[(n % #NEON) + 1])
					if n % 4 == 0 then
						tag(sign, "flicker")
					end
				end
			end
			x += w
		end
		-- the road, wet, and the crossing painted on it
		b:wash(X_MIN, ground, X_MAX - X_MIN, H - ground, { INK.roadLit, INK.road, INK.front }, 90)
		local cross = b:box(180 - 46, ground + 9, 92, 7, WHITE, 0.2)
		b:stripes(cross, 9, 0.5, 0)
		return { gx = 180, base = ground + 4, ground = ground, h = 50 }
	end,
	front = function(b: any, k: any, A: any)
		-- poles and the cables strung between them
		for _, x in { 62, 298 } do
			b:box(x - 0.6, 30, 1.3, A.ground - 30, INK.front)
			b:box(x - 5, 34, 10, 1, INK.front)
		end
		b:line(62, 34.5, 180, 38, 0.8, INK.front, 0.9)
		b:line(180, 38, 298, 34.5, 0.8, INK.front, 0.9)
		b:line(62, 37, 180, 41.5, 0.8, INK.front, 0.8)
		b:line(180, 41.5, 298, 37, 0.8, INK.front, 0.8)
		b:box(X_MIN, 34.2, 62 - X_MIN, 0.8, INK.front, 0.9)
		b:box(298, 34.2, X_MAX - 298, 0.8, INK.front, 0.9)
	end,
}

-- what a state adds in front of a Gate
local function crowd(b: any, k: any, A: any)
	local R = k.R
	local pal = gatePalette(k.kind)
	local spots = { { -64, 0 }, { -48, 6 }, { 52, 3 }, { 70, 8 }, { -84, 9 } }
	for i, s in spots do
		local x, foot = A.gx + s[1] + R.num(-4, 4), A.base + 6 + s[2]
		local h = 15 + s[2] * 0.5
		person(b, x, foot, h, INK.front, if i % 2 == 1 then pal.horizon else nil)
		-- the Gate's light along the side that faces it
		b:box(x + (if s[1] < 0 then h * 0.13 else -h * 0.15), foot - h * 0.76, 0.8, h * 0.5, pal.rim, 0.75)
	end
end

local function gateScene(b: any, k: any, place: string)
	local P = PLACES[place] or PLACES.street
	local A = P.back(b, k)
	local o = { kind = k.kind, rank = k.rank, torn = k.state == "break" }
	local h = (A.h or 48) * (0.86 + 0.045 * (k.rank or 3))
	gateWash(b, A.gx, A.base, h, o)
	gatePool(b, A.gx, A.base, h, o, H - A.base)
	drawGate(b, k.R, A.gx, A.base, h, o)
	crowd(b, k, A)
	if P.front then
		P.front(b, k, A)
	end
end

for _, place in PLACE_ORDER do
	scene("gate_" .. place, {
		gate = true,
		draw = function(b: any, k: any)
			gateScene(b, k, place)
		end,
	})
end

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
	local b = newBrush(stage, W, H)
	local k = { R = R, take = R.int(1, 3), state = params.state, rank = params.rank, kind = params.kind, place = params.place, card = opts and opts.card }
	def.draw(b, k)
	finish(root, opts and opts.fade)
	root.Parent = parent
	return root
end

function HunterScenes.animate(frame: Frame): () -> ()
	local _ = RunService
	return function() end
end

return HunterScenes
