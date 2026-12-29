--[[
	A CARD THAT MATTERS (docs/CONTENT_GUIDE.md, "A card that matters"): an event with `special` is
	drawn as another kind of card, so you know before you read that this one counts. UI/EventCard
	puts it on; nothing here knows what the card says.

		its own shape    a small roof on the top edge with a crest and one word for what it is, and a
		                 second line round the whole card with a mark at each corner
		its own light    in the kind's colour: it goes round on that line, and the glow beyond it
		                 breathes slowly
		its own way in   the light first (a line that opens into a frame), then the card
		its own sound    client/UiSounds: cardStory, cardTurn, cardFamily, cardLoss, cardWonder, cardCrown

	All of it stands OUTSIDE the card's own edges, so it can never lie on a word or a choice. The
	colours are Theme's. A farewell (`loss`) is pale and slow and nothing flashes. With reduced motion
	the card is simply there, in its frame.

		local def = SpecialCard.of(pending)                    nil for an everyday card
		local dress = SpecialCard.dress(card, def, { badge = Frame?, narrow = boolean? })
		SpecialCard.wash(body, def)                            a little of its colour under the words
		SpecialCard.enter(layer, card, def, { key, width, height, position }, show)
]]

local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local Motion = require(script.Parent.Motion)
local Emblem = require(script.Parent.Emblem)

local C = Theme.colors
local F = Theme.fonts
local new = Kit.new

local SpecialCard = {}

-- what each kind is called on its roof, its colour (Theme.tint), the mark in its crest, its sound
SpecialCard.KINDS = {
	story = { id = "story", word = "YOUR STORY", tint = "blue", mark = "thread.story", sound = "cardStory" },
	turn = { id = "turn", word = "TURNING POINT", tint = "orange", mark = "fork", sound = "cardTurn" },
	family = { id = "family", word = "FAMILY", tint = "green", mark = "thread.district", sound = "cardFamily" },
	loss = { id = "loss", word = "FAREWELL", tint = "silver", mark = "tab.light", sound = "cardLoss", quiet = true },
	wonder = { id = "wonder", word = "ONCE IN A LIFE", tint = "gold", mark = "misc.star", sound = "cardWonder" },
	rank = { id = "rank", word = "YOUR RANK", tint = "teal", mark = "act.medal", sound = "cardCrown" },
	crown = { id = "crown", word = "THE CROWN", tint = "violet", mark = "sin.pride", sound = "cardCrown" },
} :: { [string]: any }

-- how far the crest stands over the card's top edge (UI/EventCard keeps that much of the screen free)
SpecialCard.ROOF = 50

local ROOF_H = 26 -- the plate with the word
local CREST = 23 -- the crest's side (it stands on its corner: 32 px across)

function SpecialCard.of(pending: any): any?
	return pending and pending.special and SpecialCard.KINDS[pending.special] or nil
end

function SpecialCard.color(def: any): Color3
	return Theme.tint[def.tint] or C.accent
end

-- a line between two points of a square `size` big (0 to 1 each way)
local function bar(parent: Instance, size: number, x1: number, y1: number, x2: number, y2: number, thick: number, color: Color3)
	local dx, dy = (x2 - x1) * size, (y2 - y1) * size
	new("Frame", {
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale((x1 + x2) / 2, (y1 + y2) / 2),
		Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy) + thick * 0.6, thick),
		Rotation = math.deg(math.atan2(dy, dx)),
		Parent = parent,
	}, { Kit.round() })
end

-- the crest's mark: one of the game's emblems, or the way that forks (a turning point has no emblem)
local function markOf(def: any, size: number, color: Color3): any
	if def.mark ~= "fork" then
		return Emblem.make(def.mark, size, color, color)
	end
	local root = new("Frame", { Name = "Fork", BackgroundTransparency = 1, Size = UDim2.fromOffset(size, size) })
	bar(root, size, 0.5, 0.96, 0.5, 0.56, 2, color)
	bar(root, size, 0.5, 0.56, 0.18, 0.14, 2, color)
	bar(root, size, 0.5, 0.56, 0.82, 0.14, 2, color)
	return root
end

