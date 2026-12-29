--[[
	THE RACE ON YOUR OWN SCREEN (client/IslandDayView): rings, 3-2-1, split times, and nothing left behind.
		lune run tests/island_day_view_check [phone]
]]
local process = require("@lune/process")
local Stage = require("./stage_env")
local Loader = require("./loader")
local env = Stage.new({ device = process.args[1] or "pc" })
local V, F = Loader.globals.Vector3.new, Loader.globals.CFrame.new
local fails, checks = 0, 0
local function check(ok: any, what: string, more: any?)
	checks += 1
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if not ok and more ~= nil then ": " .. tostring(more) else ""))
	fails += if ok then 0 else 1
end
local View = env.load("IslandDayView")
local me: any = env.services.Players.LocalPlayer
local root = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
if not root then
	local ch = Loader.globals.Instance.new("Model")
	root = Loader.globals.Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Parent = ch
	ch.Parent = env.workspace
	me.Character = ch
end
root.CFrame = F(0, 4, 20)
local rings = {}
for n = 1, 6 do
	table.insert(rings, { 0, 8, -n * 100, 0, 0, -1 })
end
View.fx({ race = "road", name = "Ring Road Race", rings = rings, r = 13, count = 4, par = { 12, 20, 30 } })
local function step(n: number, dz: number?)
	for _ = 1, n do
		root.CFrame = root.CFrame + V(0, 0, dz or 0)
		View.step(1 / 30)
	end
end
local pg = me:WaitForChild("PlayerGui")
local function text(name: string): string
	local gui = pg and pg:FindFirstChild("IslandRace")
	return if gui then gui[name].Text else ""
end
check(View.state().rings == 3, "three rings stand", View.state().rings)
step(36)
check(text("Big") == "3", "it counts: 3", text("Big"))
step(30)
check(text("Big") == "2", "2", text("Big"))
-- going through before GO is nothing
local was = root.CFrame
root.CFrame = F(0, 8, -95)
step(3, -4)
check(View.state().at == 1, "a false start counts for nothing")
root.CFrame = was
step(60)
check(text("Big") == "GO" and View.state().run > 0, "GO", text("Big"))
root.CFrame = F(0, 6, 20)
step(1)
step(60, -2)
step(1, -4)
check(View.state().at == 2, "through the first ring", View.state().at)
check(string.find(text("Small"), "gold", 1, true) ~= nil and string.find(text("Big"), "0:0", 1, true) ~= nil, "the time so far, and gold's", text("Big") .. " " .. text("Small"))
View.fx({ ring = 2, t = 2.1 })
check(View.state().at == 2, "the server says the same: nothing changes")
-- past the second ring, on the outside: it stays the next one
root.CFrame = F(60, 6, -190)
step(1)
step(10, -4)
check(View.state().at == 2, "round the outside doesn't count")
View.fx({ ring = 4, t = 6 })
check(View.state().at == 4, "the server's word is the last")
-- the ring the eye sees is round, and as wide as what counts
do
	local model = env.workspace:FindFirstChild("IslandRace"):GetChildren()[1]
	local lo, hi, n = math.huge, 0, 0
	for _, p in model:GetChildren() do
		local at = p.CFrame.Position
		local d = math.sqrt(at.X ^ 2 + (at.Y - 8) ^ 2)
		lo, hi, n = math.min(lo, d), math.max(hi, d), n + 1
		if math.abs(p.CFrame.RightVector:Dot(V(at.X, at.Y - 8, 0).Unit)) > 0.05 then
			lo = 0
		end
	end
	check(n == 26 and lo > 12.9 and hi < 13.1, "each rod lies along the ring", lo .. " " .. hi)
end
View.fx({ done = 11.34, medal = "gold" })
check(text("Big") == "0:11.3" and text("Small") == "Gold medal", "the end: time and medal", text("Big") .. " " .. text("Small"))
step(130)
check(View.state() == nil and env.workspace:FindFirstChild("IslandRace") == nil and pg:FindFirstChild("IslandRace") == nil, "and nothing of it is left")
View.fx({ race = "sky", name = "Sky Race", rings = rings, r = 18, count = 4, par = { 12, 20, 30 } })
View.fx({ over = true })
check(View.state() == nil and env.workspace:FindFirstChild("IslandRace") == nil, "called off: gone at once")
View.fx({ stamp = 3 })
check(#(env.errors or {}) == 0, "no error", env.errors and env.errors[1])
print(string.format("island_day_view_check: %d checks, %d FAILED", checks, fails))
process.exit(if fails > 0 then 1 else 0)
