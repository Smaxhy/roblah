--[[
	EFFECTS WITHOUT OUR OWN PICTURES AND MESHES: what a player sees where Roblox doesn't give the
	client editable memory (seen in a real play-test: "vfx dont work, it's just blocks"):
	  - every picture name the effect code asks for has a stand-in made of what ships with Roblox
	    (client/FxShipped), and only files that are really in the client are named
	  - every effect a player sees is played (moves, blows, staffs, monsters' marks and attacks, floor
	    marks, bosses, a Hunter's own, weapons, Gates, scenes), and every frame every part in the world
	    that is not a body is looked at (tests/block_census): no lit (Neon) shape, no plain block, no
	    flat sheet, no bare ribbon, no plain square
	  - every move draws something of light, nothing fails, and the caps hold
	Run: lune run tests/plain_fx_check [low|base|high] [part/of] [section,section] [table]
	     (e.g. base 1/4 moves: every fourth move; table: prints every row, with its place in the code)
	     PLAY_ONLY=pitfall,catcher lune run tests/plain_fx_check base wide      those plays, all their forms
	     PLAY_AS=wx_crescent_full_moon,wt_sling_storm_volley … base wide        their plays, as these moves have them
	     (an axe thrower's is drawn with axes, a moon staff's with a moon)
]]
local process = require("@lune/process")
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local H = require("../tools/vfx/fx_harness")
local Census = require("./block_census")

-- A crash of Lune itself ends with exit code 0, and would read as a pass. So the run is a child of this
-- one, and only its own last line ("all good") counts.
if not process.env.PLAIN_FX_CHILD then
	local args = { "run", "tests/plain_fx_check", "--" }
	for _, a in process.args do
		if a ~= "--" then
			table.insert(args, a)
		end
	end
	local env = {}
	for k, v in process.env do
		env[k] = v
	end
	env.PLAIN_FX_CHILD = "1"
	local stdio, task = require("@lune/stdio"), require("@lune/task")
	local child = process.create("lune", args, { env = env })
	task.spawn(function()
		while true do
			local s = child.stderr:read()
			if not s then
				break
			end
			stdio.ewrite(s)
		end
	end)
	local tail = ""
	while true do
		local s = child.stdout:read()
		if not s then
			break
		end
		stdio.write(s)
		tail = string.sub(tail .. s, -4000)
	end
	local last = string.match(tail, "([^\n]+)%s*$") or ""
	if child:status().ok and string.match(last, "^plain effects %(%a+%): all good$") then
		process.exit(0)
	end
	if not string.match(last, "^plain effects %(%a+%): ") then
		print("plain effects: FAILED, it never got to its end (Lune crashed or was stopped)")
	end
	process.exit(1)
end

local V = roblox.Vector3.new
local failed = 0
local function check(ok: any, name: string, extra: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. name .. (if not ok and extra ~= nil and extra ~= "" then " (" .. tostring(extra) .. ")" else ""))
	if not ok then
		failed += 1
	end
end
local TIER, part, of, only, TABLE = "base", nil, nil, nil, false
for _, a in process.args do
	if a == "low" or a == "base" or a == "high" then
		TIER = a
	elseif string.match(a, "^%d+/%d+$") then
		part, of = string.match(a, "(%d+)/(%d+)")
	elseif a == "table" then
		TABLE = true
	elseif a ~= "--" then
		only = only or {}
		for w in string.gmatch(a, "%a+") do
			only[w] = true
		end
	end
end
local h = H.new({ tier = TIER, step = 1 / 30, noImages = true, random = true })
local Shipped, Sprites, A = h.optional("FxShipped"), h.FxSprites, h.Abilities
check(Shipped ~= nil, "client/FxShipped loads")

-- 1. names
local IN_CLIENT = {}
for _, n in { "common_alpha.dds", "explosion_alpha.dds", "explosion_color.dds", "explosion01_core_main.dds", "explosion01_implosion_main.dds", "explosion01_shockwave_main.dds", "explosion01_smoke_main.dds", "fire_main.dds", "fire_sparks_main.dds", "forcefield_glow_main.dds", "forcefield_vortex_main.dds", "smoke_main.dds", "sparkles_main.dds", "SquareParticle.png" } do
	IN_CLIENT["rbxasset://textures/particles/" .. n] = true
end
local unknown = {}
for name, id in Shipped.TEX do
	if not IN_CLIENT[id] then
		table.insert(unknown, name .. " = " .. id)
	end
end
check(#unknown == 0, "only textures every Roblox client has", table.concat(unknown, ", "))
local none, asked = {}, 0
for _, file in fs.readDir("src/client") do
	if string.match(file, "%.luau$") then
		local src = fs.readFile("src/client/" .. file)
		for _, pat in { "%.emit%(\"([%w_]+)\"", "%.plane%(\"([%w_]+)\"", "%.burst%(\"([%w_]+)\"", "spr%(\"([%w_]+)\"", "pics%(\"([%w_]+)\"", "picture%(\"([%w_]+)\"" } do
			for name in string.gmatch(src, pat) do
				if not (file == "FxTextures.luau") then
					asked += 1
					if not Sprites.can(name) and not Sprites.can(name, "plane") then
						none[file .. " " .. name] = true
					end
				end
			end
		end
	end
end
local list = {}
for k in none do
	table.insert(list, k)
end
check(asked > 100 and #list == 0, "every picture asked for has a stand-in", table.concat(list, ", "))

-- 1b. nobody makes a lit part of their own without client/FxShipped to turn it into light. (What stands
-- somewhere and IS a lamp, a sign or a lit window is scenery, and a body's own pieces are a body.)
local SCENERY = {
	["BossPhases"] = "pieces of the boss's own body", ["BackdropCity"] = "the city behind the menus", ["CombatWorld"] = "the effects room's own walls", ["DungeonMood"] = "reads parts, makes none", ["GateProps"] = "the police line: lamps",
	["LifeMarks"] = "a lamp in the street", ["SteppeWorld"] = "the lamps of the Hollow Steppe's canyon, on their posts and strings and far below: each a mesh of its own, and nothing at all where no mesh can be built", ["CarnivalFx"] = "the three round lamps over the Last Guest, each with its cap and its light: they go out one by one", ["SaltwindWorld"] = "the lighthouse's own lamp, lit or out (what it makes itself is never seen: light hangs on it)", ["JejuWorld"] = "the lamp in a hand, and small gold lights on the steps and between two hands: each a round egg, none a block", ["LavaWorld"] = "the lava of Kettlehorn itself: drops and lumps of it, bombs of rock with a fire in them, hot ash, and lightning far up in the smoke: all of it round, none a block", ["SaltwindHelps"] = "a round paper lamp that hangs in the hall, with its candle", ["FormFx"] = "a body's two eyes", ["PlaceSets"] = "rooms", ["RiverTraffic"] = "boats", ["KingScenes"] = "the roof over the city: lit windows, a lit door and the moon", ["OpeningSet"] = "the opening film's bridge: its street lamps, lit windows, headlights and beacons", ["DungeonShow"] = "a hall's own set: a lift and its lamps, the cracks of a stone that rolls", ["NpcPoses"] = "the lit screen of a phone in a hand", ["PlayerFx"] = "asks CombatFx.asLight", ["CombatFx"] = "the pool itself", ["FxPieces"] = "the pool's", ["FxShipped"] = "the light itself",
}
local raw = {}
for _, file in fs.readDir("src/client") do
	local name = string.match(file, "^(.+)%.luau$")
	if name and not SCENERY[name] then
		local src = fs.readFile("src/client/" .. file)
		local makes = string.find(src, 'Instance.new%("Part"%)') or string.find(src, 'make%("Part"') or string.find(src, 'new%("Part"') or string.find(src, 'Instance.new%(class or "Part"%)')
		if makes and (string.find(src, "Material.Neon", 1, true) or string.find(src, "M.Neon", 1, true)) and not string.find(src, "FxShipped", 1, true) then
			table.insert(raw, name)
		end
	end
end
check(#raw == 0, "every maker of lit parts hands them to client/FxShipped", table.concat(raw, ", "))

-- 2. everything there is to see, a frame at a time
local errors = {}
h.onError = function(e)
	table.insert(errors, tostring(e))
end
h.onWarn = h.onError
-- (what stands in the world: a body, with its weapon. By attribute: Lune hands out a new face for the
-- same instance each time, so it can't be a table's key)
local function body(d: any): boolean
	local m = d:FindFirstAncestorOfClass("Model")
	while m do
		if m:GetAttribute("ABody") then
			return true
		end
		m = m:FindFirstAncestorOfClass("Model")
	end
	return d.Name == "Figure" -- (a summoned figure is built like the players)
end
local census = Census(h, body)
local over, dark = {}, {}
local steppers: { () -> () } = {}
local DT = 1 / 30
local function run(t: number, name: string)
	local till = h.now() + t
	while h.now() < till - 1e-6 do
		h.advance(h.now() + DT)
		for _, f in steppers do
			f()
		end
		census.look(name, DT)
	end
	local c = Shipped.counts()
	local caps = Shipped.caps()
	if c.emitters > caps.emitters or c.beams > caps.beams then
		over[name] = c.emitters .. " emitters, " .. c.beams .. " beams"
	end
end
local function P(v: any)
	return { v.X, v.Y, v.Z }
end
local C3 = roblox.Color3.fromRGB
local at, to = V(0, 3, 5), V(0, 3, -7)
local made = 0
h.onEmit = function(pe, n)
	made += n or 1
	census.emitted(pe)
end
local function drawn(): number
	return made + Shipped.drawn
end
local function say(t: any): string
	local l, n = {}, 0
	for k, v in t do
		n += 1
		if n <= 14 then
			table.insert(l, k .. ": " .. v)
		end
	end
	return n .. ": " .. table.concat(l, "; ")
end
local sections: { { any } } = {}
local function section(name: string, f: () -> ())
	table.insert(sections, { name, f })
end
local pulses: { [string]: boolean } = {}
local function pulse(name: string, t: number, f: () -> ())
	census.label = name
	pulses[name] = true
	local ok, err = pcall(f)
	if not ok then
		table.insert(errors, name .. ": " .. tostring(err))
	elseif err == false then
		pulses[name] = nil -- (there is nothing of this to show: another file draws it)
	end
	run(t, name)
end
local F = h.CombatFx
local ELEMENTS = { "physical", "fire", "frost", "lightning", "earth", "holy", "void", "venom", "wind", "water", "life", "mana", "sound" }
local function stand(base: string?, where: any?, stars: number?, shiny: boolean?): any
	local m = h.rig(base or "plain_katana", where or V(0, 3, 5), stars or 2, shiny)
	h.unwrap(m):SetAttribute("ABody", true)
	return m
end

section("moves", function()
	h.casterModel = stand()
	local moves = 0
	for i, ab in A.list do
		if not ab.play and ab.shape and (not of or i % tonumber(of) == tonumber(part) - 1) then
			moves += 1
			local class = if ab.class == "any" then "fighter" else ab.class
			local d = {
				fx = "ability", ability = ab.id, element = ab.element, kind = ab.kind, shape = ab.shape, tier = ab.tier, slot = ab.slot, casterClass = class,
				player = 1, rank = 4, at = P(at), dir = { 0, 0, -1 }, floor = 0, radius = ab.radius, range = ab.range, duration = math.min(ab.duration or 1, 1), to = P(to),
				targets = { P(to), P(to + V(5, 0, 2)) }, healed = { P(at) }, cast = 0.3, grade = 0,
			}
			local before = drawn()
			pcall(function()
				d.fx = "abilityCast"
				h.SkillFx.cast(d)
			end)
			run(0.3, ab.id)
			d.fx = "ability"
			local ok, err = pcall(h.SkillFx.play, d)
			if not ok then
				table.insert(errors, ab.id .. ": " .. tostring(err))
			end
			run(0.9, ab.id)
			if drawn() - before < 3 then
				dark[ab.id] = tostring(drawn() - before)
			end
			h.advance(h.now() + 1.2)
			h.reset()
		end
	end
	-- (most moves are a play of their own by now: those are drawn in tests/play_fx_check and further down)
	local own = 0
	for _, ab in A.list do
		own += if ab.play then 1 else 0
	end
	check(own > 1000 and (moves > 0 or own >= #A.list - 60), "the moves are cast: " .. own .. " are plays of their own, " .. moves .. " are not", #A.list)
	check(next(dark) == nil, "every move draws light", say(dark))
end)

-- WATER, ICE, EARTH, SHIELDS: what makes a loose part and what lends one out never gives a wide box you see
-- through, a wide coloured one or a wide sheet; and no play of the plays (client/PlayFx) shows one
section("wide", function()
	local M = roblox.Enum.Material
	local wrong = {}
	local function seen(p: any): boolean
		return p ~= nil and not h.unwrap(p):GetAttribute("OfLight")
	end
	for _, c in { { "water", V(3.8, 6, 3), M.Glass, 0.25 }, { "ice", V(4, 6, 1.6), M.Ice, 0.2 }, { "a shield", V(4, 5, 0.3), M.SmoothPlastic, 0 }, { "a wall of earth", V(6, 7, 0.4), M.Slate, 0 }, { "a sheet of steel", V(3, 5, 0.2), M.Metal, 0 } } do
		local loose = h.SkillFx.kit.part({ Size = c[2], CFrame = roblox.CFrame.new(0, 3, 0), Material = c[3], Transparency = c[4], Color = C3(90, 160, 230) }, 0.4)
		local lent = F.livePart(nil, { Size = c[2], CFrame = roblox.CFrame.new(8, 3, 0), Material = c[3], Transparency = c[4], Color = C3(90, 160, 230) }, 0.4)
		if seen(loose) or seen(lent) then
			table.insert(wrong, c[1])
		end
		run(0.5, c[1])
	end
	-- (a chip and a rock stay solid)
	local rock = h.SkillFx.kit.part({ Size = V(3, 3, 2.6), CFrame = roblox.CFrame.new(0, 3, 0), Material = M.Slate, Color = C3(90, 80, 70) }, 0.4)
	if not seen(rock) then
		table.insert(wrong, "a rock is gone")
	end
	check(#wrong == 0, "water, ice, shields and walls are strokes of light, never a wide box", table.concat(wrong, ", "))
	local Play = h.optional("PlayFx")
	local done, plays = {}, 0
	h.casterModel = stand()
	for _, ab in A.list do
		-- (one of each play; "forms": every form of each, nine minutes)
		-- (PLAY_ONLY=play,play in the environment: those plays, every form of each; PLAY_AS=id,id: these moves)
		local asked, as = process.env.PLAY_ONLY, process.env.PLAY_AS
		local key = if ab.play then ab.play .. (if asked or (only and only.forms) then "/" .. tostring(ab.form) else "") else nil
		if key and asked and not table.find(string.split(asked, ","), ab.play) then
			key = nil
		end
		if as then
			key = if ab.play and table.find(string.split(as, ","), ab.id) then ab.id else nil
		end
		local mineNow = false
		if key and not done[key] then
			done[key], plays = true, plays + 1
			mineNow = not of or plays % tonumber(of) == tonumber(part) - 1
		end
		if mineNow then
			local n = 9000 + #ab.id
			for ev in Play.ON[ab.play] or {} do
				pcall(Play.on, {
					fx = "play", play = ab.play, form = ab.form, ev = ev, n = n, k = 1, ability = ab.id, element = ab.element, class = if ab.class == "any" then "fighter" else ab.class, slot = ab.slot, tier = ab.tier, player = 1,
					at = P(at), to = P(to), dir = { 0, 0, -1 }, floor = 0, radius = ab.radius or 8, range = ab.range or 20, width = ab.width or 5, time = 0.6, left = 1, hold = 0.6, stage = 3, targets = { P(to), P(to + V(5, 0, 2)) }, points = { P(to), P(at) },
				})
				-- (two looks are enough for things that stand or fly: this one runs with every release)
				for _, t in { 0.1, 0.25 } do
					h.advance(h.now() + t)
					census.look(ab.id .. " " .. ev, t)
				end
			end
			Play.clear()
			h.reset()
			h.casterModel = stand()
		end
	end
end)

section("blows", function()
	for _, el in ELEMENTS do
		for w = 0, 3 do
			pulse("hit " .. el, 0.6, function()
				F.impact(V(0, 3, 0), { element = el, weight = w, dir = V(0, 0, -1), me = true, floor = 0 })
			end)
		end
		pulse("mark " .. el, 0.5, function()
			F.decal(V(0, 0, 0), el, 4, 1)
			F.elementBurst(V(0, 3, 0), el, 1.4)
			F.flourish(V(4, 3, 0), el, 1)
			F.crystals(V(-4, 3, 0), F.palette(el).core, 6)
		end)
	end
	for _, c in {
		{ "bossPhase", at, nil, 0, 8 }, { "bossFall", at, nil, 0, 8 }, { "bossSummon", at, 3 }, { "bossOpen", at, 0.4 }, { "chest", at, true, true, true, true }, { "chest", at }, { "door", at }, { "roomClear", at }, { "kill", at, 3 }, { "kill", at, 8 },
		{ "dissolve", nil, nil, at }, { "volatileBurst", at, 8 }, { "trapSpikes", V(0, 0, 0), 6, true }, { "slam", V(0, 0, 0), 10, nil, true }, { "parry", at, V(0, 0, -1), true }, { "guard", at, V(0, 0, -1), nil, true }, { "potion", at }, { "playerHit", at, 3, true },
		{ "elite", at, "burning" }, { "sealed", at, true }, { "allyDown", at }, { "stagger", at, nil, 0.6 }, { "windup", at, C3(255, 90, 60), 0.5, 0 }, { "statusHit", at, "burn" }, { "statusHit", at, "chill" }, { "statusHit", at, "poison" }, { "statusHit", at, "bleed" },
		{ "cinematic", at, C3(255, 180, 90), { mine = true, ult = true } }, { "shards", at, 8 }, { "debris", at, 8 }, { "chips", at, 8, C3(120, 110, 100) }, { "sphere", at, C3(120, 200, 255), 1, 6, 0.4 }, { "afterimage", nil, C3(120, 200, 255), 0.4, at },
		{ "dash", at, to, C3(120, 200, 255) }, { "duelGo" }, { "duelEnd", true }, { "bolt", at, to, { color = C3(200, 230, 255) } }, { "streak", at, to, C3(200, 230, 255), 0.6, 0.3 }, { "slashArc", roblox.CFrame.new(at), { color = C3(200, 230, 255), radius = 5 } },
	} do
		pulse(c[1], 0.9, function()
			F[c[1]](table.unpack(c, 2, 7))
			return c[1] ~= "duelGo" and c[1] ~= "duelEnd" -- (at your own feet: nobody stands here)
		end)
	end
	for _, kind in { "burst", "chain", "execute", "heal", "shield", "bleed", "frost" } do
		pulse("proc " .. kind, 0.5, function()
			F.proc({ kind = kind, element = "fire", rank = 5, at = P(at), to = P(to) })
		end)
	end
end)

section("staffs", function()
	local MB = h.optional("MageBeamFx")
	local Specs = require("./loader").require(h.shared.Hunter.MageBeams)
	local specs = {}
	for fam in Specs.FAMILY do
		table.insert(specs, Specs.spec(fam, 5, "none"))
	end
	for el in Specs.ELEMENT do
		table.insert(specs, Specs.spec("staff", 4, el))
	end
	for _, spec in specs do
		local folder = roblox.Instance.new("Folder")
		folder.Parent = h.workspace
		pulse("a staff's shot, " .. tostring(spec.pattern), 0.6, function()
			MB.draw(h.wrap(folder), V(0, 4, 5), V(0, 3, -18), spec, 2)
		end)
		folder:Destroy()
	end
end)

local function stage(): any
	local f = roblox.Instance.new("Folder")
	f.Parent = h.workspace
	return f
end
section("monsters", function()
	local MA = h.optional("MonsterAnim")
	MA.fxParent = h.wrap(stage())
	table.insert(steppers, function()
		MA.stepFx(DT)
	end)
	for _, bare in { false, true } do
		if bare then
			MA.noFx(true) -- (client/CombatFx missing or broken: the soft stand-ins)
		end
		for _, kind in { "tele_ring", "tele_cone", "tele_line", "shot:ball", "shot:arrow", "shot:boulder", "burst", "cone", "beam", "rain", "bolt", "meteor", "quake", "heal", "buff", "summon", "dust", "cloud", "blink", "shield" } do
			local what, how = string.match(kind, "^([%a_]+):?(%a*)")
			pulse((if bare then "(no CombatFx) " else "") .. "a monster's " .. kind, 1.4, function()
				MA.fx({ what = what, kind = if how ~= "" then how else nil, at = P(at), to = P(to), points = { P(to) }, dir = { 0, 0, -1 }, r = 8, n = 5, t = 0.8, w = 4, len = 20, a = 60, angle = 30, c = { 255, 90, 60 }, seed = 4 })
			end)
		end
	end
	MA.noFx(false)
	-- (the Night Carnival's 56, each with its warning and what lands: client/CarnivalFx)
	local Show = require("./loader").require(h.shared.Hunter.CarnivalAttacks)
	-- (and the kettlekin's, by the same rules: Hunter/LavaAttacks, client/LavaFx)
	local Kettle = require("./loader").require(h.shared.Hunter.LavaAttacks)
	local ids = {}
	for _, list in { Show.LIST, Kettle.LIST } do
		for id in list do
			table.insert(ids, id)
		end
	end
	table.sort(ids)
	for k, id in ids do
		local a = Show.find(id)
		pulse((if Kettle.LIST[id] then "the kettlekin's " else "the carnival's ") .. a.name, 1.5, function()
			local d = { key = k, id = id, at = { 0, 0, -6 }, dir = { 0, 0, -1 }, by = { 0, 0, 0 }, size = 2, t = 0.4 }
			d.what = "cv_tele"
			MA.fx(d)
			run(0.3, "the carnival's " .. a.name)
			d.what, d.n = "cv_hit", 1
			MA.fx(d)
		end)
	end
	-- (and the bow of the last show's host: three lamps going out, a glove over everybody, a quiet house)
	pulse("the last guest's bow", 5, function()
		MA.fx({ what = "cv_bow", at = { 0, 0, -10 }, down = 1, light = 1, tall = 23 })
		run(1.2, "the last guest's bow")
		local worn = 0
		for _, p in h.workspace:GetDescendants() do
			if p.Name == "ShowLampLight" and p:GetAttribute("Worn") and p:FindFirstChildWhichIsA("Beam") then
				worn += 1
			end
		end
		check(worn == 3, "each of its three lamps is lit with light, not a glowing piece", worn)
		MA.fx({ what = "cv_dark", n = 1 })
		MA.fx({ what = "cv_clap", player = 1 })
	end)
	pulse("the last guest's open chest", 2, function()
		MA.fx({ what = "cv_still", at = { 0, 0, -10 }, secs = 2, core = true })
	end)
end)

section("marks", function()
	local CW = h.optional("CombatWorld")
	CW.init({ root = h.wrap(stage()) })
	table.insert(steppers, function()
		CW.step(DT)
	end)
	for i, source in { "monster", "elite", "boss", "trap" } do
		for j, shape in { "circle", "line", "cone", "ring" } do
			pulse("a floor mark, " .. shape .. " of a " .. source, 1.1, function()
				CW.telegraph({ id = i * 10 + j, shape = shape, source = source, at = { 0, 0, 0 }, dir = { 0, 0, -1 }, radius = 10, inner = 5, width = 6, length = 22, angle = 80, time = 1 })
			end)
			pulse("a floor mark lands, " .. shape .. " of a " .. source, 0.6, function()
				CW.telegraphEnd({ id = i * 10 + j, hit = true })
			end)
		end
	end
end)

section("hunters", function()
	local me = stand("crystal_longsword", V(0, 3, 5), 5, true)
	local PF = h.optional("PlayerFx")
	PF.root = h.wrap(stage())
	table.insert(steppers, function()
		PF.step(DT)
	end)
	PF.setLocal(me)
	PF.watch(me)
	for _, name in { "charge", "runes", "levelUp", "awaken", "flinch", "footstep" } do
		pulse("a Hunter's " .. name, 1.2, function()
			PF[name](me, if name == "footstep" then "Right" else C3(120, 200, 255), if name == "footstep" then true else 0.6)
		end)
	end
	pulse("a Hunter's afterimage", 0.6, function()
		PF.afterimage(me, C3(190, 140, 255), V(1, 0, 0))
	end)
	pulse("a Hunter's guard", 0.6, function()
		h.unwrap(me):SetAttribute("Blocking", true)
		PF.guard(me, true)
	end)
	pulse("a Hunter's guard put down", 0.4, function()
		h.unwrap(me):SetAttribute("Blocking", nil)
		PF.guard(me, false)
	end)
	for _, el in { "burn", "chill", "poison", "bleed", "weaken" } do
		h.unwrap(me):SetAttribute("Status_" .. el, 1)
	end
	local RF, MF = h.optional("RunFx"), h.optional("MoveFx")
	pulse("a run and a dash", 0.8, function()
		RF.burst(me, V(0, 0, -1))
		RF.footfall(me, "Right")
		MF.dash(me, V(0, 0, -1), "dash", V(0, 3, 9))
		MF.land(me, 1, true)
	end)
	local Beats = h.optional("MoveBeats")
	for i, el in ELEMENTS do
		pulse("a class upgraded, " .. el, 1.6, function()
			Beats.rise(V(0, 0, 5), { color = roblox.Color3.fromHSV(i / 13, 0.7, 1), element = el, tier = 4 + i % 3, wait = 0.8 })
		end)
		pulse("a monster's blow lands, " .. el, 0.8, function()
			Beats.monster(at, 0, roblox.Color3.fromHSV(i / 13, 0.7, 1), el, 6, true)
		end)
		h.reset()
	end
	pulse("a boss falls", 1.4, function()
		Beats.fall(at, 0, C3(200, 60, 60), 8)
		Beats.turn(at, 0, C3(200, 60, 60), 8)
	end)
end)

-- THE FORM (client/FormFx, client/FormUltFx): its coming, the body it makes, at every tier, and the
-- ultimates it changes; and what one body may carry (sixteen of them can stand in a city)
section("forms", function()
	local FB = require("../tools/vfx/form_beats")
	-- (it is your own body, and the settings the client would have on this machine)
	local you: any = { UserId = 1 }
	h.player = you
	local Set = h.optional("Graphics")
	if Set then
		Set.applied = if TIER == "low" then "low" else "high"
	end
	local PF, RF, FX = h.optional("PlayFx"), h.optional("ReignFx"), h.optional("FormFx")
	local who = { "fighter", "mage", "assassin", "tanker", "ranger", "healer" }
	for id in FB.CLASS_OF do
		table.insert(who, id)
	end
	table.sort(who)
	local heavy: { string } = {}
	local CA, auraOf = h.optional("CrownAura"), nil :: any
	table.insert(steppers, function()
		if auraOf then
			CA.stepBody(auraOf, h.now())
		end
	end)
	for i, id in who do
		if of and i % tonumber(of) ~= tonumber(part) - 1 then
			continue
		end
		local class = FB.CLASS_OF[id] or id
		for tier = (if FB.CLASS_OF[id] then 1 else 0), (if FB.CLASS_OF[id] then 3 else 0) do
			local me = stand("crystal_longsword", V(0, 3, 0), 2)
			you.Character = me
			h.casterModel = me
			me:SetAttribute("Class", class)
			me:SetAttribute("Reign", if FB.CLASS_OF[id] then id else nil)
			me:SetAttribute("UpForm", tier)
			FX.see(me)
			pulse(id .. "'s form comes, tier " .. tier, 2.2, function()
				RF.on({ fx = "reign", ev = "form", how = "go", player = 1, at = { 0, 3, 0 }, floor = 0, tier = tier, class = class, id2 = if FB.CLASS_OF[id] then id else nil, time = 20, burst = 0.8, radius = FB.REACH[tier] })
			end)
			local parts, lights = 0, 0
			for _, d in h.unwrap(me):GetDescendants() do
				local a = d.Parent
				while a and a.Name ~= "ReignFormLook" and a.Name ~= "FormLook" and a.Name ~= "FormHub" do
					a = a.Parent
				end
				if a and d:IsA("BasePart") then
					parts += 1
				elseif d:IsA("Light") and (a or d.Name == "FormEdgeLight") then
					lights += 1
				end
			end
			if TABLE then
				print(string.format("          %-9s tier %d: %d parts, %d lights", id, tier, parts, lights))
			end
			if parts > (if TIER == "low" then 20 else 50) or lights > (if TIER == "low" then 0 else 1) then
				table.insert(heavy, string.format("%s %d: %d parts, %d lights", id, tier, parts, lights))
			end
			local set = tier == (if FB.CLASS_OF[id] then 3 else 0) and FB.ULT[id]
			if set then
				for k = 2, #set do
					local b, after = set[k], set[k + 1]
					pulse(id .. "'s ultimate, " .. b[2], if after then after[1] - b[1] else 1.6, function()
						PF.on(FB.said(id, b, { 0, 3, 0 }))
					end)
				end
			end
			for _, set in { FB.RULE, FB.RULE2 } do
				if tier == 0 and set[id] then
					pulse(id .. "'s own rule, " .. set[id].what, 1, function()
						RF.on(FB.ruled(id, set[id], tier))
					end)
				end
			end
			pulse(id .. "'s last blow", 1.6, function()
				RF.on({ fx = "reign", ev = "form", how = "finish", player = 1, at = { 0, 3, 0 }, floor = 0, tier = tier, class = class, id2 = if FB.CLASS_OF[id] then id else nil, time = 0.45, left = 0.6, radius = 24 })
			end)
			me:SetAttribute("UpForm", nil)
			FX.see(me)
			h.advance(h.now() + 1)
			pulse(id .. "'s form wakes, tier " .. tier, 1.6, function()
				RF.on({ fx = "reign", ev = "form", how = "woke", player = 1, at = { 0, 3, 0 }, floor = 0, tier = tier, class = class, id2 = if FB.CLASS_OF[id] then id else nil })
			end)
			-- (and what they carry without it: client/CrownAura)
			if CA and tier >= 1 then
				me:SetAttribute("HunterLive", true)
				me:SetAttribute("FormTier", tier)
				me:SetAttribute("CrownTitle", "Monarch of the Checks")
				auraOf = me
				pulse(id .. "'s aura, tier " .. tier, 3.2, function() end)
				auraOf = nil
				local n = 0
				for _, d in h.unwrap(me):GetDescendants() do
					if d:IsA("BasePart") and d.Parent and d.Parent.Name == "CrownLook" then
						n += 1
					end
				end
				if n ~= 2 then
					table.insert(heavy, id .. " " .. tier .. ": an aura of " .. n .. " pieces that stay")
				end
			end
			h.reset()
		end
	end
	check(#heavy == 0, "what one body in its form carries", table.concat(heavy, ", "))
end)

section("weapons", function()
	local Weapons = require("./loader").require(h.shared.Hunter.Weapons)
	local WFX, SFX, EFX, PFX = h.optional("WeaponFx"), h.optional("SignatureFx"), h.optional("EnchantFx"), h.optional("PurposeFx")
	local Feel = require("./loader").require(h.shared.Hunter.WeaponFeel)
	PFX.use({ ComboStrings = require("./loader").require(h.shared.Hunter.ComboStrings), WeaponGrips = require("./loader").require(h.shared.Hunter.WeaponGrips), WeaponFeel = Feel })
	WFX.parent = h.wrap(stage())
	local had, n = {}, 0
	for _, w in Weapons.list do
		if had[w.family .. tostring(w.element)] or (of and n % tonumber(of) ~= tonumber(part) - 1) then
			n += 1
			continue
		end
		had[w.family .. tostring(w.element)] = true
		n += 1
		local me = stand(w.id, V(0, 3, 5), 5, true)
		pulse("a " .. w.family .. " in hand (" .. w.id .. ")", 0.4, function()
			WFX.equip(me)
			WFX.swing(me, { direction = V(0, 0, -1), target = V(0, 3, 0), power = 25, reach = 8 })
		end)
		pulse("a " .. w.family .. " hits (" .. w.id .. ")", 0.6, function()
			WFX.hit(V(0, 3, 0), WFX.elementOf(me), 3, { heavy = true })
		end)
		pulse("a " .. w.family .. "'s heavy (" .. w.id .. ")", 0.7, function()
			local sig = Feel.signatureOf(w.family, w.id)
			SFX.contact(me, { id = sig, step = 4, heavy = true, tag = "H", spot = V(0, 3, 0), at = V(0, 3, 0), dir = V(0, 0, -1) })
			local shot = SFX.shot(me, V(0, 4, 4), V(0, 3, -12), { heavy = true, element = w.element })
			-- (the blow itself is client/BlowFx's, in "blows")
			return shot or sig == "floorSlam" or sig == "groundStrike"
		end)
		h.reset() -- (everything standing goes with it)
		WFX.parent = h.wrap(stage())
	end
	local me = stand("plain_katana", V(0, 3, 5), 5)
	for fam in EFX.TOUCH do
		pulse("an enchant's touch, " .. fam, 0.5, function()
			me:SetAttribute("WeaponEnchantFamily", fam)
			me:SetAttribute("WeaponEnchantColor", C3(255, 170, 80))
			me:SetAttribute("WeaponEnchantPrime", 5)
			me:SetAttribute("WeaponElement", "fire")
			EFX.hit(me, V(0, 3, 0), V(0, 0, -1), 2)
		end)
	end
	for _, d in { { fx = "guarded", from = { 0, 3, 5 } }, { fx = "guardSmash", model = me }, { fx = "answers", what = "guard" }, { fx = "answers", what = "hard" }, { fx = "answers", what = "dodge" } } do
		pulse("a foe's answer, " .. d.fx, 0.6, function()
			d.at = { 0, 3, 0 }
			PFX.answer(d)
		end)
	end
	for id, move in require("./loader").require(h.shared.Hunter.ComboStrings).MOVES do
		pulse("a string's end, " .. id, 0.5, function()
			PFX.contact(me, { move = id, step = 1, spot = V(0, 3, 0), at = V(0, 3, 0), dir = V(0, 0, -1), k = 1 })
			PFX.hit(V(0, 3, 0), move, { dir = V(0, 0, -1), model = me, step = 1, last = true })
			PFX.shot(me, V(0, 4, 4), V(0, 3, -12), { string = id, element = "fire", arrow = id == "pierceShot" })
		end)
	end
end)

-- WHAT A GATE'S POWERS DO (client/PowerFx): each of them, as the server says it
section("powers", function()
	local Pow = h.optional("PowerFx")
	check(Pow ~= nil, "client/PowerFx loads", h.unloaded and h.unloaded.PowerFx)
	if not Pow then
		return
	end
	local ME, FOE = V(0, 3, 6), V(0, 3, -4)
	local across = { from = P(V(-7, 0.1, 4)), to = P(V(7, 0.1, -3)), left = 1 }
	local SAY: { [string]: any } = {
		take = { at = P(ME) }, shards = { at = P(ME) }, notyet = { at = P(ME) }, cut = { from = P(ME), to = P(V(0, 3, -12)) }, trail = across, ice = across,
		mirror = { at = P(V(-3, 3, 2)), look = P(V(0.4, 0, -1)), wait = 0.55 }, star = { fall = 0.42 }, mote = { fall = 0.7 },
	}
	for how in Pow.ON do
		for _, kind in if how == "take" then { "storm", "fire", "frost", "shade", "light", "stone", "deal" } else { "storm" } do
			local me = stand("plain_katana", ME, 2, true)
			h.casterModel, h.player = me, { UserId = 1, Character = me }
			local d: any = { fx = "power", how = how, player = 1, floor = 0, at = P(FOE), radius = 14, wait = 0.1, kind = kind }
			for k, v in SAY[how] or {} do
				d[k] = v
			end
			pulse("a power, " .. how .. (if how == "take" then " of " .. kind else ""), 1.4, function()
				Pow.play(d)
			end)
			h.reset()
		end
	end
	local me = stand("plain_katana", ME, 2, true)
	h.casterModel, h.player = me, { UserId = 1, Character = me }
	h.unwrap(me):SetAttribute("Pow_orbs", 5)
	table.insert(steppers, function()
		Pow.step(h.now() + 1)
	end)
	pulse("a power, orbs", 1.2, function() end)
	table.remove(steppers)
end)

section("gates", function()
	local G = h.optional("GateVfx")
	table.insert(steppers, function()
		G.stepAll(DT)
	end)
	local looks = {}
	for hint in G.HINTS do
		table.insert(looks, hint)
	end
	table.sort(looks)
	for i, hint in { "", "red", table.unpack(looks) } do
		local g
		pulse("a Gate" .. (if hint ~= "" then ", " .. hint else ""), 0.8, function()
			g = G.new(h.wrap(stage()), roblox.CFrame.new(0, 8, -20), 6, { red = hint == "red", rank = 3 + i % 4, quality = if TIER == "low" then "lite" else "full", look = if i > 2 then { hint = hint, swirl = C3(140, 220, 160), glow = C3(140, 220, 160), rim = C3(230, 255, 230) } else nil })
			g:open(0.3)
			g:surge(2)
		end)
		pulse("a Gate shuts", 0.4, function()
			g:close(0.3)
			G.flash(h.wrap(stage()), V(0, 8, -20), C3(120, 200, 255), 8, 0.3)
		end)
		pcall(function()
			g:destroy()
		end)
	end
end)

section("scenes", function()
	local St = h.optional("StageFx").new(h.wrap(stage()), { lite = TIER == "low" })
	local c = C3(255, 150, 80)
	pulse("a scene's flash", 0.5, function()
		St:flash(at, c, 6, 0.3)
		St:flash(at, c, 2, 0.3)
	end)
	pulse("a scene's ring", 0.6, function()
		St:ring(V(0, 0.2, 0), c, 8, 0.5)
	end)
	pulse("a scene's blow", 0.8, function()
		St:blow(at, V(0, 0, 5), c, V(0, 0, -1), 6)
	end)
	pulse("a scene's landing", 0.9, function()
		St:arrive(V(0, 0, 5), c)
		St:dust(V(0, 0, 5), 1)
		St:sparks(at, c, 12, 20, 0.4)
		St:charge(at, c, 0.5)
	end)
	pulse("a scene's cut", 0.5, function()
		St:slash(roblox.CFrame.new(at), c, 8, 0.3)
	end)
	pulse("a scene's shatter", 0.8, function()
		St:shatter(stand("plain_katana", V(0, 3, -6)), c)
	end)
end)

-- A PICTURE THAT DOESN'T COME, one after another (client/FxShipped.refused), and our own pictures asked for
-- and not made (no memory for them, or still on their way): the same blows and moves draw as much
-- light as ever, and nothing asks for the one that is gone
section("refused", function()
	h.casterModel = stand()
	local seen: { [string]: number } = {}
	local was = h.onEmit
	-- (who put a picture on something while it is gone: said with the failure)
	local gone, asks = nil :: string?, {}
	local set = h.onSet
	h.onSet = function(real: any, key: string)
		if key == "Texture" and gone and real.Texture == gone then
			local path = {}
			for level = 3, 16 do
				local src, line, name = debug.info(level, "sln")
				if src and string.find(src, "src/client", 1, true) then
					table.insert(path, string.match(src, "([%w_]+)%.luau") .. "." .. tostring(name) .. ":" .. line)
				end
			end
			asks[table.concat(path, " < ", 1, math.min(#path, 4))] = true
		end
		return set and set(real, key)
	end
	local function look()
		for _, d in h.workspace:GetDescendants() do
			if d.ClassName == "Beam" and d.Texture ~= "" and d.Enabled then
				seen[d.Texture] = (seen[d.Texture] or 0) + 1
			end
		end
	end
	h.onEmit = function(pe, n)
		seen[pe.Texture] = (seen[pe.Texture] or 0) + 1
		return was(pe, n)
	end
	local list = {}
	for _, id in { "fireball", "ice_spikes", "wind_slash" } do
		if A.byId and A.byId[id] then
			table.insert(list, A.byId[id])
		end
	end
	for _, ab in A.list do
		if #list >= 8 then
			break
		elseif not ab.play and ab.shape and ab.slot ~= "T" and #ab.id % 3 == 0 then
			table.insert(list, ab)
		end
	end
	local function round(what: string): number
		table.clear(seen)
		local before = drawn()
		for _, ab in list do
			local d = {
				fx = "ability", ability = ab.id, element = ab.element, kind = ab.kind, shape = ab.shape, tier = ab.tier, slot = ab.slot, casterClass = if ab.class == "any" then "fighter" else ab.class,
				player = 1, rank = 4, at = P(at), dir = { 0, 0, -1 }, floor = 0, radius = ab.radius, range = ab.range, duration = math.min(ab.duration or 1, 1), to = P(to), targets = { P(to) }, healed = { P(at) }, cast = 0.3, grade = 0,
			}
			pcall(h.SkillFx.play, d)
			for _ = 1, 9 do
				run(0.1, what)
				look()
			end
			h.reset()
			h.casterModel = stand()
		end
		return drawn() - before
	end
	local whole = round("every picture there")
	local poor, still = {}, {}
	for name, address in Shipped.TEX do
		Shipped.refused({ [address] = true })
		gone = address
		table.clear(asks)
		local n = round("without the picture " .. name)
		gone = nil
		if n < whole * 0.7 then
			poor[name] = n .. " of " .. whole
		end
		if Shipped.shown(address) == address or seen[address] then
			still[name] = tostring(seen[address] or "no other for it") .. (if next(asks) then ", asked by " .. next(asks) else "")
		end
	end
	local all = {}
	for _, address in Shipped.TEX do
		all[address] = true
	end
	Shipped.refused(all)
	check(Shipped.shown(Shipped.TEX.glow) == Shipped.TEX.glow, "when none seem to come, it is the asking that failed: nothing changes")
	Shipped.refused({})
	check(next(poor) == nil, "a picture that doesn't come: another is drawn in its place", say(poor))
	check(next(still) == nil, "and the one that is gone is never asked for in a fight", say(still))
	Sprites.ours = true
	local n = round("our own pictures, none of them made")
	Sprites.ours = false
	check(n >= whole * 0.7, "our own pictures asked for and not made: Roblox's are drawn", n .. " of " .. whole)
	h.onEmit, h.onSet = was, set
end)

-- WHAT HAPPENS TO THE CITY AND THE FOREST: the Old Crowns' siege (client/CrownFront), the red Gate's trees
-- and tracks (client/RedForestView)
section("world", function()
	local CF_, RV = h.optional("CrownFront"), h.optional("RedForestView")
	check(CF_ ~= nil and RV ~= nil, "client/CrownFront and client/RedForestView load", h.unloaded and (h.unloaded.CrownFront or h.unloaded.RedForestView))
	local root = h.wrap(stage())
	local quiet = function() end
	if CF_ then
		for _, key in { "tide", "stone", "thorn", "echo" } do
			for _, shape in { "circle", "line", "ring" } do
				pulse("a Crown's blow, " .. key .. " " .. shape, 0.7, function()
					CF_.on(nil, root, quiet, quiet, quiet, { key = key, impact = { at = { 0, 0, 0 }, shape = shape, dir = { 0, 0, -1 }, length = 40, radius = 16, inner = if shape == "ring" then 8 else nil } })
				end)
			end
		end
		pulse("a Crown rings", 0.6, function()
			CF_.on(nil, root, quiet, quiet, quiet, { key = "tide", star = V(0, 4, 0), impact = { at = { 0, 0, 0 } } })
		end)
		pulse("a tower falls", 1.6, function()
			CF_.on(nil, root, quiet, quiet, quiet, { key = "stone", fall = { 0, 0, -20 }, size = { 18, 60, 18 } })
		end)
	end
	if RV then
		for _, cue in { "open", "tree", "land", "steps" } do
			pulse("the red forest, " .. cue, 1, function()
				RV.cue({ cue = cue, at = { 0, 7, 0 }, dir = { 0, 0, -1 } }, quiet)
				return cue ~= "steps" -- (tracks lie where a ray finds snow: there are no rays here)
			end)
		end
	end
end)

-- THE FILMED FIGHTS (client/UI/FightCine: a card's fight, a boss's entrance, its fall) and the 3D stage's own
-- effects (client/UI/Fx3D): the pieces they are put together from, each on its own
-- THE MEASURE (client/MeasureLook): its rulers, its numbers, its brass, every mark of the Weigher's and what
-- he does on the line down his room
section("measure", function()
	local ML = h.optional("MeasureLook")
	if not ML then
		return
	end
	table.insert(steppers, function()
		ML.step(DT)
	end)
	local model = h.wrap(roblox.Instance.new("Model"))
	h.unwrap(model):SetAttribute("ABody", true)
	model.Name = "measure_weigher"
	local root = h.wrap(roblox.Instance.new("Part"))
	root.Name, root.Size, root.CFrame, root.Anchored = "HumanoidRootPart", V(8, 16, 6), roblox.CFrame.new(0, 8, 0), true
	root.Parent = model
	model.PrimaryPart = root
	model.Parent = h.wrap(stage())
	for k, v in { WeigherAt = V(0, 0, 0), WeigherFace = V(0, 0, 1), WeigherReach = 50, Tilt = 0 } do
		model:SetAttribute(k, v)
	end
	pulse("the line down his room", 0.6, function()
		ML.open(model)
	end)
	for i, side in { "L", "R" } do
		pulse("his pans, " .. side, 1.6, function()
			model:SetAttribute("Tilt", if side == "L" then -1 else 1)
			model:SetAttribute("WeigherSide", side)
			model:SetAttribute("WeigherOff", 80)
			model:SetAttribute("WeigherDoes", "strike")
			model:SetAttribute("WeigherFor", 1.5)
			model:SetAttribute("WeigherN", i)
			ML.mark({ shape = "line", at = { 20 * (i * 2 - 3), 0, -40 }, dir = { 0, 0, 1 }, length = 80, width = 36, time = 1.2, own = "weigher" })
		end)
	end
	for n, does in { "weights", "tare", "rule", "short", "cast", "sweep", "pan", "level", "count" } do
		pulse("the Weigher: " .. does, 1.8, function()
			model:SetAttribute("Tilt", 0)
			model:SetAttribute("WeigherDoes", does)
			model:SetAttribute("WeigherFor", 1.1)
			model:SetAttribute("WeigherN", n + 10)
			if does == "count" then
				model:SetAttribute("WeigherCount", 3)
			end
			for _, d in { { shape = "circle", radius = 9 }, { shape = "ring", radius = 30, inner = 18 }, { shape = "line", length = 40, width = 12, dir = { 1, 0, 0 } }, { shape = "cone", radius = 26, angle = 66, dir = { 0, 0, 1 } } } do
				d.at, d.time, d.own, d.motion = { 6, 0, 6 }, 1.1, "weigher", "slam"
				ML.mark(d)
			end
		end)
	end
	pulse("his pans off, and the count", 1.8, function()
		model:SetAttribute("PansOff", true)
		model:SetAttribute("WeigherCount", 1)
	end)
	pulse("a ruler, and what stands on it", 1.4, function()
		ML.ruler(V(-20, 0.3, 0), V(20, 0.3, 0), { life = 1.2, every = 5 })
		ML.round(V(0, 0.3, 0), 12, { life = 1.2 })
		ML.number(V(0, 3, 0), "12", { life = 1 })
	end)
	pulse("brass: a weight and a pan", 1, function()
		local w, p = ML.weight(3), ML.pan(5)
		w.put(roblox.CFrame.new(0, 3, 0), 0)
		p.put(V(8, 3, 0), V(8, 20, 0), 0)
	end)
	h.reset()
end)

-- ACT 3 OF THE MEASURE (client/KingsLook, client/KingScenes): the Plumb Line's marks, its rope and its pins, the
-- four Monarchs' blows, and the piece of a crown
section("kings", function()
	local ML = h.optional("MeasureLook")
	local L = ML and ML.kings
	check(L ~= nil, "client/KingsLook hangs in client/MeasureLook")
	if not L then
		return
	end
	table.insert(steppers, function()
		ML.step(DT)
	end)
	local function body(name: string): any
		local model = h.wrap(roblox.Instance.new("Model"))
		h.unwrap(model):SetAttribute("ABody", true)
		model.Name = name
		local root = h.wrap(roblox.Instance.new("Part"))
		root.Name, root.Size, root.CFrame, root.Anchored = "HumanoidRootPart", V(8, 16, 6), roblox.CFrame.new(0, 8, 0), true
		root.Parent = model
		model.PrimaryPart = root
		model.Parent = h.wrap(stage())
		return model
	end
	local model = body("measure_plumb")
	pulse("the line it hangs on", 0.6, function()
		L.open(model)
	end)
	for n, does in { "drop", "stuck", "cut", "lanes", "bobs", "needle", "pin", "swing", "snapped" } do
		pulse("the Plumb Line: " .. does, 1.8, function()
			model:SetAttribute("PlumbDoes", does)
			model:SetAttribute("PlumbFor", 1.1)
			model:SetAttribute("PlumbTo", V(6, 0, 6))
			model:SetAttribute("PlumbCut", 4)
			model:SetAttribute("PlumbPins", if does == "pin" then V(10, 0, 4) else nil)
			model:SetAttribute("PlumbN", n)
			for _, d in { { shape = "circle", radius = 9 }, { shape = "ring", radius = 30, inner = 18 }, { shape = "line", length = 60, width = 5, dir = { 1, 0, 0 } }, { shape = "cone", radius = 26, angle = 66, dir = { 0, 0, 1 } } } do
				d.at, d.time, d.own, d.motion = { 6, 0, 6 }, 1.1, "plumb", "slam"
				ML.mark(d)
			end
		end)
	end
	for _, king in { "corrow", "isaura", "marrowen", "saverne" } do
		for _, big in { false, true } do
			pulse("its blow, " .. king .. (if big then ", the great one" else ""), 1.6, function()
				ML.mark({ shape = "circle", radius = 12, at = { 0, 0, 0 }, time = 1, own = "king_" .. king, motion = "slam" })
				L.blow({ king = king, shape = "circle", at = { 0, 0, 0 }, dir = { 0, 0, 1 }, radius = 12, big = big })
			end)
		end
	end
	for _, king in { "corrow", "isaura", "marrowen", "saverne" } do
		for _, how in { "come", "mark", "blow", "go" } do
			pulse("called, " .. king .. ": " .. how, 1.6, function()
				L.call({ how = how, king = king, at = { 0, 0, 0 }, dir = { 0, 0, 1 }, radius = if how == "mark" or how == "blow" then 26 else 7, time = 1.4 })
			end)
		end
	end
	local KS = h.optional("KingScenes")
	check(KS ~= nil and KS.shard ~= nil, "client/KingScenes loads", h.unloaded and h.unloaded["KingScenes"])
	if KS then
		pulse("the piece of a crown", 0.8, function()
			KS.shard(h.wrap(stage()), 2, KS.COLOR.isaura).put(roblox.CFrame.new(0, 4, 0), 0)
		end)
	end
	h.reset()
end)

section("films", function()
	local FC = h.optional("UI/FightCine")
	check(FC ~= nil and FC.Fx ~= nil, "client/UI/FightCine loads", h.unloaded and h.unloaded["UI/FightCine"])
	if not FC then
		return
	end
	local anims: { any } = {}
	local film: any = { folder = h.wrap(stage()), t = 0 }
	function film:anim(parts: any, dur: number, fn: any)
		table.insert(anims, { parts = parts, t = 0, dur = dur, fn = fn })
		fn(0, 0)
	end
	table.insert(steppers, function()
		for i = #anims, 1, -1 do
			local a = anims[i]
			a.t += DT
			local ok, err = pcall(a.fn, math.min(1, a.t / a.dur), DT)
			if not ok then
				table.insert(errors, "a film's frame: " .. tostring(err))
			end
			if a.t >= a.dur then
				table.remove(anims, i)
				for _, p in a.parts do
					p:Destroy()
				end
			end
		end
	end)
	local X, c, CFr = FC.Fx, C3(120, 190, 255), roblox.CFrame
	local who = { model = h.wrap(stand("plain_katana", V(0, 3, 0))) }
	for name, f in {
		ring = function() X.ring(film, V(0, 0.1, 0), c, 2, 12, 0.6) end,
		shock = function() X.shock(film, V(0, 3, 0), c, 1, 4, 0.4) end,
		slash = function() X.slash(film, CFr.lookAt(V(0, 3, 0), V(0, 3, 8)), c, 3, 140, 0.4) end,
		streaks = function() X.streaks(film, V(0, 3, 0), c, 14, 2.2, 0.55, true) end,
		debris = function() X.debris(film, V(0, 0, 0), C3(110, 104, 100), 8, 6) end,
		dust = function() X.dust(film, V(0, 0, 0), 8, 2) end,
		motes = function() X.motes(film, V(0, 1, 0), c, 18, 2.4, 6, 1.2) end,
		pillar = function() X.pillar(film, V(0, 0, 0), c, 30, 7, 1.4) end,
		flare = function() X.flare(film, V(0, 3, 0), c, 3, 14, 0.4) end,
		gather = function() X.gather(film, function() return V(0, 4, 0) end, c, 0.6) end,
		ghost = function() X.ghost(film, who, c, 0.4) end,
		bolt = function() X.bolt(film, V(0, 14, 0), V(0, 1, 0), c, 0.3) end,
		shot = function() X.shot(film, V(0, 4, 5), V(0, 3, -7), c, 0.3, 0.5, function() end) end,
		crystals = function() X.crystals(film, V(0, 1, 0), c, 8, 1.2) end,
	} do
		local before = drawn()
		pulse("a film's " .. name, 1.3, function()
			f()
			return name ~= "flare" -- (that is a lamp, and nothing else)
		end)
		if drawn() - before < 1 and not table.find({ "shock", "debris", "flare", "ghost", "crystals" }, name) then
			dark["film " .. name] = tostring(drawn() - before)
		end
	end
	check(next(dark) == nil, "every effect of a film draws light", say(dark))
	local F3 = h.optional("UI/Fx3D")
	if F3 then
		local w = { folder = film.folder, focus = function() end, shake = function() end, punch = function() end, impactFrame = function() end, tint = function() end }
		for name, f in {
			impact = function() F3.impact(w, V(0, 3, 0), { color = c, heavy = true, crit = true }) end,
			slash = function() F3.slash(w, V(-3, 3, 0), V(3, 4, 0), { color = c }) end,
			lightning = function() F3.lightning(w, V(0, 14, 0), V(0, 1, 0), c) end,
			heal = function() F3.heal(w, V(0, 3, 0), {}) end,
			guard = function() F3.guard(w, V(0, 3, 0), c) end,
			phase = function() F3.phase(w, V(0, 3, 0), c, {}) end,
			ko = function() F3.ko(w, V(0, 3, 0), c) end,
			victory = function() F3.victory(w, V(0, 3, 0), c) end,
			aura = function() F3.aura(w, c) end,
		} do
			pulse("the 3D stage's " .. name, 1, f)
		end
		for _, id in { "burn", "freeze", "poison", "bleed", "charge", "stun", "shield" } do
			pulse("the 3D stage's status, " .. id, 0.8, function()
				F3.status(w, V(0, 3, 0), id, { floor = 0 })
			end)
		end
	end
end)

for _, s in sections do
	if not only or only[s[1]] then
		h.reset()
		local t = os.clock()
		s[2]()
		table.clear(steppers)
		if TABLE then
			print(string.format("        %s: %.0f s", s[1], os.clock() - t))
		end
	end
end

-- 3. what a player would call a block
local rows, bad, secs = census.rows(), 0, 0
local lines = {}
for _, r in rows do
	bad += 1
	secs += r.seconds
	table.insert(lines, string.format("%-6s %-60s %-10s %-9s %-13s %-12s %-16s x%-3d %5.2f s  %s", r.kind, r.who, string.sub(r.name, 1, 10), r.shape, r.material, r.color, r.size, r.n, r.seconds, table.concat(r.at, ", ", 1, math.min(#r.at, 3)) .. (if #r.at > 3 then " +" .. #r.at - 3 else "")))
end
if TABLE then
	for _, l in lines do
		print(l)
	end
end
if process.env.CENSUS_OUT then
	fs.writeFile(process.env.CENSUS_OUT, require("@lune/serde").encode("json", rows))
end
check(#errors == 0, "nothing fails", #errors .. ": " .. tostring(errors[1]) .. " / " .. tostring(errors[2]) .. " / " .. tostring(errors[3]))
local blank = {}
for name in pulses do
	if not census.seen[name] and not string.find(name, "shuts") and not string.find(name, "put down") then
		blank[name] = "nothing"
	end
end
if TABLE then
	for name in blank do
		print("nothing  " .. name)
	end
end
check(next(blank) == nil, "whatever is played shows something", say(blank))
local wide = {}
for _, r in rows do
	if r.kind == "wide" then
		table.insert(wide, r.name .. " " .. r.size .. " " .. r.material .. " (" .. tostring(r.at[1]) .. ")")
	end
end
check(#wide == 0, "no wide flat or see-through box in anything that plays", #wide .. ": " .. table.concat(wide, "; ", 1, math.min(8, #wide)))
check(bad == 0, "nothing a player sees is a block, a lit shape or a bare sheet", bad .. " kinds, " .. string.format("%.1f", secs) .. " s in all: " .. table.concat(lines, "\n        ", 1, math.min(#lines, 6)))
check(next(over) == nil, "the caps hold", say(over))
print(failed == 0 and "\nplain effects (" .. TIER .. "): all good" or ("\nplain effects (" .. TIER .. "): " .. failed .. " failed"))
process.exit(if failed == 0 then 0 else 1)
