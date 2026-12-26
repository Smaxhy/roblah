--[[
	A GUILD'S LOGO (BitLeveling, shared): a shield, a pattern on it, an emblem and two colours, all
	from presets, drawn from plain frames (no pictures). The same drawing goes on a window, on a
	banner in the street and over a member's head.

		logo   { shape = "shield", pattern = "bend", emblem = "crown", c1 = "gold", c2 = "wine" }
		       five ids of the lists below, nothing else. That is what a save holds and what goes
		       to other servers. An attribute can't hold a table: there it is L.text(logo),
		       "shield.bend.crown.gold.wine". Whatever takes a logo here takes either.

		L.ok(logo)        -> boolean  a table of five allowed presets, two different colours, and
		                              nothing more in it. Ask it about every logo that comes from a
		                              client, a save or another server.
		L.read(any)       -> logo | nil    a clean copy (from the table or the text), or nil
		L.text(logo)      -> text | nil
		L.same(a, b)      -> boolean
		L.default(seed)   -> logo     a fitting one for a guild that never picked (same seed, same logo)
		L.random(rng?)    -> logo
		L.name(seed)      -> a plain name for a guild that has none
		L.draw(parent, logo, { size?, z?, position?, anchor?, order?, bare?, under? }) -> Frame
		                              always square, at any size (no size: it fills its parent).
		                              Anything that isn't sound draws a plain grey shield.
		L.on(part, face, logo, reach?) -> SurfaceGui    on a part of the world
		L.color(logo)     -> Color3   its first colour
		L.cloth(logo)     -> Color3   the colour of its cloth (flags, runners, cushions): the first, or the
		                              second for a logo on Night, so nobody's hall is hung in black
]]

local L = {}

