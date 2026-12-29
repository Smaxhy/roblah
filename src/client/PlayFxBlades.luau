--[[
	PLAYS OF BLADE AND BODY, DRAWN (BitLeveling, ORIGINAL). server/HunterLive/PlaysBlades does them;
	every beat it says ({ fx = "play", play, form, ev, at?, to?, dir?, ... }) comes to ON[play][ev](d, I).
	d: the message. I: what a drawing needs (I.at, I.to, I.dir, I.radius, I.pal, I.caster(), I.ground(at)).
	K: client/SkillFx's tools in the caster's own hand (client/FxHands). T: client/PlayFx's: stand, drop,
	solid, bar, edge, up, land, small, points, made, layBar, turn, model. G: things with weight, built from
	wedges and tubes of steel or stone (client/PlayFxBladesKit).

	How a beat reads: the thing itself first (a sword as long as a street, a plough, a chain), then what it
	did to the ground, and light only along its edge and where it struck.
]]
local Kit = require(script.Parent:WaitForChild("PlayFxBladesKit")) :: any
local X = require(script.Parent:WaitForChild("FxPieces")) :: any
local Watch = require(script.Parent:WaitForChild("FxWatch")) :: any

return function(ON: { [string]: { [string]: (any, any) -> () } }, _BODY: any, K: any, T: any)
	local V = Vector3.new
	local F, A = CFrame.new, CFrame.Angles
	local UP = V(0, 1, 0)
	local pi, sin, cos, max, min, clamp = math.pi, math.sin, math.cos, math.max, math.min, math.clamp
	local G = Kit.join(K, T)
	local out, into = G.out, G.into

	local function P(I: any): any
		return K.lookOf(I)
	end
	-- a blow where it lands: 1 a nick .. 6 the end of the world (client/FxPieces.blow)
	local function blow(I: any, at: Vector3, weight: number, o: any?)
		X.blow(P(I), at, weight, o)
	end
	local function side(dir: Vector3): Vector3
		return V(-dir.Z, 0, dir.X)
	end
	-- how a weapon lies: its grip here, its point that way, cutting toward `cut`
	local function lie(at: Vector3, tip: Vector3, cut: Vector3): CFrame
		local y = tip.Unit
		local z = cut - y * cut:Dot(y)
		z = if z.Magnitude > 1e-3 then z.Unit else (V(0, 0, 1) - y * y.Z).Unit
		return CFrame.fromMatrix(at, y:Cross(z), y, z)
	end
	-- a ring that stands up and looks that way: what was thrown went through it
	local function hoop(I: any, at: Vector3, dir: Vector3, r: number, life: number, wait: number?)
		local L = P(I)
		local n = 9
		local cf = CFrame.lookAt(at, at + dir)
		for i = 1, n do
			local a, b = i / n * 2 * pi, (i + 0.72) / n * 2 * pi
			local p, q = V(cos(a), sin(a), 0), V(cos(b), sin(b), 0)
			X.line(L, cf * (p * r * 0.45), cf * (q * r * 0.45), 0.34, 0.12, life, { t0 = wait, color = L.hot, color1 = L.hue, bright = 3, move = cf:VectorToWorldSpace((p + q) / 2) * r * 0.62 })
		end
	end
	-- the floor torn up along a way
	local function furrow(I: any, a: Vector3, b: Vector3, w: number, wait: number?)
		local L = P(I)
		local way = b - a
		local len = V(way.X, 0, way.Z).Magnitude
		if len < 2 then
			return
		end
		local dir = V(way.X, 0, way.Z).Unit
		local n = clamp(math.floor(len / 2.4), 2, if L.low then 6 else 12)
		for i = 1, n do
			local at = I.ground(a + dir * (len * i / n))
			for _, s in { -1, 1 } do
				K.spike(at + side(dir) * s * (w * 0.5 + (i % 2) * 0.3), 0.8 + (i % 3) * 0.45, 0.7, X.floorColor(at), Enum.Material.Slate, 0.5 + i * 0.03, side(dir) * s * 0.75, (wait or 0) + i / n * 0.16)
			end
		end
		X.dust(L, a:Lerp(b, 0.5), min(8, len * 0.4), { t0 = wait, n = 6 })
	end
	-- star-shaped: where a body hit something hard
	local function smack(I: any, at: Vector3, weight: number)
		blow(I, at, weight, { ground = false, quiet = weight < 3 })
	end
	-- the blow that found nobody
	local function miss(d: any, I: any)
		G.act(d, I, "slash", 0.4, 0.14)
		G.sound("heavy.whoosh", I.at, 0.5, 1.1)
		local r = clamp((I.to - I.at).Magnitude, 6, 14)
		K.crescent(CFrame.lookAt(I.at, I.at + I.dir) * A(0, 0, 0.2), r, I.pal.glow, 0.25, 6, 0.6)
		X.line(P(I), I.at + I.dir * 2, I.at + I.dir * r, 0.3, 0.05, 0.25, { grow = true })
	end

	-- ══ a wire ══
	ON.thread = {
		fix = function(d, I)
			-- (a peg in the floor, and a wire that runs from it to your hand for as long as it waits)
			local at = I.ground(I.at)
			local peg = T.bar(at, at + V(0, 3.4, 0), 0.34, I.pal.dark or I.pal.glow, d.left, Enum.Material.Metal)
			local wire = T.bar(at + V(0, 3, 0), at + V(0, 3, 1), 0.12, I.pal.core, d.left, Enum.Material.Neon, 0.15)
			local under = T.bar(at + V(0, 0.1, 0), at + V(0, 0.1, 1), 0.2, I.pal.glow, d.left, Enum.Material.Neon, 0.55)
			T.stand(d, "wire", { peg, wire, under }, d.left, function(h, _dt, _t)
				local me = I.caster()
				local g = I.ground(me)
				T.layBar(h.parts[2], at + V(0, 3, 0), me + V(0, 0.6, 0))
				T.layBar(h.parts[3], at + V(0, 0.1, 0), g + V(0, 0.1, 0))
			end)
			K.sound("cast", I.at, 0.4, 1.3)
		end,
		pull = function(d, I)
			T.drop(d.n, "wire", 0.1)
			local a, b = I.ground(I.at), I.ground(I.to)
			G.sound("blade.swish", (I.at + I.to) / 2, 0.8, 1.2)
			for i = 0, 2 do
				K.slash(a + V(0, 1.4 + i * 1.3, 0), b + V(0, 1.4 + i * 1.3, 0), I.pal.core, 1.1 - i * 0.25, 0.26 + i * 0.05)
			end
			T.land(I, (I.at + I.to) / 2, clamp((I.to - I.at).Magnitude / 2, 4, 14), 1)
			T.small(I, I.to)
		end,
	}

	-- ══ the weapon, the size of a house ══
	-- where it is while nobody swings it: up over the right shoulder, leaning out ahead
	local function atRest(me: Vector3, look: Vector3): CFrame
		local r = side(look)
		return lie(me + r * 1.7 + look * 0.5 + V(0, -0.3, 0), look * 0.62 + r * 0.5 + UP * 0.9, look - UP * 0.4)
	end
	-- the swing `u` seconds after it began, landing at `land` seconds
	local function swung(me: Vector3, look: Vector3, way: number, u: number, land: number): CFrame
		local k = clamp((u - land * 0.25) / (land * 1.5), 0, 1)
		k = k * k * (3 - 2 * k)
		local a = (1.95 - 3.8 * k) * way
		local tip = (look * cos(a) + side(look) * sin(a) + UP * (0.05 + 0.1 * (1 - k))).Unit
		local cut = (look * -sin(a) + side(look) * cos(a)) * -way
		return lie(me + look * 0.9 + V(0, 0.1, 0), tip, cut)
	end
	local function dropped(me: Vector3, look: Vector3, u: number, land: number, low: number): CFrame
		local k = into(clamp((u - land * 0.2) / (land * 0.8), 0, 1))
		local a = 1.95 - (1.95 + low) * k
		return lie(me + look * 0.9 + V(0, 0.4 - k * 0.6, 0), look * cos(a) + UP * sin(a), look * sin(a) - UP * cos(a))
	end
	local function strike(d: any, I: any, down: boolean)
		local h = T.held(d, "huge")
		if h then
			h.move = { t = h.t, down = down, way = d.k or 1, land = d.time or 0.15, look = I.dir }
		end
		local L = P(I)
		local r = I.radius
		if down then
			G.act(d, I, "overhead", 0.6, 0.18)
			G.sound("heavy.whoosh", I.at, 0.9, 0.62)
			Watch.after((d.time or 0.15) + 0.01, function()
				local a, b = I.ground(I.at + I.dir * 3), I.ground(I.at + I.dir * r)
				blow(I, I.ground(I.at + I.dir * r * 0.66), 4, { dir = I.dir, along = true })
				furrow(I, a, b, 2.6)
				K.debrisAt(I, b, 7)
				X.wave(L, a, I.dir, r, 5)
				G.sound("heavy.hit", b, 0.9, 0.7)
				G.sound("earth.crack", b, 0.9, 0.8)
				G.shake(b, 0.5, I.me)
			end)
			return
		end
		G.act(d, I, "sweep", 0.45, 0.15)
		G.sound("heavy.whoosh", I.at, 0.75, 0.75)
		Watch.after((d.time or 0.15) * 0.55, function()
			local cf = CFrame.lookAt(I.at, I.at + I.dir) * A(0, 0, 0.12 * (d.k or 1))
			K.crescent(cf, r, I.pal.core, 0.34, 8, 1.3)
			-- (the wind of it lifts the dust all along)
			X.dust(L, I.at + I.dir * r * 0.7, r * 0.45, { n = 6 })
			for i = -1, 1 do
				local a = i * 0.6
				local way = T.turn(I.dir, a)
				X.line(L, I.ground(I.at + way * r * 0.55), I.ground(I.at + way * r * 1.05), 0.5, 0.05, 0.3, { grow = true, linger = true })
			end
		end)
	end
	ON.grown = {
		grow = function(d, I)
			local life = (d.left or 6) + 1
			-- (the very thing they hold: a bow grows a bow, a book a book)
			local s = G.make(I, G.ownOf(T.model(d), "sword"), life)
			local full = I.radius + 1.5
			local from: CFrame? = nil
			local h = T.stand(d, "huge", s.parts, life, function(h, _dt, t)
				local me, look = I.caster(), G.look(d, I)
				local cf = atRest(me, look)
				local grown = full * 0.62 * out(t / 0.22)
				local m = h.move
				if h.away then
					grown = full * 0.62 * (1 - into((t - h.away) / 0.2))
				elseif m then
					local u = t - m.t
					local stay = if m.down then 0.62 else m.land * 1.75 + 0.06
					local pose = if m.down then dropped(me, m.look, u, m.land, 0.09) else swung(me, m.look, m.way, u, m.land)
					local k = clamp(u / 0.05, 0, 1) * (1 - clamp((u - stay) / 0.22, 0, 1))
					cf = cf:Lerp(pose, k)
					grown = max(grown, full * 0.62) + full * 0.38 * k * (1 + 0.1 * sin(clamp(u / m.land, 0, 1) * pi))
					if u > stay + 0.22 then
						h.move = nil
					end
				end
				if from then
					cf = from:Lerp(cf, 0.7)
				end
				from = cf
				G.set(s, cf, grown)
			end)
			h.shape = s
			K.ring(I.ground(I.at), 1, 5, I.pal.glow, 0.35, 8, 0.4)
			G.sound("blade.draw", I.at, 0.8, 0.6)
		end,
		swing = function(d, I)
			strike(d, I, false)
		end,
		smash = function(d, I)
			strike(d, I, true)
		end,
		shrink = function(d, I)
			local h = T.held(d, "huge")
			if h then
				h.away = h.t
				h.untilT = os.clock() + 0.24
			end
			G.sound("blade.swish", I.at, 0.4, 1.4)
		end,
		-- (the shield) it stands on its foot before you, its back to you
		door = function(d, I)
			local life = (d.left or 3) + 1.2
			local s = G.make(I, "shield", life)
			local tall, full = I.radius, d.time or 1.3
			local h = T.stand(d, "door", s.parts, life, function(h, _dt, t)
				local me, look = I.caster(), G.look(d, I)
				local size = tall * (0.36 + 0.64 * out(t / full))
				local foot = I.ground(me) + look * (2.6 + size * 0.04)
				local tip = 0
				if h.fall then
					local u = clamp((t - h.fall) / 0.2, 0, 1)
					look, size, foot = h.look, h.size, h.foot
					tip = into(u) * (pi / 2 - 0.05)
					local gone = clamp((t - h.fall - 0.75) / 0.25, 0, 1)
					foot -= UP * gone * 1.5
					G.clear(s, gone)
				elseif I.me then
					-- (you look through your own)
					G.clear(s, clamp(t / 0.3, 0, 1) * 0.5)
				end
				h.size, h.foot = size, foot
				-- (it tips over its lower edge)
				local cf = CFrame.lookAt(foot, foot + look) * A(-tip, 0, 0) * F(0, size * 0.5, 0)
				if h.rang then
					cf *= F(0, 0, 0.5 * max(0, 1 - (t - h.rang) * 6))
				end
				G.set(s, cf, size)
			end)
			h.shape = s
			G.act(d, I, "bash", 0.45, 0.2)
			G.sound("shield.bang", I.at, 0.8, 0.7)
			G.sound("armor.rattle", I.at, 0.6, 0.8)
			K.ring(I.ground(I.at + I.dir * 3), 1, 6, I.pal.glow, 0.35, 8, 0.4)
		end,
		rang = function(d, I)
			local h = T.held(d, "door")
			if h then
				h.rang = h.t
			end
			local at = I.at + I.dir * 3.4 + UP * 1.4
			G.sound("shield.hit", at, 0.8, 0.75)
			X.sparks(P(I), at, 3, { dir = I.dir, spread = 60, n = 12 })
			hoop(I, at + I.dir * 0.6, I.dir, 5, 0.32)
		end,
		fall = function(d, I)
			local h = T.held(d, "door")
			if h then
				h.look, h.fall = I.dir, h.t
				h.untilT = os.clock() + 1.05
			end
			G.act(d, I, "bash", 0.4, 0.12)
			G.sound("heavy.whoosh", I.at, 0.8, 0.55)
			local L = P(I)
			Watch.after(0.2, function()
				local len, w = I.radius, (d.width or 12) / 2
				local mid = I.ground(I.at + I.dir * (2.6 + len * 0.5))
				blow(I, mid, if (d.k or 1) > 0.9 then 4 else 3, { R = len * 0.5, dir = I.dir })
				-- (the air it pushes out from under it, on every side)
				for i = 0, 9 do
					local a = i / 10 * 2 * pi
					local way = I.dir * cos(a) * len * 0.5 + side(I.dir) * sin(a) * w
					X.line(L, mid + way, mid + way * 1.5 + UP * 0.3, 0.6, 0.05, 0.4, { grow = true, linger = true })
					if i % 2 == 0 then
						X.dust(L, mid + way, 3, { n = 3 })
					end
				end
				K.debrisAt(I, mid + I.dir * len * 0.5, 6)
				G.sound("shield.bang", mid, 1, 0.5)
				G.sound("earth.quake", mid, 0.8, 0.9)
				G.shake(mid, 0.3 + 0.3 * (d.k or 1), I.me)
			end)
		end,
	}

	-- ══ foes sent somewhere ══
	-- the head of a ram, out of your hand and dead stopped where it hits
	local function ram(d: any, I: any, to: Vector3, time: number, tall: number)
		local s = G.make(I, "fist", 0.9)
		local from = I.at + I.dir * 1.4
		local stop = to - I.dir * (1.2 + tall * 0.5)
		if (stop - from):Dot(I.dir) < 0 then
			stop = from
		end
		T.stand(d, "ram", s.parts, 0.75, function(_h, _dt, t)
			local k = into(t / time)
			local gone = clamp((t - time - 0.14) / 0.28, 0, 1)
			local at = from:Lerp(stop, k) - I.dir * gone * 2.5
			G.set(s, CFrame.lookAt(at, at + I.dir) * A(0, 0, (1 - k) * 1.2), tall * (0.45 + 0.55 * k) * (1 - gone))
		end)
		for i = -1, 1 do
			X.line(P(I), from + side(I.dir) * i * tall * 0.4 - I.dir * 2, stop + side(I.dir) * i * tall * 0.4, 0.04, 0.4, time + 0.16, { grow = true })
		end
	end
	-- a body in flight: rings it went through, its wake, the floor under it
	local function flight(I: any, a: Vector3, b: Vector3, time: number, m: any)
		local L = P(I)
		local way = b - a
		local len = way.Magnitude
		if len < 1 then
			return
		end
		local dir = way.Unit
		for i = 1, clamp(math.floor(len / 6), 1, 4) do
			hoop(I, a:Lerp(b, (i - 0.6) / clamp(math.floor(len / 6), 1, 4)), dir, 5.2 - i * 0.6, 0.34, time * (i - 0.6) / 4)
		end
		local function at(t: number): Vector3
			return if m then G.at(m, a:Lerp(b, clamp(t / time, 0, 1))) else a:Lerp(b, clamp(t / time, 0, 1))
		end
		for i = -1, 1 do
			X.tail(L, function(t: number): Vector3
				return a:Lerp(b, clamp(t / time, 0, 1)) + side(dir) * i * 1.1 + UP * (0.4 - math.abs(i) * 0.5)
			end, time, { lag = 0.22, w = if i == 0 then 1.6 else 0.7 })
		end
		local _ = at
		furrow(I, a, b, 2.4, 0.04)
	end
	ON.bowl = {
		knock = function(d, I)
			local style = if d.form == "row" then "bash" else "punch"
			G.act(d, I, style, 0.5, d.time or 0.15)
			G.sound("blunt.whoosh", I.at, 0.8, 0.8)
			ram(d, I, I.to, d.time or 0.15, 3.4)
			Watch.after(d.time or 0.15, function()
				smack(I, I.to - I.dir, 3)
				hoop(I, I.to, I.dir, 5.5, 0.3)
				G.sound("heavy.hit", I.to, 0.9, 0.85)
			end)
		end,
		fly = function(_d, I)
			flight(I, I.at, I.to, _d.time or 0.3, nil)
			G.sound("wind.burst", I.at, 0.7, 1.1)
		end,
		through = function(_d, I)
			-- (it doesn't move: the blow comes out at its back)
			local L = P(I)
			local len = (I.to - I.at).Magnitude
			for i = 1, 3 do
				hoop(I, I.at + I.dir * (1.5 + i * len * 0.24), I.dir, 3 + i * 1.6, 0.36, i * 0.045)
			end
			for i = -2, 2 do
				X.line(L, I.at + V(0, i * 0.3, 0), I.at + T.turn(I.dir, i * 0.16) * len + V(0, i * 0.4, 0), 1, 0.05, 0.36, { grow = true, linger = true })
			end
			furrow(I, I.at + I.dir * 2, I.to, 3.4, 0.05)
			G.sound("blunt.hit", I.at, 1, 0.6)
		end,
		pin = function(d, I)
			smack(I, I.at, 3)
			for i = 0, 4 do
				local a = i / 5 * 2 * pi
				X.line(P(I), I.at, I.at + (side(I.dir) * cos(a) + UP * sin(a)) * 4.5, 0.5, 0.04, 0.24, { grow = true })
			end
			G.sound("blunt.hit", I.at, 0.9, 1 + 0.08 * (d.k or 1))
			G.sound("wood.smack", I.at, 0.7, 1.2)
		end,
		wall = function(_d, I)
			-- (the wall itself is struck: a star of cracks on it, and what comes loose)
			local L = P(I)
			local at = I.at + I.dir * 1.8
			for i = 0, 8 do
				local a = i / 9 * 2 * pi + 0.2
				local r = 3.4 + (i % 3) * 1.3
				local way = side(I.dir) * cos(a) + UP * sin(a)
				X.line(L, at, at + way * r, 0.55, 0.04, 0.9, { grow = true, linger = true, color = X.floorColor(at):Lerp(Color3.new(0, 0, 0), 0.6), color1 = L.hue, bright = 1 })
			end
			blow(I, I.at, 4, { ground = false })
			hoop(I, at - I.dir * 0.4, -I.dir, 7, 0.4)
			K.debrisAt(I, at, 9)
			G.sound("blunt.hit", at, 1, 0.55)
			G.sound("earth.crack", at, 1, 0.8)
			G.shake(at, 0.4, I.me)
		end,
		stop = function(_d, I)
			X.dust(P(I), I.ground(I.at), 5, { n = 7 })
			K.ring(I.ground(I.at), 1, 5, I.pal.glow, 0.35, 8, 0.4)
			G.sound("blunt.hit", I.at, 0.6, 0.8)
		end,
		topple = function(d, I)
			-- (each falls on the next: the arc it fell in, drawn as long as it is tall)
			local L = P(I)
			local n = d.k or 1
			local a, b = I.ground(I.at), I.ground(I.to)
			local tall = clamp((d.radius or 1) * 5, 4, 12)
			local s = G.slab(I, a, tall, 2.4 + n * 0.12, 1.1)
			T.stand(d, "domino" .. n, s.parts, 0.85, function(_h, _dt, t)
				-- (a slab of the floor stood up behind it and gone over with it)
				local k = into(t / 0.15)
				local gone = clamp((t - 0.5) / 0.3, 0, 1)
				local foot = a - I.dir * 1.7 - UP * gone * 2
				G.set(s, CFrame.lookAt(foot, foot + I.dir) * A(pi / 2 * (1 - k) - 0.05, 0, 0) * F(0, 0.6, -tall / 2) * A(0, pi, 0), 1)
			end)
			Watch.after(0.13, function()
				local at = a:Lerp(b, 0.6)
				blow(I, at, if n >= 4 then 4 else 3, { dir = I.dir, quiet = n < 3 })
				G.sound("wood.smack", at, 0.8, 0.75 + n * 0.08)
				G.sound("earth.crack", at, 0.7, 0.8 + n * 0.06)
			end)
			local _ = L
		end,
		miss = miss,
	}

	-- up it goes: the arc of the blow from your feet to over its head, and the ring that says when
	local function closing(d: any, I: any, at: Vector3, time: number, m: any)
		local n = 10
		local parts = {}
		for i = 1, n * 2 do
			local bar = T.bar(at, at + V(0, 0, 1), if i > n then 0.34 else 0.2, if i > n then I.pal.core else I.pal.glow, time + 0.4, Enum.Material.Neon, if i > n then 0.1 else 0.45)
			table.insert(parts, bar)
		end
		T.stand(d, "when", parts, time + 0.05, function(h, _dt, t)
			local c = I.ground(if m then G.at(m, at) else at)
			local k = clamp(t / time, 0, 1)
			local r = 6.4 - 4.8 * k
			-- (the broad one closes on the small one: from there on is the time to press)
			for i = 1, n do
				local a, b = i / n * 2 * pi + t, (i + 0.6) / n * 2 * pi + t
				T.layBar(h.parts[n + i], c + V(cos(a), 0.05, sin(a)) * r, c + V(cos(b), 0.05, sin(b)) * r)
				T.layBar(h.parts[i], c + V(cos(a), 0.03, sin(a)) * 3.8, c + V(cos(b), 0.03, sin(b)) * 3.8)
				if k > 0.42 and not h.bright then
					h.parts[n + i].Color = (h.gold or Color3.fromRGB(255, 214, 110)) -- art: gold light of a held blow
				end
			end
			h.bright = k > 0.42
		end)
	end
	ON.juggle = {
		up = function(d, I)
			local L = P(I)
			local m = G.foe(I.to, 6)
			local g = I.ground(I.to)
			local big = d.of == "big"
			local high = max(9, d.radius or 0)
			local k = d.k or 1
			if d.form == "kick" then
				G.act(d, I, "rising", 0.5, 0.1)
			elseif d.form == "rise" then
				G.act(d, I, "rising", 0.55, 0.12)
			else
				G.act(d, I, if k == 1 then "uppercut" else "rising", 0.5, 0.1)
			end
			-- (the arc: a blade that comes up out of the floor before you and over its head)
			local kind = if d.form == "kick" then "boot" else G.weaponOf(T.model(d), "sword")
			local s = G.make(I, if kind == "shield" then "sword" else kind, 0.8)
			local look = I.dir
			local foot = I.at + V(0, -1, 0)
			local reach = clamp((g - I.ground(I.at)).Magnitude + 3, 7, 13)
			T.stand(d, "rise" .. k, s.parts, 0.5, function(_h, _dt, t)
				local u = out(t / 0.17)
				local a = -0.5 + 2.25 * u
				local gone = clamp((t - 0.24) / 0.2, 0, 1)
				local tip = look * cos(a) + UP * sin(a)
				local at = (if d.form == "rise" then I.caster() + V(0, -1, 0) else foot) + look * (0.8 + 0.6 * u) + UP * u * 1.5
				if kind == "boot" then
					-- (sole up, from under it)
					G.set(s, lie(at + tip * 0.6, tip, look * sin(a) - UP * cos(a)), 6.4 * (1 - gone))
				elseif kind == "fist" then
					G.set(s, CFrame.lookAt(at + tip * reach * 0.62, at + tip * reach), 3.2 * (1 - gone))
				else
					G.set(s, lie(at, tip, UP * cos(a) - look * sin(a)), reach * 1.05 * (1 - gone))
				end
			end)
			-- (standing up, seen from the side it was swung on)
			local cf = CFrame.fromMatrix(I.at + look * 1.5 + UP * 1.5, UP, side(look), -look)
			K.crescent(cf, reach * 0.95, I.pal.core, 0.32, 8, 1.1)
			Watch.after(0.05, function()
				blow(I, I.to, if big then 3 else 2, { dir = UP, throw = UP })
				-- (the wind that carries it)
				for i = 0, 5 do
					local a = i / 6 * 2 * pi
					local r = 1.2 + (i % 2) * 0.9
					X.line(L, g + V(cos(a) * r, 0, sin(a) * r), g + V(cos(a) * r * 0.5, high * (0.7 + (i % 3) * 0.15), sin(a) * r * 0.5), 0.7, 0.05, 0.5, { grow = true, fold = true })
				end
				X.dust(L, g, 5, { n = 7 })
			end)
			if d.form == "rise" then
				X.dust(L, I.ground(I.at), 4, { n = 6 })
				K.ring(I.ground(I.at), 1, 6, I.pal.glow, 0.35, 8, 0.4)
			end
			if big then
				K.spike(g - look * 1.5, 5, 2, X.floorColor(g), Enum.Material.Slate, 0.4, look * 0.2, 0.05)
			end
			closing(d, I, I.to, d.time or 1, m)
			G.sound(if d.form == "kick" then "fist.whoosh" else "heavy.whoosh", I.at, 0.8, 1.05 + k * 0.12)
			G.sound(if d.form == "kick" then "fist.hit" else "blade.hit", I.to, 0.8, 1 + k * 0.1)
			if d.good and k > 1 then
				-- (just in time)
				G.sound("bell.chime", I.to, 0.5, 1 + k * 0.12)
				hoop(I, I.to, UP, 6, 0.36)
			end
		end,
		drop = function(d, I)
			T.drop(d.n, "when", 0.1)
			X.dust(P(I), I.at, 5, { n = 6 })
			K.ring(I.at, 1, 5, I.pal.glow, 0.35, 8, 0.4)
			G.sound("blunt.hit", I.at, 0.6, 0.7)
		end,
		spike = function(d, I)
			T.drop(d.n, "when", 0.08)
			G.act(d, I, "overhead", 0.5, 0.1)
			G.sound("heavy.whoosh", I.at, 0.9, 0.7)
			local look = I.dir
			local high = if d.k == 1 then 8 else 5
			local kind = G.weaponOf(T.model(d), "sword")
			local s = G.make(I, if kind == "shield" then "sword" else kind, 0.9)
			local from = I.at + look * 1.2 + UP * 1.5
			local reach = clamp((I.ground(I.to) - I.ground(I.at)).Magnitude + 2, 8, 17)
			T.stand(d, "spike", s.parts, 0.6, function(_h, _dt, t)
				local u = into(t / 0.13)
				local a = 1.7 - 2.05 * u
				local gone = clamp((t - 0.32) / 0.2, 0, 1)
				G.set(s, lie(from, look * cos(a) + UP * sin(a), look * sin(a) - UP * cos(a)), reach * (1 - gone))
			end)
			local L = P(I)
			X.line(L, I.to + UP * (high + 4), I.to, 0.3, 1.6, 0.3, { grow = true })
			X.line(L, I.to + UP * (high + 4) + side(look), I.to + side(look) * 0.4, 0.1, 0.6, 0.26, { grow = true })
			X.line(L, I.to + UP * (high + 4) - side(look), I.to - side(look) * 0.4, 0.1, 0.6, 0.26, { grow = true })
			if d.k ~= 1 then
				Watch.after(0.13, function()
					blow(I, I.to, 4, { dir = -UP })
					G.sound("heavy.hit", I.to, 1, 0.8)
				end)
			end
			if d.good then
				G.sound("bell.chime", I.to, 0.5, 1.4)
			end
		end,
		land = function(_d, I)
			blow(I, I.at, if I.radius > 7 then 4 else 3, { R = I.radius * 0.8, spikes = "stone" })
			K.debrisAt(I, I.at, 8)
			X.dust(P(I), I.at, I.radius, { n = 9 })
			G.sound("earth.burst", I.at, 0.9, 0.9)
			G.sound("heavy.hit", I.at, 0.9, 0.75)
			G.shake(I.at, 0.35, _d.player ~= nil and I.me)
		end,
		shoot = function(d, I)
			T.drop(d.n, "when", 0.08)
			G.act(d, I, "lunge", 0.5, 0.08)
			smack(I, I.at, 3)
			flight(I, I.at, I.to, d.time or 0.3, nil)
			G.sound("fist.hit", I.at, 1, 0.75)
			G.sound("wind.burst", I.at, 0.7, 1.2)
			if d.good then
				G.sound("bell.chime", I.at, 0.5, 1.4)
			end
		end,
		pin = ON.bowl.pin,
		miss = miss,
	}

	-- ══ carried off ══
	-- the blade of a plough: broad, hollow like a wave about to break. They pile up on its far side
	local function plough(I: any, life: number, wide: number): any
		local skin = G.skin(I)
		local s: any = { parts = {}, rel = {}, size = {}, glow = {}, long = 1, k = 0.05 } -- (made small, like the rest: client/FxShipped)
		local mat = (Enum.Material :: any)[skin[5]] or Enum.Material.Metal
		local far = F(I.at - UP * 60)
		local function add(kind: string, size: Vector3, rel: CFrame, color: Color3, m: any?)
			local p = K.part({ Name = if kind == "glow" then "Bar" else "Forged", Shape = if kind == "tube" then Enum.PartType.Cylinder elseif kind == "glow" then nil else Enum.PartType.Wedge, Size = size * s.k, CFrame = far, Color = color, Material = m or mat }, life)
			if kind == "block" then
				pcall(function()
					p.Shape = Enum.PartType.Block
				end)
			end
			table.insert(s.parts, p)
			table.insert(s.rel, rel)
			table.insert(s.size, size)
		end
		-- (three panels across, the outer ones turned in; each of three boards, bent)
		local w = wide / 3
		for i = -1, 1 do
			local panel = F(i * w * 0.96, 0, -math.abs(i) * 0.55) * A(0, -i * 0.42, 0)
			for j = 1, 3 do
				local lean = ({ 0.5, 0, -0.5 })[j]
				add("block", V(w * 1.04, 1.5, 0.3), panel * F(0, j * 1.32 - 0.7, ({ -0.34, 0, -0.34 })[j]) * A(lean, 0, 0), skin[if j == 2 then 1 else 2])
			end
			add("block", V(w * 1.05, 0.3, 0.55), panel * F(0, 4.02, -0.72), skin[4])
			add("glow", V(0.13, 0.13, w), panel * F(0, 0.02, -0.72) * A(0, pi / 2, 0), I.pal.core, Enum.Material.Neon)
			add("glow", V(0.1, 0.1, w), panel * F(0, 2, 0.2) * A(0, pi / 2, 0), I.pal.core, Enum.Material.Neon)
			-- (a rib down its back)
			add("block", V(0.34, 3.4, 0.4), panel * F(0, 2, 0.26), skin[4])
		end
		for _, x in { -1, 1 } do
			-- (what you push it with)
			add("tube", V(2.6, 0.34, 0.34), F(x * 1.1, 1.9, 1.4) * A(0, pi / 2 + x * 0.12, 0), skin[3], Enum.Material.Wood)
		end
		return s
	end
	ON.carry = {
		run = function(d, I)
			local life = (d.left or 2.4) + 0.6
			local L = P(I)
			G.act(d, I, "bash", 0.4, 0.15)
			G.sound("ab.dash", I.at, 0.8, 0.9)
			local ram = d.form ~= "gather"
			local s = if ram then plough(I, life, (d.width or 5) * 1.6) else { parts = {} }
			local all = G.parts(s)
			local first = #all
			-- (what it turns over: a wave of the floor's own stone on both sides, as high as a man at the blade
			-- and running out behind; you see it past whoever is piled up in front)
			local clods = if ram then (if L.low then 4 else 6) else 0
			if ram then
				local stone = X.floorColor(I.at)
				for i = 1, clods * 2 do
					table.insert(all, K.part({ Name = "Clod", Shape = Enum.PartType.CornerWedge, Size = V(0.1, 0.1, 0.1), CFrame = F(I.at - UP * 60), Color = stone:Lerp(Color3.new(0, 0, 0), 0.08 * (i % 3)), Material = Enum.Material.Slate }, life))
				end
			end
			local half = (d.width or 5) * 0.8
			local h
			h = T.stand(d, "run", all, life, function(h_, dt, t)
				local me, look = I.caster(), G.look(d, I)
				if s.rel then
					local at = I.ground(me) + look * 3 + UP * (0.06 + 0.07 * sin(t * 40))
					G.set(s, CFrame.lookAt(at, at + look) * A(0, 0, sin(t * 30) * 0.02), 0.3 + 0.7 * out(t / 0.16))
					local up = out(t / 0.25)
					for j = 1, clods do
						for x = 0, 1 do
							local p = h_.parts[first + (j - 1) * 2 + x + 1]
							local s_ = x * 2 - 1
							local u = (j - 1) / (clods - 1)
							local roll = sin(t * 26 + j * 1.7 + x) * 0.16
							local tall = (3.7 - 2.6 * u + roll) * up
							local g = at + look * (1 - u * 8) + side(look) * s_ * (half + 0.9 + u * 2.8)
							p.Size = V(1.9 - u * 0.5, max(0.1, tall), 1.5 + (1 - u) * 0.7)
							-- (broken stone: each comes to a point, steep on the plough's side, falling away outwards)
							p.CFrame = CFrame.lookAt(g + UP * (tall * 0.5 - 0.1), g + UP * (tall * 0.5 - 0.1) - side(look) * s_) * A(0, (j % 3 - 1) * 0.35, 0) * A(0.18 + roll * 0.6, 0, 0)
						end
					end
				end
				h_.wait = (h_.wait or 0) - dt
				if h_.wait <= 0 then
					h_.wait = 0.11
					-- (what it throws up on both sides as it goes)
					local g = I.ground(me)
					for _, x in { -1, 1 } do
						X.line(L, g + look * 2.4 + side(look) * x * 2.6, g - look * 5 + side(look) * x * 6, 0.9, 0.05, 0.3, { grow = true, bend = side(look) * x })
						K.spike(g + side(look) * x * (3.4 + (h_.n or 0) % 2), 1.1, 0.7, X.floorColor(g), Enum.Material.Slate, 0.18, side(look) * x * 0.7 - look * 0.3)
					end
					h_.n = (h_.n or 0) + 1
					X.dust(L, g - look * 2, 4, { n = 3 })
				end
			end)
			h.ropes = {}
			K.ring(I.ground(I.at), 1, 6, I.pal.glow, 0.3, 8, 0.4)
		end,
		grab = function(d, I)
			local h = T.held(d, "run")
			blow(I, I.at, 1, { dir = -I.dir })
			G.sound("blunt.hit", I.at, 0.8, 0.9 + 0.07 * (d.k or 1))
			local m = G.foe(I.at, 6)
			if d.form == "gather" and h then
				-- (a chain from your belt to each)
				local c = G.chain(I, if P(I).low then 5 else 9, 5)
				local was = I.at
				T.stand(d, "rope" .. (d.k or 1), c.parts, 4, function(_h, _dt, t)
					local at = if m then G.at(m, was) else was
					was = at
					local me = I.caster()
					G.layChain(c, me + V(0, -0.4, 0), me:Lerp(at, min(1, t / 0.1)), 1.1 - min(0.9, (at - me).Magnitude * 0.05), 1.25)
				end)
				G.sound("chain.clink", I.at, 0.9, 1)
			else
				G.sound("metal.clang", I.at, 0.6, 0.8)
			end
		end,
		crash = function(d, I)
			local L = P(I)
			local how = d.of
			local n = d.k or 0
			local at = I.at + I.dir * 4.5
			local h = T.held(d, "run")
			-- (the plough goes on without you and breaks)
			if h and h.parts[1] then
				h.step = nil
				h.untilT = os.clock() + 0.5
				for i, p in h.parts do
					local x = side(I.dir) * ((i % 5) - 2) * 1.6 + I.dir * (2 + i % 4) + UP * ((i % 3) * 1.5 - 1)
					K.tween(p, 0.45, { CFrame = (p.CFrame + x) * A(i, i * 0.7, 0), Transparency = 1 })
				end
			end
			G.act(d, I, "bash", 0.45, 0.06)
			if how == "end" and n == 0 then
				X.dust(L, I.ground(I.at), 5, { n = 5 })
				K.ring(I.ground(I.at), 1, 5, I.pal.glow, 0.3, 8, 0.4)
				return
			end
			if how == "wall" or how == "big" then
				ON.bowl.wall({ player = d.player }, setmetatable({ at = at }, { __index = I }))
				G.sound("ab.boom", at, 0.9, 0.9)
				G.shake(at, 0.55, I.me)
			else
				blow(I, I.ground(at), 3, { dir = I.dir, along = true })
				hoop(I, at, I.dir, 7, 0.35)
				for i = -2, 2 do
					X.line(L, I.at + I.dir * 2, I.at + T.turn(I.dir, i * 0.2) * 15, 1, 0.05, 0.34, { grow = true, linger = true })
				end
				furrow(I, I.at + I.dir * 4, I.at + I.dir * 14, 5)
			end
			G.sound("heavy.hit", at, 1, 0.7)
			G.sound("shield.bang", at, 0.8, 0.7)
		end,
		whip = function(d, I)
			-- (every chain comes over your head and down in one place)
			local L = P(I)
			G.act(d, I, "overhead", 0.6, 0.35)
			local from, to = I.at, I.ground(I.at + I.dir * 13)
			for i = 1, max(1, d.k or 1) do
				T.drop(d.n, "rope" .. i, 0.05)
				if i <= 5 then
					local c = G.chain(I, if L.low then 6 else 12, 1.4)
					local x = side(I.dir) * (i - (min(5, d.k or 1) + 1) / 2) * 1.6
					T.stand(d, "whip" .. i, c.parts, 0.9, function(_h, _dt, t)
						local u = clamp(t / 0.42, 0, 1)
						local a = pi * (1 - u)
						local far = from + I.dir * -cos(a) * 11 + UP * sin(a) * 10 + x * u
						if u >= 1 then
							far = to + x
						end
						local gone = clamp((t - 0.55) / 0.3, 0, 1)
						G.layChain(c, from:Lerp(far, gone), far, -1.5 * sin(a), 1.4 * (1 - gone))
					end)
				end
			end
			local cf = CFrame.fromMatrix(from, -I.dir, side(I.dir), -UP)
			K.crescent(cf, 11, I.pal.core, 0.45, 8, 1)
			G.sound("chain.rattle", from, 1, 1)
			G.sound("heavy.whoosh", from, 0.8, 0.7)
			Watch.after(0.42, function()
				blow(I, to, 4, { R = 7, spikes = "stone" })
				K.debrisAt(I, to, 8)
				G.sound("earth.burst", to, 1, 0.85)
				G.shake(to, 0.45, I.me)
			end)
		end,
		land = function(_d, I)
			X.dust(P(I), I.at, 4, { n = 5 })
			blow(I, I.at, 2)
			G.sound("blunt.hit", I.at, 0.7, 0.8)
		end,
		-- (drop) up with it, and where you would come down
		leap = function(d, I)
			local L = P(I)
			local g = I.ground(I.at)
			G.act(d, I, "uppercut", 0.6, 0.15)
			blow(I, g, 3, { dir = UP, throw = UP })
			X.dust(L, g, 6, { n = 8 })
			for i = 0, 5 do
				local a = i / 6 * 2 * pi
				X.line(L, g + V(cos(a), 0, sin(a)) * 2.4, g + V(cos(a) * 1.2, 20 + (i % 3) * 3, sin(a) * 1.2), 0.9, 0.05, 0.5, { grow = true, fold = true })
			end
			G.sound("ab.launch", I.at, 0.9, 0.9)
			-- (a ring on the floor where you aim; the time to press is when it is smallest and bright)
			local time = d.time or 1.3
			local n = 12
			local parts = {}
			for i = 1, n + 4 do
				table.insert(parts, T.bar(g, g + V(0, 0, 1), if i > n then 0.5 else 0.3, I.pal.core, time + 0.5, Enum.Material.Neon, 0.1))
			end
			local reach = 16
			T.stand(d, "spot", parts, time + 0.1, function(h, _dt, t)
				local look = G.look(d, I)
				local c = I.ground(I.at + look * (d.far or reach))
				local k = math.abs(t - 0.62) / 0.62
				local r = (I.radius or 9) * (0.42 + 0.58 * min(1, k))
				for i = 1, n do
					local a, b = i / n * 2 * pi + t, (i + 0.62) / n * 2 * pi + t
					T.layBar(h.parts[i], c + V(cos(a), 0.05, sin(a)) * r, c + V(cos(b), 0.05, sin(b)) * r)
				end
				for i = 1, 4 do
					local a = i / 4 * 2 * pi + pi / 4
					local w = V(cos(a), 0.06, sin(a))
					T.layBar(h.parts[n + i], c + w * r * 1.35, c + w * r * 0.8)
				end
				local hot = k < 0.35
				if hot ~= h.hot then
					h.hot = hot
					for _, p in h.parts do
						p.Color = if hot then Color3.fromRGB(255, 214, 110) else I.pal.core -- art: gold light of a held blow
					end
				end
			end)
		end,
		fall = function(d, I)
			T.drop(d.n, "spot", 0.15)
			local L = P(I)
			G.act(d, I, "slam", 0.5, 0.16, 0)
			X.line(L, I.at, I.to, 0.4, 3, 0.36, { grow = true })
			for i = 0, 3 do
				local a = i / 4 * 2 * pi
				local off = V(cos(a), 0, sin(a)) * 2
				X.line(L, I.at + off, I.to + off * 0.5, 0.05, 0.9, 0.3, { grow = true })
			end
			G.sound("ab.aerial", I.at, 0.9, 0.8)
		end,
	}
	local crashed = ON.carry.crash
	ON.carry.crash = function(d, I)
		if d.form ~= "drop" then
			crashed(d, I)
			return
		end
		blow(I, I.at, 4, { R = I.radius * 0.8, spikes = "stone" })
		K.debrisAt(I, I.at, 10)
		X.dust(P(I), I.at, I.radius, { n = 10 })
		for i = 0, 7 do
			local a = i / 8 * 2 * pi
			furrow(I, I.at + V(cos(a), 0, sin(a)) * 2, I.at + V(cos(a), 0, sin(a)) * I.radius * 0.8, 1.2)
		end
		G.sound("earth.quake", I.at, 1, 0.8)
		G.sound("ab.slam", I.at, 1, 0.85)
		G.shake(I.at, 0.4 + 0.3 * (d.k or 1), I.me)
	end

	-- ══ where you stand to strike ══
	-- the opening itself: a split in its side with the light coming out, held open by two jaws of steel, and
	-- on the floor the piece to stand on
	local GOLD = Color3.fromRGB(255, 208, 96) -- art: gold light of a held blow
	ON.opening = {
		nick = function(d, I)
			local L = P(I)
			G.act(d, I, if d.form == "back" then "spin" else "stab", 0.4, 0.13)
			local back = d.form == "back"
			Watch.after(0.13, function()
				if back then
					-- (one long thin cut, and hardly a spark: it hasn't noticed you yet)
					X.cut(L, I.to + UP * 0.4, side(I.dir) * 0.9 + UP * 0.35, 5.5, 0.55, 0.36)
					X.sparks(L, I.to, 1.6, { dir = I.dir, spread = 22, n = 5 })
				else
					K.slash(I.at + I.dir * 1.5, I.to + I.dir * 2, I.pal.core, 0.8, 0.22)
					blow(I, I.to, 2, { dir = I.dir })
				end
				G.sound("knife.hit", I.to, 0.8, 1.2)
			end)
			if back then
				-- (it loses you: dust where you stood)
				X.dust(L, I.ground(I.at), 4, { n = 6 })
				G.sound("wind.suck", I.at, 0.6, 1.2)
			end
			G.sound("thrust.swish", I.at, 0.7, 1.2)
		end,
		mark = function(d, I)
			local L = P(I)
			local m = G.foe(I.at, 6)
			local life = d.left or 6
			local thick, tall = G.bulk(m)
			local r = max(d.radius or 4, thick)
			local way = I.dir
			local back = d.form == "back"
			-- (the split: two long petals of light, and the jaws)
			local s: any = { parts = {} }
			local skin = G.skin(I)
			local h0 = clamp(tall * 0.62, 3.4, 12)
			for _, x in { -1, 1 } do
				for _, y in { -1, 1 } do
					local p = K.part({ Name = "Jaw", Shape = Enum.PartType.Wedge, Size = V(0.5, h0 * 0.5, 0.9), CFrame = F(I.at - UP * 60), Color = skin[if y > 0 then 1 else 2], Material = Enum.Material.Metal }, life + 1)
					table.insert(s.parts, p)
					local _ = x
				end
			end
			for _ = 1, 3 do
				table.insert(s.parts, T.bar(I.at, I.at + UP, 0.5, GOLD, life, Enum.Material.Neon, 0))
			end
			-- (where to stand: a piece of a ring, and three strokes that point in)
			local n = 7
			for i = 1, n + 3 do
				table.insert(s.parts, T.bar(I.at, I.at + UP, if i > n then 0.5 else 0.42, GOLD, life, Enum.Material.Neon, 0.05))
			end
			local wide = if back then 1.05 else 0.95
			local was = I.at
			T.stand(d, "split", s.parts, life, function(h, _dt, t)
				was = if m then G.at(m, was) else was
				local open = out(t / 0.18)
				local beat = 1 + 0.1 * sin(t * 7)
				local c = was + way * (thick * 0.95 + 0.25)
				local across = side(way)
				local i = 0
				for _, x in { -1, 1 } do
					for _, y in { -1, 1 } do
						i += 1
						-- (each jaw a wedge: broad at the middle, to a point at the end)
						local at = c + across * x * (0.42 + 0.3 * open) + UP * y * h0 * 0.25
						h.parts[i].CFrame = CFrame.fromMatrix(at, way * -y * x, UP * y, across * -x * 1) * F(0, 0, 0)
					end
				end
				for j = 1, 3 do
					local lean = across * (j - 2) * 0.26 * open
					T.layBar(h.parts[4 + j], c + lean + UP * h0 * (0.5 - math.abs(j - 2) * 0.14) * open * beat, c + lean - UP * h0 * (0.5 - math.abs(j - 2) * 0.14) * open * beat)
				end
				local g = I.ground(was)
				local rr = r + 3.4
				for j = 1, n do
					local a, b = ((j - 1) / n * 2 - 1) * wide, ((j - 0.35) / n * 2 - 1) * wide
					T.layBar(h.parts[7 + j], g + T.turn(way, a) * rr * open + UP * 0.06, g + T.turn(way, b) * rr * open + UP * 0.06)
				end
				for j = 1, 3 do
					-- (they run in toward it, one after the other)
					local u = (t * 0.9 + j / 3) % 1
					local at = g + way * (rr - 0.4 - u * (rr - thick - 0.4)) + UP * 0.08
					T.layBar(h.parts[7 + n + j], at + across * (0.9 - 0.4 * u), at - way * 0.7)
				end
			end)
			if (d.k or 0) > 0 then
				G.sound("bell.chime", I.at, 0.4, 1 + 0.15 * (d.k or 0))
			else
				G.sound("holy.ding", I.at, 0.4, 0.9)
			end
			X.sparks(L, I.at + way * thick, 2.5, { dir = way, spread = 40, n = 6 })
		end,
		struck = function(d, I)
			local L = P(I)
			T.drop(d.n, "split", 0.08)
			local m = G.foe(I.at, 6)
			local thick = G.bulk(m)
			local at = I.at + I.dir * thick
			local last = d.k == d.of
			-- (through and through: it comes out on the far side)
			K.slash(I.to, I.at - I.dir * (thick + 5), I.pal.core, if last then 1.5 else 0.9, 0.26)
			X.cut(L, at, (UP + side(I.dir) * 0.35), if last then 6 else 4, 0.9, 0.3)
			blow(I, at, if last then 4 else 3, { dir = -I.dir, throw = I.dir, ground = false })
			for i = 0, 5 do
				-- (the jaws break off)
				local a = i / 6 * 2 * pi
				local p = K.part({ Name = "Shard", Shape = Enum.PartType.Wedge, Size = V(0.22, 0.9, 0.6), CFrame = F(at) * A(a, a * 2, 0), Color = G.skin(I)[1], Material = Enum.Material.Metal }, 0.6)
				K.tween(p, 0.45, { CFrame = F(at + (side(I.dir) * cos(a) + UP * sin(a)) * 4 + I.dir * 2) * A(a * 3, a, 1), Transparency = 1 })
			end
			G.sound("knife.hit", at, 0.9, 0.9)
			G.sound(if last then "ab.combo.shatter" else "metal.clang", at, 0.7, if last then 1 else 1.3)
		end,
		miss = miss,
	}

	-- ══ in its shadow ══
	-- a pool of dark with torn points under whoever carries you, and two eyes in it: that is you
	local DARK = Color3.fromRGB(20, 14, 32) -- art: the dark a figure is made of
	local function shade(d: any, I: any, m: any, life: number)
		local L = P(I)
		local parts = {}
		local far = F(I.at - UP * 60)
		local n = if L.low then 6 else 9
		local pool = K.part({ Name = "Shade", Shape = Enum.PartType.Cylinder, Size = V(0.08, 0.3, 0.3), CFrame = far, Color = DARK, Material = Enum.Material.Slate }, life + 1)
		table.insert(parts, pool)
		for _ = 1, n * 2 do
			table.insert(parts, K.part({ Name = "Shade", Shape = Enum.PartType.Wedge, Size = V(0.07, 0.3, 0.3), CFrame = far, Color = DARK, Material = Enum.Material.Slate }, life + 1))
		end
		for _ = 1, 6 do
			table.insert(parts, T.bar(I.at, I.at + UP, 0.5, I.pal.core, life, Enum.Material.Neon, 0))
		end
		local thick = G.bulk(m)
		local was = I.to
		local rate = 0
		T.stand(d, "shade", parts, life, function(h, dt, t)
			was = if m then G.at(m, was) else was
			local g = I.ground(was)
			local look = G.look(d, I)
			local R = (thick + 3) * (0.25 + 0.75 * out(t / 0.2))
			h.parts[1].Size = V(0.08, R * 1.5, R * 1.5)
			h.parts[1].CFrame = F(g + UP * 0.02) * A(0, 0, pi / 2)
			for i = 1, n do
				local a = i / n * 2 * pi + sin(t * 1.3 + i) * 0.15
				local long = R * (0.75 + 0.3 * sin(t * 3 + i * 2.4))
				local way = V(cos(a), 0, sin(a))
				local half = R * 0.75 * sin(pi / n) * 1.1
				for j, x in { -1, 1 } do
					-- (a point is two flat wedges, back to back)
					local p = h.parts[i * 2 - 1 + j]
					p.Size = V(0.07, half, long)
					local c = g + way * (R * 0.62 + long / 2) + side(way) * x * half / 2 + UP * (0.03 + i * 0.002)
					p.CFrame = CFrame.lookAt(c, c + way, side(way) * x)
				end
			end
			-- (the eyes, wide open and slanting, on your side of it, where the camera sees them)
			local c = g - look * (R * 1.1 + 0.4) + UP * 0.14
			local across = side(look)
			local blink = if t % 1.9 < 0.1 then 0.12 else 1
			for i, x in { -1, 1 } do
				local e = c + across * x * 1.5
				local k = 1 + i * 3 - 3 + n * 2
				T.layBar(h.parts[k + 1], e - across * x * 1.1 - look * 0.1, e + across * x * 1.2 + look * 0.75 * blink)
				T.layBar(h.parts[k + 2], e - across * x * 0.6 + look * 0.34 * blink, e + across * x * 0.7 + look * 0.86 * blink)
				T.layBar(h.parts[k + 3], e - across * x * 0.8 - look * 0.32 * blink, e + across * x * 0.7 + look * 0.2 * blink)
			end
			rate -= dt
			if rate <= 0 then
				rate = if d.form == "smoke" then 0.18 else 0.3
				if d.form == "smoke" then
					X.smoke(L, was + V(sin(t * 5) * 2.5, 0.5, cos(t * 5) * 2.5), 4.5, 0.9)
					X.line(L, g + V(cos(t * 6), 0, sin(t * 6)) * I.radius * 0.8, g + V(cos(t * 6 + 1), 0.5, sin(t * 6 + 1)) * I.radius * 0.8, 0.9, 0.1, 0.6, { bend = V(cos(t * 6 + 0.5), 0, sin(t * 6 + 0.5)) * 2, color = I.pal.glow, color1 = I.pal.dark or DARK, bright = 1 })
				else
					X.line(L, g + V(cos(t * 5) * R, 0, sin(t * 5) * R), g + V(cos(t * 5) * R * 0.7, 3.4, sin(t * 5) * R * 0.7), 0.5, 0.04, 0.5, { color = I.pal.glow, color1 = DARK, bright = 1 })
				end
			end
		end)
	end
	ON.stowaway = {
		into = function(d, I)
			local L = P(I)
			local m = G.foe(I.to, 7)
			local ch = T.model(d)
			local left = d.left or 3
			-- (you sink: long dark strokes from your feet to its)
			local a, b = I.ground(I.at), I.ground(I.to)
			X.clones(L, 1, { life = 0.35 })
			for i = -1, 1 do
				X.line(L, a + side(I.dir) * i * 1.2, b + side(I.dir) * i * 0.5, 1.6 - math.abs(i) * 0.6, 0.4, 0.4, { grow = true, fold = true, color = DARK, color1 = I.pal.glow, bright = 1 })
			end
			X.smoke(L, I.at, 4, 0.7)
			K.ring(a, 5, 1, I.pal.glow, 0.3, 8, 0.3)
			shade(d, I, m, left + 0.4)
			G.sound("void.suck", I.at, 0.8, 1.1)
			G.sound("move.whoosh", I.at, 0.6, 0.8)
			if not ch then
				return
			end
			local back, again = G.hide(ch, left + 0.3)
			local h = T.held(d, "shade")
			if h then
				h.back = back
				local was = h.step
				local spot = I.to
				h.step = function(h_, dt, t)
					again()
					was(h_, dt, t)
					if I.me and m and t > 0.08 then
						-- (your own body goes where it goes)
						spot = G.at(m, spot)
						local root = ch:FindFirstChild("HumanoidRootPart") :: any
						if root then
							root.CFrame = CFrame.new(spot.X, I.at.Y, spot.Z) * root.CFrame.Rotation
							root.AssemblyLinearVelocity = Vector3.zero
						end
					end
				end
			end
		end,
		out = function(d, I)
			local h = T.held(d, "shade")
			if h and h.back then
				h.back()
			end
			T.drop(d.n, "shade", 0.15)
			local L = P(I)
			local g = I.ground(I.at)
			local k = d.k or 1
			G.act(d, I, if d.form == "smoke" then "spin" else "stab", 0.45, 0.07)
			-- (up out of the floor with a blade as long as you are deep)
			local kind = G.weaponOf(T.model(d), "knife")
			local s = G.make(I, if kind == "shield" or kind == "fist" then "knife" else kind, 1)
			local size = 6 + 5 * k
			T.stand(d, "out", s.parts, 0.6, function(_h, _dt, t)
				local u = out(t / 0.12)
				local gone = clamp((t - 0.32) / 0.2, 0, 1)
				local at = I.at + I.dir * (0.6 + u * 1.2) + V(0, -2.4 + 2.2 * u, 0)
				local tip = (I.dir * (0.3 + u) + UP * (1.1 - u * 0.75)).Unit
				G.set(s, lie(at, tip, UP - I.dir * 0.4), size * (0.4 + 0.6 * u) * (1 - gone))
			end)
			for i = 0, 6 do
				local a = i / 7 * 2 * pi
				X.line(L, g + V(cos(a), 0, sin(a)) * 1.4, g + V(cos(a) * 2.6, 3.5 + (i % 3), sin(a) * 2.6), 1, 0.05, 0.42, { grow = true, color = DARK, color1 = I.pal.glow, bright = 1 })
			end
			-- (two cuts across its back)
			for _, x in { -1, 1 } do
				X.cut(L, I.to, side(I.dir) * x + UP * 0.8, 4 + 3 * k, 1.1, 0.34, { t0 = 0.05 + (x + 1) * 0.02 })
			end
			blow(I, I.to, 3, { dir = I.dir, throw = I.dir, ground = false })
			if d.form == "smoke" then
				for i = 0, 5 do
					X.smoke(L, I.to + V(cos(i), 0, sin(i)) * I.radius * 0.5, 4, 0.8)
				end
			end
			K.crescent(CFrame.lookAt(I.to, I.to + I.dir), I.radius * 0.8, I.pal.core, 0.3, 8, 0.9)
			G.sound("void.whisper", I.at, 0.7, 1.2)
			G.sound("knife.hit", I.to, 1, 0.8)
			G.sound("blade.swish", I.at, 0.8, 0.9)
		end,
		step = function(d, I)
			local L = P(I)
			X.clones(L, 2, { life = 0.3 })
			G.dodge(d, I.dir, "dash")
			local a, b = I.ground(I.at), I.ground(I.to)
			for i = -1, 1 do
				X.line(L, a + side(I.dir) * i, b + side(I.dir) * i * 0.4, 1.3, 0.3, 0.4, { grow = true, fold = true, color = DARK, color1 = I.pal.glow, bright = 1 })
			end
			X.smoke(L, I.to, 3.5, 0.6)
			G.sound("void.suck", I.at, 0.6, 1.3)
		end,
	}

	-- (which way over the floor from one point to another)
	local function flatWay(a: Vector3, b: Vector3): Vector3
		local w = V(b.X - a.X, 0, b.Z - a.Z)
		return if w.Magnitude > 0.05 then w.Unit else V(0, 0, -1)
	end
	local Z = { P = P, blow = blow, side = side, lie = lie, hoop = hoop, furrow = furrow, smack = smack, miss = miss, flatWay = flatWay }
	for _, name in { "PlayFxBlades2", "PlayFxBlades3", "PlayFxBlades4", "PlayFxBlades5" } do
		(require(script.Parent:WaitForChild(name)) :: any)(ON, K, T, G, Z)
	end
end
