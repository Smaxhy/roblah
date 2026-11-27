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

	Everything is sized in pixels and built at the size it's shown. The colors are Theme's
	(Theme.rankColors, Theme.classes), so a pack can retint them.
]]

local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)

local C = Theme.colors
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
		new("UIGradient", { Rotation = -45, Color = ColorSequence.new(WHITE, Color3.fromRGB(170, 170, 190)) }),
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
		TextSize = math.floor(s * 0.5),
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
	red = Color3.fromRGB(255, 64, 76),
	double = Color3.fromRGB(176, 120, 255),
}
function HunterUi.gateBadge(rank: any, kind: string?, size: number?): Frame
	local s = size or 44
	local i = Theme.rankIndex(rank) or 1
	-- canon draws every Gate blue: the badge is mana blue, the ring the reading's rank color;
	-- a Red Gate is red all through
	local rim = KIND_COLOR[kind or ""] or C.accent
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
	disc(0.46, Color3.fromRGB(4, 6, 14), nil, 0, 0, 3)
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
		TextSize = math.floor(s * 0.34),
		TextColor3 = if kind == "red" then Color3.fromRGB(255, 190, 194) else Theme.rankColors[i]:Lerp(WHITE, 0.3),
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

-- the mark on a disc of the class's color (a class card's corner, the HUD)
function HunterUi.classBadge(classId: string?, size: number?): Frame
	local s = size or 32
	local id = string.lower(classId or "")
	local c = Theme.classColor(id)
	local disc = new("Frame", {
		Name = "ClassBadge",
		BackgroundColor3 = c:Lerp(BLACK, 0.7),
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(s, s),
	}, {
		new("UICorner", { CornerRadius = UDim.new(1, 0) }),
		new("UIStroke", { Color = c, Thickness = math.max(1.2, s / 22), Transparency = 0.15 }),
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, Color3.fromRGB(150, 156, 176)) }),
	})
	disc:SetAttribute("Class", id)
	local icon = HunterUi.classIcon(id, math.floor(s * 0.62), c:Lerp(WHITE, 0.25))
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.5)
	icon.Parent = disc
	Kit.raise(icon, 3)
	return disc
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

function HunterUi.hazard(parent: Instance, color: Color3, height: number?): Frame
	local strip = new("Frame", {
		Name = "Hazard",
		BackgroundColor3 = Color3.fromRGB(10, 6, 10),
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, height or 6),
		ZIndex = 4,
		Parent = parent,
	})
	Kit.stripes(strip, color, 0.05, 6)
	return strip
end

function HunterUi.glow(frame: GuiObject, color: Color3, strength: number?)
	local layer = new("Folder", { Name = "GlowLayer", Parent = frame })
	local pad = 6
	local g = new("Frame", {
		Name = "Glow",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, pad * 2, 1, pad * 2),
		BackgroundColor3 = color,
		BackgroundTransparency = 1 - (strength or 0.18),
		BorderSizePixel = 0,
		ZIndex = math.max(1, frame.ZIndex - 1),
		Parent = layer,
	})
	round(g, Theme.sizes.corner + pad)
	return g
end

