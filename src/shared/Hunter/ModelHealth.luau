--[[
	THE 3D MODELS' HEALTH (BitLeveling; Studio's health block). One line per group of Blender
	models, on the side that draws them, so a play-test's Output says which show as models, which
	fell back to blocks, and why:

	  models: characters   a Hunter built here (Hunter/R6Rig): their clothes, hair and face (Hunter/Garb)
	  models: weapons      a Hunter holding a mace: the weapon's pieces
	  models: monsters     a goblin (Hunter/Monsters.build), in its own model (Hunter/MonsterKit)
	  models: bosses       a boss (Hunter/BossLooks.apply), in its own model
	  models: city         the city and dungeon kit (Hunter/WorldKit)

	Each is OK ("models: 31 pieces", with where the models came from) or FAILED: "blocks: ..."
	(no models here, and why: none in the place and the Mesh API can't build them, a kit that
	hasn't the pieces...) or the error a builder threw. Each sample is built off-screen (never
	parented) and destroyed.
	People, monsters and bosses are made on each player's own device from the game's own data, never from
	the kit in the place: here the client makes one of each and says what came of it (at most WAIT s).
		ModelHealth.run(Health, hunter, side)   side: "client" or "server"
]]

local ModelHealth = {}

ModelHealth.ADVICE = "press PUT THE 3D MODELS IN in the BitLeveling plugin, save, Play again (HOW_TO)"
ModelHealth.ALLOW = "in Studio turn on Game Settings > Security > Allow Mesh / Image APIs, save, publish, Play again (HOW_TO)"
ModelHealth.WAIT = 12 -- seconds one of them may take to be made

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
			-- (weapons and the city have shapes fitted to their models: Hunter/SolidKit)
			local shapes = MeshLibrary.solids ~= nil
			Health.fail("models: " .. name, (if shapes then "plain shapes fitted to the models: " else "blocks: ") .. where .. (if shapes then "; or " .. ModelHealth.ALLOW else ""))
		else
			Health.fail("models: " .. name, "blocks: the kit has none of these pieces" .. (if note then " (" .. note .. ")" else ""))
		end
	end
	if not okM then
		Health.fail("models", "Hunter/MeshLibrary didn't load: " .. tostring(MeshLibrary))
		return
	end
	-- what each device makes for itself. pieces: how many the sample is made of; make() -> true, or
	-- why not, and whether this device or game can't make meshes at all (then there's a setting to turn on)
	local function own(name: string, pieces: number, make: () -> (boolean, string?, boolean?), note: string?)
		if side == "server" then
			Health.ok("models: " .. name, string.format("%d pieces: the clients dress them", pieces))
			return
		end
		local good, why, refused = make()
		if good then
			Health.ok("models: " .. name, string.format("models: %d pieces, made here by the Mesh API%s", pieces, if note then "; " .. note else ""))
		else
			local text = "blocks: " .. tostring(why)
			Health.fail("models: " .. name, if refused then text .. ": " .. ModelHealth.ALLOW else text)
		end
	end
	local function sample(name: string, fn: () -> ())
		local ok, err = pcall(fn)
		if not ok then
			Health.fail("models: " .. name, "failed: " .. tostring(err))
		end
	end
	-- (asked again until it's there: it's made over a few frames, its data may still be on its way)
	local function waitFor(try: () -> (boolean, boolean?)): boolean
		local by = os.clock() + ModelHealth.WAIT
		while true do
			local good, over = try()
			if good or over or os.clock() >= by then
				return good
			end
			task.wait(0.1)
		end
	end
	local R6Rig = need("R6Rig")
	sample("characters", function()
		local m = R6Rig.build({ hair = 1, top = "jacket", bottom = "cargo", shoes = "boots" }, { npc = true, name = "HealthModels" })
		local worn: { BasePart } = {}
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") and p:GetAttribute("GarbMesh") then
				table.insert(worn, p)
			end
		end
		if #worn == 0 then
			error("a Hunter was built with no clothes on")
		end
		own("characters", #worn, function()
			local Client = need("GarbClient")
			-- (one after another until one is made: it says "can't" after a few, not after one)
			local at = 0
			local good = waitFor(function()
				at = at % #worn + 1
				local p = worn[at]
				return Client.template(p:GetAttribute("GarbMesh"), p:GetAttribute("GarbTint"), p.Color, 1) ~= nil, Client.failed
			end)
			return good, Client.why or string.format("its data hadn't come from the server after %d s", ModelHealth.WAIT), Client.failed
		end)
		m:Destroy()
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
	local Monsters, MonsterKit = need("Monsters"), need("MonsterKit")
	local function modelled(name: string, m: Model, note: string?)
		local id = MonsterKit.keyOf(m)
		local d = id and MonsterKit.design(id)
		if not d then
			error("it has no model of its own")
		end
		own(name, #d.meshes, function()
			local good = waitFor(function()
				return MonsterKit.dress(m) > 0, MonsterKit.off()
			end)
			return good, MonsterKit.why or string.format("it wasn't made after %d s", ModelHealth.WAIT), MonsterKit.off()
		end, note)
	end
	sample("monsters", function()
		local m = Monsters.build("goblin")
		modelled("monsters", m)
		m:Destroy()
	end)
	sample("bosses", function()
		local BossLooks = need("BossLooks")
		-- (the first that has a model of its own: all but a few world bosses)
		for _, id in BossLooks.ids() do
			if MonsterKit.forBoss(id) then
				local m = Monsters.build("goblin")
				BossLooks.apply(m, id, { rank = 3 })
				modelled("bosses", m, tostring(id))
				m:Destroy()
				return
			end
		end
		error("no boss has a model of its own")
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
