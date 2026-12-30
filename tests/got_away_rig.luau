--[[
	A HUNTER WHO FIGHTS BACK, for the checks of the one that got away (tests/got_away_check, tools/got_away_table). On
	tests/scaling_rig: a real Hunter of any class and rank, in a real Gate, in front of it.

		local R = require("./got_away_rig").new({ players = 2 })
		local inst, life = R.goIn(rank, difficulty, class, { gates = 1 })     in through a Gate, that many won before
		local out = R.meet(inst, stage, how)     it comes, and is fought to the end of it
	how = { hand = 0..1 (how often they get out of a mark in time), still = true (they only stand there), top = true (their Health
	is filled again: how long is the question), guard = true (they would rather guard), far = true (from a distance), most = seconds }
	out = { why, secs, taken (Health lost, in whole bars), hits, falls, moves = { id = n }, blows, least (seconds a mark gives) }
]]
local Rig = require("./scaling_rig")
local R = {}
local LETTER = Rig.LETTER

function R.new(opts: any?): any
	opts = opts or {}
	local rig = Rig.new({ cframe = true, players = opts.players or 1 })
	local env = rig.env
	local L, S, sim = env.Loader, env.S, env.sim
	local V3, CF = env.roblox.Vector3, env.roblox.CFrame
	local HW = L.require(env.shared.Engine.HunterWorld)
	local Feel = L.require(env.shared.Hunter.WeaponFeel)
	local Journey = L.require(env.shared.Games.BitLeveling.Journey)
	local D = S.HunterLive.dungeons
	local Npcs = rig.Npcs
	local G = D.gotAway
	local GA = G.GA
	local self: any = { rig = rig, env = env, S = S, sim = sim, HW = HW, D = D, G = G, GA = GA, L = L, V3 = V3, CF = CF }
	local dice = 1
	local function roll(): number
		dice = (dice * 16807) % 2147483647
		return dice / 2147483647
	end
	self.seed = function(n: number)
		dice = n
	end
	D.forceGoal = "clear"
	local player, session = env.players[1], env.sessions[1]
	session.openingFinished = true
	env.METHODS.MoveTo = function(real: any, to: any)
		if typeof(to) == "Vector3" then
			real:SetAttribute("Goal", to)
		end
	end
	local function flat(v: any): any
		return V3.new(v.X, 0, v.Z)
	end
	local function march(dt: number)
		for _, m in Npcs.monsters do
			pcall(function()
				local goal, root = m.hum:GetAttribute("Goal"), m.model.PrimaryPart
				if goal and root and m.hum.Health > 0 then
					local at = root.CFrame.Position
					local d = flat(goal - at)
					if d.Magnitude > 0.6 then
						root.CFrame = root.CFrame + d.Unit * math.min(d.Magnitude, m.hum.WalkSpeed * dt)
					end
				end
			end)
		end
	end
	function self.goIn(rank: number, difficulty: string, class: string?, o: any?): (any, any)
		o = o or {}
		local life = rig.dress({ class = class or "fighter", rank = rank, kind = o.kind or "typical" })
		life.year, life.flags.awakened, life.difficulty = 8, true, difficulty
		HW.state(life).mode = if env.pack.difficulties[difficulty].world == "crisis" then "crisis" else "normal"
		local counts = HW.state(life).counts or {}
		HW.state(life).counts = counts
		counts.raids = 5
		Journey.state(life).c.w = { o.gates or 1, 0, 0, 0, 0, 0 }
		life.ga = o.ga
		if o.id then
			life.ga = life.ga or { id = o.id, met = 0, next = 0 }
			life.ga.id = o.id
		end
		local _, mode = HW.modeOf(sim, life)
		local inc = HW.spawn(life, { cfg = HW.config(env.pack), mode = mode, year = life.year, district = sim:districtDef(life), districtId = life.district, minRank = rank })
		inc.n = (HW.state(life).serial or 0) + 1
		inc.rank, inc.readRank, inc.kind = rank, rank, "gate"
		life.pending, life.queue, life.scheduled = nil, {}, {}
		local id = "hw_raid_" .. (if sim.eventsById["hw_raid_" .. string.lower(LETTER[rank])] then string.lower(LETTER[rank]) else LETTER[rank])
		HW.queueCard(sim, life, id, inc, "raider")
		sim:advance(life, sim.newReport(), true)
		local go = nil
		for i, c in sim.eventsById[id].choices do
			go = if c.go then i else go
		end
		sim:choose(life, go, nil)
		assert(life.battle and D.enter(player, session), "in through the Gate")
		local inst = D.of(player)
		for i = 2, o.with or 1 do
			-- (friends, in the same Gate)
			inst.players[env.players[i]] = "in"
		end
		return inst, life
	end
	-- straight to its last room, the boss down: what a Gate looks like when the E meeting comes
	function self.toEnd(inst: any)
		for i, r in inst.rooms do
			if i < #inst.rooms then
				r.state = "cleared"
			end
		end
		inst.at = #inst.rooms
		local room = inst.rooms[inst.at]
		local ch = player.Character
		ch:FindFirstChild("HumanoidRootPart").CFrame = CF.new(room.layout.center + V3.new(0, 3, 12))
		for _ = 1, 400 do
			if room.state == "active" then
				break
			end
			env.tick(0.1)
		end
		for _ = 1, 200 do
			if inst.boss then
				break
			end
			env.tick(0.1)
		end
		for _ = 1, 120 do
			env.tick(0.1)
			if not room.holdUntil then
				break
			end
		end
		for _, m in table.clone(room.monsters) do
			m.hum.Health = 0
		end
		return room
	end
	local RUN = 21 -- (studs a second, a Hunter on the run)
	function self.meet(inst: any, how: any?): any
		how = how or {}
		local out: any = { secs = 0, taken = 0, hits = 0, falls = 0, moves = {}, blows = 0, least = math.huge, marks = 0, most = 0, dealt = 0 }
		local ch = player.Character
		local hum = ch:FindFirstChildOfClass("Humanoid")
		local root = ch:FindFirstChild("HumanoidRootPart")
		local send = env.serverLog.onServer
		local ga = nil
		local began = env.now()
		local hp0: number? = nil
		local met: any = {}
		local swingAt, castAt, pick, beat, guarding = 0, 0, 1, 0, false
		local seen: any = {}
		local class = ch:GetAttribute("Class")
		local ranged = class == "ranger" or class == "mage" or how.far == true
		local dt = 0.1
		while env.now() - began < (how.most or 400) do
			ga = inst.ga or ga
			if ga and not inst.ga then
				break
			end
			if inst.done then
				break
			end
			local now = env.now()
			local on = ga and ga.step == "on"
			if on and not hp0 then
				out.from, hp0 = now, hum.Health
				out.maxHp = ga.m.hum.MaxHealth
				out.blow = ga.m.def.dmg
				out.bar = hum.MaxHealth
			end
			if on then
				out.secs += dt
				local at = root.CFrame.Position
				-- marks: seen a moment after they are drawn
				local flee, urgent, cone = nil, math.huge, false
				for id, t in inst.teles or {} do
					local q = seen[id]
					if not q then
						q = { at = now, sees = roll() < (how.hand or 0.8) }
						seen[id] = q
						out.marks += 1
					end
					if q.sees and now - q.at >= 0.4 and not how.still then
						if G.insideTele(t.shape, t.at, t.opts, at) then
							flee, urgent, cone = t, q.at, t.shape == "cone"
						end
					end
				end
				local want = nil
				if flee then
					if cone and how.guard ~= false and (how.guard or roll() < 0.9 or guarding) then
						if not guarding then
							guarding = true
							send(player, "block", { on = true, aim = { ga.m.model.PrimaryPart.Position.X, at.Y, ga.m.model.PrimaryPart.Position.Z } })
						end
					else
						want = at + (D.dangerAt(inst.id, at) or V3.new(1, 0, 0)) * 12
						if guarding then
							guarding = false
							send(player, "block", { on = false })
						end
					end
				elseif guarding then
					guarding = false
					send(player, "block", { on = false })
				end
				local mr = ga.m.model.PrimaryPart
				if mr and not flee and not how.still then
					local d = flat(mr.CFrame.Position - at)
					local reach = (if ranged then 24 else 6) + (ga.m.bulk or 1) * 1.4
					root.CFrame = CF.new(at) * CF.Angles(0, math.atan2(-d.X, -d.Z), 0)
					if d.Magnitude > reach then
						want = mr.CFrame.Position
					elseif now >= swingAt then
						local aim = { mr.CFrame.Position.X, mr.CFrame.Position.Y, mr.CFrame.Position.Z }
						if now >= castAt then
							send(player, "skill", { slot = ({ "Q", "E", "R", "G" })[pick], aim = aim })
							pick = pick % 4 + 1
							castAt = now + 1.8
						end
						local family, haste = ch:GetAttribute("WeaponFamily"), ch:GetAttribute("AttackHaste") or 1
						beat = beat % 4 + 1
						send(player, if beat == 4 then "heavy" else "attack", { aim = aim })
						out.blows += 1
						swingAt = now + (if beat == 4 then Feel.heavy(family, ch:GetAttribute("WeaponBase"), haste) else Feel.blow(family, ch:GetAttribute("Combo") or 1, haste)).wait + 0.12
					end
				end
				if want then
					local d = flat(want - at)
					if d.Magnitude > 0.3 then
						local step = d.Unit * math.min(d.Magnitude, RUN * dt)
						local c, s = ga.room.layout.center, ga.room.layout.size
						local p = at + step
						root.CFrame = CF.new(math.clamp(p.X, c.X - s.X / 2 + 2, c.X + s.X / 2 - 2), at.Y, math.clamp(p.Z, c.Z - s.Y / 2 + 2, c.Z + s.Y / 2 - 2))
					end
				end
			end
			local before = hum.Health
			march(dt)
			env.tick(dt)
			if on then
				local lost = before - hum.Health
				if lost > 0.5 then
					out.hits += 1
					out.taken += lost / hum.MaxHealth
					out.most = math.max(out.most, lost / hum.MaxHealth)
				end
				if inst.players[player] == "down" then
					out.falls += 1
					break
				end
				if how.top then
					hum.Health = hum.MaxHealth
				end
				local move = ga.moving
				if move and met[#met] ~= move then
					table.insert(met, move)
					out.moves[move] = (out.moves[move] or 0) + 1
				end
				out.hp = D.hpOf(ga.m) / ga.m.hum.MaxHealth
			end
		end
		out.why, out.ga, out.order = ga and ga.why, ga, met
		out.how = ga and ga.keep.how
		out.left = hum.Health / hum.MaxHealth
		return out
	end
	self.player, self.session = player, session
	return self
end

return R
