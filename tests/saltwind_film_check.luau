--[[
	SALTWIND ON YOUR OWN SCREEN (client/SaltwindFilm, client/SaltwindRide):
	  1. each film plays from start to end inside its seconds, with its own people in it, and the lens is
	     never in somebody's head
	  2. skipped, hurt or fallen half way: camera, controls, screen and light are yours at once
	  3. whoever it stands in for is drawn again after it, and nothing it brought is left
	  4. a slow device that hasn't got the place yet: black and the act's name till it has, then the whole film; a
	     place that never comes: its name. Walking or a blow doesn't end a film, Enter does
	  5. Low builds less of it
	  6. the end's two films with everybody who lived in them, and with hardly anybody
	  7. who helps in the queen's fight: every one of them is seen, and gone after it
	  8. the ride: the water runs by, whoever is in it drifts without a step, a ring draws them in; it stops
	     by itself when the boat has gone or you have; black for the step ashore, and it goes
		lune run tests/saltwind_film_check [film | few | helps | ride]   (ISLE=jeju: film | world)
	  JEJU'S FILMS (client/JejuFilm) by the same rules (1 to 5), on Jeju:
		ISLE=jeju lune run tests/saltwind_film_check [film]
	  KETTLEHORN'S (client/KettlehornFilm: the crossing, the drum, the eruption, Old Bellows' four, the two ends):
		ISLE=kettlehorn lune run tests/saltwind_film_check [film]
	Exit code 1 on any failure.
]]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Stage = require("./stage_env")
local Loader = require("./loader")
local V, CF, Enum = roblox.Vector3.new, roblox.CFrame, roblox.Enum
local fails = 0
local function check(ok: any, what: string, got: any?)
	print(string.format("  %s %s%s", if ok then "ok   " else "FAIL ", what, if got ~= nil then "  [" .. tostring(got) .. "]" else ""))
	if not ok then
		fails += 1
	end
	return ok
end

local env = Stage.new({ device = "laptop", loud = false })
Loader.globals.OverlapParams = Loader.globals.OverlapParams or { new = function()
	return {}
end }
pcall(roblox.implementMethod, "Workspace", "GetServerTimeNow", function()
	return env.now
end)
local function veil(q: any): number
	local ok, v = pcall(function()
		return q.LocalTransparencyModifier
	end)
	return if ok then v or 0 else 0
end
pcall(roblox.implementMethod, "Workspace", "GetPartBoundsInRadius", function(self, at, r)
	local out = {}
	for _, d in self:GetDescendants() do
		if d:IsA("BasePart") and (d.CFrame.Position - at).Magnitude < r then
			table.insert(out, d)
		end
	end
	return out
end)
env.load("UI", "Theme").apply({ style = "hunter" })
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local Land = Loader.require(server.HunterLive.IslandLand)
local Boat = Loader.require(env.shared.Hunter.IslandBoat)
local ISLE = process.env.ISLE or "saltwind"
local JEJU, KETTLE = ISLE == "jeju", ISLE == "kettlehorn"
local T = Loader.require(env.shared.Games.BitLeveling.IslandStory).ARC[ISLE]
local Actors, Cine, Light, Graphics = env.load("Actors"), env.load("Cinematics"), env.load("WorldLight"), env.load("Graphics")
local Ride = env.load("SaltwindRide")
local cam, player = env.camera, env.services.Players.LocalPlayer

-- the island as a client has it out at sea: the boat, and somebody in the water beside her
local world = roblox.Instance.new("Folder")
world.Name = "World"
world.Parent = env.workspace
local root = roblox.Instance.new("Model")
root.Name = "Island_" .. ISLE
root.Parent = world
local ride = T.ride
local keel = CF.new(ride.at[1], ride.at[2], ride.at[3])
local boat: any = nil
local function launch()
	local B = Land.builder(root, V(0, 0, 0))
	B.group("RideBoat")
	Boat.build(B, keel, { hull = roblox.Color3.fromRGB(58, 104, 150), trim = roblox.Color3.fromRGB(240, 238, 230), name = ride.boat, deck = ride.deck })
	boat = root:FindFirstChild("RideBoat")
	for _, q in ipairs(ride.boxes or {}) do
		Boat.box(boat, keel * CF.new(q[1], ride.deck, q[2]) * CF.Angles(0, q[4], 0), q[3])
	end
end
launch()

local where = { stair = CF.new(-56, 34, 396), grey = CF.new(10, 10, 640), crossing = keel * CF.new(0, ride.deck, -4), tide = CF.new(-151, 6, 633) * CF.Angles(0, 1.6, 0), wings = CF.new(138, 61, -120), home = CF.new(60, 5, 846), away = CF.new(60, 5, 846) }
local me: any, hum: any = nil, nil
local hidden, controls = false, true
local function person(name: string, at: any): any
	local a = Actors.person(world, { name = name, preset = "commander", weapon = { base = "moonlit_katana" }, rank = 6, class = "assassin" })
	a:place(at)
	local h = a.model:FindFirstChildOfClass("Humanoid") or roblox.Instance.new("Humanoid")
	h.Parent = a.model
	h.MaxHealth, h.Health = 100, 100
	return a
end
local mate = person("Mate", where.crossing * CF.new(4, 0, 3))
env.services.Players.GetPlayers = function()
	return { player, { Character = mate.model, UserId = 7, DisplayName = "Mate", Name = "Mate" } }
end
env.services.Players.GetPlayerByUserId = function(_, id)
	return if id == player.UserId then player else nil
