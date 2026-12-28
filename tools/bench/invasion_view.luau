--[[
	THE MONARCH INVASION AS A PLAYER SEES IT, in the real city, for tools/front/film.py:
		lune run tools/bench/invasion_record -- rec.json corrow        (what one screen was told, once)
		lune run tools/bench/invasion_view -- <outdir> rec.json <seconds...>
	Seconds are the record's own. After each frame its words and bars too (<name>.gui.json).
	FROM=46: hurry to that second first   FILM=1: the seconds count from the scene's start (client/Invasion/Duel)
	DEVICE=phone|tall|pc   LOW=1: a weak device   EYE=over: from the side, from far   EYE=ruin: at the first building that falls   BACK=n: studs behind you
	ONLY=a,b: these parts of client/Invasion only   HIT=1: you strike it, now and then
	WEAPON=<base>: what you (and so the star of the scene) hold   OWN=<gear id>: the plate has it for you
]]
local process = require("@lune/process")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local roblox = require("@lune/roblox") :: any
local Stage = require("../../tests/stage_env")
local Dump = require("../../tests/stage_dump")
local Loader = require("../../tests/loader")
local V, CF = roblox.Vector3.new, roblox.CFrame
local args = {}
for _, a in process.args do
	if a ~= "--" then
		table.insert(args, a)
	end
