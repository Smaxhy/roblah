--[[
	WHAT A MONARCH LEAVES STANDING, DRAWN (BitLeveling, ORIGINAL; Hunter/Reign,
	server/HunterLive/Reigns). Two kinds of thing:

	  { fx = "reign", id, ev, player, ... }    what stands in the world: a blade, a patch of roots.
	                                           It is there exactly as long as it works.
	  their moves                              client/PlayFx hands each beat to MOVES[play][ev] below:
	                                           ONE call a beat, so a richer look can take its place

		ReignFx.on(msg)
		ReignFx.join(ON, kit, tools)     (client/PlayFx, as it starts: adds the moves' beats)
		ReignFx.form(ch, tier) -> bool   the upgraded form's look on a body; false: none of its own
		ReignFx.out() -> number          things standing now (tests read it)

	Built with client/SkillFx's own tools: no second effects system. Solid shapes first, very little
	glow. At most CAP things of everybody's together (LOW of them on Low graphics; yours come first).
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReignFx = {}

local V = Vector3.new
local CAP, LOW = 70, 16
local STEEL = Color3.fromRGB(206, 216, 232)
local EDGE = Color3.fromRGB(240, 246, 255)
local GRIP = Color3.fromRGB(44, 52, 82)
local BARK = Color3.fromRGB(92, 70, 48)
local LEAF = Color3.fromRGB(92, 168, 84)
local PETAL = Color3.fromRGB(246, 196, 214)

local K: any = nil
local function kit(): any
	if not K then
		K = (require(script.Parent:WaitForChild("SkillFx")) :: any).kit
	end
	return K
end
local function low(): boolean
	local ok, is = pcall(function()
		return (require(script.Parent:WaitForChild("Graphics")) :: any).applied == "low"
	end)
	return ok and is == true
end
local function me(id: any): boolean
	local p = Players.LocalPlayer
	return p ~= nil and p.UserId == id
end

-- ── what stands: [who .. ":" .. id] = { parts, untilT, step? } ──
local live: { [string]: any } = {}
local order: { string } = {}
local running: any = nil
local function gone(key: string, fade: number?)
	local h = live[key]
	if not h then
		return
	end
	live[key] = nil
	local at = table.find(order, key)
	if at then
		table.remove(order, at)
	end
	for _, p in h.parts do
		if p.Parent then
			K.tween(p, fade or 0.3, { Transparency = 1 })
			K.debris(p, (fade or 0.3) + 0.1)
		end
	end
end
local function stand(d: any, id: number, parts: { BasePart }, left: number, step: any?): any
	local key = tostring(d.player) .. ":" .. id
	gone(key, 0.05)
	local most = if low() then LOW else CAP
	if #order >= most then
		-- (the oldest of somebody else's goes first)
		local mine = tostring(Players.LocalPlayer and Players.LocalPlayer.UserId) .. ":"
		local out = order[1]
		for _, k in order do
			if string.sub(k, 1, #mine) ~= mine then
				out = k
				break
			end
		end
		gone(out, 0.1)
	end
	local h = { parts = parts, untilT = os.clock() + left + 1, step = step, t = 0 }
	live[key] = h
	table.insert(order, key)
	if not running then
		running = RunService.RenderStepped:Connect(function(dt: number)
			local now = os.clock()
			for k, x in live do
				if now > x.untilT then
					gone(k)
				elseif x.step then
					x.t += dt
					local ok = pcall(x.step, x, dt, x.t)
					if not ok then
						x.step = nil
					end
				end
			end
		end)
	end
	return h
end
local function of(d: any, id: number): any
	return live[tostring(d.player) .. ":" .. id]
end
function ReignFx.out(): number
	return #order
end

local function solid(props: any, life: number): BasePart
	props.Material = props.Material or Enum.Material.SmoothPlastic
	props.CastShadow = false
	return K.part(props, life)
end
local function sound(name: string, at: Vector3, volume: number, pitch: number?)
	pcall(function()
		(require(script.Parent:WaitForChild("WorldSfx")) :: any).play(name, at, { volume = volume, pitch = pitch })
	end)
end

-- ══ standing blades ══════════════════════════════════════════════════════════
-- a plain long sword, point down in the ground: blade, edge, guard, grip
local SWORD = {
	{ V(0.5, 4.2, 0.12), CFrame.new(0, 2.1, 0), STEEL, Enum.Material.Metal },
	{ V(0.1, 4.2, 0.16), CFrame.new(0.25, 2.1, 0), EDGE, Enum.Material.SmoothPlastic },
	{ V(1.5, 0.2, 0.3), CFrame.new(0, 4.3, 0), GRIP, Enum.Material.Metal },
	{ V(0.24, 1.1, 0.24), CFrame.new(0, 4.95, 0), GRIP, Enum.Material.SmoothPlastic },
}
local function sword(life: number): { BasePart }
	local out = {}
	for _, s in SWORD do
		table.insert(out, solid({ Size = s[1], Color = s[3], Material = s[4], CFrame = CFrame.new(0, -500, 0) }, life))
	end
	return out
end
local function lay(parts: { BasePart }, cf: CFrame)
	for i, s in SWORD do
		if parts[i] then
			parts[i].CFrame = cf * s[2]
		end
	end
end
-- a sword lying along its flight, point first
local function flying(at: Vector3, dir: Vector3): CFrame
	return CFrame.lookAt(at, at + dir) * CFrame.Angles(math.rad(90), 0, 0) * CFrame.new(0, -2.5, 0)
end

local edges: { [string]: (any) -> () } = {}
function edges.blade(d)
	local at = K.v3(d.at)
	local ground = V(at.X, (d.floor or at.Y - 3), at.Z)
	local lean = CFrame.Angles(math.rad(6 + (d.n % 5) * 3), (d.n * 2.4) % 6.28, 0)
	local rest = CFrame.new(ground - V(0, 0.9, 0)) * lean
	local parts = sword((d.left or 25) + 3)
	stand(d, d.n, parts, d.left or 25, function(h, _dt, t)
		-- (it drops in, hums once, and stands still: nothing to move after that)
		local k = math.clamp(t / 0.12, 0, 1)
		lay(h.parts, rest + V(0, (1 - k * k) * 14, 0))
		if k >= 1 then
			h.step = nil
			K.disc(ground + V(0, 0.1, 0), 2.2, EDGE, 0.25)
			sound("blade.hit", at, 0.3, 1.25)
		end
	end)
end
local function fly(d: any, id: number, to: Vector3, time: number, atEnd: (() -> ())?)
	local h = of(d, id)
	if not h then
		return
	end
	local from = h.parts[1] and h.parts[1].Position or to
	local dir = to - from
	if dir.Magnitude < 0.5 then
		gone(tostring(d.player) .. ":" .. id, 0.1)
		return
	end
	h.t = 0
	h.untilT = os.clock() + time + 0.4
	h.step = function(x: any, _dt: number, t: number)
		local k = math.clamp(t / time, 0, 1)
		lay(x.parts, flying(from:Lerp(to, k * k), dir.Unit))
		if k >= 1 then
			x.step = nil
			gone(tostring(d.player) .. ":" .. id, 0.08)
			if atEnd then
				atEnd()
			end
		end
	end
	K.slash(from, to, EDGE, 0.5, time + 0.12)
end
function edges.home(d)
	local to = K.v3(d.to)
	for _, id in d.ids or {} do
		fly(d, id, to, 0.16)
	end
	if #(d.ids or {}) > 0 then
		sound("blade.swish", to, 0.55, 0.85)
	end
end
function edges.thrown(d)
	local to = K.v3(d.to)
	for _, id in d.ids or {} do
		fly(d, id, to, 0.12, function()
			K.flash(to, EDGE, 3, 0.15, false)
		end)
	end
	sound("blade.swish", to, 0.5, 1.15)
end
function edges.broke(d)
	for _, id in d.ids or {} do
		local h = of(d, id)
		if h and d.to then
			local at = h.parts[1].Position
			K.slash(at, K.v3(d.to), EDGE, 0.7, 0.18)
			K.burst(at, { color = STEEL, size = NumberSequence.new(0.35, 0), life = { 0.2, 0.45 }, speed = { 10, 22 }, light = 0 }, 8)
			sound("blade.hit", at, 0.5, 0.9)
		end
		gone(tostring(d.player) .. ":" .. id, 0.08)
	end
end
function edges.taken(d)
	for _, id in d.ids or {} do
		gone(tostring(d.player) .. ":" .. id, 0.1)
	end
end
function edges.rise(d)
	for _, id in d.ids or {} do
		local h = of(d, id)
		if h then
			local from = h.parts[1].CFrame
			h.t, h.untilT = 0, os.clock() + 2.4
			h.step = function(x: any, _dt: number, t: number)
				lay(x.parts, CFrame.new(from.Position + V(0, math.min(30, t * t * 14), 0)))
			end
		end
	end
end

-- ══ living roots ═════════════════════════════════════════════════════════════
local bloom: { [string]: (any) -> () } = {}
function bloom.roots(d)
	local at = K.v3(d.at)
	local y = (d.floor or at.Y - 3) + 0.05
	local r, left = d.radius or 8, d.left or 5
	local parts, rest = {}, {}
	local function add(size: Vector3, cf: CFrame, color: Color3)
		table.insert(parts, solid({ Size = size, CFrame = cf - V(0, size.Y + 1, 0), Color = color, Material = if color == BARK then Enum.Material.Wood else Enum.Material.Grass }, left + 3))
		table.insert(rest, cf)
	end
	local few = low() or not me(d.player)
	if d.to then
		-- (a path: roots down both of its sides)
		local to = K.v3(d.to)
		local off = V(to.X - at.X, 0, to.Z - at.Z)
		local dir = if off.Magnitude > 0.5 then off.Unit else V(0, 0, -1)
		local side = V(-dir.Z, 0, dir.X)
		local n = math.clamp(math.floor(off.Magnitude / (if few then 9 else 5)), 1, 8)
		for i = 0, n do
			for _, s in { -1, 1 } do
				local p = V(at.X, y, at.Z) + dir * (off.Magnitude * i / n) + side * s * (r * 0.75)
				add(V(0.7, 0.6, 4.4), CFrame.lookAt(p, p + dir) * CFrame.Angles(0, s * 0.3, 0), if i % 3 == 2 then LEAF else BARK)
			end
		end
	else
		-- (arms of root from the middle out: how far they go is how far it reaches)
		local wide = r > 30
		local n = if wide then (if few then 10 else 18) elseif few then 6 else 9
		for i = 1, n do
			local a = i / n * math.pi * 2 + (d.n % 7)
			local dir = V(math.cos(a), 0, math.sin(a))
			local len = r * 0.55
			local mid = V(at.X, y, at.Z) + dir * (r - len / 2)
			add(V(if wide then 1.6 else 0.7, if wide then 1.4 else 0.7, len), CFrame.lookAt(mid, mid + dir) * CFrame.Angles(math.rad(4), 0, (i % 3 - 1) * 0.3), if i % 3 == 0 then LEAF else BARK)
			if i % 2 == 0 and not few then
				local tip = V(at.X, y, at.Z) + dir * r * 0.97
				add(V(0.5, 1.6, 0.5), CFrame.new(tip + V(0, 0.6, 0)) * CFrame.Angles(math.rad(14) * dir.Z, 0, -math.rad(14) * dir.X), BARK)
			end
		end
	end
	local origin = V(at.X, 0, at.Z)
	stand(d, d.n, parts, left, function(h, _dt, t)
		local k = math.clamp(t / 0.35, 0, 1)
		k = 1 - (1 - k) * (1 - k)
		local shift = V(0, 0, 0)
		if d.follow then
			local ch = K.characterOf(d.player)
			local root = ch and ch:FindFirstChild("HumanoidRootPart") :: any
			if root then
				shift = V(root.Position.X, 0, root.Position.Z) - origin
			end
		elseif k >= 1 then
			h.step = nil
		end
		for i, p in h.parts do
			p.CFrame = rest[i] + shift - V(0, (1 - k) * 3, 0)
		end
	end)
	if not d.follow then
		sound("earth.scrape", at, 0.3, 1.1)
	end
end
function bloom.gone(d)
	for _, id in d.ids or {} do
		gone(tostring(d.player) .. ":" .. id, 0.4)
	end
end
edges.gone = bloom.gone
function bloom.blood(d)
	local ch = K.characterOf(d.player)
	local root = ch and ch:FindFirstChild("HumanoidRootPart") :: any
	if root and (d.share or 0) > 0 then
		K.burst(root.Position, { color = Color3.fromRGB(190, 40, 56), size = NumberSequence.new(0.28, 0), life = { 0.25, 0.5 }, speed = { 5, 11 }, light = 0 }, if me(d.player) then 9 else 4)
	end
end
function bloom.barkHit(d)
	local ch = K.characterOf(d.player)
	local root = ch and ch:FindFirstChild("HumanoidRootPart") :: any
	if root then
		K.burst(root.Position, { color = BARK, size = NumberSequence.new(0.4, 0.1), life = { 0.25, 0.5 }, speed = { 8, 16 }, light = 0 }, if d.gone then 16 else 7)
		sound(if d.gone then "shield.bang" else "earth.crack", root.Position, 0.4, 1.1)
	end
end

local WORLD: { [string]: any } = { edges = edges, bloom = bloom }
function ReignFx.on(d: any): boolean
	local set = type(d) == "table" and WORLD[d.id]
	local f = set and set[d.ev]
	if not f then
		return false
	end
	kit()
	local ok, err = pcall(f, d)
	if not ok then
		warn("[ReignFx] " .. tostring(d.id) .. " " .. tostring(d.ev) .. ": " .. tostring(err))
	end
	return ok
end

-- ══ THE MOVES: one call a beat ═══════════════════════════════════════════════
local MOVES: { [string]: { [string]: (any, any, any) -> () } } = {}
ReignFx.MOVES = MOVES
MOVES.reign_edges = {
	cut = function(d, I, T)
		local tilt = ({ 0.55, -0.55, 0.05 })[d.k or 1]
		K.crescent(CFrame.lookAt(T.up(I.at, 1), T.up(I.at, 1) + I.dir) * CFrame.Angles(0, 0, tilt), I.radius * (0.75 + (d.k or 1) * 0.12), I.pal.core, 0.24, 14, 0.7 + (d.k or 1) * 0.2)
	end,
	step = function(_d, I, T)
		K.ghost(CFrame.lookAt(I.at, I.at + I.dir), I.pal.core, 0.35)
		K.slash(T.up(I.at), T.up(I.to), EDGE, 0.8, 0.26)
		T.small(I, I.to)
	end,
	mark = function(d, I, T)
		T.stand(d, "mark", T.edge(I, I.at, I.radius, d.time or 0.4), d.time or 0.4)
	end,
	shut = function(d, I, T)
		T.drop(d.n, "mark", 0.1)
		T.land(I, I.at, I.radius, 1)
	end,
	bow = function(_d, I)
		K.ring(I.ground(I.at), 6, 2, EDGE, 0.35, 10, 1)
	end,
	line = function(_d, I, T)
		K.slash(T.up(I.at, 1), T.up(I.to, 1), I.pal.core, 1.6, 0.3)
		K.slash(T.up(I.at, 1), T.up(I.to, 1), EDGE, 0.5, 0.36)
	end,
	lattice = function(d, _I, T)
		for i = 2, #(d.path or {}) do
			K.slash(T.up(K.v3(d.path[i - 1]), 1), T.up(K.v3(d.path[i]), 1), EDGE, 0.9, 0.3)
		end
	end,
}
MOVES.reign_edges_crown = {
	rise = function(d, I, T)
		T.stand(d, "edge", T.edge(I, I.at, I.radius, d.time or 2), d.time or 2)
	end,
	fall = function(d, I, T)
		-- (a grid of falling steel, denser for each blade that was standing)
		local n = K.Q(8 + (d.had or 0) * 2)
		for i = 1, n do
			local a = (i * 2.399 + (d.k or 1))
			local r = I.radius * math.sqrt(i / n)
			local p = I.ground(I.at + V(math.cos(a) * r, 0, math.sin(a) * r))
			K.slash(p + V(0, 26, 0), p, EDGE, 0.9, 0.22)
			if i % 3 == 0 then
				K.spike(p, 4, 0.5, STEEL, Enum.Material.Metal, 0.8, V(0.1, 0, 0.1))
			end
		end
		if d.k == 3 then
			T.drop(d.n, "edge", 0.2)
			T.land(I, I.at, I.radius * 0.7, 2)
		end
	end,
	home = function(d, I, T)
		local to = K.v3(d.to)
		for i = 1, K.Q(10 + (d.had or 0) * 2) do
			local a = i * 2.399
			local r = I.radius * (0.4 + 0.6 * (i % 5) / 4)
			K.slash(I.ground(I.at + V(math.cos(a) * r, 0, math.sin(a) * r)) + V(0, 1.5, 0), T.up(to, 1), EDGE, 0.7, 0.3)
		end
		K.flash(T.up(to, 1), EDGE, 6, 0.2, true)
	end,
}
MOVES.reign_bloom = {
	seed = function(_d, I, T)
		K.shoot(I, T.up(I.at), T.up(I.to, 0.5), 0.9, 180)
	end,
	sprout = function(_d, I, T)
		T.land(I, I.at, I.radius * 0.6, 0.7)
	end,
	road = function(_d, I, T)
		K.slash(T.up(I.at, 0.5), T.up(I.to, 0.5), PETAL, 1.2, 0.4)
		K.burst(I.to, { color = PETAL, size = NumberSequence.new(0.35, 0.1), life = { 0.5, 1 }, speed = { 3, 9 }, light = 0 }, 14)
	end,
	grove = function(_d, I, T)
		T.land(I, I.at, I.radius * 0.8, 0.8)
	end,
	reap = function(_d, I)
		K.ring(I.ground(I.at), I.radius, 2, I.pal.core, 0.4, 14, 1.5)
		K.flash(I.at, I.pal.glow, 6, 0.2, true)
	end,
	bound = function(d, I, T)
		local pts = T.points(d)
		for i = 2, #pts do
			T.stand(d, "tie" .. i, { T.bar(pts[i - 1], pts[i], 0.35, BARK, d.left or 4, Enum.Material.Wood) }, d.left or 4)
		end
		T.land(I, I.at, I.radius * 0.6, 0.7)
	end,
	bark = function(_d, I)
		K.ring(I.ground(I.at), 7, 2, BARK, 0.4, 12, 2)
	end,
	burst = function(_d, I, T)
		for i = 1, K.Q(12) do
			local a = i / 12 * math.pi * 2
			local dir = V(math.cos(a), 0, math.sin(a))
			K.spike(I.ground(I.at + dir * 4), 3.4, 0.5, BARK, Enum.Material.Wood, 0.35, dir * 0.9)
		end
		T.land(I, I.at, I.radius, 1.1)
	end,
}
MOVES.reign_bloom_crown = {
	city = function(d, I, T)
		for _, p in T.points(d) do
			K.spike(I.ground(p), 5, 0.9, BARK, Enum.Material.Wood, d.left or 6, V(0.15, 0, 0.1))
		end
		T.land(I, I.at, I.radius * 0.6, 1.4)
	end,
	flower = function(_d, I, T)
		for i = 1, K.Q(16) do
			local a = i * 2.399
			local p = I.ground(I.at + V(math.cos(a), 0, math.sin(a)) * I.radius * math.sqrt(i / 16))
			K.burst(p + V(0, 1, 0), { color = PETAL, size = NumberSequence.new(0.7, 0.2), life = { 0.8, 1.6 }, speed = { 8, 18 }, light = 0 }, 5)
		end
		T.land(I, I.at, I.radius, 2)
	end,
}
-- (client/PlayFx, as it starts)
function ReignFx.join(ON: any, k: any, tools: any)
	K = k
	for play, set in MOVES do
		local out = {}
		for ev, fn in set do
			out[ev] = function(d: any, I: any)
				fn(d, I, tools)
			end
		end
		ON[play] = out
	end
end

-- ══ THE FORM: what a Monarch looks like while it is on ═══════════════════════
-- a few solid pieces welded to the body (R6: no limb is touched, nothing collides, nothing glows
-- but a small light), so the shape against the street tells you who it is
local FORMS: { [string]: (Model, BasePart, number) -> { BasePart } } = {}
local function piece(root: BasePart, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?): BasePart
	local p = Instance.new("Part")
	p.Name = "ReignForm"
	p.Size, p.Color, p.Material = size, color, mat or Enum.Material.Metal
	p.CanCollide, p.CanQuery, p.CanTouch, p.Massless, p.CastShadow, p.Anchored = false, false, false, true, false, false
	p.CFrame = root.CFrame * cf
	local w = Instance.new("Weld")
	w.Part0, w.Part1, w.C0 = root, p, cf
	w.Parent = p
	return p
end
function FORMS.edges(_ch, root, tier)
	-- (long blades fanned behind the back, like the spokes of a wheel half risen)
	local out = {}
	local n = ({ 3, 5, 7 })[tier]
	for i = 1, n do
		local a = (i - (n + 1) / 2) * math.rad(26)
		local cf = CFrame.new(0, 0.6, 1.5) * CFrame.Angles(math.rad(-8), 0, a) * CFrame.new(0, 3.1, 0)
		table.insert(out, piece(root, V(0.42, 3.4, 0.1), cf, STEEL))
		table.insert(out, piece(root, V(0.9, 0.14, 0.2), cf * CFrame.new(0, -1.8, 0), GRIP))
	end
	return out
end
function FORMS.bloom(_ch, root, tier)
	-- (a crown of branches, and leaves down the back like a mantle)
	local out = {}
	local n = ({ 4, 6, 8 })[tier]
	for i = 1, n do
		local a = i / n * math.pi * 2
		table.insert(out, piece(root, V(0.16, 1.1, 0.16), CFrame.new(0, 2.5, 0) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0.3, -0.75) * CFrame.Angles(math.rad(-24), 0, 0), BARK, Enum.Material.Wood))
	end
	for i = 1, tier + 2 do
		local x = (i - (tier + 3) / 2) * 0.62
		table.insert(out, piece(root, V(0.6, 2.6, 0.14), CFrame.new(x, -0.3 - math.abs(x) * 0.3, 0.72) * CFrame.Angles(math.rad(10), 0, x * -0.14), LEAF, Enum.Material.Grass))
	end
	return out
end
function ReignFx.form(ch: Model, tier: number?): boolean
	local old = ch:FindFirstChild("ReignFormLook")
	if not tier then
		if old then
			old:Destroy()
		end
		return false
	end
	local make = FORMS[tostring(ch:GetAttribute("Reign") or "")]
	local root = ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not make or not root then
		return false
	end
	if old then
		return true
	end
	local folder = Instance.new("Folder")
	folder.Name = "ReignFormLook"
	for _, p in make(ch, root, math.clamp(tier, 1, 3)) do
		p.Parent = folder
	end
	folder.Parent = ch
	return true
end
ReignFx.FORMS = FORMS

return ReignFx
