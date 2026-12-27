--[[
	THE BIRTH STEPS (BitLeveling's life creator): WHERE you're born, your FAMILY name and your
	TALENT. QuickStart shows them as steps of their own beside LOOK, CLOTHES, GEAR, WHEN and CLASS,
	and BE BORN waits for both spins.
		local steps = BirthSteps.new(ctx, hooks)
		  hooks.sfx(name)        a sound (ctx.sfx's names)
		  hooks.changed()        a spin landed or the place changed: the footer and the step bar
		                         say what's left
		  hooks.refill(id)       redraw step `id` if it's the one on screen
		  hooks.goTo(id)         open step `id`
		steps.on()               a pack with countries (info.city.countries) in the Hunter style
		steps.shown(id)          is step "where" | "family" | "talent" in the creator now
		steps.done(id)           true / false for a shown spin step (nil: not a step, or not shown)
		steps.missing()          "family" | "talent" | nil: what BE BORN still waits for
		steps.fill(id, options, wide)   draws a step into the options list (the TALENT step
		                         answers its talent card, for QuickStart's refreshTalent)
		steps.district(), steps.country()   the picked birthplace (a lobby: the host's place)
		steps.randomFirst()      a first name from the picked country's lists

	WHERE: a country first (cards with its flag), then one of its cities (Seoul's districts are
	Korea's cities). Each city says how many Gates open there, how its news sounds and which
	guilds are based there. It starts where the last life was born.
	FAMILY: a slot reel spins through the country's names and lands on the server's roll
	(familySpin). A spin uses one of the player's earned rolls; with none left, the first spin
	of this birth in this country is free, so a new life is never stuck. If the family already
	has a name in that country, the player keeps the new one or the old one (familyPick).
	TALENT: the talent this life was dealt stays hidden until it's spun (talentSpin, free); then
	the talent card with its usual rerolls.
]]

local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local Motion = require(script.Parent.Motion)
local Format = require(script.Parent.Format)
local Talent = require(script.Parent.Talent)
local BirthNotes = require(script.Parent.BirthNotes)

local C = Theme.colors
local F = Theme.fonts
local SP = Theme.space
local new = Kit.new

local BirthSteps = {}

local AMBER = Theme.tint.gold
local ROW = 44 -- one name on a reel; three are in sight, the middle one is yours

-- (UiSounds.spin: ticks that slow down with the reel; Motion finds the module the same way)
local uiSounds: any = nil
local function sounds(): any
	if uiSounds == nil then
		local ok, m = pcall(function()
			return require((script.Parent :: any).Parent:FindFirstChild("UiSounds"))
		end)
		uiSounds = if ok and type(m) == "table" then m else false
	end
	return if uiSounds then uiSounds else nil
end

local function clear(frame: Instance)
	for _, child in frame:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

local function popIn(inst: GuiObject, index: number)
	local scale = new("UIScale", { Scale = 0.85, Parent = inst })
	task.delay(math.min(index, 20) * 0.015, function()
		if scale.Parent then
			Kit.tween(scale, 0.18, { Scale = 1 }, Enum.EasingStyle.Back)
		end
	end)
	return scale
end

local function rgb(c: any, fallback: Color3): Color3
	if c == nil then
		return fallback
	end
	local ok, col = pcall(Theme.rgb, c)
	return if ok and col then col else fallback
end

-- a flag: three stripes in the country's colours (UI/Lobby shows them too)
local function flag(c: any, w: number, h: number): Frame
	local f = new("Frame", { Name = "Flag", BackgroundColor3 = C.panelHi, BorderSizePixel = 0, Size = UDim2.fromOffset(w, h), ClipsDescendants = true }, { Kit.corner(3) })
	local vert = c.flagDir == "v"
	for i, col in c.flag or {} do
		new("Frame", {
			BackgroundColor3 = rgb(col, C.panelHi),
			BorderSizePixel = 0,
			Position = if vert then UDim2.fromScale((i - 1) / 3, 0) else UDim2.fromScale(0, (i - 1) / 3),
			Size = if vert then UDim2.fromScale(1 / 3, 1) else UDim2.fromScale(1, 1 / 3),
			Parent = f,
		})
	end
	-- (a disc over the stripes: Japan's sun, Korea's red and blue, Brazil's globe...)
	local dot = c.dot
	if type(dot) == "table" and type(dot.colors) == "table" and #dot.colors > 0 then
		local d = math.max(4, math.floor(h * (dot.size or 0.5)))
		local disc = new("Frame", {
			Name = "Disc",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(dot.x or 0.5, dot.y or 0.5),
			Size = UDim2.fromOffset(d, d),
			BackgroundColor3 = if #dot.colors > 1 then Color3.new(1, 1, 1) else rgb(dot.colors[1], C.text),
			BorderSizePixel = 0,
			Parent = f,
		}, { Kit.round() })
		if #dot.colors > 1 then
			local a, b = rgb(dot.colors[1], C.text), rgb(dot.colors[2], C.text)
			new("UIGradient", {
				Rotation = 90,
				Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, a), ColorSequenceKeypoint.new(0.5, a), ColorSequenceKeypoint.new(0.501, b), ColorSequenceKeypoint.new(1, b) }),
				Parent = disc,
			})
		end
	end
	Kit.stroke(Color3.new(1, 1, 1), 1, 0.7).Parent = f
	return f
end
BirthSteps.flag = flag

-- a city's guilds by name, without "the" ("the Kurogane Guild" -> "Kurogane Guild")
local function guildNames(list: { string }): { string }
	local out = {}
	for _, n in list do
		local bare = string.gsub(n, "^[Tt]he ", "")
		table.insert(out, bare)
	end
	return out
end

-- how many Gates: few is calm, lots is a warning
local function gateColor(word: string?): Color3
	local w = string.lower(word or "")
	if string.find(w, "^lots") then
		return C.crimsonHi
	elseif string.find(w, "^some") then
		return AMBER
	end
	return C.good
end

-- ── the slot reel ───────────────────────────────────────────────────────────
-- Three rows in sight; the middle one, in its band, is what you get. Over the band, once a
-- spin has landed, the tier's name.
local function reel(parent: Instance, name: string, order: number, captionText: string?)
	local frame = new("Frame", {
		Name = name,
		BackgroundColor3 = C.panelLo,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, ROW * 3),
		ClipsDescendants = true,
		LayoutOrder = order,
		Parent = parent,
	}, { Kit.corner(10) })
	local stroke = Kit.stroke(C.accent, 1, 0.5)
	stroke.Parent = frame
	local band = new("Frame", {
		Name = "Band",
		BackgroundColor3 = C.accent,
		BackgroundTransparency = 0.86,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, ROW),
		Size = UDim2.new(1, 0, 0, ROW),
		Parent = frame,
	})
	local edges = {}
	for i, y in { 0, 1 } do
		edges[i] = new("Frame", {
			BackgroundColor3 = C.accent,
			BackgroundTransparency = 0.3,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0, y),
			Position = UDim2.fromScale(0, y),
			Size = UDim2.new(1, 0, 0, 2),
			Parent = band,
		})
	end
	local strip = new("Frame", { Name = "Strip", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, ROW), ZIndex = 2, Parent = frame })
	-- the top and bottom rows fade into the dark
	for _, top in { true, false } do
		new("Frame", {
			Name = if top then "FadeTop" else "FadeBottom",
			BackgroundColor3 = C.panelLo,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(0, if top then 0 else ROW * 2),
			Size = UDim2.new(1, 0, 0, ROW),
			ZIndex = 3,
			Parent = frame,
		}, {
			new("UIGradient", {
				Rotation = 90,
				Transparency = if top
					then NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 0.85) })
					else NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.85), NumberSequenceKeypoint.new(1, 0.15) }),
			}),
		})
	end
	-- once a spin lands: what it is over the band ("your family name"), its tier under it
	local caption = new("TextLabel", {
		Name = "Caption",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(12, 14),
		Size = UDim2.new(1, -24, 0, 18),
		Text = string.upper(captionText or ""),
		FontFace = F.displayMed,
		TextSize = 12,
		TextColor3 = C.sub,
		Visible = false,
		ZIndex = 4,
		Parent = frame,
	})
	local tier = new("TextLabel", {
		Name = "Tier",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(12, ROW * 2 + 10),
		Size = UDim2.new(1, -24, 0, 22),
		Text = "",
		FontFace = F.display,
		TextSize = 17,
		TextColor3 = C.accentHi,
		Visible = false,
		ZIndex = 4,
		Parent = frame,
	})
	local tierScale = new("UIScale", { Parent = tier })

	local api = { frame = frame, stroke = stroke, band = band, tier = tier }
	local rows: { TextLabel } = {}
	local function setRows(list: { any })
		for _, r in rows do
			r:Destroy()
		end
		rows = {}
		for i, it in list do
			rows[i] = new("TextLabel", {
				Name = "Row",
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(12, (i - 1) * ROW),
				Size = UDim2.new(1, -24, 0, ROW),
				Text = Format.escape(string.upper(it.text or "")),
				RichText = true,
				FontFace = F.title,
				TextScaled = true,
				TextColor3 = it.color or C.text,
				TextTransparency = 0.25,
				ZIndex = 2,
				Parent = strip,
			}, { new("UITextSizeConstraint", { MaxTextSize = 34, MinTextSize = 14 }), new("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4) }) })
		end
		strip.Size = UDim2.new(1, 0, 0, ROW * math.max(1, #list))
	end
	local function at(i: number): UDim2
		return UDim2.fromOffset(0, ROW - (i - 1) * ROW)
	end
	-- row i in the band, lit; `alone`: the rows around it hidden (a landed name stands alone)
	function api.focus(i: number, alone: boolean?)
		for k, r in rows do
			r.Visible = if alone then k == i else math.abs(k - i) <= 1
			r.TextTransparency = if k == i then 0 else 0.55
		end
	end
	-- still: `list` with row i in the band
	function api.show(list: { any }, i: number, alone: boolean?)
		setRows(list)
		strip.Position = at(i)
		api.focus(i, alone)
	end
	-- the tier's name over the band, in its colour (pop: it lands with a bump)
	function api.mark(text: string?, color: Color3, pop: boolean?)
		tier.Text = string.upper(text or "")
		tier.TextColor3 = color
		tier.Visible = text ~= nil and text ~= ""
		caption.Visible = caption.Text ~= ""
		stroke.Color = color
		stroke.Transparency = 0
		stroke.Thickness = 2
		band.BackgroundColor3 = color
		for _, e in edges do
			e.BackgroundColor3 = color
		end
		if pop then
			tierScale.Scale = 1.8
			Kit.tween(tierScale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
		end
	end
	-- spin through `list` and land on row `land`, then done()
	function api.spin(list: { any }, land: number, duration: number, done: () -> ())
		setRows(list)
		tier.Visible = false
		caption.Visible = false
		for _, r in rows do
			r.Visible = true
			r.TextTransparency = 0.25
		end
		strip.Position = at(1)
		local t = if Motion.reduced() then 0.35 else duration
		Kit.tween(strip, t, { Position = at(land) }, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
		local s = sounds()
		if s and s.spin then
			pcall(s.spin, t, { win = false })
		else
			Motion.sound("tick")
		end
		task.delay(t + 0.05, function()
			if Kit.alive(frame) then
				strip.Position = at(land)
				api.focus(land, true)
			end
			done()
		end)
	end
	return api
end

-- ── the steps ───────────────────────────────────────────────────────────────
function BirthSteps.new(ctx, hooks)
	local api = {}
	local pickDistrict: string? = nil
	local pickCountry: string? = nil
	local spinning = false

	local function sfx(name: string)
		if hooks and hooks.sfx then
			hooks.sfx(name)
		end
	end
	local function changed()
		if hooks and hooks.changed then
			hooks.changed()
		end
	end
	local function city()
		return ctx.info and ctx.info.city
	end
	local function countries(): { any }
		local c = city()
		return (c and c.countries) or {}
	end
	local function countryById(id: string?): any
		for _, c in countries() do
			if c.id == id then
				return c
			end
		end
		return nil
	end
	local function districtById(id: string?): any
		local c = city()
		for _, d in (c and c.districts) or {} do
			if d.id == id then
				return d
			end
		end
		return nil
	end
	-- Keep district IDs and old lives intact. New countries fall back to their full list.
	local featured: {[string]: boolean} = {
		seoul_gangnam=true, busan=true, jeju=true, tokyo=true, osaka=true, new_york=true,
		us_west=true, beijing=true, mumbai=true, london=true, paris=true, berlin=true,
		moscow=true, sao_paulo=true, toronto=true,
	}
	local function citiesOf(country: string?): { any }
		local out = {}
		local c = city()
		for _, d in (c and c.districts) or {} do
			if d.country == country then
				table.insert(out, d)
			end
		end
		local shortlist = {}
		for _, place in out do
			if featured[place.id] then table.insert(shortlist, place) end
		end
		return if #shortlist > 0 then shortlist else out
	end
	local function surnames(): any
		return ctx.state and ctx.state.surnames
	end
	local function lobby(): any
		return ctx.state and ctx.state.together and ctx.state.crew and ctx.state.crew.lobby or nil
	end

	function api.on(): boolean
		local sn = surnames()
		return Theme.isHunter() and #countries() > 0 and type(sn) == "table" and type(sn.birth) == "table"
	end

	-- the place starts where the last life was born, else the family's country's first city
	local function ensure()
		if pickDistrict and districtById(pickDistrict) then
			return
		end
		local life = ctx.state and ctx.state.life
		local d = life and life.born and districtById(life.born.district)
		if d and not featured[d.id] then d = citiesOf(d.country)[1] end
		if not d then
			local sn = surnames()
			local home = (sn and sn.country) or "korea"
			d = citiesOf(home)[1] or citiesOf("korea")[1]
			if not d then
				local c = city()
				d = c and c.districts and c.districts[1]
			end
		end
		if d then
			pickDistrict = d.id
			pickCountry = d.country
		end
	end

	function api.district(): string?
		if ctx.state and ctx.state.together then
			return nil
		end
		ensure()
		return pickDistrict
	end
	function api.country(): string?
		if ctx.state and ctx.state.together then
			-- (a lobby: the host picks the place; until they do, the country isn't known)
			local l = lobby()
			local d = l and districtById(l.district)
			return d and d.country
		end
		ensure()
		return pickCountry
	end

	local function familySpun(): boolean
		local c = api.country()
		local sn = surnames()
		local birth = sn and sn.birth
		return c ~= nil and birth ~= nil and birth.spins ~= nil and birth.spins[c] ~= nil
	end
	local function talentSpun(): boolean
		local st = ctx.state and ctx.state.talent
		return st ~= nil and st.spun == true
	end

	function api.shown(id: string): boolean
		if not api.on() then
			return false
		end
		if id == "where" then
			return not (ctx.state and ctx.state.together)
		elseif id == "family" then
			return api.country() ~= nil
		elseif id == "talent" then
			return ctx.state ~= nil and ctx.state.talent ~= nil
		end
		return false
	end
	function api.done(id: string): boolean?
		if (id ~= "family" and id ~= "talent") or not api.shown(id) then
			return nil
		end
		return if id == "family" then familySpun() else talentSpun()
	end
	function api.missing(): string?
		if api.done("family") == false then
			return "family"
		end
		if api.done("talent") == false then
			return "talent"
		end
		return nil
	end

	function api.randomFirst(): string?
		local c = countryById(api.country() or "korea")
		local list = {}
		for _, n in (c and c.first and c.first.m) or {} do
			table.insert(list, n)
		end
		for _, n in (c and c.first and c.first.f) or {} do
			table.insert(list, n)
		end
		if #list == 0 then
			return nil
		end
		return list[math.random(1, #list)]
	end

	local function heading(parent: Instance, text: string, order: number)
		return Kit.caps({ Text = text, FontFace = F.displayMed, TextSize = 12, TextColor3 = C.sub, LayoutOrder = order, Parent = parent })
	end
	local function say(parent: Instance, text: string, order: number, name: string?)
		return Kit.text({ Name = name or "Say", Text = text, FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.sub, LayoutOrder = order, Parent = parent })
	end
	local function nextButton(parent: Instance, order: number, text: string, id: string)
		Kit.button({
			name = "NextStep",
			text = text,
			style = "ghost",
			size = UDim2.new(1, 0, 0, 40),
			order = order,
			textSize = 14,
			parent = parent,
			onClick = function()
				if hooks and hooks.goTo then
					hooks.goTo(id)
				end
			end,
		})
	end

	-- (a phone: after a country tap its cities sit below the fold, so the list slides down to
	-- the country's line; nothing moves when they already show)
	local function bringIntoView(sc: any, name: string)
		task.delay(0.05, function()
			local item = Kit.alive(sc) and sc:FindFirstChild(name)
			if not item then
				return
			end
			local top = item.AbsolutePosition.Y - sc.AbsolutePosition.Y + sc.CanvasPosition.Y
			if top + 120 <= sc.CanvasPosition.Y + sc.AbsoluteSize.Y then
				return
			end
			Kit.tween(sc, 0.35, { CanvasPosition = Vector2.new(0, math.max(0, top - SP.s)) })
		end)
	end

	-- ── WHERE ──
	local function fillWhere(options: Instance, wide: boolean)
		ensure()
		heading(options, "Where you're born", 1)
		say(options, "Pick a country, then a city. Your family and the people you meet come from there.", 2)
		-- (every country is a card of its own, placed by hand: rows of 4 on a wide screen, 3 on
		-- a phone, the frame exactly as tall as its rows. Nothing waits on a layout to size it,
		-- and one card that fails to draw can't take the others with it.)
		local list = countries()
		local cols = if wide then 4 else 3
		local CELL_H, GAP = 58, SP.s
		local rows = math.max(1, math.ceil(#list / cols))
		local grid = new("Frame", {
			Name = "Countries",
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, rows * CELL_H + (rows - 1) * GAP),
			LayoutOrder = 3,
			Parent = options,
		})
		local cellW = -(cols - 1) * GAP / cols
		for i, c in list do
			local col, row = (i - 1) % cols, (i - 1) // cols
			local ok, err = pcall(function()
				local on = c.id == pickCountry
				local b = new("TextButton", {
					Name = "Country_" .. c.id,
					AutoButtonColor = false,
					BackgroundColor3 = if on then C.panelHi else C.panelLo,
					BorderSizePixel = 0,
					Position = UDim2.new(col / cols, col * (GAP + cellW), 0, row * (CELL_H + GAP)),
					Size = UDim2.new(1 / cols, cellW, 0, CELL_H),
					Text = "",
					LayoutOrder = i,
					Parent = grid,
				}, { Kit.corner(8) })
				Kit.stroke(if on then C.accentHi else C.stroke, if on then 2 else 1, if on then 0 else 0.35).Parent = b
				local fl = flag(c, 30, 20)
				fl.AnchorPoint = Vector2.new(0.5, 0)
				fl.Position = UDim2.new(0.5, 0, 0, 9)
				fl.Parent = b
				new("TextLabel", {
					Name = "CountryName",
					BackgroundTransparency = 1,
					Position = UDim2.new(0, 4, 0, 33),
					Size = UDim2.new(1, -8, 0, 18),
					Text = string.upper(c.short or c.name or c.id),
					FontFace = F.display,
					TextSize = 13,
					TextScaled = false,
					TextTruncate = Enum.TextTruncate.AtEnd,
					TextColor3 = if on then C.accentHi else C.text,
					Parent = b,
				})
				local scale = popIn(b, i)
				Motion.attach(b, { press = 0.95 })
				b.Activated:Connect(function()
					if pickCountry == c.id then
						return
					end
					local first = citiesOf(c.id)[1]
					if not first then
						ctx.toast("No cities in " .. tostring(c.name or c.id) .. " yet.")
						return
					end
					local hadSpin = familySpun()
					pickCountry = c.id
					pickDistrict = first.id
					sfx("click")
					scale.Scale = 0.9
					if hadSpin and not familySpun() then
						ctx.toast("New country, new family names. Spin your family name again.")
					end
					changed()
					if hooks and hooks.refill then
						hooks.refill("where")
					end
					bringIntoView(options, "CountryLine")
				end)
			end)
			if not ok then
				warn("[BitLeveling] a country card failed to draw (" .. tostring(c.id) .. "): " .. tostring(err))
			end
		end
		local cur = countryById(pickCountry)
		if cur then
			Kit.text({
				Name = "CountryLine",
				Text = Format.color(Format.escape(string.upper(cur.name or "")), C.accentHi) .. "  ·  " .. Format.escape(cur.line or ""),
				FontFace = F.uiMedium,
				TextSize = 13,
				TextColor3 = C.text,
				LayoutOrder = 4,
				Parent = options,
			})
		end
		heading(options, "Pick a city", 5)
		local cards = {}
		local function paintCities()
			for _, card in cards do
				local on = card.id == pickDistrict
				card.button.BackgroundColor3 = if on then C.panelHi else C.panelLo
				card.stroke.Color = if on then C.accentHi else C.stroke
				card.stroke.Thickness = if on then 2 else 1
				card.stroke.Transparency = if on then 0 else 0.35
				card.label.Text = (if on then "> " else "") .. card.title
				card.label.TextColor3 = if on then C.accentHi else C.text
			end
		end
		for i, d in citiesOf(pickCountry) do
			local on = d.id == pickDistrict
			local b = new("TextButton", {
				Name = "City_" .. d.id,
				AutoButtonColor = false,
				BackgroundColor3 = if on then C.panelHi else C.panelLo,
				BorderSizePixel = 0,
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				Text = "",
				LayoutOrder = 5 + i,
				Parent = options,
			}, { Kit.corner(8), Kit.padding(10, 12, 10, 14), Kit.list(3) })
			local stroke = Kit.stroke(if on then C.accentHi else C.stroke, if on then 2 else 1, if on then 0 else 0.35)
			stroke.Parent = b
			local title = Format.escape(string.upper(d.name or d.id))
			local label = Kit.text({ Name = "CityName", Text = (if on then "> " else "") .. title, FontFace = F.display, TextSize = 17, TextColor3 = if on then C.accentHi else C.text, LayoutOrder = 1, Parent = b })
			table.insert(cards, { id = d.id, button = b, stroke = stroke, label = label, title = title })
			if d.short and d.short ~= "" then
				Kit.text({ Name = "CityLine", Text = Format.escape(d.short), FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.sub, LayoutOrder = 2, Parent = b })
			end
			local tags = {}
			if d.gateWord then
				table.insert(tags, Format.color(string.upper(d.gateWord), gateColor(d.gateWord)))
			end
			if d.toneWord then
				table.insert(tags, Format.color(string.upper(d.toneWord .. " news"), C.faint))
			end
			if #tags > 0 then
				Kit.text({ Name = "CityTags", Text = table.concat(tags, "  ·  "), FontFace = F.display, TextSize = 12, LayoutOrder = 3, Parent = b })
			end
			if type(d.guilds) == "table" and #d.guilds > 0 then
				Kit.text({ Name = "CityGuilds", Text = Format.color("Guilds here:", C.faint) .. " " .. Format.escape(table.concat(guildNames(d.guilds), ", ")), FontFace = F.ui, TextSize = 12, TextColor3 = C.sub, LayoutOrder = 4, Parent = b })
			end
			local scale = popIn(b, i)
			Motion.attach(b, { press = 0.97 })
			b.Activated:Connect(function()
				if pickDistrict == d.id then
					return
				end
				pickDistrict = d.id
				pickCountry = d.country
				sfx("click")
				scale.Scale = 0.95
				Kit.tween(scale, 0.18, { Scale = 1 }, Enum.EasingStyle.Back)
				changed()
				paintCities()
			end)
		end
		nextButton(options, 99, if familySpun() then "Next: your look" else "Next: spin your family name", if familySpun() then "body" else "family")
	end

	-- ── FAMILY ──
	local function tierRank(tierId: string?): number
		local sn = surnames()
		for i, t in (sn and sn.tiers) or {} do
			if t.id == tierId then
				return i
			end
		end
		return 1
	end

	local function fillFamily(options: Instance, _wide: boolean)
		local cid = api.country()
		local c = countryById(cid)
		local head = new("Frame", { Name = "FamilyHead", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 20), LayoutOrder = 1, Parent = options })
		if c then
			local fl = flag(c, 27, 18)
			fl.Position = UDim2.fromOffset(0, 1)
			fl.Parent = head
		end
		Kit.caps({
			Text = "Family names from " .. ((c and c.name) or "your country"),
			Position = UDim2.fromOffset(if c then 36 else 0, 2),
			Size = UDim2.new(1, if c then -36 else 0, 0, 16),
			FontFace = F.displayMed,
			TextSize = 12,
			TextColor3 = C.sub,
			Parent = head,
		})
		say(options, "Spin to find your family name. Rare names are old Hunter families with a perk.", 2)
		local slot = reel(options, "FamilySlot", 3, "Your family name")
		local below = new("Frame", { Name = "FamilyBelow", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 4, Parent = options }, { Kit.list(SP.m) })
		local others = (c and c.last) or {}
		local function other(k: number): string
			return if #others > 0 then others[((k - 1) % #others) + 1] else "?"
		end

		local drawBelow -- forward
		local function still()
			local sn = surnames()
			local sp = sn and sn.birth and sn.birth.spins and sn.birth.spins[cid or ""]
			if sp and sp.rolled then
				local color = rgb(sp.rolled.color, C.accentHi)
				slot.show({ { text = sp.rolled.name, color = color } }, 1, true)
				slot.mark(sp.rolled.tierName, color, false)
			else
				slot.show({ { text = other(1), color = C.faint }, { text = "?", color = C.accentHi }, { text = other(2), color = C.faint } }, 2)
			end
		end

		local function land(rolled: any)
			local color = rgb(rolled.color, C.accentHi)
			local rank = tierRank(rolled.tier)
			slot.mark(rolled.tierName, color, true)
			Motion.sound("spinWin")
			if rank >= 3 then
				task.delay(0.15, function()
					Motion.sound(if rank >= 5 then "slam" else "shimmer")
				end)
			end
			if rank >= 4 then
				Kit.shake(slot.frame, if rank >= 5 then 8 else 4, 0.3)
			end
			if rank >= 5 and ctx.celebrate then
				ctx.celebrate(string.upper(rolled.tierName or "Rare") .. " NAME", rolled.name, color)
			end
		end

		local function spin(setLoading: any)
			if spinning or not cid then
				return
			end
			spinning = true
			if setLoading then
				setLoading(true)
			end
			ctx.actions.familySpin(cid, function(res)
				if not (res and res.ok and res.rolled) then
					spinning = false
					if Kit.alive(below) then
						drawBelow()
					end
					return
				end
				if not Kit.alive(slot.frame) then
					spinning = false
					changed()
					return
				end
				local list = {}
				for _, it in res.reel or {} do
					table.insert(list, { text = it.name, color = rgb(it.color, C.text) })
				end
				while #list < 12 do
					table.insert(list, { text = other(#list + 3), color = C.sub })
				end
				local color = rgb(res.rolled.color, C.accentHi)
				table.insert(list, { text = res.rolled.name, color = color })
				local landAt = #list
				table.insert(list, { text = other(landAt), color = C.sub })
				slot.spin(list, landAt, 2.1, function()
					spinning = false
					if Kit.alive(slot.frame) then
						land(res.rolled)
					end
					changed()
					if Kit.alive(below) then
						drawBelow(true)
					end
				end)
			end)
		end

		-- which name a life carries, when the family already had one here
		local function carryCard(row: Instance, which: string, s: any, on: boolean, caption: string, order: number)
			local color = rgb(s.color, C.text)
			local b = new("TextButton", {
				Name = "Carry_" .. which,
				AutoButtonColor = false,
				BackgroundColor3 = if on then C.panelHi else C.panelLo,
				BorderSizePixel = 0,
				Size = UDim2.new(0.5, -SP.xs, 1, 0),
				Text = "",
				LayoutOrder = order,
				Parent = row,
			}, { Kit.corner(8) })
			Kit.stroke(if on then color else C.stroke, if on then 2 else 1, if on then 0 else 0.35).Parent = b
			new("TextLabel", {
				Name = "Caption",
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(10, 7),
				Size = UDim2.new(1, -20, 0, 14),
				Text = string.upper((if on then "> " else "") .. caption),
				FontFace = F.display,
				TextSize = 12,
				TextColor3 = if on then C.text else C.faint,
				TextXAlignment = Enum.TextXAlignment.Left,
				Parent = b,
			})
			new("TextLabel", {
				Name = "CarryName",
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(10, 24),
				Size = UDim2.new(1, -20, 0, 22),
				Text = Format.escape(string.upper(s.name or "")),
				FontFace = F.title,
				TextScaled = true,
				TextColor3 = color,
				TextXAlignment = Enum.TextXAlignment.Left,
				Parent = b,
			}, { new("UITextSizeConstraint", { MaxTextSize = 17, MinTextSize = 12 }) })
			new("TextLabel", {
				Name = "CarryTier",
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(10, 48),
				Size = UDim2.new(1, -20, 0, 14),
				Text = string.upper(s.tierName or ""),
				FontFace = F.displayMed,
				TextSize = 12,
				TextColor3 = color,
				TextXAlignment = Enum.TextXAlignment.Left,
				Parent = b,
			})
			Motion.attach(b, { press = 0.96 })
			b.Activated:Connect(function()
				if on or not cid then
					return
				end
				sfx("click")
				ctx.actions.familyPick(cid, which, function(res)
					if res and res.ok and Kit.alive(below) then
						drawBelow()
						changed()
					end
				end)
			end)
		end

		function drawBelow(fresh: boolean?)
			clear(below)
			local sn = surnames() or {}
			local birth = sn.birth or {}
			local sp = birth.spins and birth.spins[cid or ""]
			local old = birth.family and birth.family[cid or ""]
			local rolls = sn.rolls or 0
			local freeLeft = rolls <= 0 and not (birth.freeUsed and birth.freeUsed[cid or ""])
			local n = 0
			local function o(): number
				n += 1
				return n
			end
			if sp and sp.rolled then
				local r = sp.rolled
				local color = rgb(r.color, C.accentHi)
				local card = new("Frame", {
					Name = "FamilyResult",
					BackgroundColor3 = C.panelLo,
					BorderSizePixel = 0,
					Size = UDim2.new(1, 0, 0, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					LayoutOrder = o(),
					Parent = below,
				}, { Kit.corner(8), Kit.padding(10, 12, 10, 12), Kit.list(SP.xs) })
				Kit.stroke(color, 1, 0.4).Parent = card
				local h = r.house
				Kit.text({
					Name = "ResultTier",
					Text = Format.color(Format.escape(string.upper(r.name)), color) .. "  ·  " .. Format.color(string.upper(if h and h.kind then h.kind else (r.tierName or "")), C.faint),
					FontFace = F.display,
					TextSize = 13,
					LayoutOrder = 1,
					Parent = card,
				})
				if h then
					if h.motto then
						Kit.text({ Name = "Motto", Text = "“" .. Format.escape(h.motto) .. "”", FontFace = F.serifItalic, TextSize = 14, TextColor3 = C.text, LayoutOrder = 2, Parent = card })
					end
					if h.lore then
						Kit.text({ Name = "Lore", Text = Format.escape(h.lore), FontFace = F.serif, TextSize = 13, TextColor3 = C.sub, LayoutOrder = 3, Parent = card })
					end
					if h.perk then
						Kit.text({ Name = "Perk", Text = Format.color("PERK", C.faint) .. "  ·  " .. Format.color(Format.escape(h.perk), C.accentHi) .. ": " .. Format.escape(h.perkText or ""), FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.text, LayoutOrder = 4, Parent = card })
					end
				elseif r.flavor then
					Kit.text({ Name = "Flavor", Text = Format.escape(r.flavor), FontFace = F.serifItalic, TextSize = 13, TextColor3 = C.sub, LayoutOrder = 2, Parent = card })
				end
				if fresh then
					popIn(card, 1)
				end
				if old and old.name ~= r.name then
					heading(below, "Which name do you carry?", o())
					local row = new("Frame", { Name = "FamilyCarry", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 68), LayoutOrder = o(), Parent = below }, {
						Kit.list(SP.s, Enum.FillDirection.Horizontal),
					})
					carryCard(row, "new", r, sp.pick ~= "old", "New name", 1)
					carryCard(row, "old", old, sp.pick == "old", "Your family's", 2)
				end
			end
			-- the spin
			local label, note
			if rolls > 0 then
				label = string.format(if sp then "Spin again (%d left)" else "Spin (%d left)", rolls)
				note = "A spin uses one of your family name rolls. You earn more by playing."
			elseif freeLeft then
				label = "Free spin"
				note = "You're out of rolls, so this spin is free."
			elseif not sp then
				label = "No spins left"
				note = "You get more rolls by playing."
			end
			if label then
				local btn, setEnabled, setLoading
				btn, setEnabled, setLoading = Kit.button({
					name = "FamilySpin",
					text = label,
					style = if sp then "secondary" else "primary",
					size = UDim2.new(1, 0, 0, 48),
					order = o(),
					textSize = 17,
					enabled = rolls > 0 or freeLeft,
					onClick = function()
						spin(setLoading)
					end,
				})
				btn:SetAttribute("UiSound", "none")
				btn.Parent = below
				local _ = setEnabled
			else
				note = "No more spins for now. You earn rolls by playing."
			end
			say(below, note, o(), "SpinNote")
			-- the odds, and the guarantee (free spins don't count toward it)
			local parts = {}
			for _, t in sn.tiers or {} do
				table.insert(parts, Format.color(Format.escape(t.name) .. " " .. (if t.odds >= 10 then string.format("%d%%", math.floor(t.odds + 0.5)) else string.format("%.1f%%", t.odds)), rgb(t.color, C.sub)))
			end
			if #parts > 0 then
				heading(below, "The odds", o())
				Kit.text({ Name = "FamilyOdds", Text = table.concat(parts, "  ·  "), FontFace = F.uiMedium, TextSize = 12, LineHeight = 1.25, TextColor3 = C.sub, LayoutOrder = o(), Parent = below })
			end
			if sn.pityAt and sn.pityTier and rolls > 0 then
				local left = math.max(1, sn.pityAt - (sn.pity or 0))
				Kit.text({ Name = "FamilyPity", Text = string.format("%s or better within %d %s.", Format.escape(sn.pityTier), left, if left == 1 then "spin" else "spins"), FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.strange, LayoutOrder = o(), Parent = below })
			end
			if sp then
				nextButton(below, o(), "Next: your look", "body")
			end
		end

		still()
		drawBelow()
	end

	-- ── TALENT ──
	local function talentTierColor(tierId: string?): Color3
		for _, t in (ctx.info and ctx.info.talentTiers) or {} do
			if t.id == tierId and t.color then
				return rgb(t.color, C.sub)
			end
		end
		return C.sub
	end
	local function talentPool(): { any }
		local out = {}
		for _, t in (ctx.info and ctx.info.traits) or {} do
			if type(t) == "table" and t.talent and t.name then
				table.insert(out, t)
			end
		end
		return out
	end

	local function fillTalent(options: Instance, _wide: boolean): any
		local st = ctx.state and ctx.state.talent
		if not st then
			return nil
		end
		if not st.spun then
			heading(options, "Your talent", 1) -- (once spun, the card says it itself)
		end
		if st.spun then
			local card = Talent.card(ctx, options, 2)
			say(options, "Your class makes matching talents more likely when you reroll.", 3)
			BirthNotes.talents(ctx, options, { order = 4 })
			return card
		end
		say(options, "Every life is born with one talent. Spin to see yours. Rare ones are much stronger.", 2)
		local slot = reel(options, "TalentSlot", 3, "Your talent")
		local pool = talentPool()
		local function anyTalent(): any
			return if #pool > 0 then pool[math.random(1, #pool)] else { name = "?", talent = nil }
		end
		local a, b = anyTalent(), anyTalent()
		slot.show({ { text = a.name, color = C.faint }, { text = "?", color = C.accentHi }, { text = b.name, color = C.faint } }, 2)
		local below = new("Frame", { Name = "TalentBelow", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 4, Parent = options }, { Kit.list(SP.m) })
		local btn, setEnabled, setLoading
		btn, setEnabled, setLoading = Kit.button({
			name = "TalentSpin",
			text = "Spin your talent",
			style = "primary",
			size = UDim2.new(1, 0, 0, 48),
			order = 1,
			textSize = 17,
			onClick = function()
				if spinning then
					return
				end
				spinning = true
				setLoading(true)
				ctx.actions.talentSpin(function(res)
					local rolled = res and res.ok and res.rolled
					if not rolled then
						spinning = false
						if Kit.alive(btn) then
							setLoading(false)
						end
						return
					end
					if not Kit.alive(slot.frame) then
						spinning = false
						changed()
						return
					end
					local list = {}
					for _ = 1, 14 do
						local t = anyTalent()
						table.insert(list, { text = t.name, color = talentTierColor(t.talent) })
					end
					local color = rgb(rolled.color, talentTierColor(rolled.tier))
					table.insert(list, { text = rolled.name, color = color })
					local landAt = #list
					local t = anyTalent()
					table.insert(list, { text = t.name, color = talentTierColor(t.talent) })
					slot.spin(list, landAt, 2.3, function()
						spinning = false
						changed()
						if not Kit.alive(slot.frame) then
							return
						end
						local rank = rolled.rank or 1
						slot.mark(rolled.tierName, color, true)
						Motion.sound("spinWin")
						if rank >= 3 then
							task.delay(0.15, function()
								Motion.sound(if rank >= 5 then "slam" else "shimmer")
							end)
						end
						if rank >= 4 then
							Kit.shake(slot.frame, if rank >= 5 then 8 else 4, 0.3)
						end
						if rank >= 5 and ctx.celebrate then
							ctx.celebrate(string.upper(rolled.tierName or "Rare") .. " TALENT", rolled.name, color)
						end
						if Kit.alive(below) then
							clear(below)
							say(below, Format.escape(rolled.desc or ""), 1, "TalentLine")
						end
						-- a moment to take it in, then the talent card and its rerolls
						task.delay(1.6, function()
							if hooks and hooks.refill then
								hooks.refill("talent")
							end
						end)
					end)
				end)
			end,
		})
		btn:SetAttribute("UiSound", "none")
		btn.Parent = below
		local _ = setEnabled
		say(below, "It's free. You can still reroll it after.", 2, "SpinNote")
		local parts = {}
		for _, o in st.odds or {} do
			local pct = if o.percent >= 10 then string.format("%d%%", math.floor(o.percent + 0.5)) else string.format("%.1f%%", o.percent)
			table.insert(parts, Format.color(Format.escape(o.name) .. " " .. pct, rgb(o.color, C.sub)))
		end
		if #parts > 0 then
			heading(below, "The odds", 3)
			Kit.text({ Name = "TalentOdds", Text = table.concat(parts, "  ·  "), FontFace = F.uiMedium, TextSize = 12, LineHeight = 1.25, TextColor3 = C.sub, LayoutOrder = 4, Parent = below })
		end
		return nil
	end

	function api.fill(id: string, options: Instance, wide: boolean): any
		if id == "where" then
			fillWhere(options, wide)
		elseif id == "family" then
			fillFamily(options, wide)
		elseif id == "talent" then
			return fillTalent(options, wide)
		end
		return nil
	end

	return api
end

return BirthSteps