end
local OUT, rec = args[1], serde.decode("json", fs.readFile(args[2]))
fs.writeDir(OUT)
Dump.meshes = OUT .. "/mesh"
local env = Stage.new({ device = process.env.DEVICE or "pc", loud = true })
Dump.kit(env)
Loader.globals.OverlapParams = Loader.globals.OverlapParams or { new = function()
	return {}
end }
-- (the world's clock runs with the record: a second of it is a second of the stage)
local shift = 0
pcall(roblox.implementMethod, "Workspace", "GetServerTimeNow", function()
	return env.now + shift
end)
env.load("UI", "Theme").apply({ style = "hunter" })
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local c0 = os.clock()
local world = roblox.Instance.new("Folder")
world.Name = "HunterLive"
world.Parent = env.workspace
local Map = Loader.require(server.HunterLive.Map)
local city = Map.build(world)
local at = V(rec.at[1], rec.at[2], rec.at[3])
-- (Lune keeps a Position that was written apart from the CFrame: half of the houses stood at the middle of the
-- world and were thrown away below, so no picture showed a house near the fight)
for _, d in city:GetDescendants() do
	if d:IsA("BasePart") and d.CFrame.Position.Magnitude < 1e-3 then
		local ok, p = pcall(function()
			return d.Position
		end)
		if ok and p and p.Magnitude > 1e-3 then
			d.CFrame = CF.new(p) * d.CFrame.Rotation
		end
	end
end
-- (what is near it, and big things a little further: the rest would only take time)
for _, b in Map.buildings do
	if (V(b.center.X, 0, b.center.Z) - V(at.X, 0, at.Z)).Magnitude > 620 then
		b.model:Destroy()
		if b.far then
			b.far:Destroy()
		end
	end
end
for _, m in city:GetDescendants() do
	if m:IsA("BasePart") and m.Parent and m.Size.X < 300 and m.Size.Z < 300 then
		local p = m.CFrame.Position
		if (V(p.X, 0, p.Z) - V(at.X, 0, at.Z)).Magnitude > 640 then
			m:Destroy()
		end
	end
end
for _, d in city:GetDescendants() do
	if d:IsA("BasePart") and d:GetAttribute("WorldRole") and d.Transparency >= 1 then
		d.Transparency = 0
	end
end
print(string.format("city %.1f s", os.clock() - c0))
if process.env.LOW then
	pcall(function()
		env.load("Graphics").quality = "low"
	end)
	pcall(function()
		env.load("CombatFx").tier = function()
			return "low"
		end
	end)
end
local Actors = env.load("Actors")
local cast = {}
local function monster(kind: string, o: any, where: any): any
	local a = Actors.monster(world, kind, o)
	if a then
		a:place(where)
		table.insert(cast, a)
	end
	return a
end
-- (whoever the scene builds for itself is settled with the rest: it steps them)
local extras = {}
for _, make in { "double", "monster", "person" } do
	local f = Actors[make]
	Actors[make] = function(...)
		local a = f(...)
		if a then
			table.insert(extras, a)
		end
		return a
	end
end
-- (what a ray would meet: the city's own parts near the place, as boxes)
local solid = {}
for _, d in city:GetDescendants() do
	if d:IsA("BasePart") and d.Transparency < 0.9 and math.max(d.Size.X, d.Size.Y, d.Size.Z) > 1.6 then
		local p = d.CFrame.Position
		if (V(p.X, 0, p.Z) - V(at.X, 0, at.Z)).Magnitude - math.max(d.Size.X, d.Size.Z) / 2 < 150 then
			table.insert(solid, { part = d, inv = d.CFrame:Inverse(), half = d.Size / 2 })
		end
	end
end
local function ray(from: any, along: any): number?
	local best = nil
	for _, q in solid do
		if q.part.Parent then
			local o = q.inv * from
			local e = (q.inv * (from + along)) - o
			local t0, t1 = 0, best or 1
			for _, axis in { "X", "Y", "Z" } do
				local a, b, h = o[axis], e[axis], q.half[axis]
				if math.abs(b) < 1e-9 then
					if math.abs(a) > h then
						t0, t1 = 1, 0
						break
					end
				else
					local x, y = (-h - a) / b, (h - a) / b
					if x > y then
						x, y = y, x
					end
					t0, t1 = math.max(t0, x), math.min(t1, y)
					if t0 > t1 then
						break
					end
				end
			end
			if t0 <= t1 and t0 > 1e-6 then
				best = t0
			end
		end
	end
	return best and best * along.Magnitude
end
local me = Actors.person(world, { name = "Tester", preset = "commander", weapon = { base = process.env.WEAPON or "moonlit_katana", stars = 4 }, rank = 3, class = "fighter" })
table.insert(cast, me)
local FAR = tonumber(process.env.FAR) or 44
local out = V(math.sin(-0.3), 0, math.cos(-0.3))
do
	-- (the way with the least in front of the lens)
	local tall = {}
	for _, d in city:GetDescendants() do
		if d:IsA("BasePart") and d.Size.Y > 3 and d.Transparency < 0.9 then
			local p = d.CFrame.Position
			if (V(p.X, 0, p.Z) - V(at.X, 0, at.Z)).Magnitude < 300 and p.Y + d.Size.Y / 2 > 6 then
				table.insert(tall, { p = p, r = math.min(math.max(d.Size.X, d.Size.Z) / 2, 60), top = p.Y + d.Size.Y / 2 })
			end
		end
	end
	local best, least = 0, math.huge
	for turn = 0, 345, 15 do
		local w = V(math.sin(math.rad(turn)), 0, math.cos(math.rad(turn)))
		local lens = at + w * (FAR + 16)
		local n = 0
		for _, q in tall do
			local rel = q.p - lens
			local along = -(rel.X * w.X + rel.Z * w.Z)
			local off = math.abs(rel.X * w.Z - rel.Z * w.X)
			if along > -4 and along < 260 and off < q.r + 2 + along * 0.25 then
				local need = 8 + along * 0.3 -- (what stands lower than this hides nothing of the sky)
				if q.top > need then
					n += (if along < 90 then 3 else 1) * math.min(3, (q.top - need) / 12)
				end
			end
		end
		if n < least then
			best, least = turn, n
		end
	end
	-- (in front of the Monarch, as it looks when it has landed: a fight is seen from there)
	local faces = nil
	for _, b in rec.body do
		if not faces and b.at[2] < rec.floor + 60 then
			faces = math.deg(b.yaw) + 180
		end
	end
	local turn = math.rad(tonumber(process.env.DIR) or faces or best)
	out = V(math.sin(turn), 0, math.cos(turn))
	-- (does every building of the record stand in this city?)
	for _, q in rec.said do
		local r = q.d.monarch and q.d.monarch.ruin
		if r then
			local near, far = nil, math.huge
			for _, b in Map.buildings do
				local d = (V(b.center.X, 0, b.center.Z) - V(r.at[1], 0, r.at[3])).Magnitude
				if d < far then
					near, far = b, d
				end
			end
			local seen, all = 0, 0
			for _, d in near.model:GetDescendants() do
				if d:IsA("BasePart") then
					all += 1
					seen += if d.Transparency < 0.95 then 1 else 0
				end
			end
			print(string.format("falls at %.1f: %s, %.0f studs off, %d of %d parts to be seen, in the world: %s, center %s", r.falls - rec.t0, tostring(near.model.Name), far, seen, all, tostring(near.model.Parent and near.model.Parent.Name), tostring(near.center)))
		end
	end
	print("seen from", math.deg(turn), "in the way", least, "of", #tall)
end
local stand = at + out * FAR
local look = Stage.CF.lookAt(V(stand.X, rec.floor, stand.Z), V(at.X, rec.floor, at.Z))
me:place(look)
local player = env.services.Players.LocalPlayer
if not rawget(env.services.Players, "GetPlayers") then
	env.services.Players.GetPlayers = function()
		return { player }
	end
end
do
	local hum = me.model:FindFirstChildOfClass("Humanoid") or roblox.Instance.new("Humanoid")
	hum.Parent = me.model
	hum.Health = 100
	player.Character = me.model
end
local looks = env.hunter("BossLooks")
local body = monster("demon_noble", { id = nil, scale = 2.4 }, CF.new(at.X, -900, at.Z))
if looks and body then
	pcall(looks.apply, body.model, "inv_" .. rec.lord, { rank = 4 })
	body.model:SetAttribute("Boss", true)
	body.model:SetAttribute("Monarch", rec.lord)
	body.model:SetAttribute("Phase", 1)
	if body.MA then
		local ok, rig = pcall(body.MA.rig, body.model)
		body.rig = if ok then rig else body.rig
	end
end
local parts = env.load("Invasion")
local said: { string } = {}
local function sound(cue: any, _at: any, _v: any, _p: any)
	table.insert(said, tostring(cue))
end
local screen = roblox.Instance.new("ScreenGui")
screen.Name = "Main"
screen.Parent = env.playerGui
local fxRoot = roblox.Instance.new("Folder")
fxRoot.Name = "Fx"
fxRoot.Parent = env.workspace
local CombatWorld = env.load("CombatWorld")
pcall(function()
	CombatWorld.setup({ fx = fxRoot, gui = screen, root = fxRoot, sound = sound })
end)
pcall(function()
	env.load("CombatFx").setup({ root = fxRoot })
end)
local function back(v: any): any
	if type(v) == "table" then
		local o = {}
		for k, x in v do
			o[tonumber(k) or k] = back(x)
		end
		return o
	elseif v == "@monarch" then
		return body.model
	elseif type(v) == "string" and string.sub(v, 1, 9) == "@building" then
		local b = Map.buildings[tonumber(string.sub(v, 10)) :: number]
		return b and b.model
	elseif type(v) == "string" and string.sub(v, 1, 4) == "@far" then
		return nil
	end
	return v
end
local cam = env.camera
cam.FieldOfView = 70
local BACK = tonumber(process.env.BACK) or 15
local wear: { any } = {} -- (WEAR: below)
local function eye(t: number)
	local p = me.root.CFrame.Position
	if process.env.EYE == "over" then
		local side = V(-out.Z, 0, out.X)
		cam.CFrame = Stage.CF.lookAt(at + side * 210 + out * 150 + V(0, 90, 0), at + V(0, 60, 0))
		return
	end
	if process.env.EYE == "ruin" then
		-- (the first building that falls, from the middle of the place)
		for _, q in rec.said do
			local ruin = q.d.monarch and q.d.monarch.ruin
			if ruin then
				local b = V(ruin.at[1], rec.floor, ruin.at[3])
				local to = V(at.X - b.X, 0, at.Z - b.Z).Unit
				cam.CFrame = Stage.CF.lookAt(b + to * (tonumber(process.env.FAR) or 58) + V(0, 8, 0), b + V(0, 9, 0))
				return
			end
		end
	end
	if #wear > 0 then
		local mid = V(stand.X, rec.floor, stand.Z)
		cam.CFrame = Stage.CF.lookAt(mid + out * 19 + V(0, 5, 0), mid + V(0, 3.4, 0))
		return
	end
	local flat = V(at.X - p.X, 0, at.Z - p.Z).Unit
	local up = tonumber(process.env.UP) or 0.27
	cam.CFrame = Stage.CF.lookAt(p + V(0, 5, 0) - flat * BACK, p + V(0, 5, 0) + flat * 40 + V(0, 40 * up, 0))
	_ = t
end
local moments = {}
for i = 3, #args do
	table.insert(moments, tonumber(args[i]))
end
table.sort(moments)
local FROM = tonumber(process.env.FROM) or 0
local Cine = env.load("Cinematics")
for _, r in rec.said do
	local q = type(r.d) == "table" and r.d.monarch
	if type(q) == "table" and q.result and process.env.OWN then
		-- (one of the Monarch's own: server/HunterLive/Invasion/Spoils)
		local Regalia = Loader.require(env.shared.Hunter.Invasion.Regalia)
		local lord = q.result.lord
		local name = process.env.OWN
		for _, w in Regalia.WEAPONS do
			name = if process.env.OWN == env.hunter("Weapons").gearId(w.id, 3, false) then w.name else name
		end
		local piece = env.hunter("Wearables").find(process.env.OWN)
		name = if piece then piece.name else name
		q.result.items = { { id = process.env.OWN, own = true, name = name, color = Regalia.byId[lord].color, text = string.format("Its power is %s. Hold it, and its three moves are yours.", Regalia.GIFT[lord].name) } }
	end
	if type(q) == "table" and q.scene then
		-- (the star of the record is whoever stands here)
		if q.scene.lead then
			q.scene.lead.uid = player.UserId
			q.scene.lead.name = "Rin Aoyama"
			q.scene.lead.young = process.env.YOUNG and true or nil
		end
		if process.env.FILM then
			local t0 = q.scene.startsAt - rec.t0
			FROM = t0 - 2
			for k, v in moments do
				moments[k] = v + t0
			end
		end
	end
end
pcall(function()
	Cine.configure({ root = fxRoot, sound = sound, cast = function(from, along)
		return ray(from, along)
	end, walking = function()
		return true
	end })
end)
-- WEAR=corrow: what that Monarch leaves behind, on six Hunters side by side, one of each class, weapon in hand
if process.env.WEAR then
	local lord = process.env.WEAR
	local arms = string.split(process.env.ARMS or "", ",")
	for k, class in { "fighter", "mage", "tanker", "assassin", "ranger", "healer" } do
		local worn = {}
		for _, slot in { "shoulders", "arms", "chest", "legs", "aura" } do
			table.insert(worn, "acc_" .. lord .. "_" .. class .. "_" .. slot)
		end
		local a = Actors.person(world, { name = "Wears" .. k, look = env.hunter("Looks").forPerson("wear" .. k, nil, { class = class, rank = 5 }), weapon = if arms[k] and arms[k] ~= "" then { base = arms[k], stars = 3 } else nil, rank = 6, class = class, accessories = worn })
		if a then
			local spot = stand + V(-out.Z, 0, out.X) * ((k - 3.5) * 5.4) + V(0, 0, 0)
			a:place(Stage.CF.lookAt(V(spot.X, rec.floor, spot.Z), V(spot.X, rec.floor, spot.Z) + (if process.env.WEAR_BACK then -out else out)))
			table.insert(cast, a)
			table.insert(wear, a)
		end
	end
	me:place(CF.new(0, -500, 0))
end
shift = rec.t0 - env.now
local start = env.now
local i, b = 1, 1
local floors = {}
local n = 0
local slow, slowAt = 0, 0
local function told(t: number)
	while rec.said[i] and rec.said[i].t <= t do
		local d = rec.said[i].d
		i += 1
		if d.fx == "telegraph" then
			local m = back(d)
			pcall(CombatWorld.telegraph, m)
			floors[d.id] = true
		elseif d.fx == "telegraphEnd" then
			pcall(CombatWorld.telegraphEnd, back(d))
		else
			local m = back(d.monarch)
			-- (the record names an Instance by its place in the city, or not at all: found again)
			for _, q in { m.state or false, m.arrive or false, m.scene or false } do
				if q and type(q.body) == "table" then
					q.body = body.model
				end
			end
			if m.ruin and type(m.ruin.model) == "table" then
				m.ruin.model, m.ruin.far, m.ruin.hung = nil, nil, nil
				for _, q in Map.buildings do
					if (q.center - V(m.ruin.at[1], m.ruin.at[2], m.ruin.at[3])).Magnitude < 1 then
						m.ruin.model, m.ruin.far, m.ruin.hung = q.model, q.far, Map.hangersOf(q)
						local mass = q.model:FindFirstChild("Mass")
						m.ruin.brick = mass ~= nil and mass.Material == roblox.Enum.Material.Brick
					end
				end
			end
			if m.state and m.state.name == "stage2" then
				body.model:SetAttribute("Phase", 2)
			end
			parts.on(screen, fxRoot, function()
				return { ok = true }
			end, function() end, sound, m)
			-- (what the server builds in the world as a building falls)
			if m.ruin then
				local r = m.ruin
				local Kit = Loader.require(env.shared.Hunter.Invasion.RuinKit)
				local holder = world:FindFirstChild("MonarchInvasion") or roblox.Instance.new("Folder")
				holder.Name = "MonarchInvasion"
				holder.Parent = world
				local model = r.model
				table.insert(floors, { at = r.falls - rec.t0, f = function()
					local mass = model and model:FindFirstChild("Mass")
					local ruin = Kit.building({ at = V(r.at[1], r.at[2], r.at[3]), w = r.w, d = r.d, h = r.h, color = roblox.Color3.new(r.color[1], r.color[2], r.color[3]), brick = mass and mass.Material == roblox.Enum.Material.Brick, glass = mass and mass.Material == roblox.Enum.Material.Glass, from = V(r.from[1], r.from[2], r.from[3]), rng = Loader.globals.Random.new(4), most = 74 })
					for name, v in { W = r.w, D = r.d, H = r.h, X = r.at[1], Y = r.at[2], Z = r.at[3] } do
						ruin:SetAttribute(name, v)
					end
					ruin.Parent = holder
					for _, q in { model or false, r.far or false, unpack(r.hung or {}) } do
						if q then
							q.Parent = nil
						end
					end
				end })
			end
		end
	end
	for k, f in floors do
		if type(f) == "table" and t >= f.at then
			floors[k] = nil
			f.f()
		end
	end
	while rec.body[b + 1] and rec.body[b + 1].t <= t do
		b += 1
	end
end
local falling = false
local hitAt = 0
local dt = 1 / 30
local t = 0
for _, m in moments do
	while t < m do
		local s0 = os.clock()
		dt = if t < FROM then 0.2 else 1 / 30
		t = env.now - start
		told(t)
		local q = rec.body[b]
		if q and q.t <= t and body and not falling then
			local st = parts.state()
			if st and st.name ~= "arrival" and st.name ~= "ending" then
				body.root.CFrame = CF.new(q.at[1], q.at[2], q.at[3]) * CF.Angles(0, q.yaw, 0)
			end
		end
		if process.env.HIT and t > hitAt then
			hitAt = t + 0.5
			local st = parts.state()
			if st and (st.name == "stage1" or st.name == "stage2") then
				parts.on(screen, fxRoot, nil, nil, sound, { blow = { n = 100 + math.random(0, 260), share = 0.004 } })
			end
		end
		if not Cine.active() then
			eye(t)
		end
		for _, a in cast do
			if a.model.Parent then
				a:step(dt)
			end
		end
		-- (nothing is measured here: a picture of a thing on the plate counts as on the screen, so it turns)
		local plate = process.env.OWN and screen.Parent:FindFirstChild("MonarchPlate", true)
		for _, d in if plate then plate:GetDescendants() else {} do
			if d:IsA("GuiObject") and d.Name ~= "Item" then
				d.AbsoluteSize = roblox.Vector2.new(100, 100)
			end
		end
		env.step(dt)
		local took = os.clock() - s0
		if took > slow then
			slow, slowAt = took, t
		end
	end
	env.settle(cast)
	env.settle(extras)
	n += 1
	-- (the light its stage asks for: Hunter/WorldMoods, as client/WorldLight reads it)
	local mood = env.lighting
	mood.ClockTime, mood.Brightness = tonumber(process.env.HOUR) or 16.5, 2.2
	mood.Ambient, mood.OutdoorAmbient = roblox.Color3.fromRGB(120, 120, 138), roblox.Color3.fromRGB(140, 142, 160)
	local air: any, st0: any = nil, parts.state()
	local ok, why = pcall(function()
		local dark = st0 and (st0.name == "stage2" or process.env.SECOND)
		if st0 and st0.name ~= "ending" then
			local row = env.hunter("WorldMoods").outdoor("city", tonumber(process.env.HOUR) or 15, "clear", "monarch" .. (if dark then "2" else "") .. "_" .. rec.lord)
			mood.ClockTime, mood.Brightness = row.clock, row.brightness
			mood.Ambient, mood.OutdoorAmbient = row.ambient, row.outdoor
			air = row.air
		end
	end)
	if not ok then
		print("mood", why)
	end
	local name = string.format("%03d_%05.1f", n, m)
	if process.env.OVERHEAD then
		-- (what hangs over the lens)
		local eye0 = cam.CFrame.Position
		for _, d in env.workspace:GetDescendants() do
			if d:IsA("BasePart") and d.Transparency < 0.95 and d.Size.Magnitude > 4 then
				local p = cam.CFrame:PointToObjectSpace(d.CFrame.Position)
				if p.Z < 0 and p.Y > 8 and -p.Z < 70 and math.abs(p.X) < 45 and d.CFrame.Position.Y - eye0.Y > 8 then
					print("OVERHEAD", name, d.Parent.Name .. "/" .. d.Name, d.ClassName, d.Size, p)
				end
			end
		end
	end
	if process.env.NEARBY then
		-- (what is there where the first building stood)
		for _, q in rec.said do
			local ruin = q.d.monarch and q.d.monarch.ruin
			if ruin then
				local names = {}
				for _, d in env.workspace:GetDescendants() do
					if d:IsA("BasePart") and d.Transparency < 0.95 then
						local p = d.CFrame.Position
						if math.abs(p.X - ruin.at[1]) < ruin.w / 2 + 3 and math.abs(p.Z - ruin.at[3]) < ruin.d / 2 + 3 then
							local k = tostring(d.Parent.Name) .. "/" .. d.Name
							names[k] = (names[k] or 0) + 1
						end
					end
				end
				local out = {}
				for k, c in names do
					table.insert(out, k .. " " .. c)
				end
				table.sort(out)
				print("NEARBY", name, table.concat(out, ", "))
				break
			end
		end
	end
	local vp = cam.ViewportSize
	local h = 360
	local f = Dump.write(env, string.format("%s/%s.json", OUT, name), { w = math.floor(h * vp.X / vp.Y), h = h })
	-- (beams that lie flat, and dark ones: the plain dump has neither; and the letters in the sky)
	local beams = {}
	local function at_(d: any): any
		if d:IsA("BasePart") then
			return d.CFrame
		end
		local up = d.Parent and at_(d.Parent)
		-- (offline an Attachment's Position, once written, is not a part of its CFrame)
		local ok, p = pcall(function()
			return d.Position
		end)
		return up and up * (if ok and p then CF.new(p) * d.CFrame.Rotation else d.CFrame)
	end
	local letters = {}
	for _, d in env.workspace:GetDescendants() do
		if d:IsA("Beam") and d.Enabled and d.Attachment0 and d.Attachment1 then
			local a0, a1 = at_(d.Attachment0), at_(d.Attachment1)
			if a0 and a1 and (d.Width0 > 0 or d.Width1 > 0) then
				local fade = {}
				local ks = d.Transparency.Keypoints
				for k = 0, 7 do
					local u, v = (k + 0.5) / 8, ks[1].Value
					for j = 1, #ks - 1 do
						if u >= ks[j].Time then
							v = ks[j].Value + (ks[j + 1].Value - ks[j].Value) * math.clamp((u - ks[j].Time) / math.max(1e-6, ks[j + 1].Time - ks[j].Time), 0, 1)
						end
					end
					fade[k + 1] = 1 - v
				end
				local c, c1 = d.Color.Keypoints[1].Value, d.Color.Keypoints[#d.Color.Keypoints].Value
				table.insert(beams, { flat = not d.FaceCamera, glow = d.LightEmission, bright = d.Brightness, soft = d.Texture ~= "", a = { a0:GetComponents() }, b = { a1:GetComponents() }, w0 = d.Width0, w1 = d.Width1, c0 = d.CurveSize0, c1 = d.CurveSize1, color = { c.R * 255, c.G * 255, c.B * 255 }, color1 = { c1.R * 255, c1.G * 255, c1.B * 255 }, fade = fade, z = d.ZOffset })
			end
		elseif d:IsA("SurfaceGui") and d.Name == "MonarchLetters" then
			local host = d.Parent
			for _, l in d:GetDescendants() do
				if l:IsA("TextLabel") and l.Text ~= "" then
					local box = l.Parent
					local row = if box:IsA("Frame") and box.ClipsDescendants then box.Parent else box
					if row.Visible then
						table.insert(letters, { text = l.Text, size = l.TextSize, color = { l.TextColor3.R * 255, l.TextColor3.G * 255, l.TextColor3.B * 255 }, clear = l.TextTransparency, x = l.Position.X.Offset, y = row.Position.Y.Offset + (if box ~= row then 0 else l.Position.Y.Offset), h = row.Size.Y.Offset, slice = if box ~= row then { box.Position.Y.Scale, box.Size.Y.Scale } else nil, canvas = { d.CanvasSize.X, d.CanvasSize.Y }, cf = { host.CFrame:GetComponents() }, w = host.Size.X, tall = host.Size.Y })
					end
				end
			end
		end
	end
	f.beams, f.letters = beams, letters
	if air then
		f.mood.air = { color = { air.color.R, air.color.G, air.color.B }, density = air.density or 0.3, haze = air.haze or 1.5 }
	end
	f.mood.torn = air ~= nil
	fs.writeFile(string.format("%s/%s.json", OUT, name), serde.encode("json", f, false))
	Dump.gui(env, string.format("%s/%s.gui.json", OUT, name), name)
	local st = parts.state()
	print(name, st and st.name, "parts", #f.parts, "beams", #beams, "bits", #f.emitters, "lights", #f.lights, "letters", #letters, "music", parts.cue())
end
print(string.format("slowest step %.1f ms at %.1f", slow * 1000, slowAt))
for k, e in env.errors or {} do
	if k < 12 then
		print("ERR", e)
	end
end
for k, e in env.warnings do
	if k < 16 then
		print("WARN", e)
	end
end
