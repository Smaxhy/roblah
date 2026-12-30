--[[
	THE ORIGINAL MONARCHS' MOVES: the SSS+ class upgrade (BitLeveling, ORIGINAL game content).
	Merged into Hunter/Abilities (rows in its own form: { id, name, slot, tier, shape, desc,
	extras }).

	A Hunter who clears the third trial (Hunter/Ladder: S-rank or re-awakened only) becomes the
	Monarch of their class and subclass (Hunter/Subclasses: eighteen of them, every title this
	game's own; none of them is one of the story's Monarchs, and the canon Monarchs stay in the
	news). Each has eight moves on every slot, two of them ultimates: one a district-wide blow
	(the cataclysm shape, marked on the ground seconds before it lands) and one their signature.

	The numbers in this table are the move's own; the SSS+ upgrade then multiplies every move a
	Monarch casts (Ladder.POWER: x4.5 damage, x1.5 reach), so on paper these sit beside an
	ordinary S-rank move and in the city they are far past it.

	The Monarch of the Marching Host is the summoner: knights, beasts and hawks of mana that
	fight beside them in the walked city and the Gates (a host that grows with their level and
	upgrade), and a great mount of mana to ride. Never the dead, never a soul.

	Ids are "mo_<monarch>_<slug>"; the loadout's filter has one group per Monarch.
]]

local Sub = require(script.Parent:WaitForChild("Subclasses"))

local sets = {}
local groups = {}
-- A CLASS UPGRADE PUTS A NEW MOVE IN YOUR HAND: the S+ gives the first of these a subclass's Monarch
-- has that uses what only they can do (Hunter/Reign), the SS+ the next; the crown gives the rest.
-- `early` is the upgrade it comes with (Abilities.usable); upTier stays 3: they are the crown's moves.
local Reign = require(script.Parent:WaitForChild("Reign")) :: any
local ORDER = { "Q", "E", "R" }
local function early(subId: string, monarch: string, rows: { any }): { [string]: number }
	local r, out, k = Reign.byId[subId], {}, 0
	for _, slot in ORDER do
		for _, row in rows do
			if k < 2 and row[3] == slot and r and r.moves["mo_" .. monarch .. "_" .. row[1]] then
				k += 1
				out[row[1]] = k
				break
			end
		end
	end
	return out
end
-- the top slot's ultimates stay a little under the old crowns' own (tests/monarch_check):
-- the upgrade's multiplier does the rest
local G_MANA = 1.15
local function reign(subId: string, rows: { any })
	local s = Sub.byId[subId]
	assert(s and s.monarch, "no subclass Monarch " .. subId)
	local m = s.monarch
	local out = {}
	local first = early(subId, m.id, rows)
	for _, r in rows do
		local ex = table.clone(r[6] or {})
		ex.upTier = 3
		ex.early = first[r[1]]
		if r[3] == "G" and ex.manaMul == nil then
			ex.manaMul = G_MANA
		end
		table.insert(out, { "mo_" .. m.id .. "_" .. r[1], r[2], r[3], 6, r[4], r[5], ex })
	end
	table.insert(sets, { base = { class = s.class, group = "asc_" .. m.id, subclass = subId, subName = s.name, ascendant = m.id, element = s.element }, rows = out })
	table.insert(groups, { id = "asc_" .. m.id, name = m.short, kind = "ascendant", ascendant = m.id, subclass = subId })
end

