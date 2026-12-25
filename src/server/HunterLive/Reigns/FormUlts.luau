--[[
	THE SIX CLASSES' SECOND ULTIMATES, which only exist while the form is on (BitLeveling, ORIGINAL;
	Hunter/Forms says what they are). Plays of server/HunterLive/Plays like any other: every blow goes
	through c.hit, so through Hunter/Scaling. client/FormFx draws each `say`.
		FormUlts.install(P, H, T, R, F)     P.R.form_class(c, ab, form)
	The Monarchs' own are beside their other moves: `awake` in server/HunterLive/Reigns/<Name>.
]]
local FormUlts = {}

function FormUlts.install(P: any, H: any, T: any, _R: any, F: any)
	local V = Vector3.new
	local flat = H.flat
	local U: { [string]: (any, any) -> () } = {}

	-- where they aim now, on the ground, while a move they steer goes on
	local function aimed(c: any, range: number): Vector3
		local a = F.aims[c.player]
		local pos = c.root.Position
		if a and os.clock() - a.t < 0.8 then
			return H.aimPoint(a.aim, pos, P.facing(c), range)
		end
		-- (nobody pointing: on the foe nearest in front, as a phone's aim does it)
		local m = P.picked(c, nil, range)
		local mp = m and H.monsterPos(m)
		return if mp then V(mp.X, pos.Y, mp.Z) else pos + P.facing(c) * math.min(range, 24)
	end
	F.aimed = aimed

	-- ── FIGHTER: a blade three storeys long. Down, round, and from above ──
	function U.skyline(c, ab)
		local done, token = 0, 0
		local n = ab.presses
		local function blow(aim: any)
			done += 1
			token += 1
			local k, mine = done, token
			local pos, look = c.root.Position, P.facing(c)
			local m = P.picked(c, aim, ab.range)
			local mp = m and H.monsterPos(m)
			if mp and (mp - pos).Magnitude > 1 then
				look = flat(mp - pos)
			end
			if k == 1 then
				T.safe(c, 0.3)
				c.say("raise", { at = pos, dir = look, to = pos + look * ab.range, k = 1 })
				c.after(0.24, function()
					c.all(H.along(pos, look, ab.range, ab.width), 0.25, pos)
					c.say("fall", { at = pos, dir = look, to = pos + look * ab.range, radius = ab.width })
				end)
			elseif k == 2 then
				T.safe(c, 0.45)
				c.say("raise", { at = pos, dir = look, k = 2, radius = ab.radius })
				c.after(0.16, function()
					c.all(H.monstersIn(c.root.Position, ab.radius), 0.23, c.root.Position, true)
					c.say("round", { at = c.root.Position, dir = look, radius = ab.radius })
				end)
			else
				T.safe(c, 0.95)
				local at = if mp then mp else pos + look * math.min(ab.range, 18)
				c.say("leap", { at = pos, to = at, dir = look, time = 0.5, radius = ab.radius })
				c.after(0.5, function()
					local off = V(at.X - c.root.Position.X, 0, at.Z - c.root.Position.Z)
					if off.Magnitude > 4 then
						local dest = c.root.Position + off.Unit * H.clearDistance(c.root.Position, off.Unit, off.Magnitude - 3)
						c.ch:PivotTo(CFrame.lookAt(dest, dest + off.Unit))
					end
					c.all(H.monstersIn(at, ab.radius * 1.15), 0.37, at)
					c.say("crash", { at = at, dir = look, radius = ab.radius * 1.15 })
				end)
			end
			if done < n then
				c.again(ab.window, if k == 1 then "ROUND" else "DOWN", function(aim2)
					if token == mine then
						blow(aim2)
					end
				end)
				c.after(ab.window + 0.05, function()
					if token == mine and done < n then
						blow(nil)
					end
				end)
			else
				c.stopWaiting()
			end
		end
		blow(c.aim)
	end

	-- ── MAGE: a pillar of light that goes where they look ──
	function U.skydown(c, ab)
		local ticks = math.floor(ab.duration / ab.tick + 0.5)
		c.msg.steer = ab.duration
		local at = T.at(c, ab.range, ab.radius)
		local k = 0
		c.say("open", { at = at, radius = ab.radius, time = ab.duration })
		c.run(ab.duration + 0.3, ab.tick, function()
			k += 1
			local want = aimed(c, ab.range)
			local off = V(want.X - at.X, 0, want.Z - at.Z)
			local step = 30 * ab.tick
			at = if off.Magnitude > step then at + off.Unit * step else V(want.X, at.Y, want.Z)
			c.all(H.monstersIn(at, ab.radius), 0.72 / ticks, at, k > 1)
			c.say("walk", { at = at, radius = ab.radius, k = k })
			return k < ticks
		end, function()
			c.all(H.monstersIn(at, ab.radius * 2), 0.28, at)
			c.say("close", { at = at, radius = ab.radius * 2 })
		end)
	end

	-- ── ASSASSIN: nine cuts on nine foes, and nothing to hit back at ──
	function U.doors(c, ab)
		local pos = c.root.Position
		local last = P.picked(c, c.aim, ab.range)
		local gap = 0.1
		T.safe(c, ab.count * gap + 0.45)
		local seen: { [any]: number } = {}
		c.say("vanish", { at = pos, time = ab.count * gap + 0.1 })
		local from = pos
		for i = 1, ab.count - 1 do
			c.after(i * gap, function()
				-- (the one cut least, and of those the nearest: nine foes, or nine on one)
				local best, bd = nil, math.huge
				for _, m in H.monstersIn(pos, ab.range) do
					local mp = H.monsterPos(m)
					if mp and m.hum.Health > 0 then
						local d = (seen[m] or 0) * 1000 + (mp - from).Magnitude
						if d < bd then
							best, bd = m, d
						end
					end
				end
				if not best then
					return
				end
				seen[best] = (seen[best] or 0) + 1
				local mp = H.monsterPos(best)
				c.hit(best, 0.09, from, true)
				for _, x in H.monstersIn(mp, ab.radius) do
					if x ~= best then
						c.hit(x, 0.045, from, true)
					end
				end
				c.say("cut", { at = from, to = mp, k = i })
				from = mp
			end)
		end
		c.after(ab.count * gap + 0.12, function()
			local m = if last and last.hum.Health > 0 then last else T.nearest(c.root.Position, ab.range)
			local mp = m and H.monsterPos(m)
			local here = c.root.Position
			local dir = c.look
			if mp then
				local off = V(mp.X - here.X, 0, mp.Z - here.Z)
				if off.Magnitude > 4 then
					dir = off.Unit
					local dest = here + dir * H.clearDistance(here, dir, off.Magnitude + 4)
					c.ch:PivotTo(CFrame.lookAt(dest, dest - dir))
				end
				c.hit(m, 0.28, here)
				for _, x in H.monstersIn(mp, ab.radius) do
					if x ~= m then
						c.hit(x, 0.14, here, true)
					end
				end
			end
			c.say("ninth", { at = mp or here, dir = dir, to = c.root.Position, radius = ab.radius })
		end)
	end

	-- ── TANKER: all of them to you, and all of it back ──
	function U.stand(c, ab)
		local kept, full = 0, c.h.MaxHealth * 0.5
		c.say("plant", { at = c.root.Position, radius = ab.radius, time = ab.duration })
		c.onStruck(ab.duration, function(m: any, amount: number): number
			kept = math.min(full, kept + amount)
			local mp = H.monsterPos(m)
			c.say("took", { at = c.root.Position, to = mp, k = math.floor(kept / full * 5) })
			return amount * 0.25
		end)
		local function pull()
			local at = c.root.Position
			for _, m in H.monstersIn(at, ab.radius * 1.4) do
				H.provoke(m, c.player, 1.6)
				local mp = H.monsterPos(m)
				if P.small(m) and mp and (mp - at).Magnitude > 7 then
					H.push(m, at, { pull = true })
				end
			end
		end
		pull()
		local k = 0
		c.run(ab.duration + 0.1, 1, function()
			k += 1
			if k < ab.duration then
				pull()
				c.all(H.monstersIn(c.root.Position, ab.radius * 0.6), 0.05, c.root.Position, true)
				c.say("beat", { at = c.root.Position, radius = ab.radius * 0.6, k = k })
				return true
			end
			return false
		end, function(ok: boolean)
			if ok then
				local at = c.root.Position
				local back = kept / full
				c.all(H.monstersIn(at, ab.radius * 1.4), 0.45 + 0.55 * back, at)
				c.say("giveback", { at = at, radius = ab.radius * 1.4, k = math.floor(1 + back * 4) })
			end
		end)
	end

	-- ── RANGER: one arrow as long as a street ──
	function U.arrow(c, ab)
		local t0 = os.clock()
		local over = false
		c.msg.hold, c.msg.steer = ab.hold, ab.hold + 0.4
		c.say("draw", { at = c.root.Position, dir = c.look, time = ab.hold })
		local function loose(aim: any)
			if over then
				return
			end
			over = true
			c.stopWaiting()
			local held = math.clamp((os.clock() - t0) / ab.hold, 0, 1)
			local pos = c.root.Position
			local dir = P.facing(c)
			local m = P.picked(c, aim, ab.range)
			local mp = m and H.monsterPos(m)
			if mp and (mp - pos).Magnitude > 2 then
				dir = flat(mp - pos)
			end
			local far = ab.range * (0.55 + 0.45 * held)
			c.all(H.along(pos, dir, far, ab.width * (0.6 + 0.6 * held)), 0.25 + 0.35 * held, pos)
			c.say("loose", { at = pos, to = pos + dir * far, dir = dir, stage = 1 + math.floor(held * 2 + 0.05), radius = ab.width })
			-- (and the rain along its way, back towards you)
			for i = 1, 5 do
				c.after(0.4 + i * 0.13, function()
					local at = pos + dir * (math.min(far, 70) * (1 - (i - 1) / 5.5))
					c.all(H.monstersIn(at, 9), 0.08, at, true)
					c.say("rain", { at = at, radius = 9, k = i })
				end)
			end
		end
		P.hold(c, ab.hold, loose)
		c.after(ab.hold + 0.25, function()
			loose(nil)
		end)
	end

	-- ── HEALER: three rings of morning ──
	function U.light(c, ab)
		c.say("dawn", { at = c.root.Position, radius = ab.radius, time = 0.4 })
		for k = 1, ab.count do
			c.after(0.35 + (k - 1) * ab.tick, function()
				local at = c.root.Position
				local r = ab.radius * (0.4 + 0.2 * k)
				c.all(H.monstersIn(at, r), 1 / ab.count, at, k < ab.count)
				for _, p in H.playersIn(at, r) do
					H.healPlayer(p, 0.05 + 0.02 * k)
				end
				for _, a in H.npcAlliesIn(at, r) do
					H.healNpc(a, 0.05 + 0.02 * k)
				end
				c.say("ring", { at = at, radius = r, k = k })
			end)
		end
	end

	P.R.form_class = function(c: any, ab: any, form: string)
		U[form](c, ab)
	end
end

return FormUlts
