--[[
	THE DEBT, DRAWN (Hunter/ReignsMore: bulwark). Old gold and pale stone: tall plates that stand
	where the shield does, ring when struck and go out flat when the debt is paid.
]]
local V = Vector3.new
local GOLD = Color3.fromRGB(214, 172, 86)
local PALE = Color3.fromRGB(238, 228, 204)
local STONE = Color3.fromRGB(120, 112, 100)

return function(G: any): any
	local X = G.X
	local world: any = {}
	local function at_(d: any): Vector3
		if d.at then
			return G.K.v3(d.at)
		end
		local r = G.root(d)
		return r and r.Position or V(0, 0, 0)
	end
	function world.paid(d)
		local at, dir = at_(d), G.K.v3(d.dir)
		local P = G.lookAt(d, at, "holy")
		P.dir = dir
		local w = if (d.full or 0) > 0.5 then 4 else 3
		X.wave(P, at, dir, 17, 10)
		X.blow(P, at + dir * 9, w, { dir = dir, along = true, spikes = "plate" })
		G.sound("shield.bang", at, 0.4 + (d.full or 0) * 0.5, 0.8)
	end
	function world.steady(d)
		local at = at_(d)
		X.ring(G.lookAt(d, at, "holy"), at, 4.5)
		G.sound("shield.bang", at, 0.2, 1.4)
	end
	function world.crack(d)
		local at = at_(d)
		X.blow(G.lookAt(d, at, "earth"), at, 3, { spikes = "plate" })
		G.sound("shield.bang", at, 0.8, 0.6)
	end
	function world.rang(d)
		local r = G.root(d)
		if r then
			local at = r.Position + r.CFrame.LookVector * 5
			X.sparks(G.lookAt(d, at, "holy"), at + V(0, 1, 0), 3, { dir = -r.CFrame.LookVector, spread = 40 })
			G.sound("shield.bang", at, 0.5, 1.1)
		end
	end
	-- plates that keep in front of a body, `left` seconds
	local function wall(d: any, I: any, T: any, key: string, left: number, n: number, far: number, arc: number)
		local parts = {}
		for i = 1, n do
			local mid = i == math.ceil(n / 2)
			table.insert(parts, G.solid({ Size = V(3, if mid then 9 else 7.4, 0.45), CFrame = CFrame.new(0, -500, 0), Color = if mid then PALE else GOLD, Material = Enum.Material.Metal, Transparency = 0.12 }, left + 1))
		end
		T.stand(d, key, parts, left, function(h, _dt, t)
			local r = G.root(d)
			if not r then
				return
			end
			local g = I.ground(r.Position)
			local up = math.min(1, t / 0.18)
			for i, p in h.parts do
				local a = (i - (n + 1) / 2) * arc
				local cf = CFrame.lookAt(g, g + V(r.CFrame.LookVector.X, 0, r.CFrame.LookVector.Z)) * CFrame.Angles(0, -a, 0)
				p.CFrame = cf * CFrame.new(0, p.Size.Y / 2 - (1 - up) * 7, -far) * CFrame.Angles(math.rad(-5), 0, 0)
			end
		end)
	end
	local moves: any = {
		edge = function(d, I)
			local P = G.look(I)
			X.cut(P, I.at + I.dir * 7 + V(0, 0.5, 0), V(-I.dir.Z, 0, I.dir.X), I.radius * 0.9, 1.5, 0.3)
			X.blow(P, I.at + I.dir * 10, if (d.full or 0) > 0.15 then 3 else 2, { dir = I.dir })
		end,
		charge = function(d, I, T)
			local P = G.look(I)
			X.smear(P, I.at, I.to)
			X.wave(P, I.at, I.dir, (I.to - I.at).Magnitude, 9)
			wall(d, I, T, "wall", d.left or 2.5, 3, 4, 0.42)
		end,
		halo = function(d, I, T)
			X.ring(G.look(I), I.at, 9)
			wall(d, I, T, "wall", d.left or 7, if G.few(d) then 3 else 5, 6, 0.4)
		end,
		push = function(d, I, T)
			T.drop(d.n, "wall", 0.1)
			local P = G.look(I)
			X.plates(P, I.at + I.dir * 7, I.dir, 5, { out = true, life = 0.4 })
			X.wave(P, I.at, I.dir, I.radius, 12)
			X.blow(P, I.at + I.dir * 13, 3, { dir = I.dir, along = true })
		end,
		chains = function(d, I, T)
			local P = G.look(I)
			for _, p in T.points(d) do
				for i = 1, if P.low then 2 else 4 do
					local a = i * 1.57 + 0.6
					local foot = I.ground(p + V(math.cos(a), 0, math.sin(a)) * 8)
					T.stand(d, "chain" .. tostring(p) .. i, { T.bar(foot, p + V(0, 1.5, 0), 0.34, if i % 2 == 0 then GOLD else STONE, d.left or 6, Enum.Material.Metal) }, d.left or 6)
				end
				X.blow(P, p, 2)
			end
		end,
		roof = function(d, I, T)
			local P = G.look(I)
			X.dome(P, I.at, I.radius, d.left or 8)
			X.ring(P, I.at, I.radius)
			-- (four pillars hold it up)
			local parts = {}
			for i = 1, 4 do
				local a = i * math.pi / 2 + 0.78
				local p = I.ground(I.at + V(math.cos(a), 0, math.sin(a)) * I.radius * 0.96)
				table.insert(parts, G.solid({ Size = V(2, 11, 2), CFrame = CFrame.new(p + V(0, 5.5, 0)), Color = STONE, Material = Enum.Material.Slate }, (d.left or 8) + 1))
				table.insert(parts, G.solid({ Size = V(2.8, 0.8, 2.8), CFrame = CFrame.new(p + V(0, 11.2, 0)), Color = GOLD, Material = Enum.Material.Metal }, (d.left or 8) + 1))
			end
			T.stand(d, "roof", parts, d.left or 8)
		end,
		fall = function(d, I, T)
			T.drop(d.n, "roof", 0.15)
			X.blow(G.look(I), I.at, 4, { R = I.radius * 0.7, spikes = "plate" })
		end,
	}
	local crown: any = {
		coming = function(d, I, T)
			local P = G.look(I)
			local time = d.time or 2
			X.dim(P, 0.6, time)
			X.gather(P, I.at + V(0, 30, 0), time, { R = 50, big = 1.8 })
			T.stand(d, "edge", T.edge(I, I.at, I.radius, time), time)
			-- (the shield itself, coming down flat: a boss and two rings of plates)
			local parts, rest = {}, {}
			for ring = 0, 2 do
				local n = ({ 1, 6, if P.low then 8 else 12 })[ring + 1]
				for i = 1, n do
					local a = i / n * math.pi * 2
					local r = ring * 11
					table.insert(rest, CFrame.Angles(0, -a, 0) * CFrame.new(r, 0, 0) * CFrame.Angles(0, 0, math.rad(-ring * 6)))
					table.insert(parts, G.solid({ Size = if ring == 0 then V(11, 3, 11) else V(10, 1.4, if ring == 1 then 9 else 10), CFrame = CFrame.new(0, -500, 0), Color = if ring == 1 then PALE else GOLD, Material = Enum.Material.Metal }, time + 1.5))
				end
			end
			local g = I.ground(I.at)
			T.stand(d, "shield", parts, time + 0.1, function(h, _dt, t)
				local k = math.clamp(t / time, 0, 1)
				local base = CFrame.new(g + V(0, 2 + 90 * (1 - k ^ 3), 0)) * CFrame.Angles(0, t * 0.5, 0)
				for i, p in h.parts do
					p.CFrame = base * rest[i]
				end
			end)
		end,
		city = function(d, I, T)
			T.drop(d.n, "shield", 0.4)
			T.drop(d.n, "edge", 0.2)
			X.blow(G.look(I), I.at, 6, { spikes = "plate" })
			X.shockwall(G.look(I), I.at, I.radius * 0.85, { t0 = 0.1 })
		end,
	}
	-- (a great shield's rim standing behind the shoulders, and a heavy skirt of plates)
	local function form(_ch, root, tier)
		local out = {}
		local n = 3 + tier * 2
		for i = 1, n do
			local a = (i - (n + 1) / 2) * math.rad(150 / n)
			table.insert(out, G.piece(root, V(1.05, 0.9, 0.24), CFrame.new(0, 0.6, 1.05) * CFrame.Angles(0, 0, -a) * CFrame.new(0, 2.6, 0), if i % 2 == 0 then PALE else GOLD))
		end
		for i = 1, 4 do
			local s = if i <= 2 then -1 else 1
			table.insert(out, G.piece(root, V(0.24, 1.5, 0.9), CFrame.new(s * 1.15, -1.3, (i % 2 - 0.5) * 0.95) * CFrame.Angles(0, 0, s * math.rad(9)), if i % 2 == 0 then STONE else GOLD))
		end
		return out
	end
	return { world = world, moves = moves, crown = crown, form = form, element = "holy", spikes = "plate" }
end