-- ══ FIGHTER ══════════════════════════════════════════════════════════════════
reign("blade_master", {
	{ "edge_of_edges", "Edge of All Edges", "Q", "strike", "Nine cuts in the time it takes to blink.", { hits = 9, power = 1.4 } },
	{ "ten_thousand_steps", "Ten Thousand Steps", "E", "dash", "Cross the whole street and cut every monster on it.", { range = 50, width = 10, power = 1.3 } },
	{ "sea_of_blades", "Sea of Blades", "R", "storm", "Swords of light turn in the air over the area and fall again and again.", { radius = 24 } },
	{ "blade_prison", "Blade Lattice Prison", "R", "bind", "Standing blades close round a monster. It cannot move.", { stun = 3 } },
	{ "every_blade_bows", "Every Blade Bows", "T", "aura", "Every weapon near you leans your way. Your whole team cuts deeper.", { allies = true, radius = 40, duration = 14, buffMul = 1.3 } },
	{ "horizon_draw", "Draw to the Horizon", "E", "needle", "A cut so long and thin it reaches the end of the street.", { range = 160, width = 2.4, power = 1.2 } },
	{ "thousand_edge_verdict", "Thousand-Edge Verdict", "G", "cataclysm", "A thousand lines of light mark the district. Then every one of them is a blade.", { power = 1 } },
	{ "court_of_swords", "Court of Floating Swords", "G", "legion", "Six great swords of mana rise and fight on their own.", { army = 6, construct = { style = "knight", speed = 22, reach = 9 }, duration = 18 } },
})
reign("iron_breaker", {
	{ "ringing_blow", "Ringing Blow", "Q", "strike", "Three blows that ring like a bell the size of a house.", { hits = 3, power = 1.5, stun = 0.4 } },
	{ "meteor_shoulder", "Meteor Shoulder", "E", "leap", "Jump the length of a street and land like a falling star.", { range = 50, radius = 18, power = 1.3 } },
	{ "forge_quake", "Forge Quake", "R", "shockwave", "Stamp, and the whole block jumps.", { radius = 30, stun = 1, element = "earth" } },
	{ "forge_chains", "Chains of the Forge", "R", "bind", "Red-hot chains climb out of the ground and hold it.", { stun = 2.6, element = "fire" } },
	{ "unbending", "Unbending", "T", "ward", "For ten long seconds, nothing dents you.", { duration = 10, guardMul = 1.3 } },
	{ "anvil_wall", "Wall of Anvils", "E", "wall", "A wall of black iron slams up across the street.", { duration = 10, power = 1.2 } },
	{ "world_on_the_anvil", "The World on the Anvil", "G", "cataclysm", "The district glows like metal in the forge. Then the hammer falls.", { element = "earth", stun = 2, power = 1 } },
	{ "mountain_hammer", "Hammer of the Peaks", "G", "meteor", "A hammer of mana as big as a church comes down.", { radius = 30, power = 1.3, stun = 1.5 } },
})
reign("wildheart", {
	{ "crown_claw", "Crown Claw", "Q", "strike", "Five tearing blows with claws of mana.", { hits = 5, power = 1.4 } },
	{ "herd_charge", "Charge of the Herd", "E", "wave", "A herd of mana beasts thunders down the street ahead of you.", { range = 90, width = 14, knock = 50, power = 1.2 } },
	{ "great_pack", "Pack of the Roaring Wilds", "R", "legion", "Five wolves of mana run the area down.", { army = 5, construct = { style = "wolfpack", speed = 26, reach = 8 } } },
	{ "street_roar", "Roar That Empties Streets", "R", "shockwave", "A roar that stops every monster in the block.", { radius = 34, stun = 1.4 } },
	{ "heart_of_wilds", "Heart of the Wilds", "T", "haste", "Your whole team runs like a pack.", { allies = true, radius = 40, duration = 14 } },
	{ "sky_pounce", "Sky Pounce", "E", "leap", "A pounce from three rooftops away.", { range = 50, radius = 16, power = 1.3, stun = 1 } },
	{ "rampage", "Rampage of the Wilds", "G", "cataclysm", "Every beast of mana you have ever called runs through the district at once.", { knock = 50, power = 1 } },
	{ "titan_beast", "Titan of the Wilds", "G", "construct", "A great beast of mana as tall as a house fights beside you.", { construct = { style = "titan", speed = 22, reach = 12 }, duration = 20 } },
})

