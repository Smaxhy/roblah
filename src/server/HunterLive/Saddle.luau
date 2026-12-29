--[[
	ON A BEAST'S BACK (BitLeveling, server). A class's own beast (Upgrades.callBeast, Hunter/Rides.CLASS) does more
	than walk faster:

	  THE LONG GALLOP   straight ahead for a while and it stretches out (Rides.gallop, Rides.GALLOP). The sprint key
	                    spurs it on: it gets there at once. A sharp bend, a wall or a hit, and it falls back.
	                    The character's Gallop says it to every client.
	  THE CHARGE        a blow from the saddle at a run (Rides.CHARGE): it rides down what is ahead. Its rider lands
	                    on their feet and their own blow goes on from there.
	  A FRIEND BEHIND   a friend, or somebody of your own party, gets on behind you. They go where you go, until one of
	                    the two gets off: a jump, a blow, a Gate.

		Saddle.install(X) -> F      X: { Rides, Up, walking, lifeOf, sessionOf, rankOf, respeed, along, hurt, unit, push,
		                              stun, fx, may (p, q), players, clock?, busy (player) }
		F.step(now)                 every frame; it looks a few times a second
		F.pace(player) -> number?   how fast it goes now, over the rider's own baseSpeed (nil: no beast)
		F.charge(player, session)   as they strike, before they are let down -> how many it rode down, or nil
		F.ask(player, session, { with = user id } | { off = true })
		F.letDown(player)           whoever sits behind them, and they themselves, on their feet
]]
local Saddle = {}

Saddle.EVERY = 0.1
Saddle.LEAP = 80 -- studs between two looks: no beast runs that far, its rider was taken somewhere

