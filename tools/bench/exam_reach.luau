-- where the palm lands for a pose (client/ExamHall.reach), for three sizes of a person
local process = require("@lune/process")
process.env.LIFESIM_PACK = "BitLeveling"
local Stage = require("../../tests/stage_env")
local roblox = Stage.roblox
local V, F = roblox.Vector3.new, roblox.CFrame.new
local env = Stage.new({ device = "pc" })
env.load("UI", "Theme").apply({ style = "hunter" })
local Actors = env.load("Actors")
local L = require("../../tests/loader").require(env.shared.Hunter.Looks)
local folder = roblox.Instance.new("Folder")
folder.Parent = env.workspace
local ORB, BALL, DAIS = V(0, 2.85, -22), 1.35, 1
local best = {}
env.task.spawn(function()
	for _, s in { 0.62, 0.75, 0.88, 1 } do
		local a = Actors.person(folder, { name = "P" .. s, look = (L.forPerson("reach", nil, { civilian = true, mixed = true })), civilian = true, scale = s })
		local top = { d = 1e9 }
		local n = 0
		for _, yaw in { -14, -20, -26, -32 } do
			for _, lift in { 36, 42, 48, 54, 60, 66, 72, 78, 84, 90 } do
				for _, inn in { -40, -32, -24, -16 } do
					a:place(F(0, DAIS, 0))
					a:face(ORB)
					a:snap({ root = { 3, yaw, 0 }, neck = { 2, -yaw, 0 }, ra = { lift, inn, 0 }, la = { -4, 7, 0 }, rl = { 8, 3 }, ll = { -8, 4 } })
					a:step(1 / 30)
					Stage.settleModel(a.model, a.rig)
					local arm = a.model:FindFirstChild("Right Arm")
					local palm = (arm.CFrame * F(0, -arm.Size.Y / 2, 0)).Position
					local down = -arm.CFrame.UpVector
					n += 1
					-- (where they would have to stand so that the palm's middle is on the near side of the orb)
					local x, y = palm.X, palm.Y - ORB.Y
					local flat = math.sqrt(math.max(0, BALL * BALL - x * x - y * y))
					local onIt = x * x + y * y < BALL * BALL * 0.98
					if onIt and y > 0.35 then
						local n1 = V(x, y, flat) / BALL -- the orb's own direction there
						local square = -down:Dot(n1) -- 1: the palm lies flat on it
						local score = (1 - square) * 3 + math.abs(x) * 0.6 + math.abs(yaw) / 120 + math.abs(y - 0.8) * 1.4 + math.max(0, inn + 40 < 0 and 0.2 or 0)
						if score < top.d then
							top = { d = score, yaw = yaw, lift = lift, inn = inn, x = x, y = y, z = ORB.Z + flat - palm.Z, square = square }
						end
					end
				end
			end
		end
		print(string.format("scale %.2f: yaw %d lift %d in %d -> palm x %.2f, %.2f over the middle, square %.2f, stand at z %.2f (%d tried)", s, top.yaw or 0, top.lift or 0, top.inn or 0, top.x or 0, top.y or 0, top.square or 0, top.z or 0, n))
		a:destroy()
	end
end)
for _ = 1, 400 do env.step(1 / 30) end
for _, e in env.errors do print("ERROR", e) end