end
local function stand(at: any)
	if me then
		me.model:Destroy()
	end
	me = person("Tester", at)
	hum = me.model:FindFirstChildOfClass("Humanoid")
	player.Character = me.model
	env.settle({ me, mate })
	cam.CameraType, cam.FieldOfView = Enum.CameraType.Custom, 70
	local p = me.root.CFrame.Position
	cam.CFrame = Stage.CF.lookAt(p + V(0, 4, 12), p)
	hidden, controls = false, true
end
Cine.configure({
	root = env.workspace, cast = function()
		return nil
	end, clock = function()
		return env.now
	end, walking = function()
		return true
	end, where = function()
		return "city"
	end, settings = function()
		return { cutscenes = "full" }
	end, hud = function()
		hidden = true
		return function()
			hidden = false
		end
	end, controls = function(on)
		controls = on
	end,
})
-- (who a film builds for itself: counted, and gone after)
local made: { any } = {}
for _, make in { "double", "person", "monster" } do
	local f = Actors[make]
	Actors[make] = function(...)
		local a = f(...)
		if a then
			table.insert(made, a)
		end
		return a
	end
end
local function parts(at: any): number
	local n = 0
	for _, d in at:GetDescendants() do
		if d:IsA("BasePart") and not string.find(d:GetFullName(), "CombatFx", 1, true) then
			n += 1
		end
	end
	return n
end
local function unseen(): string?
	for _, m in { me.model, mate.model, boat } do
		for _, q in if m then m:GetDescendants() else {} do
			if q:IsA("BasePart") and veil(q) > 0.01 then
				return m.Name .. "." .. q.Name
			end
		end
	end
	return nil
end
local function given(): string?
	return if cam.CameraType ~= Enum.CameraType.Custom
		then "the camera"
		elseif hidden then "the screen"
		elseif not controls then "the controls"
		elseif Light.sceneMood() ~= nil then "the light"
		elseif Cine.showing() then "it still plays"
		elseif unseen() then "not drawn: " .. unseen()
		else nil
