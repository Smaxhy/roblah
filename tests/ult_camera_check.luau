--[[
	THE PICTURE IN AN ULTIMATE (the owner: "camere also glitches a bit hwne u ult"): client/PlayerCamera,
	client/FightCam and client/CombatFx together, sixty pictures a second, with a stand-in for Roblox's own camera.
	However it is called (alone, two at once, a finisher on top, ten blows and their shakes, beside a wall, carried
	through the air, beaten in the middle of it) the picture never turns or moves further from one frame to the next
	than an eye follows, never changes its mind in between, and ends where the player had it.
	Run: lune run tests/ult_camera_check
]]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local V, CF = roblox.Vector3.new, roblox.CFrame.new
local good, bad = 0, 0
local function check(ok: any, what: string, got: any?)
	good += if ok then 1 else 0
	bad += if ok then 0 else 1
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if got ~= nil then "  (" .. tostring(got) .. ")" else ""))
end
local H = require("../tools/vfx/fx_harness")
local h = H.new({ tier = "high", step = 1 / 60, random = true })
h.livePlayer = { Name = "Tester", UserId = 1, CameraMaxZoomDistance = 30, CameraMinZoomDistance = 4 } :: any
local PC, Fx, Cam = h.optional("PlayerCamera"), h.optional("CombatFx"), h.optional("FightCam")
local hunter = h.rig("mana_staff", V(0, 3, 0), 2)
local body = h.unwrap(hunter)
local root = body:FindFirstChild("HumanoidRootPart")
h.livePlayer.Character = hunter
local wallX: number? = nil -- (a wall on that side of you, in its plane)
local foe: any = nil
PC.start({ clock = h.now, cast = false, target = function()
	return foe
end, boss = function()
	return nil
end, foe = function()
	return nil
end, blocked = function()
	return false
end })
local stone = roblox.Instance.new("Part")
stone.Parent = roblox.Instance.new("Folder")
PC.ray = function(from, dir, _ignore)
	if not wallX then
		return nil
	end
	local t = (wallX - from.X) / (if math.abs(dir.X) > 1e-4 then dir.X else 1e-4)
	if t >= 0 and t <= 1 then
		return { Instance = stone, Position = from + dir * t, Normal = V(-math.sign(wallX), 0, 0) }
	end
	return nil
end
PC.setActive(true)
local cam = h.camera
cam.CameraType = roblox.Enum.CameraType.Custom
local AT = V(0, 3, 0)
local function put(at: any)
	local by = at - root.CFrame.Position
	for _, p in body:GetDescendants() do
		if p:IsA("BasePart") then
			p.CFrame += by
		end
	end
end
local function frame(): any
	h.advance(h.now() + 1 / 60)
	local steps = {}
	for _, s in H.steps do
		table.insert(steps, { if typeof(s[1]) == "EnumItem" then s[1].Value else s[1], s[2] })
	end
	table.insert(steps, { roblox.Enum.RenderPriority.Camera.Value, function()
		local l = cam.CFrame.LookVector
		local r = roblox.CFrame.Angles(0, math.atan2(-l.X, -l.Z), 0) * roblox.CFrame.Angles(math.asin(math.clamp(l.Y, -1, 1)), 0, 0)
		local focus = root.CFrame.Position + V(0, 1.5, 0)
		cam.CFrame, cam.Focus = CF(focus - r.LookVector * 17) * r, CF(focus)
	end })
	table.sort(steps, function(a, b)
		return a[1] < b[1]
	end)
	for _, s in steps do
		s[2](1 / 60)
	end
	return cam.CFrame
end
local function angle(a: any, b: any): number
	return math.deg(math.acos(math.clamp(a.LookVector:Dot(b.LookVector), -1, 1)))
