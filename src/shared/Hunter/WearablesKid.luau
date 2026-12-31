--[[
	WHAT A CHILDHOOD LEAVES YOU TO WEAR (BitLeveling, ORIGINAL items): data only, read by Hunter/Wearables (the pieces) and
	Hunter/Accessories (the looks). Small things, given by hand in the walked city by whoever was there with you when
	you were five, eight or eleven (Games/BitLeveling/ChildhoodLater), and at school later on (AfterSchool). Never dropped, never sold in a shop. Their
	numbers are small, on purpose: a Hunter wears one of these because of who gave it.

		PIECES   { id, name, slot (Wearables.KINDS), mix (Wearables.COST), desc, look }
		         look = { spot, kind, color, glow? }, a shape the rig already draws (Hunter/Accessories.KINDS) in a color
		         of its own; or the id of a look that is there already
]]

local Kid = {}

local RED, CARD, TIN, GARNET = { 214, 58, 58 }, { 214, 178, 122 }, { 176, 184, 196 }, { 140, 44, 60 }

Kid.PIECES = {
	-- ── at five, in the street: from your friend ──
	{ "wr_kid_tag_band", "The 'It' Band", "wrists", { "agi", "lck" }, "A red wristband. Whoever wears it is 'it'. You've been 'it' for years.", { spot = "wrist", kind = "wrap", color = RED } },
	{ "wr_kid_half_ball", "Half of a Very Good Ball", "waist", { "vit", "lck" }, "Half a ball, on a string. Somebody else has got the other half. They click when you stand close.", { spot = "hip", kind = "charm", color = { 238, 92, 70 } } },
	{ "wr_kid_lava_laces", "Lava Laces", "wrists", { "agi", "vit" }, "Two red shoelaces. Fireproof. They were tested with a kettle.", { spot = "wrist", kind = "bracelet", color = { 255, 112, 60 } } },
	{ "wr_kid_monster_tooth", "The Monster's Tooth", "neck", { "str", "cha" }, "It's cardboard. There are only two of them in the world, because there were only ever two monsters.", { spot = "neck", kind = "fang", color = CARD } },
	-- ── at eight, the day of the siren ──
	{ "wr_kid_siren_whistle", "The Whistle from That Day", "neck", { "vit", "agi" }, "It hung on a Hunter's coat on the day of the siren. Blow it, and somebody runs back for you.", { spot = "neck", kind = "token", color = TIN } },
	{ "wr_kid_bo_token", "Good for One Bowl", "neck", { "vit", "hp" }, "A brass token from Bo's noodle shop. You've paid with it nine times. He always gives it back.", { spot = "neck", kind = "coin", color = { 214, 164, 84 } } },
	{ "wr_kid_pip_ticket", "Ticket for the Number 12", "waist", { "agi", "lck" }, "FOR THE BUS THAT RAN, it says on the back, in crayon. It was you. You were the bus.", { spot = "hip", kind = "licence", color = { 250, 214, 110 } } },
	{ "wr_kid_long_gloves", "Mittens, Let Out Twice", "hands", { "vit", "regen" }, "They were begun on the night of the siren, for very small hands. You kept growing.", "acc_x_mittens" },
	{ "wr_kid_ryu_shawl", "Mrs. Ryu's Shawl", "back", { "lck", "agi" }, "It has run from five Gates now. It's a lucky shawl. Give it to somebody slow.", { spot = "shoulder", kind = "stole", color = GARNET } },
	{ "wr_kid_door_band", "Shelter Warden's Armband", "wrists", { "cha", "vit" }, "Whoever wears it says when the door shuts. Don't let anybody say it too soon.", { spot = "wrist", kind = "wrap", color = { 255, 150, 50 } } },
	-- ── at eleven, the race: from your rival ──
	{ "wr_kid_first_ribbon", "FIRST (One of Two)", "neck", { "cha", "agi" }, "It was a draw. So there are two of these, and nobody's allowed to say anything about it.", { spot = "chest", kind = "ribbon", color = { 74, 134, 232 } } },
	{ "wr_kid_lid_medal", "Medal Made of a Lid", "neck", { "agi", "cha" }, "It has your name on it, spelled wrong, on purpose. It must have taken hours.", { spot = "chest", kind = "medal", color = TIN } },
	{ "wr_kid_second_ribbon", "SECOND", "neck", { "lck", "cha" }, "'Second's good,' said the one who made it. 'There were only two of us.'", { spot = "chest", kind = "ribbon", color = { 226, 84, 90 } } },
	-- ── at school, between your first Gates (Games/BitLeveling/AfterSchool) ──
	{ "wr_kid_mouthpiece", "The Spare Bit of a Trumpet", "neck", { "regen", "cha" }, "If you breathe out hard it goes 'pip'. It has been washed.", { spot = "neck", kind = "fang", color = { 232, 188, 92 } } },
	{ "wr_kid_press_card", "PRESS", "waist", { "lck", "cha" }, "It has your name on it, and it's spelled right. Somebody checked.", { spot = "hip", kind = "licence", color = { 236, 240, 248 } } },
	{ "wr_kid_bag_tag", "Property of the Other One", "waist", { "str", "agi" }, "There are two of these. They come from a shop. There was no ink on anybody.", { spot = "hip", kind = "charm", color = { 86, 178, 120 } } },
	{ "wr_kid_ladle", "Order of the Ladle", "neck", { "vit", "hp" }, "There are two members. The other one is Mrs. Dot's cousin. She hums.", { spot = "chest", kind = "medal", color = { 92, 148, 236 } } },
}

Kid.BY = {} :: { [string]: any }
for _, p in Kid.PIECES do
	Kid.BY[p[1]] = p
end

return Kid
