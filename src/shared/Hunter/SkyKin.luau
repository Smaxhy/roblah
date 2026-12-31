--[[
	WHO LIVES IN THE SHATTERED SKY (BitLeveling), every one ORIGINAL, from the owner's own art pack. Bodies:
	Hunter/SkyPack and Hunter/SkySolids (tools/blender/mk_sky.py), attacks: Hunter/SkyAttacks, how they move:
	client/SkyAnim. The same tables as Hunter/MonsterKin, which takes these in.

	Two for each region. `story`: no Gate picks one of these by itself, they are met out there (server/HunterLive/SkyPlay).
	`s` is the size the body was made at: at that size its attacks are as wide as they say.
]]
local Attacks = require(script.Parent:WaitForChild("SkyAttacks")) :: any
local Kin = {}

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

Kin.STYLE = {
	sky_low = { gait = "hop", c = rgb(34, 112, 98), a = rgb(166, 226, 118), eye = rgb(255, 214, 92), atk = "bite", story = true, b = { plan = "puppet" } },
	sky_cinder = { gait = "spider", c = rgb(84, 42, 58), a = rgb(222, 92, 48), eye = rgb(255, 176, 72), atk = "claw", story = true, b = { plan = "golem" } },
	sky_reef = { gait = "flyer", c = rgb(52, 78, 168), a = rgb(48, 200, 210), eye = rgb(255, 240, 190), atk = "sting", story = true, b = { plan = "ray" } },
	sky_dusk = { gait = "biped", c = rgb(88, 40, 112), a = rgb(226, 74, 138), eye = rgb(206, 255, 170), atk = "claw", story = true, b = { plan = "puppet" } },
	sky_rime = { gait = "quad", c = rgb(40, 84, 156), a = rgb(128, 206, 246), eye = rgb(255, 240, 160), atk = "slam", story = true, b = { plan = "golem" } },
	sky_noon = { gait = "biped", c = rgb(74, 50, 104), a = rgb(244, 178, 62), eye = rgb(110, 246, 250), atk = "claw", story = true, b = { plan = "golem" } },
	sky_guard = { gait = "quad", c = rgb(52, 78, 168), a = rgb(48, 200, 210), eye = rgb(255, 240, 190), atk = "slam", story = true, b = { plan = "golem" } },
}
Kin.ROWS = {}
local function R(id: string, fam: string, rank: number, role: string, beh: string, name: string, o: any)
	o.sp = o.sp or Attacks.of(id)
	table.insert(Kin.ROWS, { id, fam, rank, role, beh, name, o })
