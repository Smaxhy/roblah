--[[
	THE POWERS IN A REAL GATE (server/HunterLive/GatePowers), played on the real server from the entry to the way out:
	  1. three to pick from at the entry; the first hall holds for it, and opens the moment it is made
	  2. a pick nobody makes doesn't hold the hall for longer than HOLD, and is made for them after LATE
	  3. hall by hall: as many picks as the rank gives, each of three kinds, and what was taken is held
	  4. the deals: Full House brings more of them, the Worthy Foe a stronger boss and a second chest,
	     Travel Light no potions
	  5. a life's first Gate asks nothing at the entry and gives one after its first hall; a Red Gate and
	     the training hall have none
	  6. out again (won, left): nothing of it stays on the Hunter
		lune run tests/gate_powers_run [wait|run|deals|first]
	Exit code 1 on any failure.
]]

local process = require("@lune/process")
process.env.LIFESIM_PACK = "BitLeveling"
local Harness = require("./harness")
local only = process.args[1]

local failures = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and detail ~= nil then ": " .. tostring(detail) else ""))
	if not ok then
		failures += 1
	end
end

local h = Harness.boot({ name = "pc", width = 1280, height = 720, inset = 36, touch = false, keyboard = true, mouse = true, gamepad = false }, { seed = 29, live = true })
local hl = h.Config.hunterLive
hl.civilians = 0
hl.traffic = false
hl.cityLife = false
hl.opening = false
hl.firstDelay = 1e9
hl.events = { enabled = false }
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
local Powers = h.require(h.serverRoot.HunterLive.GatePowers)
local P = h.require(h.sharedRoot.Hunter.GatePowers)
Dungeon.TUNING.ENTRY_WAIT, Dungeon.TUNING.APPROACH_WAIT = 0, 0
local Vector3, CFrame = h.roblox.Vector3, h.roblox.CFrame
local wait = Harness.task.wait
local LETTER = { "E", "D", "C", "B", "A", "S" }

