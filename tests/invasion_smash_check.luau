--[[
	THE MONARCH IS DANGEROUS, AND THE STREET SHOWS IT (server/HunterLive/Invasion: Monarch, Smash).
		lune run tests/invasion_smash_check
	  1. no crowd burns it down in a minute: what comes in too fast counts for less, but not while it is out of breath
	  2. it comes for whoever runs, it stamps on whoever stays under its feet, and both can be walked out of
	  3. somebody far below its rank is let off lighter, and nobody at full Health falls to one blow
	  4. cars, lamps, walls, the road, a tower's top: broken, within the limits, nothing of it in anybody's way
	  5. the end: a crew comes, and the street is exactly what it was
]]
local Rig = require("./work_rig")
do
	local roblox = require("@lune/roblox") :: any
	local CF = roblox.CFrame
	pcall(roblox.implementMethod, "Model", "ScaleTo", function(self, k)
		local pivot = self.PrimaryPart.CFrame.Position
		for _, d in self:GetDescendants() do
			if d:IsA("BasePart") then
				local at = d.CFrame
				d.Size = d.Size * k
				d.CFrame = CF.new(pivot + (at.Position - pivot) * k) * at.Rotation
			elseif d:IsA("JointInstance") then
				d.C0 = CF.new(d.C0.Position * k) * d.C0.Rotation
				d.C1 = CF.new(d.C1.Position * k) * d.C1.Rotation
			end
		end
	end)
end

