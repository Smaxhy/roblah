--[[
	THE FORM, SEEN (BitLeveling, ORIGINAL; Hunter/Forms, server/HunterLive/Forms): the moment it comes
	over somebody, what their body is while it lasts, and its end. Everybody's, not only yours.

		FormFx.on(d)                        { fx = "reign", ev = "form", how = "go" | "finish" | "end", ... }
		FormFx.see(ch)                      their UpForm changed, or they walked into sight with it on
		FormFx.pose(t, p, speed, clock)     client/PlayerAnim's last word: how a form stands and runs
		FormFx.out() -> number              bodies dressed now (tests)

	THE COMING (1.4 s): the floor cracks round their feet and it all runs in to them, crouched; at
	0.8 s the column stands up through them, the ground goes out, and what they wear opens. Your own
	camera kicks once and stays yours; nobody else's screen shakes for it.
	THE BODY: a whole suit of modeled armor (client/FormSuit): the class's for an S-rank with no upgrade
	yet, a Monarch's own from S+ on; and what burns round it (client/FormAura). Where the pack has no suit,
	the Monarch's older pieces (client/ReignLooks), on one, two or three small unseen hubs. Lit eyes that leave a line, a lit edge on the weapon, prints
	on the floor. All of it lives in one folder on the body: gone with it, nothing touched.
	The ultimates it changes are drawn in client/FormUltFx.
]]
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local FormFx = {}

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rad, sin, cos, pi = math.rad, math.sin, math.cos, math.pi
local rgb = Color3.fromRGB
local G: any, X: any = nil, nil
local function load()
	if not G then
		G = (require(script.Parent:WaitForChild("ReignFx")) :: any).tools()
		X = G.X
	end
