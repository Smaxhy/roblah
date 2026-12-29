--[[
	ACT FOUR, OLD BELLOWS (BitLeveling, server; a part of IslandActs, for an island whose boss is its `own`:
	def.boss.own, and Games/BitLeveling/KettlehornStory `bellows`). He sits in the back of the crater and can't walk. The
	whole of him breathes, and the lava in the crater goes with it:

	  in     (his ribs open, the lava sinks)      he takes more. He strikes with his fists: marks on the floor
	  hold   (two seconds: everything stops)      GET UP ON A SLAB
	  out    (his ribs shut, the lava rises)      only the five slabs and the stones between them stand out of it. Hardly
	                                              anything gets through to him. He blows down one side of the hall
	  rest   (the lava sinks again)               he clears the floor with one arm
	Part two: rocks fall while the lava is up, and two marks at once. Part three: he gets up out of his pit (film), two
	of the slabs crack each time and burn whoever stands on them. Part four: quicker. The three valves (IslandHard's
	split) in parts two and four hold his breath while they are open.

		IslandBellows.install(ctx, A, help) -> W
		W.begin(now, fight) -> bool     he is there: his film, and from now on everything he does is started here
		W.step(now, fight) -> bool      with every step of the fight (true: IslandOps' own dance stays out of it)
		W.phase(now, fight), W.take(fight) -> share, W.dying(now, fight) -> bool
		W.freeze(seconds)               cold on the crater (IslandLast, casks): the lava is rock for so long
		W.hold(dt), W.view(player, v) -> bool, W.clear()
	Told on the island's own model for client/LavaGauge and on his for client/LavaAnim: Breath, BreathT0, BreathFor,
	and HotSlabs "2,5".
]]
local Bellows = {}
local V = Vector3.new

function Bellows.install(c: any, A: any, h: any): any
	local T = A.story and A.story.bellows
	local function nothing() end
	local function no(): boolean
		return false
	end
	if not T or c.def.boss.own ~= "bellows" then
		return { state = "none", begin = no, step = no, dying = no, view = no, phase = nothing, hold = nothing, clear = nothing, off = nothing, freeze = nothing, take = function()
			return 1
		end }
	end
	local L, run, ops, def, rng = c.L, c.run, c.ops, c.def, c.rng
	local Kit, ashore = c.Kit, c.ashore
	local Island = require(script.Parent:WaitForChild(def.module)) :: any
	local W: any = { state = "in", at = 0, breaths = 0, todo = {}, hot = {}, casts = 0, seen = {} }
	W.T = T
	local own: any = nil
	local last: number? = nil

	local function clockNow(): number
		local ok, t = pcall(function()
			return workspace:GetServerTimeNow()
		end)
		return if ok and type(t) == "number" then t else os.clock()
	end
	local function note(title: string, text: string, tone: string?, seconds: number?)
		Kit.notice(L, if ops.crew then ops.crew() else ashore(), { key = "island:fight", level = "fight", title = title, text = text, tone = tone or "info", ends = clockNow() + (seconds or 4) })
	end
	local function told(name: string, value: any)
		for _, x in { W.m and W.m.model or false, run.root } do
			if x then
				pcall(function()
					x:SetAttribute(name, value)
				end)
			end
		end
	end
	local function fighters(): { any }
		local out = {}
		for _, p in c.near(W.hall, 125) do
			local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
			if hum and hum.Health > 0 and Kit.rootOf(p) then
				table.insert(out, p)
			end
		end
		return out
	end
	local function floorY(): number
		return run.origin.Y + run.land.floor(W.hall.X - run.origin.X, W.hall.Z - run.origin.Z)
	end

	-- ── his breath ──
	local function long(what: string): number
		local q = T.breath[what]
		return q * (T.pace[W.part or 1] or 1)
	end
	local function hotSlabs()
		W.hot = {}
		if (W.part or 1) >= 3 then
			local n = #Island.slabs
			local k = rng:NextInteger(1, n)
			W.hot = { k, (k + rng:NextInteger(1, n - 2)) % n + 1 }
			if W.hot[2] == k then
				W.hot[2] = k % n + 1
			end
		end
		pcall(function()
			run.root:SetAttribute("HotSlabs", if #W.hot > 0 then table.concat(W.hot, ",") else nil)
		end)
	end
	local function go(what: string, now: number)
		W.now, W.at, W.til = what, now, now + long(what)
		W.todo = {}
		told("Breath", what)
		told("BreathT0", clockNow())
		told("BreathFor", long(what))
		local m = W.m
		local move = A.lava.move
		if what == "in" then
			W.breaths += 1
			move("kettle", -1, 2.4)
			m.exposedUntil, m.exposeMult = W.til, T.open
			hotSlabs()
			if W.breaths == 1 then
				note("HE BREATHES IN", "His ribs are open. Hit him now.", "good", 6)
			end
		elseif what == "hold" then
			move("kettle", 0, 1.4)
			note("GET UP ON A SLAB", if #W.hot > 0 then "Not the two that glow. The lava comes up." else "He breathes out. The lava comes up.", "danger", long("hold") + 2)
		elseif what == "out" then
			move("kettle", 1, T.rise)
		else
			move("kettle", 0, 1.8)
			hotSlabs()
			W.hot = {}
			pcall(function()
				run.root:SetAttribute("HotSlabs", nil)
			end)
		end
		-- (what he does in this one)
		local plays = T.plays[math.clamp(W.part or 1, 1, #T.plays)][what]
		for _, q in plays or {} do
			table.insert(W.todo, { at = now + q[1] * (T.pace[W.part or 1] or 1), id = q[2], n = q[3] or 1 })
		end
		if what == "out" and (W.part or 1) >= 2 then
			for k = 1, math.min(3, 1 + math.floor(#fighters() / 3)) do
				table.insert(W.todo, { at = now + T.rise + 0.4 + k * 1.7, bomb = true })
			end
		end
	end
	local function strike(q: any)
		local who = fighters()
		if #who == 0 then
			return
		end
		local first = rng:NextInteger(1, #who)
		if q.bomb then
			local root = Kit.rootOf(who[first])
			A.lava.bomb(root.Position, 2, T.bomb, 7, root.Position.Y - 3 - run.origin.Y)
			return
		end
		local up = W.now == "out" and floorY() + T.high + 0.3 or floorY() + 0.2
		local at = W.m.model.PrimaryPart.CFrame.Position
		for k = 1, q.n do
			local tgt = A.kin.aim(who[(first + k - 2) % #who + 1])
			if tgt then
				tgt.up = true -- (whoever stands on a slab has the mark under their feet, not under the slab)
				local spread = nil
				if k > #who then
					-- (more marks than Hunters: the next one lies where you would run to)
					local away = V(tgt.pos.X - at.X, 0, tgt.pos.Z - at.Z)
					away = if away.Magnitude > 1 then away.Unit else V(0, 0, 1)
					local side = if rng:NextNumber() < 0.5 then 1 else -1
					spread = V(tgt.pos.X, tgt.pos.Y - 3, tgt.pos.Z) + V(-away.Z, 0, away.X) * side * 26
				end
				if A.kin.cast(W.m, q.id, tgt, { stay = true, own = own, from = V(at.X, up, at.Z), at = spread }) then
					W.casts += 1
				end
			end
		end
	end

	-- ── what he is ──
	function W.begin(now: number, fight: any): boolean
		local m = fight.m
		W.m, W.fight, W.hall, W.part = m, fight, fight.hall, 1
		A.kin.seat(m, run.at(T.seat[1], T.seat[2], 0), run.at(T.look[1], T.look[2], 0))
		own = A.kin.share(m, T.share)
		fight.castAt = math.huge
		fight.edge = T.edge
		fight.noMarks = true
		run.root:SetAttribute("Bellows", true)
		A.lava.move("kettle", 0, 1)
		local filmed = A.film("wakes", { body = m.model })
		local wait = if filmed then T.wakes else 3
		m.busyUntil = now + wait
		fight.openAt = now + wait + 1
		W.state, W.at = "fight", fight.openAt
		for _, p in ashore() do
			local w = L.walking[p]
			if w then
				w.invulnUntil = math.max(w.invulnUntil or 0, now + wait)
			end
		end
		return true
	end
	function W.phase(now: number, fight: any)
		if W.state ~= "fight" then
			return
		end
		W.part = fight.phase
		if fight.phase == 3 then
			-- he gets up out of his pit
			W.todo = {}
			if A.film("rises", { body = W.m.model }) then
				fight.openAt = math.max(fight.openAt or 0, now + T.rises + 0.5)
			end
			go("rest", now)
		end
	end
	function W.take(_fight: any): number
		if W.state ~= "fight" then
			return if A.filming() then 0 else 1
		end
		return if A.filming() then 0 elseif W.now == "out" then T.shut else 1
	end
	function W.freeze(seconds: number)
		if W.state == "fight" then
			W.frozenUntil = os.clock() + seconds
			if W.now == "out" or W.now == "hold" then
				go("rest", os.clock())
			end
			A.lava.move("kettle", -1, 1)
			run.root:SetAttribute("KettleCold", clockNow() + seconds)
		end
	end
	local burnt: { [any]: number } = {}
	local function slabs(now: number)
		if W.now ~= "out" or #W.hot == 0 or now - W.at < T.rise * 0.6 then
			return
		end
		for _, p in fighters() do
			local r = Kit.rootOf(p)
			for _, k in W.hot do
				local s = run.origin + Island.slabs[k]
				if Kit.flat(r.Position, s) < 11.5 and r.Position.Y > s.Y - 1 and r.Position.Y < s.Y + 7 and now - (burnt[p] or -9) > 0.9 then
					burnt[p] = now
					A.lava.hurt(p, T.hot, { fx = "isle", burn = { up = 60 } })
				end
			end
		end
	end
	function W.step(now: number, fight: any): boolean
		if W.state ~= "fight" then
			return W.state == "asleep"
		end
		local dt = math.clamp(now - (last or now), 0, 1)
		last = now
		local m = W.m
		if now < (fight.openAt or 0) or A.filming(now) then
			W.til = W.til and W.til + dt
			for _, q in W.todo do
				q.at += dt
			end
			return true
		end
		if not W.now then
			go("in", now)
		end
		-- (three valves are open, or something holds him: his breath waits, and so does the lava)
		local split = fight.split ~= nil
		if split ~= (W.split or false) then
			W.split = split
			pcall(function()
				m.model:SetAttribute("Split", split or nil)
			end)
			if split and W.now ~= "rest" then
				go("rest", now)
			end
		end
		local held = split or (W.frozenUntil or 0) > now and W.now == "rest"
		if held then
			W.til += dt
			if split and now >= (W.poundAt or 0) then
				W.poundAt = now + T.pound
				table.insert(W.todo, { at = now, id = "kv_fist", n = 1 })
			end
		end
		if fight.castAt ~= math.huge then
			-- (somebody who was saved has hold of him, IslandLast: he does nothing until then)
			if now < fight.castAt then
				W.til += dt
				for _, q in W.todo do
					q.at += dt
				end
				return true
			end
			fight.castAt = math.huge
		end
		fight.noMarks = W.now == "hold" or W.now == "out" or W.now == "in" and now - W.at > long("in") - 6
		if W.now == "hold" or W.now == "out" then
			m.busyUntil = math.max(m.busyUntil or 0, now + 0.3) -- (nobody's help comes while everybody is on a slab)
		end
		for i = #W.todo, 1, -1 do
			local q = W.todo[i]
			if now >= q.at then
				table.remove(W.todo, i)
				strike(q)
			end
		end
		slabs(now)
		if now >= W.til then
			local after = { ["in"] = "hold", hold = "out", out = "rest", rest = "in" }
			go(after[W.now], now)
		end
		return true
	end

	-- ── how he goes out ── the fire runs back into the mountain, and he is a hill
	function W.dying(now: number, fight: any): boolean
		if W.state == "fight" then
			W.state, W.til = "asleep", now
			W.todo, W.hot = {}, {}
			run.root:SetAttribute("HotSlabs", nil)
			run.root:SetAttribute("Bellows", nil)
			told("Breath", "rest")
			pcall(function()
				W.m.model:SetAttribute("Cold", true)
			end)
			A.lava.move("kettle", -1, 3)
			A.lava.sleep()
			if not ops.wild then
				A.kin.clear()
			end
			for id, g in ops.groups do
				for _, m in if ops.wild and id ~= "queen" then {} else g.list or {} do
					if m ~= fight.m and not Kit.gone(m.model) and m.hum.Health > 0 then
						m.hum.Health = 0 -- (they were its sparks)
					end
				end
			end
			if A.film("sleeps", { body = W.m.model }) then
				W.til = now + T.sleeps
			end
		end
		return now < W.til
	end

	function W.hold(dt: number)
		if W.frozenUntil then
			W.frozenUntil += dt
		end
	end
	function W.view(_player: any, v: any): boolean
		if W.state ~= "fight" or not W.now or not W.fight or W.fight.split then
			return false
		end
		if W.now == "in" then
			v.objective = T.hud["in"]
		elseif W.now == "hold" then
			v.objective = if #W.hot > 0 then T.hud.hot else T.hud.hold
		elseif W.now == "out" then
			v.objective = T.hud.out
		else
			v.objective = if (W.frozenUntil or 0) > os.clock() then T.hud.cold else T.hud.rest
		end
		return true
	end
	-- everything as before he woke (a quiet day: whoever dared is down, or he is asleep again and can be woken once more)
	function W.off()
		W.state, W.todo, W.hot, W.now, W.til, W.split, W.frozenUntil, W.breaths, W.part = "in", {}, {}, nil, nil, nil, nil, 0, 1
		W.m, W.fight, last = nil, nil, nil
		for _, name in { "HotSlabs", "Bellows", "Breath", "BreathT0", "BreathFor", "KettleCold" } do
			pcall(function()
				run.root:SetAttribute(name, nil)
			end)
		end
		A.lava.move("kettle", nil)
	end
	function W.clear()
		W.state, W.todo = "over", {}
	end
	return W
end

return Bellows
