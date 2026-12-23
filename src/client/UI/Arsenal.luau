--[[
	ARSENAL (v0.13): what you carry, what you own, and what the Workshops sell, drawn as
	framed tiles in their rarity's color.
		Arsenal.gear(ctx, content, refresh, layer)   the YOU tab's gear page
		Arsenal.shop(ctx, layer)                     the Workshop sheet
		Arsenal.wearing(ctx, content, refresh, layer, nextOrder)   (builds) the gear page's
		                                             WEARING section (Hunter/Wearables)
		Arsenal.jeweller(ctx, layer, after)          (builds) the Jeweller's sheet
	The gear page: the slots you carry (each a big tile), then (builds) what you WEAR: eleven
	slots, the build's synergies, the wearable sets with each tier lit when it's on, the
	wardrobe (wear, or sell to the Jeweller), the Jeweller's door and the drop odds; then the
	set bonuses that are on, how far each stat may go, and the stash (equip, or sell to a
	Workshop). The Workshop: tabs
	by slot, sorted by rarity then price, each tile saying what it does and what it costs.
]]

local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local Format = require(script.Parent.Format)
local Emblem = require(script.Parent.Emblem)
local AvatarView = require(script.Parent.AvatarView)
-- (v0.20) a weapon's stars, shine and enchants on its tile (BitLeveling)
local okCard, WeaponCard = pcall(function()
	return require(script.Parent.WeaponCard) :: any
end)

local C, F = Theme.colors, Theme.fonts
local new = Kit.new

local Arsenal = {}

local RARITY = {
	common = { name = "Common", color = Color3.fromRGB(150, 150, 156), rank = 1 },
	uncommon = { name = "Uncommon", color = Color3.fromRGB(110, 196, 120), rank = 2 },
	rare = { name = "Rare", color = Color3.fromRGB(96, 160, 236), rank = 3 },
	epic = { name = "Epic", color = Color3.fromRGB(178, 110, 236), rank = 4 },
	legendary = { name = "Legendary", color = Color3.fromRGB(240, 186, 70), rank = 5 },
	unreal = { name = "Unreal", color = Color3.fromRGB(236, 80, 120), rank = 6 },
}
Arsenal.RARITY = RARITY

local SLOT = {
	tool = { name = "Weapon", icon = "misc.fight" },
	coat = { name = "Coat", icon = "tab.you" },
	charm = { name = "Charm", icon = "misc.star" },
	arm = { name = "Augment arm", icon = "stat.strength" }, -- (v0.17)
	-- (BitLeveling's slots)
	weapon = { name = "Weapon", icon = "misc.fight" },
	armor = { name = "Armour", icon = "tab.you" },
	ride = { name = "Ride", icon = "act.bike" },
	home = { name = "Home", icon = "act.house" },
	-- (builds: what's worn, Hunter/Wearables)
	head = { name = "Head", icon = "stat.mind" },
	face = { name = "Face", icon = "tab.you" },
	neck = { name = "Neck", icon = "stat.charisma" },
	ear = { name = "Ear", icon = "misc.star" },
	ear2 = { name = "Ear", icon = "misc.star" },
	wrists = { name = "Wrists", icon = "stat.strength" },
	hands = { name = "Hands", icon = "misc.fight" },
	waist = { name = "Waist", icon = "tab.crew" },
	back = { name = "Back", icon = "badge.wing" },
	ring = { name = "Ring", icon = "stat.luck" },
	ring2 = { name = "Ring", icon = "stat.luck" },
	-- (more items: capes and boots as slots of their own, Hunter/WearablesMore)
	cape = { name = "Cape", icon = "badge.wing" },
	feet = { name = "Boots", icon = "stat.agility" },
}

function Arsenal.rarity(id: string?): any
	return RARITY[id or "common"] or RARITY.common
end

-- WHAT A WEAPON ASKS (Hunter/Attributes): its letters while you meet it, or in red the stat it
-- needs, what you have, and what it loses until then. `stats` are the server's values for you
-- (hwBuild); without them, only the letters.
local okAttr, Attributes, Weapons, Scaling = pcall(function()
	local H = game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Hunter")
	return require(H:WaitForChild("Attributes")) :: any, require(H:WaitForChild("Weapons")) :: any, require(H:WaitForChild("Scaling")) :: any
end)
function Arsenal.asks(id: any, stats: any?): (string?, boolean?)
	if not okAttr or type(id) ~= "string" then
		return nil
	end
	local ok, text, met = pcall(function()
		local base, stars = Weapons.parse(id)
		local def = base and Weapons.byId[base]
		if not def then
			return nil
		end
		local letters = Attributes.letters(def.family, Weapons.FAMILIES[def.family])
		local bits = {}
		for _, k in Attributes.order(letters) do
			table.insert(bits, Attributes.NAMES[k] .. " " .. letters[k])
		end
		local grows = "Grows with " .. table.concat(bits, ", ")
		if not stats then
			return grows, true
		end
		local short, why = Attributes.short(Attributes.weaponNeeds(letters, def.grade, stars), stats)
		if short <= 0 then
			return grows, true
		end
		return string.format("%s. Loses %d%% power until then", why, math.floor(Scaling.lost(short) * 100 + 0.5)), false
	end)
	if not ok then
		return nil
	end
	return text, met
end

local function clear(frame: Instance)
	for _, child in frame:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

local function heading(parent, text: string, order: number, color: Color3?)
	local row = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 22), LayoutOrder = order, ZIndex = 2, Parent = parent })
	Kit.caps({ Text = string.upper(text), Size = UDim2.new(1, 0, 1, 0), FontFace = F.display, TextSize = 13, TextColor3 = color or C.crimsonHi, ZIndex = 2, Parent = row })
	new("Frame", { BackgroundColor3 = color or C.crimsonHi, BackgroundTransparency = 0.6, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 1), ZIndex = 2, Parent = row })
	return row
end