end
R("burrowbud", "sky_low", 1, "swarm", "swarm", "Burrowbud", { s = 0.9, gait = "hop", c = rgb(34, 112, 98), a = rgb(166, 226, 118), eye = rgb(255, 214, 92), atk = "bite", speed = 14 })
R("millseed", "sky_low", 1, "warrior", "melee", "Millseed", { s = 1, gait = "biped", c = rgb(250, 240, 208), a = rgb(44, 150, 130), eye = rgb(255, 170, 66), atk = "swing", speed = 12 })
R("kilnclaw", "sky_cinder", 2, "brute", "brute", "Kilnclaw", { s = 1.4, gait = "spider", c = rgb(84, 42, 58), a = rgb(222, 92, 48), eye = rgb(255, 176, 72), atk = "claw", speed = 13 })
R("coalskip", "sky_cinder", 2, "ambusher", "melee", "Coalskip", { s = 1.4, gait = "spider", c = rgb(60, 40, 56), a = rgb(255, 150, 54), eye = rgb(255, 214, 120), atk = "bite", speed = 19 })
R("prismray", "sky_reef", 3, "flier", "flier", "Prismray", { s = 1.5, gait = "flyer", c = rgb(52, 78, 168), a = rgb(48, 200, 210), eye = rgb(255, 240, 190), atk = "sting", speed = 18 })
R("coilfin", "sky_reef", 3, "caster", "caster", "Coilfin", { s = 1.45, gait = "float", c = rgb(48, 92, 176), a = rgb(240, 124, 126), eye = rgb(255, 240, 190), atk = "sting", range = 26, basic = "sk_pipette", speed = 14 })
R("nightpome", "sky_dusk", 4, "brute", "brute", "Nightpome", { s = 1.8, gait = "biped", c = rgb(88, 40, 112), a = rgb(240, 150, 58), eye = rgb(206, 255, 170), atk = "claw", speed = 15 })
R("sicklestem", "sky_dusk", 4, "warrior", "melee", "Sicklestem", { s = 1.7, gait = "biped", c = rgb(70, 34, 98), a = rgb(226, 74, 138), eye = rgb(206, 255, 170), atk = "swing", speed = 18 })
R("breakwater", "sky_guard", 3, "leader", "brute", "Breakwater, the Dry Gauge", { s = 3.2, gait = "quad", c = rgb(52, 78, 168), a = rgb(48, 200, 210), eye = rgb(255, 240, 190), atk = "slam", speed = 12 })
R("sleetback", "sky_rime", 5, "brute", "brute", "Sleetback", { s = 1.9, gait = "quad", c = rgb(40, 84, 156), a = rgb(128, 206, 246), eye = rgb(255, 240, 160), atk = "slam", speed = 17 })
R("chimeveil", "sky_rime", 5, "caster", "caster", "Chimeveil", { s = 1.9, gait = "float", c = rgb(52, 108, 184), a = rgb(150, 224, 250), eye = rgb(255, 240, 160), atk = "sting", range = 34, basic = "sk_string", speed = 13 })
R("oathcoil", "sky_noon", 6, "ambusher", "melee", "Oathcoil", { s = 2.1, gait = "serpent", c = rgb(74, 50, 104), a = rgb(220, 58, 76), eye = rgb(110, 246, 250), atk = "bite", speed = 20 })
R("sunvice", "sky_noon", 6, "brute", "brute", "Sunvice", { s = 2.2, gait = "float", c = rgb(74, 50, 104), a = rgb(244, 178, 62), eye = rgb(110, 246, 250), atk = "slam", speed = 14 })
R("snowquill", "sky_guard", 5, "leader", "brute", "Snowquill, Keeper of the Draft", { s = 3.6, gait = "float", c = rgb(28, 40, 74), a = rgb(150, 224, 250), eye = rgb(255, 224, 130), atk = "swing", speed = 17 })
R("loadbearer", "sky_guard", 6, "leader", "brute", "The Loadbearer, the Last Order", { s = 8, gait = "biped", c = rgb(74, 50, 104), a = rgb(244, 178, 62), eye = rgb(110, 246, 250), atk = "slam", speed = 9 })

