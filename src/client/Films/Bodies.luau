--!native
--!optimize 2
--[[
	THE GREAT BODIES OF THE FILMS (client/Films): any design of the game's own monster packs (Hunter/MonsterKit,
	SystemPack among them), stood into a film's kit. The same data in the game and in the pictures
	(tools/films/previewkit), so a picture shows the real body.

		kit:rig(design, o?) -> r
			o.tall   how high it stands (studs, floor to the top of the head; else as it was made)
			o.stone  every color of it turned to stone: { Color3 dark, Color3 light }
			o.n      how many of it stand at once (1): r:pose(joints, root, i)
			o.rank   only the pieces of this rank and lower
		r:pose({ joint = CFrame }, root, i?)   root: the floor's middle under it. A joint's CFrame turns it about its own
		                                       pivot, as Motor6D.Transform does; what isn't named rests
		r:form("calm" | "combat" | "broken")   which of its looks (pieces that come on and off)
		r:size(tall)      as high as this from now on
		r:fade(k, i?)     0 there .. 1 gone
		r:lit(k, i?)      0 its lights are out .. 1 they burn
		r:tint(c, k)      all of it toward a color (0..1): the white of a break, the dark of a hall
		r:off(i?)
		r:at(joint, i?)   the CFrame of a joint as it stands now; r:put(joint, V) a place on it, in studs of its own size
		r.J[name]         { at, parent } at its own size (times r.s)
	A design without its meshes is stood in for by the shapes Hunter/MonsterSolids fitted to it.
]]
local V, C3 = Vector3.new, Color3.new
local max, min, clamp, abs = math.max, math.min, math.clamp, math.abs
local ID = CFrame.new()
local Bodies: any = { Kit = nil, Solids = nil }

local function shared_(name: string): any
	if Bodies[name] == nil then
		local ok, m = pcall(function()
			return require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild(name)) :: any
		end)
		Bodies[name] = if ok then m else false
	end
	return Bodies[name] or nil
end
function Bodies.has(id: string): boolean
	local MK = shared_("MonsterKit")
	return MK ~= nil and MK.has(id) == true
end

-- one group of meshes of a joint as a film's shape: about the joint's pivot, a color a face
local function shapeOf(MK: any, d: any, g: any, pivot: Vector3): any
	local m = MK.mesh(d, g)
	local buf, tri, which, nv = m.buf, m.tri, m.which, m.nv
	local lo, size = g.at - g.size / 2 - pivot, g.size
	local cols = {}
	for i, c in m.colours do
		cols[i] = Color3.fromRGB(c[1], c[2], c[3])
	end
	local p = table.create(nv)
	for i = 0, nv - 1 do
		p[i + 1] = lo + V(buffer.readu16(buf, i * 2) / 65535 * size.X, buffer.readu16(buf, 2 * nv + i * 2) / 65535 * size.Y, buffer.readu16(buf, 4 * nv + i * 2) / 65535 * size.Z)
	end
	local o = { v = {}, t = {}, c = {} }
	local n = 0
	for k = 0, m.nt - 1 do
		local a, b, c = buffer.readu32(tri, k * 12) + 1, buffer.readu32(tri, k * 12 + 4) + 1, buffer.readu32(tri, k * 12 + 8) + 1
		if a ~= b and b ~= c and a ~= c then
			local col = if g.what == 0 then cols[buffer.readu8(which, k) + 1] else C3(1, 1, 1)
			o.v[n + 1], o.v[n + 2], o.v[n + 3] = p[a], p[b], p[c]
			o.c[n + 1], o.c[n + 2], o.c[n + 3] = col, col, col
			o.t[n + 1], o.t[n + 2], o.t[n + 3] = n + 1, n + 2, n + 3
			n += 3
		end
	end
	return o
