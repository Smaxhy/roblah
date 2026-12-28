--[[
	WHO STARS IN THE SCENE of the Monarch Invasion (client/Invasion/Duel; server/HunterLive/Invasion/Scene):
	  - it is that Hunter as they are: their hair and face, what they wear, the weapon in their hand, piece for
	    piece, whether this screen has their body or builds it from what the server said
	  - with every weapon that comes out of the Gates (Hunter/WeaponsGate) and every Monarch's (Regalia)
	  - they leave the game in the middle of it: the scene goes on to its end, gives the camera back, and
	    leaves nobody standing
	  - nobody to star in it: the Monarch alone
		lune run tests/invasion_star_check
	Exit code 1 on any failure. (That it is whoever did the most in the first form: tests/invasion_check.)
]]
local process = require("@lune/process")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local roblox = require("@lune/roblox") :: any
local Stage = require("./stage_env")
local V, CF = roblox.Vector3.new, roblox.CFrame
local tape = serde.decode("json", fs.readFile("tests/invasion_tape.json"))
local failures = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and detail ~= nil then ": " .. tostring(detail) else ""))
	failures += if ok then 0 else 1
end
local env = Stage.new({ device = "pc", loud = true })
local shift = 0
pcall(roblox.implementMethod, "Workspace", "GetServerTimeNow", function()
	return env.now + shift
end)
env.load("UI", "Theme").apply({ style = "hunter" })
local world = roblox.Instance.new("Folder")
world.Name = "HunterLive"
world.Parent = env.workspace
local at = V(tape.at[1], tape.at[2], tape.at[3])
local ground = roblox.Instance.new("Part")
ground.Name, ground.Anchored, ground.Size, ground.CFrame = "Ground", true, V(900, 1, 900), CF.new(at.X, tape.floor - 0.5, at.Z)
ground.Parent = world
local Actors, Cine, Invasion = env.load("Actors"), env.load("Cinematics"), env.load("Invasion")
local Loader = require("./loader")
local One, Looks, Arms = env.hunter("OneLook"), env.hunter("Looks"), env.hunter("WeaponsGate")
local Regalia = Loader.require(env.shared.Hunter.Invasion.Regalia)
local screen = roblox.Instance.new("ScreenGui")
screen.Name = "Main"
screen.Parent = env.playerGui
local fxRoot = roblox.Instance.new("Folder")
fxRoot.Name = "Fx"
fxRoot.Parent = env.workspace
pcall(function()
	env.load("CombatFx").setup({ root = fxRoot })
end)
pcall(Cine.configure, { root = fxRoot, sound = function() end, cast = function()
	return nil
end, walking = function()
	return true
end })
-- you, a little way off
local me = Actors.person(world, { name = "Tester", preset = "commander", weapon = { base = "moonlit_katana", stars = 4 }, rank = 3, class = "fighter" })
me:place(CF.lookAt(V(at.X + 40, tape.floor, at.Z), V(at.X, tape.floor, at.Z)))
local you = env.services.Players.LocalPlayer
you.Character = me.model
-- and the one who did the most: somebody else
local other: any = { UserId = 77, Name = "Hana", DisplayName = "Hana" }
local here = true
env.services.Players.GetPlayers = function()
	return if here then { you, other } else { you }
end
-- what somebody has on, as the server says it (PW.figureOf: Hunter/OneLook)
local function figure(base: string, class: string): (any, any)
	local look = Looks.forPerson("hana" .. base, nil, { class = class, rank = 4 })
	local worn = One.opts({ r6 = look, rank = 4, class = class, gear = { weapon = base .. "*3" }, worn = {} })
	if type(worn.weapon) ~= "table" then
		worn.weapon = { base = base, stars = 3 }
	end
	worn.accessories = { "halo", "acc_x_tin_bird" }
	return look, worn
end
local function body(look: any, worn: any): any
	local o = table.clone(worn)
	o.look, o.name = look, "Hana"
	local a = Actors.person(world, o)
	a.model.Name = "Hana"
	a:place(CF.lookAt(V(at.X - 60, tape.floor, at.Z + 8), V(at.X, tape.floor, at.Z)))
	return a
end
-- what a body is made of: names and how many of each
local function made(model: any): { [string]: number }
	local out = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Name ~= "Shade" then
			out[d.Name] = (out[d.Name] or 0) + 1
		end
	end
	return out
end
local function missing(a: any, b: any): string?
	local list = {}
	for k, n in a do
		if (b[k] or 0) < n then
			table.insert(list, string.format("%s %d of %d", k, b[k] or 0, n))
		end
	end
	table.sort(list)
	return if #list > 0 then table.concat(list, ", ", 1, math.min(6, #list)) else nil
end
local function weaponParts(t: any): number
	local n = 0
	for k, c in t do
		n += if string.sub(k, 1, 6) == "Weapon" then c else 0
	end
	return n
end
local scene: any = nil
local function back(v: any): any
	if type(v) == "table" then
		local c = {}
		for k, x in v do
			c[tonumber(k) or k] = back(x)
		end
		return c
	end
	return v
end
local states: any = {}
for _, r in tape.said do
	local m = r.d.monarch
	if m and m.scene then
		scene = back(m.scene)
	end
	if m and m.state then
		states[m.state.name] = back(m.state)
	end
