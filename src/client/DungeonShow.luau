--[[
	THE ONE THING YOU REMEMBER, as it looks and sounds (server/HunterLive/DungeonShow says when).

	A door of stone grinding up on its chain, a round stone rolling through, a face that wakes over a
	door, a star through the roof, a lift going down round the fight, a flood climbing in it. Each has its
	own light and its own sound. Nothing here can be touched and nothing here decides anything.

		Show.play(d, H)    one cue: d.what, d.at and the rest;  H = { root = where to put things }
		Show.stop()        all of it gone (you left the Gate)
		Show.running()     -> the names of what is still going (tests)

	A lift and a flood are told again every few seconds; one that isn't any more ends by itself.
]]
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local CombatFx: any = require(script.Parent:WaitForChild("CombatFx") :: ModuleScript)
local WorldSfx: any = nil
pcall(function()
	WorldSfx = require(script.Parent:WaitForChild("WorldSfx", 5) :: ModuleScript)
end)
local WorldKit: any = nil
pcall(function()
	WorldKit = require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("WorldKit"))
end)

local V3, rgb, M = Vector3.new, Color3.fromRGB, Enum.Material
local GOLD, STONE = rgb(255, 196, 92), rgb(120, 114, 122)
local Show = {}
Show.QUIET = 12 -- (seconds without a word from the server, and a lift or a flood is over)

local going: { [string]: any } = {}
local conn: RBXScriptConnection? = nil

local function v3(t: any): Vector3
	return V3(t[1], t[2], t[3])
end
local function sound(name: string, at: any, volume: number?, pitch: number?)
	if WorldSfx then
		pcall(WorldSfx.play, name, at, { volume = volume or 1, pitch = pitch or 1 })
	end
end
local function loop(name: string, at: any, volume: number?, pitch: number?): any
	local h = nil
	if WorldSfx then
		pcall(function()
			h = WorldSfx.loop(name, at, { volume = volume or 1, pitch = pitch or 1, fadeIn = 0.6 })
		end)
	end
	return h
end
local function hush(h: any, secs: number?)
	if h then
		pcall(h.stop, h, secs or 0.5)
	end
end
local function shake(at: Vector3, amount: number, radius: number)
	pcall(CombatFx.shakeAt, at, amount, radius)
end
local function part(into: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material, clear: number?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
	if shape then
		p.Shape = shape
	end
	p.Size, p.CFrame, p.Color, p.Material, p.Transparency = size, cf, color, mat, clear or 0
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = into
	return p
end
local function light(p: BasePart, color: Color3, range: number, bright: number): PointLight
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = color, range, bright, false
	l.Parent = p
	return l
end
local function folder(H: any, name: string): Model
	local f = Instance.new("Model")
	f.Name = "Show_" .. name
	f.Parent = H and H.root or Workspace
	return f
end
local function fade(p: Instance, secs: number, props: any?)
	TweenService:Create(p, TweenInfo.new(secs), props or { Transparency = 1 }):Play()
	-- (what it wears goes with it)
	for _, c in if props == nil then p:GetChildren() else {} do
		if c:IsA("BasePart") and c:GetAttribute("WorldPiece") then
			TweenService:Create(c, TweenInfo.new(secs), { Transparency = 1 }):Play()
		end
	end
end
-- the kit's mesh over a part, if it is here (what a dungeon's own rocks and barrels look like). It is hung on the
-- part, never set down beside it: what falls, swings or rushes past takes its looks along (laid on an anchored part
-- they stayed where they were made: every tree and heap of gold of a ride stood in one pile, in the middle of its deck)
local function dress(p: BasePart, role: string)
	if WorldKit then
		p:SetAttribute("WorldRole", role)
		local held = p.Anchored
		p.Anchored = false
		pcall(WorldKit.dressOne, p)
		p.Anchored = held
	end
end
-- one thing that goes on for a while: step(t, dt) each frame until it says it's over
local function run(name: string, f: Model?, step: (number, number) -> boolean?, over: (() -> ())?)
	local old = going[name]
	if old then
		going[name] = nil
		if old.over then
			pcall(old.over)
		end
		if old.folder then
			old.folder:Destroy()
		end
	end
	going[name] = { folder = f, step = step, over = over, t = 0 }
	if not conn then
		conn = RunService.RenderStepped:Connect(function(dt: number)
			local any = false
			for key, g in going do
				g.t += dt
				local ok, done = pcall(g.step, g.t, dt)
				if not ok then
					warn("[DungeonShow] " .. key .. ": " .. tostring(done))
				end
				if not ok or done then
					if going[key] == g then
						going[key] = nil
					end
					if g.over then
						pcall(g.over)
					end
					if g.folder then
						g.folder:Destroy()
					end
				else
					any = true
				end
			end
			if not any and next(going) == nil and conn then
				conn:Disconnect()
				conn = nil
			end
		end)
	end
end
function Show.running(): { string }
	local out = {}
	for name in going do
		table.insert(out, name)
	end
	table.sort(out)
	return out