-- one item, framed in its rarity: { name, rarity, slot, effect, desc, set, price?, value?, ... }
-- opts: { big, carried, note, noteColor, buttons = { { text, style, onClick, enabled } }, dim }
function Arsenal.tile(parent: Instance, item: any, order: number, opts: any): Frame
	opts = opts or {}
	local r = Arsenal.rarity(item.rarity)
	local tile = new("Frame", {
		Name = "Item",
		BackgroundColor3 = C.panelLo,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = order,
		ZIndex = 2,
		Parent = parent,
	}, {
		Kit.corner(6),
		Kit.stroke(r.color, if opts.carried then 2 else 1, if opts.dim then 0.6 else 0.15),
		Kit.padding(10, 12, 10, 12),
		Kit.list(5),
	})
	-- the rarity glow along the top
	local glowLayer = new("Folder", { Name = "Glow", Parent = tile })
	new("Frame", { BackgroundColor3 = r.color, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, if opts.big then 44 else 30), ZIndex = 2, Parent = glowLayer }, {
		Kit.corner(6),
		new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, if opts.dim then 0.85 else 0.62), NumberSequenceKeypoint.new(1, 1) }), Rotation = 90 }),
	})
	local head = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, if opts.big then 30 else 24), LayoutOrder = 1, ZIndex = 3, Parent = tile }, {
		Kit.list(8, Enum.FillDirection.Horizontal, nil, Enum.VerticalAlignment.Center),
	})
	local slot = SLOT[item.slot or "tool"] or SLOT.tool
	local mark = Emblem.make(slot.icon, if opts.big then 22 else 18, r.color, r.color)
	mark.LayoutOrder = 1
	mark.ZIndex = 3
	mark.Parent = head
	Kit.raise(mark, 3)
	Kit.text({
		Text = Format.escape(item.name or "?"),
		FontFace = F.displayMed,
		TextSize = if opts.big then 18 else 15,
		TextColor3 = if opts.dim then C.faint else C.text,
		TextTruncate = Enum.TextTruncate.AtEnd,
		AutomaticSize = Enum.AutomaticSize.None,
		Size = UDim2.new(1, if opts.big then -32 else -26, 1, 0),
		TextWrapped = false,
		LayoutOrder = 2,
		ZIndex = 3,
		Parent = head,
	})
	-- rarity · slot · set
	local tags = (if item.grade then item.grade .. "-grade  ·  " else "") .. r.name .. "  ·  " .. slot.name .. (if item.set and item.setName then "  ·  " .. item.setName elseif item.set then "  ·  set" else "") .. (if item.unique then "  ·  one of a kind" else "")
		-- (weapon levels) how far a weapon has grown with use (Hunter/WeaponLevels)
		.. (if type(item.level) == "table" and item.level.level then "  ·  Lv " .. tostring(item.level.level) .. (if (item.level.bonus or 0) > 0 then " (+" .. tostring(item.level.bonus) .. "% power)" else "") else "")
	Kit.caps({ Text = string.upper(tags), Size = UDim2.new(1, 0, 0, 14), TextSize = 11, TextColor3 = r.color, LayoutOrder = 2, ZIndex = 3, Parent = tile })
	-- (v0.20) an enchanted weapon's enchants, as chips in their colours
	local enchants = if okCard and WeaponCard then WeaponCard.enchantsOf(item.id) else {}
	if #enchants > 0 then
		local chips = WeaponCard.chips(tile, enchants, { order = 2, size = UDim2.new(1, 0, 0, 18), textSize = 11 })
		if chips then
			chips.ZIndex = 3
		end
	end
	-- (buffs) a weapon's own buff: its mark, its name in gold, its one line
	local buff = if okCard and WeaponCard then WeaponCard.buffOf(item.id) else nil
	if buff then
		WeaponCard.buffLine(tile, buff, { order = 3, zIndex = 3 })
	end
	-- (fixed-height text areas, so every tile in a grid lines up and nothing spills)
	local effect = if buff then WeaponCard.withoutBuff(item.effect, buff) else item.effect
	if effect and effect ~= "" then
		Kit.text({ Text = Format.escape(effect), FontFace = F.uiMedium, TextSize = 12, TextColor3 = if opts.dim then C.faint else C.accentHi, AutomaticSize = Enum.AutomaticSize.None, Size = UDim2.new(1, 0, 0, 44), TextWrapped = true, TextTruncate = Enum.TextTruncate.AtEnd, TextYAlignment = Enum.TextYAlignment.Top, LayoutOrder = 4, ZIndex = 3, Parent = tile })
	end
	if opts.big and item.desc and item.desc ~= "" and #enchants == 0 then
		Kit.text({ Text = Format.escape(item.desc), FontFace = F.serifItalic, TextSize = 12, TextColor3 = C.sub, AutomaticSize = Enum.AutomaticSize.None, Size = UDim2.new(1, 0, 0, 30), TextWrapped = true, TextTruncate = Enum.TextTruncate.AtEnd, TextYAlignment = Enum.TextYAlignment.Top, LayoutOrder = 5, ZIndex = 3, Parent = tile })
	end
	if opts.asks then
		local text = Arsenal.asks(opts.asks)
		Kit.text({ Name = "Asks", Text = text or "", FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.sub, AutomaticSize = Enum.AutomaticSize.None, Size = UDim2.new(1, 0, 0, 30), TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, LayoutOrder = 5, ZIndex = 3, Parent = tile }):SetAttribute("Weapon", opts.asks)
	end
	if opts.note then
		Kit.text({ Text = opts.note, FontFace = F.displayMed, TextSize = 12, TextColor3 = opts.noteColor or C.faint, AutomaticSize = Enum.AutomaticSize.None, Size = UDim2.new(1, 0, 0, 16), TextTruncate = Enum.TextTruncate.AtEnd, LayoutOrder = 6, ZIndex = 3, Parent = tile })
	end
	if opts.buttons and #opts.buttons > 0 then
		local row = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 30), LayoutOrder = 7, ZIndex = 3, Parent = tile }, {
			Kit.list(8, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Right),
		})
		for i, b in opts.buttons do
			local btn = Kit.button({
				text = b.text,
				style = b.style or "ghost",
				size = UDim2.new(0, b.width or 96, 0, 28),
				order = i,
				zIndex = 3,
				textSize = 13,
				enabled = b.enabled ~= false,
				onClick = b.onClick,
			})
			btn.Parent = row
		end
	end
	return tile
end

