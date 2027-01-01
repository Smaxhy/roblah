--[[
	WHAT THE FIGHT WITH THE SYSTEM LOOKS LIKE (client/Beneath/FightFx, FightLooks, FightCues, FightShapes), without a screen:
	the client's own code on a clock of ours, told everything the server can say.
	  1. every attack has a look or a cue of its own, every cue the server sends is known, every sound exists
	  2. each of them, landed and called off, at 20, 60 and 144 pictures a second: no error, and nothing is left after it
	  3. all of it at once, on a slow, a middling and a fast computer: never more than Config.DRAW allows
	  4. stopped in the middle of everything: nothing is left
		lune run tests/beneath_fx_check
]]
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local Loader = require("./loader")
local I, V3, CF = roblox.Instance, roblox.Vector3, roblox.CFrame
local bad, good = 0, 0
local function check(name: string, ok: any, note: any?)
	if ok then
		good += 1
		print("  ok    " .. name .. (if note ~= nil then "  (" .. tostring(note) .. ")" else ""))
	else
		bad += 1
		print("  FAIL  " .. name .. (if note ~= nil then "  (" .. tostring(note) .. ")" else ""))
	end
end
local clock = 1000
local warned: { [string]: boolean } = {}
local warnings = 0
local function warn_(...)
	local s = table.concat({ ... }, " ")
	warnings += 1
	if not warned[s] then
		warned[s] = true
		print("        warned: " .. s)
	end
end
pcall(function()
	roblox.implementMethod("Model", "GetPivot", function(m)
		return m.PrimaryPart.CFrame
	end)
end)
pcall(function()
	roblox.implementProperty("Attachment", "WorldPosition", function(a)
		return a.Parent.CFrame.Position + a.Position
	end)
end)
local function posOf(p: any): any
	return p.CFrame.Position
end
local World, Lighting = I.new("Model"), I.new("Folder")
World.Name = "Workspace"
local function tagged(tag: string): { any }
	local out = {}
	for _, d in World:GetDescendants() do
		if d:HasTag(tag) then
			table.insert(out, d)
		end
	end
	return out
end
roblox.implementMethod("Model", "GetServerTimeNow", function()
	return clock
end)
local Workspace = World
Loader.globals = {
	Instance = I, Vector3 = V3, Vector2 = roblox.Vector2, CFrame = CF, Color3 = roblox.Color3, Enum = roblox.Enum, UDim2 = roblox.UDim2, warn = warn_, workspace = Workspace,
	ColorSequence = roblox.ColorSequence, NumberSequence = roblox.NumberSequence, Random = Random or nil,
	task = { spawn = function(f, ...)
		f(...)
	end, wait = function()
		return 0
	end, delay = function() end, defer = function(f, ...)
		f(...)
	end },
}
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local quiet = { Connect = function()
	return { Disconnect = function() end }
end }
local services: any = {
	ReplicatedStorage = { WaitForChild = function()
		return shared
	end, FindFirstChild = function()
		return shared
	end },
	CollectionService = { GetTagged = function(_, tag)
		return tagged(tag)
	end, GetInstanceAddedSignal = function()
		return quiet
	end },
	Lighting = Lighting, Workspace = Workspace, RunService = { RenderStepped = quiet },
}
Loader.globals.game = { GetService = function(_, name)
	return services[name] or World
end }
if not Random then
	-- (lune has no Random: ours, the same every time)
	local seed = 7
	Loader.globals.Random = { new = function()
		return { NextNumber = function(_, a, b)
			seed = (seed * 16807) % 2147483647
			local k = seed / 2147483647
			return if a then a + (b - a) * k else k
		end }
	end }
end
local client = Loader.preload(Loader.node("src/client", "Client", nil))
-- what stands round it: a stand-in that counts (its own files have their own checks)
local heard: { [string]: number } = {}
local marks = 0
local stands: any = {
	CombatFx = { quality = function()
		return { reduced = false }
	end },
	WorldSfx = { play = function(name)
		heard[name] = (heard[name] or 0) + 1
	end },
	CombatWorld = { telegraph = function(d)
		assert(d.calm and d.at and d.shape, "a mark without its place")
		marks += 1
	end, telegraphEnd = function()
		marks -= 1
	end },
	FloorMarks = { new = function()
		marks += 1
		return { grow = function() end, land = function() end, fade = function() end, destroy = function()
			marks -= 1
		end }
	end },
	Notices = { fight = function() end },
	Graphics = { applied = "high" },
	SteppeWorld = {},
}
for _, name in { "slashArc", "shakeAt", "dust", "light" } do
	stands.CombatFx[name] = function() end
