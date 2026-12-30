--!nocheck
--[[
	A HUNTER OF ANY SUBCLASS ON THE LIVE SERVER, AND BODIES THAT WALK (tests/necro_check, tools/bench/subclasses):
		local R = require("./sub_rig").new()
		R.be(sub, up?, rank?, kind?)     dressed, charted to that subclass's star first, on their feet at R.HOME
		R.tick(seconds)                  the server goes on; who was told to walk walks (Humanoid:MoveTo)
		R.foe(at, o?) -> m               a monster at an offset from HOME (o: kind, rank, hp, dmg, boss, elite, mid)
		R.press(slot, id, at?)           one move, its MP there, aimed at a place
		R.kill(m)                        that one falls by the Hunter's hand
]]
local Rig = require("./scaling_rig")
local SubRig = {}
function SubRig.new(o)
	local rig = Rig.new({ cframe = true })
	local env = rig.env
	local V3, CF = env.roblox.Vector3, env.roblox.CFrame
	local R = { rig = rig, env = env, V3 = V3, CF = CF, HOME = V3.new(3000, 4, 3000) }
	local Npcs = env.Loader.require(env.server.HunterLive.Npcs)
	local Subs = env.Loader.require(env.shared.Hunter.Subclasses)
	local A = env.Loader.require(env.shared.Hunter.Abilities)
	local player, session = rig.player, rig.session
	local PW = env.S.HunterLive.power
	R.Npcs, R.Subs, R.A, R.PW, R.player, R.session = Npcs, Subs, A, PW, player, session
	R.S = env.S
	env.METHODS.MoveTo = function(real, to)
		if typeof(to) == "Vector3" then
			real:SetAttribute("Goal", to)
		end
	end
	R.shoves = {} -- (each body's place before and after a step: a check that nobody is ever pushed)
	local function march(dt)
		local lists = { Npcs.monsters, Npcs.responders }
		if PW.risen then
			local st = PW.risen.of(player)
			if st then
				table.insert(lists, st.list)
			end
		end
		for _, list in lists do
			for _, m in list do
				pcall(function()
					local goal, root = m.hum:GetAttribute("Goal"), m.model.PrimaryPart
					if goal and root and m.model.Parent and m.hum.Health > 0 then
						local at = root.CFrame.Position
						local d = V3.new(goal.X - at.X, 0, goal.Z - at.Z)
						if d.Magnitude > 1 then
							root.CFrame = root.CFrame + d.Unit * math.min(d.Magnitude, m.hum.WalkSpeed * dt)
						end
					end
				end)
			end
		end
	end
	function R.tick(n)
		for _ = 1, math.max(1, math.floor(n * 10 + 0.5)) do
			march(0.1)
			env.tick(0.1)
		end
	end
	local function chart(sub, class)
		rig.onDress = function(_life, st)
			local P = rig.P
			local goal, was = Subs.byId[sub].node, st.alloc[class] or {}
			st.alloc[class] = {}
			local from, queue = {}, {}
			for _, id in P.trees[class].nodes do
				if P.nodes[id].root then
					from[id] = true
					table.insert(queue, id)
				end
			end
			while #queue > 0 and not from[goal] do
				local at = table.remove(queue, 1)
				for _, id in P.nodes[at].links do
					if not from[id] and (id == goal or not Subs.byNode[id]) and P.nodes[id].tree == class then
						from[id] = at
						table.insert(queue, id)
					end
				end
			end
			local way, at = {}, goal
			while type(at) == "string" do
				table.insert(way, 1, at)
				at = from[at]
			end
			for _, id in way do
				P.allocate(st, class, id)
			end
			for _ = 1, 4 do
				for _, id in was do
					if P.canAllocate(st, class, id) then
						P.allocate(st, class, id)
					end
				end
			end
		end
	end
	function R.be(sub, up, rank, kind)
		local class = Subs.byId[sub].class
		R.clear()
		chart(sub, class)
		rig.dress({ class = class, rank = rank or 6, kind = kind or "typical", up = up or 0, sub = sub })
		local ch = player.Character
		ch:PivotTo(CF.new(R.HOME))
		R.hum, R.root = ch:FindFirstChildOfClass("Humanoid"), ch:FindFirstChild("HumanoidRootPart")
		R.hum.Health = R.hum.MaxHealth
		ch:SetAttribute("AtHome", nil)
		player:SetAttribute("PlaceInside", nil)
		if PW.reigns then
			PW.reigns.clear(player)
		end
		if PW.risen then
			PW.risen.clear(player)
		end
		R.tick(3)
		return R
	end
	function R.clear()
		for i = #Npcs.monsters, 1, -1 do
			Npcs.removeMonster(Npcs.monsters[i])
		end
	end
	function R.foe(at, p)
		p = p or {}
		local rank = p.rank or 6
		local m = Npcs.spawnMonster(rank, R.HOME + at - V3.new(0, 3, 0), 1, p.kind or "orc", true)
		m.def = table.clone(m.def)
		m.def.dmg = p.dmg or 0
		m.hum.MaxHealth, m.hum.Health = p.hp or 1e13, p.hp or 1e13
		m.exposedUntil, m.boss, m.elite, m.mid = 0, p.boss, p.elite, p.mid
		if m.model.PrimaryPart then
			m.model.PrimaryPart.CFrame = CF.new(R.HOME + at)
		end
		return m
	end
	function R.press(slot, id, at)
		if id then
			local bar = session.profile.Data.hlBar
			bar = if type(bar) == "table" then bar else {}
			bar[slot] = id
			session.profile.Data.hlBar = bar
			local life = rig.life
			if life.crownBars then
				life.crownBars = nil
			end
		end
		local mp = PW.playHelpers.mana(player)
		mp.cur = mp.max
		PW.playHelpers.cools[player] = nil
		local p = at or (R.root.Position + V3.new(0, 0, -7))
		env.serverLog.onServer(player, "skill", { slot = slot, aim = { p.X, p.Y, p.Z } })
	end
	function R.kill(m)
		local life = rig.life
		PW.playHelpers.hurt(m, m.hum.Health * 4 + 10, life, nil, nil, nil, nil, nil, nil, true)
		if m.hum.Health > 0 then
			m.hum.Health = 0
		end
	end
	local _ = o
	return R
end
return SubRig
