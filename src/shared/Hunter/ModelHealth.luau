--[[
	THE 3D MODELS' HEALTH (BitLeveling; Studio's health block). One line per group of Blender
	models, on the side that draws them, so a play-test's Output says which show as models, which
	fell back to blocks, and why:

	  models: characters   a Hunter built here (Hunter/R6Rig): its hair, clothes, face pieces
	  models: weapons      a Hunter holding a mace: the weapon's pieces
	  models: monsters     a goblin (Hunter/Monsters.build)
	  models: bosses       a boss's own look over it (Hunter/BossLooks.apply: helmets, crowns...)
	  models: city         the city and dungeon kit (Hunter/WorldKit)

	Each is OK ("models: 31 pieces", with where the models came from) or FAILED: "blocks: ..."
	(no models here, and why: none in the place and the Mesh API can't build them, a kit that
	hasn't the pieces...) or the error a builder threw. Each sample is built off-screen (never
	parented) and destroyed.
		ModelHealth.run(Health, hunter, side)   side: "client" or "server"
]]

local ModelHealth = {}

ModelHealth.ADVICE = "press PUT THE 3D MODELS IN in the BitLeveling plugin, save, Play again (HOW_TO)"

-- the kit's meshes laid on a model (MeshLibrary.dress: a MeshPart with KitRole, welded to the part
-- it draws), those over the parts `only` picks
local function dressed(model: Instance, only: ((BasePart) -> boolean)?): number
	local n = 0
	for _, d in model:GetDescendants() do
		if d:IsA("MeshPart") and d:GetAttribute("KitRole") ~= nil then
			local wc = d:FindFirstChildOfClass("WeldConstraint")
			local host = wc and wc.Part0
			if only == nil or (host and host:IsA("BasePart") and only(host)) then
				n += 1
			end
		end
	end
	return n
end

-- where this side's character kit came from, in words
local function source(hunter: Instance, kitName: string): (boolean, string)
	local okK, KitFromData = pcall(require, hunter:FindFirstChild("KitFromData") :: any)
	local rs = game:GetService("ReplicatedStorage")
	local container = rs:FindFirstChild(if kitName == "kit" then "BitLevelingMeshKit" else "BitLevelingWorldKit")
	if container and not container:GetAttribute("FromData") then
		local n = 0
		for _, d in container:GetDescendants() do
			if d:IsA("MeshPart") then
				n += 1
			end
		end
		return true, string.format("saved in the place (%d models)", n)
	end
	if okK and KitFromData and container then
		local made, total = KitFromData.progress(kitName)
		return true, string.format("built here by the Mesh API (%s of %s)", tostring(made), tostring(total))
	end
	local why = nil
	if okK and KitFromData then
		local okW, w = pcall(KitFromData.why, kitName)
		why = okW and w or nil
		if not why then
			local okS, st = pcall(KitFromData.state, kitName)
			why = okS and st and ("the Mesh API is " .. tostring(st)) or nil
		end
	end
	return false, string.format("no 3D models in this place%s: %s", if why then " (" .. tostring(why) .. ")" else "", ModelHealth.ADVICE)
end

function ModelHealth.run(Health: any, hunter: Instance, side: string)
	local function need(name: string): any
		return require(hunter:FindFirstChild(name) :: any)
	end
	local okM, MeshLibrary = pcall(need, "MeshLibrary")
	local haveKit, from = source(hunter, "kit")
	local function group(name: string, fn: () -> (number, string?), have: boolean?, fromText: string?)
		local has = if have == nil then haveKit else have
		local where = fromText or from
		local ok, n, note = pcall(fn)
		if not ok then
			Health.fail("models: " .. name, "failed: " .. tostring(n))
		elseif n > 0 then
			Health.ok("models: " .. name, string.format("models: %d pieces, %s%s", n, where, if note then "; " .. note else ""))
		elseif side == "server" and not has then
			-- (the server keeps its models as parts without a kit in the place; each client dresses
			-- what it sees, and says so in its own lines)
			Health.ok("models: " .. name, "blocks on the server (no models in the place): the clients dress them")
		elseif not has then
			Health.fail("models: " .. name, "blocks: " .. where)
		else
			Health.fail("models: " .. name, "blocks: the kit has none of these pieces" .. (if note then " (" .. note .. ")" else ""))
		end
	end
	if not okM then
		Health.fail("models", "Hunter/MeshLibrary didn't load: " .. tostring(MeshLibrary))
		return
	end
	-- (on the client, a kit still building counts as none yet)
	local R6Rig = need("R6Rig")
	group("characters", function()
		local m = R6Rig.build({ hair = 1, top = "jacket", bottom = "cargo", shoes = "boots" }, { npc = true, name = "HealthModels" })
		local n = dressed(m, function(p)
			return p:GetAttribute("WeaponPiece") == nil
		end)
		m:Destroy()
		return n
	end)
	group("weapons", function()
		local m = R6Rig.build({}, { npc = true, name = "HealthWeapons", weapon = { base = "iron_mace", stars = 1 } })
		local n = dressed(m, function(p)
			return p:GetAttribute("WeaponPiece") == true
		end)
		-- (the weapons' own meshes are built when a weapon is first seen: Hunter/KitFromData.arm)
		if n == 0 and (haveKit or MeshLibrary.ready()) then
			local okA, KitFromData = pcall(need, "KitFromData")
			if okA and KitFromData.arms and KitFromData.arms() then
				for _, p in m:GetChildren() do
					if p:GetAttribute("KitWeapon") then
						n += 1
					end
				end
			end
		end
		local wrist = m:GetAttribute("WeaponAim") ~= nil
		m:Destroy()
		return n, if wrist then "the mace turns at the wrist" else "no wrist on the mace"
	end)
	local Monsters = need("Monsters")
	group("monsters", function()
		local m = Monsters.build("goblin")
		local n = dressed(m)
		m:Destroy()
		return n
	end)
	group("bosses", function()
		local BossLooks = need("BossLooks")
		local ids = BossLooks.ids()
		local id = ids[1]
		if not id then
			error("BossLooks knows no boss")
		end
		local m = Monsters.build("goblin")
		local added = BossLooks.apply(m, id, { rank = 3 })
		MeshLibrary.dress(m)
		-- (the look's own pieces: a helmet, a crown, a weapon in hand)
		local n = dressed(m, function(p)
			return p:GetAttribute("BossPiece") ~= nil
		end)
		m:Destroy()
		return n, string.format("%s: %d look pieces", tostring(id), tonumber(added) or 0)
	end)
	local haveWorld, fromWorld = source(hunter, "world")
	group("city", function()
		local WorldKit = need("WorldKit")
		local kit = WorldKit.kit()
		local n = 0
		for _, d in (if kit then kit:GetDescendants() else {}) do
			if d:IsA("MeshPart") then
				n += 1
			end
		end
		return n
	end, haveWorld, fromWorld)
end

return ModelHealth
