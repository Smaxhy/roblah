--[[
	A CHILDHOOD YOU PLAY, on the player's screen (BitLeveling; docs/EARLY_MID.md part 1). App hands over a card with
	a walk behind it (pending.walk: Games/BitLeveling/Childhood). This puts the life's screens away, asks the server
	for the street (server/HunterLive/Childhood), hands the child to the player, and gives everything back.
	What happens in the street, moment by moment: client/ChildhoodPlays.

		Childhood.play(ctx, layer, pending, call) -> response | nil      yields until it is over
			response   what "choose" answered: it was played, and the card is done
			nil        skipped, read, or it couldn't be: the card comes up as any card
		Childhood.now      what is on (nil: nothing). .goalAt, .choose: tools and tests steer by it

	A child has no weapon, no Health, no rank: the screen is one line that says what to do, and SKIP.
	Roblox's own walking and jumping; the camera is Roblox's too, except in the few filmed seconds.

	THE TOOLKIT (X, what a play is written with). Places are the street's own: x to the right, s down the street.
		X.goal(text, seconds?)          the line at the top; seconds: a bar runs down under it
		X.point(key, at, text, color?)  a pointer on somebody or something, on the screen's edge if it's out of sight
		X.person(o) -> who              somebody: who:go(route, speed, after), who:say(text, seconds), who.pose
		X.say(who, text, seconds)       a bubble over them
		X.sleep(t), X.till(test, most)  waiting. SKIP ends the wait, and the play with it
		X.film(fn), X.shot(...)         the filmed seconds: the bars come in, the keys rest
		X.sky(name, seconds), X.sound(...), X.shake(...)
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")

local UI = script.Parent:WaitForChild("UI")
local Theme = require(UI:WaitForChild("Theme"))
local Kit = require(UI:WaitForChild("Kit"))

local Childhood = {}
Childhood.now = nil :: any
Childhood.reading = false -- (tests and tools: every one as its card)
Childhood.STEP = 0 -- (tests: seconds between two pictures; 0 is every one)
Childhood.HANDS = 5 -- seconds after which a pull nobody presses goes by itself (tests press sooner)
Childhood.WAIT = 9 -- seconds the street may take to arrive

local V = Vector3.new
local rad, clamp, min, max = math.rad, math.clamp, math.min, math.max
local rgb = Color3.fromRGB
local T, C, F = Theme.tint, Theme.colors, Theme.fonts
local new = Kit.new
local SKIP = {} -- (thrown by whatever waits, when the player has pressed SKIP)

local function near(name: string): any
	local m = script.Parent:FindFirstChild(name)
	local ok, r = pcall(function()
		return m and require(m)
	end)
	return if ok then r else nil
end

-- ── the light it's played in ────────────────────────────────────────────────
Childhood.SKIES = {
	dusk = {
		light = { ClockTime = 17.35, GeographicLatitude = 34, Brightness = 2.6, Ambient = rgb(96, 84, 96), OutdoorAmbient = rgb(140, 122, 132), ColorShift_Top = rgb(50, 22, 0), ExposureCompensation = 0.12, EnvironmentDiffuseScale = 0.5, EnvironmentSpecularScale = 0.6, FogEnd = 100000 },
		air = { Density = 0.27, Offset = 0.1, Color = rgb(255, 206, 164), Decay = rgb(150, 110, 130), Glare = 0.35, Haze = 1.3 },
		grade = { TintColor = rgb(255, 243, 228), Brightness = 0.01, Contrast = 0.08, Saturation = 0.12 },
		clouds = { Cover = 0.46, Density = 0.4, Color = rgb(255, 212, 186) },
	},
	morning = {
		light = { ClockTime = 9.2, GeographicLatitude = 30, Brightness = 3, Ambient = rgb(104, 108, 118), OutdoorAmbient = rgb(146, 152, 164), ColorShift_Top = rgb(26, 16, 0), ExposureCompensation = 0.04, EnvironmentDiffuseScale = 0.6, EnvironmentSpecularScale = 0.6, FogEnd = 100000 },
		air = { Density = 0.24, Offset = 0.12, Color = rgb(214, 226, 240), Decay = rgb(150, 170, 200), Glare = 0.2, Haze = 1 },
		grade = { TintColor = rgb(255, 252, 244), Brightness = 0, Contrast = 0.08, Saturation = 0.14 },
		clouds = { Cover = 0.42, Density = 0.34, Color = rgb(250, 250, 255) },
	},
	rain = {
		light = { ClockTime = 16.4, GeographicLatitude = 40, Brightness = 1.2, Ambient = rgb(92, 104, 122), OutdoorAmbient = rgb(120, 134, 154), ColorShift_Top = rgb(0, 0, 0), ExposureCompensation = 0.24, EnvironmentDiffuseScale = 0.7, EnvironmentSpecularScale = 0.9, FogEnd = 100000 },
		air = { Density = 0.36, Offset = 0.06, Color = rgb(150, 166, 184), Decay = rgb(84, 98, 120), Glare = 0, Haze = 2.2 },
		grade = { TintColor = rgb(226, 238, 252), Brightness = 0, Contrast = 0.12, Saturation = 0.04 },
		clouds = { Cover = 0.95, Density = 0.8, Color = rgb(120, 132, 150) },
	},
	-- (the same streets, with a Gate open two of them away)
	ember = {
		light = { ClockTime = 17.72, GeographicLatitude = 34, Brightness = 1.5, Ambient = rgb(88, 74, 96), OutdoorAmbient = rgb(118, 100, 128), ColorShift_Top = rgb(56, 12, 6), ExposureCompensation = 0.24, EnvironmentDiffuseScale = 0.45, EnvironmentSpecularScale = 0.7, FogEnd = 100000 },
		air = { Density = 0.36, Offset = 0.05, Color = rgb(236, 132, 112), Decay = rgb(84, 64, 116), Glare = 0.2, Haze = 2.2 },
		grade = { TintColor = rgb(255, 228, 222), Brightness = 0, Contrast = 0.16, Saturation = 0.12 },
		clouds = { Cover = 0.8, Density = 0.7, Color = rgb(206, 116, 112) },
	},
	storm = {
		light = { ClockTime = 17.9, GeographicLatitude = 40, Brightness = 0.7, Ambient = rgb(72, 84, 116), OutdoorAmbient = rgb(92, 108, 148), ColorShift_Top = rgb(0, 6, 30), ExposureCompensation = 0.42, EnvironmentDiffuseScale = 0.6, EnvironmentSpecularScale = 1, FogEnd = 100000 },
		air = { Density = 0.4, Offset = 0.04, Color = rgb(104, 128, 176), Decay = rgb(46, 58, 100), Glare = 0, Haze = 2.6 },
		grade = { TintColor = rgb(214, 228, 255), Brightness = 0, Contrast = 0.18, Saturation = 0.08 },
		clouds = { Cover = 1, Density = 0.95, Color = rgb(70, 82, 118) },
	},
	ash = {
		light = { ClockTime = 9.6, GeographicLatitude = 30, Brightness = 1.7, Ambient = rgb(92, 92, 110), OutdoorAmbient = rgb(122, 122, 142), ColorShift_Top = rgb(30, 10, 0), ExposureCompensation = 0.16, EnvironmentDiffuseScale = 0.5, EnvironmentSpecularScale = 0.7, FogEnd = 100000 },
		air = { Density = 0.38, Offset = 0.05, Color = rgb(188, 178, 190), Decay = rgb(98, 96, 130), Glare = 0.1, Haze = 2.4 },
		grade = { TintColor = rgb(246, 238, 240), Brightness = 0, Contrast = 0.14, Saturation = 0.02 },
		clouds = { Cover = 0.88, Density = 0.7, Color = rgb(150, 142, 156) },
	},
	-- (Lantern Night: nearly dark, so that every light counts)
	lanterns = {
		light = { ClockTime = 18.7, GeographicLatitude = 34, Brightness = 0.7, Ambient = rgb(92, 78, 104), OutdoorAmbient = rgb(98, 92, 138), ColorShift_Top = rgb(30, 10, 10), ExposureCompensation = 0.42, EnvironmentDiffuseScale = 0.45, EnvironmentSpecularScale = 0.7, FogEnd = 100000 },
		air = { Density = 0.3, Offset = 0.06, Color = rgb(120, 104, 150), Decay = rgb(54, 52, 104), Glare = 0, Haze = 1.6 },
		grade = { TintColor = rgb(255, 240, 232), Brightness = 0.01, Contrast = 0.12, Saturation = 0.16 },
		clouds = { Cover = 0.4, Density = 0.4, Color = rgb(86, 78, 120) },
	},
	evening = {
		light = { ClockTime = 17.9, GeographicLatitude = 34, Brightness = 1.6, Ambient = rgb(92, 90, 120), OutdoorAmbient = rgb(118, 118, 154), ColorShift_Top = rgb(56, 26, 0), ExposureCompensation = 0.26, EnvironmentDiffuseScale = 0.5, EnvironmentSpecularScale = 0.7, FogEnd = 100000 },
		air = { Density = 0.27, Offset = 0.08, Color = rgb(222, 164, 158), Decay = rgb(88, 92, 146), Glare = 0.3, Haze = 1.5 },
		grade = { TintColor = rgb(246, 238, 250), Brightness = 0.01, Contrast = 0.1, Saturation = 0.12 },
		clouds = { Cover = 0.5, Density = 0.44, Color = rgb(226, 160, 160) },
	},
} :: { [string]: any }

local function mixed(a: any, b: any, k: number): any
	if type(a) == "number" and type(b) == "number" then
		return a + (b - a) * k
	elseif typeof(a) == "Color3" and typeof(b) == "Color3" then
		return a:Lerp(b, k)
	end
	return b
end

-- ── the words and the keys on the screen ────────────────────────────────────
local function screen(X: any)
	local pg = Players.LocalPlayer:WaitForChild("PlayerGui")
	local gui = new("ScreenGui", { Name = "ChildhoodGui", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 58, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = pg })
	X.gui = gui
	local touch = UserInputService.TouchEnabled == true
	X.touch = touch
	local size = function(): Vector2
		local cam = Workspace.CurrentCamera
		local v = cam and cam.ViewportSize or Vector2.new(1280, 720)
		return if v.X > 10 then v else Vector2.new(1280, 720)
	end
	X.view = size
	X.narrow = size().X < 600
	X.pointers = new("Frame", { Name = "Pointers", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = gui })
	X.bubbles = new("Frame", { Name = "Bubbles", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 4, Parent = gui })
	-- the filmed seconds' bars
	X.barTop = new("Frame", { Name = "BarTop", BackgroundColor3 = C.shade, BorderSizePixel = 0, Size = UDim2.fromScale(1, 0), ZIndex = 5, Parent = gui })
	X.barLow = new("Frame", { Name = "BarLow", BackgroundColor3 = C.shade, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0), ZIndex = 5, Parent = gui })
	-- the goal: one line, and the time it has
	local goal = new("Frame", { Name = "Goal", BackgroundColor3 = T.shade, BackgroundTransparency = 0.28, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, if touch then 64 else 20), Size = UDim2.fromOffset(0, if X.narrow then 48 else 54), AutomaticSize = Enum.AutomaticSize.X, Visible = false, ZIndex = 6, Parent = gui }, {
		Kit.corner(8), Kit.stroke(T.blue, 1.5, 0.35), Kit.padding(0, 22, 0, 22),
	})
	X.goalWords = new("TextLabel", { Name = "Words", BackgroundTransparency = 1, Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Text = "", FontFace = F.uiBold, TextSize = if X.narrow then 17 else 22, TextColor3 = T.white, ZIndex = 7, Parent = goal })
	X.goalFrame = goal
	local track = new("Frame", { Name = "Time", BackgroundColor3 = T.shade, BackgroundTransparency = 0.35, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, if touch then 118 else 80), Size = UDim2.fromOffset(if X.narrow then 240 else 340, 8), Visible = false, ZIndex = 6, Parent = gui }, { Kit.corner(3) })
	X.timeFill = new("Frame", { Name = "Fill", BackgroundColor3 = T.blue, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 7, Parent = track }, { Kit.corner(3) })
	X.timeFrame = track
	X.black = new("Frame", { Name = "Black", BackgroundColor3 = C.shade, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 10, Parent = gui })
	X.age = new("TextLabel", { Name = "Age", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.9, 0, 0, 60), Text = "", TextTransparency = 1, FontFace = F.display, TextSize = 48, TextColor3 = T.white, ZIndex = 11, Parent = gui })
	X.what = new("TextLabel", { Name = "What", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.5, 6), Size = UDim2.new(0.86, 0, 0, 56), Text = "", TextTransparency = 1, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, FontFace = F.uiMedium, TextSize = 17, TextColor3 = T.sub, ZIndex = 11, Parent = gui })
	-- SKIP, always in the same corner (a phone's bottom corner is Roblox's own JUMP)
	local skip = Kit.button({ name = "Skip", text = "SKIP", style = "ghost", size = UDim2.fromOffset(92, 44), textSize = 17, zIndex = 12, sound = "back", onClick = function()
		X.skip()
	end })
	skip.AnchorPoint = Vector2.new(1, 0)
	skip.Position = UDim2.new(1, if touch then -12 else -20, 0, if touch then 4 else 20)
	skip.Parent = gui
	X.skipButton = skip
	function X.fade(to: number, seconds: number)
		Kit.tween(X.black, seconds, { BackgroundTransparency = 1 - to })
	end
