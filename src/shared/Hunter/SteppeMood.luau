--[[
	THE LIGHT OF THE HOLLOW STEPPE (BitLeveling, shared): its own words in Hunter/WorldMoods, the same on the server
	and on every client. It is always late afternoon out there: the sun stands low behind the camp, everything ahead
	of you is lit gold, and the hollows are blue. The server picks which stage is on: the folder's LightStage_steppe.

		steppe   an ordinary day     mirror   the rider has come: the sky goes white and still
		storm    the storm wall      dusk     the Edge
		lantern  over the canyon: blue evening
]]
local rgb = Color3.fromRGB
local Mood = {}

-- art: the land's light
Mood.STAGES = {
	steppe = {
		hour = 15.9, weather = "clear", brightness = 3, exposure = 0.05, ambient = rgb(120, 130, 156), outdoor = rgb(158, 172, 198), cover = 0.36, cloud = rgb(255, 244, 228),
		air = { density = 0.15, haze = 0.3, glare = 0.24, offset = 0.1, color = rgb(186, 210, 244), decay = rgb(232, 176, 128) },
		grade = { tint = rgb(255, 247, 233), brightness = 0, contrast = 0.1, saturation = 0.17 },
	},
	mirror = {
		hour = 15.2, weather = "clear", brightness = 2.6, exposure = 0.06, ambient = rgb(124, 134, 160), outdoor = rgb(170, 186, 214), cover = 0.7, cloud = rgb(236, 242, 255),
		air = { density = 0.25, haze = 0.9, glare = 0.1, offset = 0.12, color = rgb(214, 228, 250), decay = rgb(170, 190, 230) },
		grade = { tint = rgb(240, 247, 255), brightness = 0.004, contrast = 0.12, saturation = 0.04 },
	},
	storm = {
		hour = 17.4, weather = "clear", brightness = 1.7, exposure = 0.12, ambient = rgb(108, 108, 140), outdoor = rgb(132, 134, 172), cover = 0.96, cloud = rgb(120, 124, 156),
		air = { density = 0.33, haze = 1.8, glare = 0, offset = 0.1, color = rgb(132, 138, 176), decay = rgb(98, 92, 134) },
		grade = { tint = rgb(236, 238, 255), brightness = 0.008, contrast = 0.1, saturation = 0 },
	},
	-- (over Lantern Canyon it never gets later than this)
	lantern = {
		hour = 17.75, weather = "clear", brightness = 2.1, exposure = 0.24, ambient = rgb(116, 120, 172), outdoor = rgb(144, 150, 208), cover = 0.5, cloud = rgb(255, 178, 160),
		air = { density = 0.24, haze = 1.2, glare = 0.5, offset = 0.14, color = rgb(142, 150, 220), decay = rgb(214, 116, 140) },
		grade = { tint = rgb(236, 236, 255), brightness = 0.006, contrast = 0.12, saturation = 0.16 },
	},
	dusk = {
		hour = 17.8, weather = "clear", brightness = 2.4, exposure = 0.1, ambient = rgb(112, 104, 146), outdoor = rgb(158, 138, 178), cover = 0.5, cloud = rgb(255, 206, 176),
		air = { density = 0.2, haze = 0.8, glare = 0.4, offset = 0.1, color = rgb(236, 176, 160), decay = rgb(140, 92, 150) },
		grade = { tint = rgb(255, 238, 226), brightness = 0.004, contrast = 0.12, saturation = 0.16 },
	},
}
local told = false
function Mood.tell(Moods: any)
	if told then
		return
	end
	told = true
	for name, change in Mood.STAGES do
		Moods.stage("steppe", name, change)
	end
end

return Mood
