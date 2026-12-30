--[[
	WHAT YOU JUST PICKED UP (BitLeveling, client): one small line each at the left side, under your
	party, while you're in a Gate: its picture, its name in its rank's colour, how many. The same thing
	again adds to its line; a line goes by itself. No card and no sound of its own, and it takes no
	clicks. And the sum so far, small, in the Gate's corner plate.

		local picks = Pickups.new(hudRoot, { wide, touch, w })
		picks:add({ money, crystals, potions, list })     server/HunterLive/ClearHaul.tick (fx "got")
		picks:mate({ name, item })                        "Kai: Galley Cleaver", what a friend found (fx "mateGot")
		picks:step(dt, partyFrame, waits)                 every frame
		picks:clear()
		Pickups.total(parent, wide) -> frame              Pickups.paint(frame, { money, crystals, items }?)
]]
local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local Format = require(script.Parent.Format)
local C, F, T = Theme.colors, Theme.fonts, Theme.tint
local new = Kit.new

local Pickups = {}
Pickups.__index = Pickups
Pickups.HOLD = 3.4 -- seconds a line stays after the last of it came
Pickups.FADE = 0.5
Pickups.WAIT = 10
Pickups.MOST = 4
Pickups.HIGH = 27

local function label(props: any): any
	local d: any = { BackgroundTransparency = 1, BorderSizePixel = 0, FontFace = F.uiBold, TextColor3 = C.text, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, Text = "" }
	for k, v in props do
		d[k] = v
	end
	return new("TextLabel", d)
end
-- a small mark: money is round, crystals stand on a corner, a thing is a square
local function mark(parent: any, kind: string, size: number, color: Color3): any
	return new("Frame", {
		Name = "Mark", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(size, size), Rotation = if kind == "crystals" then 45 else 0,
		BackgroundColor3 = color, BorderSizePixel = 0, Parent = parent,
	}, { if kind == "money" then Kit.round() else Kit.corner(3) })
end

function Pickups.new(parent: any, o: any): any
	local self = setmetatable({ lines = {}, wide = o.wide == true, most = if o.wide and not o.touch then Pickups.MOST else 3 }, Pickups)
	self.root = new("Frame", {
		Name = "Pickups", BackgroundTransparency = 1, Active = false, Position = UDim2.fromOffset(if o.wide then 16 else 10, 120),
		Size = UDim2.fromOffset(o.w or 186, self.most * (Pickups.HIGH + 3)), Parent = parent,
	}, { Kit.list(3) })
	return self
end
local function paint(line: any)
	line.count.Text = if line.mate then "" else "+" .. (if line.kind == "money" then Format.moneyShort(line.n) else tostring(line.n))
end
function Pickups:one(key: string, kind: string, word: string, n: number, color: Color3, it: any?, mate: boolean?)
	if n <= 0 then
		return
	end
	for _, l in self.lines do
		if l.key == key then
			l.n += n
			l.age = 0
			paint(l)
			return
		end
	end
	while #self.lines >= self.most do
		local old = table.remove(self.lines, 1)
		old.frame:Destroy()
	end
	self.serial = (self.serial or 0) + 1
	local f = new("Frame", { Name = "Pickup", BackgroundColor3 = C.panel, BackgroundTransparency = 0.3, BorderSizePixel = 0, Active = false, Size = UDim2.new(1, 0, 0, Pickups.HIGH), LayoutOrder = self.serial, Parent = self.root }, { Kit.corner(5) })
	f:SetAttribute("Key", key)
	local face = new("Frame", { Name = "Face", BackgroundTransparency = 1, Position = UDim2.fromOffset(3, 3), Size = UDim2.fromOffset(20, 20), Parent = f })
	local drawn = it ~= nil and it.kind == "item" and it.id ~= nil and pcall(function()
		require(script.Parent.ItemPreview).item(face, it.id, { size = UDim2.fromOffset(20, 20), frame = false, tag = false, light = true })
	end)
	if not drawn then
		mark(face, kind, 9, color)
	end
	local line: any = { key = key, kind = kind, n = n, age = 0, frame = f, mate = mate }
	line.name = label({ Name = "Name", Text = word, Position = UDim2.fromOffset(28, 0), Size = UDim2.new(1, if mate then -34 else -72, 1, 0), TextColor3 = color:Lerp(T.white, 0.35), TextTruncate = Enum.TextTruncate.AtEnd, TextWrapped = true, TextSize = 12, Parent = f })
	line.count = label({ Name = "Count", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -7, 0, 0), Size = UDim2.new(0, 44, 1, 0), FontFace = F.title, TextXAlignment = Enum.TextXAlignment.Right, Parent = f })
	paint(line)
	table.insert(self.lines, line)
