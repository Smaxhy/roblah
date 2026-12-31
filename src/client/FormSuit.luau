--[[
	WHAT A FORM PUTS ON YOU (BitLeveling, ORIGINAL; Hunter/Forms, client/FormFx): a whole suit of armor,
	modeled (tools/blender/mk_fam_forms*.py, in Hunter/MonsterKit's pack as form_<class> and form_<monarch>):
	six for the S-ranks' classes, one for each of the eighteen Monarchs, more of it at S+, SS+ and SSS+.

		FormSuit.idFor(reign, class)       "form_edges", or nil when the pack has none
		FormSuit.expect(ch)                it will be wanted soon (the slot is filling): its meshes are made ready
		FormSuit.on(ch, id, o)             it closes round them. o = { rank, arrive = seconds it takes to come
		                                   (nil: it is simply there), landed = (where, part) -> (), low,
		                                   plain = without its own wings, tails and wheel (six others are out:
		                                   client/ArchFx) }
		FormSuit.open(ch)                  wings, tails and the wheel come out
		FormSuit.off(ch, now)              it breaks off them and is gone (now: at once)
		FormSuit.of(ch)                    the suit that is on
		FormSuit.copy(from, to)            the double of a Hunter in a filmed scene wears it too

	HOW IT SITS. The model's joints are the body's own: each is hung from the limb it is drawn round (Body,
	Head, ArmR ...), so whatever the arms and legs do the armor does too, and nothing goes through anybody.
	Back, the wings, the tails and the wheel behind the head hang on the suit and move by themselves: wings
	by their kind (MOVE), folded back at a run and beating in the air, tails and capes by how fast you go.
	It stands in Workspace.FormSuits, never in the character: nothing that goes through a body's own parts
	(its looks, a fade, the camera) meets a stranger. The client only: every client puts on everybody's.
	What they wear stays on, but for what would stick through it: hats, crowns, capes, wings and shoulder
	pieces step aside while it lasts (HIDE) and come back with everything else exactly as it was.
]]
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local FormSuit = {}

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, rad, clamp, exp = math.sin, math.rad, math.clamp, math.exp

local Kit: any = nil
local function kit(): any
	if Kit == nil then
		local ok, m = pcall(function()
			return require((ReplicatedStorage :: any):WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("MonsterKit")) :: any
		end)
		Kit = if ok then m else false
	end
	return Kit or nil
end
-- (tests hand their own)
function FormSuit.use(k: any)
	Kit = k
end

-- how each one's wings, tails and wheel move. wing: how it beats (yaw and roll in degrees, beats a second);
-- run: how far back it folds at a run; wheel: turns a second, or how far it swings; heave: up and down
type Move = { yaw: number, roll: number, beat: number, run: number, spin: number?, swing: number?, heave: number?, out: boolean?, tail: number? }
local BLADES: Move = { yaw = 4, roll = 3.5, beat = 0.24, run = 26, spin = 0.05 }
local MOVE: { [string]: Move } = {
	form_fighter = { yaw = 6, roll = 4, beat = 0.3, run = 20, spin = 0.05 },
	form_mage = { yaw = 5, roll = 4, beat = 0.22, run = 22, spin = 0.09, heave = 0.1 },
	form_assassin = { yaw = 7, roll = 5, beat = 0.34, run = 34, spin = 0.08 },
	form_tanker = { yaw = 3, roll = 2, beat = 0.2, run = 12, spin = 0.03 },
	form_ranger = { yaw = 12, roll = 7, beat = 0.42, run = 30, spin = 0.06 },
	form_healer = { yaw = 8, roll = 6, beat = 0.3, run = 20, spin = 0.06, heave = 0.08 },
	form_edges = { yaw = 3, roll = 3, beat = 0.2, run = 30, spin = 0.11 },
	form_codex = { yaw = 7, roll = 4, beat = 0.24, run = 20, spin = 0.07, heave = 0.1 },
	form_storm = { yaw = 5, roll = 5, beat = 0.5, run = 26, spin = 0.16 },
	form_furnace = { yaw = 6, roll = 5, beat = 0.6, run = 20 },
	form_grave = { yaw = 3, roll = 3, beat = 0.2, run = 14, swing = 6, heave = 0.12 },
	form_veil = { yaw = 8, roll = 6, beat = 0.26, run = 34, swing = 5, heave = 0.14 },
	form_venoms = { yaw = 13, roll = 8, beat = 0.22, run = 18, out = true },
	form_winter = { yaw = 3, roll = 3, beat = 0.18, run = 28 },
	form_bastion = { yaw = 0, roll = 0, beat = 0.2, run = 0, swing = 2.5, heave = 0.16 },
	form_tide = { yaw = 6, roll = 5, beat = 0.24, run = 16, heave = 0.16 },
	form_horizon = { yaw = 4, roll = 3, beat = 0.22, run = 24, swing = 7 },
	form_sky = { yaw = 16, roll = 10, beat = 0.42, run = 22, tail = 0.5 },
	form_host = { yaw = 3, roll = 3, beat = 0.22, run = 8 },
	form_bloom = { yaw = 7, roll = 5, beat = 0.18, run = 20 },
	form_dawn = { yaw = 4, roll = 3, beat = 0.2, run = 18, spin = 0.05 },
	form_choir = { yaw = 1.5, roll = 1, beat = 0.2, run = 6, swing = 6, heave = 0.12 },
}
FormSuit.MOVE = MOVE

-- which limb a joint is drawn round, and where that limb rests in the drawing (a stud a unit, the ground
-- at 0): what is hung on it. The head's middle is half its own size over the shoulders
local LIMB = {
	Body = { "Torso", V(0, 3, 0) }, Head = { "Head", V(0, 4, 0) }, ArmR = { "Right Arm", V(1.5, 3, 0) }, ArmL = { "Left Arm", V(-1.5, 3, 0) },
	LegR = { "Right Leg", V(0.5, 1, 0) }, LegL = { "Left Leg", V(-0.5, 1, 0) },
}
-- the coming: from where each piece flies in (studs, in its limb's own space), the order they close in
-- (0 to 1 of the time it takes), and how it is turned on the way
local FROM = {
	{ joint = "LegL", at = V(-4, 0.6, -5), t = 0, turn = V(0, 160, 40) },
	{ joint = "LegR", at = V(4, 0.6, -5), t = 0.08, turn = V(0, -160, -40) },
	{ joint = "Body", at = V(0, 1.4, -7), t = 0.24, turn = V(-70, 0, 0) },
	{ joint = "Back", at = V(0, 2, 7), t = 0.34, turn = V(80, 0, 0) },
	{ joint = "ArmL", at = V(-7, 1, 0), t = 0.46, turn = V(0, 0, -200) },
	{ joint = "ArmR", at = V(7, 1, 0), t = 0.54, turn = V(0, 0, 200) },
	{ joint = "Head", at = V(0, 6.5, -1), t = 0.68, turn = V(0, 300, 0) },
}
local FLY = 0.32 -- (of the time: how long one piece is on its way)
local UNSEEN = CF(0, -90, 0) -- (one that hasn't come yet: under the ground)
-- what steps aside of their own clothes (Hunter/Garb's names), and what stays although it is on the head
local HIDE = { "^Garb_h_", "^Garb_w_cape", "^Garb_w_mantle", "^Garb_w_hood_", "^Garb_s_", "^Garb_a_sh_", "^Garb_b_aura_", "^Garb_b_pad_" }
-- (what is carried on the back: it would stand out through the wings)
for _, b in { "banner", "bow", "crate", "cross", "greatsword", "guitar", "kite", "lantern", "lightwings", "pack", "quiver", "round", "runering", "satchelback", "scarf_long", "scrolls", "sheath", "spear", "staff", "tome", "tower", "twinsheath" } do
	table.insert(HIDE, "^Garb_b_" .. b .. "_")
end
local STAYS = { "glass", "monocle", "mask", "ear", "patch" }

export type Suit = any
local suits: { [any]: Suit } = {}
local loop: any = nil

function FormSuit.idFor(reign: any, class: any): string?
	local k = kit()
	if not k then
		return nil
	end
	for _, name in { reign, class } do
		if type(name) == "string" and name ~= "" then
			local id = "form_" .. string.lower(name)
			if k.has(id) then
				return id
			end
		end
	end
	return nil
end
function FormSuit.expect(ch: Model)
	local k = kit()
	local tier = tonumber(ch:GetAttribute("FormTier")) or 0
	local class = ch:GetAttribute("CombatClass") or ch:GetAttribute("Class")
	local id = FormSuit.idFor(if tier >= 1 then ch:GetAttribute("Reign") else nil, class)
	if k and id then
		pcall(k.expect, { id })
	end
end
function FormSuit.of(ch: any): Suit?
	return suits[ch]
end

-- ── what they wear, out of its way ──────────────────────────────────────�
local function aside(name: string): boolean
	for _, p in HIDE do
		if string.find(name, p) then
			for _, k in STAYS do
				if string.find(name, k, 1, true) then
					return false
				end
			end
			return true
		end
	end
	return false
end
local function hide(s: Suit)
	for _, p in s.ch:GetChildren() do
		if s.hidden[p] == nil and p:IsA("BasePart") and aside(p.Name) then
			-- (its mesh lies in it, client/GarbClient: that reads GarbClear as it is laid or faded)
			s.hidden[p] = { clear = p:GetAttribute("GarbClear") or false, t = p.Transparency }
			p:SetAttribute("GarbClear", 1)
			if p.Transparency < 1 then
				p.Transparency = 1
			end
			local m = p:FindFirstChild("GarbMesh")
			if m and m:IsA("BasePart") then
				m.Transparency = 1
			end
		end
	end
end
local function show(s: Suit)
	for p, was in s.hidden do
		if p.Parent then
			p:SetAttribute("GarbClear", was.clear or nil)
			p.Transparency = was.t
			local m = p:FindFirstChild("GarbMesh")
			if m and m:IsA("BasePart") then
				m.Transparency = was.clear or 0
			end
		end
	end
	s.hidden = {}
end

-- ── on ───────────────────────────────────────────────────────────────�
local function hang(s: Suit): boolean
	local all = true
	for name, l in LIMB do
		local j = s.joints[name]
		local limb = s.ch:FindFirstChild(l[1])
		if j and limb and limb:IsA("BasePart") then
			if j.Part0 ~= limb then
				j.Part0 = limb
			end
		elseif j then
			all = false
		end
	end
	local torso = s.ch:FindFirstChild("Torso")
	if torso and s.weld.Part0 ~= torso then
		s.weld.Part0 = torso
	end
	return all
end
local function gone(s: Suit)
	if suits[s.ch] == s then
		suits[s.ch] = nil
	end
	show(s)
	s.model:Destroy()
	if not next(suits) and loop then
		loop:Disconnect()
		loop = nil
	end
end

-- (plain: what hangs on those joints goes. Its meshes come later than its first shapes, so it's looked at again
-- whenever the suit has changed)
local function trim(s: any)
	local all = s.model:GetDescendants()
	if not s.plain or #all == s.count then
		return
	end
	for _, p in all do
		local w = p:IsA("BasePart") and p:FindFirstChildOfClass("Weld")
		local host = w and w.Part0
		if host and s.plain[host.Name] and host.Parent == s.model then
			p:Destroy()
		end
	end
	s.count = #s.model:GetDescendants()
end

function FormSuit.on(ch: Model, id: string, o: any?): Suit?
	local opt = o or {}
	local k = kit()
	local torso, head = ch:FindFirstChild("Torso") :: BasePart?, ch:FindFirstChild("Head") :: BasePart?
	local root = ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not k or not torso or not head or not root or not k.has(id) then
		return nil
	end
	local old = suits[ch]
	if old then
		if old.id == id and not old.going then
			return old
		end
		gone(old)
	end
	local size = torso.Size.Y / 2
	local model = Instance.new("Model")
	model.Name = "FormSuit"
	local rank = clamp(tonumber(opt.rank) or 3, 0, 3)
	local ground = root.CFrame * CF(0, -3 * size, 0)
	local ok, own = pcall(k.body, model, id, size, ground, true, rank)
	if not ok then
		warn("[FormSuit] " .. id .. ": " .. tostring(own))
		model:Destroy()
		return nil
	end
	own.CanCollide, own.CanTouch, own.CanQuery, own.Massless, own.Anchored = false, false, false, true, false
	local s: Suit = { ch = ch, id = id, model = model, root = root, joints = {}, hidden = {}, t = 0, open = 0, pace = 0, climb = 0, back = 0, spin = 0, whirl = 0, checkT = 0, size = size, landed = opt.landed, low = opt.low == true, move = MOVE[id] or BLADES }
	for _, d in model:GetDescendants() do
		if d:IsA("Motor6D") then
			s.joints[(string.gsub(d.Name, "Joint$", ""))] = d
		end
	end
	-- (each limb's joint: where it was drawn, seen from where that limb rests)
	for name, l in LIMB do
		local m = s.joints[name]
		if m and m.Part1 then
			local mid = l[2] * size + (if name == "Head" then V(0, head.Size.Y / 2, 0) else Vector3.zero)
			m.C0 = CF(-mid) * ground:ToObjectSpace(m.Part1.CFrame) * m.C1
		end
	end
	local weld = Instance.new("Weld")
	weld.Name = "SuitWeld"
	weld.Part0, weld.Part1 = torso, own
	weld.C0 = CF(0, -3 * size, 0) * ground:ToObjectSpace(own.CFrame)
	weld.Parent = own
	s.weld = weld
	hang(s)
	if opt.arrive and opt.arrive > 0.05 then
		s.arrive, s.down = opt.arrive, {}
	else
		s.open = 0
		hide(s)
	end
	local folder = Workspace:FindFirstChild("FormSuits")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "FormSuits"
		folder.Parent = Workspace
	end
	suits[ch] = s
	FormSuit.move(s, 0)
	model.Parent = folder
	-- (its meshes, or Roblox's own shapes fitted to them until those are made: never nothing, never a block)
	local okD, err = pcall(k.dress, model)
	if not okD then
		warn("[FormSuit] " .. id .. ": " .. tostring(err))
	end
	if opt.plain then
		(s :: any).plain = {}
		for name in s.joints do
			(s :: any).plain[name] = string.find(name, "^Wing") ~= nil or string.find(name, "^Tail") ~= nil or name == "Halo"
		end
		trim(s)
	end
	if not loop then
		loop = RunService.RenderStepped:Connect(FormSuit.step)
	end
	return s
end
function FormSuit.open(ch: any)
	local s = suits[ch]
	if s and not s.going then
		s.opening = s.opening or 0
		s.whirl = 5
	end
end
function FormSuit.off(ch: any, now: boolean?)
	local s = suits[ch]
	if not s then
		return
	elseif now or not s.ch.Parent then
		gone(s)
	elseif not s.going then
		s.going = 0
		show(s)
		s.fade = {}
		for _, p in s.model:GetDescendants() do
			if p:IsA("BasePart") and p.Transparency < 1 then
				s.fade[p] = p.Transparency
			end
		end
	end
end

-- ── how it moves ─────────────────────────────────────────────────────────
local function slam(k: number): number
	return k * k * k -- (slow off the ground, and home with a bang)
end
function FormSuit.move(s: Suit, dt: number)
	s.t += dt
	local t, m = s.t, s.move :: Move
	local joints = s.joints
	-- coming
	if s.arrive then
		local all = true
		for i, f in FROM do
			local j = joints[f.joint]
			if j and not s.down[i] then
				local k = clamp((t / s.arrive - f.t) / FLY, 0, 1)
				if k >= 1 then
					s.down[i] = true
					j.Transform = CFrame.identity
					if s.landed then
						task.spawn(s.landed, f.joint, j.Part0)
					end
				else
					all = false
					local left = 1 - slam(k)
					j.Transform = if t / s.arrive < f.t then UNSEEN else CF(f.at * left * s.size) * A(rad(f.turn.X * left), rad(f.turn.Y * left), rad(f.turn.Z * left))
				end
			end
		end
		if all then
			s.arrive = nil
			hide(s)
		end
	elseif s.going then
		-- (off: every piece away from the body the way it came, going out as it goes)
		s.going += dt
		local k = clamp(s.going / 0.42, 0, 1)
		local out = 1 - (1 - k) ^ 2
		for _, f in FROM do
			local j = joints[f.joint]
			if j then
				j.Transform = CF(f.at * out * 0.7 * s.size + V(0, out * 0.8, 0)) * A(rad(f.turn.X * out * 0.4), rad(f.turn.Y * out * 0.4), rad(f.turn.Z * out * 0.4))
			end
		end
		for p, tr in s.fade do
			p.Transparency = tr + (1 - tr) * k ^ 1.6
		end
	end
	-- the wings and the wheel come out: past their place, and back to it
	if s.opening then
		s.opening += dt
		local k = clamp(s.opening / 0.42, 0, 1)
		s.open = if k >= 1 then 1 else 1 + 2.4 * (k - 1) ^ 3 + 1.4 * (k - 1) ^ 2
		if k >= 1 then
			s.opening = nil
		end
	end
	local shut = 1 - s.open
	local run = clamp(s.pace / 26, 0, 1)
	local air = clamp(math.abs(s.climb) / 22, 0, 1)
	local beat = t * m.beat * math.pi * 2 * (1 + 0.5 * run)
	s.wing = (s.wing or 0) + dt * m.beat * math.pi * 2 * (1 + 0.6 * run + 2.4 * air)
	local w = s.wing
	local heave = (m.heave or 0) * sin(beat)
	for side, n in { [1] = "R", [-1] = "L" } do
		local j = joints["Wing" .. n]
		if j then
			-- (each its own beat only where they are live things: snakes)
			local own = if m.out and side < 0 then 1.9 else 0
			local yaw = m.yaw * sin(w + own) * (1 + 1.1 * air) + m.run * run + 76 * shut
			local roll = m.roll * sin(w - 0.7 + own) * (1 + 0.8 * air) - 7 * run - 46 * shut + clamp(-s.climb * 0.5, -10, 14)
			j.Transform = CF(0, heave * side * (if m.out then 1 else 0) + heave * (if m.out then 0 else 1), 0) * A(0, -side * rad(yaw), 0) * A(rad(-6 * run), 0, side * rad(roll))
		end
		j = joints["Tail" .. n]
		if j then
			local lift = clamp(s.back * 1.55 + clamp(-s.climb, 0, 40) * 0.9, -6, 74) * (m.tail or 1)
			local wave = sin(t * (2.1 + 5 * run) + side * 0.8) * (2.2 + 4.5 * run)
			j.Transform = A(-rad(lift + wave), 0, side * rad(1.5 + 3 * run) + rad(sin(t * 1.5 + side) * 1.6))
		end
	end
	local halo = joints.Halo
	if halo then
		s.whirl *= exp(-dt * 2.2)
		s.spin += dt * ((m.spin or 0) + (if m.spin then s.whirl * 0.35 else 0)) * math.pi * 2
		local grow = CF(0, -1.6 * shut + (if joints.WingR then 0 else heave), -0.7 * shut)
		halo.Transform = grow * A(0, 0, s.spin + rad((m.swing or 0) * sin(beat) + 200 * shut))
	end
end

-- how faded its Hunter is (knocked out, a vanish: what they wear knows, Hunter/GarbClient), and whether
-- they are drawn at all (a filmed scene: every part of them is put out of sight, their root's too)
local Cloth: any = nil
local function fadeOf(s: Suit): (number, number)
	if Cloth == nil then
		local ok, m = pcall(function()
			return require((ReplicatedStorage :: any):WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("GarbClient")) :: any
		end)
		Cloth = if ok and m then m else false
	end
	local fig = Cloth and Cloth.figs and Cloth.figs[s.ch]
	local torso = s.ch:FindFirstChild("Torso")
	local fade = if fig then fig.fade elseif torso and torso:IsA("BasePart") and torso.Transparency < 1 then torso.Transparency else 0
	local ok, unseen = pcall(function()
		return (s.root :: any).LocalTransparencyModifier
	end)
	return fade, if ok and unseen then unseen else 0
end

local NEAR = 8.5 -- (studs from the camera to their middle: from here on in it fades, nearly gone at 6)
function FormSuit.step(dt: number)
	local cam = Workspace.CurrentCamera
	local eye = if cam then cam.CFrame.Position else nil
	for ch, s in suits do
		local root = s.root
		if not ch.Parent or not root.Parent then
			if s.early and root.Parent and os.clock() < s.early then
				continue -- (a double that isn't on its stage yet)
			end
			gone(s)
			continue
		end
		s.early = nil
		if s.going and s.going > 0.44 then
			gone(s)
			continue
		end
		local d = if eye then (eye - root.CFrame.Position).Magnitude else 0
		if d > 420 then
			if s.going then
				gone(s)
			end
			continue
		end
		-- (far off, and on a weak device, every third frame)
		s.skip = ((s.skip or 0) + 1) % (if (d > 110 or s.low) and not s.arrive then 3 else 1)
		s.owed = (s.owed or 0) + dt
		if s.skip ~= 0 then
			continue
		end
		local dt2 = math.min(s.owed, 0.1)
		s.owed = 0
		-- how fast, from where they were: another Hunter's body has no speed of its own to ask for
		local here, look = root.CFrame.Position, root.CFrame.LookVector
		if s.last then
			local v = (here - s.last) / math.max(dt2, 1e-3)
			local flat = V(v.X, 0, v.Z)
			if flat.Magnitude < 260 then
				local ease = 1 - exp(-dt2 * 9)
				s.pace += (flat.Magnitude - s.pace) * ease
				s.back += (flat:Dot(look) - s.back) * ease
				s.climb += (v.Y - s.climb) * ease
			end
		end
		s.last = here
		FormSuit.move(s, dt2)
		s.checkT -= dt2
		if s.checkT <= 0 then
			-- (clothes changed while it is on, a limb made anew, a body that fades: it goes with it)
			s.checkT = 0.25
			trim(s)
			if not s.arrive and not s.going then
				hang(s)
				hide(s)
			end
		end
		local fade, unseen = fadeOf(s)
		-- (a wall behind the camera pushes it up against them: spikes and shoulders thin out before they fill the screen)
		unseen = math.max(unseen, math.floor(math.clamp((NEAR - d) / 2.5, 0, 1) * 0.9 * 8 + 0.5) / 8)
		if unseen ~= (s.unseen or 0) then
			-- (a scene shows a double in their place: neither of them wears it twice)
			s.unseen = unseen
			for _, p in s.model:GetDescendants() do
				if p:IsA("BasePart") then
					(p :: any).LocalTransparencyModifier = unseen
				end
			end
		end
		if fade ~= (s.faded or 0) and not s.going then
			local was = s.faded or 0
			s.faded = fade
			s.solid = if was == 0 or not s.solid then {} else s.solid
			for _, p in s.model:GetDescendants() do
				if p:IsA("BasePart") and (s.solid[p] or p.Transparency < 1) then
					s.solid[p] = s.solid[p] or p.Transparency
					p.Transparency = math.max(s.solid[p], fade)
				end
			end
		end
	end
end
function FormSuit.out(): number
	local n = 0
	for _ in suits do
		n += 1
	end
	return n
end
-- a body copied for a scene (client/Actors.double): the copy wears what its owner has on
function FormSuit.copy(from: Model, to: Model)
	local s = suits[from]
	if s and not s.going then
		local c = FormSuit.on(to, s.id, { rank = s.model:GetAttribute("MonsterRank"), low = s.low, plain = (s :: any).plain ~= nil })
		if c then
			c.open, c.wing, c.spin, c.early = 1, s.wing, s.spin, os.clock() + 4
		end
	end
end

return FormSuit
