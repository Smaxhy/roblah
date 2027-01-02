--[[
	WHAT ONLY ONE MONARCH CAN DO, ON THE SERVER (BitLeveling, ORIGINAL). Hunter/Reign says what each
	one is. This keeps one state a Hunter, asks their Monarch's own file what a string's end, a
	dodge, a blow or a second going by does to it, and tells their client what the small widget shows.

		Reigns.install(PW, H, L) -> R       H: init's helpers (Plays' own), L: { hurt, sessions, lifeOf, up }
		R.of(player) -> st?                 what they hold now: { id, tier, form, ... }
		R.sync(player)                      their class upgrade or crown changed
		R.clear(player)

	A Monarch's file (Edges, Bloom...) gives a table:
		new(st)                             its state
		ender(st, m, amount, how)           a string's last blow landed ("light" | "heavy")
		dodge(st)                           they dodged
		struck(st, m, amount) -> amount     a blow is about to land on them
		step(st, now)                       four times a second
		form(st, on)                        the upgraded form began or ended
		hud(st) -> { n, max, word?, hot? }  what the widget shows
		clear(st)                           they left the room, fell, or changed crowns
		moves, crown = { [form] = (c, ab, st) -> () }    its moves (Hunter/Reign), as Plays runs them

	It hooks into Plays' own calls (onHurt, struck, step, clear), so nothing else has to know. No
	damage here has a multiplier of its own: a move's blades and roots spend what the move was worth,
	and a string's leave with a share of the blow that left them.
]]
local Reigns = {}

local STEP = 0.25
local FILES = { edges = "Edges", bloom = "Bloom", winter = "Winter", furnace = "Furnace", bastion = "Bastion", veil = "Veil", storm = "Storm", mountain = "Mountain", horizon = "Horizon", wilds = "Wilds", dawn = "Dawn", host = "Host",
	anvil = "Anvil", codex = "Codex", venoms = "Venoms", tide = "Tide", sky = "Sky", choir = "Choir", grave = "Grave" }

