--[[
	The birth reveal (v0.8): after BE BORN, the City rolls where you land.
		local release = BirthReveal.play(ctx, layer, life)   -- yields; a tap hurries it
		release()                                            -- fades the black away
	Four reels spin and stop, one after another, each with its own sound: your family, your
	District, your side of the wall, and your talent. Then (a pack with a variety: life.reveal)
	how this life begins, and THIS WORLD: the three ways its world leans. Then your name, and
	the Canto card. (A pack with countries, BitLeveling: the city shows its country under it, and
	a city picked in the creator's WHERE step lands at once, marked YOU PICKED IT.)
	`life` is the life view (origin, district, side, talent, first, last, year, reveal, born).
]]

local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local Format = require(script.Parent.Format)
local Motion = require(script.Parent.Motion)

local C = Theme.colors
local F = Theme.fonts
local new = Kit.new

local BirthReveal = {}

local GOLD = Theme.tint.gold
local STREET = Theme.tint.red

-- the landing sound for a talent, by rarity
local TIER_SOUND = { common = "click", uncommon = "confirm", rare = "parry", epic = "crit", legendary = "ego", unreal = "ego" }

local function oddsText(p: number?): string?
	if type(p) ~= "number" or p <= 0 then
		return nil
	end
	local n = math.max(1, math.floor(1 / p + 0.5))
	return if n <= 1 then "Most lives start here" else string.format("1 in %d lives", n)
end

function BirthReveal.play(ctx, layer: Instance, life): () -> ()
	if not life then
		return function() end
	end
	local function sfx(name: string, opts: any?)
		if ctx.sfx then
			ctx.sfx(name, opts)
		end
	end

	local root = new("TextButton", {
		Name = "BirthReveal",
		AutoButtonColor = false,
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		Text = "",
		ZIndex = 50,
		Parent = layer,
	})
	Kit.tween(root, 0.35, { BackgroundTransparency = 0 })
	local hunter = Theme.isHunter()
	if hunter then
		-- (Hunter style) the dark of a new life is deep navy, with mana rising from below
		-- (a gradient multiplies what it lies on: on the near-black of the shade this was plain black)
		root.BackgroundColor3 = Color3.new(1, 1, 1)
		new("UIGradient", { Name = "Night", Rotation = 90, Color = ColorSequence.new(C.panelLo, C.panelLo:Lerp(C.accent, 0.16)), Parent = root })
		new("Frame", {
			Name = "Glow",
			BackgroundColor3 = C.accent,
			BackgroundTransparency = 0.9,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale(0.5, 1),
			Size = UDim2.fromScale(1, 0.45),
			ZIndex = 50,
			Parent = root,
		}, { new("UIGradient", { Rotation = 270, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) }) }) })
	end
	-- (reduced motion: everything lands at once, readable, and a tap goes on)
	local hurry = Motion.reduced()
	local done = false
	root.Activated:Connect(function()
		if hurry then
			done = true
		end
		hurry = true
	end)

	local tall = 844
	pcall(function()
		tall = (layer :: any).AbsoluteSize.Y
	end)
	local top = if hunter and tall < 780 then 0.165 else 0.2
	-- a thin red line that sweeps across as it starts
	local sweep = new("Frame", {
		BackgroundColor3 = if hunter then C.accent else C.crimsonHi,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, top - 0.04 + (if top < 0.2 then 0.012 else 0)),
		Size = UDim2.new(0, 0, 0, 2),
		ZIndex = 51,
		Parent = root,
	})
	Kit.tween(sweep, 0.6, { Size = UDim2.new(0.7, 0, 0, 2) }, Enum.EasingStyle.Quart)
	local fileLine = new("TextLabel", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, top - 0.04, -8),
		Size = UDim2.new(0.8, 0, 0, 18),
		Text = if hunter then string.upper(Theme.word("newFile", "A new file")) .. " · " .. string.upper(life.yearLabel or ("Year " .. tostring(life.year or ""))) else string.format("A NEW FILE  ·  YEAR %s", tostring(life.year or "")),
		FontFace = if hunter then F.display else F.mono,
		TextSize = if hunter then 12 else 13,
		TextColor3 = if hunter then C.accentHi else C.faint,
		TextTransparency = 1,
		ZIndex = 51,
		Parent = root,
	})
	Kit.tween(fileLine, 0.5, { TextTransparency = 0 })
	sfx("reroll")

	-- (a computer's wide screen: the reels two by two in a wider block, not one long thin column)
	local wide = false
	pcall(function()
		wide = hunter and (layer :: any).AbsoluteSize.X >= 900
	end)
	local column = new("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, if wide then 0.22 else top),
		Size = UDim2.new(0.86, 0, 0.62, 0),
		ZIndex = 51,
		Parent = root,
	}, { new("UISizeConstraint", { MaxSize = Vector2.new(if wide then 920 else 620, math.huge) }), Kit.list(if wide then 12 else 8) })
	if not wide and tall < 780 then
		-- (a small phone: the seven cards, your name the last of them, all on the screen)
		new("UIScale", { Scale = math.clamp((tall * (1 - top) - 12) / 604, 0.7, 1), Parent = column })
	end
	local reels: Frame = column
	if wide then
		reels = new("Frame", {
			Name = "Reels",
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			LayoutOrder = 1,
			ZIndex = 51,
			Parent = column,
		}, {
			new("UIGridLayout", { CellSize = UDim2.new(0.5, -6, 0, 84), CellPadding = UDim2.fromOffset(12, 12), SortOrder = Enum.SortOrder.LayoutOrder }),
		})
	end

	local function reelRow(order: number, label: string)
		local row = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 60), LayoutOrder = order, ZIndex = 51, Parent = reels })
		local edge: Frame? = nil
		if hunter then
			-- (a plain row of the one look; the thin mark at its left takes the colour it lands on)
			row.BackgroundColor3 = C.panelHi
			row.BackgroundTransparency = 0.25
			Kit.corner(10).Parent = row
			Kit.padding(9, 16, 9, 20).Parent = row
			row.Size = UDim2.new(1, 0, 0, 74)
			local holder = Kit.edge(row, C.stroke, 3)
			edge = holder:FindFirstChildOfClass("Frame") :: Frame?
			if edge then
				-- (inset from the rounded corners)
				edge.Position = UDim2.fromOffset(0, 14)
				edge.Size = UDim2.new(0, 3, 1, -28)
				Kit.round().Parent = edge
			end
		end
		local cap = new("TextLabel", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 16),
			Text = label,
			FontFace = if hunter then F.display else F.displayMed,
			TextSize = if hunter then 12 else 13,
			TextColor3 = if hunter then C.sub else C.faint,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTransparency = 1,
			ZIndex = 52,
			Parent = row,
		})
		local value = new("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(0, if wide then 20 elseif hunter then 16 else 15),
			Size = UDim2.new(1, 0, 0, if wide then 32 else 28),
			Text = "",
			RichText = true,
			FontFace = if hunter then F.title else F.display,
			TextSize = if wide then 28 else 28,
			TextColor3 = C.text,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			ZIndex = 52,
			Parent = row,
		})
		local sub = new("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(0, if wide then 52 elseif hunter then 44 else 43),
			Size = UDim2.new(1, 0, 0, 14),
			Text = "",
			FontFace = F.serif,
			TextSize = 12,
			TextColor3 = C.sub,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 52,
			Parent = row,
		})
		local line = new("Frame", {
			BackgroundColor3 = C.stroke,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0, 1),
			Size = UDim2.new(0, 0, 0, 1),
			ZIndex = 52,
			Parent = row,
		})
		if hunter then
			-- (the card is the frame now: no rule under it)
			line.BackgroundTransparency = 1
			sub.FontFace = F.uiMedium
			sub.TextTruncate = Enum.TextTruncate.AtEnd
		end
		return { frame = row, cap = cap, value = value, sub = sub, line = line, edge = edge }
	end

	-- spin a reel through `pool`, slowing down, and land on `final`
	local function spin(row, pool: { string }, final: string, color: Color3, landSound: string, subText: string?)
		Kit.tween(row.cap, 0.2, { TextTransparency = 0 })
		Kit.tween(row.line, 0.5, { Size = UDim2.new(1, 0, 0, 1) }, Enum.EasingStyle.Quart)
		if not hurry and #pool > 0 then
			-- (quick: a life has more to reveal now, and the first minute should move)
			local steps = 8
			for i = 1, steps do
				if hurry then
					break
				end
				row.value.Text = string.upper(pool[(i % #pool) + 1])
				row.value.TextColor3 = C.faint
				if i % 2 == 0 then
					sfx("coin", { volume = 0.35, pitch = 0.9 + i * 0.03 })
				end
				task.wait(0.03 + (i / steps) ^ 2 * 0.12)
			end
		end
		row.value.Text = string.upper(final)
		row.value.TextColor3 = color
		if row.edge then
			Kit.tween(row.edge, 0.25, { BackgroundColor3 = color })
		end
		row.sub.Text = subText or ""
		local scale = new("UIScale", { Scale = 1.12, Parent = row.value })
		Kit.tween(scale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
		sfx(landSound)
		if not hurry then
			task.wait(0.3)
		end
	end

	-- the pools the reels flicker through
	local originPool, districtPool = {}, {}
	for _, o in (ctx.state.meta and ctx.state.meta.origins) or {} do
		table.insert(originPool, o.name)
	end
	for _, d in (ctx.info and ctx.info.city and ctx.info.city.districts) or {} do
		table.insert(districtPool, d.name or d.id)
	end
	local sidePool = { "The Backstreets", "The Nest" }
	if hunter then
		sidePool = {}
		for _, s in (ctx.info and ctx.info.city and ctx.info.city.sides) or {} do
			table.insert(sidePool, s.name or s.id)
		end
		if #sidePool == 0 then
			sidePool = { "Central", "Outer Districts" }
		end
	end

	local origin = life.origin
	local district = life.district
	local side = life.side
	local talent = life.talent

	task.wait(0.45)
	-- when: the age this life is born into (everything else follows from it)
	local era = nil
	local eraPool = {}
	for _, w in life.world or {} do
		if w.key == "era" then
			era = w
		end
	end
	for _, e in (ctx.info and ctx.info.eras) or {} do
		table.insert(eraPool, e.name)
	end
	if era and #eraPool > 0 then
		-- (the Hunter style: each card is its word and its answer, nothing under it but a talent's tier)
		spin(reelRow(1, "WHEN"), eraPool, era.label or "?", C.accentHi, "transition", if hunter then nil else era.note)
	end
	if origin then
		spin(reelRow(2, "BORN INTO"), originPool, origin.name or "?", C.text, "parry", if hunter then nil else oddsText(origin.odds))
	end
	if district then
		-- (a pack with countries: the city and its country; a place picked in the creator
		-- lands straight away, no spin, as it was your choice. An old life has neither.)
		local picked = type(life.born) == "table" and life.born.picked == true
		local countryName = nil
		for _, c in (ctx.info and ctx.info.city and ctx.info.city.countries) or {} do
			if c.id == district.country then
				countryName = c.name
			end
		end
		local under = if countryName then string.upper(countryName) .. (if picked then "  ·  YOU PICKED IT" else "") else nil
		spin(reelRow(3, if hunter then "CITY" else "DISTRICT"), if picked then {} else districtPool, district.name or district.id or "?", C.text, "clash", under)
	end
	if side and hunter then
		-- (BitLeveling's sides are parts of the city: close to the Association or far from it)
		local rich = side.rich == true
		spin(reelRow(4, "PART OF THE CITY"), sidePool, side.name or side.id or "?", if rich then C.accentHi else Theme.tint.violet, if rich then "crit" else "stagger", nil)
	elseif side then
		local rich = side.rich == true
		spin(reelRow(4, "SIDE OF THE WALL"), sidePool, side.name or side.id or "?", if rich then GOLD else STREET, if rich then "crit" else "stagger", if rich then "Inside the walls." else "Outside the walls.")
	end
	if talent then
		local tierColor = if talent.color then Theme.rgb(talent.color) else C.accentHi
		spin(reelRow(5, "TALENT"), {}, talent.name or "?", tierColor, TIER_SOUND[talent.tier or ""] or "parry", string.upper(talent.tierName or ""))
		if talent.tier == "unreal" or talent.tier == "legendary" then
			Kit.shake(root, 6, 0.4)
		end
	end
	-- the sins this life was dealt
	if life.affinities and #life.affinities > 0 then
		local row = reelRow(6, if hunter then "YOUR CLASS" else "SINS")
		local parts, pool = {}, {}
		for _, a in life.affinities do
			table.insert(parts, Format.color(string.upper(Format.escape(a.name)), Theme.rgb(a.color)))
		end
		for _, a in (ctx.info and ctx.info.affinities) or {} do
			table.insert(pool, string.upper(a.name))
		end
		spin(row, pool, table.concat(parts, if hunter then " · " else "  ·  "), C.text, "resonance", if hunter then "On Rank Day, at 12." elseif talent and talent.resonance then "Your talent answers to one of them." else nil)
	end

	-- (a life of its own: life.reveal, Games/BitLeveling/Variety.luau) how this life begins,
	-- and how its world leans
	local reveal = life.reveal
	if type(reveal) == "table" and type(reveal.beginning) == "table" then
		local row = reelRow(7, "BEGINNING")
		-- (a long beginning shrinks to fit its card)
		row.value.TextScaled = true
		row.value.TextTruncate = Enum.TextTruncate.None
		new("UITextSizeConstraint", { MaxTextSize = if wide then 28 else 28, MinTextSize = 14, Parent = row.value })
		spin(row, if type(reveal.pool) == "table" then reveal.pool else {}, reveal.beginning.name or "?", C.accentHi, "parry", reveal.beginning.sub)
	end
	if type(reveal) == "table" and type(reveal.twists) == "table" and #reveal.twists > 0 then
		local row = reelRow(8, "THIS WORLD")
		row.value.Visible = false
		row.sub.Visible = false
		if not wide then
			row.frame.Size = UDim2.new(1, 0, 0, if hunter then 22 + 18 * math.min(3, #reveal.twists) + 14 else 76)
		end
		Kit.tween(row.cap, 0.2, { TextTransparency = 0 })
		Kit.tween(row.line, 0.5, { Size = UDim2.new(1, 0, 0, 1) }, Enum.EasingStyle.Quart)
		if row.edge then
			Kit.tween(row.edge, 0.25, { BackgroundColor3 = C.accentHi })
		end
		for i = 1, math.min(3, #reveal.twists) do
			local t = reveal.twists[i]
			local l = new("TextLabel", {
				Name = "Twist" .. i,
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(0, (if hunter then 17 else 16) + (i - 1) * (if wide then 16 else 18)),
				Size = UDim2.new(1, 0, 0, 16),
				Text = Format.escape(tostring(t.name or "")),
				FontFace = if hunter then F.uiMedium else F.serif,
				-- (a long one, two guilds' names, shrinks to fit)
				TextScaled = true,
				TextColor3 = C.text,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTransparency = 1,
				ZIndex = 52,
				Parent = row.frame,
			}, { new("UITextSizeConstraint", { MaxTextSize = if wide then 14 else 14, MinTextSize = 12 }) })
			Kit.tween(l, 0.25, { TextTransparency = 0 })
			sfx("click", { volume = 0.5, pitch = 1 + i * 0.08 })
			if not hurry then
				task.wait(0.15)
			end
		end
	end

	-- the name, last (Hunter style: a card of its own under the reels, the name set heavy)
	if hunter then
		local card = new("Frame", { Name = "NameCard", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, if wide then 110 else 96), LayoutOrder = 99, ZIndex = 51, Parent = column })
		local cap = Kit.caps({ Text = "Your name", FontFace = F.display, TextSize = 12, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 14), TextTransparency = 1, ZIndex = 52, Parent = card })
		local big = new("TextLabel", {
			Name = "Name",
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(0, 34),
			Size = UDim2.new(1, 0, 0, if wide then 58 else 46),
			Text = string.upper(Format.escape((life.first or "") .. " " .. (life.last or ""))),
			FontFace = F.title,
			TextScaled = true,
			TextColor3 = C.text,
			TextTransparency = 1,
			ZIndex = 52,
			Parent = card,
		}, { new("UITextSizeConstraint", { MaxTextSize = if wide then 48 else 48, MinTextSize = 17 }) })
		local rule = new("Frame", { BackgroundColor3 = C.accent, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, if wide then 100 else 86), Size = UDim2.fromOffset(0, 2), ZIndex = 52, Parent = card }, { Kit.round() })
		Kit.tween(cap, 0.4, { TextTransparency = 0 })
		Kit.tween(big, 0.45, { TextTransparency = 0 })
		Kit.tween(rule, 0.6, { Size = UDim2.fromOffset(140, 2) }, Enum.EasingStyle.Quart)
	end
	local name = new("TextLabel", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 0.94, 0),
		Size = UDim2.new(0.9, 0, 0, 40),
		Text = string.upper(Format.escape((life.first or "") .. " " .. (life.last or ""))),
		FontFace = if hunter then F.title else F.display,
		TextSize = 34,
		TextColor3 = C.text,
		TextTransparency = 1,
		ZIndex = 52,
		Parent = root,
	})
	if hunter then
		name.Visible = false
	end
	Kit.tween(name, 0.4, { TextTransparency = 0 })
	sfx("transition")

	-- hold a moment (or until tapped), then fade out
	hurry = true -- a tap from here on closes it
	local t0 = os.clock()
	for _ = 1, 60 do
		if done or os.clock() - t0 >= 2.2 then
			break
		end
		task.wait(0.1)
	end
	-- the words go; the black stays until the caller lets it go (the Canto card comes next)
	local function fadeWords()
		for _, d in root:GetDescendants() do
			if d:IsA("TextLabel") then
				Kit.tween(d, 0.3, { TextTransparency = 1 })
			elseif d:IsA("Frame") and d.BackgroundTransparency < 1 then
				Kit.tween(d, 0.3, { BackgroundTransparency = 1 })
			end
		end
		task.wait(0.32)
	end
	fadeWords()
	-- the story this life was handed: one card, so you know what your life is about
	local story = life.story
	if story then
		for _, child in root:GetChildren() do
			child:Destroy()
		end
		local tone = Theme.tone(story.tone)
		local page = new("Frame", {
			Name = "Story",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(0.86, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			ZIndex = 51,
			Parent = root,
		}, { new("UISizeConstraint", { MaxSize = Vector2.new(560, math.huge) }), Kit.list(10, nil, Enum.HorizontalAlignment.Center) })
		local function line(text: string, font, size: number, color: Color3, order: number)
			local l = Kit.text({ Text = text, FontFace = font, TextSize = size, TextColor3 = color, TextXAlignment = Enum.TextXAlignment.Center, TextTransparency = 1, LayoutOrder = order, ZIndex = 52, Parent = page })
			return l
		end
		local l1 = line("YOUR STORY", F.displayMed, 14, C.faint, 1)
		local l2 = line(string.upper(Format.escape(story.name or "")), F.display, 44, tone, 2)
		local rule = new("Frame", { BackgroundColor3 = tone, BorderSizePixel = 0, Size = UDim2.fromOffset(0, 2), LayoutOrder = 3, ZIndex = 52, Parent = page })
		local l3 = line(Format.escape(story.hook or ""), F.serifItalic, 18, C.text, 4)
		local l4 = line(if story.goal then Format.escape(story.goal) else "", F.ui, 13, C.sub, 5)
		Kit.tween(l1, 0.4, { TextTransparency = 0 })
		task.wait(0.25)
		sfx("ego", { volume = 0.5 })
		Kit.tween(l2, 0.5, { TextTransparency = 0 })
		Kit.tween(rule, 0.6, { Size = UDim2.fromOffset(160, 2) }, Enum.EasingStyle.Quart)
		task.wait(0.6)
		Kit.tween(l3, 0.6, { TextTransparency = 0 })
		task.wait(0.5)
		Kit.tween(l4, 0.6, { TextTransparency = 0 })
		done = false
		local s0 = os.clock()
		for _ = 1, 80 do
			if done or os.clock() - s0 >= 4.5 then
				break
			end
			task.wait(0.1)
		end
		fadeWords()
	end
	return function()
		if root.Parent then
			Kit.tween(root, 0.45, { BackgroundTransparency = 1 })
			task.delay(0.5, function()
				root:Destroy()
			end)
		end
	end
end

return BirthReveal
