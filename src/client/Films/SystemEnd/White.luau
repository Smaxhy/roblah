--!native
--!optimize 2
--[[
	THE WHITE THAT BREAKS (film "systemend", 0 to 2.6 s): the last of the fight is fought in a broken white space
	(client/Beneath/Place, SysPlace "white"). When the blade goes in, the white cracks from behind THE SYSTEM outward, and
	while nothing else moves it falls away, pane by pane: the dark is what was behind it.
		local white = White.new(X)        white(t) -> 0..1: how much of it is still there
]]
local F = require(script.Parent.Parent:WaitForChild("FilmMath"))
local V, rgb = Vector3.new, Color3.fromRGB
local sin, cos, max, sqrt, floor = math.sin, math.cos, math.max, math.sqrt, math.floor
local E, h, hs, hv = F.ease, F.h, F.hs, F.hv

local R = 700 -- how far off it is
local HIT, LAST = 0.34, 2.75 -- the blow; nothing of it is left
local White = {}
White.LAST = LAST
function White.new(X: any): (number) -> number
	local low = X.low
	local half = X.pile({ mesh = "skyHalf", n = if low then 150 else 300, mat = "Neon", color = rgb(200, 197, 213), cast = false, fixed = true })
	local crack = X.pile({ mesh = "skyCrack", n = if low then 60 else 130, mat = "Neon", color = Color3.new(1, 1, 1), cast = false, fixed = true })
	-- twenty faces, each split into four and some of those again, unevenly
	local list = {}
	do
		local g = (1 + sqrt(5)) / 2
		local P = {}
		for _, p in { { -1, g, 0 }, { 1, g, 0 }, { -1, -g, 0 }, { 1, -g, 0 }, { 0, -1, g }, { 0, 1, g }, { 0, -1, -g }, { 0, 1, -g }, { g, 0, -1 }, { g, 0, 1 }, { -g, 0, -1 }, { -g, 0, 1 } } do
			table.insert(P, V(p[1], p[2], p[3]).Unit)
		end
		local t = { 1, 12, 6, 1, 6, 2, 1, 2, 8, 1, 8, 11, 1, 11, 12, 2, 6, 10, 6, 12, 5, 12, 11, 3, 11, 8, 7, 8, 2, 9, 4, 10, 5, 4, 5, 3, 4, 3, 7, 4, 7, 9, 4, 9, 10, 5, 10, 6, 3, 5, 12, 7, 3, 11, 9, 7, 8, 10, 9, 2 }
		-- (the same point for both panes that share an edge: no holes before it breaks)
		local function mid(p: Vector3, q: Vector3): Vector3
			local s = p + q
			return p:Lerp(q, 0.5 + 0.12 * (if p.X + 2 * p.Y < q.X + 2 * q.Y then 1 else -1) * hs(floor(s.X * 97 + 0.5) + floor(s.Z * 53 + 0.5) * 7, floor(s.Y * 91 + 0.5))).Unit
		end
		local function pane(a: Vector3, b: Vector3, c: Vector3, deep: number)
			if deep > 0 then
				local x, y, z = mid(a, b), mid(b, c), mid(c, a)
				pane(a, x, z, deep - 1)
				pane(b, y, x, deep - 1)
				pane(c, z, y, deep - 1)
				pane(x, y, z, deep - 1)
				return
			end
			-- its longest edge, and the corner over it: two halves, a right corner each
			local A0, B0, C0 = a * R, b * R, c * R
			local ab, bc, ca = (A0 - B0).Magnitude, (B0 - C0).Magnitude, (C0 - A0).Magnitude
			if bc >= ab and bc >= ca then
				A0, B0, C0 = B0, C0, A0
			elseif ca >= ab and ca >= bc then
				A0, B0, C0 = C0, A0, B0
			end
			local x = (B0 - A0).Unit
			local foot = A0 + x * (C0 - A0):Dot(x)
			local y = (C0 - foot).Unit
			local mid0 = (A0 + B0 + C0) / 3
			local n = #list + 1
			list[n] = {
				mid = mid0, way = mid0.Unit, big = max(ab, bc, ca), id = n,
				left = CFrame.fromMatrix(foot - mid0, -x, y), right = CFrame.fromMatrix(foot - mid0, x, y),
				l = V((A0 - foot).Magnitude, (C0 - foot).Magnitude, 1), r = V((B0 - foot).Magnitude, (C0 - foot).Magnitude, 1),
				face = CFrame.fromMatrix(Vector3.zero, x, y),
			}
		end
		for i = 1, #t, 3 do
			pane(P[t[i]], P[t[i + 1]], P[t[i + 2]], if low or h(i, 3) < 0.25 then 1 else 2)
		end
	end
	local MID = V(0, 10, -10)
	local BACK = V(-0.25, 0.3, -1).Unit -- (behind THE SYSTEM, as we see it: there it begins)
	return function(t: number): number
		if t >= LAST then
			return 0
		end
		local look = X.cam.LookVector
		-- (the light goes out of it with the blow: what burns then is THE SYSTEM)
		local dim = E.out(F.span(HIT, 0.8, t))
		local white = F.mix(rgb(200, 197, 213), rgb(140, 134, 166), dim)
		for _, q in list do
			local away = 1 - (q.way:Dot(BACK) + 1) / 2 -- 0 behind it .. 1 behind us
			local t0 = 0.86 + 1.0 * away ^ 0.8 + 0.3 * h(q.id, 1)
			local u = t - t0
			local p = MID + q.mid
			local k = F.span(HIT + 0.35 * away, HIT + 0.5 + 0.4 * away, t) -- (cracked through)
			local turn = CFrame.identity
			if u > 0 then
				-- (it lets go at one corner, tips, and drops away from us)
				p += q.way * (150 * u + 200 * u * u) + V(0, -380 * u * u - 20 * u, 0) + hv(q.id) * 40 * u
				turn = CFrame.fromAxisAngle(hv(q.id + 9), (0.5 + 1.6 * h(q.id, 2)) * (u + 0.9 * u * u))
			else
				p += q.way * (14 * h(q.id, 3) * k) + V(0, -6 * k * h(q.id, 4), 0)
				turn = CFrame.fromAxisAngle(hv(q.id + 9), 0.025 * k * h(q.id, 5))
			end
			local to = p - X.eye
			if u < 1 and to.Unit:Dot(look) > 0.25 then
				-- (it goes dark as it falls, and is swallowed: what is beyond the edge of the world isn't there)
				local dark = E.io(F.span(0.1, 0.95, u))
				local s = 0.996 - 0.028 * k * h(q.id, 10)
				local c = F.mix(F.mix(white, rgb(196, 186, 226), 0.35 * h(q.id, 6) + 0.25 * max(0, q.way.Y)), rgb(24, 21, 40), dark)
				local cf = CFrame.new(p) * turn
				half.add(cf * CFrame.new(q.left.Position * s) * q.left.Rotation, V(q.l.X * s, q.l.Y * s, 1), c)
				half.add(cf * CFrame.new(q.right.Position * s) * q.right.Rotation, V(q.r.X * s, q.r.Y * s, 1), c)
				-- its own breaks: some it has had for long, the others run through it now
				local old = h(q.id, 7) < 0.5
				local grown = if old then 1 else E.out3(F.span(0, 0.6, k))
				if grown > 0.02 then
					local long = q.big * (if old then 0.95 else 0.8) * grown
					local z = if (cf * q.face).LookVector:Dot(to) > 0 then 1 else -1
					crack.add(cf * q.face * CFrame.new(0, 0, z * 6) * CFrame.Angles(0, 0, 6.28 * h(q.id, 8)), V(long, long * (0.8 + 0.8 * h(q.id, 9)), 1), F.mix(Color3.new(1, 1, 1), rgb(60, 56, 80), dark))
				end
			end
		end
		return 1 - E.io(F.span(0.8, 2.2, t))
	end
end
return White
