--[[
	WHAT EACH CLASS CAN DO ONLY IN ITS FORM (Hunter/Forms.RULE; server/HunterLive/Forms calls it): one
	rule a class, there from the first second, and never a bigger number on the same blow.

	  fighter   the end of a string throws a wave that cuts all it passes
	  mage      a foe a move hits is hit again a beat later, and it leaps to the next one
	  assassin  a dash cuts all it goes through; a kill gives the dash back
	  tanker    everyone near stands behind their guard; the end of a string shakes the ground
	  ranger    a hit goes through and finds two more
	  healer    every hit on a foe mends everyone near

	Its blows go through the same hurt as every other (as a proc: no crit of its own, half in the
	ring, and it never sets itself off). Everyone sees it: { fx = "reign", ev = "form", how = "rule" }.
]]
local FormRules = {}
function FormRules.install(P: any, H: any, L: any, T: any, Data: any): any
	local R: any = {}
	local V = Vector3.new

	-- the Hunter it is, if they still stand and are still in it
	local function of(player: any, on: any): (any, any, any)
		local ch = player.Character
		local h = ch and ch:FindFirstChildOfClass("Humanoid")
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		if not h or not root or h.Health <= 0 or ch ~= on.ch or on.over then
			return nil, nil, nil
		end
		return ch, h, root
	end
	local function say(player: any, on: any, what: string, d: any)
		d.ev, d.how, d.what, d.player, d.class, d.element, d.id2, d.tier = "form", "rule", what, player.UserId, on.class, on.element, on.reign, on.tier
		H.fx("reign", d)
	end
	-- `worth` of plain blows, at this tier
	local function strike(player: any, on: any, m: any, worth: number)
		local life = L.lifeOf(L.sessions[player])
		if life and m.hum.Health > 0 then
			H.as(player, H.hurt, m, H.unit(life) * worth * Data.RULE_BY[on.tier], life, nil, true, on.element)
		end
	end
	local function look(player: any, root: any): Vector3
		local a = P.aimedAt and P.aimedAt(player)
		if a then
			local off = V(a[1] - root.Position.X, 0, a[3] - root.Position.Z)
			if off.Magnitude > 1.5 and off.Magnitude < 1e4 then
				return off.Unit
			end
		end
		return H.flat(root.CFrame.LookVector)
	end

	local C: { [string]: any } = {}
	C.fighter = {
		ender = function(player, on, r)
			task.delay(r.wait, function()
				local _, h, root = of(player, on)
				if not h then
					return
				end
				local at, dir = root.Position, look(player, root)
				local far = r.range + on.tier * 5
				say(player, on, "wave", { at = T.v3t(at), dir = { dir.X, 0, dir.Z }, floor = T.floor(root, h), range = far, width = r.width, time = far / r.speed })
				for _, m in H.along(at, dir, far, r.width) do
					local mp = H.monsterPos(m)
					if mp then
						task.delay(math.max(0, (mp - at).Magnitude) / r.speed, strike, player, on, m, r.worth)
					end
				end
			end)
		end,
	}
	C.mage = {
		hit = function(player, on, r, m, amount, basic, now)
			if basic or now < (on.ruleAt or 0) then
				return
			end
			on.ruleN = if now - (on.ruleT or 0) > r.gap then 1 else (on.ruleN or 0) + 1
			if on.ruleN == 1 then
				on.ruleT = now
			elseif on.ruleN >= r.most then
				on.ruleAt = on.ruleT + r.gap -- (so many at a beat, however many it hits)
			end
			local _ = amount
			task.delay(r.wait, function()
				local _, h = of(player, on)
				local mp = h and H.monsterPos(m)
				if not mp then
					return
				end
				local next = T.nearest(mp, r.leap, { [m] = true })
				local to = next and H.monsterPos(next)
				say(player, on, "echo", { at = T.v3t(mp), to = to and T.v3t(to) or nil })
				strike(player, on, m, r.worth)
				if next then
					strike(player, on, next, r.worth * r.second)
				end
			end)
		end,
	}
	C.assassin = {
		dash = function(player, on, r)
			local _, h, root = of(player, on)
			if not h then
				return
			end
			local from = root.Position
			task.delay(r.wait, function()
				local _, h2, root2 = of(player, on)
				if not h2 then
					return
				end
				local off = V(root2.Position.X - from.X, 0, root2.Position.Z - from.Z)
				local dir = if off.Magnitude > 1 then off.Unit else H.flat(root2.CFrame.LookVector)
				local far = math.clamp(off.Magnitude, 6, 40) + 4
				local list = H.along(from, dir, far, r.width)
				say(player, on, "cut", { at = T.v3t(from), to = T.v3t(from + dir * far), n = #list, spots = T.spots(list, 5) })
				for _, m in list do
					strike(player, on, m, r.worth)
				end
			end)
		end,
		kill = function(player, on)
			local w = H.walking[player]
			if not w then
				return
			end
			local most = w.dodgeMax or 2
			if (w.dodges or 0) < most then
				w.dodges = most
				w.lastDodge = (w.lastDodge or 0) - 1
				-- (their dash is told the way init tells it: Dodges on the body)
				on.ch:SetAttribute("Dodges", w.dodges)
				local _, h, root = of(player, on)
				if h then
					say(player, on, "back", { at = T.v3t(root.Position) })
				end
			end
		end,
	}
	C.tanker = {
		ender = function(player, on, r)
			task.delay(r.wait, function()
				local _, h, root = of(player, on)
				if not h then
					return
				end
				local far = r.range + on.tier * 2
				say(player, on, "quake", { at = T.v3t(root.Position), floor = T.floor(root, h), radius = far })
				for _, m in H.monstersIn(root.Position, far) do
					strike(player, on, m, r.worth)
					if P.small(m) and m.hum.Health > 0 then
						H.stun(m, 0.5)
					end
					if H.provoke and not m.rival then
						H.provoke(m, player, 3)
					end
				end
			end)
		end,
		every = function(player, on, r, now)
			if now < (on.ruleAt or 0) then
				return
			end
			on.ruleAt = now + 1
			local _, h, root = of(player, on)
			if not h then
				return
			end
			local n = 0
			for _, p in H.playersIn(root.Position, r.shield) do
				H.addGuard(p.player, r.guard, 1.4)
				n += 1
			end
			for _, a in H.npcAlliesIn(root.Position, r.shield) do
				H.guardNpc(a, r.guard, 1.4)
			end
			if now >= (on.saidAt or 0) then
				on.saidAt = now + 3
				say(player, on, "shield", { at = T.v3t(root.Position), floor = T.floor(root, h), radius = r.shield, n = n })
			end
		end,
	}
	C.ranger = {
		hit = function(player, on, r, m, _amount, _basic, now)
			if now < (on.ruleAt or 0) then
				return
			end
			on.ruleAt = now + r.gap
			local mp = H.monsterPos(m)
			if not mp then
				return
			end
			local seen = { [m] = true }
			local to = {}
			for _ = 1, r.n do
				local x = T.nearest(mp, r.leap, seen)
				if not x then
					break
				end
				seen[x] = true
				table.insert(to, x)
			end
			if #to == 0 then
				-- (nobody else: it turns in the air and comes back into the same one)
				to[1] = m
			end
			say(player, on, "split", { at = T.v3t(mp), spots = T.spots(to, r.n), back = to[1] == m })
			for _, x in to do
				task.delay(r.wait, strike, player, on, x, if x == m then r.worth * r.alone else r.worth)
			end
		end,
	}
	C.healer = {
		hit = function(player, on, r, m, _amount, _basic, now)
			if now < (on.ruleAt or 0) then
				return
			end
			on.ruleAt = now + r.gap
			local _, h, root = of(player, on)
			local mp = h and H.monsterPos(m)
			if not mp then
				return
			end
			local share = r.heal * Data.RULE_BY[on.tier]
			local to = {}
			for _, p in H.playersIn(root.Position, r.range) do
				H.as(player, H.healPlayer, p, share)
				if #to < 4 then
					table.insert(to, T.v3t(p.root.Position))
				end
			end
			for _, a in H.npcAlliesIn(root.Position, r.range) do
				H.healNpc(a, share)
			end
			say(player, on, "mend", { at = T.v3t(mp), spots = to })
		end,
	}

	local function call(name: string, player: any, on: any, ...: any)
		local set = C[on.class or ""]
		local r = Data.RULE[on.class or ""]
		if set and r and set[name] and not on.ending then
			local ok, err = pcall(set[name], player, on, r, ...)
			if not ok then
				warn("[FormRules] " .. tostring(on.class) .. " " .. name .. ": " .. tostring(err))
			end
		end
	end
	-- a blow or a move of theirs landed
	function R.landed(player: any, on: any, m: any, amount: number, basic: boolean, now: number)
		call("hit", player, on, m, amount, basic, now)
		if m.hum.Health <= 0 and on.fell ~= m then
			on.fell = m
			call("kill", player, on)
		end
	end
	-- every step: a swing begun, a dash begun, and what goes on all the while
	function R.step(player: any, on: any, w: any, now: number)
		local first = not on.seen -- (what they did before it came over them is not asked)
		on.seen = true
		if w.blowId ~= on.blow then
			on.blow = w.blowId
			if w.blowEnd and not first then
				call("ender", player, on)
			end
		end
		if w.lastDodge ~= on.dodge then
			on.dodge = w.lastDodge
			if not first and now - (w.lastDodge or 0) < 0.4 then
				call("dash", player, on)
			end
		end
		call("every", player, on, now)
	end
	return R
end
return FormRules
