--[[
	HUNTER UI: the small pieces BitLeveling's screens share (the Hunter style, Theme.style
	"hunter"), drawn from GUI primitives (no images, nothing to upload or lose):

		HunterUi.rankBadge(rank, size)            a diamond in the rank's color with its letter
		                                          (E grey, D green, C blue, B violet, A orange, S
		                                          red trimmed in gold); rank: 1-6, "C", "C-rank"
		HunterUi.gateBadge(rank, kind?, size)     a Gate: rings around a dark eye, the reading's
		                                          letter in it. kind "red" turns it red, "double"
		                                          puts a second Gate inside it
		HunterUi.classIcon(classId, size, color?) the six classes' marks: crossed blades (Fighter),
		                                          a spark in a ring (Mage), one blade and a ring
		                                          (Assassin), a shield (Tanker), an arrow (Ranger),
		                                          a cross (Healer)
		HunterUi.classBadge(classId, size)        the mark on a disc of the class's color
		HunterUi.stars(n, max, size, color?)      a row of rarity stars, the empty ones dim
		HunterUi.hazard(parent, color, height?)   a strip of warning stripes (a break, a Red Gate)
		HunterUi.glow(frame, color, strength?)    a soft outer glow behind a frame
		HunterUi.bar(parent, props)               a rounded meter: { color, value 0-1, height }
		                                          -> { frame, fill, set(value, tween?) }
		HunterUi.gateInfo(eventId)                a Gate incident card's situation and rank from
		                                          its id ("hw_break_A_h" -> "break", 5) or nil
		HunterUi.healthBar(parent, z, color, h)   a fight's Health bar: framed track, lit fill, the
		                                          ghost of the last hit, a notch every tenth
		HunterUi.moveCard(parent, o, order, opts) a fight move as a lit card with its odds

	Everything is sized in pixels and built at the size it's shown. The colors are Theme's
	(Theme.rankColors, Theme.classes), so a pack can retint them.
]]

local Theme = require(script.Parent.Theme)
local Layers = require(script.Parent:WaitForChild("Layers")) :: any -- (one window at a time)
local Kit = require(script.Parent.Kit)
local Motion = require(script.Parent.Motion)
local Emblem = require(script.Parent.Emblem)

local C = Theme.colors
local F = Theme.fonts
local new = Kit.new

local HunterUi = {}

local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)

local function round(frame: Instance, r: number?)
	new("UICorner", { CornerRadius = if r then UDim.new(0, r) else UDim.new(1, 0), Parent = frame })
end

-- a bar of `color`, `len` long and `w` wide, centered at (cx, cy) as a fraction of `size`,
-- turned `deg` degrees
local function bar(parent: Instance, size: number, cx: number, cy: number, len: number, w: number, deg: number, color: Color3, z: number)
	local f = new("Frame", {
		Name = "Bar",
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(math.floor(size * cx + 0.5), math.floor(size * cy + 0.5)),
		Size = UDim2.fromOffset(math.max(1, math.floor(size * len + 0.5)), math.max(1, math.floor(w + 0.5))),
		Rotation = deg,
		ZIndex = z,
		Parent = parent,
	})
	round(f, math.max(1, math.floor(w / 2)))
	return f
end

local function holder(size: number, name: string): Frame
	return new("Frame", {
		Name = name,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(size, size),
	})
end

-- ── ranks ───────────────────────────────────────────────────────────────────
function HunterUi.rankBadge(rank: any, size: number?): Frame
	local s = size or 28
	local i = Theme.rankIndex(rank) or 1
	local color = Theme.rankColors[i]
	local isS = i == 6
	local root = holder(s, "RankBadge")
	root:SetAttribute("Rank", Theme.rankLetters[i])
	local d = math.floor(s * 0.72)
	local diamond = new("Frame", {
		Name = "Diamond",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(d, d),
		Rotation = 45,
		BackgroundColor3 = color:Lerp(BLACK, 0.62),
		BorderSizePixel = 0,
		ZIndex = 2,
		Parent = root,
	}, {
		new("UICorner", { CornerRadius = UDim.new(0, math.max(2, math.floor(s * 0.1))) }),
		new("UIStroke", { Color = if isS then Theme.rankTrim else color, Thickness = math.max(1.5, s / 16), Transparency = 0 }),
		new("UIGradient", { Rotation = -45, Color = ColorSequence.new(WHITE, Theme.tint.sub) }),
	})
	if isS then
		-- an S is trimmed twice: a gold line inside the red
		new("Frame", {
			Name = "Trim",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(1, -math.floor(s * 0.18), 1, -math.floor(s * 0.18)),
			BackgroundTransparency = 1,
			ZIndex = 2,
			Parent = diamond,
		}, {
			new("UICorner", { CornerRadius = UDim.new(0, math.max(2, math.floor(s * 0.07))) }),
			new("UIStroke", { Color = color, Thickness = math.max(1, s / 24), Transparency = 0.1 }),
		})
	end
	new("TextLabel", {
		Name = "Letter",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Text = Theme.rankLetters[i],
		FontFace = Theme.fonts.title,
		-- (never under 11 px: on a small badge the letter fills it rather than going unread)
		TextSize = math.max(12, math.floor(s * 0.5)),
		TextColor3 = if isS then Theme.rankTrim else color:Lerp(WHITE, 0.35),
		ZIndex = 3,
		Parent = root,
	})
	return root
end

