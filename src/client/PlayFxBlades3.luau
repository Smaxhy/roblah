--[[
	PLAYS OF BLADE AND BODY, DRAWN, the third part (BitLeveling, ORIGINAL): what your own feet, blows and
	dodges feed. slide, sheathe, spring, dodger, dance, finish. Installed by client/PlayFxBlades with its own
	tools (Z), the kit (G) and client/PlayFx's (K, T).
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
	-- the weapon they hold, or what stands in for it where a thing must cut
	local function cutter(d: any, else_: string): string
		local kind = G.weaponOf(T.model(d), else_)
		return if kind == "shield" or kind == "fist" then else_ else kind
	end

	-- ══ low, under everything ══
	ON.slide = {
		go = function(d, I)
			local life = (d.left or 1) + 0.4
			local L = P(I)
			-- (the weapon held out to the side, a hand over the floor: that is what takes their legs away)
			local s = G.make(I, cutter(d, "sword"), life)
			local h
			h = T.stand(d, "slide", s.parts, life, function(h_, dt, t)
				local me, look = I.caster(), G.look(d, I)
				local g = I.ground(me)
				local swing = 0.35 + 0.25 * sin(t * 9)
				local tip = (side(look) * cos(swing) + look * sin(swing) + UP * 0.02).Unit
				G.set(s, lie(g + UP * 1 + side(look) * 0.8, tip, look), 7.4 * out(t / 0.12))
				h_.wait = (h_.wait or 0) - dt
				if h_.wait <= 0 then
					h_.wait = 0.06
					-- (two long scratches behind, dust to both sides, sparks where the point runs)
					for _, x in { -1, 1 } do
						X.line(L, g + side(look) * x * 0.7 + UP * 0.1, g - look * 4.5 + side(look) * x * 1.1 + UP * 0.1, 0.55, 0.05, 0.45, { grow = true, linger = true })
						K.spike(g - look * 1.5 + side(look) * x * 1.6, 0.8, 0.6, X.floorColor(g), Enum.Material.Slate, 0.22, side(look) * x * 0.8 - look * 0.4)
					end
					X.dust(L, g - look * 2, 3.4, { n = 3 })
					X.sparks(L, g + side(look) * 7.6 + UP * 0.6, 2.2, { dir = -look + UP * 0.5, spread = 30, n = 4 })
				end
			end)
			h.shape = s
			G.dodge(d, I.dir, "slide")
			G.sound("earth.scrape", I.at, 0.8, 1.2)
			G.sound("move.whoosh", I.at, 0.8, 1)
			K.ring(I.ground(I.at), 1, 5, I.pal.glow, 0.3, 8, 0.4)
		end,
		trip = function(d, I)
			local L = P(I)
			local g = I.ground(I.at)
			-- (its legs go one way)
			X.line(L, g + UP * 0.8 - side(I.dir) * 2.6, g + UP * 0.8 + side(I.dir) * 2.6, 0.7, 0.1, 0.24, { bend = I.dir * 1.6 })
			blow(I, g + UP, 1, { dir = I.dir })
			X.dust(L, g, 3, { n = 4 })
			G.sound("blunt.hit", I.at, 0.7, 1 + 0.06 * (d.k or 1))
		end,
		under = function(_d, I)
			local L = P(I)
			local g = I.ground(I.at)
			for _, x in { -1, 1 } do
				X.cut(L, g + UP * 1.6 + side(I.dir) * x * I.radius * 0.6, I.dir + UP * 0.12, I.radius, 0.7, 0.3)
			end
			blow(I, g + UP, 2, { dir = I.dir })
			G.sound("blade.hit", I.at, 0.9, 0.9)
		end,
		stop = function(d, I)
			T.drop(d.n, "slide", 0.15)
			X.dust(P(I), I.ground(I.at) + I.dir * 1.5, 4, { n = 6 })
			G.sound("earth.scrape", I.at, 0.6, 1.4)
		end,
		sweep = function(d, I)
			T.drop(d.n, "slide", 0.02)
			local L = P(I)
			local g = I.ground(I.at)
			local r = I.radius
			local s = G.make(I, cutter(d, "sword"), 0.9)
			T.stand(d, "round", s.parts, 0.5, function(_h, _dt, t)
				-- (once all the way round, at the height of their ankles)
				local a = out(t / 0.26) * 2 * pi
				local tip = T.turn(I.dir, a)
				G.set(s, lie(I.at + UP * -1.7 + tip * 0.8, tip + UP * 0.03, side(tip)), r * (1 - clamp((t - 0.3) / 0.16, 0, 1)))
			end)
			G.act(d, I, "sweep", 0.45, 0.12)
			K.crescent(CFrame.lookAt(g + UP * 1.1, g + UP * 1.1 + I.dir), r, I.pal.core, 0.34, 10, 1)
			K.crescent(CFrame.lookAt(g + UP * 1.1, g + UP * 1.1 - I.dir), r, I.pal.core, 0.34, 10, 1)
			X.dust(L, g, r, { n = 10 })
			X.ring(L, g, r)
			G.sound("heavy.whoosh", I.at, 0.9, 0.9)
			Watch.after(0.12, function()
				G.sound("blade.hit", I.at, 0.9, 0.8)
			end)
		end,
		rise = function(d, I)
			T.drop(d.n, "slide", 0.02)
			local L = P(I)
			local look = I.dir
			local r = I.radius
			local g = I.ground(I.at)
			local s = G.make(I, cutter(d, "sword"), 1)
			T.stand(d, "up", s.parts, 0.6, function(_h, _dt, t)
				local u = out(t / 0.17)
				local a = -0.35 + 2.2 * u
				local gone = clamp((t - 0.3) / 0.22, 0, 1)
				local tip = look * cos(a) + UP * sin(a)
				G.set(s, lie(I.at + V(0, -1.4 + 1.6 * u, 0) + look * (1.4 - 0.6 * u), tip, UP * cos(a) - look * sin(a)), r * 1.25 * (1 - gone))
			end)
			G.act(d, I, "rising", 0.55, 0.14)
			K.crescent(CFrame.fromMatrix(I.at + look * 1.2 + UP * 1.4, UP, side(look), -look), r * 1.1, I.pal.core, 0.34, 9, 1.3)
			Watch.after(0.1, function()
				blow(I, g + look * 4, if d.k == 1 then 4 else 3, { R = r * 0.7, throw = UP })
				for i = 0, 6 do
					-- (the wind that takes them up)
					local a = i / 7 * 2 * pi
					local q = round(a) * r * (0.35 + 0.12 * (i % 3))
					X.line(L, g + q, g + q * 0.7 + UP * (9 + (i % 3) * 3), 0.9, 0.05, 0.46, { grow = true, linger = true })
				end
				X.dust(L, g, r * 0.7, { n = 8 })
				G.sound("blade.hit", g, 1, 0.8)
				G.shake(g, 0.3, I.me)
			end)
			G.sound("heavy.whoosh", I.at, 1, 1.15)
		end,
		gone = function(d, _I)
			T.drop(d.n, "slide", 0.1)
		end,
	}

	-- ══ cuts nobody has seen yet ══
	-- (what hangs of each cast, so that all of it can open at once)
	local HUNG: { [number]: { string } } = {}
	local function hung(d: any, key: string): string
		local l = HUNG[d.n]
		if not l then
			l = {}
			HUNG[d.n] = l
			Watch.after(12, function()
				HUNG[d.n] = nil
			end)
		end
		table.insert(l, key)
		return key
	end
	local function unhang(d: any, fade: number)
		for _, key in HUNG[d.n] or {} do
			T.drop(d.n, key, fade)
		end
		HUNG[d.n] = nil
	end
	-- a cut that hangs: thin, white at its middle, as long as a man is tall. `n`th of those on one body
	local function hang(I: any, n: number): { BasePart }
		return bars(I, n, 0.3, I.pal.core, 6, 0)
	end
	local function layHang(p: BasePart, at: Vector3, i: number, size: number, grown: number)
		-- (each at its own slant, all through the middle of it)
		local a = i * 2.4
		local tilt = 0.5 + 0.45 * sin(i * 1.7)
		local way = V(cos(a) * cos(tilt), sin(tilt), sin(a) * cos(tilt))
		local c = at + V(0, 0.8 * sin(i * 2.1), 0)
		T.layBar(p, c - way * size * grown, c + way * size * grown)
	end
	-- the blade going home: a scabbard as long as you are tall, at your side
	local function scabbard(d: any, I: any, life: number): any
		local skin = G.skin(I)
		local s = G.make(I, "sword", life)
		local sheath = {}
		for i = 1, 3 do
			table.insert(sheath, K.part({ Name = "Forged", Shape = if i == 2 then Enum.PartType.Cylinder else Enum.PartType.Wedge, Size = V(0.1, 0.1, 0.1), CFrame = F(I.at - UP * 60), Color = skin[if i == 2 then 4 else 3], Material = if i == 2 then Enum.Material.Metal else Enum.Material.Wood }, life))
		end
		local h = T.stand(d, "home", G.parts(s, sheath), life, function(h_, _dt, t)
			local me, look = I.caster(), G.look(d, I)
			local k = if h_.shut then 1 else clamp(t / (h_.time or 0.9), 0, 1) * 0.93
			local along = (look * 0.86 - UP * 0.32 - side(look) * 0.3).Unit
			local mouth = me - side(look) * 1.6 + look * 0.6 - UP * 0.4
			-- (the scabbard points back and down; the sword goes in from ahead)
			local back = -along
			local len = 5.4
			local cf = CFrame.lookAt(mouth + back * len * 0.5, mouth + back * len, UP)
			for i, p in sheath do
				if i == 2 then
					p.Size = V(0.5, 0.9, 0.9)
					p.CFrame = CFrame.lookAt(mouth + back * 0.2, mouth + back, UP) * A(0, pi / 2, 0)
				else
					local x = if i == 1 then 1 else -1
					p.Size = V(0.5, 0.42, len)
					p.CFrame = cf * F(0, 0.21 * x, 0) * A(0, 0, if x > 0 then 0 else pi)
				end
			end
			G.set(s, lie(mouth - back * (5.6 * (1 - k)), back, UP), 6)
		end)
		return h
	end
	ON.sheathe = {
		-- (path) you are through them already
		draw = function(d, I)
			local L = P(I)
			X.smear(L, I.at, I.to, { w = 1.1, n = 12, life = 0.24 })
			X.clones(L, 3, { life = 0.34 })
			K.slash(I.at + UP * 0.6, I.to + UP * 0.6, I.pal.core, 0.7, 0.2)
			furrow(I, I.at, I.to, 1.4, 0.02)
			local h = scabbard(d, I, (d.left or 1.3) + 0.5)
			h.time = 0.9
			G.act(d, I, "cross", 0.4, 0.08)
			for i, m in I.targets do
				local parts = hang(I, 4)
				local who, was = G.foe(m, 6), m
				T.stand(d, hung(d, "hang" .. i), parts, (d.left or 1.3) + 0.2, function(_h, _dt, t)
					was = if who then G.at(who, was) else was
					for j, p in parts do
						layHang(p, was, j + i, 4.6, out((t - j * 0.03) / 0.08))
					end
				end)
			end
			G.sound("blade.draw", I.at, 0.9, 1.3)
			G.sound("ab.dash", I.at, 0.8, 1.2)
		end,
		-- (around) hairlines all through the air of that place
		net = function(d, I)
			local L = P(I)
			local n = if L.low then 10 else 18
			local r = I.radius
			local g = I.ground(I.at)
			local life = (d.left or 4) + 0.3
			local parts = bars(I, n, 0.12, I.pal.core, life, 0.35)
			local rim = bars(I, 12, 0.24, I.pal.glow, life, 0.35)
			T.stand(d, hung(d, "net"), G.parts(parts, rim), life, function(h, _dt, t)
				for i = 1, n do
					-- (a chord of the ring, each at its own height and slant; one after the other catches the light)
					local a = i * 2.399
					local b = a + pi * (0.7 + 0.25 * sin(i * 1.3))
					local lo, hi = 0.8 + (i % 5) * 1.3, 0.8 + ((i * 3) % 5) * 1.3
					local k = out((t - i * 0.012) / 0.12)
					local p, q = g + round(a) * r + UP * lo, g + round(b) * r + UP * hi
					T.layBar(h.parts[i], p, p:Lerp(q, k))
					h.parts[i].Transparency = 0.5 - 0.45 * max(0, sin(t * 5 - i * 1.1)) ^ 6
				end
				layRing(h.parts, n, 12, g, r, 0, 0.5)
			end)
			G.act(d, I, "spin", 0.5, 0.12)
			for i = 0, 3 do
				K.crescent(CFrame.lookAt(I.at, I.at + round(i * pi / 2)) * A(0, 0, 0.5 - (i % 2)), r * 0.8, I.pal.core, 0.22, 8, 0.6)
			end
			G.sound("blade.swish", I.at, 1, 1.3)
			G.sound("blade.draw", I.at, 0.7, 1.4)
		end,
		line = function(d, I)
			local L = P(I)
			local k = d.k or 1
			-- (one more hangs on it)
			local who, was = G.foe(I.at, 6), I.at
			local parts = hang(I, 1)
			T.stand(d, hung(d, "line" .. #(HUNG[d.n] or {})), parts, 6, function(h, _dt, t)
				was = if who then G.at(who, was) else was
				-- (it shivers a little: it is waiting)
				layHang(h.parts[1], was, k, 5.2 + 0.25 * sin(t * 23 + k), out(t / 0.08))
			end)
			X.cut(L, I.at + UP * 0.6, V(cos(k * 2.4), 0.4, sin(k * 2.4)), 5, 0.6, 0.2)
			G.sound("blade.swish", I.at, 0.5, 1.2 + 0.08 * k)
		end,
		hang = function(d, I)
			ON.sheathe.line(d, I)
			scabbard(d, I, (d.left or 5) + 0.4).time = d.left or 5
			G.act(d, I, "slash", 0.4, 0.08)
			K.slash(I.at - I.dir * 3, I.at + I.dir * 2, I.pal.core, 0.5, 0.18)
		end,
		open = function(d, I)
			local L = P(I)
			local h = T.held(d, "home")
			if h then
				h.shut = true
				h.untilT = os.clock() + 0.4
			end
			local k = d.k or 1
			-- (the click first, then everything at once)
			G.sound("metal.clang", I.caster(), 0.7, 1.7)
			G.act(d, I, "castQ", 0.4, 0.06)
			unhang(d, 0.12)
			Watch.after(0.06, function()
				for i, m in I.targets do
					local n = if L.low then 2 else 3
					for j = 1, n do
						local a = (i + j) * 2.4
						local tilt = 0.5 + 0.45 * sin((i + j) * 1.7)
						X.cut(L, m + UP * (j - 2) * 0.8, V(cos(a) * cos(tilt), sin(tilt), sin(a) * cos(tilt)), 3.6 + 2.4 * k, 0.5 + 0.7 * k, 0.4, { t0 = j * 0.03 })
					end
					blow(I, m, if k > 0.8 then 3 else 2, { ground = false, quiet = i > 1 })
					X.sparks(L, m, 3 + 2 * k, { n = 8 })
				end
				if d.form == "around" then
					for i = 0, 5 do
						X.cut(L, I.at + round(i * 1.9) * I.radius * 0.45 + UP * (i % 3 - 0.5), V(cos(i * 2.4), 0.3 * sin(i * 3), sin(i * 2.4)), I.radius * 0.6, 0.6, 0.34, { t0 = i * 0.02 })
					end
					K.ring(I.ground(I.at), I.radius * 0.6, I.radius, I.pal.core, 0.3, 14, 0.6)
				end
				G.sound("blade.hit", I.at, 1, 0.9)
				G.sound("ab.slam", I.at, 0.4 + 0.4 * k, 1.3)
				if k > 0.8 then
					G.shake(I.at, 0.3, I.me)
				end
			end)
		end,
		gone = function(d, _I)
			unhang(d, 0.15)
			T.drop(d.n, "home", 0.15)
		end,
		miss = Z.miss,
	}

	-- ══ wound up by what you do ══
	-- blows: a coil along your right arm with a fist of steel on its end. hurt: one that stands round you
	ON.spring = {
		coil = function(d, I)
			local life = (d.left or 6) + 0.8
			local hurt = d.form == "hurt"
			local n = if P(I).low then 14 else 26
			local s = G.coil(I, n, if hurt then 0.34 else 0.26, life)
			local head = G.make(I, if hurt then "nail" else "fist", life)
			local h
			h = T.stand(d, "coil", G.parts(s, head), life, function(h_, _dt, t)
				local me, look = I.caster(), G.look(d, I)
				local k = (h_.k or 0) / (h_.of or 6)
				h_.shown = (h_.shown or 0) + (k - (h_.shown or 0)) * 0.3
				local w = h_.shown
				-- (wound tighter it shakes)
				local shake = sin(t * 70) * 0.07 * w
				if h_.let then
					local u = t - h_.let
					local v = out(u / 0.13) * (1 - 0.35 * clamp((u - 0.2) / 0.2, 0, 1))
					local gone = clamp((u - 0.3) / 0.2, 0, 1)
					if hurt then
						-- (it flies open flat, all round)
						G.layCoil(s, I.ground(h_.from) + UP * 2.4, UP, 1.6 * (1 - gone), 1.4, 1.4 + (h_.reach - 1.4) * v, 3, t * 6)
						G.set(head, F(h_.from - UP * 60), 0.1)
					else
						local base = h_.from + h_.dir * 1.2
						local len = (h_.reach - 2) * v
						G.layCoil(s, base, h_.dir, len, 0.9, 1.1, 7, 0)
						G.set(head, CFrame.lookAt(base + h_.dir * (len + 1.2), base + h_.dir * (len + 9)), (2.6 + 2.2 * w) * (1 - gone))
					end
					for _, p in s.parts do
						p.Transparency = gone
					end
					return
				end
				if hurt then
					local tall = 5.4 - 3.6 * w
					G.layCoil(s, I.ground(me) + UP * 0.4, UP, tall, 2.3 + shake, 2.3 + shake, 4.5, w * 5)
					G.set(head, F(me - UP * 60), 0.1)
				else
					local base = me + side(look) * 1.6 + UP * 0.4 - look * 1.2
					local len = 4.6 - 3 * w
					G.layCoil(s, base, look, len, 0.75 + shake, 0.9 + shake, 6, w * 4)
					G.set(head, CFrame.lookAt(base + look * (len + 0.7), base + look * (len + 9)), 1.7 + 0.9 * w)
				end
			end)
			h.of = d.of
			G.sound("armor.rattle", I.at, 0.8, 1.2)
			G.sound("chain.clink", I.at, 0.8, 0.8)
			G.act(d, I, if hurt then "castT" else "castE", 0.4, 0.15)
			K.ring(I.ground(I.at), 1, 5, I.pal.glow, 0.3, 8, 0.4)
		end,
		wind = function(d, I)
			local h = T.held(d, "coil")
			if h then
				h.k = d.k
			end
			local full = d.k == d.of
			G.sound("chain.clink", I.at, 0.7, 0.9 + 0.09 * (d.k or 1))
			if full then
				G.sound("ab.ui.ready", I.at, 0.7, 1)
				hoop(I, I.at, UP, 5, 0.3)
			end
		end,
		let = function(d, I)
			local h = T.held(d, "coil")
			local k = (d.k or 0) / max(1, d.of or 6)
			if h then
				h.let, h.from, h.dir, h.reach = h.t, I.at, I.dir, I.radius
				h.untilT = os.clock() + 0.55
			end
			local L = P(I)
			G.sound("heavy.whoosh", I.at, 0.9, 1.1)
			G.sound("chain.rattle", I.at, 0.7, 1.6)
			if d.form == "hurt" then
				G.act(d, I, "gust", 0.45, 0.13)
				Watch.after(d.time or 0.15, function()
					local g = I.ground(I.at)
					blow(I, g, clamp(math.floor(2.5 + 2 * k), 2, 4), { R = I.radius * 0.7 })
					X.ring(L, g, I.radius)
					X.ring(L, I.at, I.radius * 0.7, { up = false })
					K.debrisAt(I, g, math.floor(3 + 6 * k))
					G.sound("ab.slam", g, 1, 0.9)
					G.shake(g, 0.2 + 0.3 * k, I.me)
				end)
				return
			end
			G.act(d, I, "punch", 0.45, 0.12)
			Watch.after(0.12, function()
				blow(I, I.to, clamp(math.floor(2.5 + 2 * k), 2, 4), { dir = I.dir, along = true })
				hoop(I, I.at + I.dir * I.radius * 0.45, I.dir, 5 + 3 * k, 0.3)
				hoop(I, I.at + I.dir * I.radius * 0.8, I.dir, 7 + 4 * k, 0.32, 0.03)
				for i = -1, 1 do
					X.line(L, I.at + side(I.dir) * i * 1.4, I.to + side(I.dir) * i * 2.4, 0.05, 1.1, 0.3, { grow = true, linger = true })
				end
				furrow(I, I.at + I.dir * 3, I.to, 3)
				G.sound("fist.hit", I.to, 1, 0.65)
				G.sound("metal.clang", I.to, 0.6 + 0.4 * k, 0.7)
				G.shake(I.to, 0.2 + 0.3 * k, I.me)
			end)
		end,
	}

	-- ══ from where you dodged ══
	ON.dodger = {
		ready = function(d, I)
			-- (as many small blades round your feet as you have left)
			local of = d.of or 4
			local life = (d.left or 6) + 0.3
			local set, all = {}, {}
			for _ = 1, of do
				local s = G.make(I, "knife", life)
				table.insert(set, s)
				for _, p in s.parts do
					table.insert(all, p)
				end
			end
			local h = T.stand(d, "left", all, life, function(h_, _dt, t)
				local g = I.ground(I.caster())
				for i, s in set do
					local a = i / of * 2 * pi + t * 2.4
					local size = if i <= (h_.used or 0) then 0.05 else 2.2 * out(t / 0.2)
					G.set(s, lie(g + round(a) * 2.6 + UP * 0.9, (side(round(a)) + UP * 0.1).Unit, UP), size)
				end
			end)
			h.used = 0
			G.sound("blade.draw", I.at, 0.6, 1.5)
		end,
		cut = function(d, I)
			local h = T.held(d, "left")
			if h then
				h.used = d.k
			end
			local L = P(I)
			local r = I.radius
			local g = I.ground(I.at)
			K.ghost(CFrame.lookAt(I.at, I.at + I.dir), I.pal.core, 0.4)
			-- (your weapon goes on without you: once round, where you were)
			local s = G.make(I, cutter(d, "sword"), 1)
			T.stand(d, "cut" .. (d.k or 1), s.parts, 0.62, function(_h, _dt, t)
				local a = into(clamp(t / 0.3, 0, 1)) * 2.2 * pi
				local tip = T.turn(I.dir, a + 1.2)
				local gone = clamp((t - 0.36) / 0.18, 0, 1)
				G.set(s, lie(I.at + tip * 0.7, tip + UP * 0.04, side(tip)), r * out(t / 0.1) * (1 - gone))
			end)
			Watch.after(d.time or 0.2, function()
				K.crescent(CFrame.lookAt(I.at, I.at + I.dir), r, I.pal.core, 0.32, 10, 1.1)
				K.crescent(CFrame.lookAt(I.at, I.at - I.dir), r, I.pal.core, 0.32, 10, 1.1)
				X.dust(L, g, r * 0.8, { n = 7 })
				X.ring(L, g, r)
				G.sound("blade.hit", I.at, 0.9, 0.95)
			end)
			G.sound("heavy.whoosh", I.at, 0.8, 1.1)
		end,
		double = function(d, I)
			local h = T.held(d, "left")
			if h then
				h.used = d.k
			end
			local k = d.k or 1
			-- (you, in light, on guard: everybody goes for it)
			local s = G.figure(I, (d.left or 1.5) + 0.4)
			local w = G.make(I, cutter(d, "sword"), (d.left or 1.5) + 0.4)
			local h2 = T.stand(d, "double" .. k, G.parts(s, w), (d.left or 1.5) + 0.3, function(h_, _dt, t)
				local swing = if h_.strike then out((t - h_.strike) / 0.16) else 0
				local turned = -swing * 2 * pi
				G.pose(s, I.at + UP * 0.05 * sin(t * 5), I.dir, { lean = 0.12 + 0.1 * swing, step = 0.4, arm = 1.25 - 0.3 * swing, turn = turned })
				local hand, way = G.handOf(s)
				G.set(w, lie(hand, way + UP * (0.7 - 0.7 * swing), if swing > 0 then side(V(way.X, 0, way.Z) + V(1e-3, 0, 0)) else UP), 5 + 4 * swing)
				if h_.strike then
					local gone = clamp((t - h_.strike - 0.2) / 0.2, 0, 1)
					for _, p in s.parts do
						p.Transparency = 0.1 + 0.9 * gone
					end
				end
			end)
			h2.life = d.left
			K.ring(I.ground(I.at), I.radius * 0.4, I.radius, I.pal.glow, 0.5, 12, 0.4)
			G.sound("magic.poof", I.at, 0.7, 1.1)
		end,
		strikes = function(d, I)
			local h = T.held(d, "double" .. (d.k or 1))
			if h then
				h.strike = h.t
				h.untilT = os.clock() + 0.42
			end
			local g = I.ground(I.at)
			K.crescent(CFrame.lookAt(I.at, I.at + I.dir), I.radius, I.pal.core, 0.3, 10, 1.1)
			K.crescent(CFrame.lookAt(I.at, I.at - I.dir), I.radius, I.pal.core, 0.3, 10, 1.1)
			blow(I, g + UP, 3, { R = I.radius * 0.5 })
			G.sound("blade.hit", I.at, 0.9, 1)
			G.sound("heavy.whoosh", I.at, 0.8, 1)
		end,
		spark = function(d, I)
			local h = T.held(d, "left")
			if h then
				h.used = d.k
			end
			local g = I.ground(I.at)
			local life = (d.left or 6) + 0.2
			local s = G.make(I, "crystal", life)
			local rim = bars(I, 8, 0.26, I.pal.core, life, 0.1)
			local first = #s.parts
			T.stand(d, "spark" .. (d.k or 1), G.parts(s, rim), life, function(h_, _dt, t)
				G.set(s, F(g + UP * (0.5 + 0.25 * sin(t * 3))) * A(0, t * 1.6, 0), 4.6 * out(t / 0.2))
				layRing(h_.parts, first, 8, g, I.radius * out(t / 0.25), t * 1.2)
			end)
			X.sparks(P(I), g + UP, 3, { n = 8 })
			G.sound("volt.zap", I.at, 0.6, 1.2)
		end,
		burst = function(d, I)
			T.drop(d.n, "spark" .. (d.k or 1), 0.05)
			local g = I.ground(I.at)
			blow(I, g, 3, { R = I.radius * 0.8, spikes = "crystal", throw = UP })
			K.debrisAt(I, g, 5)
			G.sound("frost.shatter", g, 0.8, 1)
			G.sound("ab.hit.heavy", g, 0.9, 1)
		end,
		out = function(d, _I)
			T.drop(d.n, "spark" .. (d.k or 1), 0.3)
		end,
	}

	-- ══ to the beat ══
	-- a ring that closes on your feet, over and over: when it is home, strike
	ON.dance = {
		begin = function(d, I)
			local life = d.left or 5
			local beat = d.time or 0.8
			local n = 14
			local parts = bars(I, n * 2 + 8, 0.4, I.pal.core, life, 0.05)
			for i = n * 2 + 1, n * 2 + 8 do
				parts[i].Color = GOLD
			end
			local h = T.stand(d, "beat", parts, life, function(h_, _dt, t)
				local g = I.ground(I.caster())
				local k = (t / beat) % 1
				-- (it comes in fast at the end: the last bit is what you listen for)
				local r = 2.4 + 6.4 * (1 - k) ^ 1.25
				layRing(h_.parts, 0, n, g, r, t * 0.8, 0.72)
				layRing(h_.parts, n, n, g, r + 0.9, -t * 0.8, 0.3)
				layRing(h_.parts, n * 2, 8, g, 2.4 * (if k < 0.18 then 1.25 - k else 1), 0, 0.8)
				local i = math.floor(t / beat)
				if i ~= h_.i then
					h_.i = i
					if i > 0 then
						K.ring(g, 2, 4.6, GOLD, 0.2, 10, 0.6)
						G.sound("blunt.hit", g, 0.8, 0.62)
						G.sound("shield.bang", g, 0.35, 0.5)
					end
				end
			end)
			h.beat = beat
			G.act(d, I, "castT", 0.5, 0.2)
			G.sound("bell.hit", I.at, 0.7, 0.8)
		end,
		on = function(d, I)
			local L = P(I)
			local k = min(6, d.k or 1)
			local g = I.ground(I.at)
			local r = I.radius
			-- (a flower of blades: one more petal each time you hit the beat)
			local n = if L.low then min(4, 2 + k) else 3 + k
			local set, all = {}, {}
			for _ = 1, n do
				local s = G.make(I, "knife", 0.9)
				table.insert(set, s)
				for _, p in s.parts do
					table.insert(all, p)
				end
			end
			T.stand(d, "petals" .. k, all, 0.55, function(_h, _dt, t)
				local u = out(t / 0.14)
				local gone = clamp((t - 0.28) / 0.22, 0, 1)
				for i, s in set do
					local w = T.turn(I.dir, i / n * 2 * pi + 0.3 * u)
					local tip = (w + UP * (0.28 - 0.1 * u)).Unit
					G.set(s, lie(I.at + w * (0.8 + (r - 5) * 0.5 * u) - UP * 0.6, tip, side(w)), r * 0.62 * u * (1 - gone))
				end
			end)
			X.ring(L, g, r)
			blow(I, g, if k >= 4 then 3 else 2, { R = r * 0.4 })
			hoop(I, I.at, UP, 4 + k, 0.28)
			G.sound("blade.swish", I.at, 0.9, 0.9 + 0.07 * k)
			G.sound("bell.chime", I.at, 0.5, 0.8 + 0.12 * k)
		end,
		off = function(_d, I)
			X.dust(P(I), I.ground(I.at), 3, { n = 4 })
			G.sound("wood.smack", I.at, 0.5, 0.6)
		end,
		["end"] = function(d, I)
			T.drop(d.n, "beat", 0.2)
			if (d.k or 0) >= 4 then
				hoop(I, I.ground(I.at) + UP * 2, UP, 9, 0.4)
				G.sound("bell.ring", I.at, 0.6, 1)
			end
		end,
	}

	-- ══ the weakest first ══
	ON.finish = {
		-- (a blade as long as a cart hangs over it)
		mark = function(d, I)
			local time = d.time or 0.3
			local who, was = G.foe(I.at, 6), I.at
			local s = G.make(I, cutter(d, "sword"), 1.6)
			local _, tall = G.bulk(who)
			local h = T.stand(d, "over", s.parts, 1.3, function(h_, _dt, t)
				was = if who and not h_.down then G.at(who, was) else was
				local g = I.ground(was)
				local size = 9 + min(8, tall * 0.4)
				local high = tall + 5.5
				local fall = if h_.down then into((t - h_.down) / 0.09) else 0
				local gone = clamp((t - (h_.down or 9) - 0.45) / 0.3, 0, 1)
				-- (its point down; it drops to half its length in the floor)
				local y = (high + size) * (1 - fall) + size * 0.74 * fall
				G.set(s, lie(g + UP * (y + 0.4 * sin(t * 9) * (1 - fall)), -UP, side(I.dir)), size * out(t / 0.12) * (1 - gone))
			end)
			h.time = time
			K.ring(I.ground(I.at), 6, 2, I.pal.core, time, 10, 0.5)
			G.sound("blade.draw", I.at, 0.9, 0.8)
			G.act(d, I, "lunge", 0.5, time)
		end,
		leap = function(_d, I)
			X.smear(P(I), I.at, I.to + UP * 3, { w = 1.2, n = 10, life = 0.2, bend = UP * 5 })
			X.clones(P(I), 2, { life = 0.3 })
			G.sound("ab.dash", I.at, 0.8, 1.1)
		end,
		fall = function(d, I)
			local h = T.held(d, "over")
			if h then
				h.down = h.t
				h.untilT = os.clock() + 0.8
			end
			local L = P(I)
			local g = I.ground(I.at)
			G.act(d, I, "overhead", 0.5, 0.05)
			Watch.after(0.07, function()
				blow(I, g, 4, { R = 5.5, spikes = "stone", dir = -UP })
				X.cut(L, I.at + UP * 2, UP, 9, 1.3, 0.3)
				G.sound("heavy.hit", g, 1, 0.8)
				G.sound("blade.hit", g, 1, 0.75)
				G.shake(g, 0.35, I.me)
				if d.k == 1 then
					-- (it is gone, and your key is back)
					hoop(I, g + UP * 2, UP, 8, 0.4)
					hoop(I, g + UP * 4, UP, 5, 0.4, 0.05)
					G.sound("ab.ui.ready", I.at, 0.9, 1.1)
					G.sound("bell.chime", I.at, 0.7, 1.2)
				end
			end)
		end,
		-- (reap) a scythe with your whole reach, once round
		wind = function(d, I)
			local time = d.time or 0.32
			local r = I.radius
			local s = G.make(I, "scythe", 1.6)
			local h = T.stand(d, "scythe", s.parts, 1.3, function(h_, _dt, t)
				local me = I.caster()
				local a = if h_.go then 2.1 + out((t - h_.go) / 0.24) * 2.1 * pi else 1.2 + 0.9 * out(t / time)
				local gone = clamp((t - (h_.go or 9) - 0.3) / 0.2, 0, 1)
				local tip = T.turn(I.dir, a)
				-- (its blade looks the way it goes, and lies flat)
				G.set(s, lie(me + tip * 0.6 - UP * 0.9, tip + UP * (if h_.go then 0.02 else 0.45), T.turn(tip, pi / 2)), r * 0.82 * out(t / 0.16) * (1 - gone))
			end)
			h.r = r
			K.ring(I.ground(I.at), r, r * 0.96, I.pal.glow, time, 16, 0.5)
			G.act(d, I, "spin", 0.7, time)
			G.sound("blade.draw", I.at, 0.9, 0.6)
			G.sound("wind.suck", I.at, 0.6, 0.8)
		end,
		reap = function(d, I)
			local h = T.held(d, "scythe")
			if h then
				h.go = h.t
				h.untilT = os.clock() + 0.6
			end
			local L = P(I)
			local r = I.radius
			local g = I.ground(I.at)
			for i = 0, 1 do
				K.crescent(CFrame.lookAt(I.at, I.at + T.turn(I.dir, i * pi)), r, I.pal.core, 0.36, 12, 1.6)
			end
			X.ring(L, g, r)
			X.dust(L, g, r * 0.9, { n = 10 })
			for i, m in I.targets do
				-- (whoever was nearly down)
				X.cut(L, m, side(Z.flatWay(I.at, m)) + UP * 0.15, 6, 1.3, 0.4, { t0 = 0.05 })
				blow(I, m, 3, { ground = false, quiet = i > 1 })
			end
			G.sound("heavy.whoosh", I.at, 1, 0.65)
			G.sound("blade.hit", I.at, 1, 0.7)
			G.shake(I.at, 0.3, I.me)
			if (d.k or 0) > 0 then
				hoop(I, I.at, UP, 9, 0.4, 0.1)
				G.sound("ab.ui.ready", I.at, 0.9, 1)
			end
		end,
		miss = Z.miss,
	}
end
