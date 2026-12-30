--[[
	THE PLAYER'S MODEL (BitLeveling): the gear tiers, the new pieces and their meshes, the rank's
	presence, the effects on a Hunter's body and the animation layered over Roblox's own, on
	@lune/roblox instances (real classes and property names):
		lune run tests/player_look_check
	  1. every class has a whole gear set at every rank, E to S: valid pieces, its own tier armour,
	     a set that builds, stays inside the triangle budget, glows from A, grows from E to S, and is
	     put together from its own pieces (no two sets of a class are the same shapes)
	  2. every haircut is a mesh in the kit, in the box R6Rig places it by, and a catalog hair's saved
	     id gives a sculpted cut
	  4. the sets resolve: "wear my class" and a look's gear = "rank" give the set of the rank, NPC
	     Hunters of a class and rank wear it, and old looks are unchanged
	  5. the rank shows: the aura grows from E to S in the class's colour, wisps from B, sparks at S;
	     "plain", civilians and the unawakened show none; the eyes glow only when the look asks
	  6. every effect plays, honours the 3D effects setting, and cleans up after itself
	  7. every weapon family has a stance and every weapon style a swing
	  8. the animation layer moves the joints, never touches Transform, and puts every joint back
	  9. what it wears: accessories in eight slots (head, face, neck, ears, wrists, hands, waist,
	     back) with stable ids, each a modelled piece; the second ring and bracer go on the left
	 10. builds and figures: every build and the feminine figure change the size of the body and of
	     what's worn over it
	 11. no hands, the round head, no nose, no ears: no fist, hand, nose or ear part and no hand_*,
	     face_nose, body_head or ear mesh on any character; the Head is the classic round Roblox head;
	     the face is thin parts on its curve, with eyes and a mouth for every expression, drawn
	     (anime) or printed; every weapon is held at the bottom of the arm
	 13. the block hair (what shows where the meshes can't be built): Roblox's own shapes only, at
	     most 20 parts each, off the eyes and mouth
	(what's worn on the head over every haircut is tests/hair_fit_check; that every option builds
	only modelled pieces, tests/one_body_check)
]]
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local Loader = require("./loader")
local I = roblox.Instance
-- (client/PlayerFx listens for another rank or colour on a body that walks on; nothing here changes one)
pcall(roblox.implementMethod, "Instance", "GetAttributeChangedSignal", function()
	return { Connect = function()
		return { Disconnect = function() end }
	end }
end)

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
local Garb = Loader.require(shared.Hunter.Garb)
local PlayerFx = Loader.require(client.PlayerFx)
local PlayerAnim = Loader.require(client.PlayerAnim)

local BODY = { HumanoidRootPart = true, Torso = true, Head = true, ["Left Arm"] = true, ["Right Arm"] = true, ["Left Leg"] = true, ["Right Leg"] = true, FaceBit = true, BodyFill = true }
-- the modelled pieces it wears, a name each ("w_coat.main"), and the triangles of all its meshes
local function pieces(model): ({ [string]: number }, number)
	local set, n = {}, 0
	for _, d in model:GetDescendants() do
		local g = d:GetAttribute("GarbMesh")
		if type(g) == "string" and not d:GetAttribute("GarbBody") then
			local base = string.match(g, "^([^~]+)")
			if not set[base] then n += 1 end
			set[base] = (set[base] or 0) + 1
		end
	end
	return set, n
end
local function extraParts(model): number
	local n = 0
	for _, d in model:GetDescendants() do
		if d:GetAttribute("GarbMesh") and not d:GetAttribute("GarbBody") then n += 1 end
	end
	return n
end
local function glowing(model): number
	local n = 0
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Material == roblox.Enum.Material.Neon and (d.Transparency < 0.9 or d:GetAttribute("GarbMesh")) and string.sub(d.Name, 1, 6) ~= "Weapon" then
			n += 1
		end
	end
	return n
end
local LETTERS = { "E", "D", "C", "B", "A", "S" }

local kitJson = if fs.isFile("tools/blender/out/kit.json") then serde.decode("json", fs.readFile("tools/blender/out/kit.json")) else nil
local meshJson = if fs.isFile("tools/blender/out/kit_mesh.json") then serde.decode("json", fs.readFile("tools/blender/out/kit_mesh.json")) else nil
local kit = I.new("Model")
kit.Name = MeshLibrary.KIT_NAME
for _, role in MeshLibrary.ROLES do
	local m = I.new("MeshPart")
	m.Name = role
	m.Parent = kit
end
-- every triangle a player's figure draws: the body, the clothes and gear, and the haircut (at most
-- 3600 in the pack: tools/blender/pack_kit.py)
local BUDGET = 36000
local function triangles(model): number
	local n = 0
	for _, d in model:GetDescendants() do
		local g, r = d:GetAttribute("GarbMesh"), d:GetAttribute("KitRole")
		if type(g) == "string" then
			local name, slot = string.match(g, "^([^~%.]+)%.([^~]+)")
			for _, e in Garb.info(name) or {} do
				if type(e) == "table" and e[1] == slot then n += e[6] end
			end
		elseif type(r) == "string" and d:IsA("MeshPart") and kitJson and kitJson.roles[r] then
			n += math.min(kitJson.roles[r].tris, 3600)
		end
	end
	return n
