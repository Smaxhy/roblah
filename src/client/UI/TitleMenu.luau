--[[
	THE TITLE SCREEN AND MAIN MENU (BitLeveling): one screen, and never a black one. The logo and one
	column on the left, your own Hunter before a great Gate on the right:

	  GO BACK TO KAI  only while a friend you were playing with is still there: their face, and where they
	                  are (server/HunterLive/WithFriends says so). When that is over while you look, one
	                  line stands there instead: how it ended, and what you got for your halls
	  CONTINUE        the one big card: your face, your name and age, your rank and class, how hard
	                  the world is, where you were and what comes next. With no life yet: NEW LIFE
	  NEW LIFE        beside it, MY LIVES with the faces of everybody you are living
	  THE CITY        (with a life) straight into the live city
	  WITH FRIENDS    the "Play with friends" window
	  CHARACTER       your look: the wardrobe in a life, the creator before one
	  SPINS, LEGACY   a page each (LEGACY: the Legacy book, the endings, the intro)
	  SETTINGS
	A page takes the column's place, never the character's; its X, B or Escape returns.

	The picture behind it is there in the first frame (UI/TitleArt, drawn from frames). The live city
	with your character in it (client/TitleStage) comes up over it when it stands.
	Under the mouse a button lights up, and one bar of light goes to the word you are on; nothing
	ever changes its size or its place (tests/hover_check). Every part is the Kit's (docs/GUI.md).
	Everything a button does is the app's own action (App passes them in).

		local title = TitleMenu.show(parent, env)   -> { gui, menu(), setLook(look, ap), setBack(back?, over?), setNear(names?), hide(), showAgain(), destroy() }
		TitleMenu.plain(parent, env)   the same doors with nothing round them (show() broke)
		TitleMenu.waiting(parent, again)   the same screen before your save is here: the logo, why, and
		                                   TRY AGAIN -> { say(text), destroy() }
		TitleMenu.where(env, brief?) -> string     (pure) the line on the big card: where you were, and
		                                   what's next (brief: only that)
	A part that breaks never takes the menu with it: the place behind it, the picture, the character
	and the drawing each fall back (a plain column of the same buttons last of all).
	env = { OneLook?, look, ap? (who stands there), waitLook? (it's still on its way), direct? (back from the game: the logo is already in its place), hasLife, life?,
	        lifeLine, back? = { id, name, line } (who they can go back to), over? (the line instead),
	        difficulties = { { id, name, desc } }, difficulty, modes, on = { back, continue,
	        newLife(difficultyId, modeId), together(difficultyId), slots(slot?, wipe?, lifeId?),
	        character, talentSpin, surnameSpin, walk, endings, legacy, settings, replay } }
]]

local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Logo = require(script.Parent:WaitForChild("Logo"))
local Emblem = require(script.Parent:WaitForChild("Emblem"))
local Art = require(script.Parent:WaitForChild("TitleArt")) :: any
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
		local real, k = measure(parent)
		local E = real * k
		local art = Art.build(gui, { size = E, tall = E.X < E.Y * 1.1 })
		-- (dark enough for the words in the middle)
		make("Frame", { Name = "Shade", Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.shade, BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 2 }, gui)
		gui.Destroying:Connect(art.destroy)
	end)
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

