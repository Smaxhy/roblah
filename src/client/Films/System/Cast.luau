--!native
--!optimize 2
--[[
	WHO IS IN IT (film "system"): the watchers of the cathedral, THE SYSTEM, its four guardians. Their bodies are the
	game's own (client/Films/Actor: Hunter/SystemPack moved by client/Beneath/Anim), so who stands there in the film is who
	you fight a minute later.
		Cast.new(X) -> c     c.at(t), c.place(t) -> where THE SYSTEM's feet are and how tall it is, c.sys (Actor)
		Cast.DUEL            the first blows: where the Hunter and the two guardians meet (read by System/init too)
]]
local F = require(script.Parent.Parent:WaitForChild("FilmMath"))
local Actor = require(script.Parent.Parent:WaitForChild("Actor"))
local Hall = require(script.Parent:WaitForChild("Hall"))
local V, CF, C3, rgb = Vector3.new, CFrame.new, Color3.new, Color3.fromRGB
local A = CFrame.Angles
local sin, cos, pi, max, min, abs, clamp, floor, rad, exp = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.clamp, math.floor, math.rad, math.exp
local E, h, hs = F.ease, F.h, F.hs

local Cast = {}
Cast.DUEL = { there = V(0, 0, -20) } -- (where it stands when it is suddenly there)
local function yawTo(a: Vector3, b: Vector3): number
	local d = b - a
	return math.atan2(-d.X, -d.Z)
end