function Saddle.install(X: any): any
	local Rides, Up, walking = X.Rides, X.Up, X.walking
	local G, C, B = Rides.GALLOP, Rides.CHARGE, Rides.BEHIND
	local F: any = {}
	local runs: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any -- [player] = { ch, run, g, dir, turn, hp, ... }
	local behind: { [any]: any } = {} -- [who sits behind] = { rider, ch, rch, weld, was, prio }
	local clock = X.clock or os.clock
	local function parts(player: any): (any, any, any)
		local ch = player and player.Character
		if not ch or not ch.Parent then
			return nil, nil, nil
		end
		return ch, ch:FindFirstChildOfClass("Humanoid"), ch:FindFirstChild("HumanoidRootPart")
	end
	local function flat(v: Vector3): Vector3
		return Vector3.new(v.X, 0, v.Z)
	end

	-- ── a friend behind ──
	local function riderOf(player: any): any
		local b = behind[player]
		return b and b.rider
	end
	local function guestOf(rider: any): any
		for q, b in behind do
			if b.rider == rider then
				return q
			end
		end
		return nil
	end
	F.riderOf, F.guestOf = riderOf, guestOf
	local function down(player: any)
		local b = behind[player]
		if not b then
			return
		end
		behind[player] = nil
		pcall(function()
			b.weld:Destroy()
		end)
		pcall(function()
			for part, w in b.was do
				if part.Parent then
					part.Massless, part.RootPriority = w[1], w[2]
				end
			end
		end)
		if b.rch and b.rch.Parent then
			b.rch:SetAttribute("Carries", nil)
		end
		local ch, hum, root = parts(player)
		if ch and ch == b.ch then
			ch:SetAttribute("Behind", nil)
			if hum then
				hum.PlatformStand = false
			end
			-- (beside it, not under its feet; and where the ride last was in the open, when its rider has gone somewhere:
			-- into a Gate, home, off in a taxi. The two are one body: whatever carried the rider off took them along)
			if root and b.at then
				pcall(function()
					local look = b.at.LookVector
					ch:PivotTo(CFrame.new((b.at * CFrame.new(5, 0.5, 1)).Position) * CFrame.Angles(0, math.atan2(-look.X, -look.Z), 0))
				end)
			end
			pcall(function()
				root:SetNetworkOwner(player)
			end)
		end
	end
	local function up(player: any, rider: any): (boolean, string?)
		local ch, hum, root = parts(player)
		local rch, _, rroot = parts(rider)
		if not (ch and hum and root and rch and rroot) or hum.Health <= 0 then
			return false, "They are gone."
		end
		local design = Rides.BEASTS[rch:GetAttribute("Mounted") or ""]
		if not Rides.canCarry(design) then
			return false, "They aren't riding a beast."
		elseif guestOf(rider) then
			return false, "Somebody sits there already."
		elseif (root.Position - rroot.Position).Magnitude > B.near + 4 then
			return false, "Come closer."
		end
		local was = {}
		local ok, err = pcall(function()
			for _, d in ch:GetDescendants() do
				if d:IsA("BasePart") then
					was[d] = { d.Massless, d.RootPriority }
					d.Massless, d.RootPriority = true, -20 -- (the rider's own body leads the two)
				end
			end
			hum.PlatformStand = true
			local w = Instance.new("Weld")
			w.Name = "RideBehind"
			w.Part0, w.Part1 = rroot, root
			w.C0 = CFrame.new(0, B.up, B.back)
			root.CFrame = rroot.CFrame * w.C0
			w.Parent = root
			behind[player] = { rider = rider, ch = ch, rch = rch, weld = w, was = was, at = rroot.CFrame }
		end)
		if not ok then
			warn("[Saddle] " .. tostring(err))
			down(player)
			hum.PlatformStand = false
			return false, "That didn't work. Try again."
		end
		pcall(function()
			rroot:SetNetworkOwner(rider)
		end)
		ch:SetAttribute("Behind", rider.UserId) -- (client/PlayerAnim seats them, client/RideModels moves them with its back)
		ch:SetAttribute("Sprinting", nil)
		rch:SetAttribute("Carries", player.UserId)
		return true, nil
	end
	function F.letDown(player: any)
		local guest = guestOf(player)
		if guest then
			down(guest)
		end
		down(player)
	end
	function F.ask(player: any, session: any, payload: any): any
		if type(payload) ~= "table" then
			return { ok = false }
		elseif payload.off then
			local was = behind[player] ~= nil
			down(player)
			return { ok = was }
		end
		local id = tonumber(payload.with)
		local rider: any = nil
		for _, q in X.players() do
			if q ~= player and q.UserId == id then
				rider = q
			end
		end
		if not rider then
			return { ok = false, error = "They are gone." }
		elseif not (walking[player] and walking[rider]) or X.busy(player) or X.busy(rider) then
			return { ok = false, error = "Not now." }
		elseif behind[player] then
			return { ok = false }
		elseif not X.may(rider, player) then
			return { ok = false, error = "Only with friends and your own party." }
		end
		if Up.beast(session) then
			Up.getOff(player, session)
		end
		local ok, why = up(player, rider)
		return { ok = ok, error = why, name = rider.DisplayName }
	end

	-- ── the gallop ──
	function F.pace(player: any): number?
		local r = runs[player]
		local w = walking[player]
		if not r or not w or w.dungeon or not w.baseSpeed or w.baseSpeed <= 0 or not Up.beast(X.sessionOf(player)) then
			return nil
		end
		return Rides.gallopSpeed(w.baseSpeed, r.g or 0) / w.baseSpeed
	end
	local function forget(player: any)
		local r = runs[player]
		if r then
			runs[player] = nil
			if r.ch and r.ch.Parent and r.ch:GetAttribute("Gallop") then
				r.ch:SetAttribute("Gallop", nil)
			end
			X.respeed(player)
		end
	end
	local function look(player: any, w: any, dt: number)
		local session = X.sessionOf(player)
		local beast = session and Up.beast(session)
		local ch, hum, root = parts(player)
		if not (beast and hum and root) or w.dungeon or hum.Health <= 0 then
			if runs[player] then
				forget(player)
			end
			return
		end
		local r = runs[player]
		if not r or r.ch ~= ch then
			r = { ch = ch, run = 0, g = 0, turn = 0, hp = hum.Health }
			runs[player] = r
			X.respeed(player) -- (a sprint begun on foot is a spur from here on)
		end
		local v = flat(root.AssemblyLinearVelocity)
		local speed = v.Magnitude
		local turning = 0
		if speed > 4 then
			local dir = v.Unit
			if r.dir then
				turning = math.acos(math.clamp(r.dir:Dot(dir), -1, 1)) / dt
			end
			r.dir = dir
		else
			r.dir = nil
		end
		r.turn += (turning - r.turn) * 0.5 -- (a hand that isn't quite steady is no bend)
		local hit = hum.Health < r.hp - hum.MaxHealth * 0.01
		r.hp = hum.Health
		local before = r.g
		-- (its pace is what it would go by itself: held up against that, not against the gallop, or it could never begin)
		Rides.gallop(r, { speed = speed, pace = (w.baseSpeed or 16), turning = r.turn, spur = w.sprinting == true, dt = dt, stopped = hit or (w.stunUntil or 0) > clock() })
		-- (all out it must also go on being fast, or a wall it runs along would do)
		if r.g > 0.6 and speed < Rides.gallopSpeed(w.baseSpeed or 16, r.g) * 0.6 then
			r.run = 0
		end
		if r.g ~= before then
			X.respeed(player)
			local on = if r.g >= 0.5 then true elseif r.g <= 0.2 then nil else ch:GetAttribute("Gallop")
			if ch:GetAttribute("Gallop") ~= on then
				ch:SetAttribute("Gallop", on)
			end
		end
	end

	-- ── the charge ──
	function F.charge(player: any, session: any): number?
		local ch, hum, root = parts(player)
		local w = walking[player]
		if not (ch and hum and root and w) or w.dungeon or not Up.beast(session) then
			return nil
		end
		local v = flat(root.AssemblyLinearVelocity)
		local now = clock()
		if v.Magnitude < C.from or now - (w.chargedAt or -99) < C.again then
			return nil
		end
		w.chargedAt = now
		local dir = v.Unit
		local life = X.lifeOf(session)
		local from = root.Position
		local hits = X.along(from, dir, C.long, C.wide)
		local amount = X.unit(life) * C.blows
		local n = 0
		for _, m in hits do
			if m.hum and m.hum.Health > 0 then
				n += 1
				X.hurt(m, amount, life, false, true, "physical")
				if not (m.boss or m.worldBoss or m.raidBoss or m.mid) and m.hum.Health > 0 then
					X.stun(m, C.stun)
					X.push(m, from, { knock = C.knock })
				end
			end
		end
		X.fx("rideCharge", { player = player.UserId, at = from, dir = dir, n = n, design = Rides.BEASTS[ch:GetAttribute("Mounted") or ""], speed = v.Magnitude })
		return n
	end

	local due = 0
	function F.step(now: number)
		local dt = now - (F.at or now)
		due += dt
		F.at = now
		if due < Saddle.EVERY then
			return
		end
		local gone = math.min(due, 0.5)
		due = 0
		for player, w in walking do
			look(player, w, gone)
		end
		for player in runs do
			if not walking[player] then
				runs[player] = nil
			end
		end
		-- (whoever sits behind: until the beast is gone, or either of them is)
		for q, b in behind do
			local ch, hum = parts(q)
			local rch, rhum, rroot = parts(b.rider)
			local fine = ch == b.ch and rch == b.rch and hum and rhum and hum.Health > 0 and rhum.Health > 0 and b.weld.Parent ~= nil
				and rch:GetAttribute("Mounted") ~= nil and walking[q] and walking[b.rider] and not X.busy(q) and not X.busy(b.rider)
			if not fine or not rroot or (rroot.Position - b.at.Position).Magnitude > Saddle.LEAP then
				down(q)
			else
				b.at = rroot.CFrame
			end
		end
	end
	return F
end

return Saddle