-- "C-RANK" in its color, with the badge in front: a horizontal pill for headers and chips
function HunterUi.rankPill(rank: any, label: string?, height: number?): Frame
	local h = height or 22
	local i = Theme.rankIndex(rank) or 1
	local color = Theme.rankColors[i]
	local pill = new("Frame", {
		Name = "RankPill",
		BackgroundColor3 = color:Lerp(BLACK, 0.72),
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(0, h),
		AutomaticSize = Enum.AutomaticSize.X,
	}, {
		new("UICorner", { CornerRadius = UDim.new(1, 0) }),
		new("UIStroke", { Color = if i == 6 then Theme.rankTrim else color, Thickness = 1.2, Transparency = 0.25 }),
		new("UIPadding", { PaddingLeft = UDim.new(0, 2), PaddingRight = UDim.new(0, 10) }),
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local badge = HunterUi.rankBadge(i, h)
	badge.LayoutOrder = 1
	badge.Parent = pill
	new("TextLabel", {
		Name = "Label",
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(0, h),
		AutomaticSize = Enum.AutomaticSize.X,
		Text = label or (Theme.rankLetters[i] .. "-RANK"),
		FontFace = Theme.fonts.display,
		TextSize = math.floor(h * 0.52),
		TextColor3 = color:Lerp(WHITE, 0.3),
		LayoutOrder = 2,
		Parent = pill,
	})
	return pill
end

-- ── Gates ───────────────────────────────────────────────────────────────────
local KIND_COLOR = {
	red = Theme.tint.red,
	double = Theme.tint.violet,
}
-- a Gate's name where its rank and kind already stand beside it: "Association Raid: E-rank Gate at 6th
-- Ave in South Bank" took three lines of a phone's card to say "Gate at 6th Ave in South Bank"
function HunterUi.gateName(title: any): string
	local s = string.gsub(tostring(title or ""), "^Association Raid: ", "")
	s = string.gsub(s, "^%a+%-rank (Gate at )", "%1")
	return s
end
function HunterUi.gateBadge(rank: any, kind: string?, size: number?): Frame
	local s = size or 44
	local i = Theme.rankIndex(rank) or 1
	-- (every Gate is blue: the badge is mana blue, the ring the reading's rank color;
	-- a Red Gate is red all through)
	local rim = KIND_COLOR[kind or ""] or Theme.tint.blue
	local ring = if kind == "red" then rim else Theme.rankColors[i]
	local root = holder(s, "GateBadge")
	root:SetAttribute("Rank", Theme.rankLetters[i])
	root:SetAttribute("Kind", kind or "gate")
	local function disc(frac: number, fill: Color3?, stroke: Color3?, thick: number, alpha: number, z: number)
		local f = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(math.floor(s * frac), math.floor(s * frac)),
			BackgroundColor3 = fill or BLACK,
			BackgroundTransparency = if fill then 0 else 1,
			BorderSizePixel = 0,
			ZIndex = z,
			Parent = root,
		})
		round(f)
		if stroke then
			new("UIStroke", { Color = stroke, Thickness = thick, Transparency = alpha, Parent = f })
		end
		return f
	end
	-- the outer halo, the rim, a swirl ring, the dark eye
	disc(1, nil, rim, math.max(1, s / 22), 0.65, 2)
	local body = disc(0.86, rim:Lerp(BLACK, 0.55), ring, math.max(1.5, s / 14), 0, 2)
	new("UIGradient", { Rotation = 35, Color = ColorSequence.new(rim:Lerp(WHITE, 0.25), rim:Lerp(BLACK, 0.6)), Parent = body })
	disc(0.62, nil, rim:Lerp(WHITE, 0.45), math.max(1, s / 26), 0.35, 3)
	disc(0.46, C.shade, nil, 0, 0, 3)
	if kind == "double" then
		-- a second Gate inside the first
		disc(0.3, nil, KIND_COLOR.double:Lerp(WHITE, 0.3), math.max(1, s / 28), 0, 4)
	end
	new("TextLabel", {
		Name = "Letter",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Text = Theme.rankLetters[i],
		FontFace = Theme.fonts.title,
		TextSize = math.max(12, math.floor(s * 0.34)),
		TextColor3 = if kind == "red" then Theme.tint.red else Theme.rankColors[i]:Lerp(WHITE, 0.3),
		ZIndex = 5,
		Parent = root,
	})
	return root
end

-- a Gate incident card's situation and rank, from its id: hw_<situation>_<letter>[_h|_c]
local SITUATIONS = {
	city = { word = "Gate in the street", danger = false },
	raid = { word = "Raid", danger = false },
	["break"] = { word = "Dungeon Break", danger = true },
	red = { word = "Red Gate", danger = true, kind = "red" },
	double = { word = "Double Dungeon", danger = true, kind = "double" },
}
function HunterUi.gateInfo(eventId: string?): any
	if type(eventId) ~= "string" then
		return nil
	end
	local sit, letter = string.match(eventId, "^hw_(%a+)_(%a)")
	local def = sit and SITUATIONS[sit]
	local rank = letter and table.find(Theme.rankLetters, string.upper(letter))
	if not def or not rank then
		return nil
	end
	return { situation = sit, rank = rank, letter = Theme.rankLetters[rank], word = def.word, danger = def.danger, kind = def.kind }
end
-- an awakening card's rank (aw_wake_C, aw_reawaken_A)
function HunterUi.awakeningRank(eventId: string?): number?
	if type(eventId) ~= "string" then
		return nil
	end
	local letter = string.match(eventId, "^aw_wake_(%a)$") or string.match(eventId, "^aw_reawaken_(%a)$")
	return letter and table.find(Theme.rankLetters, string.upper(letter)) or nil
end

-- a life's Hunter rank, 1-6 from its form ("hunter_c"), or nil (not awakened)
function HunterUi.lifeRank(life: any): number?
	local form = life and life.form
	return form and type(form.id) == "string" and string.match(form.id, "^hunter_%a$") and Theme.rankIndex(form.id) or nil
end
-- and its class: the view's own (life.hunterClass), else the class its learned skills belong to
-- ("Fighter skill 3 of 12 (Blade): ...")
function HunterUi.lifeClass(life: any): string?
	if not life then
		return nil
	end
	if type(life.hunterClass) == "string" then
		return string.lower(life.hunterClass)
	end
	for _, t in life.traits or {} do
		local name = type(t.desc) == "string" and string.match(t.desc, "^(%a+) skill %d+ of %d+")
		if name and Theme.classes[string.lower(name)] then
			return string.lower(name)
		end
	end
	return nil
end

-- ── classes ─────────────────────────────────────────────────────────────────
local DRAW = {}
function DRAW.fighter(p: Instance, s: number, c: Color3, w: number)
	-- crossed blades, guards near the hilts
	bar(p, s, 0.5, 0.5, 0.86, w, 45, c, 3)
	bar(p, s, 0.5, 0.5, 0.86, w, -45, c, 3)
	bar(p, s, 0.27, 0.73, 0.3, w, -45 + 90, c, 3)
	bar(p, s, 0.73, 0.73, 0.3, w, 45 + 90, c, 3)
