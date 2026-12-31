--[[
	The walked game's scenes (client/Cinematics), filmed in a real room of its Gate (server/HunterLive/
	DungeonBuilder) with the real boss at its real size, for tools/blender/front_shots.py:
		lune run tools/front/cine -- <outdir> <scene> [seconds...]
	scene: a boss's id (Games/BitLeveling/BossScenes), "gateEnter", "gateCleared", "gateFailed",
	or "<boss>@phase:<shed|horns|blaze|blade|dark>", "<boss>@last:<class>[:<subclass, crowned>]";
	"<boss>@in:<staging>" plays another way in on that body;
	"doorCloses", "crowning1", "crowning2", "crowning3", "classUp", "rankUp";
	in a street: "gateOpen", "gateOpen@red", "crownRise", "duel".
	With no moments named: one in the middle of each shot. Each also gets its words (<name>.gui.json).
]]
local process = require("@lune/process")
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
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
local OUT, SCENE = args[1], args[2] or "gateCleared"
local BEAT, WAY, CROWN = nil, nil, nil
local ARM = process.env.ARM -- (a class: what you hold in the scenes about you)
if string.find(SCENE, "@") then
	local a, b = string.match(SCENE, "^(.-)@(.+)$")
	local q = string.split(b, ":")
	SCENE, BEAT, WAY, CROWN = a, q[1], q[2], q[3]
end
local LABEL = SCENE .. (if BEAT then "-" .. (CROWN or WAY or BEAT) else "")
fs.writeDir(OUT)
Dump.meshes = OUT .. "/mesh"
local env = Stage.new({ device = process.env.DEVICE or "laptop", loud = true }) -- (tall: a phone held upright)
Dump.kit(env)
Loader.globals.OverlapParams = Loader.globals.OverlapParams or { new = function()
	return {}
end }
pcall(roblox.implementMethod, "Workspace", "GetServerTimeNow", function()
	return env.now
end)
env.load("UI", "Theme").apply({ style = "hunter" })
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local DB = Loader.require(server.HunterLive.DungeonBuilder)
local BossScenes = Loader.require(env.shared.Games.BitLeveling.BossScenes)
local Bosses = Loader.require(env.shared.Games.BitLeveling.Bosses)
local BossLooks = env.hunter("BossLooks")
local EncounterScore = Loader.require(server.HunterLive.EncounterScore)
local Actors = env.load("Actors")
local Cine = env.load("Cinematics")

-- ("wb_<id>": a world boss, server/HunterLive/WorldBoss.ROSTER, up through a street)
local WORLD = nil
if SCENE:sub(1, 3) == "wb_" then
	local Monsters = env.hunter("Monsters")
	for _, w in Loader.require(server.HunterLive.WorldBoss).ROSTER do
		if w.id == SCENE:sub(4) then
			WORLD = w
		end
	end
	assert(WORLD, "no such world boss")
	local own = Monsters.COLOSSI ~= nil and Monsters.COLOSSI.BODY[WORLD.id] ~= nil
	local build = Monsters.build
	Monsters.build = function(kind, look)
		return build(kind, if own and kind == WORLD.kind then WORLD.id else look)
	end
	BossScenes.bosses[SCENE] = { kind = WORLD.kind, scale = WORLD.scale, tall = 30, hover = 0, theme = "throne", rank = 5 }
	BEAT, WAY = BEAT or "in", WAY or "street"
end
-- ("ga_<id>@in:ga_e|ga_watch|ga_d|ga_ahead|ga_c|ga_b|ga_take": the one that got away, dressed for that meeting, client/GotAwayScenes)
local AWAY: any = nil
if SCENE:sub(1, 3) == "ga_" then
	local Who = Loader.require(env.shared.Games.BitLeveling.GotAwayWho)
	BEAT, WAY = BEAT or "in", WAY or "ga_e"
	AWAY = Who.byKind[SCENE]
	AWAY.step = tonumber(process.env.STEP) or ({ ga_d = 2, ga_watch = 2, ga_c = 3, ga_ahead = 3, ga_b = 4 })[WAY] or 1
	BossScenes.bosses[SCENE] = { kind = SCENE, scale = AWAY.size[AWAY.step], tall = 14, hover = 0, theme = process.env.THEME or "cavern", rank = AWAY.step }
