--[[
	THE LIGHT UNDER THE WORLD (docs/DUNGEON_BENEATH.md), in the words of Hunter/WorldMoods: black stone, pale light, deep
	violet in the distance, and no sky anywhere (noSky: no clouds, sun, moon or stars). client/WorldLight asks for it in a Gate of the theme "beneath";
	client/Beneath/Place says which (WorldLight.stretch).

		Mood.get(name?) -> mood      hall, well, gallery, doors, dark (the plate), white (its last state), over

	THE STONE IS BLACK, so the shade it lies in is not: what you walk on comes out at WorldMoods.FLOOR or more with no lamp
	near (tests/beneath_place_check), and whoever stands on it comes out far brighter than it.
]]
local rgb = Color3.fromRGB
local Mood = {}
Mood.FLOOR = Color3.fromRGB(53, 51, 61) -- (how dark a floor of client/Beneath/Stone is before any light: its color times its grey)

-- art: the light of each stretch
local function M(shade: Color3, air: Color3, decay: Color3, density: number, haze: number, o: any?): any
	local m: any = {
		clock = 0, brightness = 1.1, ambient = shade, outdoor = shade, exposure = 0.5, diffuse = 0.1, specular = 0.3, inside = true, noSky = true,
		air = { density = density, haze = haze, glare = 0, offset = 0, color = air, decay = decay },
		grade = { tint = rgb(240, 239, 255), brightness = 0.004, contrast = 0.1, saturation = 0.04 },
		bloom = { intensity = 0.14, size = 20, threshold = 1.7 },
		lamp = 1, lampMost = 4, lampRange = 60, fogStart = 300, fogEnd = 6000,
	}
	for k, v in o or {} do
		m[k] = v
	end
	return m
end
Mood.STAGES = {
	hall = M(rgb(196, 194, 218), rgb(58, 56, 82), rgb(22, 20, 36), 0.3, 1.2),
	well = M(rgb(190, 194, 222), rgb(46, 52, 84), rgb(14, 15, 32), 0.33, 1.1),
	gallery = M(rgb(198, 190, 224), rgb(66, 52, 102), rgb(24, 17, 44), 0.3, 1.2),
	doors = M(rgb(204, 202, 222), rgb(74, 72, 104), rgb(28, 25, 46), 0.28, 1.2),
	dark = M(rgb(200, 196, 224), rgb(36, 30, 60), rgb(12, 9, 24), 0.18, 0.6, { brightness = 1.6, exposure = 0.46 }),
	-- (by day, so that the air is white too: client/WorldLight goes dark for a blink on the way from one hour to another)
	white = M(rgb(246, 244, 254), rgb(244, 242, 252), rgb(206, 198, 236), 0.07, 0.2, { clock = 14, brightness = 1.2, exposure = 0.5, grade = { tint = rgb(252, 251, 255), brightness = 0.05, contrast = 0.34, saturation = 0.1 } }),
	over = M(rgb(212, 208, 232), rgb(64, 56, 96), rgb(26, 20, 48), 0.22, 1, { clock = 14, brightness = 1.1 }),
}
function Mood.get(name: string?): any
	return Mood.STAGES[name or "hall"] or Mood.STAGES.hall
end

return Mood
