--[[
	THE LAST ORDER (BitLeveling, server; beside SkyGuard, which stands every guardian up and sends it home). The Loadbearer,
	on the Loadcourt at the very top: a storm pump as high as a house, still at the last thing anybody told it. "Keep every
	roof dry." The sea has been gone for two hundred years.

	It sits there asleep for everybody to see, and gets up only for somebody who has read the order (Rules.GUARDS.loadbearer
	.told: so many quests done). Then three parts, each with something for the hands; its Health never falls under the part
	it is in until that is done (`parts`):
	  1  two pins go into the hub, one on either side
	  2  the four air pads far out: stand on each until it blows
	  3  after its quiet beat it holds still for a moment and its chest is open: the last blow counts only then
	It is not ended: it is told, sits down, and its sails come down. Whoever loses goes on at the last pin or pad.

		Last.install(X, Z, F) -> R
		R.sleep(now)          it sits there while somebody is on its island
		R.begin(m)  R.start()  R.step(now, m, root) -> true: SkyGuard has nothing to do now     R.over(won)
		R.from(part)          the next fight begins there (the mod menu)
		R.pin(p, i)           a pin goes in (the hub's prompts call it; tests too)
		R.point(p) -> at?, name?     where the light stands now
		R.view(out)
		R.part, R.pins, R.pads, R.open (till when its chest is open)
]]
local Last = {}
local V = Vector3.new

function Last.install(X: any, Z: any, F: any): any
	local L, E, Kit, D = X.L, X.E, X.Kit, Z.def
	local mid: Vector3 = Z.mid
	local R: any = { part = 1, pins = {}, pads = {}, press = {}, open = 0, spots = {} }
	local flat = F.flat

	local function count(list: any): number
		local n = 0
		for _, yes in list do
			n += if yes then 1 else 0
		end
		return n
	end
	local function at(q: any, up: number?): Vector3
		return V(mid.X + q[1], mid.Y + (up or 0), mid.Z + q[2])
	end
	local function everyone(head: string, line: string, hot: boolean?)
		for _, p in Z.there() do
			X.say(p, head, line, hot)
		end
	end
	local function show(extra: any?)
		local d: any = extra or {}
		d.part, d.pins, d.pads = R.part, {}, {}
		for i, q in D.pins do
			d.pins[i] = { at = Kit.v3t(at(q)), on = R.pins[i] == true }
		end
		for i, q in D.pads do
			d.pads[i] = { at = Kit.v3t(at(q)), on = R.pads[i] == true, press = R.press[i] and R.press[i].on == true or nil }
		end
		F.tell({ last = d })
		-- (and the light goes on to the next pin or pad)
		if not (d.press or d.let) then
			for _, p in Z.there() do
				pcall(X.play.point, p)
			end
		end
	end
	R.show = show

	-- ── its Health holds at the end of a part until that part is done ──
	local function floor(): number
		if R.part >= 3 then
			local last = D.parts[3]
			if os.clock() >= R.open then
				return D.shut[R.n + 1] or last
			end
			-- (one opening takes so much of it and no more, and the first two never end it: R.n counts them)
			local low = R.from3 - D.once
			return if D.opens[R.n] then math.max(D.opens[R.n], low) elseif low <= 0 then 0 else math.max(last, low)
		end
		return D.parts[R.part]
	end
	local function guard(m: any)
		local before = m.guard
		m.guard = function(mm: any, amount: number, crit: boolean?, life: any): (number, boolean?)
			local much, c = before(mm, amount, crit, life)
			if much <= 0 or Z.m ~= m then
				return much, c
			end
			local most = m.hum.MaxHealth
			local low = floor() * most
			if low <= 0 and m.hum.Health <= D.parts[3] * most + 1 then
				much = math.max(much, most * D.parts[3] / D.latch) -- (the latch gives way after so many blows, whoever strikes)
			end
			local room = math.max(0, m.hum.Health - math.max(low, 1))
			if much > room then
				m.shown = much
				if low <= 0 then
					R.told = true -- (the latch: it is over, and nobody ends it)
				elseif os.clock() < R.open then
					-- (all this opening gives: it shuts, and the next beat comes soon)
					R.spent, R.open = true, os.clock()
					m.busyUntil, m.exposedUntil = os.clock() + 0.8, nil
					everyone(D.words[3].head, D.words.more)
				elseif not R.spent then
					R.spent = true
					everyone(D.words[R.part].head, D.words[R.part].spent)
				end
				much = room
			end
			return much, c
		end
	end

	-- ── the pins ──
	local function drop()
		for _, box in R.spots do
			box:Destroy()
		end
		table.clear(R.spots)
	end
	local function sockets()
		drop()
		for i, q in D.pins do
			if not R.pins[i] then
				local box = Instance.new("Part")
				box.Name = "SkySocket" .. i
				box.Anchored, box.CanCollide, box.CanTouch, box.CanQuery, box.Transparency = true, false, false, false, 1
				box.Size = V(1, 1, 1)
				box.CFrame = CFrame.new(at(q, 3))
				local pp = Instance.new("ProximityPrompt")
				pp.Name, pp.ActionText, pp.ObjectText = "Use", "Fit the pin", D.words.pins[i]
				pp.HoldDuration, pp.MaxActivationDistance, pp.RequiresLineOfSight = D.fit, 14, false
				pp.Parent = box
				box.Parent = workspace
				pcall(function()
					pp.Triggered:Connect(function(p)
						R.pin(p, i)
					end)
				end)
				R.spots[i] = box
			end
		end
	end
	-- something went right: it staggers, and loses a little
	local function dent(share: number, secs: number)
		local m, root = F.body()
		if not m then
			return
		end
		local most = m.hum.MaxHealth
		m.hum.Health = math.max(math.min(m.hum.Health, D.parts[R.part] * most), m.hum.Health - most * share)
		local now = os.clock()
		m.exposedUntil, m.exposeMult = now + secs, math.max(m.exposeMult or 1, 1.4)
		m.busyUntil = math.max(tonumber(m.busyUntil) or 0, now + secs)
		L.fx("stagger", { at = Kit.v3t(root.Position) })
	end
	function R.pin(p: any, i: number): boolean
		if Z.state ~= "fight" or R.part ~= 1 or R.pins[i] or not D.pins[i] then
			return false
		end
		local root = X.here[p]
		if not root or flat(root.Position, at(D.pins[i])) > 18 then
			return false
		end
		R.pins[i] = true
		Z.by[p] = (Z.by[p] or 0) + 1
		if R.spots[i] then
			R.spots[i]:Destroy()
			R.spots[i] = nil
		end
		dent(D.dent, D.held)
		show({ pin = i, at = Kit.v3t(at(D.pins[i])) })
		everyone(D.words.fits, string.format("%d of %d", count(R.pins), #D.pins))
		return true
	end

	-- ── a part ──
	local function moves(m: any, part: number)
		m.def.sp = D.moves[part]
		local now = os.clock()
		for i, id in D.moves[part] do
			m.cds[id] = now + 1 + i * 0.8
		end
		m.nextSpecial = now + 1
	end
	local function change(m: any, root: any, part: number)
		R.part, R.spent, R.n = part, nil, 0
		Z.fight += 1
		Z.state = "turn"
		F.stand()
		m.hum.Health = math.min(m.hum.Health, m.hum.MaxHealth * D.parts[part - 1])
		local who = Z.there()
		for _, p in who do
			X.safeFor(p, D.turn + 0.8)
		end
		m.busyUntil = os.clock() + D.turn + 0.6
		R.fightAt = os.clock() + D.turn
		F.attr("Phase", part)
		local p = F.near()
		if p then
			F.face(X.here[p].Position)
		end
		drop()
		show({ turn = part })
		pcall(function()
			E.cine(who, { kind = "bossPhase", title = D.name, line = D.words[part].line, phase = part, of = 3, hold = D.turn, body = m.model, at = Kit.v3t(root.Position) })
		end)
		moves(m, part)
		R.quietAt = os.clock() + D.turn + D.beat * 0.5
		R.open, R.landsAt = 0, nil
	end

	function R.begin(m: any)
		local kept = R.kept
		if kept and os.clock() > kept.till then
			kept = nil
		end
		R.kept = nil
		R.part = kept and kept.part or 1
		R.pins, R.pads, R.press = kept and kept.pins or {}, kept and kept.pads or {}, {}
		R.n, R.from3 = 0, 1
		R.open, R.landsAt, R.spent, R.told, R.restAt, R.sat = 0, nil, nil, nil, nil, nil
		F.attr("SkyRest", nil)
		if R.part > 1 then
			m.hum.Health = m.hum.MaxHealth * D.parts[R.part - 1]
			F.attr("Phase", R.part)
			F.attr("Pads", count(R.pads))
		end
		m.leash = { center = mid, size = Vector2.new(D.room, D.room) }
		guard(m)
		moves(m, R.part)
		R.quietAt = math.huge
	end
	-- (the next fight begins at this part: the mod menu, tests)
	function R.from(part: number)
		R.kept = { part = math.clamp(part, 1, 3), pins = if part > 1 then { true, true } else {}, pads = if part > 2 then { true, true, true, true } else {}, till = os.clock() + 60 }
	end
	function R.start()
		R.quietAt = os.clock() + D.beat * 0.6
		if R.part == 1 then
			sockets()
		end
		show()
		everyone(D.words[R.part].head, D.words[R.part].how)
	end

	-- ── part two: whoever stands on a pad presses it ──
	local function pads(now: number)
		local dt = math.clamp(now - (R.at or now), 0, 0.5)
		for i, q in D.pads do
			if not R.pads[i] then
				local s = R.press[i] or { t = 0, on = false }
				R.press[i] = s
				local by = nil
				for _, p in Z.there() do
					local r = X.here[p]
					if flat(r.Position, at(q)) <= D.padR and r.Position.Y < mid.Y + 11 then
						by = p
						break
					end
				end
				if by then
					s.t += dt
					if not s.on then
						s.on = true
						show({ press = i, need = D.press - s.t })
					end
					if s.t >= D.press then
						R.pads[i] = true
						Z.by[by] = (Z.by[by] or 0) + 1
						dent(D.dent / 2, 1.4)
						F.attr("Pads", count(R.pads))
						show({ blown = i, at = Kit.v3t(at(q)) })
						everyone(D.words.blows, string.format("%d of %d", count(R.pads), #D.pads))
					end
				elseif s.on then
					s.on, s.t = false, 0
					show({ let = i })
				end
			end
		end
	end

	-- ── part three: the quiet beat, and the moment after it ──
	local function quiet(now: number, m: any)
		if now < R.open then
			return
		elseif R.open > 0 then
			R.open = 0
			F.attr("Slack", nil)
			show({ shut = true })
			R.quietAt = now + (if R.spent then D.beat * 0.35 else D.beat)
		end
		if R.landsAt then
			if now >= R.landsAt then
				R.landsAt = nil
				R.open = now + D.open
				R.n, R.spent, R.from3 = R.n + 1, nil, m.hum.Health / m.hum.MaxHealth
				m.exposedUntil, m.exposeMult = R.open, 1.5
				m.busyUntil = R.open
				F.stand()
				F.attr("Slack", true)
				show({ open = D.open })
				everyone(D.words.now, D.words.open, true)
			end
			return
		end
		if now < R.quietAt then
			return
		end
		-- (everything else waits for it)
		if not R.asked then
			R.asked = true
			for _, id in D.moves[3] do
				m.cds[id] = if id == D.quiet then 0 else now + 4
			end
			m.nextSpecial = 0
		elseif (m.cds[D.quiet] or 0) > now then
			R.asked = nil
			R.landsAt = now + D.quietT
		else
			for _, id in D.moves[3] do
				if id ~= D.quiet then
					m.cds[id] = math.max(m.cds[id] or 0, now + 1)
				end
			end
		end
	end

	-- ── it is told: it sits down, and lets go ──
	local function rest(m: any, root: any)
		Z.state = "rest"
		Z.fight += 1
		F.stand()
		m.busyUntil = math.huge
		m.hum.Health = math.max(1, m.hum.Health)
		F.attr("Slack", nil)
		drop()
		local who = Z.there()
		local first = false
		for _, p in who do
			Z.by[p] = Z.by[p] or 1
			local _, life = X.sessionOf(p)
			if life and life.flags and not life.flags.sky_told then
				life.flags.sky_told = true
				first = true
			end
			X.toast(p, D.empty)
		end
		local long = if first then D.endTime else 5
		R.restAt = os.clock() + long
		F.attr("SkyRest", true)
		show({ rest = long, at = Kit.v3t(root.Position) })
		for _, p in who do
			X.safeFor(p, long + 1)
			if first then
				X.tell(p, { film = D.endFilm, body = m.model })
			end
		end
	end

	function R.step(now: number, m: any, root: any): boolean
		if Z.state == "rest" then
			if now >= R.restAt then
				Z.over(true)
			end
			return true
		elseif Z.state == "turn" then
			if now >= R.fightAt then
				Z.state = "fight"
				show()
				everyone(D.words[R.part].head, D.words[R.part].how)
			end
			return true
		elseif Z.state ~= "fight" then
			return false
		end
		if R.told then
			rest(m, root)
			return true
		end
		if R.part == 1 and count(R.pins) >= #D.pins then
			if not R.heldTill then
				R.heldTill = now + D.held
			elseif now >= R.heldTill then
				R.heldTill = nil
				change(m, root, 2)
				return true
			end
		elseif R.part == 2 then
			pads(now)
			if count(R.pads) >= #D.pads then
				if not R.heldTill then
					R.heldTill = now + 1.6
				elseif now >= R.heldTill then
					R.heldTill = nil
					change(m, root, 3)
					return true
				end
			end
		elseif R.part == 3 then
			quiet(now, m)
		end
		if R.part < 3 and now >= (R.asks or 0) then
			R.asks = now + 1.5
			for _, p in Z.there() do
				pcall(X.play.point, p)
			end
		end
		R.at = now
		return false
	end

	function R.over(won: boolean)
		drop()
		R.heldTill, R.asked = nil, nil
		if won then
			R.kept = nil
		else
			R.kept = { part = R.part, pins = R.pins, pads = R.pads, till = os.clock() + D.keep }
		end
		R.part, R.pins, R.pads, R.press = 1, {}, {}, {}
		for _, p in Z.there() do
			pcall(X.play.point, p)
		end
	end

	-- it is over, and it stays where it sat down: head low, its wheel still. Nobody has to walk past an empty floor
	function R.keep(m: any): boolean
		if m.removed or not m.model or not m.model.Parent then
			return false
		end
		m.hum.Health = m.hum.MaxHealth
		m.busyUntil = math.huge
		m.only = function(): boolean
			return false
		end
		pcall(function()
			m.model:SetAttribute("Boss", nil)
			m.model:SetAttribute("SkyRest", true)
			m.hum.WalkSpeed = 0
		end)
		R.sat = true
		Z.asleep = m
		return true
	end
	-- ── while nobody has told it: it sits there with its head down ──
	function R.sleep(now: number)
		if now < (R.look or 0) then
			return
		end
		R.look = now + 1
		if #Z.there() > 0 then
			R.seen = now
			if not Z.asleep and now >= Z.ready then
				local m = Z.make(mid)
				if m then
					Z.asleep = m
					m.busyUntil = math.huge
					m.only = function(): boolean
						return false
					end
					pcall(function()
						m.model:SetAttribute("SkyRise", 0)
						m.model:SetAttribute("Boss", nil)
						m.hum.WalkSpeed = 0
					end)
					F.set(m, mid)
				end
			end
		elseif Z.asleep and now - (R.seen or 0) > 12 then
			pcall(L.Npcs.removeMonster, Z.asleep)
			Z.asleep = nil
		end
		local m = Z.asleep
		if m and (m.removed or not m.model or not m.model.Parent) then
			Z.asleep = nil
		elseif m and R.sat and now >= Z.ready then
			-- (somebody could wake it again from now on)
			R.sat = nil
			pcall(function()
				m.model:SetAttribute("SkyRise", 0)
				m.model:SetAttribute("SkyRest", nil)
			end)
		end
	end
	function R.wants(p: any): boolean
		local _, life = X.sessionOf(p)
		local n = life and life.flags and tonumber(life.flags.sky_quest) or 0
		return n > D.told or (n == D.told and (tonumber(life.flags.sky_step) or 0) >= 1)
	end

	-- ── what is asked for now ──
	function R.point(p: any): (Vector3?, string?)
		local root = X.here[p]
		if not root or (Z.state ~= "fight" and Z.state ~= "turn") then
			return nil
		end
		local list = if R.part == 1 then D.pins elseif R.part == 2 then D.pads else nil
		local best, far, which = nil, math.huge, 0
		for i, q in list or {} do
			local yes = if R.part == 1 then R.pins[i] else R.pads[i]
			local d = flat(root.Position, at(q))
			if not yes and d < far then
				best, far, which = at(q), d, i
			end
		end
		return best, if not best then nil elseif R.part == 1 then D.words.pins[which] else "Air pad"
	end
	function R.view(out: any)
		out.sub = string.format("%s  ·  part %d of 3", D.title, R.part)
		out.objective = if Z.state == "rest" then D.empty elseif R.part == 3 and os.clock() < R.open then D.words.open else D.words[R.part].how
		out.progress = if R.part == 1 then { have = count(R.pins), need = #D.pins, label = "Pins" } elseif R.part == 2 then { have = count(R.pads), need = #D.pads, label = "Air pads" } else nil
	end
	return R
end

return Last
