--[[
	THE DUNGEON BENEATH, RUN (docs/DUNGEON_BENEATH.md; its data: Games/BitLeveling/BeneathGate, its numbers:
	Shared/Beneath). HunterLive/Dungeon builds and steps the Gate as it does a story's; what is its own is here:

		Way      how it is found: no way out, the gate behind the boss, and who goes down
		Place    the three stretches, the doors, the plate (Plain: the same in plain blocks, should it fail)
		Tiles    the plate's slabs, that give way, hang and are whole again
		Fight    the four guardians and THE SYSTEM (own = "system" in server/HunterLive/Measure)
		Prize    what it leaves, and the one in ten thousand

		Beneath.layout(spec) -> layout       for Dungeon.create: what DungeonBuilder.build returns, and with it
			tiles       the plate's Tiles        doorsBox { CFrame, size }   where the walk ends
			groundAt(p) -> y?, firmAt(p) -> bool        for the fall net (HunterLive/DungeonFall)
		local B = Beneath.install(D, X)      once, by Dungeon (X: its helpers)
			B.own, B.hall                    joined to the Measure's (HunterLive/Measure)
			B.film(inst, room, film)         everybody in there sees it; the fight waits for all of them
			B.begun(player, n)               its first picture is on this one's screen: from here it may run to its end
			B.seen(player, n)                it is over on this one's screen
			B.pull(inst, g, secs, after?)    the ground's pull: studs a second a second, up is more than 0
			B.way                            Way
]]
local Beneath = {}
local V3 = Vector3.new

