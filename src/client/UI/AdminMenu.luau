--[[
	The mod menu (admins only; the server checks every action: server/Admin.luau).
		AdminMenu.open(ctx, layer) -> the sheet
	Open it from the MOD button at the top right, with F2, with /mod in chat, or from the Menu.

	BitLeveling's tabs (Theme.isHunter):
	  World    world events (and their live city side), the walked city's own events (a Dungeon
	           Break, a world boss, a Gate storm, crystal rain, a red alarm, a patrol), today's
	           event, an announcement (filtered like chat)
	  Gates    open a Gate in the city (rank, Red Gate, Double Dungeon, a break, where, the kind
	           of place), or put one in front of the life as a card to walk into (GO IN)
	  Hunter   rank, class, Hunter Level (to 1,000), mastery (V awakens), ascendant stars,
	           limits to 999, the Leveler, Rank Day and Licence Day again, any stat
	  Gear     weapons by class, grade, stars and Shiny, chests, money in billions, titles,
	           rides, any gear, the account's gifts
	  City     the taxi with no wait, heal the body, homes, guilds (join, leave, found)
	  Story    the two world arcs, any event, conditions, flags
	  Look     the look, part by part
	  Talents  the talent (by this game's rarities) and traits, to give or take away
	  Codes    the redeem codes that are live, make one, take one away
	  Effects  any class's move, by slot, element and awakened, on the picked player's screen

	The other packs: Server, Player, Talents, Look, Power, Fights, Codes, Effects.
]]

local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local Format = require(script.Parent.Format)
local Sheets = require(script.Parent.Sheets)
local Vfx = require(script.Parent.Vfx)
local Arena = require(script.Parent.Arena)
local World3D = require(script.Parent.World3D)
local Fx3D = require(script.Parent.Fx3D)
local Emblem = require(script.Parent.Emblem)

local C = Theme.colors
local F = Theme.fonts
local new = Kit.new

local AdminMenu = {}

local HUNTER_TABS = { "World", "Gates", "Hunter", "Gear", "City", "Story", "Look", "Talents", "Codes", "Effects" }
local OTHER_TABS = { "Server", "Player", "Talents", "Look", "Power", "Fights", "Codes", "Effects" }
-- (v0.18) every tab has its icon (UI/Emblem.luau)
local TAB_ICON = {
	Server = "tab.city", Player = "tab.you", Talents = "misc.star", Look = "tab.light",
	Power = "stat.strength", Fights = "misc.fight", Codes = "cur.lunacy", Effects = "act.star",
	World = "act.tv", Gates = "act.gate", Hunter = "tab.ranks", Gear = "act.shield", City = "act.map", Story = "tab.story",
}
-- the tabs that act on the picked player
local PLAYER_TABS = { Player = true, Talents = true, Look = true, Power = true, Fights = true, Effects = true, Gates = true, Hunter = true, Gear = true, City = true, Story = true }
-- the talents' rarities when the pack sends none (the server sends the pack's own: catalog.tiers)
local FALLBACK_TIERS = {
	{ id = "common", name = "Common", color = Color3.fromRGB(190, 190, 196) },
	{ id = "uncommon", name = "Uncommon", color = Color3.fromRGB(120, 200, 140) },
	{ id = "rare", name = "Rare", color = Color3.fromRGB(100, 160, 240) },
	{ id = "epic", name = "Epic", color = Color3.fromRGB(180, 110, 240) },
	{ id = "legendary", name = "Legendary", color = Color3.fromRGB(255, 196, 80) },
	{ id = "unreal", name = "Unreal", color = Color3.fromRGB(255, 70, 90) },
}
local RANKS = { "E", "D", "C", "B", "A", "S" }
local SLOT_NAMES = { { "Q", "Quick" }, { "E", "Move" }, { "R", "Power" }, { "T", "Guard" }, { "G", "Ultimate" } }

-- a section heading: an accent bar, an icon, the title in capitals
local function sectionTitle(parent: Instance, text: string, order: number, icon: string?, color: Color3?)
	local col = color or C.accentHi
	local holder = new("Frame", { Name = "Heading", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 30), LayoutOrder = order, ZIndex = 2, Parent = parent })
	new("Frame", { BackgroundColor3 = col, BorderSizePixel = 0, Position = UDim2.fromOffset(0, 7), Size = UDim2.fromOffset(4, 18), ZIndex = 3, Parent = holder }, { Kit.corner(2) })
	local x = 12
	if icon then
		local ok, e = pcall(Emblem.make, icon, 18, col)
		if ok and e then
			e.Position = UDim2.fromOffset(12, 6)
			e.ZIndex = 3
			e.Parent = holder
			x = 36
		end
	end
	Kit.caps({ Text = text, FontFace = F.display, TextSize = 15, TextColor3 = C.text, Position = UDim2.fromOffset(x, 6), Size = UDim2.new(1, -x, 0, 20), ZIndex = 3, Parent = holder })
	new("Frame", { BackgroundColor3 = C.stroke, BackgroundTransparency = 0.5, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 1), ZIndex = 3, Parent = holder })
	return holder
end

-- a line of help under a heading
local function note(parent: Instance, text: string, order: number)
	return Kit.text({
		Text = text,
		FontFace = F.ui,
		TextSize = 12,
		TextColor3 = C.sub,
		TextWrapped = true,
		AutomaticSize = Enum.AutomaticSize.Y,
		Size = UDim2.new(1, 0, 0, 0),
		LayoutOrder = order,
		ZIndex = 2,
		Parent = parent,
	})
end

-- a small rounded label
local function badge(parent: Instance, text: string, color: Color3, order: number)
	return new("TextLabel", {
		BackgroundColor3 = color,
		BackgroundTransparency = 0.82,
		BorderSizePixel = 0,
		Size = UDim2.new(0, 0, 0, 24),
		AutomaticSize = Enum.AutomaticSize.X,
		FontFace = F.uiBold,
		TextSize = 12,
		TextColor3 = color,
		Text = text,
		LayoutOrder = order,
		ZIndex = 3,
		Parent = parent,
	}, { Kit.corner(12), Kit.padding(0, 10, 0, 10), Kit.stroke(color, 1, 0.55) })
end

-- the pack's stats (info.stats.order), then Sanity (MP), money and age (and renown, elsewhere)
local function statKeys(ctx): { string }
	local out = {}
	for _, key in (ctx.info and ctx.info.stats and ctx.info.stats.order) or {} do
		table.insert(out, key)
	end
	for _, key in { "sanity", "money", "age", "renown" } do
		if not (key == "sanity" and ctx.info and ctx.info.noSanity) and not (key == "renown" and Theme.isHunter()) then
			table.insert(out, key)
		end
	end
	return out
end

local function textBox(parent: Instance, order: number, placeholder: string, width: UDim?): TextBox
	local box: TextBox = new("TextBox", {
		Name = "Input",
		BackgroundColor3 = C.panelLo,
		BorderSizePixel = 0,
		Size = UDim2.new(width or UDim.new(1, 0), UDim.new(0, 34)),
		Text = "",
		PlaceholderText = placeholder,
		PlaceholderColor3 = C.faint,
		ClearTextOnFocus = false,
		FontFace = F.ui,
		TextSize = 14,
		TextColor3 = C.text,
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = order,
		ZIndex = 2,
		Parent = parent,
	}, { Kit.corner(2), Kit.stroke(C.stroke, 1, 0.2), Kit.padding(0, 10, 0, 10) }) :: any
	return box
end

