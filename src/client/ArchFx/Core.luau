--!native
--!optimize 2
--[[
	SIX WINGS IN A FIGHT, WITHOUT ROBLOX'S WORLD (client/ArchFx puts it on a character; tools/films/Reel.luau draws
	it offline). The film's own wings (client/Films/SixWings/Wings), worn, and the moves (Acts), on one kit:
		local X = Core.new(kit, { low = bool, n = 0..1 (how much of everything), rows = { A, B, C, D } })
		X.play(ev, q)             a beat of a move: ArchFx/Acts' names (and Realm's); q in the kit's own space; q.stays: until q.off
		X.jab(k)                  wing k alone strikes, with the hand
		X.later(seconds, ev, q)   the same, a moment on
		X.wear(on)                the wings grow out, or go back in
		X.motion(name)            what the wings do for a moment: come rise dive crash lands beat flick
		X.step(dt, s)             once a frame: s = { back = CFrame of the back, body = Vector3, speed, air, lit = "101000", low = bool? }
		X.idle() -> bool          nothing of it is on the screen
]]
local Films = script.Parent.Parent:WaitForChild("Films")
local F = require(Films:WaitForChild("FilmMath"))
local Piles = require(Films:WaitForChild("Piles"))
local Six = require(Films:WaitForChild("SixWings"))
local Wings = require(Films.SixWings:WaitForChild("Wings"))
local Acts = require(script.Parent:WaitForChild("Acts"))
local V, CF = Vector3.new, CFrame.new
local max, min, clamp, exp, floor = math.max, math.min, math.clamp, math.exp, math.floor

local Core = {}
Core.KIND, Core.GLOW = Six.KIND, Six.GLOW
Core.ROWS = { high = { 15, 10, 8, 7 }, mid = { 12, 8, 1, 6 }, low = { 9, 6, 1, 5 } }

-- what the wings do in a move: lift (-1 beaten down .. 1 over the head), fold, sweep, size (times their own);
-- w how much of it is this and how much the body's own way of standing or flying
local function motion(list: any): any
	local m = { time = list.time }
	for _, k in { "w", "lift", "fold", "sweep", "size" } do
		m[k] = F.at(list[k] or { { 0, if k == "size" then 1 else 0 }, { list.time, if k == "size" then 1 else 0 } })
	end
	return m