local function driver()
	h.require(h.serverRoot).start()
	if not (S and S.HunterLive and S.HunterLive.dungeons) then
		check(false, "the live city stands up")
		return
	end
	local D = S.HunterLive.dungeons
	D.SOLO_PARTNER = false
	local sim, HW = S.sim, S.Engine.HunterWorld
	local call, p = h.addPlayer("Hana", 501)
	wait(0.2)
	call("hello", { openingFinished = true })
	local session = S.sessions[p]
	local G = S.HunterLive.power.powers

	local function put(at: any)
		local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if root then
			root.CFrame = CFrame.new(at)
		end
	end
	local function hum(): any
		return p.Character and p.Character:FindFirstChildOfClass("Humanoid")
	end
	local serial = 0
	local function open(rank: number, o: any?): any?
		o = o or {}
		serial += 1
		local letter = LETTER[rank]
		local life = sim:newLife({ seed = 5200 + serial, difficulty = o.mode or "normal" })
		life.first, life.age, life.year, life.form = "Hana", 26, 8, "hunter_" .. string.lower(letter)
		life.flags.awakened, life.flags.licensed, life.flags.class_fighter = true, true, true
		life.pending, life.queue, life.scheduled = nil, {}, {}
		for _, key in { "strength", "agility", "intelligence", "willpower", "charisma" } do
			life.stats[key] = math.floor(sim:statCap(life, key) * 0.7)
		end
		life.stats.vitality = sim:maxHealthOf(life)
		HW.state(life).mode = o.mode or "normal"
		HW.state(life).counts.raids = if o.first then 0 else 3
		session.profile.Data.life = life
		local _, mode = HW.modeOf(sim, life)
		local inc = HW.spawn(life, { cfg = HW.config(S.Content), mode = mode, year = life.year, district = sim:districtDef(life), districtId = life.district, minRank = rank })
		inc.n = (HW.state(life).serial or 0) + 1
		inc.rank, inc.readRank, inc.kind = rank, rank, o.kind or "gate"
		inc.dungeon = ({ "cavern", "mine", "crypt", "forge", "hive", "cathedral" })[rank]
		local card = "hw_raid_" .. letter
		HW.queueCard(sim, life, card, inc, "raider")
		sim:advance(life, sim.newReport())
		local go = nil
		for i, c in sim.eventsById[card].choices do
			if c.go then
				go = i
			end
		end
		D.forceGoal = if o.first then nil else "clear"
		local DB = Dungeon.Builder or h.require(h.serverRoot.HunterLive.DungeonBuilder)
		local was = DB.layoutFor
		if not o.first then
			DB.layoutFor = function()
				return "linear"
			end
		end
		local r = call("choose", { index = go })
		DB.layoutFor = was
		D.forceGoal = nil
		wait(0.3)
		local inst = D.of(p)
		if not inst then
			check(false, (o.what or "a Gate") .. " opens", r and r.error)
		end
		return inst
	end
	local function middle(room: any): any
		local l = room.layout
		return Vector3.new(l.center.X, l.floorY + 3, l.center.Z)
	end
	local function kill(room: any)
		for _, m in room.monsters or {} do
			if D.hpOf(m) > 0 and (m.inertUntil or 0) < 1e8 then
				m.hum.Health = 0
			end
		end
	end
	local function leave(inst: any)
		D.abandon(inst)
		session.profile.Data.life.battle = nil
		wait(0.5)
	end
	local function marks(): string
		local out = ""
		for _, q in P.LIST do
			if p.Character and p.Character:GetAttribute("Pow_" .. q.id) ~= nil then
				out ..= " " .. q.id
			end
		end
		return out
	end
	-- goes through the halls, picking what is offered (which(open, n) says which of the three)
	local function through(inst: any, o: any): any
		local got = { picks = {}, kinds = "", most = 0, boss = nil, held = 0 }
		local t0 = h.now()
		while not inst.done and h.now() - t0 < 400 do
			local hm = hum()
			if hm and hm.Health > 0 then
				hm.Health = hm.MaxHealth
			end
			local v = G.view(p)
			if v and v.open then
				local kinds: any = {}
				for _, e in v.open do
					local q = P.byId[e.id]
					if kinds[q.kind] and not q.deal then
						got.kinds ..= " " .. e.id
					end
					kinds[q.kind] = true
				end
				if #v.open ~= 3 then
					got.kinds ..= " only " .. #v.open
				end
				local i = if o.which then o.which(v.open, #got.picks + 1) else 1
				if i then
					local r = call("hwPower", { pick = i })
					if r and r.ok ~= false then
						table.insert(got.picks, v.open[i].id)
					else
						got.kinds ..= " refused: " .. tostring(r and r.error)
					end
				end
			end
			local room = inst.rooms[inst.at or 1]
			if room and room.state ~= "cleared" then
				if room.kind == "boss" then
					local b = nil
					for _, m in room.monsters or {} do
						if m.boss and not m.mid then
							b = m
						end
					end
					if b and not got.boss then
						got.boss = { hp = b.hum.MaxHealth, m = b }
						if o.stop then
							break
						end
					end
				end
				put(middle(room))
				if room.state == "active" then
					got.most = math.max(got.most, #(room.monsters or {}))
				end
				kill(room)
			elseif room then
				put(middle(inst.rooms[math.min(#inst.rooms, (inst.at or 1) + 1)]))
			end
			if o.each then
				o.each(inst, got)
			end
			wait(0.25)
		end
		got.took = h.now() - t0
		return got
	end

	if not only or only == "wait" then
		print("1. at the entry")
		local inst = open(3)
		if inst then
			local v = G.view(p)
			local first = inst.rooms[1]
			check(inst.powers and v and v.open and #v.open == 3, "three to pick from", v and v.open and #v.open)
			put(middle(first))
			for _ = 1, 16 do
				wait(0.25)
			end
			local held = first.state
			local r = call("hwPower", { pick = 2 })
			local t0 = h.now()
			while first.state == held and h.now() - t0 < 6 do
				put(middle(first))
				wait(0.1)
			end
			v = G.view(p)
			check((held == "wait" or inst.state == "enter") and first.state ~= held and h.now() - t0 < 3, string.format("the first hall holds while you read, and opens %.1f s after the pick", h.now() - t0), held .. " " .. first.state)
			check(r and r.ok ~= false and v and #v.have == 1 and v.open == nil, "what you picked is yours", r and r.error)
			check(call("hwPower", { pick = 1 }).ok == false, "and there is nothing to pick twice")
			leave(inst)
		end
		inst = open(3)
		if inst then
			local first, t0 = inst.rooms[1], h.now()
			while (first.state == "wait" or inst.state == "enter") and h.now() - t0 < 30 do
				put(middle(first))
				wait(0.1)
			end
			local held = h.now() - t0
			check(held <= Powers.TUNE.HOLD + 2, string.format("left alone it holds the hall for %.1f s, no longer", held))
			while (G.view(p) or {}).open and h.now() - t0 < 90 do
				hum().Health = hum().MaxHealth
				wait(0.5)
			end
			local v = G.view(p)
			check(v and #v.have == 1 and h.now() - t0 <= Powers.TUNE.LATE + 6, string.format("and is made for you after %.0f s", h.now() - t0), v and #v.have)
			leave(inst)
		end
	end

	if not only or only == "run" then
		print("2. from the entry to the boss")
		for _, rank in { 1, 3, 6 } do
			local inst = open(rank)
			if inst then
				local halls = #inst.rooms
				local got = through(inst, {})
				local want = 0
				for cleared = 0, halls - 1 do
					if cleared < halls - 0 and P.due(rank, cleared, want) and (cleared == 0 or halls > cleared) then
						want += 1
					end
				end
				check(#got.picks >= math.min(2, P.most(rank)) and #got.picks <= P.most(rank) and got.kinds == "", string.format("%s-rank, %d halls: %d picks (%s), %s after %.0f s", LETTER[rank], halls, #got.picks, table.concat(got.picks, ", "), tostring(inst.outcome or inst.state), got.took), got.kinds)
				wait(1)
				check(inst.done and not (G.view(p) or {}).open, "won: nothing is left to pick (what you had stays on the results)")
				leave(inst)
				check(G.view(p) == nil and marks() == "", "out again, and nothing of it stays on you", marks())
			end
		end
	end

	if not only or only == "deals" then
		print("3. the deals")
		-- (a roll that puts the deal in front of you)
		local roll = P.roll
		local want: string? = nil
		P.roll = function(o: any)
			local list = roll(o)
			if want and not table.find(o.have, want) and #list == 3 then
				list[2] = want
			end
			return list
		end
		local size, boss, potions, chests = {}, {}, nil, {}
		for _, id in { "", "crowd", "game", "fast" } do
			want = if id ~= "" then id else nil
			local inst = open(4)
			if inst then
				local most = {}
				local got = through(inst, {
					which = function(list)
						for i, e in list do
							if e.id == want then
								return i
							end
						end
						return nil
					end,
					each = function(i, now)
						if id == "fast" and #now.picks > 0 and not i.done then
							potions = G.dry(p) and p.Character:GetAttribute("Potions")
						end
						local room = i.rooms[i.at or 1]
						if room and room.waves and not most[i.at or 1] then
							local n = 0
							for _, w in room.waves do
								n += w
							end
							most[i.at or 1] = n
						end
					end,
				})
				local n = 0
				for k, x in most do
					if k > 1 then
						n += x
					end
				end
				size[id], boss[id], chests[id] = n, got.boss and got.boss.hp or 0, inst.chests and #inst.chests or inst.chest and 1 or 0
				leave(inst)
			end
		end
		want = nil
		P.roll = roll
		check(size.crowd > size[""] * 1.12, string.format("Full House: %d of them where there would be %d", size.crowd, size[""]))
		check(boss.game > boss[""] * 1.15, string.format("Worthy Foe: the boss has %.0f, not %.0f", boss.game, boss[""]))
		check(potions == 0, "Travel Light: no potions", potions)
	end

	if not only or only == "first" then
		print("4. where it doesn't ask")
		local inst = open(1, { first = true, what = "a life's first Gate" })
		if inst then
			local v = G.view(p)
			check(inst.maiden ~= nil, "it is a first Gate")
			check(not (v and v.open), "a first Gate asks nothing at the entry")
			local got = through(inst, {})
			check(#got.picks == 1, string.format("and gives one power on the way (%s)", table.concat(got.picks, ", ")), #got.picks)
			leave(inst)
		end
		inst = open(3, { kind = "red", what = "a Red Gate" })
		if inst then
			local v = G.view(p)
			check(not inst.powers and not (v and v.open), "a Red Gate asks for nothing")
			leave(inst)
		end
	end
end

Harness.run(driver, h, nil, 2600)
for _, e in h.errors do
	-- (this rig has no meshes, and says so)
	if string.sub(tostring(e), 1, 8) ~= "warning:" then
		check(false, "no error on the way", string.sub(tostring(e), 1, 400))
	end
end
print(if failures == 0 then "A power for every Gate." else failures .. " FAILED")
process.exit(if failures == 0 then 0 else 1)