end
function Show.stop()
	for name, g in going do
		going[name] = nil
		if g.over then
			pcall(g.over)
		end
		if g.folder then
			g.folder:Destroy()
		end
	end
	if conn then
		conn:Disconnect()
		conn = nil
	end
end
local function tagOf(d: any): string
	return tostring(d.id or 0)
end

local CUE: { [string]: (any, any) -> () } = {}

-- ── the door of two weights ──
function CUE.clunk(d: any)
	local at = v3(d.at)
	sound("chain.rattle", at, 1, 0.7)
	sound("bell.hit", at, 0.5, 0.45)
	pcall(CombatFx.dust, at - V3(0, 5, 0), 2.4, 12)
	shake(at, 0.35, 90)
end
function CUE.press(d: any)
	local at = v3(d.at)
	sound("metal.clang", at, if d.on then 0.8 else 0.4, if d.on then 0.62 else 0.8)
	if d.on then
		pcall(CombatFx.groundRing, at - V3(0, 0.8, 0), GOLD, 8, { dust = true })
		pcall(CombatFx.sparks, at, GOLD, 8)
	end
end
-- (a shoulder against the stone: it groans, and dust runs out of its top)
function CUE.heave(d: any)
	local at = v3(d.at)
	sound("earth.scrape", at, 0.9, 0.55)
	sound("chain.rattle", at, 0.6, 0.6)
	pcall(CombatFx.dust, at + V3(0, 9, 0), 2, 10)
	shake(at, 0.25, 60)
end
-- (a crate off along its groove)
function CUE.push(d: any)
	local at = v3(d.at)
	sound("earth.scrape", at, 0.7, 1.15)
	pcall(CombatFx.dust, at - V3(0, 2, 0), 1.6, 8)
end
function CUE.grind(d: any)
	local at = v3(d.at)
	sound("earth.scrape", at, if d.up then 1 else 0.8, if d.up then 0.8 else 0.62)
	sound("chain.rattle", at, 0.8, if d.up then 1 else 0.75)
	pcall(CombatFx.dust, at, 2, 12)
	shake(at, if d.up then 0.3 else 0.15, 70)
end
function CUE.thud(d: any)
	local at = v3(d.at)
	sound("gate.whomp", at, 0.9, 0.75)
	pcall(CombatFx.dust, at, 3.4, 20)
	shake(at, 0.6, 90)
end
function CUE.open(d: any)
	local at = v3(d.at)
	sound("bell.ring", at, 0.9, 0.8)
	sound("gate.whomp", at, 1, 0.9)
	sound("chain.rattle", at, 0.7, 0.6)
	pcall(CombatFx.flash, at, GOLD, 2)
	pcall(CombatFx.sparks, at, GOLD, 24)
	shake(at, 0.5, 100)
end

-- ── the stone ──
-- (a ball of broken rock, with the heat of the rolling in its cracks: never a plain sphere)
local function boulder(f: Model, r: number): BasePart
	local body = part(f, "Stone", V3(r * 2, r * 2, r * 2), CFrame.new(0, -500, 0), STONE, M.Slate, nil, Enum.PartType.Ball)
	f.PrimaryPart = body
	for k = 1, 14 do
		local a, b = k * 2.399, math.asin(1 - 2 * (k - 0.5) / 14)
		local out = CFrame.Angles(0, a, 0) * CFrame.Angles(b, 0, 0)
		local size = r * (0.62 + (k * 5 % 4) * 0.09)
		local chunk = part(f, "Chunk", V3(size, size * 0.8, r * 0.5), body.CFrame * out * CFrame.new(0, 0, -r * 0.83) * CFrame.Angles(0.2, 0.3, k), if k % 3 == 0 then rgb(96, 91, 98) else STONE, M.Slate)
		if k % 2 == 0 then
			dress(chunk, "rock_mass")
		end
		if k % 3 == 1 then
			part(f, "Seam", V3(size * 0.9, 0.35, r * 0.42), body.CFrame * out * CFrame.new(0, size * 0.44, -r * 0.88), rgb(255, 146, 60), M.Neon)
		end
	end
	return body
