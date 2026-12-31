--[[
	WHAT A QUEST OF THE SHATTERED SKY ASKS OF YOUR HANDS (BitLeveling, server; beside SkyPlay, which keeps who is at which
	quest and step). A step's `go` names one of these; places and numbers are the step's own (Hunter/SkyRules.QUESTS):

	  mirrors   three salt mirrors on an island. Each turn is a step of 45 degrees; one that points right is locked
	  trail     a trail of bubbles from pool to pool. Too slow, and the next pool shows a fresh ring; at the last one
	            you stand still in the ring until somebody comes up
	  guard     the guardian of the place is met and stands down (HunterLive/SkyGuard says so)
	  cart      a cart that rolls while you walk beside it. A shadow comes down on it at each stop: ring the bell that
	            is lit, in time; at the last stop shut its cover
	  gust pick the upper road's: HunterLive/SkyTasks
	  hunt gather race old show    the first ten islands': HunterLive/SkyEarly

		Deeds.install(X) -> D        D.GO[go] = true
		D.point(p, step)             where the light stands now. -> place?, name?, isle?
		D.tick(p, root, step, now)   ten times a second. -> true: this step is done
		D.use(p, what, n)            somebody's hand on a mirror, a bell, the cart (its prompts call it; tests too)
		D.clear(p)                   another step, or gone
	All of it is each player's own: two who turn the same mirror each turn their own.
]]
local Deeds = {}
local V = Vector3.new

