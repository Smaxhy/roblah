--[[
	WHAT AN ENCHANT ADDS TO A BLOW THAT LANDS (BitLeveling). One small touch by the family of the
	weapon's strongest enchant (Hunter/Enchants.FAMILIES), in its colour, over the hit client/BlowFx
	already drew. Small at level I, clear at V; all of it from CombatFx's pooled pieces, so its caps
	and its quality levels hold.

		EnchantFx.hit(character, at, dir, force)    where it struck, the way it went, 0.4 .. 3
			edge     a second thin cut across the first
			hunt     three short rakes
			guard    a ring that stands up in front of the blow
			flow     two ripples and drops of light
			element  the element's own burst
			great    the cut goes deep: a dark-backed cross and shards
]]

local EnchantFx = {}

local CombatFx: any = nil
local function fx(): any
	if CombatFx == nil then
		local ok, m = pcall(function()
			return require(script.Parent:FindFirstChild("CombatFx") :: any)
		end)
		CombatFx = if ok then m else false
	end
	return CombatFx or nil
end

local UP = Vector3.yAxis
local TOUCH: any = {}
function TOUCH.edge(F: any, at: Vector3, side: Vector3, _dir: Vector3, c: Color3, k: number)
	local a = (side + UP * 0.55).Unit * (1.3 + k)
	F.streak(at - a, at + a, c, 0.1 + 0.07 * k, 0.16 + 0.05 * k)
end
function TOUCH.hunt(F: any, at: Vector3, side: Vector3, _dir: Vector3, c: Color3, k: number)
	local a = (side * 0.5 + UP).Unit * (0.9 + 0.7 * k)
	for i = -1, 1 do
		local off = side * i * (0.45 + 0.2 * k)
		F.streak(at + off - a, at + off + a, c, 0.09 + 0.05 * k, 0.18)
	end
end
function TOUCH.guard(F: any, at: Vector3, _side: Vector3, dir: Vector3, c: Color3, k: number)
	F.shockRing(at - dir * 0.6, c, 1.3 + 1.1 * k, { r0 = 0.7, dur = 0.26, thick = 0.09, width = 0.2 + 0.14 * k, segs = 8, normal = dir })
end
function TOUCH.flow(F: any, at: Vector3, _side: Vector3, _dir: Vector3, c: Color3, k: number)
	F.shockRing(at, c, 1.2 + k, { r0 = 0.3, dur = 0.24, thick = 0.07, width = 0.18, segs = 10 })
	F.shockRing(at, c, 1.9 + 1.4 * k, { r0 = 0.5, dur = 0.32, thick = 0.05, width = 0.12, segs = 10, delay = 0.07 })
	F.motes(at, c, 1 + 3 * k, 0.8)
end
function TOUCH.element(F: any, at: Vector3, _side: Vector3, _dir: Vector3, c: Color3, k: number, element: string?)
	F.flourish(at, element, 0.35 + 0.5 * k, c)
end
function TOUCH.great(F: any, at: Vector3, side: Vector3, dir: Vector3, c: Color3, k: number)
	local a, b = (side + UP * 0.8).Unit * (1.7 + k), (side - UP * 0.8).Unit * (1.2 + 0.8 * k)
	F.streak(at - a, at + a, Color3.new(0.05, 0.03, 0.06), 0.42 + 0.2 * k, 0.24)
	F.streak(at - a, at + a, c, 0.16 + 0.1 * k, 0.22)
	F.streak(at - b, at + b, c, 0.1 + 0.08 * k, 0.18)
	F.needles(at, c, 3 + 4 * k, { dir = dir, spread = 0.5, len = 1.2, speed = 4, width = 0.09, sparks = false })
end
EnchantFx.TOUCH = TOUCH

function EnchantFx.hit(character: Instance?, at: Vector3, dir: Vector3?, force: number?)
	local F = fx()
	if not F or not character then
		return
	end
	local fam = character:GetAttribute("WeaponEnchantFamily")
	local color = character:GetAttribute("WeaponEnchantColor")
	local draw = type(fam) == "string" and TOUCH[fam]
	if not draw or typeof(color) ~= "Color3" then
		return
	end
	local lv = math.clamp(tonumber(character:GetAttribute("WeaponEnchantPrime")) or 1, 1, 5)
	local k = (lv - 1) / 4 * 0.85 + 0.15
	k *= math.clamp(0.6 + (force or 1) * 0.3, 0.6, 1.4)
	local way = if dir and dir.Magnitude > 0.01 then dir.Unit else Vector3.new(0, 0, -1)
	local side = way:Cross(UP)
	side = if side.Magnitude > 0.05 then side.Unit else Vector3.xAxis
	draw(F, at, side, way, color, k, character:GetAttribute("WeaponElement"))
end

return EnchantFx
