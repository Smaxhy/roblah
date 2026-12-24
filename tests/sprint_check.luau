--[[
	THE ANIME SPRINT AND ITS WIND (client/PlayerAnim's sprint layer, client/RunFx), on
	@lune/roblox instances:
		lune run tests/sprint_check
	  - at full speed on the ground a Hunter leans deep into the run, head up, and the run's own
	    swing (each joint's Transform, the Animator's) is carried further: a long stride, big arms
	  - slow, or in a fight's stance, it doesn't; the start is told once, a footfall each time the
	    legs pass
	  - the wind: a sprint's start and a dash lay WINDS crescent strokes (white Beams, facing the
	    camera, thin at their ends), a footfall one streak; each is gone when it ends; the cap holds
	  - a weapon's wrist (Hunter/WeaponModels): a spear's tip stays level through its thrust
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Loader = require("./loader")
local I = roblox.Instance

local fails = 0
local function check(ok: any, what: string, detail: any?)
	if ok then
		print("  ok    " .. what)
	else
		fails += 1
		print("  FAIL  " .. what .. (if detail ~= nil then ": " .. tostring(detail) else ""))
	end
end

-- a frame clock and a Heartbeat we step by hand
local beats = {}
local heartbeat = { Connect = function(_, fn)
	local c = { fn = fn, Connected = true }
	function c.Disconnect()
		c.Connected = false
	end
	table.insert(beats, c)
	return c
end }
local function beat()
	for _, c in table.clone(beats) do
		if c.Connected then
			c.fn(1 / 30)
		end
	end
end
local services = {
	RunService = { Heartbeat = heartbeat, RenderStepped = heartbeat },
	Workspace = { CurrentCamera = nil },
	Players = { LocalPlayer = { Character = nil }, GetPlayers = function()
		return {}
	end },
	UserInputService = { TouchEnabled = false, KeyboardEnabled = true },
}
Loader.globals = {
	Instance = I, NumberRange = roblox.NumberRange, NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, ColorSequence = roblox.ColorSequence, Vector2 = roblox.Vector2, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector3 = roblox.Vector3,
	CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font,
	game = { GetService = function(_, name)
		return services[name] or error("no service " .. name)
	end },
}
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local client = Loader.preload(Loader.node("src/client", "Client", nil))
local R6Rig = Loader.require(shared.Hunter.R6Rig)
local PlayerAnim = Loader.require(client.PlayerAnim)
local RunFx = Loader.require(client.RunFx)

-- ── the sprint layer ──
local rig = R6Rig.build({}, { name = "Runner" })
local t = PlayerAnim.attach(rig)
check(t ~= nil, "a Hunter is tracked")
local seen = { start = 0, footfall = {}, dodge = 0 }
PlayerAnim.events.start = function()
	seen.start += 1
end
PlayerAnim.events.footfall = function(_, side)
	table.insert(seen.footfall, side)
end
-- the Animator's run, this frame: the right leg forward 30, the left back 30 (and the arms opposite)
local okT = pcall(function()
	-- (every joint of an Animator has a Transform; here one only has it once it's written)
	for _, name in { "Left Hip", "Right Shoulder", "Left Shoulder" } do
		t.motors[name].Transform = roblox.CFrame.new()
	end
	t.motors["Right Hip"].Transform = roblox.CFrame.Angles(0, 0, math.rad(30))
end)
local function runFrame(k: number)
	if not okT then
		return
	end
	t.motors["Right Hip"].Transform = roblox.CFrame.Angles(0, 0, math.rad(30 * k))
	t.motors["Left Hip"].Transform = roblox.CFrame.Angles(0, 0, math.rad(30 * k))
	t.motors["Right Shoulder"].Transform = roblox.CFrame.Angles(0, 0, math.rad(-35 * k))
	t.motors["Left Shoulder"].Transform = roblox.CFrame.Angles(0, 0, math.rad(-35 * k))
end
t.speedOverride = 8
local slow = nil
for _ = 1, 40 do
	slow = PlayerAnim.poseOf(t, 1 / 30)
end
check(slow.root[1] < 14 and seen.start == 0, "at a jog there's no sprint (lean " .. string.format("%.1f", slow.root[1]) .. ")")
t.speedOverride = 26
local fast = nil
for i = 1, 40 do
	runFrame(if i % 8 < 4 then 1 else -1)
	fast = PlayerAnim.poseOf(t, 1 / 30)
end
check(fast.root[1] >= 28, "at full speed the body leans deep into the run", string.format("%.1f", fast.root[1]))
check(fast.neck[1] <= -18, "with the head up", string.format("%.1f", fast.neck[1]))
check(seen.start == 1, "its start is told once", seen.start)
if okT then
	runFrame(1)
	local p = PlayerAnim.poseOf(t, 1 / 30)
	check(math.abs(p.rl[1] - 30 * PlayerAnim.SPRINT.legs) < 3 and math.abs(p.ll[1] + 30 * PlayerAnim.SPRINT.legs) < 3, "the stride is carried further (the legs' own swing, wider)", string.format("%.1f / %.1f", p.rl[1], p.ll[1]))
	check(p.ra[1] < -20 and p.la[1] > 20, "and the arms swing big against them", string.format("%.1f / %.1f", p.ra[1], p.la[1]))
	check(#seen.footfall >= 4, "each pass of the legs is a footfall (no closer than 0.14 s)", #seen.footfall)
else
	print("  (lune can't set Motor6D.Transform here: the swing checks are skipped)")
end
t.combatUntil = PlayerAnim.clock() + 10
for _ = 1, 30 do
	fast = PlayerAnim.poseOf(t, 1 / 30)
end
check(fast.root[1] < 22, "in a fight's stance it isn't a sprint", string.format("%.1f", fast.root[1]))

-- ── the wind ──
local folder = I.new("Folder")
RunFx._clock = function()
	return PlayerAnim.clock()
end
local now = 0
RunFx._clock = function()
	return now
end
RunFx._heartbeat = function()
	return heartbeat
end
RunFx._velocity = function()
	return roblox.Vector3.new(0, 0, -24)
end
RunFx.start({ root = folder })
local runner = R6Rig.build({}, { name = "Runner2" })
runner.Parent = folder
local okB, errB = pcall(RunFx.burst, runner)
check(okB, "a burst runs", errB)
local strokes, beams, good = 0, 0, 0
for _, d in folder:GetChildren() do
	if d.Name == "RunWind" then
		strokes += 1
		local b = d:FindFirstChildOfClass("Beam")
		if b then
			beams += 1
			if b.FaceCamera and b.Segments >= 8 and b.Width0 < b.Width1 and (d :: any).Anchored and not (d :: any).CanCollide and b.Color.Keypoints[1].Value.R > 0.9 then
				good += 1
			end
		end
	end
end
check(strokes == RunFx.WINDS and beams == strokes, string.format("a sprint's start lays %d crescent strokes", RunFx.WINDS), strokes)
check(good == strokes, "each a white Beam facing the camera, thin at one end, anchored and not colliding", good)
local okF, errF = pcall(RunFx.footfall, runner, "Right")
check(okF and RunFx.alive() == RunFx.WINDS + 1, "a footfall flicks one streak back off the foot", errF or RunFx.alive())
for _ = 1, 20 do
	now += 1 / 30
	beat()
end
check(RunFx.alive() == 0 and #folder:GetChildren() == 1, "and every stroke is gone when it ends", RunFx.alive())
for _ = 1, 30 do
	RunFx.burst(runner)
end
check(RunFx.alive() <= RunFx.CAP, "no more than the cap at once", RunFx.alive())
for _ = 1, 30 do
	now += 1 / 30
	beat()
end

-- ── a spear's wrist ──
local spear = R6Rig.build({ weapon = "hunter_spear" }, { name = "Spear" })
check(spear:GetAttribute("WeaponAim") ~= nil and spear:FindFirstChild("WeaponWristRight") ~= nil, "a spear gets its wrist (and its pitch)", spear:GetAttribute("WeaponAim"))
local ts = PlayerAnim.attach(spear)
check(ts and ts.motors["Right Wrist"] ~= nil, "PlayerAnim finds the wrist")
local p = PlayerAnim.blank()
PlayerAnim.aimAt(p, PlayerAnim.AIM.stance.spear, 1)
PlayerAnim.aimAt(p, PlayerAnim.AIM.swing.thrust[2], 4)
p.ra[1], p.root[1] = 92, 16
p.hold = spear:GetAttribute("WeaponAim")
local bend = PlayerAnim.bendOf(p, p.ra[1])
local pitch = p.hold + p.ra[1] - p.root[1] - bend
check(math.abs(pitch) < 5, "at a thrust's end the spear points level ahead, not at the sky", string.format("%.1f", pitch))
local rest = PlayerAnim.blank()
rest.hold = p.hold
check(PlayerAnim.bendOf(rest, 0) == 0, "and out of a fight it's held as built")

print(string.format("\nsprint_check: %d failed", fails))
process.exit(if fails > 0 then 1 else 0)