end
function DRAW.mage(p: Instance, s: number, c: Color3, w: number)
	-- a four-point spark in a ring
	local ring = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(math.floor(s * 0.84), math.floor(s * 0.84)),
		BackgroundTransparency = 1,
		ZIndex = 3,
		Parent = p,
	})
	round(ring)
	new("UIStroke", { Color = c, Thickness = math.max(1, w * 0.75), Transparency = 0.15, Parent = ring })
	bar(p, s, 0.5, 0.5, 0.6, w * 1.1, 0, c, 4)
	bar(p, s, 0.5, 0.5, 0.6, w * 1.1, 90, c, 4)
	local core = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(math.floor(s * 0.26), math.floor(s * 0.26)),
		Rotation = 45,
		BackgroundColor3 = c:Lerp(WHITE, 0.5),
		BorderSizePixel = 0,
		ZIndex = 5,
		Parent = p,
	})
	round(core, 2)
end
function DRAW.assassin(p: Instance, s: number, c: Color3, w: number)
	-- one blade, edge up, and the ring at its end
	bar(p, s, 0.56, 0.44, 0.78, w, -45, c, 3)
	bar(p, s, 0.33, 0.67, 0.28, w, 45, c, 3)
	local ring = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(math.floor(s * 0.2), math.floor(s * 0.8)),
		Size = UDim2.fromOffset(math.floor(s * 0.2), math.floor(s * 0.2)),
		BackgroundTransparency = 1,
		ZIndex = 3,
		Parent = p,
	})
	round(ring)
	new("UIStroke", { Color = c, Thickness = math.max(1, w * 0.7), Parent = ring })
end
function DRAW.tanker(p: Instance, s: number, c: Color3, w: number)
	-- a shield: a broad top over a point, a line down the middle
	local top = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.12),
		Size = UDim2.fromOffset(math.floor(s * 0.64), math.floor(s * 0.42)),
		BackgroundColor3 = c,
		BorderSizePixel = 0,
		ZIndex = 3,
		Parent = p,
	})
	round(top, math.max(2, math.floor(s * 0.08)))
	local point = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.55),
		Size = UDim2.fromOffset(math.floor(s * 0.46), math.floor(s * 0.46)),
		Rotation = 45,
		BackgroundColor3 = c,
		BorderSizePixel = 0,
		ZIndex = 3,
		Parent = p,
	})
	round(point, math.max(2, math.floor(s * 0.06)))
	bar(p, s, 0.5, 0.48, 0.56, math.max(1, w * 0.6), 90, c:Lerp(BLACK, 0.55), 4)
end
function DRAW.ranger(p: Instance, s: number, c: Color3, w: number)
	-- an arrow, flying up and to the right
	bar(p, s, 0.48, 0.52, 0.74, w, -45, c, 3)
	local head = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(math.floor(s * 0.78), math.floor(s * 0.22)),
		Size = UDim2.fromOffset(math.floor(s * 0.26), math.floor(s * 0.26)),
		Rotation = 0,
		BackgroundColor3 = c,
		BorderSizePixel = 0,
		ZIndex = 3,
		Parent = p,
	})
	round(head, 2)
	bar(p, s, 0.2, 0.72, 0.2, w * 0.8, 0, c, 3)
	bar(p, s, 0.28, 0.8, 0.2, w * 0.8, 90, c, 3)
end
function DRAW.healer(p: Instance, s: number, c: Color3, w: number)
	-- a cross
	bar(p, s, 0.5, 0.5, 0.74, w * 2.2, 0, c, 3)
	bar(p, s, 0.5, 0.5, 0.74, w * 2.2, 90, c, 3)
end

function HunterUi.classIcon(classId: string?, size: number?, color: Color3?): Frame
	local s = size or 20
	local id = string.lower(classId or "")
	local root = holder(s, "ClassIcon")
	root:SetAttribute("Class", id)
	local c = color or Theme.classColor(id)
	local w = math.max(1.5, s / 9)
	local draw = DRAW[id]
	if draw then
		draw(root, s, c, w)
	else
		local dot = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(math.floor(s * 0.5), math.floor(s * 0.5)),
			Rotation = 45,
			BackgroundColor3 = c,
			BorderSizePixel = 0,
			ZIndex = 3,
			Parent = root,
		})
		round(dot, 2)
	end
	return root
end

-- A SEAL: the picture in front of an entry in a list of things to earn or find (a record, a title, a
-- section of the book). One round plate, one thing on it: a rank's badge, a number, an icon, or the
-- item itself. Not yet earned: the same plate, dark, and only its shape.
--   HunterUi.seal(parent, { rank = 4 | text = "50" | icon = "act.gate" | item = "w_...", size, on, color, position, zIndex })
function HunterUi.seal(parent: Instance?, o: any): Frame
	local s = o.size or 48
	local z = o.zIndex or 3
	local on = o.on ~= false
	local color = if on then o.color or C.accent else C.faint
	local item = on and o.item
	local f = new("Frame", { Name = "Seal", BackgroundColor3 = WHITE, BackgroundTransparency = if on then 0 else 0.35, BorderSizePixel = 0, Size = UDim2.fromOffset(s, s), Position = o.position, AnchorPoint = o.anchor, LayoutOrder = o.order or 0, ZIndex = z, Parent = parent }, {
		if item then Kit.corner(8) else Kit.round(),
		Kit.stroke(color, if on then 1.4 else 1, if on then 0.35 else 0.75),
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(C.panelLo, C.panelLo:Lerp(color, if on then 0.42 else 0.1)) }),
	})
	local mark: any = nil
	if item then
		local hold = new("Frame", { Name = "Picture", BackgroundTransparency = 1, Position = UDim2.fromOffset(2, 2), Size = UDim2.new(1, -4, 1, -4), ZIndex = z + 1, Parent = f })
		pcall(function()
			(require(script.Parent:WaitForChild("ItemPreview") :: any) :: any).lazy(hold, item, { size = UDim2.fromScale(1, 1), frame = false, tag = false, zIndex = z + 1 })
		end)
		return f
	elseif o.rank and on then
		mark = HunterUi.rankBadge(o.rank, math.floor(s * 0.72))
	elseif o.text or o.rank then
		local word = o.text or Theme.rankLetters[Theme.rankIndex(o.rank) or 1]
		local fit = if #word > 3 then 0.24 elseif #word > 2 then 0.3 else 0.42
		mark = new("TextLabel", { Name = "Word", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = word, FontFace = Theme.fonts.title, TextScaled = true, TextColor3 = if on then color:Lerp(WHITE, 0.35) else C.faint, ZIndex = z + 1 }, { new("UITextSizeConstraint", { MaxTextSize = math.max(12, math.floor(s * fit)), MinTextSize = 12 }) })
	else
		pcall(function()
			mark = (require(script.Parent:WaitForChild("Emblem") :: any) :: any).make(o.icon or "misc.star", math.floor(s * 0.5), if on then color:Lerp(WHITE, 0.3) else C.faint)
		end)
	end
	if mark then
		mark.AnchorPoint = Vector2.new(0.5, 0.5)
		mark.Position = UDim2.fromScale(0.5, 0.5)
		mark.Parent = f
		Kit.raise(mark, z + 1)
	end
	return f
