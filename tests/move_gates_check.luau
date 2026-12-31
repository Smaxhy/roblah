--[[
	EACH MOVE HAS ITS GATE (server/HunterLive/DungeonLesson), played on the real server by a Hunter of twelve
	from their first Gate to their seventh:
	  1. the first opens the Move slot (E), the second the Power (R), the fourth the Guard (T), the sixth the
	     Ultimate (G): in the middle of the Gate, said in one line, one a Gate, never sooner
	  2. something stands stone still to try it on: blows don't break it, the move does, and it comes straight back
	  3. a hall made for the move, in that Gate or the next; used, it does what its line says; left alone, the
	     hall still opens with its last monster
	  4. somebody who has levels without the Gates has the slots too, and nobody who had one loses it
		lune run tests/move_gates_check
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
local Lesson = Dungeon.Turns.Lesson
local P = h.require(h.sharedRoot.Hunter.Progression)
local Abilities = h.require(h.sharedRoot.Hunter.Abilities)
local Vector3, CFrame = h.roblox.Vector3, h.roblox.CFrame
local wait = Harness.task.wait

print("0. the record")
do
	local new = P.clean({ v = 1, xp = 0, open = {} })
	check(next(new.open) == nil, "a new Hunter's four slots are shut")
	local old = P.clean({ v = 1, xp = P.totalFor(9) })
	check(old.open.E and old.open.R and old.open.T and not old.open.G, "a record from before keeps every slot its level had")
	local again = P.clean({ v = 1, xp = P.totalFor(2), open = { E = true, R = true, junk = true } })
	check(again.open.E and again.open.R and not again.open.T and not again.open.junk, "and an open one stays open, whatever the level")
	local far = P.clean({ v = 1, xp = P.totalFor(20), open = {} })
	check(far.open.G and far.open.E, "level 20 without one Gate: all four")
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
	local prog = S.HunterLive.progress
	local life: any = nil
	local serial = 0
	local function fresh(class: string)
		serial += 1
		life = sim:newLife({ seed = 5100 + serial, difficulty = "normal" })
		life.first, life.age, life.year, life.form = "Hana", 12, 12, "hunter_e"
		life.flags.awakened, life.flags.licensed, life.flags["class_" .. class] = true, true, true
		for _, key in { "strength", "agility", "intelligence", "willpower", "charisma" } do
			life.stats[key] = math.floor(sim:statCap(life, key) * 0.35)
		end
		life.stats.vitality = sim:maxHealthOf(life)
		HW.state(life).mode = "normal"
		session.profile.Data.life = life
		session.profile.Data.hlProg = P.clean({ v = 1, xp = 0, open = {} })
	end
	local function put(at: any)
		local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if root then
			root.CFrame = CFrame.new(at)
		end
	end
	local function heal()
		local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health > 0 then
			hum.Health = hum.MaxHealth
		end
	end
	local function on(slot: string): string?
		return p.Character and p.Character:GetAttribute("AbilityId" .. slot)
	end
	local function open(): any
		life.pending, life.queue, life.scheduled = nil, {}, {}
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
	local function cast(slot: string)
		local ch = p.Character
		ch:SetAttribute("ManaSurge", 200)
		wait(0.3)
		S.HunterLive.admin.cast(p, session, slot, nil)
	end
	local function strike(m: any, share: number)
		if D.hpOf(m) > 0 then
			m.hum.Health = math.max(0, m.hum.Health - m.hum.MaxHealth * share)
		end
	end

	-- one Gate, played. use: the made halls are played with their move; else everything is only struck down
	local function play(n: number, use: boolean): any
		local inst = open()
		if not inst then
			return {}
		end
		local r: any = { made = {}, opened = nil, before = {}, inst = inst, halls = #inst.rooms - 1 }
		for _, slot in Lesson.ORDER do
			r.before[slot] = on(slot) ~= nil
		end
		for i, room in inst.rooms do
			if room.kind == "boss" then
				break
			end
			local t0 = h.now()
			local pressed = 0
			while room.state ~= "cleared" and not inst.done and h.now() - t0 < 120 do
				heal()
				local turn = room.turn
				local slot = turn and turn.slot
				if room.state == "wait" then
					put(middle(room.layout))
				elseif room.task then
					room.task.over = true -- (what the hall asks for is DungeonGoals' own check's)
					for _, m in table.clone(room.monsters) do
						strike(m, 1)
					end
				elseif slot and turn.woke and use and not r.made[slot] and h.now() - t0 < 60 then
					if turn.broken then
						r.broke = slot
						break
					end
					local alive = {}
					for _, m in room.monsters do
						if D.hpOf(m) > 0 and m.model.PrimaryPart then
							table.insert(alive, m)
						end
					end
					local was, ready = 0, true
					for _, m in alive do
						was += m.hum.Health / m.hum.MaxHealth
					end
					if slot == "E" then
						local t = turn.throwers[1]
						put(t.m.model.PrimaryPart.Position + Vector3.new(0, 0, -20))
					elseif slot == "R" then
						put(turn.at + Vector3.new(0, 3, 11))
						-- (a heap that is asleep lies there)
						r.lying = 0
						for _, m in alive do
							local a_ = m.model:GetAttribute("PackAct")
							r.lying += if a_ == "sleep" or a_ == "heap" then 1 else 0
						end
						r.heaped = #alive
					elseif slot == "T" then
						ready = turn.blow ~= nil and turn.blow.at - h.now() < 1.2
						put(turn.m.model.PrimaryPart.Position + Vector3.new(6, 1, 0))
						for k, m in alive do
							if m ~= turn.m then
								m.model:PivotTo(CFrame.new(turn.m.model.PrimaryPart.Position + Vector3.new(math.cos(k) * 8, 0, math.sin(k) * 8)))
							end
						end
					elseif slot == "G" then
						-- (nobody walks in this rig: they are stood round whoever they would have come for)
						ready = #alive >= 5
						put(middle(room.layout))
						for k, m in alive do
							m.model:PivotTo(CFrame.new(middle(room.layout) + Vector3.new(math.cos(k) * 9, 0, math.sin(k) * 9)))
						end
					end
					if ready then
						pressed += 1
						cast(slot)
						wait(if slot == "T" then 1.6 else 2)
						local left, still = 0, 0
						for _, m in alive do
							if m.model.Parent then
								left += math.max(0, m.hum.Health) / m.hum.MaxHealth
								still += if (m.exposedUntil or 0) > h.now() then 1 else 0
							end
						end
						if process.args[1] == "tell" then
							print(slot, "used", turn.used, "held", turn.held, "took", was - left, was, turn.guard and turn.guard[p], h.now())
						end
						if slot == "R" then
							-- (it is up, or gone: nothing on the plate asks for R on a heap any more)
							r.hint = not turn.over
						end
						if (turn.used or 0) > 0 or (turn.held or 0) > 0 then
							r.made[slot] = { took = was - left, of = was, open = still, held = turn.held }
						end
					end
				else
					if slot then
						r.seen = slot
						r.woke = turn.woke
					end
					put(middle(room.layout))
					for _, m in table.clone(room.monsters) do
						strike(m, 1)
					end
				end
				wait(0.25)
			end
			if room.state ~= "cleared" then
				r.stuck = i
				break
			end
			wait(0.3)
			local les = inst.lesson
			if les and les.done and not r.opened and les.who[p] then
				r.opened, r.at = les.who[p], i
				r.move = on(r.opened)
				local s = les.stone
				r.stone = s ~= nil
				if s then
					r.asks = D.newMove(inst, p)
					local root = s.m.model.PrimaryPart
					put(root.Position + Vector3.new(0, 0, 8))
					S.HunterLive.hurt(s.m, 200, life, nil, true)
					wait(0.3)
					r.chipped = s.m.hum.Health > 0
					local cards = S.HunterLive.power.powers
					r.cardsWait = not (cards and (cards.view(p) or {}).open)
					r.cards = inst.powers == true
					local off = root.Position - s.at
					if process.args[1] == "tell" then
						print("stone off by", off.X, off.Z)
					end
					r.stillThere = Vector3.new(off.X, 0, off.Z).Magnitude < 3
					cast(r.opened)
					wait(2.2)
					r.fell = D.hpOf(s.m) <= 0 or not s.m.model.Parent
					r.back = (p.Character:GetAttribute("AbilityId" .. r.opened) ~= nil) and les.stone == nil
					r.asksOn = D.newMove(inst, p)
				end
			end
		end
		D.abandon(inst)
		life.battle = nil
		HW.state(life).counts.raids = n
		prog.stateOf(session).stats.gates = n
		wait(0.5)
		return r
	end

	print("1. a Hunter's first seven Gates")
	fresh("fighter")
	local want = { "E", "R", nil, "T", nil, "G", nil } :: { any }
	local owed: { [string]: boolean } = {}
	for n = 1, 7 do
		local r = play(n, true)
		check(not r.stuck and not r.broke, string.format("Gate %d: every hall opens (%d halls)", n, r.halls or 0), r.broke or r.stuck)
		check(r.opened == want[n], string.format("Gate %d opens %s", n, want[n] and ("the " .. Abilities.SLOT_INFO[want[n]].name .. " slot (" .. want[n] .. ")") or "nothing"), r.opened)
		if want[n] and r.opened then
			check(not r.before[want[n]] and r.move ~= nil, "        shut on the way in, open with a move in it: " .. tostring(r.move))
			check(r.stone and r.chipped and r.stillThere and r.fell and r.back, "        a stone one to try it on: blows don't break it, the move does", string.format("stone %s, chipped %s, still %s, fell %s, back %s", tostring(r.stone), tostring(r.chipped), tostring(r.stillThere), tostring(r.fell), tostring(r.back)))
			check(r.asks ~= nil and r.asksOn == nil, "        and the Gate's plate asks for just that while it stands there", tostring(r.asks) .. " / " .. tostring(r.asksOn))
			check(r.cardsWait and r.cards == (n > 1), if n == 1 then "        and no power cards at all: those are new in the second" else "        and a hall's three power cards wait until it has been tried: one thing at a time", r.cards)
			owed[want[n]] = true
		end
		if r.made.R then
			check((r.lying or 0) >= 2 and r.lying == r.heaped and r.hint == false, string.format("        the heap lies there asleep, all %d of it, and is up afterwards", r.heaped or 0), tostring(r.lying) .. " lie, hint " .. tostring(r.hint))
		end
		for slot, m in r.made do
			check(owed[slot], string.format("        the hall made for %s: it takes %.1f of %.1f healths off them (%d stand open)", slot, m.took, m.of, m.open), "before the slot was open")
			check(m.took >= (if slot == "E" then 0 elseif slot == "T" then 1.2 else 3) and (slot ~= "E" or m.open >= 2) and (slot ~= "T" or m.open >= 4), "        and that is worth pressing it for")
			owed[slot] = nil
		end
	end
	local left = ""
	for slot in owed do
		left ..= slot
	end
	check(left == "", "each of the four had its hall, in that Gate or the next", left)

	print("2. left alone")
	fresh("mage")
	local seen = ""
	for n = 1, 7 do
		local r = play(n, false)
		check(not r.stuck, string.format("Gate %d: struck down with nothing but blows, every hall opens", n), r.stuck)
		seen ..= r.seen or ""
	end
	print("        halls made for a move that were walked through without it: " .. seen)

	print("3. levels without the Gates")
	fresh("assassin")
	session.profile.Data.hlProg.xp = P.totalFor(5)
	prog.grant(p, session, P.totalFor(6) - P.totalFor(5) + 1, "kill")
	check(prog.stateOf(session).open.E and not prog.stateOf(session).open.R, "level 6 without a Gate: the Move slot")
end

Harness.run(driver, h, nil, 20000)
for _, e in h.errors do
	-- (this rig throws when a fallen monster's body is asked anything; the engine answers nil. And it has no
	-- EditableMesh: the monsters' kit says so once)
	if not string.find(tostring(e), "stay plain blocks", 1, true) and not string.find(tostring(e), "Instance has been destroyed", 1, true) then
		check(false, "(harness) " .. tostring(e))
	end
end
if failures > 0 then
	print(string.format("\nmove_gates_check: %d FAILED", failures))
	process.exit(1)
end
print("\nmove_gates_check: all ok")
