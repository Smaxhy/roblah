--[[
	THE GUARDIANS OF THE ROUTE (BitLeveling, server): big old beasts that were built round a tool of the first quay. Each
	lives on one island and comes when somebody of its rank walks up to it; numbers and words are Hunter/SkyRules.GUARDS.

	Breakwater, on the Sluice: a turtle with a water gate on its back. It fights with its own six attacks (Hunter/SkyAttacks)
	like any boss, and there is a second way to end it: it rushes, and in the middle of its island lies the dry well. Stand so
	that the well is between you and it, and it runs into the rim: it lies open for a while and its gauge drops a notch.
	Three notches and it has seen for itself that the sea is gone.
	Snowquill, on Quill Pass: a skater of ice with four wings. Firs stand round the middle; when it comes flying and one stands
	between you and it, its needle sticks in the wood. Each fir holds once.

	The Loadbearer, at the very top: three parts with a task each, HunterLive/SkyLast.

		Guard.install(X) -> G
		G.wake(id, player?) -> error?      it comes now (the mod menu, tests)
		G.won(player, id, since) -> bool   did they beat it since then?
		G.of[id]                           { state = "still" | "come" | "fight", m, notch, ... }
]]
local Guard = {}
local V = Vector3.new

function Guard.install(X: any): any
	local L, S, E, Kit, Land, Rules = X.L, X.S, X.E, X.Kit, X.land, X.rules
	local Npcs = L.Npcs
	local Fight = require(script.Parent:WaitForChild("SteppeFight")) :: any
	local G: any = { of = {}, beaten = {} }

	local function new(id: string, D: any): any
		local I = Land.BY[D.isle]
		local mid = Land.world(I.x, I.y, I.z)
		local Z: any = { id = id, def = D, state = "still", ready = 0, by = {}, notch = 0, isle = I, mid = mid }
		local function there(): { any }
			local out = {}
			for p, root in X.here do
				if p.Parent and root.Parent and X.isle[p] == I.id and not (X.whale and X.whale.rides(p)) then
					local x, y, z = Land.of(root.Position)
					local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
					if hum and hum.Health > 0 and math.abs(y - I.y) < 70 and Land.within(I, x - I.x, z - I.z) > -6 then
						table.insert(out, p)
					end
				end
			end
			return out
		end
		Z.there = there
		local F = Fight.new(X, Z, { key = "guard", mid = mid, there = there, tell = 700, run = 60 })
		local body, flat = F.body, F.flat

		-- a place kept on the island, for a body this wide
		local function onIsle(at: Vector3, edge: number): Vector3
			for _ = 1, 30 do
				if Land.within(I, at.X - mid.X, at.Z - mid.Z) > edge then
					break
				end
				at = at:Lerp(mid, 0.08)
			end
			return V(at.X, mid.Y, at.Z)
		end

		-- (or posts all round: the first that still holds and has somebody behind it)
		local function posts(cast: any, from: Vector3, far: number): number?
			local best, which = nil, nil
			for i, q in D.posts do
				if not Z.used[i] then
					local dx, dz = mid.X + q[1] - from.X, mid.Z + q[2] - from.Z
					local along, side = dx * cast.dir.X + dz * cast.dir.Z, math.abs(-dx * cast.dir.Z + dz * cast.dir.X)
					if along > 0 and along < far and side < cast.a.wide / 2 + 3.5 and (not best or along < best) then
						local behind = false
						for _, p in there() do
							local r = X.here[p].Position
							local px, pz = r.X - from.X, r.Z - from.Z
							behind = behind or (px * cast.dir.X + pz * cast.dir.Z > along and math.abs(-px * cast.dir.Z + pz * cast.dir.X) < cast.a.wide)
						end
						if behind then
							best, which = along, i
						end
					end
				end
			end
			if best and which then
				Z.used[which] = true
				local stop = math.max(4, best - 8)
				task.delay(stop / 46 + 0.1, function()
					Z.hit(which)
				end)
				return stop
			end
			local keep = far
			while keep > 12 and Land.within(I, from.X + cast.dir.X * keep - mid.X, from.Z + cast.dir.Z * keep - mid.Z) < 12 do
				keep -= 4
			end
			return keep
		end

		-- the rush, and what stands in its way: how far it gets
		local function rush(cast: any, from: Vector3, far: number): number?
			if Z.state ~= "fight" then
				return nil
			end
			if D.posts then
				return posts(cast, from, far)
			end
			local d = V(mid.X - from.X, 0, mid.Z - from.Z)
			local along = d.X * cast.dir.X + d.Z * cast.dir.Z
			local side = math.abs(-d.X * cast.dir.Z + d.Z * cast.dir.X)
			if along < 0 or along > far + D.well or side > D.well * 0.8 then
				-- (and never over the edge)
				local keep = far
				while keep > 12 and Land.within(I, from.X + cast.dir.X * keep - mid.X, from.Z + cast.dir.Z * keep - mid.Z) < 12 do
					keep -= 4
				end
				return keep
			end
			local stop = math.max(4, along - D.well - 9)
			task.delay(stop / 46 + 0.1, function()
				Z.hit()
			end)
			return stop
		end
		-- (which posts still hold, for those who see it)
		local function tellPosts()
			if D.posts then
				local list = {}
				for i, q in D.posts do
					list[i] = { at = Kit.v3t(V(mid.X + q[1], mid.Y, mid.Z + q[2])), used = Z.used[i] == true }
				end
				F.tell({ posts = list })
			end
		end
		Z.tellPosts = tellPosts
		function Z.hit(_which: number?)
			local m, root = body()
			if not m or Z.state ~= "fight" then
				return
			end
			local now = os.clock()
			Z.notch += 1
			F.attr("Notch", Z.notch)
			L.fx("stagger", { at = Kit.v3t(root.Position) })
			F.tell({ notch = Z.notch, need = D.notches, at = Kit.v3t(root.Position) })
			if Z.notch >= D.notches then
				for _, p in there() do
					X.toast(p, D.empty)
				end
				Z.done = true
				m.hum.Health = 0
				return
			end
			m.hum.Health = math.max(1, m.hum.Health - m.hum.MaxHealth * D.dent)
			m.exposedUntil, m.exposeMult = now + D.open, math.max(m.exposeMult or 1, 1.5)
			m.busyUntil = now + D.open
			for _, p in there() do
				X.say(p, "NOW!", string.format("%s (%d/%d)", D.stuck, Z.notch, D.notches), true)
			end
			tellPosts()
		end

		-- its body, on its feet at a place
		-- somebody is beaten: the wind sets them down on the same island, where the road comes in, and it catches its
		-- breath (never more than its part began with). It was the region's quay, half a mile off, and nobody said why
		function Z.down(q: any, hum: any): boolean
			local m, root = Z.m, X.here[q]
			if not m or not root or X.isle[q] ~= I.id or Z.done then
				return X.fell(q, hum)
			end
			local far, best = nil, -1
			local mr = m.root or m.model.PrimaryPart
			local mx, mz = I.x, I.z
			if mr then
				local x, _, z = Land.of(mr.Position)
				mx, mz = x, z
			end
			for _, e in Land.lanes(I) do
				local d = math.sqrt(e.x * e.x + e.z * e.z)
				local k = math.max(0, d - 26) / math.max(1, d)
				local x, z = e.x * k, e.z * k
				local off = math.sqrt((I.x + x - mx) ^ 2 + (I.z + z - mz) ^ 2)
				if off > best and Land.within(I, x, z) > 8 then
					far, best = { x, z }, off
				end
			end
			-- (on a big island not all the way back at its gate: near enough to be in it again in a few steps)
			local near = X.rules.FALL.near
			if far and best > near then
				local x, z = mx + (I.x + far[1] - mx) * near / best - I.x, mz + (I.z + far[2] - mz) * near / best - I.z
				if Land.within(I, x, z) > 8 then
					far = { x, z }
				end
			end
			if not far or not X.put(q, I.id, far[1], far[2], Land.world(mx, I.y, mz)) then
				return X.fell(q, hum)
			end
			hum.Health = math.max(1, hum.MaxHealth * X.rules.FALL.keep)
			X.safeFor(q, X.rules.FALL.safe)
			local alone = true
			for p in X.here do
				alone = alone and (p == q or X.isle[p] ~= I.id)
			end
			local mh = m.hum or m.model:FindFirstChildOfClass("Humanoid")
			if alone and mh and mh.Health > 0 then
				local top = 1
				for _, f in D.parts or {} do
					top = if mh.Health / mh.MaxHealth <= f + 0.001 then f else top
				end
				mh.Health = math.min(mh.MaxHealth * top, mh.Health + mh.MaxHealth * X.rules.FALL.breath)
			end
			X.say(q, "GET UP!", string.format("%s knocked you down: %s", D.name, if alone then "it's catching its breath." else "the others need you."))
			return true
		end
		function Z.make(at: Vector3): any
			local ev: any = { id = "sky_" .. id, rank = D.rank, monsters = {}, scores = {} }
			return Kit.boss(L, { trackMonster = function() end, ownIncident = E.ownIncident }, ev, D.kind, at + V(0, 5, 0), {
				rank = D.rank, scale = D.scale or 1, hp = 1, dmg = 1, name = D.name, title = D.title,
				take = function(_, life: any): number
					if Z.state ~= "fight" then
						return 0
					end
					for q in X.here do
						local s = S.sessions[q]
						if s and L.lifeOf(s) == life then
							Z.by[q] = (Z.by[q] or 0) + 1
						end
					end
					return 1
				end,
			})
		end

		function Z.wake(p: any?): string?
			if Z.state ~= "still" then
				return D.name .. " is here already."
			end
			X.ground.need(I.x, I.z, os.clock())
			local who = there()
			if p and #who == 0 then
				table.insert(who, p)
			end
			local root = who[1] and X.here[who[1]]
			local d = if root then V(mid.X - root.Position.X, 0, mid.Z - root.Position.Z) else V(1, 0, 0)
			-- (it gets up on the other side of the well)
			local at = onIsle(mid + (if d.Magnitude > 4 then d.Unit else V(1, 0, 0)) * D.stands, 26)
			local m = Z.asleep or Z.make(at)
			if Z.asleep then
				-- (it has sat there the whole time: it gets up where it is)
				Z.asleep, at = nil, mid
				pcall(function()
					m.model:SetAttribute("Boss", true)
				end)
			end
			if not m then
				return "It didn't come. Try again."
			end
			m.sky = Z
			m.onLethal = function(_, q: any, hum: any): boolean
				return Z.down(q, hum)
			end
			m.onRush = rush
			m.home = at
			m.leash = { center = mid, size = Vector2.new(I.r * 1.6, I.r * 1.6) }
			m.only = function(kind: string, q: any): boolean
				local r = kind == "player" and X.here[q]
				return r ~= nil and r ~= false and r.Parent ~= nil and X.isle[q] == I.id
			end
			F.set(m, at)
			Kit.fit(L, m, { rank = D.rank, near = who })
			Z.m, Z.by, Z.notch, Z.done, Z.fight, Z.used = m, {}, 0, nil, (Z.fight or 0) + 1, {}
			if Z.more then
				Z.more.begin(m)
			end
			-- (the first time in a life its own film, after that the short one)
			local first = false
			for _, q in who do
				local _, life = X.sessionOf(q)
				if life and life.flags and not life.flags["sky_met_" .. id] then
					life.flags["sky_met_" .. id] = true
					first = true
				end
			end
			local long = if first and D.film then D.filmTime else D.scene
			Z.state, Z.fightAt, Z.seen = "come", os.clock() + long + 0.3, os.clock()
			m.busyUntil = os.clock() + long + 0.8
			if root then
				F.face(root.Position)
			end
			F.tell({ come = id, at = Kit.v3t(at), body = m.model, long = first and D.film ~= nil })
			for _, q in who do
				X.safeFor(q, long + 1.2)
				if first and D.film then
					X.tell(q, { film = D.film, body = m.model })
				end
			end
			if not (first and D.film) then
				pcall(function()
					local cf, size = m.model:GetBoundingBox()
					E.cine(who, { kind = "worldBoss", island = Land.ID, title = string.upper(D.name), sub = D.title, rank = D.rank, hold = D.scene, scale = 1, body = m.model, at = Kit.v3t(m.model.PrimaryPart.Position), center = Kit.v3t(cf.Position), extent = Kit.v3t(size) })
				end)
			end
			return nil
		end

		local function over(won: boolean)
			local m = Z.m
			local at = mid
			pcall(function()
				at = m.model.PrimaryPart.Position
			end)
			Z.state, Z.m = "still", nil
			Z.fight += 1
			Z.ready = os.clock() + (if won then D.calm else D.soon)
			if Z.more then
				Z.more.over(won)
			end
			F.tell({ gone = id, won = won, at = Kit.v3t(V(at.X, mid.Y, at.Z)) })
			if not won then
				if m then
					pcall(Npcs.removeMonster, m)
				end
				return
			end
			if m and Z.more and Z.more.keep(m) then
				-- (it didn't die: it sits there, and stays)
			else
				L.fx("kill", { at = Kit.v3t(at), rank = D.rank, kind = m.kind, boss = true })
				task.delay(2.4, function()
					pcall(Npcs.removeMonster, m)
				end)
			end
			G.beaten[id] = G.beaten[id] or {}
			-- (whoever drew it into the well fought it too)
			if Z.done then
				for _, p in there() do
					Z.by[p] = Z.by[p] or 1
				end
			end
			for p in Z.by do
				if p.Parent and X.here[p] then
					G.beaten[id][p] = os.clock()
					local worth = X.worth(p, "guard_" .. id)
					local pay = if worth == 1 then D.first else D.again
					X.play.pay(p, { region = I.region, money = pay.money, xp = pay.xp, shards = pay.shards, title = D.down, text = D.after, key = "guard", level = "headline", log = D.log })
				end
			end
		end
		Z.over = over

		function Z.step(now: number)
			if Z.state == "still" then
				if Z.more then
					Z.more.sleep(now)
				end
				if now < Z.ready then
					return
				end
				for _, p in there() do
					if flat(X.here[p].Position, mid) < D.near and X.rank(p) >= D.rank and (not Z.more or Z.more.wants(p)) then
						Z.wake(p)
						return
					end
				end
				return
			end
			local m, root = body()
			if not m then
				over(Z.state == "fight" and Z.m ~= nil and Z.m.hum.Health <= 0)
				return
			end
			if #there() > 0 or Z.state == "rest" then
				Z.seen = now
			elseif now - Z.seen > D.alone then
				over(false)
				return
			end
			if Z.state == "come" then
				if now >= Z.fightAt then
					Z.state = "fight"
					F.tell({ fight = id })
					tellPosts()
					if Z.more then
						Z.more.start()
					elseif D.head then
						-- (how it goes, once it has the stage: the top-right row says it too, but nobody reads there now)
						task.delay(1.2, function()
							for _, p in if Z.state == "fight" then there() else {} do
								X.say(p, D.head, D.how)
							end
						end)
					end
				end
				return
			end
			if Z.more and Z.more.step(now, m, root) then
				return
			end
			local x, y, z = Land.of(root.Position)
			if y < I.y - 14 or Land.within(I, x - I.x, z - I.z) < 2 then
				F.set(m, onIsle(root.Position, 22))
			end
		end
		if D.parts then
			Z.more = (require(script.Parent:WaitForChild("SkyLast")) :: any).install(X, Z, F)
		end
		return Z
	end

	for id, D in Rules.GUARDS do
		G.of[id] = new(id, D)
	end
	function G.wake(id: string, p: any?): string?
		local Z = G.of[id]
		return if Z then Z.wake(p) else "Nobody of that name."
	end
	function G.won(p: any, id: string, since: number): boolean
		local t = G.beaten[id] and G.beaten[id][p]
		return t ~= nil and t >= since
	end
	function G.step(now: number)
		for _, Z in G.of do
			Z.step(now)
		end
	end
	function G.left(p: any)
		for _, list in G.beaten do
			list[p] = nil
		end
	end
	function G.view(p: any, out: any): boolean
		for _, Z in G.of do
			if Z.state ~= "still" and X.isle[p] == Z.isle.id then
				out.title, out.sub = Z.def.name, Z.def.title
				out.objective = if Z.state == "come" then Z.def.rises else Z.def.how
				if Z.state == "fight" then
					out.at = nil
					out.progress = { have = Z.notch, need = Z.def.notches, label = Z.def.unit }
				end
				if Z.more and Z.state ~= "come" then
					out.at = nil
					Z.more.view(out)
				end
				return true
			end
		end
		return false
	end
	function G.menu(p: any, to: any): (boolean, string?, string?)
		-- ("loadbearer3": its third part at once)
		local id, part = string.match(tostring(to), "^(%a+)(%d?)$")
		local Z = G.of[id or to]
		if not Z then
			return false
		end
		part = tonumber(part)
		if part and Z.more and Z.state == "still" then
			Z.more.from(part)
		end
		X.put(p, Z.isle.id, Z.def.from[1], Z.def.from[2], Z.mid)
		Z.ready = 0
		if Z.state == "still" then
			return true, Z.wake(p), Z.def.name .. " gets up."
		end
		return true, nil, Z.def.name .. " is here."
	end
	return G
end

return Guard