end

-- an entry with its seal: the picture, its name, one line, and what it pays. o: { parent, name,
-- order, seal (what HunterUi.seal takes), title, sub, foot, on, value (0-1, a thin bar), onClick }
function HunterUi.entry(o: any): any
	local on = o.on ~= false
	local z = o.zIndex or 3
	local b = new(if o.onClick then "TextButton" else "Frame", {
		Name = o.name or "Entry", BackgroundColor3 = if on then C.panelHi else C.panelLo, BackgroundTransparency = if on then 0 else 0.25, BorderSizePixel = 0,
		Size = o.size or UDim2.new(1, 0, 0, 76), LayoutOrder = o.order or 0, ZIndex = z, Parent = o.parent,
	}, { Kit.corner(8), if o.picked then Kit.stroke(C.accent, 1.4, 0.1) else nil :: any })
	if o.onClick then
		b.Text = ""
		b.AutoButtonColor = false
		Motion.attach(b)
		Kit.lit(b, { rest = b.BackgroundColor3, clear = b.BackgroundTransparency })
		b.Activated:Connect(o.onClick)
	end
	local seal = table.clone(o.seal or {})
	seal.on = if seal.on == nil then on else seal.on
	seal.size, seal.anchor, seal.position, seal.zIndex = seal.size or 48, Vector2.new(0, 0.5), UDim2.new(0, 12, 0.5, 0), z + 1
	HunterUi.seal(b, seal)
	local words = new("Frame", { Name = "Words", BackgroundTransparency = 1, Position = UDim2.fromOffset(seal.size + 24, 0), Size = UDim2.new(1, -(seal.size + 24 + (o.room or 12)), 1, 0), ZIndex = z + 1, Parent = b }, { Kit.list(2, nil, nil, Enum.VerticalAlignment.Center) })
	local function line(name: string, text: string?, face: any, size: number, color: Color3, order: number, h: number, wrap: boolean?)
		if text and text ~= "" then
			new("TextLabel", { Name = name, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, h), Text = text, RichText = true, FontFace = face, TextSize = size, TextColor3 = color, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center, TextWrapped = wrap == true, TextTruncate = Enum.TextTruncate.AtEnd, LayoutOrder = order, ZIndex = z + 1, Parent = words })
		end
	end
	line("Name", o.title, Theme.fonts.uiBold, 14, if on then C.text else C.sub, 1, 18)
	-- (o.tall: two lines each, or as many as it says)
	local deep = if type(o.tall) == "number" then o.tall * 14 + 1 elseif o.tall then 29 else 15
	local wraps = o.tall and true or false
	line("Desc", o.sub, Theme.fonts.ui, 12, if on then C.sub else C.faint, 2, deep, wraps)
	if o.value then
		local bar = new("Frame", { Name = "Bar", BackgroundColor3 = C.shade, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 5), LayoutOrder = 3, ZIndex = z + 1, Parent = words }, { Kit.round() })
		if o.value > 0 then
			new("Frame", { Name = "Fill", BackgroundColor3 = o.barColor or C.accent, BorderSizePixel = 0, Size = UDim2.fromScale(math.clamp(o.value, 0.02, 1), 1), ZIndex = z + 2, Parent = bar }, { Kit.round() })
		end
	end
	-- (what it pays, on a second line before it is cut: a tall card has the room)
	line("Pays", o.foot, Theme.fonts.uiMedium, 12, if on then C.accentHi else C.faint, 4, if o.footTall then 29 else deep, wraps or o.footTall == true)
	return b
end

-- "Show 34 more": a long list shows its first few, and the rest when it's asked for
function HunterUi.more(parent: Instance, order: number, count: number, what: string, fn: () -> ()): any
	return Kit.button({ name = "ShowMore", text = string.format("Show %d more %s", count, what), plain = true, style = "ghost", textSize = 13, size = UDim2.new(1, 0, 0, 40), onClick = fn, parent = parent, order = order })
end

-- the mark on a disc of the class's color (a class card's corner, the HUD)
function HunterUi.classBadge(classId: string?, size: number?): Frame
	local s = size or 32
	local id = string.lower(classId or "")
	local c = Theme.classColor(id)
	local disc = new("Frame", {
		Name = "ClassBadge",
		BackgroundColor3 = C.panelLo:Lerp(c, 0.2),
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(s, s),
	}, {
		new("UICorner", { CornerRadius = UDim.new(1, 0) }),
		new("UIStroke", { Color = c, Thickness = math.max(1, s / 28), Transparency = 0.35 }),
	})
	disc:SetAttribute("Class", id)
	local icon = HunterUi.classIcon(id, math.floor(s * 0.62), c:Lerp(WHITE, 0.25))
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.5)
	icon.Parent = disc
	Kit.raise(icon, 3)
	return disc
end

