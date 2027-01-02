--[[
	THE HOURLY MONARCH INVASION (BitLeveling, server): the event manager. The plan is
	docs/MONARCH_INVASION.md, every number is Hunter/Invasion/Config, your own animations, sounds and
	pictures go into Hunter/Invasion/Hooks.

	It is a kind of the city's own events (HunterLive/Events, the kind "monarch"), so nothing else that is
	big ever starts on top of it, a Hunter's blows and kills count as they always do, and the mod menu's
	"End what is on" ends it too.

		idle > warning > waves > hush > arrival > stage1 > scene > stage2 > ending > (cleaned up) > idle

	Each state has an ENTER (once) and a STEP (every quarter second) below; a STEP that returns the name
	of another state goes there. What each state DOES lives in its own file:

		Waves     the Gates in the sky and what drops out of them; how many are left
		Monarch   the boss: both forms, its attacks, its Health
		Ruin      buildings that fall, cracks and craters; everything is put back
		Smash     what its blows break in the street: cars, lamps, trees, walls, the road, the top of a tower
		Scene     the shared scene at half its Health
		Tally     who did how much, stage by stage
		Spoils    what everybody gets, and the plate at the end

	WHAT TRAVELS to a screen, on the remote that exists (Remotes.HunterLive), all under one key:
		{ monarch = { state = {...} } }     every change of state, and at once to anyone who comes later
		{ monarch = { left, of, wave } }    the counter, when it changes, at most twice a second
		{ monarch = { hp, max } }           the wide bar, when it changes, at most five times a second
		{ monarch = { off = true } }        it is over (or you left the city): take everything down
	(the files above send their own small ones: drop, blow, attack, scene, result)

	NOTHING IS LEFT BEHIND. Whatever is made for an invasion goes on its list (ev.bag) at the moment it is
	made; the end walks that list backwards. It runs when it is won, lost, stopped by an admin, or broken.

		I.start(opts?) -> ev?      opts: lord (id), rank, at (Vector3), fast (tests: shorter times)
		I.jump(state) -> bool      the mod menu: straight to that part
		I.stop(outcome?)           end it now
		I.join(player) -> res      bring a Hunter to the edge of it (their own press)
		I.nextIn() -> seconds      when the next one comes
		I.step(now)                the hourly clock (HunterLive calls it)
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Invasion = {}

-- the world's one clock: every screen counts from it, so everybody sees the same moment
local function serverNow(): number
	local ok, t = pcall(function()
		return workspace:GetServerTimeNow()
	end)
	return if ok and type(t) == "number" then t else os.clock()
end
Invasion.serverNow = serverNow

-- ── THE LIST OF WHAT WAS MADE ──
-- bag:add(thing, how?): a part or a model (its Destroy is called; or say "Disconnect" for a connection), a
-- thread (stopped) or a function (called)
local Bag = {}
Bag.__index = Bag
function Bag.new(): any
	return setmetatable({ list = {} }, Bag)
end
function Bag:add(thing: any, how: string?): any
	table.insert(self.list, { thing, how or "Destroy" })
	return thing
end
function Bag:count(): number
	return #self.list
end
-- backwards: what was made last goes first. One that breaks never keeps the rest standing
function Bag:empty(): number
	local n = 0
	while #self.list > 0 do
		local row = table.remove(self.list)
		local thing, how = row[1], row[2]
		n += 1
		local ok, err = pcall(function()
			if type(thing) == "function" then
				thing()
			elseif type(thing) == "thread" then
				task.cancel(thing)
			else
				thing[how](thing)
			end
		end)
		if not ok then
			warn("[Invasion] cleaning up: " .. tostring(err))
		end
	end
	return n
end
Invasion.Bag = Bag

function Invasion.install(L: any): any
	local shared = (_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("Invasion")
	local Config = require(shared:WaitForChild("Config")) :: any
	local Lords = require(shared:WaitForChild("Lords")) :: any
	local Hooks = require(shared:WaitForChild("Hooks")) :: any
	local Kit = require(script.Parent:WaitForChild("WorkKit")) :: any
	local E0, S, Map, Npcs = L.events, L.S, L.Map, L.Npcs
	-- WHO IS IN IT: whoever walks the city's own streets, and nobody else. Somebody in a Gate, in a duel, out on an
	-- island, in a hall or a room, in their life or on the title is never pulled into any of it: no bar, no
	-- letters, no scene, no music. (Every file of the invasion asks this E, which is the events' own with that one rule more.)
	local E = {}
	function E.inCity(p: any): boolean
		if not E0.inCity(p) or (E0.away and E0.away(p)) then
			return false
		end
		local root = E0.rootOf(p)
		local at = root and root.Position
		local half = (Map.HALF or 1e5) + 40
		return at ~= nil and math.abs(at.X) < half and math.abs(at.Z) < half and at.Y > -60
	end
	function E.cityPlayers(): { any }
		local out = {}
		for _, p in E0.cityPlayers() do
			if E.inCity(p) then
				table.insert(out, p)
			end
		end
		return out
	end
	function E.near(at: Vector3, reach: number): { any }
		local out = {}
		for _, p in E0.near(at, reach) do
			if E.inCity(p) then
				table.insert(out, p)
			end
		end
		return out
	end
	-- WHOSE CITY IT IS: everybody walking it, at home in their room too (they only have to step outside). By them it
	-- comes at all, and by them it is measured. Never somebody in a Gate or out on an island
	function E.around(): { any }
		local out = {}
		for _, p in E0.cityPlayers() do
			if not (E0.away and E0.away(p)) then
				table.insert(out, p)
			end
		end
		return out
	end
	setmetatable(E, { __index = E0, __newindex = E0 })
	local rng = Random.new(os.time() % 100000 + 4177)
	local cityCfg = (S.Config and S.Config.hunterLive) or {}
	local over = type(cityCfg.monarch) == "table" and cityCfg.monarch or {}

	local I: any = {
		shared = shared, cfg = Config, lords = Lords, hooks = Hooks, Kit = Kit, Bag = Bag, L = L, E = E, rng = rng,
		serverNow = serverNow, ev = nil, last = nil,
		shift = 0, -- how far a test or the mod menu moved the clock
		auto = (if over.auto ~= nil then over.auto else Config.auto) and (cityCfg.arcs == nil or cityCfg.arcs.auto ~= false) and (type(cityCfg.events) ~= "table" or cityCfg.events.auto ~= false),
	}

	-- your own functions (Hunter/Invasion/Hooks.on): one that breaks says so once and never stops the event
	local hookBroke = {}
	function I.hook(name: string, ...)
		local f = Hooks.on and Hooks.on[name]
		if type(f) ~= "function" then
			return
		end
		local ok, err = pcall(f, ...)
		if not ok and not hookBroke[name] then
			hookBroke[name] = true
			warn("[Invasion] your function on." .. name .. " in Hooks.luau broke: " .. tostring(err))
		end
	end

	-- EVERY BLOW COUNTS (Config.level): how many of the crowd's own rank a Hunter of this rank is worth in this
	-- invasion; and what their blows are multiplied by, so that they are
	local Scaling = require(shared.Parent:WaitForChild("Scaling")) :: any
	local function might(rank: number): number
		local r = math.clamp(math.floor(rank), 1, 6)
		return Scaling.typicalUnit(r) * Scaling.OPEN.rate[r]
	end
	function I.worth(ev: any, rank: number): number
		local k = might(rank) / might(ev.crowd or ev.rank)
		return k ^ (if k > 1 then Config.level.above else Config.level.below)
	end
	function I.times(ev: any, rank: number): number
		return I.worth(ev, rank) * might(ev.crowd or ev.rank) / might(rank)
	end
	-- (put in front of whatever guard a monster of it has already: every blow in the game asks there)
	function I.level(ev: any, m: any)
		local before = m.guard
		m.guard = function(mm: any, amount: number, crit: boolean?, life: any): (number, boolean?)
			if life then
				ev.levels = ev.levels or {}
				local k = ev.levels[life]
				if not k then
					local ok, r = pcall(L.HW.playerRank, L.sim, life)
					k = I.times(ev, if ok and type(r) == "number" then math.max(1, r) else 1)
					ev.levels[life] = k
				end
				amount *= k
			end
			if before then
				return before(mm, amount, crit, life)
			end
			return amount, nil
		end
	end

	-- to the Hunters walking the city (or only to these)
	function I.tell(data: any, players: { any }?)
		for _, p in players or E.cityPlayers() do
			E.send(p, { monarch = data })
		end
	end
	-- THE LIGHT over the whole city while it is here (client/WorldLight eases to it; the lights themselves are
	-- in client/Invasion/SkyTear, one for each form of each Monarch). nil: back to the everyday
	function I.light(name: string?)
		pcall(function()
			local f = ReplicatedStorage:FindFirstChild("BitLevelingCity")
			local is = f and f:GetAttribute("LightStage_city")
			-- (a light somebody else put on is theirs to put out)
			if f and (name or (type(is) == "string" and string.sub(is, 1, 7) == "monarch")) then
				f:SetAttribute("LightStage_city", name)
			end
		end)
	end
	-- whoever is close enough to see the fight
	function I.near(ev: any, reach: number?): { any }
		return E.near(ev.home, reach or Config.reach)
	end

	local Tally = require(script:WaitForChild("Tally")) :: any
	local Waves = (require(script:WaitForChild("Waves")) :: any).install(I)
	local Ruin = (require(script:WaitForChild("Ruin")) :: any).install(I)
	local Smash = (require(script:WaitForChild("Smash")) :: any).install(I)
	I.Smash = Smash
	local Monarch = (require(script:WaitForChild("Monarch")) :: any).install(I)
	local Scene = (require(script:WaitForChild("Scene")) :: any).install(I)
	local Spoils = (require(script:WaitForChild("Spoils")) :: any).install(I)
	I.Tally, I.Waves, I.Ruin, I.Monarch, I.Scene, I.Spoils = Tally, Waves, Ruin, Monarch, Scene, Spoils

	-- ════════════════════════════ WHERE ════════════════════════════
	-- open ground a Monarch fits on, near the most Hunters, with buildings round it that can fall. Never
	-- where a Gate stands open.
	function I.place(want: Vector3?): any
		local spots = {}
		local folk = {}
		for _, p in E.cityPlayers() do
			local r = E.rootOf(p)
			if r then
				table.insert(folk, r.Position)
			end
		end
		-- (a wide crossing with houses on its corners is best: room to fight, a free look at the sky down four
		-- streets, and something that can fall. Then squares and parks)
		local list = {}
		for _, s in Map.sites or {} do
			if s.kind == "street" or s.kind == "plaza" or s.kind == "park" then
				-- (never lower than the pavement: its marks would lie under it)
				table.insert(list, { label = s.label, pos = Vector3.new(s.pos.X, math.max(s.pos.Y, 0.6), s.pos.Z), plus = if s.kind == "street" then 0 else 260 })
			end
		end
		if #list == 0 then
			list = E.landmarks()
		end
		for _, s in list do
			local clear = Map.openAt == nil or Map.openAt(s.pos, 18)
			for _, inc in L.incidents or {} do
				if Kit.flat(inc.pos, s.pos) < 105 then
					clear = false
				end
			end
			if clear then
				local far = 0
				for _, at in folk do
					far += math.min(1400, Kit.flat(at, s.pos))
				end
				local walls = #Ruin.near(s.pos, Config.ruins.reach)
				-- (near counts most; a place where nothing can fall is only used when there is no other)
				local score = far / math.max(1, #folk) + (s.plus or 0) + (if walls >= 3 then 0 else 900) + rng:NextNumber(0, 260) + (if I.lastPlace == s.label then 500 else 0)
					-- (and with the river a good way off: it charges, and people are thrown)
					+ (if I.Smash.dry(s.pos, 105) then 0 else 450)
				table.insert(spots, { label = s.label, pos = s.pos, score = score })
			end
		end
		table.sort(spots, function(a, b)
			return a.score < b.score
		end)
		if want then
			return { label = "the city", pos = want }
		end
		-- (what the plan doesn't know of, a roof, a station, a bridge: looked at where it stands. The first of the
		-- best eight that is free up to the knees of a giant)
		local best, least = nil, math.huge
		for i = 1, math.min(8, #spots) do
			local s = spots[i]
			local n = 0
			pcall(function()
				for _, part in workspace:GetPartBoundsInBox(CFrame.new(s.pos + Vector3.new(0, 19, 0)), Vector3.new(58, 26, 58)) do
					if part.Transparency < 0.9 and math.max(part.Size.X, part.Size.Y, part.Size.Z) > 5 then
						n += 1
					end
				end
			end)
			if n + i * 0.5 < least then
				best, least = s, n + i * 0.5
			end
			if n <= 4 then
				break
			end
		end
		return best or E.landmarks()[1]
	end

	-- ════════════════════════════ THE STATES ════════════════════════════
	local ENTER: { [string]: any } = {}
	local STEP: { [string]: any } = {}

	-- what a screen needs to know to be in the right part, whenever it comes in
	function I.snapshot(ev: any): any
		local lord = ev.lord
		local d: any = {
			id = ev.id, name = ev.phase, lord = lord.id, rank = ev.rank, at = Kit.v3t(ev.home), floor = ev.floorY,
			began = ev.phaseBegan, ends = ev.phaseBegan + ev.phaseLong, opened = ev.opened, label = ev.label,
			outcome = ev.outcome,
		}
		if ev.gates and (ev.phase == "warning" or ev.phase == "waves") then
			d.gates = {}
			for _, g in ev.gates do
				table.insert(d.gates, Kit.v3t(g.pos))
			end
		end
		if ev.phase == "waves" then
			d.left, d.of, d.wave, d.waves = ev.left, ev.of, ev.wave, #Config.waves
			-- (more than one rank in this street? The bar says once that every blow counts)
			local rank = nil
			for _, p in E.near(ev.home, Config.reach) do
				local r = E.rankOfPlayer(p)
				d.mixed = d.mixed or (rank ~= nil and rank ~= r) or nil
				rank = r
			end
		end
		if ev.hum then
			d.hp, d.max = math.max(0, math.floor(ev.hum.Health)), math.floor(ev.hum.MaxHealth)
			d.stage = ev.stage
			d.body = ev.model
		end
		return d
	end

	function I.go(ev: any, state: string)
		if ev.state ~= "running" then
			return
		end
		ev.phase = state
		ev.phaseBegan = serverNow()
		ev.phaseT0 = os.clock()
		ev.phaseLong = (ev.times and ev.times[state]) or Config.time[state] or 10
		ev.phaseEnds = ev.phaseT0 + ev.phaseLong
		local f = ENTER[state]
		if f then
			f(ev, ev.phaseT0)
		end
		-- (everybody who walks the city hears of it now; whoever comes later is told as they come: I.late)
		ev.heard = {}
		local snap = I.snapshot(ev)
		for _, p in E.cityPlayers() do
			ev.heard[p] = true
			E.send(p, { monarch = { state = snap } })
		end
		I.hook("state", state, ev)
	end

	-- whoever came into the city since: the whole state at once. Whoever left it is told again if they return
	function I.late(ev: any)
		local here = {}
		for _, p in E.cityPlayers() do
			here[p] = true
			if not ev.heard[p] then
				ev.heard[p] = true
				E.send(p, { monarch = { state = I.snapshot(ev), late = true } })
				if ev.phase == "scene" then
					Scene.late(ev, p)
				end
			end
		end
		for p in ev.heard do
			if not here[p] then
				ev.heard[p] = nil
				if p.Parent then
					E.send(p, { monarch = { off = true } })
				end
			end
		end
	end

	-- WARNING: the sky cracks open over the place. One warning, sixty seconds, a way to get there
	ENTER.warning = function(ev: any)
		ev.sub = string.format("%s, at %s", ev.lord.title, ev.label)
		ev.objective = "Something is coming out of the sky. Get there before it opens."
		Waves.plan(ev)
		I.light("monarch_" .. ev.lord.id)
		ev.bag:add(I.light)
		Npcs.addDanger("monarch", ev.home, 60)
		ev.bag:add(function()
			Npcs.removeDanger("monarch")
		end)
		pcall(Map.closeShops, "monarch", ev.home, 170)
		ev.bag:add(function()
			pcall(Map.openShops, "monarch")
		end)
		pcall(Npcs.react, ev.home, 260, Map.shelters, Map.waypoints)
		local ok, err = pcall(Smash.park, ev)
		if not ok then
			warn("[Invasion] the cars: " .. tostring(err))
		end
	end
	STEP.warning = function(ev: any, now: number)
		return if now >= ev.phaseEnds then "waves" else nil
	end

	-- WAVES: the Gates open and it rains monsters. Over when the last of them falls
	ENTER.waves = function(ev: any, now: number)
		ev.objective = "Beat everything that drops out of the sky."
		Waves.open(ev, now)
	end
	STEP.waves = function(ev: any, now: number)
		if Waves.step(ev, now) then
			return "hush"
		end
		if now >= ev.phaseEnds then
			-- (time is up. Somebody fought? Then what is left goes up in light and the Monarch comes anyway.
			-- Nobody did? Then it is no fight, and it leaves)
			Waves.close(ev)
			if ev.tally.total > 0 then
				return "hush"
			end
			ev.outcome = "over"
			return "ending"
		end
		return nil
	end

	-- HUSH: four quiet seconds
	ENTER.hush = function(ev: any)
		ev.objective = "Look up."
		Waves.close(ev)
	end
	STEP.hush = function(ev: any, now: number)
		return if now >= ev.phaseEnds then "arrival" else nil
	end

	-- ARRIVAL: it comes down, the street breaks, what stands near it falls
	ENTER.arrival = function(ev: any, now: number)
		ev.objective = string.format("%s is here.", ev.lord.name)
		Spoils.greet(ev)
		Monarch.arrive(ev, now)
	end
	STEP.arrival = function(ev: any, now: number)
		Monarch.falling(ev, now)
		return if now >= ev.phaseEnds then "stage1" else nil
	end

	-- STAGE 1: its first form, down to half
	ENTER.stage1 = function(ev: any, now: number)
		ev.objective = "Bring it to its knees. Get out of the marked ground."
		ev.stage = 1
		Monarch.wake(ev, now)
	end
	STEP.stage1 = function(ev: any, now: number)
		Monarch.step(ev, now)
		if Monarch.share(ev) <= Config.monarch.half then
			return "scene"
		end
		if now >= ev.phaseEnds then
			ev.outcome = "lost"
			return "ending"
		end
		return nil
	end

	-- THE SCENE: everybody, at the same moment. Nobody can be hurt and nothing moves on the server
	ENTER.scene = function(ev: any, now: number)
		ev.objective = ""
		Monarch.rest(ev)
		Scene.start(ev, now)
	end
	STEP.scene = function(ev: any, now: number)
		-- (the moment its second form breaks out, inside the scene: the light over the city turns, towers fall)
		if ev.scene and not ev.turned and serverNow() >= ev.scene.startsAt + Config.sceneTurn then
			ev.turned = true
			I.light("monarch2_" .. ev.lord.id)
			Ruin.fell(ev, ev.home, Config.ruins.second)
			pcall(Smash.behead, ev)
		end
		return if now >= ev.phaseEnds then "stage2" else nil
	end

	-- STAGE 2: what was under the armor
	ENTER.stage2 = function(ev: any, now: number)
		ev.objective = "Finish it."
		ev.stage = 2
		I.light("monarch2_" .. ev.lord.id)
		Monarch.second(ev)
		Monarch.wake(ev, now)
	end
	STEP.stage2 = function(ev: any, now: number)
		Monarch.step(ev, now)
		if Monarch.share(ev) <= 0 then
			ev.outcome = "won"
			return "ending"
		end
		if now >= ev.phaseEnds then
			ev.outcome = "lost"
			return "ending"
		end
		return nil
	end

	-- ENDING: it falls, or it leaves. The plate comes up, the sky heals, the buildings come back
	ENTER.ending = function(ev: any, now: number)
		ev.objective = ev.lord.says[if ev.outcome == "won" then "won" else "lost"]
		Waves.close(ev)
		I.light(nil)
		Monarch.over(ev, ev.outcome == "won", now)
		Spoils.pay(ev, ev.outcome or "over")
		ev.healAt = now + Config.heal
		ev.mendAt = now + Config.smash.mend.from
	end
	STEP.ending = function(ev: any, now: number)
		-- (a repair crew comes, and the street is put back piece by piece before the houses are)
		if ev.mendAt and now >= ev.mendAt then
			Smash.mend(ev, now)
		end
		-- (light runs up the walls of what fell, and there it stands: client/Invasion/RuinView)
		if ev.healAt and now >= ev.healAt then
			ev.healAt, ev.wholeAt = nil, now + 0.7
			Ruin.heal()
		elseif ev.wholeAt and now >= ev.wholeAt then
			ev.wholeAt, ev.mendAt = nil, nil
			Smash.restore()
			Ruin.restore()
		end
		if now >= ev.phaseEnds then
			E.finish(ev, ev.outcome or "over", ev.lord.says[if ev.outcome == "won" then "won" else "lost"])
		end
		return nil
	end

	-- ════════════════════════════ AS ONE OF THE CITY'S EVENTS ════════════════════════════
	local K: any = {}
	E.KINDS.monarch = K
	E.BIG.monarch = true

	function K.start(ev: any, opts: any)
		local lord = Lords.byId[opts.lord or ""] or Lords.at(I.now())
		local place = I.place(opts.at)
		if not place then
			error("nowhere for it to come down")
		end
		ev.bag = Bag.new()
		ev.lord, ev.home, ev.label, ev.at, ev.floorY = lord, place.pos, place.label, place.pos, place.pos.Y
		ev.title, ev.sub = "MONARCH INVASION", string.format("%s, at %s", lord.title, place.label)
		ev.noStartCine = true
		ev.quiet = true -- (its own screen warns, once: client/Invasion/Hud. The news still has the line)
		ev.times = opts.times
		ev.incident = ev.incident or E.ownIncident()
		ev.tally = Tally.new(I, ev)
		ev.opened = serverNow()
		ev.presence = Config.radius
		ev.stage = 0
		I.ev = ev
		I.lastPlace = place.label
		-- its own folder in the world: whatever the server builds for it stands in here
		local folder = Instance.new("Folder")
		folder.Name = "MonarchInvasion"
		folder.Parent = L.world or workspace
		ev.folder = ev.bag:add(folder)
		-- THE ONE WARNING (the city's own voice: once, only to whom it fits, never over a fight)
		ev.startText = string.format("The sky is breaking open over %s. In one minute %s, %s, comes down.", place.label, lord.name, lord.title)
		ev.tone = "danger"
		-- Whoever is indoors or out on an island gets one small line, by the city's own rules: never in a Gate or a
		-- fight, never twice. At home it comes in any case: they only have to open the door. In your life it is a
		-- line of the news, on the title nothing
		pcall(function()
			local home, others = {}, {}
			for p in L.walking or {} do
				if not E.inCity(p) then
					table.insert(others, p)
				end
			end
			for _, p in E.around() do
				home[p] = not E.inCity(p) or nil
			end
			local voice = S.HunterLive and S.HunterLive.voice
			if #others > 0 and voice then
				local line = { key = "monarch", title = "Monarch Invasion", text = string.format("%s comes down at %s in one minute. Go out into the street to be there.", lord.name, place.label), tone = "info", big = true, players = others }
				local told = voice.tell(line)
				for p in home do
					if not told[p] then
						voice.inside({ p }, line.text, line.tone, line.title, line.key)
					end
				end
			end
		end)
		I.go(ev, opts.phase or "warning")
	end

	function K.step(ev: any, now: number, dt: number)
		E.sweep(ev)
		I.late(ev)
		ev.at = if ev.root and not E.gone(ev.root) and ev.active then ev.root.Position else ev.home
		-- (a part that ends goes straight to the next one; a jump of the mod menu waits in ev.jump)
		local go = ev.jump
		ev.jump = nil
		if not go and STEP[ev.phase] then
			go = STEP[ev.phase](ev, now, dt)
		end
		if go and ev.state == "running" then
			I.go(ev, go)
		end
		if ev.state == "running" then
			I.pulse(ev, now)
		end
	end

	-- the counter and the bar: only when they changed, and never more often than they can be read
	function I.pulse(ev: any, now: number)
		if ev.phase == "waves" and ev.left ~= ev.sentLeft and now - (ev.leftAt or 0) >= 0.5 then
			ev.sentLeft, ev.leftAt = ev.left, now
			I.tell({ left = ev.left, of = ev.of, wave = ev.wave })
		end
		local hum = ev.hum
		if hum and (ev.phase == "stage1" or ev.phase == "stage2" or ev.phase == "ending") then
			local hp = math.max(0, math.floor(hum.Health))
			if ev.phase == "ending" and ev.outcome == "won" then
				hp = 0 -- (it has fallen: whatever its body says as it goes)
			end
			if (hp ~= ev.sentHp or hum.MaxHealth ~= ev.sentMax) and now - (ev.hpAt or 0) >= 0.2 then
				ev.sentHp, ev.sentMax, ev.hpAt = hp, hum.MaxHealth, now
				I.tell({ hp = hp, max = math.floor(hum.MaxHealth), stage = ev.stage })
			end
		end
	end

	-- every blow a Hunter lands on anything of it
	function K.hurt(ev: any, m: any, amount: number, player: any)
		ev.tally:dealt(player, amount, m == ev.proxy)
		if m == ev.proxy then
			Monarch.felt(ev, amount, player)
		end
	end

	-- A HEAL counts too: a Healer who never strikes a blow is as much a part of it as anybody (HunterLive/init,
	-- healPlayer; share: what the other one really got back of their Health)
	function I.healed(healer: any, other: any, share: number)
		local ev = I.ev
		if ev and ev.state == "running" and other and other.player and other.player ~= healer and share > 0 and other.root and Kit.flat(other.root.Position, ev.home) <= Config.reach then
			ev.tally:healed(healer, share)
		end
	end

	-- what the events' own small card says (client/LiveEvents)
	function K.view(ev: any, player: any, v: any)
		v.left = math.max(0, math.floor(ev.phaseEnds - os.clock()))
		v.phase = ev.phase
		v.lord = ev.lord.id
		if ev.phase == "waves" then
			v.progress = { have = ev.of - ev.left, need = ev.of, label = string.format("Wave %d of %d", ev.wave, #Config.waves) }
		end
		if ev.hum and ev.stage > 0 then
			v.boss = { name = ev.lord.name, title = ev.lord.title, hp = math.floor(math.max(0, ev.hum.Health)), maxHp = math.floor(ev.hum.MaxHealth), phase = ev.stage, phases = 2 }
		end
		v.top = ev.tally:top(5, player)
	end

	-- THE END, however it ended: won, lost, stopped by an admin, or a part of it broke
	function K.finish(ev: any, outcome: string)
		ev.active = false
		if ev.bag then
			ev.bag:empty()
		end
		pcall(Waves.close, ev)
		pcall(Monarch.gone, ev)
		pcall(Smash.restore)
		pcall(Ruin.restore)
		I.tell({ off = true, id = ev.id })
		I.last = { outcome = ev.outcome or outcome, lord = ev.lord and ev.lord.id, rank = ev.rank, at = os.clock(), left = if ev.bag then ev.bag:count() else 0 }
		I.ev = nil
		I.hook("state", "idle", ev)
	end

	-- ════════════════════════════ STARTING, JUMPING, STOPPING ════════════════════════════
	-- how strong it is: by the Hunters who walk the city (three or more: one rank above them)
	function I.rankFor(): number
		local list = E.around()
		return math.clamp(E.crowdRank(list) + (if #list >= Config.monarch.above then 1 else 0), 1, 6)
	end
	function I.start(opts: any?): any
		if I.ev then
			return nil
		end
		local o = opts or {}
		local ev = E.begin("monarch", { rank = o.rank or I.rankFor(), at = Vector3.zero, crowd = E.crowdRank(E.around()) }, o)
		return ev
	end
	-- (the mod menu and the plugin start any event through E.start: ours are asked for here. The menu shows
	-- what `said` says)
	do
		local start0 = E.start
		function E.start(kind: string, opts: any?): (any?, any?)
			if kind == "monarchNext" then
				local to = I.skip()
				return { said = if to then "The invasion goes on: " .. to .. "." else "No invasion is on, or this is its last part." }, nil
			elseif kind == "monarchEnd" then
				return { said = if I.stop("over") then "The invasion is over. Everything is back." else "No invasion is on." }, nil
			elseif kind == "monarch" or Lords.byId[kind] then
				if I.ev then
					return { said = "An invasion is already on. End it first." }, nil
				end
				local o = table.clone(opts or {})
				o.lord = if Lords.byId[kind] then kind else o.lord
				local ev = I.start(o)
				if ev then
					ev.said = string.format("%s is coming to %s. One minute.", ev.lord.name, ev.label)
				end
				return ev, nil
			end
			return start0(kind, opts)
		end
	end
	function I.jump(state: string): boolean
		local ev = I.ev
		if not ev or not table.find(Config.ORDER, state) then
			return false
		end
		-- (whatever the parts in between would have made is made first: the Monarch has to stand there)
		if state == "stage1" or state == "scene" or state == "stage2" or state == "ending" then
			Waves.close(ev)
			Monarch.ready(ev)
		end
		if state == "ending" then
			ev.outcome = ev.outcome or "won"
		end
		ev.jump = state
		return true
	end
	-- the next part, whatever this one is
	function I.skip(): string?
		local ev = I.ev
		local i = ev and table.find(Config.ORDER, ev.phase)
		local to = i and Config.ORDER[i + 1]
		if to and I.jump(to) then
			return to
		end
		return nil
	end
	function I.stop(outcome: string?): boolean
		local ev = I.ev
		if not ev then
			return false
		end
		E.finish(ev, outcome or "over", "The sky is closed again.")
		return true
	end

	-- WHOEVER GOES DOWN IN IT: the medics carry them out, and a few seconds later they stand at the edge of the
	-- fight again, whole. It is a hard fight that comes to everybody's own street, so it is never the end of a
	-- life. Each fall takes a little longer than the one before (Config.down).
	-- back(where): the game puts them there. True when this is ours to see to (server/HunterLive/init, Died)
	function I.down(player: any, model: any, back: (CFrame) -> ()): (boolean, number?)
		local ev = I.ev
		local okA, at = pcall(function()
			return model:GetPivot().Position
		end)
		if not ev or ev.state ~= "running" or not okA or Kit.flat(at, ev.home) > Config.reach then
			return false
		end
		ev.falls = ev.falls or {}
		local n = (ev.falls[player] or 0) + 1
		ev.falls[player] = n
		local wait = math.min(Config.down.most, Config.down.first + Config.down.more * (n - 1))
		I.tell({ down = { seconds = wait, n = n } }, { player })
		task.delay(wait, function()
			local out = Vector3.new(at.X - ev.home.X, 0, at.Z - ev.home.Z)
			local a = if out.Magnitude > 1 then math.atan2(out.Z, out.X) else rng:NextNumber(0, math.pi * 2)
			local okS, spot = pcall(Map.standSpot, ev.home, Config.down.edge, a, 4)
			local p = (if okS and typeof(spot) == "Vector3" then spot else ev.home) + Vector3.new(0, 4, 0)
			back(CFrame.lookAt(p, Vector3.new(ev.home.X, p.Y, ev.home.Z)))
		end)
		return true, wait
	end

	-- COME ALONG: one press on the warning brings a Hunter to the edge of it. Never out of a Gate or a fight
	local lastJoin = setmetatable({}, { __mode = "k" }) :: any
	function I.join(player: any): any
		local ev = I.ev
		if not ev or ev.phase == "ending" then
			return { ok = false, error = "The invasion is over." }
		end
		if not E.inCity(player) then
			return { ok = false, error = "Go out into the street first. Then press this." }
		end
		local why = L.busy and L.busy(player)
		if why then
			return { ok = false, error = why }
		end
		local now = os.clock()
		if now < (lastJoin[player] or 0) then
			return { ok = false, error = "Wait a moment." }
		end
		lastJoin[player] = now + 8
		local root = E.rootOf(player)
		if not root then
			return { ok = false, error = "Try again." }
		end
		local ch = player.Character
		local at = Map.standSpot(ev.home, 88, (player.UserId % 16) * math.pi / 8, 4) + Vector3.new(0, 4, 0)
		pcall(function()
			player:RequestStreamAroundAsync(at, 3)
		end)
		if player.Character ~= ch or I.ev ~= ev or not E.inCity(player) then
			return { ok = false, error = "Try again." }
		end
		ch:PivotTo(CFrame.lookAt(at, Vector3.new(ev.home.X, at.Y, ev.home.Z)))
		return { ok = true }
	end
	if S.handlers then
		S.handlers.hwInvasion = function(player: any, _session: any, a: any): any
			if type(a) ~= "table" then
				return { ok = false }
			end
			if a.mode == "join" then
				return I.join(player)
			end
			-- (for a board or a page: when it comes, and who)
			local at = I.dueAt or Config.nextAt(I.now())
			local lord = Lords.at(at)
			return { ok = true, on = I.ev ~= nil, inside = I.nextIn(), minute = Config.minute, lord = lord.id, name = lord.name, title = lord.title }
		end
	end

	-- ════════════════════════════ THE HOURLY CLOCK ════════════════════════════
	-- (Roblox's own world clock: seconds since 1970, the same on every server)
	function I.now(): number
		return serverNow() + I.shift
	end
	I.dueAt = Config.nextAt(I.now())
	function I.nextIn(): number
		return math.max(0, I.dueAt - I.now())
	end
	-- nothing else that is big starts by itself shortly before it, so it never comes on top of something
	do
		local wait0, free0, street0 = E.bigWait, E.bigFree, E.streetWait
		local function soon(within: number): number
			if not I.auto or I.ev then
				return 0
			end
			local left = I.nextIn()
			return if left < within then left + 60 else 0
		end
		function E.bigWait(now: number): number
			return math.max(wait0(now), soon(Config.hush))
		end
		function E.bigFree(now: number): boolean
			return free0(now) and soon(Config.hush) <= 0
		end
		function E.streetWait(now: number): number
			return math.max(street0(now), soon(Config.streetHush))
		end
		-- how long a Gate about to break holds on: nobody can be at two of these at once (HunterLive/init asks)
		function E.breakWait(): number
			if I.ev then
				return 45
			end
			return soon(Config.breakHush)
		end
		-- (is something else big still going on? what the invasion itself asks)
		function I.taken(now: number): boolean
			for _, ev in E.list do
				if ev.state == "running" and (ev.director or E.BIG[ev.kind]) then
					return true
				end
			end
			local isles = L.arcs and L.arcs.islands
			return isles ~= nil and isles.hush ~= nil and isles.hush() > 0
		end
	end
	function I.step(now: number)
		if not I.auto or I.ev then
			return
		end
		local t = I.now()
		if t < I.dueAt then
			return
		end
		-- (nobody walks the city, or something big still runs: a few minutes' patience, then next hour)
		if t - I.dueAt > Config.late then
			I.dueAt = Config.nextAt(t)
			return
		end
		if #E.around() == 0 or I.taken(now) then
			return
		end
		local at = I.dueAt
		I.dueAt = Config.nextAt(t)
		E.bigTake(now, "monarch")
		I.start({ lord = Lords.at(at).id })
	end

	-- (the server closes in the middle of one: the buildings and the light go back first)
	pcall(function()
		game:BindToClose(function()
			if I.ev then
				I.stop("over")
			end
		end)
	end)
	return I
end

return Invasion
