local roblox = require("@lune/roblox")
local process = require("@lune/process")
process.env.LIFESIM_PACK = "BitLeveling"
local Loader = require("../../tests/loader")
local Lib = require("../../tests/pose_lib")
local shared: any = Lib.setup()
local V3, CF = roblox.Vector3, roblox.CFrame
local Weapons = Loader.require(shared.Hunter.Weapons)
local Stand = Loader.require(shared.Hunter.WeaponStand)
local function box(m, at)
	local lo, hi = V3.new(1, 1, 1) * 1e9, V3.new(1, 1, 1) * -1e9
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") and not string.find(p.Name, " Arm") then
			local s = p.Size / 2
			for x = -1, 1, 2 do for y = -1, 1, 2 do for z = -1, 1, 2 do
				local q = at:PointToObjectSpace(p.CFrame:PointToWorldSpace(V3.new(s.X * x, s.Y * y, s.Z * z)))
				lo, hi = lo:Min(q), hi:Max(q)
			end end end
		end
	end
	return lo, hi
end
local at = CF.new(10, 8, 3) * CF.Angles(0, math.pi, 0)
for _, set in { "hang", "long" } do
	print("== " .. set)
	for _, fam in Stand.SETS[set] do
		local n, L, W, D, top = 0, 0, 0, 0, 0
		local longest, name = 0, ""
		for _, w in Weapons.list do
			if w.family == fam then
				local m = Stand.put(nil, w.id, at, { hang = true })
				if m then
					local lo, hi = box(m, at)
					n += 1; L += hi.Y - lo.Y; W = math.max(W, hi.X - lo.X); D = math.max(D, hi.Z - lo.Z); top = math.max(top, math.abs(hi.Y))
					if hi.Y - lo.Y > longest then longest, name = hi.Y - lo.Y, w.id end
				end
			end
		end
		print(string.format("%-12s %2d  long %.1f (most %.1f %s)  wide %.1f  deep %.1f  off the hook %.2f", fam, n, L / math.max(1, n), longest, name, W, D, top))
	end
end
print(table.concat(Stand.pick(6, { seed = 5, grade = 3 }), " "))
print(table.concat(Stand.pick(6, { seed = 9, grade = 5 }), " "))
print(table.concat(Stand.pick(3, { seed = 9, grade = 2, set = "long" }), " "))
