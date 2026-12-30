--[[
	LANTERN CANYON OF THE HOLLOW STEPPE (BitLeveling, server). Numbers and words: Hunter/SteppeRules.CANYON; where things
	hang: Hunter/SteppeLand.CANYON; what is seen of it: client/SteppeCanyonView.

	  the leaps     from rim to rim on a beast's back: how far you flew is told, and the first of the day pays
	  the lanterns  four great ones: ride by and they burn for ten minutes, for everybody
	  the eater     comes when all four burn, and puts out one after the other. End it before the last is dark
	  the way down  hanging stones to a shelf, moths on it, the land's best chest behind them, and a wind that lifts you out

		Canyon.install(X) -> C
		C.light(p?, k)  C.come()  C.step(now, dt)  C.idle(now)  C.onTile(t)  C.offTile(t)  C.goal(root)  C.view(p, card, root)
]]
local Canyon = {}

function Canyon.install(X: any): any
	local Land, Kit = X.land, X.Kit
	local D = X.rules.CANYON
	local N = Land.CANYON
	local Camp = require(script.Parent:WaitForChild("SteppeCamp")) :: any
	local G = (require(script.Parent:WaitForChild("SteppeGangs")) :: any).new(X)
	local C: any = { lamps = {}, jumps = {}, gangs = G.list, calm = 0, shelfCalm = 0, best = {} }
	for k, q in N.lamps do
		C.lamps[k] = { q = q, till = 0 }
	end

	local function tellNear(d: any)
		for _, p in X.near(Land.at(-60, 1540, 0), 1500) do
			X.tell(p, { canyon = d })
		end
	end
	local function lit(): number
		local n, now = 0, os.clock()
		for _, l in C.lamps do
			n += if l.till > now then 1 else 0
		end
		return n
	end
	C.lit = lit
	local function color(l: any, on: boolean)
		if l.part and l.part.Parent then
			l.part.Color = if on then Camp.LAMP.lit else Camp.LAMP.out
			local light = l.part:FindFirstChild("Glow")
			if light then
				light.Enabled = on
			end
		end
	end

	-- ── the lanterns ──
	function C.light(p: any?, k: number): boolean
		local l, now = C.lamps[k], os.clock()
		if not l or l.till > now then
			return false
		end
		l.till = now + D.lamp.burns
		color(l, true)
		tellNear({ lit = k })
		if p then
			local worth = X.worth(p, "lamp" .. k)
			X.pay(p, { money = D.lamp.pay * worth, xp = D.lamp.xp * worth, title = lit() .. " OF 4 BURN", text = if lit() < 4 then "Light the rest" else "Something saw it", key = "lamp" })
		end
		if lit() == 4 and now >= C.calm and not C.eater then
			C.come()
		end
		return true
	end
	-- the great moth. It comes to the last lantern somebody lit, on the side where there is ground
	function C.come(): boolean
		if C.busy or C.eater then
			return false
		end
		local E = D.eater
		C.busy = true
		tellNear({ come = E.told })
		task.delay(E.told, function()
			C.busy = nil
			if next(X.here) == nil then
				return
			end
			-- (beside the lantern nearest to somebody)
			local best, bd = C.lamps[3].q, 1e9
			for _, l in C.lamps do
				local _, r = G.near(l.q.x, l.q.z, 1200)
				if r then
					local ax, az = Land.of(r.Position)
					local d = (ax - l.q.x) ^ 2 + (az - l.q.z) ^ 2
					if d < bd then
						best, bd = l.q, d
					end
				end
			end
			local z = best.z + best.side * 40
			local list = { { kind = E.kind, rank = E.rank, x = best.x, z = z, up = 26, aggro = 220 } }
			for i = 1, E.n do
				table.insert(list, { kind = E.with, rank = E.low, x = best.x + (i * 2 - 1 - E.n) * 22, z = z + best.side * 14, up = 20 })
			end
			local function over()
				C.eater, C.eatAt = nil, nil
				C.calm = os.clock() + E.calm
			end
			C.eater = G.make(list, function(g, x, z2)
				local left = lit()
				over()
				for _, p in G.winners(g, x, z2) do
					X.prize(p, "eater", E, "You ended the Light Eater over Lantern Canyon.", if left == 4 then "Every lantern still burns" else left .. " lanterns still burn", "THE LIGHT EATER")
					if X.play then
						X.play.count(p, "lamps")
					end
				end
				tellNear({ won = true })
			end)
			if #C.eater.list == 0 then
				C.eater = nil
				return
			end
			C.eater.gone = over
			C.eatAt = os.clock() + E.every
		end)
		return true
	end
	local function stepEater(now: number)
		if not C.eater or not C.eatAt or now < C.eatAt then
			return
		end
		C.eatAt = now + D.eater.every
		-- (the lantern farthest from the fight goes first: you see it from where you stand)
		local at, pick, pd = C.eater.at, nil, -1
		for k, l in C.lamps do
			if l.till > now then
				local d = math.abs(l.q.x - at[1])
				if d > pd then
					pick, pd = k, d
				end
			end
		end
		if pick then
			local l = C.lamps[pick]
			l.till = 0
			color(l, false)
			tellNear({ ate = pick, left = lit() })
		end
		if lit() == 0 then
			local who = X.near(Land.at(at[1], at[2], 0), 500)
			G.away(C.eater)
			for _, p in who do
				X.toast(p, "It ate every light. Light them again and it comes back.")
			end
			C.calm = now + 20
			C.darkTill = now + 8 -- (whoever stands by one lights it again, but not at once: you see that it won)
		end
	end

	-- ── the leaps ──
	-- (they were carried somewhere: that was no leap)
	function C.moved(p: any)
		C.jumps[p] = nil
	end
	local function over(now: number)
		for p, root in X.here do
			if not root.Parent then
				C.jumps[p] = nil
				continue
			end
			local x, z, y = Land.of(root.Position)
			if x < Land.CRACK[1][1] or x > Land.CRACK[#Land.CRACK][1] or math.abs(z - (Land.crackAt(x))) > 220 then
				C.jumps[p] = nil
				continue
			end
			local high = y - (Land.y(x, z))
			if Land.solid(x, z) and high > -3 and high < 9 then
				local side = if z > (Land.crackAt(x)) then 1 else -1
				local j = C.jumps[p]
				local ch = p.Character
				if j and j.side ~= side and now - j.t < D.leap.within and ch and ch:GetAttribute("Mounted") ~= nil then
					local far = math.floor(math.sqrt((x - j.x) ^ 2 + (z - j.z) ^ 2) + 0.5)
					local b, key = X.book(p), Land.ID .. "_leap"
					local first = b[key] ~= X.today()
					b[key] = X.today()
					local was = C.best[p] or 0
					C.best[p] = math.max(was, far)
					X.tell(p, { canyon = { leap = far } })
					if first then
						X.pay(p, { money = D.leap.pay, xp = D.leap.xp, title = "OVER THE CANYON", text = far .. " studs through the air", key = "leap" })
					elseif far > was then
						X.toast(p, "A leap of " .. far .. " studs. Your longest on this ride.")
					end
				end
				C.jumps[p] = { side = side, t = now, x = x, z = z }
			end
		end
	end

	-- ── down there ──
	local function below(now: number)
		local s, d = N.shelf, N.deep
		for p, root in X.here do
			if root.Parent then
				local x, z, y = Land.of(root.Position)
				if y < N.floor + 26 and y > N.floor - 4 and math.abs(x - (s.x + d.x) / 2) < 200 and math.abs(z - s.z) < 90 then
					if now >= C.shelfCalm and not C.guards and math.abs(x - s.x) < D.guards.reach then
						C.shelfCalm = now + D.guards.calm
						local list = {}
						for i = 1, D.guards.n do
							list[i] = { kind = D.guards.kind, rank = D.guards.rank, x = s.x + 8 + i * 10, z = s.z + (i % 2 * 2 - 1) * 14, up = N.floor - (Land.y(s.x, s.z)) + 6, hang = N.floor - (Land.y(s.x, s.z)), aggro = 90 }
						end
						C.guards = G.make(list, function()
							C.guards = nil
						end)
						C.guards.gone = function()
							C.guards = nil
						end
						if #C.guards.list == 0 then
							C.guards = nil
						end
					end
					local lx, lz = N.lift.x, N.lift.z
					if math.sqrt((x - lx) ^ 2 + (z - lz) ^ 2) < D.lift then
						X.put(p, N.top.x - 40, N.top.z, Land.at(N.top.x + 200, N.top.z, 0))
						X.safeFor(p, 2)
						X.tell(p, { gust = 0 })
						X.toast(p, "The wind lifts you out.")
					end
				end
			end
		end
	end

	-- ── what stands there with the ground ──
	function C.onTile(t: any)
		for k, l in C.lamps do
			local ti, tj = Land.tileOf(l.q.x, l.q.z)
			if ti == t.ti and tj == t.tj then
				l.part = Camp.lamp(t.model, l.q)
				local glow = Instance.new("PointLight")
				glow.Name, glow.Range, glow.Brightness, glow.Color, glow.Enabled = "Glow", 60, 1.6, Camp.LAMP.lit, false
				glow.Parent = l.part
				color(l, l.till > os.clock())
			end
		end
		local ti, tj = Land.tileOf(N.home.x, N.home.z)
		if ti == t.ti and tj == t.tj then
			C.gate(t.model)
		end
		ti, tj = Land.tileOf(N.deep.x, N.deep.z)
		if ti == t.ti and tj == t.tj and X.play then
			X.play.chest(t.model, "deep", { N.deep.x, N.deep.z, N.deep.y, def = D.chest })
		end
		ti, tj = Land.tileOf(N.lift.x, N.lift.z)
		if ti == t.ti and tj == t.tj then
			Camp.lift(t.model, N.lift.x, N.floor, N.lift.z)
		end
	end
	-- the way back, where the trail meets the canyon: nobody has to ride to the camp first
	function C.gate(parent: Instance)
		local q = N.home
		Camp.posts(parent, q.x, q.z, 8.4)
		Kit.board(parent, {
			name = "CanyonHome", at = CFrame.new(Land.at(q.x, q.z, 5.2)) * CFrame.Angles(0, math.pi, 0), size = Vector3.new(7.4, 4.2, 0.4), fixed = true, text = "WIND GATE\nBack to the city",
			color = Color3.fromRGB(80, 156, 255), action = "Go back", object = "The city", hold = 0.4, reach = 11, onUse = function(p: any)
				X.home(p, "The wind gate brings you back to the city.")
			end,
		})
	end
	function C.offTile(t: any)
		for _, l in C.lamps do
			local ti, tj = Land.tileOf(l.q.x, l.q.z)
			if ti == t.ti and tj == t.tj then
				l.part = nil
			end
		end
		local ti, tj = Land.tileOf(N.deep.x, N.deep.z)
		if ti == t.ti and tj == t.tj and X.play then
			X.play.chests.deep = nil
		end
	end

	-- (somebody took the job: it comes for them too, soon after the last one ended)
	function C.ask()
		C.calm = math.min(C.calm, os.clock() + 6)
		if lit() == 4 and not C.eater then
			task.delay(6, function()
				if lit() == 4 then
					C.come()
				end
			end)
		end
	end
	-- where the job sends somebody: the nearest lantern that is out, and then the thing itself
	function C.goal(root: any): any
		if C.eater then
			return { x = C.eater.at[1], z = C.eater.at[2], name = D.eater.name }
		end
		local best, bd = nil, 1e9
		for _, l in C.lamps do
			if l.till <= os.clock() and root then
				local d = Kit.flat(root.Position, Land.at(l.q.x, l.q.z, 0))
				if d < bd then
					best, bd = { x = l.q.x, z = l.q.z, name = "A dark lantern" }, d
				end
			end
		end
		return best or { x = C.lamps[3].q.x, z = C.lamps[3].q.z, name = "The canyon" }
	end
	-- the card on the right while you are there
	function C.view(_p: any, card: any, root: any): boolean
		local x, z = Land.of(root.Position)
		if Land.offCrack(x, z) > 350 then
			return false
		end
		local n = lit()
		if C.eater then
			card.title, card.sub = D.eater.name, "It eats the light. End it."
			card.progress = { have = n, need = 4, label = "Lanterns still burning" }
		else
			card.sub = if n == 0 then "Four great lanterns are out" elseif n < 4 then "Light the others too" else "All four burn"
			card.progress = { have = n, need = 4, label = "Great lanterns" }
		end
		return true
	end

	local lookAt = 0
	function C.step(now: number, dt: number)
		G.step(now)
		stepEater(now)
		over(now)
		if now >= lookAt then
			lookAt = now + 0.2
			below(now)
			for k, l in C.lamps do
				if l.till <= now then
					if l.till > 0 then
						l.till = 0
						color(l, false)
					end
					local p = G.near(l.q.x, l.q.z, D.lamp.reach)
					if p and not C.eater and now >= (C.darkTill or 0) then
						C.light(p, k)
					end
				end
			end
		end
		local _ = dt
	end
	function C.idle(_now: number)
		G.close()
		C.jumps, C.best = {}, {}
	end
	return C
end

return Canyon
