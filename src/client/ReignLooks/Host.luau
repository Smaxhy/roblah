--[[
	THE HOST, DRAWN (Hunter/ReignsMore: beastcaller). Armored guards, wolves and bears in olive and bone, each
	one of the monsters' own models on its own legs (client/CalledBodies), a banner on a veteran's back. They
	march, they don't glow. (They were a ball on a tube with a round board; that stays only for a place with no models.)
]]
local V = Vector3.new
local OLIVE = Color3.fromRGB(112, 118, 70)
local BONE = Color3.fromRGB(224, 214, 184)
local STEEL = Color3.fromRGB(132, 136, 140)
local RED = Color3.fromRGB(150, 62, 48)
local HALF = math.pi / 2

return function(G: any): any
	local X = G.X
	local world: any = {}
	-- one guard, standing at the origin facing -Z
	local function guard(few: boolean, plain: boolean?): { any }
		local out = {
			{ V(1.7, 2.5, 1.7), CFrame.new(0, 2.9, 0), OLIVE, Enum.Material.Fabric, "rod" },
			{ V(1.35, 1.35, 1.35), CFrame.new(0, 4.75, 0), STEEL, Enum.Material.Metal, "ball" },
			{ V(1.4, 1.9, 1.4), CFrame.new(0, 0.95, 0), Color3.fromRGB(70, 66, 58), Enum.Material.Fabric, "rod" },
			{ V(2.6, 2.6, 0.3), CFrame.new(-0.85, 2.8, -1.1) * CFrame.Angles(0, 0.2, 0), BONE, Enum.Material.WoodPlanks, "disc" },
		}
		if plain then
			out[4], out[3] = nil, nil
			out[1][1], out[1][2] = V(1.7, 4, 1.7), CFrame.new(0, 2.1, 0)
		elseif not few then
			table.insert(out, { V(0.18, 7, 0.18), CFrame.new(1.25, 3.7, -0.4) * CFrame.Angles(-0.08, 0, 0), Color3.fromRGB(96, 72, 50), Enum.Material.Wood, "rod" })
			table.insert(out, { V(0.55, 1.4, 0.2), CFrame.new(1.3, 7.8, -0.7) * CFrame.Angles(-0.08, 0, 0), STEEL, Enum.Material.Metal, "blade" })
			table.insert(out, { V(1.1, 1.3, 0.24), CFrame.new(0, 5.6, 0.2) * CFrame.Angles(0, HALF, 0), RED, Enum.Material.Fabric, "blade" })
		end
		return out
	end
	local PAL = { core = OLIVE, glow = BONE, dark = Color3.fromRGB(52, 50, 36) }
	local function called(d: any, at: Vector3, n: number, dir: Vector3?, life: number, from: Vector3?): any
		local ok, body = pcall(function()
			local few = G.few(d)
			return (require(script.Parent.Parent:WaitForChild("CalledBodies")) :: any).new("company", {
				at = at, dir = dir, pal = PAL, life = life, n = n, pack = if few then 8 else 5, mine = not few, from = from, way = if few then "least" else nil,
			})
		end)
		return if ok then body else nil
	end
	local OTHERS = 8 -- other people's guards on your screen at once, all of them together
	local theirs: { any } = {}
	function world.guard(d)
		local at = G.K.v3(d.at)
		local y = d.floor or at.Y - 3
		-- (of somebody else's ten you see the first four: a street of Monarchs must not cost everybody their frames)
		if G.few(d) then
			for i = #theirs, 1, -1 do
				if theirs[i].gone or theirs[i].leaving then
					table.remove(theirs, i)
				end
			end
			if (d.k or 1) > 4 or #theirs >= OTHERS then
				return
			end
		end
		local root = G.root(d)
		local body = called(d, V(at.X, y, at.Z), d.k or d.n, root and root.CFrame.LookVector, 600, nil)
		if body then
			if G.few(d) then
				table.insert(theirs, body)
			end
			local h = G.stand(d, d.n, {}, 600, function(x)
				x.pos = body.at
				if x.want ~= x.told then
					x.told = x.want
					body:go(x.want)
				end
				if x.at and x.faced ~= x.at then
					x.faced = x.at
					body:face(x.at - body.at)
				end
				if x.struck then
					x.struck = nil
					body:strike(x.at)
				end
				-- (a veteran's banner stands on its back)
				for i, p in x.parts do
					G.put(p, body.root.CFrame * CFrame.new(0, -body.base.Y, 0) * CFrame.new(0, body.high - 5.2, 0.4) * x.more[i])
				end
			end)
			h.body = body
			h.pos, h.want, h.more = body.at, body.at, {}
			h.told = h.want
			X.dust(G.lookAt(d, h.pos, "earth"), h.pos, 3)
			G.sound("armor.rattle", at, 0.4, 1)
			return
		end
		-- (your own whole; other people's plainer, and past the third only a body and a helm)
		local rows = guard(G.few(d), G.few(d) and (d.k or 1) > 3)
		local parts = {}
		for _, r in rows do
			table.insert(parts, G.solid({ As = r[5], Size = r[1], CFrame = CFrame.new(0, -500, 0), Color = r[3], Material = r[4] }, 600))
		end
		local h = G.stand(d, d.n, parts, 600, function(x, dt, t)
			local off = x.want - x.pos
			if off.Magnitude > 0.3 then
				local dir = off.Unit
				x.pos += dir * math.min(off.Magnitude, dt * math.max(12, off.Magnitude * 3))
				x.face = x.face:Lerp(dir, math.min(1, dt * 10))
				x.walk += dt * 11
			elseif x.at then
				local f = (x.at - x.pos) * V(1, 0, 1)
				if f.Magnitude > 0.5 then
					x.face = x.face:Lerp(f.Unit, math.min(1, dt * 10))
				end
			end
			if x.struck then
				x.struck, x.jab = nil, t
			end
			local up = math.min(1, t / 0.2)
			local bob = math.abs(math.sin(x.walk)) * 0.3
			local jab = math.max(0, 1 - (t - (x.jab or -9)) / 0.22)
			local base = CFrame.lookAt(x.pos, x.pos + (if x.face.Magnitude > 0.1 then x.face else V(0, 0, -1))) * CFrame.new(0, bob - (1 - up) * 5, 0) * CFrame.Angles(-0.25 * jab, 0, math.sin(x.walk) * 0.05)
			for i, p in x.parts do
				G.put(p, base * CFrame.new(0, 0, if i >= 5 and i <= 6 then -2.6 * jab else 0) * ((rows[i] and rows[i][2]) or x.more[i]))
			end
		end)
		h.pos, h.want, h.face, h.walk, h.more = V(at.X, y, at.Z), V(at.X, y, at.Z), V(0, 0, -1), d.n % 6, {}
		X.dust(G.lookAt(d, h.pos, "earth"), h.pos, 3)
		G.sound("armor.rattle", at, 0.4, 1)
	end
	function world.walk(d)
		for _, m in d.to or {} do
			local h = G.of(d, m[1])
			if h and h.want then
				h.want = V(m[2], h.want.Y, m[3])
				h.at = nil
			end
		end
	end
	function world.strike(d)
		local done = 0
		for _, m in d.to or {} do
			local h = G.of(d, m[1])
			if h and h.pos then
				h.at = V(m[2], h.pos.Y, m[3])
				h.struck = true
				done += 1
				if done <= (if G.few(d) then 1 else 4) then
					local P = G.lookAt(d, h.at, "physical")
					X.sparks(P, h.at + V(0, 3, 0), 2)
				end
			end
		end
	end
	function world.vet(d)
		local h = G.of(d, d.n)
		if h and h.pos then
			for _, r in { { V(0.18, 5, 0.18), CFrame.new(-0.5, 5.6, 0.8), STEEL, "rod" }, { V(1.5, 2.4, 0.16), CFrame.new(0.3, 6.8, 0.8), RED, "tooth" } } do
				table.insert(h.parts, G.solid({ As = r[4], Size = r[1], CFrame = CFrame.new(0, -500, 0), Color = r[3], Material = Enum.Material.Fabric }, 600))
				h.more[#h.parts] = r[2]
			end
			X.ring(G.lookAt(d, h.pos, "holy"), h.pos, 3)
			G.sound("armor.rattle", h.pos, 0.6, 0.8)
		end
	end
	function world.hit(d)
		local h = G.of(d, d.n)
		if h and h.pos then
			X.sparks(G.lookAt(d, h.pos, "physical"), h.pos + V(0, 3, 0), 3)
			G.sound("shield.hit", h.pos, 0.5, 1)
		end
	end
	function world.fell(d)
		for _, id in d.ids or {} do
			local h = G.of(d, id)
			if h and h.pos then
				X.dust(G.lookAt(d, h.pos, "earth"), h.pos, 4)
			end
		end
		G.goneAll(d, 0.5)
	end
	function world.gone(d)
		G.goneAll(d, 0.4)
	end
	function world.sent(d)
		local to = G.K.v3(d.to)
		local n = 0
		for _, id in d.ids or {} do
			local h = G.of(d, id)
			if h and h.pos then
				n += 1
				local off = (to - h.pos) * V(1, 0, 1)
				h.want = h.pos + (if off.Magnitude > 5 then off.Unit * (off.Magnitude - 4) else V(0, 0, 0))
				h.at = V(to.X, h.pos.Y, to.Z)
				if n <= 4 then
					X.smear(G.lookAt(d, to, "physical"), h.pos + V(0, 3, 0), h.want + V(0, 3, 0), { n = 3 })
				end
			end
		end
		X.blow(G.lookAt(d, to, "physical"), to, math.min(4, 2 + n // 3), { t0 = 0.33, spikes = "blade" })
		G.sound("march", to, 0.6, 1.3)
	end
	-- `n` guards for one moment, running from a to b
	local function runners(d: any, I: any, T: any, key: string, list: { { Vector3 } }, time: number)
		local real = {}
		for w, way in list do
			local b = called(d, way[1], w, way[2] - way[1], time + 0.15, nil)
			if not b then
				break
			end
			b:go(way[2])
			b.T = time
			table.insert(real, b)
		end
		if #real == #list then
			return
		end
		for _, b in real do
			b:destroy()
		end
		local parts, rows, who = {}, {}, {}
		for w = 1, #list do
			for _, r in guard(true) do
				table.insert(parts, G.solid({ As = r[5], Size = r[1], CFrame = CFrame.new(0, -500, 0), Color = r[3], Material = r[4] }, time + 1))
				table.insert(rows, r[2])
				table.insert(who, w)
			end
		end
		T.stand(d, key, parts, time, function(h, _dt, t)
			local k = math.min(1, t / time)
			for i, p in h.parts do
				local a, b = list[who[i]][1], list[who[i]][2]
				local at = a:Lerp(b, k)
				G.put(p, CFrame.lookAt(at, at + (b - a)) * CFrame.new(0, math.abs(math.sin(t * 14 + who[i])) * 0.4, 0) * CFrame.Angles(-0.2, 0, 0) * rows[i])
			end
		end)
	end
	local moves: any = {
		step = function(d, I)
			local P = G.look(I)
			X.stroke(P, I.at + V(0, 1, 0), I.at + I.dir * I.radius + V(0, 0.5, 0), 0.9, {})
			X.blow(P, I.at + I.dir * 8, if d.k == 2 then 3 else 2, { dir = I.dir })
		end,
		charge = function(d, I, T)
			local P = G.look(I)
			local side = V(-I.dir.Z, 0, I.dir.X)
			local list = {}
			local n = math.clamp(d.count or 2, 2, if P.low then 3 else 6)
			for i = 1, n do
				local s = side * (i - (n + 1) / 2) * 3.4 - I.dir * (i % 2) * 3
				table.insert(list, { I.ground(I.at + s), I.ground(I.to + s) })
			end
			runners(d, I, T, "run", list, 0.55)
			X.wave(P, I.at, I.dir, (I.to - I.at).Magnitude, 10)
			X.dust(P, I.to, 9)
		end,
		horn = function(d, I, T)
			local P = G.look(I)
			for i = 0, 2 do
				X.ring(P, I.at + V(0, 2, 0), 8 + i * 6, { t0 = i * 0.1 })
			end
			T.stand(d, "edge", T.edge(I, I.to, I.radius, d.time or 0.7), d.time or 0.7)
		end,
		fall = function(d, I, T)
			local list = {}
			for i = 1, 3 do
				local a = i * 2.1
				table.insert(list, { I.ground(I.at + V(math.cos(a), 0, math.sin(a)) * I.radius), I.ground(I.at + V(math.cos(a), 0, math.sin(a)) * 2) })
			end
			runners(d, I, T, "run", list, 0.18)
			X.blow(G.look(I), I.at, 4, { R = I.radius, spikes = "blade" })
		end,
		line = function(d, I, T)
			-- (tall shields locked round you)
			local parts = {}
			local n = math.clamp(d.count or 3, 3, if G.few(d) then 5 else 8)
			for i = 1, n do
				table.insert(parts, G.solid({ As = "disc", Size = V(4.2, 4.2, 0.4), CFrame = CFrame.new(0, -500, 0), Color = if i % 2 == 0 then BONE else OLIVE, Material = Enum.Material.WoodPlanks }, (d.left or 8) + 1))
			end
			T.stand(d, "wall", parts, d.left or 8, function(h, _dt, t)
				local r = G.root(d)
				if r then
					local g = I.ground(r.Position)
					for i, p in h.parts do
						local a = i / n * math.pi * 2 + t * 0.2
						G.put(p, CFrame.lookAt(g + V(math.cos(a) * 5, 2.3 - (1 - math.min(1, t / 0.15)) * 5, math.sin(a) * 5), g + V(0, 2.3, 0)) * CFrame.Angles(0.12, 0, 0))
					end
				end
			end)
			X.ring(G.look(I), I.at, 7)
		end,
		banner = function(d, I, T)
			local g = I.ground(I.at + I.dir * 2)
			local left = d.left or 10
			local parts = {
				T.bar(g, g + V(0, 13, 0), 0.4, STEEL, left, Enum.Material.Metal),
				T.bar(g + V(-2.4, 12.4, 0), g + V(2.4, 12.4, 0), 0.3, STEEL, left, Enum.Material.Metal),
			}
			for i = 1, 4 do
				table.insert(parts, G.solid({ As = "sheet", Size = V(4.4, 1.75, 0.2), CFrame = CFrame.new(g + V(0, 12.9 - i * 1.7, 0)), Color = if i == 2 then BONE else OLIVE, Material = Enum.Material.Fabric }, left + 1))
			end
			T.stand(d, "banner", parts, left, function(h, _dt, t)
				for i = 3, #h.parts do
					G.put(h.parts[i], CFrame.new(g + V(0, 12.9 - (i - 2) * 1.7, math.sin(t * 2.4 - i * 0.7) * 0.22 * (i - 2))) * CFrame.Angles(math.sin(t * 2.4 - i * 0.7) * 0.12, 0, 0))
				end
			end)
			T.stand(d, "edge", T.edge(I, I.at, I.radius, left), left)
			X.blow(G.look(I), I.at, 3, { R = 9 })
		end,
	}
	local crown: any = {
		raise = function(d, I, T)
			local P = G.look(I)
			local time = d.time or 1.4
			X.dim(P, 0.4, time)
			T.stand(d, "edge", T.edge(I, I.at, I.radius, time), time)
			local n = if P.low then 6 else 12
			for i = 1, n do
				local a = i / n * math.pi * 2
				local g = I.ground(I.at + V(math.cos(a), 0, math.sin(a)) * I.radius * 0.75)
				T.stand(d, "b" .. i, {
					T.bar(g, g + V(0, 17, 0), 0.5, STEEL, time + 2, Enum.Material.Metal),
					G.solid({ As = "ball", Size = V(1.3, 1.3, 1.3), CFrame = CFrame.new(g + V(0, 17.3, 0)), Color = STEEL, Material = Enum.Material.Metal }, time + 3),
					G.solid({ As = "sheet", Size = V(5, 8, 0.3), CFrame = CFrame.lookAt(g + V(0, 12.4, 0), V(I.at.X, g.Y + 12.4, I.at.Z)), Color = if i % 3 == 0 then BONE elseif i % 3 == 1 then OLIVE else RED, Material = Enum.Material.Fabric }, time + 3),
				}, time + 2)
			end
		end,
		through = function(d, I, T)
			local P = G.look(I)
			local list = {}
			local n = if P.low then 5 else 10
			local turn = (d.k or 1) * 1.1
			local dir = V(math.cos(turn), 0, math.sin(turn))
			local side = V(-dir.Z, 0, dir.X)
			for i = 1, n do
				local s = side * (i - (n + 1) / 2) * (I.radius * 1.4 / n) - dir * (i % 3) * 5
				table.insert(list, { I.ground(I.at - dir * I.radius * 0.7 + s), I.ground(I.at + dir * I.radius * 0.7 + s) })
			end
			runners(d, I, T, "run" .. tostring(d.k), list, 0.5)
			X.wave(P, I.at - dir * I.radius * 0.6, dir, I.radius * 1.2, I.radius * 0.7)
			X.blow(P, I.at, if d.k == 3 then 6 else 4, if d.k == 3 then { spikes = "blade" } else { quiet = true })
		end,
	}
	-- (two standards on the back, crossed, and a commander's wide shoulders)
	local function form(_ch, root, tier)
		local out, D = G.dresser(root)
		for _, s in { -1, 1 } do
			local cf = CFrame.new(s * 0.5, 0.8, 0.8) * CFrame.Angles(math.rad(8), 0, -s * math.rad(17))
			D.add("rod", V(0.2, 5.8, 0.2), cf * CFrame.new(0, 1.9, 0), STEEL)
			D.leaf(V(0.5, 1, 0.24), cf * CFrame.new(0, 5.2, 0), STEEL, BONE)
			-- (the colours: a sheet, and two tails under it)
			local h = 1.2 + tier * 0.45
			local c = if s == 1 then OLIVE else RED
			D.add("rod", V(1.8, 0.14, 0.14), cf * CFrame.new(s * 0.8, 4.4, 0), STEEL)
			-- (cloth hangs in folds: two lengths of it, one turned to the light)
			for _, half in { -1, 1 } do
				D.add("sheet", V(0.84, h, 0.16), cf * CFrame.new(s * 0.86 + half * 0.4, 4.35 - h / 2, 0) * CFrame.Angles(0, half * math.rad(11), 0), if half == s then c else c:Lerp(STEEL, 0.22), Enum.Material.Fabric)
			end
			D.add("sheet", V(1.6, 0.3, 0.2), cf * CFrame.new(s * 0.86, 4 - h * 0.3, 0), BONE, Enum.Material.Fabric)
			D.add("fang", V(0.8, 0.9, 0.16), cf * CFrame.new(s * 0.86 + 0.4, 3.9 - h, 0), c, Enum.Material.Fabric)
			D.add("tooth", V(0.8, 0.9, 0.16), cf * CFrame.new(s * 0.86 - 0.4, 3.9 - h, 0), c, Enum.Material.Fabric)
			for i = 1, 3 do
				D.leaf(V(1.4 - i * 0.1, 1.5 - i * 0.2, 0.3), CFrame.new(s * (1.1 + i * 0.3), 1.3 - i * 0.2, 0) * CFrame.Angles(0, 0, s * -math.rad(50 + i * 14)), if i == 2 then OLIVE else BONE, if i == 2 then BONE else OLIVE)
			end
		end
		return out
	end
	return { world = world, moves = moves, crown = crown, form = form, element = "physical", spikes = "blade" }
end