end
-- plays it: what: { [second] = f }. -> the most it turned and moved in a frame, and how hard the turn itself jerked
local function film(name: string, seconds: number, what: { { any } }, most: { turn: number, move: number })
	wallX, foe = nil, nil
	body.Humanoid.Health = 100
	put(AT)
	Cam.clear()
	cam.FieldOfView = 70
	cam.CFrame = roblox.CFrame.Angles(math.rad(-10), 0, 0)
	for _ = 1, 40 do
		frame()
	end
	local start = frame()
	local was, t, i = start, 0, 1
	local turn, move, wide, jerk, turned, lastTurn, fovWas = 0, 0, 0, 0, 0, 0, cam.FieldOfView
	while t < seconds do
		while what[i] and t >= what[i][1] do
			what[i][2]()
			i += 1
		end
		local now = frame()
		t += 1 / 60
		local a = angle(was, now)
		turn, move = math.max(turn, a), math.max(move, (now.Position - was.Position).Magnitude)
		jerk = math.max(jerk, math.abs(a - lastTurn))
		wide = math.max(wide, math.abs(cam.FieldOfView - fovWas))
		turned = math.max(turned, angle(start, now))
		was, lastTurn, fovWas = now, a, cam.FieldOfView
	end
	local last = was
	check(turn < most.turn and move < most.move and jerk < 1.6 and wide < 1.6, name .. ": it never jumps", string.format("the most in a frame: %.1f degrees, %.2f studs, %.1f more than the frame before, view %.1f", turn, move, jerk, wide))
	local home = (last.Position - root.CFrame.Position) - (start.Position - AT)
	check(angle(start, last) < 1.5 and home.Magnitude < 1, name .. ": and it is back where you had it", string.format("%.1f degrees, %.1f studs", angle(start, last), home.Magnitude))
	return turned
end
local AHEAD = V(0, 0, -1)
local function ult(way: any?, kind: string?, t: number?): any
	return function()
		Cam.ult(root.CFrame.Position, way or AHEAD, kind or "lane", t or 0.4)
	end
end
local LIMIT = { turn = 3, move = 1.1 }
local turned = film("one ultimate", 4, { { 0.1, ult() } }, LIMIT)
check(turned > 12, "and it is shown from beside", string.format("%.0f degrees", turned))
film("a second on top of it, the other way", 5, { { 0.1, ult(AHEAD) }, { 0.9, ult(V(1, 0, 0), "fan") } }, LIMIT)
film("a second as the first lets go", 6, { { 0.1, ult(AHEAD) }, { 1.6, ult(V(-1, 0, 0)) } }, LIMIT)
film("a finisher in it, and one after", 5, { { 0.1, ult() }, { 0.6, function()
	Cam.blow(V(1, 0, 0), { ender = true, step = 4, force = 2 })
	Cam.beat("ender")
end }, { 1.7, function()
	Cam.beat("ender")
end } }, LIMIT)
local blows = { { 0.1, ult() } }
for k = 1, 10 do
	table.insert(blows, { 0.4 + k * 0.1, function()
		Cam.struck()
		Fx.punch(7)
	end })
end
film("ten blows of it", 4.5, blows, LIMIT)
film("a wall on the side it goes to", 4.5, { { 0.1, ult() }, { 0.15, function()
	wallX = if (Cam.st.side or 1) > 0 then 5 else -5
end } }, { turn = 3.4, move = 1.5 })
film("a wall on both sides in turn", 4.5, { { 0.05, function()
	wallX = 5
end }, { 0.1, ult() }, { 0.8, function()
	wallX = -6
end }, { 1.2, function()
	wallX = nil
end } }, { turn = 3.4, move = 11 })
film("carried twelve studs by it", 4, { { 0.1, ult() }, { 0.6, function()
	put(AT + V(0, 0, -12))
end } }, { turn = 3, move = 2.6 })
film("beaten in the middle of it", 4, { { 0.1, ult() }, { 0.7, function()
	body.Humanoid.Health = 0
end } }, LIMIT)
film("the one you look at dies, and the lock takes another", 5, { { 0.05, function()
	foe = roblox.Instance.new("Model")
	local p = roblox.Instance.new("Part")
	p.CFrame, p.Parent = CF(0, 3, -14), foe
	foe.PrimaryPart = p
end }, { 0.1, ult() }, { 0.6, function()
	foe = nil
end } }, LIMIT)
-- (and the shakes, which are on top of it)
Cam.clear()
for _ = 1, 30 do
	frame()
end
Cam.ult(AT, AHEAD, "lane", 0.4)
for _ = 1, 20 do
	frame()
end
local most = 0
for k = 1, 60 do
	if k % 4 == 1 then
		Fx.shake(0.9)
	end
	local a = frame()
	local b = frame()
	most = math.max(most, angle(a, b))
end
check(most < 3, "ten great shakes in it are felt and don't throw it about", string.format("%.1f degrees in a frame", most))
print(string.format("ult_camera_check: %d good, %d FAILED", good, bad))
if bad > 0 then
	process.exit(1)
end
