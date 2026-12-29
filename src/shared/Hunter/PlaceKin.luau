--!strict
--[[
	WHICH OLDER PLACE A NEWER ONE TAKES AFTER (Games/BitLeveling/DungeonPlaces: `like`). A dozen small
	tables across the game are keyed by a kind of dungeon (the sound of its air, how its walls are cut,
	what stands in its halls, the stage behind a fight card...). A newer place that has no row of its own
	in one of them uses the row of the place it is like: PlaceKin.fill(table) puts those in.
]]
local PlaceKin = {}

PlaceKin.LIKE = {
	orchard = "grove", pantry = "giant", luggage = "subway", lilypond = "bog", papergarden = "bamboo",
	funfair = "toybox", carnival = "toybox", lastshow = "toybox", nightschool = "manor", wreck = "drowned", opera = "mirror", observatory = "clockwork", hourglass = "tomb",
	leviathan = "drowned", upturned = "street", eclipse = "colosseum", glasswood = "mirror",
	worldspine = "ridge", glasssea = "skyisle", choir = "cathedral", dyingstar = "caldera", kingsroad = "lichtower", firstgate = "rift",
} :: { [string]: string }

-- fills a table's missing rows (and gives it back)
function PlaceKin.fill(t: any): any
	for id, like in PlaceKin.LIKE do
		if t[id] == nil and t[like] ~= nil then
			t[id] = t[like]
		end
	end
	return t
end

return PlaceKin
