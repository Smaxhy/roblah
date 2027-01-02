--[[
	The creator (v0.8): one screen, no steps.
		local quick = QuickStart.new(ctx, parent)  -> { frame, refresh(modeId), refreshTalent(), look(), openTab(id) }

	Left (top, on a phone): your character on a lit stage, turning. Random rolls a whole new
	look; the name sits on the stage.
	Right (below): tabs, each a grid you tap: Looks (premade characters), Skin, Hair, Face,
	Outfit, Weapon, Extras, and Sins (lean toward two of the seven; your talent and its rerolls).
	The Hunter style (BitLeveling) has no premade characters and no whole outfits: five steps,
	numbered, one thing each: LOOK (skin, build, hair, hair colour, eyes, expression), CLOTHES (a
	top, bottoms and shoes, the tops and bottoms each with a row of colours: a piece at a time),
	GEAR (on the head, the face and the hands; a card frame), WHEN, CLASS. Bottom: your talent,
	and BE BORN. ONE CHARACTER: the stage is the R6 rig the live city walks (UI/RigView), the
	pickers are the CHARACTER creator's own lists (Hunter/Looks: every top, bottom and pair of
	shoes), and the look you're born in (payload.r6) is the look you walk the city in. It starts
	as the look you have; RANDOM deals a new face and one basic outfit (Hunter/Wardrobe).
	BitLeveling (a pack with countries) adds three steps of its own (UI/BirthSteps): WHERE (a
	country, then a city) first, FAMILY (a slot spin for your family name, from that country's
	names) second, and TALENT (a spin that shows the talent you were dealt) last. BE BORN stays
	locked, and says what's left, until both spins are done; RANDOM NAME on the stage deals a
	first name from the picked country.
	Other packs: you don't pick your family, District or side of the wall: they're rolled when
	you're born (BirthReveal). Packs that still let you pick (info.creatorPicks) get a "More"
	button that opens the long creator.
]]

local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local Motion = require(script.Parent.Motion)
local Format = require(script.Parent.Format)
local Talent = require(script.Parent.Talent)
local AvatarView = require(script.Parent.AvatarView)
local Emblem = require(script.Parent.Emblem)
local Lobby = require(script.Parent.Lobby)
local HunterUi = require(script.Parent.HunterUi)
local Tip = require(script.Parent.Tip)
local RigView = require(script.Parent.RigView)
local BirthSteps = require(script.Parent.BirthSteps)
local Alerts = require(script.Parent.Alerts)
local ClassGlance = require(script.Parent.ClassGlance)
local BirthNotes = require(script.Parent.BirthNotes)
local LookPics = require(script.Parent.LookPics) :: any -- (a picture for every option of the look)

local Avatar = AvatarView.Avatar

local C = Theme.colors
local F = Theme.fonts
local new = Kit.new

local QuickStart = {}

local function screenGuiOf(inst: Instance): ScreenGui?
	local p = inst.Parent
	while p and not p:IsA("ScreenGui") do
		p = p.Parent
	end
	return p :: any
end

