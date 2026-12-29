--[[
	THE COMBAT EFFECTS' CORE (client/CombatFx.luau), on @lune/roblox instances (real classes,
	real property names: anything wrong errors here), with the services stubbed:
		lune run tests/combatfx_check
	  - every particle preset builds an emitter, with the built-in textures and with every
	    generated texture "published" (Hunter/VfxAssets ids filled in)
	  - every effect runs: blows of every weight and element, crits, guards, parries, staggers,
	    windups, dodges, potions, deaths, boss phases, rooms, doors, duels, statuses on a
	    character, the camera's shake, punch, impact frames, tints, the vignette and hit-stop
	  - every animation runs to its end without an error
	  - the pools hold: banks, lights, rigs and parts stay under their caps however much plays,
	    and everything borrowed goes back (nothing left lit, nothing left out)
	  - a crowd of effects draws less; the Lite setting draws less and lights nothing; "screen
	    shake and flashes" off leaves the camera and the screen alone
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Loader = require("./loader")

local REAL = setmetatable({}, { __mode = "k" })
local function unwrap(v)
	return REAL[v] or v
end
local emitted = 0
local adjusted = {}
local bound = {}
local signal = { Connect = function()
	return { Disconnect = function() end, Connected = true }
end }
local tracks = {}
local STUB = {
	Emit = function(_, n)
		emitted += n or 0
	end,
	GetPlayingAnimationTracks = function()
		return tracks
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
			if k == "WorldPosition" and real:IsA("Attachment") then
				local p = real.Parent
				return if p and p:IsA("BasePart") then (p.CFrame * real.CFrame).Position else real.Position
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
			if k == "WorldPosition" and real:IsA("Attachment") then
				local p = real.Parent
				real.Position = if p and p:IsA("BasePart") then p.CFrame:PointToObjectSpace(unwrap(v)) else unwrap(v)
				return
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

local queue = {}
local function flush()
	local n = 0
	while #queue > 0 and n < 50000 do
		table.sort(queue, function(a, b)
			return a.t < b.t
		end)
		local q = table.remove(queue, 1)
		q.f(table.unpack(q.args, 1, q.args.n))
		n += 1
	end
end
local workspace = roblox.Instance.new("Folder")
workspace.Name = "Workspace"
local camera = roblox.Instance.new("Camera")
camera.Parent = workspace
local lighting = roblox.Instance.new("Folder")
lighting.Name = "Lighting"
local playerGui = roblox.Instance.new("Folder")
playerGui.Name = "PlayerGui"
local character = roblox.Instance.new("Model")
for _, name in { "Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg", "HumanoidRootPart" } do
	local p = roblox.Instance.new("Part")
	p.Name = name
	p.Size = roblox.Vector3.new(1, 2, 1)
	p.CFrame = roblox.CFrame.new(0, 3, 0)
	p.Parent = character
end
character.PrimaryPart = character:FindFirstChild("HumanoidRootPart")
local hum = roblox.Instance.new("Humanoid")
hum.Parent = character
local animator = roblox.Instance.new("Animator")
animator.Parent = hum
character.Parent = workspace
local track = { Speed = 1, AdjustSpeed = function(self, s)
	table.insert(adjusted, s)
	self.Speed = s
end }
table.insert(tracks, track)
local player = {
	Character = wrap(character),
	FindFirstChildOfClass = function(_, cls)
		return if cls == "PlayerGui" then wrap(playerGui) else nil
	end,
}
local monster = roblox.Instance.new("Model")
for i = 1, 6 do
	local p = roblox.Instance.new("Part")
	p.Size = roblox.Vector3.new(2, 2 + i * 0.3, 2)
	p.CFrame = roblox.CFrame.new(5, 3 + i, -10)
	p.Parent = monster
end
monster.PrimaryPart = monster:GetChildren()[1]
monster.Parent = workspace

local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local touch = false
Loader.globals = {
	Instance = ProxyInstance, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = roblox.Vector3,
	CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	TweenInfo = { new = function(...)
		return { ... }
	end },
	task = {
		delay = function(t, f, ...)
			table.insert(queue, { t = t or 0, f = f, args = table.pack(...) })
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
		elseif name == "Players" then
			return { LocalPlayer = player, GetPlayers = function()
				return { player }
			end }
		elseif name == "ReplicatedStorage" then
			return { WaitForChild = function()
				return shared
			end }
		elseif name == "RunService" then
			return { RenderStepped = signal, Heartbeat = signal, BindToRenderStep = function(_, nm, _prio, fn)
				bound[nm] = fn
			end }
		elseif name == "UserInputService" then
			return setmetatable({}, { __index = function(_, k)
				if k == "TouchEnabled" then
					return touch
				elseif k == "KeyboardEnabled" then
					return not touch
				end
				return nil
			end })
		elseif name == "Debris" then
			return { AddItem = function(_, inst)
				unwrap(inst):SetAttribute("TestDebris", true)
			end }
		elseif name == "TweenService" then
			return { Create = function(_, inst, _i, goals)
				local real = unwrap(inst)
				for k, v in goals do
					real[k] = unwrap(v)
				end
				return { Play = function() end, Cancel = function() end, Completed = signal }
			end }
		end
		return {}
	end },
}
local client = Loader.preload(Loader.node("src/client", "Client", nil))
local CombatFx = Loader.require(client.CombatFx)
local Sprites = Loader.require(client.FxSprites)
local Kit = Loader.require(client.UI.Kit)
local Fx3D = Loader.require(client.UI.Fx3D)
local fxRoot = roblox.Instance.new("Folder")
fxRoot.Name = "Fx"
fxRoot.Parent = workspace
CombatFx.init({ root = wrap(fxRoot), me = 1 })

local fails = 0
local function check(ok, msg, detail)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if ok or detail == nil then "" else ": " .. tostring(detail)))
	if not ok then
		fails += 1
	end