-- ══ MAGE ═════════════════════════════════════════════════════════════════════
reign("arcanist", {
	{ "annulment_line", "Line of Annulment", "Q", "needle", "A beam thinner than a thread. It goes through armor, walls and barriers alike.", { range = 150, power = 1.4 } },
	{ "page_turn", "Page Turn", "E", "blink", "Turn the page and you're somewhere else.", { range = 50, radius = 12, power = 1.1 } },
	{ "hundred_lines", "Hundred-Line Volley", "R", "barrage", "Circles open in rows behind you, and beam after beam falls in layers.", { count = 24, range = 100, power = 1.1 } },
	{ "sealing_script", "Sealing Script", "R", "bind", "Lines of writing wrap a monster and lock it in place.", { stun = 3, weaken = true, duration = 8 } },
	{ "margin_of_light", "Margin of Light", "T", "dome", "A barrier of written light over the whole team. Nothing reads past it.", { radius = 30, duration = 10, guardMul = 1.3 } },
	{ "sky_thread", "Thread Through the Sky", "E", "piercer", "One shot, straight through every monster in a line as long as the city.", { range = 180, power = 1.3 } },
	{ "final_page", "The Final Page", "G", "cataclysm", "A rune as wide as the district is written on the sky. The page turns.", { power = 1 } },
	{ "starfall_index", "Starfall Index", "G", "barrage", "Forty circles across the sky, forty beams, one after another.", { count = 40, range = 120, arc = 1.1, power = 1.1 } },
})
reign("tempest_weaver", {
	{ "ninefold_spark", "Ninefold Spark", "Q", "chain", "One spark that jumps through nine monsters.", { chains = 9, power = 1.3 } },
	{ "bolt_road", "Bolt Road", "E", "dash", "Become the bolt and strike the length of the street.", { range = 60, stun = 0.6, power = 1.3 } },
	{ "nine_thunderheads", "Nine Thunderheads", "R", "storm", "Nine black clouds gather over the area and strike and strike.", { radius = 30 } },
	{ "static_prison", "Static Prison", "R", "bind", "A cage of lightning closes round a monster.", { stun = 2.5 } },
	{ "storm_crown", "Crown of Storms", "T", "aura", "Lightning crowns you. Every spell strikes harder.", { duration = 14, buffMul = 1.4 } },
	{ "lightning_rain", "Lightning Rain", "E", "barrage", "Eighteen bolts in layered rows.", { count = 18, power = 1.2 } },
	{ "sky_breaks", "When the Sky Breaks", "G", "cataclysm", "The sky over the district goes black, then white.", { stun = 1.5, power = 1 } },
	{ "ninth_spear", "Spear of the Ninth Storm", "G", "piercer", "A spear of lightning from the ninth storm, through everything in its line.", { range = 200, width = 4, power = 1.2 } },
})
reign("emberwright", {
	{ "crimson_needle", "Crimson Needle", "Q", "needle", "A thread of red fire that burns straight through.", { burn = 0.08, power = 1.3 } },
	{ "furnace_wings", "Furnace Wings", "E", "leap", "Wings of fire carry you over the rooftops and set the landing ablaze.", { range = 50, radius = 18, burn = 0.08 } },
	{ "sky_forge", "Forge in the Sky", "R", "storm", "A storm of falling fire over the area.", { radius = 26, burn = 0.1 } },
	{ "bars_of_fire", "Bars of Fire", "R", "bind", "A cage of red-hot bars drops round a monster.", { stun = 2.2, burn = 0.1 } },
	{ "forge_heart", "Forge Heart Ablaze", "T", "aura", "Your heart runs hot as a forge. Every spell burns twice.", { duration = 14, buffMul = 1.4 } },
	{ "molten_lines", "Lines of Molten Light", "E", "barrage", "Sixteen lines of molten light, row on row.", { count = 16, burn = 0.06 } },
	{ "furnace_opens", "The Crimson Furnace Opens", "G", "cataclysm", "The whole district glows red. Then it all catches at once.", { burn = 0.14, power = 1 } },
	{ "second_sun", "A Second Sun", "G", "meteor", "Forge a sun and drop it.", { radius = 34, burn = 0.12, power = 1.3 } },
})
reign("gravecaller", {
	{ "lantern_swing", "Lantern Swing", "Q", "slash", "Swing the lantern. Its light burns, and yours strike along with it.", { range = 18, power = 1.35 } },
	{ "sextons_road", "The Sexton's Road", "E", "blink", "Down into the ground, and up again in the middle of them with everyone you raised.", { range = 50, radius = 13, power = 1.1 } },
	{ "procession", "The Procession", "R", "wave", "Two rows of your dead walk where you point, over everything.", { range = 60, width = 10, power = 1.25 } },
	{ "knell", "Knell", "R", "nova", "A bell of bone rings for each candle. It rings from you, and from each one you raised.", { radius = 16, power = 1.3 } },
	{ "the_shroud", "The Shroud", "T", "ward", "Blows meant for you land on those you raised.", { duration = 9, guardMul = 1.3 } },
	{ "ghost_walk", "Walk the Rows", "E", "blink", "Walk out of the world, through walls of teeth and claws.", { range = 40, power = 1.2 } },
	{ "field_stands_up", "The Field Stands Up", "G", "cataclysm", "Every grave under the district opens at once.", { power = 1 } },
	{ "unburied_king", "The King Nobody Buried", "G", "construct", "A king of bones as tall as a house stands up behind you and strikes what you strike.", { power = 1.4 } },
})