end
-- (the fourth tier: six wings over a Monarch's own look. client/ArchFx, Hunter/ArchMonarch)
local Arch: any = nil
local function arch(): any
	if not Arch then
		load()
		Arch = require(script.Parent:WaitForChild("ArchFx")) :: any
		Arch.tools(G)
	end
	return Arch
end
-- (all it sounds like: client/FormSfx)
local Ear: any = nil
local function ear(): any
	if not Ear then
		Ear = require(script.Parent:WaitForChild("FormSfx")) :: any
	end
	return Ear
end
-- (the armor it puts on them, and what burns round it)
local Suit: any, Aura: any = nil, nil
local function parts(): boolean
	if Suit == nil then
		local ok, a, b = pcall(function()
			return require(script.Parent:WaitForChild("FormSuit")) :: any, require(script.Parent:WaitForChild("FormAura")) :: any
		end)
		Suit, Aura = if ok then a else false, if ok then b else false
	end
	return Suit and Aura and true or false
end

-- ══ who looks like what ══════════════════════════════════════════════════════
-- hue and accent; how its pieces move ("fan" and "flap": its two sides about the spine; "sway": the
-- same, slower, like cloth; "wheel": what is above the shoulders turns; "whole": it breathes);
-- how the body stands (glide: off the floor, prowl: low, tall: heavy); how the column comes; its voice
local LOOK: { [string]: any } = {
	edges = { hue = rgb(178, 198, 232), accent = rgb(255, 236, 190), move = "fan", pose = "tall", rise = "blades", voice = "blade.draw" },
	anvil = { hue = rgb(255, 128, 52), accent = rgb(255, 224, 150), move = "whole", pose = "tall", rise = "fire", voice = "metal.clang" },
	wilds = { hue = rgb(226, 132, 58), accent = rgb(255, 226, 160), move = "sway", pose = "prowl", rise = "wind", voice = "boss.roar" },
	codex = { hue = rgb(150, 112, 255), accent = rgb(255, 232, 178), move = "flap", pose = "glide", rise = "light", voice = "arcane.burst" },
	storm = { hue = rgb(120, 142, 255), accent = rgb(236, 240, 255), move = "whole", pose = "glide", rise = "bolt", voice = "thunder" },
	furnace = { hue = rgb(255, 92, 34), accent = rgb(255, 206, 110), move = "whole", pose = "tall", rise = "fire", voice = "fire.explode" },
	veil = { hue = rgb(124, 108, 176), accent = rgb(232, 226, 255), move = "sway", pose = "glide", rise = "wind", voice = "void.reverse" },
	venoms = { hue = rgb(122, 200, 62), accent = rgb(236, 255, 170), move = "sway", pose = "prowl", rise = "wind", voice = "reptile.hiss" },
	winter = { hue = rgb(120, 198, 255), accent = rgb(240, 250, 255), move = "fan", pose = "prowl", rise = "ice", voice = "frost.shatter" },
	mountain = { hue = rgb(206, 158, 100), accent = rgb(255, 226, 170), move = "whole", pose = "tall", rise = "stone", voice = "earth.quake" },
	bastion = { hue = rgb(240, 190, 84), accent = rgb(255, 246, 214), move = "whole", pose = "tall", rise = "light", voice = "shield.bang" },
	tide = { hue = rgb(62, 172, 214), accent = rgb(220, 250, 255), move = "sway", pose = "tall", rise = "wind", voice = "water.boom" },
	horizon = { hue = rgb(110, 214, 164), accent = rgb(240, 255, 230), move = "fan", pose = "glide", rise = "light", voice = "bow.release" },
	sky = { hue = rgb(140, 204, 240), accent = rgb(255, 255, 255), move = "flap", pose = "glide", rise = "wind", voice = "wind.big" },
	host = { hue = rgb(206, 82, 62), accent = rgb(255, 232, 170), move = "sway", pose = "tall", rise = "blades", voice = "steps.march" },
	bloom = { hue = rgb(112, 200, 98), accent = rgb(255, 196, 214), move = "sway", pose = "glide", rise = "stone", voice = "plant.creak" },
	dawn = { hue = rgb(255, 196, 92), accent = rgb(255, 250, 226), move = "wheel", pose = "glide", rise = "light", voice = "holy.choir" },
	grave = { hue = rgb(62, 222, 176), accent = rgb(230, 218, 188), move = "whole", pose = "glide", rise = "stone", voice = "ghost.exhale" },
	choir = { hue = rgb(236, 170, 212), accent = rgb(255, 240, 200), move = "whole", pose = "glide", rise = "light", voice = "bell.ring" },
}
local CLASS: { [string]: any } = {
	fighter = { hue = rgb(226, 78, 52), accent = rgb(255, 226, 170), move = "sway", pose = "tall", rise = "fire", voice = "blade.draw" },
	mage = { hue = rgb(142, 116, 255), accent = rgb(230, 224, 255), move = "wheel", pose = "glide", rise = "light", voice = "arcane.burst" },
	assassin = { hue = rgb(168, 96, 214), accent = rgb(255, 220, 236), move = "sway", pose = "prowl", rise = "wind", voice = "void.reverse" },
	tanker = { hue = rgb(222, 172, 96), accent = rgb(255, 238, 196), move = "whole", pose = "tall", rise = "stone", voice = "shield.bang" },
	ranger = { hue = rgb(104, 206, 146), accent = rgb(238, 255, 220), move = "flap", pose = "prowl", rise = "wind", voice = "wind.big" },
	healer = { hue = rgb(255, 206, 112), accent = rgb(255, 250, 230), move = "wheel", pose = "glide", rise = "light", voice = "holy.choir" },
}
-- (six wings are none of the crowns' colors: what bursts and glows round an Arch Monarch is pale morning light, so that
-- the six can be told apart. The armor stays their own)
local SIX: any = { hue = rgb(236, 222, 190), accent = rgb(255, 252, 242), move = "whole", pose = "glide", rise = "light", voice = "holy.choir" }
FormFx.LOOK, FormFx.CLASS = LOOK, CLASS
FormFx.SIX = SIX
local function lookOf(reign: any, class: any, tier: any?): any
	if tier == 4 then
		return SIX
	end
	return LOOK[tostring(reign or "")] or CLASS[tostring(class or "")] or CLASS.fighter
end
local function classOf(ch: Model): string?
	local c = ch:GetAttribute("CombatClass") or ch:GetAttribute("Class")
	return if type(c) == "string" then string.lower(c) else nil
end

-- ── what an S-rank's own form looks like: fewer pieces than any upgrade's, one shape a class ──
local WEAR: { [string]: (any, Color3, Color3) -> () } = {}
function WEAR.fighter(D, hue, _accent)
	-- (a torn war scarf, five tongues of it, the middle ones longest)
	for i = 1, 6 do
		local off = i - 3.5
		D.leaf(V(0.74, 4.6 - math.abs(off) * 0.6, 0.14), CF(off * 0.34, 0.75, 0.62) * A(rad(-46), 0, rad(180 + off * 11)) * CF(0, 2.1, 0), hue:Lerp(Color3.new(), 0.25), hue:Lerp(Color3.new(), 0.48), Enum.Material.Fabric)
	end
	D.leaf(V(1.2, 1.3, 0.5), CF(1.5, 1.15, 0) * A(0, 0, rad(-62)), rgb(66, 58, 62), hue:Lerp(Color3.new(), 0.3))
end
function WEAR.mage(D, hue, accent)
	-- (a broken ring of runes behind the head, six long shards)
	for i = 1, 6 do
		local a = i / 6 * pi * 2
		D.leaf(V(0.56, 2.5, 0.16), CF(0, 1.9, 0.8) * A(0, 0, a) * CF(0, 2.4, 0), hue, accent:Lerp(hue, 0.5), Enum.Material.Glass)
	end
end
function WEAR.assassin(D, hue, _accent)
	for _, s in { -1, 1 } do
		for i = 1, 3 do
			D.leaf(V(0.6, 5.2 - i * 0.6, 0.12), CF(s * (0.25 + i * 0.16), 0.9, 0.6) * A(rad(-62 + i * 10), 0, rad(180 + s * i * 11)) * CF(0, 2.3, 0), rgb(46, 38, 62), hue:Lerp(Color3.new(), 0.45), Enum.Material.Fabric)
		end
	end
end
function WEAR.tanker(D, hue, _accent)
	for _, s in { -1, 1 } do
		for i = 1, 3 do
			D.leaf(V(1.9 - i * 0.2, 2.6, 0.5), CF(s * (1.35 + i * 0.36), 1.55 - i * 0.34, 0) * A(0, 0, -s * rad(34 + i * 22)), rgb(120, 112, 104):Lerp(hue, i * 0.1), rgb(82, 76, 74), Enum.Material.Metal)
		end
	end
end
function WEAR.ranger(D, hue, accent)
	for _, s in { -1, 1 } do
		for i = 1, 4 do
			D.leaf(V(0.66, 2.2 + i * 0.6, 0.12), CF(s * 0.35, 0.9, 0.66) * A(rad(16 + i * 5), 0, -s * rad(14 + i * 17)) * CF(0, 1.3 + i * 0.2, 0), hue:Lerp(Color3.new(), 0.18), accent:Lerp(hue, 0.55), Enum.Material.Fabric)
		end
	end
end
function WEAR.healer(D, hue, accent)
	for i = 1, 8 do
		local a = i / 8 * pi * 2
		D.leaf(V(0.46, if i % 2 == 0 then 2 else 1.2, 0.14), CF(0, 2, 0.75) * A(0, 0, a) * CF(0, if i % 2 == 0 then 2.15 else 1.75, 0), hue, accent, Enum.Material.SmoothPlastic)
	end
end

-- ══ the bodies ═══════════════════════════════════════════════════════════════
local bodies: { [any]: any } = {} -- [ch] = what is on it
local scenes: { [any]: any } = {} -- [ch] = { at, burst, how }
local clockNow = os.clock
local running: any = nil
local function mine(ch: Model): boolean
	return Players.LocalPlayer ~= nil and Players.LocalPlayer.Character == ch
end
local function rootOf(ch: Model): BasePart?
	return ch:FindFirstChild("HumanoidRootPart") :: any
end
local function floorOf(ch: Model, root: BasePart): number
	local hum, leg = ch:FindFirstChildOfClass("Humanoid"), ch:FindFirstChild("Left Leg")
	return root.Position.Y - ((if hum then hum.HipHeight else 0) + root.Size.Y / 2 + (if leg and leg:IsA("BasePart") then leg.Size.Y else 0))
end
local function hold(root: BasePart, folder: Instance, at: CFrame, name: string): (BasePart, Weld)
	local hub = Instance.new("Part")
	hub.Name = name
	hub.Size = V(0.2, 0.2, 0.2)
	hub.Transparency = 1
	hub.CanCollide, hub.CanQuery, hub.CanTouch, hub.Massless, hub.CastShadow, hub.Anchored = false, false, false, true, false, false
	hub.CFrame = root.CFrame * at
	local w = Instance.new("Weld")
	w.Part0, w.Part1, w.C0 = root, hub, at
	w.Parent = hub
	hub.Parent = folder
	return hub, w
end
-- over what they already wear (a Monarch's outfit has a crown and a back piece of its own: Hunter/
-- CrownSets): what the form puts on the back goes behind that, what it puts on the head above it
local LIMB = { Head = true, Torso = true, HumanoidRootPart = true, ["Left Arm"] = true, ["Right Arm"] = true, ["Left Leg"] = true, ["Right Leg"] = true }
local function over(ch: Model, root: BasePart, folder: Instance)
	local back, top = 0.5, 2.2
	local inv = root.CFrame:Inverse()
	for _, p in ch:GetDescendants() do
		if p:IsA("BasePart") and p.Parent ~= folder and not LIMB[p.Name] and p.Transparency < 1 then
			local cf = inv * p.CFrame
			local s, r, u, l = p.Size / 2, cf.RightVector, cf.UpVector, cf.LookVector
			if cf.Z > 0.45 and math.abs(cf.X) < 1.3 and cf.Y > -0.8 and cf.Y < 2 then
				back = math.max(back, cf.Z + math.abs(r.Z) * s.X + math.abs(u.Z) * s.Y + math.abs(l.Z) * s.Z)
			elseif cf.Y > 1.7 and math.abs(cf.X) < 0.9 and math.abs(cf.Z) < 0.9 then
				top = math.max(top, cf.Y + math.abs(r.Y) * s.X + math.abs(u.Y) * s.Y + math.abs(l.Y) * s.Z)
			end
		end
	end
	local near, low = math.huge, math.huge
	local behind, above = {}, {}
	for _, p in folder:GetChildren() do
		local w = p:FindFirstChildOfClass("Weld")
		if p:IsA("BasePart") and w and w.Part0 == root then
			local c = w.C0
			if c.Z > 0.4 then
				table.insert(behind, w)
				near = math.min(near, c.Z)
			elseif c.Y > 1.9 and math.abs(c.X) < 2 then
				table.insert(above, w)
				low = math.min(low, c.Y)
			end
		end
	end
	for _, w in behind do
		w.C0 = CF(0, 0, math.clamp(back - near, 0, 1.3)) * w.C0
	end
	for _, w in above do
		w.C0 = CF(0, math.clamp(top - low, 0, 1.4), 0) * w.C0
	end
end
-- its pieces, hung on hubs by which side of the spine they are on
local function hang(root: BasePart, folder: Instance, move: string): { any }
	local sides: { [string]: { any } } = { L = {}, C = {}, R = {} }
	local sum, n = 0, 0
	for _, p in folder:GetChildren() do
		local w = p:FindFirstChildOfClass("Weld")
		if p:IsA("BasePart") and w and w.Part0 == root then
			local c = w.C0
			local side = "C"
			if move == "wheel" then
				side = if c.Y > 0.7 then "C" else "R"
				if side == "C" then
					sum += c.Y
					n += 1
				end
			elseif move ~= "whole" then
				side = if c.X < -0.22 then "L" elseif c.X > 0.22 then "R" else "C"
			end
			table.insert(sides[side], w)
		end
	end
	local out = {}
	for side, list in sides do
		if #list > 0 and not (move == "wheel" and side == "R") then
			local at = if move == "wheel" then CF(0, sum / math.max(1, n), 0.7) elseif side == "C" then CF(0, 0.4, 0.5) else CF(if side == "L" then -0.3 else 0.3, 0.7, 0.5)
			local hub, w = hold(root, folder, at, "FormHub")
			for _, x in list do
				x.C0 = at:Inverse() * x.C0
				x.Part0 = hub
			end
			table.insert(out, { hub = hub, w = w, at = at, s = if side == "L" then -1 elseif side == "R" then 1 else 0 })
		end
	end
	return out
end
-- how far its two sides are turned at t: `open` 0 folded, 1 open (a little past it on the way)
local function place(b: any, t: number)
	local move, open = b.look.move, b.open
	local shut = 1 - open
	for _, h in b.hubs do
		local cf: CFrame
		if move == "flap" then
			local beat = sin(t * (if b.run then 7 else 2.4))
			cf = A(rad(-10 * shut), h.s * rad(beat * (if b.run then 15 else 9) + 26 * shut), h.s * rad(62 * shut + beat * 5))
		elseif move == "fan" then
			cf = A(rad(sin(t * 1.3) * 2), 0, h.s * rad(74 * shut + sin(t * 1.1) * 3.5 + (if b.run then 8 else 0)))
		elseif move == "sway" then
			local lift = if b.run then 13 else 0
			cf = A(rad(-lift + sin(t * 1.9 + h.s) * 4), 0, h.s * rad(46 * shut) + rad(sin(t * 1.4 + h.s * 0.8) * 3))
		elseif move == "wheel" then
			cf = A(0, 0, t * 0.35 + shut * 2.4) * CF(0, -1.2 * shut, 0)
		else
			cf = A(rad(sin(t * 1.6) * 1.6 + (if b.run then -5 else 0)), 0, 0) * CF(0, sin(t * 1.6) * 0.06 - 1 * shut, -0.35 * shut)
		end
		h.w.C0 = h.at * cf
	end
end

local function trail(parent: Instance, a0: Attachment, a1: Attachment, c: Color3, c1: Color3, life: number, tr: number, name: string): Trail
	local t = Instance.new("Trail")
	t.Name = name
	t.Attachment0, t.Attachment1 = a0, a1
	t.Color = ColorSequence.new(c, c1)
	t.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, tr), NumberSequenceKeypoint.new(1, 1) })
	t.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.1) })
	t.Lifetime = life
	t.LightEmission = 0.6
	t.LightInfluence = 0
	t.FaceCamera = false
	t.MinLength = 0.05
	t.Parent = parent
	return t
