--[[
	FIGHT TESTING (the mod menu, server): foes and bosses by name, a dummy that counts, and the
	switches (never die, free MP...). Only an admin's own body is ever switched, and every switch
	ends when they leave the server, press "Put my life back" or turn it off.

	The city's fighting code (server/HunterLive/init) asks S.testing, which is nil unless a tester
	has something on:
		testing.struck(victim, amount, humanoid) -> amount     a blow about to land on a player
		testing.mana(player) -> boolean                        MP stays full
		testing.cd(player, seconds) -> seconds                 a move's rest
		testing.dealt(m, amount, userId, crit)                 a blow that landed on a foe
		testing.area(kind, a, b, c)                            the ground a move looked at

		F = Fight.new(env)      env = { S, sim, Content, mod, rootOf, clearBusy }
			F.ops.<op>(who, payload) -> error?, words?, data?
			F.off(player)       everything of theirs ends
			F.state(player)     what is on, for the menu
]]

local Fight = {}

Fight.SWITCH = {
	{ id = "never", name = "Never die", sub = "Blows still land. The last one doesn't." },
	{ id = "mana", name = "Free MP", sub = "It stays full." },
	{ id = "quick", name = "No waiting", sub = "Moves are ready again at once." },
	{ id = "frozen", name = "Freeze foes", sub = "Everything near you stands still." },
	{ id = "boxes", name = "Show where moves hit", sub = "The ground each move checks, for a moment." },
}
Fight.MOST = 30 -- (test foes out at once, for one admin)
Fight.NEAR = 150
local DUMMY_HP = 1e8

