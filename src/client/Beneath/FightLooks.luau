--!optimize 2
--[[
	WHAT EVERY ATTACK UNDER THE WORLD LOOKS LIKE (client/Beneath/FightFx; the rows: shared/Beneath/Attacks).
	LOOK[id] = { wind = sound, hit = sound, tell(q), land(q, hit) }
	q: { at, dir, r, inner, long, wide, angle, time, body, off(landed) }. What `tell` puts there it takes away in q.off,
	which is called once, as the blow lands or is called off.

	EACH BLOW COMES IN LAYERS: the body (client/Beneath/Anim), the edge of what strikes (a thin pale line), cracks and
	stone out of the floor, dust, a light that goes out, a jolt and a sound. The four and THE SYSTEM don't share them:
		the Sentinel    weight: stone thrown up along its blade           the Judicator   straight thin lines, pale splinters
		the Hollow      dark, no light, things close over you             the Architect   masses of stone, dust
		THE SYSTEM      calm: something of the place itself does it (a hand, a ring, a blade, its ribs)
]]
local Shapes = require(script.Parent:WaitForChild("FightShapes")) :: any
local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local rad, sin, cos, pi, min, max, clamp = math.rad, math.sin, math.cos, math.pi, math.min, math.max, math.clamp
local UP = V(0, 1, 0)
local PALE, VIOLET, DEEP, STONE, BONE, BLUE = Shapes.PALE, Shapes.VIOLET, Shapes.DEEP, Shapes.STONE, Shapes.BONE, Shapes.BLUE

