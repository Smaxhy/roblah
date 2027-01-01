--!native
--!optimize 2
--[[
	WHO IS IN IT (film "system"): the watchers of the cathedral, THE SYSTEM, its guardians. Their bodies are the game's
	own (client/Films/Bodies), moved by client/Films/Puppet: where a hand or a foot belongs is a line over the time.
		Cast.new(X) -> c     c.at(t), c.hand (where THE SYSTEM's right hand is), c.sys, c.blade (the first guardian's)
]]
local F = require(script.Parent.Parent:WaitForChild("FilmMath"))
local Puppet = require(script.Parent.Parent:WaitForChild("Puppet"))
local Hall = require(script.Parent:WaitForChild("Hall"))
local V, CF, C3, rgb = Vector3.new, CFrame.new, Color3.new, Color3.fromRGB
local A = CFrame.Angles
local sin, cos, pi, max, min, abs, clamp, floor, rad, exp = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.clamp, math.floor, math.rad, math.exp
local E, h, hs = F.ease, F.h, F.hs

local Cast = {}
-- the watchers' bodies: eight of the game's own great ones, turned to stone
Cast.STATUES = { "grave_knight", "living_armor", "golem_lord", "mid_colosseum", "labyrinth_lord", "inv_marrowen", "hc_warden", "loadbearer" }
-- until THE SYSTEM's own bodies are in the packs these stand in for them
local INSTEAD = { the_system = "measure_end", sys_sentinel = "grave_knight", sys_judicator = "measure_long", sys_hollow = "inv_marrowen", sys_architect = "golem_lord" }
local TALL = 92

-- a stone weapon from its grip along a line (its flat toward `face`)
local function held(p: Vector3, dir: Vector3, face: Vector3): CFrame
	return F.along(p, dir, face)
end