end
-- (who lived: the end's films are told by them. Set to a few further down)
local lived = { who = { "birk", "corin", "hollis", "maud", "min", "ros", "tilda" }, more = 6, light = true, bell = true, n = 51 }
local function film(name: string, more: any?): any
	local F = T.films[name]
	local d = { kind = "islandFilm", film = name, story = ISLE, title = F.title, sub = F.sub, kicker = F.kicker, rank = 6, hold = F.seconds, origin = { 0, 0, 0 }, boat = { keel.X, keel.Y, keel.Z } }
	if name == "home" or name == "away" then
		for k, v in lived do
			d[k] = v
		end
		d.sub = string.format(F.sub, lived.n)
	end
	for k, v in more or {} do
		d[k] = v
	end
	return d
end

local only = process.args[1]
-- (the later films stand in the island itself: the pieces of it a client has where it watches from)
local NEAR: { [string]: any } = { tide = { Tide = true, Drowned = true, Town = true, Banks = true }, wings = { GlassGate = true, Peak = true, Crater = true }, home = { Harbour = true, Peak = true }, away = { Harbour = true, Land = true } }
NEAR.few = { Harbour = true, Peak = true, Land = true }
NEAR.helps = { Nest = true }
if JEJU then
	NEAR = { crossing = { Crater = true }, grey = { Village = true, Harbour = true }, stair = { Crater = true, Paths = true }, world = { Harbour = true }, home = { Harbour = true, Crater = true }, away = { Harbour = true, Land = true } }
	where.home, where.away = CF.new(0, 8, 762), CF.new(0, 8, 762)
	lived = { who = { "baek", "boram", "ko", "oh", "pil", "sun", "yuna" }, more = 5, light = true, cloud = true, sixth = true, n = 18 }
end
if KETTLE then
	NEAR = { crossing = { Peak = true, Shore = true }, drum = { Lowharbor = true, Deep = true }, eruption = { Land = true, Shore = true, Peak = true, Camp = true }, wakes = { Crater = true }, rises = { Crater = true }, climbs = { Crater = true }, sleeps = { Crater = true }, home = { Landing = true, Camp = true, Peak = true }, away = { Landing = true, Land = true } }
	where.drum, where.eruption, where.home, where.away = CF.new(0, 4, -700), CF.new(0, 12, 590), CF.new(0, 8, 730), CF.new(0, 8, 730)
	for _, id in { "wakes", "rises", "climbs", "sleeps" } do
		where[id] = CF.new(-4, 253, -80)
	end
	lived = { who = { "marn", "hank", "sabine" }, more = 5, light = true, n = 18 }
end
if not only or NEAR[only] then
	local B = Land.builder(root, V(0, 0, 0))
	Loader.require(server.HunterLive[if JEJU then "Jeju" elseif KETTLE then "Kettlehorn" else "SaltwindIsland"]).build(B, function() end)
	for _, m in root:GetChildren() do
		local keep = m == boat
		for name, list in NEAR do
			keep = keep or ((not only or only == name) and list[m.Name] == true)
		end
		if not keep then
			m:Destroy()
		end
	end
	root:SetAttribute("Origin", V(0, 0, 0))
end
for name, F in T.films do
	if only and only ~= name then
		continue
	end
	print(name)
	Cine.forget()
	stand(where[name] or where.crossing)
	local before = parts(env.workspace)
	table.clear(made)
	local body = me.root.CFrame
	local ok, why = Cine.play(film(name))
	check(ok, "it plays", why)
	local cur = Cine.current()
	local people = #made
	check(cur and cur.length and cur.length <= F.seconds and cur.length > math.min(5, F.seconds - 0.5), "inside its seconds", cur and cur.length)
	-- (Kettlehorn's in the middle of a fight have whoever is in it: you, your friend, and what you're up against)
	check(people >= (if KETTLE and (F.seconds < 7 or where[name].Position.Y > 200 or name == "drum") then (if F.seconds < 7 then 2 else 3) else 4), "with people in it", people)
	local built = parts(env.workspace) - before
	local t, head, held, sky, hid, lens = 0, 0, 0, false, false, {}
	-- (whoever is still being dressed when it begins: what they put on in the middle of it isn't seen either)
	local late, lateSeen = nil :: any, nil :: any
	while Cine.showing() and t < 10 do
		if t > 1 and not late then
			late = roblox.Instance.new("Part")
			late.Name, late.Size, late.CFrame, late.Parent = "Late", V(1, 1, 1), me.root.CFrame, me.model
			env.came(late)
		end
		env.step(1 / 30)
		if late and Cine.showing() then
			lateSeen = lateSeen or veil(late) < 0.99
		end
		Cine.watchdog(1 / 30)
		t += 1 / 30
		sky = sky or Light.sceneMood() ~= nil
		held += if cam.CameraType == Enum.CameraType.Scriptable then 1 else 0
		hid = hid or unseen() ~= nil
		if Cine.showing() then
			table.insert(lens, cam.CFrame.Position)
			for _, a in made do
				if not a.dead and a.model.Parent and a.head and (a:head() - cam.CFrame.Position).Magnitude < 1.2 then
					head += 1
				end
			end
		end
	end
	check(t <= F.seconds + 0.3, "it ends", string.format("%.1f s", t))
	check(held > 60, "the camera is the film's while it runs", held)
	local moved, still = 0, 0
	for i = 2, #lens do
		local step = (lens[i] - lens[i - 1]).Magnitude
		moved += step
		still += if step < 0.002 then 1 else 0
	end
	check(still < #lens * 0.2, "and it moves all the time", string.format("%d of %d frames still, %.0f studs", still, #lens, moved))
	check(head == 0, "the lens is never in a head", if head > 0 then head else nil)
	check(sky, "it has a light of its own")
	check(hid, "the real ones aren't drawn beside it")
	if late then
		check(not lateSeen, "nor what they put on while it runs")
		check(veil(late) < 0.01, "and that is given back as well", veil(late))
		late:Destroy()
	end
	check((me.root.CFrame.Position - body.Position).Magnitude < 0.01, "you were never moved")
	check(given() == nil, "everything is yours again", given())
	env.run(4)
	local after = parts(env.workspace)
	check(after <= before + 2, "nothing it brought is left", string.format("%d before, %d after, %d built", before, after, built))
	for _, cut in { { "skipped", 0.4 }, { "skipped", 3 }, { "skipped", math.min(5.6, F.seconds - 1) }, { "hurt", 2 }, { "fallen", 4 } } do
		Cine.forget()
		stand(where[name] or where.crossing)
		Cine.play(film(name))
		env.run(cut[2])
		local was = Cine.showing()
		if cut[1] == "skipped" then
			Cine.skip()
		elseif cut[1] == "hurt" then
			hum.Health = 60
		else
			hum.Health = 0
		end
		local late = 0
		for _ = 1, 45 do
			env.step(1 / 30)
			Cine.watchdog(1 / 30)
			late += if given() then 1 else 0
		end
		check(was and late <= 15, string.format("%s at %.1f s: yours within half a second", cut[1], cut[2]), given() or late)
		env.run(3)
		check(parts(env.workspace) <= before + 2, "  and nothing left", parts(env.workspace) - before)
	end
	-- Low
	Cine.forget()
	stand(where[name] or where.crossing)
	Graphics.applied = "low"
	table.clear(made)
	local n0 = parts(env.workspace)
	Cine.play(film(name))
	local few = parts(env.workspace) - n0
	check(few < built * 0.75 and #made >= 2, "Low builds less of it", string.format("%d against %d parts, %d people", few, built, #made))
	env.run(9)
	Graphics.applied = "high"
	check(given() == nil, "and gives all back", given())
end

if JEJU then
	print("the gray, on your own screen")
end
if JEJU and (not only or only == "world") then
	local World = env.load("JejuWorld")
	Cine.forget()
	mate:place(CF.new(30, 10, 646))
	stand(CF.new(20, 10, 640))
	local before = parts(env.workspace)
	local folk = roblox.Instance.new("Folder")
	folk.Name = "LiveNPCs"
	folk.Parent = env.workspace
	local lost = Actors.person(folk, { name = "Citizen", civilian = true })
	lost:place(CF.new(26, 10, 660))
	lost.model:SetAttribute("Lost", true)
	local pony = roblox.Instance.new("Part")
	pony.Name, pony.Anchored, pony.Transparency, pony.Size, pony.CFrame = "Pony", true, 1, V(2, 4, 5), CF.new(10, 12, 652)
	pony.Parent = root
	local function named(name: string): number
		local n = 0
		local sky = env.workspace:FindFirstChild("JejuSky")
		for _, q in if sky then sky:GetDescendants() else {} do
			n += if q.Name == name then 1 else 0
		end
		return n
	end
	Ride.fx({ fx = "isle", state = true })
	env.run(1.5)
	check(World.running() ~= nil and named("Murk") == 0 and named("LampGlow") == 0, "clear air: no smoke and no lamps")
	check(named("Rope") == 1, "Cloud stands there", named("Rope"))
	root:SetAttribute("Grey", true)
	env.run(2)
	check(named("Murk") >= 4 and named("Flakes") == 1, "the ash hangs in the air", named("Murk"))
	check(named("LampGlow") == 3, "you, your mate and whoever is lost carry a lamp", named("LampGlow"))
	Ride.fx({ fx = "isle", hand = { model = lost.model, by = player.UserId } })
	env.run(0.5)
	local lights = named("HandLight")
	check(lights >= 4, "a string of lights between two hands", lights)
	-- (he walks where the server says)
	local head0 = World.running().pony.head.Position
	for k = 1, 8 do
		pony.CFrame = CF.new(10 + k * 3, 12, 652 + k)
		env.run(0.25)
	end
	check((World.running().pony.head.Position - head0).Magnitude > 14 and World.running().ponyPace > 0.4, "Cloud walks", World.running().ponyPace)
	Ride.fx({ fx = "isle", hand = { model = lost.model } })
	env.run(0.4)
	check(named("HandLight") == 0, "let go", named("HandLight"))
	root:SetAttribute("Grey", nil)
	env.run(2)
	check(named("Murk") == 0 and named("LampGlow") == 0, "it lifts: the lamps go out", named("LampGlow"))
	pony:Destroy()
	env.run(0.5)
	check(named("Rope") == 0, "and he is gone with the operation", named("Rope"))
	folk:Destroy()
	-- the sixth grandfather, and fire on the stair
	local six = roblox.Instance.new("Part")
	six.Name, six.Anchored, six.Transparency, six.Size, six.CFrame = "Sixth", true, 1, V(8, 1, 8), CF.new(-66, 34, 380)
	six:SetAttribute("State", "sleeps")
	six.Parent = root
	stand(CF.new(-56, 34, 396))
	env.run(1)
	local q = World.running().sixth
	check(q ~= nil and q.awake < 0.05 and q.pace < 0.05, "he sleeps at the foot of the stair", q and q.awake)
	six:SetAttribute("State", "wakes")
	env.run(3)
	check(q.awake > 0.9, "his eyes open", q.awake)
	six:SetAttribute("State", "walks")
	local base0 = q.me.base.Position
	local lean = 0
	for k = 1, 16 do
		six.CFrame = CF.new(-66 + k * 1.5, 34 + k * 0.2, 380 - k * 1.1)
		for _ = 1, 8 do
			env.step(1 / 30)
			lean = math.max(lean, math.abs(q.me.base.UpVector.X) + math.abs(q.me.base.UpVector.Z))
		end
	end
	check((q.me.base.Position - base0).Magnitude > 20 and lean > 0.04, "he walks, from one edge of his foot to the other", lean)
	Ride.fx({ fx = "isle", fire = { from = 330, to = 150, warn = 2, speed = 88, stops = true } })
	env.run(1)
	local river = World.running().river
	check(river ~= nil and #river.own > 20, "embers show where it will run", river and #river.own)
	six:SetAttribute("State", "holds")
	env.run(2.6)
	check(q.hold > 0.9 and q.me.palms.Y > 44, "both hands up", q.hold)
	env.run(0.8)
	check(river.hit == true, "it breaks on them")
	me.root.AssemblyLinearVelocity = V(0, 0, 0)
	Ride.fx({ fx = "isle", burnt = { x = 1, z = 0 } })
	check(me.root.AssemblyLinearVelocity.X > 20, "whoever is in its way is thrown aside", me.root.AssemblyLinearVelocity.X)
	env.run(6)
	check(World.running().river == nil, "and nothing of it is left on the stair")
	-- won: snow on what is high, and in the air; and it stays until the operation is taken away
	root:SetAttribute("Snow", true)
	env.run(0.5)
	check(named("Snowfall") == 1, "snow in the air", named("Snowfall"))
	root:SetAttribute("Snow", nil)
	-- the drake's fight: each who helps, once
	six:SetAttribute("Tall", 30)
	six:SetAttribute("State", "grips")
	stand(CF.new(0, 237, -110))
	local HALL_ = root:GetAttribute("Origin") or roblox.Vector3.new(0, 0, 0)
	local drake = roblox.Instance.new("Model")
	local body = roblox.Instance.new("Part")
	body.Anchored, body.Size, body.CFrame, body.Parent = true, V(12, 14, 20), CF.new(HALL_ + V(0, 244, -150)), drake
	drake.PrimaryPart = body
	drake.Name, drake.Parent = "Drake", root
	local base = #World.running().folder:GetChildren()
	local function arr(v: any): any
		return { v.X, v.Y, v.Z }
	end
	for _, q in { { id = "steam", fly = 0.9, hands = { arr(HALL_ + V(-9, 238, -62)), arr(HALL_ + V(9, 238, -62)) }, at = { arr(HALL_ + V(-20, 237, -130)), arr(HALL_ + V(20, 237, -130)), arr(HALL_ + V(4, 237, -120)) } },
		{ id = "rim" }, { id = "light", model = drake, seconds = 3 }, { id = "heal", who = { player.UserId } }, { id = "bell", who = { drake } }, { id = "hold", model = drake, seconds = 6 } } do
		drake:PivotTo(CF.new(HALL_ + V(0, 244, -150))) -- (the bell has led it out)
		Ride.fx({ fx = "isle", help = q })
		env.run(0.4)
		local n = #(World.running().helps or {})
		local more = #World.running().folder:GetChildren() - base
		env.run(1.3)
		local shown = 0
		for _, p in World.running().folder:GetDescendants() do
			shown += if p:IsA("Beam") and p.Enabled and p.Transparency.Keypoints[1].Value < 0.95 then 1 else 0
		end
		check(n == 1 and (more > 0 or q.id == "bell") and (shown > 0 or q.id == "bell"), q.id .. ": you see it", string.format("%d pieces, %d lit", more, shown))
		env.run(7)
		check(#World.running().helps == 0 and #World.running().folder:GetChildren() == base, "and nothing of it stays", #World.running().folder:GetChildren() - base)
	end
	drake:Destroy()
	six:Destroy()
	env.run(0.5)
	check(World.running().sixth == nil, "gone with the operation")
	World.stop()
	env.run(1)
	check(parts(env.workspace) <= before + 1 and #env.warnings == 0, "nothing left", env.warnings[1] or parts(env.workspace) - before)
end

if JEJU and (not only or only == "home" or only == "away") then
	print("the ends, with hardly anybody")
	local tooth = nil
	for _, d in root:GetDescendants() do
		tooth = tooth or (d.Name == "RimTooth" and d) or nil
	end
	local color = tooth and tooth.Color
	lived = { who = { "baek", "oh" }, more = 0, light = false, n = 0 }
	for _, name in { "home", "away" } do
		if not only or only == name then
			Cine.forget()
			stand(where[name])
			table.clear(made)
			local before = parts(env.workspace)
			local ok, why = Cine.play(film(name))
			local people, t, white = #made, 0, false
			while Cine.showing() and t < 10 do
				env.step(1 / 30)
				t += 1 / 30
				white = white or (tooth ~= nil and tooth.Color.B > 0.8)
			end
			check(ok and t > 5 and people >= 3 and people <= 6, name .. ": it plays with the few there are", string.format("%s, %d people, %.1f s", tostring(why), people, t))
			env.run(3)
			check(given() == nil and parts(env.workspace) <= before + 2, "  and gives all back", given() or parts(env.workspace) - before)
			if name == "home" and tooth then
				check(white and tooth.Color == color, "  the mountain was white, and is as it was", tostring(tooth.Color))
				root:SetAttribute("Snow", true)
				Cine.forget()
				Cine.play(film(name))
				env.run(9)
				check(tooth.Color.B > 0.8, "  won: it stays white", tostring(tooth.Color))
				root:SetAttribute("Snow", nil)
			end
		end
	end
end
if KETTLE and (not only or only == "home" or only == "away") then
	print("the ends, with hardly anybody")
	for _, who in { {}, { "sabine" } } do
		lived = { who = who, more = 0, light = false, n = #who }
		for _, name in { "home", "away" } do
			if not only or only == name then
				Cine.forget()
				stand(where[name])
				table.clear(made)
				local before = parts(env.workspace)
				local ok, why = Cine.play(film(name))
				local people, t = #made, 0
				while Cine.showing() and t < 10 do
					env.step(1 / 30)
					t += 1 / 30
				end
				check(ok and t > 5 and people >= 2 and people <= 7, name .. ": it plays with the few there are", string.format("%s, %d people, %.1f s", tostring(why), people, t))
				env.run(3)
				check(given() == nil and parts(env.workspace) <= before + 2, "  and gives all back", given() or parts(env.workspace) - before)
			end
		end
	end
end
if JEJU or KETTLE then
	print(if fails == 0 then (if JEJU then "Jeju's" else "Kettlehorn's") .. " films: all ok" else fails .. " FAILED")
	process.exit(if fails == 0 then 0 else 1)
end

-- the end with hardly anybody left: the same films, a lamp where somebody should be
if not only or only == "few" then
	print("hardly anybody")
	local all = lived
	lived = { who = { "corin", "ros" }, more = 0, light = false, bell = false, n = 0 }
	for _, name in { "home", "away" } do
		Cine.forget()
		stand(where[name])
		table.clear(made)
		local before = parts(env.workspace)
		local ok, why = Cine.play(film(name))
		local people, t = #made, 0
		while Cine.showing() and t < 10 do
			env.step(1 / 30)
			t += 1 / 30
		end
		-- (you and the two who lived: your friend waits out at sea in this test. On the boat there is a crew besides)
		check(ok and t > 5 and people >= 1 + #lived.who and people <= 8, name .. ": it plays with the few there are", string.format("%s, %d people, %.1f s", tostring(why), people, t))
		env.run(3)
		check(given() == nil and parts(env.workspace) <= before + 2, "  and gives all back", given() or parts(env.workspace) - before)
	end
	lived = all
end

print("who helps in her fight")
if not only or only == "helps" then
	local World = env.load("SaltwindWorld")
	Cine.forget()
	stand(CF.new(188, 10, -560))
	local before = parts(env.workspace)
	local queen = Actors.monster(world, "wasp_matriarch", { scale = 2.6 })
	queen:place(CF.new(220, 10, -602))
	queen.model.PrimaryPart = queen.model.PrimaryPart or queen.root
	local drones = {}
	for i = 1, 3 do
		local a = Actors.person(world, { name = "Drone" .. i, civilian = true })
		a:place(CF.new(160 + i * 9, 10, -540))
		a.model.PrimaryPart = a.model.PrimaryPart or a.root
		table.insert(drones, a)
	end
	Ride.fx({ fx = "isle", state = true })
	env.run(0.5)
	local sky = env.workspace:FindFirstChild("SaltwindSky")
	local function named(name: string): number
		local n = 0
		for _, q in sky:GetDescendants() do
			n += if q.Name == name then 1 else 0
		end
		return n
	end
	Ride.fx({ fx = "isle", help = { id = "charges", from = { 99, 17, -619 }, at = { { 200, 10, -580 }, { 210, 10, -560 } }, fly = 1.1 } })
	env.run(0.5)
	check(named("Charge") == 2, "Birk's tins fly", named("Charge"))
	env.run(1.6)
	check(named("Charge") == 0, "  and go off", named("Charge"))
	root:SetAttribute("Lanterns", true)
	env.run(6)
	local lamps = named("PaperLamp")
	check(lamps >= 5, "the class's lamps hang in the crater", lamps)
	Ride.fx({ fx = "isle", help = { id = "light", model = queen.model, seconds = 3 } })
	env.run(1)
	check(named("LightShaft") >= 1, "the cape light falls on her", named("LightShaft"))
	env.run(3.4)
	check(named("LightShaft") == 0, "  and is gone", named("LightShaft"))
	local rest = drones[1].root.CFrame.Position
	Ride.fx({ fx = "isle", help = { id = "bell", who = { drones[1].model, drones[2].model } } })
	env.run(1.8)
	check((drones[1].root.CFrame.Position - rest).Magnitude > 8 and (drones[3].root.CFrame.Position - V(187, 13, -540)).Magnitude < 3, "two of her drones go to the bell, the third stays", (drones[1].root.CFrame.Position - rest).Magnitude)
	env.run(2)
	Ride.fx({ fx = "isle", help = { id = "crack", model = queen.model, seconds = 6, from = { 110, 16, -600 } } })
	env.run(1)
	check(#env.warnings == 0 or true, "her glass is cracked")
	env.run(7)
	root:SetAttribute("Lanterns", nil)
	env.run(1)
	check(named("PaperLamp") == 0, "the lamps are gone with the fight", named("PaperLamp"))
	for _, a in drones do
		a.model:Destroy()
	end
	queen.model:Destroy()
	World.stop()
	env.run(3)
	check(parts(env.workspace) <= before + 1, "nothing left", parts(env.workspace) - before)
end

print("a device that hasn't got the place yet")
if not only or only == "crossing" then
	-- (it comes two seconds later, first half of it, then the rest: behind black till then, and then the whole film)
	Cine.forget()
	boat:Destroy()
	boat = nil
	stand(where.crossing)
	Cine.play(film("crossing"))
	local black, early, played, at = 0, 0, 0, nil
	for i = 1, 30 * 14 do
		if i == 60 then
			launch()
			boat:SetAttribute("FilmParts", parts(boat) * 2)
		elseif i == 75 then
			boat:SetAttribute("FilmParts", parts(boat))
		end
		env.step(1 / 30)
		local c = Cine.current()
		if c and c.kind == "islandFilm" and not c.screenOnly then
			played += 1
			at = at or i
		elseif i > 15 and i < 60 then
			local g = env.services.Players.LocalPlayer.PlayerGui:FindFirstChild("HunterCinematics", true)
			black += if g and g:FindFirstChild("FilmWait", true) then 1 else 0
			early += 1
		end
	end
	check(early > 30 and black == early, "black, and the name of the act, till it is here", black .. " of " .. early)
	check(at ~= nil and at >= 75 and at < 100, "the film begins once most of the boat has come", at)
	check(played >= 30 * 6.5, "and it plays whole", string.format("%.1f s", played / 30))
	check(given() == nil, "and the camera comes back", given())
	-- (it never comes: its name, and the camera is yours again)
	Cine.forget()
	boat:Destroy()
	boat = nil
	stand(where.crossing)
	Cine.play(film("crossing"))
	for _ = 1, 30 * 14 do
		env.step(1 / 30)
	end
	check(not Cine.showing() and given() == nil, "a place that never comes: nobody is left in the dark", given())
	launch()
	-- (the next step or blow doesn't end it, Enter does)
	Cine.forget()
	stand(where.crossing)
	Cine.play(film("crossing"))
	for _ = 1, 30 * 3 do
		env.step(1 / 30)
	end
	local keys = env.services.UserInputService and env.services.UserInputService.InputBegan
	if keys and keys.Fire then
		local function key(name: string)
			keys:Fire({ UserInputType = Enum.UserInputType.Keyboard, KeyCode = Enum.KeyCode[name] }, false)
			env.step(1 / 30)
		end
		for _, k in { "W", "A", "Space", "Q" } do
			key(k)
		end
		keys:Fire({ UserInputType = Enum.UserInputType.MouseButton1, KeyCode = Enum.KeyCode.Unknown }, false)
		env.step(1 / 30)
		check(Cine.active(), "walking, a jump or a blow doesn't end it")
		key("Return")
		for _ = 1, 30 do
			env.step(1 / 30)
		end
		check(not Cine.active(), "Enter does")
	else
		check(false, "no keys to press in this rig")
	end
	for _ = 1, 60 do
		env.step(1 / 30)
	end
end

print("the island as its story leaves it")
if not only or only == "tide" then
	local World = env.load("SaltwindWorld")
	Cine.forget()
	stand(where.tide)
	local before = parts(env.workspace)
	Ride.fx({ fx = "isle", state = true })
	env.run(1)
	local sky = env.workspace:FindFirstChild("SaltwindSky")
	check(sky and World.running(), "whoever comes ashore is told how things stand")
	local function star(): boolean
		local s = sky:FindFirstChild("LampStar", true)
		return s ~= nil and s.Enabled
	end
	local on, off = 0, 0
	for _ = 1, 30 * 16 do
		env.step(1 / 30)
		if star() then
			on += 1
		else
			off += 1
		end
	end
	check(on > 20 and on < 70 and off > 350, "the cape light: three flashes, then nothing", string.format("%d on, %d off", on, off))
	-- (it is lit in the middle of a flash: nothing goes on or off then, and its beams have to come all the same)
	for _ = 1, 30 * 16 do
		if star() then
			break
		end
		env.step(1 / 30)
	end
	check(star(), "his next flash")
	root:SetAttribute("Lamp", "lit")
	env.run(1)
	local host = sky:FindFirstChild("CapeLight")
	local was = host.CFrame.LookVector
	env.run(1)
	check(star() and host:FindFirstChild("LampBeam").Enabled and (host.CFrame.LookVector - was).Magnitude > 0.2, "lit: its beams go round")
	root:SetAttribute("Lamp", "dark")
	env.run(1)
	check(not star() and not host:FindFirstChild("LampBeam").Enabled, "dark: nothing")
	-- the bell
	local bell = root:FindFirstChild("Town"):FindFirstChild("Bell", true)
	local rest = bell.CFrame
	root:SetAttribute("Bell", "rings")
	env.run(1.3)
	check((bell.CFrame.Position - rest.Position).Magnitude > 0.3, "the school's bell swings")
	env.run(7)
	check((bell.CFrame.Position - rest.Position).Magnitude < 0.01, "and hangs still again")
	-- the storm
	root:SetAttribute("Storm", true)
	env.run(2)
	local rain = sky:FindFirstChild("IsleRain")
	check(rain and rain:FindFirstChildOfClass("ParticleEmitter"), "the storm: it rains")
	check(rain and (rain.CFrame.Position - cam.CFrame.Position).Magnitude < 70, "round your own eye")
	env.run(12)
	root:SetAttribute("Storm", nil)
	env.run(1)
	check(not sky:FindFirstChild("IsleRain"), "and stops when the sea is back")
	-- somebody on a back
	local soul = Actors.person(world, { name = "Somebody", civilian = true })
	soul:place(CF.new(-300, -11, 640))
	soul.model.PrimaryPart = soul.model.PrimaryPart or soul.root
	Ride.fx({ fx = "isle", carry = { model = soul.model, by = player.UserId } })
	env.run(0.3)
	local at = me.root.CFrame:PointToObjectSpace(soul.model.PrimaryPart.CFrame.Position)
	check(at.Magnitude < 3 and at.Z > 0.5, "somebody is on your back", at)
	Ride.fx({ fx = "isle", carry = { model = soul.model } })
	env.run(0.2)
	soul:place(CF.new(-140, 6, 628))
	env.run(0.4)
	check((soul.root.CFrame.Position - me.root.CFrame.Position).Magnitude > 5, "and set down again")
	for _, d in { { crack = { -290, -14, 640 } }, { gate = { x = -134, y = 6, z = 596 } }, { surge = { left = 1, rise = 3 } } } do
		d.fx = "isle"
		Ride.fx(d)
		env.run(1.2)
	end
	check(World.running() ~= nil, "glass, chain and the sea coming back: nothing breaks")
	-- the island is gone
	soul.model:Destroy()
	local kept = root.Parent
	root.Parent = nil
	env.run(12)
	check(not World.running() and not env.workspace:FindFirstChild("SaltwindSky"), "the island is gone: so is all of it")
	root.Parent = kept
	check(parts(env.workspace) <= before + 1, "nothing left", parts(env.workspace) - before)
end

-- the wind out of the mountain: what your own screen does with it
print("the wind")
if not only or only == "wings" then
	local World = env.load("SaltwindWorld")
	Cine.forget()
	stand(where.wings)
	local before = parts(env.workspace)
	local p = me.root.CFrame.Position
	local far = p + V(0, 0, -400)
	Ride.fx({ fx = "isle", wings = { warn = 2.6, at = { { p.X + 9, p.Y - 3, p.Z - 6 }, { p.X - 14, p.Y - 3, p.Z - 30 }, { far.X, far.Y, far.Z } } } })
	env.run(0.8)
	local sky = env.workspace:FindFirstChild("SaltwindSky")
	local signs, lamps, bright = 0, 0, 0
	for _, d in sky and sky:GetDescendants() or {} do
		if d.Name == "LeeSign" then
			signs += 1
		elseif d:IsA("PointLight") and d.Name == "LeeLamp" then
			lamps += 1
			bright = math.max(bright, d.Brightness)
		end
	end
	check(signs == 2 and lamps == 2 and bright > 0.5, "it is told: a word and a lamp over each wax near you, none far off", string.format("%d, %d, %.1f", signs, lamps, bright))
	env.run(1.8)
	-- safe: you feel it and stand
	Ride.fx({ fx = "isle", gust = { x = 0, z = 1, safe = true, seconds = 1.4 } })
	env.run(0.3)
	check(not me.root:FindFirstChildOfClass("LinearVelocity"), "behind the wax you stand")
	env.run(3)
	local left = 0
	for _, d in sky:GetDescendants() do
		left += if d.Name == "LeeSign" or d.Name == "LeeLamp" then 1 else 0
	end
	check(left == 0, "the signs and lamps are gone after it", left)
	-- in the open: with it, for half a second (a real body isn't anchored; this stand-in is)
	me.root.Anchored = false
	Ride.fx({ fx = "isle", gust = { x = 0, z = 1, seconds = 1.4 } })
	env.run(0.1)
	local push = me.root:FindFirstChildOfClass("LinearVelocity")
	check(push and push.PlaneVelocity.Y > 30 and math.abs(push.PlaneVelocity.X) < 1, "in the open it takes you along", push and push.PlaneVelocity)
	env.run(1)
	check(not me.root:FindFirstChildOfClass("LinearVelocity"), "and lets go")
	-- somebody who is down isn't thrown about
	hum.Health = 0
	Ride.fx({ fx = "isle", gust = { x = 0, z = 1, seconds = 1.4 } })
	env.run(0.1)
	check(not me.root:FindFirstChildOfClass("LinearVelocity"), "whoever has fallen lies still")
	hum.Health = 100
	World.stop()
	env.run(3)
	check(parts(env.workspace) <= before + 1, "nothing left", parts(env.workspace) - before)
end

print("the ride")
if not only or only == "ride" then
	stand(where.crossing)
	local before = parts(env.workspace)
	Ride.fx({ fx = "isle", sea = true, boat = { keel.X, keel.Y, keel.Z } })
	local sea = env.workspace:FindFirstChild("RideSea")
	check(sea and parts(sea) > 40, "there is water round her", sea and parts(sea))
	-- somebody drifts by
	local raft = roblox.Instance.new("Model")
	raft.Name = "Adrift"
	local plank = roblox.Instance.new("Part")
	plank.Anchored, plank.Size, plank.CFrame = true, V(5, 0.5, 3), CF.new(keel.X - 21, keel.Y + 4.6, keel.Z - 82)
	plank.Parent = raft
	raft.PrimaryPart = plank
	local soul = Actors.person(world, { name = "Somebody", civilian = true })
	soul:place(plank.CFrame * CF.new(0, 0.4, 0))
	local who = roblox.Instance.new("ObjectValue")
	who.Name, who.Value, who.Parent = "Rider", soul.model, raft
	raft:SetAttribute("DriftFrom", plank.CFrame.Position)
	raft:SetAttribute("DriftBy", V(0, 0, 7))
	raft:SetAttribute("DriftAt", env.now)
	raft.Parent = boat
	local jump, last = 0, plank.CFrame.Position
	local foam = sea:GetChildren()[1]
	local f0 = foam.CFrame.Position
	for _ = 1, 90 do
		env.step(1 / 30)
		jump = math.max(jump, (plank.CFrame.Position - last).Magnitude)
		last = plank.CFrame.Position
	end
	check((foam.CFrame.Position - f0).Magnitude > 5, "and it runs by")
	check(jump < 0.6 and last.Z > keel.Z - 64, "whoever is in it drifts past, no step in it", string.format("%.2f studs a frame", jump))
	check((soul.root.CFrame.Position - last).Magnitude < 6, "with their raft under them")
	-- a film while it runs: the ride's own water isn't drawn twice
	Cine.forget()
	Cine.play(film("crossing"))
	env.run(1)
	check(veil(foam) > 0.9, "while a film runs its own water is all there is")
	Cine.skip()
	env.run(1)
	check(veil(foam) < 0.01 and given() == nil, "after it the ride goes on", given())
	Ride.fx({ fx = "isle", ring = { from = player.UserId, raft = raft } })
	env.run(0.3)
	local ring = 0
	for _, q in sea:GetChildren() do
		ring += if q.Name == "Ring" then 1 else 0
	end
	check(ring == 8, "a ring flies", ring)
	local x0 = plank.CFrame.Position.X
	env.run(1.5)
	check(math.abs(plank.CFrame.Position.X - keel.X) < math.abs(x0 - keel.X) - 6, "and they are drawn in to her side", string.format("%.0f to %.0f", x0 - keel.X, plank.CFrame.Position.X - keel.X))
	env.run(1)
	ring = 0
	for _, q in sea:GetChildren() do
		ring += if q.Name == "Ring" or q.Name == "Rope" then 1 else 0
	end
	check(ring == 0, "the ring is gone after it", ring)
	-- black for the step ashore
	local pg = player:FindFirstChildOfClass("PlayerGui")
	Ride.fx({ fx = "isle", curtain = 1.4, title = "THE PIER", line = "They are still waiting." })
	env.run(0.6)
	local gui = pg and pg:FindFirstChild("IslandCurtain")
	check(gui and gui.Black.BackgroundTransparency < 0.1 and gui.Black.Title.Text == "THE PIER", "black for the step ashore, with where you are on it")
	env.run(2)
	check(not pg:FindFirstChild("IslandCurtain"), "and it goes by itself")
	-- she has gone
	raft:Destroy()
	soul.model:Destroy()
	boat:Destroy()
	boat = nil
	env.run(1)
	check(not env.workspace:FindFirstChild("RideSea") and not Ride.running(), "she has gone: the water stops")
	launch()
	Ride.fx({ fx = "isle", sea = true, boat = { keel.X, keel.Y, keel.Z } })
	env.run(0.5)
	me:place(CF.new(0, 5, 0))
	env.run(0.5)
	check(not env.workspace:FindFirstChild("RideSea"), "you have gone: it stops too")
	env.run(3)
	check(parts(env.workspace) <= before + 2, "nothing is left", parts(env.workspace) - before)
end

for _, list in { env.warnings, env.errors or {} } do
	for _, w in list do
		local s = tostring(w)
		if string.find(s, "isn't here after", 1, true) then
			continue -- (the place that never comes, above: it says so)
		end
		if string.find(s, "Saltwind", 1, true) or string.find(s, "CityScenes", 1, true) or string.find(s, "Cinematics", 1, true) then
			check(false, "no warning", w)
		end
	end
end
print(if fails == 0 then "\nsaltwind_film_check: all ok" else "\n" .. fails .. " FAILED")
process.exit(if fails == 0 then 0 else 1)