--[[
	THE CLASS TAG: your class, plainly, next to your name ("it's not obvious enough which class
	I am"). The class's badge and its name in words, in the class's colour. Before an awakening it
	is the class picked in the creator, quietly ("Fighter at 12"), so nobody has to wonder whether
	the pick was kept; with none picked, a hollow ring and "No class yet". It is as wide as its words.

		HunterUi.classTag(classId?, { size = 22, textSize = 14, rank = "C-RANK" })
		HunterUi.setClassTag(tag, classId?, rank?, picked?)   (the same tag, for a new class or rank)
		HunterUi.picked(life) -> classId?, words?             the class a life is going to wake up as
]]
function HunterUi.classTag(classId: string?, opts: any?): Frame
	local o = opts or {}
	local s = o.size or 22
	local tag = new("Frame", {
		Name = "ClassTag",
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(0, s),
		AutomaticSize = Enum.AutomaticSize.X,
	}, {
		new("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, math.max(4, math.floor(s / 3))),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	tag:SetAttribute("Size", s)
	tag:SetAttribute("TextSize", o.textSize or 15)
	HunterUi.setClassTag(tag, classId, o.rank)
	return tag
end

function HunterUi.picked(life: any): (string?, string?)
	local id = life and type(life.hw) == "table" and life.hw.wakesAs or nil
	local def = id and Theme.classes[id]
	if not def then
		return nil, nil
	end
	return id, def.name .. (if (life.age or 0) < 12 then " at 12" else ", not awake yet")
end

function HunterUi.setClassTag(tag: Frame, classId: string?, rank: string?, picked: string?)
	local id = classId and string.lower(classId) or nil
	local shown = tostring(id) .. ":" .. tostring(rank) .. ":" .. tostring(picked)
	if tag:GetAttribute("Shown") == shown then
		return
	end
	tag:SetAttribute("Shown", shown)
	for _, ch in tag:GetChildren() do
		if not ch:IsA("UIListLayout") then
			ch:Destroy()
		end
	end
	local s = tag:GetAttribute("Size") or 22
	local ts = tag:GetAttribute("TextSize") or 15
	local def = id and Theme.classes[id]
	local mark: Frame
	if def then
		mark = HunterUi.classBadge(id, s)
		if picked then
			-- (not yours yet: the same badge, standing back)
			local sleep = new("Frame", { Name = "Asleep", BackgroundColor3 = Theme.colors.panel, BackgroundTransparency = 0.45, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 6, Parent = mark })
			new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = sleep })
		end
	else
		-- a hollow ring: no class (yet)
		mark = new("Frame", {
			Name = "ClassBadge",
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(s, s),
		}, {
			new("UICorner", { CornerRadius = UDim.new(1, 0) }),
			new("UIStroke", { Color = Theme.colors.faint, Thickness = 1.5, Transparency = 0.2 }),
		})
	end
	mark.LayoutOrder = 1
	mark.Parent = tag
	Kit.raise(mark, (tag.ZIndex or 1) + 1)
	new("TextLabel", {
		Name = "ClassName",
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(0, s),
		AutomaticSize = Enum.AutomaticSize.X,
		Text = if def then (picked or def.name) else "No class yet",
		FontFace = Theme.fonts.title,
		TextSize = ts,
		TextColor3 = if def then (if picked then Theme.colors.sub:Lerp(def.color, 0.4) else def.color:Lerp(WHITE, 0.2)) else Theme.colors.sub,
		LayoutOrder = 2,
		ZIndex = (tag.ZIndex or 1) + 1,
		Parent = tag,
	})
	if rank and rank ~= "" then
		new("TextLabel", {
			Name = "RankWord",
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(0, s),
			AutomaticSize = Enum.AutomaticSize.X,
			Text = rank,
			FontFace = Theme.fonts.displayMed,
			TextSize = math.max(12, ts - 3),
			TextColor3 = Theme.colors.sub,
			LayoutOrder = 3,
			ZIndex = (tag.ZIndex or 1) + 1,
			Parent = tag,
		})
	end
end

-- ── rarity, hazards, glow, meters ───────────────────────────────────────────
function HunterUi.stars(n: number, max: number?, size: number?, color: Color3?): TextLabel
	local m = max or 5
	local filled = math.clamp(math.floor(n), 0, m)
	local c = color or Theme.rankTrim
	local faint = C.faint
	local text = string.format('<font color="#%s">%s</font><font color="#%s">%s</font>', c:ToHex(), string.rep("★", filled), faint:ToHex(), string.rep("★", m - filled))
	return new("TextLabel", {
		Name = "Stars",
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(0, size or 18),
		AutomaticSize = Enum.AutomaticSize.X,
		RichText = true,
		Text = text,
		FontFace = Theme.fonts.ui,
		TextSize = size or 18,
		TextColor3 = c,
	})
end

-- warning tape: narrow diagonal bars of `color` on near-black, clipped to a strip `height` tall
-- (bars every 14 px, enough for a strip 900 px wide)
function HunterUi.hazard(parent: Instance, color: Color3, height: number?): Frame
	local h = height or 6
	local strip = new("Frame", {
		Name = "Hazard",
		BackgroundColor3 = Theme.tint.shade,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Size = UDim2.new(1, 0, 0, h),
		ZIndex = 4,
		Parent = parent,
	})
	local barH = h * 3
	for i = 0, 64 do
		new("Frame", {
			Name = "Stripe",
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0, i * 14 - 4, 0.5, 0),
			Size = UDim2.fromOffset(6, barH),
			Rotation = 40,
			ZIndex = 4,
			Parent = strip,
		})
	end
	return strip
end

-- A soft halo around a frame: two rings of its color drawn just outside its edge (a UIStroke
-- draws outside the frame's bounds), so the frame itself isn't tinted and nothing is drawn under
-- it (children draw over their parent). Follows the frame's corner radius, padding or not.
--   local g = HunterUi.glow(card, C.crimson, 0.16)    HunterUi.setGlow(g, 0.3)
function HunterUi.glow(frame: GuiObject, color: Color3, strength: number?): Frame
	local layer = new("Folder", { Name = "GlowLayer", Parent = frame })
	local corner = frame:FindFirstChildOfClass("UICorner")
	local radius = if corner then corner.CornerRadius else UDim.new(0, 0)
	local holder = new("Frame", {
		Name = "Glow",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = frame.ZIndex,
		Parent = layer,
	})
	for i, thick in { 2, 7 } do
		new("Frame", {
			Name = "Ring" .. i,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = UDim2.fromScale(1, 1),
			ZIndex = frame.ZIndex,
			Parent = holder,
		}, {
			new("UICorner", { CornerRadius = radius }),
			new("UIStroke", { Color = color, Thickness = thick, Transparency = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
		})
	end
	Kit.overPadding(frame, holder)
	HunterUi.setGlow(holder, strength or 0.18)
	return holder
end
function HunterUi.setGlow(holder: Instance?, strength: number)
	if not holder then
		return
	end
	local s = math.clamp(strength, 0, 1)
	local inner = holder:FindFirstChild("Ring1")
	local outer = holder:FindFirstChild("Ring2")
	local a = inner and inner:FindFirstChildOfClass("UIStroke")
	local b = outer and outer:FindFirstChildOfClass("UIStroke")
	if a then
		a.Transparency = math.clamp(1 - s * 2, 0.45, 1)
	end
	if b then
		b.Transparency = math.clamp(1 - s * 0.6, 0.82, 1)
	end
end

-- ── a modal panel (the news board, the market) ──────────────────────────────
-- Sized by scale and capped, so it fills a phone and sits centered on a wide screen without
-- reading AbsoluteSize; built only from properties and Activated/MouseEnter/MouseLeave, so it
-- opens anywhere a plain GUI does.
--   local m = HunterUi.modal(gui, { name, title, color?, maxSize?, zIndex?, onClose })
--   m.frame, m.title, m.sub, m.body (a ScrollingFrame with a list layout), m.tab(id, text, fn),
--   m.setTab(id), m.close
-- (docs/GUI.md) every one is the same graphite window: a white title, one keyline, the accent only
-- under the tab you are on. opts.color is no longer a panel's own colour.
function HunterUi.modal(gui: Instance, opts: any)
	local Z = opts.zIndex or 20
	-- (what is behind it steps back; a tap there closes it)
	local scrim = new("TextButton", {
		Name = (opts.name or "Modal") .. "Scrim",
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = C.shade,
		BackgroundTransparency = Kit.back(),
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, -100),
		Size = UDim2.new(1, 0, 1, 200),
		ZIndex = Z - 1,
		Parent = gui,
	})
	Kit.tapOut(scrim, function()
		if opts.onClose then
			opts.onClose()
		end
	end)
	local frame = new("Frame", {
		Name = opts.name or "Modal",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = Kit.MIDDLE,
		Size = UDim2.fromScale(0.94, 0.88),
		BackgroundColor3 = C.panel,
		BorderSizePixel = 0,
		Active = true,
		ZIndex = Z,
		Parent = gui,
	}, {
		new("UISizeConstraint", { MaxSize = Kit.FRAME.page }),
		Kit.corner(12),
	})
	Kit.pane(frame)
	pcall(function()
		frame.Destroying:Connect(function()
			scrim:Destroy()
		end)
	end)
	Layers.open(frame, { scrim = scrim, close = opts.onClose })
	Kit.headScene(frame, opts.name, 128, Z, opts.color)
	local title = new("TextLabel", {
		Name = "Title",
		Position = UDim2.fromOffset(18, 12),
		Size = UDim2.new(1, -78, 0, 30),
		BackgroundTransparency = 1,
		Text = opts.title or "",
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = C.text,
		FontFace = Theme.fonts.title,
		TextSize = 22,
		TextScaled = true,
		ZIndex = Z + 1,
		Parent = frame,
	}, { new("UITextSizeConstraint", { MaxTextSize = 22, MinTextSize = 14 }) })
	local closeBtn = Kit.closeButton(frame, function()
		if opts.onClose then
			opts.onClose()
		end
	end, Z + 3)
	local _ = closeBtn
	local sub = new("TextLabel", {
		Name = "Sub",
		Position = UDim2.fromOffset(18, 44),
		Size = UDim2.new(1, -78, 0, 34),
		BackgroundTransparency = 1,
		Text = "",
		RichText = true,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextColor3 = C.sub,
		FontFace = Theme.fonts.ui,
		TextSize = 13,
		ZIndex = Z + 1,
		Parent = frame,
	})
	new("Frame", { Name = "Rule", BackgroundColor3 = C.strokeHi, BackgroundTransparency = 0.86, BorderSizePixel = 0, Position = UDim2.fromOffset(0, 127), Size = UDim2.new(1, 0, 0, 1), ZIndex = Z + 1, Parent = frame })
	local tabsBar = new("ScrollingFrame", {
		Name = "Tabs",
		Position = UDim2.fromOffset(8, 82),
		Size = UDim2.new(1, -16, 0, 44),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.X,
		ScrollingDirection = Enum.ScrollingDirection.X,
		ScrollBarThickness = 0,
		ZIndex = Z + 1,
		Parent = frame,
	}, { new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center }) })
	-- (on a phone the strip runs past the edge: that end fades, with an arrow, while there's more)
	Kit.rowHint(tabsBar, C.panel)
	local body = new("ScrollingFrame", {
		Name = "Body",
		Position = UDim2.fromOffset(10, 128),
		Size = UDim2.new(1, -14, 1, -130),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = C.strokeHi,
		ZIndex = Z + 1,
		Parent = frame,
	}, {
		new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
		new("UIPadding", { PaddingTop = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), PaddingLeft = UDim.new(0, 8), PaddingBottom = UDim.new(0, 16) }),
	})
	Kit.foot(body)
	-- it settles in
	local scale = new("UIScale", { Scale = 0.98, Parent = frame })
	Kit.tween(scale, Theme.motion.panel, { Scale = 1 })
	local tabs = {}
	local m = { frame = frame, title = title, sub = sub, body = body, tabsBar = tabsBar }
	function m.setTab(id: string)
		for tid, b in tabs do
			local on = tid == id
			b.TextColor3 = if on then C.text else C.sub
			local line = b:FindFirstChild("Line")
			if line and line:IsA("Frame") then
				line.BackgroundColor3 = C.accent
				line.Visible = on
			end
		end
		-- (a phone's strip scrolls: the tab you're on comes into view)
		if tabs[id] then
			Kit.showInRow(tabsBar, tabs[id])
		end
	end
	function m.tab(id: string, text: string, onClick: () -> ())
		local n = 0
		for _ in tabs do
			n += 1
		end
		local b = new("TextButton", {
			Name = "Tab_" .. id,
			AutoButtonColor = false,
			Size = UDim2.fromOffset(0, 44),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Text = text,
			TextColor3 = C.sub,
			FontFace = Theme.fonts.display,
			TextSize = 14,
			LayoutOrder = n + 1,
			ZIndex = Z + 2,
			Parent = tabsBar,
		}, {
			new("UIPadding", { PaddingLeft = UDim.new(0, 11), PaddingRight = UDim.new(0, 11) }),
			new("Frame", { Name = "Line", BackgroundColor3 = C.accent, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 2), Visible = false, ZIndex = Z + 3 }, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) }),
		})
		tabs[id] = b
		b.Activated:Connect(function()
			m.setTab(id)
			onClick()
		end)
		return b
	end
	-- (UI/Kit: it never stands blank)
	m.guard = Kit.guard(body, { frame = frame, close = opts.onClose })
	if opts.hug ~= false then
		Kit.hug(frame, body)
	end
	return m
