--[[
	The opening's frames (client/OpeningCutscene), each written for tools/blender/front_shots.py:
		lune run tools/front/opening -- <outdir> [full|short] [pc|phone|tall] [ids or seconds...]
	With no moments named: three a shot, its first, middle and last.
]]
local process = require("@lune/process")
local fs = require("@lune/fs")
local Stage = require("../../tests/stage_env")
local Dump = require("../../tests/stage_dump")
local args = {}
for _, a in process.args do
	if a ~= "--" then
		table.insert(args, a)
	end
end
local OUT, PREF, DEVICE = args[1], args[2] or "full", args[3] or "pc"
fs.writeDir(OUT)
local env = Stage.new({ device = DEVICE, loud = true })
Dump.kit(env)
env.load("UI", "Theme").apply({ style = "hunter" })
local actors = {}
local A = env.load("Actors")
for _, kind in { "person", "monster" } do
	local make = A[kind]
	A[kind] = function(...)
		local a = make(...)
		if a then
			table.insert(actors, a)
		else
			print("NO ACTOR", ...)
		end
		return a
	end
end
local Opening = env.load("OpeningCutscene")
local plan = Opening.plan(PREF)
local moments = {}
for i = 4, #args do
	local id, k = string.match(args[i], "^(%a+)@?([%d%.]*)$")
	for _, s in plan.shots do
		if s.id == id then
			table.insert(moments, { t = s.at + (tonumber(k) or s.d * 0.6), name = id .. (if k ~= "" then "_" .. k else "") })
		end
	end
end
if #args < 4 then
	for _, s in plan.shots do
		for i, k in { 0.12, 0.55, 0.92 } do
			table.insert(moments, { t = s.at + s.d * k, name = s.id .. i })
		end
	end
end
-- (time runs slow twice: with the beast in the air, and at the blow. What's after it comes later)
local SLOW = { { id = "lunge", a = 0.62, b = 0.74, k = 0.2 }, { id = "block", a = 0.12, b = 0.24, k = 0.25 } }
for _, m in moments do
	local extra = 0
	for _, w in SLOW do
		for _, s in plan.shots do
			if s.id == w.id then
				extra += math.clamp(m.t - (s.at + w.a), 0, w.b - w.a) * (1 / w.k - 1)
			end
		end
	end
	m.t += extra
end
table.sort(moments, function(a, b)
	return a.t < b.t
end)
local started = nil
local over = false
env.task.spawn(function()
	Opening.play(PREF, nil, function()
		started = started or env.now
	end)
	over = true
end)
local guard = 0
while not started and guard < 600 do
	env.run(1 / 30, 30)
	guard += 1
end
print("ready at", env.now, "guard", guard)
local n = 0
for _, m in moments do
	while env.now - started < m.t and not over do
		env.step(1 / 30)
	end
	if over then
		break
	end
	env.settle(actors)
	n += 1
	local f = Dump.write(env, string.format("%s/%02d_%s.json", OUT, n, m.name), { w = 640, h = if DEVICE == "phone" then 296 else 360 })
	print(m.name, string.format("%.2f", m.t), #f.parts, #f.rigs, #f.lights)
end
for i, e in env.errors or {} do
	if i < 8 then
		print("ERR", e)
	end
end
for i, e in env.warnings do
	if i < 8 then
		print("WARN", e)
	end
end
