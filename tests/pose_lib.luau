--[[
	EVERY POSE A HUNTER CAN BE IN, played on a real rig (for tests/r6_safe_check and the picture tool
	tools/avatar/garb_scene): the game's own code (client/PlayerAnim, Locomotion, WeaponMoves,
	StringMoves) moves the joints, frame by frame.
		local Lib = require("./pose_lib")
		Lib.setup() -> shared, client       (the modules, loaded; Lib.world: the stand-ins they saw)
		Lib.acts(family) -> { { name, play }... }       every one a Hunter with that weapon has
		Lib.play(rig, act, each)            each(k, joints) every frame: joints[name] = C0 * Transform now
		Lib.frames(joints, rig) -> { [limb] = CFrame }  where the limbs are (the root at its place)
	Roblox's own R6 animations (walk, sit, climb, fall: R6Rig.ANIMS) can't be fetched here: `classic`
	acts are their widest frames, by hand. They only ever turn joints.
]]
local roblox = require("@lune/roblox")
local Loader = require("./loader")
local I = roblox.Instance
local CF = roblox.CFrame
local Lib = {}
Lib.DT = 1 / 30

Lib.now = 0
local function services()
	local player = { Character = nil :: any, CameraMinZoomDistance = 0.5, CameraMaxZoomDistance = 40 }
	local camera = { CFrame = CF.new(0, 5, 12), FieldOfView = 70, Focus = CF.new(0, 3, 0), ViewportSize = roblox.Vector2.new(1280, 720) }
	local quiet = { Connect = function() end }
	return {
		RunService = { Heartbeat = quiet, RenderStepped = quiet, PreSimulation = quiet, PreAnimation = quiet, BindToRenderStep = function() end, UnbindFromRenderStep = function() end },
		Workspace = { CurrentCamera = camera },
		Players = { LocalPlayer = player, GetPlayers = function() return {} end },
		UserInputService = { TouchEnabled = false, KeyboardEnabled = true, InputChanged = quiet },
		Debris = { AddItem = function() end },
		CollectionService = { GetTagged = function() return {} end },
	}
end
function Lib.setup(): (any, any)
	local list = services()
	Loader.globals = {
		Instance = I, NumberRange = roblox.NumberRange, NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint,
		ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint, Vector2 = roblox.Vector2, UDim = roblox.UDim, UDim2 = roblox.UDim2,
		Vector3 = roblox.Vector3, CFrame = CF, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font,
		workspace = { GetServerTimeNow = function() return Lib.now end },
		game = { GetService = function(_, name) return list[name] or {} end },
	}
	local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
	local client = Loader.preload(Loader.node("src/client", "Client", nil))
	-- (modules look their neighbours up in the game too: client/Ragdoll, client/Actors)
	local function get(_: any, name: string): any
		return if name == "LifeSim" then shared else nil
	end
	(list :: any).ReplicatedStorage = { FindFirstChild = get, WaitForChild = get }
	Lib.R6Rig = Loader.require(shared.Hunter.R6Rig)
	Lib.Anim = Loader.require(client.PlayerAnim)
	Lib.Strings = Loader.require(shared.Hunter.ComboStrings)
	Lib.Grips = Loader.require(shared.Hunter.WeaponGrips)
	Lib.Feel = Loader.require(shared.Hunter.WeaponFeel)
	Lib.Moves = Loader.require(client.WeaponMoves)
	Lib.Street = Loader.require(client.StreetMotion)
	Lib.Poses = Loader.require(client.NpcPoses)
	Lib.Anim.useStrings(Lib.Strings)
	-- (client/Actors, the people of the films)
	function Lib.actors(): any
		return Loader.require(client.Actors)
	end
	return shared, client
end

local JOINTS = { "RootJoint", "Neck", "Right Shoulder", "Left Shoulder", "Right Hip", "Left Hip" }
Lib.JOINTS = JOINTS
Lib.LIMB = { RootJoint = "Torso", Neck = "Head", ["Right Shoulder"] = "Right Arm", ["Left Shoulder"] = "Left Arm", ["Right Hip"] = "Right Leg", ["Left Hip"] = "Left Leg" }

