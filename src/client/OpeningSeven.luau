--[[
	THE OPENING IN SEVEN SECONDS (BitLeveling; the owner's text: docs/films/OPENING_BRIDGE.txt): a bridge at sunset, a tear in
	the sky, a hand as wide as the road, one cut, and through. The film is client/Films "bridge"; this file gets it ready under
	the loading screen, plays it by the clock on the wall, lets it be skipped, and brings it into the title screen, which stands
	ready behind it: its last 0.7 seconds are the name on the dark, and the dark goes away over the menu. Seven seconds, all of it.

		local prep = OpeningSeven.prepare(who?)     who: OpeningCutscene.mine(life), or nil: nobody yet, the Hunter of GROWN
			prep.count() -> done, total    prep.whole() -> boolean    prep.why    prep.destroy()
		OpeningSeven.play(o) -> boolean             yields until the menu is there; false when it didn't play to its end
			o.prep       one that is ready (else it gets ready now, behind the dark)
			o.you        who, without a prep
			o.reveal()   it is ready behind its own dark: the loading screen goes, and this yields until it is gone
			o.cancelled() -> boolean
	SKIP, Space, Escape, Enter, or a pad's A, B or Start end it at any moment. Nothing of it stays: Films puts back the camera,
	the sky and the light; the screen and the figure go here. The older, longer story film is client/OpeningCutscene.
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local OpeningSeven = {}
OpeningSeven.LENGTH = 7
OpeningSeven.FILM = "bridge"
OpeningSeven.NAME, OpeningSeven.MELT, OpeningSeven.OVER = 6.3, 6.78, 6.97 -- (client/Films/Bridge/Plan.T: title, melt, done)
OpeningSeven.UNDER = 6.46 -- (the film ends here, under the dark: the title's own camera and light are back before it lifts)
OpeningSeven.FIGURE = 8 -- (seconds its Hunter may take to be dressed; then the plain figure stands in)
OpeningSeven.STALL = 2.5
OpeningSeven.STEPS = 10

local function sibling(name: string): any
	local ok, m = pcall(function()
		return require(script.Parent:FindFirstChild(name) :: any)
	end)
	return if ok then m else nil
end

-- ── getting it ready ──
function OpeningSeven.prepare(who: any?): any
	local Films, Actors, Ready = sibling("Films"), sibling("Actors"), sibling("FigureReady")
	local prep: any = { part = 0, gone = false, made = nil, failed = false }
	local actor: any = nil
	function prep.count(): (number, number)
		if prep.failed then
			return OpeningSeven.STEPS, OpeningSeven.STEPS
		end
		return if prep.made then OpeningSeven.STEPS else math.min(OpeningSeven.STEPS - 1, math.floor(prep.part * OpeningSeven.STEPS)), OpeningSeven.STEPS
	end
	function prep.whole(): boolean
		return prep.made ~= nil or prep.failed
	end
	function prep.destroy()
		prep.gone = true
		if prep.made then
			prep.made.drop()
		end
		if actor then
			pcall(actor.destroy, actor)
			actor = nil
		end
	end
	if not (Films and Actors and Films.has and Films.has(OpeningSeven.FILM)) then
		prep.failed, prep.why = true, "the film isn't here"
		return prep
	end
	task.spawn(function()
		local ok, why = pcall(function()
			-- (its Hunter: you, as you are in your save; nobody yet, a Hunter of our own in dark clothes with a sword)
			local G = who
			if not G then
				local Old = sibling("OpeningFilm")
				G = Old and Old.GROWN or { preset = "fighter_c", rank = 3 }
			end
			local as = table.clone(G)
			as.name = "You"
			if type(as.weapon) == "string" then
				as.weapon = { base = as.weapon, stars = 3 }
			end
			actor = Actors.person(Actors.wings() or Workspace, as)
			-- (the shapes of the place are made while the Hunter is being dressed)
			local shaped = false
			task.spawn(function()
				pcall(Films.warm, OpeningSeven.FILM, true)
				shaped = true
			end)
			local by = os.clock() + OpeningSeven.FIGURE
			local most, since = -1, os.clock()
			while actor and os.clock() < by and not prep.gone do
				local fine = actor:whole()
				local d, t = 0, 0
				if Ready then
					pcall(Ready.hurry, actor.model)
					local okc, x, y = pcall(Ready.count, actor.model, true)
					if okc then
						d, t = x, y
					end
				end
				prep.part = 0.1 + 0.3 * (if t > 0 then d / t else 1)
				if d > most then
					most, since = d, os.clock()
				end
				-- (nothing new for a while: nothing more comes, and waiting on only looks broken)
				if (fine and d >= t) or os.clock() - since > OpeningSeven.STALL then
					break
				end
				task.wait(0.1)
			end
			while not shaped and not prep.gone do
				task.wait()
			end
			if prep.gone then
				return
			end
			prep.part = 0.45
			local made = Films.make(OpeningSeven.FILM, {
				quick = true,
				budget = 0.012, -- (nothing else moves on the loading screen)
				character = actor and actor.model,
				say = function(k: number)
					prep.part = math.max(prep.part, 0.45 + 0.5 * k)
				end,
				stop = function()
					return prep.gone
				end,
			})
			if actor then
				pcall(actor.destroy, actor) -- (the film has its own copy)
				actor = nil
			end
			if not made then
				error("the film couldn't be built", 0)
			elseif prep.gone then
				made.drop()
				return
			end
			prep.made = made
		end)
		if not ok and not prep.gone then
			prep.failed, prep.why = true, tostring(why)
		end
	end)
	pcall(function()
		(require((script.Parent :: any):WaitForChild("Films"):WaitForChild("Sound")) :: any).ready(OpeningSeven.FILM)
	end)
	return prep
end

-- ── the screen over it: the dark it comes out of, SKIP, the name and what drifts round it ──
local function screen(host: Instance): any
	local ui = script.Parent:WaitForChild("UI")
	local Theme, Logo = require(ui:WaitForChild("Theme")) :: any, require(ui:WaitForChild("Logo")) :: any
	local C, F = Theme.colors, Theme.fonts
	local vp = Vector2.new(1280, 720)
	pcall(function()
		vp = Workspace.CurrentCamera.ViewportSize
	end)
	local small = math.min(vp.X, vp.Y) < 500
	local S: any = { shards = {} }
	local gui = Instance.new("ScreenGui")
	gui.Name, gui.IgnoreGuiInset, gui.ResetOnSpawn, gui.DisplayOrder = "OpeningSevenGui", true, false, 100
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	S.gui = gui
	local function make(class: string, props: any, parent: Instance?): any
		local x = Instance.new(class :: any)
		for k, v in props do
			(x :: any)[k] = v
		end
		x.Parent = parent or gui
		return x
	end
	-- (Active: no press goes through to the menu behind it)
	S.dark = make("Frame", { Name = "Dark", Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.shade, BorderSizePixel = 0, ZIndex = 2, Active = true })
	local skip = make("TextButton", {
		Name = "Skip", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -20, 1, -16), Size = UDim2.fromOffset(if small then 104 else 120, 48), AutoButtonColor = false,
		BackgroundColor3 = C.panel, BackgroundTransparency = 0.35, BorderSizePixel = 0, FontFace = F.display, Text = "SKIP", TextSize = 17, TextColor3 = C.text, ZIndex = 20,
	})
	make("UICorner", { CornerRadius = UDim.new(0, 8) }, skip)
	make("UIStroke", { Color = C.strokeHi, Transparency = 0.7, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, skip)
	S.skip = skip
	-- pieces of what broke, far off in the dark, turning slowly
	local view = make("ViewportFrame", { Name = "Drift", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ImageTransparency = 1, ZIndex = 3, Ambient = Color3.fromRGB(70, 82, 120), LightColor = Color3.fromRGB(190, 212, 255), LightDirection = Vector3.new(0.5, -1, -0.4) }) -- art: the light on the shards
	local lens = Instance.new("Camera")
	lens.FieldOfView, lens.CFrame = 50, CFrame.new()
	lens.Parent = view
	view.CurrentCamera = lens
	local rng = Random.new(7)
	for i = 1, if small then 14 else 30 do
		local side = if i % 2 == 0 then 1 else -1
		local away = rng:NextNumber(14, 34)
		-- (round the name, never over its letters)
		local at = Vector3.new(side * away * rng:NextNumber(0.1, 0.8), (if i % 3 == 0 then -1 else 1) * away * rng:NextNumber(0.14, 0.4), -away)
		local w = Instance.new("WedgePart")
		w.Anchored, w.CanCollide = true, false
		w.Size = Vector3.new(rng:NextNumber(0.06, 0.16), rng:NextNumber(0.35, 1.7), rng:NextNumber(0.2, 0.75))
		w.Material = if i % 4 == 0 then Enum.Material.Neon else Enum.Material.Slate
		w.Color = if i % 4 == 0 then Color3.fromRGB(150, 172, 255) else Color3.fromRGB(74, 78, 104) -- art: shards of the bridge and of the tear
		local turn = CFrame.Angles(rng:NextNumber(0, 6), rng:NextNumber(0, 6), rng:NextNumber(0, 6))
		w.CFrame = CFrame.new(at) * turn
		w.Parent = view
		S.shards[i] = { w = w, at = at, turn = turn, spin = rng:NextNumber(-0.9, 0.9), go = Vector3.new(at.X, at.Y, 0).Unit * rng:NextNumber(0.5, 1.4) + Vector3.new(0, 0, rng:NextNumber(0.4, 2)) }
	end
	S.view = view
	gui.Parent = host
	local function tween(x: Instance, t: number, goal: any)
		TweenService:Create(x, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
	end
	function S.dim(k: number)
		S.dark.BackgroundTransparency = k
	end
	-- the name, in the white that the tunnel ends in: from there it is the dark's
	function S.name(now: boolean?)
		if S.logo then
			return
		end
		skip.Visible = false
		S.dark.BackgroundColor3 = if now then C.shade else Color3.fromRGB(226, 234, 255) -- art: the white of the tunnel, going out
		S.dark.BackgroundTransparency = 0
		if not now then
			tween(S.dark, 0.16, { BackgroundColor3 = C.shade })
		end
		-- (half as large again as in the menu: it is the last thing that happens. Its line is left to the menu: half a second
		-- is enough for a name, not for a sentence)
		S.logo = Logo.build(gui, { size = if now then Logo.sizeFor(vp) else math.floor(Logo.sizeFor(vp) * 1.45), line = if now then nil else false, z = 10 })
		S.logo.frame.Position = UDim2.fromScale(0.5, 0.5)
		if now then
			S.logo.show()
		else
			S.logo.forge()
		end
		tween(view, 0.12, { ImageTransparency = 0 })
	end
	function S.drift(s: number)
		for _, q in S.shards do
			-- (blown outward by the flash, then only drifting)
			local far = s + 1.3 * (1 - math.exp(-7 * s))
			q.w.CFrame = CFrame.new(q.at + q.go * far) * q.turn * CFrame.Angles(q.spin * far, q.spin * 0.7 * far, 0)
		end
	end
	-- and it is gone: the menu stands behind it
	function S.melt(seconds: number)
		S.dark.Active = false
		tween(S.dark, seconds, { BackgroundTransparency = 1 })
		tween(view, seconds, { ImageTransparency = 1 })
		if S.logo then
			for _, d in S.logo.frame:GetDescendants() do
				if d:IsA("TextLabel") then
					tween(d, seconds * 0.8, { TextTransparency = 1 })
				elseif d:IsA("UIStroke") then
					tween(d, seconds * 0.8, { Transparency = 1 })
				elseif d:IsA("Frame") and d.Name == "Gate" then
					tween(d, seconds * 0.8, { BackgroundTransparency = 1 })
				end
			end
		end
	end
	return S
end

-- every other screen of the game waits out of sight while the film runs, those that come up meanwhile too
local HIDDEN = "HidByOpening"
local function others(host: Instance, mine: Instance): () -> ()
	local off: { [any]: boolean } = {}
	local function hide(x: Instance)
		if x:IsA("ScreenGui") and x ~= mine and x.Enabled and x.Name ~= "ActorsWings" then
			off[x] = true
			x:SetAttribute(HIDDEN, true) -- (OpeningSeven.clear finds it again, whatever became of this function)
			x.Enabled = false
		end
	end
	for _, x in host:GetChildren() do
		hide(x)
	end
	local conn = host.ChildAdded:Connect(hide)
	return function()
		conn:Disconnect()
		for x in off do
			if x.Parent and x:GetAttribute(HIDDEN) then
				x:SetAttribute(HIDDEN, nil)
				x.Enabled = true
			end
		end
	end
end

-- ── playing it ──
local KEYS = { Space = true, Escape = true, Return = true, ButtonA = true, ButtonB = true, ButtonStart = true }
local function play(o: any?): boolean
	o = o or {}
	local player = Players.LocalPlayer
	local host = player and player:WaitForChild("PlayerGui", 10)
	local Films = sibling("Films")
	local prep = o.prep
	if not host or not Films then
		if prep then
			prep.destroy()
		end
		return false
	end
	local WorldSfx, Skyline, Sound = sibling("WorldSfx"), sibling("BackdropSkyline"), nil
	pcall(function()
		Sound = require((script.Parent :: any):WaitForChild("Films"):WaitForChild("Sound")) :: any
	end)
	local skipped, wired = false, {}
	local S = screen(host)
	local function skip()
		if not skipped then
			skipped = true
			Films.stop()
		end
	end
	table.insert(wired, S.skip.Activated:Connect(skip))
	table.insert(wired, UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode and KEYS[input.KeyCode.Name] then
			skip()
		end
	end))
	-- (walking, jumping and the camera wait: whatever is pressed is the film's)
	local sunk = pcall(function()
		game:GetService("ContextActionService"):BindActionAtPriority("LifeSimOpening", function(_, state, input)
			if state == Enum.UserInputState.Begin and KEYS[input.KeyCode.Name] then
				skip()
			end
			return Enum.ContextActionResult.Sink
		end, false, 4000, Enum.UserInputType.Keyboard, Enum.UserInputType.Gamepad1)
	end)
	if not prep then
		prep = OpeningSeven.prepare(o.you)
		local by = os.clock() + 20
		while not prep.whole() and not skipped and os.clock() < by do
			if o.cancelled and o.cancelled() then
				skipped = true
			end
			task.wait()
		end
	end
	local made, good, began = prep.made, false, nil
	if made and not skipped then
		if WorldSfx and WorldSfx.film then
			WorldSfx.film(OpeningSeven.LENGTH + 2)
		end
		if Skyline and Skyline.film then
			pcall(Skyline.film, true)
		end
		-- (the curtain goes first: the seven seconds run from the moment there is something to see)
		if o.reveal then
			pcall(o.reveal)
		end
		local named, open = false, false
		pcall(function()
			if Sound then
				Sound.open(OpeningSeven.FILM, OpeningSeven.LENGTH)
			end
		end)
		-- (SKIP while the curtain went: there was no film yet to stop, so it doesn't begin)
		good = not skipped and Films.play(OpeningSeven.FILM, {
			made = made,
			wall = true,
			to = OpeningSeven.UNDER,
			hud = function()
				return others(host, S.gui)
			end,
			onBeat = function(name: string)
				if Sound and not skipped then
					pcall(Sound.beat, OpeningSeven.FILM, name)
				end
			end,
			onTime = function(t: number)
				began = began or os.clock() - t
				if not open then
					open = true
					TweenService:Create(S.dark, TweenInfo.new(0.12), { BackgroundTransparency = 1 }):Play()
				end
				if o.cancelled and o.cancelled() then
					skip()
				end
				if skipped then
					Films.stop()
				end
				if t >= OpeningSeven.NAME and not named then
					named = true
					S.name()
				end
				if named then
					S.drift(t - OpeningSeven.NAME)
				end
				if Sound and Sound.time then
					pcall(Sound.time, OpeningSeven.FILM, t)
				end
			end,
		}) and not skipped
		if Skyline and Skyline.film then
			pcall(Skyline.film, false)
		end
		pcall(function()
			if Sound then
				Sound.close(OpeningSeven.FILM, skipped)
			end
		end)
		if WorldSfx and WorldSfx.film then
			WorldSfx.film()
		end
	elseif not skipped then
		warn("[BitLeveling] the opening couldn't be made ready (" .. tostring(prep.why or "in time") .. "): straight to the title")
	end
	prep.destroy()
	if not good then
		-- (skipped or broken: the same dark, and the menu at once)
		S.dark.BackgroundTransparency = 0
		if not S.logo then
			S.name(true)
		end
		began = nil
	end
	if o.reveal then
		pcall(o.reveal)
	end
	while good and began and os.clock() - began < OpeningSeven.MELT do
		S.drift(os.clock() - began - OpeningSeven.NAME)
		RunService.RenderStepped:Wait()
	end
	for _, c in wired do
		c:Disconnect()
	end
	if sunk then
		pcall(function()
			game:GetService("ContextActionService"):UnbindAction("LifeSimOpening")
		end)
	end
	local left = if began then math.clamp(OpeningSeven.OVER - (os.clock() - began), 0.1, 0.3) else 0.22
	pcall(S.melt, left)
	task.delay(left + 0.03, function()
		S.gui:Destroy()
	end)
	if good then
		task.wait(left)
	end
	return good
end
-- HOWEVER IT ENDED: every screen it hid is on again, and nothing of it is over them or takes a press
function OpeningSeven.clear()
	local Films = sibling("Films")
	if Films and Films.playing == OpeningSeven.FILM and Films.abandon then
		Films.abandon()
	end
	local Skyline = sibling("BackdropSkyline")
	if Skyline and Skyline.film then
		pcall(Skyline.film, false)
	end
	pcall(function()
		game:GetService("ContextActionService"):UnbindAction("LifeSimOpening")
	end)
	local host = Players.LocalPlayer and Players.LocalPlayer:FindFirstChild("PlayerGui")
	for _, x in if host then host:GetChildren() else {} do
		if x.Name == "OpeningSevenGui" then
			x:Destroy()
		elseif x:IsA("ScreenGui") and x:GetAttribute(HIDDEN) then
			x:SetAttribute(HIDDEN, nil)
			x.Enabled = true
		end
	end
end
function OpeningSeven.play(o: any?): boolean
	local ok, good = pcall(play, o)
	if not ok then
		warn("[BitLeveling] the opening broke: " .. tostring(good))
		if o and o.prep then
			pcall(o.prep.destroy)
		end
		if o and o.reveal then
			pcall(o.reveal)
		end
		OpeningSeven.clear()
		return false
	end
	return good
end

return OpeningSeven
