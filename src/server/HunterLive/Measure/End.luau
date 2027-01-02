--[[
	THE MEASURE (server/HunterLive/Measure; act 5, the last boss of the arc). It stands in the middle of its room and
	never walks. Four stages; each has one thing of its own, and none can be skipped before it has been seen.

	1 IT READS. It calls a number, and shows what of:
		blows   land that many on it, and not one more, before the call is over
		ring    that many of you in the ring, no more and no fewer (alone it calls ONE)
		far     everybody at least that many steps away from it
	  Right: it stands open. Wrong: whoever was wrong is struck where they stand, marked first.
	2 IT TAKES. One of your moves goes grey. BACK blows with anything else and it is yours again; a Monarch's own
	  move brings it back at once.
	3 IT WEIGHS. The floor tips toward one wall, shown first. On the lower half you slide; up on the high half you
	  don't. What has slid to the wall is struck there, marked first.
	4 IT CAN'T. It has no number for this. Everything you do is a shout from below; when the shout is full the next
	  blow, anybody's, ends it.
	WHO CAME WITH YOU (MeasureEnd.HELP, chosen by whoever leads that morning; the same help whoever you are):
		te_all     in the last stage the shout fills twice as fast
		te_few     a move it took comes back after 4 blows, not 6
		te_alone   the numbers it calls are smaller: fewer blows, fewer steps
	In between, its own blows: tally, rule, square, cross, and in stage 4 nought.
	WHAT THE CLIENT READS (client/EndLook), all on its model, tagged "MeasureEnd": EndGate (whose Gate), EndStage,
	EndShout 0-100 and EndReady (the shout, stage 4), and a tipping: EndTip which way, EndTipAt the room's middle,
	EndTipFrom and EndTipUntil on the server's clock, EndTipSpeed, EndTipHalf. The sliding itself is each player's own
	client's (Games/BitLeveling/EndSlide says how far in a frame); here is only looked where everybody is.

	Nothing here looks at how strong a Hunter is. Its Health, its blows and `lead` are fixed (Games/BitLeveling).
	When it is down:  End.over(inst)   once. Whoever writes the endings sets End.after = function(inst) ... end.
]]
local End: any = {}
local V3 = Vector3.new

End.TUNE = {
	most = { blow = 0.34, read = 0.36, low = 0.32, nought = 0.38 },
	share = { tally = 1.7, rule = 2.0, square = 1.9, cross = 2.0, read = 2.3, low = 2.0, nought = 2.2 },
	gap = { 2.2, 1.9, 1.7, 1.5 },
	-- (how long there is to answer; `mark`: the warning before a wrong answer is struck)
	read = { first = 5, every = 15, blows = 7, ring = 6, far = 5, mark = 1.1, open = 3.6, ringR = 9 },
	take = { first = 2.5, every = 13, back = 6 },
	tip = { first = 3, every = 14, mark = 1.8, lasts = 5, speed = 9, edge = 16, wall = 6, strike = 1.2 },
	shout = { need = 100, second = 1.1, blow = 2.2, once = 0.25, most = 90 },
	help = { all = 2, few = 4, blows = 1, far = 8 },
	see = { 2, 2, 2 }, hold = 60,
	least = 37, -- (and no stage but the last is over sooner than this, whatever anybody brings: two minutes for all of it)
	keep = { 0, 0, 0 },
}
End.STAGES = { 0.72, 0.44, 0.16 } -- (the same as its phases in Bosses_Measure)

-- it is down. Called once for every fight that is won
function End.over(inst: any)
	if inst.measureOver then
		return
	end
	inst.measureOver = true
	if End.after then
		local ok, err = pcall(End.after, inst)
		if not ok then
			warn("[Measure] the ending: " .. tostring(err))
		end
	end
end

