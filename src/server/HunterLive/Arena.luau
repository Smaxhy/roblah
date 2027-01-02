--!strict
--[[
	DUELS, FOUGHT FOR REAL (server/HunterLive/Arena.luau)

	A duel isn't a menu. When a challenge is accepted (server/Duels.luau), both players' own
	characters are put in a sparring hall built far from the city's streets, set down facing each
	other across a ring, and after a three-count they fight with everything they fight monsters
	with: the chain of blows, the heavy blow, dodges, the guard and the parry, and their skills.

		a friendly duel   ends at first real blood: the first to be brought down to 40% of the
		                  Health they came in with loses (and the blow that would take them past
		                  it stops there)
		a blood duel      (both turned on rough play) goes to the end: the one brought down loses,
		                  and the duel's result takes that life (Engine/Pvp.finish)
		time              after TIME_LIMIT seconds, whoever has lost less of their Health wins
		walking away      leaving the hall, or the server, is yielding

	Hits between Hunters go through the same strikePlayer a monster's blow does (a dodge slips
	it, a guard takes most of it from the front, a guard raised just in time turns it and leaves
	the attacker reeling and open). How much a blow takes is measured against the two Hunters'
	ranks rather than a monster's numbers, so a duel between equals lasts a while and a duel
	against a higher rank is short.

	Installed by server/HunterLive with
		L = { S, sim, event, walking, lifeOf, rankOf, spawnCharacter, stopWalking, strikePlayer,
		      fx, RANK_DMG }
	and gives back A:
		A.start(aPlayer, aSession, bPlayer, bSession, { blood, onEnd }) -> boolean
		A.of(player), A.foeOf(player), A.proxyOf(player), A.rivals (the list the skill and blow
		code looks through, beside the monsters), A.hit(proxy, amount, life, crit) -> boolean,
		A.canAct(player) -> boolean, A.leave(player), A.left(player), A.step(now)

	What the players are told (FireClient):
		{ arena = { id, state ("count"|"fight"|"won"|"lost"), blood, count, time, limit,
		            me = { hp, max, floor }, them = { name, rank, hp, max, floor },
		            summary = { seconds, dealt, taken, how } } }
		{ arena = false }   once they are back out
	and fx: "duelCount" { n }, "duelGo", "duelEnd" { winner }.
]]

local Workspace = game:GetService("Workspace")
-- the world kit (Hunter/WorldKit): Blender meshes over the hall's parts, when the place has them
local WorldKit: any = nil
pcall(function()
	WorldKit = require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("WorldKit"))
end)

local Arena = {}

Arena.COUNT = 3
Arena.TIME_LIMIT = 150
Arena.BACK_AFTER = 5
Arena.FLOOR = 0.4 -- a friendly duel stops at 40% of the Health you came in with
Arena.PER_BLOW = 0.03 -- a plain blow between equals takes a few per cent of a Hunter's Health
Arena.CAP = 0.3 -- and nothing takes more than 30% at once
Arena.RANK_EDGE = 0.75 -- how much a rank's lead counts (attacker rank / victim rank) ^ this
-- (buffs) a weapon buff's proc (Hunter/WeaponBuffs.PVP) lands at half its weight between Hunters,
-- and never takes more than 6% of the other's Health at once
Arena.PROC = 0.5
Arena.PROC_CAP = 0.06

local HALL = { size = 120, wall = 30, ring = 34, gap = 22 }

-- ── THE HALL ─────────────────────────────────────────────────────────────────
-- An Association sparring hall: a concrete floor with the ring painted on it, mats round the
-- edge, a wall of tall windows on two sides, steel trusses and hanging lamps, benches, a rack
-- of practice weapons and a scoreboard frame. A blood duel is fought in the same hall with
-- the lamps turned down and red.
local function part(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, props: any?): BasePart
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if props then
		for k, v in props do
			(p :: any)[k] = v
		end
	end
	p.Parent = parent
	return p
