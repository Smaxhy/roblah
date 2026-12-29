--[[
	TABLES THAT CROSS A REMOTE WHOLE. Roblox sends a table over a RemoteEvent or RemoteFunction as
	either a list or a dictionary: a table that is both (a scene's part `{ "row", "building", from =
	-40, to = 40 }`) arrives with half of it gone. Wire.pack turns every such table, at any depth,
	into `{ __wire = { list }, d = { dictionary } }`; Wire.unpack puts it back together on the other
	side. Lists and dictionaries pass through as they are.

		info.places = Wire.pack(Content.places)        -- server
		Stage.usePlaces(Wire.unpack(hello.info.places)) -- client
]]

local Wire = {}

local function mixed(t: { [any]: any }): boolean
	local n = #t
	if n == 0 then
		return false
	end
	for k in t do
		if not (type(k) == "number" and k >= 1 and k <= n and k % 1 == 0) then
			return true
		end
	end
	return false
end

function Wire.pack(v: any): any
	if type(v) ~= "table" then
		return v
	end
	if mixed(v) then
		local list, dict = {}, {}
		for i = 1, #v do
			list[i] = Wire.pack(v[i])
		end
		for k, x in v do
			if not (type(k) == "number" and k >= 1 and k <= #v and k % 1 == 0) then
				dict[k] = Wire.pack(x)
			end
		end
		return { __wire = list, d = dict }
	end
	local out = {}
	for k, x in v do
		out[k] = Wire.pack(x)
	end
	return out
end

function Wire.unpack(v: any): any
	if type(v) ~= "table" then
		return v
	end
	if type(v.__wire) == "table" then
		local out = {}
		for i, x in v.__wire do
			out[i] = Wire.unpack(x)
		end
		for k, x in v.d or {} do
			out[k] = Wire.unpack(x)
		end
		return out
	end
	local out = {}
	for k, x in v do
		out[k] = Wire.unpack(x)
	end
	return out
end

return Wire
