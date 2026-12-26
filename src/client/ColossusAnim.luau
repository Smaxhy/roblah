--[[
	THE WORLD BOSSES, ANIMATED ON THE CLIENT (BitLeveling). Each world boss has a body of its own
	(Hunter/Colossi: a giant, a golem, a drake, a wyvern, a wyrm or a serpent); client/MonsterAnim
	hands any model with a Colossus attribute to this, and every frame its joints' Transform is
	set from what the server (server/HunterLive/WorldBoss) says it is doing:

	  Rising              it climbs out of the street: reaching, clawing, shaking itself free
	  (walking)           a heavy stride (the ground thumps at each step), a drake's trot, a
	                      wyvern's bird-like walk, a serpent's coils turning, a wyrm's waves
	  (standing)          it breathes, looks round, its tail and wings and fins sway
	  Charging = <move>   the telegraphed blow: a wind-up for MoveLen seconds (as long as the
	    + MoveLen         marks on the ground take), then the blow lands, in its own way for each
	                      move and each form (a stomp, a sweep, a slam, a throw, a burst, a breath)
	  Casting = "roar"    head back, jaw wide, arms or wings thrown out
	  Phase (going up)    it staggers, then rears up and roars, its glow flaring
	  (struck)            a flinch, and a growl now and then
	  Dying               it staggers, its legs give, it falls, and fades into ash
	  Sinking             it sinks back under the street, still reaching

	The sounds come from client/WorldSfx.boss in its own voice (WorldSfx.BOSS_OF: the boss's id):
	its steps, each wind-up and blow, roars, growls, the rise, the fall, the sink. A new phase's
	roar is the HUD's (client/HunterLive: bossPhase), so it isn't played twice.

	Nothing here touches the server: Transform (and the fade) is local. Past ~900 studs it is left still; past
	~320 it moves every other frame.
]]

local ColossusAnim = {}

local IDENT = CFrame.identity
local function rx(a: number): CFrame
	return CFrame.Angles(a, 0, 0)
end
local function ry(a: number): CFrame
	return CFrame.Angles(0, a, 0)
end
local function rz(a: number): CFrame
	return CFrame.Angles(0, 0, a)
end
local function mv(x: number, y: number, z: number): CFrame
	return CFrame.new(x, y, z)
end
local function ease(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
-- a rise to 1 over `a`, held, and a fall back to 0 over the last `b` of `len`
local function env(e: number, len: number, a: number, b: number): number
	if e <= 0 or e >= len then
		return 0
	end
	return math.min(ease(e / a), ease((len - e) / b))
end

-- how long each thing lasts (seconds)
ColossusAnim.ROAR = 1.6
ColossusAnim.PHASE = 2.4
ColossusAnim.DEATH = 3.9 -- (the server takes it away at 4)
ColossusAnim.STRIKE = 0.9 -- a blow: it lands, holds, and recovers
ColossusAnim.HURT = 0.35
-- a move's wind-up when the server doesn't say (server/HunterLive/WorldBoss.MOVES' `after`)
ColossusAnim.MOVE_LEN = { stomp = 1.3, sweep = 1.15, quake = 1.25, rockfall = 1.2, shockwave = 1.6, cataclysm = 1.5, adds = 1 }
-- each form's sound for a move (client/WorldSfx.BOSS_MOVES): a drake's sweep is its breath...
ColossusAnim.SOUND_MOVE = {
	drake = { sweep = "breath", stomp = "slam", cataclysm = "breath" },
	wyvern = { sweep = "breath", stomp = "dive", cataclysm = "breath" },
	serpent = { stomp = "bite", sweep = "coil", quake = "slam" },
	wyrm = { stomp = "bite", sweep = "coil", quake = "slam" },
}
-- how tall the root is drawn, in the body's own units (Hunter/Colossi: makeRoot)
local ROOT_H = { giant = 2, golem = 2, drake = 2.2, wyvern = 2.2, wyrm = 1.6, serpent = 2 }

-- ── the sounds: client/WorldSfx.boss (tests set ColossusAnim.sfx to listen) ──
ColossusAnim.sfx = nil :: ((string, any, any) -> any)?
local WorldSfx: any = nil
local function sound(r: any, event: string, opts: any?)
	local o = opts or {}
	o.voice = r.id
	o.rank = r.rank
	local f = ColossusAnim.sfx
	if not f then
		if WorldSfx == nil then
			local ok, mod = pcall(function()
				return require((script.Parent :: Instance):FindFirstChild("WorldSfx") :: any)
			end)
			WorldSfx = if ok and mod then mod else false
		end
		f = WorldSfx and WorldSfx.boss or nil
	end
	if f then
		pcall(f, event, r.root, o)
	end
end
local function moveSound(r: any, move: string): string
	local m = ColossusAnim.SOUND_MOVE[r.form]
	return (m and m[move]) or move
end

-- (the fall's ash and glow: client/CombatFx.dissolve)
local CFx: any = nil
local function cfx(): any
	if CFx == nil then
		local ok, mod = pcall(function()
			return require((script.Parent :: Instance):FindFirstChild("CombatFx") :: any)
		end)
		CFx = if ok and mod then mod else false
	end
	return CFx or nil
end

local WRIST: any = nil

-- (its root is fitted to the body it is drawn with now, Hunter/MonsterKit: how tall it was says the stud)
local function studOf(model: Model, root: BasePart, form: string): number
	local h = ROOT_H[form] or 2
	local id = model:GetAttribute("MonsterDesign")
	if type(id) == "string" then
		local ok, k = pcall(function()
			local d = (require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("MonsterKit")) :: any).design(id)
			return d.was / d.root.Y
		end)
		if ok then
			return root.Size.Y * k / h
		end
	end
	return root.Size.Y / h
end

function ColossusAnim.rig(model: Model): any?
	local root = model.PrimaryPart or model:FindFirstChild("HumanoidRootPart") :: BasePart?
	local id, form = model:GetAttribute("Colossus"), model:GetAttribute("ColossusForm")
	if not root or type(id) ~= "string" or type(form) ~= "string" then
		return nil
	end
	local joints = {}
	local parts = {}
	for _, d in model:GetDescendants() do
		if d:IsA("Motor6D") then
			joints[(string.gsub(d.Name, "Joint$", ""))] = d
		elseif d:IsA("BasePart") then
			table.insert(parts, d)
		end
	end
	local hum = model:FindFirstChildOfClass("Humanoid")
	local light = root:FindFirstChildOfClass("PointLight")
	return {
		model = model,
		root = root,
		hum = hum,
		joints = joints,
		parts = parts,
		id = id,
		form = form,
		rank = model:GetAttribute("Rank"),
		-- a stud length of the body's own units (it was scaled up on the server)
		U = math.max(0.5, studOf(model, root, form)),
		hip = if hum then hum.HipHeight else root.Size.Y,
		atk = "swing",
		light = light,
		glow = if light then light.Brightness else 1.4,
		seed = math.random() * 100,
		cycle = 0,
		speed = 0,
		moveT = -99,
		moveLen = 1,
		roarT = -99,
		phaseT = -99,
		hurtT = -99,
		growlT = -99,
		stepT = -99,
		stepIdx = 0,
	}
end

-- what the server says it is doing (read each frame: no connections to leak)
local function read(r: any, t: number)
	local m = r.model
	-- a new phase first (its roar comes with it, and the HUD has that sound)
	local ph = m:GetAttribute("Phase")
	if ph ~= r.phaseVal then
		if type(ph) == "number" and type(r.phaseVal) == "number" and ph > r.phaseVal then
			r.phaseT = t
		end
		r.phaseVal = ph
	end
	local rising = m:GetAttribute("Rising") == true
	if rising and not r.riseT then
		r.riseT = t
		sound(r, "rise")
	end
	r.rising = rising
	local charge = m:GetAttribute("Charging")
	if charge ~= r.chargeVal then
		r.chargeVal = charge
		if type(charge) == "string" and charge ~= "" then
			r.move = charge
			r.moveT = t
			local len = m:GetAttribute("MoveLen")
			r.moveLen = if type(len) == "number" and len > 0 then len else (ColossusAnim.MOVE_LEN[charge] or 1.2)
			r.struck = false
			sound(r, "windup", { move = moveSound(r, charge) })
		end
	end
	if r.move and not r.struck and t >= r.moveT + r.moveLen then
		r.struck = true
		if r.move ~= "adds" then
			sound(r, "strike", { move = moveSound(r, r.move) })
		end
	end
	local cast = m:GetAttribute("Casting")
	if cast ~= r.castVal then
		r.castVal = cast
		if cast == "roar" then
			r.roarT = t
			if not rising and t - r.phaseT > 1 then
				sound(r, "roar")
			end
		end
	end
	if m:GetAttribute("Sinking") == true and not r.sinkT then
		r.sinkT = t
		sound(r, "sink")
	end
	local hum = r.hum
	local hp = if hum then hum.Health else 1
	if (m:GetAttribute("Dying") == true or (hp <= 0 and not rising)) and not r.deathT then
		r.deathT = t
		sound(r, "death")
	end
	-- (struck: not when the server sets its Health anew, as it does when it has risen)
	local maxHp = if hum then hum.MaxHealth else 1
	if r.hp and hp < r.hp - 0.01 and hp > 0 and maxHp == r.maxHp then
		r.hurtT = t
		if t - r.growlT > 3.5 then
			r.growlT = t
			sound(r, "hurt")
		end
	end
	r.hp, r.maxHp = hp, maxHp
end

-- ── the poses ────────────────────────────────────────────────────────────────
-- P[name] = CFrame, multiplied as layers add to it
local function add(P: any, name: string, cf: CFrame)
	P[name] = (P[name] or IDENT) * cf
end

-- what's going on this frame, as amounts 0..1 the forms read
local function amounts(r: any, t: number): any
	local A: any = {}
	-- the move: its wind-up (W), and the blow landing (H), and how far through the blow (s)
	if r.move then
		local e = t - r.moveT
		if e < r.moveLen then
			A.W = ease(e / r.moveLen)
			A.H = 0
			A.e = e
		elseif e < r.moveLen + ColossusAnim.STRIKE then
			local s = (e - r.moveLen) / ColossusAnim.STRIKE
			A.W = 1 - ease(s / 0.18)
			A.H = if s < 0.14 then ease(s / 0.14) else 1 - ease((s - 0.14) / 0.86)
			A.s = s
		else
			r.move = nil
		end
		A.move = r.move
	end
	A.roar = env(t - r.roarT, ColossusAnim.ROAR, 0.35, 0.4)
	local pe = t - r.phaseT
	A.stagger = env(pe, 0.7, 0.12, 0.45)
	A.rear = env(pe - 0.5, ColossusAnim.PHASE - 0.5, 0.45, 0.5)
	A.hurt = env(t - r.hurtT, ColossusAnim.HURT, 0.06, 0.25)
	A.rise = if r.rising then 1 else 0
	A.sink = if r.sinkT then ease((t - r.sinkT) / 0.6) else 0
	A.shake = math.sin(t * 31 + r.seed) * 0.5 + math.sin(t * 47) * 0.5
	return A
end

-- the giants and golems: legs, arms, a torso and a head
local function biped(r: any, P: any, A: any, t: number, mvg: number)
	local golem = r.form == "golem"
	local U = r.U
	local c = r.cycle * math.pi * 2
	-- standing: breathing, looking round
	local br = math.sin(t * 1.1 + r.seed)
	add(P, "Torso", rx(br * 0.025))
	add(P, "Head", ry(math.sin(t * 0.31 + r.seed) * 0.35 * (1 - mvg * 0.6)) * rx(math.sin(t * 0.23) * 0.06))
	add(P, "ArmR", rz(0.04 + br * 0.03))
	add(P, "ArmL", rz(-0.04 - br * 0.03))
	add(P, "Jaw", rx(-0.04 - math.max(0, br) * 0.05))
	-- walking: a slow heavy stride
	if mvg > 0.01 then
		local sw = if golem then 0.34 else 0.42
		for _, side in { { "R", 0 }, { "L", math.pi } } do
			local ph = c + side[2]
			add(P, "Leg" .. side[1], rx(math.sin(ph) * sw * mvg))
			add(P, "Shin" .. side[1], rx(-math.max(0, math.cos(ph)) * 0.7 * mvg))
			add(P, "Arm" .. side[1], rx(-math.sin(ph) * (if golem then 0.2 else 0.32) * mvg))
			add(P, "Fore" .. side[1], rx(0.15 * mvg))
		end
		add(P, "Hips", mv(0, (math.abs(math.cos(c)) - 1) * 0.08 * U * mvg, 0) * rz(math.sin(c) * 0.05 * mvg) * ry(math.sin(c) * 0.06 * mvg))
		add(P, "Torso", rz(-math.sin(c) * (if golem then 0.07 else 0.04) * mvg) * rx(-0.06 * mvg))
	end
	-- climbing out of the street (and sinking back): reaching up, clawing, shaking
	local up = math.max(A.rise, A.sink)
	if up > 0 then
		local claw = math.sin(t * 3.2 + r.seed)
		add(P, "ArmR", rx((2.3 + claw * 0.35) * up) * rz(0.25 * up))
		add(P, "ArmL", rx((2.3 - claw * 0.35) * up) * rz(-0.25 * up))
		add(P, "ForeR", rx(0.4 * up))
		add(P, "ForeL", rx(0.4 * up))
		add(P, "Torso", rx(0.2 * up) * rz(A.shake * 0.03 * up))
		add(P, "Head", rx(0.45 * up))
		add(P, "Jaw", rx(-0.45 * up))
	end
	-- a roar (and the rear-up of a new phase, bigger)
	local ro = math.max(A.roar, A.rear * 1.25)
	if ro > 0 then
		add(P, "Torso", rx(0.22 * ro) * rz(A.shake * 0.02 * ro))
		add(P, "Head", rx(0.5 * ro))
		add(P, "Jaw", rx(-0.55 * ro))
		add(P, "ArmR", rz(0.75 * ro) * rx(0.5 * ro))
		add(P, "ArmL", rz(-0.75 * ro) * rx(0.5 * ro))
		add(P, "ForeR", rx(0.6 * ro))
		add(P, "ForeL", rx(0.6 * ro))
	end
	if A.rear > 0 then
		-- (a stamp as it rears)
		add(P, "LegR", rx(0.35 * A.rear))
		add(P, "ShinR", rx(-0.5 * A.rear))
	end
	-- staggered by a new phase, or flinching from a blow
	local st = A.stagger + A.hurt * 0.4
	if st > 0 then
		add(P, "Torso", rx(0.2 * st) * rz(0.05 * st))
		add(P, "Head", rx(0.25 * st) * ry(-0.2 * st))
		add(P, "ArmR", rz(0.35 * st))
		add(P, "ArmL", rz(-0.35 * st))
		add(P, "Hips", mv(0, 0, 0.15 * U * st))
	end
	-- the move
	local mvName, W, H = A.move, A.W or 0, A.H or 0
	if mvName == "stomp" then
		add(P, "LegR", rx(0.95 * W - 0.12 * H))
		add(P, "ShinR", rx(-1.05 * W))
		add(P, "Torso", rx(0.12 * W - 0.18 * H))
		add(P, "ArmR", rz(0.35 * W) * rx(0.4 * H))
		add(P, "ArmL", rz(-0.45 * W) * rx(0.4 * H))
		add(P, "Hips", mv(0, -0.25 * U * H, 0))
		add(P, "ShinL", rx(-0.35 * H))
		add(P, "Head", rx(-0.2 * H))
	elseif mvName == "sweep" then
		-- (the arm swung back, then across the cone in front)
		add(P, "Torso", ry(0.7 * W - 0.75 * H))
		add(P, "ArmR", rx(-0.7 * W + 1.3 * H) * rz(0.9 * W + 0.3 * H))
		add(P, "ForeR", rx(0.3 * W))
		add(P, "ArmL", rx(0.4 * W - 0.6 * H) * rz(-0.3))
		add(P, "LegL", rx(-0.2 * W))
		add(P, "Head", ry(-0.4 * W))
	elseif mvName == "quake" or mvName == "cataclysm" then
		local big = if mvName == "cataclysm" then 1.2 else 1
		add(P, "ArmR", rx((2.75 * W + 1.15 * H) * big) * rz(-0.15 * W))
		add(P, "ArmL", rx((2.75 * W + 1.15 * H) * big) * rz(0.15 * W))
		add(P, "ForeR", rx(0.3 * W))
		add(P, "ForeL", rx(0.3 * W))
		add(P, "Torso", rx(0.28 * W - 0.7 * H * big) * rz(A.shake * 0.03 * W))
		add(P, "Head", rx(0.35 * W - 0.25 * H))
		add(P, "Hips", mv(0, -0.35 * U * H * big, 0))
		add(P, "LegR", rx(0.45 * H))
		add(P, "LegL", rx(0.45 * H))
		add(P, "ShinR", rx(-0.8 * H))
		add(P, "ShinL", rx(-0.8 * H))
		add(P, "Jaw", rx(-0.4 * W - 0.3 * H))
		if mvName == "cataclysm" then
			add(P, "LegR", rx(0.6 * W))
			add(P, "ShinR", rx(-0.8 * W))
		end
	elseif mvName == "rockfall" then
		-- (it tears up the road and hurls it)
		local grab = math.min(1, W * 1.6)
		local lift = math.max(0, W * 1.6 - 0.6)
		add(P, "Torso", rx(-0.45 * grab + 0.45 * lift + 0.12 * H) * ry(-0.35 * H))
		add(P, "ArmR", rx(0.8 * grab + 1.9 * lift - 1.4 * H) * rz(0.25))
		add(P, "ForeR", rx(0.5 * lift))
		add(P, "ArmL", rx(0.6 * grab) * rz(-0.3))
		add(P, "LegR", rx(0.3 * grab))
		add(P, "LegL", rx(0.3 * grab))
		add(P, "ShinR", rx(-0.55 * grab))
		add(P, "ShinL", rx(-0.55 * grab))
		add(P, "Hips", mv(0, -0.2 * U * grab, 0))
	elseif mvName == "shockwave" then
		-- (it gathers itself low, then bursts outward)
		add(P, "Torso", rx(-0.45 * W + 0.3 * H))
		add(P, "ArmR", rx(0.9 * W) * rz(-0.5 * W + 1.3 * H))
		add(P, "ArmL", rx(0.9 * W) * rz(0.5 * W - 1.3 * H))
		add(P, "ForeR", rx(1.0 * W))
		add(P, "ForeL", rx(1.0 * W))
		add(P, "Hips", mv(0, -0.3 * U * W, 0))
		add(P, "LegR", rx(0.5 * W) * rz(0.15 * H))
		add(P, "LegL", rx(0.5 * W) * rz(-0.15 * H))
		add(P, "ShinR", rx(-0.9 * W))
		add(P, "ShinL", rx(-0.9 * W))
		add(P, "Head", rx(-0.3 * W + 0.5 * H))
		add(P, "Jaw", rx(-0.5 * H))
	elseif mvName == "adds" then
		local beck = math.sin(t * 6) * 0.3
		add(P, "ArmR", rz(0.6 * W) * rx((0.9 + beck) * W))
		add(P, "ArmL", rz(-0.6 * W) * rx((0.9 - beck) * W))
		add(P, "ForeR", rx(0.9 * W))
		add(P, "ForeL", rx(0.9 * W))
	end
	-- its mantle and its circling stones
	add(P, "Sway1", rx(0.05 + math.sin(t * 1.3 + r.seed) * 0.05 + mvg * 0.15 + 0.2 * (A.H or 0)))
	add(P, "Whirl1", ry(t * (0.5 + 2.5 * math.max(A.W or 0, ro))))
end

-- (it rears up about its hind hips, the hind legs kept standing)
local function rearUp(r: any, P: any, angle: number)
	if math.abs(angle) < 1e-4 then
		return
	end
	local pv = r.hindPivot
	add(P, "Body", CFrame.new(pv) * rx(angle) * CFrame.new(-pv))
	for _, n in r.hindLegs do
		add(P, n, rx(-angle))
	end
end

-- the drake and the wyverns: a neck, a head, wings, a tail, and four legs or two
local function winged(r: any, P: any, A: any, t: number, mvg: number)
	if not r.hindPivot then
		local hip = r.joints.LegR2 or r.joints.LegR
		local at = if hip then hip.C0.Position else Vector3.zero
		r.hindPivot = Vector3.new(0, at.Y, at.Z)
		r.hindLegs = if r.joints.LegR2 then { "LegR2", "LegL2" } else { "LegR", "LegL" }
	end
	local quad = r.form == "drake"
	local U = r.U
	local c = r.cycle * math.pi * 2
	local br = math.sin(t * 1.0 + r.seed)
	-- standing: wings half folded, breathing, the neck swaying, the tail curling
	local spread = math.max(A.roar, A.rear, A.rise * 0.6, A.sink)
	local fold = 1 - math.max(spread, A.W or 0, A.H or 0)
	add(P, "WingR", ry(-0.3 * fold) * rz(-0.08 * fold + br * 0.04))
	add(P, "WingL", ry(0.3 * fold) * rz(0.08 * fold - br * 0.04))
	add(P, "WingR2", ry(-0.55 * fold))
	add(P, "WingL2", ry(0.55 * fold))
	add(P, "Body", rx(br * 0.02))
	add(P, "Neck1", rx(math.sin(t * 0.5 + r.seed) * 0.06) * ry(math.sin(t * 0.27 + r.seed) * 0.2))
	add(P, "Head", ry(math.sin(t * 0.37) * 0.25) * rx(math.sin(t * 0.29) * 0.08))
	add(P, "Jaw", rx(-0.05 - math.max(0, br) * 0.06))
	for i = 1, 5 do
		add(P, "Tail" .. i, ry(math.sin(t * 0.9 - i * 0.6 + r.seed) * 0.12) * rx(0.03))
	end
	-- walking
	if mvg > 0.01 then
		if quad then
			for _, leg in { { "LegR1", 0 }, { "LegL2", 0 }, { "LegL1", math.pi }, { "LegR2", math.pi } } do
				add(P, leg[1], rx(math.sin(c + leg[2]) * 0.4 * mvg))
			end
			add(P, "Body", mv(0, (math.abs(math.cos(c)) - 1) * 0.06 * U * mvg, 0) * rz(math.sin(c) * 0.04 * mvg))
		else
			for _, side in { { "R", 0 }, { "L", math.pi } } do
				local ph = c + side[2]
				add(P, "Leg" .. side[1], rx(math.sin(ph) * 0.45 * mvg))
				add(P, "Shin" .. side[1], rx(-math.max(0, math.cos(ph)) * 0.6 * mvg))
			end
			add(P, "Body", mv(0, (math.abs(math.cos(c)) - 1) * 0.1 * U * mvg, 0) * rz(math.sin(c) * 0.06 * mvg))
			-- (a bird's walk: the neck pumps with each step, the wings balance it)
			add(P, "Neck1", rx(math.cos(c * 2) * 0.08 * mvg))
			add(P, "WingR", rz(0.2 * mvg + math.sin(c * 2) * 0.08 * mvg))
			add(P, "WingL", rz(-0.2 * mvg - math.sin(c * 2) * 0.08 * mvg))
		end
		add(P, "Neck1", rx(-0.1 * mvg))
		for i = 1, 5 do
			add(P, "Tail" .. i, ry(math.sin(c - i * 0.7) * 0.12 * mvg))
		end
	end
	-- climbing out (or sinking): wings beating up out of the street, neck up
	local up = math.max(A.rise, A.sink)
	if up > 0 then
		local beat = math.sin(t * 4.5 + r.seed)
		add(P, "WingR", rz((0.5 + beat * 0.45) * up))
		add(P, "WingL", rz(-(0.5 + beat * 0.45) * up))
		add(P, "WingR2", rz(beat * 0.3 * up))
		add(P, "WingL2", rz(-beat * 0.3 * up))
		add(P, "Neck1", rx(0.4 * up))
		add(P, "Head", rx(0.3 * up))
		add(P, "Jaw", rx(-0.4 * up))
	end
	-- a roar: neck up, jaw wide, wings thrown open
	local ro = math.max(A.roar, A.rear * 1.2)
	if ro > 0 then
		add(P, "Neck1", rx(0.35 * ro))
		add(P, "Neck2", rx(0.2 * ro))
		add(P, "Head", rx(0.35 * ro) * rz(A.shake * 0.04 * ro))
		add(P, "Jaw", rx(-0.75 * ro))
		add(P, "WingR", rz(0.55 * ro) * ry(0.15 * ro))
		add(P, "WingL", rz(-0.55 * ro) * ry(-0.15 * ro))
		add(P, "WingR2", rz(0.25 * ro))
		add(P, "WingL2", rz(-0.25 * ro))
		rearUp(r, P, 0.12 * A.roar)
	end
	if A.rear > 0 then
		-- (a new phase: it rears up high, forefeet or talons clawing the air)
		rearUp(r, P, (if quad then 0.5 else 0.32) * A.rear)
		if quad then
			add(P, "LegR1", rx(0.5 * A.rear))
			add(P, "LegL1", rx(0.2 * A.rear))
		end
	end
	local st = A.stagger + A.hurt * 0.4
	if st > 0 then
		add(P, "Body", rx(0.12 * st) * rz(0.06 * st))
		add(P, "Neck1", rx(0.25 * st) * ry(0.25 * st))
		add(P, "Head", rx(-0.2 * st))
		add(P, "WingR", rz(0.3 * st))
		add(P, "WingL", rz(-0.3 * st))
	end
	local mvName, W, H = A.move, A.W or 0, A.H or 0
	if mvName == "sweep" or mvName == "cataclysm" then
		-- (breath: the neck draws back and up, then the head drives forward, the jaw wide, and
		-- sweeps across the marked cone)
		local across = if A.s then math.sin((A.s - 0.1) * math.pi * 1.4) else 0
		add(P, "Neck1", rx(0.45 * W - 0.35 * H) * ry(-0.45 * W + across * 0.6 * H))
		add(P, "Neck2", rx(0.2 * W - 0.25 * H))
		if r.joints.Neck3 then
			add(P, "Neck3", rx(0.1 * W - 0.15 * H))
		end
		add(P, "Head", rx(0.25 * W - 0.35 * H))
		add(P, "Jaw", rx(-0.15 * W - 0.85 * H))
		add(P, "Body", rx(0.08 * W - 0.06 * H))
		if mvName == "cataclysm" then
			add(P, "WingR", rz(0.7 * W))
			add(P, "WingL", rz(-0.7 * W))
			rearUp(r, P, 0.3 * W)
		end
	elseif mvName == "stomp" then
		-- (a drake rears and crashes down on its forefeet; a wyvern leaps up on a wingbeat and
		-- drops on its prey)
		if quad then
			rearUp(r, P, 0.5 * W - 0.1 * H)
			add(P, "LegR1", rx(0.5 * W - 0.3 * H))
			add(P, "LegL1", rx(0.3 * W - 0.3 * H))
			add(P, "Neck1", rx(0.2 * W - 0.3 * H))
		else
			add(P, "Body", mv(0, 1.4 * U * W - 0.2 * U * H, 0) * rx(-0.1 * W - 0.25 * H))
			add(P, "WingR", rz((0.9 - 1.3 * H) * W + math.sin(t * 9) * 0.25 * W))
			add(P, "WingL", rz(-(0.9 - 1.3 * H) * W - math.sin(t * 9) * 0.25 * W))
			add(P, "LegR", rx(0.6 * W - 0.4 * H))
			add(P, "LegL", rx(0.6 * W - 0.4 * H))
			add(P, "ShinR", rx(-0.7 * W))
			add(P, "ShinL", rx(-0.7 * W))
		end
		add(P, "Jaw", rx(-0.5 * H))
	elseif mvName == "quake" then
		-- (the tail comes up behind it and crashes down)
		for i = 1, 5 do
			add(P, "Tail" .. i, rx(-0.22 * W + 0.2 * H) * ry(0.12 * W))
		end
		add(P, "Body", ry(0.25 * W - 0.35 * H) * rx(-0.08 * W))
		add(P, "Neck1", ry(-0.3 * W))
	elseif mvName == "rockfall" then
		-- (great wingbeats that throw down embers and rubble)
		local beat = math.sin(t * 7)
		add(P, "WingR", rz((0.8 + beat * 0.6) * W + 0.9 * H) * ry(0.2 * W))
		add(P, "WingL", rz(-(0.8 + beat * 0.6) * W - 0.9 * H) * ry(-0.2 * W))
		add(P, "WingR2", rz(beat * 0.4 * W))
		add(P, "WingL2", rz(-beat * 0.4 * W))
		rearUp(r, P, 0.15 * W)
		if not quad then
			add(P, "Body", mv(0, 0.25 * U * W, 0))
		end
		add(P, "Neck1", rx(0.2 * W))
	elseif mvName == "shockwave" then
		-- (it rears with its wings high, then slams them and itself down)
		rearUp(r, P, 0.45 * W - 0.15 * H)
		add(P, "Body", mv(0, -0.2 * U * H, 0))
		add(P, "WingR", rz(1.0 * W - 0.7 * H))
		add(P, "WingL", rz(-1.0 * W + 0.7 * H))
		add(P, "WingR2", rz(0.3 * W - 0.4 * H))
		add(P, "WingL2", rz(-0.3 * W + 0.4 * H))
		add(P, "Neck1", rx(0.3 * W - 0.4 * H))
		add(P, "Jaw", rx(-0.6 * H))
	elseif mvName == "adds" then
		add(P, "Neck1", rx(0.3 * W))
		add(P, "Jaw", rx(-0.6 * W))
		add(P, "WingR", rz(0.4 * W))
		add(P, "WingL", rz(-0.4 * W))
	end
end

-- the way each of a modelled maw's petals opens: about the line across its root, off the middle
local function petals(r: any): { any }
	local mid, n = Vector3.zero, 0
	for i = 1, 4 do
		local j = r.joints["Petal" .. i]
		if j then
			mid += j.C0.Position
			n += 1
		end
	end
	local out = {}
	if n > 0 and mid.Magnitude > 0.01 then
		mid /= n
		for i = 1, 4 do
			local j = r.joints["Petal" .. i]
			local axis = if j then mid.Unit:Cross(j.C0.Position - mid) else Vector3.zero
			out[i] = if axis.Magnitude > 0.01 then axis.Unit else nil
		end
	end
	return out
end

-- the wyrm (a tower of rings out of the road, a four-petal maw) and the serpent (coils, a long
-- neck, a head with fins)
local function coiled(r: any, P: any, A: any, t: number, mvg: number)
	local wyrm = r.form == "wyrm"
	local U = r.U
	local n = if wyrm then 7 else 6
	local c = r.cycle * math.pi * 2
	-- standing: a slow sway down the body, swaying more as it moves
	local amp = 0.035 + 0.05 * mvg
	for i = 1, n do
		add(P, "Seg" .. i, rz(math.sin(t * 0.8 - i * 0.55 + r.seed + c) * amp) * rx(math.sin(t * 0.6 - i * 0.4 + r.seed) * amp * 0.6))
	end
	add(P, "Head", ry(math.sin(t * 0.33 + r.seed) * 0.25) * rx(math.sin(t * 0.5) * 0.05))
	local petal = 0.1 + math.sin(t * 1.4 + r.seed) * 0.08
	local fins = 0.1 + math.sin(t * 1.9 + r.seed) * 0.12
	-- climbing out / sinking: it writhes, mouth to the sky
	local up = math.max(A.rise, A.sink)
	if up > 0 then
		for i = 1, n do
			add(P, "Seg" .. i, rz(math.sin(t * 2.6 - i * 0.8) * 0.09 * up) * rx(0.035 * up))
		end
		add(P, "Head", rx(0.4 * up))
		petal += 0.5 * up
		fins += 0.5 * up
		add(P, "Jaw", rx(-0.5 * up))
	end
	-- a roar: it rears tall, head back, maw or jaw wide
	local ro = math.max(A.roar, A.rear * 1.2)
	if ro > 0 then
		for i = 1, n do
			add(P, "Seg" .. i, rx((if wyrm then 0.05 else 0.09) * ro) * rz(A.shake * 0.01 * ro))
		end
		add(P, "Head", rx(0.5 * ro))
		add(P, "Jaw", rx(-0.8 * ro))
		petal += 0.9 * ro
		fins += 0.7 * ro
	end
	local st = A.stagger + A.hurt * 0.4
	if st > 0 then
		for i = 1, n do
			add(P, "Seg" .. i, rx(0.04 * st) * rz(0.04 * st))
		end
		add(P, "Head", rx(-0.3 * st) * ry(0.3 * st))
	end
	local mvName, W, H = A.move, A.W or 0, A.H or 0
	local spin = 0.12 + 0.4 * mvg
	if mvName == "stomp" then
		-- (it draws back, then strikes down at its prey)
		for i = 1, n do
			add(P, "Seg" .. i, rx((0.06 * W - 0.13 * H) * (i / n + 0.4)))
		end
		add(P, "Head", rx(0.35 * W - 0.5 * H))
		add(P, "Jaw", rx(-0.25 * W - 0.75 * H))
		petal += 0.4 * W + 0.9 * H
	elseif mvName == "sweep" then
		-- (its body swings out to one side, head turned right back over it and its mouth opening, so the
		-- side it comes from is plain; then across to the other)
		for i = 1, n do
			add(P, "Seg" .. i, rz((0.15 * W - 0.16 * H) * (i / n + 0.3)) * rx(0.03 * W))
		end
		add(P, "Head", ry(-0.95 * W + 0.5 * H) * rx(0.3 * W))
		add(P, "Jaw", rx(-0.45 * W))
		petal += 0.6 * W
		fins += 0.6 * W
		spin += 2.5 * math.max(W, H)
	elseif mvName == "quake" or mvName == "cataclysm" then
		-- (it rears to its full height, then slams itself across the street)
		local big = if mvName == "cataclysm" then 1.25 else 1
		for i = 1, n do
			add(P, "Seg" .. i, rx(((if wyrm then 0.045 else 0.085) * W - 0.17 * H * big) * (0.5 + i / n)) * rz(A.shake * 0.015 * W))
		end
		add(P, "Head", rx(0.45 * W - 0.3 * H))
		add(P, "Jaw", rx(-0.4 * W))
		petal += 0.8 * W
		fins += 0.8 * W
		if wyrm then
			add(P, "Seg1", mv(0, -0.6 * U * H, 0))
		end
	elseif mvName == "rockfall" then
		-- (it spits up rubble and river stones: three heaves of the head)
		local heave = math.abs(math.sin((A.e or A.s or 0) * 7))
		add(P, "Head", rx((0.5 * heave - 0.1) * W + 0.25 * H))
		add(P, "Jaw", rx(-0.7 * heave * W - 0.6 * H))
		for i = math.max(1, n - 2), n do
			add(P, "Seg" .. i, rx(0.06 * heave * W))
		end
		petal += 1.0 * heave * W + 0.8 * H
	elseif mvName == "shockwave" then
		-- (it sinks low, coiled tight, then bursts up tall)
		for i = 1, n do
			add(P, "Seg" .. i, rx((-0.08 * W + 0.07 * H) * (i / n + 0.5)) * rz(math.sin(i * 1.3) * 0.1 * W))
		end
		if wyrm then
			add(P, "Seg1", mv(0, -1.4 * U * W + 0.5 * U * H, 0))
		end
		add(P, "Head", rx(-0.5 * W + 0.6 * H))
		petal += 1.0 * H
		fins += 0.9 * H
		spin += 1.5 * W
	elseif mvName == "adds" then
		add(P, "Head", rx(0.4 * W))
		add(P, "Jaw", rx(-0.6 * W))
		petal += 0.8 * W
		fins += 0.6 * W
	end
	-- the maw's petals (open = bent outward), the fins on its head, the coils (turning under it:
	-- faster as it moves, fastest as it sweeps)
	-- (a modelled body's joints are not turned in their sockets: its petals open away from the maw's
	-- middle, its fins swing forward; and it is drawn half open)
	local own = r.own
	if own == nil then
		own = if r.model:GetAttribute("MonsterDesign") then petals(r) else false
		r.own = own
	end
	for i = 1, 4 do
		local open = math.clamp(petal, 0, 1.3)
		if own then
			add(P, "Petal" .. i, if own[i] then CFrame.fromAxisAngle(own[i], open * 0.55 - 0.25) else CFrame.identity)
		else
			add(P, "Petal" .. i, rx(open * 0.9))
		end
	end
	local spread = math.clamp(fins, 0, 1.2) * 0.5
	add(P, "Pulse1", if own then ry(spread * 1.4) else rz(-spread))
	add(P, "Pulse2", if own then ry(-spread * 1.4) else rz(spread))
	r.coilAngle = (r.coilAngle or 0) + (r.dt or 0) * spin
	add(P, "Coil", ry(r.coilAngle))
end

local FORM = { giant = biped, golem = biped, drake = winged, wyvern = winged, wyrm = coiled, serpent = coiled }

-- the fall (on top of the pose): it staggers, its legs give, it goes down, and fades
local function fall(r: any, P: any, e: number)
	local U = r.U
	local f = r.form
	local reel = env(e, 1.1, 0.2, 0.55)
	local give = ease((e - 0.7) / 1.1)
	local down = ease((e - 1.5) / 1.2)
	local ground = -(r.hip + r.root.Size.Y / 2) -- (the street, in the root's space)
	if f == "giant" or f == "golem" then
		add(P, "Torso", rx(0.3 * reel) * rz(0.08 * reel))
		add(P, "Head", rx(0.5 * reel))
		add(P, "Jaw", rx(-0.6 * reel - 0.3 * down))
		add(P, "ArmR", rz(0.6 * reel + 0.5 * down) * rx(0.4 * reel))
		add(P, "ArmL", rz(-0.6 * reel - 0.5 * down) * rx(0.4 * reel))
		-- (on its knees, then over on its face, from the street up)
		add(P, "LegR", rx(0.6 * give))
		add(P, "LegL", rx(0.5 * give))
		add(P, "ShinR", rx(-1.2 * give))
		add(P, "ShinL", rx(-1.1 * give))
		local pivot = Vector3.new(0, ground, -0.4 * U)
		local drop = mv(0, -0.5 * r.hip * give, 0)
		add(P, "Hips", drop * CFrame.new(pivot) * rx(-1.25 * down) * CFrame.new(-pivot))
		add(P, "Torso", rx(-0.35 * down))
	elseif f == "drake" or f == "wyvern" then
		add(P, "Neck1", rx(0.4 * reel - 0.6 * down))
		add(P, "Neck2", rx(-0.3 * down))
		add(P, "Head", rx(0.3 * reel - 0.3 * down))
		add(P, "Jaw", rx(-0.6 * reel - 0.2 * down))
		add(P, "WingR", rz(0.5 * reel - 0.9 * down))
		add(P, "WingL", rz(-0.5 * reel + 0.9 * down))
		for i = 1, 5 do
			add(P, "Tail" .. i, rx(0.08 * down))
		end
		local pivot = Vector3.new(0, ground, 0)
		add(P, "Body", mv(0, -0.4 * r.hip * give, 0) * CFrame.new(pivot) * rz(1.2 * down) * CFrame.new(-pivot))
	else
		local n = if f == "wyrm" then 7 else 6
		for i = 1, n do
			add(P, "Seg" .. i, rz(0.05 * reel * math.sin(i)) * rx(-0.12 * down * (i / n + 0.3)))
		end
		add(P, "Head", rx(0.5 * reel - 0.4 * down))
		add(P, "Jaw", rx(-0.6 * reel))
		add(P, "Seg1", mv(0, -1.2 * U * give, 0))
	end
end

function ColossusAnim.step(r: any, dt: number, t: number)
	read(r, t)
	r.dt = dt
	-- how fast it walks (from how far the root moved since last frame)
	local p0 = r.root.CFrame.Position
	local last = r.lastPos or p0
	r.lastPos = p0
	local inst = if dt > 0 then Vector3.new(p0.X - last.X, 0, p0.Z - last.Z).Magnitude / dt else 0
	if inst>85 then inst=0 end
    if r.forceSpeed then
		inst = r.forceSpeed
	end
	r.speed += (math.min(inst, 60) - r.speed) * (1-math.exp(-dt*9))
	local dying = r.deathT ~= nil
	local mvg = if dying or r.rising then 0 else math.clamp(r.speed / 6, 0, 1)
	r.cycle += math.min(dt,.1)*math.clamp(r.speed/(if r.form=="drake" then 12 else 16),0,1.65)
	-- the ground thumps at each step (once a stride's swing ends)
	if mvg > 0.3 then
		local f = r.form
		local idx
		if f == "wyrm" or f == "serpent" then
			idx = math.floor(t / 1.6)
		else
			idx = math.floor(r.cycle * (if f == "drake" then 4 else 2) + 0.25)
		end
		if idx ~= r.stepIdx then
			r.stepIdx = idx
			if t - r.stepT > 0.3 then
				r.stepT = t
				sound(r, "step", { volume = 0.6 + 0.4 * mvg })
			end
		end
	end
	local A = amounts(r, t)
	local P: any = {}
	local fn = FORM[r.form]
	if fn then
		fn(r, P, A, t, mvg)
	end
	if not dying then require(script.Parent.BossDance).motion(r.model,P,add,workspace:GetServerTimeNow()) end
    local turn=r.model:GetAttribute("ScoreTurn")
    if turn and not dying then
        local f=r.model:GetAttribute("ScoreForm") or 1
        local k=math.clamp((workspace:GetServerTimeNow()-(r.model:GetAttribute("Overture") or 0))/3.2,0,1)
        local reach=math.sin(k*math.pi)+(A.W or 0)*.65-(A.H or 0)*.7
        add(P,"Torso",ry(turn*reach*.5))
        add(P,"Head",rx(reach*f*.037)*ry(-turn*.32*reach))
        add(P,"ArmR",rz(reach*turn*.58))
        add(P,"Jaw",rx(.24*reach))
    end
    if dying then
        local e = t - r.deathT
		fall(r, P, e)
		-- (it comes apart into ash in its own glow, and fades)
		if e >= 2.4 and not r.dissolved then
			r.dissolved = true
			local F = cfx()
			if F then
				pcall(F.dissolve, r.model, if r.light then r.light.Color else nil)
			end
		end
		local fade = math.clamp((e - 2.4) / 1.4, 0, 1)
		if fade > 0 and fade ~= r.fade then
			r.fade = fade
			for _, p in r.parts do
				pcall(function()
					p.LocalTransparencyModifier = fade
				end)
			end
		end
	end
	-- (what it holds points at whoever is struck: client/MonsterMoves' wrist)
	if (r.joints.HandR or r.joints.HandL) and not dying and (A.move == "sweep" or A.move == "quake" or A.move == "cataclysm") then
		if WRIST == nil then
			local ok, mod = pcall(function()
				return require((script.Parent :: Instance):FindFirstChild("MonsterMoves") :: any)
			end)
			WRIST = if ok and mod then mod.wrist else false
		end
		if WRIST then
			WRIST(r, P, math.clamp(A.W or 0, 0, 1), A.H or 0)
		end
	end
	for name, m in r.joints do
		m.Transform = P[name] or IDENT
	end
	-- its glow: brighter as a blow winds up, a flare at a new phase, out as it dies
	if r.light then
		local k = 1 + 1.6 * (A.W or 0) + 0.8 * (A.H or 0) + 0.8 * A.roar + 2.5 * A.rear
		if dying then
			k *= 1 - math.clamp((t - r.deathT) / 3, 0, 1)
		end
		pcall(function()
			r.light.Brightness = r.glow * k
		end)
	end
	r.amounts = A
end

-- ── live: client/MonsterAnim.start's loop hands each colossus here ──
local tracked: { [Model]: any } = setmetatable({}, { __mode = "k" }) :: any
ColossusAnim.tracked = tracked
local FAR, NEAR = 900, 320
local retry=setmetatable({},{__mode="k"})
function ColossusAnim.drive(model: Model, dt: number, t: number, eye: Vector3)
	local r = tracked[model]
	if r and (not r.root.Parent or (model.PrimaryPart and model.PrimaryPart~=r.root)) then
        r=nil tracked[model]=nil retry[model]=nil
    end
    if not r then
        if (retry[model] or 0)>t then return end
        r=ColossusAnim.rig(model)
        if not r or not next(r.joints) then retry[model]=t+.25 return end
        tracked[model]=r retry[model]=nil
    end
	local dist = (r.root.CFrame.Position - eye).Magnitude
	if dist < NEAR or r.deathT then
		ColossusAnim.step(r, dt + (r.skipped or 0), t)
		r.skipped = 0
	elseif dist < FAR then
		-- Each boss accrues its own time, independent of traversal order.
		r.skipped = (r.skipped or 0) + dt
		if r.skipped>=1/30-.0001 then
			ColossusAnim.step(r, r.skipped, t)
			r.skipped = 0
		end
	end
end

-- ── offline (contact sheets, tests): a model held in one moment ──
-- state: idle, walk, rise, roar, phase, death, sink, windup[:move], strike[:move]
-- `apply` carries the joints to the parts (client/MonsterAnim.applyOffline)
function ColossusAnim.pose(model: Model, state: string, apply: ((Model, any) -> ())?): any?
	local r = ColossusAnim.rig(model)
	if not r then
		return nil
	end
	local what, move = string.match(state, "^(%a+):?(%a*)$")
	what = what or "idle"
	if not move or move == "" then
		move = if what == "windup" or what == "strike" then "quake" else nil
	end
	local t = 100
	local dt = 1 / 30
	model:SetAttribute("Phase", 1)
	ColossusAnim.step(r, dt, t)
	local hold = 1.0
	if what == "walk" then
		r.forceSpeed = 9
		hold = 1.37
	elseif what == "rise" then
		model:SetAttribute("Rising", true)
	elseif what == "roar" then
		model:SetAttribute("Casting", "roar")
		hold = 0.7
	elseif what == "phase" then
		model:SetAttribute("Phase", 2)
		model:SetAttribute("Casting", "roar")
		hold = 1.4
	elseif what == "death" then
		model:SetAttribute("Dying", true)
		hold = 2.5
	elseif what == "sink" then
		model:SetAttribute("Sinking", true)
		hold = 1.0
	elseif what == "windup" or what == "strike" then
		model:SetAttribute("Charging", move)
		local len = ColossusAnim.MOVE_LEN[move] or 1.2
		hold = if what == "windup" then len * 0.97 else len + 0.12
	end
	local e = 0
	while e < hold do
		e += dt
		ColossusAnim.step(r, dt, t + e)
	end
	if apply then
		apply(model, r)
	end
	return r
end

return ColossusAnim
