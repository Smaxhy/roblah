--!native
--!optimize 2
--[[
	WHAT THE THREE FILMS UNDER THE WORLD SHARE (client/Films: "system", "systemend", "inherit"): bows of stone with a thin
	light in them, rings of pressed air, the dark with its pale edge, the camera's shots, the light from one look to the next.
		local X = Stage.new(kit, o)        kit, low, n, Lay, Words, Forms, Bodies, pile, flush; PALE, WHITE, BLUE
		X.bow(i, cf, size, color?, lit?, clear?, light?)   X.ring(cf, wide, thick, color, 0..1 gone, much?)     X.spark, X.dome: piles
		X.still(t)                         the time of everything that only floats (a film may stop it)
		X.onPlate(place)                   X.aside(place, size, k): out of the way between the lens and him
		X.shoot(shots, shakes, t, o)       o = { from(shot, late) -> Vector3 what its places are told from, calm 0..1 }
		X.light(looks, when, t) -> state   the look of that second, to change before kit:env(state)
		X.haze(t, k)                       wide pale sheets of air, far round the plate
]]
local Films = script.Parent.Parent
local F = require(Films:WaitForChild("FilmMath"))
local Piles = require(Films:WaitForChild("Piles"))
local Bodies = require(Films:WaitForChild("Bodies"))
local Forms = require(script.Parent:WaitForChild("Forms"))
local V, CF, rgb = Vector3.new, CFrame.new, Color3.fromRGB
local A = CFrame.Angles
local sin, cos, max, min, exp = math.sin, math.cos, math.max, math.min, math.exp
local E, hs = F.ease, F.hs

local Stage = {}
local function beneath(name: string): any
	return require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Beneath"):WaitForChild(name)) :: any
end
-- shots as they are written down, made ready once
function Stage.shots(list: { any }): ({ any }, { number })
	local cuts = {}
	for i, s in list do
		s.at, s.to, s.fov, s.lean = F.at(s.at), F.at(s.to), F.at(s.fov), if s.lean then F.at(s.lean) else nil
		if i > 1 then
			table.insert(cuts, s.from)
		end
	end
	return list, cuts