local function shared(): any
	return (_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"))
end

function Beneath.layout(spec: any): any
	local place = script:FindFirstChild("Place")
	if place then
		local ok, made = pcall(function()
			return (require(place) :: any).layout(spec)
		end)
		if ok and type(made) == "table" and #made.rooms == #spec.stages then
			return made
		end
		warn("[Beneath] the place, in plain blocks: " .. tostring(made))
	end
	return (require(script:WaitForChild("Plain")) :: any).layout(spec)
end

-- the Gate is made: the fall net knows its ground
function Beneath.begin(inst: any)
	local l = inst.layout
	inst.tiles = l.tiles
	inst.groundAt, inst.firmAt, inst.backAt = l.groundAt or inst.groundAt, l.firmAt or inst.firmAt, l.backAt
	if l.model then
		l.model:SetAttribute("SysPlace", "dark")
		l.model:AddTag("Beneath")
	end
end

function Beneath.install(D: any, X: any): any
	local B: any = { D = D, X = X }
	local L, S = X.L, X.S
	local Shared = shared()
	local Lay = require(Shared:WaitForChild("Beneath"):WaitForChild("Lay")) :: any
	B.Gate = require(Shared:WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("BeneathGate")) :: any
	B.Config = require(Shared.Beneath:WaitForChild("Config")) :: any
	B.Words = require(Shared.Beneath:WaitForChild("Words")) :: any
	B.Lay = Lay

	function B.cue(inst: any, cue: string, data: any?)
		local d = data or {}
		d.fx, d.cue = "beneath", cue
		for player, st in inst.players do
			if st ~= "fled" and player.Parent then
				L.event:FireClient(player, d)
			end
		end
	end
	function B.tell(player: Player, cue: string, data: any?)
		local d = data or {}
		d.fx, d.cue = "beneath", cue
		L.event:FireClient(player, d)
	end

	-- ── a film for everybody in there ──
	local serial = 0
	-- (what it reads off whoever comes in: their own numbers)
	local READS = { "strength", "agility", "intelligence", "vitality", "willpower", "luck" }
	local function numbers(life: any): any
		local out = {}
		for _, k in READS do
			out[k] = math.floor(tonumber(life and life.stats and life.stats[k]) or 0)
		end
		return out
	end
	-- (a film has to be built on each computer first, and a slow one shows fewer pictures a second. So there are two clocks:
	-- film.most, how long a screen may take to its first picture, and from that picture on this much for the film itself)
	B.ROOM = { 1.6, 6 } -- (times its length, and seconds)
	local function waits(f: any)
		-- (till whoever takes longest: only those who are still in there, and haven't seen the end of it)
		local till = f.since
		for _, player in X.standing(f.inst) do
			if not f.seen[player] then
				local b = f.begun[player]
				till = math.max(till, if b then b + f.film.secs * B.ROOM[1] + B.ROOM[2] else f.since + f.film.most)
			end
		end
		f.untilT = math.max(f.untilT, till)
		D.holdOn(f.inst, f.untilT)
	end
	function B.film(inst: any, room: any, film: any)
		serial += 1
		local now = os.clock()
		inst.bnFilm = { n = serial, inst = inst, film = film, seen = {}, begun = {}, since = now, untilT = now + film.most, room = room }
		-- (whoever lies there sees it too, and nobody waits for them)
		for player, st in inst.players do
			if (st == "in" or st == "down") and player.Parent then
				local at = inst.bnStand and inst.bnStand[player]
				B.tell(player, "film", {
					name = film.id, n = serial, long = film.secs, most = film.most, again = film.again, stats = numbers(X.lifeOf(player)),
					stand = if at and film.id == B.Gate.gates[B.Gate.ID].film.id then { at:GetComponents() } else nil,
				})
			end
		end
		waits(inst.bnFilm)
		-- (it is over, and everybody is back from the film: what was built for this comes apart in lights)
		if film.id == B.Gate.gates[B.Gate.ID].filmEnd.id then
			local mine = serial
			task.spawn(function()
				while inst.bnFilm and inst.bnFilm.n == mine and os.clock() < inst.bnFilm.untilT do
					task.wait(0.25)
				end
				local model = inst.layout and inst.layout.model
				if model and model.Parent then
					model:SetAttribute("SysPlace", "over")
				end
			end)
		end
	end
	function B.begun(player: Player, n: any)
		local inst = D.of(player)
		local f = inst and inst.bnFilm
		if f and f.n == n and not f.begun[player] and not f.seen[player] then
			f.begun[player] = os.clock()
			waits(f)
		end
	end
	-- its films for somebody by themselves (the mod menu): each { its id, its seconds }, one after the other
	function B.show(player: Player, ...: { any })
		local first: any = nil
		for i = select("#", ...), 1, -1 do
			local q = (select(i, ...))
			first = { name = q[1], long = q[2], most = 60, stats = numbers(X.lifeOf(player)), after = first }
		end
		B.tell(player, "film", first)
	end
	-- THE BLOW THAT ENDS IT, before the ending film: everybody sees it land (client/Beneath/FightCues, sysLast). -> seconds
	B.BLOW = 1.2
	function B.lastBlow(inst: any, boss: any, by: Player?): number
		pcall(function()
			local model = boss.m.model
			local mine = by and by.Character and by.Character.PrimaryPart
			boss.system.F.act(boss.m, "stagger", 0)
			B.cue(inst, "sysLast", { from = if mine then { mine.Position.X, mine.Position.Y, mine.Position.Z } else nil, body = model, secs = B.BLOW })
		end)
		return B.BLOW
	end
	-- (the fight goes on once everybody who stands in there has seen it, skipped it, or left)
	local function all(inst: any): boolean
		local f = inst.bnFilm
		for _, player in X.standing(inst) do
			if not f.seen[player] then
				return false
			end
		end
		return true
	end
	function B.seen(player: Player, n: any)
		local inst = D.of(player)
		local f = inst and inst.bnFilm
		if not f or f.n ~= n or inst.done then
			return
		end
		f.seen[player] = true
		if all(inst) then
			inst.bnFilm = nil
			D.endIntro(inst)
		else
			L.event:FireClient(player, { fx = "story", who = "", line = "Waiting for the others." })
		end
	end
	if S.handlers then
		S.handlers.hwBeneath = function(player: Player, _session: any, a: any): any
			if type(a) == "table" and type(a.n) == "number" then
				if a.begun == true then
					B.begun(player, a.n)
				else
					B.seen(player, a.n)
				end
			end
			return { ok = true }
		end
	end

	-- ── the ground's pull ── (client/Beneath/Gravity moves each Hunter by it)
	function B.pull(inst: any, g: number, secs: number, after: number?)
		local m = inst.layout.model
		if m then
			local now = workspace:GetServerTimeNow()
			m:SetAttribute("PullG", g)
			m:SetAttribute("PullFrom", now + (after or 0))
			m:SetAttribute("PullUntil", now + (after or 0) + secs)
		end
	end

	-- ── the three stretches ── (goal "beneath": what lives in one, and when it is behind you)
	local halls = {}
	B.hall = halls
	local function put(inst: any, room: any, stage: any, k: number): any
		local s = room.layout.spawns or { room.layout.center }
		local m = X.spawnInto(inst, room, s[(k - 1) % #s + 1], if X.Monsters.DEFS[stage.kind] then stage.kind else "stone_golem")
		if m then
			m.hum.MaxHealth *= stage.hp or 1
			m.hum.Health = m.hum.MaxHealth
			m.lastHp = m.hum.Health
			m.def.dmg *= stage.dmg or 1
		end
		return m
	end
	-- (till it wakes nothing tells it from the stone ones: it looks where they look, and has no name and no bar over it)
	local function stone(inst: any, room: any, m: any, k: number)
		m.model:SetAttribute("SysAct", "statue")
		m.shown = { m.hum.DisplayDistanceType, m.hum.HealthDisplayType }
		m.hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		m.hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		local zone = table.find(inst.rooms, room)
		for _, q in inst.layout.plinths or {} do
			if q.zone == zone and q.wakes == k then
				local root = m.root or m.model.PrimaryPart
				root.CFrame = CFrame.new(q.top.X, root.Position.Y, q.top.Z) * q.top.Rotation
			end
		end
	end
	function halls.fill(inst: any, room: any, stage: any, T: any)
		T.foes, T.woken = {}, 0
		for k = 1, stage.foes + math.max(0, T.players - 1) do
			local m = put(inst, room, stage, k)
			if m then
				table.insert(T.foes, m)
				if stage.way ~= "well" then
					-- (it stands like the others on its plinth, till somebody has gone past)
					m.inertUntil, m.busyUntil, m.noTurn = math.huge, math.huge, true
					m.asleep = true
					pcall(stone, inst, room, m, k)
				end
			end
		end
		-- (how many of the statues are these: the others are only stone, client/Beneath/Place)
		if stage.way ~= "well" then
			pcall(function()
				inst.layout.model:SetAttribute("Stand" .. (if stage.way == "hall" then 1 else 3), #T.foes)
			end)
		end
	end
	local function wake(inst: any, m: any)
		m.asleep = nil
		if m.shown then
			m.hum.DisplayDistanceType, m.hum.HealthDisplayType = m.shown[1], m.shown[2]
			m.shown = nil
		end
		local free = os.clock() + 1.1
		m.inertUntil, m.busyUntil, m.noTurn = free, free, nil
		pcall(function()
			m.model:SetAttribute("SysAct", "wake")
			m.model:SetAttribute("SysWind", 1.1)
			m.model:SetAttribute("SysImpact", workspace:GetServerTimeNow() + 1.1)
		end)
		B.cue(inst, "wake", { body = m.model })
	end
	local function past(at: Vector3, box: any): boolean
		local p = box.cf:PointToObjectSpace(at)
		return math.abs(p.X) < box.size.X / 2 and math.abs(p.Y) < box.size.Y / 2 and math.abs(p.Z) < box.size.Z / 2
	end
	function halls.step(inst: any, room: any, stage: any, T: any, now: number, _dt: number, _left: number): boolean
		local here = X.playersAt(inst)
		for _, m in T.foes do
			local root = m.asleep and X.hpOf(m) > 0 and m.model.PrimaryPart
			if root then
				for _, p in here do
					-- (behind you: you have just gone by, along the walk, -Z)
					local d = p.at - root.Position
					if V3(d.X, 0, d.Z).Magnitude < 58 and d.Z < -8 then
						wake(inst, m)
						break
					end
				end
				if m.asleep and m.lastHp and X.hpOf(m) < m.lastHp then
					wake(inst, m) -- (struck on its plinth)
				end
			end
		end
		-- how far anybody is: the way in of the next stretch, or the doors
		local nxt = inst.rooms[room.index + 1]
		local box = if nxt and nxt.kind == "boss" then inst.layout.doorsBox else nil
		local goal = not box and nxt and nxt.layout.near
		for _, p in here do
			local there = if box then past(p.at, box) elseif goal then V3(p.at.X - goal.X, 0, p.at.Z - goal.Z).Magnitude < 16 and math.abs(p.at.Y - goal.Y) < 24 else false
			if there then
				if box then
					B.drop(inst, nxt)
				end
				return true
			end
		end
		return false
	end
	local LINES = { hall = "Find the way down", well = "Cross the Well", gallery = "Reach the doors" }
	function halls.line(stage: any, _T: any): string
		return LINES[stage.way] or "Go on"
	end

	-- ── the doors: they open, and everybody is under them ──
	function B.drop(inst: any, room: any)
		if inst.bnDown then
			return
		end
		inst.bnDown = true
		B.cue(inst, "doors", { quick = inst.noFilm })
		local c = room.layout.center
		local y = room.layout.floorY
		for player in inst.players do
			local w = L.walking[player]
			if w then
				w.invulnUntil = math.max(w.invulnUntil or 0, os.clock() + 3)
			end
		end
		task.delay(0.6, function()
			if inst.done then
				return
			end
			local k = 0
			for player, st in inst.players do
				local ch = player.Character
				if (st == "in" or st == "down") and ch then
					k += 1
					local x = Lay.START[1] + ((k - 1) % 4 - if k > 1 then 1.5 else 0) * 7
					local at = V3(c.X + x, y + 3.5, c.Z + Lay.START[2] + (k - 1) // 4 * 8)
					if X.stream then
						pcall(X.stream, player, at)
					end
					pcall(function()
						ch:PivotTo(CFrame.lookAt(at, at + V3(0, 0, -1)))
						local root = ch:FindFirstChild("HumanoidRootPart")
						if root then
							-- (where the film leaves them: client/Beneath puts them back there after it, wherever they have run to)
							inst.bnStand = inst.bnStand or {}
							inst.bnStand[player] = CFrame.lookAt(at, at + V3(0, 0, -1)) - V3(0, 0.5, 0)
							root.AssemblyLinearVelocity = Vector3.zero
						end
					end)
					if inst.safe then
						inst.safe[player] = V3(at.X, y, at.Z)
					end
				end
			end
		end)
	end

	B.fight = (require(script:WaitForChild("Fight")) :: any)
	B.way = (require(script:WaitForChild("Way")) :: any).install(B)
	return B
end

return Beneath
