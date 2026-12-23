--[[
	THE PLAYER'S MODEL (BitLeveling): the gear tiers, the new pieces and their meshes, the rank's
	presence, the effects on a Hunter's body and the animation layered over Roblox's own, on
	@lune/roblox instances (real classes and property names):
		lune run tests/player_look_check
	  1. every class has a whole gear set at every rank, E to S: valid pieces, its own tier armour,
	     a set that builds, stays within the part budget, glows more from A, and grows from E to S
	  2. every new piece has a kit role, and every kit role of the player's has a mesh in the kit
	     (tools/blender/out/kit.json and kit_mesh.json); R6Rig's haircut boxes match the kit's
	  3. a dressed character in any gear set stays under 30k triangles
	  4. the sets resolve: "wear my class" and a look's gear = "rank" give the set of the rank, NPC
	     Hunters of a class and rank wear it, and old looks are unchanged
	  5. the rank shows: the aura grows from E to S in the class's colour, wisps from B, sparks at S,
	     eyes glowing from B; "plain", civilians and the unawakened show none
	  6. every effect plays, honours the 3D effects setting, and cleans up after itself
	  7. every weapon family has a stance and every weapon style a swing
	  8. the animation layer moves the joints, never touches Transform, and puts every joint back
	  9. what it wears: accessories in eight slots (head, face, neck, ears, wrists, hands, waist,
	     back) with stable ids; rings, hair jewels, pendants, belts, bracers, gloves, masks,
	     circlets, capes, mantles and back items; six at once; drawn round with no kit, kit meshes
	     with it
	 10. the draped garments (GarmentCode, the kit's ninth set): R6Rig.GARMENT matches the kit,
	     long robes, robe sleeves, knee coats, a robe's cloak and the hood-up cloak wear them with
	     the kit over parts that stand in for them, the hair goes under the hood, and a heavy robe
	     stays inside the triangle budget
	 11. no hands, the round head, no nose, no ears: no fist, hand, nose or ear part and no hand_*,
	     face_nose, body_head or ear mesh on any character (with the kit and without); the Head is
	     the classic round Roblox head (a SpecialMesh Head, never dressed); the face is Frames only
	     on three plates that sit on the head's curve, with its eyes and mouth for every
	     expression in three eye colours and glowing; every weapon is held at the bottom of the arm
	 12. what's worn on the head fits over every haircut, on the round head: R6Rig.HAIR_FIT is the
	     kit's sculpted cuts' shapes and R6Rig.PIECE_FIT its block hair pieces' meshes; for every
	     headwear, head and face extra and head, face and ear accessory over every sculpted cut (with
	     the kit: the hair as the kit's meshes draw it) and every block style (without), no hair
	     comes up through a lid (a hat's crown and brim, a cap, a veil, a tipped beret's top) or out of its sides above its
	     lower edge, bands round the head sit on the hair, pins, cups and earrings sit on it (an
	     earring or a hat's string is left unseen only under thick hair), headphone bands arc over it
	     (a headset's free end down by it), what rides on a moved piece moves with it, halos float
	     above it, helms and hoods show none; the brows show under every fringe, bare-headed or not;
	     glasses, masks and visors lie on the face's curve; the fur hat's flaps are round
	 13. catalog hair on the round head: the head is the classic head's size, its attachments where
	     the classic head has them; stand-ins made as catalog hair is (a Handle with its hair or hat
	     attachment: a SpecialMesh with its texture or not, a MeshPart with a SurfaceAppearance or its
	     own TextureID) sit where they were made to, keep their texture undyed, are tinted by a dye
	     (flattened only where nothing tints), give way to the block style under a lid and are scaled
	     once to a head of another size; the block hair styles: Roblox's own shapes only, at most 20
	     parts each, hidden under the kit's sculpted cut, off the eyes and mouth, a style for every
	     haircut and one of its own for each sculpted cut
]]
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local Loader = require("./loader")
local I = roblox.Instance

local failures = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and detail ~= nil and detail ~= "" then "\n        " .. tostring(detail) else ""))
	if not ok then
		failures += 1
	end
end
local function first(list: { string }, n: number?): string
	local out = {}
	for i = 1, math.min(#list, n or 6) do
		out[i] = list[i]
	end
	return table.concat(out, "; ") .. (if #list > (n or 6) then string.format(" (+%d more)", #list - (n or 6)) else "")
end

local workspace = I.new("Folder")
workspace.Name = "Workspace"
local byUser: { [number]: any } = {}
local players = { GetPlayerByUserId = function(_, id)
	return byUser[id]
end, GetPlayers = function()
	return {}
end }
Loader.globals = {
	Instance = I, Vector3 = roblox.Vector3, Vector2 = roblox.Vector2, CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum,
	UDim = roblox.UDim, UDim2 = roblox.UDim2, ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	workspace = workspace,
	game = { GetService = function(_, name)
		if name == "Players" then
			return players
		end
		return {}
	end },
}
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local client = Loader.preload(Loader.node("src/client", "Client", nil))
local Looks = Loader.require(shared.Hunter.Looks)
local R6Rig = Loader.require(shared.Hunter.R6Rig)
local WeaponModels = Loader.require(shared.Hunter.WeaponModels)
local MeshLibrary = Loader.require(shared.Hunter.MeshLibrary)
local Weapons = Loader.require(shared.Hunter.Weapons)
local Accessories = Loader.require(shared.Hunter.Accessories)
local PlayerFx = Loader.require(client.PlayerFx)
local PlayerAnim = Loader.require(client.PlayerAnim)

local BODY = { HumanoidRootPart = true, Torso = true, Head = true, ["Left Arm"] = true, ["Right Arm"] = true, ["Left Leg"] = true, ["Right Leg"] = true, FaceBit = true, BodyFill = true }
local function extraParts(model): number
	local n = 0
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and not BODY[d.Name] and string.sub(d.Name, 1, 4) ~= "Hair" and string.sub(d.Name, 1, 6) ~= "Weapon" and not d:GetAttribute("KitOnly") and not d:GetAttribute("BodyDetail") and not d:GetAttribute("OverlayExtra") then
			n += 1
		end
	end
	return n
end
local function glowing(model): number
	local n = 0
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Material == roblox.Enum.Material.Neon and d.Transparency < 0.9 and string.sub(d.Name, 1, 6) ~= "Weapon" then
			n += 1
		end
	end
	return n
end
local LETTERS = { "E", "D", "C", "B", "A", "S" }

-- ── 1. the gear tiers ──
do
	local bad, budget, glow, grow = {}, {}, {}, {}
	local count, worstShown, worstId = 0, 0, ""
	-- (each class's lines: Looks.GEAR_LINES; a set at every rank in each)
	for _, cls in Looks.CLASSES do
		for style = 1, #(Looks.GEAR_LINES[cls.id] or { 1 }) do
			local parts = {}
			for r = 1, 6 do
				local g = Looks.gearSet(cls.id, r, style)
				if not g or (g.style or 1) ~= style then
					table.insert(bad, cls.id .. " has no set at " .. LETTERS[r] .. " in line " .. style)
					continue
				end
				count += 1
				if g.rank ~= LETTERS[r] or g.cls ~= cls.id then
					table.insert(bad, g.id .. " is filed under the wrong class or rank")
				end
				for field, v in g.look do
					local list = Looks.FIELDS[field]
					if not list or not Looks.find(list, v) then
						table.insert(bad, g.id .. "." .. field .. " = " .. tostring(v) .. " isn't an option")
					end
				end
				for _, f in { "top", "bottom", "shoes", "armor", "weapon" } do
					if g.look[f] == nil then
						table.insert(bad, g.id .. " has no " .. f)
					end
				end
				local armor = Looks.find("ARMOR", g.look.armor)
				if not (armor and armor.set and armor.tier == r and armor.cls == cls.id) then
					table.insert(bad, g.id .. " doesn't wear its class's tier armour")
				end
				-- (from C up a helm, hood, circlet or something on the back; the top suits the class)
				if r >= 3 and (g.look.headwear or "none") == "none" and (g.look.back or "none") == "none" then
					table.insert(bad, g.id .. " has neither headwear nor a back piece")
				end
				if not Looks.suits(Looks.find("TOPS", g.look.top), cls.id) then
					table.insert(bad, g.id .. "'s top doesn't suit a " .. cls.id)
				end
				local ok, rig = pcall(R6Rig.build, Looks.applyPreset(Looks.DEFAULT, g.id), { rank = r, class = cls.id, weapon = false })
				if not ok then
					table.insert(bad, g.id .. " doesn't build: " .. tostring(rig))
					continue
				end
				local n = extraParts(rig)
				parts[r] = n
				-- (everything drawn with no kit: the body's rounded stand-ins, the face, the hair, the
				-- shapes each piece is drawn with)
				local shown = 0
				for _, d in rig:GetDescendants() do
					if d:IsA("BasePart") and d.Transparency < 0.99 and string.sub(d.Name, 1, 6) ~= "Weapon" then
						shown += 1
					end
				end
				if shown > worstShown then
					worstShown, worstId = shown, g.id
				end
				if shown > 160 then
					table.insert(budget, g.id .. " draws " .. shown .. " parts with no kit")
				end
				if n > 68 then
					table.insert(budget, g.id .. " " .. n)
				end
				local lit = glowing(rig)
				if r >= 5 and lit < 4 then
					table.insert(glow, g.id .. " has " .. lit .. " glowing pieces")
				end
			end
			if parts[1] and parts[6] and parts[6] < parts[1] + 12 then
				table.insert(grow, string.format("%s (line %d): E %d parts, S %d", cls.id, style, parts[1], parts[6]))
			end
		end
	end
	check(count == 108 and #bad == 0, string.format("every class has three lines of gear sets, a whole set at every rank, E to S (%d sets), that build", count), first(bad))
	-- (the outfit pass: richer outlines, a sash, an obi, a tabard, elbow plates, at most 68 pieces)
	check(#budget == 0, string.format("every gear set stays within 68 pieces over the body, and draws at most 160 parts with no kit (worst %s, %d)", worstId, worstShown), first(budget))
	check(#glow == 0, "A and S sets glow (rune inlays, a core, trims: four lit pieces or more)", first(glow))
	check(#grow == 0, "each class's gear grows from E to S (S has a dozen pieces more)", first(grow))
end

-- ── 2. every new piece has a kit role, and every role a mesh ──
local kitJson = if fs.isFile("tools/blender/out/kit.json") then serde.decode("json", fs.readFile("tools/blender/out/kit.json")) else nil
local meshJson = if fs.isFile("tools/blender/out/kit_mesh.json") then serde.decode("json", fs.readFile("tools/blender/out/kit_mesh.json")) else nil
local kit = I.new("Model")
kit.Name = MeshLibrary.KIT_NAME
for _, role in MeshLibrary.ROLES do
	local m = I.new("MeshPart")
	m.Name = role
	m.Parent = kit
end
do
	local missing = {}
	for _, role in MeshLibrary.PLAYER_ROLES do
		if not (kitJson and kitJson.roles[role] and kitJson.roles[role].tris > 0) then
			table.insert(missing, role .. " (kit.json)")
		end
		if not (meshJson and meshJson.roles[role] and #meshJson.roles[role].t > 0) then
			table.insert(missing, role .. " (kit_mesh.json)")
		end
	end
	check(#MeshLibrary.PLAYER_ROLES >= 50 and #missing == 0, string.format("every role of the player's model (%d) has a mesh in the kit", #MeshLibrary.PLAYER_ROLES), first(missing))
	-- the new options: every piece they make that asks for a mesh asks for one the kit has, and
	-- with the kit nothing is left a hard box
	local NEW = {
		TOPS = { "war_coat", "arming_coat", "wayfarer_coat", "shade_coat", "high_robe", "star_robe", "cleric_robe", "dawn_robe" },
		SHOES = { "shade_boots", "ranger_boots", "war_boots" },
		GLOVES = { "rune_gauntlets", "shade_claws", "ward_gloves" },
		HEADWEAR = { "crested_helm", "champion_helm", "war_crown", "great_helm", "bastion_helm", "aegis_helm", "peaked_hood", "shade_hood", "feather_hood", "pointed_hat", "ornate_circlet", "star_crown", "leaf_circlet", "mitre", "dawn_crown" },
		BACK = { "war_cape", "rune_cape", "star_cloak", "shade_shroud", "feather_cloak", "dawn_cape" },
	}
	local field = { TOPS = "top", SHOES = "shoes", GLOVES = "gloves", HEADWEAR = "headwear", BACK = "back" }
	local looks, absent = {}, {}
	for list, ids in NEW do
		for _, id in ids do
			if not Looks.find(list, id) then
				table.insert(absent, list .. "." .. id)
			end
			table.insert(looks, { label = id, look = { [field[list]] = id } })
		end
	end
	for _, a in Looks.ARMOR do
		if a.set then
			table.insert(looks, { label = a.id, look = { armor = a.id, gloves = "none" } })
		end
	end
	for _, h in Looks.HAIR do
		if h.kit then
			table.insert(looks, { label = tostring(h.id), look = { hair = h.id } })
		end
	end
	for _, b in Looks.BUILD do
		table.insert(looks, { label = "build " .. b.id, look = { build = b.id } })
	end
	for _, a in Accessories.list do
		if not a.wear then -- (every accessory drawn of its own; a wardrobe piece is a look option above)
			table.insert(looks, { label = a.id, look = { accessories = { a.id } } })
		end
	end
	-- (the draped garments: a long robe with its sleeves, a robe's cloak, a knee coat, a hood-up cloak)
	for _, g in { { top = "travel_robe" }, { top = "robe" }, { top = "arming_coat" }, { back = "hood_cloak" } } do
		table.insert(looks, { label = g.top or g.back, look = g })
	end
	local unknown, hard, styled = {}, {}, {}
	MeshLibrary.setKit(kit)
	for _, l in looks do
		local rig = R6Rig.build(l.look, { rank = 4, weapon = false })
		for _, p in rig:GetDescendants() do
			if p:IsA("BasePart") then
				local st = p:GetAttribute("MeshStyle")
				local asked = p:GetAttribute("MeshRole")
				if p:GetAttribute("KitOnly") and type(asked) == "string" then
					styled[asked] = true -- (a kit-only part's MeshRole: the hips, the garments)
				end
				if st ~= nil then
					styled[st] = true
					if not table.find(MeshLibrary.ROLES, st) then
						table.insert(unknown, l.label .. "/" .. p.Name .. " asks for " .. tostring(st))
					end
				end
				if not p:IsA("MeshPart") and p.Transparency < 0.95 and not BODY[p.Name] and string.sub(p.Name, 1, 6) ~= "Weapon" then
					local ball = p:IsA("Part") and (p :: any).Shape == roblox.Enum.PartType.Ball
					if not ball then
						table.insert(hard, l.label .. "/" .. p.Name)
					end
				end
			end
		end
	end
	MeshLibrary.setKit(nil)
	local unused = {}
	for _, role in MeshLibrary.PLAYER_ROLES do
		if not styled[role] then
			table.insert(unused, role)
		end
	end
	check(#absent == 0, "the new pieces are all options (8 coats and robes, 15 helms, hoods, circlets and hats, 6 capes, 3 gloves, 3 boots)", first(absent))
	check(#unknown == 0, string.format("every new piece's mesh is a kit role (%d looks)", #looks), first(unknown))
	check(#unused == 0, "every role of the player's model is worn by some piece", first(unused))
	check(#hard == 0, "with the kit, no new piece is left a hard box", first(hard))
	local hairs, boxes = 0, {}
	for _, h in Looks.HAIR do
		if h.kit then
			hairs += 1
			local b, k = R6Rig.HAIR[h.kit], kitJson and kitJson.r6.hair[h.kit]
			local near = b and k and math.abs(b.size.X - k.size[1]) < 0.002 and math.abs(b.size.Y - k.size[2]) < 0.002 and math.abs(b.size.Z - k.size[3]) < 0.002
				and math.abs(b.centre.Y - k.centre[2]) < 0.002 and math.abs(b.centre.Z - k.centre[3]) < 0.002
			if not near then
				table.insert(boxes, h.kit)
			end
		end
	end
	check(hairs >= 20 and #boxes == 0, string.format("%d sculpted haircuts, each placed with the box kit.py made it in (R6Rig.HAIR)", hairs), first(boxes))
end

-- ── 3. the triangle budget ──
do
	local tris = kitJson and kitJson.roles or {}
	local worst, worstId, over = 0, "", {}
	MeshLibrary.setKit(kit)
	for _, g in Looks.GEAR_SETS do
		local rig = R6Rig.build(Looks.applyPreset(Looks.DEFAULT, g.id), { rank = 6, class = g.cls, weapon = false })
		local t = 0
		for _, p in rig:GetDescendants() do
			if p:IsA("MeshPart") then
				local role = p:GetAttribute("KitRole")
				t += if type(role) == "string" and tris[role] then tris[role].tris else 0
			end
		end
		if t > worst then
			worst, worstId = t, g.id
		end
		if t > 30000 then
			table.insert(over, g.id .. " " .. t)
		end
	end
	MeshLibrary.setKit(nil)
	check(kitJson ~= nil and worst > 0 and #over == 0, string.format("every gear set, dressed by the kit, stays under 30k triangles (worst %s, %d)", worstId, worst), first(over))
end

-- ── 4. the sets resolve ──
do
	local bad = {}
	for _, cls in Looks.CLASSES do
		for r = 0, 6 do
			local id = Looks.classPreset(cls.id, r)
			local g = Looks.gearSet(cls.id, math.max(r, 1))
			if id ~= (g and g.id) then
				table.insert(bad, string.format("wear my class (%s, %d) gives %s", cls.id, r, tostring(id)))
			end
		end
		for r = 1, 6 do
			local g = Looks.gearSet(cls.id, r)
			-- a look that follows its rank wears the set of the rank, and keeps the face and the hair
			local mine = table.clone(Looks.DEFAULT)
			mine.gear, mine.skin, mine.hair, mine.top = "rank", "umber", "k_wolf", "tee"
			local rig = R6Rig.build(mine, { rank = r, class = cls.id, weapon = false })
			local wears = Looks.wearSet(mine, g)
			if wears.armor ~= g.look.armor or wears.skin ~= "umber" or wears.hair ~= "k_wolf" then
				table.insert(bad, g.id .. ": wearing the set lost who you are")
			end
			if not (rig:FindFirstChild("Cuirass") or rig:FindFirstChild("Pauldron") or rig:FindFirstChild("StrapA") or rig:FindFirstChild("Vest") or rig:FindFirstChild("Belt") or rig:FindFirstChild("MailShirt") or rig:FindFirstChild("Bracer")) then
				table.insert(bad, g.id .. ": a look with gear = rank shows none of the set's armour")
			end
			-- NPC Hunters of the class and the rank wear it
			local seed = r * 7 + #cls.id
			local look = Looks.random(function(a, b)
				seed = (seed * 48271) % 2147483647
				return a + seed % (b - a + 1)
			end, { class = cls.id, rank = r })
			local ofRank = false
			for _, any in Looks.gearSets(cls.id, r) do
				ofRank = ofRank or look.armor == any.look.armor
			end
			if not ofRank then
				table.insert(bad, "an NPC " .. cls.id .. " at " .. LETTERS[r] .. " wears " .. tostring(look.armor))
			end
		end
	end
	-- (an unawakened life, or no class: the look's own outfit)
	local own = table.clone(Looks.DEFAULT)
	own.gear = "rank"
	local plain = R6Rig.build(own, { rank = 0, class = "fighter", weapon = false })
	if plain:FindFirstChild("Pauldron") or plain:FindFirstChild("Cuirass") then
		table.insert(bad, "an unawakened life wears gear")
	end
	-- (old saves: no gear or presence field cleans to the defaults)
	local old = Looks.clean({ top = "hoodie", gloves = true })
	if old.gear ~= "none" or old.presence ~= "grow" or old.gloves ~= "gloves" then
		table.insert(bad, "an old save doesn't clean to gear none, presence grow")
	end
	check(#bad == 0, "the sets resolve: wear my class, gear that follows the rank, NPC Hunters, old saves", first(bad))
end

-- ── 5. the rank shows ──
do
	local bad = {}
	local function emitter(model, name)
		for _, d in model:GetDescendants() do
			if d:IsA("ParticleEmitter") and d.Name == name then
				return d
			end
		end
		return nil
	end
	local function glowFace(model)
		for _, bit in model:GetChildren() do
			if bit.Name == "FaceBit" and bit:GetAttribute("FaceKind") == "glow" then
				return true
			end
		end
		return false
	end
	for _, cls in Looks.CLASSES do
		local lastRate = 0
		for r = 1, 6 do
			local rig = R6Rig.build({ top = "tee" }, { rank = r, class = cls.id, weapon = false })
			local aura = emitter(rig, "RankAura")
			if not aura or aura.Rate <= lastRate then
				table.insert(bad, cls.id .. " " .. LETTERS[r] .. ": the aura doesn't grow")
			else
				lastRate = aura.Rate
			end
			if (emitter(rig, "RankWisps") ~= nil) ~= (r >= 4) then
				table.insert(bad, cls.id .. " " .. LETTERS[r] .. ": wisps " .. (if r >= 4 then "missing" else "too early"))
			end
			if (emitter(rig, "RankSparks") ~= nil) ~= (r >= 6) then
				table.insert(bad, cls.id .. " " .. LETTERS[r] .. ": sparks")
			end
			if glowFace(rig) ~= (r >= 4) then
				table.insert(bad, cls.id .. " " .. LETTERS[r] .. ": the eyes " .. (if r >= 4 then "don't glow" else "glow too early"))
			end
			if rig:GetAttribute("PresenceRank") ~= r or typeof(rig:GetAttribute("PresenceColor")) ~= "Color3" then
				table.insert(bad, cls.id .. " " .. LETTERS[r] .. ": no PresenceRank / PresenceColor for the client")
			end
		end
		-- (in the class's colour)
		local c = R6Rig.presence(cls.id, 6)
		local want = Looks.find("CLASSES", cls.id).color
		if math.abs(c.R * 255 - want[1]) > 2 or math.abs(c.G * 255 - want[2]) > 2 then
			table.insert(bad, cls.id .. "'s aura isn't its colour")
		end
	end
	local fire = R6Rig.presence("mage", 6, "fire")
	if fire == R6Rig.presence("mage", 6) then
		table.insert(bad, "the weapon's element doesn't tint the aura")
	end
	for _, case in { { { presence = "plain" }, { rank = 6, class = "fighter" }, "plain" }, { {}, { rank = 6, class = "fighter", civilian = true }, "a civilian" }, { {}, { rank = 0 }, "the unawakened" } } do
		local rig = R6Rig.build(case[1], case[2])
		if emitter(rig, "RankAura") or rig:GetAttribute("PresenceRank") then
			table.insert(bad, case[3] .. " shows a rank")
		end
	end
	check(#bad == 0, "the rank shows: the aura grows E to S in the class's colour, wisps from B, sparks at S, eyes from B; plain, civilians and the unawakened show none", first(bad))
end

-- ── 6. the effects ──
do
	local bad = {}
	local fxRoot = I.new("Folder")
	fxRoot.Parent = workspace
	PlayerFx.root = fxRoot
	local function hunter(rank: number?): Model
		local m = R6Rig.build({ top = "tee", armor = "plate" }, { rank = rank or 6, class = "mage", weapon = { base = "mana_staff", stars = 1 } })
		m.Parent = workspace
		return m
	end
	local function settle(seconds: number)
		for _ = 1, math.ceil(seconds * 30) do
			PlayerFx.step(1 / 30)
		end
	end
	PlayerFx.forceQuality = "full"
	local m = hunter()
	local played = {
		charge = PlayerFx.charge(m, nil, 0.5),
		runes = PlayerFx.runes(m),
		afterimage = PlayerFx.afterimage(m, nil, roblox.Vector3.new(0, 0, -1)) > 0,
		footstep = PlayerFx.footstep(m, "Left", false),
		splash = PlayerFx.footstep(m, "Right", true),
		flinch = PlayerFx.flinch(m),
		levelUp = PlayerFx.levelUp(m),
		awaken = PlayerFx.awaken(m),
		guard = PlayerFx.guard(m, true),
	}
	for name, ok in played do
		if not ok then
			table.insert(bad, name .. " didn't play")
		end
	end
	local busy = PlayerFx.counts()
	if busy.parts == 0 or busy.live == 0 or busy.ghosts == 0 or busy.highlights == 0 then
		table.insert(bad, "nothing was out while the effects played")
	end
	if busy.parts > 90 or busy.highlights > 4 then
		table.insert(bad, string.format("over the caps: %d parts, %d highlights", busy.parts, busy.highlights))
	end
	PlayerFx.guard(m, false)
	settle(3)
	local after = PlayerFx.counts()
	if after.live ~= 0 or after.parts ~= 0 or after.highlights ~= 0 or after.ghosts ~= 0 then
		table.insert(bad, string.format("left out after: %d effects, %d parts, %d highlights, %d ghosts", after.live, after.parts, after.highlights, after.ghosts))
	end
	-- the live messages: a cast, a move, a dodge, a hit, a level
	byUser[42] = { Character = m }
	PlayerFx.setLocal(m)
	for _, d in { { fx = "abilityCast", player = 42, cast = 0.4, element = "frost" }, { fx = "ability", player = 42, element = "frost" }, { fx = "windup", player = 42, time = 0.45 }, { fx = "dodge", player = 42, dir = { 1, 0, 0 } }, { fx = "hit", player = 42 }, { fx = "dmg", kind = "player", player = 42 }, { prog = { levelUp = 12 } } } do
		local ok, err = pcall(PlayerFx.on, d)
		if not ok then
			table.insert(bad, tostring(d.fx or "prog") .. ": " .. tostring(err))
		end
	end
	if PlayerFx.counts().live == 0 then
		table.insert(bad, "the live messages drew nothing")
	end
	settle(3)
	-- what a Hunter carries: trails at A and S, the guard while blocking, the aura by the setting
	PlayerFx.watch(m)
	m:SetAttribute("Blocking", true)
	settle(0.2)
	local s = PlayerFx.watched[m]
	if not (s and s.trails and #s.trails >= 1 and s.shimmer) then
		table.insert(bad, "an S-rank has no mana trails, or blocking no shimmer")
	end
	m:SetAttribute("Blocking", false)
	PlayerFx.forceQuality = "flat"
	settle(0.2)
	local auraOn = false
	for _, d in m:GetDescendants() do
		if d:IsA("ParticleEmitter") and d.Name == "RankAura" and d.Enabled then
			auraOn = true
		end
	end
	if auraOn then
		table.insert(bad, "3D effects Off leaves the rank's aura on")
	end
	if PlayerFx.charge(m) or PlayerFx.runes(m) or PlayerFx.afterimage(m) > 0 or PlayerFx.levelUp(m) then
		table.insert(bad, "3D effects Off still draws the effects")
	end
	PlayerFx.forceQuality = "lite"
	PlayerFx.runes(m)
	local lite = PlayerFx.counts().parts
	settle(3)
	PlayerFx.forceQuality = "full"
	PlayerFx.runes(m)
	local full = PlayerFx.counts().parts
	settle(3)
	if not (lite < full) then
		table.insert(bad, string.format("Lite draws no less than Full (%d, %d parts)", lite, full))
	end
	-- the rank rising: the awakening plays by itself
	local low = hunter(3)
	PlayerFx.watch(low)
	settle(0.1)
	low:SetAttribute("PresenceRank", 4)
	PlayerFx.step(1 / 30)
	if PlayerFx.counts().live == 0 then
		table.insert(bad, "a rank rising doesn't awaken")
	end
	settle(3)
	PlayerFx.forget(m)
	PlayerFx.forget(low)
	local final = PlayerFx.counts()
	if final.parts ~= 0 or final.highlights ~= 0 or final.live ~= 0 or final.watched ~= 0 then
		table.insert(bad, "something was left after forgetting the Hunters")
	end
	check(#bad == 0, "every effect plays (charge, runes, afterimages, dust, splashes, flinch, level-up, awakening, guard, trails, the low pulse), honours Full / Lite / Off, and cleans up", first(bad))
end

-- ── 7. stances and swings ──
do
	local bad = {}
	for _, kind in PlayerAnim.STANCE_KINDS do
		if not PlayerAnim.STANCES[kind] then
			table.insert(bad, "no stance for " .. kind)
		end
	end
	for fam, def in Weapons.FAMILIES do
		local kind = PlayerAnim.kindOf(fam)
		if not PlayerAnim.STANCES[kind] then
			table.insert(bad, fam .. " has no stance")
		end
		if not PlayerAnim.SWINGS[def.fx or "slash"] then
			table.insert(bad, fam .. "'s style " .. tostring(def.fx) .. " has no swing")
		end
	end
	if PlayerAnim.kindOf(nil) ~= "fists" then
		table.insert(bad, "unarmed isn't fists")
	end
	check(#bad == 0, string.format("every weapon family has a stance (%s) and every style a swing", table.concat(PlayerAnim.STANCE_KINDS, ", ")), first(bad))
end

-- ── 8. the animation layer ──
do
	local bad = {}
	local m = R6Rig.build({ top = "tee" }, { rank = 4, class = "fighter", weapon = { base = "crystal_longsword", stars = 1 } })
	m.Parent = workspace
	local base, transforms = {}, {}
	for _, d in m:GetDescendants() do
		if d:IsA("Motor6D") then
			base[d] = d.C0
			-- (as the Animator would: a pose of its own in each joint's Transform)
			local pose = roblox.CFrame.Angles(0.1, 0.2, 0.05)
			if pcall(function()
				d.Transform = pose
			end) then
				transforms[d] = pose
			end
		end
	end
	local t = PlayerAnim.attach(m)
	if not t then
		table.insert(bad, "an R6 rig can't be attached")
	else
		local function moved(): boolean
			for mo, c0 in base do
				if table.find(PlayerAnim.JOINTS, mo.Name) and (mo.C0.Position - c0.Position).Magnitude + (mo.C0.LookVector - c0.LookVector).Magnitude + (mo.C0.UpVector - c0.UpVector).Magnitude > 1e-3 then
					return true
				end
			end
			return false
		end
		local function run(seconds: number)
			for _ = 1, math.ceil(seconds * 30) do
				PlayerAnim.step(1 / 30)
			end
		end
		for kind, _ in PlayerAnim.STANCES do
			local p = PlayerAnim.blank()
			local ok = pcall(function()
				local c0 = PlayerAnim.toC0(p)
				assert(c0.RootJoint and c0["Left Hip"])
			end)
			if not ok then
				table.insert(bad, kind .. ": a pose doesn't turn into the joints")
			end
		end
		byUser[7] = { Character = m }
		local steps = {
			{ "a swing", function()
				PlayerAnim.on({ fx = "swing", player = 7, combo = 1 })
			end },
			{ "a backhand", function()
				PlayerAnim.on({ fx = "swing", player = 7, combo = 2 })
			end },
			{ "a heavy wind-up", function()
				PlayerAnim.on({ fx = "windup", player = 7, time = 0.45 })
			end },
			{ "a dodge roll", function()
				PlayerAnim.on({ fx = "dodge", player = 7, dir = { 0, 0, -1 } })
			end },
			{ "a recoil", function()
				PlayerAnim.on({ fx = "hit", player = 7 })
			end },
			{ "a victory", function()
				PlayerAnim.setLocal(m)
				PlayerAnim.on({ fx = "roomClear" })
			end },
			{ "a guard", function()
				m:SetAttribute("Blocking", true)
			end },
		}
		for _, s in steps do
			s[2]()
			run(0.15)
			if not moved() then
				table.insert(bad, s[1] .. " doesn't move the joints")
			end
			run(2)
		end
		m:SetAttribute("Blocking", false)
		for _, kind in PlayerAnim.STANCE_KINDS do
			-- (a stance for each weapon kind: the fight's stance held)
			m:SetAttribute("WeaponFamily", (function()
				for fam, k in PlayerAnim.KINDS do
					if k == kind then
						return fam
					end
				end
				return nil
			end)())
			PlayerAnim.lockOn(true)
			run(0.5)
			if not moved() then
				table.insert(bad, "the " .. kind .. " stance doesn't move the joints")
			end
		end
		PlayerAnim.lockOn(false)
		for mo, tr in transforms do
			local okT, now = pcall(function()
				return mo.Transform
			end)
			if okT and ((now.LookVector - tr.LookVector).Magnitude + (now.UpVector - tr.UpVector).Magnitude + (now.Position - tr.Position).Magnitude) > 1e-4 then
				table.insert(bad, mo.Name .. "'s Transform was written (the Animator's)")
			end
		end
		PlayerAnim.release(m)
		for mo, c0 in base do
			if mo.C0 ~= c0 then
				table.insert(bad, mo.Name .. " isn't back to its built C0")
			end
		end
		if PlayerAnim.tracked[m] then
			table.insert(bad, "a released rig is still tracked")
		end
	end
	check(#bad == 0, "the animation layer moves the joints (every stance, swing, wind-up, roll, recoil, guard, victory), never writes Transform, and puts every joint back", first(bad))
end

-- ── 9. what it wears: accessories in eight slots ──
do
	local SLOT_IDS = { "head", "face", "neck", "ears", "wrists", "hands", "waist", "back" }
	local bad = {}
	for i, id in SLOT_IDS do
		local s = Accessories.SLOTS[i]
		if not (s and s.id == id and type(s.name) == "string" and (s.max or 0) >= 1) then
			table.insert(bad, "slot " .. i .. " isn't " .. id)
		end
	end
	local inSlot, kinds, spots = {}, {}, {}
	for _, a in Accessories.list do
		local spot = Accessories.SPOTS[a.spot]
		if not (spot and spot.slot == a.slot and table.find(SLOT_IDS, a.slot)) then
			table.insert(bad, a.id .. " is worn in " .. tostring(a.slot) .. " at " .. tostring(a.spot))
		end
		if Accessories.slot(a.id) ~= a.slot then
			table.insert(bad, "Accessories.slot(" .. a.id .. ")")
		end
		inSlot[a.slot] = (inSlot[a.slot] or 0) + 1
		kinds[a.kind] = true
		spots[a.spot .. ":" .. a.kind] = true
		if a.wear then
			for field, value in a.wear do
				if not (Looks.FIELDS[field] and Looks.find(Looks.FIELDS[field], value)) then
					table.insert(bad, a.id .. " puts on an unknown " .. field .. " " .. tostring(value))
				end
			end
		end
	end
	local thin = {}
	for _, id in SLOT_IDS do
		if (inSlot[id] or 0) < 8 then
			table.insert(thin, id .. " " .. tostring(inSlot[id] or 0))
		end
	end
	check(#bad == 0 and #thin == 0, string.format("the eight slots (%s) are exposed, every accessory is worn in one at a spot of it, and each has eight pieces or more (%d in all)", table.concat(SLOT_IDS, ", "), #Accessories.list), first(bad) .. first(thin))
	-- what people asked to wear: rings, earrings, necklaces and pendants, belts, bracers, gloves,
	-- masks, circlets, capes and mantles, things on the back
	local WANT = {
		ring = "hand:ring", earring = "ear:earring", hoop = "ear:hoop", pendant = "neck:amulet", locket = "neck:locket", torc = "neck:torc",
		belt = "waist:belt", bracer = "wrist:bracer", vambrace = "wrist:vambrace", gloves = "gloves:gloves", mask = "face:mask",
		eyemask = "face:domino", goggles = "face:goggles", visor = "face:visor", circlet = "head:circlet", diadem = "head:diadem",
		halo = "head:halo", cape = "back:cape", cloak = "back:cloak", mantle = "shoulder:mantle", wings = "back:wings", carry = "back:carry",
	}
	local lacking = {}
	for name, key in WANT do
		if not spots[key] then
			table.insert(lacking, name)
		end
	end
	check(#lacking == 0, "rings, earrings, pendants, lockets, torcs, belts, bracers, gloves, masks, goggles, visors, circlets, a halo, capes, cloaks, mantles, wings and things on the back are all there to wear", first(lacking))
	-- the ids stay put: the first wave keeps its ids, every accessory is a gear item by its id
	local KEEP = { "acc_iron_knuckle_ring", "acc_dragonheart", "acc_gatebreaker_mantle", "acc_ninth_circle", "acc_void_blades", "acc_fortress_sigil", "acc_greenwood_circlet", "acc_last_light_ring", "acc_licence_card", "acc_guild_badge", "acc_mana_pendant", "acc_deep_pearl" }
	local gone = {}
	for _, id in KEEP do
		if not Accessories.find(id) then
			table.insert(gone, id)
		end
	end
	local gear = {}
	for _, g in Accessories.gearList() do
		gear[g.id] = g
	end
	for _, a in Accessories.list do
		local g = gear[a.id]
		if not (g and g.accessory and g.accessory.slot == a.slot) then
			table.insert(gone, a.id .. " (gear item)")
		end
	end
	check(#gone == 0, "accessory ids stay put, and every accessory is a gear item by its id with its slot", first(gone))

	-- fitting: two rings on two hands, one per spot otherwise, six in all; toggling makes room
	local fit = Accessories.fit({ "acc_iron_knuckle_ring", "acc_jade_ring", "acc_guild_signet", "acc_lucky_coin", "acc_dragonheart", "acc_guild_badge", "acc_brawler_wraps", "acc_sigil_circlet", "acc_halo_circlet", "acc_quartz_earring", "acc_raid_cape" })
	local fitOk = #fit == 6 and fit[1] == "acc_iron_knuckle_ring" and fit[2] == "acc_jade_ring" and fit[3] == "acc_lucky_coin" and fit[4] == "acc_guild_badge" and fit[5] == "acc_sigil_circlet" and fit[6] == "acc_quartz_earring"
	local t1 = Looks.toggleAccessory({ "acc_iron_knuckle_ring", "acc_jade_ring" }, "acc_guild_signet")
	local t2 = Looks.toggleAccessory({ "acc_iron_knuckle_ring", "acc_brawler_wraps" }, "acc_jade_ring")
	local togOk = #t1 == 2 and t1[1] == "acc_jade_ring" and t1[2] == "acc_guild_signet" and #t2 == 2 and t2[1] == "acc_brawler_wraps" and t2[2] == "acc_jade_ring"
	check(fitOk and togOk, "a look wears six at once: a slot up to its max (two rings, one each hand), one per spot; a new ring makes room", table.concat(fit, ",") .. " | " .. table.concat(t1, ",") .. " | " .. table.concat(t2, ","))

	-- drawn: a second ring or bracer on the left; hair jewels in pairs; a wardrobe piece puts its
	-- piece of the look on
	local drawn = {}
	local twoRings = R6Rig.build({ accessories = { "acc_iron_knuckle_ring", "acc_jade_ring", "acc_brawler_bracer", "acc_ember_bracelet", "acc_silver_studs" } }, { rank = 3, smooth = false, weapon = false })
	local function weldedTo(name: string, limb: string): boolean
		local p = twoRings:FindFirstChild(name)
		local w = p and p:FindFirstChildOfClass("WeldConstraint")
		return w ~= nil and w.Part0 ~= nil and w.Part0.Name == limb
	end
	if not (weldedTo("Ring", "Right Arm") and weldedTo("Ring-2", "Left Arm") and weldedTo("Bracer", "Right Arm") and weldedTo("Bracelet-2", "Left Arm")) then
		table.insert(drawn, "the second ring and bracer aren't on the left")
	end
	if not (twoRings:FindFirstChild("JewelStud") and twoRings:FindFirstChild("JewelStudR")) then
		table.insert(drawn, "hair jewels aren't a pair")
	end
	for _, a in Accessories.list do
		if a.wear then
			local plain = R6Rig.build({ top = "tee" }, { rank = 3, weapon = false })
			local worn = R6Rig.build({ top = "tee", accessories = { a.id } }, { rank = 3, weapon = false })
			if extraParts(worn) <= extraParts(plain) then
				table.insert(drawn, a.id .. " puts nothing on")
			end
		end
	end
	check(#drawn == 0, "a second ring or bracer goes on the left hand, earrings come in pairs, and every wardrobe piece (gloves, masks, capes, cloaks, wings) shows", first(drawn))

	-- with no kit, every piece is drawn in shapes, not boxes: what it adds that's seen, and more
	-- than a sliver thick, is a ball, a cylinder, a wedge or an ellipsoid (or a thin plate:
	-- a card, a badge, a talisman, a feather, a cape)
	local boxes = {}
	local base = R6Rig.build({ top = "tee", skin = "light" }, { rank = 3, smooth = true, weapon = false })
	local had = {}
	for _, d in base:GetDescendants() do
		if d:IsA("BasePart") then
			had[d.Name] = true
		end
	end
	for _, a in Accessories.list do
		if not a.wear then
			local m = R6Rig.build({ top = "tee", skin = "light", accessories = { a.id } }, { rank = 3, smooth = true, weapon = false })
			for _, d in m:GetDescendants() do
				if d:IsA("Part") and not had[d.Name] and d.Transparency < 0.5 and d.Shape == roblox.Enum.PartType.Block and not d:FindFirstChildOfClass("SpecialMesh") and not d:GetAttribute("Overlay") and not d:GetAttribute("OverlayExtra") then
					local s = d.Size
					if math.min(s.X, s.Y, s.Z) > 0.12 and math.max(s.X, s.Y, s.Z) > 0.3 then
						table.insert(boxes, a.id .. " (" .. d.Name .. ")")
					end
				end
			end
		end
	end
	check(#boxes == 0, "with no kit, accessories are drawn round (balls, discs, rings, ellipsoids) or as thin plates, never a box", first(boxes, 40))

	-- with the kit, every piece asks for a mesh the kit has; the eighth set's meshes are worn
	local unknown, used = {}, {}
	MeshLibrary.setKit(kit)
	for _, a in Accessories.list do
		local m = R6Rig.build({ top = "tee", accessories = { a.id } }, { rank = 3, weapon = false })
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") and not d:IsA("MeshPart") then
				local style = d:GetAttribute("MeshStyle")
				if type(style) == "string" then
					used[style] = true
					if not (kitJson and kitJson.roles[style]) then
						table.insert(unknown, a.id .. " " .. d.Name .. " asks for " .. style)
					end
				end
			end
		end
	end
	MeshLibrary.setKit(nil)
	for _, r in { "ring_band", "pendant_drop", "medallion", "chain_v", "torc", "goggles", "mask_domino", "visor_band" } do
		if not used[r] then
			table.insert(unknown, r .. " is never worn")
		end
	end
	check(#unknown == 0, "every accessory's pieces ask for meshes the kit has, and every mesh of the eighth set is worn", first(unknown))

	-- six at once on the heaviest gear set stays inside the budget (parts with no kit, triangles
	-- with it)
	local heavy = { "acc_mana_wings", "acc_dawn_diadem", "acc_moonstone_locket", "acc_pearl_drops", "acc_war_vambraces", "acc_last_light_ring" }
	local look = Looks.applyPreset(Looks.DEFAULT, "tier_healer_s")
	look.accessories = heavy
	local rig = R6Rig.build(look, { rank = 6, class = "healer", weapon = false, smooth = true })
	local shown = 0
	for _, d in rig:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 0.99 and string.sub(d.Name, 1, 6) ~= "Weapon" then
			shown += 1
		end
	end
	MeshLibrary.setKit(kit)
	local dressed = R6Rig.build(look, { rank = 6, class = "healer", weapon = false })
	MeshLibrary.setKit(nil)
	local tris = 0
	for _, p in dressed:GetDescendants() do
		if p:IsA("MeshPart") then
			local role = p:GetAttribute("KitRole")
			tris += if type(role) == "string" and kitJson and kitJson.roles[role] then kitJson.roles[role].tris else 0
		end
	end
	check(shown <= 180 and tris <= 32000, string.format("six accessories on the heaviest set: %d parts with no kit (180 at most), %d triangles with it (32k at most)", shown, tris))
end

-- ── 10. the draped garments ──
do
	-- R6Rig's boxes are the ones kit.py wrote (garments.py's boxes on the R6 proxy)
	local want = kitJson and kitJson.r6 and kitJson.r6.garment
	local off = {}
	for role, g in R6Rig.GARMENT do
		local k = want and want[role]
		if not k then
			table.insert(off, role .. " (not in kit.json)")
			continue
		end
		local d = math.abs(g.size.X - k.size[1]) + math.abs(g.size.Y - k.size[2]) + math.abs(g.size.Z - k.size[3])
			+ math.abs(g.centre.X - k.centre[1]) + math.abs(g.centre.Y - k.centre[2]) + math.abs(g.centre.Z - k.centre[3])
		if d > 0.002 or g.part ~= k.part then
			table.insert(off, role)
		end
		if not table.find(MeshLibrary.ROLES, role) then
			table.insert(off, role .. " (not in MeshLibrary.ROLES)")
		end
	end
	for role in want or {} do
		if not R6Rig.GARMENT[role] then
			table.insert(off, role .. " (not in R6Rig.GARMENT)")
		end
	end
	check(want ~= nil and #off == 0, "R6Rig.GARMENT holds the kit's six draped garments with the boxes kit.py wrote", first(off))

	-- each garment is worn by its outfit: with the kit it's drawn and what stands in for it is
	-- hidden; with no kit it stays unseen and the parts show
	local CASES = {
		{ look = { top = "robe" }, garments = { RobeLong = "robe_long", RightLooseSleeve = "sleeve_loose_r", LeftLooseSleeve = "sleeve_loose_l" }, under = "RobeSkirt" },
		{ look = { top = "travel_robe" }, garments = { RobeLong = "robe_long", CloakDrape = "cape_draped" }, under = "Cape" },
		{ look = { top = "arming_coat" }, garments = { CoatSkirt = "coat_skirt_draped" }, under = "RobeTail" },
		{ look = { back = "hood_cloak" }, garments = { HoodedCloak = "cloak_hooded" }, under = "HairCap" },
	}
	local bad = {}
	for _, c in CASES do
		local look = table.clone(Looks.DEFAULT)
		for k, v in c.look do
			look[k] = v
		end
		look.armor, look.headwear, look.hair = "none", "none", 1
		MeshLibrary.setKit(nil)
		local plain = R6Rig.build(look, { rank = 3, weapon = false })
		MeshLibrary.setKit(kit)
		local rig = R6Rig.build(look, { rank = 3, weapon = false })
		MeshLibrary.setKit(nil)
		local label = c.look.top or c.look.back
		for name, role in c.garments do
			local gp = plain:FindFirstChild(name) :: BasePart?
			local gk = rig:FindFirstChild(name) :: BasePart?
			local mesh = rig:FindFirstChild(name .. "Mesh")
			if not gp or gp:GetAttribute("MeshRole") ~= role or gp.Transparency ~= 1 then
				table.insert(bad, label .. ": no kit-only " .. name .. " (" .. role .. ")")
			elseif not gk or not mesh or mesh:GetAttribute("KitRole") ~= role then
				table.insert(bad, label .. ": the kit doesn't draw " .. name)
			end
		end
		local up = plain:FindFirstChild(c.under) :: BasePart?
		local uk = rig:FindFirstChild(c.under) :: BasePart?
		if not up or up.Transparency ~= 0 or not uk or uk.Transparency ~= 1 then
			table.insert(bad, label .. ": " .. c.under .. " should show with no kit and hide under the garment")
		end
	end
	-- (the hood: every piece of hair goes under it with the kit; under a hat there's no hood-up cloak)
	MeshLibrary.setKit(kit)
	local hooded = R6Rig.build({ back = "hood_cloak", hair = 3 }, { rank = 3, weapon = false })
	for _, p in hooded:GetDescendants() do
		if p:IsA("BasePart") and string.sub(p.Name, 1, 4) == "Hair" and p.Transparency < 1 then
			table.insert(bad, "hood_cloak: " .. p.Name .. " shows through the hood")
		end
	end
	local hatted = R6Rig.build({ back = "hood_cloak", headwear = "pointed_hat" }, { rank = 3, weapon = false })
	if hatted:FindFirstChild("HoodedCloak") then
		table.insert(bad, "hood_cloak under a hat still puts the hood up")
	end
	-- (a broad build's robe is wider and deeper than a slim one's)
	local slim = R6Rig.build({ top = "robe", build = "slim" }, { rank = 3, weapon = false })
	local broad = R6Rig.build({ top = "robe", build = "broad" }, { rank = 3, weapon = false })
	MeshLibrary.setKit(nil)
	local a, b = slim:FindFirstChild("RobeLong") :: BasePart?, broad:FindFirstChild("RobeLong") :: BasePart?
	if not (a and b and b.Size.X > a.Size.X and b.Size.Z > a.Size.Z and math.abs(b.Size.Y - a.Size.Y) < 1e-4) then
		table.insert(bad, "the robe doesn't widen with the build")
	end
	check(#bad == 0, "long robes, robe sleeves, a robe's cloak, knee coats and the hood-up cloak wear the draped garments with the kit, over parts that stand in for them", first(bad))

	-- (plate over a robe keeps the part-built skirt: the drape would hide the cuirass; so does a gear
	-- tier, whose belt and mantle it would hide)
	MeshLibrary.setKit(kit)
	local plated = R6Rig.build({ top = "robe", armor = "plate" }, { rank = 3, weapon = false })
	local priest = R6Rig.build(Looks.applyPreset(Looks.DEFAULT, "tier_healer_s"), { rank = 6, class = "healer", weapon = false })
	MeshLibrary.setKit(nil)
	local tris = 0
	for _, p in priest:GetDescendants() do
		if p:IsA("MeshPart") then
			local role = p:GetAttribute("KitRole")
			tris += if type(role) == "string" and kitJson and kitJson.roles[role] then kitJson.roles[role].tris else 0
		end
	end
	MeshLibrary.setKit(kit)
	local tiered = R6Rig.build(Looks.applyPreset(Looks.DEFAULT, "tier_mage_a"), { rank = 5, class = "mage", weapon = false })
	local robed = R6Rig.build({ top = "archmage", topColor = "violet", trim = "gold" }, { rank = 5, weapon = false })
	MeshLibrary.setKit(nil)
	local robeTris = 0
	for _, p in robed:GetDescendants() do
		if p:IsA("MeshPart") then
			local role = p:GetAttribute("KitRole")
			robeTris += if type(role) == "string" and kitJson and kitJson.roles[role] then kitJson.roles[role].tris else 0
		end
	end
	check(plated:FindFirstChild("RobeLong") == nil and tiered:FindFirstChild("RobeLong") == nil and tiered:FindFirstChild("RightLooseSleeve") == nil,
		"plate over a robe, or a gear tier, keeps the part-built robe (the drape would hide the cuirass, the belt, the mantle)")
	check(robed:FindFirstChild("RobeLong") ~= nil and robeTris > 0 and robeTris <= 30000 and tris > 0 and tris <= 30000,
		string.format("a draped robe with its sleeves stays inside the budget (%d triangles; the healer's S set %d)", robeTris, tris))
end

-- ── 11. no hands, the round head, the face drawn on it, no nose, no ears ──
print("== 11. no hands, the round Roblox head with its face, no nose, no ears")
do
	-- every look the creator can make (each option of each field), every preset and accessory, with
	-- the kit and without
	local looks = {}
	for field, listName in Looks.FIELDS do
		if field ~= "weapon" then
			for _, o in Looks[listName] do
				local look = table.clone(Looks.DEFAULT)
				look[field] = o.id
				table.insert(looks, look)
			end
		end
	end
	for _, pr in Looks.PRESETS do
		table.insert(looks, Looks.applyPreset(Looks.DEFAULT, pr.id))
	end
	for _, a in Accessories.list do
		table.insert(looks, { accessories = { a.id } })
	end
	-- (a part or a kit mesh that would be a hand, a nose or an ear)
	local HAND_ROLE = { body_head = true, face_nose = true, ear = true, nose = true }
	local function badName(n: string): string?
		local h = string.find(n, "Hand", 1, true)
		if string.find(n, "Fist", 1, true) or (h and string.sub(n, h, h + 5) ~= "Handle") or string.find(n, "Finger", 1, true) or string.find(n, "Thumb", 1, true) or n == "Knuckles" then
			return "a hand"
		elseif string.find(n, "Nose", 1, true) then
			return "a nose"
		elseif string.sub(n, 1, 3) == "Ear" then
			return "an ear"
		end
		return nil
	end
	local bad, heads, faces = {}, {}, {}
	local rigs = 0
	for _, withKit in { false, true } do
		MeshLibrary.setKit(if withKit then kit else nil)
		local tag = if withKit then "kit" else "parts"
		for i, look in looks do
			local rig = R6Rig.build(look, { rank = 4, class = "fighter", weapon = false })
			rigs += 1
			for _, d in rig:GetDescendants() do
				if d:IsA("BasePart") then
					local what = badName(d.Name)
					if what then
						table.insert(bad, string.format("%s look %d: %s (%s)", tag, i, d.Name, what))
					end
					for _, attr in { "KitRole", "MeshRole", "MeshStyle" } do
						local r = d:GetAttribute(attr)
						if type(r) == "string" and (string.sub(r, 1, 5) == "hand_" or HAND_ROLE[r]) then
							table.insert(bad, string.format("%s look %d: %s's %s is %s", tag, i, d.Name, attr, r))
						end
					end
				end
			end
			-- the Head: the classic round Roblox head, never dressed by the kit
			local head = rig:FindFirstChild("Head") :: BasePart
			local sm = head and head:FindFirstChildOfClass("SpecialMesh")
			if not (sm and sm.MeshType == roblox.Enum.MeshType.Head) or head:GetAttribute("Dressed") or rig:FindFirstChild("HeadMesh") or head.Transparency ~= 0 then
				table.insert(heads, tag .. " look " .. i)
			end
			-- the face: thin parts on the head (FaceBit), welded to it; nothing in a SurfaceGui (a
			-- ViewportFrame never draws one), nothing to upload
			local bits = 0
			for _, p in rig:GetDescendants() do
				if p.Name == "FaceBit" and p:IsA("BasePart") then
					bits += 1
					-- (the kit never dresses the face: a piece dressed by its shape was a stud mesh
					-- and the eye itself hidden)
					if p:GetAttribute("Dressed") or (p.Transparency >= 0.99 and not p:GetAttribute("BaseT")) then
						table.insert(faces, tag .. " look " .. i .. ": a face piece (" .. tostring(p:GetAttribute("FaceKind")) .. ") was dressed by the kit and hidden")
					end
					local wc = p:FindFirstChildOfClass("WeldConstraint")
					if not (wc and wc.Part0 == head) then
						table.insert(faces, tag .. " look " .. i .. ": a face piece not welded to the head")
					end
				elseif p:IsA("SurfaceGui") or p:IsA("Decal") then
					table.insert(faces, tag .. " look " .. i .. ": a " .. p.ClassName .. " on " .. p.Parent.Name)
				end
			end
			if bits < 20 then
				table.insert(faces, tag .. " look " .. i .. ": the face is " .. bits .. " pieces")
			end
		end
	end
	MeshLibrary.setKit(nil)
	check(#bad == 0, string.format("no hand, fist, nose or ear on any character: no such part, no hand_*, face_nose, body_head or ear mesh (%d rigs, with the kit and without)", rigs), first(bad))
	check(#heads == 0, "the Head is the classic round Roblox head (a SpecialMesh Head), with the kit and without", first(heads))
	check(#faces == 0, "the face is drawn in parts welded to the head (no SurfaceGui: a viewport shows it)", first(faces))
	local unused = {}
	for _, r in MeshLibrary.ROLES do
		-- (a monster's hand_beast is a monster's; a person has none)
		if r == "hand_r" or r == "hand_l" or string.sub(r, 1, 10) == "hand_rest_" or r == "face_nose" or r == "body_head" then
			table.insert(unused, r)
		end
	end
	check(#unused == 0 and kitJson ~= nil and kitJson.roles.hand_r == nil and kitJson.roles.face_nose == nil and kitJson.roles.body_head == nil and kitJson.roles.arm_cap ~= nil,
		"the kit has no hand, nose or sculpted head (and has the cap over the arm's end)", first(unused))

	-- the face's pieces sit on the head's curve: each one's middle just off it, none sunk into it
	-- and none standing off it
	local fit = {}
	local rig = R6Rig.build({ face = "calm" }, { weapon = false })
	local head = rig:FindFirstChild("Head") :: BasePart
	local R = R6Rig.FACE.radius
	for _, p in rig:GetChildren() do
		if p.Name == "FaceBit" and p:IsA("BasePart") then
			local at = head.CFrame:PointToObjectSpace(p.CFrame.Position)
			local d = math.sqrt(at.X * at.X + at.Z * at.Z)
			-- (the head is round about Y, its top and bottom rounded off: the face is in its middle band)
			if at.Z > 0 or d > R + 0.06 or (math.abs(at.Y) < 0.3 and d < R) then
				table.insert(fit, string.format("%s at (%.2f, %.2f): %.3f from the head's axis", tostring(p:GetAttribute("FaceKind")), at.X, at.Y, d))
			end
		end
	end
	check(#fit == 0, string.format("the face sits on the round head's curve: every piece just off it, on its front (radius %.3f)", R), first(fit))

	-- every expression, in three eye colours and glowing: the eyes (a white, an iris in the eye's
	-- colour with a pupil and two highlights, the lash line, the brow) and the mouth; and no two
	-- expressions are drawn the same
	local missing, sigs, same = {}, {}, {}
	local exprs = 0
	local function near(col: any, rgb: { number }?): boolean
		return rgb ~= nil and math.abs(col.R * 255 - rgb[1]) < 1.5 and math.abs(col.G * 255 - rgb[2]) < 1.5 and math.abs(col.B * 255 - rgb[3]) < 1.5
	end
	for _, fdef in Looks[Looks.FIELDS.face] do
		for _, eyes in { "brown", "blue", "green" } do
			for _, glow in { "none", "blue" } do
				exprs += 1
				local m = R6Rig.build({ face = fdef.id, eyes = eyes, eyeGlow = glow }, { weapon = false })
				local head = m:FindFirstChild("Head") :: BasePart
				local label = fdef.id .. "/" .. eyes .. "/" .. glow
				local eyeRgb = Looks.color("EYES", eyes)
				-- (each side of the face: the one seen on the left is the head's +X)
				local count = { [-1] = {}, [1] = {} }
				local parts = {}
				for _, p in m:GetChildren() do
					if p.Name == "FaceBit" then
						local at = head.CFrame:PointToObjectSpace(p.CFrame.Position)
						local kind = p:GetAttribute("FaceKind")
						local side = if at.X > 0.05 then -1 elseif at.X < -0.05 then 1 else 0
						if side ~= 0 then
							local c = count[side]
							c[kind] = (c[kind] or 0) + 1
							if kind == "iris" and near(p.Color, eyeRgb) then
								c.irisOk = true
							end
						end
						if kind == "mouth" then
							count.mouth = (count.mouth or 0) + 1
						end
						if eyes == "brown" and glow == "none" then
							table.insert(parts, string.format("%s %.3f,%.3f,%.3f,%.3f", kind, at.X, at.Y, p.Size.X, p.Size.Y))
						end
					end
				end
				for _, side in { -1, 1 } do
					local c = count[side]
					local irisOk = if glow ~= "none" then (c.glow or 0) >= 2 else c.irisOk == true
					if (c.white or 0) ~= 1 or not irisOk or (c.pupil or 0) < 1 or (c.shine or 0) < 2 or (c.lash or 0) < 3 or (c.brow or 0) < 2 then
						table.insert(missing, string.format("%s side %d: white %d, iris %s, pupil %d, lights %d, lashes %d, brow %d", label, side, c.white or 0, tostring(irisOk), c.pupil or 0, c.shine or 0, c.lash or 0, c.brow or 0))
					end
				end
				if (count.mouth or 0) < 1 then
					table.insert(missing, label .. ": no mouth")
				end
				if eyes == "brown" and glow == "none" then
					table.sort(parts)
					local sig = table.concat(parts, "|")
					if sigs[sig] then
						table.insert(same, fdef.id .. " = " .. sigs[sig])
					end
					sigs[sig] = fdef.id
				end
			end
		end
	end
	check(#missing == 0, string.format("every expression draws its eyes (a white, an iris in the eye's colour, a pupil, two lights, the lashes, a brow) and its mouth, in three eye colours and glowing (%d faces)", exprs), first(missing))
	check(#same == 0, "no two expressions are drawn the same", first(same))

	-- weapons: held at the bottom of the arm, where Roblox's RightGripAttachment is (no fist):
	-- every weapon has a piece within reach of the grip point of the arm that holds it, but a
	-- shield strapped on the forearm's side (against the arm) and the spell-books and stones that
	-- float round the hand by design (Weapons: "Floating Grimoire", runestones that orbit)
	-- (what floats before the hand, Hunter/WeaponKit.HOLDS, and a shield, whose bar crosses the arm
	-- and whose plate stands off it)
	local FLOATS = { codex = true, runestones = true }
	local WeaponKit = Loader.require(shared.Hunter.WeaponKit)
	local OFF = { hover = 1.3, palm = 1.12, palmpair = 1.12, book = 1.12, hang = 1.12 }
	local far = {}
	local families = {}
	for _, withKit in { false, true } do
		MeshLibrary.setKit(if withKit then kit else nil)
		for _, w in Weapons.list do
			local armed = R6Rig.build({}, { weapon = { base = w.id, stars = 1 } })
			for _, side in { "Right", "Left" } do
				local arm = armed:FindFirstChild(side .. " Arm") :: BasePart
				local grip = arm.CFrame * roblox.CFrame.new(0, -1, 0)
				local nearest, any, beside = math.huge, false, false
				for _, p in armed:GetChildren() do
					local wc = p:IsA("BasePart") and string.sub(p.Name, 1, 6) == "Weapon" and p.Transparency < 0.95 and p:FindFirstChildOfClass("WeldConstraint")
					-- (on the arm, or the kit's mesh over a piece on the arm)
					-- (through the weapon's wrist, if it has one: WeaponModels.armOf)
					local host = wc and wc.Part0
					local under = host and host:FindFirstChildOfClass("WeldConstraint")
					if host and (WeaponModels.armOf(p) == arm or (host:GetAttribute("WeaponPiece") and under and WeaponModels.armOf(host) == arm)) then
						any = true
						-- (the distance from the grip point to the piece's box)
						local q = p.CFrame:PointToObjectSpace(grip.Position)
						local hs = p.Size / 2
						local dx = math.max(math.abs(q.X) - hs.X, 0)
						local dy = math.max(math.abs(q.Y) - hs.Y, 0)
						local dz = math.max(math.abs(q.Z) - hs.Z, 0)
						local d = math.sqrt(dx * dx + dy * dy + dz * dz)
						if d < nearest then
							nearest = d
							-- (beside the forearm: the nearest point is off the arm's side, against it)
							local c = roblox.Vector3.new(math.clamp(q.X, -hs.X, hs.X), math.clamp(q.Y, -hs.Y, hs.Y), math.clamp(q.Z, -hs.Z, hs.Z))
							local a = arm.CFrame:PointToObjectSpace(p.CFrame:PointToWorldSpace(c))
							beside = math.abs(a.X) >= 0.45 and math.abs(a.X) <= 0.62 and math.abs(a.Z) <= 0.5 and a.Y >= -1.05
						end
					end
				end
				if any then
					families[w.family or w.id] = true
					local design = WeaponKit.of(w)
					local may = if design then (if side == "Left" and string.sub(design.hold, 1, 6) == "shield" then 0.8 else OFF[design.hold] or 0.5) else 0.45
					if nearest > may and not beside and not FLOATS[w.family] then
						table.insert(far, string.format("%s (%s, %s): %.2f from the grip", w.id, side, if withKit then "kit" else "parts", nearest))
					end
				end
			end
		end
	end
	MeshLibrary.setKit(nil)
	local nf = 0
	for _ in families do
		nf += 1
	end
	check(#far == 0, string.format("every weapon is held at the bottom of the arm, at its grip point (%d families, with the kit and without)", nf), first(far, 10))
end

-- ── 12. what's worn on the head, over every haircut; the brows under every fringe ──
print("== 12. what's worn on the head fits over every haircut, and the brows show under every fringe")
do
	local FIT = R6Rig.FIT
	local V3, CF = roblox.Vector3, roblox.CFrame
	local FACE_R = R6Rig.FACE.radius
	-- a kit mesh laid in a box (its size and CFrame, in the head's space): its points and triangles
	local function meshIn(role: string, size: any, cf: any): ({ any }, { number })
		local m = meshJson.roles[role]
		local pts = {}
		for i = 1, #m.v, 3 do
			table.insert(pts, cf * V3.new(m.v[i] * size.X, m.v[i + 1] * size.Y, m.v[i + 2] * size.Z))
		end
		return pts, m.t
	end
	-- the lowest hair over the brows, in front of the face (seen from straight ahead: the brows are
	-- drawn on the head's curve, just off it; their body is along u = 0.14 .. 0.28 either side, R6Rig.FACE)
	local BROW_U = { 0.14, 0.17, 0.2, 0.23, 0.26, 0.28 }
	local function fringeOf(pts: { any }, tris: { number }): number
		-- (the triangles that could be in front of the brows)
		local near = {}
		for i = 1, #tris, 3 do
			local a, b, c = pts[tris[i] + 1], pts[tris[i + 1] + 1], pts[tris[i + 2] + 1]
			if math.min(a.Z, b.Z, c.Z) < -0.3 and math.max(a.Y, b.Y, c.Y) > -0.05 and math.min(a.Y, b.Y, c.Y) < 0.55
				and math.min(math.abs(a.X), math.abs(b.X), math.abs(c.X)) < 0.42 then
				table.insert(near, { a, b, c })
			end
		end
		local lowest = 0.55
		for _, side in { -1, 1 } do
			for _, u in BROW_U do
				local ang = u / FACE_R
				local x, zFace = side * (FACE_R + 0.012) * math.sin(ang), -(FACE_R + 0.012) * math.cos(ang)
				for y = 0.0, 0.5, 0.005 do
					if y >= lowest then
						break
					end
					for _, t in near do
						local a, b, c = t[1], t[2], t[3]
						local d = (b.Y - c.Y) * (a.X - c.X) + (c.X - b.X) * (a.Y - c.Y)
						if math.abs(d) > 1e-9 then
							local l1 = ((b.Y - c.Y) * (x - c.X) + (c.X - b.X) * (y - c.Y)) / d
							local l2 = ((c.Y - a.Y) * (x - c.X) + (a.X - c.X) * (y - c.Y)) / d
							local l3 = 1 - l1 - l2
							if l1 >= 0 and l2 >= 0 and l3 >= 0 and l1 * a.Z + l2 * b.Z + l3 * c.Z < zFace - 0.002 then
								lowest = y
								break
							end
						end
					end
				end
			end
		end
		return lowest
	end
	-- 12a. R6Rig.HAIR_FIT is the kit's haircuts' shapes
	local cuts = {}
	for _, h in Looks.HAIR do
		if h.kit then
			table.insert(cuts, h.kit)
		end
	end
	table.insert(cuts, "hair_shell")
	table.insert(cuts, "hair_tied")
	local want, wrong = {}, {}
	for _, role in cuts do
		local box = R6Rig.HAIR[role] or (if role == "hair_tied" then R6Rig.HAIR.tied else R6Rig.HAIR.shell)
		if meshJson and meshJson.roles[role] then
			local pts, tris = meshIn(role, box.size, CF.new(box.centre))
			local prof = R6Rig.hairProfile(pts)
			local b = math.floor(fringeOf(pts, tris) * 100 + 0.5)
			want[role] = { b = b, t = prof.t, r = prof.r, x = prof.x }
			local have = R6Rig.HAIR_FIT[role]
			local same = have ~= nil and have.b == b and #have.t == #prof.t and #have.r == #prof.r and have.x ~= nil and #have.x == #prof.x
			if same then
				for i, v in prof.t do
					same = same and have.t[i] == v
				end
				for i, v in prof.r do
					same = same and have.r[i] == v
				end
				for i, v in prof.x do
					same = same and have.x[i] == v
				end
			end
			if not same then
				table.insert(wrong, role)
			end
		else
			table.insert(wrong, role .. " (no mesh)")
		end
	end
	if #wrong > 0 then
		print("        R6Rig.HAIR_FIT should be:")
		print("R6Rig.HAIR_FIT = {")
		for _, role in cuts do
			local w = want[role]
			if w then
				print(string.format("\t%s = { b = %d, t = { %s }, r = { %s }, x = { %s } },", role, w.b, table.concat(w.t, ", "), table.concat(w.r, ", "), table.concat(w.x, ", ")))
			end
		end
		print("}")
	end
	check(#wrong == 0, string.format("R6Rig.HAIR_FIT has the shape of each of the kit's %d haircuts (its rise, its reach, out to the sides, its fringe), from kit_mesh.json", #cuts), first(wrong))
	-- (and R6Rig.PIECE_FIT, the block pieces' meshes: each one's reach in 13 rows up it by 16 round,
	-- of its half size, from its points and points across its triangles, each in the row and the
	-- direction nearest it)
	local function pieceFit(role: string): { number }
		local m = meshJson.roles[role]
		local P = {}
		for i = 1, #m.v, 3 do
			table.insert(P, { 2 * m.v[i], 2 * m.v[i + 1], 2 * m.v[i + 2] })
		end
		local S = table.clone(P)
		for i = 1, #m.t, 3 do
			local a, b, c = P[m.t[i] + 1], P[m.t[i + 1] + 1], P[m.t[i + 2] + 1]
			for p = 0, 6 do
				for q = 0, 6 - p do
					local s = 6 - p - q
					table.insert(S, { (a[1] * p + b[1] * q + c[1] * s) / 6, (a[2] * p + b[2] * q + c[2] * s) / 6, (a[3] * p + b[3] * q + c[3] * s) / 6 })
				end
			end
		end
		local R = table.create(13 * 16, 0)
		for _, q in S do
			local j = math.floor(math.deg(math.atan2(q[3], q[1])) / 22.5 + 0.5) % 16
			local k = math.clamp(math.floor((q[2] + 1) * 6 + 0.5), 0, 12)
			local i = k * 16 + (if j == 0 then 16 else j)
			R[i] = math.max(R[i], math.sqrt(q[1] * q[1] + q[3] * q[3]))
		end
		for i, v in R do
			R[i] = math.ceil(v * 100 - 1e-6)
		end
		return R
	end
	local pieceRoles = {}
	for role in R6Rig.PIECE_FIT do
		table.insert(pieceRoles, role)
	end
	table.sort(pieceRoles)
	local offPiece = {}
	for _, role in pieceRoles do
		if meshJson and meshJson.roles[role] then
			local w, have = pieceFit(role), R6Rig.PIECE_FIT[role]
			local same = #have == #w
			for i, v in w do
				same = same and have[i] == v
			end
			if not same then
				table.insert(offPiece, role)
				print(string.format("\t%s = { %s },", role, table.concat(w, ", ")))
			end
		else
			table.insert(offPiece, role .. " (no mesh)")
		end
	end
	check(#offPiece == 0, string.format("R6Rig.PIECE_FIT has the shape of the kit's %d meshes for block hair pieces, from kit_mesh.json", #pieceRoles), first(offPiece))

	-- 12b. over every haircut: built with the kit (its sculpted cuts, their meshes from
	-- kit_mesh.json in the boxes the rig gave them) and without (one of each block style)
	local TOL = FIT.lidTol
	-- a block piece as drawn: a ball (a Ball part, or a part a SpecialMesh sphere stretches to its
	-- box), a wedge (a WedgePart: solid under its slope, y <= z in its unit box), a cylinder (along
	-- X) or a box; and its half size
	local function shapeOf(p: any): (string, any)
		local h = p.Size / 2
		if p:IsA("WedgePart") then
			return "wedge", h
		end
		if p:IsA("Part") and p.Shape == roblox.Enum.PartType.Ball then
			local d = math.min(h.X, h.Y, h.Z)
			return "ball", V3.new(d, d, d)
		elseif p:IsA("Part") and p.Shape == roblox.Enum.PartType.Cylinder then
			local d = math.min(h.Y, h.Z)
			return "cyl", V3.new(h.X, d, d)
		end
		local sm = p:FindFirstChildOfClass("SpecialMesh")
		if sm then
			h = h * sm.Scale
			if sm.MeshType == roblox.Enum.MeshType.Wedge then
				return "wedge", h
			elseif sm.MeshType == roblox.Enum.MeshType.Brick then
				return "box", h
			end
			return "ball", h
		end
		return "box", h
	end
	local function rayHits(head: any, p: any, x: number, y: number, zFace: number): boolean
		-- (the line straight back through (x, y) meets the piece in front of the face: where it enters
		-- the piece's shape, in its unit box: a ball's sphere, or the box's slabs, a wedge's slope and a
		-- cylinder's round cut from them)
		local rel = head.CFrame:ToObjectSpace(p.CFrame)
		local kind, h = shapeOf(p)
		local o = rel:PointToObjectSpace(V3.new(x, y, -3))
		local d = rel:VectorToObjectSpace(V3.new(0, 0, 1))
		o, d = V3.new(o.X / h.X, o.Y / h.Y, o.Z / h.Z), V3.new(d.X / h.X, d.Y / h.Y, d.Z / h.Z)
		local enter
		if kind == "ball" then
			local a, b, c = d:Dot(d), 2 * o:Dot(d), o:Dot(o) - 1
			local disc = b * b - 4 * a * c
			enter = if disc >= 0 then (-b - math.sqrt(disc)) / (2 * a) else nil
		else
			local lo, hi = -math.huge, math.huge
			local planes = { { V3.new(1, 0, 0), 1 }, { V3.new(-1, 0, 0), 1 } }
			if kind ~= "cyl" then
				table.move({ { V3.new(0, 1, 0), 1 }, { V3.new(0, -1, 0), 1 }, { V3.new(0, 0, 1), 1 }, { V3.new(0, 0, -1), 1 } }, 1, 4, 3, planes)
			end
			if kind == "wedge" then
				table.insert(planes, { V3.new(0, 1, -1), 0 })
			end
			for _, pl in planes do
				-- (keep n.(o + t d) <= k)
				local nd, no = pl[1]:Dot(d), pl[1]:Dot(o) - pl[2]
				if math.abs(nd) < 1e-12 then
					if no > 0 then
						lo = math.huge
					end
				elseif nd > 0 then
					hi = math.min(hi, -no / nd)
				else
					lo = math.max(lo, -no / nd)
				end
			end
			if kind == "cyl" then
				local a, b, c = d.Y * d.Y + d.Z * d.Z, 2 * (o.Y * d.Y + o.Z * d.Z), o.Y * o.Y + o.Z * o.Z - 1
				local disc = b * b - 4 * a * c
				if a < 1e-12 then
					lo = if c > 0 then math.huge else lo
				elseif disc < 0 then
					lo = math.huge
				else
					lo, hi = math.max(lo, (-b - math.sqrt(disc)) / (2 * a)), math.min(hi, (-b + math.sqrt(disc)) / (2 * a))
				end
			end
			enter = if lo <= hi then lo else nil
		end
		return enter ~= nil and -3 + enter < zFace - 0.002
	end
	-- (with the kit a block piece is drawn as its role's mesh, the one MeshLibrary.dress welded to it:
	-- its points, and points across its triangles; without, a ball in its box)
	local function pieceMesh(head: any, p: any): ({ any }?, { number }?)
		for _, m in p.Parent:GetChildren() do
			local w = m:IsA("MeshPart") and m:FindFirstChildOfClass("WeldConstraint")
			if w and w.Part0 == p then
				local role = m:GetAttribute("KitRole")
				if m.Transparency < 1 and meshJson and meshJson.roles[role] then
					return meshIn(role, m.Size, head.CFrame:ToObjectSpace(m.CFrame))
				end
				return nil, nil
			end
		end
		return nil, nil
	end
	local function piecePts(head: any, p: any, out: { any }, withKit: boolean)
		local mp, tris
		if withKit then
			mp, tris = pieceMesh(head, p)
		end
		if mp and tris then
			table.move(mp, 1, #mp, #out + 1, out)
			for i = 1, #tris, 3 do
				local a, b, c = mp[tris[i] + 1], mp[tris[i + 1] + 1], mp[tris[i + 2] + 1]
				for i1 = 0, 4 do
					for i2 = 0, 4 - i1 do
						local i3 = 4 - i1 - i2
						if i1 < 4 and i2 < 4 and i3 < 4 then
							table.insert(out, (a * i1 + b * i2 + c * i3) / 4)
						end
					end
				end
			end
			return
		end
		local rel = head.CFrame:ToObjectSpace(p.CFrame)
		local kind, h = shapeOf(p)
		if kind == "ball" then
			for la = -90, 90, 10 do
				for k = 0, 35 do
					local cl, sl, lo = math.cos(math.rad(la)), math.sin(math.rad(la)), math.rad(k * 10)
					table.insert(out, rel * V3.new(h.X * cl * math.cos(lo), h.Y * sl, h.Z * cl * math.sin(lo)))
				end
			end
			return
		end
		-- (a box, a wedge or a cylinder: a grid over its box's faces, kept where it's on the shape)
		local n = 10
		for i = 0, n do
			for j = 0, n do
				local a, b = -1 + 2 * i / n, -1 + 2 * j / n
				for _, u in { V3.new(-1, a, b), V3.new(1, a, b), V3.new(a, -1, b), V3.new(a, 1, b), V3.new(a, b, -1), V3.new(a, b, 1) } do
					local q = u
					if kind == "wedge" and q.Y > q.Z then
						-- (onto the slope)
						local m = (q.Y + q.Z) / 2
						q = V3.new(q.X, m, m)
					elseif kind == "cyl" then
						local r = math.sqrt(q.Y * q.Y + q.Z * q.Z)
						if r > 1 then
							q = V3.new(q.X, q.Y / r, q.Z / r)
						end
					end
					table.insert(out, rel * V3.new(q.X * h.X, q.Y * h.Y, q.Z * h.Z))
				end
			end
		end
	end
	-- the hair that shows: the sculpted cut's mesh (with the kit) and the block pieces that show
	-- (the sculpted cut's mesh in its box, and the lowest of its fringe over the brows: by the box)
	local shellCache = {}
	local function shellOf(head: any, sh: any): any?
		local key = sh:GetAttribute("MeshStyle") or sh:GetAttribute("MeshRole")
		if not (meshJson and meshJson.roles[key]) then
			return nil
		end
		local rel = head.CFrame:ToObjectSpace(sh.CFrame)
		local id = string.format("%s %.4f %.4f %.4f %s", key, sh.Size.X, sh.Size.Y, sh.Size.Z, tostring(rel))
		local got = shellCache[id]
		if not got then
			local mp, tris = meshIn(key, sh.Size, rel)
			got = { pts = mp, tris = tris }
			shellCache[id] = got
		end
		return got
	end
	local function shownHair(rig: any, head: any, withKit: boolean): ({ any }, { any })
		local pts, pieces = {}, {}
		local sh = rig:FindFirstChild("HairShell")
		local got = withKit and sh and shellOf(head, sh)
		if got then
			table.move(got.pts, 1, #got.pts, 1, pts)
		end
		for _, c in rig:GetChildren() do
			if (c:IsA("Part") or c:IsA("WedgePart")) and string.sub(c.Name, 1, 4) == "Hair" and c.Name ~= "HairShell" and c:GetAttribute("HatFit") == nil and c:GetAttribute("FitWith") == nil
				and (if withKit then c:GetAttribute("CoveredBy") == nil else c.Transparency < 1) then
				table.insert(pieces, c)
				piecePts(head, c, pts, withKit)
			end
		end
		return pts, pieces
	end
	local function hairR(v: any): number
		return math.sqrt(v.X * v.X + v.Z * v.Z)
	end
	-- the looks: every piece worn on the head (headwear that doesn't hide the hair, the extras and
	-- accessories on the head, face and ears) over every haircut
	local wear = {}
	for _, hw in Looks.HEADWEAR do
		if hw.id ~= "none" then
			table.insert(wear, { headwear = hw.id, hides = hw.hidesHair == true })
		end
	end
	-- (the extras worn on the head, the face or the ears)
	local HEAD_EXTRAS = { glasses = true, round_glasses = true, shades = true, monocle = true, visor = true, eyepatch = true, mask = true, medical = true, half_mask = true, demon_mask = true, face_veil = true, respirator = true, headband = true, cap = true, beanie = true, earpiece = true, headset = true, earrings = true, crystal_earring = true, ear_cuffs = true, bandage = true, nose_band = true }
	for _, e in Looks.EXTRAS do
		if HEAD_EXTRAS[e.id] then
			table.insert(wear, { extra = e.id })
		end
	end
	for _, a in Accessories.list do
		if a.spot == "head" or a.spot == "face" or a.spot == "ear" then
			table.insert(wear, { accessories = { a.id } })
		end
	end
	local kitCuts, blockCuts, seenStyle = {}, {}, {}
	for _, h in Looks.HAIR do
		if h.kit then
			table.insert(kitCuts, h)
		end
		if h.fallback ~= "none" and not seenStyle[h.fallback] then
			seenStyle[h.fallback] = true
			table.insert(blockCuts, h)
		end
	end
	local through, sunkRing, sunkSpot, sunkFloat, hoodHair, brows, offFace, arched, adrift = {}, {}, {}, {}, {}, {}, {}, {}, {}
	-- (where each rider sat on its host, by the piece worn: the first cut's)
	local riderAt = {}
	local rigs, tucked, under, bare = 0, 0, 0, {}
	-- (the pieces that lie on the face itself: a mask's lit line and fangs are on the mask)
	local FACE_PIECES = { Lens = true, LensRim = true, Bridge = true, Visor = true, Mask = true, Medical = true, DemonMask = true,
		Respirator = true, Monocle = true, MonocleRim = true, Patch = true, Bandage = true, FaceTape = true, Goggle = true, VisorStrip = true, WrapFace = true }
	-- (the brows' body is up to 0.235 at the most raised: a fringe stops above that, the rig aims
	-- for FIT.browClear; and in front of them, where rays from straight ahead meet them)
	local BROW_OK = FIT.browClear - 0.01
	local BROW_V = { 0.19, 0.205, 0.22, 0.235 }
	-- (a piece on the face lies on the round head: the side of it toward the head no further off it
	-- than this at either end, across the face. A flat plate as wide as the face stands off it there)
	local FACE_OFF = 0.1
	-- (a cap or a beanie is the kit's dome, lower toward its edge: its height, as a share of its
	-- box's, at a share t of the box's reach out from the axis, from the dome's mesh)
	local function domeTop(t: number): number
		local m = meshJson and meshJson.roles.dome
		if not m then
			return 1
		end
		local best = 0
		for i = 1, #m.v, 3 do
			if math.sqrt(m.v[i] ^ 2 + m.v[i + 2] ^ 2) >= t * 0.5 - 0.02 then
				best = math.max(best, m.v[i + 1] + 0.5)
			end
		end
		return best
	end
	local function standOff(head: any, c: any): number
		local rel = head.CFrame:ToObjectSpace(c.CFrame)
		local s = c.Size / 2
		local function off(q: any): number
			return hairR(q) - R6Rig.headRadius(q.Y)
		end
		if c.Shape == roblox.Enum.PartType.Ball then
			return off(rel.Position) - math.min(s.X, s.Y, s.Z)
		end
		if c.Shape == roblox.Enum.PartType.Cylinder then
			-- (a disc or a lens: round the rim of its end toward the head)
			local ex = if off(rel * V3.new(s.X, 0, 0)) < off(rel * V3.new(-s.X, 0, 0)) then s.X else -s.X
			local d, worst = math.min(s.Y, s.Z), -1
			for k = 0, 7 do
				local a = k * math.pi / 4
				worst = math.max(worst, off(rel * V3.new(ex, d * math.cos(a), d * math.sin(a))))
			end
			return worst
		end
		-- (a plate: its two ends, at its middle height, on its side toward the head)
		local worst = -1
		for _, sx in { -1, 1 } do
			worst = math.max(worst, math.min(off(rel * V3.new(sx * s.X, 0, s.Z)), off(rel * V3.new(sx * s.X, 0, -s.Z))))
		end
		return worst
	end
	for _, withKit in { true, false } do
		MeshLibrary.setKit(if withKit then kit else nil)
		local tag = if withKit then "kit" else "parts"
		for _, h in (if withKit then kitCuts else blockCuts) do
			for wi = 0, #wear do
				local w = wear[wi] or {}
				local look = { hair = h.id, headwear = w.headwear, extra = w.extra, accessories = w.accessories }
				local label = string.format("%s %s + %s", tag, h.id, w.headwear or w.extra or (w.accessories and w.accessories[1]) or "nothing")
				local rig = R6Rig.build(look, { weapon = false })
				rigs += 1
				local head = rig:FindFirstChild("Head")
				local pts, pieces = shownHair(rig, head, withKit)
				local sh = rig:FindFirstChild("HairShell")
				if withKit and h.kit and sh and sh:GetAttribute("MeshStyle") == nil then
					tucked += 1
				end
				if w.hides then
					if #pts > 0 or rig:FindFirstChild("HairShell") then
						table.insert(hoodHair, label)
					end
					continue
				end
				-- the riders (a mic on its cup, a light on its comm unit): where the fit moved their host
				-- they moved with it, to the same place on it over every cut, and under the hair with it.
				-- (A band's riders spread with it, so not those; a lid stays put)
				do
					local seen = {}
					for _, c in rig:GetChildren() do
						local with = c:IsA("Part") and c:GetAttribute("HatFit") == nil and c:GetAttribute("FitWith")
						if type(with) == "string" then
							local host, bd = nil, math.huge
							for _, o in rig:GetChildren() do
								if o:IsA("Part") and o.Name == with and o ~= c then
									local d = (o.CFrame.Position - c.CFrame.Position).Magnitude
									if d < bd then
										host, bd = o, d
									end
								end
							end
							local fit = host and host:GetAttribute("HatFit")
							if host and fit ~= "ring" and fit ~= "lid" then
								seen[c.Name] = (seen[c.Name] or 0) + 1
								local key = string.format("%s %d %s %d", tag, wi, c.Name, seen[c.Name])
								if host:GetAttribute("UnderHair") then
									if not c:GetAttribute("UnderHair") then
										table.insert(adrift, string.format("%s: the %s shows, its %s under the hair", label, c.Name, with))
									end
								else
									local off = head.CFrame:ToObjectSpace(c.CFrame).Position - head.CFrame:ToObjectSpace(host.CFrame).Position
									local was = riderAt[key]
									if not was then
										riderAt[key] = { off = off, label = label }
									elseif (off - was.off).Magnitude > 0.01 then
										table.insert(adrift, string.format("%s: the %s is %.2f off its place on the %s (as on %s)", label, c.Name, (off - was.off).Magnitude, with, was.label))
									end
								end
							end
						end
					end
				end
				-- the brows: the sculpted cut's fringe (its triangles), or no block piece, in front of them
				do
					local low = 1
					local got = withKit and sh and shellOf(head, sh)
					if got then
						got.low = got.low or fringeOf(got.pts, got.tris)
						low = got.low
					end
					local blocked = low < BROW_OK
					for _, p in pieces do
						local mp, tris
						if withKit then
							mp, tris = pieceMesh(head, p)
						end
						if mp and tris then
							if fringeOf(mp, tris) < BROW_OK then
								blocked = true
							end
							continue
						end
						for _, side in { -1, 1 } do
							for _, u in BROW_U do
								for _, y in BROW_V do
									local ang = u / FACE_R
									if rayHits(head, p, side * (FACE_R + 0.012) * math.sin(ang), y, -(FACE_R + 0.012) * math.cos(ang)) then
										blocked = true
									end
								end
							end
						end
					end
					if blocked then
						table.insert(brows, if low < 1 then string.format("%s (its fringe down to %.2f)", label, low) else label .. " (a piece in front of them)")
					end
				end
				if wi == 0 then
					continue
				end
				local lids, rings, spots, floats, arches = {}, {}, {}, {}, {}
				for _, c in rig:GetChildren() do
					-- (the Outfit's headwear, a mesh lofted over its part, is checked against its own
					-- mesh and the kit's, every cut under every hat: tests/hair_fit_check)
					if c:IsA("Part") and c:GetAttribute("OutfitShape") == nil then
						local kind = c:GetAttribute("HatFit")
						local lo, hi = R6Rig.headBox(head, c)
						local box = { lo = lo, hi = hi, part = c }
						if kind == "lid" then
							box.dome = MeshLibrary.roleOf(c) == "dome"
							-- (one tipped under 20 degrees (a beret): its top is the plane of its upper face)
							local rel = head.CFrame:ToObjectSpace(c.CFrame)
							local up, half = rel.RightVector, c.Size.X
							for _, ax in { { rel.UpVector, c.Size.Y }, { rel.LookVector, c.Size.Z } } do
								if math.abs(ax[1].Y) > math.abs(up.Y) then
									up, half = ax[1], ax[2]
								end
							end
							if math.abs(up.Y) >= 0.94 and c.Shape ~= roblox.Enum.PartType.Ball then
								box.up, box.mid, box.half = if up.Y < 0 then -up else up, rel.Position, half / 2
							end
							table.insert(lids, box)
						elseif kind == "ring" then
							table.insert(rings, box)
						elseif kind == "spot" or kind == "ear" then
							table.insert(spots, box)
						elseif kind == "float" then
							table.insert(floats, box)
						elseif kind == "arch" then
							table.insert(arches, c)
						end
						if FACE_PIECES[c.Name] and not c:GetAttribute("FitWith") and kind == nil and (w.extra or w.headwear) then
							local worst = standOff(head, c)
							if worst > FACE_OFF then
								table.insert(offFace, string.format("%s: %s %.2f off the head", label, c.Name, worst))
							end
						end
					end
				end
				-- lids: above the lids' lower edge, every point of the hair is inside a lid
				if #lids > 0 then
					local rim = math.huge
					for _, l in lids do
						l.f = math.min(l.hi.X, -l.lo.X, l.hi.Z, -l.lo.Z)
						if l.f >= 0.3 then
							rim = math.min(rim, l.lo.Y)
						end
					end
					local worst, at = 0, nil
					for _, v in pts do
						if v.Y > rim + 0.01 then
							local r = hairR(v)
							local best = math.huge
							for _, l in lids do
								if v.Y >= l.lo.Y - 0.05 then
									-- (how far outside this lid the point is: past its side, or over its top)
									local top = if l.dome then l.lo.Y + (l.hi.Y - l.lo.Y) * domeTop(r / l.f)
										elseif l.up then l.mid.Y + (l.half - (v.X - l.mid.X) * l.up.X - (v.Z - l.mid.Z) * l.up.Z) / l.up.Y
										else l.hi.Y
									best = math.min(best, math.max(r - l.f - TOL, v.Y - top - 0.015))
								end
							end
							if best > worst then
								worst, at = best, v
							end
						end
					end
					if worst > 0.005 then
						table.insert(through, string.format("%s (%.2f through, at r %.2f, y %.2f)", label, worst, hairR(at), at.Y))
					end
				end
				-- rings: no hair out past a ring at its height (it sits on the hair)
				for _, rg in rings do
					-- (its reach in each quarter: in front, at the right, behind, at the left)
					local ext = { -rg.lo.Z, rg.hi.X, rg.hi.Z, -rg.lo.X }
					for _, v in pts do
						if v.Y >= rg.lo.Y and v.Y <= rg.hi.Y then
							local e = ext[R6Rig.sectorOf(v.X, v.Z)]
							if hairR(v) > e + 0.005 then
								table.insert(sunkRing, string.format("%s: %s (hair %.2f out, the ring %.2f)", label, rg.part.Name, hairR(v), e))
								break
							end
						end
					end
				end
				-- spots: none sunk in the hair (its middle at least as far out as the hair there, near enough);
				-- an earring or a hat's string left unseen only where the hair is out past its middle. (The
				-- hair there: in its quarter; for a piece straight out at the side (a headphone's cup, an
				-- earring), the hair that side in the side band, FIT.side front and back of the middle)
				for _, sp in spots do
					local q = (sp.lo + sp.hi) / 2
					local rq = hairR(q)
					local sec = R6Rig.sectorOf(q.X, q.Z)
					local atSide = rq > 0.05 and math.abs(q.X) / rq > 0.9 and math.max(-sp.lo.Z, sp.hi.Z) <= FIT.side
					local out = 0
					for _, v in pts do
						if v.Y >= sp.lo.Y and v.Y <= sp.hi.Y then
							if atSide then
								if math.abs(v.Z) < FIT.side and v.X * q.X > 0 then
									out = math.max(out, math.abs(v.X))
								end
							elseif R6Rig.sectorOf(v.X, v.Z) == sec then
								out = math.max(out, hairR(v))
							end
						end
					end
					if atSide then
						rq = math.abs(q.X)
					end
					if sp.part:GetAttribute("UnderHair") then
						under += 1
						if sp.part:GetAttribute("HatFit") ~= "ear" or out < rq then
							table.insert(bare, string.format("%s: %s (%.2f out, the hair %.2f)", label, sp.part.Name, rq, out))
						end
					elseif rq < out - 0.06 then
						table.insert(sunkSpot, string.format("%s: %s (%.2f out, the hair %.2f)", label, sp.part.Name, rq, out))
					end
				end
				-- floats: above the hair under them (between the nearest and furthest they come to the axis)
				for _, fl in floats do
					local lo, hi = fl.lo, fl.hi
					local rIn = math.sqrt(math.max(0, math.min(math.abs(lo.X), math.abs(hi.X))) ^ 2 + math.max(0, math.min(math.abs(lo.Z), math.abs(hi.Z))) ^ 2)
					local rOut = math.sqrt(math.max(lo.X * lo.X, hi.X * hi.X) + math.max(lo.Z * lo.Z, hi.Z * hi.Z))
					if lo.X < 0 and hi.X > 0 and lo.Z < 0 and hi.Z > 0 then
						rIn = 0
					end
					local top = -9
					for _, v in pts do
						local r = hairR(v)
						if r >= rIn and r < rOut then
							top = math.max(top, v.Y)
						end
					end
					if fl.lo.Y < top - 0.02 then
						table.insert(sunkFloat, string.format("%s: %s (from %.2f, the hair up to %.2f)", label, fl.part.Name, fl.lo.Y, top))
						break
					end
				end
				-- arches (a band over the head): no hair inside any piece of the arc, its two ends at the
				-- cups it joins, and an end with no cup (a headset's other side) down by the head or hair:
				-- within 0.2 of it at its own height (its straight last piece clears the hair all the way
				-- down, so under a cut widest above the ear, an afro, the end stands off a little)
				local ends = {}
				for _, a in arches do
					local rel = head.CFrame:ToObjectSpace(a.CFrame)
					local s = a.Size / 2 - V3.new(0.01, 0.01, 0.01)
					for _, v in pts do
						local l = rel:PointToObjectSpace(v)
						if math.abs(l.X) < s.X and math.abs(l.Y) < s.Y and math.abs(l.Z) < s.Z then
							table.insert(arched, string.format("%s: hair through the %s (at y %.2f)", label, a.Name, v.Y))
							break
						end
					end
					for _, e in { -1, 1 } do
						local q = rel * V3.new(e * a.Size.X / 2, 0, 0)
						if math.abs(q.Y) < 0.25 then
							table.insert(ends, { q = q, with = a:GetAttribute("FitWith") })
						end
					end
				end
				if #arches > 0 then
					local met, cups = 0, 0
					for _, c in rig:GetChildren() do
						if c.Name == arches[1]:GetAttribute("FitWith") then
							cups += 1
						end
					end
					for _, e in ends do
						local atCup = false
						for _, c in rig:GetChildren() do
							if c.Name == e.with and (head.CFrame:ToObjectSpace(c.CFrame).Position - e.q).Magnitude < 0.3 then
								met += 1
								atCup = true
								break
							end
						end
						if not atCup then
							local by = R6Rig.headRadius(e.q.Y)
							for _, v in pts do
								if math.abs(v.Y - e.q.Y) < 0.05 and v.X * e.q.X > 0 and math.abs(v.Z) < 0.3 then
									by = math.max(by, math.abs(v.X))
								end
							end
							if math.abs(e.q.X) - by > 0.2 then
								table.insert(arched, string.format("%s: %s's end with no cup %.2f out from the head", label, arches[1].Name, math.abs(e.q.X) - by))
							end
						end
					end
					if met < math.min(2, cups) then
						table.insert(arched, string.format("%s: %s ends at %d of its %d cups", label, arches[1].Name, met, cups))
					end
				end
			end
		end
	end
	MeshLibrary.setKit(nil)
	check(#through == 0, string.format("no hair comes through a hat, cap, veil or crown's lid, or out of its sides above its lower edge (%d heads, %d of them with the sculpted cut tucked under)", rigs, tucked), first(through))
	check(#sunkRing == 0, "every band round the head (circlets, crowns, straps, headbands) sits on the hair, not in it", first(sunkRing))
	check(#sunkSpot == 0, "every piece at the side or back of the head (pins, earrings, cups, knots, a hat's strings) sits on the hair, not in it", first(sunkSpot))
	check(#bare == 0, string.format("an earring or a hat's string is left unseen only under thick hair (%d of them)", under), first(bare))
	check(#sunkFloat == 0, "halos and floating shards stay above the hair", first(sunkFloat))
	check(#arched == 0, "a headphone band arcs over the hair to its cups (a headset's other end down by the head), none of it through the hair", first(arched))
	check(#adrift == 0, "what rides on a moved piece (a headset's mic, a comm unit's light) moves with it, the same over every cut", first(adrift))
	check(#hoodHair == 0, "helms, hoods and the hats that hide the hair show none through them", first(hoodHair))
	check(#brows == 0, string.format("the brows show under every fringe: no hair in front of them (up to %.3f), bare-headed or under anything worn", BROW_OK), first(brows))
	check(#offFace == 0, string.format("glasses, masks, visors and the face wraps lie on the round face (their inner side no more than %.2f off it, end to end)", FACE_OFF), first(offFace))
	-- the fur hat's flaps: round discs (the kit's soft disc)
	do
		local rig = R6Rig.build({ headwear = "fur_hat", hair = Looks.DEFAULT.hair }, { weapon = false })
		local flaps, round = 0, 0
		for _, c in rig:GetChildren() do
			if c.Name == "HatFlap" then
				flaps += 1
				if c:IsA("Part") and c.Shape == roblox.Enum.PartType.Cylinder and math.abs(c.Size.Y - c.Size.Z) < 0.01 and MeshLibrary.roleOf(c) == "soft_disc" then
					round += 1
				end
			end
		end
		check(flaps >= 2 and round == flaps, string.format("the fur hat's flaps are round discs, the kit's soft disc (%d of %d)", round, flaps))
	end
end

print("== 13. catalog hair seated and dyed on the round head; the block hair styles")
do
	local V3, CF, Color3, Enum = roblox.Vector3, roblox.CFrame, roblox.Color3, roblox.Enum
	local function near(a: any, b: any, tol: number?): boolean
		return (a - b).Magnitude <= (tol or 1e-3)
	end
	local function c3(rgb: { number }): any
		return Color3.fromRGB(rgb[1], rgb[2], rgb[3])
	end
	local function sameColor(a: any, b: any): boolean
		return math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B) < 0.01
	end

	-- 13a. the round head is the classic head's size, its attachments where the classic head has them
	do
		local rig = R6Rig.build({ hair = Looks.DEFAULT.hair }, { weapon = false })
		local head = rig:FindFirstChild("Head")
		local want = { HairAttachment = V3.new(0, 0.6, 0), HatAttachment = V3.new(0, 0.6, 0), FaceFrontAttachment = V3.new(0, 0, -0.6) }
		local off = {}
		for name, at in want do
			local a = head:FindFirstChild(name)
			if not (a and near(a.CFrame.Position, at) and near(a.Position, at)) then
				table.insert(off, string.format("%s at %s (the classic head's: %s)", name, if a then tostring(a.CFrame.Position) else "none", tostring(at)))
			end
		end
		local k = R6Rig.headScale(head)
		check(#off == 0 and math.abs(k - 1) < 1e-3, string.format("the round head is the classic head's size (%.3f of it): its hair and hat attachments 0.6 up from its middle, its face's 0.6 in front, as catalog hair is made for", k), first(off))
	end

	-- 13b. catalog hair, made as Roblox makes it for the classic head (a Handle with its HairAttachment
	-- or HatAttachment: a Part shaped by a SpecialMesh with its texture or without, a MeshPart with a
	-- SurfaceAppearance or its own TextureID), worn as the game wears it (R6Rig.build with opts.hair)
	local TEX = "rbxassetid://1"
	local SCALE, OFFSET = V3.new(1.05, 1.02, 1.05), V3.new(0, 0.03, 0.05)
	local ATT = V3.new(0, -0.33, 0.12)
	local GREY = Color3.fromRGB(163, 162, 165)
	local function standin(kind: string, attName: string?): (any, any)
		local acc = I.new("Accessory")
		acc.Name = "Catalog_" .. kind
		local h
		if kind == "textured" or kind == "plain" then
			h = I.new("Part")
			local sm = I.new("SpecialMesh")
			sm.MeshType = Enum.MeshType.FileMesh
			sm.MeshId = "rbxassetid://2"
			sm.TextureId = if kind == "textured" then TEX else ""
			sm.Scale, sm.Offset = SCALE, OFFSET
			sm.Parent = h
		else
			h = I.new("MeshPart")
			if kind == "surface" then
				I.new("SurfaceAppearance").Parent = h
			else
				h.TextureID = TEX
			end
		end
		h.Name = "Handle"
		h.Size = V3.new(1.45, 1.1, 1.55)
		h.Color = GREY
		local a = I.new("Attachment")
		a.Name = attName or "HairAttachment"
		a.Position = ATT
		a.CFrame = CF.new(ATT) -- (Lune keeps the two apart)
		a.Parent = h
		h.Parent = acc
		return acc, h
	end
	-- (the handle's attachment on the head's: the same point)
	local function seated(head: any, h: any): (boolean, number)
		for _, a in h:GetChildren() do
			if a:IsA("Attachment") then
				local t = head:FindFirstChild(a.Name)
				if t then
					local d = ((h.CFrame * a.CFrame).Position - (head.CFrame * t.CFrame).Position).Magnitude
					return d < 1e-3, d
				end
			end
		end
		return false, math.huge
	end
	local KINDS = { "textured", "surface", "meshtex", "plain" }
	local jet = c3(Looks.color("HAIR_DYES", "jet") :: any)
	local unseated, natural, dyed, flat, lidded = {}, {}, {}, {}, {}
	for _, dye in { "natural", "jet" } do
		for _, kind in KINDS do
			for _, att in { "HairAttachment", "HatAttachment" } do
				local acc, h = standin(kind, att)
				local rig = R6Rig.build({ hair = Looks.DEFAULT.hair, hairDye = dye }, { weapon = false, hair = acc })
				local head = rig:FindFirstChild("Head")
				local label = string.format("%s on its %s, %s", kind, att, dye)
				local ok, d = seated(head, h)
				if acc.Parent ~= rig or rig:FindFirstChild("HairShell") or not ok then
					table.insert(unseated, string.format("%s (%.3f off)", label, d))
				end
				local sm = h:FindFirstChildOfClass("SpecialMesh")
				local sa = h:FindFirstChildOfClass("SurfaceAppearance")
				if sm and not (near(sm.Scale, SCALE) and near(sm.Offset, OFFSET)) or not near(h.Size, V3.new(1.45, 1.1, 1.55)) then
					table.insert(unseated, label .. " (rescaled on a head its own size)")
				end
				if dye == "natural" then
					-- (undyed: as it was made)
					local same = sameColor(h.Color, GREY)
					if sm then
						same = same and sm.TextureId == (if kind == "textured" then TEX else "") and near(sm.VertexColor, V3.one)
					end
					if kind == "surface" then
						same = same and sa ~= nil
					elseif kind == "meshtex" then
						same = same and h.TextureID == TEX
					end
					if not same then
						table.insert(natural, label)
					end
				else
					-- (dyed: its texture kept and tinted; only a MeshPart's own texture, which nothing tints, flattened)
					local ok2 = sameColor(h.Color, jet)
					if kind == "textured" then
						ok2 = ok2 and sm.TextureId == TEX and near(sm.VertexColor, V3.new(jet.R, jet.G, jet.B))
					elseif kind == "plain" then
						ok2 = ok2 and near(sm.VertexColor, V3.one)
					elseif kind == "surface" then
						ok2 = ok2 and sa ~= nil and sameColor(sa.Color, jet)
					elseif kind == "meshtex" then
						ok2 = ok2 and h.TextureID == ""
						table.insert(flat, kind)
					end
					if not ok2 then
						table.insert(dyed, label)
					end
				end
			end
		end
	end
	-- (under a lid, a catalog cut can't be cut to the hat: its block style stands in)
	do
		local acc = standin("textured")
		local rig = R6Rig.build({ hair = Looks.DEFAULT.hair, hairDye = "jet", extra = "beanie" }, { weapon = false, hair = acc })
		if acc.Parent == rig or not rig:FindFirstChild("HairShell") then
			table.insert(lidded, "beanie")
		end
	end
	check(#unseated == 0, string.format("catalog hair (%d makes, on its hair or its hat attachment) sits where it was made to on the classic head: its attachment on the head's, its size as made", #KINDS), first(unseated))
	check(#natural == 0, "catalog hair undyed (\"natural\") keeps its own texture and colour", first(natural))
	check(#dyed == 0 and #flat == 2, "a dye tints catalog hair's texture (a SpecialMesh's VertexColor, a SurfaceAppearance's Color); only a MeshPart's own TextureID, which nothing tints, gives way to the flat dye", first(dyed))
	check(#lidded == 0, "under a lid, catalog hair gives way to its block style", first(lidded))
	-- (on a head of another size, scaled to it once: its mesh, its size and its attachment's offset)
	do
		local m = I.new("Model")
		local head = I.new("Part")
		head.Name = "Head"
		head.Size = V3.new(1.5, 1.5, 1.5)
		head.CFrame = CF.new(0, 4.6, 0)
		local hm = I.new("SpecialMesh")
		hm.MeshType = Enum.MeshType.Head
		hm.Parent = head
		local t = I.new("Attachment")
		t.Name = "HairAttachment"
		t.Position = V3.new(0, 0.72, 0)
		t.CFrame = CF.new(0, 0.72, 0)
		t.Parent = head
		head.Parent = m
		local acc, h = standin("textured")
		local k = R6Rig.headScale(head)
		local worn = R6Rig.wearHair(m, acc, "natural")
		R6Rig.wearHair(m, acc, "natural")
		local sm = h:FindFirstChildOfClass("SpecialMesh")
		local ok, d = seated(head, h)
		check(worn and math.abs(k - 1.2) < 1e-3 and near(sm.Scale, SCALE * k) and near(sm.Offset, OFFSET * k) and near(h.Size, V3.new(1.45, 1.1, 1.55) * k)
			and near(h:FindFirstChild("HairAttachment").CFrame.Position, ATT * k) and ok,
			string.format("on a head 1.2 times the classic one, catalog hair is scaled to it once (its mesh %.3f, its size and its attachment's offset) and seated (%.3f off)", sm.Scale.X / SCALE.X, d))
	end

	-- 13c. the block hair: every style built from Roblox's own shapes, inside its part budget, with
	-- the kit's sculpted cut drawn over it, none on the eyes or the mouth; each sculpted cut its own
	local BUDGET = 20
	local over, assets, unlinked, onFace, counts = {}, {}, {}, {}, {}
	-- (the eyes, and the mouth: points on the face, rays from straight ahead)
	local FACE = R6Rig.FACE
	local rays = {}
	for _, s in { -1, 1 } do
		for _, du in { -0.11, -0.05, 0, 0.05, 0.11 } do
			for _, dy in { -0.13, -0.06, 0, 0.06, 0.13 } do
				table.insert(rays, { u = s * (FACE.eyeU + du), y = FACE.eyeY + dy })
			end
		end
	end
	for _, u in { -0.12, 0, 0.12 } do
		for _, y in { -0.4, -0.32, -0.24 } do
			table.insert(rays, { u = u, y = y })
		end
	end
	local function blocks(head: any, p: any): boolean
		local rel = head.CFrame:ToObjectSpace(p.CFrame)
		local kind, h = R6Rig.pieceShape(p)
		local dir = rel:VectorToObjectSpace(V3.zAxis)
		local d = V3.new(dir.X / h.X, dir.Y / h.Y, dir.Z / h.Z)
		for _, q in rays do
			local ang = q.u / FACE.radius
			local x, z = (FACE.radius + 0.012) * math.sin(ang), -(FACE.radius + 0.012) * math.cos(ang)
			local o = rel:PointToObjectSpace(V3.new(x, q.y, -3))
			local t = R6Rig.enterShape(kind, V3.new(o.X / h.X, o.Y / h.Y, o.Z / h.Z), d)
			if t and -3 + t < z - 0.002 then
				return true
			end
		end
		return false
	end
	local function headIn(m: any): any
		local head = I.new("Part")
		head.Name = "Head"
		head.Size = V3.new(1.25, 1.25, 1.25)
		head.CFrame = CF.new(0, 4.5, 0)
		head.Parent = m
		return head
	end
	for _, name in R6Rig.BLOCK_ORDER do
		local m = I.new("Model")
		local head = headIn(m)
		R6Rig.blockHair(m, head, name, Color3.fromRGB(70, 46, 32))
		local n = 0
		for _, c in m:GetChildren() do
			if c ~= head then
				n += 1
				if not (c:IsA("Part") or c:IsA("WedgePart")) then
					table.insert(assets, string.format("%s: %s is a %s", name, c.Name, c.ClassName))
				end
				for _, d in c:GetDescendants() do
					if d:IsA("SpecialMesh") and (d.MeshType == Enum.MeshType.FileMesh or d.MeshId ~= "" or d.TextureId ~= "") then
						table.insert(assets, string.format("%s: %s has a mesh file", name, c.Name))
					end
				end
				if c.Name ~= "HairShell" and c.Transparency < 1 and blocks(head, c) then
					table.insert(onFace, string.format("%s: %s", name, c.Name))
				end
				-- (what the kit draws over it: the sculpted hair, or a feature piece of the style's own)
				local by = c:GetAttribute("CoveredBy")
				if by ~= nil and (type(by) ~= "string" or not m:FindFirstChild(by)) then
					table.insert(unlinked, string.format("%s: %s covered by %s", name, c.Name, tostring(by)))
				end
			end
		end
		table.insert(counts, string.format("%s %d", name, n))
		if n > BUDGET then
			table.insert(over, string.format("%s (%d)", name, n))
		end
		-- (standing in for one of the kit's sculpted cuts: every piece hidden under it once it's drawn)
		local mk = I.new("Model")
		local hk = headIn(mk)
		R6Rig.blockHair(mk, hk, name, Color3.fromRGB(70, 46, 32), "hair_messy")
		for _, c in mk:GetChildren() do
			if c ~= hk and c.Name ~= "HairShell" and c:GetAttribute("CoveredBy") ~= "HairShell" then
				table.insert(unlinked, string.format("%s: %s", name, c.Name))
			end
		end
	end
	check(#assets == 0, string.format("the %d block hair styles are built from Roblox's own shapes (Parts, wedges, balls, cylinders, SpecialMesh's built-in shapes), no mesh or texture files", #R6Rig.BLOCK_ORDER), first(assets))
	check(#over == 0, string.format("every block hair style keeps to %d parts (%s)", BUDGET, table.concat(counts, ", ")), first(over))
	check(#unlinked == 0, "a block hair piece's detail is hidden under the kit's piece it stands in for (CoveredBy: the sculpted hair or one of the style's features), and under one of the kit's sculpted cuts every piece is (CoveredBy HairShell)", first(unlinked))
	check(#onFace == 0, "no block hair piece in front of the eyes or the mouth", first(onFace))
	-- every haircut falls back to a block style, and each of the kit's sculpted cuts to its own
	local noStyle, shared, by = {}, {}, {}
	for _, h in Looks.HAIR do
		if h.fallback ~= "none" and not R6Rig.BLOCK_STYLES[h.fallback or ""] then
			table.insert(noStyle, string.format("%s (%s)", tostring(h.id), tostring(h.fallback)))
		end
		if h.kit then
			if by[h.fallback] then
				table.insert(shared, string.format("%s and %s: %s", by[h.fallback], tostring(h.id), h.fallback))
			end
			by[h.fallback] = tostring(h.id)
		end
	end
	check(#noStyle == 0, "every haircut in Looks.HAIR falls back to a block hair style", first(noStyle))
	check(#shared == 0, "each of the kit's sculpted cuts has its own block style, close to it", first(shared))
end

print(if failures == 0 then "\nThe player's model, its gear tiers, its rank, its effects, its animation and what it wears: all good." else string.format("\n%d check(s) failed.", failures))
process.exit(if failures == 0 then 0 else 1)
