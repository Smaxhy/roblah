--[[
	THE YOUNG HUNTER'S GATES (E and D; server/HunterLive/Dungeon calls it). "Game feels a little boring early on,
	dungeon wise, especially as a low level." Three things, from a life's third Gate on (First has the two before it):

	1. A GATE IN A MOOD (Early.MOODS): the twist of an E or D Gate is one you see and feel, not a number: all of them
	   half as big and twice as many, a few great slow ones, every fall goes off and takes the next one with it, every
	   fourth leaves a crystal, or your feet are light. Said on the way in like every twist.
	2. THE DARE (Early.DARES): by the way out of the first won hall lies a ring of light with a sign over it. Step in
	   and the next fight is a dare: all of them at once, a giant among them, against the clock, or with most of your
	   Health left. Win and a chest drops there and then, with a crystal, and it is a star toward the DOUBLE RANK-UP
	   (Engine/HunterWorld.leapGate). Lose it and nothing happens. Walk past and nothing happens either. Once a Gate.
	3. A WON HALL PAYS: one that leaves no chest leaves a crystal.

		Early.mood(seed) -> twist            one of MOODS (Dungeon.twistsFor: E and D)
		Early.pick(inst, room) -> id?        which dare the room after this one can have (nil: none)
		Early.install(X) -> {
			born(inst, m)                    something came out: its size
			waves(inst, room)                the dare's: before they come out
			wake(inst, room)                 a hall or the boss's room wakes
			step(inst, room, now)            while they fight
			rest(inst, now, dt)              between fights: the ring
			cleared(inst, room, now)         a fight is won: -> true if it paid
			line(inst) -> string?            a few words for the HUD
		}
	  X: DungeonGoals.install's hands, and L (rush), D (joinable things).

	THE RULES: the server alone decides; nothing is solid; seconds, never frames; what a dare asks is the same for
	everybody in there, and never looks at how strong they are.
]]
local V3, rgb, M = Vector3.new, Color3.fromRGB, Enum.Material
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Early = {}
Early.TUNE = {
	upTo = 2, -- (ranks with moods: E and D)
	dareTo = 3, -- (and with the dare: C too)
	ring = 4.2, stand = 0.7, -- studs, seconds
	burst = { reach = 13, share = 0.34, big = 0.1, after = 0.16, most = 14 },
	every = 4, -- (the gold mood: each so-manieth leaves a crystal)
	fleet = 1.22,
	rush = 1.85, rushFor = 9, wait = 2, -- (between fights, and before the first)
	clock = { 38, 46, 52 }, -- (a hall, by rank)
	bossClock = { easy = 60, normal = 80, crisis = 105, extreme = 170 },
	kept = 0.5, -- (of your Health, at the end)
	giant = { size = 1.7, hp = 3.2, dmg = 1.25 },
}
Early.MOODS = {
	{ id = "pint", name = "Pint-sized", line = "They are half as big in here. There are also twice as many.", hp = 0.48, dmg = 0.75, pack = 4, size = 0.66 },
	{ id = "giants", name = "Big ones", line = "Only a few of them, and every one is huge.", hp = 1.55, dmg = 1.1, pack = -2, size = 1.38, drops = 1.8 },
	{ id = "burst", name = "Short fuses", line = "They blow up when they fall. Drop one next to the others.", burst = true },
	{ id = "gold", name = "Gold fever", line = "Every fourth one you drop leaves a crystal.", gold = true },
	{ id = "fleet", name = "Light feet", line = "The air is thin in here. You run much faster.", fleet = true },
	{ id = "hoard", name = "Hoard", line = "There are many more chests in here.", chests = 30 },
}
Early.DARES = {
	horde = { name = "All at once", ask = "Fight the whole next hall at once", sign = "feud", hall = true },
	giant = { name = "Bring the big one", ask = "A giant joins the next hall", sign = "champion", hall = true },
	clock = { name = "Beat the clock", ask = "Win the next fight in %d seconds", sign = "breaking", hall = true, boss = true },
	kept = { name = "Don't get hit", ask = "End the next fight with half your Health", sign = "arms", hall = true, boss = true },
}
local ORDER = { "clock", "giant", "kept", "horde" }
Early.ORDER = ORDER
local GOLD = rgb(255, 196, 84)

