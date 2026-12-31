--[[
	A HALL OF YOUR OWN CLASS (server/HunterLive/DungeonMine), played on the real server by a Hunter of twelve of each
	class, and by a Gravecaller:
	  1. the third Gate of a life has it, in one hall, whatever else that Gate has; not the first and not the second
	  2. what only the class does wakes it, for more than the blow itself was worth; the ways of the others don't
	  3. left alone the hall still opens with its last monster, and nothing of it stays behind
		lune run tests/class_hall_check [class]
	Exit code 1 on any failure.
]]
local process = require("@lune/process")
process.env.LIFESIM_PACK = "BitLeveling"
local Harness = require("./harness")
local failures = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and detail ~= nil then ": " .. tostring(detail) else ""))
	failures += if ok then 0 else 1
end
local h = Harness.boot({ name = "pc", width = 1280, height = 720, inset = 36, touch = false, keyboard = true, mouse = true, gamepad = false }, { seed = 23, live = true })
local hl = h.Config.hunterLive
hl.civilians, hl.traffic, hl.cityLife, hl.opening, hl.firstDelay, hl.events = 0, false, false, false, 1e9, { enabled = false }
local Live = h.require(h.serverRoot.HunterLive)
local S: any = nil
do
	local install = Live.install
	Live.install = function(s, ...)
		S = s
		return install(s, ...)
	end
end
local Dungeon = h.require(h.serverRoot.HunterLive.Dungeon)
Dungeon.TUNING.ENTRY_WAIT, Dungeon.TUNING.APPROACH_WAIT = 0, 0
local Mine = Dungeon.Turns.Mine
local P = h.require(h.sharedRoot.Hunter.Progression)
local Vector3, CFrame = h.roblox.Vector3, h.roblox.CFrame
local wait = Harness.task.wait
local only = process.args[1]
-- (Lune has no Model:ScaleTo: a boss's body, and a raised one's)
pcall(h.roblox.implementMethod, "Model", "ScaleTo", function() end)

print("0. when it comes")
do
	check(not Mine.due({ raids = 0 }) and not Mine.due({ raids = 1 }) and Mine.due({ raids = 2 }) and Mine.due({ raids = 5 }), "the third Gate, or the first after it with room for it")
	local n, soon = 0, false
	for seed = 1, 400 do
		n += if Mine.due({ raids = 12, had = 2, seed = seed }) then 1 else 0
		soon = soon or Mine.due({ raids = 5, had = 2, seed = seed })
	end
	check(not soon and n > 90 and n < 190, string.format("then not for four Gates, and after that about every third (%d of 400)", n))
	local words = true
	for _, key in Mine.ORDER do
		local d = Mine.OF[key]
		words = words and #d.name <= 20 and #d.line <= 90 and #d.hint <= 40
	end
	check(words and Mine.key("mage", "gravecaller") == "grave" and Mine.key("mage", nil) == "mage" and Mine.key(nil, nil) == nil, "each has a short name, one line and a hint")
end