end

-- ── putting it all together ─────────────────────────────────────────────────
local function toolkit(X: any)
	local player = Players.LocalPlayer
	local camera = Workspace.CurrentCamera
	X.folder = Instance.new("Folder")
	X.folder:SetAttribute("ClientScene", true) -- (its people and beasts wear their models however far off they stand: client/KitDresser)
	X.folder.Name = "ChildhoodSet"
	X.folder.Parent = Workspace
	X.people, X.each, X.loops, X.marks, X.talk = {}, {}, {}, {}, {}
	X.t = 0

	function X.live(): boolean
		return not X.over
	end
	function X.sleep(t: number)
		local till = X.t + t
		repeat
			task.wait()
			if X.skipped then
				error(SKIP, 0)
			elseif X.over then
				error("over", 0)
			end
		until X.t >= till
	end
	function X.till(test: () -> any, most: number?): boolean
		local last = X.t + (most or 60)
		while X.t < last do
			if test() then
				return true
			end
			X.sleep(0)
		end
		return test() and true or false
	end
	function X.after(t: number, fn: () -> ())
		table.insert(X.each, { at = X.t + t, once = fn })
	end

	-- ONE THING TO PRESS (a bag to pull, a hand to take): a big button and E. nil takes it away
	X.HANDS = Childhood.HANDS
	function X.press(text: string?, done: (() -> ())?)
		if X.presser then
			X.presser.button:Destroy()
			if X.presser.key then
				X.presser.key:Disconnect()
			end
			X.presser = nil
		end
		if not text or not done then
			return
		end
		local wide = if X.touch then 200 else 236
		local b = Kit.button({ name = "Press", text = if X.touch then text else text .. "  [E]", style = "primary", size = UDim2.fromOffset(wide, 64), textSize = 22, zIndex = 8, onClick = function()
			done()
		end })
		b.AnchorPoint = Vector2.new(0.5, 1)
		b.Position = UDim2.new(0.5, 0, if X.narrow then 0.74 else 0.84, 0)
		b.Parent = X.gui
		local key: any = nil
		if not X.touch then
			key = UserInputService.InputBegan:Connect(function(input: any, taken: boolean)
				if not taken and (input.KeyCode == Enum.KeyCode.E or input.KeyCode == Enum.KeyCode.ButtonX) then
					done()
				end
			end)
		end
		X.presser = { button = b, key = key, done = done }
	end

	-- (in a film: a line of the story, over the bar at the bottom)
	function X.caption(text: string?)
		if X.told then
			X.told:Destroy()
			X.told = nil
		end
		if text then
			local size = X.view()
			X.told = new("TextLabel", { Name = "Caption", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, if X.narrow then 0.82 else 0.89, 0), Size = UDim2.fromOffset(min(640, size.X - 36), 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = T.shade, BackgroundTransparency = 0.25, BorderSizePixel = 0, Text = text, TextWrapped = true, FontFace = F.uiBold, TextSize = if X.narrow then 17 else 22, TextColor3 = T.white, ZIndex = 6, Parent = X.gui }, { Kit.corner(10), Kit.padding(10, 16, 10, 16) })
		end
	end

	-- places
	function X.world(x: number, s: number, y: number?): Vector3
		return (X.at * CFrame.new(x, y or 0, -s)).Position
	end
	function X.cf(x: number, s: number, y: number?, turn: number?): CFrame
		return X.at * CFrame.new(x, y or 0, -s) * CFrame.Angles(0, rad(turn or 0), 0)
	end
	local half = (X.play.street.road or 26) / 2
	function X.ground(x: number): number
		return clamp((math.abs(x) - half + 0.3) * 2, 0, 1) * 0.6
	end
	function X.root(): any
		local ch = player.Character
		return ch and ch.PrimaryPart
	end
	-- (where the child stands: x, s, height of the feet)
	function X.me(): (number, number, number)
		local r = X.root()
		if not r then
			return X.lastX or 0, X.lastS or 0, 0
		end
		local p = X.at:PointToObjectSpace(r.CFrame.Position)
		X.lastX, X.lastS = p.X, -p.Z
		return p.X, -p.Z, p.Y - 3 * X.size
	end
	function X.far(x: number, s: number): number
		local a, b = X.me()
		return math.sqrt((a - x) ^ 2 + (b - s) ^ 2)
	end
	function X.pace(v: number)
		local ch = player.Character
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.WalkSpeed = v
		end
	end

	-- the line at the top
	function X.goal(text: string?, seconds: number?)
		X.goalNow = text
		X.goalFrame.Visible = text ~= nil and not X.filming
		if text then
			X.goalWords.Text = text
			X.goalFrame.BackgroundTransparency = 0
			Kit.tween(X.goalFrame, 0.5, { BackgroundTransparency = 0.28 })
			X.sfx("tick")
		end
		X.clock = if seconds then { left = seconds, all = seconds } else nil
		X.timeFrame.Visible = X.clock ~= nil and not X.filming
	end
	function X.left(): number
		return if X.clock then X.clock.left else math.huge
	end

	-- pointers: { at = a function that says where, text, color }
	function X.point(key: string, at: any, text: string?, color: Color3?)
		local had = X.marks[key]
		if had then
			had.frame:Destroy()
			X.marks[key] = nil
		end
		if not at then
			return
		end
		local tone = color or T.mana
		local f = new("Frame", { Name = "Point_" .. key, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(170, 54), Parent = X.pointers })
		local chip = new("Frame", { BackgroundColor3 = T.shade, BackgroundTransparency = 0.2, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(0, 30), AutomaticSize = Enum.AutomaticSize.X, Visible = text ~= nil, Parent = f }, { Kit.corner(8), Kit.stroke(tone, 1.5, 0.15), Kit.padding(0, 12, 0, 12) })
		new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Text = text or "", FontFace = F.uiBold, TextSize = 17, TextColor3 = T.white, ZIndex = 2, Parent = chip })
		local arrow = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 43), Size = UDim2.fromOffset(22, 22), Parent = f })
		Kit.chevron(arrow, 22, tone, "down", 3)
		X.marks[key] = { frame = f, chip = chip, arrow = arrow, at = at, tone = tone, ring = 0 }
	end

	-- people
	local Actors = near("Actors")
	local RigView = nil
	pcall(function()
		RigView = require(UI:FindFirstChild("RigView") :: any)
	end)
	local Who = {}
	Who.__index = Who
	function X.person(o: any): any
		local look, preset = o.look, o.preset
		if o.appearance and RigView then
			look = RigView.lookOf(o.appearance)
		end
		local a = Actors.person(X.folder, { name = o.name or "Somebody", look = look, preset = preset, weapon = o.weapon or false, rank = o.rank, class = o.class, civilian = if o.weapon then nil else true, scale = o.scale, head = o.head })
		if not a then
			error("nobody came", 0)
		end
		local w: any = setmetatable({ a = a, name = o.name, x = o.x or 0, s = o.s or 0, y = o.y, yaw = rad(o.turn or 0), v = 0, phase = 0, scale = o.scale or 1, pose = o.pose or "ease", hops = o.hops ~= false, slow = o.slow }, Who)
		w.toYaw = w.yaw
		w:put()
		a:snap(w.pose)
		table.insert(X.people, w)
		return w
	end
	function Who:put()
		self.a:place(X.at * CFrame.new(self.x, (self.y or X.ground(self.x)) + (self.up or 0), -self.s) * CFrame.Angles(0, self.yaw, 0))
	end
	-- along a list of spots, at a pace (a number, or a function of who it is)
	function Who:go(route: { any }, speed: any, after: any?): any
		self.route = { pts = route, i = 1, speed = speed, after = after }
		return self
	end
	function Who:stop(pose: any?): any
		self.route = nil
		self.pose = pose or self.pose
		return self
	end
	function Who:turn(x: number, s: number): any
		self.toYaw = math.atan2(-(x - self.x), s - self.s)
		return self
	end
	function Who:say(text: string, seconds: number?)
		X.say(self, text, seconds)
	end
	function Who:gone()
		self.dead = true
		self.a:destroy()
	end
	function Who:step(dt: number)
		if self.dead then
			return
		end
		local r = self.route
		local goal: any = self.pose
		if r then
			local want = if type(r.speed) == "function" then r.speed(self) else r.speed
			self.v += (want - self.v) * min(1, dt * 7)
			local go = max(0, self.v) * dt
			while r and go > 0 do
				local to = r.pts[r.i]
				local dx, ds = to[1] - self.x, to[2] - self.s
				local d = math.sqrt(dx * dx + ds * ds)
				if r.seg ~= r.i then
					-- (up on something, or down from it: a jump, as high as it takes)
					r.seg, r.far, r.y0 = r.i, max(d, 0.01), self.y or X.ground(self.x)
					r.y1 = to[3] or X.ground(to[1])
					r.arc = if to[3] or self.y then max(1.4, (r.y1 - r.y0) * 0.6 + 1.6) else 0
				end
				if d > 0.05 then
					self.toYaw = math.atan2(-dx, ds)
				end
				if d <= go then
					self.x, self.s, self.y = to[1], to[2], to[3]
					go -= d
					r.i += 1
					if r.i > #r.pts then
						self.route = nil
						if r.after then
							r.after(self)
						end
						r = self.route
						go = 0
					end
				else
					self.x += dx / d * go
					self.s += ds / d * go
					self.phase += go / ((if self.v > 11 then 1.5 else 1.15) * self.scale)
					if r.arc > 0 then
						local k = clamp(1 - (d - go) / r.far, 0, 1)
						-- (from where it jumps: the last few studs before it, not the whole way)
						local reach = min(r.far, 6.5) / r.far
						k = clamp((k - (1 - reach)) / reach, 0, 1)
						self.y = r.y0 + (r.y1 - r.y0) * k + math.sin(k * math.pi) * r.arc
						self.air = k > 0.02 and k < 0.98
					end
					go = 0
				end
			end
			if not self.route or self.route.arc == 0 then
				self.air = false
			end
			if self.route and self.v > 0.5 then
				goal = Actors.stride(self.phase, if self.v > 11 then 1.6 else 1, self.over)
			end
		else
			self.v = 0
		end
		-- (over whatever lies across the street)
		self.up = 0
		if self.hops and not self.y then
			for _, h in X.play.hops or {} do
				local k = (self.s - h[1]) / h[2]
				if h[3] > 0 and math.abs(k) < 1 then
					self.up = max(self.up, h[3] * (1 - k * k))
				end
			end
		end
		if (self.up > 0.6 or self.air) and self.route then
			goal = { root = { 12, 0, 0 }, neck = { -8, 0, 0 }, ra = { 60, 24, 0 }, la = { -40, 26, 0 }, rl = { 52, 4 }, ll = { -30, 4 } }
		end
		local d = (self.toYaw - self.yaw + math.pi) % (2 * math.pi) - math.pi
		self.yaw += d * min(1, dt * 10)
		self:put()
		self.a:pose(goal, if self.route then 18 else 8)
		self.a:step(dt)
	end
	function Who:head(): Vector3
		return X.at * V(self.x, (self.y or X.ground(self.x)) + (self.up or 0) + 5.6 * self.scale, -self.s)
	end

	-- a bubble over somebody ("me": the child itself). ONE PERSON SPEAKS AT A TIME: a new line takes the old one
	-- away, once that has been up for a second (of two that come meanwhile the later one is said)
	function X.say(who: any, text: string?, seconds: number?)
		if not text then
			return
		end
		local now = X.talk[1]
		if now and X.t - now.from < 1 and now.over > X.t then
			X.saying = { who = who, text = text, seconds = seconds, at = now.from + 1 }
			return
		end
		X.saying = nil
		for i = #X.talk, 1, -1 do
			X.talk[i].frame:Destroy()
			table.remove(X.talk, i)
		end
		local wide = if X.narrow then 226 else 300
		local f = new("Frame", { Name = "Say", BackgroundColor3 = T.white, BackgroundTransparency = 0.04, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(0, 0), AutomaticSize = Enum.AutomaticSize.XY, Parent = X.bubbles }, { Kit.corner(10), Kit.padding(9, 14, 10, 14), Kit.list(1) })
		new("UISizeConstraint", { MaxSize = Vector2.new(wide, 200), Parent = f })
		if who ~= "me" and who.name then
			new("TextLabel", { Name = "Name", BackgroundTransparency = 1, Size = UDim2.fromOffset(0, 16), AutomaticSize = Enum.AutomaticSize.X, Text = who.name, FontFace = F.uiBold, TextSize = 13, TextColor3 = T.stroke, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 1, Parent = f })
		end
		-- (as wide as its words, or as wide as it may be and then on the next line. Counted, not left to
		-- AutomaticSize: a label that sizes itself both ways runs on in one line)
		local room, long = wide - 28, #text * 9.6
		new("TextLabel", { Name = "Words", BackgroundTransparency = 1, Size = UDim2.fromOffset(if long < room then 0 else room, 0), AutomaticSize = if long < room then Enum.AutomaticSize.XY else Enum.AutomaticSize.Y, TextWrapped = long >= room, Text = text, FontFace = F.uiBold, TextSize = 17, TextColor3 = T.shade, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 2, Parent = f })
		table.insert(X.talk, { who = who, frame = f, from = X.t, over = X.t + (seconds or clamp(1.1 + #text * 0.055, 1.8, 4.5)) })
	end

	-- sounds
	local Wfx, Music = near("WorldSfx"), near("Music")
	function X.sfx(name: string)
		if X.ctx.sfx then
			pcall(X.ctx.sfx, name)
		end
	end
	function X.sound(kind: string, name: string, at: any?, o: any?): any
		if not Wfx then
			return nil
		end
		local ok, h = pcall(Wfx[kind], name, at, o)
		return if ok then h else nil
	end
	function X.loop(name: string, at: any?, o: any?): any
		local h = X.sound("loop", name, at, o)
		if type(h) == "table" then
			table.insert(X.loops, h)
		end
		return h
	end
	function X.quiet(h: any, fade: number?)
		if h and Wfx then
			pcall(Wfx.stopVoice, h, fade or 0.6)
		end
	end
	function X.music(name: string?, seconds: number?)
		if Music then
			pcall(function()
				if name then
					Music.moment(name, seconds or 90)
				else
					Music.endMoment()
				end
			end)
		end
	end
	X.Music, X.Fx, X.GateVfx, X.Actors = Music, near("CombatFx"), near("GateVfx"), Actors
	function X.fx(name: string, ...)
		if X.Fx then
			pcall(X.Fx.safe, name, ...)
		end
	end
	function X.shake(amount: number)
		if X.camera then
			X.rattle = max(X.rattle or 0, amount)
		else
			X.fx("shake", amount)
		end
	end

	-- the light: kept as it was, given back at the end
	local kept: { [any]: any } = {}
	local made: { any } = {}
	local function keep(inst: any, props: any, k: number)
		local was = kept[inst]
		if not was then
			was = {}
			kept[inst] = was
		end
		for name, v in props do
			pcall(function()
				if was[name] == nil then
					was[name] = inst[name]
				end
				inst[name] = if k >= 1 then v else mixed(inst[name], v, k)
			end)
		end
	end
	local air = Lighting:FindFirstChildOfClass("Atmosphere")
	if not air then
		air = Instance.new("Atmosphere")
		air.Name = "ChildhoodAir"
		air.Parent = Lighting
		table.insert(made, air)
	end
	local grade = Instance.new("ColorCorrectionEffect")
	grade.Name = "ChildhoodGrade"
	grade.Parent = Lighting
	table.insert(made, grade)
	-- (whatever else colors the picture rests meanwhile: the rooms of the life screens do)
	for _, e in Lighting:GetChildren() do
		if e:IsA("ColorCorrectionEffect") and e ~= grade then
			keep(e, { Enabled = false }, 1)
		end
	end
	local clouds: any = nil
	pcall(function()
		clouds = (Workspace:FindFirstChildOfClass("Terrain") :: any):FindFirstChildOfClass("Clouds")
	end)
	local function paint(s: any, k: number)
		keep(Lighting, s.light, k)
		keep(air, s.air, k)
		for name, v in s.grade do
			grade[name] = if k >= 1 then v else mixed(grade[name], v, k)
		end
		if clouds then
			keep(clouds, s.clouds, k)
		end
	end
	function X.sky(name: string, seconds: number?)
		local s = Childhood.SKIES[name]
		if not s then
			return
		end
		if not seconds or seconds <= 0 then
			X.skyTo = nil
			paint(s, 1)
		else
			X.skyTo = { s = s, left = seconds }
		end
	end
	function X.unsky()
		for inst, was in kept do
			for name, v in was do
				pcall(function()
					inst[name] = v
				end)
			end
		end
		for _, i in made do
			i:Destroy()
		end
	end

	-- the keys, and the camera
	local controls: any = nil
	function X.keys(on: boolean)
		if X.keysOff == not on then
			return
		end
		X.keysOff = not on
		pcall(function()
			local pm = player:FindFirstChild("PlayerScripts") and (player :: any).PlayerScripts:FindFirstChild("PlayerModule")
			controls = controls or (pm and require(pm):GetControls())
			if controls then
				if on then
					controls:Enable()
				else
					controls:Disable()
				end
			end
		end)
		local ch = player.Character
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		if hum and not on then
			hum:Move(Vector3.zero)
		end
	end
	function X.behind(turn: number?)
		-- (Roblox's own camera, at the child's back, looking down the street or `turn` degrees to its left)
		X.camera = nil
		local r = X.root()
		if not camera or not r then
			return
		end
		local p = r.CFrame.Position + V(0, 1.2, 0)
		local look = X.at.Rotation * CFrame.Angles(0, rad(turn or 0), 0) * CFrame.Angles(rad(-12), 0, 0)
		camera.CameraType = Enum.CameraType.Custom
		camera.CameraSubject = r.Parent:FindFirstChildOfClass("Humanoid")
		camera.FieldOfView = 70
		camera.CFrame = CFrame.new(p) * look * CFrame.new(0, 0, 11)
	end
	function X.film(fn: () -> ())
		X.filming = true
		X.keys(false)
		X.goalFrame.Visible, X.timeFrame.Visible, X.pointers.Visible = false, false, false
		local tall = if X.narrow then 0.16 else 0.09
		Kit.tween(X.barTop, 0.35, { Size = UDim2.fromScale(1, tall) })
		Kit.tween(X.barLow, 0.35, { Size = UDim2.fromScale(1, tall) })
		fn()
		X.filming = false
	end
	function X.unfilm(turn: number?)
		Kit.tween(X.barTop, 0.3, { Size = UDim2.fromScale(1, 0) })
		Kit.tween(X.barLow, 0.3, { Size = UDim2.fromScale(1, 0) })
		X.behind(turn)
		X.keys(true)
		X.pointers.Visible = true
		X.goalFrame.Visible = X.goalNow ~= nil
		X.timeFrame.Visible = X.clock ~= nil
	end
	-- a shot: from one spot (x, s, y) looking at another, to the next; nothing else: it stays there
	function X.shot(o: any)
		X.camera = { from = o.from, to = o.to or o.from, at = o.at, atTo = o.atTo or o.at, d = o.seconds or 1, t = 0, fov = o.fov or 50, fovTo = o.fovTo or o.fov or 50 }
		if camera then
			camera.CameraType = Enum.CameraType.Scriptable
		end
		X.eye(0)
	end
	local function spot(p: any): Vector3
		if type(p) == "function" then
			return p()
		elseif typeof(p) == "Vector3" then
			return p
		end
		return X.world(p[1], p[2], p[3])
	end
	function X.eye(dt: number)
		local c = X.camera
		if not c or not camera then
			return
		end
		c.t = min(c.d, c.t + dt)
		local k = c.t / c.d
		k = k * k * (3 - 2 * k)
		local from, at = spot(c.from):Lerp(spot(c.to), k), spot(c.at):Lerp(spot(c.atTo), k)
		local cf = CFrame.lookAt(from, at)
		if X.rattle and X.rattle > 0.02 then
			local r = X.rattle * 0.3
			cf *= CFrame.new((math.random() - 0.5) * r, (math.random() - 0.5) * r, 0) * CFrame.Angles(0, 0, (math.random() - 0.5) * r * 0.05)
			X.rattle *= math.exp(-dt * 5)
		end
		-- (a tall narrow screen sees less to the sides: it stands a little further back)
		local fov = c.fov + (c.fovTo - c.fov) * k
		camera.CFrame = cf
		camera.Focus = CFrame.new(at)
		camera.FieldOfView = if X.narrow then min(88, fov * 1.5) else fov
	end
	-- the child itself, in a film: a double that is posed like anybody; the real one waits out of sight
	function X.double(x: number, s: number): any
		local ch = player.Character
		local a = ch and Actors.double(X.folder, ch)
		if not a then
			return nil
		end
		a.scale = X.size
		local w: any = setmetatable({ a = a, x = x, s = s, yaw = 0, toYaw = 0, v = 0, phase = 0, scale = X.size, pose = "stand", hops = false }, Who)
		w:put()
		table.insert(X.people, w)
		local r = X.root()
		if r then
			X.wasAt = ch:GetPivot()
			r.Anchored = true
			ch:PivotTo(X.cf(0, (X.play.street.length or 200) + 120, 4))
		end
		return w
	end

	-- every frame
	local function onScreen(p: Vector3): (number, number, boolean, number)
		local size = X.view()
		local v = camera.CFrame:PointToObjectSpace(p)
		local tall = math.tan(rad(camera.FieldOfView) / 2)
		if v.Z < -0.5 then
			local k = size.Y / 2 / (-v.Z * tall)
			local px, py = size.X / 2 + v.X * k, size.Y / 2 - v.Y * k
			if px > 20 and px < size.X - 20 and py > 60 and py < size.Y - 20 then
				return px, py, true, 0
			end
		end
		local a = math.atan2(v.X, -v.Z)
		return size.X / 2 + clamp(math.sin(a) * 1.6, -1, 1) * size.X / 2, size.Y * (if math.abs(a) > 1.7 then 0.6 else 0.45), false, if v.X < 0 then -1 else 1
	end
	function X.frame(dt: number)
		X.t += dt
		for i = #X.each, 1, -1 do
			local e = X.each[i]
			if e.once then
				if X.t >= e.at then
					table.remove(X.each, i)
					e.once()
				end
			elseif e.step(dt) == false then
				table.remove(X.each, i)
			end
		end
		if X.skyTo then
			local k = min(1, dt / max(X.skyTo.left, dt))
			paint(X.skyTo.s, k)
			X.skyTo.left -= dt
			if X.skyTo.left <= 0 then
				X.skyTo = nil
			end
		end
		for i = #X.people, 1, -1 do
			local w = X.people[i]
			if w.dead then
				table.remove(X.people, i)
			else
				w:step(dt)
			end
		end
		X.eye(dt)
		if X.lookOf then
			X.lookOf.step(X, dt)
		end
		if X.clock and not X.filming then
			X.clock.left = max(0, X.clock.left - dt)
			local k = X.clock.left / X.clock.all
			X.timeFill.Size = UDim2.fromScale(k, 1)
			X.timeFill.BackgroundColor3 = if k < 0.3 then T.orange else T.blue
		end
		-- pointers and bubbles, where they belong on this picture
		local size = X.view()
		local names = {}
		for name in X.marks do
			table.insert(names, name)
		end
		table.sort(names) -- (the same order every time, so of two in one place it's always the same one that makes way)
		local taken = {}
		for _, name in names do
			local m = X.marks[name]
			-- (X.only: hands are full with this one, and no other pointer is in the way of it)
			local p = if X.only == nil or X.only == name then m.at() else nil
			if p then
				local px, py, seen, side = onScreen(p)
				m.frame.Visible = true
				local w = max(m.chip.AbsoluteSize.X, 40) / 2 + 8
				px = clamp(px, w, size.X - w)
				py = clamp(py, max(180, (X.talkLow or 0) + 60), size.Y - 90) -- (and under a line that's up there)
				for _, o in taken do
					if math.abs(px - o.x) < w + o.w - 8 and math.abs(py - o.y) < 48 then
						py = o.y + 48
					end
				end
				table.insert(taken, { x = px, y = py, w = w })
				m.frame.Position = UDim2.fromOffset(px, py)
				m.arrow.Rotation = if seen then 0 elseif side < 0 then 90 else -90
				m.ring -= dt
				if m.ring <= 0 and seen and not X.filming then
					m.ring = 1.15
					X.fx("shockRing", V(p.X, X.at.Position.Y + 0.8, p.Z), m.tone, 5, { dur = 0.7, thick = 0.1 })
				end
			else
				m.frame.Visible = false
			end
		end
		if X.saying and X.t >= X.saying.at then
			local s = X.saying
			X.saying = nil
			X.say(s.who, s.text, s.seconds)
		end
		-- (played: over the runner's head at the lowest, so nobody's words are in the way of where you run)
		local top = if X.filming then size.Y * (if X.narrow then 0.17 else 0.1) + 6 elseif X.touch then 142 else 104
		local lowest = size.Y * (if X.filming then (if X.narrow then 0.8 else 0.88) elseif X.narrow then 0.45 else 0.52)
		X.talkLow = nil
		for i = #X.talk, 1, -1 do
			local b = X.talk[i]
			if X.t > b.over or (b.who ~= "me" and b.who.dead) then
				b.frame:Destroy()
				table.remove(X.talk, i)
			else
				local r = X.root()
				local p = if b.who == "me" then (r and r.CFrame.Position + V(0, 3.4 * X.size, 0)) else b.who:head() + V(0, 0.8, 0)
				if p then
					local px, py, seen = onScreen(p)
					local bs = b.frame.AbsoluteSize
					local w, h = max(bs.X, 60), max(bs.Y, 40)
					px = clamp(px, w / 2 + 10, size.X - w / 2 - 10)
					py = clamp(py, top + h, max(top + h, lowest))
					if not seen and not X.filming then
						-- (somebody beside or behind you: up under the goal, on their side, and never over the runner)
						py = top + h
					end
					X.talkLow = if X.filming then nil else py
					b.frame.Position = UDim2.fromOffset(px, py)
				end
			end
		end
	end
end

-- ── before it: PLAY IT or READ IT INSTEAD, for whoever has lived before ─────
local function ask(X: any): boolean
	local size = X.view()
	local wide = min(420, size.X - 32)
	local box = new("Frame", { Name = "Ask", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.5, 74), Size = UDim2.fromOffset(wide, 116), ZIndex = 12, Parent = X.gui }, { Kit.list(12) })
	local answer: boolean? = nil
	local play = Kit.button({ name = "PlayIt", text = "PLAY IT", style = "primary", size = UDim2.new(1, 0, 0, 52), textSize = 22, order = 1, zIndex = 12, sound = "confirm", onClick = function()
		answer = true
	end })
	play.Parent = box
	local read = Kit.button({ name = "ReadIt", text = "READ IT INSTEAD", style = "ghost", size = UDim2.new(1, 0, 0, 48), textSize = 17, order = 2, zIndex = 12, sound = "back", onClick = function()
		answer = false
	end })
	read.Parent = box
	X.asking = function(yes: boolean)
		answer = yes
	end
	while answer == nil and not X.skipped do
		task.wait()
	end
	X.asking = nil
	box:Destroy()
	return answer == true
end

local function hideLife(X: any)
	local pg = Players.LocalPlayer:WaitForChild("PlayerGui")
	X.hidden = {}
	for _, g in pg:GetChildren() do
		if g:IsA("ScreenGui") and g ~= X.gui and g.Enabled and (string.sub(g.Name, 1, 7) == "LifeSim" or g.Name == "HunterLiveGui") then
			g.Enabled = false
			table.insert(X.hidden, g)
		end
	end
	local HL = near("HunterLive")
	X.backdrops = HL and HL.backdrops or {}
	for _, b in X.backdrops do
		if type(b.setPaused) == "function" then
			pcall(b.setPaused, true)
		else
			b.paused = true
		end
	end
	pcall(function()
		local p = Players.LocalPlayer
		X.zoom = { p.CameraMinZoomDistance, p.CameraMaxZoomDistance }
		p.CameraMaxZoomDistance, p.CameraMinZoomDistance = 14, 8
	end)
end
local function showLife(X: any)
	for _, g in X.hidden or {} do
		pcall(function()
			if g.Parent then
				g.Enabled = true
			end
		end)
	end
	for _, b in X.backdrops or {} do
		if type(b.setPaused) == "function" then
			pcall(b.setPaused, false)
		else
			b.paused = false
		end
	end
	pcall(function()
		local p = Players.LocalPlayer
		if X.zoom then
			p.CameraMinZoomDistance, p.CameraMaxZoomDistance = X.zoom[1], X.zoom[2]
		end
	end)
end

function Childhood.play(ctx: any, layer: Instance, pending: any, call: any): any
	local walk = pending.walk
	if Childhood.now or Childhood.reading or type(walk) ~= "table" then
		return nil
	end
	local Plays = require(script.Parent:WaitForChild("ChildhoodPlays")) :: any
	local Data = require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("ChildhoodPlays")) :: any
	local play = Data.byId[pending.id]
	if not play or not Plays[walk.moment] then
		return nil
	end
	local X: any = { ctx = ctx, walk = walk, play = play, id = pending.id, Data = Data, size = 1, at = CFrame.identity, over = false }
	Childhood.now = X
	-- (App lets go of a scene with nothing on this layer after a while: this says there's one)
	local flag = new("Frame", { Name = "Childhood", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = layer })
	local result: any = nil -- the ending: { n, how }
	local started, conn, answer = false, nil :: any, nil :: any
	local camera = Workspace.CurrentCamera
	local wasCam = camera and { camera.CameraType, camera.CFrame, camera.FieldOfView, camera.CameraSubject }
	function X.skip()
		X.skipped = true
	end
	function X.decided(n: number, how: string?)
		result = { n = n, how = how } -- (from here on SKIP only ends the film)
	end
	local ok, why = pcall(function()
		screen(X)
		X.black.BackgroundTransparency = 1
		X.fade(1, 0.3)
		X.T = T
		X.age.Text = string.format("AGE %d", walk.age)
		local says = string.gsub(play.says or "", "{(%w+)}", function(k)
			for key, who in walk.people do
				if key == k or who.role == k then
					return who.name
				end
			end
			return nil
		end)
		X.what.Text = says
		Kit.tween(X.age, 0.4, { TextTransparency = 0 })
		Kit.tween(X.what, 0.4, { TextTransparency = 0 })
		local shownAt = os.clock()
		task.wait(0.35)
		if walk.again and not ask(X) then
			error(SKIP, 0)
		end
		local res = call("chStart", {})
		if not res or not res.ok then
			error("no street", 0)
		end
		started = true
		X.at, X.size = res.at, res.size
		X.lookOf = require(script.Parent:WaitForChild("ChildhoodLook")) :: any
		X.lookOf.hurry(true)
		-- the street arrives
		local waited = os.clock()
		local place: any = nil
		repeat
			place = place or Workspace:FindFirstChild(res.place)
			local n = 0
			if place then
				for _, d in place:GetDescendants() do
					if d:IsA("BasePart") then
						n += 1
					end
				end
			end
			local ch = Players.LocalPlayer.Character
			local there = place and n >= res.parts * 0.6 and ch and ch:GetAttribute("Child") and ch.PrimaryPart
			if there or X.skipped then
				break
			end
			task.wait(0.1)
		until os.clock() - waited > Childhood.WAIT
		if X.skipped then
			error(SKIP, 0)
		end
		local ch = Players.LocalPlayer.Character
		if not place or not ch or not ch:GetAttribute("Child") then
			error("the street never came", 0)
		end
		X.place = place
		hideLife(X)
		toolkit(X)
		X.sky(play.sky)
		X.lookOf.start(X)
		local since = 0
		conn = RunService.Heartbeat:Connect(function(dt)
			since += dt
			if X.over or since < Childhood.STEP then
				return
			end
			dt, since = since, 0
			-- (the body is gone: the server has taken it back, or something else has. The card comes instead)
			if Players.LocalPlayer.Character ~= ch then
				X.over = true
				return
			end
			local good, bad = pcall(X.frame, dt)
			if not good then
				warn("[Childhood] " .. tostring(bad))
				X.over = true
			end
		end)
		X.behind()
		local run = Plays[walk.moment]
		Plays.ready(X)
		-- (long enough to be read; a little longer where the street's models are still being built)
		while os.clock() - shownAt < 2 and not X.skipped do
			task.wait()
		end
		while os.clock() - shownAt < 5 and not X.skipped and not X.lookOf.dressed(X) do
			task.wait(0.2)
		end
		X.lookOf.hurry(false)
		Kit.tween(X.age, 0.3, { TextTransparency = 1 })
		Kit.tween(X.what, 0.3, { TextTransparency = 1 })
		X.fade(0, 0.7)
		run(X)
	end)
	if not ok and why ~= SKIP then
		if why ~= "over" and why ~= "no street" then
			warn("[Childhood] " .. tostring(why))
		end
	end
	-- black, and everything back where it was
	pcall(function()
		X.goalFrame.Visible, X.timeFrame.Visible, X.pointers.Visible, X.bubbles.Visible, X.skipButton.Visible = false, false, false, false, false
		X.fade(1, 0.25)
		task.wait(0.28)
	end)
	X.over = true
	if conn then
		conn:Disconnect()
	end
	if X.press then
		X.press(nil)
		X.caption(nil)
	end
	pcall(function()
		if X.lookOf then
			X.lookOf.hurry(false)
			X.lookOf.stop(X)
		end
		for _, h in X.loops or {} do
			X.quiet(h, 0.5)
		end
		if X.music then
			X.music(nil)
		end
		if X.keys then
			X.keys(true)
		end
		if X.unsky then
			X.unsky()
		end
		for _, g in X.gates or {} do
			pcall(g.destroy, g)
		end
		if X.folder then
			X.folder:Destroy()
		end
	end)
	if started then
		answer = call("chEnd", result or {})
	end
	pcall(function()
		if camera and wasCam then
			camera.CameraType, camera.CFrame, camera.FieldOfView, camera.CameraSubject = wasCam[1], wasCam[2], wasCam[3], wasCam[4]
		end
	end)
	showLife(X)
	pending.walk = nil -- (whatever happened, from now on it is a card)
	Childhood.now = nil
	pcall(function()
		X.fade(0, 0.35)
		task.delay(0.4, function()
			X.gui:Destroy()
		end)
	end)
	flag:Destroy()
	return if answer and answer.ok and result and answer.life then answer else nil
end

return Childhood
