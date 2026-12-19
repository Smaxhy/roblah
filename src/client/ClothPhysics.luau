--[[
	CLOTH THAT SWINGS (BitLeveling): SmartBone-style bone physics for capes, robe tails and
	scarves made in Blender with bones (tools/blender: cape_skinned, scarf_skinned).

	Hunter/MeshLibrary lays a skinned cloth mesh over a cape and tags it the way SmartBone does
	(CollectionService tag "SmartBone", attribute "Roots" = its root bones). This finds every one
	and, each frame, runs its bone chains as a little rope of points: each point keeps its speed
	(so the cloth trails behind when its wearer runs or turns), falls under gravity, is blown by a
	gentle wind, springs back toward its resting shape, and stays its bone's length from the one
	above it. The root bones stay pinned to the part. The chain's bones are then turned (their
	Transform) to point along the rope.

	If the game also has SmartBone itself (ReplicatedStorage.SmartBone), this stands aside.
	Cloth further than 140 studs from the camera is left hanging still.

	DRIVEN BY HOW THE WEARER MOVES (client/Locomotion's states show in it) AND BY THE WIND
	(client/Wind). Every Hunter's long cloth moves: capes, long coats and robe tails, scarves,
	sashes and long hair tails.
	  - skinned cloth (bones): the rope above, pushed by the air the wearer moves through
	  - plain cloth parts (the rig's own Cape, RobeTail, Scarf, Sash, HairTail blocks, which
	    have no bones): each swings as one piece on a hinge along its top edge, on a spring. Its
	    weld is this client's own (the rig's WeldConstraint is switched off here while it swings
	    and back on when it stops); no mesh and no outfit data is changed.
	What it does: a gentle sway and breathing at idle; streams back at a run; out flat at a
	sprint and a dash; pulled down on the way up a jump and lifted on the way down; a flare on a
	landing (ClothPhysics.flare); a swirl when an ultimate or the upgraded form is cast
	(ClothPhysics.swirl); and the city's wind with its gusts, stronger on rooftops, in a storm
	and near an open Gate, none indoors.
	CHEAP: at most MAX_RIGID pieces and MAX_CHAINS chains a Hunter; past NEAR studs from the
	camera a Hunter's cloth steps every other frame, past FAR it hangs still as built.

		ClothPhysics.start()                -- watch the tag and the players (call once on the client)
		ClothPhysics.add(meshPart) -> sim   -- (also used by the tests)
		ClothPhysics.step(sim, dt, time, env?)   -- one step of one skinned cloth
		ClothPhysics.wear(model) -> wearer  -- a Hunter's plain cloth parts, found and hinged
		ClothPhysics.stepWearer(wearer, dt, time) / ClothPhysics.unwear(model)
		ClothPhysics.flare(model, power) / ClothPhysics.snap(model) / ClothPhysics.swirl(model, seconds)
		ClothPhysics.state(wearer) -> { lean, pieces }   (tests: how far back the cloth streams, radians)
]]

local ClothPhysics = {}

ClothPhysics.TAG = "SmartBone"
ClothPhysics.GRAVITY = Vector3.new(0, -60, 0)
ClothPhysics.DAMPING = 0.93 -- of the speed kept each frame
ClothPhysics.STIFFNESS = 0.03 -- the pull back toward the resting shape
ClothPhysics.WIND = 4
ClothPhysics.FAR = 140
ClothPhysics.NEAR = 60
ClothPhysics.MAX_RIGID, ClothPhysics.MAX_CHAINS = 8, 8
ClothPhysics.AIR = 5 -- how hard the air the wearer moves through pushes the cloth
ClothPhysics.WIND_PUSH = 2.2 -- and the wind
ClothPhysics.MAX_SWING, ClothPhysics.MAX_SIDE = 1.35, 0.45 -- radians a plain piece swings out, and sideways
ClothPhysics.SPRING, ClothPhysics.DAMP = 70, 7.5