end

-- ── 1. the gear tiers ──
MeshLibrary.setKit(kit)
do
	local bad, budget, glow, grow, same = {}, {}, {}, {}, {}
	local count, worstShown, worstId = 0, 0, ""
	-- (each class's lines: Looks.GEAR_LINES; a set at every rank in each)
	for _, cls in Looks.CLASSES do
		local seen = {}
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
					table.insert(bad, g.id .. " doesn't wear its class's tier armor")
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
				local tris = triangles(rig)
				parts[r] = tris
				if tris > worstShown then
					worstShown, worstId = tris, g.id
				end
				if tris > BUDGET then
					table.insert(budget, g.id .. " " .. tris)
				end
				local set = pieces(rig)
				local names = {}
				for k in set do table.insert(names, k) end
				table.sort(names)
				local sig = table.concat(names, " ")
				if seen[sig] then
					table.insert(same, g.id .. " = " .. seen[sig])
				end
				seen[sig] = g.id
				local lit = glowing(rig)
				if r >= 5 and lit < 1 then
					table.insert(glow, g.id .. " has " .. lit .. " glowing pieces")
				end
			end
			if parts[1] and parts[6] and parts[6] < parts[1] * 1.15 then
				table.insert(grow, string.format("%s (line %d): E %d triangles, S %d", cls.id, style, parts[1], parts[6]))
			end
		end
	end
	check(count == 108 and #bad == 0, string.format("every class has three lines of gear sets, a whole set at every rank, E to S (%d sets), that build", count), first(bad))
	check(#budget == 0, string.format("every gear set stays under %d triangles, hair and body and all (worst %s, %d)", BUDGET, worstId, worstShown), first(budget))
	check(#glow == 0, "A and S sets have a lit piece", first(glow))
	check(#grow == 0, "each class's gear grows from E to S (S is modeled with more)", first(grow))
	check(#same == 0, "no two of a class's sets are the same pieces recoloured", first(same))
end

MeshLibrary.setKit(nil)

-- ── 2. the haircuts ──
do
	-- every cut in the creator is a mesh of its own (no two entries share one), packed with the clothes
	-- (Hunter/GarbPack) and small enough to wear; every saved catalog id has one
	local Garb = Loader.require(shared.Hunter.Garb)
	local hairs, seen, bad, most = 0, {}, {}, 0
	for _, h in Looks.HAIR do
		if h.id == 0 then continue end
		hairs += 1
		local e = h.kit and Garb.row(h.kit .. ".main")
		if not e then
			table.insert(bad, tostring(h.id) .. ": no mesh " .. tostring(h.kit))
			continue
		end
		if seen[h.kit] then table.insert(bad, h.name .. " is " .. seen[h.kit] .. " again") end
		seen[h.kit] = h.name
		most = math.max(most, e[6])
		if e[6] > 6800 then table.insert(bad, h.name .. ": " .. e[6] .. " triangles") end
		local rig = R6Rig.build({ hair = h.id }, { weapon = false })
		local shell = rig:FindFirstChild("HairShell")
		if not shell or shell:GetAttribute("GarbMesh") ~= h.kit .. ".main" then table.insert(bad, h.name .. " doesn't show") end
	end
	check(#bad == 0 and hairs >= 130, string.format("%d haircuts, no two the same model, every one shows (at most %d triangles)", hairs, most), first(bad))
	-- a second colour, each way: it's in the paint of the mesh, and changes it
	local plain, tint = Garb.shape("hair_messy.main"), {}
	for _, m in Looks.HAIR_TINTS do
		if m.id == "none" then continue end
		local rig = R6Rig.build({ hair = "k_messy", hairDye = "jet", hairTint = m.id, hairDye2 = "white" }, { weapon = false })
		local shell = rig:FindFirstChild("HairShell")
		local text = shell and shell:GetAttribute("GarbTint")
		local s = text and Garb.shape("hair_messy.main", nil, text, shell.Color)
		local lit = 0
		for i = 1, (if s then s.nv else 0) do
			if s.col[i].R > 0.45 then lit += 1 end
		end
		local share = if s then lit / s.nv else 0
		if share < 0.04 or share > 0.75 then table.insert(tint, string.format("%s: %d%% of it", m.id, share * 100)) end
	end
	check(#tint == 0 and plain ~= nil, "dyed tips, streaks and the rest each color some of the hair, not all", first(tint))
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
			local want, have = pieces(R6Rig.build(wears, { rank = r, class = cls.id, weapon = false })), pieces(rig)
			for k in want do
				if not have[k] then
					table.insert(bad, g.id .. ": a look with gear = rank doesn't show " .. k)
				end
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
	for k in pieces(plain) do
		if string.sub(k, 1, 2) == "a_" then
			table.insert(bad, "an unawakened life wears gear: " .. k)
		end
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
			if bit:GetAttribute("Face") and string.find(bit:GetAttribute("GarbMesh") or "", "^fe_.*%.iris") and bit.Material == roblox.Enum.Material.Neon then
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
			if glowFace(rig) then
				table.insert(bad, cls.id .. " " .. LETTERS[r] .. ": the eyes glow, and the look didn't ask for it")
			end
			if rig:GetAttribute("PresenceRank") ~= r or typeof(rig:GetAttribute("PresenceColor")) ~= "Color3" then
				table.insert(bad, cls.id .. " " .. LETTERS[r] .. ": no PresenceRank / PresenceColor for the client")
			end
		end
		-- (in the class's colour)
		local c = R6Rig.presence(cls.id, 6)
		local want = Looks.find("CLASSES", cls.id).color
		if math.abs(c.R * 255 - want[1]) > 2 or math.abs(c.G * 255 - want[2]) > 2 then
			table.insert(bad, cls.id .. "'s aura isn't its color")
		end
	end
	if not glowFace(R6Rig.build({ top = "tee", eyeGlow = "blue" }, { weapon = false })) then
		table.insert(bad, "a glow picked for the eyes doesn't show")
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
	check(#bad == 0, "the rank shows: the aura grows E to S in the class's color, wisps from B, sparks at S; the eyes glow only when the look asks; plain, civilians and the unawakened show none", first(bad))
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
	-- (a body's light has no part any more, client/FxShipped: the ghosts, the outlines and the running ones count)
	if busy.live == 0 or busy.highlights == 0 then
		table.insert(bad, string.format("nothing was out while the effects played (%d running, %d ghosts, %d outlines)", busy.live, busy.ghosts, busy.highlights))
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
	-- (a rune is light now, no part: client/CombatFx.asLight is asked for each piece)
	local CF_ = Loader.require(client.CombatFx)
	local was, asked = CF_.asLight, 0
	CF_.asLight = function(...)
		asked += 1
		return was(...)
	end
	PlayerFx.runes(m)
	local lite = asked + PlayerFx.counts().parts
	settle(3)
	asked, PlayerFx.forceQuality = 0, "full"
	PlayerFx.runes(m)
	local full = asked + PlayerFx.counts().parts
	settle(3)
	CF_.asLight = was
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
	check(#bad == 0, "every effect plays (charge, runes, afterimages, dust, splashes, flinch, level-up, awakening, guard, trails, the low pulse), honors Full / Lite / Off, and cleans up", first(bad))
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
		-- (an Animator holds a pose on these joints: what a leftover one gets is tests/anim_check's)
		local heldWas = PlayerAnim.animating
		PlayerAnim.animating = function() return true end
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
		PlayerAnim.animating = heldWas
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

	-- drawn: a second ring or bracer on the left; earrings in pairs; every accessory is a modelled
	-- piece of its own, and a wardrobe piece puts its piece of the look on
	local drawn = {}
	local function side(ids: { string }): { [string]: { [string]: boolean } }
		local rig = R6Rig.build({ accessories = ids }, { rank = 3, weapon = false })
		local on = {}
		for _, p in rig:GetDescendants() do
			local g = p:GetAttribute("GarbMesh")
			local w = type(g) == "string" and p:FindFirstChildOfClass("WeldConstraint")
			if w then
				local name = string.match(g, "^([^%.]+)")
				on[name] = on[name] or {}
				on[name][w.Part0.Name] = true
			end
		end
		return on
	end
	local one, two = side({ "acc_iron_knuckle_ring", "acc_brawler_bracer" }), side({ "acc_iron_knuckle_ring", "acc_jade_ring", "acc_brawler_bracer", "acc_ember_bracelet" })
	local right, left = 0, 0
	for name, limbs in two do
		if string.sub(name, 1, 2) == "j_" then
			if limbs["Right Arm"] then right += 1 end
			if limbs["Left Arm"] then left += 1 end
		end
	end
	if right < 2 or left < 2 then
		table.insert(drawn, string.format("two rings and two bracers: %d pieces on the right arm, %d on the left", right, left))
	end
	for name, limbs in one do
		if string.sub(name, 1, 2) == "j_" and limbs["Left Arm"] then
			table.insert(drawn, name .. " alone is on the left")
		end
	end
	for _, a in Accessories.list do
		local plain = pieces(R6Rig.build({ top = "tee" }, { rank = 3, weapon = false }))
		local worn = pieces(R6Rig.build({ top = "tee", accessories = { a.id } }, { rank = 3, weapon = false }))
		local more = false
		for k in worn do
			more = more or not plain[k]
		end
		if not more then
			table.insert(drawn, a.id .. " puts nothing on")
		end
	end
	check(#drawn == 0, "every accessory shows (a modeled piece of its own, or a piece of the wardrobe), a second ring or bracer on the left", first(drawn))

	-- six at once on the heaviest gear set stays inside the budget (parts with no kit, triangles
	-- with it)
	local heavy = { "acc_mana_wings", "acc_dawn_diadem", "acc_moonstone_locket", "acc_pearl_drops", "acc_war_vambraces", "acc_last_light_ring" }
	local look = Looks.applyPreset(Looks.DEFAULT, "tier_healer_s")
	look.accessories = heavy
	MeshLibrary.setKit(kit)
	local tris = triangles(R6Rig.build(look, { rank = 6, class = "healer", weapon = false }))
	MeshLibrary.setKit(nil)
	check(tris > 0 and tris <= BUDGET + 4000, string.format("six accessories on a whole S set: %d triangles (%d at most)", tris, BUDGET + 4000))
end

-- ── 10. builds and figures ──
do
	local bad = {}
	-- (how wide and deep the body and a worn coat are, over every piece on the torso, arms and legs)
	local function measure(look: any): (number, number, number)
		local rig = R6Rig.build(look, { rank = 3, weapon = false })
		local chest, arm, coat = 0, 0, 0
		for _, p in rig:GetDescendants() do
			local g = p:GetAttribute("GarbMesh")
			if type(g) == "string" then
				if string.sub(g, 1, 10) == "body_torso" then chest = math.max(chest, p.Size.X) end
				if string.sub(g, 1, 8) == "body_arm" then arm = math.max(arm, p.Size.X) end
				if string.sub(g, 1, 2) == "w_" and string.find(g, "main", 1, true) then coat = math.max(coat, p.Size.X) end
			end
		end
		return chest, arm, coat
	end
	local lastChest, lastCoat = 0, 0
	for _, b in { "slim", "regular", "athletic", "broad", "heavy" } do
		local chest, arm, coat = measure({ top = "trench", build = b })
		if chest <= lastChest + 0.02 or coat <= lastCoat + 0.02 or arm <= 0 then
			table.insert(bad, string.format("%s: chest %.2f, coat %.2f (the one before: %.2f, %.2f)", b, chest, coat, lastChest, lastCoat))
		end
		lastChest, lastCoat = chest, coat
		local fChest = measure({ top = "trench", build = b, figure = "feminine" })
		if fChest >= chest - 0.02 then
			table.insert(bad, b .. ": the feminine figure isn't narrower")
		end
	end
	check(#bad == 0, "slim, regular, athletic, broad and heavy each change the body and the coat over it, and the feminine figure is narrower at each", first(bad))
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
				if p:GetAttribute("Face") and p:IsA("BasePart") then
					bits += 1
					if p:GetAttribute("KitRole") then
						table.insert(faces, tag .. " look " .. i .. ": a face piece (" .. tostring(p:GetAttribute("GarbMesh")) .. ") was dressed by the kit")
					end
					local wc = p:FindFirstChildOfClass("WeldConstraint") or p:FindFirstChildOfClass("Weld")
					if not (wc and wc.Part0 == head) then
						table.insert(faces, tag .. " look " .. i .. ": a face piece not welded to the head")
					end
				elseif p:IsA("SurfaceGui") or p:IsA("Decal") then
					table.insert(faces, tag .. " look " .. i .. ": a " .. p.ClassName .. " on " .. p.Parent.Name)
				end
			end
			-- (eyes, two brows, a mouth)
			if bits < 4 then
				table.insert(faces, tag .. " look " .. i .. ": the face is " .. bits .. " pieces")
			end
		end
	end
	MeshLibrary.setKit(nil)
	check(#bad == 0, string.format("no hand, fist, nose or ear on any character: no such part, no hand_*, face_nose, body_head or ear mesh (%d rigs, with the kit and without)", rigs), first(bad))
	check(#heads == 0, "the Head is the classic round Roblox head (a SpecialMesh Head), with the kit and without", first(heads))
	check(#faces == 0, "the face is modeled pieces welded to the head (no SurfaceGui: a viewport shows it)", first(faces))
	local unused = {}
	for _, r in MeshLibrary.ROLES do
		-- (a monster's hand_beast is a monster's; a person has none)
		if r == "hand_r" or r == "hand_l" or string.sub(r, 1, 10) == "hand_rest_" or r == "face_nose" or r == "body_head" then
			table.insert(unused, r)
		end
	end
	check(#unused == 0 and kitJson ~= nil and kitJson.roles.hand_r == nil and kitJson.roles.face_nose == nil and kitJson.roles.body_head == nil,
		"the kit has no hand, nose or sculpted head", first(unused))

	-- the face's pieces sit on the head's curve: each one's middle just off it, none sunk into it
	-- and none standing off it
	local fit = {}
	local rig = R6Rig.build({ face = "calm" }, { weapon = false })
	local head = rig:FindFirstChild("Head") :: BasePart
	local R = R6Rig.FACE.radius
	for _, p in rig:GetChildren() do
		if p:GetAttribute("Face") and p:IsA("BasePart") then
			-- (a piece is bent round the head: its front face just off it, and none of it past the ears)
			local at = head.CFrame:PointToObjectSpace(p.CFrame.Position)
			local front = p.Size.Z / 2 - at.Z
			if at.Z > 0 or front > R + 0.07 or front < R - 0.2 then
				table.insert(fit, string.format("%s at (%.2f, %.2f): its front %.3f out", tostring(p:GetAttribute("GarbMesh")), at.X, at.Y, front))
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
				local has: { [string]: any } = {}
				local parts, brows, mouth = {}, 0, 0
				for _, p in m:GetChildren() do
					local g = p:GetAttribute("Face") and p:GetAttribute("GarbMesh")
					if type(g) == "string" then
						local at = head.CFrame:PointToObjectSpace(p.CFrame.Position)
						local two = string.sub(g, 1, 3)
						if two == "fe_" then has[string.match(string.match(g, "^([^~]+)"), "%.(.+)$")] = p end
						if two == "fb_" then brows += 1 end
						if two == "fm_" then mouth += 1 end
						if eyes == "brown" and glow == "none" then
							local rx, ry, rz = head.CFrame:ToObjectSpace(p.CFrame):ToOrientation()
							table.insert(parts, string.format("%s %.3f,%.3f,%.3f,%.3f,%.3f", g, at.X, at.Y, p.Size.X, p.Size.Y, rz))
						end
					end
				end
				for _, k in { "iris", "iris2" } do
					local p = has[k]
					if not p or not (if glow ~= "none" then p.Material == roblox.Enum.Material.Neon else near(p.Color, eyeRgb)) then
						table.insert(missing, label .. ": its " .. k .. " isn't there in its color")
					end
				end
				if not has.white or not has.dark or brows ~= 2 or mouth < 1 then
					table.insert(missing, string.format("%s: white %s, lashes and pupils %s, brows %d, mouth %d", label, tostring(has.white ~= nil), tostring(has.dark ~= nil), brows, mouth))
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
	check(#missing == 0, string.format("every expression draws its eyes (a white, an iris in the eye's color, a pupil, two lights, the lashes, a brow) and its mouth, in three eye colors and glowing (%d faces)", exprs), first(missing))
	check(#same == 0, "no two expressions are drawn the same", first(same))
	do
		-- every shape of eyes, mouth, brow and mark is its own model, and each eye takes its own colour
		local Garb = Loader.require(shared.Hunter.Garb)
		local bad = {}
		for field, pre in { eyeShape = "fe_", mouth = "fm_", nose = "fn_", brows = "fb_", marks = "fk_" } do
			local seen = {}
			for _, o in Looks[Looks.FIELDS[field]] do
				if o.id == "none" or o.id == "auto" then continue end
				local m = R6Rig.build({ [field] = o.id, eyes = "blue", eyes2 = "gold" }, { weapon = false })
				local got = {}
				for _, p in m:GetChildren() do
					local g = p:GetAttribute("Face") and p:GetAttribute("GarbMesh")
					if type(g) == "string" and string.sub(g, 1, 3) == pre then
						table.insert(got, g)
						local e = Garb.row(string.match(g, "^([^~]+)"))
						if not e then table.insert(bad, field .. " " .. o.id .. ": no mesh " .. g) end
						if string.find(g, "%.iris2") and o.id ~= "void" and not near(p.Color, Looks.color("EYES", "gold")) then table.insert(bad, o.id .. ": the second eye isn't gold") end
					end
				end
				table.sort(got)
				local sig = table.concat(got, ",")
				if #got == 0 then table.insert(bad, field .. " " .. o.id .. " draws nothing") elseif seen[sig] then table.insert(bad, field .. " " .. o.id .. " = " .. seen[sig]) end
				seen[sig] = o.id
			end
		end
		check(#bad == 0, string.format("every choice is its own model: %d shapes of eyes, %d mouths, %d brows, %d marks", #Looks.EYE_SHAPES, #Looks.MOUTHS - 1, #Looks.BROWS, #Looks.MARKS - 1), first(bad))
		-- an old look keeps its face, or goes to the nearest
		local old = {}
		for _, w in { { { face = "print_smile" }, "dot", "p_smile" }, { { face = "print_lash" }, "dotlash", "p_lash" }, { { face = "stern", eyes = "serpent" }, "slit", "auto" }, { { face = "calm", eyes = "rose" }, "round", "auto" } } do
			local c = Looks.clean(w[1])
			if c.eyeShape ~= w[2] or c.mouth ~= w[3] then table.insert(old, string.format("%s: %s, %s", tostring(w[1].face), tostring(c.eyeShape), tostring(c.mouth))) end
		end
		check(#old == 0, "a look saved before keeps its printed face and its eyes", first(old))
	end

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

-- a block hair piece's shape in its box, as drawn: "ball" (a ball, or one stretched to its box by
-- its SpecialMesh), "box", "wedge" (a WedgePart: its slope down toward -Z) or "cyl" (along X); and
-- its half size
local function pieceShape(p: any): (string, any)
	local h = p.Size / 2
	if p:IsA("WedgePart") then
		return "wedge", h
	elseif p:IsA("Part") then
		local shape = p.Shape
		if shape == roblox.Enum.PartType.Ball then
			local d = math.min(h.X, h.Y, h.Z)
			return "ball", roblox.Vector3.new(d, d, d)
		elseif shape == roblox.Enum.PartType.Cylinder then
			local d = math.min(h.Y, h.Z)
			return "cyl", roblox.Vector3.new(h.X, d, d)
		end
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
-- where a line (o + t d, in a piece's unit box) first meets its shape: t, or nil
local function enterShape(kind: string, o: any, d: any): number?
	if kind == "ball" then
		local a, b, c = d:Dot(d), 2 * o:Dot(d), o:Dot(o) - 1
		local disc = b * b - 4 * a * c
		return if disc >= 0 then (-b - math.sqrt(disc)) / (2 * a) else nil
	end
	local t0, t1 = -math.huge, math.huge
	-- (keep n + t v <= 0)
	local function clip(n: number, v: number)
		if math.abs(v) < 1e-9 then
			if n > 0 then
				t0 = math.huge
			end
		elseif v > 0 then
			t1 = math.min(t1, -n / v)
		else
			t0 = math.max(t0, -n / v)
		end
	end
	clip(o.X - 1, d.X)
	clip(-o.X - 1, -d.X)
	if kind == "cyl" then
		local a, b, c = d.Y * d.Y + d.Z * d.Z, 2 * (o.Y * d.Y + o.Z * d.Z), o.Y * o.Y + o.Z * o.Z - 1
		if a < 1e-12 then
			if c > 0 then
				return nil
			end
		else
			local disc = b * b - 4 * a * c
			if disc < 0 then
				return nil
			end
			t0, t1 = math.max(t0, (-b - math.sqrt(disc)) / (2 * a)), math.min(t1, (-b + math.sqrt(disc)) / (2 * a))
		end
	else
		clip(o.Y - 1, d.Y)
		clip(-o.Y - 1, -d.Y)
		clip(o.Z - 1, d.Z)
		clip(-o.Z - 1, -d.Z)
		if kind == "wedge" then
			clip(o.Y - o.Z, d.Y - d.Z)
		end
	end
	return if t0 <= t1 then t0 else nil
end

print("== 13. the head's attachments; the block hair styles")
do
	local V3, CF, Color3, Enum = roblox.Vector3, roblox.CFrame, roblox.Color3, roblox.Enum
	local function near(a: any, b: any, tol: number?): boolean
		return (a - b).Magnitude <= (tol or 1e-3)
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

	-- 13c. the block hair: every style built from Roblox's own shapes, inside its part budget, with
	-- the kit's sculpted cut drawn over it, none on the eyes or the mouth; each sculpted cut its own
	local BUDGET = 20
	local over, assets, onFace, counts = {}, {}, {}, {}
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
		local kind, h = pieceShape(p)
		local dir = rel:VectorToObjectSpace(V3.zAxis)
		local d = V3.new(dir.X / h.X, dir.Y / h.Y, dir.Z / h.Z)
		for _, q in rays do
			local ang = q.u / FACE.radius
			local x, z = (FACE.radius + 0.012) * math.sin(ang), -(FACE.radius + 0.012) * math.cos(ang)
			local o = rel:PointToObjectSpace(V3.new(x, q.y, -3))
			local t = enterShape(kind, V3.new(o.X / h.X, o.Y / h.Y, o.Z / h.Z), d)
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
			end
		end
		table.insert(counts, string.format("%s %d", name, n))
		if n > BUDGET then
			table.insert(over, string.format("%s (%d)", name, n))
		end
	end
	check(#assets == 0, string.format("the %d block hair styles are built from Roblox's own shapes (Parts, wedges, balls, cylinders, SpecialMesh's built-in shapes), no mesh or texture files", #R6Rig.BLOCK_ORDER), first(assets))
	check(#over == 0, string.format("every block hair style keeps to %d parts (%s)", BUDGET, table.concat(counts, ", ")), first(over))
	check(#onFace == 0, "no block hair piece in front of the eyes or the mouth", first(onFace))
	-- every haircut has a block style near it, for a client that can't build a mesh
	local noStyle = {}
	for _, h in Looks.HAIR do
		if h.fallback ~= "none" and not R6Rig.BLOCK_STYLES[h.fallback or ""] then
			table.insert(noStyle, string.format("%s (%s)", tostring(h.id), tostring(h.fallback)))
		end
	end
	check(#noStyle == 0, "every haircut in Looks.HAIR falls back to a block hair style", first(noStyle))
end

print(if failures == 0 then "\nThe player's model, its gear tiers, its rank, its effects, its animation and what it wears: all good." else string.format("\n%d check(s) failed.", failures))
process.exit(if failures == 0 then 0 else 1)