end
-- two small lit eyes, and the line each leaves as the head moves
local function eyes(ch: Model, folder: Instance, look: any, small: boolean)
	local head = ch:FindFirstChild("Head")
	if not head or not head:IsA("BasePart") then
		return
	end
	for _, s in { -1, 1 } do
		local e = Instance.new("Part")
		e.Name = "FormEye"
		e.Shape = Enum.PartType.Ball
		e.Size = V(0.17, 0.17, 0.17)
		e.Color, e.Material = look.accent:Lerp(look.hue, 0.3), Enum.Material.Neon
		e.CanCollide, e.CanQuery, e.CanTouch, e.Massless, e.CastShadow, e.Anchored = false, false, false, true, false, false
		local at = CF(s * 0.21, 0.16, -0.56)
		e.CFrame = head.CFrame * at
		local w = Instance.new("Weld")
		w.Part0, w.Part1, w.C0 = head, e, at
		w.Parent = e
		if not small then
			local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
			a0.Position, a1.Position = V(0, 0.09, 0), V(0, -0.09, 0)
			a0.Parent, a1.Parent = e, e
			trail(e, a0, a1, look.accent, look.hue, 0.28, 0.1, "FormEyeTrail")
		end
		e.Parent = folder
	end
end
-- (the last bit before the tip, client/WeaponFx: from the whole blade it was a sheet behind the arm)
local function narrow(ch: Model)
	pcall(function()
		(require((script.Parent :: any).WeaponFx) :: any).trails(ch)
	end)