-- the turn that takes direction a onto direction b (both unit)
local function between(a: Vector3, b: Vector3): CFrame
	local d = math.clamp(a:Dot(b), -1, 1)
	local axis = a:Cross(b)
	if axis.Magnitude < 1e-6 then
		if d > 0 then
			return CFrame.identity
		end
		local side = if math.abs(a.X) < 0.9 then Vector3.xAxis else Vector3.yAxis
		return CFrame.fromAxisAngle(a:Cross(side).Unit, math.pi)
	end
	return CFrame.fromAxisAngle(axis.Unit, math.acos(d))
end
ClothPhysics.between = between

local function chainsOf(part: BasePart): { { Bone } }
	local chains = {}
	local function down(b: Bone, chain: { Bone })
		table.insert(chain, b)
		local kids = {}
		for _, c in b:GetChildren() do
			if c:IsA("Bone") then
				table.insert(kids, c)
			end
		end
		if #kids == 0 then
			table.insert(chains, chain)
			return
		end
		for i, c in kids do
			down(c, if i == 1 then chain else table.clone(chain))
		end
	end
	for _, b in part:GetChildren() do
		if b:IsA("Bone") then
			down(b, {})
		end
	end
	return chains
end

-- a bone's resting place and turn, relative to the part (walking up through its parents)
local function restOf(part: BasePart, b: Bone): CFrame
	local cf = b.CFrame
	local p = b.Parent
	while p and p ~= part and p:IsA("Bone") do
		cf = p.CFrame * cf
		p = p.Parent
	end
	return cf
end

function ClothPhysics.add(part: BasePart): any
	local sim = { part = part, chains = {} }
	for _, bones in chainsOf(part) do
		local rest, pos, prev = {}, {}, {}
		for i, b in bones do
			rest[i] = restOf(part, b)
			local world = part.CFrame * rest[i].Position
			pos[i] = world
			prev[i] = world
		end
		-- the tip of the chain: one bone-length past the last joint, along the last bone
		local n = #bones
		local dir = if n >= 2 then (rest[n].Position - rest[n - 1].Position) else Vector3.new(0, -0.5, 0)
		local tipRest = rest[n].Position + dir
		table.insert(rest, CFrame.new(tipRest))
		local tipWorld = part.CFrame * tipRest
		table.insert(pos, tipWorld)
		table.insert(prev, tipWorld)
		local lengths = {}
		for i = 2, #rest do
			lengths[i] = (rest[i].Position - rest[i - 1].Position).Magnitude
		end
		table.insert(sim.chains, { bones = bones, rest = rest, pos = pos, prev = prev, lengths = lengths })
	end
	return sim
end

