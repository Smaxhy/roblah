-- Home, high over the city: the evening comes while you stand in the hall, then on the terrace, then in the bedroom.
-- HOME=home_apartment (or home_officetel) for another one; HOUR=12 to begin at noon
local process = require("@lune/process")
local home = process.env.HOME_ID or "home_penthouse"
local from = tonumber(process.env.HOUR or "17.4")
local function clock(K: any, h: number)
	K.h.require(K.h.serverRoot.HunterLive.CityLife).setClock(h)
end
local function stand(K: any, x: number, y: number, z: number)
	local at = K.S.HunterLive.homes.inside[K.me].room.at
	K.body().CFrame = K.h.roblox.CFrame.new(at.X + x, at.Y + y, at.Z + z)
end
return {
	seconds = 21, warm = 1.5, seed = 5, far = 640,
	hunter = { first = "Rowan", class = "fighter", gender = "m", age = 27, preset = "typicalB" },
	place = { setup = function(K)
		K.life.home = { id = home }
		clock(K, from)
		local ok, why = K.S.HunterLive.homes.enter(K.me)
		if not ok then
			print("  NOT IN", why)
		end
	end },
	camera = { zoom = 13, pitch = -4 },
	timeline = {
		{ t = 0.1, look = { yaw = 0, pitch = -3, pace = 9 } },
		{ t = 0.2, call = function(K)
			stand(K, 0, 3, 3)
			local HV = K.h.require(K.h.clientRoot.HighView)
			print("  THE CITY", HV.city() and HV.city().count, HV.city() and HV.city().quality)
		end },
		{ t = 4, call = function(K)
			clock(K, from + 1.4)
		end },
		{ t = 6.5, call = function(K)
			stand(K, 8, 3, -46)
		end },
		{ t = 6.6, look = { yaw = 14, pitch = -16, pace = 6 } },
		{ t = 9.5, call = function(K)
			clock(K, from + 3.8)
		end },
		{ t = 12.5, look = { yaw = -24, pitch = -34, pace = 3 } },
		{ t = 15.5, call = function(K)
			stand(K, -40, 16, 6)
		end },
		{ t = 15.6, look = { yaw = 90, pitch = -8, pace = 9 } },
		{ t = 19, call = function(K)
			local HV = K.h.require(K.h.clientRoot.HighView)
			K.S.HunterLive.homes.leave(K.me)
			K.h.dm:GetService("RunService")
			print("  LEFT")
			local _ = HV
		end },
		{ t = 20.6, call = function(K)
			local HV = K.h.require(K.h.clientRoot.HighView)
			print("  OUTSIDE", HV.city())
		end },
	},
}