end
-- the weapon's edge: its own trail's two ends, lit all the while and not only as it strikes
local function edge(ch: Model, b: any)
	narrow(ch)
	local got: Trail? = nil
	for _, d in ch:GetDescendants() do
		if d:IsA("Trail") and d.Name == "WeaponTrail" and d.Attachment0 and d.Attachment1 then
			got = d
			break
		end
	end
	if b.edgeOf == got then
		return
	end
	b.edgeOf = got
	for _, d in b.folder:GetChildren() do
		if d.Name == "FormEdge" then
			d:Destroy()
		end
	end
	if got then
		trail(b.folder, got.Attachment0 :: Attachment, got.Attachment1 :: Attachment, b.look.accent:Lerp(b.look.hue, 0.45), b.look.hue, if b.tier >= 2 then 0.3 else 0.2, 0.25, "FormEdge")
		if b.mine and not b.low then
			-- (yours only: sixteen of them would be sixteen lights. It's one that lies along the blade, never a glow round the whole Hunter)
			local at = (got.Attachment0 :: Attachment).Parent
			if at and at:IsA("BasePart") then
				local l = Instance.new("PointLight")
				l.Name = "FormEdgeLight"
				l.Color, l.Brightness, l.Range, l.Shadows = b.look.hue, 0.9, 7, false
				l.Parent = at
				b.light = l
			end
		end
	end
end
local function lookFor(ch: Model, root: BasePart, look: any, tier: number, ult: boolean): any
	return X.look({ at = root.Position, floor = floorOf(ch, root), hue = look.hue, accent = look.accent, tier = tier, ult = ult, me = mine(ch), model = ch, dir = root.CFrame.LookVector })
end

-- (what an upgraded Hunter carries without the form, out of the same pieces: client/CrownAura)
FormFx.eyes = eyes
function FormFx.lookFor(ch: Model, root: BasePart, look: any, tier: number, ult: boolean): any
	load()
	return lookFor(ch, root, look, tier, ult)
end
function FormFx.lookOf(reign: any, ch: Model): any
	return lookOf(reign, classOf(ch))
end
function FormFx.edge(ch: Model, folder: Instance, look: any, life: number, tr: number)
	narrow(ch)
	for _, d in ch:GetDescendants() do
		if d:IsA("Trail") and d.Name == "WeaponTrail" and d.Attachment0 and d.Attachment1 then
			trail(folder, d.Attachment0, d.Attachment1, look.accent:Lerp(look.hue, 0.6), look.hue, life, tr, "CrownEdge")
			return
		end
	end
end

local function strip(ch: Model, b: any)
	bodies[ch] = nil
	if b.light then
		b.light:Destroy()
	end
	if parts() and not b.going then
		Suit.off(ch, true)
		Aura.off(ch, true)
	end
	b.folder:Destroy()
	if b.worn.Parent then
		b.worn:Destroy() -- (a Monarch's: client/ReignFx.form made it)
	end
	if not next(bodies) and running then
		running:Disconnect()
		running = nil
	end
end
local function step(dt: number)
	local cam = Workspace.CurrentCamera
	local eye = cam and cam.CFrame.Position
	if parts() then
		Aura.step(dt, clockNow(), function(ch: any, a: any): any
			return lookFor(ch, a.root, a.look, 2, false)
		end, X)
	end
	for ch, b in bodies do
		local root = b.root
		if not ch.Parent or not root.Parent then
			strip(ch, b)
			continue
		end
		local now = clockNow()
		if b.going then
			-- (folding: gone when it is shut)
			b.open = math.max(0, b.open - dt / 0.28)
			for p, tr in b.fade do
				p.Transparency = tr + (1 - tr) * (1 - b.open)
			end
			place(b, now - b.at)
			if b.open <= 0 then
				strip(ch, b)
			end
			continue
		end
		local far = eye ~= nil and (eye - root.Position).Magnitude or 0
		b.skip = (b.skip + 1) % (if far > 90 or b.low then 3 else 1)
		if b.skip ~= 0 or far > 260 then
			continue
		end
		local t = now - b.at
		-- (open in a third of a second, a little past it, and back)
		local k = math.clamp(t / 0.34, 0, 1)
		b.open = if k >= 1 then 1 else 1 + 2.2 * (k - 1) ^ 3 + 1.2 * (k - 1) ^ 2
		-- (how fast, from where they were: another Hunter's body has no speed of its own to ask for)
		local here = root.Position
		local pace = V(here.X - b.last.X, 0, here.Z - b.last.Z).Magnitude / math.max(1e-3, now - b.lastT)
		b.last, b.lastT = here, now
		b.pace += (math.min(pace, 60) - b.pace) * math.min(1, dt * 10)
		b.run = b.pace > 6
		place(b, t)
		if now >= b.lookT then
			b.lookT = now + 1
			edge(ch, b)
		end
		-- (prints: a small burnt mark under each other step)
		if b.run and not b.small and (root.Position - b.print).Magnitude > 4.4 then
			b.print = root.Position
			b.foot = -b.foot
			local floor = floorOf(ch, root)
			local side = root.CFrame.RightVector * 0.5 * b.foot
			local hum = ch:FindFirstChildOfClass("Humanoid")
			if hum and hum.FloorMaterial ~= Enum.Material.Air then
				local P = lookFor(ch, root, b.look, 2, false)
				X.mark(P, V(root.Position.X + side.X, floor, root.Position.Z + side.Z), 1.1, 1.5, { embers = false })
			end
		end
		-- (one thin line climbing off them now and then; from SS+ on)
		if b.tier >= 2 and not b.low and not b.suit and now >= b.wispT then
			b.wispT = now + (if b.mine then 0.4 else 0.8)
			local a = now * 5 % (pi * 2)
			local from = V(root.Position.X + cos(a) * 1.7, floorOf(ch, root) + 0.2, root.Position.Z + sin(a) * 1.7)
			X.line(lookFor(ch, root, b.look, 2, false), from, from + V(-sin(a) * 1.4, 4.6, cos(a) * 1.4), 0.16, 0.02, 0.55, { bend = V(cos(a), 0, sin(a)) * 1.1, color = b.look.accent, color1 = b.look.hue, grow = true, tr = 0.25 })
		end
	end
end

-- WHAT ONE BODY CARRIES: up to sixteen of them stand in one city. The biggest pieces stay (they are its
-- outline), a size at a time, so both sides lose the same ones.
local MOST = { own = 44, other = 26, ownLow = 14, otherLow = 9 }
local function thin(folder: Instance, most: number)
	local sizes: { any }, by = {}, {}
	local n = 0
	for _, p in folder:GetChildren() do
		if p:IsA("BasePart") then
			n += 1
			local s = p.Size
			local big = math.max(s.X, s.Y, s.Z)
			local key = math.floor(big * 8 + 0.5)
			if not by[key] then
				by[key] = { big = big, list = {} }
				table.insert(sizes, by[key])
			end
			table.insert(by[key].list, p)
		end
	end
	if n <= most then
		return
	end
	table.sort(sizes, function(a, b)
		return a.big > b.big
	end)
	local kept = 0
	for i, size in sizes do
		local stays = kept + #size.list <= most
		-- (its biggest size alone is over it: every other pair of halves, all the way round)
		local each = if i == 1 and not stays then math.ceil(#size.list / most) else 1
		for k, p in size.list do
			if (stays or i == 1) and (k - 1) // 2 % each == 0 and kept < most then
				kept += 1
			else
				p:Destroy()
			end
		end
	end
end

-- how much of the armor: more of it at each upgrade. An S-rank's class has all of its own at once
local function rankOf(tier: number, small: boolean): number
	return if small then 1 elseif tier == 0 then 3 else tier
end
-- what they are while it is on
local function open(ch: Model, tier: number)
	load()
	local root = rootOf(ch)
	if bodies[ch] or not root then
		return
	end
	local ReignFx = require(script.Parent:WaitForChild("ReignFx")) :: any
	local low = G.low()
	local own = mine(ch)
	local small = low and not own
	local reign = if tier >= 1 then ch:GetAttribute("Reign") else nil
	local class = classOf(ch)
	local six = ch:GetAttribute("UpForm") == 4
	local look = lookOf(reign, class, if six then 4 else nil)
	local worn: Instance? = nil
	local folder = Instance.new("Folder")
	folder.Name = "FormLook"
	-- (their armor: closed round them already if this is the end of its coming)
	local id = parts() and Suit.idFor(reign, class)
	local suit = id and Suit.on(ch, id, { rank = rankOf(tier, small), low = small, plain = six }) or nil
	if suit then
		worn = folder
		Suit.open(ch)
	elseif six then
		worn = folder -- (no pack: the wings alone)
	elseif reign and ReignFx.form(ch, tier, true) then
		worn = ch:FindFirstChild("ReignFormLook")
	end
	if not worn then
		-- (no crown of their own yet: the class's)
		local make = WEAR[class or "fighter"] or WEAR.fighter
		local parts, D = G.dresser(root)
		make(D, look.hue, look.accent)
		for _, p in parts do
			p.Parent = folder
		end
		worn = folder
	end
	if parts() and not six then -- (a crown's fire round the whole body would hide the wings)
		Aura.on(ch, look, tier, { mine = own, low = low })
	end
	thin(worn :: Instance, if own then (if low then MOST.ownLow else MOST.own) else (if low then MOST.otherLow else MOST.other))
	local b: any = {
		tier = tier, look = look, root = root, folder = folder, at = clockNow(), open = 0, run = false, skip = 0,
		mine = own, low = low, small = small, lookT = 0, wispT = clockNow() + 0.6, print = root.Position, last = root.Position, lastT = clockNow(), pace = 0, foot = 1, fade = {},
	}
	b.worn, b.suit = worn, suit
	if suit then
		b.hubs = {}
	else
		over(ch, root, worn :: Instance)
		b.hubs = hang(root, worn :: Instance, look.move)
	end
	if id ~= "form_veil" or not suit then
		eyes(ch, folder, look, small) -- (that hood has its own)
	end
	folder.Parent = ch
	bodies[ch] = b
	ear().on(ch, root, { reign = reign, class = class, tier = tonumber(ch:GetAttribute("UpForm")) or tier, own = own, low = low, look = look })
	if not small then
		edge(ch, b)
	end
	place(b, 0)
	if not running then
		running = RunService.RenderStepped:Connect(step)
	end
end
local function close(ch: Model)
	local b = bodies[ch]
	if not b or b.going then
		return
	end
	b.going = true
	ear().off(ch)
	if parts() then
		Suit.off(ch)
		Aura.off(ch)
	end
	for _, f in { b.folder, ch:FindFirstChild("ReignFormLook") } do
		for _, p in f and f:GetDescendants() or {} do
			if p:IsA("BasePart") and p.Name ~= "FormHub" then
				b.fade[p] = p.Transparency
			elseif p:IsA("Trail") then
				p.Enabled = false
			end
		end
	end
end
function FormFx.out(): number
	local n = 0
	for _ in bodies do
		n += 1
	end
	return n
end

-- is all of it on them? Looked at every few seconds while it lasts. Whatever took it (a coming that went wrong half way,
-- a body that was out of the world for a moment, a film), it is put back: nobody fights in a form nobody sees
FormFx.AGAIN = 2.5
local looked: { [any]: number } = setmetatable({}, { __mode = "k" }) :: any
local function whole(ch: Model, tier: number)
	local s, b = scenes[ch], bodies[ch]
	if s then
		if clockNow() - s.at < s.burst + 1.5 then
			return
		end
		scenes[ch] = nil
	end
	if b and (b.going or b.folder.Parent ~= ch or (b.suit and parts() and not Suit.of(ch))) then
		strip(ch, b)
		b = nil
	end
	if not b then
		open(ch, math.min(tier, 3))
	end
	if tier == 4 then
		local w = arch().of(ch)
		if not w or not w.on then
			arch().put(ch)
		end
	end
end
local function keep(ch: Model, tier: number)
	local n = (looked[ch] or 0) + 1
	looked[ch] = n
	local function again()
		task.delay(FormFx.AGAIN, function()
			if looked[ch] ~= n or ch:GetAttribute("UpForm") ~= tier then
				return
			end
			if ch.Parent then
				local ok, err = pcall(whole, ch, tier)
				if not ok then
					warn("[FormFx] putting it back: " .. tostring(err))
				end
			end
			again()
		end)
	end
	again()
end

-- their UpForm attribute says so (client/Movement). A coming that is being played opens them itself
function FormFx.see(ch: Model)
	local tier = tonumber(ch:GetAttribute("UpForm"))
	if not tier then
		scenes[ch] = nil
		close(ch)
		if Arch then
			Arch.take(ch)
		end
		if parts() and Suit.of(ch) then
			Suit.off(ch) -- (it was still closing round them)
		end
		return
	end
	local b = bodies[ch]
	if b and b.going then
		strip(ch, b)
	end
	keep(ch, tier)
	task.delay(0.12, function()
		-- (the server's word about it comes beside the attribute, before or after)
		if ch:GetAttribute("UpForm") == tier and not scenes[ch] then
			open(ch, math.min(tier, 3))
			if tier == 4 then
				arch().put(ch)
			end
		end
	end)
end

-- ══ the coming ═══════════════════════════════════════════════════════════════
local function helix(P: any, at: Vector3, R: number, high: number, n: number, t0: number, w: number)
	for i = 1, n do
		local a0 = i / n * pi * 2
		X.tail(P, function(t: number): Vector3
			local k = math.clamp(t / 0.5, 0, 1)
			local a = a0 + k * 5.4
			local r = R * (1 - k * 0.45)
			return at + V(cos(a) * r, k * k * high + 0.4, sin(a) * r)
		end, 0.62, { w = w, lag = 0.2, t0 = t0 + (i % 3) * 0.05, color = if i % 2 == 0 then P.hot else P.hue, color1 = P.hue })
	end
end
local RISE: { [string]: (any, Vector3, number, number, number) -> () } = {}
function RISE.light(P, floor, R, tier, t0)
	X.beam(P, floor, floor + V(0, 80, 0), 3.4 + tier * 1.3, { hold = 0.34, t0 = t0, wind = 5 })
	helix(P, floor, R * 0.5, 18, if P.low then 2 else 4, t0, 0.3)
end
function RISE.fire(P, floor, R, tier, t0)
	helix(P, floor, R * 0.42, 26, if P.low then 3 else 8, t0, 0.7)
	X.beam(P, floor, floor + V(0, 46, 0), 2.4 + tier, { hold = 0.2, t0 = t0, tap = true })
	task.delay(t0 + 0.1, X.embers, P, floor, R * 0.6, 2.4)
end
function RISE.wind(P, floor, R, _tier, t0)
	helix(P, floor, R * 0.62, 30, if P.low then 3 else 9, t0, 0.4)
	helix(P, floor, R * 0.3, 40, if P.low then 1 else 4, t0 + 0.06, 0.26)
end
function RISE.bolt(P, floor, R, tier, t0)
	for i = 1, 2 + tier do
		local a = i * 2.4
		X.bolt(P, floor + V(cos(a) * 6, 70, sin(a) * 6), floor + V(cos(a) * (if i == 1 then 0 else R * 0.4), 0, sin(a) * (if i == 1 then 0 else R * 0.4)), { w = if i == 1 then 1.5 else 0.7, life = 0.3, t0 = t0 + (i - 1) * 0.05 })
	end
	helix(P, floor, R * 0.4, 16, 3, t0, 0.26)
end
function RISE.stone(P, floor, R, tier, t0)
	X.spikes(P, floor, R * (0.75 + tier * 0.08), "stone", { t0 = t0, life = 1.1 })
	helix(P, floor, R * 0.45, 20, if P.low then 2 else 5, t0, 0.42)
end
function RISE.ice(P, floor, R, tier, t0)
	X.spikes(P, floor, R * (0.75 + tier * 0.08), "ice", { t0 = t0, life = 1.2 })
	X.beam(P, floor, floor + V(0, 54, 0), 2 + tier * 0.7, { hold = 0.2, t0 = t0, tap = true })
end
function RISE.blades(P, floor, R, tier, t0)
	X.skyRain(P, floor, R * 0.8, 6 + tier * 3, { t0 = t0 - 0.12, over = 0.16, len = 8, w = 0.34, high = 46 })
	X.beam(P, floor, floor + V(0, 70, 0), 2.2 + tier * 0.7, { hold = 0.24, t0 = t0, tap = true })
end
local function say(name: string, at: Vector3, volume: number, pitch: number?)
	G.sound(name, at, volume, pitch)
end
local function mineShake(own: boolean, amount: number, deg: number)
	if own then
		pcall(function()
			local C = require(script.Parent:WaitForChild("CombatFx")) :: any
			C.shake(amount)
			C.punch(deg)
		end)
	end
end
local function characterOf(d: any): Model?
	return G.K.characterOf(d.player)
end
local ON: { [string]: (any, Model, BasePart) -> () } = {}
-- its name, once, in the fight's own line; and under it the one thing your class can do only in it
local function title(ch: Model, tier: number, d: any, look: any)
	pcall(function()
		local Hunter = game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Hunter")
		local Forms = require(Hunter:WaitForChild("Forms")) :: any
		local Notices = require(script.Parent:WaitForChild("Notices")) :: any
		local word = Forms.TIERS[tier].word
		if tier == 4 then
			-- (with THE SYSTEM's weapon in hand: the two are one)
			local armed = ch:GetAttribute("ArchArm") ~= nil
			Notices.fight({ title = "ARCH MONARCH", sub = if armed then "Your weapon and your wings are one" else "Six elements, two on every key", color = Color3.fromRGB(255, 226, 150), hold = 2.2, rank = 2 })
			return
		end
		if tier >= 1 and d.id2 then
			for _, x in (require(Hunter:WaitForChild("Subclasses")) :: any).byId do
				if x.monarch and x.monarch.id == d.id2 then
					word = string.upper((if tier == 1 then x.t1 elseif tier == 2 then x.t2 else x.monarch.title) or word)
					break
				end
			end
		end
		local rule = Forms.RULE[string.lower(tostring(classOf(ch) or d.class or ""))]
		Notices.fight({ title = word, sub = rule and rule.line or nil, color = look.hue:Lerp(look.accent, 0.35), hold = 1.7, rank = 2 })
	end)
end
function ON.go(d, ch, root)
	local tier, burst = math.clamp(tonumber(d.tier) or 0, 0, 3), tonumber(d.burst) or 0.8
	local six = d.tier == 4
	if six then
		arch().put(ch, burst)
	end
	local look = lookOf(if tier >= 1 then d.id2 else nil, d.class, d.tier)
	local own = mine(ch)
	local who = { reign = if tier >= 1 then d.id2 else nil, class = d.class, tier = if six then 4 else tier, own = own, burst = burst, look = look }
	local s = { at = clockNow(), burst = burst, how = "go", tier = tier }
	scenes[ch] = s
	local P = lookFor(ch, root, look, if tier == 0 then 4 else 6, true)
	local floor = V(root.Position.X, P.floor, root.Position.Z)
	local reach = tonumber(d.radius) or 18
	-- (quiet: the floor gives under them, and it runs in)
	X.gather(P, function(): Vector3
		return root.Position
	end, burst, { R = 8 + tier * 3, big = 1 + tier * 0.2, dim = 0.55 })
	X.build(P, function(): Vector3
		return root.Position + V(0, 1, 0)
	end, burst, { kind = if look.rise == "stone" then "rock" elseif look.rise == "blades" then "knife" else "shard", R = 5 + tier, high = 5, n = 8 + tier * 2 })
	X.litter(P, floor, 3.4 + tier * 0.5, { life = burst + 0.5 })
	-- (and the armor comes in out of the air, piece after piece, each home with a knock: legs, chest, back,
	-- arms, and the head last, on the beat before the ground goes)
	local id = parts() and Suit.idFor(if tier >= 1 then d.id2 else nil, d.class)
	local low = G.low() and not own
	local n = 0
	local suit = id and Suit.on(ch, id, { rank = rankOf(tier, low), low = low, plain = six, arrive = math.max(0.12, burst - 0.03), landed = function(_joint: string, limb: any)
		if scenes[ch] ~= s or not limb then
			return
		end
		n += 1
		local at = limb.Position
		if not low then
			X.sparks(P, at, 1.7, { n = 5 * P.q })
			X.core(P, at, 1.3 + n * 0.12, { rays = 0.4 })
		end
		ear().knock(at, n, who)
		mineShake(own, 0.07 + n * 0.012, 0)
	end }) or nil
	ear().coming(ch, root, who)
	task.delay(burst, function()
		if scenes[ch] ~= s or not ch.Parent or not root.Parent then
			return
		end
		local at = root.Position
		local under = V(at.X, P.floor, at.Z)
		P.at = at
		if six then
			-- (six lights come down already, client/ArchFx: one more pillar and nobody saw who stands in them)
			helix(P, under, 6, 18, if P.low then 2 else 4, 0, 0.3)
		else
			RISE[look.rise](P, under, 7 + tier * 2, tier, 0)
		end
		-- (the black frame is yours alone, at SSS+, at most once in two seconds: client/FxPieces)
		X.blow(P, under, if six then 3 elseif tier >= 3 then 6 else 5, { R = reach * 0.62, quiet = true, ground = look.rise ~= "stone", frame = if tier >= 3 and own then { ch } else nil })
		X.shockwall(P, under, reach, { t0 = 0.04, dur = 0.42 })
		ear().burst(ch, root, who)
		mineShake(own, 0.45 + tier * 0.12, -4 - tier)
		if ch:GetAttribute("UpForm") then
			open(ch, tier)
			if parts() and not six then
				Aura.surge(ch, 3.4, 0.7)
			end
			if own then
				title(ch, if six then 4 else tier, d, look)
			end
		elseif suit then
			Suit.off(ch) -- (it was called off)
		end
		task.delay(0.7, function()
			if scenes[ch] == s then
				scenes[ch] = nil
			end
		end)
	end)
end
local function fightLine(o: any)
	pcall(function()
		(require(script.Parent:WaitForChild("Notices")) :: any).fight(o)
	end)
end
-- a step of the quest that wakes it is done: a breath of its light at your feet, and what comes next
function ON.step(d, ch, root)
	local P = lookFor(ch, root, lookOf(nil, d.class), 3, true)
	X.gather(P, function(): Vector3
		return root.Position
	end, 0.4, { R = 6, big = 0.7 })
	ear().quest(root, { class = d.class, own = mine(ch) }, tonumber(d.step) or 1)
	if ch == Players.LocalPlayer.Character and type(d.say) == "string" then
		local n = tonumber(d.n) or 1
		fightLine({ title = string.format("YOUR FORM STIRS  %d/%d", tonumber(d.step) or 1, tonumber(d.of) or 3), sub = "Next: " .. string.lower(string.sub(d.say, 1, 1)) .. string.sub(d.say, 2) .. (if n > 1 then string.format(", %d times", n) else ""), hold = 2.4, rank = 1 })
	end
end
-- (the Arch Monarch's own words: a wing lit on the way there; all six lit in one form; feathers after whoever is near)
function ON.wing(d, ch, root)
	local A = require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("ArchMonarch")) :: any
	local kind = tostring(d.kind)
	local glow = if A.GLOW[kind] then A.glow(kind) else Color3.new(1, 1, 1)
	local P = lookFor(ch, root, { hue = glow, accent = glow }, 5, true)
	local under = V(root.Position.X, P.floor, root.Position.Z)
	X.gather(P, function(): Vector3
		return root.Position + V(0, 2, 0)
	end, 0.5, { R = 11, big = 1.1 })
	say("wind.suck", root.Position, 0.45, 1.1)
	task.delay(0.5, function()
		if root.Parent then
			X.beam(P, under, under + V(0, 60, 0), 2.6, { hold = 0.4, tap = true })
			X.blow(P, under, 4, { R = 9, quiet = true, ground = false })
			X.ring(P, under, 13)
			say("holy.chime", root.Position, 0.8, 0.8 + 0.06 * (tonumber(d.k) or 1))
			mineShake(mine(ch), 0.35, -2)
		end
	end)
	if mine(ch) then
		local k, of = tonumber(d.k) or 1, tonumber(d.of) or 6
		if k >= of then
			fightLine({ title = "SIX WINGS", sub = "Your form is the Arch Monarch now", color = Color3.fromRGB(255, 226, 150), hold = 3, rank = 2 })
		else
			fightLine({ title = string.format("THE WING OF %s  %d/%d", string.upper(A.WORD[kind] or kind), k, of), sub = "A boss of A-rank or more lights the next", color = glow, hold = 2.6, rank = 2 })
		end
	end
end
function ON.six(_d, ch, _root)
	arch().six(ch)
	if mine(ch) then
		fightLine({ title = "ALL SIX ARE LIT", sub = "Six Living Lands is ready", color = Color3.fromRGB(255, 226, 150), hold = 2, rank = 2 })
	end
end
function ON.volley(d, ch, _root)
	arch().volley(ch, d)
end
function ON.cut(d, ch, _root)
	arch().cut(ch, d)
end
function ON.armHit(d, ch, _root)
	arch().armHit(ch, d)
end
function ON.giant(d, ch, _root)
	arch().giant(ch, d)
end
function ON.bud(d, ch, _root)
	arch().bud(ch, d)
	if mine(ch) then
		fightLine({ title = "THE WINGS HOLD", sub = "Once in each form", color = Color3.fromRGB(255, 226, 150), hold = 1.8, rank = 2 })
	end
end
-- they have just grown into one: a small coming of it, and the eyes open for a moment
function ON.woke(d, ch, root)
	local tier = math.clamp(tonumber(d.tier) or 0, 0, 3)
	if d.tier == 4 and mine(ch) then
		arch().ready(ch)
	end
	if d.quest and ch == Players.LocalPlayer.Character then
		-- (the quest that wakes it is done, in the middle of a boss's fight: it is full, and it is theirs)
		local key = "Z"
		pcall(function()
			key = (require(script.Parent:FindFirstChild("Binds") :: any) :: any).label("form") or key
		end)
		fightLine({ title = "YOUR FORM WAKES", sub = if UserInputService.TouchEnabled then "Tap READY to take it" else "Press " .. key .. " to take it", hold = 2.6, rank = 2 })
	end
	local look = lookOf(if tier >= 1 then d.id2 else nil, d.class, d.tier)
	local P = lookFor(ch, root, look, 4, true)
	X.gather(P, function(): Vector3
		return root.Position
	end, 0.6, { R = 8, big = 1 })
	ear().woke(root, { reign = if tier >= 1 then d.id2 else nil, class = d.class, tier = if d.tier == 4 then 4 else tier, own = mine(ch), look = look }, 0.6)
	task.delay(0.6, function()
		if not ch.Parent or not root.Parent then
			return
		end
		local at = root.Position
		local under = V(at.X, P.floor, at.Z)
		P.at = at
		RISE[look.rise](P, under, 5 + tier, tier, 0)
		X.blow(P, under, 4, { R = 7, quiet = true, ground = false })
		mineShake(mine(ch), 0.3, -2)
	end)
end

function ON.finish(d, ch, root)
	local tier, time = math.clamp(tonumber(d.tier) or 0, 0, 3), tonumber(d.time) or 0.45
	local look = lookOf(if tier >= 1 then d.id2 else nil, d.class, d.tier)
	local s = { at = clockNow(), burst = time, how = "finish", tier = tier }
	scenes[ch] = s
	local P = lookFor(ch, root, look, 6, true)
	X.gather(P, function(): Vector3
		return root.Position + V(0, 4, 0)
	end, time, { R = 12, big = 1.6, dim = 0.5 })
	ear().finish(ch, root, { reign = if tier >= 1 then d.id2 else nil, class = d.class, tier = if d.tier == 4 then 4 else tier, own = mine(ch), look = look }, time)
	if parts() then
		Aura.surge(ch, 3, time + 0.2)
	end
	task.delay(time, function()
		if scenes[ch] == s then
			scenes[ch] = nil
		end
		if not root.Parent then
			return
		end
		local at = V(root.Position.X, P.floor, root.Position.Z)
		local k = 0.6 + 0.4 * (tonumber(d.left) or 0)
		local reach = (tonumber(d.radius) or 24)
		RISE[look.rise](P, at, 9 * k, tier, 0)
		X.blow(P, at, 6, { R = reach * 0.6 * k, quiet = true, frame = if mine(ch) then { ch } else nil })
		X.shockwall(P, at, reach, { dur = 0.4 })
		X.ring(P, at, reach * 0.9, { t0 = 0.12 })
		mineShake(mine(ch), 0.6 + 0.3 * k, -6)
	end)
end
ON["end"] = function(d, ch, root)
	-- (its time ran out: it goes quietly. Spent in one blow, the blow was its end)
	if d.why == "over" then
		local b = bodies[ch]
		local P = lookFor(ch, root, b and b.look or lookOf(d.id2, d.class, d.tier), 3, false)
		X.ring(P, V(root.Position.X, P.floor, root.Position.Z), 6)
		ear().over(ch, root, { reign = if (tonumber(d.tier) or 0) >= 1 then d.id2 else nil, class = d.class, tier = tonumber(d.tier) or b and b.tier or 0, own = mine(ch) })
	end
end
-- ══ what their class does only in it (server/HunterLive/FormRules): small, quick, at its true reach ══
local function vec(p: any): Vector3
	return V(p[1], p[2], p[3])
end
local RULE: { [string]: (any, any, Model, BasePart, boolean) -> () } = {}
-- (a crescent as wide as what it cuts, all the way to where it ends)
function RULE.wave(P, d, ch, _root, _own)
	local dir = vec(d.dir)
	local a = V(d.at[1], P.floor + 2.4, d.at[3])
	local _ = ch
	X.airBlade(P, a + dir * 2, a + dir * d.range, d.width * 1.8, { time = d.time })
	X.airBlade(P, a + V(0, 1.6, 0) - dir * 1.5, a + V(0, 1.6, 0) + dir * (d.range - 1.5), d.width * 1.2, { time = d.time, tilt = 24 })
	X.split(P, V(a.X, P.floor, a.Z) + dir * 3, V(a.X, P.floor, a.Z) + dir * d.range, { w = 0.8, speed = d.range / math.max(0.1, d.time), life = 0.7 })
	say("heavy.whoosh", a, 0.45, 1.25)
end
function RULE.echo(P, d, _ch, _root, _own)
	local at = vec(d.at)
	X.bolt(P, at + V(2, 16, 1), at, { w = 0.5, life = 0.2 })
	X.core(P, at, 2.4, { rays = 0.5 })
	X.sparks(P, at, 2.6, { n = 6 * P.q })
	if d.to then
		local to = vec(d.to)
		X.bolt(P, at, to, { w = 0.36, life = 0.22, t0 = 0.05 })
		X.core(P, to, 1.8, { rays = 0.4, t0 = 0.07 })
	end
	say("ab.whoosh", at, 0.3, 1.7)
end
function RULE.cut(P, d, _ch, _root, _own)
	local a, b = vec(d.at), vec(d.to)
	X.smear(P, a, b, { w = 0.8 })
	X.line(P, a, b, 0.5, 0.05, 0.34, { grow = true, color = P.hot, color1 = P.hue })
	for i, p in d.spots or {} do
		X.cut(P, vec(p), V(cos(i * 2.1), sin(i * 2.1), 0.2), 2.6, 0.3, 0.26, { t0 = i * 0.03 })
	end
	if (d.n or 0) > 0 then
		say("blade.hit", b, 0.5, 1.35)
	end
end
-- (the dash is back: a ring at the heel, and a sound you learn)
function RULE.back(P, d, _ch, root, own)
	X.ring(P, V(root.Position.X, P.floor, root.Position.Z), 3.4)
	if own then
		say("blade.draw", vec(d.at), 0.5, 1.6)
	end
end
function RULE.quake(P, d, _ch, _root, own)
	local at = V(d.at[1], P.floor, d.at[3])
	X.ground(P, at, d.radius * 0.28, { life = 0.6 })
	X.ring(P, at, d.radius)
	X.dust(P, at, d.radius * 0.7)
	say("ab.boom.big", at, 0.4, 1.5)
	mineShake(own, 0.25, -1.5)
end
-- (as far as the guard covers; and one plate before each of them: client/FxPieces.plates)
function RULE.shield(P, d, _ch, root, _own)
	X.ring(P, V(root.Position.X, P.floor, root.Position.Z), d.radius, { life = 0.8 })
	for _, p in game:GetService("Players"):GetPlayers() do
		local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if r and (r.Position - root.Position).Magnitude < d.radius then
			X.plates(P, r.Position, r.CFrame.LookVector, 3, { life = 0.7, size = 1.3 })
		end
	end
	say("shield.hit", root.Position, 0.45, 0.8)
	say("bell.chime", root.Position, 0.35, 0.8)
end
function RULE.split(P, d, _ch, _root, _own)
	local at = vec(d.at)
	for i, p in d.spots or {} do
		local to = vec(p)
		if d.back then
			-- (out behind it, round, and back in)
			local far = at + V(cos(i) * 7, 3, sin(i) * 7)
			X.tail(P, function(t: number): Vector3
				local k = math.clamp(t / 0.16, 0, 1)
				return at:Lerp(far, sin(k * pi))
			end, 0.24, { w = 0.24, lag = 0.1, color = P.hot, color1 = P.hue })
		else
			X.line(P, at, to, 0.3, 0.08, 0.22, { grow = true, color = P.hot, color1 = P.hue })
		end
		X.core(P, to, 1.6, { rays = 0.4, t0 = 0.12 })
	end
	say("ab.whoosh", at, 0.25, 2)
end
-- (a thread of light from the foe it was struck out of to each it mends)
function RULE.mend(P, d, _ch, _root, _own)
	local at = vec(d.at)
	for i, p in d.spots or {} do
		local to = vec(p) + V(0, 0.6, 0)
		local side = V(cos(i * 2), 1.4, sin(i * 2)) * 2.4
		X.tail(P, function(t: number): Vector3
			local k = math.clamp(t / 0.32, 0, 1)
			return at:Lerp(to, k * k) + side * sin(k * pi)
		end, 0.4, { w = 0.34, lag = 0.14, color = P.accent, color1 = P.hue })
		X.core(P, to, 1.8, { soft = true, t0 = 0.3 })
	end
	if #(d.spots or {}) > 0 then
		say("heal.fall", at, 0.3, 1.25)
	end
end
function ON.rule(d, ch, root)
	local cam = Workspace.CurrentCamera
	if cam and (cam.CFrame.Position - root.Position).Magnitude > 170 then
		return
	end
	local f = RULE[tostring(d.what)]
	if f then
		local own = mine(ch)
		-- (somebody else's, on Low: only what reaches you too)
		if G.low() and not own and d.what ~= "wave" and d.what ~= "shield" then
			return
		end
		f(lookFor(ch, root, lookOf(if (d.tier or 0) >= 1 then d.id2 else nil, d.class, d.tier), 3, false), d, ch, root, own)
	end
end
function FormFx.on(d: any): boolean
	load()
	local ch = type(d) == "table" and characterOf(d)
	local root = ch and rootOf(ch)
	local f = ON[tostring(d.how)]
	if not f or not ch or not root then
		return false
	end
	local ok, err = pcall(f, d, ch, root)
	if not ok then
		warn("[FormFx] " .. tostring(d.how) .. ": " .. tostring(err))
		if d.how == "go" then
			scenes[ch] = nil -- (without its coming, then, but not without its look)
			FormFx.see(ch)
		end
	end
	return ok
end

-- its colour on this body (the slot's fill: client/UI/FormSlot)
function FormFx.colorOf(ch: Model, tier: number?): Color3
	return lookOf(if (tier or 0) >= 1 then ch:GetAttribute("Reign") else nil, classOf(ch), tier).hue
end
-- yours is full: one sound, and one ring of its light at your feet
function FormFx.ready(ch: Model)
	load()
	local root = rootOf(ch)
	if root then
		local P = lookFor(ch, root, lookOf(ch:GetAttribute("Reign"), classOf(ch), ch:GetAttribute("FormTier")), 3, false)
		X.ring(P, V(root.Position.X, P.floor, root.Position.Z), 7)
		X.core(P, root.Position, 3, { soft = true })
		ear().ready(root, { reign = ch:GetAttribute("Reign"), class = classOf(ch), tier = tonumber(ch:GetAttribute("FormTier")) or 1, own = mine(ch), look = lookOf(ch:GetAttribute("Reign"), classOf(ch), ch:GetAttribute("FormTier")) })
		if parts() then
			Suit.expect(ch) -- (its armor's meshes, before it is asked for)
		end
	end
end

-- ══ how it stands and runs (client/PlayerAnim.poseOf, its last word) ═════════
-- root { forward, turn, side, up }, arms { forward, out }, legs { forward, out }, as there
local IDLE = {
	glide = { root = { -3, 0, 0, 0.42 }, neck = { 4, 0, 0 }, ra = { -10, 26 }, la = { -10, 26 }, rl = { -8, 4 }, ll = { -24, 5 }, off = true },
	prowl = { root = { 15, 0, 0, -0.18 }, neck = { -14, 0, 0 }, ra = { 14, 22 }, la = { 14, 22 }, rl = { 20, 8 }, ll = { -26, 9 } },
	tall = { root = { -5, 0, 0, 0 }, neck = { 3, 0, 0 }, ra = { -4, 24 }, la = { -4, 24 }, rl = { 4, 11 }, ll = { -4, 11 } },
}
local RUN = {
	glide = { root = { 24, 0, 0, 0.5 }, neck = { -20, 0, 0 }, ra = { -46, 24 }, la = { -46, 24 }, rl = { -34, 4 }, ll = { -50, 5 }, off = true, legs = 0.9 },
	prowl = { root = { 28, 0, 0, -0.12 }, neck = { -24, 0, 0 }, ra = { -58, 16 }, la = { -58, 16 }, legs = 0 },
	tall = { root = { 11, 0, 0, 0 }, neck = { -9, 0, 0 }, ra = { -24, 30 }, la = { -24, 30 }, legs = 0 },
}
local COIL = { root = { 26, 0, 0, -0.62 }, neck = { 16, 0, 0 }, ra = { 48, -26 }, la = { 48, -26 }, rl = { 40, 7 }, ll = { -30, 7 } }
local BURST = { root = { -15, 0, 0, 0.7 }, neck = { -20, 0, 0 }, ra = { -26, 66 }, la = { -26, 66 }, rl = { -6, 11 }, ll = { -20, 9 }, off = true }
local LIFT = { root = { -14, 0, 0, 0.9 }, neck = { -12, 0, 0 }, ra = { 168, 8 }, la = { 168, 8 }, rl = { -14, 5 }, ll = { -34, 5 }, off = true }
local SLAM = { root = { 36, 0, 0, -0.75 }, neck = { -20, 0, 0 }, ra = { 62, 6 }, la = { 62, 6 }, rl = { 48, 8 }, ll = { -34, 8 } }
local function ease(k: number): number
	k = math.clamp(k, 0, 1)
	return k * k * (3 - 2 * k)
end
-- (a move that holds the whole body for a moment: client/ArchFx)
local DIVE = { root = { 118, 0, 0, 0 }, neck = { -58, 0, 0 }, ra = { -34, 16 }, la = { -34, 16 }, rl = { -8, 3 }, ll = { -20, 4 }, off = true }
local HOLD: { [string]: any } = { lift = LIFT, dive = DIVE, slam = SLAM, burst = BURST, coil = COIL }
local holds: { [Model]: any } = setmetatable({}, { __mode = "k" }) :: any
function FormFx.hold(ch: Model, name: string, time: number)
	holds[ch] = { pose = HOLD[name], at = clockNow(), time = time }
end
local function toward(p: any, pose: any, w: number, arms: number, legs: number)
	if w <= 0.001 then
		return
	end
	for name, k in { root = w, neck = w, ra = w * arms, la = w * arms, rl = w * legs, ll = w * legs } do
		local src, dst = pose[name], p[name]
		if src and dst then
			for i = 1, #src do
				dst[i] = (dst[i] or 0) * (1 - k) + src[i] * k
			end
		end
	end
	if pose.off then
		p.plant = (p.plant or 0) * (1 - w)
	end
end
function FormFx.pose(t: any, p: any, speed: number, clock: number)
	local ch = t.model
	local s = scenes[ch]
	if s then
		local e = clockNow() - s.at
		if s.how == "go" then
			if e < s.burst then
				toward(p, COIL, ease(e / 0.3), 1, 1)
			else
				local out = e - s.burst
				toward(p, BURST, ease(out / 0.08) * (1 - ease((out - 0.35) / 0.3)), 1, 1)
			end
		elseif e < s.burst then
			toward(p, LIFT, ease(e / (s.burst * 0.8)), 1, 1)
		end
	end
	local h = holds[ch]
	if h then
		local e = clockNow() - h.at
		if e < h.time + 0.25 then
			toward(p, h.pose, ease(e / 0.12) * (1 - ease((e - h.time) / 0.25)), 1, 1)
			return
		end
		holds[ch] = nil
	end
	local b = bodies[ch]
	if not b then
		return
	end
	-- (in and out of it a little at a time: never a jump)
	b.w = math.clamp((b.w or 0) + (if b.going then -0.12 else 0.06), 0, 1)
	if s or ch:GetAttribute("Riding") or ch:GetAttribute("Mounted") then
		return
	end
	local kind = b.look.pose
	local go = math.clamp((speed - 2) / 10, 0, 1)
	-- (the fight's own stance and blows keep the arms, and most of the body)
	local free = 1 - math.clamp((t.w and t.w.upper) or 0, 0, 1)
	local calm = b.w * (0.35 + 0.65 * free)
	local bob = if kind == "glide" then sin(clock * 2.1) * 0.12 * (0.4 + 0.6 * free) else 0
	toward(p, IDLE[kind], calm * (1 - go), free, if free > 0.5 then 1 else 0)
	toward(p, RUN[kind], calm * go, free, RUN[kind].legs * free)
	p.root[4] = (p.root[4] or 0) + bob * b.w
end
FormFx.SLAM = SLAM
return FormFx