end
for name, v in stands do
	local node = client:FindFirstChild(name)
	Loader.overrides[rawget(node, "_source")] = v
end
local Fx = Loader.require(client.Beneath.FightFx)
local Shapes = Loader.require(client.Beneath.FightShapes)
local Attacks = Loader.require(shared.Beneath.Attacks)
local Lay = Loader.require(shared.Beneath.Lay)
Fx.byHand = true

-- ── the plate, the five, and somebody's stones ──
local C = V3.new(300, 40, -900)
for _, t in Lay.TILES do
	local m = I.new("Model")
	m.Name = "Slab" .. t.i
	local p = I.new("Part")
	p.Size = V3.new(40, 6, 23)
	p.CFrame = CF.new(C + V3.new(t.x, -3, t.z))
	p.Parent = m
	m.PrimaryPart = p
	m:SetAttribute("I", t.i)
	m:SetAttribute("S", "on")
	m:SetAttribute("Y", 0)
	m:AddTag("BeneathSlab")
	m.Parent = World
end
local function body(who: string, x: number, z: number): any
	local m = I.new("Model")
	m.Name = who
	local p = I.new("Part")
	p.Name = "HumanoidRootPart"
	p.CFrame = CF.new(C + V3.new(x, (Lay.TALL[who] or 6) / 2, z))
	p.Parent = m
	m.PrimaryPart = p
	m:SetAttribute("SysWho", who)
	m:SetAttribute("SysAt", posOf(p))
	m:SetAttribute("SysFace", V3.new(0, 0, 1))
	m:SetAttribute("SysSnap", 1)
	m:AddTag("SysBody")
	m.Parent = World
	return m
end
local bodies: any = {}
for k, who in { "system", "sentinel", "judicator", "hollow", "architect", "copy" } do
	bodies[who] = body(who, (k - 3) * 20, -40)
end
local function stone(look: string, x: number, z: number, to: any?): any
	local m = I.new("Model")
	m.Name = "Stone"
	for k = 1, 3 do
		local p = I.new("Part")
		p.Size = V3.new(6, 16, 6)
		p.CFrame = CF.new(C + V3.new(x, 8, z))
		p.Parent = m
		if k == 1 then
			m.PrimaryPart = p
		end
	end
	m:SetAttribute("SysStone", look)
	m:SetAttribute("Hits", 3)
	m:SetAttribute("UpFrom", clock)
	m:SetAttribute("UpSecs", 0.8)
	if to then
		m:SetAttribute("To", to)
	end
	m:AddTag("SysStone")
	m.Parent = World
	return m
end
Fx.start({})
local function pass(secs: number, fps: number, each: any?)
	for _ = 1, math.ceil(secs * fps) do
		clock += 1 / fps
		Fx.step(1 / fps)
		if each then
			each()
		end
	end