-- ══ ASSASSIN ═════════════════════════════════════════════════════════════════
reign("phantom", {
	{ "soundless_cut", "Cut Without Sound", "Q", "strike", "Six cuts, and nobody heard any of them.", { hits = 6, power = 1.4 } },
	{ "through_the_veil", "Through the Veil", "E", "blink", "Step into the veil and out of it far away.", { range = 60, radius = 12, power = 1 } },
	{ "street_of_silence", "Street of Silence", "R", "field", "A whole street goes quiet. Monsters in it can't find you.", { radius = 22, weaken = true } },
	{ "veil_chains", "Chains of the Veil", "R", "bind", "Chains of quiet wrap a monster. It can't even scream.", { stun = 2.8 } },
	{ "unseen", "Unseen by All", "T", "ward", "You are almost not there at all.", { duration = 9, guardMul = 1.4 } },
	{ "unheard_steps", "Thousand Steps Unheard", "E", "dash", "A cut on every step, the length of the block.", { range = 60, width = 12, power = 1.3 } },
	{ "silent_night", "The Silent Night", "G", "cataclysm", "The district goes dark and still. When the light comes back, every monster in it has fallen.", { delay = 2.5, power = 1 } },
	{ "mark_of_ending", "Mark of Ending", "G", "smite", "One mark, one cut, and the biggest monster here is done.", { power = 1.5, expose = true, duration = 10, stun = 1.5 } },
})
reign("venom_dancer", {
	{ "thousandth_sting", "The Thousandth Sting", "Q", "barrage", "Ten stings in rows, each a different venom.", { count = 10, burn = 0.05 } },
	{ "viper_waltz", "Viper's Waltz", "E", "dash", "Dance through the crowd. Everything you pass wilts.", { range = 44, width = 10, burn = 0.08 } },
	{ "venom_garden", "Garden of a Thousand Venoms", "R", "field", "Poison flowers cover the area.", { radius = 24, burn = 0.1 } },
	{ "venom_coils", "Coils of Venom", "R", "bind", "Green coils wind up a monster and squeeze.", { stun = 2.4, burn = 0.08 } },
	{ "venom_blood", "Venom in the Blood", "T", "aura", "Every weapon on your team drips with venom.", { allies = true, radius = 40, duration = 14 } },
	{ "green_needle", "Green Needle", "E", "needle", "A thin green line that rots what it touches.", { range = 120, burn = 0.08 } },
	{ "withering_tide", "The Withering Tide", "G", "cataclysm", "Green mist pours over the district. Nothing in it stands for long.", { burn = 0.16, weaken = true, power = 1 } },
	{ "serpent_host", "Wardens of Green Mana", "G", "legion", "Five guardians of green mana poison all they strike.", { army = 5, construct = { style = "warden", speed = 18, reach = 8 }, burn = 0.06 } },
})
reign("rimeblade", {
	{ "rime_reaper_cut", "Rime Reaper's Cut", "Q", "slash", "A cut so cold the air cracks.", { power = 1.4, stun = 0.6 } },
	{ "winter_road", "The Winter Road", "E", "dash", "The street freezes behind you as you cross it.", { range = 60, stun = 1, power = 1.2 } },
	{ "white_out", "White-Out", "R", "storm", "A storm of snow so thick nothing can see.", { radius = 28, slow = 0.4, slowFor = 4 } },
	{ "ice_coffin", "Ice Coffin", "R", "bind", "Ice grows round a monster and closes over its head.", { stun = 3 } },
	{ "winter_mantle", "Mantle of Winter", "T", "dome", "A dome of hard ice over the team.", { radius = 28, duration = 10 } },
	{ "hundred_icicles", "Hundred Icicles", "E", "barrage", "Rows of icicles fly out like arrows.", { count = 16, slow = 0.6, slowFor = 2 } },
	{ "long_pale_winter", "The Long Pale Winter", "G", "cataclysm", "A white ring runs round the district. Everything inside freezes solid.", { stun = 2.5, power = 1 } },
	{ "glacier_fall", "Glacier Fall", "G", "meteor", "Drop a glacier on them.", { radius = 32, power = 1.3, stun = 1.5 } },
})

