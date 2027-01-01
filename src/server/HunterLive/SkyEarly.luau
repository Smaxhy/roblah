--[[
	KESSA'S ROUND (BitLeveling, server; beside SkyDeeds, which hands over the steps it does not know itself): what an E-rank
	does on the ten islands of Downnest between the first quest and the next stair. Places, words and numbers are
	Hunter/SkyRules.EARLY's; client/SkyEarly draws it.

	  hunt    end what lives on that island, so many of them
	  gather  loose flags in the air: over the stones, where a leap goes through them, and over an island
	  race    rings from the quay to a bell. The clock runs from the first ring; a missed ring costs time, the bell ends it.
	          Any time will do; a good one pays more
	  old     the big old one of the region gets up when somebody with this step comes to its island. One a server, and
	          whoever struck it has done it
	  show    stand still at a place for a moment, and look

		Early.install(X, D)     D is SkyDeeds' own: D.more[go] = { begin, point, tick }
		D.old                   the big old one: { m?, by }
]]
local Early = {}
local V = Vector3.new

function Early.install(X: any, D: any)
	local Land, Kit, L, S = X.land, X.Kit, X.L, X.S
	local Npcs = L.Npcs
	local function place(id: string, x: number, z: number, up: number?): Vector3
		local I = Land.BY[id]
		return Land.world(I.x + x, I.y + (up or 0), I.z + z)
	end
	-- the middle of a leap on the road to an island: gap n is the one before its n-th stone, as you come from the hub
	function D.leap(isle: string, n: number): Vector3?
		for _, R in Land.ROADS do
			if (R.to == isle or R.from == isle) and Land.REGIONS[Land.BY[isle].region].hub == (if R.to == isle then R.from else R.to) then
				local steps = Land.steps(R)
				local k = if R.to == isle then n else #steps - n
				local a, b = steps[k], steps[k + 1]
				if a and b then
					local far = V(b.X - a.X, 0, b.Z - a.Z).Magnitude
					-- (as high as a leap goes: client/SkyLeap.path)
					return Land.ORIGIN + (a + b) / 2 + V(0, 9 + far * 0.1 + 3, 0)
				end
			end
		end
		return nil
	end
	-- a step's places in the air: { "leap", isle, n } or { x, z, up }, on its island
	function D.spots(s: any): { Vector3 }
		if not s.spots then
			s.spots = {}
			for _, q in s.at do
				table.insert(s.spots, if q[1] == "leap" then D.leap(q[2], q[3]) or place(q[2], 0, 0, 8) else place(s.isle, q[1], q[2], q[3] or 5))
			end
		end
		return s.spots
	end
	local function flat3(list: { Vector3 }): { any }
		local out = {}
		for i, p in list do
			out[i] = Kit.v3t(p)
		end
		return out
	end

	-- ── hunt ──
	local hunt: any = {}
	D.more.hunt = hunt
	function hunt.begin(_, s: any, a: any)
		a.n, a.need = 0, s.need
	end
	function hunt.point(_, s: any, _a: any): (Vector3?, string?, string?)
		-- (the light stands over the nearest of them, while there is one)
		local nest = X.play.nests[s.isle]
		local m = nest and nest.up and nest.list[1]
		local root = m and m.model and m.model.PrimaryPart
		return if root then root.Position - V(0, 3, 0) else place(s.isle, 0, 0), s.name, s.isle
	end
	function hunt.tick(p: any, _root: any, s: any, a: any, now: number): boolean
		if a.n >= a.need then
			return true
		end
		local nest = X.play.nests[s.isle]
		if nest and not nest.up and X.isle[p] == s.isle and (nest.back or 0) > now + 4 then
			nest.back = now + 4 -- (somebody was here just before, or these were the first three: nobody waits a minute for more)
			if a.n > 0 then
				X.say(p, "THREE MORE", "There are more of them!")
			end
		end
		if now > (a.lookAt or 0) then
			a.lookAt = now + 1
			X.play.point(p)
		end
		return false
	end
	do
		local hooks = S.HunterLive and S.HunterLive.killHooks
		if hooks then
			table.insert(hooks, function(m: any, life: any)
				local nest = m.sky
				local id = nest and nest.isle and nest.isle.id
				for p, a in D.at do
					local session = X.here[p] and S.sessions[p]
					if session and L.lifeOf(session) == life then
						if a.s.go == "hunt" and a.s.isle == id then
							a.n += 1
						elseif a.s.go == "old" and D.old and D.old.m == m then
							D.old.by[p] = true
						end
					end
				end
			end)
		end
	end

	-- ── gather ──
	local gather: any = { wide = true }
	D.more.gather = gather
	function gather.begin(_, s: any, a: any)
		a.got, a.n, a.need = {}, 0, #s.at
	end
	local function flags(p: any, s: any, a: any)
		local left = {}
		for i in s.at do
			left[i] = not a.got[i]
		end
		X.tell(p, { deed = "gather", spots = flat3(D.spots(s)), left = left })
	end
	function gather.point(p: any, s: any, a: any): (Vector3?, string?, string?)
		-- (the nearest that is left; on the way there, the first)
		local root, best, at = X.here[p], 1e9, nil
		for i, q in D.spots(s) do
			if not a.got[i] then
				local d = if root then (root.Position - q).Magnitude else i
				if d < best then
					best, at = d, q
				end
			end
		end
		if X.isle[p] ~= s.isle or not at then
			return place(s.isle, 0, 0), s.name, s.isle
		end
		return V(at.X, Land.ORIGIN.Y + Land.BY[s.isle].y, at.Z), s.name, s.isle
	end
	function gather.tick(p: any, root: any, s: any, a: any, now: number): boolean
		if not a.told then
			a.told = true
			flags(p, s, a)
		end
		for i, q in D.spots(s) do
			if not a.got[i] and (root.Position - q).Magnitude < s.r then
				a.got[i] = true
				a.n += 1
				X.tell(p, { deed = "flag", i = i, at = Kit.v3t(q), n = a.n, need = a.need })
				X.play.point(p)
			end
		end
		if a.n < a.need and now > (a.lookAt or 0) then
			a.lookAt = now + 1.5
			X.play.point(p)
		end
		return a.n >= a.need
	end

	-- ── race ──
	local race: any = { wide = true }
	D.more.race = race
	function race.begin(_, _, a: any)
		a.k, a.missed = 1, 0
	end
	local function rings(p: any, s: any, a: any, extra: any?)
		local d: any = extra or {}
		d.deed, d.spots, d.k = "race", flat3(D.spots(s)), a.k
		d.took = if a.t0 then os.clock() - a.t0 else nil
		X.tell(p, d)
	end
	function race.point(_, s: any, a: any): (Vector3?, string?, string?)
		if a.k == 1 then
			local at = D.spots(s)[1]
			-- (the first ring stands on the quay)
			return V(at.X, Land.ORIGIN.Y + Land.BY[s.from].y, at.Z), "The first ring", s.from
		end
		local q = s.at[#s.at]
		return place(s.isle, q[1], q[2]), s.name, s.isle
	end
	function race.tick(p: any, root: any, s: any, a: any, now: number): boolean
		local list = D.spots(s)
		if not a.told then
			a.told = true
			rings(p, s, a)
		end
		if a.t0 and now - a.t0 > s.most then
			-- (somebody who went another way: the rings wait at the start again)
			a.k, a.missed, a.t0 = 1, 0, nil
			rings(p, s, a)
			X.play.point(p)
			X.how(p, "The rings wait at the quay again.")
			return false
		end
		-- (a ring further on counts too, and each one left out costs)
		for i = a.k, math.min(#list, a.k + (if a.k == 1 then 0 else 3)) do
			local r = if i == #list then s.r + 4 else s.r
			if (root.Position - list[i]).Magnitude < r then
				if i == 1 then
					a.t0 = now
				end
				a.missed += i - a.k
				a.k = i + 1
				X.tell(p, { deed = "ring1", i = i, at = Kit.v3t(list[i]), n = i, need = #list })
				if i == #list then
					local took = now - a.t0 + a.missed * s.miss
					a.time = took
					local f = X.play.flags(p)
					local best = f and tonumber(f.sky_run)
					if f and (not best or took < best) then
						f.sky_run = math.floor(took * 10 + 0.5) / 10
					end
					a.pay = if took <= s.gold then 1.5 elseif took <= s.silver then 1.2 else 1
					X.toast(p, string.format("%.1f seconds. %s", took, if took <= s.gold then "Nobody on the quay is faster!" elseif took <= s.silver then "That was quick." else "The bell heard you."))
					return true
				end
				rings(p, s, a)
				X.play.point(p)
				break
			end
		end
		return false
	end

	-- ── old: the big one ──
	local old: any = { by = {} }
	D.old = old
	local O: any = {}
	D.more.old = O
	function O.begin() end
	function O.point(p: any, s: any, _: any): (Vector3?, string?, string?)
		local root = old.m and old.m.model and old.m.model.PrimaryPart
		if root and X.isle[p] == s.isle then
			return V(root.Position.X, Land.ORIGIN.Y + Land.BY[s.isle].y, root.Position.Z), s.name, s.isle
		end
		return place(s.isle, 0, 0), s.name, s.isle
	end
	local function send()
		if old.m then
			pcall(Npcs.removeMonster, old.m)
			old.m = nil
		end
	end
	local function getUp(p: any, root: any, s: any)
		local x, _, z = Land.of(root.Position)
		local I = Land.BY[s.isle]
		-- (on the other side of the island from whoever came)
		local dx, dz = I.x - x, I.z - z
		local d = math.max(1, math.sqrt(dx * dx + dz * dz))
		local at = place(s.isle, dx / d * 26, dz / d * 26, 3)
		local m = Kit.boss(L, { trackMonster = function() end, ownIncident = X.E.ownIncident }, { id = "sky_old", rank = 1, monsters = {}, scores = {} }, s.kind, at, {
			rank = 1, scale = s.scale, hp = s.hp, dmg = s.dmg, name = s.name, title = s.title,
		})
		if not m then
			return
		end
		old.m, old.by, old.isle, old.alone = m, {}, I, nil
		m.home = at
		m.leash = { center = place(s.isle, 0, 0), size = Vector2.new(I.r * 1.5, I.r * 1.5) }
		m.onLethal = function(_, q: any, hum: any): boolean
			return X.beaten(q, hum, s.isle, m.model.PrimaryPart and m.model.PrimaryPart.Position, s.name)
		end
		m.only = function(kind: string, who: any): boolean
			local r = kind == "player" and X.here[who]
			return r ~= nil and r ~= false and r.Parent ~= nil and X.isle[who] == s.isle
		end
		for q in X.here do
			if X.isle[q] == s.isle then
				X.tell(q, { deed = "wakes", at = Kit.v3t(at) })
			end
		end
	end
	function O.tick(p: any, root: any, s: any, a: any, now: number): boolean
		if old.by[p] then
			old.by[p] = nil
			return true
		end
		if not old.m and now > (old.back or 0) and X.isle[p] == s.isle and X.ground.stands(s.isle) then
			local x, _, z = Land.of(root.Position)
			local I = Land.BY[s.isle]
			if Land.within(I, x - I.x, z - I.z) > 12 then
				old.back = now + 3
				getUp(p, root, s)
				a.up = true
			end
		end
		if now > (a.lookAt or 0) then
			a.lookAt = now + 1
			X.play.point(p)
		end
		return false
	end
	-- (once a second, whoever has the step or not: a beaten one is taken away, and one nobody is near any more)
	function D.oldStep(now: number)
		local m = old.m
		if not m then
			return
		end
		local root = m.model and m.model.PrimaryPart
		if m.removed or m.hum.Health <= 0 or not root or not root.Parent then
			-- (everybody on the island who has the step and was in it)
			old.m, old.back = nil, now + 6
			if root and root.Parent and not m.removed then
				L.fx("kill", { at = Kit.v3t(root.Position), rank = m.rank, kind = m.kind })
				task.delay(0.9, function()
					pcall(Npcs.removeMonster, m)
				end)
			end
			return
		end
		local I = old.isle
		local x, y, z = Land.of(root.Position)
		if y < I.y - 12 or Land.within(I, x - I.x, z - I.z) < -1 then
			pcall(function()
				m.model:PivotTo(CFrame.new(m.home + V(0, 1, 0)))
				root.AssemblyLinearVelocity = Vector3.zero
			end)
		end
		local any = false
		for p in X.here do
			any = any or X.isle[p] == I.id
		end
		if any then
			old.alone = nil
		else
			old.alone = old.alone or now
			if now - old.alone > 12 then
				send()
			end
		end
	end

	-- ── how to get over there: said at the edge, to whoever has never leapt in this life ──
	local saidAt: { [any]: number } = {}
	function D.hints(now: number)
		for p, root in X.here do
			local f = X.play.flags(p)
			local id = X.isle[p]
			local ch = p.Character
			if f and not f.sky_leapt and ch and id and not X.flies(S.sessions[p]) then
				local I = Land.BY[id]
				local x, y, z = Land.of(root.Position)
				local s = X.stood[p]
				if s and Land.stone(s.at.X, s.at.Y, s.at.Z) then
					f.sky_leapt = true -- (they stand on a stone: they know)
				elseif now > (saidAt[p] or 0) and math.abs(y - I.y) < 12 and X.play.goal[p] and X.play.goal[p].isle ~= id then
					for _, e in Land.lanes(I) do
						if (x - I.x - e.x) ^ 2 + (z - I.z - e.z) ^ 2 < 26 * 26 then
							saidAt[p] = now + 14
							if ch:GetAttribute("Mounted") then
								X.how(p, "Ride at the first stone and keep jump held. Your beast leaps from stone to stone.", "HOLD JUMP")
							else
								X.how(p, "It's too far on foot. V calls it, or the MOUNT button.", "GET ON YOUR BEAST")
							end
							break
						end
					end
				end
			end
		end
		for p in saidAt do
			if not X.here[p] then
				saidAt[p] = nil
			end
		end
	end

	-- ── show ──
	local show: any = {}
	D.more.show = show
	function show.begin() end
	function show.point(_, s: any, _: any): (Vector3?, string?, string?)
		return place(s.isle, s.at[1][1], s.at[1][2]), s.name, s.isle
	end
	function show.tick(p: any, root: any, s: any, a: any, now: number): boolean
		if a.till then
			return now >= a.till
		end
		if Kit.flat(root.Position, place(s.isle, s.at[1][1], s.at[1][2])) < 13 and X.isle[p] == s.isle then
			a.till = now + s.hold
			X.safeFor(p, s.hold + 2)
			X.tell(p, { film = "stair", at = Kit.v3t(place(s.isle, s.at[1][1], s.at[1][2])) })
		end
		return false
	end
end

return Early