local function driver()
	h.require(h.serverRoot).start()
	local D = S.HunterLive.dungeons
	D.SOLO_PARTNER = false
	local sim, HW = S.sim, S.Engine.HunterWorld
	local call, p = h.addPlayer("Hana", 501)
	wait(0.2)
	call("hello", { openingFinished = true })
	local session = S.sessions[p]
	local life: any = nil
	local serial = 0
	local lines: { string } = {}
	local function fresh(class: string, level: number?)
		serial += 1
		life = sim:newLife({ seed = 5100 + serial, difficulty = "normal" })
		life.first, life.age, life.year, life.form = "Hana", 12, 12, "hunter_e"
		life.flags.awakened, life.flags.licensed, life.flags["class_" .. class] = true, true, true
		for _, key in { "strength", "agility", "intelligence", "willpower", "charisma" } do
			life.stats[key] = math.floor(sim:statCap(life, key) * 0.35)
		end
		life.stats.vitality = sim:maxHealthOf(life)
		HW.state(life).mode = "normal"
		HW.state(life).op0 = {} -- (E and R opened in this life's own first two Gates, not in a life before)
		session.profile.Data.life = life
		session.profile.Data.hlProg = P.clean({ v = 1, xp = P.totalFor(level or 5), open = { E = true, R = true } })
	end
	-- (that subclass's star, and the stars on the way to it)
	local function chart(sub: string, class: string)
		local st = session.profile.Data.hlProg
		local Subs = h.require(h.sharedRoot.Hunter.Subclasses)
		local goal, from, queue = Subs.byId[sub].node, {} :: any, {}
		for _, id in P.trees[class].nodes do
			if P.nodes[id].root then
				from[id] = true
				table.insert(queue, id)
			end
		end
		while #queue > 0 and not from[goal] do
			local at = table.remove(queue, 1) :: any
			for _, id in P.nodes[at].links do
				if not from[id] and (id == goal or not Subs.byNode[id]) and P.nodes[id].tree == class then
					from[id] = at
					table.insert(queue, id)
				end
			end
		end
		st.alloc[class] = {}
		local way, at = {}, goal :: any
		while type(at) == "string" do
			table.insert(way, 1, at)
			at = from[at]
		end
		for _, id in way do
			P.allocate(st, class, id)
		end
	end
	local function put(at: any, look: any?)
		local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if root then
			root.CFrame = if look then CFrame.lookAt(at, look) else CFrame.new(at)
		end
	end
	local function heal()
		local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health > 0 then
			hum.Health = hum.MaxHealth
		end
		if p.Character then
			p.Character:SetAttribute("ManaSurge", 200)
		end
	end
	local function open(done: number): any
		life.pending, life.queue, life.scheduled = nil, {}, {}
		HW.state(life).counts = HW.state(life).counts or {}
		HW.state(life).counts.raids = done
		local _, mode = HW.modeOf(sim, life)
		local inc = HW.spawn(life, { cfg = HW.config(S.Content), mode = mode, year = life.year, district = sim:districtDef(life), districtId = life.district, minRank = 1 })
		inc.n = (HW.state(life).serial or 0) + 1
		inc.rank, inc.readRank, inc.kind = 1, 1, "gate"
		HW.queueCard(sim, life, "hw_raid_E", inc, "raider")
		sim:advance(life, sim.newReport())
		local go = nil
		for i, c in sim.eventsById.hw_raid_E.choices do
			go = if c.go then i else go
		end
		local r = call("choose", { index = go })
		wait(0.3)
		local inst = D.of(p)
		if not inst then
			check(false, "the Gate opens", r and r.error)
		end
		return inst
	end
	local function middle(layout: any): any
		return Vector3.new(layout.center.X, layout.floorY + 3, layout.center.Z)
	end
	local function down(room: any)
		for _, m in table.clone(room.monsters or {}) do
			if D.hpOf(m) > 0 then
				m.hum.Health = 0
			end
		end
	end
	local function mineOf(inst: any): (any, number)
		local found, n = nil, 0
		for _, room in inst.rooms do
			if room.turn and room.turn.mine then
				found, n = room, n + 1
			end
		end
		return found, n
	end
	local function alive(room: any): { any }
		local out = {}
		for _, m in room.monsters or {} do
			if D.hpOf(m) > 0 and m.model.PrimaryPart then
				table.insert(out, m)
			end
		end
		return out
	end
	local function shares(room: any): number
		local n = 0
		for _, m in alive(room) do
			n += (D.hpOf(m) + (m.shieldHp or 0)) / m.hum.MaxHealth
		end
		return n
	end
	-- to the class's hall, struck down before it
	local function reach(inst: any, want: any): boolean
		for _, room in inst.rooms do
			local t0 = h.now()
			while room.state ~= "cleared" and not inst.done and h.now() - t0 < 60 do
				heal()
				put(middle(room.layout))
				if room.task and room ~= want then
					room.task.over = true
				end
				if room == want and room.turn and room.turn.woke then
					return true
				elseif room ~= want then
					down(room)
				end
				wait(0.2)
			end
			if room == want then
				return false
			end
		end
		return false
	end
	local function leave(inst: any)
		D.abandon(inst)
		life.battle = nil
		wait(0.4)
	end
	local function cast(slot: string)
		heal()
		wait(0.3)
		S.HunterLive.admin.cast(p, session, slot, nil)
	end
	local function posOf(m: any): any
		return m.model.PrimaryPart.Position
	end
	-- a blow of a string as the server lands it: what the Ways are told
	local function blow(m: any, o: any)
		local ways = S.HunterLive.power.traits
		ways.landed(p, life, m, o)
	end
	-- what each class does in there; -> what came of it
	local DO: any = {}
	function DO.fighter(_inst: any, room: any)
		local m = alive(room)[1]
		for k, x in alive(room) do
			if k > 1 then
				x.model:PivotTo(CFrame.new(posOf(m) + Vector3.new(math.cos(k) * 8, 0, math.sin(k) * 8)))
			end
		end
		put(posOf(m) + Vector3.new(0, 0, 5), posOf(m))
		check((m.shieldHp or 0) > 0 and m.bubble ~= nil, "each stands in a shield, and it can be seen")
		local was = shares(room)
		blow(m, { amount = 10 })
		check((m.shieldHp or 0) > 0, "a blow in the middle of a string leaves it")
		blow(m, { amount = 10, last = true, first = true })
		check((m.shieldHp or 0) <= 0 and m.bubble == nil, "the last one breaks it")
		return was - shares(room), 2
	end
	function DO.assassin(_inst: any, room: any)
		local list = room.turn.watch
		check(#list >= 3, #list .. " stand watch")
		local still = true
		for _, s in list do
			still = still and not s.up and (s.m.busyUntil or 0) > h.now()
		end
		check(still, "and none of them has seen anybody")
		local quiet = 0
		for k = 1, 2 do
			local m = list[k].m
			put(posOf(m) - m.model.PrimaryPart.CFrame.LookVector * 5, posOf(m))
			wait(0.3)
			blow(m, { amount = 10, back = true })
			if process.args[2] == "tell" then
				print("watch", k, list[k].up, D.hpOf(m), m.hum.MaxHealth, m.elite, m.shieldHp, room.turn.over)
			end
			quiet += if D.hpOf(m) <= 0 or not m.model.Parent then 1 else 0
			wait(0.3)
		end
		check(quiet == 2, "one blow from behind each, and two are down", quiet)
		check(not list[3].up, "and the third never heard it")
		local m = list[3].m
		m.hum.Health -= m.hum.MaxHealth * 0.2
		put(posOf(m) + m.model.PrimaryPart.CFrame.LookVector * 12, posOf(m))
		wait(0.3)
		check(list[3].up and not m.leaveBe, "struck from the front, it cries out and fights")
		return quiet, 2
	end
	function DO.ranger(_inst: any, room: any)
		local list = alive(room)
		local door = room.layout.near or room.layout.center
		local far, slow = 0, 0
		for m, pace in room.turn.row do
			far += (posOf(m) - door).Magnitude / 6
			slow = math.max(slow, m.hum.WalkSpeed / pace)
		end
		check(slow <= 0.55, "they come at half their pace", slow)
		local m = list[1]
		for k, x in list do
			if k > 1 then
				x.model:PivotTo(CFrame.new(posOf(m) + Vector3.new(math.cos(k) * 8, 0, math.sin(k) * 8)))
			end
		end
		local was = shares(room)
		for _ = 1, 3 do
			local ways = S.HunterLive.power.traits
			ways.hitEdge(p, life, m, { dist = 40 })
			blow(m, { amount = 10, dist = 40 })
		end
		return was - shares(room), 1.6
	end
	function DO.mage(_inst: any, room: any)
		local at = room.turn.at
		put(at + Vector3.new(0, 3, 0))
		for k, m in alive(room) do
			m.model:PivotTo(CFrame.new(at + Vector3.new(math.cos(k) * 14, 3, math.sin(k) * 14)))
		end
		local A = h.require(h.sharedRoot.Hunter.Abilities)
		local bar = A.resolveBar("mage", nil, {}, 1)
		D.noteCast(p, A.byId[bar.Q])
		D.noteCast(p, A.byId[bar.Q])
		check(room.turn.lit == 1, "the same move twice, and only one is lit", room.turn.lit)
		local was = shares(room)
		D.noteCast(p, A.byId[bar.E])
		D.noteCast(p, A.byId[bar.R])
		check(room.turn.lit == 3, "Q, E and R: all three", room.turn.lit)
		wait(1)
		return was - shares(room), 2
	end
	function DO.tanker(_inst: any, room: any)
		check(#room.turn.folk == 2, "two people hide in there")
		wait(1)
		local lured, m = 0, nil
		for _, x in alive(room) do
			if (x.lureUntil or 0) > h.now() then
				lured, m = lured + 1, x
			end
		end
		check(lured >= 2, "and they go for them, " .. lured .. " of " .. #alive(room))
		if m then
			blow(m, { amount = 10 })
			wait(0.5)
			check((m.lureUntil or 0) < h.now(), "the one the Tanker strikes leaves them alone")
		end
		local t0 = h.now()
		while room.state ~= "cleared" and h.now() - t0 < 40 do
			heal()
			down(room)
			wait(0.2)
		end
		local c = 0
		for _, f in room.turn.folk do
			c += if f.r.kind == "freed" then 1 else 0
		end
		check(c == 2, "with the last of them down, both walk out")
		return 1, 1
	end
	function DO.healer(inst: any, room: any)
		local r = room.turn.r
		check(r and r.model:GetAttribute("Down") == true, "somebody lies there")
		put(room.turn.at + Vector3.new(0, 3, 10))
		local before = #(inst.allies or {})
		local note = D.noteCast
		if process.args[2] == "tell" then
			D.noteCast = function(q, ab)
				print("noted", ab and ab.id, ab and ab.kind, ab and ab.heal, room.turn.over, room.turn.mine, inst.at, room.index, room.state)
				note(q, ab)
			end
			local st = S.HunterLive.progress.stateOf(session)
			print("open", st.open.E, st.open.R, "xp", st.xp, session.profile.Data.hlProg == st, p.Character:GetAttribute("AbilityIdQ"), p.Character:GetAttribute("AbilityIdR"))
			print("before", p.Character:GetAttribute("AbilityIdE"), S.HunterLive.mana(p, session).cur, r.model:GetAttribute("Down"))
		end
		cast("E")
		wait(2.5)
		D.noteCast = note
		check(r and r.model.Parent and r.model:GetAttribute("Down") == nil, "a move that heals, and they stand")
		check(#(inst.allies or {}) == before + 1 and inst.allies[#inst.allies] == r and r.fighter and r.hum.WalkSpeed >= 15, "and come along: one more in the party", #(inst.allies or {}))
		check(not table.find(inst.extras or {}, r), "(no longer somebody who only stands there)")
		return 1, 1
	end
	function DO.grave(_inst: any, room: any)
		local U = S.HunterLive.power.risen
		local st = U.of(p)
		check(#st.echoes >= 1, "an echo lies there before anything has died")
		put(room.turn.at + Vector3.new(0, 3, 6))
		local n = U.raise(p, nil)
		check(n >= 1 and room.turn.over, "raised, it is yours", n)
		wait(0.3)
		return n, 1
	end

	print("1. the first three Gates")
	fresh("fighter")
	for n = 0, 2 do
		local inst = open(n)
		if inst then
			local _, k = mineOf(inst)
			check(k == (if n == 2 then 1 else 0), string.format("Gate %d: %s", n + 1, if n == 2 then "one hall of the class's own" else "none yet"), k)
			leave(inst)
		end
	end
	check(HW.state(life).mineHall == 2, "and it is written down")

	for _, key in Mine.ORDER do
		if only and only ~= key then
			continue
		end
		local class = if key == "grave" then "mage" else key
		print("2. " .. key .. ": " .. Mine.OF[key].name)
		for pass = 1, 2 do
			fresh(class, if key == "grave" then 13 else 5)
			if key == "grave" then
				chart("gravecaller", class)
			end
			local inst = open(2)
			if not inst then
				continue
			end
			local room = mineOf(inst)
			if not room then
				check(false, "the third Gate has its hall")
				leave(inst)
				continue
			end
			check(room.turn.mine == key, "the third Gate has it", room.turn.mine)
			if not reach(inst, room) then
				check(false, "        the way there opens")
				leave(inst)
				continue
			end
			if pass == 1 then
				check(D.turns.line(room) ~= nil, "        its hint is on the Gate's plate", D.turns.line(room))
				local ok, took, least = pcall(DO[key], inst, room)
				check(ok and took >= least, string.format("        done as the class does it: worth %s", if ok then string.format("%.1f healths", took) else "nothing"), took)
			end
			local t0 = h.now()
			while room.state ~= "cleared" and h.now() - t0 < 40 do
				heal()
				put(middle(room.layout))
				down(room)
				wait(0.25)
			end
			wait(0.3)
			check(room.state == "cleared" and not room.turn.broken, if pass == 1 then "        the hall opens" else "        left alone, it opens all the same", room.turn.broken)
			local left = 0
			for _, x in inst.layout.model:GetDescendants() do
				left += if x.Name == "ClassStone" then 1 else 0
			end
			check(left == 0, "        nothing of it stays behind", left)
			leave(inst)
		end
	end
	_ = lines
end

Harness.run(driver, h, nil, 20000)
for _, e in h.errors do
	if not string.find(tostring(e), "stay plain blocks", 1, true) and not string.find(tostring(e), "Instance has been destroyed", 1, true) then
		check(false, "(harness) " .. tostring(e))
	end
end
if failures > 0 then
	print(string.format("\nclass_hall_check: %d FAILED", failures))
	process.exit(1)
end
print("\nclass_hall_check: all ok")
