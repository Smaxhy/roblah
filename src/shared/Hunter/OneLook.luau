--[[
	ONE CHARACTER (BitLeveling): how the life's character is built, wherever it's drawn.

	The look you make in the NEW LIFE creator (or the WARDROBE) is the life's look (life.r6, kept
	the same as the profile's data.r6 by server/HunterLive). Everything that draws your character
	builds it from that look and these options, so it's the same figure everywhere:
	  - the city (server/HunterLive spawnCharacter: the Hunter you walk, and fight in)
	  - every menu's viewport (client/UI/RigView: the life screens, the creator, the cutscenes'
	    stage, the side panel) and the title's podium
	What it earned sits on top of the look: the rank's gear set and presence (opts.rank, .class),
	the weapon in hand at its stars with its enchants (and the element it glows in), the charm,
	and the wearables worn (their accessories). Before you awaken (rank 0) you're a civilian: no
	armour, no back piece, no aura, no weapon drawn.

		OneLook.opts(appearance, how?) -> opts for Hunter/R6Rig.build
		    appearance = { r6, rank, class, gear = { weapon, charm }, worn = { accessory ids },
		      crown = the Monarch whose outfit is worn over the look, or nil (Hunter/CrownSets) }
		      (Engine/Sim appearance; the server makes the same from the life)
		    how.portrait  head and shoulders: no weapon
		OneLook.key(opts) -> string   what makes two figures' extras the same
]]

local Accessories = require(script.Parent:WaitForChild("Accessories"))

local OneLook = {}

local Weapons: any = nil
local function weapons(): any
	if Weapons == nil then
		local ok, m = pcall(function()
			return require(script.Parent:WaitForChild("Weapons") :: any)
		end)
		Weapons = if ok then m else false
	end
	return Weapons or nil
end

function OneLook.opts(ap: any, how: any?): any
	how = how or {}
	ap = if type(ap) == "table" then ap else {}
	local rank = tonumber(ap.rank) or 0
	local out: any = {
		rank = rank,
		class = if type(ap.class) == "string" then ap.class else nil,
		civilian = rank <= 0,
		weapon = false,
		crown = if rank > 0 and type(ap.crown) == "string" then ap.crown else nil,
	}
	local gear = if type(ap.gear) == "table" then ap.gear else nil
	-- (the armour equipped shows on the body, over the look's clothes: Hunter/GarbSets WORN_ARMOR)
	if gear and type(gear.armor) == "string" and rank > 0 or gear and gear.armor == "gw_jacket" then
		out.armorGear = gear.armor
	end
	if gear and type(gear.feet) == "string" and rank > 0 then
		out.bootsGear = gear.feet
	end
	local W = weapons()
	if gear and W and not how.portrait then
		local ok, base, stars, shiny, list = pcall(W.parse, gear.weapon)
		if ok and base then
			out.weapon = { base = base, stars = stars, shiny = shiny, enchants = list }
			out.weaponKey = tostring(gear.weapon)
			local okE, el = pcall(W.elementOf, base)
			out.element = if okE and el ~= "none" then el else nil
		end
	end
	-- the charm, then what's worn, as many as the rig draws together (Accessories.fit)
	local list = {}
	local charm = gear and gear.charm
	charm = charm and Accessories.GEAR_LOOK[charm] or charm
	if type(charm) == "string" and Accessories.find(charm) then
		table.insert(list, charm)
	end
	if type(ap.worn) == "table" then
		for _, id in ap.worn do
			if type(id) == "string" and Accessories.find(id) and not table.find(list, id) then
				table.insert(list, id)
			end
		end
	end
	if #list > 0 then
		out.accessories = Accessories.fit(list, math.max(Accessories.MAX_WORN, #list), true) -- (everything worn shows)
	end
	return out
end

function OneLook.key(o: any): string
	return table.concat({
		tostring(o.rank),
		tostring(o.class),
		tostring(o.civilian),
		tostring(o.weaponKey),
		tostring(o.element),
		tostring(o.armorGear),
		tostring(o.bootsGear),
		tostring(o.crown),
		table.concat(o.accessories or {}, ","),
	}, "#")
end

return OneLook