end
function Pickups:add(d: any)
	self:one("money", "money", "Money", tonumber(d.money) or 0, T.gold)
	self:one("crystals", "crystals", "Crystals", tonumber(d.crystals) or 0, T.teal)
	self:one("potion", "thing", "Potion", tonumber(d.potions) or 0, T.green)
	for _, it in d.list or {} do
		local r = tonumber(it.rank)
		self:one(tostring(it.id or it.name), "thing", tostring(it.name), tonumber(it.n) or 1, if r then Theme.rankColors[math.clamp(math.floor(r), 1, 6)] else C.text, it)
	end
end
-- (theirs, not yours: their name before it, no "+1", and it never adds to your own line)
function Pickups:mate(d: any)
	local it = type(d) == "table" and d.item
	if type(it) == "table" and it.name then
		self:one("mate|" .. tostring(d.name) .. "|" .. tostring(it.id), "thing", tostring(d.name) .. ": " .. tostring(it.name), 1, Theme.rankColors[math.clamp(math.floor(tonumber(it.rank) or 1), 1, 6)], it, true)
	end
end
-- (waits: something else is said where it stands. It comes after that, with all that came meanwhile in it)
function Pickups:step(dt: number, party: any?, waits: boolean?)
	if #self.lines == 0 then
		self.waited = 0
		return
	end
	self.root.Visible = not waits
	if waits then
		self.waited = (self.waited or 0) + dt
		if self.waited > Pickups.WAIT then
			self:clear() -- (old news: the Gate's plate and its last card have the sum)
		end
		return
	end
	self.waited = 0
	-- (under the party, or in its place when you're alone)
	local y = 120
	if party then
		y = party.Position.Y.Offset
		if party.Visible then
			for _, row in party:GetChildren() do
				if row:IsA("GuiObject") then
					y += if row.Name == "Member" then 27 else 18
				end
			end
			y += 6
		end
	end
	if self.root.Position.Y.Offset ~= y then
		self.root.Position = UDim2.fromOffset(self.root.Position.X.Offset, y)
	end
	for i = #self.lines, 1, -1 do
		local l = self.lines[i]
		l.age += dt
		local out = (l.age - Pickups.HOLD) / Pickups.FADE
		if out >= 1 then
			table.remove(self.lines, i)
			l.frame:Destroy()
		else
			local a = math.clamp(out, 0, 1)
			l.frame.BackgroundTransparency = 0.3 + 0.7 * a
			l.name.TextTransparency, l.count.TextTransparency = a, a
		end
	end
end
function Pickups:clear()
	for _, l in self.lines do
		l.frame:Destroy()
	end
	table.clear(self.lines)
end

-- THE SUM SO FAR, small, in the Gate's corner plate
function Pickups.total(parent: any, wide: boolean): any
	local f = new("Frame", {
		Name = "Got", BackgroundTransparency = 1, Visible = false, Parent = parent, LayoutOrder = 9,
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0),
		Size = if wide then UDim2.fromOffset(0, 16) else UDim2.fromOffset(52, 36), AutomaticSize = if wide then Enum.AutomaticSize.X else Enum.AutomaticSize.None,
	}, { if wide then Kit.list(6, Enum.FillDirection.Horizontal) else Kit.list(0) })
	for i, k in { { "money", T.gold }, { "crystals", T.teal }, { "items", C.text } } do
		local cell = new("Frame", { Name = k[1], BackgroundTransparency = 1, Visible = false, LayoutOrder = i, Size = if wide then UDim2.fromOffset(0, 16) else UDim2.new(1, 0, 0, 12), AutomaticSize = if wide then Enum.AutomaticSize.X else Enum.AutomaticSize.None, Parent = f })
		mark(new("Frame", { Name = "At", BackgroundTransparency = 1, Size = UDim2.new(0, 10, 1, 0), Parent = cell }), if k[1] == "items" then "thing" else k[1], 6, k[2] :: any)
		label({ Name = "N", Position = UDim2.fromOffset(12, 0), Size = if wide then UDim2.new(0, 0, 1, 0) else UDim2.new(1, -12, 1, 0), AutomaticSize = if wide then Enum.AutomaticSize.X else Enum.AutomaticSize.None, TextSize = 12, Parent = cell })
	end
	return f
end
function Pickups.paint(f: any, got: any?)
	local any = false
	for _, k in { "money", "crystals", "items" } do
		local n = got and tonumber(got[k]) or 0
		local cell = f:FindFirstChild(k)
		cell.Visible = n > 0
		any = any or n > 0
		cell.N.Text = if k == "money" then Format.moneyShort(n) else tostring(n)
	end
	f.Visible = any
end

return Pickups