local function grid(parent: Instance, order: number, columns: number, height: number): Frame
	local holder = new("Frame", {
		Name = "Grid",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = order,
		ZIndex = 2,
		Parent = parent,
	})
	-- (an offset is whole pixels: rounded up, three across fits three across, not two and a gap)
	new("UIGridLayout", {
		CellSize = UDim2.new(1 / columns, -math.ceil(8 * (columns - 1) / columns), 0, height),
		CellPadding = UDim2.fromOffset(8, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = holder,
	})
	return holder
end

local function columnsFor(content: Instance): number
	local w = (content :: any).AbsoluteSize.X
	if w <= 0 then
		return 2
	end
	return if w >= 760 then 3 elseif w >= 420 then 2 else 1
end

local function setNames(ctx): { [string]: string }
	return (ctx.info and ctx.info.gearSets) or {}
end

-- ── the gear page ──────────────────────────────────────────────────────────

function Arsenal.gear(ctx, content, refresh, layer)
	clear(content)
	local life = ctx.state.life
	local order = 0
	local function nextOrder()
		order += 1
		return order
	end
	local sets = setNames(ctx)
	-- you, wearing it
	local figure = AvatarView.new(ctx, { size = UDim2.new(1, 0, 0, 200), framing = "full", chart = true, order = nextOrder(), zIndex = 2 })
	figure.frame.Parent = content
	Kit.stroke(C.stroke, 1, 0.3).Parent = figure.frame
	figure:set(life.appearance)

	heading(content, "Carrying", nextOrder())
	local bySlot = {}
	for _, g in life.gear or {} do
		bySlot[g.slot] = g
	end
	local slots = grid(content, nextOrder(), columnsFor(content), if bySlot.weapon and okAttr then 238 else 204)
	-- (an empty slot is a line and a sentence: they sit together under the full ones, in cells
	-- their own size, not a whole item's height of nothing each)
	local emptyOrder = nextOrder()
	local empties: Frame? = nil
	-- (builds: what's worn has a section of its own, below)
	local wornSlot = {}
	for _, id in (ctx.info and ctx.info.wearSlots) or {} do
		wornSlot[id] = true
	end
	for i, slot in (ctx.info and ctx.info.gearSlots) or { "tool", "coat", "charm", "arm" } do
		if wornSlot[slot] then
			continue
		end
		local g = bySlot[slot]
		if g then
			local item = table.clone(g)
			item.setName = item.set and sets[item.set]
			local buttons = { { text = "Take off", style = "ghost", onClick = function()
				ctx.actions.dropGear(slot, refresh)
			end } }
			-- (v0.20) a weapon goes to the Forge from here
			if slot == "weapon" and ctx.actions.openForge then
				table.insert(buttons, 1, { text = "Forge", style = "primary", onClick = function()
					ctx.actions.openForge()
				end })
			end
			Arsenal.tile(slots, item, i, {
				big = true,
				carried = true,
				buttons = buttons,
				asks = if slot == "weapon" then item.id else nil,
				-- (v-grips) how the weapon in your hand fights
				note = if slot == "weapon" and okCard and WeaponCard and WeaponCard.fightsWith then WeaponCard.fightsWith(item.id) else nil,
				noteColor = C.accentHi,
			})
		else
			if not empties then
				empties = grid(content, emptyOrder, columnsFor(content), 96)
			end
			local empty = new("Frame", { BackgroundColor3 = C.panelLo, BackgroundTransparency = 0.4, BorderSizePixel = 0, LayoutOrder = i, ZIndex = 2, Parent = empties }, {
				Kit.corner(6),
				Kit.stroke(C.stroke, 1, 0.4),
				Kit.padding(12, 12, 12, 12),
			})
			Kit.caps({ Text = string.upper((SLOT[slot] or SLOT.tool).name) .. "  ·  EMPTY", Size = UDim2.new(1, 0, 0, 16), TextSize = 12, TextColor3 = C.faint, ZIndex = 2, Parent = empty })
			Kit.text({ Text = if slot == "arm" then "Your own arm, for now. Workshops and clinics fit augment arms from 18: each brings its own way of fighting." else (if Theme.isHunter() then "Nothing here yet. A shop, a Gate or a fight could change that." else "Nothing here yet. A Workshop, a delve or a fight could change that."), Position = UDim2.fromOffset(0, 22), FontFace = F.serifItalic, TextSize = 12, TextColor3 = C.faint, ZIndex = 2, Parent = empty })
		end
	end
	-- (nothing carried at all: only the empty lines, no gap where the full ones would be)
	if not slots:FindFirstChildWhichIsA("GuiObject") then
		slots:Destroy()
	end

	-- (builds) what's worn: eleven slots, its sets, the wardrobe, the Jeweller
	if life.wearables then
		Arsenal.wearing(ctx, content, refresh, layer, nextOrder)
	end

	-- sets that are on (the worn sets are counted in their own section above)
	local wornSets = {}
	for _, ws in (life.wearables and life.wearables.sets) or {} do
		wornSets[ws.id] = true
	end
	local carriedSets = {}
	for _, cs in life.sets or {} do
		if not wornSets[cs.id] and string.sub(tostring(cs.id), 1, 4) ~= "syn_" then
			table.insert(carriedSets, cs)
		end
	end
	if #carriedSets > 0 then
		heading(content, "Set bonuses", nextOrder(), C.accentHi)
		for _, s in carriedSets do
			Kit.text({
				Text = Format.color(string.upper(Format.escape(s.name)) .. "  ·  " .. s.pieces .. " PIECES", C.accentHi) .. "\n" .. Format.escape(s.desc or ""),
				FontFace = F.uiMedium,
				TextSize = 13,
				TextColor3 = C.text,
				LayoutOrder = nextOrder(),
				ZIndex = 2,
				Parent = content,
			})
		end
	end

	-- limits past 100
	local past = {}
	for key, cap in life.caps or {} do
		if cap > 100 then
			local def = ctx.info.stats and ctx.info.stats.defs and ctx.info.stats.defs[key]
			table.insert(past, string.format("%s %d", (def and def.short) or key, cap))
		end
	end
	if #past > 0 then
		table.sort(past)
		Kit.text({
			Text = Format.color("LIMITS BROKEN", C.strange) .. "  ·  " .. table.concat(past, "  ·  "),
			FontFace = F.displayMed,
			TextSize = 13,
			TextColor3 = C.text,
			LayoutOrder = nextOrder(),
			ZIndex = 2,
			Parent = content,
		})
	end

	-- the stash
	local stash = life.stash or {}
	local bag = life.bag
	heading(content, if bag then string.format("Stash  ·  %d / %d", #stash, bag.cap) else string.format("Stash  ·  %d", #stash), nextOrder())
	-- (Engine/Bag) the bag: how much the stash holds, and a bigger one
	if bag and ctx.actions.upgradeBag then
		local row = new("Frame", { Name = "BagRow", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 44), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = nextOrder(), ZIndex = 2, Parent = content })
		local note = bag.name .. ": room for " .. bag.cap .. "." .. (if (bag.home or 0) > 0 then " Your home adds " .. bag.home .. "." else "")
		if bag.nextCost then
			note ..= " A " .. bag.nextName .. " holds " .. bag.nextCap .. "."
		end
		Kit.text({ Text = note, FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.sub, Size = UDim2.new(1, -170, 0, 44), TextYAlignment = Enum.TextYAlignment.Center, ZIndex = 2, Parent = row })
		if bag.nextCost then
			local up = Kit.button({
				name = "BiggerBag",
				text = "Bigger bag · " .. Format.moneyShort(bag.nextCost),
				style = "secondary",
				size = UDim2.new(0, 160, 0, 40),
				position = UDim2.new(1, 0, 0.5, 0),
				anchor = Vector2.new(1, 0.5),
				textSize = 13,
				zIndex = 2,
				enabled = (life.money or 0) >= bag.nextCost,
				onClick = function()
					ctx.actions.upgradeBag(refresh)
				end,
			})
			up.Parent = row
		end
	end
	if #stash == 0 then
		Kit.text({ Text = "What you replace comes here instead of the bin. Take it back out whenever you like, or sell it to a " .. (if Theme.isHunter() then "shop." else "Workshop."), FontFace = F.serifItalic, TextSize = 13, TextColor3 = C.faint, LayoutOrder = nextOrder(), ZIndex = 2, Parent = content })
	else
		table.sort(stash, function(a, b)
			local ra, rb = Arsenal.rarity(a.rarity).rank, Arsenal.rarity(b.rarity).rank
			if ra ~= rb then
				return ra > rb
			end
			return (a.name or "") < (b.name or "")
		end)
		local arms = false
		for _, item in stash do
			arms = arms or item.slot == "weapon"
		end
		local g = grid(content, nextOrder(), columnsFor(content), if arms and okAttr then 194 else 160)
		for i, item in stash do
			local it = table.clone(item)
			it.setName = it.set and sets[it.set]
			local buttons = { { text = "Equip", style = "primary", onClick = function()
				ctx.actions.equipGear(item.id, refresh)
			end } }
			-- (v-grips) a weapon measured against the one in your hand, and how it fights
			local note, noteColor = nil, nil
			if item.slot == "weapon" and okCard and WeaponCard and WeaponCard.compare then
				local line, better = WeaponCard.compare(item.id, bySlot.weapon and bySlot.weapon.id)
				local how = WeaponCard.fightsWith(item.id)
				note = if line and how then line .. "  ·  " .. how else line or how
				noteColor = if better == true then C.good or C.accentHi elseif better == false then C.bad or C.faint else C.sub
			end
			if item.value then
				table.insert(buttons, { text = "Sell " .. Format.moneyShort(item.value), style = "ghost", width = 110, onClick = function()
					ctx.actions.sellGear(item.id, refresh)
				end })
			end
			Arsenal.tile(g, it, i, { buttons = buttons, note = note, noteColor = noteColor, asks = if item.slot == "weapon" then item.id else nil })
		end
	end

	-- (v-grips) WEAPON SKILLS: every skill the weapon in hand brings, and what opens each (the
	-- rank, the weapon's level; the big ones Weapon Mastery). They go on the skill bar by slot.
	local held = bySlot.weapon
	if held and okCard and WeaponCard and WeaponCard.skillsOf then
		local skills = WeaponCard.skillsOf(held.id)
		if #skills > 0 then
			local lv = if type(held.level) == "table" then tonumber(held.level.level) or 1 else 1
			heading(content, "Weapon skills", nextOrder())
			Kit.text({ Text = string.format("%d skills for this weapon. Use it to level it up and open more. Put them on the skill bar from MOVES.", #skills), FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.sub, TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 0), LayoutOrder = nextOrder(), ZIndex = 2, Parent = content })
			for _, sk in skills do
				local open = (sk.wlevel or 0) <= lv
				local need = sk.rank .. "-rank" .. (if sk.wlevel then "  ·  weapon Lv " .. tostring(sk.wlevel) else "") .. (if sk.mastery then "  ·  Weapon Mastery" else "")
				local row = new("Frame", { Name = "Skill_" .. sk.id, BackgroundColor3 = C.panelLo, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 50), LayoutOrder = nextOrder(), ZIndex = 2, Parent = content }, {
					Kit.corner(6),
					Kit.stroke(if open then C.accentHi else C.stroke, 1, 0.4),
				})
				Kit.caps({ Text = sk.slot, Position = UDim2.fromOffset(10, 0), Size = UDim2.new(0, 26, 1, 0), TextSize = 16, TextColor3 = if open then C.accentHi else C.faint or C.sub, ZIndex = 2, Parent = row })
				Kit.text({ Text = Format.escape(sk.name), FontFace = F.uiBold or F.uiMedium, TextSize = 14, TextColor3 = C.text, Position = UDim2.fromOffset(42, 5), AutomaticSize = Enum.AutomaticSize.None, Size = UDim2.new(1, -50, 0, 20), TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 2, Parent = row })
				Kit.text({ Text = Format.escape((if open then "" else "Needs ") .. need .. "  ·  " .. (sk.desc or "")), FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.sub, Position = UDim2.fromOffset(42, 26), AutomaticSize = Enum.AutomaticSize.None, Size = UDim2.new(1, -50, 0, 18), TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 2, Parent = row })
			end
		end
	end

	-- (v-grips) LOADOUTS: three saved sets of what you carry, put on in one tap
	if ctx.actions.useLoadout and life.loadouts then
		heading(content, "Loadouts", nextOrder())
		Kit.text({ Text = "Save what you carry now as a set, then switch back to it in one tap. Works in a Gate too, between blows.", FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.sub, LayoutOrder = nextOrder(), ZIndex = 2, Parent = content })
		for _, lo in life.loadouts do
			local row = new("Frame", { Name = "Loadout" .. tostring(lo.n), BackgroundColor3 = C.panelLo, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 52), LayoutOrder = nextOrder(), ZIndex = 2, Parent = content }, {
				Kit.corner(6),
				Kit.stroke(if lo.worn and lo.pieces > 0 then C.accentHi else C.stroke, 1, 0.3),
			})
			local label = if lo.pieces == 0 then string.format("SET %d  ·  EMPTY", lo.n) else string.format("SET %d  ·  %s  ·  %d PIECE%s", lo.n, string.upper(lo.weapon or "NO WEAPON"), lo.pieces, if lo.pieces == 1 then "" else "S")
			Kit.caps({ Text = Format.escape(label), Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -230, 1, 0), TextSize = 12, TextColor3 = if lo.worn and lo.pieces > 0 then C.accentHi else C.text, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 2, Parent = row })
			local use = Kit.button({ text = if lo.worn and lo.pieces > 0 then "Wearing" else "Use", style = "primary", size = UDim2.new(0, 96, 0, 34), position = UDim2.new(1, -8, 0.5, 0), anchor = Vector2.new(1, 0.5), textSize = 13, zIndex = 2, enabled = lo.pieces > 0 and not lo.worn, onClick = function()
				ctx.actions.useLoadout(lo.n, refresh)
			end })
			use.Parent = row
			local save = Kit.button({ text = "Save here", style = "ghost", size = UDim2.new(0, 104, 0, 34), position = UDim2.new(1, -112, 0.5, 0), anchor = Vector2.new(1, 0.5), textSize = 13, zIndex = 2, onClick = function()
				ctx.actions.saveLoadout(lo.n, refresh)
			end })
			save.Parent = row
		end
	end

	local shopButton = Kit.button({
		text = if Theme.isHunter() then "Visit a shop" else "Visit a workshop",
		style = "primary",
		size = UDim2.new(1, 0, 0, 44),
		order = nextOrder(),
		zIndex = 2,
		onClick = function()
			Arsenal.shop(ctx, layer)
		end,
	})
	shopButton.Parent = content
	-- (v0.20) the Forge: stars and enchants for your weapons
	if ctx.actions.openForge then
		local forgeButton = Kit.button({
			text = "Visit the Forge",
			style = "ghost",
			size = UDim2.new(1, 0, 0, 40),
			order = nextOrder(),
			zIndex = 2,
			onClick = function()
				ctx.actions.openForge()
			end,
		})
		forgeButton.Parent = content
	end
	-- (what each weapon asks, against your stats as the server counts them)
	if ctx.actions.buildView then
		task.spawn(function()
			local view = ctx.actions.buildView()
			if type(view) ~= "table" or not content.Parent then
				return
			end
			local stats = {}
			for _, s in view.stats or {} do
				stats[s.id] = s.value
			end
			for _, d in content:GetDescendants() do
				local id = d.Name == "Asks" and d:GetAttribute("Weapon")
				if id then
					local text, met = Arsenal.asks(id, stats)
					if text then
						(d :: any).Text = text;
						(d :: any).TextColor3 = if met then C.sub else C.crimsonHi
					end
				end
			end
		end)
	end
end

-- ── (builds) what's worn (life.wearables, from Hunter/Wearables) ─────────────

-- one worn slot, or one piece in the wardrobe or the Jeweller's case: small, so eleven fit
local function wearTile(parent: Instance, item: any?, slotName: string, order: number, buttons: { any }?, note: string?, noteColor: Color3?): Frame
	local r = Arsenal.rarity(item and item.rarity)
	local dim = item ~= nil and item.canWear == false
	local tile = new("Frame", {
		Name = if item then "Worn" else "Empty",
		BackgroundColor3 = C.panelLo,
		BackgroundTransparency = if item then 0 else 0.4,
		BorderSizePixel = 0,
		LayoutOrder = order,
		ZIndex = 2,
		Parent = parent,
	}, {
		Kit.corner(6),
		Kit.stroke(if item then r.color else C.stroke, 1, if item and not dim then 0.15 else 0.5),
		Kit.padding(6, 8, 6, 8),
		Kit.list(4),
	})
	if item then
		new("Frame", { BackgroundColor3 = r.color, BorderSizePixel = 0, Size = UDim2.new(1, 16, 0, 22), Position = UDim2.fromOffset(-8, -6), ZIndex = 2, Parent = new("Folder", { Name = "Glow", Parent = tile }) }, {
			Kit.corner(6),
			new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 1) }), Rotation = 90 }),
		})
	end
	-- (every line wraps and the tile grows: the rows of the grid stand as tall as their tallest)
	Kit.caps({
		Text = string.upper(slotName) .. (if item then "  ·  " .. (item.grade or "?") .. "  ·  " .. string.upper(r.name) else "  ·  EMPTY"),
		Size = UDim2.new(1, 0, 0, 14),
		AutomaticSize = Enum.AutomaticSize.Y,
		TextWrapped = true,
		TextSize = 11,
		TextColor3 = if item then r.color else C.faint,
		LayoutOrder = 1,
		ZIndex = 3,
		Parent = tile,
	})
	if item then
		Kit.text({ Text = Format.escape(item.name or "?"), FontFace = F.displayMed, TextSize = 14, TextColor3 = if dim then C.faint else C.text, Size = UDim2.new(1, 0, 0, 17), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, LayoutOrder = 2, ZIndex = 3, Parent = tile })
		local effect = item.effect or ""
		if item.setName then
			effect = item.setName .. ". " .. effect
		end
		Kit.text({ Text = Format.escape(effect), FontFace = F.uiMedium, TextSize = 11, TextColor3 = if dim then C.faint elseif item.synergyOn then C.strange else C.accentHi, Size = UDim2.new(1, 0, 0, 14), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, LayoutOrder = 3, ZIndex = 3, Parent = tile })
	else
		Kit.text({ Text = "Gates, chests, the Jeweller and quests.", FontFace = F.serifItalic, TextSize = 11, TextColor3 = C.faint, Size = UDim2.new(1, 0, 0, 14), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, LayoutOrder = 2, ZIndex = 3, Parent = tile })
	end
	if note then
		Kit.text({ Text = note, FontFace = F.displayMed, TextSize = 11, TextColor3 = noteColor or C.faint, Size = UDim2.new(1, 0, 0, 14), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, LayoutOrder = 4, ZIndex = 3, Parent = tile })
	end
	if buttons and #buttons > 0 then
		local row = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 24), LayoutOrder = 5, ZIndex = 3, Parent = tile }, {
			Kit.list(6, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Right),
		})
		for i, b in buttons do
			local btn = Kit.button({ text = b.text, style = b.style or "ghost", size = UDim2.new(0, b.width or 74, 0, 22), order = i, zIndex = 3, textSize = 11, enabled = b.enabled ~= false, onClick = b.onClick })
			btn.Parent = row
		end
	end
	return tile
