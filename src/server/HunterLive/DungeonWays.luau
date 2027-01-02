--[[
	WHAT YOU PICKED IS WHAT IS IN THERE (BitLeveling, server). Hunter/WaysOn has every kind of way on: its words, what
	it pays and which two come up; server/HunterLive/NextGate finds the two real Gates; this is the rest:

	  OUT OF A CLEARED GATE   two doors in the boss's hall, one each side of EXIT and nothing like it: two posts and a
	                          beam, the way's own sculpture on it (Hunter/WayShapes) and a board that says what is in
	                          there, how dangerous it is and what it pays. A press or a step takes you in
	  IN THE NEXT ONE         the thing itself: veins in the halls, a band of elites, somebody in a cage who knows you,
	                          a rival with two minutes' start, a hall that isn't on the map, a clock, a sleeper ...
	                          The sculpture stands inside the way in, with one line, so it begins with what you chose
	  AT ITS END              a chest of its own beside the boss's, with exactly what the board said

		W = DungeonWays.install(K)      K: DungeonGoals' hands, and { L, D, lifeOf, potions, cash, memory }
		W.people(sim, life) -> { rival, known, owed }     who a way can be about: each { name, rel?, look?, class? }, or nil
		W.make(sim, life, id, people) -> way              { id, who? }: what goes from the sign into the Gate
		W.plan(way, rank) -> { layout?, event? }          asked before the Gate is laid out
		W.goal(way, rank, layout) -> goal's id or nil     (nil: any)
		W.shape(inst)                                     the halls' own: after the goal, before the turns
		W.wake(inst, room, now)                           a hall, or the boss's, wakes
		W.few(inst, room)                                 fewer of them, where the board said so
		W.enters(inst, player)  W.tick(inst, now)         the way in; and each step of the Gate
		W.captive(inst) -> who                            whoever is in the cage
		W.chest(inst, chest)    W.open(chest, player, life, result) -> pay
		W.over(inst, at, floorY)                          the Gate is cleared: whoever it was about is there
		W.view(inst) -> { id, name, line, color, left?, late? }
		W.doors(inst, ring, list, go)                     the doors in the cleared hall. list: { { id, name, line, pay, word, rank } }
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LifeSim = (_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")) :: any
local Hunter = LifeSim:WaitForChild("Hunter")
local WaysOn = require(Hunter:WaitForChild("WaysOn")) :: any
local WayShapes = require(Hunter:WaitForChild("WayShapes")) :: any

local V3, rgb, M = Vector3.new, Color3.fromRGB, Enum.Material
local BALL, CYL = Enum.PartType.Ball, Enum.PartType.Cylinder

local Ways = { On = WaysOn, Shapes = WayShapes }
Ways.TUNE = {
	veins = 3, near = 5.5, -- (in each hall; how near breaks one)
	ore = 2, -- (heaps of it in each hall of a quiet one)
	band = 2, -- (elites in each of a band's halls)
	ahead = 0.2, -- (of the boss's Health a rival has had, when they are there first)
	-- seconds: for each hall, and for the rest. A rival needs that long to the boss; a Gate that is about to break
	-- gives that long to its end
	race = { hall = 38, more = 12 }, clock = { hall = 44, more = 105 },
	say = 5.2, -- (the first line comes when the way in has been shown)
}
local RELS = { friend = 5, partner = 4, spouse = 4, sibling = 3, brother = 3, sister = 3, mentor = 3, colleague = 2, neighbor = 2, mother = 2, father = 2, parent = 2, cousin = 2, classmate = 2 }
local NAMES = { "E", "D", "C", "B", "A", "S" }

local function colorOf(id: string): Color3
	local c = WaysOn.DEFS[id].color
	return rgb(c[1], c[2], c[3])
end
Ways.colorOf = colorOf
local function part(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Size, p.CFrame, p.Color, p.Material = size, cf, color, mat
	if shape then
		p.Shape = shape
	end
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end
local function lamp(p: BasePart, color: Color3, range: number, bright: number)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = color, range, bright, false
	l:SetAttribute("DungeonLamp", true)
	l:SetAttribute("KeepLamp", true)
	l.Parent = p
end
local function text(parent: Instance, name: string, words: string, y: number, h: number, color: Color3, font: Enum.Font, wrap: boolean?): TextLabel
	local t = Instance.new("TextLabel")
	t.Name, t.Text, t.Font, t.TextColor3 = name, words, font, color
	t.BackgroundTransparency, t.TextScaled, t.TextWrapped = 1, true, wrap == true
	t.Position, t.Size = UDim2.fromScale(0.05, y), UDim2.fromScale(0.9, h)
	t.Parent = parent
	return t
end

function Ways.install(K: any): any
	local W: any = {}
	local T = Ways.TUNE
	local L, D = K.L, K.D

	-- ── who it is about ──
	local function lookOf(sim: any, life: any, rel: any): any
		local ok, look = pcall(function()
			return L.S.Engine.Party.lookOf(sim, life, rel)
		end)
		return if ok then look else nil
	end
	function W.people(sim: any, life: any): any
		local out: any = {}
		local pack = sim.pack
		-- (the rival of this life; without one, the other name on every list: RankExams)
		pcall(function()
			local rel = pack.lifeStory and pack.lifeStory.cast(sim, life, "rival")
			local Exams = require(LifeSim.Games.BitLeveling.RankExams) :: any
			out.rival = { name = Exams.rivalName(sim, life), rel = if rel and rel.alive then rel.id else nil, look = if rel and rel.alive then lookOf(sim, life, rel) else nil }
		end)
		pcall(function()
			local best, most = nil, 0
			for _, rel in life.relations or {} do
				local w = RELS[rel.kind]
				if w and rel.alive and rel.userId == nil and type(rel.first) == "string" and (tonumber(rel.age) or 30) >= 14 and (rel.bond or 0) >= 25 then
					-- (closest first, and somebody else each time)
					w = w * (rel.bond or 50) / (1 + 3 * (tonumber((life.gw and life.gw.wayKnew or {})[tostring(rel.id)]) or 0))
					if w > most then
						best, most = rel, w
					end
				end
			end
			if best then
				out.known = { name = best.first, rel = best.id, look = lookOf(sim, life, best) }
			end
		end)
		pcall(function()
			local list = pack.memory and pack.memory.find(life, { k = "saved", kid = false }) or {}
			local x = list[1]
			if x and type(x.who) == "string" and x.who ~= "" then
				local rel = x.rel and sim:relationById(life, x.rel) or nil
				if rel == nil or rel.alive then
					out.owed = { name = string.upper(string.sub(x.who, 1, 1)) .. string.sub(x.who, 2), rel = rel and rel.id or nil, look = rel and lookOf(sim, life, rel) or nil, class = x.cls }
				end
			end
		end)
		return out
	end
	function W.make(_sim: any, _life: any, id: string, people: any): any
		local d = WaysOn.DEFS[id]
		return d and { id = id, who = d.needs and people[d.needs] or nil } or nil
	end

	-- ── the Gate it is in ──
	function W.plan(way: any, _rank: number): any
		local d = WaysOn.DEFS[way.id]
		return { layout = d.layout, event = d.event }
	end
	function W.goal(way: any, rank: number, layout: string): string?
		local id = WaysOn.DEFS[way.id].goal
		if way.id == "quiet" and rank >= 2 then
			id = "sleepers" -- (all of it is asleep in there, where the halls suit it)
		end
		return if id and table.find(K.goals.fits({ rank = rank, layout = layout }), id) then id elseif id then "clear" else nil
	end
	-- the halls that have nothing of their own yet
	local function free(inst: any): { any }
		local out = {}
		for _, room in inst.rooms do
			if room.kind == "halls" and not room.task and not room.turn and not room.mid and not room.alt and not room.champion and not (room.layout or {}).grove
				and (room.event == nil or room.event == "hazard" or room.event == "ambush" or room.event == "surge") and #((room.layout or {}).spawns or {}) >= 4 then
				table.insert(out, room)
			end
		end
		return out
	end
	function W.shape(inst: any)
		local way = inst.way
		if not way then
			return
		end
		local d = WaysOn.DEFS[way.id]
		way.name, way.line = WaysOn.words(way.id, way.who and way.who.name)
		if d.turn then
			local room = free(inst)[1]
			if room then
				room.event = nil
				room.turn = { id = d.turn }
				inst.turns = inst.turns or {}
				table.insert(inst.turns, d.turn)
			end
		end
		inst.still = way.id == "quiet" or nil
		if way.id == "unmapped" then
			inst.secretBoth = true -- (under the loose stone in here, both lights are yours: DungeonSecrets)
			for _, room in inst.rooms do
				if room.event == "vault" then
					room.name = "The hall on no map"
				end
			end
		elseif way.id == "arms" then
			-- (the halls they hold: two of them)
			local n = 0
			for _, room in inst.rooms do
				if room.kind == "halls" and not room.task and not room.mid and room.event ~= "vault" and room.event ~= "rest" and not (room.turn and room.turn.slot) and n < 2 then
					room.band = true
					n += 1
				end
			end
		end
		if d.mood then
			for _, m in K.turns.MOODS do
				if m.id == d.mood then
					local big = table.clone(m)
					big.sleeps = 7
					big.hp = 1.15 -- (one BIG sleeper: the first blows are free, and there is more of it)
					inst.mood = big
				end
			end
		end
	end
	function W.few(inst: any, room: any)
		local d = inst.way and WaysOn.DEFS[inst.way.id]
		if d and d.few and room.waves and room.kind == "halls" then
			for i, w in room.waves do
				room.waves[i] = math.max(2, math.floor(w * d.few + 0.5))
			end
		end
	end

	local function flat(a: Vector3, b: Vector3): number
		return V3(a.X - b.X, 0, a.Z - b.Z).Magnitude
	end
	-- open floor in a hall, furthest from the way through it first, each well apart
	local function corners(room: any, n: number): { Vector3 }
		local lay = room.layout
		local a, b = lay.near or lay.center, lay.far or lay.center
		local dir = V3(b.X - a.X, 0, b.Z - a.Z)
		dir = if dir.Magnitude > 1 then dir.Unit else V3(0, 0, -1)
		local list = {}
		for _, s in lay.spawns or {} do
			local to = V3(s.X - a.X, 0, s.Z - a.Z)
			table.insert(list, { at = V3(s.X, lay.floorY or s.Y, s.Z), off = (to - dir * to:Dot(dir)).Magnitude })
		end
		table.sort(list, function(x: any, y: any): boolean
			return x.off > y.off
		end)
		local out = {}
		for _, e in list do
			local ok = true
			for _, p in out do
				ok = ok and flat(p, e.at) >= 16
			end
			if ok and #out < n then
				table.insert(out, e.at)
			end
		end
		return out
	end
	local function thing(inst: any, way: any, what: string, m: Model, at: Vector3)
		m.Parent = inst.layout.model
		way.things = way.things or {}
		table.insert(way.things, { what = what, m = m, at = at })
	end
	-- a vein: six crystals of different heights out of a broken floor
	local function vein(inst: any, way: any, at: Vector3, k: number)
		local color = colorOf("vein")
		local m = Instance.new("Model")
		m.Name = "Vein"
		local turn = CFrame.new(at) * CFrame.Angles(0, k * 1.7 + inst.id, 0)
		part(m, "Root", V3(1.1, 5.4, 5), turn * CFrame.new(0, 0.1, 0) * CFrame.Angles(0, 0, math.rad(90)), rgb(66, 74, 92), M.Slate, CYL)
		for i = 0, 5 do
			local lean, h = if i == 0 then 0 else 0.3 + (i % 3) * 0.12, if i == 0 then 5.2 else 2.2 + (i * 7 + k) % 4 * 0.5
			local around = turn * CFrame.Angles(0, i * 1.26, 0) * CFrame.new(if i == 0 then 0 else 1.15, 0.2, 0) * CFrame.Angles(0, 0, -lean)
			local w = if i == 0 then 1.05 else 0.7
			local c = color:Lerp(rgb(235, 250, 255), (i % 3) * 0.22)
			local shaft = part(m, "Crystal", V3(w, h, w), around * CFrame.new(0, h / 2, 0) * CFrame.Angles(0, math.rad(45), 0), c, M.Neon)
			shaft.Transparency = 0.12
			local tip = Instance.new("WedgePart")
			tip.Name = "Tip"
			tip.Anchored, tip.CanCollide, tip.CanQuery, tip.CanTouch, tip.CastShadow = true, false, false, false, false
			tip.Size, tip.CFrame, tip.Color, tip.Material = V3(w, w, w), around * CFrame.new(0, h + w / 2, 0) * CFrame.Angles(0, math.rad(45), 0), c, M.Neon
			tip.Parent = m
			if i == 0 then
				lamp(shaft, color, 18, 1.1)
			end
		end
		thing(inst, way, "vein", m, at)
	end
	-- a heap somebody mined and never carried out: rough stones with metal in them, and a pick
	local function ore(inst: any, way: any, at: Vector3, k: number)
		local m = Instance.new("Model")
		m.Name = "OreHeap"
		local turn = CFrame.new(at) * CFrame.Angles(0, k * 2.1 + inst.id, 0)
		for i = 0, 6 do
			local r = if i == 0 then 0 else 1.5
			local s = 1.1 + (i * 5 + k) % 3 * 0.35
			local cf = turn * CFrame.Angles(0, i * 1.05, 0) * CFrame.new(r, s * 0.38 + (if i == 0 then 0.9 else 0), 0) * CFrame.Angles(i * 0.9, i * 1.3, i * 0.5)
			part(m, "Stone", V3(s, s * 0.8, s * 1.1), cf, rgb(98, 100, 110):Lerp(rgb(70, 74, 86), (i % 3) / 3), M.Slate)
			local shine = part(m, "Metal", V3(s * 0.4, s * 0.4, s * 0.4), cf * CFrame.new(s * 0.34, s * 0.3, s * 0.2), if i % 2 == 0 then rgb(222, 178, 96) else rgb(190, 214, 232), M.Metal, BALL)
			shine.Reflectance = 0.15
		end
		part(m, "Handle", V3(0.3, 3.6, 0.3), turn * CFrame.new(1.7, 1.5, 0.9) * CFrame.Angles(0.35, 0, 0.5), rgb(124, 88, 58), M.Wood)
		part(m, "Pick", V3(2.4, 0.34, 0.34), turn * CFrame.new(1.7, 1.5, 0.9) * CFrame.Angles(0.35, 0, 0.5) * CFrame.new(0, 1.75, 0) * CFrame.Angles(0, 0.4, 0), rgb(150, 158, 172), M.Metal)
		lamp(m:FindFirstChild("Metal") :: BasePart, colorOf("quiet"), 14, 0.8)
		thing(inst, way, "ore", m, at)
	end

	function W.wake(inst: any, room: any, now: number)
		local way = inst.way
		if not way then
			return
		end
		if way.id == "vein" and room.kind == "halls" and room.event ~= "rest" and not room.layout.islands then
			for k, at in corners(room, T.veins) do
				vein(inst, way, at, k)
				way.of = (way.of or 0) + 1
			end
		elseif way.id == "quiet" and room.kind == "halls" and room.event ~= "rest" and not room.layout.islands then
			for k, at in corners(room, T.ore) do
				ore(inst, way, at, k)
			end
		elseif way.id == "arms" and room.band then
			local list = K.affixes(inst)
			local n = 0
			for i, m in room.monsters or {} do
				if n < T.band and K.hp(m) > 0 and not m.elite and not m.boss and not m.mid and m.model.PrimaryPart then
					n += 1
					pcall(K.elite, inst, m, list[(inst.id + i * 3) % #list + 1])
					m.band = true
				end
			end
			if not way.said and n > 0 then
				way.said = true
				K.say(inst, "There they are. Good blades, and they know how to use them.", "danger")
			end
		end
		if room.kind == "boss" then
			if way.id == "rival" and not way.result then
				way.result = if now < (way.ends or math.huge) then "first" else "late"
				if way.result == "late" then
					inst.secretCut = (inst.secretCut or 0) + T.ahead
					K.say(inst, "Finally! I've softened it up for you. You're welcome.", "info", way.who.name)
				else
					K.say(inst, "Nobody here but you and it. You're first!", "good")
				end
			end
		end
	end

	-- ── the way in ──
	function W.enters(inst: any, player: any)
		local way = inst.way
		if not way then
			return
		end
		local d = WaysOn.DEFS[way.id]
		if not way.set then
			way.set = true
			-- (the clock starts with the first hall, not with the way in's film)
			local halls = #inst.rooms - 1
			local t = if way.id == "rival" then T.race elseif way.id == "breaking" then T.clock else nil
			way.lasts = t and halls * t.hall + t.more or nil
			-- (its sculpture beside the way through, turned to whoever comes in)
			local e: CFrame = inst.layout.entry
			local at = (e * CFrame.new(-8.5, 0, -13)).Position
			local floor = inst.layout.exit and inst.layout.exit.Y or e.Position.Y - 3
			local spot = V3(at.X, floor, at.Z)
			local face = CFrame.lookAt(spot, V3(e.Position.X, floor, e.Position.Z)) * CFrame.Angles(0, math.pi, 0)
			local m = Instance.new("Model")
			m.Name = "WayMark"
			part(m, "Foot", V3(1.2, 5, 5), face * CFrame.new(0, 0.6, 0) * CFrame.Angles(0, 0, math.rad(90)), rgb(70, 72, 88), M.Slate, CYL)
			part(m, "Rim", V3(0.25, 5.3, 5.3), face * CFrame.new(0, 1.15, 0) * CFrame.Angles(0, 0, math.rad(90)), colorOf(way.id), M.Neon, CYL)
			local s = WayShapes.build(way.id, colorOf(way.id))
			s:PivotTo(face * CFrame.new(0, 4.6, 0))
			s.Parent = m
			local bulb = part(m, "Glow", V3(0.6, 0.6, 0.6), face * CFrame.new(0, 1.5, 2.4), colorOf(way.id), M.Neon, BALL)
			lamp(bulb, colorOf(way.id), 20, 1.3)
			m.Parent = inst.layout.model
			way.mark = m
		end
		task.delay(T.say, function()
			if D.of(player) == inst and not inst.done then
				local who, line = WaysOn.say(d.start[1], way.who and way.who.name), WaysOn.say(d.start[2], way.who and way.who.name)
				L.event:FireClient(player, { fx = "story", who = who, line = line, tone = if (d.more or 0) > 0 then "danger" else "info" })
			end
		end)
	end
	-- somebody who isn't anybody's party: they stand there, and nothing hurts them
	local function stand(inst: any, who: any, at: Vector3, face: Vector3): any
		local ok, r = pcall(K.Npcs.responder, "hunter", at + V3(0, 3, 0), face, D.lookFor({ key = "way:" .. tostring(who.name), name = who.name, look = who.look }))
		if not ok or not r or not r.model or not r.model.PrimaryPart then
			return nil
		end
		r.scene, r.fighter = true, false
		r.model.PrimaryPart.Anchored = true
		r.model.Name = tostring(who.name)
		inst.extras = inst.extras or {}
		table.insert(inst.extras, r)
		return r
	end

	function W.tick(inst: any, now: number)
		local way = inst.way
		if not way or inst.done then
			return
		end
		-- (the clock: from the moment the first hall wakes)
		if way.lasts and not way.ends and (inst.rooms[1].state ~= "wait") then
			way.ends = now + way.lasts
			if way.id == "breaking" then
				K.say(inst, string.format("The clock is running: %d:%02d. In time, and the city pays all of it.", math.floor(way.lasts / 60), way.lasts % 60), "danger")
			end
		end
		if way.ends and not way.result then
			local left = way.ends - now
			if way.id == "rival" then
				-- (how far they are, one hall at a time)
				local halls = #inst.rooms - 1
				local k = math.clamp(math.floor((way.lasts - left) / T.race.hall) + 1, 1, halls + 1)
				if left <= 0 then
					way.result = "late"
					way.k = halls + 1
					inst.secretCut = (inst.secretCut or 0) + T.ahead
					K.say(inst, "Boss room! First! Take your time. I'll start without you.", "danger", way.who.name)
					K.tell(inst)
				elseif k ~= way.k then
					way.k = k
					K.tell(inst)
				end
			elseif way.id == "breaking" then
				if left <= 0 then
					way.result = "late"
					K.say(inst, "Too late. It has broken outside, and the wardens are holding the door. Finish it!", "danger", "Radio")
					K.tell(inst)
				elseif left <= 30 and not way.last then
					way.last = true
					K.say(inst, "Thirty seconds!", "danger", "Radio")
				end
			end
		end
		if way.things then
			for i = #way.things, 1, -1 do
				local t = way.things[i]
				local by = nil
				for _, player in K.standing(inst) do
					local p = K.at(player)
					if p and flat(p, t.at) <= T.near and math.abs(p.Y - t.at.Y) < 12 then
						by = player
					end
				end
				if by then
					table.remove(way.things, i)
					pcall(function()
						t.m:Destroy()
					end)
					way.n = (way.n or 0) + 1
					if t.what == "vein" then
						K.crystals(inst, t.at, 1, t.at.Y)
						K.send(inst, "wayBreak", { at = { t.at.X, t.at.Y, t.at.Z }, color = WaysOn.DEFS.vein.color })
						if way.n == way.of and inst.at >= #inst.rooms - 1 then
							K.say(inst, "That was every last vein in the place!", "good")
						end
					else
						K.crystals(inst, t.at, 1, t.at.Y)
						K.send(inst, "wayBreak", { at = { t.at.X, t.at.Y, t.at.Z }, color = WaysOn.DEFS.quiet.color })
					end
					K.tell(inst)
				end
			end
		end
	end

	-- ── whoever is in the cage ──
	function W.captive(inst: any): any
		local way = inst.way
		if not way or way.id ~= "known" or not way.who then
			return nil
		end
		return {
			name = way.who.name, key = "way:" .. tostring(way.who.rel or way.who.name), look = way.who.look, class = "fighter", rank = inst.rank,
			calls = "It's you! It's really you! Get rid of them and get me out of here!", says = "I knew it. I told everybody in here that you'd come. I'll wait outside. Finish it.",
		}
	end

	-- ── the end of it ──
	-- (on a board and a card money is written as the results write it: "9M")
	local function short(n: number): string
		local M = L.S and L.S.Engine and L.S.Engine.Money
		return if M and M.short then M.short(n) .. " won" else K.cash(n)
	end
	function W.payWords(id: string, rank: number, life: any): string
		return WaysOn.payWords(WaysOn.pay(id, rank, life and L.classOf and L.classOf(life) or nil), short, K.scrolls)
	end
	function W.payOf(inst: any, class: string?): any
		local way = inst.way
		local pay = WaysOn.pay(way.id, inst.rank, class)
		return if way.result == "late" then WaysOn.part(pay, WaysOn.LATE) else pay
	end
	function W.chest(inst: any, chest: any)
		local way = inst.way
		local d = WaysOn.DEFS[way.id]
		chest.way = way
		chest.wayName = WaysOn.say(d.chest, way.who and way.who.name)
		local prompt = chest.body:FindFirstChildWhichIsA("ProximityPrompt")
		if prompt then
			prompt.ObjectText = chest.wayName
		end
		-- (its sculpture over the lid: which of the two chests is which)
		local s = WayShapes.build(way.id, colorOf(way.id), 0.55)
		s:PivotTo(CFrame.new(chest.body.CFrame.Position + V3(0, 6, 0)) * chest.body.CFrame.Rotation)
		s.Parent = chest.model
	end
	-- one Hunter's: put into the life; what a chest can't hold (XP, a friend) is named on the pop-up
	function W.open(chest: any, player: any, session: any, life: any, result: any): any
		local inst, way, sim = chest.inst, chest.way, L.sim
		local pay = W.payOf(inst, L.classOf and L.classOf(life) or nil)
		local more = {}
		result.money = pay.money or 0
		result.log = string.format("%s: %s.", chest.wayName, WaysOn.payWords(pay, K.cash, K.scrolls))
		local Craft = require(LifeSim.Games.BitLeveling.Crafting) :: any
		local Forge = require(Hunter:WaitForChild("Forge")) :: any
		if pay.weapon then
			result.loot = { rank = inst.rank, chance = 1, minStars = 2, class = pay.weapon, exact = true, noMats = true, bare = true }
		end
		if pay.crystals or pay.core then
			Forge.gain(life, pay.crystals or 0, inst.rank, pay.core or 0)
		end
		for id, n in pay.parts or {} do
			Craft.addPart(life, id, n)
		end
		if pay.scroll then
			Craft.giveScroll(life, pay.scroll, 1)
		end
		if pay.wear then
			local id = W.wearFor(sim, life, inst.rank, inst.id)
			if id and sim.pack.wearables.give then
				sim.pack.wearables.give(sim, life, id, nil, "Found")
			else
				Forge.gain(life, 6 * inst.rank, inst.rank, 0)
			end
		end
		if pay.bond and way.who and way.who.rel then
			local rel = sim:relationById(life, way.who.rel)
			if rel and rel.alive then
				rel.bond = math.clamp((rel.bond or 50) + pay.bond, 0, 100)
				table.insert(more, { kind = "thing", name = rel.first .. " won't forget this", n = 1, line = string.format("You are closer now: %d out of 100.", rel.bond) })
			end
			life.gw = life.gw or {}
			life.gw.wayKnew = if type(life.gw.wayKnew) == "table" then life.gw.wayKnew else {}
			local k = tostring(way.who.rel)
			life.gw.wayKnew[k] = (tonumber(life.gw.wayKnew[k]) or 0) + 1
		end
		if pay.xp then
			local Prog = L.S.HunterLive and L.S.HunterLive.progress
			if Prog and Prog.grant then
				pcall(Prog.grant, player, session, pay.xp, "way")
			end
			table.insert(more, { kind = "thing", name = string.format("%d Hunter XP", pay.xp), n = 1, line = "What you learned from their champion." })
		end
		return pay, more
	end
	-- something to wear of the Gate's rank they haven't got: one a Hunter can put on now
	function W.wearFor(sim: any, life: any, rank: number, seed: number): string?
		local Wear = sim.pack.wearables
		if not Wear then
			return nil
		end
		local W2 = require(Hunter:WaitForChild("Wearables")) :: any
		local have = {}
		for _, bag in { life.wardrobe or {}, life.gear or {} } do
			for _, id in bag do
				have[id] = true
			end
		end
		local list = {}
		for _, w in W2.list do
			if w.grade == rank and not w.unique and not w.place and not w.event and not w.quest and not w.gift and not have[w.id] then
				local ok, can = pcall(Wear.canWear, sim, life, w)
				if ok and can then
					table.insert(list, w.id)
				end
			end
		end
		table.sort(list)
		return if #list > 0 then list[(seed * 7919) % #list + 1] else nil
	end
	function W.over(inst: any, at: Vector3, floorY: number)
		local way = inst.way
		if not way then
			return
		end
		local d = WaysOn.DEFS[way.id]
		if way.id == "breaking" and not way.result then
			way.result = "first"
		end
		if way.id == "rival" and way.who then
			local r = stand(inst, way.who, V3(at.X + 9, floorY, at.Z + 5), at)
			if r then
				way.stands = r
			end
		end
		local line = if way.result == "late" and d.late then d.late else d.last
		task.delay(4, function()
			if D.instanceOf(inst.id) == inst then
				K.say(inst, WaysOn.say(line, way.who and way.who.name), if way.result == "late" then "info" else "good")
			end
		end)
	end
	-- (for the HUD's corner: what this one is, and how the race or the clock stands)
	function W.view(inst: any): any
		local way = inst.way
		if not way or not way.name then
			return nil
		end
		local out: any = { id = way.id, name = way.name, line = way.line, color = WaysOn.DEFS[way.id].color, late = way.result == "late" or nil }
		if inst.done then
			return out
		end
		if way.id == "rival" and way.ends then
			local halls = #inst.rooms - 1
			out.now = if way.result == "first" then "You got to the boss first" elseif way.result == "late" then way.who.name .. " is at the boss already" else string.format("%s is in hall %d of %d", way.who.name, math.min(way.k or 1, halls), halls)
		elseif way.id == "breaking" and way.ends then
			out.left = if way.result then nil else math.max(0, math.ceil(way.ends - os.clock()))
			out.now = if way.result == "late" then "It broke. Finish it!" else "Before it breaks"
		elseif way.id == "vein" and (way.of or 0) > 0 then
			out.now = string.format("Veins broken: %d", way.n or 0)
		end
		return out
	end

	-- ── the two doors ──
	-- (on open floor each side of EXIT, clear of the chests, and turned to the middle of the hall)
	-- (does a door stand here: nothing solid in it or in front of it, floor under it, and no chest at its foot)
	local function clearAt(inst: any, p: Vector3, way: Vector3): boolean
		for _, chest in inst.chests or {} do
			if flat(chest.body.CFrame.Position, p) < 11 then
				return false
			end
		end
		local model = inst.layout and inst.layout.model
		if not model then
			return true
		end
		local ok, free = pcall(function()
			local over = OverlapParams.new()
			over.FilterType, over.FilterDescendantsInstances = Enum.RaycastFilterType.Include, { model }
			local face = CFrame.lookAt(p, p - way)
			for _, hit in workspace:GetPartBoundsInBox(face * CFrame.new(0, 6.6, -1.5), V3(13, 9.4, 7), over) do
				if hit.CanCollide and hit.Name ~= "ExitGate" then
					return false
				end
			end
			local ray = RaycastParams.new()
			ray.FilterType, ray.FilterDescendantsInstances = Enum.RaycastFilterType.Include, { model }
			for _, sx in { -5, 5 } do
				local under = workspace:Raycast((face * CFrame.new(sx, 4, 0)).Position, V3(0, -7, 0), ray)
				if not under or math.abs(under.Position.Y - p.Y) > 1.6 then
					return false
				end
			end
			return true
		end)
		return not ok or free
	end
	-- (one each side of EXIT, as far from it and as deep in the hall as each other: what is what is seen at a glance.
	-- Where something of the hall's own stands there, both a little further or nearer; and only then one alone)
	function W.spots(inst: any, exit: Vector3): { Vector3 }
		local room = inst.rooms[#inst.rooms]
		local lay = room.layout
		local c, near = lay.center, lay.near or (lay.center + V3(0, 0, lay.size.Y / 2))
		local way = V3(near.X - c.X, 0, near.Z - c.Z)
		way = if way.Magnitude > 1 then way.Unit else V3(0, 0, 1)
		local side = V3(-way.Z, 0, way.X)
		local halfX, halfZ = lay.size.X / 2 - 8, lay.size.Y / 2 - 4
		local function inside(p: Vector3): boolean
			return math.abs(p.X - c.X) <= halfX and math.abs(p.Z - c.Z) <= halfZ
		end
		local good = { {}, {} }
		for _, out in { 20, 22.5, 25, 18, 28, 16 } do
			for _, back in { 2, 5, -1, 8, -5, 11, -9 } do
				local at = {}
				for n, sx in { -1, 1 } do
					local p = exit + side * sx * out + way * back
					if inside(p) and clearAt(inst, p, way) then
						at[n] = p
						table.insert(good[n], p)
					end
				end
				if at[1] and at[2] then
					return { at[1], at[2] }
				end
			end
		end
		local list = {}
		for n, sx in { -1, 1 } do
			list[n] = good[n][1] or exit + side * sx * math.clamp(math.min(20, halfX), 14, 20) + way * 2
		end
		return list
	end
	function W.door(parent: Instance, spot: Vector3, middle: Vector3, o: any): any
		local color = colorOf(o.id)
		local floor = CFrame.lookAt(spot, V3(middle.X, spot.Y, middle.Z)) * CFrame.Angles(0, math.pi, 0) -- (+Z looks at you)
		local m = Instance.new("Model")
		m.Name = "WayDoor"
		local stone, dark = rgb(92, 96, 116), rgb(54, 58, 76)
		for _, sx in { -1, 1 } do
			part(m, "Foot", V3(2.6, 1.2, 2.6), floor * CFrame.new(sx * 5, 0.6, 0), dark, M.Slate)
			part(m, "Post", V3(1.7, 8.6, 1.7), floor * CFrame.new(sx * 5, 5.3, 0), stone, M.Slate)
			part(m, "Line", V3(0.3, 7.2, 0.2), floor * CFrame.new(sx * 5, 5.2, 0.92), color, M.Neon)
			part(m, "Cap", V3(2.3, 0.9, 2.3), floor * CFrame.new(sx * 5, 9.9, 0), dark, M.Slate)
		end
		part(m, "Beam", V3(12.6, 1.4, 2), floor * CFrame.new(0, 10.9, 0), stone, M.Slate)
		part(m, "BeamLine", V3(11, 0.3, 0.2), floor * CFrame.new(0, 10.6, 1.06), color, M.Neon)
		part(m, "Sill", V3(9, 0.3, 3.2), floor * CFrame.new(0, 0.16, 0), dark, M.Slate)
		-- (what is behind it: a sheet of its own light, darker to the middle)
		local veil = part(m, "Veil", V3(8.2, 9.8, 0.25), floor * CFrame.new(0, 5.2, -0.2), color:Lerp(rgb(12, 14, 26), 0.55), M.SmoothPlastic)
		veil.Transparency = 0.22
		local deep = part(m, "Deep", V3(0.2, 7, 7), floor * CFrame.new(0, 4.9, 0) * CFrame.Angles(0, math.rad(90), 0), color:Lerp(rgb(8, 10, 20), 0.72), M.SmoothPlastic, CYL)
		deep.Transparency = 0.25
		local s = WayShapes.build(o.id, color, 1.05)
		s:PivotTo(floor * CFrame.new(0, 5.1, 0.6))
		s.Parent = m
		local bulb = part(m, "Glow", V3(0.7, 0.7, 0.7), floor * CFrame.new(0, 9.8, 1), color, M.Neon, BALL)
		lamp(bulb, color, 26, 1.5)
		-- (the board over it, seen from anywhere in the hall)
		local g = Instance.new("BillboardGui")
		g.Name = "WayBoard"
		g.Size, g.StudsOffsetWorldSpace = UDim2.fromScale(15, 6.4), V3(0, 5.2, 0)
		g.MaxDistance, g.AlwaysOnTop, g.LightInfluence = 170, true, 0
		g.DistanceLowerLimit = 26 -- (it doesn't grow over the screen as you walk up to it)
		g:AddTag("NearBoard") -- (and close to it goes: the prompt has its name and its pay. client/WayMark)
		local bg = Instance.new("Frame")
		bg.Name, bg.Size, bg.BackgroundColor3, bg.BackgroundTransparency, bg.BorderSizePixel = "Board", UDim2.fromScale(1, 1), rgb(14, 18, 34), 0.12, 0
		bg.Parent = g
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.06, 0)
		corner.Parent = bg
		local edge = Instance.new("UIStroke")
		edge.Color, edge.Thickness, edge.Transparency = color, 2, 0.1
		edge.Parent = bg
		local white = rgb(240, 244, 255)
		text(bg, "Name", string.upper(o.name), 0.06, 0.24, color:Lerp(white, 0.35), Enum.Font.GothamBlack)
		text(bg, "Line", o.line, 0.32, 0.26, white, Enum.Font.GothamMedium, true)
		text(bg, "Risk", string.format("%s-RANK  ·  %s danger", o.rank, o.word), 0.6, 0.13, rgb(178, 188, 214), Enum.Font.GothamBold)
		text(bg, "Pay", "Pays: " .. o.pay, 0.76, 0.17, rgb(255, 214, 120), Enum.Font.GothamBold, true)
		g.Parent = bulb
		m.Parent = parent
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "NextGate"
		prompt.ActionText, prompt.ObjectText = "Go straight in", string.format("%s  ·  %s-RANK  ·  %s", o.name, o.rank, o.pay)
		-- (a key of its own: E is EXIT's and the chests')
		prompt.KeyboardKeyCode, prompt.GamepadKeyCode = Enum.KeyCode.J, Enum.KeyCode.DPadRight
		prompt.Exclusivity = Enum.ProximityPromptExclusivity.OnePerButton
		prompt.HoldDuration, prompt.MaxActivationDistance, prompt.RequiresLineOfSight = 0, 9, false
		prompt.Parent = part(m, "Prompt", V3(1, 1, 1), floor * CFrame.new(0, 4, 1.4), color, M.SmoothPlastic)
		;(prompt.Parent :: BasePart).Transparency = 1
		return { model = m, prompt = prompt, at = (floor * CFrame.new(0, 0, 0.4)).Position }
	end
	return W
end
Ways.LETTERS = NAMES

return Ways
