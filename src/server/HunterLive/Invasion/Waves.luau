--[[
	THE GATES IN THE SKY AND WHAT DROPS OUT OF THEM (the Monarch Invasion, server).

	Four to seven Gates hang in a ring over the place. Three waves come out of them, each stronger
	(Hunter/Invasion/Config.waves): big bosses with a pack round each. Only so many are out at once
	(Config.alive); the rest wait up in their Gate and drop as others fall, so the street never chokes and
	a laptop keeps up. The number on the screen counts all of them, the ones still up there too.

		W.plan(ev)              where the Gates open (the warning shows them)
		W.open(ev, now)         the first wave
		W.step(ev, now) -> bool true once the last one of the last wave has fallen
		W.close(ev)             whatever is left goes, at once
	ev.gates = { { pos, foot } }, ev.left, ev.of, ev.wave

	How one drops: it is stood up where it will land, lifted to its Gate, and falls in Config.fall seconds.
	Every screen draws the streak, the shadow under it and the dust ({ monarch = { drop = {...} } }).
]]
local TweenService = game:GetService("TweenService")

local Waves = {}

function Waves.install(I: any): any
	local L, E, Kit, Config, rng = I.L, I.E, I.Kit, I.cfg, I.rng
	local Npcs, Map = L.Npcs, L.Map
	local Monsters = Npcs.Monsters
	local W: any = {}

	function W.plan(ev: any)
		if ev.gates then
			return
		end
		local crowd = math.max(1, #E.around())
		local n = math.clamp(4 + math.floor(crowd / 4), 4, 7)
		ev.gates = {}
		local turn = rng:NextNumber(0, math.pi * 2)
		for i = 1, n do
			local a = turn + i / n * math.pi * 2
			local out = Config.gateRing * (if i % 2 == 0 then 1 else 0.78)
			local at = Vector3.new(ev.home.X + math.cos(a) * out, ev.floorY + Config.gateHeight + (i % 3) * 9, ev.home.Z + math.sin(a) * out)
			-- (what lands under it lands on open ground)
			local okS, foot = pcall(Map.standSpot, ev.home, out, a, 7)
			table.insert(ev.gates, { pos = at, foot = if okS and typeof(foot) == "Vector3" then foot else Vector3.new(at.X, ev.floorY, at.Z) })
		end
	end

	-- a monster brought to the rank its wave has (by what an ordinary one of each rank has)
	local function toRank(m: any, rank: number)
		local own = math.clamp(m.rank or 1, 1, 6)
		local want = math.clamp(rank, 1, 6)
		if want ~= own then
			local hp = m.hum.MaxHealth * Monsters.RANK_HP[want] / Monsters.RANK_HP[own]
			m.hum.MaxHealth, m.hum.Health = hp, hp
			m.def.dmg = (m.def.dmg or Monsters.RANK_DMG[own]) * Monsters.RANK_DMG[want] / Monsters.RANK_DMG[own]
			m.rank = want
		end
		if L.tuneMob then
			pcall(L.tuneMob, m, want)
		end
		m.model:SetAttribute("Rank", want)
	end

	-- what one wave is made of, for the Hunters who are there now
	local function fill(ev: any, i: number)
		local row = Config.waves[i]
		local rank = Config.waveRank(ev.crowd or ev.rank, i)
		-- how many Hunters it is for: each counts for what they are worth beside the crowd's own rank (Config.level)
		local n = 0
		for _, p in E.near(ev.home, Config.reach) do
			n += I.worth(ev, math.max(1, E.rankOfPlayer(p)))
		end
		n = math.max(1, n)
		local family = ev.lord.waves[i] or ev.lord.waves[1]
		local kinds = Kit.kindsOf(Monsters, family, rank)
		local leader = Kit.leader(Monsters, family, rank) or kinds[1]
		local bosses = Config.count(row.bosses, n, Config.most.bosses)
		local pack = Config.count(row.pack, n, Config.most.pack)
		ev.queue = {}
		-- (each boss with its share of the pack right behind it, out of the same Gate)
		local gate = rng:NextInteger(1, #ev.gates)
		for b = 1, bosses do
			local g = (gate + (b - 1) * math.max(1, math.floor(#ev.gates / bosses)) - 1) % #ev.gates + 1
			table.insert(ev.queue, { kind = leader, rank = rank, boss = true, gate = g, tough = Config.tough(row.toughness, n) / bosses ^ 0.7, scale = row.scale })
			for k = 1, math.floor(pack / bosses) + (if b <= pack % bosses then 1 else 0) do
				table.insert(ev.queue, { kind = kinds[rng:NextInteger(1, #kinds)], rank = rank, gate = (g + k % 2 - 1) % #ev.gates + 1, body = Config.tough(row.body, n) })
			end
		end
		ev.wave, ev.waveRank = i, rank
		ev.of, ev.left, ev.out = #ev.queue, #ev.queue, {}
		ev.nextDrop = 0
		ev.waveAt = os.clock()
	end

	-- one of them comes down
	local function drop(ev: any, item: any, now: number)
		local g = ev.gates[item.gate]
		local spot = g.foot + Vector3.new(rng:NextNumber(-13, 13), 0, rng:NextNumber(-13, 13))
		if Map.openAt and not Map.openAt(spot, 5) then
			spot = g.foot
		end
		local m: any = nil
		if item.boss then
			local d = Monsters.DEFS[item.kind]
			m = Kit.boss(L, E, ev, item.kind, spot, { hp = item.tough, dmg = 1.25, scale = item.scale, name = d and d.name or "A giant", rank = item.rank, incident = ev.incident })
		else
			local ok, one = pcall(Npcs.spawnMonster, item.rank, spot, ev.incident, item.kind, true)
			if ok and one then
				m = one
				E.trackMonster(ev, m)
			end
		end
		if not m then
			return nil
		end
		toRank(m, item.rank)
		if item.body then
			m.hum.MaxHealth *= item.body
			m.hum.Health = m.hum.MaxHealth
		end
		I.level(ev, m)
		m.home = ev.home
		m.invader = true
		m.waveBoss = item.boss
		m.model:SetAttribute("Invader", true)
		-- up to its Gate, and down
		local root = m.model.PrimaryPart
		local to = root and root.CFrame
		if root then
			local from = CFrame.new(g.pos.X, g.pos.Y, g.pos.Z) * to.Rotation
			root.Anchored = true
			m.busyUntil = now + Config.fall + 0.5
			m.fallsUntil = now + Config.fall
			pcall(function()
				m.model:PivotTo(from)
				TweenService:Create(root, TweenInfo.new(Config.fall, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = to }):Play()
			end)
			task.delay(Config.fall + 0.05, function()
				if not E.gone(m.model) and root.Parent then
					pcall(function()
						m.model:PivotTo(to)
						root.Anchored = false
						root:SetNetworkOwner(nil)
					end)
				end
			end)
		end
		I.tell({ drop = { at = Kit.v3t(spot), from = Kit.v3t(g.pos), lands = I.serverNow() + Config.fall, big = item.boss or nil } }, I.near(ev))
		return m
	end

	function W.open(ev: any, now: number)
		W.plan(ev)
		fill(ev, 1)
		ev.nextDrop = now + 1.2
	end

	local function alive(ev: any): number
		local n = 0
		for i = #ev.out, 1, -1 do
			local m = ev.out[i]
			if E.gone(m.model) or m.hum.Health <= 0 then
				table.remove(ev.out, i)
			else
				n += 1
			end
		end
		return n
	end

	-- the last few: they come to you, and one that strayed (or fell out of the world) is put back
	local function gather(ev: any, now: number)
		local folk = E.near(ev.home, Config.reach)
		if #folk == 0 then
			return
		end
		for _, m in ev.out do
			local root = m.model.PrimaryPart
			if root and now > (m.fallsUntil or 0) + 1 then
				local at = root.Position
				local lost = at.Y < ev.floorY - 30 or Kit.flat(at, ev.home) > Config.radius + 90
				local near, far = nil, math.huge
				for _, p in folk do
					local r = E.rootOf(p)
					local d = if r then Kit.flat(r.Position, at) else math.huge
					if d < far then
						near, far = p, d
					end
				end
				if lost then
					pcall(function()
						m.model:PivotTo(CFrame.new(Map.standSpot(ev.home, 30, rng:NextNumber(0, 6), 5) + Vector3.new(0, 4 * (m.def.size or 1), 0)))
					end)
				elseif near and Npcs.provoked and #ev.out <= 3 and #ev.queue == 0 and now - ev.waveAt > Config.straggler then
					Npcs.provoked[m] = { player = near, untilT = now + 4 }
				end
			end
		end
	end

	function W.step(ev: any, now: number): boolean
		if not ev.queue then
			return false
		end
		local out = alive(ev)
		-- (nobody is there: the Gates wait for somebody to come)
		local folk = if #ev.queue > 0 and now >= ev.nextDrop then #E.near(ev.home, Config.reach) else 0
		if folk > 0 and out < Config.alive then
			-- (a crowd gets a handful at once, or it has struck each down before the next is there)
			local boss = false
			for _ = 1, 1 + math.floor(folk / Config.handful) do
				if #ev.queue == 0 or out >= Config.alive then
					break
				end
				local item = table.remove(ev.queue, 1)
				boss = boss or item.boss
				local m = drop(ev, item, now)
				if m then
					table.insert(ev.out, m)
					out += 1
				end
			end
			ev.nextDrop = now + (if boss then 0.9 else 0.3)
			ev.waveAt = now
		end
		ev.left = #ev.queue + out
		gather(ev, now)
		if ev.left > 0 then
			return false
		end
		if ev.wave >= #Config.waves then
			return true
		end
		if not ev.breatheUntil then
			ev.breatheUntil = now + Config.between
		elseif now >= ev.breatheUntil then
			ev.breatheUntil = nil
			fill(ev, ev.wave + 1)
			ev.nextDrop = now + 0.6
			ev.sentLeft = nil
			I.tell({ left = ev.left, of = ev.of, wave = ev.wave })
		end
		return false
	end

	function W.close(ev: any)
		ev.queue = nil
		for _, m in ev.out or {} do
			if not E.gone(m.model) and m.hum.Health > 0 then
				local at = m.model.PrimaryPart and m.model.PrimaryPart.Position
				if at then
					L.fx("kill", { at = { at.X, at.Y, at.Z }, rank = m.rank, kind = m.kind })
				end
			end
			m.summoned = true -- (one that is taken back leaves nothing)
			Npcs.removeMonster(m)
			if Npcs.provoked then
				Npcs.provoked[m] = nil
			end
			local i = table.find(ev.monsters or {}, m)
			if i then
				table.remove(ev.monsters, i)
			end
		end
		ev.out = {}
		ev.left = 0
	end
	return W
end

return Waves
