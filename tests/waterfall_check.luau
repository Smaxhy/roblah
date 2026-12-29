--[[
	JEJU'S FALLS ARE RUNNING WATER (client/Waterfalls), not seven slabs of glass.
		lune run tests/waterfall_check
]]
local process = require("@lune/process")
local Stage = require("./stage_env")
local Loader = require("./loader")
local env = Stage.new({ device = "pc" })
local I, V, F = Loader.globals.Instance, Loader.globals.Vector3.new, Loader.globals.CFrame.new
local fails, checks = 0, 0
local function check(ok: any, what: string, more: any?)
	checks += 1
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if not ok and more ~= nil then ": " .. tostring(more) else ""))
	fails += if ok then 0 else 1
end
local Water = env.load("Waterfalls")
local root, group, folder = I.new("Model"), I.new("Model"), I.new("Folder")
root.Parent, group.Name, group.Parent, folder.Parent = env.workspace, "Falls", root, env.workspace
local slabs = {}
for k = -3, 3 do
	local p = I.new("Part")
	p.Name, p.Size, p.CFrame = "Cascade", V(3.8, 52 - math.abs(k) * 2, 2.2), F(-196 + k * 3.6, 25, -764 - (k % 2))
	p.Parent = if k == 3 then nil else group
	table.insert(slabs, p)
end
env.camera.CFrame = F(-196, 30, -900)
Water.step(root, folder, 0, false)
check(Water.state() == nil, "with a slab still on its way: not yet")
slabs[7].Parent = group
for t = 1, 90 do
	Water.step(root, folder, t / 30, false)
end
local st = Water.state()
check(st ~= nil and st.strands == 16, "sixteen strands run", st and st.strands)
local lo, hi, bad, beams = math.huge, -math.huge, 0, 0
for _, d in if st then st.model:GetDescendants() else {} do
	if d:IsA("Beam") then
		beams += 1
		local host = d.Parent
		local a, b = host.CFrame * d.Attachment0.Position, host.CFrame * d.Attachment1.Position
		lo, hi = math.min(lo, b.Y), math.max(hi, a.Y)
		if a.Y - b.Y < 44 or d.TextureSpeed <= 0 or a.X < -211 or a.X > -181 or d.Texture == "" then
			bad += 1
		end
	elseif d:IsA("BasePart") and (d.CanCollide or d.CanQuery or d.CanTouch) then
		bad += 1
	end
end
check(beams == 16 and bad == 0 and hi > 49 and lo < 2, "from the lip to the sea, each running down, nothing to bump into", string.format("%d bad, %.1f to %.1f", bad, hi, lo))
check(slabs[1].LocalTransparencyModifier == 1, "and the slabs are unseen")
env.camera.CFrame = F(-196, 30, -3000)
Water.step(root, folder, 10, false)
check(Water.state() == nil and slabs[1].LocalTransparencyModifier == 0 and #folder:GetChildren() == 0, "far away: taken down, the slabs are back")
env.camera.CFrame = F(-196, 30, -900)
Water.step(root, folder, 20, true)
check(Water.state() and Water.state().strands == 5, "on a weak device: five", Water.state() and Water.state().strands)
Water.clear()
check(#folder:GetChildren() == 0, "cleared")
check(#(env.errors or {}) == 0, "no error", env.errors and env.errors[1])
print(string.format("waterfall_check: %d checks, %d FAILED", checks, fails))
process.exit(if fails > 0 then 1 else 0)