-- env (from the wearer): { accel = the push of the air and the wind, swirl = 0..1, centre, kick }
function ClothPhysics.step(sim: any, dt: number, t: number, env: any?)
	local part = sim.part
	local cf = part.CFrame
	dt = math.clamp(dt, 1 / 240, 1 / 20)
	local wind = Vector3.new(math.sin(t * 1.3) + math.sin(t * 3.1) * 0.4, 0, math.cos(t * 0.9) * 0.6) * ClothPhysics.WIND
	if env then
		wind += env.accel
	end
	local swirl = if env then env.swirl or 0 else 0
	local kick = if env then env.kick else nil
	for ci, ch in sim.chains do
		if ci > ClothPhysics.MAX_CHAINS then
			break
		end
		local rest, pos, prev, lengths = ch.rest, ch.pos, ch.prev, ch.lengths
		local n = #pos
		-- Reset the chain on a teleport, a rail trip or a streamed-in respawn.
		-- Carrying the old world position forward otherwise gives the cloth a huge kick.
		if (pos[1]-cf*rest[1].Position).Magnitude>12 then
			for i=1,n do
				pos[i]=cf*rest[i].Position
				prev[i]=pos[i]
			end
		end
		-- the root is pinned to the part
		pos[1] = cf * rest[1].Position
		prev[1] = pos[1]
		for i = 2, n do
			local p = pos[i]
			local v = (p - prev[i]) * (ClothPhysics.DAMPING ^ (60*dt)) * math.clamp(dt/(ch.lastDt or dt),.5,2)
			prev[i] = p
			local push = ClothPhysics.GRAVITY + wind
			if swirl > 0 and env.centre then
				-- (a swirl: round the wearer and up)
				local out = p - env.centre
				local round = Vector3.yAxis:Cross(Vector3.new(out.X, 0, out.Z))
				if round.Magnitude > 1e-3 then
					push += (round.Unit * 140 + Vector3.new(0, 100, 0)) * swirl
				end
			end
			if kick then
				v += kick * dt
			end
			local np = p + v + push * dt * dt
			-- spring toward where it rests on the part
			local home = cf * rest[i].Position
			np = np:Lerp(home, 1-(1-ClothPhysics.STIFFNESS)^(60*dt))
			-- keep the bone's length from the one above
			local d = np - pos[i - 1]
			local len = d.Magnitude
			if len > 1e-6 then
				np = pos[i - 1] + d * (lengths[i] / len)
			end
			-- don't swing through the body: stay behind the part's front face a little
			local loc = cf:PointToObjectSpace(np)
			if loc.Z < rest[i].Position.Z - 0.05 then
				np = cf * Vector3.new(loc.X, loc.Y, rest[i].Position.Z - 0.05)
			end
			pos[i] = np
		end
		ch.lastDt=dt
		-- turn each bone so it points along the rope
		local acc = CFrame.identity -- the turn already given to the bones above (part space)
		for i, b in ch.bones do
			local restDir = acc:VectorToWorldSpace(rest[i + 1].Position - rest[i].Position)
			local simDir = cf:VectorToObjectSpace(pos[i + 1] - pos[i])
			if restDir.Magnitude > 1e-6 and simDir.Magnitude > 1e-6 then
				local turn = between(restDir.Unit, simDir.Unit)
				local boneRot = acc * rest[i].Rotation
				b.Transform = boneRot:Inverse() * turn * boneRot
				acc = turn * acc
			end
		end
	end
end

-- ── a Hunter's plain cloth parts: each one piece on a hinge along its top edge ──
local function isLongCloth(part: Instance): boolean
	if not part:IsA("BasePart") then
		return false
	end
	local n = part.Name
	if not (n == "Cape" or n == "CloakDrape" or n == "RibbonTail" or n == "RobeTail" or n == "Sash" or n == "Scarf" or string.sub(n, 1, 8) == "HairTail") then
		return false
	end
	-- (long enough to swing, shown, and not a skinned mesh: those have bones)
	return part.Size.Y >= 0.8 and part.Transparency < 0.99 and part:FindFirstChildOfClass("Bone") == nil
end
ClothPhysics.isLongCloth = isLongCloth

local wearers: { [any]: any } = {}
ClothPhysics.wearers = wearers

local function hinge(piece: any)
	piece.weld.C0 = piece.c0 * CFrame.new(0, piece.len / 2, 0) * CFrame.Angles(piece.th, 0, piece.ph) * CFrame.new(0, -piece.len / 2, 0)
