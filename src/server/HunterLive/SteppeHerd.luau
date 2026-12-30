--[[
	THE STANDING HERD OF THE HOLLOW STEPPE (BitLeveling, server). Seventy horses of stone (Hunter/SteppeLand.HERD), and one of
	them breathes: which one changes every time. Lay a hand on it and it wakes, made of light, and runs round the others.
	Stay beside it long enough and it trusts you. Numbers: Hunter/SteppeRules.HERD; what is seen: client/SteppeHerdView.

		local H = Herd.install(X)
		H.pick(k?)   H.wake(p) -> error?   H.step(now, dt)  H.idle(now)  H.onTile(t)  H.offTile(t)  H.gone(p)
		H.view(p, card, root) -> boolean   H.at -> its place, H.run { t0, from, by = { player = seconds } } while it is awake
]]
local V = Vector3.new
local Herd = {}

function Herd.install(X: any): any
	local Land, Kit = X.land, X.Kit
	local D, N = X.rules.HERD, Land.HERD
	local rng = Random.new()
	local mid = Land.at(N.x, N.z, 0)
	local H: any = { calm = 0, run = nil, k = nil }

	local function near(): { any }
		return X.near(mid, D.near)
	end
	local function tell(d: any)
		for _, p in near() do
			X.tell(p, { herd = d })
		end
	end
	-- where its chest is, and the word for a client
	local function chest(t: any): Vector3
		return Land.at(t.x, t.z, 6 * t.s)
	end
	function H.pick(k: number?)
		local pick = k
		while not pick do
			local n = N.alive[rng:NextInteger(1, #N.alive)]
			pick = if n ~= H.k or #N.alive < 2 then n else nil
		end
		H.k, H.t = pick, N.things[pick]
		H.at = chest(H.t)
		H.spot()
	end
	-- the hand you lay on it: a prompt at its chest, there with its ground
	function H.spot()
		if H.part then
			H.part:Destroy()
			H.part = nil
		end
		local t = H.t
		if not H.model or not H.model.Parent or H.run then
			return
		end
		local p = Instance.new("Part")
		p.Name, p.Size, p.Transparency = "HerdHeart", V(2, 2, 2), 1
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.CFrame = CFrame.new(chest(t))
		p.Parent = H.model
		local pp = Instance.new("ProximityPrompt")
		pp.Name, pp.ActionText, pp.ObjectText = "HerdPrompt", "Lay a hand on it", "It is warm"
		pp.HoldDuration, pp.MaxActivationDistance, pp.RequiresLineOfSight = 0.6, D.wake, false
		pp.Parent = p
		pcall(function()
			pp.Triggered:Connect(function(q)
				local why = H.wake(q)
				if why then
					X.toast(q, why)
				end
			end)
		end)
		H.part = p
	end
	function H.onTile(t: any)
		local ti, tj = Land.tileOf(N.x, N.z)
		if t.ti == ti and t.tj == tj then
			H.model = t.model
			H.pick(H.k)
		end
	end
	function H.offTile(t: any)
		if H.model == t.model then
			H.model, H.part = nil, nil
		end
	end

	function H.wake(p: any): string?
		local root, now = X.here[p], os.clock()
		if not root or not H.at or Kit.flat(root.Position, H.at) > D.wake + 8 then
			return "Go closer."
		elseif H.run then
			return "It is awake. Ride with it!"
		elseif now < H.calm then
			return "It is cold now. Somebody was here just before you."
		end
		H.run = { t0 = now + D.start, from = Land.herdNear(H.t.x, H.t.z), by = {} }
		tell({ wake = H.k, from = H.run.from, start = D.start })
		H.spot()
		for _, q in near() do
			if q ~= p then
				X.toast(q, "One of the stone horses is awake!")
			end
		end
		X.toast(p, "It is awake. Get on your beast and stay beside it!")
		return nil
	end
	-- where it is now
	function H.where(now: number): Vector3
		local r = H.run
		local x, z = Land.herdAt(r.from + math.max(0, now - r.t0) * D.speed)
		return Land.at(x, z, 5)
	end
	local function over(word: string)
		H.run = nil
		H.calm = os.clock() + D.calm
		tell({ over = word })
		H.pick()
	end
	local breathAt, lookAt = 0, 0
	function H.step(now: number, _dt: number)
		if not H.run then
			if now >= breathAt and H.at and now >= H.calm then
				breathAt = now + D.every
				for _, p in near() do
					X.tell(p, { herd = { breath = H.k } })
				end
			end
			return
		end
		if now < lookAt then
			return
		end
		local dt = math.min(0.4, now - lookAt + 0.2)
		lookAt = now + 0.2
		local r = H.run
		if now < r.t0 then
			return
		end
		local at = H.where(now)
		local won = {}
		for p, root in X.here do
			if root.Parent and Kit.flat(root.Position, at) < D.beside then
				r.by[p] = (r.by[p] or 0) + dt
				if r.by[p] >= D.need then
					table.insert(won, p)
				end
			end
		end
		if #won > 0 then
			-- (whoever rode with it for a good part of that has its trust too)
			for p, t in r.by do
				if t >= D.need * 0.6 and t < D.need and X.here[p] then
					table.insert(won, p)
				end
			end
			over("free")
			for _, p in won do
				X.prize(p, "herd", D, "Rode with the last living horse of the Standing Herd.", "It runs free", "IT TRUSTS YOU")
			end
		elseif now - r.t0 > D.lasts then
			for p in r.by do
				if X.here[p] then
					X.toast(p, "It is stone again. Another one breathes now.")
				end
			end
			over("stone")
		end
	end
	function H.gone(p: any)
		if H.run then
			H.run.by[p] = nil
		end
	end
	function H.idle(_: number)
		if H.run then
			H.run = nil
			H.pick()
		end
	end
	-- the card on the right
	function H.view(p: any, card: any, root: any): boolean
		if Kit.flat(root.Position, mid) > D.near - 100 then
			return false
		end
		card.title = Land.PLACES.herd.name
		if H.run then
			card.sub, card.objective = D.name, "Ride beside it"
			card.at = Kit.v3t(H.where(os.clock()))
			card.progress = { have = math.floor((H.run.by[p] or 0) * 10 / D.need) * 10, need = 100, label = "It trusts you" }
		elseif os.clock() < H.calm then
			card.sub, card.objective = Land.PLACES.herd.line, "All of them are stone now"
		else
			card.sub, card.objective = Land.PLACES.herd.line, "One of them still breathes. Find it"
		end
		return true
	end
	return H
end

return Herd
