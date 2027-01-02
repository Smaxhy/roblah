--[[
	THE FIGHT WITH THE SYSTEM (own = "system": server/HunterLive/Measure runs it like the others that run themselves).
	docs/DUNGEON_BENEATH.md says what it is; every attack's numbers: Shared/Beneath/Attacks. What belongs to what:

		FightKit     marks, blows, bodies that are moved, things of stone: what all of it is made of
		Guardians    part 1, the four. It hangs over the far edge and watches. What they lose, its bar loses
		Powers       part 2, from 78%: it comes down. Seven powers, and Copies of those who lost here
		Adapt        what each of you does too often, in part 2 and 3
		Failure      part 3, from a fifth: its core is bare, the plate falls apart, and the last sphere

		local W = Fight.install(X, Kit, B)   X: ClassTrial's helpers, as Measure's. B: server/HunterLive/Beneath
		W.boss(inst, room, boss)   W.step(inst, room, boss, now)   W.line(inst, boss)   W.free(inst, boss)
		W.cast(inst, boss, player, ab)       somebody used a move
]]
local Fight = {}
local V3 = Vector3.new

Fight.TUNE = {
	hp = 1.8, -- (times what its Gate gives it: Games/BitLeveling/BeneathGate)
	party = 0.22, -- (and so much more for each Hunter after the first: two aren't done in half the time)
	wear = { from = 560, over = 280, most = 1.3 }, -- (after so many seconds blows go deeper and deeper: nobody is at it all evening)
	-- (how hard each of them strikes, a second of fighting: less than `of`, and their blows go deeper. Better gear makes it
	-- quicker, not four times as quick: an ordinary Hunter is there for eleven minutes, one with the best of everything for
	-- seven. `far`: and whoever is over even that, with a weapon of its own and six wings, for five at the least)
	even = { of = 75000, curve = 0.82, most = 2.4, over = 45, rich = 0.5, least = 0.7, far = 1, soon = 10 },
	breath = 0.35, -- (so much of their Health everybody gets back where a part is over, and a potion; Guardians: for each that falls)
	parts = { 0.78, 0.2 }, -- (Bosses_System's own two)
	watch = 1.4, -- (so long till the guardians begin, once everybody is there)
}

function Fight.install(X: any, _Kit: any, B: any): any
	local W: any = {}
	local T = Fight.TUNE
	local here = script.Parent
	B.Attacks = B.Attacks or require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Beneath"):WaitForChild("Attacks"))
	local FightKit = require(here:WaitForChild("FightKit")) :: any
	local Guardians = require(here:WaitForChild("Guardians")) :: any
	local Powers = require(here:WaitForChild("Powers")) :: any
	local Failure = require(here:WaitForChild("Failure")) :: any
	local Adapt = require(here:WaitForChild("Adapt")) :: any
	local Copies = require(here:WaitForChild("Copies")) :: any
	local Lay = B.Lay
	W.Copies = Copies

	-- a move it has seen too often, said once for each time it learns
	local function learned(g: any, player: Player, kind: string?, name: string?)
		if not kind then
			return
		end
		local A = B.Attacks.HABITS[kind]
		if not A then
			return
		end
		local what = if kind == "move" then string.upper(name or "") else A
		g.learned = (g.learned or 0) + 1
		B.tell(player, "sysLearned", { kind = kind, line = string.format(B.Words.LEARNED, what) })
	end

	local function least(g: any): number
		local k = 0
		if g.part == 2 then
			k = math.max(g.P.floor(), T.parts[2] - 0.006)
		elseif g.part == 3 then
			k = g.S.floor()
		end
		return k * g.boss.maxHp
	end

	local function guard(g: any)
		local m = g.m
		local base = m.guard or X.H.guardHit
		m.guard = function(x: any, amount: number, crit: boolean?, life: any): (number, boolean?)
			local F = g.F
			if g.over then
				return base(x, amount, crit, life)
			end
			if g.part == 1 or F.held() or (m.inertUntil or 0) > os.clock() then
				if g.part == 1 then
					F.once("away", "It is out of reach, and only watches. Its guardians first.", nil)
				end
				return 0, false
			end
			local player = life and F.whose(life)
			if g.part >= 2 then
				amount = F.takes(amount)
				if g.P then
					amount *= g.P.fieldTakes(player)
				end
				local id = x.byCast and x.byCast.id
				local k = if player and id then g.M.takes(player, id) else 1
				if k < 1 then
					amount *= k
					local now = os.clock()
					if now > (g.caughtAt or 0) then
						g.caughtAt = now + 1.5
						F.cue("sysCatch", { body = m.model })
						if F.acting(m) == "idle" then
							F.act(m, "catch", 0)
						end
					end
				end
			end
			local got, soaked = base(x, amount, crit, life)
			-- (it can't be brought past what it still has to show)
			local low = least(g)
			if low > 0 then
				got = math.max(0, math.min(got, X.hpOf(m) - low))
			end
			return got, soaked
		end
	end
	function W.boss(inst: any, room: any, boss: any)
		local m = boss.m
		local many = 0
		for _, state in inst.players do
			many += if state == "in" then 1 else 0
		end
		local times = T.hp * (1 + T.party * math.max(0, many - 1))
		if times ~= 1 then
			m.hum.MaxHealth *= times
			m.hum.Health = m.hum.MaxHealth
			boss.maxHp = math.floor(m.hum.MaxHealth)
		end
		m.lastHp = m.hum.Health
		local F = FightKit.new(X, B, inst, room, boss)
		local g: any = { m = m, F = F, boss = boss, part = 1, M = Adapt.new(), down = {}, dodge = {} }
		boss.system = g
		F.memory = g.M
		F.part = 1
		F.b = F.body("system", m)
		F.b.floats = true
		m.model:AddTag("TheSystem")
		-- (as the film leaves it: on the plate, in its armor. Then it is on its seat)
		local s = Lay.STAND
		F.put(F.b, F.place(s[1], s[2]), V3(0, 0, 1), true)
		F.form(m, "combat")
		F.act(m, "idle", 0)
		guard(g)
		-- (how much deeper a blow goes by now)
		function F.takes(amount: number): number
			local now = os.clock()
			local p = g.pace
			if not p then
				p = { sum = 0, secs = 0, last = now }
				g.pace = p
			end
			local dt = now - p.last
			p.last = now
			if dt < 3 then
				-- (only while they are at it: who waits doesn't get stronger by it)
				local k = math.exp(-dt / T.even.over)
				p.sum, p.secs = p.sum * k, p.secs * k + dt
			end
			p.sum += amount
			local k, E, n = 1, T.even, math.max(1, #F.people())
			if p.secs > 4 then
				local rate = p.sum / p.secs / n
				local r = T.even.of / math.max(1, rate)
				k = math.clamp(r ^ (if r > 1 then T.even.curve else T.even.rich), T.even.least, T.even.most)
				k = 1 + (k - 1) * math.min(1, (p.secs - 4) / 10)
			end
			-- (and whoever is far over all that, from the first blow on: a third of it would be gone before it was noticed)
			local over = p.sum / math.max(p.secs, E.soon) / n * E.least ^ (1 / E.rich) / E.of
			k *= math.max(1, over) ^ -E.far
			g.takes = k
			return amount * k * F.wear()
		end
		function F.wear(): number
			local t = os.clock() - (g.from or os.clock()) - T.wear.from
			if t <= 0 then
				return 1
			end
			F.once("wear", "There are cracks in its stone. Every blow goes deeper now.", "good")
			return 1 + T.wear.most * math.min(1, t / T.wear.over)
		end
		g.G = Guardians.new(F, function()
			g.fell = true
		end)
		g.G.start()
		for _, q in g.G.list do
			q.m.inertUntil = math.huge -- (nobody is hurt before it begins)
		end
	end

	-- it is on its seat, over the far edge
	local function seat(g: any)
		local F = g.F
		local s = Lay.SEAT
		F.cue("sysThere", { from = F.v(F.b.at), to = F.v(F.place(s[1], s[3], s[2])), body = g.m.model })
		F.put(F.b, F.place(s[1], s[3], s[2]), V3(0, 0, 1), true)
		F.form(g.m, "calm")
		F.act(g.m, "watch", 0)
		g.seated = true
		local now = os.clock()
		g.from = now
		for k, q in g.G.list do
			q.m.inertUntil = nil
			q.nextAt = now + T.watch + (k - 1) * 1.6
			F.after(0.3 + (k - 1) * 2.4, function()
				if not q.down then
					F.cue("sysLand", { at = F.v(q.b.at), who = q.who, quiet = true }) -- (they stand there already: only who they are)
				end
			end)
		end
	end
	local function administrator(g: any)
		local F = g.F
		g.G.clear()
		F.sweep()
		g.part, F.part = 2, 2
		g.P = Powers.new(F)
		F.tiles.mend()
		local s = Lay.DOWN
		F.cue("sysThere", { from = F.v(F.b.at), to = F.v(F.place(s[1], s[2])), body = g.m.model })
		F.put(F.b, F.place(s[1], s[2]), V3(0, 0, 1), true)
		F.form(g.m, "combat")
		F.act(g.m, "rise", 0)
		-- (its bar is where the guardians' end left it; the Dungeon shows the change)
		local m = g.m
		m.hum.Health = math.floor(g.boss.maxHp * T.parts[1]) - 1
		m.lastHp = m.hum.Health
		F.breath(T.breath, true)
	end
	local function failure(g: any)
		local F = g.F
		g.P.clear()
		F.sweep()
		g.part, F.part = 3, 3
		g.S = Failure.new(F, g.P)
		if not F.holds(F.b.at) then
			F.put(F.b, F.firm(F.b.at), nil, true)
		end
		F.form(g.m, "broken")
		F.breath(T.breath, true)
	end

	-- what each of you does, for what it learns; and who has gone down before it
	local function watch(g: any, inst: any, now: number)
		local F = g.F
		for player, state in inst.players do
			if state == "down" and not g.down[player] then
				g.down[player] = true
				pcall(Copies.fell, F, player)
			elseif state == "in" then
				g.down[player] = nil
			end
		end
		if g.part < 2 then
			return
		end
		for _, p in F.people() do
			if not (g.P.field or g.P.pulled or (g.S and g.S.sphere)) then
				learned(g, p.player, g.M.at(p.player, F.flat(p.at, F.b.at)))
			end
			local w = X.L.walking[p.player]
			local last = w and w.lastDodge
			local d = g.dodge[p.player]
			if not d then
				d = { last = last, at = p.at }
				g.dodge[p.player] = d
			end
			if last and last ~= d.last then
				d.last, d.from, d.due = last, d.at, now + 0.2
			end
			if d.due and now >= d.due then
				d.due = nil
				local go = V3(p.at.X - d.from.X, 0, p.at.Z - d.from.Z)
				if go.Magnitude > 3 then
					learned(g, p.player, g.M.dodged(p.player, go.Unit, F.toward(d.from, F.b.at)))
				end
			end
			d.at = p.at
		end
	end

	-- (the mod menu: on to a later part of it. "powers", "breaks", "last": the last sphere at once, and then the end)
	local function skip(g: any, inst: any, room: any)
		if room.holdUntil or not g.seated then
			return
		end
		local function health(k: number)
			g.m.hum.Health = math.floor(g.boss.maxHp * k)
			g.m.lastHp = g.m.hum.Health
		end
		if g.part == 1 then
			g.fell = true
		elseif g.part == 2 and g.began then
			if inst.systemSkip == "powers" then
				inst.systemSkip = nil
				return
			end
			for _, id in Powers.ORDER do
				g.P.seen[id] = true
			end
			g.P.seenAll, g.P.now = true, nil
			health(T.parts[2] - 0.001)
		elseif g.part == 3 then
			if inst.systemSkip == "last" then
				health(0.037) -- (Failure.TUNE.sphere.at: it comes now)
			end
			inst.systemSkip = nil
		end
	end

	function W.step(inst: any, room: any, boss: any, now: number)
		local g = boss.system
		if not g or g.over then
			return
		end
		local F, m = g.F, g.m
		room.progressAt = now -- (nobody is stuck in here: who stands where is the fight's own)
		if not g.seated and g.part == 1 then
			seat(g)
		end
		if inst.systemSkip then
			skip(g, inst, room)
		end
		watch(g, inst, now)
		F.tend(now)
		if g.part == 1 then
			local near = F.nearest(F.c)
			pcall(function()
				m.model:SetAttribute("SysAim", near and near.at or nil)
			end)
			if now - (g.stepAt or now) < 3 then
				g.G.step(now, now - (g.stepAt or now))
			end
			if g.fell then
				administrator(g)
			else
				-- (what they lose, its bar loses)
				local hp = math.floor(boss.maxHp * (T.parts[1] + 0.004 + (1 - T.parts[1] - 0.004) * g.G.left()))
				if hp < m.hum.Health then
					m.hum.Health = hp
					m.lastHp = hp
				end
			end
		elseif g.part == 2 then
			if boss.phase >= 3 then
				failure(g)
				g.S.start()
			elseif boss.phase >= 2 then
				-- (not in the step that lets its scene begin: it was stood upright in the middle of getting up)
				if not g.began and not F.held() then
					g.began = true
					F.act(m, "idle", 0)
					g.P.start()
				end
				if g.began then
					g.P.step(now)
				end
			end
		elseif g.part == 3 then
			g.S.step(now)
		end
		g.stepAt = now
	end
	function W.cast(_inst: any, boss: any, player: Player, ab: any)
		local g = boss.system
		if g and not g.over and g.part >= 2 and ab and ab.id then
			learned(g, player, g.M.cast(player, ab.id, ab.name), ab.name)
		end
	end
	function W.line(_inst: any, boss: any): string?
		local g = boss.system
		if not g or g.over then
			return "Bring it down"
		elseif g.part == 1 then
			return g.G.line()
		elseif g.part == 2 then
			return g.P.line() or "Bring THE SYSTEM down"
		end
		return g.S.line()
	end
	-- (won, lost, or the Gate is gone: also in the middle)
	function W.free(inst: any, boss: any)
		local g = boss.system
		if not g or g.over then
			return
		end
		local F = g.F
		pcall(watch, g, inst, os.clock())
		g.over = true
		g.G.clear()
		if g.P then
			g.P.clear()
		end
		if g.S then
			g.S.clear()
		end
		F.stop()
		B.pull(inst, 0, 0)
		pcall(function()
			g.m.model:RemoveTag("SysBody")
		end)
	end
	return W
end

return Fight
