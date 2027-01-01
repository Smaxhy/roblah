--[[
	GATES FOR THE LEVELER'S CHECKS (tests/leveler_path_check, authority_check): a Hunter of tests/scaling_rig goes into a
	real Gate on the live server and it is played in seconds: halls are walked into, what stands in them falls by the
	server's own `hurt`, and a check can do something to them on the way (be struck, drink, wait).

		local G = require("./leveler_rig").new(rig)
		G.into({ rank, plus?, kind?, story? } | { card }) -> inst     inside
		G.play(inst, { hall = function(room, n) end, boss = function(m) end, secs = n }) -> inst     to its end, won
		G.filled(room) -> room, seconds                                when its monsters stand in it
		G.out()                                                  back in the street
		G.struck(amount)                                         a monster's blow on them, as the fight deals it
]]
local Rig = {}
function Rig.new(rig: any): any
	local env = rig.env
	local S, sim, HW = env.S, env.sim, env.Engine.HunterWorld
	local V3, CF = env.roblox.Vector3, env.roblox.CFrame
	local D = S.HunterLive.dungeons
	local player, session = rig.player, rig.session
	local LETTER = { "e", "d", "c", "b", "a", "s" }
	local G: any = { D = D }
	session.openingFinished = true
	D.forceGoal, D.salt, D.forceLayout = "clear", 11, "linear"
	env.METHODS.MoveTo = function() end
	local function life(): any
		return session.profile.Data.life
	end
	local function tick(n: number)
		for _ = 1, math.max(1, math.floor(n * 5 + 0.5)) do
			env.tick(0.2)
		end
	end
	G.tick = tick
	-- until what lives in a hall stands in it. (The first hall of a Gate waits three seconds for whoever comes along,
	-- Dungeon.TUNING.ENTRY_WAIT: a check that waits just as long is early or late by how the clock rounds)
	function G.filled(room: any): (any, number)
		for i = 0, 59 do
			if room.monsters and #room.monsters > 0 then
				return room, i * 0.2
			end
			env.tick(0.2)
		end
		error("nobody came into hall " .. tostring(room.index) .. " in twelve seconds", 2)
	end
	function G.into(o: any): any
		local l = life()
		local flags = l.flags
		l.year, flags.awakened, flags.licensed = 8, true, true
		HW.state(l).mode = "normal"
		local counts = HW.state(l).counts or {}
		HW.state(l).counts = counts
		counts.raids = math.max(6, counts.raids or 0)
		l.pending, l.queue, l.scheduled, l.battle = nil, {}, {}, nil
		if o.card then
			-- (a card of the life's own that leads into a Gate: its first answer that goes)
			l.pending = o.card
			local go = nil
			for i, c in sim.eventsById[o.card].choices do
				go = go or (c.go and i)
			end
			sim:choose(l, go, nil)
			assert(l.battle, "no Gate behind " .. o.card)
		elseif o.story then
			l.battle = { v = 1, boss = "goblin_chief", hp = 10, maxHp = 10, phase = 1, turn = 1, fighters = {}, physical = true, story = o.story, title = o.title or o.story }
		else
			local _, mode = HW.modeOf(sim, l)
			local inc = HW.spawn(l, { cfg = HW.config(env.pack), mode = mode, year = l.year, district = sim:districtDef(l), districtId = l.district, minRank = o.rank })
			inc.n = (HW.state(l).serial or 0) + 1
			inc.rank, inc.readRank, inc.kind, inc.plus = o.rank, o.rank, o.kind or "gate", o.plus
			local id = "hw_raid_" .. LETTER[o.rank]
			if not sim.eventsById[id] then
				id = "hw_raid_" .. string.upper(LETTER[o.rank])
			end
			HW.queueCard(sim, l, id, inc, "raider")
			sim:advance(l, sim.newReport(), true)
			local go = nil
			for i, c in sim.eventsById[id].choices do
				go = if c.go then i else go
			end
			sim:choose(l, go, nil)
			assert(l.battle, "no raid")
			l.battle.plus = o.plus or l.battle.plus
			l.battle.allies = if o.allies then l.battle.allies else nil
		end
		assert(D.enter(player, session), "never got in")
		local inst = D.of(player)
		if o.kind == "red" then
			inst.kind = "red"
		end
		local hum = player.Character:FindFirstChildOfClass("Humanoid")
		hum.Health = hum.MaxHealth
		return inst
	end
	function G.struck(amount: number): number
		local m = rig.blow or { rank = 1, hum = { Health = 1, MaxHealth = 1 }, def = { dmg = amount }, model = nil }
		local w = rig.env.S.HunterLive.buffs
		local _ = w
		player.Character:FindFirstChildOfClass("Humanoid")
		-- (past every guard and grace: the blow as strikePlayer ends it)
		local h = player.Character:FindFirstChildOfClass("Humanoid")
		if amount >= h.Health and D.lethal(player, amount) then
			return 0
		end
		h:TakeDamage(amount)
		D.took(player, amount)
		return amount + (if m then 0 else 0)
	end
	local function put(room: any)
		local L = room.layout
		player.Character:PivotTo(CF.new(L.center.X, (L.floorY or L.center.Y) + 3, L.center.Z))
	end
	function G.play(inst: any, o: any?): any
		o = o or {}
		local hurt = S.HunterLive.hurt
		local told, spent = {}, 0
		while not inst.done and spent < 400 do
			spent += 1
			local room = inst.rooms[inst.at]
			if room.state ~= "cleared" then
				put(room)
			elseif inst.rooms[inst.at + 1] then
				put(inst.rooms[inst.at + 1])
			end
			env.tick(0.2)
			room = inst.rooms[inst.at]
			local powers = S.HunterLive.power.powers
			local offer = powers and powers.view(player)
			if offer and offer.open then
				powers.pick(player, 1)
			end
			if room.state == "active" and not room.holdUntil then
				if not told[inst.at] then
					told[inst.at] = true
					if o.hall then
						o.hall(room, inst.at)
					end
				end
				for _, m in table.clone(room.monsters) do
					if D.hpOf(m) > 0 and not inst.done then
						if inst.boss and m == inst.boss.m and not inst.boss.mid then
							if not told.boss then
								told.boss = true
								if o.secs then
									inst.boss.startedAt = env.clock() - o.secs -- (the game's own clock: the machine's has nothing to do with it)
								end
								if o.boss then
									o.boss(m)
								end
							end
						end
						m.inertUntil, m.guard, m.armor = nil, nil, nil
						if rig.onKill then
							rig.onKill(m)
						end
						hurt(m, 1e13, life(), nil, nil, nil, o.edge or 0, nil)
						if m.hum.Health > 0 then
							m.hum.Health = 1
							hurt(m, 1e13, life(), nil, nil, nil, 0, nil)
						end
					end
				end
			end
		end
		tick(0.6)
		return inst
	end
	function G.out()
		local inst = D.of(player)
		if inst then
			pcall(D.abandon, inst)
		end
		tick(1)
		local l = life()
		l.battle, l.pending, l.queue = nil, nil, {}
		if not player.Character or not player.Character:GetAttribute("HunterLive") then
			S.handlers.hwWalk(player, session, { on = true })
			tick(1)
		end
	end
	return G
end
return Rig
