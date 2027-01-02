-- Real floor construction, packs, bosses, party entry and save path. Advance
-- the dungeon clock between waves and remove foes here to isolate transitions.
local Rig = require("./work_rig")
Rig.run("tower_check", { hunters = { { "Aster", 501, 6, "fighter" }, { "July", 502, 1, "mage" } } }, function(t)
	local a, b = t.who[1], t.who[2]
	local D, check = t.S.HunterLive.dungeons, t.check
	local function ask(w, op)
		return w.call("towerClimb", { op = op, floor = 30, score = 999 })
	end
	local function wake(inst)
		inst.entryReadyAt = 0
		local room = inst.rooms[1]
		for i = 1, 8 do
			D.step(inst.startedAt + i)
			if room.wokeAt then break end
		end
		assert(room.wokeAt, "no monsters on floor " .. inst.tower.floor)
		return room
	end
	local function clear(inst)
		local room = wake(inst)
		local n = inst.tower.floor
		local boss = n % 10 == 0
		local expected = if n % 15 == 5 then "Double packs" elseif n % 15 == 10 then "Fast feet" elseif n % 15 == 0 then "No potions" else nil
		check(inst.tower.rule == expected and (inst.boss ~= nil) == boss and #inst.rooms == 1, "floor " .. n .. " has its room, rule and guardian")
		if expected == "No potions" then
			check(not D.potion(inst.host, true), "potion blocked on the server")
		end
		for i = 1, 5 do
			assert(room.wave == i, "expected wave " .. i .. ", got " .. tostring(room.wave))
			local count = 0
			for _, m in room.monsters do
				if m.hum.Health > 0 then
					if not m.boss then count += 1 end
					m.hum.Health = 0
				end
			end
			assert(count == room.waves[i], "lost pack " .. i .. " on floor " .. n)
			if i < 5 then
				D.step(room.wokeAt + i * 15 - 1)
				assert(room.wave == i and not inst.tower.moveAt, "early wave or early credit")
			end
			D.step(room.wokeAt + math.min(i * 15, 61))
		end
		assert(inst.tower.moveAt, "floor did not clear")
	end
	local data = a.session.profile.Data
	data.bests = nil
	check(a.call("crewState").tower.best == 0, "an older save starts with no floors")
	b.life.age = 11
	check(not ask(b, "solo").ok, "before 12")
	b.life.age = 26
	b.life.flags.licensed = nil
	check(not ask(b, "solo").ok, "a license is needed")
	b.life.flags.licensed = true
	check(a.call("crewCreate").ok and a.call("crewInvite", { userId = b.p.UserId }).ok and b.call("crewRespond", { userId = a.p.UserId, accept = true }).ok, "two players form a team")
	check(not ask(a, "team").ok and not ask(b, "team").ok, "no forced entry")
	check(ask(b, "ready").ok and ask(b, "ready").ok and not ask(a, "team").ok, "cancel ready")
	check(ask(b, "ready").ok and ask(a, "team").ok, "leader brings a ready teammate")
	local inst = assert(D.of(a.p), "no floor")
	check(inst == D.of(b.p) and inst.tower.floor == 1 and not a.life.battle, "the server sets the floor and keeps story fights clear")
	clear(inst)
	check(data.bests.tower == 1 and b.session.profile.Data.bests.tower == 1, "both clear it")
	D.left(a.p)
	check(D.of(b.p) == inst and inst.host == b.p, "a disconnected leader leaves a new leader")
	D.step(inst.tower.moveAt + 1)
	t.wait(0.25)
	local nextRoom = assert(D.of(b.p), "no second floor")
	check(nextRoom.tower.floor == 2 and not D.instances[inst.id], "a teammate keeps climbing, first room cleaned")
	D.onDown(b.p)
	check(not D.of(b.p) and b.life.alive and not D.instances[nextRoom.id], "falling is safe")
	t.wait(1.1) -- the requests above share a one-second rate limit
	local retry = ask(b, "solo")
	check(retry.ok, "solo retry", retry.error)
	local solo = D.of(b.p)
	local room = wake(solo)
	check(ask(a, "solo").ok, "two different runs can start together")
	local other = D.of(a.p)
	check(other.id ~= solo.id and (other.layout.entry.Position - solo.layout.entry.Position).Magnitude > 500, "runs have separate sites")
	D.leave(a.p)
	check(D.of(b.p) == solo, "another run ending leaves the first alone")
	D.step(room.wokeAt + 120)
	check(not D.of(b.p) and b.session.profile.Data.bests.tower == 1, "timeout gives no credit")
	check(D.tower.drill(b.p, 30), "practice can start at a boss")
	clear(D.of(b.p))
	D.leave(b.p)
	check(b.session.profile.Data.bests.tower == 1, "practice is unranked")
	check(ask(a, "solo").ok, "solo from the start")
	for floor = 1, 30 do
		local now = assert(D.of(a.p), "missing floor " .. floor)
		assert(now.tower.floor == floor, "floor sequence " .. floor)
		clear(now)
		assert(data.bests.tower == floor, "missing best floor " .. floor)
		D.step(now.tower.moveAt + 1)
		t.wait(0.2)
		assert(not D.instances[now.id], "room leaked " .. floor)
	end
	check(D.of(a.p).tower.floor == 31, "no cap at 30")
	D.leave(a.p)
	check(not D.of(a.p) and not a.life.battle and not next(D.instances), "last player leaves cleanly")
	local board = a.call("leaderboard", { board = "tower" }).board
	check(board.entries[1].you and board.entries[1].value == 30 and board.entries[2].value == 1, "best climbers first")
	local replacement = t.sim:newLife({ seed = 121, difficulty = "normal" })
	replacement.age, replacement.flags.licensed, replacement.pending = 18, true, nil
	data.life = replacement
	check(a.call("crewState").tower.best == 30, "new life keeps the best")
end)
