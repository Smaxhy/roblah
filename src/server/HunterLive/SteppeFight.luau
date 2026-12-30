--[[
	HOW A BOSS OF THE HOLLOW STEPPE FIGHTS (BitLeveling, server): what the Hollow Rider and the Last Drover share. Marks
	on the ground that tell, then strike; runs that somebody can meet with a charge from the saddle; who is near.

		local F = SteppeFight.new(X, Z, { key = "rider", mid = Vector3, there = fn -> { player }, tell = studs, run = studs a second })
		F.body() -> m?, root?          F.tell(d)                 F.attr(name, v)
		F.mark(shape, at, o, after, share?)   circle, ring, cone, line: told, then share of your Health (o.once: a
		                                      table several marks share: it strikes nobody a second time)
		F.strike(p, share)             F.inside(shape, at, o, pos)
		F.set(m, pos) F.face(pos) F.go(pos, speed) F.stand()     F.near() -> p?, studs       F.aim() -> p?   (each move at another)
		F.run({ from, dir, length, width, share, other? })      along a line; other: not he, something without a body
		F.arc({ from = angle, turn = angle, radius, width, share })     round the middle
		F.stepRuns(now, met)           met(p): he was met by a charge
	Z.m is the monster, Z.fight a number that changes with every fight, Z.state "fight" while it runs, Z.hard how much
	harder his blows are now (nil: as they are).
]]
local Fight = {}
local V = Vector3.new

function Fight.inside(shape: string, at: Vector3, o: any, pos: Vector3): boolean
	local dx, dz = pos.X - at.X, pos.Z - at.Z
	local d = math.sqrt(dx * dx + dz * dz)
	if shape == "circle" then
		return d <= o.radius + 1
	elseif shape == "ring" then
		return d >= o.inner and d <= o.radius
	elseif shape == "cone" then
		return d <= o.radius and d > 3 and (dx * o.dir.X + dz * o.dir.Z) / math.max(d, 1e-3) >= math.cos(math.rad(o.angle / 2))
	end
	local along = dx * o.dir.X + dz * o.dir.Z
	local side = math.abs(-dx * o.dir.Z + dz * o.dir.X)
	return along >= -3 and along <= o.length and side <= o.width / 2 + 1
end
function Fight.flat(a: Vector3, b: Vector3): number
	return math.sqrt((a.X - b.X) ^ 2 + (a.Z - b.Z) ^ 2)
end

