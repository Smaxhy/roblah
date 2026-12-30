--[[
	THE LAST TWO MINUTES WITH OLD BELLOWS (server/HunterLive/IslandBellows), on a quiet day on Kettlehorn: the third
	part of his fight (the stones burn and crack), the climb out over the rim, the fourth part, the valves, his end.

		EVENTS=1 RIG_REAL=1 lune run tools/ingame/play bellows OUTDIR
		tools/ingame/sheet.sh OUTDIR 120,600,1200 OUT.jpg

	One S-rank alone; his Health is kept from running out (`LEAST`), so that both parts and the end are in the picture. The
	hands read the fight as a player does who has been here before: up on a high stone while he
	holds his breath, off the marks, to the valves, and else as near to him as the floor lets them.
]]
local V3 = require("@lune/roblox").Vector3
local process = require("@lune/process")
local fightOf: any = nil -- (IslandBellows' W)
local acts: any = nil -- (IslandActs: is a film on the screen?)
local marks: { any } = {}
local Rules: any, Blows: any = nil, nil
local clock: () -> number = os.clock

local function flat(a: any, b: any): number
	return math.sqrt((a.X - b.X) ^ 2 + (a.Z - b.Z) ^ 2)
end
-- is this place under one of his marks (more: that much wider)
local function under(q: any, pos: any, more: number): boolean
	local a = q.a
	local dx, dz = pos.X - q.from.X, pos.Z - q.from.Z
	local far = math.sqrt(dx * dx + dz * dz)
	local along, side = dx * q.dir.X + dz * q.dir.Z, dx * q.dir.Z - dz * q.dir.X
	if a.shape == "circle" then
		return flat(pos, q.at) < a.r + more
	elseif a.shape == "ring" then
		return far > a.inner - more and far < a.r + more
	elseif a.shape == "cone" then
		return far < a.len + more and math.deg(math.atan2(math.abs(side) - more, along)) < a.angle / 2
	elseif a.shape == "line" then
		for k = 1, a.lanes or 1 do
			local mid = (k - ((a.lanes or 1) + 1) / 2) * (a.gap or 0)
			if along > -more and along < a.len + more and math.abs(side - mid) < a.wide / 2 + more then
				return true
			end
		end
	end
	return false
end

local LEAST = 0.3
local goal: any, thought, said = nil, 0, 0
local function think(K: any): any
	local W = fightOf
	local r = K.body()
	if not (W and W.now and r) then
		return nil
	end
	local now = clock()
	if now < thought then
		return goal
	end
	thought = now + 0.12
	local at = r.CFrame.Position
	for i = #marks, 1, -1 do
		if marks[i].hits < now - 0.2 then
			table.remove(marks, i)
		end
	end
	local boss = W.m.model.PrimaryPart.CFrame.Position
	local high = W.now == "hold" or W.now == "out" and now < W.til - 0.4 or W.now == "in" and W.til - now < 1.5
	local job, near = nil, math.huge
	for _, q in if W.valves then W.valves.sites else {} do
		if q.have < W.T.valve.need and flat(q.at, at) < near then
			job, near = q.at, flat(q.at, at)
		end
	end
	local best, score = nil, math.huge
	for k in Rules.HEXES do
		local mid = W.where(k)
		if W.gone[k] or mid.Y - W.fight.hall.Y < -6 then
			continue
		end
		for i = 0, 6 do
			local a = i / 6 * math.pi * 2
			local p = if i == 0 then mid else mid + V3.new(math.cos(a) * 9.5, 0, math.sin(a) * 9.5)
			local cost = flat(p, at) * 0.5 + (if high and not (W.high[k] and not W.hot[k]) then 400 else 0) + (if W.hot[k] == "sinks" then 300 elseif W.hot[k] then 160 else 0)
			cost += if job then flat(p, job) * 3 else math.max(0, flat(p, boss) - 34) * 1.4
			for _, q in marks do
				if under(q, p, 2.5) then
					cost += 250
				end
			end
			if cost < score then
				best, score = p, cost
			end
		end
	end
	goal = best
	if process.env.TALK and now > said then
		said = now + 1
		local hot = {}
		for k, what in W.hot do
			table.insert(hot, k .. what)
		end
		local shut = {}
		for _, q in if W.valves then W.valves.sites else {} do
			table.insert(shut, string.format("%d %.1f", q.k, q.have))
		end
		print(string.format("        at %.1f %.1f %.1f, goal %s; valves %s", at.X + 4300, at.Y, at.Z - 7740, if best then string.format("%.1f %.1f %.1f", best.X + 4300, best.Y, best.Z - 7740) else "none", table.concat(shut, ", ")))
		print(string.format("        %s %.1f, part %d, on %s, to %s; hot %s; marks %d; boss at %d %d %d", W.now, W.til - now, W.part, tostring(Rules.hexAt(at.X + 4300, at.Z - 7740)), tostring(best and Rules.hexAt(best.X + 4300, best.Z - 7740)), table.concat(hot, " "), #marks, boss.X + 4300, boss.Y, boss.Z - 7740))
	end
	return goal
end

return {
	seconds = 112, seed = 23, warm = 1.5, long = 900,
	hunter = { first = "Odell", class = "fighter", preset = "perfectS", met = true, age = 27 },
	place = { setup = function(K: any)
		local h = K.h
		local R = K.HL.arcs.islands
		h.admin({ op = "kettle", to = "bellows" })
		local w: any = nil
		for _ = 1, 240 do
			h.wait(1)
			local v = R.day.visits.kettlehorn
			w = v and v.wild
			if w and w.state == "fight" and w.ops.acts.bellows.now then
				break
			end
		end
		assert(w and w.state == "fight", "he doesn't wake: " .. tostring(w and w.state))
		acts = w.ops.acts
		fightOf = acts.bellows
		Rules = h.require(h.sharedRoot.Games.BitLeveling.LavaRules)
		Blows = h.require(h.sharedRoot.Hunter.LavaAttacks).LIST
		clock = h.Loader.globals.os.clock
		-- (what he announces: the hands know it as the eye does)
		local cast = acts.kin.cast
		acts.kin.cast = function(m: any, id: string, tgt: any, q: any)
			local ok = cast(m, id, tgt, q)
			local a = Blows[id]
			if ok and a then
				local from = q and q.from or m.model.PrimaryPart.CFrame.Position
				local d = V3.new(tgt.pos.X - from.X, 0, tgt.pos.Z - from.Z)
				table.insert(marks, { a = a, at = q and q.at or tgt.pos, from = from, dir = if d.Magnitude > 0.1 then d.Unit else V3.new(0, 0, 1), hits = clock() + a.t })
			end
			return ok
		end
		-- the first half is over: straight to the third part
		local fight = fightOf.fight
		local hum = fightOf.m.hum
		for part = 2, 3 do
			hum.Health = hum.MaxHealth * (if part == 2 then 0.7 else 0.46)
			for _ = 1, 80 do
				h.wait(0.5)
				if fight.phase >= part and not acts.filming() then
					break
				end
			end
			local me = K.me.Character:FindFirstChildOfClass("Humanoid")
			me.Health = me.MaxHealth
			print("  part", fight.phase, string.format("%.2f", hum.Health / hum.MaxHealth))
		end
	end },
	-- (far out and a little from below: he is sixty studs high)
	camera = { zoom = 30, pitch = -9 },
	timeline = (function(): { any }
		local tl: { any } = { { t = -1.4, look = { at = "boss", pitch = -8, pace = 3 } }, { t = -1.3, move = { to = think, stop = 1.6 } }, { t = 0.4, lock = true } }
		local keys = { "Q", "E", "R", "Q", "T", "E", "G", "Q", "R", "E" }
		for i = 0, 26 do
			local t = 1 + i * 4
			-- (nobody strikes while a film is on: a key would skip it)
			for k = 0, 4 do
				table.insert(tl, { t = t + k * 0.38, call = function(K: any)
					if not acts.filming() then
						K.press(if k == 4 then "right" else "click")
					end
				end })
			end
			table.insert(tl, { t = t + 2.4, call = function(K: any)
				if not acts.filming() then
					K.press(keys[i % #keys + 1])
				end
			end })
		end
		return tl
	end)(),
	-- (up onto a stone that stands higher, and off a mark that is about to land)
	step = (function(): any
		local jumped, rolled = 0, 0
		return function(K: any, t: number)
			local r = K.body()
			local g = think(K)
			if not (r and g and fightOf) then
				return
			end
			if acts.filming() then
				return
			end
			local now, at = clock(), r.CFrame.Position
			if g.Y > at.Y - 1.5 and flat(g, at) < 26 and now > jumped then
				jumped = now + 0.9
				K.press("Space")
			end
			for _, q in marks do
				if q.hits - now < 0.5 and q.hits > now and under(q, at, 1) and now > rolled then
					rolled = now + 1.4
					K.press("LeftShift")
				end
			end
			local me = K.me.Character:FindFirstChildOfClass("Humanoid")
			if me and me.Health > 0 and me.Health < me.MaxHealth * LEAST then
				me.Health = me.MaxHealth * LEAST
			end
			-- (his Health, so that both parts and his end are in the picture)
			local hum = fightOf.m.hum
			local part = fightOf.part
			local least = if part == 3 then (if t < 34 then 0.27 else 0.2) else (if t < 98 then 0.05 else 0)
			local most = if part == 3 then (if t > 40 then 0.22 else 1) else (if t > 100 then 0.004 else 1)
			local now_ = hum.Health / hum.MaxHealth
			if now_ > 0 and now_ < least then
				hum.Health = hum.MaxHealth * least
			elseif now_ > most then
				hum.Health = hum.MaxHealth * most
			end
		end
	end)(),
	music = { bpm = 126, hit = 40, ["end"] = 100, parts = { { t = 0, level = 2 }, { t = 40, level = 3 }, { t = 100, level = 1 } } },
}
