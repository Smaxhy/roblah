--[[
	THE STORM WALL OF THE HOLLOW STEPPE (BitLeveling, server). Numbers and words: Hunter/SteppeRules.STORM; how it
	looks: client/SteppeStormView.

	It is one straight front that walks out of the west over the whole land and has a back too. Where it stands is a
	matter of the clock alone (Storm.front), so every client draws the same wall without being told again. While you are
	in it: lightning strikes the ground ahead of you (a mark first, always), what it hits can lie there as storm glass,
	a few things hunt in it, and somewhere in the middle its heart goes along with it, as fast as it: whoever rides
	beside the heart for a while breaks it. Nobody dies in it; the camp's wind stones keep it off the camp.

		Storm.install(X) -> W
		W.start(soon?)        one comes (soon: its front is at the land in that many seconds)
		W.front(now) -> x?    where its front is now (nil: none)
		W.inside(x, z, now)   is this place in it?
		W.step(now, dt)  W.idle(now)  W.left(p)  W.view(p, card)
]]
local Storm = {}
local V = Vector3.new

function Storm.install(X: any): any
	local Land, Kit, E, L, S = X.land, X.Kit, X.E, X.L, X.S
	local D = X.rules.STORM
	local Npcs = S.HunterLive.npcs
	local rng = Random.new()
	local W: any = { serial = 0, glass = {}, foes = {}, by = {}, nextAt = nil, state = "calm" }

	local function flat(at: Vector3, x: number, z: number): number
		local ax, az = Land.of(at)
		return math.sqrt((ax - x) ^ 2 + (az - z) ^ 2)
	end
	local function alive(p: any): any
		local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
		return if h and h.Health > 0 then h else nil
	end
	-- the clock the clients have too
	local function clock(): number
		local ok, t = pcall(function()
			return game:GetService("Workspace"):GetServerTimeNow()
		end)
		return if ok and type(t) == "number" then t else os.clock()
	end
	local function everybody(d: any)
		for p in X.here do
			X.tell(p, { storm = d })
		end
	end

	function W.front(now: number): number?
		return if W.t0 then D.from + (now - W.t0) * D.speed else nil
	end
	function W.inside(x: number, z: number, now: number): boolean
		local f = W.front(now)
		if not f or x > f or x < f - D.deep or math.abs(z) > D.half then
			return false
		end
		return math.sqrt((x - Land.CAMP.x) ^ 2 + (z - Land.CAMP.z) ^ 2) > Land.CAMP.r + D.shelter
	end
	-- what somebody who comes now has to know about it
	function W.word(now: number): any?
		return if W.t0 then { t0 = clock() - (now - W.t0), z = W.heart and W.heart.z or 0 } else nil
	end
	local function clear()
		for _, m in W.foes do
			pcall(Npcs.removeMonster, m)
		end
		W.foes, W.glass, W.by, W.heart = {}, {}, {}, nil
	end
	function W.start(soon: number?): boolean
		if W.t0 then
			return false
		end
		clear()
		local now = os.clock()
		W.t0 = now + (soon or D.told)
		W.state, W.said = "come", nil
		W.packs, W.packAt = 0, 0
		W.heart = { z = (rng:NextNumber() * 2 - 1) * 900, x = 0, by = {} }
		everybody(W.word(now))
		for p in X.here do
			X.toast(p, "A storm wall is coming out of the west. Ride ahead of it, or into it.")
		end
		return true
	end
	local function stop(now: number)
		clear()
		W.t0, W.state = nil, "calm"
		W.nextAt = now + D.every
		everybody({ over = true })
	end

	-- ── what it carries ──
	local function put(x: number, z: number, now: number)
		local n = 0
		for _ in W.glass do
			n += 1
		end
		if n >= D.glass.most or not Land.solid(x, z) or Land.inside(x, z) < 8 then
			return
		end
		W.serial += 1
		local id = W.serial
		W.glass[id] = { x = x, z = z, till = now + D.glass.seconds }
		everybody({ glass = id, at = { x, z }, secs = D.glass.seconds })
	end
	W.put = put
	-- (the first ones of a day pay in full, after that a share)
	local function take(p: any, id: number)
		local G = D.glass
		W.glass[id] = nil
		everybody({ took = id, who = p.UserId })
		local b, day = X.book(p), X.today()
		if b[Land.ID .. "_glassday"] ~= day then
			b[Land.ID .. "_glassday"], b[Land.ID .. "_glass"] = day, 0
		end
		local n = (tonumber(b[Land.ID .. "_glass"]) or 0) + 1
		b[Land.ID .. "_glass"] = n
		local worth = if n <= G.full then 1 else X.rules.AGAIN
		local q = W.by[p] or { n = 0, money = 0 }
		W.by[p] = q
		q.n += 1
		q.money += X.pay(p, { money = G.pay * worth, xp = G.xp * worth })
	end
	local function stepGlass(now: number)
		for id, g in W.glass do
			if now > g.till then
				W.glass[id] = nil
				continue
			end
			for p, root in X.here do
				if root.Parent and alive(p) and flat(root.Position, g.x, g.z) <= D.glass.reach then
					local _, _, y = Land.of(root.Position)
					if y - (Land.y(g.x, g.z)) < 22 then
						take(p, id)
						break
					end
				end
			end
		end
	end

	-- ── the lightning: marked, then there ──
	local function hurt(p: any, share: number): boolean
		local h = alive(p)
		if not h then
			return false
		end
		local amount = h.MaxHealth * share
		local w = L.walking[p]
		if w and (w.invulnUntil or 0) > os.clock() then
			return false
		end
		if amount >= h.Health then
			X.fell(p, h)
			X.toast(p, "The storm threw you out. You are safe here.")
			return true
		end
		return (L.strikePlayer(nil, p, amount) or 0) > 0
	end
	function W.bolt(x: number, z: number)
		local B = D.bolt
		W.serial += 1
		local id = 7300000 + W.serial
		local at = Land.at(x, z, 0.3)
		local to = X.near(at, 420)
		for _, p in to do
			E.send(p, { fx = "telegraph", id = id, shape = "circle", at = Kit.v3t(at), time = B.after, source = "boss", radius = B.r })
		end
		task.delay(B.after, function()
			local hit = false
			for p, root in X.here do
				if root.Parent and flat(root.Position, x, z) <= B.r + 1 then
					local _, _, y = Land.of(root.Position)
					if y - (Land.y(x, z)) < 40 and hurt(p, B.share) then
						hit = true
					end
				end
			end
			for _, p in to do
				if p.Parent then
					E.send(p, { fx = "telegraphEnd", id = id, hit = hit, shape = "circle", at = Kit.v3t(at), radius = B.r })
				end
			end
			for _, p in to do
				if X.here[p] then
					X.tell(p, { storm = { bolt = { x, z } } })
				end
			end
			if W.t0 and rng:NextNumber() < D.glass.chance then
				put(x, z, os.clock())
			end
		end)
	end

	-- ── what hunts in it ──
	local function spare(_: any, p: any, hum: any): boolean
		return X.fell(p, hum)
	end
	local function hunt(p: any, root: any)
		local K = D.pack
		W.packs += 1
		local x, z = Land.of(root.Position)
		local v = root.AssemblyLinearVelocity
		local a = if v.Magnitude > 8 then math.atan2(v.Z, v.X) else rng:NextNumber() * 6.28
		W.incident = W.incident or E.ownIncident()
		local kind = K.kinds[1 + (W.packs - 1) % #K.kinds]
		for i = 1, K.n do
			local t = a + (i - 2) * 0.5
			local gx, gz = Land.ashore(x + math.cos(t) * 90, z + math.sin(t) * 90, 6)
			local ok, m = pcall(Npcs.spawnMonster, K.rank, Land.at(gx, gz, 4), W.incident, kind, true)
			if ok and m then
				m.steppe = W
				m.onLethal = spare
				m.home = Land.at(gx, gz, 0)
				m.def.speed = math.max(m.def.speed or 16, 32)
				m.baseSpeed, m.hum.WalkSpeed = m.def.speed, m.def.speed
				m.def.aggro = math.max(m.def.aggro or 90, 170)
				table.insert(W.foes, m)
			end
		end
	end
	local function stepFoes(now: number)
		for i = #W.foes, 1, -1 do
			local m = W.foes[i]
			local r = m.model and m.model.PrimaryPart
			if m.removed or not r or not r.Parent or m.hum.Health <= 0 then
				table.remove(W.foes, i)
				if r and r.Parent and not m.removed then
					local at = r.Position
					L.fx("kill", { at = { at.X, at.Y, at.Z }, rank = m.rank, kind = m.kind })
					local gx, gz = Land.of(at)
					put(gx, gz, now)
					task.delay(0.6, function()
						pcall(Npcs.removeMonster, m)
					end)
				end
				continue
			end
			-- (they live in it: whom it leaves behind is gone with it)
			local x, z, y = Land.of(r.Position)
			local f = W.front(now)
			if y < Land.FALL + 60 or not f or x < f - D.deep - 120 then
				table.remove(W.foes, i)
				pcall(Npcs.removeMonster, m)
			end
		end
	end

	-- ── its heart ──
	-- it floats in the middle of the storm and goes with it, a little from side to side
	function W.heartAt(now: number): (number?, number?)
		local f = W.front(now)
		local h = W.heart
		if not f or not h then
			return nil, nil
		end
		return f - D.deep * 0.5, h.z + math.sin((now - W.t0) / 9) * D.heart.wave
	end
	local function stepHeart(now: number, dt: number)
		local h = W.heart
		local x, z = W.heartAt(now)
		if not h or not x or not z or h.broken then
			return
		end
		local H = D.heart
		for p, root in X.here do
			if root.Parent and alive(p) and flat(root.Position, x, z) <= H.reach then
				h.by[p] = (h.by[p] or 0) + dt
				if now >= (h.tellAt or 0) then
					h.tellAt = now + 0.25
					everybody({ beat = math.min(1, h.by[p] / H.need) })
				end
				if h.by[p] >= H.need then
					h.broken = true
				end
			end
		end
		if not h.broken then
			return
		end
		everybody({ broke = { x, z } })
		for p, t in h.by do
			local session, life = X.sessionOf(p)
			if not session or not life or t < H.need * 0.35 or not X.here[p] then
				continue
			end
			local own, worth = X.rank(p), X.worth(p, "heart")
			local cash = math.max(1, math.floor(Kit.data().MISSION_PAY[own] * H.pay * worth + 0.5))
			local had = S.opened and S.opened.have(life)
			E.give(p, session, { xp = math.floor(X.rules.XP[own] * H.xp * worth + 0.5), money = 0, shards = 0, why = "event", stats = {} })
			Kit.grant(L, p, {
				money = cash, loot = { rank = own, chance = H.chance * worth, minStars = H.stars },
				log = "You broke the heart of a storm wall on the Hollow Steppe.",
			}, "The storm's heart: " .. Kit.cash(S, cash), nil, { title = "THE STORM'S HEART", what = "hoard", rank = own }, had)
		end
		for k = 1, 6 do
			put(x + math.cos(k * 1.05) * (18 + k * 3), z + math.sin(k * 1.05) * (18 + k * 3), now)
		end
	end

	-- ── the card on the right, for whoever has nothing else to do ──
	function W.view(p: any, card: any): boolean
		local now = os.clock()
		local f = W.front(now)
		if not f then
			return false
		end
		local root = X.here[p]
		local x, z = Land.of(root.Position)
		card.title = "The storm wall"
		if W.inside(x, z, now) then
			local h = W.heart
			local hx, hz = W.heartAt(now)
			card.sub = "Lightning leaves blue glass. Ride over it and it's yours."
			if h and hx and hz and not h.broken then
				card.objective = "Ride beside the storm's heart"
				card.progress = { have = math.floor(math.min(1, (h.by[p] or 0) / D.heart.need) * 100), need = 100, label = "The heart breaks" }
				card.at = Kit.v3t(Land.at(hx, hz, 24))
			else
				card.objective = "Storm glass"
				card.progress = { have = (W.by[p] or { n = 0 }).n, need = math.max(D.glass.full, (W.by[p] or { n = 0 }).n), label = "Storm glass" }
			end
			return true
		elseif x > f then
			card.sub = "Your beast is faster than it. On foot you are not."
			card.objective = "Ride ahead of it, or into it"
			card.left = math.max(0, math.ceil((x - f) / D.speed))
			return true
		end
		return false
	end

	-- ── ten times a second ──
	function W.step(now: number, dt: number)
		if not W.nextAt then
			W.nextAt = now + D.first
		end
		local f = W.front(now)
		if not f then
			if now >= W.nextAt then
				W.start()
			end
			return
		end
		if f - D.deep > Land.HALF.x + 60 then
			for p, q in W.by do
				if p.Parent and X.here[p] and q.n > 0 then
					X.toast(p, string.format("The storm is gone. Storm glass: %d for %s.", q.n, Kit.cash(S, q.money)))
				end
			end
			stop(now)
			return
		end
		if W.state == "come" and f >= D.from + 200 then
			W.state = "over"
		end
		local B = D.bolt
		for p, root in X.here do
			if not root.Parent or not alive(p) then
				continue
			end
			local x, z = Land.of(root.Position)
			local q = W.by[p] or { n = 0, money = 0 }
			W.by[p] = q
			local within = W.inside(x, z, now)
			if within and not q.within then
				q.since = now
				q.next = now + 1.8
			end
			q.within = within
			if not within then
				continue
			end
			if now >= (q.next or 0) then
				q.next = now + B.every[1] + rng:NextNumber() * (B.every[2] - B.every[1])
				local v = root.AssemblyLinearVelocity
				local a = rng:NextNumber() * 6.28
				local off = 6 + rng:NextNumber() * 20
				local bx, bz = x + v.X * B.ahead + math.cos(a) * off, z + v.Z * B.ahead + math.sin(a) * off
				if Land.solid(bx, bz) then
					W.bolt(bx, bz)
				end
			end
			if W.packs < D.pack.most and #W.foes == 0 and now - (q.since or now) > 7 and now >= W.packAt and not (X.rider and X.rider.has(p)) then
				W.packAt = now + D.pack.every
				hunt(p, root)
			end
		end
		stepGlass(now)
		stepFoes(now)
		stepHeart(now, dt)
	end
	function W.left(p: any)
		W.by[p] = nil
		if W.heart then
			W.heart.by[p] = nil
		end
	end
	function W.idle(now: number)
		if W.t0 then
			clear()
			W.t0, W.state = nil, "calm"
		end
		W.nextAt = nil
		local _ = now
	end
	local _ = V
	return W
end

return Storm