function Fight.new(X: any, Z: any, P: any): any
	local L, E, Kit = X.L, X.E, X.Kit
	local Npcs = L.Npcs
	local mid, there, inside, flat = P.mid, P.there, Fight.inside, Fight.flat
	local F: any = { inside = inside, flat = flat, runs = {}, serial = P.serial or 0 }

	function F.tell(d: any)
		for p, root in X.here do
			if root.Parent and flat(root.Position, mid) < P.tell then
				X.tell(p, { [P.key] = d })
			end
		end
	end
	function F.body(): (any, any)
		local m = Z.m
		local root = m and m.model and m.model.PrimaryPart
		if root and root.Parent and not m.removed and m.hum.Health > 0 then
			return m, root
		end
		return nil, nil
	end
	local body = F.body
	function F.attr(name: string, v: any)
		pcall(function()
			Z.m.model:SetAttribute(name, v)
		end)
	end
	function F.strike(p: any, share: number): boolean
		local m = body()
		local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
		if not m or not h or h.Health <= 0 then
			return false
		end
		return (L.strikePlayer(m, p, h.MaxHealth * share * (Z.hard or 1) * (if m.open then m.open.ease else 1)) or 0) > 0
	end
	function F.mark(shape: string, at: Vector3, o: any, after: number, share: number?): number
		F.serial += 1
		local id = 7100000 + F.serial
		local ground = V(at.X, mid.Y, at.Z)
		local msg: any = { fx = "telegraph", id = id, shape = shape, at = Kit.v3t(ground), time = after, source = "boss", radius = o.radius, length = o.length, width = o.width, angle = o.angle, inner = o.inner }
		if o.dir then
			msg.dir = { o.dir.X, 0, o.dir.Z }
		end
		for _, p in there() do
			E.send(p, msg)
		end
		-- (the other Hunters' own minds keep out of it too)
		pcall(function()
			table.insert(Npcs.MonsterAI.zones, { shape = if shape == "cone" or shape == "line" then shape else "circle", at = ground, r = if shape == "line" then o.width / 2 else o.radius, dir = o.dir, len = o.length or o.radius, angle = (o.angle or 90) / 2, untilT = os.clock() + after + 0.1 })
		end)
		local fight = Z.fight
		task.delay(after, function()
			local hit = false
			if share and Z.fight == fight and Z.state == "fight" and body() then
				for _, p in there() do
					local r = X.here[p]
					if r and not (o.once and o.once[p]) and inside(shape, ground, o, r.Position) and F.strike(p, share) then
						hit = true
						if o.once then
							o.once[p] = true
						end
					end
				end
			end
			for _, p in there() do
				E.send(p, { fx = "telegraphEnd", id = id, hit = hit, shape = shape, at = msg.at, dir = msg.dir, length = o.length, width = o.width, radius = o.radius, inner = o.inner, angle = o.angle })
			end
		end)
		return id
	end
	-- something in a while, if it is still this fight
	function F.later(after: number, f: () -> ())
		local fight = Z.fight
		task.delay(after, function()
			if Z.fight == fight and Z.state == "fight" and body() then
				f()
			end
		end)
	end

	function F.face(to: Vector3)
		local _, root = body()
		if root then
			local d = V(to.X - root.Position.X, 0, to.Z - root.Position.Z)
			if d.Magnitude > 1 then
				root.CFrame = CFrame.lookAt(root.Position, root.Position + d)
			end
		end
	end
	-- his feet on the ground at a place: he is made standing in it up to his middle, and he is tall
	function F.set(m: any, at: Vector3)
		pcall(function()
			local root = m.model.PrimaryPart
			m.model:PivotTo(root.CFrame.Rotation + V(at.X, mid.Y + (m.hum.HipHeight or 0) + root.Size.Y / 2 + 0.05, at.Z))
		end)
	end
	function F.go(to: Vector3, speed: number)
		local m = body()
		if m then
			m.hum.WalkSpeed = speed
			m.hum:MoveTo(V(to.X, mid.Y, to.Z))
		end
	end
	function F.stand()
		local _, root = body()
		if root then
			F.go(root.Position, 0)
		end
	end
	function F.near(): (any, number)
		local _, root = body()
		local best, bd = nil, 1e9
		if root then
			for _, p in there() do
				local d = flat(X.here[p].Position, root.Position)
				if d < bd then
					best, bd = p, d
				end
			end
		end
		return best, bd
	end
	function F.aim(): any
		local list = there()
		if #list == 0 then
			return nil
		end
		Z.turn = (Z.turn or 0) + 1
		return list[1 + Z.turn % #list]
	end

	-- ── he runs: whoever is beside him as he comes through is struck once ──
	function F.run(q: any)
		q.t0, q.struck, q.k = os.clock(), {}, -4
		q.pace = q.pace or P.run
		table.insert(F.runs, q)
	end
	-- (round the middle: `from` and `turn` are angles, sin is x and cos is z)
	function F.arc(q: any)
		q.length = math.abs(q.turn) * q.radius
		F.run(q)
	end
	local function along(q: any, at: Vector3): (number, number)
		if q.radius then
			local dx, dz = at.X - mid.X, at.Z - mid.Z
			local a = (math.atan2(dx, dz) - q.from) * (if q.turn > 0 then 1 else -1) % (math.pi * 2)
			-- (a little behind where he began is behind, not nearly once round)
			if a > math.pi * 2 - 0.12 then
				a -= math.pi * 2
			end
			return a * q.radius, math.abs(math.sqrt(dx * dx + dz * dz) - q.radius)
		end
		local dx, dz = at.X - q.from.X, at.Z - q.from.Z
		return dx * q.dir.X + dz * q.dir.Z, math.abs(-dx * q.dir.Z + dz * q.dir.X)
	end
	-- where a run is after so many studs, and which way it goes there
	local function where(q: any, far: number): (Vector3, Vector3)
		if q.radius then
			local s = if q.turn > 0 then 1 else -1
			local a = q.from + s * far / q.radius
			return mid + V(math.sin(a), 0, math.cos(a)) * q.radius, V(math.cos(a), 0, -math.sin(a)) * s
		end
		return q.from + q.dir * far, q.dir
	end
	F.where = where
	function F.stepRuns(now: number, met: (any, any) -> ())
		local keep = {}
		local runs = F.runs
		for _, q in runs do
			local gone = (now - q.t0) * q.pace
			local k = math.min(gone, q.length)
			local m = body()
			if not m then
				break
			end
			if not q.other then
				-- (a few studs ahead of himself: he never brakes before the end)
				F.go(if q.radius then (where(q, k + math.max(8, q.pace * 0.22))) else q.from + q.dir * (q.length + 6), q.pace)
			end
			for _, p in there() do
				local pr = X.here[p]
				local far, side = along(q, pr.Position)
				if not q.struck[p] and side <= q.width / 2 + 1 and far >= q.k - 6 and far <= k + 6 then
					q.struck[p] = true
					local w = L.walking[p]
					-- your own charge, at him, a moment ago
					if not q.other and w and now - (w.chargedAt or -99) < 1.1 then
						local _, dir = where(q, k)
						local v = pr.AssemblyLinearVelocity
						if v.X * dir.X + v.Z * dir.Z < 5 then
							met(p, q)
							return
						end
					end
					F.strike(p, q.share)
				end
			end
			if F.runs ~= runs then
				return
			end
			q.k = k
			if gone < q.length then
				table.insert(keep, q)
			elseif not q.other then
				F.stand()
				F.attr("Charging", nil)
			end
		end
		F.runs = keep
	end
	return F
end

return Fight
