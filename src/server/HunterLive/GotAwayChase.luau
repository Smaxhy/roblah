--[[
	THE CHASE AND THE DEN of the one that got away (server/HunterLive/GotAway has the fight itself; the cards behind
	these two story Gates are Games/BitLeveling/GotAwayCards; a story whose def has `away` is one of them).

		Chase.install(H, G, K)       K: GotAway's own hands (body, speak, say, rootOf, ...). It gives G:
		  G.party(inst, b)           who comes in: nobody when you went alone, two who met it when you got help
		  G.takes(inst, room)        the last door: it is behind it, and not the Gate's own boss
		  G.turn(ga, phase, now)     its den: it changes
		  G.down(ga, now)            its den: it is beaten, and whose life it is says how it ends
		  G.choose(inst, player, n)  1 finish it, 2 let it go, 3 the third way
		  G.over(inst, outcome)      the Gate is over: what the life keeps of it

	THE CHASE  a clock from the first hall on. In each hall you see it once, at the far door, with who it has. Too late
	at the last door, and it is alone there. THE DEN  one hall, and then the last fight, in three parts.
]]
local Signs = require(script.Parent:WaitForChild("GotAwaySigns")) :: any

local Chase = {}
Chase.TUNE = {
	clock = { run = 170, team = 130 }, -- seconds, from the first hall to the last door
	glimpse = 2.6, -- (how long you see it at the far door)
	ahead = { 3.6, 2.7 }, -- (and filmed: in the first hall, in the second)
	turn = 3, -- (its change, filmed)
	fall = 0.05, -- (of its Health: then it is down)
	ask = 45, -- (seconds to say how it ends; then it is let go)
	again = 9, -- (LATER was pressed: asked again)
	done = 4.8, -- (the end, filmed)
	fed = 1.15, -- (its Health at the den, when you gave it what it wanted)
}
Chase.HELP = { "Big Anouk", "Corporal Dace", "Sister Ferro", "Young Pim", "Tall Ottilie", "Barge Mikkel" }
-- how it carries whoever it has, on its way through the halls (client/GotAwayScenes, ga_ahead). Not in here: they can't be seen
Chase.CARRY = { latchkey = "back", threecount = "shoulder", shears = "side", sevenlights = "side", nobody = "arm", tumbledown = "side", nib = "head", sunday = "arm" }
Chase.FIN = { "ended", "freed", "third" }

