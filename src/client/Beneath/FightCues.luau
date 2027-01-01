--!optimize 2
--[[
	WHAT HAPPENS IN THE FIGHT WITH THE SYSTEM THAT IS NO MARK ON THE FLOOR (client/Beneath/FightFx): one function for each
	word of the server's, CUE["sys..."](message). Places come as { x, y, z }, bodies as their models (which may be gone).

		the guardians     a figure and its judgement, shadows, a wall that breaks, how each of the four falls
		the powers        the slabs that will hang, the gray field, copies, threads, stones that hang still
		system failure    the armour goes, it falls to pieces and comes together, the last sphere
]]
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lay = require(ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Beneath"):WaitForChild("Lay")) :: any
local Shapes = require(script.Parent:WaitForChild("FightShapes")) :: any
local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, min, max, clamp, sqrt, abs = math.sin, math.cos, math.pi, math.min, math.max, math.clamp, math.sqrt, math.abs
local UP = V(0, 1, 0)
local PALE, VIOLET, DEEP, STONE, BONE, BLUE = Shapes.PALE, Shapes.VIOLET, Shapes.DEEP, Shapes.STONE, Shapes.BONE, Shapes.BLUE
local RED = Color3.fromRGB(255, 64, 76) -- (client/FloorMarks' own: it will hit here)
local GOLD = Color3.fromRGB(255, 206, 110) -- (hit it now)
local DARK = Color3.fromRGB(10, 8, 18)
local GRAY = Color3.fromRGB(150, 150, 158)

return function(Fx: any)
	local CUE = Fx.CUE
	local run, later, burst, erupt, flash, beam, cracks = Fx.run, Fx.later, Fx.burst, Fx.erupt, Fx.flash, Fx.beam, Fx.cracks
	local round, ringOut, side, flat, spot, rnd, out, soft, v3 = Fx.round, Fx.ringOut, Fx.side, Fx.flat, Fx.spot, Fx.rnd, Fx.out, Fx.soft, Fx.v3
	local dust, shake, glow, bits, sound = Fx.dust, Fx.shake, Fx.glow, Fx.bits, Fx.sound
	local lines, off, circle, hex, keep, drop, finish = Fx.lines, Fx.off, Fx.circle, Fx.hex, Fx.keep, Fx.drop, Fx.finish
	local centre, slabAt, slabState = Fx.centre, Fx.slabAt, Fx.slabState
	local function turn(): CFrame
		return ANG(rnd(0, 6), rnd(0, 6), rnd(0, 6))
	end
	local function give(list: any)
		for _, e in list do
			Shapes.give(e.p)
		end
	end
	-- so many stones, each with what `f` says about it (fewer on a small computer)
	local function some(n: number, kind: string?, f: (number) -> any): any
		local list = {}
		for i = 1, bits(n) do
			local p = Shapes.any(kind or (if i % 3 == 0 then "rubble" else "shard"))
			if not p then
				break
			end
			local e = f(i)
			e.p = p
			table.insert(list, e)
		end
		return list
	end

	-- ══ THE JUDICATOR'S FIGURE ══ its lines are drawn one after another; shut, it judges what is inside
	function CUE.sysFigure(d)
		local pts, mid = {}, Vector3.zero
		for i, p in d.pts do
			pts[i] = v3(p)
			mid += pts[i] / #d.pts
		end
		local n = #pts
		local low, high, teeth = lines(n), lines(n), lines(n * 2)
		local key = "figure" .. d.n
		sound("ab.charge", mid, 0.7, 0.7)
		local j: any = nil
		j = run(d.up + d.stays, function(_, _, t)
			local k = clamp(t / d.up, 0, 1)
			local up = t >= d.up
			if up and not j.shut then
				j.shut = true
				sound("bell.hit", mid, 1, 0.6)
				shake(mid, 0.3, 60)
			end
			local judge = clamp((t - d.up) / d.judge, 0, 1)
			for i = 1, n do
				local a, b = pts[i], pts[i % n + 1]
				local e = a:Lerp(b, soft(k))
				if low[i] then
					low[i].set(a + UP * 0.35, e + UP * 0.35)
					low[i].look(RED, if up then 0.5 else 0.3)
				end
				if high[i] then
					high[i].set(a + UP * 7.5, e + UP * 7.5)
					high[i].look(if up then PALE else VIOLET, if up then 0.3 + 0.08 * sin(Fx.clock * 30 + i) else 0.16, if up then 0 else 0.3)
				end
				-- (the strokes go in toward its middle as its time runs out)
				for s = 0, 1 do
					local l = teeth[i * 2 - s]
					if l then
						if up and t < d.up + d.judge then
							local p = a:Lerp(b, 0.33 + s * 0.34)
							l.set(p + UP * 0.3, p:Lerp(mid, judge * 0.94) + UP * 0.3)
							l.look(RED, 0.42, 0.15)
						else
							l.beam.Enabled = false
						end
					end
				end
			end
		end, function()
			Fx.kept[key] = nil
			off(low)
			off(high)
			off(teeth)
		end)
		j.pts, j.mid = pts, mid
		Fx[key] = j
		keep(key, function()
			finish(j)
		end)
	end
	function CUE.sysJudged(d)
		local j = Fx["figure" .. d.n]
		if not j then
			return
		end
		for _, p in j.pts do
			beam(p + UP * 7.5, j.mid + UP * 0.5, 0.4)
		end
		local list = {}
		for i = 1, 16 do
			table.insert(list, { at = j.mid:Lerp(j.pts[i % #j.pts + 1], rnd(0.1, 0.8)), wait = rnd(0, 0.08), size = 0.8 })
		end
		erupt(list, { stand = 0.35, color = BONE })
		cracks(j.mid, 24, 8)
		glow(j.mid + UP * 6, PALE, 2.4, 40, 0.4)
		sound("arcane.blast", j.mid, 1, 0.7)
		shake(j.mid, 0.6, 90)
	end
	function CUE.sysFigureEnd(d)
		local key = "figure" .. d.n
		local j = Fx[key]
		drop(key)
		Fx[key] = nil
		if j and d.cut then
			sound("frost.shatter", j.mid, 1, 0.7)
			for i, p in j.pts do
				local q = j.pts[i % #j.pts + 1]
				flash(p + UP * 7.5, q + UP, PALE, 0.4, 0.4)
				burst((p + q) / 2 + UP * 6, 2, { size = 0.4, speed = 12, up = 4, color = BONE, secs = 1 })
			end
		end
	end
	function CUE.sysBurn(d)
		burst(v3(d.at), 4, { size = 0.3, speed = 16, up = 16, color = BONE, secs = 0.7 })
		sound("volt.zap", v3(d.at), 0.8, 0.8)
	end

	-- ══ THE SENTINEL ══
	function CUE.sysLand(d)
		local at = v3(d.at)
		dust(at, if d.quiet then 2.4 else 4, if d.quiet then 5 else 10)
		if d.quiet then
			sound("golem.grind", at, 0.8, 0.8)
			return
		end
		cracks(at, 18, 8, { inner = 4 })
		burst(at, 6, { size = 0.7, speed = 24, up = 24, from = 4 })
		shake(at, 0.8, 120)
		sound("boss.quake", at, 0.9, 1)
	end
	function CUE.sysStuck(d)
		local at = v3(d.at)
		sound("metal.clang", at, 1, 0.6)
		erupt(round(at, 7, 8, 0.05, 0.6), { stand = max(0.3, d.secs - 0.5) })
	end

	-- ══ THE HOLLOW ══ a shadow: a long dark line, its head where it goes. It gives no light
	local function shadow(from: Vector3, to: Vector3, secs: number, r: number?)
		local n = if r then 6 else 4
		local list = lines(n)
		for _, l in list do
			l.dark(true)
		end
		local f = flat(to - from)
		local w = side(f)
		run(secs + 0.25, function(_, _, t)
			local k = soft(clamp(t / secs, 0, 1))
			local gone = clamp((t - secs) / 0.25, 0, 1)
			local head = from:Lerp(to, k) + UP * 0.25
			if list[1] then
				list[1].set(from:Lerp(to, if r then 0 else max(0, k - 0.45)) + UP * 0.25, head)
				list[1].look(DARK, 0.6, 0.2 + 0.8 * gone, 2.6)
			end
			-- (its fingers)
			for i = 2, n do
				if list[i] then
					local u = (i - 2) / (n - 2) - 0.5
					list[i].set(head - f * 1.5 + w * u * 2, head + (f * cos(u * 2.2) + w * sin(u * 2.2)) * (r or 6) * (if r then k else 0.6))
					list[i].look(DARK, 1.1, 0.25 + 0.75 * gone, 0.3)
				end
			end
		end, function()
			off(list)
		end)
	end
	function CUE.sysSink(d)
		sound("void.suck", v3(d.at), 0.8, 1.1)
		burst(v3(d.at), 4, { size = 0.4, speed = 9, up = 10, color = DEEP, secs = 0.8 })
	end
	function CUE.sysShadow(d)
		shadow(v3(d.from), v3(d.to), d.secs)
	end
	function CUE.sysHand(d)
		shadow(v3(d.from), v3(d.to), d.secs * 0.9, d.r)
		sound("void.whisper", v3(d.to), 0.6, 0.7)
	end

	-- ══ THE ARCHITECT ══
	function CUE.sysBridge(d)
		local at = v3(d.at)
		local list = lines(6)
		run(d.secs, function(k)
			for i, l in list do
				local a = i / 6 * 2 * pi
				l.set(at + out(a) * 21 * (1 - k * 0.7), at + out(a) * 21)
				l.look(VIOLET, 0.3, 0.2)
			end
		end, function()
			off(list)
			if not Fx.stopping then
				burst(at, 8, { size = 0.6, speed = 14, up = 20, from = 16, secs = 1 })
				sound("earth.burst", at, 0.8, 0.9)
			end
		end)
	end
	-- two slabs beside yours go up, and both come down on it: lines from their corners to where
	function CUE.sysPress(d)
		local at = slabAt(d.slab)
		for _, i in d.up or {} do
			local from = slabAt(i)
			local posts = lines(6)
			run(d.secs, function(k, _, t)
				local _, y = slabState(i)
				for n, l in posts do
					local x, z = Lay.corner(n)
					local o = V(x * 0.9, 0, z * 0.9)
					l.set(from + o + UP * (y - 4) * min(1, t / 0.6), at + o * 0.9 + UP * 0.4)
					l.look(if k > 0.55 then RED else VIOLET, 0.2, 0.35 + 0.25 * sin(t * 12 + n))
				end
			end, function()
				off(posts)
			end)
			burst(from, 4, { kind = "rubble", size = 0.9, speed = 8, up = 6, from = 15, secs = 1.2 })
			sound("golem.grind", from, 0.9, 0.7)
		end
	end
	-- stone that lifts round somebody who gathers strength
	local function gather(m: any, secs: number, n: number, r: number, color: Color3)
		local list = some(n, nil, function()
			return { a = rnd(0, 6), r = r * rnd(0.6, 1.2), y = rnd(0, 14), s = rnd(0.3, 0.8), w = rnd(0.8, 1.6), t = turn() }
		end)
		local look = { color = color }
		run(secs, function(k, _, t)
			local at = if m.Parent then m:GetPivot().Position else centre()
			local u = soft(min(1, k * 1.3))
			for _, e in list do
				local a = e.a + t * e.w * (1 + k * 2)
				Shapes.put(e.p, CF(at + out(a) * e.r * (1.3 - u * 0.5) + UP * (-7 + u * (8 + e.y))) * ANG(0, a * 2, 0) * e.t, e.s * u + 0.02, look)
			end
		end, function()
			give(list)
		end)
	end
	function CUE.sysLoad(d)
		if d.body then
			gather(d.body, d.secs, 26, 16, STONE)
		end
		sound("earth.quake", v3(d.at), 1, 0.9)
	end
	-- something that stood there is broken
	function CUE.sysBreak(d)
		local at = v3(d.at)
		local quiet = d.quiet
		local wide, tall, long = d.wide or 4, d.tall or 8, d.long or 0
		if long > wide * 1.5 then
			local dir = ANG(0, d.yaw or 0, 0).RightVector
			for i = -2, 2 do
				burst(at + dir * long * i / 5 + UP * tall * 0.35, if quiet then 2 else 4, { kind = "rubble", size = max(0.8, wide * 0.34), speed = 13, up = 8, from = 2, secs = 1.5 })
			end
		else
			for i = 1, 3 do
				burst(at + UP * tall * i / 4, if quiet then 1 else 3, { kind = "rubble", size = max(0.5, wide * 0.32), speed = 12, up = 8, from = 1.5, secs = 1.5 })
			end
		end
		dust(at, 2.6, 6)
		if d.look == "thread" then
			sound("chain.rattle", at, if quiet then 0.6 else 1, 1.3)
		else
			sound("golem.crumble", at, if quiet then 0.6 else 1)
		end
	end

	-- ══ OPEN ══ a gold line round its feet, which runs out as its time does
	function CUE.sysOpen(d)
		local m = d.body
		if not m then
			return
		end
		local who = m:GetAttribute("SysWho") or "system"
		local r = if who == "system" then 10 elseif who == "copy" then 3.5 else 7
		local list = lines(16)
		local key = "open" .. tostring(m:GetAttribute("SysWho")) .. tostring(m.Name)
		local j = run(d.secs, function(k)
			if m.Parent and m.PrimaryPart then
				local p = m.PrimaryPart.CFrame.Position
				local yes, y = Fx.there(p)
				circle(list, V(p.X, (if yes then y else centre().Y) + 0.35, p.Z), r, 0, 1 - k)
				for _, l in list do
					l.look(GOLD, 0.36)
				end
			end
		end, function()
			Fx.kept[key] = nil
			off(list)
		end)
		keep(key, function()
			finish(j)
		end)
	end

	-- ══ HOW THE FOUR FALL ══ each in its own way (the body itself: client/Beneath/Anim)
	local FALLS: { [string]: (any, Vector3, number) -> () } = {}
	-- armour: plate after plate off it, from the top, each with its clang; then the whole weight
	function FALLS.sentinel(m, at, secs)
		for i = 1, 6 do
			later(i * secs / 8, function()
				local p = spot(m, "", 0.95 - i * 0.12)
				burst(p, 3, { size = 0.9, speed = 16, up = 6, secs = 1.6 })
				sound("metal.clang", p, 0.8, 0.5 + i * 0.05)
			end)
		end
		later(secs * 0.95, function()
			dust(at, 4, 10)
			cracks(at, 22, 9, { inner = 5, secs = 1.4 })
			sound("boss.crash", at, 1, 0.8)
			shake(at, 0.8, 100)
		end)
	end
	-- ruled lines cut it into even slices, from the floor up
	function FALLS.judicator(m, _at, secs)
		for i = 1, 7 do
			later(i * secs / 9, function()
				local p = spot(m, "", i / 8)
				for k = 1, 3 do
					local a = k / 3 * 2 * pi + i
					flash(p + out(a) * 7, p - out(a) * 7, PALE, 0.26, 0.3)
				end
				burst(p, 2, { size = 0.6, speed = 10, up = 2, color = BONE, secs = 1.4 })
				sound("frost.cracks", p, 0.8, 0.8 + i * 0.05)
			end)
		end
		later(secs * 0.9, function()
			sound("frost.shatter", spot(m, "", 0.5), 1, 0.6)
		end)
	end
	-- its own shadow takes it: everything goes inward and down
	function FALLS.hollow(_m, at, secs)
		for i = 1, 7 do
			later(i * 0.12, function()
				shadow(at + out(i / 7 * 2 * pi) * 24, at, secs * 0.45)
			end)
		end
		sound("undead.wail", at, 0.9, 0.7)
		later(secs * 0.8, function()
			sound("void.boom", at, 1, 0.8)
			ringOut(at, 14, 1, 0.4, VIOLET, 0.5)
		end)
	end
	-- it comes down storey by storey, like a house
	function FALLS.architect(m, at, secs)
		for i = 1, 5 do
			later(i * secs / 7, function()
				burst(spot(m, "", i / 6), 5, { kind = "rubble", size = 1.1, speed = 13, up = 6, from = 3, secs = 1.7 })
				dust(at, 4, 7)
				sound("golem.crumble", at, 1, 0.7 + i * 0.04)
				shake(at, 0.4, 70)
			end)
		end
	end
	function CUE.sysFell(d)
		local f = FALLS[d.who]
		if f and d.body then
			f(d.body, v3(d.at), d.secs)
		end
		drop("open" .. tostring(d.who) .. tostring(d.body and d.body.Name))
	end
	-- (the Architect's outer stone is off: from here on it is hurt)
	function CUE.sysPlates(d)
		local at = v3(d.at)
		for i = 1, 4 do
			burst(at + UP * i * 4, 4, { size = 1, speed = 26, up = 14, secs = 1.7 })
		end
		sound("boss.metal", at, 1, 0.9)
		shake(at, 0.6, 80)
	end

	-- ══ THE SYSTEM ══ it was there; it is here
	function CUE.sysThere(d)
		local a, b = v3(d.from), v3(d.to)
		for _, p in { a, b } do
			local list = lines(7)
			local new = p == b
			run(0.34, function(k)
				for i, l in list do
					local u = (i - 4) * 2.3 * (if new then k else 1 - k)
					local q = p + V(u, 0, 0)
					l.set(q + UP * (1 + abs(i - 4) * 1.4), q + UP * (32 - abs(i - 4) * 3))
					l.look(if i % 2 == 0 then PALE else VIOLET, 0.34 * (1 - k * 0.7), k * k)
				end
			end, function()
				off(list)
			end)
		end
		sound("ab.teleport", b, 1, 0.55)
	end
	-- two fingers stop your blow
	function CUE.sysCatch(d)
		if d.body then
			local p = spot(d.body, "Pinch", 0.72)
			for i = 1, 4 do
				local a = i / 4 * pi + 0.4
				flash(p + V(cos(a), sin(a), 0) * 4, p - V(cos(a), sin(a), 0) * 4, PALE, 0.24, 0.24)
			end
			sound("blade.hit", p, 0.9, 0.6)
		end
	end
	function CUE.sysPower(d)
		Fx.write(d.title, d.line, 2.4)
		sound("bell.ring", nil, 0.7, 0.45)
	end
	function CUE.sysLearned(d)
		Fx.write(d.line, nil, 2.4)
		sound("arcane.morph", nil, 0.8, 0.7)
	end

	-- ══ AUTHORITY ══ the slabs that will hang, before they do: blue, get on one
	function CUE.sysLift(d)
		local list: { any } = {}
		for _, i in d.slabs do
			table.insert(list, { i = i, at = (slabAt(i)), hex = lines(6), up = lines(2) })
		end
		local j = run(d.wind + d.secs, function(_, _, t)
			for _, e in list do
				local _, y = slabState(e.i)
				local top = e.at + UP * (y + 0.5)
				hex(e.hex, top, 0.92)
				for _, l in e.hex do
					l.look(BLUE, 0.36, if t < d.wind then 0.15 + 0.3 * (0.5 + 0.5 * sin(t * 9)) elseif t < d.wind + 2.5 then 0.15 else 0.5)
				end
				for n, l in e.up do
					if t < d.wind + 1 then
						local k = (t * 0.9 + e.i * 0.13 + n * 0.5) % 1
						local o = out(n * 2.4 + e.i) * 7
						l.set(top + o + UP * k * 16, top + o + UP * (k * 16 + 5))
						l.look(BLUE, 0.24, k)
					else
						l.beam.Enabled = false
					end
				end
			end
		end, function()
			Fx.kept.lift = nil
			for _, e in list do
				off(e.hex)
				off(e.up)
			end
		end)
		keep("lift", function()
			finish(j)
		end)
		sound("gate.suck", nil, 0.8, 0.7)
		-- and as it turns over: what is loose goes up with you
		later(d.wind, function()
			if j.over then
				return
			end
			sound("ab.launch", nil, 0.9, 0.6)
			local c = centre()
			local up = some(30, nil, function()
				return { at = c + out(rnd(0, 6.3)) * sqrt(rnd()) * 125, v = rnd(14, 34), r = turn(), s = rnd(0.3, 0.9), w = rnd(-2, 2) }
			end)
			local look = { color = STONE }
			run(d.secs + 1.2, function(k, dt, t)
				for _, e in up do
					e.v = if t < d.up then e.v + 10 * dt elseif t < d.secs then e.v * (1 - dt * 0.9) else e.v - 120 * dt
					e.at += UP * e.v * dt
					Shapes.put(e.p, CF(e.at) * ANG(t * e.w, t * e.w * 0.7, 0) * e.r, e.s * (if k > 0.9 then max(0.02, (1 - k) * 10) else 1), look)
				end
			end, function()
				give(up)
			end)
		end)
	end
	function CUE.sysDown(_d)
		drop("lift")
		sound("gate.down", nil, 0.9, 0.8)
	end
	function CUE.sysPlate(d)
		local out_ = Fx.floorMark(d.time)
		if out_ then
			keep("plate", function()
				out_(false)
			end)
		end
		sound("ab.charge.big", nil, 0.8, 0.7)
	end
	function CUE.sysPlateEnd(_d)
		drop("plate")
		local c = centre()
		for k = 1, 4 do
			erupt(round(c, k * 31, 4 + k * 3, 0, 0.9), { stand = 0.45 })
		end
		cracks(c, 100, 12, { inner = 8, secs = 1.2 })
		ringOut(c, 10, 136, 0.5, PALE, 0.9)
		sound("boss.boom", nil, 1, 0.8)
		shake(c, 1.1, 220)
	end

	-- ══ NULLIFICATION ══ a gray edge that walks outward, and inside it nothing of yours answers
	function CUE.sysField(d)
		local at = v3(d.at)
		local rim, rim2 = lines(26), lines(26)
		local list = some(20, "shard", function(i)
			return { a = i / 20 * 2 * pi, y = rnd(3, 15), s = rnd(0.5, 1), w = rnd(-1, 1) }
		end)
		local look = { color = GRAY }
		local long = d.wind + d.grow + d.stay
		local j = run(long, function(_, _, t)
			local u = t - d.wind
			local r = if u < 0 then 4 * soft(t / d.wind) else min(d.r, 4 + (d.r - 4) * u / d.grow)
			local gone = clamp((t - long + 0.5) / 0.5, 0, 1)
			circle(rim, at + UP * 0.35, r, t * 0.12)
			circle(rim2, at + UP * (9 + sin(t * 2) * 0.6), r, -t * 0.1)
			for i, l in rim do
				l.look(GRAY, 0.6, 0.05 + 0.3 * (0.5 + 0.5 * sin(t * 7 + i * 1.9)) + gone * 0.6)
			end
			for i, l in rim2 do
				l.look(GRAY, 0.2, 0.3 + 0.5 * (0.5 + 0.5 * sin(t * 11 + i * 2.7)) + gone * 0.2)
			end
			for _, e in list do
				local a = e.a + t * 0.22
				Shapes.put(e.p, CF(at + out(a) * r + UP * (e.y + sin(t * 1.4 + e.a * 3))) * ANG(t * e.w, a, 0.3), e.s * min(1, r / 20) * (1 - gone) + 0.02, look)
			end
		end, function()
			Fx.kept.field = nil
			off(rim)
			off(rim2)
			give(list)
		end)
		keep("field", function()
			finish(j)
		end)
		sound("void.suck", at, 1, 0.6)
	end
	function CUE.sysHush(d)
		Fx.hush = if d.on then 1 else 0
		if d.on then
			sound("ab.ui.fizzle", nil, 0.9, 0.7)
		end
	end

	-- ══ SPATIAL FRACTURE ══ (the slabs themselves: client/Beneath/Place)
	function CUE.sysFracture(d)
		sound("golem.crack", nil, 0.9, 0.7)
		for _, i in d.slabs do
			local at = slabAt(i)
			local _, y = slabState(i)
			local ring = lines(6)
			-- (its seams open: a pale line all round that gets wider)
			run(d.wind, function(k, _, t)
				hex(ring, at + UP * (y + 0.4), 0.98)
				for n, l in ring do
					l.look(if d.last then PALE else VIOLET, 0.2 + 0.5 * k, 0.35 * (0.5 + 0.5 * sin(t * (8 + 10 * k) + n)))
				end
			end, function()
				off(ring)
				if d.last and not Fx.stopping then
					burst(at + UP * y, 5, { kind = "rubble", size = 1, speed = 10, up = 12, from = 16, secs = 1.4, color = BONE })
				end
			end)
		end
	end

	-- ══ REPLICATION ══
	function CUE.sysMiss(d)
		local at = v3(d.at)
		for i = 1, 5 do
			flash(at + V(rnd(-3, 3), i - 3, rnd(-3, 3)), at + V(rnd(-3, 3), i - 3, rnd(-3, 3)), PALE, 0.2, 0.4)
		end
		sound("volt.static", at, 0.8, 0.7)
	end
	function CUE.sysCopyEnd(d)
		local at = v3(d.at)
		for i = 1, 8 do
			local o = out(i / 8 * 2 * pi) * 1.4
			flash(at + o - UP * 2.6, at + o + UP * rnd(3, 9), if i % 2 == 0 then VIOLET else PALE, 0.2, 0.6)
		end
		burst(at - UP * 2, 4, { size = 0.3, speed = 8, up = 22, color = BONE, secs = 1 })
		sound("frost.shatter", at, 0.7, 0.8)
	end

	-- ══ CORRECTION ══ what fell comes up again, the way it went
	function CUE.sysCorrect(d)
		local list = {}
		for k, i in d.slabs do
			local at = slabAt(i)
			for _, e in some(3, "rubble", function()
				return { at = at + V(rnd(-14, 14), 0, rnd(-14, 14)), due = k / (#d.slabs + 1), s = rnd(0.8, 1.7), r = turn() }
			end) do
				table.insert(list, e)
			end
		end
		sound("void.reverse", nil, 1, 0.6)
		local look = { color = STONE }
		local j = run(d.wind + d.secs, function(_, _, t)
			local u = (t - d.wind) / d.secs
			for _, e in list do
				local k = clamp((u - e.due + 0.35) / 0.35, 0, 1)
				Shapes.put(e.p, CF(e.at - UP * (90 * (1 - sqrt(k)) + 3)) * ANG(-t * 2, t, 0) * e.r, if k <= 0 or k >= 1 then 0.02 else e.s, look)
			end
		end, function()
			Fx.kept.correct = nil
			give(list)
		end)
		keep("correct", function()
			finish(j)
		end)
	end
	function CUE.sysThreadCut(_d)
		sound("whip.crack", nil, 1, 0.8)
	end
	function CUE.sysCorrectEnd(d)
		drop("correct")
		if not d.cut then
			sound("holy.swell", nil, 0.7, 0.6)
			return
		end
		sound("frost.shatter", nil, 1, 0.5)
		local m = Fx.bodyOf("system")
		if m then
			local p = spot(m, "Palm", 0.66)
			for _ = 1, 8 do
				flash(p, p + V(rnd(-1, 1), rnd(-0.6, 1), rnd(-1, 1)).Unit * rnd(8, 20), PALE, 0.28, 0.4, 0.05)
			end
			shake(p, 0.6, 120)
		end
	end

	-- ══ ABSOLUTE COMMAND ══ everything hangs, and stops at once; then one after another they come for you
	function CUE.sysStones(d)
		local set: any = {}
		local c = centre()
		for k, s in d.list do
			local p = Shapes.any("rubble")
			if p then
				set[k] = { p = p, at = V(s[1], s[2], s[3]), s = s[4] / 2, a = rnd(0, 6), r = turn() }
			end
		end
		local still = d.hold * 0.5
		local look = { color = STONE }
		local key = "stones" .. d.n
		local j = run(14, function(_, _, t)
			if t > still + 0.1 and Fx["still" .. d.n] then
				return -- (not one of them moves)
			end
			Fx["still" .. d.n] = t > still or nil
			local k = soft(clamp(t / still, 0, 1))
			local a = min(t, still) * 4
			for _, e in set do
				if not e.gone then
					Shapes.put(e.p, CF(e.at.X, c.Y - 2 + (e.at.Y - c.Y + 2) * k, e.at.Z) * ANG(a + e.a, a * 0.7, 0) * e.r, e.s, look)
				end
			end
		end, function()
			Fx.kept[key], Fx[key], Fx["still" .. d.n] = nil, nil, nil
			for _, e in set do
				if not e.gone then
					Shapes.give(e.p)
				end
			end
		end)
		Fx[key] = set
		keep(key, function()
			finish(j)
		end)
		sound("earth.rumble", nil, 1, 0.7)
		later(still, function()
			sound("gate.whomp", nil, 0.9, 0.7)
		end)
	end
	function CUE.sysStoneFly(d)
		local set = Fx["stones" .. d.n]
		local e = set and set[d.k]
		if not e or e.gone then
			return
		end
		e.gone = true
		local to, aim = v3(d.to), v3(d.at)
		local l = Shapes.line()
		local start = e.at
		local dir = (aim + UP * 1.5 - start).Unit
		local look = { color = STONE }
		run(d.time, function(k, _, t)
			-- (it turns to you, draws back, and trembles)
			local j = V(rnd(-1, 1), rnd(-1, 1), rnd(-1, 1)) * 0.22 * k
			local cf = CFrame.lookAt(start + j - dir * 3 * k, start + dir * 30)
			local left = d.time - t
			if left < 0.13 then
				cf = CF(start:Lerp(aim + UP, 1 - left / 0.13)) * cf.Rotation
			end
			Shapes.put(e.p, cf * ANG(pi / 2 * soft(k), 0, 0), e.s, look)
			if l then
				l.set(start, aim + UP * 0.4)
				l.look(RED, 0.12 + 0.2 * k, 0.35)
			end
		end, function()
			if l then
				l.off()
			end
			Shapes.give(e.p)
			if not Fx.stopping then
				burst(aim, 5, { size = 0.7, speed = 24, up = 18, dir = flat(to - start), secs = 1.2 })
				dust(aim, 2.6, 5)
				shake(aim, 0.35, 50)
			end
		end)
	end

	-- ══ SYSTEM FAILURE ══ its armour goes, from its feet to its head
	function CUE.sysFailure(d)
		local at = v3(d.at)
		for i = 1, 6 do
			later(i * 0.11, function()
				burst(at + UP * i * 4.6, 6, { size = 1.2, speed = 36, up = 20, from = 4, secs = 2 })
			end)
		end
		cracks(at, 70, 14, { inner = 6, secs = 2.2 })
		sound("boss.avalanche", at, 1, 0.8)
		sound("cine.whiteout", nil, 0.7, 0.8)
		glow(at + UP * 20, PALE, 3, 60, 0.8)
		shake(at, 1.3, 240)
	end
	-- (light gets out of its chest before the rays do)
	function CUE.sysLeak(d)
		if d.body then
			for i = 1, 5 do
				local p = spot(d.body, "Heart", 0.66)
				local a = i / 5 * 2 * pi + Fx.clock
				flash(p, p + V(cos(a) * 9, sin(a * 1.7) * 7, sin(a) * 9), PALE, 0.3, d.secs, 0.05)
			end
		end
	end
	-- it falls to pieces, they hang there, and go together somewhere else
	function CUE.sysScatter(d)
		local at = v3(d.at)
		local list = some(34, nil, function()
			local a = rnd(0, 6.3)
			return { from = at + UP * rnd(3, 30) + out(a) * 3, to = at + UP * rnd(4, 40) + out(a) * rnd(14, 46), s = rnd(0.5, 1.5), r = turn(), w = rnd(-1, 1) }
		end)
		local c: any = {}
		local look = { color = BONE, light = VIOLET }
		c.j = run(d.secs + 1.3, function(_, _, t)
			local k = 1 - (1 - clamp(t / 0.55, 0, 1)) ^ 3
			for _, e in list do
				local p = e.from:Lerp(e.to, k) + UP * sin(t * 1.3 + e.w * 5) * 0.8
				if c.goal then
					local u = clamp((t - c.goalAt) / c.goalSecs, 0, 1)
					local v = soft(clamp(u * 1.25 - abs(e.w) * 0.25, 0, 1))
					p = p:Lerp(c.goal + UP * (4 + abs(e.w) * 24) + out(u * 6 + e.w * 3) * 9 * (1 - v), v)
				end
				Shapes.put(e.p, CF(p) * ANG(t * e.w, t * 0.8 * e.w, 0) * e.r, e.s, look)
			end
		end, function()
			Fx.kept.scatter, Fx.pieces = nil, nil
			give(list)
		end)
		Fx.pieces = c
		keep("scatter", function()
			finish(c.j)
		end)
		sound("frost.shatter", at, 1, 0.45)
		sound("golem.crumble", at, 1, 0.8)
	end
	function CUE.sysGather(d)
		local c = Fx.pieces
		if c then
			c.goal, c.goalAt, c.goalSecs = v3(d.at), c.j.t, d.secs
			c.j.d = c.j.t + d.secs
		end
		sound("void.reverse", v3(d.at), 1, 0.9)
	end
	-- "CANNOT... CORRECT": it tries, and the outline of a slab goes out again
	function CUE.sysCannot(d)
		sound("arcane.morph", nil, 1, 0.5)
		for _, i in d.slabs or {} do
			local at = slabAt(i)
			local list = lines(6)
			run(1.1, function(k, _, t)
				hex(list, at + UP * 0.4, 0.2 + 0.75 * min(1, k * 1.4))
				for n, l in list do
					l.look(VIOLET, 0.4, if sin(t * 31 + n * 2) > 0.3 then 0.9 else 0.1 + k * 0.6)
				end
			end, function()
				off(list)
			end)
		end
	end

	-- ══ THE LAST SPHERE ══
	function CUE.sysSphere(d)
		local c = centre()
		local high = c + UP * 74
		local orb = Shapes.take("orb")
		local safe = slabAt(d.safe)
		local hx, rays = lines(6), lines(8)
		local around = some(46, nil, function()
			local a = rnd(0, 6.3)
			return { a = a, from = c + out(a) * rnd(30, 120), tilt = rnd(-0.7, 0.7), r = rnd(1.15, 1.7), s = rnd(0.6, 1.8), w = rnd(0.5, 1.2), due = rnd(0, 0.55) }
		end)
		local lamp: any = nil
		if Shapes.level().lights > 6 then
			local holder = Instance.new("Part")
			holder.Name, holder.Anchored, holder.CanCollide, holder.CanQuery, holder.CanTouch, holder.Transparency, holder.Size = "Sys_lamp", true, false, false, false, 1, V(1, 1, 1)
			holder.CFrame = CF(high - UP * 30)
			lamp = Instance.new("PointLight")
			lamp.Color, lamp.Range, lamp.Brightness, lamp.Shadows = VIOLET, 60, 0, false
			lamp.Parent = holder
			holder.Parent = Shapes.folder()
		end
		local beatAt = 0
		local size = 0.6
		local orbLook, look = { color = DEEP:Lerp(STONE, 0.35) }, { color = STONE }
		local j = run(d.time, function(k, _, t)
			local r = 6 + 36 * soft(k) + sin(t * (3 + 9 * k)) * (0.3 + k)
			size = r / 10
			if orb then
				Shapes.put(orb, CF(high) * ANG(t * 0.3, t * 0.45, 0), size, orbLook)
			end
			for _, e in around do
				local u = soft(clamp((k - e.due) / 0.35, 0, 1))
				local a = e.a + t * e.w * (0.5 + k)
				e.at = e.from:Lerp(high + ANG(e.tilt, 0, e.tilt * 0.6) * (out(a) * r * e.r), u)
				Shapes.put(e.p, CF(e.at) * ANG(t * e.w, a, 0), e.s, look)
			end
			for i, l in rays do
				-- (what it draws out of the plate)
				local a = i / #rays * 2 * pi + t * 0.15
				l.set(c + out(a) * 118 + UP, high + out(a) * r * 0.9)
				l.look(if i % 2 == 0 then PALE else VIOLET, 0.16 + 0.3 * k, 0.55 - 0.35 * k)
			end
			local left = d.time - t
			hex(hx, safe + UP * 0.45, 0.93)
			for _, l in hx do
				l.look(BLUE, if left < 6 then 0.8 else 0.5, if left < 6 then 0.3 * (0.5 + 0.5 * sin(t * 12)) else 0.1)
			end
			if lamp then
				lamp.Brightness = 3 * k
			end
			-- (you hear how long you have)
			if t > beatAt then
				beatAt = t + max(0.3, 1.15 - k)
				sound("heart", nil, 0.5 + 0.5 * k, 0.8 + 0.4 * k)
			end
		end)
		local function away()
			j.over = true
			off(hx)
			off(rays)
			if lamp then
				lamp.Parent:Destroy()
				lamp = nil
			end
		end
		keep("sphere", function()
			-- (broken in time: it goes out inward, and its stones fall)
			away()
			Fx.fall = nil
			local r0 = size
			run(0.45, function(k)
				if orb then
					Shapes.put(orb, CF(high) * ANG(k * 6, 0, 0), max(0.02, r0 * (1 - k * k)), orbLook)
				end
				for _, e in around do
					if e.at then
						Shapes.put(e.p, CF(e.at:Lerp(high, k * k * 0.9)), e.s * (1 - k) + 0.02, look)
					end
				end
			end, function()
				if orb then
					Shapes.give(orb)
				end
				give(around)
				if not Fx.stopping then
					burst(high, 16, { size = 1.2, speed = 40, up = 10, color = BONE, secs = 2, g = 60 })
					ringOut(high - UP * 2, 4, 60, 0.6, PALE, 0.5)
					sound("frost.shatter", nil, 1, 0.4)
				end
			end)
		end)
		Fx.fall = function()
			-- it lets go: down onto the plate
			Fx.kept.sphere = nil
			away()
			run(0.16, function(k)
				if orb then
					Shapes.put(orb, CF(high - UP * 70 * k * k), 4.2, orbLook)
				end
			end, function()
				if orb then
					Shapes.give(orb)
				end
				give(around)
				if Fx.stopping then
					return
				end
				for k = 1, 4 do
					erupt(round(c, k * 31, 5 + k * 3, 0, 1.3), { stand = 0.6, color = BONE })
				end
				cracks(c, 130, 14, { inner = 6, secs = 1.6 })
				ringOut(c, 8, 150, 0.6, PALE, 0.95)
				ringOut(c, 4, 130, 0.8, VIOLET, 0.8)
				burst(c, 20, { size = 1.6, speed = 60, up = 44, from = 30, secs = 2.2, color = BONE })
			end)
			-- (a white moment: short, and nearly nothing for who wants it calm)
			local F = Fx.cfx()
			local calm = F and F.quality and F.quality().reduced
			local cc = Instance.new("ColorCorrectionEffect")
			cc.Name = "SysFlash"
			cc.Parent = Lighting
			local top = if calm then 0.08 else 0.4
			run(0.9, function(k, _, t)
				cc.Brightness = if t < 0.12 then top * t / 0.12 else top * (1 - k) ^ 2
			end, function()
				cc:Destroy()
			end)
			shake(c, 1.6, 300)
		end
		sound("ab.charge.big", nil, 1, 0.5)
		sound("cine.roar", nil, 0.7, 0.7)
	end
	function CUE.sysSphereEnd(_d)
		if Fx.fall then
			local f = Fx.fall
			Fx.fall = nil
			f()
		end
		sound("ab.boom.big", nil, 1, 0.7)
		sound("cine.impact", nil, 1, 0.7)
	end
	-- ══ THE LAST BLOW ══ (before the ending film, `secs` long): your blow goes through its core, everything stands still, and
	-- a white break runs from the core over its whole body and out into the plate
	function CUE.sysLast(d)
		local core = spot(d.body, "Heart", 0.66)
		local from = if d.from then v3(d.from) else core + V(0, -12, 26)
		local secs = d.secs or 1.2
		local WHITE = Color3.new(1, 1, 1)
		local way = core - from
		way = if way.Magnitude > 1 then way.Unit else V(0, 0.3, -1).Unit
		-- through it, and out behind
		flash(from + way * 2, core, WHITE, 0.9, 0.5, 0.3)
		flash(core, core + way * 46, WHITE, 1.3, 0.75, 0.1)
		for k = 1, 3 do
			local o = V(rnd(-1, 1), rnd(-1, 1), rnd(-1, 1)) * 1.6
			flash(core + o, core + o + way * rnd(18, 34), PALE, 0.35, 0.6, 0.05)
		end
		burst(core + way * 3, 16, { size = 0.9, speed = 46, up = 10, color = BONE, secs = 2, g = 40 })
		-- where its body is: a line of breaks to each part of it, over the side you see
		local eye = from
		pcall(function()
			eye = Workspace.CurrentCamera.CFrame.Position
		end)
		local ends: { Vector3 } = {}
		pcall(function()
			for _, p in d.body:GetDescendants() do
				if p:IsA("BasePart") and p.Size.Magnitude > 2.5 then
					local at = p.CFrame.Position
					local off = at - core
					if off.Magnitude > 3 and off.Magnitude < 34 then
						table.insert(ends, at)
					end
				end
			end
		end)
		if #ends < 6 then
			for k = 1, 8 do
				table.insert(ends, core + V(math.cos(k * 0.8) * 7, math.sin(k * 0.8) * 11, 1))
			end
		end
		table.sort(ends, function(a, b)
			return (a - core).Magnitude < (b - core).Magnitude
		end)
		local many = math.min(#ends, if Shapes.level().bits < 0.5 then 9 else 18)
		local webs = {}
		for n = 1, many do
			local goal = ends[math.ceil(n / many * #ends)]
			local parts = {}
			local p = core
			for k = 1, 4 do
				local q = core:Lerp(goal, k / 4) + V(rnd(-1, 1), rnd(-1, 1), rnd(-1, 1)) * (if k < 4 then 1.5 else 0.4)
				-- (before it, not in it)
				q += (eye - q).Unit * 3.2
				local l = Shapes.line()
				if not l then
					break
				end
				table.insert(parts, { l = l, a = p, b = q, k = k })
				p = q
			end
			table.insert(webs, { parts = parts, t0 = n / many * secs * 0.25 })
		end
		run(secs + 0.5, function(_, _, t)
			for _, w in webs do
				for _, e in w.parts do
					local u = clamp((t - 0.12 - w.t0) / 0.07 - (e.k - 1), 0, 1)
					e.l.set(e.a, e.a:Lerp(e.b, u))
					local grow = 0.14 + 0.5 * clamp(t / secs, 0, 1) ^ 2
					e.l.look(WHITE, grow * (1.25 - e.k * 0.2), if u <= 0 then 1 else 0, grow * (1.05 - e.k * 0.2))
				end
			end
		end, function()
			for _, w in webs do
				for _, e in w.parts do
					e.l.off()
				end
			end
		end)
		-- the plate cracks away from it, all the way
		local foot = V(core.X, centre().Y, core.Z)
		later(0.18, function()
			cracks(foot, 120, 16, { inner = 4, secs = secs + 0.4, color = WHITE, w = 0.55 })
			ringOut(foot, 6, 120, 0.7, WHITE, 0.8)
		end)
		Fx.glow(core, WHITE, 5, 60, secs)
		shake(core, 1.5, 260)
		sound("ab.boom.big", nil, 1, 0.8)
		later(0.14, function()
			sound("frost.shatter", nil, 1, 0.45)
		end)
		later(0.5, function()
			sound("golem.crack", nil, 1, 0.5)
		end)
		-- a breath without colour, then white over all of it: the film comes out of that
		local F = Fx.cfx()
		local calm = F and F.quality and F.quality().reduced
		local cc = Instance.new("ColorCorrectionEffect")
		cc.Name = "SysFlash"
		cc.Parent = Lighting
		local top = if calm then 0.1 else 0.46
		run(secs + 0.5, function(_, _, t)
			-- (and it goes again by itself, should no film come)
			local on = clamp(t / 0.1, 0, 1) * clamp((secs + 0.5 - t) / 0.45, 0, 1)
			cc.Saturation = -0.85 * on
			cc.Contrast = 0.12 * on
			cc.Brightness = top * on * clamp((t - secs * 0.6) / (secs * 0.4), 0, 1) ^ 2
		end, function()
			cc:Destroy()
		end)
	end
	function CUE.sysClear(_d)
		Fx.clear()
	end
end