Rig.run("invasion_smash_check", { hunters = { { "Hana", 501, 6, "fighter" }, { "Jun", 502, 1, "mage" } }, maxSeconds = 9000 }, function(t)
	local check = t.check
	local hana, jun = t.who[1], t.who[2]
	local I = t.S.HunterLive.monarch
	local Config, Map, E = I.cfg, I.L.Map, t.S.HunterLive.events
	local V3 = t.Vector3
	I.auto = false
	t.walk(hana)
	t.walk(jun)
	t.wait(1)
	local function list(o: any): string
		local out = {}
		for k, n in o do
			table.insert(out, n .. " " .. k)
		end
		table.sort(out)
		return table.concat(out, ", ")
	end
	local root = Map.buildings[1].model.Parent.Parent
	local function census(): (number, number)
		local n, sum = 0, 0
		for _, d in root:GetDescendants() do
			if d:IsA("BasePart") and d.Anchored and d.Name ~= "Lens" then -- (a traffic light's lamp moves up and down)
				local p = d.CFrame.Position
				n += 1
				sum += p.X * 0.7 + p.Y * 3.1 + p.Z * 1.3 + d.Size.Y + d.Transparency * 5
			end
		end
		return n, sum
	end
	local n0, s0 = census()
	local b0 = #Map.buildings
	local ev = I.start({ lord = "marrowen", rank = 6 })
	t.wait(1)
	check(#ev.cars >= 5 and #ev.cars <= Config.smash.left, "as the sky cracks, people leave their cars in the street", #ev.cars)
	local clear = true
	for _, c in ev.cars do
		clear = clear and Map.openAt(c.at, 5)
	end
	check(clear, "none of them in a wall")
	t.put(hana.p, ev.home + V3.new(50, 3, 0))
	t.put(jun.p, ev.home + V3.new(-60, 3, 10))
	I.jump("arrival")
	t.wait(Config.time.arrival + 1)
	local c1 = I.Smash.count()
	check(c1.cars + c1.props >= 3 and I.Ruin.standing() >= 1, "it lands: what stood in the street is broken, houses fall", string.format("%d cars, %d lamps, %d houses", c1.cars, c1.props, I.Ruin.standing()))

	-- (it does only what this check asks for)
	local wake = t.wait
	local function quiet()
		ev.attack = nil
		ev.nextMove, ev.nextWalk = 1e9, 1e9
		ev.hum.WalkSpeed = 0
	end
	t.wait(1)
	quiet()
	wake(3)
	print("1. how fast it can be burned")
	local function pour(seconds: number, perSecond: number): number
		local max, sum = ev.hum.MaxHealth, 0
		for _ = 1, seconds * 4 do
			sum += ev.proxy.guard(ev.proxy, max * perSecond / 4)
			t.wait(0.25)
		end
		return sum / max
	end
	wake(8)
	local slow = pour(10, 0.003)
	check(math.abs(slow - 0.03) < 0.004, "an ordinary crowd's blows all count", slow)
	wake(8)
	local fast = pour(10, 0.03)
	check(fast < 0.15 and fast > 0.05, "ten times as many in ten seconds take a tenth of it, not a third", fast)
	ev.proxy.exposedUntil = 1e9
	local marked = pour(4, 0.03)
	check(marked < 0.06, "a Hunter's mark on it doesn't change that", marked)
	ev.tiredUntil = 1e9
	local open = pour(4, 0.03)
	check(open > 0.115, "but while it is out of breath everything counts", open)
	ev.proxy.exposedUntil, ev.tiredUntil = nil, nil

	print("2. it comes for whoever runs")
	local took: { [any]: number } = {}
	local strike0 = I.L.strikePlayer
	I.L.strikePlayer = function(m: any, p: any, amount: number): number
		local h = p.Character:FindFirstChildOfClass("Humanoid")
		local n = strike0(m, p, amount)
		took[p] = math.max(took[p] or 0, n / h.MaxHealth)
		return n
	end
	local function whole()
		table.clear(took)
		for _, w in { hana, jun } do
			local h = w.p.Character:FindFirstChildOfClass("Humanoid")
			h.Health = h.MaxHealth
			w.life.battle = w.life.battle
		end
		wake(1)
	end
	local function choice(spotA: any, spotB: any): string?
		t.put(hana.p, spotA)
		t.put(jun.p, spotB)
		ev.attack = nil
		ev.turn, ev.greatAt = 0, math.huge
		ev.rushAt, ev.rushDue, ev.stampAt = 0, 1e9, 0
		ev.nextMove = 0
		for _ = 1, 20 do
			t.wait(0.1)
			if ev.attack then
				break
			end
		end
		local k = ev.attack and ev.attack.key
		ev.nextMove = 1e9
		return k
	end
	local function at(): any
		return V3.new(ev.root.CFrame.Position.X, ev.floorY + 3, ev.root.CFrame.Position.Z)
	end
	whole()
	-- (an open way: the longest there is from where it stands)
	local best, long = V3.new(1, 0, 0), 0
	for k = 0, 23 do
		local a = k * math.pi / 12
		local d = V3.new(math.cos(a), 0, math.sin(a))
		local far = I.Smash.run(ev, at(), d, 96)
		if far > long then
			best, long = d, far
		end
	end
	local from = at()
	local runner = from + best * 60
	check(choice(runner, runner + V3.new(-best.Z, 0, best.X) * 45 - best * 40) == "rush", "somebody sixty studs off: it charges", ev.attack and ev.attack.key)
	wake(3)
	local moved = (at() - from).Magnitude
	check(moved > math.min(30, long - 4), "it is there itself", moved)
	check((took[hana.p] or 0) > 0.2, "whoever stays in its way feels it", took[hana.p])
	check((took[jun.p] or 0) == 0, "whoever stands beside the line doesn't", took[jun.p])
	check(I.Smash.count().rifts == 1, "the road is open behind it", I.Smash.count().rifts)
	ev.nextMove, ev.nextWalk = 1e9, 1e9
	whole()
	from = at()
	check(choice(from + V3.new(6, 0, 0), from + V3.new(0, 0, 34)) == "stamp", "somebody under its feet: it stamps", ev.attack and ev.attack.key)
	wake(1.6)
	check((took[hana.p] or 0) > 0.2 and (took[jun.p] or 0) == 0, "the ground under it first", took[hana.p])
	wake(1.6)
	check((took[jun.p] or 0) > 0.1, "then the ground round it", took[jun.p])
	do
		-- (a crossing on the river's north bank: a charge toward the water)
		local R = Map.RIVER
		local bank = V3.new(Map.crossing(5, R.j0).X, ev.floorY, R.z0 - 20)
		local far = I.Smash.run({ home = bank }, bank, V3.new(0, 0, 1), 90)
		check(bank.Z + far <= R.wall0 - 5, "it never charges down into the river", bank.Z + far - R.wall0)
		check(I.Smash.dry(ev.home, 60), "and it doesn't come down beside it", ev.home)
	end
	print("3. how heavy its blows are")
	wake(2)
	quiet()
	whole()
	ev.stage = 2
	local h, j = from + V3.new(30, 0, 0), from + V3.new(-30, 0, 0)
	t.put(hana.p, h)
	t.put(jun.p, j)
	I.Monarch.attack(ev, "harvest", os.clock())
	local shelters = ev.shelters
	ev.shelters = {} -- (nobody makes it to a blue circle)
	wake(5.4)
	local Scaling = t.require and nil
	check((took[hana.p] or 0) > 0.6 and took[hana.p] < 0.85, "its greatest attack: most of a Health bar, never all of it", took[hana.p])
	check((took[jun.p] or 1) < took[hana.p] and took[jun.p] <= 0.6, "somebody on their first day is let off lighter", took[jun.p])
	check(hana.life.alive and jun.life.alive, "and both lives go on")
	local _ = shelters or Scaling
	ev.stage = 1
	quiet()
	I.L.strikePlayer = strike0

	print("4. the street")
	local holes, hung = 0, false
	for i = 1, 40 do
		local a = i * 2.4
		I.Smash.blow(ev, "line", ev.home + V3.new(math.cos(a), 0, math.sin(a)) * 10, { length = 140, width = 24, dir = V3.new(math.cos(a), 0, math.sin(a)) }, 0.42)
		if i % 4 == 0 then
			I.Smash.rift(ev, ev.home, ev.home + V3.new(math.cos(a), 0, math.sin(a)) * 70, 7)
		end
		wake(0.3)
		holes = math.max(holes, I.Smash.count().walls)
		hung = hung or ev.folder:FindFirstChild("Wound") ~= nil
	end
	I.Smash.behead(ev)
	wake(5)
	local c = I.Smash.count()
	local C = Config.smash
	check(c.cars <= C.cars and c.props <= C.props + 2 and c.walls <= C.walls and c.rifts <= C.rifts and I.Ruin.standing() <= Config.ruins.most, "forty blows, and never more than the limits", string.format("%d cars, %d lamps, %d walls, %d cracks, %d houses", c.cars, c.props, c.walls, c.rifts, I.Ruin.standing()))
	check(c.cars >= 4 and holes >= 3 and hung, "and it is a sight: holes in walls that still stand", holes)
	check(c.cut, "a tower has lost its top")
	local names, inWay, parts = {}, nil, 0
	for _, m in ev.folder:GetChildren() do
		names[m.Name] = (names[m.Name] or 0) + 1
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				parts += 1
				if m.Name ~= "Car" and m.Name ~= "Ruin" and m.Name ~= "Stump" and d.CanCollide and m.Name ~= "Crater" then
					inWay = m.Name .. "/" .. d.Name
				end
			end
		end
	end
	check(inWay == nil, "nothing that lies there is in anybody's way", inWay)
	check(names.Wreck ~= nil and names.Rift ~= nil and names.Stump == 1 and names.Crown == 1 and names.Top == nil, "wrecks, cracks, a tower without its top", list(names))
	check(parts < 1500, "and not too many pieces for a phone", parts)
	local boxes = 0
	for _, m in ev.folder:GetChildren() do
		if m.Name == "Wound" or m.Name == "Heap" or m.Name == "Rift" then
			for _, d in m:GetDescendants() do
				if d:IsA("Part") and d.Name ~= "Iron" then
					boxes += 1
				end
			end
		end
	end
	check(boxes == 0, "none of it is a plain block", boxes)

	print("5. the end")
	I.jump("ending")
	wake(Config.smash.mend.from + 1.2)
	local crew = 0
	for _, r in I.L.Npcs.responders do
		crew += if r.monarchCrew then 1 else 0
	end
	check(crew == Config.smash.mend.crew, "a repair crew is there", crew)
	wake(1.5)
	check(#I.Smash.out < 40 and I.Smash.count().cars > 0, "and it goes back piece by piece", #I.Smash.out)
	wake(Config.time.ending)
	check(I.ev == nil, "it is over")
	for _, r in I.L.Npcs.responders do
		check(not r.monarchCrew, "the crew has gone")
	end
	-- (the traffic drives on: only what stands still is counted)
	local n1, s1 = census()
	check(n1 == n0 and #Map.buildings == b0, "as many parts as before", n1 - n0)
	check(math.abs(s1 - s0) < 1, "every one of them where it was", s1 - s0)
	local left = 0
	for _, b in Map.buildings do
		if b.repairing or b.hurt or b.wounds or not b.model.Parent then
			left += 1
		end
	end
	check(left == 0, "no house remembers it", left)
	local _e = E
end)
