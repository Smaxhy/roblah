--[[
	THE STONE IN THE PLAZA, BUILT (client/EndWall, called by client/LifeMarks; whom it stands for and where:
	tests/king_call_check part=wall): the kit's own meshes and nothing else, few of them, one light at most, words that
	fit, gone without a trace, and never up before the kit is here.
		lune run tests/end_wall_check
]]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Stage = require("./stage_env")
local Loader = require("./loader")
local env = Stage.new({ device = "phone" })
env.load("UI", "Theme").apply({ style = "hunter" })
local End = Loader.require(env.shared.Games.BitLeveling.MeasureEnd)
local WorldKit = env.hunter("WorldKit")
local EndWall = env.load("EndWall")
local LifeMarks = env.load("LifeMarks")
local failures = 0
local function check(ok: any, what: string, more: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if more ~= nil and not ok then ": " .. tostring(more) else ""))
	if not ok then
		failures += 1
	end
end
local V = roblox.Vector3.new
local function rows(how: string, first: string): any
	local w = End.wall({ first = first, last = "Han", flags = { [how] = true } })
	return { { k = "end", how = w.how, text = w.text, by = w.by, at = V(12, 0.7, -43), face = V(12, 0.7, -23) }, { k = "wall", text = "Words", at = V(40, 0.7, -43), face = V(40, 0.7, -23) } }
end
local function up(): any
	local f = env.workspace:FindFirstChild("LifeMarks")
	return f and f:FindFirstChild("EndWall"), f
end

print("before the kit is here")
LifeMarks.show(rows("te_break", "Kai"))
env.run(2.5)
check(up() == nil and select(2, up()) ~= nil, "it isn't shown as boxes")
LifeMarks.show({})
env.run(2.5)
local kit = roblox.Instance.new("Folder")
WorldKit.setKit(kit)
env.run(2.5)
check(select(2, up()) == nil, "and taken down while it waited, it doesn't come up later")
LifeMarks.show(rows("te_break", "Kai"))
env.run(0.2)
check(up() ~= nil, "with the kit it's up at once")
WorldKit.setKit(nil)
LifeMarks.show(rows("te_sit", "Kai"))
env.run(1.5)
WorldKit.setKit(kit)
env.run(1.5)
check(up() ~= nil, "and when the kit comes later it goes up then")

for _, how in End.ENDINGS do
	print(how)
	LifeMarks.show(rows(how, "Bartholomew"))
	env.run(0.2)
	local m = up()
	check(m ~= nil, "it stands")
	if not m then
		continue
	end
	local parts, lights, bare, solid, meshes = 0, 0, {}, {}, 0
	local left, right, top, low = 1e9, -1e9, -1e9, 1e9
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			parts += 1
			local pieces = WorldKit.pieces(p)
			if p.Transparency < 1 and not (pieces and #pieces > 0) then
				table.insert(bare, p.Name)
			end
			meshes += if pieces then #pieces else 0
			if p.CanCollide then
				table.insert(solid, p.Name)
			end
			check(p.Anchored and not p.CanTouch and not p.CanQuery, p.Name .. " costs nothing and stops no blow")
			local c = p.CFrame.Position
			left, right, top, low = math.min(left, c.X - p.Size.X / 2), math.max(right, c.X + p.Size.X / 2), math.max(top, c.Y + p.Size.Y / 2), math.min(low, c.Y - p.Size.Y / 2)
		elseif p:IsA("Light") then
			lights += 1
			check(p.Shadows == false and p.Range <= 16, "its light is a small one, without shadows")
		end
	end
	check(#bare == 0, "every piece of it is one of the kit's own shapes", table.concat(bare, ", "))
	check(parts <= 9 and meshes <= 20 and lights <= 1, string.format("%d parts, %d meshes, %d lights: a phone doesn't notice", parts, meshes, lights))
	table.sort(solid)
	check(table.concat(solid, " ") == "PierL PierR Step Stone", "you can't walk through the stone, and nothing small is in the way", table.concat(solid, " "))
	check(right - left < 15 and top - low < 10 and math.abs(low - 0.7) < 0.3, "it stands on the ground, as big as a stone should be", string.format("%.1f wide, %.1f high, from %.2f", right - left, top - low, low))
	local on = m:FindFirstChild("Words")
	local stone = m:FindFirstChild("Stone")
	local n = on and on.CFrame.LookVector
	check(n and n.Z > 0.9 and on.CFrame.Position.Z > stone.CFrame.Position.Z, "the words look at whoever comes, from the front of the stone")
	local line = on.Cut.Line
	-- (the letters as big as they'll be, by Garamond's width: about 0.52 of its height)
	local W, H = on.Size.X * 60 * 0.94, on.Size.Y * 60 * 0.66
	local size = 54
	while size > 8 and math.ceil(#line.Text * size * 0.6 / W) * size > H do
		size -= 1
	end
	check(size / 60 > 0.4, "its line can be read from ten steps off, with a long name too", size .. " px: " .. line.Text)
	check(on.Cut:GetChildren()[2].Text == "Bartholomew Han", "the name is under it")
end
LifeMarks.show({})
env.run(0.2)
check(select(2, up()) == nil, "taken down, nothing of it is left")
check(#env.errors == 0, "no errors", env.errors[1])
print(if failures == 0 then "end_wall_check: all ok" else string.format("end_wall_check: %d FAILED", failures))
process.exit(if failures == 0 then 0 else 1)
