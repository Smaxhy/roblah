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
local MeshLibrary = Loader.require(shared.Hunter.MeshLibrary)
local Weapons = Loader.require(shared.Hunter.Weapons)
local Accessories = Loader.require(shared.Hunter.Accessories)
local PlayerFx = Loader.require(client.PlayerFx)
local PlayerAnim = Loader.require(client.PlayerAnim)

local BODY = { HumanoidRootPart = true, Torso = true, Head = true, ["Left Arm"] = true, ["Right Arm"] = true, ["Left Leg"] = true, ["Right Leg"] = true, FacePlate = true }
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
	for _, cls in Looks.CLASSES do
		local parts = {}
		for r = 1, 6 do
			local g = Looks.gearSet(cls.id, r)
			if not g then
				table.insert(bad, cls.id .. " has no set at " .. LETTERS[r])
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
			if n > 62 then
				table.insert(budget, g.id .. " " .. n)
			end
			local lit = glowing(rig)
			if r >= 5 and lit < 4 then
				table.insert(glow, g.id .. " has " .. lit .. " glowing pieces")
			end
		end
		if parts[1] and parts[6] and parts[6] < parts[1] + 12 then
			table.insert(grow, string.format("%s: E %d parts, S %d", cls.id, parts[1], parts[6]))
		end
	end
	check(count == 36 and #bad == 0, string.format("every class has a whole gear set at every rank, E to S (%d sets), that builds", count), first(bad))
	check(#budget == 0, string.format("every gear set stays within 62 pieces over the body, and draws at most 160 parts with no kit (worst %s, %d)", worstId, worstShown), first(budget))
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
			if look.armor ~= g.look.armor then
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
		for _, plate in model:GetChildren() do
			if plate.Name == "FacePlate" and plate:FindFirstChild("Glow") ~= nil then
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
			-- the face: three plates (the middle, an eye each), Frames only (nothing to upload)
			local zones = {}
			for _, p in rig:GetChildren() do
				if p.Name == "FacePlate" then
					local z = p:GetAttribute("FaceZone")
					zones[z] = (zones[z] or 0) + 1
					for _, g in p:GetDescendants() do
						if not (g:IsA("SurfaceGui") or g:IsA("Frame") or g:IsA("UICorner") or g:IsA("UIStroke") or g:IsA("PointLight") or g:IsA("WeldConstraint")) then
							table.insert(faces, tag .. " look " .. i .. ": a " .. g.ClassName .. " on the face")
						end
					end
				end
			end
			if zones.C ~= 1 or zones.L ~= 1 or zones.R ~= 1 then
				table.insert(faces, tag .. " look " .. i .. ": the face isn't its three plates")
			end
		end
	end
	MeshLibrary.setKit(nil)
	check(#bad == 0, string.format("no hand, fist, nose or ear on any character: no such part, no hand_*, face_nose, body_head or ear mesh (%d rigs, with the kit and without)", rigs), first(bad))
	check(#heads == 0, "the Head is the classic round Roblox head (a SpecialMesh Head), with the kit and without", first(heads))
	check(#faces == 0, "the face is drawn in Frames, UICorner and UIStroke only, on its three plates", first(faces))
	local unused = {}
	for _, r in MeshLibrary.ROLES do
		-- (a monster's hand_beast is a monster's; a person has none)
		if r == "hand_r" or r == "hand_l" or string.sub(r, 1, 10) == "hand_rest_" or r == "face_nose" or r == "body_head" then
			table.insert(unused, r)
		end
	end
	check(#unused == 0 and kitJson ~= nil and kitJson.roles.hand_r == nil and kitJson.roles.face_nose == nil and kitJson.roles.body_head == nil and kitJson.roles.arm_cap ~= nil,
		"the kit has no hand, nose or sculpted head (and has the cap over the arm's end)", first(unused))

	-- the plates sit on the head's curve: each touches it at its middle and its edges stay close
	local fit = {}
	local rig = R6Rig.build({ face = "calm" }, { weapon = false })
	local head = rig:FindFirstChild("Head") :: BasePart
	local R = R6Rig.FACE.radius
	for _, p in rig:GetChildren() do
		if p.Name == "FacePlate" and p:IsA("BasePart") then
			local front = p.CFrame * roblox.CFrame.new(0, 0, -p.Size.Z / 2)
			for _, dx in { 0, -p.Size.X / 2, p.Size.X / 2 } do
				local at = head.CFrame:PointToObjectSpace((front * roblox.CFrame.new(dx, 0, 0)).Position)
				local d = math.sqrt(at.X * at.X + at.Z * at.Z)
				if d < R or d > R + 0.06 then
					table.insert(fit, string.format("%s at %.2f: %.3f from the head's axis", tostring(p:GetAttribute("FaceZone")), dx, d))
				end
			end
		end
	end
	check(#fit == 0, string.format("the face sits on the round head's curve: every plate touches it and no edge stands more than 0.06 off it (radius %.3f)", R), first(fit))

	-- every expression, in three eye colours and glowing: the eyes (a white, an iris in the eye's
	-- colour with a pupil and two highlights, the lash line, the brow) and the mouth; and no two
	-- expressions are drawn the same
	local missing, sigs, same = {}, {}, {}
	local function frames(g: Instance?): { any }
		local out = {}
		if g then
			for _, f in g:GetDescendants() do
				if f:IsA("Frame") then
					table.insert(out, f)
				end
			end
		end
		return out
	end
	local exprs = 0
	for _, fdef in Looks[Looks.FIELDS.face] do
		for _, eyes in { "brown", "blue", "green" } do
			for _, glow in { "none", "blue" } do
				exprs += 1
				local m = R6Rig.build({ face = fdef.id, eyes = eyes, eyeGlow = glow }, { weapon = false })
				local plates = {}
				for _, p in m:GetChildren() do
					if p.Name == "FacePlate" then
						plates[p:GetAttribute("FaceZone")] = p
					end
				end
				local label = fdef.id .. "/" .. eyes .. "/" .. glow
				local eyeRgb = Looks.color("EYES", eyes)
				for _, z in { "L", "R" } do
					local p = plates[z]
					local fs = frames(p and p:FindFirstChild("Face"))
					local whites, irisOk, pupils, highlights = 0, false, 0, 0
					for _, f in fs do
						if f.ClipsDescendants then
							whites += 1
							local iris = f:FindFirstChildOfClass("Frame")
							if iris and iris:FindFirstChildOfClass("UIStroke") then
								for _, c in iris:GetChildren() do
									if c:IsA("Frame") then
										local col = c.BackgroundColor3
										if eyeRgb and glow == "none" and math.abs(col.R * 255 - eyeRgb[1]) < 1.5 and math.abs(col.G * 255 - eyeRgb[2]) < 1.5 and math.abs(col.B * 255 - eyeRgb[3]) < 1.5 then
											irisOk = true
										end
										if col.R < 0.1 and col.G < 0.1 and col.B < 0.1 then
											pupils += 1
										end
										if col.R > 0.99 and col.G > 0.99 and col.B > 0.99 then
											highlights += 1
										end
									end
								end
							end
						end
					end
					if glow ~= "none" then
						irisOk = #frames(p and p:FindFirstChild("Glow")) >= 2
						pupils = 1
					end
					if whites ~= 1 or not irisOk or pupils < 1 or highlights < 2 or #fs < 14 then
						table.insert(missing, string.format("%s %s: %d frames, white %d, iris %s, pupil %d, highlights %d", label, z, #fs, whites, tostring(irisOk), pupils, highlights))
					end
				end
				local mouth = frames(plates.C and plates.C:FindFirstChild("Face"))
				if #mouth < 3 then
					table.insert(missing, label .. ": the mouth (" .. #mouth .. " frames)")
				end
				if eyes == "brown" and glow == "none" then
					local parts = {}
					for _, z in { "L", "C" } do
						for _, f in frames(plates[z] and plates[z]:FindFirstChild("Face")) do
							table.insert(parts, string.format("%.3f,%.3f,%.3f,%.3f,%.0f", f.Position.X.Scale, f.Position.Y.Scale, f.Size.X.Scale, f.Size.Y.Scale, f.Rotation))
						end
					end
					local sig = table.concat(parts, "|")
					if sigs[sig] then
						table.insert(same, fdef.id .. " = " .. sigs[sig])
					end
					sigs[sig] = fdef.id
				end
			end
		end
	end
	check(#missing == 0, string.format("every expression draws its eyes (a white, an iris in the eye's colour, a pupil, two highlights, the lashes, a brow) and its mouth, in three eye colours and glowing (%d faces)", exprs), first(missing))
	check(#same == 0, "no two expressions are drawn the same", first(same))

	-- weapons: held at the bottom of the arm, where Roblox's RightGripAttachment is (no fist):
	-- every weapon has a piece within reach of the grip point of the arm that holds it, but a
	-- shield strapped on the forearm's side (against the arm) and the spell-books and stones that
	-- float round the hand by design (Weapons: "Floating Grimoire", runestones that orbit)
	local FLOATS = { codex = true, runestones = true }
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
					local host = wc and wc.Part0
					local under = host and host:FindFirstChildOfClass("WeldConstraint")
					if host and (host == arm or (host:GetAttribute("WeaponPiece") and under and under.Part0 == arm)) then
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
					if nearest > 0.45 and not beside and not FLOATS[w.family] then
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

print(if failures == 0 then "\nThe player's model, its gear tiers, its rank, its effects, its animation and what it wears: all good." else string.format("\n%d check(s) failed.", failures))
process.exit(if failures == 0 then 0 else 1)
