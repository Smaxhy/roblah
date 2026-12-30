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
}
Kin.KINDS = {
	burrowbud = { text = "A bud on four short feet. Its two leaves point where it hops next. It rolls when it is brave." },
	millseed = { text = "A walking seed with a wind wheel on its head. When the wheel spins up, step to the side." },
	kilnclaw = { text = "A crab with four chimneys on its back. Each big blow puts one of them out for a moment." },
	coalskip = { text = "A long bug made of hot coals. Its rings light up one by one, and then all of it comes at you." },
}
Kin.FOES = { sky_low = "foe_plants", sky_cinder = "foe_insects" }
Kin.HOME = { sky_low = "grove", sky_cinder = "forge" }
Kin.TROPHY = { sky_low = { name = "gold pollen", pay = 1.2 }, sky_cinder = { name = "warm clinker", pay = 1.25 } }

return Kin
