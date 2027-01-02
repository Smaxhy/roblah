--[[
	OUTFIT: what a look wears, put on its rig. Hunter/GarbSets has each option's recipe (its pieces and
	their colours); Hunter/Garb puts the modelled pieces on, each riding one limb, and builds their
	meshes on the client. Called by R6Rig.build, in this order:

		Outfit.dress(ctx, Looks)      -- the body, the top, the legs, the shoes; the Gear page's armour
		Outfit.gloves(ctx)  Outfit.armor(ctx, Looks)
		Outfit.extra(ctx, Looks)      -- glasses, masks, scarves, tags, caps (Looks.EXTRAS)
		Outfit.headwear(ctx)  Outfit.back(ctx)
		Outfit.startClient()          -- on each client, once

	Every option has a recipe (tests/one_body_check): there's no other way to dress anybody.
]]

local Garb = require(script.Parent:WaitForChild("Garb"))
local GarbSets = require(script.Parent:WaitForChild("GarbSets"))

local Outfit = {}

-- the body, the top, the legs and the shoes (and the Gear page's armour)
function Outfit.dress(ctx: any, Looks: any)
	local look = ctx.look
	local topDef = ctx.top
	local hwDef = Looks.find("HEADWEAR", look.headwear)
	local tier = ctx.tier or GarbSets.ARMOR_FLAGS[look.armor]
	if ctx.civilian then tier = nil end
	local set = tier or {}
	local gloved = look.gloves == "gauntlets" or look.gloves == "rune_gauntlets" or look.gloves == "claws" or look.gloves == "shade_claws" or look.gloves == "bracers" or look.gloves == "tor_bracers"
	local color = Looks.color("PALETTE", look.topColor)
	local top = GarbSets.top(topDef, {
		worn = ctx.wornArmor ~= nil,
		armoured = ctx.wornArmor ~= nil or ctx.armoured or (set.chest ~= nil and set.chest ~= "breast") or set.vest == true,
		noHood = hwDef ~= nil and hwDef.hidesHair == true and not ctx.civilian,
		bracers = set.bracers ~= nil or gloved, belt = set.belt ~= nil, color = color,
	})
	local bottom = GarbSets.bottom(ctx.bottom, { robed = topDef.robe ~= nil, low = GarbSets.LOW[look.shoes], tails = topDef.tails ~= nil or topDef.coatSkirt ~= nil or topDef.robe ~= nil })
	local shoes = GarbSets.shoes(look.shoes)
	if set.chest then
		ctx.chestZ = -0.78 -- (what's worn on the chest sits on the plate)
	end
	if topDef.robe then ctx.robe = if topDef.robe == "knee" then 1 else 2 end
	ctx.model:SetAttribute("Outfit", 4)
	ctx.garb = true
	ctx.body = Garb.body(look.build, look.figure)
	-- the figure: a shaped body under the clothes (the square limbs go unseen once its mesh is up)
	local skin = { main = ctx.skin }
	-- (a covered leg is the cloth's colour underneath: its top and its sole show in a stride)
	local d = ctx.bottom
	local bare = d.short or d.skirt == "pleat" or d.wraps or look.shoes == "sandals" or look.shoes == "geta"
	local leg = if bare then skin else { main = ctx.bottomCol:Lerp(Color3.new(0, 0, 0), 0.35) }
	Garb.put(ctx, ctx.parts.Torso, "body_torso", { main = ctx.skin, under = ctx.bottomCol:Lerp(Color3.new(0, 0, 0), 0.35) }, { body = true })
	for _, side in { "Left", "Right" } do
		Garb.put(ctx, ctx.parts[side .. " Arm"], "body_arm", skin, { body = true })
		Garb.put(ctx, ctx.parts[side .. " Leg"], "body_leg", leg, { body = true })
	end
	for _, limb in ctx.parts do
		if limb.Name ~= "Head" then
			limb:SetAttribute("Dressed", true)
		end
	end
	-- the armour equipped on the Gear page, over them (or in the top's place): it takes the place of
	-- the look's own armour, and of a glove, a cape or greaves it has its own of
	local worn = ctx.wornArmor
	if worn then
		local has = function(pattern: string): boolean
			for _, r in worn.pieces do
				if string.find(r[1], pattern) then return true end
			end
			return false
		end
		worn.arms = has("bracer") or has("fist") or has("_arm$")
		worn.cape = has("cape")
		ctx.model:SetAttribute("WornArmor", ctx.wornArmorId or true)
		ctx.chestZ = -0.78
		if worn.arms then
			-- (a sleeve's own bracer or cuff would come through it)
			local keep = {}
			for _, r in top do
				if r[1] ~= "w_cuff" and r[1] ~= "a_bracer_leather" and r[1] ~= "w_wraps_arm" and r[1] ~= "w_cuff_fur" then table.insert(keep, r) end
			end
			top = keep
		end
	end
	-- (a coat's epaulettes lie unseen under an armour's plates on both shoulders: they stay off)
	if topDef.epaulettes then
		local plates = if worn then worn.pieces elseif tier then GarbSets.armor(Looks.find("ARMOR", look.armor) or { id = "none" }) or {} else {}
		local both = false
		for _, r in plates do
			if r.side == nil and r[1] ~= "a_sh_leather" and (string.find(r[1], "_sh%d*$") or string.find(r[1], "^a_sh_")) then
				both = true
			end
		end
		if both then
			local keep = {}
			for _, r in top do
				if r[1] ~= "w_epaulettes" then table.insert(keep, r) end
			end
			top = keep
		end
	end
	ctx.topPieces = {}
	for _, q in top do ctx.topPieces[q[1]] = true end
	if not (worn and worn.top) then
		Garb.wear(ctx, top)
	end
	if worn then
		Garb.wear(ctx, worn.pieces)
	end
	Garb.wear(ctx, bottom)
	Garb.wear(ctx, shoes)
	-- (what the limbs show with no meshes at all)
	ctx.parts.Torso.Color = ctx.col
	for _, side in { "Left", "Right" } do
		if ctx.top.sleeves ~= "none" and ctx.top.sleeves ~= "short" then
			ctx.parts[side .. " Arm"].Color = ctx.col
		end
		ctx.parts[side .. " Leg"].Color = ctx.bottomCol
	end
end

function Outfit.gloves(ctx: any)
	if ctx.wornArmor and ctx.wornArmor.arms and string.find(ctx.look.gloves or "", "bracer") then
		return -- (the armour has its own)
	end
	Garb.wear(ctx, GarbSets.gloves(ctx.look.gloves or "none"))
end

function Outfit.armor(ctx: any, Looks: any)
	if not ctx.wornArmor then
		Garb.wear(ctx, GarbSets.armor(Looks.find("ARMOR", ctx.look.armor) or { id = "none" }, ctx.topPieces))
	end
end

-- glasses, masks, scarves, tags, caps (Looks.EXTRAS)
function Outfit.extra(ctx: any, Looks: any)
	local hw = Looks.find("HEADWEAR", ctx.look.headwear)
	if ctx.civilian and hw and hw.combat then hw = nil end
	local r, onChest = GarbSets.extra(ctx.look.extra or "none", hw)
	if not r then
		return
	end
	if onChest and ctx.chestZ then
		-- (over a breastplate: out on it)
		for i, e in r do
			local c = table.clone(e)
			c.shift = { 0, 0, math.min(0, ctx.chestZ + 0.60) }
			r[i] = c
		end
	end
	if ({ glasses = true, round_glasses = true, shades = true, monocle = true, visor = true })[ctx.look.extra] then
		-- (on the eyes: the dots are a little higher than the others)
		local y = if string.sub(ctx.look.eyeShape or "", 1, 3) == "dot" then 0.07 else -0.02
		for i, e in r do
			local c = table.clone(e)
			c.shift = { 0, y, 0 }
			r[i] = c
		end
	end
	Garb.wear(ctx, r)
end

-- how much wider than its model a circlet or a crown is on this haircut
function Outfit.bandWide(ctx: any): number
	-- (a tall cut with shaved sides needs no wider band)
	return math.clamp(1 + ((ctx.brow or 0.8) - 0.86) * 1.8, 1, if ctx.shaved then 1.1 else 1.32)
end

function Outfit.headwear(ctx: any)
	local r = GarbSets.headwear(ctx.look.headwear or "none")
	local halo = ctx.look.headwear == "halo" and r and Garb.info(r[1][1])
	if halo and ctx.hairTop then
		-- (up clear of the hair)
		local low = halo[1][8] - halo[1][11] / 2
		local up = table.clone((r :: any)[1])
		up.shift = { 0, math.max(0, ctx.hairTop + 0.10 - low), 0 }
		r = { up }
	end
	-- (a band or a crown sits ON the hair: wider round a great head of curls)
	local wide = if r and not halo and GarbSets.BAND[ctx.look.headwear] then Outfit.bandWide(ctx) else 1
	if wide > 1 then
		local out = {}
		for i, p in r :: any do
			local q = table.clone(p)
			q.scale = Vector3.new(wide, 1, wide)
			out[i] = q
		end
		r = out
	end
	if ctx.look.headwear == "sable_rings" and ctx.cut and ctx.cut ~= "hair_braid" then
		-- (the rings hold a long braid: on any other cut they'd hang in the air, so a gold tie does)
		r = { { "h_ribbon", { main = "gold~m" } } }
	end
	Garb.wear(ctx, r)
end

function Outfit.back(ctx: any)
	if ctx.wornArmor and ctx.wornArmor.cape and string.find(ctx.look.back or "", "cape") then
		return
	end
	Garb.wear(ctx, GarbSets.back(ctx.look.back or "none", ctx.look.headwear))
end

function Outfit.startClient()
	Garb.startClient()
end

return Outfit