end
-- (a part of the tape's own, as if it began now)
local function state(name: string, long: number): any
	local d = table.clone(states[name])
	d.ends, d.body = env.now + shift + long, nil
	return { state = d }
end
local function say(m: any)
	Invasion.on(screen, fxRoot, function()
		return { ok = true }
	end, function() end, function() end, m)
end
local function begin(lead: any): any
	shift = 1000 - env.now
	local s = table.clone(scene)
	s.startsAt, s.lead, s.body = 1001.4, lead, nil
	say(state("scene", 11.6))
	say({ scene = s })
	return Invasion.part("Duel")
end
local function run(seconds: number, each: ((number) -> ())?)
	local from = env.now
	while env.now - from < seconds do
		env.step(1 / 20)
		if each then
			each(env.now - from)
		end
	end
end
local function on(): boolean
	return Cine.active() ~= nil and Cine.active() ~= false
end
local function faults(from: number): string?
	local list = {}
	for i = from, #env.warnings do
		table.insert(list, env.warnings[i])
	end
	return list[1] or env.errors[1]
end
local function people(): number
	local n = 0
	for _, d in env.workspace:GetDescendants() do
		if d:IsA("Model") and (d.Name == "Double" or d.Name == "Hana") then
			n += 1
		end
	end
	return n
end

for _, how in { "with their body here", "from what the server said" } do
	print("1. the star, " .. how)
	local near = how == "with their body here"
	local look, worn = figure("wardrobe_shears", "assassin")
	local real = body(look, worn)
	local want = made(real.model)
	other.Character = if near then real.model else nil
	if not near then
		real.model:Destroy()
	end
	here = true
	local w0 = #env.warnings + 1
	local cam0 = env.camera.CFrame
	local it = begin({ uid = 77, name = "Hana", class = "assassin", rank = 4, look = look, worn = worn })
	local L = it.cast and it.cast.L
	check(L ~= nil, "they are in it")
	if L then
		local got = made(L.model)
		check(missing(want, got) == nil, "piece for piece: face, hair, clothes, what they wear, the weapon", missing(want, got))
		check(weaponParts(got) >= 4 and weaponParts(got) >= weaponParts(want), "the shears are in their hands: " .. weaponParts(got) .. " parts", weaponParts(want))
	end
	local running, left, alone = 0, false, 0
	run(14, function(t)
		running += if on() then 1 / 20 else 0
		if t > 5 and not left then
			-- (they close the game: the body goes, and the player with it)
			left, here = true, false
			other.Character = nil
			if near then
				real.model:Destroy()
			end
		end
		if left and on() and L and L.model.Parent and L.root.Parent then
			alone += 1 / 20
		end
	end)
	check(running > 9 and running < 12.6, string.format("they leave after five seconds, and it plays to its end: %.1f s", running))
	check(alone > 4, string.format("they are still in it when they are gone: %.1f s more", alone))
	check(faults(w0) == nil, "and nothing breaks", faults(w0))
	say(state("stage2", 290))
	run(2)
	check(not on() and people() == 0, "after it the scene is over and nobody of it is left", people())
	check((env.camera.CFrame.Position - cam0.Position).Magnitude < 400 and tostring(env.camera.CameraType) ~= "Enum.CameraType.Scriptable", "the camera is yours again", env.camera.CameraType)
	Invasion.clear()
	run(1)
end

print("2. with any weapon")
do
	local bad, n = {}, 0
	local list: { { string } } = {}
	for _, w in Arms.LIST do
		table.insert(list, { w.id, env.hunter("Weapons").byId[w.id].class })
	end
	for _, w in Regalia.WEAPONS do
		table.insert(list, { w.id, env.hunter("Weapons").byId[w.id].class })
	end
	for i, w in list do
		local look, worn = figure(w[1], w[2])
		local near = i % 2 == 0
		local real = body(look, worn)
		local want = made(real.model)
		here, other.Character = true, if near then real.model else nil
		local it = begin({ uid = 77, name = "Hana", class = w[2], rank = 4, look = look, worn = worn })
		local got = it.cast and it.cast.L and made(it.cast.L.model) or {}
		n += 1
		if weaponParts(got) < math.max(2, weaponParts(want)) or missing(want, got) then
			table.insert(bad, string.format("%s: %d of %d, %s", w[1], weaponParts(got), weaponParts(want), tostring(missing(want, got))))
		end
		real.model:Destroy()
		Invasion.clear()
	end
	check(#bad == 0, n .. " weapons out of the Gates and from the Monarchs, each in the star's hand", table.concat(bad, "; ", 1, math.min(4, #bad)))
end

print("3. nobody to star in it")
do
	here, other.Character = false, nil
	local w0 = #env.warnings + 1
	local it = begin(nil)
	check(it.cast ~= nil and it.cast.M ~= nil and it.cast.L == nil, "the Monarch alone")
	local running = 0
	run(14, function()
		running += if on() then 1 / 20 else 0
	end)
	check(running > 4.5 and faults(w0) == nil, string.format("and it plays: %.1f s", running), faults(w0))
	Invasion.clear()
	run(1)
	check(not on() and people() == 0, "to a clean end")
end

print(if failures == 0 then "\ninvasion_star_check: all passed" else "\ninvasion_star_check: " .. failures .. " failed")
process.exit(if failures == 0 then 0 else 1)