-- ══ TANKER ═══════════════════════════════════════════════════════════════════
reign("sentinel", {
	{ "mountain_fist", "Fist of the Mountain", "Q", "smite", "A fist of stone as big as a car comes up under them.", { radius = 9, launch = true, power = 1.3 } },
	{ "rising_cliff", "Rising Cliff", "E", "eruption", "A cliff shoots up and throws them high.", { radius = 20, power = 1.2 } },
	{ "mountain_range", "Mountain Range", "R", "spikes", "A ridge of stone tears up the street.", { range = 80, width = 12, stun = 1 } },
	{ "stone_shackles", "Stone Shackles", "R", "bind", "Stone climbs a monster's legs and holds it.", { stun = 2.8 } },
	{ "stone_throne", "The Stone Throne", "T", "ward", "Sit the throne. Nothing moves you.", { duration = 12, guardMul = 1.4 } },
	{ "stone_host", "Stone Host", "E", "legion", "Four guardians of stone stand up out of the street.", { army = 4, construct = { style = "golem", speed = 14, reach = 9 } } },
	{ "throne_rises", "The Mountain Throne Rises", "G", "cataclysm", "The district shakes. Stone rises everywhere, then crashes down.", { element = "earth", stun = 2, power = 1 } },
	{ "living_mountain", "The Living Mountain", "G", "construct", "A guardian of stone as big as a building walks with you.", { construct = { style = "titan", speed = 16, reach = 12 }, duration = 20 } },
})
reign("bulwark", {
	{ "bastion_edge", "Edge of the Bastion", "Q", "slash", "A sweep of the great shield's edge.", { knock = 40, power = 1.3 } },
	{ "last_wall_charge", "Charge of the Last Wall", "E", "dash", "Charge with a wall of light in front of you.", { range = 44, width = 12, guards = true, duration = 3 } },
	{ "halo_wall", "Halo Wall", "R", "wall", "A ring of gold light around the whole front.", { duration = 12, power = 1.2 } },
	{ "chains_of_light", "Gold Chains of Judgment", "R", "bind", "Chains of gold light spiral up and hold it fast.", { stun = 2.6, expose = true, duration = 8 } },
	{ "last_bastion", "The Last Bastion", "T", "dome", "A gold dome over everyone you can see.", { radius = 40, duration = 12, guardMul = 1.3 } },
	{ "shield_host", "Host of Shields", "E", "legion", "Four sentinels of light stand guard beside you.", { army = 4, construct = { style = "sentinel", speed = 16, reach = 8 } } },
	{ "bastion_city", "A Bastion Over the City", "G", "cataclysm", "A gold shield as wide as the district comes down. Friends heal under it. Monsters break.", { heals = true, healMul = 0.6, power = 1 } },
	{ "judgement_wall", "Judgment of the Wall", "G", "shockwave", "Slam the shield down. Light floods the block.", { radius = 36, stun = 1.5, power = 1.3 } },
})
reign("tidewall", {
	{ "undertow_strike", "Undertow Strike", "Q", "cone", "A heavy rush of water that drags them close.", { pull = true, power = 1.3 } },
	{ "ride_the_deep", "Ride the Deep", "E", "dash", "Ride a wave the length of the street.", { range = 56, width = 12, knock = 40 } },
	{ "maelstrom", "The Maelstrom", "R", "storm", "A whirlpool of mana spins in the street.", { radius = 28 } },
	{ "water_prison", "Deepwater Prison", "R", "bind", "A ball of water closes round a monster.", { stun = 2.6 } },
	{ "tide_dome", "Dome of the Deep Tide", "T", "dome", "A half-dome of deep water over the team. Blows fade in it.", { radius = 32, duration = 12, heals = true, healMul = 0.5 } },
	{ "pressure_line", "Pressure Line", "E", "needle", "A jet of water so thin and hard it cuts stone.", { range = 140, power = 1.2 } },
	{ "the_flood", "The Flood", "G", "cataclysm", "A sea of mana rises over the district. Then the wave breaks.", { knock = 60, power = 1 } },
	{ "great_whale", "Whale of the Deep", "G", "construct", "A whale of water and mana swims through the air and through them.", { construct = { style = "titan", speed = 20, reach = 12 }, duration = 18 } },
})

