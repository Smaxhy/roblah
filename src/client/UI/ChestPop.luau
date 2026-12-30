--[[
	WHAT WAS IN IT (BitLeveling, client): the one pop-up for everything you open: a chest, a weapon box, a
	find in a crystal, a prize, a gift. The owner: "also pop ups again of what you get after opening chests".
	The server counts it and sends it as the lid goes (server/Opened, `opened`); client/Notices.opened
	calls this.

		Pop.show(card)     card = shared/Hunter/Opened.card's. While one is up, the next joins it
		Pop.up() -> boolean         Pop.close()         Pop.last (tests)
		Pop.equip = (thing, done) -> ()     the app's own way to put it on

	SAFE: near the middle, a bit above: the best of it big on its rank's colour, name, stars, one line, EQUIP
	when it beats what you wear; the rest and the numbers counting up under it. Until you press it, or a few
	seconds. IN A FIGHT, with monsters near, over a scene or a plate: one small line high on the screen
	(HudSlots.prize: clear of every bar, button and warning), 2.5 seconds, and only EQUIP takes a press.
	A GATE'S RESULTS ARE UP: nothing lies on them. They count the money and the crystals themselves; a thing to
	wear or keep is shown once they are closed.
]]
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UI = script.Parent
local Theme = require(UI.Theme)
local Kit = require(UI.Kit)
local Format = require(UI.Format)
local Motion = require(UI.Motion)
local Vfx = require(UI.Vfx)
local Layers = require(UI:WaitForChild("Layers")) :: any
local Notices = require((UI :: any).Parent:WaitForChild("Notices")) :: any
local HudSlots = require((UI :: any).Parent:WaitForChild("HudSlots")) :: any
local Opened = require((ReplicatedStorage :: any):WaitForChild("LifeSim").Hunter.Opened) :: any
local C, F, T = Theme.colors, Theme.fonts, Theme.tint
local new = Kit.new

local Pop = {}
Pop.SMALL = 2.5 -- seconds in a fight
Pop.BIG = 5 -- and where it's safe,
Pop.EACH = 0.7 -- with this much more for every other thing to read,
Pop.MOST = 9 -- but never longer than this
Pop.NEAR = 60 -- studs: a monster closer than this and it's the small one
Pop.equip = nil :: any
Pop.last = nil :: any
local P: any = nil -- the one that's up: { card, gui, frame, small, untilT, numbers, shown }

local NUMBERS = {
	money = { color = T.gold, line = "Money, straight into your pocket.", say = function(n: number): string
		return "+" .. Format.moneyShort(n)
	end },
	crystals = { color = T.teal, word = "crystal", line = "Crystals, for the Forge: they make your gear stronger." },
	shards = { color = T.teal, word = "mana shard", line = "Mana shards, to change the skills you picked." },
	potions = { color = T.green, word = "potion", line = "A potion, for when a fight goes badly." },
} :: { [string]: any }
local ORDER = { "money", "crystals", "shards", "potions" }
local function say(kind: string, n: number): string
	local d = NUMBERS[kind]
	if d.say then
		return d.say(n)
	end
	return string.format("+%d %s%s", n, d.word, if n == 1 then "" else "s")
end
local function colorOf(it: any, card: any): Color3
	if NUMBERS[it.kind] then
		return NUMBERS[it.kind].color
	end
	return Theme.rankColors[math.clamp(math.floor(tonumber(it.rank) or card.rank or 1), 1, 6)]
end
-- how good it is, 1 to 3: the sound and the burst grow with it
local function grade(first: any): number
	local r = tonumber(first.rank) or 1
	if first.kind == "item" and not first.sold then
		return if r >= 5 or first.shiny or (first.stars or 0) >= 4 then 3 else 2
	end
	return if first.kind == "thing" or (first.kind == "core" and r >= 4) then 2 else 1
end

local function screen(): (number, number)
	local cam = Workspace.CurrentCamera
	local v = cam and cam.ViewportSize
	return if v and v.X > 50 then v.X else 1280, if v and v.Y > 50 then v.Y else 720