-- ── what there is to play ──
-- (play(t, rig, run): run(seconds, each?) steps the body)
local MOVES = {
	{ "stand", function(t, rig, run) run(0.6) end },
	{ "walk", function(t, rig, run) t.sim.fwd = 8 run(1) end },
	{ "run", function(t, rig, run) t.sim.fwd = 16 run(1) end },
	{ "sprint", function(t, rig, run) t.sim.fwd = 26 run(1.2) end },
	{ "back", function(t, rig, run) t.sim.fwd = -12 run(0.8) end },
	{ "strafe", function(t, rig, run) t.sim.side = 14 run(0.8) end },
	{ "jump and fall", function(t, rig, run)
		t.sim.fwd, t.sim.grounded, t.sim.vy = 12, false, 50
		run(1, function() t.sim.vy -= 150 * Lib.DT end)
		t.sim.grounded, t.sim.vy = true, 0
		run(0.7)
	end },
	{ "guard", function(t, rig, run) rig:SetAttribute("Blocking", true) run(0.5) t.sim.fwd = 10 run(0.4) rig:SetAttribute("Blocking", nil) end },
	{ "dash", function(t, rig, run) t.sim.fwd = 16 run(0.3) Lib.Anim.dodge(rig, nil, "dash") run(0.6) end },
	{ "roll", function(t, rig, run) Lib.Anim.dodge(rig, nil, "roll") run(0.8) end },
	{ "side roll", function(t, rig, run) Lib.Anim.dodge(rig, roblox.Vector3.new(1, 0, 0), "roll") run(0.8) end },
	{ "slide", function(t, rig, run) t.sim.fwd = 24 run(0.2) Lib.Anim.dodge(rig, nil, "slide") run(0.9) end },
	{ "air dash", function(t, rig, run) t.sim.grounded = false Lib.Anim.dodge(rig, nil, "airdash") run(0.5) t.sim.grounded = true run(0.3) end },
	{ "hit", function(t, rig, run) Lib.Anim.recoil(rig, 1) run(0.5) end },
	{ "knockback", function(t, rig, run) Lib.Anim.knockback(rig, 1) run(0.8) end },
	{ "stun", function(t, rig, run) Lib.Anim.stun(rig, 0.8) run(1.1) end },
	{ "down", function(t, rig, run) Lib.Anim.knockdown(rig, 0.6) run(1.8) end },
	{ "victory", function(t, rig, run) Lib.Anim.victory(rig) run(1.9) end },
	{ "ride", function(t, rig, run) rig:SetAttribute("Mounted", "horse") t.sim.fwd = 22 run(1.2) rig:SetAttribute("Mounted", nil) end },
}
-- Roblox's own animations at their widest (degrees: the shoulder's, the hip's own Z)
local CLASSIC = {
	{ "classic walk", { ["Right Shoulder"] = 57, ["Left Shoulder"] = 57, ["Right Hip"] = -57, ["Left Hip"] = -57 } },
	{ "classic sit", { ["Right Shoulder"] = 90, ["Left Shoulder"] = -90, ["Right Hip"] = 90, ["Left Hip"] = -90 } },
	{ "classic fall", { ["Right Shoulder"] = 180, ["Left Shoulder"] = -180 } },
	{ "classic climb", { ["Right Shoulder"] = 160, ["Left Shoulder"] = -110, ["Right Hip"] = 40, ["Left Hip"] = 10 } },
	{ "waving", { ["Left Shoulder"] = -150 } }, -- (server/HunterLive/Npcs)
	{ "opening: a raised blade", { ["Right Shoulder"] = 150 } }, -- (over the head, before it comes down)
	{ "flying", { ["Right Shoulder"] = -39, ["Left Shoulder"] = 39, ["Right Hip"] = 30, ["Left Hip"] = -30 } }, -- (client/Slipstream)
}
function Lib.acts(family: string?): { any }
	local out = {}
	for _, m in MOVES do table.insert(out, { name = m[1], play = m[2] }) end
	for _, c in CLASSIC do table.insert(out, { name = c[1], classic = c[2] }) end
	if family then
		for step = 1, 4 do
			table.insert(out, { name = family .. " blow " .. step, play = function(t, rig, run) Lib.Anim.swing(rig, { combo = step }) run(0.9) end })
		end
		local paths = {}
		for path in Lib.Strings.of(family) do table.insert(paths, path) end
		table.sort(paths)
		for _, path in paths do
			table.insert(out, { name = family .. " " .. path, play = function(t, rig, run)
				if string.sub(path, 1, 1) == "^" then t.sim.grounded = false end
				Lib.Anim.swing(rig, { node = path, combo = 1 })
				run(1.3)
				t.sim.grounded = true
			end })
		end
		table.insert(out, { name = family .. " heavy", play = function(t, rig, run) Lib.Anim.swing(rig, { heavy = true, node = "H" }) run(1.4) end })
	end
	return out
