--[[
	RAID ACTORS (BitLeveling): who stands on the raid's stage, and how they move.

	Everyone here is the game's own model, not the kit's flat figures:
	  RaidActors.hunter(spec)        an R6 Hunter (Hunter/R6Rig) in their class's outfit with their
	                                 weapon in hand. spec = { key, name, look? (an R6 look), class,
	                                 rank, weapon? ({ base, stars, shiny } | false), accessories?,
	                                 civilian?, seed?, hair? }
	  RaidActors.monster(kind, opts) a monster of the bestiary (Hunter/Monsters), animated by the
	                                 live city's own client/MonsterAnim. opts = { scale, hover, key,
	                                 name }
	Both hand back an actor:
	  actor.model, actor.root, actor.kind ("hunter" | "monster"), actor.height, actor.radius
	  actor:put(pos, yaw)            where it stands and which way it looks (yaw 0 looks down -Z)
	  actor:face(point)              turn toward a point
	  actor:go(pos, seconds, done?)  walk or run there (the legs follow)
	  actor:play(clip, opts?)        hunter: "slash" "smash" "thrust" "shot" "throw" "cast" "heal"
	                                 "bash" "punch" "lash" "gust" "guard" "hurt" "cheer" "ready";
	                                 monster: "attack" "cast" "charge" "hurt" "roar"
	  actor:setDown(on)              a Hunter goes to one knee and stays there; a monster sinks
	  actor:update(dt, t)            every frame
	  actor:point(part)              "chest" | "head" | "feet" | "hand" | "top", in the world
	  actor:destroy()

	A Hunter is posed through its six Motor6Ds' Transforms (the rig's own joints; nothing is
	uploaded), a monster through MonsterAnim's poses. Only the root is anchored. Offline (the
	tests, the Blender dump: RaidActors.offline = true) the joints are solved here, so a pose
	can be looked at without the engine.
]]

local RaidActors = {}
RaidActors.offline = false

local V3 = Vector3.new
local IDENT = CFrame.new()

-- ── the game's own modules, found once ──────────────────────────────────────
local mods: any = nil
local function M(): any
	if mods then
		return mods
	end
	mods = {}
	local ok, err = pcall(function()
		local shared = game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")
		local hunter = shared:WaitForChild("Hunter")
		mods.R6Rig = require(hunter:WaitForChild("R6Rig"))
		mods.Looks = require(hunter:WaitForChild("Looks"))
		mods.Monsters = require(hunter:WaitForChild("Monsters"))
		mods.Weapons = require(hunter:WaitForChild("Weapons"))
	end)
	if not ok then
		warn("[RaidActors] " .. tostring(err))
	end
	pcall(function()
		mods.MonsterAnim = require(script.Parent.Parent:FindFirstChild("MonsterAnim"))
	end)
	return mods
end
RaidActors.mods = M

