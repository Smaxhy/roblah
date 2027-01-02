--[[
	ACT FOUR, OLD BELLOWS (BitLeveling, server; a part of IslandActs, for an island whose boss is its `own`:
	def.boss.own, and Games/BitLeveling/KettlehornStory `bellows`). He sits in the lava at the back of the crater. The
	whole of him breathes, and the lake round the pillars you stand on goes with it:

	  in     (his ribs open, the lake sinks)      he takes more. He strikes with his fists: marks on the floor. The sea's
	                                              air comes in with it, and gives everybody a little Health back (T.fresh)
	  hold   (two and a half seconds)             GET UP ON A HIGH STONE. A small mark on one of them: his fist comes there
	  out    (his ribs shut, the lake rises)      only the high pillars stand out of it. He leans over you, that fist on the
	                                              stone (T.lean): HIT IT. He blows down one side of the hall
	  rest   (the lake sinks again)               he clears the floor with one arm: right in front of him it misses

	There is no part of it in which you only wait. What each can cost him has an end (T.most of his Health), and when it is
	reached THAT PART IS OVER, there and then: his ribs snap shut; his fist slips off the stone and he falls forward, ribs
	open; he gasps for air. So nobody is through with him in less than eleven breaths, and whoever is strong drives him.

	The floor is four floors (T.parts; server/HunterLive/KettleFloor moves the pillars, and everything that is about to
	move or to burn GLOWS first: HotSlabs):
	  1  eighteen pillars, always the same five of them high
	  2  the rim falls in: the outer pillars go down for good. Which ones stand high changes with every breath, and rocks
	     fall while the lake is up. Three valves on the pillars: shut them all, and he lies open
	  3  he gets up (film). Two of the high ones burn, and what you stand on too long cracks under you
	  4  he climbs out over the broken rim (film), and drags the lake up after him with what is left of the floor. One
	     more pillar goes with each breath, down to four. The valves again

		IslandBellows.install(ctx, A, help) -> W
		W.begin(now, fight) -> bool     he is there: his film, and from now on everything he does is started here
		W.step(now, fight) -> bool      with every step of the fight (true: IslandOps' own dance stays out of it)
		W.phase(now, fight), W.take(fight) -> share, W.dying(now, fight) -> bool
		W.freeze(seconds)               cold on the crater (IslandLast, casks): the lava is rock for so long
		W.back(player) -> bool          back into the fight, onto a stone that stands high
		W.hold(dt), W.view(player, v) -> bool, W.clear(), W.off()
	Told on the island's own model for client/LavaGauge and client/LavaKettle, and on his for client/LavaAnim: Breath,
	BreathT0, BreathFor; HotSlabs, HighSlabs "2,5" (pillars, LavaRules.HEXES); Fist "x y z"; Flinch, Roar 1, 2..; Valves "x y z done|..."; Together "x y z r at".
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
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
	local Rules = require((_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("LavaRules")) :: any
	local KettleFloor = require(script.Parent:WaitForChild("KettleFloor")) :: any
	local Scaling = require((_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("Scaling")) :: any
	local Blows = (require((_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("LavaAttacks")) :: any).LIST
	-- (how high the stones jump as each of his blows goes through them: client/LavaWorld)
	local SHOCK = { kv_fist = 1.5, kv_left = 1.5, kv_fists = 1.5, kv_brand = 1.5, kv_lean = 2.2, kv_seam = 2, kv_boil = 2.4, kv_weight = 4.2 }
	local H, LAKE = Rules.HEX, Rules.BY.kettle
	local W: any = { state = "in", at = 0, breaths = 0, todo = {}, hot = {}, casts = 0, seen = {}, gone = {}, high = {}, lift = 0, part = 1 }
	W.T = T
	local own: any = nil
	local last: number? = nil

	local function clockNow(): number
		local ok, t = pcall(function()
			return workspace:GetServerTimeNow()
		end)
		return if ok and type(t) == "number" then t else os.clock()
	end
	local function people(): { any }
		return if ops.crew then ops.crew() else ashore()
	end
	local function note(title: string, text: string, tone: string?, seconds: number?, who: { any }?)
		Kit.notice(L, who or people(), { key = "island:fight", level = "fight", title = title, text = text, tone = tone or "info", ends = clockNow() + (seconds or 4) })
	end
	local function tell(name: string, value: any)
		pcall(function()
			run.root:SetAttribute(name, value)
		end)
	end
	local function told(name: string, value: any)
		tell(name, value)
		pcall(function()
			W.m.model:SetAttribute(name, value)
		end)
	end
	local function humOf(p: any): any
		local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
		return if hum and hum.Health > 0 then hum else nil
	end
	local function fighters(): { any }
		local out = {}
		for _, p in c.near(W.hall, 190) do
			local r = humOf(p) and Kit.rootOf(p)
			if r and r.Position.Y - run.origin.Y > Rules.HALL[4] and Kit.flat(r.Position, W.hall) < Rules.HALL[3] + 30 then
				table.insert(out, p)
			end
		end
		return out
	end
	-- on the shore by the way in: out of his reach, and he out of yours
	local function onShore(pos: Vector3): boolean
		return pos.Z - run.origin.Z > Rules.SHORE and pos.Y - run.origin.Y > H.shore - 2
	end

	-- ── the floor ──
	local floor: any = nil
	local function spec(): any
		return T.parts[math.clamp(W.part, 1, #T.parts)]
	end
	-- where one of them belongs just now
	local function place(k: number): number
		local kind = Rules.HEXES[k].kind
		if W.lift > 0 then
			-- (up there: his own pillars, and the rest of the floor stays behind)
			return if kind ~= "deep" or W.gone[k] and not W.cold then H.under else H.floor + W.lift + (if W.high[k] and W.raised then H.up - H.floor else 0)
		elseif kind == "deep" then
			return H.under
		elseif kind == "bridge" then
			return H.under
		elseif W.gone[k] and not W.cold then
			return H.under
		end
		return if W.high[k] and W.raised then H.up else H.floor
	end
	local function setFloor(seconds: number)
		floor.all(place, seconds)
	end
	local function lake(y: number, seconds: number)
		A.lava.move("kettle", Rules.lake(y + W.lift), seconds)
	end
	local function glow()
		local list = {}
		for k in W.hot do
			table.insert(list, k)
		end
		table.sort(list)
		tell("HotSlabs", if #list > 0 then table.concat(list, ",") else nil)
	end
	-- these go down: they glow for `warn` seconds, then they sink. back: seconds until they are there again (nil: never)
	local function sink(list: { number }, warn: number, back: number?)
		for _, k in list do
			W.hot[k] = "sinks"
		end
		glow()
		table.insert(W.later, { at = os.clock() + warn, run = function()
			for _, k in list do
				W.gone[k] = true
				W.high[k] = nil
				W.hot[k] = nil
				floor.to(k, place(k), 1.3)
			end
			glow()
		end })
		if back then
			table.insert(W.later, { at = os.clock() + warn + back, run = function()
				for _, k in list do
					W.gone[k] = nil
					floor.to(k, place(k), 1.6)
				end
			end })
		end
	end
	-- the ones that will stand out of it in this breath, and the two of them that burn. While his ribs are open the floor is
	-- level, and these have a blue ring (HighSlabs); as he holds his breath they rise, with whoever is on them
	local function choose()
		local P = spec()
		local pick = P.high[if #P.high == 1 then 1 else rng:NextInteger(1, #P.high)]
		if #P.high > 1 and pick == W.pick then
			pick = P.high[(table.find(P.high, pick) or 1) % #P.high + 1]
		end
		W.pick = pick
		W.high = {}
		for _, k in ipairs(pick) do
			if not W.gone[k] then
				W.high[k] = true
			end
		end
		local list = {}
		for k in W.high do
			if not table.find(pick.hot or {}, k) then
				table.insert(list, k)
			end
		end
		table.sort(list)
		tell("HighSlabs", if #list > 0 then table.concat(list, ",") else nil)
		return pick
	end
	W.where = function(k: number): Vector3
		return floor.at(k)
	end
	W.floorOf = function(): any
		return floor
	end

	-- when it lands, the whole floor feels it: a wave through the stones, from there outwards
	local function shock(id: string, cast: any, at: Vector3)
		if SHOCK[id] then
			table.insert(W.later, { at = os.clock() + Blows[id].t, run = function()
				local q = if type(cast) == "table" and cast.at then cast.at else at
				tell("Wave", string.format("%.1f %.1f %.3f %.1f", q.X - run.origin.X, q.Z - run.origin.Z, clockNow(), SHOCK[id]))
			end })
		end
	end

	-- ── his fist on a high stone ── while the lake is up it is what everybody can reach, whatever they fight with
	local function leanAt(side: string): Vector3
		local E = T.lean
		return W.m.model.PrimaryPart.CFrame:PointToWorldSpace(V(if side == "R" then E.side else -E.side, 0, -E.ahead))
	end
	local function leanOff()
		if W.lean or W.leans then
			W.lean, W.leans = nil, nil
			pcall(function()
				W.m.model:SetAttribute("Lean", nil)
				W.m.model:SetAttribute("Arms", nil) -- (Hunter/FoeBody: where he can be hit besides his body)
			end)
			tell("Fist", nil)
		end
	end
	-- which one: a high stone that doesn't burn, the one more of you are near
	local function leanSide(): string?
		if W.lift > 0 then
			return nil
		end
		local best, most = nil, -1
		for _, side in { "R", "L" } do
			local k = T.lean.stones[side]
			if W.high[k] and not W.hot[k] and not W.gone[k] then
				local n = if W.wasLean == side then 0 else 0.5
				for _, p in fighters() do
					n += if Kit.flat(Kit.rootOf(p).Position, floor.at(k)) < 34 then 1 else 0
				end
				if n > most then
					best, most = side, n
				end
			end
		end
		return best
	end
	local function leanOn()
		local q = W.leans
		W.leans, W.lean = nil, q
		W.wasLean = q.side
		pcall(function()
			W.m.model:SetAttribute("Arms", string.format("%.1f %.1f %.1f %.1f", q.at.X, q.at.Y, q.at.Z, T.lean.r))
		end)
		tell("Fist", string.format("%.1f %.1f %.1f", q.at.X, q.at.Y, q.at.Z))
		if not W.saidLean then
			W.saidLean = true
			note("HIT HIS FIST", "He leans on a high stone. Hit it until it slips.", "good", 5)
		end
	end

	-- ── his breath ──
	local function long(what: string): number
		local q = T.breath[what]
		if what == "in" and ops.effect("jets", false) then
			q += T.steam -- (the valves of the Whistles are open: his ribs take longer to close)
		end
		return q * (T.pace[W.part] or 1) * (if W.cunning and what ~= "hold" then 0.9 else 1)
	end
	local function go(what: string, now: number)
		W.now, W.at, W.til = what, now, now + long(what)
		W.todo = {}
		told("Breath", what)
		told("BreathT0", clockNow())
		told("BreathFor", long(what))
		local m, P = W.m, spec()
		W.left, W.spent, W.reels = T.most[what] * (if ops.wild then Scaling.BELLOWS.drive else 1), nil, nil
		W.raised = what == "hold" or what == "out"
		if what ~= "out" then
			leanOff()
		end
		if what == "in" then
			W.breaths += 1
			lake(LAKE.low, 2.4)
			m.exposedUntil, m.exposeMult = W.til, T.open
			local pick = choose()
			setFloor(2.2)
			-- (part three: two of the high ones burn. They glow from the start)
			for k, why in W.hot do
				if why == "burns" then
					W.hot[k] = nil
				end
			end
			for _, i in pick.hot or {} do
				W.hot[i] = "burns"
			end
			glow()
			if W.breaths == 1 then
				note("HE BREATHES IN", "His ribs are open. Hit him now.", "good", 6)
			end
		elseif what == "hold" then
			lake(LAKE.rest, 1.4)
			setFloor(1.5)
			m.exposedUntil = math.min(m.exposedUntil or 0, now)
			note("GET ON A STONE WITH A BLUE RING", if next(W.hot) then "Not one that glows. The lava comes up." else "It rises. The lava comes up under you.", "danger", long("hold") + 2)
			local side = leanSide()
			if side then
				local at = leanAt(side)
				W.leans = { side = side, at = V(at.X, run.origin.Y + H.up, at.Z), from = now + T.lean.after }
			end
		elseif what == "out" then
			lake(LAKE.high, T.rise)
		else
			lake(LAKE.rest, 1.8)
			setFloor(1.5)
			tell("HighSlabs", nil)
			for k, why in W.hot do
				if why == "burns" then
					W.hot[k] = nil
				end
			end
			glow()
			-- (part four: one more goes with each breath)
			local less = P.less
			for _, k in if W.breaths > (W.lessFrom or 0) then less or {} else {} do
				if not W.gone[k] and W.hot[k] ~= "sinks" then
					sink({ k }, 3.2)
					if not W.saidLess then
						W.saidLess = true
						note("THE FLOOR GOES DOWN", "The stone that glows sinks for good.", "danger", 4)
					end
					break
				end
			end
		end
		-- (what he does in this one)
		local set = T.plays[math.clamp(W.part, 1, #T.plays)]
		if what == "rest" and W.breaths <= 1 and not W.valves then
			note("GET IN CLOSE", "His arm clears the floor. Right in front of him it goes over you.", "warning", 4)
		end
		for _, q in set[what] or {} do
			-- (every third breath it isn't his arm that clears the floor: it's all of him)
			local id = if q[2] == "kv_sweep" and W.part >= 2 and W.breaths % 3 == 0 then "kv_weight" else q[2]
			table.insert(W.todo, { at = now + q[1] * (T.pace[W.part] or 1), id = id, n = (q[3] or 1) + (if W.cunning and q[2] ~= "kv_breath" then 1 else 0) })
		end
		if what == "out" and P.rocks then
			for k = 1, math.min(5, 1 + math.ceil(#fighters() / 3)) do
				table.insert(W.todo, { at = now + T.rise + 0.2 + k * 1.2, bomb = true })
			end
		end
	end
	local function feetOn(p: any): number
		-- (how high the ground is under somebody, from the sea: the pillar they are on or over, else the lake)
		local r = Kit.rootOf(p)
		local k = r and floor.near(r.Position)
		return if k then floor.top(k) elseif r and onShore(r.Position) then H.shore else LAKE.rest + W.lift
	end
	local function strike(q: any)
		local who = fighters()
		if #who == 0 then
			return
		end
		if q.id == "kv_weight" then
			-- (both fists on the stones in front of him, and all of him behind them: get away, then get back)
			local mid = W.m.model.PrimaryPart.CFrame:PointToWorldSpace(V(0, 0, -T.weight))
			mid = V(mid.X, run.origin.Y + H.floor + W.lift + 0.25, mid.Z)
			local cast = A.kin.cast(W.m, "kv_weight", { kind = "none", pos = mid + V(0, 3, 0), up = true }, { stay = true, own = own, from = mid, at = mid })
			if cast then
				W.casts += 1
				shock("kv_weight", cast, mid)
				if not W.saidWeight then
					W.saidWeight = true
					note("BOTH FISTS", "All of him comes down. Get back from him!", "danger", 4)
				end
			end
			return
		end
		if W.lean and q.id == "kv_fist" and W.now == "out" then
			q.id = if W.lean.side == "R" then "kv_left" else "kv_fist" -- (the arm he isn't leaning on)
		end
		local first = rng:NextInteger(1, #who)
		-- (nobody hides on the shore: his fists reach that far, and they go there first)
		for i, p in who do
			if onShore(Kit.rootOf(p).Position) then
				first = i
			end
		end
		if q.bomb then
			local root = Kit.rootOf(who[first])
			A.lava.bomb(root.Position, 2.2, T.bomb, 7, feetOn(who[first]))
			return
		end
		local at = W.m.model.PrimaryPart.CFrame.Position
		for k = 1, q.n do
			local p = who[(first + k - 2) % #who + 1]
			local tgt = A.kin.aim(p)
			if tgt then
				tgt.up = true -- (the mark lies on the pillar they stand on)
				local y = run.origin.Y + feetOn(p) + 0.25
				tgt.pos = V(tgt.pos.X, y + 3, tgt.pos.Z)
				local spread = nil
				if k > #who then
					-- (more marks than Hunters: the next one lies where you would run to)
					local away = V(tgt.pos.X - at.X, 0, tgt.pos.Z - at.Z)
					away = if away.Magnitude > 1 then away.Unit else V(0, 0, 1)
					local side = if rng:NextNumber() < 0.5 then 1 else -1
					spread = V(tgt.pos.X, y, tgt.pos.Z) + V(-away.Z, 0, away.X) * side * 26
				end
				local id = q.id
				if id == "kv_fist" and W.now ~= "out" and (spread or tgt.pos).X > at.X then
					id = "kv_left" -- (the arm on that side)
				end
				local cast = A.kin.cast(W.m, id, tgt, { stay = true, own = own, from = V(at.X, y, at.Z), at = spread })
				if cast then
					W.casts += 1
					shock(id, cast, spread or tgt.pos)
				end
			end
		end
	end

	-- ── three valves on the pillars ── one after another or all at once, as many as you are
	local function valvesTold()
		local s = W.valves
		if not s then
			tell("Valves", nil)
			return
		end
		local list = {}
		for _, q in s.sites do
			table.insert(list, string.format("%.1f %.1f %.1f %.2f", q.at.X, q.at.Y, q.at.Z, math.clamp(q.have / T.valve.need, 0, 1)))
		end
		tell("Valves", table.concat(list, "|") .. "|" .. T.valve.r)
	end
	local function openValves(now: number, fight: any)
		local s: any = { sites = {}, untilT = now + T.valve.time, held = 0, label = "Valves shut", own = true }
		-- (whoever is alone has two of them to run to, not three: it was half a minute without a blow)
		local many = if #fighters() < 2 then 2 else 3
		for i, k in spec().valves do
			if i > many then
				break
			end
			table.insert(s.sites, { k = k, at = floor.at(k), have = 0 })
		end
		W.valves, fight.split = s, s
		W.left, W.spent = T.valve.most / 2, nil
		valvesTold()
		note(def.boss.split.name, def.boss.split.say, "danger", 8)
	end
	local function stepValves(now: number, dt: number, fight: any)
		local s, m = W.valves, W.m
		local shut, changed = 0, false
		for _, q in s.sites do
			local n = 0
			for _, p in fighters() do
				local r = Kit.rootOf(p)
				n += if Kit.flat(r.Position, q.at) < T.valve.r + 1 and math.abs(r.Position.Y - 3 - q.at.Y) < 9 then 1 else 0
			end
			local before = q.have
			if q.have < T.valve.need then
				-- (more hands, quicker; it doesn't turn back)
				q.have = math.min(T.valve.need, q.have + dt * math.min(2, n))
			end
			changed = changed or q.have ~= before
			shut += if q.have >= T.valve.need then 1 else 0
		end
		s.held = shut
		if changed then
			valvesTold()
		end
		if shut < #s.sites and now < s.untilT then
			return
		end
		W.valves, fight.split = nil, nil
		valvesTold()
		if shut >= #s.sites then
			-- (he has no breath left: he hangs there, open)
			W.gasp = now + T.valve.gasp
			m.busyUntil = math.max(m.busyUntil or 0, W.gasp)
			m.exposedUntil, m.exposeMult = W.gasp, T.valve.open
			W.left, W.spent = T.valve.most, nil
			told("Gasp", clockNow() + T.valve.gasp)
			note("OUT OF BREATH", "They are all shut. He can't move. Hit him with everything.", "good", T.valve.gasp)
		else
			W.wildUntil = now + T.valve.wild
			m.model:SetAttribute("Empowered", true)
			note("HE FOUND HIS BREATH", "The valves stayed open. He hits harder for a while.", "danger", 5)
		end
	end

	-- ── STAND TOGETHER, and CARRY IT AWAY ── for two and more: one blow for all of them, or one that is only yours
	local function startMark(now: number)
		local who = fighters()
		if #who < 2 then
			return
		end
		W.marks = (W.marks or 0) + 1
		local p = who[rng:NextInteger(1, #who)]
		local r = Kit.rootOf(p)
		local k = floor.near(r.Position)
		if W.marks % 2 == 1 then
			local at = if k then floor.at(k) else r.Position - V(0, 3, 0)
			W.mark = { kind = "gather", at = at, r = 13, hits = now + 5.4, need = math.min(3, #who) }
			tell("Together", string.format("%.1f %.1f %.1f %d %.3f", at.X, at.Y, at.Z, 13, clockNow() + 5.4))
			note("STAND TOGETHER", string.format("Into the blue ring, %s of you. It is shared.", ({ "one", "two", "three" })[W.mark.need]), "warning", 5.4)
		else
			W.mark = { kind = "spread", who = p, r = 15, hits = now + 4.6 }
			for _, q in who do
				note(if q == p then "IT'S ON YOU" else "KEEP AWAY FROM " .. string.upper(p.DisplayName or p.Name), if q == p then "Get away from the others." else "The next blow lands round them.", "danger", 4.6, { q })
			end
			local tgt = A.kin.aim(p)
			if tgt then
				tgt.up = true
				A.kin.cast(W.m, "kv_brand", tgt, { stay = true, own = own })
			end
		end
	end
	local function stepMark(now: number)
		local q = W.mark
		if now < q.hits then
			return
		end
		W.mark = nil
		tell("Together", nil)
		if q.kind == "spread" then
			return -- (the blow itself is one of his: kv_brand)
		end
		local all, inIt = fighters(), {}
		for _, p in all do
			local r = Kit.rootOf(p)
			if Kit.flat(r.Position, q.at) <= q.r and math.abs(r.Position.Y - 3 - q.at.Y) < 12 then
				table.insert(inIt, p)
			end
		end
		local whole = T.share * math.min(q.need, #all)
		-- (never the end of somebody who was whole: with nobody in it, it is half a Health for each)
		for _, p in if #inIt == 0 then all else inIt do
			local cut = (if #inIt == 0 then T.share else math.min(0.7, whole / #inIt)) * Scaling.bossBite(W.m)
			A.lava.hurt(p, cut, { fx = "isle", burn = { up = 40 } })
		end
	end

	-- ── what he is ──
	local function onStones(list: { number }, y: number?)
		-- (everybody of the fight onto a pillar: a film has just gone over the picture)
		for i, p in fighters() do
			local k = list[(i - 1) % #list + 1]
			local q = Rules.HEXES[k]
			local at = run.origin + V(q.x + (i % 3 - 1) * 5, (y or place(k)) + 3.2, q.z + (i // 3 % 3 - 1) * 5)
			c.R.lead(p, at, W.m.model.PrimaryPart.CFrame.Position)
		end
	end
	-- somebody he had put out comes back in: onto a stone that stands out of the lake (up there the shore is under it)
	function W.back(p: any): boolean
		if W.state ~= "fight" or not floor then
			return false
		end
		local pick, best = nil, -1
		for k, q in Rules.HEXES do
			local at = place(k)
			if at > H.under + 5 and q.kind ~= "bridge" and not W.gone[k] and not W.hot[k] then
				-- (a high one first; of those the one farthest from him)
				local far = Kit.flat(run.origin + V(q.x, at, q.z), W.m.model.PrimaryPart.CFrame.Position) + (if W.high[k] then 500 else 0)
				if far > best then
					pick, best = k, far
				end
			end
		end
		return pick ~= nil and c.R.lead(p, floor.at(pick) + V(0, 3.2, 0), W.m.model.PrimaryPart.CFrame.Position) == true
	end
	-- HIS FILMS ON EVERYBODY'S OWN SCREEN. A film waits, behind black, for its place to arrive (client/FilmPlace), so it may
	-- begin seconds after the server sent it: he had roared and struck before anybody could see him. Each screen says when
	-- one begins and ends there (client/LavaKettle). He waits for the last of them (never longer than `slow`), and where all
	-- of them are through sooner, because it was skipped, he doesn't stand there for the rest of it either
	W.eyes = {}
	local function filmed(id: string): boolean
		W.eyes = {}
		W.solid = os.clock() + (if id == "climbs" then 3.6 else 1.6) -- (till then the floor and the lake are on their way: no sooner, whoever skips)
		W.shown = A.film(id, { body = W.m.model, kicker = if ops.wild then "KETTLEHORN" else nil }) -- (a quiet day has no acts)
		return W.shown
	end
	function W.watch(player: any, on: boolean)
		if W.state ~= "fight" or not W.shown then
			return
		elseif not on then
			W.eyes[player] = if W.eyes[player] then 0 else nil -- (the end of another film isn't the end of this one)
		elseif W.eyes[player] == nil then
			W.eyes[player] = os.clock()
		end
	end
	local function watching(now: number): boolean
		if not W.shown then
			return false
		end
		local any, done = false, true
		for _, p in fighters() do
			local at = W.eyes[p]
			if at == nil then
				done = false
			elseif at > 0 then
				done = false
				if now - at < T.slow then
					any = true
					local w = L.walking[p]
					if w then
						w.invulnUntil = math.max(w.invulnUntil or 0, now + 1.2)
					end
				end
			end
		end
		if done and #fighters() > 0 then
			W.shown = false
			run.hushUntil = math.min(run.hushUntil or 0, math.max(now + 0.2, W.solid))
			W.fight.openAt = math.min(W.fight.openAt or 0, math.max(now + 0.4, W.solid + 0.2))
			W.m.busyUntil = math.min(W.m.busyUntil or 0, W.fight.openAt)
		elseif not any and not A.filming(now) and now >= (W.fight.openAt or 0) then
			W.shown = false
		end
		return any
	end
	-- struck for all this part of his breath can cost him: it ends, and everybody sees why
	local function flinch(now: number): boolean
		if (W.gasp or 0) > now then
			W.gasp = math.min(W.gasp, now + 0.6) -- (he has his breath back: nobody strikes at one who feels nothing)
			W.m.exposedUntil = math.min(W.m.exposedUntil or 0, W.gasp)
			told("Gasp", clockNow() + 0.6)
			return true
		elseif (W.frozenUntil or 0) > now then
			W.frozenUntil = math.min(W.frozenUntil, now + 1.2)
			tell("KettleCold", clockNow() + 1.2)
			return true
		elseif W.valves then
			return false
		end
		local what = W.now
		-- (never over before it could be seen: a Monarch was through a part of his breath in half a second)
		local function over(after: number)
			W.til = math.min(W.til or math.huge, math.max(now + after, W.at + (T.least[what] or 0)))
		end
		if what == "in" then
			over(0.65) -- (he reels: he is big, and it takes him a moment)
		elseif what == "out" and W.lean then
			over(0.5)
			W.slips = true
		elseif what == "rest" and not W.wantValves then
			over(0.4)
		else
			return false
		end
		W.flinches = (W.flinches or 0) + 1
		told("Flinch", W.flinches) -- (client/LavaAnim throws him back, client/LavaKettle the sound)
		local hit = if what == "out" then W.lean.at + V(0, 9, 0) else W.m.model.PrimaryPart.CFrame:PointToWorldSpace(V(0, 6, -14))
		h.everyone({ fx = "monster", what = "burst", at = h.v3(hit), r = 15, c = { 255, 190, 90 } })
		if what == "in" and not W.saidShut then
			W.saidShut = true
			note("HIS RIBS SNAP SHUT", "That hurt him. Now he breathes out.", "good", 4)
		elseif what == "out" and not W.saidSlip then
			W.saidSlip = true
			note("HIS FIST SLIPS", "He falls forward, ribs open. Hit him!", "good", 4)
		end
		return true
	end
	local function guard(m: any)
		-- what gets through to him, and when it is enough for one breath
		local before = m.guard
		m.guard = function(mm: any, amount: number, crit: boolean?, life: any): (number, boolean?)
			local soaked = nil
			m.shown = nil
			if before then
				amount, soaked = before(mm, amount, crit, life)
			end
			if W.state ~= "fight" or W.m ~= m or amount <= 0 then
				return amount, soaked
			end
			if life then
				for _, p in fighters() do
					if c.lifeOf(p) == life then
						if onShore(Kit.rootOf(p).Position) then
							amount *= T.shore
							if not W.seen[p] then
								W.seen[p] = true
								h.toast(p, "From the shore you hardly scratch him. Get out on the stones.")
							end
						end
						break
					end
				end
			end
			local most = mm.hum.MaxHealth
			local room = math.max(0, W.left or 0.01) * most
			if amount > room then
				-- (that was all this part of his breath can cost him: you see what you hit for, and it is over at once)
				m.shown = amount
				amount = math.max(room, math.min(amount, most * 0.00003))
				if not W.spent then
					W.spent = true
					if not W.reels and flinch(os.clock()) then
						-- (while he reels a last bit still gets through: nobody's blow lands on nothing)
						W.reels, W.spent = true, nil
						W.left = T.reels + amount / most
					end
				end
			end
			W.left = (W.left or 0.01) - amount / most
			return amount, soaked
		end
	end
	function W.begin(now: number, fight: any): boolean
		local m = fight.m
		W.m, W.fight, W.hall, W.part = m, fight, fight.hall, 1
		W.gone, W.high, W.hot, W.later, W.valves, W.mark, W.lift, W.cold, W.raised = {}, {}, {}, {}, nil, nil, 0, false, false
		W.left, W.spent, W.gasp, W.stood, W.pick, W.lessFrom, W.lean, W.leans, W.slips = T.most.rest, nil, nil, {}, nil, nil, nil, nil, nil
		fight.mine = true -- (his marks and his valves are his own: IslandHard stays out of it)
		floor = floor or KettleFloor.new(run.root, run.origin, Rules, clockNow)
		-- (somebody who plays on Extreme is in it: quicker, one mark more, harder)
		W.cunning = m.open ~= nil and m.open.ease >= 1
		A.kin.seat(m, run.origin + V(T.seat[1], T.sits, T.seat[2]), run.origin + V(T.look[1], T.sits, T.look[2]))
		local lands = A.kin.share(m, T.share)
		m.bulk = T.bulk
		if m.def then
			m.def.size = T.bulk
		end
		own = function(v: any, mult: number)
			lands(v, mult * (if (W.wildUntil or 0) > os.clock() then T.valve.hits else 1) * (if W.cunning then T.cunning else 1))
		end
		guard(m)
		fight.castAt = math.huge
		fight.noMarks = true
		tell("Bellows", true)
		pcall(function()
			m.model:SetAttribute("Giant", true) -- (the camera stands farther back: client/PlayerCamera)
		end)
		-- everybody out onto the floor, and the way in goes down behind them
		for _, k in ipairs(T.parts[1].high[1]) do
			W.high[k] = true
		end
		lake(LAKE.rest, 1)
		setFloor(1.5)
		W.state = "fight"
		local seen = filmed("wakes")
		onStones(T.stand)
		local wait = if seen then T.wakes else 3
		m.busyUntil = now + wait
		fight.openAt = now + wait + 1
		W.state, W.at = "fight", fight.openAt
		W.markAt = now + wait + 34
		W.roar = true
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
		local P = spec()
		leanOff()
		W.slips = nil
		W.todo, W.mark = {}, nil
		tell("Together", nil)
		if P.up then
			-- he climbs out over the rim, and the lake comes up with what is left of the floor
			W.gone, W.hot, W.valves, fight.split = {}, {}, nil, nil
			W.later = {}
			valvesTold()
			glow()
			W.lift = T.lift
			W.high = {}
			-- (the stones you stand on are up there first: they took three seconds, and you fell past them to the bottom of the
			-- crater, under the lake. The rest of the floor and the lake come up in the film)
			for _, k in P.stand do
				floor.to(k, place(k), 0.05)
			end
			lake(LAKE.rest, 3.4)
			setFloor(3.2)
			if filmed("climbs") then
				fight.openAt = math.max(fight.openAt or 0, now + T.climbs + 0.5)
			end
			A.kin.seat(W.m, run.origin + V(T.rim[1], T.sits + T.lift, T.rim[2]), run.origin + V(T.over[1], T.sits + T.lift, T.over[2]))
			onStones(P.stand)
			-- (a dash or a fall that was under way when the film began may carry somebody off his stone: put back before it ends)
			for _, t in { 3.4, T.climbs - 0.4 } do
				task.delay(t, function()
					if W.state == "fight" and W.lift > 0 and floor then
						for _, p in fighters() do
							if Kit.rootOf(p).Position.Y - 3 - run.origin.Y < H.floor + W.lift - 3 then
								W.back(p)
							end
						end
					end
				end)
			end
			fight.home = run.origin + V(T.rim[1], T.sits + T.lift, T.rim[2])
			told("Climbed", true)
			W.lessFrom = W.breaths + 1
			W.wantValves = 1
		else
			if P.goes then
				-- the rim falls in: rocks on the outer ones, they glow, and they go
				note("THE RIM FALLS IN", "The stones that glow go down. Get to the middle.", "danger", 5)
				local list = {}
				for _, k in P.goes do
					if not W.gone[k] then
						table.insert(list, k)
						A.lava.bomb(floor.at(k), 2.6, T.bomb, 9, floor.top(k))
					end
				end
				sink(list, 4)
			end
			if P.gets then
				-- he gets up out of his pit
				if filmed("rises") then
					fight.openAt = math.max(fight.openAt or 0, now + T.rises + 0.5)
				end
			end
			W.wantValves = if P.valves then 1 else nil
		end
		W.roar = true
		go("rest", now)
	end
	function W.take(_fight: any): number
		if A.filming() then
			return 0
		elseif W.state ~= "fight" or (W.gasp or 0) > os.clock() then
			return 1
		end
		return if W.valves then T.shut elseif W.now == "out" and not W.lean and W.lift == 0 then T.shut else T.hits[W.now or "rest"] or 1
	end
	function W.freeze(seconds: number)
		if W.state == "fight" then
			W.frozenUntil = os.clock() + seconds
			W.cold = true
			go("rest", os.clock())
			W.left = T.valve.most
			lake(LAKE.low, 1)
			-- (the lake is rock: what had sunk stands again for as long)
			setFloor(1.2)
			tell("KettleCold", clockNow() + seconds)
		end
	end
	local burnt: { [any]: number } = {}
	local aloft: { [any]: number } = {}
	local function stepPeople(now: number, dt: number)
		local P = spec()
		for _, p in fighters() do
			local r = Kit.rootOf(p)
			local k, up = floor.near(r.Position)
			-- (he draws the sea's air in over the rim, and everybody down there breathes it too)
			if W.now == "in" then
				local hum = humOf(p)
				if hum and hum.Health < hum.MaxHealth then
					hum.Health = math.min(hum.MaxHealth, hum.Health + hum.MaxHealth * T.fresh * dt)
				end
			end
			-- up there the lake is deeper than a jump: whoever sank in it is washed back onto a stone, and it costs them
			if W.lift > 0 and r.Position.Y - 3 - run.origin.Y < LAKE.low + W.lift - 9 and not A.filming(now) and now - (burnt[p] or -9) > 1 then
				burnt[p] = now
				local hum = humOf(p)
				local stays = hum and hum.Health > hum.MaxHealth * T.sunk + 1
				A.lava.hurt(p, T.sunk, { fx = "isle", burn = { up = 8 } })
				if stays then
					W.back(p)
				end
				continue
			end
			-- a high one that burns
			if k and W.hot[k] == "burns" and W.now == "out" and now - W.at > T.rise * 0.6 and up > -2 and up < 6 and now - (burnt[p] or -9) > 0.9 then
				burnt[p] = now
				A.lava.hurt(p, T.hot, { fx = "isle", burn = { up = 60 } })
			end
			-- the air over the lake, while it is up (whoever can stay in the air doesn't sit this one out)
			local over = r.Position.Y - 3 - run.origin.Y - (if k then math.max(floor.top(k), LAKE.high + W.lift) else LAKE.high + W.lift)
			aloft[p] = if over > 7 and W.now == "out" then (aloft[p] or 0) + dt else 0
			if aloft[p] > 2.4 and now - (burnt[p] or -9) > 1 then
				burnt[p] = now
				if A.lava.hurt(p, T.air, { fx = "isle", burn = { up = 8 } }) and not W.saidAir then
					W.saidAir = true
					note("THE AIR BURNS", "Get down on a high stone while the lava is up.", "danger", 4)
				end
			end
			-- what they stand on too long
			if P.cracks and k and up > -1.5 and up < 4 and W.now ~= "out" and W.now ~= "hold" and not W.high[k] and not W.gone[k] and not W.hot[k] then
				W.stood[k] = (W.stood[k] or 0) + dt
				W.on[k] = true
			end
		end
		for k in W.stood do
			if not W.on[k] then
				W.stood[k] = math.max(0, W.stood[k] - dt * 1.5)
			elseif W.stood[k] > T.cracks.after and now > (W.crackAt or 0) then
				W.stood[k] = 0
				W.crackAt = now + T.cracks.every
				sink({ k }, T.cracks.warn, T.cracks.back)
				if not W.saidCrack then
					W.saidCrack = true
					note("IT CRACKS UNDER YOU", "The stone glows, then it sinks. Keep moving.", "warning", 4)
				end
			end
		end
		W.on = {}
	end
	W.on = {}
	function W.step(now: number, fight: any): boolean
		if W.state ~= "fight" then
			return W.state == "asleep"
		end
		local dt = math.clamp(now - (last or now), 0, 1)
		last = now
		local m = W.m
		if c.ops and c.ops.wild then
			m.crewBite = Scaling.bellowsBlow(#fighters()) -- (on a quiet day: by who stands there with him now)
		end
		if watching(now) or now < (fight.openAt or 0) or A.filming(now) then
			W.til = W.til and W.til + dt
			W.markAt = (W.markAt or now) + dt
			for _, list in { W.todo, W.later } do
				for _, q in list do
					q.at += dt
				end
			end
			return true
		end
		if W.roar then
			-- each part of the fight begins with his voice: the stones jump, the lake leaps up. He doesn't strike while he
			-- does it, and he can be struck
			W.roar = nil
			W.roars = (W.roars or 0) + 1
			told("Roar", W.roars)
			tell("Wave", string.format("%.1f %.1f %.3f %.1f", T.seat[1], T.seat[2] + 40, clockNow() + 0.45, 3.8))
			fight.openAt = math.max(fight.openAt or 0, now + 2.4) -- (as long as the last fountains stand)
			return true
		end
		if not W.now then
			go("in", now)
		end
		for i = #W.later, 1, -1 do
			local q = W.later[i]
			if now >= q.at then
				table.remove(W.later, i)
				q.run()
			end
		end
		if W.wantValves and W.now == "rest" and now - W.at > long("rest") * 0.7 and not W.valves and not W.mark and (W.frozenUntil or 0) < now then
			W.wantValves = nil
			openValves(now, fight)
		end
		if W.cold and (W.frozenUntil or 0) <= now then
			W.cold = false
			tell("KettleCold", nil)
			setFloor(1.4)
		end
		if (W.wildUntil or math.huge) <= now then
			W.wildUntil = nil
			m.model:SetAttribute("Empowered", nil)
		end
		-- (three valves are open, he has no breath, or something holds him: his breath waits, and so does the lake)
		local split = W.valves ~= nil
		if split ~= (W.split or false) then
			W.split = split
			pcall(function()
				m.model:SetAttribute("Split", split or nil)
			end)
		end
		if split then
			stepValves(now, dt, fight)
		end
		local held = split or (W.gasp or 0) > now or (W.frozenUntil or 0) > now and W.now == "rest"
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
				stepPeople(now, dt)
				return true
			end
			fight.castAt = math.huge
		end
		fight.noMarks = true
		if W.now == "hold" or W.now == "out" then
			m.busyUntil = math.max(m.busyUntil or 0, now + 0.3) -- (nobody's help comes while everybody is on a high stone)
		end
		if W.leans and not split then
			local q = W.leans
			if not q.cast and now >= q.from then
				-- (its mark lies on that stone like any other of his; it lands as the lake comes up, and there it stays)
				q.cast = true
				q.lands = now + 2
				pcall(function()
					m.model:SetAttribute("Lean", string.format("%s %.2f", q.side, clockNow() + 2)) -- (which arm, and when it lands: client/LavaAnim)
				end)
				shock("kv_lean", nil, q.at)
				A.kin.cast(m, "kv_lean", { kind = "none", pos = q.at + V(0, 3, 0), up = true }, { stay = true, own = own, from = V(m.model.PrimaryPart.CFrame.X, q.at.Y, m.model.PrimaryPart.CFrame.Z), at = q.at + V(0, 0.25, 0) })
			elseif q.cast and now >= q.lands and W.now == "out" then
				leanOn()
			end
		end
		if (W.gasp or 0) <= now then
			for i = #W.todo, 1, -1 do
				local q = W.todo[i]
				if now >= q.at then
					table.remove(W.todo, i)
					strike(q)
				end
			end
		end
		if W.mark then
			stepMark(now)
		elseif now >= (W.markAt or 0) and W.now == "rest" and now - W.at < 0.6 and not split and not W.wantValves then
			W.markAt = now + T.marks[W.part]
			startMark(now)
		end
		stepPeople(now, dt)
		-- (a mark that lies there is seen to its end before the lake moves)
		if now >= W.til and not (W.mark and W.now == "rest") then
			local after = { ["in"] = "hold", hold = "out", out = if W.slips then "in" else "rest", rest = "in" }
			W.slips = nil
			go(after[W.now], now)
		end
		return true
	end

	-- ── how he goes out ── the fire runs back into the mountain, and he is a hill
	local function still()
		leanOff()
		W.todo, W.later, W.hot, W.high, W.gone, W.valves, W.mark = {}, {}, {}, {}, {}, nil, nil
		for _, name in { "HotSlabs", "HighSlabs", "Wave", "Bellows", "KettleCold", "Valves", "Together", "Gasp", "Roar" } do
			tell(name, nil)
		end
	end
	function W.dying(now: number, fight: any): boolean
		if W.state == "fight" then
			W.state, W.til = "asleep", now
			still()
			told("Breath", "rest")
			pcall(function()
				W.m.model:SetAttribute("Cold", true)
			end)
			local film = A.film("sleeps", { body = W.m.model, kicker = if ops.wild then "KETTLEHORN" else nil })
			local up = W.lift > 0
			W.lift = 0
			A.lava.move("kettle", Rules.lake(LAKE.low), 3)
			if up then
				-- (he was fought up at the rim: while the film runs everybody comes down to the crater's own floor, and those
				-- stones are there first. Who sees their Hunter again sees them standing, not up to the neck in the lake)
				for _, k in T.stand do
					floor.to(k, H.floor, 0.1)
				end
				onStones(T.stand, H.floor)
			end
			floor.back(2.4)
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
			if film then
				W.til = now + T.sleeps
			end
		end
		return now < W.til
	end

	function W.hold(dt: number)
		if W.frozenUntil then
			W.frozenUntil += dt
		end
		if W.valves then
			W.valves.untilT += dt
		end
		if W.mark then
			W.mark.hits += dt
		end
	end
	function W.view(_player: any, v: any): boolean
		if W.state ~= "fight" or not W.now or not W.fight then
			return false
		end
		local now = os.clock()
		if W.valves then
			v.objective = T.hud.valves
			v.progress = { have = W.valves.held, need = #W.valves.sites, label = "Valves shut" }
		elseif (W.gasp or 0) > now then
			v.objective = T.hud.gasp
		elseif W.now == "in" then
			v.objective = T.hud["in"]
		elseif W.now == "hold" then
			v.objective = if next(W.hot) then T.hud.hot else T.hud.hold
		elseif W.now == "out" then
			v.objective = if W.lean then T.hud.lean else T.hud.out
		else
			v.objective = if (W.frozenUntil or 0) > now then T.hud.cold else T.hud.rest
		end
		return true
	end
	-- everything as before he woke (a quiet day: whoever dared is down, or he is asleep again and can be woken once more)
	function W.off()
		W.state, W.now, W.til, W.split, W.frozenUntil, W.wildUntil, W.breaths, W.part, W.lift, W.cold = "in", nil, nil, nil, nil, nil, 0, 1, 0, false
		W.saidLess, W.saidCrack, W.saidAir, W.saidShut, W.saidLean, W.saidSlip, W.saidWeight, W.gasp, W.wantValves, W.wasLean, W.slips, W.seen = nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, {}
		still()
		W.m, W.fight, last = nil, nil, nil
		for _, name in { "Breath", "BreathT0", "BreathFor", "Climbed" } do
			tell(name, nil)
		end
		if floor then
			floor.back(2)
		end
		A.lava.move("kettle", nil)
	end
	function W.clear()
		W.state, W.todo = "over", {}
	end
	return W
end

return Bellows
