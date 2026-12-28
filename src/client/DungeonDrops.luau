--[[
	THE DROP, as it looks and sounds (server/HunterLive/DungeonDrops and DungeonFall say when).

		Drops.play(d, H)     d.what = "gone"   a foe went over the edge: it falls away and the light comes up after it
		                             "climb"  a strong one hauls itself out again
		                             "back"   somebody fell, and stands where they last stood (never the death screen)
]]
local CombatFx: any = require(script.Parent:WaitForChild("CombatFx") :: ModuleScript)
local Show: any = require(script.Parent:WaitForChild("DungeonShow") :: ModuleScript)
local T: any = Show.tools
local V3, rgb, M = Vector3.new, Color3.fromRGB, Enum.Material
local BALL = Enum.PartType.Ball

local Drops = {}
local CUE: { [string]: (any, any) -> () } = {}
local n = 0
-- sparks that go up from a place and fade
local function rise(H: any, at: Vector3, color: Color3, count: number, high: number, wide: number)
	n += 1
	local f = T.folder(H, "drop")
	local list = {}
	for i = 1, count do
		local a = i / count * math.pi * 2 + n
		local size = 0.45 + (i % 3) * 0.2
		table.insert(list, { p = T.part(f, "DropSpark", V3(size, size, size), CFrame.new(at), color, M.Neon, 0.1, BALL), dir = V3(math.cos(a) * wide, high * (0.6 + (i % 4) * 0.16), math.sin(a) * wide), wait = (i % 5) * 0.03 })
	end
	T.run("drop" .. n, f, function(t: number)
		for _, s in list do
			local k = math.clamp((t - s.wait) / 0.8, 0, 1)
			s.p.CFrame = CFrame.new(at + V3(s.dir.X * k, s.dir.Y * (1 - (1 - k) ^ 2), s.dir.Z * k))
			s.p.Transparency = 0.1 + 0.9 * k * k
		end
		return t < 1.05
	end)
end
function CUE.gone(d: any, H: any)
	local at = T.v3(d.at)
	T.sound("heavy.whoosh", at, 1.1, 0.7)
	-- (what fell is not heard to land at once: it is a long way down)
	task.delay(0.55, function()
		T.sound("gate.whomp", at - V3(0, 14, 0), 0.7, 1.25)
		T.shake(at, 0.25, 40)
		rise(H, at - V3(0, 8, 0), rgb(255, 214, 120), 10, 17, 3.4)
	end)
end
function CUE.climb(d: any, H: any)
	local at = T.v3(d.at)
	T.sound("boss.crash", at, 0.6, 1.2)
	T.shake(at, 0.35, 50)
	pcall(CombatFx.dust, at - V3(0, 2, 0), 7, 8)
	rise(H, at, rgb(255, 96, 78), 8, 7, 4)
end
function CUE.back(d: any, H: any)
	local at = T.v3(d.at)
	T.sound("move.whoosh", at, 1, 1.2)
	pcall(CombatFx.dust, at, 5, 6)
	rise(H, at, rgb(150, 210, 255), 8, 6, 2.6)
end
function Drops.play(d: any, H: any)
	local fn = CUE[d.what or ""]
	if fn and d.at then
		fn(d, H)
	end
end
Drops.CUE = CUE
return Drops
