--[[
	GOING IN TOGETHER (BitLeveling): Hunters who walk a Gate together each keep their own way
	through it, and a Hunter under the Gate's rank can be carried (Engine/Carry; server/HunterLive/
	Dungeon's GOING IN TOGETHER; server/Battles; server/HunterLive/Progress):
	  1. the carry rules, rank by rank: a share of what the Gate pays, loot at your own rank's worth,
	     blows that bite less, a cap a day, and always less than the same Gate at your own rank
	     would pay you; nobody is carried without someone who holds the rank
	  2. the real server (tests/harness, opts.live) with four Hunters walking one B-rank Gate:
	       - the invite: a crewmate under the rank is told they'd be carried (reduced rewards)
	         and comes in only once they say yes; who is carried, tagged on the body
	       - each keeps their own: their class bar, their potions, their view (the team, their
	         own tag)
	       - the fork: it stays open, the party splits, each side fights its own, and the room
	         is done only when both sides are
	       - personal loot: everyone opens each chest for themselves; a crystal stays till each
	         has had theirs; a carried Hunter's is worth their own rank's
	       - one is down: a teammate holds the prompt and they're up; nobody is put out
	       - one leaves with what they got, gets their own results, and the others fight on
	       - the end: the carried Hunter's share of the XP and no Hunter Level from it; the
	         carriers' bonus (a token, XP, a line on the record); each Hunter's results
		lune run tests/group_dungeon_check
	Exit code 1 on any failure.
]]

local process = require("@lune/process")
process.env.LIFESIM_PACK = "BitLeveling"
local Harness = require("./harness")

local failures = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and detail ~= nil then ": " .. tostring(detail) else ""))
	if not ok then
		failures += 1
	end
end

local h = Harness.boot({ name = "pc", width = 1280, height = 720, inset = 36, touch = false, keyboard = true, mouse = true, gamepad = false }, { seed = 17, live = true })
local Carry = h.require(h.sharedRoot.Engine.Carry)
local Progression = h.require(h.sharedRoot.Hunter.Progression)
local XP = Progression.XP

-- ── 1. the rules ────────────────────────────────────────────────────────────────
print("1. the carry rules, rank by rank")
;(function()
	local below, cheaper, lootOk, dmgOk, wordsOk, falling = true, true, true, true, true, true
	for own = 1, 5 do
		local last = 1
		for gate = own + 1, 6 do
			local share = Carry.share(own, gate)
			if not (share > 0 and share < 1) then
				below = false
			end
			if share > last then
				falling = false
			end
			last = share
			-- what being carried pays is always less than the same work at your own rank. (What they keep of XP is
			-- Progression.carried since D- and C-rank Gates pay so differently: the share alone was too much there)
			local gateXp = XP.gate[gate] * Progression.carried(own, gate, share, "gate")
			local bossXp = XP.kill[gate] * Progression.carried(own, gate, share, "boss")
			local killXp = XP.kill[gate] * XP.dungeonKill[gate] * Progression.carried(own, gate, share, "kill")
			if gateXp >= XP.gate[own] or bossXp >= XP.kill[own] or killXp >= XP.kill[own] * XP.dungeonKill[own] then
				cheaper = false
			end
			if Carry.lootRank(own, gate) ~= own or Carry.LOOT >= 1 then
				lootOk = false
			end
			if not (Carry.dmg(own, gate) < 1) then
				dmgOk = false
			end
			local w = Carry.words(own, gate, "Hana")
			if not (string.find(w, "You'll be carried by Hana: reduced rewards", 1, true) and string.find(w, tostring(math.floor(share * 100 + 0.5)) .. "%", 1, true)) then
				wordsOk = false
			end
		end
	end
	check(below and falling, "a carried Hunter keeps a share (under 1), smaller the further over them the Gate is")
	check(cheaper, "being carried always pays less Hunter XP than a Gate at your own rank (the Gate's, a kill's)")
	check(lootOk, string.format("loot is worth your own rank's, times %.2f", Carry.LOOT))
	check(dmgOk and Carry.CAP > 0 and Carry.CAP < 1 and Carry.AGGRO > 1, "your own blows bite less; no blow takes more than a share of your Health; monsters look past you")
	check(wordsOk, "the invite's words: \"You'll be carried: reduced rewards\", and the share")
	check(Carry.share(4, 4) == 1 and Carry.share(5, 4) == 1 and Carry.gap(4, 4) == 0, "nobody is carried at or under their own rank")
	check(Carry.party({ a = 1, b = 3 }, 4) == nil, "nobody is carried when nobody holds the Gate's rank")
	local p = Carry.party({ a = 1, b = 4, c = 3 }, 4)
	check(p and p.a == Carry.share(1, 4) and p.c == Carry.share(3, 4) and p.b == nil, "a party with someone of the rank: everyone under it is carried, the carrier isn't")
	local caps = true
	for r = 1, 6 do
		if not (Carry.dayCap(r) > 0 and Carry.dayCap(r) < XP.gate[6] * 4) then
			caps = false
		end
	end
	check(caps, "a cap a day on Hunter XP from being carried, by your own rank")
end)()