-- ── a modal panel (the news board, the market) ──────────────────────────────
-- Sized by scale and capped, so it fills a phone and sits centered on a wide screen without
-- reading AbsoluteSize; built only from properties and Activated/MouseEnter/MouseLeave, so it
-- opens anywhere a plain GUI does.
--   local m = HunterUi.modal(gui, { name, title, color?, maxSize?, zIndex?, onClose })
--   m.frame, m.title, m.sub, m.body (a ScrollingFrame with a list layout), m.tab(id, text, fn),
--   m.setTab(id), m.close
function HunterUi.modal(gui: Instance, opts: any)
	local color = opts.color or C.accent
	local Z = opts.zIndex or 20
	local frame = new("Frame", {
		Name = opts.name or "Modal",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.94, 0.88),
		BackgroundColor3 = C.panel,
		BorderSizePixel = 0,
		ZIndex = Z,
		Parent = gui,
	}, {
		new("UISizeConstraint", { MaxSize = opts.maxSize or Vector2.new(760, 680) }),
		new("UICorner", { CornerRadius = UDim.new(0, 14) }),
		new("UIStroke", { Color = color, Transparency = 0.35, Thickness = 1.5 }),
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(150, 156, 180)) }),
	})
	-- a wash of the panel's color behind its header
	new("Frame", {
		Name = "HeadWash",
		BackgroundColor3 = color,
		BackgroundTransparency = 0.86,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 120),
		ZIndex = Z,
		Parent = frame,
	}, {
		new("UICorner", { CornerRadius = UDim.new(0, 14) }),
		new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) }) }),
	})
	local title = new("TextLabel", {
		Name = "Title",
		Position = UDim2.fromOffset(18, 14),
		Size = UDim2.new(1, -130, 0, 30),
		BackgroundTransparency = 1,
		Text = opts.title or "",
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = color:Lerp(WHITE, 0.25),
		FontFace = Theme.fonts.title,
		TextSize = 26,
		TextScaled = true,
		ZIndex = Z + 1,
		Parent = frame,
	}, { new("UITextSizeConstraint", { MaxTextSize = 26, MinTextSize = 16 }) })
	local closeBtn = new("TextButton", {
		Name = "Close",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 14),
		Size = UDim2.fromOffset(88, 30),
		BackgroundColor3 = C.panelHi,
		AutoButtonColor = false,
		Text = "CLOSE",
		TextColor3 = C.text,
		FontFace = Theme.fonts.display,
		TextSize = 13,
		ZIndex = Z + 1,
		Parent = frame,
	}, {
		new("UICorner", { CornerRadius = UDim.new(0, 8) }),
		new("UIStroke", { Color = C.stroke, Thickness = 1, Transparency = 0.2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
	})
	closeBtn.MouseEnter:Connect(function()
		closeBtn.BackgroundColor3 = C.panelHi:Lerp(WHITE, 0.08)
	end)
	closeBtn.MouseLeave:Connect(function()
		closeBtn.BackgroundColor3 = C.panelHi
	end)
	closeBtn.Activated:Connect(function()
		if opts.onClose then
			opts.onClose()
		end
	end)
	local sub = new("TextLabel", {
		Name = "Sub",
		Position = UDim2.fromOffset(18, 46),
		Size = UDim2.new(1, -36, 0, 32),
		BackgroundTransparency = 1,
		Text = "",
		RichText = true,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextColor3 = C.sub,
		FontFace = Theme.fonts.uiMedium,
		TextSize = 12,
		ZIndex = Z + 1,
		Parent = frame,
	})
	local tabsBar = new("ScrollingFrame", {
		Name = "Tabs",
		Position = UDim2.fromOffset(18, 82),
		Size = UDim2.new(1, -36, 0, 32),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.X,
		ScrollingDirection = Enum.ScrollingDirection.X,
		ScrollBarThickness = 0,
		ZIndex = Z + 1,
		Parent = frame,
	}, { new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center }) })
	local body = new("ScrollingFrame", {
		Name = "Body",
		Position = UDim2.fromOffset(14, 122),
		Size = UDim2.new(1, -28, 1, -134),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 4,
		ScrollBarImageColor3 = color,
		ZIndex = Z + 1,
		Parent = frame,
	}, {
		new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
		new("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingRight = UDim.new(0, 6), PaddingLeft = UDim.new(0, 4), PaddingBottom = UDim.new(0, 10) }),
	})
	-- it settles in
	local scale = new("UIScale", { Scale = 0.96, Parent = frame })
	Kit.tween(scale, 0.22, { Scale = 1 }, Enum.EasingStyle.Back)
	local tabs = {}
	local m = { frame = frame, title = title, sub = sub, body = body, tabsBar = tabsBar }
	function m.setTab(id: string)
		for tid, b in tabs do
			local on = tid == id
			b.BackgroundColor3 = if on then color else C.panelHi
			b.TextColor3 = if on then C.onAccent else C.text
			local st = b:FindFirstChildOfClass("UIStroke")
			if st then
				st.Transparency = if on then 1 else 0.3
			end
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
			Size = UDim2.fromOffset(0, 30),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundColor3 = C.panelHi,
			Text = text,
			TextColor3 = C.text,
			FontFace = Theme.fonts.display,
			TextSize = 12,
			LayoutOrder = n + 1,
			ZIndex = Z + 2,
			Parent = tabsBar,
		}, {
			new("UICorner", { CornerRadius = UDim.new(1, 0) }),
			new("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) }),
			new("UIStroke", { Color = C.stroke, Thickness = 1, Transparency = 0.3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
		})
		tabs[id] = b
		b.Activated:Connect(function()
			m.setTab(id)
			onClick()
		end)
		return b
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
		new("UICorner", { CornerRadius = UDim.new(0, 8) }),
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, Color3.fromRGB(176, 182, 202)) }),
	})
	if edge then
		new("UIStroke", { Color = edge, Thickness = 1, Transparency = 0.55, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = r })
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
		new("UIStroke", { Color = color, Thickness = 1, Transparency = 0.7 }),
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
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(color:Lerp(WHITE, 0.35), color:Lerp(BLACK, 0.15)) }),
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

return HunterUi
