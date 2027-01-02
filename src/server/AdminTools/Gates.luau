--[[
	GATES (the mod menu, server): straight in, straight to the boss, a room done, the next one, the
	end. It walks the same doors as a player: the card the game deals, the choice on it, the
	dungeon's own "room done" and "finish" (server/HunterLive/Dungeon).

		G = Gates.new(env)    env = { S, sim, Content, mod, rootOf, clearBusy, Admin }
			G.ops.<op>(who, payload) -> error?, words?
			G.toRoom(player, "boss" | "next" | n) -> error?
]]

local Gates = {}

function Gates.new(env: any): any
	local S, sim = env.S, env.sim
	local G: any = { ops = {} }
	local ops = G.ops

	local function dungeons(): any
		return S.HunterLive and S.HunterLive.dungeons
	end
	local function inside(player: Player): (any, string?)
		local D = dungeons()
		if not D then
			return nil, "The city isn't running."
		end
		local inst = D.of(player)
		if not inst or inst.done then
			return nil, "You aren't inside a Gate. Open one first."
		end
		return inst, nil
	end
	local function floorAt(p: Vector3, y: number): Vector3?
		local ok, hit = pcall(function()
			return workspace:Raycast(p + Vector3.new(0, 14, 0), Vector3.new(0, -60, 0))
		end)
		if not ok then
			return Vector3.new(p.X, y, p.Z)
		end
		return hit and hit.Position or nil
	end

	-- everyone inside is put at the way in of a room; what stood in the rooms between goes
	function G.toRoom(player: Player, which: any): string?
		local inst, why = inside(player)
		if not inst then
			return why
		end
		if inst.forest then
			-- (a Red Gate is one forest: its bosses are out in it, HunterLive/RedForest)
			S.HunterLive.dungeons.red.skip(inst, if inst.forest.bosses.elf and inst.forest.bosses.elf.state == "down" then "bear" else "elf")
			return nil
		end
		-- (the foot of a tower's last ramp, its hall just cleared: HunterLive/DungeonRamp)
		local show = inst.show
		local ramp = if which == "ramp" and show and show.id == "ramp" then show.ramp else nil
		if which == "ramp" and not ramp then
			return "No ramp in this Gate."
		end
		local n = if ramp then show.at + 1 elseif which == "boss" then #inst.rooms elseif which == "next" then inst.at + 1 else math.floor(tonumber(which) or 1)
		n = math.clamp(n, 1, #inst.rooms)
		local npcs = S.HunterLive.npcs
		for i = 1, n - 1 do
			local room = inst.rooms[i]
			if room.state ~= "cleared" then
				room.state = "cleared"
				for _, m in table.clone(room.monsters or {}) do
					pcall(npcs.removeMonster, m)
				end
				room.monsters = {}
				if inst.boss and inst.boss.room == room.index then
					inst.boss = nil
				end
			end
			if room.door then
				pcall(function()
					room.door:Destroy()
				end)
				room.door = nil
			end
		end
		if ramp then
			inst.at = show.at
			local up = Vector3.new(ramp.top.X - ramp.foot.X, 0, ramp.top.Z - ramp.foot.Z).Unit
			local k = 0
			for p, st in inst.players do
				if st == "in" and p.Character then
					local to = ramp.foot - up * 9 + Vector3.new(0, 3.6, 0) + up:Cross(Vector3.new(0, 1, 0)) * k * 4
					pcall(function()
						p:RequestStreamAroundAsync(to, 2)
					end)
					p.Character:PivotTo(CFrame.lookAt(to, to + up))
					k += 1
				end
			end
			return nil
		end
		inst.at = n
		inst.entryReadyAt = os.clock()
		local room = inst.rooms[n]
		local c, size = room.layout.center, room.layout.size
		local at = floorAt(c + Vector3.new(0, 0, size.Y * 0.34), room.layout.floorY or c.Y) or floorAt(c, room.layout.floorY or c.Y) or c
		local k = 0
		for p, st in inst.players do
			local ch = p.Character
			if st == "in" and ch then
				local to = at + Vector3.new(k * 4, 3.6, 0)
				pcall(function()
					p:RequestStreamAroundAsync(to, 2)
				end)
				ch:PivotTo(CFrame.lookAt(to, Vector3.new(c.X, to.Y, c.Z - 1)))
				k += 1
			end
		end
		return nil
	end
	function ops.gateBoss(who: any): (string?, string?)
		local err = G.toRoom(who.target, "boss")
		return err, if err then nil else "The boss's room."
	end
	function ops.gateNext(who: any): (string?, string?)
		local inst, why = inside(who.target)
		if not inst then
			return why
		end
		if inst.at >= #inst.rooms then
			return "This is the last room."
		end
		local err = G.toRoom(who.target, "next")
		return err, if err then nil else string.format("Room %d of %d.", inst.at, #inst.rooms)
	end
	-- everything in the room falls, wave after wave, and the room is done
	local function clearRoom(inst: any)
		local D = dungeons()
		local room = inst.rooms[inst.at]
		local t0 = os.clock()
		while not inst.done and room.state == "active" and os.clock() - t0 < 6 do
			room.holdUntil = if room.holdUntil then 0 else nil
			for _, m in room.monsters or {} do
				if m.hum.Parent and m.hum.Health > 0 then
					m.inertUntil = 0
					m.hum.Health = 0
				end
			end
			task.wait(0.25)
		end
		-- (a room with a riddle has nobody to beat: it is simply done)
		if not inst.done and room.state == "active" and D.roomDone then
			pcall(D.roomDone, inst, room, os.clock())
		end
	end
	function ops.gateClear(who: any): (string?, string?)
		local inst, why = inside(who.target)
		if not inst then
			return why
		end
		if inst.forest then
			return "A Red Gate has no rooms. Use the Red Gate's own row."
		end
		local room = inst.rooms[inst.at]
		if room.state == "wait" then
			local err = G.toRoom(who.target, inst.at)
			return err, if err then nil else "This room was still asleep. Press again when it wakes."
		elseif room.state ~= "active" then
			return "This room is done already."
		end
		task.spawn(clearRoom, inst)
		return nil, "The room is being cleared."
	end
	function ops.gateEnd(who: any, a: any): (string?, string?)
		local inst, why = inside(who.target)
		if not inst then
			return why
		end
		local D = dungeons()
		if inst.forest and a.how == "won" then
			return nil, D.red.skip(inst, "both")
		elseif inst.forest and a.how == "out" then
			D.red.release(inst, "Out of the Red Gate. Nothing won, nothing lost.")
			return nil, "Out of the Red Gate."
		end
		if a.how == "out" then
			D.abandon(inst)
			local life = who.data.life
			if life and life.battle then
				life.battle = nil
			end
			return nil, "Out of the Gate. Nothing won, nothing lost."
		end
		if a.how == "won" then
			local last = inst.rooms[#inst.rooms]
			if inst.at < #inst.rooms then
				G.toRoom(who.target, "boss")
			end
			for _, m in last.monsters or {} do
				if m.hum.Parent then
					m.hum.Health = 0
				end
			end
			last.monsters = last.monsters or {}
			local ok, err = pcall(D.roomDone, inst, last, os.clock())
			return if ok then nil else tostring(err), "Won. The chests are in the boss's room."
		end
		return "Pick how it ends."
	end
	-- a Red Gate's forest: the last stand, either boss, a blizzard, either way it ends
	function ops.gateRed(who: any, a: any): (string?, string?)
		local inst, why = inside(who.target)
		if not inst then
			return why
		elseif not inst.forest then
			return "This isn't a Red Gate."
		end
		return nil, dungeons().red.skip(inst, tostring(a.what))
	end
	-- the next boss in here is an enchanted one (or is not, whatever the dice say)
	function ops.gateEnchant(who: any, a: any): (string?, string?)
		local inst, why = inside(who.target)
		if not inst then
			return why
		end
		if inst.boss and not inst.boss.mid then
			return "Its boss is out already. Do this before the boss's room."
		end
		inst.forceEnchanted = a.on ~= false
		return nil, if a.on == false then "The boss will be an ordinary one." else "The boss will be ENCHANTED."
	end

	-- the card that is up, answered with its fight; then through the door
	local function goIn(who: any): (string?, boolean?)
		local life = who.data.life
		for _ = 1, 3 do
			local event = life.pending and sim.eventsById[life.pending]
			local pick = nil
			for i, c in (event and event.choices) or {} do
				if c.battle and not pick then
					pick = i
				end
			end
			if not pick then
				break
			end
			local report, why = sim:choose(life, pick)
			if not report then
				return tostring(why or "The card won't open."), nil
			end
			if life.battle then
				break
			end
		end
		if not life.battle then
			return "The card is up. Press GO IN on it.", nil
		end
		if not S.HunterLive or not S.HunterLive.enterDungeon(who.target, who.session) then
			return "The Gate won't open.", nil
		end
		return nil, true
	end
	G.goIn, G.leaveOld = goIn, function(player: Player)
		local D = S.HunterLive and S.HunterLive.dungeons
		local old = D and D.of(player)
		if old then
			pcall(D.abandon, old)
		end
	end
	-- the goals and layouts this build of the game has (HunterLive/DungeonGoals comes with the world's
	-- own update: no list, no picker)
	local function liveMod(name: string): any
		local ok, m = pcall(function()
			return require(script.Parent.Parent:FindFirstChild("HunterLive"):FindFirstChild(name))
		end)
		return if ok then m else nil
	end
	local LAYOUT = {
		linear = "Halls in a row", branch = "A fork", descent = "Going down", climb = "Going up", arena = "One arena", maze = "Maze", gauntlet = "Gauntlet",
		islands = "Floating islands", rush = "Champions in a row", hub = "Hub", loop = "Loop", field = "Open field", shaft = "Shaft",
	}
	function G.catalog(cat: any)
		cat.goals, cat.layouts, cat.turns = {}, {}, {}
		local Turns = liveMod("DungeonTurns")
		for _, id in (Turns and Turns.order) or {} do
			table.insert(cat.turns, { id = id, name = Turns.DEFS[id].name, sub = (string.gsub(Turns.DEFS[id].line, "[{}]", "")) })
		end
		-- (the halls of a class: they answer only to somebody of it)
		for _, key in (Turns and Turns.Mine and Turns.Mine.ORDER) or {} do
			local d = Turns.Mine.OF[key]
			table.insert(cat.turns, { id = Turns.Mine.id(key), name = d.name, sub = d.line })
		end
		if Turns and Turns.Own then
			table.insert(cat.turns, { id = "own", name = "The place's own", sub = "What only this kind of place does." })
			for _, how in Turns.Own.HOW do
				table.insert(cat.turns, { id = "own:" .. how, name = "Own: " .. how, sub = "Borrowed from a place that has it." })
			end
		end
		table.insert(cat.turns, { id = "ride", name = "A hall that goes somewhere", sub = "The mine cart, the train, the barge..." })
		table.insert(cat.turns, { id = "drop", name = "Holes in the floor", sub = "Knock them over the edge." })
		local Goals, Builder = liveMod("DungeonGoals"), liveMod("DungeonBuilder")
		for _, id in (Goals and Goals.order) or {} do
			table.insert(cat.goals, { id = id, name = Goals.DEFS[id].name, sub = Goals.DEFS[id].card })
		end
		for _, id in (Builder and Builder.LAYOUT_KINDS) or { "linear", "branch", "descent", "climb", "arena", "maze", "gauntlet", "islands", "rush" } do
			table.insert(cat.layouts, { id = id, name = LAYOUT[id] or id })
		end
	end
	local function known(list: string, id: any): string?
		local cat: any = {}
		G.catalog(cat)
		for _, x in cat[list] do
			if x.id == id then
				return id
			end
		end
		return nil
	end
	local function leaveOld(player: Player)
		local D = dungeons()
		local old = D and D.of(player)
		if old then
			pcall(D.abandon, old)
		end
	end
	function ops.weeklyGate(who: any): (string?, string?)
		local D = dungeons()
		if not D or not D.tower or not D.tower.weekly(who.target, true) then
			return "Finish your activity and bring a licensed Hunter."
		end
		return nil, "Weekly Gate practice. No prizes or scores."
	end
	function ops.towerFloor(who: any, a: any): (string?, string?)
		local D = dungeons()
		if not D or not D.tower then return "The Tower is closed." end
		local old = D.of(who.target)
		if old and old.tower and old.tower.drill then D.leave(who.target) end
		if not D.tower.drill(who.target, a.floor) then
			return "Finish your activity and bring a licensed Hunter."
		end
		return nil, "Tower practice. This climb stays off the board."
	end
	function ops.gateIn(who: any, a: any): (string?, string?)
		if not S.HunterLive then
			return "The city isn't running."
		end
		leaveOld(who.target)
		local kind = if a.kind == "red" or a.kind == "double" or a.kind == "break" then a.kind else "raid"
		local rank = tonumber(a.rank) or 0
		if rank < 1 then
			rank = math.max(1, env.rankOf(who.data.life) or 1)
		end
		local report, err, said = env.Admin.lifeOps.gateCard(who.data.life, { situation = kind, rank = rank, dungeon = a.dungeon })
		if not report then
			return err
		end
		-- (picked for this one Gate alone)
		local D = dungeons()
		D.forceLayout, D.forceGoal = known("layouts", a.layout), known("goals", a.goal)
		local turn = known("turns", a.turn)
		if turn == "ride" or turn == "drop" then
			D.forceRide, D.forceDrop, turn = turn == "ride", turn == "drop", nil
		end
		D.forceTurn = turn
		local okIn, why = pcall(goIn, who)
		D.forceLayout, D.forceGoal, D.forceTurn, D.forceRide, D.forceDrop = nil, nil, nil, nil, nil
		if not okIn or why then
			return tostring(why)
		end
		if a.boss == true then
			G.toRoom(who.target, "boss")
		end
		if a.ramp == true then
			local no = G.toRoom(who.target, "ramp")
			return no, "Stones roll down at you. Get out of the red lane."
		end
		local inst = dungeons().of(who.target)
		if a.enchanted == true and inst then
			inst.forceEnchanted = true
		end
		return nil, "Inside: " .. tostring(said)
	end

	-- the Gate that opens a move (HunterLive/DungeonLesson): that slot and those after it shut again on the target's
	-- record, their Gates counted down to just before it, and straight inside an E-rank Gate
	function ops.moveGate(who: any, a: any): (string?, string?)
		local Abilities, Progression = env.mod("Abilities"), env.mod("Progression")
		-- (nth: a life's first, second .. sixth Gate as it comes, whatever it opens: DungeonFirst says what each is
		-- remembered by)
		local nth = tonumber(a.nth) and math.clamp(math.floor(tonumber(a.nth) :: number), 1, 6) or nil
		local slot = tostring(a.slot)
		local n = nth or Abilities and Abilities.slotGate and Abilities.slotGate[slot]
		if not (S.HunterLive and n and Progression) then
			return "Pick E, R, T or G."
		end
		local life, data = who.data.life, who.data
		leaveOld(who.target)
		local st = Progression.clean(data.hlProg)
		-- (a level of its own opens them too: down to where a new Hunter is by then)
		st.xp = math.min(st.xp or 0, Progression.totalFor(({ 1, 4, 6, 8, 10, 12 })[n]))
		st.open = {}
		for _, s in Abilities.LESSONS do
			if Abilities.slotGate[s] >= n then
				break
			end
			st.open[s] = true
		end
		st.stats.gates = n - 1
		data.hlProg = st
		local gw = life.gw
		if type(gw) == "table" then
			gw.counts = gw.counts or {}
			gw.counts.raids, gw.lv0, gw.op0, gw.slotHall = n - 1, 1, {}, if nth == 2 then "E" else nil
		end
		if nth then
			-- (from the third on something of the one that got away may come: it is as in a life that hasn't met it)
			life.ga = nil
			return ops.gateIn(who, { rank = if n > 3 then 2 else 1, kind = "raid", layout = a.layout, dungeon = a.dungeon })
		end
		return ops.gateIn(who, { rank = 1, kind = "raid", layout = a.layout or "linear", goal = if n > 1 then "clear" else nil, dungeon = a.dungeon })
	end

	-- the hall only one class gets (HunterLive/DungeonMine): in an E-rank Gate, at its door. class: that class first
	function ops.classHall(who: any, a: any): (string?, string?)
		local D = dungeons()
		if not (S.HunterLive and D and D.classHall) then
			return "The city isn't running."
		end
		if a.class then
			local report, no = env.Admin.lifeOps.class(who.data.life, { id = a.class }, { player = who.target, session = who.session, data = who.data })
			if not report then
				return no
			end
		end
		local key = D.classHall(who.data.life)
		if not key then
			return "They have no class yet."
		end
		local err, said = ops.gateIn(who, { rank = 1, kind = "raid", layout = "linear", goal = "clear", turn = "mine_" .. key })
		local inst = if err then nil else D.of(who.target)
		if not inst then
			return err or "No Gate opened."
		end
		for _, room in inst.rooms do
			if room.turn and room.turn.id == "mine_" .. key then
				if room.index > 1 then
					G.toRoom(who.target, room.index)
				end
				return nil, "Their class's own hall. " .. tostring(said)
			end
		end
		return "No hall of this Gate had room for it. Press again."
	end

	-- the ways on (Hunter/WaysOn, HunterLive/DungeonWays): straight into a Gate of one kind, or a cleared one with its
	-- two doors standing (doors: true)
	function ops.wayGate(who: any, a: any): (string?, string?)
		local WaysOn = env.mod("WaysOn")
		local D = dungeons()
		if not (WaysOn and D and D.ways) then
			return "The city isn't running."
		end
		local life = who.data.life
		if type(life.gw) == "table" then
			life.gw.counts = life.gw.counts or {}
			life.gw.counts.raids = math.max(1, tonumber(life.gw.counts.raids) or 0) -- (a life's first Gate is its own)
		end
		local rank = math.max(1, env.rankOf(life) or 1)
		if a.doors == true then
			local err = ops.gateIn(who, { rank = rank, kind = "raid", layout = "linear", goal = "clear" })
			local inst = if err then nil else D.of(who.target)
			if not inst then
				return err or "No Gate opened."
			end
			G.toRoom(who.target, "boss")
			local room = inst.rooms[#inst.rooms]
			local t0 = os.clock()
			while room.state == "wait" and not inst.done and os.clock() - t0 < 8 do
				task.wait(0.25)
			end
			clearRoom(inst)
			return nil, "A cleared Gate, with its two ways on"
		end
		local id = tostring(a.way)
		local def = WaysOn.DEFS[id]
		if not def then
			return "Pick a kind of way."
		end
		rank = math.clamp(rank, def.ranks[1], def.ranks[2])
		local people = D.ways.people(sim, life)
		for _, k in { "known", "rival", "owed" } do
			people[k] = people[k] or { name = "Mina" } -- (nobody in this life yet: somebody all the same)
		end
		who.session.wayOn = D.ways.make(sim, life, id, people)
		local err, said = ops.gateIn(who, { rank = rank, kind = "raid" })
		who.session.wayOn = nil
		return err, if err then nil else said .. ", " .. (WaysOn.words(id, "Mina"))
	end

	-- a class trial: the class, one step under the trial's upgrade, the sky charted, the sealed Gate
	function ops.trial(who: any, a: any): (string?, string?)
		local n = math.clamp(math.floor(tonumber(a.tier) or 1), 1, 3)
		local Abilities, Progression, Ladder = env.mod("Abilities"), env.mod("Progression"), env.mod("Ladder")
		if not (S.HunterLive and Abilities and Ladder) then
			return "The city isn't running."
		end
		local life, data = who.data.life, who.data
		leaveOld(who.target)
		env.clearBusy(life)
		if type(a.class) == "string" and table.find(Abilities.CLASSES, a.class) then
			env.Admin.lifeOps.class(life, { id = a.class }, { player = who.target, session = who.session, data = data })
		end
		if (env.rankOf(life) or 0) < 3 + n then
			env.Admin.lifeOps.rank(life, { rank = 3 + n }, { player = who.target, session = who.session, data = data })
			env.clearBusy(life)
			life.queue = {}
		end
		local class = env.classOf(life)
		local st = Progression.clean(data.hlProg)
		st.up[Progression.classKey(class)] = n - 1
		st.xp = math.max(st.xp or 0, Progression.totalFor(Ladder.LEVEL[n]))
		data.hlProg = Progression.clean(st)
		life.flags["up_ready_" .. n] = true
		local report, err = sim:forceEvent(life, "bl_trial_" .. n)
		if not report then
			return err
		end
		local why = goIn(who)
		if why then
			return why
		end
		return nil, "The " .. Ladder.TIERS[n].mark .. " trial, as a " .. tostring(class) .. "."
	end

	-- a rank exam: the rank under it, its letter's own card, and in (Games/BitLeveling/RankExams)
	function ops.exam(who: any, a: any): (string?, string?)
		local L = tostring(a.letter)
		local rank = table.find({ "D", "C", "B" }, L)
		if not rank then
			return "There are exams for D, C and B."
		end
		local life = who.data.life
		leaveOld(who.target)
		env.clearBusy(life)
		env.Admin.lifeOps.rank(life, { rank = rank }, { player = who.target, session = who.session, data = who.data })
		env.clearBusy(life)
		life.queue = {}
		life.flags["hw_on_aw_reassess_" .. L] = true
		local report, err = sim:forceEvent(life, "aw_reassess_" .. L)
		if not report then
			return err
		end
		local why = goIn(who)
		if why then
			return why
		end
		return nil, "The " .. L .. "-rank exam."
	end

	-- a bounty off the board, taken
	function ops.bounty(who: any): (string?, string?)
		local M = S.HunterLive and S.HunterLive.work
		if not (M and M.view and M.take) then
			return "The work board isn't running."
		end
		if M.drop then
			pcall(M.drop, who.target)
		end
		local v = M.view(who.target)
		for _, j in (v and v.missions) or {} do
			if j.kind == "bounty" and not j.locked and not j.done then
				local r = M.take(who.target, j.id)
				if r and r.ok == false then
					return r.error or "It won't be taken."
				end
				return nil, "Bounty taken. " .. tostring(j.line or j.name)
			end
		end
		return "No bounty on the board today. They change every few hours."
	end
	return G
end

return Gates
