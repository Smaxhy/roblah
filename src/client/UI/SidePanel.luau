--[[
	The side panels: the archive (lore), the City (today, the world, this server) and you.
	On a wide screen they sit left and right of the life column and stay open. On a phone
	they become one drawer that slides in over the column.

		local side = SidePanel.build(ctx, gui)    -- gui: its own ScreenGui
		side:open("lore" | "city" | "you")        -- opens the drawer, or flashes the panel
		side:setLife(view)   side:setMeta(meta)   side:setDaily(info)   side:setWorld(world)
		side:setChronicle(list)   side:addChronicle(entry)   side:setSurnames(state)
		side.wide                                 -- true while the panels are docked
]]

local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local Motion = require(script.Parent.Motion)
local Format = require(script.Parent.Format)
local Layout = require(script.Parent.Layout)
local AvatarView = require(script.Parent.AvatarView)
local Sheets = require(script.Parent.Sheets)
local Emblem = require(script.Parent.Emblem)
local Tip = require(script.Parent.Tip)
local DoTab = require(script.Parent.DoTab)
local HunterUi = require(script.Parent.HunterUi)

local C = Theme.colors
local F = Theme.fonts
local new = Kit.new

local SidePanel = {}
SidePanel.__index = SidePanel

local function clear(frame: Instance)
	for _, child in frame:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

local function ago(at: number?): string
	if not at then
		return ""
	end
	local s = math.max(0, os.time() - at)
	if s < 60 then
		return "just now"
	elseif s < 3600 then
		return math.floor(s / 60) .. "m ago"
	end
	return math.floor(s / 3600) .. "h ago"
end

-- a scrolling body that grows with its content
local function scroller(parent: Instance, position: UDim2, size: UDim2)
	return new("ScrollingFrame", {
		Name = "Body",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = position,
		Size = size,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = C.stroke,
		ZIndex = 2,
		Parent = parent,
	}, { Kit.padding(12, 16, 24, 16), Kit.list(12) })
end

-- (`part`: the part of the life it is about, for its quiet colour: Theme.part)
local function heading(parent: Instance, text: string, order: number, color: Color3?, part: string?)
	return Kit.caps({
		Text = text,
		FontFace = F.display,
		TextSize = 12,
		-- (graphite: a section's label is grey, or grey with a little of its part's colour)
		TextColor3 = if Theme.flags.graphite then C.sub:Lerp(Theme.part(part) or C.sub, 0.6) else color or C.crimsonHi,
		LayoutOrder = order,
		ZIndex = 2,
		Parent = parent,
	})
end

local function card(parent: Instance, order: number, accent: Color3?)
	local f = Kit.panel({
		BackgroundColor3 = if Theme.flags.graphite then C.panelHi else C.panelLo,
		LayoutOrder = order,
		ZIndex = 2,
		Parent = parent,
	}, nil, accent)
	if Theme.flags.graphite then
		-- (on a panel a card is a lighter fill and nothing more: no box in a box)
		local line = f:FindFirstChildOfClass("UIStroke")
		if line then
			line.Transparency = 1
		end
	end
	Kit.padding(12, 14, 12, 14).Parent = f
	Kit.list(5).Parent = f
	return f
end

function SidePanel.build(ctx, gui: ScreenGui)
	local self = setmetatable({}, SidePanel)
	self.ctx = ctx
	self.gui = gui
	self.life = nil
	self.meta = nil
	self.daily = nil
	self.world = nil
	self.chronicle = {}
	self.surnames = nil
	self.expanded = {} -- lore categories opened
	self.tab = { left = "you", right = "activities", drawer = "story" }
	self.wide = false
	self.root = new("Frame", {
		Name = "Side",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Parent = gui,
	})
	self.scale = new("UIScale", { Parent = self.root })
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		self:layout()
	end)
	Layout.changed:Connect(function()
		self:layout()
	end)
	self:layout()
	return self
end

-- ── layout: docked panels or a drawer ─────────────────────────────────────────

function SidePanel:layout()
	local abs = self.gui.AbsoluteSize
	if abs.X <= 0 or abs.Y <= 0 then
		return
	end
	local s = Layout.scaleFor(abs)
	self.scale.Scale = s
	local w, h = abs.X / s, abs.Y / s
	self.root.Size = UDim2.fromOffset(w, h)
	-- a wide screen is filled edge to edge by three panels; a middling one gets the life
	-- column and a hub; a phone gets a drawer
	local panels = Layout.panels(w)
	local sideW = if panels then panels.hub else Layout.hubWidth(w)
	local wide = sideW > 0
	-- (the width too: the life column's shift depends on it, and a stale shift pushed the left
	-- panel off the screen when the window grew after the first layout)
	if wide == self.wide and self.built and self.sideW == sideW and self.h == h and self.w == w and (panels ~= nil) == (self.mainWidth ~= nil) then
		return
	end
	self.wide, self.sideW, self.h, self.w = wide, sideW, h, w
	self.built = true
	clear(self.root)
	self.drawer = nil
	self.mainWidth, self.leftWidth = nil, nil
	if panels then
		-- the life column becomes the middle panel; the HUD draws the left one beside it
		self.shift = panels.centerX + panels.center / 2 - w / 2
		self.mainWidth = panels.center
		self.leftWidth = panels.left
		self.left = nil
		self.right = self:makePanel("Right", UDim2.new(0, panels.hubX, 0, Layout.MARGIN), sideW, h - 2 * Layout.MARGIN, { "activities", "family", "story", "you", "more" }, "right", true)
	elseif wide then
		-- everything in one hub on the right: what to do this year, today's City, Light, you, the
		-- archive. The life column steps left (self.shift) so the two sit centered.
		local half = Layout.COLUMN / 2
		self.shift = -(Layout.GAP + sideW) / 2
		self.left = nil
		self.right = self:makePanel("Right", UDim2.new(0.5, self.shift + half + Layout.GAP, 0, 8), sideW, h - 16, { "activities", "family", "story", "you", "more" }, "right", true)
	else
		self.shift = 0
		self.left, self.right = nil, nil
		self:makeDrawer(math.min(354, w - 28), math.min(h,636))
	end
	self:render()
	if self.onWideChanged then
		self.onWideChanged(wide)
	end
end

-- The side panels belong to the life screen: hidden on the menu and in the creator.
function SidePanel:setVisible(on: boolean)
	self.root.Visible = on
end

-- SIX TABS, ONE ROW. Everything else (Light, the Archive, Goals, Crew, Rankings, the Store,
-- the Guidebook, the Menu) is one tap further, under MORE.
local TAB_NAMES = { lore = "Archive", city = "City", you = "Stats", activities = "Do", light = "Light", story = "Goals", family = "People", more = "More" }
local TAB_ICONS = { activities = "tab.do", family = "tab.people", story = "tab.story", you = "tab.you", city = "tab.city", more = "tab.menu" }
local TAB_H, TAB_GAP = 48, 6
-- pages that live under MORE: the tab bar shows MORE lit while one of them is open
local UNDER_MORE = { light = true, lore = true }
-- the phone's tab (client/UI/Hud, Nav_<id>) each page belongs to
local NAV_OF = { family = "family", story = "story", you = "you", more = "menu" }

