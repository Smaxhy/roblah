--[[
	THE GEAR PAGE (BitLeveling): your character in the middle, everything it can wear around it.
		GearPage.page(ctx, content, refresh, layer)     the Gear tab of the life sheet (UI/Sheets)

	WORN    weapon and head side on the left, armour and hands on the right, back, cape, boots,
	        charm and ride under the figure. Tap a place: what is in it, what it does, what it
	        asks of you, and what your bag has for that place.
	BAG     every weapon and piece you own, with pictures; tap one to read it, equip it or sell it.
	SETS    what all of it gives, the sets with their steps, and three saved loadouts.
	SKILLS  what the weapon in your hand teaches.
	SHOPS   the shop, the Jeweller, the Forge, and where pieces come from.

	Every number and sentence is the server's (life.gear, life.stash, life.wearables, hwBuild);
	every button is an action that was there before (ctx.actions).
]]
local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Format = require(script.Parent:WaitForChild("Format"))
local Emblem = require(script.Parent:WaitForChild("Emblem"))
local AvatarView = require(script.Parent:WaitForChild("AvatarView"))
local Arsenal = require(script.Parent:WaitForChild("Arsenal")) :: any
local ItemPreview = require(script.Parent:WaitForChild("ItemPreview")) :: any
local WeaponCard = require(script.Parent:WaitForChild("WeaponCard")) :: any
local HunterUi = require(script.Parent:WaitForChild("HunterUi"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Tip = require(script.Parent:WaitForChild("Tip")) :: any
local C, F = Theme.colors, Theme.fonts
local new = Kit.new
-- (a place's word under its sign has 48 to 60 px)
local SHORT: { [string]: string } = { shoulders = "Pads", chest = "Rig" }

local GearPage = {}

local SIDE = {
	left = { "weapon", "head", "face", "neck", "ear", "ear2" },
	right = { "armor", "hands", "wrists", "waist", "ring", "ring2" },
}
local SLOT: { [string]: any } = {
	weapon = { name = "Weapon", icon = "misc.fight" },
	armor = { name = "Armor", icon = "slot.armor" },
	charm = { name = "Charm", icon = "slot.charm" },
	ride = { name = "Ride", icon = "act.bike" },
	home = { name = "Home", icon = "act.house" },
}
-- (each place worn has a mark of its own: UI/Emblem "slot.<kind>")
local function slotIcon(kind: string): string
	return "slot." .. kind
end
local GRADE = { E = 1, D = 2, C = 3, B = 4, A = 5, S = 6, SYSTEM = 7 } -- (the last: a weapon above S, Hunter/Weapons.OVER)

-- where you were: the page is drawn again after every change (and the next time you open it)
local at = { part = "worn", slot = "weapon", item = nil :: string?, filter = "all", odds = false }
local did: string? = nil -- (what the last thing put on did in these hands: the server's one line)
local stats: any = nil -- (hwBuild's values, for what a weapon asks)

local function can(ctx: any, name: string): boolean
	return ctx.actions[name] ~= nil
end

function GearPage.page(ctx: any, content: any, refresh: () -> (), layer: Instance)
	local said = did
	did = nil -- (said once)
	local function tell(res: any)
		did = if type(res) == "table" and type(res.did) == "string" then res.did else nil
		refresh()
	end
	for _, c in content:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	local life = ctx.state.life
	local W = life.wearables or { slots = {}, wardrobe = {}, sets = {}, totals = {}, synergies = {}, odds = {} }
	local setNames = (ctx.info and ctx.info.gearSets) or {}
	-- (its size in this screen's own pixels: a UIScale over it, or a window still opening, is
	-- taken out by measuring a probe beside it)
	local probe = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(100, 1), Parent = content })
	local scale = if probe.AbsoluteSize.X > 0 then probe.AbsoluteSize.X / 100 else 1
	probe:Destroy()
	local width = Kit.sizeOf(content).X / scale -- (also in the moment before it is laid out)
	local wide = width >= 700
	local scroller = content:FindFirstAncestorWhichIsA("ScrollingFrame")
	-- (a sheet is as tall as what it holds: the room there could be, not the room there is)
	local most = scroller and tonumber(scroller:GetAttribute("Full"))
	local room = if scroller then (most or Kit.sizeOf(scroller).Y / scale) - (if wide then 70 else 134) else 430
	local H = math.clamp(room, 400, 580)

	-- ── what there is ──
	local places: { [string]: any } = {}
	local order: { string } = {}
	local function place(id: string, name: string?, icon: string?, item: any?)
		if places[id] then
			places[id].item = places[id].item or item
			return
		end
		local d = SLOT[id] or {}
		places[id] = { id = id, name = name or d.name or id, icon = icon or d.icon or "misc.star", item = item, wear = false }
		table.insert(order, id)
	end
	local wearSlots: { [string]: boolean } = {}
	for _, s in W.slots do
		wearSlots[s.id] = true
	end
	for _, id in (ctx.info and ctx.info.gearSlots) or { "weapon", "armor" } do
		if not wearSlots[id] then
			place(id)
		end
	end
	for _, g in life.gear or {} do
		if places[g.slot] then
			places[g.slot].item = g
		elseif not wearSlots[g.slot] then
			place(g.slot, nil, nil, g)
		end
	end
	for _, s in W.slots do
		place(s.id, s.name, slotIcon(s.kind), s.item)
		places[s.id].wear = true
		places[s.id].kind = s.kind
		places[s.id].canHide, places[s.id].hidden = s.canHide == true, s.hidden == true
	end
	-- the bag: the stash and the wardrobe as one
	local bag: { any } = {}
	for _, it in life.stash or {} do
		table.insert(bag, { id = it.id, item = it, wear = false, place = it.slot })
	end
	for _, it in W.wardrobe or {} do
		table.insert(bag, { id = it.id, item = it, wear = true, place = it.kind })
	end
	table.sort(bag, function(a, b)
		if a.wear ~= b.wear then
			return not a.wear
		end
		local ga, gb = GRADE[a.item.grade or "E"] or 0, GRADE[b.item.grade or "E"] or 0
		if ga ~= gb then
			return ga > gb
		end
		local ra, rb = Arsenal.rarity(a.item.rarity).rank, Arsenal.rarity(b.item.rarity).rank
		if ra ~= rb then
			return ra > rb
		end
		return tostring(a.item.name) < tostring(b.item.name)
	end)
	local function forPlace(p: any): { any }
		local out = {}
		for _, e in bag do
			if e.wear == p.wear and e.place == (if p.wear then p.kind else p.id) then
				table.insert(out, e)
			end
		end
		return out
	end
	local function unmet(item: any?): boolean
		if not item or not stats or string.sub(tostring(item.id), 1, 2) ~= "w_" then
			return false
		end
		local _, met = Arsenal.asks(item.id, stats)
		return met == false
	end

	-- ── one thing's picture on a tile ──
	local function tile(o: any): TextButton
		local item = o.item
		local r = Arsenal.rarity(item and item.rarity)
		local id = item and tostring(item.id) or ""
		local drawn = item ~= nil and ItemPreview.has(id)
		local lv = item and type(item.level) == "table" and item.level.level
		local t, picture = Kit.itemTile({
			parent = o.parent, name = o.name, size = o.px, order = o.order, position = o.position, zIndex = 3,
			empty = item == nil, color = r.color, icon = if drawn then nil else o.icon,
			letter = item and item.grade, note = if item == nil then o.label elseif lv then "Lv " .. tostring(lv) else nil,
			warn = item ~= nil and (item.canWear == false or unmet(item)), selected = o.selected, onClick = o.onClick,
		})
		if o.better then
			-- (stronger than the one in your hand)
			new("Frame", { Name = "Better", BackgroundColor3 = C.good, BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 4), Size = UDim2.fromOffset(16, 16), ZIndex = 6, Parent = t }, {
				new("UICorner", { CornerRadius = UDim.new(1, 0) }),
				new("TextLabel", { Name = "Up", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "+", FontFace = F.title, TextSize = 14, TextColor3 = C.panelLo, ZIndex = 7 }),
			})
		end
		if drawn then
			ItemPreview.lazy(picture, id, { size = UDim2.fromScale(1, 1), frame = false, tag = false, zIndex = 5 })
		end
		return t
	end

	-- ── one thing, read in full ──
	local function facts(card: Frame, item: any, icon: string, slotName: string)
		local r = Arsenal.rarity(item.rarity)
		local id = tostring(item.id)
		local z = 4
		local stage = new("Frame", { Name = "Stage", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ClipsDescendants = true, Size = UDim2.new(1, 0, 0, if wide then 142 else 112), LayoutOrder = 1, ZIndex = z, Parent = card }, {
			Kit.corner(8),
			Kit.stroke(r.color, 1, 0.5),
			new("UIGradient", { Rotation = 90, Color = ColorSequence.new(C.panelLo:Lerp(r.color, 0.06), C.panelLo:Lerp(r.color, 0.4)) }),
		})
		-- (a soft light behind it, brighter for a rarer one)
		for i, w in { 1.5, 1 } do
			new("Frame", { Name = "Glow" .. i, BackgroundColor3 = r.color, BackgroundTransparency = 0.93 - 0.012 * math.min(5, r.rank or 1), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(w * 0.8, 0, w * 0.8, 0), SizeConstraint = Enum.SizeConstraint.RelativeYY, ZIndex = z, Parent = stage }, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
		end
		if ItemPreview.has(id) then
			ItemPreview.lazy(stage, id, { size = UDim2.fromScale(1, 1), frame = false, tag = false, spin = true, zIndex = z + 1 })
		else
			local mark = Emblem.make(icon, 54, r.color:Lerp(Color3.new(1, 1, 1), 0.2))
			mark.AnchorPoint, mark.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
			mark.Parent = stage
			Kit.raise(mark, z + 1)
		end
		local function line(name: string, text: string, o: number, size: number, color: Color3, face: any?)
			Kit.text({ Name = name, Text = text, LineHeight = 1.15, FontFace = face or F.uiMedium, TextSize = size, TextColor3 = color, LayoutOrder = o, ZIndex = z, Parent = card })
		end
		line("ItemName", Format.escape(item.name or "?"), 2, 18, C.text, F.title)
		local lv = type(item.level) == "table" and item.level
		line("Rarity", (if item.grade then item.grade .. "-grade " else "") .. r.name .. "  ·  " .. slotName .. (if lv and lv.level then "  ·  level " .. tostring(lv.level) .. (if (lv.bonus or 0) > 0 then string.format(" (+%s%% power)", tostring(lv.bonus)) else "") else ""), 3, 13, r.color)
		local enchants = WeaponCard.enchantsOf(item.id)
		if #enchants > 0 then
			local chips = WeaponCard.chips(card, enchants, { order = 6, size = UDim2.new(1, 0, 0, 18), textSize = 12 })
			if chips then
				chips.ZIndex = z
			end
		end
		local buff = WeaponCard.buffOf(item.id)
		if buff then
			WeaponCard.buffLine(card, buff, { order = 7, zIndex = z })
		end
		WeaponCard.buffLine(card, WeaponCard.winged(item.id), { order = 7, zIndex = z, name = "Winged" })
		local effect = if buff then WeaponCard.withoutBuff(item.effect, buff) else item.effect
		if effect and effect ~= "" then
			-- (one thing a line: what it gives, then what its enchants do. What it needs and grows
			-- with has lines of its own under these)
			local isWeapon = string.sub(id, 1, 2) == "w_"
			local gives, magic = {}, {}
			local main, enchanted = string.match(effect, "^(.-)%s*Enchanted:%s*(.*)$")
			for piece in string.gmatch(string.gsub(string.gsub(main or effect, "%. ", "\n"), "; ", "\n") .. "\n", "(.-)\n") do
				local t = string.gsub(piece, "[%.%s]+$", "")
				if t ~= "" and not (isWeapon and (string.sub(t, 1, 9) == "Scales on" or string.sub(t, 1, 6) == "Needs ")) then
					table.insert(gives, t)
				end
			end
			for piece in string.gmatch(string.gsub(enchanted or "", "; ", "\n") .. "\n", "(.-)\n") do
				local t = string.gsub(piece, "[%.%s]+$", "")
				if t ~= "" then
					table.insert(magic, t)
				end
			end
			if #gives > 0 then
				line("Effect", Format.escape(table.concat(gives, "\n")), 8, 14, if item.synergyOn then C.accentHi else C.text)
			end
			if #magic > 0 then
				line("Magic", Format.escape(table.concat(magic, "\n")), 9, 13, C.sub)
			end
		end
		local how = if string.sub(id, 1, 2) == "w_" then WeaponCard.fightsWith(item.id) else nil
		if how then
			line("How", how, 10, 13, C.sub)
		end
		local asks, met = Arsenal.asks(item.id, stats)
		if asks then
			line("Asks", asks, 11, 13, if met then C.sub else C.crimsonHi)
		end
		if item.canWear == false then
			line("Why", item.why or "Not yet.", 4, 13, C.crimsonHi)
		end
		local setName = item.setName or (item.set and setNames[item.set])
		if setName then
			local worn = ""
			for _, st in W.sets or {} do
				if st.name == setName then
					worn = string.format(", %d of %d on", st.worn, st.of)
				end
			end
			line("Set", "Part of " .. Format.escape(setName) .. worn, 12, 13, C.sub)
		end
	end
	-- (a weapon's one number, big, and how it stands to the one in your hand)
	local function powerRow(card: Frame, id: string, wornId: string?)
		local say, better = WeaponCard.compare(id, wornId)
		local power, rest = string.match(say or "", "^Power (%S+)%s*(.*)$")
		if not power then
			return
		end
		rest = string.gsub(rest, "^·%s*", "")
		local f = new("Frame", { Name = "Compare", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 32), LayoutOrder = 4, ZIndex = 4, Parent = card }, { Kit.list(8, Enum.FillDirection.Horizontal, nil, Enum.VerticalAlignment.Center) })
		new("TextLabel", { Name = "Power", BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 1, 0), Text = power, FontFace = F.title, TextSize = 28, TextColor3 = C.text, LayoutOrder = 1, ZIndex = 4, Parent = f })
		new("TextLabel", { Name = "Word", BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 1, 0), Text = if rest == "" then "power" else "power,  " .. rest, FontFace = F.uiBold, TextSize = 13, TextColor3 = if rest ~= "" and better == true then C.good elseif better == false then C.crimsonHi else C.sub, LayoutOrder = 2, ZIndex = 4, Parent = f })
	end
	local function buttonsFor(card: Frame, list: { any })
		local f = new("Frame", { Name = "Buttons", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 40), LayoutOrder = 5, ZIndex = 4, Parent = card }) -- (over the small print: it never has to be scrolled to)
		for i, b in list do
			Kit.button({ name = b.name, text = b.text, plain = true, style = b.style or "secondary", textSize = 14, position = UDim2.new((i - 1) / #list, if i > 1 then 4 else 0, 0, 0), size = UDim2.new(1 / #list, if #list > 1 then -4 else 0, 1, 0), zIndex = 5, enabled = b.enabled ~= false, parent = f, onClick = b.onClick }).Parent = f
		end
	end
	local function takeOn(e: any): any
		return { name = "Equip", text = if e.wear then "Wear" else "Equip", style = "primary", enabled = e.item.canWear ~= false, onClick = function()
			at.item = nil
			if e.wear then
				ctx.actions.wear("wearEquip", { id = e.id }, tell)
			else
				ctx.actions.equipGear(e.id, tell)
			end
		end }
	end
	local function sell(e: any): any?
		if not e.item.value then
			return nil
		end
		return { name = "Sell", text = "Sell for " .. Format.moneyShort(e.item.value), onClick = function()
			at.item = nil
			if e.wear then
				ctx.actions.wear("wearSell", { id = e.id }, refresh)
			else
				ctx.actions.sellGear(e.id, refresh)
			end
		end }
	end
	local function detailCard(parent: Instance, o: number): Frame
		return new("Frame", { Name = "Detail", BackgroundColor3 = C.panelHi, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = o, ZIndex = 3, Parent = parent }, {
			Kit.corner(8),
			Kit.padding(10, 12, 12, 12),
			Kit.list(6),
		})
	end

	-- ── the page ──
	local draw: () -> ()
	local parts = { { "worn", "Worn" }, { "bag", string.format("Bag %d", #bag) }, { "sets", "Sets" }, { "skills", "Skills" }, { "shops", "Shops" } }
	local page: Frame
	local function clearPage()
		for _, c in content:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		Kit.segments({ parent = content, name = "GearParts", order = 1, zIndex = 3, items = parts, at = at.part, onPick = function(id)
			at.part, at.item = id, nil
			draw()
		end })
		page = new("Frame", { Name = "Page_" .. at.part, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2, ZIndex = 2, Parent = content })
	end
	-- a page of two sides (a laptop): the left one its own height, the right one a card that
	-- scrolls by itself; on a phone the card stands under (or over) the rest
	local function sides(rightW: number, cardFirst: boolean?): (Frame, Instance)
		if not wide then
			Kit.list(10).Parent = page
			local left = new("Frame", { Name = "Left", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2, ZIndex = 2, Parent = page })
			local right = new("Frame", { Name = "Right", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = if cardFirst then 1 else 3, ZIndex = 2, Parent = page }, { Kit.list(8) })
			return left, right
		end
		local left = new("Frame", { Name = "Left", BackgroundTransparency = 1, Size = UDim2.new(1, -rightW - 14, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 2, Parent = page })
		local right = new("ScrollingFrame", { Name = "Right", BackgroundTransparency = 1, BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromOffset(rightW, H), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 3, ScrollBarImageColor3 = C.strokeHi, ZIndex = 2, Parent = page }, { Kit.list(8), Kit.padding(0, 6, 0, 0) })
		return left, right
	end

	-- WORN
	local function wornPage()
		local left, right = sides(300)
		local foot = {}
		for _, id in order do
			if not table.find(SIDE.left, id) and not table.find(SIDE.right, id) then
				table.insert(foot, id)
			end
		end
		local leftW = if wide then width - 314 else width
		local gap = if wide then 8 else 6
		-- (who you are stands over the picture, what you are made of under it: nothing lies on you)
		local plateH, stripH = 50, 48
		local px = if wide then math.floor(math.min(84, (H - plateH - gap * 5) / 6)) else math.floor(math.clamp((width - 8) / 6.3, 50, 56))
		local tall = px * 6 + gap * 5
		local midW = leftW - 2 * (px + 14)
		-- (a phone: the last row gets the whole width, so its places are as big as the others and
		-- have room for their names)
		-- (never smaller than 48: more places make another row, not smaller pictures)
		local footW = if wide then midW else leftW
		local perRow = math.max(1, math.min(#foot, math.floor((footW + gap) / ((if wide then math.min(px, 60) else px) + gap))))
		local footRows = math.ceil(#foot / perRow)
		local fpx = math.floor(math.min(px, (footW - gap * (perRow - 1)) / perRow))
		local footH = footRows * (fpx + gap)
		local figureH = if wide then tall - footH else tall
		local all = if wide then tall else tall + footH
		local slots = new("Frame", { Name = "WornSlots", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, all), LayoutOrder = 2, ZIndex = 2, Parent = left })
		Kit.list(6).Parent = left
		local plate = new("Frame", { Name = "NamePlate", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, plateH - 6), LayoutOrder = 1, ZIndex = 2, Parent = left })
		local figure = AvatarView.new(ctx, { size = UDim2.fromOffset(midW, figureH - stripH), framing = "full", chart = true, zIndex = 2 })
		-- (the place you stand in: your class's crest behind you, blue light coming up from the floor. The class's
		-- own colour stays on the crest and the edge: washed over navy, a warm one turned the stage brown)
		local class = HunterUi.lifeClass(life)
		local def = class and Theme.classes[string.lower(class)]
		local tint = if def then Theme.classColor(class) else C.accent
		local floor = new("Frame", { Name = "Floor", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ClipsDescendants = true, Position = UDim2.fromOffset(px + 14, 0), Size = UDim2.new(1, -2 * (px + 14), 0, figureH), ZIndex = 1, Parent = slots }, {
			Kit.corner(8),
			Kit.stroke(tint, 1, 0.7),
			new("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, C.panelLo), ColorSequenceKeypoint.new(0.55, C.panel:Lerp(C.accent, 0.1)), ColorSequenceKeypoint.new(1, C.panelHi:Lerp(C.accent, 0.4)) }) }),
		})
		local crest = if def then HunterUi.classIcon(class, math.floor(math.min(figureH, midW) * 0.92), C.panelHi:Lerp(C.accent, 0.12):Lerp(tint, 0.16)) else Emblem.make("tab.you", math.floor(figureH * 0.5), C.panelLo:Lerp(tint, 0.2))
		crest.AnchorPoint, crest.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.42)
		crest.Parent = floor
		figure.frame.BackgroundTransparency = 1
		figure.frame.Position = UDim2.fromOffset(px + 14, 0)
		figure.frame.Size = UDim2.new(1, -2 * (px + 14), 0, figureH - stripH)
		figure.frame.Parent = slots
		figure:set(life.appearance)
		-- (who you are: your name, your rank and your class)
		do
			local tag = new("Frame", { Name = "Words", BackgroundTransparency = 1, Position = UDim2.fromOffset(2, 0), Size = UDim2.new(1, if wide then -124 else -110, 0, 44), ZIndex = 5, Parent = plate })
			new("TextLabel", { Name = "Who", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 22), Text = (tostring(life.first or "") .. " " .. tostring(life.last or "")), FontFace = F.title, TextSize = if wide then 22 else 17, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 5, Parent = tag })
			local rank = HunterUi.lifeRank(life)
			local rx = 0
			if rank then
				local badge = HunterUi.rankBadge(rank, 18)
				badge.Position = UDim2.fromOffset(0, 24)
				badge.Parent = tag
				Kit.raise(badge, 5)
				rx = 24
			end
			new("TextLabel", { Name = "What", BackgroundTransparency = 1, Position = UDim2.fromOffset(rx, 24), Size = UDim2.new(1, -rx, 0, 18), Text = (if rank and wide then Theme.rankLetters[rank] .. "-rank " else "") .. (if def then def.name else "No class yet"), FontFace = F.uiBold, TextSize = 13, TextColor3 = tint:Lerp(C.text, 0.25), TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 5, Parent = tag })
		end
		-- (and what you are made of, at your feet: every stat, one line)
		local S = ctx.info and ctx.info.stats
		if S and S.order and type(life.stats) == "table" then
			local strip = new("Frame", { Name = "StatStrip", BackgroundColor3 = C.panelLo, BackgroundTransparency = 0.18, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -4), Size = UDim2.new(1, -8, 0, 40), ZIndex = 5, Parent = floor }, { Kit.corner(8) })
			for i, key in S.order do
				local d = S.defs[key] or {}
				local cell = new("Frame", { Name = "Stat_" .. key, BackgroundTransparency = 1, Position = UDim2.fromScale((i - 1) / #S.order, 0), Size = UDim2.fromScale(1 / #S.order, 1), ZIndex = 5, Parent = strip })
				new("TextLabel", { Name = "Value", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 4), Size = UDim2.new(1, 0, 0, 19), Text = tostring(math.floor(tonumber(life.stats[key]) or 0)), FontFace = F.title, TextSize = if wide then 17 else 14, TextColor3 = C.text, ZIndex = 5, Parent = cell })
				new("TextLabel", { Name = "Short", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 22), Size = UDim2.new(1, 0, 0, 14), Text = string.upper(string.sub(tostring(d.short or d.name or key), 1, 3)), FontFace = F.display, TextSize = 12, TextColor3 = C.sub, ZIndex = 5, Parent = cell })
			end
		end
		local tiles: { [string]: any } = {}
		local show: () -> ()
		local function put(id: string, x: number, y: number, size: number, from: number?)
			local p = places[id]
			if not p then
				return
			end
			tiles[id] = tile({ parent = slots, name = "Slot_" .. id, px = size, position = UDim2.new(from or 0, x, 0, y), item = p.item, icon = p.icon, label = if px >= 50 and fpx >= 50 then SHORT[id] or p.name else nil, selected = at.slot == id, onClick = function()
				local was = tiles[at.slot]
				if was then
					Kit.pickTile(was, false, Arsenal.rarity(places[at.slot].item and places[at.slot].item.rarity).color)
				end
				at.slot = id
				Kit.pickTile(tiles[id], true)
				show()
			end })
		end
		for i, id in SIDE.left do
			put(id, 0, (i - 1) * (px + gap), px)
		end
		for i, id in SIDE.right do
			put(id, -px, (i - 1) * (px + gap), px, 1)
		end
		for i, id in foot do
			local line = (i - 1) // perRow
			local n = math.min(perRow, #foot - line * perRow)
			local rowW = n * fpx + (n - 1) * gap
			put(id, -rowW / 2 + ((i - 1) % perRow) * (fpx + gap), all - footH + gap + line * (fpx + gap), fpx, 0.5)
		end
		-- the sets you have started: how many pieces, and what they give. A press opens the Sets page
		local begun = {}
		for _, st in W.sets or {} do
			if (st.worn or 0) > 0 then
				table.insert(begun, st)
			end
		end
		table.sort(begun, function(a, b)
			return a.worn > b.worn
		end)
		if #begun > 0 then
			for i = 1, math.min(#begun, if wide then 2 else 3) do
				local st = begun[i]
				local now, nextUp = nil, nil
				for _, tr in st.tiers or {} do
					if tr.on then
						now = tr
					elseif not nextUp then
						nextUp = tr
					end
				end
				Kit.row({ parent = left, name = "SetOn_" .. tostring(st.id), order = 10 + i, title = Format.escape(st.name), value = string.format("%d of %d", st.worn, st.of), sub = if now then Format.escape(now.desc) elseif nextUp then string.format("%d on: ", nextUp.n) .. Format.escape(nextUp.desc) else nil, onClick = function()
					at.part, at.item = "sets", nil
					draw()
				end })
			end
		end
		-- the place you tapped
		show = function()
			for _, c in right:GetChildren() do
				if c:IsA("GuiObject") then
					c:Destroy()
				end
			end
			-- (one press instead of eighteen: every place gets the best piece you own for it)
			if (tonumber(W.best) or 0) > 0 then
				Kit.button({ name = "WearBest", text = if W.best == 1 then "Put on 1 better piece" else string.format("Put on %d better pieces", W.best), plain = true, style = "primary", textSize = 14, size = UDim2.new(1, 0, 0, 40), order = 0, zIndex = 4, onClick = function()
					ctx.actions.wear("wearBest", { id = "all" }, tell)
				end }).Parent = right
			end
			local p = places[at.slot] or places.weapon or places[order[1]]
			if not p then
				return
			end
			local card = detailCard(right, 1)
			if p.item then
				facts(card, p.item, p.icon, p.name)
				if p.id == "weapon" then
					powerRow(card, p.item.id)
				end
				local list = { { name = "TakeOff", text = "Take off", onClick = function()
					if p.wear then
						ctx.actions.wear("wearRemove", { slot = p.id }, tell)
					else
						ctx.actions.dropGear(p.id, refresh)
					end
				end } }
				if p.id == "weapon" and can(ctx, "openForge") then
					table.insert(list, 1, { name = "Forge", text = "Improve it", style = "primary", onClick = function()
						ctx.actions.openForge()
					end } :: any)
				end
				-- (its picture on you, not its stats: a mask or a cape can be put away and still count)
				if p.canHide then
					table.insert(list, { name = "Hide", text = if p.hidden then "Show it" else "Hide it", onClick = function()
						ctx.actions.wear("wearHide", { slot = p.id, on = not p.hidden }, refresh)
					end } :: any)
				end
				buttonsFor(card, list)
			else
				local r = Theme.colors.strokeHi
				local stage = new("Frame", { Name = "Stage", BackgroundColor3 = C.panelLo, BackgroundTransparency = 0.3, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, if wide then 118 else 84), LayoutOrder = 0, ZIndex = 4, Parent = card }, { Kit.corner(8), Kit.stroke(r, 1, 0.88) })
				local mark = Emblem.make(p.icon, 48, C.faint)
				mark.AnchorPoint, mark.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
				mark.Parent = stage
				Kit.raise(mark, 5)
				-- (straight to who sells it: the Jeweller for a piece you wear, else the shops)
				local jeweller = p.wear and #(W.shop or {}) > 0
				buttonsFor(card, { { name = if jeweller then "ToJeweller" else "Shops", text = if jeweller then "See the Jeweler" else "See the shops", onClick = function()
					if jeweller then
						Arsenal.jeweller(ctx, layer, refresh)
						return
					end
					at.part, at.item = "shops", nil
					draw()
				end } })
				Kit.text({ Name = "ItemName", Text = p.name .. ": nothing on", FontFace = F.title, TextSize = 17, TextColor3 = C.text, LayoutOrder = 1, ZIndex = 4, Parent = card })
				Kit.text({ Name = "Where", Text = if p.wear then "Gates, chests, quests and the Jeweler have pieces for it." else "A shop, a Gate or a fight could change that.", FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.sub, LayoutOrder = 2, ZIndex = 4, Parent = card })
			end
			-- what the bag has for this place
			local mine = forPlace(p)
			if #mine > 0 then
				Kit.section(right, "In your bag for this place", 2, tostring(#mine))
				for i, e in mine do
					if i > 8 then
						break
					end
					local r = Arsenal.rarity(e.item.rarity)
					local sub, subColor = Format.escape(e.item.effect or ""), C.sub
					if p.id == "weapon" then
						local say, better = WeaponCard.compare(e.id, p.item and p.item.id)
						if say then
							sub, subColor = say, if better == true then C.good elseif better == false then C.sub else C.sub
						end
					end
					if e.item.better then
						sub, subColor = "Better for you. " .. sub, C.good
					end
					local row = new("TextButton", { Name = "Pick_" .. e.id, AutoButtonColor = false, Text = "", BackgroundColor3 = C.panelHi, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 58), LayoutOrder = 2 + i, ZIndex = 3, Parent = right }, { Kit.corner(8) })
					local t = tile({ parent = row, px = 46, position = UDim2.fromOffset(6, 6), item = e.item, icon = p.icon })
					t.Active = false
					t.Interactable = false
					new("TextLabel", { Name = "Name", BackgroundTransparency = 1, Position = UDim2.fromOffset(62, 10), Size = UDim2.new(1, -72, 0, 18), Text = Format.escape(e.item.name or "?"), FontFace = F.uiBold, TextSize = 14, TextColor3 = r.color:Lerp(C.text, 0.5), TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 4, Parent = row })
					new("TextLabel", { Name = "Sub", BackgroundTransparency = 1, Position = UDim2.fromOffset(62, 29), Size = UDim2.new(1, -72, 0, 16), RichText = true, Text = sub, FontFace = F.uiMedium, TextSize = 12, TextColor3 = subColor, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 4, Parent = row })
					Motion.attach(row)
					row.Activated:Connect(function()
						at.part, at.item, at.filter = "bag", e.id, "all"
						draw()
					end)
				end
			end
		end
		show()
		if can(ctx, "openWardrobe") then
			Kit.button({ name = "Look", text = "Change look", plain = true, style = "secondary", textSize = 12, size = UDim2.fromOffset(104, Kit.thumb()), position = UDim2.new(1, 0, 0, 2), anchor = Vector2.new(1, 0), zIndex = 6, onClick = function()
				ctx.actions.openWardrobe()
			end }).Parent = plate
		end
	end

	-- BAG
	local function bagPage()
		local left, right = sides(300, true)
		Kit.list(8).Parent = left
		local counts = { all = #bag, weapon = 0, gear = 0, wear = 0 }
		local function kindOf(e: any): string
			return if e.wear then "wear" elseif e.place == "weapon" then "weapon" else "gear"
		end
		for _, e in bag do
			counts[kindOf(e)] += 1
		end
		-- (what was picked last may be gone since: worn, sold at the Auction House, the last of its kind.
		-- Then the page shows the whole bag and its first piece, never an empty half)
		if at.filter ~= "all" and (counts[at.filter] or 0) == 0 then
			at.filter = "all"
		end
		local still = false
		for _, e in bag do
			still = still or (e.id == at.item and (at.filter == "all" or kindOf(e) == at.filter))
		end
		if not still then
			at.item = nil
		end
		local filters = { { "all", "All" } }
		for _, f in { { "weapon", "Weapons" }, { "gear", "Armor" }, { "wear", "Worn pieces" } } do
			if counts[f[1]] > 0 then
				table.insert(filters, f)
			end
		end
		if #filters > 2 then
			Kit.tabs({ parent = left, name = "BagFilter", order = 1, zIndex = 3, items = filters, at = at.filter, onPick = function(id)
				at.filter, at.item = id, nil
				draw()
			end })
		end
		-- (as many across as fit, each as big as they can be)
		local gridW = if wide then width - 314 else width
		local across = if wide then math.max(5, math.floor((gridW + 8) / 92)) else 5
		local px = math.floor((gridW - (across - 1) * 8) / across)
		local grid = new("Frame", { Name = "BagGrid", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2, ZIndex = 2, Parent = left }, {
			new("UIGridLayout", { CellSize = UDim2.fromOffset(px, px), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
		})
		local picked: any = nil
		local tiles: { [string]: any } = {}
		local filled = 0
		local show: () -> ()
		for i, e in bag do
			if at.filter ~= "all" and kindOf(e) ~= at.filter then
				continue
			end
			if at.item == nil and wide then
				at.item = e.id
			end
			local on = at.item == e.id and picked == nil
			if on then
				picked = e
			end
			local p = places[e.place]
			filled += 1
			local mark = nil
			if e.place == "weapon" and p and p.item then
				local _, better = WeaponCard.compare(e.id, p.item.id)
				mark = better == true
			end
			tiles[tostring(e.id)] = tile({ parent = grid, name = "Bag_" .. tostring(e.id), px = px, order = i, item = e.item, better = mark, icon = (p and p.icon) or "misc.star", selected = on, onClick = function()
				if picked and tiles[tostring(picked.id)] then
					Kit.pickTile(tiles[tostring(picked.id)], false, Arsenal.rarity(picked.item.rarity).color)
				end
				picked, at.item = e, e.id
				Kit.pickTile(tiles[tostring(e.id)], true)
				show()
			end })
		end
		-- (the places still free: a bag looks like a bag, and you see how much room is left)
		local free = math.max(0, ((life.bag and life.bag.cap) or 40) + (W.wardrobeMax or 60) - #bag)
		local rows = if wide then math.max(1, math.floor((H - 92) / (px + 8))) else 5
		for i = 1, math.min(free, math.max(across * rows - filled, (-filled) % across)) do
			new("Frame", { Name = "Free" .. i, BackgroundColor3 = C.panelLo, BackgroundTransparency = 0.45, BorderSizePixel = 0, LayoutOrder = 1000 + i, ZIndex = 2, Parent = grid }, { Kit.corner(8), Kit.stroke(C.strokeHi, 1, 0.92) })
		end
		-- (nothing in it: said where a piece's own card stands on a wide screen, under the grid on a phone)
		if #bag == 0 then
			local box = if wide then detailCard(right, 1) else left
			Kit.empty(box, "What you find, buy or take off waits here.", 3, { "See the shops", function()
				at.part, at.item = "shops", nil
				draw()
			end })
		end
		-- how much it holds, and a bigger one
		local b = life.bag
		local room2 = new("Frame", { Name = "Room", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 30), LayoutOrder = 4, ZIndex = 2, Parent = left })
		for i, r in { { if wide then "Weapons and armor" else "Weapons", #(life.stash or {}), b and b.cap or 40 }, { "Worn pieces", #(W.wardrobe or {}), W.wardrobeMax or 60 } } do
			local full = r[2] / math.max(1, r[3])
			local half = new("Frame", { Name = "Room" .. i, BackgroundTransparency = 1, Position = UDim2.new(if i == 1 then 0 else 0.5, if i == 1 then 0 else 7, 0, 0), Size = UDim2.new(0.5, -7, 1, 0), ZIndex = 2, Parent = room2 })
			new("TextLabel", { Name = "Word", BackgroundTransparency = 1, Size = UDim2.new(1, -56, 0, 20), Text = r[1], FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 2, Parent = half })
			new("TextLabel", { Name = "Count", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromOffset(56, 20), Text = string.format("%d / %d", r[2], r[3]), FontFace = F.uiBold, TextSize = 13, TextColor3 = if full >= 0.9 then C.crimsonHi else C.text, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 2, Parent = half })
			Kit.bar({ parent = half, position = UDim2.fromOffset(0, 24), size = UDim2.new(1, 0, 0, 4), height = 4, value = math.clamp(full, 0, 1), color = if full >= 0.9 then C.crimsonHi else C.accent, zIndex = 2 })
		end
		-- (what you've outgrown, sold in one go: the button asks once more before it does)
		local weak = life.weak
		if weak and can(ctx, "sellWeak") then
			-- (sure: how many it asked about; a bag that changed since is asked about again)
			local sure = at.sellWeak == weak.n
			Kit.button({ name = "SellWeak", text = if sure then string.format("Sure? Press again to sell all %d", weak.n) else string.format("Sell %d weaker pieces for %s", weak.n, Format.moneyShort(weak.pay)), plain = true, style = if sure then "primary" else "secondary", textSize = 14, size = UDim2.new(1, 0, 0, 42), order = 5, zIndex = 3, parent = left, onClick = function()
				if sure then
					at.item, at.sellWeak = nil, nil
					ctx.actions.sellWeak(refresh)
				else
					at.sellWeak = weak.n
					draw()
				end
			end })
		end
		if b and b.nextCost and can(ctx, "upgradeBag") then
			Kit.button({ name = "BiggerBag", text = string.format("Bigger bag for %s: %s holds %d", Format.moneyShort(b.nextCost), b.nextName, b.nextCap), plain = true, style = "secondary", textSize = 13, size = UDim2.new(1, 0, 0, 40), order = 5, zIndex = 3, enabled = (life.money or 0) >= b.nextCost, onClick = function()
				ctx.actions.upgradeBag(refresh)
			end }).Parent = left
		end
		show = function()
			if not picked then
				return
			end
			for _, c in right:GetChildren() do
				if c:IsA("GuiObject") then
					c:Destroy()
				end
			end
			local p = places[picked.place]
			local card = detailCard(right, 1)
			facts(card, picked.item, (p and p.icon) or "misc.star", picked.item.kindName or (p and p.name) or "")
			local on = p and p.item
			if picked.place == "weapon" then
				powerRow(card, picked.id, on and on.id)
			elseif on then
				Kit.text({ Name = "Compare", Text = "On you now: " .. Format.escape(on.name or "?") .. ". " .. Format.escape(on.effect or ""), FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.sub, LayoutOrder = 13, ZIndex = 4, Parent = card })
			end
			local list = { takeOn(picked) }
			local s = sell(picked)
			if s then
				table.insert(list, s)
			end
			buttonsFor(card, list)
		end
		show()
	end

	-- SETS
	local function setsPage()
		Kit.list(8).Parent = page
		if #(W.totals or {}) > 0 then
			Kit.section(page, "What your pieces give", 1)
			Kit.text({ Name = "WornTotals", Text = table.concat(W.totals, "   "), FontFace = F.title, TextSize = 17, TextColor3 = C.good, LayoutOrder = 2, ZIndex = 3, Parent = page })
			for i, syn in W.synergies or {} do
				Kit.text({ Name = "Synergy" .. i, Text = "Fits your build: " .. Format.escape(string.gsub(syn.name or "", "^.-: ", "")) .. ", " .. Format.escape(syn.desc or ""), FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.sub, LayoutOrder = 2, ZIndex = 3, Parent = page })
			end
		end
		local known: { [string]: boolean } = {}
		if #(W.sets or {}) > 0 then
			Kit.section(page, "Sets", 3)
		end
		for i, st in W.sets or {} do
			known[st.id] = true
			local card = detailCard(page, 3 + i)
			card.Name = "Set_" .. st.id
			local head = new("Frame", { Name = "Head", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 22), LayoutOrder = 1, ZIndex = 4, Parent = card })
			new("TextLabel", { Name = "Name", BackgroundTransparency = 1, Size = UDim2.new(1, -90, 1, 0), Text = Format.escape(st.name), FontFace = F.title, TextSize = 17, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 4, Parent = head })
			new("TextLabel", { Name = "Count", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, 90, 1, 0), Text = string.format("%d of %d on", st.worn, st.of), FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 4, Parent = head })
			local px = 46
			local strip = new("Frame", { Name = "Pieces", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, px), LayoutOrder = 2, ZIndex = 4, Parent = card }, { Kit.list(6, Enum.FillDirection.Horizontal) })
			for n, pc in st.pieces do
				local p = places[pc.kind] or places[pc.kind .. "2"]
				local icon = slotIcon(pc.kind)
				for _, q in places do
					if q.kind == pc.kind then
						icon = q.icon
					end
				end
				local t = tile({ parent = strip, name = "Piece_" .. pc.id, px = px, order = n, item = if pc.worn or pc.owned then { id = pc.id, rarity = "common" } else nil, icon = (p and p.icon) or icon, selected = pc.worn })
				Tip.attach(t, pc.name, if pc.worn then "You wear it." elseif pc.owned then "It is in your bag." else "You don't have it yet.")
			end
			for n, tr in st.tiers do
				Kit.text({ Name = "Step" .. n, Text = string.format("%d on: ", tr.n) .. Format.escape(tr.desc), FontFace = F.uiMedium, TextSize = 13, TextColor3 = if tr.on then C.good else C.sub, LayoutOrder = 2 + n, ZIndex = 4, Parent = card })
			end
		end
		for i, s in life.sets or {} do
			if not known[s.id] and string.sub(tostring(s.id), 1, 4) ~= "syn_" then
				Kit.row({ parent = page, name = "Set_" .. tostring(s.id), order = 40 + i, title = Format.escape(s.name), sub = string.format("%d pieces. ", s.pieces or 0) .. Format.escape(s.desc or "") })
			end
		end
		-- (one number for all of them is one short sentence, not the same number six times)
		local past = {}
		local low, high = math.huge, 0
		for key, cap in life.caps or {} do
			low, high = math.min(low, cap), math.max(high, cap)
			if cap > 100 then
				local def = ctx.info.stats and ctx.info.stats.defs and ctx.info.stats.defs[key]
				table.insert(past, string.format("%s %d", (def and def.short) or key, cap))
			end
		end
		if #past > 0 then
			table.sort(past)
			Kit.note(page, if low == high then string.format("Every stat of yours can go up to %d.", high) else "How far each stat can go for you: " .. table.concat(past, ", ") .. ".", 60).TextSize = 13
		end
		-- three saved sets of what you carry
		if can(ctx, "useLoadout") and life.loadouts then
			Kit.section(page, "Loadouts", 70)
			for _, lo in life.loadouts do
				local on = lo.worn and lo.pieces > 0
				local row = new("Frame", { Name = "Loadout" .. tostring(lo.n), BackgroundColor3 = C.panelHi, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 56), LayoutOrder = 70 + lo.n, ZIndex = 3, Parent = page }, { Kit.corner(8), if on then Kit.stroke(C.accent, 1.2, 0.25) else nil :: any })
				new("TextLabel", { Name = "Name", BackgroundTransparency = 1, Position = UDim2.fromOffset(14, 9), Size = UDim2.new(1, -230, 0, 20), Text = if lo.pieces == 0 then "Loadout " .. lo.n else Format.escape(lo.weapon or "No weapon"), FontFace = F.uiBold, TextSize = 14, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 4, Parent = row })
				new("TextLabel", { Name = "Sub", BackgroundTransparency = 1, Position = UDim2.fromOffset(14, 29), Size = UDim2.new(1, -230, 0, 16), Text = if lo.pieces == 0 then "Empty" else string.format("%d piece%s", lo.pieces, if lo.pieces == 1 then "" else "s"), FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4, Parent = row })
				Kit.button({ name = "Use", text = if on then "On you" else "Put on", plain = true, style = "primary", textSize = 13, size = UDim2.fromOffset(92, Kit.thumb()), position = UDim2.new(1, -9, 0.5, 0), anchor = Vector2.new(1, 0.5), zIndex = 4, enabled = lo.pieces > 0 and not lo.worn, onClick = function()
					ctx.actions.useLoadout(lo.n, tell)
				end }).Parent = row
				Kit.button({ name = "Save", text = "Save here", plain = true, style = "secondary", textSize = 13, size = UDim2.fromOffset(100, Kit.thumb()), position = UDim2.new(1, -109, 0.5, 0), anchor = Vector2.new(1, 0.5), zIndex = 4, onClick = function()
					ctx.actions.saveLoadout(lo.n, refresh)
				end }).Parent = row
			end
		end
	end

	-- SKILLS
	local function skillsPage()
		Kit.list(6).Parent = page
		local held = places.weapon and places.weapon.item
		local skills = if held then WeaponCard.skillsOf(held.id) else {}
		if #skills == 0 then
			Kit.empty(page, "A weapon in your hand teaches you its skills.", 1, { "See the shops", function()
				at.part, at.item = "shops", nil
				draw()
			end }, "skills")
			return
		end
		local lv = if type(held.level) == "table" then tonumber(held.level.level) or 1 else 1
		Kit.note(page, string.format("%s teaches %d skills. Use it to raise its level (now %d) and open more. Put them on your skill bar from Skills, Moves.", Format.escape(held.name or "Your weapon"), #skills, lv), 1).TextSize = 13
		for i, sk in skills do
			local open = (sk.wlevel or 0) <= lv
			local need = (if open then "" else "Needs ") .. sk.rank .. "-rank" .. (if sk.wlevel then ", weapon level " .. tostring(sk.wlevel) else "") .. (if sk.mastery then ", Weapon Mastery" else "")
			local row = new("Frame", { Name = "Skill_" .. sk.id, BackgroundColor3 = C.panelHi, BackgroundTransparency = if open then 0 else 0.5, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1 + i, ZIndex = 3, Parent = page }, { Kit.corner(8) })
			new("TextLabel", { Name = "Key", BackgroundColor3 = if open then C.accentLo else C.panelLo, Position = UDim2.fromOffset(10, 12), Size = UDim2.fromOffset(30, 30), Text = sk.slot, FontFace = F.title, TextSize = 17, TextColor3 = if open then C.text else C.faint, ZIndex = 4, Parent = row }, { Kit.corner(8) })
			local words = new("Frame", { Name = "Words", BackgroundTransparency = 1, Position = UDim2.fromOffset(52, 0), Size = UDim2.new(1, -64, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 4, Parent = row }, { Kit.list(2), Kit.padding(9, 0, 10, 0) })
			Kit.text({ Name = "Name", Text = Format.escape(sk.name), FontFace = F.uiBold, TextSize = 14, TextColor3 = if open then C.text else C.sub, LayoutOrder = 1, ZIndex = 4, Parent = words })
			Kit.text({ Name = "Does", Text = Format.escape(sk.desc or ""), FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.sub, LayoutOrder = 2, ZIndex = 4, Parent = words })
			Kit.text({ Name = "Need", Text = need, FontFace = F.uiMedium, TextSize = 12, TextColor3 = if open then C.faint else C.accentHi, LayoutOrder = 3, ZIndex = 4, Parent = words })
		end
	end

	-- SHOPS
	local function shopsPage()
		Kit.list(8).Parent = page
		local function door(name: string, icon: string, title: string, sub: string, o: number, fn: () -> ())
			Kit.row({ parent = page, name = name, order = o, icon = Emblem.make(icon, 22, C.accentHi), title = title, sub = sub, open = true, onClick = fn })
		end
		door("OpenShop", "misc.fight", "Shop", "Weapons, armor, rides and homes", 1, function()
			Arsenal.shop(ctx, layer)
		end)
		if #(W.shop or {}) > 0 then
			door("OpenJeweller", "stat.luck", "Jeweler", "Rings, earrings, gloves and more, new ones every year", 2, function()
				Arsenal.jeweller(ctx, layer, refresh)
			end)
		end
		if can(ctx, "openAuctionHouse") then
			door("OpenAuction", "act.shop", "Auction House", "Buy and sell with the city and other players", 3, function()
				ctx.actions.openAuctionHouse()
			end)
		end
		if can(ctx, "openForge") then
			door("OpenForge", "stat.strength", "Forge", "Raise a weapon's stars and put enchants on it", 3, function()
				ctx.actions.openForge()
			end)
		end
		if can(ctx, "openWardrobe") then
			door("OpenLook", "tab.you", "Wardrobe", "Change how you look: hair, clothes, colors", 4, function()
				ctx.actions.openWardrobe()
			end)
		end
		if #(W.odds or {}) > 0 then
			-- (the numbers are there for whoever wants them; nobody meets them first)
			Kit.button({ name = "DropChances", text = if at.odds then "Hide the drop chances" else "Drop chances", plain = true, style = "ghost", textSize = 13, size = UDim2.new(1, 0, 0, 40), parent = page, order = 5, zIndex = 3, onClick = function()
				at.odds = not at.odds
				draw()
			end })
		end
		if at.odds and #(W.odds or {}) > 0 then
			Kit.text({ Name = "WearOdds", Text = Format.escape(table.concat(W.odds, "\n")), FontFace = F.ui, TextSize = 13, LineHeight = 1.25, TextColor3 = C.sub, LayoutOrder = 6, ZIndex = 3, Parent = page })
		end
	end

	local PAGES = { worn = wornPage, bag = bagPage, sets = setsPage, skills = skillsPage, shops = shopsPage }
	draw = function()
		clearPage();
		if said then
			Kit.text({ Name = "Did", Text = said, FontFace = F.uiMedium, TextSize = 14, TextColor3 = C.good, LayoutOrder = -1, ZIndex = 3, Parent = page })
		end;
		(PAGES[at.part] or wornPage)()
	end
	draw()
	-- (what each weapon asks, against your stats as the server counts them)
	if can(ctx, "buildView") then
		task.spawn(function()
			local view = ctx.actions.buildView()
			if type(view) ~= "table" or not page.Parent then
				return
			end
			local fresh, changed = {}, stats == nil
			for _, s in view.stats or {} do
				fresh[s.id] = s.value
				changed = changed or stats[s.id] ~= s.value
			end
			stats = fresh
			if changed then
				draw()
			end
		end)
	end
end

-- open it on a part ("worn", "bag", "sets", "skills", "shops")
function GearPage.show(part: string)
	at.part, at.item = part, nil
end

return GearPage