function Early.mood(seed: number): any
	-- (one after another, and a new order every time round: never the same two Gates running)
	for _, t in Early.MOODS do
		if t.id == Early.forceMood then
			return t -- (tests and films)
		end
	end
	local n = #Early.MOODS
	local s = math.floor(math.abs(tonumber(seed) or 1))
	return Early.MOODS[(s * 7 + math.floor(s / n) * 3) % n + 1]
end

-- (a hall with a task, a guardian, a ride, a captive or a rule of its own is busy enough)
local PLAIN = { hazard = true, ambush = true, surge = true }
function Early.pick(inst: any, room: any): string?
	local n = (inst.id or 0) * 5 + (room.index or 1)
	if room.kind == "boss" then
		return if n % 2 == 0 then "clock" else "kept"
	elseif room.kind ~= "halls" or room.mid or room.alt or room.champion or room.task or room.captive or room.split or (room.layout or {}).fork
		or (room.event ~= nil and not PLAIN[room.event]) or #((room.layout or {}).spawns or {}) < 4 then
		return nil
	end
	local id = ORDER[n % #ORDER + 1]
	-- (a hall made for a move, or with something else going on: nothing more is put into it)
	return if room.turn and not Early.DARES[id].boss then (if n % 2 == 0 then "clock" else "kept") else id
end

function Early.install(X: any): any
	local T = Early.TUNE
	local WayShapes = require((_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("WayShapes")) :: any
	local E: any = { Early = Early }

	local function moodOf(inst: any, key: string): any
		for _, t in inst.twists or {} do
			if t[key] then
				return t
			end
		end
		return nil
	end
	local function flat(a: Vector3, b: Vector3): number
		return V3(a.X - b.X, 0, a.Z - b.Z).Magnitude
	end
	local function alive(room: any): { any }
		local out = {}
		for _, m in room.monsters or {} do
			if X.hp(m) > 0 and m.model and m.model.PrimaryPart then
				table.insert(out, m)
			end
		end
		return out
	end
	local function posOf(m: any): Vector3
		return m.model.PrimaryPart.CFrame.Position
	end
	local function near(inst: any, at: Vector3): any
		local who, best = nil, math.huge
		for _, p in X.standing(inst) do
			local a = X.at(p)
			if a and flat(a, at) < best then
				who, best = p, flat(a, at)
			end
		end
		return who, best
	end
	local function boom(inst: any, at: Vector3, radius: number, c: Color3, what: string)
		X.send(inst, "turn", { what = what, at = { at.X, at.Y, at.Z }, radius = radius, color = { math.floor(c.R * 255), math.floor(c.G * 255), math.floor(c.B * 255) } })
	end
	local function resize(m: any, k: number)
		m.sizeBy = k
		pcall(function()
			m.model:ScaleTo(k)
		end)
		m.bulk = (m.def.size or 1) * k
		m.baseHip = m.hum.HipHeight
		pcall(function()
			(require(script.Parent.Footing) :: any).fit(m)
		end)
	end

	function E.born(inst: any, m: any)
		local t = moodOf(inst, "size")
		if t and not m.boss and not m.mid then
			resize(m, t.size)
		end
	end

	-- ── what a mood does while they fight ──
	local function goOff(inst: any, room: any, at: Vector3)
		boom(inst, at + V3(0, 1, 0), T.burst.reach, rgb(255, 128, 66), "burst")
		local who = near(inst, at)
		for _, o in alive(room) do
			if flat(posOf(o), at) <= T.burst.reach then
				X.hurt(o, o.hum.MaxHealth * (if o.boss or o.mid then 0.02 elseif o.elite then T.burst.big else T.burst.share), who)
			end
		end
	end
	local function fallen(inst: any, room: any, now: number)
		local burst, gold = moodOf(inst, "burst"), moodOf(inst, "gold")
		if not burst and not gold then
			return
		end
		room.seenBy = room.seenBy or {}
		for _, m in room.monsters or {} do
			if X.hp(m) > 0 then
				if m.model and m.model.PrimaryPart then
					room.seenBy[m] = posOf(m)
				end
			elseif room.seenBy[m] then
				local at = room.seenBy[m]
				room.seenBy[m] = nil
				if m.boss or m.mid then
					continue
				end
				if gold then
					inst.goldFalls = (inst.goldFalls or 0) + 1
					if inst.goldFalls % T.every == 0 then
						boom(inst, at + V3(0, 2, 0), 7, GOLD, "pop")
						X.crystals(inst, at, 1, room.layout.floorY or at.Y)
					end
				elseif (room.bursts or 0) < T.burst.most then
					room.bursts = (room.bursts or 0) + 1
					room.fuses = room.fuses or {}
					table.insert(room.fuses, { at = at, t = now + T.burst.after })
				end
			end
		end
		for i = #(room.fuses or {}), 1, -1 do
			if now >= room.fuses[i].t then
				goOff(inst, room, table.remove(room.fuses, i).at)
			end
		end
	end

	-- ── THE DARE ──
	local function secondsFor(inst: any, room: any): number
		if room.kind == "boss" then
			local ease = X.easeId and X.easeId(inst)
			return T.bossClock[ease or "extreme"] or T.bossClock.normal
		end
		return T.clock[math.clamp(inst.rank, 1, #T.clock)]
	end
	local function words(d: any, secs: number): string
		return if string.find(d.ask, "%%d") then string.format(d.ask, secs) else d.ask
	end
	local function clear(inst: any)
		local dare = inst.dare
		if dare and dare.model then
			pcall(function()
				dare.model:Destroy()
			end)
			dare.model = nil
		end
	end
	-- the ring: on open floor by the way out, beside the way and never on it
	local function place(inst: any, room: any, nxt: any, id: string)
		local L = room.layout
		local door, from = L.far or L.center, L.near or L.center
		local way = V3(door.X - from.X, 0, door.Z - from.Z)
		way = if way.Magnitude > 1 then way.Unit else V3(0, 0, -1)
		local at, best = nil, math.huge
		for _, s in L.spawns do
			local to = V3(s.X - door.X, 0, s.Z - door.Z)
			local off = (to - way * to:Dot(way)).Magnitude
			local v = to.Magnitude + (if off < 7 then 30 else 0) + (if to.Magnitude < 10 then 20 else 0)
			if v < best then
				at, best = V3(s.X, L.floorY or s.Y, s.Z), v
			end
		end
		if not at then
			return
		end
		local d = Early.DARES[id]
		local model = Instance.new("Model")
		model.Name = "TheDare"
		local function disc(name: string, r: number, h: number, y: number, c: Color3, mat: Enum.Material, tr: number): Part
			local p = Instance.new("Part")
			p.Name = name
			p.Shape = Enum.PartType.Cylinder
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
			p.Size = V3(h, r * 2, r * 2)
			p.CFrame = CFrame.new(at + V3(0, y, 0)) * CFrame.Angles(0, 0, math.pi / 2)
			p.Color, p.Material, p.Transparency = c, mat, tr
			p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
			p.Parent = model
			return p
		end
		disc("Rim", T.ring, 0.16, 0.09, GOLD, M.Neon, 0.25)
		disc("Stone", T.ring - 0.35, 0.2, 0.11, rgb(46, 42, 52), M.Slate, 0)
		disc("Inner", T.ring * 0.55, 0.22, 0.12, GOLD, M.Neon, 0.45)
		disc("Heart", T.ring * 0.55 - 0.25, 0.24, 0.13, rgb(46, 42, 52), M.Slate, 0)
		local sign = WayShapes.build(d.sign, GOLD, 0.62)
		sign:PivotTo(CFrame.lookAt(at + V3(0, 5, 0), at + V3(0, 5, 0) - way))
		sign.Parent = model
		local post = disc("Post", 0.3, 0.3, 7.6, GOLD, M.SmoothPlastic, 1)
		local lamp = Instance.new("PointLight")
		lamp.Color, lamp.Range, lamp.Brightness, lamp.Shadows = GOLD, 16, 1.2, false
		lamp.Parent = post
		local g = Instance.new("BillboardGui")
		g.Name = "DareLabel"
		g.Size = UDim2.fromOffset(280, 44)
		g.StudsOffsetWorldSpace = V3(0, 1, 0)
		g.MaxDistance = 75
		g.LightInfluence = 0
		g.AlwaysOnTop = true
		local secs = secondsFor(inst, nxt)
		for i, row in { { "A DARE: " .. string.upper(d.name), 17, GOLD, 22 }, { words(d, secs), 14, rgb(240, 240, 246), 20 } } do
			local t = Instance.new("TextLabel")
			t.Name = "Line" .. i
			t.BackgroundTransparency = 1
			t.Position = UDim2.fromOffset(0, (i - 1) * 22)
			t.Size = UDim2.new(1, 0, 0, row[4] :: number)
			t.Font = Enum.Font.GothamBold
			t.Text, t.TextSize, t.TextColor3 = row[1] :: string, row[2] :: number, row[3] :: Color3
			t.TextStrokeTransparency = 0.4
			t.Parent = g
		end
		g.Parent = post
		model.Parent = X.folder
		inst.dare = { id = id, room = room.index, to = nxt.index, at = at, model = model, t = 0, state = "open", secs = secs, d = d }
		X.say(inst, string.format("A ring by the way out: step in for a dare. Win it for a chest%s.", if inst.rank <= T.dareTo then " and a star" else ""), "party", "A dare")
	end

	function E.rest(inst: any, now: number, dt: number)
		local dare = inst.dare
		if not dare or dare.state ~= "open" or inst.done then
			return
		end
		if inst.state ~= "cleared" or inst.at > dare.to then
			dare.state = "passed"
			clear(inst)
			return
		end
		local who, d = near(inst, dare.at)
		dare.t = if who and d <= T.ring then dare.t + dt else 0
		if dare.t >= T.stand then
			dare.state, dare.taken = "on", now
			clear(inst)
			boom(inst, dare.at + V3(0, 2, 0), 9, GOLD, "pop")
			X.say(inst, words(dare.d, dare.secs) .. ". You're on!", "party", "A dare")
			X.tell(inst)
		end
	end
	local function on(inst: any, room: any): any
		local dare = inst.dare
		return if dare and dare.state == "on" and dare.to == room.index then dare else nil
	end
	function E.waves(inst: any, room: any)
		local dare = on(inst, room)
		if dare and dare.id == "horde" and room.waves and #room.waves > 1 then
			-- (everything that would have come, now: as many as the hall has room for)
			local all = 0
			for _, w in room.waves do
				all += w
			end
			room.waves = { math.min(all, #room.layout.spawns) }
		end
	end
	function E.wake(inst: any, room: any)
		if moodOf(inst, "fleet") and X.L.rush then
			task.delay(0.2, function()
				for _, p in if inst.done then {} else X.standing(inst) do
					pcall(X.L.rush, p, T.fleet, 240)
				end
			end)
		end
		local dare = on(inst, room)
		if not dare then
			if inst.dare and inst.dare.state == "open" then
				inst.dare.state = "passed"
				clear(inst)
			end
			return
		end
		dare.from = nil
		if dare.id == "giant" then
			local best = nil
			for _, m in alive(room) do
				if not m.elite and not m.mid and not m.boss and (best == nil or (m.def.size or 1) > (best.def.size or 1)) then
					best = m
				end
			end
			if best then
				resize(best, T.giant.size)
				best.hum.MaxHealth *= T.giant.hp
				best.hum.Health = best.hum.MaxHealth
				best.lastHp = best.hum.Health
				best.def = table.clone(best.def)
				best.def.dmg *= T.giant.dmg
				best.giant = true
			end
		end
	end
	local function over(inst: any, dare: any, why: string)
		dare.state = "lost"
		X.say(inst, why, "info", "A dare")
		X.tell(inst)
	end
	function E.step(inst: any, room: any, now: number)
		fallen(inst, room, now)
		local dare = on(inst, room)
		if not dare then
			return
		end
		-- (the clock runs once they can be fought: a boss's entrance is not on it)
		if dare.from == nil then
			if room.holdUntil and now < room.holdUntil then
				return
			end
			dare.from = now
		end
		if dare.id == "clock" and now - dare.from > dare.secs then
			over(inst, dare, "Time's up. No harm done. Finish it anyway.")
		end
	end
	function E.line(inst: any): string?
		local dare = inst.dare
		if not dare or dare.state ~= "on" then
			return nil
		elseif dare.id == "clock" then
			return string.format("Dare: %d seconds left", math.max(0, math.ceil(dare.secs - (if dare.from then os.clock() - dare.from else 0))))
		elseif dare.id == "kept" then
			return "Dare: keep half your Health"
		end
		return "Dare: " .. string.lower(dare.d.name)
	end

	local function whole(inst: any): boolean
		local n = 0
		for p, st in inst.players do
			if st == "down" then
				return false
			elseif st == "in" then
				local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
				if not h or h.Health < h.MaxHealth * T.kept then
					return false
				end
				n += 1
			end
		end
		return n > 0
	end
	function E.cleared(inst: any, room: any, _now: number): boolean
		local paid = false
		local dare = on(inst, room)
		if dare then
			if dare.id == "kept" and not whole(inst) then
				over(inst, dare, "More than half of it gone. The dare is off.")
			else
				dare.state = "won"
				inst.dareWon = true
				local L = room.layout
				-- (where the last of them fell is where you are)
				local at = L.center
				pcall(X.chest, inst, at + V3(0, 0, 6), L.floorY, false)
				X.crystals(inst, at, 4, L.floorY or at.Y)
				boom(inst, at + V3(0, 3, 0), 12, GOLD, "pop")
				X.say(inst, "You won the dare! A chest, and a star when you clear the Gate.", "good", "A dare")
				paid = true
			end
		end
		-- the ring for the next one: once a Gate, and only from a hall
		local nxt = inst.rooms[room.index + 1]
		-- (a Gate with a hall made for a new move: the boss's dare only. Nor with the one that got away in there)
		if E.may(inst) and room.kind == "halls" and nxt and not (inst.lesson and nxt.kind ~= "boss") and not inst.ga and not inst.gaRun and not (inst.gaPlan and inst.gaPlan.what ~= "none") and not inst.dare and room.event ~= "ride" and not room.layout.fork then
			local id = Early.pick(inst, nxt)
			local force = Early.forceDare and Early.DARES[Early.forceDare]
			if force and (if nxt.kind == "boss" then force.boss else force.hall) then
				id = Early.forceDare
			end
			if id then
				place(inst, room, nxt, id)
			end
		end
		return paid
	end
	-- (not in a first Gate or a second, a story's, a trial's, a practice, a Red Gate or a Double Dungeon)
	function E.may(inst: any): boolean
		return inst.raid == true and inst.kind == "raid" and inst.rank <= T.dareTo and not inst.maiden and inst.fresh == nil and not inst.storyDef and not inst.trial and not inst.forest and not inst.practice
	end
	return E
end

return Early