end
-- (what the city sees: a street, no boss)
local STREET = SCENE == "gateOpen" or SCENE == "crownRise" or SCENE == "duel"
local id = if BossScenes.bosses[SCENE] then SCENE else "orc_warlord"
if not BossScenes.bosses[id] then
	id = next(BossScenes.bosses)
end
local scene = BossScenes.bosses[id]
local place = roblox.Instance.new("Folder")
place.Name = "Gate"
place:SetAttribute("ClientScene", true)
place.Parent = env.workspace
local function street(): any
	local C3 = roblox.Color3.fromRGB
	local function slab(size, at, color, mat)
		local p = roblox.Instance.new("Part")
		p.Anchored, p.CanCollide, p.Transparency = true, true, 0
		p.Size, p.CFrame, p.Color, p.Material = size, CF.new(at), color, roblox.Enum.Material[mat or "Concrete"]
		p.Parent = place
	end
	slab(V(420, 1, 420), V(0, -0.5, 0), C3(66, 68, 74), "Asphalt")
	local r = env.rng and env.rng(5) or Loader.globals.Random.new(5)
	for side = -1, 1, 2 do
		slab(V(16, 0.6, 420), V(side * 44, 0.3, 0), C3(128, 128, 132))
		for i = -4, 4 do
			local h = r:NextInteger(26, 70)
			slab(V(38, h, 40), V(side * 72, h / 2, i * 45), C3(96 + r:NextInteger(0, 40), 98 + r:NextInteger(0, 30), 112 + r:NextInteger(0, 24)))
			for f = 1, math.floor(h / 9) do
				slab(V(0.6, 3, 30), V(side * 52.8, f * 9 - 2, i * 45), C3(255, 214, 150), "Neon")
			end
		end
	end
	return { rooms = { {}, { center = V(0, 0, 0), bossSpot = CF.new(0, 0, 0), entry = V(0, 0, 100), size = V(400, 1, 400), height = 300 } } }