-- (a page or tile's name in the pack's own words: the Hunter style's crew is a team, its
-- guidebook the Guide; the Light is the pack's glow, its Archive the Association Archive)
local function glowWord(ctx): string
	return (ctx and ctx.info and ctx.info.meta and ctx.info.meta.glowName) or "Light"
end
local function ownName(ctx, id: string, name: string): string
	if id == "crew" then
		return Theme.word("Crew", name)
	elseif id == "guide" then
		return Theme.word("guide", name)
	elseif id == "light" then
		return glowWord(ctx)
	end
	return name
end
-- and its tip, where the kit's names another world
local HUNTER_TIPS = {
	crew = "Play with friends: start together, raid together, duel.",
	lore = "What this life has learned about Gates, monsters and Hunters.",
}

-- the hub's shortcuts: each opens its sheet (emblem + a short word)
local HUB = {
	{ id = "goals", text = "Goals", action = "openGoals" },
	{ id = "crew", text = "Crew", action = "openCrew" },
	{ id = "ranks", text = "Ranks", action = "openRankings" },
	{ id = "store", text = "Store", action = "openStore" },
	{ id = "guide", text = "How to play", action = "openHowTo" },
	{ id = "menu", text = "Menu", action = "showMenu" },
}

function SidePanel:makePanel(name: string, position: UDim2, width: number, height: number, tabs, slot: string, hub: boolean?)
	local panel = Kit.panel({
		Name = name,
		Position = position,
		Size = UDim2.fromOffset(width, height),
		AutomaticSize = Enum.AutomaticSize.None,
		BackgroundColor3 = C.panel,
		BackgroundTransparency = 0, -- (solid: as a drawer on a phone it lies over the feed)
		ZIndex = 2,
		Parent = self.root,
	}, nil, C.accent)
	if Theme.isHunter() and Theme.flags.graphite and slot == "right" then
		Kit.plate(panel, { cut = 14 })
	end
	-- tabs: one row, an icon over a word
	local perRow = #tabs
	local barH = TAB_H
	local bar = new("Frame", {
		Name = "Tabs",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(10, 10),
		Size = UDim2.new(1, -20, 0, barH),
		ZIndex = 2,
		Parent = panel,
	}, {
		new("UIGridLayout", {
			CellSize = UDim2.new(1 / perRow, -TAB_GAP, 0, TAB_H),
			CellPadding = UDim2.fromOffset(TAB_GAP, TAB_GAP),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	local buttons = {}
	for i, tab in tabs do
		local b: any = new("TextButton", {
			Name = "Tab_" .. tab,
			AutoButtonColor = false,
			BackgroundColor3 = C.panelLo,
			BackgroundTransparency = if Theme.flags.graphite then 1 else 0,
			BorderSizePixel = 0,
			Text = "",
			LayoutOrder = i,
			ZIndex = 2,
			Parent = bar,
		}, { Kit.corner(5) })
		-- (its icon in its own quiet colour: Theme.part; the light under the one you're on has it too)
		local icon = Emblem.life(TAB_ICONS[tab] or "tab.you", 20)
		icon.Name = "Icon"
		icon.AnchorPoint = Vector2.new(0.5, 0)
		icon.Position = UDim2.new(0.5, 0, 0, 6)
		icon.ZIndex = 3
		icon.Parent = b
		Kit.raise(icon, 3)
		new("TextLabel", {
			Name = "Word",
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 0, 1, -19),
			Size = UDim2.new(1, 0, 0, 16),
			Text = string.upper(ownName(self.ctx, tab, TAB_NAMES[tab] or tab)),
			FontFace = F.display,
			TextSize = 12,
			TextColor3 = C.sub,
			ZIndex = 3,
			Parent = b,
		})
		b.Activated:Connect(function()
			if self.ctx.sfx then
				self.ctx.sfx("tab")
			end
			self.tab[slot] = tab
			self:render()
		end)
		-- (UI/Motion) a tab lifts under the pointer and squashes when pressed
		Motion.attach(b, { press = 0.92 })
		-- (the lit tab is marked, not read off its colour: that is mid-tween just after a press)
		b.MouseEnter:Connect(function()
			if b.BackgroundTransparency < 1 and not b:GetAttribute("Lit") then
				Kit.tween(b, 0.1, { BackgroundColor3 = C.panelHi })
			end
		end)
		b.MouseLeave:Connect(function()
			if not b:GetAttribute("Lit") then
				Kit.tween(b, 0.14, { BackgroundColor3 = C.panelLo })
			end
		end)
		buttons[tab] = b
	end
	-- THE ACTIVE TAB'S LIGHT: a bar under the tabs that slides to the one you pick (in a Folder,
	-- so the tabs' grid leaves it alone)
	local indicator = new("Frame", {
		Name = "Indicator",
		BackgroundColor3 = if Theme.flags.graphite then C.accent else C.accentHi,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 8, 1, 3),
		Size = UDim2.new(1 / perRow, -TAB_GAP - 16, 0, if Theme.flags.graphite then 2 else 3),
		ZIndex = 5,
		Parent = new("Folder", { Name = "IndicatorLayer", Parent = bar }),
	}, { Kit.round() })
	if Theme.flags.graphite then
		new("Frame", { Name = "TabsRule", BackgroundColor3 = C.strokeHi, BackgroundTransparency = 0.86, BorderSizePixel = 0, Position = UDim2.fromOffset(0, barH + 13), Size = UDim2.new(1, 0, 0, 1), ZIndex = 2, Parent = panel })
	end
	hub = false
	local hubH = if hub then 132 else 0
	local body = scroller(panel, UDim2.fromOffset(0, barH + 20), UDim2.new(1, 0, 1, -(barH + 22) - hubH))
	Kit.foot(body)
	if hub then
		local row = new("Frame", {
			Name = "Hub",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 10, 1, -10),
			Size = UDim2.new(1, -20, 0, 114),
			ZIndex = 2,
			Parent = panel,
		}, {
			new("UIGridLayout", {
				CellSize = UDim2.new(1 / 3, -6, 0, 53),
				CellPadding = UDim2.fromOffset(8, 8),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
		})
		new("Frame", { BackgroundColor3 = C.stroke, BorderSizePixel = 0, Position = UDim2.new(0, 10, 1, -132), Size = UDim2.new(1, -20, 0, 1), ZIndex = 2, Parent = panel })
		for i, item in HUB do
			local b = new("TextButton", {
				Name = "Hub_" .. item.id,
				AutoButtonColor = false,
				BackgroundColor3 = C.panelHi,
				BorderSizePixel = 0,
				Text = "",
				LayoutOrder = i,
				ZIndex = 2,
				Parent = row,
			}, { Kit.corner(3) })
			local stroke = Kit.stroke(C.stroke, 1, 0.3)
			stroke.Parent = b
			local icon = Emblem.make("tab." .. item.id, 28)
			icon.AnchorPoint = Vector2.new(0, 0.5)
			icon.Position = UDim2.new(0, 12, 0.5, 0)
			icon.ZIndex = 3
			icon.Parent = b
			new("TextLabel", {
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(48, 0),
				Size = UDim2.new(1, -52, 1, 0),
				Text = string.upper(ownName(self.ctx, item.id, item.text)),
				FontFace = F.display,
				TextSize = 17,
				TextColor3 = C.text,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 3,
				Parent = b,
			})
			b.MouseEnter:Connect(function()
				Kit.tween(stroke, 0.1, { Color = C.accentHi, Transparency = 0 })
			end)
			b.MouseLeave:Connect(function()
				Kit.tween(stroke, 0.1, { Color = C.stroke, Transparency = 0.3 })
			end)
			b.Activated:Connect(function()
				if self.ctx.sfx then
					self.ctx.sfx("tab")
				end
				local fn = self.ctx.actions[item.action]
				if fn then
					fn()
				end
			end)
		end
	end
	return { frame = panel, body = body, bar = bar, barH = barH, buttons = buttons, tabs = tabs, slot = slot, indicator = indicator }
end

-- (a phone) the page of a bottom tab: it covers the story, from under the top bar to just over the
-- bottom tabs, so the tabs stay in reach and one tap goes to the next page
SidePanel.TABS_ROOM = 68
function SidePanel:makeDrawer(width: number, height: number)
	local dock = Theme.flags.graphite
	if dock then
		width = (self.w or width) - 16
		height = (self.h or height) - SidePanel.TABS_ROOM + 8
	elseif self.root.AbsoluteSize.X > 0 then
		width = math.min(width, 408, math.floor(self.root.AbsoluteSize.X * 0.92))
	end
	local scrim = new("TextButton", {
		Name = "DrawerScrim",
		AutoButtonColor = false,
		BackgroundColor3 = C.shade,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = if dock then UDim2.new(1, 0, 1, -SidePanel.TABS_ROOM + 4) else UDim2.fromScale(1, 1),
		Text = "",
		Visible = false,
		ZIndex = 5,
		Parent = self.root,
	})
	local panel = self:makePanel("Drawer", UDim2.fromOffset(-width - 20, 8), width, height - 16, { "family", "story", "you", "more" }, "drawer")
	panel.frame.ZIndex = 6
	Kit.raise(panel.frame, 6)
	if dock then
		-- (the tabs are the bottom row's: here is the page's name and the way out)
		panel.bar.Visible = false
		local rule = panel.frame:FindFirstChild("TabsRule")
		if rule and rule:IsA("Frame") then
			rule.Position = UDim2.fromOffset(0, 51)
		end
		panel.body.Position = UDim2.fromOffset(0, 52)
		panel.body.Size = UDim2.new(1, 0, 1, -54)
		panel.title = new("TextLabel", {
			Name = "PageTitle",
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(16, 10),
			Size = UDim2.new(1, -80, 0, 32),
			Text = "",
			FontFace = F.title,
			TextSize = 22,
			TextColor3 = C.text,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 7,
			Parent = panel.frame,
		})
		local x = Kit.closeButton(panel.frame, function()
			self:closeDrawer()
		end, 7)
		x.Name = "CloseDrawer"
		x.Position = UDim2.new(1, -8, 0, 6)
	else
		local close = Kit.button({
			name = "CloseDrawer",
			text = "X",
			style = "ghost",
			size = UDim2.fromOffset(30, 30),
			position = UDim2.new(1, -10, 0, 10),
			anchor = Vector2.new(1, 0),
			textSize = 13,
			zIndex = 7,
			onClick = function()
				self:closeDrawer()
			end,
		})
		close.Parent = panel.frame
		-- the tab bar leaves room for the close button
		panel.bar.Size = UDim2.new(1, -60, 0, panel.barH)
	end
	Kit.tapOut(scrim, function()
		self:closeDrawer()
	end)
	panel.scrim = scrim
	panel.width = width
	self.drawer = panel
end

function SidePanel:closeDrawer()
	local d = self.drawer
	if not d or not d.isOpen then
		return
	end
	d.isOpen = false
	if self.ctx.hud and self.ctx.hud.litTab then
		self.ctx.hud:litTab(nil)
	end
	Kit.tween(d.frame, 0.22, { Position = UDim2.fromOffset(-d.width - 20, 8) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	Kit.tween(d.scrim, 0.2, { BackgroundTransparency = 1 })
	task.delay(0.22, function()
		if not d.isOpen then
			d.scrim.Visible = false
		end
	end)
end

-- Opens a tab: slides the drawer in on a phone, or flashes the docked panel on a wide screen.
function SidePanel:open(tab: string)
	if tab == "city" then
		-- (no CITY tab any more: the city is walked, the life screen's WALK THE CITY button)
		tab = "story"
	end
	if self.wide then
		local panel = self.right or self.left
		if panel then
			self.tab[panel.slot] = tab
			self:render()
			local stroke = panel.frame:FindFirstChildOfClass("UIStroke")
			if stroke then
				stroke.Color = C.accentHi
				Kit.tween(stroke, 0.8, { Color = C.stroke })
			end
		end
		return
	end
	local d = self.drawer
	if not d then
		return
	end
	self.tab.drawer = tab
	self:render()
	if d.isOpen then
		return
	end
	d.isOpen = true
	if self.ctx.hud and self.ctx.hud.litTab then
		self.ctx.hud:litTab(NAV_OF[d.lit or tab])
	end
	d.scrim.Visible = true
	Kit.tween(d.scrim, 0.25, { BackgroundTransparency = 0.45 })
	Kit.tween(d.frame, 0.3, { Position = UDim2.fromOffset(8, 8) }, Enum.EasingStyle.Quint)
	self:seeTab(d.lit or tab)
end

-- ── data in ─────────────────────────────────────────────────────────────────

function SidePanel:setLife(view)
	self.life = view
	self:render("you", "city", "activities", "story", "family")
	self:watchLife(view)
end
function SidePanel:setMeta(meta)
	self.meta = meta
	self:render("lore", "you", "light", "story")
end
function SidePanel:setDaily(info)
	self.daily = info
	self:render("city")
end
function SidePanel:setWorld(world)
	local was = self.world and self.world.id
	self.world = if world and not world.ended then world else nil
	self:render("city")
	if self.world and self.world.id ~= was and self.built then
		self:markNew("city")
	end
end
function SidePanel:setHolds(list)
	self.holds = list or {}
	self:render("city")
end
function SidePanel:setChronicle(list)
	self.chronicle = list or {}
	self:render("story")
end
function SidePanel:addChronicle(entry)
	table.insert(self.chronicle, 1, entry)
	while #self.chronicle > 12 do
		table.remove(self.chronicle)
	end
	self:render("story")
end
function SidePanel:setSurnames(state)
	self.surnames = state
	self:render("you")
end

-- ── drawing ─────────────────────────────────────────────────────────────────

-- Re-draws the panels showing any of the given tabs (all of them if none given).
function SidePanel:render(...)
	local only = { ... }
	local function wants(tab: string): boolean
		return #only == 0 or table.find(only, tab) ~= nil
	end
	for _, panel in { self.left, self.right, self.drawer } do
		if panel then
			local tab = if #panel.tabs == 1 then panel.tabs[1] else self.tab[panel.slot]
			-- (a page under MORE lights MORE)
			local lit = if UNDER_MORE[tab] then "more" else tab
			-- (UI/Motion) the light slides to the lit tab, which warms up as the old one cools;
			-- the page slides in from the side you moved toward
			local wasLit, wasTab = panel.lit, panel.shown
			local changed = wasLit ~= nil and wasLit ~= lit
			for t, b in panel.buttons do
				local on = t == lit
				b:SetAttribute("Lit", on)
				if wasLit == nil then
					b.BackgroundColor3 = if on then C.accent else C.panelLo
				else
					Kit.tween(b, 0.16, { BackgroundColor3 = if on then C.accent else C.panelLo })
				end
				local word = b:FindFirstChild("Word")
				if word then
					word.TextColor3 = if on then (if Theme.flags.graphite then C.text else C.ink) else C.sub
				end
				if on and changed then
					local icon = b:FindFirstChild("Icon")
					if icon then
						Motion.pop(icon, 1.25)
					end
				end
			end
			local at = table.find(panel.tabs, lit)
			if panel.indicator then
				panel.indicator.Visible = at ~= nil
				if at then
					if Theme.flags.graphite then
						panel.indicator.BackgroundColor3 = Theme.part(TAB_ICONS[lit]) or C.accent
					end
					local pos = UDim2.new((at - 1) / #panel.tabs, 8, 1, 3)
					if wasLit == nil then
						panel.indicator.Position = pos
					else
						Motion.tween(panel.indicator, 0.3, { Position = pos }, Enum.EasingStyle.Quint)
					end
				end
			end
			panel.lit = lit
			panel.shown = tab
			if panel.title then
				panel.title.Text = ownName(self.ctx, tab, TAB_NAMES[tab] or tab)
				if panel.isOpen and self.ctx.hud and self.ctx.hud.litTab then
					self.ctx.hud:litTab(NAV_OF[lit])
				end
			end
			self:seeTab(lit)
			local slide = 0
			if wasTab ~= nil and wasTab ~= tab and at then
				local from = table.find(panel.tabs, wasLit or "") or at
				slide = if at >= from then 18 else -18
			end
			if wants(tab) then
				clear(panel.body)
				if tab == "lore" then
					self:drawLore(panel.body)
				elseif tab == "city" then
					self:drawCity(panel.body)
				elseif tab == "activities" then
					self:drawActivities(panel.body)
				elseif tab == "light" then
					self:drawLight(panel.body)
				elseif tab == "story" then
					self:drawStory(panel.body)
				elseif tab == "family" then
					self:drawFamily(panel.body)
				elseif tab == "more" then
					self:drawMore(panel.body, panel.slot)
				else
					self:drawYou(panel.body)
				end
				if UNDER_MORE[tab] then
					-- a way back to MORE, above the page
					local back = Kit.button({
						name = "BackToMore",
						text = "Back to More",
						style = "ghost",
						size = UDim2.new(1, 0, 0, Theme.buttonH.small),
						order = -100,
						textSize = 13,
						zIndex = 2,
					})
					back.Parent = panel.body
					local slot = panel.slot
					back.Activated:Connect(function()
						self.tab[slot] = "more"
						self:render()
					end)
				end
				if panel.frame.ZIndex > 2 then
					Kit.raise(panel.body, panel.frame.ZIndex)
				end
				if slide ~= 0 then
					Motion.slideIn(panel.body, 0, slide, { fade = false })
				end
			end
		end
	end
end

-- ── BADGES: a tab with something new on it that you haven't looked at ─────────
-- What counts as new: someone new in your life (PEOPLE), a story that moved on (STORY), a rank
-- or form you've grown into (YOU), the City's news (CITY), Archive finds (MORE, from the app).
-- Looking at the tab clears it. On a phone the same badges sit on the HUD's tabs (Hud:setNavBadge).
function SidePanel:badgeTab(tab: string, count: number)
	self.badges = self.badges or {}
	local was = self.badges[tab] or 0
	self.badges[tab] = count
	for _, panel in { self.left, self.right, self.drawer } do
		local b = panel and panel.buttons[tab]
		if b then
			local badge = b:FindFirstChild("NewBadge")
			if count <= 0 then
				if badge then
					badge.Visible = false
				end
			else
				if not badge then
					badge = new("TextLabel", {
						Name = "NewBadge",
						AnchorPoint = Vector2.new(1, 0),
						Position = UDim2.new(1, -3, 0, 3),
						Size = UDim2.fromOffset(14, 14),
						BackgroundColor3 = if Theme.flags.graphite then C.accent else C.crimson,
						Text = "",
						FontFace = F.display,
						TextSize = 12,
						TextColor3 = if Theme.flags.graphite then C.onAccent else C.text,
						ZIndex = (b.ZIndex or 2) + 3,
						Parent = b,
					}, { Kit.round() })
				end
				badge.Text = if count > 1 then tostring(math.min(count, 99)) else ""
				badge.Size = if count > 1 then UDim2.fromOffset(16, 16) else UDim2.fromOffset(10, 10)
				badge.Visible = true
				if count > was then
					Motion.pulse(badge, 3)
				end
			end
		end
	end
	local hud = self.ctx.hud
	if hud and hud.setNavBadge and NAV_OF[tab] then
		hud:setNavBadge(NAV_OF[tab], count)
	end
end

-- something new on a tab (the app's Archive finds); n: how many
function SidePanel:markNew(tab: string, n: number?)
	if self:showing(tab) then
		return
	end
	self:badgeTab(tab, ((self.badges and self.badges[tab]) or 0) + (n or 1))
end

-- is that tab on screen right now (docked and picked, or in the open drawer)?
function SidePanel:showing(tab: string): boolean
	for _, panel in { self.left, self.right } do
		if panel and panel.lit == tab then
			return true
		end
	end
	local d = self.drawer
	return d ~= nil and d.isOpen == true and d.lit == tab
end

function SidePanel:seeTab(tab: string)
	if self.badges and (self.badges[tab] or 0) > 0 and self:showing(tab) then
		self:badgeTab(tab, 0)
	end
end

-- what the life shows on each tab, as a few words: when one changes while its tab is hidden,
-- the tab gets a badge
function SidePanel:watchLife(view: any)
	if type(view) ~= "table" then
		return
	end
	local rels = 0
	for _, r in view.relations or {} do
		if type(r) == "table" and r.alive ~= false then
			rels += 1
		end
	end
	local story = view.story
	local done = 0
	for _, ch in (type(story) == "table" and story.chapters) or {} do
		if ch.state == "done" then
			done += 1
		end
	end
	local sig = {
		family = rels,
		story = (if type(story) == "table" then tostring(story.name) else "") .. ":" .. tostring(done),
		you = tostring(view.form and view.form.id) .. ":" .. tostring(view.hunterClass),
		places = tonumber(type(view.estate) == "table" and view.estate.waiting) or 0,
	}
	local seen = self.lifeSig
	self.lifeSig = sig
	if not seen or seen.id ~= view.id then
		sig.id = view.id -- (a new life: nothing on it is "new" yet)
		return
	end
	sig.id = view.id
	if sig.family > seen.family then
		self:markNew("family", sig.family - seen.family)
	end
	if sig.story ~= seen.story then
		self:markNew("story")
	end
	if sig.you ~= seen.you then
		self:markNew("you")
	end
	-- (somebody waits at one of your places: a number on MORE, never a pop-up)
	if sig.places > (seen.places or 0) then
		self:markNew("more", sig.places - (seen.places or 0))
	end
end

-- ── More: the rest of the game, one flat list ───────────────────────────────
-- Each row is an icon, a name and one line of what it is, a tap from here. Grouped under three
-- small headings (this life, other players, the game). The Life sheet's pages (job, gear,
-- quests, past lives) open straight from here.
local MORE = {
	{ head = "This life" },

	{ id = "gear", name = "Gear", icon = "slot.chest", line = "Weapons and armor: what you wear into a Gate.", life = "Gear" },
	-- (the estate: Hunter packs only) the Association's screen and what you own
	{ id = "assoc", name = "Association", icon = "act.shield", line = "Your standing, permits, the crystal exchange and quests.", action = "openAssociation", hunter = true },
	{ id = "places", name = "My places", icon = "act.house", line = "Your home, your buildings, and who is waiting for you there.", action = "openPlaces", hunter = true },

	{ id = "auction", name = "Auction House", icon = "act.shop", line = "Buy and sell with the city and other players.", action = "openAuctionHouse", hunter = true },
	{id="cityRaid",name="Public raid",line="Spend one action to join a raid.",action="cityRaid",hunter=true,icon="act.gate"},
    {id="fastChildhood",name="Skip childhood",line="Jump to age 12 and miss childhood rewards.",action="fastChildhood",hunter=true,icon="misc.year"},
    {id="reopenTimeline",name="Restore Gates",line="End the rewritten timeline.",action="reopenTimeline",hunter=true,icon="misc.year"},
    { head = "Other players" },
	{ id = "crew", name = "Crew", icon = "tab.crew", line = "Play with friends: start together, raid together.", action = "openCrew" },
	{ id = "friends", name = "Friends", icon = "tab.friends", line = "Your Roblox friends in this game.", life = "Friends" },

	{ head = "The game" },

	{ id = "records", name = "Past lives", icon = "misc.year", line = "Every life you've lived, and how it ended.", life = "Ledger" },
	{ id = "store", name = "Store", icon = "tab.store", line = "Rolls, looks and passes.", action = "openStore" },
	{ id = "news", name = "News", icon = "misc.bell", line = "What you missed, and what the country talks about.", action = "openNews", hunter = true },

	{ id = "menu", name = "Settings", icon = "tab.menu", line = "Audio, interface, motion and effects.", action = "openMenu" },
}
local HUNTER_LINES = {
	crew = "Play with friends: start lives together, raid, duel.",
	lore = "What this life has learned about Gates and monsters.",
}

function SidePanel:drawMore(body: Instance, slot: string)
	local order = 0
	for _, item in MORE do
		order += 1
		if item.head then
			heading(body, item.head, order, C.accentHi)
			continue
		end
		if item.id == "store" and not (self.ctx.info and self.ctx.info.storeOpen) then
			continue
		end
		if item.id=="fastChildhood" and (not self.life or self.life.age>=12) then continue end
        if item.id=="reopenTimeline" and not (self.life and self.life.hw and self.life.hw.rewritten) then continue end
        if item.hunter and not (Theme.isHunter() and self.ctx.actions[item.action]) then
			continue
		end
		if item.notHunter and Theme.isHunter() then
			continue
		end
		local line = item.line
		if Theme.isHunter() then
			line = HUNTER_LINES[item.id] or line
			if item.id == "store" then
				line = string.format("%s, boosts and looks.", (self.ctx.info and self.ctx.info.lunacy) or "Crystals")
			end
		end
		if item.id == "places" then
			local n = tonumber(self.life and type(self.life.estate) == "table" and self.life.estate.waiting) or 0
			if n > 0 then
				line = if n == 1 then "Somebody is waiting for you there." else n .. " people are waiting for you there."
			end
		end
		DoTab.card(body, order, {
			id = "Hub_" .. item.id,
			name = ownName(self.ctx, item.id, item.name),
			line = line,
			icon = item.icon,
			onClick = function()
				if self.ctx.sfx then
					self.ctx.sfx("tab")
				end
				if item.tab then
					self.tab[slot] = item.tab
					self:render()
				elseif item.life then
					if self.drawer then
						self:closeDrawer()
					end
					self.ctx.actions.openLife(item.life)
				else
                    if self.drawer then self:closeDrawer() end
					local fn = self.ctx.actions[item.action]
					if fn then
						fn()
					end
				end
			end,
		})
	end
end

-- ── Activities: the year's actions, right here on a wide screen ─────────────

function SidePanel:drawActivities(body: Instance)
	local ctx = self.ctx
	local life = self.life
	if not (life and life.alive) then
		heading(body, "Activities", 1, C.sub)
		Kit.text({ Text = "Start a life first.", FontFace = F.serifItalic, TextSize = 13, TextColor3 = C.sub, LayoutOrder = 2, ZIndex = 2, Parent = body })
		return
	end
	if life.pending then
		Kit.text({ Text = "There's a card waiting for your answer. The year goes on once you've decided.", FontFace = F.serifItalic, TextSize = 13, TextColor3 = C.sub, LayoutOrder = 1, ZIndex = 2, Parent = body })
		local show = Kit.button({
			name = "ShowCard",
			text = "Show the card",
			style = "primary",
			size = UDim2.new(1, 0, 0, 36),
			order = 2,
			zIndex = 2,
			onClick = function()
				if ctx.actions.showDecision then
					ctx.actions.showDecision()
				end
			end,
		})
		show.Parent = body
		return
	end
	Sheets.activitiesContent(ctx, body, ctx.sheetLayer or self.gui, nil)
end

-- ── Light: what you've earned across lives, and what it opens ───────────────

function SidePanel:drawLight(body: Instance)
	local ctx = self.ctx
	local meta = self.meta or {}
	local glowName = (ctx.info and ctx.info.meta and ctx.info.meta.glowName) or "Light"
	local balance = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 44), LayoutOrder = 1, ZIndex = 2, Parent = body })
	local icon = Emblem.make("cur.light", 32)
	icon.Position = UDim2.fromOffset(0, 6)
	icon.ZIndex = 2
	icon.Parent = balance
	new("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(42, 0),
		Size = UDim2.new(1, -42, 1, 0),
		Text = string.format("%d <font size=\"14\">%s</font>", meta.glow or 0, string.upper(glowName)),
		RichText = true,
		FontFace = F.display,
		TextSize = 28,
		TextColor3 = Theme.tint.text,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 2,
		Parent = balance,
	})
	Kit.text({
		Text = "Earned by finishing lives. Spend it on families for your birth roll, on modes, and on looks (in the creator).",
		FontFace = F.serif,
		TextSize = 12,
		TextColor3 = C.sub,
		LayoutOrder = 2,
		ZIndex = 2,
		Parent = body,
	})
	-- families: unlocking one adds it to the roll at birth
	heading(body, "Families in your birth roll", 3, C.accentHi)
	for i, o in meta.origins or {} do
		local c = card(body, 10 + i, if o.unlocked then nil else C.stroke)
		Kit.caps({ Text = string.upper(Format.escape(o.name)) .. (if o.side then "  ·  " .. string.upper(o.side) else ""), FontFace = F.display, TextSize = 13, TextColor3 = if o.unlocked then C.text else C.sub, LayoutOrder = 1, ZIndex = 2, Parent = c })
		if o.unlocked then
			Kit.caps({ Text = "In your roll", FontFace = F.displayMed, TextSize = 12, TextColor3 = C.good, LayoutOrder = 2, ZIndex = 2, Parent = c })
		else
			local afford = (meta.glow or 0) >= (o.cost or 0)
			local b = Kit.button({
				name = "UnlockOrigin_" .. o.id,
				text = string.format("Unlock · %d %s", o.cost or 0, glowName),
				style = if afford then "primary" else "ghost",
				size = UDim2.new(1, 0, 0, 30),
				order = 2,
				textSize = 12,
				zIndex = 2,
				enabled = afford,
				onClick = function()
					if ctx.actions.unlockOrigin then
						ctx.actions.unlockOrigin(o.id, function()
							self:render("light")
						end)
					end
				end,
			})
			b.Parent = c
		end
	end
	-- modes that unlock with Light
	local modes = (ctx.info and ctx.info.modes) or {}
	local order = 100
	for _, m in modes do
		local cost = m.unlock and m.unlock.light
		if cost then
			if order == 100 then
				heading(body, "Modes", order, C.accentHi)
			end
			order += 1
			local open = meta.modes and meta.modes[m.id]
			local c = card(body, order, nil)
			Kit.caps({ Text = string.upper(Format.escape(m.name)), FontFace = F.display, TextSize = 13, TextColor3 = if m.color then Theme.rgb(m.color) else C.text, LayoutOrder = 1, ZIndex = 2, Parent = c })
			if open then
				Kit.caps({ Text = "Unlocked", FontFace = F.displayMed, TextSize = 12, TextColor3 = C.good, LayoutOrder = 2, ZIndex = 2, Parent = c })
			else
				local afford = (meta.glow or 0) >= cost
				local b = Kit.button({
					name = "UnlockMode_" .. m.id,
					text = string.format("Unlock · %d %s", cost, glowName),
					style = if afford then "primary" else "ghost",
					size = UDim2.new(1, 0, 0, 30),
					order = 2,
					textSize = 12,
					zIndex = 2,
					enabled = afford,
					onClick = function()
						if ctx.actions.unlockMode then
							ctx.actions.unlockMode(m.id, function()
								self:render("light")
							end)
						end
					end,
				})
				b.Parent = c
			end
		end
	end
end

function SidePanel:drawLore(body: Instance)
	local info = self.ctx.info and self.ctx.info.codex
	if not info then
		Kit.text({ Text = "No archive in this game.", FontFace = F.serifItalic, TextSize = 13, TextColor3 = C.sub, ZIndex = 2, Parent = body })
		return
	end
	local found = (self.meta and self.meta.codex) or {}
	local total, have, secrets, secretsHave = 0, 0, 0, 0
	for _, e in info.entries do
		total += 1
		if found[e.id] then
			have += 1
		end
		if e.secret then
			secrets += 1
			if found[e.id] then
				secretsHave += 1
			end
		end
	end
	Kit.text({
		Text = string.format("<b>%d</b> of %d entries found%s", have, total, if secrets > 0 then string.format("  ·  %s", Format.color(string.format("%d/%d secrets", secretsHave, secrets), C.strange)) else ""),
		FontFace = F.uiMedium,
		TextSize = 12,
		TextColor3 = C.sub,
		LayoutOrder = 0,
		ZIndex = 2,
		Parent = body,
	})
	Kit.text({
		Text = "What you learn stays with you, life after life.",
		FontFace = F.serifItalic,
		TextSize = 12,
		TextColor3 = C.faint,
		LayoutOrder = 1,
		ZIndex = 2,
		Parent = body,
	})
	local order = 1
	for _, cat in info.categories or {} do
		local entries = {}
		local catHave = 0
		for _, e in info.entries do
			if e.category == cat.id then
				table.insert(entries, e)
				if found[e.id] then
					catHave += 1
				end
			end
		end
		if #entries > 0 then
			order += 1
			local open = self.expanded[cat.id]
			if open == nil then
				open = catHave > 0
			end
			local head = Kit.button({
				name = "Cat_" .. cat.id,
				text = string.format("%s %s %d/%d", if open then "-" else "+", cat.name, catHave, #entries),
				style = "ghost",
				size = UDim2.new(1, 0, 0, 30),
				order = order,
				textSize = 13,
				zIndex = 2,
				onClick = function()
					self.expanded[cat.id] = not open
					self:render("lore")
				end,
			})
			head.TextXAlignment = Enum.TextXAlignment.Left
			Kit.padding(0, 10, 0, 10).Parent = head
			head.Parent = body
			if open then
				for _, e in entries do
					order += 1
					local unlocked = found[e.id] ~= nil
					local label = if unlocked then e.title elseif e.secret then "Secret  ·  not yet found" else "???"
					local b = Kit.button({
						name = "Entry_" .. e.id,
						text = label,
						plain = true,
						style = if unlocked then "secondary" else "ghost",
						size = UDim2.new(1, 0, 0, 30),
						order = order,
						textSize = 12,
						zIndex = 2,
						enabled = unlocked,
						onClick = function()
							if self.ctx.actions.openLore then
								self.ctx.actions.openLore(e.id)
							end
						end,
					})
					b.TextXAlignment = Enum.TextXAlignment.Left
					b.TextColor3 = if unlocked then (if e.secret then C.strange else C.text) else C.faint
					Kit.padding(0, 10, 0, 18).Parent = b
					b.Parent = body
				end
			end
		end
	end
end

function SidePanel:drawCity(body: Instance)
	local order = 0
	local function nextOrder()
		order += 1
		return order
	end
	-- today's event
	local hunter = Theme.isHunter()
	heading(body, if hunter then "Today" else "Today in the City", nextOrder())
	local today = card(body, nextOrder(), C.accent)
	if self.daily then
		Kit.text({ Text = Format.escape(self.daily.name), FontFace = F.display, TextSize = 17, TextColor3 = C.accentHi, LayoutOrder = 1, ZIndex = 2, Parent = today })
		Kit.text({ Text = Format.escape(self.daily.desc or ""), FontFace = F.serif, TextSize = 13, TextColor3 = C.sub, LayoutOrder = 2, ZIndex = 2, Parent = today })
		local life = self.life
		local act = nil
		for _, a in (life and life.activities) or {} do
			if a.daily then
				act = a
			end
		end
		local label, enabled = "Go", false
		if not life or not life.alive then
			label = "Start a life first"
		elseif not act then
			label = "Not for you today"
		elseif act.enabled then
			enabled = true
		else
			label = act.reason or "Not now"
		end
		local b = Kit.button({
			name = "DailyGo",
			text = label,
			style = if enabled then "primary" else "ghost",
			size = UDim2.new(1, 0, 0, 34),
			order = 3,
			textSize = 14,
			zIndex = 2,
			enabled = enabled,
			onClick = function()
				if act then
					self.ctx.actions.doActivity(act.id)
					if self.drawer then
						self:closeDrawer()
					end
				end
			end,
		})
		b.Parent = today
		Kit.text({ Text = "Everyone on every server gets the same event today. It changes at midnight (UTC).", FontFace = F.ui, TextSize = 12, TextColor3 = C.faint, LayoutOrder = 4, ZIndex = 2, Parent = today })
	else
		Kit.text({ Text = "A quiet day.", FontFace = F.serifItalic, TextSize = 13, TextColor3 = C.sub, LayoutOrder = 1, ZIndex = 2, Parent = today })
	end
	-- the world right now
	heading(body, "Right now", nextOrder())
	local now = card(body, nextOrder(), if self.world and self.world.tone == "danger" then C.crimson else nil)
	if self.world then
		Kit.text({ Text = Format.escape(self.world.headline or self.world.name or ""), FontFace = F.display, TextSize = 14, TextColor3 = if self.world.tone == "danger" then C.crimsonHi else C.text, LayoutOrder = 1, ZIndex = 2, Parent = now })
		Kit.text({ Text = Format.escape(self.world.text or ""), FontFace = F.serif, TextSize = 13, TextColor3 = C.sub, LayoutOrder = 2, ZIndex = 2, Parent = now })
	else
		Kit.text({ Text = if hunter then "Nothing out of the ordinary today." else "Nothing out of the ordinary. For the City, anyway.", FontFace = F.serifItalic, TextSize = 13, TextColor3 = C.sub, LayoutOrder = 1, ZIndex = 2, Parent = now })
	end
	-- (v0.13) YOUR STREETS: the turf war in your District, block by block
	local turf = self.life and self.life.turf
	if turf and turf.blocks and #turf.blocks > 0 then
		heading(body, string.format("Your streets  ·  %d of %d held", turf.held or 0, #turf.blocks), nextOrder(), C.accentHi)
		local map = new("Frame", { Name = "TurfMap", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = nextOrder(), ZIndex = 2, Parent = body })
		new("UIGridLayout", { CellSize = UDim2.new(1 / 3, -4, 0, 58), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = map })
		for i, b in turf.blocks do
			local hc = if b.color then Theme.rgb(b.color) else C.sub
			local tile = new("Frame", { BackgroundColor3 = hc:Lerp(C.panelLo, if b.yours then 0.45 else 0.78), BorderSizePixel = 0, LayoutOrder = i, ZIndex = 2, Parent = map }, {
				Kit.corner(5),
				Kit.stroke(hc, if b.yours then 2 else 1, if b.yours then 0 else 0.5),
				Kit.padding(5, 6, 5, 6),
			})
			local bname = b.name or ""
			bname = string.upper(string.sub(bname, 1, 1)) .. string.sub(bname, 2)
			Kit.text({ Text = Format.escape(bname), FontFace = F.uiBold, TextSize = 12, TextColor3 = C.text, Size = UDim2.new(1, 0, 0, 28), AutomaticSize = Enum.AutomaticSize.None, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 3, Parent = tile })
			Kit.caps({ Text = if b.yours then "YOURS" else string.upper(b.holderName or ""), AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 12), TextSize = 12, TextColor3 = if b.yours then C.accentHi else hc:Lerp(Color3.new(1, 1, 1), 0.35), ZIndex = 3, Parent = tile })
		end
		Kit.text({
			Text = (if turf.sideName then ("You fight under " .. Format.escape(turf.sideName) .. ". ") else "") .. "Every block you hold pays every year. Take more, walk them, or lose them: DO tab, Turf.",
			FontFace = F.ui,
			TextSize = 12,
			TextColor3 = C.faint,
			LayoutOrder = nextOrder(),
			ZIndex = 2,
			Parent = body,
		})
	end
	-- THE DISTRICTS: what players on this server have done to them (safety, prosperity, a holder)
	local holds = self.holds or {}
	local here = self.life and self.life.district
	if #holds > 0 or (self.life and self.life.hold) then
		heading(body, "The Districts", nextOrder())
		Kit.text({
			Text = if hunter
				then "What people on this server have done to the city. Safer places have fewer bad years; richer ones pay better."
				else "What people on this server have done to the City. Safer Districts have fewer bad years; richer ones pay better.",
			FontFace = F.serifItalic,
			TextSize = 12,
			TextColor3 = C.faint,
			LayoutOrder = nextOrder(),
			ZIndex = 2,
			Parent = body,
		})
		local function scale(v: number): string
			local n = math.clamp(math.floor(v + 0.5), -5, 5)
			if n == 0 then
				return "as it was"
			end
			return (if n > 0 then string.rep("+", n) else string.rep("-", -n))
		end
		for _, h in holds do
			local mine = here ~= nil and h.district == here
			local row = card(body, nextOrder(), if mine then C.accentHi else nil)
			Kit.text({
				Text = Format.color(string.upper(Format.escape(h.name or h.district or "")), if mine then C.accentHi else C.text) .. (if mine then " · " .. Format.color("YOU LIVE HERE", C.faint) else ""),
				FontFace = F.display,
				TextSize = 13,
				LayoutOrder = 1,
				ZIndex = 2,
				Parent = row,
			})
			Kit.text({
				Text = Format.color("SAFETY ", C.faint) .. Format.color(scale(h.safety or 0), if (h.safety or 0) >= 0 then C.good else C.crimsonHi)
					.. " · " .. Format.color("PROSPERITY ", C.faint) .. Format.color(scale(h.prosperity or 0), if (h.prosperity or 0) >= 0 then C.money else C.bad),
				FontFace = F.mono,
				TextSize = 12,
				LayoutOrder = 2,
				ZIndex = 2,
				Parent = row,
			})
			if h.holder then
				Kit.text({ Text = "Its streets answer to " .. Format.escape(h.holder) .. ".", FontFace = F.serifItalic, TextSize = 12, TextColor3 = C.sub, LayoutOrder = 3, ZIndex = 2, Parent = row })
			end
		end
	end
	-- STANDING: how each faction regards you. Bad standing brings them to your door.
	local function standingColor(v: number): Color3
		return if v <= -30 then C.crimsonHi elseif v < 0 then C.bad elseif v >= 30 then C.good elseif v > 0 then C.accentHi else C.sub
	end
	local function standingText(r: any): string
		return string.format("%s %s%d", string.upper(r.standing or ""), if r.value > 0 then "+" else "", r.value)
	end
	-- a meter from -100 to +100 with a stranger in the middle
	local function standingMeter(parent: Instance, value: number, order: number)
		local color = standingColor(value)
		local track = new("Frame", { BackgroundColor3 = C.panelLo, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 5), LayoutOrder = order, ZIndex = 2, Parent = parent })
		new("Frame", { BackgroundColor3 = C.strokeHi, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 2, 1, 4), ZIndex = 3, Parent = track })
		local w = math.clamp(math.abs(value) / 200, 0, 0.5)
		new("Frame", {
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			Position = UDim2.fromScale(if value >= 0 then 0.5 else 0.5 - w, 0),
			Size = UDim2.fromScale(w, 1),
			ZIndex = 2,
			Parent = track,
		})
	end
	local function nameRow(row: Instance, emblem: string?, name: string, right: string, rightColor: Color3, size: number)
		local head = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, size + 2), LayoutOrder = 1, ZIndex = 2, Parent = row })
		if emblem then
			local icon = Emblem.make(emblem, size, if Theme.flags.graphite and string.sub(emblem, 1, 4) ~= "cur." then C.accentHi else nil)
			icon.ZIndex = 3
			icon.Parent = head
		end
		new("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(if emblem then size + 8 else 0, 0),
			Size = UDim2.new(1, -150 - (if emblem then size + 8 else 0), 1, 0),
			Text = string.upper(Format.escape(name)),
			FontFace = F.display,
			TextSize = 13,
			TextColor3 = C.text,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			ZIndex = 2,
			Parent = head,
		})
		new("TextLabel", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 0, 0, 0),
			Size = UDim2.new(0, 146, 1, 0),
			Text = right,
			FontFace = F.mono,
			TextSize = 12,
			TextColor3 = rightColor,
			TextXAlignment = Enum.TextXAlignment.Right,
			ZIndex = 2,
			Parent = head,
		})
	end
	-- standings that "Who you know of" can't show on an entry of its own (the list below
	-- carries the rest, so a faction is never listed twice)
	local rep = self.life and self.life.rep
	local loose = {}
	for _, r in rep or {} do
		if not r.known then
			table.insert(loose, r)
		end
	end
	if #loose > 0 then
		heading(body, "Your standing", nextOrder())
		for _, r in loose do
			local row = card(body, nextOrder())
			nameRow(row, r.emblem, r.name or "", standingText(r), standingColor(r.value), 18)
			standingMeter(row, r.value, 2)
			if r.note then
				Kit.text({ Text = Format.escape(r.note), FontFace = F.serifItalic, TextSize = 12, TextColor3 = C.sub, LayoutOrder = 3, ZIndex = 2, Parent = row })
			end
		end
	end
	-- who you've heard of, and where you stand with them: the City opens up as a life goes on
	local known = self.life and self.life.known
	if known and (#known.list > 0 or known.hidden > 0) then
		heading(body, "Who you know of", nextOrder())
		Kit.text({
			Text = if Theme.isHunter()
				then "Everyone you've met, and how they feel about you. Cross one of them and they remember."
				else "Everyone the City has introduced you to, and how they feel about you. Cross one of them and they remember.",
			FontFace = F.serifItalic,
			TextSize = 12,
			TextColor3 = C.faint,
			LayoutOrder = nextOrder(),
			ZIndex = 2,
			Parent = body,
		})
		local groups = known.groups or { { id = "others", name = "" } }
		for _, gr in groups do
			local rows = {}
			for _, k in known.list do
				if (k.group or "others") == gr.id then
					table.insert(rows, k)
				end
			end
			local more = (known.hiddenBy and known.hiddenBy[gr.id]) or 0
			if #rows > 0 or more > 0 then
				if not (gr.id == "others" and #groups == 1) and gr.name and gr.name ~= "" then
					Kit.text({
						Text = string.format("%s <font color=\"#%s\">%d</font>", string.upper(Format.escape(gr.name)), C.faint:ToHex(), #rows),
						RichText = true,
						FontFace = F.displayMed,
						TextSize = 12,
						TextColor3 = C.accentHi,
						LayoutOrder = nextOrder(),
						ZIndex = 2,
						Parent = body,
					})
				end
				for _, k in rows do
					local row = card(body, nextOrder(), if k.rep and k.rep.value <= -30 then C.crimson else nil)
					nameRow(row, k.emblem, k.name or "", string.upper(k.status or ""), if k.status == "One of them" then C.accentHi else C.faint, 20)
					if k.rep then
						-- where you stand with them
						local line = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 16), LayoutOrder = 2, ZIndex = 2, Parent = row })
						local who = if k.rep.name and k.rep.name ~= k.name then "STANDING WITH " .. string.upper(Format.escape(k.rep.name)) else "YOUR STANDING"
						new("TextLabel", {
							BackgroundTransparency = 1,
							Size = UDim2.new(1, -120, 1, 0),
							Text = who,
							FontFace = F.displayMed,
							TextSize = 12,
							TextColor3 = C.faint,
							TextXAlignment = Enum.TextXAlignment.Left,
							TextTruncate = Enum.TextTruncate.AtEnd,
							ZIndex = 2,
							Parent = line,
						})
						new("TextLabel", {
							BackgroundTransparency = 1,
							AnchorPoint = Vector2.new(1, 0),
							Position = UDim2.new(1, 0, 0, 0),
							Size = UDim2.new(0, 120, 1, 0),
							Text = standingText(k.rep),
							FontFace = F.mono,
							TextSize = 12,
							TextColor3 = standingColor(k.rep.value),
							TextXAlignment = Enum.TextXAlignment.Right,
							ZIndex = 2,
							Parent = line,
						})
						standingMeter(row, k.rep.value, 3)
					end
					Kit.text({ Text = Format.escape(k.blurb or ""), FontFace = F.serif, TextSize = 12, TextColor3 = C.sub, LayoutOrder = 4, ZIndex = 2, Parent = row })
					if k.rep and k.rep.note then
						Kit.text({ Text = Format.escape(k.rep.note), FontFace = F.serifItalic, TextSize = 12, TextColor3 = standingColor(k.rep.value), LayoutOrder = 5, ZIndex = 2, Parent = row })
					end
				end
				if more > 0 then
					Kit.text({
						Text = if #rows == 0
							then string.format("%d here you haven't heard of yet.", more)
							else string.format("%d more here you haven't heard of yet.", more),
						FontFace = F.serifItalic,
						TextSize = 12,
						TextColor3 = C.faint,
						LayoutOrder = nextOrder(),
						ZIndex = 2,
						Parent = body,
					})
				end
			end
		end
	end
	Kit.text({
		Text = "Big things people do here go into the chronicle, and can turn up in each other's lives.",
		FontFace = F.ui,
		TextSize = 12,
		LineHeight = 1.15,
		TextColor3 = C.faint,
		LayoutOrder = nextOrder(),
		ZIndex = 2,
		Parent = body,
	})