-- ══ RANGER ═══════════════════════════════════════════════════════════════════
reign("marksman", {
	{ "arrow_past_sight", "Arrow Past Sight", "Q", "needle", "An arrow that flies further than anyone can see.", { range = 170, power = 1.3 } },
	{ "skyline_leap", "Skyline Leap Shot", "E", "dash", "Leap back off the rooftops, shooting as you go.", { back = true, range = 40, power = 1.3 } },
	{ "rain_past_horizon", "Rain From Past the Horizon", "R", "rain", "Arrows fall from somewhere nobody can see.", { radius = 26 } },
	{ "pinning_volley", "Pinning Volley", "R", "bind", "A ring of arrows pins a monster where it stands.", { stun = 2.4, range = 120 } },
	{ "horizon_eye", "Eye of the Far Horizon", "T", "aura", "You see the whole district. Every arrow finds its mark.", { duration = 14, buffMul = 1.4 } },
	{ "hundred_arrow_line", "Hundred-Arrow Line", "E", "barrage", "Twenty arrows in perfect rows.", { count = 20 } },
	{ "arrows_over_city", "Arrows Over the City", "G", "cataclysm", "Shoot once into the sky. The district goes dark with arrows.", { power = 1 } },
	{ "the_last_arrow", "The Last Arrow", "G", "piercer", "One arrow, through every monster in a line from here to the river.", { range = 220, width = 3, power = 1.2 } },
})
reign("pathfinder", {
	{ "wind_blade", "Blade of Wind", "Q", "wave", "A blade of wind that cuts down the street.", { range = 70, power = 1.3 } },
	{ "sky_walk", "Sky Walk", "E", "blink", "Walk on the wind to anywhere you can see.", { range = 70, radius = 10 } },
	{ "sky_spiral", "Sky Spiral", "R", "storm", "A great spiral of wind and arrows.", { radius = 26 } },
	{ "wind_bonds", "Bonds of Wind", "R", "bind", "Ropes of wind tie a monster down.", { stun = 2.2 } },
	{ "endless_tailwind", "The Endless Tailwind", "T", "haste", "Your whole team runs on the wind.", { allies = true, radius = 44, duration = 16 } },
	{ "gale_lances", "Gale Lances", "E", "barrage", "Fourteen lances of wind in rows.", { count = 14, knock = 20 } },
	{ "sky_comes_down", "The Sky Comes Down", "G", "cataclysm", "All the wind over the district drops at once.", { knock = 70, power = 1 } },
	{ "great_wind_hawk", "Great Hawk of the Sky", "G", "construct", "A hawk of wind with wings as wide as the street.", { construct = { style = "hawk", speed = 34, reach = 12 }, duration = 18 } },
})
reign("beastcaller", {
	{ "vanguard_call", "Vanguard Call", "Q", "legion", "Three knights of mana step out in front of you.", { army = 3, construct = { style = "knight", speed = 20, reach = 8 }, duration = 10 } },
	{ "host_charge", "Charge of the Host", "E", "wave", "The whole host charges down the street.", { range = 80, width = 16, knock = 50, power = 1.2 } },
	{ "host_horn", "The Great Horn", "R", "legion", "Blow the great horn. Six warriors of mana march out.", { army = 6, construct = { style = "horde", speed = 20, reach = 8 } } },
	{ "shield_line", "Line of Mana Shields", "R", "legion", "Four sentinels of mana lock shields in front of you.", { army = 4, construct = { style = "sentinel", speed = 16, reach = 8 } } },
	{ "royal_mount", "The Royal Mount", "T", "haste", "A great stag of mana to ride, crowned in light. Much faster on its back.", { mount = "royal_stag", duration = 120 } },
	{ "hawk_host", "Host of Hawks", "E", "legion", "Five hawks of mana dive from the sky.", { army = 5, construct = { style = "hawk", speed = 32, reach = 9 }, duration = 10 } },
	{ "marching_host", "The Marching Host", "G", "legion", "Ten knights and beasts of mana march with you, and the host grows as you do.", { army = 10, construct = { style = "horde", speed = 22, reach = 9 }, duration = 24 } },
	{ "every_banner", "Every Banner Raised", "G", "cataclysm", "Banners rise all over the district. Then the whole host charges at once.", { knock = 50, power = 1 } },
})

-- ══ HEALER ═══════════════════════════════════════════════════════════════════
reign("lifebinder", {
	{ "thorned_bloom", "Thorned Bloom", "Q", "projectile", "A seed that bursts into a thicket of thorns and flowers.", { splash = 10, heals = true, healMul = 0.4 } },
	{ "petal_road", "Road of Petals", "E", "dash", "Run on petals. Friends you pass are healed.", { range = 44, heals = true, healMul = 0.6 } },
	{ "evergreen_grove", "The Evergreen Grove", "R", "field", "A grove grows in a breath. Friends heal in it, monsters choke.", { radius = 24, heals = true, healMul = 0.6 } },
	{ "root_prison", "Root Prison", "R", "bind", "Roots as thick as trees hold a monster down.", { stun = 2.8, element = "earth" } },
	{ "bloom_unending", "Bloom Unending", "T", "renew", "Healing that keeps flowering for a long time.", { radius = 40, duration = 16 } },
	{ "spring_guardian", "Guardian of Spring", "E", "construct", "A guardian of the grove that fights and heals.", { construct = { style = "warden", speed = 14, reach = 9 }, duration = 16, heals = true, healMul = 0.6 } },
	{ "city_in_bloom", "The City in Bloom", "G", "cataclysm", "The whole district blooms. Friends heal and monsters are held in vines.", { heals = true, healMul = 1, stun = 2, power = 0.9 } },
	{ "breath_of_spring", "Breath of Spring", "G", "cleanse", "Everyone near stands up and breathes again.", { radius = 50, revive = true, healMul = 1.6 } },
})
reign("exorcist", {
	{ "first_light", "Ray of First Light", "Q", "needle", "A thin ray of the first light of day.", { range = 140, power = 1.3 } },
	{ "light_step", "Step of Light", "E", "blink", "Step through light and heal those you land by.", { range = 50, radius = 12, heals = true, healMul = 0.5 } },
	{ "sunlight_barrage", "Sunlight Barrage", "R", "barrage", "Rows of sunlight beams, one after another.", { count = 18, power = 1.1 } },
	{ "chains_of_dawn", "Chains of Dawn", "R", "bind", "Chains of morning light spiral up round a monster.", { stun = 3, expose = true, duration = 8 } },
	{ "halo_of_morning", "Halo of Morning", "T", "dome", "A dome of morning light. Friends heal under it.", { radius = 34, duration = 12, heals = true, healMul = 0.6 } },
	{ "pillar_of_morning", "Pillar of Morning", "E", "pillar", "A pillar of light as wide as a house.", { radius = 16, power = 1.3 } },
	{ "sun_over_city", "The Sun Over the City", "G", "cataclysm", "A second sun rises over the district. Friends heal. Monsters burn.", { heals = true, healMul = 0.6, power = 1 } },
	{ "lances_of_noon", "Lances of Noon", "G", "barrage", "Thirty lances of light fall in rings.", { count = 30, range = 110, arc = 1.1, power = 1.1 } },
})
reign("choirwarden", {
	{ "stone_breaking_note", "Note That Breaks Stone", "Q", "projectile", "One note, and the stone it hits cracks.", { splash = 10, power = 1.3 } },
	{ "song_step", "Step on the Song", "E", "blink", "Land where your song does.", { range = 50, radius = 12, power = 1 } },
	{ "rising_chorus", "Rising Chorus", "R", "shockwave", "The chorus rises and throws everything back.", { radius = 30, stun = 1, knock = 40 } },
	{ "silencing_chord", "Silencing Chord", "R", "bind", "A chord that holds a monster still.", { stun = 2.6, weaken = true, duration = 8 } },
	{ "song_of_heroes", "Song of Heroes", "T", "aura", "Every Hunter who hears it fights like an S-rank.", { allies = true, radius = 60, duration = 16, buffMul = 1.5 } },
	{ "echoing_round", "Echoing Round", "E", "chain", "A note that rings through ten monsters.", { chains = 10 } },
	{ "choir_over_city", "The Choir Over the City", "G", "cataclysm", "The choir sings over the whole district. On the last note, every monster falls.", { stun = 2, power = 1 } },
	{ "hymn_of_return", "Hymn of Return", "G", "cleanse", "A song that brings everyone back to their feet.", { radius = 50, revive = true, healMul = 1.5 } },
})