end

-- a row of a modal's list: a lit dark card with an optional left edge in a color
function HunterUi.row(parent: Instance, order: number, edge: Color3?, height: number?): Frame
	local r = new("Frame", {
		Name = "Row",
		LayoutOrder = order,
		Size = UDim2.new(1, 0, 0, height or 0),
		AutomaticSize = if height then Enum.AutomaticSize.None else Enum.AutomaticSize.Y,
		BackgroundColor3 = C.panelHi,
		BorderSizePixel = 0,
		Parent = parent,
	}, {
		Kit.corner(8),
	})
	-- (no edges: a list of outlined boxes shouts. A colour is kept for a danger)
	if edge and edge.R > 0.7 and edge.G < 0.45 then
		new("UIStroke", { Color = edge, Thickness = 1, Transparency = 0.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = r })
	end
	return r
end

function HunterUi.bar(parent: Instance?, props: any)
	local p = props or {}
	local h = p.height or 8
	local color = p.color or C.accent
	local track = new("Frame", {
		Name = p.name or "Meter",
		BackgroundColor3 = p.track or C.panelLo,
		BorderSizePixel = 0,
		Size = p.size or UDim2.new(1, 0, 0, h),
		Position = p.position,
		AnchorPoint = p.anchor,
		LayoutOrder = p.order or 0,
		ZIndex = p.zIndex or 2,
		ClipsDescendants = true,
		Parent = parent,
	}, {
		new("UICorner", { CornerRadius = UDim.new(1, 0) }),
	})
	local fill = new("Frame", {
		Name = "Fill",
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(math.clamp(p.value or 0, 0, 1), 1),
		ZIndex = (p.zIndex or 2) + 1,
		Parent = track,
	}, {
		new("UICorner", { CornerRadius = UDim.new(1, 0) }),
	})
	local function set(v: number, animate: boolean?)
		local goal = UDim2.fromScale(math.clamp(v, 0, 1), 1)
		if animate then
			Kit.tween(fill, 0.35, { Size = goal })
		else
			fill.Size = goal
		end
	end
	return { frame = track, fill = fill, set = set }
