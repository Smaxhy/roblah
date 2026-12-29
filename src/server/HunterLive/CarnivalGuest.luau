--[[
	THE LAST GUEST (BitLeveling, server): the host of the Night Carnival's last show (DungeonPlaces: lastshow), who
	runs its whole fight itself. server/HunterLive/Measure keeps it with the others that do (own = "guest").

	DO NOT APPLAUD. It does three things, and bows. While it bows every mark on the floor is gone and three
	footlights go dark, one a second. Whoever strikes it before the third is out has clapped: a seat comes down for
	them, and it bows again. Moving, dodging and guarding are always fine; what still burns on it from before, and
	what your company does, is nobody's clapping. If the house stays quiet its chest opens, and that is when you hit it.

		act 1   A Polite Stranger        staff, glove and seat
		act 2   A House of Paper         its cloak is two fans: the rope ring, the gale, the two lanes
		act 3   No One in the Seat       its face is open: the clap, the teeth, the last train
	The first quiet bow ends act 1, the second act 2. In the third act a quiet bow shows its core, and only then
	can it fall. Nobody is ever stuck: after three bows broken in a row it gives up waiting and goes on by itself.

	The same for everybody: its numbers are its Gate's (tests/scale_fixed_check). Its attacks are Hunter/CarnivalAttacks,
	landed by server/HunterLive/CarnivalMoves. What the clients see it by: the model's `Act` (1 to 3) and `GuestPose`
	("bow", "open": client/CarnivalAnim), the fx cv_bow, cv_dark, cv_clap, cv_still and cv_core (client/CarnivalFx).

		local W = Guest.install(X)       X: server/HunterLive/ClassTrial's helpers, as Measure's
		W.boss(inst, room, boss)   W.step(inst, room, boss, now)   W.line(inst, boss)   W.free(inst, boss)
]]
local Guest = {}

local V3 = Vector3.new