end

local function wearColumns(content: Instance): number
	local w = (content :: any).AbsoluteSize.X
	if w <= 0 then
		return 2
	end
	return if w >= 760 then 4 elseif w >= 520 then 3 else 2
end

-- a grid of wear tiles whose rows grow to fit (a UIGridLayout's cells are one fixed height, so
-- a long effect was cut off): add(i, tile) puts the tile in its row, and every tile of a row
-- stands as tall as the row's tallest
local function wearGrid(parent: Instance, order: number, columns: number, name: string): (Frame, (number, Frame) -> ())
	local holder = new("Frame", { Name = name, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order, ZIndex = 2, Parent = parent }, {
		Kit.list(8),
	})
	local rows: { Frame } = {}
	local width = UDim2.new(1 / columns, -math.ceil(8 * (columns - 1) / columns), 0, 0)
	local function add(i: number, tile: Frame)
		local at = math.ceil(i / columns)
		local row = rows[at]
		if not row then
			-- (each tile stretched to the row's tallest; the size check below does it too where a
			-- layout can't)
			local layout = Kit.list(8, Enum.FillDirection.Horizontal)
			pcall(function()
				(layout :: any).ItemLineAlignment = Enum.ItemLineAlignment.Stretch
			end)
			row = new("Frame", { Name = "Row", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = at, ZIndex = 2, Parent = holder }, { layout })
			rows[at] = row
			local thisRow = row
			Kit.onChange(thisRow, "AbsoluteSize", function()
				local h = thisRow.AbsoluteSize.Y
				for _, t in thisRow:GetChildren() do
					local fit = t:FindFirstChild("RowHeight")
					if fit and fit:IsA("UISizeConstraint") and math.abs(fit.MinSize.Y - h) > 0.5 and t:IsA("GuiObject") and t.AbsoluteSize.Y < h - 0.5 then
						fit.MinSize = Vector2.new(0, h)
					end
				end
			end)
		end
		tile.Size = width
		tile.AutomaticSize = Enum.AutomaticSize.Y
		new("UISizeConstraint", { Name = "RowHeight", Parent = tile })
		tile.Parent = row
	end
	return holder, add
end

-- the gear page's WEARING section: the slots, the build's synergies, the sets you have pieces
-- of, the wardrobe and where it all comes from (with the odds)
function Arsenal.wearing(ctx, content: Instance, refresh, layer: Instance, nextOrder: () -> number)
	local life = ctx.state.life
	local W = life.wearables
	local worn = 0
	for _, s in W.slots do
		if s.item then
			worn += 1
		end
	end
	heading(content, string.format("Wearing  ·  %d of %d", worn, #W.slots), nextOrder(), C.accentHi)
	if #(W.totals or {}) > 0 then
		Kit.text({ Name = "WornTotals", Text = "All of it: " .. table.concat(W.totals, "  ·  "), FontFace = F.displayMed, TextSize = 13, TextColor3 = C.good, LayoutOrder = nextOrder(), ZIndex = 2, Parent = content })
	end
	local cols = wearColumns(content)
	local g, addTile = wearGrid(content, nextOrder(), cols, "WornSlots")
	for i, s in W.slots do
		local buttons = nil
		if s.item then
			buttons = { { text = "Take off", onClick = function()
				ctx.actions.wear("wearRemove", { slot = s.id }, refresh)
			end } }
		end
		addTile(i, wearTile(g, s.item, s.name, i, buttons))
	end
	-- the archetype's synergies
	for _, syn in W.synergies or {} do
		Kit.text({ Text = Format.color(string.upper(Format.escape(syn.name)), C.strange) .. "  ·  " .. Format.escape(syn.desc or ""), FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.text, LayoutOrder = nextOrder(), ZIndex = 2, Parent = content })
	end
	-- the sets: worn and owned pieces, each bonus lit when it's on
	if #(W.sets or {}) > 0 then
		heading(content, "Wearable sets", nextOrder(), C.accentHi)
		for _, st in W.sets do
			local lines = { Format.color(string.upper(Format.escape(st.name)), if st.worn >= 2 then C.accentHi else C.sub) .. Format.color(string.format("  ·  %d of %d worn%s", st.worn, st.of, if st.have > st.worn then string.format(" (%d owned)", st.have) else ""), C.faint) }
			for _, t in st.tiers do
				table.insert(lines, Format.color(string.format("%s %d pieces: ", if t.on then "●" else "○", t.n), if t.on then C.good else C.faint) .. Format.color(Format.escape(t.desc), if t.on then C.text else C.faint))
			end
			local names = {}
			for _, pc in st.pieces do
				table.insert(names, Format.color(Format.escape(pc.name), if pc.worn then C.good elseif pc.owned then C.text else C.faint))
			end
			table.insert(lines, table.concat(names, Format.color("  ·  ", C.faint)))
			Kit.text({ Name = "Set_" .. st.id, Text = table.concat(lines, "\n"), FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.text, LayoutOrder = nextOrder(), ZIndex = 2, Parent = content })
		end
	end
	-- the wardrobe
	local wr = W.wardrobe or {}
	heading(content, string.format("Wardrobe  ·  %d of %d", #wr, W.wardrobeMax or 60), nextOrder())
	if #wr == 0 then
		Kit.text({ Text = "What you find, buy or take off waits here. Wear it, or sell it to the Jeweller.", FontFace = F.serifItalic, TextSize = 13, TextColor3 = C.faint, LayoutOrder = nextOrder(), ZIndex = 2, Parent = content })
	else
		local list = table.clone(wr)
		-- best first: grade (the letters don't sort, so by number), then rarity, then name
		local GRADE = { E = 1, D = 2, C = 3, B = 4, A = 5, S = 6 }
		table.sort(list, function(a, b)
			local ga, gb = GRADE[a.grade or "E"] or 0, GRADE[b.grade or "E"] or 0
			if ga ~= gb then
				return ga > gb
			end
			local ra, rb = Arsenal.rarity(a.rarity).rank, Arsenal.rarity(b.rarity).rank
			if ra ~= rb then
				return ra > rb
			end
			return (a.name or "") < (b.name or "")
		end)
		local wg, addWear = wearGrid(content, nextOrder(), cols, "Wardrobe")
		for i, it in list do
			local buttons = {
				{ text = "Wear", style = "primary", enabled = it.canWear ~= false, onClick = function()
					ctx.actions.wear("wearEquip", { id = it.id }, refresh)
				end },
				{ text = "Sell " .. Format.moneyShort(it.value or 0), width = 84, onClick = function()
					ctx.actions.wear("wearSell", { id = it.id }, refresh)
				end },
			}
			addWear(i, wearTile(wg, it, it.kindName or it.kind or "", i, buttons, if it.canWear == false then (it.why or "Not yet") else nil, C.crimsonHi))
		end
	end
	-- the Jeweller, and where wearables come from
	local jb = Kit.button({
		name = "OpenJeweller",
		text = "Visit the Jeweller",
		style = "primary",
		size = UDim2.new(1, 0, 0, 40),
		order = nextOrder(),
		zIndex = 2,
		onClick = function()
			Arsenal.jeweller(ctx, layer, refresh)
		end,
	})
	jb.Parent = content
	heading(content, "Where wearables come from", nextOrder(), C.faint)
	Kit.text({ Name = "WearOdds", Text = Format.escape(table.concat(W.odds or {}, "\n")), FontFace = F.ui, TextSize = 11, TextColor3 = C.sub, LayoutOrder = nextOrder(), ZIndex = 2, Parent = content })
end

-- the Jeweller: ten pieces this year (best first), what they cost, and the odds
function Arsenal.jeweller(ctx, layer: Instance, after)
	local Sheets = require(script.Parent.Sheets) :: any
	local sheet = Sheets.open(layer, "Jeweller", nil, { tall = true, wide = true })
	local function fill()
		clear(sheet.content)
		local life = ctx.state.life
		local W = life.wearables
		if not W then
			return
		end
		local order = 0
		local function nextOrder()
			order += 1
			return order
		end
		Kit.text({
			Text = Format.color(Format.money(life.money, ctx.info), C.money) .. Format.color("  ·  new stock every year  ·  sells back at 35% of worth", C.faint),
			FontFace = F.displayMed,
			TextSize = 15,
			LayoutOrder = nextOrder(),
			ZIndex = 2,
			Parent = sheet.content,
		})
		Kit.text({ Text = "Worked pieces for Hunters: rings, chains, bands and mantles with a little mana set in each. Nothing here is for Robux, and a price is a price.", FontFace = F.serifItalic, TextSize = 13, TextColor3 = C.sub, LayoutOrder = nextOrder(), ZIndex = 2, Parent = sheet.content })
		local g, addStock = wearGrid(sheet.content, nextOrder(), columnsFor(sheet.content), "Stock")
		for i, it in W.shop or {} do
			local note, color
			if not it.enabled and it.reason then
				note, color = it.reason, C.faint
			else
				note = Format.money(it.price, ctx.info) .. (if it.listPrice then " (was " .. Format.moneyShort(it.listPrice) .. ")" else "")
				color = C.money
			end
			if it.canWear == false and it.why then
				note ..= "  ·  " .. it.why
			end
			addStock(i, wearTile(g, it, it.kindName or it.kind or "", i, if it.enabled then { { text = "Buy", style = "primary", onClick = function()
				ctx.actions.wear("wearBuy", { id = it.id }, function()
					fill()
					if after then
						after()
					end
				end)
			end } } else nil, note, color))
		end
		heading(sheet.content, "Where wearables come from", nextOrder(), C.faint)
		Kit.text({ Text = Format.escape(table.concat(W.odds or {}, "\n")), FontFace = F.ui, TextSize = 12, TextColor3 = C.sub, LayoutOrder = nextOrder(), ZIndex = 2, Parent = sheet.content })
	end
	fill()
	return sheet
end

-- ── the Workshop ───────────────────────────────────────────────────────────

-- the shop's tabs: one per kind of thing the pack sells (its gear slots), then homes and sets
local TAB_NAMES = { weapon = "Weapons", tool = "Weapons", armor = "Armour", coat = "Coats", charm = "Charms", arm = "Arms", ride = "Rides" }
local CLASS_NAMES = { fighter = "Fighter", mage = "Mage", assassin = "Assassin", tanker = "Tank", ranger = "Ranger", healer = "Healer" }
local CLASS_ORDER = { "fighter", "assassin", "ranger", "mage", "tanker", "healer" }
local GRADES = { "E", "D", "C", "B", "A", "S" }
local PAGE = 30
Arsenal.SHOP_PAGE = PAGE

local function shopTabs(ctx, life): { any }
	local present, anySet = {}, false
	for _, it in life.shop or {} do
		present[it.slot] = true
		if it.set ~= nil then
			anySet = true
		end
	end
	local tabs = {}
	-- (the old packs keep an All tab first; a Hunter's shop is too big for one page)
	if not Theme.isHunter() then
		table.insert(tabs, { id = "all", name = "All" })
	end
	local seen = {}
	for _, slot in (ctx.info and ctx.info.gearSlots) or { "tool", "coat", "charm", "arm" } do
		local name = TAB_NAMES[slot]
		if name and present[slot] and not seen[name] then
			seen[name] = true
			table.insert(tabs, { id = slot, name = name })
		end
	end
	if type(life.homes) == "table" and #life.homes > 0 then
		table.insert(tabs, { id = "homes", name = "Homes" })
	end
	if anySet then
		table.insert(tabs, { id = "set", name = "Sets" })
	end
	return tabs
end

-- a row of small buttons that wraps on a narrow screen
local function chips(parent: Instance, order: number, width: number, list: { any }, current: string, pick: (string) -> ()): Frame
	local row = new("Frame", { Name = "Chips", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order, ZIndex = 2, Parent = parent })
	new("UIGridLayout", { CellSize = UDim2.fromOffset(width, 34), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = row })
	for i, c in list do
		local b = Kit.button({
			name = "Chip_" .. c.id,
			text = c.name,
			style = if c.id == current then "primary" else "ghost",
			size = UDim2.fromOffset(width, 34),
			order = i,
			zIndex = 2,
			textSize = 13,
			onClick = function()
				pick(c.id)
			end,
		})
		b.Parent = row
	end
	return row
end

-- the HOMES tab: a home of your own (pack.homes.shop; Engine/Market.homesView)
local function homesTab(ctx, content: Instance, life: any, nextOrder: () -> number, fill: () -> ())
	Kit.text({ Text = "A home of your own. A bigger home is a bigger place to walk round in the city, with a forge bench, a gear rack and more room for your things. Your old home is sold for half when you move.", FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.sub, LayoutOrder = nextOrder(), ZIndex = 2, Parent = content })
	local g = grid(content, nextOrder(), columnsFor(content), 200)
	for i, h in life.homes or {} do
		local bits = { "Size " .. tostring(h.tier) .. " of 6", "+" .. tostring(h.storage) .. " room", Format.money(h.upkeep, ctx.info) .. " a year" }
		local note, color
		if h.owned then
			note, color = "You live here", C.good
		elseif not h.enabled and h.reason then
			note, color = h.reason, C.faint
		else
			note, color = Format.money(h.price, ctx.info), C.money
		end
		local buttons = nil
		if h.owned and ctx.actions.sellHome then
			buttons = { { text = "Sell for " .. Format.moneyShort(math.floor(h.price * 0.5 + 0.5)), style = "ghost", width = 150, onClick = function()
				ctx.actions.sellHome(fill)
			end } }
		elseif h.enabled and ctx.actions.buyHome then
			buttons = { { text = "Buy", style = "primary", onClick = function()
				ctx.actions.buyHome(h.id, fill)
			end } }
		end
		Arsenal.tile(g, { name = h.name, rarity = ({ "common", "uncommon", "rare", "epic", "legendary", "unreal" })[h.tier] or "common", slot = "home", desc = h.desc, effect = table.concat(bits, "  ·  ") }, i, {
			dim = not h.enabled and not h.owned,
			carried = h.owned,
			note = note,
			noteColor = color,
			buttons = buttons,
		})
	end
end

function Arsenal.shop(ctx, layer: Instance)
	local Sheets = require(script.Parent.Sheets) :: any
	local sheet = Sheets.open(layer, if Theme.isHunter() then "Shop" else "Workshop", nil, { tall = true, wide = true })
	local tab: string? = nil
	local class, rank = "all", "all"
	local shown = PAGE
	local function fill()
		clear(sheet.content)
		local life = ctx.state.life
		local sets = setNames(ctx)
		local order = 0
		local function nextOrder()
			order += 1
			return order
		end
		Kit.text({
			Text = Format.color(Format.money(life.money, ctx.info), C.money) .. Format.color("  ·  buying doesn't use an action  ·  what you replace goes in your stash", C.faint),
			FontFace = F.displayMed,
			TextSize = 15,
			LayoutOrder = nextOrder(),
			ZIndex = 2,
			Parent = sheet.content,
		})
		-- tabs
		local tabs = shopTabs(ctx, life)
		if tab == nil or not (function()
			for _, t in tabs do
				if t.id == tab then
					return true
				end
			end
			return false
		end)() then
			tab = if tabs[1] then tabs[1].id else "all"
		end
		chips(sheet.content, nextOrder(), 96, tabs, tab :: string, function(id)
			tab, class, rank, shown = id, "all", "all", PAGE
			fill()
		end)
		if tab == "homes" then
			homesTab(ctx, sheet.content, life, nextOrder, fill)
			return
		end
		local weapons = tab == "weapon" or tab == "tool"
		-- (weapons: by class and by grade, every class at every grade)
		if weapons then
			local classes = { { id = "all", name = "All" } }
			local have = {}
			for _, item in life.shop or {} do
				if item.slot == tab and item.class then
					have[item.class] = true
				end
			end
			for _, c in CLASS_ORDER do
				if have[c] then
					table.insert(classes, { id = c, name = CLASS_NAMES[c] })
				end
			end
			if #classes > 2 then
				chips(sheet.content, nextOrder(), 86, classes, class, function(id)
					class, shown = id, PAGE
					fill()
				end)
			end
			local ranks = { { id = "all", name = "All" } }
			for _, gl in GRADES do
				table.insert(ranks, { id = gl, name = gl .. "-grade" })
			end
			chips(sheet.content, nextOrder(), 86, ranks, rank, function(id)
				rank, shown = id, PAGE
				fill()
			end)
		end
		-- the stock, grouped by rarity (weapons: by grade), best first
		local list = {}
		for _, item in life.shop or {} do
			if tab == "all" or item.slot == tab or (tab == "set" and item.set ~= nil) then
				if (class == "all" or item.class == class) and (rank == "all" or item.grade == rank) then
					table.insert(list, item)
				end
			end
		end
		table.sort(list, function(a, b)
			if tab == "set" and (a.set or "") ~= (b.set or "") then
				return (a.set or "") < (b.set or "")
			end
			if weapons and (a.rank or 0) ~= (b.rank or 0) then
				return (a.rank or 0) < (b.rank or 0)
			end
			local ra, rb = Arsenal.rarity(a.rarity).rank, Arsenal.rarity(b.rarity).rank
			if ra ~= rb then
				return if weapons then ra < rb else ra > rb
			end
			return (a.price or 0) < (b.price or 0)
		end)
		local lastGroup = nil
		local g = nil
		local cols = columnsFor(sheet.content)
		for i, item in list do
			if i > shown then
				break
			end
			local group = if tab == "set" then (sets[item.set] or item.set) elseif weapons and item.grade then item.grade .. "-grade" else Arsenal.rarity(item.rarity).name
			if group ~= lastGroup then
				lastGroup = group
				heading(sheet.content, group, nextOrder(), if tab == "set" or weapons then C.accentHi else Arsenal.rarity(item.rarity).color)
				g = grid(sheet.content, nextOrder(), cols, 180)
			end
			local it = table.clone(item)
			it.setName = it.set and sets[it.set]
			local note, color
			if item.owned then
				note, color = "You own this", C.good
			elseif not item.enabled and item.reason then
				note, color = item.reason, C.faint
			else
				note = Format.money(item.price, ctx.info) .. (if item.listPrice then Format.color(" (was " .. Format.moneyShort(item.listPrice) .. ")", C.faint) else "")
				color = C.money
			end
			if item.shelf and not item.owned then
				note ..= Format.color("  ·  this year only", C.faint)
			end
			Arsenal.tile(g :: any, it, i, {
				dim = not item.enabled and not item.owned,
				carried = item.owned,
				note = note,
				noteColor = color,
				buttons = if item.enabled and not item.owned then { { text = "Buy", style = "primary", onClick = function()
					ctx.actions.buyGear(item.id, fill)
				end } } else nil,
			})
		end
		if #list > shown then
			local more = Kit.button({
				name = "ShowMore",
				text = string.format("Show more (%d left)", #list - shown),
				style = "ghost",
				size = UDim2.new(1, 0, 0, 40),
				order = nextOrder(),
				zIndex = 2,
				onClick = function()
					shown += PAGE
					fill()
				end,
			})
			more.Parent = sheet.content
		end
		if #list == 0 then
			Kit.text({ Text = "Nothing here for you yet.", FontFace = F.serifItalic, TextSize = 13, TextColor3 = C.faint, LayoutOrder = nextOrder(), ZIndex = 2, Parent = sheet.content })
		end
	end
	fill()
	return sheet
end

return Arsenal
