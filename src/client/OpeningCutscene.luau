--[[
	THE OPENING (BitLeveling): the night you were six, and the morning it is your turn.

	What happens in it is client/OpeningFilm (its shots; the fight is client/OpeningFight, the promise
	and the morning client/OpeningMorning), on a set of its own, client/OpeningSet: a great bridge over
	a river, broken by a Gate that stands in the water, and the same bridge mended at first light. This
	file gets it ready under the loading screen and plays it: the black, the words, SKIP, the sound and
	the name at the end.

	  FULL, about 37 s, the first time            SHORT, about 8 s, after that
	  1 RIVER    a boat's light finds the bridge    7 YOU
	  2 BUS      it hangs over the edge             8 YOUR TURN
	  3 IT COMES a hand on the road, and a face     9 THE NAME
	  4 THE DROP six Hunters out of the sky
	  5 THE FIGHT hold, freeze, climb, arrow, cut
	  6 PROMISE  "One day, that's you."
	  7 YOU      the same face, twelve years on
	  8 YOUR TURN out through the people, and off the end of the road
	  9 THE NAME the logo, which the title screen keeps

	THE CAMERA is its own from the first frame to the last (after everything else that would move it),
	and goes back as it was at the end, on a skip and if anything breaks; so do the sky, the light and
	the city behind the title (Skyline.film). SKIP, a tap on it, Space, Escape, Enter, or a pad's A, B
	or Start end it at any moment, also while it is still getting ready.

		OpeningCutscene.play(pref?, cancelled?, reveal?, opts?)   yields until it's over or skipped
		    pref "full" | "short"; reveal() the first frame is ready (the loading screen lifts)
		    opts.you = { look, weapon?, rank?, class? }   who it grows up to be (your own Hunter)
		    opts.ready() -> bool    the title is up: until then the logo stays on the dark (the
		                            title's own logo starts in the same spot, so nothing cuts)
		    opts.prep               OpeningCutscene.prepare(pref, who?), begun under the loading screen.
		                            Without it the film gets ready itself, behind its black
		    opts.from               a shot to begin with (the tests, a look at one)
		    If somebody in it isn't whole in time, the short cut plays; if you aren't, none does
		OpeningCutscene.plan(pref) -> { shots, length }        pure (tests, the picture strip)
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")

local Actors = require(script.Parent:WaitForChild("Actors")) :: any
local StageFx = require(script.Parent:WaitForChild("StageFx")) :: any
local OpeningFilm = require(script.Parent:WaitForChild("OpeningFilm")) :: any
local OpeningSet = require(script.Parent:WaitForChild("OpeningSet")) :: any
local function optional(name: string): any
	local ok, m = pcall(function()
		return require(script.Parent:FindFirstChild(name) :: any)
	end)
	return if ok then m else nil
end
local function shared(name: string): any
	local ok, m = pcall(function()
		return require((ReplicatedStorage :: any):FindFirstChild("LifeSim").Hunter:FindFirstChild(name)) :: any
	end)
	return if ok then m else nil
end

local OpeningCutscene = {}
OpeningCutscene.PARTY, OpeningCutscene.CHILD, OpeningCutscene.GROWN = OpeningFilm.PARTY, OpeningFilm.CHILD, OpeningFilm.GROWN
OpeningCutscene.plan = OpeningFilm.plan

-- your own Hunter out of the save (client/Boot's hello.life), once they are one: who walks out at
-- the end, in what they wear, with what they carry. Nobody yet: nil, and GROWN does it
function OpeningCutscene.mine(life: any?): any?
	local ap = life and life.alive and life.appearance
	if type(ap) ~= "table" or type(ap.r6) ~= "table" or (tonumber(ap.rank) or 0) <= 0 then
		return nil
	end
	local OneLook = shared("OneLook")
	local ok, as = pcall(function()
		return table.clone(OneLook.opts(ap))
	end)
	if not ok then
		as = { rank = ap.rank, class = ap.class }
	end
	as.look = ap.r6
	return as
end

-- (a phone or a small screen: the set with half its parts, fewer people behind the ropes)
local function isLite(): boolean
	local Skyline = optional("BackdropSkyline")
	if Skyline and Skyline.isReady() then
		return Skyline.isLite()
	end
	return (Skyline ~= nil and Skyline.quality == "lite") or (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled)
end

-- ── getting it ready ─────────────────────────────────────────────────────────
-- the set and everybody who is in it, built in the wings while the loading screen is up
-- (client/init.client): each body whole and dressed, its sounds here. Returns at once:
--     prep.count(pref) -> done, total      prep.whole(pref) -> boolean      prep.why
-- "short" only needs you and the morning. Nobody is shown who isn't whole (OpeningCutscene.play). The
-- people behind the ropes come last and are waited for by nobody
local SET_STEPS = 12
local KIN = { giant = true }
function OpeningCutscene.prepare(pref: string?, who: any?): any
	local full = pref == "full"
	local Ready = optional("FigureReady")
	local MonsterKit = shared("MonsterKit")
	local lite = isLite()
	local folder = Instance.new("Folder")
	folder.Name = "OpeningWings"
	folder:SetAttribute("ClientScene", true)
	folder.Parent = Workspace
	local people = OpeningFilm.people(pref, who, lite)
	local prep: any = { cast = {}, all = {}, folder = folder, lite = lite, gone = false, playing = false, lost = 0, need = {}, steps = 0, sounds = false }
	for _, p in people do
		if not p.extra then
			table.insert(prep.need, p.id)
		end
	end
	-- (a monster without its meshes is its blocks: whole only where a place builds none at all)
	local function dressed(a: any): boolean
		return not MonsterKit or MonsterKit.off() or a.model:GetAttribute("MonsterDressed") ~= nil or MonsterKit.keyOf(a.model) == nil
	end
	local function done1(id: string, inside: boolean?): (number, number)
		local a = prep.cast[id]
		if not a then
			return 0, 2
		end
		local fine, why = a:whole()
		if fine and KIN[id] and not dressed(a) then
			fine, why = false, "its model isn't here yet"
		end
		local d, t = 0, 0
		if Ready and a.person then
			local ok, x, y = pcall(Ready.count, a.model, inside)
			if ok then
				d, t = x, y
			end
			-- (the wait is over: whoever stands there whole in Roblox's own parts can be shown. A slow phone
			-- never got to see its film for the last few meshes of a sleeve)
			if inside and d < t and Ready.standing(a.model) then
				d = t
			end
		end
		if not fine or d < t then
			prep.why = id .. ": " .. tostring(why or (tostring(d) .. " of " .. tostring(t) .. " pieces"))
		end
		return (if fine then 2 else 0) + d, 2 + t
	end
	function prep.count(p: string?, inside: boolean?): (number, number)
		local whole = p == "full"
		local done, total = (if prep.set then SET_STEPS else math.min(SET_STEPS - 1, prep.steps)), SET_STEPS
		if whole then
			total += 1
			done += if prep.sounds then 1 else 0
			for _, id in prep.need do
				local d, t = done1(id, inside)
				done += d
				total += t
			end
		else
			local d, t = done1("you", inside)
			done += d
			total += t
		end
		return done, total
	end
	function prep.whole(p: string?, inside: boolean?): boolean
		if prep.gone or not prep.set or (p == "full" and not full) then
			return false
		end
		local d, t = prep.count(p, inside)
		return d >= t
	end
	function prep.destroy()
		if prep.gone then
			return
		end
		prep.gone = true
		for _, a in prep.all do
			a:destroy()
		end
		if prep.set then
			prep.set:destroy()
		end
		folder:Destroy()
	end
	task.spawn(function()
		local ok, err = pcall(function()
			local room = Actors.wings() or folder
			local function make(p: any)
				local a = p.make(room)
				if not a then
					prep.lost += 1
					prep.why = p.id .. " couldn't be built"
					return
				end
				if prep.gone then
					a:destroy()
					return
				end
				a:hide()
				a.home = folder
				prep.cast[p.id] = a
				table.insert(prep.all, a)
			end
			if full and MonsterKit then
				pcall(MonsterKit.arm, OpeningFilm.GIANT.id)
			end
			make(people[1]) -- (you: the one everything needs)
			task.wait()
			if prep.gone then
				return
			end
			local set = OpeningSet.build(folder, {
				lite = lite,
				only = if full then nil else "dawn",
				stop = function(): boolean
					prep.steps += 1
					return prep.gone
				end,
			})
			if prep.gone then
				set:destroy()
				return
			end
			prep.set = set
			-- (all of it in place for its first picture: the light is changed when it is played)
			for i = 2, #people do
				-- (whoever is still missing once it plays comes in softly: a figure is a few milliseconds)
				task.wait(if prep.playing then 0.15 else 0)
				if prep.gone then
					return
				end
				make(people[i])
			end
			prep.built = true
		end)
		if not ok and not prep.gone then
			prep.why = tostring(err)
			prep.broken = true
		end
	end)
	-- (your own weapon before the forty others of the film, until it is in your hand)
	task.spawn(function()
		for _ = 1, 120 do
			task.wait(0.5)
			local you = prep.cast.you
			if prep.gone or not Ready or not Ready.hurry or (you and prep.built and Ready.ready(you.model)) then
				return
			elseif you then
				Ready.hurry(you.model)
			end
		end
	end)
	pcall(function()
		(require(script.Parent:WaitForChild("MovieSfx")) :: any).ready((require(script.Parent:WaitForChild("OpeningScore")) :: any).names())
	end)
	-- (its music: asked for now, and waited for a few seconds, never for good)
	task.spawn(function()
		task.delay(6, function()
			prep.sounds = true
		end)
		pcall(function()
			local game_ = ReplicatedStorage:WaitForChild("LifeSim", 5) :: any
			local m = (require(game_:WaitForChild("Config", 5)) :: any).music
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
local STEP = "OpeningFilm"
function OpeningCutscene.play(pref: string?, cancelled: (() -> boolean)?, reveal: (() -> ())?, opts: any?)
	local full = pref == "full"
	local o = opts or {}
	local player = Players.LocalPlayer
	local playerGui = player and player:WaitForChild("PlayerGui", 10)
	if not playerGui then
		return
	end
	local Skyline = optional("BackdropSkyline")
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
	if WorldSfx and WorldSfx.film then
		WorldSfx.film(240) -- (no chime, sparkle or beep while it runs; over in finish)
	end
	local bin: { any } = {} -- what's put away at the end, whatever happens

	-- ── the screen: black until the first frame is ready ──
	local gui = Instance.new("ScreenGui")
	gui.Name = "OpeningCutsceneGui"
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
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
	-- (the cinema: client/OpeningScore. Gone with the film if it is skipped)
	local function cinema(name: string, volume: number, pitch: number?, side: number?)
		pcall(function()
			(require(script.Parent:WaitForChild("MovieSfx")) :: any).play(name, { volume = volume, pitch = pitch, side = side ~= 0 and side or nil, alive = function()
				return live
			end })
		end)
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
	-- the track's biggest part begins `ahead` seconds from now (its choir, with "choir"): moved while
	-- it is silent. The choir is the six of them letting go; the top is you, grown
	local riseAt, choirAt = 0, 0
	local function leap(ahead: number, part: string?)
		local at = if part == "choir" then choirAt else riseAt
		if music and at > ahead then
			(music :: Sound).TimePosition = at - ahead
		end
	end
	pcall(function()
		local shared = ReplicatedStorage:WaitForChild("LifeSim", 5) :: any
		local m = (require(shared:WaitForChild("Config", 5)) :: any).music
		riseAt, choirAt = tonumber(m and m.openingRise) or 0, tonumber(m and m.openingChoir) or 0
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
	local prep: any = o.prep
	local film: any = nil
	local camera = Workspace.CurrentCamera :: Camera
	local was: any = nil -- (the camera, as we found it)
	local unready: string? = nil
	local ended = false
	local function finish()
		if ended then
			return
		end
		ended = true
		live = false
		if WorldSfx and WorldSfx.film then
			WorldSfx.film()
		end
		pcall(function()
			RunService:UnbindFromRenderStep(STEP)
		end)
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
		if film then
			pcall(film.destroy, film)
		end
		if prep then
			pcall(prep.destroy) -- (its set gives the sky and the light back)
		end
		if was then
			-- (each by itself: whoever it looked at may be gone, and the rest comes back all the same)
			for k, v in { CameraType = was.type, FieldOfView = was.fov, CFrame = was.cf } do
				pcall(function()
					(camera :: any)[k] = v
				end)
			end
			pcall(function()
				camera.CameraSubject = was.subject
			end)
		end
		if Skyline and Skyline.film then
			pcall(Skyline.film, false)
		end
	end

	local okPlay, err = pcall(function()
		-- the set and the actors, whole (the loading screen is still up), or it isn't shown: the whole
		-- film, else its short end, which only needs you
		local mine = prep == nil
		if mine then
			prep = OpeningCutscene.prepare(pref, o.you)
		end
		local by0, told = os.clock() + (if mine then 12 else 1.5), os.clock() + 0.8
		while live and not skipped and not prep.whole(pref) and not prep.broken and os.clock() < by0 do
			if cancelled and cancelled() then
				skipped = true
			elseif mine and os.clock() > told then
				told = math.huge
				say("Setting the scene")
			end
			task.wait()
		end
		if skipped or not live then
			return
		end
		if not prep.whole(pref, true) then
			if full and prep.whole("short", true) then
				full = false
			else
				unready = prep.why or "it wasn't built in time"
				return
			end
		end
		say(nil)
		local plan = OpeningFilm.plan(if full then "full" else "short")
		local set = prep.set
		prep.playing = true
		prep.folder.Name = "OpeningCutscene"
		if Skyline and Skyline.film then
			pcall(Skyline.film, true)
		end
		if full then
			StageFx.warm()
		end
		camera = Workspace.CurrentCamera :: Camera
		was = { type = camera.CameraType, subject = camera.CameraSubject, fov = camera.FieldOfView, cf = camera.CFrame }
		camera.CameraType = Enum.CameraType.Scriptable
		set:look(if full then "night" else "dawn")
		set:grip()
		film = OpeningFilm.new({
			pref = if full then "full" else "short",
			set = set, cast = prep.cast, folder = prep.folder, lite = prep.lite, calm = calm,
			ui = ui, level = level, leap = leap, say = say,
			film = cinema,
			snd = function(fn: (any) -> any?): any
				return snd(function()
					return fn(WorldSfx)
				end)
			end,
			-- (into the light: the picture's own, then the dark the name stands on)
			wash = function(seconds: number)
				fade.BackgroundColor3 = Color3.fromRGB(206, 230, 255) -- art: the Gate's light
				tween(fade, seconds, { BackgroundTransparency = 0 })
			end,
		})
		local over, named = false, false
		local paused = Skyline ~= nil and Skyline.paused == true
		local function show(dt: number)
			local cf, fov, id, last = film:step(dt)
			-- (a phone held upright: the same subject, further round)
			local size = camera.ViewportSize
			local aspect = size.X / math.max(1, size.Y)
			if aspect < 1.2 then
				fov += 18 * math.clamp((1.2 - aspect) / 0.7, 0, 1)
			end
			camera.CameraType = Enum.CameraType.Scriptable
			camera.CFrame = cf
			camera.FieldOfView = math.min(fov, 100)
			if paused then
				set:sky(set.now) -- (the live city has an hour of its own)
			end
			if id == "name" and not named then
				named = true
				barTop.Visible, barLow.Visible = false, false
				skip.Visible = false
				fade.BackgroundTransparency = 0
				tween(fade, 0.4, { BackgroundColor3 = C.shade })
				logo = Logo.build(gui, { size = Logo.sizeFor(vp), z = 10 })
				logo.frame.Position = UDim2.fromScale(0.5, 0.5)
				logo.reveal(0.12)
				ui("intro", 0.6)
			end
			over = over or last
		end
		if music then
			pcall(function()
				(music :: any):Play()
			end)
		end
		film:start(o.from)
		show(0)
		-- (its light and its first picture settle)
		local until_ = os.clock() + 0.3
		while live and not skipped and os.clock() < until_ do
			task.wait()
		end
		if skipped then
			return
		end
		local broke: string? = nil
		RunService:BindToRenderStep(STEP, Enum.RenderPriority.Camera.Value + 2, function(dt: number)
			if ended or over or broke then
				return
			end
			local ok, e = pcall(show, math.min(dt, 0.1))
			if not ok then
				broke = tostring(e)
			end
		end)
		if reveal then
			pcall(reveal)
		end
		tween(fade, 0.5, { BackgroundTransparency = 1 })
		-- (a watchdog: whatever stalls, it ends)
		local by = os.clock() + plan.length * 1.5 + 6
		while live and not over and not skipped and not broke and os.clock() < by do
			if cancelled and cancelled() then
				skipped = true
			end
			task.wait()
		end
		if broke then
			error(broke, 0)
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