end
function Stage.new(kit: any, o: any): any
	local low = kit.tier == "low"
	local X: any = { kit = kit, low = low, n = if low then 0.42 elseif kit.tier == "high" then 1 else 0.7, t = 0, Forms = Forms, Bodies = Bodies }
	X.PALE, X.WHITE, X.BLUE = rgb(206, 220, 250), rgb(242, 247, 255), rgb(150, 196, 255)
	X.Lay = o and o.Lay or beneath("Lay")
	X.Words = o and o.Words or beneath("Words")
	Forms.shapes(kit.Shapes)
	local pile, flush = Piles.new(kit, X)
	X.pile, X.flush = pile, flush

	-- bows of rings with a thin light in them; rings of pressed air
	X.BOWS = { Forms.BOW[1][1], Forms.BOW[2][1], Forms.BOW[3][1] }
	local bow, glow = {}, {}
	for i, n in { 26, 16, 22 } do
		bow[i] = pile({ mesh = "bow" .. i, n = n, mat = "Basalt", color = rgb(150, 146, 176), cast = false, fixed = true })
		glow[i] = pile({ mesh = "bow" .. i .. "Light", n = n, mat = "Neon", color = X.PALE, cast = false, fixed = true })
	end
	function X.bow(i: number, cf: CFrame, s: any, c: Color3?, lit: number?, clear: number?, own: Color3?)
		bow[i].add(cf, s, c, clear)
		if (lit or 0) > 0.04 then
			glow[i].add(cf, s, F.mix(rgb(14, 15, 20), own or X.PALE, lit :: number), clear)
		end
	end
	local hoop = pile({ mesh = "hoop", n = if low then 36 else 64, mat = "Neon", cast = false, fixed = true })
	function X.ring(cf: CFrame, w: number, thick: number, c: Color3, s: number, much: number?)
		w = min(w, 990)
		for i = 0, 2 do
			hoop.add(cf, V(w * (1 - 0.04 * i), thick * (1 + 0.5 * i), w * (1 - 0.04 * i)), c, 1 - (1 - s) ^ 1.3 * (0.4 - 0.1 * i) * (much or 1))
		end
	end
	X.spark = pile({ shape = "ball", n = 8, mat = "Neon", cast = false, fixed = true })
	X.dome = pile({ mesh = "dome", n = 1, mat = "Neon", color = rgb(4, 4, 7), cast = false, fixed = true })

	-- light round a thing that burns, soft to its edge: the running game holds every bloom down (client/LightGuard), so
	-- what has to shine brings its own. glow(where or nil, 0..1, how far it stands before the thing, toward us)
	function X.glow(size: number, c: Color3, much: number?): (Vector3?, number, number?) -> ()
		local a = 1 - 0.42 * (much or 1)
		local e = kit:emitter({ tex = "glow", color = c, size = { { 0, size * 0.9 }, { 0.5, size }, { 1, size * 0.94 } }, clear = { { 0, 1 }, { 0.35, a }, { 0.65, a }, { 1, 1 } }, life = { 0.24, 0.36 }, speed = { 0, 0 }, emission = 0.9 })
		local share = kit.T and kit.T.rate or 1
		return function(p: Vector3?, k: number, near: number?)
			if p and k > 0.02 then
				e.at, e.rate = CF(p + (X.eye - p).Unit * (near or 0)), 16 * k / max(0.1, share)
			else
				e.rate = 0
			end
		end
	end
	function X.still(t: number): number
		return t
	end
	local REACH = X.Lay.REACH - 6
	function X.onPlate(p: Vector3): boolean
		return p.X * p.X + p.Z * p.Z < REACH * REACH and X.Lay.tileAt(p.X, p.Z) ~= nil
	end
	-- nothing between the lens and him: what floats there is pushed aside, as far as it is large
	function X.aside(p: Vector3, size: number, k: number): Vector3
		local a = X.eye
		local d = X.P - a
		local s = math.clamp((p - a):Dot(d) / max(1, d:Dot(d)), -0.15, 1)
		local off = p - (a + d * s)
		local r, need = off.Magnitude, 2.6 + 0.75 * size + 2 * (1 - s)
		if r >= need or k <= 0 then
			return p
		end
		return p + (if r > 0.01 then off / r else V(1, 0, 0)) * (need - r) * k
	end

	function X.shoot(shots: { any }, shakes: { any }, t: number, q: any)
		local shot: any = shots[1]
		for _, s: any in shots do
			if t >= s.from then
				shot = s
			end
		end
		local eye, look = shot.at(t), shot.to(t)
		local from = q.from and q.from(shot)
		if from then
			eye, look = eye + from, look + from
		end
		local s, calm = 0, q.calm or 1
		for _, k in shakes do
			if t >= k[1] then
				s += k[2] * exp(-(t - k[1]) / k[3])
			end
		end
		s *= calm
		local hold = 0.05 * calm
		local n = V(math.noise(t * 14, 1), math.noise(t * 14, 2), math.noise(t * 14, 3)) * s * 1.1 + V(math.noise(t * 0.9, 4), math.noise(t * 0.9, 5), math.noise(t * 0.9, 6)) * hold * 6
		local cf = CFrame.lookAt(eye + n, look + n * 0.4)
		cf *= A(0, 0, (if shot.lean then shot.lean(t) else 0) + 0.02 * s * math.noise(t * 12, 9))
		kit:cam(cf, shot.fov(t))
		X.cam, X.eye, X.shot = cf, cf.Position, shot
	end

	local state: any = {}
	function X.light(looks: any, when: { any }, t: number): any
		local i = 1
		while when[i + 1] and when[i + 1][1] <= t do
			i += 1
		end
		local a: any, b: any = looks[when[i][2]], looks[(when[i + 1] or when[i])[2]]
		local k = if when[i + 1] then E.io(F.span(when[i][1], when[i + 1][1], t)) else 0
		for name, x in a do
			local y = b[name]
			state[name] = if typeof(x) == "Color3" then F.mix(x, y, k) else x + (y - x) * k
		end
		state.sun = state.sun.Unit
		state.fog = { state.fogNear, state.fogFar }
		state.top, state.horizon, state.below = state.haze, state.haze, state.haze
		state.clouds, state.stars = 0, 0
		state.clock, state.latitude = 11.2, 18
		state.air = { 0.28, 0, 0.9, 0 }
		return state
	end

	local sheets = {}
	function X.sheet(i: number, a: Vector3, b: Vector3, high: number, c: Color3, k: number)
		sheets[i] = sheets[i] or kit:beam({ emission = 0.35, fade = 0.3 })
		if k > 0.01 then
			sheets[i]:set(a, b, V(0, 0, 0), V(0, 0, 0), high, high, c, 1 - k)
		else
			sheets[i]:off()
		end
	end
	X.SHEETS = if low then 5 else 7
	for i = 1, X.SHEETS do
		sheets[i] = kit:beam({ emission = 0.35, fade = 0.3 })
	end
	function X.haze(_: number, k: number)
		for i = 1, X.SHEETS do
			local a = -0.5 + i * 0.9
			local p = X.eye + V(sin(a) * 760, -60 + 50 * hs(i, 3), -cos(a) * 760)
			p = V(p.X, 30 + 50 * hs(i, 3), p.Z)
			local across = ((p - X.eye) * V(1, 0, 1)).Unit:Cross(V(0, 1, 0))
			X.sheet(i, p - across * 450, p + across * 450, 260 + 60 * (i % 3), if i % 3 == 0 then rgb(110, 92, 180) else rgb(96, 108, 168), k)
		end
	end
	return X
end
return Stage