local function row(parent: Instance, order: number): Frame
	return new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order, ZIndex = 2, Parent = parent }, {
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Wraps = true, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
end

local function chip(parent: Instance, name: string, text: string, style: string, order: number, onClick)
	-- (side padding only: a 30 px chip has room for the letters' tails, a "g" or a "y")
	local b = Kit.button({ name = name, text = text, plain = true, style = style, size = UDim2.new(0, 0, 0, 30), autoSize = Enum.AutomaticSize.X, order = order, textSize = 12, zIndex = 2, onClick = onClick })
	Kit.padding(0, 10, 0, 10).Parent = b
	b.TextWrapped = false
	b.Parent = parent
	return b
end

-- (v0.18) a talent as a card: rarity stripe and colour, what it does, and two buttons
local function talentCard(parent: Instance, t, tier, order: number, isTheirs: boolean, has: boolean, onSet, onToggle)
	local card = new("Frame", { Name = "Talent_" .. t.id, BackgroundColor3 = C.panel, BorderSizePixel = 0, LayoutOrder = order, ZIndex = 2, Parent = parent }, {
		Kit.corner(6), Kit.stroke(tier.color, if isTheirs then 2 else 1, if isTheirs then 0.05 else 0.55),
	})
	new("Frame", { BackgroundColor3 = tier.color, BorderSizePixel = 0, Position = UDim2.fromOffset(6, 6), Size = UDim2.new(0, 4, 1, -12), ZIndex = 3, Parent = card }, { Kit.corner(2) })
	Kit.text({ Text = Format.escape(t.name or t.id), FontFace = F.uiBold, TextSize = 15, TextColor3 = C.text, AutomaticSize = Enum.AutomaticSize.None, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(18, 8), Size = UDim2.new(1, -28, 0, 18), ZIndex = 3, Parent = card })
	Kit.caps({ Text = tier.name, FontFace = F.displayMed, TextSize = 11, TextColor3 = tier.color, Position = UDim2.fromOffset(18, 28), Size = UDim2.new(1, -28, 0, 14), ZIndex = 3, Parent = card })
	Kit.text({ Text = Format.escape(t.desc or ""), FontFace = F.ui, TextSize = 12, TextColor3 = C.sub, AutomaticSize = Enum.AutomaticSize.None, Position = UDim2.fromOffset(18, 46), Size = UDim2.new(1, -28, 0, 46), ZIndex = 3, Parent = card })
	Kit.button({ name = "SetTalent_" .. t.id, text = if isTheirs then "Their talent" else "Make it their talent", style = if isTheirs then "ghost" else "primary", size = UDim2.new(0.5, -14, 0, 28), position = UDim2.new(0, 18, 1, -36), textSize = 12, zIndex = 3, enabled = not isTheirs, onClick = onSet, parent = card })
	Kit.button({ name = "ToggleTalent_" .. t.id, text = if has then "Take away" else "Add as an extra", style = if has then "danger" else "secondary", size = UDim2.new(0.5, -14, 0, 28), position = UDim2.new(0.5, 4, 1, -36), textSize = 12, zIndex = 3, onClick = onToggle, parent = card })
	return card
end

-- a trait as a card: what it is, how it's earned, and give / take away
local function traitCard(parent: Instance, t, order: number, has: boolean, onToggle)
	local col = if t.earned then C.accentHi else C.sub
	local card = new("Frame", { Name = "Trait_" .. t.id, BackgroundColor3 = C.panel, BorderSizePixel = 0, LayoutOrder = order, ZIndex = 2, Parent = parent }, {
		Kit.corner(6), Kit.stroke(if has then C.accentHi else C.stroke, 1, if has then 0.1 else 0.45),
	})
	Kit.text({ Text = Format.escape(t.name or t.id), FontFace = F.uiBold, TextSize = 14, TextColor3 = C.text, AutomaticSize = Enum.AutomaticSize.None, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -24, 0, 18), ZIndex = 3, Parent = card })
	Kit.caps({ Text = if t.earned then "Earned by itself" elseif has then "They have it" else "Trait", FontFace = F.displayMed, TextSize = 11, TextColor3 = col, Position = UDim2.fromOffset(12, 27), Size = UDim2.new(1, -24, 0, 14), ZIndex = 3, Parent = card })
	Kit.text({ Text = Format.escape(t.desc or ""), FontFace = F.ui, TextSize = 12, TextColor3 = C.sub, AutomaticSize = Enum.AutomaticSize.None, Position = UDim2.fromOffset(12, 44), Size = UDim2.new(1, -24, 0, 30), ZIndex = 3, Parent = card })
	Kit.button({ name = "ToggleTrait_" .. t.id, text = if has then "Take away" else "Give", style = if has then "danger" else "primary", size = UDim2.new(1, -24, 0, 26), position = UDim2.new(0, 12, 1, -32), textSize = 12, zIndex = 3, onClick = onToggle, parent = card })
	return card
end

-- A searchable list of { id, name }: shows up to `limit` matches as buttons named prefix .. id
local function pickList(parent: Instance, order: number, items, placeholder: string, onPick, limit: number?, selected: string?, prefix: string?)
	local holder = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order, ZIndex = 2, Parent = parent }, { Kit.list(4) })
	local search = textBox(holder, 1, placeholder)
	local results = row(holder, 2)
	local function refresh()
		Sheets.clear(results)
		local q = string.lower(search.Text)
		local shown = 0
		for _, item in items or {} do
			if shown >= (limit or 24) then
				break
			end
			if q == "" or string.find(string.lower(item.name), q, 1, true) or string.find(string.lower(item.id), q, 1, true) then
				shown += 1
				chip(results, (prefix or "Pick_") .. item.id, item.name, if item.id == selected then "primary" else "secondary", shown, function()
					onPick(item)
				end)
			end
		end
		if shown == 0 then
			Kit.caps({ Text = "Nothing matches", FontFace = F.displayMed, TextSize = 12, TextColor3 = C.faint, Size = UDim2.new(1, 0, 0, 20), ZIndex = 2, Parent = results })
		end
	end
	search:GetPropertyChangedSignal("Text"):Connect(refresh)
	refresh()
	return holder
end

local function tierColor(t): Color3
	if typeof(t.color) == "Color3" then
		return t.color
	elseif type(t.color) == "table" and #t.color >= 3 then
		return Color3.fromRGB(t.color[1], t.color[2], t.color[3])
	end
	return C.sub
end