end
-- the moves every weapon shares: the heavy attacks by name, the casts
function Lib.shared(): { any }
	local out = {}
	local ids = {}
	for id in Lib.Moves.SIGNATURES do table.insert(ids, id) end
	table.sort(ids)
	for _, id in ids do
		table.insert(out, { name = "heavy: " .. id, play = function(t, rig, run) Lib.Anim.swing(rig, { heavy = true, node = "H", move = id }) run(1.4) end })
	end
	for _, slot in { "Q", "E", "R", "T", "G" } do
		table.insert(out, { name = "cast " .. slot, play = function(t, rig, run) Lib.Anim.cast(rig, slot, 0.4) run(0.5) Lib.Anim.cast(rig, slot) run(0.9) end })
	end
	return out
end

local stays: { [any]: { [string]: any } } = {}
-- a rig's joints as built
function Lib.base(rig: any): { [string]: any }
	local b = stays[rig]
	if not b then
		b = {}
		for _, d in rig:GetDescendants() do
			if d:IsA("Motor6D") and table.find(JOINTS, d.Name) then b[d.Name] = d end
		end
		stays[rig] = b
	end
	return b
end
function Lib.play(rig: any, act: any, each: (number, { [string]: any }) -> ())
	local ms = Lib.base(rig)
	if act.classic then
		local out = {}
		for name, m in ms do out[name] = m.C0 * CF.Angles(0, 0, math.rad(act.classic[name] or 0)) end
		each(1, out)
		return
	end
	if not rig.Parent then
		Lib.folder = Lib.folder or I.new("Folder")
		rig.Parent = Lib.folder -- (one that's out of the world isn't moved)
	end
	local t = Lib.Anim.attach(rig)
	t.sim = { fwd = 0, side = 0, vy = 0, yaw = 0, grounded = true }
	local k = 0
	local function run(seconds: number, step: (() -> ())?)
		for _ = 1, math.floor(seconds / Lib.DT + 0.5) do
			if step then step() end
			Lib.Anim.step(Lib.DT)
			k += 1
			local out = {}
			for name, m in ms do out[name] = m.C0 end
			each(k, out)
		end
	end
	act.play(t, rig, run)
	Lib.Anim.release(rig)
	stays[rig] = nil
end
-- where each limb is, the root standing still
local ORDER = { "RootJoint", "Neck", "Right Shoulder", "Left Shoulder", "Right Hip", "Left Hip" }
function Lib.frames(joints: { [string]: any }, rig: any): { [string]: any }
	local ms = Lib.base(rig)
	local root = rig:FindFirstChild("HumanoidRootPart").CFrame
	local out: any = {}
	for _, name in ORDER do
		local parent = if name == "RootJoint" then root else out.Torso
		out[Lib.LIMB[name]] = parent * joints[name] * ms[name].C1:Inverse()
	end
	return out
end
return Lib