end
-- (the door that shuts: the room it really shuts on, under a Double Dungeon's first hall)
local double = nil
if SCENE == "doorCloses" then
	local theme = DB.themeFor({ boss = id })
	double = DB.build({ kind = "double", theme = theme, rank = 3, seed = 5, origin = V(0, 0, 0), parent = place, stages = DB.plan({ kind = "double", rank = 3, seed = 5, stages = { { kind = "halls" }, { kind = "halls" }, { kind = "halls" }, { kind = "boss", boss = id } } }) })
end
-- (the exam centre, folded: its first hall, from the way in)
-- (KING=corrow|isaura|marrowen|saverne and PACT=tk_trust|tk_pay|tk_away: act 3)
local KING = process.env.KING or "marrowen"
local ACT = { measureCentre = "examhall", measureClerk = "ledgerhall", measureRoof = "kw_" .. KING, measureStep = "measureroom" } :: { [string]: string }
if ACT[SCENE] then
	double = DB.build({ theme = ACT[SCENE], rank = 6, seed = 3, origin = V(0, 0, 0), parent = place, stages = { { kind = "halls", shape = "halls_s" }, { kind = "boss", boss = id } } })
end
local layout = if double then double elseif WORLD or STREET then street() else DB.build({ theme = DB.themeFor({ boss = id }), rank = scene.rank, seed = 3, origin = V(0, 0, 0), parent = place, stages = { { kind = "halls" }, { kind = "boss", boss = id } } })
-- (a white world gives its light back: its lamps as the client turns them down, client/DungeonMood)
do
	local theme = ACT[SCENE] or DB.themeFor({ boss = id })
	if string.sub(theme or "", 1, 3) == "kw_" then
		local mood = Loader.require(env.shared.Hunter.WorldMoods).dungeon(theme)
		for _, l in place:GetDescendants() do
			if l:IsA("PointLight") or l:IsA("SpotLight") then
				l.Brightness, l.Range = math.min(l.Brightness * mood.lamp, mood.lampMost), math.min(l.Range, mood.lampRange)
			end
		end
	end
end
local room = layout.rooms[if ACT[SCENE] then 1 else 2]
local mood = env.lighting
mood.ClockTime, mood.Brightness, mood.Ambient, mood.OutdoorAmbient = 0, 1, roblox.Color3.fromRGB(70, 72, 92), roblox.Color3.fromRGB(60, 62, 80)
local spot = room.bossSpot or CF.new(room.center)
spot = if typeof(spot) == "CFrame" then spot.Position else spot
local toDoor = room.entry or room.center
toDoor = if typeof(toDoor) == "CFrame" then toDoor.Position else toDoor
if double and room.near then
	toDoor = room.near
end
local way = V(toDoor.X - spot.X, 0, toDoor.Z - spot.Z)
way = if way.Magnitude > 1 then way.Unit else V(0, 0, 1)
local actors = {}
-- (what a ray meets: every solid part, as a box)
local solid = {}
for _, p in place:GetDescendants() do
	if p:IsA("BasePart") and p.CanCollide and p.Transparency < 0.9 then
		table.insert(solid, p)
	end
end
local function cast(from: any, dir: any): number?
	local best = nil
	for _, p in solid do
		local a = p.CFrame:PointToObjectSpace(from)
		local d = p.CFrame:VectorToObjectSpace(dir)
		local s = p.Size / 2
		local lo, hi = 0, 1
		for _, ax in { "X", "Y", "Z" } do
			if math.abs(d[ax]) < 1e-6 then
				if math.abs(a[ax]) > s[ax] then
					hi = -1
				end
			else
				local t1, t2 = (-s[ax] - a[ax]) / d[ax], (s[ax] - a[ax]) / d[ax]
				lo, hi = math.max(lo, math.min(t1, t2)), math.min(hi, math.max(t1, t2))
			end
		end
		if hi >= lo and lo > 0 then
			best = math.min(best or 1e9, lo * dir.Magnitude)
		end
	end
	return best
end
local floor = spot.Y - (cast(spot + V(0, 1, 0), V(0, -30, 0)) or 1) + 1
local boss = nil
local bossy = BossScenes.bosses[SCENE] ~= nil
local away = 30
if bossy then
	boss = Actors.monster(env.workspace, scene.kind)
	if AWAY then
		env.hunter("MonsterKit").rebody(boss.model, scene.kind, AWAY.step)
	end
	boss.model:ScaleTo(scene.scale)
	boss.rise *= scene.scale
	boss.lift = scene.hover
	boss:place(CF.new(V(spot.X, floor, spot.Z)) * CF.Angles(0, math.atan2(-way.X, -way.Z), 0))
	boss.model:SetAttribute("Boss", true)
	env.settle({ boss })
	-- (a few of a kind's plates aren't jointed offline: left where they were built)
	for _, d in boss.model:GetDescendants() do
		if d:IsA("BasePart") and (d.CFrame.Position - boss.root.CFrame.Position).Magnitude > scene.tall * 2 then
			d.Transparency = 1
			d:SetAttribute("Stray", true)
		end
	end
	pcall(BossLooks.apply, boss.model, id, { rank = scene.rank })
	-- (its own body took its kind's place: the skeleton is that one's)
	do
		local okR, r = pcall(env.load("MonsterAnim").rig, boss.model)
		boss.rig = if okR then r else boss.rig
	end
	table.insert(actors, boss)
	if WORLD then
		local B = Cine.bounds(boss.model)
		scene.tall = B.top - B.bottom
		boss.tall, boss.up = scene.tall, boss.root.CFrame.Position.Y - B.bottom
		if boss.model:GetAttribute("Colossus") then
			local CA = env.load("ColossusAnim")
			local r = CA.rig(boss.model)
			boss.model:SetAttribute("Rising", true)
			-- (its root is the server's to lift; its joints are ColossusAnim's)
			boss.step = function(_, dt)
				CA.step(r, dt, env.now)
			end
		end
		boss.sink = function(k)
			boss.root.CFrame = CF.new(spot.X, floor + boss.up - (boss.tall + 1) * (1 - k), spot.Z) * boss.root.CFrame.Rotation
		end
	end
	away = 14 + scene.tall * 1.1
end
local me = Actors.person(env.workspace, { name = "Tester", preset = "commander", weapon = { base = ({ mage = "deep_gate_staff", healer = "sage_staff", tanker = "tower_shield", ranger = "sunfire_longbow", fighter = "dragonkin_fang" })[WAY or ARM or ""] or "moonlit_katana", stars = 4 }, rank = math.min(6, scene.rank), class = if BEAT == "last" then WAY else "assassin" }) or Actors.person(env.workspace, { name = "Tester", preset = "commander", rank = 4 })
local stand = V(spot.X, floor, spot.Z) + way * away
if ACT[SCENE] then
	local e = layout.entry.Position
	stand = V(e.X, e.Y, e.Z)
	way = V(spot.X - e.X, 0, spot.Z - e.Z).Unit * -1
	for _, p in place:GetDescendants() do
		if p.Name == "RankCard" then
			env.load("MeasureLook").add(p)
		end
	end
end
me:place(CF.new(stand) * CF.Angles(0, math.atan2(way.X, way.Z), 0))
table.insert(actors, me)
env.settle(actors)
-- (whoever a scene builds for itself, a double or a soldier, is settled with the rest: it steps them)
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
-- a Gate in the road as the street has it (client/HunterLive buildGate), and somebody to fight
local gate, rival = nil, nil
if SCENE == "gateOpen" then
	local GateVfx = env.load("GateVfx")
	local size = 8 + 4 * 3
	local center = CF.new(spot.X, floor + size / 2 + 1.5, spot.Z) * CF.Angles(0, 0.35, 0)
	local v = GateVfx.new(env.workspace, center, size / 2, { red = BEAT == "red", rank = 4 })
	v:open(1.8)
	gate = { core = v.core, size = size, vfx = v, center = center, red = BEAT == "red" }
elseif SCENE == "duel" then
	rival = Actors.person(env.workspace, { name = "Rival", preset = "vanguard", weapon = { base = "sunforged_greatsword" } })
	rival:place(CF.new(V(spot.X, floor, spot.Z)) * CF.Angles(0, math.atan2(-way.X, -way.Z), 0))
	table.insert(actors, rival)
	env.settle(actors)
end
local hum = me.model:FindFirstChildOfClass("Humanoid")
if not hum then
	hum = roblox.Instance.new("Humanoid")
	hum.Parent = me.model
end
hum.Health = if process.env.DOWN then 0 else 100 -- (DOWN=1: you are down)
local player = env.services.Players.LocalPlayer
player.Character = me.model
env.services.Players.GetPlayers = function()
	return { player, rival and { Character = rival.model, UserId = 7, DisplayName = "Rival", Name = "Rival" } or nil }
end
local cam = env.camera
cam.FieldOfView = 70
local eye = stand + V(0, 4.5, 0) + way * 12 + V(0, 3.5, 0)
cam.CFrame = Stage.CF.lookAt(eye, stand + V(0, 4.5, 0))
Cine.configure({
	root = env.workspace, cast = cast,
	clock = function()
		return env.now
	end,
	walking = function()
		return true
	end,
	where = function()
		return if WORLD or STREET then "city" elseif bossy or SCENE:find("^gate") or SCENE == "doorCloses" then "dungeon" else "city"
	end,
	settings = function()
		return { cutscenes = "full" }
	end,
	gateNear = function()
		return gate
	end,
})
local rootAt = if boss then boss.root.CFrame.Position else spot
local def = Bosses.byId and Bosses.byId[id] or Bosses[id] or {}
local color = { r = 0.62, g = 0.5, b = 1 }
local data: any = ({
	gateEnter = { kind = "gateEnter", at = stand, title = "The Sunken Hall", sub = "A flooded crypt", rank = 3 },
	gateCleared = { kind = "gateCleared", title = "The Sunken Hall", rank = 3 },
	gateFailed = { kind = "gateFailed", title = "The Sunken Hall", rank = 3 },
	doorCloses = { kind = "doorCloses", at = toDoor + V(0, 5, 0), look = V(spot.X, floor + 6, spot.Z), title = "THE DOOR CLOSES", rank = 3 },
	crowning1 = { kind = "crowning", tier = 1, title = "Night Blade", subclass = "Shade", sub = "You were never there", element = "shadow", color = color },
	crowning2 = { kind = "crowning", tier = 2, title = "Night Lord", subclass = "Shade", sub = "The dark answers you", element = "shadow", color = color },
	crowning3 = { kind = "crowning", tier = 3, title = "The Long Night", subclass = "Shade", sub = "Nobody hunts after you", element = "shadow", color = color },
	classUp = { kind = "classUp", tier = 2, title = "Night Blade", sub = "Your class has grown.", element = "shadow" },
	rankUp = { kind = "rankUp", rank = 5, from = 4 },
	gateOpen = { kind = "gateOpen", at = V(spot.X, floor, spot.Z), rank = 4, red = BEAT == "red", title = "A GATE HAS OPENED", sub = "Station Road" },
	crownRise = { kind = "crownRise", at = V(spot.X, floor, spot.Z), rank = 5, title = "THE OLD CROWNS", sub = "Hold two districts. Then meet at the plaza." },
	duel = { kind = "duel" },
	measureRoof = { kind = "measureRoof", at = stand, hall = V(room.center.X, room.floorY or floor, room.center.Z), wide = room.size.X, deep = room.size.Y, high = room.height, title = "Kings Without Worlds", sub = "The Mown Field", rank = 6, king = KING, pact = process.env.PACT or "tk_trust" },
	-- (WHO=te_all|te_few|te_alone: act 5)
	measureStep = { kind = "measureStep", at = stand, hall = V(room.center.X, room.floorY or floor, room.center.Z), wide = room.size.X, deep = room.size.Y, high = room.height, title = "Nobody's Number", sub = "The last step", rank = 6, who = process.env.WHO or "te_all" },
	measureClerk = { kind = "measureClerk", at = stand, hall = V(room.center.X, room.floorY or floor, room.center.Z), wide = room.size.X, deep = room.size.Y, high = room.height, title = "The Debt", sub = "It has you in writing", rank = 6, moves = { "Quickstep Cut", "Falling Star", "Night Garden", "Iron Breath", "The Long Dark" }, taken = "Night Garden" },
	measureCentre = { kind = "measureCentre", at = stand, hall = V(room.center.X, room.floorY or floor, room.center.Z), wide = room.size.X, deep = room.size.Y, high = room.height, title = "The Exam Center, Folded", sub = "It has been waiting to read you", rank = 6 },
} :: any)[SCENE]
if bossy then
	local okS, score = pcall(function()
		return EncounterScore.bind(boss.model, id, DB.themeFor({ boss = id }), scene.rank, nil)
	end)
	data = { kind = "bossIntro", boss = id, theme = scene.theme, at = rootAt, body = boss.model, title = def.name or string.gsub(id, "_", " "), sub = def.title, rank = scene.rank, monster = scene.kind, hold = Loader.require(env.shared.Games.BitLeveling.BossEntrances).seconds(Loader.require(env.shared.Games.BitLeveling.BossEntrances).pick(id, scene.kind, scene.theme)), score = if okS then score else nil }
	if BEAT == "phase" then
		data.kind, data.way, data.phase, data.of, data.hold, data.line = "bossPhase", WAY, 2, 3, 3, "It stops holding back."
	elseif WORLD then
		local at = V(spot.X, floor, spot.Z)
		boss.sink(0)
		env.settle({ boss })
		data = { kind = "worldBoss", kind2 = "worldBoss", id = SCENE, tone = WORLD.status, body = boss.model, score = data.score, at = at, title = WORLD.name, sub = WORLD.title .. ", at the Plaza", rank = 5, hold = 4.6,
			rise = { t0 = env.now - 0.25, tall = boss.tall, up = boss.up } }
	elseif BEAT == "in" then
		data.staging = WAY
		if AWAY then
			local GA = Loader.require(env.shared.Games.BitLeveling.GotAway)
			local take = WAY == "ga_take"
			data.ga, data.title, data.sub, data.scale, data.score, data.seen = AWAY.id, AWAY.name, AWAY.title, scene.scale, nil, false
			data.kicker = "SOMETHING CAME IN AFTER YOU"
			data.hold = if take then (if AWAY.step == 1 then 6.2 else 4.6) else Loader.require(env.shared.Games.BitLeveling.BossEntrances).seconds(WAY)
			if WAY == "ga_watch" then
				data.hold, data.plain, data.kicker, data.sub = 3.9, true, "IT NEVER LEFT", AWAY.see.watch
			elseif WAY == "ga_ahead" then
				data.hold, data.plain, data.kicker, data.sub, data.turn = 3.6, true, "IT HAS SANA", "Get to the last door before it does", 1
				local how = ({ latchkey = "back", threecount = "shoulder", shears = "side", sevenlights = "side", nobody = "arm", tumbledown = "side", nib = "head", sunday = "arm" })[AWAY.id]
				if how then
					local who = Actors.person(env.workspace, { name = "Sana", preset = "vanguard" })
					who:place(CF.new(V(boss.root.CFrame.Position.X, floor, boss.root.CFrame.Position.Z)))
					env.settle({ who })
					data.carried, data.carry = who.model, how
				end
			elseif WAY == "ga_end" then
				data.fin, data.hold, data.plain, data.kicker, data.title, data.sub = process.env.FIN or "freed", 4.8, true, AWAY.name, "You let it go", "The ribbon from your first Gate is back where it belongs"
			elseif take then
				data.why, data.took, data.plain, data.kicker, data.title, data.sub = "held", AWAY.step == 1 or nil, true, AWAY.name, "It took " .. GA.thing({ took = { k = "ribbon" } }), "Now it has your mark. And you have its."
			end
			if take and AWAY.step == 3 and me and me.root then
				-- (the chase: who it lets go of stands where the server puts them)
				local who = Actors.person(env.workspace, { name = "Sana", preset = "vanguard" })
				local root = boss.root.CFrame
				local at = V(root.Position.X, floor, root.Position.Z) + root.LookVector * V(1, 0, 1) * -12 + root.RightVector * 13
				local to = me.root.CFrame.Position
				who:place(CF.new(at) * CF.Angles(0, math.atan2(at.X - to.X, at.Z - to.Z), 0))
				env.settle({ who })
				local r = who.root.CFrame.Position
				data.near, data.hold, data.title, data.sub = { r.X, r.Y, r.Z }, 6.5, "It let go of Sana", "Next time there's nowhere left to run."
			end
			BossScenes.bosses[SCENE] = nil
		end
		data.hold = if AWAY then data.hold else Loader.require(env.shared.Games.BitLeveling.BossEntrances).seconds(WAY)
	elseif BEAT == "last" then
		me.model:SetAttribute("Class", WAY)
		me.model:SetAttribute("Subclass", CROWN)
		me.model:SetAttribute("CrownPath", CROWN)
		me:stance(99)
		data.kind, data.killer, data.who, data.hold = "lastBlow", player.UserId, "Tester", 3.8
		boss.model:SetAttribute("FilmedEnd", true)
	end
	print("score", okS, if okS and score then score.script .. " form " .. tostring(score.form) else score)
end
local plan = Cine.plan(data)
for _, sh in plan.shots do
	local e0, a0 = sh.move(0)
	local e1 = sh.move(1)
	print(string.format("  shot %.2f +%.2f", sh.t0, sh.dur), e0, "->", e1, "at", a0)
end
for _, f in plan.cleanup or {} do
	f()
end
local ok, why = Cine.play(data)
print(SCENE, "tall", scene.tall, ok, why)
local B = boss and Cine.bounds(boss.model)
if B then
	print("bounds", B.center, B.size, "you", me.root.CFrame.Position, "floor", floor, "room", room.center, room.size, room.height)
end
local cur = Cine.current()
assert(cur, "nothing plays")
print("length", cur.length, "hp", hum.Health)
-- (what is around the lens, from the room as it was built)
do
	local all = {}
	for _, d in env.workspace:GetDescendants() do
		if d:IsA("BasePart") and d.Size.Magnitude < 12 and not (boss and boss.model and d:IsDescendantOf(boss.model)) then
			-- (0 in Roblox; not there at all until it is set, here)
			pcall(function()
				d.LocalTransparencyModifier = 0
			end)
			table.insert(all, d)
		end
	end
	pcall(roblox.implementMethod, "Workspace", "GetPartBoundsInRadius", function(_, at: any, r: number)
		local out = {}
		for _, q in all do
			if q.Parent then
				local l = q.CFrame:PointToObjectSpace(at)
				local s = q.Size * 0.5
				local x, y, z = math.max(0, math.abs(l.X) - s.X), math.max(0, math.abs(l.Y) - s.Y), math.max(0, math.abs(l.Z) - s.Z)
				if x * x + y * y + z * z < r * r then
					table.insert(out, q)
				end
			end
		end
		return out
	end)
end
local moments = {}
for i = 3, #args do
	table.insert(moments, tonumber(args[i]))
end
if #moments == 0 then
	for _, sh in plan.shots do
		table.insert(moments, sh.t0 + sh.dur * 0.6)
	end
	if #plan.shots == 0 then
		moments = { 0.7, 1.55, 1.8 }
	end
end
table.sort(moments)
local t, n = 0, 0
for _, m in moments do
	while t < m and Cine.showing() do
		env.step(1 / 30)
		for _, a in actors do
			a:step(1 / 30)
		end
		if gate then
			gate.vfx:step(1 / 30)
		end
		-- (its parts go where its joints say in every step, as in the game: a lens may be following its head)
		if boss then
			env.settle({ boss })
		end
		t += 1 / 30
	end
	env.settle(actors)
	for i = #extras, 1, -1 do
		if extras[i].dead or not extras[i].model.Parent then
			table.remove(extras, i)
		end
	end
	env.settle(extras)
	if not Cine.showing() then
		print("over at", t, Cine.guard().last, hum.Health)
		break
	end
	n += 1
	-- (a set with a light of its own: client/WorldLight writes it while you walk; nobody walks here)
	local set = env.load("WorldLight").sceneMood()
	if set then
		mood.ClockTime, mood.Brightness, mood.Ambient, mood.OutdoorAmbient, mood.ExposureCompensation = set.clock, set.brightness, set.ambient, set.outdoor, set.exposure
		if not mood:FindFirstChildOfClass("Atmosphere") then
			roblox.Instance.new("Atmosphere").Parent = mood
		end
		for _, c in mood:GetChildren() do
			if c:IsA("Atmosphere") then
				c.Density, c.Haze, c.Color = set.air.density, set.air.haze, set.air.color
			end
		end
	end
	local name = string.format("%s_%d", LABEL, n)
	local f = Dump.write(env, string.format("%s/%s.json", OUT, name), if process.env.DEVICE == "tall" then { w = 300, h = 640 } else { w = 640, h = 360 })
	Dump.gui(env, string.format("%s/%s.gui.json", OUT, name), name)
	print(name, string.format("%.2f", t), #f.parts, #f.rigs, #f.lights, "eye", cam.CFrame.Position)
end
for i, e in env.errors or {} do
	if i < 8 then
		print("ERR", e)
	end
end
for i, e in env.warnings do
	if i < 8 then
		print("WARN", e)
	end
end