end

-- ── fight screens (the boss battle, the duel) ───────────────────────────────
local function pct(x: number?): string
	return if x then tostring(math.floor(x * 100 + 0.5)) .. "%" else "?"
end
-- the odds of a clash as a color: good, even, long
local function oddsColor(p: number?): Color3
	local x = p or 0
	if x >= 0.65 then
		return C.good
	elseif x >= 0.35 then
		return C.money
	end
	return C.crimsonHi
end
HunterUi.oddsColor = oddsColor
-- the approach's mark: the stat it fights with
local APPROACH_EMBLEM = { fight = "stat.strength", speed = "stat.speed", work = "stat.intelligence", charm = "stat.charisma" }

-- a Health bar drawn like a boss's: a dark framed track, a lit fill, the ghost of what it just
-- lost, a notch every tenth
function HunterUi.healthBar(parent: Instance, z: number, color: Color3, height: number, ticks: boolean?): (Frame, Frame, Frame)
	local back = new("Frame", {
		Name = "Bar",
		BackgroundColor3 = C.panelLo,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, height),
		ZIndex = z,
		Parent = parent,
	}, {
		new("UICorner", { CornerRadius = UDim.new(0, math.max(3, math.floor(height / 3))) }),
		new("UIStroke", { Color = C.strokeHi, Thickness = 1, Transparency = 0.75 }),
	})
	local ghost = new("Frame", { Name = "Ghost", BackgroundColor3 = Theme.tint.text, BackgroundTransparency = 0.3, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = z, Parent = back }, {
		new("UICorner", { CornerRadius = UDim.new(0, math.max(2, math.floor(height / 3) - 1)) }),
	})
	local fill = new("Frame", { Name = "Fill", BackgroundColor3 = color, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = z + 1, Parent = back }, {
		new("UICorner", { CornerRadius = UDim.new(0, math.max(2, math.floor(height / 3) - 1)) }),
		new("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, color:Lerp(WHITE, 0.14)),
				ColorSequenceKeypoint.new(1, color:Lerp(BLACK, 0.12)),
			}),
		}),
	})
	if ticks then
		for i = 1, 9 do
			new("Frame", { Name = "Tick", BackgroundColor3 = BLACK, BackgroundTransparency = 0.55, BorderSizePixel = 0, Position = UDim2.new(i / 10, 0, 0, 2), Size = UDim2.new(0, 1, 1, -4), ZIndex = z + 2, Parent = back })
		end
	end
	return back, fill, ghost
end


