--[[
	THE OPENING (BitLeveling): the night you were six, and the morning it is your turn.

	One idea: a child in a red scarf stands too close to a Gate. Six Hunters come down in light
	between the child and what comes out of it. Years on, somebody in the same red scarf walks up
	the same street and goes in. That somebody is you: it's the life the game lets you live.

	Filmed in the skyline's own city (client/BackdropSkyline, its "arrival" street: the same city
	that stands behind the title and the life screens), with the game's own people (client/Actors),
	weapons, Gate and beasts. Nothing moves on the road but the actors: no car drives, and each
	mark below is clear of every other (tests/opening_scene_check measures it, every frame).

	  FULL, about 25 s, the first time            SHORT, about 7 s, after that
	  1 CITY      down over the street            6 WALK
	  2 CHILD     one face, lit by the Gate       7 IN
	  3 ARRIVAL   they come down in light         8 NAME
	  4 FACES     shield, staff, blade
	  5 DANGER    a beast, a shield, a blade, quiet; the child's face
	  6 PROMISE   "One day, that's you."
	  7 YOU       the same face, twelve years on; the same street at first light; in
	  8 NAME      the logo, which the title screen keeps

	THE CAMERA is the skyline's own (Skyline.hold): each shot sets it from its time alone, so it
	can't drift, and it is given back at the end, on a skip and if anything breaks. SKIP, a tap on
	it, Space, Escape, Enter, or a pad's A, B or Start end it at any moment.

		OpeningCutscene.play(pref?, cancelled?, reveal?, opts?)   yields until it's over or skipped
		    pref "full" | "short"; reveal() the first frame is ready (the loading screen lifts)
		    opts.you = { look, weapon?, rank?, class? }   who walks in at the end (your own Hunter)
		    opts.ready() -> bool    the title is up: until then the logo stays on the dark (the
		                            title's own logo starts in the same spot, so nothing cuts)
		    opts.prep               OpeningCutscene.prepare(pref), begun under the loading screen. Without
		                            it the film gets ready itself, behind its black
		    If somebody in it isn't whole in time, the short cut plays; if you aren't, none does
		OpeningCutscene.plan(pref) -> { shots, length }        pure (tests, the picture strip)
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")

local Actors = require(script.Parent:WaitForChild("Actors"))
local StageFx = require(script.Parent:WaitForChild("StageFx"))
local function optional(name: string): any
	local ok, m = pcall(function()
		return require(script.Parent:FindFirstChild(name) :: any)
	end)
	return if ok then m else nil
end

local OpeningCutscene = {}

-- ── who's in it, and where they stand (studs from the middle of the street; z falls to the Gate) ──
local CX, GATE_Z = 600, 650
local CHILD_Z = 749
local BLUE = Color3.fromRGB(120, 190, 255)
local LAMP = Color3.fromRGB(255, 200, 140) -- a shop window, a street lamp: what lights a face here
local PARTY = {
	{ id = "redline", class = "ranger", dx = -11, z = 734, at = 0.95, color = Color3.fromRGB(150, 230, 150), weapon = "wyvern_longbow", look = { hair = "k_wolf", hairDye = "jet", skin = "fair", face = "focused" } },
	{ id = "ione", class = "mage", dx = -6.6, z = 732, at = 0.55, color = Color3.fromRGB(190, 150, 255), weapon = "sage_staff", look = { hair = "k_bob", hairDye = "navy", skin = "light", face = "soft", figure = "feminine" } },
	{ id = "sable", class = "fighter", dx = -2.4, z = 729.5, at = 0.15, color = Color3.fromRGB(255, 200, 110), weapon = "ogre_greatsword", look = { hair = "k_braid", hairDye = "jet", skin = "tan", face = "daring", headwear = "sable_rings" } },
	{ id = "tor", class = "tanker", dx = 2.4, z = 731, at = 0, color = Color3.fromRGB(255, 190, 90), weapon = "bulwark", look = { hair = 0, hairDye = "jet", skin = "umber", face = "resolute", beard = "full" } },
	{ id = "vesper", class = "assassin", dx = 6.8, z = 730, at = 0.35, color = Color3.fromRGB(120, 230, 255), weapon = "shadowglass", look = { hair = "k_messy", hairDye = "white", skin = "tan", face = "smirk" } },
	{ id = "lyra", class = "healer", dx = 11.2, z = 733.5, at = 0.75, color = Color3.fromRGB(150, 255, 210), weapon = "mercy_lantern", look = { hair = "k_twin_buns", hairDye = "peach", skin = "tan", face = "smile", headwear = "lyra_pins", figure = "feminine" } },
}
OpeningCutscene.PARTY = PARTY
OpeningCutscene.CHILD = { look = { hair = "k_messy", hairDye = "jet", skin = "light", face = "curious", top = "hoodie", topColor = "navy", trim = "crimson", bottom = "cargo", bottomColor = "charcoal", shoes = "sneakers", extra = "scarf", build = "slim" }, scale = 0.62 }
-- who it grows up to be, when nobody has made a Hunter yet: the same face, the same red scarf
OpeningCutscene.GROWN = { preset = "fighter_c", look = { hair = "k_messy", hairDye = "jet", skin = "light", face = "calm", trim = "crimson", back = "long_scarf", backColor = "crimson", extra = "none" }, weapon = "crystal_longsword", rank = 3, class = "fighter" }
-- (white: it reads against a dark street, and the Gate's blue runs along its edges)
local BEAST = "ice_bear_alpha"
local CROWD = {
	{ -9.5, 768, { hair = "k_side_swept", hairDye = "brown", skin = "tan", top = "windbreaker", topColor = "olive", bottom = "cargo", bottomColor = "charcoal", shoes = "sneakers" } },
	{ -5.4, 766.5, { hair = "k_bob", hairDye = "brown", skin = "light", top = "hoodie", topColor = "cream", bottom = "cargo", bottomColor = "navy", shoes = "sneakers", figure = "feminine" } },
	{ 6.2, 767, { hair = "k_wolf", hairDye = "silver", skin = "umber", top = "tee", topColor = "white", bottom = "cargo", bottomColor = "black", shoes = "boots" } },
	{ 10.4, 768.6, { hair = "k_braid", hairDye = "jet", skin = "fair", top = "windbreaker", topColor = "crimson", bottom = "cargo", bottomColor = "charcoal", shoes = "sneakers", figure = "feminine" } },
}

-- ── the shots: how long, and the camera at k (0 to 1) of it: eye, look, fov ───────────────────
local function ease(k: number): number
	k = math.clamp(k, 0, 1)
	return k * k * (3 - 2 * k)
end
local function out(k: number): number
	k = math.clamp(k, 0, 1)
	return 1 - (1 - k) ^ 3
end
local function mix(a: number, b: number, k: number): number
	return a + (b - a) * k
end
local V = Vector3.new
local function rot(deg: number): CFrame
	return CFrame.Angles(math.rad(deg), 0, 0)
end
-- (each: x from the street's middle, y, z)
local SHOTS: { [string]: any } = {
	city = { d = 2.5, cam = function(k)
		local e = ease(k)
		return V(mix(-9, 0, e), mix(66, 30, e), mix(916, 846, e)), V(0, mix(34, 20, e), 660), mix(56, 48, e)
	end },
	child = { d = 2, cam = function(k)
		return V(mix(2.6, 2.1, k), 2.3, mix(742.6, 743.2, k)), V(0.1, 2.95, CHILD_Z), 38
	end },
	arrival = { d = 3.05, cam = function(k)
		return V(mix(3.2, 2.9, out(k)), mix(2.9, 2.7, k), mix(754.6, 753.6, out(k))), V(1.9, 6.6, 716), 54
	end },
	faceTank = { d = 0.8, cam = function(k)
		return V(mix(0.6, 0.9, k), 3.4, mix(723.2, 723.7, k)), V(2.5, 4.3, 731), 40
	end },
	faceMage = { d = 0.8, cam = function(k)
		return V(mix(-9.4, -9.1, k), 3.9, mix(724.8, 725.3, k)), V(-6.5, 4.5, 732), 38
	end },
	faceBlade = { d = 0.8, cam = function(k)
		return V(mix(9.6, 9.3, k), 3.6, mix(722.6, 723.1, k)), V(6.7, 4.2, 730), 38
	end },
	lunge = { d = 1.3, cam = function(k)
		-- (low behind the child, the Gate square behind the thing in the air: its outline is the shot)
		return V(mix(-2.6, -2.2, k), 4.7, mix(755.8, 755.4, k)), V(0, mix(9.5, 10.5, k), 690), mix(52, 56, k)
	end },
	block = { d = 2.05, cam = function(k)
		-- (low and wide, from the shield's side: its head, the shield and the child in one picture)
		return V(mix(-18.2, -16.8, out(k)), 1.7, mix(746.2, 745.4, out(k))), V(0, mix(5.2, 5, out(k)), 740.4), mix(52, 48, out(k))
	end },
	boy = { d = 0.95, cam = function(k)
		-- (what it was all for: close, his eyes on the one with the shield)
		return V(mix(-2.7, -2.45, k), 2.75, mix(745.1, 745.3, k)), V(0.05, 2.95, CHILD_Z), 30
	end },
	promise = { d = 2.4, cam = function(k)
		return V(mix(1.95, 1.75, k), 3.25, mix(753.4, 753.1, k)), V(-0.5, 4.2, 742), 40
	end },
	childLast = { d = 0.9, cam = function(k)
		return V(0, 2.9, mix(743.7, 743.8, k)), V(0, 2.9, CHILD_Z), 34
	end },
	you = { d = 1.7, cam = function(k)
		-- (the last shot's frame, the size of a grown body: the cut lands on the same face)
		return V(0, 4.68, mix(740.2, 740.5, k)), V(0, 4.68, CHILD_Z), 34
	end },
	walk = { d = 1.7, cam = function(k)
		return V(mix(2.9, 2.5, k), mix(4.6, 4.9, k), mix(757, 750, k)), V(0, mix(8, 10, k), 660), 52
	end },
	enter = { d = 2.1, cam = function(k)
		return V(mix(-7, -5.4, out(k)), mix(2.2, 2.6, k), mix(694, 689, out(k))), V(0, mix(12, 11, k), GATE_Z), mix(58, 52, out(k))
	end },
	name = { d = 1.9, cam = function(_k)
		return V(0, 14, 672), V(0, 20, GATE_Z), 50
	end },
}
local ORDER = {
	full = { "city", "child", "arrival", "faceTank", "faceMage", "faceBlade", "lunge", "block", "boy", "promise", "childLast", "you", "walk", "enter", "name" },
	short = { "you", "walk", "enter", "name" },
}
function OpeningCutscene.plan(pref: string?): any
	local list, t = {}, 0
	for _, id in ORDER[if pref == "full" then "full" else "short"] do
		local s = SHOTS[id]
		table.insert(list, { id = id, at = t, d = s.d, cam = s.cam })
		t += s.d
	end
	return { shots = list, length = t }
end

-- ── the words on it ─────────────────────────────────────────────────────────
local LINES = {
	city = { 0.5, "The night the Gate opened, you were six." },
	promise = { 0.7, "One day, that's you." },
	you = { 0.35, "Twelve years later." },
}

-- ── getting it ready ─────────────────────────────────────────────────────────
-- everybody who is in it, built in the wings while the loading screen is up (client/init.client): the
-- street standing, each body whole and dressed, its sounds and pictures here. Returns at once:
--     prep.count(pref) -> done, total      prep.whole(pref) -> boolean      prep.why
-- "short" only needs you and the street. Nobody is shown who isn't whole (OpeningCutscene.play)
local function facing(Skyline: any): CFrame
	return CFrame.lookAt(Vector3.zero, (Skyline.point(CX, 0.4, 600) - Skyline.point(CX, 0.4, 700)).Unit)
end
local FEW = { you = true }
function OpeningCutscene.prepare(pref: string?, who: any?): any
	local full = pref == "full"
	local Skyline = optional("BackdropSkyline")
	local Ready = optional("FigureReady")
	local folder = Instance.new("Folder")
	folder.Name = "OpeningCutscene"
	folder:SetAttribute("ClientScene", true)
	local prep: any = { cast = {}, all = {}, folder = folder, gone = false, made = 0, lost = 0, of = if full then 13 else 1, sounds = false }
	local function add(id: string, a: any?, dx: number, z: number)
		prep.made += 1
		if not a then
			prep.lost += 1
			prep.why = id .. " couldn't be built"
			return
		end
		if prep.gone then
			a:destroy()
			return
		end
		a:hide()
		a.home = folder
		a:place(CFrame.new(Skyline.point(CX + dx, 0.4, z)) * facing(Skyline))
		prep.cast[id] = a
		table.insert(prep.all, a)
		task.wait()
	end
	function prep.count(p: string?, dressed: boolean?): (number, number)
		local whole = p == "full"
		local done, total = 0, 1
		if Skyline and Skyline.isReady() and Skyline.stage("arrival") ~= nil then
			done += 1
		end
		if whole then
			total += 1
			done += if prep.sounds then 1 else 0
		end
		for id, a in prep.cast do
			if whole or FEW[id] then
				local ok, d, t = pcall(Ready.count, a.model, dressed)
				local fine, why = a:whole()
				total += 1 + (if ok then t else 0)
				done += (if fine then 1 else 0) + (if ok then d else 0)
				if not fine then
					prep.why = id .. ": " .. tostring(why)
				end
			end
		end
		if whole then
			total += math.max(0, prep.of - prep.made) + prep.lost
		elseif not prep.cast.you then
			total += 1
		end
		return done, total
	end
	function prep.whole(p: string?, dressed: boolean?): boolean
		if prep.gone or not Ready then
			return false
		end
		if not prep.cast.you or (p == "full" and not (prep.built and prep.cast.child and prep.cast.tor)) then
			return false
		end
		local d, t = prep.count(p, dressed)
		return d >= t
	end
	function prep.destroy()
		prep.gone = true
		for _, a in prep.all do
			a:destroy()
		end
		folder:Destroy()
	end
	task.spawn(function()
		local ok, err = pcall(function()
			Skyline.build()
			while not prep.gone and not Skyline.isReady() do
				task.wait()
			end
			if prep.gone then
				return
			end
			Skyline.cinematic(true)
			Skyline.shot("arrival", true) -- (its street goes up now, not when the film begins)
			local room = Actors.wings() or folder
			local G = who or OpeningCutscene.GROWN
			local you = Actors.person(room, { name = "You", preset = G.preset, look = G.look, weapon = if G.weapon then (if type(G.weapon) == "table" then G.weapon else { base = G.weapon, stars = 3 }) else nil, rank = G.rank, class = G.class, civilian = G.civilian, accessories = G.accessories })
			if you then
				you:sheathe(true)
			end
			add("you", you, 0, CHILD_Z)
			if full then
				add("child", Actors.person(room, { name = "Child", look = OpeningCutscene.CHILD.look, civilian = true, scale = OpeningCutscene.CHILD.scale }), 0, CHILD_Z)
				for _, p in PARTY do
					if prep.gone then
						return
					end
					add(p.id, Actors.person(room, { name = p.id, preset = p.id, look = p.look, weapon = { base = p.weapon, stars = 3 }, rank = 6, class = p.class }), p.dx, p.z)
				end
				add("beast", Actors.monster(room, BEAST), 0, GATE_Z)
				local crowd = if Skyline.isLite() then 3 else 4
				prep.of = 9 + crowd
				for i = 1, crowd do
					if prep.gone then
						return
					end
					local c = CROWD[i]
					add("crowd" .. i, Actors.person(room, { name = "Crowd" .. i, look = c[3], civilian = true }), c[1], c[2])
				end
			end
			prep.built = true
		end)
		if not ok then
			prep.why = tostring(err)
		end
	end)
	-- (its sounds and pictures: asked for now, and waited for a few seconds, never for good)
	task.spawn(function()
		task.delay(6, function()
			prep.sounds = true
		end)
		pcall(function()
			local shared = ReplicatedStorage:WaitForChild("LifeSim", 5) :: any
			local m = (require(shared:WaitForChild("Config", 5)) :: any).music
			local list = m and m.enabled ~= false and m.moods and m.moods[(m.places and m.places.opening) or "hero"]
			local want: { any } = {}
			if list and list[1] then
				table.insert(want, "rbxassetid://" .. tostring(list[1]))
			end
			game:GetService("ContentProvider"):PreloadAsync(want)
		end)
		prep.sounds = true
	end)
	return prep
end

-- ── playing it ──────────────────────────────────────────────────────────────
function OpeningCutscene.play(pref: string?, cancelled: (() -> boolean)?, reveal: (() -> ())?, opts: any?)
	local full = pref == "full"
	local o = opts or {}
	local player = Players.LocalPlayer
	local playerGui = player and player:WaitForChild("PlayerGui", 10)
	local Skyline = optional("BackdropSkyline")
	if not (playerGui and Skyline and Skyline.hold) then
		return
	end
	local WorldSfx, UiSounds = optional("WorldSfx"), optional("UiSounds")
	local uiFolder = script.Parent:WaitForChild("UI")
	local Theme = require(uiFolder:WaitForChild("Theme"))
	local Logo = require(uiFolder:WaitForChild("Logo"))
	local okMotion, Motion = pcall(function()
		return require(uiFolder:WaitForChild("Motion"))
	end)
	local calm = okMotion and Motion and Motion.reduced and Motion.reduced() == true
	local C, F = Theme.colors, Theme.fonts

	local live = true
	local skipped = false
	local bin: { any } = {} -- what's put away at the end, whatever happens
	local plan = OpeningCutscene.plan(pref)

	-- ── the screen: black until the first frame is ready ──
	local gui = Instance.new("ScreenGui")
	gui.Name = "OpeningCutsceneGui"
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 100
	gui.ResetOnSpawn = false
	gui.Parent = playerGui
	local function frame(props: any): Frame
		local f = Instance.new("Frame")
		f.BorderSizePixel = 0
		f.BackgroundColor3 = C.shade
		for k, v in props do
			(f :: any)[k] = v
		end
		f.Parent = gui
		return f
	end
	-- (Active: while the film is up no press goes through it to the title building behind)
	local fade = frame({ Name = "Fade", Size = UDim2.fromScale(1, 1), ZIndex = 8, Active = true })
	local barTop = frame({ Name = "BarTop", Size = UDim2.fromScale(1, 0.085), BackgroundColor3 = Color3.new(0, 0, 0), ZIndex = 5 })
	local barLow = frame({ Name = "BarLow", Size = UDim2.fromScale(1, 0.085), AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.new(0, 0, 0), ZIndex = 5 })
	local vp = Vector2.new(1280, 720)
	pcall(function()
		vp = Workspace.CurrentCamera.ViewportSize
	end)
	local small = math.min(vp.X, vp.Y) < 500
	local caption = Instance.new("TextLabel")
	caption.Name = "Caption"
	caption.AnchorPoint = Vector2.new(0.5, 1)
	caption.Position = UDim2.new(0.5, 0, 0.915, -14)
	caption.Size = UDim2.new(0.88, 0, 0, if small then 52 else 64)
	caption.BackgroundTransparency = 1
	caption.FontFace = F.title
	caption.TextSize = if small then 22 else 28
	caption.TextWrapped = true
	caption.TextYAlignment = Enum.TextYAlignment.Bottom
	caption.TextColor3 = C.text
	caption.TextStrokeColor3 = Color3.new(0, 0, 0)
	caption.TextStrokeTransparency = 1
	caption.TextTransparency = 1
	caption.Text = ""
	caption.ZIndex = 6
	caption.Parent = gui
	local function tween(obj: Instance, t: number, goal: any)
		pcall(function()
			TweenService:Create(obj, TweenInfo.new(if calm then math.min(t, 0.2) else t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
		end)
	end
	local function say(text: string?)
		if text then
			caption.Text = text
			tween(caption, 0.35, { TextTransparency = 0, TextStrokeTransparency = 0.6 })
		else
			tween(caption, 0.25, { TextTransparency = 1, TextStrokeTransparency = 1 })
		end
	end

	local logo: any = nil
	-- ── skip: there from the first moment, and on every kind of input ──
	local skip = Instance.new("TextButton")
	skip.Name = "Skip"
	skip.AnchorPoint = Vector2.new(1, 1)
	skip.Position = UDim2.new(1, -20, 1, -16)
	skip.Size = UDim2.fromOffset(if small then 104 else 120, 48)
	skip.AutoButtonColor = false
	skip.BackgroundColor3 = C.panel
	skip.BackgroundTransparency = 0.25
	skip.BorderSizePixel = 0
	skip.FontFace = F.display
	skip.Text = "SKIP"
	skip.TextSize = 17
	skip.TextColor3 = C.text
	skip.ZIndex = 20
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0, 8)
	round.Parent = skip
	local edge = Instance.new("UIStroke")
	edge.Color, edge.Transparency, edge.ApplyStrokeMode = C.strokeHi, 0.7, Enum.ApplyStrokeMode.Border
	edge.Parent = skip
	skip.Parent = gui
	if okMotion and Motion and Motion.attach then
		pcall(Motion.attach, skip)
	end
	local function doSkip()
		skipped = true
	end
	table.insert(bin, skip.Activated:Connect(doSkip))
	local KEYS = { Space = true, Escape = true, Return = true, ButtonA = true, ButtonB = true, ButtonStart = true }
	table.insert(bin, UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode and KEYS[input.KeyCode.Name] then
			doSkip()
		end
	end))

	-- ── sound: everything it starts is stopped with it ──
	local loops: { any } = {}
	local function snd(fn: () -> any?): any
		if not live or not WorldSfx then
			return nil
		end
		local ok, h = pcall(fn)
		if ok and type(h) == "table" and h.stop then
			table.insert(loops, h)
			return h
		end
		return nil
	end
	local function ui(name: string, volume: number?)
		if UiSounds and live then
			pcall(UiSounds.play, name, { volume = volume or 0.5 })
		end
	end
	local music: Sound? = nil
	local musicFull = 0
	local function level(k: number, t: number)
		if music then
			tween(music, t, { Volume = musicFull * k })
		end
	end
	-- the track's biggest part begins `ahead` seconds from now (moved while it is silent: the drop is
	-- the blow, the choir is you, grown)
	local riseAt = 0
	local function leap(ahead: number)
		if music and riseAt > ahead then
			(music :: Sound).TimePosition = riseAt - ahead
		end
	end
	pcall(function()
		local shared = ReplicatedStorage:WaitForChild("LifeSim", 5) :: any
		local m = (require(shared:WaitForChild("Config", 5)) :: any).music
		riseAt = tonumber(m and m.openingRise) or 0
		local list = m and m.enabled ~= false and m.moods and m.moods[(m.places and m.places.opening) or "hero"]
		local mine = player:GetAttribute("IntroMusic")
		musicFull = (m and m.volume or 0.35) * (if type(mine) == "number" then mine else 0.6) * 1.4
		if list and #list > 0 and musicFull > 0 then
			local s = Instance.new("Sound")
			s.Name = "OpeningMusic"
			s.SoundId = "rbxassetid://" .. tostring(list[1])
			s.Volume = 0
			s.Looped = true
			s.Parent = game:GetService("SoundService")
			music = s
		end
	end)

	-- ── everything back as it was: at the end, on a skip, and if it breaks ──
	local folder = Instance.new("Folder")
	folder.Name = "OpeningCutscene"
	folder:SetAttribute("ClientScene", true)
	local grade = Instance.new("ColorCorrectionEffect")
	grade.Name = "OpeningGrade"
	local prep: any = o.prep
	local unready: string? = nil
	local ended = false
	local function finish()
		if ended then
			return
		end
		ended = true
		live = false
		pcall(Skyline.hold, nil)
		pcall(Skyline.cinematic, false)
		for _, c in bin do
			pcall(function()
				c:Disconnect()
			end)
		end
		for _, h in loops do
			pcall(h.stop, h, 0.5)
		end
		if music then
			local m = music
			-- (long enough to lie under the title's own music as that comes up: no silence between)
			tween(m, 2.5, { Volume = 0 })
			task.delay(2.6, function()
				m:Destroy()
			end)
		end
		folder:Destroy()
		if prep then
			prep.destroy()
		end
		grade:Destroy()
	end

	local okPlay, err = pcall(function()
		-- the city, on its street (the loading screen is still up)
		Skyline.build()
		local stopBy = os.clock() + 12
		local function hold(cond: () -> boolean): boolean
			while live and not skipped and not cond() do
				if os.clock() > stopBy or (cancelled and cancelled()) then
					return false
				end
				task.wait()
			end
			return not skipped
		end
		if not hold(Skyline.isReady) then
			unready = "the city isn't up"
			return
		end
		Skyline.cinematic(true)
		Skyline.shot("arrival", true)
		local camera = Workspace.CurrentCamera :: Camera
		camera.CameraType = Enum.CameraType.Scriptable
		local function look(shot: any, k: number)
			local eye, to, fov = shot.cam(k)
			-- (a phone held upright: the same subject, further round)
			local size = camera.ViewportSize
			local aspect = size.X / math.max(1, size.Y)
			if aspect < 1.2 then
				fov += 18 * math.clamp((1.2 - aspect) / 0.7, 0, 1)
			end
			return Skyline.point(CX + eye.X, eye.Y, eye.Z), Skyline.point(CX + to.X, to.Y, to.Z), fov
		end
		local first = plan.shots[1]
		do
			local eye, to, fov = look(first, 0)
			camera.CFrame, camera.FieldOfView = CFrame.lookAt(eye, to), fov
		end
		if not hold(function()
			return Skyline.stage("arrival") ~= nil
		end) then
			unready = "the street isn't up"
			return
		end
		local set = Skyline.stage("arrival")
		local gate = set.streetGate
		local lite = Skyline.isLite()
		grade.Contrast, grade.Saturation = 0.06, 0.04
		grade.Parent = Lighting
		if full then
			StageFx.warm()
		end

		-- the actors, each on its mark (made before the first frame: nothing is built mid-shot)
		if not prep then
			prep = OpeningCutscene.prepare(pref, o.you)
		end
		-- (whole, or it isn't shown: the whole film, else its short end, which only needs you)
		local wait_ = os.clock() + (if o.prep then 1.5 else 9)
		hold(function()
			return prep.whole(pref) or os.clock() > wait_
		end)
		if skipped or not live then
			return
		end
		if not prep.whole(pref, true) then
			if full and prep.whole("short", true) then
				full = false
				plan = OpeningCutscene.plan("short")
			else
				unready = prep.why or "it wasn't built in time"
				return
			end
		end
		local cast, all = prep.cast, prep.all
		folder:Destroy()
		folder = prep.folder
		folder.Parent = Workspace
		for id, a in cast do
			-- (who is in the first picture comes on; the rest wait for their moment)
			if full and (id == "child" or string.sub(id, 1, 5) == "crowd") then
				a:show()
			end
		end
		local you, tor = cast.you, cast.tor
		local function mark(dx: number, z: number, y: number?): Vector3
			return Skyline.point(CX + dx, y or 0.4, z)
		end
		local toGate = facing(Skyline)
		local fx = StageFx.new(folder, { lite = lite })
		-- one lamp of our own on whoever the shot is about: the Gate's light on a face
		local key = fx:lamp(BLUE, 16, 0)
		local warm = fx:lamp(LAMP, 14, 0)
		-- (and the Gate's thin blue edge down one side of them)
		local rim = fx:lamp(BLUE, 16, 0)

		local shake = 0
		local slow = 1 -- (time itself, for the one blow that matters)
		local child, beast = cast.child, cast.beast
		local gateAt = Skyline.point(CX, 20.5, GATE_Z)

		-- ── what happens in each shot: { seconds into it, fn } ──
		local cues: { [string]: { any } } = {
			city = {
				{ 0, function()
					level(0.75, 1.6)
					snd(function()
						return WorldSfx.play("nightWind")
					end)
					snd(function()
						return WorldSfx.gate("hum", gateAt, { rank = 6, near = 60, far = 400, volume = 1.2 })
					end)
					snd(function()
						return WorldSfx.city("siren", mark(-21, 776, 5), { volume = 0.35 })
					end)
					for i = 1, 4 do
						local c = cast["crowd" .. i]
						if c then
							c:snap(if i % 2 == 0 then "wonder" else "ease"):look(gateAt)
						end
					end
				end },
			},
			child = {
				{ 0, function()
					child:snap("huddle")
					key.set(mark(4.6, 744.6, 4.8), 3.4, LAMP, 20)
					rim.set(mark(-2.6, 750.6, 4.2), 5, BLUE, 12)
				end },
				{ 0.9, function()
					-- the ground jumps; the head comes up
					if gate then
						gate:surge(0.8)
					end
					shake = 0.5
					snd(function()
						return WorldSfx.gate("surge", gateAt, { rank = 5, volume = 1.3 })
					end)
					child:pose("wonder", 5):look(gateAt)
				end },
			},
			arrival = {
				{ 0, function()
					key.set(mark(0, 743, 9), 3.2, Color3.fromRGB(214, 226, 255), 30)
					rim.set(mark(-2, 746, 4.6), 3, BLUE, 12)
					warm.set(mark(3.4, 751.4, 4.6), 1.5)
					child:look(nil)
					for _, p in PARTY do
						local a = cast[p.id]
						if a then
							task.delay(p.at * 1.25 + 0.15, function()
								if not live or a.dead then
									return
								end
								local g = mark(p.dx, p.z)
								fx:arrive(g, p.color)
								a:show()
								a:snap("land")
								shake = math.max(shake, 0.55)
								snd(function()
									return WorldSfx.magic("lightning", "impact", g, { volume = 0.9, pitch = 0.85 + p.at * 0.3 })
								end)
								task.delay(0.42, function()
									if live and not a.dead then
										a:stance(6)
									end
								end)
							end)
						end
					end
				end },
				{ 1.6, function()
					child:look(mark(2.4, 731, 6))
				end },
			},
			faceTank = {
				{ 0, function()
					warm.off()
					rim.off()
					key.set(mark(0.4, 725, 5.4), 3)
					if tor then
						tor:snap("brace")
						snd(function()
							return WorldSfx.weapon("shield", "equip", tor:chest(), { power = 1 })
						end)
					end
				end },
			},
			faceMage = {
				{ 0, function()
					local m = cast.ione
					if m then
						key.set(mark(-8.4, 726, 5.6), 2.6, PARTY[2].color)
						m:blow(1, "from", 12)
						fx:charge(m:hand() + V(0, 3.4, 0), PARTY[2].color, 0.75)
						snd(function()
							return WorldSfx.magic("arcane", "cast", m:hand())
						end)
					end
				end },
			},
			faceBlade = {
				{ 0, function()
					local a = cast.vesper
					if a then
						key.set(mark(8.6, 724.4, 5.2), 3, PARTY[5].color)
						a:blow(2, "from", 14)
						snd(function()
							return WorldSfx.weapon("daggers", "equip", a:hand(), { stars = 3 })
						end)
					end
				end },
			},
			lunge = {
				{ 0, function()
					level(0.35, 0.3)
					child:snap("wonder")
					-- (light on its face from our side, and a little on the child's back)
					key.set(mark(-5, 733, 9), 4, Color3.fromRGB(196, 216, 255), 44)
					warm.set(mark(-2.6, 754.4, 5.4), 1.3)
					-- (the Gate flares behind it: the light it is cut out of)
					rim.set(mark(0, 684, 22), 9, BLUE, 46)
					if gate then
						gate:surge(2)
					end
					shake = 0.9
					snd(function()
						return WorldSfx.gate("surge", gateAt, { rank = 6, volume = 1.6 })
					end)
					if beast then
						beast:show()
						beast:hold({ Jaw = rot(16), Head = rot(6) }, 14)
						beast:place(CFrame.new(mark(0, GATE_Z + 6)) * toGate * CFrame.Angles(0, math.pi, 0))
						beast.model:SetAttribute("Moving", true)
						beast:walk(mark(0, 684), 0.4, { ease = "in" })
						snd(function()
							return WorldSfx.monster("hound", "roar", beast.root, { volume = 1.5 })
						end)
					end
				end },
				{ 0.4, function()
					-- over their heads, at the one who can't run
					if beast then
						beast.leap = { t = 0, d = 0.9, from = mark(0, 684), to = mark(0, 736.5), high = 12 }
						beast:hold({ Jaw = rot(38), Head = rot(8), Body = rot(9), LegR1 = rot(74), LegL1 = rot(58), LegR2 = rot(-46), LegL2 = rot(-34) }, 12)
					end
					if tor then
						-- (he runs for the child as it goes over: he is there when it lands)
						tor:walk(mark(5.6, 741), 0.6, { ease = "in" })
					end
					if cast.sable then
						-- (and she throws herself out from under it)
						cast.sable:walk(mark(-5, 728.6), 0.3, { ease = "in" })
					end
					child:pose("flinch", 9)
				end },
				{ 0.62, function()
					-- time holds its breath with it in the air, black against the Gate
					slow = 0.2
				end },
				{ 0.74, function()
					slow = 1
				end },
			},
			block = {
				{ 0, function()
					-- and somebody is there
					if tor then
						tor:place(CFrame.new(mark(0, 743.4)) * toGate)
						tor:snap("brace")
					end
					for _, id in { "vesper", "ione", "redline" } do
						if cast[id] then
							cast[id]:hide() -- (between us and it)
						end
					end
					child:snap("flinch")
					if beast then
						-- (the last of its fall, so the eye has where it comes from before it lands)
						beast:place(CFrame.new(mark(0, 729, 5)) * toGate * CFrame.Angles(0, math.pi, 0))
						beast.leap = { t = 0, d = 0.12, from = mark(0, 729, 5), to = mark(0, 732.6), high = 0 }
						beast:hold({ Jaw = rot(40), Head = rot(2), Body = rot(10), LegR1 = rot(64), LegL1 = rot(78) }, 40)
					end
					-- (one light for each of the three: its head, the shield, the child)
					key.set(mark(-7, 744, 8), 2.1, Color3.fromRGB(255, 226, 190), 26)
					warm.set(mark(-3, 748, 4.6), 1.8)
					rim.set(mark(4, 731, 13), 6, BLUE, 28)
				end },
				{ 0.12, function()
					local at = mark(0, 740.6, 4)
					if beast then
						beast.leap = nil
						beast:place(CFrame.new(mark(0, 732.6)) * toGate * CFrame.Angles(0, math.pi, 0))
						-- (both paws on the shield, its head over the top of it)
						beast:hold({ Jaw = rot(30), Head = rot(-16), Body = rot(7), LegR1 = rot(58), LegL1 = rot(72) }, 16)
					end
					fx:blow(at, mark(0, 740.6, 0.5), PARTY[4].color, (mark(0, 730, 7) - at).Unit, 10, { beast and beast.model, tor and tor.model, child and child.model })
					shake = 1.6
					slow = 0.25
					snd(function()
						return WorldSfx.weapon("shield", "crit", at, { power = 3, volume = 1.4 })
					end)
					ui("slam", 0.5)
				end },
				{ 0.24, function()
					slow = 1
				end },
				{ 0.62, function()
					-- the blade, from the side nobody was watching
					local a = cast.vesper
					if a then
						a:show()
						a:place(CFrame.new(mark(6.2, 733.2)) * CFrame.lookAt(Vector3.zero, (mark(0, 733.4) - mark(6.2, 733.2)).Unit))
						a:blow(2, "from", 30)
						a:snap(a.goal)
						a:blow(2, "to", 22)
						fx:slash(CFrame.new(mark(0.6, 734.8, 4.6)) * CFrame.lookAt(Vector3.zero, (mark(-6, 736) - mark(6, 733)).Unit) * CFrame.Angles(0, 0, math.rad(24)), PARTY[5].color, 15, 0.34)
						snd(function()
							return WorldSfx.weapon("daggers", "crit", mark(0, 735, 4), { stars = 3, power = 2 })
						end)
					end
				end },
				{ 0.79, function()
					if beast then
						fx:shatter(beast.model, BLUE)
						fx:flash(mark(0, 735, 5), BLUE, 7, 0.45)
						snd(function()
							return WorldSfx.magic("ice", "impact", mark(0, 735, 4), { volume = 1.1 })
						end)
					end
					shake = 0.8
					level(0, 0.25) -- (and then nothing: the quiet is the point)
				end },
				{ 1.5, function()
					if cast.vesper then
						cast.vesper:pose("ease", 4)
					end
					if tor then
						tor:pose("proud", 4)
					end
					child:pose("huddle", 4)
				end },
			},
			boy = {
				{ 0, function()
					-- (it is still coming down round him, blue; he has forgotten to be afraid)
					child:snap("wonder")
					child:look(mark(0, 743.4, 5.2))
					key.set(mark(-3.6, 744.4, 5), 3.2, Color3.fromRGB(196, 220, 255), 16)
					rim.set(mark(2.6, 751, 4.4), 5, BLUE, 12)
					warm.set(mark(3, 746, 3.4), 1.4)
					fx:flash(mark(1.4, 747, 5.2), BLUE, 1.2, 0.5)
				end },
			},
			promise = {
				{ 0, function()
					leap(SHOTS.promise.d + SHOTS.childLast.d)
					level(0.4, 1.6)
					for _, id in { "ione", "redline" } do
						if cast[id] then
							cast[id]:show()
						end
					end
					key.set(mark(2.6, 746.6, 6.2), 2.2, BLUE)
					rim.set(mark(-2.4, 746.4, 4.4), 3.4, BLUE, 12)
					warm.set(mark(2.8, 754.6, 5.4), 1.7)
					if tor then
						tor:place(CFrame.new(mark(-0.6, 742.6)) * toGate)
						tor:snap("proud")
						tor:face(mark(0, CHILD_Z), 7)
						tor:pose("bend", 4)
					end
					child:look(mark(-0.6, 742.6, 5))
					child:snap("wonder")
				end },
			},
			childLast = {
				{ 0, function()
					if tor then
						tor:hide()
					end
					warm.off()
					key.set(mark(3.6, 744.2, 4.8), 3.4, LAMP, 20)
					rim.set(mark(-2.6, 750.4, 4.4), 5, BLUE, 12)
					child:snap("stand")
					child:look(nil)
				end },
			},
			you = {
				{ 0, function()
					-- the same street, first light, twelve years on
					for id, a in cast do
						if id ~= "you" then
							a:hide()
						end
					end
					if full then
						Skyline.shot("arrivalDawn", true)
					end
					if not full then
						leap(0.6)
					end
					level(1, 0.6)
					if full then
						ui("slam", 0.35)
					end
					if you then
						you:show()
						you:place(CFrame.new(mark(0, CHILD_Z)) * toGate)
						you:snap("stand")
					end
					key.set(mark(5, 742, 7.4), 3.6, LAMP, 26)
					rim.set(mark(-3.8, 751.4, 6.6), 5, BLUE, 16)
				end },
			},
			walk = {
				{ 0, function()
					rim.off()
					key.set(mark(0, 744, 8), 1.6, BLUE, 24)
					warm.set(mark(2.4, 755.5, 7), 1.6)
					-- (the one with the shield is at the cordon, to see it)
					if tor and full then
						tor:show()
						tor:place(CFrame.new(mark(6.4, 738)) * toGate)
						tor:snap("proud")
						tor:face(mark(0, 741))
					end
					if you then
						you:walk(mark(0, 737.5), 1.7, { over = { la = { 6, 9, 0 } } })
					end
				end },
				{ 0.4, function()
					if tor and full then
						tor:look(mark(0, 738, 4.6))
					end
				end },
			},
			enter = {
				{ 0, function()
					if tor then
						tor:hide()
					end
					key.set(mark(0, 668, 8), 2, BLUE)
					warm.set(mark(-3, 684, 5), 1.4)
					if you then
						you:sheathe(false)
						you:place(CFrame.new(mark(0, 676)) * toGate)
						you:walk(mark(0, GATE_Z + 3), 1.95, { over = { ra = { 12, 16, 0 } } })
					end
					if gate then
						gate:surge(0.9)
					end
					snd(function()
						return WorldSfx.gate("surge", gateAt, { rank = 5 })
					end)
				end },
				{ 1.62, function()
					fade.BackgroundColor3 = Color3.fromRGB(206, 230, 255) -- art: the picture's own light
					tween(fade, 0.36, { BackgroundTransparency = 0 })
					snd(function()
						return WorldSfx.gate("enter", gateAt, { rank = 6, volume = 1.5 })
					end)
					if gate then
						gate:surge(1.5)
					end
				end },
			},
			name = {
				{ 0, function()
					if you then
						you:hide()
					end
					key.off()
					barTop.Visible, barLow.Visible = false, false
					skip.Visible = false
					fade.BackgroundTransparency = 0
					tween(fade, 0.4, { BackgroundColor3 = C.shade })
					logo = Logo.build(gui, { size = Logo.sizeFor(vp), z = 10 })
					logo.frame.Position = UDim2.fromScale(0.5, 0.5)
					logo.reveal(0.12)
					ui("intro", 0.6)
				end },
			},
		}
		if not full then
			-- (the short way in begins on the street at first light)
			table.insert(cues.you, 1, { 0, function()
				snd(function()
					return WorldSfx.gate("hum", gateAt, { rank = 6, near = 60, far = 400, volume = 1 })
				end)
			end })
		end

		if not full then
			Skyline.shot("arrivalDawn", true)
			local first1 = plan.shots[1]
			local eye, to, fov = look(first1, 0)
			camera.CFrame, camera.FieldOfView = CFrame.lookAt(eye, to), fov
		end
		-- (its light and its first picture settle)
		local until_ = os.clock() + 0.3
		hold(function()
			return os.clock() > until_
		end)
		if skipped then
			return
		end

		-- ── the clock ──
		local t, at, cueAt = 0, 0, 1
		local now: any = nil
		local over = false
		if music then
			pcall(function()
				(music :: any):Play()
			end)
		end
		local said = false
		local function guarded(fn: () -> ())
			local ok, e = pcall(fn)
			if not ok and not said then
				said = true
				warn("[BitLeveling] the opening: a cue failed: " .. tostring(e))
			end
		end
		Skyline.hold(function(dt: number)
			if ended then
				return
			end
			local step = math.min(dt, 0.1) * slow
			t += step
			-- which shot this is, and what's due in it
			while at < #plan.shots and t >= plan.shots[at + 1].at do
				at += 1
				now = plan.shots[at]
				cueAt = 1
				local line = LINES[now.id]
				say(nil)
				if line then
					local id = now.id
					task.delay(line[1], function()
						if live and now and now.id == id then
							say(line[2])
						end
					end)
				end
			end
			local list = cues[now.id] or {}
			while list[cueAt] and t - now.at >= list[cueAt][1] do
				local fn = list[cueAt][2]
				cueAt += 1
				guarded(fn)
			end
			for _, a in all do
				local leap = a.leap
				if leap then
					leap.t = math.min(leap.d, leap.t + step)
					local k = leap.t / leap.d
					a.ground = CFrame.new(leap.from:Lerp(leap.to, k) + V(0, math.sin(k * math.pi) * leap.high, 0)) * a.ground.Rotation * CFrame.Angles(0, 0, 0)
					a:_put()
				end
				if a.model.Parent and not a.hidden then
					guarded(function()
						a:step(step)
					end)
				end
			end
			local eye, to, fov = look(now, (t - now.at) / now.d)
			local cf = CFrame.lookAt(eye, to)
			if shake > 0.01 and not calm then
				local s = math.min(shake, 1.6) * 0.16
				cf *= CFrame.new(math.noise(t * 17, 1) * s, math.noise(2, t * 19) * s, 0) * CFrame.Angles(math.noise(t * 15, 3) * s * 0.05, 0, math.noise(t * 13, 7) * s * 0.06)
			end
			shake *= math.exp(-dt * 5)
			camera.CameraType = Enum.CameraType.Scriptable
			camera.CFrame = cf
			camera.FieldOfView = fov
			if t >= plan.length then
				over = true
			end
		end)
		task.wait()
		if reveal then
			pcall(reveal)
		end
		tween(fade, 0.5, { BackgroundTransparency = 1 })
		-- (a watchdog: whatever stalls, it ends)
		local by = os.clock() + plan.length * 1.5 + 6
		while live and not over and not skipped and os.clock() < by do
			if cancelled and cancelled() then
				skipped = true
			end
			if not Skyline.held() then
				break -- (it broke, and the skyline took the camera back)
			end
			task.wait()
		end
	end)
	if not okPlay then
		warn("[BitLeveling] the opening broke and was ended: " .. tostring(err))
	elseif unready and not skipped then
		warn("[BitLeveling] the opening wasn't whole in time (" .. unready .. "): straight to the title")
	end

	-- out: to the same dark the title comes up from, the logo still on it
	local cut = skipped or not okPlay or unready ~= nil
	if cut then
		caption.Visible, skip.Visible = false, false
		fade.BackgroundColor3 = C.shade
		tween(fade, 0.2, { BackgroundTransparency = 0 })
		task.wait(0.22)
	end
	fade.BackgroundTransparency = 0
	finish()
	if reveal then
		pcall(reveal)
	end
	-- (the name on the dark until what's next is up, then away: this yields to nobody)
	task.spawn(function()
		barTop.Visible, barLow.Visible, skip.Visible = false, false, false
		if o.ready then
			if not logo then
				logo = Logo.build(gui, { size = Logo.sizeFor(vp), z = 10 })
				logo.frame.Position = UDim2.fromScale(0.5, 0.5)
				logo.reveal(0)
			end
			local by = os.clock() + 15
			while os.clock() < by do
				local ok, yes = pcall(o.ready)
				if not ok or yes then
					break
				end
				task.wait(0.05)
			end
		end
		fade.Active = false -- (from here the presses are the title's)
		tween(fade, 0.45, { BackgroundTransparency = 1 })
		if logo then
			tween(logo.line, 0.2, { TextTransparency = 1 })
			for _, d in logo.word:GetDescendants() do
				if d:IsA("TextLabel") then
					tween(d, 0.25, { TextTransparency = 1 })
				elseif d:IsA("Frame") and d.Name == "Gate" then
					tween(d, 0.25, { BackgroundTransparency = 1 })
				elseif d:IsA("UIStroke") then
					tween(d, 0.25, { Transparency = 1 })
				end
			end
		end
		task.wait(0.5)
		gui:Destroy()
	end)
end

return OpeningCutscene
