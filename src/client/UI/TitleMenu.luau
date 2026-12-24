--[[
	THE TITLE SCREEN AND MAIN MENU (BitLeveling): one screen. Your own character stands somewhere
	in the live city (client/TitleStage), the logo (UI/Logo) where the opening left it, one lit
	button, and the rest quiet:

	  CONTINUE        back into the life you're living, who and how old under the word
	  PLAY            (no life yet) the new life page
	  NEW LIFE        how hard the world is, alone or with friends, then CREATE MY CHARACTER
	  WITH FRIENDS    the same page, set to together
	  CITY            (with a life) straight into the live city
	  CHARACTER       your look: the wardrobe in a life, the creator before one
	  along the foot  SLOTS, SPINS, LEGACY, ENDINGS, SETTINGS, INTRO
	A page takes the buttons' place, never the character's; BACK, B or Escape returns. Every part is
	the Kit's (docs/GUI.md). Everything a button does is the app's own action (App passes them in).

		local title = TitleMenu.show(parent, env)   -> { gui, menu(), setLook(look, ap), hide(), showAgain(), destroy() }
		TitleMenu.plain(parent, env)   the same doors with nothing round them (show() broke)
		TitleMenu.waiting(parent, again)   the same screen before your save is here: the logo, why, and
		                                   TRY AGAIN -> { say(text), destroy() }
	A part that breaks never takes the menu with it: the place behind it, the character and the
	drawing each fall back (a plain column of the same buttons last of all).
	env = { OneLook?, look, ap? (who stands there), waitLook? (it's still on its way), direct? (back from the game: the logo is already in its place), hasLife, life?,
	        lifeLine, difficulties = { { id, name, desc } }, difficulty, modes, on = { continue,
	        newLife(difficultyId, modeId), together(difficultyId), slots(slot?, wipe?, lifeId?),
	        character, talentSpin, surnameSpin, walk, endings, legacy, settings, replay } }
]]

local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Logo = require(script.Parent:WaitForChild("Logo"))
local C, F = Theme.colors, Theme.fonts

local TitleMenu = {}

local function optional(find: () -> any): any
	local ok, m = pcall(function()
		return require(find())
	end)
	return if ok and type(m) == "table" then m else nil
end
local Motion = optional(function()
	return script.Parent:FindFirstChild("Motion")
end)
local function sfx(name: string)
	local U = optional(function()
		return (script.Parent :: any).Parent:FindFirstChild("UiSounds")
	end)
	if U then
		pcall(U.play, name)
	end
end

local function make(cls: string, props: any, parent: Instance?): any
	local i = Instance.new(cls)
	for k, v in props do
		(i :: any)[k] = v
	end
	i.Parent = parent
	return i
end
local function tween(o: Instance, t: number, goal: any, style: Enum.EasingStyle?)
	local s = if Motion then Motion.time(t, true) else t
	TweenService:Create(o, TweenInfo.new(s, style or Enum.EasingStyle.Quint, Enum.EasingDirection.Out), goal):Play()
end

-- ── the screen's own size, in the canvas' pixels, and how much to enlarge for a phone's ──
-- (the app draws a phone's canvas at about half size; a button here is never under 44 real pixels)
local function measure(parent: Instance): (Vector2, number)
	local vp = Vector2.new(1280, 720)
	pcall(function()
		local v = workspace.CurrentCamera.ViewportSize
		if v.X > 1 then
			vp = v
		end
	end)
	local w, h = vp.X, vp.Y
	local p: any = parent
	pcall(function()
		if p:IsA("GuiObject") and p.Size.X.Scale == 0 and p.Size.X.Offset > 0 then
			w, h = p.Size.X.Offset, p.Size.Y.Offset
		elseif p.AbsoluteSize.X > 1 then
			w, h = p.AbsoluteSize.X, p.AbsoluteSize.Y
		end
	end)
	local scale = math.clamp(vp.X / w, 0.3, 1.5) -- real pixels in one of the canvas'
	local want = if math.min(vp.X, vp.Y) < 500 then 0.92 else 0.9
	local k = math.clamp(want / scale, 1, 2.2)
	return Vector2.new(w / k, h / k), k
end

-- the real screen, and this layout's pixels in one of its
local function screenSize(E: Vector2): (Vector2, number)
	local vp = E
	pcall(function()
		local v = workspace.CurrentCamera.ViewportSize
		if v.X > 1 then
			vp = v
		end
	end)
	return vp, E.X / vp.X
end

-- who stands there, as client/TitleStage takes it (nil: not known)
local function whoOf(env: any, look: any, ap: any): any
	if type(look) ~= "table" then
		return nil
	end
	local p: any = {}
	if env.OneLook then
		pcall(function()
			for k, v in env.OneLook.opts(ap or { rank = 0 }) do
				p[k] = v
			end
		end)
	end
	p.look = look
	return p
end

-- ── before your save is here ──
function TitleMenu.waiting(parent: Instance, again: () -> ()): any
	local gui = make("Frame", { Name = "BitLevelingTitle", Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.shade, BorderSizePixel = 0, ZIndex = 1 }, parent)
	gui:SetAttribute("Ready", true)
	pcall(function()
		local real = measure(parent)
		local logo = Logo.build(gui, { size = Logo.sizeFor(real), z = 10 })
		logo.frame.AnchorPoint = Vector2.new(0.5, 0.5)
		logo.frame.Position = UDim2.fromScale(0.5, 0.36)
	end)
	local words = make("TextLabel", { Name = "Said", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.new(1, -40, 0, 44), BackgroundTransparency = 1, Text = "Finding your save", TextWrapped = true, FontFace = F.uiMedium, TextSize = 17, TextColor3 = C.sub, ZIndex = 10 }, gui)
	local b = Kit.button({ name = "TryAgain", style = "primary", text = "TRY AGAIN", textSize = 17, size = UDim2.fromOffset(260, 56), position = UDim2.new(0.5, 0, 0.52, 60), anchor = Vector2.new(0.5, 0), zIndex = 10, onClick = function()
		words.Text = "Asking again"
		again()
	end })
	b.Parent = gui
	return {
		gui = gui,
		say = function(text: string)
			if words.Text ~= text then
				words.Text = text
			end
		end,
		destroy = function()
			gui:Destroy()
		end,
	}
end

-- the last way out: the same doors, as plain as can be, if drawing the screen broke
local function plainDoors(gui: Instance, env: any): any
	local on = env.on or {}
	local f = make("Frame", { Name = "Menu", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 5 }, gui)
	make("UIScale", { Name = "Fit" }, f)
	local col = make("Frame", { Name = "Tiles", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(300, 330), ZIndex = 6 }, f)
	local function born()
		if on.newLife then
			on.newLife(env.difficulty, env.modes and env.modes[1] and env.modes[1].id or nil)
		end
	end
	local doors: { any } = { { "Play", "PLAY", born }, { "Tile_FRIENDS", "WITH FRIENDS", function()
		if on.friends then
			on.friends()
		elseif on.together then
			on.together(env.difficulty)
		end
	end }, { "More_SETTINGS", "SETTINGS", on.settings } }
	if env.hasLife then
		doors[1] = { "Tile_NEWLIFE", "NEW LIFE", born }
		table.insert(doors, 1, { "Tile_CONTINUE", "CONTINUE", on.continue })
		table.insert(doors, 2, { "Tile_CITY", "CITY", on.walk })
	end
	for i, d in doors do
		local b = make("TextButton", { Name = d[1], Text = d[2], Position = UDim2.fromOffset(0, (i - 1) * 64), Size = UDim2.new(1, 0, 0, 56), BackgroundColor3 = if i == 1 then C.accent else C.panelHi, BorderSizePixel = 0, FontFace = F.display, TextSize = 17, TextColor3 = if i == 1 then C.onAccent else C.text, ZIndex = 7 }, col)
		b.Activated:Connect(function()
			if d[3] then
				d[3]()
			end
		end)
	end
	return f
end
-- the whole screen as that, when show() itself broke: the same handle, with no place behind it
function TitleMenu.plain(parent: Instance, env: any): any
	local gui = make("Frame", { Name = "BitLevelingTitle", Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.shade, BorderSizePixel = 0, ZIndex = 1 }, parent)
	gui:SetAttribute("Ready", true)
	plainDoors(gui, env)
	return {
		gui = gui,
		menu = function() end,
		setLook = function() end,
		hide = function()
			gui.Visible = false
		end,
		showAgain = function()
			gui.Visible = true
		end,
		destroy = function()
			gui:Destroy()
		end,
	}
end

function TitleMenu.show(parent: Instance, env: any): any
	local on = env.on or {}
	local alive = true
	local gui = make("Frame", { Name = "BitLevelingTitle", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 1 }, parent)
	-- (the dark it comes up from, until the place behind it stands; with no place, it stays)
	local ground = make("Frame", { Name = "Ground", Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.shade, BorderSizePixel = 0, ZIndex = 1 }, gui)
	local StageMod = optional(function()
		return (script.Parent :: any).Parent:FindFirstChild("TitleStage")
	end)
	local stage: any = nil
	if StageMod then
		local ok, s = pcall(StageMod.start, { life = if env.hasLife then env.life else nil, you = whoOf(env, env.look, env.ap), wait = env.waitLook })
		stage = if ok then s else nil
		if not ok then
			warn("[BitLeveling] the title goes on without its place: " .. tostring(s))
		end
	end

	local handle: any = { gui = gui, stage = stage }
	local body: Frame? = nil -- (everything on it: made again when the screen changes shape)
	local pageOpen: string? = nil
	local openPage: (string) -> ()
	local draw: () -> ()
	local closePage: () -> ()
	local first = env.direct ~= true
	local conns: { any } = {}
	local chosenDiff = env.difficulty
	local together = false

	local function focus(b: Instance?)
		pcall(function()
			if b and UserInputService.GamepadEnabled then
				(game:GetService("GuiService") :: any).SelectedObject = b
			end
		end)
	end

	local function compose()
		if body then
			body:Destroy()
		end
		local E, k = measure(parent)
		local tall = E.X < E.Y * 1.1
		local short = E.Y < 560
		local f = make("Frame", { Name = "Menu", BackgroundTransparency = 1, Size = UDim2.fromOffset(E.X, E.Y), ZIndex = 5 }, gui)
		make("UIScale", { Name = "Fit", Scale = k }, f)
		body = f
		local M = if tall then 20 else math.max(28, math.floor(E.X * 0.055))
		local colW = if tall then math.min(460, E.X - 2 * M) else math.clamp(math.floor(E.X * 0.3), 330, 400)
		local colX = if tall then math.floor((E.X - colW) / 2) else M
		-- the words' side, shaded, so they read over any sky
		local shade = make("Frame", { Name = "Shade", Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.shade, BorderSizePixel = 0, ZIndex = 2 }, f)
		make("UIGradient", if tall
			then { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.24, 0.85), NumberSequenceKeypoint.new(0.5, 1), NumberSequenceKeypoint.new(0.68, 0.3), NumberSequenceKeypoint.new(1, 0.04) }) }
			else { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(0.3, 0.5), NumberSequenceKeypoint.new(0.56, 1), NumberSequenceKeypoint.new(1, 1) }) }, shade)
		if not tall then
			local low = make("Frame", { Name = "Low", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0.2), BackgroundColor3 = C.shade, BorderSizePixel = 0, ZIndex = 2 }, f)
			make("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(1, 0.5) }, low)
		end

		-- the logo: in the middle where the opening left it, then to its place
		local real, px = screenSize(E)
		local size = math.floor(Logo.sizeFor(real) * px)
		local logoY = if tall then math.floor(E.Y * 0.075) + 10 elseif short then 24 else math.floor(E.Y * 0.17)
		local logo = Logo.build(f, { size = size, align = if tall then "center" else "left", z = 10 })
		logo.frame.AnchorPoint = if tall then Vector2.new(0.5, 0) else Vector2.zero
		local home = if tall then UDim2.new(0.5, 0, 0, logoY) else UDim2.fromOffset(M - 3, logoY)
		logo.frame.Position = home
		if first then
			logo.frame.Position = UDim2.fromOffset(if tall then E.X / 2 else E.X / 2 - logo.width(real.X / E.X) / 2, E.Y / 2 - size * 0.7)
			logo.line.TextTransparency = 1
			tween(logo.frame, 1.1, { Position = home })
			tween(logo.line, 1.4, { TextTransparency = 0 }, Enum.EasingStyle.Quad)
			first = false
		end
		local under = logoY + math.floor(size * 1.4)

		-- the buttons: everything after the first is quiet
		local bigH, midH, gap = if short then 62 else 74, if short then 44 else 50, 8
		-- (somebody to go back to: MY LIVES is one of the big ones. Nobody yet: a word at the foot)
		local lives = env.hasLife or (env.otherLives or 0) > 0
		local function myLives()
			openPage("slots")
		end
		local more = {
			if lives then { "CHARACTER", on.character } else { "MY LIVES", myLives },
			{ "SPINS", function()
				openPage("spins")
			end },
			{ "LEGACY", on.legacy },
			{ "ENDINGS", on.endings },
			{ "SETTINGS", on.settings },
			{ "INTRO", on.replay },
		}
		local moreH = if tall then 44 * 2 + 6 else 44
		local rows = if env.hasLife then 2 else 1
		local blockH = bigH + gap + rows * (midH + gap)
		local top = if tall then E.Y - 18 - moreH - 10 - blockH elseif short then under + 6 else math.floor(math.max(under + 26, E.Y * 0.44))

		local col = make("Frame", { Name = "Tiles", BackgroundTransparency = 1, Position = UDim2.fromOffset(colX, top), Size = UDim2.fromOffset(colW, blockH), ZIndex = 6 }, f)
		local main = Kit.button({
			name = if env.hasLife then "Tile_CONTINUE" else "Play",
			style = "primary",
			text = if env.hasLife then "CONTINUE" else "PLAY",
			textSize = 28,
			size = UDim2.new(1, 0, 0, bigH),
			corner = 10,
			zIndex = 7,
			sound = "play",
			onClick = function()
				if env.hasLife then
					if on.continue then
						on.continue()
					end
				else
					together = false
					openPage("new")
				end
			end,
		})
		main.Parent = col
		-- (who it is, under the word)
		local sub = if env.hasLife then env.lifeLine else "Start your first life"
		if sub and sub ~= "" then
			main.TextYAlignment = Enum.TextYAlignment.Top
			make("UIPadding", { PaddingTop = UDim.new(0, if short then 7 else 10) }, main)
			make("TextLabel", { Name = "Who", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, if short then -7 else -10), Size = UDim2.new(1, -20, 0, 18), BackgroundTransparency = 1, Text = sub, FontFace = F.uiMedium, TextSize = 14, TextColor3 = C.onAccent, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 8 }, main)
		end
		-- (the "Play with friends" window, where the app has one; else YOUR NEW LIFE, for several)
		local function friends()
			if on.friends then
				on.friends()
			else
				together = true
				openPage("new")
			end
		end
		local mids: { any } = if env.hasLife
			then { { "Tile_NEWLIFE", "NEW LIFE", function()
				together = false
				openPage("new")
			end }, { "Tile_LIVES", "MY LIVES", myLives }, { "Tile_CITY", "CITY", on.walk }, { "Tile_FRIENDS", "WITH FRIENDS", friends } }
			elseif lives then { { "Tile_LIVES", "MY LIVES", myLives }, { "Tile_FRIENDS", "WITH FRIENDS", friends } }
			else { { "Tile_FRIENDS", "WITH FRIENDS", friends }, { "Tile_CREATE", "CHARACTER", on.character } }
		for i, m in mids do
			local b = Kit.button({
				name = m[1],
				text = m[2],
				textSize = 17,
				size = UDim2.new(0.5, -gap / 2, 0, midH),
				position = UDim2.new(if i % 2 == 1 then 0 else 0.5, if i % 2 == 1 then 0 else gap / 2, 0, bigH + gap + math.floor((i - 1) / 2) * (midH + gap)),
				zIndex = 7,
				onClick = function()
					if m[3] then
						m[3]()
					end
				end,
			})
			b.Parent = col
		end
		-- along the foot: a word each, quiet
		local foot = make("Frame", { Name = "More", BackgroundTransparency = 1, Position = if tall then UDim2.fromOffset(colX - 3, E.Y - 18 - moreH) else UDim2.fromOffset(M - 3, E.Y - 44 - (if short then 10 else 22)), Size = UDim2.fromOffset(if tall then colW + 6 else math.min(E.X - 2 * M + 6, #more * 128), moreH), ZIndex = 6 }, f)
		local per = if tall then 3 else #more
		for i, m in more do
			local b = Kit.button({ name = "More_" .. m[1], style = "secondary", text = m[1], textSize = 14, size = UDim2.new(1 / per, -6, 0, 44), position = UDim2.new(((i - 1) % per) / per, 3, 0, math.floor((i - 1) / per) * 50), zIndex = 7, sound = "open", onClick = function()
				if m[2] then
					m[2]()
				end
			end })
			b.Parent = foot
		end

		-- ── a page, in the buttons' place ──
		if pageOpen then
			col:Destroy()
			foot:Destroy()
			local pTop = if tall then math.floor(E.Y * 0.4) elseif short then under else math.floor(math.max(under + 10, E.Y * 0.36))
			local pW = if tall then colW else math.max(colW, 390)
			local card = make("Frame", { Name = "Page", BackgroundColor3 = C.panel, BackgroundTransparency = 0.04, BorderSizePixel = 0, Position = UDim2.fromOffset(colX, pTop), Size = UDim2.fromOffset(pW, E.Y - pTop - (if tall or short then 14 else 40)), ZIndex = 8 }, f)
			Kit.corner(12).Parent = card
			Kit.stroke(C.strokeHi, 1, Kit.KEYLINE).Parent = card
			local back = Kit.button({ name = "Back", style = "ghost", text = "BACK", textSize = 14, size = UDim2.fromOffset(92, 44), position = UDim2.fromOffset(8, 6), zIndex = 10, sound = "back", onClick = function()
				closePage()
			end })
			back.Parent = card
			local TITLES = { new = "YOUR NEW LIFE", slots = "MY LIVES", spins = "SPINS" }
			make("TextLabel", { Name = "Title", BackgroundTransparency = 1, Position = UDim2.fromOffset(104, 6), Size = UDim2.new(1, -208, 0, 44), Text = TITLES[pageOpen] or "", FontFace = F.title, TextSize = 22, TextColor3 = C.text, ZIndex = 10 }, card)
			local needsGo = pageOpen == "new"
			local list = make("ScrollingFrame", { Name = "List", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(14, 56), Size = UDim2.new(1, -28, 1, if needsGo then -56 - 76 else -68), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, ScrollBarImageColor3 = C.stroke, ZIndex = 9 }, card)
			make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, list)
			make("UIPadding", { PaddingRight = UDim.new(0, 8), PaddingLeft = UDim.new(0, 2), PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 8) }, list)
			local function row(o: any): any
				o.parent = list
				o.zIndex = 10
				return Kit.row(o)
			end
			if pageOpen == "new" then
				Kit.segments({ parent = list, order = 1, size = UDim2.new(1, 0, 0, 44), zIndex = 10, items = { { "solo", "On my own" }, { "together", "With friends" } }, at = if together then "together" else "solo", onPick = function(id)
					together = id == "together"
					draw()
				end })
				Kit.section(list, "HOW HARD", 2)
				local diffs = env.difficulties or {}
				chosenDiff = chosenDiff or (diffs[1] and diffs[1].id)
				for i, d in diffs do
					local line = string.match(d.desc or "", "^(.-[%.!?])%s") or d.desc
					row({ name = "World_" .. tostring(d.id), title = d.name or d.id, sub = if line and #line <= 64 then line else nil, selected = d.id == chosenDiff, order = 2 + i, onClick = function()
						chosenDiff = d.id
						draw()
					end })
				end
				local go = Kit.button({ name = "Go", style = "primary", text = "CREATE MY CHARACTER", textSize = 17, size = UDim2.new(1, -28, 0, 56), position = UDim2.new(0, 14, 1, -70), zIndex = 10, sound = "begin", onClick = function()
					if stage then
						stage.surge()
					end
					if together then
						if on.together then
							on.together(chosenDiff)
						end
					elseif on.newLife then
						on.newLife(chosenDiff, env.modes and env.modes[1] and env.modes[1].id or nil)
					end
				end })
				go.Parent = card
				focus(go)
			elseif pageOpen == "spins" then
				row({ name = "TalentSpin", title = "Talent", sub = "What your next life is born good at. Odds first.", open = true, order = 1, onClick = function()
					if on.talentSpin then
						on.talentSpin()
					end
				end })
				row({ name = "NameSpin", title = "Family name", sub = "One roll a life.", open = true, order = 2, onClick = function()
					if on.surnameSpin then
						on.surnameSpin()
					end
				end })
				focus(back)
			elseif pageOpen == "slots" then
				focus(back)
				local res = handle.slotRows
				if not res then
					-- (still on its way, or it didn't come)
					Kit.note(list, if handle.slotMiss then "Your lives didn't come." else "Getting your lives", 0, if handle.slotMiss then C.bad else C.sub)
					if handle.slotMiss then
						row({ name = "SlotsAgain", title = "Try again", open = true, order = 1, onClick = function()
							openPage("slots")
						end })
					end
				end
				for i, label in (res and res.rows) or {} do
					local mine = i == res.active
					-- (who: a name, an age and a rank, and one press goes on with them)
					local who = res.lives and res.lives[tostring(i)]
					local empty = string.find(label, "^Empty") ~= nil
					local what = if empty then "A free place" elseif who then string.format("%s, %d", who.name, who.age) else label
					local under = if empty then "Start a new life here"
						elseif who and not who.alive then "This life is over"
						else (if who and who.rank then who.rank .. "-rank Hunter. " else "") .. (if mine then "Playing now" else "Press to go on")
					-- (their rank, in its colour: a Hunter is known by it. No rank yet: their first letter)
					local letter = if empty then "+" elseif who and who.rank then who.rank else string.upper(string.sub(what, 1, 1))
					local tone = if empty then C.sub elseif who and who.rank then (if Theme.rankIndex(who.rank) then Theme.rankColor(who.rank) else Theme.rankTrim) else C.text
					local badge = make("TextLabel", { Name = "Badge", BackgroundColor3 = C.panel, BorderSizePixel = 0, Size = UDim2.fromOffset(38, 38), Text = letter, FontFace = F.title, TextSize = if #letter > 1 then 14 else 17, TextColor3 = tone })
					Kit.corner(8).Parent = badge
					Kit.stroke(tone, 1.4, 0.35).Parent = badge
					row({ name = "Slot_" .. i, title = what, sub = under, icon = badge, selected = mine and not empty, open = true, order = i * 3, onClick = function()
						if empty then
							-- (the server puts the new life in a free place, and keeps the one you have)
							together = false
							openPage("new")
						elseif mine and env.hasLife and on.continue then
							on.continue()
						else
							on.slots(i)
						end
					end })
					if not mine and not string.find(label, "^Empty") and i <= (res.limit or 0) then
						-- (asked twice: a life is gone for good)
						if handle.wiping == i then
							row({ name = "Keep_" .. i, title = "Keep " .. (if who then who.name else "it"), order = 60 + i * 3 + 1, onClick = function()
								handle.wiping = nil
								draw()
							end })
							local gone = false
							row({ name = "Sure_" .. i, title = "Delete " .. (if who then who.name else "slot " .. i) .. " for good", sub = "This can't be undone", danger = true, order = 60 + i * 3 + 2, onClick = function()
								if gone then
									return
								end
								gone = true
								local r = on.slots(i, label, res.ids and res.ids[tostring(i)])
								handle.wiping = nil
								if not (r and r.ok) then
									handle.note = (r and r.error) or "Try again."
								end
								handle.slotRows = on.slots() or res
								if alive and pageOpen == "slots" then
									draw()
								end
							end })
						else
							row({ name = "Wipe_" .. i, title = "Clear " .. (if who then who.name else "slot " .. i), danger = true, order = 60 + i * 3 + 1, onClick = function()
								handle.wiping = i
								draw()
							end })
						end
					end
				end
				if handle.note then
					Kit.note(list, handle.note, 0, C.bad)
					handle.note = nil
				end
				if res and res.limit == 3 and (res.passId or 0) > 0 then
					row({ name = "MoreSlots", title = "3 more places", sub = "A Robux pass. Open MY LIVES again after.", open = true, order = 40, onClick = function()
						game:GetService("MarketplaceService"):PromptGamePassPurchase(game:GetService("Players").LocalPlayer, res.passId)
					end })
				end
			end
		elseif not handle.hidden then
			focus(main)
		end
		return f
	end
	local function plain()
		if body then
			body:Destroy()
		end
		pageOpen = nil
		body = plainDoors(gui, env)
	end
	function draw()
		local ok, err = pcall(compose)
		if not ok then
			warn("[BitLeveling] the title's menu broke, a plain one stands in: " .. tostring(err))
			plain()
		end
	end

	-- (what comes in slides the last few pixels; what it replaces is gone at once: one thing moves)
	local function arrive(name: string)
		local x = body and body:FindFirstChild(name)
		if x then
			local home = x.Position
			x.Position = home + UDim2.fromOffset(-26, 0)
			tween(x, 0.3, { Position = home })
		end
	end
	openPage = function(id: string)
		-- (the page opens at once and fills when the server answers: it used to wait for the
		-- answer first, and a slow one looked like a dead button)
		local shown = false
		if id == "slots" then
			handle.slotRows, handle.wiping, handle.slotMiss = nil, nil, false
			local ask = {}
			handle.slotAsk = ask
			task.spawn(function()
				local ok, res = pcall(function()
					return on.slots and on.slots()
				end)
				if not alive or handle.slotAsk ~= ask then
					return
				end
				handle.slotRows = if ok and type(res) == "table" and res.rows then res else nil
				handle.slotMiss = handle.slotRows == nil
				if shown and pageOpen == "slots" then
					draw()
				end
			end)
		end
		shown = true
		pageOpen = id
		if stage then
			stage.frame(1)
		end
		draw()
		arrive("Page")
	end
	closePage = function()
		pageOpen = nil
		if stage then
			stage.frame(0)
		end
		draw()
		arrive("Tiles")
	end

	-- the foot of the first look: the words come up with the place behind them
	draw()
	do
		local tiles, foot = body and body:FindFirstChild("Tiles"), body and body:FindFirstChild("More")
		if env.direct ~= true then
			for _, x in { tiles, foot } do
				if x then
					local home = x.Position
					x.Position = home + UDim2.fromOffset(0, 26)
					tween(x, 0.7, { Position = home })
				end
			end
		end
	end
	task.spawn(function()
		-- (the menu is what matters: past a few seconds it opens on the dark, and the place comes
		-- up behind it when it can)
		local t0 = os.clock()
		while alive and stage and not stage.ready() and os.clock() - t0 < 4 do
			task.wait()
		end
		pcall(function()
			gui:SetAttribute("Ready", true)
		end)
		while alive and stage and not stage.ready() and os.clock() - t0 < 30 do
			task.wait(0.1)
		end
		if alive and stage and stage.ready() then
			tween(ground, 0.7, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad)
		end
	end)

	-- a screen that turns or is resized draws itself again; B and Escape go back a page
	local E0 = measure(parent)
	pcall(function()
		local function sized()
			task.defer(function()
				if not alive then
					return
				end
				local E1 = measure(parent)
				if math.abs(E1.X - E0.X) > 6 or math.abs(E1.Y - E0.Y) > 6 then
					E0 = E1
					draw()
				end
			end)
		end
		-- (the size it was given, and the one it really has: that comes a frame later in a new screen)
		local column = parent :: any
		table.insert(conns, column:GetPropertyChangedSignal("Size"):Connect(sized))
		table.insert(conns, column:GetPropertyChangedSignal("AbsoluteSize"):Connect(sized))
	end)
	pcall(function()
		table.insert(conns, UserInputService.InputBegan:Connect(function(input)
			if alive and pageOpen and gui.Visible and (input.KeyCode == Enum.KeyCode.ButtonB or input.KeyCode == Enum.KeyCode.Escape) then
				sfx("back")
				closePage()
			end
		end))
	end)

	function handle.menu() end
	function handle.page(id: string)
		if alive and gui.Visible then
			openPage(id)
		end
	end
	function handle.setLook(look: any, ap: any?)
		if not (stage and look) then
			return
		end
		pcall(stage.setYou, look, ap, whoOf(env, look, ap), if env.hasLife then env.life else nil)
	end
	function handle.hide()
		gui.Visible = false
		handle.hidden = true
		if stage then
			stage.destroy()
			stage = nil
		end
	end
	-- (back from the opening: the same screen, its place built again behind it)
	function handle.showAgain()
		if not alive then
			return
		end
		handle.hidden = false
		if StageMod then
			ground.BackgroundTransparency = 0
			local ok, s = pcall(StageMod.start, { life = if env.hasLife then env.life else nil, you = whoOf(env, handle.lastLook or env.look, handle.lastAp or env.ap) })
			stage = if ok then s else nil
			handle.stage = stage
			task.spawn(function()
				local by = os.clock() + 8
				while alive and stage and not stage.ready() and os.clock() < by do
					task.wait()
				end
				tween(ground, 0.6, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad)
			end)
		end
		gui.Visible = true
	end
	function handle.destroy()
		if not alive then
			return
		end
		alive = false
		for _, c in conns do
			pcall(function()
				c:Disconnect()
			end)
		end
		-- (into the next screen through a short dark, not a cut)
		pcall(function()
			local layer = make("ScreenGui", { Name = "TitleWipe", IgnoreGuiInset = true, DisplayOrder = 60, ResetOnSpawn = false }, game:GetService("Players").LocalPlayer:FindFirstChild("PlayerGui"))
			local dark = make("Frame", { Name = "Dark", Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.shade, BorderSizePixel = 0 }, layer)
			tween(dark, 0.45, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad)
			task.delay(0.5, function()
				layer:Destroy()
			end)
		end)
		if stage then
			stage.destroy()
			stage = nil
		end
		gui:Destroy()
	end
	do
		local set = handle.setLook
		handle.setLook = function(look: any, ap: any?)
			handle.lastLook, handle.lastAp = look, ap
			set(look, ap)
		end
	end
	return handle
end

return TitleMenu
