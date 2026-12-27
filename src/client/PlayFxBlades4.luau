--[[
	PLAYS OF BLADE AND BODY, DRAWN, the fourth part (BitLeveling, ORIGINAL): where you walk, when you press.
	vault, windup, heat, stride, standoff, pins. Installed by client/PlayFxBlades with its own tools (Z), the
	kit (G) and client/PlayFx's (K, T).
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
	local function cutter(d: any, else_: string): string
		local kind = G.weaponOf(T.model(d), else_)
		return if kind == "shield" or kind == "fist" then else_ else kind
	end
	-- a boot of steel that comes down there, sole first, and is gone
	local function tread(d: any, I: any, key: string, at: Vector3, dir: Vector3, size: number, wait: number?)
		local s = G.make(I, "boot", 1)
		local w = wait or 0.08
		T.stand(d, key, s.parts, w + 0.42, function(_h, _dt, t)
			local fall = into(clamp(t / w, 0, 1))
			local gone = clamp((t - w - 0.16) / 0.2, 0, 1)
			-- (the boot's own up is down: its sole at +Y)
			G.set(s, lie(at + UP * (size * (1 + 0.9 * (1 - fall)) + gone * 2), -UP, dir), size * (1 - gone))
		end)
	end

	-- ══ over its head ══
	ON.vault = {
		run = function(d, I)
			local L = P(I)
			local tall = d.radius or 6
			local time = d.time or 0.2
			local g = I.ground(I.to)
			local a, top = I.at, g + UP * (tall + 2.4)
			local b = g + I.dir * 4 + UP * 3
			-- (the way you go: up its front, over, down its back)
			X.tail(L, function(t: number): Vector3
				local k = clamp(t / (time * (if d.k == 1 then 1 else 2)), 0, 1)
				if d.k == 1 then
					return a:Lerp(top, k)
				end
				return if k < 0.5 then a:Lerp(top, sin(k * pi)) else top:Lerp(b, 1 - sin((1 - k) * pi))
			end, time * 2 + 0.2, { lag = 0.2, w = 1.5 })
			X.clones(L, 3, { life = 0.34 })
			G.dodge(d, I.dir, "airdash")
			G.act(d, I, "rising", 0.5, time)
			X.dust(L, I.ground(I.at), 4, { n = 6 })
			G.sound("ab.launch", I.at, 0.7, 1.2)
			G.sound("move.whoosh", I.at, 0.8, 1.1)
			Watch.after(max(0, time - 0.08), function()
				tread(d, I, "boot", g + UP * tall, I.dir, 3.4)
			end)
		end,
		step = function(_d, I)
			local g = I.ground(I.at)
			blow(I, g + UP * I.radius, 2, { dir = -UP })
			G.sound("fist.hit", I.at, 0.9, 0.85)
			G.sound("armor.rattle", I.at, 0.5, 1)
		end,
		-- (its back is to you: a mark on it that burns down)
		behind = function(d, I)
			local life = d.left or 1.1
			local who, was = G.foe(I.to, 7), I.to
			local n = 10
			local parts = bars(I, n + 4, 0.34, GOLD, life + 0.2)
			local face = I.dir
			local thick = G.bulk(who)
			T.stand(d, "back", parts, life, function(h, _dt, t)
				was = if who then G.at(who, was) else was
				local k = clamp(t / life, 0, 1)
				local c = was - face * (thick + 0.3) + UP * 0.4
				local cf = CFrame.lookAt(c, c - face)
				local r = 3.2 * (1 - k * 0.8)
				for i = 1, n do
					local a, b = i / n * 2 * pi, (i + 0.66) / n * 2 * pi
					T.layBar(h.parts[i], cf * V(cos(a) * r, sin(a) * r, 0), cf * V(cos(b) * r, sin(b) * r, 0))
				end
				for i = 1, 4 do
					local a = i * pi / 2 + pi / 4
					T.layBar(h.parts[n + i], cf * V(cos(a) * 0.4, sin(a) * 0.4, 0), cf * V(cos(a) * (0.4 + r * 0.5), sin(a) * (0.4 + r * 0.5), 0))
				end
				if k > 0.55 and not h.dull then
					h.dull = true
					for _, p in h.parts do
						p.Color = I.pal.glow
					end
				end
			end)
			X.dust(P(I), I.ground(I.at), 3.5, { n = 5 })
			G.sound("ab.ui.ready", I.at, 0.5, 1.4)
		end,
		back = function(d, I)
			T.drop(d.n, "back", 0.05)
			local L = P(I)
			local k = d.k or 1
			local time = d.time or 0.15
			local s = G.make(I, cutter(d, "sword"), 1)
			local size = 6 + 4 * k
			T.stand(d, "stab", s.parts, 0.6, function(_h, _dt, t)
				-- (right through it, and drawn out again)
				local u = out(t / time)
				local gone = clamp((t - 0.36) / 0.18, 0, 1)
				G.set(s, lie(I.at + I.dir * (-3 + 4.2 * u) + UP * 0.3, I.dir + UP * 0.03, UP), size * (1 - gone))
			end)
			G.act(d, I, "pierce", 0.5, time)
			Watch.after(time, function()
				blow(I, I.to, if k > 0.6 then 4 else 3, { dir = I.dir, throw = I.dir, ground = false })
				hoop(I, I.to + I.dir * 2, I.dir, 5 + 3 * k, 0.32)
				X.cut(L, I.to + UP * 0.4, I.dir + UP * 0.1, 7 + 3 * k, 1, 0.34)
				G.sound("thrust.hit", I.to, 1, 0.85)
				G.sound("knife.hit", I.to, 0.9, 0.8)
				if k > 0.6 then
					G.shake(I.to, 0.3, I.me)
				end
			end)
			G.sound("thrust.swish", I.at, 0.9, 1)
		end,
		late = function(d, I)
			T.drop(d.n, "back", 0.1)
			K.slash(I.at + I.dir, I.to, I.pal.glow, 0.5, 0.2)
			G.sound("knife.hit", I.to, 0.6, 1.2)
		end,
		off = function(d, I)
			local L = P(I)
			local at = I.at + UP * 2
			blow(I, at, 3, { dir = I.dir, ground = false })
			hoop(I, at, -UP, 7, 0.32)
			for i = -1, 1 do
				X.line(L, at + side(I.dir) * i, at + side(I.dir) * i * 1.4 + I.dir * 12, 0.9, 0.05, 0.3, { grow = true, linger = true })
			end
			G.sound("fist.hit", at, 1, 0.7)
			ON.seesaw.thrown(d, I)
		end,
		dive = function(d, I)
			ON.seesaw.drop(d, I)
			tread(d, I, "dive", I.to, I.dir, 6.5, d.time or 0.17)
		end,
		hop = function(d, I)
			local L = P(I)
			local time = d.time or 0.24
			local tall = d.radius or 6
			local g = I.ground(I.to)
			local a, b = I.at + UP * (if (d.k or 1) > 1 then 3 else 0), g + UP * (tall + 1.6)
			X.tail(L, function(t: number): Vector3
				local k = clamp(t / time, 0, 1)
				return a:Lerp(b, k) + UP * sin(k * pi) * 4.5
			end, time + 0.25, { lag = 0.18, w = 1.3 })
			G.dodge(d, I.dir, "airdash")
			X.clones(L, 1, { life = 0.3 })
			G.sound("move.whoosh", I.at, 0.7, 1 + 0.06 * (d.k or 1))
			Watch.after(max(0, time - 0.07), function()
				tread(d, I, "boot" .. (d.k or 1), g + UP * tall, I.dir, 3 + 0.3 * (d.k or 1), 0.07)
			end)
			Watch.after(time, function()
				blow(I, g + UP * tall, 2, { dir = -UP })
				hoop(I, g + UP * (tall + 0.4), UP, 3.4 + 0.5 * (d.k or 1), 0.26)
				G.sound("fist.hit", I.to, 0.9, 0.85 + 0.09 * (d.k or 1))
			end)
		end,
		land = function(d, I)
			local k = d.k or 1
			blow(I, I.at, if k >= 3 then 4 else 3, { R = I.radius * 0.75, spikes = "stone" })
			X.dust(P(I), I.at, I.radius, { n = 8 })
			K.debrisAt(I, I.at, 3 + k * 2)
			G.sound("ab.slam", I.at, 0.9, 1)
			G.shake(I.at, 0.2 + 0.05 * k, I.me)
		end,
		miss = Z.miss,
	}

	-- ══ wound by where you walk ══
	ON.windup = {
		-- (run) the blade hangs back behind you; every step takes it further round
		wind = function(d, I)
			local life = (d.left or 5) + 0.7
			local L = P(I)
			local s = G.make(I, G.ownOf(T.model(d), "sword"), life)
			local n = if L.low then 8 else 12
			local parts = bars(I, n, 0.5, I.pal.core, life, 0.2)
			local first = #s.parts
			local h = T.stand(d, "wound", G.parts(s, parts), life, function(h_, _dt, t)
				local me, look = I.caster(), G.look(d, I)
				h_.shown = (h_.shown or 0) + ((h_.k or 0) - (h_.shown or 0)) * 0.2
				local w = h_.shown
				local size = 5.5 + 5.5 * w
				local g = I.ground(me)
				if h_.go then
					-- (all of it at once: more than once round)
					local u = clamp((t - h_.go) / 0.3, 0, 1)
					local a = h_.a0 + out(u) * (1.6 + 1.2 * h_.power) * pi
					local gone = clamp((t - h_.go - 0.34) / 0.18, 0, 1)
					local tip = T.turn(h_.dir, a)
					G.set(s, lie(h_.from + tip * 0.7, tip + UP * 0.05, side(tip)), h_.reach * 0.96 * (1 - gone))
					for i = 1, n do
						h_.parts[first + i].Transparency = 1
					end
					return
				end
				-- (behind the right shoulder, then round the back and further; at the end it shakes)
				local a = 1.9 + 2.5 * w + sin(t * 60) * 0.03 * w
				h_.at = a
				local tip = (T.turn(look, a) + UP * (0.1 - 0.12 * w)).Unit
				G.set(s, lie(me + tip * 0.8 - UP * 0.5, tip, -side(tip)), size * out(t / 0.2))
				for i = 1, n do
					-- (how far it is wound: an arc on the floor from ahead of you to the blade)
					local k = i / n
					local b0, b1 = 1.2 + (a - 1.2) * (k - 1 / n), 1.2 + (a - 1.2) * (k - 0.25 / n)
					local r = 3.4 + 1.4 * k
					T.layBar(h_.parts[first + i], g + T.turn(look, b0) * r + UP * 0.08, g + T.turn(look, b1) * r + UP * 0.08)
				end
			end)
			h.shape = s
			G.act(d, I, "castE", 0.4, 0.2)
			G.sound("blade.draw", I.at, 0.8, 0.8)
		end,
		tick = function(d, I)
			local h = T.held(d, "wound")
			if h then
				h.k = (d.k or 0) / max(1, d.of or 6)
			end
			G.sound("chain.clink", I.at, 0.6, 0.8 + 0.1 * (d.k or 1))
			if d.k == d.of then
				hoop(I, I.at, UP, 6, 0.3)
				G.sound("ab.ui.ready", I.at, 0.8, 1)
			end
		end,
		let = function(d, I)
			local h = T.held(d, "wound")
			local k = d.k or 0
			local r = I.radius
			if h then
				h.go, h.dir, h.from, h.reach, h.power = h.t, I.dir, I.at, r, k
				h.a0 = (h.at or 3) - 2 * pi
				h.untilT = os.clock() + 0.6
			end
			local L = P(I)
			G.act(d, I, "spin", 0.6, 0.17)
			G.sound("heavy.whoosh", I.at, 1, 0.9 - 0.25 * k)
			Watch.after(d.time or 0.17, function()
				local g = I.ground(I.at)
				for i = 0, (if k > 0.5 then 1 else 0) do
					K.crescent(CFrame.lookAt(I.at - UP * i, I.at - UP * i + T.turn(I.dir, (i - 0.5) * 0.4)) * A(0, 0, 0.1 - 0.2 * i), r, I.pal.core, 0.36, 12, 1 + 0.9 * k)
				end
				X.dust(L, g + I.dir * r * 0.5, r * 0.7, { n = 9 })
				for i = -3, 3 do
					local w = T.turn(I.dir, i * 0.3)
					X.line(L, g + w * r * 0.35 + UP * 0.3, g + w * r * (1.05 + 0.2 * k) + UP * 0.3, 0.8, 0.05, 0.34, { grow = true, linger = true })
				end
				if k > 0.6 then
					blow(I, g + I.dir * r * 0.6, 4, { R = r * 0.45, dir = I.dir, along = true })
					G.shake(g, 0.4, I.me)
				end
				G.sound("blade.hit", I.at, 1, 1 - 0.25 * k)
			end)
		end,
		-- (turn) a rope from the first step on, round everything you walk round
		rope = function(d, I)
			local life = (d.left or 5) + 0.6
			local L = P(I)
			local n = if L.low then 18 else 34
			local c = I.ground(I.at)
			local peg = G.make(I, "nail", life)
			local links = G.chain(I, n, life)
			local pts: { Vector3 } = { I.ground(I.to) }
			local h = T.stand(d, "rope", G.parts(peg, links), life, function(h_, _dt, t)
				G.set(peg, F(pts[1] - UP * 5 * (1 - out(t / 0.15))), 5 * (if h_.pull then max(0.02, 1 - (t - h_.pull) * 3) else 1))
				local me = I.ground(I.caster())
				if not h_.pull then
					local last = pts[#pts]
					if (me - last).Magnitude > 2.6 and #pts < 60 then
						table.insert(pts, me)
					end
				end
				-- (the walked way, evenly shared among the links; each time round lies a hand higher)
				local all = table.clone(pts)
				table.insert(all, me)
				local long, sums = 0, { 0 }
				for i = 2, #all do
					long += (all[i] - all[i - 1]).Magnitude
					sums[i] = long
				end
				local shut = if h_.pull then into((t - h_.pull) / 0.2) else 0
				local gone = if h_.pull then clamp((t - h_.pull - 0.42) / 0.2, 0, 1) else 0
				local function at(k: number): Vector3
					local want = k * long
					local i = 2
					while sums[i] and sums[i] < want and i < #all do
						i += 1
					end
					local a, b = all[i - 1], all[i] or all[i - 1]
					local len = max(1e-3, (sums[i] or long) - (sums[i - 1] or 0))
					local p = a:Lerp(b, clamp((want - (sums[i - 1] or 0)) / len, 0, 1))
					local off = V(p.X - c.X, 0, p.Z - c.Z)
					-- (pulled: every loop comes in to the middle)
					local r = off.Magnitude
					local to = if r > 0.1 then c + off.Unit * (r + (min(r, 3) - r) * shut) else p
					return to + UP * (1.6 + 1.3 * k * shut + 0.7 * sin(k * pi))
				end
				for i, p in links.parts do
					local p0, p1 = at((i - 1) / n), at(i / n)
					p.Size = V(0.6, 0.24, max(0.05, (p1 - p0).Magnitude * 1.1))
					p.CFrame = CFrame.lookAt((p0 + p1) / 2, p1 + V(0, 1e-4, 0)) * A(0, 0, (i % 2) * pi / 2)
					p.Transparency = gone
				end
			end)
			h.pts = pts
			-- (what it can hold)
			local ring = bars(I, 16, 0.22, I.pal.glow, life, 0.4)
			T.stand(d, "room", ring, life, function(h_, _dt, t)
				layRing(h_.parts, 0, 16, c, I.radius, t * 0.3, 0.5)
			end)
			G.sound("chain.rattle", I.to, 0.9, 1)
			G.sound("thrust.hit", I.to, 0.7, 1.1)
			G.act(d, I, "slam", 0.4, 0.12)
		end,
		turn = function(d, I)
			G.sound("chain.clink", I.at, 0.8, 0.8 + 0.12 * (d.k or 1))
			K.ring(I.ground(I.at), I.radius * 1.05, I.radius * 0.8, I.pal.core, 0.3, 14, 0.5)
		end,
		tight = function(d, I)
			local h = T.held(d, "rope")
			if h then
				h.pull = h.t
				h.untilT = os.clock() + 0.7
			end
			T.drop(d.n, "room", 0.15)
			local k = d.k or 0
			local c = I.ground(I.at)
			G.act(d, I, "gust", 0.5, 0.2)
			G.sound("chain.rattle", I.at, 1, 1.5)
			G.sound("whip.crack", I.at, 0.9, 0.9)
			local L = P(I)
			for i = 0, 7 do
				local w = round(i / 8 * 2 * pi)
				X.line(L, c + w * I.radius + UP * 2, c + w * 2.6 + UP * 2, 0.05, 0.8, 0.24, { grow = true })
			end
			Watch.after(d.time or 0.22, function()
				blow(I, c + UP * 1.5, if k > 0.6 then 4 else 3, { R = 4 + 3 * k })
				for i = 0, 2 do
					hoop(I, c + UP * (1 + i * 1.5), UP, 4 + 2 * k, 0.3, i * 0.03)
				end
				for i, m in I.targets do
					if i <= 6 then
						X.cut(L, m, side(Z.flatWay(I.at, m)), 3 + 2 * k, 0.8, 0.3)
					end
				end
				G.sound("blade.hit", c, 0.9, 0.8)
				G.sound("chain.clink", c, 1, 0.6)
				if k > 0.6 then
					G.shake(c, 0.35, I.me)
				end
			end)
		end,
		gone = function(d, _I)
			local h = T.held(d, "rope")
			if h and not h.pull then
				T.drop(d.n, "rope", 0.2)
				T.drop(d.n, "room", 0.2)
			end
		end,
	}

	-- ══ hotter each time ══
	-- steel that goes from grey to red to white as you go on
	local COALS = { Color3.fromRGB(176, 186, 200), Color3.fromRGB(196, 92, 52), Color3.fromRGB(255, 132, 48), Color3.fromRGB(255, 214, 140) } -- art: steel in a forge
	local function coal(k: number): Color3
		local x = clamp(k, 0, 0.999) * 3
		local i = math.floor(x)
		return COALS[i + 1]:Lerp(COALS[i + 2], x - i)
	end
	ON.heat = {
		jab = function(d, I)
			local L = P(I)
			local k = d.k or 1
			local hot = (k - 1) / max(1, (d.of or 10) - 1)
			local skin = table.clone(G.skin(I))
			skin[1], skin[2] = coal(hot), coal(hot * 0.8)
			local fam = G.weaponOf(T.model(d), "fist")
			local kind = if fam == "sword" or fam == "knife" or fam == "spear" then fam else "fist"
			local s = G.make(I, kind, 0.6, { skin = skin })
			local x = if k % 2 == 0 then -1 else 1
			local from = I.at + side(I.dir) * x * 1.5 + UP * (0.5 + 0.3 * sin(k * 2.1))
			local to = I.to + UP * (0.4 + 0.5 * sin(k * 1.7)) - I.dir * 1.2
			local way = if (to - from).Magnitude > 0.5 then (to - from).Unit else I.dir
			local quick = 0.07 - 0.003 * k
			local len = (to - from).Magnitude
			T.stand(d, "jab" .. k, s.parts, 0.34, function(_h, _dt, t)
				local u = out(t / quick)
				local gone = clamp((t - quick - 0.05) / 0.12, 0, 1)
				local tip = from + way * len * u
				if kind == "fist" then
					G.set(s, CFrame.lookAt(tip, tip + way), (1.9 + 1.5 * hot) * (1 - gone))
				else
					local size = 4.4 + 1.8 * hot
					G.set(s, lie(tip - way * size * 0.9, way, UP), size * (1 - gone))
				end
			end)
			X.line(L, from, to, 0.05, 0.6 + 0.8 * hot, 0.18, { grow = true, color = coal(hot), color1 = coal(min(1, hot + 0.3)), bright = 2 + 3 * hot })
			blow(I, to, if k >= 7 then 2 else 1, { dir = I.dir })
			G.act(d, I, if x > 0 then "punch" else "cross", 0.3, 0.05)
			G.sound(if kind == "fist" then "fist.hit" else "thrust.hit", to, 0.6 + 0.3 * hot, 0.9 + 0.06 * k)
			if k >= 6 then
				G.sound("fire.whoosh", to, 0.3 + 0.3 * hot, 1.2)
			end
		end,
		stomp = function(d, I)
			local L = P(I)
			local k = d.k or 1
			local hot = (k - 1) / max(1, (d.of or 10) - 1)
			local x = if k % 2 == 0 then -1 else 1
			local g = I.ground(I.at) + side(I.dir) * x * 1.6 + I.dir * 1.2
			local skin = table.clone(G.skin(I))
			skin[1], skin[2] = coal(hot), coal(hot * 0.8)
			local s = G.make(I, "boot", 0.8, { skin = skin })
			local size = 3 + 2.4 * hot
			T.stand(d, "stomp" .. k, s.parts, 0.4, function(_h, _dt, t)
				local fall = into(clamp(t / 0.06, 0, 1))
				local gone = clamp((t - 0.18) / 0.18, 0, 1)
				G.set(s, lie(g + UP * (size * (1.8 - 0.8 * fall) + gone), -UP, I.dir), size * (1 - gone))
			end)
			Watch.after(0.06, function()
				X.ring(L, g, I.radius)
				blow(I, g, if k >= 7 then 3 else 2, { R = I.radius * 0.35 })
				X.line(L, g + UP * 0.2 - side(I.dir) * 2, g + UP * 0.2 + side(I.dir) * 2, 1.2, 0.4, 0.3, { color = coal(hot), color1 = coal(min(1, hot + 0.3)), bright = 2 + 3 * hot })
				G.sound("blunt.hit", g, 0.7 + 0.3 * hot, 0.7 + 0.05 * k)
			end)
			G.act(d, I, "slam", 0.3, 0.06)
		end,
		burst = function(d, I)
			local g = I.ground(I.at)
			local L = P(I)
			blow(I, g, 4, { R = I.radius * 0.8, spikes = "stone" })
			for i = 0, 9 do
				local w = round(i / 10 * 2 * pi)
				X.line(L, g + w * 1.5 + UP, g + w * I.radius + UP * (2 + i % 3), 1.3, 0.05, 0.4, { grow = true, linger = true, color = COALS[4], color1 = COALS[2], bright = 4 })
			end
			K.debrisAt(I, g, 9)
			G.act(d, I, "slam", 0.5, 0.06)
			G.sound("fire.burst", g, 1, 0.9)
			G.sound("ab.boom", g, 0.8, 1.1)
			G.shake(g, 0.45, I.me)
		end,
		cool = function(d, I)
			X.smoke(P(I), I.at + UP, 2 + 0.25 * (d.k or 1), 0.8)
			G.sound("fire.whoosh", I.at, 0.35, 1.7)
		end,
	}

	-- ══ every step ══
	ON.stride = {
		begin = function(d, I)
			K.ring(I.ground(I.at), 1, 6, I.pal.glow, 0.4, 10, 0.5)
			G.sound(if d.form == "bloom" then "holy.chime" elseif d.form == "frost" then "frost.crackle" else "earth.rumble", I.at, 0.7, 1)
			G.act(d, I, "castT", 0.4, 0.15)
		end,
		step = function(d, I)
			local L = P(I)
			local g = I.ground(I.at)
			local r = I.radius
			local n = d.of or 1
			if d.form == "stomp" then
				tread(d, I, "foot" .. n, g, I.dir, 5.2, 0.07)
				Watch.after(0.07, function()
					blow(I, g, 3, { R = r * 0.6 })
					X.dust(L, g, r, { n = 5 })
					G.sound("step.giant", g, 0.8, 1.1 + 0.05 * (d.k or 1))
					G.shake(g, 0.12, I.me)
				end)
				return
			end
			local life = d.left or 5
			if d.form == "frost" then
				-- (a footprint of ice: a flat plate, and spikes that lean the way you go)
				local plate = K.part({ Name = "Ice", Shape = Enum.PartType.Cylinder, Size = V(0.22, r * 1.5, r * 1.5), CFrame = F(g + UP * 0.08) * A(0, 0, pi / 2), Color = G.skin(I)[1], Material = Enum.Material.Ice, Transparency = 0.25 }, life + 0.5)
				T.stand(d, "print" .. n, { plate }, life, function(h, _dt, t)
					local k = out(t / 0.14)
					h.parts[1].Size = V(0.22, r * 1.5 * k, r * 1.5 * k)
				end)
				X.spikes(L, g, r * 0.62, "ice", { life = life, n = 0.6, rings = { { 0.7, 6, 0.55 } } })
				X.sparks(L, g + UP * 0.4, 2, { n = 5 })
				G.sound("frost.crackle", g, 0.6, 1 + 0.06 * (n % 5))
			else
				-- (a flower as wide as a cart: its petals open, turn a little in the air, and shut at the end)
				local glow, core = I.pal.glow, I.pal.core
				local s = G.make(I, "flower", life, { skin = { glow:Lerp(core, 0.55), glow, I.pal.dark, GOLD, "SmoothPlastic" } })
				T.stand(d, "print" .. n, s.parts, life, function(_h, _dt, t)
					local k = out(t / 0.22) * (1 + 0.05 * sin(t * 3 + n)) * (1 - into(clamp((t - life + 0.35) / 0.35, 0, 1)))
					G.set(s, F(g + UP * 0.05) * A(0, n * 1.3 + t * 0.12, 0), max(0.1, r * 1.15 * k))
				end)
				X.sparks(L, g + UP * 0.6, 2, { n = 5 })
				G.sound("holy.chime", g, 0.35, 1 + 0.07 * (n % 6))
			end
		end,
		shatter = function(d, I)
			local L = P(I)
			for i = 1, 24 do
				T.drop(d.n, "print" .. i, 0.12)
			end
			G.act(d, I, "slam", 0.5, 0.15)
			Watch.after(0.15, function()
				for i, m in I.targets do
					Watch.after((i - 1) * 0.02, function()
						local g = I.ground(m)
						X.spikes(L, g, I.radius * 0.8, "ice", { life = 0.7, n = 0.7, rings = { { 0.55, 7, 1.5 } } })
						if i % 2 == 1 then
							blow(I, g, 3, { R = I.radius * 0.5, quiet = i > 1 })
						end
					end)
				end
				G.sound("frost.shatter", I.at, 1, 0.8)
				G.sound("ab.combo.shatter", I.at, 0.8, 1)
				G.shake(I.at, 0.35, I.me)
			end)
		end,
		melt = function(d, _I)
			for i = 1, 24 do
				T.drop(d.n, "print" .. i, 0.5)
			end
		end,
		gone = function(_d, _I) end,
	}

	-- ══ who moves first ══
	ON.standoff = {
		-- (a line drawn between you, and nothing moves)
		face = function(d, I)
			local life = (d.left or 2.4) + 0.3
			local set = {}
			local parts = bars(I, #I.targets * 2, 0.16, I.pal.core, life, 0.25)
			for i, m in I.targets do
				set[i] = { m = G.foe(m, 6), at = m }
			end
			T.stand(d, "line", parts, life, function(h, _dt, t)
				local g = I.ground(I.caster())
				for i, x in set do
					x.at = if x.m then G.at(x.m, x.at) else x.at
					local b = I.ground(x.at)
					local k = out(t / 0.25)
					local way = Z.flatWay(g, b)
					-- (the ground between, and the ground behind it that you mean to stand on)
					T.layBar(h.parts[i * 2 - 1], g + way * 1.6 + UP * 0.08, (g + way * 1.6):Lerp(b, k) + UP * 0.08)
					T.layBar(h.parts[i * 2], b + way * 2 - side(way) * 2 + UP * 0.08, b + way * 2 + side(way) * 2 + UP * 0.08)
				end
			end)
			-- (your weapon low at your side, both hands still)
			local s = G.make(I, cutter(d, "sword"), life)
			local h2 = T.stand(d, "blade", s.parts, life, function(h, _dt, t)
				local me, look = I.caster(), G.look(d, I)
				if h.go then
					G.set(s, F(me - UP * 60), 0.1)
					return
				end
				local back = (-look * 0.9 - UP * 0.35 - side(look) * 0.5).Unit
				G.set(s, lie(me - side(look) * 1.5 - UP * 0.5 + look * 0.8, back, -UP), 6.4 * out(t / 0.2))
			end)
			h2.life = life
			G.act(d, I, "castQ", 0.5, 0.2)
			if I.me then
				X.dim(P(I), 0.5, min(1.6, life))
			end
			G.sound("wind.suck", I.at, 0.6, 0.7)
			G.sound("blade.draw", I.at, 0.4, 0.7)
		end,
		-- (a star on its body, tall and thin: NOW)
		flash = function(d, I)
			local m = G.foe(I.at, 7)
			local _, tall = G.bulk(m)
			local at = I.at + UP * 0.8
			local size = 5 + tall * 0.35
			local time = d.time or 0.42
			local parts = bars(I, 6, 0.6, GOLD, time + 0.3, 0)
			for i = 5, 6 do
				parts[i].Color = Color3.new(1, 1, 1)
			end
			T.stand(d, "star" .. (d.k or 1), parts, time, function(h, _dt, t)
				at = (if m then G.at(m, at) else at - UP * 0.8) + UP * 0.8
				local k = clamp(t / time, 0, 1)
				local r = size * out(t / 0.05) * (1 - 0.55 * k)
				local right = V(1, 0, 0)
				pcall(function()
					local c = game:GetService("Workspace").CurrentCamera.CFrame.RightVector
					right = V(c.X, 0, c.Z).Unit
				end)
				local w = 0.75 * (1 - 0.6 * k)
				for i, way in { UP * 1.5, UP * -1.5, right, -right } do
					h.parts[i].Size = V(w, w, 1)
					T.layBar(h.parts[i], at, at + way * r)
				end
				T.layBar(h.parts[5], at - UP * r * 0.5, at + UP * r * 0.5)
				T.layBar(h.parts[6], at - right * r * 0.36, at + right * r * 0.36)
			end)
			X.sparks(P(I), at, 4, { n = 10 })
			G.sound("bell.hit", at, 1, 1.5)
			G.sound("metal.clang", at, 0.7, 1.7)
		end,
		cut = function(d, I)
			local L = P(I)
			local k = d.k or 0
			local at = I.targets[1] or I.to
			for i = 1, 5 do
				T.drop(d.n, "star" .. i, 0.03)
			end
			local h = T.held(d, "blade")
			if k <= 0 then
				-- (too soon)
				G.act(d, I, "slash", 0.5, 0.2)
				K.slash(I.at + I.dir, I.at + I.dir * 5, I.pal.glow, 0.4, 0.2)
				X.dust(L, I.ground(I.at), 3, { n = 5 })
				G.sound("wood.smack", I.at, 0.8, 0.6)
				G.sound("metal.clang", at, 0.5, 0.7)
				return
			end
			if h then
				h.go = true
				local s = G.make(I, cutter(d, "sword"), 0.9)
				T.stand(d, "through" .. (d.k == 1 and 1 or 2), s.parts, 0.55, function(_h, _dt, t)
					-- (held out beside you where you stopped)
					local gone = clamp((t - 0.3) / 0.2, 0, 1)
					local me = I.caster()
					G.set(s, lie(me + side(I.dir) * 1.2, (I.dir * 0.75 + side(I.dir) * 0.65 + UP * 0.1).Unit, side(I.dir)), (if k >= 1 then 8.5 else 6) * (1 - gone))
				end)
				Watch.after(0.5, function()
					h.go = nil
				end)
			end
			G.act(d, I, "slash", 0.45, 0.04)
			X.smear(L, I.at, I.to, { w = 1.4, n = 12, life = 0.24 })
			X.clones(L, 3, { life = 0.4 })
			G.sound("ab.dash", I.at, 0.9, 1.2)
			G.sound("blade.swish", I.at, 1, 1.1)
			-- (then the cut opens)
			Watch.after(if k >= 1 then 0.12 else 0.04, function()
				X.cut(L, at + UP * 0.5, I.dir + UP * 0.22, if k >= 1 then 12 else 6, if k >= 1 then 1.7 else 0.8, 0.42)
				if k >= 1 then
					X.cut(L, at + UP * 0.5, side(I.dir) - UP * 0.5, 5, 0.8, 0.34, { t0 = 0.04 })
					hoop(I, at, I.dir, 7, 0.34)
				end
				blow(I, at, if k >= 1 then 4 else 2, { dir = I.dir, throw = I.dir, ground = false })
				G.sound("blade.hit", at, 1, if k >= 1 then 0.75 else 1.1)
				if k >= 1 then
					G.sound("bell.chime", at, 0.6, 1.3)
					G.shake(at, 0.35, I.me)
				end
			end)
		end,
		over = function(d, _I)
			T.drop(d.n, "line", 0.2)
			T.drop(d.n, "blade", 0.25)
		end,
		miss = Z.miss,
	}

	-- ══ nailed down ══
	ON.pins = {
		throw = function(d, I)
			local L = P(I)
			local time = d.time or 0.28
			G.act(d, I, "throw", 0.45, 0.1)
			local to = I.ground(I.to)
			for i = 1, 5 do
				local q = to + round(i * 2.4) * I.radius * 0.5
				X.line(L, I.at + UP * 1.5, q + UP * 9, 0.05, 0.6, time * 0.6, { grow = true, bend = UP * 3 })
				X.line(L, q + UP * 12, q, 0.05, 0.9, 0.16, { t0 = time * 0.6, grow = true })
			end
			K.ring(to, I.radius * 0.7, I.radius, I.pal.glow, time + 0.1, 12, 0.5)
			G.sound("thrown.whoosh", I.at, 0.9, 1.2)
		end,
		nail = function(d, I)
			local L = P(I)
			local life = (d.left or 6) + 0.4
			local n = d.k or 4
			for i, m in I.targets do
				if i > 6 then
					break
				end
				local g = I.ground(m)
				local set, all = {}, {}
				for _ = 1, (if L.low then min(n, 3) else n) do
					local s = G.make(I, "nail", life)
					table.insert(set, s)
					for _, p in s.parts do
						table.insert(all, p)
					end
				end
				-- (its shadow, held flat on the floor)
				local shade = K.part({ Name = "Shade", Shape = Enum.PartType.Cylinder, Size = V(0.12, 5.6, 5.6), CFrame = F(g + UP * 0.07) * A(0, 0, pi / 2), Color = Color3.fromRGB(16, 12, 26), Material = Enum.Material.Slate, Transparency = 0.15 }, life) -- art: the dark a figure is made of
				table.insert(all, shade)
				local h = T.stand(d, "nails" .. i, all, life, function(h_, _dt, t)
					for j, s in set do
						local a = j / #set * 2 * pi + 0.6
						local u = into(clamp((t - j * 0.02) / 0.07, 0, 1))
						local gone = if j <= (h_.gone or 0) then clamp((t - (h_.t1 or 0)) / 0.35, 0, 1) else 0
						local lean = (UP + round(a) * 0.42).Unit
						local base = g + round(a) * 2.1 - lean * 1.3 + lean * 9 * (1 - u)
						if (j == h_.gone or h_.all) and gone < 1 then
							-- (driven out: up and over)
							base += (UP * 9 + round(a) * 7) * out(gone)
							lean = T.turn(round(a), gone * 9) * 0.8 + UP * (1 - gone)
							lean = lean.Unit
						end
						G.set(s, lie(base, lean, side(round(a))), 4.4 * (if (j < (h_.gone or 0) and not h_.all) or gone >= 1 then 0.02 else 1))
					end
				end)
				h.at = g
				h.set = set
				blow(I, g, 2, {})
			end
			G.sound("thrust.hit", I.at, 1, 0.8)
			G.sound("metal.clang", I.at, 0.7, 1.1)
		end,
		out = function(d, I)
			local home = I.ground(I.to)
			for i = 1, 6 do
				local h = T.held(d, "nails" .. i)
				if h and (h.at - home).Magnitude < 1.5 then
					h.gone = min(#h.set, d.k or 1)
					h.t1 = h.t
					h.all = d.died ~= nil
					if (d.k or 1) >= (d.of or 4) then
						h.untilT = os.clock() + 0.4
					end
				end
			end
			if d.died then
				-- (it is gone: its nails jump out of the floor)
				X.dust(P(I), home, 4, { n = 5 })
				G.sound("ab.combo.shatter", I.at, 0.45, 1.2)
				return
			end
			local last = (d.k or 1) >= (d.of or 4)
			blow(I, I.at, if last then 3 else 2, { throw = UP })
			X.cut(P(I), I.at, UP + side(I.dir) * 0.3, 3 + (d.k or 1), 0.7, 0.26)
			G.sound("metal.clang", I.at, 0.8, 0.9 + 0.12 * (d.k or 1))
			if last then
				hoop(I, I.at, UP, 7, 0.34)
				G.sound("ab.combo.shatter", I.at, 0.7, 1)
			end
		end,
		gone = function(d, _I)
			for i = 1, 6 do
				T.drop(d.n, "nails" .. i, 0.25)
			end
		end,
	}
end