end

-- ── Story: what this life is about, what's next, and how it has gone so far ──


function SidePanel:drawStory(body: Instance)
	local life = self.life
	local order = 0
	local function nextOrder()
		order += 1
		return order
	end
	local story = life and life.story
	if not life then
		heading(body, "Your story", nextOrder(), C.sub, "story")
		Kit.text({ Text = if Theme.isHunter() then "Start a life. Every child gets a story on the way in." else "Start a life. The City hands every child a story on the way in.", FontFace = F.serifItalic, TextSize = 13, TextColor3 = C.sub, LayoutOrder = nextOrder(), ZIndex = 2, Parent = body })
		return
	end
	if Theme.isHunter() and life.chapter then
        local panel=card(body,nextOrder(),C.accentHi)
        for i,t in life.chapter do
            Kit.text({Text=if i==3 then "Next  •  "..t else t,TextWrapped=true,TextSize=if i==1 then 17 else 13,FontFace=if i==1 then F.display else F.ui,TextColor3=if i==3 then C.accentHi else C.text,LayoutOrder=i,ZIndex=2,Parent=panel})
        end
    end
    -- (v0.13) the part of life this is
	if life.phase then
		local pc = if life.phase.color then Theme.rgb(life.phase.color) else C.strange
		local pcard = card(body, nextOrder(), pc)
		pcard.Name = "PhaseCard"
		Kit.caps({ Text = "This part of life" .. (if life.phase.nextName then ("  ·  next: " .. life.phase.nextName .. " at " .. tostring(life.phase.nextAt)) else ""), FontFace = F.displayMed, TextSize = 12, TextColor3 = C.faint, LayoutOrder = 1, ZIndex = 2, Parent = pcard })
		Kit.text({ Text = string.upper(Format.escape(life.phase.name or "")), FontFace = F.display, TextSize = 17, TextColor3 = pc, LayoutOrder = 2, ZIndex = 2, Parent = pcard })
		Kit.text({ Text = Format.escape(life.phase.line or ""), FontFace = F.serifItalic, TextSize = 12, TextColor3 = C.sub, LayoutOrder = 3, ZIndex = 2, Parent = pcard })
	end
	-- (v0.13) open cases, and the episodes this life has seen through
	local openCases = {}
	for _, c in life.cases or {} do
		if not c.solved then
			table.insert(openCases, c)
		end
	end
	if #openCases > 0 then
		heading(body, "Open cases", nextOrder(), C.strange)
		for _, c in openCases do
			local cc = card(body, nextOrder(), C.strange)
			Kit.text({ Text = string.upper(Format.escape(c.name)) .. Format.color(string.format(" %d/%d", math.min(c.clues, c.of), c.of), C.strange), FontFace = F.display, TextSize = 14, LayoutOrder = 1, ZIndex = 2, Parent = cc })
			local track = new("Frame", { BackgroundColor3 = C.panel, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 5), LayoutOrder = 2, ZIndex = 2, Parent = cc }, { Kit.corner(3) })
			new("Frame", { BackgroundColor3 = C.strange, BorderSizePixel = 0, Size = UDim2.new(math.clamp(c.clues / math.max(1, c.of), 0.03, 1), 0, 1, 0), ZIndex = 3, Parent = track }, { Kit.corner(3) })
		end
	end
	if life.episodes and #life.episodes > 0 then
		heading(body, string.format("Episodes  ·  %d seen through", #life.episodes), nextOrder(), C.strange)
		for i = #life.episodes, math.max(1, #life.episodes - 5), -1 do
			local e = life.episodes[i]
			local ec = if e.color then Theme.rgb(e.color) else C.strange
			Kit.text({
				Text = Format.color(string.upper(Format.escape(e.name or "")), ec) .. Format.color(" age " .. tostring(e.age or 0), C.faint) .. "\n" .. Format.escape(e.ending or ""),
				FontFace = F.uiMedium,
				TextSize = 12,
				TextColor3 = C.sub,
				LayoutOrder = nextOrder(),
				ZIndex = 2,
				Parent = body,
			})
		end
	end
	if story and story.name then
		local tone = Theme.tone(story.tone)
		-- the story: its name, its premise in a line, and what to do now
		local sc = card(body, nextOrder(), tone)
		sc.Name = "StoryCard"
		Kit.caps({ Text = if (story.act or 1) >= 2 then "Your story  ·  a second one" else "Your story", FontFace = F.displayMed, TextSize = 12, TextColor3 = C.faint, LayoutOrder = 1, ZIndex = 2, Parent = sc })
		Kit.text({ Text = string.upper(Format.escape(story.name)), FontFace = F.display, TextSize = 22, TextColor3 = tone, LayoutOrder = 2, ZIndex = 2, Parent = sc })
		Kit.text({ Text = Format.escape(story.hook or ""), FontFace = F.serifItalic, TextSize = 13, TextColor3 = C.sub, LayoutOrder = 3, ZIndex = 2, Parent = sc })
		local nextCard = card(body, nextOrder(), if story.ending then C.accent else tone)
		nextCard.Name = "StoryGoal"
		Kit.caps({ Text = if story.ending then "How it ended" else "Now", FontFace = F.display, TextSize = 13, TextColor3 = if story.ending then C.accentHi else tone, LayoutOrder = 1, ZIndex = 2, Parent = nextCard })
		Kit.text({ Text = Format.escape(story.ending or story.goal or "Live. The story finds you."), FontFace = F.serif, TextSize = 14, TextColor3 = C.text, LayoutOrder = 2, ZIndex = 2, Parent = nextCard })
		if not story.ending and story.nextAge then
			Kit.caps({ Text = "Next chapter at age " .. tostring(story.nextAge), FontFace = F.displayMed, TextSize = 12, TextColor3 = C.sub, LayoutOrder = 3, ZIndex = 2, Parent = nextCard })
		end

		-- THE CHAPTERS: behind you, the next one, still ahead
		local chapters = story.chapters or {}
		if #chapters > 0 then
			heading(body, "Chapters", nextOrder(), tone)
			local line = new("Frame", { Name = "Timeline", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, #chapters * 26), LayoutOrder = nextOrder(), ZIndex = 2, Parent = body })
			-- the rail the chapters hang on
			new("Frame", { BackgroundColor3 = C.stroke, BorderSizePixel = 0, Position = UDim2.fromOffset(6, 10), Size = UDim2.new(0, 2, 1, -20), ZIndex = 2, Parent = line })
			for i, ch in chapters do
				local y = (i - 1) * 26
				local done, isNext = ch.state == "done", ch.state == "next"
				new("Frame", {
					Name = "Dot",
					BackgroundColor3 = if done then tone elseif isNext then C.text else C.panelLo,
					BorderSizePixel = 0,
					Position = UDim2.fromOffset(if isNext then 0 else 2, y + (if isNext then 4 else 6)),
					Size = UDim2.fromOffset(if isNext then 14 else 10, if isNext then 14 else 10),
					Rotation = 45,
					ZIndex = 3,
					Parent = line,
				}, { Kit.stroke(if done then tone elseif isNext then C.text else C.strokeHi, 1, 0) })
				new("TextLabel", {
					BackgroundTransparency = 1,
					Position = UDim2.fromOffset(26, y),
					Size = UDim2.fromOffset(52, 22),
					Text = "AGE " .. tostring(ch.age),
					FontFace = F.displayMed,
					TextSize = 12,
					TextColor3 = if isNext then C.text else C.faint,
					TextXAlignment = Enum.TextXAlignment.Left,
					ZIndex = 2,
					Parent = line,
				})
				new("TextLabel", {
					BackgroundTransparency = 1,
					Position = UDim2.fromOffset(80, y),
					Size = UDim2.new(1, -80, 0, 22),
					Text = if done then Format.escape(ch.title or "") elseif isNext then "NEXT" else "· · ·",
					FontFace = if done then F.title elseif isNext then F.display else F.ui,
					TextSize = if isNext then 13 else 13,
					TextColor3 = if done then C.text elseif isNext then tone else C.faint,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextTruncate = Enum.TextTruncate.AtEnd,
					ZIndex = 2,
					Parent = line,
				})
			end
		end
		-- WHO'S IN IT: the faces of this story, with a line each
		local cast = story.cast or {}
		if #cast > 0 then
			heading(body, "Who's in it", nextOrder(), tone)
			for _, person in cast do
				local row = new("Frame", {
					Name = "Cast",
					BackgroundColor3 = C.panel,
					BackgroundTransparency = 0.25,
					BorderSizePixel = 0,
					Size = UDim2.new(1, 0, 0, 52),
					LayoutOrder = nextOrder(),
					ZIndex = 2,
					Parent = body,
				}, { Kit.corner(3) })
				local fig = AvatarView.new(self.ctx, { size = UDim2.fromOffset(44, 46), framing = "portrait", background = C.panelLo, zIndex = 3, still = true })
				fig.frame.Position = UDim2.fromOffset(3, 3)
				fig.frame.Parent = row
				fig:set({ look = person.look, age = 30, form = "human", sanity = 0 })
				new("TextLabel", {
					BackgroundTransparency = 1,
					Position = UDim2.fromOffset(56, 6),
					Size = UDim2.new(1, -62, 0, 18),
					Text = Format.escape(person.name or ""),
					FontFace = F.display,
					TextSize = 14,
					TextColor3 = C.text,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextTruncate = Enum.TextTruncate.AtEnd,
					ZIndex = 3,
					Parent = row,
				})
				new("TextLabel", {
					BackgroundTransparency = 1,
					Position = UDim2.fromOffset(56, 25),
					Size = UDim2.new(1, -62, 0, 22),
					Text = Format.escape(person.line or ""),
					FontFace = F.serifItalic,
					TextSize = 12,
					TextColor3 = C.sub,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextYAlignment = Enum.TextYAlignment.Top,
					TextTruncate = Enum.TextTruncate.AtEnd,
					ZIndex = 3,
					Parent = row,
				})
			end
		end
	else
		heading(body, "Your story", nextOrder(), C.sub, "story")
		Kit.empty(body, "The story you are in goes here. The next one finds you as you live.", nextOrder(), "year")
	end

	-- what your choices did (UI/ChoicesPage): one row, the page behind it
	if Theme.isHunter() and self.ctx.actions.openChoices then
		require(script.Parent:WaitForChild("ChoicesPage") :: any).row(body, nextOrder(), life, function()
			self.ctx.actions.openChoices()
		end)
	end

	-- what you chose, newest first (three, the rest is in the feed)
	local moments = story and story.moments
	if moments and #moments > 0 then
		heading(body, "What you did", nextOrder())
		for i = #moments, math.max(1, #moments - 3), -1 do
			local m = moments[i]
			local row = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = nextOrder(), ZIndex = 2, Parent = body })
			new("TextLabel", {
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(48, 18),
				Text = "AGE " .. tostring(m.age),
				FontFace = F.displayMed,
				TextSize = 12,
				TextColor3 = C.faint,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 2,
				Parent = row,
			})
			Kit.text({
				Text = "<b>" .. Format.escape(m.title or "") .. "</b>" .. (if m.choice then " " .. Format.color(Format.escape(m.choice), C.sub) else ""),
				FontFace = F.serif,
				TextSize = 13,
				TextColor3 = C.text,
				Position = UDim2.fromOffset(52, 0),
				Size = UDim2.new(1, -52, 0, 0),
				ZIndex = 2,
				Parent = row,
			})
		end
	end

	-- YOUR GOALS: what this life is working toward, with how far along each is
	local ambitions = life.ambitions or {}
	if #ambitions > 0 then
		heading(body, "Your goals", nextOrder(), C.accentHi, "goals")
		for _, a in ambitions do
			local gc = card(body, nextOrder())
			gc.Name = "Goal"
			-- (a name and a bar said nothing: what to do under it, and how far it is in numbers)
			local info = self.ctx.info
			local words = if a.of == "money" and a.need then "Have " .. Format.money(a.need, info) .. " at one time." else (a.desc or "")
			Kit.text({ Name = "Title", Text = Format.escape(a.name or ""), FontFace = F.uiBold, TextSize = 14, TextColor3 = C.text, LayoutOrder = 1, ZIndex = 2, Parent = gc })
			if words ~= "" then
				Kit.text({ Name = "Words", Text = Format.escape(words), FontFace = F.ui, TextSize = 13, TextColor3 = C.sub, LayoutOrder = 2, ZIndex = 2, Parent = gc })
			end
			if a.progress then
				local count = nil
				if a.have and a.need then
					count = if a.of == "money"
						then Format.moneyShort(math.min(a.have, a.need)) .. " of " .. Format.moneyShort(a.need)
						else string.format("%d of %d", math.floor(math.min(a.have, a.need)), a.need)
				end
				local line = new("Frame", { Name = "Count", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 18), LayoutOrder = 3, ZIndex = 2, Parent = gc })
				Kit.bar({ parent = line, anchor = Vector2.new(0, 0.5), position = UDim2.fromScale(0, 0.5), size = UDim2.new(1, if count then -104 else 0, 0, 6), color = C.accentHi, value = a.progress, zIndex = 2 })
				if count then
					new("TextLabel", {
						Name = "Number",
						BackgroundTransparency = 1,
						AnchorPoint = Vector2.new(1, 0.5),
						Position = UDim2.fromScale(1, 0.5),
						Size = UDim2.new(0, 96, 1, 0),
						Text = count,
						FontFace = F.display,
						TextSize = 12,
						TextColor3 = C.text,
						TextXAlignment = Enum.TextXAlignment.Right,
						ZIndex = 3,
						Parent = line,
					})
				end
			end
		end
	end

	-- stories behind you in this life
	local past = story and story.done
	if past and #past > 0 then
		heading(body, "Earlier in this life", nextOrder(), C.sub)
		for _, st in past do
			Kit.text({
				Text = "<b>" .. string.upper(Format.escape(st.name or "")) .. "</b>" .. (if st.ending then " " .. Format.color(Format.escape(st.ending), C.sub) else ""),
				FontFace = F.serif,
				TextSize = 13,
				TextColor3 = C.text,
				LayoutOrder = nextOrder(),
				ZIndex = 2,
				Parent = body,
			})
		end
	end

	-- the collection: stories this account has lived
	local stories = self.meta and self.meta.stories
	if stories and (stories.total or 0) > 0 then
		heading(body, string.format("Stories lived %d / %d", stories.lived or 0, stories.total), nextOrder())
		for i, st in stories.list do
			local endings = #(st.endings or {})
			Kit.text({
				Text = Format.color(string.upper(Format.escape(st.name)), Theme.tone(st.tone))
					.. Format.color(string.format(" %d %s  ·  %d %s", st.lives or 1, if (st.lives or 1) == 1 then "life" else "lives", endings, if endings == 1 then "ending" else "endings"), C.faint),
				FontFace = F.display,
				TextSize = 13,
				LayoutOrder = nextOrder(),
				ZIndex = 2,
				Parent = body,
			})
		end
	end
	self:drawChronicle(body, nextOrder)
end

-- this server's chronicle: big deeds people here have done (on STORY; it was on CITY)
function SidePanel:drawChronicle(body: Instance, nextOrder: () -> number)
	-- (nobody has done anything yet: no empty heading)
	if #self.chronicle == 0 then
		return
	end
	heading(body, "On this server", nextOrder())
	for i, entry in self.chronicle do
		if i > 6 then
			break
		end
		local row = card(body, nextOrder())
		Kit.text({ Text = Format.escape(entry.text), FontFace = F.serif, TextSize = 13, TextColor3 = C.text, LayoutOrder = 1, ZIndex = 2, Parent = row })
		Kit.caps({ Text = ago(entry.at), FontFace = F.displayMed, TextSize = 12, TextColor3 = C.faint, LayoutOrder = 2, ZIndex = 2, Parent = row })
	end
end

-- ── Family: the household you were born into, and the one you make ──────────

local FAMILY_GROUPS = {
	{ title = "Your parents", part = "family", kinds = { mother = true, father = true } },
	{ title = "Brothers and sisters", part = "family", kinds = { sibling = true } },
	{ title = "Your children", part = "family", kinds = { child = true } },
	{ title = "Your relatives", part = "family", kinds = { grandparent = true, aunt = true } },
	{ title = "Friends", part = "friends", kinds = { friend = true } },
	{ title = "Teachers and rivals", part = "training", kinds = { mentor = true, rival = true } },
	{ title = "Your household", part = "family", kinds = { partner = true } },
	{ title = "People you've met", part = "friends", kinds = { acquaintance = true } },
}

function SidePanel:personRow(body: Instance, order: number, rel)
	local ctx = self.ctx
	local alive = rel.alive
	local row = new("TextButton", {
		Name = "Person_" .. tostring(rel.id),
		AutoButtonColor = false,
		BackgroundColor3 = C.panelHi,
		BackgroundTransparency = if alive then 0 else 0.5,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 60),
		Text = "",
		LayoutOrder = order,
		ZIndex = 2,
		Parent = body,
	}, { Kit.corner(8) })
	local stroke = Kit.stroke(C.strokeHi, 1, 1)
	stroke.Parent = row
	local fig = AvatarView.new(ctx, { size = UDim2.fromOffset(42, 46), framing = "portrait", background = C.panel, zIndex = 3 })
	fig.frame.Position = UDim2.fromOffset(8, 8)
	fig.frame.Parent = row
	Kit.corner(5).Parent = fig.frame
	fig:set(rel.appearance)
	new("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(62, 6),
		Size = UDim2.new(1, if rel.bn then -138 else -70, 0, 18),
		Text = Format.escape(rel.name),
		FontFace = F.display,
		TextSize = 14,
		TextColor3 = if alive then C.text else C.sub,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 3,
		Parent = row,
	})
	local kindText = rel.kindName or rel.kind
	if rel.linked and rel.player then
		kindText ..= " (" .. rel.player .. ")"
	elseif rel.role then
		-- someone you've met: who they are to you
		kindText = rel.role
	elseif rel.jobShort then
		kindText ..= ", " .. rel.jobShort
	end
	new("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(62, 25),
		Size = UDim2.new(1, if rel.bn then -140 else -70, 0, 16),
		Text = Format.escape(kindText) .. (if alive then "  ·  age " .. tostring(rel.age) elseif rel.fate then "  ·  " .. Format.escape(rel.fate) else "  ·  gone at " .. tostring(rel.age)) .. (if rel.heir and alive then "  ·  heir" else ""),
		FontFace = F.ui,
		TextSize = 12,
		TextColor3 = if rel.linked then C.strange else C.sub,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 3,
		Parent = row,
	})
	-- THE BOND (life.relations[].bn, Games/BitLeveling/Bonds): the step and five pips, what they give
	-- you now, what the next step gives, and one button: the best thing to do together this year
	local bn = rel.bn
	if bn then
		local step = bn.step or 1
		local col = if not alive then C.faint elseif step >= 5 then C.accentHi elseif step >= 2 then C.good else C.sub
		local pips = new("Frame", { Name = "Pips", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 11), Size = UDim2.fromOffset(58, 10), ZIndex = 3, Parent = row }, { Kit.list(4, Enum.FillDirection.Horizontal) })
		for i = 1, 5 do
			local on = i <= step
			new("Frame", { BackgroundColor3 = if on then col else C.panel, BorderSizePixel = 0, Size = UDim2.fromOffset(8, 8), LayoutOrder = i, ZIndex = 3, Parent = pips }, { Kit.round(), Kit.stroke(if on then col else C.stroke, 1, 0.2) })
		end
		new("TextLabel", {
			Name = "Step", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 25), Size = UDim2.fromOffset(100, 16),
			Text = string.upper(bn.word or ""), FontFace = F.displayMed, TextSize = 12, TextColor3 = col, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 3, Parent = row,
		})
		local y = 43
		local function line(name: string, text: string, color: Color3, tall: number)
			new("TextLabel", {
				Name = name, BackgroundTransparency = 1, Position = UDim2.fromOffset(62, y), Size = UDim2.new(1, -72, 0, tall),
				Text = Format.escape(text), FontFace = if name == "Now" then F.uiBold else F.ui, TextSize = 12, TextColor3 = color, TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 3, Parent = row,
			})
			y += tall
		end
		if bn.now then
			line("Now", bn.now, if alive then C.text else C.sub, 16)
		end
		if alive and bn.next then
			local text = string.format("%d more to %s: %s", bn.need or 0, bn.next, bn.gives or "")
			line("Next", text, C.sub, if #text > 44 then 28 else 15)
		end
		y = math.max(y + 5, 62)
		local best = bn.best
		if alive and best then
			local b = Kit.button({
				name = "Do_" .. tostring(best.id),
				text = best.name .. (if (best.cost or 0) > 0 then "  ·  " .. tostring(best.cost) .. " million" else ""),
				style = "ghost",
				size = UDim2.new(1, -16, 0, 32),
				textSize = 13,
				zIndex = 4,
				onClick = function()
					ctx.actions.interact(rel.id, best.id)
				end,
			})
			b.Position = UDim2.fromOffset(8, y)
			b.Parent = row
			y += 40
		end
		row.Size = UDim2.new(1, 0, 0, y)
	end
	if not bn then
		-- the bond: a word for it, and a bar
		local bond = rel.bond or 0
		local word = if not alive then "Remembered" elseif bond >= 80 then "Close" elseif bond >= 55 then "Warm" elseif bond >= 30 then "Distant" else "Strained"
		new("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(62, 40),
			Size = UDim2.fromOffset(84, 14),
			Text = string.upper(word),
			FontFace = F.displayMed,
			TextSize = 12,
			TextColor3 = if not alive then C.faint elseif bond >= 55 then C.good elseif bond >= 30 then C.sub else C.crimsonHi,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 3,
			Parent = row,
		})
		local track = new("Frame", {
			BackgroundColor3 = C.panel,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 132, 0, 47),
			Size = UDim2.new(1, -146, 0, 4),
			ZIndex = 3,
			Parent = row,
		}, { Kit.corner(3) })
		new("Frame", {
			BackgroundColor3 = if not alive then C.faint elseif bond >= 30 then C.good else C.crimsonHi,
			BorderSizePixel = 0,
			Size = UDim2.new(math.clamp(bond / 100, 0, 1), 0, 1, 0),
			ZIndex = 3,
			Parent = track,
		}, { Kit.corner(3) })
		-- what you can do with them this year, right here (the first three; tap the row for all)
		local quick = {}
		for _, act in rel.interactions or {} do
			if #quick < 3 and act.enabled then
				table.insert(quick, act)
			end
		end
		if alive and #quick > 0 then
			-- (the words wrap to two short lines in a button, never "ASK ABOUT THEIR P...")
			row.Size = UDim2.new(1, 0, 0, 106)
			local bar = new("Frame", {
				Name = "Quick",
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(8, 62),
				Size = UDim2.new(1, -16, 0, 36),
				ZIndex = 4,
				Parent = row,
			}, { Kit.list(6, Enum.FillDirection.Horizontal) })
			for i, act in quick do
				local b = new("TextButton", {
					Name = "Do_" .. tostring(act.id),
					AutoButtonColor = false,
					BackgroundColor3 = C.panel,
					BorderSizePixel = 0,
					Size = UDim2.new(1 / #quick, -4, 1, 0),
					Text = string.upper(act.short or act.name),
					FontFace = F.displayMed,
					TextSize = 12,
					TextWrapped = true,
					TextColor3 = C.text,
					LayoutOrder = i,
					ZIndex = 5,
					Parent = bar,
				}, { Kit.corner(5), Kit.padding(2, 4, 2, 4) })
				Motion.attach(b, { press = 0.95 })
				-- what it gives, in the numbers this life would really get
				local gives = ""
				if act.scene then
					gives = " A scene: what you choose there decides what it gives."
				else
					local words = {}
					for _, c in DoTab.stakeChips(ctx, act.gains or (act.stakes and act.stakes.win), 5) do
						table.insert(words, c.text)
					end
					if #words > 0 then
						gives = (if act.stakes then " Win: " else " Gives ") .. table.concat(words, ", ") .. "."
					end
				end
				Tip.attach(b, act.name, (act.desc or "") .. gives .. (if act.cost and act.cost > 0 then " Costs " .. tostring(act.cost) .. "." else ""))
				b.Activated:Connect(function()
					if act.clash then
						-- a risk: the person's own sheet has the odds and the ways to go in
						ctx.actions.openPerson(rel)
					else
						ctx.actions.interact(rel.id, act.id)
					end
				end)
			end
		end
	end
	if alive then
		row.MouseEnter:Connect(function()
			Kit.tween(stroke, 0.1, { Color = C.strokeHi, Transparency = 0.5 })
		end)
		row.MouseLeave:Connect(function()
			Kit.tween(stroke, 0.1, { Color = C.strokeHi, Transparency = 1 })
		end)
		row.Activated:Connect(function()
			if self.drawer then
				self:closeDrawer()
			end
			ctx.actions.openPerson(rel)
		end)
	end
	return row
end

function SidePanel:drawFamily(body: Instance)
	local ctx = self.ctx
	local life = self.life
	local order = 0
	local function nextOrder()
		order += 1
		return order
	end
	if not life then
		heading(body, "Family", nextOrder(), C.sub, "family")
		Kit.text({ Text = "Start a life to see who you were born to.", FontFace = F.serifItalic, TextSize = 13, TextColor3 = C.sub, LayoutOrder = nextOrder(), ZIndex = 2, Parent = body })
		return
	end
	-- TIME FOR PEOPLE: its own three a year, apart from the actions spent on everything else
	if life.socialPerYear then
		local per, left = life.socialPerYear, life.socialLeft or 0
		local strip = new("Frame", { Name = "PeopleTime", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 22), LayoutOrder = nextOrder(), ZIndex = 2, Parent = body }, { Kit.list(6, Enum.FillDirection.Horizontal, nil, Enum.VerticalAlignment.Center) })
		for i = 1, per do
			new("Frame", {
				BackgroundColor3 = if i <= left then C.good else C.panelLo,
				BorderSizePixel = 0,
				Size = UDim2.fromOffset(14, 14),
				LayoutOrder = i,
				ZIndex = 2,
				Parent = strip,
			}, { Kit.round(), Kit.stroke(if i <= left then C.good else C.stroke, 1, 0.2) })
		end
		Kit.caps({
			Text = if left > 0 then string.format("Time with people: %d of %d left", left, per) else "No time for people left",
			Size = UDim2.new(1, -(per * 20 + 8), 1, 0),
			FontFace = F.display,
			TextSize = 13,
			TextColor3 = if left > 0 then C.text else C.sub,
			LayoutOrder = per + 1,
			ZIndex = 2,
			Parent = strip,
		})
		Kit.text({ Text = "Family and friends have their own time. It doesn't use up your actions.", FontFace = F.ui, TextSize = 12, TextColor3 = C.faint, LayoutOrder = nextOrder(), ZIndex = 2, Parent = body })
	end
	-- the household: the name, where it lives, what you were born into
	local living, gone = 0, 0
	for _, rel in life.relations or {} do
		if rel.kind == "mother" or rel.kind == "father" or rel.kind == "sibling" or rel.kind == "child" then
			if rel.alive then
				living += 1
			else
				gone += 1
			end
		end
	end
	heading(body, "Household", nextOrder(), nil, "home")
	local home = card(body, nextOrder(), C.accent)
	home.Name = "Household"
	Kit.text({ Text = string.upper("The " .. Format.escape(life.last or "") .. " family"), FontFace = F.display, TextSize = 17, TextColor3 = C.accentHi, LayoutOrder = 1, ZIndex = 2, Parent = home })
	Kit.text({ Text = Format.escape(life.zone or ""), FontFace = F.ui, TextSize = 12, TextColor3 = C.sub, LayoutOrder = 2, ZIndex = 2, Parent = home })
	local origin = life.origin
	if origin then
		Kit.text({
			Text = Format.color("BORN TO ", C.faint) .. "<b>" .. Format.escape(origin.name or "") .. "</b> " .. Format.escape(origin.desc or ""),
			FontFace = F.serif,
			TextSize = 13,
			TextColor3 = C.text,
			LayoutOrder = 3,
			ZIndex = 2,
			Parent = home,
		})
	end
	-- what the family owns, said plainly
	local household = life.household
	if household and household.owns then
		Kit.text({
			Name = "Owns",
			Text = Format.color("OWNS ", C.faint) .. Format.escape(household.owns),
			FontFace = F.serif,
			TextSize = 13,
			TextColor3 = C.text,
			LayoutOrder = 3,
			ZIndex = 2,
			Parent = home,
		})
	end
	-- and what each parent does for a living
	local jobs = {}
	for _, rel in life.relations or {} do
		if rel.job and (rel.kind == "mother" or rel.kind == "father") then
			table.insert(jobs, Format.color(string.upper(Format.escape(rel.kindName or rel.kind)) .. " ", C.faint) .. Format.escape(rel.first) .. " " .. Format.escape(rel.job) .. (if rel.alive then "" else Format.color(" (gone)", C.faint)))
		end
	end
	if #jobs > 0 then
		Kit.text({ Name = "Jobs", Text = table.concat(jobs, "\n"), FontFace = F.serif, TextSize = 13, TextColor3 = C.text, LayoutOrder = 3, ZIndex = 2, Parent = home })
	end
	local status
	if living == 0 and gone == 0 then
		status = "Nobody on the file but you."
	elseif living == 0 then
		status = "You're the last of them."
	elseif (life.age or 0) < 16 then
		status = string.format("%d of you under one roof. They decide where you live, for now.", living + 1)
	else
		status = string.format("%d living%s.", living, if gone > 0 then string.format(", %d gone", gone) else "")
	end
	Kit.text({ Text = status, FontFace = F.serifItalic, TextSize = 12, TextColor3 = C.sub, LayoutOrder = 4, ZIndex = 2, Parent = home })
	-- (BitLeveling: the FAMILY page, who they are and what home does for you: UI/FamilyPage)
	if life.family and ctx.actions.openFamilyPage then
		Kit.button({ name = "OpenFamily", text = "MY FAMILY: " .. string.upper(life.family.word or ""), size = UDim2.new(1, 0, 0, 40), order = 4, textSize = 14, zIndex = 2, parent = home, onClick = function()
			ctx.actions.openFamilyPage()
		end })
	end
	-- something to do together, when the year allows it
	local visit = nil
	for _, a in life.activities or {} do
		if a.family then
			visit = a
			break
		end
	end
	if visit then
		local b = Kit.button({
			name = "FamilyVisit",
			text = if visit.enabled then visit.name else (visit.reason or visit.name),
			style = if visit.enabled then "primary" else "ghost",
			size = UDim2.new(1, 0, 0, 34),
			order = 5,
			textSize = 14,
			zIndex = 2,
			enabled = visit.enabled,
			onClick = function()
				ctx.actions.doActivity(visit.id)
				if self.drawer then
					self:closeDrawer()
				end
			end,
		})
		b.Parent = home
	end
	-- the people, by how they're yours
	local shown = {}
	-- (the closest first)
	local people = table.clone(life.relations or {})
	table.sort(people, function(x, y)
		local bx, by = x.bond or 0, y.bond or 0
		return if bx ~= by then bx > by else (tonumber(x.id) or 0) < (tonumber(y.id) or 0)
	end)
	for _, group in FAMILY_GROUPS do
		local first = true
		for _, rel in people do
			if group.kinds[rel.kind] and rel.alive then
				if first then
					first = false
					heading(body, group.title, nextOrder(), nil, group.part)
				end
				shown[rel.id] = true
				self:personRow(body, nextOrder(), rel)
			end
		end
	end
	-- everyone else who matters
	local firstOther = true
	for _, rel in life.relations or {} do
		if not shown[rel.id] and rel.alive then
			if firstOther then
				firstOther = false
				heading(body, "Close to you", nextOrder(), nil, "friends")
			end
			shown[rel.id] = true
			self:personRow(body, nextOrder(), rel)
		end
	end
	-- the ones the City took
	local firstGone = true
	for _, rel in life.relations or {} do
		if not rel.alive then
			if firstGone then
				firstGone = false
				heading(body, "Gone", nextOrder(), C.faint)
			end
			self:personRow(body, nextOrder(), rel)
		end
	end
	if #(life.relations or {}) == 0 then
		Kit.empty(body, "The people you meet go here.", nextOrder(), "year")
	else
		Kit.text({ Text = "Tap someone to see all five steps, and everything you can do together.", FontFace = F.ui, TextSize = 12, TextColor3 = C.faint, LayoutOrder = nextOrder(), ZIndex = 2, Parent = body })
	end
