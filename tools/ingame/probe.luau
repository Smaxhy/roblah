local Engine = require("./engine")
local Rig = require("../ui/rig")
local process = require("@lune/process")
local t0 = os.clock()
local function say(...) print(string.format("[%6.1f s]", os.clock() - t0), ...) end
local h = Rig.boot("pc1280", { pack = "BitLeveling", seed = 7, verbose = false })
say("booted")
Rig.run(h, function()
	h.keepCutscenes, h.keep3d = true, true
	h.startApp()
	say("app started", h.now())
	local S = h.S
	local me
	for p in S.sessions do me = p end
	local session = S.sessions[me]
	local sim, HW = S.sim, S.Engine.HunterWorld
	local life = sim:newLife({ seed = 77, difficulty = "normal" })
	life.first = "Rowan"
	life.age, life.year, life.form = 27, 9, "hunter_c"
	life.flags.awakened, life.flags.licensed = true, true
	life.flags.class_fighter = true
	life.pending, life.queue, life.scheduled = nil, {}, {}
	session.profile.Data.life = life
	session.openingFinished = true
	h.pushLife()
	say("life pushed", h.now(), h.state.life and h.state.life.age)
	local n0, c0 = h.now(), os.clock()
	h.wait(1)
	say("1 s of the app", os.clock() - c0)
	local Live = h.require(h.clientRoot.HunterLive)
	h.vtask.spawn(function() Live.start() end)
	h.vtask.spawn(function() pcall(h.require(h.clientRoot.Movement).start) end)
	h.wait(1.5)
	say("live client started")
	local r = h.call("hwWalk", { on = true })
	say("hwWalk", r and r.ok, r and r.error)
	h.wait(2)
	say("walking", Live.walking, me.Character)
	c0 = os.clock()
	h.wait(1)
	say("1 s in the city", os.clock() - c0)
	local n = 0
	for _, d in h.dm:GetService("Workspace"):GetDescendants() do n += 1 end
	say("workspace", n)
	h.admin({ op = "monarch", id = "furnace", tier = 3 })
	h.admin({ op = "wake" })
	say("monarch")
	h.wait(1)
	h.admin({ op = "gateIn", rank = 6 })
	say("in the gate", me.Character, me.Character:GetAttribute("Dungeon"))
	c0 = os.clock()
	h.wait(3)
	say("3 s in a gate", os.clock() - c0)
	Engine.report(30)
	c0 = os.clock()
	h.wait(1)
	say("1 more s in a gate", os.clock() - c0)
	Engine.report(30)
	n = 0
	local cls = {}
	for _, d in h.dm:GetService("Workspace"):GetDescendants() do n += 1 cls[d.ClassName] = (cls[d.ClassName] or 0) + 1 end
	say("workspace", n)
	for k, v in cls do print(k, v) end
	print("monsters", #S.HunterLive.npcs.monsters)
	local cam = h.dm:GetService("Workspace").CurrentCamera
	for _, m in S.HunterLive.npcs.monsters do print(m.kind, m.def.name, m.model.PrimaryPart.CFrame.Position, m.hum.Health) end
	print("me", me.Character.PrimaryPart.CFrame.Position)
end, nil, 600)
for _, e in h.errors do print("  ERR " .. string.sub(e, 1, 400)) end
