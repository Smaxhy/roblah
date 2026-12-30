--[[
	HOW THE KETTLEKIN FIGHT (BitLeveling, server; a part of IslandActs, for an island whose arc says `lava`). They chase
	and strike as every monster does (MonsterAI) with the attacks they were drawn with (Hunter/LavaAttacks). What makes
	each a different fight is here, and each of it can be seen on the body (client/LavaAnim reads the attributes):

	  Crustback    a shut shell lets a quarter through. It opens when it has struck, and for as long as cold is on it
	  Pane Knight  the window turns blows from the front; not from behind, and not while it hangs open after its own
	  Candlewing   burns shorter as it is hurt; near its end it goes out all at once, in a circle you can leave
	  Tumbler      half hurt it loses its rock: slow and harmless until it has found another
	  Slaghulk     cut to half it is two slaglings more (MonsterAI's own split)
	  Ashcoat      out of the fight it can't be seen, only its eyes; a wind move, or being hit, takes the coat off it
	  Thumper      three beats, each farther out; after the third the mountain throws a rock at whoever is nearest
	  Rivermaw     goes under and can't be hurt; comes up under somebody, and lies there for a breath
	  The Glazier  his front is a mirror; after each great piece of work he has to set it down, and it is off him
	Cold makes all of them tender: a fifth more lands while they are slowed or frozen.

		Ways.install(ctx, A, help) -> W
		W.arm(m)                        one of them has come up (IslandOps, spawnIn)
		W.cast(m, id, tgt?, o?) -> any  one of its own attacks, now (IslandDrum, IslandBlow, IslandBellows)
		W.target(m, far) -> tgt?        the nearest Hunter it may fight; W.aim(player) -> tgt
		W.share(m, share) -> own        a great one's blow: a share of your Health
		W.seat(m, at, look)             it sits there and never leaves; everything it does is started by hand
		W.step(now), W.clear()
]]
local Ways = {}
local V = Vector3.new
Ways.TICK = 0.15

-- (what gets through, how long it is open: seconds after its own attack)
Ways.SHELL = { shut = 0.24, crit = 0.4, open = 3.4 }
Ways.PANE = { front = 0.28, cone = 0.3, open = 2.4 }
Ways.MIRROR = { front = 0.35, cone = 0.2, open = 3 }
Ways.WICK = { from = 0.6, ends = 0.32 }
Ways.RIDE = { at = 0.5, off = 9, slow = 0.62 }
Ways.COAT = { far = 20, calm = 4 }
Ways.BEATS = { every = 13, gap = 0.95, far = 34 }
Ways.DIVE = { every = 17, under = 1.5, lies = 3.2, open = 1.3 }
Ways.COLD = 1.2
Ways.WHOLE, Ways.TOLL = 1.7, 0.05 -- (a great one's whole blow, as Hunter/LavaAttacks writes it; and what each lost task adds)

function Ways.install(c: any, A: any, h: any): any
	local function nothing() end
	if not c.def.lava then
		return setmetatable({ off = true }, { __index = function()
			return nothing
		end })
	end
	local R, run, ops = c.R, c.run, c.ops
	local Kit, Npcs = c.Kit, c.L.Npcs
	local ashore = c.ashore
	local W: any = { list = {}, said = {} }

	local function rootOf(m: any): any
		return m.model and m.model.Parent and m.model.PrimaryPart
	end
	local function set(m: any, name: string, value: any)
		if m.told == nil then
			m.told = {}
		end
		if m.told[name] ~= value then
			m.told[name] = value
			pcall(function()
				m.model:SetAttribute(name, value)
			end)
		end
	end
	W.set = set
	local function toast(player: any, key: string, text: string)
		local k = key .. (player and player.UserId or 0)
		if player and not W.said[k] then
			W.said[k] = true
			h.toast(player, text)
		end
	end
	local function strikerOf(life: any): any
		if life then
			for _, p in ashore() do
				if c.lifeOf(p) == life then
					return p
				end
			end
		end
		return nil
	end
	local function cold(m: any, now: number): boolean
		return (m.slowUntil or 0) > now or (m.frozenUntil or 0) > now
	end
	local function fronted(m: any, player: any, cone: number): boolean
		local a, b = rootOf(m), player and Kit.rootOf(player)
		if not a or not b then
			return false
		end
		local d = V(b.Position.X - a.Position.X, 0, b.Position.Z - a.Position.Z)
		local look = a.CFrame.LookVector
		look = V(look.X, 0, look.Z)
		return d.Magnitude > 0.5 and look.Magnitude > 0.1 and look.Unit:Dot(d.Unit) > cone
	end

	-- ── what it does ──
	function W.target(m: any, far: number): any
		local at = rootOf(m)
		local best, d = nil, far
		for _, p in ashore() do
			local r = Kit.rootOf(p)
			local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
			if at and r and hum and hum.Health > 0 and (not m.only or m.only("player", p)) then
				local q = (r.Position - at.Position).Magnitude
				if q < d then
					best, d = p, q
				end
			end
		end
		return best and W.aim(best) or nil
	end
	function W.aim(player: any): any
		local r = Kit.rootOf(player)
		return r and {
			kind = "player", victim = player, pos = r.Position,
			live = function()
				local q = Kit.rootOf(player)
				return if q then q.Position else r.Position
			end,
		}
	end
	function W.cast(m: any, id: string, tgt: any?, o: any?): any
		local Moves, ctx = Npcs.MonsterAI.Carnival, Npcs.aiCtx
		local at = rootOf(m)
		if not Moves or not ctx or not at or m.hum.Health <= 0 or not ctx.now then
			return nil
		end
		ctx.now = os.clock()
		local ok, cast = pcall(Moves.play, m, id, tgt or { kind = "none", pos = at.Position + at.CFrame.LookVector * 10 }, ctx, o)
		if not ok and not W.warned then
			W.warned = true
			warn("[LavaKinWays] " .. id .. ": " .. tostring(cast))
		end
		return if ok then cast else nil
	end

	-- a great one's blow is a share of your Health, whoever you are (as every island's boss: Scaling.ISLAND.dance).
	-- share: of one whole blow; -> what lands it, for W.cast's `own`
	function W.share(m: any, share: number): (any, number) -> ()
		return function(v: any, mult: number)
			local lost = ops.hard and ops.hard.lost or 0
			local cut = share * mult / Ways.WHOLE * ops.effect("dmg", 1) * (1 + Ways.TOLL * lost)
			if v.kind == "player" then
				local ch = v.victim.Character
				local hum = ch and ch:FindFirstChildOfClass("Humanoid")
				if hum and hum.Health > 0 and not A.filming() then
					pcall(c.L.strikePlayer, m, v.victim, hum.MaxHealth * cut)
				end
			elseif v.victim and v.victim.hum then
				v.victim.hum.Health = math.max(0, v.victim.hum.Health - v.victim.hum.MaxHealth * cut * 0.4)
			end
		end
	end

	-- one that never leaves its seat, and does nothing by itself: what it does is started by its own fight
	function W.seat(m: any, at: Vector3, look: Vector3)
		m.byHand = true
		m.def.speed, m.baseSpeed, m.hum.WalkSpeed = 0, 0, 0
		m.home = at
		local root = rootOf(m)
		if root then
			local y = at.Y + (m.hum.HipHeight or 0) + root.Size.Y / 2
			root.CFrame = CFrame.lookAt(V(at.X, y, at.Z), V(look.X, y, look.Z))
			root.Anchored = true
		end
	end

	-- ── what gets through to it ──
	local GUARD: { [string]: (any, number, boolean?, any, number) -> number } = {}
	function GUARD.kk_crustback(m, amount, crit, life, now)
		if (m.softUntil or 0) > now or cold(m, now) then
			return amount
		end
		toast(strikerOf(life), "shell", "Its shell takes the blow. Wait until it opens, or put cold on it.")
		return amount * (if crit then Ways.SHELL.crit else Ways.SHELL.shut)
	end
	function GUARD.kk_paneknight(m, amount, _crit, life, now)
		if (m.softUntil or 0) > now or (m.stunUntil or 0) > now or cold(m, now) then
			return amount
		end
		local who = strikerOf(life)
		if who and fronted(m, who, Ways.PANE.cone) then
			toast(who, "pane", "The window turns your blow. Get behind it.")
			return amount * Ways.PANE.front
		end
		return amount
	end
	function GUARD.kk_glazier(m, amount, _crit, life, now)
		if (m.softUntil or 0) > now or (m.stunUntil or 0) > now then
			return amount
		end
		local who = strikerOf(life)
		if who and fronted(m, who, Ways.MIRROR.cone) then
			toast(who, "mirror", "His front is a mirror. Get behind him, or wait until he sets his work down.")
			return amount * Ways.MIRROR.front
		end
		return amount
	end
	function GUARD.kk_rivermaw(m, amount, _crit, _life, _now)
		return if m.under then 0 else amount
	end

	-- ── each on its own, a few times a second ──
	local MIND: { [string]: (any, number) -> () } = {}
	-- (it was at an attack, and is through with it)
	local function through(m: any, now: number): boolean
		local busy = (m.busyUntil or 0) > now
		if busy then
			m.wasBusy = true
			return false
		elseif m.wasBusy then
			m.wasBusy = nil
			return true
		end
		return false
	end
	function MIND.kk_crustback(m, now)
		if through(m, now) then
			m.softUntil = now + Ways.SHELL.open
		end
		set(m, "Soft", (m.softUntil or 0) > now or cold(m, now) or nil)
	end
	function MIND.kk_paneknight(m, now)
		if through(m, now) then
			m.softUntil = now + Ways.PANE.open
		end
		set(m, "Open", (m.softUntil or 0) > now or (m.stunUntil or 0) > now or cold(m, now) or nil)
	end
	function MIND.kk_glazier(m, now)
		if through(m, now) then
			m.softUntil = now + Ways.MIRROR.open
		end
		set(m, "Open", (m.softUntil or 0) > now or nil)
	end
	function MIND.kk_candlewing(m, now)
		local share = m.hum.Health / math.max(1, m.hum.MaxHealth)
		local K = Ways.WICK
		set(m, "Lit", math.floor(math.clamp((K.from - share) / (K.from - K.ends), 0, 1) * 10 + 0.5) / 10)
		if m.ends then
			if now >= m.ends then
				m.hum.Health = 0 -- (all of it at once)
			end
		elseif share <= K.ends and (m.busyUntil or 0) <= now then
			local cast = W.cast(m, "kv_flash", W.target(m, 90))
			if cast then
				m.ends = now + cast.a.t + 0.15
			end
		end
	end
	function MIND.kk_tumbler(m, now)
		if m.rideOff then
			if now >= m.rideOff then
				m.rideOff = nil
				set(m, "Rideless", nil)
				m.def.sp = m.rideSp
				m.baseSpeed = m.rideSpeed
				m.hum.WalkSpeed = m.rideSpeed
			end
		elseif not m.rode and m.hum.Health < m.hum.MaxHealth * Ways.RIDE.at and (m.busyUntil or 0) <= now then
			m.rode = true
			m.rideOff = now + Ways.RIDE.off
			m.rideSp, m.rideSpeed = m.def.sp, m.baseSpeed or m.hum.WalkSpeed
			m.def.sp = {}
			m.baseSpeed = m.rideSpeed * Ways.RIDE.slow
			m.hum.WalkSpeed = m.baseSpeed
			set(m, "Rideless", true)
			local at = rootOf(m)
			if at then
				h.everyone({ fx = "isle", crack = h.v3(at.Position - V(0, 1, 0)) })
			end
		end
	end
	function MIND.kk_ashcoat(m, now)
		if m.hum.Health < (m.coatHp or m.hum.Health) - 0.5 or (m.busyUntil or 0) > now then
			m.coatAt = now + Ways.COAT.calm
		end
		m.coatHp = m.hum.Health
		local bare = (m.coatAt or 0) > now or cold(m, now)
		if not bare then
			local tgt = W.target(m, Ways.COAT.far)
			bare = tgt ~= nil and (tgt.pos - rootOf(m).Position).Magnitude < Ways.COAT.far * 0.6
		end
		set(m, "Veil", not bare or nil)
	end
	function MIND.kk_thumper(m, now)
		local B = Ways.BEATS
		local b = m.beats
		if b then
			if now >= b.at then
				if b.n < 3 then
					b.n += 1
					set(m, "Beat", (m.told and m.told.Beat or 0) + 1)
					W.cast(m, "kv_beat" .. b.n, b.tgt)
					b.at = now + B.gap
					m.busyUntil = math.max(m.busyUntil or 0, now + B.gap * (3 - b.n) + 1.3)
				else
					m.beats, m.beatAt = nil, now + B.every
					local tgt = W.target(m, 90)
					if tgt and A.lava and A.lava.bomb and not A.lava.calm then
						A.lava.bomb(tgt.pos, 2)
						toast(tgt.victim, "answers", "Three beats, and the mountain answers. Watch the ground.")
					end
				end
			end
			return
		end
		m.beatAt = m.beatAt or now + 5
		if now >= m.beatAt and (m.busyUntil or 0) <= now and (m.stunUntil or 0) <= now then
			local tgt = W.target(m, B.far)
			if tgt then
				m.beats = { n = 0, at = now, tgt = tgt }
			end
		end
	end
	function MIND.kk_rivermaw(m, now)
		local D = Ways.DIVE
		m.diveAt = m.diveAt or now + 9
		if m.under then
			if m.under == true and now >= m.upAt then
				local tgt = W.target(m, 110)
				local cast = tgt and W.cast(m, "kv_under", tgt)
				if cast then
					m.under, m.upAt = "coming", now + cast.a.t * 0.55
				else
					m.under, m.diveAt = nil, now + 5
					set(m, "Burrowed", nil)
				end
			elseif m.under == "coming" and now >= m.upAt then
				m.under = nil
				set(m, "Burrowed", nil)
				m.diveAt = now + D.every
				m.liesAt = now + 1
			end
			return
		end
		if m.liesAt and now >= m.liesAt then
			-- (up, and out of breath)
			m.liesAt = nil
			m.busyUntil = math.max(m.busyUntil or 0, now + D.lies)
			m.exposedUntil, m.exposeMult = now + D.lies, D.open
		end
		if now >= m.diveAt and (m.busyUntil or 0) <= now and W.target(m, 100) then
			m.under, m.upAt = true, now + D.under
			m.busyUntil = now + D.under + 0.3
			set(m, "Burrowed", true)
		end
	end

	function W.arm(m: any)
		local kind = m.kind
		if type(kind) ~= "string" or string.sub(kind, 1, 3) ~= "kk_" then
			return
		end
		local before = m.guard
		m.guard = function(mm: any, amount: number, crit: boolean?, life: any): (number, boolean?)
			local soaked = nil
			if before then
				amount, soaked = before(mm, amount, crit, life)
			end
			local now = os.clock()
			local own = GUARD[kind]
			if own then
				local was = amount
				amount = own(mm, amount, crit, life, now)
				soaked = soaked or amount <= 0 and was > 0 or nil
			end
			return if cold(mm, now) then amount * Ways.COLD else amount, soaked
		end
		if MIND[kind] then
			table.insert(W.list, m)
		end
	end

	function W.step(now: number)
		for i = #W.list, 1, -1 do
			local m = W.list[i]
			if Kit.gone(m.model) or m.hum.Health <= 0 then
				table.remove(W.list, i)
			elseif not (m.inertUntil and m.inertUntil > now) then
				MIND[m.kind](m, now)
			end
		end
	end
	function W.clear()
		W.cleared = true
		W.list = {}
	end
	task.spawn(function()
		while not W.cleared and R.live(run) and run.root and run.root.Parent do
			if not A.filming() and (ops.stage >= 1 or ops.wild) then
				local ok, err = pcall(W.step, os.clock())
				if not ok and not W.warned then
					W.warned = true
					warn("[LavaKinWays] " .. tostring(err))
				end
			end
			task.wait(Ways.TICK)
		end
	end)
	return W
end

return Ways