function Cast.new(X: any): any
	local kit, pile, low = X.kit, X.pile, X.low
	local Lay = X.Lay
	local O = X.HALL
	local Q: any = { actors = {} }

	-- ═════ THE WATCHERS ═════ each its own body, weapon and bearing. They don't breathe: they are stone
	local WHO = { vigil = "sys_vigil", sentinel = "sys_sentinel", judicator = "sys_judicator", hollow = "sys_hollow", architect = "sys_architect" }
	local posts, count = {}, {}
	for i, q in Hall.POSTS do
		if i <= (if low then 8 elseif kit.tier == "high" then 14 else 12) then
			local k = WHO[q[3]]
			count[k] = (count[k] or 0) + 1
			posts[#posts + 1] = { i = #posts + 1, x = q[1], z = q[2], id = k, n = count[k], way = q[4], eyes = q[5], tall = q[6] }
		end
	end
	local rigs = {}
	for id, n in count do
		rigs[id] = kit:rig(id, { tall = 92, n = n })
	end
	local plinth = pile({ mesh = "plinth", n = #posts, mat = "Basalt", color = rgb(214, 210, 236), fixed = true })
	for _, q in posts do
		local a = Actor.on(rigs[q.id], q.id, q.n)
		q.a = a
		if q.way == "bar" then
			local tip = a.r.design.points.Tip
			q.out = (tip.at - a.r.design.joints[tip.joint].at).Unit
		end
		Q.actors[q.way .. q.i] = a
		local e, K = q.eyes, X.KNEEL + 0.05 * h(q.i, 6)
		local kneel = a.pose("kneel", nil, { look = 0 })
		local stand = a.pose(({ vigil = "statue", sentinel = "idle", judicator = "idle", hollow = "still", architect = "idle" })[Hall.POSTS[q.i][3]] or "idle", nil, { look = 0 })
		local seen = { look = if q.i % 5 == 0 then 0.15 else 1 } -- (several of them turn their heads, not all)
		local keys: { any }
		local function with(base: any, more: any): any
			local out = table.clone(base)
			for k, v in more do
				out[k] = v
			end
			return out
		end
		if q.way == "bar" then
			-- the one whose halberd comes down across the way out
			local up = with(stand, { look = 0.9, R = { 0.5, -0.1, 0.62 }, GR = { 104, 0, 0 }, Chest = { 4, -8, 0 }, Torso = { 2, -6, 0 } })
			local down = with(stand, { look = 0.9, Body = { -6, -6, 0, 0, -2.2, 1.0 }, Torso = { -12, -14, 0 }, Chest = { -8, -10, 0 }, R = { 0.5, -0.62, 0.72 }, GR = { -12, 42, 0 }, L = { 0.1, -0.5, 0.7 }, FootR = { 0.9, 0, 3.4, 0, -16 }, FootL = { 0.6, 0, -2.2, 0, -10 } })
			keys = { { 0, stand }, { e, stand }, { 6.15, with(stand, seen) }, { 6.5, up }, { 6.62, up }, { 6.86, with(down, { GR = { -15, 46, 0 } }) }, { 6.93, with(down, { GR = { -11, 41, 0 } }) }, { 7.05, down }, { K, down }, { K + 0.62, with(kneel, { GR = { -10, 50, 0 } }) } }
		elseif q.way == "drive" then
			-- the one that drives its blade into the floor
			local held = a.pose("thrust_ground", 2, { look = 0, Body = { -2, 0, 0, 0, -0.6, 0 }, Torso = { -4, 0, 0 }, Chest = { -2, 0, 0 }, Head = { -8, 0, 0 }, R = { -0.4, -0.12, 0.66, 20 }, GR = { -86, 0, 0 }, deep = { 0.5 } })
			local up = a.pose("thrust_ground", 1, { look = 0.6, Body = { 6, 0, 0, 0, 1.4, 0 }, R = { -0.40, 0.62, 0.56, 30 } })
			local down = a.pose("thrust_ground", 2, { look = 0.5, deep = { 7 }, GR = { -30, 0, 0 } })
			keys = { { 0, held }, { e, held }, { e + 0.7, with(held, { look = { 0.9 } }) }, { 6.62, with(held, { look = { 0.8 } }) }, { 6.97, up }, { 7.02, up }, { X.DRIVE, down }, { 7.35, with(down, { Body = { -11, 0, 0, 0, -5.6, 0.6 } }) }, { K, down }, { K + 0.6, with(down, { Body = { -6, 4, 0, 0, -7.2, 0 }, Head = { -30, 0, 0 }, look = { 0 }, FootR = kneel.FootR, FootL = kneel.FootL }) } }
		else
			local alive = with(stand, { look = { seen.look } })
			if q.way == "kneel" then
				stand, alive = kneel, with(kneel, { look = { 0.9 }, Head = { 6, 0, 0 } })
			elseif q.way == "guard" then
				stand = a.pose("guard", nil, { look = 0 })
				alive = with(stand, { look = { 1 } })
			elseif q.way == "hands" then
				stand = a.pose("cage", nil, { look = 0 })
				alive = with(stand, { look = { 1 } })
			elseif q.way == "lean" then
				stand = a.pose("lean", nil, { look = 0 })
				alive = with(stand, { look = { 1 } })
			end
			keys = { { 0, stand }, { e + 0.1, stand }, { e + 1.0 + 0.3 * h(q.i, 3), alive }, { K, alive }, { K + 0.62, kneel } }
		end
		a:line(keys, { still = true })
	end
	local shaft = pile({ shape = "cyl", n = 4, mat = "Basalt", color = rgb(74, 76, 96), fixed = true })
	local crumbs = pile({ mesh = "chip3", n = 72, mat = "Basalt", color = rgb(226, 222, 240), cast = false, fixed = true })
	local function statue(q: any, t: number)
		if q.way == "bar" and ((t > 7.0 and t < 11.72) or t > 12.9) then
			q.a:off() -- (the camera stands behind its blade now)
			return
		end
		local side = if q.x > 0 then 1 else -1
		-- (they stand with their backs to the pillars and look across the nave, a little toward the way in)
		local yaw = side * (pi / 2) + side * (if q.way == "bar" then 0.3 elseif q.i <= 2 then -0.3 else -0.55)
		local base = O * CF(q.x, 13, q.z) * A(0, yaw, 0)
		local u = t - X.BREAK - 0.1 - 0.05 * q.i
		if u > 0 then
			base = CF(0, 16 * u * u + 5 * u, 0) * base * A(0.1 * u * hs(q.i, 1), 0.06 * u, 0.12 * u * hs(q.i, 2))
		end
		plinth.add(O * CF(q.x, if u > 0 then -6 * u * u else 0, q.z), V(44, 23.8, 44))
		local lit = E.io(F.span(q.eyes, q.eyes + 0.3, t)) * (1 - E.io(F.span(7.96, 8.02, t)))
		local again = E.io(F.span(10.0, 10.8, t)) * 0.85
		local r = q.a.r
		r:lit((lit * (0.8 + 0.5 * F.hit(t - q.eyes - 0.1, 0.3)) + again) * (0.9 + 0.1 * sin(t * 3 + q.i)), q.n)
		-- (the one at the door lets the shaft run through its hand: it reaches right across)
		local more = if q.way == "bar" then { Weapon = CF(q.out * 40 * E.io(F.span(6.5, 6.86, t)) * (1 - E.io(F.span(X.KNEEL, X.KNEEL + 0.5, t)))) } else nil
		q.a:at(t, base, { look = O * (X.P - V(0, X.HIGH, 0) + V(0, 2, 0)), more = more })
		if more then
			-- (a shaft as long as the way is wide: what has run through the hand so far)
			local tip, hand = q.a:point("Tip"), (r:at("HandR", q.n) * V(0, 0, 0))
			local out = (tip - hand).Magnitude
			local long = 40 * E.io(F.span(6.5, 6.86, t)) * (1 - E.io(F.span(X.KNEEL, X.KNEEL + 0.5, t)))
			if long > 1 then
				local a, b = hand - (tip - hand) / out * 6, hand:Lerp(tip, 0.74)
				shaft.add(F.along((a + b) / 2, b - a, V(0, 0, 1)) * A(0, 0, pi / 2), V((b - a).Magnitude, 3.4, 3.4))
				for i = 1, 3 do
					shaft.add(F.along(hand:Lerp(tip, 0.06 + 0.2 * i), b - a, V(0, 0, 1)) * A(0, 0, pi / 2), V(1.6, 4.6, 4.6), rgb(120, 122, 146))
				end
			end
		end
		-- dust and crumbs off its shoulders when it moves for the first time in an age
		for c = 1, 7 do
			local id = q.i * 9 + c
			local s = t - (q.eyes + 0.1 + 1.0 * h(id, 1))
			if s > 0 and s < 2.2 then
				local from = base * V(0.3 * q.tall * hs(id, 2), 0.8 * q.tall, 0.1 * q.tall * hs(id, 3))
				local y = from.Y - 40 * s * s
				if y > O.Y + 0.5 then
					crumbs.add(CF(from.X, y, from.Z) * A(s * 5 * hs(id, 4), id, s * 4), 0.9 + 2.6 * h(id, 5) ^ 2)
				end
			end
		end
	end
	local sift = {}
	for i = 1, 6 do
		sift[i] = kit:emitter({ tex = "smoke", color = rgb(190, 196, 212), size = { { 0, 1.5 }, { 0.5, 5 }, { 1, 9 } }, clear = { { 0, 0.66 }, { 0.5, 0.84 }, { 1, 1 } }, life = { 1.2, 2.2 }, speed = { 2, 6 }, spread = { 10, 10 }, accel = V(0, -20, 0), drag = 0.9, spin = { -40, 40 }, emission = 0.1, box = V(12, 2, 34) })
	end

	-- ═════ THE SYSTEM ═════
	local sys = Actor.new(kit, "the_system", { tall = 214 })
	Q.sys = sys
	Q.actors.sys = sys
	local pose = sys.pose
	do
		local rest = pose("idle", nil, { look = 0.7 })
		local heavy = pose("idle", nil, { look = 0.8, Head = { -12, 0, 0 } })
		local take = pose("catch", 1, { Chest = { 2, 10, 0 }, Head = { -4, -6, 0 }, R = { 0.0, -0.62, 0.62 }, HR = { 26, 8, 24 }, FR = { 0.5, 0.5, 0.95, 0.5 }, aimR = 0, look = 0.9 })
		local wide = pose("arms_wide", 2, { Head = { -2, 0, 0 }, look = 0.3 })
		sys:line({
			{ 8, rest }, { 10.85, rest },
			{ 11.25, pose("raise_hand", 1) }, { 12.0, pose("raise_hand", 2) }, { 13.1, pose("raise_hand", 2) }, { 13.36, pose("close_fist", 2) }, { 13.52, pose("close_fist", 3) }, { 14.3, pose("close_fist", 4) },
			{ 15.9, pose("watch") }, { 21.99, pose("watch") },
			-- it is there; it waits; the hand comes up no faster than it must
			{ 22.0, heavy }, { 22.46, heavy }, { 22.72, take }, { 23.5, take }, { 23.6, pose("catch", 1, { Chest = { 2, 12, 0 }, Head = { -4, -6, 0 }, R = { 0.06, -0.58, 0.58 }, HR = { 44, 10, 30 }, FR = { 0.62, 0.62, 0.9, 0.5 }, look = 0.9 }) },
			{ 23.68, pose("flick", 3, { Chest = { -1, 18, 0 }, R = { 0.12, -0.34, 0.86 }, HR = { -24, 60, 0 }, aimR = 0, look = 0.6 }) }, { 24.1, pose("flick", 4, { R = { 0.14, -0.38, 0.84 }, aimR = 0, look = 0.6 }) }, { 24.7, rest },
			-- the administrator
			{ 25.0, rest }, { 25.3, pose("arms_wide", 1) }, { 25.72, pose("hold_open", 2, { look = 0.3 }) }, { 25.84, pose("hold_open", 2, { look = 0.3, Body = { 5, 0, 0, 0, 1.4, -0.3 } }) }, { 25.93, pose("arms_wide", 2, { Body = { -4, 0, 0, 0, -1.6, 0.2 }, Chest = { -4, 0, 0 }, Head = { -14, 0, 0 }, B = { 0.86, -0.42, 0.24, 10 } }) },
			{ 26.5, wide }, { 27.5, wide }, { 28.3, pose("idle", nil, { look = 0.8, Body = { -2, 0, 0, 0, -0.9, 0 }, B = { 0.42, -0.84, 0.16, 10 }, F = { 0.7, 0.72, 0.74, 0.5 }, Feet = { 1.2, 0, 0, 0, -14 }, Head = { -10, 0, 0 } }) },
			{ 30, pose("idle", nil, { look = 0.8, Head = { -9, 0, 0 } }) },
		})
	end
	local face = kit:beam({ emission = 1, fade = 0.3 })
	local face2 = kit:beam({ emission = 1, fade = 0.3 })
	local burn, burns = X.glow(64, rgb(190, 208, 255), 0.75), X.glow(64, rgb(190, 208, 255), 0.75)
	local eyes = pile({ mesh = "eye", n = 2, mat = "Neon", color = rgb(246, 250, 255), cast = false, fixed = true })
	local SIT, STAND_ = V(Lay.SEAT[1], Lay.SEAT[2], Lay.SEAT[3]), V(Lay.STAND[1], 0, Lay.STAND[2])
	local down = F.at({ { 15.9, 250 }, { 16.3, 236 }, { 18.5, 30 }, { 19.0, 26 } })
	function Q.place(t: number): (CFrame, number)
		if t < X.LAND - 0.1 then
			return O * CF(0, 2, -216) * A(0, pi, 0), 214
		elseif t < X.THERE then
			-- (near enough to be a presence over all of it; the seat of the fight is farther off)
			return CF(0, down(t), -112) * A(0, pi, 0), 84
		elseif t < 24.35 then
			return CF(Cast.DUEL.there) * A(0, pi, 0), Lay.TALL.system
		end
		-- (it has come down for the fight; while its arms are out it hangs a little over the floor)
		return CF(STAND_ + V(0, 3.2 * F.bump(25.2, 25.7, 25.86, 25.94, t), 0)) * A(0, pi, 0), Lay.TALL.system
	end
	local function veins(t: number): number
		local k = E.io(F.span(9.7, 10.9, t))
		return clamp(k * (0.66 + 0.14 * sin(t * 2.3)) + 0.5 * F.hit(t - 13.5, 0.3) + 0.4 * F.hit(t - X.THERE, 0.25) + 0.6 * F.hit(t - X.SLAM, 0.5) + 0.3 * E.io(F.span(25, 26, t)), 0, 1) * (1 - 0.5 * F.bump(27.3, 27.38, 28.06, 28.12, t))
	end
	local turns = {}
	local function system(t: number)
		if t < X.EYES - 0.1 then
			sys:off()
			face:off()
			face2:off()
			return
		end
		local at, tall = Q.place(t)
		local r = sys.r
		r:size(tall)
		r:form(if t >= X.ARMOR then "combat" elseif t > X.ARMOR - 0.7 then "calm combat" else "calm")
		for i = 1, 4 do
			turns[i] = X.ringTurn(i, t)
		end
		r:lit(veins(t))
		-- (in the dark before it wakes there is nothing but its eyes)
		r:tint(rgb(2, 2, 4), 0)
		sys:at(t, at, { rings = turns, wide = E.io(F.span(25.15, 26.3, t)), rise = E.io(F.span(X.ARMOR - 0.7, X.ARMOR + 0.9, t)), look = X.P + V(0, 2, 0) })
		Q.pinch = sys:point("Pinch")
		-- two eyes, wide open before anything else of it can be seen
		local wake = E.out(F.span(X.EYES, X.EYES + 0.16, t))
		if t < 15.95 then
			local c = sys:point("Eyes")
			local head = r:at("Head").Rotation
			local glare = F.hit(t - X.EYES, 0.5) + 0.35 * wake * (1 - 0.6 * F.span(9.8, 11, t))
			local right = head.RightVector
			-- (far too large for the head they belong to, until the rest of it can be seen)
			local big = 1 - E.io(F.span(9.9, 10.9, t))
			local w = tall * (0.05 + 0.13 * big) * wake
			for _, s in { -1, 1 } do
				eyes.add((CF(c) * head) * CF(s * (0.03 + 0.1 * big) * tall, 0, -0.012 * tall) * A(0, pi, 0), V(-s * w, w * (0.35 + 0.65 * wake) * 1.3, w), nil, F.span(10.5, 11, t))
			end
			burn((CF(c) * head * CF(0.11 * tall, 0, 0)).Position, min(1, 2.4 * glare) * big, 0.1 * tall)
			burns((CF(c) * head * CF(-0.11 * tall, 0, 0)).Position, min(1, 2.4 * glare) * big, 0.1 * tall)
			if glare > 0.02 then
				face:set(c - right * 0.5 * tall, c + right * 0.5 * tall, V(0, 0, 0), V(0, 0, 0), 0.03 * tall, 0.03 * tall, rgb(214, 228, 255), 1 - 0.2 * min(1, glare))
				face2:set(c - right * 0.3 * tall, c + right * 0.3 * tall, V(0, 0, 0), V(0, 0, 0), 0.34 * tall, 0.34 * tall, rgb(214, 228, 255), 1 - 0.07 * min(1, glare))
			else
				face:off()
				face2:off()
			end
		else
			burn(nil, 0)
			burns(nil, 0)
			face:off()
			face2:off()
		end
	end

	-- ═════ THE GUARDIANS ═════
	local G = {}
	local function guardian(name: string, lands: number, at: Vector3, faces: Vector3): any
		local a = Actor.new(kit, "sys_" .. name, { tall = Lay.TALL[name] })
		local post = Lay.POSTS[name]
		local g = { name = name, a = a, post = at, home = V(post[1], 0, post[2]), yaw = yawTo(at, faces), tall = Lay.TALL[name], lands = lands, i = #G + 1 }
		table.insert(G, g)
		Q.actors[name] = a
		return g
	end
	local P0 = V(0, 0, 6)
	local sen = guardian("sentinel", 17.5, V(-21, 0, -18), P0)
	local jud = guardian("judicator", 17.85, V(25, 0, -26), P0)
	local arc = guardian("architect", 18.15, V(56, 0, -58), P0)
	local hol = guardian("hollow", 18.4, V(-52, 0, -52), P0)
	Q.G = G
	local back = 26.4 -- (from then on they are where they guard)
	-- how each of them comes down: folded, a knee and a fist into the floor, and up again
	local function landing(a: any, t0: number, stand: any): { any }
		return { { t0 - 0.7, a.pose("land", 1, { Body = { 10, 0, 0, 0, 0, 0 } }) }, { t0 - 0.1, a.pose("land", 2, { Body = { 4, 0, 0, 0, 0, 0 } }) }, { t0, a.pose("land", 3) }, { t0 + 0.34, a.pose("land", 4) }, { t0 + 0.72, a.pose("land", 5) }, { t0 + 1.1, stand } }
	end
	local function rebuild(a: any, list: { any }, stand: any): { any }
		-- (broken down to a heap of stone when weight comes back; then every piece goes to where it was, from the ground up)
		local heap = a.pose("fall", 2, { crumble = 1, look = 0 })
		local knee = a.pose("fall", 2, { crumble = 0, look = 0 })
		for _, q in { { 24.8, heap }, { 26.3, heap }, { 26.72, a.pose("fall", 2, { crumble = 0.8, look = 0 }) }, { 27.16, knee }, { 27.42, a.pose("rise", 3) }, { 28.0, stand }, { 30, stand } } do
			table.insert(list, q)
		end
		return list
	end
	for _, g in { jud, arc } do
		local a = g.a
		local stand = a.pose("idle", nil, { look = 1 })
		local list = landing(a, g.lands, stand)
		table.insert(list, { 24.0, stand })
		a:line(rebuild(a, list, stand))
	end
	-- the first one. It comes like a door that falls: runs, draws back, cuts flat through where he stands
	do
		local a = sen.a
		local stand = a.pose("idle", nil, { look = 1 })
		local list = landing(a, sen.lands, stand)
		local go = a.pose("charge", 1)
		table.insert(list, { 18.9, stand })
		table.insert(list, { 19.08, go })
		local run = a.pose("charge", 2)
		local function step(t: number, lead: string)
			local q = table.clone(run)
			local front, rear = { 0.5, 0, 7.5, 12, -6 }, { 0.5, 2.2, -7.5, -44, -6 }
			q.FootR, q.FootL = if lead == "R" then front else rear, if lead == "R" then rear else front
			q.Body = { -24, 26, 0, 0, -3.4, 1.6 }
			table.insert(list, { t, q })
			local air = table.clone(run)
			air.FootR, air.FootL = if lead == "R" then { 0.5, 0, -1, 0, -6 } else { 0.5, 4, 2, -10, -6 }, if lead == "R" then { 0.5, 4, 2, -10, -6 } else { 0.5, 0, -1, 0, -6 }
			air.Body = { -24, 26, 0, 0, -1.8, 1.6 }
			table.insert(list, { t + 0.075, air })
		end
		step(19.17, "L")
		step(19.32, "R")
		step(19.47, "L")
		for _, q in {
			{ 19.63, a.pose("sweep", 1) }, { 19.70, a.pose("sweep", 1, { Body = { -4, -50, 0, 0, -3.2, -0.6 } }) }, { 19.84, a.pose("sweep", 2, { R = { -0.02, -0.52, 0.80 }, GR = { -1, 4, -84 } }) }, { 19.95, a.pose("sweep", 3) }, { 20.3, a.pose("sweep", 4) }, { 20.53, a.pose("sweep", 4, { Body = { -6, 40, 0, 0, -3.6, 0.4 } }) },
			-- the counter: its whole side is thrown round, its feet leave the floor, it comes down on a knee and slides
			{ 20.60, a.pose("stagger", 1, { Body = { 16, 20, -14, 0, 0.6, -1.6 }, two = 0, R = { 0.8, 0.1, 0.2 }, GR = { 40, -60, -30 }, L = { 0.7, 0.3, 0.3 } }) }, { 20.85, a.pose("stagger", 2, { Body = { 20, 10, -18, 0, 1.4, -2.6 }, two = 0, R = { 0.86, 0.0, -0.2 }, GR = { 30, -90, -30 }, L = { 0.8, -0.1, 0.3 } }) }, { 21.15, a.pose("stagger", 3, { two = 0, PR = { 3.4, 1.6, 5.0, 1 }, GR = { -20, -50, -40 } }) }, { 21.5, a.pose("stagger", 3, { two = 0, PR = { 3.4, 1.6, 5.0, 1 }, GR = { -24, -50, -40 } }) },
		} do
			table.insert(list, q)
		end
		a:line(rebuild(a, list, stand))
		sen.at = F.at({ { 17.5, sen.post }, { 19.08, sen.post }, { 19.14, sen.post + V(0.4, 0, 0.5), V(10, 0, 14) }, { 19.6, V(-11.4, 0, -0.6), V(24, 0, 22) }, { 19.84, V(-8.8, 0, 1.0), V(4, 0, 2) }, { 20.1, V(-8.4, 0, 1.2) }, { 20.55, V(-8.4, 0, 1.2) }, { 20.58, V(-7.8, 0, 0.8), V(42, 2, -14) }, { 20.85, V(4.6, 1.5, -4.4), V(38, 0, -15) }, { 21.1, V(14, 0, -7.8), V(24, 0, -8) }, { 21.5, V(19.6, 0, -9.6), V(0, 0, 0) }, { 30, V(19.6, 0, -9.6) } })
		sen.turn = F.at({ { 17.5, sen.yaw }, { 19.0, sen.yaw }, { 19.25, -pi / 2 - 0.75 }, { 19.7, -pi / 2 - 0.5 }, { 20.1, -pi / 2 - 0.42 }, { 20.5, -pi / 2 - 0.3 }, { 20.8, -pi / 2 + 0.4 }, { 21.2, -pi / 2 + 0.8 }, { 30, -pi / 2 + 0.8 } })
	end
	-- the second: into its own shadow, and out of the dark over his head
	do
		local a = hol.a
		local stand = a.pose("idle", nil, { look = 1 })
		local list = landing(a, hol.lands, stand)
		local over = a.pose("cross_cut", 1, { Body = { 14, 0, 0, 0, 1.0, -1.0 }, hang = 1, FootR = { 0.8, 1.2, -4.4, -50, 0 }, FootL = { 0.8, 3.6, 1.4, -16, 0 }, R = { 0.3, 0.86, -0.1, 10 }, L = { 0.36, 0.8, -0.1, 10 }, G = { 118, 0, 0 } })
		local hit = a.pose("cross_cut", 2, { Body = { -34, 0, 0, 0, -5.4, 2.6 }, Torso = { -24, 0, 0 }, R = { 0.05, -0.56, 0.8 }, L = { 0.2, -0.5, 0.78 }, G = { -30, 6, -10 }, deep = 2.4, hang = 0, FootR = { 1.2, 0, -4.4, -24, -10 }, FootL = { 1.2, 0, 4.6, 0, -6 } })
		for _, q in {
			{ 19.5, stand }, { 19.66, a.pose("sink", 1) }, { 20.0, a.pose("sink", 2) }, { 20.69, a.pose("sink", 2) }, { 20.70, a.pose("dash_cut", 2, { hang = 0.6 }) }, { 20.76, a.pose("dash_cut", 2) }, { 20.92, over }, { 21.06, over }, { 21.16, a.pose("cross_cut", 2, { hang = 0.5, GR = { 30, 10, -10 }, GL = { 20, 10, -10 }, Body = { -20, 0, 0, 0, -1, 1 } }) },
			{ 21.25, hit }, { 21.5, a.pose("cross_cut", 2, { Body = { -38, 6, 6, 0, -5.9, 2.6 }, Torso = { -24, 0, 0 }, R = { 0.05, -0.56, 0.8 }, L = { 0.2, -0.5, 0.78 }, G = { -30, 6, -10 }, deep = 2.4, FootR = { 1.2, 0, -4.4, -24, -10 }, FootL = { 1.2, 0, 4.6, 0, -6 }, Head = { 20, -24, 0 } }) },
		} do
			table.insert(list, q)
		end
		a:line(rebuild(a, list, stand))
		hol.at = F.at({ { 18.4, hol.post }, { 20.3, hol.post }, { 20.6, V(-38, 0, 9) }, { 20.74, V(-37, 0, 9), V(20, 10, -3) }, { 20.94, V(-30.4, 7.4, 8.2), V(42, 10, -5) }, { 21.25, V(-20.8, 0, 7), V(12, -52, -2) }, { 21.34, V(-20.5, 0, 6.9) }, { 30, V(-20.5, 0, 6.9) } })
		hol.turn = F.at({ { 18.4, hol.yaw }, { 20.3, hol.yaw }, { 20.6, -pi / 2 - 0.05 }, { 30, -pi / 2 - 0.05 } })
	end
	local function guard(g: any, t: number)
		local a = g.a
		if t < g.lands - 0.66 or t >= X.FLICK + 0.1 and t < 24.9 then
			a:off()
			return
		end
		local pos, yaw = g.post, g.yaw
		if t < g.lands then
			local k = F.span(g.lands - 0.66, g.lands, t)
			pos += V(0, 210 * (1 - k ^ 1.6), 0)
		elseif t >= 24.9 then
			pos, yaw = g.home, yawTo(g.home, V(Lay.START[1], 0, Lay.START[2]))
		elseif g.at then
			pos, yaw = g.at(t), g.turn(t)
		end
		local r = a.r
		r:lit(clamp(0.5 + 0.5 * F.hit(t - g.lands, 0.3) + (if g == sen then 0.5 * F.bump(19, 19.1, 20.5, 20.6, t) - 0.4 * F.bump(20.6, 20.9, 26, 27.4, t) else 0), 0.05, 1))
		a:at(t, CF(pos) * A(0, yaw, 0), { look = X.P + V(0, 1, 0) })
		g.foot = pos
	end

	function Q.at(t: number)
		if t < X.LAND then
			Q.stood = true
			for _, q in posts do
				statue(q, t)
			end
			for i, e in sift do
				local q = posts[i] or posts[1]
				e.at = O * CF(q.x - 4 * (if q.x > 0 then 1 else -1), 13 + q.tall * 0.8, q.z) * A(pi, 0, 0)
				e.rate = 12 * F.bump(q.eyes + 0.1, q.eyes + 0.2, q.eyes + 1.0, q.eyes + 1.5, t) + 9 * F.bump(X.KNEEL, X.KNEEL + 0.1, X.KNEEL + 0.4, X.KNEEL + 0.6, t)
			end
		elseif Q.stood ~= false then
			Q.stood = false
			for _, r in rigs do
				r:off()
			end
			for _, e in sift do
				e.rate = 0
			end
		end
		system(t)
		for _, g in G do
			guard(g, t)
		end
	end
	-- where its two fingers close: worked out once, before the first picture; the Hunter's blade goes there
	function Q.ready()
		X.P = V(0, 9, -9)
		system(23.2)
		Q.catch = Q.pinch
		sys:off()
	end
	return Q
end
return Cast
