--[[
	THREE LUCKY COINS (every raid Gate; server/HunterLive/Dungeon calls it, client/DungeonOwnFx turns them and rings).

	Somewhere in three of a Gate's halls there is a coin as big as a shield: up on the high ground, behind the carousel,
	round the back of the anvil. Never on the straight way through, never far from it. Walk into it: it mends everybody a
	little, gives their mana back and rings, each one higher than the last. All three, and a chest comes down where the
	last one was. Nobody misses anything by not looking; whoever looks has a chest more.

		Coins.halls(inst) -> { room }           which halls have one
		Coins.spot(layout, seed, model?) -> Vector3?    where in that hall (model: the Gate's, to keep out of what stands in it)
		Coins.install(X) -> { place(inst), wake(inst, room), step(inst, now), stop(inst) }
]]
local V3, rgb, M = Vector3.new, Color3.fromRGB, Enum.Material
local CYL = Enum.PartType.Cylinder

local Coins = {}
Coins.TUNE = { n = 3, near = 6.5, mend = 0.08, mana = 7, lane = 12 }
Coins.GOLD = rgb(255, 208, 92)
Coins.LINE = "A lucky coin! There are %d in here. Find them all for a chest."
Coins.ALL = "All %d! Here's your chest."
Coins.NOT = { ride = true, rules = true, rest = true, quiet = true, vault = true, collapse = true }

function Coins.halls(inst: any): { any }
	local can = {}
	for _, room in inst.rooms do
		local L = room.layout or {}
		if room.kind == "halls" and not room.mid and not room.alt and not Coins.NOT[room.event or ""] and not L.islands and not L.grove and not L.chasms and #(L.spawns or {}) >= 4
			and L.size.X >= 74 then -- (a corridor has nowhere to look)
			table.insert(can, room)
		end
	end
	local out, n = {}, math.min(Coins.TUNE.n, #can)
	for k = 1, n do
		out[k] = can[math.floor((k - 0.5) * #can / n) + 1]
	end
	return if n >= 2 then out else {} -- (one alone is nothing to look for)
end

function Coins.spot(L: any, seed: number, model: Instance?): Vector3?
	-- (a leaning crystal reaches further than the ring monsters walk round it: a last look at the things themselves)
	local solid = nil
	local function free(at: Vector3): boolean
		if model == nil then
			return true
		end
		if solid == nil then
			solid = {}
			for _, d in model:GetDescendants() do
				if d:IsA("BasePart") and d.CanCollide and d:GetAttribute("Floor") ~= true and math.abs(d.CFrame.Position.X - L.center.X) < L.size.X / 2 + 8 and math.abs(d.CFrame.Position.Z - L.center.Z) < L.size.Y / 2 + 8 then
					table.insert(solid, { cf = d.CFrame, half = d.Size / 2 })
				end
			end
		end
		for _, b in solid do
			local l = b.cf:PointToObjectSpace(at + V3(0, 3.4, 0))
			if math.abs(l.X) < b.half.X + 2 and math.abs(l.Y) < b.half.Y + 2 and math.abs(l.Z) < b.half.Z + 2 then
				return false
			end
		end
		return true
	end
	local W, D, c = L.size.X, L.size.Y, L.center
	local function clear(x: number, z: number): boolean
		if math.abs(x - c.X) > W / 2 - 7 or math.abs(z - c.Z) > D / 2 - 12 then
			return false
		end
		-- (off the straight way from door to door)
		if math.abs(x - c.X) < Coins.TUNE.lane then
			return false
		end
		for _, o in L.obstacles or {} do
			if (o.x - x) ^ 2 + (o.z - z) ^ 2 < (o.r + 3) ^ 2 then
				return false
			end
		end
		for _, q in L.pits or {} do
			if x > q.x0 - 7 and x < q.x1 + 7 and z > q.z0 - 7 and z < q.z1 + 7 then
				return false
			end
		end
		local g = L.ledge
		if g then
			-- (not half inside the high ground or on its ramps)
			if x > g.x0 - 4 and x < g.x1 + 4 and z > g.z0 - 4 and z < g.z1 + 4 then
				return false
			end
			for _, r in g.ramps do
				if math.abs(z - r.foot.Z) < 10 and x > math.min(r.foot.X, r.top.X) - 5 and x < math.max(r.foot.X, r.top.X) + 5 then
					return false
				end
			end
		end
		return true
	end
	-- up on the high ground, if the hall has one
	local g = L.ledge
	if g and seed % 3 ~= 0 then
		for _, f in { 0.5, 0.35, 0.65 } do
			local at = V3((g.x0 + g.x1) / 2, g.y, g.z0 + (g.z1 - g.z0) * f)
			if free(at) then
				return at
			end
		end
	end
	-- behind one of the things that stand in the hall, seen from the way in; on the side away from the middle
	local can = {}
	for i, q in L.stands or {} do
		local out = if q.at.X < c.X then -1 else 1
		for r = 7, 19, 3 do
			for k = 0, 5 do
				local a = (k % 2 * 2 - 1) * math.ceil(k / 2) * 0.55 - 0.5
				local x, z = q.at.X + out * math.cos(a) * r, q.at.Z + math.sin(a) * r
				if clear(x, z) then
					table.insert(can, { at = V3(x, L.floorY or c.Y, z), worth = 1000 - r - k * 2 + (if i == seed % #L.stands + 1 then 30 else 0) })
				end
			end
		end
	end
	-- (nothing stands in it: the open spot furthest from the middle line)
	for _, s in L.spawns or {} do
		if clear(s.X, s.Z) then
			table.insert(can, { at = V3(s.X, L.floorY or s.Y, s.Z), worth = math.abs(s.X - c.X) })
		end
	end
	table.sort(can, function(a: any, b: any): boolean
		return if a.worth ~= b.worth then a.worth > b.worth elseif a.at.X ~= b.at.X then a.at.X < b.at.X else a.at.Z < b.at.Z
	end)
	for _, w in can do
		if free(w.at) then
			return w.at
		end
	end
	return nil
end

function Coins.install(X: any): any
	local H = {}
	local T = Coins.TUNE
	local function v3t(p: Vector3): { number }
		return { p.X, p.Y, p.Z }
	end
	function H.place(inst: any)
		if not inst.raid or inst.coins or inst.storyDef or inst.trial or inst.maiden then
			return
		end
		local list = {}
		for k, room in Coins.halls(inst) do
			local at = Coins.spot(room.layout, inst.id + k, inst.layout.model)
			if at then
				local m = Instance.new("Model")
				m.Name = "LuckyCoin"
				local up = at + V3(0, 3.4, 0)
				-- (its face to whoever comes in; from there on client/DungeonOwnFx keeps it turning)
				local face = CFrame.new(up) * CFrame.Angles(0, math.pi / 2, 0)
				for q, d in { { "Coin", V3(0.8, 3.4, 3.4), Coins.GOLD, M.Foil, 0 }, { "CoinRim", V3(0.6, 4.2, 4.2), rgb(196, 138, 44), M.Metal, 0 }, { "CoinMark", V3(1, 1.5, 1.5), rgb(255, 238, 190), M.Neon, 0 } } do
					local p = Instance.new("Part")
					p.Name, p.Shape = d[1] :: string, CYL
					p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
					p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
					p.Size, p.CFrame = d[2] :: Vector3, face
					p.Color, p.Material, p.Transparency = d[3] :: Color3, d[4] :: Enum.Material, d[5] :: number
					p.Parent = m
					if q == 1 then
						m.PrimaryPart = p
						local light = Instance.new("PointLight")
						light.Color, light.Range, light.Brightness = Coins.GOLD, 18, 1.3
						light:SetAttribute("DungeonLamp", true)
						light.Parent = p
					end
				end
				m.Parent = inst.layout.model
				table.insert(list, { room = room.index, at = up, m = m })
			end
		end
		if #list < 2 then
			for _, z in list do
				z.m:Destroy()
			end
			return
		end
		inst.coins = { list = list, of = #list, n = 0 }
	end
	function H.wake(inst: any, room: any)
		for _, z in (inst.coins or {}).list or {} do
			if z.room == room.index and not z.got then
				X.send(inst, "own", { what = "coin", at = v3t(z.at) })
			end
		end
	end
	function H.step(inst: any, _now: number)
		local s = inst.coins
		for _, z in if s and s.n < s.of then s.list else {} do
			if z.got or math.abs(z.room - inst.at) > 2 then
				continue
			end
			local who = nil
			for _, player in X.standing(inst) do
				local p = X.at(player)
				if p and V3(p.X - z.at.X, (p.Y - z.at.Y) * 0.8, p.Z - z.at.Z).Magnitude < T.near then
					who = player
				end
			end
			if not who then
				continue
			end
			z.got = true
			s.n += 1
			pcall(function()
				z.m:Destroy()
			end)
			for _, player in X.standing(inst) do
				pcall(X.mend, inst, player, T.mend, T.mana)
			end
			local all = s.n >= s.of
			X.send(inst, "own", { what = "got", at = v3t(z.at), n = s.n, of = s.of })
			if s.n == 1 then
				X.say(inst, string.format(Coins.LINE, s.of), "good")
			elseif all then
				X.say(inst, string.format(Coins.ALL, s.of), "good")
				local L = inst.rooms[z.room].layout
				local floor = if L.ledge and z.at.Y - (L.floorY or 0) > 6 then L.ledge.y else L.floorY
				X.chest(inst, z.at, floor, false)
			end
		end
	end
	function H.stop(inst: any)
		local s = inst.coins
		for _, z in if s then s.list else {} do
			if not z.got then
				z.got = true
				pcall(function()
					z.m:Destroy()
				end)
			end
		end
	end
	return H
end

return Coins
