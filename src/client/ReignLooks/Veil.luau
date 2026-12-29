--[[
	UNHEARD, DRAWN (Hunter/ReignsMore: phantom). The light goes out of a place and one thin cut opens
	late. Cloth, grey and quiet; no floor is broken and nothing glows.
]]
local V = Vector3.new
local CLOTH = Color3.fromRGB(44, 42, 56)
local GREY = Color3.fromRGB(104, 100, 124)
local PALE = Color3.fromRGB(222, 218, 236)

return function(G: any): any
	local X = G.X
	local world: any = {}
	function world.twice(d)
		local at = G.K.v3(d.at)
		X.cut(G.lookAt(d, at, "void", PALE), at + V(0, 1, 0), V(0.7, 0.7, 0.1).Unit, 4.5, 0.35, 0.3, { t0 = 0.08 })
	end
	-- (what they strike at: an empty coat standing where you were)
	function world.echo(d)
		local at = G.K.v3(d.at)
		local y = d.floor or at.Y - 3
		local parts = {}
		for i, s in { { V(1.4, 4, 0.8), 2, "fang", -0.7 }, { V(1.4, 4, 0.8), 2, "tooth", 0.7 }, { V(1.4, 1.4, 1.4), 4.5, "ball", 0 } } do
			table.insert(parts, G.solid({ As = s[3], Size = s[1], CFrame = CFrame.new(at.X, y + s[2], at.Z) * CFrame.Angles(math.rad(6), d.player % 6, 0) * CFrame.new(s[4], 0, 0), Color = if i == 3 then CLOTH else GREY, Material = Enum.Material.Fabric, Transparency = 0.2 }, (d.left or 2) + 1.5))
		end
		G.stand(d, 0, parts, d.left or 2, nil)
	end
	local function pall(d: any, I: any, T: any, key: string, r: number, left: number)
		-- (strips of cloth standing round a place, swaying, that shut the sound in)
		local parts, rest = {}, {}
		local n = if G.few(d) then 8 else 16
		for i = 1, n do
			local a = i / n * math.pi * 2
			local h = 6 + (i * 5 % 4)
			local p = I.ground(I.at + V(math.cos(a), 0, math.sin(a)) * r)
			table.insert(rest, CFrame.lookAt(p + V(0, h / 2, 0), V(I.at.X, p.Y + h / 2, I.at.Z)))
			table.insert(parts, G.solid({ As = if i % 2 == 0 then "fang" else "tooth", Size = V(r * 0.26, h, 0.2), CFrame = rest[i], Color = if i % 3 == 0 then GREY else CLOTH, Material = Enum.Material.Fabric, Transparency = 0.25 }, left + 1))
		end
		T.stand(d, key, parts, left, function(h, _dt, t)
			for i, p in h.parts do
				G.put(p, rest[i] * CFrame.new(0, -(1 - math.min(1, t / 0.4)) * 9, 0) * CFrame.Angles(math.sin(t * 1.3 + i) * 0.08, 0, 0))
			end
		end)
	end
	local moves: any = {
		cut = function(d, I)
			local P = G.look(I, PALE)
			X.smear(P, I.at, I.to)
			local mid = (I.at + I.to) / 2 + V(0, 1, 0)
			X.cut(P, mid, (V(-I.dir.Z, 0, I.dir.X) + V(0, 0.4, 0)).Unit, if d.full then 9 else 6, if d.full then 0.8 else 0.5, 0.34, { t0 = 0.12 })
		end,
		through = function(_d, I)
			local P = G.look(I, PALE)
			X.smear(P, I.at, I.to)
			X.cut(P, I.to + V(0, 1, 0), V(-I.dir.Z, 0.1, I.dir.X).Unit, I.radius, 0.6, 0.3)
		end,
		twice = function(_d, I)
			X.cut(G.look(I, PALE), I.at + V(0, 1, 0), V(I.dir.X, 0.5, I.dir.Z).Unit, 8, 0.5, 0.34)
		end,
		hush = function(d, I, T)
			X.dim(G.look(I), 0.5, 0.6)
			pall(d, I, T, "pall", I.radius, d.left or 7)
		end,
		gag = function(d, I, T)
			-- (bands of cloth close round it, one after another)
			local parts, rest = {}, {}
			for i = 1, 4 do
				table.insert(rest, CFrame.new(I.ground(I.at) + V(0, 0.8 + i * 1.2, 0)) * CFrame.Angles((i % 2 - 0.5) * 0.5, i, 0))
				table.insert(parts, G.solid({ As = "disc", Size = V(4.4, 0.5, 4.4), CFrame = rest[i], Color = if i % 2 == 0 then GREY else CLOTH, Material = Enum.Material.Fabric }, (d.left or 5) + 1))
			end
			T.stand(d, "bands", parts, d.left or 5, function(h, _dt, t)
				for i, p in h.parts do
					local k = math.clamp((t - i * 0.05) / 0.16, 0, 1)
					G.size(p, V(9 - 4.6 * k, 0.5, 9 - 4.6 * k))
					G.put(p, rest[i])
				end
			end)
			X.gather(G.look(I, PALE), I.at + V(0, 2, 0), 0.2, { R = 8 })
		end,
		unseen = function(_d, I)
			local P = G.look(I)
			X.dim(P, 0.6, 0.5)
			X.gather(P, I.at, 0.3, { R = 9 })
		end,
		first = function(_d, I)
			local P = G.look(I, PALE)
			X.split(P, I.at - I.dir * 9 + V(0, 1, 0), I.at + I.dir * 9 + V(0, 1, 0))
			X.core(P, I.at + V(0, 1, 0), 5)
		end,
		last = function(_d, I)
			local P = G.look(I, PALE)
			for i = 1, 4 do
				local a = i * 0.78
				X.cut(P, I.at + V(0, 1, 0), V(math.cos(a), 0.1, math.sin(a)).Unit, I.radius, 0.45, 0.3, { t0 = i * 0.04 })
			end
		end,
	}
	local crown: any = {
		dark = function(d, I, T)
			local P = G.look(I)
			X.dim(P, 1, d.time or 2.4)
			T.stand(d, "edge", T.edge(I, I.at, I.radius, d.time or 2.4, GREY), d.time or 2.4)
			pall(d, I, T, "pall", 26, d.time or 2.4)
		end,
		night = function(d, I, T)
			T.drop(d.n, "pall", 0.1)
			local P = G.look(I, PALE)
			X.impactFrame(P, I.at, nil)
			for i, p in T.points(d) do
				local a = i * 1.1
				X.cut(P, p + V(0, 1.2, 0), V(math.cos(a), 0.5, math.sin(a)).Unit, 9, 0.7, 0.42, { t0 = 0.1 })
				if i <= 6 then
					X.sparks(P, p + V(0, 1, 0), 5, { t0 = 0.12 } )
				end
			end
			X.ring(P, I.at, 34, { t0 = 0.1 })
			X.shafts(P, I.at, 20, { t0 = 0.12 })
		end,
	}
	-- (a deep hood's collar, and torn strips of cloak: a smaller, sharper shape than anybody else's)
	local function form(_ch, root, tier)
		local out, D = G.dresser(root)
		-- (the collar's two high points either side of the face, and the hood's behind it)
		for _, s in { -1, 1 } do
			D.add(if s == 1 then "blade" else "edge", V(1.3, 1.9, 0.22), CFrame.new(s * 0.86, 1.65, 0.3) * CFrame.Angles(0, s * -math.rad(58), 0) * CFrame.Angles(math.rad(-10), 0, 0), CLOTH, Enum.Material.Fabric)
		end
		D.leaf(V(2, 2.5, 0.3), CFrame.new(0, 1.9, 0.8) * CFrame.Angles(math.rad(-10), 0, 0), CLOTH, CLOTH:Lerp(GREY, 0.25), Enum.Material.Fabric)
		-- (the cloak: torn strips, no two of a length)
		local n = 3 + tier
		for i = 1, n do
			local x = (i - (n + 1) / 2) * 0.52
			local h = 3.2 + (i * 3 % 4) * 0.5
			D.leaf(V(0.8, h, 0.14), CFrame.new(x, 1, 0.68 + (i % 2) * 0.1) * CFrame.Angles(math.rad(15), 0, x * 0.18) * CFrame.new(0, -h / 2, 0), if i % 2 == 0 then GREY else CLOTH, CLOTH, Enum.Material.Fabric, true)
		end
		D.add("ball", V(0.42, 0.42, 0.42), CFrame.new(0, 0.86, -0.58), PALE)
		return out
	end
	return { world = world, moves = moves, crown = crown, form = form, element = "void", quiet = function(): boolean
		return true
	end }
end
