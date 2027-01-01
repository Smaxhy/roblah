--[[
	THE FLASH LAYER (client/CombatFx's v-flash half, and what rides on it in PlayerAnim,
	MonsterAnim and CombatWorld), on @lune/roblox instances with the services stubbed:
		lune run tests/flashfx_check
	  - every weapon proc (burst, chain, slash, mark, heal, shield, execute, echo) draws in every
	    element at every rank, by a point or from one point to another, mine or someone else's,
	    without an error or a warning; a payload it can't place draws nothing and says so
	  - the beats under a blow (core flash, shock ring, needles, glyph, crystals, motes, gather,
	    charge, ground decal, cinematic) run to their end and give back every part they took
	  - the budget: never more parts out than the cap, a phone or a low graphics level gets a lower
	    cap and fewer pieces, and the scorch marks stop at their own cap
	  - Reduced motion: no shake, no punch, no slow-mo, no screen flash, and a hit-stop no longer
	    than a blink; with it off, the slow-mo slows and lets go, and a cinematic flashes the screen
	  - after a fight (CombatFx.cleanup) nothing is left out, lit, slowed or tinted
	  - a monster struck flashes white and is knocked back; a Hunter's chain of four ends in its
	    finisher, a move's slot has its own cast, and a hit-stop holds the pose
	  - the numbers: a crit is big and gold, a blow wears the element that struck there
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
			-- (Roblox lets you write to what has been destroyed, all but its Parent: nothing happens)
			local ok, err = pcall(function()
				real[k] = unwrap(v)
			end)
			if not ok and (k == "Parent" or not string.find(tostring(err), "has been destroyed", 1, true)) then
				error(err, 2)
			end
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
		local list = queue
		queue = {}
		table.sort(list, function(a, b)
			return a.t < b.t
		end)
		for _, q in list do
			q.f(table.unpack(q.args, 1, q.args.n))
			n += 1
		end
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
local skew = 0 -- (time that has gone by: what is drawn at once is counted by the clock)
local warnings = {}
Loader.globals = {
	os = setmetatable({ clock = function()
		return os.clock() + skew
	end }, { __index = os }),
	warn = function(...)
		table.insert(warnings, table.concat({ ... }, " "))
	end,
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
			end, GetPlayerByUserId = function(_, id)
				return if id == 1 then player else nil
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
		elseif name == "CollectionService" then
			-- (nothing in these little scenes carries a tag)
			return { GetTagged = function()
				return {}
			end, GetInstanceAddedSignal = function()
				return signal
			end, GetInstanceRemovedSignal = function()
				return signal
			end, HasTag = function()
				return false
			end, AddTag = function() end, RemoveTag = function() end }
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
local C3 = roblox.Color3.fromRGB
local Motion = Loader.require(client.UI.Motion)
local PlayerAnim = Loader.require(client.PlayerAnim)
local MonsterAnim = Loader.require(client.MonsterAnim)
local CombatWorld = Loader.require(client.CombatWorld)
local WeaponFx = Loader.require(client.WeaponFx)
local R6Rig = Loader.require(shared.Hunter.R6Rig)
CombatWorld.init({ root = wrap(fxRoot) })
WeaponFx.parent = wrap(fxRoot)

local function settle()
	runJobs()
	flush()
	runJobs()
end
local function outNow(): number
	return CombatFx.counts().parts
end
local function lit(): number
	local n = 0
	for _, d in fxRoot:GetDescendants() do
		if d:IsA("PointLight") and d.Brightness > 0 then
			n += 1
		end
	end
	return n
end

-- what there is to see now: solids, planes, beams and lines that are lit, wherever they were taken from
-- (the pool, client/FxSprites, a part of its own), and what was thrown out by the emitters since
local thrown = 0
local function standing(): number
	local n = 0
	local function away(p: any): boolean
		return p ~= nil and p:IsA("BasePart") and p.CFrame.Position.Magnitude > 400 -- (put by, in the pool)
	end
	for _, d in fxRoot:GetDescendants() do
		if d:IsA("BasePart") then
			n += if d.Transparency < 0.95 and not away(d) then 1 else 0
		elseif d:IsA("Beam") or d:IsA("Trail") then
			n += if d.Enabled and not away(d.Parent) and not (d.Attachment0 and away(d.Attachment0.Parent)) then 1 else 0
		elseif d:IsA("Decal") or d:IsA("Texture") then
			n += if d.Transparency < 0.95 then 1 else 0
		elseif d:IsA("ImageLabel") then
			n += if d.ImageTransparency < 0.95 then 1 else 0
		end
	end
	return n + (emitted - thrown)
end
-- (a frame or two on: an emitter made this frame throws in the next one, client/FxWatch.emit)
local function soon(within: number?)
	for _ = 1, 3 do
		local list = queue
		queue = {}
		for _, q in list do
			if q.t <= (within or 0.07) then
				q.f(table.unpack(q.args, 1, q.args.n))
			else
				table.insert(queue, q)
			end
		end
	end
end
local function fresh()
	settle()
	for _ = 1, 4 do -- (the pictures' own clock: what they lent comes home)
		skew += 1
		Loader.require(client.FxSprites).step(1)
	end
	soon()
	thrown = emitted
end

-- ── the procs ──
local ELEMENTS = { "physical", "fire", "frost", "lightning", "wind", "earth", "water", "holy", "void", "venom", "life", "mana", "sound", "nonsense" }
local procFails = {}
local drawn, bare = 0, {}
local w0 = #warnings
for _, kind in CombatFx.PROC_KINDS do
	for _, el in ELEMENTS do
		for rank = 1, 6 do
			if rank % 2 == 1 then
				fresh()
			end
			for _, shape in { "at", "fromTo", "mine" } do
				local d: any = { fx = "proc", kind = kind, element = el, rank = rank }
				if shape == "at" then
					d.at = { 5, 4, -9 }
				elseif shape == "fromTo" then
					d.from, d.to = { 0, 3, 0 }, { 5, 4, -9 }
				else
					d.player, d.to = 1, { 5, 4, -9 }
				end
				local wb = #warnings
				local before = standing()
				local ok, res = pcall(CombatFx.proc, d)
				soon(0.11) -- (an echo's first ghost comes a tenth of a second behind the blow)
				if not ok or res ~= true or #warnings > wb then
					table.insert(procFails, string.format("%s/%s/%d/%s: %s", kind, el, rank, shape, tostring(if ok then warnings[#warnings] or res else res)))
				elseif standing() - before >= 3 then
					drawn += 1
				else
					table.insert(bare, string.format("%s/%s/%d/%s %d", kind, el, rank, shape, standing() - before))
				end
			end
		end
		settle()
	end
end
local combos = #CombatFx.PROC_KINDS * #ELEMENTS * 6 * 3
check(#procFails == 0, string.format("every proc kind draws in every element, at every rank, at a point, between two and on the wielder (%d)", combos), table.concat(procFails, "; ", 1, math.min(#procFails, 5)))
check(drawn == combos, string.format("and every one shows something within a tenth of a second, three things at least (%d of %d)", drawn, combos), table.concat(bare, "; ", 1, math.min(#bare, 12)))
check(#animErrors == 0, "every proc's animation runs to its end", table.concat(animErrors, "; ", 1, math.min(#animErrors, 5)))
check(CombatFx.proc(nil) == false and CombatFx.proc({ kind = "nope", at = { 0, 3, 0 } }) == false and CombatFx.proc({ kind = "burst" }) == false and #warnings == w0,
	"a proc with no kind it knows, or nowhere to be, draws nothing and says so (no warning)")
settle()
check(outNow() == 0, string.format("every proc's parts go back to the pool (%d out)", outNow()))

-- ── the beats under a blow ──
local beatErrors = {}
local function beat(name, fn)
	local ok, err = pcall(fn)
	if not ok then
		table.insert(beatErrors, name .. ": " .. tostring(err))
	end
end
local P0 = V(0, 3, -6)
for _, el in ELEMENTS do
	local pal = CombatFx.palette(el)
	beat("coreFlash " .. el, function()
		CombatFx.coreFlash(P0, pal.core, 1.4, 0.2)
	end)
	beat("shockRing " .. el, function()
		CombatFx.shockRing(P0, pal.core, 8, { normal = V(0, 0, 1) })
	end)
	beat("needles " .. el, function()
		CombatFx.needles(P0, pal.glow, 10, { dir = V(0, 1, 0), spread = 0.6 })
	end)
	beat("glyph " .. el, function()
		CombatFx.glyph(P0 - V(0, 2.8, 0), pal.core, 5, 0.6, { spin = 0.4 })
	end)
	beat("crystals " .. el, function()
		CombatFx.crystals(P0, pal.core, 8)
	end)
	beat("motes " .. el, function()
		CombatFx.motes(P0, pal.glow, 10)
	end)
	beat("gather " .. el, function()
		CombatFx.gather(P0, pal.glow, 10, 4, 0.5)
	end)
	beat("charge " .. el, function()
		CombatFx.charge(P0, pal.core, 0.5, 0.8)
	end)
	beat("elementBurst " .. el, function()
		CombatFx.elementBurst(P0, el, 1.2)
	end)
	beat("decal " .. el, function()
		CombatFx.decal(P0 - V(0, 2.8, 0), el, 4, 1.5)
	end)
	beat("impact " .. el, function()
		for w = 0, 3 do
			CombatFx.impact(P0, { element = el, weight = w, crit = w == 3 })
		end
	end)
	beat("hitSound " .. el, function()
		CombatFx.hitSound(P0, { element = el, weight = 3, crit = true, family = "sword" })
		CombatFx.hitSound(P0, { element = el, weight = 1, taken = true })
	end)
	settle()
end
beat("cinematic", function()
	CombatFx.cinematic(P0, C3(255, 120, 40), { mine = false, tier = 6 })
end)
beat("kill and dissolve", function()
	CombatFx.kill(P0, 6)
	CombatFx.dissolve(wrap(monster), C3(140, 210, 255), P0)
end)
settle()
check(#beatErrors == 0, "every beat under a blow builds in every element (flash, rings, needles, glyphs, crystals, motes, gather, charge, scorch, sound)", table.concat(beatErrors, "; ", 1, math.min(#beatErrors, 5)))
check(#animErrors == 0, "and runs to its end", table.concat(animErrors, "; ", 1, math.min(#animErrors, 5)))
check(outNow() == 0, string.format("and gives back every part it took (%d out)", outNow()))

-- ── the budget ──
local peak = 0
for _ = 1, 40 do
	for _, el in ELEMENTS do
		CombatFx.impact(V(math.random(-20, 20), 3, math.random(-30, 0)), { element = el, weight = 3, crit = true })
		CombatFx.proc({ kind = "execute", element = el, rank = 6, at = { 0, 3, -8 } })
		peak = math.max(peak, outNow())
	end
end
check(peak <= CombatFx.PART_CAP, string.format("however much lands at once, the parts out stay under the cap (%d at most, cap %d)", peak, CombatFx.PART_CAP))
settle()
local pcCap, pcLod = CombatFx.partCap(), CombatFx.lod(20)
CombatFx.forceDevice = 0.5
CombatFx.refresh()
local lowCap, lowLod = CombatFx.partCap(), CombatFx.lod(20)
local decals = 0
for i = 1, 20 do
	if CombatFx.decal(V(i, 0.1, -4), "fire", 3, 2) then
		decals += 1
	end
end
CombatFx.forceDevice = nil
CombatFx.refresh()
settle()
check(lowCap < pcCap and lowLod < pcLod, string.format("a low graphics level draws less: a cap of %d parts (not %d), %d pieces where a PC has %d", lowCap, pcCap, lowLod, pcLod))
check(decals <= 3, string.format("and only a few scorch marks at once (%d of 20)", decals))
local hiDecals = 0
for i = 1, 20 do
	if CombatFx.decal(V(i, 0.1, 4), "frost", 3, 2) then
		hiDecals += 1
	end
end
check(hiDecals <= CombatFx.DECAL_CAP, string.format("a PC's scorch marks stop at their cap too (%d of 20, cap %d)", hiDecals, CombatFx.DECAL_CAP))
settle()

-- ── Reduced motion, and the beats it stops ──
CombatFx.shake(0.5) -- (binds the camera's step)
settle()
local step, undo = bound.CombatFxCamera, bound.CombatFxCameraUndo
local function lastDelay(): number?
	local best = nil
	for _, q in queue do
		best = q.t
	end
	return best
end
Motion.level = "reduced"
CombatFx.refresh()
camera.CFrame = roblox.CFrame.new(1, 2, 3)
camera.FieldOfView = 70
CombatFx.shake(1)
CombatFx.punch(8)
if step then
	pcall(step, 0.016)
end
local stillR = camera.CFrame == roblox.CFrame.new(1, 2, 3) and camera.FieldOfView == 70
if undo then
	pcall(undo)
end
local slowR = CombatFx.slowmo(0.4, 0.2)
CombatFx.screenFlash(C3(255, 255, 255), 0.8)
CombatFx.cinematic(P0, C3(255, 200, 120), { mine = true, ult = true })
local fgR = playerGui:FindFirstChild("CombatFxFlash")
local ffR = fgR and fgR:FindFirstChildOfClass("Frame")
local flashR = ffR ~= nil and ffR.BackgroundTransparency < 1
local timeR = CombatFx.timeScale
table.clear(queue)
CombatFx.hitstop(0.2)
local holdR = lastDelay()
check(stillR and slowR == false and timeR == 1 and not flashR,
	"with Reduced motion: no shake, no punch, no slow-mo and no screen flash, even for an ultimate of your own",
	string.format("camera still %s, slow-mo %s, time %.2f, flash %s", tostring(stillR), tostring(slowR), timeR, tostring(flashR)))
check(holdR ~= nil and holdR <= 0.04 + 1e-6, string.format("and a hit-stop is a blink (%.3f s, not 0.2)", holdR or -1))
settle()
Motion.level = "full"
CombatFx.refresh()
table.clear(queue)
CombatFx.hitstop(0.2)
local holdF = lastDelay()
settle()
check(holdF ~= nil and math.abs(holdF - 0.2) < 1e-6, string.format("without it, the hit-stop holds as long as it's asked (%.3f s)", holdF or -1))
check(CombatFx.hitstopFor(0, false) < CombatFx.hitstopFor(2, false) and CombatFx.hitstopFor(2, false) < CombatFx.hitstopFor(2, true) and CombatFx.hitstopFor(3, true) <= 0.14,
	"a heavier blow holds longer, a crit longer still, and never long enough to drag")
local slowF = CombatFx.slowmo(0.4, 0.2)
local slowed = CombatFx.timeScale
settle()
check(slowF == true and slowed < 1 and CombatFx.timeScale == 1, string.format("the slow-mo beat slows everything (to %.2f) and lets it go", slowed))
CombatFx.cinematic(P0, C3(255, 200, 120), { mine = true, ult = true })
local flashGui = playerGui:FindFirstChild("CombatFxFlash")
local flashFrame = flashGui and flashGui:FindFirstChildOfClass("Frame")
local flashOn = flashFrame ~= nil and flashFrame.BackgroundTransparency < 1
local slowOn = CombatFx.timeScale < 1

-- ── after the fight ──
CombatFx.slowmo(0.5, 0.2)
CombatFx.light(V(0, 3, 0), C3(255, 255, 255), 5, 4, 12, 0.4)
CombatFx.proc({ kind = "burst", element = "fire", rank = 6, at = { 0, 3, -4 } })
CombatFx.cleanup()
table.clear(queue)
runJobs()
check(flashOn and slowOn, "an ultimate of your own flashes the screen and slows time")
check(CombatFx.timeScale == 1 and (flashFrame == nil or flashFrame.BackgroundTransparency == 1) and outNow() == 0 and lit() == 0,
	string.format("after a fight nothing's left: time runs, the screen's clear, no part out (%d), nothing lit (%d)", outNow(), lit()))
local grade = lighting:FindFirstChild("CombatFxImpact")
check(grade == nil or (grade.Brightness == 0 and grade.Contrast == 0 and grade.Saturation == 0), "and the picture's as it was")

-- ── a monster struck ──
local mrig = roblox.Instance.new("Model")
mrig.Name = "Golem"
local mroot = roblox.Instance.new("Part")
mroot.Name = "HumanoidRootPart"
mroot.Size = V(2, 2, 1)
mroot.CFrame = roblox.CFrame.new(0, 3, -10)
mroot.Parent = mrig
local torso = roblox.Instance.new("Part")
torso.Name = "Torso"
torso.Size = V(2, 2, 1)
torso.CFrame = roblox.CFrame.new(0, 3, -10)
torso.Parent = mrig
local j = roblox.Instance.new("Motor6D")
j.Name = "RootJoint"
j.Part0, j.Part1 = mroot, torso
j.Parent = mroot
mrig.PrimaryPart = mroot
mrig.Parent = workspace
local wm = wrap(mrig)
local untracked = MonsterAnim.struck(wm, V(0, 0, -1), 2)
-- (as client/MonsterAnim's watcher would, when the monster comes into the room)
local rigged = MonsterAnim.rig(wm)
MonsterAnim.tracked[wm] = rigged
local struck = rigged ~= nil and MonsterAnim.struck(wm, V(0, 0, -1), 3, C3(255, 255, 255))
local flash = mrig:FindFirstChild("FxHitFlash")
local r = MonsterAnim.tracked[wm]
check(untracked == false, "a blow on a monster nobody's animating is let be")
check(rigged ~= nil and struck and flash ~= nil and flash:IsA("Highlight") and r ~= nil and r.struckW == 3 and r.struckDir ~= nil,
	"a monster struck flashes white, and remembers how hard and which way (its flinch and knockback)")
runJobs()
check(mrig:FindFirstChild("FxHitFlash") == nil, "and the flash comes off again")

-- ── a Hunter's blows ──
local comboFails = {}
for style, chain in PlayerAnim.COMBOS do
	if #chain ~= 4 or not chain[4].fin then
		table.insert(comboFails, style .. ": not four blows ending in a finisher")
	end
	for i = 1, 4 do
		local c = PlayerAnim.comboStep(style, nil, i, false)
		if not PlayerAnim.SWINGS[c.style] then
			table.insert(comboFails, style .. " " .. i .. ": no swing " .. tostring(c.style))
		end
		if (i == 4) ~= (c.fin == true) then
			table.insert(comboFails, style .. " " .. i .. ": the finisher is the fourth")
		end
	end
	local h = PlayerAnim.comboStep(style, nil, 1, true)
	if not h.fin or h.power <= 1 then
		table.insert(comboFails, style .. ": a heavy blow isn't the finisher drawn out")
	end
	local five = PlayerAnim.comboStep(style, nil, 5, false)
	if five.style ~= PlayerAnim.comboStep(style, nil, 1, false).style then
		table.insert(comboFails, style .. ": the chain doesn't start again after four")
	end
end
for kind, chain in PlayerAnim.KIND_COMBO do
	if not chain[4].fin then
		table.insert(comboFails, kind .. ": no finisher")
	end
end
local distinct = {}
for _, c in PlayerAnim.COMBOS.slash do
	distinct[c[1] .. (if c.mirror then "~" else "")] = true
end
local nDistinct = 0
for _ in distinct do
	nDistinct += 1
end
check(#comboFails == 0 and nDistinct == 4, "every style's chain is four distinct blows, the fourth its finisher (a heavy blow too), and it starts again", table.concat(comboFails, "; "))
local castFails = {}
local seen = {}
for slot, style in PlayerAnim.CAST_SLOTS do
	if not PlayerAnim.SWINGS[style] then
		table.insert(castFails, slot .. ": no pose " .. style)
	end
	if seen[style] then
		table.insert(castFails, slot .. ": the same pose as " .. seen[style])
	end
	seen[style] = slot
	if PlayerAnim.slotOf({ slot = slot }) ~= slot then
		table.insert(castFails, slot .. ": not read from the message")
	end
end
check(#castFails == 0 and PlayerAnim.slotOf({}) == "R", "each move slot (Q, E, R, T, G) casts in its own pose; an unknown one is an R", table.concat(castFails, "; "))
-- (a real rig: the chain plays on it, a hit-stop holds it)
local hunter = R6Rig.build({}, { weapon = { base = "crystal_longsword", stars = 3, shiny = true } })
unwrap(hunter).Parent = workspace
local animFails = {}
local t = PlayerAnim.attach(hunter)
if not t then
	table.insert(animFails, "an R6 rig can't be attached")
else
	for i = 1, 4 do
		local ok, err = pcall(function()
			PlayerAnim.swing(hunter, { combo = i })
			for _ = 1, 8 do
				PlayerAnim.step(1 / 30)
			end
		end)
		if not ok then
			table.insert(animFails, "blow " .. i .. ": " .. tostring(err))
		end
	end
	for _, slot in { "Q", "E", "R", "T", "G" } do
		local ok, err = pcall(function()
			PlayerAnim.cast(hunter, slot, 0.3)
			for _ = 1, 6 do
				PlayerAnim.step(1 / 30)
			end
			PlayerAnim.cast(hunter, slot)
			for _ = 1, 20 do
				PlayerAnim.step(1 / 30)
			end
		end)
		if not ok then
			table.insert(animFails, "cast " .. slot .. ": " .. tostring(err))
		end
	end
	PlayerAnim.swing(hunter, { combo = 4 })
	PlayerAnim.step(1 / 30)
	local at0 = t.swing and t.swing.at
	PlayerAnim.hold(hunter, 0.1)
	PlayerAnim.step(1 / 30)
	PlayerAnim.step(1 / 30)
	local at1 = t.swing and t.swing.at
	if not (at0 and at1 and math.abs(at1 - at0 - 2 / 30) < 1e-6) then
		table.insert(animFails, "a hit-stop doesn't hold the blow")
	end
end
check(#animFails == 0, "on a Hunter: the chain of four and each slot's cast play, and a hit-stop holds the pose", table.concat(animFails, "; "))
-- (the weapon's side of the same chain, asked the way the game asks it: the move's own word of itself
-- and its force, client/HitFeel.strike. Each blow draws, the finisher and a heavy blow more)
local Feel, Swings = Loader.require(shared.Hunter.WeaponFeel), {}
PlayerAnim.useFeel(Feel)
local wasStrike = PlayerAnim.events.strike
local swingFails = {}
PlayerAnim.events.strike = function(model, info)
	settle()
	fresh()
	local before = standing()
	local ok, err = pcall(WeaponFx.swing, model, {
		sound = false, direction = V(0, 0, -1), power = 20, me = true, heavy = info.heavy, combo = info.step or (if info.heavy then nil else 1),
		info = info, force = Feel.force("sword", info.step, info.heavy), sweep = info.time,
	})
	soon()
	table.insert(Swings, standing() - before)
	if not ok then
		table.insert(swingFails, tostring(#Swings) .. ": " .. tostring(err))
	end
end
for _, o in { { combo = 1 }, { combo = 2 }, { combo = 3 }, { combo = 4 }, { heavy = true } } do
	PlayerAnim.swing(hunter, o)
	for _ = 1, 40 do
		PlayerAnim.step(1 / 30)
	end
end
PlayerAnim.events.strike = wasStrike
settle()
local small = math.max(Swings[1] or 0, Swings[2] or 0, Swings[3] or 0)
check(#swingFails == 0 and #Swings == 5 and math.min(Swings[1], Swings[2], Swings[3]) > 0 and Swings[4] > small and Swings[5] > small,
	string.format("the weapon's chain draws each blow, the finisher and a heavy blow the most (%s)", table.concat(Swings, ", ")), table.concat(swingFails, "; "))

-- ── the numbers ──
local function label(text: string): any
	for _, d in fxRoot:GetDescendants() do
		if d:IsA("TextLabel") and d.Text == text then
			return d
		end
	end
	return nil
end
CombatWorld.damage({ amount = 4321, at = { 0, 4, -6 }, crit = true })
local crit = label("4321!")
CombatWorld.damage({ amount = 77, at = { 0, 4, -6 } })
local plain = label("77")
CombatFx.noteHit(V(30, 4, -6), "fire")
CombatWorld.damage({ amount = 88, at = { 30, 4, -6 } })
local fiery = label("88")
local fireCore = CombatFx.palette("fire").core
check(crit ~= nil and plain ~= nil and crit.TextSize >= plain.TextSize * 1.8 and crit.TextColor3 ~= plain.TextColor3,
	string.format("a crit's number is big and gold (%s, not %s)", crit and tostring(crit.TextSize) or "?", plain and tostring(plain.TextSize) or "?"))
check(fiery ~= nil and fiery.TextColor3 == fireCore:Lerp(roblox.Color3.new(1, 1, 1), 0.3), "a blow's number wears the element that struck there")
for _ = 1, 90 do
	CombatWorld.step(1 / 30)
end
local _, numbers = CombatWorld.count()
check(numbers == 0, string.format("and the numbers go (%d left)", numbers))

if fails > 0 then
	process.exit(1)
end
print("\nThe flash layer draws every beat and proc, keeps to its budget, honors Reduced motion and leaves nothing behind.")