end
-- the fight's one line and the spoken one: neither may lie under this
local seen: { [string]: Instance } = {}
local function piece(name: string): any
	local at = seen[name]
	-- (the walk's own screen has them; looked up again only when the last one is gone)
	if not at or not at.Parent then
		local pg = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui") or Players.LocalPlayer:FindFirstChild("PlayerGui")
		local walk = pg and pg:FindFirstChild("HunterCombatHud")
		at = walk and walk:FindFirstChild(name, true)
		seen[name] = at
	end
	return at
end
local function warned(): boolean
	local m = piece("Moment")
	return m ~= nil and m:FindFirstChild("Line") ~= nil
end
local function gate(): boolean
	local ch = Players.LocalPlayer.Character
	return Kit.inCity == true and ch ~= nil and ch:GetAttribute("Dungeon") ~= nil
end
local function danger(): boolean
	local top = Layers.top()
	if top and (top.kind == "results" or top.kind == "scene" or top.kind == "card") then
		return true
	end
	if Notices.occupied("cutscene") then
		return true
	end
	local W = screen()
	if W < HudSlots.COMPACT_UNDER and (warned() or piece("Spoken")) then
		return true -- (a phone: the middle is where the fight speaks)
	end
	if not Kit.inCity then
		return Notices.fighting()
	end
	local ch = Players.LocalPlayer.Character
	if ch and (tonumber(ch:GetAttribute("CombatUntil")) or 0) > Workspace:GetServerTimeNow() then
		return true
	end
	if Pop.near then
		local ok, near = pcall(Pop.near, Pop.NEAR)
		return ok and near == true
	end
	return false
end
Pop.near = nil :: any -- ((studs) -> boolean: is a monster that close? set by client/HunterLive)
Pop.danger = danger

local function text(props: any): any
	local d: any = { BackgroundTransparency = 1, BorderSizePixel = 0, FontFace = F.uiMedium, TextColor3 = C.text, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, Text = "", ZIndex = 5 }
	for k, v in props do
		d[k] = v
	end
	return new("TextLabel", d)
end
-- the thing itself, on its rank's colour
local function picture(parent: any, it: any, card: any, px: number, z: number): any
	local color = colorOf(it, card)
	local f = new("Frame", { Name = "Picture", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Size = UDim2.fromOffset(px, px), ZIndex = z, Parent = parent }, {
		Kit.corner(if px > 60 then 8 else 5), new("UIGradient", { Rotation = 90, Color = ColorSequence.new(C.panelHi:Lerp(color, 0.12), C.panelHi:Lerp(color, 0.62)) }), Kit.stroke(color, if px > 60 then 2 else 1, 0.25),
	})
	local inside = UDim2.fromScale(1, 1)
	local drawn = false
	if it.kind == "item" or it.kind == "core" or it.kind == "part" or it.kind == "crystals" or it.kind == "shards" then
		drawn = pcall(function()
			local ItemPreview = require(UI.ItemPreview) :: any
			local o = { size = inside, frame = false, tag = false, light = px < 60, zIndex = z + 1 }
			if it.kind == "item" then
				ItemPreview.item(f, it.id, o)
			elseif it.kind == "core" then
				ItemPreview.gem(f, "core", it.rank, o)
			else
				ItemPreview.gem(f, if it.kind == "part" then "accessory" else "crystal", card.rank, o)
			end
		end)
	end
	if not drawn then
		if it.kind == "money" then
			-- (a coin: a rim, a face, the sign)
			local coin = new("Frame", { Name = "Coin", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.68, 0.68), BackgroundColor3 = T.gold, BorderSizePixel = 0, ZIndex = z + 1, Parent = f }, { Kit.round() })
			new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.8, 0.8), BackgroundColor3 = T.gold:Lerp(C.panelLo, 0.3), BorderSizePixel = 0, ZIndex = z + 2, Parent = coin }, { Kit.round() })
			text({ Text = "W", Size = UDim2.fromScale(1, 1), FontFace = F.title, TextSize = if px > 60 then 34 else 14, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = z + 3, Parent = coin })
		else
			pcall(function()
				local mark = (require(UI.Emblem) :: any).make(if it.kind == "potions" then "act.heal" else "misc.star", math.floor(px * 0.5), color:Lerp(T.white, 0.3))
				mark.AnchorPoint, mark.Position, mark.Parent = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), f
				Kit.raise(mark, z + 1)
			end)
		end
	end
	return f