function Cast.new(X: any): any
	local kit, pile = X.kit, X.pile
	local Lay = X.Lay
	local O = X.HALL
	local Q: any = { }
	local function there(id: string): (string, boolean)
		if X.Bodies.has(id) then
			return id, true
		end
		return INSTEAD[id], false
	end

	-- ═════ THE WATCHERS ═════
	local many = if X.low then 8 elseif kit.tier == "high" then 16 else 12
	local posts = {}
	local count: { [number]: number } = {}
	for i = 1, many do
		local q = Hall.POSTS[i]
		count[q[3]] = (count[q[3]] or 0) + 1
		posts[i] = { x = q[1], z = q[2], kind = q[3], n = count[q[3]], way = q[4], eyes = q[5], i = i }
	end
	local rigs, pups = {}, {}
	for k, n in count do
		rigs[k] = kit:rig(Cast.STATUES[k], { tall = TALL, n = n, stone = { rgb(20, 22, 28), rgb(140, 146, 162) }, eyes = rgb(222, 234, 255), rank = if X.low then 1 else 2 })
		pups[k] = Puppet.new(rigs[k])
	end
	local plinth = pile({ mesh = "plinth", n = many, mat = "Basalt", color = rgb(140, 136, 164), fixed = true })
	local W = {}
	for _, w in { { "blade", "sBlade" }, { "halberd", "sHalberd" }, { "maul", "sMaul" }, { "spear", "sSpear" }, { "shield", "sShield" } } do
		W[w[1]] = pile({ mesh = w[2], n = 12, mat = "Slate", color = rgb(104, 109, 124), fixed = true })
	end
	local crumbs = pile({ mesh = "chip3", n = 70, mat = "Basalt", color = rgb(190, 186, 212), cast = false })
	local P0 = V(0, 4, 8)
	local function statue(q: any, t: number)
		local side = if q.x > 0 then 1 else -1
		local foot = V(q.x, 13, q.z)
		-- (they stand with their backs to the pillars and look across the nave, a little toward the way in)
		local yaw = if side > 0 then pi / 2 else -pi / 2
		yaw += side * -0.22 * (if q.i <= 2 then 0 else 1)
		local base = O * CF(foot) * A(0, yaw, 0)
		local T = TALL
		local p = pups[q.kind]
		local u = t - X.BREAK - 0.1 - 0.05 * q.i
		if u > 0 then
			base = CF(0, 16 * u * u + 5 * u, 0) * base * A(0.1 * u * hs(q.i, 1), 0.06 * u, 0.12 * u * hs(q.i, 2))
		end
		plinth.add(O * CF(q.x, if u > 0 then -6 * u * u else 0, q.z), V(38, 23.8, 38))
		-- its head goes round to the one who came in
		local notice = E.io5(F.span(q.eyes + 0.15, q.eyes + 1.15 + 0.3 * h(q.i, 3), t)) * (if h(q.i, 4) > 0.24 then 1 else 0)
		local to = base:PointToObjectSpace(O * P0)
		local ang = clamp(math.atan2(-to.X, -to.Z), -1.15, 1.15)
		local kneel = E.io5(F.span(X.KNEEL + 0.02 * h(q.i, 6), X.KNEEL + 0.62, t))
		local own = if q.way == "kneel" then 1 else kneel
		local r = rigs[q.kind]
		local shin = (r.J.ShinR and r.J.ShinR.at.Y or 0) * r.s
		local head = A(-0.14 * notice - 0.5 * kneel - (if q.way == "kneel" then 0.3 * (1 - notice) else 0), 0, 0) * A(0, ang * notice * (1 - 0.8 * kneel), 0)
		p:stand({ at = base, drop = shin * 0.93 * own, lean = A(-0.1 * own - 0.1 * kneel, 0, 0), head = head })
		if own > 0 then
			p:foot("L", base * V(-0.1 * T, 0, -0.17 * T * own), nil)
			p:foot("R", base * V(0.1 * T, 0, 0.2 * T * own), nil)
		end
		-- what it holds, and how
		local way = q.way
		if way == "blade" or way == "kneel" or way == "maul" then
			local L = (if way == "maul" then 0.56 else 0.6) * T
			local at, dir = V(0, L - 2 - 0.1 * T * own, -0.2 * T - 0.08 * T * own), V(0, -1, -0.02 - 0.3 * own)
			if q.i == 3 then -- the one who drives it into the floor
				local up = F.at({ { 6.5, 0 }, { 6.96, 0.3 }, { 7.0, 0.31 }, { X.DRIVE, -0.13, -2.4 }, { X.DRIVE + 0.05, -0.15 }, { 9, -0.15 } })(t)
				at = V(0.04 * T, L - 2 + up * T, -0.24 * T - 0.1 * T * clamp(0.3 - up, 0, 0.4)) + V(0, -0.1 * T * kneel, 0)
				dir = V(0.06, -1, -0.1)
			end
			local cf = base * held(at, dir, V(0, 0, -1))
			if u > 0 then
				cf = CF(0, 26 * u, 0) * cf * A(0.7 * u * hs(q.i, 7), 0.5 * u, 0.9 * u * hs(q.i, 8))
			else
				p:hand("R", cf * V(0, 0.01 * L, 0), base:VectorToWorldSpace(V(1, -0.3, 0.3)))
				p:hand("L", cf * V(0, -0.1 * L, 0), base:VectorToWorldSpace(V(-1, -0.3, 0.3)))
			end
			W[if way == "maul" then "maul" else "blade"].add(cf, V(L * (if way == "maul" then 1.15 else 1.5), L, L * 1.3))
		elseif way == "halberd" or way == "spear" then
			local L = (if way == "halberd" then 1.12 else 0.92) * T
			local butt = if way == "halberd" then 0.24 else 0.4
			local at, dir = V(0.27 * T, butt * L, -0.1 * T), V(0.02, 1, 0)
			local hand = 0.16
			if q.i == 1 then -- the one who bars the way out
				local k = F.at({ { 6.2, 0 }, { 6.42, -0.06 }, { 6.84, 1.02, 2 }, { 6.92, 0.97 }, { 7.0, 1 } })(t)
				at = at:Lerp(V(0.06 * T, 0.27 * T, -0.06 * T), clamp(k, 0, 1))
				dir = (V(0.02, 1, 0) * max(0, 1 - k) ^ 0.7 * (if k < 0.97 then 1 else 0.3) + V(0.13, -0.2, -1) * max(0, k)).Unit
				hand = 0.16 - 0.1 * k
				Q.bar = k
			end
			local cf = base * held(at, dir, V(1, 0, 0))
			if u > 0 then
				cf = CF(0, 22 * u, 0) * cf * A(0.5 * u * hs(q.i, 7), 0.3 * u, 0.7 * u * hs(q.i, 8))
			else
				p:hand("R", cf * V(0, hand * L, 0))
				if q.i == 1 and (Q.bar or 0) > 0.05 then
					p:hand("L", (cf * V(0, 0.34 * L, 0)):Lerp(base * V(-0.25 * T, 0.38 * T, -0.06 * T), 1 - clamp(Q.bar, 0, 1)))
				end
			end
			W[way].add(cf, V(L, L, L))
		elseif way == "shield" then
			local L = 0.62 * T
			local cf = base * CF(-0.16 * T, 0.33 * T - 0.08 * T * own, -0.24 * T) * A(0.08, pi, 0)
			local cf2 = base * held(V(0.27 * T, 0.36 * T, -0.08 * T), V(0.06, -1, -0.16), V(0, 0, -1))
			if u > 0 then
				cf = CF(0, 20 * u, 0) * cf * A(0.6 * u, 0.4 * u, 0.2 * u)
				cf2 = CF(0, 30 * u, 0) * cf2 * A(-0.6 * u, 0.4 * u, 0.5 * u)
			else
				p:hand("L", cf * V(0, 0.06 * T, -0.05 * T))
				p:hand("R", cf2.Position)
			end
			W.shield.add(cf, V(L, L, L))
			W.blade.add(cf2, V(0.36 * T * 1.4, 0.36 * T, 0.36 * T))
		end
		-- its eyes
		local lit = E.io(F.span(q.eyes, q.eyes + 0.35, t)) * (1 - E.io(F.span(7.96, 8.02, t)))
		local again = E.io(F.span(10.3, 10.9, t)) * 0.7
		r:lit((lit * 0.75 + again) * (0.85 + 0.15 * sin(t * 3 + q.i)), q.n)
		p:draw(q.n)
		-- dust and crumbs off its shoulders when it moves for the first time in an age
		for c = 1, 4 do
			local id = q.i * 9 + c
			local s = t - (q.eyes + 0.2 + 0.7 * h(id, 1))
			if s > 0 and s < 2 then
				local from = base * V(0.26 * T * hs(id, 2), 0.78 * T, 0.08 * T * hs(id, 3))
				local y = from.Y - 40 * s * s
				if y > O.Y + 0.5 then
					crumbs.add(CF(from.X, y, from.Z) * A(s * 5 * hs(id, 4), id, s * 4), 0.7 + 1.9 * h(id, 5) ^ 2)
				end
			end
		end
	end
	local sift = {}
	for i = 1, 4 do
		sift[i] = kit:emitter({ tex = "smoke", color = rgb(150, 154, 168), size = { { 0, 1 }, { 0.5, 4 }, { 1, 7 } }, clear = { { 0, 0.76 }, { 0.5, 0.88 }, { 1, 1 } }, life = { 1.2, 2 }, speed = { 2, 5 }, spread = { 10, 10 }, accel = V(0, -16, 0), drag = 0.9, spin = { -40, 40 }, emission = 0.1, box = V(12, 2, 30) })
	end

	-- ═════ THE SYSTEM ═════
	local id, real = there("the_system")
	local sys = kit:rig(id, { tall = 190, stone = if real then nil else { rgb(16, 17, 22), rgb(96, 100, 116) }, eyes = rgb(240, 246, 255) })
	local pup = Puppet.new(sys)
	Q.sys = sys
	local eyes = pile({ mesh = "eye", n = 2, mat = "Neon", color = rgb(246, 250, 255), cast = false, fixed = true })
	local face = kit:beam({ emission = 1, fade = 0.3 })
	local face2 = kit:beam({ emission = 1, fade = 0.3 })
	local SIT, STAND_ = V(Lay.SEAT[1], Lay.SEAT[2], Lay.SEAT[3]), V(Lay.STAND[1], 0, Lay.STAND[2])
	local down = F.at({ { 15.9, 230 }, { 16.4, 214 }, { 18.6, Lay.SEAT[2] + 3 }, { 19.1, Lay.SEAT[2] } })
	-- where its hands are, in its own size (1 = its height): right, up, back
	local RH = F.at({ { 0, V(0.25, 0.4, -0.03) }, { 11.0, V(0.25, 0.4, -0.03) }, { 11.3, V(0.3, 0.55, -0.2) }, { 11.75, V(0.17, 0.86, -0.33) }, { 13.28, V(0.17, 0.87, -0.34) }, { 13.5, V(0.15, 0.79, -0.27) }, { 14.3, V(0.22, 0.7, -0.24) }, { 15.9, V(0.25, 0.4, -0.03) },
		{ 22.48, V(0.25, 0.4, -0.05) }, { 22.74, V(0.05, 0.41, -0.395) }, { X.FLICK - 0.03, V(0.05, 0.41, -0.395) }, { X.FLICK + 0.06, V(0.3, 0.47, -0.36) }, { 24.2, V(0.3, 0.45, -0.25) }, { 24.9, V(0.25, 0.42, -0.06) },
		{ 25.1, V(0.25, 0.42, -0.06) }, { 25.55, V(0.5, 0.79, -0.06) }, { 25.84, V(0.5, 0.83, -0.05) }, { 25.94, V(0.5, 0.63, -0.14) }, { 27.6, V(0.49, 0.68, -0.1) }, { 28.6, V(0.33, 0.45, -0.1) }, { 30, V(0.32, 0.43, -0.09) } })
	local LH = F.at({ { 0, V(-0.25, 0.4, -0.03) }, { 25.1, V(-0.25, 0.42, -0.06) }, { 25.55, V(-0.5, 0.79, -0.06) }, { 25.84, V(-0.5, 0.83, -0.05) }, { 25.94, V(-0.5, 0.63, -0.14) }, { 27.6, V(-0.49, 0.68, -0.1) }, { 28.6, V(-0.33, 0.45, -0.1) }, { 30, V(-0.32, 0.43, -0.09) } })
	local nod = F.at({ { 0, 0 }, { 10.6, 0 }, { 11.2, -0.3 }, { 15, -0.3 }, { 16, -0.2 }, { 21.9, -0.3 }, { 22.0, -0.38 }, { 23.5, -0.38 }, { 25.0, -0.1 }, { 25.5, 0.16 }, { 25.9, -0.2 }, { 28, -0.16 }, { 30, -0.14 } })
	function Q.place(t: number): (CFrame, number)
		if t < X.LAND - 0.1 then
			return O * CF(0, 20, -330) * A(0, pi, 0), 190
		elseif t < X.THERE then
			return CF(SIT.X, down(t), SIT.Z) * A(0, pi, 0), 64
		end
		-- (it has come down for the fight; while its arms are out it hangs a little over the floor)
		return CF(STAND_ + V(0, 3.2 * F.bump(25.2, 25.7, 25.88, 25.96, t), 0)) * A(0, pi, 0), Lay.TALL.system
	end
	local function veins(t: number): number
		if t < 8 then
			return 0
		end
		local k = E.io(F.span(9.7, 10.9, t))
		return clamp(k * (0.62 + 0.14 * sin(t * 2.3)) + 0.5 * F.hit(t - 13.5, 0.3) + 0.4 * F.hit(t - X.THERE, 0.25) + 0.6 * F.hit(t - 25.9, 0.5) + 0.3 * E.io(F.span(25, 26, t)), 0, 1)
	end
	local function system(t: number)
		if t < 5 then
			sys:off()
			return
		end
		local at, tall = Q.place(t)
		sys:size(tall)
		sys:form(if t >= X.ARMOR then "combat" else "calm")
		local breath = 0.004 * sin(t * 1.1)
		pup:stand({ at = at, lean = A(0.02 + breath * 3 + 0.1 * F.bump(25.15, 25.6, 25.84, 25.95, t) - 0.08 * F.bump(25.86, 25.95, 26.6, 27.6, t), if t > 22 and t < 24.5 then 0.1 * F.bump(22.45, 22.72, 23.6, 24.2, t) - 0.22 * F.bump(X.FLICK - 0.03, X.FLICK + 0.06, 23.9, 24.5, t) else 0, 0), head = A(nod(t), 0, 0) })
		local R, L = RH(t), LH(t)
		local grip = F.bump(13.3, 13.5, 14.2, 15, t)
		pup:hand("R", at * (V(R.X, R.Y + breath, R.Z) * tall), at:VectorToWorldSpace(V(0.9, -0.6, 0.25)), A(0.5 * F.bump(11.3, 11.75, 13.3, 13.45, t) - 0.9 * grip, 0, 0))
		pup:hand("L", at * (V(L.X, L.Y + breath, L.Z) * tall), at:VectorToWorldSpace(V(-0.9, -0.6, 0.25)))
		for i = 1, 4 do -- (its own rings, if this body has them)
			if sys.J["Ring" .. i] then
				pup:joint("Ring" .. i, A(0, 0, X.ringTurn(i, t)))
			end
		end
		sys:lit(veins(t))
		pup:draw()
		Q.hand = pup:grip("R")
		Q.hand2 = pup:grip("L")
		-- two eyes, wide open before anything else of it can be seen
		local wake = E.out(F.span(X.EYES, X.EYES + 0.16, t)) * (if t < 15.95 then 1 else 0)
		if wake > 0 or not real then
			local head = sys:at("Head")
			local top = head * CF(0, (sys.own - sys.J.Head.at.Y) * sys.s * 0.42, -0.085 * tall)
			local blink = 1 - 0.9 * F.bump(9.42, 9.48, 9.5, 9.58, t)
			local w = tall * 0.05 * (if t > 15.95 then 1 else wake)
			for _, s in { -1, 1 } do
				eyes.add(top * CF(s * 0.033 * tall, 0, 0) * A(0, pi, 0) * (if s < 0 then CF() else A(0, 0, 0)), V(-s * w, w * (0.5 + 0.5 * wake) * blink * 1.2, w), nil, 0)
			end
			local glare = F.hit(t - X.EYES, 0.5) + 0.25 * wake
			if t < 15.9 and glare > 0.02 then
				local c = top.Position
				local right = top.RightVector
				face:set(c - right * 0.3 * tall, c + right * 0.3 * tall, V(0, 0, 0), V(0, 0, 0), 0.05 * tall, 0.05 * tall, rgb(214, 228, 255), 1 - 0.3 * min(1, glare))
				face2:set(c - right * 0.09 * tall, c + right * 0.09 * tall, V(0, 0, 0), V(0, 0, 0), 0.12 * tall, 0.12 * tall, rgb(214, 228, 255), 1 - 0.2 * min(1, glare))
			else
				face:off()
				face2:off()
			end
		else
			face:off()
			face2:off()
		end
	end

	-- ═════ THE GUARDIANS ═════
	local G = {}
	local function guardian(name: string, post: any, tall: number, lands: number, body: any)
		local gid, own = there("sys_" .. name)
		local r = kit:rig(gid, { tall = tall, stone = if own then nil else { rgb(24, 26, 32), rgb(138, 143, 158) }, eyes = rgb(230, 238, 255) })
		local g = { name = name, r = r, p = Puppet.new(r), post = V(post[1], 0, post[2]), tall = tall, lands = lands, real = own, body = body, i = #G + 1 }
		table.insert(G, g)
		return g
	end
	local yawTo = function(a: Vector3, b: Vector3): number
		local d = b - a
		return math.atan2(-d.X, -d.Z)
	end
	local sen = guardian("sentinel", Lay.POSTS.sentinel, Lay.TALL.sentinel, 17.5)
	local hol = guardian("hollow", Lay.POSTS.hollow, Lay.TALL.hollow, 17.85)
	local jud = guardian("judicator", Lay.POSTS.judicator, Lay.TALL.judicator, 18.15)
	local arc = guardian("architect", Lay.POSTS.architect, Lay.TALL.architect, 18.4)
	Q.G = G
	local gBlade = pile({ mesh = "sBlade", n = 2, mat = "Slate", color = rgb(150, 155, 170), fixed = true })
	local gSpear = pile({ mesh = "sSpear", n = 2, mat = "Slate", color = rgb(150, 155, 170), fixed = true })
	local gMaul = pile({ mesh = "sMaul", n = 2, mat = "Slate", color = rgb(150, 155, 170), fixed = true })

	-- the first one: where it is, its sword (grip and line in its own size), how low it stands
	local senX = F.at({ { 19.02, V(-46, 0, -30) }, { 19.1, V(-44.6, 0, -29), V(30, 0, 22) }, { 19.66, V(-10.5, 0, -3.2), V(44, 0, 36) }, { 19.86, V(-7, 0, -0.6), V(6, 0, 5) }, { 20.1, V(-6.2, 0, 0) }, { 20.5, V(-6.2, 0, 0) }, { 20.56, V(-6, 0, 0.3), V(9, 0, 24) }, { 20.95, V(-3.4, 0, 6.6) }, { 21.5, V(-2.8, 0, 8) }, { 30, V(-2.8, 0, 8) } })
	local senDrop = F.at({ { 17.5, 0.3 }, { 17.62, 0.36 }, { 18.2, 0.04 }, { 18.9, 0.03 }, { 19.05, 0.16 }, { 19.2, 0.1 }, { 19.66, 0.1 }, { 19.9, 0.2 }, { 20.3, 0.16 }, { 20.55, 0.1 }, { 20.8, 0.04 }, { 21.15, 0.3 }, { 21.3, 0.33 }, { 30, 0.33 } })
	local senYaw0 = yawTo(V(-46, 0, -30), V(0, 0, 6))
	local senYaw = F.at({ { 19, senYaw0 }, { 19.7, senYaw0 }, { 19.92, senYaw0 + 0.5 }, { 20.3, senYaw0 + 0.62 }, { 20.52, senYaw0 + 0.2 }, { 20.7, senYaw0 - 0.5 }, { 21.2, senYaw0 - 0.75 }, { 30, senYaw0 - 0.75 } })
	local senAt = F.at({ { 17.5, V(0.1, 0.5, -0.3) }, { 18.6, V(0.26, 0.5, -0.14) }, { 19.04, V(0.3, 0.44, 0.04) }, { 19.4, V(0.3, 0.5, 0.02) }, { 19.66, V(0.2, 0.9, 0.02) }, { 19.73, V(0.18, 0.93, 0) }, { 19.82, V(0.05, 0.72, -0.34) }, { 19.92, V(-0.1, 0.42, -0.34) }, { 20.3, V(-0.12, 0.4, -0.3) }, { 20.56, V(0, 0.46, -0.26) }, { 20.8, V(0.3, 0.6, 0) }, { 21.2, V(0.3, 0.36, -0.2) }, { 30, V(0.3, 0.36, -0.2) } })
	local senTo = F.at({ { 17.5, V(0.2, -0.95, -0.2) }, { 18.6, V(0.1, 0.95, -0.25) }, { 19.04, V(0.45, -0.1, 0.9) }, { 19.4, V(0.5, 0.25, 0.83) }, { 19.66, V(0.4, 0.62, 0.68) }, { 19.73, V(0.36, 0.7, 0.62) }, { 19.79, V(0.35, 0.6, -0.5) }, { 19.84, V(0.05, 0.02, -1) }, { 19.92, V(-0.62, -0.46, -0.64) }, { 20.3, V(-0.66, -0.42, -0.62) }, { 20.56, V(-0.4, -0.3, -0.85) }, { 20.8, V(0.8, 0.3, -0.3) }, { 21.2, V(0.35, -0.72, -0.6) }, { 30, V(0.35, -0.72, -0.6) } })
	local senLean = F.at({ { 17.5, -0.5 }, { 17.65, -0.55 }, { 18.3, -0.03 }, { 19.0, -0.1 }, { 19.2, -0.34 }, { 19.6, -0.26 }, { 19.72, 0.12 }, { 19.9, -0.5 }, { 20.3, -0.42 }, { 20.54, -0.3 }, { 20.64, 0.26 }, { 20.95, 0.2 }, { 21.25, -0.4 }, { 30, -0.36 } })
	local senTwist = F.at({ { 19.0, -0.3 }, { 19.4, -0.5 }, { 19.72, -0.62 }, { 19.86, 0.1 }, { 19.95, 0.5 }, { 20.3, 0.5 }, { 20.54, 0.3 }, { 20.66, -0.5 }, { 21.2, -0.2 }, { 30, -0.2 } })

	-- the second: it comes from behind, over the Hunter, point first
	local holX = F.at({ { 19.2, V(44, 0, 18) }, { 19.6, V(38, 0, 8), V(-30, 0, -60) }, { 20.3, V(26, 0, -14), V(-20, 0, 0) }, { 20.74, V(20, 0, -12), V(-20, 0, 2) }, { 20.98, V(9, 9.5, -10) , V(-42, 0, 2)}, { 21.24, V(1.6, 0, -8.6), V(-14, -60, 1) }, { 21.32, V(0.8, 0, -8.6) }, { 21.9, V(1, 0, -8.8) }, { 30, V(1, 0, -8.8) } })
	local holYaw = F.at({ { 19.2, yawTo(V(44, 0, 18), V(0, 0, 6)) }, { 19.6, yawTo(V(44, 0, 18), V(38, 0, 0)) }, { 20.4, pi / 2 - 0.1 }, { 21.24, pi / 2 - 0.08 }, { 21.4, pi / 2 - 0.3 }, { 30, pi / 2 - 0.3 } })
	local holAt = F.at({ { 19.2, V(0.28, 0.5, -0.1) }, { 20.6, V(0.3, 0.55, 0.06) }, { 20.9, V(0.14, 1.0, 0.04) }, { 21.06, V(0.1, 1.02, -0.02) }, { 21.24, V(0.02, 0.62, -0.38) }, { 21.34, V(-0.06, 0.44, -0.36) }, { 30, V(-0.06, 0.44, -0.36) } })
	local holTo = F.at({ { 19.2, V(0, 0.95, -0.3) }, { 20.6, V(0.15, 0.2, 0.96) }, { 20.9, V(0.05, 0.7, 0.7) }, { 21.06, V(0, 0.8, -0.2) }, { 21.16, V(0, 0.1, -1) }, { 21.24, V(0.02, -0.5, -0.86) }, { 21.34, V(-0.5, -0.66, -0.56) }, { 30, V(-0.5, -0.66, -0.56) } })

	local function legs(g: any, at: CFrame, t: number, run: number, drop: number)
		-- a runner's feet: each down for less than half of a step, then carried forward in an arc
		local T = g.tall
		if run > 0.01 then
			for k, s in { "R", "L" } do
				local ph = (t * 3.3 + k * 0.5) % 1
				local fwd, up = 0, 0
				if ph < 0.42 then
					fwd = 0.24 - 0.5 * (ph / 0.42)
				else
					local q = (ph - 0.42) / 0.58
					fwd = -0.26 + 0.5 * E.io(q)
					up = 0.2 * sin(q * pi)
				end
				g.p:foot(s, at * V((if s == "R" then 0.08 else -0.08) * T, up * T * run, -fwd * T * run), nil)
			end
		elseif drop > 0.01 then
			g.p:foot("R", at * V(0.12 * T, 0, 0.05 * T + 0.5 * drop * T), nil)
			g.p:foot("L", at * V(-0.13 * T, 0, -0.08 * T - 0.4 * drop * T), nil)
		end
	end
	local function rebuilt(t: number): number
		return E.io(F.span(26.1, 27.7, t))
	end
	-- one guardian as it is at t
	local function guard(g: any, t: number)
		local T, lands = g.tall, g.lands
		if t < lands - 0.62 then
			g.r:off()
			return
		end
		local home = yawTo(g.post, V(0, 0, 60))
		local pos, yaw, drop, lean, twist, run = g.post, yawTo(g.post, V(0, 0, 6)), 0, 0, 0, 0
		local wAt, wTo = V(0.27, 0.42, -0.14), V(0.06, 1, -0.06)
		if t < lands then
			local k = F.span(lands - 0.62, lands, t)
			pos = g.post + V(0, 250 * (1 - k ^ 1.7), 0)
			drop, lean = 0.02, -0.2
		else
			local u = t - lands
			drop = 0.34 * F.at({ { 0, 0.7 }, { 0.1, 1 }, { 0.3, 0.9 }, { 0.85, 0.12 }, { 1.1, 0.1 } })(u)
			lean = -0.6 * F.hit(u - 0.05, 0.4) - 0.04
		end
		local back = t > 26.45 -- (out of the picture they have gone back to where they guard)
		if g == sen and t > 18.6 and not back then
			pos, yaw, drop, lean, twist = senX(t), senYaw(t), senDrop(t), senLean(t), senTwist(t)
			wAt, wTo = senAt(t), senTo(t)
			run = F.bump(19.06, 19.16, 19.62, 19.76, t)
		elseif g == hol and t > 19.2 and not back then
			pos, yaw = holX(t), holYaw(t)
			wAt, wTo = holAt(t), holTo(t)
			run = F.bump(19.25, 19.4, 20.68, 20.76, t)
			drop = 0.12 * run + 0.3 * F.hit(t - 21.24, 0.5) * (if t > 21.24 then 1 else 0) + 0.1
			lean = -0.5 * run - 0.45 * F.bump(21.08, 21.24, 21.5, 30, t) + 0.3 * F.bump(20.74, 20.95, 21.02, 21.12, t)
		elseif back then
			yaw = home
			local up = E.io(F.span(27.3, 28.3, t))
			drop = (if g == sen or g == hol then 0.3 else 0.12) * (1 - up) + 0.03
			lean = -0.3 * (1 - up) - 0.03
			wAt, wTo = V(0.27, 0.42, -0.16), V(0.06, 1, -0.1)
		end
		local at = CF(pos) * A(0, yaw, 0)
		local p = g.p
		local hitch = if g == sen and t > 20.55 and t < 20.62 then 0.02 * sin(t * 190) else 0
		p:stand({ at = at, drop = drop * T * 0.5, feet = true, lean = A(0, twist, 0) * A(lean + hitch, 0, 0) * A(0, 0, if g == sen then 0.24 * F.bump(20.56, 20.7, 21.0, 21.5, t) else 0), head = A(-lean * 0.7, -twist * 0.7, 0) })
		legs(g, at, t, run, drop)
		-- what it fights with (its own, if this body carries one; until then a blade of stone)
		local L = (if g == sen then 0.92 elseif g == hol then 0.95 else 1) * T
		local cf = at * F.along(wAt * T, wTo, if g == sen then V(1, 0.2, 0.3) else V(0, 0.2, 1))
		g.cf = cf
		g.long = L
		if g == sen or g == hol then
			p:hand("R", cf * V(0, 0.02 * L, 0))
			p:hand("L", cf * V(0, (if g == sen then -0.12 else 0.2) * L, 0))
		else
			p:hand("R", cf * V(0, 0.12 * L, 0))
		end
		if not g.real then
			if g == sen then
				gBlade.add(cf, V(L * 1.7, L, L * 1.5))
			elseif g == arc then
				gMaul.add(cf * CF(0, -0.1 * L, 0), V(L * 0.9, L * 0.9, L * 0.9))
			else
				gSpear.add(cf * CF(0, 0.05 * L, 0), V(L * 1.3, L, L * 1.3))
			end
		end
		g.at = at
		g.r:lit(clamp(0.5 + 0.5 * F.hit(t - lands, 0.3) + (if g == sen then 0.5 * F.bump(19, 19.1, 20.5, 20.6, t) - 0.4 * F.bump(20.6, 20.9, 26, 27.4, t) else 0), 0.05, 1))
		g.r:form(if (g == sen or g == hol) and t > 20.6 and t < 26.5 then "broken" else "calm")
		p:draw()
	end

	function Q.at(t: number)
		if t < X.LAND then
			for i, q in posts do
				statue(q, t)
			end
			for i, e in sift do
				local q = posts[i + 2] or posts[i]
				e.at = O * CF(q.x - 4 * (if q.x > 0 then 1 else -1), 13 + TALL * 0.8, q.z) * A(pi, 0, 0)
				e.rate = 9 * F.bump(q.eyes + 0.2, q.eyes + 0.3, q.eyes + 0.9, q.eyes + 1.2, t) + 9 * F.bump(X.KNEEL, X.KNEEL + 0.1, X.KNEEL + 0.4, X.KNEEL + 0.6, t)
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
		if t < X.LAND then
			Q.stood = true
		end
		system(t)
		for _, g in G do
			guard(g, t)
		end
	end
	return Q
end
return Cast
