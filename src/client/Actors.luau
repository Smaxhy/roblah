--[[
	ACTORS (BitLeveling): people and monsters for a filmed scene, built and moved on this client alone
	(client/OpeningCutscene, client/TitleStage, the scenes in client/Cinematics that need extras).

	They are the game's own bodies: Hunter/R6Rig's rigs (R6, its six joints), Hunter/Monsters' models.
	The root is anchored and every limb hangs on its joint, so a pose is only turns of the joints (C0,
	as client/PlayerAnim turns them, whose stances, blows and weapon grips these are) and a move is
	only the root's CFrame. Nothing here has a Humanoid that thinks, collides or is sent anywhere.

		local a = Actors.person(parent, { name, preset?, look?, weapon?, rank?, class?, civilian?, scale?, accessories? })
		local m = Actors.monster(parent, "dire_wolf")      m:hold({ Jaw = CFrame, ... }, rate?)
		                                  (o: { id = one of its bodies, scale = how many times its size,
		                                  dress = function(model) a look laid over it before it is dressed })
		a:place(groundCFrame)             stand there, facing its -Z
		a:pose(pose, rate?)               ease to a pose (Actors.POSES, PlayerAnim.stancePose(...), a function(t))
		a:snap(pose)                      the same, at once
		a:walk(to, seconds, { run?, ease?, after? })
		a:face(point, rate?)
		a:look(point?)                    the head follows a point (nil: ahead)
		a:sheathe(on)
		a:step(dt)                        every frame
		a:hide() / a:show() / a:destroy()     hidden, it waits in the wings (Actors.wings), where its
		                                  clothes go on being made: shown, it's whole
		a:whole() -> boolean, string?     a complete R6 body, held by its joints; and why not
		a.ground (CFrame), a:head(), a:chest(), a:hand()       where it is now
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Actors = {}
Actors.__index = Actors

local V = Vector3.new
local rad = math.rad

-- ── what they're made of (found once) ───────────────────────────────────────
local mods: { [string]: any } = {}
local function hunter(name: string): any
	if mods[name] == nil then
		local ok, m = pcall(function()
			local shared = ReplicatedStorage:FindFirstChild("LifeSim") or ReplicatedStorage:WaitForChild("LifeSim", 10)
			return require((shared :: any):WaitForChild("Hunter", 10):WaitForChild(name, 10))
		end)
		if not ok then
			return nil -- (asked again next time: it may still be on its way)
		end
		mods[name] = m
	end
	return mods[name]
end
local function client(name: string): any
	local key = "client/" .. name
	if mods[key] == nil then
		local ok, m = pcall(function()
			return require((script.Parent :: any):FindFirstChild(name))
		end)
		mods[key] = if ok and m then m else false
	end
	return mods[key] or nil
end

-- ── poses: PlayerAnim's own form (degrees on the body's terms), mostly out of a fight ───────────
-- (root = lean, twist, roll, drop, push; neck = nod, turn, tilt; ra/la = fwd, out, twist; rl/ll)
local POSES: { [string]: any } = {
	stand = { root = { 0, 0, 0 }, ra = { 4, 7, 0 }, la = { 4, 7, 0 }, rl = { -2, 4 }, ll = { 3, 4 } },
	ease = { root = { -2, 8, 0 }, neck = { 0, -8, 0 }, ra = { 2, 9, 0 }, la = { 8, 7, 0 }, rl = { 4, 6 }, ll = { -4, 6 } },
	proud = { root = { -4, 0, 0 }, neck = { -4, 0, 0 }, ra = { -4, 14, 0 }, la = { -4, 14, 0 }, rl = { 0, 8 }, ll = { 0, 8 } },
	-- at rest: arms close, one a little forward, the weight on one leg
	relax = { root = { -2, 7, 0 }, neck = { 0, -6, 2 }, ra = { -5, 1, 0 }, la = { 11, 0, 0 }, rl = { 5, 5 }, ll = { -4, 3 } },
	-- a child holding its own scarf, shoulders up, looking up
	huddle = { root = { 5, 0, 0 }, neck = { -20, 0, 4 }, ra = { 58, -34, 0 }, la = { 52, -36, 0 }, rl = { 3, 2 }, ll = { -4, 2 } },
	flinch = { root = { -16, 10, 0, 0.1 }, neck = { 12, -6, 0 }, ra = { 96, -30, 0 }, la = { 88, -34, 0 }, rl = { 20, 4 }, ll = { -20, 4 } },
	wonder = { root = { -3, 0, 0 }, neck = { -24, 0, 0 }, ra = { 14, 6, 0 }, la = { 12, 6, 0 }, rl = { 3, 3 }, ll = { -4, 3 } },
	-- the landing of someone who came down in light: low, one fist to the ground
	land = { root = { 40, -10, 0, 1.05 }, neck = { 16, 8, 0 }, ra = { 74, 4, 0 }, la = { -34, 26, 0 }, rl = { 58, 8 }, ll = { -52, 10 } },
	-- half turned, looking back over the shoulder
	back = { root = { 0, 34, 0 }, neck = { 6, 50, 0 }, ra = { 6, 12, 0 }, la = { 16, 10, 0 }, rl = { 8, 5 }, ll = { -8, 5 } },
	-- bent down to a child's height, a hand held out
	bend = { root = { 30, 0, 0, 0.1 }, neck = { 4, 0, 0 }, ra = { 74, 2, 0 }, la = { -14, 18, 0 }, rl = { 16, 6 }, ll = { -22, 6 } },
	brace = { root = { 20, 12, 0, 0.25 }, neck = { -8, -12, 0 }, ra = { -18, 22, 0 }, la = { 84, -22, 0 }, rl = { -42, 9 }, ll = { 34, 7 } },
	recoil = { root = { -14, 0, 0 }, neck = { -16, 0, 0 }, ra = { -18, 30, 0 }, la = { -18, 30, 0 }, rl = { 10, 8 }, ll = { -10, 8 } },
	lean = { root = { -8, 0, 0 }, neck = { 8, 0, 0 }, ra = { 30, -14, 0 }, la = { 30, -14, 0 }, rl = { 14, 3 }, ll = { 6, 3 } },
	point = { root = { 0, -12, 0 }, neck = { -4, 10, 0 }, ra = { 104, 4, 0 }, la = { 4, 8, 0 }, rl = { 4, 4 }, ll = { -4, 4 } },
	wave = { root = { 0, 0, 0 }, neck = { -6, 0, 6 }, ra = { 168, 16, 0 }, la = { 4, 8, 0 }, rl = { 2, 4 }, ll = { -2, 4 } },
	sit = { root = { -4, 0, 0, 0 }, neck = { 2, 0, 0 }, ra = { 30, -6, 0 }, la = { 30, -6, 0 }, rl = { 86, 6 }, ll = { 86, 6 } },
	rail = { root = { 12, 0, 0 }, neck = { -10, 0, 0 }, ra = { 66, -10, 0 }, la = { 66, -10, 0 }, rl = { -6, 4 }, ll = { -12, 4 } },
}
Actors.POSES = POSES

local LISTS = { "root", "neck", "ra", "la", "rl", "ll", "aim", "aimL", "legs" }
local function full(p: any): any
	local PA = client("PlayerAnim")
	local out = PA.blank()
	for _, k in LISTS do
		if p[k] then
			for i = 1, #out[k] do
				out[k][i] = p[k][i] or out[k][i]
			end
		end
	end
	out.plant, out.twoHand = p.plant or 0, p.twoHand
	return out
end

-- one stride: `phase` in radians, `amp` how long (1 a walk, 1.7 a run), what the arms hold
local function stride(phase: number, amp: number, over: any?): any
	local s, c = math.sin(phase), math.cos(phase)
	local leg = 26 * amp
	local run = math.clamp(amp - 1, 0, 1)
	local p: any = {
		root = { 4 + 14 * run, -6 * s * amp, 0, 2 * (1 - math.cos(rad(leg * math.abs(s)))) - 0.12 * run * math.abs(c) },
		neck = { -2 - 8 * run, 5 * s * amp, 0 },
		ra = { -20 * s * amp + 6 * run, 7 + 4 * run, 0 },
		la = { 20 * s * amp + 6 * run, 7 + 4 * run, 0 },
		rl = { leg * s, 2 },
		ll = { -leg * s, 2 },
	}
	for k, v in over or {} do
		p[k] = v
	end
	return p
end
Actors.stride = stride

-- ── building ────────────────────────────────────────────────────────────────
local function dressed(model: Model)
	local KD = client("KitDresser")
	if KD then
		pcall(KD.dress, model, "model", "scene")
	end
end

local function finish(self: any, parent: Instance)
	local model = self.model
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = d == self.root
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			if d.Parent ~= model then
				d.Massless = true -- (what's worn; the limbs are the plain R6 ones, untouched)
			end
		elseif d:IsA("Humanoid") then
			d:Destroy()
		end
	end
	model:SetAttribute("Actor", true)
	model.Parent = parent
	dressed(model)
end

function Actors.person(parent: Instance, o: any): any
	local R6Rig, Looks, PA = hunter("R6Rig"), hunter("Looks"), client("PlayerAnim")
	if not (R6Rig and Looks and PA) then
		return nil
	end
	local look = o.look or {}
	if o.preset then
		local base = Looks.applyPreset(Looks.DEFAULT, o.preset)
		for k, v in look do
			base[k] = v
		end
		look = base
	end
	local ok, model = pcall(R6Rig.build, look, {
		name = o.name or "Actor",
		weapon = if o.weapon == nil then false else o.weapon,
		rank = o.rank,
		class = o.class,
		civilian = o.civilian,
		accessories = o.accessories,
		-- (a player's own Hunter wears what they do: Hunter/OneLook.opts)
		crown = o.crown,
		armorGear = o.armorGear,
		bootsGear = o.bootsGear,
		element = o.element,
		npc = true,
	})
	if not ok or not model then
		return nil
	end
	local self: any = setmetatable({ model = model, root = model:FindFirstChild("HumanoidRootPart"), scale = 1, t = 0, person = true }, Actors)
	self.t = (#(o.name or "") * 1.7) % 5 -- (no two breathe together)
	if o.scale and o.scale ~= 1 then
		local scaled = pcall(function()
			(model :: any):ScaleTo(o.scale)
		end)
		self.scale = if scaled then o.scale else 1
		model:SetAttribute("ActorScale", self.scale) -- (a child: the same R6 body, smaller as a whole)
	end
	if o.head and o.head > 1 then
		local CB = hunter("ChildBody") -- (and its head not as much smaller)
		if CB then
			CB.head(model, o.head)
		end
	end
	if o.weapon and o.weapon ~= true then
		local WM = hunter("WeaponModels")
		self.WM = WM
	end
	finish(self, parent)
	self.anim = { model = model, motors = {}, base = {} }
	for _, d in model:GetDescendants() do
		if d:IsA("Motor6D") and (table.find(PA.JOINTS, d.Name) or table.find(PA.WRISTS, d.Name)) then
			self.anim.motors[d.Name] = d
			self.anim.base[d.Name] = d.C0
		end
	end
	self.now = full(POSES.stand)
	self.goal = POSES.stand
	self.rate = 8
	self.family = model:GetAttribute("WeaponFamily")
	self:place(CFrame.new(self.root.CFrame.Position - V(0, 3 * self.scale, 0)))
	return self
end

-- a double of somebody who is really here, as they look now (a filmed scene moves the double, never them)
function Actors.double(parent: Instance, character: Model): any
	local PA = client("PlayerAnim")
	local from = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not (PA and from) then
		return nil
	end
	local was = character.Archivable
	character.Archivable = true
	local ok, model = pcall(character.Clone, character)
	character.Archivable = was
	if not ok or not model then
		return nil
	end
	-- (Highlight: struck a moment ago, the red flash came with the copy, and nobody ever took it off again: whoever brought
	-- a boss down was one flat red shape all through their own film)
	for _, d in model:GetDescendants() do
		if d:IsA("LuaSourceContainer") or d:IsA("Highlight") or d:IsA("BillboardGui") or d:IsA("ForceField") or d:IsA("Sound") or d:IsA("BodyMover") or d:IsA("ProximityPrompt") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			-- (what the kit draws in a part's place stays drawn, and the part stays unseen: client/KitDresser)
			(d :: any).LocalTransparencyModifier = if d:GetAttribute("KitHidden") then 1 else 0
		end
	end
	local self: any = setmetatable({ model = model, root = model:FindFirstChild("HumanoidRootPart"), scale = 1, t = 0, person = true }, Actors)
	self.WM = hunter("WeaponModels")
	model.Name = "Double"
	-- (its joints start from the body's own rest, whatever the real one was doing at the time)
	self.anim = { model = model, motors = {}, base = {} }
	for _, d in model:GetDescendants() do
		if d:IsA("Motor6D") and (table.find(PA.JOINTS, d.Name) or table.find(PA.WRISTS, d.Name)) then
			self.anim.motors[d.Name] = d
			self.anim.base[d.Name] = (PA.restOf and PA.restOf(character, d.Name)) or d.C0
			pcall(function()
				(d :: any).Transform = CFrame.identity
			end)
		end
	end
	finish(self, parent)
	self.now = full(POSES.stand)
	self.goal = POSES.stand
	self.rate = 8
	self.family = model:GetAttribute("WeaponFamily")
	self:place(from.CFrame * CFrame.new(0, -3, 0))
	-- (in the middle of a form it has their armor on: client/FormSuit)
	pcall(function()
		local Suit = client("FormSuit")
		if Suit then
			Suit.copy(character, model)
		end
	end)
	return self
end

function Actors.monster(parent: Instance, kind: string, o: any?): any
	local Monsters, MA = hunter("Monsters"), client("MonsterAnim")
	if not Monsters then
		return nil
	end
	local ok, model = pcall(Monsters.build, kind, o and o.id)
	if not ok or not model or not model.PrimaryPart then
		return nil
	end
	local self: any = setmetatable({ model = model, root = model.PrimaryPart, scale = 1, t = 0, person = false }, Actors)
	-- (o.tall: this many studs high, whatever it is. Measured here, before it is placed: a fresh model's parts
	-- can still lie where they were built when its root has gone)
	local size = o and o.scale
	if o and o.tall then
		size = o.tall / math.max(1, model:GetExtentsSize().Y)
	end
	if size and size ~= 1 then
		local scaled = pcall(function()
			(model :: any):ScaleTo(size)
		end)
		self.scale = if scaled then size else 1
		model:SetAttribute("ActorScale", self.scale)
	end
	-- (a boss's own look, Hunter/BossLooks: before it is dressed and its joints are read)
	if o and o.dress then
		pcall(o.dress, model)
	end
	-- (its root's height over its feet, before the Humanoid that knows it goes)
	local low = math.huge
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			low = math.min(low, d.CFrame.Position.Y - d.Size.Y / 2)
		end
	end
	self.rise = math.max(0.5, self.root.CFrame.Position.Y - low)
	finish(self, parent)
	if MA then
		local okR, rig = pcall(MA.rig, model)
		self.rig = if okR then rig else nil
		self.MA = MA
	end
	self:place(CFrame.new(0, -400, 0))
	return self
end

-- a beast's joints, laid over its own idling (the same way a boss's scene has them); eases there
function Actors:hold(joints: { [string]: CFrame }, rate: number?): any
	if self.person or not self.rig then
		return self
	end
	if not self.held then
		self.held = { joints = {}, still = 0 }
		self.model:SetAttribute("Staged", true)
		local Dance = client("BossDance")
		if Dance and Dance.stage then
			Dance.stage(self.model, self.held)
		end
	end
	self.want, self.wantRate = joints, rate or 8
	return self
end

-- ── where it stands ─────────────────────────────────────────────────────────
function Actors:place(ground: CFrame): any
	self.ground = ground
	self.path = nil
	self:_put()
	return self
end
-- THE WINGS: where whoever isn't in the picture yet waits. Taken out of the game altogether, nobody
-- dresses them (Hunter/GarbClient lets go of a figure without a parent after two seconds), and they
-- would walk on as bare blocks. In a picture nobody sees, they are made in full like any other
local wings: any = nil
function Actors.wings(): Instance?
	if wings and wings.Parent and wings.Parent.Parent and wings.Parent.Parent.Parent then
		return wings
	end
	local player = game:GetService("Players").LocalPlayer
	local host = player and player:WaitForChild("PlayerGui", 5)
	if not host then
		return nil
	end
	local gui = Instance.new("ScreenGui")
	gui.Name, gui.ResetOnSpawn, gui.DisplayOrder, gui.ZIndexBehavior = "ActorsWings", false, -100, Enum.ZIndexBehavior.Sibling
	local view = Instance.new("ViewportFrame")
	view.Name = "Wings"
	view.BackgroundTransparency, view.ImageTransparency = 1, 1
	view.Size, view.Position = UDim2.fromOffset(2, 2), UDim2.fromOffset(-8, -8)
	view.Parent = gui
	local room = Instance.new("WorldModel")
	room.Parent = view
	gui.Parent = host
	wings = room
	return room
end
function Actors:whole(): (boolean, string?)
	local model, root = self.model, self.root
	if not (model and root and root.Parent) then
		return false, "no body"
	end
	if not self.person then
		return true
	end
	local held: { [any]: boolean } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("Motor6D") and d.Part0 and d.Part1 then
			held[d.Part1.Name] = true
		end
	end
	for _, name in { "Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg" } do
		local limb = model:FindFirstChild(name)
		if not limb then
			return false, "no " .. name
		end
		if not held[name] then
			return false, name .. " hangs on no joint"
		end
	end
	if not root.Anchored then
		return false, "it isn't anchored"
	end
	return true
end

function Actors:_put()
	local rise = if self.person then 3 * self.scale else self.rise
	self.root.CFrame = self.ground * CFrame.new(0, rise + (self.lift or 0), 0)
end
function Actors:head(): Vector3
	return (self.ground * CFrame.new(0, 4.6 * self.scale, 0)).Position
end
function Actors:chest(): Vector3
	return (self.ground * CFrame.new(0, 3.2 * self.scale, 0)).Position
end
function Actors:hand(): Vector3
	return (self.ground * CFrame.new(1.4 * self.scale, 3 * self.scale, -1.6 * self.scale)).Position
end

-- HOW THEY CARRY WHAT IS IN THEIR HAND. A pose says where the arms are, and where the weapon points only
-- when that matters (aim). Left out, a blade stood straight out of a hanging hand like a stick. So a
-- hanging arm carries it its family's way (client/WeaponHold: low, on the shoulder, planted, at the side).
-- An arm that is up on purpose, a pose that aims and a fight stance are left alone. run: 0 .. 1
local ZERO = { 0, 0, 0 }
function Actors:carried(now: any, run: number): any
	local model = self.model
	local family = model:GetAttribute("WeaponFamily")
	if not family or model:GetAttribute("Sheathed") then
		return now
	end
	local PA, Hold = client("PlayerAnim"), client("WeaponHold")
	if not (PA and Hold) then
		return now
	end
	if self.wayOf ~= family then
		self.wayOf = family
		local g = PA.grips()
		self.way = Hold.WAYS[Hold.wayOf(family, g and g.FAMILIES[family], PA.kindOf(family))]
	end
	local way = self.way
	if not (way and way.still) then
		return now
	end
	local arm = if way.still.ra then now.ra else now.la
	local up = math.max(math.abs(arm[1] or 0) - 36, math.abs(arm[2] or 0) - 30, 0) / 26
	local free = (1 - math.clamp(now.aim[2] or 0, 0, 1)) * (1 - math.clamp(up, 0, 1))
	if free < 0.02 then
		return now
	end
	local p: any = table.clone(now)
	for _, k in LISTS do
		if p[k] then
			p[k] = table.clone(p[k])
		end
	end
	Hold.pose(p, way, { ra = now.ra or ZERO, la = now.la or ZERO }, free, run, 0, run)
	return p
end

-- ── what it does ────────────────────────────────────────────────────────────
function Actors:pose(p: any, rate: number?): any
	self.goal = if type(p) == "string" then POSES[p] or POSES.stand else p
	self.rate = rate or 8
	return self
end
function Actors:snap(p: any): any
	self:pose(p)
	self.now = full(if type(self.goal) == "function" then self.goal(self.t) else self.goal)
	self:_apply()
	return self
end
-- the fight stance of the weapon it holds (or a style named), and a blow of its chain: "from" | "to"
function Actors:stance(rate: number?): any
	local ok, p = pcall(client("PlayerAnim").stancePose, self.family)
	return self:pose(if ok then p else POSES.proud, rate)
end
function Actors:blow(step: number, phase: string, rate: number?): any
	local ok, p = pcall(client("PlayerAnim").blowPose, self.family, step, phase)
	return self:pose(if ok then p else POSES.proud, rate or 20)
end
function Actors:walk(to: Vector3, seconds: number, o: any?): any
	o = o or {}
	local from = self.ground.Position
	local flat = V(to.X - from.X, 0, to.Z - from.Z)
	self.path = { from = from, to = to, t = 0, d = math.max(0.01, seconds), len = flat.Magnitude, run = o.run, over = o.over, ease = o.ease, after = o.after, keep = o.keepPose, turn = if o.facing then nil elseif flat.Magnitude > 0.1 then CFrame.lookAt(Vector3.zero, flat.Unit) else nil }
	return self
end
function Actors:face(point: Vector3, rate: number?): any
	local p = self.ground.Position
	local flat = V(point.X - p.X, 0, point.Z - p.Z)
	if flat.Magnitude > 0.05 then
		local turn = CFrame.lookAt(Vector3.zero, flat.Unit)
		if rate then
			self.turnTo, self.turnRate = turn, rate
		else
			self.ground = CFrame.new(p) * turn
			self:_put()
		end
	end
	return self
end
function Actors:look(point: Vector3?): any
	self.lookAtPoint = point
	return self
end
-- its face: a mood of Hunter/Face.MOODS ("fierce", "resolute", "joy", "sad", "afraid", "gone" ...)
function Actors:mood(name: string): any
	local Face = if self.person then hunter("Face") else nil
	if Face and Face.mood and self.faceNow ~= name then
		self.faceNow = name
		local ok, swaps = pcall(Face.mood, self.model, name)
		self.faceSwaps = self.faceSwaps or {}
		for _, s in if ok then swaps else {} do
			table.insert(self.faceSwaps, { gone = s.gone, by = s.by, new = s.new or { s.by }, t = 0 })
		end
		-- (where no mesh may be made: the plain face, drawn again)
		local bits = self.model:FindFirstChild("Head")
		local plain = {}
		for _, home in { self.model, bits } do
			for _, p in (home and home:GetChildren()) or {} do
				if p.Name == "FaceBit" then
					table.insert(plain, p)
				end
			end
		end
		if #plain > 0 then
			for _, p in plain do
				p:Destroy()
			end
			pcall(hunter("R6Rig").plainFace, self.model)
		end
	end
	return self
end
-- (what an old mood wore goes once ALL of the new one's own meshes are on: a face with its mouth and no
-- eyes was on the screen for a moment, and none at all where they took more than a second. If they never
-- come, the old face stays for as long as anybody looks)
function Actors:_face(dt: number)
	local list = self.faceSwaps
	for i = #list, 1, -1 do
		local s = list[i]
		s.t += dt
		local on = true
		for _, p in s.new do
			if p.Parent then
				local laid = p:GetAttribute("GarbDressed") == true
				for _, m in p:GetChildren() do
					laid = laid or m:GetAttribute("GarbLaid") == true
				end
				on = on and laid
			end
		end
		on = on or s.t > 8
		if on then
			for _, p in s.gone do
				p:Destroy()
			end
			table.remove(list, i)
		end
	end
end
function Actors:sheathe(on: boolean): any
	if self.WM then
		pcall(self.WM.sheathe, self.model, on)
	end
	return self
end
function Actors:hide(): any
	if not self.hidden then
		self.home = self.model.Parent or self.home
		self.hidden = true
		self.model.Parent = Actors.wings()
	end
	return self
end
function Actors:show(): any
	if self.hidden and self.home then
		self.hidden = false
		self.model.Parent = self.home
		-- (where it was put, and how it stands, while it was away)
		self:_put()
		if self.person then
			self:_apply()
		end
	end
	return self
end
function Actors:destroy()
	self.dead = true
	self.model:Destroy()
end

function Actors:_apply()
	local PA = client("PlayerAnim")
	local path = self.path
	local offs = PA.offsets(self.anim, self:carried(self.now, if path and path.run then 1 else 0))
	local s = self.scale
	for name, m in self.anim.motors do
		local o = offs[name]
		if o then
			-- (a smaller body's joints: the turns are the same, the drops are its size)
			if s ~= 1 then
				o = CFrame.new(o.Position * s) * o.Rotation
			end
			m.C0 = self.anim.base[name] * o
		end
	end
end

local function towards(a: any, b: any, k: number)
	for _, name in LISTS do
		local x, y = a[name], b[name]
		if y then
			for i = 1, #x do
				x[i] += ((y[i] or 0) - x[i]) * k
			end
		else
			for i = 1, #x do
				x[i] += -x[i] * k
			end
		end
	end
	a.plant += ((b.plant or 0) - a.plant) * k
	a.twoHand = b.twoHand
end

function Actors:step(dt: number)
	if self.faceSwaps and #self.faceSwaps > 0 then
		self:_face(dt)
	end
	if self.dead then
		return
	end
	self.t += dt
	if self.turnTo then
		local now = self.ground.Rotation:Lerp(self.turnTo, 1 - math.exp(-dt * self.turnRate))
		self.ground = CFrame.new(self.ground.Position) * now
		self:_put()
	end
	local goal = if type(self.goal) == "function" then self.goal(self.t) else self.goal
	local rate = self.rate
	local path = self.path
	if path then
		path.t = math.min(path.d, path.t + dt)
		local k = path.t / path.d
		if path.ease == "out" then
			k = 1 - (1 - k) * (1 - k)
		elseif path.ease == "in" then
			k = k * k
		elseif path.ease == "both" then
			k = k * k * (3 - 2 * k)
		end
		local p = path.from:Lerp(path.to, k)
		-- (where the ground isn't flat they walk on it, not along the line between two places: a.floor says how high it is)
		if self.floor then
			local y = self.floor(p, self.ground.Position.Y)
			p = V(p.X, if y then self.ground.Position.Y + (y - self.ground.Position.Y) * (1 - math.exp(-dt * 14)) else self.ground.Position.Y, p.Z)
		end
		self.ground = CFrame.new(p) * (path.turn or self.ground.Rotation)
		self:_put()
		if self.person and not path.keep then
			-- (the feet keep up with the ground: a stride's length is the body's)
			-- (as long a step as such short legs can take, and as many of them as the way needs: with fewer they skated over it)
			local amp = if path.run then 1.75 else 1.2
			goal = stride(path.len * k / ((if path.run then 1.3 else 0.88) * self.scale), amp, path.over)
			rate = 16
		end
		if path.t >= path.d then
			self.path = nil
			if path.after then
				path.after()
			end
		end
	end
	if not self.person then
		if self.want then
			local k = 1 - math.exp(-dt * self.wantRate)
			local now = self.held.joints
			for name in now do
				if not self.want[name] then
					now[name] = now[name]:Lerp(CFrame.identity, k)
				end
			end
			for name, cf in self.want do
				now[name] = (now[name] or CFrame.identity):Lerp(cf, k)
			end
		end
		if self.MA and self.rig then
			pcall(self.MA.animate, self.rig, dt, self.t)
		end
		return
	end
	towards(self.now, goal, 1 - math.exp(-dt * rate))
	-- breath, and the head on what it looks at
	local breath = math.sin(self.t * 1.9) * 1.1
	local n = self.now
	local keepLean, keepTurn, keepNod = n.root[1], n.neck[2], n.neck[1]
	n.root[1] += breath * 0.5
	n.neck[1] -= breath * 0.4
	if self.lookAtPoint then
		local l = self.ground:PointToObjectSpace(self.lookAtPoint) - V(0, 4.6 * self.scale, 0)
		local yaw = math.deg(math.atan2(l.X, -l.Z))
		local pitch = math.deg(math.atan2(l.Y, math.max(0.1, math.sqrt(l.X * l.X + l.Z * l.Z))))
		n.neck[2] = math.clamp(yaw - n.root[2], -70, 70)
		n.neck[1] = math.clamp(-pitch - n.root[1], -40, 34)
	end
	self:_apply()
	n.root[1], n.neck[2], n.neck[1] = keepLean, keepTurn, keepNod
end

return Actors
