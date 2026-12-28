--[[
	FOUR MORE WAYS A PLACE HAS ITS OWN THING (server/HunterLive/DungeonOwn has the list and the first twelve).
	These are big, and they go on from the first moment of the hall to the last: you see them from the door.

	  hands    you are standing on a clock: two great hands go round, and strike whatever they pass over
	  bounce   things to jump on: up you go, and you come down on them like a hammer
	  tide     a wave runs the length of the hall: be on a lit stone when it goes by. They never are
	  swing    something enormous on a chain, to and fro across the hall, through whoever stands in its way

	None of them clears a hall for you: they take T.cap of a monster's Health in all, and the rest is left to you.
	The hands and the swing never touch a Hunter; the tide only wets one (a small knock that never takes the
	last of anybody). What they look like is drawn on each screen, frame by frame (client/DungeonOwnFx): the
	server says where in its round a thing is, again every few seconds, and reckons the blows by the same sum.
]]
local V3, rgb, M = Vector3.new, Color3.fromRGB, Enum.Material
local CYL = Enum.PartType.Cylinder

return function(K: any, T: any): any
	local X = K.X
	local flat, people, nearest, alive, posOf, part, lamp, boom, hush, spots, tween = K.flat, K.people, K.nearest, K.alive, K.posOf, K.part, K.lamp, K.boom, K.hush, K.spots, K.tween
	local G: any = {}
	local function floorOf(room: any): number
		return room.layout.floorY or room.layout.center.Y
	end
	local function v3t(p: Vector3): { number }
		return { p.X, p.Y, p.Z }
	end
	local function col(c: Color3): { number }
		return { math.floor(c.R * 255), math.floor(c.G * 255), math.floor(c.B * 255) }
	end
	-- how far from here to the nearest thing that stands in the hall (layout.obstacles: circles)
	local function clear(L: any, x: number, z: number): number
		local least = math.min(L.size.X / 2 - math.abs(x - L.center.X), L.size.Y / 2 - math.abs(z - L.center.Z))
		for _, o in L.obstacles or {} do
			least = math.min(least, math.sqrt((o.x - x) ^ 2 + (o.z - z) ^ 2) - o.r)
		end
		return least
	end
	-- (places for something as wide as this, clear of whatever stands there, all over the hall: the next is
	-- always the one farthest from those there are. A big hall gets more. If there are none, wherever they stand)
	local function roomy(room: any, n: number, gap: number, r: number): { Vector3 }
		local L = room.layout
		n = math.clamp(math.floor(L.size.X * L.size.Y / 6500 + 0.5), n, n + 4)
		local list, out = {}, {}
		for i = -8, 8 do
			for j = -8, 8 do
				local x, z = L.center.X + i * L.size.X / 19, L.center.Z + j * L.size.Y / 19
				local near = false -- (ground they can stand on is ground a Hunter can get to)
				for _, s in L.spawns or {} do
					near = near or (s.X - x) ^ 2 + (s.Z - z) ^ 2 < 200
				end
				if near and clear(L, x, z) >= r then
					table.insert(list, V3(x, floorOf(room), z))
				end
			end
		end
		for _ = 1, n do
			local best, value = nil, -math.huge
			for _, s in list do
				local v = if #out == 0 then -flat(s, L.center) else math.huge
				for _, o in out do
					v = math.min(v, flat(s, o))
				end
				if v > value then
					best, value = s, v
				end
			end
			if not best or #out > 0 and value < gap then
				break
			end
			table.insert(out, best)
		end
		return if #out >= 2 then out else spots(room, n, math.min(gap, 18))
	end
	-- (every screen is told, and told again: one that isn't any more ends by itself)
	local function tell(inst: any, room: any, turn: any, now: number, d: any)
		if now < (turn.tellAt or 0) then
			return
		end
		turn.tellAt = now + 3
		d.id, d.room, d.color = inst.id, room.index, col(turn.own.a)
		turn.over_ = function()
			X.send(inst, "own", { what = "over", at = d.at, id = inst.id, room = room.index })
		end
		X.send(inst, "own", d)
	end
	local function stop(turn: any)
		if turn.over_ then
			turn.over_()
			turn.over_ = nil
		end
	end
	-- a share of one's Health, as a blow of whoever is nearest: no more than T.cap of it in all
	local function wound(inst: any, turn: any, m: any, share: number, by: any?)
		turn.took = turn.took or {}
		local had = turn.took[m] or 0
		local n = math.min(share, T.cap - had)
		if n > 0.005 then
			turn.took[m] = had + n
			local w = if by then nil else nearest(people(inst), posOf(m))
			X.hurt(m, m.hum.MaxHealth * n, by or w and w.player)
		end
	end
	-- one of them, struck: a share of its Health, a champion's less, a boss's a sliver, and not again for a moment
	local function struck(inst: any, turn: any, m: any, now: number, t: any): boolean
		turn.met = turn.met or {}
		if now < (turn.met[m] or 0) then
			return false
		end
		turn.met[m] = now + t.again
		if m.boss or m.mid then
			K.bite(inst, m, t.boss, (nearest(people(inst), posOf(m)) or {}).player)
		else
			wound(inst, turn, m, if m.elite or m.turned then t.big else t.share)
			hush(m, now + t.stun)
		end
		turn.hits += 1
		return true
	end

	-- ── HANDS ──
	G.hands = {
		wake = function(inst: any, room: any, turn: any, now: number)
			local L = room.layout
			if L.chasms or L.islands then
				turn.over = true -- (no floor for a clock: DungeonTurns gives the hall another one)
				return
			end
			-- (it stands where the widest open floor is: a hand never goes through a pillar)
			local x, z, r = L.center.X, L.center.Z, clear(L, L.center.X, L.center.Z)
			for i = -6, 6 do
				for j = -6, 6 do
					local px, pz = L.center.X + i * L.size.X / 16, L.center.Z + j * L.size.Y / 16
					local c = clear(L, px, pz)
					if c > r + 1 then
						x, z, r = px, pz, c
					end
				end
			end
			turn.at = V3(x, floorOf(room), z)
			turn.long = math.clamp(r - 2, 22, 74)
			turn.hits, turn.from, turn.ang = 0, now, { 0, 0 }
			turn.list = {}
			local n = 12
			for k = 1, n do
				local a = k / n * math.pi * 2
				local big = k % 3 == 0
				part(inst, turn, "Hour", V3(if big then 2.4 else 1.3, 0.14, if big then 7 else 4), CFrame.new(turn.at + V3(0, 0.12, 0)) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -(turn.long + 2)), turn.own.a, M.Neon, nil, if big then 0.1 else 0.35)
			end
			part(inst, turn, "Face", V3(0.12, 12, 12), CFrame.new(turn.at + V3(0, 0.1, 0)) * CFrame.Angles(0, 0, math.pi / 2), turn.own.a, M.Neon, CYL, 0.6)
			turn.mark = turn.at
			local _ = inst
		end,
		step = function(inst: any, room: any, turn: any, now: number)
			local t = T.hands
			tell(inst, room, turn, now, { what = "hands", at = v3t(turn.at), long = turn.long, look = turn.own.b, age = now - turn.from, turns = { t.long, t.short }, short = t.of })
			local shown = 0
			for h = 1, 2 do
				local speed = math.pi * 2 / (if h == 1 then t.long else -t.short)
				local was, is = turn.ang[h], (now - turn.from) * speed
				turn.ang[h] = is
				local reach = turn.long * (if h == 1 then 1 else t.of)
				for _, m in alive(room) do
					local d = posOf(m) - turn.at
					local far = math.sqrt(d.X * d.X + d.Z * d.Z)
					if far > 3 and far <= reach + 2 and not m.leaveBe then
						-- (is it in the piece of the round the hand has just gone over, or near enough to either end of it)
						local a = math.atan2(-d.X, -d.Z)
						local lo, hi = math.min(was, is), math.max(was, is)
						local by = (t.width / 2 + (m.def.size or 1)) / far
						local off = (a - (lo - by)) % (math.pi * 2)
						if off <= (hi - lo) + by * 2 and struck(inst, turn, m, now, t) and shown < 3 then
							shown += 1
							boom(posOf(m) + V3(0, 1, 0), 6, turn.own.a, inst, "kick")
						end
					end
				end
			end
			-- (and it tells the hour)
			local round = math.floor((now - turn.from) / t.long)
			if round ~= (turn.round or 0) then
				turn.round = round
				boom(turn.at + V3(0, 5, 0), 12, turn.own.a, inst, "ring")
			end
		end,
		stop = stop,
	}

	-- ── BOUNCE ──
	G.bounce = {
		wake = function(inst: any, room: any, turn: any)
			turn.list, turn.air, turn.hits, turn.hops = {}, {}, 0, 0
			for k, at in roomy(room, T.bounce.n, 20, 6) do
				local pad = part(inst, turn, "Pad", V3(1.5, 10, 10), CFrame.new(at + V3(0, 0.75, 0)) * CFrame.Angles(0, 0, math.pi / 2), turn.own.a, turn.own.b or M.SmoothPlastic, CYL)
				pad:SetAttribute("WorldRole", turn.own.d)
				local ring = part(inst, turn, "Pad", V3(0.3, 11.4, 11.4), CFrame.new(at + V3(0, 0.18, 0)) * CFrame.Angles(0, 0, math.pi / 2), turn.own.c, M.Neon, CYL, 0.25)
				local top = part(inst, turn, "Pad", V3(0.3, 5, 5), CFrame.new(at + V3(0, 1.55, 0)) * CFrame.Angles(0, 0, math.pi / 2), turn.own.c, M.Neon, CYL, 0.2)
				lamp(ring, turn.own.c, 18, 1.2)
				turn.list[k] = { at = at, pad = pad, top = top, ready = 0 }
			end
		end,
		step = function(inst: any, room: any, turn: any, now: number)
			local t = T.bounce
			local floorY = floorOf(room)
			for _, w in people(inst) do
				local up = turn.air[w.player]
				if up then
					if now >= up.most or (now >= up.least and w.at.Y - floorY < 5.4) then
						turn.air[w.player] = nil
						X.mend(inst, w.player, 0, t.mana)
						boom(V3(w.at.X, floorY + 2, w.at.Z), t.reach, turn.own.c, inst, "drop")
						for _, m in alive(room) do
							if flat(posOf(m), w.at) <= t.reach + ((m.def.size or 1) - 1) * 2 then
								turn.hits += 1
								if m.boss or m.mid then
									K.bite(inst, m, t.boss, w.player)
								else
									wound(inst, turn, m, if m.elite or m.turned then t.big else t.share, w.player)
									hush(m, now + t.stun)
								end
							end
						end
					end
					continue
				end
				for _, p in turn.list do
					if now >= p.ready and flat(w.at, p.at) < t.near and w.at.Y - floorY < 7 then
						p.ready = now + t.rest
						turn.hops += 1
						turn.air[w.player] = { least = now + 0.45, most = now + t.most }
						X.send(inst, "own", { what = "hop", at = v3t(p.at), player = w.player.UserId, up = t.up, color = col(turn.own.c) })
						-- (it gives under you, and springs back)
						local lie = CFrame.Angles(0, 0, math.pi / 2)
						p.pad.Size, p.pad.CFrame = V3(0.5, 11.4, 11.4), CFrame.new(p.at + V3(0, 0.25, 0)) * lie
						tween(p.pad, { Size = V3(1.5, 10, 10), CFrame = CFrame.new(p.at + V3(0, 0.75, 0)) * lie }, 0.5)
						break
					end
				end
			end
		end,
	}

	-- ── TIDE ──
	G.tide = {
		wake = function(inst: any, room: any, turn: any, now: number)
			turn.list, turn.hits, turn.dry, turn.times = {}, 0, 0, 0
			for k, at in roomy(room, T.tide.n, 22, 7) do
				local stone = part(inst, turn, "Stone", V3(1.2, 13, 13), CFrame.new(at + V3(0, 0.6, 0)) * CFrame.Angles(0, 0, math.pi / 2), turn.own.b, turn.own.c or M.Slate, CYL)
				local ring = part(inst, turn, "Stone", V3(0.3, 12, 12), CFrame.new(at + V3(0, 1.22, 0)) * CFrame.Angles(0, 0, math.pi / 2), rgb(255, 214, 120), M.Neon, CYL, 0.55)
				lamp(ring, rgb(255, 214, 120), 20, 1.2)
				turn.list[k] = { at = at, stone = stone, ring = ring }
			end
			turn.next = now + T.tide.first
			if #turn.list == 0 or room.layout.chasms or room.layout.islands then
				turn.over = true
			end
		end,
		step = function(inst: any, room: any, turn: any, now: number)
			local t, L = T.tide, room.layout
			local b = turn.wave
			local mid = V3(L.center.X, floorOf(room), L.center.Z)
			if not b then
				if now >= turn.next and turn.times < t.most_ and #alive(room) > 0 then
					turn.times += 1
					turn.wave = { from = now + t.warn, met = {} }
					local stones = {}
					for k, s in turn.list do
						s.ring.Transparency = 0
						stones[k] = v3t(s.at)
					end
					X.send(inst, "own", { what = "tide", at = v3t(mid), id = inst.id, room = room.index, size = { L.size.X, L.size.Y }, stones = stones, warn = t.warn, cross = t.cross, stay = t.stay, color = col(turn.own.a) })
					boom(mid + V3(0, 6, -L.size.Y * 0.4), 40, turn.own.a, inst, "ring")
				end
				return
			end
			if now < b.from then
				return
			end
			-- (the wave runs in from the far end; whatever it has just gone past, it has met)
			local front = mid.Z - L.size.Y / 2 + L.size.Y * (now - b.from) / t.cross
			local function dry(p: Vector3): boolean
				for _, s in turn.list do
					if flat(s.at, p) < 7.6 then
						return true
					end
				end
				return false
			end
			for _, w in people(inst) do
				if not b.met[w.player] and w.at.Z <= front then
					b.met[w.player] = true
					if dry(w.at) or w.at.Y - mid.Y > 7 then
						turn.dry += 1
						X.mend(inst, w.player, t.mend, t.mana)
						boom(w.at + V3(0, 1, 0), 6, rgb(255, 214, 120), inst, "light")
					elseif X.knock then
						X.knock(inst, w.player, t.wet)
					end
				end
			end
			for _, m in alive(room) do
				if not b.met[m] and posOf(m).Z <= front then
					b.met[m] = true
					if not (m.boss or m.mid or m.leaveBe) then
						turn.hits += 1
						wound(inst, turn, m, if m.elite or m.turned then t.big else t.share)
						hush(m, now + t.stun)
					end
				end
			end
			if now >= b.from + t.cross + t.stay then
				turn.wave, turn.next = nil, now + t.rest
				for _, s in turn.list do
					s.ring.Transparency = 0.55
				end
			end
		end,
	}

	-- ── SWING ──
	G.swing = {
		wake = function(inst: any, room: any, turn: any, now: number)
			local L = room.layout
			turn.hits, turn.from = 0, now
			if L.chasms or L.islands then
				turn.over = true
				return
			end
			-- (it hangs where the most open floor is under it, across the way through)
			local best, value = L.center.Z, -math.huge
			for k = -6, 6 do
				local z = L.center.Z + k * L.size.Y * 0.05
				local n = 0.5 - math.abs(k) * 0.1
				for _, s in L.spawns or {} do
					n += if math.abs(s.Z - z) < 9 then 1 else 0
				end
				-- (and nothing stands in its way there)
				for _, o in L.obstacles or {} do
					if math.abs(o.z - z) < T.swing.width / 2 + o.r and math.abs(o.x - L.center.X) < 26 + o.r then
						n -= if o.pit then 1 else 4
					end
				end
				if n > value then
					best, value = z, n
				end
			end
			turn.at = V3(L.center.X, floorOf(room), best)
			turn.high = math.clamp((L.height or 36) - 4, 26, 52)
			turn.wide = math.min(L.size.X / 2 - 14, (turn.high - T.swing.low) * 0.92)
			turn.rope = turn.high - T.swing.low
			turn.reach = math.asin(math.clamp(turn.wide / turn.rope, 0.1, 0.96))
			-- (as far as it is low enough to hit anybody: past that it is over their heads)
			turn.hot = math.min(turn.wide, turn.rope * math.sin(math.acos(math.clamp(1 - T.swing.head / turn.rope, 0.1, 1))) + T.swing.half * 0.6)
			-- (its way, on the floor)
			for s = -1, 1, 2 do
				part(inst, turn, "Way", V3(turn.hot * 2, 0.12, 1), CFrame.new(turn.at + V3(0, 0.12, s * T.swing.width / 2)), turn.own.a, M.Neon, nil, 0.35)
				part(inst, turn, "Way", V3(1, 0.12, T.swing.width + 1), CFrame.new(turn.at + V3(s * turn.hot, 0.12, 0)), turn.own.a, M.Neon, nil, 0.35)
			end
			turn.x = 0
		end,
		step = function(inst: any, room: any, turn: any, now: number)
			local t = T.swing
			tell(inst, room, turn, now, { what = "swing", at = v3t(turn.at), high = turn.high, wide = turn.wide, look = turn.own.b, age = now - turn.from, time = t.time, low = t.low })
			local was = turn.x
			local x = math.sin(math.sin((now - turn.from) / t.time * math.pi * 2) * turn.reach) * turn.rope -- (client/DungeonOwnFx has the same sum)
			turn.x = x
			local lo, hi = math.min(was, x) - t.half, math.max(was, x) + t.half
			local shown = 0
			for _, m in alive(room) do
				local d = posOf(m) - turn.at
				local r = (m.def.size or 1)
				if not m.leaveBe and math.abs(d.Z) <= t.width / 2 + r and math.abs(d.X) <= turn.hot + r and d.X >= lo - r and d.X <= hi + r and struck(inst, turn, m, now, t) and shown < 3 then
					shown += 1
					boom(posOf(m) + V3(0, 1, 0), 8, turn.own.a, inst, "kick")
				end
			end
		end,
		stop = stop,
	}
	return G
end