end

local function stop()
	if P then
		P.dead = true
		if P.gui then
			P.gui:Destroy()
		end
		P = nil
	end
end
function Pop.close()
	stop()
end
function Pop.up(): boolean
	return P ~= nil
end

local function putOn(it: any, button: any)
	if not Pop.equip or button:GetAttribute("Busy") then
		return
	end
	button:SetAttribute("Busy", true)
	Pop.equip(it, function(ok: boolean?)
		if not button.Parent then
			return
		end
		if ok == false then
			button:SetAttribute("Busy", nil)
			return
		end
		it.better, it.on, it.line = nil, true, "It's on you now."
		button.Text = "ON"
		button.BackgroundColor3 = C.panelHi
		button.TextColor3 = C.text
		Motion.sound("equip")
		if P then
			P.untilT = math.min(P.untilT, os.clock() + 1.2)
		end
	end)
end
local function equipButton(parent: any, it: any, props: any): any
	local p: any = { Name = "Equip", Text = "EQUIP", AutoButtonColor = true, BackgroundColor3 = C.accent, BorderSizePixel = 0, FontFace = F.title, TextSize = 14, TextColor3 = C.onAccent, ZIndex = 8, Parent = parent }
	for k, v in props do
		p[k] = v
	end
	local b = new("TextButton", p, { Kit.corner(5) })
	b.Activated:Connect(function()
		putOn(it, b)
	end)
	return b
end
local function named(it: any, bare: boolean?): string
	-- (bare: its stars stand on a line of their own under it)
	return (if bare and it.stars then (string.gsub(tostring(it.name), "^[★%s]+", "")) else tostring(it.name)) .. (if (it.n or 1) > 1 then " x" .. it.n else "") .. (if it.sold then " (sold)" else "")
end
-- numbers that count up from what the last chest left them at
local function counter(label: any, kind: string, to: number)
	local from = (P.shown and P.shown[kind]) or 0
	label.Text = say(kind, if Motion.reduced() or from == to then to else from)
	table.insert(P.numbers, { label = label, kind = kind, from = from, to = to })
end

