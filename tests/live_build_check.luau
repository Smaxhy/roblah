--[[
	Builds the live city (server/HunterLive/Map.luau), civilians, responders and every monster
	rank (server/HunterLive/Npcs.luau) on @lune/roblox instances: every class and property name
	is checked against Roblox's real API, without Studio.
		lune run tests/live_build_check
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Loader = require("./loader")
local I = roblox.Instance

local RandomStub = {}
RandomStub.__index = RandomStub
function RandomStub.new(seed)
	return setmetatable({ s = (seed or 1) % 2147483647 + 1 }, RandomStub)
end
function RandomStub:NextNumber(a, b)
	self.s = (self.s * 48271) % 2147483647
	local r = self.s / 2147483647
	return (a or 0) + r * ((b or 1) - (a or 0))
end
function RandomStub:NextInteger(a, b)
	return a + math.floor(self:NextNumber() * (b - a + 1))
end

local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local players = { GetPlayers = function()
	return {}
end }
Loader.globals = {
	-- (server/HunterLive/Pursuit looks along sight lines: nothing to hit here)
	RaycastParams = { new = function()
		return {}
	end },
	Instance = I, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = roblox.Vector3,
	CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font, Random = RandomStub,
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	game = { GetService = function(_, name)
		if name == "ReplicatedStorage" then
			return { WaitForChild = function()
				return shared
			end }
		elseif name == "Players" then
			return players
		end
		return {}
	end },
}
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local Map = Loader.require(server.HunterLive.Map)
local Npcs = Loader.require(server.HunterLive.Npcs)

local failures = 0
local function check(ok, msg, detail: string?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and detail and detail ~= "" then ": " .. detail else ""))
	if not ok then
		failures += 1
	end
end

local root = I.new("Folder")
local okMap, city = pcall(Map.build, root)
check(okMap, "the city builds" .. (if okMap then "" else ": " .. tostring(city)))
if okMap then
	local parts = 0
	for _, d in city:GetDescendants() do
		if d:IsA("BasePart") then
			parts += 1
		end
	end
	print(string.format("        %d parts, %d Gate sites, %d sidewalk waypoints, %d shelters, %d spawns", parts, #Map.sites, #Map.waypoints, #Map.shelters, #Map.spawns))
	check(#Map.sites >= 8, "there are Gate sites in streets, the plaza, the park, the parking lot, the yard, the site, the station")
	check(#Map.waypoints > 50 and #Map.shelters > 10, "civilians have somewhere to walk and somewhere to run")
	check(Map.screen ~= nil, "the plaza has its news screen")
	local kinds = {}
	for _, s in Map.sites do
		kinds[s.kind] = true
	end
	check(kinds.plaza and kinds.street and kinds.park and kinds.parking and kinds.industrial and kinds.station, "Gate sites cover every kind of place the engine knows")
end

local okInit, e1 = pcall(Npcs.init, root)
check(okInit, "the NPC layer starts" .. (if okInit then "" else ": " .. tostring(e1)))
-- (PivotTo isn't in @lune/roblox: a Model's own PivotTo is stood in for, to build here)
local okCiv, e2 = pcall(function()
	local Looks = Loader.require(shared.Hunter.Looks)
	local R6Rig = Loader.require(shared.Hunter.R6Rig)
	for k = 1, 6 do
		local look = Looks.random(function(a, b)
			return math.random(a, b)
		end, { civilian = true })
		local m = R6Rig.build(look, { name = "Citizen", npc = true, civilian = true })
		assert(m:FindFirstChildOfClass("Humanoid").RigType == roblox.Enum.HumanoidRigType.R6, "not R6")
		assert(m:FindFirstChild("Torso"):FindFirstChild("Right Shoulder"), "no shoulder joint")
		local _ = k
	end
end)
check(okCiv, "civilian R6 rigs build" .. (if okCiv then "" else ": " .. tostring(e2)))

-- every option of every field builds (a Hunter rig, with armor and a rank for the aura), and
-- every preset makes a clean look
do
	local Looks = Loader.require(shared.Hunter.Looks)
	local R6Rig = Loader.require(shared.Hunter.R6Rig)
	local built, bad = 0, {}
	for field, listName in Looks.FIELDS do
		if field ~= "hair" then
			for _, o in Looks[listName] do
				local look = table.clone(Looks.DEFAULT)
				look[field] = o.id
				look.armor = if field == "armor" then o.id else "plate"
				local ok, err = pcall(R6Rig.build, look, { name = "Opt", rank = 4 })
				if ok then
					built += 1
				else
					table.insert(bad, field .. "=" .. tostring(o.id) .. ": " .. tostring(err))
				end
			end
		end
	end
	check(#bad == 0, string.format("every look option builds on a real rig (%d built)%s", built, if #bad > 0 then ": " .. table.concat(bad, "; ") else ""))
	local presetsOk = true
	for _, p in Looks.PRESETS do
		local look = Looks.applyPreset(Looks.DEFAULT, p.id)
		for k, v in p.look do
			if look[k] ~= v and k ~= "eyeGlow" then -- (the glow in the eyes is the player's own choice)
				presetsOk = false
				print("   preset " .. p.id .. " lost " .. k .. "=" .. tostring(v))
			end
		end
		local ok = pcall(R6Rig.build, look, { name = "Preset", rank = 3 })
		presetsOk = presetsOk and ok
	end
	check(presetsOk, string.format("all %d outfit presets are valid looks and build", #Looks.PRESETS))
	local lit = Looks.applyPreset(Looks.DEFAULT, "mage")
	lit.eyeGlow = "blue"
	local m = R6Rig.build(lit, { name = "Glow", rank = 6 })
	local aura = m:FindFirstChild("Torso") and m.Torso:FindFirstChild("AuraAttachment")
	check(aura ~= nil and aura:FindFirstChild("Aura") ~= nil, "an aura is particles on the body")
	local glowing = false
	for _, bit in m:GetChildren() do
		if bit:GetAttribute("Face") and bit.Material == roblox.Enum.Material.Neon then
			glowing = true
		end
	end
	check(glowing, "glowing eyes are drawn lit on the face")
	local helm = R6Rig.build(Looks.applyPreset(Looks.DEFAULT, "tank"), { name = "Helm" })
	local worn, long = false, false
	for _, d in helm:GetDescendants() do
		local g, r = d:GetAttribute("GarbMesh"), d:GetAttribute("MeshRole") or d:GetAttribute("KitRole")
		worn = worn or type(g) == "string" and string.sub(g, 1, 2) == "h_"
		if d.Name == "HairShell" then r = string.match(g or "", "^([^%.]+)") end
		long = long or type(r) == "string" and string.sub(r, 1, 5) == "hair_" and r ~= "hair_buzz" and r ~= "hair_hat" and r ~= "hair_shell"
	end
	check(worn and not long, "a helmet covers the hair (only the close crop is under it)")
end
-- every monster kind builds, with its joints
local Monsters = Npcs.Monsters
local kinds = 0
for id, def in Monsters.DEFS do
	local ok, err = pcall(function()
		local model, hum = Monsters.build(id)
		assert(model.PrimaryPart and hum.MaxHealth == def.hp, "bad monster model")
		assert(#model:GetChildren() > 4, "too few parts")
		assert(model:GetAttribute("Gait") == def.gait, "no gait")
	end)
	kinds += 1
	check(ok, string.format("%s (%s-rank, %s) builds", def.name, ({ "E", "D", "C", "B", "A", "S" })[def.rank], def.gait) .. (if ok then "" else ": " .. tostring(err)))
end
for r = 1, 6 do
	check(#Monsters.KINDS[r] >= 4, "rank " .. r .. " has four kinds of monster")
end

-- the client animates every gait without error, and something moves (client/MonsterAnim)
local client = Loader.preload(Loader.node("src/client", "Client", nil))
local okA, MonsterAnim = pcall(Loader.require, client.MonsterAnim)
check(okA, "client/MonsterAnim loads" .. (if okA then "" else ": " .. tostring(MonsterAnim)))
if okA then
	local gaits = {}
	for id, def in Monsters.DEFS do
		local ok, err = pcall(function()
			local model = Monsters.build(id)
			local r = MonsterAnim.rig(model)
			assert(r and r.gait == def.gait, "no rig")
			for step = 1, 12 do
				MonsterAnim.animate(r, 1 / 30, step / 30)
			end
			local moved = false
			for _, j in r.joints do
				local okT, tf = pcall(function()
					return j.Transform -- (offline, a Transform never set can't be read: that joint just stays still)
				end)
				if okT and tf ~= roblox.CFrame.new() then
					moved = true
				end
			end
			assert(moved or next(r.joints) == nil, "no joint moved")
		end)
		gaits[def.gait] = gaits[def.gait] or ok
		if not ok then
			check(false, def.name .. " animates: " .. tostring(err))
		end
	end
	local n = 0
	for g, ok in gaits do
		n += 1
		check(ok, "the " .. g .. " gait animates")
	end
end
-- the Blender mesh kit (Hunter/MeshLibrary): with a kit, every part that has a role gets its
-- mesh (a MeshPart its size, welded on, the part hidden) and nothing else changes; without
-- one, nothing does
do
	local MeshLibrary = Loader.require(shared.Hunter.MeshLibrary)
	local R6Rig = Loader.require(shared.Hunter.R6Rig)
	local Looks = Loader.require(shared.Hunter.Looks)
	local Weapons = Loader.require(shared.Hunter.Weapons)
	local kit = I.new("Model")
	kit.Name = MeshLibrary.KIT_NAME
	for _, role in MeshLibrary.ROLES do
		local m = I.new("MeshPart")
		m.Name = role
		m.Parent = kit
	end
	-- (every weapon's own meshes, as Hunter/KitFromData.arm makes them when one is first seen)
	local arms = I.new("Folder")
	for name in Loader.require(shared.Hunter.KitCodec).arms() do
		local m = I.new("MeshPart")
		m.Name = name
		m.Parent = arms
	end
	MeshLibrary.arms = arms
	local function meshCount(model)
		local n = 0
		for _, d in model:GetDescendants() do
			if d:IsA("MeshPart") then
				n += 1
			end
		end
		return n
	end
	local bad, dressed, sockets, asked, blocks, coveredHidden = {}, 0, 0, 0, 0, 0
	-- a person's body and clothes are the modelled pieces (Hunter/Garb), which the client builds over
	-- the parts; the square limb under one goes unseen then, not here
	local LIMB = { Torso = true, ["Left Arm"] = true, ["Right Arm"] = true, ["Left Leg"] = true, ["Right Leg"] = true }
	local function modelled(p)
		return p:GetAttribute("GarbMesh") ~= nil or (LIMB[p.Name] and p.Parent:FindFirstChild("Garb_body_torso_main", true) ~= nil)
	end
	local function verify(model, gait, label)
		for _, p in model:GetDescendants() do
			if p:IsA("BasePart") and not p:IsA("MeshPart") and not modelled(p) then
				local mesh = model:FindFirstChild(p.Name .. "Mesh", true)
				if p:GetAttribute("Dressed") then
					dressed += 1
					if p.Transparency ~= 1 then
						table.insert(bad, label .. "/" .. p.Name .. " still shows under its mesh")
					end
				elseif MeshLibrary.roleOf(p, gait) ~= nil then
					table.insert(bad, label .. "/" .. p.Name .. " has a role and no mesh")
				end
				local _ = mesh
			end
		end
		-- a socket (WeaponModels) shows its kit mesh whole, and the parts that drew it go
		local socketDone = {}
		for _, p in model:GetDescendants() do
			local id = p:IsA("BasePart") and p:GetAttribute("MeshId")
			if id and p:GetAttribute("Dressed") then
				socketDone[id] = true
				sockets += 1
				local mesh = p.Parent:FindFirstChild(p.Name .. "Mesh")
				if not mesh or mesh.Transparency ~= 0 then
					table.insert(bad, label .. "/" .. p.Name .. " socket's mesh doesn't show")
				end
			end
		end
		for _, p in model:GetDescendants() do
			if p:IsA("BasePart") and p:GetAttribute("KitWeapon") then
				asked += 1
			end
			local cover = p:IsA("BasePart") and p:GetAttribute("MeshCover")
			if p:IsA("BasePart") and p:GetAttribute("KitBlock") then
				blocks += 1
				if p.Transparency ~= 1 then
					table.insert(bad, label .. "/" .. p.Name .. " (a weapon's plain block) shows beside its meshes")
				end
			end
			if cover and socketDone[cover] and p.Transparency ~= 1 then
				table.insert(bad, label .. "/" .. p.Name .. " still draws a socket the kit dressed")
			end
			-- an outfit's stand-in detail (CoveredBy, R6Rig) goes once the piece it belongs to is dressed
			local by = p:IsA("BasePart") and p:GetAttribute("CoveredBy")
			if by then
				local target = model:FindFirstChild(by .. "Mesh", true)
				if target and p.Transparency ~= 1 then
					table.insert(bad, label .. "/" .. p.Name .. " still shows though " .. by .. " wears its mesh")
				elseif target then
					coveredHidden += 1
				end
			end
		end
		for _, m in model:GetDescendants() do
			if m:IsA("MeshPart") then
				local w = m:FindFirstChildOfClass("WeldConstraint")
				if not w or not w.Part0 or w.Part0.Size ~= m.Size then
					table.insert(bad, label .. "/" .. m.Name .. " isn't welded to a part its size")
				end
			end
		end
	end
	MeshLibrary.setKit(kit)
	local BossLooks = Loader.require(shared.Hunter.BossLooks)
	local MonsterKit = Loader.require(shared.Hunter.MonsterKit)
	local modelled_, noModel, bare, bossDressed = 0, {}, 0, 0
	local ok, err = pcall(function()
		-- (a monster has a model of its own, made on each player's device: Hunter/MonsterKit, and
		-- tests/monster_models_check dresses every one. The kit in the place leaves its body alone)
		for id, def in Monsters.DEFS do
			local model = Monsters.build(id)
			modelled_ += 1
			if model:GetAttribute("MonsterDesign") == nil then
				table.insert(noModel, id)
			end
			MeshLibrary.dress(model, def.gait)
			if meshCount(model) > 0 then
				table.insert(bad, id .. " wears the kit's meshes over its own model")
			end
		end
		-- (what a boss without a model of its own wears over its kind's body is the kit's)
		local function boss(id: string, kind: string)
			local model = Monsters.build(kind)
			BossLooks.apply(model, id, { rank = 3 })
			MeshLibrary.dress(model)
			local n = 0
			for _, m in model:GetDescendants() do
				local weld = m:IsA("MeshPart") and m:FindFirstChildOfClass("WeldConstraint")
				if weld and weld.Part0 then
					weld.Part0:SetAttribute("HasMesh", true)
				end
			end
			for _, p in model:GetDescendants() do
				if p:IsA("BasePart") and not p:IsA("MeshPart") and p:GetAttribute("BossPiece") then
					n += 1
					-- (a glow or a flame is made with Dressed on it: no mesh is laid there)
					if p:GetAttribute("Dressed") and not p:GetAttribute("HasMesh") and p:GetAttribute("CoveredBy") == nil then
						continue
					elseif p:GetAttribute("Dressed") then
						bossDressed += 1
						if p.Transparency ~= 1 then
							table.insert(bad, id .. "/" .. p.Name .. " still shows under its mesh")
						end
					elseif MeshLibrary.roleOf(p, model:GetAttribute("Gait")) ~= nil then
						table.insert(bad, id .. "/" .. p.Name .. " has a role and no mesh")
					end
					local by = p:GetAttribute("CoveredBy")
					if by and model:FindFirstChild(by .. "Mesh", true) then
						if p.Transparency ~= 1 then
							table.insert(bad, id .. "/" .. p.Name .. " still shows though " .. by .. " wears its mesh")
						else
							coveredHidden += 1
						end
					end
				end
			end
			if n == 0 then
				table.insert(bad, id .. " wears nothing of its own")
			end
			local before = meshCount(model)
			MeshLibrary.dress(model)
			if meshCount(model) ~= before then
				table.insert(bad, id .. " was dressed twice")
			end
		end
		for _, id in BossLooks.ids() do
			-- (the Night Carnival's: a kind of its own each, finished as it came, and nothing goes over it)
			local made = BossLooks.asMade(id)
			if made then
				if not MonsterKit.has(made) then
					table.insert(noModel, id)
				end
			elseif MonsterKit.forBoss(id) == nil then
				bare += 1
				boss(id, "goblin")
			end
		end
		for id in Monsters.DEFS do
			if MonsterKit.forBoss("keeper_" .. id) == nil then
				bare += 1
				boss("keeper_" .. id, id)
			end
		end
		for _, pr in Looks.PRESETS do
			verify(R6Rig.build(Looks.applyPreset(Looks.DEFAULT, pr.id), { rank = 3 }), nil, pr.id)
		end
		for _, w in Weapons.list do
			verify(R6Rig.build({}, { weapon = { base = w.id, stars = 3, shiny = true } }), nil, w.id)
		end
	end)
	-- an older kit, without the asked-for meshes: sockets stay drawn by their parts
	local oldKit = I.new("Model")
	oldKit.Name = MeshLibrary.KIT_NAME
	for _, role in MeshLibrary.ROLES do
		if not string.find(role, "_", 1, true) or string.sub(role, 1, 4) == "rod_" or role == "blade_tip" or role == "axe_head" or role == "hammer_head" then
			local m = I.new("MeshPart")
			m.Name = role
			m.Parent = oldKit
		end
	end
	MeshLibrary.setKit(oldKit)
	local oldOk, oldErr = pcall(function()
		for _, w in Weapons.list do
			if w.family == "trident" or w.family == "crystal" or w.family == "warfan" then
				local rig = R6Rig.build({}, { weapon = { base = w.id, stars = 2 } })
				for _, p in rig:GetDescendants() do
					if p:IsA("BasePart") and p:GetAttribute("MeshCover") and p.Transparency == 1 and not p:GetAttribute("Dressed") then
						table.insert(bad, w.id .. "/" .. p.Name .. " hidden though its socket wasn't dressed")
					end
				end
			end
		end
	end)
	MeshLibrary.setKit(nil)

	-- ── the characters (R6Rig with the kit's fourth set: bodies, hips, hair, clothes; no hands,
	-- and the head stays the round Roblox head) ──
	local Accessories = Loader.require(shared.Hunter.Accessories)
	local Garb = Loader.require(shared.Hunter.Garb)
	-- every look the creator can make: each option of each field, every accessory, every preset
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
	for _, a in Accessories.list do
		table.insert(looks, { accessories = { a.id } })
	end
	for _, pr in Looks.PRESETS do
		table.insert(looks, Looks.applyPreset(Looks.DEFAULT, pr.id))
	end
	local hard, kitBad, plainBad, headBad = {}, {}, {}, {}
	local rigs, visibleSum, dressedSum, worstParts, triSum, worstTris, worstRatio = 0, 0, 0, 0, 0, 0, 0
	-- (a person's body, hair and clothes are Hunter/Garb's meshes: its index says how many triangles each is)
	local TRIS, HELD, OVER = 30000, 34812, 13
	local over = 0
	local okChars, errChars = pcall(function()
		for i, look in looks do
			-- no kit: the rig is parts, exactly as built; the kit-only parts unseen
			MeshLibrary.setKit(nil)
			local plain = R6Rig.build(look, { rank = 3, weapon = false })
			for _, p in plain:GetDescendants() do
				if p:IsA("BasePart") and p:GetAttribute("KitOnly") and p.Transparency ~= 1 then
					table.insert(plainBad, "look " .. i .. "/" .. p.Name .. " shows without the kit")
				end
			end
			if meshCount(plain) ~= 0 then
				table.insert(plainBad, "look " .. i .. " has meshes without a kit")
			end
			-- the kit: every visible piece but a ball (round already) wears a mesh; no hard box is left
			MeshLibrary.setKit(kit)
			local rig = R6Rig.build(look, { rank = 3, weapon = false })
			rigs += 1
			local plainParts, parts, t = 0, 0, 0
			for _, p in plain:GetDescendants() do
				if p:IsA("BasePart") then
					plainParts += 1
				end
			end
			for _, p in rig:GetDescendants() do
				if p:IsA("BasePart") then
					parts += 1
					local g = p:GetAttribute("GarbMesh")
					if type(g) == "string" then
						t += Garb.row((string.match(g, "^([^~]+)")))[6]
					end
					if p:IsA("MeshPart") then
						continue
					elseif p.Transparency < 0.95 and not modelled(p) and p.Name ~= "HumanoidRootPart" and string.sub(p.Name, 1, 6) ~= "Weapon" then
						local isBall = p:IsA("Part") and (p :: Part).Shape == roblox.Enum.PartType.Ball
						-- (the head is the round Roblox head: its SpecialMesh Head)
						local sm = p:FindFirstChildOfClass("SpecialMesh")
						local isHead = p.Name == "Head" and sm ~= nil and sm.MeshType == roblox.Enum.MeshType.Head
						-- (the face is drawn already, flat pieces on the head: the kit never dresses it)
						local isFace = p.Name == "FaceBit"
						if not isBall and not isHead and not isFace then
							table.insert(hard, "look " .. i .. "/" .. p.Name)
						end
					end
					if p:GetAttribute("KitOnly") and not modelled(p) and not p:GetAttribute("Dressed") and p:GetAttribute("CoveredBy") == nil then
						table.insert(kitBad, "look " .. i .. "/" .. p.Name .. " (kit-only) wasn't drawn")
					end
				end
			end
			for _, p in rig:GetDescendants() do
				if p:IsA("BasePart") and p:GetAttribute("KitOnly") and not modelled(p) and p:GetAttribute("Dressed") then
					local m = (p.Parent :: Instance):FindFirstChild(p.Name .. "Mesh")
					if not m or (m :: BasePart).Transparency ~= 0 then
						table.insert(kitBad, "look " .. i .. "/" .. p.Name .. "'s mesh doesn't show")
					end
				end
			end
			visibleSum += plainParts
			dressedSum += parts
			worstRatio = math.max(worstRatio, parts / plainParts)
			worstParts = math.max(worstParts, parts)
			triSum += t
			worstTris = math.max(worstTris, t)
			over += if t > TRIS then 1 else 0
			-- the head stays the round Roblox head with the kit (its SpecialMesh Head; the kit never
			-- dresses it), and the face stays on it
			local head = rig:FindFirstChild("Head") :: BasePart
			local sm = head:FindFirstChildOfClass("SpecialMesh")
			if not sm or sm.MeshType ~= roblox.Enum.MeshType.Head or head:GetAttribute("Dressed") or rig:FindFirstChild("HeadMesh") then
				table.insert(headBad, "look " .. i .. ": the head isn't the round head")
			end
		end
	end)
	MeshLibrary.setKit(nil)
	check(okChars, "every look builds with the kit" .. (if okChars then "" else ": " .. tostring(errChars)))
	check(#hard == 0, string.format("with the kit, no hard box is left on any character (%d looks: every option, accessory and preset)", rigs), table.concat(hard, "; ", 1, math.min(#hard, 8)))
	check(#kitBad == 0, "the kit draws the kit-only parts (hips, gloves' caps, hair) and nothing hides them", table.concat(kitBad, "; ", 1, math.min(#kitBad, 6)))
	check(#plainBad == 0, "without a kit, a character stays parts and its kit-only parts stay unseen", table.concat(plainBad, "; ", 1, math.min(#plainBad, 6)))
	check(#headBad == 0, "with the kit the head stays the round Roblox head (never dressed)", table.concat(headBad, "; ", 1, math.min(#headBad, 6)))
	print(string.format("        a dressed character: %.1f parts on average (worst %d), %.1f as parts (%.2fx, worst %.2fx); about %d triangles of mesh (worst %d)",
		dressedSum / math.max(rigs, 1), worstParts, visibleSum / math.max(rigs, 1), dressedSum / math.max(visibleSum, 1), worstRatio, math.floor(triSum / math.max(rigs, 1)), worstTris))
	check(worstRatio <= 2.5, string.format("dressing a character stays well under 3x its parts (worst %.2fx)", worstRatio))
	-- (thirteen full sets of armour are over the 30,000 today: held to what they are, which may only go down)
	check(worstTris > 20000 and worstTris <= HELD and over <= OVER, string.format("a dressed character stays under 30k triangles, but for the %d heaviest sets, which may not grow (%d of %d looks over it; the heaviest %d, at most %d)", OVER, over, rigs, worstTris, HELD))

	check((R6Rig :: any).FIST == nil, "R6 has no fist")

	-- every weapon is held at the bottom of the arm (R6 has no hands: Roblox's grip point), with a
	-- piece of it within reach there, and no shaft, grip or riser goes through a forearm. Two kinds are
	-- held another way (Hunter/WeaponKit.HOLDS says which): a shield is strapped on the outside of the
	-- forearm, its strap against it; a caster's or a healer's thing floats over the palm, right in front
	-- of it and no further off than tests/weapon_kit_check lets it
	local WeaponKit = Loader.require(shared.Hunter.WeaponKit)
	local FLOATS = { hover = 1.3, book = 1.12, palm = 1.12, palmpair = 1.12, hang = 1.12 }
	local STRAP = 0.12 -- studs from the strap to the forearm's outer face
	local strapped, floating = 0, 0
	local WeaponModels = Loader.require(shared.Hunter.WeaponModels)
	local through, loose = {}, {}
	MeshLibrary.setKit(kit)
	local okW, errW = pcall(function()
		for _, w in Weapons.list do
			local rig = R6Rig.build({}, { weapon = { base = w.id, stars = 1 } })
			for _, side in { "Right", "Left" } do
				local arm = rig:FindFirstChild(side .. " Arm") :: BasePart
				local grip = arm.CFrame * roblox.Vector3.new(0, -1, 0)
				local nearest, held, ahead = math.huge, false, false
				local design = WeaponKit.of(w)
				local hold = design and design.hold or ""
				local shield = side == "Left" and string.sub(hold, 1, 6) == "shield"
				local strap = math.huge
				for _, p in rig:GetChildren() do
					local wc = p:IsA("BasePart") and string.sub(p.Name, 1, 6) == "Weapon" and p:FindFirstChildOfClass("WeldConstraint")
					-- (through the weapon's wrist, if it has one)
					if wc and WeaponModels.armOf(p) == arm then
						held = true
						local q = p.CFrame:PointToObjectSpace(grip)
						local hs = p.Size / 2
						local dx, dy, dz = math.max(math.abs(q.X) - hs.X, 0), math.max(math.abs(q.Y) - hs.Y, 0), math.max(math.abs(q.Z) - hs.Z, 0)
						local d = math.sqrt(dx * dx + dy * dy + dz * dz)
						if d < nearest then
							nearest = d
							local c = roblox.Vector3.new(math.clamp(q.X, -hs.X, hs.X), math.clamp(q.Y, -hs.Y, hs.Y), math.clamp(q.Z, -hs.Z, hs.Z))
							local a = arm.CFrame:PointToObjectSpace(p.CFrame:PointToWorldSpace(c))
							ahead = a.Z < 0 and math.abs(a.X) <= 0.1
						end
						if shield and p.Name == "WeaponKitGrip" then
							-- (from the forearm's outer face, down its lower half, to the strap)
							for k = 0, 10 do
								local b = p.CFrame:PointToObjectSpace(arm.CFrame * roblox.Vector3.new(-0.5, -1 + k * 0.1, 0))
								local off = b - roblox.Vector3.new(math.clamp(b.X, -hs.X, hs.X), math.clamp(b.Y, -hs.Y, hs.Y), math.clamp(b.Z, -hs.Z, hs.Z))
								strap = math.min(strap, off.Magnitude)
							end
						end
						local s = p.Size
						local long = math.max(s.X, s.Y, s.Z)
						local mid = s.X + s.Y + s.Z - long - math.min(s.X, s.Y, s.Z)
						if long >= 1.8 * mid and mid <= 0.34 and long >= 0.4 then
							local axis = if long == s.X then p.CFrame.RightVector elseif long == s.Y then p.CFrame.UpVector else p.CFrame.LookVector
							-- (the held pieces: a katar's second crossbar is its frame, along the wrist by design)
							local name = string.sub(p.Name, 7)
							local gripLike = name == "Grip" or name == "Shaft" or name == "Haft" or name == "Handle" or name == "Riser" or name == "Stock" or string.sub(name, 1, 4) == "Limb"
							for k = 0, if gripLike then 8 else -1 do
								local q2 = arm.CFrame:PointToObjectSpace(p.CFrame.Position + axis * (long * (k / 8 - 0.5)))
								if math.abs(q2.X) < 0.4 and math.abs(q2.Z) < 0.4 and q2.Y > -0.55 and q2.Y < 0.95 then
									table.insert(through, w.id .. "/" .. p.Name)
									break
								end
							end
						end
					end
				end
				if held and shield then
					strapped += 1
					if strap > STRAP then
						table.insert(loose, string.format("%s: its strap is %.2f off the forearm", w.id, strap))
					end
				elseif held and FLOATS[hold] then
					floating += 1
					if nearest > FLOATS[hold] or nearest > 0.45 and not ahead then
						table.insert(loose, string.format("%s (%s, floats): %.2f", w.id, side, nearest))
					end
				elseif held and nearest > 0.45 then
					table.insert(loose, string.format("%s (%s): %.2f", w.id, side, nearest))
				end
				if rig:FindFirstChild(side .. "Fist") then
					table.insert(loose, w.id .. ": a fist")
				end
			end
		end
	end)
	-- gauntlets and claws are worn on the arm's end (no fist to wear them on): every piece is on an
	-- arm, nothing of it is a hard box, and taking the weapon off leaves nothing of it
	local worn = {}
	local function things(rig): { [string]: number }
		local n = {}
		for _, x in rig:GetDescendants() do
			local name = x.ClassName .. " " .. x.Name
			n[name] = (n[name] or 0) + 1
		end
		return n
	end
	local okG, errG = pcall(function()
		local bareArms = things(R6Rig.build({}, { weapon = false }))
		for _, w in Weapons.list do
			if w.family == "gauntlets" or w.family == "claws" then
				local rig = R6Rig.build({}, { weapon = { base = w.id, stars = 2 } })
				local onArms, boxes = {}, 0
				for _, p in rig:GetChildren() do
					if p:IsA("BasePart") and p:GetAttribute("WeaponPiece") then
						-- (through its wrist, whose joint turns with the arm: WeaponModels.armOf)
						local host = WeaponModels.armOf(p)
						if host and (host.Name == "Right Arm" or host.Name == "Left Arm") and host.Parent == rig then
							onArms[host.Name] = true
						else
							table.insert(worn, w.id .. "/" .. p.Name .. " isn't on an arm")
						end
						if p:GetAttribute("Rides") then
							table.insert(worn, w.id .. "/" .. p.Name .. " rides a hand")
						end
						if p:IsA("Part") and p.Transparency < 0.95 and not p:GetAttribute("Dressed") and (p :: any).Shape == roblox.Enum.PartType.Block then
							boxes += 1
						end
					end
				end
				if not (onArms["Right Arm"] and onArms["Left Arm"]) then
					table.insert(worn, w.id .. ": not on both arms")
				end
				if boxes > 0 then
					table.insert(worn, w.id .. ": " .. boxes .. " hard box(es) left")
				end
				WeaponModels.detach(rig)
				-- (everything it brought goes: its pieces, their meshes, its wrists and their joints)
				for name, n in things(rig) do
					if n > (bareArms[name] or 0) then
						table.insert(worn, w.id .. ": " .. name .. " stays after it's taken off")
						break
					end
				end
			end
		end
	end)
	MeshLibrary.setKit(nil)
	check(okG and #worn == 0, "gauntlets and claws are worn on the arm's end, and come off cleanly" .. (if not okG then ": " .. tostring(errG) elseif #worn > 0 then ": " .. table.concat(worn, "; ", 1, math.min(#worn, 6)) else ""))
	check(okW, "every weapon builds with the kit" .. (if okW then "" else ": " .. tostring(errW)))
	check(#through == 0, "no weapon's shaft, grip or riser goes through a forearm", table.concat(through, "; ", 1, math.min(#through, 8)))
	check(#loose == 0 and strapped > 20 and floating > 40, string.format("every weapon is held at the bottom of the arm, within reach of the grip point (no fists); %d shields strapped on the forearm, %d hands with something floating over them", strapped, floating), table.concat(loose, "; ", 1, math.min(#loose, 12)))

	MeshLibrary.setKit(nil)
	check(oldOk, "an older kit dresses weapons without error" .. (if oldOk then "" else ": " .. tostring(oldErr)))
	check(#noModel == 0 and modelled_ > 300, string.format("every kind of monster has a model of its own, and the kit leaves it alone (%d)", modelled_), table.concat(noModel, "; ", 1, math.min(#noModel, 8)))
	check(asked > 2000 and sockets == asked and blocks > 2000, string.format("every weapon wears all its own meshes, its plain blocks hidden (%d of %d meshes, %d blocks)", sockets, asked, blocks))
	check(coveredHidden > 0, string.format("detail a kit mesh already has is hidden (%d parts, on bosses)", coveredHidden))
	check(ok and #bad == 0, string.format("with the mesh kit, every part with a role is dressed (%d of weapons, %d of what bosses wear) and nothing else", dressed, bossDressed) .. (if not ok then ": " .. tostring(err) elseif #bad > 0 then ": " .. table.concat(bad, "; ", 1, math.min(#bad, 6)) else ""))
	check(bare > 300 and bossDressed > 1500, string.format("the kit reaches the %d bosses with no model of their own (%d pieces)", bare, bossDressed))
	local plain = Monsters.build("dragonkin")
	check(meshCount(plain) == 0, "without a kit, monsters stay parts")
end

if failures > 0 then
	process.exit(1)
end
print("\nThe live city builds on real Roblox instance types.")
