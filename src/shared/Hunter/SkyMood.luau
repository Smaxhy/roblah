--[[
	THE LIGHT OF THE SHATTERED SKY (BitLeveling, shared): its own words in Hunter/WorldMoods, the same on the server and
	on every client. Over the first regions it is always early morning: the sun comes up behind the first quay, so
	everything that hangs before you is lit and every tree has a long shadow. Each region has its own hour; which one is
	on is each player's own (client/SkyWorld).
]]
local rgb = Color3.fromRGB
local Mood = {}

-- art: the light of each region
Mood.STAGES = {
	low = {
		hour = 8.1, weather = "clear", brightness = 3, exposure = 0.06, ambient = rgb(126, 138, 168), outdoor = rgb(160, 178, 208), cover = 0.42, cloud = rgb(255, 250, 240),
		air = { density = 0.1, haze = 0.1, glare = 0.2, offset = 0.12, color = rgb(176, 208, 248), decay = rgb(236, 190, 150) },
		grade = { tint = rgb(255, 250, 240), brightness = 0, contrast = 0.1, saturation = 0.18 },
	},
	cinder = {
		hour = 17.2, weather = "clear", brightness = 2.7, exposure = 0.1, ambient = rgb(128, 116, 136), outdoor = rgb(170, 146, 160), cover = 0.55, cloud = rgb(255, 208, 172),
		air = { density = 0.14, haze = 0.5, glare = 0.4, offset = 0.12, color = rgb(232, 176, 150), decay = rgb(196, 96, 72) },
		grade = { tint = rgb(255, 240, 226), brightness = 0, contrast = 0.12, saturation = 0.16 },
	},
}
local told = false
function Mood.tell(Moods: any)
	if told then
		return
	end
	told = true
	for name, change in Mood.STAGES do
		Moods.stage("shattered", name, change)
	end
end

return Mood
