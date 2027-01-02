--[[
	AN ISLAND ARC PLAYED AS A STORY (BitLeveling, server; beside IslandOps). The operation is IslandOps',
	its hardness IslandHard's; this gives it four acts, people with a name, choices with a price and one
	filmed moment an act. The words and places are data: Games/BitLeveling/IslandStory. An island without
	a story there plays as it always did (every function here then does nothing).

	  1 THE CROSSING   whoever says yes to the boats stands on her deck for a minute: the people aboard say
	                   what they know, the island comes out of the haze (film), and the crew chooses where to
	                   land: two boards, a voice each, the most votes. Everybody chosen: she lands at once
	  2 THE TIDE       what is done first is saved, what is lost or left goes. At its height the storm comes
	                   and the tide goes out (film)
	  3 THE WINGS      dusk (film), and somebody from the boat is held in the glass on the way down
	  4 THE QUEEN      whoever was saved does something in her fight; the end is told by who lived

	A FILM (client/SaltwindFilm through client/Cinematics) is shown to everyone on the island together. While
	it runs nobody can be hurt and nothing of the swarm moves or can be hurt, and no clock of the operation runs.

		Acts.install(ctx) -> A        ctx: what IslandOps shares
		A.open()                      the boats leave: her deck, her people
		A.berth(player, spot, look)   where a boat puts somebody down: on deck during the ride
		A.sail(now) -> number?        a second of the ride: how long until she lands (nil: there is no ride)
		A.land(now)                   ashore, at the place the crew chose
		A.begin(stage)                a stage of the operation begins
		A.hush(now, dt) -> bool       a film runs: the operation's clocks stand still
		A.film(id, more?) -> bool     show one of the films
		A.fight(now, fight)           a step of the last fight: whoever was saved does their part (IslandLast)
		A.finish(outcome) -> text?, seconds?   the end: the news's sentence, and how long its film takes
		A.sofar() -> string           what happened until now, for whoever lands late
		A.clear()                     everything of this module is gone
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Acts = {}

local V = Vector3.new

local function rgb(c: any): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

function Acts.install(c: any): any
	local L, R, run, ops, def = c.L, c.R, c.run, c.ops, c.def
	local Kit, E, tools = c.Kit, c.E, c.tools
	local S, Npcs = L.S, L.Npcs
	local near, ashore, alive = c.near, c.ashore, c.alive
	local Story = require((_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("IslandStory")) :: any
	local T = Story.ARC[run.arc]
	local A: any = { story = T, act = 0, who = {}, saved = {}, gone = {}, filmed = {}, chose = {}, count = {}, things = {}, folk = {}, crowd = {}, bonus = {} }
	if not T then
		-- (no story written for this island: nothing here has anything to say)
		return setmetatable({
			act = 0, bonus = {}, sky = false,
			below = function(): boolean
				return false
			end,
			berth = function(_: any, spot: Vector3, look: Vector3): (Vector3, Vector3)
				return spot, look
			end,
		}, {
			__index = function()
				return function(): any
					return nil
				end
			end,
		})
	end
	local Talk = require(script.Parent:WaitForChild("NpcTalk")) :: any
	local Looks = require((_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("Looks")) :: any

	local function tell(p: any, d: any)
		tools.tell(p, d)
	end
	local function kill(x: any)
		pcall(function()
			x:Destroy()
		end)
	end
	local function part(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material, o: any?): BasePart
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored, p.CanTouch = true, false
		p.CanCollide, p.CanQuery = o ~= nil and o.solid == true, o ~= nil and o.solid == true
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		if o and o.shape then
			p.Shape = o.shape
		end
		p.Size, p.CFrame, p.Color, p.Material = size, cf, color, mat
		p.Transparency = o and o.clear or 0
		p.Parent = parent
		if o and o.light then
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Brightness, l.Parent = color, o.light, 1.4, p
		end
		return p
	end

	-- ── the people ──────────────────────────────────────────────────────────────
	-- somebody with a name stands at a place (moved there if they already stand somewhere)
	local function stand(id: string, at: Vector3, look: Vector3, ground: number?): any
		local w = A.who[id]
		if w and w.r.model.Parent then
			pcall(function()
				w.r.model.PrimaryPart.CFrame = CFrame.lookAt(at + V(0, 3, 0), V(look.X, at.Y + 3, look.Z))
			end)
			Npcs.plant(w.r, look, ground or at.Y)
			w.at, w.look = at, look
			return w
		end
		local d = T.cast[id]
		local look1 = Looks.forPerson("isle:" .. run.arc .. ":" .. id, d.look, { civilian = true, overrides = d.look })
		local ok, r = pcall(Npcs.responder, "civilian", at, look, look1)
		if not ok or not r then
			return nil
		end
		r.model.Name = d.name
		r.hum.DisplayName = d.name
		pcall(function()
			r.model:SetAttribute("IsleCast", id)
			r.hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
			r.hum.NameDisplayDistance = 40
			if d.small then
				r.model:ScaleTo(d.small)
			end
		end)
		Npcs.plant(r, look, ground or at.Y)
		w = { id = id, def = d, r = r, at = at, look = look, said = 0 }
		A.who[id] = w
		return w
	end
	local function leave(id: string)
		local w = A.who[id]
		if w then
			A.who[id] = nil
			if w.thing then
				w.thing.used = true
				kill(w.thing.part)
			end
			pcall(Npcs.removeResponder, w.r)
		end
	end
	-- a line over their head; they turn to the nearest player for it, and back afterwards
	local function speak(id: string, line: string, to: Vector3?, seconds: number?): boolean
		if id == "radio" then
			return A.set ~= nil and Talk.bubble(A.set, line, seconds)
		end
		local w = A.who[id]
		if not w or not w.r.model.Parent then
			return false
		end
		if not Talk.bubble(w.r.model, line, seconds) then
			return false
		end
		if to and (V(to.X, w.at.Y, to.Z) - w.at).Magnitude > 1.5 then
			Npcs.plant(w.r, to, w.at.Y)
			w.turn = (w.turn or 0) + 1
			local mine = w.turn
			task.delay((seconds or (1.9 + #line * 0.04)) + 1.2, function()
				if A.who[id] == w and w.turn == mine then
					Npcs.plant(w.r, w.look, w.at.Y)
				end
			end)
		end
		return true
	end
	A.speak, A.stand, A.leave = speak, stand, leave
	-- the act's own light (A.sky: what it is now, for whatever puts its own light over it for a while: the ash on Jeju)
	local function light(stage: string?)
		A.sky = stage
		R.light(run.arc, stage)
	end
	A.light = light
	local function closest(pos: Vector3, r: number): Vector3?
		local best, d = nil, r
		for _, p in ashore() do
			local root = Kit.rootOf(p)
			local q = root and (root.Position - pos).Magnitude
			if q and q < d then
				best, d = root.Position, q
			end
		end
		return best
	end
	-- a word with somebody: their own lines, one after the other (no notice, no window)
	local function talkTo(id: string, lines: { string })
		local w = A.who[id]
		if not w then
			return
		end
		w.lines, w.next = lines, 1
		if w.thing and not w.thing.used then
			w.thing.at = w.at + V(0, 3, 0)
			pcall(function()
				w.thing.part.CFrame = CFrame.new(w.at + V(0, 3, 0))
			end)
			return
		end
		w.thing = c.thing({
			name = "Talk", at = w.at + V(0, 3, 0), size = V(2, 5, 2), clear = 1, verb = "Talk", object = w.def.name, hold = 0.15, reach = 8,
			on = function(player, _t)
				local root = Kit.rootOf(player)
				if speak(id, w.lines[w.next], root and root.Position) then
					w.next = w.next % #w.lines + 1
					return true
				end
				return false
			end,
		})
		table.insert(A.things, w.thing)
	end
	A.talkTo = talkTo

	-- (act one, THE CROSSING below: what it is, and the boat while there is one)
	local ride, landing = T.ride, T.landing
	local boat: any = nil

	-- ── the films ───────────────────────────────────────────────────────────────
	-- everyone on the island sees it together. Nobody is hurt while it runs, nothing of the swarm moves or
	-- can be hurt (IslandHard's guard asks run.hushUntil), and A.hush holds the operation's own clocks
	function A.film(id: string, more: any?): boolean
		local F = T.films and T.films[id]
		local who = if ops.crew then ops.crew() else ashore()
		if not F or #who == 0 then
			return false
		end
		local now = os.clock()
		local long = if F.long then F.seconds else math.min(F.seconds, Story.FILM_MOST)
		run.hushUntil = now + long
		for _, p in who do
			local w = L.walking[p]
			if w then
				w.invulnUntil = math.max(w.invulnUntil or 0, now + long + 1.5)
			end
		end
		for _, g in ops.groups do
			for _, m in g.list or {} do
				m.busyUntil = math.max(m.busyUntil or 0, now + long + 0.6)
				m.cool = math.max(m.cool or 0, now + long + 1.2)
				pcall(function()
					m.hum:MoveTo(m.model.PrimaryPart.Position)
				end)
			end
		end
		local d: any = {
			kind = "islandFilm", film = id, story = run.arc, island = def.route, title = F.title, sub = F.sub, kicker = F.kicker, rank = math.clamp(run.rank or 6, 1, 6), hold = long,
			origin = { run.origin.X, run.origin.Y, run.origin.Z },
		}
		for k, v in more or {} do
			d[k] = v
		end
		run.watching = nil
		if F.long then
			d.long = true
			run.watching = { film = id, seen = {} }
		end
		A.filmed[id] = (A.filmed[id] or 0) + 1
		-- (who has never been here sees the great film in its place, and stands on the rock it ends on: IslandDay.film)
		local fresh = {}
		if run.rock and id == "crossing" and boat then
			local others = {}
			for _, p in who do
				table.insert(if R.day.born(p, run.arc) then others else fresh, p)
			end
			who = others
			boat.fresh = {}
			for _, p in fresh do
				boat.fresh[p] = true
			end
			local great = table.clone(d)
			great.great = true
			E.cine(fresh, great)
		end
		E.cine(who, d)
		return true
	end
	-- the film is over for them: on the rock, not on the boat. The boat comes in behind them
	function A.fromRock(player: any)
		local rock = run.rock
		if not rock or not boat or boat.landed or not boat.fresh or not boat.fresh[player] then
			return
		end
		boat.fresh[player] = nil
		R.day.bear(player, run.arc)
		local at = run.origin + rock.Position
		R.lead(player, at, at + rock.LookVector * 40)
		boat.stood = boat.stood or {}
		boat.stood[player] = true
		local w = L.walking[player]
		if w then
			w.invulnUntil = os.clock() + 5
		end
		Kit.notice(L, player, { key = "island:rock", level = "fight", title = ride.stood[1], text = ride.stood[2], tone = "good", ends = workspace:GetServerTimeNow() + 8 })
	end
	-- (a long one ends sooner when everybody here is through with it: it is shorter on a weak device)
	function A.seen(player: any, film: string)
		if film == "kettle:on" or film == "kettle:off" then
			A.bellows.watch(player, film == "kettle:on") -- (one of Old Bellows' films begins or ends on this screen)
			return
		end
		local w = run.watching
		if not w or w.film ~= film or not A.filming() then
			return
		end
		w.seen[player] = true
		A.fromRock(player)
		for _, p in ashore() do
			if not w.seen[p] then
				return
			end
		end
		run.watching = nil
		run.hushUntil = math.min(run.hushUntil, os.clock() + 0.3)
	end
	function A.filming(now: number?): boolean
		return (run.hushUntil or 0) > (now or os.clock())
	end
	function A.hush(now: number, dt: number): boolean
		if not A.filming(now) then
			A.tide.step(now)
			A.grey.step(now)
			A.wings.step(now)
			A.sixth.step(now)
			A.drum.step(now)
			A.blow.step(now)
			if ops.camp and ops.camp.lost and not A.fled then
				-- (the camp is overrun: whoever stood there is down at the boats now)
				A.fled = true
				A.disperse()
			end
			return false
		end
		if A.tide.hold then
			A.tide.hold(dt)
		end
		A.grey.hold(dt)
		A.wings.hold(dt)
		A.sixth.hold(dt)
		A.lava.hold(dt)
		A.drum.hold(dt)
		A.blow.hold(dt)
		A.bellows.hold(dt)
		-- (the clocks of the stage, the camp and the two calls wait for it)
		local ev = ops.ev
		if ev.stageAt then
			ev.stageAt += dt
		end
		if ops.camp and ops.camp.next then
			ops.camp.next += dt
		end
		local X = ops.hard
		if X then
			if X.nextCall then
				X.nextCall += dt
			end
			if X.call then
				X.call.untilT += dt
			end
		end
		if ev.data and ev.data.waveAt then
			ev.data.waveAt += dt
		end
		return true
	end

	-- ── ACT ONE: THE CROSSING ─────────────────────────────────────────────────────
	-- the boat lies still in the fairway, south of the island: the water runs past her (client/SaltwindFilm
	-- gives her the wake), so nobody slides on her deck. The people in the water drift by for the same reason
	local FIRST = ride and ride.choice[1].id -- (where people wait: what a draw means, and who is left behind otherwise)
	local function builder(name: string): (any, Model)
		local Land = require(script.Parent:WaitForChild("IslandLand")) :: any
		local B = Land.builder(run.root, run.origin)
		return B, B.group(name)
	end
	local function deck(x: number, z: number, up: number?): Vector3
		return boat.hull:PointToWorldSpace(V(x, ride.deck + (up or 0), z))
	end
	function A.riding(): boolean
		return boat ~= nil and not boat.landed
	end
	function A.boat(): any -- (tests)
		return boat
	end
	local function count(id: string): number
		local n = 0
		for p, v in boat.votes do
			n += if v == id and p.Parent then 1 else 0
		end
		return n
	end
	-- where to land: a card with the two places on it, for everybody aboard, once each (client/WorkBoards)
	local function ask(p: any, left: number)
		if boat.asked[p] or boat.votes[p] then
			return
		end
		boat.asked[p] = true
		local of = {}
		for k, o in ipairs(ride.choice) do
			of[k] = { id = o.id, name = o.name, line = (string.gsub(o.board, "^.-\n", "")) }
		end
		tell(p, { arcPick = { title = ride.choice.ask, of = of, left = left } })
	end
	function A.vote(player: any, id: string): boolean
		if not A.riding() or boat.votes[player] == id then
			return false
		end
		boat.votes[player] = id
		return true
	end
	-- (the same from a screen: only one of the two places, and only from somebody who is here)
	function A.pick(player: any, id: string): boolean
		if not A.riding() or not table.find(ashore(), player) then
			return false
		end
		for _, o in ipairs(ride.choice) do
			if o.id == id then
				return A.vote(player, id) or boat.votes[player] == id
			end
		end
		return false
	end
	function A.open()
		-- (a run that is called ashore within seconds, by hand or in a test, has no ride)
		if not ride or (run.call and run.call < 20) then
			return
		end
		local Boat = require((_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("IslandBoat")) :: any
		local B, model = builder("RideBoat")
		local at = CFrame.new(ride.at[1], ride.at[2], ride.at[3])
		boat = { hull = CFrame.new(run.origin) * at, model = model, votes = {}, asked = {}, n = 0, adrift = {}, fires = {}, came = {}, said = 0 }
		Boat.build(B, at, { hull = if ride.hull then rgb(ride.hull) else Color3.fromRGB(58, 104, 150), trim = if ride.trim then rgb(ride.trim) else Color3.fromRGB(240, 238, 230), name = ride.boat, sign = L.Map.signText, deck = ride.deck })
		-- (what a relief boat carries: stores lashed down by the rail, a lamp, a radio on the wheelhouse's wall)
		local wood = Color3.fromRGB(170, 132, 88)
		local function here(x: number, z: number, up: number): Vector3
			return at:PointToWorldSpace(V(x, ride.deck + up, z))
		end
		for _, q in if ride.boxes then {} else { { -7.2, 3.6, 3.2, 0.1 }, { -7.2, 3.4, 2.4, 0.3, 3.2 }, { 7.4, -2.6, 3, 0.2 } } do
			B.put("Crate", here(q[1], q[2], q[3] / 2 + (q[5] or 0)), V(q[3], q[3], q[3]), wood, Enum.Material.WoodPlanks, true, CFrame.Angles(0, q[4], 0), { role = "crate" })
		end
		if not ride.boxes then
			B.put("Barrel", here(7.6, -6.2, 1.9), V(2.8, 3.8, 2.8), Color3.fromRGB(120, 92, 70), Enum.Material.WoodPlanks, true, nil, { role = "barrel" })
		end
		-- (what the fires are about: white boxes with a cross on them. Whoever is in one of them pushes its lid up)
		boat.boxes = {}
		for k, q in ipairs(ride.boxes or {}) do
			local stands = boat.hull * CFrame.new(q[1], ride.deck, q[2]) * CFrame.Angles(0, q[4], 0)
			local m, lid = Boat.box(model, stands, q[3], ride.boxes.ice)
			boat.boxes[k] = { model = m, lid = lid, at = stands.Position, who = q.who, size = q[3] }
		end
		local rx = CFrame.new(deck(ride.radio[1], ride.radio[2], 3.6))
		local set = Instance.new("Model")
		set.Name = "DeckRadio"
		local box = part(set, "Head", V(2.2, 1.5, 1.1), rx, Color3.fromRGB(66, 74, 84), Enum.Material.Metal)
		part(set, "Shelf", V(2.6, 0.3, 1.5), rx * CFrame.new(0, -0.9, 0), wood, Enum.Material.WoodPlanks)
		part(set, "Dial", V(0.7, 0.7, 0.2), rx * CFrame.new(0.5, 0.1, -0.56), Color3.fromRGB(129, 233, 225), Enum.Material.Neon, { light = 8 })
		set.PrimaryPart = box
		set.Parent = model
		A.set = set
		-- (where to land is asked on the screen, once she is under way: A.ask. There are no boards on deck any more)
		-- who sails with you
		for _, q in ride.people do
			local w = stand(q[1], deck(q[2][1], q[2][2]), deck(q[3][1], q[3][2]))
			if w and ride.talk[q[1]] then
				talkTo(q[1], ride.talk[q[1]])
			end
		end
		boat.hands = {}
		for _, q in ride.crew do
			local ok, r = pcall(Npcs.responder, q[1], deck(q[2][1], q[2][2]), deck(q[3][1], q[3][2]))
			if ok and r then
				Npcs.plant(r, deck(q[3][1], q[3][2]), deck(0, 0).Y)
				r.model.Name = "Relief Hunter"
				table.insert(boat.hands, r)
			end
		end
		run.deck = deck(0, 1, 3.2)
		if run.keep then
			run.keep(model)
		end
		light("crossing")
	end
	-- where a boat puts somebody down: on deck while she sails; afterwards where the others are
	function A.berth(player: any, spot: Vector3, look: Vector3): (Vector3, Vector3)
		local u = player.UserId
		pcall(function()
			run.root:SetAttribute("Origin", run.origin)
		end)
		task.delay(3, function()
			if player.Parent and R.run == run then
				tell(player, { fx = "isle", state = true })
			end
		end)
		local spread = V((u % 5 - 2) * 3, 0, (u % 3) * 3)
		if A.riding() then
			boat.n += 1
			local q = ride.berths[(boat.n - 1) % #ride.berths + 1]
			boat.berth = boat.berth or {}
			boat.berth[u] = q
			tell(player, { fx = "isle", sea = true, arc = run.arc, boat = { boat.hull.Position.X, boat.hull.Position.Y, boat.hull.Position.Z } })
			return deck(q[1], q[2], 3.2), deck(q[1] * 0.4, q[2] - 60, 3.2)
		elseif ops.stage == 1 and A.landed and A.early(os.clock()) then
			local at, to = A.shore()
			return at + spread, to
		elseif ops.stage == 2 and not ops.camp.lost then
			return run.camp + V(0, 4, 0) + spread, run.entry
		elseif ops.stage >= 3 and ops.front then
			return ops.front + spread * 0.7, ops.ev.at
		end
		return spot, look
	end
	local function aboard(p: any): boolean
		local root = Kit.rootOf(p)
		if not root then
			return false
		end
		local at = boat.hull:PointToObjectSpace(root.Position)
		return math.abs(at.X) < 16 and math.abs(at.Z) < 44 and at.Y > ride.deck - 1
	end

	-- the people in the water. The server says where each is every second; between those the clients move
	-- them by the same sum (the raft's own attributes: client/SaltwindFilm)
	local D = ride and ride.adrift or {}
	local function driftAt(f: any, t: number): Vector3
		local z = D.from + D.speed * (t - f.def[1])
		return boat.hull:PointToWorldSpace(V(f.def[2] * D.out, 4.3, z))
	end
	local function toDeck(f: any)
		local q = f.def[4]
		local at = deck(q[1], q[2])
		kill(f.raft)
		if f.r.model.Parent and A.riding() then
			f.r.model.PrimaryPart.CFrame = CFrame.new(at + V(0, 3, 0))
			Npcs.plant(f.r, deck(0, q[2] - 8), at.Y)
			Talk.bubble(f.r.model, f.def[3], 5.5)
		end
	end
	local function floater(def1: any, t: number)
		local f: any = { def = def1, state = "adrift" }
		table.insert(boat.adrift, f)
		local at = driftAt(f, t)
		local ok, r = pcall(Npcs.responder, "civilian", at, boat.hull.Position)
		if not ok or not r then
			f.state = "passed"
			return
		end
		f.r = r
		local raft = Instance.new("Model")
		raft.Name = "Adrift"
		local cf = CFrame.lookAt(at, V(boat.hull.Position.X, at.Y, at.Z))
		local wood = Color3.fromRGB(150, 116, 80)
		local base = part(raft, "RaftPlank", V(5.4, 0.5, 1.5), cf * CFrame.new(0, 0.1, -1.7) * CFrame.Angles(0, 0.08, 0.03), wood, Enum.Material.WoodPlanks)
		part(raft, "RaftPlank", V(5.8, 0.5, 1.4), cf * CFrame.new(0.3, 0, -3.2) * CFrame.Angles(0, -0.06, -0.03), wood:Lerp(Color3.new(0, 0, 0), 0.14), Enum.Material.WoodPlanks)
		part(raft, "RaftKeg", V(3, 1.9, 1.9), cf * CFrame.new(-2.4, 0.3, -2.5) * CFrame.Angles(0, 0.2, 0), Color3.fromRGB(196, 92, 60), Enum.Material.Metal, { shape = Enum.PartType.Cylinder })
		raft.PrimaryPart = base
		local who = Instance.new("ObjectValue")
		who.Name, who.Value, who.Parent = "Rider", r.model, raft
		f.off = base.CFrame:ToObjectSpace(cf * CFrame.new(0, -0.7, 0))
		pcall(function()
			r.model.PrimaryPart.Anchored = true
			r.model.PrimaryPart.CFrame = base.CFrame * f.off
			raft:SetAttribute("DriftFrom", base.CFrame.Position)
			raft:SetAttribute("DriftBy", V(0, 0, D.speed))
			raft:SetAttribute("DriftAt", workspace:GetServerTimeNow())
			r.model:SetAttribute("StreetRig", true)
		end)
		f.raft, f.base = raft, base.CFrame
		f.t = t
		f.thing = c.thing({
			name = "Ring", at = at, size = V(4, 4, 4), clear = 1, verb = D.verb, object = D.object, hold = D.hold, reach = D.reach,
			on = function(player, th)
				if f.state ~= "adrift" then
					return false
				end
				f.state, th.used = "saved", true
				th.prompt.Enabled = false
				A.count.water = (A.count.water or 0) + 1
				A.saved.water = true
				c.points(player, 1.5)
				for _, p in ashore() do
					tell(p, { fx = "isle", ring = { from = player.UserId, raft = raft } })
				end
				task.delay(1.5, function()
					toDeck(f)
				end)
				return true
			end,
		})
		f.thing.part.Parent = raft
		raft.Parent = boat.model
		table.insert(A.things, f.thing)
	end
	local function stepWater(t: number)
		for k = 1, #D do
			if t >= D[k][1] and not boat.adrift[k] then
				floater(D[k], t)
			end
		end
		for _, f in boat.adrift do
			if f.state == "adrift" then
				local at = driftAt(f, t)
				f.thing.at = at
				pcall(function()
					f.raft:PivotTo(f.base + V(0, 0, D.speed * (t - f.t)))
					f.r.model.PrimaryPart.CFrame = f.raft.PrimaryPart.CFrame * f.off
				end)
				if D.from + D.speed * (t - f.def[1]) > D.to then
					-- (astern now: the boat behind has seen them. They live, but not aboard with you)
					f.state, f.thing.used = "passed", true
					kill(f.raft)
					pcall(Npcs.removeResponder, f.r)
				end
			end
		end
	end
	-- STONES OUT OF THE SKY: each is seen coming, and burns where it falls until somebody puts it out. What burns too
	-- long has eaten what stood there (fires.keep: what is saved when none of them did)
	local FD = ride and ride.fires or {}
	local function stepFires(t: number)
		for k = 1, #FD do
			if t >= FD[k][1] and not boat.fires[k] then
				local at = deck(FD[k][2], FD[k][3])
				boat.fires[k] = { at = at, state = "falls", t = FD[k][1] }
				for _, p in ashore() do
					tell(p, { fx = "isle", stone = { at = { at.X, at.Y, at.Z }, fly = FD.fly, n = k } })
				end
			end
		end
		for _, f in boat.fires do
			if f.state == "falls" and t >= f.t + FD.fly then
				f.state, f.t = "burns", t
				f.thing = c.thing({
					name = "HouseFire", at = f.at + V(0, 1.4, 0), size = V(3.4, 2.8, 3.4), color = Color3.fromRGB(255, 130, 50), clear = 0.2, light = 26, float = true, verb = FD.verb, object = FD.object, hold = FD.hold, reach = FD.reach,
					on = function(player, th)
						if f.state ~= "burns" then
							return false
						end
						f.state, th.used = "out", true
						kill(th.part)
						A.count.deck = (A.count.deck or 0) + 1
						c.points(player, 1.5)
						for _, p in ashore() do
							tell(p, { fx = "isle", hiss = { f.at.X, f.at.Y, f.at.Z } })
						end
						return true
					end,
				})
				table.insert(A.things, f.thing)
			elseif f.state == "burns" and t > f.t + FD.last then
				f.state, f.thing.used = "burnt", true
				kill(f.thing.part)
				-- (the box that stood next to it is coal now)
				local best, most = nil, 7
				for _, b in boat.boxes do
					local far = Kit.flat(b.at, f.at)
					if not b.burnt and far < most then
						best, most = b, far
					end
				end
				if best then
					best.burnt = true
					for _, q in best.model:GetChildren() do
						if q.Name == "BoxCross" then
							kill(q)
						elseif q:IsA("BasePart") then
							q.Color = q.Color:Lerp(Color3.fromRGB(38, 34, 34), 0.86)
						end
					end
				end
			end
		end
		-- (the last of them is out, or has gone out by itself: whose boxes they were says what is left)
		if #FD > 0 and not boat.judged and #boat.fires == #FD then
			local over = true
			for _, f in boat.fires do
				over = over and (f.state == "out" or f.state == "burnt")
			end
			if over then
				boat.judged = true
				A.judge()
				local line = FD.said and (if A.saved[FD.keep] then FD.said.kept else FD.said.lost)
				if line then
					local w = A.who[line[1]]
					speak(line[1], line[2], if w then closest(w.at, 30) else nil, 5)
				end
			end
		end
	end
	-- (what the fires were about: decided when the last of them is out, or when she lands)
	function A.judge()
		if FD.keep and not A.saved[FD.keep] and not A.gone[FD.keep] then
			local whole = true
			for _, f in boat.fires do
				whole = whole and f.state == "out"
			end
			if whole then
				A.saved[FD.keep] = true
			else
				A.gone[FD.keep] = true
			end
		end
	end
	-- somebody who wasn't on deck when she sailed
	local function stepLater(t: number)
		for k, q in ride.later or {} do
			if t >= q[1] and not boat.came[k] then
				boat.came[k] = true
				for _, b in boat.boxes do
					if b.who == q[2] then
						-- (the lid slides off to one side)
						b.lid.CFrame = b.lid.CFrame * CFrame.new(-b.size * 0.42, -0.25, 0) * CFrame.Angles(0, 0, 0.5)
					end
				end
				local w = stand(q[2], deck(q[3][1], q[3][2]), deck(q[4][1], q[4][2]))
				if w and ride.talk[q[2]] then
					talkTo(q[2], ride.talk[q[2]])
				end
			end
		end
	end
	local function waterClear(): boolean
		for k = 1, #D do
			if not boat.adrift[k] or boat.adrift[k].state == "adrift" then
				return false
			end
		end
		for k = 1, #FD do
			local f = boat.fires[k]
			if not f or f.state == "falls" or f.state == "burns" then
				return false
			end
		end
		return true
	end

	function A.sail(now: number): number?
		if not A.riding() then
			return nil
		end
		local here = ashore()
		if #here == 0 and not boat.t then
			return nil
		end
		boat.t = boat.t or now
		if A.filming(now) then
			boat.t += now - (boat.last or now)
			boat.last = now
			return ride.seconds - (now - boat.t)
		end
		boat.last = now
		-- (over the side: the deckhand has you back aboard before you're wet)
		local onRock = 0
		for _, p in here do
			if boat.fresh and boat.fresh[p] then
				A.fromRock(p) -- (a screen that never said it was through)
			end
			if boat.stood and boat.stood[p] then
				onRock += 1
			elseif not aboard(p) then
				local q = boat.berth and boat.berth[p.UserId] or ride.berths[1]
				R.lead(p, deck(q[1], q[2], 3.2), deck(q[1], q[2] - 60, 3.2))
			end
		end
		local t = now - boat.t
		if t >= 2 then
			for _, p in here do
				if not (boat.fresh and boat.fresh[p]) then
					ask(p, math.max(5, ride.seconds - t))
				end
			end
		end
		stepWater(t)
		stepFires(t)
		stepLater(t)
		-- everybody has chosen and nobody is left in the water: no more waiting (the island is still seen first)
		local chosen = #here > 0
		for _, p in here do
			chosen = chosen and (boat.votes[p] ~= nil or boat.stood ~= nil and boat.stood[p] == true)
		end
		if chosen and waterClear() and not A.filmed.crossing and t < ride.film then
			t = ride.film
			boat.t = now - t
		end
		if t >= ride.film and not A.filmed.crossing then
			A.filmed.crossing = 0
			if A.film("crossing", { boat = { boat.hull.Position.X, boat.hull.Position.Y, boat.hull.Position.Z } }) then
				return ride.seconds - t
			end
		end
		-- (what the film showed is there now: the white morning is over)
		if ride.after and A.filmed.crossing and not boat.risen then
			boat.risen = true
			light(ride.after)
		end
		if chosen and A.filmed.crossing and (#FD == 0 or waterClear() or onRock == #here) and t < ride.seconds - 5 then
			boat.t = now - (ride.seconds - 5)
			t = ride.seconds - 5
			-- (the one thing they have to know before they set foot there)
			if boat.said < #ride.lines - 1 then
				local line = ride.lines[#ride.lines - 1]
				speak(line[2], line[3], nil, 5)
			end
			boat.said = #ride.lines
		end
		local line = ride.lines[boat.said + 1]
		while line and t >= line[1] do
			boat.said += 1
			-- (what there was no time for stays unsaid)
			if t - line[1] < 4 then
				local w = A.who[line[2]]
				speak(line[2], line[3], if w then closest(w.at, 30) else nil, math.max(3.6, 1.6 + #line[3] * 0.05))
			end
			line = ride.lines[boat.said + 1]
		end
		return ride.seconds - t
	end
	-- (the mod menu's NEXT PART, on the boat: she lands now)
	function A.skip()
		if A.riding() then
			boat.t = -1e9
			A.filmed.crossing = A.filmed.crossing or 0
			boat.said = #ride.lines
		end
	end
	-- the crew's word (the most votes; a draw is the pier's: somebody waits there)
	local function choice(): (any, boolean)
		local best, most = nil, 0
		for k, o in ride.choice do
			if type(k) == "number" and (count(o.id) > most or count(o.id) == most and most > 0 and k == 1) then
				best, most = o, count(o.id)
			end
		end
		return best or ride.choice[1], most > 0
	end
	-- where she put them ashore, and which way they look
	function A.shore(): (Vector3, Vector3)
		local q = landing[A.landed]
		if q and q.spot then
			return run.at(q.spot[1], q.spot[2], 4, q.spot.y), run.at(q.look[1], q.look[2], 4)
		end
		return run.entry, run.camp
	end
	function A.land(now: number)
		if not A.riding() then
			return
		end
		local o, said = choice()
		boat.landed = true
		for _, p in ashore() do
			tell(p, { arcPick = false })
		end
		A.judge()
		A.landed, A.landedAt = o.id, now
		A.chose.landing = o.id
		local line = if said then o.said else ride.choice.none
		speak(line[1], line[2])
		run.deck = nil
		light("landing")
		local spot, look = A.shore()
		local old = boat
		for _, p in ashore() do
			if old.stood and old.stood[p] then
				continue -- (they are there already)
			end
			tell(p, { fx = "isle", curtain = 1.7, line = o.line, title = o.name })
			task.delay(0.6, function()
				if R.run == run and not run.over then
					R.lead(p, spot + V((p.UserId % 5 - 2) * 3, 0, (p.UserId % 3) * 3), look)
				end
			end)
		end
		A.meet()
		-- (she is behind you now; her people go ashore)
		task.delay(1.4, function()
			for _, r in old.hands do
				pcall(Npcs.removeResponder, r)
			end
			for _, f in old.adrift do
				if f.r then
					pcall(Npcs.removeResponder, f.r)
				end
			end
			kill(old.model)
			A.set = nil
			if R.run == run and not run.over then
				A.ashore()
			end
		end)
	end
	-- who stands where she lands. The pier: four people. The cape: one old man, and on the pier only what they left
	function A.meet()
		local q = landing[A.landed]
		local ground = q.y or 5
		for k, f in q.folk do
			local at = run.at(f[1], f[2], 0, ground)
			local face = run.at(q.boat[1], q.boat[2], 0, ground)
			local r = nil
			if q.cast then
				local w = stand(q.cast, at, face, ground)
				r = w and w.r
			else
				local ok, made = pcall(Npcs.responder, "civilian", at, face)
				r = ok and made or nil
				if r then
					pcall(function()
						if f.small then
							r.model:ScaleTo(0.78)
						end
					end)
					Npcs.plant(r, face, at.Y)
				end
			end
			if not r then
				continue
			end
			local one: any = { r = r, at = at, first = k == 1 }
			one.thing = c.thing({
				name = "Waiting", at = at + V(0, 3, 0), size = V(3, 5, 3), clear = 1, verb = landing.verb, object = q.object, hold = landing.hold, reach = 9,
				on = function(player, th)
					th.used = true
					th.prompt.Enabled = false
					one.gone = true
					if q.cast then
						A.saved[q.cast] = true
					else
						A.count[A.landed] = (A.count[A.landed] or 0) + 1
						A.saved[A.landed] = true
					end
					c.points(player, 1.5)
					pcall(function()
						r.model.PrimaryPart.Anchored = false
						r.hum.WalkSpeed = 15
						r.hum:MoveTo(run.at(q.boat[1], q.boat[2], 0, ground))
					end)
					task.delay(6, function()
						if q.cast then
							leave(q.cast)
						else
							pcall(Npcs.removeResponder, r)
						end
					end)
					return true
				end,
			})
			table.insert(A.things, one.thing)
			table.insert(A.folk, one)
		end
		if q.heart then
			-- (what somebody here has already carried out into the open)
			ops.stoneMoved(q.heart.name, run.at(q.heart.at[1], q.heart.at[2], 0, ground))
		end
		if A.landed ~= FIRST then
			-- (they saw her turn: nobody is there when the crew comes by)
			local at = run.at(landing.left[1], landing.left[2], 0, 5)
			local m = Instance.new("Model")
			m.Name = "LeftBehind"
			part(m, "Suitcase", V(3.4, 1.2, 2.2), CFrame.new(at + V(0, 0.6, 0)) * CFrame.Angles(0, 0.7, 0), Color3.fromRGB(128, 82, 58), Enum.Material.Fabric)
			part(m, "SuitcaseGrip", V(1.1, 0.3, 0.3), CFrame.new(at + V(0, 1.3, 0)) * CFrame.Angles(0, 0.7, 0), Color3.fromRGB(70, 48, 40), Enum.Material.Fabric)
			part(m, "HandLamp", V(1.4, 1, 1), CFrame.new(at + V(3.4, 0.7, 1.2)) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(255, 206, 120), Enum.Material.Neon, { light = 14, shape = Enum.PartType.Cylinder })
			m.Parent = run.root
			table.insert(A.things, { part = m })
			A.gone[FIRST] = true
			-- (and a rowing boat on the sand, for the old man)
			local B, cove = builder("CapeBoat")
			pcall(function()
				require(script.Parent:WaitForChild("IslandProps")).rowboat(B, V(q.boat[1] + 4, 1.4, q.boat[2]), 0.3, Color3.fromRGB(86, 128, 150), 0.06)
			end)
			table.insert(A.things, { part = cove })
		end
	end
	-- (somebody goes back to where they stand in this act)
	function A.back(id: string)
		local q = T.places and T.places[id]
		if q and A.who[id] and not (ops.camp and ops.camp.lost) then
			stand(id, run.at(q.at[1], q.at[2], 0, q.at.y), run.at(q.look[1], q.look[2], 0))
			talkTo(id, q.back or q.say)
		end
	end
	-- where the others stand from now on: the doctor in the camp, Tilda at its radio, the captain by her boat;
	-- Miss Maud is gone up the hill before anybody can stop her
	function A.ashore()
		for _, id in ride.gone do
			leave(id)
		end
		for id, q in T.places or {} do
			if A.who[id] then
				stand(id, run.at(q.at[1], q.at[2], 0, q.at.y), run.at(q.look[1], q.look[2], 0))
				talkTo(id, if q.lost and FD.keep and A.gone[FD.keep] then q.lost else q.say)
			end
		end
		local one = A.folk[1]
		if one and one.r.model.Parent and not one.gone then
			Talk.bubble(one.r.model, landing[A.landed].cheer, 5)
		end
	end
	-- (the first wave waits until there is somebody to meet it: from the cape that is a long walk)
	function A.early(now: number): boolean
		if not A.landedAt then
			return false
		end
		local q = landing[A.landed]
		if now - A.landedAt >= q.wait then
			return false
		end
		return not (q.near and #near(run.camp, q.near) > 0)
	end
	-- (where the village had to wait for the crew, one house more is on fire)
	function A.blaze(): { any }
		local q = A.landed and landing[A.landed]
		return q and q.blaze or {}
	end
	-- (the swarm saw where the boat went: more of it at once, fewer of it later)
	function A.extra(wave: number): number
		local q = A.landed and landing[A.landed]
		return q and q.extra and q.extra[wave] or 0
	end
	local function waiting(): number
		local n = 0
		for _, one in A.folk do
			n += if one.gone then 0 else 1
		end
		return n
	end

	-- ── ACT TWO: the bay runs dry (IslandTide) ──
	local Tide = require(script.Parent:WaitForChild("IslandTide")) :: any
	local help = {
		tell = tell, kill = kill, builder = builder, pod = Tide.pod,
		everyone = function(d: any)
			for _, p in ashore() do
				tell(p, d)
			end
		end,
		v3 = function(p: Vector3): { number }
			return { p.X, p.Y, p.Z }
		end,
		-- (both say what to do next: in a fight they're the fight's own line, client/Notices "how")
		note = function(text: string)
			for _, p in ashore() do
				pcall(S.pushTo, p, { toast = text, toastHow = true })
			end
		end,
	}
	help.toast = function(player: any, text: string)
		pcall(S.pushTo, player, { toast = text, toastHow = true })
	end
	A.tide = Tide.install(c, A, help)
	-- (on Jeju: nobody sees further than their own lamp)
	A.grey = (require(script.Parent:WaitForChild("IslandGrey")) :: any).install(c, A, help)
	-- (on Kettlehorn: the ground's own rules, from the first step ashore)
	A.lava = (require(script.Parent:WaitForChild("IslandLava")) :: any).install(c, A, help)
	A.kin = (require(script.Parent:WaitForChild("LavaKinWays")) :: any).install(c, A, help)
	-- ── ACT THREE: the wind on the stair, and Miss Maud in the glass (IslandWings) ──
	A.wings = (require(script.Parent:WaitForChild("IslandWings")) :: any).install(c, A, help)
	-- ── ACT FOUR: her fight with everybody who was saved, and the end (IslandLast) ──
	-- (on Jeju: a stone grandfather who never had a heart, and fire on the stair)
	A.sixth = (require(script.Parent:WaitForChild("IslandSixth")) :: any).install(c, A, help)
	A.last = (require(script.Parent:WaitForChild("IslandLast")) :: any).install(c, A, help)
	-- (on Kettlehorn: the drummer in the drowned town, the climb through the eruption, and the one who breathes)
	A.drum = (require(script.Parent:WaitForChild("IslandDrum")) :: any).install(c, A, help)
	A.blow = (require(script.Parent:WaitForChild("IslandBlow")) :: any).install(c, A, help)
	A.bellows = (require(script.Parent:WaitForChild("IslandBellows")) :: any).install(c, A, help)
	A.fight, A.finish, A.home = A.last.fight, A.last.finish, A.last.home
	-- (the stair is clear: is there still something to be decided down there?)
	function A.below(now: number): boolean
		return A.wings.below(now) or A.sixth.below(now)
	end
	-- (the tasks are done: is there still something going on that the climb has to wait for?)
	function A.waits(now: number): boolean
		return A.drum.waits(now)
	end

	-- ── a task done, a task lost ──
	-- the island shows it: the cape light turns or stays dark, the school's bell rings or lies in the grass
	-- (client/SaltwindWorld reads the island's own Lamp and Bell), and who is safe stands in the camp
	local function shows(id: string, safe: boolean)
		pcall(function()
			if id == "light" then
				run.root:SetAttribute("Lamp", if safe then "lit" else "dark")
			elseif id == "bell" then
				run.root:SetAttribute("Bell", if safe then "rings" else "fallen")
				local town = run.root:FindFirstChild("Town")
				local bell = town and town:FindFirstChild("Bell", true)
				if bell and not safe then
					local at = bell.CFrame.Position
					local x, z = at.X - run.origin.X + 11, at.Z - run.origin.Z + 6
					bell.CFrame = CFrame.new(run.origin + V(x, run.land.floor(x, z) + bell.Size.Y * 0.34, z)) * CFrame.Angles(1.9, 0.6, 0)
				end
			end
		end)
		local camp = safe and T.camp and T.camp[id]
		if not camp or ops.camp and ops.camp.lost then
			return
		end
		for _, q in camp.who do
			stand(q[1], run.at(q[2][1], q[2][2], 0), run.at(q[3][1], q[3][2], 0))
			talkTo(q[1], { q[4] })
		end
		for _, q in camp.more or {} do
			local at = run.at(q[1], q[2], 0)
			local ok, r = pcall(Npcs.responder, "civilian", at, run.camp)
			if ok and r then
				pcall(function()
					if camp.small then
						r.model:ScaleTo(0.78)
					end
					r.model:SetAttribute("Doing", if camp.small then "sit" else "warm")
				end)
				Npcs.plant(r, run.camp, at.Y)
				table.insert(A.crowd, r)
			end
		end
	end
	A.shows = shows
	function A.disperse()
		-- (whoever is down in the hall by now isn't in the camp)
		local below = A.act == 4 and T.last and T.last.hall or {}
		for id in T.camp or {} do
			for _, q in T.camp[id].who do
				if not below[q[1]] then
					leave(q[1])
				end
			end
		end
		for id, q in T.places or {} do
			if not q.at.y and not below[id] then -- (the captain stays by her boat)
				leave(id)
			end
		end
		for _, r in A.crowd do
			pcall(Npcs.removeResponder, r)
		end
		A.crowd = {}
	end
	local function keepOf(goal: string): any
		for _, k in T.keep do
			if k.goal == goal then
				return k
			end
		end
		return nil
	end
	function A.done(g: any)
		local k = keepOf(g.def.id)
		if k and not A.saved[k.id] then
			A.saved[k.id] = true
			shows(k.id, true)
		end
	end
	-- (the mod menu: as if a crew had saved everybody there is to save, for somebody who starts at the end)
	function A.saveAll()
		for _, k in T.keep do
			if not k.loss then
				A.saved[k.id], A.gone[k.id] = true, nil
				if k.of then
					A.count[k.id] = k.of
				end
			end
		end
	end
	function A.lost(g: any)
		local k = keepOf(g.def.id)
		if k and not A.gone[k.id] and not A.saved[k.id] then
			A.gone[k.id] = true
			shows(k.id, false)
		end
	end

	-- something to see on yourself for each act (once for a record, like the island's mantle: IslandOps, pay)
	-- (after: said that many seconds later; it is theirs at once)
	function A.pay(act: number, after: number?)
		local g = T.pay and T.pay[act]
		if not g or not (L.sim.pack.gear and L.sim.pack.gear[g.wear]) then
			return
		end
		for _, p in ashore() do
			local session, life = S.sessions[p], c.lifeOf(p)
			local data = session and session.profile and session.profile.Data
			if life and life.alive and data then
				data.islandWear = type(data.islandWear) == "table" and data.islandWear or {}
				local key = run.arc .. "_" .. act
				if not data.islandWear[key] then
					local ok, got = pcall(function()
						return L.sim:giveGear(life, g.wear, {})
					end)
					if ok and got then
						data.islandWear[key] = true
						local say = if g.needs and not A.saved[g.needs] then g.other else g.say
						if after then
							Kit.grant(L, p, { log = say }, nil)
							task.delay(after, function()
								if p.Parent then
									Kit.grant(L, p, {}, say)
								end
							end)
						else
							Kit.grant(L, p, { log = say }, say)
						end
					end
				end
			end
		end
	end

	-- ── the stages ──
	function A.begin(id: string)
		if id == "landing" then
			A.act = 1
		elseif id == "island" then
			-- THE LANDING HELD: the end of act one. Whoever was not helped aboard is gone
			A.act = 2
			for _, one in A.folk do
				if not one.gone then
					one.thing.used = true
					kill(one.thing.part)
					if landing[A.landed].cast then
						A.gone[landing[A.landed].cast] = true
						leave(landing[A.landed].cast)
					else
						pcall(Npcs.removeResponder, one.r)
					end
				end
			end
			A.folk = {}
			if A.landed and not A.saved[FIRST] then
				A.gone[FIRST] = true
			end
			A.pay(1)
		elseif id == "nest" then
			A.act = 3
			A.drum.over()
			A.pay(2)
		elseif id == "queen" then
			-- down in the hall: whatever nobody went to is gone
			A.act = 4
			A.wings.over()
			A.sixth.over()
			A.drum.over()
			A.blow.over()
			A.pay(3)
			for _, g in ops.goals do
				if g.state ~= "done" then
					A.lost(g)
				end
			end
			A.last.begin()
		end
	end

	-- ── what the HUD says, and whoever comes late ──
	function A.view(player: any, v: any): boolean
		if A.riding() then
			local t = if boat.t then os.clock() - boat.t else 0
			local inWater, marks, names = false, {}, {}
			for _, f in boat.adrift do
				if f.state == "adrift" then
					inWater = true
					table.insert(marks, Kit.v3t(f.thing.at))
					table.insert(names, "In the water")
				end
			end
			local burns = false
			for _, f in boat.fires do
				if f.state == "burns" or f.state == "falls" then
					burns = true
					table.insert(marks, Kit.v3t(f.at))
					table.insert(names, "Fire")
				end
			end
			if burns then
				v.marks, v.markNames = marks, names
				v.objective = string.format("Fire on deck! Put it out, before the boxes burn (%d of %d).", A.count.deck or 0, #FD)
			elseif inWater then
				v.marks, v.markNames = marks, names
				v.objective = string.format("People in the water! Throw them a ring from the rail (%d of %d).", A.count.water or 0, #D)
			elseif not A.filmed.crossing and not boat.votes[player] then
				v.objective = "The crossing. Choose where to land. Talk to the people on deck."
			elseif boat.votes[player] then
				local said = {}
				for k, o in ride.choice do
					if type(k) == "number" then
						table.insert(said, string.format("%s %d", o.name, count(o.id)))
					end
				end
				v.objective = string.format("%s. You land in %d s.", table.concat(said, ", "), math.max(1, math.ceil(ride.seconds - t)))
			else
				v.objective = string.format("%s Choose where to land. %d s left.", ride.choice.short, math.max(1, math.ceil(ride.seconds - t)))
			end
			return true
		elseif ops.stage == 1 and waiting() > 0 then
			local q = landing[A.landed]
			v.objective = string.format("%s%s. Then up to the camp.", q.ask, if #A.folk > 1 then string.format(" (%d of %d)", #A.folk - waiting(), #A.folk) else "")
			local marks, names = {}, {}
			for _, one in A.folk do
				if not one.gone then
					table.insert(marks, Kit.v3t(one.at))
					table.insert(names, q.object)
				end
			end
			v.marks, v.markNames = marks, names
			return true
		end
		A.lava.view(player, v)
		if A.last.view(player, v) or A.bellows.view(player, v) or A.drum.view(player, v) or A.blow.view(player, v) or A.wings.view(player, v) or A.sixth.view(player, v) then
			return true
		end
		return A.grey.view(player, v) or A.tide.view(player, v)
	end
	-- (in the end's own order: "Min's class", "3 of 4 from the pier")
	local function names(set: any): { string }
		local out = {}
		for _, k in T.keep do
			if set[k.id] then
				table.insert(out, if k.of and set == A.saved then string.format("%d of %d %s", A.count[k.id] or 0, k.of, k.name) elseif k.of then "the people " .. k.name else k.name)
			end
		end
		return out
	end
	A.names = names
	function A.sofar(): string?
		if A.riding() then
			return ride.choice.aboard
		end
		local safe, gone = names(A.saved), names(A.gone)
		local bits = {}
		if A.landed then
			table.insert(bits, landing[A.landed].told)
		end
		if #safe > 0 then
			table.insert(bits, "Safe: " .. table.concat(safe, ", ") .. ".")
		end
		if #gone > 0 then
			table.insert(bits, "Lost: " .. table.concat(gone, ", ") .. ".")
		end
		return if #bits > 0 then table.concat(bits, " ") else nil
	end

	function A.clear()
		run.deck = nil
		run.hushUntil = nil
		if boat then
			for _, r in boat.hands or {} do
				pcall(Npcs.removeResponder, r)
			end
			for _, f in boat.adrift do
				if f.r then
					pcall(Npcs.removeResponder, f.r)
				end
			end
			kill(boat.model)
			boat.landed = true
		end
		A.set = nil
		A.tide.clear()
		A.grey.clear()
		A.wings.clear()
		A.sixth.clear()
		A.lava.clear()
		A.kin.clear()
		A.drum.clear()
		A.blow.clear()
		A.bellows.clear()
		A.last.clear()
		for id in table.clone(A.who) do
			leave(id)
		end
		for _, r in A.crowd do
			pcall(Npcs.removeResponder, r)
		end
		A.crowd = {}
		for _, one in A.folk do
			pcall(Npcs.removeResponder, one.r)
		end
		A.folk = {}
		for _, t in A.things do
			kill(t.part)
		end
		A.things = {}
	end
	return A
end

return Acts