-- the tabs: premade looks, the cosmetic categories, and the sins
local TABS = {
	{ id = "looks", name = "Looks" },
	{ id = "body", name = "Body", categories = { "body" } }, -- (v0.17)
	{ id = "skin", name = "Skin", categories = { "skin" } },
	{ id = "hair", name = "Hair", categories = { "hair", "hairColor" } },
	{ id = "face", name = "Face", categories = { "eyes", "mark" } },
	{ id = "outfit", name = "Clothes", categories = { "outfit" }, wholeOutfits = true },
	{ id = "weapon", name = "Weapon", categories = { "weapon" } }, -- only in packs that still pick one
	{ id = "extras", name = "Extras", categories = { "accessory", "frame" } },
	{ id = "when", name = "When" },
	{ id = "sins", name = "Sins" },
}
-- the Hunter style's steps: one thing each, numbered across the top
-- (r6: the R6 look's fields, Hunter/Looks, when the stage is the R6 rig; categories: the old
-- figure's, otherwise; r6Also: the old look's categories that still show, after the R6 fields)
-- (where, family, talent: UI/BirthSteps, a pack with countries; the others hide them)
local HUNTER_TABS = {
	{ id = "where", name = "Where", birth = true },
	{ id = "family", name = "Family", birth = true },
	{ id = "body", name = "Look", categories = { "body", "skin", "hair", "hairColor", "eyes", "mark" }, r6 = { "skin", "figure", "build", "hair", "hairDye", "hairTint", "hairDye2", "readyFace", "eyeShape", "eyes", "eyes2", "face", "mouth", "brows", "beard" } },
	{ id = "clothes", name = "Clothes", categories = { "top", "topColor", "bottoms", "bottomsColor", "shoes", "shoesColor" }, r6 = { "top", "topColor", "bottom", "bottomColor", "shoes" } },
	{ id = "extras", name = "Gear", categories = { "weapon", "accessory", "frame" }, r6 = { "headwear", "extra", "gloves", "back", "marks" }, r6Also = { "frame" } },
	{ id = "when", name = "When" },
	{ id = "sins", name = "Class" },
	{ id = "talent", name = "Talent", birth = true },
}
-- (a step this narrow or less: the step bar scrolls sideways instead, a phone's eight steps)
local STEP_MIN = 70
local AMBER = Theme.tint.gold
local function tabList()
	return if Theme.isHunter() then HUNTER_TABS else TABS
end
-- what a new look wears before anything is picked (the first of each otherwise)
local FIRST_PIECES = { top = "tee", topColor = "charcoal", bottoms = "trousers", bottomsColor = "black", shoes = "sneakers", shoesColor = "white" }
-- categories shown as round color swatches
local SWATCH = { skin = true, hairColor = true, eyes = true, frame = true, topColor = true, bottomsColor = true, shoesColor = true }
-- (the R6 look) the lists shown as round colour swatches, and the tops by kind
local R6_SWATCH = { SKIN = true, PALETTE = true, EYES = true, EYES2 = true, HAIR_DYES = true }
local TOP_GROUPS = { "Everyday", "Coats", "Uniforms", "Robes", "Combat", "Traditional" }

local HEADER_H = 52
local FOOTER_H = 74
local WIDE_AT = 640

local function modeOf(ctx, id: string?)
	for _, m in (ctx.info and ctx.info.modes) or {} do
		if m.id == id then
			return m
		end
	end
	return nil
end

local function clear(frame: Instance)
	for _, child in frame:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

local TILES_AT_ONCE, TILES_A_FRAME = 64, 24 -- (the creator's long lists: the first page, then the rest)
local AFTER_R6 = 10000 -- (the place in the list of what comes after them)

-- a tile that pops in a moment after it's made (a little stagger looks alive)
local function popIn(inst: GuiObject, index: number)
	local scale = new("UIScale", { Scale = 0.82, Parent = inst })
	task.delay(math.min(index, 24) * 0.012, function()
		if scale.Parent then
			Kit.tween(scale, 0.18, { Scale = 1 }, Enum.EasingStyle.Back)
		end
	end)
	return scale
end

local function pulse(scale: UIScale?)
	if scale then
		scale.Scale = 0.9
		Kit.tween(scale, 0.22, { Scale = 1 }, Enum.EasingStyle.Back)
	end
end

function QuickStart.new(ctx, parent: Instance)
	local frame = new("Frame", {
		Name = "QuickStart",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromScale(1, 1),
		Visible = false,
		Parent = parent,
	})
	-- the side panels are hidden in the creator, so on a wide screen it spreads out
	local function widen()
		local gui = screenGuiOf(frame)
		local colW = (parent :: any).AbsoluteSize.X
		if gui and colW > 0 then
			local factor = math.clamp((gui.AbsoluteSize.X - 48) / colW, 1, 1.75)
			frame.Size = UDim2.new(factor, 0, 1, 0)
		end
	end
	task.defer(function()
		local gui = screenGuiOf(frame)
		if gui then
			gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(widen)
		end
		-- (the column it stands in may get its size a frame after the screen does)
		if parent:IsA("GuiObject") then
			parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(widen)
		end
		widen()
	end)
	local panel: any = Kit.panel({ Size = UDim2.fromScale(1, 1), AutomaticSize = Enum.AutomaticSize.None, ClipsDescendants = true, Parent = frame })

	local function sfx(name: string)
		if ctx.sfx then
			ctx.sfx(name)
		elseif ctx.sound then
			ctx.sound(name)
		end
	end

	-- ── the frame of the screen: header, body, footer ───────────────────────
	local header = new("Frame", { Name = "Header", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, HEADER_H), Parent = panel }, { Kit.padding(10, 14, 0, 14) })
	local body = new("Frame", {
		Name = "Body",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, HEADER_H),
		Size = UDim2.new(1, 0, 1, -HEADER_H - FOOTER_H),
		Parent = panel,
	}, { Kit.padding(0, 14, 6, 14) })
	local footer = new("Frame", {
		Name = "Footer",
		BackgroundColor3 = C.panel,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, 0),
		Size = UDim2.new(1, 0, 0, FOOTER_H),
		Parent = panel,
	}, { Kit.padding(12, 14, 14, 14) })
	new("Frame", { BackgroundColor3 = C.stroke, BorderSizePixel = 0, Size = UDim2.new(1, 28, 0, 1), Position = UDim2.fromOffset(-14, -12), Parent = footer })

	-- the stage (left / top) and the tabbed chooser (right / below)
	local stage = new("Frame", { Name = "Stage", BackgroundColor3 = C.panelLo, BorderSizePixel = 0, ClipsDescendants = true, Parent = body }, { Kit.corner(3) })
	Kit.stroke(C.stroke, 1, 0.2).Parent = stage
	local chooser = new("Frame", { Name = "Chooser", BackgroundTransparency = 1, Parent = body })
	local tabsBar = new("ScrollingFrame", {
		Name = "Tabs",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, if Theme.isHunter() then 50 else 38),
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = if Theme.isHunter() then Enum.AutomaticSize.None else Enum.AutomaticSize.X,
		ScrollingDirection = Enum.ScrollingDirection.X,
		ScrollBarThickness = 0,
		Parent = chooser,
	}, { Kit.list(4, Enum.FillDirection.Horizontal, nil, Enum.VerticalAlignment.Center) })
	local options = new("ScrollingFrame", {
		Name = "Options",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, if Theme.isHunter() then 58 else 44),
		Size = UDim2.new(1, 0, 1, if Theme.isHunter() then -58 else -44),
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 4,
		ScrollBarImageColor3 = C.stroke,
		Parent = chooser,
	}, { Kit.padding(2, 4, 12, 2), Kit.list(10) })
	Kit.foot(options)

	local modeId = nil
	local typed = ""
	local eraPick: string? = nil -- nil: it's rolled at birth
	local look = nil
	-- (the R6 look: the one you walk the city in; touched once you've picked something)
	local r6look: any = nil
	local r6Touched = false
	local r6Asked = false
	-- (what the player owns for their character: Hunter/Unlocks; r6Get's, else the meta's copy)
	local r6Owned: any = nil
	local function ownedMap(): any
		if r6Owned then
			return r6Owned
		end
		local m = ctx.state and ctx.state.meta
		return (m and m.cosmetics) or {}
	end
	local function unlocksMod(): any
		local m = RigView.modules()
		return m and m.Unlocks
	end
	local tab = "looks"
	local talentCard = nil
	local figure = nil
	local figureScale = nil
	local talentChip = nil
	local bornBtn = nil
	local tabButtons = {}
	local wide = false
	local fillOptions -- forward
	local showFigureLater -- forward
	local fillRows -- forward
	local fillTurn = 0 -- (a list still being laid out stops when another is asked for)
	local paintBorn -- forward: the footer and the step bar say what's left
	local openStep -- forward
	local stepScroll = false -- (the step bar scrolls sideways: too narrow for every step)
	local stepHint: any = nil
	-- (BitLeveling) the WHERE, FAMILY and TALENT steps
	local birth = BirthSteps.new(ctx, {
		sfx = sfx,
		changed = function()
			if paintBorn then
				paintBorn()
			end
		end,
		refill = function(id: string)
			if tab == id and frame.Visible then
				fillOptions()
			end
		end,
		goTo = function(id: string)
			if openStep then
				openStep(id)
			end
		end,
	})

	local function meta()
		return ctx.state.meta or {}
	end
	local function pack()
		return ctx.info and ctx.info.avatar
	end
	local function cosmetics()
		local p = pack()
		return p and p.cosmetics
	end
	local function recordSet()
		local set = {}
		for _, r in meta().records or {} do
			if r.unlocked then
				set[r.id] = true
			end
		end
		return set
	end
	local function usable(category: string, option): boolean
		return Avatar.usable(category, option, meta().cosmetics, recordSet())
	end
	local function recordName(id: string): string
		for _, r in meta().records or {} do
			if r.id == id then
				return r.name
			end
		end
		return id
	end
	local function ensureLook()
		local p = pack()
		if not look and p then
			look = Avatar.sanitize(p, meta().lastLook or {}, usable)
			local cos = p.cosmetics
			if Theme.isHunter() and cos and cos.top and not look.top then
				for category, id in FIRST_PIECES do
					local cat = cos[category]
					if cat and cat.options and cat.options[1] then
						look[category] = if Avatar.option(p, category, id) then id else cat.options[1].id
					end
				end
			end
		end
	end
	-- (the R6 look) a basic outfit on a fresh face: RANDOM, and a player with no look yet
	local dealtAhead: any = nil -- (the face dealt while you were at the title: its clothes are made already)
	local warmed = false
	local function dealR6(): any
		local m = RigView.modules()
		local Looks = m.Looks
		local r = Looks.random(function(a: number, b: number): number
			return math.random(a, b)
		end, { civilian = true })
		local Wardrobe = m.Wardrobe
		if Wardrobe and Wardrobe.basicFor then
			local okB, b = pcall(Wardrobe.basicFor, "civilian", math.random(1, 1000000))
			if okB and b then
				r = Wardrobe.applyBasic(r, b)
			end
		end
		r.gear = "none"
		local U = m.Unlocks
		if U then
			-- (a new player owns the starter set: RANDOM deals from what's owned)
			r = U.restrict(r, ownedMap())
		end
		return Looks.clean(r)
	end
	local function ensureR6()
		if r6look or not RigView.on() then
			return
		end
		local Looks = RigView.modules().Looks
		local life = ctx.state.life
		local have = life and life.appearance and life.appearance.r6
		-- (known already: the title asked for it. Else a new face is dealt, and yours takes over)
		local saved = ctx.state.r6Saved
		if saved and type(saved.owned) == "table" then
			r6Owned = saved.owned
		end
		if type(have) ~= "table" and saved and type(saved.look) == "table" then
			have = saved.look
		end
		r6look = if type(have) == "table" then Looks.clean(have) else dealtAhead or dealR6()
		dealtAhead = nil
		-- (the look the server keeps for you: the one you walk in now)
		if not r6Asked and ctx.actions.r6Get then
			r6Asked = true
			task.spawn(function()
				local res = ctx.actions.r6Get()
				if not res then
					r6Asked = false -- (asked again the next time)
				end
				if res and type(res.owned) == "table" then
					r6Owned = res.owned
				end
				if res and type(res.look) == "table" and not r6Touched and type(have) ~= "table" then
					r6look = Looks.clean(res.look)
					if frame.Visible then
						showFigureLater()
						if tab == "body" or tab == "clothes" or tab == "extras" then
							fillOptions()
						end
					end
				end
			end)
		end
	end
	local function showFigure(bump: boolean?)
		if figure and r6look and RigView.on() then
			figure:set({ r6 = r6look, age = 24, rank = 0, form = "human" })
			if bump then
				pulse(figureScale)
			end
			return
		end
		if figure and look then
			local mode = modeOf(ctx, modeId)
			figure:set({ look = look, age = 24, form = (mode and mode.form) or "human", sanity = 10 })
			if bump then
				pulse(figureScale)
			end
		end
	end
	function showFigureLater()
		showFigure(false)
	end
	local function glowName(): string
		return (ctx.info and ctx.info.meta and ctx.info.meta.glowName) or "Light"
	end
	-- a locked piece: unlock it with Light, earn its Record, or find it in the store
	local function tryLocked(category: string, option, after)
		if option.record then
			ctx.toast("Earn the " .. recordName(option.record) .. " record to unlock " .. option.name .. ".")
		elseif option.store then
			ctx.toast(option.name .. " is in the Store.")
		elseif (meta().glow or 0) >= (option.glow or 0) then
			ctx.prompt({
				title = "Unlock " .. option.name .. "?",
				text = string.format("Spend %d %s. It stays unlocked for every life.", option.glow or 0, glowName()),
				buttons = {
					{ label = "Not now", style = "ghost" },
					{ label = "Unlock", style = "primary", onClick = function()
						ctx.actions.unlockCosmetic(category, option.id, function()
							look[category] = option.id
							if after then
								after()
							end
						end)
					end },
				},
			})
		else
			ctx.toast(string.format("%s needs %d %s.", option.name, option.glow or 0, glowName()))
		end
	end

	local function randomLook()
		local cos = cosmetics()
		ensureLook()
		if RigView.on() then
			-- (one basic outfit on a new face: never a whole set picked for you)
			r6look = dealR6()
			r6Touched = true
		end
		for _, category in (cos and cos.order) or {} do
			local choices = {}
			for _, option in cos[category].options do
				if usable(category, option) and not (category == "weapon" and ctx.info and ctx.info.creatorWeapons == false) then
					table.insert(choices, option.id)
				end
			end
			if #choices > 0 then
				look[category] = choices[math.random(1, #choices)]
			end
		end
	end

	-- ── the stage ───────────────────────────────────────────────────────────
	local function buildStage()
		clear(stage)
		local mode = modeOf(ctx, modeId)
		local glowColor = if Theme.flags.graphite then C.accent elseif mode and mode.color then Theme.rgb(mode.color) else C.accent
		-- a pool of light under the figure, and a soft beam from above
		new("Frame", {
			BackgroundColor3 = glowColor,
			BackgroundTransparency = 0.8,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale(0.5, 1),
			Size = UDim2.new(1, 0, 0.6, 0),
			Parent = stage,
		}, {
			new("UIGradient", { Rotation = 270, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) }) }),
		})
		-- (the beam in seven widths, one over the other: one alone has two hard edges)
		for i = 1, 7 do
			new("Frame", {
				Name = "Beam",
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.988,
				BorderSizePixel = 0,
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.fromScale(0.5, 0),
				Size = UDim2.fromScale(0.16 + i * 0.09, 1),
				Parent = stage,
			}, {
				new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.8, 1), NumberSequenceKeypoint.new(1, 1) }) }),
			})
		end
		local holder = new("Frame", { Name = "Figure", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, -44), Parent = stage })
		figureScale = new("UIScale", { Parent = holder })
		figure = AvatarView.new(ctx, { size = UDim2.fromScale(1, 1), framing = "full", spin = true, chart = true, background = C.panelLo })
		figure.frame.BackgroundTransparency = 1
		figure.frame.Parent = holder
		showFigure()
		Kit.button({
			name = "RandomLook",
			text = "Random",
			style = "ghost",
			size = UDim2.fromOffset(84, 28),
			position = UDim2.new(1, -8, 0, 8),
			anchor = Vector2.new(1, 0),
			textSize = 12,
			onClick = function()
				randomLook()
				sfx("reroll")
				showFigure(true)
				if tab ~= "looks" and tab ~= "sins" then
					fillOptions()
				end
			end,
		}).Parent = stage
		-- the name, written on the stage (BitLeveling: RANDOM NAME beside it deals one from the
		-- country you picked)
		local dice = birth.on()
		local box: any = new("TextBox", {
			Name = "FirstName",
			BackgroundColor3 = C.panel,
			BackgroundTransparency = 0.15,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 8, 1, -8),
			Size = UDim2.new(1, if dice then -132 else -16, 0, 34),
			Text = typed,
			PlaceholderText = if dice then "Your first name" else "Name (blank for a random one)",
			PlaceholderColor3 = C.faint,
			ClearTextOnFocus = false,
			FontFace = F.display,
			TextSize = 17,
			TextColor3 = C.text,
			Parent = stage,
		}, { Kit.corner(3), Kit.padding(0, 10, 0, 10), Kit.stroke(C.stroke, 1, 0.3) })
		box:GetPropertyChangedSignal("Text"):Connect(function()
			if #box.Text > 20 then
				box.Text = string.sub(box.Text, 1, 20)
			end
			typed = box.Text
		end)
		if dice then
			Kit.button({
				name = "RandomName",
				text = "Random name",
				style = "secondary",
				size = UDim2.new(0, 112, 0, 34),
				position = UDim2.new(1, -8, 1, -8),
				anchor = Vector2.new(1, 1),
				textSize = 12,
				onClick = function()
					local n = birth.randomFirst()
					if n then
						typed = n
						box.Text = n
						sfx("reroll")
					end
				end,
			}).Parent = stage
		end
	end

	-- ── the tabs ────────────────────────────────────────────────────────────
	local function visibleTabs()
		local list = {}
		local cos = cosmetics()
		for _, t in tabList() do
			local show = false
			if t.birth then
				show = birth.shown(t.id)
			elseif t.id == "looks" then
				show = cos ~= nil and cos.identities ~= nil and #cos.identities > 0 and not Theme.isHunter()
			elseif t.wholeOutfits and Theme.isHunter() then
				show = false -- (BitLeveling: no whole outfits in one tap)
			elseif t.id == "sins" then
				show = (ctx.info and ctx.info.affinities and #ctx.info.affinities > 0) or ctx.state.talent ~= nil
			elseif t.id == "when" then
				-- the age you're born into, unless the mode fixes it (or a lobby's host has)
				local mode = modeOf(ctx, modeId)
				show = ctx.info ~= nil and ctx.info.eras ~= nil and #ctx.info.eras > 1 and not (mode and mode.era) and not ctx.state.together
			elseif t.id == "weapon" and ctx.info and ctx.info.creatorWeapons == false then
				show = false -- weapons are found, bought or issued in a life
			elseif t.r6 and RigView.on() then
				show = true
			else
				for _, category in t.categories or {} do
					if cos and cos[category] then
						show = true
					end
				end
			end
			if show then
				table.insert(list, t)
			end
		end
		return list
	end

	local function paintTabs()
		for id, b in tabButtons do
			local on = id == tab
			b.button.TextColor3 = if on then C.text else C.faint
			if b.word then
				-- (a spin step that's done shows a tick; one still to do, an amber dot)
				local done = birth.done(id)
				b.word.TextColor3 = if on then C.text else C.sub
				b.num.Text = if done == true then "" else tostring(b.index or "")
				b.tick.Visible = done == true
				b.num.BackgroundColor3 = if on then C.accent elseif done == true then C.good:Lerp(C.panelLo, 0.55) else C.panelLo
				b.num.TextColor3 = if on then C.onAccent elseif done == true then C.good else C.sub
				if b.dot then
					b.dot.Visible = done == false
				end
			end
			Kit.tween(b.bar, 0.2, { Size = UDim2.new(if on then 1 else 0, 0, 0, 3) }, Enum.EasingStyle.Quart)
		end
		-- (a step bar that scrolls: the step you're on in view)
		local cur = tabButtons[tab]
		if stepScroll and cur then
			Kit.showInRow(tabsBar, cur.button)
		end
	end

	local function buildTabs()
		clear(tabsBar)
		tabButtons = {}
		local steps = visibleTabs()
		local hunter = Theme.isHunter()
		-- (the Hunter style's steps share the row; too many for it, as on a phone with all
		-- eight, and the row scrolls sideways, each step at a width its word fits)
		local rowW = panel.AbsoluteSize.X - 28
		local chooserW = if wide then rowW * 0.58 - 10 else rowW
		stepScroll = hunter and #steps > 0 and chooserW > 1 and chooserW / #steps < STEP_MIN
		if hunter then
			tabsBar.CanvasSize = if stepScroll then UDim2.fromOffset(#steps * STEP_MIN + (#steps - 1) * 4, 0) else UDim2.new(0, 0, 0, 0)
			tabsBar.CanvasPosition = Vector2.new(0, 0)
			if stepScroll and not stepHint then
				stepHint = Kit.rowHint(tabsBar, C.panel)
			end
		end
		for i, t in steps do
			local b = new("TextButton", {
				Name = "Tab_" .. t.id,
				AutoButtonColor = false,
				BackgroundTransparency = 1,
				Size = UDim2.new(0, 0, 1, 0),
				AutomaticSize = Enum.AutomaticSize.X,
				Text = string.upper(if t.id == "sins" and ctx.info and ctx.info.affinityPick == false then "Talent" elseif t.id == "sins" and ctx.info and ctx.info.affinityTab then ctx.info.affinityTab else t.name),
				FontFace = F.display,
				TextSize = if Theme.isHunter() then 12 else 14,
				TextColor3 = C.faint,
				LayoutOrder = i,
				Parent = tabsBar,
			}, { Kit.padding(0, if Theme.isHunter() then 8 else 10, 0, if Theme.isHunter() then 8 else 10) })
			local bar = new("Frame", {
				Name = "Underline",
				BackgroundColor3 = if t.id == "sins" and not Theme.isHunter() then C.crimsonHi else C.accentHi,
				BorderSizePixel = 0,
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 1, 0),
				Size = UDim2.new(0, 0, 0, 3),
				Parent = b,
			})
			tabButtons[t.id] = { button = b, bar = bar, index = i }
			if hunter then
				-- (a step: its number on a dot, the word under it; the steps share the row)
				local word = b.Text
				b.Text = ""
				b.AutomaticSize = Enum.AutomaticSize.None
				b.Size = if stepScroll then UDim2.new(0, STEP_MIN, 1, 0) else UDim2.new(1 / #steps, -4, 1, 0)
				local pad = b:FindFirstChildOfClass("UIPadding")
				if pad then
					pad:Destroy()
				end
				local num = new("TextLabel", {
					Name = "Step",
					AnchorPoint = Vector2.new(0.5, 0),
					Position = UDim2.new(0.5, 0, 0, 2),
					Size = UDim2.fromOffset(22, 22),
					Text = tostring(i),
					FontFace = F.display,
					TextSize = 13,
					Parent = b,
				}, { Kit.round() })
				local label = new("TextLabel", {
					Name = "Word",
					BackgroundTransparency = 1,
					Position = UDim2.new(0, 0, 0, 26),
					Size = UDim2.new(1, 0, 0, 16),
					Text = word,
					FontFace = F.display,
					TextSize = 13,
					Parent = b,
				})
				-- (done: a tick, in white on the step you're on as well)
				local tick = Emblem.make("misc.check", 14, C.onAccent)
				tick.Name, tick.AnchorPoint, tick.Position, tick.Visible = "Tick", Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), false
				tick.Parent = num
				tabButtons[t.id].num, tabButtons[t.id].tick = num, tick
				tabButtons[t.id].word = label
				if t.id == "family" or t.id == "talent" then
					-- (a spin still to do: an amber dot on its number)
					tabButtons[t.id].dot = new("Frame", {
						Name = "ToDo",
						BackgroundColor3 = AMBER,
						BorderSizePixel = 0,
						Position = UDim2.new(0.5, 7, 0, 0),
						Size = UDim2.fromOffset(9, 9),
						Visible = false,
						ZIndex = 3,
						Parent = b,
					}, { Kit.round() })
				end
			end
			Motion.attach(b, { press = 0.94 })
			b.Activated:Connect(function()
				if tab ~= t.id then
					tab = t.id
					sfx("tab")
					paintTabs()
					fillOptions()
				end
			end)
		end
		paintTabs()
	end

	-- ── what's in each tab ──────────────────────────────────────────────────
	local function heading(text: string, order: number)
		Kit.caps({ Text = text, FontFace = F.displayMed, TextSize = 12, TextColor3 = C.sub, LayoutOrder = order, Parent = options })
	end

	local function grid(order: number, cell: UDim2)
		return new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order, Parent = options }, {
			new("UIGridLayout", { CellSize = cell, CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
		})
	end

	local function fillLooks()
		local cos = cosmetics()
		if not (cos and cos.identities) then
			return
		end
		local g = grid(1, UDim2.fromOffset(if wide then 104 else 96, if wide then 132 else 124))
		for i, ident in cos.identities do
			local card = new("TextButton", {
				Name = "Identity_" .. ident.id,
				AutoButtonColor = false,
				BackgroundColor3 = C.panelLo,
				BorderSizePixel = 0,
				Text = "",
				LayoutOrder = i,
				Parent = g,
			}, { Kit.corner(3) })
			Kit.stroke(C.stroke, 1, 0.3).Parent = card
			local scale = popIn(card, i)
			-- the card shows the whole look; picking it gives you the pieces you have
			local identLook = table.clone(look or {})
			local fullLook = table.clone(look or {})
			local lockedParts = {}
			for category, id in ident.look do
				local option = Avatar.option(pack(), category, id)
				if option then
					fullLook[category] = id
				end
				if option and usable(category, option) then
					identLook[category] = id
				elseif option then
					table.insert(lockedParts, option.name)
				end
			end
			local portrait = AvatarView.new(ctx, { size = UDim2.new(1, -8, 1, -34), position = UDim2.fromOffset(4, 4), framing = "portrait", background = C.panel })
			portrait.frame.Parent = card
			portrait:set({ look = fullLook, age = 24, form = "human", sanity = 10 })
			if #lockedParts > 0 then
				local badge = Emblem.make("misc.lock", 16, C.accentHi)
				badge.AnchorPoint = Vector2.new(1, 0)
				badge.Position = UDim2.new(1, -6, 0, 6)
				badge.ZIndex = 4
				badge.Parent = card
				Kit.raise(badge, 4)
			end
			new("TextLabel", {
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.new(0, 4, 1, -4),
				Size = UDim2.new(1, -8, 0, 26),
				Text = Format.escape(string.upper(ident.name)),
				TextWrapped = true,
				FontFace = F.displayMed,
				TextSize = 12,
				TextColor3 = C.text,
				Parent = card,
			})
			card.Activated:Connect(function()
				look = identLook
				sfx("click")
				pulse(scale)
				if #lockedParts > 0 then
					ctx.toast("Not unlocked yet: " .. table.concat(lockedParts, ", ") .. ". Find them in the tabs (Light, Records or the Store).")
				end
				showFigure(true)
			end)
		end
	end

	local function fillCategories(def, startOrder: number?)
		local cos = cosmetics()
		if not cos then
			return
		end
		local order = startOrder or 0
		for _, category in def.categories or {} do
			local cat = cos[category]
			if category == "weapon" and ctx.info and ctx.info.creatorWeapons == false then
				cat = nil -- weapons are found, bought or issued in a life
			end
			if cat then
				order += 1
				heading(cat.name or category, order)
				order += 1
				local swatch = SWATCH[category] == true and cat.options[1] ~= nil and cat.options[1].color ~= nil
				local big = Theme.isHunter()
				local cell = if swatch then (if big then UDim2.fromOffset(44, 44) else UDim2.fromOffset(40, 40)) else UDim2.new(if wide then 1 / 3 else 0.5, -6, 0, 44)
				local g = grid(order, cell)
				for i, option in cat.options do
					if option.uniform then
						continue -- issued by an organisation when you join it
					end
					local ok = usable(category, option)
					local on = look[category] == option.id
					local lockText = if ok then nil elseif option.record then "RECORD" elseif option.store then "STORE" else string.format("%d %s", option.glow or 0, string.upper(glowName()))
					local btn
					if swatch then
						btn = new("TextButton", {
							Name = "LookOption",
							AutoButtonColor = false,
							BackgroundColor3 = Theme.rgb(option.color),
							BorderSizePixel = 0,
							Text = if ok then "" else "LOCK",
							FontFace = F.display,
							TextSize = 12,
							TextColor3 = C.text,
							TextStrokeTransparency = 0.3,
							LayoutOrder = i,
							Parent = g,
						}, { Kit.round() })
					else
						btn = new("TextButton", {
							Name = "LookOption",
							AutoButtonColor = false,
							BackgroundColor3 = if on then C.panelHi else C.panelLo,
							BorderSizePixel = 0,
							Text = Format.escape(string.upper(option.name)) .. (if lockText then "\n" .. Format.color(lockText, C.faint) else ""),
							RichText = true,
							TextWrapped = true,
							FontFace = F.displayMed,
							TextSize = if big then 14 elseif lockText then 12 else 12,
							TextColor3 = if ok then C.text else C.sub,
							LayoutOrder = i,
							Parent = g,
						}, { Kit.corner(3), Kit.padding(0, 8, 0, 8) })
						if option.color and not swatch then
							new("Frame", { BackgroundColor3 = Theme.rgb(option.color), BorderSizePixel = 0, Size = UDim2.new(0, 3, 1, 0), Position = UDim2.fromOffset(-8, 0), Parent = btn })
						end
					end
					local st = Kit.stroke(if on then C.accentHi else C.stroke, if on then 2 else 1, if on then 0 else 0.35)
					st.Parent = btn
					local scale = popIn(btn, i)
					btn.Activated:Connect(function()
						if ok then
							look[category] = option.id
							sfx("click")
							pulse(scale)
							showFigure(true)
							fillOptions()
						else
							tryLocked(category, option, fillOptions)
						end
					end)
				end
			end
		end
	end

	-- ── (the R6 look) the CHARACTER creator's lists, a piece at a time ──────────
	-- Picking repaints the row in place (the list stays where you scrolled it).
	-- (the Look step is three hundred tiles, each several pieces: all in one frame it stood still for a good
	-- part of a second. What's on the screen is there at once, the rest follows a few dozen a frame)
	local function fillR6(def): number
		local mine = fillTurn
		local laid = 0
		local broke: any = nil
		local later = false
		task.spawn(function()
			local ok, err = pcall(fillRows, def, function(): boolean
				laid += 1
				if laid >= TILES_AT_ONCE and (laid - TILES_AT_ONCE) % TILES_A_FRAME == 0 then
					later = true
					task.wait()
				end
				return mine == fillTurn and frame.Visible
			end)
			if not ok then
				broke = err
				if later then
					warn("[BitLeveling] the creator's list stopped short: " .. tostring(err))
				end
			end
		end)
		if broke then
			error(broke, 0)
		end
		return AFTER_R6
	end
	function fillRows(def, tile: () -> boolean)
		local Looks = RigView.modules().Looks
		local order = 0
		local rows: { () -> () } = {} -- (every row's marks: a ready face changes several)
		for _, field in def.r6 do
			local listName = Looks.listOf(field)
			local list = listName and Looks[listName]
			if not list then
				continue
			end
			local label = Looks.LABELS[field] or field
			local cur = Looks.chosen(r6look, field)
			order += 1
			local head = Kit.caps({
				Name = "Field_" .. field,
				Text = label .. (if cur then "  ·  " .. cur.name else ""),
				FontFace = F.displayMed,
				TextSize = 12,
				TextColor3 = C.sub,
				TextTruncate = Enum.TextTruncate.AtEnd,
				LayoutOrder = order,
				Parent = options,
			})
			local swatch = R6_SWATCH[listName] == true
			local buttons: { [any]: any } = {}
			local function paint()
				for id, b in buttons do
					local on = Looks.wearing(r6look, field, id)
					b.stroke.Color = if on then (if swatch then Color3.new(1, 1, 1) else C.accentHi) else C.stroke
					b.stroke.Thickness = if on then (if swatch then 3 else 2) else 1
					b.stroke.Transparency = if on then 0 else 0.35
					if not swatch then
						b.button.BackgroundColor3 = if on then C.panelHi else C.panelLo
					end
				end
				local now = Looks.chosen(r6look, field)
				head.Text = string.upper(label .. (if now then "  ·  " .. now.name else ""))
			end
			table.insert(rows, paint)
			local U = unlocksMod()
			local function choose(o: any, scale: UIScale?)
				for k, v in Looks.with(r6look, field, o.id) do
					r6look[k] = v
				end
				r6Touched = true
				sfx("click")
				pulse(scale)
				for _, again in rows do
					again()
				end
				LookPics.changed()
				showFigure(true)
				-- a locked piece: it's tried on; how to get it, or BUY it now
				if U and not U.owns(ownedMap(), field, o.id) then
					local rule = U.rule(field, o.id)
					if rule.mana and ctx.prompt and ctx.actions.r6Unlock then
						ctx.prompt({
							title = "Unlock " .. o.name .. "?",
							text = string.format("Spend %d Mana (you have %d). It stays yours in every life. Or: %s.", rule.mana, tonumber(meta().glow) or 0, U.why(rule)),
							buttons = {
								{ label = "Just try it on", style = "ghost" },
								{ label = "Unlock", style = "primary", onClick = function()
									local res = ctx.actions.r6Unlock({ field = field, id = o.id, pay = "mana" })
									if res and res.ok then
										r6Owned = if type(res.owned) == "table" then res.owned else r6Owned
										ctx.toast(o.name .. " is yours now.")
										fillOptions()
									else
										ctx.toast((res and res.error) or "Couldn't unlock it.")
									end
								end },
							},
						})
					else
						ctx.toast("Locked: " .. U.why(rule) .. ". It comes off when you're born.")
					end
				end
			end
			local function addTo(g: Instance, i: number, o: any)
				local b
				if swatch then
					b = new("TextButton", {
						Name = "LookOption",
						AutoButtonColor = false,
						BackgroundColor3 = if o.color then Theme.rgb(o.color) else C.panelHi,
						BorderSizePixel = 0,
						Text = if o.color then "" else "–",
						FontFace = F.display,
						TextSize = 17,
						TextColor3 = C.text,
						LayoutOrder = i,
						Parent = g,
					}, { Kit.round() })
				else
					b = new("TextButton", {
						Name = "LookOption",
						AutoButtonColor = false,
						BackgroundColor3 = C.panelLo,
						BorderSizePixel = 0,
						Text = string.upper(o.name), -- (plain text: no rich-text escapes)
						TextWrapped = true,
						FontFace = F.displayMed,
						TextSize = 13,
						TextColor3 = C.text,
						LayoutOrder = i,
						Parent = g,
					}, { Kit.corner(3), Kit.padding(0, 8, 0, 8) })
				end
				local pictured = not swatch and LookPics.has(field)
				if pictured then
					-- (the thing itself, its name under it)
					b.Text = ""
					local pad = b:FindFirstChildOfClass("UIPadding")
					if pad then
						pad:Destroy()
					end
				end
				b:SetAttribute("Field", field)
				b:SetAttribute("Option", tostring(o.id))
				local shut = U ~= nil and not U.owns(ownedMap(), field, o.id)
				b:SetAttribute("Locked", shut)
				if pictured then
					LookPics.tile(b, field, o.id, function()
						return r6look
					end, { name = o.name, why = if shut then U.short(U.rule(field, o.id)) else nil })
				elseif shut and not swatch then
					-- (locked: the name to the top, a lock, and how to get it under it)
					b.TextYAlignment = Enum.TextYAlignment.Top
					b.TextColor3 = C.sub
					new("TextLabel", {
						Name = "Why",
						AnchorPoint = Vector2.new(0, 1),
						Position = UDim2.new(0, 0, 1, -3),
						Size = UDim2.new(1, 0, 0, 12),
						BackgroundTransparency = 1,
						Text = U.short(U.rule(field, o.id)),
						TextTruncate = Enum.TextTruncate.AtEnd,
						FontFace = F.ui,
						TextSize = 12,
						TextColor3 = Theme.rankTrim,
						Parent = b,
					})
					local lockIcon = new("Frame", { Name = "Lock", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 4, 0, 4), Size = UDim2.fromOffset(8, 7), BackgroundColor3 = Theme.rankTrim, BorderSizePixel = 0, Parent = b }, { Kit.corner(3) })
					local _ = lockIcon
				end
				local st = Kit.stroke(C.stroke, 1, 0.35)
				st.Parent = b
				local scale = popIn(b, i)
				buttons[o.id] = { button = b, stroke = st }
				b.Activated:Connect(function()
					choose(o, scale)
				end)
			end
			if swatch then
				order += 1
				local g = grid(order, UDim2.fromOffset(44, 44))
				for i, o in list do
					addTo(g, i, o)
					if not tile() then
						return
					end
				end
			else
				-- (the tops by kind; the haircuts the kit sculpted first)
				local groups: { any } = { { items = list } }
				if field == "top" then
					groups = {}
					for _, gname in TOP_GROUPS do
						local items = {}
						for _, o in list do
							if o.group == gname then
								table.insert(items, o)
							end
						end
						if #items > 0 then
							table.insert(groups, { name = gname, items = items })
						end
					end
				elseif field == "hair" then
					local sculpted, others = {}, {}
					for _, o in list do
						table.insert(if o.group == "Sculpted" then sculpted else others, o)
					end
					groups = {}
					if #sculpted > 0 then
						table.insert(groups, { name = "Sculpted", items = sculpted })
					end
					table.insert(groups, { name = if #sculpted > 0 then "More hair" else nil, items = others })
				end
				local cell = if LookPics.has(field) then UDim2.new(if wide then 1 / 4 else 1 / 3, -6, 0, 122) else UDim2.new(if wide then 1 / 3 else 0.5, -6, 0, 44)
				for _, grp in groups do
					if grp.name then
						order += 1
						Kit.caps({ Text = grp.name, FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.faint, Size = UDim2.new(1, 0, 0, 14), LayoutOrder = order, Parent = options })
					end
					order += 1
					local g = grid(order, cell)
					for i, o in grp.items do
						addTo(g, i, o)
						if not tile() then
							return
						end
					end
				end
			end
			paint()
		end
	end

	-- (BitLeveling) the class picked on the Class step; false: a pick taken back; nil: that step wasn't opened,
	-- and the last pick stands
	local classPick: any = nil

	local function fillSins()
		local affinities = (ctx.info and ctx.info.affinities) or {}
		local st = ctx.state.talent
		local picked = table.clone((st and st.affinities) or {})
		if Theme.isHunter() then
			while #picked > 1 do
				table.remove(picked)
			end
		end
		local order = 0
		if ctx.info and ctx.info.affinityPick == false then
			affinities = {}
			order += 1
			Kit.text({
				Text = if Theme.isHunter()
					then string.format("Your talent and two %s are dealt at birth.", (ctx.info and ctx.info.affinityWord) or "classes")
					else "You don't pick what you're born with. The City deals every child a talent and two sins; you find out what they're worth by living.",
				FontFace = F.serifItalic,
				TextSize = 13,
				TextColor3 = C.sub,
				LayoutOrder = order,
				Parent = options,
			})
		end
		if #affinities > 0 then
			order += 1
			heading(if Theme.isHunter() then "Pick your class" else string.format("Lean toward two %s · their talents %dx as likely", (ctx.info and ctx.info.affinityWord) or "sins", (st and st.affinityWeight) or 3), order)
			order += 1
			-- (Hunter style) the classes as cards: their mark, their role, their main stat, a line
			-- about them
			local hunter = Theme.isHunter()
			if hunter then
				-- (what a pick is worth: this class, for sure)
				Kit.text({
					Name = "PickWords",
					Text = "You wake up as this class on Rank Day, at 12. Pick none and Rank Day decides.",
					FontFace = F.serif,
					TextSize = 13,
					TextColor3 = C.sub,
					LayoutOrder = order,
					Parent = options,
				})
				order += 1
			end
			-- (two by two on a phone too: what the picked one is stands under them, in sight)
			local cell = if hunter then UDim2.new(1 / 2, -4, 0, 70) else UDim2.new(if wide then 1 / 2 else 0.5, -4, 0, 58)
			local g = grid(order, cell)
			-- (under them, once one is picked: what it lives by, its first moves, who it can become)
			local glance: any, glanceAt, shownClass = nil, order + 1, nil
			order += 1
			local cards = {}
			local function paint()
				if hunter and (picked[1] ~= shownClass or not glance) then
					shownClass = picked[1]
					if glance then
						glance:Destroy()
					end
					-- (none picked yet: which ones suit how you like to play)
					glance = ClassGlance.draw(options, shownClass, { order = glanceAt, narrow = not wide, zIndex = 2 }) or BirthNotes.classes(options, { order = glanceAt })
				end
				for id, c in cards do
					local on = table.find(picked, id) ~= nil
					c.stroke.Color = if on then c.color else (if hunter then c.color:Lerp(C.stroke, 0.6) else C.stroke)
					c.stroke.Thickness = if on then 2 else 1
					c.stroke.Transparency = if on then 0 else 0.4
					c.button.BackgroundColor3 = if on then C.panelHi:Lerp(c.color, 0.22) else C.panelLo
					c.check.Visible = on
				end
			end
			for i, a in affinities do
				local color = Theme.rgb(a.color)
				if hunter then
					local b = new("TextButton", {
						Name = "Sin_" .. a.id,
						AutoButtonColor = false,
						BackgroundColor3 = C.panelLo,
						BorderSizePixel = 0,
						Text = "",
						LayoutOrder = i,
						ClipsDescendants = true,
						Parent = g,
					}, { Kit.corner(10) })
					b:SetAttribute("Class", a.id)
					local stroke = Kit.stroke(color, 1, 0.4)
					stroke.Parent = b
					local scale = popIn(b, i)
					-- the class's color washing in from the left
					new("Frame", {
						Name = "Wash",
						BackgroundColor3 = color,
						BackgroundTransparency = 0.55,
						BorderSizePixel = 0,
						Size = UDim2.new(0.6, 0, 1, 0),
					}, { new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) }) }) }).Parent = b
					local big = if wide then 46 else 34
					local at = if wide then 70 else 50
					local badge = HunterUi.classBadge(a.id, big)
					badge.Position = UDim2.new(0, if wide then 12 else 8, 0.5, -big / 2)
					badge.Parent = b
					Kit.raise(badge, 2)
					new("TextLabel", {
						Name = "ClassName",
						BackgroundTransparency = 1,
						Position = UDim2.fromOffset(at, if wide then 12 else 7),
						Size = UDim2.new(1, -at - (if wide then 40 else 4), 0, 22),
						Text = Format.escape(string.upper(a.name)),
						FontFace = F.title,
						TextSize = 17,
						TextColor3 = color:Lerp(Color3.new(1, 1, 1), 0.2),
						TextXAlignment = Enum.TextXAlignment.Left,
						ZIndex = 2,
						Parent = b,
					})
					local sdef = a.stat and ctx.info.stats and ctx.info.stats.defs[a.stat]
					-- (the role in a few words; the stat and what they're like are on the tip)
					Kit.caps({
						Name = "Role",
						Text = a.role or (if sdef then sdef.name else ""),
						Position = UDim2.fromOffset(at, if wide then 36 else 30),
						Size = UDim2.new(1, -at - (if wide then 10 else 4), 0, if wide then 16 else 32),
						TextYAlignment = Enum.TextYAlignment.Top,
						TextSize = 12,
						TextColor3 = C.sub,
						TextWrapped = true,
						ZIndex = 2,
						Parent = b,
					})
					-- (what they're like is on the tip, not on the card)
					local line = string.gsub(a.desc or "", "^%a+%.%s*", "")
					new("TextLabel", {
						Name = "About",
						Visible = false,
						BackgroundTransparency = 1,
						Position = UDim2.fromOffset(12, 66),
						Size = UDim2.new(1, -24, 0, 36),
						Text = Format.escape(line),
						TextWrapped = true,
						TextTruncate = Enum.TextTruncate.AtEnd,
						FontFace = F.ui,
						TextSize = 12,
						TextColor3 = C.text:Lerp(C.sub, 0.4),
						TextXAlignment = Enum.TextXAlignment.Left,
						TextYAlignment = Enum.TextYAlignment.Top,
						ZIndex = 2,
						Parent = b,
					})
					local check = new("TextLabel", {
						Name = "Leaning",
						AnchorPoint = Vector2.new(1, 0),
						Position = UDim2.new(1, -10, 0, 12),
						Size = UDim2.fromOffset(0, 20),
						AutomaticSize = Enum.AutomaticSize.X,
						BackgroundColor3 = color,
						Text = if not wide then "" elseif Theme.isHunter() then "PICKED" else "LEANING",
						TextTransparency = if wide then 0 else 1,
						BackgroundTransparency = if wide then 0 else 1, -- (a phone's card has no room beside its name: it lights up)
						FontFace = F.display,
						TextSize = 12,
						TextColor3 = C.onAccent,
						Visible = false,
						ZIndex = 3,
						Parent = b,
					}, { Kit.round(), Kit.padding(0, 8, 0, 8) })
					cards[a.id] = { button = b, stroke = stroke, color = color, check = check }
					Tip.attach(b, a.name, a.about or a.desc)
					b.MouseEnter:Connect(function()
						if table.find(picked, a.id) == nil then
							stroke.Transparency = 0.1
						end
					end)
					b.MouseLeave:Connect(function()
						paint()
					end)
					b.Activated:Connect(function()
						local at = table.find(picked, a.id)
						if at then
							table.remove(picked, at)
							sfx("click")
						else
							-- (one class: a new pick replaces the old one)
							table.clear(picked)
							table.insert(picked, a.id)
							sfx("resonance")
						end
						classPick = picked[1] or false
						pulse(scale)
						paint()
						ctx.actions.setAffinities(table.clone(picked), function()
							if talentCard then
								talentCard.refresh()
							end
						end)
					end)
					continue
				end
				local b = new("TextButton", {
					Name = "Sin_" .. a.id,
					AutoButtonColor = false,
					BackgroundColor3 = C.panelLo,
					BorderSizePixel = 0,
					Text = "",
					LayoutOrder = i,
					Parent = g,
				}, { Kit.corner(3) })
				local stroke = Kit.stroke(C.stroke, 1, 0.4)
				stroke.Parent = b
				local scale = popIn(b, i)
				new("Frame", { BackgroundColor3 = color, BorderSizePixel = 0, Size = UDim2.new(0, 4, 1, 0), Parent = b })
				new("TextLabel", {
					BackgroundTransparency = 1,
					Position = UDim2.fromOffset(14, 6),
					Size = UDim2.new(1, -40, 0, 22),
					Text = Format.escape(string.upper(a.name)),
					FontFace = F.display,
					TextSize = 17,
					TextColor3 = color,
					TextXAlignment = Enum.TextXAlignment.Left,
					Parent = b,
				})
				new("TextLabel", {
					BackgroundTransparency = 1,
					Position = UDim2.fromOffset(14, 28),
					Size = UDim2.new(1, -20, 0, 24),
					Text = Format.escape(a.desc or ""),
					TextWrapped = true,
					TextTruncate = Enum.TextTruncate.AtEnd,
					FontFace = F.serif,
					TextSize = 12,
					TextColor3 = C.sub,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextYAlignment = Enum.TextYAlignment.Top,
					Parent = b,
				})
				local check = new("TextLabel", {
					BackgroundTransparency = 1,
					AnchorPoint = Vector2.new(1, 0),
					Position = UDim2.new(1, -8, 0, 6),
					Size = UDim2.fromOffset(20, 20),
					Text = "OK",
					FontFace = F.display,
					TextSize = 17,
					TextColor3 = color,
					Visible = false,
					Parent = b,
				})
				cards[a.id] = { button = b, stroke = stroke, color = color, check = check }
				b.Activated:Connect(function()
					local at = table.find(picked, a.id)
					if at then
						table.remove(picked, at)
						sfx("click")
					else
						if #picked >= 2 then
							table.remove(picked, 1)
						end
						table.insert(picked, a.id)
						sfx("resonance")
					end
					pulse(scale)
					paint()
					ctx.actions.setAffinities(table.clone(picked), function()
						if talentCard then
							talentCard.refresh()
						end
					end)
				end)
			end
			paint()
		end
		-- (BitLeveling: the talent has a step of its own, TALENT, after this one)
		if ctx.state.talent and not birth.shown("talent") then
			order += 1
			heading("Your talent", order)
			order += 1
			talentCard = Talent.card(ctx, options, order, true)
		end
	end

	-- When: the age you're born into. Everything in the life follows it.
	local function fillWhen()
		local eras = (ctx.info and ctx.info.eras) or {}
		local plain = Theme.isHunter()
		Kit.text({
			Visible = not plain,
			Text = if Theme.isHunter()
				then "The world has a history, and a life only sees the part it's born into. Whatever you pick, the Gates, the guilds and the jobs follow it."
				else "The City has a history, and a life only sees the part it's born into. Whatever you pick, the factions, the jobs and the dangers follow it.",
			FontFace = F.serifItalic,
			TextSize = 13,
			TextColor3 = C.sub,
			LayoutOrder = 1,
			Parent = options,
		})
		local list = {}
		if ctx.info and ctx.info.rollEra then
			local w = if Theme.isHunter() then "world" else "City"
			table.insert(list, { id = nil, name = "Let the " .. w .. " decide", years = "Any age", desc = "Be born whenever the " .. w .. " likes. Most people don't get a say.", has = {} })
		end
		for _, e in eras do
			table.insert(list, e)
		end
		for i, e in list do
			local on = eraPick == e.id
			local b = new("TextButton", {
				Name = "Era_" .. tostring(e.id or "any"),
				AutoButtonColor = false,
				BackgroundColor3 = if on then C.panelHi else C.panelLo,
				BorderSizePixel = 0,
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				Text = "",
				LayoutOrder = 1 + i,
				Parent = options,
			}, { Kit.corner(3), Kit.padding(10, 12, 10, 14), Kit.list(4) })
			Kit.stroke(if on then C.accentHi else C.stroke, if on then 2 else 1, if on then 0 else 0.35).Parent = b
			local scale = popIn(b, i)
			Kit.text({
				Text = Format.color(Format.escape(string.upper(e.name)), if on then C.accentHi else C.text) .. (if plain then "" else " · " .. Format.color(Format.escape(string.upper(e.years or "")), C.faint)),
				FontFace = F.display,
				TextSize = 17,
				LayoutOrder = 1,
				Parent = b,
			})
			if plain then
				-- (the years on a line of their own; what the age is like only once it's picked)
				Kit.text({ Text = Format.escape(string.upper(e.years or "")), FontFace = F.displayMed, TextSize = 14, TextColor3 = C.faint, LayoutOrder = 2, Parent = b })
				if (on or wide) and e.desc and e.desc ~= "" then
					-- (one sentence of it, all of it for the one you picked where there's room)
					local first = if on and wide then e.desc else string.match(e.desc, "^(.-[%.!?])%s") or e.desc
					Kit.text({ Text = Format.escape(first), FontFace = F.uiMedium, TextSize = 14, TextColor3 = C.sub, LayoutOrder = 3, Parent = b })
				end
			else
				Kit.text({ Text = Format.escape(e.desc or ""), FontFace = F.serif, TextSize = 13, TextColor3 = C.sub, LayoutOrder = 2, Parent = b })
			end
			if e.has and #e.has > 0 and not plain then
				local parts = {}
				for _, h in e.has do
					table.insert(parts, Format.escape(string.upper(h)))
				end
				Kit.text({ Text = table.concat(parts, "   ·   "), FontFace = F.displayMed, TextSize = 12, TextColor3 = if on then C.accentHi else C.faint, LayoutOrder = 3, Parent = b })
			end
			b.Activated:Connect(function()
				eraPick = e.id
				sfx("click")
				pulse(scale)
				fillOptions()
			end)
		end
		if plain then
			local now = nil
			for _, e in eras do
				if e.id == eraPick then
					now = e
				end
			end
			BirthNotes.years(options, now, { order = 2 + #list, narrow = not wide })
		end
	end

	local function fillStep()
		if tab == "where" or tab == "family" or tab == "talent" then
			talentCard = birth.fill(tab, options, wide)
		elseif tab == "looks" then
			fillLooks()
		elseif tab == "when" then
			fillWhen()
		elseif tab == "sins" then
			fillSins()
		else
			for _, t in tabList() do
				if t.id == tab then
					if t.r6 and RigView.on() and r6look then
						local after = fillR6(t)
						if t.r6Also then
							fillCategories({ categories = t.r6Also }, after)
						end
					else
						fillCategories(t)
					end
				end
			end
		end
	end
	function fillOptions()
		fillTurn += 1
		LookPics.hold() -- (the pictures that are still right go back into the new list)
		clear(options)
		talentCard = nil
		ensureLook()
		ensureR6()
		-- (a step that breaks says so and can be tried again; the others and BE BORN stay)
		local ok, err = pcall(fillStep)
		if not ok then
			warn("[BitLeveling] the creator's step " .. tostring(tab) .. " broke: " .. tostring(err))
			clear(options)
			Kit.text({ Name = "StepBroke", Text = "This step didn't load.", FontFace = F.uiMedium, TextSize = 17, TextColor3 = C.text, LayoutOrder = 1, Parent = options })
			Kit.button({ name = "StepAgain", text = "Try again", style = "secondary", size = UDim2.new(1, 0, 0, 44), order = 2, textSize = 17, parent = options, onClick = function()
				fillOptions()
			end })
		end
		options.CanvasPosition = Vector2.new(0, 0)
	end

	-- ── the footer: your talent, and BE BORN ────────────────────────────────
	local function paintTalent()
		if not talentChip then
			return
		end
		-- (BitLeveling, before both spins: what's still to do, ticked off as it's done)
		local fam, tal = birth.done("family"), birth.done("talent")
		if fam == false or tal == false then
			local function line(ok: boolean, word: string): string
				return Format.color(if ok then "DONE  " else "TO DO  ", if ok then C.good else AMBER) .. Format.color(word, if ok then C.sub else C.text)
			end
			local parts = {}
			if fam ~= nil then
				table.insert(parts, line(fam == true, "FAMILY NAME"))
			end
			if tal ~= nil then
				table.insert(parts, line(tal == true, "TALENT"))
			end
			talentChip.Text = table.concat(parts, "\n")
			talentChip.Visible = true
			return
		end
		local t = ctx.state.talent and ctx.state.talent.talent
		if t then
			local color = if t.color then Theme.rgb(t.color) else C.accentHi
			if Theme.isHunter() then
				-- (what kind on top, small; the talent's name under it, in its colour)
				local tier = if t.tierName and t.tierName ~= "" then " · " .. Format.escape(string.upper(t.tierName)) else ""
				talentChip.Text = Format.color("TALENT" .. tier, C.faint) .. "\n" .. Format.color(Format.escape(string.upper(t.name)), color)
			else
				talentChip.Text = Format.color("TALENT ", C.faint) .. Format.color(Format.escape(string.upper(t.name)), color) .. "\n" .. Format.color(Format.escape(string.upper(t.tierName or "")), color)
			end
			talentChip.Visible = true
		else
			talentChip.Visible = false
		end
	end

	-- open a step (BE BORN sends you to the spin it's waiting for; NEXT buttons)
	function openStep(id: string)
		if not tabButtons[id] then
			return
		end
		if tab ~= id then
			tab = id
			sfx("tab")
		end
		paintTabs()
		fillOptions()
	end

	local beginning = false -- (one press is one birth: a second one used to end the life just begun)
	local function begin()
		if beginning then
			return
		end
		-- (BitLeveling) both spins first: BE BORN says which, and takes you there
		local missing = birth.missing()
		if missing then
			Motion.sound("deny")
			Alerts.push(if missing == "family" then "Spin your family name first." else "Spin your talent first.", { level = "warning", title = "NOT YET", key = "creator-spins" })
			if bornBtn then
				Kit.shake(bornBtn, 5, 0.25)
			end
			openStep(missing)
			return
		end
		local choices: any = { traits = {}, style = nil, alloc = nil, era = eraPick }
		-- (BitLeveling) the class picked: the one Rank Day gives
		if Theme.isHunter() then
			local last = ctx.state.talent and ctx.state.talent.affinities
			choices.hunterClass = if classPick ~= nil then (classPick or nil) else (last and last[1])
		end
		if not (ctx.info and ctx.info.rollEra) and eraPick == nil then
			for _, e in (ctx.info and ctx.info.eras) or {} do
				if e.default then
					choices.era = e.id
				end
			end
		end
		ensureLook()
		ensureR6()
		-- (the R6 look you made: the one you walk the city in)
		if r6look and RigView.on() then
			choices.r6 = table.clone(r6look)
			local U = unlocksMod()
			if U then
				-- (a locked piece tried on comes off: you're born in what you own)
				local kept, changed = U.restrict(choices.r6, ownedMap())
				choices.r6 = kept
				if changed then
					r6look = RigView.modules().Looks.clean(kept)
					ctx.toast("The locked pieces you tried on came off. Earn or unlock them in the Wardrobe.")
				end
			end
		end
		-- packs that still pick a family: the first one you have (the long creator picks properly)
		local origin = nil
		if ctx.info and ctx.info.creatorPicks then
			for _, o in meta().origins or {} do
				if o.unlocked and origin == nil then
					origin = o.id
				end
			end
		end
		sfx("confirm")
		beginning = true
		if bornBtn then
			bornBtn.AutoButtonColor = false
		end
		local ok, err = pcall(function()
			if ctx.state.together then
				ctx.actions.togetherReady(origin, typed, nil, look, choices)
				return
			end
			-- (BitLeveling) the place picked in WHERE; the server checks the spins were done
			local district = birth.district()
			if birth.on() then
				choices.spins = true
			end
			local done = ctx.actions.newLife(origin, typed, district, look, choices)
			-- (the server is missing a spin this screen thought was done: to that step)
			local need = ctx.state.lastNeed
			if done == false and need and tabButtons[need] then
				openStep(need)
			end
		end)
		beginning = false
		if not ok then
			warn("[BitLeveling] being born broke: " .. tostring(err))
		end
	end

	local function buildFooter()
		clear(footer)
		new("Frame", { BackgroundColor3 = C.stroke, BorderSizePixel = 0, Size = UDim2.new(1, 28, 0, 1), Position = UDim2.fromOffset(-14, -12), Parent = footer })
		talentChip = new("TextButton", {
			Name = "TalentChip",
			AutoButtonColor = false,
			BackgroundTransparency = 1,
			Size = UDim2.new(0.5, -8, 1, 0),
			Text = "",
			RichText = true,
			TextWrapped = true,
			FontFace = F.display,
			TextSize = 14,
			TextColor3 = C.text,
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = footer,
		})
		Motion.attach(talentChip, { press = 0.97 })
		talentChip.Activated:Connect(function()
			-- (the spin still to do, else the talent's own step, else the class step)
			local go = birth.missing() or (if tabButtons.talent then "talent" else "sins")
			if tab ~= go and tabButtons[go] then
				openStep(go)
			end
		end)
		paintTalent()
		-- BE BORN, locked until both spins are done: it says what's left, and a press takes you
		-- there
		local missing = birth.missing()
		local label = if ctx.state.together then "I'm ready" else "Be born"
		bornBtn = Kit.button({
			name = "BeBorn",
			text = if missing then "" else label,
			style = if missing then "secondary" else "primary",
			size = UDim2.new(0.5, -4, 1, 0),
			position = UDim2.new(1, 0, 0, 0),
			anchor = Vector2.new(1, 0),
			textSize = 22,
			onClick = begin,
		})
		bornBtn:SetAttribute("Locked", missing ~= nil)
		if missing then
			bornBtn:SetAttribute("UiSound", "none")
			local lock = Emblem.make("misc.lock", 14, C.sub)
			lock.AnchorPoint = Vector2.new(0, 0.5)
			lock.Position = UDim2.new(0, 10, 0, 15)
			lock.Parent = bornBtn
			new("TextLabel", {
				Name = "Label",
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(0, 4),
				Size = UDim2.new(1, 0, 0, 22),
				Text = string.upper(label),
				FontFace = F.display,
				TextSize = 17,
				TextColor3 = C.sub,
				Parent = bornBtn,
			})
			new("TextLabel", {
				Name = "Why",
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(4, 27),
				Size = UDim2.new(1, -8, 0, 15),
				Text = if missing == "family" then "Spin your family name" else "Spin your talent",
				FontFace = F.uiBold,
				TextSize = 12,
				TextColor3 = AMBER,
				Parent = bornBtn,
			})
		end
		bornBtn.Parent = footer
	end
	-- (a spin landed, the place changed: the footer and the step bar again)
	function paintBorn()
		if not frame.Visible and not footer:FindFirstChild("BeBorn") then
			return
		end
		buildFooter()
		paintTabs()
	end

	-- ── the header ──────────────────────────────────────────────────────────
	local function buildHeader()
		clear(header)
		local mode = modeOf(ctx, modeId)
		local color = if mode and mode.color then Theme.rgb(mode.color) else C.accentHi
		-- in a lobby: back to it, and the head says what its host has decided
		local lobby = if ctx.state.together then (ctx.state.crew and ctx.state.crew.lobby) else nil
		Kit.button({
			name = "Back",
			text = if lobby then "‹ Lobby" else "‹ Back",
			style = "ghost",
			size = UDim2.new(0, 88, 0, 30),
			textSize = 12,
			onClick = function()
				sfx("click")
				if lobby then
					ctx.actions.openLobby()
				else
					ctx.actions.showMenu()
				end
			end,
		}).Parent = header
		local headText = if mode then mode.name else ((ctx.info and ctx.info.meta and ctx.info.meta.title) or "")
		if lobby then
			headText = Lobby.summary(ctx, lobby)
		end
		Kit.text({
			Name = "ModeName",
			Text = Format.escape(string.upper(headText)),
			FontFace = F.display,
			TextSize = 22,
			TextColor3 = if Theme.isHunter() then C.accentHi else color, -- (the logo's blue: it stood here in gold)
			Position = UDim2.fromOffset(100, 0),
			AutomaticSize = Enum.AutomaticSize.None,
			Size = UDim2.new(1, -100 - (if ctx.info and ctx.info.creatorPicks then 96 else 0), 0, 30),
			TextXAlignment = Enum.TextXAlignment.Right,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Parent = header,
		})
		-- packs where you still pick a family and a build keep the long creator
		if ctx.info and ctx.info.creatorPicks then
			Kit.button({
				name = "QuickLeft",
				text = "More",
				style = "secondary",
				size = UDim2.new(0, 86, 0, 30),
				position = UDim2.new(1, 0, 0, 0),
				anchor = Vector2.new(1, 0),
				textSize = 12,
				onClick = function()
					ctx.actions.showNewLife(true)
				end,
			}).Parent = header
		end
	end

	-- ── wide or narrow ──────────────────────────────────────────────────────
	local function arrange()
		local w = panel.AbsoluteSize.X
		local nowWide = w >= WIDE_AT
		wide = nowWide
		if nowWide then
			stage.Position = UDim2.fromOffset(0, 0)
			stage.Size = UDim2.new(0.42, -6, 1, 0)
			chooser.Position = UDim2.new(0.42, 10, 0, 0)
			chooser.Size = UDim2.new(0.58, -10, 1, 0)
		else
			stage.Position = UDim2.fromOffset(0, 0)
			-- (a small phone: you a little smaller, so SPIN and the first choices are on the screen)
			local high = if panel.AbsoluteSize.Y > 1 and panel.AbsoluteSize.Y < 620 then 160 else 230
			stage.Size = UDim2.new(1, 0, 0, high)
			chooser.Position = UDim2.fromOffset(0, high + 8)
			chooser.Size = UDim2.new(1, 0, 1, -high - 8)
		end
	end
	panel:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		local before = wide
		local scrolled = stepScroll
		arrange()
		if before ~= wide and frame.Visible then
			fillOptions()
		end
		-- (the step bar: shared out or scrolling, for the new width)
		if frame.Visible and Theme.isHunter() then
			local rowW = panel.AbsoluteSize.X - 28
			local chooserW = if wide then rowW * 0.58 - 10 else rowW
			local n = 0
			for _ in tabButtons do
				n += 1
			end
			if n > 0 and chooserW > 1 and (chooserW / n < STEP_MIN) ~= scrolled then
				buildTabs()
			end
		end
	end)

	local function render()
		widen()
		arrange()
		buildHeader()
		-- (the look first: the stage draws it, whichever tab the creator opens on)
		ensureLook()
		ensureR6()
		buildStage()
		buildTabs()
		if not tabButtons[tab] then
			local first = visibleTabs()[1]
			tab = if first then first.id else "looks"
			paintTabs()
		end
		buildFooter()
		fillOptions()
		-- (the first haircuts of the Look step are fetched while you pick a place)
		if RigView.on() then
			pcall(function()
				local m = RigView.modules()
				local Garb = require(m.folder:WaitForChild("Garb") :: any)
				local keys = {}
				for _, o in m.Looks.HAIR do
					local d = #keys < 16 and o.group == "Sculpted" and o.kit and Garb.info(o.kit)
					for _, e in d or {} do
						if type(e) == "table" then
							table.insert(keys, o.kit .. "." .. e[1])
						end
					end
				end
				Garb.want(keys, 3)
			end)
		end
		-- a small entrance: the stage rises, the chooser fades in
		stage.Position = stage.Position + UDim2.fromOffset(0, 16)
		Kit.tween(stage, 0.35, { Position = stage.Position - UDim2.fromOffset(0, 16) }, Enum.EasingStyle.Quart)
	end

	return {
		frame = frame,
		-- (at the title, nobody living: whoever the creator will open with has their clothes made by then.
		-- client/App)
		warm = function()
			if warmed or frame.Visible or ctx.state.life ~= nil or not RigView.on() then
				return
			end
			warmed = true
			local m = RigView.modules()
			local saved = ctx.state.r6Saved
			local have = saved and saved.look
			if type(have) ~= "table" then
				dealtAhead = dealR6()
				have = dealtAhead
			end
			local copy = RigView.model({ r6 = m.Looks.clean(have), age = 24, rank = 0, form = "human" })
			if copy then
				require(m.folder:WaitForChild("GarbClient") :: any).warm(copy)
			end
		end,
		refresh = function(id: string?)
			modeId = id
			-- (back to the menu and in again: what you had made is still there. A life born, or
			-- another slot, starts from nothing)
			if ctx.state.creatorFresh ~= false or not r6Touched then
				look = nil
				r6look = nil
				r6Touched = false
				r6Asked = false
				typed = ""
			end
			ctx.state.creatorFresh = false
			-- (BitLeveling: a new life starts at the first step, WHERE)
			if not tabButtons[tab] or birth.on() then
				tab = "looks"
			end
			render()
		end,
		refreshTalent = function()
			if talentCard then
				talentCard.refresh()
			end
			if birth.on() then
				paintBorn()
			else
				paintTalent()
			end
		end,
		openTab = function(id: string)
			tab = id
			paintTabs()
			fillOptions()
		end,
		look = function()
			return look
		end,
	}
end

return QuickStart
