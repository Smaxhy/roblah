--[[
	WHAT HAPPENS TO THE CITY (client/CityScenes), played in a street:
	  1. a Gate opens, a red one too; the old crowns come; a duel is counted in: each plays to its end
	  2. there are people in it, and afterwards none of them, nor anything else it brought
	  3. the Gate is shut until it tears, and open at the end; skipped half way, it opens by itself
	  4. your own body is drawn again after it, skipped or not; the sky is the city's again
	  5. the lens is never in a wall, never in somebody's head
		lune run tests/city_scenes_check
	Exit code 1 on any failure.
]]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Stage = require("./stage_env")
local V, CF = roblox.Vector3.new, roblox.CFrame
local fails = 0
local function check(ok: any, what: string, got: any?)
	print(string.format("  %s %s%s", if ok then "ok   " else "FAIL ", what, if got ~= nil then "  [" .. tostring(got) .. "]" else ""))
	if not ok then
		fails += 1
	end
end

local env = Stage.new({ device = "laptop", loud = false })
pcall(roblox.implementMethod, "Workspace", "GetServerTimeNow", function()
	return env.now
end)
env.load("UI", "Theme").apply({ style = "hunter" })
local Actors, Cine, Light = env.load("Actors"), env.load("Cinematics"), env.load("WorldLight")
local GateVfx = env.load("GateVfx")

-- a road between two rows of houses
local walls = {}
local function slab(size: any, at: any)
	local p = roblox.Instance.new("Part")
	p.Anchored, p.Size, p.CFrame = true, size, CF.new(at)
	p.Parent = env.workspace
	table.insert(walls, p)
end
slab(V(420, 1, 420), V(0, -0.5, 0))
for side = -1, 1, 2 do
	for i = -4, 4 do
		slab(V(38, 50, 40), V(side * 47, 25, i * 45))
	end
end
local function cast(from: any, dir: any): number?
	local best = nil
	for _, p in walls do
		local a, d, s = p.CFrame:PointToObjectSpace(from), p.CFrame:VectorToObjectSpace(dir), p.Size / 2
		local lo, hi = 0, 1
		for _, ax in { "X", "Y", "Z" } do
			if math.abs(d[ax]) < 1e-6 then
				hi = if math.abs(a[ax]) > s[ax] then -1 else hi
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
local function inWall(p: any): boolean
	for _, w in walls do
		local l = w.CFrame:PointToObjectSpace(p)
		if math.abs(l.X) < w.Size.X / 2 and math.abs(l.Y) < w.Size.Y / 2 and math.abs(l.Z) < w.Size.Z / 2 then
			return true
		end
	end
	return false
end

local function person(name: string, at: any, turn: number): any
	local a = Actors.person(env.workspace, { name = name, preset = "commander", weapon = { base = "moonlit_katana" }, rank = 4, class = "assassin" }) or Actors.person(env.workspace, { name = name })
	a:place(CF.new(at) * CF.Angles(0, turn, 0))
	local h = a.model:FindFirstChildOfClass("Humanoid") or roblox.Instance.new("Humanoid")
	h.Health, h.Parent = 100, a.model
	return a
end
local me, rival = person("Tester", V(0, 0, 34), 0), person("Rival", V(0, 0, 4), math.pi)
env.settle({ me, rival })
local player = env.services.Players.LocalPlayer
player.Character = me.model
local foe: any = nil
env.services.Players.GetPlayers = function()
	return { player, foe }
end
local gate: any = nil
Cine.configure({
	root = env.workspace, cast = cast,
	clock = function()
		return env.now
	end,
	walking = function()
		return true
	end,
	where = function()
		return "city"
	end,
	settings = function()
		return { cutscenes = "full" }
	end,
	gateNear = function()
		return gate
	end,
})
-- (who the scene builds for itself: counted, and gone after)
local made: { any } = {}
for _, make in { "double", "person" } do
	local f = Actors[make]
	Actors[make] = function(...)
		local a = f(...)
		if a then
			table.insert(made, a)
		end
		return a
	end
