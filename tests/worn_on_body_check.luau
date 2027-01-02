--!nocheck
--[[
	CLOTHES LIE ON EACH OTHER, AND WHAT'S WORN LIES ON THE CLOTHES: lune run tests/worn_on_body_check
	  1. no two layers at one height (Hunter/Garb LOWER, OVER): the skin under every top's shoulders and the
	     sleeve inside a wide one end lower than what's over them, or they flicker in each other as dark triangles
	  2. no garment is put on the same limb twice
	  3. every jewel, belt, bag, bracelet and strap (Hunter/GarbFit), over a T-shirt, a robe, a coat with a
	     mantle and a suit of armour, sits on what's there: not inside it, not out in the air
	The same on the meshes' own triangles, slower: tools/avatar/body_fit.py (skins, worn).
]]
local process = require("@lune/process")
process.env.LIFESIM_PACK = "BitLeveling"
local Lib = require("./pose_lib")
local Loader = require("./loader")
local shared = Lib.setup()
local Looks, R6Rig, GarbFit = Loader.require(shared.Hunter.Looks), Loader.require(shared.Hunter.R6Rig), Loader.require(shared.Hunter.GarbFit)
local Accessories = Loader.require(shared.Hunter.Accessories)
local fails = 0
local function check(ok: any, msg: string, list: { string }?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg)
	if not ok then
		fails += 1
		for i, l in list or {} do
			if i > 12 then break end
			print("        " .. l)
		end
	end
end
local OPTS = { npc = true, weapon = false }

local flicker, twice, n = {}, {}, 0
local function layers(label: string, look: any, opts: any?)
	local m = R6Rig.build(look, opts or OPTS)
	n += 1
	local tops: { [string]: { any } } = {}
	local seen: { [string]: boolean } = {}
	for _, p in m:GetChildren() do
		local g = p:IsA("BasePart") and p:GetAttribute("GarbMesh")
		local fit = g and p:FindFirstChild("Fit")
		if not fit or not fit.Part0 or fit.Part0.Name == "Head" then
			continue
		end
		local limb = fit.Part0.Name
		local c = p.CFrame.Position
		local k = string.format("%s %s %.2f %.2f %.2f", limb, g, c.X + 50, c.Y, c.Z + 50)
		if seen[k] then
			table.insert(twice, label .. ": " .. k)
		end
		seen[k] = true
		if p.Size.X > 0.7 and p.Size.Z > 0.7 and string.match(g, "%.main") then
			tops[limb] = tops[limb] or {}
			table.insert(tops[limb], { g, c.Y + p.Size.Y / 2 })
		end
	end
	for limb, l in tops do
		for _, a in l do
			if not (string.find(a[1], "^body_torso") or string.find(a[1], "^w_sleeve_under")) then
				continue
			end
			for _, b in l do
				if a ~= b and math.abs(a[2] - b[2]) < 0.006 then
					table.insert(flicker, string.format("%s, %s: %s and %s (%.4f)", label, limb, a[1], b[1], math.abs(a[2] - b[2])))
				end
			end
		end
	end
end
for _, o in Looks.TOPS do
	layers("top " .. o.id, Looks.with(Looks.DEFAULT, "top", o.id))
end
for _, o in Looks.ARMOR do
	layers("armor " .. o.id, Looks.with(Looks.with(Looks.DEFAULT, "top", "duster"), "armor", o.id))
end
check(#flicker == 0, n .. " tops and armors: no skin and no inner sleeve at the height of what's over it", flicker)
check(#twice == 0, "nothing is put on the same limb twice", twice)

local OVER = { { "a T-shirt", { top = "tee" } }, { "a robe", { top = "archmage", figure = "feminine", build = "slim" } }, { "a coat with a mantle", { top = "duster", build = "heavy" } }, { "a suit of armor", { top = "longsleeve", armor = "plate" } } }
local sunk, air, tried, done = {}, {}, 0, {}
local fit = GarbFit.fit
local ids = {}
local function add(id: string)
	local a = Accessories.find(id)
	local kind = a and a.spot .. tostring(a.kind or id)
	if a and not done[kind] and not a.wear then
		done[kind] = true
		table.insert(ids, a)
	end
end
for _, a in Accessories.list do
	add(a.id)
end
for _, p in Loader.require(shared.Hunter.BodyGear).list do
	add(p.look)
end
for name in Loader.require(shared.Hunter.WearablesGate).LOOKS do
	add("acc_" .. name)
end
for _, p in Loader.require(shared.Hunter.WearablesKid).PIECES do
	add("acc_" .. string.sub(p[1], 4))
end
for _, o in OVER do
	for _, a in ids do
		GarbFit.fit = function(ctx, limb, names, spot)
			local shift, scale = fit(ctx, limb, names, spot)
			-- (shoes over shoes: their toes stand out as they please)
			if (shift or scale) and spot ~= "ankle" then
				tried += 1
				local left = GarbFit.off(ctx, limb, names, spot, shift, scale)
				local line = string.format("%s over %s: %.2f", a.id, o[1], left or 0)
				if left and left > 0.14 then
					table.insert(sunk, line)
				elseif left and left < -0.14 then
					table.insert(air, line)
				end
			end
			return shift, scale
		end
		local look = table.clone(Looks.DEFAULT)
		for k, v in o[2] do
			look[k] = v
		end
		R6Rig.build(look, { npc = true, weapon = false, accessories = { a.id } })
	end
end
GarbFit.fit = fit
check(tried > 300, string.format("%d accessories on four outfits: %d places measured", #ids, tried))
check(#sunk == 0, "none is inside the clothes", sunk)
check(#air == 0, "none hangs in the air", air)
print(if fails == 0 then "worn on body: every check passed" else "worn on body: " .. fails .. " FAILED")
process.exit(if fails > 0 then 1 else 0)