end
local MOTION = {
	-- (they break out of the back at 1.2, over the head, and one beat)
	come = motion({ time = 2.3, w = { { 0, 1 }, { 1.9, 1 }, { 2.3, 0 } }, lift = { { 0, 0.4 }, { 1.2, 0.5 }, { 1.36, 1 }, { 1.6, -0.75 }, { 2.0, 0.1 }, { 2.3, 0 } },
		fold = { { 0, 1 }, { 1.18, 1 }, { 1.38, 0 }, { 2.3, 0.1 } }, sweep = { { 0, 50 }, { 1.2, 40 }, { 1.4, 4 }, { 1.62, -14 }, { 2.3, 18 } }, size = { { 0, 1 }, { 1.2, 1 }, { 1.4, 1.5 }, { 1.8, 1.45 }, { 2.3, 1 } } }),
	rise = motion({ time = 0.95, w = { { 0, 1 }, { 0.7, 1 }, { 0.95, 0 } }, lift = { { 0, 0.9 }, { 0.07, 1 }, { 0.24, -0.95 }, { 0.52, 0.6 }, { 0.72, -0.5 }, { 0.95, 0 } },
		fold = { { 0, 0.1 }, { 0.95, 0.02 } }, sweep = { { 0, 14 }, { 0.24, -16 }, { 0.95, 18 } }, size = { { 0, 1.2 }, { 0.2, 1.35 }, { 0.95, 1.1 } } }),
	dive = motion({ time = 0.42, w = { { 0, 0.6 }, { 0.06, 1 }, { 0.42, 1 } }, lift = { { 0, 0.4 }, { 0.42, 0.1 } }, fold = { { 0, 0.4 }, { 0.1, 1 }, { 0.42, 1 } }, sweep = { { 0, 40 }, { 0.1, 62 }, { 0.42, 62 } } }),
	crash = motion({ time = 1.2, w = { { 0, 1 }, { 0.8, 1 }, { 1.2, 0 } }, lift = { { 0, 0.2 }, { 0.12, 0.95 }, { 0.5, 0.7 }, { 1.2, 0.1 } }, fold = { { 0, 0.9 }, { 0.1, 0.04 }, { 0.7, 0.1 }, { 1.2, 0.5 } },
		sweep = { { 0, 60 }, { 0.12, 8 }, { 1.2, 26 } }, size = { { 0, 1 }, { 0.12, 1.4 }, { 0.5, 1.3 }, { 1.2, 1 } } }),
	-- (they open over all six lands, stand there, draw back, and one beat takes it away: Acts.beat comes at 4.1)
	lands = motion({ time = 5.2, w = { { 0, 0.4 }, { 0.2, 1 }, { 4.7, 1 }, { 5.2, 0 } }, lift = { { 0, 0 }, { 0.3, 0.3 }, { 0.7, 0.55 }, { 3.4, 0.5 }, { 3.95, 1 }, { 4.16, -0.95 }, { 4.6, 0.05 }, { 5.2, 0 } },
		fold = { { 0, 0.3 }, { 0.4, 0 }, { 4.7, 0 }, { 5.2, 0.3 } }, sweep = { { 0, 20 }, { 0.5, 4 }, { 3.5, 6 }, { 3.95, 24 }, { 4.16, -24 }, { 4.7, 8 }, { 5.2, 24 } },
		size = { { 0, 1 }, { 0.6, 2.1 }, { 3.6, 2.2 }, { 4.2, 2.6 }, { 4.7, 2 }, { 5.2, 1 } } }),
	-- (they shut round the body, and burst open: Realm.bud)
	bud = motion({ time = 1.9, w = { { 0, 0.6 }, { 0.12, 1 }, { 1.5, 1 }, { 1.9, 0 } }, lift = { { 0, 0.5 }, { 0.3, 0.9 }, { 1.08, 0.95 }, { 1.2, 0.3 }, { 1.45, -0.6 }, { 1.9, 0.1 } },
		fold = { { 0, 0.2 }, { 0.26, 0.8 }, { 1.08, 0.86 }, { 1.18, 0 }, { 1.9, 0.1 } }, sweep = { { 0, 10 }, { 0.26, -62 }, { 1.08, -70 }, { 1.2, -4 }, { 1.45, -20 }, { 1.9, 22 } }, size = { { 0, 1 }, { 1.08, 1.05 }, { 1.2, 2.3 }, { 1.5, 2 }, { 1.9, 1 } } }),
	-- (a move goes out: they throw it)
	flick = motion({ time = 0.55, w = { { 0, 0.3 }, { 0.06, 0.85 }, { 0.3, 0.7 }, { 0.55, 0 } }, lift = { { 0, 0.5 }, { 0.08, 0.8 }, { 0.22, -0.55 }, { 0.55, 0 } }, fold = { { 0, 0.2 }, { 0.1, 0.06 }, { 0.55, 0.3 } },
		sweep = { { 0, 34 }, { 0.08, 36 }, { 0.24, -10 }, { 0.55, 22 } }, size = { { 0, 1 }, { 0.2, 1.12 }, { 0.55, 1 } } }),
}
Core.MOTION = MOTION
Core.SIZE = 9.5

