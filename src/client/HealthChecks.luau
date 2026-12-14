--[[
	THE CLIENT'S HEALTH CHECKS (BitLeveling; Hunter/Health holds the results). Run once from
	init.client, beside the systems starting: the things that can be checked without playing.

	  animations   every R6 animation the characters use, fetched (ContentProvider:PreloadAsync):
	               one that won't load names its id
	  faces        a Hunter built here (Hunter/R6Rig): its face drawn on its round head
	  icons        every icon (UI/Emblem) drawn once
	  alerts       the alerts' module and its layer (UI/Alerts)
	  lighting     the place's Lighting.Technology (Voxel or Compatibility is the old flat look)
	  kit/mesh     what the Mesh API made of the kit (Hunter/KitFromData: built, building, or
	               why not: EditableMesh not allowed, out of memory...)
	  models: ...  each group of 3D models (characters, weapons, monsters, bosses, city) as this
	               client draws them: models, or blocks and why (Hunter/ModelHealth)
	Then it waits for the app and the live city to finish starting (at most WAIT seconds), asks
	the server for its own list (the Request remote's "health"), and prints the one block
	(Studio only: Health.print).
		HealthChecks.run(Health, { shared, client })
]]

local HealthChecks = {}

HealthChecks.WAIT = 45 -- seconds the block waits for the systems still starting

local function check(Health: any, name: string, fn: () -> (boolean, string?))
	local ok, good, note = pcall(fn)
	if not ok then
		Health.fail(name, good)
	elseif good == false then
		Health.fail(name, note or "failed")
	else
		Health.ok(name, note)
	end
end

function HealthChecks.run(Health: any, ctx: any)
	local shared: Instance = ctx.shared
	local client: Instance = ctx.client
	local hunter = shared:FindFirstChild("Hunter")
	local ui = client:FindFirstChild("UI")
	local R6Rig: any = nil
	pcall(function()
		R6Rig = require(hunter:FindFirstChild("R6Rig") :: any)
	end)

	-- the animations: Roblox's own R6 set (Hunter/R6Rig.ANIMS); each must load in this place
	check(Health, "animations", function()
		if not R6Rig or type(R6Rig.ANIMS) ~= "table" then
			return false, "Hunter/R6Rig didn't load"
		end
		local ContentProvider = game:GetService("ContentProvider")
		local list, ids = {}, {}
		for _, asset in R6Rig.ANIMS do
			if not ids[asset] then
				ids[asset] = true
				local a = Instance.new("Animation")
				a.AnimationId = asset
				table.insert(list, a)
			end
		end
		local bad = {}
		ContentProvider:PreloadAsync(list, function(contentId: string, status: Enum.AssetFetchStatus)
			if status ~= Enum.AssetFetchStatus.Success then
				table.insert(bad, string.format("%s (%s)", tostring(contentId), status.Name))
			end
		end)
		if #bad > 0 then
			return false, string.format("%d of %d didn't load: %s", #bad, #list, table.concat(bad, ", "))
		end
		return true, string.format("%d R6 animations load", #list)
	end)

	-- a face on a round head
	check(Health, "faces", function()
		if not R6Rig then
			return false, "Hunter/R6Rig didn't load"
		end
		local model = R6Rig.build({}, { npc = true, name = "HealthCheck" })
		local head = model:FindFirstChild("Head")
		local bits = if head then #head:GetDescendants() else 0
		local drawn = model:GetAttribute("FaceDrawn")
		model:Destroy()
		if not head then
			return false, "the rig has no Head"
		end
		if drawn == nil or bits < 3 then
			return false, string.format("no face drawn (%d pieces on the head)", bits)
		end
		return true, string.format("face %s, %d pieces", tostring(drawn), bits)
	end)

	-- every icon drawn once
	check(Health, "icons", function()
		local Emblem = require(ui:FindFirstChild("Emblem") :: any)
		local n, bad = 0, {}
		for _, id in Emblem.ids do
			local ok, frame = pcall(Emblem.make, id, 20)
			if ok and frame then
				n += 1
				frame:Destroy()
			else
				table.insert(bad, id)
			end
		end
		if #bad > 0 then
			return false, string.format("%d icons failed: %s", #bad, table.concat(bad, ", ", 1, math.min(#bad, 6)))
		end
		return true, string.format("%d icons draw", n)
	end)

	-- the alerts (every toast and warning goes through them)
	check(Health, "alerts", function()
		local Alerts = require(ui:FindFirstChild("Alerts") :: any)
		return type(Alerts.push) == "function", "UI/Alerts has no push"
	end)

	-- wait for the systems still starting, then the kit's state, the server's list, the block
	local t0 = os.clock()
	local function started(name: string): boolean
		local e = Health.get and Health.get(name)
		return e ~= nil and e.ok ~= nil
	end
	while os.clock() - t0 < HealthChecks.WAIT and not (started("app") and started("city walk") and started("skills")) do
		task.wait(1)
	end
	-- the light: Roblox's oldest (Voxel, Compatibility) has no sun shadows and looks flat ("an
	-- old Roblox game"); only Studio (or the plugin's Install) can change Technology
	check(Health, "lighting", function()
		local L = game:GetService("Lighting")
		local okT, tech = pcall(function()
			return (L :: any).Technology
		end)
		local name = if okT and tech then tech.Name else "?"
		local shadows = L.GlobalShadows
		if name == "Voxel" or name == "Compatibility" or name == "Legacy" then
			return false, string.format("%s lighting (old, flat): in Studio, Lighting > Technology > ShadowMap or Future, then save (or the plugin's Install / Update game)", name)
		end
		return true, string.format("%s, shadows %s", name, if shadows then "on" else "off")
	end)
	check(Health, "kit/mesh", function()
		local mod = hunter and hunter:FindFirstChild("KitFromData")
		if not mod then
			return true, "no kit in this place: parts only"
		end
		local KitFromData = require(mod :: any)
		local state = KitFromData.state("kit")
		local why = KitFromData.why("kit")
		local made, total = KitFromData.progress("kit")
		if state == "failed" or state == "halted" then
			return false, string.format("Mesh API: no meshes (%s), parts are used", tostring(why or state))
		end
		return true, string.format("Mesh API: %s (%s of %s meshes)%s", state, tostring(made), tostring(total), if why then ", " .. tostring(why) else "")
	end)
	-- (v-models) each group of 3D models: shown as models, fell back to blocks (and why), or
	-- failed (Hunter/ModelHealth); a kit still being built here gets a little longer first
	pcall(function()
		local KitFromData = require(hunter:FindFirstChild("KitFromData") :: any)
		local t1 = os.clock()
		while os.clock() - t1 < 30 and (KitFromData.state("kit") == "building" or KitFromData.state("kit") == "waiting") do
			task.wait(1)
		end
	end)
	check(Health, "models", function()
		local ModelHealth = require(hunter:FindFirstChild("ModelHealth") :: any)
		ModelHealth.run(Health, hunter, "client")
		return true, "each group below"
	end)
	local others = nil
	pcall(function()
		local remotes = shared:WaitForChild("Remotes", 10)
		local request = remotes and remotes:WaitForChild("Request", 10) :: RemoteFunction?
		if request then
			local res = request:InvokeServer("health")
			if type(res) == "table" and type(res.entries) == "table" then
				others = res.entries
			end
		end
	end)
	if others == nil then
		others = { { name = "server", ok = false, note = "no answer to the health request", side = "server" } }
	end
	Health.print(others)
end

return HealthChecks