end
local function addPiece(w: any, part: BasePart)
	local constraint, anchor = nil, nil
	for _, c in part:GetChildren() do
		if c:IsA("WeldConstraint") and c.Part0 and c.Part1 then
			constraint = c
			anchor = if c.Part1 == part then c.Part0 else c.Part1
			break
		end
	end
	if not (constraint and anchor and anchor ~= part) then
		return
	end
	local c0 = anchor.CFrame:ToObjectSpace(part.CFrame)
	-- (this client's own weld holds the piece before the rig's is let go, so it never comes loose)
	local weld = Instance.new("Weld")
	weld.Name = "ClothSwing"
	weld.Part0 = anchor
	weld.Part1 = part
	weld.C0 = c0
	weld.Parent = part
	constraint.Enabled = false
	local piece = { part = part, anchor = anchor, constraint = constraint, weld = weld, c0 = c0, len = part.Size.Y, side = if c0.Position.Z >= 0 then 1 else -1, th = 0, om = 0, ph = 0, pom = 0, seed = #w.pieces * 1.7 + (w.seed or 0) }
	table.insert(w.pieces, piece)
end
-- trim that sits on a swinging piece (a cape's hem, a scarf's stripe) rides with it
local RIDES = { CapeHem = "Cape", ScarfStripe = "Scarf" }
local function addRider(w: any, part: BasePart)
	local on = nil
	local best = math.huge
	for _, p in w.pieces do
		if p.part.Name == RIDES[part.Name] then
			local d = (p.part.CFrame.Position - part.CFrame.Position).Magnitude
			if d < best then
				on, best = p, d
			end
		end
	end
	local constraint = part:FindFirstChildOfClass("WeldConstraint")
	if not (on and constraint) then
		return
	end
	local weld = Instance.new("Weld")
	weld.Name = "ClothSwing"
	weld.Part0 = on.part
	weld.Part1 = part
	weld.C0 = on.part.CFrame:ToObjectSpace(part.CFrame)
	weld.Parent = part
	constraint.Enabled = false
	table.insert(w.riders, { part = part, constraint = constraint, weld = weld })
end
local function dropPiece(piece: any)
	pcall(function()
		piece.constraint.Enabled = true
		piece.weld:Destroy()
	end)
end
local function scan(w: any)
	local model = w.model
	local known = {}
	for i = #w.pieces, 1, -1 do
		local p = w.pieces[i]
		if not p.part.Parent or not p.weld.Parent then
			dropPiece(p)
			table.remove(w.pieces, i)
		else
			known[p.part] = true
		end
	end
	local all = model:GetDescendants()
	for _, d in all do
		if #w.pieces >= ClothPhysics.MAX_RIGID then
			break
		end
		if not known[d] and isLongCloth(d) then
			pcall(addPiece, w, d)
		end
	end
	for i = #w.riders, 1, -1 do
		local r = w.riders[i]
		if not r.part.Parent or not r.weld.Parent or not r.weld.Part0 or not r.weld.Part0.Parent then
			dropPiece(r)
			table.remove(w.riders, i)
		else
			known[r.part] = true
		end
	end
	for _, d in all do
		if RIDES[d.Name] and not known[d] and d:IsA("BasePart") and #w.riders < ClothPhysics.MAX_RIGID then
			pcall(addRider, w, d)
		end
	end
end
function ClothPhysics.wear(model: any): any
	local w = wearers[model]
	if w then
		return w
	end
	w = { model = model, pieces = {}, riders = {}, seed = math.random() * 10, scanAt = -10, swirlUntil = 0, swirlFrom = 0, kick = nil, frame = 0, still = false, sim = nil }
	wearers[model] = w
	scan(w)
	return w
end
function ClothPhysics.unwear(model: any)
	local w = wearers[model]
	if w then
		for _, r in w.riders do
			dropPiece(r)
		end
		for _, p in w.pieces do
			dropPiece(p)
		end
		wearers[model] = nil
	end
end
-- a landing: the cloth flares out (power 0 to 1)
function ClothPhysics.flare(model: any, power: number?)
	local w = wearers[model]
	if w then
		local k = math.clamp(power or 0.5, 0.2, 1.4)
		for _, p in w.pieces do
			p.om += -p.side * 9 * k
		end
		w.kick = Vector3.new(0, 260 * k, 0)
	end
end
-- a dash: out flat at once
function ClothPhysics.snap(model: any)
	local w = wearers[model]
	if w then
		for _, p in w.pieces do
			p.om += -p.side * 12
		end
	end
end
-- an ultimate, the upgraded form: the cloth whirls up round the wearer for `seconds`
function ClothPhysics.swirl(model: any, seconds: number?)
	local w = wearers[model]
	if w then
		w.swirlFrom = w.clock or 0
		w.swirlUntil = (w.clock or 0) + math.clamp(seconds or 0.9, 0.2, 4)
	end
end
local windMod: any = nil
function ClothPhysics.useWind(mod: any)
	windMod = mod
end
local function windAt(pos: Vector3, t: number, model: any): Vector3
	if windMod == nil then
		local ok, m = pcall(function()
			return require((script.Parent :: any).Wind)
		end)
		windMod = if ok and m then m else false
	end
	return if windMod then windMod.at(pos, t, model) else Vector3.zero
end
-- everything hanging as built (far from the camera, or stopping)
local function rest(w: any)
	if w.still then
		return
	end
	w.still = true
	for _, p in w.pieces do
		p.th, p.om, p.ph, p.pom = 0, 0, 0, 0
		pcall(hinge, p)
	end
end
-- one frame of one Hunter's cloth. Returns the env its skinned cloth is stepped with.
function ClothPhysics.stepWearer(w: any, dt: number, t: number): any
	w.clock = t
	local model = w.model
	if t - w.scanAt > 2 then
		w.scanAt = t
		scan(w)
	end
	local root = model:FindFirstChild("HumanoidRootPart")
	local pos, vel = Vector3.zero, Vector3.zero
	if w.sim then
		pos, vel = w.sim.pos or pos, w.sim.vel or vel
	elseif root then
		pcall(function()
			pos = root.CFrame.Position
			vel = root.AssemblyLinearVelocity
		end)
	end
	w.still = false
	dt = math.clamp(dt, 1 / 240, 1 / 15)
	local accel = windAt(pos, t, model) * ClothPhysics.WIND_PUSH - vel * ClothPhysics.AIR
	local swirl = 0
	if t < w.swirlUntil then
		local e = (t - w.swirlFrom) / math.max(0.01, w.swirlUntil - w.swirlFrom)
		swirl = math.sin(math.clamp(e, 0, 1) * math.pi)
	end
	-- (the upgraded form coming on is a swirl too)
	local form = model:GetAttribute("UpForm")
	if form ~= w.form then
		if form ~= nil and w.form == nil and w.formSeen then
			ClothPhysics.swirl(model, 1.2)
		end
		w.form, w.formSeen = form, true
	end
	local env = w.env or {}
	w.env = env
	env.accel, env.swirl, env.centre, env.kick = accel, swirl, pos, w.kick
	w.kick = nil
	local flutter = math.min(1, accel.Magnitude / 80)
	local lean = 0
	for _, p in w.pieces do
		local ok = pcall(function()
			local frame = p.anchor.CFrame * p.c0
			local d = frame:VectorToObjectSpace(accel + ClothPhysics.GRAVITY)
			if d.Magnitude < 1e-3 then
				d = Vector3.new(0, -1, 0)
			end
			d = d.Unit
			local s = p.seed
			local thT = math.atan2(-d.Z, -d.Y) + math.sin(t * 11 + s) * 0.1 * flutter + math.sin(t * 1.6 + s) * 0.012
			local phT = math.atan2(d.X, -d.Y) + math.sin(t * 7.3 + s * 2) * 0.07 * flutter + math.sin(t * 0.9 + s) * 0.02
			if swirl > 0 then
				thT += -p.side * 0.9 * swirl
				phT += math.sin(t * 14 + s) * 0.4 * swirl
			end
			-- (only away from the body, never through it)
			local lo, hi = -ClothPhysics.MAX_SWING, 0.02
			if p.side < 0 then
				lo, hi = -0.02, ClothPhysics.MAX_SWING
			end
			thT = math.clamp(thT, lo, hi)
			phT = math.clamp(phT, -ClothPhysics.MAX_SIDE, ClothPhysics.MAX_SIDE)
			local steps=math.max(1,math.ceil(dt*90))
			local slice=dt/steps
			for _=1,steps do
				p.om += ((thT - p.th) * ClothPhysics.SPRING - p.om * ClothPhysics.DAMP) * slice
				p.pom += ((phT - p.ph) * ClothPhysics.SPRING - p.pom * ClothPhysics.DAMP) * slice
				p.th += p.om * slice
				p.ph += p.pom * slice
			end
			if p.th < lo or p.th > hi then
				p.th = math.clamp(p.th, lo, hi)
				p.om = 0
			end
			if math.abs(p.ph) > ClothPhysics.MAX_SIDE then
				p.ph = math.clamp(p.ph, -ClothPhysics.MAX_SIDE, ClothPhysics.MAX_SIDE)
				p.pom = 0
			end
			hinge(p)
		end)
		if ok then
			lean = math.max(lean, math.abs(p.th))
		end
	end
	w.lean = lean
	return env
end
function ClothPhysics.state(w: any): any
	return { lean = w.lean or 0, pieces = #w.pieces }
end

local sims: { [BasePart]: any } = {}

function ClothPhysics.start()
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local CollectionService = game:GetService("CollectionService")
	local RunService = game:GetService("RunService")
	local Workspace = game:GetService("Workspace")
	local Players = game:GetService("Players")
	-- (the real SmartBone in the game drives the skinned cloth itself; the plain pieces are still ours)
	local smartBone = ReplicatedStorage:FindFirstChild("SmartBone") ~= nil
	local function add(part: Instance)
		if not smartBone and part:IsA("BasePart") and not sims[part] then
			sims[part] = ClothPhysics.add(part)
		end
	end
	for _, p in CollectionService:GetTagged(ClothPhysics.TAG) do
		add(p)
	end
	CollectionService:GetInstanceAddedSignal(ClothPhysics.TAG):Connect(add)
	CollectionService:GetInstanceRemovedSignal(ClothPhysics.TAG):Connect(function(p)
		sims[p :: BasePart] = nil
	end)
	-- every player's Hunter wears its cloth
	local function watch(player: Player)
		local function onChar(ch: Model)
			task.delay(1.5, function()
				if ch.Parent then
					pcall(ClothPhysics.wear, ch)
				end
			end)
		end
		if player.Character then
			onChar(player.Character)
		end
		player.CharacterAdded:Connect(onChar)
		player.CharacterRemoving:Connect(function(ch)
			ClothPhysics.unwear(ch)
		end)
	end
	for _, p in Players:GetPlayers() do
		watch(p)
	end
	Players.PlayerAdded:Connect(watch)
	local t = 0
	RunService.RenderStepped:Connect(function(dt)
		t += dt
		local cam = Workspace.CurrentCamera
		local eye = if cam then cam.CFrame.Position else Vector3.zero
		-- the Hunters: their plain pieces, and the air their skinned cloth feels
		local envOf: { [any]: any } = {}
		for model, w in wearers do
			if not model.Parent then
				ClothPhysics.unwear(model)
				continue
			end
			local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
			local dist = if root then (root.Position - eye).Magnitude else 0
			if dist > ClothPhysics.FAR then
				rest(w)
				continue
			end
			w.frame += 1
			if dist > ClothPhysics.NEAR and w.frame % 2 == 1 then
				envOf[model] = w.env
				continue
			end
			envOf[model] = ClothPhysics.stepWearer(w, if dist > ClothPhysics.NEAR then dt * 2 else dt, t)
		end
		for part, sim in sims do
			if not part.Parent then
				sims[part] = nil
			elseif (part.Position - eye).Magnitude < ClothPhysics.FAR then
				if sim.owner == nil then
					sim.owner = false
					for model in wearers do
						if part:IsDescendantOf(model) then
							sim.owner = model
							break
						end
					end
				end
				ClothPhysics.step(sim, dt, t, if sim.owner then envOf[sim.owner] else nil)
			end
		end
	end)
end

return ClothPhysics