end
local function left(): string?
	local o, l = Shapes.out()
	for _, b in Fx.bodies do
		l -= #(b.feet or {}) -- (the line round the Hollow's feet is there as long as it is)
	end
	local out = {}
	for what, n in { stones = o, lines = l, jobs = #Fx.jobs, marks = marks } :: any do
		if n ~= 0 then
			table.insert(out, n .. " " .. what)
		end
	end
	for key in Fx.kept do
		table.insert(out, "kept " .. tostring(key))
	end
	for id in Fx.live do
		table.insert(out, "live " .. tostring(id))
	end
	for _, d in Lighting:GetChildren() do
		table.insert(out, d.Name)
	end
	return if #out > 0 then table.concat(out, ", ") else nil
end
local function p3(x: number, z: number, y: number?): { number }
	return { C.X + x, C.Y + (y or 0), C.Z + z }
end

-- ═════ 1. ALL OF IT IS KNOWN ═════
print("EVERYTHING HAS ITS LOOK")
local BYCUE = { jud_figure = "sysFigure", authority = "sysLift", nullify = "sysField", replicate = "sysCopyEnd", fail_slabs = "sysFracture", sphere = "sysSphere" }
local none = {}
for _, row in Attacks.list do
	if not (Fx.LOOK[row.id] and Fx.LOOK[row.id].land or Fx.CUE[BYCUE[row.id] or ""]) then
		table.insert(none, row.id)
	end
end
check("every attack", #none == 0, if #none > 0 then table.concat(none, ", ") else #Attacks.list)
local sent, unknown, n = {}, {}, 0
for _, f in fs.readDir("src/server/HunterLive/Beneath") do
	for name in string.gmatch(fs.readFile("src/server/HunterLive/Beneath/" .. f), '"(sys[A-Z]%a+)"') do
		sent[name] = true
	end
end
for name in sent do
	n += 1
	if not Fx.CUE[name] then
		table.insert(unknown, name)
	end
end
check("every cue the server sends", #unknown == 0 and n > 30, if #unknown > 0 then table.concat(unknown, ", ") else n)
do
	local sfx = fs.readFile("src/client/WorldSfx.luau")
	local lost, all = {}, 0
	for _, f in { "FightFx", "FightLooks", "FightCues" } do
		local s = fs.readFile("src/client/Beneath/" .. f .. ".luau")
		for name in string.gmatch(s, '"(%l+%.%l[%l%.]*)"') do
			all += 1
			if not string.find(sfx, '"' .. name .. '"', 1, true) then
				table.insert(lost, name)
			end
		end
	end
	check("every sound", #lost == 0 and all > 80, if #lost > 0 then table.concat(lost, ", ") else all)
end
Shapes.build()
do
	local most, what = 0, ""
	local open = {}
	for name, f in Shapes.MAKE do
		local m = f()
		if #m.t / 3 > most then
			most, what = #m.t / 3, name
		end
		for _, i in m.t do
			if not m.v[i] or m.v[i] ~= m.v[i] then
				table.insert(open, name)
				break
			end
		end
	end
	check("every shape is whole, and small enough", #open == 0 and most < 1400, string.format("%s has the most: %d triangles", what, most))
end

-- ═════ 2. ONE AFTER ANOTHER ═════
print("EACH OF THEM, AND NOTHING AFTER IT")
local serial = 0
local function mark(id: string, x: number, z: number, time: number?): any
	local row = Attacks.byId[id]
	local c = row.covers
	serial += 1
	local d: any = { id = serial, motion = id, at = p3(x, z), time = time or row.wind, source = "boss", own = "system", who = row.who, plain = id == "arc_sentence" or nil }
	if c.shape == "line" then
		d.shape, d.length, d.width, d.dir = "line", c.long, c.wide, { 0, 0, -1 }
	elseif c.shape == "cone" then
		d.shape, d.radius, d.angle, d.dir = "cone", c.r, c.angle, { 0, 0, -1 }
	elseif c.shape == "ring" then
		d.shape, d.radius, d.inner = "ring", c.r, c.inner
	else
		d.shape, d.radius = "circle", c.r or 20
	end
	return d
end
local CUES: { { any } } = {
	{ "sysFigure", { n = 1, pts = { p3(-20, 0), p3(20, 0), p3(20, 40), p3(-20, 40) }, up = 1.5, judge = 4, stays = 7, body = bodies.judicator }, 4 }, { "sysJudged", { n = 1, hit = true }, 1 }, { "sysFigureEnd", { n = 1, cut = true }, 2 },
	{ "sysBurn", { at = p3(3, 3) } }, { "sysLand", { at = p3(0, 0), who = "architect" } }, { "sysStuck", { at = p3(0, 0), secs = 2.8, body = bodies.sentinel } },
	{ "sysSink", { at = p3(0, 0) } }, { "sysShadow", { from = p3(0, 0), to = p3(40, 20), secs = 1 } }, { "sysHand", { from = p3(0, -80), to = p3(0, 0), secs = 1.2, r = 11 } },
	{ "sysBridge", { at = p3(40, 0), secs = 1 } }, { "sysPress", { slab = 3, up = { 9, 10 }, secs = 1.4 } }, { "sysLoad", { at = p3(0, 0), secs = 2.4, body = bodies.architect } },
	{ "sysBreak", { at = p3(0, 0), tall = 15, wide = 5, long = 34, yaw = 1, look = "wall" } }, { "sysBreak", { at = p3(0, 0), tall = 8, wide = 2, long = 2, yaw = 0, look = "thread", quiet = true } },
	{ "sysOpen", { body = bodies.system, secs = 3 } }, { "sysFell", { who = "sentinel", body = bodies.sentinel, at = p3(0, 0), secs = 2.2 } }, { "sysFell", { who = "judicator", body = bodies.judicator, at = p3(0, 0), secs = 2.2 } },
	{ "sysFell", { who = "hollow", body = bodies.hollow, at = p3(0, 0), secs = 2.2 } }, { "sysFell", { who = "architect", body = bodies.architect, at = p3(0, 0), secs = 2.2 } }, { "sysPlates", { at = p3(0, 0), body = bodies.sentinel } },
	{ "sysThere", { from = p3(0, 0), to = p3(40, 0), body = bodies.system } }, { "sysCatch", { body = bodies.system } }, { "sysPower", { id = "command", title = "A", line = "B" } }, { "sysLearned", { kind = "move", line = "A" } },
	{ "sysLift", { slabs = { 1, 3, 5, 9 }, wind = 1.6, secs = 9, up = 1.1 }, 5 }, { "sysPlate", { id = "authority", time = 2 }, 2 }, { "sysPlateEnd", { hit = 0 }, 1 }, { "sysDown", { slabs = {} }, 7 },
	{ "sysField", { at = p3(0, -20), r = 80, wind = 1.2, grow = 5, stay = 2, body = bodies.system } }, { "sysHush", { on = true }, 1 }, { "sysHush", { on = false }, 1 },
	{ "sysFracture", { slabs = { 20, 21, 22 }, wind = 1.4 } }, { "sysFracture", { slabs = { 30 }, wind = 1, last = true } }, { "sysMiss", { at = p3(0, 0) } }, { "sysCopyEnd", { at = p3(0, 0) } },
	{ "sysCorrect", { slabs = { 12, 13 }, wind = 1.5, secs = 8 }, 4 }, { "sysThreadCut", { left = 1 }, 0.2 }, { "sysCorrectEnd", { cut = true }, 2 }, { "sysCorrect", { slabs = { 12, 13 }, wind = 1.5, secs = 3 } }, { "sysCorrectEnd", { cut = false } },
	{ "sysStones", { n = 4, hold = 1.6, list = { { C.X, C.Y + 14, C.Z, 7 }, { C.X + 9, C.Y + 16, C.Z, 6 } } }, 2.4 }, { "sysStoneFly", { n = 4, k = 1, to = p3(0, 60), at = p3(0, 40), time = 0.9 }, 2 },
	{ "sysFailure", { at = p3(0, 0), body = bodies.system } }, { "sysLeak", { body = bodies.system, secs = 1 } }, { "sysScatter", { at = p3(0, 0), secs = 3, body = bodies.system }, 2 }, { "sysGather", { at = p3(40, 0), secs = 1.2 } },
	{ "sysCannot", { slabs = { 9, 10 } } }, { "sysSphere", { safe = 9, time = 6, at = p3(0, 0), body = bodies.system, r = 140 }, 6 }, { "sysSphereEnd", { hit = 1 } }, { "sysSphere", { safe = 9, time = 6, at = p3(0, 0), body = bodies.system, r = 140 }, 3 }, { "sysClear", {} }, { "sysLast", { body = bodies.system, from = p3(0, 20), secs = 1.2 } },
}
for _, fps in { 20, 60, 144 } do
	local dirty: { string } = {}
	for _, row in Attacks.list do
		if Fx.LOOK[row.id] then
			for _, landed in { true, false } do
				local d = mark(row.id, 0, 30)
				Fx.mark(d)
				pass(d.time * (if landed then 1 else 0.6), fps)
				if landed then
					d.hit = true
					Fx.land(d)
				else
					Fx.land({ id = d.id, hit = false })
				end
				pass(4.5, fps)
				local l = left()
				if l then
					table.insert(dirty, row.id .. ": " .. l)
				end
			end
		end
	end
	check("the attacks, " .. fps .. " pictures a second", #dirty == 0 and warnings == 0, if #dirty > 0 then table.concat(dirty, "; ", 1, math.min(4, #dirty)) else nil)
	dirty = {}
	local seenCue: any = {}
	for k, c in CUES do
		seenCue[c[1]] = true
		local d = table.clone(c[2])
		d.cue = c[1]
		Fx.on(d)
		pass(c[3] or 0, fps)
		if not c[3] then
			pass(11, fps)
			local l = left()
			if l then
				table.insert(dirty, k .. " " .. c[1] .. ": " .. l)
				Fx.stop()
			end
		end
	end
	local without = {}
	for name in sent do
		if not seenCue[name] then
			table.insert(without, name)
		end
	end
	check("the cues, " .. fps .. " pictures a second", #dirty == 0 and warnings == 0 and #without == 0, if #dirty > 0 then table.concat(dirty, "; ", 1, math.min(4, #dirty)) elseif #without > 0 then "not tried: " .. table.concat(without, ", ") else nil)
end
-- a body that the server moves ten times a second goes evenly here
do
	local m = bodies.system
	local at = m:GetAttribute("SysAt")
	local most, last = 0, nil
	for i = 1, 30 do
		at += V3.new(1.4, 0, 0)
		m:SetAttribute("SysAt", at)
		for _ = 1, 6 do
			clock += 1 / 60
			Fx.step(1 / 60)
			local x = posOf(m.PrimaryPart).X
			if last and i > 5 then
				most = math.max(most, math.abs(x - last - 1.4 / 6))
			end
			last = x
		end
	end
	check("a body that walks goes evenly between two places of the server's", most < 0.06, string.format("%.3f studs off at most, in one picture", most))
	m:SetAttribute("SysSnap", 2)
	m:SetAttribute("SysAt", at + V3.new(60, 0, 0))
	pass(0.02, 60)
	check("and is somewhere else at once when it is meant to be", math.abs(posOf(m.PrimaryPart).X - at.X - 60) < 0.01)
end

-- ═════ 3. ALL AT ONCE ═════
print("ALL OF IT AT ONCE")
for _, lvl in { "low", "medium", "high" } do
	stands.Graphics.applied = lvl
	local D = Shapes.level()
	local most, mostL, t0, steps = 0, 0, os.clock(), 0
	local list = {}
	for _, c in CUES do
		if c[1] ~= "sysClear" and c[1] ~= "sysSphereEnd" and c[1] ~= "sysDown" and c[1] ~= "sysPlateEnd" then
			local d = table.clone(c[2])
			d.cue = c[1]
			Fx.on(d)
		end
	end
	for k, row in Attacks.list do
		if Fx.LOOK[row.id] then
			local d = mark(row.id, (k % 7 - 3) * 30, (k % 5 - 2) * 30, 1)
			table.insert(list, d)
			Fx.mark(d)
		end
	end
	for _ = 1, 3 do
		stone("pillar", math.random(-60, 60), math.random(-60, 60))
		stone("thread", math.random(-60, 60), math.random(-60, 60), C + V3.new(80, 0, 80))
		stone("corner", math.random(-60, 60), math.random(-60, 60))
	end
	for _, m in tagged("SysStone") do
		Fx.stoneIn(m)
	end
	local function look()
		local o, l = Shapes.out()
		most, mostL = math.max(most, o), math.max(mostL, l)
		steps += 1
	end
	look()
	pass(1, 60, look)
	for _, d in list do
		Fx.land(d)
	end
	pass(1, 60, look)
	local ms = (os.clock() - t0) / steps * 1000
	check("on a " .. lvl .. " one never more than it gets", most <= D.debris and mostL <= Shapes.LINES and warnings == 0, string.format("%d of %d stones, %d lines; %.2f ms a picture here", most, D.debris, mostL, ms))
	-- ═════ 4. AND STOPPED IN THE MIDDLE ═════
	Fx.stop()
	for _, m in tagged("SysStone") do
		m:Destroy()
	end
	Fx.step(1 / 60)
	local l = left()
	check("  stopped in the middle of it: nothing is left", l == nil and World:FindFirstChild("SystemFx") == nil, l)
	check("  and it can begin again", (function()
		local d = mark("sys_hand", 0, 0)
		Fx.mark(d)
		pass(1.5, 60)
		Fx.land(d)
		pass(3, 60)
		return left() == nil
	end)(), left())
end

print(string.format("beneath_fx_check: %d ok, %d failed", good, bad))
if bad > 0 then
	require("@lune/process").exit(1)
end
