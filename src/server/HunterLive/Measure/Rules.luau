--[[
	THE MEASURE'S RULES, ON TOP OF A RISEN BOSS (server/HunterLive/Measure; act 4, The Climb: a floor's `rule`).
	The Weigher and the Auditor fight as they always do; up here one more thing is true:

		swapped   now and then one half of the floor is turned over (marked first, edged in gold): what hits you
		          there comes off ITS bar and not off yours, and your own blows from there do little
		last      of a weapon string only the last blow counts, and it counts for all of them. Moves are as ever

		local R = Rules.install(X, Kit)      R.boss(inst, room, boss)   R.step(inst, room, boss, now)   R.free(boss)
]]
local Rules = {}
local V3 = Vector3.new

Rules.TUNE = {
	swapped = { first = 9, every = 17, mark = 1.6, lasts = 9, back = 0.016, dull = 0.25 },
	last = { early = 0.15, ender = 3.2 },
}

function Rules.install(X: any, Kit: any): any
	local R: any = {}
	local T = Rules.TUNE
	local K = Kit.new(X, "RuleDoes", { share = {}, most = {} })
	local GOLD, CHALK = Color3.fromRGB(255, 206, 110), Color3.fromRGB(255, 250, 238)

	local function whose(life: any): (any, any)
		for player, w in X.L.walking do
			local s = X.H.sessions[player]
			if s and X.L.lifeOf(s) == life then
				return player, w
			end
		end
		return nil, nil
	end
	local function rootOf(player: any): Vector3?
		local r = player and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		return r and r.Position
	end
	-- (which side of its line: the Weigher's own two halves)
	local function inTurned(q: any, at: Vector3?): boolean
		return q.side ~= nil and at ~= nil and (at - q.at):Dot(q.right) * q.side > 0
	end
	R.inTurned = inTurned

	function R.boss(inst: any, room: any, boss: any)
		local rule = inst.storyDef and inst.storyDef.rule
		if not rule then
			return
		end
		local m = boss.m
		local g = boss.weigh
		local layout = room.layout
		local q: any = { rule = rule, m = m, at = if g then g.at else V3(layout.center.X, layout.floorY, layout.center.Z), right = if g then g.right else V3(1, 0, 0), told = {}, n = 0, walking = X.L.walking }
		boss.measureRule = q
		local under = m.guard or X.H.guardHit
		if rule == "last" then
			m.guard = function(x: any, amount: number, crit: boolean?, life: any): (number, boolean?)
				if life and x.byBlow then
					local _, w = whose(life)
					if w and w.blowEnd then
						amount *= T.last.ender
						q.ends = (q.ends or 0) + 1
					else
						amount *= T.last.early
						q.early = (q.early or 0) + 1
					end
				end
				return under(x, amount, crit, life)
			end
		elseif rule == "swapped" then
			m.guard = function(x: any, amount: number, crit: boolean?, life: any): (number, boolean?)
				if life and q.side and inTurned(q, rootOf((whose(life)))) then
					amount *= T.swapped.dull
				end
				return under(x, amount, crit, life)
			end
			-- (what it strikes somebody in there with: server/HunterLive strikePlayer asks)
			m.struckInTurned = function(victim: Player, amount: number): number
				if not inTurned(q, rootOf(victim)) or X.hpOf(m) <= 0 then
					return amount
				end
				local got = under(m, boss.maxHp * T.swapped.back, false, nil)
				if got > 0 then
					q.back = (q.back or 0) + got
					m.hum.Health = math.max(1, m.hum.Health - got)
				end
				K.once(inst, q, "back", "That came off ITS bar! Let it hit you in there!", "good")
				return 0
			end
		end
	end
	-- its edge, laid in short gold marks, and a sign turned over in the middle of it
	local function draw(inst: any, room: any, q: any, side: number, strong: boolean)
		K.sweep(q)
		local s = room.layout.size
		local deep, wide = s.Y - 10, s.X / 2 - 5
		local face = V3(-q.right.Z, 0, q.right.X)
		local mid = V3(room.layout.center.X, room.layout.floorY + 0.17, room.layout.center.Z)
		local along = (mid - q.at):Dot(face)
		local from = V3(q.at.X, mid.Y, q.at.Z) + face * along
		local clear = if strong then 0.15 else 0.6
		local function dash(at: Vector3, dir: Vector3, long: number)
			K.part(inst, q, "TurnedEdge", V3(0.5, 0.12, long), CFrame.lookAt(at, at + dir), if strong then GOLD else CHALK, { Material = Enum.Material.Neon, Transparency = clear })
		end
		local n = math.floor(deep / 9)
		for i = 0, n do
			local z = -deep / 2 + i * deep / n
			dash(from + q.right * (side * 2) + face * z, face, 5)
			dash(from + q.right * (side * wide) + face * z, face, 5)
		end
		for i = 1, 5 do
			local x = side * (2 + i * (wide - 2) / 6)
			dash(from + q.right * x + face * (deep / 2), q.right, 6)
			dash(from + q.right * x - face * (deep / 2), q.right, 6)
		end
		-- (two arrows, one each way: it goes the other way round in here)
		for k = -1, 1, 2 do
			local c = from + q.right * (side * wide / 2 + k * 4)
			dash(c, face, 15)
			for w = -1, 1, 2 do
				local d = (face * k + q.right * w * 0.8).Unit
				dash(c + face * (k * 7.5) - d * 2.6, d, 6)
			end
		end
	end
	function R.step(inst: any, room: any, boss: any, now: number)
		local q = boss.measureRule
		if not q or room.holdUntil then
			return
		end
		if q.rule == "last" then
			K.once(inst, q, "start", "It only reads the LAST line up here. Of every weapon string, only the last blow counts: finish them!", nil)
			return
		end
		local W = T.swapped
		q.nextAt = q.nextAt or now + W.first
		if X.hpOf(q.m) <= 0 or (boss.phase or 1) >= 3 then
			q.side = nil
			K.sweep(q)
			return
		end
		if q.side and now >= q.offAt then
			q.side = nil
			K.sweep(q)
		end
		if not q.side and now >= q.nextAt then
			q.nextAt = now + W.every
			q.n += 1
			local side = if q.n % 2 == 1 then 1 else -1
			draw(inst, room, q, side, false)
			K.once(inst, q, "start", "One half of the floor is turning over. In there, what hits you comes off ITS bar, and your own blows do little!", nil)
			task.delay(W.mark, function()
				if not inst.done and X.hpOf(q.m) > 0 and (boss.phase or 1) < 3 then
					q.side, q.offAt = side, os.clock() + W.lasts
					draw(inst, room, q, side, true)
				end
			end)
		end
	end
	function R.free(boss: any)
		local q = boss.measureRule
		if q then
			q.side = nil
			q.m.struckInTurned = nil
			K.sweep(q)
		end
	end
	return R
end

return Rules