local function drawBig(card: any, W: number, H: number, fresh: boolean)
	local wide = W >= HudSlots.COMPACT_UNDER
	local first = Opened.first(card)
	local color = colorOf(first, card)
	local px = if wide then 128 elseif W < 350 then 92 else 104
	local w = if wide then 460 else math.min(366, W - 24)
	local f = new("TextButton", {
		Name = "Chest", AutoButtonColor = false, Text = "", BackgroundColor3 = C.panel, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, if wide then 0.44 else 0.42), Size = UDim2.fromOffset(w, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 3, Parent = P.gui,
	}, { Kit.corner(12), Kit.stroke(color, 1.5, 0.35), Kit.padding(12, 14, 14, 14), Kit.list(10) })
	local scale = new("UIScale", { Scale = if wide then math.clamp(H / 820, 0.8, 1.2) else 1, Parent = f })
	P.frame, P.scale = f, scale
	f.Activated:Connect(stop)
	text({ Name = "Title", Text = string.upper(card.title) .. (if (card.n or 1) > 1 then "  x" .. card.n else ""), Size = UDim2.new(1, 0, 0, 16), FontFace = F.title, TextSize = 14, TextColor3 = C.sub, TextTruncate = Enum.TextTruncate.AtEnd, LayoutOrder = 1, Parent = f })
	local top = new("Frame", { Name = "First", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, px), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2, ZIndex = 4, Parent = f })
	P.picture = picture(top, first, card, px, 4)
	local side = new("Frame", { Name = "Words", BackgroundTransparency = 1, Position = UDim2.fromOffset(px + 14, 0), Size = UDim2.new(1, -(px + 14), 0, px), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 4, Parent = top }, {
		Kit.list(4, nil, nil, Enum.VerticalAlignment.Center),
	})
	local num = NUMBERS[first.kind]
	local name = text({ Name = "Name", Text = if num then "" else named(first, true), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, FontFace = F.title, TextSize = if num then 34 elseif wide then 22 else 17, TextColor3 = color:Lerp(T.white, 0.35), LayoutOrder = 1, Parent = side })
	if num then
		counter(name, first.kind, first.n)
	end
	if first.stars then
		text({ Name = "Stars", RichText = true, Text = (require(UI.WeaponCard) :: any).stars(first.stars, first.shiny), Size = UDim2.new(1, 0, 0, 18), TextSize = 17, LayoutOrder = 2, Parent = side })
	end
	local line = first.line or (num and num.line)
	if line then
		text({ Name = "Line", Text = line, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, TextSize = 13, TextColor3 = if first.better then T.green else C.sub, LayoutOrder = 3, Parent = side })
	end
	if first.better and Pop.equip then
		equipButton(side, first, { Size = UDim2.new(1, 0, 0, if wide then 34 else 44), LayoutOrder = 4 })
	end
	-- the smaller things: the numbers first, then every other thing by its name
	local row: any = nil
	for i, k in ORDER do
		if (card[k] or 0) > 0 and k ~= first.kind then
			row = row or new("Frame", { Name = "Numbers", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 3, ZIndex = 4, Parent = f }, { new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Wraps = true } :: any) })
			local chip = new("Frame", { Name = k, BackgroundColor3 = C.panelLo, BackgroundTransparency = 0.2, BorderSizePixel = 0, Size = UDim2.fromOffset(0, 30), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = i, ZIndex = 4, Parent = row }, { Kit.corner(5), Kit.padding(0, 10, 0, 10) })
			-- (as at the side: a coin is round, a crystal stands on its corner)
			new("Frame", { Name = "Mark", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 5, 0.5, 0), Size = UDim2.fromOffset(10, 10), Rotation = if k == "money" or k == "potions" then 0 else 45, BackgroundColor3 = NUMBERS[k].color, BorderSizePixel = 0, ZIndex = 5, Parent = chip }, { if k == "money" or k == "potions" then Kit.round() else Kit.corner(3) })
			local l = text({ Name = "N", Position = UDim2.fromOffset(18, 0), Size = UDim2.fromOffset(0, 30), AutomaticSize = Enum.AutomaticSize.X, FontFace = F.title, TextSize = 17, TextColor3 = NUMBERS[k].color:Lerp(T.white, 0.25), Parent = chip })
			counter(l, k, card[k])
		end
	end
	local rest = {}
	for _, it in card.list or {} do
		if it ~= first then
			table.insert(rest, it)
		end
	end
	local most = if H < 560 then 4 else 8
	if #rest > 0 then
		local two = #rest > (if wide then 1 else 2) -- (side by side)
		local rowH = if wide then 34 else 44 -- (a phone: its EQUIP under a thumb)
		local grid = new("Frame", { Name = "Rest", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 4, ZIndex = 4, Parent = f }, {
			new("UIGridLayout", { CellSize = UDim2.new(if two then 0.5 else 1, if two then -4 else 0, 0, rowH), CellPadding = UDim2.fromOffset(8, 5), SortOrder = Enum.SortOrder.LayoutOrder }),
		})
		for i, it in rest do
			if i > most or (i == most and #rest > most) then
				text({ Name = "More", Text = string.format("and %d more, in your bag", #rest - i + 1), TextSize = 13, TextColor3 = C.sub, LayoutOrder = i, Parent = grid })
				break
			end
			local cell = new("Frame", { Name = "Thing", BackgroundTransparency = 1, LayoutOrder = i, ZIndex = 4, Parent = grid })
			local thing = picture(cell, it, card, rowH - 2, 5)
			thing.Position = UDim2.fromOffset(0, 1)
			local more = it.better and Pop.equip
			text({ Name = "Name", Text = named(it), Position = UDim2.fromOffset(rowH + 6, 0), Size = UDim2.new(1, -(rowH + 6) - (if more then 72 else 0), 1, 0), FontFace = F.uiBold, TextSize = 13, TextWrapped = true, TextTruncate = Enum.TextTruncate.AtEnd, TextColor3 = colorOf(it, card):Lerp(T.white, 0.45), Parent = cell })
			if more then
				equipButton(cell, it, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(1, 0.5), Size = if wide then UDim2.fromOffset(60, 28) else UDim2.fromOffset(66, 44), TextSize = 13 })
			end
		end
	end
	local g = grade(first)
	if fresh then
		Motion.pop(f, 0.86)
	else
		Motion.bump(P.picture)
	end
	Vfx.burst(P.picture, nil, color, 8 + 7 * g, 60 + 34 * g)
	if g >= 2 then
		Vfx.ring(P.picture, nil, color, 120 + 50 * g, 3)
	end
	if g >= 3 then
		Vfx.burst(P.picture, nil, T.gold, 16, 190)
		Vfx.flash(f, color, 0.25)
	end
end

local function drawSmall(card: any, W: number, H: number, fresh: boolean)
	local first = Opened.first(card)
	local color = colorOf(first, card)
	local canPut = first.better and Pop.equip ~= nil
	local band = piece("Party")
	local at = HudSlots.prize(W, H, { inGate = gate(), city = Kit.inCity == true, touch = P.touch, line = warned(), equip = canPut, party = band ~= nil and band.Visible })
	canPut = canPut and not at.bare
	local f = new("Frame", {
		Name = "Chest", Active = false, BackgroundColor3 = C.panel, BackgroundTransparency = 0.1, BorderSizePixel = 0, Position = UDim2.fromOffset(at.x, at.y), Size = UDim2.fromOffset(at.w, at.h), ZIndex = 3, Parent = P.gui,
	}, { Kit.corner(8), Kit.stroke(color, 1, 0.35) })
	P.frame, P.at = f, at
	local rowH = if at.narrow then 50 else at.h
	local px = if at.narrow then 34 else rowH - 8
	P.picture = picture(f, first, card, px, 4)
	P.picture.Position = UDim2.fromOffset(4, math.floor((rowH - px) / 2))
	local x = px + 12
	local right = if canPut and not at.narrow then 78 else 8
	local num = NUMBERS[first.kind]
	local name = text({ Name = "Name", Text = if num then "" else named(first), Position = UDim2.fromOffset(x, if at.narrow then 2 else 5), Size = UDim2.new(1, -(x + right), 0, if at.narrow then 17 else math.floor(rowH / 2) - 3), FontFace = F.title, TextSize = if num and not at.narrow then 22 elseif at.narrow then 14 else 17, TextTruncate = Enum.TextTruncate.AtEnd, TextColor3 = color:Lerp(T.white, 0.35), Parent = f })
	if num then
		counter(name, first.kind, first.n)
	end
	local bits = {}
	-- (EQUIP says it's better than yours)
	for _, it in card.list or {} do
		if it ~= first then
			table.insert(bits, named(it))
		end
	end
	for _, k in ORDER do
		if (card[k] or 0) > 0 and k ~= first.kind then
			table.insert(bits, say(k, card[k]))
		end
	end
	if #bits == 0 then
		bits[1] = if (card.n or 1) > 1 then card.title .. " x" .. card.n else card.title
	end
	text({ Name = "Rest", Text = table.concat(bits, "  ·  "), Position = UDim2.fromOffset(x, if at.narrow then 19 else math.floor(rowH / 2) + 2), Size = UDim2.new(1, -(x + right), 0, if at.narrow then 28 else 18), FontFace = F.uiBold, TextSize = if at.narrow then 12 else 13, TextWrapped = at.narrow == true, TextYAlignment = Enum.TextYAlignment.Top, TextTruncate = Enum.TextTruncate.AtEnd, Parent = f })
	if canPut then
		equipButton(f, first, if at.narrow then { Position = UDim2.fromOffset(4, rowH), Size = UDim2.new(1, -8, 0, at.h - rowH - 4), TextSize = 13 } else { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(64, rowH - 16) })
	end
	local g = grade(first)
	if not fresh then
		Motion.bump(P.picture)
	end
	Vfx.burst(P.picture, nil, color, 4 + 4 * g, 26 + 12 * g)
end

local function draw(fresh: boolean)
	local W, H = screen()
	if P.frame then
		P.frame:Destroy()
		P.frame = nil
	end
	P.numbers = {}
	P.at = nil
	P.size = Vector2.new(W, H)
	if P.small then
		drawSmall(P.card, W, H, fresh)
	else
		drawBig(P.card, W, H, fresh)
	end
	P.bornAt = os.clock()
	local extra = math.max(0, #(P.card.list or {}) - 1)
	P.untilT = os.clock() + (if P.small then Pop.SMALL else math.min(Pop.MOST, Pop.BIG + Pop.EACH * extra))
end
local function count()
	local a = math.clamp((os.clock() - P.bornAt) / 0.7, 0, 1)
	a = 1 - (1 - a) ^ 3
	for _, n in P.numbers do
		if n.from ~= n.to and n.label.Parent then
			n.label.Text = say(n.kind, math.floor(n.from + (n.to - n.from) * a + 0.5))
		end
	end
end

-- (behind a Gate's results: they are read first)
local waits: any = nil
local function results(): boolean
	local top = Layers.top()
	return top ~= nil and top.kind == "results"
end
local function after(card: any)
	if #(card.list or {}) == 0 then
		return -- (numbers alone: the results have them)
	elseif waits then
		Opened.join(waits, card)
		return
	end
	waits = table.clone(card)
	waits.list = table.clone(card.list)
	task.spawn(function()
		local t0 = os.clock()
		while results() and os.clock() - t0 < 180 do
			task.wait(0.25)
		end
		local held = waits
		waits = nil
		Pop.show(held)
	end)
end

function Pop.show(card: any)
	if results() then
		after(card)
		return
	end
	local fresh = P == nil or P.gui.Parent == nil
	if fresh then
		stop()
		local gui = Instance.new("ScreenGui")
		gui.Name = "ChestPop"
		gui.ResetOnSpawn = false
		gui.IgnoreGuiInset = true
		gui.DisplayOrder = 53 -- (over the walk, a window, a plate and the mod button; under a scene)
		gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
		local touch = false
		pcall(function()
			touch = game:GetService("UserInputService").TouchEnabled
		end)
		P = { card = table.clone(card), gui = gui, small = danger(), shown = {}, touch = touch }
		P.card.list = table.clone(card.list or {})
	else
		-- (the last one is still up: this one is added to it)
		P.shown = {}
		for _, k in ORDER do
			P.shown[k] = P.card[k] or 0
		end
		Opened.join(P.card, card)
		P.small = danger()
	end
	Pop.last = P.card
	local me = P
	local ok, err = pcall(draw, fresh)
	if not ok then
		stop()
		error(err)
	end
	Motion.sound("chest" .. grade(Opened.first(P.card)))
	if fresh then
		task.spawn(function()
			while P == me and not me.dead do
				task.wait()
				if P ~= me or not me.gui.Parent then
					break
				end
				local now = os.clock()
				count()
				if now >= me.untilT then
					stop()
				elseif now >= (me.lookAt or 0) then
					me.lookAt = now + 0.1
					if results() then
						local held = me.card
						stop()
						after(held)
						break
					end
					local W, H = screen()
					-- (a fight came to you while it was up: it gets out of the way; a warning takes its place)
					local moved = me.small and me.at ~= nil and me.at.line ~= warned()
					if (not me.small and danger()) or moved or me.size.X ~= W or me.size.Y ~= H then
						local left = me.untilT
						for _, k in ORDER do
							me.shown[k] = me.card[k] or 0
						end
						me.small = me.small or danger()
						if not pcall(draw, false) then
							stop()
						elseif moved then
							me.untilT = left
						end
					end
				end
			end
			if P == me then
				stop()
			end
		end)
	end
end

return Pop