function Reigns.install(PW: any, H: any, L: any): any
	local P = H.plays or PW.plays
	local Reign = require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("Reign")) :: any
	local Abilities = require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("Abilities")) :: any
	local R: any = { Reign = Reign }
	local states: { [any]: any } = {}
	local kinds: { [string]: any } = {}
	local serial = 0

	-- ── what the Monarchs' files work with ──
	local T: any = { H = H, P = P, small = P.small, land = P.land }
	function T.id(): number
		serial += 1
		return serial
	end
	function T.v3t(v: Vector3): { number }
		return { math.floor(v.X * 10 + 0.5) / 10, math.floor(v.Y * 10 + 0.5) / 10, math.floor(v.Z * 10 + 0.5) / 10 }
	end
	function T.body(st: any): (any, any, any)
		local ch = st.player.Character
		local h = ch and ch:FindFirstChildOfClass("Humanoid")
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		if not h or not root or h.Health <= 0 then
			return nil, nil, nil
		end
		return ch, h, root
	end
	function T.floor(root: any, h: any): number
		local leg = root.Parent and root.Parent:FindFirstChild("Left Leg") -- (R6: its legs carry it)
		return root.Position.Y - (h.HipHeight + root.Size.Y / 2 + (if leg and leg:IsA("BasePart") then leg.Size.Y else 0))
	end
	function T.floorAt(st: any): number?
		local _, h, root = T.body(st)
		return root and T.floor(root, h) or nil
	end
	-- the foe a cast is meant for: the nearest to its aim, else the first ahead
	function T.pick(c: any, range: number): any
		return P.picked(c, c.aim, range)
	end
	-- foes in front, as far as `range`
	function T.ahead(pos: Vector3, look: Vector3, range: number, arc: number): { any }
		local out = {}
		for _, m in H.monstersIn(pos, range) do
			local mp = H.monsterPos(m)
			if mp and ((mp - pos).Magnitude < 4 or look:Dot(H.flat(mp - pos)) > arc) then
				table.insert(out, m)
			end
		end
		return out
	end
	-- where an aimed move lands (the foe picked, else the place aimed at)
	function T.at(c: any, range: number, radius: number): Vector3
		local m = T.pick(c, range)
		return m and H.monsterPos(m) or c.smartAim(range, radius)
	end
	-- the way to the foe they aim at, else the way they look
	function T.toward(c: any, range: number): Vector3
		local m = T.pick(c, range)
		local mp = m and H.monsterPos(m)
		local off = mp and Vector3.new(mp.X - c.root.Position.X, 0, mp.Z - c.root.Position.Z)
		return if off and off.Magnitude > 0.5 then off.Unit else c.look
	end
	function T.nearest(at: Vector3, range: number, not_: { [any]: boolean }?): any
		local best, bd = nil, range
		for _, m in H.monstersIn(at, range) do
			local mp = H.monsterPos(m)
			if mp and m.hum.Health > 0 and not (not_ and not_[m]) then
				local d = Vector3.new(mp.X - at.X, 0, mp.Z - at.Z).Magnitude
				if d < bd then
					best, bd = m, d
				end
			end
		end
		return best
	end
	-- the places of up to `n` foes, for a message
	function T.spots(list: { any }, n: number): { { number } }
		local out = {}
		for _, m in list do
			local mp = #out < n and H.monsterPos(m)
			if mp then
				table.insert(out, T.v3t(mp))
			end
		end
		return out
	end
	function T.safe(c: any, seconds: number)
		local w = H.walking[c.player]
		if w then
			w.invulnUntil = math.max(w.invulnUntil or 0, os.clock() + seconds)
		end
	end
	-- along a clear line the way they aim (`to`: only as far as the aim). From, to, which way
	T.PAST, T.BESIDE = 8, 5 -- (studs)
	function T.dash(c: any, range: number, safe: number, to: boolean?): (Vector3, Vector3, Vector3)
		local pos, look = c.root.Position, c.look
		local far = range
		if to then
			local p = H.aimPoint(c.aim, pos, look, range)
			local off = Vector3.new(p.X - pos.X, 0, p.Z - pos.Z)
			if off.Magnitude > 3 then
				far, look = math.min(range, off.Magnitude), off.Unit
			else
				-- (pointed at one's own feet, or at a foe one stands in: here, not a street away)
				far = off.Magnitude
			end
		end
		-- (it leaves you by them, not a street away from the fight and not inside one: through everyone in
		-- the way and a few steps past the last, or where you point and a step short of who stands there)
		local last, near = nil, nil
		for _, m in H.along(pos, look, far + (if to then T.BESIDE else 0), 8) do
			local mp = H.monsterPos(m)
			local d = mp and (mp - pos):Dot(look)
			if d and d > 0 then
				last = math.max(last or 0, d)
				if math.abs(d - far) < T.BESIDE then
					near = math.min(near or math.huge, d)
				end
			end
		end
		if to then
			far = if near then math.max(0, near - T.BESIDE) else far
		elseif last then
			far = math.min(far, last + T.PAST)
		end
		local dest = pos + look * H.clearDistance(pos, look, far)
		T.land(c, dest, look)
		T.safe(c, safe)
		return pos, dest, look
	end
	-- (true while a crown's last move goes over the city: further down)
	local wide = false
	-- everyone sees it: { fx = "reign", id, ev, player, ... } (client/ReignFx)
	function T.say(st: any, ev: string, d: any?)
		local m = d or {}
		m.id, m.ev, m.player, m.tier = st.id, ev, st.player.UserId, st.tier
		if wide and (tonumber(m.radius) or 0) >= Abilities.ULT.city.over then
			m.city, m.radius = m.radius, Abilities.ULT.most -- (over the city: its own look is client/UltFx's)
		end
		H.fx("reign", m)
	end
	-- a blow of its own, outside a move: through the same groups and ceiling as every other
	function T.hurt(st: any, m: any, amount: number)
		local life = L.lifeOf(L.sessions[st.player])
		if life and amount > 0 and m.hum.Health > 0 then
			H.as(st.player, L.hurt, m, amount, life, nil, true, st.element, nil, nil)
		end
	end
	function T.later(st: any, t: number, fn: any)
		task.delay(t, function()
			local _, h = T.body(st)
			if h and states[st.player] == st then
				H.as(st.player, fn)
			end
		end)
	end

	-- ── one state a Hunter ──
	local function tell(st: any, always: boolean?)
		local k = kinds[st.id]
		local v = k.hud(st)
		v.id, v.tier = st.id, st.tier
		local said = string.format("%s:%s:%s:%s:%s", tostring(v.n), tostring(v.max), tostring(v.word), tostring(v.hot), tostring(v.tier))
		if always or said ~= st.said then
			st.said = said
			H.tell(st.player, { reign = v })
		end
	end
	local function drop(player: any, quiet: boolean?)
		local st = states[player]
		if not st then
			return
		end
		pcall(kinds[st.id].clear, st)
		states[player] = nil
		local ch = player.Character
		if ch then
			ch:SetAttribute("Reign", nil)
		end
		if not quiet and player.Parent then
			H.tell(player, { reign = false })
		end
	end
	local function begin(player: any, r: any, tier: number, sub: string): any
		drop(player, true)
		local st: any = { player = player, id = r.id, sub = sub, tier = tier, rule = r, element = nil, nextT = 0, form = false }
		local w = H.walking[player]
		st.room = w and w.dungeon
		st.dodge = w and w.lastDodge
		st.blow = w and w.blowId
		states[player] = st
		kinds[r.id].new(st)
		local ch = player.Character
		if ch then
			ch:SetAttribute("Reign", r.id)
		end
		tell(st, true)
		return st
	end
	local function wanted(player: any): (any, number, string?)
		local U = L.up()
		local session = L.sessions[player]
		if not U or not session then
			return nil, 0, nil
		end
		local tier = U.tierOf(session)
		if tier <= 0 then
			return nil, 0, nil
		end
		local sub = (U.crowns and U.crowns.path(session)) or U.subOf(session)
		local r = sub and Reign.byId[sub]
		return if r and kinds[r.id] then r else nil, tier, sub
	end
	function R.sync(player: any)
		local st = states[player]
		if not H.walking[player] then
			drop(player)
			return
		end
		local r, tier, sub = wanted(player)
		if not r then
			if st and not st.lent then
				drop(player)
			end
			return
		end
		if not st or st.id ~= r.id or st.tier ~= tier then
			begin(player, r, tier, sub :: string)
		end
	end
	function R.of(player: any): any
		return states[player]
	end
	function R.clear(player: any)
		drop(player)
	end

	-- ── a crown's last move over the city (Hunter/Abilities.ULT.city) ──
	-- What asks for a circle that wide gets only what belongs to the streets: no monster of a Gate or an
	-- island, no rival of somebody's duel, nobody who is not walking here; the nearest first, and no more
	-- than CITY.foes. Only while such a move is doing its work (`wide`): a mastered ultimate at the end
	-- of a string of blows is past CITY.over by itself, and in a Gate it must find the Gate's monsters
	local CITY = Abilities.ULT.city
	local function widely(fn: any): any
		return function(...)
			local was = wide
			wide = true
			local out = table.pack(pcall(fn, ...))
			wide = was
			if not out[1] then
				error(out[2], 0)
			end
			return table.unpack(out, 2, out.n)
		end
	end
	local function gap(a: Vector3, b: Vector3): number
		return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
	end
	local function ofStreets(m: any): boolean
		local mp = H.monsterPos(m)
		return mp ~= nil and not m.rival and m.dungeon == nil and not m.watcher and H.cityAt(mp)
	end
	local monstersIn, playersIn, npcAlliesIn = H.monstersIn, H.playersIn, H.npcAlliesIn
	function H.monstersIn(center: Vector3, radius: number): { any }
		local all = monstersIn(center, radius)
		if not wide or radius < CITY.over then
			return all
		end
		local list, far = {}, {}
		for _, m in all do
			if ofStreets(m) then
				far[m] = gap(H.monsterPos(m), center)
				table.insert(list, m)
			end
		end
		table.sort(list, function(a, b)
			return far[a] < far[b]
		end)
		for i = #list, CITY.foes + 1, -1 do
			list[i] = nil
		end
		return list
	end
	function H.playersIn(center: Vector3, radius: number): { any }
		local all = playersIn(center, radius)
		if not wide or radius < CITY.over then
			return all
		end
		local list = {}
		for _, p in all do
			if H.inStreets(p.player) then
				table.insert(list, p)
			end
		end
		return list
	end
	function H.npcAlliesIn(center: Vector3, radius: number): { any }
		local all = npcAlliesIn(center, radius)
		if not wide or radius < CITY.over then
			return all
		end
		local list = {}
		for _, a in all do
			if #list < CITY.foes and a.dungeon == nil then
				table.insert(list, a)
			end
		end
		return list
	end
	-- the same move, that wide: what it deals falls off past where it used to end. Its messages carry
	-- both sizes: `radius` is what it was, `city` how far it goes now (client/UltFx draws that)
	local function cityWide(c: any, ab: any): any
		local big = table.clone(ab)
		big.radius = Abilities.cityRadius(ab)
		local at, hit, say, after, run = c.root.Position, c.hit, c.say, c.after, c.run
		function c.after(t: number, fn: any)
			after(t, widely(fn))
		end
		function c.run(seconds: number, tick: number, step: any, done: any?): any
			return run(seconds, tick, widely(step), done and widely(done))
		end
		local since, struck = 0, 0
		function c.hit(m: any, share: number, from: Vector3?, light: boolean?)
			if not ofStreets(m) then
				return
			end
			local now = os.clock()
			if now - since > 0.1 then
				since, struck = now, 0
			end
			struck += 1
			if struck <= CITY.foes then
				hit(m, share * Abilities.cityShare(ab.radius, big.radius, gap(H.monsterPos(m), at)), from, light)
			end
		end
		function c.say(ev: string, d: any?)
			if d and tonumber(d.radius) then
				d.city, d.radius = d.radius, math.min(d.radius, ab.radius)
			end
			say(ev, d)
		end
		return big
	end

	-- a move only its Monarch can cast, cast by somebody else: a test's Hunter, or a crown put on this instant
	local function stateFor(player: any, id: string, ab: any): any
		local st = states[player]
		if not st or st.id ~= id then
			local sub
			for s, r in Reign.byId do
				if r.id == id then
					sub = s
				end
			end
			st = begin(player, Reign.byId[sub], 3, sub)
			st.lent = 0
		end
		st.element = ab.element
		if st.lent then
			st.lent = os.clock() + (ab.duration or 0) + 9
		end
		return st
	end
	-- (the ultimate a Monarch only has while the form is on: Hunter/Forms. Twelve of them: FormCrowns)
	P.R.form_reign = function(c: any, ab: any, form: string)
		local st = stateFor(c.player, form, ab)
		kinds[form].awake(c, ab, st)
		tell(st)
	end
	for id, file in FILES do
		local k = require(script:WaitForChild(file))(T)
		kinds[id] = k
		for name, set in { [Reign.PLAY(id)] = k.moves, [Reign.CROWN(id)] = k.crown } do
			P.R[name] = function(c: any, ab: any, form: string)
				local st = stateFor(c.player, id, ab)
				if name == Reign.CROWN(id) and ab.slot == "G" and ab.radius and H.inStreets(c.player) then
					widely(set[form])(c, cityWide(c, ab), st)
				else
					set[form](c, ab, st)
				end
				tell(st)
			end
		end
	end
	require(script:WaitForChild("FormCrowns"))(T, kinds, function(): any
		return R.forms
	end)

	-- ── hooked into the calls Plays already gets ──
	local onHurt, struck, step, clear = P.onHurt, P.struck, P.step, P.clear
	function P.onHurt(player: any, m: any, amount: number, basic: boolean)
		onHurt(player, m, amount, basic)
		local st = states[player]
		if not st then
			return
		end
		local k = kinds[st.id]
		local w = H.walking[player]
		if basic and w and w.blowEnd and w.blowId ~= st.blow then
			st.blow = w.blowId
			k.ender(st, m, amount, w.blowEnd)
			tell(st)
		end
		if k.blow then
			k.blow(st, m, amount, basic)
		end
	end
	function P.struck(player: any, m: any, amount: number): number
		amount = struck(player, m, amount)
		local st = states[player]
		if st and amount > 0 then
			local ok, x = pcall(kinds[st.id].struck, st, m, amount)
			if ok and type(x) == "number" then
				amount = math.max(0, x)
			elseif not ok then
				warn("[Reigns] " .. st.id .. " struck: " .. tostring(x))
			end
			tell(st)
		end
		return amount
	end
	local nextSync = 0
	function P.step(now: number)
		step(now)
		if now >= nextSync then
			nextSync = now + 1
			for player in H.walking do
				local ok, err = pcall(R.sync, player)
				if not ok then
					warn("[Reigns] sync: " .. tostring(err))
				end
			end
		end
		for player, st in states do
			if now < st.nextT then
				continue
			end
			st.nextT = now + STEP
			local w = H.walking[player]
			if not w or not player.Parent then
				drop(player)
				continue
			end
			local k = kinds[st.id]
			local ok, err = pcall(function()
				if st.lent and now > st.lent then
					drop(player)
					return
				end
				if w.dungeon ~= st.room then
					st.room = w.dungeon
					k.clear(st)
				end
				if w.lastDodge ~= st.dodge then
					st.dodge = w.lastDodge
					if k.dodge then
						H.as(player, k.dodge, st)
					end
				end
				local ch = player.Character
				local on = ch ~= nil and ch:GetAttribute("UpForm") ~= nil
				if on ~= st.form then
					st.form = on
					if k.form then
						H.as(player, k.form, st, on)
					end
				end
				H.as(player, k.step, st, now)
				tell(st)
			end)
			if not ok then
				warn("[Reigns] " .. st.id .. ": " .. tostring(err))
			end
		end
	end
	function P.clear(player: any)
		clear(player)
		drop(player)
	end
	-- (whoever a Gravecaller raised: theirs from the day they are one, the crown only adds to it)
	do
		local ok, U = pcall(function()
			return (require(script.Parent:WaitForChild("Risen")) :: any).install(PW, H, L, T, R)
		end)
		if ok then
			PW.risen, T.risen, H.risen = U, U, U
		else
			warn("[Reigns] the raised: " .. tostring(U))
		end
	end
	-- (Z, and all it changes: server/HunterLive/Forms)
	local ok, F = pcall(function()
		return (require(script.Parent:WaitForChild("Forms")) :: any).install(PW, H, L, T, R)
	end)
	if ok then
		R.forms = F
		T.F = F
	else
		warn("[Reigns] forms: " .. tostring(F))
	end
	return R
end

return Reigns
