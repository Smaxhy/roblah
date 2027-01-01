--[[
	THE FILMS UNDER THE WORLD ON ONE PLAYER'S SCREEN (client/Beneath film, client/Cinematics.film, client/Films.play): that they
	are seen whole, whatever the computer, and that nothing lies over them. The film itself is a stand-in of the same length
	(how the real ones look: tests/films_check, tools/films); what the server does about it: tests/beneath_frame_check.
	  1. seen before, and a computer that needs forty seconds to build it: all of it, from its start to its end
	  2. ten pictures a second: as long as it is on a fast one. Three a second: whole as well
	  3. something else is on as it comes: that is ended, the film is not left out
	  4. the game's screens are away while it plays, one that comes up meanwhile too, and back after it
	  5. after it the Hunter stands where it left them, and the camera goes from its last look to their own
	  6. Enter and SKIP end it, a blow doesn't; on Short only its end
	  7. one that never gets built: the server hears it, and the screen isn't black
	Run: lune run tests/beneath_film_check
]]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Stage = require("./stage_env")
local I, V, CF, Enum = roblox.Instance, roblox.Vector3.new, Stage.CF, roblox.Enum
local bad = 0
local function check(ok: any, what: string, got: any?)
	print(string.format("  %s %s%s", if ok then "ok   " else "FAIL ", what, if got ~= nil then "  [" .. tostring(got) .. "]" else ""))
	if not ok then
		bad += 1
	end
end

local env = Stage.new({ device = "laptop", loud = false })
for _, signal in { env.RunService.Heartbeat, env.RunService.RenderStepped } do
	function signal.Wait()
		env.task.wait() -- (the stand-in's own doesn't wait)
	end
end
env.load("UI", "Theme").apply({ style = "hunter" })
local player, cam = env.services.Players.LocalPlayer, env.camera
local Actors, Cine, Films, Beneath = env.load("Actors"), env.load("Cinematics"), env.load("Films"), env.load("Beneath")
local Kit = env.load("Films", "Kit")
local me = Actors.person(env.workspace, { name = "Tester", preset = "commander", weapon = { base = "moonlit_katana" }, rank = 6, class = "assassin" })
local hum = me.model:FindFirstChildOfClass("Humanoid") or I.new("Humanoid")
hum.Parent = me.model
hum.MaxHealth, hum.Health = 100, 100
player.Character = me.model
me:place(CF.new(0, 3, 92))
env.settle({ me })

-- the stand-in: its stage needs `builds` seconds, and it writes down which seconds of it were shown
local builds, seen, began = 1, nil :: any, 0
local LONG = 47 -- (and from the third on a shorter one: it is stepped through picture by picture)
Kit.new = function()
	local k: any = { built = false }
	function k.build()
		local till = env.now + builds
		while env.now < till and not k.stop do
			env.task.wait(0.2)
		end
		k.built = not k.stop
		return k.built
	end
	function k.take() end
	function k.flush() end
	function k.destroy()
		k.dead = true
	end
	return k
end
Films.tier = "low"
local END = { cam = CF.new(3, 4, 14), fov = 52 }
for name, mod in { system = "System", systemend = "SystemEnd" } do
	env.load("Films", mod).new = function()
		return { length = if name == "system" then LONG else 13.6, beats = {}, END = if name == "system" then END else nil, at = function(t: number)
			if not seen then
				seen, began = { from = t, shown = 0 }, env.now
			end
			seen.to, seen.shown, seen.secs = t, seen.shown + 1, env.now - began
		end }
	end
end

local mode, hud = "full", true
Cine.configure({
	root = env.workspace, clock = function()
		return env.now
	end, walking = function()
		return true
	end, where = function()
		return "dungeon"
	end, settings = function()
		return { cutscenes = mode }
	end, hud = function()
		hud = false
		return function()
			hud = true
		end
	end, controls = function() end,
})
-- (the place, the fight and its panel have tests of their own)
for _, name in { "Place", "Gravity", "Anim", "FightFx", "GateScene", "Panel" } do
	local p = Beneath.part(name)
	if p then
		p.start, p.on = nil, nil
	end
end
local told: { any } = {}
Beneath.start({ call = function(name: string, x: any)
	if name == "hwBeneath" then
		table.insert(told, { n = x.n, begun = x.begun, at = env.now })
	end
end })
local function count(begun: boolean): number
	local c = 0
	for _, x in told do
		c += if (x.begun == true) == begun then 1 else 0
	end
	return c
end
local function screen(name: string): any
	local g = I.new("ScreenGui")
	g.Name, g.Enabled = name, true
	g.Parent = env.playerGui
	return g
end
local serial = 0
-- sends the film as the server does and goes on till the server has heard that it is over. each: every picture
local function play(o: any): boolean
	seen, told = nil, {}
	serial += 1
	local d = { cue = "film", name = o.name or "system", n = serial, long = LONG, most = o.most or 72, again = LONG - 6, from = o.from, stand = o.stand }
	Beneath.on(d)
	local t0, fps = env.now, o.fps or 7
	while env.now - t0 < (o.limit or 200) do
		if process.env.SLOW and math.floor(env.now) ~= math.floor(env.now - 0.25) then
			print(string.format("    %.1f: real %.1f, black %.2f, %s", env.now - t0, os.clock(), Beneath.dark(), seen and tostring(seen.to) or "-"))
		end
		env.step(if seen then 1 / fps else 0.25)
		if o.each then
			o.each(env.now - t0)
		end
		if count(false) > 0 then
			return true
		end
	end
	return false