function End.install(X: any, Kit: any): any
	local W: any = { over = End.over }
	local T = End.TUNE
	local K = Kit.new(X, "EndDoes", T)
	local flat, toward = K.flat, K.toward
	local CHALK, GOLD, RED = Color3.fromRGB(255, 250, 238), Color3.fromRGB(255, 206, 110), Color3.fromRGB(236, 96, 84)
	local UPRIGHT = CFrame.Angles(0, 0, math.rad(90))

	local function set(g: any, key: string, value: any)
		pcall(function()
			g.m.model:SetAttribute(key, value)
		end)
	end
	-- the floor is level again
	local wipe: (list: { any }?) -> ()
	local function level(g: any)
		if g.slide then
			wipe(g.slide.marks)
			g.slide = nil
		end
		set(g, "EndTip", nil)
	end
	-- a mark that lies on the floor for a while
	local function ring(inst: any, g: any, at: Vector3, r: number, color: Color3): { any }
		local out = {}
		local n = math.clamp(math.floor(r * 1.3), 16, 44)
		for i = 1, n do
			local a = i / n * 2 * math.pi
			local long = if i % 4 == 0 then 3 else 1.6
			table.insert(out, K.part(inst, g, "EndTick", V3(long, 0.14, 0.4), CFrame.new(at.X + math.cos(a) * r, at.Y + 0.16, at.Z + math.sin(a) * r) * CFrame.Angles(0, -a, 0), color))
		end
		return out
	end
	wipe = function(list: { any }?)
		for _, p in list or {} do
			pcall(function()
				p:Destroy()
			end)
		end
	end
	local function middle(room: any): Vector3
		local c = room.layout.center
		return V3(c.X, room.layout.floorY, c.Z)
	end
	local function whose(life: any): Player?
		for player in X.L.walking do
			local session = X.H.sessions[player]
			if session and life and X.L.lifeOf(session) == life then
				return player
			end
		end
		return nil
	end

	-- ── a move of yours, taken and given back ──
	local ORDER = { "E", "R", "Q", "T" }
	local function tell(player: Player, slot: string, on: boolean)
		pcall(function()
			X.L.event:FireClient(player, { cooldown = { slot = slot, left = if on then 600 else 0 } })
			X.L.event:FireClient(player, { fx = "again", slot = slot, left = if on then 600 else 0, word = "TAKEN" })
		end)
	end
	local function note(player: Player, line: string, tone: string)
		pcall(function()
			X.L.event:FireClient(player, { fx = "story", who = "", tone = tone, line = line })
		end)
	end
	local function give(g: any, player: Player, quiet: boolean?)
		local t = g.taken[player]
		if not t then
			return
		end
		g.taken[player] = nil
		local w = X.L.walking[player]
		if w and w.measureHeld and w.measureHeld.by == g then
			w.measureHeld = nil
		end
		tell(player, t.slot, false)
		if not quiet then
			g.given += 1
			note(player, string.format("%s is yours again!", t.name), "good")
		end
	end
	local function take(inst: any, g: any, player: Player): boolean
		local w = X.L.walking[player]
		local session = X.H.sessions[player]
		if not (w and session) or w.measureHeld or g.taken[player] then
			return false
		end
		local life = X.L.lifeOf(session)
		local bar = life and X.L.barOf and X.L.barOf(session, life, X.L.classOf and X.L.classOf(life)) or {}
		g.takeN[player] = (g.takeN[player] or 0) + 1
		for i = 0, #ORDER - 1 do
			local slot = ORDER[(g.takeN[player] - 1 + i) % #ORDER + 1]
			if bar[slot] then
				local ab = W.ability(bar[slot])
				local name = ab and ab.name or "One of your moves"
				w.measureHeld = { slot = slot, id = bar[slot], name = name, inst = inst, by = g, say = string.format("The Measure has %s. Land %d other blows and it's yours again.", name, g.back) }
				g.taken[player] = { slot = slot, name = name, left = g.back }
				tell(player, slot, true)
				note(player, string.format("It takes %s. Land %d blows with anything else to get it back!", name, g.back), "danger")
				return true
			end
		end
		return false
	end
	W.take, W.give = take, give
	local Abilities: any = nil
	function W.ability(id: string): any
		if Abilities == nil then
			local ok, made = pcall(function()
				return require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("Abilities"))
			end)
			Abilities = if ok then made else false
		end
		return if Abilities then Abilities.byId[id] else nil
	end

	-- ── it stands there ──
	function W.boss(inst: any, room: any, boss: any)
		local g = K.stand(room, boss, "end")
		boss.finish = g
		set(g, "EndGate", inst.id)
		pcall(function()
			g.m.model:AddTag("MeasureEnd") -- (client/EndLook)
		end)
		g.taken, g.takeN, g.given = {}, {}, 0
		g.seen, g.since, g.shout = {}, {}, 0
		g.right, g.wrong, g.takes, g.tips, g.calls = 0, 0, 0, 0, 0
		g.lastBlow = {}
		g.back = if inst.measureHelp == "te_few" then T.help.few else T.take.back
		g.loud = if inst.measureHelp == "te_all" then T.help.all else 1
		g.small = inst.measureHelp == "te_alone"
		local under = g.m.guard or X.H.guardHit
		g.m.guard = function(x: any, amount: number, crit: boolean?, life: any): (number, boolean?)
			local now = os.clock()
			local got, soaked = under(x, amount, crit, life)
			if got <= 0 then
				return got, soaked
			end
			local stage = math.clamp(boss.phase or 1, 1, 4)
			local player = whose(life)
			-- (one blow is one, however many small ones it is made of)
			if player and now - (g.lastBlow[player] or 0) >= T.shout.once then
				g.lastBlow[player] = now
				if g.call and g.call.what == "blows" and now < g.call.untilT then
					g.call.got += 1
					set(g, "EndGot", g.call.got)
				end
				local t = g.taken[player]
				if t then
					t.left -= 1
					if t.left <= 0 then
						give(g, player)
					end
				end
				if stage == 4 then
					g.shout += T.shout.blow * g.loud
				end
			end
			local hp = X.hpOf(g.m)
			if stage == 4 and g.ready and player then
				-- one blow, and it is yours
				g.last = player
				return math.max(got, hp), soaked
			end
			-- (no stage ends before what it does has been seen; and nobody jumps over one)
			local gone = now - (g.since[stage] or now)
			local seen = (g.told["seen" .. stage] and gone > T.least) or gone > T.hold
			local least = if stage == 4 then 0.02 elseif not seen then End.STAGES[stage] + 0.004 else (End.STAGES[stage + 1] or 0.02) + 0.004
			return math.max(0, math.min(got, hp - boss.maxHp * least)), soaked
		end
	end

	-- ── its blows ──
	local DO: any = {}
	W.blows = DO
	function DO.tally(inst: any, room: any, g: any, _here: { any }, stage: number): number
		K.show(g.m, "tally", 1.1, "cast")
		local n = if stage >= 3 then 5 else 4
		for k = 0, n - 1 do
			K.later(inst, g, k * 0.55, function()
				for i, p in X.playersAt(inst) do
					if i <= 5 then
						local to = if k % 2 == 1 then K.lead(g, p, 12) else p.at
						K.tele(inst, "circle", V3(to.X, room.layout.floorY, to.Z), K.blow("tally", { radius = 8 }), 1.1, g.m)
					end
				end
			end)
		end
		return n * 0.55 + 0.9
	end
	-- the floor is a ruler: every other stretch of it, and then the ones between
	local function strips(inst: any, room: any, g: any, key: string, along: boolean, odd: number, mark: number)
		local c, s = middle(room), room.layout.size
		local wide, long = if along then s.X else s.Y, if along then s.Y else s.X
		local n = math.max(4, math.floor(wide / 18))
		local w = wide / n
		for i = 0, n - 1 do
			if i % 2 == odd then
				local off = -wide / 2 + (i + 0.5) * w
				local at = if along then V3(c.X + off, c.Y, c.Z - long / 2) else V3(c.X - long / 2, c.Y, c.Z + off)
				K.tele(inst, "line", at, K.blow(key, { dir = if along then V3(0, 0, 1) else V3(1, 0, 0), length = long, width = w - 1.5 }), mark, g.m)
			end
		end
	end
	function DO.rule(inst: any, room: any, g: any, _here: { any }, stage: number): number
		K.show(g.m, "rule", 1.35)
		local along = g.bag % 2 == 0
		strips(inst, room, g, "rule", along, 0, 1.35)
		K.later(inst, g, 1.5, function()
			strips(inst, room, g, "rule", along, 1, 1.35)
		end)
		if stage >= 3 then
			K.later(inst, g, 3.0, function()
				strips(inst, room, g, "rule", not along, 0, 1.35)
			end)
		end
		return if stage >= 3 then 4.6 else 3.1
	end
	function DO.square(inst: any, _room: any, g: any, _here: { any }, stage: number): number
		-- (out from it, or in to it: first one, then the other)
		K.show(g.m, "square", 1.25)
		local first = g.bag % 2 == 0
		local function go(inner: boolean)
			if inner then
				K.tele(inst, "circle", g.at, K.blow("square", { radius = 24 }), 1.25, g.m)
			else
				K.tele(inst, "ring", g.at, K.blow("square", { radius = 58, inner = 24 }), 1.25, g.m)
			end
		end
		go(first)
		K.later(inst, g, 1.45, function()
			go(not first)
		end)
		if stage >= 3 then
			K.later(inst, g, 2.9, function()
				go(first)
			end)
		end
		return if stage >= 3 then 4.4 else 3.0
	end
	function DO.cross(inst: any, _room: any, g: any, here: { any }, stage: number): number
		-- (it crosses somebody out: two lines through where they stand, then turned an eighth)
		K.show(g.m, "cross", 1.2)
		local n = if stage >= 2 then 3 else 2
		for k = 0, n - 1 do
			K.later(inst, g, k * 1.25, function()
				local all = X.playersAt(inst)
				local p = all[(g.bag + k) % math.max(1, #all) + 1] or here[1]
				for j = 0, 1 do
					local a = math.rad(45 * (k % 2) + 90 * j)
					local dir = V3(math.cos(a), 0, math.sin(a))
					K.tele(inst, "line", V3(p.at.X, g.at.Y, p.at.Z) - dir * 45, K.blow("cross", { dir = dir, length = 90, width = 11 }), 1.2, g.m)
				end
			end)
		end
		return n * 1.25 + 0.7
	end
	function DO.nought(inst: any, room: any, g: any): number
		-- (it tries to count everything at once: along, across, and a nought round itself)
		K.show(g.m, "nought", 1.4)
		g.noughts = (g.noughts or 0) + 1
		local odd = g.noughts % 2
		strips(inst, room, g, "nought", true, odd, 1.4)
		K.later(inst, g, 1.5, function()
			strips(inst, room, g, "nought", false, odd, 1.4)
		end)
		K.later(inst, g, 3.0, function()
			K.tele(inst, "ring", g.at, K.blow("nought", { radius = 40, inner = 16 }), 1.3, g.m)
		end)
		return 4.8
	end

	-- ── 1. it reads ──
	local WORDS = { "ONE", "TWO", "THREE", "FOUR", "FIVE", "SIX" }
	local function call(inst: any, room: any, g: any, here: { any }, now: number): number
		local R = T.read
		local what = ({ "blows", "far", "ring" })[g.calls % 3 + 1]
		g.calls += 1
		local secs = R[what]
		local C: any = { what = what, untilT = now + secs, got = 0, marks = {} }
		g.call = C
		if what == "blows" then
			C.n = 3 + (g.calls * 2) % 4 - (if g.small then T.help.blows else 0) -- (three to six; two to five for whoever came alone)
			X.say(inst, string.format("\"%s.\" Land exactly %d blows on it, then stop!", WORDS[C.n], C.n), "danger")
		elseif what == "far" then
			C.n = (if g.calls % 2 == 0 then 34 else 42) - (if g.small then T.help.far else 0)
			C.n = math.min(C.n, math.floor(math.min(room.layout.size.X, room.layout.size.Y) / 2 - 10))
			C.marks = ring(inst, g, g.at, C.n, GOLD)
			X.say(inst, string.format("\"%d.\" Be that many steps away from it: get outside the gold line!", C.n), "danger")
		else
			local most = math.max(1, #here)
			C.n = math.min(6, if most == 1 then 1 else 1 + (g.calls // 3) % most)
			local side = if g.calls % 2 == 0 then 1 else -1
			C.at = V3(g.at.X + side * room.layout.size.X * 0.26, g.at.Y, g.at.Z + room.layout.size.Y * 0.16)
			C.marks = ring(inst, g, C.at, R.ringR, GOLD)
			X.say(inst, string.format("\"%s.\" That many of you in the gold ring, no more and no fewer!", WORDS[C.n]), "danger")
		end
		K.show(g.m, "read", secs, "cast")
		set(g, "EndCall", what)
		set(g, "EndN", C.n)
		set(g, "EndGot", 0)
		return secs
	end
	local function answer(inst: any, room: any, boss: any, g: any, here: { any }): number
		local C, R = g.call, T.read
		g.call = nil
		wipe(C.marks)
		set(g, "EndCall", nil)
		local wrong: { any } = {}
		if C.what == "blows" then
			wrong = if C.got == C.n then {} else here
		elseif C.what == "far" then
			for _, p in here do
				if flat(p.at, g.at) < C.n - 1 then
					table.insert(wrong, p)
				end
			end
		else
			local n = 0
			for _, p in here do
				n += if flat(p.at, C.at) <= R.ringR + 1 then 1 else 0
			end
			-- (fewer standing than when it called: then all of them is enough)
			wrong = if n == math.min(C.n, #here) then {} else here
		end
		if #wrong == 0 then
			g.right += 1
			X.say(inst, "Right! It has nothing to hold against you. Now!", "good")
			K.open(inst, boss, g, R.open)
			return R.open
		end
		g.wrong += 1
		X.say(inst, if C.what == "blows" then string.format("Wrong: it counted %d. Move!", C.got) else "Wrong. It strikes where you stand. Move!", "danger")
		for _, p in wrong do
			K.tele(inst, "circle", V3(p.at.X, room.layout.floorY, p.at.Z), K.blow("read", { radius = 11, most = T.most.read }), R.mark, g.m)
		end
		return R.mark + 0.6
	end

	-- ── 3. it weighs ──
	local WAYS = { V3(1, 0, 0), V3(0, 0, -1), V3(-1, 0, 0), V3(0, 0, 1) }
	local function tip(inst: any, room: any, g: any, now: number): number
		local P = T.tip
		g.tips += 1
		local dir = WAYS[(g.tips - 1) % 4 + 1]
		local c, s = middle(room), room.layout.size
		local half = if dir.X ~= 0 then s.X / 2 else s.Y / 2
		local long = if dir.X ~= 0 then s.Y else s.X
		local across = V3(dir.Z, 0, dir.X)
		K.show(g.m, "tip", P.mark, "slam")
		X.say(inst, "The floor is tipping! Get up to the high side, away from the red line!", "danger")
		local marks = {}
		-- (the low wall, and the line across the middle: below it you slide)
		for i = 0, 11 do
			local along = (i + 0.5) / 12 * long - long / 2
			table.insert(marks, K.part(inst, g, "EndLow", V3(3, 0.14, 0.6), CFrame.lookAt(c + dir * (half - P.edge) + across * along + V3(0, 0.16, 0), c + dir * (half - P.edge) + across * along + V3(0, 0.16, 0) + dir), RED))
			table.insert(marks, K.part(inst, g, "EndMid", V3(1.6, 0.14, 0.4), CFrame.lookAt(c + across * along + V3(0, 0.16, 0), c + across * along + V3(0, 0.16, 0) + dir), CHALK))
		end
		g.slide = { dir = dir, from = now + P.mark, untilT = now + P.mark + P.lasts, marks = marks, half = half }
		-- (everybody's own client does the sliding, from now on the clock all of them share; which way comes last: with it,
		-- all the rest is there)
		local clock = workspace:GetServerTimeNow()
		for key, value in { EndTipAt = c, EndTipFrom = clock + P.mark, EndTipUntil = clock + P.mark + P.lasts, EndTipSpeed = P.speed, EndTipHalf = half - P.wall } do
			set(g, key, value)
		end
		set(g, "EndTip", dir)
		for _, after in { P.mark + 1.0, P.mark + P.lasts - P.strike - 0.2 } do
			K.later(inst, g, after, function()
				K.tele(inst, "line", c + dir * (half - P.edge / 2) - across * (long / 2), K.blow("low", { dir = across, length = long, width = P.edge, most = T.most.low }), P.strike, g.m)
			end)
		end
		return P.mark + P.lasts + 0.4
	end
	-- (the client moves its own Hunter; whoever is past a wall all the same, or under the floor, is put back on the high side)
	local function slide(room: any, g: any, here: { any }, now: number)
		local S = g.slide
		if not S then
			return
		end
		if now >= S.untilT then
			level(g)
			return
		end
		local c, size = middle(room), room.layout.size
		for i, p in here do
			local d = p.at - c
			if math.abs(d.X) > size.X / 2 + 1 or math.abs(d.Z) > size.Y / 2 + 1 or d.Y < -4 then
				g.fetched = (g.fetched or 0) + 1
				pcall(function()
					local ch = p.player.Character
					ch:PivotTo(CFrame.new(c - S.dir * 16 + V3(S.dir.Z, 0, S.dir.X) * (i * 4) + V3(0, 4, 0)) * ch:GetPivot().Rotation)
				end)
			end
		end
	end

	function W.step(inst: any, room: any, boss: any, now: number)
		local g = boss.finish
		if not g then
			return
		end
		g.m.busyUntil = math.huge
		local dt = math.clamp(now - (g.stepAt or now), 0, 0.25)
		g.stepAt = now
		if room.holdUntil or (g.m.inertUntil or 0) > now then
			g.nextAt = math.max(g.nextAt or 0, now + 1)
			if g.slide then
				level(g) -- (nobody slides while a scene is shown)
			end
			if g.call then
				-- (a scene in the middle of a call: it is asked again, not held against you)
				wipe(g.call.marks)
				g.call = nil
				set(g, "EndCall", nil)
			end
			return
		end
		local here = X.playersAt(inst)
		if #here == 0 then
			return
		end
		local stage = math.clamp(boss.phase or 1, 1, 4)
		g.since[stage] = g.since[stage] or now
		if g.stage ~= stage then
			g.stage, g.ownAt = stage, now + ({ T.read.first, T.take.first, T.tip.first, 2 })[stage]
			set(g, "EndStage", stage)
			if stage ~= 2 then
				for player in table.clone(g.taken) do
					give(g, player, true)
				end
			end
		end
		K.once(inst, g, "start", "It calls numbers. Do what the number says and it stands open.", nil)
		slide(room, g, here, now)
		local near = here[1]
		for _, p in here do
			near = if flat(p.at, g.at) < flat(near.at, g.at) then p else near
		end
		K.turn(g, near.at, 0.12)
		-- (whoever left takes their move with them)
		for player in table.clone(g.taken) do
			if not inst.players[player] or inst.players[player] ~= "in" then
				give(g, player, true)
			end
		end
		if stage == 4 then
			K.once(inst, g, "cant", "It has no number for you! Everybody below is shouting. Hit it, keep hitting it!", "good")
			g.shout = math.min(T.shout.need, g.shout + T.shout.second * g.loud * dt)
			set(g, "EndShout", math.floor(g.shout))
			if not g.ready and (g.shout >= T.shout.need or now - g.since[4] > T.shout.most) then
				g.ready = true
				set(g, "EndReady", true)
				X.say(inst, "NOW. One blow. Yours.", "good")
				K.open(inst, boss, g, 20)
			end
		end
		if g.call then
			if now >= g.call.untilT then
				g.nextAt = now + answer(inst, room, boss, g, here) + 0.4
				if g.right + g.wrong >= T.see[1] then
					g.told.seen1 = true
				end
			end
			return
		end
		if now < (g.nextAt or 0) or now < (g.openUntil or 0) then
			return
		end
		g.bag += 1
		local took: number
		if stage == 1 and now >= g.ownAt then
			g.ownAt = now + T.read.every
			took = call(inst, room, g, here, now)
			K.seen(g, here)
			g.nextAt = now + took
			return
		elseif stage == 2 and now >= g.ownAt then
			g.ownAt = now + T.take.every
			K.show(g.m, "take", 1.2, "cast")
			for _, p in here do
				take(inst, g, p.player)
			end
			g.takes += 1
			if g.takes >= T.see[2] then
				g.told.seen2 = true
			end
			took = 1.4
		elseif stage == 3 and now >= g.ownAt then
			g.ownAt = now + T.tip.every
			took = tip(inst, room, g, now)
			if g.tips >= T.see[3] then
				K.later(inst, g, took, function()
					g.told.seen3 = true
				end)
			end
			-- (it doesn't only wait while you slide)
			K.later(inst, g, T.tip.mark + 2.4, function()
				DO.tally(inst, room, g, here, 1)
			end)
		elseif stage == 4 and g.bag % 3 == 0 then
			took = DO.nought(inst, room, g)
		else
			g.turnN = (g.turnN or 0) + 1
			local list = if stage == 1 then { "tally", "square", "cross" } elseif stage == 2 then { "rule", "tally", "square", "cross" } else { "cross", "rule", "tally", "square" }
			took = DO[list[(g.turnN - 1) % #list + 1]](inst, room, g, here, stage)
		end
		K.seen(g, here)
		g.nextAt = now + took + math.max(0.3, T.gap[stage] - 1.2)
	end

	function W.line(_inst: any, boss: any): string
		local g = boss.finish
		local stage = g and g.stage or 1
		if g and g.call then
			local C = g.call
			return if C.what == "blows" then string.format("The Measure: %d blows, no more (%d)", C.n, C.got) elseif C.what == "far" then "The Measure: outside the gold line" else string.format("The Measure: %d in the gold ring", C.n)
		end
		return ({ "The Measure: it reads", "The Measure: it takes", "The Measure: it weighs", if g and g.ready then "One blow. Yours." else "It can't count you" })[stage]
	end
	-- a Monarch's own move: what was taken is back at once
	function W.cast(_inst: any, boss: any, player: Player, ab: any)
		local g = boss.finish
		if g and ab and type(ab.play) == "string" and string.sub(ab.play, 1, 6) == "reign_" then
			give(g, player)
		end
	end
	function W.free(inst: any, boss: any)
		local g = boss.finish
		if g then
			for player in table.clone(g.taken) do
				give(g, player, true)
			end
			g.call = nil
			level(g)
			if X.hpOf(g.m) > 0 then
				for _, key in { "EndStage", "EndShout", "EndReady", "EndCall" } do
					set(g, key, nil)
				end
			end
			K.sweep(g)
			if X.hpOf(g.m) <= 0 then
				End.over(inst)
			end
		end
	end
	return W
end

return End
