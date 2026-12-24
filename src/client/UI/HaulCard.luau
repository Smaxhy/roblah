--[[
	WHAT YOU WALK OUT WITH (BitLeveling, client): the reward half of the results plate. The owner: "things
	need to feel more rewarding". Nothing is dumped at once: the grade lands like a stamp, the pay counts
	up, each thing you found turns over one after another, and the level bar fills. About three seconds;
	a tap anywhere on it finishes it at once.

		local card = HaulCard.new(parent, clear, { wide, z, order })
		card:step(dt)      every frame (client/UI/CombatHud.step)
		card:finish()      everything as it ends
		card.done          it has all been shown
	clear: server/HunterLive/ClearHaul.view: { grade, parts, par, seconds, streak, record, first,
	       bonus = { grade, streak, first }, haul = { money, crystals, items = { gearId }, xpFrom, xpTo } }
]]
local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local Motion = require(script.Parent.Motion)
local Format = require(script.Parent.Format)
local C, F, T = Theme.colors, Theme.fonts, Theme.tint
local new = Kit.new

local HaulCard = {}
HaulCard.__index = HaulCard
HaulCard.ITEMS = 5 -- (pictures at most; the rest is a number)

local GRADE = { S = T.gold, A = T.orange, B = T.violet, C = T.blue, D = T.silver }
local WORD = { S = "FLAWLESS", A = "GREAT CLEAR", B = "SOLID CLEAR", C = "CLEARED", D = "BARELY" }

local Progression: any = nil
local function levelOf(xp: number): (number, number, number)
	if not Progression then
		Progression = require((game:GetService("ReplicatedStorage") :: any):WaitForChild("LifeSim").Hunter.Progression)
	end
	return Progression.levelOf(xp)
end
local function clock(s: number): string
	return string.format("%d:%02d", math.floor(s / 60), math.floor(s) % 60)
end
local function comma(n: number): string
	local s = tostring(math.floor(n + 0.5))
	while true do
		local a, k = string.gsub(s, "^(-?%d+)(%d%d%d)", "%1,%2")
		s = a
		if k == 0 then
			return s
		end
	end
end
local function text(props: any): TextLabel
	local d: any = { BackgroundTransparency = 1, BorderSizePixel = 0, FontFace = F.uiBold, TextColor3 = C.text, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, Text = "" }
	for k, v in props do
		d[k] = v
	end
	return new("TextLabel", d)
end
local function out(k: number): number
	return 1 - (1 - math.clamp(k, 0, 1)) ^ 3
end

