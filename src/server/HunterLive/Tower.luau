-- Each floor is one ordinary dungeon room. The run is server-only and holds
-- no saved battle, so a reconnect cannot leave a life waiting on a missing room.
local Weekly = require(script.Parent:WaitForChild("WeeklyGate"))
local Tower = {}
local LIMIT, REST, INTERVAL = 120, 6, 15
local RULES = { "Double packs", "Fast feet", "No potions" }

function Tower.plan(types, floor, drill, week)
	local rank = if week then 2 else math.min(6, math.ceil(floor / 5))
	local choices = {}
	local places = types.candidates({ rank = rank })
	for _, place in places do
		local keeper = types.bossFor(place.id, rank, false)
		if keeper then
			table.insert(choices, { place.id, keeper })
		end
	end
	local choice = choices[1 + ((week and week.index or floor) - 1) % #choices]
	local boss = week ~= nil or floor % 10 == 0
	local rule = floor % 5 == 0 and RULES[1 + (floor / 5 - 1) % #RULES] or nil
	local title = (if drill then "Practice" else "Tower") .. " · Floor " .. floor
	return {
		floor = floor, rank = rank, drill = drill, rule = rule, dry = rule == RULES[3], bossFloor = boss,
		title = title, dungeon = choice[1], practice = true,
		stages = { { kind = if boss then "boss" else "halls", boss = choice[2], name = title } },
	}
end

-- Keep short-lived floors outside the 32 rotating raid sites. A slow party
-- may still be fighting after distant solo runs have used all 32 sites.
function Tower.origin(slot)
	return Vector3.new(15000 + (slot % 8) * 900, -1600, 6000 + math.floor(slot / 8) * 1100)
end

function Tower.waves(inst, players)
	local t = inst.tower
	if t.weekly then return { if t.weekly.pack then 4 else 2 } end
	local count = (if t.bossFloor then 1 else 2) + math.min(3, players - 1)
	local n = if t.rule == RULES[1] then 2 * count else count
	return { n, n, n, n, n }
end

function Tower.tune(inst, m, players)
	local t = inst.tower
	if t.weekly then return Weekly.tune(t.weekly, m) end
	local step = (t.floor - 1) % 5
	local beyond = math.max(0, t.floor - 30)
	-- The ordinary dungeon handles boss party scaling. Add fewer bodies than
	-- players on large teams, and scale their endurance to cover the difference.
	local scale = (0.95 + 0.18 * step) * (1 + beyond * 0.24)
	local hp = m.hum.MaxHealth * scale * (1 + 0.14 * (players - 1))
	m.hum.MaxHealth = hp
	m.hum.Health = hp
	m.def = table.clone(m.def)
	m.def.dmg *= (0.84 + 0.08 * step) * (1 + 0.085 * beyond)
	m.def.aggro = math.max(m.def.aggro or 0, 180)
	if t.rule == RULES[2] then
		m.baseSpeed = (m.baseSpeed or m.hum.WalkSpeed) * 1.4
		m.hum.WalkSpeed = m.baseSpeed
	end
end

function Tower.waveDue(room, now)
	return now >= room.wokeAt + (room.wave or 1) * INTERVAL
end

function Tower.seconds(room, now)
	return if room.wokeAt then math.max(0, math.ceil(room.wokeAt + (room.limit or LIMIT) - now)) else room.limit or LIMIT
end

function Tower.objective(inst, room, now, original)
	local t = inst.tower
	if t.weekly then
		if t.moveAt then return t.result end
		return Tower.seconds(room, now) .. "s · " .. t.rule
	end
	if t.moveAt then
		return "Floor cleared! Next floor in " .. math.max(0, math.ceil(t.moveAt - now)) .. "s"
	end
	if not room.wokeAt then return original end
	local left = Tower.seconds(room, now)
	local wave = room.wave or 1
	local toWave = math.ceil(room.wokeAt + wave * INTERVAL - now)
	local goal = if wave < #room.waves and toWave > 0 then "Wave " .. (wave + 1) .. " in " .. toWave .. "s"
		elseif inst.boss and inst.boss.m.hum.Health > 0 then "Defeat the boss" else "Clear the floor"
	return left .. "s left · " .. goal .. (if t.rule then " · " .. t.rule else "")
end

function Tower.install(e)
	local D, L, S = e.D, e.L, e.S
	local T = {}
	local ready, busy, building = {}, {}, {}
	local function best(data)
		return math.max(0, tonumber(data.bests and data.bests.tower) or 0)
	end
	local function available(p, session)
		local life = session and L.lifeOf(session)
		local ch = p.Character
		return p.Parent and session and session.openingFinished and life and life.alive
			and life.age >= 12 and life.flags.licensed and not (life.pending or life.battle or life.battleWith
				or life.run or life.duel or (ch and ch:GetAttribute("Arena")))
	end
	local function crewOf(p)
		return S.Crews.crewOf(p.UserId)
	end
	local function consent(p, crew)
		local r = ready[p]
		return r and r.crew == crew and r.leader == crew.leader and r.life == L.lifeOf(S.sessions[p])
			and os.clock() < r.untilAt
	end
	function T.view(p)
		local session = S.sessions[p]
		if not available(p, session) or D.of(p) or busy[p] then return nil end
		local crew = crewOf(p)
		local n = 0
		if crew then
			for q in S.sessions do
				if crewOf(q) == crew and consent(q, crew) then n += 1 end
			end
		end
		return { weekly = Weekly.view(S.Leaderboards, session.profile.Data), best = best(session.profile.Data), tested = L.lifeOf(session).tested == true, ready = crew and consent(p, crew) or false, count = n }
	end

	local function free(p, inst)
		if busy[p] == inst then busy[p] = nil end
	end
	function T.out(inst, p, gone)
		if D.of(p) ~= inst then return end
		inst.players[p], inst.lifeRefs[p] = nil, nil
		if inst.host == p then
			inst.host = next(inst.players)
			inst.hostLife = inst.host and inst.lifeRefs[inst.host]
		end
		if gone then
			e.byPlayer[p], e.wasWalking[p] = nil, nil
		else
			local ok = pcall(e.putOutside, p)
			if not ok then
				e.byPlayer[p], e.wasWalking[p] = nil, nil
				pcall(L.stopWalking, p)
				L.event:FireClient(p, { dungeon = false, walk = false })
			end
		end
		if not next(inst.players) and not inst.tower.loading and not inst.done then
			inst.done = true
			e.destroy(inst)
		end
	end
	function T.close(inst, why)
		if inst.done then return end
		inst.done = true
		for p in table.clone(inst.players) do
			T.out(inst, p, not p.Parent)
			if p.Parent then
				pcall(S.pushTo, p, { toast = why })
			end
		end
		e.destroy(inst)
	end

	local function enter(group, floor, drill, old, week)
		local host = group[1]
		if not host then return false end
		local ticket, refs = {}, {}
		for _, p in group do
			if busy[p] or D.of(p) ~= old or not available(p, S.sessions[p]) then return false end
			refs[p] = L.lifeOf(S.sessions[p])
		end
		for _, p in group do
			busy[p], ready[p] = ticket, nil
		end
		local inst
		local occupied = table.clone(building)
		for _, other in D.instances do
			if other.tower then occupied[other.tower.slot] = true end
		end
		local slot = 0
		while occupied[slot] do slot += 1 end
		building[slot] = true
		local ok, err = pcall(function()
			local plan = Tower.plan(e.types, floor, drill, week)
			if week then Weekly.plan(plan, week) end
			plan.loading, plan.slot = true, slot
			for _, life in refs do
				if life.tested then plan.unranked = true end
			end
			if old and old.tower.unranked then plan.unranked = true end
			inst = assert(e.create(host, S.sessions[host], refs[host], plan))
			for _, p in group do
				local session = S.sessions[p]
				if D.of(p) ~= old or not available(p, session) or refs[p] ~= L.lifeOf(session) then continue end
				if not old then e.wasWalking[p] = L.walking[p] ~= nil end
				-- Streaming can yield. A player may exit while the next room loads.
				local placed, why = pcall(e.place, p, session, inst, old)
				if not placed or D.of(p) ~= inst then
					if not placed then warn("[Tower] " .. tostring(why)) end
					if D.of(p) == inst then T.out(inst, p, not p.Parent) end
					if not D.of(p) then e.wasWalking[p] = nil end
				end
			end
			inst.host = next(inst.players)
			inst.hostLife = inst.host and inst.lifeRefs[inst.host]
			inst.entryReadyAt = os.clock() + 4
			plan.loading = nil
		end)
		building[slot] = nil
		for _, p in group do free(p, ticket) end
		if old then T.close(old, "The climb ended.") end
		if not ok then warn("[Tower] " .. tostring(err)) end
		if inst and (not ok or not next(inst.players)) then T.close(inst, "The floor could not open.") end
		return ok and inst and not inst.done
	end

	function T.weekly(p, practice)
		if not T.view(p) then return false end
		return enter({ p }, 1, practice, nil, Weekly.of(S.Leaderboards.weekNumber()))
	end
	function T.drill(p, floor)
		return enter({ p }, math.clamp(math.floor(tonumber(floor) or 1), 1, 100), true, nil)
	end
	function T.forget(p)
		ready[p] = nil
	end
	function T.request(p, session, payload)
		local op = type(payload) == "table" and payload.op
		local function no(why) return { ok = false, error = why } end
		if not T.view(p) then return no("Finish your activity and bring a Hunter license.") end
		local crew, group = crewOf(p), { p }
		if op == "weekly" then
			if not T.weekly(p, false) then return no("The Weekly Gate could not open.") end
			return { ok = true, started = true, crew = S.Crews.viewFor(p.UserId) }
		elseif op == "ready" then
			if not crew or crew.leader == p.UserId then return no("Join a team first.") end
			if consent(p, crew) then
				ready[p] = nil
			else
				local ticket = { crew = crew, leader = crew.leader, untilAt = os.clock() + 60, life = L.lifeOf(session) }
				ready[p] = ticket
				task.delay(60, function()
					if ready[p] ~= ticket then return end
					ready[p] = nil
					for q in S.sessions do
						if crewOf(q) == crew then S.pushTo(q, { crew = S.Crews.viewFor(q.UserId) }) end
					end
				end)
			end
			return true
		elseif op == "team" then
			if not crew or crew.leader ~= p.UserId or #crew.members < 2 or crew.run or crew.proposal then
				return no("Only the leader of a free team can start.")
			end
			for _, uid in crew.members do
				if uid == p.UserId then continue end
				local q = game:GetService("Players"):GetPlayerByUserId(uid)
				if not q or not S.sessions[q] or crewOf(q) ~= crew or not consent(q, crew) then
					return no("Everyone needs to press Ready for the Tower.")
				end
				table.insert(group, q)
			end
		elseif op ~= "solo" then
			return no("Pick solo or team.")
		end
		if not enter(group, 1, false, nil) then return no("The team could not enter the Tower.") end
		return { ok = true, started = true, crew = S.Crews.viewFor(p.UserId) }
	end

	function T.clear(inst, room, now)
		local t = inst.tower
		if t.moveAt or inst.done then return end
		if not room.waves or room.state ~= "active" or not room.wokeAt or now < room.wokeAt + (#room.waves - 1) * INTERVAL
			or now >= room.wokeAt + (room.limit or LIMIT) or (room.wave or 0) ~= #room.waves or (t.bossFloor and not inst.boss) or room.failedWave then
			T.close(inst, "The floor could not open.")
			return
		end
		for _, m in room.monsters do
			if D.hpOf(m) > 0 then return end
		end
		t.moveAt = now + REST
		room.state, inst.state = "cleared", "cleared"
		for _, p in e.standing(inst) do
			local session = S.sessions[p]
			local life = session and L.lifeOf(session)
			if not life or life ~= inst.lifeRefs[p] then continue end
			if t.weekly then
				t.result = Weekly.finish(S, p, life, t, now - room.wokeAt)
				continue
			end
			if t.drill or t.unranked or life.tested then continue end
			local data = session.profile.Data
			if t.floor > best(data) then
				data.bests = data.bests or {}
				data.bests.tower = t.floor
				S.Leaderboards.submit("tower", p.UserId, t.floor, { name = p.DisplayName, life = life.first, detail = "Floor " .. t.floor })
			end
		end
		e.tell(inst)
	end

	function T.step(inst, now)
		local t, room = inst.tower, inst.rooms[1]
		if t.loading then
			if now - (t.loadAt or inst.startedAt) > 45 then T.close(inst, "The floor took too long to open.") end
			return true
		end
		for p in table.clone(inst.players) do
			local session = S.sessions[p]
			local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
			if not available(p, session) or L.lifeOf(session) ~= inst.lifeRefs[p] or not h or h.Health <= 0 then
				T.out(inst, p, not p.Parent or not session)
			end
		end
		if inst.done then return true end
		if t.moveAt and now >= t.moveAt then
			if t.weekly then
				T.close(inst, t.result or "Weekly Gate cleared.")
				return true
			end
			t.loading, t.loadAt = true, now
			task.spawn(function()
				if not enter(e.standing(inst), t.floor + 1, t.drill, inst) then T.close(inst, "The climb ended.") end
			end)
			return true
		end
		if not t.moveAt and room.wokeAt then
			if now >= room.wokeAt + (room.limit or LIMIT) then
				T.close(inst, if t.weekly then "Time ran out." else "Time ran out on floor " .. t.floor .. ".")
				return true
			elseif room.failedWave or (t.bossFloor and not inst.boss) then
				T.close(inst, "The floor could not open.")
				return true
			end
		end
		if not t.nextTell or now >= t.nextTell then
			t.nextTell = now + 1
			e.tell(inst)
		end
		return t.moveAt ~= nil
	end
	return T
end

return Tower
