--[[
	WHAT MAKES A BOSS AT THE TOP HARD (server/HunterLive/BossRules, BossRuleBook, BossMoves; client/BossRuleFx).
	  1. the book: every S-rank boss has a thing of its own, an attack of its own and a last tenth, about half
	     of the A-ranks a thing of their own; every one can be drawn; every line is short
	  2. the marks: none shown for less than 0.9 seconds, and somebody who only WALKS, and starts late, gets
	     out of every attack and every last tenth, from close by and far off
	  3. fights on the live server, opened as the mod menu opens them: the same move three times lands on a
	     guard, another opens it; each kind of rule is met by what a player really does; the last tenth
	     comes once, and it can't be skipped; the own attack comes
	  4. who gets nothing: B and below; an A-rank boss on Medium has only the mild thing of its own
	  5. a trial from SS+ on and the Crown Gate: the last rage, the big attacks, the last tenth
	  6. a boss's blink and burrow are marked first
	Run: lune run tests/boss_rules_check            (or one part: book | marks | fights | who | brings | crown | blink)
]]
local process = require("@lune/process")
local only = process.args[1]
local function part(name: string): boolean
	return only == nil or only == name
end
local Rig = require("./work_rig")
local Harness = require("./harness")
Rig.run("boss_rules_check", { maxSeconds = 30000, hunters = { { "Kai", 911, 6, "fighter" } } }, function(t)
	local check, S, sim = t.check, t.S, t.sim
	local V = t.Vector3
	local h = t.h
	local D = S.HunterLive.dungeons
	local Bosses = h.require(h.sharedRoot.Games.BitLeveling.Bosses)
	local Types = h.require(h.sharedRoot.Games.BitLeveling.DungeonTypes)
	local BossRules = h.require(h.serverRoot.HunterLive.BossRules)
	local Book, Moves = BossRules.Book, BossRules.Moves
	local BR = D.rules
	local T = BossRules.TUNE

	-- every boss an S or an A Gate can have
	local byRank: { [number]: { [string]: boolean } } = { [5] = {}, [6] = {} }
	for id, d in Bosses do
		local r = if type(d) == "table" then ({ gate_a = 5, gate_s = 6 })[d.enemy] else nil
		if r and d.kind ~= "halls" and not string.find(id, "^halls_") and not string.find(id, "^break_") and not d.own then -- (own: it runs its whole fight itself, like the Weigher)
			byRank[r][id] = true
		end
	end
	for _, ty in Types.list do
		for r = 5, 6 do
			for _, red in { false, true } do
				local id = Types.bossFor(ty.id, r, red)
				if id then
					byRank[r][id] = true
				end
			end
		end
	end

	if part("book") then
		print("1. the book")
		local Look = h.require(h.clientRoot.BossRuleFx).LOOK
		local holes, long, moves, lasts, kinds, n = {}, {}, {}, {}, {}, 0
		for id in byRank[6] do
			n += 1
			local base = string.gsub(id, "_[edcbas]$", "")
			local row = Book.ROWS[base]
			if not row or not row.own or not row.move or not row.last then
				table.insert(holes, id)
			else
				moves[row.move] = (moves[row.move] or 0) + 1
				lasts[row.last] = (lasts[row.last] or 0) + 1
				kinds[row.own.rule] = (kinds[row.own.rule] or 0) + 1
			end
		end
		local function count(l: any): number
			local k = 0
			for _ in l do
				k += 1
			end
			return k
		end
		check(n >= 45 and #holes == 0, n .. " S-rank bosses, each with its own row", table.concat(holes, ", "))
		check(count(moves) >= 12, "attacks of their own among them", count(moves))
		check(count(lasts) >= 6, "ways to end it", count(lasts))
		check(count(kinds) >= 8, "kinds of rule", count(kinds))
		for rule, line in BossRules.GIFT do
			if #line > 66 or not table.find(BossRules.KINDS, rule) then
				table.insert(long, line)
			end
		end
		check(count(BossRules.GIFT) == #BossRules.KINDS, "a line for every kind on Easy and Medium", count(BossRules.GIFT))
		local bad = {}
		for name, row in Book.ROWS do
			local own = row.own
			if own then
				if not table.find(BossRules.KINDS, own.rule) or (own.rule == "break" and not (own.kind and h.require(h.sharedRoot.Hunter.Monsters).DEFS[own.kind] and own.name)) then
					table.insert(bad, name .. " rule")
				end
				if #own.say > 66 then
					table.insert(long, own.say)
				end
			end
			if row.move and not Moves.MOVES[row.move] or row.last and not Moves.LAST[row.last] then
				table.insert(bad, name .. " attack")
			end
		end
		check(#bad == 0, "every row names what there is", table.concat(bad, ", "))
		local undrawn = {}
		for _, list in { Moves.MOVES, Moves.LAST } do
			for id, m in list do
				if not Look[id] then
					table.insert(undrawn, id)
				end
				if #m.say > 60 then
					table.insert(long, m.say)
				end
			end
		end
		check(#undrawn == 0, "every attack has a look of its own", table.concat(undrawn, ", "))
		-- (each is drawn for real, on every shape of mark, in tests/combatfx_check)
		local Sfx = h.require(h.clientRoot.WorldSfx)
		local silent, ways, alike = {}, {}, {}
		for id, l in Look do
			ways[l.way] = true
			if not Sfx.SOUNDS[l.snd] then
				table.insert(silent, id .. " " .. tostring(l.snd))
			end
		end
		for id in Moves.LAST do
			alike[Look[id].way] = true
		end
		check(#silent == 0, "and a sound the game has", table.concat(silent, ", "))
		check(count(ways) >= 12 and count(alike) >= 6, "they don't look alike", count(ways) .. " ways, " .. count(alike) .. " for the last tenth")
		check(#long == 0, "and every line is short", table.concat(long, " / "))
		local a, of = 0, 0
		for id in byRank[5] do
			of += 1
			local row = Book.ROWS[string.gsub(id, "_[edcbas]$", "")]
			a += if row and row.a then 1 else 0
		end
		check(a / of >= 0.35 and a / of <= 0.7, "about half of the A-ranks have a thing of their own", a .. " of " .. of)
		local BM = h.require(h.serverRoot.HunterLive.BossMind)
		local dumb, itself = {}, {}
		for id, d in Bosses do -- (one that runs its whole fight itself never asks its mind)
			local def = type(d) == "table" and d.own and h.require(h.sharedRoot.Hunter.Monsters).DEFS[d.kind or id]
			if def then
				itself[def.family] = true
			end
		end
		for kind, d in h.require(h.sharedRoot.Hunter.Monsters).DEFS do
			if d.family and not BM.FAMILY[d.family] and not itself[d.family] then
				dumb[d.family] = true
			end
		end
		local names = {}
		for id in dumb do
			table.insert(names, id)
		end
		check(next(dumb) == nil and BM.styleOf("undead").name == "caster" and BM.styleOf("undead", "hollow_king").name == "tactician", "every family knows how it thinks: a lich isn't a giant", table.concat(names, ", "))
	end

	if part("marks") then
		print("2. the marks")
		-- (a room as a boss's is, and somebody who can only walk, and who needs a third of a second to see it)
		-- (2 studs a cell, a fifth of a second a step: two cells a step is 20 studs a second, slower than anyone)
		local SEE, DT, CELL, N, REACH = 0.34, 0.2, 2, 45, 2
		local MID = (N + 1) / 2
		local STEPS = { { 0, 0 } } -- (standing still first: nobody runs who needn't)
		for dx = -REACH, REACH do
			for dz = -REACH, REACH do
				if (dx ~= 0 or dz ~= 0) and dx * dx + dz * dz <= REACH * REACH then
					table.insert(STEPS, { dx, dz })
				end
			end
		end
		local function cellOf(x: number): number
			return math.clamp(math.floor(x / CELL + MID + 0.5), 1, N)
		end
		local function posOf(i: number): number
			return (i - MID) * CELL
		end
		local function inside(z: any, x: number, y: number): boolean
			local o = z.opts
			local dx, dz = x - z.at.X, y - z.at.Z
			local far = math.sqrt(dx * dx + dz * dz)
			if z.shape == "circle" then
				return far <= o.radius
			elseif z.shape == "ring" then
				return far <= o.radius and far >= (o.inner or 0)
			elseif z.shape == "line" then
				local along = dx * o.dir.X + dz * o.dir.Z
				return along >= 0 and along <= o.length and math.abs(dx * -o.dir.Z + dz * o.dir.X) <= o.width / 2
			end
			return far <= o.radius and (far < 2 or (dx * o.dir.X + dz * o.dir.Z) / far >= math.cos(math.rad(o.angle / 2)))
		end
		-- is there a way through all that is marked, from here and now? -> the cells to be in, step by step
		local function way(cx: number, cz: number, now: number, list: { any }): { any }?
			local last = now
			for _, z in list do
				last = math.max(last, z.t)
			end
			local cur: { number } = { (cx - 1) * N + cz }
			local from: { { [number]: number } } = {}
			local steps = math.ceil((last - now) / DT - 1e-6)
			for s = 1, steps do
				local tt = now + s * DT
				local due = {}
				for _, z in list do
					if z.t > tt - DT + 1e-6 and z.t <= tt + 1e-6 then
						table.insert(due, z)
					end
				end
				local seen: { [number]: number } = {}
				local nxt = {}
				for _, c in cur do
					local x0, z0 = (c - 1) // N + 1, (c - 1) % N + 1
					for _, d in STEPS do
						local x, z = x0 + d[1], z0 + d[2]
						local key = (x - 1) * N + z
						if x >= 1 and x <= N and z >= 1 and z <= N and seen[key] == nil then
							seen[key] = c
							local hit = false
							for _, m in due do
								hit = hit or inside(m, posOf(x), posOf(z))
							end
							if not hit then
								table.insert(nxt, key)
							end
						end
					end
				end
				if #nxt == 0 then
					return nil
				end
				from[s] = seen
				cur = nxt
			end
			-- (the way that ends nearest to where they are: nobody runs further than they must)
			local best, bd = cur[1], math.huge
			for _, c in cur do
				local x, z = (c - 1) // N + 1, (c - 1) % N + 1
				local d = (x - cx) ^ 2 + (z - cz) ^ 2
				if d < bd then
					best, bd = c, d
				end
			end
			local path = {}
			for s = steps, 1, -1 do
				path[s] = { (best - 1) // N + 1, (best - 1) % N + 1 }
				best = from[s][best]
			end
			return path
		end
		local fast, caught, empty = {}, {}, {}
		math.randomseed(31)
		local R = {}
		function R:NextNumber(lo: number?, hi: number?): number
			local x = math.random()
			return if lo and hi then lo + (hi - lo) * x else x
		end
		for which, list in { MOVES = Moves.MOVES, LAST = Moves.LAST } do
			for id, m in list do
				local least, lost, tries, marks = math.huge, 0, 0, 0
				for _, dist in { 6, 14, 24, 36 } do
					for _ = 1, 3 do
						tries += 1
						local a = R:NextNumber() * math.pi * 2
						local hx, hz = R:NextNumber(-14, 14), R:NextNumber(-14, 14)
						local cx, cz = cellOf(math.clamp(hx + math.cos(a) * dist, -40, 40)), cellOf(math.clamp(hz + math.sin(a) * dist, -40, 40))
						local px, pz = posOf(cx), posOf(cz)
						local path: { any } = {}
						local now, pending, later = 0, {}, {}
						local c: any = { R = function()
							return R:NextNumber()
						end, center = V.new(0, 0, 0), half = V.new(46, 0, 46), span = 92, phase = 3, floorY = 0 }
						local function look()
							c.here, c.there = V.new(hx, 0, hz), V.new(px, 0, pz)
							c.everyone = { c.there }
							c.dir = Moves.unit(c.there - c.here)
							c.side = V.new(-c.dir.Z, 0, c.dir.X)
						end
						look()
						function c.mark(shape: string, at: any, opts: any, after: number)
							least = math.min(least, after)
							marks += 1
							table.insert(pending, { shape = shape, at = at, opts = opts, t = now + after, seen = now + SEE })
						end
						function c.later(after: number, fn: any)
							if after <= 0 then
								fn(c)
							else
								table.insert(later, { t = now + after, fn = fn })
							end
						end
						m.run(c)
						local ok = true
						for _ = 1, 60 do
							now += DT
							-- (a step of the way they chose)
							local step = table.remove(path, 1)
							if step then
								cx, cz = step[1], step[2]
								px, pz = posOf(cx), posOf(cz)
							end
							for i = #later, 1, -1 do
								if later[i].t <= now + 1e-6 then
									local l = table.remove(later, i)
									look()
									l.fn(c)
								end
							end
							local list, fresh = {}, false
							for i = #pending, 1, -1 do
								local z = pending[i]
								if z.t <= now + 1e-6 then
									ok = ok and not inside(z, px, pz)
									table.remove(pending, i)
								elseif z.seen <= now + 1e-6 then
									fresh = fresh or not z.known
									z.known = true
									table.insert(list, z)
								end
							end
							if not ok then
								break
							end
							if fresh then
								path = way(cx, cz, now, list) or {}
							end
							if #pending == 0 and #later == 0 then
								break
							end
						end
						lost += if ok then 0 else 1
					end
				end
				if marks == 0 then
					table.insert(empty, id)
				end
				if least < 0.9 then
					table.insert(fast, string.format("%s %.2f", id, least))
				end
				if lost > (if which == "LAST" then 2 else 1) then
					table.insert(caught, string.format("%s %d of %d", id, lost, tries))
				end
			end
		end
		check(#empty == 0, "every attack marks the floor", table.concat(empty, ", "))
		check(#fast == 0, "none is shown for less than 0.9 seconds", table.concat(fast, ", "))
		check(#caught == 0, "walking is enough to get out of every one", table.concat(caught, ", "))
	end

	-- ── the live fights ──
	local kai = t.who[1]
	local Battle = S.Engine.Battle
	local event_ = h.signalsOf[h.sharedRoot.Remotes.HunterLive].OnServerEvent
	local walking = S.HunterLive.power.playHelpers.walking
	local function hum(): any
		return kai.p.Character and kai.p.Character:FindFirstChildOfClass("Humanoid")
	end
	local function alive()
		local x = hum()
		if x then
			x.Health = x.MaxHealth
		end
		local w = walking[kai.p]
		if w then
			w.invulnUntil = h.now() + 5
		end
	end
	-- (the mod menu's own button: server/AdminTools/Fight, "Fight a boss")
	local Tools = h.require(h.serverRoot.Admin).tools
	local function fight(id: string, difficulty: string?): any
		if D.of(kai.p) then
			D.leave(kai.p)
			t.wait(9)
		end
		local life = kai.life
		life.pending, life.queue = nil, {}
		life.difficulty = difficulty or "normal"
		t.walk(kai)
		local why = Tools.fight.ops.bossFight({ data = kai.session.profile.Data, target = kai.p, session = kai.session, admin = kai.p }, { id = id })
		local inst = D.of(kai.p)
		if why or not inst then
			check(false, id .. ": its room opens", why)
			return nil
		end
		for _ = 1, 80 do
			alive()
			t.wait(0.5)
			if inst.boss and not inst.boss.mid and (inst.boss.m.inertUntil or 0) < h.now() and (not inst.intro or inst.intro.untilT <= h.now()) then
				break
			end
		end
		if not (inst.boss and not inst.boss.mid) then
			check(false, id .. ": the boss comes out", tostring(inst.state) .. " " .. tostring(inst.at))
			return nil
		end
		return inst
	end
	local function toPhase(inst: any, k: number)
		local boss = inst.boss
		boss.m.phaseAt = nil
		boss.m.inertUntil = 0
		local named = boss.def and boss.def.phases or {}
		for i = boss.phase + 1, k do
			local cut = if #named >= boss.phases - 1 and named[i - 1] and named[i - 1].at then named[i - 1].at else 1 - (i - 1) / boss.phases
			boss.m.hum.Health = boss.maxHp * cut - 1
			for _ = 1, 60 do
				alive()
				t.wait(0.25)
				if boss.phase >= i and (boss.m.inertUntil or 0) < h.now() and (not inst.intro or inst.intro.untilT <= h.now()) then
					break
				end
			end
		end
		t.wait(0.5)
	end
	-- (a boss moment has a demand of its own, and the boss's rests meanwhile: none comes while a rule is tried)
	local function quiet(inst: any)
		inst.newsEvery = 1e9
		for _ = 1, 160 do
			if not inst.game then
				inst.gameAt, inst.gamePhase = nil, nil
				break
			end
			alive()
			t.wait(0.25)
		end
	end
	local function guard(boss: any, how: any): number
		local m = boss.m
		m.byCast, m.byMove, m.byBlow = how.cast, how.cast ~= nil, how.blow == true
		m.phaseAt = nil
		local n = select(1, m.guard(m, 100, false, kai.life))
		m.byCast, m.byBlow = nil, nil
		return n
	end

	if part("fights") then
		print("3. fights, as the mod menu opens them")
		local inst = fight("tb_tomb_s")
		if inst then
			local boss = inst.boss
			check(inst.storyDef == nil and boss.rules ~= nil and boss.rules.level == "S", "an S-rank boss has its rules", boss.rules and boss.rules.level)
			local n0 = t.mark()
			local out = {}
			for k = 1, 4 do
				table.insert(out, guard(boss, { cast = { id = "cleave", landed = {} } }))
			end
			check(out[1] == 100 and out[2] == 100 and math.abs(out[3] - 20) < 0.01 and math.abs(out[4] - 20) < 0.01, "the same move for the third time lands on a guard", table.concat(out, " "))
			local one = { id = "whirl", landed = {} }
			local other = guard(boss, { cast = one })
			check(other == 100 and guard(boss, { cast = one }) == 100 and guard(boss, { cast = one }) == 100, "another move opens it; many hits of one cast are one")
			guard(boss, { cast = { id = "whirl" } })
			guard(boss, { blow = true })
			check(guard(boss, { cast = { id = "whirl" } }) == 100, "and a plain blow in between is enough")
			guard(boss, { cast = { id = "whirl" } })
			guard(boss, {})
			check(guard(boss, { cast = { id = "whirl" } }) < 100, "what burns or strikes by itself changes nothing")
			local told, knows = 0, 0
			for _, d in t.pushesTo(kai.p, n0) do
				if type(d) == "table" and d.fx == "story" and string.find(d.line or "", "knows that move", 1, true) then
					told += 1
				elseif type(d) == "table" and d.fx == "bossKnows" then
					knows += 1
				end
			end
			check(told == 1 and knows >= 1, "it says so once, and it shows", told .. " and " .. knows)
			-- (and with the key itself: the same skill, cast three times)
			do
				local real = {}
				local under = boss.m.guard
				boss.m.guard = function(m, a, c, l)
					local cast = m.byCast
					local n, s = under(m, a, c, l)
					if cast then
						table.insert(real, { id = cast.id, cast = cast, share = n / math.max(1, a) })
					end
					return n, s
				end
				boss.rules.seen = setmetatable({}, { __mode = "k" }) :: any
				-- (the mod menu's own switches: no waiting, free MP)
				local who = { data = kai.session.profile.Data, target = kai.p, session = kai.session, admin = kai.p }
				Tools.fight.ops.switch(who, { id = "mana", on = true })
				Tools.fight.ops.switch(who, { id = "quick", on = true })
				local slot = nil
				for _, s in { "Q", "E", "R" } do
					slot = slot or (kai.p.Character:GetAttribute("Cooldown" .. s) and s)
				end
				for _ = 1, 1 do
					for _ = 1, 14 do
						alive()
						boss.m.hum.Health = boss.maxHp
						local r = boss.m.model.PrimaryPart.Position
						t.put(kai.p, V.new(r.X, kai.p.Character.PrimaryPart.Position.Y, r.Z + 6))
						event_:Fire(kai.p, "skill", { slot = slot or "Q", aim = { r.X, r.Y, r.Z } })
						t.wait(1)
					end
				end
				local casts, last, shares = 0, nil, {}
				for _, x in real do
					if x.cast ~= last then
						last = x.cast
						casts += 1
						shares[casts] = x.share
					end
				end
				check(casts >= 3 and shares[1] > 0.99 and shares[2] > 0.99 and shares[3] < 0.25, "pressed three times, the skill itself is caught", casts .. " casts: " .. string.format("%.2f %.2f %.2f", shares[1] or 0, shares[2] or 0, shares[3] or 0))
				boss.m.guard = under
				Tools.fight.ops.switch(who, { id = "mana", on = false })
				Tools.fight.ops.switch(who, { id = "quick", on = false })
			end
			-- its own thing, in its second stage
			check(BR.objective(inst) == nil, "in the first stage nothing is asked")
			boss.m.hum.Health = boss.maxHp
			toPhase(inst, 2)
			check(boss.rules.on == true and string.find(tostring(BR.objective(inst)), "from behind", 1, true) ~= nil, "in the second its own thing is asked for, at the top", BR.objective(inst))
			do
				local open_ = boss.rules.openUntil
				boss.rules.openUntil = 0
				quiet(inst)
				local front = boss.m.model.PrimaryPart
				t.put(kai.p, front.Position + front.CFrame.LookVector * 7)
				local alone = guard(boss, { blow = true })
				inst.game = { kind = "test" }
				local both, line = guard(boss, { blow = true }), BR.objective(inst)
				inst.game = nil
				check(math.abs(alone - T.OWN * 100) < 0.01 and both == 100 and line == nil, "while a boss moment is on it rests: never two demands at once", alone .. " " .. both)
				boss.rules.openUntil = open_
			end
			local view = D.view and D.view(inst, kai.p)
			check(view == nil or view.objective == BR.objective(inst), "and that is what the screen shows", view and view.objective)
		end
		-- every kind of rule, by what a player really does. ready: what they do; the blow is a real one
		local WAYS: { [string]: any } = {
			back = { "tb_tomb_s", function(_i, b)
				local r = b.m.model.PrimaryPart
				return r.Position - r.CFrame.LookVector * 7
			end },
			heavy = { "tb_giant_s", nil, "heavy" },
			string = { "tb_library_s", nil, "string" },
			dash = { "tb_obsidian_s", nil, "dash" },
			answer = { "tb_rift_s", nil, "answer" },
			still = { "tb_choir_s", nil, "still" },
			seal = { "tb_celestial_s", nil, "seal" },
			lit = { "tb_dyingstar_s" }, -- (one that fights from afar)
			after = { "tb_caldera_s", nil, "after" },
			turns = { "tb_upturned_s", nil, "turns" },
			["break"] = { "tb_lichtower_s", nil, "break" },
		}
		for _, kind in BossRules.KINDS do
			local way = WAYS[kind]
			local i = fight(way[1])
			if i then
				local b = i.boss
				toPhase(i, 2)
				quiet(i)
				local best = 0
				local m = b.m
				local worst = 1
				local under = m.guard
				m.guard = function(x, a, c, l)
					local n, s = under(x, a, c, l)
					if x.byBlow and a > 0 then
						best = math.max(best, n / a)
						worst = math.min(worst, n / a)
					end
					return n, s
				end
				check(b.rules.on and b.rules.own.rule == kind, kind .. ": " .. b.name .. " asks for it", b.rules.own and b.rules.own.rule)
				local r = m.model.PrimaryPart
				local function stand(at: any)
					local c = kai.p.Character.PrimaryPart
					t.put(kai.p, V.new(at.X, c.Position.Y, at.Z))
					c.CFrame = t.CFrame.lookAt(c.Position, V.new(r.Position.X, c.Position.Y, r.Position.Z))
				end
				local function press(what: string)
					local at = r.Position
					event_:Fire(kai.p, what, { aim = { at.X, at.Y, at.Z } })
				end
				local function front(): any
					return r.Position + r.CFrame.LookVector * (5 + (m.bulk or 1))
				end
				local hold = function() -- (it stands still for the test: where a player stands is what is tried)
					m.busyUntil, m.cool = h.now() + 5, h.now() + 5
					m.hum.Health = b.maxHp * 0.6
					alive()
				end
				-- first, what is not asked for
				if kind ~= "turns" and kind ~= "after" then
					for _ = 1, 3 do
						hold()
						b.rules.openUntil = 0
						local w = walking[kai.p]
						w.lastDash, w.counterStr = -10, 0
						local at = front()
						if kind == "lit" and b.rules.spot then -- (the side of it that the ring isn't on)
							local out = V.new(r.Position.X - b.rules.spot.X, 0, r.Position.Z - b.rules.spot.Z)
							at = r.Position + (if out.Magnitude > 0.1 then out.Unit else V.new(1, 0, 0)) * (5 + (m.bulk or 1))
						end
						stand(at + V.new(0, 0, 3)) -- (and on the move: not still)
						t.wait(0.2)
						stand(at)
						b.nextPattern = h.now() + 5
						press("attack")
						t.wait(0.9)
						t.wait(1.2)
					end
					check(worst < T.OWN + 0.01, kind .. ": a blow that isn't what it asks for stops at the guard", worst)
				end
				best = 0
				for try = 1, 14 do
					hold()
					local w = walking[kai.p]
					if kind == "lit" or kind == "seal" then
						-- (they walk into the ring and wait: it comes to them, by itself. Even one that fights from afar)
						m.busyUntil, m.cool = 0, 0
						for _ = 1, 60 do
							alive()
							b.nextPattern = h.now() + 5
							m.hum.Health = b.maxHp * 0.6
							local to = Harness.sentTo[m.hum] -- (no engine here: it is walked where its own head sends it)
							local d = to and V.new(to.X - r.Position.X, 0, to.Z - r.Position.Z)
							if d and d.Magnitude > 0.5 then
								m.model:PivotTo(t.CFrame.new(r.Position + d.Unit * math.min(d.Magnitude, 15 * 0.25)))
							end
							local spot = b.rules.spot
							if spot then
								stand(spot)
								if V.new(r.Position.X - spot.X, 0, r.Position.Z - spot.Z).Magnitude < 9 + (m.def.size or 1) then
									break
								end
							end
							t.wait(0.25)
						end
						press("attack")
						t.wait(1)
						if best > 0.99 then
							break
						end
						continue
					end
					stand(if way[2] then way[2](i, b) or front() else front())
					if kind == "heavy" then
						press("heavy")
						t.wait(1.6)
					elseif kind == "string" then
						for _ = 1, 4 do
							hold()
							press("attack")
							t.wait(0.45)
						end
						t.wait(1)
					elseif kind == "dash" then
						event_:Fire(kai.p, "dodge", { kind = "dash" })
						t.wait(0.25)
						press("attack")
						t.wait(1.5)
					elseif kind == "answer" then
						-- (its blow comes, they roll through it, and strike)
						w.invulnUntil = 0
						event_:Fire(kai.p, "dodge", { kind = "roll" })
						S.HunterLive.buffs.strikePlayer(m, kai.p, 5)
						t.wait(0.3)
						press("attack")
						t.wait(1.5)
					elseif kind == "still" then
						local spot = kai.p.Character.PrimaryPart.Position
						for _ = 1, 6 do
							hold()
							t.put(kai.p, spot)
							t.wait(0.25)
						end
						press("attack")
						t.wait(1)
					elseif kind == "after" then
						m.busyUntil, m.cool = 0, 0
						b.nextPattern = 0
						b.open = 0
						t.wait(2.2)
						for _ = 1, 4 do
							hold()
							stand(front())
							press("attack")
							t.wait(0.7)
						end
					elseif kind == "turns" then
						for _ = 1, 40 do
							hold()
							t.wait(0.25)
							if b.rules.lit then
								break
							end
						end
						stand(front())
						press("attack")
						t.wait(1)
					elseif kind == "break" then
						for _, x in table.clone(b.rules.things or {}) do
							for _ = 1, 40 do
								if x.hum.Health <= 0 then
									break
								end
								local at = x.model.PrimaryPart.Position
								alive()
								t.put(kai.p, V.new(at.X, kai.p.Character.PrimaryPart.Position.Y, at.Z + 4))
								event_:Fire(kai.p, "attack", { aim = { at.X, at.Y, at.Z } })
								t.wait(0.6)
							end
						end
						t.wait(0.5)
						hold()
						stand(front())
						press("attack")
						t.wait(1)
					else
						press("attack")
						t.wait(1)
					end
					if best > 0.99 then
						break
					end
				end
				check(best > 0.99, kind .. ": done as it asks, all of a blow gets through", best)
			end
		end
		-- the last tenth: once, and never skipped
		for _, id in { "tb_drowned_s", "tb_firstgate_s", "tb_dyingstar_s" } do
			local i = fight(id)
			if i then
				local b = i.boss
				local n0 = t.mark()
				toPhase(i, b.phases)
				b.m.phaseAt, b.m.inertUntil = nil, 0
				-- (one enormous blow: it stops at a tenth)
				b.m.hum:TakeDamage(select(1, b.m.guard(b.m, b.maxHp * 5, false, kai.life)))
				local share = b.m.hum.Health / b.maxHp
				check(share > 0.05 and share <= 0.101, id .. ": no blow skips its last tenth", share)
				local seen = 0
				for _ = 1, 200 do -- (a boss moment that is going on is let finish first)
					alive()
					t.wait(0.25)
					if not b.rules.lastDone then
						b.m.hum:TakeDamage(select(1, b.m.guard(b.m, b.maxHp * 0.02, false, kai.life)))
					end
					seen = math.max(seen, b.rules.lasts or 0)
					if b.rules.lastDone then
						break
					end
				end
				check(b.m.hum.Health > 0 and b.rules.lastDone == true and seen == 1, id .. ": it comes, and it stands until it is done", seen)
				b.m.hum.Health = b.maxHp * 0.09
				for _ = 1, 20 do
					alive()
					t.wait(0.5)
				end
				local calls, marks, hurry = 0, 0, 0
				local lastId = b.rules.lastId
				for _, d in t.pushesTo(kai.p, n0) do
					if type(d) == "table" and d.fx == "bossLast" then
						calls += 1
					elseif type(d) == "table" and d.fx == "telegraph" and d.motion == lastId then
						marks += 1
						hurry += if d.time < 0.9 then 1 else 0
					end
				end
				check(calls == 1 and b.rules.lasts == 1 and marks >= 2 and hurry == 0, id .. ": exactly once, marked on the floor", calls .. " " .. marks .. " " .. hurry)
				b.m.inertUntil = 0
				b.m.hum:TakeDamage(select(1, b.m.guard(b.m, b.maxHp, false, kai.life)))
				t.wait(1)
				check(b.m.hum.Health <= 0, id .. ": and then it can fall", b.m.hum.Health)
			end
		end
		-- its own attack comes by itself, and nothing at S is marked for less than 0.9 seconds
		do
			local i = fight("tb_kingsroad_s")
			if i then
				local b = i.boss
				local n0 = t.mark()
				toPhase(i, 4)
				for _ = 1, 160 do
					alive()
					b.m.hum.Health = b.maxHp * 0.24
					t.wait(0.5)
				end
				local own, quick, all = 0, {}, 0
				local landed, bare = 0, {}
				for _, d in t.pushesTo(kai.p, n0) do
					if type(d) == "table" and d.fx == "telegraph" and d.source == "boss" then
						all += 1
						own += if d.motion == "kings_lanes" then 1 else 0
						if d.time < 0.9 then
							quick[string.format("%.2f %s", d.time, d.shape)] = true
						end
					elseif type(d) == "table" and d.fx == "telegraphEnd" and d.motion and Moves.MOVES[d.motion] then
						-- (what client/BossRuleFx draws the landing from)
						landed += 1
						local whole = d.at and (d.shape == "circle" and d.radius or d.shape == "ring" and d.radius and d.inner or d.shape == "line" and d.dir and d.length and d.width or d.shape == "cone" and d.dir and d.radius and d.angle)
						if not whole then
							bare[d.motion .. " " .. tostring(d.shape)] = true
						end
					end
				end
				check(landed >= 7 and next(bare) == nil, "and lands on every screen with all its look is drawn from", next(bare) or landed)
				check(own >= 7 and (b.rules.done or {}).kings_lanes ~= nil, "its own attack comes by itself", own .. " of " .. all)
				check(next(quick) == nil, "and nothing it does is marked for less than 0.9 seconds", next(quick))
			end
		end
	end

	if part("who") then
		print("4. who gets nothing")
		for _, x in { { "tb_library_b", "crisis" }, { "tb_tomb_c", "normal" }, { "tb_tomb_b", "extreme" } } do
			local i = Bosses[x[1]] and fight(x[1], x[2])
			if i then
				check(i.rank <= 4 and i.boss.rules == nil and i.boss.m.guard == D.guardHit, x[1] .. " on " .. x[2] .. ": as it was", i.rank)
			end
		end
		local i = fight("tb_library_a", "normal")
		if i then
			local r = i.boss.rules
			check(i.rank == 5 and r and r.own and not r.learns and not r.last and not r.list and r.shut == 1 and r.paid > 1 and r.own.say == BossRules.GIFT[r.own.rule], "an A-rank on Medium: its own thing alone, and only a gift", r and r.shut)
			local out = {}
			for _ = 1, 4 do
				table.insert(out, guard(i.boss, { cast = { id = "cleave" } }))
			end
			check(out[4] == 100, "it learns nothing", out[4])
			-- (in the stage its own thing is up: whoever does nothing about it loses nothing)
			toPhase(i, 2)
			kai.p.Character:SetAttribute("String", "")
			check(r.on and guard(i.boss, { blow = true }) >= 100, "leaving it alone costs nothing", r.on)
		end
		i = fight("tb_opera_a", "normal")
		if i then
			check(i.boss.rules and i.boss.rules.own == nil, "and about half of them have nothing at all")
		end
		i = fight("tb_library_a", "crisis")
		if i then
			local r = i.boss.rules
			check(r and r.own and r.learns and r.last and r.list, "on Hard it has all four")
		end
	end

	if part("brings") then
		print("4b. a boss that brings its own")
		-- (from its own server file: any rank, any difficulty, a rule in code)
		local calls = { start = 0, step = 0, stop = 0 }
		local got: any = nil
		BossRules.add("tb_tomb_d", {
			always = true,
			big = true,
			own = { say = "Put weight on the plates!", ask = "Fill the plates", phase = 1, start = function(c)
				calls.start += 1
				c.data.full = false
			end, step = function(c, _now, _dt)
				calls.step += 1
				if c.data.full then
					c.open(2)
				end
			end, take = function(c, hit)
				got = hit
				return if c.data.full then 1 else 0.1
			end, stop = function()
				calls.stop += 1
			end },
			moves = { "tides", { id = "mine", say = "Look out!", pose = "slam", secs = 1.2, run = function(c)
				c.mark("circle", c.there, { radius = 9 }, 1, 1)
			end } },
			last = { say = "The last of it!", pose = "slam", secs = 1.5, run = function(c)
				c.mark("circle", c.here, { radius = 20 }, 1.4, 1)
			end },
		})
		local i = fight("tb_tomb_d", "easy")
		if i then
			local b = i.boss
			t.wait(1)
			check(b.rules and b.rules.on and calls.start == 1 and calls.step >= 2 and i.rank == 2, "at D-rank, on Easy, its own rule runs from the first stage", calls.start .. " " .. calls.step)
			local shut = guard(b, { cast = { id = "cleave" } })
			check(math.abs(shut - 10) < 0.01 and got.move == "cleave" and got.player == kai.p, "its code says how much gets through, and is told who struck and with what", shut)
			check(string.find(tostring(BR.objective(i)), "fill the plates", 1, true) ~= nil and BR.big(i), "its line stands at the top", BR.objective(i))
			local n0 = t.mark()
			local mine, tides = 0, 0
			for _ = 1, 24 do -- (every third turn is one of its own: two of those, however slow it is on Easy)
				for _ = 1, 10 do
					alive()
					b.m.hum.Health = b.maxHp
					t.wait(0.5)
				end
				mine, tides = 0, 0
				for _, d in t.pushesTo(kai.p, n0) do
					if type(d) == "table" and d.fx == "telegraph" then
						mine += if d.motion == "mine" then 1 else 0
						tides += if d.motion == "tides" then 1 else 0
					end
				end
				if mine > 0 and tides > 0 then
					break
				end
			end
			check(mine > 0 and tides > 0, "its attacks come in turn", mine .. " and " .. tides)
			toPhase(i, 2)
			check(calls.stop == 1 and not b.rules.on, "and its rule ends with its stage", calls.stop)
			b.m.phaseAt = nil
			b.m.hum.Health = b.maxHp * 0.09
			for _ = 1, 100 do
				alive()
				t.wait(0.3)
				if b.rules.lastDone then
					break
				end
			end
			check(b.rules.lasts == 1, "its last tenth is its own", b.rules.lasts)
		end
		-- (from its row in Bosses*.luau: a rule by name)
		Bosses.tb_tomb_c.rules = { always = true, own = { rule = "heavy", say = "Only a heavy blow gets in!", phase = 1 }, last = false }
		i = fight("tb_tomb_c", "normal")
		if i then
			t.wait(1)
			local r = i.boss.rules
			check(r and r.on and r.own.rule == "heavy" and not r.last and math.abs(guard(i.boss, { blow = true }) - T.OWN * 100) < 0.01, "a `rules` field in its row does the same", r and r.own and r.own.rule)
		end
		Bosses.tb_tomb_c.rules = nil
		-- (the Weigher runs his whole fight himself: nothing of this comes on top of it)
		i = fight("measure_weigher", "extreme")
		if i then
			local r = i.boss.rules
			check(i.boss.own == "weigher" and (r == nil or r.learns and not r.own and not r.last), "the Weigher keeps to his own rules (he learns, like all of them; nothing else of this)", i.boss.own)
		end
	end

	if part("crown") then
		print("5. the SS+ trial and the Crown Gate")
		local CT = D.classTrial
		local function opens(tier: number, card: string): any
			D.leave(kai.p)
			t.wait(8)
			local l = kai.life
			l.battle, l.battleWith, l.battleDone, l.pending, l.run = nil, nil, nil, nil, nil
			l.queue = {}
			l.flags["up_ready_" .. tier] = true
			t.walk(kai)
			sim:forceEvent(l, card)
			sim:view(l)
			l.flags["up_ready_" .. tier] = true
			kai.call("choose", { index = 1 })
			t.wait(1)
			return D.of(kai.p)
		end
		local _ = CT
		local U = S.HunterLive.upgrades
		local tierOf, view = U.tierOf, U.view
		for _, x in { { 1, "bl_trial_1", false }, { 2, "bl_trial_2", true }, { 3, "bl_trial_3", true }, { 3, "bl_crown_gate", true } } do
			if x[2] == "bl_crown_gate" then
				local st = S.HunterLive.progress.stateOf(kai.session)
				st.up = { [S.HunterLive.classKeyOf and S.HunterLive.classKeyOf(kai.session) or "fighter"] = 3 }
				U.tierOf = function()
					return 3
				end
				kai.life.flags.up_monarch = true
			end
			local i = opens(x[1], x[2])
			if not i then
				check(false, x[2] .. " opens")
				continue
			end
			for _ = 1, 500 do
				local room = i.rooms[i.at]
				t.put(kai.p, room.layout.center + V.new(0, 3, 0))
				alive()
				if i.boss and not i.boss.mid and (i.boss.m.inertUntil or 0) < h.now() then
					break
				end
				if room.kind ~= "boss" and room.state == "active" then
					D.roomDone(i, room, h.now())
				end
				t.wait(0.5)
			end
			local b = i.boss
			if not b then
				check(false, x[2] .. ": its boss comes out", i.at .. " " .. tostring(i.state))
				continue
			end
			check((b.rules ~= nil) == x[3] and BR.big(i) == x[3], x[2] .. (if x[3] then ": the big attacks, and a last tenth" else ": as it was"))
			if not x[3] then
				-- (a story's own boss that brings its rule keeps it there: the arc's)
				BossRules.add(b.id or b.name, { always = true, big = true, own = { rule = "still", say = "Stand still, then strike!", phase = "all" } })
				BR.begin(i, i.rooms[i.at])
				for _ = 1, 40 do -- (once its entrance is over)
					alive()
					t.wait(0.5)
					if b.rules and b.rules.on then
						break
					end
				end
				check(b.rules ~= nil and b.rules.on and b.rules.own.rule == "still" and BR.big(i), x[2] .. ": but one that brings its own rule has it in a story's Gate too", string.format("on %s, %s, big %s, stage %s, held %.1f", tostring(b.rules and b.rules.on), tostring(b.rules and b.rules.own and b.rules.own.rule), tostring(BR.big(i)), tostring(b.phase), (b.m.inertUntil or 0) - h.now()))
			elseif b.rules then
				check(b.rules.own == nil and b.rules.last ~= nil and b.m.trialRule ~= nil, x[2] .. ": beside the guards it had", b.m.trialRule)
				toPhase(i, b.phases)
				for _ = 1, 60 do
					alive()
					b.m.hum.Health = b.maxHp * 0.3
					t.wait(0.5)
				end
				local big = 0
				for _, id in { "nova", "lattice", "meteor", "chase" } do
					big += b.moves[id] or 0
				end
				check(big > 0, x[2] .. ": it does the big ones", big)
				b.m.hum.Health = b.maxHp * 0.09
				b.m.inertUntil = 0
				for _ = 1, 40 do
					alive()
					t.wait(0.5)
					if b.rules.lastDone then
						break
					end
				end
				check(b.enraged == true and b.rules.lasts == 1, x[2] .. ": the last rage, and the last tenth, once", tostring(b.enraged) .. " " .. tostring(b.rules.lasts))
			end
		end
		U.tierOf, U.view = tierOf, view
	end

	if part("blink") then
		print("6. out of the dark, and out of the floor")
		D.leave(kai.p)
		t.wait(8)
		t.walk(kai)
		local Npcs = S.HunterLive.npcs
		local root = kai.p.Character.PrimaryPart
		for _, x in { { "blink", "phase_weaver" }, { "burrow", "burrower" } } do
			local kind = nil
			for k, d in h.require(h.sharedRoot.Hunter.Monsters).DEFS do
				if d.sp and table.find(d.sp, x[1]) and (kind == nil or k < kind) then
					kind = k
				end
			end
			local m = Npcs.spawnMonster(4, root.Position + V.new(0, 0, -20), nil, kind, true)
			m.boss = true
			m.hum.MaxHealth, m.hum.Health = 1e9, 1e9
			m.def = table.clone(m.def)
			m.def.sp = { x[1] }
			local n0, rings = t.mark(), {}
			for _ = 1, 160 do
				t.wait(0.1)
				hum().Health = hum().MaxHealth
			end
			for _, d in t.pushesTo(kai.p, n0) do
				if type(d) == "table" and d.what == "tele_ring" then
					table.insert(rings, tonumber(d.t) or 0)
				end
			end
			local least = math.huge
			for _, s in rings do
				least = math.min(least, s)
			end
			check(#rings > 0 and least >= 0.9, x[1] .. ": a boss's ring is there for 0.9 seconds before it strikes (" .. tostring(kind) .. ")", #rings .. " rings, " .. tostring(least))
			pcall(Npcs.removeMonster, m)
			t.wait(1)
		end
	end
end)