-- WHERE YOU WERE, in one line of the big card: the city, and the choice or the goal that waits. With
-- no life: why to press it
function TitleMenu.where(env: any, brief: boolean?): string
	local life = env.life
	if not env.hasLife or type(life) ~= "table" then
		return if (tonumber(env.otherLives) or 0) > 0 then "Be born as somebody new." else "Be born in a city of Gates."
	end
	local d = life.district
	local city = type(d) == "table" and (d.city or d.name) or nil
	local out = if type(city) == "string" and city ~= "" and not brief then "In " .. string.upper(string.sub(city, 1, 1)) .. string.sub(city, 2) .. ". " else ""
	local goal = life.nextGoal
	if life.pending then
		return out .. "A choice is waiting for you."
	elseif type(goal) == "table" and type(goal.text) == "string" and goal.text ~= "" then
		return out .. "Next: " .. goal.text
	end
	return out .. (if (tonumber(life.age) or 99) < 12 then "Your Hunter license comes at 12." else "Go on where you left off.")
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
		if type(env.back) == "table" and on.back then
			table.insert(doors, 1, { "Tile_BACK", "GO BACK TO " .. string.upper(tostring(env.back.name)), on.back })
		end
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
		setNear = function() end,
		setBack = function(back: any)
			local had = gui:FindFirstChild("Menu")
			if had and gui.Parent then
				had:Destroy()
				env.back = if type(back) == "table" then back else nil
				plainDoors(gui, env)
			end
		end,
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
	-- (under the picture: seen only where the picture itself broke)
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

	local function asBack(v: any): any
		return if type(v) == "table" and type(v.name) == "string" and v.name ~= "" then { id = v.id, name = v.name, line = tostring(v.line or "") } else nil
	end
	-- (what stands under their name: where they are; on a low screen only that)
	local function lineOf(v: any): string
		local where = if measure(parent).Y < 560 then string.match(v.line, "^(.-%.) ") else nil
		return where or v.line
	end
	local handle: any = nil
	-- (the friends who are on this server and one press away, in a few words: beside WITH FRIENDS. Whoever has
	-- the GO BACK TO button isn't said twice)
	local function nearWords(): string?
		local names = {}
		for _, n in (type(env.near) == "table" and env.near) or {} do
			if type(n) == "string" and n ~= "" and not (handle.back and handle.back.name == n) then
				table.insert(names, n)
			end
		end
		return if #names == 0 then nil elseif #names == 1 then names[1] .. " is here" elseif #names == 2 then names[1] .. " and " .. names[2] .. " are here" else #names .. " friends are here"
	end
	handle = { gui = gui, stage = stage, back = asBack(env.back), over = if type(env.over) == "string" and env.over ~= "" then env.over else nil }
	local body: Frame? = nil -- (everything on it: made again when the screen changes shape)
	local pageOpen: string? = nil
	local openPage: (string) -> ()
	local draw: () -> ()
	local closePage: () -> ()
	local page: (any, any) -> ()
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

	local life = if env.hasLife then env.life else nil
	local rank: number?, class: string? = nil, nil
	pcall(function()
		rank = Theme.rankIndex(type(life) == "table" and type(life.appearance) == "table" and life.appearance.rank or env.ap and env.ap.rank)
		class = (life and life.appearance and life.appearance.class) or (env.ap and env.ap.class) or nil
	end)
	local tone = if rank then Theme.rankColor(rank) else nil
	-- (crowned: their class's own light in the Gate)
	local function crown(): Color3?
		local ap = life and life.appearance
		return if type(ap) == "table" and ap.monarch and class and Theme.classes[class] then Theme.classColor(class) else nil
	end
	-- the drawn picture behind it all, from the first frame until the place stands
	local art: any = nil
	-- WHO STANDS THERE WITHOUT A SAVED LOOK: with a life it is always somebody, lit, in their class's
	-- clothes; the dark shape is only for who has never lived
	local function somebody(): any
		if not env.hasLife then
			return nil
		end
		local at = handle.lastAp or env.ap or (life and life.appearance) or {}
		local ap: any = { rank = at.rank or 0, class = at.class, gear = at.gear, age = life and life.age }
		pcall(function()
			local Looks = require((game:GetService("ReplicatedStorage") :: any).LifeSim.Hunter.Looks) :: any
			ap.r6 = Looks.applyPreset(Looks.DEFAULT, if at.class then (if at.class == "tanker" then "tank" else tostring(at.class)) .. "_c" else "")
		end)
		return ap
	end

	local function picture(E: Vector2, tall: boolean, spot: any)
		if art then
			art.destroy()
			art = nil
		end
		if handle.live then
			return -- (the real place is up)
		end
		local ok, a = pcall(Art.build, gui, { size = E, tall = tall, color = tone, spot = spot, gate = crown() })
		art = if ok then a else nil
		handle.art = art
		if not art then
			return
		end
		ground.BackgroundTransparency = 1
		if env.look and (env.hasLife or env.ap) then
			local ap: any = {}
			for k, v in handle.lastAp or env.ap or {} do
				ap[k] = v
			end
			ap.r6 = handle.lastLook or env.look
			ap.age = life and life.age
			art.setWho(ap)
		elseif not env.waitLook then
			art.setWho(somebody())
		end
	end

	-- A BUTTON ON A CUT PLATE: it lights under the mouse, and keeps its size and its place
	local WHITE = Color3.new(1, 1, 1)
	local function plate(o: any): any
		local b = make("TextButton", { Name = o.name, Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Position = o.position, Size = o.size, ZIndex = 7 }, o.parent)
		local face = Kit.cut(b, { color = o.color or C.panel, tint = o.tint, accent = o.accent, line = o.line, lineAlpha = o.lineAlpha, zIndex = 1, cut = o.cut })
		local fills = {}
		for _, f in face:GetChildren() do
			if f:IsA("Frame") and f.BackgroundTransparency == 0 and f.Name == "Fill" and not f:FindFirstChildOfClass("UIGradient") then
				table.insert(fills, { f = f, c = f.BackgroundColor3 })
			end
		end
		local over, down = false, false
		local function light()
			for _, x in fills do
				local to = if down then x.c:Lerp(C.shade, 0.3) elseif over then x.c:Lerp(WHITE, 0.09) else x.c
				tween(x.f, 0.12, { BackgroundColor3 = to }, Enum.EasingStyle.Quad)
			end
			if o.onLight then
				o.onLight(over)
			end
		end
		b.MouseEnter:Connect(function()
			over = true
			light()
		end)
		b.MouseLeave:Connect(function()
			over, down = false, false
			light()
		end)
		b.SelectionGained:Connect(function()
			over = true
			light()
		end)
		b.SelectionLost:Connect(function()
			over = false
			light()
		end)
		b.MouseButton1Down:Connect(function()
			down = true
			light()
		end)
		b.MouseButton1Up:Connect(function()
			down = false
			light()
		end)
		b.Activated:Connect(function()
			if o.onClick then
				o.onClick()
			end
		end)
		if Motion then
			Motion.attach(b, { light = false, ripple = false, sound = o.sound })
		end
		return b
	end
	local function words(parent: Instance, name: string, text: string, size: number, color: Color3, font: any, pos: UDim2, box: UDim2, more: any?): any
		local l = make("TextLabel", { Name = name, BackgroundTransparency = 1, Position = pos, Size = box, Text = text, FontFace = font, TextSize = size, TextColor3 = color, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4 }, parent)
		for k, v in more or {} do
			l[k] = v
		end
		return l
	end
	-- (a small face in a frame of its rank's colour; no face to show: their rank's letter)
	local function face(parent: Instance, name: string, pos: UDim2, size: number, who: any?): any
		local tint = if who and who.rank and Theme.rankIndex(who.rank) then Theme.rankColor(who.rank) elseif who then C.strokeHi else C.stroke
		local f = make("Frame", { Name = name, BackgroundColor3 = if who then C.panelHi:Lerp(tint, 0.18) else C.panelLo, BorderSizePixel = 0, ClipsDescendants = true, Position = pos, Size = UDim2.fromOffset(size, size), ZIndex = 3 }, parent)
		Kit.corner(5).Parent = f
		Kit.stroke(tint, 1, if who then 0.25 else 0.5).Parent = f
		local drawn = false
		if who and type(who.ap) == "table" and type(who.ap.r6) == "table" then
			drawn = pcall(function()
				local View = require(script.Parent:FindFirstChild("AvatarView")) :: any
				local ap = table.clone(who.ap)
				ap.age = who.age
				local v = View.new({}, { size = UDim2.fromScale(1, 1), framing = "portrait", background = false, zIndex = 4 })
				v.frame.Parent = f
				v:set(ap)
			end)
		end
		if not drawn then
			words(f, "Letter", if who then tostring(who.rank or string.upper(string.sub(who.name or "?", 1, 1))) else "+", 17, if who then tint else C.faint, F.display, UDim2.new(), UDim2.fromScale(1, 1), { TextXAlignment = Enum.TextXAlignment.Center })
		end
		return f
	end

	-- MY LIVES: the faces of everybody you are living (the one being lived first), then in a few quiet
	-- words how many places are free
	local lifeOf = life
	function handle.fillFaces()
		local h = handle.faces
		if not h or not h.holder.Parent then
			return
		end
		h.holder:ClearAllChildren()
		local who: { any } = {}
		local res = handle.slotRows
		if res and res.lives then
			for i = 1, 6 do
				local x = res.lives[tostring(i)]
				if x then
					table.insert(who, if i == res.active then 1 else #who + 1, x)
				end
			end
		elseif type(lifeOf) == "table" then
			local ap: any = table.clone(env.ap or {})
			ap.r6 = env.look or ap.r6
			who[1] = { name = env.lifeLine, age = lifeOf.age, rank = if rank then Theme.rankLetters[rank] else nil, ap = ap }
		end
		local n = math.min(#who, h.most)
		for i = 1, n do
			face(h.holder, "Face" .. i, UDim2.fromOffset((i - 1) * (h.size + 7), 0), h.size, who[i])
		end
		local free = math.max(0, (tonumber(res and res.limit) or 3) - #who)
		local left = if #who > n then "+" .. (#who - n) .. " more" elseif free > 0 and n < h.most then free .. " free" else nil
		if left and h.words then
			words(h.holder, "Free", left, 12, C.sub, F.uiMedium, UDim2.fromOffset(n * (h.size + 7) + 4, 0), UDim2.new(1, -(n * (h.size + 7) + 4), 0, h.size))
		end
	end
	local function askLives()
		task.spawn(function()
			local ok, res = pcall(function()
				return on.slots and on.slots()
			end)
			if alive and ok and type(res) == "table" and res.rows then
				handle.slotRows = res
				pcall(handle.fillFaces)
			end
		end)
	end

	local function compose()
		if body then
			body:Destroy()
		end
		handle.faces = nil
		local E, k = measure(parent)
		local tall = E.X < E.Y * 1.1
		local short = not tall and E.Y < 560
		local f = make("Frame", { Name = "Menu", BackgroundTransparency = 1, Size = UDim2.fromOffset(E.X, E.Y), ZIndex = 5 }, gui)
		make("UIScale", { Name = "Fit", Scale = k }, f)
		body = f
		local M = if tall then 16 else math.max(28, math.floor(E.X * 0.055))
		local colW = if tall then math.min(460, E.X - 2 * M) else math.clamp(math.floor(E.X * 0.31), 360, 430)
		local colX = if tall then math.floor((E.X - colW) / 2) else M

		-- ── what is where: the logo, the big card, the two beside each other, the list ──
		local real, px = screenSize(E)
		local size = math.floor(math.min(Logo.sizeFor(real) * px, E.Y * (if short then 0.13 else 0.118)))
		local logoY = if tall then math.floor(E.Y * 0.075) + 8 elseif short then 16 else math.floor(E.Y * 0.075)
		local under = logoY + math.floor(size * (if short then 1.06 else 1.42))
		local lives = env.hasLife or (env.otherLives or 0) > 0
		-- (a friend to go back to, or what became of it: over the big card, which gives up some of its height)
		local mate = if env.hasLife then handle.back else nil
		local note = if env.hasLife and not mate then handle.over else nil
		local gap = if (mate or note) and short then 8 else 10
		local mateH = if mate then (if short then 64 elseif tall then 82 else 92) elseif note then (if short then 40 else 48) else 0
		local lead = if mateH > 0 then mateH + gap else 0
		-- (each as high as what is in it: a life has four lines and a face, a first one two lines)
		local cardH = if mate then (if short then 64 elseif tall then 92 else 104) elseif env.hasLife then (if short then (if note then 88 else 106) elseif tall then 120 else 126) elseif short then 72 elseif tall then 80 else 88
		local twoH = if not lives then 58 elseif short then (if lead > 0 then 44 else 70) elseif tall then 76 else 84
		local rowH = if tall or short then 44 else 42
		local list: { any } = {
			{ "Tile_FRIENDS", "WITH FRIENDS", "tab.friends", function()
				-- (the "Play with friends" window, where the app has one; else YOUR NEW LIFE, for several)
				if on.friends then
					on.friends()
				else
					together = true
					openPage("new")
				end
			end },
			{ "More_CHARACTER", "CHARACTER", "tab.you", on.character },
			{ "More_SPINS", "SPINS", "act.star", function()
				openPage("spins")
			end },
			{ "More_LEGACY", "LEGACY", "act.book", function()
				openPage("legacy")
			end },
			{ "More_SETTINGS", "SETTINGS", "act.cog", on.settings },
		}
		if env.hasLife then
			table.insert(list, 1, { "Tile_CITY", "THE CITY", "tab.city", on.walk })
		end
		local head = lead + cardH + gap + twoH + gap
		local top = if tall then 0 else under + (if short then 6 else 14)
		local cols = if tall or top + head + #list * rowH > E.Y - 14 then 2 else 1
		local listH = math.ceil(#list / cols) * rowH
		if tall then
			top = E.Y - 14 - head - listH
		elseif not short then
			-- (a big screen: the column sits a little lower than the logo, not at the very top)
			top += math.floor(math.max(0, E.Y - 40 - (top + head + listH)) * 0.35)
		end

		-- your Hunter's place: right of the middle, or on a phone between the name and the card
		local spot: any = nil
		if tall then
			-- (air under the name, and under the feet for the words about somebody who isn't yet)
			local feet = math.min(0.56, top / E.Y - (if lives then 0.035 else 0.058))
			local crown = (logoY + size * 1.42) / E.Y + 0.05
			spot = { 0.5, (crown + feet) / 2, math.max(0.16, feet - crown) }
		end
		handle.spot = spot
		if not art or handle.artFor ~= E then
			handle.artFor = E
			picture(E * k, tall, spot)
		end
		if stage and stage.spot then
			stage.spot(spot)
		end

		-- the words' side, shaded, so they read over any sky
		local shade = make("Frame", { Name = "Shade", Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.shade, BorderSizePixel = 0, ZIndex = 2 }, f)
		local cut = math.clamp(top / E.Y, 0.3, 0.8)
		make("UIGradient", if tall
			then { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.42), NumberSequenceKeypoint.new(0.2, 0.9), NumberSequenceKeypoint.new(cut - 0.12, 1), NumberSequenceKeypoint.new(cut, 0.42), NumberSequenceKeypoint.new(1, 0.08) }) }
			else { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.14), NumberSequenceKeypoint.new(0.26, 0.3), NumberSequenceKeypoint.new(0.52, 1), NumberSequenceKeypoint.new(1, 1) }) }, shade)

		-- the logo: in the middle where the opening left it, then to its place
		local logo = Logo.build(f, { size = size, align = if tall then "center" else "left", z = 10, line = if short then false else nil })
		logo.frame.AnchorPoint = if tall then Vector2.new(0.5, 0) else Vector2.zero
		local home = if tall then UDim2.new(0.5, 0, 0, logoY) else UDim2.fromOffset(M - math.floor(size * Logo.AIR + 0.5), logoY)
		logo.frame.Position = home
		if first then
			logo.frame.Position = UDim2.fromOffset(if tall then E.X / 2 else E.X / 2 - logo.width(real.X / E.X) / 2, E.Y / 2 - size * 0.7)
			logo.line.TextTransparency = 1
			tween(logo.frame, 0.6, { Position = home })
			tween(logo.line, 0.6, { TextTransparency = 0 }, Enum.EasingStyle.Quad)
			first = false
		end

		if pageOpen then
			page(f, { E = E, k = k, tall = tall, short = short, colX = colX, colW = colW, top = if tall then math.min(top, math.floor(E.Y * 0.4)) else under + (if short then 4 else 14) })
			return f
		end

		local col = make("Frame", { Name = "Tiles", BackgroundTransparency = 1, Position = UDim2.fromOffset(colX, top), Size = UDim2.fromOffset(colW, head + listH), ZIndex = 6 }, f)

		local accent = C.accent
		local goW = if tall or short then 46 else 54
		-- (a card's end: the one bright thing on the screen, where to press)
		local function bright(card: any)
			local go = make("Frame", { Name = "GoEnd", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, goW, 1, 0), ZIndex = 3 }, card)
			Kit.cut(go, { color = accent, tl = false, cut = 14, line = C.accentHi, lineAlpha = 0.6, zIndex = 1 })
			local mark = Kit.chevron(go, if tall or short then 20 else 24, C.onAccent, "right", 4)
			mark.AnchorPoint, mark.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
		end

		-- ── a friend is still there: GO BACK TO KAI, before everything else ──
		local mateTile: any = nil
		if mate then
			mateTile = plate({ parent = col, name = "Tile_BACK", position = UDim2.new(), size = UDim2.new(1, 0, 0, mateH), color = C.panel, tint = Theme.tint.blue, cut = 14, line = accent, lineAlpha = 0.35, sound = "confirm", onClick = function()
				-- (the server takes a moment to put them there: it says so, and a second press does nothing)
				if handle.going or not on.back then
					return
				end
				handle.going = true
				local l = mateTile:FindFirstChild("Line")
				if l then
					l.Text = "On your way to " .. mate.name .. "."
				end
				task.spawn(function()
					local ok, err = pcall(on.back)
					if not ok then
						warn("[BitLeveling] going back to a friend: " .. tostring(err))
					end
					handle.going = nil
					if alive and l and l.Parent and handle.back then
						l.Text = lineOf(handle.back)
					end
				end)
			end })
			bright(mateTile)
			local faceW = if short then 40 else 52
			local who = Kit.who({ parent = mateTile, key = "MateFace", id = mate.id, name = mate.name, size = faceW, zIndex = 4 })
			who.AnchorPoint, who.Position = Vector2.new(0, 0.5), UDim2.new(0, 16, 0.5, 0)
			local x = 16 + faceW + 14
			local room = colW - x - goW - 10
			-- (a long name goes on a line of its own, under the words)
			local name = string.upper(mate.name)
			local big = if short or tall then 21 else 25
			local function sizeOf(text: string): number
				return math.floor(room / math.max(1, utf8.len(text) or #text) / 0.6)
			end
			local two = sizeOf("GO BACK TO " .. name) < 17
			local size = math.clamp(sizeOf(if two then name else "GO BACK TO " .. name), 13, if two then 19 else big)
			local y = math.floor((mateH - size - 5 - (if two then 34 else 30)) / 2) + (if short and not two then 5 else 0)
			if two then
				words(mateTile, "To", "GO BACK TO", 13, C.sub, F.display, UDim2.fromOffset(x, y), UDim2.fromOffset(room, 14))
				y += 15
			end
			words(mateTile, "Kicker", if two then name else "GO BACK TO " .. name, size, C.text, F.display, UDim2.fromOffset(x, y), UDim2.fromOffset(room, size + 2), { TextTruncate = Enum.TextTruncate.AtEnd })
			words(mateTile, "Line", if handle.going then "On your way to " .. mate.name .. "." else lineOf(mate), 13, C.sub, F.uiMedium, UDim2.fromOffset(x, y + size + (if two then 3 else 6)), UDim2.fromOffset(room, math.max(16, mateH - y - size - (if two then 6 else 12))), { TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, TextTruncate = Enum.TextTruncate.AtEnd })
		elseif note then
			-- (it is over: how it ended and what they got, where the button stood)
			local strip = make("Frame", { Name = "GateOver", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, mateH), ZIndex = 7 }, col)
			Kit.cut(strip, { color = C.panel, tint = Theme.tint.blue, cut = 10, lineAlpha = 0.72, zIndex = 1 })
			local how, got = string.match(note, "^(.-%.) (.+)$") -- (what happened, and under it what they got)
			local h = if got then 16 else mateH
			local y = if got then math.floor((mateH - 33) / 2) else 0
			words(strip, "Line", how or note, 13, C.text, F.uiBold, UDim2.fromOffset(16, y), UDim2.new(1, -30, 0, h), { TextWrapped = not got, TextTruncate = Enum.TextTruncate.AtEnd })
			if got then
				words(strip, "Got", got, 13, C.sub, F.uiMedium, UDim2.fromOffset(16, y + 17), UDim2.new(1, -30, 0, 16), { TextTruncate = Enum.TextTruncate.AtEnd })
			end
		end

		-- ── the main thing: CONTINUE, or your first life ──
		local main
		do
			main = plate({
				parent = col, name = if env.hasLife then "Tile_CONTINUE" else "Play", position = UDim2.fromOffset(0, lead), size = UDim2.new(1, 0, 0, cardH),
				color = C.panel, tint = tone or Theme.tint.blue, cut = 14, line = if mate then nil else accent, lineAlpha = if mate then 0.72 else 0.5, sound = "confirm",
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
			if mate then
				-- (second now: the same card without the light)
				local mark = Kit.chevron(main, 16, C.sub, "right", 4)
				mark.AnchorPoint, mark.Position = Vector2.new(0.5, 0.5), UDim2.new(1, -math.floor(goW / 2), 0.5, 0)
			else
				bright(main)
			end
			local x = 20
			if not env.hasLife then
				-- (a small Gate in it, its light on the card: this is where it all begins)
				local r = math.floor(cardH * 0.72)
				local win = make("Frame", { Name = "SmallGate", BackgroundTransparency = 1, ClipsDescendants = true, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -goW, 0, 1), Size = UDim2.new(0, r * 3, 1, -2), ZIndex = 2 }, main)
				local blue = Theme.tint.blue
				local function disc(d: number, alpha: number, color: Color3, line: number?)
					local c = make("Frame", { Name = "Disc", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -r + 6, 0.5, 0), Size = UDim2.fromOffset(d, d), BackgroundColor3 = color, BackgroundTransparency = alpha, BorderSizePixel = 0, ZIndex = 2 }, win)
					make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, c)
					if line then
						make("UIStroke", { Color = blue:Lerp(WHITE, line), Thickness = 1.5, Transparency = 0.25 }, c)
					end
				end
				for i = 1, 5 do
					disc(r * (3 - i * 0.24), 0.93, blue)
				end
				disc(r * 1.62, 0.55, C.shade, 0.1)
				for i = 1, 4 do
					disc(r * (1.62 - i * 0.34), 0.72 - i * 0.05, blue:Lerp(WHITE, i * 0.14), 0.15 + i * 0.16)
				end
				disc(r * 0.14, 0, WHITE)
			end
			if env.hasLife and type(life) == "table" then
				local faceW = if mate then (if short then 56 elseif tall then 70 else 80) elseif tall or short then 84 else 100
				local pic = make("Frame", { Name = "Face", BackgroundTransparency = 1, ClipsDescendants = true, Position = UDim2.fromOffset(8, 6), Size = UDim2.new(0, faceW, 1, -7), ZIndex = 3 }, main)
				pcall(function()
					local View = require(script.Parent:FindFirstChild("AvatarView")) :: any
					local ap = table.clone(handle.lastAp or env.ap or {})
					ap.r6 = handle.lastLook or env.look or ap.r6
					ap.age = life.age
					local v = View.new({}, { size = UDim2.fromScale(1, 1), framing = "portrait", background = false, zIndex = 3 })
					v.frame.Parent = pic
					v:set(ap)
				end)
				x = faceW + 16
			end
			local room = UDim2.new(1, -x - goW - 10, 0, 0)
			local kicker = if mate then 20 elseif short or tall then 22 else 28
			local y = if not env.hasLife then math.floor((cardH - kicker - 22) / 2) elseif tall or short then 10 else 14
			-- (a line that has no room on the card isn't there, rather than over its edge)
			local function fits(h: number): boolean
				return y + h <= cardH - 5
			end
			words(main, "Kicker", if env.hasLife then "CONTINUE" else "NEW LIFE", kicker, C.text, F.display, UDim2.fromOffset(x, y), room + UDim2.fromOffset(0, kicker))
			y += kicker + 5
			if env.hasLife and type(life) == "table" and fits(15) then
				words(main, "Who", tostring(env.lifeLine or ""), 14, C.text, F.uiBold, UDim2.fromOffset(x, y), room + UDim2.fromOffset(0, 17), { TextTruncate = Enum.TextTruncate.AtEnd })
				y += 21
			end
			if env.hasLife and type(life) == "table" and fits(18) then
				-- (the rank's badge, the class in its own colour, how hard the world is)
				local cx = x
				if rank then
					pcall(function()
						local badge = (require(script.Parent:FindFirstChild("HunterUi")) :: any).rankBadge(rank, 18)
						badge.Position = UDim2.fromOffset(x, y)
						badge.Parent = main
						Kit.raise(badge, 4)
						cx += 24
					end)
				end
				local def = class and Theme.classes[class]
				local bits = {}
				if def then
					table.insert(bits, string.format('<font color="#%s">%s</font>', Theme.classColor(class):Lerp(C.text, 0.15):ToHex(), tostring(type(life.appearance) == "table" and life.appearance.upName or def.name)))
				elseif rank then
					table.insert(bits, Theme.rankLetters[rank] .. "-rank")
				end
				local d = life.difficulty
				if type(d) == "table" and d.name then
					table.insert(bits, tostring(d.name))
				end
				words(main, "What", table.concat(bits, "  ·  "), 13, C.sub, F.uiBold, UDim2.fromOffset(cx, y), UDim2.new(1, -cx - goW - 10, 0, 18), { RichText = true, TextTruncate = Enum.TextTruncate.AtEnd })
				y += if #bits > 0 or rank then 21 else 0
			end
			if not env.hasLife or fits(15) then
				words(main, "Where", TitleMenu.where(env, short or mate ~= nil), if env.hasLife then 13 else 14, if env.hasLife then C.sub else C.text, F.uiMedium, UDim2.fromOffset(x, y), room + UDim2.fromOffset(0, math.max(16, cardH - y - 8)), { TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, TextTruncate = Enum.TextTruncate.AtEnd })
			end
		end

		-- ── beside each other: NEW LIFE, and MY LIVES with who is in them ──
		do
			local y = lead + cardH + gap
			local half = env.hasLife
			local low = twoH < 60 -- (a low screen with a friend's card on it: their names only)
			if half then
				local b = plate({ parent = col, name = "Tile_NEWLIFE", position = UDim2.fromOffset(0, y), size = UDim2.new(0.5, -gap / 2, 0, twoH), color = C.panel, lineAlpha = 0.72, cut = 10, onClick = function()
					together = false
					openPage("new")
				end })
				local sign = make("Frame", { Name = "Plus", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 13), Size = UDim2.fromOffset(14, 14), ZIndex = 4 }, b)
				make("Frame", { Name = "Across", BackgroundColor3 = C.accentHi, BorderSizePixel = 0, Position = UDim2.fromOffset(0, 6), Size = UDim2.fromOffset(14, 2), ZIndex = 4 }, sign)
				make("Frame", { Name = "Down", BackgroundColor3 = C.accentHi, BorderSizePixel = 0, Position = UDim2.fromOffset(6, 0), Size = UDim2.fromOffset(2, 14), ZIndex = 4 }, sign)
				words(b, "Title", "NEW LIFE", 17, C.text, F.display, UDim2.fromOffset(14, if low then 12 else 10), UDim2.new(1, -44, 0, 19))
				if not low then
					words(b, "Line", "Be somebody else, from the first day.", 12, C.sub, F.uiMedium, UDim2.fromOffset(14, 32), UDim2.new(1, -24, 1, -38), { TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top })
				end
			end
			local b = plate({ parent = col, name = "Tile_LIVES", position = if half then UDim2.new(0.5, gap / 2, 0, y) else UDim2.fromOffset(0, y), size = if half then UDim2.new(0.5, -gap / 2, 0, twoH) else UDim2.new(1, 0, 0, twoH), color = C.panel, lineAlpha = 0.72, cut = 10, onClick = function()
				openPage("slots")
			end })
			words(b, "Title", "MY LIVES", 17, C.text, F.display, UDim2.fromOffset(14, if low and half then 12 else 10), UDim2.new(1, -20, 0, 19))
			local fs = if half then math.min(40, twoH - 42) else math.min(48, twoH - 28)
			if not lives then
				-- (nobody yet: what will be here, in one quiet line; no empty boxes)
				words(b, "Line", "Every life you live is kept here.", 12, C.sub, F.uiMedium, UDim2.fromOffset(14, 32), UDim2.new(1, -28, 0, 15))
			elseif not half then
				words(b, "Line", "Go on with somebody you were.", 12, C.sub, F.uiMedium, UDim2.fromOffset(14, 32), UDim2.new(1, -3 * (fs + 7) - 34, 1, -38), { TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top })
			end
			if lives and not (low and half) then
				local wide = if half then math.floor((colW - gap) / 2) - 24 else 3 * fs + 14
				local holder = make("Frame", { Name = "Faces", BackgroundTransparency = 1, AnchorPoint = if half then Vector2.new(0, 1) else Vector2.new(1, 0.5), Position = if half then UDim2.new(0, 14, 1, -8) else UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(wide, fs), ZIndex = 3 }, b)
				handle.faces = { holder = holder, size = fs, most = 3, words = half }
				handle.fillFaces()
			end
		end

		-- ── the rest: an icon and a name each, and one bar of light that goes to where you are ──
		local rest = make("Frame", { Name = "More", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, head), Size = UDim2.new(1, 0, 0, listH), ZIndex = 6 }, col)
		local cellW = if cols == 1 then colW else math.floor((colW - gap) / 2)
		local bar = make("Frame", { Name = "LightBar", BackgroundTransparency = 1, Position = UDim2.fromOffset(-12, 0), Size = UDim2.fromOffset(cellW + 12, rowH), ZIndex = 6 }, rest)
		local beam = make("Frame", { Name = "Beam", BackgroundColor3 = accent, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.new(1, 0, 1, -4), Position = UDim2.fromOffset(0, 2), ZIndex = 6 }, bar)
		make("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) }) }, beam)
		local tick = make("Frame", { Name = "Tick", BackgroundColor3 = accent, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.new(0, 3, 1, -4), Position = UDim2.fromOffset(0, 2), ZIndex = 7 }, bar)
		local at: any = nil
		local function light(entry: any?)
			if at == entry then
				return
			end
			local from = at
			at = entry
			for _, x in { from, entry } do
				if x and x.label.Parent then
					local lit = x == entry
					x.dim.Visible, x.bright.Visible = not lit, lit
					x.label.TextColor3 = if lit then WHITE else C.sub
				end
			end
			if entry then
				if from then
					tween(bar, 0.16, { Position = entry.pos })
				else
					bar.Position = entry.pos
				end
			end
			tween(beam, 0.12, { BackgroundTransparency = if entry then 0.35 else 1 }, Enum.EasingStyle.Quad)
			tween(tick, 0.12, { BackgroundTransparency = if entry then 0 else 1 }, Enum.EasingStyle.Quad)
		end
		for i, m in list do
			local cx, cy = (i - 1) % cols, math.floor((i - 1) / cols)
			local pos = UDim2.fromOffset(cx * (cellW + gap), cy * rowH)
			local b = make("TextButton", { Name = m[1], Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Position = pos, Size = UDim2.fromOffset(cellW, rowH), ZIndex = 7 }, rest)
			local entry: any = { pos = pos - UDim2.fromOffset(12, 0) }
			local function icon(name: string, color: Color3, shown: boolean): any
				local e = Emblem.make(m[3], 24, color, color)
				e.Name, e.Visible = name, shown
				e.AnchorPoint, e.Position = Vector2.new(0.5, 0.5), UDim2.new(0, 14, 0.5, 0)
				e.Parent = b
				Kit.raise(e, 8)
				return e
			end
			entry.dim, entry.bright = icon("Icon", C.sub:Lerp(C.text, 0.45), true), icon("IconLit", Theme.tint.blue:Lerp(WHITE, 0.25), false)
			entry.label = words(b, "Name", m[2], if cols == 1 then 17 else 14, C.sub, F.display, UDim2.fromOffset(40, 0), UDim2.new(1, -44, 1, 0), { ZIndex = 8 })
			local here = m[1] == "Tile_FRIENDS" and env.hasLife and nearWords()
			if here then
				entry.label.Position, entry.label.Size = UDim2.fromOffset(40, 4), UDim2.new(1, -44, 0, 20)
				words(b, "Here", here, 12, Theme.tint.gold, F.uiBold, UDim2.fromOffset(40, 23), UDim2.new(1, -44, 0, 15), { ZIndex = 8, TextTruncate = Enum.TextTruncate.AtEnd })
			end
			b.MouseEnter:Connect(function()
				light(entry)
			end)
			b.SelectionGained:Connect(function()
				light(entry)
			end)
			b.MouseLeave:Connect(function()
				if at == entry then
					light(nil)
				end
			end)
			b.SelectionLost:Connect(function()
				if at == entry then
					light(nil)
				end
			end)
			b.Activated:Connect(function()
				if m[4] then
					m[4]()
				end
			end)
			if Motion then
				Motion.attach(b, { light = false, ripple = false })
			end
		end

		-- (nobody yet: whose shape that is)
		if not lives and not env.look then
			local sx = if spot then spot[1] else Art.SPOT(tall)
			local feet = if spot then spot[2] + spot[3] / 2 else 0.85
			words(f, "Someday", "Your story starts here", if tall or short then 14 else 17, C.text, F.uiBold, UDim2.new(sx, -150, feet, if tall then 6 else 18), UDim2.fromOffset(300, 22), { TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 6 })
		end
		if not handle.hidden then
			focus(mateTile or main)
		end
		return f
	end

	-- ── a page, in the column's place: its name, its X, its rows ──
	page = function(f: any, g: any)
		local E = g.E
		local pW = if g.tall then g.colW else math.max(g.colW, 420)
		local foot = if g.tall or g.short then 14 else 40
		local card = make("Frame", { Name = "Page", BackgroundTransparency = 1, Position = UDim2.fromOffset(g.colX, g.top), Size = UDim2.fromOffset(pW, E.Y - g.top - foot), ZIndex = 8 }, f)
		Kit.cut(card, { color = C.panel, cut = 14, lineAlpha = 0.6, zIndex = 1 })
		local TITLES = { new = "YOUR NEW LIFE", slots = "MY LIVES", spins = "SPINS", legacy = "LEGACY" }
		local LINES = { new = "With whom, and how hard", slots = "Everybody you are living", spins = "What the next life starts with", legacy = "What stays when a life ends" }
		-- (the head every window of the game has: its name top left, the X top right)
		local back = Kit.closeButton(card, function()
			closePage()
		end, 10)
		back.Name = "Back"
		if g.tall or g.short then
			back.Size, back.Position = UDim2.fromOffset(48, 48), UDim2.new(1, -8, 0, 7)
		end
		words(card, "Title", TITLES[pageOpen] or "", 22, C.text, F.title, UDim2.fromOffset(18, 10), UDim2.new(1, -78, 0, 26), { ZIndex = 10 })
		words(card, "Line", LINES[pageOpen] or "", 13, C.sub, F.ui, UDim2.fromOffset(18, 37), UDim2.new(1, -78, 0, 18), { ZIndex = 10 })
		make("Frame", { Name = "Edge", BackgroundColor3 = C.accent, BackgroundTransparency = 0.45, BorderSizePixel = 0, Position = UDim2.fromOffset(14, 62), Size = UDim2.new(1, -28, 0, 1), ZIndex = 10 }, card)
		local needsGo = pageOpen == "new"
		local list = make("ScrollingFrame", { Name = "List", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(14, 70), Size = UDim2.new(1, -28, 1, if needsGo then -70 - 78 else -84), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 3, ScrollBarImageColor3 = C.strokeHi, ZIndex = 9 }, card)
		make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, list)
		make("UIPadding", { PaddingRight = UDim.new(0, 8), PaddingLeft = UDim.new(0, 2), PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 8) }, list)
		-- (as tall as what is on it, down to the foot of the screen at most: no half-empty page)
		local most = E.Y - g.top - foot
		local around = 70 + 14 + 10 + (if needsGo then 64 else 0)
		local lines = list:FindFirstChildOfClass("UIListLayout") :: any
		local function fit()
			local h = Kit.measure(lines, "AbsoluteContentSize").Y / Kit.zoomOf(list)
			if h <= 1 then
				-- (not laid out yet: from its rows, a long line under a name takes a second)
				h = 0
				for _, r in list:GetChildren() do
					if r:IsA("GuiObject") then
						local sub = r:FindFirstChild("Sub", true)
						h += r.Size.Y.Offset + 8 + (if sub and #(sub :: any).Text * 6.2 > pW - 110 then 12 else 0)
					end
				end
			end
			if h > 1 then
				card.Size = UDim2.fromOffset(pW, math.min(most, math.ceil(h + around)))
			end
		end
		Kit.onChange(lines, "AbsoluteContentSize", fit)
		task.defer(fit)
		local function row(o: any): any
			o.parent = list
			o.zIndex = 10
			return Kit.row(o)
		end
		-- (a sign on a plate in its colour: the rows were bare lines of words)
		local function sign(id: string, color: Color3?): any
			local tint = color or C.accentHi
			local plateOf = make("Frame", { Name = "Sign", BackgroundColor3 = C.panelLo:Lerp(tint, 0.2), BorderSizePixel = 0, Size = UDim2.fromOffset(40, 40) })
			Kit.corner(8).Parent = plateOf
			local e = Emblem.make(id, 24, tint:Lerp(C.text, 0.25))
			e.AnchorPoint, e.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
			e.Parent = plateOf
			return plateOf
		end
		if pageOpen == "new" then
			Kit.segments({ parent = list, order = 1, size = UDim2.new(1, 0, 0, if Kit.thumb() >= 44 then 50 else 44), zIndex = 10, items = { { "solo", "On my own" }, { "together", "With friends" } }, at = if together then "together" else "solo", onPick = function(id)
				together = id == "together"
				draw()
			end })
			local diffs = env.difficulties or {}
			chosenDiff = chosenDiff or (diffs[1] and diffs[1].id)
			local HARD = { "act.heal", "misc.fight", "thread.danger", "misc.skull" } -- (from the kindest to the worst)
			for i, d in diffs do
				local line = string.match(d.desc or "", "^(.-[%.!?])%s") or d.desc
				local rgb = d.color
				local tint = if type(rgb) == "table" and #rgb == 3 then Color3.fromRGB(rgb[1], rgb[2], rgb[3]) else C.accentHi
				row({ name = "World_" .. tostring(d.id), icon = sign(HARD[i] or "misc.fight", tint), title = d.name or d.id, sub = if line and #line <= 64 then line else nil, selected = d.id == chosenDiff, order = 2 + i, onClick = function()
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
			row({ name = "TalentSpin", icon = sign("act.star", Theme.tint.gold), title = "Talent", sub = "What your next life is born good at. You see the odds first.", open = true, order = 1, onClick = function()
				if on.talentSpin then
					on.talentSpin()
				end
			end })
			row({ name = "NameSpin", icon = sign("tab.people"), title = "Family name", sub = "Who you come from. One roll a life.", open = true, order = 2, onClick = function()
				if on.surnameSpin then
					on.surnameSpin()
				end
			end })
			focus(back)
		elseif pageOpen == "legacy" then
			for i, x in { { "Legacy_BOOK", "act.book", "Legacy book", "Points from the lives you lived, and what they buy the next one.", on.legacy }, { "Legacy_ENDINGS", "act.flag", "Endings", "The ways a life can end, and the ones you have seen.", on.endings }, { "Legacy_INTRO", "misc.play", "Watch the intro", "How it all began.", on.replay } } do
				row({ name = x[1], icon = sign(x[2]), title = x[3], sub = x[4], open = true, order = i, onClick = function()
					if x[5] then
						(x[5] :: any)()
					end
				end })
			end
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
				local badge = face(nil :: any, "Badge", UDim2.new(), 42, if empty then nil elseif who then who else { name = what })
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
			-- (what is known already shows at once, and is asked again behind it)
			handle.wiping, handle.slotMiss = nil, false
			local ask = {}
			handle.slotAsk = ask
			task.spawn(function()
				local ok, res = pcall(function()
					return on.slots and on.slots()
				end)
				if not alive or handle.slotAsk ~= ask then
					return
				end
				if ok and type(res) == "table" and res.rows then
					handle.slotRows = res
				end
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

	-- the first look: the column comes in with the logo, in half a second; every button works from
	-- the first frame
	draw()
	if env.direct ~= true then
		local tiles = body and body:FindFirstChild("Tiles")
		if tiles then
			local home = tiles.Position
			tiles.Position = home + UDim2.fromOffset(0, 26)
			tween(tiles, 0.5, { Position = home })
		end
	end
	pcall(function()
		gui:SetAttribute("Ready", true)
	end)
	askLives()
	-- THE PLACE COMES UP OVER THE PICTURE: the live city with your character in it, where the drawn one
	-- stood. Until then, and if it never comes, the picture is the title
	local function arriveStage(mine: any)
		task.spawn(function()
			local by = os.clock() + 40
			while alive and stage == mine and not mine.ready() and os.clock() < by do
				task.wait(0.05)
			end
			if not (alive and stage == mine and mine.ready()) then
				return
			end
			handle.live = true
			tween(ground, 0.7, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad)
			if art then
				local a = art
				a.fade(if Motion then Motion.time(0.9, true) else 0.9, function()
					if art == a then
						art, handle.art = nil, nil
					end
				end)
			end
		end)
	end
	if stage then
		arriveStage(stage)
	end
	if env.waitLook then
		-- (who you were is on its way; if it doesn't come, the one you could be)
		task.delay(if env.hasLife then 2 else 5, function()
			if alive and art and not handle.lastLook then
				art.setWho(somebody())
			end
		end)
	end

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
			if alive and pageOpen and gui.Visible and (input.KeyCode == Enum.KeyCode.ButtonB or input.KeyCode == Enum.KeyCode.Escape or (input.KeyCode == Enum.KeyCode.Backspace and UserInputService:GetFocusedTextBox() == nil)) then
				sfx("back")
				closePage()
			end
		end))
	end)

	-- (which friends are on this server now: a word beside WITH FRIENDS)
	function handle.setNear(names: any)
		local was = nearWords()
		env.near = names
		if alive and not pageOpen and not handle.hidden and nearWords() ~= was then
			draw()
		end
	end
	-- WHO THEY CAN GO BACK TO NOW (nil: nobody any more), and what became of it, in one line. Only the words
	-- change while it stays the same friend; a page that is open stays, the column has it when it's back
	function handle.setBack(back: any, over: string?)
		if not alive then
			return
		end
		local was, had = handle.back, handle.over
		handle.back = asBack(back)
		env.back = handle.back
		handle.over = if type(over) == "string" and over ~= "" then over elseif handle.back then nil else handle.over
		local tile = body and body:FindFirstChild("Tile_BACK", true)
		if was and handle.back and was.name == handle.back.name and tile then
			local l = tile:FindFirstChild("Line")
			if l and not handle.going then
				l.Text = lineOf(handle.back)
			end
			return
		end
		if (was ~= nil) == (handle.back ~= nil) and was == nil and had == handle.over then
			return
		end
		handle.artFor = nil -- (upright, your Hunter stands higher when there is one card more)
		if not pageOpen and not handle.hidden then
			draw()
		end
	end
	function handle.menu() end
	function handle.page(id: string)
		if alive and gui.Visible then
			openPage(id)
		end
	end
	function handle.setLook(look: any, ap: any?)
		if not look then
			return
		end
		if stage then
			pcall(stage.setYou, look, ap, whoOf(env, look, ap), if env.hasLife then env.life else nil)
		end
		if env.look ~= look then
			-- (known a moment later: the card and the picture have it too)
			env.look, env.ap = look, ap
			pcall(function()
				rank = Theme.rankIndex(ap and ap.rank)
				class = ap and ap.class
				tone = if rank then Theme.rankColor(rank) else nil
			end)
			handle.artFor = nil
			if alive and not handle.hidden then
				draw()
			end
		end
	end
	function handle.hide()
		gui.Visible = false
		handle.hidden = true
		if art then
			art.destroy()
			art, handle.art = nil, nil
		end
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
			handle.live = false
			handle.artFor = nil
			local ok, s = pcall(StageMod.start, { life = if env.hasLife then env.life else nil, you = whoOf(env, handle.lastLook or env.look, handle.lastAp or env.ap) })
			stage = if ok then s else nil
			handle.stage = stage
			draw()
			if stage then
				arriveStage(stage)
			end
		end
		gui.Visible = true
	end
	function handle.destroy()
		if not alive then
			return
		end
		alive = false
		if art then
			art.destroy()
			art = nil
		end
		for _, c in conns do
			pcall(function()
				c:Disconnect()
			end)
		end
		-- (into the next screen through a short dark, not a cut)
		pcall(function()
			local layer = make("ScreenGui", { Name = "TitleWipe", IgnoreGuiInset = true, DisplayOrder = 60, ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, game:GetService("Players").LocalPlayer:FindFirstChild("PlayerGui"))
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