-- A move as a lit card (o: a Battle/Pvp view option { action, approach?, stat?, name, desc?,
-- odds?, hit?, free?, left? }): its mark in a disc (the stat it fights with, a shield, a cross),
-- its name, what it does, and on the right its odds (or how many are left). On a phone the
-- number shares the second line so the name keeps the width. Hover lights it, a press sinks it.
--   opts = { wide, keys (show 1-9), enabled, onClick, zIndex, oddsWord?, strikeNote? }
-- one move on the Hunter layout: a lit card with its mark, its name, what it does, and its odds
function HunterUi.moveCard(parent: Instance, o: any, order: number, opts: any): TextButton
	local Z = opts.zIndex or 2
	local wide = opts.wide == true
	local enabled = opts.enabled ~= false
	local kind = o.action
	-- (one accent: the blow. A heal is green, a way out is red, the rest is silver)
	local color = if kind == "strike" then C.accent elseif kind == "recover" then C.good elseif kind == "flee" or kind == "yield" then C.crimson else C.strokeHi
	local btn = Kit.button({
		name = "Move_" .. tostring(order),
		text = "",
		bg = C.panelHi:Lerp(color, if kind == "strike" then 0.14 else 0.03),
		strokeColor = color,
		size = UDim2.fromScale(1, 1),
		order = order,
		enabled = enabled,
		corner = 10,
		zIndex = Z,
		onClick = opts.onClick,
		parent = parent,
	})
	btn:SetAttribute("Action", kind)
	local fade = if enabled then 0 else 0.5
	local is = if wide then 36 else 30
	local disc = new("Frame", { Name = "Icon", BackgroundColor3 = color:Lerp(BLACK, 0.6), BackgroundTransparency = fade, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), Size = UDim2.fromOffset(is, is), ZIndex = Z + 1, Parent = btn }, {
		Kit.round(),
		new("UIStroke", { Color = color, Thickness = 1.2, Transparency = 0.3 }),
	})
	local icon: GuiObject? = nil
	local ink = color:Lerp(WHITE, 0.35)
	if kind == "strike" then
		icon = Emblem.make(APPROACH_EMBLEM[o.approach or ""] or ("stat." .. tostring(o.stat)), math.floor(is * 0.6), ink, ink)
	elseif kind == "guard" then
		icon = HunterUi.classIcon("tanker", math.floor(is * 0.62), ink)
	elseif kind == "recover" then
		icon = HunterUi.classIcon("healer", math.floor(is * 0.62), ink)
	elseif kind == "feint" then
		icon = HunterUi.classIcon("assassin", math.floor(is * 0.62), ink)
	else
		icon = new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromOffset(is, is), Text = "»", FontFace = F.title, TextSize = math.floor(is * 0.7), TextColor3 = ink })
	end
	if icon then
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.fromScale(0.5, 0.5)
		icon.Parent = disc
		Kit.raise(icon, Z + 2)
	end
	local x = 10 + is + 10
	-- the odds (a strike), or what's left (patch up)
	local rightW = 0
	-- (on a wide screen the number stands on the right, big; on a phone it shares the second
	-- line, so the name keeps the whole width)
	local function number(text: string, color: Color3, word: string)
		if wide then
			rightW = 62
			new("TextLabel", { Name = "Odds", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 10), Size = UDim2.fromOffset(rightW, 22), FontFace = F.mono, TextSize = 22, TextColor3 = color, TextTransparency = fade, TextXAlignment = Enum.TextXAlignment.Right, Text = text, ZIndex = Z + 1, Parent = btn })
			Kit.caps({ Name = "OddsWord", Text = word, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 34), Size = UDim2.fromOffset(rightW, 13), TextSize = 12, FontFace = F.display, TextColor3 = color, TextTransparency = fade, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = Z + 1, Parent = btn })
		else
			rightW = 40
			new("TextLabel", { Name = "Odds", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 26), Size = UDim2.fromOffset(rightW, 16), FontFace = F.mono, TextSize = 14, TextColor3 = color, TextTransparency = fade, TextXAlignment = Enum.TextXAlignment.Right, Text = text, ZIndex = Z + 1, Parent = btn })
		end
	end
	if kind == "strike" and not o.free and o.odds then
		number(pct(o.odds), oddsColor(o.odds), opts.oddsWord or "to win")
	elseif kind == "recover" and o.left then
		number("×" .. tostring(o.left), if (o.left or 0) > 0 then C.good else C.faint, "left")
	end
	new("TextLabel", { Name = "Label", BackgroundTransparency = 1, Position = UDim2.fromOffset(x, if wide then 11 else 8), Size = UDim2.new(1, -x - (if wide then rightW + 14 else 8), 0, 18), FontFace = F.display, TextSize = if wide then 14 else 12, TextColor3 = C.text, TextTransparency = fade, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Text = string.upper(o.name or kind or ""), ZIndex = Z + 1, Parent = btn })
	local sub
	if kind == "strike" then
		sub = if o.free then "Lands unopposed  ·  ~" .. tostring(o.hit or 0) .. " dmg" else "~" .. tostring(o.hit or 0) .. " damage" .. (opts.strikeNote or "")
	elseif kind == "recover" then
		sub = o.desc or "Heal"
	else
		sub = o.desc or ""
	end
	if not wide then
		-- (a phone's card has room for a few words: what the move does, short; the whole line
		-- is on a wide screen)
		if kind == "strike" then
			sub = "~" .. tostring(o.hit or 0) .. " dmg"
		elseif kind == "guard" then
			sub = "Take half the hit"
		elseif kind == "flee" then
			sub = "Leave the fight"
		else
			-- the first part of its line: "Heal 24 to 30 Health.", "Draw their strike"
			local first = string.match(sub, "^([^:%.]+[%.]?)") or sub
			sub = (string.gsub(first, "%s+$", ""))
		end
	end
	new("TextLabel", { Name = "Sub", BackgroundTransparency = 1, Position = UDim2.fromOffset(x, if wide then 32 else 27), Size = UDim2.new(1, -x - rightW - (if wide then 14 else 10), 0, if wide then 28 else 24), FontFace = F.uiMedium, TextSize = if wide then 12 else 12, TextWrapped = true, TextTruncate = Enum.TextTruncate.AtEnd, TextColor3 = C.sub, TextTransparency = fade, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Text = sub, ZIndex = Z + 1, Parent = btn })
	if opts.keys and order <= 9 then
		new("TextLabel", { Name = "Key", BackgroundColor3 = BLACK, BackgroundTransparency = 0.4, AnchorPoint = Vector2.new(0, 0), Position = UDim2.fromOffset(4, 4), Size = UDim2.fromOffset(15, 15), Text = tostring(order), FontFace = F.display, TextSize = 12, TextColor3 = C.sub, ZIndex = Z + 3, Parent = btn }, { Kit.corner(5) })
	end
	return btn
end


return HunterUi
