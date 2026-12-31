--[[
	OLD BELLOWS AS ITS OWNER MEETS HIM: out of the mod menu ("Kettlehorn", "Straight to Old Bellows"), at any rank, from
	the first second to the last, nothing staged. What would feel wrong is counted, not guessed:

		PRESET=typicalB CLASS=fighter EVENTS=1 RIG_REAL=1 lune run tools/ingame/play bellows_own [OUTDIR]
		SECS=200: so long. TALK=1: every half second. KEEP=1: nobody dies (his whole fight is looked at)

	The hands are a player's who has never been here: they walk up to him, strike all the time, go where the words on the
	screen say 0.7 seconds after they are said, and roll off a mark they stand in.
]]
local V3 = require("@lune/roblox").Vector3
local process = require("@lune/process")
local env = process.env
local W: any, w: any, acts: any, Rules: any, Blows: any = nil, nil, nil, nil, nil
local clock: () -> number = os.clock
local origin: any = V3.new(0, 0, 0)
local marks: { any } = {}
local S = {
	swings = 0, casts = 0, dealt = 0, hits = 0, shown = 0, can = 0, all = 0, film = 0, dry = 0, dryAt = nil :: number?, dries = {} :: { any }, falls = 0,
	by = {} :: { [string]: any }, hurt = {} :: { [string]: any }, sank = 0, air = 0, words = {} :: { string }, health = 0, far = {} :: { number }, over = nil :: any,
}
local function flat(a: any, b: any): number
	return math.sqrt((a.X - b.X) ^ 2 + (a.Z - b.Z) ^ 2)
end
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
local MELEE = { fighter = true, tanker = true, assassin = true }
local class = env.CLASS or "fighter"
local goal: any, thought, sawAt, saw = nil, 0, 0, nil :: any
local function think(K: any): any
	local r = K.body()
	if not (W and W.now and W.m and r) then
		return nil
	end
	local now = clock()
	if now < thought then
		return goal
	end
	thought = now + 0.12
	for i = #marks, 1, -1 do
		if marks[i].hits < now - 0.2 then
			table.remove(marks, i)
		end
	end
	if saw ~= W.now then
		saw, sawAt = W.now, now
	end
	local at = r.CFrame.Position
	local boss = W.m.model.PrimaryPart.CFrame.Position
	local high = (W.now == "hold" and now - sawAt > 0.7) or (W.now == "out" and W.til - now > 0.4)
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
			local p = if i == 0 then mid else mid + V3.new(math.cos(a) * 10.5, 0, math.sin(a) * 10.5)
			local cost = flat(p, at) * 0.4 + (if high and not (W.high[k] and not W.hot[k]) then 400 else 0) + (if W.hot[k] == "sinks" then 300 elseif W.hot[k] then 160 else 0)
			local far = flat(p, boss) - 30
			if W.lean or W.leans then
				far = math.min(far, flat(p, (W.lean or W.leans).at) - 9)
			end
			cost += if job then flat(p, job) * 3 else math.max(0, far - (if MELEE[class] then 4 else 45)) * 1.4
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
	return goal
end
local function reach(K: any): number
	local r = K.body()
	local f = W.m
	local d = flat(r.CFrame.Position, f.model.PrimaryPart.CFrame.Position) - (f.bulk or 0) * 2
	return if W.lean then math.min(d, flat(r.CFrame.Position, W.lean.at) - W.T.lean.r) else d