return function(Fx: any)
	local LOOK = Fx.LOOK
	local run, later, burst, erupt, flash, beam, cracks = Fx.run, Fx.later, Fx.burst, Fx.erupt, Fx.flash, Fx.beam, Fx.cracks
	local along, round, slash, ringOut, side, spot, rnd, out, soft = Fx.along, Fx.round, Fx.slash, Fx.ringOut, Fx.side, Fx.spot, Fx.rnd, Fx.out, Fx.soft
	local dust, shake, glow, there, bits, sound = Fx.dust, Fx.shake, Fx.glow, Fx.there, Fx.bits, Fx.sound
	-- a way, turned by so many radians
	local function turned(d: Vector3, a: number): Vector3
		return V(d.X * cos(a) - d.Z * sin(a), 0, d.X * sin(a) + d.Z * cos(a))
	end
	-- a set of shapes that is there for the warning, and goes some way after it
	local function give(list: any)
		for _, p in list do
			Shapes.give(p)
		end
	end

	-- ══ THE SENTINEL ══
	LOOK.sen_cleave = { wind = { "armor.rattle", 0.8, 0.8 }, hit = { "earth.crack", 1, 0.8 }, land = function(q)
		erupt(along(q, 15, 0.14, 0.72), { stand = 0.75 })
		burst(q.at + q.dir * 30, 9, { size = 0.8, speed = 22, up = 30, from = 4 })
		flash(q.at + UP * 0.5, q.at + q.dir * q.long + UP * 0.5, PALE, 0.7, 0.28)
		cracks(q.at + q.dir * q.long * 0.7, 20, 8, { dir = q.dir, angle = 150, secs = 1.3 })
		dust(q.at + q.dir * 30, 3, 8)
		glow(q.at + q.dir * 30 + UP * 4, PALE, 2, 26, 0.35)
		shake(q.at + q.dir * 24, 0.7, 90)
	end }
	LOOK.sen_sweep = { wind = { "heavy.whoosh", 0.7, 0.7 }, hit = { "heavy.whoosh", 1, 0.62 }, land = function(q)
		slash(q.at + UP * 2.2, q.dir, q.r * 0.92, min(290, q.angle), 4, PALE)
		for i = 0, 6 do
			local d = turned(q.dir, rad((i / 6 - 0.5) * q.angle * 0.9))
			burst(q.at + d * q.r * 0.86, 1, { size = 0.55, speed = 24, up = 12, dir = side(d), secs = 1 })
			-- (the edge goes a hand over the floor, and the floor shows it)
			local p = q.at + d * q.r * 0.8 + UP * 0.3
			flash(p - side(d) * 3, p + side(d) * 5, PALE, 0.4, 0.5, 0.08)
		end
		shake(q.at, 0.4, 70)
	end }
	LOOK.sen_charge = { wind = { "earth.scrape", 0.9, 0.8 }, hit = { "boss.quake", 0.8, 1.1 }, land = function(q)
		local s = side(q.dir)
		for i = 1, 8 do
			local at = q.at + q.dir * (q.long * i / 8.5)
			later(i * 0.035, function()
				for _, k in { -1, 1 } do
					burst(at + s * k * q.wide * 0.4, 1, { size = 0.6, speed = 16, up = 16, dir = s * k, secs = 1 })
				end
				if i % 3 == 0 then
					dust(at, 2.6, 4)
				end
			end)
		end
		-- (its blade drags behind it: one long scar)
		flash(q.at + s * 4 + UP * 0.3, q.at + s * 4 + q.dir * q.long + UP * 0.3, PALE, 0.5, 0.8, 0.15)
		cracks(q.at + q.dir * q.long * 0.95, 15, 6, { dir = q.dir, angle = 120 })
		shake(q.at + q.dir * q.long * 0.6, 0.6, 80)
	end }
	LOOK.sen_stamp = { hit = { "giant.step", 1, 0.9 }, land = function(q)
		erupt(round(q.at, q.r, 11, 0.1, 0.5), { stand = 0.3 })
		cracks(q.at, q.r, 7, { inner = 3 })
		ringOut(q.at, 3, q.r, 0.3, PALE, 0.4)
		dust(q.at, 3, 8)
		shake(q.at, 0.5, 60)
	end }

	-- ══ THE JUDICATOR ══
	LOOK.jud_lances = { wind = { "ab.charge", 0.6, 1.5 }, hit = { "arcane.beam", 0.8, 1.25 }, tell = function(q)
		-- (a hair of light lies where the beam will be)
		local l = Shapes.line()
		if l then
			local j = run(q.time, function(k)
				l.set(if q.body then spot(q.body, "Eyes", 0.7) else q.at + UP * 10, q.at + q.dir * q.long * min(1, k * 1.6) + UP * 0.6)
				l.look(PALE, 0.08 + 0.1 * k, 0.45 - 0.3 * k)
			end)
			q.off = function()
				j.over = true
				l.off()
			end
		end
	end, land = function(q)
		local from = if q.body then spot(q.body, "Eyes", 0.7) else q.at + UP * 10
		local to = q.at + q.dir * q.long + UP * 0.5
		beam(from, to, 0.5)
		beam(q.at + UP * 0.6, to, 0.34)
		erupt(along(q, 9, 0.08, 0.34), { stand = 0.25, color = BONE })
		glow(q.at + q.dir * q.long * 0.4 + UP * 3, VIOLET, 1.6, 22, 0.3)
		shake(q.at + q.dir * q.long * 0.4, 0.25, 60)
	end }
	LOOK.jud_grid = { wind = { "bell.chime", 0.5, 0.6 }, hit = { "arcane.blast", 0.7, 0.9 }, land = function(q)
		local s = side(q.dir)
		beam(q.at + UP * 0.5, q.at + q.dir * q.long + UP * 0.5, 0.42)
		for i = 1, 5 do
			local p = q.at + q.dir * (q.long * (i - 0.5) / 5) + s * rnd(-0.3, 0.3) * q.wide
			if there(p) then
				flash(p, p + UP * rnd(9, 16), PALE, 0.3, 0.35)
			end
		end
		erupt(along(q, 6, 0, 0.4), { stand = 0.2, color = BONE })
		shake(q.at + q.dir * q.long / 2, 0.3, 90)
	end }

	-- ══ THE HOLLOW ══
	LOOK.hol_behind = { wind = { "void.whisper", 1, 0.8 }, hit = { "void.reverse", 0.9, 1.3 }, tell = function(q)
		burst(q.at, 6, { size = 0.5, speed = 10, up = 20, secs = 1, color = DEEP })
		cracks(q.at, 9, 5, { color = VIOLET, secs = q.time })
	end, land = function(q)
		for k = -1, 1 do
			slash(q.at + UP * (3 + k * 1.3), q.dir, q.r * 0.9, min(150, q.angle), 20 + k * 9, VIOLET)
		end
		burst(q.at + q.dir * 8, 5, { size = 0.5, speed = 24, up = 10, dir = q.dir, secs = 0.9 })
		shake(q.at, 0.3, 40)
	end }
	LOOK.hol_run = { wind = { "ghost.exhale", 0.7, 1.3 }, hit = { "ab.dash", 0.9, 0.8 }, land = function(q)
		for k = -1, 1 do
			local o = side(q.dir) * k * 2 + UP * (1.6 + k * 0.5)
			flash(q.at + o, q.at + q.dir * q.long + o, if k == 0 then PALE else VIOLET, 0.34, 0.3, 0.06)
		end
		burst(q.at + q.dir * q.long * 0.9, 5, { size = 0.45, speed = 22, up = 12, dir = q.dir, secs = 0.9 })
		dust(q.at + q.dir * q.long * 0.5, 2, 3)
	end }
	LOOK.hol_hands = { hit = { "void.boom", 0.7, 1.2 }, land = function(q)
		local list = round(q.at, q.r, 9, 0.05, 0.6)
		for _, e in list do
			e.lean = -e.lean * 1.8 -- (they close over it, like fingers)
		end
		erupt(list, { stand = 0.35, color = DEEP })
		shake(q.at, 0.3, 45)
	end }

	-- ══ THE ARCHITECT ══
	LOOK.arc_wall = { wind = { "earth.rumble", 1, 0.9 }, hit = { "earth.burst", 0.9, 0.8 }, land = function(q)
		for i = 0, 3 do
			burst(q.at + q.dir * q.long * (i + 0.5) / 4, 2, { size = 0.6, speed = 13, up = 24, from = 3, secs = 1.1 })
		end
		shake(q.at + q.dir * q.long / 2, 0.4, 70)
	end }
	LOOK.arc_pillars = { wind = { "earth.rumble", 0.9, 1 }, hit = { "earth.burst", 0.8, 1 }, land = function(q)
		burst(q.at, 3, { size = 0.6, speed = 15, up = 26, from = 4, secs = 1.1 })
		dust(q.at, 2.6, 4)
		shake(q.at, 0.3, 60)
	end }
	LOOK.arc_press = { wind = { "golem.grind", 0.9, 0.8 }, hit = { "boss.crash", 1, 0.8 }, land = function(q)
		erupt(round(q.at, 19, 14, 0.06, 0.8), { stand = 0.5 })
		burst(q.at, 14, { size = 1, speed = 30, up = 26, from = 12 })
		cracks(q.at, 30, 9, { inner = 8, secs = 1.3 })
		for _ = 1, 3 do
			dust(q.at + out(rnd(0, 6)) * 12, 4, 5)
		end
		glow(q.at + UP * 6, PALE, 2.4, 34, 0.4)
		shake(q.at, 0.9, 110)
	end }
	LOOK.arc_sentence = { wind = { "ab.charge.big", 0.9, 0.6 }, hit = { "boss.avalanche", 1, 0.9 }, tell = function(q)
		-- where it can't see you: blue, behind each thing it built
		local list: { any } = {}
		local function stroke(a: Vector3, b: Vector3, w: number)
			local l = Shapes.line()
			if l then
				l.set(a + UP * 0.35, b + UP * 0.35)
				l.look(BLUE, w, 0)
				table.insert(list, l)
			end
		end
		for m, s in Fx.stones do
			if (s.look == "pillar" or s.look == "wall") and m.Parent then
				local d = Fx.flat(s.at - q.at)
				-- (as wide as what it hides behind looks from there)
				local across = side(d)
				local r = m.PrimaryPart.CFrame
				local half = math.abs(across:Dot(r.RightVector)) * m.PrimaryPart.Size.X / 2 + math.abs(across:Dot(r.LookVector)) * m.PrimaryPart.Size.Z / 2
				local w = across * half
				stroke(s.at + w, s.at + w + d * 20, 0.5)
				stroke(s.at - w, s.at - w + d * 20, 0.5)
				stroke(s.at + w + d * 20, s.at - w + d * 20, 0.5)
				for i = 1, 3 do
					stroke(s.at + d * (i * 5 + 1) - w * 0.7, s.at + d * (i * 5 + 1) + w * 0.7, 0.24)
				end
			end
		end
		local red = Fx.floorMark(q.time)
		q.off = function(landed)
			Fx.off(list)
			if red then
				red(landed)
			end
		end
	end, land = function(q)
		for k = 1, 5 do
			erupt(round(q.at, k * 26, 5 + k * 2, 0, 0.7 + k * 0.1), { stand = 0.3 })
		end
		cracks(q.at, 90, 12, { inner = 10, secs = 1.2 })
		ringOut(q.at, 6, 140, 0.55, PALE, 0.9)
		ringOut(q.at, 2, 120, 0.7, VIOLET, 0.6)
		glow(q.at + UP * 10, VIOLET, 3, 60, 0.5)
		shake(q.at, 1.2, 200)
	end }

	-- ══ THE SYSTEM ══ its hand, without it
	local function hand(q: any, size: number, white: boolean?)
		local p = Shapes.take("hand")
		if not p then
			return
		end
		local face = if q.body then Fx.flat(q.at - q.body:GetPivot().Position) else V(0, 0, 1)
		local base = CFrame.lookAt(q.at, q.at + face)
		local look = { color = if white then BONE else STONE, light = if white then VIOLET else PALE }
		-- (four threads from its palm to the floor: where it will be)
		local hold = Fx.lines(4)
		local j = run(q.time, function(_, _, t)
			local left = q.time - t
			-- (it hangs over you for the whole warning, and comes down in its last moment)
			local u = if left > 0.2 then 1 else (left / 0.2) ^ 2
			local y = 1 + 27 * u + sin(Fx.clock * 3) * 0.3 * u
			Shapes.put(p, base * CF(0, y, 0) * ANG(rad(-16) * u, 0, 0), size * max(0.05, soft(clamp(t / 0.25, 0, 1))), look)
			for i, l in hold do
				local o = out(i * pi / 2 + 0.8) * q.r * 0.6
				l.set(q.at + o + UP * y, q.at + o + UP * 0.3)
				l.look(VIOLET, 0.08, 0.5, 0.2)
			end
		end)
		q.off = function(landed)
			j.over = true
			Fx.off(hold)
			if not landed then
				Shapes.give(p)
				return
			end
			run(0.6, function(k)
				Shapes.put(p, base * CF(0, 0.1 - max(0, k - 0.3) ^ 2 * 6 * size, 0), size, look)
			end, function()
				Shapes.give(p)
			end)
		end
	end
	local function handDown(q: any)
		erupt(round(q.at, q.r, 10, 0.03, 0.5), { stand = 0.3 })
		burst(q.at, 5, { size = 0.6, speed = 24, up = 20, from = q.r * 0.6 })
		cracks(q.at, q.r * 1.6, 7, { inner = q.r * 0.5 })
		ringOut(q.at, q.r * 0.5, q.r * 1.1, 0.25, PALE, 0.4)
		dust(q.at, 3, 6)
		shake(q.at, 0.55, 70)
	end
	LOOK.sys_hand = { wind = { "void.suck", 0.5, 1.2 }, hit = { "ab.slam", 1, 0.8 }, tell = function(q)
		hand(q, 1.15)
	end, land = handDown }
	LOOK.adapt_side = { hit = { "ab.slam", 0.9, 0.9 }, tell = function(q)
		hand(q, 0.95)
	end, land = handDown }
	LOOK.fail_hands = { hit = { "ab.slam", 0.8, 1.1 }, tell = function(q)
		hand(q, 1, true)
	end, land = handDown }
	-- a line from its fingers that gets straight, till they let go
	local function thread(q: any, color: Color3, long: number, from: string, k0: number)
		local l = Shapes.line()
		if l then
			local j = run(q.time, function(k)
				l.set(if q.body then spot(q.body, from, k0) else q.at + UP * 20, q.at + q.dir * long * k + UP * 0.6)
				l.look(color, 0.12 + 0.2 * k, 0.3)
			end)
			q.off = function()
				j.over = true
				l.off()
			end
		end
	end
	LOOK.sys_flick = { wind = { "ab.charge", 0.6, 0.8 }, hit = { "ab.boom", 0.9, 1.1 }, tell = function(q)
		thread(q, PALE, q.r, "Pinch", 0.75)
	end, land = function(q)
		for i = 1, 4 do
			later(i * 0.035 - 0.03, function()
				-- (the air itself: thin bent lines, one behind the other)
				local r = q.r * i / 4.1
				local last
				for k = -3, 3 do
					local p = q.at + turned(q.dir, rad(k * q.angle / 6.2)) * r + UP * (1.2 + (3 - math.abs(k)) * 0.8)
					if last then
						flash(last, p, if i % 2 == 0 then VIOLET else PALE, 0.5, 0.3)
					end
					last = p
				end
			end)
			for k = -1, 1 do
				local d = turned(q.dir, rad(k * q.angle * 0.36))
				erupt({ { at = q.at + d * q.r * i / 4.3, wait = i * 0.035, size = 0.4 + i * 0.13, lean = d * 2 } }, { stand = 0.3 })
			end
		end
		dust(q.at + q.dir * q.r * 0.5, 3, 6)
		shake(q.at + q.dir * 20, 0.6, 90)
	end }
	LOOK.sys_ring = { wind = { "golem.grind", 0.7, 1.3 }, hit = { "boss.metal", 0.9, 0.8 }, tell = function(q)
		local list = {}
		for i = 1, 12 do
			list[i] = Shapes.take("ringseg")
		end
		local look = { color = STONE, light = VIOLET }
		local function set(y: number, s: number, turn: number)
			for i, p in list do
				Shapes.put(p, CF(q.at + UP * y) * ANG(0, i / 12 * 2 * pi + turn, 0), s, look)
			end
		end
		local j = run(q.time, function(_, _, t)
			local left = q.time - t
			local u = if left > 0.22 then 1 else (left / 0.22) ^ 2
			set(0.1 + 19 * u, 0.25 + 0.75 * soft(clamp(t / 0.5, 0, 1)), t * 0.7)
		end)
		q.off = function(landed)
			j.over = true
			if not landed then
				give(list)
				return
			end
			local turn = q.time * 0.7
			run(0.9, function(k)
				set(0.1 - max(0, k - 0.3) ^ 2 * 7, 1, turn)
			end, function()
				give(list)
			end)
		end
	end, land = function(q)
		erupt(round(q.at, q.r, 16, 0, 0.55, q.inner), { stand = 0.35 })
		burst(q.at, 8, { size = 0.6, speed = 30, up = 18, from = q.r * 0.7 })
		cracks(q.at, q.r + 12, 9, { inner = q.inner or 10 })
		shake(q.at, 0.7, 100)
	end }
	LOOK.sys_there = { wind = { "void.reverse", 0.7, 0.8 }, hit = { "heavy.whoosh", 1, 0.7 }, land = function(q)
		local d = if q.body then Fx.flat(q.body:GetPivot().LookVector) else V(0, 0, 1)
		slash(q.at + UP * 4, d, q.r * 0.95, 250, -5, PALE)
		slash(q.at + UP * 5.5, d, q.r * 0.8, 220, 6, VIOLET)
		erupt(round(q.at, q.r, 12, 0.04, 0.5), { stand = 0.25 })
		cracks(q.at, q.r, 7, { inner = 6 })
		shake(q.at, 0.6, 80)
	end }
	LOOK.sys_land = { hit = { "boss.crash", 1, 0.9 }, land = function(q)
		erupt(round(q.at, q.r, 16, 0.12, 0.8), { stand = 0.6 })
		burst(q.at, 12, { size = 0.9, speed = 30, up = 34, from = 6 })
		cracks(q.at, q.r * 1.5, 10, { inner = 5, secs = 1.5 })
		dust(q.at, 4, 12)
		glow(q.at + UP * 5, PALE, 2.4, 40, 0.5)
		shake(q.at, 1, 140)
	end }

	-- ── EXECUTION PROTOCOL ── for each stretch of every lit line a blade that nobody holds
	LOOK.execution = { wind = { "blade.draw", 0.9, 0.55 }, hit = { "metal.clang", 0.9, 0.5 }, tell = function(q)
		local lvl = Shapes.level().bits
		local n = min(if lvl < 0.5 then 1 elseif lvl < 0.9 then 2 else 3, max(1, math.floor(q.long / 55)))
		local list = {}
		for i = 1, n do
			local p = Shapes.take("blade")
			if p then
				local at = q.at + q.dir * (q.long * (i - 0.5) / n + rnd(-6, 6))
				table.insert(list, { p = p, base = CFrame.lookAt(at, at + q.dir) * ANG(0, pi / 2 + rnd(-0.14, 0.14), 0), wait = rnd(0, 0.06), h = rnd(0, 5) })
			end
		end
		local look = { color = STONE, light = PALE }
		local j = run(q.time, function(_, _, t)
			local left = q.time - t
			for _, e in list do
				local open = soft(clamp(t / 0.35 - e.wait, 0.03, 1))
				local u = if left > 0.16 then 1 else left / 0.16
				-- (it turns over in the air, point down, hangs there, and falls)
				local tip = pi * (1 - soft(clamp(t / (q.time * 0.55), 0, 1)))
				local y = -2 + (43 + e.h) * u
				Shapes.put(e.p, e.base * CF(0, y + 23, 0) * ANG(0, 0, tip) * CF(0, -23 * open, 0), open, look)
			end
		end)
		q.off = function(landed)
			j.over = true
			if not landed then
				for _, e in list do
					Shapes.give(e.p)
				end
				return
			end
			run(1, function(k)
				for _, e in list do
					Shapes.put(e.p, e.base * CF(0, -2 - max(0, k - 0.5) * 92, 0) * ANG(0, 0, if k < 0.3 then sin(k * 70) * 0.012 else 0), 1, look)
				end
			end, function()
				for _, e in list do
					Shapes.give(e.p)
				end
			end)
		end
	end, land = function(q)
		flash(q.at + UP * 0.5, q.at + q.dir * q.long + UP * 0.5, PALE, 0.6, 0.35)
		erupt(along(q, 7, 0, 0.55), { stand = 0.4 })
		cracks(q.at + q.dir * q.long / 2, 16, 5, { secs = 1.1 })
		dust(q.at + q.dir * q.long / 2, 3, 4)
		shake(q.at + q.dir * q.long / 2, 0.5, 120)
	end }
	LOOK.fracture = { land = function(q)
		burst(q.at, 3, { size = 0.9, speed = 20, up = 22, from = 15, secs = 1.3 })
		cracks(q.at, 20, 5, { secs = 0.7 })
	end }
	LOOK.command = { hit = { "earth.burst", 0.7, 1.3 }, land = function(q)
		flash(q.at + UP * 2, q.at + q.dir * q.long + UP, PALE, 0.5, 0.25, 0.1)
		cracks(q.at + q.dir * q.long * 0.8, 10, 4, { dir = q.dir, angle = 80, secs = 0.6 })
	end }
	-- ── CORRECTION ── its last blows over again, and backwards: what flew out comes in
	LOOK.correct = { wind = { "void.reverse", 0.6, 1.2 }, hit = { "void.suck", 0.9, 1.1 }, land = function(q)
		local list = {}
		local line = q.shape == "line"
		local mid = if line then q.at + q.dir * q.long / 2 else q.at
		for i = 1, bits(10) do
			local p = Shapes.any("shard")
			if not p then
				break
			end
			local at = if line then q.at + q.dir * q.long * rnd() + side(q.dir) * q.wide * rnd(-0.5, 0.5) else q.at + out(i / 10 * 2 * pi + rnd(0, 0.5)) * max(6, q.r)
			table.insert(list, { p = p, a = at, r = ANG(rnd(0, 6), rnd(0, 6), 0), s = rnd(0.4, 0.8) })
		end
		local to = if q.body then spot(q.body, "Palm", 0.7) else mid + UP * 18
		local look = { color = BONE }
		run(0.7, function(k)
			local u = k * k
			for _, e in list do
				local p = e.a:Lerp(mid, min(1, u * 1.6)):Lerp(to, max(0, u * 1.5 - 0.5)) + UP * sin(k * pi) * 5
				Shapes.put(e.p, CF(p) * ANG(0, k * 7, 0) * e.r, e.s * (1 - u * 0.6), look)
			end
		end, function()
			for _, e in list do
				Shapes.give(e.p)
			end
		end)
		ringOut(mid, max(8, q.r), 2, 0.4, VIOLET, 0.4)
		shake(mid, 0.3, 60)
	end }

	-- ══ WHAT IT LEARNED ══ you are always close: its ribs shut round it, and open
	LOOK.adapt_near = { wind = { "golem.grind", 0.8, 1.1 }, hit = { "golem.smash", 1, 0.9 }, tell = function(q)
		local list = {}
		for i = 1, 10 do
			list[i] = Shapes.take("rib")
		end
		local look = { color = STONE }
		local function set(k: number, open: number)
			for i, p in list do
				local d = out(i / 10 * 2 * pi)
				local at = q.at + d * (13 + open * 9)
				Shapes.put(p, CFrame.lookAt(at, at - d) * ANG(-open * 1.25, 0, 0) * CF(0, -24 * (1 - k), 0), 1, look)
			end
		end
		local j = run(q.time, function(k)
			set(soft(min(1, k * 1.5)), 0)
		end)
		q.off = function(landed)
			j.over = true
			if not landed then
				give(list)
				return
			end
			run(0.55, function(k)
				set(1 - max(0, k - 0.6) * 2.4, 1 - (1 - k) ^ 3)
			end, function()
				give(list)
			end)
		end
	end, land = function(q)
		burst(q.at, 12, { size = 0.7, speed = 34, up = 20, from = 12 })
		cracks(q.at, q.r, 9, { inner = 10 })
		ringOut(q.at, 10, q.r, 0.25, PALE, 0.6)
		shake(q.at, 0.8, 90)
	end }
	LOOK.adapt_far = { wind = { "ab.charge", 0.8, 1.2 }, hit = { "ab.beam.void", 0.9, 1.2 }, tell = function(q)
		thread(q, VIOLET, q.long, "Pinch", 0.75)
	end, land = function(q)
		local p = if q.body then spot(q.body, "Pinch", 0.75) else q.at + UP * 20
		beam(p, q.at + q.dir * q.long + UP, 0.8)
		beam(q.at + UP, q.at + q.dir * q.long + UP, 0.5)
		erupt(along(q, 12, 0.1, 0.5), { stand = 0.3 })
		glow(q.at + q.dir * 40 + UP * 4, VIOLET, 2, 30, 0.35)
		shake(q.at + q.dir * 40, 0.5, 90)
	end }

	-- ══ ITS COPIES ══ thin, and never quite right
	LOOK.copy_cut = { hit = { "blade.swish", 0.8, 0.9 }, land = function(q)
		slash(q.at + UP * 2.6, q.dir, q.r * 0.85, min(200, q.angle), 12, VIOLET)
	end }
	LOOK.copy_bolt = { wind = { "bow.draw", 0.6, 0.9 }, hit = { "bow.release", 0.8, 0.8 }, land = function(q)
		flash(q.at + UP * 2.8, q.at + q.dir * q.long + UP * 2.2, VIOLET, 0.34, 0.3, 0.05)
		flash(q.at + UP * 2.8, q.at + q.dir * q.long * 0.96 + UP * 2.2, PALE, 0.16, 0.34)
	end }
	LOOK.copy_burst = { wind = { "spell.whoosh", 0.6, 0.8 }, hit = { "arcane.burst", 0.8, 0.8 }, land = function(q)
		erupt(round(q.at, q.r, 7, 0.05, 0.4), { stand = 0.25, color = BONE })
		ringOut(q.at, 2, q.r, 0.28, VIOLET, 0.4)
	end }

	-- ══ SYSTEM FAILURE ══ everything is pale, and comes out of its chest
	LOOK.fail_gather = { hit = { "boss.boom", 1, 0.9 }, land = function(q)
		erupt(round(q.at, q.r, 14, 0.05, 0.7), { stand = 0.4, color = BONE })
		burst(q.at, 10, { size = 0.8, speed = 30, up = 26, from = 6, color = BONE })
		cracks(q.at, q.r * 1.3, 9, { inner = 5, color = VIOLET })
		ringOut(q.at, 3, q.r * 1.1, 0.3, VIOLET, 0.6)
		glow(q.at + UP * 6, VIOLET, 2.6, 36, 0.4)
		shake(q.at, 0.9, 110)
	end }
	LOOK.fail_rays = { wind = { "ab.charge", 0.7, 1.4 }, hit = { "ab.beam.energy", 0.9, 1.1 }, tell = function(q)
		thread(q, VIOLET, q.long, "Heart", 0.66)
	end, land = function(q)
		local p = if q.body then spot(q.body, "Heart", 0.66) else q.at + UP * 18
		beam(p, q.at + q.dir * q.long + UP, 0.42)
		beam(q.at + UP * 0.8, q.at + q.dir * q.long + UP * 0.8, 0.4)
		erupt(along(q, 7, 0.1, 0.45), { stand = 0.25, color = BONE })
		shake(q.at, 0.3, 60)
	end }
	local _ = sound
end