function HaulCard.new(parent: Instance, clear: any, o: any): any
	local z, wide = o.z or 21, o.wide
	local haul = clear.haul or {}
	local self = setmetatable({ t = 0, done = false, beats = {}, clear = clear }, HaulCard)
	local color = GRADE[clear.grade] or C.text
	local root = new("Frame", { Name = "Haul", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = o.order or 4, ZIndex = z, Parent = parent }, { Kit.list(8) })
	self.root = root
	-- a beat: from `at`, for `len` seconds, f(0 to 1); sound at its start
	local function beat(at: number, len: number, f: (number) -> (), sound: string?)
		f(0)
		table.insert(self.beats, { at = at, len = len, f = f, sound = sound })
	end

	-- THE GRADE, stamped, and why
	local head = new("Frame", { Name = "Grade", BackgroundColor3 = T.white, BackgroundTransparency = 0.1, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, if wide then 64 else 54), LayoutOrder = 1, ZIndex = z, Parent = root }, {
		Kit.corner(10),
		new("UIStroke", { Color = color, Transparency = 0.45, Thickness = 1 }),
		new("UIGradient", { Color = ColorSequence.new(color:Lerp(C.panelHi, 0.72), C.panelHi) }),
	})
	local letter = text({ Name = "Letter", Text = clear.grade, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 36, 0.5, 0), Size = UDim2.fromOffset(60, 60), FontFace = F.title, TextSize = if wide then 54 else 44, TextColor3 = color, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = z + 2, Parent = head })
	local scale = new("UIScale", { Scale = 1, Parent = letter })
	text({ Name = "Word", Text = WORD[clear.grade] or "CLEARED", Position = UDim2.fromOffset(74, if wide then 11 else 8), Size = UDim2.new(1, -84, 0, 20), FontFace = F.title, TextSize = 17, TextColor3 = C.text, ZIndex = z + 1, Parent = head })
	local p = clear.parts or {}
	local why = {
		clock(clear.seconds or 0) .. (if clear.record then ", your best yet" elseif (p.time or 0) >= 1 then ", fast" else ""),
		if (p.hits or 0) >= 0.95 then "hardly hit" elseif (p.hits or 0) >= 0.5 then "some hits taken" else "hit hard",
		if (p.falls or 1) >= 1 then nil else "fell once",
	}
	local said = {}
	for i = 1, 3 do
		if why[i] then
			table.insert(said, why[i])
		end
	end
	text({ Name = "Why", Text = table.concat(said, "  ·  "), Position = UDim2.fromOffset(74, if wide then 33 else 28), Size = UDim2.new(1, -84, 0, 18), FontFace = F.uiMedium, TextColor3 = C.sub, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = z + 1, Parent = head })
	beat(0.25, 0.32, function(k)
		letter.TextTransparency = 1 - math.min(1, k * 2)
		scale.Scale = 2.4 - 1.4 * out(k)
	end, "slam")

	-- THE PAY, counting up
	local tiles = {}
	if (haul.money or 0) ~= 0 then
		table.insert(tiles, { "EARNED", haul.money, T.green, function(n)
			return Format.moneyShort(n)
		end })
	end
	table.insert(tiles, { "CRYSTALS", math.max(0, haul.crystals or 0), T.teal, comma })
	local gained = math.max(0, (haul.xpTo or 0) - (haul.xpFrom or 0))
	table.insert(tiles, { "XP", gained, T.gold, comma })
	local row = new("Frame", { Name = "Pay", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 50), LayoutOrder = 2, ZIndex = z, Parent = root })
	for i, tile in tiles do
		local c = new("Frame", { Name = tile[1], BackgroundColor3 = C.panelHi, BackgroundTransparency = 0.15, BorderSizePixel = 0, Position = UDim2.new((i - 1) / #tiles, if i > 1 then 4 else 0, 0, 0), Size = UDim2.new(1 / #tiles, if i > 1 and i < #tiles then -8 else -4, 1, 0), ZIndex = z, Parent = row }, { Kit.corner(8) })
		local n = text({ Name = "Value", Position = UDim2.fromOffset(4, 6), Size = UDim2.new(1, -8, 0, 24), FontFace = F.title, TextSize = 21, TextColor3 = tile[3], TextXAlignment = Enum.TextXAlignment.Center, ZIndex = z + 1, Parent = c })
		text({ Name = "What", Text = tile[1], Position = UDim2.fromOffset(0, 30), Size = UDim2.new(1, 0, 0, 14), TextSize = 12, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = z + 1, Parent = c })
		beat(0.65 + (i - 1) * 0.18, 0.7, function(k)
			n.Text = (if tile[2] > 0 then "+" else "") .. tile[4](tile[2] * out(k))
		end, "tick")
	end
	-- what the bonuses were (in the crystals already)
	local b, words = clear.bonus or {}, {}
	if b.first then
		table.insert(words, string.format("First of this rank +%d", b.first))
	end
	if b.grade then
		table.insert(words, string.format("Grade %s +%d", clear.grade, b.grade))
	end
	if (clear.streak or 0) >= 2 then
		table.insert(words, string.format("%d in a row%s", clear.streak, if b.streak then " +" .. b.streak else ""))
	end
	if #words > 0 then
		local line = text({ Name = "Bonus", Text = table.concat(words, "  ·  "), Size = UDim2.new(1, 0, 0, 16), TextColor3 = T.teal, TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd, LayoutOrder = 3, ZIndex = z, Parent = root })
		beat(1.35, 0.3, function(k)
			line.TextTransparency = 1 - k
		end)
	end

	-- WHAT YOU FOUND, one after another
	local items = haul.items or {}
	local at = 1.6
	if #items > 0 then
		local size = if wide then 68 else 54
		local shelf = new("Frame", { Name = "Items", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, size), LayoutOrder = 4, ZIndex = z, Parent = root }, {
			new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
		})
		for i = 1, math.min(#items, HaulCard.ITEMS) do
			local slot = new("Frame", { Name = "Item", BackgroundTransparency = 1, Size = UDim2.fromOffset(size, size), LayoutOrder = i, ZIndex = z, Parent = shelf })
			local face = new("Frame", { Name = "Face", BackgroundColor3 = C.panelHi, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), ZIndex = z, Parent = slot }, { Kit.corner(10), new("UIStroke", { Color = T.gold, Thickness = 2 }) })
			local last = i == HaulCard.ITEMS and #items > HaulCard.ITEMS
			if last then
				text({ Text = "+" .. (#items - i + 1), Size = UDim2.fromScale(1, 1), FontFace = F.title, TextSize = 20, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = z + 1, Parent = face })
			else
				pcall(function()
					require(script.Parent.ItemPreview).item(face, items[i], { size = UDim2.fromScale(1, 1), zIndex = z + 1 })
				end)
			end
			local flash = new("Frame", { Name = "Flash", BackgroundColor3 = T.white, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = z + 6, Parent = face }, { Kit.corner(10) })
			beat(at, 0.34, function(k)
				-- (it turns over: thin, then wide, and the light goes)
				face.Visible = k > 0
				face.Size = UDim2.fromScale(math.max(0.04, out(k)), 0.85 + 0.15 * out(k))
				flash.BackgroundTransparency = math.clamp(k * 1.2, 0, 1)
			end, if i == 1 then "card" else "pickup")
			at += 0.26
		end
	end

	-- THE LEVEL, filling (through as many as you gained)
	local ok = pcall(function()
		local from, to = haul.xpFrom or 0, haul.xpTo or 0
		local start = levelOf(from)
		local bottom = new("Frame", { Name = "Level", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 26), LayoutOrder = 5, ZIndex = z, Parent = root })
		local left = text({ Name = "Now", Size = UDim2.new(0.5, 0, 0, 16), TextSize = 13, ZIndex = z, Parent = bottom })
		local right = text({ Name = "Next", Position = UDim2.fromScale(0.5, 0), Size = UDim2.new(0.5, 0, 0, 16), TextSize = 12, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = z, Parent = bottom })
		local bar = Kit.bar({ parent = bottom, position = UDim2.fromOffset(0, 19), color = T.gold, height = 6, zIndex = z })
		local seen = start
		beat(at + 0.05, if levelOf(to) > start then 1 else 0.6, function(k)
			local level, into, need = levelOf(from + (to - from) * out(k))
			left.Text = if level > start then string.format("HUNTER LEVEL %d   +%d", level, level - start) else string.format("Hunter Level %d", level)
			left.TextColor3 = if level > start then T.gold else C.text
			right.Text = if need > 0 then string.format("%s XP to level %d", comma(math.max(0, need - into)), level + 1) else "Highest level"
			bar.set(if need > 0 then into / need else 1)
			if level > seen then
				seen = level
				if self.live then
					Motion.sound("statUp")
				end
			end
		end)
	end)
	if not ok then
		warn("[HaulCard] the level bar could not be drawn")
	end
	-- (a tap on it: all of it, now)
	local tap = new("TextButton", { Name = "Skip", AutoButtonColor = false, BackgroundTransparency = 1, Text = "", Size = UDim2.fromScale(1, 1), ZIndex = z + 8, Parent = head })
	tap:SetAttribute("UiSoundsOff", true)
	tap.Activated:Connect(function()
		self:finish()
	end)
	if Motion.reduced() then
		self:finish()
	end
	self.live = true
	return self
end

function HaulCard:step(dt: number)
	if self.done then
		return
	end
	self.t += dt
	local left = false
	for _, b in self.beats do
		if not b.over then
			if self.t >= b.at then
				if not b.begun then
					b.begun = true
					if b.sound and self.live then
						Motion.sound(b.sound)
					end
				end
				local k = math.min(1, (self.t - b.at) / b.len)
				b.f(k)
				b.over = k >= 1
			end
			left = left or not b.over
		end
	end
	if not left then
		self.done = true
	end
end
function HaulCard:finish()
	for _, b in self.beats do
		if not b.over then
			b.f(1)
			b.over = true
		end
	end
	self.done = true
end

return HaulCard
