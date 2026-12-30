--[[
	WHICH LIGHT IS OVER THE STEPPE FOR YOU (BitLeveling, client). The land has one light for everybody, picked by the
	server (the folder's LightStage_steppe). But a storm is dark only for whoever is in it, over Lantern Canyon it is
	always evening, and at the Edge the sun is always going down: those are each player's own. Ride there and the day turns.

		Light.step(now, me, storm)     each picture
		Light.away()                   the server's own light again
		Light.want(me) -> stage?       what a place asks for
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Hunter")
local Land = require(Shared:WaitForChild("SteppeLand")) :: any

local Light: any = { mine = nil, was = nil }
local KEY = "LightStage_" .. Land.ID
-- { the place, its light, studs to it where it begins, and where it ends again (a little further: it doesn't flicker) }
Light.PLACES = { { "canyon", "lantern", 430, 520 }, { "edge", "dusk", 520, 620 } }

local function off(id: string, x: number, z: number): number
	if id == "canyon" then
		return Land.offCrack(x, z)
	end
	local p = Land.PLACES[id]
	return math.sqrt((x - p.x) ^ 2 + (z - p.z) ^ 2)
end
function Light.want(me: Vector3?): string?
	if not me then
		return nil
	end
	local x, z = Land.of(me)
	for _, q in Light.PLACES do
		if off(q[1], x, z) < (if Light.mine == q[2] then q[4] else q[3]) then
			return q[2]
		end
	end
	return nil
end
local function folder(): any
	return ReplicatedStorage:FindFirstChild("BitLevelingCity")
end
local function set(to: string?)
	local f = folder()
	if not f then
		return
	end
	local is = f:GetAttribute(KEY)
	if is ~= Light.mine then
		-- (the server's word, new since we looked)
		Light.was = is
	end
	local want = to or Light.was
	Light.mine = to
	if is ~= want then
		f:SetAttribute(KEY, want)
	end
end
local nextAt = 0
function Light.step(now: number, me: Vector3?, storm: boolean?)
	if now < nextAt then
		return
	end
	nextAt = now + 0.25
	set(if storm then "storm" else Light.want(me))
end
function Light.away()
	if Light.mine then
		set(nil)
	end
end

return Light
