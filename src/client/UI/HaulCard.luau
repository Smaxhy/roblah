--[[
	WHAT YOU WALK OUT WITH (BitLeveling, client): the reward half of the results plate. The owner: "things
	need to feel more rewarding". Nothing is dumped at once: the grade lands like a stamp, the pay counts
	up, each thing you found turns over one after another, and the level bar fills. About three seconds;
	a tap anywhere on it finishes it at once.

		local card = HaulCard.new(parent, clear, { wide, z, order, roomy (a row more for a weapon only this place has) })
		card:step(dt)      every frame (client/UI/CombatHud.step)
		card:finish()      everything as it ends
		card.done          it has all been shown
	clear: server/HunterLive/ClearHaul.view: { few? (one of their first two Gates: no line about bonuses), grade, parts, par, seconds, streak, record, first,
	       bonus = { grade, streak, first, together }, haul = { money, crystals, items = { gearId }, xpFrom, xpTo, want?,
	       list = { { id?, kind, name, rank?, n, better?, wear? } } } }. No grade (you left, or lost it): the
	       haul alone. A thing that beats what you have on (better) has EQUIP on it (UI/PutOn).
	o: most = things shown by name (6), tall = the list scrolls inside this height
]]
local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local Motion = require(script.Parent.Motion)
local Format = require(script.Parent.Format)
local PutOn = require(script.Parent.PutOn) :: any
local C, F, T = Theme.colors, Theme.fonts, Theme.tint
local new = Kit.new

local HaulCard = {}
HaulCard.__index = HaulCard
HaulCard.ITEMS = 6 -- (things shown at most; the rest is a number)

local GRADE = { S = T.gold, A = T.orange, B = T.violet, C = T.blue, D = T.silver }
local LIGHT = 0.3 -- (a third of a bar of Health in a whole Gate: hardly hit)
local WORD = { S = "FLAWLESS", A = "GREAT CLEAR", B = "SOLID CLEAR", C = "CLEARED", D = "BARELY" }

local Progression: any = nil
local function levelOf(xp: number): (number, number, number)
	if not Progression then
		Progression = require((game:GetService("ReplicatedStorage") :: any):WaitForChild("LifeSim").Hunter.Progression)
	end
	return Progression.levelOf(xp)