end
local function sum()
	print("  ── WHAT IT WAS LIKE ──")
	print(string.format("  %.0f s of fight, %.0f of them film; swings %d, moves %d; blows that landed %d; damage %.1f%% of him", S.all, S.film, S.swings, S.casts, S.hits, 100 * S.dealt))
	for what, q in S.by do
		print(string.format("    %-6s %5.1f s; hit him in %3d%% of it; his Health -%.2f%%", what, q.t, 100 * q.hit / math.max(0.01, q.t), 100 * q.dealt))
	end
	table.sort(S.dries, function(a, b)
		return a[2] > b[2]
	end)
	local list = {}
	for i = 1, math.min(12, #S.dries) do
		table.insert(list, string.format("%.0f s at %.0f (%s)", S.dries[i][2], S.dries[i][1], S.dries[i][3]))
	end
	print("    the longest without a blow that counts: " .. table.concat(list, ", "))
	for what, q in S.hurt do
		print(string.format("    hurt by %-10s %d times, %.0f%% of a Health", what, q.n, 100 * q.sum))
	end
	print(string.format("    feet in the air over 0.8 s: %.1f s; under the lake: %.1f s; falls: %d", S.air, S.sank, S.falls))
	for _, l in S.words do
		print("    " .. l)
	end
end
return {
	seconds = tonumber(env.SECS) or 230, seed = tonumber(env.SEED) or 31, warm = 0.5, long = 900,
	hunter = { first = "Odell", class = class, preset = env.PRESET or "typicalB", age = 27, monarch = env.MONARCH, met = false },
	place = { setup = function(K: any)
		local h = K.h
		local R = K.HL.arcs.islands
		local err, words = h.admin({ op = "kettle", to = "bellows" })
		print("  the menu says:", err, words)
		local from = K.World.now()
		local ashoreAt = nil
		for _ = 1, 700 do
			h.wait(0.25)
			local v = R.day.visits.kettlehorn
			w = v and v.wild
			if v and v.ashore and v.ashore[K.me] and not ashoreAt then
				ashoreAt = K.World.now()
				print(string.format("  ashore %.1f s after the press", ashoreAt - from))
			end
			if w and w.state == "fight" and w.ops.acts.bellows.m then
				break
			end
		end
		assert(w and w.state == "fight", "he doesn't wake: " .. tostring(w and w.state))
		print(string.format("  he wakes %.1f s after the press; a film: %s", K.World.now() - from, tostring(w.ops.acts.filming())))
		acts = w.ops.acts
		W = acts.bellows
		Rules = h.require(h.sharedRoot.Games.BitLeveling.LavaRules)
		Blows = h.require(h.sharedRoot.Hunter.LavaAttacks).LIST
		clock = h.Loader.globals.os.clock
		origin = W.fight.hall
		local cast = acts.kin.cast
		acts.kin.cast = function(m: any, id: string, tgt: any, q: any)
			local ok = cast(m, id, tgt, q)
			local a = Blows[id]
			if ok and a then
				local at = q and q.from or m.model.PrimaryPart.CFrame.Position
				local d = V3.new(tgt.pos.X - at.X, 0, tgt.pos.Z - at.Z)
				table.insert(marks, { id = id, a = a, at = q and q.at or tgt.pos, from = at, dir = if d.Magnitude > 0.1 then d.Unit else V3.new(0, 0, 1), hits = clock() + a.t })
			end
			return ok
		end
		S.health = W.m.hum.Health / W.m.hum.MaxHealth
		local me = K.me.Character:FindFirstChildOfClass("Humanoid")
		print(string.format("  he has %.0f Health, the Hunter %.0f", W.m.hum.MaxHealth, me.MaxHealth))
	end },
	camera = { zoom = tonumber(env.ZOOM) or 16, pitch = -10 },
	timeline = (function(): { any }
		local tl: { any } = { { t = 0, look = { at = "boss", pitch = tonumber(env.PITCH) or -9, pace = 3 } }, { t = 0, move = { to = think, stop = 1.6 } } }
		if env.NOLOCK == nil then
			table.insert(tl, { t = 11.8, lock = true }) -- (he can be locked on to once he has roared)
		end
		return tl
	end)(),
	step = (function(): any
		local jumped, rolled, swung, cast, k, still = 0, 0, 0, 0, 0, 0
		local was = nil :: any
		local keys = { "Q", "E", "R", "Q", "T", "E", "G" }
		local lastHp, airAt, talk, lastText = nil :: number?, nil :: number?, 0, ""
		return function(K: any, t: number, dt: number)
			local r = K.body()
			if not (r and W and W.m) or S.over then
				return
			end
			local me = K.me.Character:FindFirstChildOfClass("Humanoid")
			local hum = W.m.hum
			-- (TOUR=1: his whole fight in a minute and a half; each part of it begins by the clock. TOUR=0.6: quicker)
			if env.TOUR and not acts.filming() then
				for i, q in { { 24, 0.74 }, { 47, 0.49 }, { 70, 0.24 }, { 92, 0.004 } } do
					if t > q[1] * (tonumber(env.TOUR) or 1) and (S.tour or 0) < i then
						S.tour = i
						hum.Health = math.min(hum.Health, hum.MaxHealth * q[2])
						S.health = hum.Health / hum.MaxHealth
					end
				end
			end
			local now, at = clock(), r.CFrame.Position
			local filming = acts.filming()
			-- (GROUND=1: what of the crater can be seen, block or shape, every second)
			if env.GROUND and t - (S.groundAt or -9) >= 1 then
				S.groundAt = t
				local n, seen, names = 0, 0, {}
				local crater = K.HL.arcs.islands.day.visits.kettlehorn.root:FindFirstChild("Crater")
				for _, p in crater and crater:GetDescendants() or {} do
					if p:IsA("BasePart") then
						n += 1
						if p.Transparency < 0.98 and (p.LocalTransparencyModifier or 0) < 0.98 then
							seen += 1
						else
							names[p.Name] = (names[p.Name] or 0) + 1
						end
					end
				end
				local list = {}
				for name, k in names do
					table.insert(list, name .. " " .. k)
				end
				table.sort(list)
				local skin = K.h.Loader.globals.workspace:FindFirstChild("IslandSkin")
				local tiles = {}
				for _, m in skin and skin:GetChildren() or {} do
					table.insert(tiles, m.Name)
				end
				print(string.format("  ground at %.1f: %d blocks in the crater, %d seen; hidden: %s; shapes: %d (%s)", t, n, seen, table.concat(list, ", "), #tiles, table.concat(tiles, " ")))
			end
			-- (COUNT=1: what there is most of in the world, every second: whoever looks for something that is never put away)
			if env.COUNT and t - (S.countAt or -9) >= 1 then
				S.countAt = t
				local names, n = {}, 0
				for _, d in K.h.Loader.globals.workspace:GetDescendants() do
					local key = d.ClassName .. " " .. d.Name
					names[key] = (names[key] or 0) + 1
					n += 1
				end
				S.counted = S.counted or names
				local list = {}
				for key, k in names do
					table.insert(list, { key, k - (S.counted[key] or 0) })
				end
				table.sort(list, function(a, b)
					return a[2] > b[2]
				end)
				local words = {}
				for i = 1, math.min(8, #list) do
					words[i] = list[i][1] .. " +" .. list[i][2]
				end
				print(string.format("  count at %.1f: %d things, %.0f MB of Luau; most new: %s", t, n, gcinfo() / 1024, table.concat(words, ", ")))
			end
			S.all += dt
			S.film += if filming then dt else 0
			-- his Health
			local have = math.max(0, hum.Health / hum.MaxHealth)
			local lost = S.health - have
			S.health = have
			local what = if filming then "film" elseif (W.gasp or 0) > now then "gasp" elseif W.valves then "valves" else W.now or "before"
			local q = S.by[what] or { t = 0, hit = 0, dealt = 0 }
			S.by[what] = q
			q.t += dt
			if lost > 0.0001 then
				S.hits += 1
				S.dealt += lost
				q.dealt += lost
				q.last = now
				if S.dryAt and now - S.dryAt > 4 then
					table.insert(S.dries, { t - (now - S.dryAt), now - S.dryAt, S.dryIn })
				end
				S.dryAt = now
				S.dryIn = what
			elseif filming then
				S.dryAt = if S.dryAt then S.dryAt + dt else nil
			end
			S.dryAt = S.dryAt or now
			q.hit += if q.last and now - q.last < 0.8 then dt else 0
			-- the Hunter's own
			if lastHp and me.Health < lastHp - 0.5 then
				local why = "?"
				for _, m in marks do
					if math.abs(m.hits - now) < 0.7 then
						why = m.id
					end
				end
				local x = S.hurt[why] or { n = 0, sum = 0 }
				S.hurt[why] = x
				x.n += 1
				x.sum += (lastHp - me.Health) / me.MaxHealth
			end
			lastHp = me.Health
			if env.KEEP and me.Health > 0 and me.Health < me.MaxHealth * 0.3 then
				me.Health = me.MaxHealth
				S.falls += 1
				lastHp = me.Health
			end
			-- where the feet are, and where the ground is
			local top = W.floorOf()
			local n = top and top.near(at)
			local feet = at.Y - 3
			local lake = -999
			pcall(function()
				lake = K.h.require(K.h.sharedRoot.Games.BitLeveling.LavaRules).offset(Rules.BY.kettle, 0, acts.lava.swell and acts.lava.swell("kettle") or 0)
			end)
			local up = n and feet - (top.at(n).Y) or 99
			if up > 1.2 or up < -1.2 then
				airAt = airAt or now
				if now - airAt > 0.8 and not filming then
					S.air += dt
				end
			else
				airAt = nil
			end
			if up < -1.5 and not filming then
				S.sank += dt
			end
			if env.TALK and now > talk then
				talk = now + 0.5
				local c = K.h.roblox and workspace == nil and K.World.api.camera() or K.World.api.camera()
				local cam = c.CFrame.Position
				print(string.format("   %5.1f %-6s part %d %.0f%%; me %.0f%% on %s up %.1f, %.1f from his body; camera %.0f away, %.0f up; marks %d", t, what, W.part, 100 * have, 100 * me.Health / me.MaxHealth, tostring(n), up, reach(K), (cam - at).Magnitude, cam.Y - at.Y, #marks))
			end
			-- what the screen says
			local note = K.me:FindFirstChild("PlayerGui")
			local _ = note
			if hum.Health <= 0 or w.state ~= "fight" then
				S.over = true
				print(string.format("  OVER at %.1f s: %s, his Health %.1f%%", t, tostring(w.state), 100 * have))
				sum()
				return
			end
			if filming or me.Health <= 0 then
				return
			end
			local g = think(K)
			if not g then
				return
			end
			-- (a ledge in the way is jumped, as anybody would)
			still = if was and flat(g, at) > 3 and flat(was, at) < 5 * dt then still + dt else 0
			was = at
			if (still > 0.15 or g.Y > at.Y - 1.5 and flat(g, at) < 26) and now > jumped then
				jumped = now + 0.8
				K.press("Space")
			end
			for _, m in marks do
				if m.hits - now < 0.55 and m.hits > now and under(m, at, 1) and now > rolled then
					rolled = now + 1.3
					K.press("LeftShift")
				end
			end
			if now > swung then
				swung = now + 0.36
				S.swings += 1
				K.press("click")
			end
			if now > cast then
				cast = now + 1.7
				k += 1
				S.casts += 1
				K.press(keys[k % #keys + 1])
			end
			if t > (tonumber(env.SECS) or 230) - 0.6 then
				S.over = true
				sum()
			end
		end
	end)(),
	music = { bpm = 126, hit = 40, ["end"] = 100, parts = { { t = 0, level = 2 }, { t = 40, level = 3 } } },
}
