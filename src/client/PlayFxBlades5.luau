--[[
	PLAYS OF BLADE AND BODY, DRAWN, the fifth part (BitLeveling, ORIGINAL): more hands than two.
	arsenal, pincer, boost, relay, copycat, giant, and thread's second form (loop). Installed by
	client/PlayFxBlades with its own tools (Z), the kit (G) and client/PlayFx's (K, T).
]]
local X = require(script.Parent:WaitForChild("FxPieces")) :: any
local Watch = require(script.Parent:WaitForChild("FxWatch")) :: any

return function(ON: { [string]: { [string]: (any, any) -> () } }, K: any, T: any, G: any, Z: any)
	local V = Vector3.new
	local F, A = CFrame.new, CFrame.Angles
	local UP = V(0, 1, 0)
	local pi, sin, cos, max, min, clamp = math.pi, math.sin, math.cos, math.max, math.min, math.clamp
	local out, into = G.out, G.into
	local P, blow, hoop, furrow, lie, side = Z.P, Z.blow, Z.hoop, Z.furrow, Z.lie, Z.side
	local bars, layRing, round, GOLD = Z.bars, Z.layRing, Z.round, Z.GOLD
	-- a ring on the floor that closes until the moment it is about
	local function closing(d: any, I: any, key: string, at: Vector3, r0: number, r1: number, time: number, gold: boolean?)
		local n = 12
		local parts = bars(I, n, 0.3, if gold then GOLD else I.pal.core, time + 0.2, 0.1)
		T.stand(d, key, parts, time + 0.05, function(h, _dt, t)
			local k = clamp(t / time, 0, 1)
			layRing(h.parts, 0, n, I.ground(at), r0 + (r1 - r0) * k, t * 1.5)
		end)
	end

	-- ══ four weapons, one key ══
	local ARMS = { "sword", "axe", "spear", "hammer" }
	local LEN = { 9, 8.4, 12, 9.5 }
	-- the ones still to come, fanned behind your shoulders; the next stands highest
	local function rack(d: any, I: any)
		local set, all = {}, {}
		for i = 2, 4 do
			set[i] = G.make(I, ARMS[i], 7)
			for _, p in set[i].parts do
				table.insert(all, p)
			end
		end
		local h = T.stand(d, "rack", all, 6.4, function(h_, _dt, t)
			local me, look = I.caster(), G.look(d, I)
			local r = side(look)
			local up = out(t / 0.2)
			for i = 2, 4 do
				local s = set[i]
				if i <= (h_.used or 1) then
					G.set(s, F(me - UP * 60), 0.1)
				else
					local next_ = i == (h_.used or 1) + 1
					local a = (i - 3) * 0.62
					local tip = (UP * cos(a) + r * sin(a)).Unit
					local bob = 0.12 * sin(t * 3 + i)
					G.set(s, lie(me - look * 1.5 + tip * ((if next_ then 1.6 else 0.7) + bob), tip, r), (if next_ then 4.6 else 3.2) * up)
				end
			end
		end)
		h.used = 1
		return h
	end
	local function swing(d: any, I: any, i: number, key: string)
		local L = P(I)
		local time = d.time or 0.15
		local s = G.make(I, ARMS[i], 1.2)
		-- (the one you chose off the wheel is a size bigger)
		local size = LEN[i] * (if d.form == "last" then 1.22 else 1)
		local r = side(I.dir)
		local second = (d.of or 1) == 2 and d.form == "last"
		if i == 1 then
			-- (across, from the right)
			local w = if second then -1 else 1
			T.stand(d, key, s.parts, 0.6, function(_h, _dt, t)
				local a = w * (1.7 - 3.1 * out(t / (time * 1.5)))
				local gone = clamp((t - 0.38) / 0.18, 0, 1)
				local tip = T.turn(I.dir, a)
				G.set(s, lie(I.at + tip * 1.2 + UP * 0.2, (tip + UP * 0.12).Unit, -side(tip) * w), size * (1 - gone))
			end)
			G.act(d, I, if second then "cross" else "slash", 0.45, time)
			Watch.after(time * 0.8, function()
				K.crescent(CFrame.lookAt(I.at, I.at + I.dir) * A(0, 0, 0.12 * w), size + 2, I.pal.core, 0.34, 12, 1.5)
				X.dust(L, I.ground(I.at) + I.dir * 5, 5, { n = 5 })
				G.sound("blade.hit", I.at, 0.7, 1)
			end)
			G.sound("blade.swish", I.at, 1, 1)
		elseif i == 2 then
			-- (all round)
			T.stand(d, key, s.parts, 0.66, function(_h, _dt, t)
				local a = -0.4 - 2.4 * pi * out(t / (time * 2.2))
				local gone = clamp((t - 0.44) / 0.18, 0, 1)
				local tip = T.turn(I.dir, a)
				G.set(s, lie(I.at + tip * 1 - UP * 0.2, tip, -side(tip)), size * (1 - gone))
			end)
			G.act(d, I, "spin", 0.5, time)
			Watch.after(time, function()
				K.ring(I.ground(I.at), I.radius * 0.5, I.radius, I.pal.core, 0.34, 16, 0.8)
				for j = 0, 1 do
					K.crescent(CFrame.lookAt(I.at, I.at + I.dir * (if j == 0 then 1 else -1)), I.radius, I.pal.glow, 0.3, 12, 1.2)
				end
				X.dust(L, I.ground(I.at), I.radius * 0.8, { n = 8 })
				G.sound("heavy.hit", I.at, 0.8, 1)
			end)
			G.sound("heavy.whoosh", I.at, 1, 1)
		elseif i == 3 then
			-- (one long straight thrust: right out to its end, and home again)
			local far = max(18, (I.range or 20) + 4)
			T.stand(d, key, s.parts, 0.62, function(_h, _dt, t)
				local u = if t < time * 1.3 then out(t / (time * 1.3)) else 1 - into(clamp((t - time * 1.3 - 0.1) / 0.24, 0, 1))
				local gone = clamp((t - 0.44) / 0.15, 0, 1)
				G.set(s, lie(I.at + I.dir * (-3 + (far - size + 3) * u) + UP * 0.2, I.dir, UP), size * (1 - gone))
			end)
			G.act(d, I, "pierce", 0.45, time)
			X.line(L, I.at + I.dir * 2, I.at + I.dir * far, 0.05, 1.3, 0.3, { t0 = 0.03, grow = true, linger = true })
			Watch.after(time, function()
				for j = 1, 3 do
					hoop(I, I.at + I.dir * far * (0.3 + 0.2 * j), I.dir, 5.5 - j, 0.28, j * 0.02)
				end
				G.sound("thrust.hit", I.at + I.dir * far * 0.6, 0.9, 0.95)
			end)
			G.sound("thrust.swish", I.at, 1, 0.9)
		else
			-- (over the head and down where you aimed)
			local g = I.ground(I.to)
			local from = g - I.dir * size * 0.94
			T.stand(d, key, s.parts, 0.8, function(_h, _dt, t)
				local u = into(clamp(t / time, 0, 1))
				local gone = clamp((t - 0.5) / 0.2, 0, 1)
				local a = 1.75 * (1 - u)
				local tip = (I.dir * cos(a) + UP * sin(a)).Unit
				G.set(s, lie(from + UP * (0.7 + 1.4 * (1 - u)), tip, (I.dir * sin(a) - UP * cos(a)).Unit), size * (1 - gone))
			end)
			G.act(d, I, "overhead", 0.5, time)
			Watch.after(time, function()
				blow(I, g, 4, { R = 6, spikes = "stone" })
				K.debrisAt(I, g, 7)
				X.dust(L, g, 7, { n = 7 })
				G.sound("ab.slam", g, 1, 0.9)
				G.shake(g, 0.35, I.me)
			end)
			G.sound("heavy.whoosh", I.at, 1, 0.75)
		end
	end
	ON.arsenal = {
		strike = function(d, I)
			local i = clamp(d.k or 1, 1, 4)
			if d.form ~= "last" then
				local h = if i == 1 then rack(d, I) else T.held(d, "rack")
				if h then
					h.used = i
					if i >= 4 then
						h.untilT = os.clock() + 0.1
					end
				end
				G.sound("blade.draw", I.at, 0.6, 1.2 - 0.12 * i)
			end
			swing(d, I, i, "arm" .. i .. "_" .. (d.of or 1))
		end,
		-- (last) all four on a wheel over your head: the one on top is the one
		wheel = function(d, I)
			local life = (d.left or 4) + 0.2
			local turn = d.time or 0.55
			local set, all = {}, {}
			for i = 1, 4 do
				set[i] = G.make(I, ARMS[i], life + 0.4)
				for _, p in set[i].parts do
					table.insert(all, p)
				end
			end
			local crown = bars(I, 10, 0.2, GOLD, life)
			for _, p in crown do
				table.insert(all, p)
			end
			local first = #all - 10
			local h = T.stand(d, "wheel", all, life, function(h_, _dt, t)
				local me, look = I.caster(), G.look(d, I)
				local r = side(look)
				-- (low enough that the top one stays in your picture)
				local at = me + UP * 5 + look * 0.8
				if h_.pick then
					-- (the others fall away; that one comes to your hand)
					local u = clamp((t - h_.t1) / 0.14, 0, 1)
					for i = 1, 4 do
						local s = set[i]
						if i == h_.pick then
							G.set(s, lie(at:Lerp(me, into(u)), UP, r), 5.4 * (1 - 0.9 * u))
						else
							G.set(s, lie(at + (r * (if i % 2 == 0 then 3 else -3)) - UP * 7 * into(u), -UP, r), 3 * (1 - u))
						end
					end
					for j = 1, 10 do
						all[first + j].Transparency = 1
					end
					return
				end
				-- (it stops on each: turns in the first quarter of its time)
				local n = math.floor(t / turn)
				local f = clamp((t / turn - n) / 0.28, 0, 1)
				local pos = n - 1 + out(f)
				if h_.n ~= n then
					h_.n = n
					G.sound("chain.clink", at, 0.45, 1.1 + 0.12 * (n % 4))
				end
				for i = 1, 4 do
					local a = (i - 1 - pos) * pi / 2
					local top = max(0, cos(a))
					local spot = at + r * sin(a) * 2.8 + UP * cos(a) * 1.8
					local tip = (UP * (0.4 + top) + r * sin(a) * 0.9).Unit
					G.set(set[i], lie(spot - tip * (1.2 + top), tip, r), (2.4 + 2.4 * top * top) * out(t / 0.18))
				end
				for j = 1, 10 do
					local a, b = j / 10 * 2 * pi, (j + 0.6) / 10 * 2 * pi
					local c = at + UP * 2
					T.layBar(all[first + j], c + r * cos(a) * 2.3 + UP * sin(a) * 2.3, c + r * cos(b) * 2.3 + UP * sin(b) * 2.3)
				end
			end)
			h.pick = nil
			G.act(d, I, "castE", 0.4, 0.2)
			G.sound("blade.draw", I.at, 0.9, 0.9)
		end,
		picked = function(d, I)
			local h = T.held(d, "wheel")
			if h then
				h.pick, h.t1 = d.k or 1, h.t
				h.untilT = os.clock() + 0.2
			end
			G.sound("metal.clang", I.at, 0.8, 1.2)
		end,
	}

	-- ══ from both sides ══
	ON.pincer = {
		run = function(d, I)
			local L = P(I)
			local time = d.time or 0.75
			local wide = d.radius or 17
			local r = side(I.dir)
			local c = I.at
			closing(d, I, "when", c, 8, 1.6, time, true)
			local beast = T.beastOf and T.beastOf(d)
			for i = 1, 2 do
				local x = if i == 1 then -1 else 1
				-- (two of a pack, where it is wolves that come from both sides)
				local b = beast and T.called(d, I, c + r * x * wide - I.dir * 2, time + 1, i, 2, beast, r * -x)
				if b then
					local from, across = b.at, side(r * -x) * 1.6
					local floor = V(c.X, from.Y, c.Z)
					local way = Z.flatWay(from, floor)
					T.stand(d, "two" .. i, {}, time + 0.6, function(h, _dt, t)
						local k = clamp((t - 0.06) / time, 0, 1.45)
						b.at, b.u = from + way * (floor - from).Magnitude * k + across, 1
						if k > 0.72 and not h.bit then
							h.bit = true
							b:strike(floor)
						elseif k > 1.1 then
							b:drop(0.35)
						end
					end).bodies = { b }
					X.dust(L, I.ground(from), 3, { n = 4 })
					continue
				end
				local s = G.figure(I, time + 0.8)
				local arm = G.make(I, G.ownOf(T.model(d), "sword"), time + 0.8)
				local from = c + r * x * wide - I.dir * 2
				local way = Z.flatWay(from, c)
				T.stand(d, "two" .. i, G.parts(s, arm), time + 0.6, function(_h, _dt, t)
					-- (they run in, cross, and are gone on the other side)
					local k = clamp((t - 0.06) / time, 0, 1.45)
					local rise = out(t / 0.12)
					local p = from + way * (c - from).Magnitude * k + side(way) * 1.6
					local gone = clamp((k - 1.1) / 0.3, 0, 1)
					G.pose(s, p - UP * 3 * (1 - rise), way, { lean = 0.45, step = sin(t * 17) * 0.9, arm = if k > 0.86 then 2.3 - 3.4 * clamp((k - 0.86) / 0.16, 0, 1) else -0.9 })
					for _, q in s.parts do
						q.Transparency = 0.15 + 0.85 * gone
					end
					local hand, point = G.handOf(s)
					G.set(arm, lie(hand, (if k > 0.86 then point + way * 0.4 else (point * 0.4 - way + UP * 0.2)).Unit, way), 5.6 * (1 - gone) * rise)
				end)
				X.tail(L, function(t: number): Vector3
					return from + way * (c - from).Magnitude * clamp((t - 0.06) / time, 0, 1.4) + side(way) * 1.6 - UP * 0.8
				end, time + 0.35, { lag = 0.2, w = 1.1 })
				X.dust(L, I.ground(from), 3, { n = 4 })
			end
			G.act(d, I, "castE", 0.4, 0.14)
			G.sound("void.whisper", I.at, 0.6, 1.3)
			G.sound("move.whoosh", I.at, 0.8, 0.9)
		end,
		meet = function(d, I)
			local L = P(I)
			local r = side(I.dir)
			for i = 1, 2 do
				local x = if i == 1 then -1 else 1
				X.cut(L, I.at + UP * 0.4, r * x + UP * 0.35 + I.dir * 0.2, I.radius * 0.9, 1.3, 0.34, { t0 = (i - 1) * 0.03 })
			end
			blow(I, I.at, if #I.targets > 0 then 3 else 2, { R = I.radius * 0.6, dir = r, along = true })
			G.sound("blade.hit", I.at, 1, 1.05)
			G.sound("blade.swish", I.at, 0.9, 0.9)
			local _ = d
		end,
		third = function(d, I)
			local wait = max(0, (d.time or 0.16) - 0.16)
			local good = (d.k or 0) > 0
			G.dodge(d, I.dir, "dash")
			Watch.after(wait, function()
				local L = P(I)
				X.smear(L, I.at, I.to, { w = if good then 2 else 1.1, n = 14, life = 0.26 })
				X.clones(L, 3, { life = 0.36 })
				furrow(I, I.at, I.to, 1.6, 0.02)
				G.act(d, I, "slash", 0.45, 0.06)
				G.sound("ab.dash", I.at, 1, 1)
				Watch.after(0.12, function()
					local mid = I.at:Lerp(I.to, 0.6)
					X.cut(L, mid + UP * 0.5, I.dir + UP * 0.05, (I.to - I.at).Magnitude * 0.55, if good then 1.6 else 0.8, 0.36)
					if good then
						-- (three ways through one place)
						blow(I, mid, 4, { R = 6, dir = I.dir, along = true })
						hoop(I, mid, I.dir, 8, 0.34)
						G.sound("ab.combo.shatter", mid, 0.7, 1.1)
						G.shake(mid, 0.35, I.me)
					end
					G.sound("blade.hit", mid, 1, 0.8)
				end)
			end)
		end,
		gone = function(d, _I)
			T.drop(d.n, "when", 0.1)
		end,
	}

	-- ══ a leg up ══
	-- somebody comes down from there, weapon first
	local function arc(a: Vector3, b: Vector3, high: number, k: number): Vector3
		return a:Lerp(b, k) + UP * high * (1 - (2 * k - 1) ^ 2)
	end
	ON.boost = {
		throw = function(d, I)
			local L = P(I)
			local time = d.time or 0.8
			local g = I.ground(I.to)
			local a, b = I.at + UP * 1.5 + I.dir * 1.5, g + UP * 3
			local s = G.figure(I, time + 0.8)
			local arm = G.make(I, G.ownOf(T.model(d), "sword"), time + 0.8)
			local HIGH = 17
			T.stand(d, "up", G.parts(s, arm), time + 0.55, function(_h, _dt, t)
				-- (slow at the top, then very fast)
				local k = clamp(t / time, 0, 1)
				local u = if k < 0.7 then out(k / 0.7) * 0.62 else 0.62 + 0.38 * into((k - 0.7) / 0.3)
				local p = arc(a, b, HIGH, u)
				local gone = clamp((t - time - 0.24) / 0.25, 0, 1)
				local falling = u > 0.6
				G.pose(s, p, I.dir, { lean = if t >= time then 0.5 elseif falling then 1.1 else -0.4, arm = if falling then 1.3 else 2.6, both = true, step = if falling then 0.3 else 0.9 })
				for _, q in s.parts do
					q.Transparency = 0.15 + 0.85 * gone
				end
				local hand = G.handOf(s)
				G.set(arm, lie(hand, (if falling then I.dir * 0.35 - UP else UP + I.dir * 0.3).Unit, I.dir), 6.4 * (1 - gone))
			end)
			X.tail(L, function(t: number): Vector3
				local k = clamp(t / time, 0, 1)
				return arc(a, b, HIGH, if k < 0.7 then out(k / 0.7) * 0.62 else 0.62 + 0.38 * into((k - 0.7) / 0.3))
			end, time + 0.1, { lag = 0.22, w = 1.2 })
			closing(d, I, "when", g, I.radius + 3, I.radius * 0.5, time, true)
			G.act(d, I, "heal", 0.5, 0.1)
			X.dust(L, I.ground(I.at), 4, { n = 6 })
			hoop(I, I.at - UP * 1.5, UP, 5, 0.3)
			-- (a friend goes up as well: a ring under their feet, lines with them)
			for _, m in I.targets do
				local f = I.ground(m)
				hoop(I, f + UP * 0.6, UP, 5.5, 0.4)
				for j = 0, 4 do
					local q = f + round(j * 1.26) * 1.6
					X.line(L, q, q + UP * 9, 0.5, 0.05, 0.45, { grow = true, linger = true })
				end
				X.dust(L, f, 4, { n = 6 })
				G.sound("ab.launch", m, 0.8, 1.1)
			end
			G.sound("ab.launch", I.at, 0.9, 1)
			G.sound("move.whoosh", I.at, 0.9, 0.8)
		end,
		land = function(d, I)
			local g = I.ground(I.at)
			blow(I, g, 4, { R = I.radius * 0.8, spikes = "stone" })
			X.dust(P(I), g, I.radius, { n = 8 })
			K.debrisAt(I, g, 6)
			if (d.k or 0) > 0 then
				K.ring(g, I.radius * 0.4, I.radius, GOLD, 0.4, 16, 0.8)
			end
			G.sound("ab.slam", g, 1, 0.9)
			G.sound("thrust.hit", g, 0.8, 0.8)
			G.shake(g, 0.35, I.me)
		end,
		leap = function(d, I)
			local L = P(I)
			local time = d.time or 0.32
			local a, b = I.at, I.to + UP * 3
			X.tail(L, function(t: number): Vector3
				return arc(a, b, 7, clamp(t / time, 0, 1))
			end, time + 0.2, { lag = 0.2, w = 1.4 })
			G.dodge(d, I.dir, "airdash")
			X.clones(L, 2, { life = 0.3 })
			Watch.after(time, function()
				local g = I.ground(I.to)
				blow(I, g, 3, { R = I.radius * 0.6 })
				K.crescent(CFrame.lookAt(g + UP * 3, g + UP * 3 + I.dir) * A(0, 0, pi / 2), 8, I.pal.core, 0.36, 12, 1.6)
				for j = 0, 5 do
					local q = g + round(j * 1.05) * I.radius * 0.5
					X.line(L, q, q + UP * (7 + j % 3 * 2), 0.8, 0.05, 0.4, { grow = true, linger = true, t0 = j * 0.01 })
				end
				G.act(d, I, "rising", 0.5, 0.05)
				G.sound("blade.hit", g, 1, 0.9)
				G.shake(g, 0.25, I.me)
			end)
			G.sound("ab.aerial", I.at, 0.8, 1)
		end,
	}

	-- ══ there and back ══
	ON.relay = {
		plant = function(d, I)
			local life = d.left or 12
			local with = (d.k or 0) > 0
			local g = I.ground(I.at)
			if with then
				-- (your friend: a ring that turns round their feet)
				local parts = bars(I, 10, 0.26, GOLD, life, 0.15)
				local who = I.at
				T.stand(d, "post", parts, life, function(h, _dt, t)
					who = h.at or who
					layRing(h.parts, 0, 10, I.ground(who), 3.2 + 0.2 * sin(t * 5), t * 1.4)
				end)
				return
			end
			local s = G.make(I, G.ownOf(T.model(d), "sword"), life)
			local ring = bars(I, 10, 0.2, I.pal.glow, life, 0.3)
			T.stand(d, "post", G.parts(s, ring), life, function(h, _dt, t)
				local u = into(clamp(t / 0.16, 0, 1))
				local shake = if h.hit and t - h.hit < 0.3 then sin(t * 70) * 0.09 * (1 - (t - h.hit) / 0.3) else 0
				-- (point down in the floor, its grip up)
				G.set(s, lie(g + UP * (5.4 + 9 * (1 - u)), (-UP + I.dir * (0.12 + shake)).Unit, I.dir), 6.2)
				layRing(h.parts, #s.parts, 10, g, 2.6 * out(t / 0.2), t)
			end)
			Watch.after(0.16, function()
				blow(I, g, 2, {})
				G.sound("thrust.hit", g, 0.9, 0.9)
			end)
			G.act(d, I, "throw", 0.4, 0.1)
		end,
		fly = function(d, I)
			local L = P(I)
			local time = d.time or 0.3
			local n = d.k or 0
			local size = 2.6 + 0.62 * n
			local a, b = I.at, I.to
			local s = G.make(I, "star", time + 0.3, { hot = true })
			local h = T.held(d, "post")
			local goal = b
			T.stand(d, "spark", s.parts, time + 0.12, function(_h, _dt, t)
				local k = clamp(t / time, 0, 1)
				G.set(s, F(a:Lerp(goal, k) + UP * 0.6 * sin(k * pi)) * A(t * 11, t * 7, 0), size)
			end)
			X.tail(L, function(t: number): Vector3
				return a:Lerp(goal, clamp(t / time, 0, 1)) + UP * 0.6 * sin(clamp(t / time, 0, 1) * pi)
			end, time + 0.12, { lag = 0.16 + 0.03 * n, w = 1 + 0.3 * n })
			X.line(L, a, b, 0.05, 0.4 + 0.12 * n, 0.22, { grow = true })
			if h then
				h.at = if (I.caster() - a).Magnitude < 6 then b else a
			end
			G.sound("volt.zap", a, 0.5 + 0.08 * n, 0.9 + 0.1 * n)
		end,
		turn = function(d, I)
			local h = T.held(d, "post")
			if h then
				h.hit = h.t
			end
			blow(I, I.at, 2, { ground = false, quiet = true })
			hoop(I, I.at, UP, 3.4 + 0.5 * (d.k or 0), 0.26)
			G.sound("bell.hit", I.at, 0.7, 1.2 + 0.08 * (d.k or 0))
		end,
		here = function(d, I)
			closing(d, I, "catch", I.at, 5.5, 1.6, 0.42, true)
			G.sound("ab.ui.ready", I.at, 0.5, 1.3)
		end,
		caught = function(d, I)
			T.drop(d.n, "catch", 0.05)
			local k = d.k or 1
			hoop(I, I.at, G.look(d, I), 4 + 0.5 * k, 0.26)
			X.sparks(P(I), I.at + UP * 0.6, 3 + k, { n = 8 })
			G.act(d, I, if k % 2 == 0 then "cross" else "slash", 0.35, 0.06)
			G.sound("metal.clang", I.at, 0.8, 1 + 0.1 * k)
		end,
		burst = function(d, I)
			T.drop(d.n, "catch", 0.05)
			T.drop(d.n, "spark", 0.05)
			local k = d.k or 0
			local g = I.ground(I.at)
			local L = P(I)
			blow(I, g + UP * 1.5, if k >= 4 then 5 else 2, { R = I.radius * 0.7 })
			local n = 5 + k * 2
			for i = 0, n - 1 do
				local w = round(i / n * 2 * pi)
				X.line(L, g + w + UP * 1.5, g + w * I.radius + UP * (1 + i % 3), 1.1, 0.05, 0.36, { grow = true, linger = true })
			end
			G.sound("ab.boom", g, 0.4 + 0.12 * k, 1.2)
			if k >= 4 then
				G.shake(g, 0.4, I.me)
			end
		end,
		gone = function(d, _I)
			T.drop(d.n, "post", 0.25)
		end,
	}

	-- ══ what they did to you ══
	-- somebody stands at your shoulder and watches; what they saw, they do
	local LEARNT = { "scythe", "hammer", "bow" }
	ON.copycat = {
		watch = function(d, I)
			local life = (d.left or 6) + 0.8
			local s = G.figure(I, life)
			local arm = {}
			for i, kind in LEARNT do
				arm[i] = G.make(I, kind, life)
			end
			local h = T.stand(d, "other", G.parts(s, arm[1], arm[2], arm[3]), life, function(h_, _dt, t)
				if h_.go then
					return
				end
				local me, look = I.caster(), G.look(d, I)
				local k = h_.k
				local p = me + side(look) * 2.7 - look * 1.6 + UP * (0.5 + 0.15 * sin(t * 3) - 3 * (1 - out(t / 0.2)))
				-- (a look from side to side, until it has seen something)
				G.pose(s, p, look, { turn = if k then 0 else 0.3 * sin(t * 2), arm = if k then 2.4 else 0.4, both = k == 2 })
				local hand, point = G.handOf(s)
				for i = 1, 3 do
					if i == k then
						local up = out((t - h_.t1) / 0.14)
						G.set(arm[i], lie(hand, (UP - look * 0.25).Unit, look), (if i == 3 then 5 else 5.6) * up)
					else
						G.set(arm[i], F(me - UP * 60), 0.1)
					end
				end
				local _ = point
				for _, q in s.parts do
					q.Transparency = if k then 0.05 else 0.4
				end
			end)
			h.arm, h.fig = arm, s
			G.act(d, I, "castQ", 0.4, 0.15)
			G.sound("void.whisper", I.at, 0.7, 1)
		end,
		learn = function(d, I)
			local h = T.held(d, "other")
			if h then
				h.k, h.t1 = d.k or 1, h.t
				for _, q in h.fig.parts do
					q.Color = GOLD
				end
			end
			local L = P(I)
			X.line(L, I.to + UP, I.at + UP * 1.5, 0.05, 0.9, 0.24, { grow = true, bend = UP * 2 })
			hoop(I, I.at, UP, 5, 0.3)
			G.sound("metal.clang", I.at, 0.8, 0.9)
			G.sound("ab.ui.ready", I.at, 0.8, 1)
		end,
		give = function(d, I)
			local L = P(I)
			local time = d.time or 0.2
			local k = d.k or 1
			local h = T.held(d, "other")
			local s = h and h.fig or G.figure(I, 1.2)
			local arm = G.make(I, LEARNT[k], 1.2)
			if h then
				h.go = true
				for i = 1, 3 do
					G.set(h.arm[i], F(I.at - UP * 60), 0.1)
				end
				h.untilT = os.clock() + 0.75
			end
			local r = side(I.dir)
			local from = I.at + r * 2.4
			local g = I.ground(I.to)
			T.stand(d, "hand", if h then arm.parts else G.parts(s, arm), 0.8, function(_h, _dt, t)
				local gone = clamp((t - 0.46) / 0.25, 0, 1)
				for _, q in s.parts do
					q.Transparency = 0.05 + 0.95 * gone
				end
				if k == 1 then
					-- (past you, and round)
					local p = from:Lerp(I.at + I.dir * 5 + r, out(t / time))
					local a = 1.9 - 3.4 * out(clamp((t - time * 0.4) / (time * 0.9), 0, 1))
					G.pose(s, p, T.turn(I.dir, a * 0.4), { lean = 0.3, arm = 1.5, step = 0.7 })
					local tip = T.turn(I.dir, a)
					G.set(arm, lie(p + tip * 1.4 + UP * 0.3, tip, -side(tip)), 10 * (1 - gone))
				elseif k == 2 then
					-- (up, and down on the place)
					local u = clamp(t / time, 0, 1)
					local p = from:Lerp(g + UP * 3 - I.dir * 6, u) + UP * 7 * sin(u * pi)
					local a = 1.9 * (1 - into(u))
					G.pose(s, p, I.dir, { lean = 0.5 * u, arm = 1.4 + a, both = true, step = 0.5 })
					G.set(arm, lie(p + I.dir * 1 + UP * 0.6, (I.dir * cos(a) + UP * (sin(a) - 0.35 * u)).Unit, -UP), 10.5 * (1 - gone))
				else
					G.pose(s, from + I.dir * 1.5, I.dir, { arm = 1.55, step = 0.6 })
					G.set(arm, lie(from + I.dir * 3 - UP * 2.4, UP, I.dir), 7 * (1 - gone))
				end
			end)
			G.act(d, I, "gust", 0.4, time)
			if k == 3 then
				Watch.after(time * 0.6, function()
					-- (one great arrow)
					local s2 = G.make(I, "spear", 0.8)
					local a, b = from + I.dir * 4, I.to + I.dir * 4
					T.stand(d, "arrow", s2.parts, 0.5, function(_h, _dt, t)
						local u = clamp(t / 0.16, 0, 1)
						G.set(s2, lie(a:Lerp(b, u) - I.dir * 8, I.dir, UP), 8 * (1 - clamp((t - 0.26) / 0.2, 0, 1)))
					end)
					X.line(L, a, b, 0.05, 1.6, 0.34, { grow = true, linger = true })
					for i = 1, 3 do
						hoop(I, a:Lerp(b, i * 0.25), I.dir, 6 - i, 0.3, i * 0.03)
					end
					G.sound("thrown.whoosh", a, 1, 0.8)
					G.sound("thrust.hit", b, 0.8, 0.8)
				end)
			end
			Watch.after(time, function()
				if k == 1 then
					K.crescent(CFrame.lookAt(I.at + I.dir * 3, I.at + I.dir * 9), 12, I.pal.core, 0.36, 12, 2)
					X.dust(L, I.ground(I.at) + I.dir * 7, 6, { n = 6 })
					G.sound("blade.hit", I.at, 1, 0.75)
				elseif k == 2 then
					blow(I, g, 5, { R = I.radius * 0.8, spikes = "stone" })
					K.debrisAt(I, g, 8)
					G.sound("ab.slam", g, 1, 0.75)
					G.shake(g, 0.45, I.me)
				end
			end)
			G.sound("heavy.whoosh", I.at, 1, 0.8)
		end,
	}

	-- ══ what stands behind them ══
	ON.giant = {
		up = function(d, I)
			local L = P(I)
			local life = (d.left or 7) + 1.2
			local body = G.make(I, "torso", life)
			local arms = { G.make(I, "limb", life), G.make(I, "limb", life) }
			local TALL = 15
			local home = I.to + I.dir * 9
			local h
			h = T.stand(d, "giant", G.parts(body, arms[1], arms[2]), life, function(h_, dt, t)
				-- (always on the far side of what you fight, so you see it over their heads)
				local want = (h_.aim or I.to) + I.dir * (8.5 + G.bulk(G.foe(h_.aim or I.to, 6)))
				h_.at = if h_.at then h_.at:Lerp(want, min(1, dt * 5)) else home
				local g = I.ground(h_.at)
				local up = out(clamp((t - 0.05) / 0.4, 0, 1))
				local lean = 0.12 + 0.05 * sin(t * 1.6)
				local face = -I.dir
				local drop = 0
				if h_.fall then
					local u = into(clamp((t - h_.fall) / (h_.fallT or 0.45), 0, 1))
					lean += 1.35 * u
					drop = clamp((t - h_.fall - (h_.fallT or 0.45) - 0.35) / 0.4, 0, 1)
				elseif h_.hit then
					lean += 0.34 * sin(clamp((t - h_.hit) / 0.6, 0, 1) * pi)
				end
				local spine = (UP * cos(lean) + face * sin(lean)).Unit
				local hips = g - UP * (TALL * 1.05 * (1 - up) + 2.2 + drop * 12)
				G.set(body, lie(hips, spine, (face * cos(lean) - UP * sin(lean)).Unit), TALL)
				local r = side(face)
				for i = 1, 2 do
					local x = if i == 1 then 1 else -1
					local root = hips + spine * TALL * 0.48 + r * x * TALL * 0.37
					local a = -0.25 + 0.08 * sin(t * 1.6 + i) -- (hangs)
					if h_.fall then
						a = 2.2
					elseif h_.hit and h_.arm == i then
						-- (up, and down on it)
						local q = (t - h_.hit) / (h_.time or 0.32)
						a = if q < 0.55 then -0.25 + 3 * out(q / 0.55) elseif q < 1 then 2.75 - 1.6 * into((q - 0.55) / 0.45) else 1.15 - 1.4 * clamp((q - 1.5) / 1.2, 0, 1)
					end
					local way = (-spine * cos(a) + face * sin(a) + r * x * 0.16).Unit
					G.set(arms[i], lie(root, way, face), TALL * 0.62)
				end
			end)
			h.aim = I.to
			h.arm = 2
			local g = I.ground(home)
			X.dust(L, g, 8, { n = 9 })
			K.debrisAt(I, g, 9)
			X.ring(L, g, 9)
			G.act(d, I, "castT", 0.6, 0.3)
			G.sound("earth.rumble", g, 1, 0.8)
			G.sound("earth.burst", g, 0.8, 0.8)
			G.shake(g, 0.25, I.me)
		end,
		fist = function(d, I)
			local h = T.held(d, "giant")
			local time = d.time or 0.32
			if h then
				h.hit, h.time, h.aim = h.t, time, I.at
				h.arm = 3 - (h.arm or 2)
			end
			-- (the hand itself, as large as the foe, comes down on it)
			local s = G.make(I, "fist", 1)
			local g = I.ground(I.at)
			T.stand(d, "hand" .. (d.k or 0) % 2, s.parts, time + 0.36, function(_h, _dt, t)
				local u = into(clamp((t - time * 0.45) / (time * 0.55), 0, 1))
				local gone = clamp((t - time - 0.14) / 0.2, 0, 1)
				local size = 4.6 * out(t / (time * 0.5)) * (1 - gone)
				G.set(s, CFrame.lookAt(g + UP * (2 + 13 * (1 - u)) + I.dir * 5 * (1 - u), g + UP * (13 * (1 - u) - 4), -I.dir), max(0.1, size))
			end)
			Watch.after(time, function()
				blow(I, g, 3, { R = I.radius * 0.7 })
				X.dust(P(I), g, I.radius, { n = 6 })
				G.sound("heavy.hit", g, 0.9, 0.75)
				G.shake(g, 0.15, I.me)
			end)
		end,
		fall = function(d, I)
			local h = T.held(d, "giant")
			local time = d.time or 0.45
			local g = I.ground(I.at)
			if h then
				h.aim, h.fall, h.fallT = I.at, h.t, time
				h.untilT = os.clock() + time + 0.9
			end
			closing(d, I, "when", g, I.radius + 4, I.radius, time)
			G.act(d, I, "slam", 0.55, time)
			G.sound("wind.suck", g, 0.9, 0.7)
			Watch.after(time, function()
				blow(I, g, 5, { R = I.radius * 0.9, spikes = "stone" })
				K.debrisAt(I, g, 12)
				X.dust(P(I), g, I.radius * 1.2, { n = 12 })
				G.sound("ab.boom", g, 1, 0.8)
				G.sound("earth.quake", g, 0.9, 1)
				G.shake(g, 0.6, I.me)
			end)
		end,
		-- (leap) out of the floor under them, over, and in again
		rise = function(d, I)
			local L = P(I)
			local time = d.time or 0.42
			local g = I.ground(I.at)
			local key = "beast" .. (d.k or 1)
			closing(d, I, "when" .. (d.k or 1), g, I.radius + 2, I.radius * 0.6, time)
			-- (the floor swells first)
			for i = 0, 5 do
				local q = g + round(i * 1.05) * I.radius * 0.5
				X.line(L, q, q + UP * 1.6, 0.9, 0.1, time, { grow = true })
			end
			G.sound("earth.rumble", g, 0.8, 1.2)
			G.act(d, I, "castE", 0.4, 0.2)
			local s = G.make(I, "whale", time + 1.4)
			local LONG = 13 + 1.5 * (d.k or 1)
			local r = side(I.dir)
			T.stand(d, key, s.parts, time + 1.05, function(_h, _dt, t)
				-- (its nose goes first; the body follows the same bow)
				local u = clamp((t - time + 0.1) / 1.05, 0, 1)
				local function at(k: number): Vector3
					local a = k * pi
					return g - I.dir * 7 + I.dir * (1 - cos(a)) * 7.5 + UP * (sin(a) * 15 - 5)
				end
				local nose = at(clamp(u * 1.25, 0, 1.12))
				local tail = at(clamp(u * 1.25 - 0.24, 0, 1.1))
				local way = if (nose - tail).Magnitude > 0.3 then (nose - tail).Unit else UP
				local belly = way:Cross(r)
				if u <= 0 or u >= 1 then
					G.set(s, F(g - UP * 60), 1)
				else
					G.set(s, lie(nose - way * LONG, way, if belly.Magnitude > 0.1 then belly.Unit else I.dir), LONG)
				end
			end)
			Watch.after(time, function()
				blow(I, g, 4, { R = I.radius * 0.8, spikes = "stone" })
				K.debrisAt(I, g, 8)
				X.dust(L, g, I.radius, { n = 8 })
				G.sound("earth.burst", g, 1, 0.9)
				G.sound("beast.attack", g, 0.7, 0.7)
				G.shake(g, 0.4, I.me)
				-- (and where it goes in again)
				Watch.after(0.62, function()
					local e = g + I.dir * 8
					blow(I, e, 2, { R = 4 })
					X.dust(L, e, 5, { n = 6 })
					G.sound("earth.crack", e, 0.7, 0.9)
				end)
			end)
		end,
	}

	-- ══ three corners, and you are one ══
	local wire = ON.thread
	wire.peg = function(d, I)
		local L = P(I)
		local g = I.ground(I.at)
		local life = d.left or 8
		local time = d.time or 0.16
		local s = G.make(I, "nail", life)
		T.stand(d, "peg" .. (d.k or 1), s.parts, life, function(_h, _dt, t)
			local u = into(clamp(t / time, 0, 1))
			G.set(s, lie(g + UP * (-1.2 + 14 * (1 - u)) - I.dir * 4 * (1 - u), UP, I.dir), 5.4)
		end)
		Watch.after(time, function()
			blow(I, g, 2, { R = 3 })
			G.sound("thrust.hit", g, 0.9, 0.9)
		end)
		local h = T.held(d, "loop")
		if h then
			h.pegs[#h.pegs + 1] = g
		else
			local parts = bars(I, 9, 0.16, I.pal.core, life + 1, 0.1)
			h = T.stand(d, "loop", parts, life, function(h_, _dt, t)
				local me = I.ground(I.caster())
				local a, b = h_.pegs[1], h_.pegs[2]
				local mid = h_.mid
				local k = if mid then into(clamp((t - h_.t1) / 0.2, 0, 1)) else 0
				local corners = if b then { a, b, h_.me or me } else { a, h_.me or me }
				local n = 0
				for i = 1, 3 do
					local p, q = corners[i], corners[i % #corners + 1]
					for j = 1, 3 do
						n += 1
						if p and q and (b or i == 1) then
							local up = UP * (0.7 + 1.5 * (j - 1) + 0.12 * sin(t * 20 + j))
							local p1, q1 = p + up, q + up
							if mid then
								-- (all three draw in to one point)
								p1, q1 = p1:Lerp(mid + up * 0.6, k), q1:Lerp(mid + up * 0.6, k)
							end
							T.layBar(h_.parts[n], p1, q1)
						else
							h_.parts[n].CFrame = F(me - UP * 60)
						end
					end
				end
			end)
			h.pegs = { g }
			G.act(d, I, "throw", 0.4, 0.1)
		end
		X.line(L, I.to + UP * 1.5, g + UP * 2, 0.05, 0.5, 0.2, { grow = true })
		G.sound("thrown.whoosh", I.to, 0.7, 1.4)
		G.sound("chain.clink", I.to, 0.5, 1.6)
	end
	wire.close = function(d, I)
		local L = P(I)
		local time = d.time or 0.2
		local h = T.held(d, "loop")
		if h then
			h.mid, h.t1, h.me = I.ground(I.at), h.t, I.ground(I.to)
			h.untilT = os.clock() + time + 0.12
		end
		T.drop(d.n, "peg1", 0.3)
		T.drop(d.n, "peg2", 0.3)
		G.act(d, I, "gust", 0.45, time)
		G.sound("chain.rattle", I.at, 0.8, 2)
		G.sound("wind.suck", I.at, 0.6, 1.4)
		Watch.after(time, function()
			local mid = I.at
			for i, m in I.targets do
				if i <= 6 then
					local w = Z.flatWay(mid, m)
					X.cut(L, m + UP * 0.6, side(w) + UP * 0.2, 5, 1.1, 0.34)
					X.cut(L, m - UP * 0.5, side(w) - UP * 0.25, 4, 0.8, 0.3, { t0 = 0.03 })
					blow(I, m, 2, { ground = false, quiet = i > 1 })
				end
			end
			blow(I, I.ground(mid) + UP * 1.5, if #I.targets > 0 then 4 else 2, { R = 5 })
			hoop(I, mid, UP, 6, 0.3)
			G.sound("blade.hit", mid, 1, 1)
			G.sound("ab.combo.shatter", mid, 0.6, 1.2)
			G.shake(mid, 0.3, I.me)
		end)
	end
end