Kin.FAMILIES = {
	sky_low = {
		name = "Downnest Wildlife", canon = false,
		note = "ORIGINAL: this game's own, and only in the Shattered Sky.",
		habitat = "Downnest, the green islands at the bottom of the Shattered Sky.",
		behaviour = "They point where they will go: a Burrowbud with its two leaves, a Millseed with its wheel.",
		weakness = "Patience. Let one roll past or spin itself out, then hit it from the side.",
		text = "Seeds fell here when the islands broke apart. Some of them grew feet.",
	},
	sky_cinder = {
		name = "Clinker Rise Wildlife", canon = false,
		note = "ORIGINAL: this game's own, and only in the Shattered Sky.",
		habitat = "Clinker Rise, the black islands with the warm chimneys.",
		behaviour = "They live on heat. The brighter a chimney or a leg glows, the sooner it strikes.",
		weakness = "After a big blow they have to warm up again. That is when to hit.",
		text = "The chimneys of Clinker Rise never went out. Something had to move in.",
	},
	sky_reef = {
		name = "Glasswater Wildlife", canon = false,
		note = "ORIGINAL: this game's own, and only in the Shattered Sky.",
		habitat = "Glasswater Reach, the shallow lakes that hang in the air.",
		behaviour = "They live in water that is thin as glass. They never stay on the ground, and they never come alone.",
		weakness = "They all look at you before they strike. Step out of the line of the nose.",
		text = "When the sea left, some of it stayed up here. So did they.",
	},
	sky_dusk = {
		name = "Vesper Wildlife", canon = false,
		note = "ORIGINAL: this game's own, and only in the Shattered Sky.",
		habitat = "Vesper Groves, the purple orchards where it is always evening.",
		behaviour = "They hold very still between the trees. What looks like fruit may have eyes.",
		weakness = "They strike hard and stand still after it. Wait for the miss.",
		text = "The orchards kept growing with nobody to pick them. Now they pick for themselves.",
	},
	sky_rime = {
		name = "Rimewake Wildlife", canon = false,
		note = "ORIGINAL: this game's own, and only in the Shattered Sky.",
		habitat = "Rimewake, the snow islands above the clouds.",
		behaviour = "A Sleetback turns its back to the wind and waits. A Chimeveil hangs in the still air and listens.",
		weakness = "A Sleetback can't turn when it runs. A Chimeveil has to come down to pull its ribbons in.",
		text = "The snow never melts up here. It only changes sides when the wind does.",
	},
	sky_noon = {
		name = "The Noon Watch", canon = false,
		note = "ORIGINAL: this game's own, and only in the Shattered Sky.",
		habitat = "The Noon Works, the bright stairs at the very top.",
		behaviour = "They guard a door nobody uses. An Oathcoil shows you one side and bites from the other.",
		weakness = "Look at the floor, never at the light. When a Sunvice has struck, its middle is open.",
		text = "Somebody told them to watch the stairs. Nobody told them to stop.",
	},
	sky_guard = {
		name = "Guardians of the Route", canon = false,
		note = "ORIGINAL: this game's own, and only in the Shattered Sky.",
		habitat = "One for each old gate of the whale's route.",
		behaviour = "They were built around a tool of the old quay, and they keep doing its job.",
		weakness = "Each of them runs into something of its own if you stand in the right place.",
		text = "Long ago the islands were held together by tools as big as towers. The tools woke up.",
	},
}
Kin.KINDS = {
	burrowbud = { text = "A bud on four short feet. Its two leaves point where it hops next. It rolls when it is brave." },
	millseed = { text = "A walking seed with a wind wheel on its head. When the wheel spins up, step to the side." },
	kilnclaw = { text = "A crab with four chimneys on its back. Each big blow puts one of them out for a moment." },
	coalskip = { text = "A long bug made of hot coals. Its rings light up one by one, and then all of it comes at you." },
	prismray = { text = "A flat ray that flies over the water. A white lane shows where it dives. Step over the lane." },
	coilfin = { text = "It hangs in the air like a comma. When it puffs its cheeks, get out of the line of its nose." },
	nightpome = { text = "A round owl that sleeps between the fruit. A purple shape on the grass shows where it lands." },
	sicklestem = { text = "It stands like a flower until you are close. The arm that lights up is the arm that cuts." },
	breakwater = { text = "A turtle with a water gate on its back. The hand between its towers shows how high the sea stands. There is no sea." },
	sleetback = { text = "Its back is an icicle garden. When it puts its horns down, two blue lines show where it will run." },
	chimeveil = { text = "A bell of ice with seven ribbons and one eye. When all seven lights are in one spot, don't be there." },
	oathcoil = { text = "One half of its hood lights up. The bite comes from the other half. The floor never lies." },
	sunvice = { text = "It weighs everything twice, once in each hand. The heavier hand comes down first." },
	loadbearer = { text = "A storm pump as high as a house. Two hundred years ago somebody told it to keep every roof dry. Nobody told it to stop." },
	snowquill = { text = "It sews the wind shut with two needles as long as boats. Behind a fir tree the needle gets stuck." },
}
Kin.FOES = { sky_low = "foe_plants", sky_cinder = "foe_insects", sky_reef = "foe_aquatic", sky_dusk = "foe_sporefolk", sky_guard = "foe_shellbacks", sky_rime = "foe_elementals", sky_noon = "foe_naga" }
Kin.HOME = { sky_low = "grove", sky_cinder = "forge", sky_reef = "skyisle", sky_dusk = "grove", sky_guard = "skyisle", sky_rime = "skyisle", sky_noon = "skyisle" }
Kin.TROPHY = { sky_low = { name = "gold pollen", pay = 1.2 }, sky_cinder = { name = "warm clinker", pay = 1.25 }, sky_reef = { name = "clear pearl", pay = 1.3 }, sky_dusk = { name = "dusk petal", pay = 1.3 }, sky_guard = { name = "dry pin", pay = 1.5 }, sky_rime = { name = "blue icicle", pay = 1.35 }, sky_noon = { name = "brass scale", pay = 1.4 } }

return Kin
