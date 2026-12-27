--[[
	PLAYS OF BLADE AND BODY, DRAWN, the second part (BitLeveling, ORIGINAL): slabs, posts and chains, called
	blades, rings that shut, things you kick, things you catch. client/PlayFxBlades installs it with its own
	tools: K, T (client/PlayFx's), G (client/PlayFxBladesKit) and Z (blow, hoop, furrow, lie, side, smack,
	miss, P, flatWay: client/PlayFxBlades).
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
	local GOLD = Color3.fromRGB(255, 208, 96) -- art: gold light of a held blow
	local function round(a: number): Vector3
		return V(cos(a), 0, sin(a))
	end
	-- strokes of light that a drawing lays anew every frame
	local function bars(I: any, n: number, w: number, color: Color3, life: number, tr: number?): { BasePart }
		local t = {}
		for _ = 1, n do
			table.insert(t, T.bar(I.at, I.at + UP, w, color, life, Enum.Material.Neon, tr or 0.05))
		end
		return t
	end
	-- a ring on the floor out of `n` of them
	local function layRing(parts: { BasePart }, from: number, n: number, c: Vector3, r: number, turned: number, full: number?)
		for i = 1, n do
			local a, b = (i - 1) / n * 2 * pi + turned, (i - 1 + (full or 0.6)) / n * 2 * pi + turned
			T.layBar(parts[from + i], c + round(a) * r + UP * 0.05, c + round(b) * r + UP * 0.05)
		end
	end
	Z.bars, Z.layRing, Z.round, Z.GOLD = bars, layRing, round, GOLD
	-- a low wall of air runs out over the floor: plates side by side, leaning the way they go, a lit line
	-- along their tops
	local function airWall(d: any, I: any, key: string, at: Vector3, from: number, to: number, time: number, tall: number)
		local L = P(I)
		local n = if L.low then 10 else 18
		local parts = {}
		for i = 1, n do
			table.insert(parts, K.part({ Name = "Shard", Shape = Enum.PartType.Wedge, Size = V(1, 0.1, 0.4), CFrame = F(at), Color = if i % 2 == 0 then I.pal.glow else I.pal.glow:Lerp(I.pal.core, 0.45), Material = Enum.Material.SmoothPlastic, Transparency = 1 }, time + 0.5))
		end
		for _, p in bars(I, n, 0.34, I.pal.core, time + 0.5, 0.1) do
			table.insert(parts, p)
		end
		T.stand(d, key, parts, time + 0.24, function(h, _dt, t)
			local k = clamp(t / time, 0, 1)
			local r = from + (to - from) * out(k)
			local gone = into(clamp((t - time * 0.75) / (time * 0.25 + 0.2), 0, 1))
			local up = tall * min(1, 0.35 + t / 0.07) * (1 - 0.35 * k) * (1 - gone)
			local wide = 2 * pi * r / n * 0.94
			for i = 1, n do
				local w = round(i / n * 2 * pi)
				local p = h.parts[i]
				p.Size = V(wide, max(0.05, up), max(0.05, up * 0.42))
				p.CFrame = CFrame.lookAt(at + w * r, at + w * (r + 9)) * A(-0.2, 0, 0) * F(0, up * 0.5, 0)
				p.Transparency = 0.3 + 0.6 * gone
				local a, b = at + round((i - 0.47) / n * 2 * pi) * (r + 0.1) + UP * up * 0.98, at + round((i + 0.47) / n * 2 * pi) * (r + 0.1) + UP * up * 0.98
				T.layBar(h.parts[n + i], a, b)
			end
		end)
	end
	Z.airWall = airWall
	-- something heavy comes down on the floor
	local function thud(I: any, at: Vector3, r: number, weight: number)
		blow(I, at, weight, { R = r * 0.7 })
		X.dust(P(I), at, r, { n = 6 })
		G.sound("blunt.hit", at, 0.7, 0.75)
	end
	Z.thud = thud

	-- ══ a slab, one end down, the other up ══
	-- (the stone it tips over)
	local function ridge(at: Vector3, dir: Vector3, w: number, h: number, life: number): any
		local s: any = { parts = {} }
		local c = X.floorColor(at)
		for _, x in { -1, 1 } do
			local mid = at + dir * x * h * 0.45 + UP * h / 2
			table.insert(s.parts, K.part({ Name = "Ridge", Shape = Enum.PartType.Wedge, Size = V(w, h, h * 0.9), CFrame = CFrame.lookAt(mid, mid + dir * x * 9), Color = c:Lerp(Color3.new(0, 0, 0), if x > 0 then 0.25 else 0.1), Material = Enum.Material.Slate }, life))
		end
		return s
	end
	ON.seesaw = {
		stamp = function(d, I)
			local L = P(I)
			local len, wide = (d.radius or 14) + 3, d.width or 9
			local time = d.time or 0.2
			local g = I.ground(I.at)
			local mid = g + I.dir * (len * 0.5 - 2.2)
			local pivot = g + I.dir * (len * 0.36 - 2.2)
			local s = G.slab(I, mid, len, wide * 0.92, 2)
			local r = ridge(pivot, I.dir, wide * 0.7, 1.7, 1.8)
			pivot += UP * 1.5
			-- (it tips about the ridge: your end down, theirs up, and it falls back and sinks)
			local list = G.parts(s, r)
			T.stand(d, "slab", list, 1.4, function(_h, _dt, t)
				local k = into(clamp(t / time, 0, 1))
				local fall = clamp((t - time - 0.22) / 0.3, 0, 1)
				local a = -0.09 + (0.66 * k - 0.5 * into(fall)) * (1 + 0.12 * sin(clamp((t - time) / 0.2, 0, 1) * pi))
				local gone = clamp((t - 1) / 0.35, 0, 1)
				G.set(s, CFrame.lookAt(pivot, pivot + I.dir) * A(a, 0, 0) * F(0, 0.2 - gone * 3, -len * 0.14), 1)
				for _, p in r.parts do
					p.Transparency = gone
				end
			end)
			G.act(d, I, "smash", 0.55, time)
			G.sound("heavy.whoosh", I.at, 0.7, 0.7)
			Watch.after(time, function()
				blow(I, g + I.dir * 0.5, 3, { R = 5 })
				X.dust(L, g + I.dir * len * 0.8, 6, { n = 8 })
				for i = -2, 2 do
					-- (the air that goes up with them)
					local a = g + I.dir * len * 0.62 + side(I.dir) * i * wide * 0.2
					X.line(L, a, a + UP * (9 + (i % 2) * 4) - I.dir * 5, 0.9, 0.05, 0.42, { grow = true, linger = true })
				end
				G.sound("earth.crack", g, 1, 0.75)
				G.sound("ab.launch", g, 0.8, 0.9)
				G.shake(g, 0.35, I.me)
			end)
		end,
		over = function(_d, I)
			-- (over your head: the way they go, drawn once)
			local L = P(I)
			for i, m in I.targets do
				if i > 5 then
					break
				end
				local a = V(m.X, I.at.Y, m.Z)
				local b = I.at - I.dir * (9 + i % 3)
				X.tail(L, function(t: number): Vector3
					local k = clamp(t / 0.7, 0, 1)
					return a:Lerp(b, k) + UP * sin(k * pi) * 13
				end, 0.7, { lag = 0.24, w = 1.1 })
			end
			G.sound("wind.burst", I.at, 0.6, 1.2)
		end,
		land = function(d, I)
			if d.form == "self" then
				blow(I, I.at, 4, { R = I.radius * 0.8, spikes = "stone" })
				K.debrisAt(I, I.at, 9)
				X.dust(P(I), I.at, I.radius, { n = 10 })
				G.sound("earth.quake", I.at, 1, 0.85)
				G.sound("ab.slam", I.at, 1, 0.9)
				G.shake(I.at, 0.5, I.me)
				return
			end
			thud(I, I.at, 5, 3)
			G.sound("earth.crack", I.at, 0.6, 1)
		end,
		-- (self) you stand on one end and bring a hammer as big as a cart down on the other
		perch = function(d, I)
			local time = d.time or 0.24
			local g = I.ground(I.at)
			local len, wide = d.radius or 13, d.width or 6
			local pivot = g - I.dir * len * 0.32
			local s = G.slab(I, pivot, len, wide, 1.8)
			local r = ridge(pivot, I.dir, wide * 0.8, 1.6, 1.8)
			local far = g - I.dir * len * 0.78
			local ham = G.make(I, "hammer", 1.6)
			pivot += UP * 1.4
			T.stand(d, "slab", G.parts(s, r, ham), 1.1, function(_h, _dt, t)
				local k = into(clamp(t / time, 0, 1))
				local gone = clamp((t - time - 0.4) / 0.3, 0, 1)
				local a = if t < time then -0.16 else -0.16 + 0.62 * out((t - time) / 0.1)
				G.set(s, CFrame.lookAt(pivot, pivot + I.dir) * A(a, 0, 0) * F(0, 0.2 - gone * 3, 0), 1)
				-- (over your head and down behind you)
				local swing = 1.9 - 2.1 * k
				local tip = -I.dir * cos(swing) + UP * sin(swing)
				G.set(ham, lie(far + I.dir * 8.4 + UP * 2.4, tip, -I.dir * sin(swing) - UP * cos(swing)), 10.5 * (1 - gone))
				for _, p in r.parts do
					p.Transparency = gone
				end
			end)
			G.act(d, I, "castE", 0.4, 0.2)
			G.sound("heavy.whoosh", far, 1, 0.55)
			Watch.after(time, function()
				blow(I, far, 4, { R = 6 })
				K.debrisAt(I, far, 7)
				G.sound("heavy.hit", far, 1, 0.7)
				G.sound("earth.crack", far, 1, 0.8)
				G.shake(far, 0.4, I.me)
			end)
		end,
		thrown = function(d, I)
			local L = P(I)
			local g = I.ground(I.at)
			for i = 0, 5 do
				local a = i / 6 * 2 * pi
				X.line(L, g + round(a) * 2, g + round(a) * 1.2 + UP * (12 + i % 3 * 3) + I.dir * 6, 0.9, 0.05, 0.42, { grow = true, fold = true })
			end
			G.dodge(d, I.dir, "airdash")
			G.sound("ab.launch", I.at, 1, 0.9)
			-- (where you would drop: under you, all the way)
			local n = 12
			local time = d.time or 0.95
			local parts = bars(I, n + 4, 0.34, I.pal.core, time + 0.4)
			local r = (I.def.radius or 9) * 0.9
			T.stand(d, "spot", parts, time + 0.1, function(h, _dt, t)
				local c = I.ground(I.caster())
				local k = out(t / 0.2)
				layRing(h.parts, 0, n, c, r * k, t * 2)
				for i = 1, 4 do
					local w = round(i / 4 * 2 * pi + pi / 4 + t)
					T.layBar(h.parts[n + i], c + w * r * 1.2 * k + UP * 0.06, c + w * r * 0.7 * k + UP * 0.06)
				end
			end)
		end,
		drop = function(d, I)
			local L = P(I)
			T.drop(d.n, "spot", 0.12)
			G.act(d, I, "slam", 0.5, 0.17, 0)
			-- (a comet's tail, not a pillar: you are what comes down)
			X.line(L, I.at + UP * 2, I.to, 0.15, 1.5, 0.3, { grow = true })
			for i = 0, 3 do
				local w = round(i / 4 * 2 * pi) * 1.8
				X.line(L, I.at + w + UP * 3, I.to + w * 0.5, 0.05, 0.4, 0.26, { grow = true })
			end
			G.sound("ab.aerial", I.at, 0.9, 0.8)
		end,
	}

	-- ══ whirled round ══
	ON.maypole = {
		hook = function(d, I)
			local L = P(I)
			local life = (d.left or 3) + 0.4
			local post = d.form == "post"
			local chains, all, who = {}, {}, {}
			for i, m in I.targets do
				if i > (if L.low then 4 else 6) then
					break
				end
				local c = G.chain(I, if L.low then 5 else 8, life)
				table.insert(chains, c)
				table.insert(who, { m = G.foe(m, 6), at = m })
				for _, p in c.parts do
					table.insert(all, p)
				end
			end
			local pole = nil
			if post then
				pole = G.make(I, "post", life)
				for _, p in pole.parts do
					table.insert(all, p)
				end
			end
			-- (one broad stroke over the floor that runs round with them, its head bright, its tail thin)
			local n = 14
			local first = #all
			for i = 1, n do
				table.insert(all, T.bar(I.at, I.at + UP, 0.8 - i * 0.045, I.pal.core:Lerp(I.pal.glow, i / n), life, Enum.Material.Neon, 0.05 + i * 0.05))
			end
			local turned, w = 0, 2.4
			local h = T.stand(d, "chains", all, life, function(h_, dt, t)
				w = min(h_.full or (if post then 7 else 10), w + (if post then 2.4 else 10) * dt + (h_.push or 0))
				h_.push = 0
				turned += w * dt
				local me = if post then I.at else I.caster()
				local g = I.ground(me)
				local hand = if post then g + UP * 6.4 else me + UP * 0.4
				for i, c in chains do
					local x = who[i]
					x.at = if x.m then G.at(x.m, x.at) else x.at
					G.layChain(c, hand, hand:Lerp(x.at, min(1, t / 0.12)), 0.35, 1.1)
				end
				if pole then
					G.set(pole, F(g - UP * 7 * (1 - out(t / 0.16))) * A(0, -turned, 0), 8)
				end
				for i = 1, n do
					local a = turned - i / n * 3.6
					local b = a - 3.6 / n * 1.04
					local r = 8.6
					T.layBar(h_.parts[first + i], g + round(a) * r + UP * 0.5, g + round(b) * r + UP * 0.5)
				end
				h_.wait = (h_.wait or 0) - dt
				if h_.wait <= 0 then
					h_.wait = 0.16
					local a = turned
					X.dust(L, g + round(a) * 8, 3, { n = 2 })
					X.line(L, g + round(a) * 8 + UP * 2.4, g + round(a - 1.2) * 8.4 + UP * 2.4, 0.9, 0.05, 0.3, { bend = round(a - 0.6) * 2.4 })
					if not post and I.me then
						G.sound("chain.rattle", me, 0.35, 0.9 + w * 0.05)
					end
				end
			end)
			h.chains = chains
			if not post then
				G.act(d, I, "spin", 0.7, 0.2)
			else
				G.act(d, I, "slam", 0.5, 0.2)
				blow(I, I.ground(I.at), 3, { R = 5 })
				G.sound("heavy.hit", I.at, 0.9, 0.7)
			end
			G.sound("chain.clink", I.at, 1, 0.9)
			G.sound("chain.rattle", I.at, 0.9, 0.8)
		end,
		bump = function(_d, I)
			blow(I, I.at, 2, {})
			G.sound("blunt.hit", I.at, 0.8, 1)
			G.sound("chain.clink", I.at, 0.6, 1.2)
		end,
		spur = function(d, I)
			local h = T.held(d, "chains")
			if h then
				h.push, h.full = 3, 13
			end
			local g = I.ground(I.at)
			hoop(I, g + UP * 4, UP, 7, 0.34)
			X.sparks(P(I), g + UP * 4, 4, { n = 10 })
			G.sound("metal.clang", I.at, 0.9, 0.9)
		end,
		let = function(d, I)
			local L = P(I)
			local h = T.held(d, "chains")
			if h then
				-- (the links come apart and fly on after them)
				h.step = nil
				h.untilT = os.clock() + 0.45
				for i, p in h.parts do
					if p.Name ~= "Bar" then
						K.tween(p, 0.4, { CFrame = (p.CFrame + I.dir * (i % 5) * (if d.k == 1 then 1.6 else 0) - UP * (1 + i % 3)) * A(i, i * 0.6, 0), Transparency = 1 })
					else
						K.tween(p, 0.2, { Transparency = 1 })
					end
				end
			end
			if d.k == 1 then
				G.act(d, I, "sweep", 0.45, 0.06)
				K.crescent(CFrame.lookAt(I.at, I.at + I.dir), 9, I.pal.core, 0.32, 8, 1.1)
				hoop(I, I.at + I.dir * 4, I.dir, 7, 0.34)
				for i = -2, 2 do
					X.line(L, I.at + T.turn(I.dir, i * 0.2) * 4, I.at + T.turn(I.dir, i * 0.1) * 19, 1, 0.05, 0.36, { grow = true, linger = true })
				end
				G.sound("heavy.whoosh", I.at, 1, 0.8)
			end
			G.sound("chain.rattle", I.at, 1, 1.3)
		end,
		land = function(_d, I)
			thud(I, I.at, 4.5, 2)
		end,
	}

	-- ══ blades that come back when they're called ══
	ON.callback = {
		throw = function(d, I)
			local L = P(I)
			local life = (d.left or 5) + 0.5
			local n = #I.targets
			local kind = if d.form == "one" then G.weaponOf(T.model(d), "sword") else "knife"
			if kind == "shield" or kind == "fist" then
				kind = "axe"
			end
			local size = if d.form == "one" then 8 elseif d.form == "ring" then 5.2 else 6.4
			local time = d.time or 0.2
			local all, set = {}, {}
			for _, e in I.targets do
				local s = G.make(I, kind, life)
				table.insert(set, { s = s, e = e, way = Z.flatWay(I.at, e) })
				for _, p in s.parts do
					table.insert(all, p)
				end
			end
			-- (a thread of light from each to you: that is the way it will come)
			local first = #all
			for _, p in bars(I, n, 0.36, I.pal.glow, life, 0.2) do
				table.insert(all, p)
			end
			-- (and a lit edge along it, so it shows on a pale floor as well)
			for _, p in bars(I, n, 0.14, I.pal.core, life, 0) do
				table.insert(all, p)
			end
			local h = T.stand(d, "blades", all, life, function(h_, _dt, t)
				local me = I.caster()
				local here = I.ground(me)
				for i, x in set do
					local g = I.ground(x.e)
					local u = clamp(t / time, 0, 1)
					if h_.home then
						local v = into((t - h_.home) / 0.22)
						local a = g + UP * size * 0.5
						local at = a:Lerp(me, min(1, v))
						local way = me - a
						way = if way.Magnitude > 0.5 then way.Unit else UP
						-- (point first)
						G.set(x.s, lie(at - way * size * 0.4, way, side(V(way.X, 0, way.Z) + V(1e-3, 0, 0))) * A(0, v * 9, 0), size * (1 - clamp((v - 0.85) / 0.15, 0, 1)))
					elseif u < 1 then
						local at = (I.at + UP * 0.3):Lerp(g + UP * 1.5, u)
						G.set(x.s, lie(at, x.way, UP) * A(0, t * 40, 0), size)
					else
						-- (it stands in the floor, leaning the way it came, and rings a moment)
						local shiver = sin(t * 60) * 0.12 * math.exp(-(t - time) * 9)
						local tip = (-UP + x.way * 0.28 + side(x.way) * shiver).Unit
						G.set(x.s, lie(g - tip * size * 0.78, tip, side(x.way)), size)
					end
					local tip = if u < 1 then here:Lerp(g, u) else g
					local off = side(x.way) * 0.2
					T.layBar(h_.parts[first + i], here + UP * 0.08, tip + UP * 0.08)
					T.layBar(h_.parts[first + n + i], here + off + UP * 0.13, tip + off + UP * 0.13)
				end
			end)
			h.set = set
			G.act(d, I, if d.form == "ring" then "spin" else "throw", 0.45, 0.1)
			G.sound("thrown.whoosh", I.at, 0.9, if d.form == "one" then 0.75 else 1.1)
			Watch.after(time, function()
				for i, e in I.targets do
					local g = I.ground(e)
					blow(I, g, if d.form == "one" then 3 else 1, {})
					X.dust(L, g, 2.5, { n = 3 })
					if i <= 3 then
						G.sound("thrust.hit", g, 0.5, 1 + i * 0.07)
					end
				end
			end)
		end,
		call = function(d, I)
			local L = P(I)
			local h = T.held(d, "blades")
			if h then
				h.home = h.t
				h.untilT = os.clock() + 0.3
			end
			G.act(d, I, "gust", 0.4, 0.14)
			for i, e in I.targets do
				local a = I.ground(e) + UP * 2
				X.line(L, a, I.at, 0.06, if d.form == "one" then 2.4 else 1.2, 0.34, { grow = true, linger = true })
				furrow(I, a, I.at, 1.1, 0.03)
				if i <= 3 then
					G.sound("blade.swish", a, 0.7, 0.9 + i * 0.1)
				end
			end
			G.sound("blade.draw", I.at, 0.8, 1.2)
		end,
		caught = function(_d, I)
			hoop(I, I.at + UP * 0.5, UP, 5, 0.3)
			X.sparks(P(I), I.at + UP * 0.6, 4, { n = 12 })
			G.sound("metal.clang", I.at, 0.8, 1.2)
			G.sound("armor.rattle", I.at, 0.5, 1.2)
		end,
	}

	-- ══ a ring shuts ══
	-- nails as tall as a man up out of the floor all round, chains from each to the next (a duel: spears)
	ON.ringed = {
		shut = function(d, I)
			local L = P(I)
			local life = (d.left or 5) + 0.6
			local g = I.ground(I.at)
			local r = I.radius
			local duel = d.form == "duel"
			local n = clamp(math.floor(r * (if L.low then 0.5 else 0.8)), 6, 12)
			local posts, all = {}, {}
			local per = if L.low then 2 else 3
			for _ = 1, n do
				local s = G.make(I, if duel then "spear" else "nail", life)
				table.insert(posts, s)
				for _, p in s.parts do
					table.insert(all, p)
				end
			end
			local links = G.chain(I, n * per, life)
			for _, p in links.parts do
				table.insert(all, p)
			end
			local first = #all
			local m = 20
			for _, p in bars(I, m, 0.36, if duel then GOLD else I.pal.core, life, 0.15) do
				table.insert(all, p)
			end
			local tall = if duel then 8.5 else 6
			T.stand(d, "ring", all, life, function(h, _dt, t)
				local shutTo = if h.close then 1 - 0.72 * into(clamp((t - h.close) / 0.24, 0, 1)) else 1
				local gone = if h.close then clamp((t - h.close - 0.4) / 0.25, 0, 1) elseif h.open then clamp((t - h.open) / 0.35, 0, 1) else 0
				local rr = r * shutTo
				local tops = {}
				for i, s in posts do
					local a = i / n * 2 * pi
					local u = out((t - (i % 4) * 0.02) / 0.16)
					local base = g + round(a) * rr - UP * (tall * (1 - u) + gone * tall)
					local lean = (UP + round(a) * (if duel then 0.12 else -0.1)).Unit
					G.set(s, lie(base + UP * (if duel then tall * 0.1 else -0.6), lean, side(round(a))), tall)
					tops[i] = base + lean * tall * (if duel then 0.62 else 0.74)
				end
				for i = 1, n do
					local a, b = tops[i], tops[i % n + 1]
					local function at(u: number): Vector3
						return a:Lerp(b, u) - UP * sin(u * pi) * 1.1
					end
					for j = 1, per do
						local p = links.parts[(i - 1) * per + j]
						local p0, p1 = at((j - 1) / per), at(j / per)
						p.Size = V(0.62, 0.26, max(0.1, (p1 - p0).Magnitude) * 1.08)
						p.CFrame = CFrame.lookAt((p0 + p1) / 2, p1 + V(0, 1e-4, 0)) * A(0, 0, (j % 2) * pi / 2)
					end
				end
				layRing(h.parts, first, m, g, rr, -t * 0.7, 0.55)
				if gone > 0 then
					for i = 1, m do
						h.parts[first + i].Transparency = gone
					end
				end
			end)
			G.act(d, I, if duel then "castR" else "slam", 0.5, 0.15)
			X.dust(L, g, r * 0.9, { n = 10 })
			K.ring(g, 2, r, I.pal.glow, 0.4, 12, 0.5)
			G.sound("chain.rattle", g, 1, 0.75)
			G.sound("shield.bang", g, 0.8, 0.6)
			G.sound("earth.crack", g, 0.7, 0.9)
			if duel then
				G.sound("bell.hit", g, 0.8, 0.7)
			end
		end,
		felt = function(d, I)
			local L = P(I)
			-- (the blow runs along the chain to all of them)
			for i, m in I.targets do
				if i <= 6 and (m - I.at).Magnitude > 1.5 then
					X.line(L, I.at, m, 0.7, 0.2, 0.24, { grow = true, bend = UP * 1.4 })
					blow(I, m, 1, {})
				end
			end
			if d.form == "duel" then
				blow(I, I.at, 2, {})
				hoop(I, I.at, UP, 5, 0.26)
			end
			G.sound("chain.clink", I.at, 0.8, 0.9 + 0.05 * (d.k or 1))
		end,
		close = function(d, I)
			local h = T.held(d, "ring")
			if h then
				h.close = h.t
				h.untilT = os.clock() + 0.7
			end
			G.act(d, I, "slam", 0.5, 0.2)
			G.sound("chain.rattle", I.at, 1, 1.2)
			local g = I.ground(I.at)
			Watch.after(d.time or 0.24, function()
				blow(I, g, 4, { R = 7, spikes = "stone" })
				K.ring(g, I.radius * 0.8, 2, I.pal.core, 0.25, 12, 0.5)
				G.sound("metal.clang", g, 1, 0.6)
				G.sound("heavy.hit", g, 1, 0.7)
				G.shake(g, 0.45, I.me)
			end)
		end,
		won = function(d, I)
			local h = T.held(d, "ring")
			if h then
				h.open = h.t
			end
			hoop(I, I.ground(I.at) + UP * 3, UP, 12, 0.5)
			G.sound("bell.chime", I.at, 0.8, 1)
			G.sound("bell.hit", I.at, 0.7, 1.1)
		end,
		gone = function(d, I)
			local h = T.held(d, "ring")
			if h then
				h.open = h.open or h.t
				h.untilT = os.clock() + 0.4
			end
			G.sound("chain.rattle", I.at, 0.5, 0.8)
		end,
		miss = Z.miss,
	}

	-- ══ a thing stands up before you ══
	ON.kickable = {
		rise = function(d, I)
			local L = P(I)
			local life = (d.left or 8) + 0.8
			local g = I.ground(I.at)
			local form = d.form
			G.act(d, I, "slam", 0.5, 0.15)
			X.dust(L, g, 5, { n = 8 })
			K.debrisAt(I, g, 5)
			G.sound("earth.burst", g, 0.8, 1)
			if form == "slab" then
				local tall = 8.5
				local s = G.slab(I, g, tall, 6.4, life)
				local h = T.stand(d, "thing", s.parts, life, function(h_, _dt, t)
					local dir = h_.dir or I.dir
					if h_.go then
						-- (it goes edge over edge)
						local k = clamp((t - h_.go) / h_.time, 0, 1)
						local at = h_.from:Lerp(h_.to, k) + UP * (tall * 0.5 - 1.2)
						G.set(s, CFrame.lookAt(at, at + dir) * A(pi / 2 - k * pi * 2 * h_.turns, 0, 0) * F(0, 0.7, 0), 1)
						return
					end
					local u = out(t / 0.16)
					local fall = if h_.fall then into((t - h_.fall) / 0.35) * (pi / 2) else 0
					G.set(s, CFrame.lookAt(g, g + dir) * A(-fall, 0, 0) * F(0, tall * 0.5 * (2 * u - 1), 0) * A(pi / 2, 0, 0) * F(0, 0.7, 0), 1)
				end)
				h.tall = tall
				return
			end
			local bell = form == "bell"
			local s = G.make(I, if bell then "bell" else "crystal", life)
			local size = if bell then 7.5 else 8.5
			T.stand(d, "thing", s.parts, life, function(h_, _dt, t)
				local u = out(t / 0.18)
				local gone = if h_.fall then into((t - h_.fall) / 0.4) else 0
				local swing, shiver = 0, 0
				if h_.hit then
					local v = t - h_.hit
					swing = sin(v * 10 + 0.35) * (if bell then 0.5 else 0.3) * math.exp(-v * 1.7)
					shiver = sin(v * 70) * 0.07 * math.exp(-v * 5)
				end
				if bell then
					-- (it hangs a hand over the floor and swings from its top, away from the blow)
					local top = g + UP * (size * 1.12 * u - gone * size)
					local way = h_.way or I.dir
					local face = CFrame.lookAt(top, top + I.dir)
					local axis = UP:Cross(way)
					G.set(s, CFrame.new(top) * CFrame.fromAxisAngle(if axis.Magnitude > 0.1 then axis.Unit else side(I.dir), -swing) * face.Rotation * F(0, -size, 0), size * (1 + shiver))
				else
					G.set(s, F(g - UP * (size * (1 - u) + gone * size)) * A(swing * 0.3, 0.3, 0), size * (1 - (h_.lost or 0) * 0.16))
				end
			end)
			if bell then
				G.sound("bell.hit", g, 0.8, 0.7)
			else
				G.sound("frost.crackle", g, 0.8, 0.9)
			end
		end,
		shove = function(d, I)
			local h = T.held(d, "thing")
			local time = d.time or 0.4
			if h then
				h.go, h.time, h.dir = h.t, time, I.dir
				h.from, h.to = I.ground(I.at), I.ground(I.to)
				h.turns = max(1, math.floor((I.to - I.at).Magnitude / 16 + 0.5)) * 0.5
				h.untilT = os.clock() + time + 0.05
			end
			blow(I, I.at + UP, if d.k == 2 then 4 else 3, { dir = I.dir, along = true, ground = false })
			hoop(I, I.at + UP, I.dir, 7, 0.32)
			furrow(I, I.at, I.to, 5.4, 0.05)
			for i = -1, 1 do
				X.line(P(I), I.at + side(I.dir) * i * 2.6, I.to + side(I.dir) * i * 2.6, 0.05, 1, time + 0.1, { grow = true, linger = true })
			end
			G.sound("heavy.hit", I.at, 1, 0.8)
			G.sound("earth.scrape", I.at, 0.9, 1)
		end,
		["break"] = function(d, I)
			local g = I.ground(I.at)
			T.drop(d.n, "thing", 0.05)
			blow(I, g, if d.k == 1 then 4 else 3, { dir = I.dir, spikes = "stone" })
			K.debrisAt(I, g + UP * 2, 14)
			X.dust(P(I), g, 7, { n = 10 })
			G.sound("earth.burst", g, 1, 0.8)
			G.sound("earth.crack", g, 1, 0.9)
			G.shake(g, 0.35, false)
		end,
		ring = function(d, I)
			local L = P(I)
			local h = T.held(d, "thing")
			local g = I.ground(I.at)
			local me = I.caster()
			if h then
				h.hit = h.t
				h.way = Z.flatWay(me, g)
			end
			local c = g + UP * 4
			local r = I.radius
			airWall(d, I, "air" .. (d.k or 1), g, 2.6, r, 0.42, 3.2)
			-- (its own shape jumps off it twice, wider and thinner)
			for i = 0, 1 do
				local s = G.make(I, "bell", 0.5)
				T.stand(d, "echo" .. (d.k or 1) .. "_" .. i, s.parts, 0.36, function(_h, _dt, t)
					local k = clamp((t - i * 0.07) / 0.28, 0, 1)
					G.set(s, CFrame.lookAt(g + UP * 0.9, g + UP * 0.9 + I.dir), 7.5 * (1.04 + 0.42 * out(k)))
					for _, p in s.parts do
						p.Transparency = if t < i * 0.07 then 1 else 0.62 + 0.38 * k
					end
				end)
			end
			K.ring(g, 2, r, I.pal.glow, 0.45, 12, 0.5)
			X.sparks(L, c, 4, { n = 8 })
			G.sound("bell.ring", c, 1, 0.7 + 0.12 * (d.k or 1))
			G.sound("metal.clang", c, 0.5, 0.6)
		end,
		chip = function(d, I)
			local L = P(I)
			local h = T.held(d, "thing")
			if h then
				h.hit, h.lost = h.t, d.k
			end
			local c = I.ground(I.at) + UP * 5
			X.sparks(L, c, 4, { n = 10 })
			for i, m in I.targets do
				-- (a splinter as long as an arm)
				local s = G.make(I, "nail", 0.8)
				local a = c + round(i * 2.1) * 1.4
				local way = m - a
				local t1 = clamp(way.Magnitude / 80, 0.08, 0.4)
				T.stand(d, "chip" .. (d.k or 1) .. "_" .. i, s.parts, t1 + 0.35, function(_h, _dt, t)
					local k = clamp(t / t1, 0, 1)
					local dir = if way.Magnitude > 0.1 then way.Unit else UP
					G.set(s, lie(a:Lerp(m, k) + dir * 0.6, -dir, side(V(dir.X, 0, dir.Z) + V(1e-3, 0, 0))), 3.4 * (1 - clamp((t - t1 - 0.12) / 0.2, 0, 1)))
				end)
				X.line(L, a, m, 0.05, 0.7, t1 + 0.14, { grow = true })
				Watch.after(t1, function()
					blow(I, m, 2, {})
				end)
			end
			G.sound("frost.shatter", c, 0.8, 1 + 0.1 * (d.k or 1))
		end,
		burst = function(d, I)
			T.drop(d.n, "thing", 0.05)
			local g = I.ground(I.at)
			local bell = d.form == "bell"
			blow(I, g + UP * 0.5, 4, { R = I.radius * 0.7, spikes = if bell then "plate" else "crystal" })
			K.debrisAt(I, g + UP * 3, 12)
			local skin = G.skin(I)
			for i = 0, 9 do
				-- (its pieces, all ways)
				local a = i / 10 * 2 * pi
				local p = K.part({ Name = "Shard", Shape = Enum.PartType.Wedge, Size = V(0.3, 1.8, 1), CFrame = F(g + UP * (2 + i % 4)) * A(a, a * 2, 0), Color = skin[1 + i % 2], Material = if bell then Enum.Material.Metal else Enum.Material.Ice }, 0.8)
				K.tween(p, 0.55, { CFrame = F(g + round(a) * I.radius * 0.8 + UP * 0.6) * A(a * 3, a, 2), Transparency = 1 })
			end
			G.sound(if bell then "bell.hit" else "frost.shatter", g, 1, 0.6)
			G.sound("ab.combo.shatter", g, 0.8, 0.9)
			G.shake(g, 0.35, false)
		end,
		fall = function(d, I)
			local h = T.held(d, "thing")
			if h then
				h.fall = h.t
				h.untilT = os.clock() + 0.6
			end
			local g = I.ground(I.at)
			Watch.after(0.35, function()
				thud(I, g + I.dir * (if d.form == "slab" then 4 else 0), 6, 3)
			end)
			G.sound("earth.scrape", g, 0.7, 0.8)
		end,
	}

	-- ══ thrown up, and caught ══
	ON.catch = {
		toss = function(d, I)
			local L = P(I)
			local spear = d.form == "spear"
			local kind = if spear then "spear" else G.weaponOf(T.model(d), "axe")
			if not spear and (kind == "fist" or kind == "knife") then
				kind = "axe"
			elseif kind == "shield" then
				kind = "rim"
			end
			local size = if spear then 9 else 5.2 + (d.k or 1) * 0.6
			local time = d.time or 0.2
			local s = G.make(I, kind, 3 + (I.def.duration or 0))
			local a, b = I.at + I.dir * 1.6 + UP * 0.6, I.to
			local h = T.stand(d, "thrown", s.parts, if spear then time + 0.2 else 2.2, function(h_, _dt, t)
				if h_.up then
					local u = clamp((t - h_.up) / h_.air, 0, 1)
					local at = h_.from:Lerp(h_.to, u) + UP * (sin(u * pi) * 17 + 1.6 * u)
					G.set(s, CFrame.lookAt(at, at + side(I.dir)) * A(0, 0, t * 15) * F(0, -size * 0.5, 0), size)
				elseif t < time then
					local at = a:Lerp(b, t / time)
					if spear then
						G.set(s, lie(at - I.dir * size * 0.5, I.dir, UP), size)
					else
						G.set(s, CFrame.lookAt(at, at + side(I.dir)) * A(0, 0, -t * 34) * F(0, -size * 0.5, 0), size)
					end
				end
			end)
			h.shape, h.size = s, size
			G.act(d, I, "throw", 0.45, 0.08)
			G.sound("thrown.whoosh", I.at, 0.9, if spear then 0.85 else 0.95 + 0.12 * (d.k or 1))
			X.line(L, a, b, 0.05, if spear then 1.6 else 1, time + 0.16, { grow = true, linger = true })
			Watch.after(time, function()
				blow(I, b, if spear then 3 else 1 + (d.k or 1), { dir = I.dir, throw = I.dir })
				G.sound(if spear then "thrust.hit" else "heavy.hit", b, 0.9, 0.9 + 0.1 * (d.k or 1))
			end)
		end,
		up = function(d, I)
			local h = T.held(d, "thrown")
			local time = d.time or 1.25
			if h then
				h.up, h.air, h.from, h.to = h.t, time, I.at, I.to
				h.untilT = os.clock() + time + 0.3
			end
			-- (where it comes down: a ring that closes, and a stroke that falls on it)
			local n = 12
			local parts = bars(I, n + 9, 0.36, GOLD, time + 0.5)
			local r = I.radius
			T.stand(d, "mark", parts, time + 0.1, function(h_, _dt, t)
				local k = clamp(t / time, 0, 1)
				local g = I.ground(I.to)
				layRing(h_.parts, 0, n, g, r, t * 1.4)
				layRing(h_.parts, n, 8, g, r * (1.9 - 1.6 * k), -t * 3, 0.45)
				local y = 15 * (1 - k)
				T.layBar(h_.parts[n + 9], g + UP * (y + 3), g + UP * (y + 0.4))
			end)
			G.sound("metal.clang", I.at, 0.9, 1.3)
			G.sound("thrown.whoosh", I.at, 0.6, 1.4)
			X.sparks(P(I), I.at, 4, { dir = UP, spread = 40, n = 12 })
		end,
		caught = function(d, I)
			T.drop(d.n, "mark", 0.1)
			T.drop(d.n, "thrown", 0.05)
			hoop(I, I.at + UP * 0.6, UP, 6, 0.32)
			hoop(I, I.at + UP * 2, UP, 4, 0.32, 0.04)
			X.sparks(P(I), I.at + UP * 2, 4, { n = 14 })
			G.sound("bell.chime", I.at, 0.7, 1 + 0.2 * (d.k or 1))
			G.sound("metal.clang", I.at, 0.8, 1.1)
		end,
		stuck = function(d, I)
			T.drop(d.n, "mark", 0.15)
			local h = T.held(d, "thrown")
			if h then
				local s, size = h.shape, h.size
				local tip = (-UP + V(0.3, 0, 0)).Unit
				h.step = function(_h, _dt, _t)
					G.set(s, lie(I.at - tip * size * 0.72, tip, V(1, 0, 0)), size)
				end
				h.untilT = os.clock() + 0.7
			end
			thud(I, I.at, 4, 3)
			G.sound("thrust.hit", I.at, 0.9, 0.7)
		end,
		done = function(d, _I)
			T.drop(d.n, "thrown", 0.15)
			T.drop(d.n, "mark", 0.15)
		end,
		-- (the spear) it stands and hums until you come for it
		stand = function(d, I)
			local life = (d.left or 5) + 0.4
			T.drop(d.n, "thrown", 0)
			-- (a bright shaft: that is what stands out of the floor)
			local skin = table.clone(G.skin(I))
			skin[3] = skin[1]
			local s = G.make(I, "spear", life, { skin = skin })
			local n = 10
			local first = #s.parts
			T.stand(d, "stood", G.parts(s, bars(I, n + 3, 0.34, GOLD, life)), life, function(h, _dt, t)
				local shiver = sin(t * 60) * 0.1 * math.exp(-t * 7)
				local tip = (-UP + I.dir * (0.3 + shiver)).Unit
				local rise = if h.pull then out((t - h.pull) / 0.14) * 9 else 0
				G.set(s, lie(I.at - tip * 7.4 + UP * rise, tip, side(I.dir)), 9)
				layRing(h.parts, first, n, I.at, I.radius * out(t / 0.2), t)
				for i = 1, 3 do
					-- (come here)
					local u = (t * 1.1 + i / 3) % 1
					local c = I.at + UP * (9.5 - 2.4 * u)
					T.layBar(h.parts[first + n + i], c + V(0.5, 0.5, 0), c)
				end
			end)
			thud(I, I.at, 4, 2)
			G.sound("metal.clang", I.at, 0.6, 1.4)
		end,
		pull = function(d, I)
			local h = T.held(d, "stood")
			if h then
				h.pull = h.t
				h.untilT = os.clock() + 0.25
			end
			G.act(d, I, "rising", 0.5, 0.1)
			local L = P(I)
			blow(I, I.at, 4, { R = I.radius * 0.8, spikes = "stone", throw = UP })
			for i = 0, 7 do
				local a = i / 8 * 2 * pi
				X.line(L, I.at + round(a) * 2, I.at + round(a) * I.radius * 0.6 + UP * (7 + i % 3 * 2), 1, 0.05, 0.42, { grow = true, linger = true })
			end
			K.debrisAt(I, I.at, 9)
			G.sound("earth.burst", I.at, 1, 0.95)
			G.sound("blade.draw", I.at, 0.9, 0.8)
			G.shake(I.at, 0.35, I.me)
		end,
		left = function(d, _I)
			T.drop(d.n, "stood", 0.3)
		end,
		miss = Z.miss,
	}
end
