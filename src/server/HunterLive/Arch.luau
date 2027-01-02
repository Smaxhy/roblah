--[[
	THE ARCH MONARCH ON THE SERVER (Hunter/ArchMonarch says what it is). It is the form's fourth tier
	(HunterLive/Forms runs it: Z, its time, its end); this is what only it has:
		Arch.install(P, H, L, T, F) -> K
		K.open(session)                    awake for good (tests, the mod menu); K.close(session, n?)
		K.ready(session) -> list, all      what is still missing before its quest starts
		K.felled(player, session, m)       a boss fell while a crown's form was on: one wing is lit
		K.film(player, session)            the first time, in a quiet place: the film plays first
		K.begin / K.step / K.volley / K.stop   called by Forms (step: a wing strikes with every blow, and they mend)
	THE SYSTEM's weapon in hand is one with the wings while it lasts (ArchMonarch.MERGE): ArchArm on the character is
	its id, for everybody's screen; every fourth blow that strikes calls down a giant one (how = "giant").
	Its plays are P.R.arch: every blow goes through c.hit, so through Hunter/Scaling. client/ArchFx draws them.
	On the character while it is on: ArchLit ("101000", in the order of ArchMonarch.KINDS). Always, for one who
	could become it: ArchQuest (0..6, wings lit so far), and nothing once it is awake.
]]
local Arch = {}