local function C(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

L.SHAPES = {
	{ id = "shield", name = "Shield" },
	{ id = "round", name = "Coin" },
	{ id = "diamond", name = "Diamond" },
	{ id = "hex", name = "Hexagon" },
	{ id = "banner", name = "Banner" },
	{ id = "tower", name = "Keep" },
}
L.PATTERNS = {
	{ id = "plain", name = "Plain" },
	{ id = "band", name = "Band" },
	{ id = "pale", name = "Stripe" },
	{ id = "cross", name = "Cross" },
	{ id = "bend", name = "Slash" },
	{ id = "saltire", name = "Crossed" },
	{ id = "twin", name = "Two stripes" },
	{ id = "ring", name = "Ring" },
}
L.COLORS = {
	{ id = "ember", name = "Ember", c = C(240, 118, 62) },
	{ id = "crimson", name = "Crimson", c = C(204, 52, 64) },
	{ id = "rose", name = "Rose", c = C(232, 122, 158) },
	{ id = "violet", name = "Violet", c = C(150, 100, 220) },
	{ id = "indigo", name = "Indigo", c = C(82, 92, 196) },
	{ id = "azure", name = "Azure", c = C(76, 158, 232) },
	{ id = "tide", name = "Tide", c = C(54, 184, 190) },
	{ id = "jade", name = "Jade", c = C(52, 172, 120) },
	{ id = "moss", name = "Moss", c = C(120, 146, 66) },
	{ id = "gold", name = "Gold", c = C(234, 186, 74) },
	{ id = "bronze", name = "Bronze", c = C(168, 112, 66) },
	{ id = "bone", name = "Bone", c = C(236, 228, 210) },
	{ id = "silver", name = "Silver", c = C(176, 186, 200) },
	{ id = "steel", name = "Steel", c = C(96, 110, 132) },
	{ id = "wine", name = "Wine", c = C(92, 30, 52) },
	{ id = "night", name = "Night", c = C(28, 34, 50) },
}

-- the emblems, on a square of 24. { x, y, wide, high, turned, round (0..1: 1 is a circle or a
-- capsule), field (true: cut out, in the shield's own colour) }
-- (a thing off the middle has its twin on the other side, drawn right after it)
local function mirror(ops: { any }): { any }
	local out = {}
	for _, o in ops do
		table.insert(out, o)
		if o[1] ~= 12 then
			table.insert(out, { 24 - o[1], o[2], o[3], o[4], -(o[5] or 0), o[6], o[7] })
		end
	end
	return out
end
local function rays(n: number, op: any, ...: any): { any }
	local out = {}
	for i = 0, n - 1 do
		table.insert(out, { 12, 12, op[1], op[2], i * op[3], op[4] })
	end
	for _, more in { ... } do
		table.insert(out, more)
	end
	return out
end
L.EMBLEMS = {
	{ id = "sword", name = "Sword", ops = { { 12, 9.6, 3, 12.4 }, { 12, 3.6, 2.12, 2.12, 45 }, { 12, 16.2, 10, 2.2, 0, 1 }, { 12, 19, 2, 4 }, { 12, 21.6, 3.2, 3.2, 0, 1 } } },
	{ id = "blades", name = "Crossed blades", ops = mirror({ { 13.2, 10.8, 2.6, 18, 45 }, { 7.6, 16.4, 7.4, 2.2, 45, 1 }, { 5, 19, 3, 3, 0, 1 } }) },
	{ id = "trident", name = "Trident", ops = mirror({ { 12, 14, 2.4, 17 }, { 12, 10.4, 12.4, 2.4, 0, 1 }, { 12, 4.6, 3.6, 3.6, 45 }, { 6.8, 7, 2.4, 7 }, { 6.8, 3.8, 1.7, 1.7, 45 } }) },
	{ id = "axe", name = "War axe", ops = mirror({ { 7.4, 8.4, 9.4, 9.4, 0, 1 }, { 12, 13, 2.6, 20 }, { 9.4, 2.4, 5.4, 5.4, 0, 1, true }, { 9.4, 14.4, 5.4, 5.4, 0, 1, true }, { 12, 13, 2.6, 20 } }) },
	{ id = "bow", name = "Bow", ops = { { 10.6, 12, 19, 19, 0, 1 }, { 7.4, 12, 18.4, 18.4, 0, 1, true }, { 11, 12, 17, 1.8 }, { 19.6, 12, 4, 4, 45 }, { 4.2, 10.6, 4, 1.4, 35 }, { 4.2, 13.4, 4, 1.4, -35 } } },
	{ id = "keep", name = "Keep", ops = mirror({ { 12, 15, 13, 12 }, { 12, 6.6, 3.4, 5.6 }, { 6.9, 6.6, 3, 5.6 }, { 12, 18.4, 4, 5.4, 0, 0, true }, { 12, 15.8, 4, 4, 0, 1, true } }) },
	{ id = "crown", name = "Crown", ops = mirror({ { 12, 18.6, 16, 3 }, { 12, 14.4, 14, 5 }, { 12, 10.6, 6.6, 6.6, 45 }, { 6.4, 11.8, 5, 5, 45 }, { 12, 5, 3, 3, 0, 1 }, { 4.4, 7.6, 2.6, 2.6, 0, 1 } }) },
	{ id = "star", name = "Star", ops = { { 12, 12, 12.6, 12.6 }, { 12, 12, 12.6, 12.6, 45 }, { 12, 12, 5.4, 5.4, 45, 0, true } } },
	{ id = "sun", name = "Sun", ops = rays(4, { 2.2, 21, 45, 1 }, { 12, 12, 13.4, 13.4, 0, 1, true }, { 12, 12, 10.6, 10.6, 0, 1 }) },
	{ id = "moon", name = "Moon", ops = { { 11.4, 12, 18, 18, 0, 1 }, { 15.4, 9.8, 14.6, 14.6, 0, 1, true }, { 16.6, 9.6, 3.2, 3.2, 45 } } },
	{ id = "flame", name = "Flame", ops = { { 12, 15.6, 12.8, 12.2, 0, 1 }, { 13.6, 8.6, 5.6, 13, 14, 1 }, { 8.4, 11.6, 4.6, 9, -12, 1 }, { 12, 17.6, 5.6, 6, 0, 1, true }, { 12.7, 14.4, 2.6, 5, 14, 1, true } } },
	{ id = "drop", name = "Drop", ops = { { 12, 15.2, 12, 12, 0, 1 }, { 12, 11, 8.5, 8.5, 45 }, { 12, 6, 3.2, 3.2, 45 }, { 9.4, 16.2, 2.2, 4.6, 20, 1, true } } },
	{ id = "bolt", name = "Lightning", ops = { { 13.4, 7, 4, 10.6, 28 }, { 10.6, 17, 4, 10.6, 28 }, { 12, 12, 11, 3.4, 12 } } },
	{ id = "frost", name = "Snowflake", ops = rays(3, { 2.2, 21, 60, 1 }, { 12, 12, 7.4, 7.4, 45 }, { 12, 12, 3, 3, 45, 0, true }) },
	{ id = "peaks", name = "Peaks", ops = mirror({ { 8, 9.6, 3.4, 12.4, 45 }, { 12, 5.7, 3.4, 3.4, 45 }, { 8, 16.6, 3.4, 12.4, 45 }, { 12, 12.7, 3.4, 3.4, 45 } }) },
	{ id = "feather", name = "Feather", ops = { { 12.6, 10.6, 10, 18, 35, 1 }, { 11.4, 12.4, 1.5, 13, 35, 1, true }, { 6.8, 19, 1.8, 5.4, 35, 1 } } },
	{ id = "flower", name = "Flower", ops = { { 12, 6.4, 7, 7, 0, 1 }, { 6.7, 10.3, 7, 7, 0, 1 }, { 17.3, 10.3, 7, 7, 0, 1 }, { 8.7, 16.5, 7, 7, 0, 1 }, { 15.3, 16.5, 7, 7, 0, 1 }, { 12, 12, 5, 5, 0, 1, true }, { 12, 12, 2.6, 2.6, 0, 1 } } },
	{ id = "skull", name = "Skull", ops = mirror({ { 12, 10, 15.4, 14.4, 0, 1 }, { 12, 17.4, 8.6, 6, 0, 0.3 }, { 8.7, 10.6, 4.2, 4.6, 0, 1, true }, { 12, 14.4, 1.8, 1.8, 45, 0, true }, { 10.6, 19, 1, 3.4, 0, 0, true } }) },
	{ id = "wolf", name = "Wolf", ops = mirror({ { 6.6, 6.4, 6, 6, 45 }, { 12, 11.4, 14, 10, 0, 0.4 }, { 12, 15.6, 8, 8, 45 }, { 8.6, 11.4, 4, 1.7, 22, 0, true }, { 12, 18.8, 2.4, 2.4, 45, 0, true } }) },
	{ id = "paw", name = "Paw", ops = mirror({ { 12, 16, 10.4, 8.6, 0, 1 }, { 9.2, 6.6, 4.4, 5.8, -8, 1 }, { 4.6, 11.4, 4, 5.2, -24, 1 } }) },
	{ id = "wings", name = "Wings", ops = mirror({ { 6.8, 8, 11, 3, 24, 1 }, { 7.4, 11.8, 9.4, 3, 24, 1 }, { 8.4, 15.4, 7, 3, 24, 1 }, { 12, 12.6, 4.6, 4.6, 45 }, { 12, 17, 2, 5, 0, 1 } }) },
	{ id = "eye", name = "Eye", ops = { { 12, 12, 13.6, 13.6, 45, 0.12 }, { 12, 12, 10.4, 10.4, 0, 1, true }, { 12, 12, 7, 7, 0, 1 }, { 12, 12, 2.2, 6, 0, 1, true } } },
	{ id = "gate", name = "Gate", ops = { { 12, 10, 16, 16, 0, 1 }, { 12, 15.4, 16, 11 }, { 12, 10.4, 10, 10, 0, 1, true }, { 12, 15.8, 10, 10.4, 0, 0, true }, { 12, 13.4, 5, 5, 45 } } },
	{ id = "crystal", name = "Crystal", ops = { { 12, 12, 10, 9 }, { 12, 7.5, 7.07, 7.07, 45 }, { 12, 16.5, 7.07, 7.07, 45 }, { 10, 12, 1.2, 11, 0, 0, true }, { 14.4, 9.6, 1.2, 5, 0, 0, true } } },
}

local KEYS = { shape = L.SHAPES, pattern = L.PATTERNS, emblem = L.EMBLEMS, c1 = L.COLORS, c2 = L.COLORS }
local FIND: { [string]: { [string]: number } } = {}
for key, list in KEYS do
	FIND[key] = {}
	for i, x in list :: { any } do
		FIND[key][x.id] = i
	end
end
function L.ok(logo: any): boolean
	if type(logo) ~= "table" then
		return false
	end
	for key in KEYS do
		local id = rawget(logo, key)
		if type(id) ~= "string" or not FIND[key][id] then
			return false
		end
	end
	for key in logo do
		if KEYS[key] == nil then
			return false
		end
	end
	return logo.c1 ~= logo.c2
end
function L.read(any: any): any?
	local logo = any
	if type(any) == "string" then
		if #any > 80 then
			return nil
		end
		local a, b, c, d, e = string.match(any, "^(%l+)%.(%l+)%.(%l+)%.(%l+)%.(%l+)$")
		logo = { shape = a, pattern = b, emblem = c, c1 = d, c2 = e }
	end
	if not L.ok(logo) then
		return nil
	end
	return { shape = logo.shape, pattern = logo.pattern, emblem = logo.emblem, c1 = logo.c1, c2 = logo.c2 }
end
function L.text(any: any): string?
	local g = L.read(any)
	return if g then table.concat({ g.shape, g.pattern, g.emblem, g.c1, g.c2 }, ".") else nil
end
function L.same(a: any, b: any): boolean
	return L.text(a) == L.text(b)
end

local function light(c: Color3): number
	return c.R * 0.3 + c.G * 0.59 + c.B * 0.11
end
-- (two colours far enough apart to read from across a street)
local function far(c1: number, c2: number): boolean
	return math.abs(light(L.COLORS[c1].c) - light(L.COLORS[c2].c)) > 0.24
end
local function make(pick: (number) -> number): any
	local g = { shape = pick(#L.SHAPES), pattern = pick(#L.PATTERNS), emblem = pick(#L.EMBLEMS), c1 = pick(#L.COLORS), c2 = 16 }
	-- (the field: the next colour round the list that stands apart from the first)
	local at = pick(#L.COLORS)
	for i = 0, #L.COLORS - 1 do
		local c = (at + i - 1) % #L.COLORS + 1
		if c ~= g.c1 and far(g.c1, c) then
			g.c2 = c
			break
		end
	end
	return { shape = L.SHAPES[g.shape].id, pattern = L.PATTERNS[g.pattern].id, emblem = L.EMBLEMS[g.emblem].id, c1 = L.COLORS[g.c1].id, c2 = L.COLORS[g.c2].id }
end
function L.random(rng: any?): any
	local r = rng or Random.new()
	return make(function(n: number): number
		return r:NextInteger(1, n)
	end)
end
local function counter(seed: number): (number) -> number
	local s = math.floor(math.abs(seed)) % 2147483646 + 1
	return function(n: number): number
		s = s * 48271 % 2147483647
		return s % n + 1
	end
end
function L.default(seed: number?): any
	return make(counter(tonumber(seed) or 1))
end
local FIRST = { "Amber", "Iron", "Silver", "Ashen", "Jade", "Crimson", "Quiet", "Northern", "Golden", "Stone", "Winter", "Bright" }
local SECOND = { "Falcons", "Lanterns", "Wolves", "Shields", "Anchors", "Embers", "Ravens", "Oaks", "Tigers", "Bells", "Harbor", "Vanguard" }
function L.name(seed: number?): string
	local pick = counter((tonumber(seed) or 1) + 7)
	return FIRST[pick(#FIRST)] .. " " .. SECOND[pick(#SECOND)]
end
local PLAIN = { shape = "shield", pattern = "plain", emblem = "star", c1 = "silver", c2 = "steel" }
function L.color(logo: any): Color3
	local g = L.read(logo) or PLAIN
	return L.COLORS[FIND.c1[g.c1]].c
end
function L.cloth(logo: any): Color3
	local g = L.read(logo) or PLAIN
	return L.COLORS[FIND.c1[if g.c1 == "night" then g.c2 else g.c1]].c
end

-- how far a pattern's bars may reach from the middle, so none sticks out of its shield
local REACH = {
	shield = { h = 0.33, v = 0.34, d = 0.27, y = -0.03 }, round = { h = 0.37, v = 0.37, d = 0.37, y = 0 },
	diamond = { h = 0.33, v = 0.33, d = 0.25, y = 0 }, hex = { h = 0.35, v = 0.3, d = 0.31, y = 0 },
	banner = { h = 0.25, v = 0.34, d = 0.25, y = -0.03 }, tower = { h = 0.25, v = 0.29, d = 0.26, y = 0.07 },
}
-- the emblem's size on each shield
local MARK = { shield = 0.54, round = 0.6, diamond = 0.5, hex = 0.56, banner = 0.48, tower = 0.46 }

function L.draw(parent: Instance?, logo: any, o: any?): Frame
	local opts = o or {}
	local g = L.read(logo) or PLAIN
	local z = opts.z or 1
	local px = opts.size
	local holder = Instance.new("Frame")
	holder.Name = "GuildLogo"
	holder.BackgroundTransparency = 1
	holder.Size = if px then UDim2.fromOffset(px, px) else UDim2.fromScale(1, 1)
	holder.LayoutOrder = opts.order or 0
	holder.ZIndex = z
	if opts.anchor then
		holder.AnchorPoint = opts.anchor
	end
	if opts.position then
		holder.Position = opts.position
	end
	holder:SetAttribute("Logo", L.text(g))
	-- (square whatever it is put in)
	local square = Instance.new("UIAspectRatioConstraint")
	square.AspectRatio = 1
	square.Parent = holder
	local function piece(name: string, color: Color3, x: number, y: number, w: number, h: number, turn: number?, round: number?, at: number)
		local f = Instance.new("Frame")
		f.Name = name
		f.BackgroundColor3 = color
		f.BorderSizePixel = 0
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromScale(x, y)
		f.Size = UDim2.fromScale(w, h)
		f.Rotation = turn or 0
		f.ZIndex = z + at
		if round and round > 0 then
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(round * 0.5, 0)
			corner.Parent = f
		end
		f.Parent = holder
	end
	local i1, i2 = FIND.c1[g.c1], FIND.c2[g.c2]
	local c1, c2 = L.COLORS[i1].c, L.COLORS[i2].c
	local shape = g.shape
	-- the shield: its rim in the first colour, its field in the second
	local function shield(color: Color3, k: number, at: number)
		if shape == "round" then
			piece("Shield", color, 0.5, 0.5, 0.94 * k, 0.94 * k, 0, 1, at)
		elseif shape == "diamond" then
			piece("Shield", color, 0.5, 0.5, 0.68 * k, 0.68 * k, 45, 0.12, at)
		elseif shape == "hex" then
			for _, turn in { 0, 60, 120 } do
				piece("Shield", color, 0.5, 0.5, 0.88 * k, 0.88 * 0.577 * k, turn, 0, at)
			end
		elseif shape == "banner" then
			piece("Shield", color, 0.5, 0.5 - 0.12 * k, 0.66 * k, 0.7 * k, 0, 0.1, at)
			piece("Shield", color, 0.5, 0.5 + 0.23 * k, 0.4667 * k, 0.4667 * k, 45, 0, at)
		elseif shape == "tower" then
			piece("Shield", color, 0.5, 0.5 + 0.09 * k, 0.68 * k, 0.72 * k, 0, 0.08, at)
			for _, dx in { -0.255, 0, 0.255 } do
				piece("Shield", color, 0.5 + dx * k, 0.5 - 0.34 * k, 0.17 * k, 0.2 * k, 0, 0.1, at)
			end
		else
			piece("Shield", color, 0.5, 0.5 - 0.16 * k, 0.82 * k, 0.6 * k, 0, 0.16, at)
			piece("Shield", color, 0.5, 0.5 + 0.12 * k, 0.55 * k, 0.55 * k, 45, 0.12, at)
			piece("Shield", color, 0.5, 0.5 + 0.09 * k, 0.8 * k, 0.12 * k, 0, 0.6, at)
		end
	end
	-- (o.bare: the emblem alone in that colour, on the colour it lies on)
	if opts.bare then
		local under = opts.under or Color3.fromRGB(32, 35, 44)
		for _, op in L.EMBLEMS[FIND.emblem[g.emblem]].ops do
			piece("Emblem", if op[7] then under else opts.bare, op[1] / 24, op[2] / 24, op[3] / 24, op[4] / 24, op[5], op[6], 0)
		end
		if parent then
			holder.Parent = parent
		end
		return holder
	end
	shield(c1, 1, 0)
	shield(c2, 0.86, 1)
	-- the pattern: between the two colours, so the emblem stays the first thing you see
	local r = REACH[shape]
	local tone = c2:Lerp(c1, 0.34)
	local kind = g.pattern
	local y = 0.5 + r.y
	if kind == "band" or kind == "cross" then
		piece("Pattern", tone, 0.5, y, r.h * 2, 0.2, 0, 0, 2)
	end
	if kind == "pale" or kind == "cross" then
		piece("Pattern", tone, 0.5, y, 0.2, r.v * 2, 0, 0, 2)
	end
	if kind == "bend" or kind == "saltire" then
		piece("Pattern", tone, 0.5, y, 0.16, r.d * 2, 45, 0, 2)
	end
	if kind == "saltire" then
		piece("Pattern", tone, 0.5, y, 0.16, r.d * 2, -45, 0, 2)
	end
	if kind == "twin" then
		for _, s in { -1, 1 } do
			piece("Pattern", tone, 0.5 + s * r.h * 0.5, y, 0.1, r.v * 1.06, 0, 0, 2)
		end
	end
	if kind == "ring" then
		local wide = math.min(r.h, r.v) * 1.9
		piece("Pattern", tone, 0.5, y, wide, wide, 0, 1, 2)
		piece("Pattern", c2, 0.5, y, wide * 0.84, wide * 0.84, 0, 1, 2)
	end
	-- the emblem: the first colour, or a light or dark one where the two are too close
	local ink = c1
	if not far(i1, i2) then
		ink = if light(c2) > 0.5 then L.COLORS[16].c else L.COLORS[12].c
	end
	local s = MARK[shape]
	for _, op in L.EMBLEMS[FIND.emblem[g.emblem]].ops do
		piece("Emblem", if op[7] then c2 else ink, 0.5 + (op[1] / 24 - 0.5) * s, y + (op[2] / 24 - 0.5) * s, op[3] / 24 * s, op[4] / 24 * s, op[5], op[6], 3)
	end
	if parent then
		holder.Parent = parent
	end
	return holder
end

-- on a part of the world: a square in the middle of that face
function L.on(part: BasePart, face: Enum.NormalId, logo: any, reach: number?): SurfaceGui
	local gui = Instance.new("SurfaceGui")
	gui.Name = "GuildLogoSign"
	gui.Face = face
	gui.MaxDistance = reach or 120
	gui.LightInfluence = 0.35
	local side = face == Enum.NormalId.Left or face == Enum.NormalId.Right
	local w = if side then part.Size.Z else part.Size.X
	local h = if face == Enum.NormalId.Top or face == Enum.NormalId.Bottom then part.Size.Z else part.Size.Y
	local px = 256 / math.max(0.1, math.min(w, h))
	gui.CanvasSize = Vector2.new(math.clamp(math.floor(w * px), 64, 1600), math.clamp(math.floor(h * px), 64, 1600))
	L.draw(gui, logo, { position = UDim2.fromScale(0.5, 0.5), anchor = Vector2.new(0.5, 0.5) })
	gui.Parent = part
	return gui
end

return L