end
-- (the same parts are there when it is over; what the effects keep to use again, unseen, isn't left over)
local function parts(): number
	local n = 0
	for _, d in env.workspace:GetDescendants() do
		if d:IsA("BasePart") and not string.find(d:GetFullName(), "CombatFx", 1, true) then
			n += 1
		end
	end
	return n
end
local ltm: { [any]: number } = {}
pcall(function()
	-- (the part's own field isn't one lune has: written down here)
	roblox.implementProperty("BasePart", "LocalTransparencyModifier", function(self)
		return ltm[self:GetDebugId()] or 0
	end, function(self, v)
		ltm[self:GetDebugId()] = v
	end)
end)

local function play(name: string, data: any, people: number, stop: number?)
	print(name .. (if stop then ", skipped" else ""))
	table.clear(made)
	env.camera.CFrame = CF.lookAt(V(0, 8, 46), V(0, 4, 34))
	Cine.forget()
	if gate then
		gate.vfx.scale, gate.vfx.opening, gate.vfx.closing = 1, nil, nil
	end
	local before = parts()
	local ok, why = Cine.play(data)
	check(ok, "it plays", why)
	if not ok then
		return
	end
	local acted = #made
	check(acted == people, "with its own people in it", acted)
	local t, wall, head, shut, sky = 0, 0, 0, nil, false
	while Cine.showing() and t < 8 do
		env.step(1 / 30)
		t += 1 / 30
		if gate then
			gate.vfx:step(1 / 30)
			if t > 0.6 and shut == nil then
				shut = gate.vfx.scale
			end
		end
		sky = sky or Light.sceneMood() ~= nil
		local eye = env.camera.CFrame.Position
		if Cine.showing() then
			wall += if inWall(eye) then 1 else 0
			for _, a in made do
				if not a.dead and a.model.Parent and (a:head() - eye).Magnitude < 1.3 then
					head += 1
				end
			end
		end
		if stop and t >= stop then
			Cine.skip()
			stop = nil
		end
	end
	check(not Cine.showing(), "it ends", string.format("%.1f s", t))
	check(wall == 0, "the lens is never in a wall", if wall > 0 then wall else nil)
	check(head == 0, "nor in a head", if head > 0 then head else nil)
	if gate then
		check((shut or 1) < 0.2, "the Gate is shut while they walk by", shut and string.format("%.2f", shut))
		for _ = 1, 75 do
			gate.vfx:step(1 / 30)
		end
		check(gate.vfx.scale > 0.95, "and open after it", string.format("%.2f", gate.vfx.scale))
	end
	-- (what falls or fades goes by itself a little later)
	for _ = 1, 240 do
		env.step(1 / 30)
	end
	local left = 0
	for _, a in made do
		left += if not a.dead and a.model.Parent then 1 else 0
	end
	check(left == 0, "nobody of it is left", if left > 0 then left else nil)
	local n = parts()
	check(n <= before + 2, "nor anything it brought", string.format("%d before, %d after", before, n))
	local unseen = 0
	for _, body in { me.model, rival.model } do
		for _, q in body:GetDescendants() do
			if q:IsA("BasePart") then
				local okL, v = pcall(function()
					return q.LocalTransparencyModifier
				end)
				unseen += if okL and v ~= nil and v > 0.01 then 1 else 0
			end
		end
	end
	check(unseen == 0, "your own body is drawn", if unseen > 0 then unseen else nil)
	check(Light.sceneMood() == nil, "the sky is the city's")
	return sky
end

local function build(red: boolean)
	local v = GateVfx.new(env.workspace, CF.new(0, 11.5, 0) * CF.Angles(0, 0.35, 0), 10, { red = red, rank = 4 })
	gate = { core = v.core, size = 20, vfx = v, center = CF.new(0, 11.5, 0), red = red }
end
local open = { kind = "gateOpen", at = V(0, 0, 0), rank = 4, title = "A GATE HAS OPENED", sub = "Station Road" }
build(false)
play("1. a Gate opens", open, 3)
play("2. a Gate opens", open, 3, 0.9)
gate.vfx:destroy()
build(true)
local red = table.clone(open)
red.red = true
play("3. a red one", red, 3)
gate.vfx:destroy()
gate = nil
local crown = { kind = "crownRise", at = V(0, 0, 0), rank = 5, title = "THE OLD CROWNS", sub = "Hold two districts." }
check(play("4. the old crowns come", crown, 1) == true, "it had a sky of its own")
play("5. the old crowns come", crown, 1, 2)
foe = { Character = rival.model, UserId = 7, DisplayName = "Rival", Name = "Rival" }
play("6. a duel", { kind = "duel" }, 2)
play("7. a duel", { kind = "duel" }, 2, 1.3)
foe = nil

for _, w in env.warnings do
	if string.find(tostring(w), "CityScenes", 1, true) or string.find(tostring(w), "Cinematics", 1, true) then
		check(false, "no warning", w)
	end
end
print(if fails == 0 then "\nThe city's scenes play, and leave nothing behind." else "\n" .. fails .. " FAILED")
process.exit(if fails == 0 then 0 else 1)