-- ══ TWO MORE FOR EVERY MONARCH ═══════════════════════════════════════════════
-- (the owner: "sub class skill trees and much more") the SSS+ upgrade gives ten moves now.
local function also(subId: string, rows: { any })
	local s = Sub.byId[subId]
	assert(s and s.monarch, "no subclass Monarch " .. subId)
	local out = {}
	for _, r in rows do
		local ex = table.clone(r[6] or {})
		ex.upTier = 3
		table.insert(out, { "mo_" .. s.monarch.id .. "_" .. r[1], r[2], r[3], 6, r[4], r[5], ex })
	end
	table.insert(sets, { base = { class = s.class, group = "asc_" .. s.monarch.id, subclass = subId, subName = s.name, ascendant = s.monarch.id, element = s.element }, rows = out })
end
also("blade_master", {
	{ "crowned_parry", "Crowned Parry", "T", "ward", "No blade may touch its Monarch.", { duration = 9, guardMul = 1.35 } },
	{ "falling_crescents", "Falling Crescents", "Q", "barrage", "Twelve crescents of light, each finding its own foe.", { count = 12, power = 1.3 } },
})
also("iron_breaker", {
	{ "unbending_hide", "Unbending Hide", "T", "ward", "Struck steel does not bend. Neither do you.", { duration = 9, guardMul = 1.4 } },
	{ "anvil_chorus", "Anvil Chorus", "R", "shockwave", "Three stamps, three rings of force, each wider.", { radius = 26, stun = 1, power = 1.35 } },
})
also("wildheart", {
	{ "roaring_hide", "Roaring Hide", "T", "haste", "The wild runs in your legs. Nothing keeps up.", { duration = 10, guards = true } },
	{ "tooth_and_storm", "Claw and Storm", "Q", "strike", "Fourteen tearing blows in a blur.", { hits = 14, power = 1.3 } },
})
also("arcanist", {
	{ "closed_book", "The Closed Book", "T", "dome", "Shut the book. Nothing written outside it can reach your team.", { duration = 9, guardMul = 1.35 } },
	{ "falling_script", "Falling Script", "Q", "barrage", "Sixteen lines of script fall as beams.", { count = 16, power = 1.25 } },
})
also("tempest_weaver", {
	{ "ninth_cloak", "The Ninth Cloak", "T", "ward", "The ninth storm wraps round you.", { duration = 9, guardMul = 1.35 } },
	{ "storm_road", "The Storm Road", "E", "dash", "Ride a bolt the whole length of the street.", { range = 60, width = 8, stun = 0.8, power = 1.3 } },
})
also("emberwright", {
	{ "furnace_door", "The Furnace Door", "T", "dome", "A door of white heat shuts in front of your team.", { duration = 9, guardMul = 1.3 } },
	{ "crimson_rain", "Crimson Rain", "R", "rain", "Fire falls like rain and keeps burning.", { radius = 22, burn = 0.12, power = 1.35 } },
})
also("gravecaller", {
	{ "will_o_wisp", "Wisp", "Q", "projectile", "A green light that flies where you look, and grows.", { power = 1.3 } },
	{ "vow_of_dust", "Vow of Dust", "T", "ward", "Stand on your own grave. While you do, nobody can put you in it.", { duration = 8, guardMul = 1.3 } },
})
also("phantom", {
	{ "silent_cloak", "The Silent Cloak", "T", "haste", "Unseen, unheard, untouched.", { duration = 10, guards = true } },
	{ "curtain_fall", "Curtain Fall", "R", "nova", "The veil drops on everything near you at once.", { radius = 22, stun = 1.2, power = 1.35 } },
})
also("venom_dancer", {
	{ "thousand_cures", "A Thousand Cures", "T", "renew", "For every venom you carry its cure. Your team mends.", { radius = 26, duration = 9 } },
	{ "wilting_line", "The Wilting Line", "Q", "piercer", "A dart that wilts everything it passes.", { power = 1.5, burn = 0.12 } },
})
also("rimeblade", {
	{ "pale_mantle", "The Pale Mantle", "T", "ward", "Winter itself is your coat.", { duration = 9, guardMul = 1.35 } },
	{ "glass_street", "The Glass Street", "E", "dash", "The whole street turns to ice under your feet as you pass.", { range = 60, width = 9, slow = 0.5, slowFor = 3, power = 1.3 } },
})
also("sentinel", {
	{ "throne_guard", "Throne Guard", "T", "dome", "Cliffs rise round your team and stand.", { radius = 30, duration = 10, guardMul = 1.4 } },
	{ "mountain_road", "The Mountain Road", "E", "wave", "A ridge of rock runs down the street and throws them aside.", { range = 70, width = 10, knock = 60, power = 1.3 } },
})
also("bulwark", {
	{ "bastion_oath", "Bastion Oath", "T", "aura", "While you stand, your whole team hits far harder.", { allies = true, radius = 40, duration = 14, buffMul = 1.3 } },
	{ "gate_breaker", "Gate of Morning", "R", "wall", "A gate of light shuts across the street and burns what touches it.", { radius = 20, duration = 10, power = 1.3 } },
})
also("tidewall", {
	{ "deep_calm", "The Deep Calm", "T", "renew", "Still water, far down. Your team mends for a long time.", { radius = 30, duration = 12 } },
	{ "undersea_pull", "The Undersea Pull", "R", "implode", "The tide drags a whole crowd to one spot.", { radius = 24, power = 1.4, stun = 1 } },
})
also("marksman", {
	{ "far_sight", "Far Sight", "T", "aura", "You see every weak spot in the district.", { duration = 14, buffMul = 1.4 } },
	{ "horizon_fan", "Fan of the Horizon", "R", "barrage", "Eighteen arrows from past the edge of sight.", { count = 18, power = 1.25, range = 110 } },
})
also("pathfinder", {
	{ "open_sky", "The Open Sky", "T", "haste", "The wind lifts you. Nothing on the ground is as fast.", { duration = 12, guards = true } },
	{ "falling_wind", "The Falling Wind", "R", "eruption", "The wind drops, then throws everything into the air.", { radius = 20, power = 1.35 } },
})
also("beastcaller", {
	{ "marching_wall", "The Marching Wall", "T", "dome", "A line of mana knights locks shields round your team.", { radius = 28, duration = 10, guardMul = 1.35 } },
	{ "vanguard_riders", "Vanguard Riders", "E", "wave", "Riders of mana charge the whole street.", { range = 70, width = 10, knock = 50, power = 1.3 } },
})
also("lifebinder", {
	{ "evergreen_heart", "Evergreen Heart", "T", "dome", "Leaves of light cover your team and mend them.", { radius = 28, duration = 10, heals = true, healMul = 0.5 } },
	{ "briar_sea", "Sea of Briars", "R", "field", "Briars of mana fill the area and hold what walks in.", { radius = 24, duration = 8, slow = 0.5, slowFor = 2, power = 1.3 } },
})
also("exorcist", {
	{ "morning_veil", "The Morning Veil", "T", "dome", "A veil of first light. Blows fade in it.", { radius = 28, duration = 10, guardMul = 1.35 } },
	{ "lances_of_day", "Lances of Day", "Q", "barrage", "Fourteen lances of daylight.", { count = 14, power = 1.3 } },
})
also("choirwarden", {
	{ "held_chord", "The Held Chord", "T", "dome", "One chord, held. Nothing gets through the sound.", { radius = 28, duration = 10, guardMul = 1.35 } },
	{ "ringing_street", "The Ringing Street", "R", "storm", "The street itself rings, and monsters shake apart.", { radius = 24, stun = 0.4, power = 1.35 } },
})

return { groups = groups, sets = sets }