function AdminMenu.open(ctx, layer: Instance)
	local hunter = Theme.isHunter()
	local TABS = if hunter then HUNTER_TABS else OTHER_TABS
	local sheet = Sheets.open(layer, "MOD   /   Hunter control room", nil, { wide = true, center = true })
	local content = sheet.content
	local state = nil
	local target: number? = nil
	-- (the owner's menu opens on the live city's controls: the World tab has them on top)
	local tab = if hunter then "World" else "Server"
	-- (v0.18) the Talents tab's filters, kept while the menu redraws
	local tf = { tier = "all", query = "", traitQuery = "", show = 24, traitShow = 18, earnedOnly = false }
	-- (BitLeveling) what the Hunter tabs have picked, kept while the menu redraws
	local hs = { liveRank = 0, gateRank = 3, gateKind = "gate", where = "near", dungeon = nil, wClass = nil, wStars = 3, wShiny = false, fxClass = nil, fxSlot = "G", fxElement = nil, fxAwake = false }
	local fill

	local catalog = nil -- (v0.18) sent once, when the menu opens; kept here after that

	-- the talents' rarities, as this pack names them
	local function tiers()
		local out = {}
		for _, t in (catalog and catalog.tiers) or (ctx.info and ctx.info.talentTiers) or {} do
			if t.id then
				table.insert(out, { id = t.id, name = t.name or t.id, color = tierColor(t) })
			end
		end
		return if #out > 0 then out else FALLBACK_TIERS
	end

	-- (v0.18) plays one 3D effect for real: you (or a dummy, with no life going) and a training
	-- dummy in the gym. The stage covers everything under the cinema layer, this menu too, and
	-- gives it back when it closes. (The packs that fight in turns.)
	local previewing = false
	local function preview3D(label: string, play)
		local stageLayer = ctx.cinemaLayer
		if previewing or not stageLayer or not World3D.available(ctx) then
			return
		end
		previewing = true
		local life = ctx.state.life
		local me = if life and life.appearance
			then { key = "me", name = life.name or "You", appearance = life.appearance, me = true }
			else { key = "me", name = "Dummy", dummy = true }
		local holder = new("Frame", { Name = "FxPreview", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = stageLayer })
		local ok, arena = pcall(Arena.open, ctx, holder, {
			set = "gym",
			time = "night",
			seed = "preview",
			left = { me },
			right = { { key = "dummy", name = "Training dummy", dummy = true } },
			rect = { 0.1, 0.16, 0.9, 0.68 },
		})
		if not ok or not arena then
			holder:Destroy()
			previewing = false
			return
		end
		Kit.caps({
			Text = "Preview: " .. label,
			FontFace = F.display,
			TextSize = 20,
			TextColor3 = C.accentHi,
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -64),
			Size = UDim2.new(0.8, 0, 0, 26),
			TextXAlignment = Enum.TextXAlignment.Center,
			ZIndex = 5,
			Parent = holder,
		})
		task.spawn(function()
			task.wait(0.7)
			pcall(play, arena)
			task.wait(2.8)
			pcall(arena.close, arena)
			holder:Destroy()
			previewing = false
		end)
	end
    local pending=false
	local function call(payload)
		if pending or sheet.isClosed() then return end
        pending=true
        ctx.actions.adminCall(payload, function(res)
            pending=false
            if sheet.isClosed() then return end
			if res and res.admin then
				state = res.admin
				if state.catalog then
					catalog = state.catalog
				else
					state.catalog = catalog
				end
			end
			if res and ctx.toast then
				ctx.toast(if res.ok then (res.toast or "Done.") else (res.error or "That didn't work."))
			end
			fill()
		end)
	end
	local function onTarget(payload)
		payload.target = target
		call(payload)
	end
    local problem
    local dispatchRank=1
    local pendingDispatch
    local group=if game:GetService("RunService"):IsStudio() then "Test kit" else "Gates"
    local categories={
        Gates={{"gate","Public Gate"},{"red","Red Gate"},{"double","Double dungeon"},{"break","Dungeon break"}},
        Events={{"crystalRain","Crystal rain"},{"patrol","City patrol"},{"evacuation","Evacuation"},{"gateStorm","Gate storm"}},
        Bosses={{"vigil","Vigil • Empty Throne"},{"arcflash","Arcflash • Storms"},{"vesper","Vesper • Furnace Hound"}},
        ["Test kit"]={{"inspect","Inspect city load"},{"case","Weapon case"},{"prism","Mana crystal"},{"gold","Enchanted crystal"},{"chest","Room chest"},{"bossChest","Boss chest"},{"hollow","Hollow cache"},{"low","Set HP to 15%"},{"heal","Recover HP"},{"supplies","Workshop supplies"}}
    }
    function fill()
		Sheets.clear(content)
		if sheet.isClosed() then
			return
		end
		if not state then
			Kit.text({ Text = problem or "Loading...", FontFace = F.serifItalic, TextSize = 14, TextColor3 = C.sub, ZIndex = 2, Parent = content })
			return
		end
		local cat = state.catalog or {}
		local order = 0
		local function nextOrder()
			order += 1
			return order
		end
		local function heading(text: string, icon: string?)
			sectionTitle(content, text, nextOrder(), icon)
		end
		local function help(text: string)
			note(content, text, nextOrder())
		end
		local function bigButton(name: string, text: string, style: string, onClick)
			Kit.button({ name = name, text = text, style = style, size = UDim2.new(1, 0, 0, 34), order = nextOrder(), textSize = 13, zIndex = 2, onClick = onClick }).Parent = content
		end
		local function nothingHere(text: string)
			Kit.text({ Text = text, FontFace = F.serifItalic, TextSize = 13, TextColor3 = C.faint, LayoutOrder = nextOrder(), ZIndex = 2, Parent = content })
		end

		-- the tabs: a grid of icon buttons, the open one lit
		local wide = content.AbsoluteSize.X >= 560
		local perRow = if #TABS > 8 then 5 elseif wide then 8 else 4
		local tabs = new("Frame", { Name = "Tabs", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = nextOrder(), ZIndex = 2, Parent = content }, {
			new("UIGridLayout", { CellSize = UDim2.new(1 / perRow, -6, 0, 58), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
		})
		for i, name in TABS do
			local on = name == tab
			local b = Kit.button({ name = "AdminTab_" .. name, text = "", style = if on then "primary" else "secondary", size = UDim2.fromScale(1, 1), order = i, zIndex = 2, onClick = function()
				tab = name
				fill()
			end })
			b.Parent = tabs
			local okIcon, icon = pcall(Emblem.make, TAB_ICON[name] or "misc.star", 22, if on then C.onAccent else C.accentHi)
			if okIcon and icon then
				icon.AnchorPoint = Vector2.new(0.5, 0)
				icon.Position = UDim2.new(0.5, 0, 0, 7)
				icon.ZIndex = 3
				icon.Parent = b
			end
			Kit.caps({ Text = name, FontFace = F.displayMed, TextSize = 12, TextColor3 = if on then C.onAccent else C.text, TextXAlignment = Enum.TextXAlignment.Center, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -5), Size = UDim2.new(1, -4, 0, 16), ZIndex = 3, Parent = b })
		end

		-- ── Server (World): world events, today's event, an announcement ──
		if tab == "Server" or tab == "World" then
			-- (the owner's control room: the live city's Gates, events and bosses, by rank)
            if Theme.isHunter() then
                sectionTitle(content,string.format("Live city   /   %d gates   •   %d events",state.gateCount or 0,state.liveCount or 0),nextOrder())
                local function groupRow(name,items,columns,selected,cb)
                    local rows=math.ceil(#items/columns)
                    local holder=new("Frame",{Name=name,LayoutOrder=nextOrder(),BackgroundTransparency=1,Size=UDim2.new(1,0,0,rows*42),ZIndex=2,Parent=content})
                    new("UIGridLayout",{CellSize=UDim2.new(1/columns,-5,0,37),CellPadding=UDim2.fromOffset(5,5),SortOrder=Enum.SortOrder.LayoutOrder,Parent=holder})
                    for i,item in items do
                        local title=if type(item)=="table" then item[2] else item
                        Kit.button({name=name..i,text=title,order=i,textSize=12,style=if selected==i then "primary" else "secondary",size=UDim2.fromScale(1,1),zIndex=3,onClick=function() cb(item,i) end}).Parent=holder
                    end
                end
                local groups={"Gates","Events","Bosses"}
                if game:GetService("RunService"):IsStudio() then table.insert(groups,"Test kit") end
                groupRow("Category",groups,#groups,table.find(groups,group),function(choice) group=choice pendingDispatch=nil fill() end)
                local function control(label,cb)
                    Kit.button({text=label,style="secondary",size=UDim2.new(1,0,0,36),order=nextOrder(),textSize=13,zIndex=2,onClick=cb}).Parent=content
                end
                local ranks={"E","D","C","B","A","S"}
                groupRow("Rank",ranks,6,dispatchRank,function(_,i) dispatchRank=i pendingDispatch=nil fill() end)
                if pendingDispatch then
                    local pick=pendingDispatch
                    control("Confirm "..pick[2].."   •   "..ranks[dispatchRank].."-rank",function()
                        pendingDispatch=nil
                        call({op="dispatch",id=pick[1],rank=dispatchRank})
                    end)
                    control("Cancel",function() pendingDispatch=nil fill() end)
                else
                    groupRow("Dispatch",categories[group],if wide then 3 else 2,nil,function(option)
                        pendingDispatch=option
                        fill()
                    end)
                end
            end
			heading("World event" .. (if state.worldActive then "  ·  now: " .. tostring(state.worldName or state.worldActive) else ""), "act.tv")
			if hunter then
				help("Every player sees it. One with a city side starts that in the walked city too.")
			end
			local items = {}
			for _, we in cat.worldEvents or {} do
				table.insert(items, { id = we.id, name = we.name .. (if we.live then " (city)" else "") })
			end
			pickList(content, nextOrder(), items, "Search world events", function(item)
				call({ op = "world", id = item.id })
			end, nil, state.worldActive, "World_")
			if state.worldActive then
				bigButton("EndWorld", "End the world event", "danger", function()
					call({ op = "world", id = state.worldActive, on = false })
				end)
			end
			if hunter then
				heading("The walked city's events", "act.gate")
				if not state.liveCity then
					help("The live city isn't running on this server.")
				else
					help("Now, for everyone walking the city. Pick a rank, or let the city choose.")
					local rankRow = row(content, nextOrder())
					chip(rankRow, "LiveRank_any", "Any rank", if hs.liveRank == 0 then "primary" else "secondary", 0, function()
						hs.liveRank = 0
						fill()
					end)
					for r, L in RANKS do
						chip(rankRow, "LiveRank_" .. L, L .. "-rank", if hs.liveRank == r then "primary" else "secondary", r, function()
							hs.liveRank = r
							fill()
						end)
					end
					local evRow = row(content, nextOrder())
					for i, k in cat.live or {} do
						if i%3==1 and i>1 then evRow=row(content,nextOrder()) end
                        chip(evRow, "Live_" .. k.id, k.name, if k.id == "worldBoss" or k.id == "break" then "primary" else "secondary", i, function()
							call({ op = "liveEvent", kind = k.id, rank = if hs.liveRank > 0 then hs.liveRank else nil })
						end)
					end
					if #(state.liveEvents or {}) > 0 then
						local now = {}
						for _, ev in state.liveEvents do
							table.insert(now, tostring(ev.title or ev.kind))
						end
						help("Running now: " .. table.concat(now, ", ") .. ".")
					end
				end
			end
			if #(cat.daily or {}) > 0 then
				heading("Today's event" .. (if state.daily then "  ·  now: " .. state.daily else ""))
				pickList(content, nextOrder(), cat.daily, "Search daily events", function(item)
					call({ op = "daily", id = item.id })
				end, nil, state.daily, "Daily_")
			end
			heading("Announcement", "misc.bell")
			help("Filtered like chat.")
			local msg = textBox(content, nextOrder(), "Type an announcement for everyone")
			bigButton("Announce", "Announce", "primary", function()
				call({ op = "announce", text = msg.Text })
			end)
			return
		end

		-- ── Codes ──
		if tab == "Codes" then
			-- (the pack's own words for its two currencies: the server reads them as the store's keys)
			local premium = (ctx.info and ctx.info.meta and ctx.info.meta.premiumName) or "Lunacy" -- (info.lunacy is their balance, a number)
			local glow = (ctx.info and ctx.info.meta and ctx.info.meta.glowName) or "Light"
			local pKey = string.lower((string.gsub(premium, "%s", "")))
			local gKey = string.lower((string.gsub(glow, "%s", "")))
			-- a grant as Config writes it ("lunacy:60") -> in this pack's words ("crystals:60")
			local function grantWords(g: string): string
				local kind, rest = string.match(g, "^(%a+)(:.*)$")
				if kind == "lunacy" then
					return pKey .. rest
				elseif kind == "light" then
					return gKey .. rest
				end
				return g
			end
			heading("Live codes")
			help("Players type them in the store.")
			if #(state.codes or {}) == 0 then
				nothingHere("No codes yet.")
			end
			for _, c in state.codes or {} do
				local line = row(content, nextOrder())
				local words = {}
				for _, g in c.grants or {} do
					table.insert(words, if type(g) == "string" then grantWords(g) else tostring(g))
				end
				Kit.text({ Text = string.format("<b>%s</b>  ·  %s%s%s", Format.escape(c.code), Format.escape(table.concat(words, ", ")), if c.builtIn then "  ·  in Config" else "", if c.expires then "  ·  expires " .. os.date("%Y-%m-%d", c.expires) else ""), FontFace = F.ui, TextSize = 13, TextColor3 = C.text, Size = UDim2.new(0.7, 0, 0, 30), ZIndex = 2, Parent = line })
				if not c.builtIn then
					chip(line, "RemoveCode_" .. c.code, "Remove", "danger", 2, function()
						call({ op = "codeRemove", code = c.code })
					end)
				end
			end
			heading("Make a code")
			local codeBox = textBox(content, nextOrder(), "The code (3-24 letters/numbers), e.g. SUMMER")
			local grantsBox = textBox(content, nextOrder(), "What it gives: " .. pKey .. ":100, " .. gKey .. ":5, rolls:3, boost:heal")
			local noteBox = textBox(content, nextOrder(), "Message when it's redeemed (optional)")
			local daysBox = textBox(content, nextOrder(), "Days until it expires (empty = never)")
			local presets = row(content, nextOrder())
			for i, p in { { "100 " .. premium, pKey .. ":100" }, { "500 " .. premium, pKey .. ":500" }, { "10 " .. glow, gKey .. ":10" }, { "5 rolls", "rolls:5" }, { "Second Wind", "boost:heal" } } do
				chip(presets, "Preset_" .. i, p[1], "secondary", i, function()
					grantsBox.Text = if grantsBox.Text == "" then p[2] else grantsBox.Text .. ", " .. p[2]
				end)
			end
			Kit.button({ name = "MakeCode", text = "Make it live", style = "primary", size = UDim2.new(1, 0, 0, 36), order = nextOrder(), textSize = 14, zIndex = 2, onClick = function()
				call({ op = "codeAdd", code = codeBox.Text, grants = grantsBox.Text, note = noteBox.Text, days = tonumber(daysBox.Text) })
			end }).Parent = content
			return
		end

		-- ── (the other packs) Effects: the fight's effects on your own screen ──
		if tab == "Effects" and not hunter then
			heading("Preview the 3D fight effects")
			help(if World3D.available(ctx)
				then "Each one plays on the 3D stage for a few seconds, then the menu comes back."
				else "The 3D stage is off (Settings, 3D fight effects), so these can't play.")
			local fx3 = row(content, nextOrder())
			local function hit(opts)
				return function(ar)
					ar:strike("me", "dummy", opts)
				end
			end
			local list3 = {
				{ "Hit", hit({}) },
				{ "Heavy hit", hit({ heavy = true }) },
				{ "Critical", hit({ crit = true }) },
				{ "Burn", hit({ status = "burn" }) },
				{ "Bleed", hit({ status = "bleed" }) },
				{ "Lightning", function(ar)
					local a, b = ar:actor("me"), ar:actor("dummy")
					if a and b then
						Fx3D.lightning(ar.w, ar:hitPos(a) + Vector3.new(0, 1.5, 0), ar:hitPos(b), C.accentHi)
						ar.w:shake("medium")
					end
				end },
				{ "Guard", function(ar) ar:guard("me") end },
				{ "Heal", function(ar) ar:heal("me") end },
				{ "Phase change", function(ar) ar:phase("dummy", C.crimsonHi) end },
				{ "Knock down", function(ar) ar:down("dummy") end },
				{ "Victory", function(ar) ar:victory("me") end },
				{ "Big shake", function(ar) ar.w:shake("huge") end },
			}
			for i, e in list3 do
				chip(fx3, "Fx3_" .. i, e[1], "secondary", i, function()
					preview3D(e[1], e[2])
				end)
			end
			heading("Preview the battle effects")
			local fx = row(content, nextOrder())
			local at = Vector2.new(0.5, 0.45)
			local screen = layer
			local list = {
				{ "Hit", function() Vfx.impact(screen, at, { shake = true }) end },
				{ "Heavy hit", function() Vfx.impact(screen, at, { heavy = true, shake = true }) end },
				{ "Burn", function() Vfx.impact(screen, at, { status = "burn" }) end },
				{ "Bleed", function() Vfx.impact(screen, at, { status = "bleed" }) end },
				{ "Heal", function() Vfx.heal(screen, at) end },
				{ "Guard", function() Vfx.guard(screen, at) end },
				{ "Damage number", function() Vfx.number(screen, at, "128", C.accentHi, true) end },
				{ "Banner", function() Vfx.banner(screen, "Phase 2", "The boss gets serious.", C.crimsonHi) end },
				{ "Confetti", function() Vfx.confetti(screen) end },
			}
			for i, e in list do
				chip(fx, "Fx_" .. i, e[1], "secondary", i, e[2])
			end
			return
		end

		if not PLAYER_TABS[tab] then
			return
		end

		-- the rest are about one player
		heading("Player", "tab.you")
		local pick = row(content, nextOrder())
		local selected = nil
		for i, p in state.players do
			if target == nil and i == 1 then
				target = p.userId
			end
			if p.userId == target then
				selected = p
			end
			chip(pick, "Player_" .. p.userId, p.name, if p.userId == target then "primary" else "secondary", i, function()
				target = p.userId
				fill()
			end)
		end
		if not selected then
			return
		end
		local life = selected.life
		local tierList = tiers()
		local tierOf = {}
		for _, t in tierList do
			tierOf[t.id] = t
		end
		-- (v0.18) who they are, as a card: the name big, the rest as badges
		local head = new("Frame", { Name = "PlayerCard", BackgroundColor3 = C.panel, BackgroundTransparency = 0.05, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = nextOrder(), ZIndex = 2, Parent = content }, {
			Kit.corner(6), Kit.stroke(C.accent, 1, 0.55), Kit.padding(10, 12, 10, 12), Kit.list(6),
		})
		Kit.text({
			Text = if life then string.format("%s %s", Format.escape(life.first), Format.escape(life.last)) else Format.escape(selected.name or "") .. "  ·  no life started",
			FontFace = F.display,
			TextSize = 22,
			TextColor3 = C.text,
			LayoutOrder = 1,
			ZIndex = 3,
			Parent = head,
		})
		if life then
			local badges = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2, ZIndex = 3, Parent = head }, {
				new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Wraps = true, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
			})
			local talentDef = nil
			for _, t in cat.talents or {} do
				if t.id == life.talent then
					talentDef = t
				end
			end
			local n = 0
			local function add(text: string, color: Color3)
				n += 1
				badge(badges, text, color, n)
			end
			add("Age " .. tostring(life.age) .. (if life.alive then "" else "  ·  dead"), if life.alive then C.text else C.crimsonHi)
			add(tostring(life.formName or life.form or "Unawakened"), C.sub)
			if hunter then
				if life.class then
					local cname = life.class
					for _, c in cat.classes or {} do
						if c.id == life.class then
							cname = c.name
						end
					end
					add(cname, C.accentHi)
				end
				if life.level then
					add("Level " .. tostring(life.level), C.accentHi)
				end
				if life.leveler then
					add("The Leveler", C.crimsonHi)
				end
				if life.guild then
					add(life.guild, C.sub)
				end
				add(if life.walking then "In the city" else "Not in the city", C.sub)
			end
			if talentDef then
				local tier = tierOf[talentDef.tier or ""]
				add("Talent: " .. talentDef.name, if tier then tier.color else C.accentHi)
			end
			add(Format.money(life.money, ctx.info), C.accentHi)
			if life.lifespan then
				add("Lifespan ~" .. tostring(life.lifespan), C.sub)
			end
			add(tostring(#(life.traits or {})) .. " traits", C.sub)
			if life.style then
				add(string.upper(tostring(life.style)) .. "  ·  mastery " .. tostring(life.mastery or 0), C.sub)
			end
			if life.pending then
				add("Deciding", C.crimsonHi)
			end
		end
		local living = life ~= nil and life.alive

		-- ── (v0.18) Talents: set a talent, add extras, give and take away traits ──
		if tab == "Talents" then
			if not living then
				nothingHere("They aren't living a life right now.")
				return
			end
			local wideCards = content.AbsoluteSize.X >= 560
			local owned = {}
			for _, id in life.traits or {} do
				owned[id] = true
			end
			local byId = {}
			for _, t in cat.talents or {} do
				byId[t.id] = t
			end
			for _, t in cat.traits or {} do
				byId[t.id] = t
			end
			-- what they have now (tap one to take it away)
			heading("What they have now", "tab.you")
			help("Tap one to take it away.")
			local mine = new("Frame", { Name = "Owned", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = nextOrder(), ZIndex = 2, Parent = content }, {
				new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Wraps = true, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
			})
			local n = 0
			for _, id in life.traits or {} do
				n += 1
				local def = byId[id]
				local tier = def and def.tier and tierOf[def.tier]
				local b = chip(mine, "Owned_" .. id, (if id == life.talent then "Talent: " else "") .. ((def and def.name) or id), "secondary", n, function()
					onTarget({ op = "trait", id = id, on = false })
				end)
				if tier then
					(b :: any).TextColor3 = tier.color
				end
			end
			if n == 0 then
				Kit.caps({ Text = "Nothing yet", FontFace = F.displayMed, TextSize = 12, TextColor3 = C.faint, Size = UDim2.new(1, 0, 0, 20), ZIndex = 2, Parent = mine })
			end

			-- talents: rarity, search
			heading("Talents  ·  " .. tostring(#(cat.talents or {})), "misc.star")
			local tierRow = row(content, nextOrder())
			chip(tierRow, "Tier_all", "Every rarity", if tf.tier == "all" then "primary" else "secondary", 0, function()
				tf.tier, tf.show = "all", 24
				fill()
			end)
			for i, t in tierList do
				local b = chip(tierRow, "Tier_" .. t.id, t.name, if tf.tier == t.id then "primary" else "secondary", i, function()
					tf.tier, tf.show = t.id, 24
					fill()
				end)
				if tf.tier ~= t.id then
					(b :: any).TextColor3 = t.color
				end
			end
			local search = textBox(content, nextOrder(), "Search talents by name or what they do")
			search.Text = tf.query
			local grid = new("Frame", { Name = "TalentGrid", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = nextOrder(), ZIndex = 2, Parent = content }, {
				new("UIGridLayout", { CellSize = UDim2.new(if wideCards then 0.5 else 1, -6, 0, 136), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
			})
			local moreTalents = row(content, nextOrder())
			local function talents()
				Sheets.clear(grid)
				Sheets.clear(moreTalents)
				local q = string.lower(tf.query)
				local shown, matching = 0, 0
				for _, t in cat.talents or {} do
					local okTier = tf.tier == "all" or t.tier == tf.tier
					local okQ = q == "" or string.find(string.lower(t.name or ""), q, 1, true) ~= nil or string.find(string.lower(t.desc or ""), q, 1, true) ~= nil
					if okTier and okQ then
						matching += 1
						if shown < tf.show then
							shown += 1
							talentCard(grid, t, tierOf[t.tier or ""] or tierList[1], shown, t.id == life.talent, owned[t.id] == true, function()
								onTarget({ op = "talent", id = t.id })
							end, function()
								onTarget({ op = "trait", id = t.id, on = if owned[t.id] then false else nil })
							end)
						end
					end
				end
				if matching == 0 then
					Kit.caps({ Text = "No talent matches", FontFace = F.displayMed, TextSize = 12, TextColor3 = C.faint, Size = UDim2.new(1, 0, 0, 20), ZIndex = 2, Parent = moreTalents })
				elseif matching > shown then
					chip(moreTalents, "MoreTalents", "Show more  (" .. tostring(matching - shown) .. " left)", "ghost", 1, function()
						tf.show += 24
						talents()
					end)
				end
			end
			search:GetPropertyChangedSignal("Text"):Connect(function()
				tf.query = search.Text
				tf.show = 24
				talents()
			end)
			talents()

			-- traits
			heading("Traits  ·  " .. tostring(#(cat.traits or {})), "thread.life")
			local traitFilters = row(content, nextOrder())
			chip(traitFilters, "EarnedOnly", if tf.earnedOnly then "Showing: earned by itself" else "Showing: every trait", if tf.earnedOnly then "primary" else "secondary", 1, function()
				tf.earnedOnly = not tf.earnedOnly
				tf.traitShow = 18
				fill()
			end)
			local traitSearch = textBox(content, nextOrder(), "Search traits by name or what they do")
			traitSearch.Text = tf.traitQuery
			local tgrid = new("Frame", { Name = "TraitGrid", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = nextOrder(), ZIndex = 2, Parent = content }, {
				new("UIGridLayout", { CellSize = UDim2.new(if wideCards then 0.333 else 1, -6, 0, 112), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
			})
			local moreTraits = row(content, nextOrder())
			local function traits()
				Sheets.clear(tgrid)
				Sheets.clear(moreTraits)
				local q = string.lower(tf.traitQuery)
				local shown, matching = 0, 0
				for _, t in cat.traits or {} do
					local okE = not tf.earnedOnly or t.earned
					local okQ = q == "" or string.find(string.lower(t.name or ""), q, 1, true) ~= nil or string.find(string.lower(t.desc or ""), q, 1, true) ~= nil
					if okE and okQ then
						matching += 1
						if shown < tf.traitShow then
							shown += 1
							traitCard(tgrid, t, shown, owned[t.id] == true, function()
								onTarget({ op = "trait", id = t.id, on = if owned[t.id] then false else nil })
							end)
						end
					end
				end
				if matching == 0 then
					Kit.caps({ Text = "No trait matches", FontFace = F.displayMed, TextSize = 12, TextColor3 = C.faint, Size = UDim2.new(1, 0, 0, 20), ZIndex = 2, Parent = moreTraits })
				elseif matching > shown then
					chip(moreTraits, "MoreTraits", "Show more  (" .. tostring(matching - shown) .. " left)", "ghost", 1, function()
						tf.traitShow += 18
						traits()
					end)
				end
			end
			traitSearch:GetPropertyChangedSignal("Text"):Connect(function()
				tf.traitQuery = traitSearch.Text
				tf.traitShow = 18
				traits()
			end)
			traits()
			return
		end

		-- any stat (past the limit: the limit rises to meet it)
		local function statLines()
			for _, key in statKeys(ctx) do
				local line = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 34), LayoutOrder = nextOrder(), ZIndex = 2, Parent = content })
				local current = if key == "sanity" then life.sanity elseif key == "money" then life.money elseif key == "age" then life.age elseif key == "renown" then life.renown else life.stats[key]
				local cap = life.caps and life.caps[key]
				local def = ctx.info and ctx.info.stats and ctx.info.stats.defs and ctx.info.stats.defs[key]
				local label = if def and type(def.name) == "string" then def.name elseif key == "sanity" and hunter then "MP" else key
				Kit.caps({ Text = label .. "  (" .. tostring(current) .. (if cap then " / " .. tostring(cap) else "") .. ")", FontFace = F.displayMed, TextSize = 13, TextColor3 = C.sub, Size = UDim2.new(0.5, 0, 1, 0), ZIndex = 2, Parent = line })
				local box = textBox(line, 0, "value", UDim.new(0.3, 0))
				box.Position = UDim2.fromScale(0.5, 0)
				Kit.button({ name = "Set_" .. key, text = "Set", style = "secondary", size = UDim2.new(0.2, -4, 1, 0), position = UDim2.new(0.8, 4, 0, 0), textSize = 13, zIndex = 2, onClick = function()
					onTarget({ op = "stat", stat = key, value = tonumber(box.Text) })
				end }).Parent = line
			end
		end

		-- ── (the other packs) Player ──
		if tab == "Player" then
			local gifts = row(content, nextOrder())
			for i, g in {
				{ "+5 rolls", { op = "rolls", amount = 5 } },
				{ "+10 " .. ((ctx.info and ctx.info.meta and ctx.info.meta.glowName) or "Glow"), { op = "glow", amount = 10 } },
				{ "+200 " .. ((ctx.info and ctx.info.meta and ctx.info.meta.premiumName) or "Lunacy"), { op = "lunacy", amount = 200 } },
				{ "+5,000 money", { op = "stat", stat = "money", value = ((life and life.money) or 0) + 5000 } },
				{ "Unlock everything", { op = "unlockAll" } },
				{ "Heal", { op = "heal" } },
				{ "End this life", { op = "kill" } },
			} do
				chip(gifts, "Gift_" .. i, g[1], if g[2].op == "kill" then "danger" else "secondary", i, function()
					onTarget(table.clone(g[2]))
				end)
			end
			if not living then
				return
			end
			heading("Set a stat")
			help("Past the limit, the limit rises to meet it.")
			statLines()
			heading("Make an event happen")
			pickList(content, nextOrder(), cat.events, "Search events by name or id", function(item)
				onTarget({ op = "event", id = item.id })
			end, 20, nil, "Event_")
			if #(cat.styles or {}) > 0 then
				heading("Fighting style and mastery")
				local masteryBox = textBox(content, nextOrder(), "Mastery, then pick a style")
				pickList(content, nextOrder(), cat.styles, "Search styles", function(item)
					onTarget({ op = "style", id = item.id, mastery = tonumber(masteryBox.Text) })
				end)
			end
			if #(cat.forms or {}) > 0 then
				heading("What they are")
				pickList(content, nextOrder(), cat.forms, "Search forms", function(item)
					onTarget({ op = "form", id = item.id })
				end, nil, life.form)
			end
			heading("Give gear")
			pickList(content, nextOrder(), cat.gear, "Search gear", function(item)
				onTarget({ op = "gear", id = item.id })
			end, nil, nil, "Gear_")
			heading("Conditions")
			help("Tap to add one. Cure them all below.")
			pickList(content, nextOrder(), cat.conditions, "Search conditions", function(item)
				onTarget({ op = "condition", id = item.id })
			end)
			bigButton("CureAll", "Cure everything", "secondary", function()
				onTarget({ op = "condition", id = "any", on = false })
			end)
			if #(cat.careers or {}) > 0 then
				heading("Career (rank in the box)")
				local rankBox = textBox(content, nextOrder(), "Rank (0 = first), then pick a career")
				pickList(content, nextOrder(), cat.careers, "Search careers", function(item)
					onTarget({ op = "career", id = item.id, rank = tonumber(rankBox.Text) })
				end)
			end
			if #(cat.factions or {}) > 0 then
				heading("Faction standing")
				help("From -100 to 100.")
				local repBox = textBox(content, nextOrder(), "Value, then pick a faction")
				pickList(content, nextOrder(), cat.factions, "Search factions", function(item)
					onTarget({ op = "rep", id = item.id, value = tonumber(repBox.Text) })
				end)
			end
			heading("Flags")
			local flagBox = textBox(content, nextOrder(), "A flag id")
			local flagRow = row(content, nextOrder())
			chip(flagRow, "FlagOn", "Set", "secondary", 1, function()
				onTarget({ op = "flag", id = flagBox.Text })
			end)
			chip(flagRow, "FlagOff", "Clear", "ghost", 2, function()
				onTarget({ op = "flag", id = flagBox.Text, on = false })
			end)
			return
		end

		if not living then
			nothingHere("They aren't living a life right now.")
			return
		end

		-- ── Look: character customization ──
		if tab == "Look" then
			chip(row(content, nextOrder()), "RandomLook", "Random look", "secondary", 1, function()
				onTarget({ op = "look", random = true })
			end)
			for _, catId in cat.lookOrder or {} do
				local def = cat.looks[catId]
				if def then
					heading(def.name .. "  ·  now: " .. tostring(life.look and life.look[catId] or "default"))
					pickList(content, nextOrder(), def.options, "Search " .. string.lower(def.name), function(item)
						onTarget({ op = "look", category = catId, id = item.id })
					end, if catId == "body" then 4 else 18, life.look and life.look[catId])
				end
			end
			return
		end

		-- ── (the other packs) Power ──
		if tab == "Power" then
			heading("Every stat at once")
			help("The limits rise to meet it.")
			local maxRow = row(content, nextOrder())
			for i, v in { 100, 200, 300 } do
				chip(maxRow, "MaxAll_" .. v, "All " .. v, if v >= 300 then "primary" else "secondary", i, function()
					onTarget({ op = "maxStats", value = v })
				end)
			end
			chip(maxRow, "MaxAll_cap", "All to their limit", "ghost", 5, function()
				onTarget({ op = "maxStats" })
			end)
			heading("Break a limit")
			help("Type a stat, or leave it empty for all.")
			local limStat = textBox(content, nextOrder(), "A stat, or empty for every stat")
			local limRow = row(content, nextOrder())
			for i, v in { 25, 50, 100, 200 } do
				chip(limRow, "Limit_" .. v, "+" .. v, "secondary", i, function()
					onTarget({ op = "limitBreak", stat = limStat.Text, amount = v })
				end)
			end
			if life.lifespan then
				heading("Lifespan (now about " .. tostring(life.lifespan) .. ")")
				local lifeRow = row(content, nextOrder())
				for i, v in { 10, 50, 100 } do
					chip(lifeRow, "Lifespan_" .. v, "+" .. v .. " years", "secondary", i, function()
						onTarget({ op = "lifespan", amount = v })
					end)
				end
			end
			return
		end

		-- ── (the other packs) Fights: a boss battle in turns ──
		if tab == "Fights" then
			heading("Boss battle in turns")
			help("It starts on their screen.")
			pickList(content, nextOrder(), cat.bosses, "Search bosses", function(item)
				onTarget({ op = "battle", id = item.id })
			end, 40)
			return
		end

		-- ════ BitLeveling ════

		-- ── Gates: open one in the city, or walk into one now ──
		if tab == "Gates" then
			heading("Rank and kind", "act.gate")
			local rankRow = row(content, nextOrder())
			for r, L in RANKS do
				chip(rankRow, "GateRank_" .. L, L .. "-rank", if hs.gateRank == r then "primary" else "secondary", r, function()
					hs.gateRank = r
					fill()
				end)
			end
			local kindRow = row(content, nextOrder())
			for i, k in { { "gate", "Gate" }, { "red", "Red Gate" }, { "double", "Double Dungeon" }, { "break", "Breaks open" } } do
				chip(kindRow, "GateKind_" .. k[1], k[2], if hs.gateKind == k[1] then "primary" else "secondary", i, function()
					hs.gateKind = k[1]
					fill()
				end)
			end
			heading("The kind of place inside" .. (if hs.dungeon then "  ·  " .. hs.dungeon else "  ·  any"))
			chip(row(content, nextOrder()), "GateType_any", "Any kind of place", if hs.dungeon == nil then "primary" else "secondary", 1, function()
				hs.dungeon = nil
				fill()
			end)
			pickList(content, nextOrder(), cat.dungeons, "Search kinds of place (cave, crypt, forest...)", function(item)
				hs.dungeon = item.id
				fill()
			end, 12, hs.dungeon, "GateType_")
			heading("Open it in the walked city")
			if not state.liveCity then
				help("The live city isn't running on this server.")
			else
				local whereRow = row(content, nextOrder())
				chip(whereRow, "GateWhere_near", "Near them", if hs.where == "near" then "primary" else "secondary", 0, function()
					hs.where = "near"
					fill()
				end)
				for i, d in cat.districts or {} do
					chip(whereRow, "GateWhere_" .. d.id, d.name, if hs.where == d.id then "primary" else "secondary", i, function()
						hs.where = d.id
						fill()
					end)
				end
				bigButton("OpenGate", "Open the Gate", "primary", function()
					local kind = if hs.gateKind == "red" or hs.gateKind == "double" then hs.gateKind else nil
					onTarget({ op = "gateSpawn", rank = hs.gateRank, kind = kind, breaks = hs.gateKind == "break", where = hs.where, dungeon = hs.dungeon })
				end)
				if state.gates then
					help(tostring(state.gates) .. " Gates are open in the city now.")
				end
			end
			heading("Walk into one now", "misc.fight")
			help("A card comes up on their screen: GO IN.")
			help("The rank above is what is really inside. A Red Gate and a Double Dungeon read lower at the door.")
			local cardRow = row(content, nextOrder())
			for i, k in { { "raid", "A Gate raid" }, { "red", "A Red Gate" }, { "double", "A Double Dungeon" }, { "break", "A Dungeon Break" }, { "city", "A Gate in the street" } } do
				chip(cardRow, "GateCard_" .. k[1], k[2], if i <= 3 then "primary" else "secondary", i, function()
					onTarget({ op = "gateCard", situation = k[1], rank = hs.gateRank, dungeon = hs.dungeon })
				end)
			end
			return
		end

		-- ── Hunter: rank, class, level, mastery, stars, limits, the Leveler, Rank Day ──
		if tab == "Hunter" then
			heading("Rank" .. (if life.rank and life.rank > 0 then "  ·  now " .. RANKS[life.rank] else "  ·  now Unawakened"), "tab.ranks")
			local rankRow = row(content, nextOrder())
			chip(rankRow, "Rank_0", "Unawakened", if (life.rank or 0) == 0 then "primary" else "secondary", 0, function()
				onTarget({ op = "rank", rank = 0 })
			end)
			for r, L in RANKS do
				chip(rankRow, "Rank_" .. L, L .. "-rank", if life.rank == r then "primary" else "secondary", r, function()
					onTarget({ op = "rank", rank = r })
				end)
			end
			heading("Class")
			local classRow = row(content, nextOrder())
			for i, c in cat.classes or {} do
				chip(classRow, "Class_" .. c.id, c.name, if life.class == c.id then "primary" else "secondary", i, function()
					onTarget({ op = "class", id = c.id })
				end)
			end
			heading("Hunter Level" .. (if life.level then "  ·  now " .. tostring(life.level) else ""))
			local lvRow = row(content, nextOrder())
			for i, v in { 1, 50, 100, 250, 500, 750, 1000 } do
				chip(lvRow, "Level_" .. v, "Level " .. Format.number(v), if v == 1000 then "primary" else "secondary", i, function()
					onTarget({ op = "level", level = v })
				end)
			end
			local lvLine = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 34), LayoutOrder = nextOrder(), ZIndex = 2, Parent = content })
			local lvBox = textBox(lvLine, 0, "Any level, 1 to 1,000", UDim.new(0.7, 0))
			Kit.button({ name = "SetLevel", text = "Set", style = "secondary", size = UDim2.new(0.3, -4, 1, 0), position = UDim2.new(0.7, 4, 0, 0), textSize = 13, zIndex = 2, onClick = function()
				onTarget({ op = "level", level = tonumber(lvBox.Text) })
			end }).Parent = lvLine
			heading("Every move's mastery")
			help("V awakens it.")
			local mRow = row(content, nextOrder())
			for i, m in { { 1, "I" }, { 3, "III" }, { 5, "V: awakened" }, { 10, "X: the last" } } do
				chip(mRow, "Mastery_" .. m[1], m[2], if m[1] == 5 then "primary" else "secondary", i, function()
					onTarget({ op = "mastery", rank = m[1] })
				end)
			end
			heading("Ascendant stars")
			help("Every star of their sky.")
			local sRow = row(content, nextOrder())
			for i, v in { 0, 1, 5, 10 } do
				chip(sRow, "Stars_" .. v, if v == 0 then "None" else "Rank " .. v, if v == 10 then "primary" else "secondary", i, function()
					onTarget({ op = "stars", ranks = v })
				end)
			end
			heading("Limits")
			local limRow = row(content, nextOrder())
			chip(limRow, "Limit999", "Limit break to 999", "primary", 1, function()
				onTarget({ op = "limit999" })
			end)
			chip(limRow, "MaxAll_999", "Every stat 999", "secondary", 2, function()
				onTarget({ op = "maxStats", value = 999 })
			end)
			chip(limRow, "MaxAll_cap", "Every stat to its limit", "ghost", 3, function()
				onTarget({ op = "maxStats" })
			end)
			heading("The Leveler" .. (if life.leveler then "  ·  they are" else ""))
			local lRow = row(content, nextOrder())
			chip(lRow, "MakeLeveler", "Make them the Leveler", if life.leveler then "ghost" else "primary", 1, function()
				onTarget({ op = "leveler" })
			end)
			if life.leveler then
				chip(lRow, "NotLeveler", "Not the Leveler", "secondary", 2, function()
					onTarget({ op = "leveler", on = false })
				end)
			end
			heading("Rank Day again")
			help("The card comes up now.")
			local rdRow = row(content, nextOrder())
			for r, L in RANKS do
				chip(rdRow, "RankDay_" .. L, "The orb reads " .. L, "secondary", r, function()
					onTarget({ op = "rankDay", rank = r })
				end)
			end
			chip(rdRow, "RankDay_leveler", "The Leveler", "primary", 7, function()
				onTarget({ op = "rankDay", leveler = true })
			end)
			chip(rdRow, "LicenceDay", "Licence Day", "secondary", 8, function()
				onTarget({ op = "licenceDay" })
			end)
			heading("Set a stat")
			help("Past the limit, the limit rises to meet it.")
			statLines()
			heading("This life")
			local endRow = row(content, nextOrder())
			chip(endRow, "Heal", "Heal", "secondary", 1, function()
				onTarget({ op = "heal" })
			end)
			chip(endRow, "Kill", "End this life", "danger", 2, function()
				onTarget({ op = "kill" })
			end)
			return
		end

		-- ── Gear: weapons, chests, money, titles, rides, any gear, the account's gifts ──
		if tab == "Gear" then
			heading("A weapon", "act.shield")
			local wcRow = row(content, nextOrder())
			chip(wcRow, "WClass_own", "Their class", if hs.wClass == nil then "primary" else "secondary", 0, function()
				hs.wClass = nil
				fill()
			end)
			for i, c in cat.classes or {} do
				chip(wcRow, "WClass_" .. c.id, c.name, if hs.wClass == c.id then "primary" else "secondary", i, function()
					hs.wClass = c.id
					fill()
				end)
			end
			local wsRow = row(content, nextOrder())
			for s = 1, 5 do
				chip(wsRow, "WStars_" .. s, s .. (if s == 1 then " star" else " stars"), if hs.wStars == s then "primary" else "secondary", s, function()
					hs.wStars = s
					fill()
				end)
			end
			chip(wsRow, "WShiny", if hs.wShiny then "Shiny: yes" else "Shiny: no", if hs.wShiny then "primary" else "secondary", 4, function()
				hs.wShiny = not hs.wShiny
				fill()
			end)
			local wRow = row(content, nextOrder())
			for g, L in RANKS do
				chip(wRow, "Weapon_" .. L, "Give " .. L .. "-rank", "primary", g, function()
					onTarget({ op = "weapon", grade = g, stars = hs.wStars, shiny = hs.wShiny, class = hs.wClass })
				end)
			end
			heading("A good chest", "misc.star")
			help("Money, a weapon and Forge spoils.")
			local cRow = row(content, nextOrder())
			for g, L in RANKS do
				chip(cRow, "Chest_" .. L, "Open " .. L, "secondary", g, function()
					onTarget({ op = "chest", grade = g })
				end)
			end
			if state.liveCity then
				local dRow = row(content, nextOrder())
				for g, L in RANKS do
					chip(dRow, "DropChest_" .. L, L .. " at their feet", "ghost", g, function()
						onTarget({ op = "chestDrop", grade = g })
					end)
				end
			end
			heading("Money", "cur.ahn")
			local moneyRow = row(content, nextOrder())
			for i, v in { 100, 1000, 10000, 100000 } do
				chip(moneyRow, "Money_" .. v, "+" .. Format.money(v, ctx.info), if v >= 10000 then "primary" else "secondary", i, function()
					onTarget({ op = "money", amount = v })
				end)
			end
			heading("Titles", "act.medal")
			chip(row(content, nextOrder()), "TitleAll", "Every title", "primary", 1, function()
				onTarget({ op = "title", id = "all" })
			end)
			pickList(content, nextOrder(), cat.titles, "Search titles (tap one to wear it)", function(item)
				onTarget({ op = "title", id = item.id })
			end, 12, nil, "Title_")
			heading("A ride", "act.bike")
			local rideRow = row(content, nextOrder())
			for i, r in cat.rides or {} do
				chip(rideRow, "Ride_" .. r.id, r.name, "secondary", i, function()
					onTarget({ op = "ride", id = r.id })
				end)
			end
			heading("Any gear")
			pickList(content, nextOrder(), cat.gear, "Search gear", function(item)
				onTarget({ op = "gear", id = item.id })
			end, nil, nil, "Gear_")
			heading("Their account")
			local gifts = row(content, nextOrder())
			for i, g in {
				{ "+5 rolls", { op = "rolls", amount = 5 } },
				{ "+10 " .. ((ctx.info and ctx.info.meta and ctx.info.meta.glowName) or "Glow"), { op = "glow", amount = 10 } },
				{ "+200 " .. ((ctx.info and ctx.info.meta and ctx.info.meta.premiumName) or "Lunacy"), { op = "lunacy", amount = 200 } },
				{ "Unlock every look", { op = "unlockAll" } },
			} do
				chip(gifts, "Gift_" .. i, g[1], "secondary", i, function()
					onTarget(table.clone(g[2]))
				end)
			end
			return
		end

		-- ── City: the taxi, healing, homes, guilds ──
		if tab == "City" then
			heading("The taxi (no wait)", "act.map")
			if not state.liveCity then
				help("The live city isn't running on this server.")
			elseif not life.walking then
				help("They aren't walking the city. WALK THE CITY first, then pick a stop.")
			end
			local goRow = row(content, nextOrder())
			for i, s in cat.stops or {} do
				chip(goRow, "Go_" .. s.id, s.name, "secondary", i, function()
					onTarget({ op = "teleport", to = s.id })
				end)
			end
			heading("Heal")
			chip(row(content, nextOrder()), "Revive", "Heal them, body and life", "primary", 1, function()
				onTarget({ op = "heal" })
			end)
			heading("A home" .. (if life.home then "  ·  now: " .. life.home else ""), "act.house")
			local homeRow = row(content, nextOrder())
			for i, hm in cat.homes or {} do
				chip(homeRow, "Home_" .. hm.id, hm.name, if life.home == hm.id then "primary" else "secondary", i, function()
					onTarget({ op = "home", id = hm.id })
				end)
			end
			heading("A guild" .. (if life.guild then "  ·  now: " .. life.guild else ""), "act.flag")
			local gRow = row(content, nextOrder())
			chip(gRow, "FoundGuild", "Found their own guild", "primary", 1, function()
				onTarget({ op = "guild", found = true })
			end)
			if life.guild then
				chip(gRow, "LeaveGuild", "Leave their guild", "danger", 2, function()
					onTarget({ op = "guild", leave = true })
				end)
			end
			pickList(content, nextOrder(), cat.guilds, "Search guilds to join (the strongest first)", function(item)
				onTarget({ op = "guild", id = item.id })
			end, 16, nil, "Guild_")
			return
		end

		-- ── Story: the world arcs, any event, conditions, flags ──
		if tab == "Story" then
			heading("A world arc, now", "tab.story")
			help("The rest comes a year at a time.")
			local arcRow = row(content, nextOrder())
			for i, a in cat.arcs or {} do
				chip(arcRow, "Arc_" .. a.id, a.name, "primary", i, function()
					onTarget({ op = "arc", id = a.id })
				end)
			end
			heading("Make an event happen")
			help("Now, over whatever is open.")
			pickList(content, nextOrder(), cat.events, "Search events by name or id", function(item)
				onTarget({ op = "event", id = item.id, force = true })
			end, 20, nil, "Event_")
			heading("Conditions")
			help("Tap to add one. Cure them all below.")
			pickList(content, nextOrder(), cat.conditions, "Search conditions", function(item)
				onTarget({ op = "condition", id = item.id })
			end, nil, nil, "Cond_")
			bigButton("CureAll", "Cure everything", "secondary", function()
				onTarget({ op = "condition", id = "any", on = false })
			end)
			heading("Flags")
			local flagBox = textBox(content, nextOrder(), "A flag id, e.g. licensed")
			local flagRow = row(content, nextOrder())
			chip(flagRow, "FlagOn", "Set", "secondary", 1, function()
				onTarget({ op = "flag", id = flagBox.Text })
			end)
			chip(flagRow, "FlagOff", "Clear", "ghost", 2, function()
				onTarget({ op = "flag", id = flagBox.Text, on = false })
			end)
			return
		end

		-- ── Effects: any class's move, on their screen (the walked city) ──
		if tab == "Effects" then
			heading("A move's effect, at their feet", "act.star")
			if not state.liveCity then
				help("The live city isn't running on this server.")
			elseif not life.walking then
				help("They aren't walking the city. WALK THE CITY first.")
			else
				help("Only the effect: nothing is hurt, nothing is spent.")
			end
			local fxClass = hs.fxClass or life.class or "fighter"
			local cRow = row(content, nextOrder())
			for i, c in cat.classes or {} do
				chip(cRow, "FxClass_" .. c.id, c.name, if fxClass == c.id then "primary" else "secondary", i, function()
					hs.fxClass = c.id
					fill()
				end)
			end
			local sRow = row(content, nextOrder())
			for i, s in SLOT_NAMES do
				chip(sRow, "FxSlot_" .. s[1], s[2] .. " (" .. s[1] .. ")", if hs.fxSlot == s[1] then "primary" else "secondary", i, function()
					hs.fxSlot = s[1]
					fill()
				end)
			end
			chip(sRow, "FxAwake", if hs.fxAwake then "Awakened: yes" else "Awakened: no", if hs.fxAwake then "primary" else "secondary", 6, function()
				hs.fxAwake = not hs.fxAwake
				fill()
			end)
			local eRow = row(content, nextOrder())
			chip(eRow, "FxEl_own", "Its own element", if hs.fxElement == nil then "primary" else "secondary", 0, function()
				hs.fxElement = nil
				fill()
			end)
			for i, e in cat.elements or {} do
				chip(eRow, "FxEl_" .. e.id, e.name, if hs.fxElement == e.id then "primary" else "secondary", i, function()
					hs.fxElement = e.id
					fill()
				end)
			end
			bigButton("PlayFx", "Play it", "primary", function()
				onTarget({ op = "abilityFx", class = fxClass, slot = hs.fxSlot, element = hs.fxElement, awakened = hs.fxAwake, tier = if life.rank and life.rank > 0 then life.rank else 6 })
			end)
			return
		end
	end

	fill()
	ctx.actions.adminCall({ op = "__state" }, function(res)
        if sheet.isClosed() then return end
        if not (res and res.admin and res.admin.catalog) then
            problem=(res and res.error) or "No moderation data returned. Reopen to retry."
            fill()
            return
        end
		if res and res.admin then
			state = res.admin
			catalog = state.catalog or catalog
			state.catalog = catalog
		end
		fill()
	end)
	return sheet
end

return AdminMenu
