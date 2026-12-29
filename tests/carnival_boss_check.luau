--[[
	THE NIGHT CARNIVAL'S THREE GREAT ONES, FOUGHT ON THE LIVE SERVER (tests/carnival_check has the rest of the pack):
		lune run tests/carnival_boss_check [dungeon] [mids] [guest]
	  dungeon a Gate of the Night Carnival and one of its Last Show, from the first room to the last: its own look, only its own
	          creatures in it, every room can be cleared, and at the end it is won
	  mids    Tollbelly in a B-rank Gate and Votive in an A-rank one hold the middle room with the attacks they were
	          drawn with and with nothing else, a new set of turns in their second half; each lands where it is shown
	  guest   The Last Guest, from its first word to its last: it bows after three moves with nothing left on the
	          floor, three lights go out a second apart; whoever strikes gets a seat and it bows again; a quiet house
	          opens its chest and ends the act; its Health never skips an act; three broken bows lock nobody out;
	          it goes through all three acts, and falls only in the last
	Exit code 1 on any failure.
]]
local process = require("@lune/process")
local only = {}
for _, a in process.args do
	if a ~= "--" then
		only[a] = true
	end
end
local function part(name: string): boolean
	return next(only) == nil or only[name] == true
end
local Rig = require("./work_rig")
Rig.run("carnival_boss_check", { maxSeconds = 30000, hunters = { { "Kai", 911, 6, "fighter" } } }, function(t)
	local check, S = t.check, t.S
	local h = t.h
	local D = S.HunterLive.dungeons
	local Attacks = h.require(h.sharedRoot.Hunter.CarnivalAttacks)
	local Moves = h.require(h.serverRoot.HunterLive.CarnivalMoves)
	local Guest = h.require(h.serverRoot.HunterLive.CarnivalGuest)
	local Mids = h.require(h.serverRoot.HunterLive.CarnivalMids)
	local kai = t.who[1]
	local walking = S.HunterLive.power.playHelpers.walking
	local function alive()
		local x = kai.p.Character and kai.p.Character:FindFirstChildOfClass("Humanoid")
		if x then
			x.Health = x.MaxHealth
		end
		local w = walking[kai.p]
		if w then
			w.invulnUntil = h.now() + 5
		end
	end
	local Tools = h.require(h.serverRoot.Admin).tools
	local function busy(inst: any): boolean
		return inst.intro ~= nil and inst.intro.untilT > h.now()
	end
	local function fight(id: string): any
		if D.of(kai.p) then
			D.leave(kai.p)
			t.wait(9)
		end
		local life = kai.life
		life.pending, life.queue = nil, {}
		life.difficulty = "normal"
		t.walk(kai)
		local why = Tools.fight.ops.bossFight({ data = kai.session.profile.Data, target = kai.p, session = kai.session, admin = kai.p }, { id = id })
		local inst = D.of(kai.p)
		if why or not inst then
			check(false, id .. ": its room opens", why)
			return nil
		end
		for _ = 1, 120 do
			alive()
			t.wait(0.25)
			if inst.boss and (inst.boss.m.inertUntil or 0) < h.now() and not busy(inst) then
				break
			end
		end
		if not inst.boss then
			check(false, id .. ": it comes out", tostring(inst.state) .. " " .. tostring(inst.at))
			return nil
		end
		return inst
	end
	local function list(set: any): string
		local out = {}
		for k, v in set do
			table.insert(out, string.gsub(tostring(k), "^cv_", "") .. " " .. tostring(v))
		end
		table.sort(out)
		return table.concat(out, ", ")
	end
	-- what is told to the player (their marks and their lines), since `n`
	local function told(n: number, what: string): number
		local k = 0
		for _, d in t.pushesTo(kai.p, n) do
			if type(d) == "table" and d.what == what then
				k += 1
			end
		end
		return k
	end

	if part("guest") then
		print("== the last guest")
		local inst = fight("last_guest")
		if inst then
			local boss = inst.boss
			local m, g = boss.m, boss.guest
			check(g ~= nil and inst.theme == "lastshow" and boss.phases == 3 and m.model:GetAttribute("Act") == 1, "The Last Guest stands in its own house, and has three acts", string.format("%s %s %s", tostring(inst.theme), tostring(boss.phases), tostring(m.model:GetAttribute("Act"))))
			local company = 0
			for _, x in inst.rooms[#inst.rooms].monsters do
				company += if x ~= m then 1 else 0
			end
			local size = inst.rooms[#inst.rooms].layout.size
			check(company == 0 and math.min(size.X, size.Y) >= 96, "alone, on a floor at least 96 studs across", string.format("%d with it, %.0f by %.0f", company, size.X, size.Y))
			check(next(m.def.sp) == nil and boss.rules ~= nil and boss.rules.learns == false, "it has its own fight and nobody else's rules")
			local lamps = 0
			for _ in g.lights or {} do
				lamps += 1
			end
			check(lamps == 3, "the three footlights are its room's own", lamps)
			local function blow(amount: number): number
				m.byBlow = true
				local n = select(1, m.guard(m, amount, false, kai.life))
				m.byBlow = nil
				if n > 0 then
					m.hum.Health = math.max(0, m.hum.Health - n)
				end
				return n
			end
			local function till(state: string, secs: number): boolean
				for _ = 1, math.ceil(secs / 0.1) do
					if g.state == state then
						return true
					end
					alive()
					t.wait(0.1)
				end
				return g.state == state
			end
			local n0 = t.mark()
			check(till("bow", 40), "it bows", g.state)
			local three = 0
			for _, n in Guest.TUNE.rows[1][1] do
				three += (Moves.landed[n] or 0)
			end
			check(three == 3 and told(n0, "cv_tele") >= 3, "after three moves of its own", list(Moves.landed))
			check(told(n0, "cv_bow") == 1 and m.zones == nil and #g.casts == 0, "and nothing of its is left on the floor")
			-- somebody claps
			t.wait(0.7)
			local hp = m.hum.Health
			blow(1000)
			check(m.hum.Health >= hp - 1000 * Guest.TUNE.bow.dull - 1 and g.clapped[kai.p] == true, "a blow while it bows hardly touches it, and was heard", hp - m.hum.Health)
			local seats = Moves.landed.cv_seat or 0
			check(till("seats", 5) and #g.casts == 1 and g.casts[1].id == "cv_seat", "whoever clapped gets a seat", g.state)
			check(till("bow", 5) and Moves.landed.cv_seat == seats + 1, "it lands, and the Guest bows again", g.state)
			-- a cast from before, what burns, and the company's blows are no clapping
			g.castAt[kai.p] = g.bowAt - 1
			t.wait(0.8)
			m.byCast = { id = "whirl" }
			m.guard(m, 50, false, kai.life)
			m.byCast = nil
			m.guard(m, 50, false, kai.life)
			m.guard(m, 50, false, nil)
			check(next(g.clapped) == nil, "what was cast before, what burns and what your company does is not clapping")
			local from = h.now()
			local dark = 0
			for _ = 1, 60 do
				if g.state ~= "bow" then
					break
				end
				alive()
				t.wait(0.05)
				dark = math.max(dark, g.dark)
			end
			check(g.dark == 3 and g.state == "open", "a quiet house: the third light is out and its chest opens", g.state .. " " .. g.dark)
			check((m.exposedUntil or 0) > h.now() + 3 and m.model:GetAttribute("GuestPose") == "open", "it stands open for a while", (m.exposedUntil or 0) - h.now())
			local _ = from
			-- no act is skipped, however hard it is hit
			blow(1e12)
			check(math.abs(m.hum.Health / boss.maxHp - Guest.TUNE.held[1]) < 0.01, "however hard it is hit, the first act keeps its share of its Health", m.hum.Health / boss.maxHp)
			local function next_(act: number): boolean
				for _ = 1, 200 do
					if boss.phase == act and m.model:GetAttribute("Act") == act and not busy(inst) and (m.inertUntil or 0) < h.now() then
						return true
					end
					alive()
					t.wait(0.1)
				end
				return false
			end
			check(next_(2), "and the second act begins", tostring(boss.phase) .. " " .. tostring(m.model:GetAttribute("Act")))
			-- the second: nobody can keep quiet. After three bows it goes on by itself
			local bows = g.bows
			local gaveUp = false
			for _ = 1, 900 do
				alive()
				if g.state == "bow" and h.now() > g.bowAt + 0.6 and next(g.clapped) == nil then
					blow(10)
				end
				t.wait(0.1)
				if g.act == 3 then
					gaveUp = true
					break
				end
			end
			check(gaveUp and g.bows == bows + 3, "three bows broken in a row lock nobody out: the last act begins all the same", string.format("act %d after %d bows", g.act, g.bows - bows))
			check(next_(3), "it is in its third act", tostring(boss.phase) .. " " .. tostring(m.model:GetAttribute("Act")))
			blow(1e12)
			check(m.hum.Health > 0, "it can't fall while anybody still claps for it", m.hum.Health / boss.maxHp)
			-- (it has had enough: its bow comes after the move it is in)
			local at = h.now()
			check(till("bow", 9), "and it bows as soon as its move is over", h.now() - at)
			-- (long enough to have shown every one of its nine: the last row of each act again)
			check(till("open", 8), "a quiet house shows its core", g.state)
			check(g.over == true, "now it can fall")
			for id, a in Attacks.LIST do
				if a.by == "last_guest" and not table.find({ "cv_unmasked", "cv_train", "cv_applause", "cv_gale", "cv_standing", "cv_double" }, id) then
					check((Moves.landed[id] or 0) > 0, a.name .. " was landed", list(Moves.landed))
				end
			end
			blow(1e12)
			t.wait(0.5)
			check(m.hum.Health <= 0, "and falls", m.hum.Health)
			local over = false
			for _ = 1, 80 do
				alive()
				t.wait(0.25)
				local room = inst.rooms[#inst.rooms]
				if inst.done or room.state == "cleared" then
					over = true
					break
				end
			end
			local left = {}
			for _, x in inst.rooms[#inst.rooms].monsters do
				if x.hum.Health > 0 then
					table.insert(left, x.kind)
				end
			end
			check(over, "the show is over: its room is done", string.format("%s, %s left", tostring(inst.rooms[#inst.rooms].state), table.concat(left, " ")))
		end
		-- the third act's own, all of them: a second fight that is only watched
		inst = fight("last_guest")
		if inst then
			local boss = inst.boss
			local g = boss.guest
			-- (each act as long as it takes to have shown all it has)
			for act = 2, 3 do
				boss.def.phases[act - 1].at = 2
				for _ = 1, 900 do
					alive()
					t.wait(0.1)
					local all = boss.phase == act
					for _, row in Guest.TUNE.rows[act] do
						for _, id in row do
							all = all and (Moves.landed[id] or 0) > 0
						end
					end
					if all then
						break
					end
				end
			end
			local missing = {}
			for id, a in Attacks.LIST do
				if a.by == "last_guest" and (Moves.landed[id] or 0) == 0 then
					table.insert(missing, a.name)
				end
			end
			check(#missing == 0, "all nine of its attacks land in its fight", table.concat(missing, ", ") .. " | " .. list(Moves.landed))
		end
	end

	if part("dungeon") then
		print("== the whole of it")
		D.forceGoal = "clear" -- (the goals have a test of their own: tests/gate_goals_check)
		local Kin = h.require(h.sharedRoot.Hunter.CarnivalKin)
		local own = {}
		for _, row in Kin.ROWS do
			own[row[1]] = true
		end
		for _, q in { { "tb_carnival_e", "carnival" }, { "tb_carnival_d", "carnival" }, { "tb_carnival_b", "carnival" }, { "tb_carnival_s", "carnival" }, { "last_guest", "lastshow" } } do
			if D.of(kai.p) then
				D.leave(kai.p)
				t.wait(9)
			end
			local life = kai.life
			life.pending, life.queue, life.battle = nil, {}, nil
			life.difficulty = "normal"
			t.walk(kai)
			S.Engine.Battle.begin(t.sim, life, q[1], { title = q[1] })
			S.HunterLive.enterDungeon(kai.p, kai.session)
			local inst = D.of(kai.p)
			check(inst ~= nil and inst.theme == q[2] and #inst.rooms >= 2, q[1] .. ": its Gate is of the carnival", inst and inst.theme)
			if inst then
				local kinds, strange, stuck, rooms = {}, {}, {}, {}
				for i, room in inst.rooms do
					table.insert(rooms, tostring(room.layout and room.layout.kind or room.kind))
					for _ = 1, 900 do
						-- (whoever sits at the end of the Last Show goes home its own way: "guest" below)
						if room.state == "cleared" or inst.done or (inst.boss and inst.boss.guest) then
							break
						end
						alive()
						t.put(kai.p, room.layout.center + t.Vector3.new(0, 3, 0))
						for _, set in { room.monsters or {}, room.side and room.side.monsters or {} } do
							for _, m in set do
								if not kinds[m.kind] then
									kinds[m.kind] = true
									if not own[m.kind] then
										table.insert(strange, m.kind)
									end
								end
								if D.hpOf(m) > 0 and (m.inertUntil or 0) < h.now() then
									m.hum.Health = 0
								end
							end
						end
						t.wait(0.4)
					end
					if room.state ~= "cleared" and not inst.done and not (inst.boss and inst.boss.guest) then
						table.insert(stuck, i .. " " .. tostring(room.state))
						break
					end
				end
				t.wait(1)
				check(#strange == 0, "with its own creatures and nobody else's", table.concat(strange, ", "))
				local seen = {}
				for k in kinds do
					table.insert(seen, k)
				end
				table.sort(seen)
				if inst.rank >= 5 then
					-- (DungeonPlaces mids: the choir's at A, both of them one after the other at S)
					local held = {}
					for _, room in inst.rooms do
						if room.champion then
							table.insert(held, room.champion)
						end
					end
					local want = if inst.rank == 5 then "mid_lastshow" else "mid_carnival, mid_lastshow"
					check(table.concat(held, ", ") == want, q[1] .. ": who holds the middle of it", table.concat(held, ", "))
				end
				if inst.rank == 1 then
					-- (nobody hangs back in an E-rank Gate: whoever does would never come out there)
					check(kinds.stubbit and kinds.wickskate, "both of its E-rank creatures come out", table.concat(seen, ", "))
				end
				check(#stuck == 0 and (inst.state == "won" or inst.boss ~= nil and inst.boss.guest ~= nil), "and it can be walked to its end: " .. table.concat(rooms, ", ") .. " (" .. table.concat(seen, ", ") .. ")", table.concat(stuck, ", ") .. " " .. tostring(inst.state))
			end
		end
		D.forceGoal = nil
	end

	if part("mids") then
		print("== halfway in")
		local Npcs = h.require(h.serverRoot.HunterLive.Npcs)
		for _, q in { { "mid_carnival", "tollbelly", 4, "tb_carnival_b" }, { "mid_lastshow", "votive", 5, "tb_carnival_a" } } do
			local inst = fight(q[4])
			if inst then
				-- (the same floor, and whoever holds a middle room of such a Gate on it)
				local room = inst.rooms[#inst.rooms]
				for _, x in room.monsters do
					pcall(Npcs.removeMonster, x)
				end
				room.monsters, inst.boss, room.champion = {}, nil, q[1]
				D.spawnMid(inst, room)
				for _ = 1, 40 do
					alive()
					t.wait(0.1)
					if not busy(inst) then
						break
					end
				end
				local boss = inst.boss
				local m = boss.m
				check(m.kind == q[2] and boss.mid == true and inst.rank == q[3], string.format("%s holds a middle room", boss.name), string.format("%s, rank %s, mid %s", tostring(m.kind), tostring(inst.rank), tostring(boss.mid)))
				local function watch(secs: number)
					table.clear(Mids.done)
					for _ = 1, secs * 10 do
						alive()
						t.wait(0.1)
					end
				end
				boss.moves = {}
				watch(26)
				local kinds, strange = 0, {}
				for id in Mids.done do
					kinds += 1
				end
				for id in boss.moves do
					if not (Attacks.LIST[id] and Attacks.LIST[id].by == q[2]) then
						table.insert(strange, id)
					end
				end
				check(kinds >= 3 and #strange == 0, "with what it was drawn with, and nothing else", list(Mids.done) .. " / " .. table.concat(strange, ", "))
				local top = m.hum.MaxHealth
				m.phaseAt = nil
				m.hum.Health = top * 0.45
				t.wait(3)
				check(boss.phase == 2, "half its Health gone: it changes", boss.phase)
				watch(30)
				kinds = 0
				local n = 0
				for _, k in Mids.done do
					kinds += 1
					n += k
				end
				check(kinds >= 3 and n >= 8, "and strikes in pairs", list(Mids.done))
			end
		end
	end
end)