local function ease(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
local function lerp(a: number, b: number, k: number): number
	return a + (b - a) * k
end

-- ── the joints, solved without the engine ───────────────────────────────────
-- (parts are found by a number written on them: offline, one instance can come back as
-- different values, so it can't key a table itself)
local function topology(model: Instance, root: BasePart): any
	local parts: { BasePart } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(parts, d)
			d:SetAttribute("RaidKey", #parts)
		end
	end
	local function key(p: Instance?): number?
		local k = p and p:GetAttribute("RaidKey")
		return if type(k) == "number" then k else nil
	end
	local links: { [number]: any } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("Motor6D") then
			local a, b = key((d :: Motor6D).Part0), key((d :: Motor6D).Part1)
			if a and b then
				links[b] = { parent = a, motor = d, name = (string.gsub(d.Name, "Joint$", "")), raw = d.Name }
			end
		end
	end
	for _, d in model:GetDescendants() do
		if d:IsA("WeldConstraint") then
			local a, b = key((d :: WeldConstraint).Part0), key((d :: WeldConstraint).Part1)
			if a and b and not links[b] then
				links[b] = { parent = a, offset = parts[a].CFrame:ToObjectSpace(parts[b].CFrame) }
			end
		elseif d:IsA("Weld") then
			local a, b = key((d :: Weld).Part0), key((d :: Weld).Part1)
			if a and b and not links[b] then
				links[b] = { parent = a, offset = (d :: Weld).C0 * (d :: Weld).C1:Inverse() }
			end
		end
	end
	local rootKey = key(root)
	local rest: { [number]: CFrame } = {}
	local rootInv = root.CFrame:Inverse()
	for i, p in parts do
		rest[i] = rootInv * p.CFrame
	end
	return { parts = parts, links = links, rootKey = rootKey, rest = rest }
end

-- every part's place from the root's, the joints' Transforms (pose[name]) and the welds
local function solve(topo: any, rootCf: CFrame, pose: { [string]: CFrame }?, extra: ((string) -> CFrame?)?)
	local done: { [number]: CFrame } = {}
	if topo.rootKey then
		done[topo.rootKey] = rootCf
	end
	local guard = 0
	local function resolve(i: number): CFrame
		local have = done[i]
		if have then
			return have
		end
		guard += 1
		local link = topo.links[i]
		local cf
		if link and guard < 100000 then
			done[i] = rootCf * topo.rest[i] -- (a loop of welds stops here)
			local parent = resolve(link.parent)
			if link.motor then
				local tf = (pose and (pose[link.name] or pose[link.raw])) or (extra and (extra(link.name) or extra(link.raw))) or IDENT
				cf = parent * link.motor.C0 * tf * link.motor.C1:Inverse()
			else
				cf = parent * link.offset
			end
		else
			cf = rootCf * topo.rest[i]
		end
		done[i] = cf
		return cf
	end
	for i, p in topo.parts do
		p.CFrame = resolve(i)
	end
end
RaidActors.topology = topology
RaidActors.solve = solve

-- ── size ────────────────────────────────────────────────────────────────────
-- how much room something takes: its height from the floor and its reach from the middle
local function extents(model: Instance, root: BasePart): (number, number, number, number)
	local inv = root.CFrame:Inverse()
	local lo, hi, wide, deep = math.huge, -math.huge, 0, 0
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 0.95 then
			local h = p.Size / 2
			local rel = inv * p.CFrame
			for _, sx in { -1, 1 } do
				for _, sy in { -1, 1 } do
					for _, sz in { -1, 1 } do
						local c = rel * V3(h.X * sx, h.Y * sy, h.Z * sz)
						lo = math.min(lo, c.Y)
						hi = math.max(hi, c.Y)
						wide = math.max(wide, math.abs(c.X))
						deep = math.max(deep, math.abs(c.Z))
					end
				end
			end
		end
	end
	if lo > hi then
		return 5, 1.5, 1.5, -2.5
	end
	-- (the last: how far under the root its lowest point is)
	return hi - lo, wide, deep, lo
end
RaidActors.extents = extents

-- a model made bigger (a boss towers): the engine's own Model:ScaleTo where it works, by hand
-- where it doesn't (offline it does nothing)
local function scaleModel(model: Model, k: number)
	if math.abs(k - 1) < 0.001 then
		return
	end
	local root = model.PrimaryPart :: BasePart
	local probe: BasePart? = nil
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d ~= root then
			probe = d
			break
		end
	end
	local before = if probe then probe.Size.X else 0
	pcall(function()
		model:ScaleTo(k)
	end)
	if probe and math.abs(probe.Size.X - before * k) < 0.001 * math.max(1, before) then
		return
	end
	local rootCf = root.CFrame
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			local rel = rootCf:ToObjectSpace(d.CFrame)
			d.Size = d.Size * k
			d.CFrame = rootCf * (rel + rel.Position * (k - 1))
		elseif d:IsA("Motor6D") or d:IsA("Weld") then
			local j = d :: any
			j.C0 = j.C0 + j.C0.Position * (k - 1)
			j.C1 = j.C1 + j.C1.Position * (k - 1)
		elseif d:IsA("Attachment") then
			local a = d :: Attachment
			a.CFrame = a.CFrame + a.CFrame.Position * (k - 1)
		elseif d:IsA("PointLight") then
			(d :: PointLight).Range = math.min(60, (d :: PointLight).Range * k)
		end
	end
	-- (a WeldConstraint keeps the offset it was made with: make each one look again)
	for _, d in model:GetDescendants() do
		if d:IsA("WeldConstraint") then
			local w = d :: WeldConstraint
			pcall(function()
				w.Enabled = false
				w.Enabled = true
			end)
		end
	end
end
RaidActors.scaleModel = scaleModel

-- ── the actor ───────────────────────────────────────────────────────────────
local Actor = {}
Actor.__index = Actor

function Actor:cframe(): CFrame
	return CFrame.new(self.pos + V3(0, self.rootY + self.lift, 0)) * CFrame.Angles(0, self.yaw, 0)
end

function Actor:place()
	local cf = self:cframe()
	self.root.CFrame = cf
	if RaidActors.offline and self.topo then
		if self.kind == "monster" then
			local rig = self.rig
			solve(self.topo, cf, nil, function(name: string): CFrame?
				local j = rig and rig.joints[name]
				if not j then
					return nil
				end
				local ok, tf = pcall(function()
					return j.Transform
				end)
				return if ok then tf else nil
			end)
		else
			solve(self.topo, cf, self.pose)
		end
	end
end

function Actor:put(pos: Vector3, yaw: number?)
	self.pos = pos
	if yaw then
		self.yaw = yaw
		self.wantYaw = yaw
	end
	self.moving = nil
	self:place()
end

function Actor:yawTo(point: Vector3): number
	local d = point - self.pos
	if math.abs(d.X) < 1e-4 and math.abs(d.Z) < 1e-4 then
		return self.yaw
	end
	-- (yaw 0 looks down -Z; turning left is positive)
	return math.atan2(-d.X, -d.Z)
end
function Actor:face(point: Vector3, now: boolean?)
	self.wantYaw = self:yawTo(point)
	if now then
		self.yaw = self.wantYaw
	end
end

-- walk or run to a point in `seconds`; done() when there
function Actor:go(pos: Vector3, seconds: number, done: (() -> ())?, opts: any?)
	local keepFacing = opts and opts.keepFacing
	self.moving = { from = self.pos, to = pos, t = 0, dur = math.max(0.01, seconds), done = done, arc = opts and opts.arc or 0 }
	if not keepFacing then
		self:face(pos)
	end
end

function Actor:point(which: string?): Vector3
	local p = self.pos + V3(0, self.lift, 0)
	if which == "head" then
		return p + V3(0, self.height * 0.9, 0)
	elseif which == "top" then
		return p + V3(0, self.height + 0.6, 0)
	elseif which == "feet" then
		return self.pos
	elseif which == "hand" then
		-- (out in front of the right shoulder)
		local cf = CFrame.new(p) * CFrame.Angles(0, self.yaw, 0)
		return cf * V3(1.2, self.height * 0.58, -1.6)
	end
	return p + V3(0, self.height * 0.56, 0)
end
-- which way it looks, flat on the ground
function Actor:look(): Vector3
	return V3(-math.sin(self.yaw), 0, -math.cos(self.yaw))
end

function Actor:setDown(on: boolean)
	self.down = on
end

function Actor:destroy()
	self.dead = true
	if self.model then
		self.model:Destroy()
		self.model = nil
	end
end

-- ── a Hunter's poses ────────────────────────────────────────────────────────
-- A pose is numbers (radians): each arm { fwd, out, yaw }, each leg { fwd, out }, the torso
-- { lean, turn, roll, dy, dz }, the head { nod, turn }. Turned into the six joints' Transforms.
local function armR(a: any): CFrame
	return CFrame.Angles(0, a[3] or 0, 0) * CFrame.Angles(0, 0, a[1] or 0) * CFrame.Angles(-(a[2] or 0), 0, 0)
end
local function armL(a: any): CFrame
	return CFrame.Angles(0, -(a[3] or 0), 0) * CFrame.Angles(0, 0, -(a[1] or 0)) * CFrame.Angles(-(a[2] or 0), 0, 0)
end
local function legR(a: any): CFrame
	return CFrame.Angles(0, 0, a[1] or 0) * CFrame.Angles(-(a[2] or 0), 0, 0)
end
local function legL(a: any): CFrame
	return CFrame.Angles(0, 0, -(a[1] or 0)) * CFrame.Angles(-(a[2] or 0), 0, 0)
end
local function torsoCf(a: any): CFrame
	return CFrame.new(0, a[5] or 0, a[4] or 0) * CFrame.Angles(a[1] or 0, a[3] or 0, a[2] or 0)
end
local function headCf(a: any): CFrame
	return CFrame.Angles(a[1] or 0, 0, a[2] or 0)
end

local ZERO = { rs = { 0, 0, 0 }, ls = { 0, 0, 0 }, rh = { 0, 0 }, lh = { 0, 0 }, torso = { 0, 0, 0, 0, 0 }, head = { 0, 0 } }
local function blend(a: any, b: any, k: number): any
	local out = {}
	for name, list in ZERO do
		local pa, pb = a[name] or list, b[name] or a[name] or list
		local o = {}
		for i = 1, #list do
			o[i] = lerp(pa[i] or 0, pb[i] or 0, k)
		end
		out[name] = o
	end
	return out
end
local function add(a: any, b: any): any
	local out = {}
	for name, list in ZERO do
		local pa, pb = a[name] or list, b[name] or list
		local o = {}
		for i = 1, #list do
			o[i] = (pa[i] or 0) + (pb[i] or 0)
		end
		out[name] = o
	end
	return out
end

-- how each kind of weapon is carried while its Hunter waits for an opening
local STANCE: { [string]: any } = {
	slash = { rs = { 0.5, 0.18, 0.1 }, ls = { -0.12, 0.2, 0 }, rh = { -0.16, 0.06 }, lh = { 0.2, 0.06 }, torso = { 0.08, -0.22, 0, 0, 0 }, head = { 0, 0.2 } },
	smash = { rs = { 0.7, 0.12, 0.15 }, ls = { 0.6, 0.1, 0.3 }, rh = { -0.2, 0.08 }, lh = { 0.24, 0.08 }, torso = { 0.12, -0.16, 0, 0, 0 }, head = { 0, 0.14 } },
	thrust = { rs = { 0.95, 0.1, 0.2 }, ls = { 0.7, 0.05, 0.35 }, rh = { -0.24, 0.05 }, lh = { 0.3, 0.05 }, torso = { 0.14, -0.3, 0, 0, 0 }, head = { 0, 0.28 } },
	shot = { rs = { 0.5, 0.1, 0.5 }, ls = { 1.35, 0.05, 0 }, rh = { -0.1, 0.07 }, lh = { 0.12, 0.07 }, torso = { 0, 0.5, 0, 0, 0 }, head = { 0, -0.46 } },
	throw = { rs = { 0.3, 0.3, 0 }, ls = { 0.5, 0.2, 0.2 }, rh = { -0.18, 0.06 }, lh = { 0.22, 0.06 }, torso = { 0.06, -0.3, 0, 0, 0 }, head = { 0, 0.28 } },
	spell = { rs = { 0.62, 0.22, 0 }, ls = { 0.3, 0.42, 0 }, rh = { -0.08, 0.05 }, lh = { 0.1, 0.05 }, torso = { 0, -0.08, 0, 0, 0 }, head = { -0.04, 0.06 } },
	heal = { rs = { 0.8, 0.2, 0 }, ls = { 0.25, 0.3, 0 }, rh = { -0.06, 0.04 }, lh = { 0.08, 0.04 }, torso = { -0.03, 0, 0, 0, 0 }, head = { -0.06, 0 } },
	bash = { rs = { 0.75, -0.05, 0.42 }, ls = { 0.3, 0.2, 0 }, rh = { -0.26, 0.1 }, lh = { 0.3, 0.1 }, torso = { 0.16, 0.2, 0, -0.1, 0 }, head = { 0.04, -0.16 } },
	punch = { rs = { 1.15, 0.1, 0.4 }, ls = { 1.3, 0.1, 0.35 }, rh = { -0.2, 0.08 }, lh = { 0.26, 0.08 }, torso = { 0.12, -0.24, 0, 0, 0 }, head = { 0.04, 0.22 } },
	lash = { rs = { 0.35, 0.5, 0 }, ls = { 0.2, 0.25, 0 }, rh = { -0.16, 0.06 }, lh = { 0.2, 0.06 }, torso = { 0.04, -0.2, 0, 0, 0 }, head = { 0, 0.18 } },
	gust = { rs = { 0.9, 0.3, 0 }, ls = { 0.2, 0.3, 0 }, rh = { -0.12, 0.05 }, lh = { 0.14, 0.05 }, torso = { 0, -0.18, 0, 0, 0 }, head = { 0, 0.16 } },
	none = { rs = { 0.5, 0.1, 0.3 }, ls = { 0.6, 0.1, 0.3 }, rh = { -0.14, 0.05 }, lh = { 0.18, 0.05 }, torso = { 0.06, -0.14, 0, 0, 0 }, head = { 0, 0.12 } },
}
RaidActors.STANCE = STANCE

-- a clip: its length, and what the body does at each moment of it (k 0..1) on top of standing
-- ready. hit: the moment (0..1) the blow lands.
local function key3(k: number, a: number, b: number): (number, number)
	-- wind (0..a): how wound up; swing (a..b): how far through; after b: settling back
	if k < a then
		return ease(k / a), 0
	elseif k < b then
		return 1, ease((k - a) / (b - a))
	end
	return 1 - ease((k - b) / (1 - b)), 1
end
local CLIPS: { [string]: any } = {}
CLIPS.slash = { dur = 0.62, hit = 0.44, pose = function(k)
	local w, s = key3(k, 0.3, 0.46)
	return { rs = { lerp(1.9 * w, -0.35 * w, s), 0.2 * w, lerp(-0.5 * w, 0.9 * w, s) }, ls = { -0.4 * w, 0.3 * w, 0 }, torso = { lerp(-0.08 * w, 0.32 * w, s), lerp(-0.5 * w, 0.62 * w, s), 0, 0, lerp(0, -0.5 * w, s) }, rh = { lerp(0, -0.3 * w, s), 0 }, lh = { lerp(0, 0.5 * w, s), 0 }, head = { 0, lerp(0.3 * w, -0.4 * w, s) } }
end }
-- (a second cut the other way: the back half of a combo)
CLIPS.slash2 = { dur = 0.56, hit = 0.42, pose = function(k)
	local w, s = key3(k, 0.28, 0.46)
	return { rs = { lerp(0.5 * w, 1.1 * w, s), lerp(-0.2 * w, 0.6 * w, s), lerp(1.2 * w, -0.9 * w, s) }, ls = { -0.3 * w, 0.3 * w, 0 }, torso = { 0.2 * w, lerp(0.7 * w, -0.6 * w, s), 0, 0, -0.3 * w }, rh = { 0.3 * w, 0 }, lh = { -0.2 * w, 0 }, head = { 0, lerp(-0.4 * w, 0.3 * w, s) } }
end }
CLIPS.smash = { dur = 0.8, hit = 0.52, pose = function(k)
	local w, s = key3(k, 0.38, 0.54)
	return { rs = { lerp(2.1 * w, -0.5 * w, s), 0.05, 0 }, ls = { lerp(1.6 * w, -0.2 * w, s), 0.05, lerp(0.2, 0.3, s) * w }, torso = { lerp(-0.3 * w, 0.6 * w, s), 0, 0, 0, lerp(0.2 * w, -0.7 * w, s) }, rh = { lerp(0.2 * w, -0.4 * w, s), 0.08 * w }, lh = { lerp(-0.2 * w, 0.6 * w, s), 0.08 * w }, head = { lerp(-0.3 * w, 0.25 * w, s), 0 } }
end }
CLIPS.thrust = { dur = 0.5, hit = 0.4, pose = function(k)
	local w, s = key3(k, 0.26, 0.42)
	return { rs = { lerp(-0.6 * w, 0.62 * w, s), 0, lerp(0.3 * w, -0.2 * w, s) }, ls = { lerp(-0.3 * w, 0.5 * w, s), 0, 0 }, torso = { lerp(-0.1 * w, 0.4 * w, s), lerp(-0.4 * w, 0.4 * w, s), 0, -0.25 * w * s, lerp(0.4 * w, -1.2 * w, s) }, rh = { lerp(0.1 * w, -0.6 * w, s), 0 }, lh = { lerp(-0.1 * w, 0.75 * w, s), 0 }, head = { -0.1 * w * s, 0 } }
end }
CLIPS.shot = { dur = 0.7, hit = 0.6, pose = function(k)
	local w, s = key3(k, 0.5, 0.62)
	return { rs = { 0.75 * w, lerp(0, -0.25 * w, s), lerp(0.9 * w, 0.2 * w, s) }, ls = { 0.2 * w, 0, 0 }, torso = { -0.06 * w, 0.22 * w, 0, 0, 0 }, head = { 0, -0.2 * w } }
end }
CLIPS.throw = { dur = 0.56, hit = 0.44, pose = function(k)
	local w, s = key3(k, 0.3, 0.46)
	return { rs = { lerp(2.3 * w, 0.4 * w, s), 0.3 * w, 0 }, ls = { 0.4 * w, 0.2 * w, 0 }, torso = { lerp(-0.2 * w, 0.4 * w, s), lerp(-0.5 * w, 0.5 * w, s), 0, 0, -0.2 * w * s }, lh = { 0.4 * w * s, 0 }, head = { 0, 0.1 * w } }
end }
CLIPS.cast = { dur = 0.9, hit = 0.6, pose = function(k)
	local w, s = key3(k, 0.46, 0.62)
	return { rs = { lerp(1.3 * w, 0.6 * w, s), lerp(0.4 * w, 0, s), 0 }, ls = { lerp(1.0 * w, 1.2 * w, s), lerp(0.7 * w, 0.1 * w, s), 0 }, torso = { lerp(-0.14 * w, 0.2 * w, s), 0, 0, lerp(0.14 * w, -0.1 * w, s), 0 }, head = { lerp(-0.25 * w, 0.05 * w, s), 0 }, rh = { -0.1 * w, 0.1 * w }, lh = { 0.1 * w, 0.1 * w } }
end }
CLIPS.heal = { dur = 1.0, hit = 0.5, pose = function(k)
	local w = math.sin(math.clamp(k, 0, 1) * math.pi)
	return { rs = { 1.5 * w, 0.3 * w, 0 }, ls = { 1.8 * w, 0.5 * w, 0 }, torso = { -0.12 * w, 0, 0, 0.12 * w, 0 }, head = { -0.4 * w, 0 } }
end }
CLIPS.bash = { dur = 0.6, hit = 0.42, pose = function(k)
	local w, s = key3(k, 0.3, 0.44)
	return { rs = { lerp(-0.3 * w, 0.75 * w, s), 0, lerp(0.2 * w, -0.2 * w, s) }, ls = { -0.4 * w, 0.3 * w, 0 }, torso = { lerp(-0.1 * w, 0.4 * w, s), lerp(-0.3 * w, 0.3 * w, s), 0, -0.3 * w * s, lerp(0.3 * w, -1.1 * w, s) }, rh = { -0.5 * w * s, 0 }, lh = { 0.7 * w * s, 0 } }
end }
CLIPS.punch = { dur = 0.6, hit = 0.34, pose = function(k)
	-- two blows: right, then left
	local a = math.sin(math.clamp(k / 0.5, 0, 1) * math.pi)
	local b = math.sin(math.clamp((k - 0.4) / 0.6, 0, 1) * math.pi)
	return { rs = { 0.5 * a, 0, -0.3 * a }, ls = { 0.4 * b, 0, -0.3 * b }, torso = { 0.14 * (a + b), 0.4 * a - 0.5 * b, 0, -0.1 * (a + b), -0.5 * (a + b) }, rh = { -0.3 * a, 0 }, lh = { 0.4 * b, 0 } }
end }
CLIPS.lash = { dur = 0.7, hit = 0.5, pose = function(k)
	local w, s = key3(k, 0.36, 0.52)
	return { rs = { lerp(1.6 * w, 0.2 * w, s), lerp(0.6 * w, -0.2 * w, s), lerp(-0.6 * w, 0.8 * w, s) }, torso = { 0.1 * w, lerp(-0.6 * w, 0.6 * w, s), 0, 0, 0 }, head = { 0, lerp(0.3 * w, -0.3 * w, s) } }
end }
CLIPS.gust = { dur = 0.7, hit = 0.46, pose = function(k)
	local w, s = key3(k, 0.32, 0.48)
	return { rs = { 0.4 * w, lerp(0.9 * w, -0.3 * w, s), lerp(-0.9 * w, 1.0 * w, s) }, torso = { 0.06 * w, lerp(-0.5 * w, 0.5 * w, s), 0, 0, 0 } }
end }
CLIPS.guard = { dur = 1.2, hit = 0.2, pose = function(k)
	local w = math.sin(math.clamp(k, 0, 1) ^ 0.45 * math.pi)
	return { rs = { 0.75 * w, -0.1 * w, 0.75 * w }, ls = { 0.95 * w, -0.1 * w, 0.75 * w }, torso = { 0.22 * w, 0, 0, -0.4 * w, 0.2 * w }, rh = { -0.35 * w, 0.14 * w }, lh = { 0.4 * w, 0.14 * w }, head = { 0.2 * w, 0 } }
end }
CLIPS.hurt = { dur = 0.5, hit = 0, pose = function(k)
	local w = math.sin(math.clamp(k, 0, 1) ^ 0.5 * math.pi)
	return { rs = { -0.5 * w, 0.5 * w, 0 }, ls = { -0.4 * w, 0.6 * w, 0 }, torso = { -0.35 * w, 0.2 * w, 0.12 * w, 0, 0.5 * w }, head = { -0.4 * w, 0.2 * w }, rh = { 0.3 * w, 0 }, lh = { -0.2 * w, 0 } }
end }
CLIPS.cheer = { dur = 1.6, hit = 0.3, pose = function(k)
	local w = math.sin(math.clamp(k, 0, 1) ^ 0.4 * math.pi)
	return { rs = { 2.5 * w, 0.2 * w, 0 }, ls = { 0.3 * w, 0.3 * w, 0 }, torso = { -0.14 * w, 0, 0, 0.3 * w * math.abs(math.sin(k * 9)), 0 }, head = { -0.3 * w, 0 } }
end }
CLIPS.drink = { dur = 1.1, hit = 0.5, pose = function(k)
	local w = math.sin(math.clamp(k, 0, 1) ^ 0.6 * math.pi)
	return { ls = { 2.2 * w, 0.1 * w, 0.5 * w }, rs = { -0.2 * w, 0.2 * w, 0 }, torso = { -0.2 * w, 0, 0, 0, 0 }, head = { -0.5 * w, 0 } }
end }
RaidActors.CLIPS = CLIPS

-- kneeling, hurt and out of the fight (never worse than that: nothing here is gore)
local DOWN = { rs = { 0.5, 0.2, 0.3 }, ls = { 0.1, 0.4, 0 }, rh = { 1.2, 0.05 }, lh = { -1.2, 0.05 }, torso = { 0.42, 0.1, 0.05, -1.3, 0 }, head = { 0.45, 0 } }

local function hunterUpdate(self: any, dt: number, t: number)
	-- where it is
	local stride = 0
	if self.moving then
		local m = self.moving
		m.t += dt
		local k = math.clamp(m.t / m.dur, 0, 1)
		local e = ease(k)
		local before = self.pos
		self.pos = m.from:Lerp(m.to, e) + V3(0, math.sin(k * math.pi) * m.arc, 0)
		local step = (self.pos - before).Magnitude
		stride = if dt > 0 then step / dt else 0
		if k >= 1 then
			self.moving = nil
			if m.done then
				task.spawn(m.done)
			end
		end
	end
	local dy = (self.wantYaw - self.yaw + math.pi) % (2 * math.pi) - math.pi
	self.yaw += dy * math.min(1, dt * 12)
	self.speed += (stride - self.speed) * math.min(1, dt * 10)

	-- what the body does
	local pose = self.stance
	-- breathing, the weapon's weight
	local b = math.sin(t * 1.8 + self.seed)
	pose = add(pose, { rs = { 0.03 * b, 0, 0 }, ls = { -0.025 * b, 0, 0 }, torso = { 0.012 * b, 0, 0, 0.03 * b, 0 }, head = { -0.01 * b, 0.03 * math.sin(t * 0.6 + self.seed) } })
	-- the legs when it moves
	local moving = math.clamp(self.speed / 9, 0, 1)
	if moving > 0.02 then
		self.phase += dt * (5 + self.speed * 0.42)
		local s = math.sin(self.phase)
		local amp = 0.75 * moving
		-- (the stance's own planted feet give way to the stride)
		pose = add(pose, { rh = { s * amp - (pose.rh[1] or 0) * moving, 0 }, lh = { -s * amp - (pose.lh[1] or 0) * moving, 0 }, ls = { s * amp * 0.5, 0, 0 }, rs = { -s * amp * 0.25, 0, 0 }, torso = { 0.16 * moving, 0, 0, math.abs(math.cos(self.phase)) * 0.16, 0 } })
	end
	-- a clip, over that
	local clip = self.clip
	if clip then
		clip.t += dt
		local k = clip.t / clip.def.dur
		if k >= 1 then
			self.clip = nil
			if clip.done then
				task.spawn(clip.done)
			end
		else
			pose = add(pose, clip.def.pose(k))
			if clip.onHit and not clip.fired and k >= clip.def.hit then
				clip.fired = true
				task.spawn(clip.onHit)
			end
		end
	end
	-- down
	local want = if self.down then 1 else 0
	self.downK += (want - self.downK) * math.min(1, dt * 5)
	if self.downK > 0.01 then
		pose = blend(pose, DOWN, ease(self.downK))
	end
	-- the body leans from the hips, not from its middle: the legs stay under it
	local lean = pose.torso[1] or 0
	if lean ~= 0 then
		pose = add(pose, { rh = { lean, 0 }, lh = { lean, 0 }, torso = { 0, 0, 0, -(1 - math.cos(lean)), -math.sin(lean) } })
	end
	local out = self.pose
	out["Right Shoulder"] = armR(pose.rs)
	out["Left Shoulder"] = armL(pose.ls)
	out["Right Hip"] = legR(pose.rh)
	out["Left Hip"] = legL(pose.lh)
	out.RootJoint = torsoCf(pose.torso)
	out.Neck = headCf(pose.head)
	for name, joint in self.joints do
		local cf = out[name]
		if cf then
			joint.Transform = cf
		end
	end
	self:place()
end

-- play a clip. opts: { onHit = fn (when the blow lands), done = fn }
local function hunterPlay(self: any, name: string, opts: any?): number
	local def = CLIPS[name] or CLIPS[self.style] or CLIPS.slash
	if name == "ready" then
		self.clip = nil
		return 0
	end
	self.clip = { def = def, t = 0, onHit = opts and opts.onHit, done = opts and opts.done, fired = false }
	return def.dur
end

-- the look a Hunter of a class wears at a rank (their class's own outfit), with a face of
-- their own from a seed
function RaidActors.classLook(class: string?, rank: number?, seedText: any): any
	local Looks = M().Looks
	if not Looks then
		return nil
	end
	local s = 7
	local text = tostring(seedText or class or "hunter")
	for i = 1, #text do
		s = (s * 31 + string.byte(text, i)) % 2147483646
	end
	s += 1
	local function rand(a: number, b: number): number
		s = (s * 48271) % 2147483647
		return a + (s % math.max(1, b - a + 1))
	end
	local id = if class and Looks.find("CLASSES", class) then class else "fighter"
	local base = Looks.random(rand, { class = id })
	local preset = Looks.classPreset(id, rank or 1)
	local look = if preset then Looks.applyPreset(base, preset) else base
	return Looks.clean(look)
end

-- a weapon a Hunter of a class would carry at a rank (the game's own list), when the life
-- doesn't say which
function RaidActors.classWeapon(class: string?, rank: number?, seedText: any): any
	local Weapons = M().Weapons
	if not Weapons then
		return nil
	end
	local want = math.clamp(rank or 1, 1, 6)
	local pool = {}
	for _, w in Weapons.list do
		if w.class == (class or "fighter") and w.grade == want then
			table.insert(pool, w)
		end
	end
	if #pool == 0 then
		for _, w in Weapons.list do
			if w.class == (class or "fighter") and w.grade <= want then
				table.insert(pool, w)
			end
		end
	end
	if #pool == 0 then
		return nil
	end
	local h = 0
	local text = tostring(seedText or class)
	for i = 1, #text do
		h = (h * 31 + string.byte(text, i)) % 1000003
	end
	return { base = pool[h % #pool + 1].id, stars = 1, shiny = false }
end

function RaidActors.hunter(spec: any): any
	local m = M()
	if not (m.R6Rig and m.Looks) then
		return nil
	end
	local look = spec.look
	if type(look) ~= "table" then
		look = RaidActors.classLook(spec.class, spec.rank, spec.seed or spec.key or spec.name)
	end
	local weapon = spec.weapon
	if weapon == nil and not spec.civilian then
		weapon = RaidActors.classWeapon(spec.class, spec.rank, spec.seed or spec.key or spec.name)
	end
	local hair = spec.hair
	if hair == nil then
		pcall(function()
			local cache = game:GetService("ReplicatedStorage"):FindFirstChild("HunterHairCache")
			local h = cache and cache:FindFirstChild(tostring(look.hair))
			hair = h and h:Clone() or nil
		end)
	end
	local model = m.R6Rig.build(look, { name = spec.name or "Hunter", npc = true, hair = hair, weapon = weapon or false, rank = spec.rank, accessories = spec.accessories, civilian = spec.civilian == true })
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	root.Anchored = true
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then
		pcall(function()
			hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		end)
	end
	local torso = model:FindFirstChild("Torso")
	local joints = {}
	for _, name in { "Right Shoulder", "Left Shoulder", "Right Hip", "Left Hip", "Neck" } do
		local j = torso and torso:FindFirstChild(name)
		if j and j:IsA("Motor6D") then
			joints[name] = j
		end
	end
	local rj = root:FindFirstChild("RootJoint")
	if rj and rj:IsA("Motor6D") then
		joints.RootJoint = rj
	end
	local style = "none"
	pcall(function()
		local s = model:GetAttribute("WeaponStyle")
		if type(s) == "string" and STANCE[s] then
			style = s
		end
	end)
	local self = setmetatable({
		kind = "hunter",
		key = spec.key,
		name = spec.name,
		class = spec.class,
		rank = spec.rank,
		me = spec.me == true,
		model = model,
		root = root,
		joints = joints,
		pose = {},
		style = style,
		stance = STANCE[style] or STANCE.none,
		element = model:GetAttribute("WeaponElement") or "none",
		family = model:GetAttribute("WeaponFamily"),
		pos = V3(0, 0, 0),
		yaw = 0,
		wantYaw = 0,
		rootY = 3,
		lift = 0,
		height = 5.4,
		radius = 1.6,
		speed = 0,
		phase = 0,
		seed = (#tostring(spec.key or spec.name or "")) * 1.7,
		downK = 0,
		down = false,
	}, Actor)
	self.update = hunterUpdate
	self.play = hunterPlay
	if RaidActors.offline then
		self.topo = topology(model, root)
	end
	return self
end

-- ── a monster ───────────────────────────────────────────────────────────────
local function monsterUpdate(self: any, dt: number, t: number)
	if self.moving then
		local m = self.moving
		m.t += dt
		local k = math.clamp(m.t / m.dur, 0, 1)
		self.pos = m.from:Lerp(m.to, ease(k)) + V3(0, math.sin(k * math.pi) * m.arc, 0)
		if k >= 1 then
			self.moving = nil
			if m.done then
				task.spawn(m.done)
			end
		end
	end
	local dy = (self.wantYaw - self.yaw + math.pi) % (2 * math.pi) - math.pi
	self.yaw += dy * math.min(1, dt * (if self.height > 14 then 5 else 9))
	-- it sinks when it's beaten (its own way of going: the mana lets go after)
	local want = if self.down then 1 else 0
	self.downK += (want - self.downK) * math.min(1, dt * 2.5)
	self.lift = self.hover * (1 - self.downK) + math.sin(t * 1.3 + self.seed) * (if self.hover > 0 then 0.35 else 0) - self.downK * self.height * 0.12
	self.root.CFrame = self:cframe()
	if self.rig and self.anim then
		local ok, err = pcall(self.anim.animate, self.rig, dt, t)
		if not ok and not self.warned then
			self.warned = true
			warn("[RaidActors] " .. tostring(err))
		end
	end
	if RaidActors.offline then
		self:place()
	end
end

local function bump(model: Instance, name: string)
	local v = model:GetAttribute(name)
	model:SetAttribute(name, (if type(v) == "number" then v else 0) + 1)
end

-- what a monster does: an attack in its own style, a wind-up, a flinch
local function monsterPlay(self: any, name: string, opts: any?): number
	local model = self.model
	local heavy = self.rig and (self.rig.gait == "stomp" or self.rig.gait == "golem")
	local dur = if heavy then 0.75 else 0.55
	if name == "attack" then
		bump(model, "Attacking")
		if opts and opts.onHit then
			task.delay(dur * 0.5, opts.onHit)
		end
	elseif name == "cast" or name == "roar" then
		model:SetAttribute("Casting", "raid")
		dur = (opts and opts.hold) or 0.9
		task.delay(dur, function()
			if self.model then
				self.model:SetAttribute("Casting", "")
			end
		end)
		if opts and opts.onHit then
			task.delay(dur * 0.8, opts.onHit)
		end
	elseif name == "charge" then
		model:SetAttribute("Charging", "raid")
		dur = (opts and opts.hold) or 0.7
		task.delay(dur, function()
			if self.model then
				self.model:SetAttribute("Charging", "")
			end
		end)
		if opts and opts.onHit then
			task.delay(dur, opts.onHit)
		end
	elseif name == "hurt" then
		-- (MonsterAnim flinches when the Humanoid's Health drops: a point of it is enough)
		local hum = self.hum
		if hum then
			pcall(function()
				hum.Health = math.max(1, hum.Health - 1)
				if hum.Health <= 2 then
					hum.Health = hum.MaxHealth
				end
			end)
		end
		dur = 0.28
	end
	return dur
end

-- opts: { scale | tall (studs), hover, key, name }
function RaidActors.monster(kind: string, opts: any?): any
	opts = opts or {}
	local m = M()
	if not m.Monsters then
		return nil
	end
	local def = m.Monsters.DEFS[kind]
	if not def then
		return nil
	end
	local model, hum = m.Monsters.build(kind)
	local root = model.PrimaryPart :: BasePart
	local scale = opts.scale or 1
	if opts.tall then
		-- (asked for by how tall it stands, in studs: a boss towers whatever its kind's own size)
		local natural = extents(model, root)
		scale = math.clamp(opts.tall / math.max(0.5, natural), 0.3, 6)
	end
	scaleModel(model, scale)
	pcall(function()
		model:SetAttribute("Size", (def.size or 1) * scale)
		hum.HipHeight = hum.HipHeight * scale
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		hum.MaxHealth = 1000
		hum.Health = 1000
	end)
	root.Anchored = true
	local height, wide, deep, lo = extents(model, root)
	local rootY = -lo
	local rig = nil
	if m.MonsterAnim then
		local ok, r = pcall(m.MonsterAnim.rig, model)
		rig = if ok then r else nil
	end
	local self = setmetatable({
		kind = "monster",
		monster = kind,
		def = def,
		key = opts.key,
		name = opts.name or def.name,
		family = def.family,
		model = model,
		root = root,
		hum = hum,
		rig = rig,
		anim = m.MonsterAnim,
		scale = scale,
		pos = V3(0, 0, 0),
		yaw = 0,
		wantYaw = 0,
		rootY = rootY,
		hover = opts.hover or 0,
		lift = opts.hover or 0,
		height = height,
		radius = math.max(wide, math.min(deep, wide * 1.6)),
		wide = wide,
		deep = deep,
		seed = (#kind) * 1.3,
		downK = 0,
		down = false,
		pose = {},
	}, Actor)
	self.update = monsterUpdate
	self.play = monsterPlay
	if RaidActors.offline then
		self.topo = topology(model, root)
	end
	return self
end

-- its mood: the glow goes hot (a boss past a phase)
function RaidActors.enrage(actor: any, on: boolean)
	if actor and actor.model then
		actor.model:SetAttribute("Enraged", on)
	end
end

-- the visible parts of an actor (for a dissolve, a flash)
function RaidActors.partsOf(actor: any): { BasePart }
	local out = {}
	if actor and actor.model then
		for _, d in actor.model:GetDescendants() do
			if d:IsA("BasePart") and d.Transparency < 0.95 then
				table.insert(out, d)
			end
		end
	end
	return out
end

return RaidActors