end
-- what the world kit draws a part as (WorldRole; WorldTurn turns the mesh; cover: drawn by the mesh around it)
local function role(p: BasePart, name: string?, turn: number?, cover: boolean?): BasePart
	if name then
		p:SetAttribute("WorldRole", name)
	end
	if turn then
		p:SetAttribute("WorldTurn", turn)
	end
	if cover then
		p:SetAttribute("WorldCover", true)
	end
	return p
end

function Arena.build(origin: Vector3, blood: boolean): (Model, Vector3)
	local model = Instance.new("Model")
	model.Name = "SparringHall"
	local S, W = HALL.size, HALL.wall
	local floorY = origin.Y
	local c = origin
	local CONCRETE = Color3.fromRGB(126, 128, 132)
	local WALL = Color3.fromRGB(176, 172, 164)
	local STEEL = Color3.fromRGB(64, 68, 76)
	local MAT = if blood then Color3.fromRGB(70, 28, 30) else Color3.fromRGB(38, 70, 110)
	local PAINT = if blood then Color3.fromRGB(190, 40, 44) else Color3.fromRGB(230, 226, 214)
	local LAMP = if blood then Color3.fromRGB(255, 80, 70) else Color3.fromRGB(255, 244, 220)
	-- floor, and a skirting of mats
	local floor = part(model, "Floor", Vector3.new(S, 2, S), CFrame.new(c + Vector3.new(0, -1, 0)), CONCRETE, Enum.Material.Concrete)
	model.PrimaryPart = floor
	if not blood then
		part(model,"Control",Vector3.new(.045,22,22),CFrame.new(c+Vector3.new(0,.03,0))*CFrame.Angles(0,0,math.pi/2),Color3.fromRGB(57,229,209),Enum.Material.Neon,{Shape=Enum.PartType.Cylinder,Transparency=.53,CanCollide=false,CanTouch=false,CanQuery=false})
	end
	for i = 0, 3 do
		local a = i * math.pi / 2
		local out = Vector3.new(math.sin(a), 0, math.cos(a))
		role(part(model, "Mat", Vector3.new(S - 8, 0.4, 8), CFrame.new(c + out * (S / 2 - 6) + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, a, 0), MAT, Enum.Material.Fabric), "gym_mat")
	end
	-- the ring: a painted circle in 24 strokes, a centre line and two starting marks
	local R = HALL.ring
	for i = 0, 23 do
		local a = i / 24 * math.pi * 2
		local p = c + Vector3.new(math.sin(a) * R, 0.06, math.cos(a) * R)
		part(model, "Ring", Vector3.new(0.9, 0.12, 2 * math.pi * R / 24 + 0.2), CFrame.new(p) * CFrame.Angles(0, a + math.pi / 2, 0), PAINT, Enum.Material.SmoothPlastic, { CanCollide = false })
	end
	part(model, "CentreLine", Vector3.new(R * 2, 0.12, 0.7), CFrame.new(c + Vector3.new(0, 0.06, 0)), PAINT, nil, { CanCollide = false })
	for _, z in { HALL.gap, -HALL.gap } do
		part(model, "Mark", Vector3.new(4, 0.13, 0.7), CFrame.new(c + Vector3.new(0, 0.07, z)), PAINT, nil, { CanCollide = false })
	end
	-- walls: solid at the ends, windowed down the long sides
	for i = 0, 3 do
		local a = i * math.pi / 2
		local out = Vector3.new(math.sin(a), 0, math.cos(a))
		local cf = CFrame.new(c + out * (S / 2 + 1) + Vector3.new(0, W / 2, 0)) * CFrame.Angles(0, a, 0)
		if i % 2 == 0 then
			part(model, "Wall", Vector3.new(S + 4, W, 2), cf, WALL, Enum.Material.Concrete)
			-- a scoreboard frame on the end walls (the numbers are the HUD's)
			part(model, "Board", Vector3.new(26, 9, 0.6), cf * CFrame.new(0, W * 0.18, -1.3), Color3.fromRGB(22, 24, 28), Enum.Material.SmoothPlastic)
			role(part(model, "BoardRim", Vector3.new(27.4, 10.4, 0.4), cf * CFrame.new(0, W * 0.18, -1.05), STEEL, Enum.Material.Metal), "scoreboard_frame")
		else
			part(model, "WallLow", Vector3.new(S + 4, 8, 2), cf * CFrame.new(0, -W / 2 + 4, 0), WALL, Enum.Material.Concrete)
			part(model, "WallHigh", Vector3.new(S + 4, 5, 2), cf * CFrame.new(0, W / 2 - 2.5, 0), WALL, Enum.Material.Concrete)
			part(model, "Windows", Vector3.new(S + 4, W - 13, 0.6), cf * CFrame.new(0, 1.5, 0), Color3.fromRGB(150, 190, 220), Enum.Material.Glass, { Transparency = 0.55 })
			for k = -2, 2 do
				role(part(model, "Mullion", Vector3.new(1, W - 13, 1.4), cf * CFrame.new(k * (S / 5), 1.5, 0), STEEL, Enum.Material.Metal), "mullion_steel")
			end
		end
	end
	-- roof and trusses, with lamps hanging from them
	part(model, "Roof", Vector3.new(S + 4, 2, S + 4), CFrame.new(c + Vector3.new(0, W + 1, 0)), Color3.fromRGB(90, 92, 98), Enum.Material.Metal)
	for k = -2, 2 do
		local z = k * (S / 5)
		role(part(model, "Truss", Vector3.new(S, 2, 1.4), CFrame.new(c + Vector3.new(0, W - 2, z)), STEEL, Enum.Material.Metal), "truss_steel")
		for _, x in { -S / 4, S / 4 } do
			part(model, "Cable", Vector3.new(0.2, 5, 0.2), CFrame.new(c + Vector3.new(x, W - 5.5, z)), STEEL, Enum.Material.Metal, { CanCollide = false })
			local lamp = role(part(model, "Lamp", Vector3.new(4, 1, 4), CFrame.new(c + Vector3.new(x, W - 8.5, z)), Color3.fromRGB(40, 42, 46), Enum.Material.Metal, { CanCollide = false }), "lamp_shade")
			part(model, "Bulb", Vector3.new(3.2, 0.3, 3.2), CFrame.new(c + Vector3.new(x, W - 9.1, z)), LAMP, Enum.Material.Neon, { CanCollide = false })
			local light = Instance.new("PointLight")
			light.Color = LAMP
			light.Range = 40
			light.Brightness = if blood then 1.2 else 1.8
			light.Parent = lamp
		end
	end
	-- benches along the windowed sides, a rack of practice weapons at one end
	for _, side in { -1, 1 } do
		for k = -1, 1 do
			local at = c + Vector3.new(side * (S / 2 - 3), 0, k * 30)
			role(part(model, "BenchSeat", Vector3.new(2.6, 0.6, 14), CFrame.new(at + Vector3.new(0, 2.2, 0)), Color3.fromRGB(120, 86, 56), Enum.Material.Wood), "bench_gym", 90)
			role(part(model, "BenchLeg", Vector3.new(2.2, 2, 0.6), CFrame.new(at + Vector3.new(0, 1, 6)), STEEL, Enum.Material.Metal), nil, nil, true)
			role(part(model, "BenchLeg", Vector3.new(2.2, 2, 0.6), CFrame.new(at + Vector3.new(0, 1, -6)), STEEL, Enum.Material.Metal), nil, nil, true)
		end
	end
	local rackAt = c + Vector3.new(S / 2 - 26, 0, -(S / 2 - 3))
	role(part(model, "Rack", Vector3.new(14, 0.6, 1.4), CFrame.new(rackAt + Vector3.new(0, 4.5, 0)), Color3.fromRGB(110, 80, 52), Enum.Material.Wood), "weapon_rack_wall")
	role(part(model, "Rack", Vector3.new(14, 0.6, 1.4), CFrame.new(rackAt + Vector3.new(0, 1.2, 0)), Color3.fromRGB(110, 80, 52), Enum.Material.Wood), nil, nil, true)
	for k = -2, 2 do
		role(part(model, "PracticeBlade", Vector3.new(0.35, 6, 0.9), CFrame.new(rackAt + Vector3.new(k * 2.6, 3.6, 0.3)) * CFrame.Angles(0, 0, 0.12), Color3.fromRGB(150, 128, 96), Enum.Material.Wood, { CanCollide = false }), "practice_sword")
	end
	model.Parent = Workspace
	-- the world kit over it, now or whenever it arrives (no kit: nothing changes)
	if WorldKit then
		pcall(WorldKit.watch, model)
	end
	return model, Vector3.new(c.X, floorY, c.Z)
end

function Arena.install(L: any): any
	local S, sim, event, walking = L.S, L.sim, L.event, L.walking
	local A: any = {}
	local instances: { [number]: any } = {}
	local byPlayer: { [Player]: any } = {}
	local serial = 0
	A.rivals = {} :: { any }

	local function sessionOf(p: Player): any
		return S.sessions[p]
	end
	local function humOf(p: Player): (Humanoid?, BasePart?)
		local ch = p.Character
		return ch and ch:FindFirstChildOfClass("Humanoid"), ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	end
	local function rankOf(p: Player): number
		local s = sessionOf(p)
		return if s then math.max(1, L.rankOf(s) or 0) else 1
	end
	local function foeIn(inst: any, p: Player): Player?
		return if inst.a == p then inst.b elseif inst.b == p then inst.a else nil
	end

	local function sideView(inst: any, p: Player): any
		local side = inst.sides[p]
		local h = humOf(p)
		return {
			name = side.name,
			rank = side.rank,
			hp = if h then math.floor(h.Health + 0.5) else 0,
			max = if h then math.floor(h.MaxHealth + 0.5) else side.max,
			floor = math.floor(side.floor + 0.5),
		}
	end
	local function tell(inst: any)
		local now = os.clock()
		for _, p in { inst.a, inst.b } do
			if p.Parent and byPlayer[p] == inst then
				local foe = foeIn(inst, p) :: Player
				local v: any = {
					id = inst.id,
					state = if inst.done then (if inst.winner == p then "won" else "lost") else inst.state,
					blood = inst.blood or nil,
					count = if inst.state == "count" then math.max(0, math.ceil(inst.goAt - now)) else nil,
					time = math.floor(math.max(0, (if inst.done then inst.endedAt else now) - (inst.startedAt or now))),
					limit = Arena.TIME_LIMIT,
					me = sideView(inst, p),
					them = sideView(inst, foe),
				}
				if inst.done then
					v.summary = { seconds = math.floor(inst.endedAt - (inst.startedAt or inst.endedAt)), dealt = math.floor(inst.sides[p].dealt + 0.5), taken = math.floor(inst.sides[p].taken + 0.5), how = inst.how }
				end
				L.event:FireClient(p, { arena = v })
			end
		end
		inst.toldAt = now
	end
	local function fxTo(inst: any, kind: string, data: any)
		data.fx = kind
		for _, p in { inst.a, inst.b } do
			if p.Parent then
				L.event:FireClient(p, data)
			end
		end
	end

	local function proxyFor(p: Player, inst: any): any?
		local h, root = humOf(p)
		local ch = p.Character
		if not h or not root or not ch then
			return nil
		end
		if not ch.PrimaryPart then
			ch.PrimaryPart = root
		end
		return {
			rival = true,
			player = p,
			arena = inst.id,
			model = ch,
			hum = h,
			rank = inst.sides[p].rank,
			kind = "hunter",
			name = inst.sides[p].name,
			def = { size = 1, speed = h.WalkSpeed, reach = 6, dmg = 0, aggro = 0, cd = 1 },
		}
	end
	local function addRivals(inst: any)
		for _, p in { inst.a, inst.b } do
			local px = proxyFor(p, inst)
			if px then
				inst.proxies[p] = px
				table.insert(A.rivals, px)
			end
		end
	end
	local function dropRivals(inst: any)
		for i = #A.rivals, 1, -1 do
			if A.rivals[i].arena == inst.id then
				table.remove(A.rivals, i)
			end
		end
		inst.proxies = {}
	end

	-- back out: to the street where they stood, or back to their life
	local function putBack(inst: any, p: Player)
		if byPlayer[p] ~= inst then
			return
		end
		byPlayer[p] = nil
		local side = inst.sides[p]
		local session = sessionOf(p)
		if p.Parent and session then
			local life = L.lifeOf(session)
			if side.wasWalking and life and life.alive then
				task.spawn(pcall, function() p:RequestStreamAroundAsync((side.from or CFrame.new()).Position) end) -- (streaming: the street you left, as you come back)
				L.spawnCharacter(p, session, side.from)
			else
				L.stopWalking(p)
				L.event:FireClient(p, { walk = false })
			end
			L.event:FireClient(p, { arena = false })
		end
	end
	local function destroy(inst: any)
		instances[inst.id] = nil
		dropRivals(inst)
		for _, p in { inst.a, inst.b } do
			putBack(inst, p)
		end
		if inst.model then
			inst.model:Destroy()
		end
	end

	-- the end: who won, how, and what it cost each side (as a share of their Health)
	local function finish(inst: any, winner: Player, how: string)
		if inst.done then
			return
		end
		inst.done = true
		inst.winner = winner
		inst.how = how
		inst.endedAt = os.clock()
		inst.startedAt = inst.startedAt or inst.endedAt
		inst.state = "over"
		dropRivals(inst)
		local loser = foeIn(inst, winner) :: Player
		local share = {}
		for _, p in { inst.a, inst.b } do
			local h = humOf(p)
			local side = inst.sides[p]
			local lost = if h then math.clamp((side.came - h.Health) / math.max(1, h.MaxHealth), 0, 1) else 1
			if p == loser and (how == "down" or how == "left") and inst.blood then
				lost = 1
			end
			share[p] = lost
			-- (nobody is left frozen or guarding in a hall that's over)
			if h then
				h.WalkSpeed = side.speed or h.WalkSpeed
			end
		end
		fxTo(inst, "duelEnd", { winner = winner.UserId, how = how })
		tell(inst)
		if inst.onEnd then
			local ok, err = pcall(inst.onEnd, {
				winner = winner,
				loser = loser,
				share = share,
				seconds = math.floor(inst.endedAt - inst.startedAt),
				how = how,
				blood = inst.blood,
			})
			if not ok then
				warn("[Arena] the duel's end failed: " .. tostring(err))
			end
		end
		inst.closeAt = os.clock() + Arena.BACK_AFTER
	end
	A.finish = finish

	function A.start(aPlayer: Player, aSession: any, bPlayer: Player, bSession: any, opts: any): boolean
		if byPlayer[aPlayer] or byPlayer[bPlayer] then
			return false
		end
		local la, lb = L.lifeOf(aSession), L.lifeOf(bSession)
		if not (la and la.alive and lb and lb.alive) then
			return false
		end
		serial += 1
		local id = serial
		local blood = opts and opts.blood == true
		local origin = Vector3.new(-6000 - (id % 6) * 420, -1600, 6000 + math.floor(id / 6) % 8 * 420)
		local model, center = Arena.build(origin, blood)
		local inst: any = {
			id = id,
			a = aPlayer,
			b = bPlayer,
			blood = blood,
			model = model,
			center = center,
			state = "count",
			goAt = os.clock() + Arena.COUNT,
			sides = {},
			proxies = {},
			onEnd = opts and opts.onEnd,
		}
		instances[id] = inst
		for i, p in { aPlayer, bPlayer } do
			local session = if i == 1 then aSession else bSession
			local life = if i == 1 then la else lb
			local wasW = walking[p] ~= nil
			local _, root0 = humOf(p)
			local from = if wasW and root0 then root0.CFrame else nil
			local z = if i == 1 then HALL.gap else -HALL.gap
			local at = CFrame.lookAt(center + Vector3.new(0, 3, z), center + Vector3.new(0, 3, 0))
			pcall(function() p:RequestStreamAroundAsync(at.Position, 3) end) -- (streaming: the hall is there before you are)
			L.spawnCharacter(p, session, at)
			local h = humOf(p)
			inst.sides[p] = {
				name = life.first or p.DisplayName,
				rank = rankOf(p),
				wasWalking = wasW,
				from = from,
				came = if h then h.Health else 100,
				max = if h then h.MaxHealth else 100,
				floor = if blood then 0 else (if h then h.Health * Arena.FLOOR else 40),
				speed = if h then h.WalkSpeed else 16,
				dealt = 0,
				taken = 0,
			}
			if h then
				h.WalkSpeed = 0 -- (until the count is done)
			end
			byPlayer[p] = inst
			local w = walking[p]
			if w then
				w.arena = id
			end
		end
		addRivals(inst)
		fxTo(inst, "duelCount", { n = Arena.COUNT })
		tell(inst)
		return true
	end

	function A.of(p: Player): any
		return byPlayer[p]
	end
	function A.foeOf(p: Player): Player?
		local inst = byPlayer[p]
		return if inst and not inst.done then foeIn(inst, p) else nil
	end
	function A.proxyOf(p: Player): any
		local inst = byPlayer[p]
		return inst and inst.proxies[p]
	end
	-- whether this player can strike or cast right now (not during the count, not once it's
	-- over, not while reeling from a parried blow)
	function A.canAct(p: Player): boolean
		local inst = byPlayer[p]
		if not inst then
			return true
		end
		if inst.done or inst.state ~= "fight" then
			return false
		end
		local px = inst.proxies[p]
		local now = os.clock()
		return not (px and ((px.busyUntil or 0) > now or (px.cool or 0) > now))
	end

	-- a blow (or a skill) from one Hunter landing on the other: `proxy` is the one hit, `life`
	-- the attacker's. Returns whether it counted as a hit.
	function A.hit(proxy: any, amount: number, life: any, crit: boolean?, proc: boolean?): boolean
		local victim: Player = proxy.player
		local inst = byPlayer[victim]
		if not inst or inst.done or inst.state ~= "fight" or amount <= 0 then
			return false
		end
		local attacker = foeIn(inst, victim) :: Player
		local as = sessionOf(attacker)
		if not as or L.lifeOf(as) ~= life then
			return false -- (your own blast doesn't hit you, and nobody else is in here)
		end
		local h, root = humOf(victim)
		if not h or not root or h.Health <= 0 then
			return false
		end
		local now = os.clock()
		local aRank, vRank = inst.sides[attacker].rank, inst.sides[victim].rank
		local per = amount / math.max(1, L.RANK_DMG[math.clamp(aRank, 1, #L.RANK_DMG)] or 14)
		local dmg = per * Arena.PER_BLOW * h.MaxHealth * (aRank / vRank) ^ Arena.RANK_EDGE
		if not inst.blood then
			local _,aroot=humOf(attacker)
			local function inside(r)
				local d=r.Position-inst.center
				return math.abs(d.Y)<12 and d.X*d.X+d.Z*d.Z<=121
			end
			if aroot and inside(aroot) and not inside(root) then dmg*=1.18 end
		end
		if (proxy.exposedUntil or 0) > now then
			dmg *= proxy.exposeMult or 1
		end
		-- (a Hunter under a weakening curse hits softer)
		local ap = inst.proxies[attacker]
		if ap and (ap.weakUntil or 0) > now then
			dmg *= ap.weakMult or 1
		end
		dmg = math.min(dmg, h.MaxHealth * Arena.CAP)
		if A.fair then
			dmg = A.fair(attacker, dmg, h.MaxHealth) -- (what a form may take in the ring: Hunter/Forms.DUEL)
		end
		if proc then
			dmg = math.min(dmg * Arena.PROC, h.MaxHealth * Arena.PROC_CAP)
		end
		-- the blow that would take them past the line stops at it
		local floor = inst.sides[victim].floor
		local line = if inst.blood then 1 else floor
		dmg = math.min(dmg, math.max(0, h.Health - line))
		local before = h.Health
		L.strikePlayer(inst.proxies[attacker] or proxy, victim, dmg)
		local real = math.max(0, before - h.Health)
		inst.sides[victim].taken += real
		inst.sides[attacker].dealt += real
		if crit and real > 0 then
			L.fx("dmg", { at = { root.Position.X, root.Position.Y + 4, root.Position.Z }, amount = 0, kind = "crit", player = victim.UserId })
		end
		if h.Health <= line + 0.5 then
			finish(inst, attacker, if inst.blood then "down" else "floor")
		elseif now - (inst.toldAt or 0) > 0.15 then
			tell(inst)
		end
		return real > 0
	end

	-- yielding: leaving the hall before it's done
	function A.leave(p: Player)
		local inst = byPlayer[p]
		if not inst then
			return
		end
		if not inst.done then
			finish(inst, foeIn(inst, p) :: Player, "yield")
		end
		putBack(inst, p)
		if byPlayer[inst.a] ~= inst and byPlayer[inst.b] ~= inst then
			destroy(inst)
		end
	end
	function A.left(p: Player)
		local inst = byPlayer[p]
		if not inst then
			return
		end
		if not inst.done then
			finish(inst, foeIn(inst, p) :: Player, "left")
		end
		byPlayer[p] = nil
	end
	-- (a body that fell in here anyway: the duel is over, it isn't the street's business)
	function A.onDown(p: Player): boolean
		local inst = byPlayer[p]
		if not inst then
			return false
		end
		if not inst.done then
			finish(inst, foeIn(inst, p) :: Player, "down")
		end
		return true
	end

	function A.step(now: number)
		for _, inst in instances do
			if inst.state == "count" then
				if now >= inst.goAt then
					inst.state = "fight"
					inst.startedAt = now
					for _, p in { inst.a, inst.b } do
						local h = humOf(p)
						if h then
							h.WalkSpeed = inst.sides[p].speed
						end
						local px = inst.proxies[p]
						if px then
							px.def.speed = inst.sides[p].speed
						end
					end
					fxTo(inst, "duelGo", {})
					tell(inst)
				elseif math.ceil(inst.goAt - now) ~= inst.countSaid then
					inst.countSaid = math.ceil(inst.goAt - now)
					fxTo(inst, "duelCount", { n = inst.countSaid })
					tell(inst)
				end
			elseif inst.state == "fight" and not inst.done then
				-- either one gone: the other wins
				for _, p in { inst.a, inst.b } do
					if not p.Parent then
						finish(inst, foeIn(inst, p) :: Player, "left")
					end
				end
				if not inst.done and now - inst.startedAt >= Arena.TIME_LIMIT then
					-- time: whoever has lost the smaller share of their Health
					local ha, hb = humOf(inst.a), humOf(inst.b)
					local ra = if ha then ha.Health / math.max(1, ha.MaxHealth) else 0
					local rb = if hb then hb.Health / math.max(1, hb.MaxHealth) else 0
					finish(inst, if ra >= rb then inst.a else inst.b, "time")
				end
				if not inst.done and now - (inst.toldAt or 0) > 1 then
					tell(inst)
				end
			end
			if inst.done and inst.closeAt and now >= inst.closeAt then
				destroy(inst)
			end
		end
	end

	A.instances = instances
	return A
end

return Arena