-- the roof: a plate with its two upper corners cut, its keyline in the kind's colour
local function roof(parent: Instance, width: number, ground: Color3, line: Color3, z: number): Frame
	local c = 9
	local side = c * math.sqrt(2)
	local plate = new("Frame", {
		Name = "Roof",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 0, 1),
		Size = UDim2.fromOffset(width, ROOF_H),
		ZIndex = z,
		Parent = parent,
	})
	local function fill(pos: UDim2, size: UDim2, color: Color3, turn: number?)
		new("Frame", {
			Name = "Fill",
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			AnchorPoint = if turn then Vector2.new(0.5, 0.5) else Vector2.new(0, 0),
			Position = pos,
			Size = size,
			Rotation = turn or 0,
			ZIndex = z,
			Parent = plate,
		})
	end
	fill(UDim2.fromOffset(c, c), UDim2.fromOffset(side, side), ground, 45)
	fill(UDim2.new(1, -c, 0, c), UDim2.fromOffset(side, side), ground, 45)
	fill(UDim2.fromOffset(c, 0), UDim2.new(1, -2 * c, 1, 0), ground)
	fill(UDim2.fromOffset(0, c), UDim2.new(1, 0, 1, -c), ground)
	fill(UDim2.fromOffset(c, 0), UDim2.new(1, -2 * c, 0, 1), line)
	fill(UDim2.fromOffset(c / 2, c / 2), UDim2.fromOffset(side, 1), line, -45)
	fill(UDim2.new(1, -c / 2, 0, c / 2), UDim2.fromOffset(side, 1), line, 45)
	fill(UDim2.fromOffset(0, c), UDim2.new(0, 1, 1, -c), line)
	fill(UDim2.new(1, -1, 0, c), UDim2.new(0, 1, 1, -c), line)
	return plate
end

-- how bright the light is round the line it runs on: a third of it is lit, the rest nearly dark
local function runner(peak: number): NumberSequence
	return NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.55, 1),
		NumberSequenceKeypoint.new(0.86, peak),
		NumberSequenceKeypoint.new(1, peak),
	})
end

function SpecialCard.dress(card: any, def: any, opts: any?): any
	local o = opts or {}
	local color = SpecialCard.color(def)
	local pale = color:Lerp(Theme.tint.white, 0.45)
	local gap = if o.narrow then 4 else 6
	local loops = {}
	local function loop(handle: any)
		if handle then
			table.insert(loops, handle)
		end
	end

	-- the card's own edge takes the colour
	local edge = card:FindFirstChildOfClass("UIStroke")
	if edge then
		edge.Color = color
		edge.Transparency = 0.35
	end

	-- (in a Folder: the card lists its children, and none of this is one of its rows)
	local folder = new("Folder", { Name = "SpecialLayer", Parent = card })
	local function ring(name: string, out: number, thickness: number, alpha: number, tint: Color3, z: number): any
		local f = new("Frame", {
			Name = name,
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(-out, -out),
			Size = UDim2.new(1, out * 2, 1, out * 2),
			ZIndex = z,
			Parent = folder,
		}, { Kit.corner(12), Kit.stroke(tint, thickness, alpha) })
		return f:FindFirstChildOfClass("UIStroke")
	end
	-- the glow beyond the line, in steps that thin out (a farewell's is half as bright)
	for i, g in { { 3, 0.7 }, { 8, 0.84 }, { 14, 0.9 }, { 22, 0.94 }, { 32, 0.965 } } do
		local rest = if def.quiet then 1 - (1 - g[2]) * 0.55 else g[2]
		local st = ring("Glow" .. i, gap, g[1], rest, color, 1)
		loop(Motion.loop(st, if def.quiet then 3.6 else 2.4, { Transparency = 1 - (1 - rest) * 0.45 }))
	end
	-- the line, and the light that goes round on it
	ring("Line", gap, 1, if def.quiet then 0.6 else 0.5, color, 2)
	local light = ring("Light", gap, 2, 0, pale, 3)
	local turn = new("UIGradient", { Rotation = 215, Transparency = runner(if def.quiet then 0.45 else 0.05), Parent = light })
	loop(Motion.loop(turn, if def.quiet then 14 else 8, { Rotation = 575 }, Enum.EasingStyle.Linear, false))

	-- a mark at each corner of the line (the upper two smaller: the roof is up there)
	for _, at in { { 0, 0, 5 }, { 1, 0, 5 }, { 0, 1, 7 }, { 1, 1, 7 } } do
		new("Frame", {
			Name = "Corner",
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(at[1], if at[1] == 0 then -gap + 1 else gap - 1, at[2], if at[2] == 0 then -gap + 1 else gap - 1),
			Size = UDim2.fromOffset(at[3], at[3]),
			Rotation = 45,
			ZIndex = 4,
			Parent = folder,
		})
	end

	-- the roof with its word
	local width = 40 + #def.word * 9
	local ground = Theme.dim[def.tint] or C.panelHi
	local plate = roof(folder, width, ground, color:Lerp(ground, 0.35), 5)
	Kit.caps({
		Name = "Kind",
		Text = def.word,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -2),
		Size = UDim2.new(1, 0, 0, 16),
		FontFace = F.display,
		TextSize = 13,
		TextColor3 = pale,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 6,
		Parent = plate,
	})

	-- the crest, on the roof's top edge: the kind's mark, or the badge the card brings (a rank)
	local crest = new("Frame", {
		Name = "Crest",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, -ROOF_H - 7),
		Size = UDim2.fromOffset(34, 34),
		ZIndex = 7,
		Parent = folder,
	})
	if o.badge then
		o.badge.AnchorPoint = Vector2.new(0.5, 0.5)
		o.badge.Position = UDim2.fromScale(0.5, 0.5)
		o.badge.Parent = crest
		Kit.raise(o.badge, 8)
	else
		new("Frame", {
			Name = "Face",
			BackgroundColor3 = ground,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(CREST, CREST),
			Rotation = 45,
			ZIndex = 7,
			Parent = crest,
		}, { Kit.corner(3), Kit.stroke(color, 2, 0) })
		local mark = markOf(def, 16, pale)
		mark.AnchorPoint = Vector2.new(0.5, 0.5)
		mark.Position = UDim2.fromScale(0.5, 0.5)
		mark.Parent = crest
		Kit.raise(mark, 8)
	end

	local dress = { folder = folder, crest = crest, color = color, loops = loops }
	function dress.still()
		for _, h in loops do
			pcall(h.stop)
		end
		table.clear(loops)
	end
	local off = Motion.onLevel(function(level: string)
		if level == "reduced" then
			dress.still()
		end
	end)
	card.Destroying:Connect(function()
		off()
		dress.still()
	end)
	return dress
