--[[
	A MONARCH'S OUTFIT WITH A WEAPON THAT SUITS IT, on the player's own body in THE SYSTEM's arena: round them once.
		CROWN=edges WEAPON=starfall_edge FPS=1 RIG_REAL=1 lune run tools/ingame/play crown_pairs OUTDIR
]]
local env = require("@lune/process").env
local roblox = require("@lune/roblox")
local V3 = roblox.Vector3.new
-- (the offline CFrame.lookAt looks the other way along Z)
local function look(at: any, to: any): any
	local back = (at - to).Unit
	local right = V3(0, 1, 0):Cross(back).Unit
	return roblox.CFrame.fromMatrix(at, right, back:Cross(right), back)
end
return {
	seconds = 4, warm = 5, seed = 31, far = 900, farFx = 900,
	hunter = { first = "Rowan", class = "fighter", age = 27, rank = 6, monarch = env.CROWN or "edges", tier = 3, met = true, admin = { { op = "beneath", to = "ready" } } },
	place = { setup = function(K)
		local h = K.h
		h.require(h.clientRoot.Cinematics).film = function() end
		K.life.flags.bn_saw_system = true
		K.life.gear.weapon = h.require(h.sharedRoot.Hunter.Weapons).gearId(env.WEAPON or "starfall_edge", 5, false)
		h.wait(1)
		h.admin({ op = "beneath", to = "boss", film = false })
		local inst = K.HL.dungeons.of(K.me)
		for _ = 1, 300 do
			h.wait(0.1)
			if inst.boss and inst.boss.system and inst.boss.system.seated then
				break
			end
		end
		K.g = inst.boss.system
	end },
	camera = { zoom = 9, pitch = -5 },
	timeline = {},
	step = function(K, t, _dt)
		for k, q in K.g.G.list do
			q.nextAt = math.huge
			K.g.F.stand(q.b)
			K.g.F.put(q.b, K.g.F.place(if k % 2 == 0 then 92 else -92, 84), nil, true)
		end
		local cam = K.h.service("Workspace").CurrentCamera
		cam.CameraType = roblox.Enum.CameraType.Scriptable
		local root = K.me.Character.PrimaryPart.CFrame
		local off = ({ V3(3.4, 1.0, -7.4), V3(-3.4, 2.2, 8.2), V3(7.6, 1, -3), V3(0.6, 0.4, -5.2) })[math.clamp(math.floor(t) + 1, 1, 4)]
		cam.CFrame = look(root * off, root * V3(0, 0.5, 0))
		cam.FieldOfView = 60
	end,
	music = false,
}
