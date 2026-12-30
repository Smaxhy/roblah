--!nocheck
--[[
	DOWN OUT IN THE CITY, AND HELPED UP (server/HunterLive/Downed, init's hum.Died, Npcs.knockDown, Allies):
		lune run tests/revive_city_check
	The other half of tests/revive_check (a Gate). A player who goes down in the street lies there first: helped up
	by a player or an NPC Hunter, or what happened before happens when the time is over, when they give up, or at once
	(three seconds) when nobody is near. Nobody gets out of it by leaving, going home, a new look or a Gate. The
	street's own people and the Hunters who hold a break lie there too, and helping them counts once.
]]
local Rig = require("./work_rig")
Rig.run("revive_city_check", { maxSeconds = 3000, civilians = 3, hunters = { { "Mina", 501, 3, "fighter" }, { "Kai", 502, 3, "healer" }, { "Jun", 503, 3, "mage" }, { "Ara", 504, 3, "fighter" } } }, function(t)
	local check, S, h, sim, HW = t.check, t.S, t.h, t.sim, t.HW
	local V3 = t.Vector3.new
	local Downed = h.require(h.serverRoot.HunterLive.Downed)
	local Allies = h.require(h.serverRoot.HunterLive.Allies)
	local Npcs = S.HunterLive.npcs
	local mina, kai, jun, ara = t.who[1], t.who[2], t.who[3], t.who[4]

	-- ── the button, as the engine does it ──
	local function sig(m: any, name: string): any
		return h.signalsOf[m.prompt] and h.signalsOf[m.prompt][name]
	end
	local function down(m: any, w: any)
		local s = sig(m, "PromptButtonHoldBegan")
		if s then s:Fire(w.p) end
	end
	local function up(m: any, w: any)
		local s = sig(m, "PromptButtonHoldEnded")
		if s then s:Fire(w.p) end
		s = sig(m, "Triggered")
		if s then s:Fire(w.p) end
	end
	local function hum(w: any): any
		return w.p.Character and w.p.Character:FindFirstChildOfClass("Humanoid")
	end
	-- (their Health is gone, by a blow or by none)
	local function falls(w: any, blow: boolean?)
		local x = hum(w)
		if blow ~= false then
			S.HunterLive.lastHurt[w.p] = { t = os.clock(), rank = 3 }
			w.p.Character:SetAttribute("LastHitAt", "the street")
			Downed.struck(w.p.Character, t.rootPos(w.p) + V3(0, 0, 6), 0.4)
		end
		x.Health = 0
		local s = h.signalsOf[x] and h.signalsOf[x].Died
		if s then s:Fire() end
	end
	local function helps(m: any, w: any)
		t.put(w.p, m.part.CFrame.Position + V3(3, 3, 0))
		down(m, w)
		t.wait(m.hold + 0.1)
		up(m, w)
		t.wait(0.2)
	end
	local function lying(w: any, since: number): any
		local last = nil
		for _, d in t.pushesTo(w.p, since) do
			if type(d) == "table" and d.fx == "lying" then
				last = d
			end
		end
		return last
	end
	local event = h.sharedRoot.Remotes.HunterLive
	local function press(w: any, what: string)
		local s = h.signalsOf[event] and h.signalsOf[event].OnServerEvent
		if s then s:Fire(w.p, what) end
	end
	local function saved(w: any): number
		return HW.state(w.life).counts.saved or 0
	end
	for _, w in t.who do
		w.life.difficulty = "normal"
		t.walk(w)
		S.HunterLive.homes.leave(w.p) -- (they wake up at home: out into the street)
	end
	t.wait(1)
	local home = S.HunterLive.sites[1].pos + V3(0, 3, 0)
	local far = home + V3(900, 0, 0)
	local function gather(...: any)
		for i, w in { ... } do
			t.put(w.p, home + V3(6 * i, 0, 0))
			local x = hum(w)
			x.Health = x.MaxHealth
		end
	end
	t.put(ara.p, far)
	gather(mina, kai, jun)

	print("1. a player goes down in the street, and a player helps them up")
	check(sim:livesOf(kai.life).left == 1, "(Kai has one life, no more)", sim:livesOf(kai.life).left)
	local was, since = kai.p.Character, t.mark()
	falls(kai)
	local m = Downed.marks[kai.p]
	local said = lying(kai, since)
	check(m ~= nil and was:GetAttribute("Down") == true and was.HumanoidRootPart.Anchored == true, "Kai lies in the street: limp, with a ring over him")
	check(kai.life.alive == true, "his life goes on")
	check(m and m.part:GetAttribute("Total") == 30 and said and said.left == 30 and said.hope == true, "thirty seconds, and he is told", said and said.left)
	check(said and type(said.cost) == "string" and #said.cost > 5, "and what it costs when nobody comes: " .. tostring(said and said.cost))
	if not m then
		return
	end
	local lies = was.HumanoidRootPart.CFrame.Position
	-- nothing he presses makes him whole
	kai.call("r6Save", { r6 = kai.life.r6 or {} })
	t.wait(0.2)
	check(kai.p.Character == was and hum(kai).Health <= 0, "a new look doesn't get him up")
	local res = kai.call("hwWalk", { on = false })
	check(kai.p.Character == was and type(res) == "table" and res.ok == false, "nor does going home", res and res.error)
	check(S.HunterLive.enterDungeon(kai.p, kai.session) == false and kai.p.Character == was, "nor a Gate")
	t.put(mina.p, m.part.CFrame.Position + V3(40, 3, 0))
	down(m, mina)
	check(m.part:GetAttribute("Helper") == nil, "from across the street the button does nothing")
	local before = saved(mina)
	helps(m, mina)
	local now = kai.p.Character
	check(now ~= was and hum(kai).Health > 0 and kai.life.alive, "Mina holds the button: Kai is up")
	check((now.HumanoidRootPart.CFrame.Position - lies).Magnitude < 0.6 and now:GetAttribute("RiseAt") ~= nil, "he gets up from where he lay", (now.HumanoidRootPart.CFrame.Position - lies).Magnitude)
	check(math.abs(hum(kai).Health / hum(kai).MaxHealth - 0.35) < 0.03, "with a third of his Health", hum(kai).Health / hum(kai).MaxHealth)
	check(Downed.marks[kai.p] == nil and m.part.Parent == nil and lying(kai, since).left == nil, "the ring and the plate are gone")
	check(saved(mina) == before + 1, "it counts among the lives Mina saved", saved(mina) - before)
	t.wait(1.6)
	check(now.HumanoidRootPart.Anchored ~= true, "on his feet, and free to go")
	falls(kai)
	m = Downed.marks[kai.p]
	if m then
		helps(m, mina)
	end
	check(hum(kai).Health > 0 and saved(mina) == before + 1, "down again, helped again: it doesn't count again", saved(mina) - before)
	t.wait(1.6)

	print("2. a blow breaks it off")
	gather(mina, kai, jun)
	falls(kai)
	m = Downed.marks[kai.p]
	t.put(mina.p, m.part.CFrame.Position + V3(3, 3, 0))
	since = t.mark()
	down(m, mina)
	t.wait(0.5)
	check(m.part:GetAttribute("Helper") ~= nil and mina.p.Character:GetAttribute("Doing") == "help", "Mina kneels beside him")
	hum(mina).Health -= hum(mina).MaxHealth * 0.1
	t.wait(0.3)
	local told = false
	for _, d in t.pushesTo(mina.p, since) do
		told = told or (type(d) == "table" and d.fx == "helpBroken")
	end
	t.wait(3)
	up(m, mina)
	t.wait(0.2)
	check(told and hum(kai).Health <= 0, "a blow: she is told, and it counts for nothing")

	print("3. the time runs out")
	check(kai.life.alive, "till then he lives")
	t.wait(28)
	check(kai.life.alive == false and Downed.marks[kai.p] == nil, "thirty seconds and nobody: what happened before happens now")
	local shown = false
	for _, d in t.pushesTo(kai.p, since) do
		shown = shown or (type(d) == "table" and d.fx == "fell")
	end
	check(shown, "and his screen says so")

	print("4. nobody near: no waiting around")
	t.put(ara.p, far)
	t.wait(0.5)
	since = t.mark()
	hum(ara).Health = hum(ara).MaxHealth
	falls(ara)
	said = lying(ara, since)
	check(ara.life.alive and Downed.marks[ara.p] == nil and said and said.left == 3 and not said.hope, "Ara is alone out there: three seconds, no ring, no button", said and said.left)
	t.wait(3.4)
	check(ara.life.alive == false, "then what happened before")

	print("5. give up")
	gather(mina, jun)
	jun.life.difficulty = "normal"
	since = t.mark()
	falls(jun)
	check(Downed.marks[jun.p] ~= nil and jun.life.alive, "Jun is down, Mina is near")
	press(jun, "giveUp")
	t.wait(0.2)
	check(jun.life.alive == false and Downed.marks[jun.p] == nil, "GIVE UP: he doesn't have to lie there")

	print("6. no blow did it: the clinic, as before")
	local call, p = h.addPlayer("Noa", 505)
	t.wait(0.2)
	call("hello", { openingFinished = true })
	for _ = 1, 100 do
		if S.sessions[p] then break end
		t.wait(0.2)
	end
	local function fresh(name: string, p_: any, call_: any): any
		local session = S.sessions[p_]
		local life = sim:newLife({ seed = 5200, difficulty = "normal" })
		life.first, life.age, life.year, life.form = name, 26, 8, "hunter_c"
		life.flags.awakened, life.flags.licensed, life.flags.class_fighter = true, true, true
		life.pending, life.queue, life.scheduled = nil, {}, {}
		life.stats.vitality = sim:maxHealthOf(life)
		life.money = 5000
		HW.state(life).mode = "normal"
		session.profile.Data.life = life
		session.openingFinished = true
		return { name = name, call = call_, p = p_, session = session, life = life }
	end
	local noa = fresh("Noa", p, call)
	t.walk(noa)
	S.HunterLive.homes.leave(noa.p)
	t.wait(0.5)
	gather(mina, noa)
	since = t.mark()
	falls(noa, false)
	said = lying(noa, since)
	check(noa.life.alive and said and string.find(said.cost, "clinic", 1, true) ~= nil, "she lies there first, and it would be the clinic", said and said.cost)
	press(noa, "giveUp")
	t.wait(0.2)
	local kind = nil
	for _, d in t.pushesTo(noa.p, since) do
		kind = kind or (type(d) == "table" and d.fx == "fell" and d.kind)
	end
	check(noa.life.alive and kind == "knockout", "she wakes up at the clinic, alive", kind)
	t.wait(8)
	check(hum(noa) and hum(noa).Health > 0, "and walks again")

	print("6b. on an island: the medics, as before")
	local function whole(w: any)
		hum(w).Health = hum(w).MaxHealth
	end
	-- (while no arc runs whoever is out there is brought home at once: so the island comes to them, for as long as
	-- they fall. The arc itself is tests/arcs_live_check's)
	local arcs = S.HunterLive.arcs
	local islandAt = arcs.islandAt
	local function onIsland(w: any)
		arcs.islandAt = function() return "jeju" end
		falls(w)
		arcs.islandAt = islandAt
	end
	gather(mina, noa)
	since = t.mark()
	onIsland(noa)
	m = Downed.marks[noa.p]
	said = lying(noa, since)
	check(m ~= nil and said and said.left == 30 and string.find(said.cost, "medics", 1, true) ~= nil, "Noa lies on the island, thirty seconds, and it would be the medics", said and said.cost)
	if m then
		helps(m, mina)
	end
	check(hum(noa).Health > 0 and noa.life.alive, "Mina gets her up")
	t.wait(1.6)
	t.put(mina.p, far)
	onIsland(noa)
	t.wait(3.4)
	check(noa.life.alive and hum(noa) and hum(noa).Health > 0, "nobody near: three seconds, and the medics bring her back to the city, alive")
	t.wait(1)

	print("6c. in a Monarch Invasion: the medics, with their own clock")
	local I = S.HunterLive.monarch
	local function inEvent(ev: any, w: any)
		local was_ = I.ev
		I.ev = ev -- (only while they fall: the rest of the event is tests/invasion_play_check's)
		falls(w)
		I.ev = was_
	end
	local ev = { state = "running", home = home }
	gather(mina, noa)
	since = t.mark()
	inEvent(ev, noa)
	m = Downed.marks[noa.p]
	said = lying(noa, since)
	check(m ~= nil and said and said.left == I.cfg.down.first and said.noGive == true, "Noa lies there for as long as the medics take, with a ring; no button to skip it", said and said.left)
	local body = noa.p.Character
	if m then
		helps(m, mina)
	end
	local up1 = noa.p.Character
	check(up1 ~= body and hum(noa).Health > 0, "Mina is faster than the medics")
	t.wait(I.cfg.down.first + 1)
	check(noa.p.Character == up1, "and they don't come for her any more")
	gather(mina, noa)
	inEvent(ev, noa)
	body = noa.p.Character
	t.wait(I.cfg.down.first + I.cfg.down.more + 0.6)
	check(noa.life.alive and noa.p.Character ~= body and hum(noa).Health > 0 and Downed.marks[noa.p] == nil, "nobody comes: the medics do, a little later than the first time, and it is no life lost")
	t.wait(1)

	print("7. an NPC Hunter of the street helps a player up")
	gather(mina, noa)
	t.put(mina.p, far)
	local at = t.rootPos(noa.p)
	local r = Npcs.responder("hunter", at + V3(5, 0, 0), at, nil, "fighter")
	r.fighter, r.rank, r.falls = true, 3, { name = "Baek" }
	r.hum.MaxHealth, r.hum.Health = 400, 400
	falls(noa)
	m = Downed.marks[noa.p]
	check(m ~= nil, "nobody but him is near: there is a ring")
	local seen = false
	for _ = 1, 60 do
		t.wait(0.25)
		seen = seen or (m ~= nil and m.part.Parent ~= nil and m.part:GetAttribute("Helper") == "Baek")
		if hum(noa).Health > 0 then
			break
		end
		r.model.PrimaryPart.CFrame = t.CFrame.new(m.part.CFrame.Position + V3(3, 3, 0))
	end
	check(seen and hum(noa).Health > 0 and noa.life.alive, "he kneels beside her, and she is up")
	t.wait(2)

	print("7b. a move that lifts the fallen, cast with its key")
	local Abilities = h.require(h.sharedRoot.Hunter.Abilities)
	local event_ = h.signalsOf[event].OnServerEvent
	-- (as it is played, and without a play of its own: the server's plain way of a heal)
	local id = nil
	for key, ab in Abilities.byId do
		if ab.revive and ab.kind == "heal" and (id == nil or key < id) then
			id = key
		end
	end
	check(id ~= nil, "there is such a move", id)
	local ab = Abilities.byId[id]
	local play = ab.play
	for _, way in { "plain", "played" } do
		ab.play = if way == "plain" then nil else play
		gather(mina, noa)
		t.wait(0.5)
		r.model.PrimaryPart.CFrame = t.CFrame.new(t.rootPos(mina.p) + V3(0, 0, 8))
		Allies.lose(r, 1e9, at)
		falls(noa)
		t.wait(0.3)
		check(r.knocked ~= nil and Downed.marks[noa.p] ~= nil, way .. ": Noa and Baek are down")
		-- (any move, as the mod menu gives one: AdminTools/Fight)
		local testing = S.testing
		S.testing = setmetatable({ try = function(p: any): any
			return if p == mina.p then ab else testing and testing.try(p) or nil
		end, mana = function(p: any): boolean
			return p == mina.p
		end }, { __index = testing or {
			struck = function(_: any, amount: number): number
				return amount
			end,
			cd = function(_: any, seconds: number): number
				return seconds
			end,
			area = function() end,
			dealt = function() end,
		} })
		local errors = #h.errors
		event_:Fire(mina.p, "skill", { slot = "G" })
		for i = 1, 40 do
			t.wait(0.25)
			if hum(noa).Health > 0 and r.knocked == nil then
				break
			end
			if way == "played" and i % 12 == 0 then
				event_:Fire(mina.p, "skill", { slot = "G" }) -- (its key again, where the play waits for one)
			end
		end
		check(hum(noa).Health > 0 and noa.life.alive, way .. ": " .. ab.name .. " gets Noa up")
		check(r.knocked == nil and r.hum.Health > 1, way .. ": and Baek")
		check(#h.errors == errors, way .. ": and nothing breaks", h.errors[#h.errors])
		S.testing = testing
		t.wait((ab.cooldown or 60) + 5) -- (till its key is ready again)
	end
	ab.play = play

	print("8. a Hunter who holds the break goes down")
	gather(mina, noa)
	Allies.hurt(r, 1e9)
	m = Downed.marks[r]
	check(r.knocked ~= nil and r.hum.Health > 0 and m ~= nil and r.model:GetAttribute("Down") == true, "knocked down, not killed: limp, with a ring")
	before = saved(mina)
	if m then
		helps(m, mina)
	end
	check(r.knocked == nil and r.hum.Health > 1 and saved(mina) == before + 1, "Mina gets him up, and it counts", saved(mina) - before)
	local thanked = false
	for _, x in h.require(h.serverRoot.HunterLive.NpcTalk).log do
		thanked = thanked or (x.when == "thanks" and string.find(x.line, "Mina", 1, true) ~= nil)
	end
	check(thanked, "he thanks her by her name")
	t.wait(1.6)
	check(r.model.PrimaryPart.Anchored ~= true, "and fights on")
	Allies.lose(r, 1e9, at)
	m = Downed.marks[r]
	check(r.knocked ~= nil and m ~= nil, "a blow that takes a whole street knocks him down too")
	t.put(mina.p, far)
	t.put(noa.p, far)
	t.wait(Allies.KNOCK_FOR + 1.5)
	check(r.hum.Health <= 0 and Downed.marks[r] == nil, "nobody came in thirty seconds: he is gone, and so is the ring")
	Npcs.removeResponder(r)

	print("9. somebody of the street")
	gather(mina, noa)
	local c, d = Npcs.civilians[1], Npcs.civilians[2]
	check(c ~= nil and d ~= nil, "people walk here", #Npcs.civilians)
	if not c or not d then
		return
	end
	before = saved(mina)
	Npcs.knockDown(c)
	m = Downed.marks[c]
	check(c.state == "down" and m ~= nil and c.model:GetAttribute("Down") == true, "a passer-by is knocked down: limp, with a ring")
	if m then
		helps(m, mina)
	end
	check(c.state == "helped" and c.model:GetAttribute("Down") == nil and saved(mina) == before + 1, "Mina helps them up, and it counts", c.state)
	Npcs.knockDown(c)
	check(c.state == "helped", "nobody knocks them down again while they get up")
	t.wait(6)
	check(c.state ~= "helped" and c.state ~= "down" and c.model.PrimaryPart.Anchored ~= true and c.hum.PlatformStand ~= true, "and they go on their way", c.state)
	Npcs.knockDown(d)
	t.wait(Npcs.CIVIL_FOR + 1.5)
	check(d.state ~= "down" and Downed.marks[d] == nil and d.model:GetAttribute("Down") == nil and d.model.PrimaryPart.Anchored ~= true, "nobody helps the other one: the paramedics do, and later they walk again", d.state)
	local clear = true
	for _, x in d.model:GetDescendants() do
		if x:IsA("BasePart") and x.Name ~= "HumanoidRootPart" and x.Name == "Torso" and x.Transparency > 0.1 then
			clear = false
		end
	end
	check(clear, "seen as well as before")

	print("10. leaving in the middle of it")
	gather(mina, noa)
	falls(noa)
	m = Downed.marks[noa.p]
	check(m ~= nil and noa.life.alive, "Noa is down")
	t.put(mina.p, m.part.CFrame.Position + V3(3, 3, 0))
	down(m, mina)
	t.wait(0.5)
	h.removePlayer(noa.p)
	t.wait(0.3)
	check(noa.life.alive == false, "her connection goes: it is on the record, so nobody gets out of it by leaving")
	check(Downed.marks[noa.p] == nil and mina.p.Character:GetAttribute("Doing") == nil, "no ring stays, and Mina stands")
	local left = 0
	for _ in Downed.marks do left += 1 end
	for _ in Downed.out do left += 1 end
	check(left == 0, "nobody is left lying anywhere", left)
end)