function Arch.install(P: any, H: any, L: any, T: any, F: any): any
	local LifeSim = (_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"))
	local Data = require(LifeSim:WaitForChild("Hunter"):WaitForChild("ArchMonarch")) :: any
	local Forms = F.Data
	local PW = F.PW
	local Weapons = require(LifeSim.Hunter:WaitForChild("Weapons")) :: any
	local Feel = require(LifeSim.Hunter:WaitForChild("WeaponFeel")) :: any
	local V = Vector3.new
	local K: any = { Data = Data }
	local KINDS = Data.KINDS

	-- ══ who ══
	local function over(life: any): boolean
		local ok, how = pcall(function()
			return (require(LifeSim.Games.BitLeveling.MeasureEnd) :: any).ended(life)
		end)
		return ok and how ~= nil
	end
	function K.ready(session: any): ({ any }, boolean)
		local U, life = L.up(), L.lifeOf(session)
		if not U or not life then
			return {}, false
		end
		return Data.needs(life, U.levelOf(session), U.tierOf(session), over(life))
	end
	function K.awake(session: any): boolean
		local U, life = L.up(), L.lifeOf(session)
		return life ~= nil and Data.of(life) == "open" and U ~= nil and U.tierOf(session) >= Data.NEED.up
	end
	function K.open(session: any)
		local life = L.lifeOf(session)
		if life then
			life.hlArch = { open = true }
		end
	end
	function K.close(session: any, n: number?)
		local life = L.lifeOf(session)
		if life then
			life.hlArch = { n = n or 0 }
		end
	end
	-- (the class's page, client/UI/LadderPanel: the Leveler's alone, once there is a crown)
	function K.view(session: any): any?
		local life = L.lifeOf(session)
		if not life or type(life.flags) ~= "table" or life.flags.leveler ~= true or (L.up() and L.up().tierOf(session) or 0) < Data.NEED.up then
			return nil
		end
		local list, all = K.ready(session)
		local open = Data.of(life) == "open"
		return { open = open, lit = Data.lit(life), of = Data.NEED.wings, all = all, needs = if open then nil else list }
	end
	-- a boss of A-rank or more, brought down in the crown's own form
	function K.felled(player: any, session: any, m: any): boolean
		local life = L.lifeOf(session)
		if not life or Data.of(life) == "open" or not (m.boss or m.worldBoss) or (tonumber(m.rank) or 6) < 5 then
			return false
		end
		local _, all = K.ready(session)
		if not all then
			return false
		end
		local n = Data.lit(life) + 1
		life.hlArch = { n = n }
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root then
			H.fx("reign", { ev = "form", how = "wing", player = player.UserId, at = T.v3t(root.Position), kind = KINDS[n], k = n, of = Data.NEED.wings })
		end
		if n >= Data.NEED.wings then
			life.hlArch = { open = true }
			return true -- (awake: Forms sees the higher tier and says so)
		end
		return false
	end

	local function small(m: any): boolean
		return T.small(m) and m.hum.Health > 0
	end

	-- ══ while it is on ══
	local function word(on: any): string
		local s = ""
		for _, kind in KINDS do
			s ..= if on.lit[kind] then "1" else "0"
		end
		return s
	end
	local function show(on: any)
		if on.ch and on.ch.Parent then
			on.ch:SetAttribute("ArchLit", word(on))
		end
	end
	local function give(player: any, session: any, slot: string, id: string, readyAt: number)
		local on = F.of(session)
		local cool = H.cools[player]
		if not on or not cool then
			return
		end
		on.moves[slot] = id
		cool[slot] = readyAt
		local U = L.up()
		if U then
			pcall(U.refresh, player, session)
		end
		H.tell(player, { cooldown = { slot = slot, left = math.max(0, readyAt - os.clock()), id = id } })
	end
	-- (what is in their hand: one of THE SYSTEM's becomes one with the wings. Asked again at every step, for they may
	-- take another in the middle of it)
	local function arm(session: any, on: any)
		local life = L.lifeOf(session)
		local id = life and type(life.gear) == "table" and life.gear.weapon or nil
		if on.armId == id and on.armLife == life then
			return
		end
		if on.armLife then
			PW.wings[on.armLife] = nil
		end
		on.armId, on.armLife = id, life
		on.arm = if Weapons.isOver(id) then (Weapons.parse(id)) else nil
		if life and not on.duel then
			PW.wings[life] = if on.arm then Data.MERGE.gear else 1
		end
		if on.ch and on.ch.Parent then
			on.ch:SetAttribute("ArchArm", on.arm)
		end
	end
	function K.begin(_player: any, session: any, on: any)
		on.lit, on.count, on.landsAt = {}, 0, 0
		on.crownUlt = on.moves.G
		show(on)
		arm(session, on)
	end
	function K.stop(on: any)
		if on.armLife then
			PW.wings[on.armLife] = nil
		end
		if on.ch and on.ch.Parent then
			on.ch:SetAttribute("ArchLit", nil)
			on.ch:SetAttribute("ArchArm", nil)
			on.ch:SetAttribute("ArchHue", nil)
		end
	end
	local function light(player: any, session: any, on: any, kind: string)
		on.hue = kind -- (the last element they used: the color of a merged weapon, on everybody's screen)
		if on.ch and on.ch.Parent then
			on.ch:SetAttribute("ArchHue", kind)
		end
		if on.lit[kind] then
			return
		end
		on.lit[kind] = true
		on.count += 1
		show(on)
		if on.count >= #KINDS and on.moves.G ~= Data.LANDS then
			-- (all six: the lands are theirs to call, and what the crown's own still had to rest is kept)
			on.crownAt = (H.cools[player] or {}).G or 0
			give(player, session, "G", Data.LANDS, math.max(os.clock(), on.landsAt))
			H.fx("reign", { ev = "form", how = "six", player = player.UserId, at = T.v3t(on.ch.HumanoidRootPart.Position) })
		end
	end
	-- (all six at once: the mod menu)
	function K.all(player: any, session: any): boolean
		local on = F.of(session)
		if not on or on.tier ~= Data.TIER or not on.lit then
			return false
		end
		for _, kind in KINDS do
			light(player, session, on, kind)
		end
		return true
	end
	-- EVERY BLOW IS A WING'S TOO: the hand strikes, and the next wing after it, right through whoever stands before
	-- them. The last of a string goes all the way round
	local function alive(player: any, session: any, on: any): (any, any)
		local ch = on.ch
		local h = ch and ch.Parent and ch:FindFirstChildOfClass("Humanoid")
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		if not h or not root or h.Health <= 0 or F.of(session) ~= on or player.Character ~= ch then
			return nil, nil
		end
		return h, root
	end
	-- (what a plain blow of theirs is worth right now, with everything that is true for the moment; a slow weapon's as
	-- much more as it is slower, or six wings would be made for fists alone)
	local function blow(player: any, life: any): number
		local w = H.walking[player]
		local ch = player.Character
		return (w and w.blowBase or H.unit(life)) * Feel.of(ch and ch:GetAttribute("WeaponFamily")).tempo
	end
	-- A GIANT ONE: with the weapon and the wings as one, every fourth blow that strikes brings it down on whoever was struck
	local function giant(player: any, session: any, on: any, m: any)
		local now, M = os.clock(), Data.MERGE.giant
		local at = on.arm and m and not m.removed and H.monsterPos(m)
		if not at or now < (on.giantAt or 0) then
			return
		end
		on.giantAt = now + M.gap
		local kind = on.hue or KINDS[((on.cutN or 1) - 1) % #KINDS + 1]
		H.fx("reign", { ev = "form", how = "giant", player = player.UserId, at = T.v3t(at), arm = on.arm, kind = kind, radius = M.radius, time = M.wait })
		task.delay(M.wait, function()
			local _, root = alive(player, session, on)
			local life = L.lifeOf(session)
			if not root or not life then
				return
			end
			local n = 0
			for _, x in H.monstersIn(at, M.radius) do
				if x.hum.Health > 0 and n < M.most then
					n += 1
					H.as(player, H.hurt, x, blow(player, life) * M.worth * (M.by[on.class] or 1), life, nil, true, Data.ELEMENT[kind])
					if small(x) then
						H.push(x, at, { knock = 20, launch = true })
					end
				end
			end
		end)
	end
	local function cut(player: any, session: any, on: any, last: boolean)
		local C = Data.CUT
		local _, root = alive(player, session, on)
		if not root then
			return
		end
		on.cutN = (on.cutN or 0) + 1
		local kind = KINDS[(on.cutN - 1) % #KINDS + 1]
		local face = root.CFrame.LookVector
		local dir = V(face.X, 0, face.Z)
		dir = if dir.Magnitude > 0.05 then dir.Unit else V(0, 0, -1)
		local a = P.aimedAt(player)
		if a then
			local to = V(a[1] - root.Position.X, 0, a[3] - root.Position.Z)
			dir = if to.Magnitude > 1 then to.Unit else dir
		end
		local reach = if last then C.round else C.range
		H.fx("reign", { ev = "form", how = "cut", player = player.UserId, at = T.v3t(root.Position), dir = { dir.X, 0, dir.Z }, kind = kind, k = on.cutN, radius = reach, last = last or nil, time = C.wait })
		task.delay(C.wait, function()
			local _, now = alive(player, session, on)
			local life = L.lifeOf(session)
			if not now or not life then
				return
			end
			local at, n, first = now.Position, 0, nil :: any
			for _, m in H.monstersIn(at, reach) do
				local mp = H.monsterPos(m)
				if mp and m.hum.Health > 0 and n < C.most then
					local off = V(mp.X - at.X, 0, mp.Z - at.Z)
					if last or off.Magnitude < 7 or off.Unit:Dot(dir) > C.wide then
						n += 1
						first = first or m
						H.as(player, H.hurt, m, blow(player, life) * (if last then C.last else C.worth) * Data.wingOf(on.class), life, nil, true, Data.ELEMENT[kind])
						if small(m) then
							H.push(m, at, { knock = if last then 24 else 9 })
						end
					end
				end
			end
			if first and on.arm then
				on.struckN = (on.struckN or 0) + 1
				H.fx("reign", { ev = "form", how = "armHit", player = player.UserId, at = T.v3t(H.monsterPos(first) or at), kind = on.hue or kind, last = last or nil })
				if on.struckN % Data.MERGE.giant.every == 0 then
					giant(player, session, on, first)
				end
			end
		end)
	end
	-- (every step of the server: a blow begun, and once a second what comes back to them)
	function K.step(player: any, session: any, on: any, w: any, now: number)
		arm(session, on)
		if w.blowId ~= on.cutId then
			local first = on.cutId == nil and now - on.at < 0.3
			on.cutId = w.blowId
			if not first and not on.ending and now - on.at > Data.BURST then
				cut(player, session, on, if w.blowEnd then true else false) -- ("light" or "heavy": the last of a string)
			end
		end
		if now >= (on.mendAt or 0) then
			on.mendAt = now + 1
			local h = alive(player, session, on)
			if h then
				h.Health = math.min(h.MaxHealth, h.Health + h.MaxHealth * Data.STAND.mend)
			end
		end
	end
	-- WHAT GETS THROUGH TO THEM, and the bud (the ring against another Hunter has its own rules: Forms.DUEL)
	local function onOf(player: any): (any, any)
		local session = L.sessions[player]
		local on = session and F.of(session)
		return if on and on.lit and not on.duel then on else nil, session
	end
	local Tr = F.traits -- (server/HunterLive/Traits: asked by every blow a Hunter takes)
	local struck0, lethal0 = Tr and Tr.struck, Tr and Tr.lethal
	if struck0 then
		function Tr.struck(player: any, life: any, m: any, amount: number): number
			local on = onOf(player)
			return struck0(player, life, m, if on then amount * Data.STAND.through else amount)
		end
		function Tr.lethal(player: any, life: any, h: any): boolean
			if lethal0(player, life, h) then
				return true
			end
			local on, session = onOf(player)
			local root = on and on.ch and on.ch:FindFirstChild("HumanoidRootPart")
			if not on or on.bud or not root then
				return false
			end
			local B = Data.STAND.bud
			on.bud = true
			local w = H.walking[player]
			if w then
				w.invulnUntil = math.max(w.invulnUntil or 0, os.clock() + B.safe)
			end
			h.Health = math.max(h.Health, h.MaxHealth * B.up)
			H.fx("reign", { ev = "form", how = "bud", player = player.UserId, at = T.v3t(root.Position), radius = B.radius, time = B.at })
			task.delay(B.at, function()
				local _, r2 = alive(player, session, on)
				local now = L.lifeOf(session)
				if not r2 or not now then
					return
				end
				for _, m in H.monstersIn(r2.Position, B.radius) do
					if m.hum.Health > 0 then
						H.as(player, H.hurt, m, blow(player, now) * B.worth, now, nil, true, "mana")
						if small(m) then
							H.push(m, r2.Position, { knock = 60, launch = true })
							H.stun(m, 1)
						end
					end
				end
			end)
			return true
		end
	end

	-- the end of a string: a feather of every lit wing (two at least) goes after whoever is near
	function K.volley(player: any, session: any, on: any)
		local now = os.clock()
		if now < (on.volleyAt or 0) or on.over then
			return
		end
		on.volleyAt = now + Data.VOLLEY.gap
		local root = on.ch:FindFirstChild("HumanoidRootPart")
		local list = root and H.monstersIn(root.Position, Data.VOLLEY.range) or {}
		if #list == 0 then
			return
		end
		table.sort(list, function(a, b)
			local pa, pb = H.monsterPos(a), H.monsterPos(b)
			return (if pa then (pa - root.Position).Magnitude else 1e6) < (if pb then (pb - root.Position).Magnitude else 1e6)
		end)
		local kinds = {}
		for _, kind in KINDS do
			if on.lit[kind] then
				table.insert(kinds, kind)
			end
		end
		while #kinds < 2 do
			table.insert(kinds, KINDS[math.random(#KINDS)])
		end
		local spots, whom = {}, {}
		for i = 1, #kinds do
			local m = list[(i - 1) % #list + 1]
			local mp = H.monsterPos(m)
			if mp then
				table.insert(spots, T.v3t(mp))
				table.insert(whom, { m = m, kind = kinds[i] })
			end
		end
		H.fx("reign", { ev = "form", how = "volley", player = player.UserId, at = T.v3t(root.Position), kinds = kinds, spots = spots, time = Data.VOLLEY.wait })
		task.delay(Data.VOLLEY.wait, function()
			local life = L.lifeOf(session)
			if F.of(session) ~= on or not life then
				return
			end
			for _, x in whom do
				if not x.m.removed and x.m.hum.Health > 0 then
					H.as(player, H.hurt, x.m, blow(player, life) * Data.VOLLEY.worth * Data.wingOf(on.class), life, nil, true, Data.ELEMENT[x.kind])
				end
			end
		end)
	end

	-- ══ the film, once ══ (they are in no danger while it plays: its place is quiet, and nothing can hurt them)
	function K.film(player: any, session: any): boolean
		local life = L.lifeOf(session)
		local a = life and life.hlArch
		local ch = player.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		if not a or not a.open or a.seen or not root then
			return false
		end
		for _, m in H.monstersIn(root.Position, Data.QUIET) do
			if m.hum.Health > 0 then
				return false -- (somebody to fight: it comes over them at once, and the film another time)
			end
		end
		a.seen = true
		local w = H.walking[player]
		w.invulnUntil = math.max(w.invulnUntil or 0, os.clock() + Data.FILM)
		return true
	end

	-- ══ ITS MOVES ══
	local A: { [string]: (any, any, any) -> () } = {}
	local function flatTo(a: Vector3, b: Vector3): (Vector3, number)
		local off = V(b.X - a.X, 0, b.Z - a.Z)
		return if off.Magnitude > 0.5 then off.Unit else V(0, 0, -1), off.Magnitude
	end
	-- (each of yours under it, and the party's own Hunters)
	local function mend(c: any, at: Vector3, radius: number, share: number)
		for _, p in H.playersIn(at, radius) do
			c.as(H.healPlayer, p, share)
		end
		for _, r in H.npcAlliesIn(at, radius) do
			H.healNpc(r, share)
		end
	end

	-- ── SAND: a wall of it rolls to where you aim, takes the small ones along, and stands there ──
	function A.sand(c, ab)
		local pos = c.root.Position
		local to = T.at(c, ab.range, ab.radius)
		local dir, far = flatTo(pos, to)
		local roll = 0.35 + far / 110
		c.say("storm", { at = pos, to = to, dir = dir, radius = ab.radius, time = roll, hold = ab.duration })
		for _, m in H.along(pos - dir * 6, dir, far + 6, ab.radius) do
			local mp = H.monsterPos(m)
			if mp then
				c.after(roll * math.clamp((mp - pos).Magnitude / math.max(far, 1), 0, 1), function()
					c.hit(m, 0.2, pos)
					if small(m) then
						H.push(m, to, { pull = true })
					end
				end)
			end
		end
		c.after(roll, function()
			local n = math.max(1, math.floor(ab.duration / ab.tick))
			local k = 0
			c.run(ab.duration + 0.05, ab.tick, function()
				k += 1
				for _, m in H.monstersIn(to, ab.radius) do
					c.hit(m, 0.55 / n, to, true)
					if small(m) then
						H.push(m, to, { pull = true })
					end
				end
				return k < n
			end, function(ok: boolean)
				if ok then
					c.all(H.monstersIn(to, ab.radius * 1.1), 0.25, to)
				end
			end)
		end)
	end

	-- ── STONE: a run over the keys of a piano, in basalt. What it threw up comes down again ──
	function A.stone(c, ab)
		local pos = c.root.Position
		local dir = T.toward(c, ab.range)
		local n, step = ab.count, 0.065
		c.say("keys", { at = pos, to = pos + dir * ab.range, dir = dir, radius = ab.width, k = n, time = n * step })
		local list = H.along(pos, dir, ab.range, ab.width)
		for _, m in list do
			local mp = H.monsterPos(m)
			if mp then
				c.after(n * step * math.clamp((mp - pos).Magnitude / ab.range, 0, 1), function()
					c.hit(m, 0.55, pos)
					if small(m) then
						H.push(m, pos, { knock = 20, launch = true })
					end
				end)
			end
		end
		c.after(n * step + 0.65, function()
			c.say("fall", { at = pos, to = pos + dir * ab.range, dir = dir, radius = ab.width, k = n })
			c.after(0.22, function()
				c.all(H.along(pos, dir, ab.range, ab.width * 1.15), 0.45, pos)
			end)
		end)
	end

	-- ── ICE: a field of spears. What they hit stands still until it all breaks ──
	function A.ice(c, ab)
		local at = T.at(c, ab.range, ab.radius)
		c.say("spears", { at = at, radius = ab.radius, time = ab.delay })
		c.after(0.16, function()
			for _, m in H.monstersIn(at, ab.radius) do
				c.hit(m, 0.5, at)
				if small(m) then
					H.stun(m, ab.delay + 0.1)
				end
			end
		end)
		c.after(ab.delay, function()
			c.say("shatter", { at = at, radius = ab.radius * 1.1 })
			c.all(H.monstersIn(at, ab.radius * 1.1), 0.5, at)
		end)
	end

	-- ── WATER: out over them, and home again with them ──
	function A.water(c, ab)
		local pos = c.root.Position
		local dir = T.toward(c, ab.range)
		local function wall(from: Vector3, way: Vector3, share: number, k: number)
			local time = ab.range / 78
			c.say("wave", { at = from, to = from + way * ab.range, dir = way, radius = ab.width, time = time, k = k })
			for _, m in H.along(from, way, ab.range, ab.width) do
				local mp = H.monsterPos(m)
				if mp then
					c.after(time * V(mp.X - from.X, 0, mp.Z - from.Z).Magnitude / ab.range, function()
						c.hit(m, share, from)
						if small(m) then
							H.push(m, from, { knock = 42 })
						end
					end)
				end
			end
			return time
		end
		c.after(ab.delay, function()
			local time = wall(pos, dir, 0.55, 1)
			c.after(time + 0.25, function()
				wall(pos + dir * ab.range, -dir, 0.45, 2)
			end)
		end)
	end

	-- ── FIRE: a volcano where you aim, and what it throws goes after your foes ──
	function A.fire(c, ab)
		local at = T.at(c, ab.range, ab.radius)
		local n = math.max(1, math.floor(ab.duration / ab.tick))
		c.say("cone", { at = at, radius = ab.radius, time = ab.duration + 0.5 })
		c.after(0.4, function()
			for _, m in H.monstersIn(at, ab.radius) do
				c.hit(m, 0.18, at)
				if small(m) then
					H.push(m, at, { knock = 26, launch = true })
				end
			end
			local k = 0
			c.run(ab.duration + 0.05, ab.tick, function()
				k += 1
				local list = H.monstersIn(at, ab.radius * 1.9)
				local m = #list > 0 and list[(k - 1) % #list + 1]
				local mp = m and H.monsterPos(m)
				local a = k * 2.4
				local to = mp or at + V(math.cos(a), 0, math.sin(a)) * ab.radius * (0.5 + 0.5 * (k % 3) / 2)
				c.say("meteor", { at = at, to = to, time = 0.5, k = k, radius = 6 })
				c.after(0.5, function()
					for _, x in H.monstersIn(to, 6) do
						c.hit(x, 0.46 / n, to, k < n)
					end
				end)
				return k < n
			end)
		end)
	end

	-- ── LEAF: a great tree. Its petals cut them and mend yours ──
	function A.leaf(c, ab)
		local at = T.at(c, ab.range, ab.radius * 0.4)
		c.say("tree", { at = at, radius = ab.radius, time = ab.duration + 0.4 })
		c.after(0.4, function()
			local n = math.max(1, math.floor(ab.duration / ab.tick))
			local k = 0
			c.run(ab.duration + 0.05, ab.tick, function()
				k += 1
				c.all(H.monstersIn(at, ab.radius), 0.6 / n, at, true)
				mend(c, at, ab.radius, 0.3 / n)
				return k < n
			end, function(ok: boolean)
				if ok then
					c.say("bloom", { at = at, radius = ab.radius * 1.15 })
					c.all(H.monstersIn(at, ab.radius * 1.15), 0.4, at)
				end
			end)
		end)
	end

	-- ── THE COMET: up, the wings shut, and down on them ──
	function A.dive(c, ab, on)
		local pos = c.root.Position
		local at, down_ = T.at(c, ab.range, ab.radius), false
		local time = ab.duration
		T.safe(c, time + 1)
		c.msg.steer = time
		c.say("rise", { at = pos, to = at, time = time, radius = ab.radius })
		local run: any = nil
		local function down()
			if down_ then
				return
			end
			down_ = true
			c.stopWaiting()
			local here = c.root.Position
			local low = V(here.X, pos.Y, here.Z)
			local dir, far = flatTo(low, at)
			local d = if far > 0.5 then H.clearDistance(low, dir, far) else 0
			local dest = low + dir * d
			c.say("dive", { at = V(here.X, pos.Y, here.Z), to = V(dest.X, c.floorY, dest.Z), time = 0.3, radius = ab.radius })
			T.safe(c, 1.1)
			c.after(0.3, function()
				T.land(c, dest, dir)
				local more = 0.7 + 0.05 * (on and on.count or 6)
				for _, m in H.monstersIn(dest, ab.radius) do
					c.hit(m, more, dest)
					if small(m) then
						H.push(m, dest, { knock = 48, launch = true })
						H.stun(m, 0.8)
					end
				end
				c.say("crash", { at = V(dest.X, c.floorY, dest.Z), radius = ab.radius, k = on and on.count or 6 })
			end)
			if run then
				run.stop()
			end
		end
		run = c.run(time, 0.1, function()
			if down_ then
				return false
			end
			local want = F.aimed(c, ab.range)
			at = at:Lerp(V(want.X, at.Y, want.Z), 0.4)
			c.say("mark", { at = V(at.X, c.floorY, at.Z), radius = ab.radius })
			return true
		end, function(ok: boolean)
			if ok and not down_ then
				H.as(c.player, down)
			end
		end)
		c.again(time, "DOWN", down, 0.5)
	end

	-- ── SIX LIVING LANDS: the ground breaks in six, each strikes in its turn, and one beat of the wings ends it ──
	function A.lands(c, ab, on)
		local pos = c.root.Position
		local floor = V(pos.X, c.floorY, pos.Z)
		local R, n, gap = ab.radius, ab.count, ab.tick
		local first = 0.75
		local face = P.facing(c)
		local turn = math.atan2(face.X, face.Z)
		T.safe(c, first + n * gap + 1.4)
		c.say("break", { at = floor, radius = R, time = first + n * gap + 0.35, dir = face, turn = turn })
		c.run(first, 0.2, function()
			for _, m in H.monstersIn(pos, R) do
				local mp = H.monsterPos(m)
				if mp and small(m) and (mp - pos).Magnitude > 16 then
					H.push(m, pos, { pull = true })
				end
			end
			return true
		end)
		for k = 1, n do
			c.after(first + (k - 1) * gap, function()
				-- (the wings are laid out round them as on the back: land k's middle, client/ArchFx)
				local mid = turn + (k - 0.5) / n * math.pi * 2
				c.say("strike", { at = floor, radius = R, k = k, turn = mid, kind = KINDS[k] })
				c.after(0.18, function()
					for _, m in H.monstersIn(pos, R) do
						local mp = H.monsterPos(m)
						local a = mp and math.atan2(mp.X - pos.X, mp.Z - pos.Z) or mid
						local off = math.abs((a - mid + math.pi) % (2 * math.pi) - math.pi)
						-- (its own land strikes hardest; whoever stands at the feet of all six gets a bit of each)
						c.hit(m, if off <= math.pi / n then 0.24 else 0.085, pos, k > 1)
					end
				end)
			end)
		end
		c.after(first + n * gap + 0.35, function()
			c.say("beat", { at = floor, radius = R * 1.15, dir = face })
			for _, m in H.monstersIn(pos, R * 1.15) do
				local mp = H.monsterPos(m)
				c.after(if mp then (mp - pos).Magnitude / (R * 1.15) * 0.4 else 0, function()
					c.hit(m, 0.34, pos)
					if small(m) then
						H.push(m, pos, { knock = 80, launch = true })
					end
				end)
			end
			-- (spent: the wings go dark, and G is the crown's own again)
			local session = L.sessions[c.player]
			if on and F.of(session) == on then
				on.lit, on.count = {}, 0
				on.landsAt = os.clock() + Data.REST
				show(on)
				give(c.player, session, "G", on.crownUlt, on.crownAt or 0)
			end
		end)
	end

	P.R.arch = function(c: any, ab: any, form: string)
		local session = L.sessions[c.player]
		local on = F.of(session)
		if on and on.tier < Data.TIER then
			on = nil
		end
		A[form](c, ab, on)
		if not on then
			return
		end
		for slot, k in Data.KEYS do
			if k[1] == form or k[2] == form then
				light(c.player, session, on, form)
				-- (the key turns over to its other element, and rests as it would have)
				c.after(Data.TURN, function()
					if F.of(session) == on then
						give(c.player, session, slot, Data.MOVE[Data.other(slot, form)], (H.cools[c.player] or {})[slot] or 0)
					end
				end)
			end
		end
	end
	local _ = Forms
	return K
end

return Arch
