--!nocheck
--[[
	DOWN, AND HELPED UP (server/HunterLive/Downed, Dungeon, Allies):
		lune run tests/revive_check
	On the whole server, as it is played: the button goes down, is held, and counts. A player by a player, a player
	by an NPC Hunter, an NPC Hunter by a player (they say thank you by name; it counts once); the time runs out; a
	blow breaks it off; too far, too short, somebody who left; the last one standing.
]]
local Rig = require("./work_rig")
local GateRig = require("./gate_rig")
Rig.run("revive_check", { maxSeconds = 3000, hunters = { { "Mina", 501, 3, "fighter" }, { "Kai", 502, 3, "healer" }, { "Jun", 503, 3, "mage" } } }, function(t)
	local check, S, h, D = t.check, t.S, t.h, t.S.HunterLive.dungeons
	local V3 = t.Vector3.new
	local R = GateRig(t)
	local Downed = h.require(h.serverRoot.HunterLive.Downed)
	local Allies = h.require(h.serverRoot.HunterLive.Allies)
	local mina, kai, jun = t.who[1], t.who[2], t.who[3]
	D.forceLayout, D.forceGoal = "linear", "clear"

	-- ── the button, as the engine does it ──
	local function sig(m: any, name: string): any
		return h.signalsOf[m.prompt] and h.signalsOf[m.prompt][name]
	end
	local function down(m: any, w: any)
		local s = sig(m, "PromptButtonHoldBegan")
		if s then s:Fire(w.p) end
	end
	local function up(m: any, w: any, full: boolean)
		local s = sig(m, "PromptButtonHoldEnded")
		if s then s:Fire(w.p) end
		s = full and sig(m, "Triggered")
		if s then s:Fire(w.p) end
	end
	local function hum(w: any): any
		return w.p.Character and w.p.Character:FindFirstChildOfClass("Humanoid")
	end
	local function whole(w: any)
		local x = hum(w)
		x.Health = x.MaxHealth
	end
	-- (their Health is gone: what the engine does then)
	local function falls(w: any)
		local x = hum(w)
		x.Health = 0
		local s = h.signalsOf[x] and h.signalsOf[x].Died
		if s then s:Fire() end
	end
	local function quiet(inst: any)
		for _, room in inst.rooms do
			for _, m in room.monsters or {} do
				m.stunUntil = os.clock() + 1e6
				m.busyUntil = os.clock() + 1e6
			end
		end
	end
	local function close(w: any, m: any)
		t.put(w.p, m.part.CFrame.Position + V3(3, 3, 0))
	end

	print("1. a player helps a player up")
	local inst = R.start(mina, { kai, jun })
	if not inst then
		return
	end
	-- (nobody's NPC party is in this one: the players do it)
	for _, r in inst.allies or {} do
		r.hum.Health = 0
	end
	t.wait(1)
	quiet(inst)
	for _, w in { mina, kai, jun } do
		whole(w)
	end
	local was = kai.p.Character
	local since = t.mark()
	Downed.struck(was, was.HumanoidRootPart.CFrame.Position + V3(0, 0, 6), 0.4)
	falls(kai)
	local m = Downed.marks[kai.p]
	check(inst.players[kai.p] == "down" and m ~= nil, "Kai is down, with a mark over him")
	check(was:GetAttribute("Down") == true and was.HumanoidRootPart.Anchored == true, "his body lies: anchored, nobody can push it")
	local solid = 0
	for _, p in was:GetDescendants() do
		if p:IsA("BasePart") and p.CanCollide then
			solid += 1
		end
	end
	check(solid == 0, "and nobody stumbles over it", solid)
	check(typeof(was:GetAttribute("DownPush")) == "Vector3" and was:GetAttribute("DownPush").Z < -5, "thrown the way the blow went", was:GetAttribute("DownPush"))
	if not m then
		return
	end
	check(m.part:GetAttribute("Total") == 40, "the ring says forty seconds", m.part:GetAttribute("Total"))
	local lies = was.HumanoidRootPart.CFrame
	-- too far, too short, let go
	t.put(mina.p, m.part.CFrame.Position + V3(40, 3, 0))
	down(m, mina)
	check(m.part:GetAttribute("Helper") == nil, "from across the hall the button does nothing")
	close(mina, m)
	down(m, mina)
	check(m.part:GetAttribute("Helper") == mina.p.DisplayName and mina.p.Character:GetAttribute("Doing") == "help", "Mina holds the button: her name is on the ring and she kneels")
	check(#t.fxTo(kai.p, "by", since) >= 1, "Kai sees who is at it")
	t.wait(1)
	up(m, mina, false)
	check(inst.players[kai.p] == "down" and m.part:GetAttribute("Helper") == nil and mina.p.Character:GetAttribute("Doing") == nil, "let go too soon: he is still down, and she stands again")
	-- a blow breaks it off
	down(m, mina)
	t.wait(0.6)
	hum(mina).Health -= hum(mina).MaxHealth * 0.1
	t.wait(0.3)
	check(m.part:GetAttribute("Helper") == nil and m.helpers[mina.p] == nil, "a blow breaks it off")
	local told = false
	for _, d in t.pushesTo(mina.p, since) do
		told = told or (type(d) == "table" and d.fx == "helpBroken")
	end
	check(told, "and Mina is told")
	t.wait(3)
	up(m, mina, true)
	check(inst.players[kai.p] == "down", "what was broken off counts for nothing")
	-- (two at it: one is hit, the other goes on)
	close(jun, m)
	down(m, mina)
	t.wait(0.4)
	down(m, jun)
	t.wait(0.4)
	hum(mina).Health -= hum(mina).MaxHealth * 0.1
	t.wait(0.3)
	check(m.part:GetAttribute("Helper") == jun.p.DisplayName, "two at it, one is hit: the other goes on", m.part:GetAttribute("Helper"))
	t.wait(3)
	up(m, jun, true)
	t.wait(0.3)
	local now = kai.p.Character
	check(inst.players[kai.p] == "in" and now ~= was and hum(kai).Health > 0, "held long enough: Kai is up")
	check(now:GetAttribute("RiseAt") ~= nil and (now.HumanoidRootPart.CFrame.Position - lies.Position).Magnitude < 0.6, "he gets up from where he lay")
	check(now.HumanoidRootPart.Anchored == true, "and can't be pushed while he does")
	check(Downed.marks[kai.p] == nil and m.part.Parent == nil, "the ring is gone")
	check(math.abs(hum(kai).Health / hum(kai).MaxHealth - 0.35) < 0.02, "with a third of his Health")
	t.wait(1.6)
	check(now.HumanoidRootPart.Anchored ~= true and now:GetAttribute("RiseAt") == nil, "on his feet, and free to go")

	print("2. nobody comes")
	since = t.mark()
	falls(kai)
	t.wait(20)
	check(inst.players[kai.p] == "down", "twenty seconds: still time")
	t.wait(21)
	check(inst.players[kai.p] ~= "down" and Downed.marks[kai.p] == nil, "after forty it is what it was: the life ends, or the wardens carry him out", inst.players[kai.p])

	print("3. somebody leaves in the middle of it")
	falls(jun)
	m = Downed.marks[jun.p]
	check(m ~= nil, "Jun is down")
	if m then
		close(mina, m)
		down(m, mina)
		t.wait(0.5)
		h.removePlayer(jun.p)
		t.wait(0.3)
		check(Downed.marks[jun.p] == nil and mina.p.Character:GetAttribute("Doing") == nil, "Jun's connection goes: no ring stays, and Mina stands", mina.p.Character:GetAttribute("Doing"))
	end
	D.leave(mina.p)
	t.wait(1)

	print("4. an NPC Hunter of the party")
	inst = R.start(mina, {})
	if not inst then
		return
	end
	inst.hostLife.battle.allies = {}
	for k, class in { "tanker", "ranger" } do
		inst.hostLife.battle.allies[k] = { key = "ally:" .. k, name = ({ "Baek", "Rho" })[k], rank = 3, class = class, hp = 100, maxHp = 100 }
	end
	inst.alliesIn = nil
	D.bringAllies(inst)
	t.wait(1)
	quiet(inst)
	whole(mina)
	local r = nil
	for _, x in inst.allies or {} do
		if x.model and x.model.Parent and x.hum.Health > 0 then
			r = r or x
		end
	end
	check(r ~= nil, "Mina's party has NPC Hunters in it", #(inst.allies or {}))
	if not r then
		return
	end
	-- (the others keep out of it: this one is hers)
	local others = {}
	for _, x in inst.allies do
		if x ~= r then
			x.hum.Health = 0
			table.insert(others, x)
		end
	end
	since = t.mark()
	Allies.hurt(r, 1e9)
	m = Downed.marks[r]
	check(r.knocked ~= nil and m ~= nil and r.model:GetAttribute("Down") == true and r.model.PrimaryPart.Anchored, "they go down: limp, with a ring of their own")
	check(m and m.part:GetAttribute("Total") == Allies.KNOCK_FOR, "thirty seconds", m and m.part:GetAttribute("Total"))
	t.wait(1)
	local list = nil
	for _, d in t.pushesTo(mina.p, since) do
		if type(d) == "table" and type(d.dungeon) == "table" and d.dungeon.party then
			list = d.dungeon.party
		end
	end
	local row = nil
	for _, a in list or {} do
		if a.name == r.ally.name then
			row = a
		end
	end
	check(row and row.down == true, "the party list says so")
	close(mina, m)
	down(m, mina)
	t.wait(m.hold + 0.1)
	local rec0 = inst.recs[mina.p].revives or 0
	up(m, mina, true)
	check(r.knocked == nil and r.hum.Health > 1 and r.model:GetAttribute("Down") == nil and r.model:GetAttribute("RiseAt") ~= nil, "Mina holds the button: they get up")
	local said = false
	for _, x in h.require(h.serverRoot.HunterLive.NpcTalk).log do
		said = said or (x.when == "thanks" and string.find(x.line, "Mina", 1, true) ~= nil)
	end
	check(said, "and say thank you, by her name")
	check(Allies.hurt(r, 1e9) == 0 and r.knocked == nil, "nobody strikes them while they get up")
	check((inst.recs[mina.p].revives or 0) == rec0 + 1, "it is on Mina's record")
	t.wait(1.6)
	check(r.model.PrimaryPart.Anchored ~= true, "on their feet again")
	-- the same one again: helped, but not farmed
	Allies.hurt(r, 1e9)
	m = Downed.marks[r]
	close(mina, m)
	down(m, mina)
	t.wait(m.hold + 0.1)
	up(m, mina, true)
	check(r.knocked == nil and (inst.recs[mina.p].revives or 0) == rec0 + 1, "down again, helped again: it counts once a Gate for each of them")
	t.wait(1.6)

	print("5. an NPC Hunter helps the player up")
	t.put(mina.p, r.model.PrimaryPart.CFrame.Position + V3(4, 0, 0))
	since = t.mark()
	falls(mina)
	m = Downed.marks[mina.p]
	check(inst.players[mina.p] == "down" and m ~= nil and not inst.done, "Mina is the last player, but her party stands: she is down, not lost")
	local seen = false
	for _ = 1, 60 do
		t.wait(0.25)
		seen = seen or (m ~= nil and m.part.Parent ~= nil and m.part:GetAttribute("Helper") == r.ally.name)
		if inst.players[mina.p] == "in" then
			break
		end
		r.model.PrimaryPart.CFrame = t.CFrame.new(m.part.CFrame.Position + V3(3, 3, 0))
	end
	check(seen, "the ring shows who of them is at it")
	check(inst.players[mina.p] == "in" and hum(mina).Health > 0, "and they get her up")
	t.wait(1.6)

	print("6. too late for them")
	Allies.hurt(r, 1e9)
	m = Downed.marks[r]
	t.put(mina.p, r.model.PrimaryPart.CFrame.Position + V3(40, 0, 0))
	t.wait(Allies.KNOCK_FOR + 1.5)
	check(r.hum.Health <= 0 and Downed.marks[r] == nil, "nobody came in thirty seconds: what happened before happens now, and the ring is gone")

	print("7. the last one standing")
	falls(mina)
	t.wait(0.5)
	check(inst.done and Downed.marks[mina.p] == nil, "nobody left who could help: no ring, no waiting, the Gate is lost")
	local left = 0
	for _ in Downed.marks do
		left += 1
	end
	check(left == 0, "no ring is left anywhere", left)
end)
