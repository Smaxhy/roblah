--[[
	THE TITLE'S STAGE (BitLeveling): the place behind the title and main menu (UI/TitleMenu), live,
	in the skyline's own city, with your own character standing in it. The place says how far you
	have come: a child's is the playground, most lives have the roof of the old block (laundry, pots,
	a lit room, the towers a long way off), and from rank B up it is a tower's roof over the river,
	with the whole city below. Whoever you live with stands there too. Behind you, in every one of
	them, one great Gate; the light on you is your rank's own colour. Nobody yet: a dark figure
	against the Gate, the one you could be.

		local stage = TitleStage.start({ life? })
		stage.setYou(look, ap?, opts?, life?)     your character (opts: OneLook.opts of the appearance)
		stage.spot({ x, y, tall }?)               a phone's own place for you (shares of the screen)
		stage.frame(k)                            0 the title, 1 a page is open (a step closer)
		stage.ready() -> boolean                  the place is up and somebody stands in it
		stage.surge()                             a light over the scene: something begins
		stage.destroy()                           the camera and the light go back to the skyline
		TitleStage.place(life) -> id              pure: "roof" | "yard" | "pad"

	The camera is the skyline's (Skyline.hold), set each frame from where you stand and the shape of
	the screen: you're right of the middle on a wide screen, over the buttons on a tall one.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Actors = require(script.Parent:WaitForChild("Actors"))
local StageFx = require(script.Parent:WaitForChild("StageFx"))

local TitleStage = {}
local V = Vector3.new

local function optional(name: string): any
	local ok, m = pcall(function()
		return require(script.Parent:FindFirstChild(name) :: any)
	end)
	return if ok then m else nil
end

-- where you stand (the skyline's own studs), the way the camera looks past you, and the light
TitleStage.PLACES = {
	roof = { shot = "titleRoof", set = "rooftop", at = V(-670, 70.4, 558), to = V(0.606, 0, -0.795), key = Color3.fromRGB(255, 214, 176), rim = Color3.fromRGB(150, 170, 255) },
	yard = { shot = "titleYard", set = "playground", at = V(-384, 0.6, 862), to = V(0.51, 0, -0.86), key = Color3.fromRGB(255, 206, 160), rim = Color3.fromRGB(255, 160, 120) },
	pad = { shot = "titlePad", set = "pad", at = V(418, 300.3, 632), to = V(-0.19, 0, -0.98), key = Color3.fromRGB(255, 222, 190), rim = Color3.fromRGB(120, 200, 255) },
}
function TitleStage.place(life: any): string
	if type(life) ~= "table" or not life.alive then
		return "roof"
	end
	if (tonumber(life.age) or 20) < 13 then
		return "yard"
	end
	local ap = life.appearance
	return if type(ap) == "table" and (tonumber(ap.rank) or 0) >= 4 then "pad" else "roof"
end
-- who lives with you: a partner first, then children, two at most
function TitleStage.family(life: any): { any }
	local out: { any } = {}
	if type(life) ~= "table" then
		return out
	end
	for _, want in { "partner", "child" } do
		for _, r in life.relations or {} do
			if #out < 2 and r.alive ~= false then
				local is = if want == "partner" then r.married or r.kind == "spouse" or r.kind == "partner" else r.kind == "child"
				if is and not (want == "partner" and #out > 0) then
					table.insert(out, r)
				end
			end
		end
	end
	return out
end
local function sizeOf(age: any): number
	local a = tonumber(age) or 20
	return if a < 14 then math.clamp(0.5 + a * 0.032, 0.5, 0.95) else 1
end

function TitleStage.start(o: any?): any
	local opts = o or {}
	local Skyline = optional("BackdropSkyline")
	local handle: any = { place = TitleStage.place(opts.life) }
	local dead, zoom, zoomTo = false, 0, 0
	local folder = Instance.new("Folder")
	folder.Name = "TitleStage"
	folder:SetAttribute("ClientScene", true)
	local fx = StageFx.new(folder, {})
	local you: any = nil
	local others: { any } = {}
	-- (you, known already; else, if it's still on its way, a moment's wait for it: the stranger is
	-- for somebody who has never lived, not for who you were a second ago)
	local wanted: any = if opts.you then { person = opts.you, life = opts.life } else nil
	local waitBy = if opts.wait and not wanted then os.clock() + 3 else 0
	local up, whole = false, false
	local place = TitleStage.PLACES[handle.place]
	local key, rim: any = nil, nil
	local gate: any = nil
	local calm = false
	pcall(function()
		calm = (require(script.Parent.UI.Motion) :: any).reduced() == true
	end)

	-- (the place is up and the character is whole: never a half-dressed one)
	function handle.ready(): boolean
		return up and whole
	end
	function handle.frame(k: number)
		zoomTo = k
	end
	-- (a phone's own place for you: { across, middle down, how tall }, shares of the screen)
	function handle.spot(s: any)
		handle.at = s
	end
	function handle.surge()
		if up and you then
			pcall(function()
				fx:ring(you.ground.Position + V(0, 0.15, 0), place.rim, 9, 0.7)
			end)
		end
	end

	-- the opening's own Hunter, until somebody has made one
	local function stranger(): any
		local Opening = optional("OpeningCutscene")
		local G = Opening and Opening.GROWN
		return if G then { preset = G.preset, look = G.look, weapon = { base = G.weapon, stars = 3 }, rank = G.rank, class = G.class } else { preset = "fighter_c", rank = 3 }
	end
	local function right(): Vector3
		return place.to:Cross(V(0, 1, 0)).Unit
	end
	local function spot(side: number, back: number): CFrame
		local p = place.at + right() * side + place.to * back
		local w = Skyline.point(p.X, p.Y, p.Z)
		-- (facing the camera, a little across it)
		local cam = place.at - place.to * 14 - right() * 3
		local c = Skyline.point(cam.X, p.Y, cam.Z)
		return CFrame.lookAt(w, V(c.X, w.Y, c.Z))
	end
	-- (a Monarch's Gate has their own class's light in it)
	local function crownLight(): any
		local ap = type(opts.life) == "table" and opts.life.appearance
		if type(ap) ~= "table" or not ap.monarch or not ap.class then
			return nil
		end
		local c: Color3 = (require(script.Parent.UI.Theme) :: any).classColor(ap.class)
		local white = Color3.new(1, 1, 1)
		return { rim = c:Lerp(white, 0.3), swirl = c, inner = c:Lerp(white, 0.72), glow = c }
	end
	local function people()
		if dead or not up then
			return
		end
		local w = wanted or { person = stranger() }
		if you then
			you:destroy()
			you = nil
		end
		for _, a in others do
			a:destroy()
		end
		table.clear(others)
		local life = w.life
		local p = w.person
		p.name = "You"
		p.scale = if life then sizeOf(life.age) else 1
		you = Actors.person(folder, p) or Actors.person(folder, stranger())
		if not you then
			whole = true -- (nobody could be built: the place alone)
			return
		end
		-- (you look out at the player; the one nobody has lived yet looks into the Gate)
		you:place(spot(0, 0) * CFrame.Angles(0, math.rad(if wanted then -14 else 152), 0))
		local ease: any = "relax"
		pcall(function()
			-- (at ease with the weapon in hand, as the drawn picture has them)
			local over = if wanted then nil else { ra = { 2, 24, 0 }, aim = { -48, 1, 78 } }
			ease = (require(script.Parent.UI.FigurePose) :: any).calm(you.model:GetAttribute("WeaponFamily"), over)
		end)
		you:snap(if p.scale < 1 then "wonder" else ease)
		-- (nobody has lived yet: only a shape, with the Gate's light round its edge)
		if not wanted then
			local shape = Instance.new("Highlight")
			shape.Name = "Someday"
			shape.FillColor, shape.FillTransparency = Color3.fromRGB(8, 10, 22), 0.06
			shape.OutlineColor, shape.OutlineTransparency = Color3.fromRGB(150, 200, 255), 0.45
			shape.DepthMode = Enum.HighlightDepthMode.Occluded
			shape.Parent = you.model
		end
		-- (your rank's own light, from behind)
		if rim then
			local tint = place.rim
			pcall(function()
				local r = tonumber(p.rank) or 0
				if r >= 1 then
					tint = (require(script.Parent.UI.Theme) :: any).rankColor(r):Lerp(place.rim, 0.25)
				end
			end)
			rim.light.Color = tint
		end
		local Looks: any = nil
		pcall(function()
			Looks = (require((ReplicatedStorage :: any):FindFirstChild("LifeSim").Hunter.Looks) :: any)
		end)
		local family = TitleStage.family(life)
		for i, r in family do
			local look = r.look
			if type(look) ~= "table" or not look.top then
				local ok, l = pcall(function()
					return (Looks.forPerson(r.id or r.name or i, nil, { civilian = true, mixed = true, gender = r.gender }))
				end)
				look = if ok then l else nil
			end
			if look then
				local child = r.kind == "child"
				local a = Actors.person(folder, { name = "Family" .. i, look = look, civilian = true, scale = if child then sizeOf(r.age or 8) else 1 })
				if a then
					a:place(spot(if i == 1 then 3.1 else -3.3, if child then -0.5 else 1.2) * CFrame.Angles(0, math.rad(if i == 1 then 20 else -20), 0))
					a:snap(if child then "wonder" else "relax")
					if child then
						a:look(you:head())
					end
					table.insert(others, a)
				end
			end
		end
		folder:SetAttribute("Cast", 1 + #others)
		local mine = you
		task.spawn(function()
			local Ready = optional("FigureReady")
			-- (nobody is seen half-dressed: the menu doesn't wait for it longer than six seconds, and until they are
			-- whole there is nobody there, not somebody made of blocks)
			local hidden, seen = true, nil :: any
			local function veil(d: Instance)
				if d:IsA("BasePart") then
					d.LocalTransparencyModifier = if hidden then 1 else 0
				end
			end
			if Ready then
				for _, d in mine.model:GetDescendants() do
					veil(d)
				end
				seen = mine.model.DescendantAdded:Connect(veil)
				task.delay(6, function()
					if you == mine then
						whole = true
					end
				end)
				pcall(Ready.wait, mine.model, 20)
				hidden = false
				seen:Disconnect()
				for _, d in mine.model:GetDescendants() do
					veil(d)
				end
			end
			if you == mine then
				whole = true
			end
		end)
	end
	function handle.setYou(look: any, ap: any?, build: any?, life: any?)
		local p: any = {}
		for k, v in build or {} do
			p[k] = v
		end
		p.look = look
		wanted = { person = p, life = life }
		if up and waitBy == 0 then
			pcall(people)
		end
	end
	function handle.destroy()
		if dead then
			return
		end
		dead = true
		if gate then
			pcall(gate.destroy, gate)
		end
		folder:Destroy()
		if Skyline then
			pcall(Skyline.hold, nil)
			pcall(Skyline.cinematic, false)
		end
	end

	if not (Skyline and Skyline.hold) then
		return handle
	end
	task.spawn(function()
		pcall(Skyline.build)
		local by = os.clock() + 40 -- (the opening may lie over it, and the city waits while that runs)
		while not dead and not Skyline.isReady() and os.clock() < by do
			task.wait()
		end
		if dead or not Skyline.isReady() then
			return
		end
		Skyline.cinematic(true)
		Skyline.shot(place.shot, true)
		while not dead and Skyline.stage(place.set) == nil and os.clock() < by do
			task.wait()
		end
		if dead then
			return
		end
		folder.Parent = Workspace
		key = fx:lamp(place.key, 18, 2.2)
		rim = fx:lamp(place.rim, 14, 2.4)
		local function lampAt(l: any, side: number, y: number, back: number)
			local p = place.at + right() * side + place.to * back + V(0, y, 0)
			l.set(Skyline.point(p.X, p.Y, p.Z))
		end
		lampAt(key, -5, 7, -8)
		lampAt(rim, 4.5, 7, 5)
		while not dead and wanted == nil and os.clock() < waitBy do
			task.wait()
		end
		if dead then
			return
		end
		waitBy = 0
		up = true
		-- THE GREAT GATE, behind you on the line from the camera, as the drawn picture has it (UI/TitleArt)
		pcall(function()
			local GV = optional("GateVfx")
			if GV then
				local c = place.at + place.to * 42 + right() * 4.2 + V(0, 6.4, 0)
				local at = Skyline.point(c.X, c.Y, c.Z)
				local eye = place.at - place.to * 12
				local g = GV.new(folder, CFrame.lookAt(at, Skyline.point(eye.X, eye.Y + 4, eye.Z)), 11.5, { rank = 4, quality = if calm then "lite" else nil, look = crownLight() })
				g:open(0.05)
				gate = g
				pcall(GV.autoStep)
			end
		end)
		-- (a look that can't be built: the stranger; and the camera takes its place whatever happens)
		if not pcall(people) then
			wanted = nil
			if not pcall(people) then
				whole = true
			end
		end
		local t = 0
		local function shot(dt: number)
			t += dt
			zoom += (zoomTo - zoom) * (1 - math.exp(-dt * (if calm then 60 else 5)))
			-- (a step that breaks costs that one movement, never the camera: without it the title lost its Hunter)
			for _, a in others do
				pcall(a.step, a, dt)
			end
			if you then
				pcall(you.step, you, dt)
			end
			local cam = Workspace.CurrentCamera
			if not cam then
				return
			end
			local vp = cam.ViewportSize
			local aspect = vp.X / math.max(1, vp.Y)
			local tall = aspect < 1.1
			local tallness = if you then 5.4 * you.scale else 5.4
			-- (how much of the screen's height the body takes, and where on it its middle is)
			local fov = 34
			local half = math.tan(math.rad(fov / 2))
			local at = handle.at
			local fill = (if at then at[3] elseif tall then 0.36 else 0.6) + 0.05 * zoom
			local dist = math.clamp(tallness / fill / (2 * half), 8, 17)
			local sx, sy = if at then at[1] * 2 - 1 elseif tall then 0 else 0.38, if at then 1 - at[2] * 2 elseif tall then 0.27 else -0.1
			local mid = place.at + V(0, tallness * 0.5, 0)
			local sway = if calm then 0 else math.sin(t * 0.22) * 0.35
			local eye = mid - place.to * dist + right() * (sway - 1.2) + V(0, 0.7, 0)
			local cf = CFrame.lookAt(Skyline.point(eye.X, eye.Y, eye.Z), Skyline.point(mid.X, mid.Y, mid.Z))
			-- (turn the camera so the body lands there: left of it, it's on the right)
			cf = cf * CFrame.Angles(0, math.atan(sx * half * aspect), 0) * CFrame.Angles(-math.atan(sy * half), 0, 0)
			cam.CameraType = Enum.CameraType.Scriptable
			cam.CFrame = cf
			cam.FieldOfView = fov
		end
		Skyline.hold(shot)
		-- (whoever took the camera meanwhile and only let go of it: it is the title's again)
		while not dead do
			task.wait(0.5)
			if not dead and Skyline.held and not Skyline.held() then
				Skyline.hold(shot)
			end
		end
	end)
	return handle
end

return TitleStage
