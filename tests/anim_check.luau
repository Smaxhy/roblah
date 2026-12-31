--[[
	HOW THE HUNTERS MOVE, IN CODE (client/Locomotion, client/PlayerAnim, client/Dash,
	client/MoveFx, client/PlayerCamera), on @lune/roblox instances:
		lune run tests/anim_check
	  1. every state (idle, walk, run, sprint, jump, fall, land, roll, dash, airdash, slide, hit,
	     knockback, down, getup, stun) is reached, has a pose of its own and ends back at rest
	  2. blending never snaps: a body driven through every state, 60 frames a second, never has a
	     joint jump in one frame (a turn far bigger than the frames either side of it)
	  3. the walk is the body's own: the legs stride and the arms swing with no Animator at all,
	     the faster the wider; backwards and sideways too; the body banks into a turn and tips
	     into a start
	  4. the upper / lower split: in a fight's stance the arms hold the weapon while the legs run;
	     a blow struck at a run doesn't stop the legs
	  5. the dash: a charge is spent, the kind follows what you were doing (dash, roll, slide at a
	     sprint, air dash from Hunter Level 10), there's a gap between two, and the cooldown
	     counts down until the charge is back
	  6. the hooks the art pass fills (client/MoveFx) fire once each: afterimage, speed lines, the
	     air dash's ring, a slide's dust, a landing's dust
	  7. the camera: wider at a sprint and back again (and never left changed), a moment behind a
	     start (never more than its limit), a landing shakes; each can be turned off
	  8. cheap: 16 Hunters, every frame
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Loader = require("./loader")
local I = roblox.Instance
local V3, CF = roblox.Vector3, roblox.CFrame

local fails = 0
local function check(ok: any, what: string, detail: any?)
	if ok then
		print("  ok    " .. what)
	else
		fails += 1
		print("  FAIL  " .. what .. (if detail ~= nil then ": " .. tostring(detail) else ""))
	end
end
local function section(name: string)
	print("\n" .. name)
end

local camera = { CFrame = CF.new(0, 5, 12), FieldOfView = 70, CameraType = roblox.Enum.CameraType.Custom, Focus = CF.new(0, 3, 0), ViewportSize = roblox.Vector2.new(1280, 720) }
local player = { Character = nil :: any, CameraMinZoomDistance = 0.5, CameraMaxZoomDistance = 40, DevEnableMouseLock = true }
local uis = { TouchEnabled = false, KeyboardEnabled = true, MouseBehavior = roblox.Enum.MouseBehavior.Default, InputChanged = { Connect = function() end }, GetFocusedTextBox = function()
	return nil
end }
local services = {
	RunService = { Heartbeat = { Connect = function() end }, RenderStepped = { Connect = function() end }, BindToRenderStep = function() end, UnbindFromRenderStep = function() end },
	Workspace = { CurrentCamera = camera },
	Players = { LocalPlayer = player, GetPlayers = function()
		return {}
	end },
	UserInputService = uis,
	Debris = { AddItem = function() end },
	CollectionService = { GetTagged = function()
		return {}
	end },
}
Loader.globals = {
	Instance = I, NumberRange = roblox.NumberRange, NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, ColorSequence = roblox.ColorSequence, Vector2 = roblox.Vector2, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector3 = V3,
	CFrame = CF, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font,
	game = { GetService = function(_, name)
		return services[name] or error("no service " .. name)
	end },
}
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local client = Loader.preload(Loader.node("src/client", "Client", nil))
local R6Rig = Loader.require(shared.Hunter.R6Rig)
local PlayerAnim = Loader.require(client.PlayerAnim)
PlayerAnim.useStrings(Loader.require(shared.Hunter.ComboStrings))
local Locomotion = Loader.require(client.Locomotion)
local Dash = Loader.require(client.Dash)
local MoveFx = Loader.require(client.MoveFx)
local PlayerCamera = Loader.require(client.PlayerCamera)
local ShiftLock = Loader.require(client.ShiftLock)

local DT = 1 / 60
-- how far a pose is from standing still (degrees and studs, summed)
local function size(body: any, arms: any): number
	local n = 0
	for _, list in body do
		for _, v in list do
			n += math.abs(v)
		end
	end
	for _, list in arms do
		for _, v in list do
			n += math.abs(v)
		end
	end
	return n
end

-- ── 1. every state ──
section("every state has a pose and a way back")
do
	local L = Locomotion.new(0)
	local clock = 0
	local seen: { [string]: number } = {}
	local s = { fwd = 0, side = 0, vy = 0, yaw = 0, grounded = true }
	local function run(seconds: number, each: ((number) -> ())?)
		for _ = 1, math.floor(seconds / DT) do
			clock += DT
			if each then
				each(clock)
			end
			Locomotion.step(L, s, DT, clock)
			local body, arms = Locomotion.pose(L, clock)
			local st = Locomotion.stateOf(L, clock)
			seen[st] = math.max(seen[st] or 0, size(body, arms))
		end
	end
	run(1)
	s.fwd = 7
	run(1)
	s.fwd = 16
	run(1)
	s.fwd = 24
	run(1)
	-- a jump: up, over, down, the ground
	s.grounded, s.vy = false, 50
	run(0.25, function()
		s.vy -= 196 * DT
	end)
	run(0.35, function()
		s.vy -= 196 * DT
	end)
	s.grounded, s.vy = true, 0
	run(0.5)
	s.fwd = 0
	run(0.6)
	for _, kind in { "roll", "dash", "slide" } do
		Locomotion.dash(L, clock, kind, 1, 0)
		run(0.8)
	end
	s.grounded = false
	Locomotion.dash(L, clock, "airdash", 1, 0)
	run(0.5)
	s.grounded = true
	run(0.6)
	Locomotion.hit(L, clock, 1, 1, 0)
	run(0.5)
	Locomotion.knockback(L, clock, 1)
	run(0.8)
	Locomotion.stun(L, clock, 0.9)
	run(1.2)
	Locomotion.knockdown(L, clock, 0.8)
	run(2.2)
	for _, name in Locomotion.STATES do
		check(seen[name] ~= nil, "reached: " .. name)
		if name ~= "idle" then
			check((seen[name] or 0) > 20, "  it has a pose of its own (" .. string.format("%.0f", seen[name] or 0) .. ")")
		end
	end
	run(1.5)
	local body, arms = Locomotion.pose(L, clock)
	check(Locomotion.stateOf(L, clock) == "idle" and size(body, arms) < 25, "and after it all the body is back at rest, breathing", string.format("%.1f", size(body, arms)))
	check(#L.moves == 0, "nothing is left running", #L.moves)
end

-- ── a rig, driven ──
local world = I.new("Folder")
local rig = R6Rig.build({ weapon = "hunter_sword" }, { name = "Hunter" })
rig.Parent = world
local t = PlayerAnim.attach(rig)
check(t ~= nil and PlayerAnim.PROCEDURAL == true, "a Hunter is tracked, and moved in code")
t.sim = { fwd = 0, side = 0, vy = 0, yaw = 0, grounded = true }
local JOINTS = { "RootJoint", "Neck", "Right Shoulder", "Left Shoulder", "Right Hip", "Left Hip" }
local function frame(): ({ [string]: any }, any)
	PlayerAnim.step(DT)
	return nil :: any, t.pose
end
-- (poseOf moves the weights too, so drive it through step alone and read the joints)
local function jointsNow(): { [string]: any }
	local out = {}
	for _, name in JOINTS do
		local m = t.motors[name]
		out[name] = t.base[name]:Inverse() * m.C0
	end
	return out
end
local function turnBetween(a: any, b: any): number
	local d = a:Inverse() * b
	local _, ang = d:ToAxisAngle()
	return math.deg(math.abs(ang)) + (a.Position - b.Position).Magnitude * 40
end

section("blending never snaps")
do
	local prev = nil
	local deltas: { [string]: { number } } = {}
	for _, name in JOINTS do
		deltas[name] = {}
	end
	local labels = {}
	local label = "start"
	local function run(seconds: number, each: (() -> ())?)
		for _ = 1, math.floor(seconds / DT) do
			if each then
				each()
			end
			PlayerAnim.step(DT)
			local now = jointsNow()
			if prev then
				for _, name in JOINTS do
					local dd = turnBetween(prev[name], now[name])
					table.insert(deltas[name], dd)
					if process.env.ANIM_DEBUG and (dd > 50 or (dd > 8 and (name == "Left Hip" or name == "Right Hip") and (deltas[name][#deltas[name] - 1] or 0) < 1.5)) then
						print(string.format("        ll=(%.1f %.1f) rl=(%.1f %.1f) move=%.2f sim.fwd=%.1f side=%.1f g=%s dirF=%.2f phase=%.2f speed=%.2f", t.pose.ll[1], t.pose.ll[2], t.pose.rl[1], t.pose.rl[2], t.loco.move, t.sim.fwd, t.sim.side, tostring(t.sim.grounded), t.loco.dirF, t.loco.phase, t.loco.speed))
						local mv = {}
						for _, m in t.loco.moves do
							table.insert(mv, string.format("%s/%s e=%.2f cut=%s", m.slot, tostring(m.kind), (PlayerAnim.clock() - m.at) / m.dur, tostring(m.cut ~= nil)))
						end
						print(string.format("        >> %s %.1f ra=(%.0f %.0f %.0f) over=%.2f upper=%.2f air=%.2f stance=%.2f | %s", name, dd, t.pose.ra[1], t.pose.ra[2], t.pose.ra[3], t.loco.over, t.w.upper, t.loco.air, t.w.stance, table.concat(mv, "; ")))
					end
				end
				table.insert(labels, label)
			end
			prev = now
		end
	end
	local sim = t.sim
	local rng = 12345
	local function rand(): number
		rng = (rng * 1103515245 + 12345) % 2147483648
		return rng / 2147483648
	end
	label = "idle" run(0.6)
	label = "walk" sim.fwd = 8 run(0.6)
	label = "run" sim.fwd = 16 run(0.6)
	label = "sprint" sim.fwd = 24 run(0.8)
	label = "stop" sim.fwd = 0 run(0.5)
	label = "strafe" sim.side = 14 run(0.5)
	label = "back" sim.side, sim.fwd = 0, -12 run(0.5)
	label = "turning" sim.fwd = 18 run(0.6, function()
		sim.yaw += 5 * DT
	end)
	label = "jump" sim.grounded, sim.vy = false, 50 run(0.5, function()
		sim.vy -= 196 * DT
	end)
	label = "land" sim.grounded, sim.vy = true, 0 run(0.5)
	label = "long fall" sim.grounded, sim.vy = false, 0 run(0.6, function()
		sim.vy -= 196 * DT
	end)
	label = "hard landing (a roll)" sim.grounded, sim.vy = true, 0 run(0.8)
	label = "stance" t.combatUntil = PlayerAnim.clock() + 3 run(0.6)
	label = "guard" rig:SetAttribute("Blocking", true) run(0.4)
	label = "guard down" rig:SetAttribute("Blocking", nil) run(0.4)
	sim.fwd = 16
	for _, kind in { "dash", "roll", "slide" } do
		label = kind
		PlayerAnim.dodge(rig, nil, kind)
		run(0.8)
	end
	label = "airdash" sim.grounded = false PlayerAnim.dodge(rig, nil, "airdash") run(0.4)
	sim.grounded = true run(0.4)
	label = "hit" PlayerAnim.recoil(rig, 1) run(0.5)
	label = "knockback" PlayerAnim.knockback(rig, 1) run(0.8)
	label = "stun" PlayerAnim.stun(rig, 0.9) run(1.1)
	label = "knockdown" PlayerAnim.knockdown(rig, 0.6) run(1.8)
	label = "out of the fight" t.combatUntil = 0 run(0.8)
	-- (and anything at any time)
	label = "at random"
	for _ = 1, 60 do
		local r = rand()
		if r < 0.25 then
			sim.fwd, sim.side = rand() * 26, (rand() - 0.5) * 16
		elseif r < 0.35 then
			sim.grounded = not sim.grounded
			sim.vy = if sim.grounded then 0 else (rand() - 0.6) * 90
		elseif r < 0.5 then
			-- (the game's own rule: no dash with a guard up)
			if not rig:GetAttribute("Blocking") then
				PlayerAnim.dodge(rig, nil, ({ "dash", "roll", "slide", "airdash" })[math.floor(rand() * 4) + 1])
			end
		elseif r < 0.6 then
			PlayerAnim.recoil(rig, 1)
		elseif r < 0.66 then
			PlayerAnim.knockback(rig, 1)
		elseif r < 0.7 then
			PlayerAnim.knockdown(rig, 0.3)
		elseif r < 0.8 then
			t.combatUntil = if rand() < 0.5 then PlayerAnim.clock() + 2 else 0
		elseif r < 0.9 then
			rig:SetAttribute("Blocking", if rand() < 0.5 then true else nil)
		end
		run(0.1 + rand() * 0.35)
	end
	rig:SetAttribute("Blocking", nil)
	sim.fwd, sim.side, sim.grounded, sim.vy = 0, 0, true, 0
	-- a snap: one frame's turn far bigger than the frames either side of it
	local worst, worstAt, snaps = 0, "", 0
	for _, name in JOINTS do
		local d = deltas[name]
		for i = 2, #d - 1 do
			local around = math.max(d[i - 1], d[i + 1])
			if d[i] > 9 and d[i] > 2.5 * around + 4 then
				snaps += 1
				if process.env.ANIM_DEBUG then
					print(string.format("        snap: %s during %s: %.1f (%.1f, %.1f)", name, labels[i], d[i], d[i - 1], d[i + 1]))
				end
				if d[i] > worst then
					worst, worstAt = d[i], string.format("%s during %s (%.1f, with %.1f either side)", name, labels[i], d[i], around)
				end
			end
		end
	end
	check(snaps == 0, string.format("%d frames through every state: no joint ever jumps", #labels), string.format("%d snaps, the worst: %s", snaps, worstAt))
	local big = 0
	for _, name in JOINTS do
		for i, v in deltas[name] do
			if v > big then
				big = v
				if process.env.ANIM_DEBUG then
					print(string.format("        %s during %s: %.1f (before %.1f, after %.1f)", name, labels[i], v, deltas[name][i - 1] or 0, deltas[name][i + 1] or 0))
				end
			end
		end
	end
	check(big < 60, "and the fastest any joint turns in one frame stays sane", string.format("%.1f", big))
	print(string.format("        (fastest single frame: %.1f)", big))
end

-- ── 3. the walk is the body's own ──
section("the stride, the lean, the bank")
do
	for _ = 1, 90 do
		PlayerAnim.step(DT)
	end
	rig:SetAttribute("Sheathed", true)
	local sim = t.sim
	local function swingAt(fwd: number, side: number): (number, number, number, number, any)
		sim.fwd, sim.side = fwd, side
		local leg, arm, out, lean = 0, 0, 0, 0
		local last = nil
		for i = 1, 150 do
			local _, p = frame()
			if i > 60 then
				leg = math.max(leg, math.abs(p.rl[1]))
				arm = math.max(arm, math.abs(p.ra[1]))
				out = math.max(out, math.abs(p.rl[2]))
				lean += p.root[1] / 90
			end
			last = p
		end
		return leg, arm, out, lean, last
	end
	local legW, armW = swingAt(8, 0)
	local legR, armR = swingAt(16, 0)
	local legS, armS, _, leanS = swingAt(24, 0)
	check(legW > 10 and armW > 6, "walking: the legs stride and the arms swing, with no Animator", string.format("%.0f / %.0f", legW, armW))
	check(legR > legW + 6 and armR > armW + 6, "running: wider", string.format("%.0f / %.0f", legR, armR))
	check(legS > legR + 10 and armS > armR + 20 and legS >= 50, "sprinting: long strides and big arm swings", string.format("%.0f / %.0f", legS, armS))
	check(leanS > 28, "and the deep lean", string.format("%.1f", leanS))
	check(PlayerAnim.stateOf(rig) == "sprint", "it is a sprint", PlayerAnim.stateOf(rig))
	local _, _, _, leanB = swingAt(-12, 0)
	check(leanB < 0, "backwards: the body leans away", string.format("%.1f", leanB))
	local _, _, outS, _, pS = swingAt(0, 14)
	check(outS > 8, "sideways: the legs step out", string.format("%.1f", outS))
	check(pS.root[3] < -1, "leaning the way it goes (to its right)", string.format("%.1f", pS.root[3]))
	-- a turn to the right at speed banks right (a roll below 0)
	sim.fwd, sim.side = 20, 0
	local p = nil
	for _ = 1, 60 do
		sim.yaw -= 4 * DT
		_, p = frame()
	end
	check(p.root[3] < -4, "a turn to the right banks the body to the right", string.format("%.1f", p.root[3]))
	-- a start tips the body forward more than the steady run does
	sim.fwd = 0
	for _ = 1, 90 do
		frame()
	end
	sim.fwd = 16
	local peak = -99
	for _ = 1, 20 do
		_, p = frame()
		peak = math.max(peak, p.root[1])
	end
	for _ = 1, 120 do
		_, p = frame()
	end
	local steady = 0
	for _ = 1, 60 do
		_, p = frame()
		steady += p.root[1] / 60
	end
	check(peak > steady + 2, "a start tips the body into the run", string.format("%.1f against %.1f", peak, steady))
	sim.fwd = 0
	rig:SetAttribute("Sheathed", nil)
	for _ = 1, 60 do
		frame()
	end
end

-- ── 4. the upper / lower split ──
section("a weapon's stance and a blow over the run")
do
	local sim = t.sim
	t.combatUntil = PlayerAnim.clock() + 60
	sim.fwd = 0
	local p = nil
	for _ = 1, 90 do
		_, p = frame()
	end
	local standing = p.ra[1]
	local stance = PlayerAnim.STANCES[PlayerAnim.kindOf(rig:GetAttribute("WeaponFamily"))]
	check(math.abs(standing - stance.ra[1]) < 8, "standing in a fight: the weapon arm is in its stance", string.format("%.0f for %.0f", standing, stance.ra[1]))
	sim.fwd = 16
	local lo, hi, leg = 999, -999, 0
	for i = 1, 150 do
		_, p = frame()
		if i > 60 then
			lo, hi = math.min(lo, p.ra[1]), math.max(hi, p.ra[1])
			leg = math.max(leg, math.abs(p.rl[1]))
		end
	end
	check(lo > stance.ra[1] - 14 and hi < stance.ra[1] + 14, "running in a fight: the arm still holds the weapon up", string.format("%.0f to %.0f for %.0f", lo, hi, stance.ra[1]))
	check(leg > 25, "while the legs run under it", string.format("%.0f", leg))
	-- a blow at a run
	PlayerAnim.swing(rig, { combo = 1 })
	local legIn, armIn = 0, -999
	for _ = 1, 18 do
		_, p = frame()
		legIn = math.max(legIn, math.abs(p.rl[1]))
		armIn = math.max(armIn, p.ra[1])
	end
	check(armIn > 100, "a blow struck at a run: the arm swings its arc", string.format("%.0f", armIn))
	check(legIn > 20, "and the legs don't stop for it", string.format("%.0f", legIn))
	check(PlayerAnim.stateOf(rig) == "attack", "it is an attack over a run", PlayerAnim.stateOf(rig))
	for _ = 1, 60 do
		frame()
	end
	-- out of the fight, unarmed arms swing free
	t.combatUntil = 0
	rig:SetAttribute("Sheathed", true)
	lo, hi = 999, -999
	for i = 1, 150 do
		_, p = frame()
		if i > 60 then
			lo, hi = math.min(lo, p.ra[1]), math.max(hi, p.ra[1])
		end
	end
	check(hi - lo > 40, "out of the fight the arms swing free again", string.format("%.0f", hi - lo))
	rig:SetAttribute("Sheathed", nil)
	sim.fwd = 0
end

-- ── 5. the dash ──
section("the dash and its cooldown")
do
	check(Dash.kindFor("dash", { grounded = true, sprinting = false, speed = 10, ahead = 1 }) == "dash", "the Dash key on the ground: a dash")
	check(Dash.kindFor("roll", { grounded = true, sprinting = true, speed = 24, ahead = 1 }) == "roll", "the Dodge key: a roll, even at a sprint")
	check(Dash.kindFor("dash", { grounded = true, sprinting = true, speed = 24, ahead = 1 }) == "slide", "the Dash key at a sprint: a slide")
	check(Dash.kindFor("dash", { grounded = true, sprinting = true, speed = 24, ahead = -1 }) == "dash", "  (not when backing away)")
	check(Dash.kindFor("dash", { grounded = false, canAir = true, airUsed = false }) == "airdash", "in the air, at the level: an air dash")
	check(Dash.kindFor("dash", { grounded = false, canAir = true, airUsed = true }) == "dash", "  (once until you land)")
	check(Dash.kindFor("dash", { grounded = false, canAir = false }) == "dash", "  (below the level it is the plain dash)")
	local ch = I.new("Model")
	local hrp = I.new("Part")
	hrp.Name = "HumanoidRootPart"
	hrp.CFrame = CF.new(0, 3, 0)
	hrp.Parent = ch
	ch:SetAttribute("Dodges", 2)
	ch:SetAttribute("DodgeMax", 2)
	ch:SetAttribute("HunterLevel", 3)
	local now = 100
	local sense = { grounded = true, moveDir = V3.new(1, 0, 0), look = V3.new(0, 0, -1), speed = 10, alive = true, root = hrp, flying = false }
	Dash._sense = function()
		return sense
	end
	local fired, drawn = {}, {}
	Dash.start({
		clock = function()
			return now
		end,
		character = function()
			return ch
		end,
		fire = function(payload)
			table.insert(fired, payload)
		end,
		onDash = function(kind, dir)
			table.insert(drawn, { kind = kind, dir = dir })
		end,
	})
	check(Dash.left() == 2 and Dash.cooldown() == 0, "two charges in hand, nothing cooling down")
	local k1 = Dash.try("dash")
	check(k1 == "dash" and #fired == 1 and fired[1].kind == "dash" and math.abs(fired[1].dir.x - 1) < 1e-3, "a dash goes the way you move, and the server is told", k1)
	check(#drawn == 1 and drawn[1].kind == "dash", "it is drawn at once")
	check(Dash.active() == "dash", "the body is carried")
	check(Dash.left() == 1, "a charge is spent", Dash.left())
	local cd, secs = Dash.cooldown()
	check(cd > 0.95 and math.abs(secs - Dash.BACK) < 0.01, "the cooldown starts full", string.format("%.2f, %.2f s", cd, secs))
	now += 0.1
	check(Dash.try("dash") == nil and #fired == 1, "no second dash inside the gap")
	now += 0.3
	check(Dash.try("roll") == "roll" and Dash.left() == 0, "then the second charge: a roll")
	now += 0.5
	check(Dash.try("dash") == nil and #fired == 2, "with no charge left there is no dash")
	Dash.step(1)
	Dash.step(1)
	check(Dash.active() == nil, "the move ends")
	now += 1.2
	cd = Dash.cooldown()
	check(cd > 0.05 and cd < 0.5, "the cooldown counts down", string.format("%.2f", cd))
	now += 0.5
	check(Dash.left() == 1, "the first charge is back after " .. Dash.BACK .. " s", Dash.left())
	now += 3
	check(Dash.left() == 2 and Dash.cooldown() == 0, "then both, and the cooldown is clear")
	-- the air dash, by level
	sense.grounded = false
	check(Dash.try("dash") == "dash", "in the air at Hunter Level 3: a plain dash")
	now += 5
	ch:SetAttribute("HunterLevel", Dash.AIR_LEVEL)
	check(Dash.try("dash") == "airdash", "at Hunter Level " .. Dash.AIR_LEVEL .. ": an air dash")
	now += 5
	check(Dash.try("dash") == "dash", "only one until you land")
	sense.grounded = true
	Dash.step(0.5)
	now += 5
	sense.grounded = false
	check(Dash.try("dash") == "airdash", "landing gives it back")
	now += 5
	sense.grounded, sense.speed, sense.moveDir = true, 24, V3.new(0, 0, -1)
	ch:SetAttribute("Sprinting", true)
	check(Dash.try("dash") == "slide", "sprinting forward: a slide")
	now += 5
	ch:SetAttribute("Blocking", true)
	check(Dash.try("dash") == nil, "no dash with a guard up")
	ch:SetAttribute("Blocking", nil)
	sense.flying = true
	check(Dash.try("dash") == nil, "nor while flying")
end

-- ── 6. the art pass's hooks ──
section("the hooks for the effects (client/MoveFx)")
do
	local ran: { [string]: number } = {}
	for name in MoveFx.hooks do
		MoveFx.hooks[name] = function()
			ran[name] = (ran[name] or 0) + 1
		end
	end
	local shook = {}
	MoveFx.start({ anim = PlayerAnim, isLocal = function(model)
		return model == rig
	end, camera = { landed = function(power, hard)
		table.insert(shook, { power, hard })
	end } })
	local sim = t.sim
	PlayerAnim.dodge(rig, nil, "dash")
	check(ran.dashAfterimage == 1 and ran.dashSpeedLines == 1, "a dash: the afterimage and your own speed lines")
	PlayerAnim.dodge(rig, nil, "airdash")
	check(ran.airDashRing == 1 and ran.dashAfterimage == 2, "an air dash: its ring")
	PlayerAnim.dodge(rig, nil, "slide")
	check(ran.slideDust == 1, "a slide: its dust")
	for _ = 1, 60 do
		frame()
	end
	sim.grounded, sim.vy = false, 40
	for _ = 1, 40 do
		sim.vy -= 196 * DT
		frame()
	end
	check(ran.jumpPuff == 1, "a jump: its puff", ran.jumpPuff)
	sim.grounded, sim.vy = true, 0
	frame()
	check(ran.landDust == 1 and #shook == 1, "a landing: its dust, and your camera is told", ran.landDust)
	PlayerAnim.knockdown(rig, 0.3)
	check(ran.knockdownThud == 1, "knocked flat: the thud")
	for _ = 1, 120 do
		frame()
	end
	local names = 0
	for _ in MoveFx.hooks do
		names += 1
	end
	check(names >= 7, "seven hooks, each one function to replace", names)
end

-- ── 7. the camera ──
section("the camera's feel of speed")
do
	local body = I.new("Model")
	local root = I.new("Part")
	root.Name = "HumanoidRootPart"
	root.CFrame = CF.new(0, 3, 0)
	root.Parent = body
	local hum = I.new("Humanoid")
	hum.Parent = body
	player.Character = body
	local vel = V3.new(0, 0, 0)
	local now = 0
	PlayerCamera.start({ clock = function()
		return now
	end, cast = function()
		return nil
	end })
	PlayerCamera.st.active = true
	local function step(n: number)
		for _ = 1, n do
			now += DT
			PlayerCamera.pre()
			root.AssemblyLinearVelocity = vel
			camera.CFrame = CF.new(root.CFrame.Position + V3.new(0, 4, 12))
			camera.Focus = CF.new(root.CFrame.Position + V3.new(0, 1.5, 0))
			PlayerCamera.post(DT)
		end
	end
	step(30)
	check(math.abs(camera.FieldOfView - 70) < 0.01, "standing: the view is as it was")
	vel = V3.new(0, 0, -24)
	local widest, farthest = 0, 0
	for _ = 1, 90 do
		root.CFrame = root.CFrame + vel * DT
		step(1)
		widest = math.max(widest, camera.FieldOfView - 70)
		farthest = math.max(farthest, (camera.CFrame.Position - (root.CFrame.Position + V3.new(0, 4, 12))).Magnitude)
	end
	check(widest > PlayerCamera.SPRINT_FOV * 0.8 and widest <= PlayerCamera.SPRINT_FOV + 0.01, "at a sprint the view widens", string.format("%.1f", widest))
	check(farthest > 0.3 and farthest <= PlayerCamera.LAG_MAX + 0.01, "and the camera follows a moment behind, never far", string.format("%.2f", farthest))
	PlayerCamera.pre()
	check(math.abs(camera.FieldOfView - 70) < 0.01, "taken off again before Roblox's camera runs (nothing is left changed)", camera.FieldOfView)
	vel = V3.new(0, 0, 0)
	step(120)
	PlayerCamera.pre()
	check(math.abs(camera.FieldOfView - 70) < 0.05 and PlayerCamera.st.fovAdd < 0.1, "stopping brings it back")
	PlayerCamera.fx.fov, PlayerCamera.fx.lag = false, false
	vel = V3.new(0, 0, -24)
	widest, farthest = 0, 0
	for _ = 1, 60 do
		root.CFrame = root.CFrame + vel * DT
		step(1)
		widest = math.max(widest, camera.FieldOfView - 70)
		farthest = math.max(farthest, (camera.CFrame.Position - (root.CFrame.Position + V3.new(0, 4, 12))).Magnitude)
	end
	check(widest < 0.01 and farthest < 0.01, "both can be turned off (Settings > Controls)", string.format("%.2f / %.2f", widest, farthest))
	PlayerCamera.fx.fov, PlayerCamera.fx.lag = true, true
	PlayerCamera.landed(0.6, false)
	local soft = PlayerCamera.st.lastLand
	PlayerCamera.landed(1, true)
	check(soft > 0 and PlayerCamera.st.lastLand > soft, "a landing shakes, a hard one more", string.format("%.2f / %.2f", soft, PlayerCamera.st.lastLand))
	PlayerCamera.fx.landShake = false
	PlayerCamera.st.lastLand = nil
	PlayerCamera.landed(1, true)
	check(PlayerCamera.st.lastLand == nil, "and that can be turned off too")
	PlayerCamera.fx.landShake = true
	-- (a wall right behind you: Roblox puts the camera at the back of your head. It rises and looks over you)
	vel = V3.new(0, 0, 0)
	local function behind(far: number): number
		for _ = 1, 60 do
			now += DT
			PlayerCamera.pre()
			root.AssemblyLinearVelocity = vel
			camera.CFrame = CF.new(root.CFrame.Position + V3.new(0, 1.5, far))
			camera.Focus = CF.new(root.CFrame.Position + V3.new(0, 1.5, 0))
			PlayerCamera.post(DT)
		end
		return camera.CFrame.Position.Y - root.CFrame.Position.Y - 1.5
	end
	local close, wide = behind(3), behind(12)
	check(close > 1.8 and close < 2.6 and math.abs(wide) < 0.05, "a wall at your back: the camera looks over your head, not at it", string.format("%.2f up, %.2f in the open", close, wide))
	-- (a foe your own size, six studs before you: it was hidden behind your own back)
	do
		local foe = I.new("Model")
		local trunk = I.new("Part")
		trunk.Size, trunk.CFrame = V3.new(4, 5, 2), CF.new(root.CFrame.Position + V3.new(0, 0, -6))
		trunk.Parent = foe
		foe.PrimaryPart = trunk
		foe.Parent = body
		local there = nil :: any
		PlayerCamera.start({ clock = function()
			return now
		end, cast = function()
			return nil
		end, foe = function()
			return there
		end })
		PlayerCamera.st.active = true
		-- how much of its height shows over your head, as Roblox's own camera stands (12 studs back, a little down)
		local function shows(secs: number, far: number?): (number, number)
			local worst, last = 0, nil
			for _ = 1, math.ceil(secs / DT) do
				now += DT
				PlayerCamera.pre()
				root.AssemblyLinearVelocity = vel
				camera.CFrame = CF.new(root.CFrame.Position + V3.new(0, 4.9, 12)) * CF.Angles(math.rad(-16), 0, 0)
				camera.Focus = CF.new(root.CFrame.Position + V3.new(0, 1.5, 0))
				PlayerCamera.post(DT)
				local y = camera.CFrame.Position.Y
				worst = math.max(worst, last and math.abs(y - last) / DT or 0)
				last = y
			end
			local c, head = camera.CFrame.Position, root.CFrame.Position + V3.new(0, 2.3, 0)
			local line = head.Y - (c.Y - head.Y) / (c.Z - head.Z) * (head.Z - trunk.CFrame.Position.Z)
			return math.clamp((trunk.CFrame.Position.Y + 2.5 - line) / 5, 0, 1), worst
		end
		local was = shows(1)
		there = foe
		local now1, speed = shows(2)
		there = nil
		local held = shows(1.5)
		local after = shows(6)
		check(now1 > was + 0.15 and now1 > 0.45, "in a fight the camera stands higher: whoever you hit shows over your head", string.format("%.0f%% of it, %.0f%% before", now1 * 100, was * 100))
		check(speed < 7 and math.abs(held - now1) < 0.02 and math.abs(after - was) < 0.02, "gently, not between two foes, and down again when it is over", string.format("%.1f studs a second", speed))
		-- (a rat: three studs high, and right at your feet)
		trunk.Size, trunk.CFrame = V3.new(2.4, 2.6, 3), CF.new(root.CFrame.Position + V3.new(0, -1.7, -6))
		local function rat(): number
			local c, head = camera.CFrame.Position, root.CFrame.Position + V3.new(0, 2.3, 0)
			local line = head.Y - (c.Y - head.Y) / (c.Z - head.Z) * (head.Z - trunk.CFrame.Position.Z)
			return line - (trunk.CFrame.Position.Y + 1.3)
		end
		shows(6)
		local hid = rat()
		there = foe
		shows(4)
		local seen = rat()
		there = nil
		shows(8)
		check(hid > 1 and seen < 0, "for a small one it stands higher yet", string.format("the line over your head goes %.2f above its back, %.2f before", seen, hid))
		foe:Destroy()
	end
	-- (a boss three times your size, right before you: it was a pair of legs)
	do
		local boss = I.new("Model")
		local trunk = I.new("Part")
		trunk.Size, trunk.CFrame = V3.new(5, 13, 5), CF.new(root.CFrame.Position + V3.new(0, 5, -6))
		trunk.Parent = boss
		boss.PrimaryPart = trunk
		boss.Parent = body
		PlayerCamera.start({ clock = function()
			return now
		end, cast = function()
			return nil
		end, boss = function()
			return boss
		end })
		PlayerCamera.st.active = true
		local base = CF.new(root.CFrame.Position + V3.new(0, 5.8, 13.3)) * CF.Angles(math.rad(-18), 0, 0)
		local function at(cf: any): number
			local rel = cf:PointToObjectSpace(trunk.CFrame.Position + V3.new(0, 6.5, 0))
			return math.deg(math.atan2(rel.Y, -rel.Z)) / 35 -- (1: the top edge of the picture)
		end
		for _ = 1, 240 do
			now += DT
			PlayerCamera.pre()
			root.AssemblyLinearVelocity = vel
			camera.CFrame = base
			camera.Focus = CF.new(root.CFrame.Position + V3.new(0, 1.5, 0))
			PlayerCamera.post(DT)
		end
		local was, is = at(base), at(camera.CFrame)
		local turned = math.deg(math.acos(math.clamp(base.LookVector:Dot(camera.CFrame.LookVector), -1, 1)))
		check(was > 0.95 and is < 0.85 and turned < 0.5, "a boss before you: the camera goes back till its head is in the picture, and never turns", string.format("%.2f, it was %.2f; %.1f degrees", is, was, turned))
		boss:Destroy()
		PlayerCamera.start({ clock = function()
			return now
		end, cast = function()
			return nil
		end, boss = function() -- (start keeps what it was given before: a boss that is gone, too)
			return nil
		end })
		PlayerCamera.st.active = true
	end
	-- the shift lock: the shoulder, the mouse, the facing
	ShiftLock.start({})
	check(player.DevEnableMouseLock == false, "Roblox's own shift lock is switched off (its key is the dash)")
	vel = V3.new(0, 0, 0)
	ShiftLock.set(true)
	step(60)
	check(PlayerCamera.st.shoulder > ShiftLock.SHOULDER * 0.9, "shift lock on: the camera sits over the shoulder", string.format("%.2f", PlayerCamera.st.shoulder))
	check(uis.MouseBehavior == roblox.Enum.MouseBehavior.LockCenter, "the mouse is locked to the middle")
	ShiftLock.set(false)
	step(60)
	check(PlayerCamera.st.shoulder < 0.1 and uis.MouseBehavior == roblox.Enum.MouseBehavior.Default, "off: both back as they were", string.format("%.2f", PlayerCamera.st.shoulder))
	ShiftLock.set(true)
	ShiftLock.setEnabled(false)
	step(2)
	check(not ShiftLock.isOn() and uis.MouseBehavior == roblox.Enum.MouseBehavior.Default, "switched off in the Controls: the key does nothing")
	ShiftLock.setEnabled(true)
	do -- (a phone's button goes for a scene, and comes back)
		local had = ShiftLock.st.button
		local b: any = { Visible = true }
		ShiftLock.st.button = b
		ShiftLock.step(0.1, nil, nil, true, false)
		local gone = b.Visible == false
		ShiftLock.step(0.1, nil, nil, false, false)
		check(gone and b.Visible == true, "a phone's SHIFT LOCK isn't over a scene, and is back after it")
		local plate = true
		ShiftLock.start({ away = function()
			return plate
		end })
		ShiftLock.step(0.1, nil, nil, false, false)
		gone = b.Visible == false
		plate = false
		ShiftLock.step(0.1, nil, nil, false, false)
		check(gone and b.Visible == true, "nor over what a Gate gave you")
		ShiftLock.st.button = had
	end
	-- (feel) locked on: a foe walking round you stays well inside the view, a phone's narrow one too
	do
		local foe = I.new("Model")
		local fr = I.new("Part")
		fr.Name = "HumanoidRootPart"
		fr.Parent = foe
		foe.PrimaryPart = fr
		PlayerCamera.start({ clock = function()
			return now
		end, cast = function()
			return nil
		end, target = function()
			return foe
		end })
		PlayerCamera.st.active = true
		PlayerCamera.st.lastInput = -10
		local focus = root.CFrame.Position + V3.new(0, 1.5, 0)
		camera.CFrame = CF.lookAt(focus + V3.new(0, 4, 12), focus)
		local worst = 0
		for i = 1, 240 do
			local a = math.rad(60) * i * DT
			fr.CFrame = CF.new(root.CFrame.Position + V3.new(math.sin(a) * 8, 0, -math.cos(a) * 8))
			now += DT
			PlayerCamera.pre()
			local rot = camera.CFrame.Rotation
			camera.CFrame = CF.new(focus) * rot * CF.new(0, 0, 12.6)
			camera.Focus = CF.new(focus)
			PlayerCamera.post(DT)
			local l, t = camera.CFrame.LookVector, fr.CFrame.Position - camera.CFrame.Position
			local off = math.abs(math.deg(math.atan2(l.X * t.Z - l.Z * t.X, l.X * t.X + l.Z * t.Z)))
			if i > 90 then -- (it starts looking the wrong way, and has come round by then)
				worst = math.max(worst, off)
			end
		end
		check(worst < 15, "locked on, a foe walking round you at 60 degrees a second is never lost to the side", string.format("%.0f degrees at worst", worst))
	end
	PlayerCamera.st.active = false
end

-- ── the cloth: capes, coat tails, scarves, hair tails ──
section("the cloth moves with the body and the wind (client/ClothPhysics, client/Wind)")
do
	local Cloth = Loader.require(client.ClothPhysics)
	local Wind = Loader.require(client.Wind)
	-- a Hunter with a plain cape, a coat tail in front and a hair tail (the rig's own block parts)
	local body = I.new("Model")
	local torso = I.new("Part")
	torso.Name = "Torso"
	torso.Size = V3.new(2, 2, 1)
	torso.CFrame = CF.new(0, 3, 0)
	torso.Parent = body
	local function cloth(name: string, size: any, at: any): any
		local p = I.new("Part")
		p.Name = name
		p.Size = size
		p.CFrame = torso.CFrame * at
		local wc = I.new("WeldConstraint")
		wc.Part0 = torso
		wc.Part1 = p
		wc.Parent = p
		p.Parent = body
		return p
	end
	local cape = cloth("Cape", V3.new(2, 3.2, 0.1), CF.new(0, -0.6, 0.6))
	local front = cloth("Sash", V3.new(0.3, 1.6, 0.05), CF.new(0.3, -0.8, -0.56))
	cloth("HairTail", V3.new(0.4, 1.0, 0.3), CF.new(0, 1.2, 0.8))
	cloth("SashKnot", V3.new(0.3, 0.3, 0.1), CF.new(0.5, -0.6, -0.56))
	local hidden = cloth("RobeTail", V3.new(2, 1.4, 0.1), CF.new(0, -1.7, 0.56))
	hidden.Transparency = 1
	body.Parent = world
	local calm = { at = function()
		return V3.new(0, 0, 0)
	end }
	Cloth.useWind(calm)
	local w = Cloth.wear(body)
	check(Cloth.state(w).pieces == 3, "a cape, a sash and a hair tail are found (not a knot, not a hidden part)", Cloth.state(w).pieces)
	local swing = cape:FindFirstChild("ClothSwing")
	check(swing ~= nil and cape:FindFirstChildOfClass("WeldConstraint").Enabled == false, "each swings on this client's own weld (the rig's is switched off, not removed)")
	w.sim = { pos = V3.new(0, 3, 0), vel = V3.new(0, 0, 0) }
	local t = 0
	local function run(seconds: number): number
		local most = 0
		for _ = 1, math.floor(seconds / DT) do
			t += DT
			Cloth.stepWearer(w, DT, t)
			most = math.max(most, Cloth.state(w).lean)
		end
		return most
	end
	-- how far the cape's bottom edge is behind the body (studs), and how long the cape is
	local function capeBack(): (number, number)
		local c0 = swing.C0
		local top = c0 * V3.new(0, 1.6, 0)
		local bottom = c0 * V3.new(0, -1.6, 0)
		return bottom.Z - top.Z, (bottom - top).Magnitude
	end
	run(2)
	local idle = Cloth.state(w).lean
	local idleBack = capeBack()
	check(idle < 0.08, "standing in still air it hangs, only breathing", string.format("%.3f rad", idle))
	w.sim.vel = V3.new(0, 0, -16)
	run(1.5)
	local runLean = Cloth.state(w).lean
	local runBack = capeBack()
	check(runLean > 0.6 and runBack > idleBack + 1, "running, it streams back", string.format("%.2f rad, %.1f studs behind", runLean, runBack))
	w.sim.vel = V3.new(0, 0, -24)
	run(1.5)
	local sprintLean = Cloth.state(w).lean
	check(sprintLean > runLean + 0.1, "sprinting, further", string.format("%.2f", sprintLean))
	w.sim.vel = V3.new(0, 0, -68)
	run(0.4)
	local dashLean = Cloth.state(w).lean
	check(dashLean > 1.2 and dashLean <= Cloth.MAX_SWING + 1e-3, "a dash snaps it out flat, and no further than its limit", string.format("%.2f of %.2f", dashLean, Cloth.MAX_SWING))
	local _, len = capeBack()
	check(math.abs(len - 3.2) < 1e-3, "it never stretches (the cape is as long as it was built)", string.format("%.3f", len))
	local frontSwing = front:FindFirstChild("ClothSwing")
	local fb = (frontSwing.C0 * V3.new(0, -0.8, 0)).Z
	check(fb <= -0.5, "a piece on the front is pressed to the body, never blown through it", string.format("%.2f", fb))
	w.sim.vel = V3.new(0, 0, 0)
	run(3)
	check(Cloth.state(w).lean < 0.1, "stopping, it swings back and settles", string.format("%.3f", Cloth.state(w).lean))
	w.sim.vel = V3.new(0, -50, 0)
	run(0.5)
	check(Cloth.state(w).lean > 0.8, "falling lifts it", string.format("%.2f", Cloth.state(w).lean))
	w.sim.vel = V3.new(0, 0, 0)
	run(3)
	Cloth.flare(body, 1)
	check(run(0.4) > 0.3, "a landing flares it out")
	run(3)
	Cloth.swirl(body, 1)
	check(run(0.8) > 0.5, "an ultimate swirls it up")
	run(3)
	check(Cloth.state(w).lean < 0.1, "and it settles again")
	-- the wind
	check(Wind.at(V3.new(0, 5, 0), 10).Magnitude >= Wind.SPEED - 0.01, "the city has a steady wind")
	local lo, hi = 99, 0
	for i = 0, 600 do
		local g = Wind.gust(i * 0.1)
		lo, hi = math.min(lo, g), math.max(hi, g)
	end
	check(lo == 0 and hi > 0.8, "with gusts that come and go")
	check(Wind.at(V3.new(0, 120, 0), 10).Magnitude > Wind.at(V3.new(0, 5, 0), 10).Magnitude * 1.5, "stronger on a rooftop")
	local inGate = I.new("Model")
	inGate:SetAttribute("Dungeon", 3)
	check(Wind.at(V3.new(0, 5, 0), 10, inGate).Magnitude == 0, "none inside a dungeon's rooms")
	Wind.gates = function()
		return { V3.new(30, 5, 0) }
	end
	local pull = Wind.at(V3.new(0, 5, 0), 10) - Wind.base(10)
	check(pull.X > 3, "an open Gate close by draws the air toward it", string.format("%.1f", pull.X))
	Wind.gates = nil
	Cloth.useWind(Wind)
	local windy = run(6)
	check(windy > 0.05 and windy < 0.7, "in the city's wind the cloth sways, gently", string.format("%.2f", windy))
	Cloth.unwear(body)
	check(cape:FindFirstChild("ClothSwing") == nil and cape:FindFirstChildOfClass("WeldConstraint").Enabled == true, "taken off, the rig's own weld holds it again")
end

-- ── 8. cheap ──
section("16 Hunters, every frame")
do
	local rigs = {}
	for i = 1, 16 do
		local r = R6Rig.build({ weapon = "hunter_sword" }, { name = "H" .. i })
		r.Parent = world
		local tr = PlayerAnim.attach(r)
		tr.sim = { fwd = (i % 4) * 8, side = 0, vy = 0, yaw = 0, grounded = i % 5 ~= 0 }
		table.insert(rigs, r)
	end
	local t0 = os.clock()
	local frames = 240
	for f = 1, frames do
		if f % 40 == 0 then
			for i, r in rigs do
				PlayerAnim.dodge(r, nil, ({ "dash", "roll", "slide" })[i % 3 + 1])
			end
		end
		PlayerAnim.step(DT)
	end
	local per = (os.clock() - t0) / frames * 1000
	print(string.format("        %.3f ms a frame for 17 Hunters (here, in Lune)", per))
	check(per < 6, "a frame of everyone's poses is cheap", string.format("%.2f ms", per))
	-- (posed less the farther they are, and not at all behind the camera)
	local function posedAt(z: number): number
		for _, r in rigs do
			(r:FindFirstChild("HumanoidRootPart") :: any).CFrame = CF.new(0, 3, z)
		end
		local mine = PlayerAnim.posed
		for _ = 1, 60 do
			PlayerAnim.step(DT)
		end
		return (PlayerAnim.posed - mine) / 60
	end
	camera.CFrame = CF.new(0, 5, 12)
	PlayerAnim._camera = camera
	local close, mid, far, behind = posedAt(-20), posedAt(-60), posedAt(-90), posedAt(60)
	check(close >= 16 and mid < close * 0.62 and far < close * 0.42 and behind <= close - 16, "a far body is posed every second or third frame, one behind the camera not at all", string.format("%.1f near, %.1f past 60 studs, %.1f past 80, %.1f behind", close, mid, far, behind))
	PlayerAnim._camera = nil
	for _, r in rigs do
		PlayerAnim.release(r)
	end
	local back = true
	for name, m in t.motors do
		PlayerAnim.release(rig)
		if (m.C0.Position - t.base[name].Position).Magnitude > 1e-4 then
			back = false
		end
	end
	check(back, "released, every joint is back exactly as built")
end

-- ── (quick anims) your own blow and run start on the input, not on the server's answer ──
do
	print("\nquick anims: predicted swings, a run led by the stick, warm poses")
	local me = R6Rig.build({ weapon = "hunter_sword" }, { name = "Me" })
	me.Parent = world
	local tm = PlayerAnim.attach(me)
	tm.sim = { fwd = 0, side = 0, vy = 0, yaw = 0, grounded = true }
	PlayerAnim.setLocal(me)
	local now = 100
	PlayerAnim._now = function()
		return now
	end
	check(PlayerAnim.PREDICT == true, "prediction is on")
	check(PlayerAnim.warm(me) >= 5, "the first blow's poses are worked out at spawn (the chain's four blows and the stance)")
	local step = PlayerAnim.predictSwing(me, false)
	check(step == 1 and tm.swing ~= nil and tm.swing.pred ~= nil, "a press starts the swing at once, with no word from the server", tostring(step))
	local started = tm.swing and tm.swing.at
	PlayerAnim.step(DT)
	PlayerAnim.step(DT)
	local moved = false
	for _, name in JOINTS do
		local m = tm.motors[name]
		if m and m.C0 ~= tm.base[name] then
			moved = true
		end
	end
	check(moved, "two frames later the body is already in the blow")
	-- (the server's answer for the same blow: not a second swing)
	now += 0.08
	local old = PlayerAnim.clock
	local _ = old
	local Players = services.Players
	local keep = Players.GetPlayerByUserId
	Players.GetPlayerByUserId = function()
		return { Character = me }
	end
	PlayerAnim.on({ fx = "drawBlade", player = 1, combo = 1, duration = 0.34 })
	check(tm.swing ~= nil and tm.swing.at == started, "the server's word of that blow is the same blow, not a restart")
	-- (too soon for the next: refused here as the server would)
	check(PlayerAnim.predictSwing(me, false) == nil, "a press inside the blow's own wait starts nothing")
	now += 0.4
	check(PlayerAnim.predictSwing(me, false) == 2, "the next press is the chain's second blow")
	now += 0.5
	check(PlayerAnim.predictSwing(me, false) == 3, "then its third")
	now += 2
	check(PlayerAnim.predictSwing(me, false) == 1, "a pause breaks the chain, as on the server")
	-- (a blow the server starts that wasn't predicted still plays)
	now += 3
	tm.swing = nil
	PlayerAnim.on({ fx = "drawBlade", player = 1, combo = 1, duration = 0.34 })
	check(tm.swing ~= nil and tm.swing.pred == nil, "a blow only the server knows of is still drawn")
	now += 3
	check(PlayerAnim.predictSwing(me, true) == 0 and tm.swing ~= nil and tm.swing.heavy == true, "a heavy press starts its wind-up at once")
	local w0 = tm.swing.at
	PlayerAnim.on({ fx = "windup", player = 1, time = 0.45 })
	check(tm.swing ~= nil and tm.swing.at == w0, "and the server's wind-up for it is the same one")
	Players.GetPlayerByUserId = keep
	-- (the run: from a standstill to a clear stride)
	local L2 = Locomotion.new(1)
	local frames = 0
	for i = 1, 30 do
		Locomotion.step(L2, { fwd = 16, side = 0, vy = 0, yaw = 0, grounded = true }, DT, i * DT)
		if L2.move > 0.8 and L2.speed > 10 then
			frames = i
			break
		end
	end
	check(frames > 0 and frames <= 8, "a run is in full stride within 8 frames of the key (it took " .. frames .. ")")
	-- (your own Hunter's stride follows the stick before the body has sped up)
	tm.sim = nil
	tm.hum = { MoveDirection = V3.new(0, 0, -1), WalkSpeed = 16, FloorMaterial = roblox.Enum.Material.Concrete }
	tm.loco = Locomotion.new(2)
	for _ = 1, 6 do
		PlayerAnim.step(DT)
	end
	check(tm.loco.move > 0.7, "your own stride starts from the stick, while the body's speed is still zero", string.format("%.2f", tm.loco.move))
	tm.hum = nil
	PlayerAnim.setLocal(nil)
	PlayerAnim.release(me)
end

-- the owner: "walking animations don't work till you swing". On the live client a character is there a
-- moment before its joints: taken up too early, it stood stiff until the first blow looked again
section("a body that comes in pieces walks as soon as it is whole")
do
	local body = R6Rig.build({ weapon = "hunter_sword" }, { name = "InPieces" })
	local parts = {}
	for _, d in body:GetDescendants() do
		if d:IsA("Motor6D") and table.find(JOINTS, d.Name) then
			table.insert(parts, { m = d, home = d.Parent })
			d.Parent = nil
		end
	end
	body.Parent = world
	check(PlayerAnim.want(body) == nil and PlayerAnim.tracked[body] == nil, "with no joints yet, nothing to pose")
	-- (the hips come last)
	local late = {}
	for _, x in parts do
		if x.m.Name == "Left Hip" or x.m.Name == "Right Hip" then
			table.insert(late, x)
		else
			x.m.Parent = x.home
		end
	end
	for _ = 1, 10 do
		PlayerAnim.step(DT)
	end
	local tp = PlayerAnim.tracked[body]
	check(tp ~= nil, "taken up by itself once the joints are there, with no blow struck")
	for _, x in late do
		x.m.Parent = x.home
	end
	for _ = 1, 10 do
		PlayerAnim.step(DT)
	end
	if tp then
		tp.sim = { fwd = 16, side = 0, vy = 0, yaw = 0, grounded = true }
		local most = 0
		for _ = 1, 60 do
			PlayerAnim.step(DT)
			local hip = tp.motors["Left Hip"]
			if hip then
				local _, turned = (tp.base["Left Hip"]:Inverse() * hip.C0):ToAxisAngle()
				most = math.max(most, math.deg(math.abs(turned)))
			end
		end
		check(most > 15, "its legs stride, the late ones too", string.format("%.0f degrees", most))
	end
	-- out of the world and back in (streamed out, a Gate, a ride): walking again with no blow struck
	local function strides(what: string)
		for _ = 1, 40 do
			PlayerAnim.step(DT)
		end
		local q = PlayerAnim.tracked[body]
		local most = 0
		if q then
			q.sim = { fwd = 16, side = 0, vy = 0, yaw = 0, grounded = true }
			for _ = 1, 60 do
				PlayerAnim.step(DT)
				for _, name in { "Left Hip", "Right Hip" } do
					local hip = q.motors[name]
					if hip and hip:IsDescendantOf(body) then
						local _, turned = (q.base[name]:Inverse() * hip.C0):ToAxisAngle()
						most = math.max(most, math.deg(math.abs(turned)))
					end
				end
			end
		end
		check(most > 15, what, string.format("%.0f degrees", most))
	end
	body.Parent = nil
	for _ = 1, 5 do
		PlayerAnim.step(DT)
	end
	check(PlayerAnim.tracked[body] == nil, "out of the world: let go")
	body.Parent = world
	strides("back in the world: it walks again by itself")
	-- an outfit that brings new joints
	for _, x in parts do
		local new = x.m:Clone()
		x.m.Parent = nil
		new.Parent = x.home
	end
	strides("new joints (a new outfit): it still walks")
	-- a turn a flight left on the hips
	for _, name in { "Left Hip", "Right Hip" } do
		pcall(function()
			PlayerAnim.tracked[body].motors[name].Transform = CFrame.Angles(0, 0, 0.5)
		end)
	end
	strides("a turn left on the hips by a flight: put back, and it still walks")
	-- one body whose pose fails, and the others
	local bad = R6Rig.build({}, { name = "Bad" })
	bad.Parent = world
	local tb = PlayerAnim.attach(bad)
	tb.w = nil
	strides("another body's pose fails: this one still walks")
	check(PlayerAnim.health.errors > 0 and PlayerAnim.health.stiff == 0, "and it is counted for Studio's checks", PlayerAnim.health.errors)
	PlayerAnim.release(bad)
	PlayerAnim.release(body)
end

print(string.format("\nanim_check: %d failed", fails))
process.exit(if fails > 0 then 1 else 0)