function Chase.install(H: any, G: any, K: any)
	local D, L, S, sim, Npcs, GA = H.D, H.L, H.S, H.sim, H.Npcs, G.GA
	local T = Chase.TUNE
	G.CHASE = T
	local say, rootOf, flat = K.say, K.rootOf, K.flat

	local function awayOf(inst: any): any
		local def = inst.story and D.storyDefs and D.storyDefs[inst.story]
		return def and def.away or nil
	end
	G.awayOf = awayOf
	local function hostOf(inst: any): (any, any)
		local life = inst.host and inst.lifeRefs and inst.lifeRefs[inst.host] or inst.hostLife
		return inst.host, life
	end
	local function standAt(inst: any, name: string, look: any, at: Vector3, face: Vector3): any
		local ok, r = pcall(Npcs.responder, "hunter", at + Vector3.new(0, 3, 0), face, H.lookFor(look))
		if not ok or not r then
			return nil
		end
		r.kind, r.fighter = "captive", false
		r.hum.WalkSpeed = 0
		r.model.Name = name
		inst.extras = inst.extras or {}
		table.insert(inst.extras, r)
		return r
	end
	local function lookOf(life: any, rel: any): any
		local P = S.Engine and S.Engine.Party
		local ok, look = pcall(function()
			return P.lookOf(sim, life, rel)
		end)
		return { name = rel.first, key = "ga:" .. tostring(rel.first), look = if ok then look else nil }
	end

	-- ── who comes in ──
	function G.party(inst: any, b: any)
		local away = awayOf(inst)
		if not away or away.stage ~= "c" then
			return
		end
		if away.how ~= "team" then
			b.allies, inst.alliesIn = nil, true
			return
		end
		local _, life = hostOf(inst)
		local row = GA.byId[away.id]
		local second = Chase.HELP[GA.hash(tostring(life and life.id) .. away.id) % #Chase.HELP + 1]
		b.allies = {
			{ name = row.see.left[1], rank = 3, class = "tanker", key = "ga_left_" .. away.id, hp = 1, maxHp = 1 },
			{ name = second, rank = 3, class = "healer", key = "ga_" .. second, hp = 1, maxHp = 1 },
		}
	end

	-- ── the chase ──
	local function begin(inst: any, away: any)
		local player, life = hostOf(inst)
		if not life then
			return
		end
		local keep = GA.state(life)
		if keep.id ~= away.id then
			keep.id = away.id
		end
		local row = GA.byId[away.id]
		local run: any = { stage = away.stage, how = away.how, life = life, player = player, keep = keep, row = row, tale = GA.Tales[row.id], seen = {} }
		inst.gaRun = run
		if away.stage == "c" then
			local rel = GA.person(sim, life)
			run.rel, run.who = rel, rel.first
			keep.c = away.how
			local first = inst.rooms[1]
			if away.how == "trade" then
				-- (it keeps its word: they stand inside the first door, and will wait there)
				local at = first.layout.near or first.layout.center
				local c = first.layout.center
				local side = flat(c - at)
				side = if side.Magnitude > 1 then side.Unit else Vector3.new(0, 0, -1)
				local p = Vector3.new(at.X, first.layout.floorY, at.Z) + side * 6 + Vector3.new(-side.Z, 0, side.X) * 9
				run.person = standAt(inst, rel.first, lookOf(life, rel), p, at)
				say(inst, rel.first, G.words(run, run.tale.free), "party")
				say(inst, "", row.name .. " kept its word. It's waiting at the last door, for you.", "info")
			end
		else
			say(inst, "", G.words(run, row.see.den), "info")
		end
	end
	function G.words(run: any, text: string): string
		return GA.fill(text, run.keep, { who = run.who or (run.keep.took and run.keep.took.who) or "your friend", you = tostring(run.life.first or "you") })
	end
	-- it, at the far door, for as long as it takes to say so
	local function glimpse(inst: any, room: any, run: any, k: number)
		local lay = room.layout
		local far, near = lay.far or lay.center, lay.near or lay.center
		local way = flat(far - near)
		way = if way.Magnitude > 1 then way.Unit else Vector3.new(0, 0, -1)
		local at = Vector3.new(far.X, lay.floorY, far.Z) - way * 12
		local m = K.body(inst, room, run.row, "c", at)
		if m then
			local i = table.find(room.monsters, m)
			if i then
				table.remove(room.monsters, i)
			end
			room.total = math.max(0, (room.total or 1) - 1)
			if run.how ~= "trade" then
				-- (down the hall and close to it, as it goes through the door with them: nobody in here moves meanwhile,
				-- and the clock waits)
				local secs = T.ahead[k]
				local holder = nil
				local carry = Chase.CARRY[run.row.id]
				if carry then
					holder = Instance.new("Folder")
					holder.Name = "GotAwayCarried"
					Signs.somebody(holder, CFrame.new(at - way * 6), H.lookFor(lookOf(run.life, run.rel)), carry == "back" or carry == "shoulder")
					holder.Parent = inst.layout.model or workspace
				end
				H.hold(inst, room, secs)
				run.untilT = run.untilT and run.untilT + secs
				G.film(inst, m, run.row, {
					staging = "ga_ahead", stage = "c", face = near, to = H.standing(inst), hold = secs, kicker = if k == 1 then "IT HAS " .. string.upper(run.who) else "STILL AHEAD OF YOU",
					sub = if k == 1 then "Get to the last door before it does" else "Don't stop for anything", plus = { carried = holder and holder:FindFirstChild("Person"), carry = carry, turn = k },
					after = function()
						if holder then
							holder:Destroy()
						end
					end,
				})
				say(inst, "", G.words(run, run.tale.ahead[k]), "danger")
				return
			end
			m.guard = function(): (number, boolean?)
				return 0, true
			end
			m.inertUntil = os.clock() + T.glimpse + 1
			pcall(Npcs.face, m.model, near)
			task.delay(T.glimpse * 0.45, function()
				pcall(function()
					m.hum.WalkSpeed = 46
					Npcs.face(m.model, far + way * 20)
					m.hum:MoveTo(far + way * 14)
				end)
			end)
			task.delay(T.glimpse, function()
				local r = m.model and m.model.PrimaryPart
				if r then
					H.fxTo(inst, "gaGone", { at = H.v3t(r.Position) })
				end
				pcall(Npcs.removeMonster, m)
			end)
			H.fxTo(inst, "gaCome", { at = H.v3t(at), id = run.row.id, time = 0.8 })
		end
		if run.how ~= "trade" then
			say(inst, "", G.words(run, run.tale.ahead[k]), "danger")
		end
	end
	-- (every step, from G.tick)
	function G.chase(inst: any, now: number)
		local run = inst.gaRun
		if not run then
			local away = awayOf(inst)
			if away and not inst.gaNoRun then
				inst.gaNoRun = true
				begin(inst, away)
			end
			return
		end
		if run.stage ~= "c" then
			return
		end
		local room = inst.rooms[inst.at]
		if room and room.kind ~= "boss" and room.state == "active" and not run.seen[room.index] then
			run.seen[room.index] = true
			if not run.untilT and T.clock[run.how] then
				run.untilT = now + T.clock[run.how]
			end
			local ok, err = pcall(glimpse, inst, room, run, math.min(2, room.index))
			if not ok then
				warn("[GotAway] ahead: " .. tostring(err))
			end
		end
		if run.untilT and not run.late and not run.there then
			if now >= run.untilT then
				run.late = true
				say(inst, "", "Far ahead of you, a door shuts. You're too late.", "danger")
				H.tell(inst)
			elseif run.untilT - now < 30 and not run.hurry then
				run.hurry = true
				say(inst, "", string.format("Half a minute, and %s is gone. Run!", run.who), "danger")
			end
			if math.ceil(run.untilT - now) ~= run.shown then
				run.shown = math.ceil(run.untilT - now)
				if run.shown % 5 == 0 or run.shown < 12 then
					H.tell(inst)
				end
			end
		end
	end
	function G.chaseLine(inst: any): string?
		local run = inst.gaRun
		if not run or inst.done then
			return nil
		elseif run.stage == "b" then
			return "Find " .. run.row.name
		elseif run.how == "trade" then
			return "It's waiting at the last door"
		elseif run.late then
			return "Too late for " .. run.who .. ". It's still in there"
		elseif run.untilT and not run.there then
			local left = math.max(0, math.ceil(run.untilT - os.clock()))
			return string.format("It has %s! Reach the last door (%d:%02d)", run.who, left // 60, left % 60)
		end
		return "It has " .. run.who .. "!"
	end

	-- ── the last door ──
	function G.takes(inst: any, room: any): boolean
		local away = awayOf(inst)
		if not away or room.kind ~= "boss" then
			return false
		end
		if not inst.gaRun then
			inst.gaNoRun = true
			begin(inst, away)
		end
		local run = inst.gaRun
		if not run then
			return false
		end
		run.there = true
		-- (nobody else is in there: this is between the two of you)
		for _, m in table.clone(room.monsters or {}) do
			pcall(Npcs.removeMonster, m)
		end
		room.monsters, room.total, room.waves, room.wave = {}, 0, {}, 1
		local lay = room.layout
		local spot = lay.bossSpot or lay.center
		local way = flat(spot - (lay.near or lay.center + Vector3.new(0, 0, 10)))
		way = if way.Magnitude > 1 then way.Unit else Vector3.new(0, 0, -1)
		local side = Vector3.new(-way.Z, 0, way.X)
		if run.stage == "c" and not run.late and run.how ~= "trade" then
			local p = Vector3.new(spot.X, lay.floorY, spot.Z) + way * 12 + side * 13
			run.person = standAt(inst, run.who, lookOf(run.life, run.rel), p, spot - way * 20)
		elseif run.stage == "b" then
			-- everything it ever took, in one heap, with yours on top
			local ok, heap = pcall(Signs.heap, run.row, CFrame.lookAt(Vector3.new(spot.X, lay.floorY, spot.Z) + way * 15 - side * 14, Vector3.new(spot.X, lay.floorY, spot.Z) - way * 6), run.keep)
			if ok and heap then
				heap.Parent = inst.layout.model or workspace
			end
		end
		local ok = G.start(inst, room, run.stage, { player = run.player, life = run.life })
		if ok and inst.ga then
			inst.ga.run = run
			inst.ga.fed = run.stage == "b" and run.keep.c == "trade" or nil
		end
		return ok
	end

	-- ── its den: it changes, and it ends ──
	function G.turn(ga: any, phase: number, now: number)
		local inst = ga.inst
		ga.phase, ga.boss.phase, ga.i = phase, phase, 0
		K.pull(ga.m)
		H.hold(inst, ga.room, T.turn, true)
		ga.step, ga.untilT = "film", now + T.turn
		local line = G.words(ga.run or { keep = ga.keep, life = ga.life }, if phase == 2 then ga.row.see.two else ga.row.see.three)
		local root = ga.m.model.PrimaryPart
		H.cineTo(inst, { kind = "bossPhase", boss = ga.row.kind, theme = inst.theme, seen = false, at = root and H.v3t(root.Position) or nil, title = ga.row.name, line = line, phase = phase, of = 3, rank = inst.rank, monster = ga.row.kind, hold = T.turn, ga = ga.row.id })
		ga.m.model:SetAttribute("Phase", phase)
		H.tell(inst)
	end
	local function ask(ga: any)
		local words = G.words(ga.run or { keep = ga.keep, life = ga.life }, ga.row.see.down)
		ga.askAt = os.clock() + T.again
		L.event:FireClient(ga.host, { lifeTalk = { key = "ga:" .. ga.inst.id, name = ga.row.name, title = "The end of it", text = words, again = true, choices = {
			{ i = 1, label = "Finish it", hint = "It never comes back. Neither does anything like it.", shut = true },
			{ i = 2, label = "Let it go", hint = "It leaves this city for good.", shut = true },
			{ i = 3, label = ga.row.third.text, go = true, shut = true },
		} } })
	end
	function G.down(ga: any, now: number)
		ga.step, ga.untilT = "down", now + T.ask
		ga.nextAt = math.huge
		K.pull(ga.m)
		local inst = ga.inst
		for id, t in inst.teles or {} do
			if t.m == ga.m then
				inst.teles[id] = nil
			end
		end
		ga.m.model:SetAttribute("Asleep", true)
		K.speak(ga, ga.row.see.down, "info")
		ga.askAt = now + 1.6
		H.tell(inst)
	end
	function G.waiting(ga: any, now: number)
		if now >= ga.untilT or not ga.host.Parent or ga.inst.players[ga.host] ~= "in" then
			G.ending(ga, "freed", now)
		elseif now >= ga.askAt then
			ask(ga)
		end
	end
	function G.ending(ga: any, fin: string, now: number)
		if ga.fin then
			return
		end
		local inst = ga.inst
		ga.fin, ga.why = fin, "hurt"
		pcall(function()
			-- (nobody answered, or somebody is gone: its question goes before the film)
			L.event:FireClient(ga.host, { lifeTalk = { key = "ga:" .. inst.id, shut = true } })
		end)
		ga.step, ga.untilT = "gone", now + T.done
		ga.m.model:SetAttribute("Asleep", nil)
		if ga.run then
			ga.run.fin = fin
		end
		ga.keep.took = ga.keep.took or { k = "ribbon" }
		H.hold(inst, ga.room, T.done, true)
		K.goesHome(ga)
		local root = ga.m.model.PrimaryPart
		H.cineTo(inst, {
			kind = "bossIntro", boss = ga.row.kind, theme = inst.theme, staging = "ga_end", seen = false, at = H.v3t(root and root.Position or ga.at), look = H.lookAt(ga.room),
			title = if fin == "ended" then "It's over" elseif fin == "freed" then "You let it go" else ga.row.third.text, sub = string.upper(string.sub(GA.thing(ga.keep), 1, 1)) .. string.sub(GA.thing(ga.keep), 2) .. " is back where it belongs",
			kicker = ga.row.name, rank = inst.rank, monster = ga.row.kind, scale = ga.row.size[4], hold = T.done, ga = ga.row.id, fin = fin, plain = true,
		})
		if fin == "third" then
			say(inst, "", G.words(ga.run or { keep = ga.keep, life = ga.life }, ga.row.third.done), "info")
		end
		H.tell(inst)
	end
	function G.choose(inst: any, player: any, n: any): any
		local ga = inst and inst.ga
		if not ga or ga.step ~= "down" or player ~= ga.host then
			return { ok = false, error = "That's over." }
		end
		local fin = Chase.FIN[tonumber(n) or 0]
		if not fin then
			return { ok = false, error = "Pick one of the three." }
		end
		G.ending(ga, fin, os.clock())
		return { ok = true, went = true }
	end
	-- (the panel's answers: every key of ours begins with "ga:")
	local wrapped = false
	function G.wrap()
		if wrapped or not S.handlers then
			return
		end
		wrapped = true
		local was = S.handlers.lifeTalk
		S.handlers.lifeTalk = function(p: any, session: any, q: any): any
			if type(q) == "table" and type(q.key) == "string" and string.sub(q.key, 1, 3) == "ga:" then
				return G.choose(D.of(p), p, q.n)
			end
			return if was then was(p, session, q) else { ok = false, error = "They've gone." }
		end
	end

	-- ── the Gate is over ──
	function G.over(inst: any, outcome: string)
		local run = inst.gaRun
		if not run or run.settled then
			return
		end
		run.settled = true
		local out = if run.stage == "c" then { won = outcome == "won", late = run.late == true, how = run.how } else { fin = if outcome == "won" then run.fin or "freed" else nil }
		local report = sim.newReport()
		run.said = GA.over(sim, run.life, run.stage, out, report)
		if run.stage == "c" and run.person and run.person.model.Parent and outcome == "won" then
			say(inst, run.who, G.words(run, run.tale.free), "party")
		end
		if run.stage == "b" and outcome == "won" then
			say(inst, "", string.format("%s: it's yours, with its name on it.", run.tale.weapon.name), "good")
		end
		local session = S.sessions[run.player]
		if session and S.lifeResponse then
			local ok, res = pcall(S.lifeResponse, session, report)
			if ok and type(res) == "table" then
				pcall(S.pushTo, run.player, res)
			end
		end
	end
end

return Chase