end

-- (builds) the build card (life.build, Engine/View from Hunter/Builds): the archetype (or the
-- ones the build points at, before an awakening), then primary, secondary and weak with their
-- growth, in the words the awakening used
local ROLE_ROWS = { { "primary", "Primary" }, { "secondary", "Secondary" }, { "weak", "Weak" } }
function SidePanel:drawBuild(body: Instance, nextOrder: () -> number)
	local b = self.life.build
	heading(body, "Build", nextOrder(), nil, "training")
	local a = b.archetype
	local bc = card(body, nextOrder(), if a then C.strange else nil)
	bc.Name = "Build"
	if a then
		Kit.caps({ Name = "Archetype", Text = string.upper(Format.escape(a.name or "")) .. "  ·  " .. string.upper(Format.escape(a.perk or "")), Size = UDim2.new(1, 0, 0, 18), FontFace = F.display, TextSize = 14, TextColor3 = C.strange, TextTruncate = Enum.TextTruncate.AtEnd, LayoutOrder = 1, ZIndex = 2, Parent = bc })
		Kit.text({ Text = Format.escape((a.className or "") .. " archetype. " .. (a.line or "")), FontFace = F.serifItalic, TextSize = 12, TextColor3 = C.sub, LayoutOrder = 2, ZIndex = 2, Parent = bc })
		if a.effect and a.effect ~= "" then
			Kit.text({ Name = "ArchetypeEffect", Text = Format.escape(a.effect), FontFace = F.uiMedium, TextSize = 12, LineHeight = 1.15, TextColor3 = C.accentHi, LayoutOrder = 3, ZIndex = 2, Parent = bc })
		end
	else
		local leans = {}
		for _, l in b.leans or {} do
			table.insert(leans, string.format("%s (%s)", l.name, l.className))
		end
		Kit.text({ Text = if #leans > 0 then "Not awakened. If you ever do, this build points to: " .. table.concat(leans, ", ") .. "." else "Not awakened.", FontFace = F.serifItalic, TextSize = 12, TextColor3 = C.sub, LayoutOrder = 1, ZIndex = 2, Parent = bc })
	end
	-- primary, secondary, weak: a row each
	for i, r in ROLE_ROWS do
		local row = b[r[1]]
		if row then
			local color = if r[1] == "weak" then C.crimsonHi elseif r[1] == "primary" then C.good else C.text
			local line = new("Frame", { Name = "Role_" .. r[1], BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 18), LayoutOrder = 3 + i, ZIndex = 2, Parent = bc })
			Kit.caps({ Text = string.upper(r[2]), Size = UDim2.new(0, 84, 1, 0), FontFace = F.display, TextSize = 12, TextColor3 = C.faint, ZIndex = 2, Parent = line })
			Kit.text({ Text = Format.escape(row.name), Position = UDim2.fromOffset(84, 0), Size = UDim2.new(1, -150, 1, 0), AutomaticSize = Enum.AutomaticSize.None, FontFace = F.displayMed, TextSize = 14, TextColor3 = color, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 2, Parent = line })
			Kit.text({ Text = row.text .. " growth", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.new(0, 90, 1, 0), AutomaticSize = Enum.AutomaticSize.None, TextXAlignment = Enum.TextXAlignment.Right, FontFace = F.mono, TextSize = 12, TextColor3 = color, ZIndex = 2, Parent = line })
		end
	end
	local notes = {}
	if b.health then
		table.insert(notes, string.format("Max Vitality ×%.2f", b.health))
	end
	if b.surprise then
		table.insert(notes, "A build nobody in the family saw coming")
	end
	if b.awakened and b.born and b.reshaped == "class" then
		table.insert(notes, "Born " .. b.born .. ". The mana pulled it toward the class")
	elseif b.awakened and b.born and b.reshaped == "reshaped" then
		table.insert(notes, "Born " .. b.born .. ". The awakening reshaped it")
	end
	if #notes > 0 then
		Kit.text({ Name = "BuildNotes", Text = Format.escape(table.concat(notes, ". ") .. "."), FontFace = F.ui, TextSize = 12, LineHeight = 1.15, TextColor3 = C.faint, LayoutOrder = 8, ZIndex = 2, Parent = bc })
	end
end

function SidePanel:drawYou(body: Instance)
	local life = self.life
	local order = 0
	local function nextOrder()
		order += 1
		return order
	end
	-- (BitLeveling) THE LICENCE: what the Association has on you, first
	if Theme.isHunter() and life then
		heading(body, "Hunter licence", nextOrder(), nil, "hunter")
		local rank = HunterUi.lifeRank(life)
		local class = if rank then HunterUi.lifeClass(life) else nil
		local lic = card(body, nextOrder(), if rank then Theme.rankColor(rank) else nil)
		lic.Name = "Licence"
		local row = new("Frame", { Name = "Row", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 48), LayoutOrder = 1, ZIndex = 2, Parent = lic })
		local badge = if rank then HunterUi.rankBadge(rank, 48) else HunterUi.rankBadge(1, 48)
		badge.Parent = row
		Kit.raise(badge, 3)
		if not rank then
			for _, d in badge:GetDescendants() do
				if d:IsA("TextLabel") then
					d.Text = "?"
					d.TextColor3 = C.faint
				end
			end
		end
		Kit.caps({
			Name = "RankName",
			Text = if rank then Theme.rankLetters[rank] .. "-rank Hunter" else "Unawakened",
			Position = UDim2.fromOffset(58, 4),
			Size = UDim2.new(1, -58, 0, 22),
			FontFace = F.title,
			TextSize = 17,
			TextColor3 = if rank then Theme.rankColor(rank):Lerp(Color3.new(1, 1, 1), 0.2) else C.sub,
			ZIndex = 3,
			Parent = row,
		})
		Kit.text({
			Name = "RankLine",
			Text = if rank then Format.escape((life.form and life.form.desc) or "") else "No mana has woken in you. Most people never awaken; some do, at any age.",
			Position = UDim2.fromOffset(58, 26),
			Size = UDim2.new(1, -58, 0, 0),
			FontFace = F.ui,
			TextSize = 12,
			LineHeight = 1.15,
			TextColor3 = C.sub,
			ZIndex = 3,
			Parent = row,
		})
		row.AutomaticSize = Enum.AutomaticSize.Y
		-- YOUR CLASS: what it is, what it's good at, the stats it leans on ("No class yet" before
		-- an awakening)
		heading(body, "Your class", nextOrder())
		local def = class and Theme.classes[class]
		-- (before Rank Day: the one picked in the creator, said as what it will be)
		local pickedId, pickedWords = nil, nil
		if not def then
			pickedId, pickedWords = HunterUi.picked(life)
			def = pickedId and Theme.classes[pickedId]
		end
		local ccard = card(body, nextOrder(), if def then def.color else nil)
		ccard.Name = "YourClass"
		local crow = new("Frame", { Name = "Class", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, ZIndex = 2, Parent = ccard })
		local mark
		if def then
			mark = HunterUi.classBadge(pickedId or class, 44)
		else
			mark = new("Frame", { Name = "ClassBadge", BackgroundTransparency = 1, Size = UDim2.fromOffset(44, 44) }, { Kit.round(), Kit.stroke(C.faint, 1.5, 0.2) })
		end
		mark.Parent = crow
		Kit.raise(mark, 3)
		local words = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(56, 0), Size = UDim2.new(1, -56, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 2, Parent = crow }, { Kit.list(Theme.space.xs) })
		Kit.caps({ Name = "ClassName", Text = if def then (pickedWords or def.name) else "No class yet", Size = UDim2.new(1, 0, 0, 22), FontFace = F.title, TextSize = 17, TextColor3 = if def then def.color:Lerp(Color3.new(1, 1, 1), 0.2) else C.sub, LayoutOrder = 1, ZIndex = 3, Parent = words })
		Kit.text({ Name = "ClassLine", Text = if pickedId then "The class you picked. You wake up as one on Rank Day, at 12." elseif def then def.line else "You get a class when you awaken. Your build leans you toward one.", FontFace = F.ui, TextSize = 13, TextColor3 = C.text, LayoutOrder = 2, ZIndex = 3, Parent = words })
		if def then
			Kit.text({ Name = "ClassStats", Text = Format.color("LEANS ON ", C.sub) .. Format.escape(def.stats), FontFace = F.displayMed, TextSize = 12, TextColor3 = def.color:Lerp(Color3.new(1, 1, 1), 0.35), LayoutOrder = 3, ZIndex = 3, Parent = words })
		end
		-- (builds) THE BUILD: the shape of the stats and the archetype (Hunter/Builds)
		if type(life.build) == "table" then
			self:drawBuild(body, nextOrder)
		end
		-- (the estate) THE ASSOCIATION: your standing, and what you own (view.estate)
		local est = life.estate
		if type(est) == "table" and (est.assoc or est.assets) then
			heading(body, "Association", nextOrder(), nil, "hunter")
			local ecard = card(body, nextOrder(), Theme.tint.gold)
			ecard.Name = "Standing"
			local a = est.assoc
			if a then
				Kit.caps({ Name = "Tier", Text = tostring(a.tier), Size = UDim2.new(1, 0, 0, 20), FontFace = F.title, TextSize = 17, TextColor3 = Theme.tint.gold, LayoutOrder = 1, ZIndex = 3, Parent = ecard })
				Kit.text({ Name = "StandingLine", Text = string.format("%s  ·  levy %d%%  ·  standing %d%s", tostring(a.branch), a.tax or 0, a.score or 0, if a.next then " of " .. a.next else ""), FontFace = F.ui, TextSize = 13, TextColor3 = C.text, LayoutOrder = 2, ZIndex = 3, Parent = ecard })
				if a.blocked or (a.strikes or 0) > 0 or (a.owed or 0) > 0 then
					Kit.text({ Name = "Rules", Text = a.blocked or string.format("Strikes: %d  ·  fines owed: %s", a.strikes or 0, Format.money(a.owed or 0)), FontFace = F.ui, TextSize = 12, TextColor3 = C.crimsonHi, LayoutOrder = 3, ZIndex = 3, Parent = ecard })
				end
			end
			if est.assets then
				local last = est.assets.last
				Kit.text({ Name = "Assets", Text = string.format("Assets owned: %d%s", est.assets.n or 0, if type(last) == "table" then "  ·  last year " .. Format.money(last.net or 0) else ""), FontFace = F.ui, TextSize = 13, TextColor3 = C.sub, LayoutOrder = 4, ZIndex = 3, Parent = ecard })
			end
		end
	end
	-- family name
	heading(body, "Family name", nextOrder(), nil, "family")
	local fam = card(body, nextOrder())
	local sn = self.surnames
	local current = (sn and sn.current) or (self.meta and self.meta.surname)
	local tierColor = C.text
	local tierName = ""
	for _, t in (sn and sn.tiers) or {} do
		if current and t.id == current.tier then
			tierColor = if t.color then Theme.rgb(t.color) else C.text
			tierName = t.name
		end
	end
	Kit.text({
		Text = if current then (Format.color(Format.escape(current.name), tierColor) .. " · " .. Format.color(string.upper(tierName), C.faint)) else "No family name yet",
		FontFace = F.display,
		TextSize = 17,
		TextColor3 = C.text,
		LayoutOrder = 1,
		ZIndex = 2,
		Parent = fam,
	})
	local rolls = (sn and sn.rolls) or (self.meta and self.meta.rolls) or 0
	local rollBtn = Kit.button({
		name = "OpenSurnames",
		text = string.format("Roll a name (%d)", rolls),
		style = if rolls > 0 then "primary" else "ghost",
		size = UDim2.new(1, 0, 0, 32),
		order = 2,
		textSize = 13,
		zIndex = 2,
		onClick = function()
			if self.ctx.actions.openSurnames then
				self.ctx.actions.openSurnames()
			end
		end,
	})
	rollBtn.Parent = fam
	if not life then
		Kit.text({ Text = "Start a life to see your build here.", FontFace = F.serifItalic, TextSize = 13, TextColor3 = C.sub, LayoutOrder = nextOrder(), ZIndex = 2, Parent = body })
		return
	end
	-- RENOWN: what the City calls you (Hana's grades for a threat), and what that does for you
	local renown = life.renown
	if renown and (renown.rank > 0 or renown.points > 0 or (life.age or 0) >= 16) then
		heading(body, "Renown", nextOrder(), nil, "goals")
		local rcolor = if renown.color then Theme.rgb(renown.color) else C.sub
		local rcard = card(body, nextOrder(), if renown.rank > 0 then rcolor else nil)
		Kit.text({
			Text = Format.color(string.upper(Format.escape(renown.name or "")), rcolor) .. " · " .. Format.color(string.format("%d OF %d", renown.rank, renown.of or 0), C.faint),
			FontFace = F.display,
			TextSize = 17,
			LayoutOrder = 1,
			ZIndex = 2,
			Parent = rcard,
		})
		Kit.text({ Text = Format.escape(renown.desc or ""), FontFace = F.serif, TextSize = 12, TextColor3 = C.sub, LayoutOrder = 2, ZIndex = 2, Parent = rcard })
		local nxt = renown.next
		if nxt then
			local span = math.max(1, nxt.at - (nxt.from or 0))
			local into = math.clamp(renown.points - (nxt.from or 0), 0, span)
			local track = new("Frame", { BackgroundColor3 = C.panelLo, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 6), LayoutOrder = 3, ZIndex = 2, Parent = rcard })
			new("Frame", { BackgroundColor3 = if renown.rank > 0 then rcolor else C.accentHi, BorderSizePixel = 0, Size = UDim2.fromScale(into / span, 1), ZIndex = 3, Parent = track })
		end
		Kit.text({
			Text = if nxt
				then string.format("%d renown. %d more and the City calls you %s.", renown.points, math.max(0, nxt.at - renown.points), Format.escape(nxt.name))
				else string.format("%d renown. Hana has no grade above this one.", renown.points),
			FontFace = F.mono,
			TextSize = 12,
			TextColor3 = C.faint,
			LayoutOrder = 4,
			ZIndex = 2,
			Parent = rcard,
		})
		Kit.text({
			Text = "Beating strong foes, hard jobs, hard years, your Office and deeds (on the DO tab) all add to it.",
			FontFace = F.serifItalic,
			TextSize = 12,
			TextColor3 = C.faint,
			LayoutOrder = 5,
			ZIndex = 2,
			Parent = rcard,
		})
	end
	-- AN OFFICE OF YOUR OWN: its size is its rank, and it pays by the year
	local office = life.office
	if office then
		heading(body, "Your Office", nextOrder(), nil, "work")
		local ocard = card(body, nextOrder(), C.money)
		Kit.text({
			Text = Format.color(string.upper("The " .. Format.escape(office.name or "") .. " Office"), C.money) .. " · " .. Format.color(string.format("SIZE %d OF %d", office.size or 1, office.of or 1), C.faint),
			FontFace = F.display,
			TextSize = 17,
			LayoutOrder = 1,
			ZIndex = 2,
			Parent = ocard,
		})
		local rank = tostring(office.rank or "")
		Kit.text({
			Text = Format.escape(string.upper(string.sub(rank, 1, 1)) .. string.sub(rank, 2) .. ". " .. (office.desc or "")),
			FontFace = F.serif,
			TextSize = 12,
			TextColor3 = C.sub,
			LayoutOrder = 2,
			ZIndex = 2,
			Parent = ocard,
		})
		Kit.text({
			Text = string.format("Pays %s Ahn a year.%s", Format.number(office.income or 0), if office.next then " Grow it with deeds: next is " .. Format.escape(office.next) .. "." else " It can't grow any bigger."),
			FontFace = F.mono,
			TextSize = 12,
			TextColor3 = C.faint,
			LayoutOrder = 3,
			ZIndex = 2,
			Parent = ocard,
		})
		-- (v0.18) what's in it, and the way in
		if office.building then
			Kit.text({
				Text = string.format("%s  ·  %d of %d Fixers hired%s", Format.escape(tostring(office.building.name or "")), #(office.crew or {}), office.building.crew or 0, if (office.fightBase or 0) > 0 then string.format("  ·  +%d in fights", office.fightBase) else ""),
				FontFace = F.mono,
				TextSize = 12,
				TextColor3 = C.sub,
				LayoutOrder = 4,
				ZIndex = 2,
				Parent = ocard,
			})
		end
		Kit.button({
			name = "ManageOffice",
			text = if office.named == false then "Name your Office" else "Manage the Office",
			style = "primary",
			size = UDim2.new(1, 0, 0, 36),
			order = 5,
			textSize = 14,
			zIndex = 3,
			parent = ocard,
			onClick = function()
				if self.ctx.actions.openOffice then
					self.ctx.actions.openOffice({ naming = office.named == false })
				end
			end,
		})
	end
	-- A HOME OF YOUR OWN (bought from a letting agent: DO tab, Spend)
	local homeV = life.home
	if homeV then
		heading(body, "Your home", nextOrder(), nil, "home")
		local hcard = card(body, nextOrder(), C.good)
		local hname = tostring(homeV.name or "")
		Kit.text({
			Text = Format.color(string.upper(Format.escape(hname)), C.good) .. " · " .. Format.color("SINCE AGE " .. tostring(homeV.since or 0), C.faint),
			FontFace = F.display,
			TextSize = 14,
			LayoutOrder = 1,
			ZIndex = 2,
			Parent = hcard,
		})
		Kit.text({ Text = Format.escape(homeV.desc or ""), FontFace = F.serif, TextSize = 12, TextColor3 = C.sub, LayoutOrder = 2, ZIndex = 2, Parent = hcard })
		local bits = {}
		if (homeV.safety or 0) > 0 then
			table.insert(bits, string.format("%d%% less trouble in the streets", math.floor(homeV.safety * 100 + 0.5)))
		end
		if (homeV.hideout or 0) > 0 then
			table.insert(bits, string.format("grudges find you %d%% less", math.floor(homeV.hideout * 100 + 0.5)))
		end
		if (homeV.sanity or 0) ~= 0 and not (self.ctx.info and self.ctx.info.noSanity) then
			table.insert(bits, string.format("%s%d Sanity a year", if homeV.sanity > 0 then "+" else "", homeV.sanity))
		end
		if (homeV.income or 0) > 0 then
			table.insert(bits, string.format("%s rent in a year", Format.money(homeV.income, self.ctx.info)))
		end
		table.insert(bits, string.format("%s a year to keep", Format.money(homeV.upkeep or 0, self.ctx.info)))
		Kit.text({ Text = table.concat(bits, "  ·  "), FontFace = F.mono, TextSize = 12, TextColor3 = C.faint, LayoutOrder = 3, ZIndex = 2, Parent = hcard })
		Kit.text({
			Text = string.format("A letting agent would buy it back for %s. If you can't pay the upkeep, it's taken back.", Format.money(homeV.sellFor or 0, self.ctx.info)),
			FontFace = F.serifItalic,
			TextSize = 12,
			TextColor3 = C.faint,
			LayoutOrder = 4,
			ZIndex = 2,
			Parent = hcard,
		})
	end
	-- the talent you were born with, and your sins
	local talent = life.talent
	if talent then
		heading(body, "Talent", nextOrder(), nil, "goals")
		local tcolor = if talent.color then Theme.rgb(talent.color) else C.accentHi
		local tcard = card(body, nextOrder(), tcolor)
		Kit.text({
			Text = Format.color(string.upper(Format.escape(talent.name)), tcolor) .. " · " .. Format.color(string.upper(Format.escape(talent.tierName or talent.tier or "")), C.faint),
			FontFace = F.display,
			TextSize = 17,
			LayoutOrder = 1,
			ZIndex = 2,
			Parent = tcard,
		})
		Kit.text({ Text = Format.escape(talent.desc or ""), FontFace = F.serif, TextSize = 12, TextColor3 = C.sub, LayoutOrder = 2, ZIndex = 2, Parent = tcard })
		if talent.asleep then
			-- (v0.12) a gift that hasn't woken yet does nothing yet
			Kit.text({
				Text = Format.color("ASLEEP", C.strange) .. " " .. Format.escape(if talent.wakes then "It wakes " .. talent.wakes .. ". Until then it does nothing at all." else "It hasn't woken yet. Until it does, it does nothing at all."),
				FontFace = F.displayMed,
				TextSize = 12,
				TextColor3 = C.faint,
				LayoutOrder = 4,
				ZIndex = 2,
				Parent = tcard,
			})
		end
		local sins = {}
		for _, a in life.affinities or {} do
			table.insert(sins, Format.color(string.upper(Format.escape(a.name)), Theme.rgb(a.color)))
		end
		if #sins > 0 or talent.resonance then
			Kit.text({
				Text = (if #sins > 0 then Format.color(if Theme.isHunter() then "CLASS " else "SINS ", C.faint) .. table.concat(sins, " ") else "") .. (if talent.resonance then " · " .. Format.color("RESONANCE", tcolor) else ""),
				FontFace = F.displayMed,
				TextSize = 12,
				LayoutOrder = 3,
				ZIndex = 2,
				Parent = tcard,
			})
		end
	end
	-- (v0.17) how long this body is good for, old blood, and who's teaching you
	if life.lifespan or life.bloodStage or life.trainer then
		heading(body, "Body, blood and training", nextOrder(), nil, "health")
		local bc = card(body, nextOrder())
		local lines = {}
		if life.lifespan then
			table.insert(lines, string.format("<b>Lifespan</b> about %d years (you're %d).", life.lifespan, life.age or 0) .. (if Theme.isHunter() then "" else " K Corp courses and Workshop bodies push it back."))
		end
		if life.bloodStage then
			table.insert(lines, "<b>Old blood</b> " .. Format.escape(life.bloodStage) .. ". The older the blood, the stronger it gets.")
		end
		if type(life.trainer) == "table" then
			local t = life.trainer
			table.insert(lines, string.format("<b>Training</b> %s, lesson %d of %d%s.", Format.escape(t.name or "?"), t.lessons or 0, t.total or 0, if t.nextUp then ". Next: " .. Format.escape(t.nextUp) else ""))
		end
		Kit.text({ Text = table.concat(lines, "\n"), FontFace = F.ui, TextSize = 12, TextColor3 = C.sub, LayoutOrder = 1, ZIndex = 2, Parent = bc })
	end
	-- the discipline: a way of fighting, and the organisation it belongs to
	local style = life.style
	if not style and self.ctx.info and self.ctx.info.schools then
		heading(body, "Discipline", nextOrder(), nil, "training")
		local nc = card(body, nextOrder())
		Kit.text({ Text = "NONE YET", FontFace = F.display, TextSize = 14, TextColor3 = C.sub, LayoutOrder = 1, ZIndex = 2, Parent = nc })
		Kit.text({
			Text = if Theme.isHunter() then "Nobody invents a way of fighting alone. Guilds and schools train their own: join one, or find someone who was trained there." else "Nobody in the City invents a way of fighting. Associations, Fingers, Wings and Offices train their own: join one, or find someone who was trained there.",
			FontFace = F.serif,
			TextSize = 12,
			TextColor3 = C.sub,
			LayoutOrder = 2,
			ZIndex = 2,
			Parent = nc,
		})
	end
	if style then
		local school = style.school
		heading(body, if school then "Discipline" else "Fighting style", nextOrder(), nil, "training")
		local sc = card(body, nextOrder(), if style.color then Theme.rgb(style.color) else nil)
		local color = if style.color then Theme.rgb(style.color) else C.accentHi
		if school then
			Kit.text({ Text = string.upper(Format.escape(school.name)), FontFace = F.display, TextSize = 17, TextColor3 = C.text, LayoutOrder = 0, ZIndex = 2, Parent = sc })
		end
		Kit.text({ Text = Format.color(string.upper(Format.escape(style.name)), color), FontFace = F.display, TextSize = if school then 14 else 17, LayoutOrder = 1, ZIndex = 2, Parent = sc })
		Kit.text({ Text = Format.escape(style.desc or ""), FontFace = F.serif, TextSize = 12, TextColor3 = C.sub, LayoutOrder = 2, ZIndex = 2, Parent = sc })
		local track = new("Frame", { BackgroundColor3 = C.panel, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 8), LayoutOrder = 3, ZIndex = 2, Parent = sc }, { Kit.corner(3) })
		new("Frame", {
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			Size = UDim2.new(math.clamp((style.mastery or 0) / math.max(1, style.maxMastery or 5), 0, 1), 0, 1, 0),
			ZIndex = 2,
			Parent = track,
		}, { Kit.corner(3) })
		Kit.caps({ Text = string.format("Mastery %d / %d   ·   Potency x%d", style.mastery or 0, style.maxMastery or 5, style.potency or 1), FontFace = F.displayMed, TextSize = 12, TextColor3 = C.faint, LayoutOrder = 4, ZIndex = 2, Parent = sc })
		if school then
			local line
			if school.free then
				line = "Handed down from one person to the next. Nobody can lock it away."
			elseif school.training then
				line = "You're inside " .. (school.org or "the organisation") .. ": it will train you as far as you can go."
			else
				line = string.format("It belongs to %s. Outside it you stop at mastery %d.", school.org or "its organisation", style.cap or 2)
			end
			Kit.text({ Text = Format.escape(line), FontFace = F.ui, TextSize = 12, TextColor3 = if school.training or school.free then C.good else C.accentHi, LayoutOrder = 5, ZIndex = 2, Parent = sc })
		end
	end
	-- books and scrolls: what you hold, what each teaches, and reading it
	if life.books and #life.books > 0 then
		heading(body, "Books and scrolls", nextOrder(), nil, "school")
		for _, b in life.books do
			local bc = card(body, nextOrder(), if b.trained then C.accentHi else nil)
			bc.Name = "Book_" .. tostring(b.id)
			Kit.text({ Text = string.upper(Format.escape(b.name)), FontFace = F.display, TextSize = 14, TextColor3 = C.text, LayoutOrder = 1, ZIndex = 2, Parent = bc })
			Kit.text({ Text = Format.escape(b.desc or ""), FontFace = F.serif, TextSize = 12, TextColor3 = C.sub, LayoutOrder = 2, ZIndex = 2, Parent = bc })
			if b.teaches then
				Kit.text({
					Text = Format.color("TEACHES ", C.sub) .. Format.color(string.upper(Format.escape(b.teaches)), C.good) .. (if b.teachesDesc then " " .. Format.escape(b.teachesDesc) else ""),
					FontFace = F.ui,
					TextSize = 12,
					TextColor3 = C.sub,
					LayoutOrder = 3,
					ZIndex = 2,
					Parent = bc,
				})
			end
			if b.needs then
				Kit.text({
					Text = if b.trained then "Written for " .. Format.escape(b.needs) .. " training, which you have." else "Written for " .. Format.escape(b.needs) .. " training. You can't follow it until you have that: it will keep (and pass to an heir).",
					FontFace = F.ui,
					TextSize = 12,
					TextColor3 = if b.trained then C.good else C.accentHi,
					LayoutOrder = 4,
					ZIndex = 2,
					Parent = bc,
				})
			end
			local read = Kit.button({
				name = "Read_" .. tostring(b.id),
				text = if b.canRead then "Read it  ·  one action" else (b.reason or "Can't be read now"),
				style = if b.canRead then "primary" else "ghost",
				size = UDim2.new(1, 0, 0, 30),
				order = 5,
				textSize = 12,
				zIndex = 2,
				enabled = b.canRead == true,
				onClick = function()
					if b.activity and self.ctx.actions.doActivity then
						self.ctx.actions.doActivity(b.activity)
					end
				end,
			})
			read.Parent = bc
		end
	end
	-- traits (none yet: no empty heading)
	if #(life.traits or {}) > 0 then
		heading(body, "Traits", nextOrder(), nil, "hobby")
	end
	for _, t in life.traits or {} do
		local tc = card(body, nextOrder())
		Kit.text({ Text = string.upper(Format.escape(t.name)), FontFace = F.display, TextSize = 14, TextColor3 = C.text, LayoutOrder = 1, ZIndex = 2, Parent = tc })
		Kit.text({ Text = Format.escape(t.desc or ""), FontFace = F.serif, TextSize = 12, TextColor3 = C.sub, LayoutOrder = 2, ZIndex = 2, Parent = tc })
	end
	-- who you are on paper
	if life.appearance then
		heading(body, "On file", nextOrder())
		local fileCard = card(body, nextOrder())
		local holder = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 110), LayoutOrder = 1, ZIndex = 2, Parent = fileCard })
		local fig = AvatarView.new(self.ctx, { size = UDim2.fromOffset(92, 108), framing = "full", background = C.panel, zIndex = 2 })
		fig.frame.Parent = holder
		fig:set(life.appearance)
		Kit.text({
			-- (a zone with its own " · " in it, "Central of Seoul · Gangnam", gets the same narrow one)
			Text = string.format("<b>%s %s</b>\nAge %d%s%s", Format.escape(life.first), Format.escape(life.last), life.age or 0, if string.find(life.zone or "", " · ", 1, true) then " · " else "  ·  ", Format.escape(life.zone or "")),
			FontFace = F.ui,
			TextSize = 12,
			TextColor3 = C.sub,
			Position = UDim2.fromOffset(104, 6),
			Size = UDim2.new(1, -104, 0, 0),
			ZIndex = 2,
			Parent = holder,
		})
	end
end

return SidePanel