end
-- run every queued animation to its end, without the safety net (an error shows here)
local animErrors = {}
local runRound
local function runJobs()
	pcall(Sprites.step, 60) -- (the pictures' own clock)
	-- (an effect can start another one later on, and that one's animations: round again until
	-- nothing's left, as the Heartbeat would)
	for _ = 1, 10 do
		runRound()
		if #CombatFx.jobs == 0 then
			break
		end
	end
end
runRound = function()
	for _ = 1, 4 do
		local list = table.clone(CombatFx.jobs)
		table.clear(CombatFx.jobs)
		for _, j in list do
			for _, k in { 0, 0.3, 0.7, 1 } do
				local ok, err = pcall(j.f, k, 0.016)
				if not ok then
					table.insert(animErrors, tostring(err))
					break
				end
			end
			if j.done then
				local ok, err = pcall(j.done)
				if not ok then
					table.insert(animErrors, tostring(err))
				end
			end
		end
	end
	flush()
end
local V = roblox.Vector3.new

-- ── the presets ──
local presetErrors = {}
local VfxAssets = Loader.require(shared.Hunter.VfxAssets)
local function buildAll(tag)
	for name, make in CombatFx.PRESET do
		local holder = roblox.Instance.new("Part")
		local ok, err = pcall(function()
			CombatFx.makeEmitter(wrap(holder), make(roblox.Color3.new(1, 0.5, 0.2), 1.3))
		end)
		if not ok then
			table.insert(presetErrors, tag .. " " .. name .. ": " .. tostring(err))
		end
	end
end
buildAll("built-in")
local n = 0
for _ in CombatFx.PRESET do
	n += 1
end
-- every texture "published": the generated ones and their flipbooks
for k in VfxAssets.textures do
	VfxAssets.textures[k] = 1000 + #k
end
buildAll("generated")
for k in VfxAssets.textures do
	VfxAssets.textures[k] = 0
end
check(#presetErrors == 0, string.format("all %d particle presets build, with Roblox's textures and with the generated ones", n), table.concat(presetErrors, "; "))
local missing = {}
for name in VfxAssets.textures do
	if not CombatFx.TEX[name] then
		table.insert(missing, name)
	end
end
for name in CombatFx.TEX do
	if VfxAssets.textures[name] == nil then
		table.insert(missing, name .. " (not in VfxAssets)")
	end
end
check(#missing == 0, "every texture in Hunter/VfxAssets has its built-in stand-in or drawing here, and the other way round", table.concat(missing, ", "))
local okTex, generated = CombatFx.tex("ring"), select(2, CombatFx.tex("ring"))
check(okTex == "rbxasset://textures/particles/explosion01_shockwave_main.dds" and generated == false, "an unpublished texture falls back to Roblox's own")

-- ── every effect ──
local ELEMENTS = { "physical", "none", "fire", "frost", "lightning", "wind", "earth", "water", "holy", "void", "venom", "life", "mana", "sound", "shadow", "poison" }
local effectErrors = {}
local function try(name, fn)
	local ok, err = pcall(fn)
	if not ok then
		table.insert(effectErrors, name .. ": " .. tostring(err))
	end
end
local before = emitted
for _, el in ELEMENTS do
	for w = 0, 3 do
		try("impact " .. el .. " " .. w, function()
			CombatFx.impact(V(math.random(-5, 5), 3, -10), { element = el, weight = w, crit = w == 2, dir = V(0, 0, -1), me = w == 3 })
		end)
	end
	try("flourish " .. el, function()
		CombatFx.flourish(V(0, 3, -8), el, 1.2)
	end)
end
local wrapped = wrap(character)
local wmonster = wrap(monster)
local C3 = roblox.Color3.fromRGB
try("slashArc", function()
	CombatFx.slashArc(roblox.CFrame.new(0, 3, 0), { radius = 4, span = 160, width = 1.4, color = C3(255, 140, 60) })
end)
try("streak", function()
	CombatFx.streak(V(0, 3, 0), V(0, 3, -12), C3(140, 200, 255), 0.5, 0.3)
end)
try("bolt", function()
	CombatFx.bolt(V(0, 20, 0), V(0, 3, -10), { color = C3(140, 180, 255) })
end)
try("sparks", function()
	CombatFx.sparks(V(0, 3, -4), C3(255, 220, 150), 10, V(1, 0, 0))
end)
try("groundRing", function()
	CombatFx.groundRing(V(0, 0, 0), C3(255, 200, 120), 8, { dust = true })
end)
try("debris", function()
	CombatFx.debris(V(0, 0, -6), 6, nil, 4)
end)
try("shards", function()
	CombatFx.shards(V(0, 3, -6), 6)
end)
try("sphere", function()
	CombatFx.sphere(V(0, 3, 0), C3(255, 255, 255), 1, 4, 0.4)
end)
try("windup", function()
	CombatFx.windup(V(0, 3, 0), C3(255, 160, 60), 0.45, 0)
end)
try("afterimage", function()
	CombatFx.afterimage(wrapped, C3(170, 210, 255), 0.4)
end)
try("dash", function()
	CombatFx.dash(V(0, 3, 0), V(10, 3, 0), C3(170, 210, 255), wrapped)
end)
try("guard", function()
	CombatFx.guard(V(0, 3, 0), V(0, 0, -1))
end)
try("parry", function()
	CombatFx.parry(V(0, 3, 0), V(0, 0, -1), true)
end)
try("stagger", function()
	CombatFx.stagger(V(5, 3, -10), wmonster, 1)
end)
try("potion", function()
	CombatFx.potion(V(0, 3, 0), wrapped)
end)
try("dissolve", function()
	CombatFx.dissolve(wmonster, C3(255, 120, 60))
end)
try("kill", function()
	CombatFx.kill(V(5, 3, -10), 4)
end)
try("bossPhase", function()
	CombatFx.bossPhase(V(0, 8, -20), nil, 0)
end)
try("roomClear", function()
	CombatFx.roomClear(V(0, 3, 0))
end)
try("door", function()
	CombatFx.door(V(0, 4, -30))
end)
try("allyDown", function()
	CombatFx.allyDown(V(3, 3, 3))
end)
try("playerHit", function()
	CombatFx.playerHit(V(0, 3, 0), 5, true)
end)
try("light", function()
	CombatFx.light(V(0, 3, 0), C3(255, 255, 255), 5, 4, 12, 0.4)
end)
for _, kind in { "burn", "poison", "bleed", "chill", "root", "blind", "stun", "weaken" } do
	try("statusHit " .. kind, function()
		CombatFx.statusHit(V(0, 3, 0), kind)
	end)
end
monster:SetAttribute("Elite", "volatile")
monster:SetAttribute("Boss", true)
try("elites, traps, chests, boss moves, seals", function()
	for _, affix in { "armored", "swift", "vampiric", "volatile" } do
		CombatFx.elite(V(5, 3, -10), affix)
		CombatFx.combat({ fx = "elite", affix = affix, name = "Elite", at = { 5, 3, -10 } })
	end
	CombatFx.trapSpikes(V(0, 0, -6), 5, true)
	CombatFx.volatileBurst(V(0, 0, -6), 10)
	CombatFx.slam(V(0, 0, -6), 12, nil, true)
	CombatFx.combat({ fx = "chest", player = 1, big = true, at = { 0, 1, -4 }, pay = 3, weapon = true, potion = true })
	CombatFx.combat({ fx = "chest", player = 2, at = { 0, 1, -4 }, pay = 1 })
	CombatFx.combat({ fx = "bossSummon", n = 3, at = { 0, 8, -20 } })
	CombatFx.bossOpen(V(5, 3, -10), 2, wmonster)
	CombatFx.combat({ fx = "bossOpen", at = { 0, 8, -20 }, time = 2 })
	CombatFx.combat({ fx = "sealed", at = { 0, 3, 0 } })
	CombatFx.combat({ fx = "status", player = 1, kind = "burn", at = { 0, 3, 0 } })
	CombatFx.combat({ fx = "allyDown", at = { 2, 3, 2 }, name = "Han" })
	CombatFx.combat({ fx = "duelCount", n = 2 })
	CombatFx.combat({ fx = "duelGo" })
	CombatFx.combat({ fx = "duelEnd", winner = 1 })
	assert(CombatFx.combat({ fx = "parry" }) == false, "a message it doesn't draw is left to its caller")
end)
-- the elite's aura, built on the model (through the watcher's own builder)
try("elite aura", function()
	for _, affix in { "armored", "swift", "vampiric", "volatile" } do
		monster:SetAttribute("Elite", affix)
		local okE, err = pcall(function()
			-- (the watcher runs on Heartbeat; here its rig is built directly)
			local rigFn = CombatFx._eliteRig
			if rigFn then
				local r = rigFn(wmonster, affix)
				assert(r and #r.made > 0, "no aura for " .. affix)
				if r.step then
					r.step(1.3)
				end
				for _, inst in r.made do
					unwrap(inst):Destroy()
				end
			end
		end)
		if not okE then
			error(err)
		end
	end
end)
-- statuses worn: every kind builds on a character and comes off again
try("statuses worn", function()
	local rigFn = CombatFx._statusRig
	for _, kind in { "burn", "poison", "bleed", "chill", "root", "blind", "stun", "weaken" } do
		local r = rigFn(wrapped, kind)
		assert(r and #r.made > 0, "nothing worn for " .. kind)
		if r.spin then
			r.spin(2.1)
		end
		CombatFx._dropRig(r)
	end
end)
try("duel", function()
	CombatFx.duelCount(3)
	CombatFx.duelCount(1)
	CombatFx.duelGo()
	CombatFx.duelEnd(true)
	CombatFx.duelEnd(false)
end)
try("camera", function()
	CombatFx.shake(0.8)
	CombatFx.shakeAt(V(0, 3, 0), 1, 50)
	CombatFx.punch(6)
	CombatFx.impactFrame("black")
	CombatFx.impactFrame("white")
	CombatFx.tint(C3(255, 60, 60), 0.5)
	CombatFx.vignette(C3(255, 40, 40), 0.5)
	CombatFx.hitstop(0.08, wmonster)
end)
-- a boss's own attack (client/BossRuleFx): each on every shape of mark; the tell, the guard, the last tenth
local OwnFx = Loader.require(client.BossRuleFx)
local thin, ownN, fewest = {}, 0, math.huge
local function drawn_(): number -- (all that is out: particles, pictures, the shipped pieces, borrowed parts)
	local q, c = Sprites.counts(), CombatFx.counts()
	return emitted + q.sprites + q.planes + (q.shippedEmitters or 0) + (q.shippedBeams or 0) + c.parts + c.rigsBusy
end
-- (what the effects before this one still had out comes in first)
OwnFx.draw(CombatFx, { shape = "circle", radius = 12, at = { 0, 0, -8 }, motion = "chains", time = 1 })
runJobs()
runJobs()
for id in OwnFx.LOOK do
	ownN += 1
	for _, shape in {
		{ shape = "circle", radius = 12 }, { shape = "ring", radius = 40, inner = 14 },
		{ shape = "line", length = 60, width = 10, dir = { 0, 0, 1 } }, { shape = "line", length = 190, width = 14, dir = { 1, 0, 0 } },
		{ shape = "cone", radius = 50, angle = 80, dir = { 0, 0, -1 } },
	} do
		local d = table.clone(shape) :: any
		d.at, d.motion, d.time = { 0, 0, -8 }, id, 1
		runJobs()
		local was, q = drawn_(), 0
		try("own attack " .. id .. " " .. shape.shape, function()
			OwnFx.draw(CombatFx, d)
		end)
		q = drawn_() - was
		fewest = math.min(fewest, q)
		if q < 6 then
			table.insert(thin, id .. " " .. shape.shape .. " " .. q)
		end
		try("own attack told and landed " .. id, function()
			OwnFx.tell(CombatFx, d)
			OwnFx.land(CombatFx, d, function() end)
		end)
	end
	try("last tenth " .. id, function()
		OwnFx.last(CombatFx, { at = { 0, 0, -8 }, id = id, time = 1.4, size = 2 }, function() end)
		OwnFx.knows(CombatFx, { at = { 0, 0, -8 }, size = 2 }, function() end)
	end)
end
check(ownN >= 40 and #thin == 0, string.format("each of %d bosses' own attacks shows on every shape of mark (%d pieces at the least)", ownN, fewest), table.concat(thin, ", "))
runJobs()
check(#effectErrors == 0, "every effect runs on real instance types (blows of every element and weight, guards, parries, deaths, rooms, duels...)", table.concat(effectErrors, "; ", 1, math.min(#effectErrors, 6)))
check(#animErrors == 0, "every effect's animation runs to its end", table.concat(animErrors, "; ", 1, math.min(#animErrors, 6)))
check(emitted - before > 500, string.format("they emit particles (%d)", emitted - before))
-- the camera: bound after Roblox's own, and its shake comes off again
local step, undo = bound.CombatFxCamera, bound.CombatFxCameraUndo
check(step ~= nil and undo ~= nil, "the camera's shake is bound around Roblox's camera step")
if step and undo then
	camera.CFrame = roblox.CFrame.new(1, 2, 3)
	camera.FieldOfView = 70
	local okS = pcall(step, 0.016)
	local moved = camera.CFrame ~= roblox.CFrame.new(1, 2, 3) or camera.FieldOfView ~= 70
	pcall(undo)
	local back = (camera.CFrame.Position - roblox.Vector3.new(1, 2, 3)).Magnitude < 1e-3 and math.abs(camera.FieldOfView - 70) < 1e-3
	check(okS and moved and back, "the shake and the punch move the camera, and come off before the next frame (no drift)")
end
check(#adjusted >= 2 and adjusted[1] == 0 and track.Speed == 1, "hit-stop holds the character's animation and lets it go at its own speed")
local grade = lighting:FindFirstChild("CombatFxImpact")
check(grade ~= nil and grade.Brightness == 0 and grade.Contrast == 0, "an impact frame is a frame or two, then the picture is back")

-- ── the pools ──
for _ = 1, 30 do
	for _, el in ELEMENTS do
		CombatFx.impact(V(math.random(-40, 40), 3, math.random(-40, 40)), { color = C3(math.random(0, 255), math.random(0, 255), math.random(0, 255)), element = el, weight = math.random(0, 3) })
		CombatFx.slashArc(roblox.CFrame.new(math.random(-9, 9), 3, 0), {})
		CombatFx.bolt(V(0, 10, 0), V(math.random(-9, 9), 3, -4), {})
		CombatFx.debris(V(0, 0, 0), 6)
	end
end
local c = CombatFx.counts()
check(c.banks <= 64 and c.lights <= CombatFx.LIGHT_CAP and c.parts <= CombatFx.partCap() and (c.spots or 0) <= CombatFx.SPOT_CAP, string.format("however much plays, the pools hold (%d emitter banks, %d lights, %d spot lights, %d parts out of %d, tier %s)", c.banks, c.lights, c.spots or 0, c.parts, CombatFx.partCap(), tostring(c.tier)))
runJobs()
c = CombatFx.counts()
check(c.parts == 0 and c.rigsBusy == 0, string.format("everything borrowed goes back (%d parts out, %d rigs busy)", c.parts, c.rigsBusy))
local loose = 0
for _, d in fxRoot:GetDescendants() do
	if d:IsA("BasePart") and (not d.Anchored or d.CanCollide or d.CanQuery or d.CanTouch) then
		loose += 1
	end
	if d:IsA("PointLight") and d.Brightness > 0 then
		loose += 1
	end
end
check(loose == 0, "nothing left lit, colliding or loose in the effect folder", loose)

-- ── budgets and settings ──
local function measure(fn)
	-- (what is drawn: particles, the pieces and the pictures client/BlowFx draws a blow with)
	runJobs() -- (what the blows before it still had to throw is theirs)
	local b, p, was = emitted, Sprites.counts(), CombatFx.counts().parts
	fn()
	local q, now = Sprites.counts(), CombatFx.counts().parts
	runJobs() -- (what it throws a moment later counts too)
	return emitted - b + (q.sprites - p.sprites) + (q.planes - p.planes) + ((q.shippedEmitters or 0) - (p.shippedEmitters or 0)) + ((q.shippedBeams or 0) - (p.shippedBeams or 0)) + (now - was)
end
local calm = measure(function()
	CombatFx.impact(V(0, 3, -6), { weight = 2, element = "fire" })
end)
local crowd = measure(function()
	for _ = 1, 60 do
		CombatFx.impact(V(0, 3, -6), { weight = 2, element = "fire" })
	end
end) / 60
check(crowd < calm * 0.8, string.format("a crowd of effects draws less (%.1f pieces a blow, not %d)", crowd, calm))
-- (let the count settle)
for _ = 1, 20 do
	CombatFx.share(nil)
end
Fx3D.setQuality("lite")
CombatFx.refresh()
for _ = 1, 40 do
	CombatFx.share(nil)
end
local liteN = measure(function()
	CombatFx.impact(V(0, 3, -6), { weight = 2, element = "fire" })
end)
CombatFx.light(V(0, 3, 0), C3(255, 255, 255), 5, 4, 12, 0.4)
local lit = 0
for _, d in fxRoot:GetDescendants() do
	if d:IsA("PointLight") and d.Brightness > 0 then
		lit += 1
	end
end
check(Fx3D.quality == "lite" and liteN < calm and lit == 0, string.format("the Lite setting draws fewer particles (%d, not %d) and lights nothing", liteN, calm))
Fx3D.setQuality("full")
Kit.effects = false
CombatFx.refresh()
camera.CFrame = roblox.CFrame.new(1, 2, 3)
camera.FieldOfView = 70
CombatFx.shake(1)
CombatFx.punch(8)
if step then
	pcall(undo)
	pcall(step, 0.016)
end
local still = camera.CFrame == roblox.CFrame.new(1, 2, 3) and camera.FieldOfView == 70
Kit.effects = true
check(still, "with screen shake and flashes off, the camera stays still")

if fails > 0 then
	process.exit(1)
end
print("\nThe combat effects' core builds, plays, pools and cleans up on real Roblox instance types.")