function Deeds.install(X: any): any
	local Land, Rules, Kit = X.land, X.rules, X.Kit
	local D: any = { GO = { mirrors = true, trail = true, guard = true, cart = true, gust = true, pick = true, hunt = true, gather = true, race = true, old = true, show = true }, at = {}, more = {} }
	;(require(script.Parent:WaitForChild("SkyTasks")) :: any).install(X, D)
	;(require(script.Parent:WaitForChild("SkyEarly")) :: any).install(X, D)

	local function place(id: string, x: number, z: number, up: number?): Vector3
		local I = Land.BY[id]
		return Land.world(I.x + x, I.y + (up or 0), I.z + z)
	end
	-- the step somebody is at, and what they have done of it
	local function mine(p: any, s: any): any
		local a = D.at[p]
		if not a or a.s ~= s then
			a = { s = s, t0 = os.clock() }
			D.at[p] = a
			if s.go == "mirrors" then
				a.turn, a.lit = table.clone(s.start), {}
			elseif s.go == "trail" then
				a.k, a.till = 1, nil
			elseif s.go == "cart" then
				a.leg, a.state = 1, "wait"
			elseif D.more[s.go] then
				D.more[s.go].begin(p, s, a)
			end
			a.new = true
		end
		return a
	end
	local function step(p: any): any
		local q, k = X.play.quest(p)
		local s = q and k > 0 and q.steps[k]
		return if s and D.GO[s.go] then s else nil
	end
	local function show(p: any, d: any)
		d.deed = d.deed or true
		X.tell(p, d)
	end

	-- ── mirrors ──
	local function mirrors(p: any, s: any, a: any)
		local list = {}
		for i, m in s.at do
			list[i] = { at = Kit.v3t(place(s.isle, m[1], m[2], s.up)), turn = a.turn[i], lit = a.lit[i] == true, to = Kit.v3t(D.aim(s, i)) }
		end
		show(p, { deed = "mirrors", list = list, look = s.look })
	end
	-- what a mirror has to point at: the next one, and the last one at the way home
	function D.aim(s: any, i: number): Vector3
		local n = s.at[i + 1]
		if s.out then
			return place(s.isle, s.at[i][1] * 1.9, s.at[i][2] * 1.9, s.up)
		elseif n then
			return place(s.isle, n[1], n[2])
		end
		local I = Land.BY[s.last]
		return Land.world(I.x, I.y, I.z)
	end

	-- ── a trail ──
	local function pool(s: any, k: number): Vector3
		local q = s.at[k]
		return place(s.isle, q[1], q[2])
	end
	local function trail(p: any, s: any, a: any)
		local from = if a.k > 1 then pool(s, a.k - 1) else nil
		show(p, { deed = "trail", at = Kit.v3t(pool(s, a.k)), from = from and Kit.v3t(from) or nil, last = a.k == #s.at, hold = a.hold and s.hold or nil, r = s.r })
	end

	-- ── the cart ──
	local function stop(s: any, k: number): Vector3
		local q = s.at[k]
		return place(s.isle, q[1], q[2])
	end
	local function cart(p: any, s: any, a: any, extra: any?)
		local d: any = extra or {}
		d.deed = "cart"
		d.from, d.to = Kit.v3t(stop(s, a.leg)), Kit.v3t(stop(s, math.min(a.leg + 1, #s.at)))
		d.k, d.state, d.rolls = a.gone or 0, a.state, a.rolls == true
		d.speed = s.speed
		d.bell = if a.state == "dive" then a.bell else nil
		show(p, d)
	end
	function D.cartAt(s: any, a: any): Vector3
		local A, B = stop(s, a.leg), stop(s, math.min(a.leg + 1, #s.at))
		local d = B - A
		return if d.Magnitude < 1 then A else A + d.Unit * math.min(a.gone or 0, d.Magnitude)
	end

	-- ── where the light stands ──
	function D.point(p: any, s: any): (Vector3?, string?, string?)
		local a = mine(p, s)
		if D.more[s.go] and D.more[s.go].wide then
			return D.more[s.go].point(p, s, a)
		elseif X.isle[p] ~= s.isle then
			local q = s.at and s.at[1] or { 0, 0 }
			return place(s.isle, q[1], q[2]), s.name, s.isle
		end
		if s.go == "mirrors" then
			for i, m in s.at do
				if not a.lit[i] then
					return place(s.isle, m[1], m[2]), (s.each or "Mirror ") .. i, s.isle
				end
			end
		elseif s.go == "trail" then
			return pool(s, a.k), s.name, s.isle
		elseif s.go == "cart" then
			if a.state == "dive" then
				local b = s.bells[a.bell]
				return place(s.isle, b[1], b[2]), "The bell", s.isle
			end
			return D.cartAt(s, a), if a.state == "cover" then "Shut the cover" else s.name, s.isle
		elseif s.go == "guard" then
			local Z = X.guard and X.guard.of[s.kind]
			if Z and Z.more then
				local at, name = Z.more.point(p)
				if at then
					return at, name, s.isle
				end
			end
			local q = s.at and s.at[1] or { 0, 0 }
			return place(s.isle, q[1], q[2]), s.name, s.isle
		elseif D.more[s.go] then
			return D.more[s.go].point(p, s, a)
		end
		return nil
	end

	-- ── ten times a second ──
	function D.tick(p: any, root: any, s: any, now: number): boolean
		local a = mine(p, s)
		if D.more[s.go] and D.more[s.go].wide then
			return D.more[s.go].tick(p, root, s, a, now) -- (it goes on over the stones, too)
		end
		if X.isle[p] ~= s.isle then
			a.new = true
			return false
		end
		if a.new then
			a.new = nil
			if s.go == "mirrors" then
				mirrors(p, s, a)
			elseif s.go == "trail" then
				a.till = now + s.secs + 12
				trail(p, s, a)
			elseif s.go == "cart" then
				cart(p, s, a)
			end
		end
		if s.go == "mirrors" then
			return now > (a.doneAt or now + 9)
		elseif s.go == "guard" then
			return X.guard ~= nil and X.guard.won(p, s.kind, a.t0)
		elseif s.go == "trail" then
			local at = pool(s, a.k)
			local d = Kit.flat(root.Position, at)
			if a.k == #s.at then
				-- (the last one: stand still in it)
				if d < s.r then
					if not a.hold then
						a.hold = now + s.hold
						trail(p, s, a)
					elseif now >= a.hold then
						show(p, { deed = "up", at = Kit.v3t(at) })
						return true
					end
				elseif a.hold then
					a.hold = nil
					trail(p, s, a)
				end
				return false
			end
			if d < s.r then
				a.k += 1
				a.till = now + s.secs
				show(p, { deed = "pop", at = Kit.v3t(at) })
				trail(p, s, a)
				X.play.point(p)
			elseif now > (a.till or now + 1) then
				-- (lost it: a fresh ring comes up in the pool before)
				a.k = math.max(1, a.k - 1)
				a.till = now + s.secs + 6
				X.toast(p, s.late)
				trail(p, s, a)
				X.play.point(p)
			end
			return false
		elseif s.go == "cart" then
			local dt = math.clamp(now - (a.last or now), 0, 0.5)
			a.last = now
			local at = D.cartAt(s, a)
			local far = Kit.flat(root.Position, at)
			if a.state == "wait" or a.state == "roll" then
				local rolls = far < s.near
				local long = (stop(s, a.leg + 1) - stop(s, a.leg)).Magnitude
				if rolls ~= a.rolls then
					a.rolls = rolls
					a.state = if rolls then "roll" else "wait"
					cart(p, s, a)
				end
				if rolls then
					a.gone = math.min(long, (a.gone or 0) + s.speed * dt)
					if a.gone >= long * (if a.leg < #s.at - 1 then 0.62 else 1) and not a.dived then
						a.dived, a.rolls = true, false
						if a.leg < #s.at - 1 then
							-- (a bird: the bell on the other side is lit)
							a.state, a.bell, a.till = "dive", (a.leg - 1) % #s.bells + 1, now + s.secs
							cart(p, s, a, { left = s.secs })
							X.toast(p, "A bird! Ring the lit bell.")
						else
							a.state, a.till = "cover", now + s.secs
							cart(p, s, a, { left = s.secs })
							X.toast(p, "The fruit shakes. Shut the cover!")
						end
						X.play.point(p)
						return false
					end
					if a.gone >= long and a.leg < #s.at - 1 then
						a.leg += 1
						a.gone, a.dived = 0, nil
						cart(p, s, a)
						X.play.point(p)
					end
				end
				return false
			end
			if now > a.till then
				-- (spilled: back to the last stop, with fresh jars)
				a.state, a.gone, a.dived, a.rolls = "wait", 0, nil, nil
				show(p, { deed = "spill", at = Kit.v3t(at) })
				cart(p, s, a)
				X.toast(p, s.late)
				X.play.point(p)
			end
			return a.state == "shut"
		elseif D.more[s.go] then
			return D.more[s.go].tick(p, root, s, a, now)
		end
		return false
	end

	-- ── a hand on it ──
	function D.use(p: any, what: string, n: number): boolean
		local s = step(p)
		local root = X.here[p]
		local a = s and root and mine(p, s)
		if not a then
			if what == "mirror" then
				X.toast(p, if X.isle[p] == "I28" then "A mirror of polished salt. The whale reads them from below." else "An old air pad. It points where the wind may go.")
			elseif what == "bell" then
				show(p, { deed = "ring", n = n })
			end
			return false
		end
		if what == "mirror" and s.go == "mirrors" and s.at[n] and not a.lit[n] then
			if Kit.flat(root.Position, place(s.isle, s.at[n][1], s.at[n][2])) > 22 then
				return false
			end
			a.turn[n] = (a.turn[n] + 1) % 8
			if a.turn[n] == 0 then
				a.lit[n] = true
				local all = true
				for i in s.at do
					all = all and a.lit[i] == true
				end
				if all then
					a.doneAt = os.clock() + 1.6
				end
				X.toast(p, if all then s.all or "The whale can read it now." else "That one is right.")
			end
			mirrors(p, s, a)
			X.play.point(p)
			return true
		elseif what == "bell" then
			show(p, { deed = "ring", n = n })
			if s.go == "cart" and a.state == "dive" then
				if n == a.bell then
					a.state, a.rolls = "wait", nil
					cart(p, s, a)
					X.toast(p, "It turned away. Go on!")
					X.play.point(p)
					return true
				end
				X.toast(p, "Not that one. The lit one!")
			end
			return false
		elseif what == "cart" and s.go == "cart" and a.state == "cover" then
			if Kit.flat(root.Position, D.cartAt(s, a)) > 20 then
				return false
			end
			a.state = "shut"
			a.till = math.huge
			cart(p, s, a)
			return true
		elseif D.more[s.go] and D.more[s.go].use then
			return D.more[s.go].use(p, root, s, a, what, n)
		end
		return false
	end
	-- (is the light over Reef Door this one's work already?)
	function D.light(p: any): boolean
		local q, k = X.play.quest(p)
		for i, d in Rules.QUESTS do
			if d.steps[1].go == "mirrors" then
				local n = q and table.find(Rules.QUESTS, q) or #Rules.QUESTS + 1
				return n > i or (n == i and k > 1)
			end
		end
		return false
	end
	function D.clear(p: any)
		if D.at[p] then
			D.at[p] = nil
			X.tell(p, { deed = "none", light = D.light(p) })
		end
	end

	-- ── with the ground: what can be turned and rung stands there for everybody ──
	local function hand(t: any, name: string, at: Vector3, action: string, object: string, use: (any) -> ()): any
		local box = Instance.new("Part")
		box.Name = name
		box.Anchored, box.CanCollide, box.CanTouch, box.CanQuery, box.Transparency = true, false, false, false, 1
		box.Size = V(1, 1, 1)
		box.CFrame = CFrame.new(at)
		box.Parent = t.model
		local pp = Instance.new("ProximityPrompt")
		pp.Name, pp.ActionText, pp.ObjectText = "Use", action, object
		pp.HoldDuration, pp.MaxActivationDistance, pp.RequiresLineOfSight = 0.1, 14, false
		pp.Parent = box
		pcall(function()
			pp.Triggered:Connect(use)
		end)
		return pp
	end
	-- (the cover can be shut only while there is a cart with fruit over it)
	local cover: any = nil
	local secondAt = 0
	function D.step(now: number)
		if D.oldStep and now >= secondAt then
			secondAt = now + 0.5
			D.oldStep(now)
			D.hints(now)
		end
		if cover then
			local on = false
			for _, a in D.at do
				on = on or a.state == "cover"
			end
			if cover.Enabled ~= on then
				cover.Enabled = on
			end
		end
	end
	function D.onIsle(t: any)
		for _, q in Rules.QUESTS do
			for _, s in q.steps do
				if s.isle == t.isle.id and s.go == "mirrors" then
					for i, m in s.at do
						hand(t, "SkyMirror" .. i, place(s.isle, m[1], m[2], 3.4), "Turn", s.thing or "Salt mirror", function(p)
							D.use(p, "mirror", i)
						end)
					end
				elseif s.isle == t.isle.id and s.go == "cart" then
					for i, b in s.bells do
						hand(t, "SkyBell" .. i, place(s.isle, b[1], b[2], 3.6), "Ring", "Bell", function(p)
							D.use(p, "bell", i)
						end)
					end
					local e = s.at[#s.at]
					cover = hand(t, "SkyCover", place(s.isle, e[1], e[2], 3.4), "Shut the cover", "Miri's cart", function(p)
						D.use(p, "cart", 1)
					end)
				elseif s.isle == t.isle.id and D.more[s.go] and D.more[s.go].onIsle then
					D.more[s.go].onIsle(t, s, hand)
				end
			end
		end
	end
	function D.offIsle(t: any)
		if cover and cover:IsDescendantOf(t.model) then
			cover = nil
		end
	end
	function D.left(p: any)
		D.at[p] = nil
	end
	return D
end

return Deeds
