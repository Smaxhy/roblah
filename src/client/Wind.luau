--[[
	THE WIND (BitLeveling, client): one slow wind over the city, with gusts, that everything made
	of cloth leans into (client/ClothPhysics) and the effects can read (client/MoveFx's windGust).

	  the city     a steady direction that drifts a little over minutes, and gusts that come and go
	  rooftops     stronger the higher you stand (from ROOF_FROM studs up, to ROOF_SCALE times)
	  a storm      stronger still (Workspace attribute "Storm" = true, or "WindScale" = a number:
	               the weather and the events set these)
	  an open Gate pulls the air toward it, close by (Wind.gates = function() -> { Vector3 })
	  indoors      none: inside a home (the "HunterHomeFloor" tag) and inside a dungeon's rooms,
	               unless the theme says so (Workspace attribute "DungeonWind" = a number)

		Wind.at(pos, t, model?) -> Vector3   the wind where `pos` is (studs a second)
		Wind.base(t) -> Vector3              the city's wind with no place taken into account
		Wind.gust(t) -> 0..1                 how hard it is gusting right now
]]

local Wind = {}

Wind.SPEED = 5 -- the steady wind
Wind.GUST = 7 -- what a full gust adds
Wind.ROOF_FROM, Wind.ROOF_TO, Wind.ROOF_SCALE = 30, 110, 1.9
Wind.STORM_SCALE = 2.2
Wind.GATE_RADIUS, Wind.GATE_PULL = 70, 12
Wind.gates = nil :: (() -> { Vector3 })?

function Wind.gust(t: number): number
	local g = math.sin(t * 0.31) + math.sin(t * 0.83 + 1.7) * 0.6 + math.sin(t * 2.1 + 0.4) * 0.25
	return math.clamp((g - 0.35) / 1.2, 0, 1)
end
function Wind.base(t: number): Vector3
	local a = 0.7 + 0.3 * math.sin(t * 0.045) + 0.12 * math.sin(t * 0.21)
	local speed = Wind.SPEED + Wind.GUST * Wind.gust(t)
	return Vector3.new(math.cos(a), 0, math.sin(a)) * speed
end

local function attr(name: string): any
	local ok, v = pcall(function()
		return game:GetService("Workspace"):GetAttribute(name)
	end)
	return if ok then v else nil
end
-- how much of the wind reaches a place (a model: its own attributes say when it is inside a Gate)
local placeCache = setmetatable({}, { __mode = "k" })
function Wind.scaleAt(pos: Vector3, model: any?, t: number): number
	local c = model and placeCache[model]
	if c and t - c.at < 0.5 then
		return c.scale
	end
	local scale = 1
	local inside = false
	if model then
		pcall(function()
			inside = model:GetAttribute("Dungeon") ~= nil or model:GetAttribute("InGate") == true
		end)
	end
	if inside then
		scale = math.max(0, tonumber(attr("DungeonWind")) or 0)
	else
		pcall(function()
			for _, floor in game:GetService("CollectionService"):GetTagged("HunterHomeFloor") do
				if floor:IsA("BasePart") then
					local v = floor.CFrame:PointToObjectSpace(pos)
					if math.abs(v.X) < 10.3 and math.abs(v.Z) < 8.25 and v.Y > 0 and v.Y < 10 then
						scale = 0
						break
					end
				end
			end
		end)
		if scale > 0 then
			scale *= 1 + (Wind.ROOF_SCALE - 1) * math.clamp((pos.Y - Wind.ROOF_FROM) / (Wind.ROOF_TO - Wind.ROOF_FROM), 0, 1)
			if attr("Storm") == true then
				scale *= Wind.STORM_SCALE
			end
			local extra = tonumber(attr("WindScale"))
			if extra then
				scale *= math.clamp(extra, 0, 4)
			end
		end
	end
	if model then
		placeCache[model] = { at = t, scale = scale }
	end
	return scale
end

function Wind.at(pos: Vector3, t: number, model: any?): Vector3
	local w = Wind.base(t) * Wind.scaleAt(pos, model, t)
	-- an open Gate draws the air in
	if Wind.gates then
		local ok, list = pcall(Wind.gates)
		if ok and type(list) == "table" then
			for _, g in list do
				local d = g - pos
				local dist = d.Magnitude
				if dist > 1 and dist < Wind.GATE_RADIUS then
					w += d.Unit * Wind.GATE_PULL * (1 - dist / Wind.GATE_RADIUS)
				end
			end
		end
	end
	return w
end

return Wind
