--[[
	WHAT IS UNDER THE LOOSE STONE (every raid Gate but a life's first one: server/HunterLive/Dungeon)

	One hall of every Gate has a loose slab in its floor, off the way through, a thread of light in its
	cracks. Nothing on the HUD says so. Stand on it when the hall is quiet and it slides off a small
	pit with TWO lights in it, and the party takes ONE: the first to stand by a light takes it for
	everybody, and the other goes out. So every Gate has something to find and something to choose.

	Secrets.LIST: the pairs (a = the gold light, always crystals; b = the other).
	  blood  a third and more of everyone's Health back, now
	  name   the boss's true name: it is met with a twentieth of its Health gone
	  road   the drawing of the next hall: its first wave is a third smaller
	Secrets.install(X) -> { place(inst), step(inst, now, dt) }
	  X = { crystals(inst, at, n, floorY), say(inst, line, tone, who?), heal(inst, player, share),
	        standing(inst) -> { Player }, at(player) -> Vector3?, model(inst) -> Instance }
]]
local V3, rgb, M = Vector3.new, Color3.fromRGB, Enum.Material
local BALL = Enum.PartType.Ball

local Secrets = {}
Secrets.OPEN, Secrets.TAKE, Secrets.CUT, Secrets.HEAL = 1.6, 1.2, 0.05, 0.4
Secrets.LIST = {
	blood = { name = "Warmth", color = rgb(110, 230, 140), line = "It goes through you like soup. Everyone stands up straighter." },
	name = { name = "The boss's name", color = rgb(200, 120, 255), line = "You say it out loud. Somewhere further in, something flinches." },
	road = { name = "A drawing of the next hall", color = rgb(110, 200, 255), line = "It shows where they wait. Half of them won't get the chance." },
}
local ORDER = { "blood", "name", "road" }
Secrets.GOLD = { name = "Crystals", color = rgb(255, 206, 90), line = "Heavier than they look. Whoever hid them isn't coming back." }

local function part(model: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Size, p.CFrame, p.Color, p.Material = size, cf, color, mat
	if shape then
		p.Shape = shape
	end
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = model
	return p
end
local function words(p: BasePart, text: string, color: Color3, far: number): TextLabel
	local g = Instance.new("BillboardGui")
	g.Name = "SecretLabel"
	g.Size = UDim2.fromOffset(170, 24)
	g.StudsOffsetWorldSpace = V3(0, 3, 0)
	g.MaxDistance = far
	g.LightInfluence = 0
	g.AlwaysOnTop = true
	local t = Instance.new("TextLabel")
	t.Name = "Words"
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.TextScaled = true
	t.Font = Enum.Font.GothamBold
	t.Text = text
	t.TextColor3 = color
	t.TextStrokeTransparency = 0.45
	t.Parent = g
	g.Parent = p
	return t
end
local function flat(a: Vector3, b: Vector3): number
	return V3(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

-- which hall holds it: never the first (nobody looks down yet), never one with rules of its own
function Secrets.hall(inst: any): any
	local can = {}
	for i, room in inst.rooms do
		if i > 1 and room.kind == "halls" and not room.mid and not room.alt and not room.layout.islands and not room.layout.grove and not room.shift and #(room.layout.spawns or {}) >= 4 then
			table.insert(can, room)
		end
	end
	return can[inst.id * 7 % math.max(1, #can) + 1]
end

function Secrets.install(X: any): any
	local H: any = {}
	function H.place(inst: any)
		if not inst.raid or inst.secret or inst.maiden or #inst.rooms < 3 then
			return
		end
		local room = Secrets.hall(inst)
		if not room then
			return
		end
		local L = room.layout
		-- (the open spot furthest off the line from door to door)
		local a, b = L.near or L.center, L.far or L.center
		local dir = V3(b.X - a.X, 0, b.Z - a.Z)
		dir = if dir.Magnitude > 1 then dir.Unit else V3(0, 0, -1)
		local at, best = nil, -1
		for _, s in L.spawns do
			local to = V3(s.X - a.X, 0, s.Z - a.Z)
			local off = (to - dir * to:Dot(dir)).Magnitude
			if off > best then
				at, best = V3(s.X, L.floorY or s.Y, s.Z), off
			end
		end
		if not at then
			return
		end
		local m = Instance.new("Model")
		m.Name = "LooseStone"
		local turn = CFrame.new(at) * CFrame.Angles(0, inst.id % 7 * 0.4, 0)
		local slab = part(m, "Slab", V3(5.4, 0.3, 5.4), turn * CFrame.new(0, 0.16, 0) * CFrame.Angles(0, 0, 0.02), rgb(116, 112, 118), M.Slate)
		local seam = part(m, "Seam", V3(5.9, 0.06, 5.9), turn * CFrame.new(0, 0.06, 0), rgb(255, 214, 130), M.Neon)
		seam.Transparency = 0.25
		m.Parent = X.model(inst)
		inst.secret = { room = room.index, at = at, turn = turn, m = m, slab = slab, seam = seam, t = 0, state = "shut", b = ORDER[inst.id % #ORDER + 1] }
	end
	local function open(inst: any, s: any, room: any)
		s.state = "open"
		s.slab.CFrame = s.turn * CFrame.new(4.6, 0.5, 0.6) * CFrame.Angles(0, 0.3, -0.16)
		s.seam.Color, s.seam.Transparency = rgb(24, 20, 28), 0
		s.seam.Material = M.SmoothPlastic
		s.lights = {}
		for k, def in { Secrets.GOLD, Secrets.LIST[s.b] } do
			local side = if k == 1 then -1 else 1
			local p = s.turn * CFrame.new(side * 6.5, 2.6, 0)
			local ball = part(s.m, "Light", V3(1.5, 1.5, 1.5), p, def.color, M.Neon, BALL)
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Brightness, l.Shadows = def.color, 14, 1.3, false
			l.Parent = ball
			local ring = part(s.m, "Ring", V3(5, 0.08, 5), CFrame.new(p.Position.X, s.at.Y + 0.1, p.Position.Z), def.color, M.Neon)
			ring.Transparency = 0.75
			s.lights[k] = { p = ball, ring = ring, at = p.Position, t = 0, def = def, words = words(ball, def.name, def.color, 60) }
		end
		X.say(inst, if inst.secretBoth then "There's a hollow under it, and two lights. Nobody has written down that you can only take one." else "There's a hollow under it, and two lights. They won't both last: take one.", "party")
		room.secretSeen = true
	end
	local function take(inst: any, s: any, room: any, k: number)
		-- (inst.secretBoth: in a hall on no map both are yours, one after the other: DungeonWays)
		local l1 = s.lights[k]
		s.state = if inst.secretBoth and not s.took then "open" else "gone"
		s.took = if k == 1 then "gold" else s.b
		local L = room.layout
		for _, l in if s.state == "open" then { l1 } else s.lights do
			l.p:Destroy()
			l.ring:Destroy()
			l.off = true
		end
		X.say(inst, s.lights[k].def.line, "party")
		if k == 1 then
			X.crystals(inst, s.at, 3, L.floorY or s.at.Y)
		elseif s.b == "blood" then
			for _, player in X.standing(inst) do
				X.heal(inst, player, Secrets.HEAL)
			end
		elseif s.b == "name" then
			inst.secretCut = Secrets.CUT
		elseif s.b == "road" then
			for i = room.index + 1, #inst.rooms do
				local nx = inst.rooms[i]
				if nx.kind == "halls" and nx.state == "wait" then
					nx.fewer = 0.67
					break
				end
			end
		end
	end
	function H.step(inst: any, _now: number, dt: number)
		local s = inst.secret
		if not s or s.state == "gone" or inst.done then
			return
		end
		local room = inst.rooms[s.room]
		if not room or room.state ~= "cleared" then
			return -- (not while they fight on it)
		end
		local near = math.huge
		local here = {}
		for _, player in X.standing(inst) do
			local p = X.at(player)
			if p then
				table.insert(here, p)
				near = math.min(near, flat(p, s.at))
			end
		end
		if s.state == "shut" then
			-- (seen from close by only: a word over it when you are nearly on it)
			if near <= 16 and not s.words then
				s.words = words(s.slab, "Loose...", rgb(255, 226, 170), 26)
			end
			s.t = if near <= 4.5 then s.t + dt else 0
			if s.t >= Secrets.OPEN then
				if s.words then
					s.words.Text = ""
				end
				open(inst, s, room)
			end
			return
		end
		for k, l in s.lights do
			local d = math.huge
			for _, p in here do
				d = math.min(d, flat(p, l.at))
			end
			l.t = if d <= 3 and not l.off then l.t + dt else 0
			if l.t >= Secrets.TAKE then
				take(inst, s, room, k)
				return
			end
		end
	end
	return H
end

return Secrets