end
local function whole(what: string, secs: number?, near: number?)
	check(seen and seen.from <= 0.01 and seen.to > LONG - 1, what, if seen then string.format("%.1f to %.1f, in %.1f s", seen.from, seen.to, seen.secs) else "not shown")
	if secs and seen then
		check(math.abs(seen.secs - secs) < (near or 1), string.format("  and as long as it is: %d seconds", secs), string.format("%.1f", seen.secs))
	end
end

print("== 1. seen before, and slow to build")
-- (the server says `from` to nobody any more; who says it after all gets the whole film too)
builds = 40
local black = 0
local ok = play({ from = 24, each = function()
	if not seen then
		black = math.max(black, Beneath.dark())
	end
end })
check(ok, "the server hears that it is over")
whole("forty seconds of building, and all of it is shown", LONG)
check(black == 1, "black till its first picture", black)
check(count(true) == 1 and told[1] and told[1].begun and math.abs(told[1].at - began) < 0.5, "and the server hears when it has begun, once", count(true))

print("== 2. slow pictures")
builds = 3
play({ fps = 9 })
whole("nine a second", LONG)
play({ fps = 3 })
whole("three a second: nothing is cut off")

print("== 3. something else is on")
builds, LONG = 2, 12
print("       ", Cine.play({ kind = "doorCloses", at = { 0, 0, 100 }, look = { 0, 0, 40 }, rank = 6, title = "A door", encounter = 1 }))
env.run(0.3)
check(Cine.current() ~= nil or Cine.showing(), "(a card is up)")
play({})
whole("it is ended, and the film plays")

print("== 4. what lies over it")
local mod, late = screen("LifeSimQuickBar"), nil :: any
local off = screen("Sleeping")
off.Enabled = false
local over, second = nil :: any, 0
play({ each = function()
	if seen and not seen.done then
		second += 1
		if second == 40 then
			late = screen("LifeSimAlerts")
		end
		if second > 2 and seen.to < LONG - 0.3 then
			if mod.Enabled then
				over = mod.Name
			elseif late and second > 42 and late.Enabled then
				over = late.Name
			end
		end
	end
end })
check(over == nil, "the game's own screens are away, one that comes up meanwhile too", over)
check(mod.Enabled and late and late.Enabled and not off.Enabled and hud, "and back after it, as they were")

print("== 5. where it leaves you")
me:place(CF.new(60, 3, 0))
local stand = CF.new(0, 3, 92)
local first: any = nil
play({ stand = { stand:GetComponents() }, each = function()
	if Films.playing == nil and seen and seen.to > LONG - 1 and not first then
		first = cam.CFrame
	end
end })
env.step(1 / 30)
first = first or cam.CFrame
local root = me.model.PrimaryPart or me.model:FindFirstChild("HumanoidRootPart")
check((root.CFrame.Position - stand.Position).Magnitude < 1, "the Hunter stands where the film left them", root.CFrame.Position)
local want = root.CFrame * END.cam
check((first.Position - want.Position).Magnitude < 2.5, "the camera begins at its last look", string.format("%.1f studs off", (first.Position - want.Position).Magnitude))
env.run(1.5)
check(cam.CameraType == Enum.CameraType.Custom and not Cine.showing(), "and a second later it is the player's own", cam.CameraType)
check(Beneath.dark() == 0, "and nothing is black", Beneath.dark())

print("== 6. skipped")
local function press(code: any, kind: any?)
	env.key(code, kind)
end
local blow = false
play({ each = function()
	if seen and seen.to > 5 and not blow then
		blow = true
		press(Enum.KeyCode.Unknown, Enum.UserInputType.MouseButton1)
		press(Enum.KeyCode.Q)
	end
end })
check(blow, "(a blow and a move were pressed)")
whole("neither ends it")
local enter = false
play({ each = function()
	if seen and seen.to > 5 and not enter then
		enter = true
		press(Enum.KeyCode.Return)
	end
end })
check(seen and seen.to < 7, "Enter does", seen and seen.to)
env.run(1.5)
check(Beneath.dark() == 0 and mod.Enabled and hud and cam.CameraType == Enum.CameraType.Custom, "  and everything is back", Beneath.dark())
local pressed = false
play({ each = function()
	if seen and seen.to > 5 and not pressed then
		pressed = true
		check(Cine.skipFilm() == true, "SKIP is heard (a phone has no Enter)")
	end
end })
check(seen and seen.to < 7, "  and ends it", seen and seen.to)
env.run(1)
mode = "short"
play({})
check(seen and seen.from >= LONG - 6 and seen.to > LONG - 1, "on Short: its last six seconds", seen and seen.from)
mode = "full"

print("== 7. never built")
env.run(1)
builds = 500
ok = play({ limit = 90, most = 60 })
check(ok and seen == nil and count(true) == 0, "the server hears it all the same")
check(env.now > 0 and not Films.playing, "and nothing of it is left", Films.playing)
env.run(2)
check(Beneath.dark() == 0 and hud and mod.Enabled, "and the game is on the screen", Beneath.dark())

print("        said: " .. table.concat(env.warnings, "; "))
check(#env.errors == 0, "no errors", table.concat(env.errors, "; "))
print(if bad == 0 then "beneath_film_check: all good" else "beneath_film_check: " .. bad .. " FAILED")
if bad > 0 then
	process.exit(1)
end