end
-- (a weapon only this kind of place has: it says so, you can't get it anywhere else)
local Weapons: any = nil
local function kept(id: any): boolean
	if type(id) ~= "string" or string.sub(id, 1, 2) ~= "w_" then
		return false
	end
	if not Weapons then
		Weapons = require((game:GetService("ReplicatedStorage") :: any):WaitForChild("LifeSim").Hunter.Weapons)
	end
	local ok, where = pcall(Weapons.keptBy, id)
	return ok and where ~= nil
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
	local head: any = nil
	if clear.grade then
		head = new("Frame", { Name = "Grade", BackgroundColor3 = T.white, BackgroundTransparency = 0.1, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, if wide then 64 else 54), LayoutOrder = 1, ZIndex = z, Parent = root }, {
			Kit.corner(10),
			new("UIStroke", { Color = color, Transparency = 0.45, Thickness = 1 }),
			new("UIGradient", { Color = ColorSequence.new(color:Lerp(C.panelHi, 0.72), C.panelHi) }),
		})
		local p = clear.parts or {}
		local bars = tonumber(p.bars) or 0 -- (whole bars of Health lost)
		local letter = text({ Name = "Letter", Text = clear.grade, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 36, 0.5, 0), Size = UDim2.fromOffset(60, 60), FontFace = F.title, TextSize = if wide then 48 else 34, TextColor3 = color, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = z + 2, Parent = head })
		local scale = new("UIScale", { Scale = 1, Parent = letter })
		text({ Name = "Word", Text = if clear.grade == "S" and bars > LIGHT then "SUPERB CLEAR" else WORD[clear.grade] or "CLEARED", Position = UDim2.fromOffset(74, if wide then 11 else 8), Size = UDim2.new(1, -84, 0, 20), FontFace = F.title, TextSize = 17, TextColor3 = C.text, ZIndex = z + 1, Parent = head })
		local why = {
			clock(clear.seconds or 0) .. (if clear.record then ", your best yet" elseif (p.time or 0) >= 1 then ", fast" else ""),
			if (p.hits or 0) >= 0.95 and bars <= LIGHT then "hardly hit" elseif (p.hits or 0) >= 0.5 then "some hits taken" else "hit hard",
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
	end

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
		local n = text({ Name = "Value", Position = UDim2.fromOffset(4, 6), Size = UDim2.new(1, -8, 0, 24), FontFace = F.title, TextSize = 22, TextColor3 = tile[3], TextXAlignment = Enum.TextXAlignment.Center, ZIndex = z + 1, Parent = c })
		text({ Name = "What", Text = tile[1], Position = UDim2.fromOffset(0, 30), Size = UDim2.new(1, 0, 0, 14), TextSize = 12, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = z + 1, Parent = c })
		beat(0.65 + (i - 1) * 0.18, 0.7, function(k)
			n.Text = (if tile[2] > 0 then "+" else "") .. tile[4](if k >= 1 then tile[2] else tile[2] * out(k))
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
	if b.together then
		table.insert(words, string.format("Third together +%d", b.together))
	end
	if #words > 0 and not clear.few then
		local line = text({ Name = "Bonus", Text = table.concat(words, "  ·  "), Size = UDim2.new(1, 0, 0, 16), TextColor3 = T.teal, TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd, LayoutOrder = 3, ZIndex = z, Parent = root })
		beat(1.35, 0.3, function(k)
			line.TextTransparency = 1 - k
		end)
	end

	-- THE DOUBLE RANK-UP (Engine/HunterWorld.leapGate): a pip a star, the new ones lighting up, and what is left to do
	local leap = clear.leap
	if type(leap) == "table" and (tonumber(leap.of) or 0) > 0 and not (clear.few and (leap.got or 0) <= 0) then
		local LET = { "E", "D", "C", "B", "A", "S" }
		local full = leap.stars >= leap.of
		local tint = Theme.rankColors[math.clamp(leap.rank, 1, 6)]
		local box = new("Frame", { Name = "Leap", BackgroundColor3 = C.panelHi, BackgroundTransparency = 0.15, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 44), LayoutOrder = 3, ZIndex = z, Parent = root }, { Kit.corner(8), new("UIStroke", { Color = tint, Transparency = if full then 0.1 else 0.6, Thickness = 1 }) })
		text({ Name = "What", Text = if full then "DOUBLE RANK-UP EARNED" else "DOUBLE RANK-UP", Position = UDim2.fromOffset(10, 5), Size = UDim2.new(0.6, -10, 0, 16), TextSize = 13, TextColor3 = if full then tint else C.text, ZIndex = z + 1, Parent = box })
		text({ Name = "Got", Text = (if leap.got > 0 then string.format("+%d   ", leap.got) else "") .. string.format("%d of %d stars", leap.stars, leap.of), Position = UDim2.fromScale(0.5, 0) + UDim2.fromOffset(0, 5), Size = UDim2.new(0.5, -10, 0, 16), TextSize = 13, TextColor3 = T.gold, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = z + 1, Parent = box })
		local track = new("Frame", { Name = "Pips", BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 26), Size = UDim2.new(1, -20, 0, 10), ZIndex = z + 1, Parent = box })
		for i = 1, leap.of do
			local had = i <= leap.stars - leap.got
			local pip = new("Frame", { Name = "Pip", BackgroundColor3 = if had then T.gold else C.sub, BackgroundTransparency = if had then 0 else 0.7, BorderSizePixel = 0, Position = UDim2.new((i - 1) / leap.of, if i > 1 then 2 else 0, 0, 0), Size = UDim2.new(1 / leap.of, if i > 1 then -2 else 0, 1, 0), ZIndex = z + 1, Parent = track }, { Kit.corner(3) })
			if not had and i <= leap.stars then
				beat(1.3 + (i - leap.stars + leap.got) * 0.16, 0.25, function(k)
					pip.BackgroundColor3 = C.sub:Lerp(T.gold, k)
					pip.BackgroundTransparency = 0.7 * (1 - k)
				end, "tick")
			end
		end
		if full then
			text({ Name = "Next", Text = if (leap.stat or 0) < (leap.statOf or 0) then string.format("Train your best stat to %d, and you go straight to %s-rank.", leap.statOf, LET[leap.rank]) else string.format("A letter is waiting at home: straight to %s-rank.", LET[leap.rank]), Position = UDim2.fromOffset(10, 40), Size = UDim2.new(1, -20, 0, 18), TextSize = 12, FontFace = F.uiMedium, TextColor3 = C.text, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = z + 1, Parent = box })
			box.Size = UDim2.new(1, 0, 0, 62)
		end
	end

	-- WHAT YOU FOUND, one after another: its picture, its name, its rank's colour
	local list = haul.list
	if type(list) ~= "table" then
		list = {}
		for _, id in haul.items or {} do
			table.insert(list, { kind = "item", id = id, name = tostring(id), n = 1 })
		end
	end
	local at = 1.6
	if #list > 0 then
		local most = o.most or HaulCard.ITEMS
		local high = if wide then 40 else 36
		-- (two to a row. What beats the thing you have on comes first, on a row of its own: it has EQUIP on it)
		-- (and before that, a weapon only this place has: the prize of a whole story was "and 4 more, in your bag")
		local only, mine, others = {}, {}, {}
		for _, it in list do
			table.insert(if it.id and kept(it.id) then only elseif it.better and it.id and PutOn.go then mine else others, it)
		end
		if #only > 0 and o.roomy then
			most += 2
		end
		list = only
		table.move(mine, 1, #mine, #list + 1, list)
		local first = #list
		table.move(others, 1, #others, #list + 1, list)
		local places = {}
		local row, col = 0, 0
		for i = 1, #list do
			if row >= math.ceil(most / 2) then
				break
			end
			-- (what only this place has takes a row of its own: half of one cut its name and its line)
			local alone = i <= first or (list[i].id ~= nil and kept(list[i].id) == true)
			if alone and col == 1 then
				-- (and the one before it, left alone in its row, takes all of it: no hole beside it)
				places[i - 1].whole = true
				row, col = row + 1, 0
				if row >= math.ceil(most / 2) then
					break
				end
			end
			places[i] = { row = row, col = col, whole = alone }
			if alone or col == 1 then
				row, col = row + 1, 0
			else
				col = 1
			end
		end
		local shown = if #places < #list then #places - 1 else #list
		local tall = (places[#places].row + 1) * (high + 6) - 6
		local cut = o.tall ~= nil and tall > o.tall
		local shelf = new(if cut then "ScrollingFrame" else "Frame", { Name = "Items", BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, if cut then o.tall else tall), LayoutOrder = 4, ZIndex = z, Parent = root })
		if cut then
			shelf.CanvasSize = UDim2.fromOffset(0, tall)
			shelf.ScrollBarThickness = 3
		end
		for i, place in places do
			local it = list[i]
			local rest = i > shown
			local whole = place.whole or #list == 1
			local col = if rest or not it.rank then C.text else Theme.rankColors[math.clamp(math.floor(tonumber(it.rank) or 1), 1, 6)]
			local slot = new("Frame", {
				Name = "Item", BackgroundColor3 = C.panelHi, BackgroundTransparency = 0.15, BorderSizePixel = 0, ZIndex = z, Parent = shelf,
				Position = UDim2.new(place.col * 0.5, place.col * 3, 0, place.row * (high + 6)),
				Size = UDim2.new(if whole then 1 else 0.5, if cut then -5 elseif whole then 0 else -3, 0, high),
			}, { Kit.corner(8), new("UIStroke", { Color = col, Transparency = 0.55, Thickness = 1 }) })
			-- (a lit plate behind its picture: a dark vest on a dark page was a smudge)
			local face = new("Frame", { Name = "Face", BackgroundColor3 = C.sub:Lerp(col, 0.35), BackgroundTransparency = if rest then 1 else 0.5, BorderSizePixel = 0, Position = UDim2.fromOffset(3, 3), Size = UDim2.fromOffset(high - 6, high - 6), ZIndex = z + 1, Parent = slot }, { Kit.corner(8) })
			if rest then
				text({ Name = "Name", Text = string.format("and %d more, in your bag", #list - shown), Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -14, 1, 0), TextWrapped = true, TextColor3 = C.sub, ZIndex = z + 1, Parent = slot })
			else
				-- (a picture that can't be drawn leaves its place in the rank's colour; the name is there)
				local ok = it.kind ~= "part" and pcall(function()
					require(script.Parent.ItemPreview).item(face, if it.kind == "core" then { kind = "core", grade = it.rank } else it.id, { size = UDim2.fromScale(1, 1), frame = false, tag = false, zIndex = z + 1 })
				end)
				if not ok then
					new("Frame", { Name = "Mark", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.45, 0.45), Rotation = 45, BackgroundColor3 = col, BorderSizePixel = 0, ZIndex = z + 1, Parent = face })
				end
				local put = i <= first
				local name = tostring(it.name) .. (if (tonumber(it.n) or 1) > 1 then "  x" .. it.n else "")
				-- (how much better: the second half of what the server says of it, Hunter/Opened.judge)
				local why = if put then string.match(tostring(it.line or ""), "%.%s+(.+)$") else nil
				local own = kept(it.id)
				if own then
					why = "Only this place has it" .. (if why then ".  " .. why else "")
				end
				local label = text({ Name = "Name", Text = name, Position = UDim2.fromOffset(high + 3, 1), Size = UDim2.new(1, if put then -high - 90 else -high - 8, if why then 0.5 else 1, if why then 1 else -2), TextColor3 = col:Lerp(T.white, 0.25), TextSize = if #name > 22 and not put then 12 else 13, TextWrapped = not why, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = z + 1, Parent = slot })
				local line = why and text({ Name = "Line", Text = why, Position = UDim2.new(0, high + 3, 0.5, 0), Size = UDim2.new(1, if put then -high - 90 else -high - 8, 0.5, -2), TextColor3 = if own then T.gold else T.green, FontFace = F.uiMedium, TextSize = 12, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = z + 1, Parent = slot })
				if put then
					local b = PutOn.button({
						it = { id = it.id, wear = it.wear }, size = UDim2.fromOffset(80, high - 8), position = UDim2.new(1, -4, 0.5, 0), anchor = Vector2.new(1, 0.5), textSize = 14, zIndex = z + 7,
						after = function(on: boolean)
							if on then
								it.better, it.on = nil, true
								if line and line.Parent then
									line.Text = "It's on you now."
								end
								if label.Parent then
									Motion.bump(face)
								end
							end
						end,
					})
					b.Parent = slot
				end
			end
			local flash = new("Frame", { Name = "Flash", BackgroundColor3 = T.white, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = z + 6, Parent = slot }, { Kit.corner(8) })
			local full = slot.Size
			beat(at, 0.3, function(k)
				-- (it opens out from its left, and the light goes)
				slot.Visible = k > 0
				slot.Size = UDim2.new(full.X.Scale * math.max(0.1, out(k)), full.X.Offset, 0, high)
				flash.BackgroundTransparency = math.clamp(k * 1.2, 0, 1)
			end, if i == 1 then "card" else "pickup")
			at += 0.2
		end
	end

	-- THE LEVEL, filling (through as many as you gained), and the next big thing on that road (Hunter/Milestones.WANTS)
	local ok = pcall(function()
		local from, to = haul.xpFrom or 0, haul.xpTo or 0
		local start = levelOf(from)
		local bottom = new("Frame", { Name = "Level", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 26), LayoutOrder = 5, ZIndex = z, Parent = root })
		local left = text({ Name = "Now", Size = UDim2.new(0.5, 0, 0, 16), TextSize = 13, ZIndex = z, Parent = bottom })
		local right = text({ Name = "Next", Position = UDim2.fromScale(0.5, 0), Size = UDim2.new(0.5, 0, 0, 16), TextSize = 12, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = z, Parent = bottom })
		local want = type(haul.want) == "table" and tonumber(haul.want.level) and haul.want or nil
		if want then
			left.Size, right.Position, right.Size = UDim2.new(0.42, 0, 0, 16), UDim2.fromScale(0.42, 0), UDim2.new(0.58, 0, 0, 16)
			right.TextColor3 = C.text
		end
		local bar = Kit.bar({ parent = bottom, position = UDim2.fromOffset(0, 19), color = T.gold, height = 6, zIndex = z })
		local seen = start
		beat(at + 0.05, if levelOf(to) > start then 1 else 0.6, function(k)
			local level, into, need = levelOf(from + (to - from) * out(k))
			left.Text = if level > start then string.format("HUNTER LEVEL %d   +%d", level, level - start) else string.format("Hunter Level %d", level)
			left.TextColor3 = if level > start then T.gold else C.text
			right.Text = if want and want.level > level then string.format("Level %d: %s", want.level, tostring(want.text)) elseif need > 0 then string.format("%s XP to level %d", comma(math.max(0, need - into)), level + 1) else "Highest level"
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
	local tap = head and new("TextButton", { Name = "Skip", AutoButtonColor = false, BackgroundTransparency = 1, Text = "", Size = UDim2.fromScale(1, 1), ZIndex = z + 8, Parent = head })
	if tap then
		tap:SetAttribute("UiSoundsOff", true)
		tap.Activated:Connect(function()
			self:finish()
		end)
	end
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

-- THE SAME FACTS IN PLAIN WORDS, for when the drawn one fails: a label and nothing else, so there is
-- nothing in it to go wrong
function HaulCard.plain(parent: Instance, clear: any, o: any): any
	local Gains = require((game:GetService("ReplicatedStorage") :: any):WaitForChild("LifeSim").Hunter.GateGains)
	local lines = Gains.lines(clear and clear.haul, Format.moneyShort, levelOf)
	if #lines == 0 then
		lines[1] = Gains.nothing(clear and clear.haul)
	end
	local l = Instance.new("TextLabel")
	l.Name = "Plain"
	l.BackgroundTransparency = 1
	l.Size = UDim2.new(1, 0, 0, 18 * #lines)
	l.LayoutOrder = (o and o.order) or 5
	l.ZIndex = (o and o.z) or 21
	l.FontFace = F.uiBold
	l.TextSize = 14
	l.TextColor3 = C.text
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextWrapped = true
	l.Text = table.concat(lines, "\n")
	l.Parent = parent
	return { root = l, done = true, step = function() end, finish = function() end }
end
-- the drawn one, or the plain one: never nothing
function HaulCard.make(parent: Instance, clear: any, o: any): any
	local ok, card = pcall(HaulCard.new, parent, clear, o)
	if ok then
		return card
	end
	warn("[HaulCard] " .. tostring(card))
	local half = parent:FindFirstChild("Haul")
	if half then
		half:Destroy()
	end
	return HaulCard.plain(parent, clear, o)
end

return HaulCard