-- ── 2. live ─────────────────────────────────────────────────────────────────────
-- (the city kept quiet: no crowds, cars, weather, events or opening; the Gate is what's tested)
local hl = h.Config.hunterLive
hl.civilians = 0
hl.traffic = false
hl.cityLife = false
hl.opening = false
hl.firstDelay = 1e9
hl.events = { enabled = false }
local Live = h.require(h.serverRoot.HunterLive)
local S: any = nil
do
	local install = Live.install
	Live.install = function(s, ...)
		S = s
		return install(s, ...)
	end
end
local DB = h.require(h.serverRoot.HunterLive.DungeonBuilder)
-- (the owner's game counts down on the way in and pauses before each room wakes; these checks
-- walk the rooms on a test clock, so the waits are taken out here, as in tests/walked_check)
do
	local Dungeon = h.require(h.serverRoot.HunterLive.Dungeon)
	Dungeon.TUNING.ENTRY_WAIT, Dungeon.TUNING.APPROACH_WAIT = 0, 0
end
local roblox = h.roblox
local Vector3, CFrame = roblox.Vector3, roblox.CFrame
local wait = Harness.task.wait

local function pushesTo(player: any, since: number?): { any }
	local out = {}
	for i = (since or 0) + 1, #h.pushes do
		local e = h.pushes[i]
		if e.player == player then
			table.insert(out, e.payload)
		end
	end
	return out
end
local function fxTo(player: any, kind: string, since: number?): { any }
	local out = {}
	for _, d in pushesTo(player, since) do
		if type(d) == "table" and d.fx == kind then
			table.insert(out, d)
		end
	end
	return out
end
local function lastView(player: any): any
	local list = pushesTo(player)
	for i = #list, 1, -1 do
		if type(list[i]) == "table" and type(list[i].dungeon) == "table" then
			return list[i].dungeon
		end
	end
	return nil
end
local function findText(t: any, needle: string, depth: number?): boolean
	if type(t) == "string" then
		return string.find(t, needle, 1, true) ~= nil
	end
	if type(t) ~= "table" or (depth or 0) > 8 then
		return false
	end
	for _, v in t do
		if findText(v, needle, (depth or 0) + 1) then
			return true
		end
	end
	return false
end

local function driver()
	h.require(h.serverRoot).start()
	check(S ~= nil and S.HunterLive ~= nil and S.HunterLive.dungeons ~= nil, "the live city stands up (opts.live), with its Gates")
	if not (S and S.HunterLive and S.HunterLive.dungeons) then
		return
	end
	local D = S.HunterLive.dungeons
	D.forceGoal = "clear" -- (this check is about the group; the goals: tests/gate_goals_check)
	local sim, HW = S.sim, S.Engine.HunterWorld
	local G = D.group

	-- four Hunters: two of the Gate's rank (B), a C-rank and an E-rank
	local RANKS = { "e", "d", "c", "b", "a", "s" }
	local who = {}
	for i, spec in { { "Hana", 501, 4, "fighter" }, { "Jun", 502, 4, "healer" }, { "Ari", 503, 1, "mage" }, { "Tae", 504, 3, "tanker" } } do
		local call, p = h.addPlayer(spec[1], spec[2])
		wait(0.2)
		-- (the client says hello once its opening is over or skipped: the server waits for it)
		call("hello", { openingFinished = true })
		local session = S.sessions[p]
		local life = sim:newLife({ seed = 4100 + i, difficulty = "normal" })
		life.first = spec[1]
		life.age, life.year, life.form = 26, 8, "hunter_" .. RANKS[spec[3]]
		life.flags.awakened, life.flags.licensed = true, true
		life.flags["class_" .. spec[4]] = true
		life.pending, life.queue, life.scheduled = nil, {}, {}
		for _, key in { "strength", "agility", "intelligence", "willpower", "charisma" } do
			life.stats[key] = math.floor(sim:statCap(life, key) * 0.5)
		end
		life.stats.vitality = sim:maxHealthOf(life)
		HW.state(life).mode = "normal"
		session.profile.Data.life = life
		who[i] = { name = spec[1], call = call, p = p, session = session, life = life, rank = spec[3], class = spec[4] }
	end
	local hana, jun, ari, tae = who[1], who[2], who[3], who[4]
	check(HW.playerRank(sim, ari.life) == 1 and HW.playerRank(sim, hana.life) == 4, "the Hunters' ranks (B, B, E, C)")

	print("2. four Hunters, one B-rank Gate")
	-- a crew
	for k = 2, 4 do
		hana.call("crewInvite", { userId = who[k].p.UserId })
		local r = who[k].call("crewRespond", { userId = hana.p.UserId, accept = true })
		check(r and r.ok ~= false, who[k].name .. " joins Hana's crew", r and r.error)
	end
	-- the raid: a B-rank Gate, laid out with a fork
	local layoutFor = DB.layoutFor
	DB.layoutFor = function()
		return "branch"
	end
	local life = hana.life
	local cfg = HW.config(S.Content)
	local _, mode = HW.modeOf(sim, life)
	local inc = HW.spawn(life, { cfg = cfg, mode = mode, year = life.year, district = sim:districtDef(life), districtId = life.district, minRank = 4 })
	inc.n = (HW.state(life).serial or 0) + 1
	inc.rank, inc.readRank = 4, 4
	HW.queueCard(sim, life, "hw_raid_B", inc, "raider")
	sim:advance(life, sim.newReport())
	local go = nil
	for i, c in sim.eventsById.hw_raid_B.choices do
		if c.go then
			go = i
		end
	end
	local n0 = #h.pushes
	local r0 = hana.call("choose", { index = go })
	DB.layoutFor = layoutFor
	check(r0 and r0.ok and r0.dungeon, "Hana takes the raid, and walks into its Gate", r0 and r0.error)
	wait(0.5)
	local inst = D.of(hana.p)
	check(inst ~= nil and inst.rank == 4 and inst.raid, "a B-rank raid, walked")
	if not inst then
		return
	end
	-- the invites
	local inviteOf = {}
	for k = 2, 4 do
		for _, d in pushesTo(who[k].p, n0) do
			if type(d) == "table" and d.battleInvite then
				inviteOf[k] = d.battleInvite
			end
		end
	end
	check(inviteOf[2] and inviteOf[2].carry == nil, "Jun (B-rank) is invited as ever")
	check(inviteOf[3] and inviteOf[3].carry and string.find(tostring(inviteOf[3].carry.words), "You'll be carried", 1, true) and string.find(tostring(inviteOf[3].carry.words), "reduced rewards", 1, true), "Ari (E-rank) is told: \"You'll be carried: reduced rewards\"", inviteOf[3] and inviteOf[3].carry and inviteOf[3].carry.words)
	-- going in
	local rj = jun.call("battleJoin", { host = hana.p.UserId })
	check(rj and rj.ok and rj.dungeon, "Jun goes in after her", rj and rj.error)
	local ra = ari.call("battleJoin", { host = hana.p.UserId })
	check(ra and ra.ok == false and ra.needCarry and string.find(tostring(ra.error), "reduced rewards", 1, true), "Ari isn't let in till they say yes to being carried", ra and ra.error)
	ra = ari.call("battleJoin", { host = hana.p.UserId, carried = true })
	check(ra and ra.ok and ra.dungeon and string.find(tostring(ra.toast), "carrying you", 1, true), "...and once they do, they go in carried", ra and (ra.error or ra.toast))
	local rt = tae.call("battleJoin", { host = hana.p.UserId, carried = true })
	check(rt and rt.ok and rt.dungeon, "Tae (C-rank) goes in carried too", rt and rt.error)
	wait(0.5)
	check(D.of(jun.p) == inst and D.of(ari.p) == inst and D.of(tae.p) == inst and G.isGroup(inst), "the four of them are in the one Gate")
	local ca, ct = inst.carried and inst.carried[ari.p], inst.carried and inst.carried[tae.p]
	check(ca and ca.share == Carry.share(1, 4) and ct and ct.share == Carry.share(3, 4) and not inst.carried[hana.p] and not inst.carried[jun.p], string.format("Ari and Tae are carried (they keep %d%% and %d%%); Hana and Jun carry them", math.floor(Carry.share(1, 4) * 100), math.floor(Carry.share(3, 4) * 100)))
	check(ari.p.Character and ari.p.Character:GetAttribute("Carried") == 3 and hana.p.Character:GetAttribute("Carried") == nil, "the tag on the body (monsters look past it; the HUD shows it)")
	check(#fxTo(ari.p, "carried") >= 1 and findText(fxTo(ari.p, "carried"), "reduced rewards"), "Ari is told, once inside, that they're carried")
	local Prog = S.HunterLive.progress

	-- (moving and fighting, by hand: a body is put where it goes, a monster put down)
	local function put(p: any, at: any)
		local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if root then
			root.CFrame = CFrame.new(at)
		end
	end
	local function into(p: any, layout: any, dx: number?)
		put(p, layout.center + Vector3.new(dx or 0, 3, 0))
	end
	local function killAll(list: any)
		for _, m in list or {} do
			if D.hpOf(m) > 0 then
				m.hum.Health = 0
			end
		end
	end
	local function aliveIn(list: any): number
		local n = 0
		for _, m in list or {} do
			if D.hpOf(m) > 0 then
				n += 1
			end
		end
		return n
	end
	local function clearRoom(index: number, players: { any }): boolean
		local room = inst.rooms[index]
		for _ = 1, 500 do
			if room.state == "cleared" or inst.done then
				return true
			end
			for k, w in players do
				into(w.p, room.layout, (k - 2) * 3)
			end
			killAll(room.monsters)
			if room.side then
				killAll(room.side.monsters)
			end
			wait(0.5)
		end
		return room.state == "cleared"
	end

	print("3. each keeps their own")
	;(function()
		local own = true
		for _, w in who do
			local bar = S.handlers.hwSkillBar(w.p, w.session, nil)
			if not (bar and bar.bar and bar.bar.class == w.class and w.p.Character:GetAttribute("Class") == w.class) then
				own = false
			end
		end
		check(own, "each Hunter's own class and skill bar, in the one Gate (fighter, healer, mage, tanker)")
		local hum = jun.p.Character:FindFirstChildOfClass("Humanoid")
		hum.Health = hum.MaxHealth * 0.5
		local before = hana.p.Character:GetAttribute("Potions")
		local drank = D.potion(jun.p)
		check(drank and jun.p.Character:GetAttribute("Potions") == before - 1 and hana.p.Character:GetAttribute("Potions") == before, "a potion drunk is the drinker's own (the others keep theirs)")
		local v = lastView(ari.p)
		local vh = lastView(hana.p)
		local mine = 0
		for _, t in (v and v.team) or {} do
			if t.me then
				mine += 1
				check(t.userId == ari.p.UserId and t.carried == 3, "Ari's view: the team, Ari marked as themself and carried")
			end
		end
		check(v and #v.team == 4 and mine == 1 and v.carried and v.carried.share == 25 and vh and vh.carried == nil, "each view is its own: the team's Health, and the carried tag only for whoever is carried")
	end)()

	-- the halls up to the fork
	local f = nil
	for i, room in inst.rooms do
		if room.alt and not f then
			f = i
		end
	end
	check(f ~= nil, "the Gate is laid out with a fork", inst.layoutKind)
	if not f then
		return
	end
	local okWalk = true
	for i = 1, f - 1 do
		if not clearRoom(i, who) then
			okWalk = false
		end
	end
	check(okWalk and inst.at == f, string.format("the four of them clear the halls up to the fork (room %d)", f), inst.at)

	print("4. the fork: the party splits")
	;(function()
		local room = inst.rooms[f]
		local main, alt = room.layout, room.alt
		local n1 = #h.pushes
		into(hana.p, main, -3)
		into(ari.p, main, 3)
		wait(0.8)
		local open = fxTo(jun.p, "fork", n1)
		check(room.split and room.split.open and room.state == "active" and open[1] and open[1].left == 15, "walking into one side, the other stays open (15 seconds), and everyone is told", room.split and room.split.open)
		local vj = lastView(jun.p)
		check(vj and vj.fork and vj.fork.open and vj.fork.left > 0, "the HUD shows the fork left open, counting down")
		into(jun.p, alt, -3)
		into(tae.p, alt, 3)
		wait(0.8)
		local side = room.side
		check(side and side.state == "active" and side.who[jun.p] and side.who[tae.p] and not side.who[hana.p] and aliveIn(side.monsters) > 0, "Jun and Tae take the other side: it wakes with its own monsters", side and side.state)
		check(#fxTo(hana.p, "fork", n1) >= 2 and findText(fxTo(hana.p, "story", n1), "The party splits"), "the split is told to everyone")
		vj = lastView(jun.p)
		local vh = lastView(hana.p)
		check(vj and vj.fork and vj.fork.split and vj.fork.mine and vj.room and vj.room.left == aliveIn(side.monsters) and vh and vh.room and vh.room.left == aliveIn(room.monsters), "each side sees its own room: its own monsters left")
		-- this side cleared: the room waits for the other
		for _ = 1, 300 do
			if aliveIn(room.monsters) == 0 and not room.dropping and (room.wave or 1) >= #(room.waves or {}) and not (room.restUntil and os.clock() < room.restUntil) then
				break
			end
			into(hana.p, main, -3)
			into(ari.p, main, 3)
			into(jun.p, alt, -3)
			into(tae.p, alt, 3)
			killAll(room.monsters)
			wait(0.5)
		end
		wait(1)
		check(room.state == "active" and inst.at == f and side.state == "active", "one side cleared: the room isn't done while the other still fights")
		check(findText(fxTo(hana.p, "story", n1), "The others are still fighting"), "...and the side that's done is told to wait or go and help")
		for _ = 1, 300 do
			if side.state == "cleared" then
				break
			end
			into(jun.p, alt, -3)
			into(tae.p, alt, 3)
			killAll(side.monsters)
			wait(0.5)
		end
		wait(1)
		check(side.state == "cleared" and side.door == nil and room.state == "cleared" and inst.at == f + 1, "the other side cleared: its way on opens, and the fork is done", side.state)
		check(findText(fxTo(jun.p, "story", n1), "Your side is clear"), "the side that finished last is told it's clear")
	end)()

	print("5. personal loot")
	;(function()
		local room = inst.rooms[f]
		local at, floorY = room.layout.center, room.layout.floorY
		for k, w in who do
			put(w.p, at + Vector3.new((k - 2) * 2, 3, 2))
		end
		local chest = D.spawnChest(inst, at, floorY, false)
		local n1 = #h.pushes
		local opened = true
		for _, w in who do
			if not D.openChest(chest, w.p) then
				opened = false
			end
		end
		check(opened and not D.openChest(chest, hana.p), "everyone opens the chest for themselves (once each)")
		for _, w in who do
			local got = {}
			for _, d in pushesTo(w.p, n1) do
				if type(d) == "table" and d.opened then
					table.insert(got, d.opened)
				end
			end
			check(#got == 1 and got[1].money > 0 and got[1].crystals > 0 and type(got[1].title) == "string", "one pop-up each, with money and crystals: " .. w.p.Name, #got)
		end
		local payOf = {}
		local alone = true
		for k, w in who do
			local l = fxTo(w.p, "loot", n1)
			payOf[k] = l[1] and l[1].pay
			if #l ~= 1 then
				alone = false
			end
		end
		check(alone and #fxTo(hana.p, "chest", n1) == 0, "each is told what they found, and nobody else is")
		local opener = tostring(chest.model:GetAttribute("OpenedBy"))
		check(string.find(opener, ",501,", 1, true) and string.find(opener, ",504,", 1, true), "the chest remembers who opened it (the client hides it from them alone)", opener)
		check(payOf[1] == 8 and payOf[2] == 8 and payOf[3] == math.max(1, math.floor(1 * Carry.LOOT + 0.5)) and payOf[4] == math.floor(4 * Carry.LOOT + 0.5), string.format("a carried Hunter's chest is their own rank's (B %s, E %s, C %s)", tostring(payOf[1]), tostring(payOf[3]), tostring(payOf[4])))
		-- a crystal: there for each of them
		local c = S.HunterLive.crystals.drop(at + Vector3.new(0, 0, 2), 4, floorY, inst.id)
		check(c and c:GetAttribute("Dungeon") == inst.id, "a crystal that falls in the Gate knows its Gate")
		c:SetAttribute("Rank", 4) -- (its rank is rolled as it falls, and high ones are rare: Hunter/Drops)
		local n2 = #h.pushes
		S.HunterLive.crystals.pickUp(hana.p, c)
		local first = fxTo(hana.p, "loot", n2)
		check(c.Parent ~= nil and first[1] and first[1].what == "crystal", "Hana takes hers; it's still there for the others", c.Parent)
		S.HunterLive.crystals.pickUp(hana.p, c)
		check(#fxTo(hana.p, "loot", n2) == 1, "...and she can't take it twice")
		S.HunterLive.crystals.pickUp(jun.p, c)
		S.HunterLive.crystals.pickUp(ari.p, c)
		check(c.Parent ~= nil, "still there till the last of them has had theirs")
		S.HunterLive.crystals.pickUp(tae.p, c)
		local ariPay = fxTo(ari.p, "loot", n2)[1]
		check(c.Parent == nil and ariPay and ariPay.pay < first[1].pay, string.format("then it's gone; Ari's (carried) was worth less (%s against %s)", tostring(ariPay and ariPay.pay), tostring(first[1].pay)))
		local rec = inst.recs[hana.p]
		check(rec.chests == 1 and rec.crystals == 1 and rec.money >= 8, "each Hunter's own record of what they found")
	end)()

	print("6. carried: protected, and their own blows")
	;(function()
		local maxHp = 1000
		check(D.shieldCarried(ari.p, 5000, maxHp) == maxHp * Carry.CAP and D.shieldCarried(hana.p, 5000, maxHp) == 5000, string.format("no one blow takes more than %d%% of a carried Hunter's Health (a carrier's, as ever)", Carry.CAP * 100))
		local m = { dungeon = inst.id }
		check(D.carryDmgOf(ari.life, m) == Carry.dmg(1, 4) and D.carryDmgOf(hana.life, m) == 1, "a carried Hunter's own blows are worth less in there")
		local Npcs = h.require(h.serverRoot.HunterLive.Npcs)
		check(Npcs.CARRIED_AGGRO == Carry.AGGRO, "monsters look past a carried Hunter (they count as further off)")
		local st = Prog.stateOf(ari.session)
		local xp0 = st.xp
		local got = Prog.grant(ari.p, ari.session, 40, "kill")
		-- (never as much as at their own rank: a B-rank Gate's kill is worth seventeen of an E-rank's)
		check(got == math.floor(40 * Progression.carried(1, 4, Carry.share(1, 4), "kill") + 0.5) and got >= 1 and st.xp == xp0 + got, string.format("a carried Hunter's XP is their share (%d of 40)", got))
		-- (right under the next Hunter Level: nothing they get in here takes them over it)
		st.xp = Progression.totalFor(Progression.levelOf(st.xp) + 1) - 3
	end)()

	print("7. down, and helped up")
	;(function()
		local n1 = #h.pushes
		local hum = jun.p.Character:FindFirstChildOfClass("Humanoid")
		hum.Health = 0
		D.onDown(jun.p)
		local mark = inst.marks and inst.marks[jun.p]
		local prompt = mark and mark:FindFirstChildOfClass("ProximityPrompt")
		check(inst.players[jun.p] == "down" and D.of(jun.p) == inst and not inst.done, "Jun is down: still in there, nobody put out, the others fight on")
		check(prompt and prompt.ActionText == "Help up" and prompt.HoldDuration == 3, "where Jun fell, a prompt to hold: Help up (3 seconds)")
		check(#fxTo(hana.p, "down", n1) == 1 and findText(fxTo(hana.p, "story", n1), "help them up"), "the others are told where")
		local vj = lastView(jun.p)
		check(vj and vj.down and string.find(tostring(vj.objective), "help you up", 1, true) and string.find(tostring(vj.objective), "life ends", 1, true), "Jun's HUD: down, a teammate can help them up in time, or the life ends", vj and vj.objective)
		-- (as the engine does it: the button goes down, it is held for as long as it takes, then it counts. Firing
		-- only the last of the three is what a cheater's program does, and the server no longer takes it)
		local sig = prompt and h.signalsOf[prompt] and h.signalsOf[prompt].Triggered
		if sig then
			sig:Fire(hana.p)
			check(inst.players[jun.p] == "down", "a prompt that was never held helps nobody up")
			hana.p.Character:PivotTo(CFrame.new(mark.CFrame.Position + Vector3.new(3, 3, 0)))
			local held = h.signalsOf[prompt].PromptButtonHoldBegan
			if held then
				held:Fire(hana.p)
			end
			wait(prompt.HoldDuration + 0.1)
			sig:Fire(hana.p)
		end
		wait(0.5)
		local h2 = jun.p.Character and jun.p.Character:FindFirstChildOfClass("Humanoid")
		check(inst.players[jun.p] == "in" and h2 and h2.Health > 0 and math.abs(h2.Health - h2.MaxHealth * 0.35) < 1, "Hana holds it: Jun is back on their feet, a share of their Health", h2 and h2.Health)
		check(inst.recs[hana.p].revives == 1 and inst.marks[jun.p] == nil and #fxTo(jun.p, "revived", n1) == 1, "the help is on Hana's record; the mark is gone")
	end)()

	print("8. one leaves, the others fight on")
	local taeMoney = 0
	;(function()
		local n1 = #h.pushes
		taeMoney = tae.life.money
		D.leave(tae.p)
		check(inst.players[tae.p] == "fled" and not inst.done and #(function()
			local out = {}
			for p, st in inst.players do
				if st == "in" then
					table.insert(out, p)
				end
			end
			return out
		end)() == 3, "Tae pulls out alone; the Gate goes on for the other three")
		local res = fxTo(tae.p, "groupResults", n1)[1]
		check(res and #res.results == 4 and (function()
			for _, r in res.results do
				if r.me and r.userId == tae.p.UserId and r.chests == 1 and r.carried == 50 then
					return true
				end
			end
			return false
		end)(), "Tae gets their own results to take with them (what they found, that they were carried)")
		check(tae.life.money >= taeMoney, "and keeps what they got")
		check(findText(fxTo(hana.p, "story", n1), "pulled out"), "the others are told")
		local n2 = #h.pushes
		wait(1.5)
		local after = 0
		for _, d in pushesTo(tae.p, n2) do
			if type(d) == "table" and type(d.dungeon) == "table" then
				after += 1
			end
		end
		check(after == 0, "and Tae, outside, isn't sent the Gate's view any more")
	end)()

	print("9. the end")
	;(function()
		local three = { hana, jun, ari }
		local won0: any = {}
		for _, w in { hana, jun, ari, tae } do
			local c = HW.state(w.life).counts
			won0[w] = c.won or c.raids or 0
		end
		D.dealt(hana.p, 1200, true)
		D.dealt(jun.p, 300, false)
		D.dealt(ari.p, 50, true)
		local hana0 = Prog.stateOf(hana.session).xp
		local ariSt = Prog.stateOf(ari.session)
		local ariLevel = Progression.levelOf(ariSt.xp)
		-- (Jun owes the bank; and his body is worn, so there is a word for him on the way home)
		local loops = sim.pack.lifeLoops
		local jl = loops.join(sim, jun.life)
		jl.debt, jl.bar.body, jl.last.gate = 90000, 20, nil
		local n1 = #h.pushes
		local ok = true
		for i = f + 1, #inst.rooms do
			if not clearRoom(i, three) then
				ok = false
				break
			end
		end
		wait(1)
		check(ok and inst.done and inst.state == "won", "the three of them clear the rest of it, and its boss", inst.state)
		check(Progression.levelOf(ariSt.xp) == ariLevel and ariSt.xp < Progression.totalFor(ariLevel + 1), "Ari (carried) gets no Hunter Level from it", ariSt.xp)
		local hc = ari.session.profile.Data.hlCarry
		check(type(hc) == "table" and hc.xp > 0 and hc.xp <= Carry.dayCap(1), string.format("what Ari got carried counts against the day's cap (%s of %d)", tostring(hc and hc.xp), Carry.dayCap(1)))
		check(findText(pushesTo(ari.p, n1), "You were carried through it"), "the raid's pay on Ari's life is the carried share, and says so")
		local vh = lastView(hana.p)
		local byId = {}
		for _, r in (vh and vh.results) or {} do
			byId[r.userId] = r
		end
		local rh, ra2, rt = byId[501], byId[503], byId[504]
		check(vh and #vh.results == 4 and rh and rh.me and rh.dealt >= 1200 and rh.kills >= 1 and byId[502].dealt >= 300, "the end: each Hunter's own results (kills, damage, loot, XP)")
		local vj, va = lastView(jun.p), lastView(ari.p)
		check(vj and vj.loan and vj.loan.n > 0 and vj.loan.left == jl.debt and vj.loan.n + vj.loan.left == 90000, "Jun's results say what the bank took of the pay and what's left", vj and vj.loan and (vj.loan.n .. "/" .. vj.loan.left))
		check(vh and vh.loan == nil and va and va.loan == nil and not findText(pushesTo(hana.p, n1), "bank takes"), "and nobody else in the party sees it")
		local words = {}
		for _, w in { hana, jun, ari } do
			for _, d in pushesTo(w.p, n1) do
				if type(d) == "table" and type(d.notice) == "table" and d.notice.key == "homeWord" then
					words[w] = (words[w] or 0) + (if d.notice.level == "small" then 1 else 9)
				end
			end
		end
		check(words[jun] == 1 and (words[hana] or 0) <= 1 and (words[ari] or 0) <= 1, "the word from home is a small notice, once, to the one it's for")
		check(ra2 and ra2.carried == 25 and rt and rt.state == "fled" and rt.carried == 50, "who was carried, and who pulled out, on the results")
		check(rh and rh.bonus and rh.bonus.money == Carry.TOKEN[4] and rh.bonus.carried == 1 and (rh.bonus.xp or 0) > 0, string.format("Hana carried Ari through: a token (%s million won), XP (%s)", tostring(rh and rh.bonus and rh.bonus.money), tostring(rh and rh.bonus and rh.bonus.xp)))
		check(Prog.stateOf(hana.session).xp > hana0 and (Prog.stateOf(hana.session).stats.carries or 0) == 1 and (HW.state(hana.life).counts.carries or 0) == 1, "...and the carry on her Hunter Record")
		check(rh and rh.xp > 0 and ra2 and ra2.xp > 0 and ra2.xp < rh.xp, "Ari's XP from it is under Hana's")
		check(byId[502].bonus and byId[502].bonus.money == Carry.TOKEN[4], "Jun, of the rank too, gets the carry bonus as well")
		check((Prog.stateOf(ari.session).stats.gates or 0) == 0 and (Prog.stateOf(hana.session).stats.gates or 0) >= 1, "a carried Hunter's Gate isn't a Gate on their record")
		-- the life's own record (Engine/HunterWorld.walkedWith): Hana answered the call, and it counts
		-- toward the next rank of whoever fought in it with her
		local function lastOf(w: any): any
			local gw = w.life.gw
			return gw and gw.history[#gw.history] or {}, gw and gw.counts or {}
		end
		local hl, hcounts = lastOf(hana)
		local jh, jc = lastOf(jun)
		local ah, ac = lastOf(ari)
		local th, tc = lastOf(tae)
		check(hl.won == true and hcounts.won == won0[hana] + 1 and jh.with == hana.life.first and jh.won == true and jh.ev == hl.ev and jc.won == won0[jun] + 1, "Jun came along: it's on his record as Hana's Gate, and counts toward his next rank", string.format("%s %s %s", tostring(jh.with), tostring(jc.won), tostring(won0[jun])))
		check(ah.carried == true and ah.with == hana.life.first and (ac.won or 0) == won0[ari] and ac.raids > 0, "Ari was carried, three ranks over: a line on the record, no more", string.format("%s %s", tostring(ah.carried), tostring(ac.won)))
		check(th.with == hana.life.first and th.won == false and (tc.won or 0) == won0[tae], "Tae pulled out: it doesn't count", tostring(th.won))
		-- and the letter for the next rank comes to somebody who only ever went along
		local al = ari.life
		HW.state(al).counts.won = 2
		al.stats.strength = 60
		al.flags.hw_reassess_waiting = nil
		HW.walkedWith(sim, al, hana.life, { id = "hw_raid_x" }, { rank = 1, readRank = 1, place = "a car park", city = "Seoul", n = 1 }, true, sim.newReport())
		check(HW.state(al).counts.won == 3 and al.flags.hw_reassess_waiting == true and (al.pending == "aw_reassess_D" or al.queue[1] == "aw_reassess_D"), "three Gates in a friend's party, and the Association writes to you as well", string.format("%s %s", tostring(HW.state(al).counts.won), tostring(al.queue[1])))
	end)()
end

Harness.run(driver, h, nil, 3000)
for _, e in h.errors do
	print("  (harness) " .. tostring(e))
end
print(if failures == 0 then "group_dungeon_check: all ok" else string.format("group_dungeon_check: %d FAILED", failures))
if failures > 0 then
	process.exit(1)
end
