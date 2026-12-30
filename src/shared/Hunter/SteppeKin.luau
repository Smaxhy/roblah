--[[
	WHO LIVES ON THE HOLLOW STEPPE AND NOWHERE ELSE (BitLeveling), every one ORIGINAL. The same tables as
	Hunter/MonsterKin, which takes these in. Bodies: Hunter/SteppePack and Hunter/SteppeSolids
	(tools/blender/mk_steppe.py). What they do: server/HunterLive/SteppeRider, SteppeDrover.
]]
local Kin = {}

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

Kin.STYLE = {
	-- (`story`: nothing picks one of these by itself, Hunter/Monsters.STORY)
	steppe_cast = { gait = "centaur", c = rgb(30, 40, 68), a = rgb(226, 234, 244), eye = rgb(110, 190, 255), atk = "swing", story = true, b = { plan = "rider", mount = "horse", mountC = rgb(30, 40, 68), weapon = "lance" } },
	steppe_last = { gait = "centaur", c = rgb(46, 44, 80), a = rgb(236, 226, 204), eye = rgb(255, 184, 92), atk = "swing", story = true, b = { plan = "rider", mount = "horse", mountC = rgb(46, 44, 80), weapon = "staff" } },
}
Kin.ROWS = {
	{ "hollow_rider", "steppe_cast", 5, "leader", "brute", "The Hollow Rider", { s = 1.9, gait = "centaur", c = rgb(30, 40, 68), a = rgb(226, 234, 244), eye = rgb(110, 190, 255), atk = "swing", speed = 24, sp = { "charge", "cleave" } } },
	{ "last_drover", "steppe_last", 6, "leader", "brute", "The Last Drover", { s = 2.5, gait = "centaur", c = rgb(46, 44, 80), a = rgb(236, 226, 204), eye = rgb(255, 184, 92), atk = "swing", speed = 26, sp = { "cleave", "charge" } } },
}
Kin.FAMILIES = {
	steppe_cast = {
		name = "Riders of the Steppe", canon = false,
		note = "ORIGINAL: this game's own.",
		habitat = "The Hollow Steppe, out on the Salt Mirror.",
		behaviour = "The one in the water always moves first. The one on top does the same a moment later.",
		weakness = "A rider who meets him head on. His run breaks, and he with it.",
		text = "The herders say the lake kept a rider once, and gave back only the half you can see through.",
	},
	steppe_last = {
		name = "The Drover's Team", canon = false,
		note = "ORIGINAL: this game's own.",
		habitat = "The Edge, where the steppe ends.",
		behaviour = "He rings his bell, and a herd that is long gone runs where he points.",
		weakness = "After a run his team has to breathe. A rider who meets him head on stops all three.",
		text = "Every herd needs somebody who knows when to stop. His never did.",
	},
}
Kin.KINDS = {
	hollow_rider = { text = "White armor on a horse as dark as deep water. Where his head should be hangs a ring, and in the ring is only sky." },
	last_drover = { text = "Three horses run side by side, and a giant grows out of their backs in a cloak of dry grass. The bell on his crook calls whatever ever ran here." },
}
Kin.FOES = { steppe_cast = "foe_centaurs", steppe_last = "foe_centaurs" } -- (on the fight screen: riders like any other)
Kin.HOME = { steppe_cast = "mirror", steppe_last = "edge" }
Kin.TROPHY = { steppe_cast = { name = "ring of salt", pay = 1.6 }, steppe_last = { name = "piece of the bell", pay = 1.8 } }

return Kin