end

-- a little of the colour in the card's own ground, from under the picture down, gone before the choices
function SpecialCard.wash(body: any, def: any): Frame
	local wash = new("Frame", {
		Name = "Wash",
		BackgroundColor3 = SpecialCard.color(def),
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 1,
		Parent = new("Folder", { Name = "WashLayer", Parent = body }),
	}, {
		new("UIGradient", {
			Rotation = 90,
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, if def.quiet then 0.93 else 0.87), NumberSequenceKeypoint.new(0.55, 0.985), NumberSequenceKeypoint.new(1, 1) }),
		}),
	})
	Kit.overPadding(body, wash)
	return wash
end

-- THE WAY IN: a line of light opens where the card will be, grows into its frame, and the card is in
-- it. at: { key, width, height, position }; the same key again (the card is put back after the city or
-- another window) comes without the light and without a sound. show(): puts the card there.
local lastKey: string? = nil
function SpecialCard.enter(layer: Instance, card: any, def: any, at: any, show: () -> ())
	local again = at.key ~= nil and at.key == lastKey
	lastKey = at.key
	if not again then
		Motion.sound(def.sound)
	end
	if again or Motion.level == "reduced" then
		show()
		return
	end
	local color = SpecialCard.color(def)
	local t = Motion.time(if def.quiet then 0.34 else 0.2, false)
	local frame = new("Frame", {
		Name = "SpecialLight",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = at.position,
		Size = UDim2.fromOffset(0, 2),
		BackgroundColor3 = color,
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
		ZIndex = 3,
		Parent = layer,
	}, { Kit.corner(12), Kit.stroke(color:Lerp(Theme.tint.white, 0.35), 2, 0.1) })
	local edge = frame:FindFirstChildOfClass("UIStroke")
	Motion.tween(frame, t, { Size = UDim2.fromOffset(at.width, 2) }, Enum.EasingStyle.Quart)
	task.delay(t, function()
		if not frame.Parent then
			show()
			return
		end
		Motion.tween(frame, t, { Size = UDim2.fromOffset(at.width, at.height), BackgroundTransparency = 0.94 }, Enum.EasingStyle.Quart)
		task.delay(t * 0.75, function()
			show()
			if not frame.Parent then
				return
			end
			-- (what is left of the light goes out over the card; a farewell has no flash)
			if card.Parent and not def.quiet then
				frame.BackgroundTransparency = 0.8
			end
			Motion.tween(frame, 0.3, { BackgroundTransparency = 1 })
			if edge then
				Motion.tween(edge, 0.3, { Transparency = 1 })
			end
			task.delay(0.35, function()
				pcall(function()
					frame:Destroy()
				end)
			end)
		end)
	end)
end

return SpecialCard
