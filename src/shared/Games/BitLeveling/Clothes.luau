--[[
	CLOTHES, A PIECE AT A TIME (the life creator, client/UI/QuickStart): a top, bottoms and shoes,
	each with a colour of its own. Never a whole outfit in one tap (the user: "no presets").

		require(Clothes).install(pack)   -- adds the six categories to pack.cosmetics

	Engine/Avatar draws them (Avatar.PIECES) in place of the whole outfit, unless an
	organisation's uniform is on. Each piece's `wear` is what it puts on the figure, in Avatar's
	outfit words (shirt, pants, shoes, jacket, longcoat, skirt, boots...): a number is the piece's
	colour made lighter or darker (1 is the colour itself), a table a colour of its own.
	Everyday clothes only: armour, coats of office and a guild's colours come with a life.
]]

local Clothes = {}

local LIGHT = { 226, 222, 214 }
local DARK = { 46, 46, 54 }

-- one palette for every piece: the swatch rows
local PALETTE = {
	{ id = "black", name = "Black", color = { 34, 34, 40 } },
	{ id = "charcoal", name = "Charcoal", color = { 70, 72, 82 } },
	{ id = "grey", name = "Grey", color = { 132, 134, 142 } },
	{ id = "white", name = "White", color = { 232, 230, 224 } },
	{ id = "navy", name = "Navy", color = { 38, 50, 90 } },
	{ id = "blue", name = "Blue", color = { 64, 116, 200 } },
	{ id = "sky", name = "Sky", color = { 132, 186, 234 } },
	{ id = "teal", name = "Teal", color = { 48, 140, 140 } },
	{ id = "green", name = "Green", color = { 62, 132, 80 } },
	{ id = "olive", name = "Olive", color = { 104, 108, 66 } },
	{ id = "yellow", name = "Yellow", color = { 226, 190, 72 } },
	{ id = "orange", name = "Orange", color = { 220, 122, 52 } },
	{ id = "red", name = "Red", color = { 178, 50, 52 } },
	{ id = "pink", name = "Pink", color = { 228, 142, 172 } },
	{ id = "purple", name = "Purple", color = { 112, 72, 162 } },
	{ id = "brown", name = "Brown", color = { 112, 78, 52 } },
	{ id = "tan", name = "Tan", color = { 192, 162, 122 } },
}

Clothes.TOPS = {
	{ id = "tee", name = "T-shirt", wear = {} },
	{ id = "tidekeeper", name = "Beacon Keeper", wear = { shirt=DARK, longcoat=1, cuffs={244,181,74}, collar=.72, buttons={241,202,122}, scarf={43,186,171} } },
	{ id = "regatta", name = "Regatta Jacket", wear = { shirt=LIGHT, jacket=1, lapels=.63, cuffs=LIGHT, scarf={203,69,54} } },
	{ id = "glassdiver", name = "Reef Diver", wear = { vest=.64, collar=.54, cuffs={93,221,201}, belt=DARK } },
	{ id = "hoodie", name = "Hoodie", wear = { collar = 0.8 } },
	{ id = "track", name = "Track Top", wear = { collar = 1.3, cuffs = 1.3 } },
	{ id = "jacket", name = "Jacket", wear = { shirt = LIGHT, jacket = 1, lapels = 0.8 } },
	{ id = "vest", name = "Vest", wear = { shirt = LIGHT, vest = 1 } },
	{ id = "school", name = "School Top", wear = { collar = LIGHT, tie = { 160, 40, 40 }, buttons = { 200, 170, 90 } } },
	{ id = "apron", name = "Apron", wear = { shirt = LIGHT, apron = 1 } },
	{ id = "scarf", name = "Scarf", wear = { scarf = 1.25 } },
	{ id = "coat", name = "Long Coat", wear = { shirt = DARK, longcoat = 1, collar = 0.8, buttons = { 150, 150, 160 } } },
	{ id = "robe", name = "Robe", wear = { robe = 1, belt = 0.6 } },
}

Clothes.BOTTOMS = {
	{ id = "trousers", name = "Trousers", wear = {} },
	{ id="deckhand", name="Deckhand", wear={ stripe={247,192,99}, belt=DARK, kneepads=.75 } },
	{ id = "belted", name = "Belt", wear = { belt = { 44, 36, 32 } } },
	{ id = "track", name = "Track Pants", wear = { stripe = { 236, 236, 236 } } },
	{ id = "kneepads", name = "Knee Pads", wear = { kneepads = 0.65 } },
	{ id = "skirt", name = "Skirt", wear = { skirt = 1, pants = 0.45 } },
	{ id = "hakama", name = "Hakama", wear = { hakama = 1 } },
}

Clothes.SHOES = {
	{ id = "sneakers", name = "Sneakers", wear = {} },
	{ id = "boots", name = "Boots", wear = { boots = 1 } },
}

-- the categories, in the order the creator shows them (each piece, then its colours)
Clothes.ORDER = { "top", "topColor", "bottoms", "bottomsColor", "shoes", "shoesColor" }

local function copy(list)
	local out = {}
	for i, o in list do
		local c = table.clone(o)
		if c.wear then
			c.wear = table.clone(c.wear)
		end
		if c.color then
			c.color = table.clone(c.color)
		end
		out[i] = c
	end
	return out
end

function Clothes.install(pack)
	local cos = pack.cosmetics
	if type(cos) ~= "table" then
		return
	end
	cos.top = { name = "Top", options = copy(Clothes.TOPS) }
	cos.topColor = { name = "Top colour", options = copy(PALETTE) }
	cos.bottoms = { name = "Bottoms", options = copy(Clothes.BOTTOMS) }
	cos.bottomsColor = { name = "Bottoms colour", options = copy(PALETTE) }
	cos.shoes = { name = "Shoes", options = copy(Clothes.SHOES) }
	cos.shoesColor = { name = "Shoes colour", options = copy(PALETTE) }
	-- (after the whole outfits in the order: a creator that shows every category shows these too)
	if type(cos.order) == "table" and not table.find(cos.order, "top") then
		local at = (table.find(cos.order, "outfit") or #cos.order) + 1
		for i, category in Clothes.ORDER do
			table.insert(cos.order, at + i - 1, category)
		end
	end
end

return Clothes
