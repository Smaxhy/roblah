--[[
	THE LAST STEP, FILMED (client/LastStep, played by client/Cinematics; when the server sends it: tests/king_call_check
	part=step): plays to its end for each way of coming (everybody, a few, alone), shows who came and nobody else,
	never looks from inside a wall, and gives everything back.
		lune run tests/last_step_check
]]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Stage = require("./stage_env")
local V, CF = roblox.Vector3.new, roblox.CFrame
local failures = 0
local function check(ok: any, what: string, more: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if more ~= nil and not ok then ": " .. tostring(more) else ""))
	if not ok then
		failures += 1
	end
end
local env = Stage.new({ device = "laptop" })
pcall(roblox.implementMethod, "Workspace", "GetServerTimeNow", function()
	return env.now
end)
env.load("UI", "Theme").apply({ style = "hunter" })
local Actors, Cine = env.load("Actors"), env.load("Cinematics")
local LastStep = env.load("LastStep")
local floor = roblox.Instance.new("Part")
floor.Name, floor.Anchored, floor.Size, floor.CFrame = "Floor", true, V(120, 2, 160), CF.new(0, -1, 0)
floor.Parent = env.workspace
local me = Actors.person(env.workspace, { name = "Tester", preset = "commander", rank = 6 })
me:place(CF.new(0, 0, 70))
local hum = me.model:FindFirstChildOfClass("Humanoid") or roblox.Instance.new("Humanoid")
hum.Parent, hum.Health = me.model, 100
local player = env.services.Players.LocalPlayer
player.Character = me.model
env.services.Players.GetPlayers = function()
	return { player }
end
local mode = "full"
Cine.configure({
	root = env.workspace,
	cast = function()
		return nil
	end,
	clock = function()
		return env.now
	end,
	walking = function()
		return true
	end,
	where = function()
		return "dungeon"
	end,
	settings = function()
		return { cutscenes = mode }
	end,
	gateNear = function()
		return nil
	end,
})
local function parts(): number
	local n = 0
	for _, d in env.workspace:GetDescendants() do
		n += if d:IsA("BasePart") then 1 else 0
	end
	return n
end
-- (its people, by name; its lamps, by their light)
local function play(who: string?): any
	env.camera.CFrame = Stage.CF.lookAt(V(0, 8, 82), V(0, 5, 60))
	local r = { friends = 0, lamps = 0, inside = 0, t = 0, most = 0, numbers = {} }
	local Look = env.load("MeasureLook")
	local number = Look.number
	Look.number = function(at: any, text: string, o: any)
		table.insert(r.numbers, text)
		return number(at, text, o)
	end
	local ok = Cine.play({ kind = "measureStep", at = { 0, 0, 72 }, hall = { 0, 0, 0 }, wide = 100, deep = 140, high = 40, title = "Nobody's Number", sub = "The last step", rank = 6, who = who })
	r.ok = ok
	while Cine.showing() and r.t < 20 do
		env.step(1 / 30)
		r.t += 1 / 30
		local folk, eye = 0, env.camera.CFrame.Position
		for _, d in env.workspace:GetDescendants() do
			if d:IsA("Model") and d.Name == "Friend" then
				folk += 1
			elseif d:IsA("BasePart") and d.Transparency < 0.5 and d.CanCollide == false and d:GetAttribute("WorldRole") then
				local l, s = d.CFrame:PointToObjectSpace(eye), d.Size / 2
				if math.abs(l.X) < s.X and math.abs(l.Y) < s.Y and math.abs(l.Z) < s.Z then
					r.inside += 1
				end
			end
		end
		r.friends = math.max(r.friends, folk)
		r.most = math.max(r.most, parts())
	end
	Look.number = number
	env.run(0.5)
	return r
end

local before = parts()
for _, w in { { "te_all", 2 }, { "te_few", 2 }, { "te_alone", 0 } } do
	print(w[1])
	local r = play(w[1])
	-- (a film seen before goes by faster: client/Cinematics, all of them)
	check(r.ok and r.t > (if w[1] == "te_all" then LastStep.LONG - 0.6 else 5) and r.t < Cine.MAX.measureStep + 0.4, "plays to its end", string.format("%.1f s", r.t))
	check(r.friends == w[2], w[2] .. " of yours are on the stair", r.friends)
	check(table.concat(r.numbers, " ") == "3 2 1 0", "the number over your head goes down to nothing", table.concat(r.numbers, " "))
	check(r.inside == 0, "the lens is never inside the stone", r.inside)
	-- (the roof of act 3 has 339, with the same double of you)
	check(r.most - before <= 345, string.format("no heavier than the roof of act 3: %d pieces", r.most - before))
	env.run(9)
	local left = 0
	for _, d in env.workspace:GetDescendants() do
		left += if d:IsA("BasePart") and d.Parent.Name ~= "MeasureLook" then 1 else 0
	end
	check(left == before, "and nothing of it is left", left - before)
end
print("short films")
mode = "short"
local r = play("te_all")
check(r.friends == 0 and r.t < 4, "whoever wants them short gets the name of the place and no film", string.format("%.1f s", r.t))
check(#env.errors == 0, "no errors", env.errors[1])
print(if failures == 0 then "last_step_check: all ok" else string.format("last_step_check: %d FAILED", failures))
process.exit(if failures == 0 then 0 else 1)