Guest.TUNE = {
	-- three at a time, in this order; `after` (seconds) starts it while the one before is still on its way
	rows = {
		{ { "cv_admit", "cv_house", "cv_seat" }, { "cv_seat", "cv_admit", "cv_house" } },
		{ { "cv_standing", "cv_gale", "cv_double" }, { "cv_seat", "cv_double", "cv_standing" }, { "cv_gale", "cv_seat", "cv_double" } },
		{ { "cv_applause", "cv_unmasked", "cv_train" }, { "cv_seat", "cv_admit", "cv_unmasked" }, { "cv_train", "cv_applause", "cv_unmasked" } },
	},
	gap = { 1.15, 0.95, 0.75 }, -- (between two of them)
	all = { cv_seat = 2, cv_applause = 3 }, -- (from this act on: one for everybody in the room)
	held = { 0.62, 0.3, 0.03 }, -- (it can't be brought below this share of its Health before its act is over)
	bow = { down = 1, light = 1, grace = 0.45, dull = 0.1 }, -- (down, then a light a second; a blow already on its way is let go)
	open = { 6, 6, 9 },
	tries = 3,
	near = { cone = 0.8, ring = 0.85, line = 0.8 }, -- (it comes this near before it starts: this share of the reach)
	come = 2.4, -- (seconds it takes for that, at most)
}

function Guest.install(X: any): any
	local W: any = {}
	local T = Guest.TUNE

	local function parts(): (any, any)
		local Npcs = require(script.Parent.Npcs) :: any
		return Npcs.MonsterAI.Carnival, Npcs.aiCtx
	end
	local function tell(what: string, data: any)
		local _, ctx = parts()
		data.fx, data.what = "monster", what
		pcall(ctx.fx, data)
	end
	local function alive(inst: any, g: any): boolean
		return not inst.done and X.hpOf(g.m) > 0
	end
	local function filmed(inst: any): boolean
		return inst.intro ~= nil and os.clock() < inst.intro.untilT - 0.2
	end
	local function flat(v: Vector3): Vector3
		return V3(v.X, 0, v.Z)
	end
	local function here(m: any): Vector3
		return (m.model.PrimaryPart :: BasePart).Position
	end
	local function set(m: any, name: string, v: any)
		pcall(function()
			m.model:SetAttribute(name, v)
		end)
	end
	local function ask(inst: any, boss: any, g: any, line: string)
		local r = boss.rules
		if r and r.own and r.own.ask ~= line then
			r.own = table.clone(r.own) -- (this fight's, not everybody's)
			r.own.ask = line
			X.H.tell(inst)
		end
	end
	local ASK = {
		watch = "Watch it: after three moves it bows",
		bow = "Hands down! No blows until the third light is out",
		open = "Its chest is open. Hit it now!",
		core = "Its core is open. End it!",
	}

	-- the three footlights of its house (server/HunterLive/Themes/carnival), kept with how they looked lit
	local function lights(inst: any, g: any): { [number]: any }
		if not g.lights then
			g.lights = {}
			local model = inst.layout and inst.layout.model
			for _, p in if model then model:GetDescendants() else {} do
				local n = p:IsA("BasePart") and p:GetAttribute("Footlight")
				if n and flat(p.Position - g.at).Magnitude < 130 then
					local l = p:FindFirstChildWhichIsA("Light")
					g.lights[n] = { p = p, color = p.Color, material = p.Material, l = l, bright = l and l.Brightness or 0 }
				end
			end
		end
		return g.lights
	end
	local function light(inst: any, g: any, n: number, on: boolean)
		local q = lights(inst, g)[n]
		if q then
			pcall(function()
				q.p.Material = if on then q.material else Enum.Material.Glass
				q.p.Color = if on then q.color else Color3.fromRGB(46, 38, 44)
				if q.l then
					q.l.Brightness = if on then q.bright else 0
				end
			end)
		end
	end

	-- every mark of its on the floor is gone, and what it was about to do
	local function clear(g: any)
		local Moves, ctx = parts()
		for _, c in g.casts do
			pcall(Moves.off, c, ctx)
		end
		g.casts = {}
		g.m.zones = nil
		set(g.m, "Casting", nil)
		set(g.m, "Charging", nil)
		g.m.busyUntil = 0
	end
	-- it stands there, turned to whoever is nearest, and does nothing else
	local function stand(inst: any, g: any, secs: number)
		local m = g.m
		m.busyUntil = math.max(m.busyUntil or 0, os.clock() + secs)
		m.cool = math.max(m.cool or 0, os.clock() + secs)
		pcall(function()
			local at, best = here(m), nil
			for _, p in X.playersAt(inst) do
				local off = flat(p.at - at)
				if off.Magnitude > 1 and (not best or off.Magnitude < best.Magnitude) then
					best = off
				end
			end
			m.hum:MoveTo(at)
			if best then
				m.model:PivotTo(CFrame.lookAt(at, at + best))
			end
		end)
	end

	function W.boss(inst: any, _room: any, boss: any)
		local m = boss.m
		local g: any = { m = m, at = here(m), state = "wait", casts = {}, n = 0, row = 0, broke = 0, act = 1, clapped = {}, castAt = setmetatable({}, { __mode = "k" }), bows = 0, still = 0 }
		boss.guest = g
		m.def.sp, m.def.late, m.counterAt = {}, nil, math.huge -- (nothing by itself but its staff, up close)
		m.comes = true
		-- (its acts end by the bow, not by its Health: the table is this fight's own)
		if boss.def then
			boss.def = table.clone(boss.def)
			local own = {}
			for i, p in boss.def.phases or {} do
				own[i] = table.clone(p)
				own[i].at = -1
			end
			boss.def.phases = own
		end
		set(m, "Act", 1)
		for n = 1, 3 do
			light(inst, g, n, true)
		end
		local under = m.guard or X.H.guardHit
		m.guard = function(x: any, amount: number, crit: boolean?, life: any): (number, boolean?)
			local now = os.clock()
			if g.state == "bow" and not filmed(inst) then
				-- (a blow of the weapon, or a move used since it went down: not what burns, not what company does)
				local player = nil
				if life and (x.byBlow or x.byCast) then
					for p in X.L.walking do
						local s = X.H.sessions[p]
						if s and X.L.lifeOf(s) == life then
							player = p
							break
						end
					end
				end
				local fresh = if x.byCast then (g.castAt[player or x] or 0) > g.bowAt + T.bow.grace else now > g.bowAt + T.bow.grace
				if player and fresh and not g.clapped[player] then
					g.clapped[player] = true
					tell("cv_clap", { player = player.UserId })
				end
				amount *= T.bow.dull
			end
			local got, soaked = under(x, amount, crit, life)
			local hp = X.hpOf(x)
			local least = if g.over then 0 else (boss.maxHp or 1) * T.held[g.act]
			if got > 0 and hp - got < least then
				got = math.max(0, hp - least)
				g.full = true -- (it has had enough of this act: the bow comes next)
			end
			return got, soaked
		end
	end

	-- (its row in BossRules: it learns nothing and has no other last tenth; the line at the top is its own)
	do
		local Rules = script.Parent:FindFirstChild("BossRules")
		if Rules then
			pcall(function()
				(require(Rules) :: any).add("last_guest", {
					always = true, learns = false, last = false, moves = {},
					own = { phase = "all", ask = ASK.watch, comes = true, step = function() end, take = function()
						return 1
					end },
				})
			end)
		end
	end

	-- ── what it does ──
	local function castAt(inst: any, _boss: any, g: any, id: string, p: any): any?
		local Moves, ctx = parts()
		local player = p.player
		local c = Moves.play(g.m, id, { kind = "player", victim = player, pos = p.at, live = function(): Vector3?
			local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			return r and r.Position
		end }, ctx, { mult = if g.m.enraged then 1 / 1.35 else 1 })
		if c then
			W.done[id] = (W.done[id] or 0) + 1
			table.insert(g.casts, c)
		end
		return c
	end
	W.done = {} :: { [string]: number }
	-- how near it wants to be for this one
	local function reach(id: string): number
		local Moves = parts()
		local a = Moves.list[id]
		if a.shape == "circle" then
			return 400
		end
		return (a.len or a.r) * (T.near[a.shape] or 0.8)
	end

	local function bow(inst: any, boss: any, g: any)
		clear(g)
		g.bows += 1
		g.state, g.bowAt, g.dark, g.clapped = "bow", os.clock(), 0, {}
		set(g.m, "GuestPose", "bow")
		stand(inst, g, T.bow.down + T.bow.light * 3 + 0.4)
		tell("cv_bow", { at = { here(g.m).X, g.floor, here(g.m).Z }, down = T.bow.down, light = T.bow.light, tall = 26 })
		if g.bows == 1 then
			X.say(inst, "It bows. Do not clap! No blows until the third light is out.", "danger")
		elseif g.broke > 0 then
			X.say(inst, "It bows again. Hands down, all of you.", "danger")
		end
		ask(inst, boss, g, ASK.bow)
	end
	-- a light went out; the third: was it quiet?
	local function lightsOut(inst: any, boss: any, g: any)
		local quiet = next(g.clapped) == nil
		set(g.m, "GuestPose", nil)
		if quiet then
			g.broke = 0
			g.still += 1
			g.state = "open"
			g.over = g.over or g.act == 3
			g.openAt = os.clock()
			g.openUntil = os.clock() + T.open[g.act]
			g.full = nil
			set(g.m, "GuestPose", "open")
			stand(inst, g, T.open[g.act])
			tell("cv_still", { at = { here(g.m).X, g.floor, here(g.m).Z }, core = g.act == 3 or nil, secs = T.open[g.act] })
			X.say(inst, if g.act == 3 then "Not a sound. There is nothing in the seat but its core. End it!" elseif g.still == 1 then "How quiet you are. Its chest is open: now!" else "Quiet. It opens. Now!", "good")
			X.D().openBoss(inst, boss, T.open[g.act], true)
			ask(inst, boss, g, if g.act == 3 then ASK.core else ASK.open)
			return
		end
		g.broke += 1
		g.seats = (g.seats or 0) + 1
		if g.broke >= T.tries then
			-- (it has waited long enough: the show goes on without it)
			g.broke = 0
			X.say(inst, "It gives up on you, and straightens its cloak.", nil)
			g.state, g.nextAt = "row", os.clock() + 1.2
			g.n = 0
			if g.act < 3 then
				g.turn = true
			else
				g.over = true
			end
			ask(inst, boss, g, ASK.watch)
			return
		end
		g.state = "seats"
		g.nextAt = os.clock() + 2.6
		X.say(inst, "Somebody clapped. Your seat is ready!", "danger")
		for _, p in X.playersAt(inst) do
			if g.clapped[p.player] then
				castAt(inst, boss, g, "cv_seat", p)
			end
		end
	end

	function W.step(inst: any, room: any, boss: any, now: number)
		local g = boss.guest
		if not g then
			return
		end
		local m = g.m
		g.floor = room.layout.floorY
		if room.holdUntil or filmed(inst) or (m.inertUntil or 0) > now then
			-- (a scene: nothing of its is on the floor, and it starts afresh)
			if #g.casts > 0 then
				clear(g)
			end
			if g.state ~= "wait" then
				g.state, g.n = "wait", 0
				set(m, "GuestPose", nil)
			end
			g.nextAt = now + 1.2
			if boss.phase ~= g.act then
				g.act = math.clamp(boss.phase, 1, 3)
				g.row, g.turn, g.full = 0, nil, nil
				set(m, "Act", g.act)
				for n = 1, 3 do
					light(inst, g, n, true)
				end
				ask(inst, boss, g, ASK.watch)
			end
			return
		end
		if boss.phase ~= g.act then
			g.act = math.clamp(boss.phase, 1, 3)
			g.row, g.turn, g.full = 0, nil, nil
			set(m, "Act", g.act)
		end
		local crowd = X.playersAt(inst)
		if #crowd == 0 then
			return
		end
		if g.state == "wait" then
			g.state = "row"
			for n = 1, 3 do
				light(inst, g, n, true)
			end
		end

		if g.state == "bow" then
			local gone = math.clamp(math.floor((now - g.bowAt - T.bow.down) / T.bow.light + 1e-3) + 1, 0, 3)
			while g.dark < gone do
				g.dark += 1
				light(inst, g, g.dark, false)
				tell("cv_dark", { n = g.dark })
			end
			if g.dark >= 3 then
				lightsOut(inst, boss, g)
			end
			return
		elseif g.state == "open" then
			-- (it shuts when its time is up, or when it has had enough of this act)
			if now >= g.openUntil or (g.full and now - g.openAt > 1.5) then
				g.state, g.n, g.nextAt = "row", 0, now + 1
				g.turn = g.act < 3 or nil
				set(m, "GuestPose", nil)
				m.exposedUntil, m.busyUntil = 0, 0
				for n = 1, 3 do
					light(inst, g, n, true)
				end
				ask(inst, boss, g, ASK.watch)
			end
			return
		elseif g.state == "seats" then
			if now >= g.nextAt then
				bow(inst, boss, g)
			end
			return
		end

		if g.turn then
			-- (its next act: Dungeon plays the change, as every boss's)
			local p = boss.def and boss.def.phases and boss.def.phases[g.act]
			if p then
				p.at = 2
			end
			return
		end
		if now < (g.nextAt or 0) or (m.busyUntil or 0) > now then
			return
		end
		if g.n >= 3 or (g.full and g.n >= 1) then
			bow(inst, boss, g)
			return
		end
		-- the next of its three: at each of you in turn
		if g.n == 0 and not g.come then
			g.row += 1
			for n = 1, 3 do
				light(inst, g, n, true)
			end
		end
		local rows = T.rows[g.act]
		local id = rows[(g.row - 1) % #rows + 1][g.n + 1]
		local p = crowd[(g.row + g.n) % #crowd + 1]
		local far = flat(p.at - here(m)).Magnitude
		if far > reach(id) then
			g.come = g.come or now + T.come
			if now < g.come then
				m.hum:MoveTo(p.at)
				return
			end
		end
		g.come = nil
		g.n += 1
		local all = T.all[id] and g.act >= T.all[id]
		for _, q in if all then crowd else { p } do
			castAt(inst, boss, g, id, q)
		end
		boss.moves = boss.moves or {}
		boss.moves[id] = (boss.moves[id] or 0) + 1
		g.nextAt = math.max(now, m.busyUntil or 0) + T.gap[g.act]
	end

	-- (a move was used: from now on what it lands is a clap, if the bow is on)
	function W.cast(_inst: any, boss: any, player: any, _ab: any)
		local g = boss.guest
		if g then
			g.castAt[player] = os.clock()
		end
	end
	function W.line(_inst: any, boss: any): string
		local r = boss.rules
		return "The Last Guest: " .. string.lower(r and r.own and r.own.ask or ASK.watch)
	end
	-- (it is down, or everybody is out)
	function W.free(inst: any, boss: any)
		local g = boss.guest
		if g then
			clear(g)
			g.state = "wait"
			set(g.m, "GuestPose", nil)
			set(g.m, "Act", 1) -- (its fans fold and its face shuts as it goes down: client/CarnivalScenes)
			for n = 1, 3 do
				light(inst, g, n, false)
			end
		end
	end
	return W
end

return Guest