function Fight.new(env: any): any
	local S, mod = env.S, env.mod
	local F: any = { ops = {} }
	local ops = F.ops
	local on: { [Player]: { [string]: boolean } } = {}
	local foes: { [Player]: { any } } = {}
	local lastFoes: { [Player]: any } = {}
	local lastBoss: { [Player]: string } = {}
	local dummies: { [any]: any } = {} -- m -> { owner, hits = { {t, n} }, best, total, sent }
	local running = false

	local function live(): any
		return S.HunterLive
	end
	local function say(player: Player, msg: any)
		local HL = live()
		if HL and HL.admin and player.Parent then
			HL.admin.fire(player, { test = msg })
		end
	end
	local function hpOf(m: any): number
		return if m and m.hum and m.hum.Parent then m.hum.Health else 0
	end
	local function posOf(m: any): Vector3?
		local r = m.model and m.model.PrimaryPart
		return r and r.Position
	end

	local function near(player: Player): { any }
		local HL = live()
		local out = {}
		local ch, root = env.rootOf(player)
		if not (HL and root) then
			return out
		end
		local room = ch:GetAttribute("Dungeon")
		for _, m in HL.npcs.monsters do
			local p = posOf(m)
			if p and hpOf(m) > 0 and m.dungeon == room and (room ~= nil or (p - root.Position).Magnitude < Fight.NEAR) then
				table.insert(out, m)
			end
		end
		return out
	end

	-- ── the switches, while the city asks ──
	local function has(player: any, id: string): boolean
		local o = on[player]
		return o ~= nil and o[id] == true
	end
	local function thaw(m: any)
		if m.testFrozen then
			m.testFrozen = nil
			m.busyUntil = 0
			if m.hum.Parent then
				m.hum.WalkSpeed = m.baseSpeed or m.def.speed
			end
		end
	end
	local testing = {}
	local trying: { [any]: any } = {} -- the one move a tester is casting this moment
	function testing.try(player: Player): any
		return trying[player]
	end
	function testing.struck(victim: Player, amount: number, h: Humanoid): number
		if has(victim, "never") and amount >= h.Health - 1 then
			return math.max(0, h.Health - 1)
		end
		return amount
	end
	function testing.mana(player: Player): boolean
		return has(player, "mana") or trying[player] ~= nil
	end
	function testing.cd(player: Player, seconds: number): number
		return if has(player, "quick") or trying[player] ~= nil then math.min(seconds, 0.15) else seconds
	end
	function testing.dealt(m: any, amount: number, _userId: number?, crit: boolean?)
		local d = dummies[m]
		if not d then
			return
		end
		local now = os.clock()
		table.insert(d.hits, { now, amount })
		d.last, d.crit, d.total, d.count = amount, crit == true, d.total + amount, d.count + 1
		d.best = math.max(d.best, amount)
		d.dirty = true
		m.hum.Health = DUMMY_HP * 0.6
	end
	function testing.area(kind: string, a: Vector3, b: any, c: any, w: any)
		for player, o in on do
			if o.boxes then
				local _, root = env.rootOf(player)
				if root and (root.Position - a).Magnitude < Fight.NEAR then
					say(player, { area = { kind = kind, at = { a.X, a.Y, a.Z }, b = if typeof(b) == "Vector3" then { b.X, b.Y, b.Z } else b, c = c, w = w } })
				end
			end
		end
	end

	local function busy(): boolean
		return next(on) ~= nil or next(dummies) ~= nil or next(foes) ~= nil
	end
	local function sync()
		S.testing = if next(on) ~= nil or next(dummies) ~= nil then testing else nil
	end
	-- what a dummy took over the last ten seconds
	function F.read(d: any, now: number): any
		local sum, from = 0, now - 10
		for i = #d.hits, 1, -1 do
			if d.hits[i][1] < from then
				table.remove(d.hits, i)
			end
		end
		for _, x in d.hits do
			sum += x[2]
		end
		return { last = math.floor(d.last + 0.5), crit = d.crit, best = math.floor(d.best + 0.5), dps = math.floor(sum / 10 + 0.5), sum = math.floor(sum + 0.5), hits = d.count }
	end
	function F.step(now: number)
		for player, o in on do
			if o.frozen then
				for _, m in near(player) do
					m.testFrozen = player
					m.busyUntil = now + 0.6
					m.interruptAt = now
					m.hum.WalkSpeed = 0
				end
				local D = live() and live().dungeons
				local inst = D and D.of(player)
				if inst and inst.boss then
					inst.boss.nextPattern = math.max(inst.boss.nextPattern or 0, now + 1)
				end
			end
		end
		for m, d in dummies do
			if not m.model.Parent or not d.owner.Parent then
				dummies[m] = nil
				sync()
				continue
			end
			m.busyUntil = now + 5
			if d.dirty or (d.last > 0 and now - (d.sent or 0) > 1) then
				d.dirty, d.sent = false, now
				say(d.owner, { dummy = F.read(d, now) })
			end
		end
		for player, list in foes do
			for i = #list, 1, -1 do
				local m = list[i]
				if hpOf(m) <= 0 or not m.model.Parent then
					table.remove(list, i)
					task.delay(1, function()
						if live() then
							pcall(live().npcs.removeMonster, m)
						end
					end)
				end
			end
			if #list == 0 then
				foes[player] = nil
			end
		end
	end
	local function start()
		sync()
		if running then
			return
		end
		running = true
		task.spawn(function()
			while busy() do
				local ok, why = pcall(F.step, os.clock())
				if not ok then
					warn("[LifeSim admin] fight tools: " .. tostring(why))
				end
				task.wait(0.2)
			end
			running = false
		end)
	end

	function ops.switch(who: any, a: any): (string?, string?)
		local def = nil
		for _, s in Fight.SWITCH do
			if s.id == a.id then
				def = s
			end
		end
		if not def then
			return "No switch like that."
		end
		if not live() then
			return "The city isn't running."
		end
		-- (only ever the one who pressed it)
		local player = who.admin
		local o = on[player] or {}
		local want = if a.on == nil then not o[def.id] else a.on == true
		o[def.id] = want or nil
		on[player] = if next(o) ~= nil then o else nil
		if def.id == "frozen" and not want then
			for _, m in live().npcs.monsters do
				if m.testFrozen == player then
					thaw(m)
				end
			end
		end
		start()
		return nil, def.name .. (if want then ": on." else ": off.")
	end
	function ops.switchOff(who: any): (string?, string?)
		F.off(who.admin, true)
		return nil, "Every switch is off."
	end

	-- ── health, theirs and the foes' ──
	function ops.myHealth(who: any, a: any): (string?, string?)
		local ch = who.admin.Character
		local h = ch and ch:FindFirstChildOfClass("Humanoid")
		if not h or h.Health <= 0 then
			return "You aren't walking the city."
		end
		local share = math.clamp(tonumber(a.share) or 1, 0, 1)
		h.Health = math.max(1, h.MaxHealth * share)
		return nil, "Your Health: " .. math.floor(h.Health + 0.5) .. "."
	end
	function ops.foeHealth(who: any, a: any): (string?, string?)
		local share = math.clamp(tonumber(a.share) or 0, 0, 1)
		local n = 0
		for _, m in near(who.admin) do
			if not dummies[m] then
				m.hum.Health = if a.dead == true then 0 else math.max(1, m.hum.MaxHealth * share)
				n += 1
			end
		end
		if n == 0 then
			return "No foes near you."
		end
		return nil, n .. (if n == 1 then " foe" else " foes") .. (if a.dead == true then " down." else ": Health set.")
	end

	-- ── foes ──
	local function floorAt(at: Vector3, y: number): Vector3
		local ok, hit = pcall(function()
			return workspace:Raycast(at + Vector3.new(0, 12, 0), Vector3.new(0, -60, 0))
		end)
		return Vector3.new(at.X, if ok and hit then hit.Position.Y else y, at.Z)
	end
	local function ahead(player: Player, away: number): (Vector3?, Vector3?, any)
		local ch, root = env.rootOf(player)
		if not root then
			return nil, nil, nil
		end
		local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
		look = if look.Magnitude > 0.01 then look.Unit else Vector3.new(0, 0, -1)
		return root.Position + look * away, look, ch:GetAttribute("Dungeon")
	end
	local function clear(player: Player)
		local HL = live()
		for _, m in foes[player] or {} do
			pcall(HL.npcs.removeMonster, m)
		end
		foes[player] = nil
		for m, d in dummies do
			if d.owner == player then
				dummies[m] = nil
				pcall(HL.npcs.removeMonster, m)
			end
		end
		sync()
	end
	function ops.foe(who: any, a: any): (string?, string?)
		local HL, Monsters = live(), mod("Monsters")
		if not (HL and Monsters) then
			return "The city isn't running."
		end
		local def = type(a.id) == "string" and Monsters.DEFS[a.id]
		if not def then
			return "No foe like that."
		end
		local at, look, room = ahead(who.admin, 16 + (def.size or 1) * 2)
		if not at then
			return "Walk the city first (WALK on the life screen)."
		end
		local list = foes[who.admin] or {}
		local n = math.clamp(math.floor(tonumber(a.count) or 1), 1, 20)
		n = math.min(n, Fight.MOST - #list)
		if n <= 0 then
			return "Thirty are out already. Clear them first."
		end
		local Scaling = mod("Scaling")
		local r = math.clamp(math.floor(tonumber(a.foeRank) or 0), 0, 6)
		local strong = math.clamp(tonumber(a.strong) or 1, 0.1, 20)
		local side = Vector3.new(-look.Z, 0, look.X)
		local incident = if HL.events and HL.events.ownIncident then HL.events.ownIncident() else 870001
		local made = 0
		for i = 1, n do
			local col, row = (i - 1) % 5, math.floor((i - 1) / 5)
			local p = floorAt(at + side * ((col - (math.min(n, 5) - 1) / 2) * 5) + look * (row * 5), at.Y - 3)
			local ok, m = pcall(HL.npcs.spawnMonster, def.rank, p, incident, a.id, true)
			if ok and m then
				made += 1
				m.dungeon = room
				-- (another rank: as much more Health and damage as a Hunter of that rank has)
				local from = math.clamp(def.rank or 1, 1, 6)
				if r > 0 and r ~= from then
					local units = Scaling.units()
					m.hum.MaxHealth *= Scaling.typicalUnit(r) / Scaling.typicalUnit(from)
					m.def.dmg *= units[r] / units[from]
					m.rank = r
				end
				m.hum.MaxHealth *= strong
				m.def.dmg *= math.sqrt(strong)
				m.hum.Health = m.hum.MaxHealth
				m.lastHp = m.hum.Health
				m.testFoe = true
				m.model:SetAttribute("TestFoe", true)
				table.insert(list, m)
			end
		end
		if made == 0 then
			return "It wouldn't come out here."
		end
		foes[who.admin] = list
		lastFoes[who.admin] = { id = a.id, count = a.count, foeRank = a.foeRank, strong = a.strong }
		start()
		return nil, string.format("%s%s.", def.name or a.id, if made > 1 then " x" .. made else "")
	end
	function ops.foesClear(who: any): (string?, string?)
		if not live() then
			return "The city isn't running."
		end
		clear(who.admin)
		return nil, "Test foes and dummies are gone."
	end

	-- a dummy: it never moves, never falls, and says what each blow did
	function ops.dummy(who: any, a: any): (string?, string?)
		local HL, Monsters = live(), mod("Monsters")
		if not (HL and Monsters) then
			return "The city isn't running."
		end
		local at, look, room = ahead(who.admin, 11)
		if not at then
			return "Walk the city first (WALK on the life screen)."
		end
		for m, d in dummies do
			if d.owner == who.admin then
				dummies[m] = nil
				pcall(HL.npcs.removeMonster, m)
			end
		end
		local r = math.clamp(math.floor(tonumber(a.rank) or 0), 0, 6)
		r = if r == 0 then math.clamp(env.rankOf(who.data.life) or 1, 1, 6) else r
		-- (a plain fighter of the rank: something with a body of an ordinary size)
		local kind, gap = nil, math.huge
		for _, id in Monsters.KINDS[r] do
			local d = Monsters.DEFS[id]
			local g = math.abs((d.size or 1) - 1.2) + (if d.beh == "melee" or d.beh == "brute" then 0 else 3) + (if table.find(d.sp or {}, "ambush") then 5 else 0)
			if g < gap then
				kind, gap = id, g
			end
		end
		local ok, m = pcall(HL.npcs.spawnMonster, r, floorAt(at, at.Y - 3), if HL.events and HL.events.ownIncident then HL.events.ownIncident() else 870001, kind, true)
		if not ok or not m then
			return "It wouldn't stand here."
		end
		m.dungeon = room
		m.hum.MaxHealth = DUMMY_HP
		m.hum.Health = DUMMY_HP * 0.6 -- (neither untouched nor nearly beaten: no bonus counts by mistake)
		m.hum.WalkSpeed = 0
		m.def.dmg = 0
		m.def.sp = {}
		m.busyUntil = os.clock() + 5
		m.model:SetAttribute("TestDummy", true)
		pcall(function()
			m.model:PivotTo(CFrame.lookAt(m.model:GetPivot().Position, m.model:GetPivot().Position - look))
			m.model.PrimaryPart.Anchored = true
			m.hum.DisplayName = "Dummy"
		end)
		dummies[m] = { owner = who.admin, hits = {}, best = 0, total = 0, count = 0, last = 0 }
		start()
		say(who.admin, { dummy = { last = 0, best = 0, dps = 0, sum = 0, hits = 0 } })
		return nil, "A dummy stands in front of you. Hit it."
	end
	function F.dummyOf(player: Player): any
		for m, d in dummies do
			if d.owner == player then
				return m, d
			end
		end
		return nil
	end

	-- any move there is, really cast at a dummy, whatever they have learned
	function ops.tryMove(who: any, a: any): (string?, string?)
		local HL, Abilities = live(), mod("Abilities")
		local cast = HL and HL.admin and HL.admin.cast
		if not (cast and Abilities) then
			return "The city isn't running."
		end
		local player = who.admin
		local ab = type(a.id) == "string" and Abilities.byId[a.id]
		if not ab then
			return "No move like that."
		end
		if not env.classOf(who.data.life) or (env.rankOf(who.data.life) or 0) < 1 then
			return "Pick a class and a rank first (Build)."
		end
		local _, root = env.rootOf(player)
		if not root then
			return "Walk the city first (WALK on the life screen)."
		end
		local m = F.dummyOf(player)
		local at = m and posOf(m)
		if not at or (at - root.Position).Magnitude > 30 then
			local err = ops.dummy(who, {})
			if err then
				return err
			end
			m = F.dummyOf(player)
			at = m and posOf(m)
		end
		if at then
			player.Character:PivotTo(CFrame.lookAt(root.Position, Vector3.new(at.X, root.Position.Y, at.Z)))
		end
		local want = ab
		if a.awakened == true and mod("Progression").evolved then
			local ok, ev = pcall(mod("Progression").evolved, ab)
			want = if ok and ev then ev else ab
		end
		trying[player] = want
		S.testing = testing
		local ok, why = pcall(cast, player, who.session, ab.slot or "R", at and { at.X, at.Y, at.Z })
		trying[player] = nil
		sync()
		if not ok then
			return "It broke: " .. string.sub(tostring(why), 1, 140)
		end
		return nil, ab.name .. ", at the dummy. Press Again for another."
	end

	-- ── bosses, in their own room ──
	local function toBoss(player: Player): (string?, string?)
		local G = env.tools.gates
		return G.toRoom(player, "boss")
	end
	function ops.bossFight(who: any, a: any): (string?, string?)
		local HL = live()
		local Battle = S.Engine.Battle
		if not (HL and HL.enterDungeon and HL.dungeons) then
			return "The city isn't running."
		end
		local def = type(a.id) == "string" and Battle.def(env.sim, a.id)
		if not def then
			return "No boss like that."
		end
		local life = who.data.life
		if life.run then
			return "They're on an expedition."
		end
		local old = HL.dungeons.of(who.target)
		if old then
			pcall(HL.dungeons.abandon, old)
		end
		env.clearBusy(life)
		local _, why = Battle.begin(env.sim, life, a.id, { title = def.name })
		if not life.battle then
			return why or "That fight won't start."
		end
		lastBoss[who.target] = a.id
		if not HL.enterDungeon(who.target, who.session) then
			life.battle = nil
			return "The boss's room won't open."
		end
		local err = toBoss(who.target)
		if err then
			return err
		end
		return nil, def.name .. ". Its room, now."
	end
	function ops.bossAgain(who: any): (string?, string?)
		local HL = live()
		local inst = HL and HL.dungeons and HL.dungeons.of(who.target)
		local id = lastBoss[who.target]
		if inst then
			local last = inst.rooms[#inst.rooms]
			id = (last and last.bossId) or id
		end
		if id then
			return ops.bossFight(who, { id = id })
		end
		local f = lastFoes[who.admin]
		if f then
			clear(who.admin)
			return ops.foe(who, f)
		end
		return "No fight to start again yet."
	end
	-- the boss's Health to just under where a phase starts
	function ops.bossPhase(who: any, a: any): (string?, string?)
		local HL = live()
		local inst = HL and HL.dungeons and HL.dungeons.of(who.target)
		local boss = inst and inst.boss
		if not boss or hpOf(boss.m) <= 0 then
			return "No boss in front of you. Start a boss fight first."
		end
		if a.last == true then
			boss.m.hum.Health = math.max(1, (boss.maxHp or boss.m.hum.MaxHealth) * 0.02)
			return nil, boss.name .. " is nearly beaten."
		end
		local want = math.clamp(math.floor(tonumber(a.phase) or 2), 2, 9)
		if want > boss.phases then
			return string.format("%s has %d phases.", tostring(boss.name), boss.phases)
		end
		local named = (boss.def and boss.def.phases) or {}
		local i = want - 1
		local cut = if #named >= boss.phases - 1 and named[i] and named[i].at then named[i].at else (1 - i / boss.phases)
		boss.m.inertUntil = 0
		boss.m.hum.Health = math.max(1, (boss.maxHp or boss.m.hum.MaxHealth) * cut - 1)
		return nil, string.format("%s: phase %d of %d.", tostring(boss.name), want, boss.phases)
	end

	function F.state(player: Player): any
		local out = {}
		for id in on[player] or {} do
			table.insert(out, id)
		end
		return out
	end
	function F.off(player: Player, keep: boolean?)
		if live() then
			for _, m in live().npcs.monsters do
				if m.testFrozen == player then
					thaw(m)
				end
			end
		end
		on[player] = nil
		if not keep then
			if live() then
				clear(player)
			end
			lastFoes[player], lastBoss[player] = nil, nil
		end
		sync()
		say(player, { off = true })
	end
	F.testing = testing
	F.busy = function(player: Player): boolean
		return on[player] ~= nil
	end
	return F
end

return Fight
