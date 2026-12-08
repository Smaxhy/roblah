--[[
	A PICTURE OF THE COMBAT EFFECTS (the UI rig can't draw particles, beams or trails).
		lune run tools/vfx/fx_sheet.luau                  -> tools/vfx/shots/fx_dump.json
		python3 tools/vfx/render_fx.py                    -> tools/vfx/shots/fx_sheet.png
	Plays a handful of moments through the real client code (client/CombatFx, WeaponFx, SkillFx,
	CombatWorld) on @lune/roblox instances, runs their animations to a chosen instant, and dumps
	what is on screen then: every part (size, CFrame, colour, material, transparency), every beam
	(its curve, widths, colours, transparency) and every particle burst (where, which way, how
	many, and the emitter's curves). render_fx.py lays them out on a dark dungeon floor, as the
	camera would see them, the particles drawn with the generated textures (tools/vfx/out).
]]
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local Loader = require("../../tests/loader")

local REAL = setmetatable({}, { __mode = "k" })
local function unwrap(v)
	return REAL[v] or v
end
local signal = { Connect = function()
	return { Disconnect = function() end, Connected = true }
end }
local bursts = {}
local scene = 0
local now = 0 -- (the scenes' own clock)
local function seq(s)
	local out = {}
	for _, k in s.Keypoints do
		table.insert(out, { k.Time, k.Value })
	end
	return out
end
local function cseq(s)
	local out = {}
	for _, k in s.Keypoints do
		table.insert(out, { k.Time, k.Value.R, k.Value.G, k.Value.B })
	end
	return out
end
local function worldOf(pe)
	local p = pe.Parent
	if p and p:IsA("Attachment") then
		local part = p.Parent
		return part.CFrame * p.CFrame, part.Size
	elseif p and p:IsA("BasePart") then
		return p.CFrame, p.Size
	end
	return roblox.CFrame.new(), roblox.Vector3.one
end
local STUB = {
	Emit = function(pe, n)
		local cf, size = worldOf(pe)
		local okF, flip = pcall(function()
			return pe.FlipbookLayout.Name
		end)
		table.insert(bursts, {
			scene = scene, n = n or 1, cf = { cf:GetComponents() }, box = { size.X, size.Y, size.Z },
			tex = pe.Texture, color = cseq(pe.Color), size = seq(pe.Size), transp = seq(pe.Transparency),
			life = { pe.Lifetime.Min, pe.Lifetime.Max }, speed = { pe.Speed.Min, pe.Speed.Max },
			spread = { pe.SpreadAngle.X, pe.SpreadAngle.Y }, accel = { pe.Acceleration.X, pe.Acceleration.Y, pe.Acceleration.Z },
			drag = pe.Drag, dir = pe.EmissionDirection.Name, orient = pe.Orientation.Name, light = pe.LightEmission,
			bright = pe.Brightness, shape = pe.Shape.Name, inout = pe.ShapeInOut.Name, squash = seq(pe.Squash),
			flip = if okF then flip else "OneByOne", emitted = now,
		})
	end,
	GetPlayingAnimationTracks = function()
		return {}
	end,
}
local wrap
local function wrapOut(v)
	if typeof(v) == "Instance" then
		return wrap(v)
	elseif type(v) == "table" and getmetatable(v) == nil then
		local out = {}
		for k, x in v do
			out[k] = if typeof(x) == "Instance" then wrap(x) else x
		end
		return out
	end
	return v
end
function wrap(real)
	local proxy = {}
	REAL[proxy] = real
	return setmetatable(proxy, {
		__eq = function(a, b)
			return unwrap(a) == unwrap(b)
		end,
		__index = function(_, k)
			if k == "Position" and real:IsA("BasePart") then
				return real.CFrame.Position
			end
			local ok, v = pcall(function()
				return real[k]
			end)
			if not ok then
				if STUB[k] then
					return function(_, ...)
						return STUB[k](real, ...)
					end
				end
				error(v, 2)
			end
			if type(v) == "function" then
				return function(_, ...)
					local args = table.pack(...)
					for i = 1, args.n do
						args[i] = unwrap(args[i])
					end
					return wrapOut(v(real, table.unpack(args, 1, args.n)))
				end
			end
			return wrapOut(v)
		end,
		__newindex = function(_, k, v)
			if k == "Position" and real:IsA("BasePart") then
				real.CFrame = roblox.CFrame.new(unwrap(v)) * (real.CFrame - real.CFrame.Position)
				return
			end
			-- (offline, an attachment's Position and CFrame don't follow each other: keep them so)
			if real:IsA("Attachment") then
				if k == "Position" then
					real.CFrame = roblox.CFrame.new(unwrap(v)) * (real.CFrame - real.CFrame.Position)
				elseif k == "CFrame" then
					real.Position = unwrap(v).Position
				end
			end
			real[k] = unwrap(v)
		end,
	})
end
local ProxyInstance = { new = function(className, parent)
	local r = roblox.Instance.new(className)
	if parent then
		r.Parent = unwrap(parent)
	end
	return wrap(r)
end }

-- a clock the scenes move by hand: delayed tasks and tweens land when it passes them
local queue = {}
local tweens = {}
local workspace = roblox.Instance.new("Folder")
workspace.Name = "Workspace"
local camera = roblox.Instance.new("Camera")
camera.Parent = workspace
local lighting = roblox.Instance.new("Folder")
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
Loader.globals = {
	Instance = ProxyInstance, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = roblox.Vector3,
	CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	TweenInfo = { new = function(t, _s, _d, _r, _rev, delay)
		return { t = t or 1, delay = delay or 0 }
	end },
	task = {
		delay = function(t, f, ...)
			table.insert(queue, { at = now + (t or 0), f = f, args = table.pack(...) })
		end,
		spawn = function(f, ...)
			f(...)
		end,
		defer = function(f, ...)
			f(...)
		end,
		wait = function()
			return 0
		end,
	},
	game = { GetService = function(_, name)
		if name == "Workspace" then
			local w = wrap(workspace)
			return setmetatable({}, { __index = function(_, k)
				if k == "CurrentCamera" then
					return wrap(camera)
				end
				return w[k]
			end })
		elseif name == "Lighting" then
			return wrap(lighting)
		elseif name == "ReplicatedStorage" then
			return { WaitForChild = function()
				return shared
			end }
		elseif name == "RunService" then
			return { RenderStepped = signal, Heartbeat = signal, BindToRenderStep = function() end }
		elseif name == "Players" then
			return { LocalPlayer = nil, GetPlayers = function()
				return {}
			end }
		elseif name == "Debris" then
			return { AddItem = function() end }
		elseif name == "TweenService" then
			return { Create = function(_, inst, info, goals)
				local real = unwrap(inst)
				local from = {}
				for k in goals do
					from[k] = real[k]
				end
				local tw = { real = real, from = from, goals = goals, t0 = now + (info.delay or 0), d = math.max(1e-3, info.t or 1) }
				return { Play = function()
					table.insert(tweens, tw)
				end, Cancel = function() end, Completed = signal }
			end }
		end
		return {}
	end },
}
local client = Loader.preload(Loader.node("src/client", "Client", nil))
local CombatFx = Loader.require(client.CombatFx)
local WeaponFx = Loader.require(client.WeaponFx)
local SkillFx = Loader.require(client.SkillFx)
local CombatWorld = Loader.require(client.CombatWorld)
local R6Rig = Loader.require(shared.Hunter.R6Rig)
local Abilities = Loader.require(shared.Hunter.Abilities)
local VfxAssets = Loader.require(shared.Hunter.VfxAssets)
-- (drawn as they'll look once the textures are published)
local texmap = {}
do
	local names = {}
	for k in VfxAssets.textures do
		table.insert(names, k)
	end
	table.sort(names)
	for i, k in names do
		VfxAssets.textures[k] = 900000 + i
		texmap["rbxassetid://" .. (900000 + i)] = k
	end
end

local function lerpV(a, b, k)
	local ok, v = pcall(function()
		return a:Lerp(b, k)
	end)
	if ok then
		return v
	end
	if type(a) == "number" then
		return a + (b - a) * k
	end
	return if k >= 1 then b else a
end
-- move the clock to `t`: run what's due, step the animations, apply the tweens part-way
local function advance(t)
	while now < t do
		local dt = math.min(1 / 60, t - now)
		now += dt
		table.sort(queue, function(a, b)
			return a.at < b.at
		end)
		while #queue > 0 and queue[1].at <= now do
			local q = table.remove(queue, 1)
			pcall(q.f, table.unpack(q.args, 1, q.args.n))
		end
		CombatFx.stepJobs(dt)
		for _, tw in tweens do
			local k = math.clamp((now - tw.t0) / tw.d, 0, 1)
			if now >= tw.t0 then
				for key, goal in tw.goals do
					pcall(function()
						tw.real[key] = lerpV(tw.from[key], unwrap(goal), 1 - (1 - k) * (1 - k))
					end)
				end
			end
		end
	end
end

-- what's on screen now, in one scene's folders
local function dump(folders, tag)
	local parts, beams = {}, {}
	local function isFx(d)
		return d:IsA("BasePart") and d.Transparency < 0.99
	end
	for _, root in folders do
		for _, d in root:GetDescendants() do
			if isFx(d) then
				local shape = if d:IsA("Part") then d.Shape.Name else "Block"
				table.insert(parts, { cf = { d.CFrame:GetComponents() }, size = { d.Size.X, d.Size.Y, d.Size.Z }, color = { d.Color.R, d.Color.G, d.Color.B }, t = d.Transparency, mat = d.Material.Name, shape = shape, name = d.Name })
			elseif d:IsA("Beam") and d.Attachment0 and d.Attachment1 then
				local a0, a1 = d.Attachment0, d.Attachment1
				local p0 = a0.Parent.CFrame * a0.CFrame
				local p1 = a1.Parent.CFrame * a1.CFrame
				table.insert(beams, {
					p0 = { p0.Position.X, p0.Position.Y, p0.Position.Z }, x0 = { p0.XVector.X, p0.XVector.Y, p0.XVector.Z },
					p1 = { p1.Position.X, p1.Position.Y, p1.Position.Z }, x1 = { p1.XVector.X, p1.XVector.Y, p1.XVector.Z },
					c0 = d.CurveSize0, c1 = d.CurveSize1, w0 = d.Width0, w1 = d.Width1, color = cseq(d.Color), transp = seq(d.Transparency),
					light = d.LightEmission, bright = d.Brightness, tex = d.Texture,
				})
			end
		end
	end
	return { tag = tag, parts = parts, beams = beams, now = now }
end

local fxRoot = roblox.Instance.new("Folder")
fxRoot.Name = "Fx"
fxRoot.Parent = workspace
CombatFx.init({ root = wrap(fxRoot), me = 1 })
CombatWorld.init({ root = wrap(fxRoot) })
SkillFx.init({ root = wrap(fxRoot), me = 1, shake = function() end, sound = function()
	return true
end, characterOf = function()
	return nil
end })
WeaponFx.parent = wrap(fxRoot)

local V = roblox.Vector3.new
local C3 = roblox.Color3.fromRGB
local SCENES = {
	{ "A heavy blow in fire", 0.12, function()
		CombatFx.impact(V(0, 3, 0), { element = "fire", weight = 2, dir = V(0.3, 0.1, 1) })
	end },
	{ "A frost katana's slash", 0.075, function()
		local rig = R6Rig.build({}, { weapon = { base = "frostbite_saber", stars = 3 } })
		local real = unwrap(rig)
		real.Parent = workspace
		WeaponFx.swing(rig, { direction = V(0, 0, -1), power = 18, sound = false })
	end },
	{ "A parry", 0.06, function()
		CombatFx.parry(V(0, 3, 0), V(0, 0, 1), false)
	end },
	{ "A boss's mark filling (0.75 s of 1)", 0.75, function()
		CombatWorld.telegraph({ id = "s4", shape = "cone", at = { 0, 0, 6 }, dir = { 0, 0, -1 }, radius = 16, angle = 70, time = 1, source = "boss" })
		CombatWorld.telegraph({ id = "s4b", shape = "circle", at = { -8, 0, -4 }, radius = 5, time = 1, source = "trap" })
		for _ = 1, 45 do
			CombatWorld.step(1 / 60)
		end
	end },
	{ "Chain lightning", 0.1, function()
		SkillFx.play({ fx = "ability", ability = "chain_lightning", element = "lightning", player = 1, at = { -8, 3, 4 }, dir = { 1, 0, -0.4 }, floor = 0, targets = { { -1, 3, -2 }, { 5, 3, 1 }, { 9, 3, -4 } } })
	end },
	{ "A boss's hoard opened", 0.3, function()
		CombatFx.chest(V(0, 1, 0), true, true, false, false)
	end },
}
local out = { scenes = {}, bursts = bursts, texmap = texmap }
for i, s in SCENES do
	scene = i
	-- each scene starts from an empty world and a fresh clock
	for _, c in fxRoot:GetChildren() do
		if c.Name ~= "CombatFxPool" then
			c:Destroy()
		end
	end
	for _, c in workspace:GetChildren() do
		if c ~= fxRoot and c ~= camera then
			c:Destroy()
		end
	end
	-- (what the last scene left in the pools finishes and goes back first)
	advance(now + 3)
	table.clear(queue)
	table.clear(tweens)
	table.clear(CombatFx.jobs)
	CombatWorld.clear()
	now = 0
	local mark = #bursts
	local ok, err = pcall(s[3])
	if not ok then
		print("scene " .. s[1] .. ": " .. tostring(err))
	end
	local t = s[2]
	advance(t)
	-- (the Fx folder is in the workspace: listed once, not twice)
	local d = dump({ workspace }, s[1])
	d.t = t
	out.scenes[i] = d
	print(string.format("%-32s %3d parts %3d beams %3d bursts", s[1], #d.parts, #d.beams, #bursts - mark))
end
fs.writeDir("tools/vfx/shots")
fs.writeFile("tools/vfx/shots/fx_dump.json", serde.encode("json", out))
print("tools/vfx/shots/fx_dump.json")
local _ = Abilities