end
function CUE.stone(d: any, H: any)
	local from, to = v3(d.at), v3(d.to)
	local r = d.r or 6.5
	local dir = (to - from).Unit
	local f = folder(H, "stone")
	local body = boulder(f, r)
	light(body, rgb(255, 160, 84), 26, 2)
	local wait, secs = d.wait or 1.6, d.secs or 5
	local noise = nil
	local puff, bang = 0, false
	sound("rumble", from, 1.2, 0.8)
	shake(from, 0.6, 160)
	run("stone" .. tagOf(d), f, function(t: number, dt: number): boolean?
		if t < wait then
			-- (it's behind the wall yet: dust out of the wall, and the ground shakes)
			puff -= dt
			if puff <= 0 then
				puff = 0.3
				pcall(CombatFx.dust, from + V3(math.random(-6, 6), math.random(2, 12), 0), 2.2, 6)
				shake(from, 0.3, 140)
			end
			return
		end
		local k = (t - wait) / secs
		if not noise then
			noise = loop("earth.rumble", body, 1.3, 0.9)
			sound("boss.debris", from, 1.2, 0.8)
			pcall(CombatFx.debris, from + V3(0, 6, 0), 18, STONE, 14, 1.6)
			pcall(CombatFx.dust, from, 6, 30)
			shake(from, 1, 150)
		end
		if k >= 1 then
			if not bang then
				bang = true
				local at = to + V3(0, r, 0)
				sound("boss.crash", at, 1.3, 0.85)
				sound("earth.burst", at, 1, 0.8)
				pcall(CombatFx.debris, at, 30, STONE, 24, 2)
				pcall(CombatFx.dust, to, 8, 40)
				pcall(CombatFx.groundRing, to, rgb(255, 190, 130), 20, { dust = true })
				shake(at, 1.4, 180)
				-- (its pieces stay where it broke, for a while)
				local left = folder(H, "stoneLeft")
				for i = 1, 8 do
					local a = i * 0.785 + 0.3
					local size = r * (0.34 + (i * 3 % 4) * 0.1)
					local p = part(left, "Piece", V3(size * 1.3, size, size), CFrame.new(to - dir * 3 + V3(math.cos(a) * r * (0.5 + i % 3 * 0.4), size * 0.36, math.sin(a) * r * (0.5 + i % 3 * 0.4))) * CFrame.Angles(i, i * 2, 0.4), STONE, M.Slate)
					dress(p, "rock_mass")
				end
				task.delay(45, function()
					left:Destroy()
				end)
			end
			return true
		end
		local at = from:Lerp(to, k) + V3(0, r - 0.2 + math.abs(math.sin(t * 7)) * 0.35, 0)
		f:PivotTo(CFrame.new(at) * CFrame.fromAxisAngle(V3(0, 1, 0):Cross(dir), (to - from).Magnitude * k / r))
		puff -= dt
		if puff <= 0 then
			puff = 0.14
			pcall(CombatFx.dust, at - V3(0, r - 0.4, 0) - dir * 3, 3, 7)
			shake(at, 0.45, 80)
		end
		return
	end, function()
		hush(noise, 0.3)
	end)
end

-- ── the ramp ──
local RED = rgb(255, 70, 62)
-- (d.at at the top, d.to where the ramp ends, d.on over the landing; d.w: how wide its lane is)
function CUE.roll(d: any, H: any)
	local from, to, on = v3(d.at), v3(d.to), v3(d.on)
	local r, wait, secs, more = d.r or 3.4, d.wait or 1.4, d.secs or 4, d.more or 0.3
	local f = folder(H, "roll")
	local body = boulder(f, r)
	light(body, rgb(255, 160, 84), 20, 1.8)
	local lane = folder(H, "lane")
	local way = to - from
	local len, dir = way.Magnitude, way.Unit
	local lie = CFrame.lookAt(from, to)
	-- (its lane, red on the slope: what is left of it is what the stone still has to come down)
	local bed = part(lane, "RollLane", V3(d.w or 7, 0.12, len), lie * CFrame.new(0, 0.12, -len / 2), RED, M.Neon, 1)
	local rims, arrows = {}, {}
	for side = -1, 1, 2 do
		table.insert(rims, { part = part(lane, "RollRim", V3(0.32, 0.16, len), lie * CFrame.new(side * (d.w or 7) / 2, 0.16, -len / 2), RED, M.Neon, 1), x = side * (d.w or 7) / 2 })
	end
	for z = 8, len - 4, 15 do
		for side = -1, 1, 2 do
			-- (two bars that meet: the way it comes)
			local bar = part(lane, "RollArrow", V3(0.5, 0.14, 3), lie * CFrame.new(side * 0.95, 0.2, -z) * CFrame.Angles(0, side * math.rad(40), 0), RED, M.Neon, 1)
			table.insert(arrows, { part = bar, z = z })
		end
	end
	local noise, puff, bang = nil, 0, false
	sound("rumble", from, 0.8, 1.05)
	run("roll" .. tagOf(d) .. ":" .. tostring(d.k), f, function(t: number, dt: number): boolean?
		-- (it comes up quickly, and beats until the stone is on its way)
		local seen = math.clamp(t / 0.2, 0, 1)
		local beat = 0.5 + 0.5 * math.sin(t * 9)
		local gone = math.clamp((t - wait) / secs, 0, 1)
		local left = len * (1 - gone)
		if left < 1 then
			lane:Destroy()
		else
			bed.Size, bed.CFrame = V3(bed.Size.X, 0.12, left), lie * CFrame.new(0, 0.12, -(len - left / 2))
			bed.Transparency = 1 - seen * (0.24 + 0.1 * beat)
			for _, m in rims do
				m.part.Size, m.part.CFrame = V3(0.32, 0.16, left), lie * CFrame.new(m.x, 0.16, -(len - left / 2))
				m.part.Transparency = 1 - seen * 0.85
			end
			for _, a in arrows do
				-- (a light that runs down them, the way the stone will)
				a.part.Transparency = if a.z < len - left then 1 else 1 - seen * (0.35 + 0.6 * math.clamp(1 - math.abs((t * 70) % (len + 30) - a.z) / 22, 0, 1))
			end
		end
		if t < wait then
			return
		end
		local along = t - wait
		if not noise then
			noise = loop("earth.rumble", body, 0.8, 1.2)
			sound("boss.debris", from, 0.8, 1)
			pcall(CombatFx.dust, from, 3, 12)
		end
		local at: Vector3
		if along <= secs then
			at = from + way * (along / secs)
		else
			at = to:Lerp(on, math.clamp((along - secs) / more, 0, 1))
		end
		if along >= secs + more then
			if not bang then
				bang = true
				local mid = at + V3(0, r, 0)
				sound("earth.burst", mid, 0.8, 1.1)
				pcall(CombatFx.debris, mid, 12, STONE, 16, 1.4)
				pcall(CombatFx.dust, at, 4, 16)
				shake(mid, 0.5, 60)
			end
			return true
		end
		-- (it hops a little: a stone, not a ball on a rail)
		at += V3(0, r - 0.15 + math.abs(math.sin(along * 6 + (d.k or 0))) * 0.5, 0)
		f:PivotTo(CFrame.new(at) * CFrame.fromAxisAngle(V3(0, 1, 0):Cross(dir).Unit, along * len / secs / r))
		puff -= dt
		if puff <= 0 then
			puff = 0.2
			pcall(CombatFx.dust, at - V3(0, r - 0.4, 0) - dir * 2, 1.8, 4)
			shake(at, 0.22, 40)
		end
		return
	end, function()
		hush(noise, 0.3)
		lane:Destroy()
	end)
end
-- one of them has run into somebody
function CUE.bump(d: any)
	local at = v3(d.at)
	sound("earth.burst", at, 1, 0.9)
	pcall(CombatFx.debris, at, 10, STONE, 16, 1.1)
	pcall(CombatFx.dust, at - V3(0, 2, 0), 3, 14)
	shake(at, 0.9, 40)
end
-- the coins up the ramp: they turn; each one taken rings a step higher than the last
function CUE.penny(d: any, H: any)
	local at = v3(d.at)
	if d.list then
		local set: { any }? = nil
		run("pennies" .. tagOf(d) .. ":" .. tostring(d.k), nil, function(t: number): boolean?
			if not set then
				set = {}
				local root = H and H.gate or Workspace:FindFirstChild("Dungeons") or Workspace
				for _, p in root:GetDescendants() do
					if (p.Name == "RampCoin" or p.Name == "RampCoinRim") and (p.CFrame.Position - at).Magnitude < (d.reach or 120) then
						table.insert(set :: { any }, { part = p, at = p.CFrame.Position })
					end
				end
			end
			local some = false
			for _, c in set :: { any } do
				if c.part.Parent then
					some = true
					c.part.CFrame = CFrame.new(c.at + V3(0, math.sin(t * 2.4 + c.at.Y) * 0.25, 0)) * CFrame.Angles(0, t * 2.6 + c.at.Y * 0.2, 0)
				end
			end
			return not some or t > 120
		end)
		return
	end
	sound("bell.chime", at, 0.9, 1 + ((d.n or 1) - 1) % 12 * 0.07) -- (a tall tower has many: it begins again)
	pcall(CombatFx.sparks, at, GOLD, 12)
	pcall(CombatFx.flash, at, GOLD, 1.6)
end

-- ── the doorkeeper ──
function CUE.stir(d: any)
	local at = v3(d.at)
	sound("golem.grind", at, 1.2, 0.7)
	sound("giant.step", at, 0.8, 0.8)
	pcall(CombatFx.sparks, at, rgb(255, 176, 84), 14)
	pcall(CombatFx.debris, at + V3(0, 8, 0), 10, STONE, 12, 0.9)
	pcall(CombatFx.dust, v3(d.foot), 3.4, 18)
	shake(at, 0.7, 170)
end
function CUE.wake(d: any)
	local at = v3(d.at)
	sound("giant.voice", at, 1.3, 0.7)
	sound("golem.grind", at, 1.2, 0.6)
	task.delay(0.9, sound, "gate.whomp", at, 1.2, 0.7)
	task.delay(1.4, sound, "bell.ring", at, 1, 0.6)
	pcall(CombatFx.flash, at, rgb(255, 214, 130), 3)
	pcall(CombatFx.sparks, at, rgb(255, 200, 110), 30)
	pcall(CombatFx.debris, at + V3(0, 8, 0), 18, STONE, 16, 1.2)
	pcall(CombatFx.dust, v3(d.foot), 6, 34)
	shake(at, 1.2, 220)
end

-- ── the star ──
function CUE.star(d: any, H: any)
	local at = v3(d.at)
	local secs, up = d.secs or 2.4, d.up or 40
	local top = at + V3(0, up, 0)
	local f = folder(H, "star")
	local core = part(f, "Star", V3(3.2, 9, 3.2), CFrame.new(0, -500, 0), rgb(214, 240, 255), M.Neon, 0.05, Enum.PartType.CornerWedge) -- (till its mesh lies over it, and where none can: points, not bricks)
	f.PrimaryPart = core
	dress(core, "crystal_shard")
	for k = 1, 4 do
		local s = part(f, "StarSide", V3(1.8, 5.4, 1.8), core.CFrame * CFrame.Angles(0, k * math.pi / 2, 0) * CFrame.Angles(0.5, 0, 0) * CFrame.new(0, 1.2, 0), rgb(132, 190, 255), M.Neon, 0.1, Enum.PartType.CornerWedge)
		dress(s, "crystal_shard")
	end
	local lamp = light(core, rgb(150, 205, 255), 50, 0)
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position, a1.Position = V3(-2.4, 2, 0), V3(2.4, 2, 0)
	a0.Parent, a1.Parent = core, core
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Lifetime, trail.LightEmission, trail.FaceCamera = 0.5, 1, true
	trail.Color = ColorSequence.new(rgb(220, 242, 255), rgb(84, 140, 255))
	trail.Transparency = NumberSequence.new(0.15, 1)
	trail.WidthScale = NumberSequence.new(1, 0.1)
	trail.Parent = core
	local fall = 0.62
	local grit, broke = 0, false
	sound("cine.meteor", top, 1, 1)
	run("star" .. tagOf(d), f, function(t: number, dt: number): boolean?
		if t >= secs then
			return true
		end
		if t < secs - fall then
			-- (the roof gives first: grit, and a light behind it that grows)
			grit -= dt
			if grit <= 0 and not d.open then
				grit = 0.22
				pcall(CombatFx.debris, top - V3(math.random(-5, 5), 2, math.random(-5, 5)), 4, STONE, 5, 0.8)
				shake(at, 0.25, 120)
			end
			core.CFrame = CFrame.new(top + V3(18, 8, 26) * (if d.open then 6 * (1 - t / secs) else 0))
			lamp.Brightness = 3 * t / secs
			return
		end
		if not broke then
			broke = true
			sound("boss.debris", top, 1.2, 0.9)
			if not d.open then
				pcall(CombatFx.debris, top, 22, STONE, 18, 2)
				pcall(CombatFx.dust, top - V3(0, 3, 0), 6, 26)
			end
		end
		local k = 1 - (secs - t) / fall
		f:PivotTo(CFrame.new(top:Lerp(at + V3(0, 3, 0), k * k)) * CFrame.Angles(0.25, t * 9, 0.2))
		lamp.Brightness = 4
		return
	end)
end
function CUE.land(d: any)
	local at = v3(d.at)
	local r = d.r or 17
	local ice = rgb(176, 224, 255)
	sound("meteorImpact", at, 1.3, 0.95)
	sound("frost.shatter", at, 0.9, 0.8)
	sound("holy.chime", at, 0.8, 0.7)
	pcall(CombatFx.flash, at + V3(0, 4, 0), ice, 5)
	pcall(CombatFx.groundRing, at, ice, r, { dust = true })
	pcall(CombatFx.sphere, at + V3(0, 3, 0), ice, 3, r * 0.9, 0.6, M.ForceField, 0.3)
	pcall(CombatFx.debris, at, 28, STONE, r, 1.5)
	pcall(CombatFx.sparks, at + V3(0, 3, 0), ice, 40)
	pcall(CombatFx.dust, at, 7, 34)
	shake(at, 1.5, 220)
end

-- ── the lift: the walls of its shaft go up past you, course after course, lamp after lamp ──
local function cameraAt(): Vector3
	local cam = Workspace.CurrentCamera
	return if cam then cam.CFrame.Position else V3(0, 0, 0)
end
function CUE.lift(d: any, H: any)
	local key = "lift" .. tagOf(d)
	local g = going[key]
	if g then
		g.heard = g.t
		return
	end
	local at = v3(d.at)
	local W, high, D = d.size[1], d.size[2], d.size[3]
	local f = folder(H, "lift")
	local rock, course, lampC = rgb(62, 58, 66), rgb(104, 98, 106), rgb(255, 188, 104)
	local SPEED, PITCH = 26, 13
	local sides = {}
	for k, s in { { V3(-1, 0, 0), W, D }, { V3(1, 0, 0), W, D }, { V3(0, 0, -1), D, W }, { V3(0, 0, 1), D, W } } do
		local out, off, long = s[1], s[2] / 2 - 0.7, s[3]
		local side: any = { out = out, off = off, ribs = {}, shown = true }
		local face = CFrame.lookAt(at + out * off, at + out * (off - 1))
		side.face = face
		side.sheet = part(f, "ShaftWall", V3(long, 1, 0.3), face * CFrame.new(0, -400, 0), rock, M.Slate)
		for i = 0, math.ceil(high / PITCH) do
			local rib: any = { i = i }
			rib.bar = part(f, "ShaftCourse", V3(long, 2.2, 1), face, course, if k % 2 == 0 then M.Metal else M.Slate)
			rib.lamps = {}
			local n = math.max(2, math.floor(long / 44))
			for j = 1, n do
				local x = (j - 0.5) / n * long - long / 2
				local l = part(f, "ShaftLamp", V3(3, 0.9, 0.7), face, lampC, M.Neon)
				if j == math.ceil(n / 2) then
					light(l, lampC, 34, 1.3)
				end
				table.insert(rib.lamps, { part = l, x = x })
			end
			table.insert(side.ribs, rib)
		end
		sides[k] = side
	end
	-- (the four great chains it hangs on, either side of the way through, and the light that comes up round its edge)
	local chains, LINK = {}, 7
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			local foot = at + V3(sx * math.min(19, W / 2 - 8), 0, sz * D * 0.22)
			part(f, "LiftShoe", V3(4.4, 1.6, 4.4), CFrame.new(foot + V3(0, 0.8, 0)), course, M.Metal)
			local c: any = { foot = foot, links = {} }
			for i = 0, math.ceil(high / LINK) do
				local l = part(f, "LiftLink", V3(if i % 2 == 0 then 2.6 else 1, LINK * 0.86, if i % 2 == 0 then 1 else 2.6), CFrame.new(foot), rgb(150, 142, 134), M.Metal)
				table.insert(c.links, { part = l, i = i })
			end
			table.insert(chains, c)
		end
	end
	for k, e in { { V3(0, 0, D / 2 - 1.4), V3(W - 3, 0.3, 0.9) }, { V3(0, 0, 1.4 - D / 2), V3(W - 3, 0.3, 0.9) }, { V3(W / 2 - 1.4, 0, 0), V3(0.9, 0.3, D - 3) }, { V3(1.4 - W / 2, 0, 0), V3(0.9, 0.3, D - 3) } } do
		part(f, "LiftEdge", e[2], CFrame.new(at + e[1] + V3(0, 0.2 + k * 0.01, 0)), lampC, M.Neon)
	end
	local hum, wind = loop("amb.gears", at + V3(0, 6, 0), 1.2, 0.8), loop("amb.wind", at + V3(0, 20, 0), 0.8, 1.1)
	sound("gate.down", at, 1, 0.7)
	sound("chain.rattle", at, 1, 0.6)
	shake(at, 0.8, 200)
	local moved, speed, first = 0, 0, d.since and d.since > 3
	local ends = nil
	run(key, f, function(t: number, dt: number): boolean?
		local me = going[key]
		if me and me.ending and not ends then
			ends = t
			sound("gate.down", at, 1, 0.9)
			sound("metal.clang", at, 1, 0.5)
			shake(at, 0.9, 200)
		elseif me and t - (me.heard or 0) > Show.QUIET then
			return true
		end
		local want = if ends then math.max(6, SPEED * (1 - (t - ends) / 1.6)) else SPEED
		if me and me.jolt and t < me.jolt then
			want = 78
		end
		speed += (want - speed) * math.min(1, dt * 4)
		moved += speed * dt
		-- (its shaft comes up out of the floor as you sink into it, and goes on up over the roof at the end)
		local top = if first then high else math.min(high, moved * 1.6)
		local low = if ends then math.min(high, (t - ends) / 1.5 * high) else 0
		if low >= high - 0.1 then
			return true
		end
		local cam = cameraAt()
		for _, c in chains do
			for _, l in c.links do
				local n = #c.links * LINK
				local y = (l.i * LINK + moved) % n
				l.part.CFrame = CFrame.new(c.foot + V3(0, 1.4 + LINK / 2 + y, 0))
				l.part.Transparency = if y + LINK > high - 1 or y < low - LINK then 1 else 0
			end
		end
		for _, s in sides do
			-- (never between you and the fight: a wall your camera is behind isn't drawn)
			local shown = (cam - at):Dot(s.out) < s.off - 0.6
			s.sheet.Transparency = if shown then 0 else 1
			s.sheet.Size = V3(s.sheet.Size.X, math.max(0.2, top - low), 0.3)
			s.sheet.CFrame = s.face * CFrame.new(0, (top + low) / 2, 0.25)
			for _, rib in s.ribs do
				local y = (rib.i * PITCH + moved) % ((math.ceil(high / PITCH) + 1) * PITCH)
				local on = shown and y > low + 1 and y < top - 1
				rib.bar.Transparency = if on then 0 else 1
				rib.bar.CFrame = s.face * CFrame.new(0, y, -0.2)
				for _, l in rib.lamps do
					l.part.Transparency = if on then 0 else 1
					l.part.CFrame = s.face * CFrame.new(l.x, y + 3, -0.4)
					local lamp = l.part:FindFirstChildOfClass("PointLight")
					if lamp then
						lamp.Enabled = on
					end
				end
			end
		end
		return
	end, function()
		hush(hum, 0.8)
		hush(wind, 0.8)
	end)
end
function CUE.jolt(d: any)
	local at = v3(d.at)
	local g = going["lift" .. tagOf(d)]
	if g then
		g.jolt = g.t + 0.45
	end
	sound("chain.rattle", at + V3(0, 14, 0), 1.2, 0.55)
	sound("gate.whomp", at, 1.2, 0.7)
	sound("metal.clang", at, 0.9, 0.45)
	for k = 1, 4 do
		local a = k * math.pi / 2 + 0.6
		pcall(CombatFx.sparks, at + V3(math.cos(a) * d.size[1] * 0.46, 3, math.sin(a) * d.size[3] * 0.46), rgb(255, 190, 90), 16)
		pcall(CombatFx.dust, at + V3(math.cos(a) * d.size[1] * 0.3, 0, math.sin(a) * d.size[3] * 0.3), 4, 14)
	end
	shake(at, 1.3, 240)
end

-- ── the flood ──
function CUE.flood(d: any, H: any)
	local key = "flood" .. tagOf(d)
	local g = going[key]
	if g then
		g.heard = g.t
		return
	end
	local at = v3(d.at)
	local W, high, D = d.size[1], d.size[2], d.size[3]
	local f = folder(H, "flood")
	local deep, foam = rgb(52, 116, 138), rgb(214, 238, 240)
	local sheet = part(f, "FloodWater", V3(W, 0.4, D), CFrame.new(at - V3(0, 1, 0)), deep, M.SmoothPlastic, 0.42)
	sheet.Reflectance = 0.12
	-- (lines of foam drifting over it, and where it comes in)
	local lines, jets, floats = {}, {}, {}
	for i = 1, 14 do
		local len = 9 + (i * 7 % 5) * 5
		table.insert(lines, { part = part(f, "FloodFoam", V3(len, 0.08, 0.7 + i % 3 * 0.35), CFrame.new(at), foam, M.SmoothPlastic, 0.5), x = (i * 0.381 % 1 - 0.5) * (W - len - 4), z = i * 0.618 % 1, v = 0.02 + i % 4 * 0.012 })
	end
	for i, s in { V3(-1, 0, -0.55), V3(1, 0, -0.55), V3(-1, 0, 0.5), V3(1, 0, 0.5) } do
		local y = 13 + i % 2 * 4
		local p = at + V3(s.X * (W / 2 - 0.5), y, s.Z * D / 2)
		local hole = part(f, "FloodHole", V3(1.2, 4.6, 6), CFrame.new(p), rgb(18, 24, 28), M.Slate)
		local _ = hole
		local fallen = part(f, "FloodFall", V3(1.3, y, 4.6), CFrame.new(p - V3(s.X * 1.1, y / 2, 0)), rgb(150, 208, 220), M.SmoothPlastic, 0.35)
		dress(fallen, "waterfall")
		local spray = Instance.new("ParticleEmitter")
		spray.Texture = "rbxasset://textures/particles/smoke_main.dds"
		spray.Rate, spray.Lifetime, spray.Speed = 16, NumberRange.new(0.5, 1), NumberRange.new(3, 8)
		spray.Size = NumberSequence.new(2, 6)
		spray.Transparency = NumberSequence.new(0.6, 1)
		spray.Color = ColorSequence.new(foam)
		spray.SpreadAngle = Vector2.new(60, 60)
		spray.Acceleration = V3(0, -14, 0)
		local foot = part(f, "FloodSpray", V3(3, 0.2, 5), CFrame.new(p - V3(s.X * 2.4, y, 0)), foam, M.SmoothPlastic, 1)
		spray.Parent = foot
		table.insert(jets, { fall = fallen, foot = foot, spray = spray, top = p, x = s.X })
	end
	for i = 1, 5 do
		local size = if i % 2 == 0 then V3(3, 3.6, 3) else V3(3.2, 3, 3.2)
		local p = part(f, "FloodFloat", size, CFrame.new(at), rgb(122, 88, 58), M.WoodPlanks)
		dress(p, if i % 2 == 0 then "barrel" else "crate")
		local m = Instance.new("Model")
		m.Name = "Float"
		p.Parent = m
		m.PrimaryPart = p
		m.Parent = f
		table.insert(floats, { model = m, x = (i * 0.29 % 1 - 0.5) * W * 0.7, z = (i * 0.47 % 1 - 0.5) * D * 0.7, a = i * 1.3 })
	end
	local roar, lap = loop("water.flow", at + V3(0, 5, 0), 1.3, 0.8), loop("amb.water.lap", at, 0.9, 0.9)
	sound("water.burst", at + V3(0, 10, 0), 1.3, 0.7)
	sound("boss.debris", at + V3(0, 10, 0), 0.8, 0.9)
	shake(at, 0.8, 200)
	for _, j in jets do
		pcall(CombatFx.debris, j.top, 8, STONE, 7, 1.2)
	end
	local rise, most, since = d.rise or 22, d.high or 1.9, d.since or 0
	local ends, was = nil, 0
	run(key, f, function(t: number, dt: number): boolean?
		local me = going[key]
		if me and me.ending and not ends then
			ends = t
			sound("water.boom", at, 1.1, 0.7)
			sound("water.bubble", at, 1, 0.6)
			for _, j in jets do
				j.spray.Enabled = false
				fade(j.fall, 0.5)
			end
		elseif me and t - (me.heard or 0) > Show.QUIET then
			return true
		end
		local y = most * math.clamp((t + since) / rise, 0.08, 1)
		if ends then
			y = was * (1 - (t - ends) / 2.4)
			if y <= -0.3 then
				return true
			end
		else
			was = y
		end
		y += math.sin(t * 1.3) * 0.06
		sheet.CFrame = CFrame.new(at + V3(0, y - 0.2, 0))
		for _, l in lines do
			l.z = (l.z + l.v * dt * (if ends then 9 else 1)) % 1
			l.part.CFrame = CFrame.new(at + V3(l.x + math.sin(t + l.x) * 1.5, y + 0.05, (l.z - 0.5) * (D - 4)))
			l.part.Transparency = 0.45 + math.abs(l.z - 0.5) * 0.9
		end
		for _, b in floats do
			b.x = math.clamp(b.x + math.sin(t * 0.3 + b.a) * dt * 1.4, -W * 0.42, W * 0.42)
			b.model:PivotTo(CFrame.new(at + V3(b.x, math.max(1.3, y + 0.5) + math.sin(t * 1.7 + b.a) * 0.16 * math.min(1, y), b.z)) * CFrame.Angles(math.sin(t * 1.1 + b.a) * 0.1 * math.min(1, y), b.a + t * 0.05, 0.08))
		end
		return
	end, function()
		hush(roar, 0.8)
		hush(lap, 0.8)
	end)
end
-- a wave from one side to the other
function CUE.wave(d: any, H: any)
	local at = v3(d.at)
	local W, D = d.size[1], d.size[3]
	local way = d.way or 1
	local f = folder(H, "wave")
	local crest = {}
	for i = 1, 7 do
		local wide = W / 7 + 1.5
		local p = Instance.new("WedgePart")
		p.Name = "WaveFace"
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
		p.Size, p.Color, p.Material, p.Transparency = V3(wide, 4 + i % 2, 6), rgb(84, 156, 174), M.SmoothPlastic, 0.35
		p.Parent = f
		local top = part(f, "WaveFoam", V3(wide, 0.7, 1.6), CFrame.new(at), rgb(226, 244, 246), M.SmoothPlastic, 0.2)
		table.insert(crest, { face = p, foam = top, x = (i - 4) * W / 7, lag = math.sin(i * 1.7) * 2.4, h = 4 + i % 2 })
	end
	sound("water.boom", at, 1.2, 0.9)
	sound("water.splash", at, 1, 0.7)
	shake(at, 0.6, 180)
	-- (it swells against the wall first, then comes across: jump it, or be somewhere high)
	local wait, secs, spray = d.wait or 0.7, d.secs or 2.2, 0
	run("wave" .. tagOf(d), f, function(t: number, dt: number): boolean?
		local k = math.max(0, t - wait) / secs
		if k >= 1 then
			local foot = at - V3(0, 0, way * (D / 2 - 3))
			sound("water.burst", foot, 1, 0.9)
			pcall(CombatFx.dust, foot, 5, 20, rgb(214, 238, 240))
			return true
		end
		local swell = math.min(1, t / wait) * (if k > 0.86 then (1 - k) / 0.14 else 1)
		for _, c in crest do
			local z = at.Z + way * (D / 2 - 4 - (D - 8) * k) + c.lag
			local base = CFrame.new(at.X + c.x, at.Y - c.h * (1 - swell) + c.h / 2, z) * CFrame.Angles(0, if way > 0 then 0 else math.pi, 0)
			c.face.CFrame = base
			c.foam.CFrame = base * CFrame.new(0, c.h / 2, 2.6)
		end
		spray -= dt
		if spray <= 0 then
			spray = 0.12
			local c = crest[math.random(1, #crest)]
			pcall(CombatFx.dust, c.foam.CFrame.Position, 2.4, 5, rgb(214, 238, 240))
		end
		return
	end)
end
function CUE.over(d: any)
	for _, name in { "lift", "flood" } do
		local g = going[name .. tagOf(d)]
		if g then
			g.ending = true
		end
	end
end

function Show.play(d: any, H: any)
	local f = type(d) == "table" and d.at and CUE[d.what]
	if f then
		local ok, err = pcall(f, d, H or {})
		if not ok then
			warn("[DungeonShow] " .. tostring(err))
		end
	end
end
Show.CUE = CUE
-- (what client/DungeonRide draws with: the same clock, the same parts)
Show.tools = {
	going = going, v3 = v3, sound = sound, loop = loop, hush = hush, shake = shake, part = part, light = light,
	folder = folder, fade = fade, dress = dress, run = run, cameraAt = cameraAt,
}
return Show
