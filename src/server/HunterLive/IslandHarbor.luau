--[[
	THE FERRY HARBOUR (BitLeveling, server): the city's end of the island arcs. A deck over the
	river at the west end of Harbor Yards, built with the city and always open:
	  the board     which island opens next, on what day, and how long until then
	  the gangway   the relief boats, while an arc takes crews (your own yes: R.board)
	  the radio     channel 30 between its lanterns (the Saltwind story's last calls)
	  the parcels   and the ferry bell: the missing ferry's trail (Tide)
	  the bells     the Night Crossing's three signals (NightCrossing)
	Before an arc it fills: tents, crates, Hunter teams, boats along the deck; the patrol boats
	leave when the island is about to open (client/ArcCalendar moves them), and a stone stands
	here for every island freed.

		H = IslandHarbor.install(L, tools, R)
			H.places      { Ferry, Radio, Parcels, Beacon, Crossing } (world points)
			H.origin      where the Night Crossing measures from
			H.fill(arc), H.sail(), H.after(arc, outcome, folk?), H.empty(), H.step(t, at), H.stonePlace()
			(folk: who came home with the boats, by name: { name, look, small?, line }, from IslandLast)
]]


local IslandHarbor = {}

local V, C, A, M = Vector3.new, Color3.fromRGB, CFrame.Angles, Enum.Material

-- the deck's own middle, on the kerb of the river's north bank (x: the yard's first block)
function IslandHarbor.at(Map: any): Vector3
	return V(Map.blockCenter(12, 10).X, 0.6, Map.RIVER.z0)
end

function IslandHarbor.install(L: any, tools: any, R: any): any
	local Kit = tools.Kit
	local S, Map, Npcs = L.S, L.Map, L.Npcs
	local Land = require(script.Parent:WaitForChild("IslandLand"))
	local Props = require(script.Parent:WaitForChild("IslandProps"))
	local Data = R.data
	local o = IslandHarbor.at(Map)
	local H: any = { pos = o, places = {}, squads = {} }
	local root = Instance.new("Model")
	root.Name = "FerryHarbour"
	local B = Land.builder(root, o)
	local deep = Map.RIVER.waterY - o.Y -- (the water's height, from the deck)

	-- ── a gap in the bank's railing ──
	for _, p in L.world and L.world:GetDescendants() or {} do
		if p.Name == "Railing" and p:IsA("BasePart") and math.abs(p.Position.Z - (Map.RIVER.wall0 - 0.4)) < 0.3 then
			local x0, x1 = p.Position.X - p.Size.X / 2, p.Position.X + p.Size.X / 2
			local a, b = o.X - 43, o.X + 43
			if x0 < a and x1 > b then
				local q = p:Clone()
				q.Size = V(x1 - b, p.Size.Y, p.Size.Z)
				q.CFrame = CFrame.new((b + x1) / 2, p.Position.Y, p.Position.Z)
				q.Parent = p.Parent
				p.Size = V(a - x0, p.Size.Y, p.Size.Z)
				p.CFrame = CFrame.new((x0 + a) / 2, p.CFrame.Position.Y, p.CFrame.Position.Z)
			end
		end
	end

	-- ── the deck ──
	B.group("Deck")
	B.put("FerryDeck", V(0, -0.6, 33), V(86, 1.2, 46), C(150, 116, 84), M.WoodPlanks, true)
	for k = 0, 5 do
		B.put("DeckBeam", V(-42 + k * 16.8, -1.8, 33), V(2, 1.6, 46), C(92, 68, 50), M.Wood)
	end
	for _, x in { -41, -14, 14, 41 } do
		for _, z in { 30, 54 } do
			B.put("DeckPile", V(x, deep / 2 - 2, z), V(2.4, -deep + 2, 2.4), C(80, 60, 46), M.Wood, true)
		end
	end
	for _, s in { -1, 1 } do
		B.put("DeckRail", V(s * 42.6, 1.6, 33), V(0.5, 3.4, 46), C(62, 72, 84), M.Metal, true)
		B.put("DeckRail", V(s * 33, 1.6, 55.6), V(19, 3.4, 0.5), C(62, 72, 84), M.Metal, true)
		B.put("DeckRail", V(s * 9.6, 1.6, 55.6), V(8, 3.4, 0.5), C(62, 72, 84), M.Metal, true)
	end
	for _, p in { { -40, 13 }, { 40, 13 }, { -22, 54 }, { 22, 54 } } do
		Props.lantern(B, V(p[1], 0, p[2]), C(255, 214, 140), 30)
	end

	-- ── the hall: a long roof on posts, benches, the board ──
	B.group("Hall")
	for _, x in { -40, -16 } do
		for _, z in { 14, 34 } do
			B.put("HallPost", V(x, 6.5, z), V(1.4, 13, 1.4), C(60, 74, 92), M.Metal, true)
		end
	end
	for s = -1, 1, 2 do
		B.put("HallRoof", V(-28 + s * 6.8, 14.6, 24), V(15, 1, 26), C(52, 92, 122):Lerp(C(20, 30, 40), if s == 1 then 0.15 else 0), M.Metal, true, A(0, 0, -s * 0.24), { shadow = true })
	end
	B.put("HallRidge", V(-28, 16.4, 24), V(2, 0.8, 26.6), C(236, 240, 244), M.Metal)
	B.put("Bench", V(-36, 1.4, 27), V(3, 0.6, 12), C(150, 110, 76), M.WoodPlanks, true)
	B.put("BenchLeg", V(-36, 0.7, 27), V(2, 1.2, 10), C(60, 66, 76), M.Metal)
	-- the board: rows that say which island, when, how long
	local board = B.put("CrossingBoard", V(-28, 8.4, 34.4), V(22, 9, 0.8), C(14, 20, 32), M.SmoothPlastic, true)
	for s = -1, 1, 2 do
		B.put("BoardPost", V(-28 + s * 10.4, 6.6, 34.4), V(0.9, 13.4, 1), C(60, 74, 92), M.Metal, true)
	end
	local rows: { any } = {}
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local sg = Instance.new("SurfaceGui")
		sg.Name = "CrossingTimes"
		sg.Face, sg.CanvasSize, sg.LightInfluence = face, Vector2.new(1100, 450), 0
		sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		sg.Parent = board
		local bg = Instance.new("Frame")
		bg.Size, bg.BackgroundColor3, bg.BorderSizePixel = UDim2.fromScale(1, 1), C(12, 18, 30), 0
		bg.Parent = sg
		local function line(y: number, h: number, color: Color3, name: string): any
			local t = Instance.new("TextLabel")
			t.Name = name
			t.BackgroundTransparency = 1
			t.Position, t.Size = UDim2.new(0, 36, 0, y), UDim2.new(1, -72, 0, h)
			t.Font, t.TextScaled, t.TextColor3 = Enum.Font.GothamBold, true, color
			t.TextXAlignment = Enum.TextXAlignment.Left
			t.Text = ""
			t.Parent = bg
			return t
		end
		local set = { head = line(20, 62, C(150, 220, 255), "Head"), list = {} }
		set.head.Text = "ISLAND CROSSINGS"
		-- (all of them share what is left between the head and the foot)
		local room = 312 / #Data.ALL
		for i, id in Data.ALL do
			local c = Data.ARC[id].color
			local y = 84 + (i - 1) * room
			set.list[id] = { name = line(y, room * 0.36, C(c[1], c[2], c[3]), "Name_" .. id), when = line(y + room * 0.37, room * 0.54, C(232, 238, 248), "When_" .. id) }
		end
		set.note = line(398, 34, C(160, 176, 196), "Note")
		set.note.Text = "Closed between arcs. Nobody crosses the line but the relief force."
		table.insert(rows, set)
	end

	-- ── the radio, between its lanterns ──
	B.group("Radio")
	B.put("RadioDesk", V(30, 1.8, 20), V(7, 3.6, 4), C(58, 84, 104), M.Metal, true)
	B.put("RadioSet", V(30, 4.6, 20), V(5, 2.2, 2.4), C(34, 44, 60), M.Metal)
	B.put("RadioDial", V(30, 4.8, 18.7), V(3.4, 0.9, 0.2), C(150, 240, 226), M.Neon)
	B.put("RadioMast", V(33.6, 9, 20.6), V(0.4, 14, 0.4), C(150, 160, 170), M.Metal)
	for k = 0, 14 do
		-- thirty small lanterns on two cords
		for _, s in { -1, 1 } do
			B.put("PassengerLantern", V(30 + s * 9, 9.35, 14 + k), V(0.7, 1, 0.7), if k % 3 == 0 then C(150, 244, 232) else C(255, 208, 136), M.Neon)
		end
	end
	for _, s in { -1, 1 } do
		for k = 0, 2 do
			-- (the cord they hang on: three spans, each a shallow V taken straight)
			B.put("LanternCord", V(30 + s * 9, 9.75, 16 + k * 5), V(0.14, 0.14, 5.4), C(70, 60, 54), M.Fabric)
		end
		for _, z in { 13.4, 28.6 } do
			B.put("CordPost", V(30 + s * 9, 5, z), V(0.6, 10, 0.6), C(92, 68, 50), M.Wood)
		end
	end
	-- the parcels nobody collected, and the ferry's own bell
	B.group("Parcels")
	B.put("Shelf", V(-19, 3.4, 16), V(3, 6.8, 9), C(126, 92, 64), M.WoodPlanks, true)
	for k = 0, 5 do
		B.put("Parcel", V(-17.4, 1.9 + math.floor(k / 3) * 2.8, 13.2 + (k % 3) * 2.8), V(2, 1.8, 2.2), if k == 4 then C(244, 160, 66) else C(196, 164, 120), M.Fabric, false, A(0, k * 0.2, 0))
	end
	for s = -1, 1, 2 do
		B.put("BellPost", V(36, 5, 44 + s * 3), V(1, 10, 1), C(92, 68, 50), M.Wood, true)
	end
	B.put("BellBeam", V(36, 10, 44), V(1.4, 1.4, 8), C(92, 68, 50), M.Wood)
	B.put("BellHook", V(36, 9.2, 44), V(0.5, 1.6, 0.5), C(70, 74, 82), M.Metal)
	B.drum("FerryBell", V(36, 7.4, 44), 3.6, 3.4, C(226, 178, 92), M.Metal)

	-- ── the gangway ──
	B.group("Gangway")
	B.put("GangwayArch", V(-9, 5.5, 53), V(1.2, 11, 1.2), C(236, 240, 244), M.Metal, true)
	B.put("GangwayArch", V(9, 5.5, 53), V(1.2, 11, 1.2), C(236, 240, 244), M.Metal, true)
	local arch = B.put("GangwaySign", V(0, 11.6, 53), V(20, 3, 1), C(22, 34, 52), M.Metal)
	if Map.signText then
		for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
			pcall(Map.signText, arch, face, "RELIEF BOATS", C(150, 220, 255), C(22, 34, 52), Vector2.new(700, 105))
		end
	end
	root.Parent = L.world

	local function world(x: number, y: number, z: number): Vector3
		return o + V(x, y, z)
	end
	-- (the Night Crossing's own coordinates: its receiver sits at z 399, its deck's top at 4.2)
	H.origin = o + V(0, -4.2, 8 - 399)
	H.sea = Map.RIVER.waterY + 0.2 - H.origin.Y
	H.places = { Ferry = world(0, 3, 40), Radio = world(30, 3, 15.5), Parcels = world(-14, 3, 16), Beacon = world(32, 3, 44), Crossing = world(-6, 2, 8) }
	Map.marks = Map.marks or {}
	Map.marks.ferry_harbor = world(0, 0, 20)
	Map.harbour = H

	-- ── the prompts: times and boats ──
	Kit.board(root, {
		name = "FerryDesk", at = world(-28, 3.2, 31.6), size = V(6, 3.6, 0.5), fixed = true, text = "FERRY DESK\ntimes · boats · travel", color = C(150, 220, 255), action = "Ask about the boats", object = "Ferry desk", reach = 14,
		onUse = function(player)
			tools.tell(player, { worldTravel = L.travel and L.travel.list(player) or nil, open = true })
		end,
	})
	local gate = Instance.new("Part")
	gate.Name = "BoardingPoint"
	gate.Anchored, gate.CanCollide, gate.CanTouch, gate.CanQuery, gate.Transparency = true, false, false, false, 1
	gate.Size = V(2, 2, 2)
	gate.CFrame = CFrame.new(world(0, 3, 51))
	gate.Parent = root
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText, prompt.ObjectText = "Relief boats", "Closed"
	prompt.HoldDuration, prompt.MaxActivationDistance, prompt.RequiresLineOfSight = 0.5, 13, false
	prompt.Parent = gate
	H.prompt = prompt
	pcall(function()
		prompt.Triggered:Connect(function(player)
			H.use(player)
		end)
	end)
	-- (the second berth: the day boat of the other island that takes visitors)
	local berth = Instance.new("Part")
	berth.Name = "FerryGate2"
	berth.Anchored, berth.CanCollide, berth.CanTouch, berth.CanQuery, berth.Transparency = true, false, false, false, 1
	berth.Size = V(2, 2, 2)
	berth.CFrame = CFrame.new(world(17, 3, 51))
	berth.Parent = root
	local prompt2 = Instance.new("ProximityPrompt")
	prompt2.ActionText, prompt2.ObjectText = "Take the boat", "Kettlehorn, day boat"
	prompt2.HoldDuration, prompt2.MaxActivationDistance, prompt2.RequiresLineOfSight = 0.5, 9, false
	prompt2.Enabled = false
	prompt2.Parent = berth
	H.prompt2 = prompt2
	pcall(function()
		prompt2.Triggered:Connect(function(player)
			H.use(player, "kettlehorn")
		end)
	end)
	function H.use(player: any, to: string?): any
		local run = R.run
		local id = if run then run.arc else nil
		local day = to or "jeju"
		local res
		if id then
			res = R.board(player, id)
		elseif R.day and R.day.open(day) then
			res = R.board(player, day)
		else
			local at = Data.at(R.now(), R.clock)
			res = { ok = false, error = if at.next then "No boats today. Next: " .. Data.ARC[at.next.arc].name .. ", " .. Data.whenWords(at.next.t0, R.now()) .. "." else "No boats today." }
		end
		pcall(S.pushTo, player, { toast = res.toast or res.error })
		return res
	end

	-- ── the half hour before: the harbour fills ──
	local crowd: any = nil
	-- days before: only the stores, and a tent
	function H.gather(arc: string)
		H.empty()
		H.arc = arc
		crowd = Instance.new("Model")
		crowd.Name = "ReliefStores"
		crowd.Parent = root
		local T = Land.builder(crowd, o)
		T.group("Stores")
		Props.tent(T, V(14, 0, 19), 0.3, C(96, 124, 112))
		for k, p in { { -8, 26 }, { 8, 30 }, { 20, 36 } } do
			Props.crates(T, V(p[1], 0, p[2]), k * 0.7, 1 + k % 3)
		end
	end
	function H.fill(arc: string)
		H.empty()
		H.arc = arc
		crowd = Instance.new("Model")
		crowd.Name = "ReliefForce"
		crowd.Parent = root
		local T = Land.builder(crowd, o)
		T.group("Stores")
		Props.tent(T, V(-28, 0, 46), 0, C(236, 240, 236), true)
		Props.tent(T, V(14, 0, 19), 0.3, C(96, 124, 112))
		for k, p in { { -8, 26 }, { 8, 30 }, { -12, 40 }, { 20, 36 }, { -34, 40 } } do
			Props.crates(T, V(p[1], 0, p[2]), k * 0.7, 1 + k % 3)
		end
		-- two transports against the deck, two patrol boats out in the stream
		for k, s in { -1, 1 } do
			local m = T.group("Transport")
			Props.boat(T, V(s * 27, deep + 1, 72), 0.12 * s, if k == 1 then C(56, 92, 120) else C(168, 72, 60))
			m:SetAttribute("Boat", "transport")
			T.into = crowd
		end
		for _, s in { -1, 1 } do
			local m = T.group("PatrolBoat")
			local at = V(s * 34, deep + 1, 108)
			Props.boat(T, at, -math.pi / 2, C(206, 214, 222))
			m:SetAttribute("Boat", "patrol")
			-- (where it goes when it leaves: down the river, to the sea in the east)
			m:SetAttribute("Course", V(1, 0, 0))
			T.into = crowd
		end
		H.boats = crowd
		-- the teams that will hold the camp, waiting on the deck
		if Npcs.hunters and Npcs.hunters.squad then
			for k, x in { -4, 22 } do
				local ok, list = pcall(Npcs.hunters.squad, 3, 3, world(x, 3, 34), { tag = "Relief Squad", name = if k == 1 then "Relief Squad One" else "Relief Squad Two" })
				if ok and type(list) == "table" then
					for i, r in list do
						r.follow = world(x + (i - 2) * 5, 3, 34 + (i % 2) * 5)
						table.insert(H.squads, r)
					end
				end
			end
		end
	end
	-- the patrol boats go: the clients move them (client/ArcCalendar), then they are gone
	function H.sail()
		local gone = crowd
		if not gone then
			return
		end
		for _, m in gone:GetChildren() do
			if m:GetAttribute("Boat") == "patrol" then
				pcall(function()
					m:SetAttribute("LeavesAt", workspace:GetServerTimeNow())
				end)
			end
		end
		task.delay(50, function()
			pcall(function()
				for _, m in gone:GetChildren() do
					if m:GetAttribute("Boat") == "patrol" then
						m:Destroy()
					end
				end
			end)
		end)
		-- (the squads sail with them)
		task.delay(20, function()
			for _, r in H.squads do
				pcall(Npcs.removeResponder, r)
			end
			H.squads = {}
		end)
	end
	-- what it leaves here: the word on the board until the next one, and (IslandOps) a stone
	function H.after(arc: string, outcome: string, folk: { any }?)
		H.word = { arc = arc, outcome = outcome }
		if not crowd then
			return
		end
		-- (a story was played there: the ones you know by name stand on the deck, each with a word for you)
		if folk and #folk > 0 then
			H.home = {}
			local Looks = require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("Looks")) :: any
			local Talk = require(script.Parent:WaitForChild("NpcTalk")) :: any
			for k, one in folk do
				local at, to = world(-16 + k * 4.6, 3, 27 + (k % 2) * 4.5), world(-16 + k * 4.6, 3, 0)
				local look = Looks.forPerson("isle:" .. arc .. ":" .. tostring(one.id), one.look, { civilian = true, overrides = one.look })
				local ok, r = pcall(Npcs.responder, "civilian", at, to, look)
				if not ok or not r then
					continue
				end
				table.insert(H.home, r)
				pcall(function()
					r.model.Name, r.hum.DisplayName = one.name, one.name
					r.model:SetAttribute("IsleCast", one.id)
					if one.small then
						r.model:ScaleTo(one.small)
					end
				end)
				local pp = Instance.new("ProximityPrompt")
				pp.Name, pp.ActionText, pp.ObjectText = "HomeTalk", "Talk", one.name
				pp.HoldDuration, pp.MaxActivationDistance, pp.RequiresLineOfSight = 0.15, 8, false
				pp.Parent = r.model.PrimaryPart
				pcall(function()
					pp.Triggered:Connect(function()
						Talk.bubble(r.model, one.line, 4.6)
					end)
				end)
			end
			return
		end
		-- the people who came off the boats
		if outcome == "won" then
			H.home = {}
			for k = 1, 4 do
				local ok, r = pcall(Npcs.responder, "civilian", world(-10 + k * 6, 3, 28 + (k % 2) * 5), world(0, 3, 0))
				if ok and r then
					table.insert(H.home, r)
				end
			end
		end
	end
	function H.empty()
		for _, r in H.squads do
			pcall(Npcs.removeResponder, r)
		end
		H.squads = {}
		for _, r in H.home or {} do
			pcall(Npcs.removeResponder, r)
		end
		H.home = nil
		if crowd then
			pcall(function()
				crowd:Destroy()
			end)
			crowd = nil
		end
		H.arc = nil
	end
	function H.stonePlace(): Vector3
		return world(-30, 0.2, -9)
	end

	-- ── the board's words, every few seconds ──
	local shown = ""
	local nextWords = -math.huge
	function H.step(t: number, _at: any)
		if t < nextWords and t > nextWords - 60 then
			return
		end
		nextWords = t + (if R.run then 1 else 10)
		local lines = {}
		local key = ""
		for _, id in Data.ALL do
			local def = Data.ARC[id]
			local name, when = string.upper(def.name), nil
			local run = R.run
			if run and run.arc == id then
				if run.over then
					when = "The boats are bringing everyone home"
				elseif run.ev then
					when = "BOARDING NOW  ·  " .. (run.ops.stageName() or "the landing")
				else
					when = "Relief boats board in " .. Data.leftWords(math.max(0, run.t0 - t))
				end
			else
				local t0 = Data.nextOf(id, t, R.clock)
				when = if t0 then "In " .. Data.leftWords(t0 - t) .. "  ·  " .. Data.dayWords(t0) else "No crossing planned"
				local best = R.best.words(id)
				if R.day and R.day.open(id) then
					when = "Day boats sail now, for every Hunter\n" .. (if t0 then "The mountain wakes in " .. Data.leftWords(t0 - t) else "")
				elseif best then
					when ..= "\n" .. best
				end
				if H.word and H.word.arc == id then
					name ..= if H.word.outcome == "won" then "   (freed)" else "   (still lost)"
				end
			end
			lines[id] = { name, when }
			key ..= name .. when
		end
		if key ~= shown then
			shown = key
			for _, set in rows do
				for id, w in lines do
					set.list[id].name.Text, set.list[id].when.Text = w[1], w[2]
				end
			end
			local run = R.run
			local day = not run and R.day and R.day.open("jeju")
			prompt2.Enabled = not run and R.day ~= nil and R.day.open("kettlehorn")
			prompt.ActionText = if day or run and run.ev and not run.over then "Take the boat" else "Ask about the boats"
			prompt.ObjectText = if day then "Jeju, day boat" elseif run then run.def.name else "Relief boats"
		end
	end
	H.rows = rows
	H.world, H.root = world, root
	return H
end

return IslandHarbor
