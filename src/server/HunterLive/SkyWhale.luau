--[[
	TIDEHOME, THE SKY WHALE (BitLeveling, server; beside Sky). It goes round the six wharves in five minutes (where it is:
	Hunter/SkyPath, by the clock), and carries whoever steps on.

	At a wharf there is one thing to press: step on while it lies there, blow the horn when it doesn't. The horn brings it
	within a few seconds if nobody rides on it, else it says how long it takes.
	It sets you down at the next wharf that is open to you. The regions that are still shut you see from its back. Jump
	and you let go: the wind sets you down on the island you came from.

		Whale.install(X) -> W
		W.board(player, hub) -> result      W.off(player, why?)      W.horn(player, hub)
		W.rides(player) -> bool             W.clock() -> seconds on its own clock
		W.boarded = { fn(player, hub) }     W.landed = { fn(player, hub, from) }     (the quests listen)
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Whale = {}
local V = Vector3.new

function Whale.install(X: any): any
	local Land, Kit, S = X.land, X.Kit, X.S
	local Hunter = (_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Hunter")
	local Path = require(Hunter:WaitForChild("SkyPath")) :: any
	local W: any = { on = {}, posts = {}, early = 0, boarded = {}, landed = {}, path = Path }
	local folder = ReplicatedStorage:FindFirstChild("BitLevelingCity")

	W.time = function(): number -- (a check has a clock of its own)
		return Workspace:GetServerTimeNow()
	end
	local function clock(): number
		return Path.clock(W.time(), W.early)
	end
	W.clock = clock
	local function hubOf(id: string): any
		return Land.BY[id]
	end
	local function place(): (CFrame, any)
		local cf, ph = Path.at(clock())
		return cf + Land.ORIGIN, ph
	end
	W.place = place
	local function words(sec: number): string
		return if sec < 60 then string.format("%d seconds", math.max(1, math.ceil(sec))) else string.format("%d min %02d", math.floor(sec / 60), math.floor(sec % 60))
	end

	function W.rides(p: any): boolean
		return W.on[p] ~= nil
	end
	local function free(): number?
		local used = {}
		for _, r in W.on do
			used[r.seat] = true
		end
		-- (the front of the deck last: people like to look ahead)
		for k in Path.SEATS do
			if not used[k] then
				return k
			end
		end
		return nil
	end
	function W.board(p: any, id: string): any
		local ch, root = p.Character, Kit.rootOf(p)
		local h = ch and ch:FindFirstChildOfClass("Humanoid")
		if not ch or not root or not h or h.Health <= 0 or W.on[p] then
			return { ok = false }
		end
		local _, ph = place()
		if ph.dock ~= id then
			return { ok = false, error = "The whale is here in " .. words(Path.till(clock(), id)) .. "." }
		end
		local seat = free()
		if not seat then
			return { ok = false, error = "The deck is full. It comes again." }
		end
		local U = S.HunterLive and S.HunterLive.upgrades
		local session = S.sessions[p]
		if U and U.getOff and session then
			pcall(U.getOff, p, session)
		end
		W.on[p] = { seat = seat, from = id, at = os.clock() }
		root.Anchored = true
		ch:SetAttribute("OnWhale", seat)
		X.safeFor(p, 3)
		W.carry(p)
		for _, fn in W.boarded do
			pcall(fn, p, id)
		end
		return { ok = true, toast = "Hold on. Jump if you want to get off." }
	end
	-- a rider to where the deck is now
	function W.carry(p: any)
		local r = W.on[p]
		local root = r and Kit.rootOf(p)
		if root then
			local cf = place()
			local q = Path.SEATS[r.seat]
			root.CFrame = cf * CFrame.new(q[1], q[2] + 3, q[3])
		end
	end
	local function loose(p: any): any
		local r = W.on[p]
		W.on[p] = nil
		local ch, root = p.Character, Kit.rootOf(p)
		if ch then
			ch:SetAttribute("OnWhale", nil)
		end
		if root then
			root.Anchored = false
			pcall(function()
				root.AssemblyLinearVelocity = Vector3.zero
			end)
		end
		return r
	end
	-- onto a wharf: a step in from its boards
	function W.ashore(p: any, id: string)
		local w = Land.wharf(id)
		local I = hubOf(id)
		X.put(p, id, w.x - w.out.X * 16, w.z - w.out.Z * 16, Land.world(I.x, I.y, I.z))
		X.safeFor(p, 3)
	end
	-- they let go of it (jump), or it is taken from them
	function W.off(p: any, why: string?): boolean
		local r = loose(p)
		if not r then
			return false
		end
		local _, ph = place()
		local at = ph.dock
		if at and not X.shut(p, hubOf(at).region) then
			W.ashore(p, at)
			for _, fn in W.landed do
				pcall(fn, p, at, r.from)
			end
		else
			X.isle[p] = r.from
			X.fell(p, nil, true)
			X.tell(p, { caught = true })
			X.toast(p, why or "The wind carries you back.")
		end
		return true
	end
	function W.horn(p: any, id: string): any
		local t = clock()
		local wait = Path.till(t, id)
		local I = hubOf(id)
		local w = Land.wharf(id)
		local at = Land.world(I.x + w.x, I.y + 4, I.z + w.z)
		if wait <= 0 then
			return { ok = false, error = "It is here. Step on." }
		end
		for q in X.here do
			X.tell(q, { horn = true, at = Kit.v3t(at) })
		end
		-- (it can only hurry while nobody rides, and nobody stands near enough to see it jump)
		local seen = next(W.on) ~= nil
		local cf = place()
		for _, root in X.here do
			if root.Parent and (root.Position - cf.Position).Magnitude < 750 then
				seen = true
			end
		end
		if wait > 16 and not seen then
			W.early += wait - 14
			if folder then
				folder:SetAttribute("WhaleEarly", W.early)
			end
			return { ok = true, toast = "It heard you. Here it comes." }
		end
		return { ok = true, toast = "It comes in " .. words(wait) .. "." }
	end

	-- ── what stands at a wharf ──
	function W.onIsle(t: any)
		local I = t.isle
		if Land.REGIONS[I.region].hub ~= I.id or not Land.OPEN[I.region] then
			return
		end
		local w = Land.wharf(I.id)
		local at = Land.world(I.x + w.x + w.out.X * 9, I.y + 3, I.z + w.z + w.out.Z * 9)
		local spot = Instance.new("Part")
		spot.Name = "WhaleSpot"
		spot.Anchored, spot.CanCollide, spot.CanTouch, spot.CanQuery = true, false, false, false
		spot.Transparency = 1
		spot.Size = V(1, 1, 1)
		spot.CFrame = CFrame.new(at)
		spot.Parent = t.model
		local pp = Instance.new("ProximityPrompt")
		pp.Name, pp.ActionText, pp.ObjectText = "WhalePrompt", "Blow the horn", "Sky whale"
		pp.HoldDuration, pp.MaxActivationDistance, pp.RequiresLineOfSight = 0.2, 22, false
		pp.Parent = spot
		W.posts[I.id] = { pp = pp, part = spot }
		pcall(function()
			pp.Triggered:Connect(function(p)
				local _, ph = place()
				local res = if ph.dock == I.id then W.board(p, I.id) else W.horn(p, I.id)
				if res.toast or res.error then
					X.toast(p, res.toast or res.error)
				end
			end)
		end)
	end
	function W.offIsle(t: any)
		W.posts[t.isle.id] = nil
	end
	function W.left(p: any)
		if W.on[p] then
			loose(p)
		end
	end

	-- (the jump of a rider: their own device asks)
	if S.handlers then
		S.handlers.hwSky = function(player: any, _session: any, payload: any): any
			if type(payload) == "table" and payload.off == true and W.on[player] and os.clock() - W.on[player].at > 0.8 then
				W.off(player)
				return { ok = true }
			end
			return { ok = false }
		end
	end

	local wordsAt, moveAt = 0, 0
	function W.step(now: number, _dt: number)
		if now >= moveAt then
			moveAt = now + 0.3
			local _, ph = place()
			for p, r in table.clone(W.on) do
				local ch, root = p.Character, Kit.rootOf(p)
				if not p.Parent or not ch or not root or ch:GetAttribute("OnWhale") ~= r.seat then
					W.on[p] = nil
				else
					X.safeFor(p, 1.5)
					W.carry(p)
					-- at the next wharf that is open to them they get off
					if ph.dock and ph.dock ~= r.from and Path.STAY - ph.left > 1.2 and not X.shut(p, hubOf(ph.dock).region) then
						W.off(p)
					elseif ph.dock == r.from and now - r.at > Path.STAY + 5 then
						W.off(p) -- (once all the way round)
					elseif ph.dock and ph.dock ~= r.from and r.told ~= ph.dock then
						r.told = ph.dock
						local R = Land.REGIONS[hubOf(ph.dock).region]
						X.toast(p, X.shut(p, hubOf(ph.dock).region) or R.name)
					end
				end
			end
		end
		if now >= wordsAt then
			wordsAt = now + 1
			local _, ph = place()
			for id, q in W.posts do
				local text = if ph.dock == id then "Step on" else "Blow the horn"
				local object = if ph.dock == id then string.format("Sky whale: leaves in %d", math.ceil(ph.left)) else "Sky whale: here in " .. words(Path.till(clock(), id))
				if q.pp.ActionText ~= text then
					q.pp.ActionText = text
				end
				q.pp.ObjectText = object
			end
		end
	end
	function W.view(p: any, card: any): boolean
		local r = W.on[p]
		if not r then
			return false
		end
		local _, ph = place()
		local to = hubOf(if ph.dock and ph.dock ~= r.from then ph.dock else ph.next)
		card.title, card.sub = "Tidehome", "The sky whale"
		card.objective = "Next: " .. Land.REGIONS[to.region].name
		card.at = Kit.v3t(Land.world(to.x, to.y, to.z))
		card.left = math.max(0, math.ceil(ph.left))
		return true
	end
	function W.menu(p: any, to: any): (boolean, string?, string?)
		if to ~= "whale" then
			return false
		end
		-- (at the first wharf, and it is there)
		local wait = Path.till(clock(), "I01")
		local _, ph = place()
		if wait <= 0 and ph.left < 13 then
			wait = Path.LOOP - Path.STAY + ph.left
		end
		if wait > 0 then
			W.early += wait - 2
			if folder then
				folder:SetAttribute("WhaleEarly", W.early)
			end
		end
		W.ashore(p, "I01")
		return true, nil, "Here it comes. Step on at the wharf."
	end
	return W
end

return Whale