function Core.new(kit: any, o: any): any
	local low = o.low == true
	local X: any = { kit = kit, KIND = Six.KIND, GLOW = Six.GLOW, LOOK = Wings.LOOK, low = low, n = o.n or 1, t = 0, eye = V(0, 0, 0), CRASH = 1e9 }
	local rows = o.rows or Core.ROWS[if low then "low" else "high"]

	-- ── the wings, worn ──
	local LOG = 48
	local log, at = {}, 0
	local now = { t = 0, lift = 0, fold = 1, sweep = 50, size = Core.SIZE }
	for i = 1, LOG do
		log[i] = { t = -1, lift = 0, fold = 1, sweep = 50, size = Core.SIZE }
	end
	local function past(name: string): (number) -> number
		return function(t: number): number
			if t >= now.t then
				return now[name]
			end
			local newer = now
			for i = 0, LOG - 1 do
				local e = log[(at - i - 1) % LOG + 1]
				if e.t < 0 or e.t > newer.t then
					break
				end
				if e.t <= t then
					local k = if newer.t - e.t > 1e-5 then (t - e.t) / (newer.t - e.t) else 1
					return e[name] + (newer[name] - e[name]) * k
				end
				newer = e
			end
			return newer[name]
		end
	end
	local out, want = 0, 0 -- (how far they have grown, and should)
	local heat = { 0, 0, 0, 0, 0, 0 }
	X.heat = heat
	local worn: any = { lift = past("lift"), fold = past("fold"), sweep = past("sweep"), size = past("size"), idle = 1, rows = rows, pulse = {} }
	function worn.grown(k: number, _t: number): number
		return clamp(out * 1.3 - 0.06 * (k - 1), 0, 1)
	end
	function worn.heat(k: number, _t: number): number
		return heat[k]
	end
	X.worn = worn
	X.back = CF()
	-- (one wing strikes on its own, with the hand)
	local jab: any = nil
	function X.jab(k: number)
		jab = { k = k, t = X.t }
	end
	function worn.jab(k: number, t: number): number
		return if jab and jab.k == k then F.bump(0, 0.07, 0.16, 0.46, t - jab.t) else 0
	end
	function X.backAt(_t: number): CFrame
		return X.back
	end
	function X.once(): boolean
		return false
	end
	function X.dir(a: number): Vector3
		return V(math.sin(a), 0, math.cos(a))
	end
	local pile, flush = Piles.new(kit, X)
	X.pile = pile
	-- NOTHING STANDS IN THE VIEW: what comes between the camera and the Hunter, or the camera and the one they strike,
	-- parts like a curtain. (X.step's s.eye and s.look: the camera and your own Hunter; none = nothing is kept free.)
	local eye: Vector3?, look: Vector3?, prey: Vector3?, preyT = nil, nil, nil, -1
	local function past1(cf: CFrame, half: Vector3, mid: Vector3, b: Vector3, w0: number, w1: number): number
		-- how far the piece's box is from the line of sight, against how wide the view has to be there
		local a = eye :: Vector3
		local ab = b - a
		local len2 = ab:Dot(ab)
		if len2 < 1 then
			return 1
		end
		local at = cf * mid
		local u, off = 0, 0
		for _ = 1, 2 do
			u = clamp((at - a):Dot(ab) / len2, 0, 1)
			local l = cf:PointToObjectSpace(a + ab * u) - mid
			local e = V(clamp(l.X, -half.X, half.X), clamp(l.Y, -half.Y, half.Y), clamp(l.Z, -half.Z, half.Z))
			off = (l - e).Magnitude
			at = cf * (e + mid)
		end
		local want = w0 + (w1 - w0) * u
		return clamp((off - want * 0.35) / (want * 0.65), 0, 1)
	end
	function X.keep(cf: CFrame, half: Vector3, mid: Vector3, cloud: boolean?): number
		if not eye then
			return 1
		end
		local big = max(half.X, half.Y, half.Z)
		if big < 0.9 then
			-- (a petal right before the lens is a pink wall)
			local d = cf * mid - eye
			local d2 = d:Dot(d)
			return if d2 > 81 then 1 else clamp((d2 ^ 0.5 - 3.5 - big) / 3.5, 0, 1)
		end
		local k = if look then past1(cf, half, mid, look, 2.4, 4.2) else 1
		if cloud and k > 0.03 then
			-- (a ball of dust close by looks like a boulder)
			k = min(k, clamp(((cf * mid - eye).Magnitude - big - 4) / 10, 0, 1))
		end
		-- (and nothing that stands as high as the camera comes right up against it: half the screen was one gray wall)
		local at = cf * mid
		if k > 0.03 and at.Y + math.abs(cf.RightVector.Y) * half.X + math.abs(cf.UpVector.Y) * half.Y + math.abs(cf.LookVector.Y) * half.Z > eye.Y - 1 then
			local l = cf:PointToObjectSpace(eye) - mid
			local e = V(clamp(l.X, -half.X, half.X), clamp(l.Y, -half.Y, half.Y), clamp(l.Z, -half.Z, half.Z))
			-- (the higher it is, the further off: a row of pillars is a wall from six studs away)
			local near = 3.5 + 0.35 * max(0, half.Y - 2)
			k = min(k, clamp(((l - e).Magnitude - near) / (near + 2), 0, 1))
		end
		if prey and k > 0.03 then
			-- (what strikes the foe may be seen on them: only the way there is kept free)
			local far = (cf.Position - eye).Magnitude / max(1, (prey - eye).Magnitude)
			local g = past1(cf, half, mid, prey, 2.4, 6.5)
			k = min(k, g + (1 - g) * 0.7 * F.span(0.86, 1.02, far))
		end
		return k
	end
	Wings.new(X)
	kit.early = #kit.pools -- (the wings are there first: client/Films/Kit builds what the moves need behind them)
	local body = V(0, 0, 0)
	function X.bodyAt(): Vector3
		return body
	end
	local A = Acts.new(X)

	-- ── what goes on ──
	local acts: { any }, soon: { any } = {}, {}
	local ids = 0
	function X.play(ev: string, q: any): any
		local f = A[ev]
		if not f then
			return nil
		end
		ids += 1
		q.id, q.born = q.id or ids, X.t
		if q.to and q.at and ev ~= "quill" then
			-- (the foe is where it lands; a wave runs through them: half its way)
			local far = q.to - q.at
			prey = (if ev == "wave" or ev == "keys" then q.at + far * 0.5 else q.to) + V(0, 6, 0)
			preyT = X.t + (q.time or 1) + (q.hold or 0) + 0.6
		end
		table.insert(acts, { f = f, q = q, at = X.t, ev = ev })
		if #acts > (if low then 26 else 44) then
			-- (never more than one can look at; what stays while they are worn isn't counted out)
			for i, c in acts do
				if not c.q.stays then
					table.remove(acts, i)
					break
				end
			end
		end
		return q
	end
	function X.later(wait: number, ev: string, q: any)
		table.insert(soon, { t = X.t + wait, ev = ev, q = q })
	end
	function X.find(ev: string): any
		for i = #acts, 1, -1 do
			if acts[i].ev == ev then
				return acts[i].q
			end
		end
		return nil
	end
	function X.wear(on: boolean)
		want = if on then 1 else 0
	end
	local move: any, moveAt = nil, 0
	-- (from: so many seconds into it already)
	function X.motion(name: string, from: number?)
		if MOTION[name] and not (name == "flick" and move and move ~= MOTION.flick) then
			move, moveAt = MOTION[name], X.t - (from or 0)
		end
	end
	function X.pulse()
		table.insert(worn.pulse, X.t)
		if #worn.pulse > 3 then
			table.remove(worn.pulse, 1)
		end
	end
	function X.idle(): boolean
		return out <= 0 and want == 0 and #acts == 0 and #soon == 0
	end

	-- ── one frame ──
	local base = { lift = 0, fold = 0.6, sweep = 34 }
	local lit0 = "000000"
	local beatT = 0
	function X.step(dt: number, s: any)
		local t = X.t + dt
		X.t = t
		X.back, body = s.back or X.back, s.body or body
		X.eye = s.eye or X.eye
		-- (their coming closes round them, and is meant to, until the wings break open. The lens itself stays free)
		local coming = X.find("come")
		eye, look = s.eye, if coming and t - coming.born < (coming.time or 0) then nil else s.look
		if t > preyT then
			prey = nil
		end
		-- standing they hang half open; running they are swept back; in the air they fly
		local air, go = s.air == true, clamp(((s.speed or 0) - 3) / 16, 0, 1)
		local w: any
		if air then
			local fast = clamp(((s.speed or 0) - 24) / 40, 0, 1)
			beatT += dt * (6.6 - 2.6 * fast)
			w = { lift = 0.12 + (0.62 - 0.36 * fast) * math.sin(beatT), fold = 0.04 + 0.12 * fast, sweep = 16 + 26 * fast - 12 * math.cos(beatT) * (1 - fast) }
		else
			w = { lift = 0.34 - 0.42 * go, fold = 0.4 + 0.28 * go, sweep = 30 + 24 * go }
		end
		local k = 1 - exp(-dt * (if air then 14 else 7))
		for name, v in w do
			base[name] += (v - base[name]) * k
		end
		worn.idle = if air then 0.2 else 1 - 0.4 * go
		-- a move of theirs on top
		at = at % LOG + 1
		local e = log[at]
		e.t, e.lift, e.fold, e.sweep, e.size = now.t, now.lift, now.fold, now.sweep, now.size
		local mw, a = 0, t - moveAt
		if move then
			if a > move.time then
				move = nil
			else
				mw = clamp(move.w(a), 0, 1)
			end
		end
		now.t = t
		local size = (s.size or Core.SIZE) * (if move then move.size(a) else 1)
		now.lift = if move then F.lerp(base.lift, move.lift(a), mw) else base.lift
		now.fold = if move then F.lerp(base.fold, move.fold(a), mw) else base.fold
		now.sweep = if move then F.lerp(base.sweep, move.sweep(a), mw) else base.sweep
		now.size += (size - now.size) * (1 - exp(-dt * 16))
		-- each wing lights up as its element is used
		local lit = s.lit or lit0
		for i = 1, 6 do
			local on = string.byte(lit, i) == 49
			if on and string.byte(lit0, i) ~= 49 then
				heat[i] = 2 -- (it flares, and then it burns)
			end
			heat[i] += ((if on then 1 else 0) - heat[i]) * (1 - exp(-dt * 3.2))
		end
		lit0 = lit
		out = if want > 0 then min(1, out + dt * 2.6) else max(0, out - dt * 2.2)
		X.wings(t)
		-- the moves
		for i = #soon, 1, -1 do
			if t >= soon[i].t then
				local d = table.remove(soon, i) :: any
				X.play(d.ev, d.q)
			end
		end
		local i = 1
		while i <= #acts do
			local c = acts[i]
			if c.f(t - c.at, c.q) then
				i += 1
			else
				table.remove(acts, i)
			end
		end
		flush()
		X.settleAir()
		X.settleLines()
		X.settleLamp()
	end
	local _ = floor
	return X
end
return Core
