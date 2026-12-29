--[[
	THE NUMBER OVER EVERY HEAD (client/CountSight): only for whoever sat down in the Measure's place, only on their own
	screen, only the nearest few, and gone without a trace.
		lune run tests/count_sight_check
]]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Stage = require("./stage_env")
local env = Stage.new({ device = "laptop" })
env.load("UI", "Theme").apply({ style = "hunter" })
local Sight = env.load("CountSight")
local I, V, CF = roblox.Instance.new, roblox.Vector3.new, roblox.CFrame.new
local failures = 0
local function check(ok: any, what: string, more: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if more ~= nil and not ok then ": " .. tostring(more) else ""))
	if not ok then
		failures += 1
	end
end
local city, folder = I("Folder"), I("Folder")
city.Name, folder.Name = "City", "LiveNPCs"
folder.Parent, city.Parent = city, env.workspace
local people = {}
for i = 1, 20 do
	local m = I("Model")
	m.Name = "Person " .. i
	for _, name in { "HumanoidRootPart", "Head" } do
		local p = I("Part")
		p.Name, p.CFrame, p.Parent = name, CF(V(0, 3, i * 4)), m
	end
	m.PrimaryPart = m:FindFirstChild("HumanoidRootPart")
	m:SetAttribute("StreetRig", true)
	m.Parent = folder
	people[i] = m
end
local me = env.services.Players.LocalPlayer
local function signs(): number
	local n = 0
	for _, d in folder:GetDescendants() do
		if d.Name == "KeptCount" and d.Parent then
			n += 1
		end
	end
	return n
end
local eye = V(0, 5, 0)
Sight.step(eye)
check(signs() == 0, "nobody else sees one", signs())
me:SetAttribute("KeepsCount", true)
Sight.step(eye)
check(signs() == math.min(Sight.MOST, 11), "whoever keeps count sees the nearest", signs())
check(people[1].Head:FindFirstChild("KeptCount") ~= nil and people[15].Head:FindFirstChild("KeptCount") == nil, "and not the ones far down the street")
local a, same = Sight.of(people[3]), true
for _ = 1, 5 do
	same = same and Sight.of(people[3]) == a
end
check(same and a >= 3 and a <= 11, "a person has the same small number every time", a)
people[4]:SetAttribute("Rank", 5)
check(Sight.of(people[4]) > 60, "somebody the orb gave a rank has a bigger one", Sight.of(people[4]))
Sight.step(eye)
local n = signs()
Sight.step(eye)
check(signs() == n, "none twice", signs())
Sight.step(V(0, 5, 80))
check(people[1].Head:FindFirstChild("KeptCount") == nil and people[20].Head:FindFirstChild("KeptCount") ~= nil, "it goes along with you")
me:SetAttribute("Graphics", "low")
Sight.step(eye)
check(signs() == Sight.LOW, "fewer on Low", signs())
me:SetAttribute("KeepsCount", nil)
Sight.step(eye)
check(signs() == 0, "another life: all of them gone", signs())
print(if failures == 0 then "count_sight_check: all ok" else "count_sight_check: " .. failures .. " FAILED")
process.exit(if failures == 0 then 0 else 1)
