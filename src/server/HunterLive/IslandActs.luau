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
		A.film(id, more?) -> bool     show one of the four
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
	local Story = require(ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("IslandStory")) :: any
	local T = Story.ARC[run.arc]
	local A: any = { story = T, act = 0, who = {}, saved = {}, gone = {}, filmed = {}, chose = {}, things = {}, folk = {} }
	if not T then
		-- (no story written for this island: nothing here has anything to say)
		return setmetatable({
			act = 0,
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
	local Looks = require(ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("Looks")) :: any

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

	-- ── the films ───────────────────────────────────────────────────────────────
	-- everyone on the island sees it together. Nobody is hurt while it runs, nothing of the swarm moves or
	-- can be hurt (IslandHard's guard asks run.hushUntil), and A.hush holds the operation's own clocks
	function A.film(id: string, more: any?): boolean
		local F = T.films and T.films[id]
		local who = ashore()
		if not F or #who == 0 then
			return false
		end
		local now = os.clock()
		local long = math.min(F.seconds, Story.FILM_MOST)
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
			kind = "islandFilm", film = id, island = def.route, title = F.title, sub = F.sub, kicker = F.kicker, rank = math.clamp(run.rank or 6, 1, 6), hold = long,
			origin = { run.origin.X, run.origin.Y, run.origin.Z },
		}
		for k, v in more or {} do
			d[k] = v
		end
		A.filmed[id] = (A.filmed[id] or 0) + 1
		E.cine(who, d)
		return true
	end
	function A.filming(now: number?): boolean
		return (run.hushUntil or 0) > (now or os.clock())
	end
	function A.hush(now: number, dt: number): boolean
		if not A.filming(now) then
			return false
		end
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
	-- gives her the wake), so nobody slides on her deck
	local ride = T.ride
	local boat: any = nil
	local function deck(x: number, z: number, up: number?): Vector3
		return boat.hull:PointToWorldSpace(V(x, ride.deck + (up or 0), z))
	end
	function A.riding(): boolean
		return boat ~= nil and not boat.landed
	end
	local function count(id: string): number
		local n = 0
		for p, v in boat.votes do
			n += if v == id and p.Parent then 1 else 0
		end
		return n
	end
	local function boards()
		for _, o in boat.boards do
			local n = count(o.def.id)
			Kit.boardText(o.post, if n > 0 then string.gsub(o.def.board, "\n", string.format("  •  %d\n", n), 1) else o.def.board)
		end
	end
	function A.vote(player: any, id: string): boolean
		if not A.riding() or boat.votes[player] == id then
			return false
		end
		boat.votes[player] = id
		boards()
		return true
	end
	function A.open()
		-- (a run that is called ashore within seconds, by hand or in a test, has no ride)
		if not ride or (run.call and run.call < 20) then
			return
		end
		local Land = require(script.Parent:WaitForChild("IslandLand")) :: any
		local Regions = require(script.Parent:WaitForChild("SaltwindRegions")) :: any
		local B = Land.builder(run.root, run.origin)
		local model = B.group("RideBoat")
		local at = CFrame.new(ride.at[1], ride.at[2], ride.at[3])
		boat = { hull = CFrame.new(run.origin) * at, model = model, votes = {}, boards = {}, n = 0 }
		Regions.ship(B, at, { hull = Color3.fromRGB(58, 104, 150), trim = Color3.fromRGB(240, 238, 230), name = ride.boat, sign = L.Map.signText, bare = true })
		-- (what a relief boat carries: stores lashed down, a stretcher, a lamp)
		local wood = Color3.fromRGB(170, 132, 88)
		for k, q in { { -7.2, 3.4, 3.4, 0.1 }, { -7.4, 0.2, 2.8, -0.16 }, { 7.3, 0.8, 3, 0.2 } } do
			part(model, "ReliefCrate", V(q[3], q[3], q[3]), CFrame.new(deck(q[1], q[2], q[3] / 2)) * CFrame.Angles(0, q[4], 0), wood:Lerp(Color3.new(0, 0, 0), k * 0.05), Enum.Material.WoodPlanks, { solid = true })
		end
		part(model, "ReliefTop", V(3.5, 0.5, 3.5), CFrame.new(deck(-7.2, 3.4, 3.6)) * CFrame.Angles(0, 0.1, 0), Color3.fromRGB(214, 64, 56), Enum.Material.Fabric)
		-- (the radio, on the wall by the wheelhouse's door: Min's voice comes out of it)
		local rx = CFrame.new(deck(ride.radio[1], ride.radio[2], 3.6))
		local set = Instance.new("Model")
		set.Name = "DeckRadio"
		local box = part(set, "Head", V(2.2, 1.5, 1.1), rx, Color3.fromRGB(66, 74, 84), Enum.Material.Metal)
		part(set, "Shelf", V(2.6, 0.3, 1.5), rx * CFrame.new(0, -0.9, 0), wood, Enum.Material.WoodPlanks)
		part(set, "Dial", V(0.7, 0.7, 0.2), rx * CFrame.new(0.5, 0.1, -0.56), Color3.fromRGB(129, 233, 225), Enum.Material.Neon, { light = 8 })
		set.PrimaryPart = box
		set.Parent = model
		A.set = set
		-- the two boards at the bow: the island stands between them
		for k, o in ride.choice do
			if type(k) ~= "number" then
				continue
			end
			local side = if o.at[1] < 0 then -1 else 1
			local post = Kit.board(model, {
				name = "LandBoard", at = CFrame.new(deck(o.at[1], o.at[2], 3.4)) * CFrame.Angles(0, math.pi - side * 0.3, 0), size = V(5.6, 3.4, 0.4), fixed = true, text = o.board, color = rgb(o.color),
				action = o.verb, object = string.sub(ride.choice.ask, 1, 1) .. string.lower(string.sub(ride.choice.ask, 2)), hold = 0.35, reach = 9,
				onUse = function(player)
					A.vote(player, o.id)
				end,
			})
			part(model, "BoardLeg", V(0.4, 2.4, 0.4), CFrame.new(deck(o.at[1], o.at[2], 0.9)), wood, Enum.Material.Wood)
			table.insert(boat.boards, { def = o, post = post })
		end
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
		pcall(function()
			model:SetAttribute("Sailing", true)
		end)
		run.deck = deck(0, 1, 3.2)
		-- the people on the pier: they are there whoever comes
		if T.landing and T.landing.folk then
			for k, q in T.landing.folk do
				local at1 = run.at(q[1], q[2], 0, 5)
				local ok, r = pcall(Npcs.responder, "civilian", at1, run.entry + V(0, 0, 40))
				if ok and r then
					Npcs.plant(r, run.entry + V((k - 2) * 4, 0, 60), at1.Y)
					table.insert(A.folk, r)
				end
			end
		end
	end
	function A.berth(player: any, spot: Vector3, look: Vector3): (Vector3, Vector3)
		if not A.riding() then
			return spot, look
		end
		boat.n += 1
		local q = ride.berths[(boat.n - 1) % #ride.berths + 1]
		boat.berth = boat.berth or {}
		boat.berth[player.UserId] = q
		return deck(q[1], q[2], 3.2), deck(q[1] * 0.4, q[2] - 60, 3.2)
	end
	local function aboard(p: any): boolean
		local root = Kit.rootOf(p)
		if not root then
			return false
		end
		local at = boat.hull:PointToObjectSpace(root.Position)
		return math.abs(at.X) < 16 and math.abs(at.Z) < 44 and at.Y > ride.deck - 1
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
		for _, p in here do
			if not aboard(p) then
				local q = boat.berth and boat.berth[p.UserId] or ride.berths[1]
				R.lead(p, deck(q[1], q[2], 3.2), deck(q[1], q[2] - 60, 3.2))
			end
		end
		local t = now - boat.t
		-- everybody has chosen: no more waiting (the island is still seen first)
		local chosen = #here > 0
		for _, p in here do
			chosen = chosen and boat.votes[p] ~= nil
		end
		if chosen and t >= ride.least and not boat.quick then
			boat.quick = true
			if A.filmed.crossing then
				t = math.max(t, ride.seconds - 3)
			else
				t = math.max(t, ride.film)
			end
			boat.t = now - t
		elseif boat.quick and A.filmed.crossing and t < ride.seconds - 3 then
			t = ride.seconds - 3
			boat.t = now - t
		end
		if t >= ride.film and not A.filmed.crossing then
			A.filmed.crossing = 0
			local seen = {}
			for id, w in A.who do
				table.insert(seen, id)
			end
			if A.film("crossing", { cast = seen }) then
				return ride.seconds - t
			end
		end
		boat.said = boat.said or 0
		local line = ride.lines[boat.said + 1]
		while line and t >= line[1] do
			boat.said += 1
			-- (what there was no time for stays unsaid)
			if t - line[1] < 4 and not boat.quick then
				local w = A.who[line[2]]
				speak(line[2], line[3], if w then closest(w.at, 30) else nil, math.max(3.6, 1.6 + #line[3] * 0.05))
			end
			line = ride.lines[boat.said + 1]
		end
		return ride.seconds - t
	end
	-- the crew's word (the most votes; a draw is the pier's: somebody waits there)
	local function choice(): any
		local best, most = nil, 0
		for k, o in ride.choice do
			if type(k) == "number" and count(o.id) > most then
				best, most = o, count(o.id)
			end
		end
		return best or ride.choice[1], most > 0
	end
	function A.land(now: number)
		if not A.riding() then
			return
		end
		local o, said = choice()
		boat.landed = true
		A.landed, A.landedAt = o.id, now
		A.chose.landing = o.id
		local line = if said then o.said else ride.choice.none
		speak(line[1], line[2])
		run.deck = nil
		local spot, look = run.entry, run.camp
		local cape = T.landing[o.id].spot
		if cape then
			spot = run.at(cape[1], cape[2], 4, cape.y)
			look = run.at(T.landing[o.id].look[1], T.landing[o.id].look[2], 4)
		end
		local old = boat
		for _, p in ashore() do
			tell(p, { fx = "isle", curtain = 1.7, line = o.line, title = o.name })
			task.delay(0.6, function()
				if R.run == run and not run.over then
					R.lead(p, spot + V((p.UserId % 5 - 2) * 3, 0, (p.UserId % 3) * 3), look)
				end
			end)
		end
		-- (she is behind you now; her people go ashore)
		task.delay(1.4, function()
			for _, r in old.hands do
				pcall(Npcs.removeResponder, r)
			end
			kill(old.model)
			A.set = nil
			if R.run == run and not run.over then
				A.ashore()
			end
		end)
	end
	-- where they stand from now on: the doctor in the camp, Tilda at its radio, the captain by her boat;
	-- Miss Maud is gone up the hill before anybody can stop her
	function A.ashore()
		if boat then
			leave("maud")
		end
		local P = T.places
		for id, q in P or {} do
			if A.who[id] then
				stand(id, run.at(q[1], q[2], 0, q.y), run.at(q[3], q[4], 0))
				talkTo(id, q.say)
			end
		end
		local folk = A.folk
		if A.landed == "pier" then
			if folk[1] then
				Talk.bubble(folk[1].model, T.landing.cheer)
			end
		elseif A.landed then
			-- (they saw her turn: nobody is there when the crew comes by)
			for _, r in folk do
				pcall(Npcs.removeResponder, r)
			end
			A.folk = {}
			A.gone.pier = true
			local q = T.landing.left
			local at = run.at(q[1], q[2], 0, 5)
			local m = Instance.new("Model")
			m.Name = "LeftBehind"
			part(m, "Suitcase", V(3.4, 1.2, 2.2), CFrame.new(at + V(0, 0.6, 0)) * CFrame.Angles(0, 0.7, 0), Color3.fromRGB(128, 82, 58), Enum.Material.Fabric)
			part(m, "SuitcaseGrip", V(1.1, 0.3, 0.3), CFrame.new(at + V(0, 1.3, 0)) * CFrame.Angles(0, 0.7, 0), Color3.fromRGB(70, 48, 40), Enum.Material.Fabric)
			part(m, "HandLamp", V(1, 1.4, 1), CFrame.new(at + V(3.4, 0.7, 1.2)), Color3.fromRGB(255, 206, 120), Enum.Material.Neon, { light = 14, shape = Enum.PartType.Cylinder })
			m.Parent = run.root
			table.insert(A.things, { part = m })
		end
	end
	-- (the first wave waits until there is somebody to meet it: from the cape that is a long walk)
	function A.early(now: number): boolean
		if not A.landedAt then
			return false
		end
		local q = T.landing[A.landed]
		if now - A.landedAt >= q.wait then
			return false
		end
		return not (q.near and #near(run.camp, q.near) > 0)
	end
	-- (the swarm saw where the boat went: more of it at once, fewer of it later)
	function A.extra(wave: number): number
		local q = A.landed and T.landing[A.landed]
		return q and q.extra and q.extra[wave] or 0
	end

	-- (the mod menu's NEXT PART, on the boat: she lands now)
	function A.skip()
		if boat and boat.t then
			boat.t = -1e9
			A.filmed.crossing = A.filmed.crossing or 0
		end
	end
	function A.lost(g: any)
	end

	-- ── the stages ──
	function A.begin(id: string)
		if id == "landing" then
			A.act = 2
		elseif id == "island" then
			A.act = 2
			-- the landing held: the pier's people sail
			if #A.folk > 0 then
				local folk = A.folk
				A.folk = {}
				A.saved.pier = true
				for _, r in folk do
					pcall(function()
						r.model.PrimaryPart.Anchored = false
						r.hum:MoveTo(run.origin + V(69, 5, 860))
					end)
				end
				task.delay(8, function()
					for _, r in folk do
						pcall(Npcs.removeResponder, r)
					end
				end)
			end
		end
	end

	-- ── what the HUD says, and whoever comes late ──
	function A.view(player: any, v: any): boolean
		if A.riding() then
			local mine = boat.votes[player]
			local left = if boat.t then math.max(0, math.ceil(ride.seconds - (os.clock() - boat.t))) else ride.seconds
			local said = {}
			for k, o in ride.choice do
				if type(k) == "number" then
					table.insert(said, string.format("%s %d", o.name, count(o.id)))
				end
			end
			v.objective = if mine then string.format("Waiting for the others: %s. You land in %d s.", table.concat(said, ", "), left) else "Where do you land? Choose at one of the two boards at the bow."
			return true
		end
		return false
	end
	local function names(set: any): { string }
		local out = {}
		for _, k in T.keep do
			if set[k.id] then
				table.insert(out, k.name)
			end
		end
		return out
	end
	function A.sofar(): string?
		if A.riding() then
			return "You're aboard the " .. string.sub(ride.boat, 1, 1) .. string.lower(string.sub(ride.boat, 2)) .. ". Talk to the others, then choose at the bow where to land."
		end
		local safe, gone = names(A.saved), names(A.gone)
		local bits = {}
		if #safe > 0 then
			table.insert(bits, "Safe so far: " .. table.concat(safe, ", ") .. ".")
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
			for _, r in boat.hands do
				pcall(Npcs.removeResponder, r)
			end
			kill(boat.model)
			boat.landed = true
		end
		A.set = nil
		for id in table.clone(A.who) do
			leave(id)
		end
		for _, r in A.folk do
			pcall(Npcs.removeResponder, r)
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
