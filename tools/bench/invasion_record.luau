--[[
	A MONARCH INVASION, WRITTEN DOWN AS ONE PLAYER'S SCREEN IS TOLD IT (server/HunterLive/Invasion), for
	tools/bench/invasion_view.luau to draw:
		lune run tools/bench/invasion_record -- <out.json> [lord] [hunters]
	Everything is shortened to what there is to see: one wave, every attack of both forms once, the scene, the end.
	WON=0: it is lost.
]]
local process = require("@lune/process")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local roblox = require("@lune/roblox") :: any
local Rig = require("../../tests/work_rig")
local args = {}
for _, a in process.args do
	if a ~= "--" then
		table.insert(args, a)
	end
end
local OUT, LORD, N = args[1], args[2] or "corrow", tonumber(args[3]) or 3
do
	local CF = roblox.CFrame
	pcall(roblox.implementMethod, "Model", "ScaleTo", function(self, k)
		local pivot = self.PrimaryPart.CFrame.Position
		for _, d in self:GetDescendants() do
			if d:IsA("BasePart") then
				local at = d.CFrame
				d.Size = d.Size * k
				d.CFrame = CF.new(pivot + (at.Position - pivot) * k) * at.Rotation
			elseif d:IsA("JointInstance") then
				d.C0 = CF.new(d.C0.Position * k) * d.C0.Rotation
				d.C1 = CF.new(d.C1.Position * k) * d.C1.Rotation
			end
		end
	end)
end
local whole: any = nil
local hunters = {}
for i = 1, N do
	table.insert(hunters, { "Hunter" .. i, 500 + i, 3, ({ "fighter", "mage", "healer", "ranger", "tank", "assassin" })[(i - 1) % 6 + 1] })
end
Rig.run("invasion_record", { hunters = hunters, maxSeconds = 20000 }, function(t)
	local S = t.S
	local I = S.HunterLive.monarch
	local E = S.HunterLive.events
	local Map = I.L.Map
	for _, w in t.who do
		t.walk(w)
	end
	t.wait(2)
	local me = t.who[1].p
	local log: any = { lord = LORD, said = {}, body = {} }
	local t0 = I.serverNow()
	local function plain(v: any): any
		if type(v) == "table" then
			local o = {}
			for k, x in v do
				o[k] = plain(x)
			end
			return o
		elseif type(v) == "number" or type(v) == "string" or type(v) == "boolean" then
			return v
		end
		-- (an Instance: the Monarch, or a building, by its place in the list)
		if I.ev and v == I.ev.model then
			return "@monarch"
		end
		for i, b in Map.buildings do
			if b.model == v then
				return "@building" .. i
			elseif b.far == v then
				return "@far" .. i
			end
		end
		return nil
	end
	local send0 = E.send
	function E.send(p: any, d: any)
		if p == me and type(d) == "table" and (d.monarch or d.fx == "telegraph" or d.fx == "telegraphEnd") then
			table.insert(log.said, { t = I.serverNow() - t0, d = plain(d) })
		end
		return send0(p, d)
	end
	local function watch()
		local ev = I.ev
		if ev and ev.root then
			local cf = ev.root.CFrame
			local l = cf.LookVector
			table.insert(log.body, { t = I.serverNow() - t0, at = { cf.X, cf.Y, cf.Z }, yaw = math.atan2(-l.X, -l.Z) })
		end
	end
	local function wait(s: number)
		for _ = 1, math.ceil(s / 0.25) do
			t.wait(0.25)
			watch()
		end
	end
	local ev = I.start({ lord = LORD, times = { warning = 14, waves = 40, stage1 = 90, stage2 = 120 } })
	assert(ev, "it didn't start")
	log.t0 = t0
	log.at, log.floor = { ev.home.X, ev.home.Y, ev.home.Z }, ev.floorY
	for i, w in t.who do
		local a = (i - 1) * 0.5 - 0.3
		local r = if i == 1 then 44 else 20 + (i % 3) * 9
		t.put(w.p, ev.home + t.Vector3.new(math.sin(a) * r, 4, math.cos(a) * r))
	end
	wait(14.5)
	wait(5)
	for _ = 1, 2 do
		local m = ev.out and ev.out[1]
		if m then
			local hp = m.hum.Health
			m.hum.Health = 0
			E.hurt(m, hp, t.who[1].life)
		end
		wait(1)
	end
	log.wave = {}
	for _, m in ev.out do
		local r = m.model.PrimaryPart
		if r then
			local cf = r.CFrame
			table.insert(log.wave, { kind = m.kind, at = { cf.X, cf.Y, cf.Z }, boss = m.waveBoss, size = m.def.size })
		end
	end
	I.jump("hush")
	wait(4.5)
	wait(9)
	local function strike(share: number, w: any)
		if not ev.proxy then
			return
		end
		local n = ev.hum.MaxHealth * share
		local through = ev.proxy.guard(ev.proxy, n)
		if through > 0 then
			ev.hum:TakeDamage(through)
			E.hurt(ev.proxy, through, w.life)
		end
	end
	-- (each of its attacks once, in turn, with a breath between them)
	log.attacks = {}
	local function fight(list: { string })
		for _, key in list do
			for _ = 1, 60 do
				ev.nextMove = math.huge
				if not ev.attack then
					break
				end
				wait(0.25)
			end
			wait(1.2)
			if I.Monarch.attack(ev, key, os.clock()) then
				table.insert(log.attacks, { key = key, stage = ev.stage, t = I.serverNow() - t0 })
			end
			for _ = 1, 40 do
				if not ev.attack then
					break
				end
				strike(0.0025, t.who[1])
				wait(0.5)
				for _, w in t.who do
					local h = w.p.Character and w.p.Character:FindFirstChildOfClass("Humanoid")
					if h then
						h.Health = h.MaxHealth
					end
				end
			end
		end
	end
	print("stage 1 at", I.serverNow() - t0)
	fight(ev.lord.first)
	strike(0.6, t.who[1])
	wait(1)
	print("scene at", I.serverNow() - t0, ev.phase)
	wait(12)
	print("stage 2 at", I.serverNow() - t0, ev.phase)
	fight(ev.lord.last)
	wait(5)
	if process.env.WON == "0" then
		ev.phaseEnds = os.clock()
		wait(1)
	else
		strike(1, t.who[1])
	end
	wait(1)
	print("ending at", I.serverNow() - t0, ev.phase)
	wait(16)
	print("over at", I.serverNow() - t0, I.ev == nil)
	for _, a in log.attacks do
		print(string.format("  %.1f  %s (%d)", a.t, a.key, a.stage))
	end
	whole = log
end)
-- (written out here: a file is written by Lune's own clock, not by the harness's)
if whole then
	fs.writeFile(OUT, serde.encode("json", whole, false))
	print("said", #whole.said, "body", #whole.body, "wave", #whole.wave)
end
process.exit(0)