end
-- WHERE A BODY WOULD CRACK: lines that run along the edges of its own stones, away from `from` (a point of it, in its own
-- size). n of them, at most `long` pieces each. Every piece: { joint, a, b (from that joint's pivot), far (studs along the
-- line, from `from`), line, step }
function Bodies.cracks(id: string, from: Vector3, n: number, long: number): { any }
	local MK = shared_("MonsterKit")
	local d = MK and MK.design(id)
	local out = {}
	if not d then
		return out
	end
	local parts, sum, high = {}, 0, 1
	for _, g in MK.groups(id) do
		high = math.max(high, g.at.Y + g.size.Y / 2)
		if g.what == 0 and g.phase == 0 and g.rank <= 2 and g.nt >= 40 and not string.find(d.joints[g.joint].name, "Ring") then
			local big = g.size.X * g.size.Y + g.size.Y * g.size.Z + g.size.X * g.size.Z
			sum += big
			table.insert(parts, { g = g, big = big })
		end
	end
	for index, q in parts do
		local g = q.g
		local pivot = d.joints[g.joint].at
		local m = MK.mesh(d, g)
		local lo = g.at - g.size / 2
		-- (corners that lie in one place are one corner)
		local seen: { [string]: number }, at: { Vector3 }, of, near: { { number } } = {}, {}, {}, {}
		for i = 0, m.nv - 1 do
			local p = lo + V(buffer.readu16(m.buf, i * 2) / 65535 * g.size.X, buffer.readu16(m.buf, 2 * m.nv + i * 2) / 65535 * g.size.Y, buffer.readu16(m.buf, 4 * m.nv + i * 2) / 65535 * g.size.Z)
			local key = math.floor(p.X * 50) .. "," .. math.floor(p.Y * 50) .. "," .. math.floor(p.Z * 50)
			if not seen[key] then
				table.insert(at, p)
				near[#at] = {}
				seen[key] = #at
			end
			of[i] = seen[key]
		end
		for k = 0, m.nt - 1 do
			local a, b, c = of[buffer.readu32(m.tri, k * 12)], of[buffer.readu32(m.tri, k * 12 + 4)], of[buffer.readu32(m.tri, k * 12 + 8)]
			for _, e in { { a, b }, { b, c }, { c, a } } do
				if e[1] ~= e[2] then
					table.insert(near[e[1]], e[2])
					table.insert(near[e[2]], e[1])
				end
			end
		end
		local lines = math.max(1, math.floor(n * q.big / sum + 0.5))
		for l = 1, lines do
			local seed = index * 131 + l * 17
			local function some(k: number): number
				local x = math.sin(seed * 12.9898 + k * 78.233) * 43758.5453
				return x - math.floor(x)
			end
			local here = math.floor(some(1) * #at) + 1
			local far = (at[here] - from).Magnitude
			local way = (at[here] - from) + V(some(2) - 0.5, some(3) - 0.5, some(4) - 0.5) * far
			local been = { [here] = true }
			for step = 1, long do
				local best, much = nil, 0.15
				for k, other in near[here] do
					local e = at[other] - at[here]
					local len = e.Magnitude
					if not been[other] and len > 0.006 * high then
						local fit = e.Unit:Dot(way.Unit) + 0.9 * some(step * 7 + k) - 0.6 * len / (0.1 * high)
						if fit > much then
							best, much = other, fit
						end
					end
				end
				if not best then
					break
				end
				local a, b = at[here], at[best]
				table.insert(out, { joint = d.joints[g.joint].name, a = a - pivot, b = b - pivot, far = far, line = l + index * 100, step = step })
				far += (b - a).Magnitude
				been[best] = true
				way = way.Unit * 0.5 + (b - a).Unit
				here = best
			end
		end
	end
	return out
end
-- its colors as stone: how bright each was stays, what it was doesn't
local function petrify(m: any, dark: Color3, light: Color3): any
	for i, c in m.c do
		local l = c.R * 0.3 + c.G * 0.55 + c.B * 0.15
		local k = clamp(0.15 + l * 0.85, 0, 1)
		m.c[i] = dark:Lerp(light, k)
	end
	return m
end

function Bodies.rig(kit: any, id: string, o: any?): any
	o = o or {}
	local MK = shared_("MonsterKit")
	local d = MK and MK.design(id)
	if not d then
		return nil
	end
	local Shapes = kit.Shapes
	local N = o.n or 1
	local lo, hi, headTop = 1e9, -1e9, -1e9
	local J: { [string]: any }, list = {}, {}
	for k, j in d.joints do
		local up = d.joints[j.parent]
		list[k] = { name = j.name, k = k, parent = j.parent, at = j.at, off = j.at - (if up then up.at else V(0, 0, 0)), up = if up then up.name else nil }
		J[j.name] = list[k]
	end
	local groups = {}
	for _, g in MK.groups(id) do
		if g.rank <= (o.rank or 9) then
			table.insert(groups, g)
			lo, hi = min(lo, g.at.Y - g.size.Y / 2), max(hi, g.at.Y + g.size.Y / 2)
			if d.joints[g.joint] and d.joints[g.joint].name == "Head" and g.phase == 0 then
				headTop = max(headTop, g.at.Y + g.size.Y / 2)
			end
		end
	end
	local tall = if headTop > 0 then headTop else hi
	-- where hands and soles are when a body has no joint for them: the far end of the forearm and of the shin
	local boxes = {}
	for _, j in list do
		if string.sub(j.name, 1, 4) == "Fore" or string.sub(j.name, 1, 4) == "Shin" then
			local low, mid, n = 1e9, V(0, 0, 0), 0
			for _, g in groups do
				if d.joints[g.joint].name == j.name and g.phase == 0 then
					low = min(low, g.at.Y - g.size.Y / 2)
					mid += g.at * g.nt
					n += g.nt
				end
			end
			if n > 0 then
				local foot = string.sub(j.name, 1, 4) == "Shin"
				table.insert(boxes, { j.name, V(if foot then j.at.X else mid.X / n, if foot then low else low + (j.at.Y - low) * 0.16, if foot then j.at.Z else mid.Z / n) })
			end
		end
	end
	local s = if o.tall then o.tall / tall else 1
	local r: any = { id = id, pools = {}, s = s, J = J, n = N, tall = tall * s, height = (hi - min(lo, 0)) * s, pieces = {}, now = {}, look = "calm", glow = 1, light = {}, clear = {}, tone = nil, design = d, boxes = boxes, own = tall }
	local stone = o.stone
	for i, g in groups do
		local name = "rig_" .. id .. (if stone then "_stone" .. tostring(o.key or "") else "") .. "_" .. i
		local pivot = d.joints[g.joint].at
		if not Shapes.has(name) then
			Shapes.add(name, function()
				local m = shapeOf(MK, d, g, pivot)
				return if stone and g.what ~= 1 then petrify(m, stone[1], stone[2]) else m
			end)
			-- (its measures are known without unpacking it: a pool asks for them long before the data has come)
			Shapes.expect(name, { size = g.size, mid = g.at - pivot, rig = true, tris = g.nt })
		end
		local slot = d.colours[g.slot]
		local own = if g.what ~= 0 and slot then Color3.fromRGB(slot[1], slot[2], slot[3]) else C3(1, 1, 1)
		if stone and g.what == 1 then
			own = o.eyes or C3(0.9, 0.95, 1)
		end
		-- (of a statue only the eyes can burn: the rest of its light was never lit)
		local what = if stone and g.what ~= 0 and d.joints[g.joint].name ~= "Head" then 0 else g.what
		if what ~= g.what then
			own = stone[1]:Lerp(stone[2], 0.5)
		elseif stone and what == 0 and kit.moulds then
			own = stone[1]:Lerp(stone[2], 0.8) -- (a copy of the game's own mesh keeps its colors: this one lies over them)
		end
		local p = kit:pool({ mesh = name, n = N, mat = if what == 1 then "Neon" elseif stone then (o.mat or "Slate") else (o.mat or "SmoothPlastic"), color = own, clear = if what == 2 then g.clear else 0, cast = g.what == 0 and g.nt > 200, fixed = true, rig = id })
		table.insert(r.pools, { p = p, group = g.name })
		table.insert(r.pieces, { p = p, joint = g.joint, what = what, phase = g.phase, color = own, clear = if what == 2 then g.clear else 0, rank = g.rank })
	end
	-- (when its meshes can't be made: client/Films/Kit calls this while it builds, and the fitted shapes come in their place)
	function r.solids(): boolean
		local MS = shared_("MonsterSolids")
		local rows, set = nil, nil
		if MS then
			rows, set = MS.list(id, if kit.tier == "high" then "near" else "weak")
		end
		if not rows then
			return false
		end
		local count: { [string]: number }, pools: { [string]: any } = {}, {}
		local mine = {}
		for _, q in rows do
			local g = set.groups[q.group + 1]
			local j = J[g.joint]
			if j and (g.rank or 0) <= (o.rank or 9) then
				local c, look = set.inks[q.paint + 1] or C3(0.5, 0.5, 0.5), set.looks[q.paint + 1]
				if stone and look ~= "glow" then
					c = stone[1]:Lerp(stone[2], clamp(0.15 + (c.R * 0.3 + c.G * 0.55 + c.B * 0.15) * 0.85, 0, 1))
				elseif stone then
					c = o.eyes or C3(0.9, 0.95, 1)
				end
				local key = q.shape .. (if look == "glow" then "*" else "")
				count[key] = (count[key] or 0) + 1
				table.insert(mine, { key = key, at = count[key], size = q.size * s, rel = CFrame.new(q.cframe.Position * s - j.at * s) * q.cframe.Rotation, joint = j.k, color = c, what = if look == "glow" then 1 else 0, phase = g.phase or 0, clear = if look == "clear" then 0.45 else 0 })
			end
		end
		for key, n in count do
			local glow = string.sub(key, -1) == "*"
			pools[key] = kit:pool({ shape = if glow then string.sub(key, 1, -2) else key, n = n * N, mat = if glow then "Neon" elseif stone then (o.mat or "Slate") else "SmoothPlastic", cast = false, fixed = true, late = true })
		end
		for _, q in r.pieces do
			q.p = nil
		end
		r.pieces = {}
		for _, q in mine do
			q.p, q.each = pools[q.key], count[q.key]
			table.insert(r.pieces, q)
		end
		return true
	end

	local function shows(phase: number): boolean
		return phase == 0 or MK.shows(phase, r.look or "calm")
	end
	-- another size from now on (floor to the top of the head)
	function r:size(high: number)
		if abs(high - r.tall) > 0.01 then
			r.height *= high / r.tall
			r.was = r.was or s
			s = high / r.own
			r.s, r.tall = s, high
		end
	end
	local W: { any } = {}
	for i = 1, N do
		W[i] = {}
	end
	r.W = W
	function r:pose(joints: any?, root: CFrame, i: number?)
		local n = i or 1
		local w = W[n]
		w.root = root
		for k, j in list do
			local base = if j.parent == 0 then root else w[j.parent]
			local cf = base * CFrame.new(j.off * s)
			local turn = joints and joints[j.name]
			w[k] = if turn then cf * turn else cf
		end
		r:draw(n)
	end
	function r:draw(n: number)
		local w = W[n]
		local gone = r.clear[n] or 0
		local glow = r.light[n] or r.glow
		for _, q in r.pieces do
			if gone >= 0.99 or not shows(q.phase) or not w[q.joint] or (q.what == 1 and glow <= 0.01 and not stone) then
				if q.p then
					q.p:off(if q.each then (n - 1) * q.each + q.at else n)
				end
			elseif q.p then
				local c, t = q.color, q.clear
				if q.what == 1 and glow < 1 then
					c = C3(0.06, 0.065, 0.08):Lerp(c, glow)
				end
				local tone = r.tone
				if tone and tone[2] > 0 then
					c = c:Lerp(tone[1], tone[2])
				end
				if q.rel then
					q.p:set((n - 1) * q.each + q.at, w[q.joint] * (if r.was then CFrame.new(q.rel.Position * (s / r.was)) * q.rel.Rotation else q.rel), if r.was then q.size * (s / r.was) else q.size, c, t + (1 - t) * gone)
				else
					q.p:set(n, w[q.joint], s, c, t + (1 - t) * gone)
				end
			end
		end
	end
	function r:off(i: number?)
		for n = i or 1, i or N do
			for _, q in r.pieces do
				if q.p then
					q.p:off(if q.each then (n - 1) * q.each + q.at else n)
				end
			end
		end
	end
	function r:form(name: string)
		r.look = name -- (two at once while one turns into the other: "calm combat")
	end
	function r:fade(k: number, i: number?)
		r.clear[i or 1] = k
	end
	function r:lit(k: number, i: number?)
		if i then
			r.light[i] = k
		else
			r.glow = k
		end
	end
	function r:tint(c: Color3, k: number)
		r.tone = if k > 0.001 then { c, k } else nil
	end
	function r:at(joint: string, i: number?): CFrame
		local j = J[joint]
		return if j and W[i or 1][j.k] then W[i or 1][j.k] else W[i or 1].root or ID
	end
	function r:put(joint: string, p: Vector3, i: number?): Vector3
		return (r:at(joint, i) * CFrame.new(p * s)).Position
	end
	return r
end
return Bodies
