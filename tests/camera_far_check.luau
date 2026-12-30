--[[
	THE CAMERA FAR FROM THE MIDDLE OF THE WORLD (client/PlayerCamera, client/CombatFx): a Gate is some 7,000 studs out,
	where a place is only true to about a thousandth of a stud. The lock's lean, the drawing back from a big boss and
	the shake of a fight are put on after Roblox's camera and taken off before its next: if that ever fails they add up,
	and the camera ends on the floor. A stand-in for Roblox's camera (it turns on from where the last frame left it),
	a boss of sixteen studs, a fight that never stops shaking.
	Run: lune run tests/camera_far_check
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
local PlayerCamera, CombatFx = h.optional("PlayerCamera"), h.optional("CombatFx")
for _, at in { V(0, 0, 0), V(6900, -1010, 5882), V(-7400, -1010, 9200) } do
	print("== at " .. tostring(at))
	local hunter = h.rig("crystal_longsword", at + V(0, 3, 0), 2)
	local root = h.unwrap(hunter):FindFirstChild("HumanoidRootPart")
	local boss = roblox.Instance.new("Model")
	for i = 1, 4 do
		local p = roblox.Instance.new("Part")
		p.Size, p.CFrame = V(6, 6, 5), CF(at + V(0, i * 4 - 1, -14))
		p.Parent = boss
		if i == 1 then
			boss.PrimaryPart = p
		end
	end
	boss:SetAttribute("Boss", true)
	h.livePlayer.Character = hunter
	PlayerCamera.start({ clock = h.now, cast = function()
		return nil
	end, target = function()
		return boss
	end, boss = function()
		return boss
	end, blocked = function()
		return false
	end })
	PlayerCamera.setActive(true)
	local cam = h.camera
	local focus = root.CFrame.Position + V(0, 1.5, 0)
	local rot = roblox.CFrame.Angles(math.rad(-10), 0, 0)
	cam.CFrame, cam.CameraType = CF(focus - rot.LookVector * 17) * rot, roblox.Enum.CameraType.Custom
	cam.Focus = CF(focus)
	local steps = {}
	local function run(dt: number)
		table.clear(steps)
		for _, s in H.steps do
			table.insert(steps, { if typeof(s[1]) == "EnumItem" then s[1].Value else s[1], s[2] })
		end
		table.insert(steps, { roblox.Enum.RenderPriority.Camera.Value, function()
			local look = cam.CFrame.LookVector
			local yaw, pitch = math.atan2(-look.X, -look.Z), math.asin(math.clamp(look.Y, -1, 1))
			local r = roblox.CFrame.Angles(0, yaw, 0) * roblox.CFrame.Angles(pitch, 0, 0)
			cam.CFrame = CF(focus - r.LookVector * 17) * r
			h.pitch = math.deg(pitch)
		end })
		table.sort(steps, function(a, b)
			return a[1] < b[1]
		end)
		for _, s in steps do
			s[2](dt)
		end
	end
	local lo, hi = 90, -90
	local low = math.huge
	for i = 1, 900 do
		h.advance(h.now() + 1 / 60)
		if i % 12 == 0 then
			CombatFx.shake(0.7)
			CombatFx.nudge(V(1, 0, 0), 1.5)
		end
		run(1 / 60)
		lo, hi = math.min(lo, h.pitch), math.max(hi, h.pitch)
		low = math.min(low, cam.CFrame.Position.Y - at.Y)
	end
	check(CombatFx and next(H.steps) ~= nil and PlayerCamera.st.tilt > 0.02, "the lean is on and the fight shakes", string.format("%.1f degrees", math.deg(PlayerCamera.st.tilt)))
	check(hi - lo < 1.5, "after fifteen seconds the player's own angle is what it was", string.format("%.1f to %.1f degrees", lo, hi))
	check(low > 4, "and the camera never comes down to the floor", string.format("%.1f studs above it", low))
	PlayerCamera.setActive(false)
end

-- ── what stops it: a wall, and never a body ──
do
	print("== walls and bodies")
	local I = roblox.Instance.new
	local boss, box, limb = I("Model"), I("Part"), I("Part")
	I("Humanoid").Parent = boss
	box.Name, box.Transparency, box.Parent = "HumanoidRootPart", 1, boss
	local arm = I("Model")
	arm.Parent, limb.Parent = boss, arm
	local glass, wall = I("Part"), I("Part")
	glass.Transparency, glass.Parent, wall.Parent = 0.6, I("Folder"), I("Folder")
	-- (the ray meets them in this order)
	local world = { { box, 2 }, { limb, 4 }, { glass, 7 }, { wall, 12 } }
	local rays = 0
	PlayerCamera.start({ clock = h.now, cast = false })
	local plain = PlayerCamera.ray
	PlayerCamera.ray = function(from, dir, ignore)
		rays += 1
		for _, w in world do
			local out = false
			for _, no in ignore do
				local n = h.unwrap(no)
				out = out or n == w[1] or w[1]:IsDescendantOf(n)
			end
			if not out and w[2] <= dir.Magnitude then
				return { Instance = w[1], Position = from + dir.Unit * w[2] }
			end
		end
		return nil
	end
	local from, back = V(0, 5, 0), V(0, 0, 17)
	check(PlayerCamera.cast(from, back, {}, true) == 12, "beside a boss the camera stands at the wall behind it, not at the back of your head", PlayerCamera.cast(from, back, {}, true))
	check(PlayerCamera.cast(from, back, {}) == 7, "a room is measured to its glass too", PlayerCamera.cast(from, back, {}))
	table.remove(world)
	rays = 0
	check(PlayerCamera.cast(from, back, {}, true) == nil and rays <= 4, "and with no wall there it stays where it is", rays .. " rays")
	-- the same eyes look for the floor: a warning lies on it, however tall the one it is told from
	local floor = I("Part")
	floor.Parent = I("Folder")
	world = { { box, 1 }, { limb, 3 }, { floor, 12 } }
	local middle = V(4, 31, 9)
	check(CombatFx.floorAt(middle) == 20, "a boss whose middle is eleven studs up warns on the floor, not in the air at its belly", CombatFx.floorAt(middle))
	world = {}
	check(math.abs(CombatFx.floorAt(middle) - 28.4) < 1e-6, "and over nothing at all it is a person's height down", CombatFx.floorAt(middle))
	local a, b, c = CombatFx.hurtK(0.01), CombatFx.hurtK(0.04), CombatFx.hurtK(0.3)
	check(a < 0.3 and b < 0.5 and c == 1 and CombatFx.hurtK(nil) == 1, "a scratch hardly shows on the screen, a hard blow does", string.format("%.2f %.2f %.2f", a, b, c))
	PlayerCamera.ray = plain
end
-- ── a house's own wall, whose block this device hides under its shaped model: Roblox's camera looks through it ──
do
	print("== a house behind you")
	local I = roblox.Instance.new
	local hunter = h.rig("crystal_longsword", V(0, 3, 0), 2)
	h.livePlayer.Character = hunter
	local focus = h.unwrap(hunter):FindFirstChild("HumanoidRootPart").CFrame.Position + V(0, 1.5, 0)
	local city = I("Folder")
	local function block(size: Vector3, z: number, isHidden: boolean, model: Instance?): any
		local p = I("Part")
		p.Size, p.CFrame, p.Parent = size, CF(focus + V(0, 0, z)), model or city
		if isHidden then
			p:SetAttribute("KitHidden", true)
		end
		return p
	end
	local world: { any } = {}
	local plain = PlayerCamera.ray
	PlayerCamera.ray = function(from, dir, ignore)
		local best: any = nil
		for _, p in world do
			if dir.Z > 1e-3 and not table.find(ignore, p) then
				local t = (p.CFrame.Position.Z - p.Size.Z / 2 - from.Z) / dir.Z
				if t >= 0 and t <= 1 and (best == nil or t < best.t) then
					best = { t = t, Instance = p, Position = from + dir * t, Normal = V(0, 0, -1) }
				end
			end
		end
		return best
	end
	local function none()
		return nil
	end
	PlayerCamera.start({ clock = h.now, cast = false, target = none, boss = none, foe = none, blocked = function()
		return false
	end })
	PlayerCamera.setActive(true)
	local cam = h.camera
	cam.CameraType = roblox.Enum.CameraType.Custom
	-- (as Roblox turns it: from where the last frame left it, and always at the player's own distance)
	local function look(yaw: number, seconds: number): (number, number)
		local far, near = 0, 99
		cam.CFrame = roblox.CFrame.Angles(0, math.rad(yaw), 0) * roblox.CFrame.Angles(math.rad(-10), 0, 0)
		for _ = 1, seconds * 60 do
			h.advance(h.now() + 1 / 60)
			PlayerCamera.pre()
			local l = cam.CFrame.LookVector
			local r = roblox.CFrame.Angles(0, math.atan2(-l.X, -l.Z), 0) * roblox.CFrame.Angles(math.asin(math.clamp(l.Y, -1, 1)), 0, 0)
			cam.CFrame, cam.Focus = CF(focus - r.LookVector * 17) * r, CF(focus)
			PlayerCamera.post(1 / 60)
			far, near = math.max(far, cam.CFrame.Position.Z - focus.Z), math.min(near, (cam.CFrame.Position - focus).Magnitude)
		end
		return far, near
	end
	local far = look(0, 1)
	check(far > 16, "with nothing behind you the camera stands where you put it", string.format("%.1f", far))
	world = { block(V(30, 24, 20), 18, true) } -- (its face 8 studs behind you)
	far = look(0, 2)
	check(far <= 7 and far > 5, "a house 8 studs behind you: the camera stays in the street", string.format("%.1f", far))
	far = look(50, 2)
	check(far <= 7.1 and far > 5, "and looking along its wall the picture's edge doesn't cut into it", string.format("%.1f", far))
	world = { block(V(90, 190, 64), 40, true) } -- (a tower: its pillars stand 1.6 studs out)
	far = look(0, 1)
	check(far < 5.4 and far > 4, "and off the pillars of a tower", string.format("%.1f", far))
	world = { block(V(30, 24, 20), 18, true) }
	look(0, 1)
	world = {}
	look(0, 0.1)
	local d = (cam.CFrame.Position - focus).Magnitude
	check(d > 7 and d < 15, "past the house it goes out again at a walk, not with a jump", string.format("%.1f", d))
	look(0, 1)
	d = (cam.CFrame.Position - focus).Magnitude
	check(d > 16.5, "to where you had it", string.format("%.1f", d))
	-- (what this device hides can't be told to a part here: a stand-in for one)
	world = { { Transparency = 0, LocalTransparencyModifier = 1, Size = V(0.6, 14, 0.6), CFrame = CF(focus + V(0, 0, 6)), GetAttribute = function()
		return true
	end, FindFirstAncestorOfClass = function()
		return nil
	end } }
	far = look(0, 1)
	check(far > 16, "a lamp post behind you doesn't pull it in", string.format("%.1f", far))
	local beast = I("Model")
	beast.Parent = city
	I("Humanoid").Parent = beast
	world = { block(V(12, 14, 6), 8, true, beast) }
	far = look(0, 1)
	check(far > 16, "nor does a big monster", string.format("%.1f", far))
	world = { block(V(30, 24, 20), 11.5, true) } -- (1.5 studs behind you)
	far = look(0, 2)
	check(far < 1.5 and cam.CFrame.Position.Y - focus.Y > 1.5, "your back to the wall: it looks over your head", string.format("%.1f behind, %.1f up", far, cam.CFrame.Position.Y - focus.Y))
	PlayerCamera.setActive(false)
	PlayerCamera.ray = plain
end
print(string.format("camera_far_check: %d good, %d FAILED", good, bad))
if bad > 0 then
	process.exit(1)
end
