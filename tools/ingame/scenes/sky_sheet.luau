-- The Shattered Sky, for one sheet of pictures: the first quay, the reef, the groves and Rimewake, each looked over from a beast's back.
local function go(to: string)
	return function(K)
		K.h.vtask.spawn(function()
			K.h.admin({ op = "shattered", to = to })
		end)
	end
end
local function on(K)
	-- (up on the beast, whether the way here threw you off it or not)
	local hum = K.me.Character and K.me.Character:FindFirstChildOfClass("Humanoid")
	if hum and not K.me.Character:GetAttribute("Mounted") then
		K.press("V")
	end
end
return {
	seconds = 24, warm = 16, seed = 77, far = 9000,
	hunter = { first = "Rowan", class = "fighter", gender = "m", age = 17, rank = 5 },
	place = { setup = function(K)
		K.h.admin({ op = "shattered", to = "low" })
	end },
	camera = { zoom = 21, pitch = -8 },
	timeline = {
		{ t = -14, look = { yaw = 90, pitch = -7, pace = 9 } },
		{ t = -13, press = "V" },
		{ t = -10, move = { ahead = 1, side = 0 } },
		{ t = -8.2, move = { ahead = 0.35, side = -1 } },
		{ t = -7.9, move = { ahead = 0, side = 0 } },
		{ t = -7, look = { yaw = 108, pitch = 4, pace = 9 } },
		{ t = 0, look = { yaw = 70, pitch = 0, pace = 1 } },
		{ t = 5, call = go("reef") },
		{ t = 6.4, call = on },
		{ t = 6.5, look = { yaw = 40, pitch = -9, pace = 9 } },
		{ t = 8, look = { yaw = 140, pitch = -6, pace = 0.9 } },
		{ t = 11, call = go("fruit") },
		{ t = 12.4, call = on },
		{ t = 12.5, look = { yaw = 60, pitch = -9, pace = 9 } },
		{ t = 14, look = { yaw = 160, pitch = -5, pace = 0.9 } },
		{ t = 17, call = go("frost") },
		{ t = 18.4, call = on },
		{ t = 18.5, look = { yaw = 60, pitch = -9, pace = 9 } },
		{ t = 20, look = { yaw = 160, pitch = -5, pace = 0.9 } },
	},
	music = false,
}
