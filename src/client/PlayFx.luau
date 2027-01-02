--[[
	HOW MOVES PLAY, DRAWN (BitLeveling, ORIGINAL). Hunter/MovePlay says what each play is and
	server/HunterLive/Plays does it; every beat of it comes here as { fx = "play", n, play, form, ev,
	at?, to?, dir?, radius?, left?, k?, ... } (n: which cast it belongs to).

		PlayFx.on(msg)            one beat
		PlayFx.begin(msg)         the move going off (fx "ability"), for the plays that wait to be let go
		PlayFx.move(msg)          { fx = "playMove", kind = "spring"|"dive"|"sky"|"ride"|"stop" }: your own body
		PlayFx.out() -> number    things standing now (tests read it)

	THE RULE: you can tell what a move is doing from its shape alone. What stands somewhere has a
	body there for as long as it works (a trap's teeth, a turret, a wall, a tether's line), a ring on
	the floor is exactly how far it reaches, and what you can press again shows it. Built from
	client/SkillFx's own tools (SkillFx.kit), so its colours, textures and part budget are the same.
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local PlayFx = {}
local Watch = require(script.Parent:WaitForChild("FxWatch")) :: any

local K: any = nil -- SkillFx.kit
local V = Vector3.new
local UP = V(0, 1, 0)
local WHITE = Color3.new(1, 1, 1)
local STEEL = Color3.fromRGB(196, 204, 216)
local STONE = Color3.fromRGB(112, 106, 100)

-- what stands, by its cast: [n] = { [key] = { parts, step?, untilT } }
local live: { [number]: { [string]: any } } = {}
local count = 0

-- (ice on its way out is not made see-through, which reads as a pane of glass: it gets small)
local ICE = { Ice = true, Glacier = true }
local function drop(n: number, key: string?, fade: number?)
	local set = live[n]
	if not set then
		return
	end
	for k, h in set do
		if key == nil or k == key then
			for _, p in h.parts do
				if p.Parent then
					if ICE[p.Material.Name] and p.Transparency < 0.05 then
						K.tween(p, fade or 0.3, { Size = p.Size * 0.04 })
						K.tween(p, 0.05, { Transparency = 1 }, nil, nil, fade or 0.3)
					else
						K.tween(p, fade or 0.3, { Transparency = 1 }) -- (what was called goes its own way: below)
					end
					for _, c in p:GetChildren() do
						if c:IsA("ParticleEmitter") or c:IsA("Beam") or c:IsA("Trail") or c:IsA("PointLight") then
							(c :: any).Enabled = false
						end
					end
					K.debris(p, (fade or 0.3) + 0.5)
				end
			end
			for _, b in h.bodies or {} do
				b:drop(math.max(fade or 0.7, if fade == 0 then 0 else 0.15))
			end
			set[k] = nil
			count -= 1
		end
	end
	if next(set) == nil then
		live[n] = nil
	end
end
-- parts that stand until the cast says otherwise (or `left` is up). step(h, dt, t) moves them
local function stand(d: any, key: string, parts: { BasePart }, left: number, step: any?): any
	drop(d.n, key, 0.1)
	local h = { parts = parts, step = step, t = 0, untilT = os.clock() + left, theirs = Watch.theirs }
	live[d.n] = live[d.n] or {}
	live[d.n][key] = h
	count += 1
	return h
end
local function held(d: any, key: string): any
	return live[d.n] and live[d.n][key]
end
-- (all that stands of one cast, by key)
local function kept(d: any): { [string]: any }
	return live[d.n] or {}
end
function PlayFx.out(): number
	return count
end
-- everything that stands, gone (a new place; the checks between two moves)
function PlayFx.clear()
	for n in table.clone(live) do
		drop(n, nil, 0)
	end
end
-- WHAT STANDS NEVER HIDES YOU. A friend's wall of ice came up between your camera and your Hunter and was the
-- whole picture for a second. What lies on that line, or right before the lens, is seen through until it doesn't
-- any more; a friend's thinner than your own, and from a little further off. (LOOK times a second; in a scene the
-- camera is the scene's, and all of it is as solid as it was made)
-- (wide: a body's breadth beside the line; past: a friend's is seen through as far as your target, so many studs past you)
PlayFx.VEIL = { mine = 0.7, theirs = 0.86, near = 2, nearTheirs = 5, wide = 1.4, wideTheirs = 2.4, past = 12, look = 1 / 20 }
local Figure: any = require(script.Parent:WaitForChild("FxFigure"))
local between: any = nil
local lookT = 0
local function veil(dt: number)
	lookT += dt
	if lookT < PlayFx.VEIL.look then
		return
	end
	local by = lookT
	lookT = 0
	if next(live) == nil then
		return
	end
	between = between or (require(script.Parent:WaitForChild("MonsterAnim")) :: any).between
	local cam: any = (game:GetService("Workspace") :: any).CurrentCamera
	local me = (game:GetService("Players") :: any).LocalPlayer
	local body = me and me.Character and me.Character:FindFirstChild("HumanoidRootPart")
	local eye = cam and cam.CFrame.Position
	local head = if body and cam and cam.CameraType ~= Enum.CameraType.Scriptable then body.CFrame.Position + V(0, 1.2, 0) else nil
	local C = PlayFx.VEIL
	local reach = if head then 1 + C.past / math.max(4, (head - eye).Magnitude) else 1
	for _, set in live do
		for _, h in set do
			local had = h.veil
			local f = h.theirs
			for _, p in h.parts do
				if p.Parent and p:IsA("BasePart") then
					local want = 0
					if head and p.Transparency < 0.9 and between(p, eye, head, if f then reach else 1, if f then C.nearTheirs else C.near, if f then C.wideTheirs else C.wide) then
						want = if f then C.theirs else C.mine
					end
					local was = had and had[p] or 0
					if want ~= was then
						had = had or {}
						h.veil = had
						local x = if want > was then math.min(want, was + by * 7) else math.max(want, was - by * 3.5)
						had[p] = x
						-- (one drawn as light has nothing solid to show: only its light thins)
						if not p:GetAttribute("OfLight") then
							p.LocalTransparencyModifier = x
							for _, c in p:GetChildren() do
								if c:IsA("Decal") then
									(c :: any).LocalTransparencyModifier = x
								end
							end
						end
						Figure.veil(p, x)
					end
				end
			end
		end
	end
end

local function step(dt: number)
	local now = os.clock()
	Watch.try("what stands before your eyes", veil, dt)
	for n, set in live do
		for key, h in set do
			if now > h.untilT then
				drop(n, key)
			elseif h.step then
				h.t += dt
				local ok, err = Watch.as(h.theirs, h.step, h, dt, h.t)
				if not ok then
					Watch.fail("what stands: " .. key, err)
					h.step = nil
				end
			end
		end
	end
end

local function hasGem(gem: string): boolean
	local ok, there = pcall(function()
		return (require((script.Parent :: any).GemMesh) :: any).template(gem) ~= nil
	end)
	return ok and there == true
end
local function onLow(): boolean
	local ok, t = pcall(function()
		return (require((script.Parent :: any).CombatFx) :: any).tier()
	end)
	return ok and t == "low"
end
local function solid(props: any, life: number): BasePart
	if props.Material == nil then
		props.Material = Enum.Material.SmoothPlastic
	end
	-- (light, not a block, unless it is stone, ice or steel: client/FxFigure.dress)
	local gem, pal = props.Gem, props.Pal
	props.Pal = nil
	if gem == "boulder" and not Figure.light(props, gem) and not hasGem(gem) then
		props.Gem, props.Shape = nil, Enum.PartType.Ball
		local rock = K.part(props, life + 1.2)
		if pal then
			Watch.try("a rock", Figure.dress, rock, "cracks", { pal.core, pal.glow, pal.dark }, onLow())
		end
		return rock
	elseif Figure.light(props, gem) then
		props.Gem = nil
		local c: Color3 = props.Color
		local p = K.part(props, life + 1.2)
		Watch.try("a solid of light", Figure.dress, p, if gem == "boulder" or props.Shape == Enum.PartType.Ball then "orb" elseif gem == "petal" then "leaf" else nil, if pal then { pal.core, pal.glow, pal.dark } else { c, c:Lerp(Color3.new(1, 1, 1), 0.6), c:Lerp(Color3.new(0, 0, 0), 0.65) }, onLow())
		return p
	end
	return K.part(props, life + 1.2)
end
-- a stick between two points
local function bar(a: Vector3, b: Vector3, w: number, color: Color3, life: number, mat: Enum.Material?, tr: number?): BasePart
	local len = math.max(0.1, (b - a).Magnitude)
	return solid({ Name = "Bar", Size = V(w, w, len), CFrame = CFrame.lookAt((a + b) / 2, b + V(0, 1e-4, 0)), Color = color, Material = mat, Transparency = tr or 0 }, life)
end
local function layBar(p: BasePart, a: Vector3, b: Vector3)
	local len = math.max(0.1, (b - a).Magnitude)
	local cf = CFrame.lookAt((a + b) / 2, b + V(0, 1e-4, 0))
	if p.Name == "Tube" then -- (a cylinder lies along its own X)
		if math.abs(p.Size.X - len) > len * 0.02 then
			p.Size = V(len, p.Size.Y, p.Size.Y)
		end
		p.CFrame = cf * CFrame.Angles(0, math.pi / 2, 0)
		return
	end
	-- (a ring that only turns keeps its bars' length: each was laid out anew, light and all, sixty times a second)
	if math.abs(p.Size.Z - len) > len * 0.02 then
		p.Size = V(p.Size.X, p.Size.Y, len)
	end
	p.CFrame = cf
end
-- how far it reaches: a thin ring of short bars on the floor
local function edge(I: any, at: Vector3, r: number, life: number, color: Color3?): { BasePart }
	local out = {}
	local n = math.clamp(math.floor(r * 0.9), 5, math.max(5, K.Q(16)))
	local g = I.ground(at)
	for i = 1, n do
		local a, b = i / n * math.pi * 2, (i + 0.55) / n * math.pi * 2
		table.insert(out, bar(g + V(math.cos(a), 0.05, math.sin(a)) * r, g + V(math.cos(b), 0.05, math.sin(b)) * r, 0.16, color or I.pal.core, life, Enum.Material.Neon, 0.25))
	end
	return out
end
-- a solid in the move's own element
-- (gem: one of client/GemMesh's faceted shapes, standing on -Y, instead of a plain block)
local LONG = CFrame.Angles(-math.pi / 2, 0, 0) -- (one of those, laid along the way it looks)
local function made(I: any, size: Vector3, cf: CFrame, life: number, gem: string?): BasePart
	local B = K.body(I, 1)
	return solid({ Gem = gem, Pal = I.pal, Size = size, CFrame = cf, Color = B.color, Material = B.material or Enum.Material.SmoothPlastic, Transparency = B.transparency or 0 }, life)
end
local function up(p: Vector3, y: number?): Vector3
	return p + V(0, y or 1.5, 0)
end
local function turn(d: Vector3, a: number): Vector3
	return V(d.X * math.cos(a) - d.Z * math.sin(a), 0, d.X * math.sin(a) + d.Z * math.cos(a))
end
-- where it lands: a flash, the element's flourish, the ring as wide as it reached
local function land(I: any, at: Vector3, r: number, k: number?)
	K.land(I, at, r, k or 1)
	Watch.try("UltFx: hit", (require(script.Parent:WaitForChild("UltFx")) :: any).hit, I, at, r, k)
	K.landSound(I, at, 0.6)
end
local function small(I: any, at: Vector3)
	K.small(I, at)
end
local function model(d: any): Model?
	return K.characterOf(d.player)
end
local function pointsOf(d: any): { Vector3 }
	local out = {}
	for _, t in d.targets or {} do
		table.insert(out, K.v3(t))
	end
	return out
end

-- a body of its own (client/CalledBodies): a wolf, a knight, a guardian of stone; nil: none is here.
-- dir: it looks that way, and comes up where it stands (left out: your way, and it runs up from you)
-- scale: so many times its own size (an ultimate's)
local function called(d: any, I: any, at: Vector3, left: number, n: number, pack: number, name: string?, dir: Vector3?, scale: number?): any
	local Called = require(script.Parent:WaitForChild("CalledBodies")) :: any
	local ok, b = Watch.try("a called body", Called.new, name or Called.kindOf(d.ability, nil, d.form), {
		at = I.ground(at), dir = dir or I.dir, pal = I.pal, parent = K.root(), life = left + 1, n = n, pack = pack, mine = I.me, from = if dir then nil else I.at, scale = scale,
	})
	return if ok then b else nil
end
-- the beast a move is named after, where its play is another one's (a grab, a double, a banner)
local function beastOf(d: any): string?
	return (require(script.Parent:WaitForChild("CalledBodies")) :: any).MOVES[d.ability]
end

local ON: { [string]: { [string]: (any, any) -> () } } = {}
PlayFx.ON = ON

-- ── held, and pressed again ──
ON.charge = {
	hold = function(d, I)
		-- (three rings gather at the feet, one for each stage)
		local time = tonumber(d.hold) or 1.2
		local parts = {}
		for s = 1, 3 do
			for i = 1, 6 do
				table.insert(parts, solid({ Size = V(0.18, 0.18, 1.1), Color = if s == 3 then I.pal.glow else I.pal.core, Material = Enum.Material.Neon, Transparency = 1 }, time + 0.6))
			end
		end
		local reached = 1
		stand(d, "hold", parts, time + 0.5, function(h, _dt, t)
			local at = I.ground(I.caster())
			-- (each stage it reaches is felt: light runs up round you, more of it every time)
			if reached < 3 and t >= time * reached / 2.2 then
				reached += 1
				if I.slot ~= "G" then
					Watch.try("a stage of a charge", K.Body.ward, K.lookOf(I), I.caster, 2.9 + reached * 0.4, 0.5, 0.45 + reached * 0.3)
				end
				K.sound("cast", I.at, 0.3 + reached * 0.08, 0.8 + reached * 0.16)
			end
			for j, p in h.parts do
				local s = math.floor((j - 1) / 6) + 1
				local on = t >= time * (s - 1) / 2.2
				local r = 1.6 + s * 0.9
				local a = j * math.pi / 3 + t * (4 - s)
				p.CFrame = CFrame.lookAt(at + V(math.cos(a) * r, 0.3 + s * 0.55, math.sin(a) * r), at + V(math.cos(a + 0.4) * r, 0.3 + s * 0.55, math.sin(a + 0.4) * r))
				p.Transparency = if on then 0.05 else 1
			end
		end)
		K.sound("cast", I.at, 0.4, 0.8)
	end,
	loose = function(d, I)
		drop(d.n, "hold", 0.12)
		local s = d.stage or 1
		if d.form == "cut" then
			for i = 1, s do
				K.crescent(CFrame.lookAt(up(I.at, 0.4 + i * 0.4), up(I.at, 0.4 + i * 0.4) + I.dir), I.radius * (0.7 + i * 0.1), I.pal.core, 0.28 + s * 0.05, 14, 0.6 + s * 0.5)
			end
			land(I, I.at + I.dir * I.radius * 0.6, I.radius * 0.5, s * 0.5)
		elseif d.form == "shot" then
			K.shoot(I, up(I.at), up(I.to), 0.6 + s * 0.6, 170, function()
				land(I, I.to, 3 + s * 2, s * 0.5)
			end)
		else
			K.ring(I.ground(I.at), 2, I.radius, I.pal.core, 0.4, 8 + s * 4, s)
			for i = 1, s * 4 do
				local a = i / (s * 4) * math.pi * 2
				K.spike(I.ground(I.at + V(math.cos(a), 0, math.sin(a)) * I.radius * 0.75), 2 + s, 0.9, STONE, Enum.Material.Slate, 0.3, V(math.cos(a), 0, math.sin(a)) * 0.4)
			end
			land(I, I.at, I.radius, s * 0.6)
		end
	end,
}
ON.string = {
	beat = function(d, I)
		local k, n = d.k or 1, d.of or 3
		if d.form == "cuts" then
			local tilt = ({ 0.5, -0.5, 0, 1.2 })[(k - 1) % 4 + 1]
			K.crescent(CFrame.lookAt(up(I.at, 1), up(I.at, 1) + I.dir) * CFrame.Angles(0, 0, tilt), I.radius * (0.7 + k * 0.1), I.pal.core, 0.22, 12, 0.5 + k * 0.25)
		elseif d.form == "thrusts" then
			K.slash(up(I.at), up(I.to), I.pal.core, 0.5 + k * 0.3, 0.2)
			small(I, I.to)
		else
			K.ghost(CFrame.lookAt(I.at, I.at + I.dir), I.pal.core, 0.35)
			K.slash(up(I.at), up(I.to), I.pal.glow, 0.7, 0.25)
		end
		if k == n then
			land(I, if d.form == "cuts" then I.at + I.dir * I.radius * 0.6 else I.to, 7, 1.1)
		end
	end,
}
ON.called = {
	mark = function(d, I)
		local key = "m" .. tostring(d.k)
		if d.form == "lines" then
			local side = V(-I.dir.Z, 0, I.dir.X) * (d.width or 3)
			local a, b = I.ground(I.at), I.ground(I.to)
			stand(d, key, { bar(a + side, b + side, 0.2, I.pal.core, 1, Enum.Material.Neon, 0.2), bar(a - side, b - side, 0.2, I.pal.core, 1, Enum.Material.Neon, 0.2) }, 1)
		else
			stand(d, key, edge(I, I.at, I.radius, 3), if d.form == "stones" then 6 else 0.6)
		end
	end,
	fall = function(d, I)
		drop(d.n, "m" .. tostring(d.k), 0.15)
		if d.form == "bolts" then
			K.zigzag(I.ground(I.at) + V(0, 40, 0), I.ground(I.at), I.pal.core, 1.4, 0.3)
		elseif d.form == "lines" then
			K.slash(up(I.at, 0.4), up(I.to, 0.4), I.pal.core, 1.8, 0.35)
			for i = 1, K.Q(5) do
				K.spike(I.ground(I.at:Lerp(I.to, i / 6)), 3, 0.8, K.body(I, 1).color, K.body(I, 1).material or Enum.Material.Slate, 0.2, nil, i * 0.03)
			end
		else
			local rock = made(I, V(4.4, 4, 4.4), CFrame.new(I.ground(I.at) + V(0, 34, 0)) * CFrame.Angles(0.5, 1, 0.3), 0.8, "boulder")
			K.tween(rock, 0.18, { CFrame = CFrame.new(I.ground(I.at) + V(0, 1, 0)) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			K.tween(rock, 0.4, { Transparency = 1 }, nil, nil, 0.35)
		end
		land(I, I.at, I.radius, 0.9)
	end,
}
ON.plant = {
	stick = function(d, I)
		local list = if d.form == "ground" then { I.to } else pointsOf(d)
		local parts = {}
		for _, at in list do
			K.slash(up(I.at), up(at), I.pal.core, 0.3, 0.18)
			-- (a blade or a charge standing in it, its light beating faster as the fuse runs down)
			table.insert(parts, made(I, V(0.7, 3.4, 0.7), CFrame.new(up(at, 1)) * CFrame.Angles(0.4, 0, 0.3), 9, "double"))
			table.insert(parts, solid({ Shape = Enum.PartType.Ball, Size = V(1, 1, 1), CFrame = CFrame.new(up(at, 2.4)), Color = I.pal.glow, Material = Enum.Material.Neon }, 9))
		end
		if d.form == "ground" then
			for _, p in edge(I, I.to, I.radius, 9) do
				table.insert(parts, p)
			end
		end
		if #parts > 0 then
			local left = d.left or 3
			stand(d, "stick", parts, left + 0.6, function(h, _dt, t)
				local f = 0.5 + 0.5 * math.sin(t * (6 + 16 * math.min(1, t / left)))
				for i, p in h.parts do
					if p.Shape == Enum.PartType.Ball and i % 2 == 0 then
						p.Size = Vector3.one * (0.7 + f * 0.7)
					end
				end
			end)
		end
	end,
	burst = function(d, I)
		drop(d.n, "stick", 0.05)
		for _, at in pointsOf(d) do
			K.ring(I.ground(at), 1, I.radius, I.pal.glow, 0.35, 12, 1.5)
			land(I, at, I.radius, 1.2)
		end
	end,
}
ON.boomerang = {
	throw = function(d, I)
		local time = d.time or 0.6
		local arms = if d.form == "twin" then 2 else 1
		local parts = {}
		for _ = 1, arms do
			for i = 0, 2 do
				table.insert(parts, made(I, V(1, 3.8, 0.6), CFrame.Angles(0, i * math.pi * 2 / 3, 0), time * 3, "fang"))
			end
		end
		local side = V(-I.dir.Z, 0, I.dir.X)
		stand(d, "disc", parts, time * 2.4, function(h, dt, t)
			local f = t / time
			local hand = I.caster()
			local back = f > 1
			local g = math.clamp(if back then f - 1 else f, 0, 1)
			for k = 1, arms do
				local at: Vector3
				if d.form == "wide" then
					local a = (if back then 0.5 + g * 0.5 else g * 0.5) * math.pi * 2
					at = hand + turn(I.dir, a) * I.radius * math.sin(math.min(1, (if back then 1 - g * 0.75 else 0.25 + g * 0.75)) * math.pi / 2)
				else
					local bow = if arms == 2 then (if k == 1 then 1 else -1) * math.sin(g * math.pi) * I.radius * 0.28 else 0
					at = if back then I.to:Lerp(hand, g) - side * bow else I.at:Lerp(I.to, g) + side * bow
				end
				for i = 1, 3 do
					local p = h.parts[(k - 1) * 3 + i]
					if p then
						p.CFrame = CFrame.new(up(at, 0.6)) * CFrame.Angles(0, t * 22 + i * math.pi * 2 / 3, 0) * CFrame.new(0, 0, -1.6) * LONG
					end
				end
				h.puff = (h.puff or 0) + dt
				if h.puff > 0.07 then
					h.puff = 0
					K.flash(up(at, 0.6), I.pal.core, 2, 0.14, false)
				end
			end
		end)
	end,
	caught = function(d, I)
		drop(d.n, "disc", 0.05)
		K.flash(up(I.at, 0.8), I.pal.glow, 4, 0.2)
	end,
}
-- ── shots that change on the way ──
ON.bounce = {
	send = function(_d, I)
		K.shoot(I, up(I.at), up(I.to), 0.9, 130, nil)
	end,
	["return"] = function(d, I)
		local who = I.caster
		stand(d, "back", { made(I, V(0.7, 1.6, 0.7), CFrame.new(up(I.at)), 1.4, "double") }, 1.2, function(h, _dt, t)
			local f = math.min(1, t / (d.time or 0.5))
			h.parts[1].CFrame = CFrame.new(up(I.at):Lerp(up(who()), f) + V(0, math.sin(f * math.pi) * 5, 0)) * CFrame.Angles(t * 14, t * 9, 0)
		end)
		small(I, I.at)
	end,
	hop = function(d, I)
		small(I, I.at)
		if d.form == "ground" then
			land(I, I.at, I.radius, 0.4 + (d.k or 1) * 0.15)
			K.spike(I.ground(I.at), 1.5 + (d.k or 1) * 0.6, 0.7, K.body(I, 1).color, K.body(I, 1).material or Enum.Material.Slate, 0.15)
		else
			-- (an arc from one to the next)
			local p = made(I, V(0.7, 1.4, 0.7), CFrame.new(up(I.at)), 0.6, "double")
			local mid = up(I.at:Lerp(I.to, 0.5), 5)
			K.tween(p, 0.09, { CFrame = CFrame.new(mid) }, Enum.EasingStyle.Sine)
			K.tween(p, 0.09, { CFrame = CFrame.new(up(I.to)) }, Enum.EasingStyle.Sine, Enum.EasingDirection.In, 0.09)
			K.tween(p, 0.1, { Transparency = 1 }, nil, nil, 0.2)
			K.slash(up(I.at), mid, I.pal.core, 0.3, 0.18)
		end
	end,
	skip = function(_d, I)
		K.shoot(I, up(I.at, 0.5), up(I.to, 0.5), 0.9, I.radius > 0 and 60 or 60, nil)
	end,
}
local function lines(d: any, I: any, w: number)
	for _, l in d.lines or {} do
		K.slash(up(K.v3(l[1])), up(K.v3(l[2])), I.pal.core, w, 0.22)
	end
end
ON.split = {
	shot = function(_d, I)
		K.shoot(I, up(I.at), up(I.to), 1.2, 130, nil)
	end,
	fork = function(d, I)
		lines(d, I, 1.1 - (d.k or 1) * 0.2)
		if d.form ~= "fork" then
			K.impactBeat(I, I.at, 1)
		end
	end,
	["break"] = function(_d, I)
		land(I, I.at, I.radius * 0.4, 1)
		for i = 0, 5 do
			local b = I.at + turn(I.dir, i * math.pi / 3) * I.radius
			K.shoot(I, up(I.at), up(b), 0.5, 90, nil)
		end
	end,
}
ON.lob = {
	mark = function(d, I)
		stand(d, "k" .. tostring(d.k), edge(I, I.at, I.radius, 3), (d.time or 1) + 0.3)
	end,
	lob = function(d, I)
		local time = d.time or 0.8
		stand(d, "k1", edge(I, I.to, I.radius, time + 0.5), time + 0.1)
		-- (high up and down again; its shadow is the ring it will fill)
		stand(d, "shell", { made(I, V(2.2, 2, 2.2), CFrame.new(up(I.at)), time + 0.4, "boulder") }, time + 0.05, function(h, _dt, t)
			local f = math.min(1, t / time)
			h.parts[1].CFrame = CFrame.new(up(I.at:Lerp(I.to, f)) + V(0, math.sin(f * math.pi) * 24, 0)) * CFrame.Angles(t * 8, t * 5, 0)
		end)
	end,
	land = function(d, I)
		drop(d.n, "k" .. tostring(d.k), 0.1)
		if d.k == 1 then
			drop(d.n, "shell", 0.05)
		end
		-- (a handful of small ones comes down in half a second: the first and the last are whole blows, those
		-- between them a touch each, or six walls stand inside one another)
		local k = tonumber(d.k) or 1
		if d.form == "cluster" and k > 1 and k < 6 then
			K.land(I, I.at, I.radius, 0.7)
			K.landSound(I, I.at, 0.4)
			return
		end
		K.debrisAt(I, I.at, 6)
		land(I, I.at, I.radius, 0.9)
	end,
}
ON.sweep = {
	lit = function(d, I)
		local time = d.time or 1.6
		local parts = {}
		if d.form == "breath" then
			-- (a fan of tongues, short at the sides)
			for i = -2, 2 do
				table.insert(parts, solid({ Size = V(1.4, 1.4, 4), Color = if i % 2 == 0 then I.pal.core else I.pal.glow, Material = Enum.Material.Neon, Transparency = 0.45 }, time))
			end
		else
			for _, x in { { I.pal.core, 0.6 }, { I.pal.glow, 0.4 }, { WHITE, 0 } } do
				table.insert(parts, solid({ Name = "Tube", Shape = Enum.PartType.Cylinder, Size = V(4, 1, 1), Color = x[1], Material = Enum.Material.Neon, Transparency = x[2] }, time))
			end
		end
		stand(d, "beam", parts, time + 0.1, function(h, dt, t)
			local ch = model(d)
			local hrp = ch and ch.PrimaryPart
			local at = if hrp then hrp.Position else I.at
			local look = if d.form == "wheel" then turn(I.dir, t / time * math.pi * 2) elseif hrp then K.flat(hrp.CFrame.LookVector) else I.dir
			local w = 1 + math.sin(t * 40) * 0.12
			for i, p in h.parts do
				local dir, len = look, I.radius
				if d.form == "breath" then
					dir = turn(look, (i - 3) * 0.28)
					len = I.radius * (1 - math.abs(i - 3) * 0.12) * (0.85 + 0.15 * math.sin(t * 22 + i * 2))
					p.Size = V(1.6 * w, 1.2 * w, 1)
				else
					local wide = ({ 1.5, 0.9, 0.42 })[i] * w
					p.Size = V(1, wide, wide)
				end
				layBar(p, up(at, 0.8) + dir * 2, up(at, 0.6) + dir * len)
			end
			h.puff = (h.puff or 0) + dt
			if h.puff > 0.12 then
				h.puff = 0
				K.flash(up(at, 0.6) + look * I.radius * (0.4 + 0.6 * math.random()), I.pal.glow, 4, 0.16, false)
			end
		end)
	end,
}
ON.pulse = {
	beats = function(d, I)
		if d.form == "columns" then
			for k = 1, d.k or 3 do
				local at = I.at:Lerp(I.to, (k - 0.5) / (d.k or 3))
				stand(d, "b" .. k, edge(I, at, d.width or 4, 5), (d.time or 0.6) * k + 0.4)
			end
		else
			-- (a ring that closes on your feet with every beat: press when it touches)
			stand(d, "clock", edge(I, I.at, 3, 6), (d.time or 0.6) * (d.k or 3) + 0.2, function(h, _dt, t)
				local at = I.ground(I.caster())
				local f = 1 - (t / (d.time or 0.6)) % 1
				local n = #h.parts
				for i, p in h.parts do
					local r = 1.2 + f * 5
					local a = i / n * math.pi * 2
					p.CFrame = CFrame.lookAt(at + V(math.cos(a) * r, 0.15, math.sin(a) * r), at + V(math.cos(a + 0.2) * r, 0.15, math.sin(a + 0.2) * r))
				end
			end)
		end
	end,
	beat = function(d, I)
		drop(d.n, "b" .. tostring(d.k), 0.1)
		if d.form == "columns" then
			K.pillar(I.ground(I.at), I.radius, 16, if d.good then I.pal.glow else I.pal.core, 0.5)
		else
			K.ring(I.ground(I.at), 1, I.radius, if d.good then I.pal.glow else I.pal.core, 0.35, 14, if d.good then 2 else 1)
		end
		land(I, I.at, I.radius, if d.good then 1.2 else 0.7)
	end,
}
-- ── marks, and blows that change ──
ON.brand = {
	brand = function(d, I)
		K.slash(up(I.at), up(I.to), I.pal.core, 0.35, 0.2)
		-- (a mark that hangs over its head: four points that close in as it fills)
		local parts = {}
		for i = 1, 4 do
			table.insert(parts, solid({ Size = V(0.35, 0.35, 1.3), Color = I.pal.glow, Material = Enum.Material.Neon }, 14))
		end
		local h = stand(d, "brand", parts, (d.left or 6) + 0.3, function(h, _dt, t)
			local at = (h.at or I.to) + V(0, 6.5, 0)
			local r = 2 - (h.k or 0) * 0.28
			for i, p in h.parts do
				local a = i * math.pi / 2 + t * 1.5
				p.CFrame = CFrame.lookAt(at + V(math.cos(a), 0, math.sin(a)) * r, at)
			end
		end)
		h.at = I.to
	end,
	stack = function(d, I)
		local h = held(d, "brand")
		if h then
			h.at, h.k = I.at, d.k
		end
		K.flash(up(I.at, 5), I.pal.glow, 2 + (d.k or 1) * 0.5, 0.18, false)
	end,
	cash = function(d, I)
		drop(d.n, "brand", 0.05)
		K.pillar(I.ground(I.at), 1.2 + (d.k or 1) * 0.35, 18, I.pal.core, 0.4)
		land(I, I.at, I.radius, 0.8 + (d.k or 0) * 0.15)
	end,
}
ON.stance = {
	stance = function(d, I)
		-- (four small shapes that turn round the weapon hand while it lasts)
		local parts = {}
		for i = 1, 4 do
			table.insert(parts, made(I, V(0.36, 1.2, 0.36), CFrame.new(up(I.at)), 12, "double"))
		end
		stand(d, "stance", parts, d.left or 8, function(h, _dt, t)
			local at = I.caster()
			for i, p in h.parts do
				local a = i * math.pi / 2 + t * 3
				p.CFrame = CFrame.new(at + V(math.cos(a) * 1.9, 0.3 + math.sin(t * 2 + i) * 0.4, math.sin(a) * 1.9)) * CFrame.Angles(0.3, a, 0.3)
			end
		end)
		K.ring(I.ground(I.at), 0.6, 5, I.pal.glow, 0.4, 10)
	end,
	wave = function(_d, I)
		local p = made(I, V(6, 0.35, 0.7), CFrame.lookAt(up(I.at, 0.6), up(I.at, 0.6) + I.dir), 0.5)
		K.tween(p, 0.28, { CFrame = CFrame.lookAt(up(I.to, 0.6), up(I.to, 0.6) + I.dir) }, Enum.EasingStyle.Linear)
		K.tween(p, 0.12, { Transparency = 1 }, nil, nil, 0.26)
		K.crescent(CFrame.lookAt(up(I.at, 0.8), up(I.at, 0.8) + I.dir), 6, I.pal.core, 0.22, 8, 0.5)
	end,
	echo = function(_d, I)
		K.crescent(CFrame.lookAt(up(I.at - I.dir * 2, 1), up(I.at, 1)) * CFrame.Angles(0, 0, 0.9), 5, I.pal.glow, 0.25, 8, 0.5)
	end,
	blast = function(_d, I)
		K.ring(I.ground(I.at), 0.5, I.radius, I.pal.glow, 0.3, 10, 1)
		K.impactBeat(I, I.at, 0.8)
	end,
	leech = function(_d, I)
		K.slash(up(I.at), up(I.to), I.pal.core, 0.4, 0.3)
		K.flash(up(I.to), I.pal.glow, 2.4, 0.2, false)
	end,
}
ON.focus = {
	focus = function(d, I)
		local k = d.k or 1
		if d.form == "blade" then
			if k == 1 then
				K.slash(up(I.at), up(I.to), I.pal.core, 0.7, 0.22)
			elseif k == 2 then
				K.crescent(CFrame.lookAt(up(I.at, 1), up(I.at, 1) + I.dir), I.radius, I.pal.core, 0.3, 14, 1.1)
			else
				for i = 0, 2 do
					K.crescent(CFrame.lookAt(up(I.at, 0.6 + i * 0.6), up(I.at, 0.6 + i * 0.6) + turn(I.dir, i * 2.1)), I.radius * 0.9, if i == 1 then I.pal.glow else I.pal.core, 0.4, 14, 1.2)
				end
				land(I, I.at, I.radius, 1.1)
			end
		elseif k < 3 then
			local list = pointsOf(d)
			for _, at in if #list > 0 then list else { I.to } do
				K.shoot(I, up(I.at), up(at), if k == 1 then 1 else 0.7, 150, function()
					small(I, at)
				end)
			end
		else
			stand(d, "rain", edge(I, I.to, I.radius, 1), 0.8)
			for i = 1, 6 do
				Watch.after(0.2 + i * 0.09, function()
					local at = I.ground(I.to) + turn(I.dir, i * 2.4) * I.radius * (0.2 + (i % 3) * 0.28)
					K.slash(at + V(2, 26, 1), at, I.pal.core, 0.7, 0.2)
					small(I, at)
				end)
			end
		end
	end,
}
ON.facing = {
	way = function(d, I)
		if d.way == "back" or d.way == "side" then
			K.ghost(CFrame.lookAt(I.at, I.at + I.dir), I.pal.core, 0.35)
		end
		if d.way == "forward" then
			K.slash(up(I.at), up(I.to), I.pal.core, 1.2, 0.28)
			small(I, I.to)
		elseif d.way == "back" then
			K.slash(up(I.to), up(I.at + I.dir * 6), I.pal.glow, 0.9, 0.3)
		elseif d.way == "side" then
			K.crescent(CFrame.lookAt(up(I.to, 1), up(I.to, 1) + I.dir), I.radius * 1.1, I.pal.core, 0.3, 16, 0.9)
			K.crescent(CFrame.lookAt(up(I.to, 1), up(I.to, 1) - I.dir), I.radius * 1.1, I.pal.core, 0.3, 16, 0.9)
		else
			K.slash(up(I.at + I.dir * 5, 9), I.at + I.dir * 7 - V(0, 2, 0), I.pal.glow, 1.7, 0.35)
			Watch.after(0.22, function()
				land(I, I.at + I.dir * 7, 5, 1)
			end)
		end
	end,
}
ON.height = {
	spring = function(_d, I)
		K.ring(I.ground(I.at), 1, I.radius, I.pal.core, 0.35, 12, 1.5)
		K.crescent(CFrame.lookAt(up(I.at, 1), up(I.at, 1) + I.dir) * CFrame.Angles(0, 0, 1.4), 7, I.pal.glow, 0.35, 12, 1)
	end,
	dive = function(_d, I)
		K.slash(I.at, I.ground(I.to), I.pal.glow, 1.4, 0.3)
	end,
	crash = function(_d, I)
		K.debrisAt(I, I.at, 10)
		K.ring(I.ground(I.at), 1, I.radius, I.pal.glow, 0.45, 18, 2)
		land(I, I.at, I.radius, 1.4)
	end,
	shower = function(d, I)
		stand(d, "rain", edge(I, I.to, I.radius, 1), 0.6)
		for i = 1, 8 do
			Watch.after(i * 0.05, function()
				local at = I.ground(I.to) + turn(I.dir, i * 2.4) * I.radius * (0.15 + (i % 4) * 0.22)
				K.slash(I.at, at, I.pal.core, 0.45, 0.18)
				small(I, at)
			end)
		end
	end,
}
-- ── set down, and walked round ──
ON.turret = {
	stand = function(d, I)
		local g = I.ground(I.at)
		local left = (d.left or 8)
		-- (a hawk, or the grove's guardian: it stands there itself)
		local own = beastOf(d)
		local b = own and called(d, I, I.at, left, 1, 1, own)
		local parts = if b then {} else {
			solid({ Size = V(1.6, 0.5, 1.6), CFrame = CFrame.new(g + V(0, 0.25, 0)), Color = Color3.fromRGB(58, 62, 72), Material = Enum.Material.Metal }, left),
			solid({ Size = V(0.4, 3, 0.4), CFrame = CFrame.new(g + V(0, 2, 0)), Color = STEEL, Material = Enum.Material.Metal }, left),
			made(I, if d.form == "lantern" then V(1.6, 2.2, 1.6) else V(1, 3, 1), CFrame.new(g + V(0, 4, 0)), left, "double"),
		}
		K.light(if b then b.root else parts[3], I.pal.glow, 12, 1.5)
		if d.form ~= "bolt" then
			for _, p in edge(I, I.at, I.radius, left) do
				table.insert(parts, p)
			end
		end
		local h = stand(d, "turret", parts, left + 0.2, function(h, _dt, t)
			if b then
				return
			end
			local dir = h.aim or turn(I.dir, t)
			h.kick = math.max(0, (h.kick or 0) - 0.06)
			h.parts[3].CFrame = if d.form == "lantern" then CFrame.new(g + V(0, 4.3 + math.sin(t * 2) * 0.2, 0)) * CFrame.Angles(0, t, 0) else CFrame.lookAt(g + V(0, 4, 0), g + V(0, 4, 0) + dir) * CFrame.new(0, 0, h.kick) * LONG
		end)
		h.bodies = if b then { b } else nil
	end,
	shoot = function(d, I)
		local h = held(d, "turret")
		if h then
			h.aim, h.kick = K.flat(I.to - I.at), 0.6
			if h.bodies then
				h.bodies[1]:strike(I.to)
			end
		end
		K.shoot(I, up(I.at, 1.4), up(I.to), 0.5, 150, function()
			small(I, I.to)
		end)
	end,
	beat = function(d, I)
		local h = held(d, "turret")
		if h and h.bodies then
			h.bodies[1]:strike(I.at + turn(I.dir, math.random() * 6) * 3)
		end
		for i = 0, 5 do
			local dir = turn(I.dir, i * math.pi / 3 + math.random())
			K.slash(up(I.at, 1), up(I.at + dir * I.radius * 0.9, 0.2), I.pal.core, 0.35, 0.18)
		end
	end,
}
ON.trap = {
	leave = function(_d, I)
		K.ghost(CFrame.lookAt(I.at, I.at + I.dir), I.pal.core, 0.3)
	end,
	set = function(d, I)
		for i, at in pointsOf(d) do
			local g = I.ground(at)
			local parts = {}
			-- (jaws laid open; thin until it arms)
			for j = 1, 8 do
				local a = j * math.pi / 4
				local r = I.radius * 0.55
				table.insert(parts, made(I, V(0.6, 1.8, 0.5), CFrame.new(g + V(math.cos(a) * r, 0.25, math.sin(a) * r)) * CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, -1.25), 40, "fang"))
			end
			table.insert(parts, solid({ Size = V(1, 0.2, 1), CFrame = CFrame.new(g + V(0, 0.12, 0)), Color = I.pal.glow, Material = Enum.Material.Neon, Transparency = 0.8 }, 40))
			K.tween(parts[9], 0.2, { Transparency = 0.1 }, nil, nil, d.arm or 0.6)
			stand(d, "t" .. i, parts, (d.left or 20) + 0.2)
		end
	end,
	snap = function(d, I)
		drop(d.n, "t" .. tostring(d.k), 0.05)
		for j = 1, 8 do
			local a = j * math.pi / 4
			local r = I.radius * 0.45
			K.spike(I.ground(I.at) + V(math.cos(a) * r, 0, math.sin(a) * r), 4, 0.5, K.body(I, 1).color, K.body(I, 1).material or Enum.Material.Metal, 0.4, V(-math.cos(a), 0, -math.sin(a)) * 0.6)
		end
		land(I, I.at, I.radius, 1.1)
	end,
}
ON.fence = {
	stand = function(d, I)
		local left = d.left or 8
		local pts = pointsOf(d)
		local parts = {}
		for _, at in pts do
			table.insert(parts, made(I, V(0.6, 6, 0.6), CFrame.new(I.ground(at) + V(0, 3, 0)), left))
		end
		for i = 1, if #pts > 2 then #pts else 1 do
			local a, b = I.ground(pts[i]), I.ground(pts[i % #pts + 1])
			for j = 1, 3 do
				table.insert(parts, bar(a + V(0, j * 1.6, 0), b + V(0, j * 1.6, 0), 0.14, I.pal.glow, left, Enum.Material.Neon, 0.1))
			end
		end
		stand(d, "fence", parts, left + 0.2)
	end,
	cut = function(_d, I)
		small(I, I.at)
		K.slash(up(I.at, 0), up(I.at, 4), I.pal.glow, 0.6, 0.18)
	end,
	close = function(_d, I)
		K.ring(I.ground(I.at), I.radius, 1, I.pal.glow, 0.25, 12, 2)
		land(I, I.at, I.radius * 0.6, 1)
	end,
}
-- one piece of a wall that has stood up out of the floor: a tall shard and two lower ones leaning on it, each
-- turned its own way (a row of single slabs was a row of plates). cf: its foot, looking out; w, h: what it fills
local function shards(I: any, out: { BasePart }, cf: CFrame, w: number, h: number, life: number, i: number)
	local n = if onLow() or not I.me then 2 else 3
	-- (its own matter, and never the grey of the floor behind it: blue ice, dark steel; stone as it is)
	local el = I.def.element
	local tone: Color3? = if el == "frost" then I.pal.core:Lerp(WHITE, 0.4) elseif el == "physical" then Color3.fromRGB(92, 98, 114) else nil
	for q = 1, n do
		local tall = h * (if q == 1 then 1 elseif q == 2 then 0.72 else 0.52) * (0.9 + (i * 3 + q * 5) % 7 * 0.035)
		local off = if q == 1 then 0 elseif q == 2 then 0.34 else -0.34
		local turnBy = (i * 2 + q * 3) % 4 * math.pi / 2 -- (which corner is the high one)
		local wide = w * (if n == 2 then 0.72 else 0.62)
		local p = made(I, V(wide, tall, wide * 0.8), cf * CFrame.new(off * w, tall * 0.5 - 0.6, (q - 1) * 0.3) * CFrame.Angles(0, 0, -off * 0.5) * CFrame.Angles(0, turnBy + 0.3, 0), life, if (i + q) % 2 == 0 then "slabA" else "slabB")
		if not p:GetAttribute("OfLight") then
			p.Transparency = 0
			if tone then
				p.Color = tone:Lerp(I.pal.dark, (q - 1) * 0.14) -- (the lower ones a shade deeper: broken off, not one sheet)
			end
			if I.pal and (q == 1 or (el == "frost" and I.me)) then
				-- (what holds it up shines through the tall ones; ice has a lit edge all over)
				Watch.try("a lit stone", Figure.dress, p, "cracks", if el == "frost" then { WHITE, WHITE, I.pal.core } else { I.pal.core, I.pal.glow, I.pal.dark }, el == "frost" or q > 1 or onLow() or not I.me)
			end
		end
		table.insert(out, p)
	end
end
ON.shatter = {
	rise = function(d, I)
		local left = d.left or 6
		local parts = {}
		local g = I.ground(I.at)
		if d.form == "ring" then
			for i = 1, 10 do
				local a = i * math.pi / 5
				shards(I, parts, CFrame.lookAt(g + V(math.cos(a), 0, math.sin(a)) * I.radius, g), 4, 5.4 + i % 3, left, i)
			end
		else
			local side = V(-I.dir.Z, 0, I.dir.X)
			local w = d.width or 8
			local n = math.max(3, math.floor(w * 2 / 3))
			for i = 1, n do
				local off = side * ((i - (n + 1) / 2) * (w * 2 / n))
				shards(I, parts, CFrame.lookAt(g + off, g + off + I.dir), w * 2 / n + 0.9, 6.4 + (i * 7 % 3), left, i)
			end
		end
		local base = {}
		for i, p in parts do
			base[i] = p.CFrame
			p.CFrame -= V(0, 7, 0)
			K.tween(p, 0.2, { CFrame = base[i] }, Enum.EasingStyle.Back)
		end
		local h = stand(d, "wall", parts, left + 0.3)
		h.base, h.from = base, I.at
		K.debrisAt(I, I.at, 8)
	end,
	walk = function(d, I)
		local h = held(d, "wall")
		if h then
			local off = I.at - h.from
			for i, p in h.parts do
				K.tween(p, 0.15, { CFrame = h.base[i] + V(off.X, 0, off.Z) }, Enum.EasingStyle.Linear)
			end
		end
	end,
	smash = function(d, I)
		drop(d.n, "wall", 0.05)
		-- (it goes in pieces, the way it was struck)
		for i = 1, K.Q(10) do
			local dir = if d.form == "ring" then turn(I.dir, i * 0.63) else turn(I.dir, (i - 5) * 0.09)
			local p = made(I, V(1.6, 1.4, 1.6) * (0.5 + (i % 3) * 0.3), CFrame.new(up(I.at, 1)), 0.9, "boulder")
			K.tween(p, 0.4, { CFrame = CFrame.new(I.ground(I.at + dir * I.radius * (0.4 + (i % 4) * 0.2)) + V(0, 0.4, 0)) * CFrame.Angles(i, i * 2, 0) })
			K.tween(p, 0.4, { Transparency = 1 }, nil, nil, 0.4)
		end
		land(I, I.at, 8, 1.2)
	end,
}
-- A WHEEL OF STEEL, STONE OR ICE: six blades out of one hub, broad at the root, running out to a point and leaning
-- back from the way they turn, each with the light along the edge that cuts. (Six bars through the middle were
-- planks round anything as big as a house. Where the element is light itself, client/FxFigure draws those.)
-- Each blade is two spikes, one after the other in the list: the body, then its edge. (A corner wedge runs out thin
-- both ways. You mostly stand behind this wheel and look along it: a blade as thick at its tip is a plank again)
local function firmWheel(I: any, w: number): boolean
	local B = K.body(I, 1)
	return not Figure.light({ Size = V(0.5, w * 1.5, 0.7), Material = B.material or Enum.Material.SmoothPlastic, Transparency = B.transparency }, nil)
end
local function wheelBlade(I: any, parts: { BasePart }, life: number)
	local B = K.body(I, 1)
	local cf = CFrame.new(I.at)
	table.insert(parts, solid({ Name = "WheelBlade", Shape = Enum.PartType.CornerWedge, Size = V(0.1, 0.1, 0.1), CFrame = cf, Color = B.color, Material = B.material or Enum.Material.SmoothPlastic }, life))
	table.insert(parts, solid({ Name = "WheelEdge", Shape = Enum.PartType.CornerWedge, Size = V(0.1, 0.1, 0.1), CFrame = cf, Color = I.pal.glow, Material = Enum.Material.Neon }, life))
end
-- hub: its middle, looking along the axle. They grow out of it, turn, and draw back into it (k 0..1)
local LEAN, PITCH = 0.2, 0.5
local function turnWheel(hub: CFrame, parts: { BasePart }, w: number, a: number, k: number)
	local long = math.max(0.2, w * 0.78 * k)
	local wide = math.clamp(w * 0.15, 0.3, 2.6) * (0.4 + 0.6 * k)
	for i = 1, #parts, 2 do
		-- (+Y runs out along the blade, -X is the way it turns, and each is turned a little in its root, as a
		-- propeller's are. A corner wedge's point stands over its +X, -Z corner: half a turn, and that is the front)
		local root = hub * CFrame.Angles(0, 0, (i // 2) * math.pi / 3 + a) * CFrame.Angles(0, 0, -LEAN) * CFrame.Angles(0, PITCH, 0)
		local thick = math.max(0.2, wide * 0.4)
		local body, edge_ = parts[i], parts[i + 1]
		body.Size = V(wide, long, thick)
		body.CFrame = root * CFrame.new(wide * 0.3, long / 2, 0) * CFrame.Angles(0, math.pi, 0)
		if edge_ then
			edge_.Size = V(math.max(0.12, wide * 0.22), long * 1.05, thick * 0.5)
			edge_.CFrame = root * CFrame.new(-wide * 0.24, long * 0.525, thick * 0.3)
		end
	end
end
ON.roller = {
	roll = function(d, I)
		local time = d.time or 1
		local w = d.width or 4
		local parts = {}
		if d.form == "tide" then
			for i = -2, 2 do
				table.insert(parts, made(I, V(w * 0.95, 6 - math.abs(i) * 0.9, 3), CFrame.new(I.at), time + 1, "petal"))
			end
		elseif d.form == "wheel" then
			if firmWheel(I, w) then
				for i = 1, 6 do
					wheelBlade(I, parts, time + (d.left or 2) + 1)
				end
			else
				for i = 1, 6 do
					table.insert(parts, made(I, V(0.5, w * 1.5, 0.7), CFrame.new(I.at), time + (d.left or 2) + 1))
				end
			end
			-- (it stays there and grinds, and from behind it is a line: the ring is how far it reaches)
			stand(d, "edge", edge(I, I.to, math.max(3.5, w), time + (d.left or 2), I.pal.glow), time + (d.left or 2))
		else
			table.insert(parts, made(I, V(w * 1.6, w * 1.4, w * 1.6), CFrame.new(I.at), time + 1, "boulder"))
		end
		local side = V(-I.dir.Z, 0, I.dir.X)
		stand(d, "roll", parts, time + (d.left or 0) + 0.3, function(h, dt, t)
			local at = I.ground(I.at:Lerp(I.to, math.min(1, t / time)))
			if d.form == "wheel" and h.parts[1] and h.parts[1].Name == "WheelBlade" then
				local all = time + (d.left or 0) + 0.3
				turnWheel(CFrame.lookAt(at + V(0, w * 0.8, 0), at + V(0, w * 0.8, 0) + side), h.parts, w, t * 16, math.clamp(math.min(t / 0.16, (all - t) / 0.22), 0, 1))
			end
			for i, p in h.parts do
				if p.Name == "WheelBlade" or p.Name == "WheelEdge" then
					continue
				elseif d.form == "tide" then
					p.CFrame = CFrame.lookAt(at + side * (i - 3) * w * 0.5 + V(0, 2 + math.sin(t * 9 + i) * 0.6, 0), at + side * (i - 3) * w * 0.5 + V(0, 2, 0) - I.dir) * CFrame.Angles(0.35, 0, 0)
				elseif d.form == "wheel" then
					p.CFrame = CFrame.lookAt(at + V(0, w * 0.8, 0), at + V(0, w * 0.8, 0) + side) * CFrame.Angles(0, 0, i * math.pi / 6 + t * 16)
				else
					p.CFrame = CFrame.lookAt(at + V(0, w * 0.75, 0), at + V(0, w * 0.75, 0) + side) * CFrame.Angles(0, 0, -t * 9)
				end
			end
			h.puff = (h.puff or 0) + dt
			if h.puff > 0.14 then
				h.puff = 0
				K.debrisAt(I, at, 2)
			end
		end)
	end,
	gone = function(d, I)
		drop(d.n, "roll", 0.1)
		drop(d.n, "edge", 0.1)
		land(I, I.at, math.max(4, I.radius), 0.9)
	end,
}
ON.loose = {
	circle = function(d, I)
		local n = d.k or 5
		local parts = {}
		for i = 1, n do
			table.insert(parts, made(I, V(0.5, 2.6, 0.5), CFrame.new(up(I.at)), 14, "double"))
		end
		stand(d, "orbit", parts, (d.left or 8) + 0.2, function(h, _dt, t)
			local at = I.caster()
			for i, p in h.parts do
				local a = i / n * math.pi * 2 + t * 4
				local q = at + V(math.cos(a), 0.12, math.sin(a)) * I.radius * 0.8
				p.CFrame = CFrame.lookAt(q, q + V(-math.sin(a), 0, math.cos(a))) * LONG
			end
		end)
	end,
	loose = function(d, I)
		drop(d.n, "orbit", 0.05)
		local n = d.k or 5
		if d.form == "one" then
			for i = 1, n do
				Watch.after(i * 0.07, function()
					local a = i / n * math.pi * 2
					K.shoot(I, up(I.at) + V(math.cos(a) * 3, 1, math.sin(a) * 3), up(I.to), 0.7, 170, function()
						small(I, I.to)
					end)
				end)
			end
		elseif d.form == "out" then
			for i = 0, n - 1 do
				K.shoot(I, up(I.at), up(I.at + turn(I.dir, i * math.pi * 2 / n) * I.radius), 0.7, 130, nil)
			end
		else
			stand(d, "ring", edge(I, I.to, I.radius, 1), 0.6)
			for i = 1, n do
				local at = I.ground(I.to) + turn(I.dir, i * 2.4) * I.radius * 0.5
				Watch.after(0.3 + i * 0.04, function()
					K.slash(at + V(0, 22, 0), at, I.pal.core, 0.8, 0.2)
				end)
			end
			Watch.after(0.5, function()
				land(I, I.to, I.radius, 1.1)
			end)
		end
	end,
}
-- ── hands on the foe ──
-- a line that goes out, holds and comes back
local function cord(d: any, I: any, key: string, a: () -> Vector3, b: () -> Vector3, left: number, w: number?)
	local parts = {}
	local n = 5
	for i = 1, n do
		table.insert(parts, bar(I.at, I.to, w or 0.22, if i % 2 == 0 then I.pal.core else I.pal.glow, left, Enum.Material.Neon, 0.1))
	end
	return stand(d, key, parts, left, function(h, _dt, t)
		local p, q = a(), b()
		local sag = h.sag or 1.2
		for i, x in h.parts do
			local f0, f1 = (i - 1) / n, i / n
			layBar(x, p:Lerp(q, f0) - V(0, math.sin(f0 * math.pi) * sag + math.sin(t * 9 + i) * 0.1, 0), p:Lerp(q, f1) - V(0, math.sin(f1 * math.pi) * sag, 0))
		end
	end)
end
ON.hook = {
	line = function(d, I)
		cord(d, I, "line", function()
			return up(I.caster(), 0.6)
		end, function()
			return up(I.to)
		end, 0.4).sag = 0.1
		K.flash(up(I.to), I.pal.glow, 3, 0.2, false)
	end,
	land = function(d, I)
		drop(d.n, "line", 0.1)
		land(I, I.at, I.radius, 1)
	end,
}
ON.seize = {
	miss = function(_d, I)
		K.slash(up(I.at + I.dir * 2), up(I.at + I.dir * 6), I.pal.core, 0.3, 0.15)
	end,
	throw = function(d, I)
		stand(d, "arc", { made(I, V(1.4, 1.2, 1.4), CFrame.new(up(I.at)), 0.8, "boulder") }, 0.4, function(h, _dt, t)
			local f = math.min(1, t / (d.time or 0.3))
			h.parts[1].CFrame = CFrame.new(up(I.at:Lerp(I.to, f)) + V(0, math.sin(f * math.pi) * 7, 0))
		end)
		Watch.after(d.time or 0.3, function()
			K.debrisAt(I, I.to, 8)
			land(I, I.to, I.radius, 1.2)
		end)
	end,
	lift = function(d, I)
		K.pillar(I.ground(I.to), 1.6, 12, I.pal.core, 0.5)
		-- (a bear: it rears up behind the foe, and it is its paws that bring it down)
		local own = beastOf(d)
		local dir = K.flat(I.to - I.at)
		local b = own and called(d, I, I.to + dir * 3.2, 2, 1, 1, own, -dir)
		if b then
			b:strike(I.to)
			stand(d, "beast", {}, (d.time or 0.55) + 0.8).bodies = { b }
		end
	end,
	slam = function(_d, I)
		K.debrisAt(I, I.at, 12)
		K.ring(I.ground(I.at), 1, I.radius, I.pal.glow, 0.4, 14, 2)
		land(I, I.at, I.radius, 1.4)
	end,
	hold = function(d, I)
		cord(d, I, "grip", function()
			return up(I.caster(), 0.4)
		end, function()
			local ch = model(d)
			local hrp = ch and ch.PrimaryPart
			return up(if hrp then hrp.Position + hrp.CFrame.LookVector * 4.5 else I.to, 0.6)
		end, (d.left or 2) + 0.1, 0.5).sag = 0
	end,
	shove = function(d, I)
		drop(d.n, "grip", 0.05)
		K.crescent(CFrame.lookAt(up(I.at, 0.6), up(I.at, 0.6) + I.dir), I.radius, I.pal.core, 0.3, 12, 1.4)
		land(I, I.at + I.dir * 3, I.radius, 1.1)
	end,
}
ON.tether = {
	peg = function(d, I)
		local left = d.left or 6
		local parts = edge(I, I.at, I.radius, left)
		table.insert(parts, 1, made(I, V(0.6, 4, 0.6), CFrame.new(I.ground(I.at) + V(0, 1.8, 0)) * CFrame.Angles(0.15, 0, 0.1), left))
		stand(d, "peg", parts, left + 0.2)
	end,
	tie = function(d, I)
		local from = I.at
		cord(d, I, "cord", function()
			return if d.form == "pair" and (I.to - from).Magnitude > 3 then up(from) else up(I.caster(), 0.6)
		end, function()
			return up(I.to)
		end, (d.left or 5) + 0.1)
	end,
	meet = function(d, I)
		drop(d.n, "cord", 0.05)
		K.slash(up(I.at) - I.dir * 5, up(I.at) + I.dir * 5, I.pal.glow, 1.2, 0.25)
		land(I, I.at, math.max(5, I.radius), 1.2)
	end,
}
ON.drain = {
	drink = function(d, I)
		local parts = edge(I, I.at, I.radius, (d.left or 4))
		stand(d, "rim", parts, d.left or 4, function(h, _dt, t)
			local at = I.ground(I.caster())
			for i, p in h.parts do
				local a = i / #h.parts * math.pi * 2 - t
				p.CFrame = CFrame.lookAt(at + V(math.cos(a) * I.radius, 0.1, math.sin(a) * I.radius), at + V(math.cos(a + 0.2) * I.radius, 0.1, math.sin(a + 0.2) * I.radius))
			end
		end)
	end,
	latch = function(d, I)
		stand(d, "far", edge(I, I.at, I.radius, d.left or 4, I.pal.dark), d.left or 4)
	end,
	sip = function(_d, I)
		local to = I.caster()
		for i, at in I.targets do
			if i <= 4 then
				-- (it runs from them to you)
				local p = solid({ Shape = Enum.PartType.Ball, Size = V(0.9, 0.9, 0.9), CFrame = CFrame.new(up(at)), Color = I.pal.core, Material = Enum.Material.Neon }, 0.5)
				K.tween(p, 0.35, { CFrame = CFrame.new(up(to, 0.5)), Size = V(0.3, 0.3, 0.3) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				K.slash(up(at), up(to, 0.5), I.pal.core, 0.35, 0.3)
			end
		end
	end,
}
ON.link = {
	web = function(d, I)
		local list = pointsOf(d)
		local parts = {}
		K.slash(up(I.at), up(list[1] or I.to), I.pal.core, 0.5, 0.2)
		for i = 1, #list do
			local b = list[i % #list + 1]
			if #list > 1 then
				table.insert(parts, bar(up(list[i]), up(b), 0.2, I.pal.glow, d.left or 6, Enum.Material.Neon, 0.15))
			end
			for _, p in edge(I, list[i], 2.4, d.left or 6) do
				table.insert(parts, p)
			end
		end
		stand(d, "web", parts, d.left or 6)
	end,
}
ON.swap = {
	double = function(d, I)
		K.slash(up(I.at), up(I.to), I.pal.core, 0.5, 0.25)
		PlayFx.double(d, I, "double", I.at, (d.left or 6) + 0.2)
	end,
	change = function(d, I)
		drop(d.n, "double", 0.05)
		-- (a small one where you were, the whole of it where you are: twice the whole was more lines of light than
		-- a full room has for you)
		K.small(I, I.at)
		K.ring(I.ground(I.at), 5, 0.6, I.pal.glow, 0.25, 10)
		K.pillar(I.ground(I.to), 1.6, 9, I.pal.core, 0.35)
		K.ring(I.ground(I.to), 5, 0.6, I.pal.glow, 0.25, 10)
		K.impactBeat(I, I.to, 1)
	end,
}
-- ── copies and things left behind ──
-- a body of light standing where you stood
function PlayFx.double(d: any, I: any, key: string, at: Vector3, left: number)
	local parts = {}
	local cf = CFrame.lookAt(at, at + I.dir)
	local body = { { V(2, 2, 1), V(0, 0, 0) }, { V(1.2, 1.2, 1.2), V(0, 1.6, 0) }, { V(1, 2, 1), V(-1.5, 0, 0) }, { V(1, 2, 1), V(1.5, 0, 0) }, { V(1, 2, 1), V(-0.5, -2, 0) }, { V(1, 2, 1), V(0.5, -2, 0) } }
	if onLow() then -- (a phone in a full room has no lines left for six: a body, a head and legs)
		body = { { V(3, 2, 1), V(0, 0, 0) }, body[2], { V(2, 2, 1), V(0, -2, 0) } }
	end
	for _, g in body do
		table.insert(parts, solid({ Name = "Figure", Size = g[1], CFrame = cf * CFrame.new(g[2]), Color = I.pal.core, Material = Enum.Material.ForceField, Transparency = 0.1 }, left))
	end
	stand(d, key, parts, left)
end
ON.echo = {
	strike = function(d, I)
		drop(d.n, "x" .. tostring(d.k), 0.05)
		if (d.k or 0) > 0 then
			K.ghost(CFrame.lookAt(I.at, I.at + I.dir), I.pal.core, 0.3)
		end
		K.crescent(CFrame.lookAt(up(I.at, 1), up(I.at, 1) + I.dir) * CFrame.Angles(0, 0, if (d.k or 0) % 2 == 0 then 0.4 else -0.6), I.radius, if (d.k or 0) > 0 then I.pal.glow else I.pal.core, 0.25, 10, 0.8)
		small(I, I.at + I.dir * I.radius * 0.7)
	end,
	double = function(_d, I)
		K.ghost(CFrame.lookAt(I.at, I.at + K.flat(I.to - I.at)), I.pal.core, 0.5, 0.05)
	end,
}
ON.decoy = {
	double = function(d, I)
		-- (wolves, where it is a pack that draws them off: they snap at whoever comes)
		local left = (d.left or 3) + 0.1
		local own, pack = beastOf(d), {}
		for i = 1, if own then 2 else 0 do
			table.insert(pack, called(d, I, I.at + V(-I.dir.Z, 0, I.dir.X) * (if i == 1 then -2.3 else 2.3), left, i, 2, own))
		end
		if pack[1] then
			stand(d, "double", {}, left, function(h, _dt, t)
				if t > (h.nextAt or 0.6) then
					h.nextAt, h.turn = t + 0.6, (h.turn or 0) + 1
					local b = pack[h.turn % #pack + 1]
					b:strike(b.at + I.dir * 4)
				end
			end).bodies = pack
		else
			PlayFx.double(d, I, "double", I.at, left)
		end
		if d.form ~= "burst" then
			K.ring(I.ground(I.at), 1, I.radius, I.pal.glow, 0.5, 14)
		end
	end,
	burst = function(d, I)
		drop(d.n, "double", 0.05)
		land(I, I.at, I.radius, 1.2)
		K.ring(I.ground(I.at), 1, I.radius, I.pal.glow, 0.35, 14, 1.5)
	end,
}
ON.trail = {
	run = function(_d, I)
		K.ring(I.ground(I.at), 0.5, 4, I.pal.glow, 0.3, 8)
	end,
	drop = function(d, I)
		local left = d.left or 3
		local g = I.ground(I.at)
		local parts = {}
		if d.form == "fire" then
			for i = 1, 3 do
				table.insert(parts, made(I, V(0.7, 1.6 + i * 0.4, 0.7), CFrame.new(g + turn(I.dir, i * 2.1) * I.radius * 0.4 + V(0, 0.8, 0)) * CFrame.Angles(0, i, 0.2), left))
			end
			stand(d, "d" .. tostring(g), parts, left, function(h, _dt, t)
				for i, p in h.parts do
					p.Size = V(0.7, 1.6 + math.sin(t * 9 + i * 2) * 0.6, 0.7)
				end
			end)
		else
			table.insert(parts, solid({ Shape = Enum.PartType.Ball, Size = V(1.2, 1.2, 1.2), CFrame = CFrame.new(g + V(0, 0.6, 0)), Color = I.pal.glow, Material = Enum.Material.ForceField }, left))
			stand(d, "d" .. tostring(g), parts, left, function(h, _dt, t)
				h.parts[1].Size = Vector3.one * (1 + t / left * 1.2)
			end)
		end
	end,
	burst = function(_d, I)
		land(I, I.at, I.radius, 0.7)
	end,
}
ON.anchor = {
	anchor = function(d, I)
		local left = d.left or 5
		if (I.to - I.at).Magnitude > 2 then
			K.slash(up(I.at), up(I.to), I.pal.core, 0.7, 0.3)
		end
		local parts = edge(I, I.at, 2.6, left)
		table.insert(parts, 1, made(I, V(0.5, 3.6, 0.5), CFrame.new(I.ground(I.at) + V(0, 1.8, 0)), left))
		stand(d, "mark", parts, left + 0.2)
		cord(d, I, "way", function()
			return I.ground(I.at) + V(0, 0.4, 0)
		end, function()
			return I.ground(I.caster()) + V(0, 0.4, 0)
		end, left, 0.1).sag = 0
	end,
	snap = function(d, I)
		drop(d.n, nil, 0.05)
		K.ghost(CFrame.lookAt(I.at, I.at + K.flat(I.to - I.at)), I.pal.core, 0.35)
		K.slash(up(I.at), up(I.to), I.pal.glow, 1.4, 0.3)
		land(I, I.to, if d.form == "line" then 4 else I.radius, 1.1)
	end,
}
-- ── going places ──
ON.ride = {
	ride = function(d, I)
		local w = d.width or 5
		local parts = {}
		for i = -1, 1 do
			table.insert(parts, made(I, V(w * 0.75, 3.6 - math.abs(i), 1.8), CFrame.new(I.at), (d.left or 2), "petal"))
		end
		stand(d, "crest", parts, (d.left or 2) + 0.1, function(h, dt, t)
			local ch = model(d)
			local hrp = ch and ch.PrimaryPart
			local at = if hrp then hrp.Position else I.at
			local dir = if hrp then K.flat(hrp.CFrame.LookVector) else I.dir
			local side = V(-dir.Z, 0, dir.X)
			for i, p in h.parts do
				local q = at + dir * (if d.form == "bull" then 3 else 1) + side * (i - 2) * w * 0.55 - V(0, if d.form == "bull" then 0.4 else 2.2, 0)
				p.CFrame = CFrame.lookAt(q + V(0, math.sin(t * 12 + i) * 0.3, 0), q + dir) * CFrame.Angles(-0.4, 0, 0)
			end
			h.puff = (h.puff or 0) + dt
			if h.puff > 0.1 then
				h.puff = 0
				K.debrisAt(I, at, 1)
			end
		end)
	end,
	crash = function(d, I)
		drop(d.n, "crest", 0.1)
		K.debrisAt(I, I.at, 10)
		land(I, I.at, I.radius, 1.3)
	end,
}
ON.flow = {
	dash = function(d, I)
		K.ghost(CFrame.lookAt(I.at, I.at + I.dir), I.pal.core, 0.3)
		K.slash(up(I.at), up(I.to), I.pal.core, 0.6 + (d.k or 1) * 0.25, 0.25)
		small(I, I.to)
	end,
}
ON.veil = {
	under = function(d, I)
		K.puff(I, I.at)
		if d.form ~= "smoke" then
			local n = 8
			for i = 1, n do
				K.spike(I.ground(I.at:Lerp(I.to, i / n)), 1.2, 1, STONE, Enum.Material.Slate, 0.1, nil, i / n * (d.time or 0.7) * 0.8)
			end
			stand(d, "ring", edge(I, I.to, I.radius, 2), (d.time or 0.7) + 0.1)
		end
	end,
	out = function(_d, I)
		K.debrisAt(I, I.at, 8)
		K.puff(I, I.at)
		land(I, I.at, I.radius, 1.1)
	end,
}
ON.skyfall = {
	up = function(_d, I)
		K.ring(I.ground(I.at), 1, 6, I.pal.core, 0.35, 12)
		K.slash(I.at, I.at + V(0, 30, 0), I.pal.glow, 1.2, 0.35)
	end,
	ring = function(d, I)
		local h = held(d, "aim")
		if not h then
			h = stand(d, "aim", edge(I, I.at, I.radius, 4), 3)
			h.from = I.at
			h.base = {}
			for i, p in h.parts do
				h.base[i] = p.CFrame
			end
		end
		for i, p in h.parts do
			K.tween(p, 0.1, { CFrame = h.base[i] + (I.at - h.from) }, Enum.EasingStyle.Linear)
		end
		h.untilT = os.clock() + 0.5
	end,
	crash = function(d, I)
		drop(d.n, "aim", 0.05)
		K.slash(I.at + V(0, 30, 0), I.at, I.pal.glow, 2, 0.25)
		K.debrisAt(I, I.at, 14)
		K.ring(I.ground(I.at), 1, I.radius * 1.2, I.pal.glow, 0.5, 18, 2.5)
		land(I, I.at, I.radius, 1.5)
	end,
	shower = function(_d, I)
		for i = 1, 3 do
			local at = I.ground(I.to) + turn(I.dir, math.random() * 6.3) * I.radius * math.random()
			K.slash(I.at, at, I.pal.core, 0.5, 0.18)
			small(I, at)
			local _ = i
		end
	end,
}
ON.gates = {
	doors = function(d, I)
		local left = d.left or 10
		for i, at in { I.at, I.to } do
			local g = I.ground(at)
			local parts = {}
			for j = 1, 10 do
				local a = j * math.pi / 5
				table.insert(parts, made(I, V(0.5, 0.5, 2.3), CFrame.new(g + V(0, 4, 0)) * CFrame.lookAt(Vector3.zero, I.dir) * CFrame.Angles(0, 0, a) * CFrame.new(0, 3.4, 0) * CFrame.Angles(0, math.pi / 2, 0), left))
			end
			table.insert(parts, solid({ Size = V(5, 5.8, 0.15), CFrame = CFrame.lookAt(g + V(0, 4, 0), g + V(0, 4, 0) + I.dir), Color = I.pal.core, Material = Enum.Material.Neon, Transparency = 0.55 }, left))
			stand(d, "door" .. i, parts, left + 0.2)
		end
	end,
	through = function(_d, I)
		K.flash(up(I.at), I.pal.glow, 6, 0.25)
		K.flash(up(I.to), I.pal.glow, 6, 0.25)
	end,
}
-- ── keeping your feet ──
-- plates that stand round the body and go one by one
local function plates(d: any, I: any, n: number, left: number)
	local parts = {}
	for i = 1, n do
		table.insert(parts, made(I, V(1.7, 2.6, 0.3), CFrame.new(I.at), left))
	end
	stand(d, "plates", parts, left + 0.1, function(h, _dt, t)
		local at = I.caster()
		for i, p in h.parts do
			local a = i / n * math.pi * 2 + t * 1.4
			local q = at + V(math.cos(a) * 3.1, 0.2, math.sin(a) * 3.1)
			p.CFrame = CFrame.lookAt(q, at + V(0, 0.2, 0))
			p.Transparency = if i > (h.k or n) then 1 else 0.15
		end
	end)
end
ON.riposte = {
	set = function(d, I)
		-- (the guard up: a cross of light held in front)
		local parts = { solid({ Size = V(0.3, 4.4, 0.3), Color = I.pal.glow, Material = Enum.Material.Neon }, 3), solid({ Size = V(0.3, 4.4, 0.3), Color = I.pal.core, Material = Enum.Material.Neon }, 3) }
		stand(d, "guard", parts, (d.left or 1.2) + 0.05, function(h, _dt, _t)
			local ch = model(d)
			local hrp = ch and ch.PrimaryPart
			local cf = (if hrp then hrp.CFrame else CFrame.lookAt(I.at, I.at + I.dir)) * CFrame.new(0, 0.6, -2)
			h.parts[1].CFrame = cf * CFrame.Angles(0, 0, 0.75)
			h.parts[2].CFrame = cf * CFrame.Angles(0, 0, -0.75)
		end)
	end,
	took = function(_d, I)
		K.flash(up(I.at, 0.5), I.pal.glow, 5, 0.2)
	end,
	answer = function(d, I)
		drop(d.n, "guard", 0.05)
		K.flash(up(I.at, 0.8), WHITE, 5, 0.12)
		K.slash(up(I.at), up(I.to), I.pal.glow, 1.8, 0.3)
		K.crescent(CFrame.lookAt(up(I.to, 1), up(I.to, 1) + I.dir), 7, I.pal.core, 0.3, 12, 1.2)
		land(I, I.to, I.radius, 1.3)
	end,
	give = function(d, I)
		drop(d.n, "guard", 0.05)
		K.ring(I.ground(I.at), 1, I.radius, I.pal.glow, 0.4, 14, 1 + (d.k or 2) * 0.4)
		land(I, I.at, I.radius, 0.6 + (d.k or 2) * 0.2)
	end,
	spent = function(d, I)
		drop(d.n, "guard", 0.15)
		K.slash(up(I.at), up(I.at + I.dir * 9), I.pal.core, 0.5, 0.2)
	end,
}
ON.shell = {
	shell = function(d, I)
		plates(d, I, 6, d.left or 5)
	end,
	took = function(d, I)
		local h = held(d, "plates")
		if h then
			h.k = 6 - (d.k or 0)
		end
		K.flash(up(I.at, 0.5), I.pal.core, 4, 0.18)
	end,
	burst = function(d, I)
		drop(d.n, "plates", 0.05)
		for i = 1, 6 do
			local dir = turn(I.dir, i * math.pi / 3)
			K.shoot(I, up(I.at, 0.4), up(I.at + dir * I.radius, 0), 0.8, 80, nil)
		end
		land(I, I.at, I.radius, 0.8 + (d.k or 1) * 0.15)
	end,
	mend = function(d, I)
		drop(d.n, "plates", 0.3)
		K.ring(I.ground(I.at), 6, 0.6, I.pal.glow, 0.5, 14, 1)
		K.pillar(I.ground(I.at), 1.6, 9, I.pal.core, 0.5)
	end,
}
ON.lives = {
	plates = function(d, I)
		plates(d, I, d.k or 3, d.left or 10)
	end,
	plate = function(d, I)
		local h = held(d, "plates")
		if h then
			h.k = d.k or 0
		end
		K.flash(up(I.at, 0.5), WHITE, 5, 0.14)
		K.debrisAt(I, I.at, 4)
	end,
	fly = function(_d, I)
		K.shoot(I, up(I.at), up(I.to), 0.9, 130, function()
			small(I, I.to)
		end)
	end,
	burst = function(d, I)
		drop(d.n, "plates", 0.05)
		land(I, I.at, I.radius, 0.6 + (d.k or 1) * 0.2)
	end,
}
ON.banner = {
	plant = function(d, I)
		local left = d.left or 10
		local g = I.ground(I.at)
		local parts = {
			solid({ Size = V(0.35, 11, 0.35), CFrame = CFrame.new(g + V(0, 5.5, 0)), Color = Color3.fromRGB(92, 70, 52), Material = Enum.Material.Wood }, left),
			solid({ Size = V(3.4, 5, 0.12), CFrame = CFrame.lookAt(g + V(0, 8, 0), g + V(0, 8, 0) + I.dir) * CFrame.new(1.8, 0, 0), Color = I.pal.core, Material = Enum.Material.Fabric }, left),
			solid({ Size = V(1.1, 1.1, 0.2), CFrame = CFrame.lookAt(g + V(0, 8, 0), g + V(0, 8, 0) + I.dir) * CFrame.new(1.8, 0.4, 0) * CFrame.Angles(0, 0, math.pi / 4), Color = I.pal.glow, Material = Enum.Material.Neon }, left),
		}
		for _, p in edge(I, I.at, I.radius, left) do
			table.insert(parts, p)
		end
		local h = stand(d, "banner", parts, left + 0.2)
		h.from = I.at
		-- (a beast's banner has one lying by it)
		local own = beastOf(d)
		local b = own and called(d, I, I.at + V(-I.dir.Z, 0, I.dir.X) * 3.4, left, 1, 1, own)
		h.bodies = if b then { b } else nil
		K.ring(g, 1, I.radius, I.pal.glow, 0.5, 14)
	end,
	move = function(d, I)
		local h = held(d, "banner")
		if h then
			local off = I.at - h.from
			for _, p in h.parts do
				p.CFrame += V(off.X, 0, off.Z)
			end
			for _, b in h.bodies or {} do
				b:go(b.at + V(off.X, 0, off.Z))
			end
			h.from = I.at
			K.flash(up(I.at, 3), I.pal.glow, 6, 0.3)
		end
	end,
}
ON.lend = {
	send = function(_d, I)
		K.shoot(I, up(I.at), up(I.to), 1.2, 90, function()
			K.ring(I.ground(I.to), 0.6, 4, I.pal.glow, 0.5, 12, 2)
			K.flash(up(I.to), I.pal.core, 5, 0.3)
		end)
	end,
	spot = function(d, I)
		local left = d.left or 6
		local parts = edge(I, I.to, I.radius, left)
		for i = 1, 6 do
			local a = i * math.pi / 3
			table.insert(parts, made(I, V(1.6, 3.2, 0.3), CFrame.lookAt(I.ground(I.to) + V(math.cos(a), 0, math.sin(a)) * I.radius + V(0, 1.6, 0), I.ground(I.to) + V(0, 1.6, 0)), left))
		end
		stand(d, "spot", parts, left + 0.2)
	end,
}
ON.vow = {
	vow = function(d, I)
		local left = d.left or 8
		if d.form == "blood" then
			local parts = {}
			for i = 1, 5 do
				table.insert(parts, solid({ Size = V(0.25, 1.4, 0.25), Color = Color3.fromRGB(196, 24, 44), Material = Enum.Material.Neon }, left))
			end
			stand(d, "vow", parts, left, function(h, _dt, t)
				local at = I.caster()
				for i, p in h.parts do
					local a = i * math.pi * 0.4 - t * 2.4
					p.CFrame = CFrame.new(at + V(math.cos(a) * 1.8, (t * 1.6 + i * 0.7) % 4 - 2.4, math.sin(a) * 1.8))
				end
			end)
		else
			stand(d, "vow", edge(I, I.at, 9, left), left)
			for i = 1, 6 do
				local a = i * math.pi / 3
				K.spike(I.ground(I.at) + V(math.cos(a), 0, math.sin(a)) * 3, 2.4, 1, STONE, Enum.Material.Slate, 0.5, V(math.cos(a), 0, math.sin(a)) * 0.4)
			end
		end
		K.ring(I.ground(I.at), 4, 0.5, I.pal.glow, 0.35, 12)
	end,
}
-- small beasts, guards and burning things of the move's own element
local function unit(I: any, form: string, at: Vector3, left: number): { any }
	local s = {}
	local function add(size: Vector3, off: CFrame, glow: boolean?)
		local p = if glow then solid({ Size = size, Color = I.pal.glow, Material = Enum.Material.Neon }, left) else made(I, size, CFrame.new(at), left)
		p.Name = if glow then p.Name else "Figure"
		table.insert(s, { p, off })
	end
	if form == "hunt" then
		add(V(1.3, 1.3, 3), CFrame.new(0, 1.9, 0))
		add(V(1.1, 1.1, 1.4), CFrame.new(0, 2.5, -2))
		add(V(0.8, 0.2, 0.2), CFrame.new(0, 2.7, -2.75), true)
		add(V(1, 1.4, 0.4), CFrame.new(0, 0.7, -1.1))
		add(V(1, 1.4, 0.4), CFrame.new(0, 0.7, 1.1))
	elseif form == "guard" then
		add(V(1.8, 2, 1), CFrame.new(0, 3, 0))
		add(V(1, 1, 1), CFrame.new(0, 4.5, 0))
		add(V(0.7, 0.2, 0.2), CFrame.new(0, 4.6, -0.55), true)
		add(V(1.6, 2, 0.8), CFrame.new(0, 1, 0))
		add(V(2.2, 2.8, 0.3), CFrame.new(0, 2.6, -1.1))
	else
		add(V(1.6, 1.6, 1.6), CFrame.new(0, 2, 0) * CFrame.Angles(0.6, 0.6, 0))
		add(V(0.8, 0.8, 0.8), CFrame.new(0, 2, 0), true)
	end
	return s
end
-- whoever is nearest strikes
local function bite(h: any, at: Vector3)
	local best, off = nil, 1e9
	for _, u in h.units or {} do
		local far = if u.body and not u.body.gone then (V(u.body.at.X, at.Y, u.body.at.Z) - at).Magnitude else 1e9
		if far < off then
			best, off = u.body, far
		end
	end
	if best and off < 26 then
		best:strike(at)
	end
end
ON.pack = {
	call = function(d, I)
		local left = (d.left or 10) + 0.3
		local units, parts, bodies = {}, {}, {}
		for i, u in d.units or {} do
			local at = K.v3(u)
			local b = called(d, I, at, left, i, #d.units)
			local s = if b then {} else unit(I, d.form, at, left)
			units[i] = { at = at, from = at, goal = at, t = 0, s = s, dir = I.dir, body = b }
			if b then
				table.insert(bodies, b)
			end
			for _, e in s do
				table.insert(parts, e[1])
			end
			K.pillar(I.ground(at), 1.2, 7, I.pal.core, 0.35)
		end
		local h = stand(d, "pack", parts, left, function(h, dt, t)
			for i, u in h.units do
				u.t = math.min(1, u.t + dt / 0.3)
				local at = u.from:Lerp(u.goal, u.t)
				u.at = at
				local moving = (u.goal - u.from).Magnitude > 0.3 and u.t < 1
				local g = I.ground(at)
				local cf = CFrame.lookAt(g, g + u.dir) * CFrame.new(0, if moving then math.abs(math.sin(t * 14 + i)) * 0.5 else 0, 0)
				for _, e in u.s do
					e[1].CFrame = cf * e[2]
				end
			end
		end)
		h.units, h.bodies = units, bodies
		if bodies[1] then
			K.light(bodies[1].root, I.pal.glow, 14, 1.4)
		end
	end,
	walk = function(d, I)
		local h = held(d, "pack")
		if not h then
			return
		end
		for i, x in d.units or {} do
			local u = h.units[i]
			if u then
				local to = K.v3(x)
				if (to - u.goal).Magnitude > 0.2 then
					u.dir = K.flat(to - u.at)
				end
				u.from, u.goal, u.t = u.at, to, 0
				if u.body then
					u.body:go(to)
				end
			end
		end
		for _, at in I.targets do
			bite(h, at)
			small(I, at)
		end
	end,
	pounce = function(d, I)
		ON.pack.walk(d, I)
		for _, u in (held(d, "pack") or {}).units or {} do
			if u.body then
				u.body:strike(I.at)
			end
		end
		land(I, I.at, 6, 1.2)
	end,
	blast = function(d, I)
		for _, u in d.units or {} do
			land(I, K.v3(u), I.radius, 1)
		end
		drop(d.n, "pack", 0.05)
	end,
}
ON.hush = {
	hush = function(d, I)
		-- (a still, dark circle, and everything in it held under slivers of glass)
		local left = d.left or 2.5
		local parts = edge(I, I.at, I.radius, left)
		table.insert(parts, solid({ Shape = Enum.PartType.Cylinder, Size = V(0.12, I.radius * 2, I.radius * 2), CFrame = CFrame.new(I.ground(I.at) + V(0, 0.05, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = I.pal.dark, Transparency = 0.45 }, left))
		for i = 1, K.Q(8) do
			local a = i * 2.4
			table.insert(parts, made(I, V(0.25, 1.4, 0.25), CFrame.new(I.ground(I.at) + V(math.cos(a), 0, math.sin(a)) * I.radius * (0.3 + (i % 4) * 0.18) + V(0, 3 + i % 3, 0)) * CFrame.Angles(0.4, a, 0.3), left))
		end
		stand(d, "still", parts, left + 0.2)
	end,
	["break"] = function(d, I)
		drop(d.n, "still", 0.05)
		K.ring(I.ground(I.at), 1, I.radius, WHITE, 0.3, 14, 1)
		for i, at in I.targets do
			if i <= 6 then
				K.slash(up(at, 5), up(at, -1), I.pal.glow, 1.1, 0.25)
			end
		end
		K.impactBeat(I, I.at, 1.2)
	end,
}
ON.inout = {
	draw = function(d, I)
		K.ring(I.ground(I.at), I.radius, 1.4, I.pal.core, d.time or 0.6, 16, 1)
		local parts = {}
		for i = 1, 8 do
			table.insert(parts, bar(I.at, I.at + I.dir, 0.3, I.pal.glow, 2, Enum.Material.Neon, 0.1))
		end
		stand(d, "spin", parts, (d.time or 0.6) + 0.1, function(h, _dt, t)
			local f = math.max(0.1, 1 - t / (d.time or 0.6))
			for i, p in h.parts do
				local a = i * math.pi / 4 + t * 7
				local q = up(I.at, 0) + V(math.cos(a), 0, math.sin(a)) * I.radius * f
				layBar(p, q, q + V(-math.sin(a) - math.cos(a) * 0.5, 0, math.cos(a) - math.sin(a) * 0.5) * 3 * f)
			end
		end)
	end,
	throw = function(d, I)
		drop(d.n, "spin", 0.05)
		K.ring(I.ground(I.at), 1, I.radius, I.pal.glow, 0.35, 16, 2)
		land(I, I.at, I.radius, 1.3)
	end,
}

-- ── the plain-to-see shape under each beat that would else be only small things (client/FxBody) ──
-- (a thrust, a cut, a shot and a landing carry theirs already: client/FxHands.kit)
local BODY: { [string]: { [string]: (any, any, any, any) -> () } } = {}
do
	local function round(I: any): () -> Vector3
		return function()
			return I.caster()
		end
	end
	-- round whoever does it: r studs wide, k strong
	local function self_(r: number, k: number, life: number?)
		return function(_d: any, I: any, P: any, B: any)
			B.ward(P, round(I), r, life or 0.5, k)
		end
	end
	-- something set down there
	local function put(k: number, of: string?)
		return function(d: any, I: any, P: any, B: any)
			local list = if of then pointsOf(d) else {}
			for i, at in if #list > 0 then list else { if of == "to" then I.to else I.at } do
				if i <= 4 then
					B.beacon(P, at, math.clamp(I.radius, 3, 9), 0.5, k)
				end
			end
		end
	end
	local function ground(k: number)
		return function(_d: any, I: any, P: any, B: any)
			B.wall(P, I.at, math.clamp(I.radius, 4, 20), k)
			B.beacon(P, I.at, math.clamp(I.radius, 3, 9), 0.5, k * 0.8)
		end
	end
	local function hit(k: number)
		return function(_d: any, I: any, P: any, B: any)
			B.touch(P, I.at, 4, k)
		end
	end
	local function go(k: number)
		return function(_d: any, I: any, P: any, B: any)
			B.muzzle(P, I.at, I.dir, k)
		end
	end
	local function out(k: number)
		return function(_d: any, I: any, P: any, B: any)
			B.spear(P, up(I.at), up(I.to), k)
		end
	end
	-- (a shot that was held back is a line all the way to where it lands; a cut and a quake have theirs)
	BODY.charge = { hold = self_(3.2, 0.9), loose = function(d, I, P, B)
		if d.form == "shot" then
			local s = 0.7 + 0.25 * (tonumber(d.stage) or 1)
			B.muzzle(P, I.at, I.dir, s)
			B.spear(P, up(I.at), up(I.to), s)
		end
	end }
	BODY.called = { mark = put(0.4) }
	BODY.plant = { stick = put(0.7, "targets") }
	-- (out of the hand and round: the way it goes, laid out before you)
	local function swing(k: number, tilt: number)
		return function(_d: any, I: any, P: any, B: any)
			local d = V(I.dir.X, 0, I.dir.Z)
			local at = I.at + V(0, 0.6, 0)
			B.muzzle(P, I.at, I.dir, k)
			B.sweep(P, CFrame.lookAt(at, at + (if d.Magnitude > 0.1 then d else V(0, 0, -1))) * CFrame.Angles(0, 0, tilt), math.clamp(I.radius, 7, 11), 0.4, k)
		end
	end
	BODY.boomerang = { throw = swing(1.1, 0.2) }
	BODY.lob = { lob = function(_d, I, P, B)
		B.muzzle(P, I.at, I.dir, 0.9)
		B.beacon(P, I.to, math.clamp(I.radius, 3, 9), 0.4, 0.5)
	end, mark = put(0.4) }
	BODY.sweep = { lit = swing(1.2, -0.1) }
	BODY.pulse = { beats = self_(4, 0.7) }
	BODY.brand = { brand = put(1.2, "to"), stack = hit(0.6), cash = hit(1) }
	BODY.echo = { double = put(0.6, "to"), strike = swing(0.9, -0.3) }
	BODY.facing = { way = swing(1, 0.05) }
	BODY.bounce = { send = go(1.2), skip = go(1.2), hop = hit(0.8) }
	BODY.focus = { focus = swing(1.2, -0.2) }
	BODY.stance = { stance = self_(3.4, 1) }
	BODY.turret = { stand = ground(0.7), beat = function(_d, I, P, B)
		B.wall(P, I.at, math.clamp(I.radius, 4, 16), 0.5)
	end }
	BODY.trap = { set = put(0.6, "targets"), leave = go(0.6) }
	BODY.fence = { stand = put(0.7, "targets"), cut = hit(0.5) }
	BODY.shatter = { rise = ground(0.9) }
	-- (the way it will roll, both edges of it, lit along the floor while it is on its way)
	BODY.roller = { roll = function(d, I, P, B)
		B.muzzle(P, I.at, I.dir, 1.2)
		local side, w = V(-I.dir.Z, 0, I.dir.X), (tonumber(d.width) or 4) * 0.5
		for _, k in { -1, 1 } do
			B.blade(P, I.ground(I.at) + I.dir * 2 + side * k * w + V(0, 0.15, 0), I.ground(I.to) + side * k * w + V(0, 0.15, 0), 0.9, (tonumber(d.time) or 1) + 0.35, { grow = true, calm = true, bend = V(0, 0, 0) })
		end
	end }
	BODY.loose = { circle = self_(4, 0.8) }
	BODY.hook = { line = out(0.7) }
	-- (the grip closes ON them: whoever has been caught is ringed the moment it happens)
	local function caught(_d: any, I: any, P: any, B: any)
		B.muzzle(P, I.at, I.dir, 1)
		B.touch(P, up(I.to), 4.2, 0.9)
		B.beacon(P, I.to, 4.5, 0.6, 0.8)
	end
	BODY.seize = { hold = caught, lift = caught, throw = go(1.2), miss = go(0.5) }
	BODY.tether = { peg = ground(0.7), tie = function(_d, I, P, B)
		-- (tied to nobody else yet: from you to them)
		local from = if (I.to - I.at).Magnitude < 3 then I.caster() else I.at
		B.spear(P, up(from), up(I.to), 0.9)
		B.beacon(P, I.to, 4, 0.5, 0.8)
	end, meet = hit(1) }
	BODY.drain = { drink = function(_d, I, P, B)
		B.wall(P, I.at, math.clamp(I.radius, 4, 18), 0.8)
	end, latch = function(_d, I, P, B)
		B.wall(P, I.at, math.clamp(I.radius, 4, 18), 0.8)
	end }
	BODY.link = { web = put(0.7, "targets") }
	BODY.swap = { double = self_(3, 0.8) }
	BODY.decoy = { double = self_(3, 0.8) }
	BODY.trail = { run = self_(3, 0.6) }
	BODY.anchor = { anchor = put(0.8) }
	BODY.ride = { ride = function(_d, I, P, B)
		B.muzzle(P, I.at, I.dir, 1.2)
		B.ward(P, round(I), 3.4, 0.45, 0.8)
	end }
	BODY.veil = { under = self_(3.2, 0.7) }
	BODY.skyfall = { up = self_(3.4, 1.1) }
	BODY.gates = { doors = function(d, I, P, B)
		B.beacon(P, I.at, 5, 0.5, 1)
		B.beacon(P, I.to, 5, 0.5, 1)
	end, through = hit(1) }
	BODY.riposte = { set = self_(3, 0.8), took = hit(0.9) }
	BODY.shell = { shell = self_(3.8, 1), took = hit(0.7) }
	BODY.lives = { plates = self_(3.8, 1), plate = hit(0.8) }
	BODY.banner = { plant = ground(0.9), move = put(0.7) }
	BODY.lend = { send = self_(3, 0.8), spot = put(1, "to") }
	BODY.vow = { vow = self_(3.6, 1.1) }
	BODY.pack = { call = function(d, I, P, B)
		for i, u in d.units or {} do
			if i <= 4 then
				B.beacon(P, K.v3(u), 4, 0.45, 0.6)
			end
		end
		B.ward(P, round(I), 3, 0.4, 0.5)
	end }
	BODY.hush = { hush = ground(1.1) }
	BODY.inout = { draw = function(_d, I, P, B)
		B.wall(P, I.at, math.clamp(I.radius * 0.6, 4, 14), 0.8)
	end }
	-- (a Monarch's own: by what the beat says of itself. The crowns draw their own, client/UltFx)
	local beats: { [any]: number }, kept = {}, 0
	function BODY.reign(d, I, P, B)
		if not beats[d.n] then
			kept += 1
			if kept > 40 then
				beats, kept = {}, 1
			end
		end
		local n = (beats[d.n] or 0) + 1
		beats[d.n] = n
		if n > 6 then
			return
		end
		local k = if n == 1 then 1.2 else 0.6
		local way = if d.to then I.to - I.at else Vector3.zero
		if way.Magnitude > 4 then
			B.spear(P, up(I.at), up(I.to), k)
			if n <= 2 then
				B.touch(P, I.to, 5, k * 0.8)
			end
		elseif I.at and (I.at - I.caster()).Magnitude > 5 then
			B.touch(P, I.at, 5, k)
			B.beacon(P, I.at, math.clamp(I.radius, 4, 9), 0.5, k * 0.8)
		else
			if d.radius and d.radius > 7 then
				B.wall(P, I.at, math.clamp(d.radius, 5, 20), k)
			end
			B.ward(P, round(I), 3.8, 0.5, k * 0.9)
		end
	end
end
PlayFx.BODY = BODY

-- ── the way in ──
local ready = false
local function start()
	if ready then
		return
	end
	ready = true
	-- (each class draws its plays in its own hand: client/FxHands)
	K = (require(script.Parent:WaitForChild("FxHands")) :: any).kit((require(script.Parent:WaitForChild("SkillFx")) :: any).kit)
	-- (each Monarch's own moves: client/ReignFx)
	;(require(script.Parent:WaitForChild("ReignFx")) :: any).join(ON, K, { stand = stand, held = held, drop = drop, solid = solid, bar = bar, edge = edge, up = up, land = land, small = small, points = pointsOf })
	-- (the Arch Monarch's: client/ArchFx)
	;(require(script.Parent:WaitForChild("ArchFx")) :: any).join(ON, (require(script.Parent:WaitForChild("ReignFx")) :: any).tools())
	-- (more plays, in packs: Hunter/PlaysMore)
	local T = { stand = stand, held = held, kept = kept, drop = drop, solid = solid, bar = bar, layBar = layBar, edge = edge, up = up, land = land, small = small, points = pointsOf, made = made, turn = turn, model = model, lay = LONG, called = called, beastOf = beastOf }
	;(require(script.Parent:WaitForChild("PlayFxBlades")) :: any)(ON, PlayFx.BODY, K, T)
	;(require(script.Parent:WaitForChild("PlayFxMagic")) :: any)(ON, PlayFx.BODY, K, T)
	RunService.RenderStepped:Connect(step)
end
function PlayFx.on(d: any): boolean
	if type(d) ~= "table" or type(d.play) ~= "string" or type(d.n) ~= "number" then
		return false
	end
	start()
	local set = ON[d.play]
	local f = set and set[d.ev]
	if not f and d.ev ~= "gone" then
		return false
	end
	local ok, err = pcall(function()
		local I = K.info(d)
		local b = BODY[d.play] and BODY[d.play][d.ev]
		if not BODY[d.play] and string.sub(d.play, 1, 6) == "reign_" and string.sub(d.play, -6) ~= "_crown" and d.ev ~= "gone" then
			b = BODY.reign :: any
		end
		if b and I.slot ~= "G" then -- (an ultimate's body is client/UltFx's)
			Watch.try("the body of " .. d.play, b, d, I, K.lookOf(I), K.Body)
		end
		-- (an ultimate's own beats, round whatever is drawn below; quiet if it fails)
		Watch.try("UltFx: beat", (require(script.Parent:WaitForChild("UltFx")) :: any).beat, d, I)
		-- (what a move draws for itself, in place of this beat or under it: client/FxSigns)
		if K.sign(d, I) then
			return
		elseif f then
			f(d, I)
		else
			-- (most things that end only need to go)
			drop(d.n)
		end
	end)
	if not ok then
		Watch.fail(d.play .. " " .. tostring(d.ev), err)
	end
	return ok
end
function PlayFx.begin(d: any)
	if d.play == "charge" then
		d.ev = "hold"
		PlayFx.on(d)
	end
end

-- YOUR OWN BODY: the server says a move sprang you up, dropped you, or set you running; moving a
-- character is its own client's job (the damage, and where it lands, stay the server's)
local riding = 0
function PlayFx.move(d: any)
	local player = Players.LocalPlayer
	local ch = player and player.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart") :: any
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if not root or not hum then
		return
	end
	if d.kind == "spring" then
		root.AssemblyLinearVelocity = V(root.AssemblyLinearVelocity.X, d.up or 54, root.AssemblyLinearVelocity.Z)
	elseif d.kind == "dive" then
		local dir = K and d.dir and K.v3(d.dir) or V(0, 0, 0)
		root.AssemblyLinearVelocity = dir * 40 + V(0, -120, 0)
	elseif d.kind == "sky" then
		-- (up out of reach, held there, then down)
		root.AssemblyLinearVelocity = V(0, 95, 0)
		riding += 1
		local mine = riding
		local t0 = os.clock()
		local c: any
		c = RunService.Heartbeat:Connect(function()
			local t = os.clock() - t0
			if t > (d.time or 1) or not root.Parent or riding ~= mine then
				c:Disconnect()
				-- (told to stop: the server has put you where you land)
				if root.Parent and riding == mine then
					root.AssemblyLinearVelocity = V(0, -140, 0)
				end
			elseif t > 0.25 then
				root.AssemblyLinearVelocity = V(0, 3, 0)
			end
		end)
	elseif d.kind == "ride" then
		riding += 1
		local mine = riding
		local t0 = os.clock()
		RunService:BindToRenderStep("PlayRide", 200, function()
			if riding ~= mine or os.clock() - t0 > (d.time or 2) or not root.Parent then
				RunService:UnbindFromRenderStep("PlayRide")
				return
			end
			-- (always forward, the way the camera looks: you steer, you don't stop)
			local cam = (game:GetService("Workspace") :: any).CurrentCamera
			local f = cam and cam.CFrame.LookVector or root.CFrame.LookVector
			local flat = V(f.X, 0, f.Z)
			if flat.Magnitude > 0.05 then
				hum:Move(flat.Unit, false)
			end
		end)
	elseif d.kind == "stop" then
		riding += 1
	end
end

return PlayFx
