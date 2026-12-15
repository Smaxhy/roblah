--[[
	THE FORGE (BitLeveling, v0.20): forge a weapon's stars, enchant it, raise or take off its
	enchants. Every step is DETERMINISTIC: the cost (Hunter/Forge) is shown before, and paying it
	is the result. Money and materials (mana crystals, monster cores) are checked and taken here,
	on the server; the client only asks.

	Handlers (Request remote), each answers { ok, forge = <the screen>, toast | error }:
		fgOpen     {}                              the screen
		fgForge    { gear }                        ★ +1
		fgEnchant  { gear, key }                   an enchant at level I in a free slot
		fgRaise    { gear, enchant }               an enchant +1 level
		fgRemove   { gear, enchant }               an enchant off
	A step on the weapon in hand changes the walking Hunter's weapon look at once (its enchant
	glow; a new star shows the next time they spawn).

	THE FORGE IN THE CITY: HunterForge.openFor(player) tells that player's client to open the
	Forge screen (a ProximityPrompt at a forge station calls it; the main session wires one).
]]

local HunterForge = {}

function HunterForge.install(S)
	local Content = S.Content
	if not Content.hunterWorld then
		return
	end
	local sim = S.sim
	local HW = S.Engine.HunterWorld
	local Forge = HW.forge and HW.forge()
	local Weapons = HW.weapons()
	if not Forge or not Weapons then
		return
	end
	local okModels, WeaponModels = pcall(function()
		local shared = game:GetService("ReplicatedStorage"):FindFirstChild("LifeSim")
		local hunter = shared and shared:FindFirstChild("Hunter")
		return require((hunter :: any):FindFirstChild("WeaponModels"))
	end)

	local function lifeOf(session: any): any
		local life = session and session.profile.Data.life
		return if life and life.alive then life else nil
	end
	local function answer(life: any, extra: any?): any
		local out = { ok = true, forge = if life then Forge.view(life) else { weapons = {}, money = 0, crystals = 0, cores = { 0, 0, 0, 0, 0, 0 }, catalog = Forge.catalog() } }
		for k, v in extra or {} do
			out[k] = v
		end
		return out
	end
	-- the walking Hunter's weapon shows its enchants straight away
	local function restyle(player: Player, life: any)
		local ch = player.Character
		if not okModels or not ch or not life.gear or type(life.gear.weapon) ~= "string" then
			return
		end
		local base, _, _, list = Weapons.parse(life.gear.weapon)
		if base and ch:GetAttribute("WeaponBase") == base then
			pcall(WeaponModels.enchant, ch, list)
		end
	end
	-- one step: check the life, run it, log it, show the life and the Forge again
    local stations={}
	local function step(player: Player, session: any, run: (any) -> (string?, string?), what: (string) -> string): any
		local life = lifeOf(session)
		if not life then
			return { ok = false, error = "You need a living life to use the Forge." }
		end
        local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        local near=S.atPrivateForge and S.atPrivateForge(player,life) or false
        for _,counter in stations do
            if root and counter.Parent and (root.Position-counter.Position).Magnitude<=16 then near=true break end
        end
        if not near then return {ok=false,error="Follow the Forge marker on the city map."} end
		-- (a card waiting in the life doesn't stop it: the walked city keeps one waiting most of the
		-- time, and a star on a sword changes no choice on the table. A run's minigame does.)
		if life.run then
			return { ok = false, error = "Not now: finish what's in front of you first.", forge = Forge.view(life) }
		end
		local before = life.money
		local new, why = run(life)
		if not new then
			return { ok = false, error = why or "The Forge can't do that.", forge = Forge.view(life) }
		end
		local report = sim.newReport()
		local text = what(new)
		sim:push(life, report, { kind = "log", text = text, deltas = { money = life.money - before } })
		restyle(player, life)
		-- (the life screen behind the Forge keeps up: its money, its log)
		S.pushTo(player, S.lifeResponse(session, report))
		return { ok = true, forge = Forge.view(life), toast = text, gear = new }
	end
	local function nameOf(gearId: string): string
		local def = Content.gear[gearId]
		return (def and def.name) or gearId
	end

	local handlers = S.handlers
	function handlers.fgOpen(_player, session)
		return answer(lifeOf(session))
	end
	function handlers.fgWorkshop(player,session,payload)
        local job=type(payload)=="table" and payload.job
        local message=""
        local response=step(player,session,function(life)
            if life.battle or life.battleWith or life.duel or not life.flags.licensed then return nil,"Finish your raid and bring your licence." end
            local mat=Forge.mats(life)
            if job=="frames" or job=="lenses" then
                if (life.actionsLeft or 0)<1 then return nil,"No actions left this year." end
                life.actionsLeft-=1
                local stat=if job=="frames" then "strength" else "intelligence"
                local amount=if (life.stats[stat] or 0)>=60 then 3 else 2
                mat[job]=(mat[job] or 0)+amount
                life.money+=2
                message=string.format("Workshop shift complete. Earned 2M won and %d %s.",amount,job)
                return "shift"
            end
            local recipe=nil
            for _,r in Forge.blueprints do if r.base==job then recipe=r break end end
            if type(recipe)~="table" then return nil,"Unknown blueprint." end
            local mastered=(life.flags.eliteWins or 0)>=6
            local trained=(life.flags.raidWins or 0)>=3 and math.max(life.stats.strength or 0,life.stats.intelligence or 0)>=60
            local stars=if recipe.elite and mastered then 3 elseif recipe.elite or trained then 2 else 1
            local id=Weapons.gearId(recipe.base,stars,false)
            if not Content.gear[id] then return nil,"Blueprint unavailable." end
            local cost=if recipe.elite then 48 else 6
            life.stash=life.stash or {}
            if #life.stash>=30 or table.find(life.stash,id) or (life.gear and life.gear.weapon==id) then return nil,"Already owned or inventory full." end
            if (mat.frames or 0)<recipe.frames or (mat.lenses or 0)<recipe.lenses or mat.crystals<cost or (recipe.elite and mat.cores[6]<2) then return nil,"Collect the parts shown on the blueprint." end
            mat.frames-=recipe.frames
            mat.lenses-=recipe.lenses
            mat.crystals-=cost
            if recipe.elite then mat.cores[6]-=2 end
            table.insert(life.stash,id)
            message="Crafted "..nameOf(id)..". Equip it from Inventory."
            return id
        end,function() return message end)
        if response.gear=="shift" then response.gear=nil end
        return response
    end
    function handlers.fgForge(player, session, payload)
		local gear = type(payload) == "table" and payload.gear
		return step(player, session, function(life)
			return Forge.upgrade(life, gear)
		end, function(new)
			return "The Forge raised it to " .. nameOf(new) .. "."
		end)
	end
	function handlers.fgEnchant(player, session, payload)
		local gear = type(payload) == "table" and payload.gear
		local key = type(payload) == "table" and payload.key
		return step(player, session, function(life)
			return Forge.addEnchant(life, gear, key)
		end, function(new)
			return "Enchanted: " .. nameOf(new) .. "."
		end)
	end
	function handlers.fgRaise(player, session, payload)
		local gear = type(payload) == "table" and payload.gear
		local id = type(payload) == "table" and payload.enchant
		return step(player, session, function(life)
			return Forge.raise(life, gear, id)
		end, function(new)
			return "The enchant grew stronger: " .. nameOf(new) .. "."
		end)
	end
	function handlers.fgRemove(player, session, payload)
		local gear = type(payload) == "table" and payload.gear
		local id = type(payload) == "table" and payload.enchant
		return step(player, session, function(life)
			return Forge.removeEnchant(life, gear, id)
		end, function(new)
			return "The enchant is gone: " .. nameOf(new) .. "."
		end)
	end

	-- a forge station in the city opens the screen for whoever uses it
	function HunterForge.openFor(player: Player)
		local session = S.sessions[player]
		if not session then
			return
		end
		S.pushTo(player, { openForge = true, forge = answer(lifeOf(session)).forge })
	end
	S.HunterForge = HunterForge

	-- the weaponsmith on Market Street (server/HunterLive/Map marks the stall): an anvil on the
	-- counter, a fire beside it, a sign, and the prompt that opens the Forge
	task.defer(pcall, function()
		local okWs, ws = pcall(function()
			return game:GetService("Workspace")
		end)
		local world = okWs and ws and ws:FindFirstChild("BitLevelingLive")
        if not world then return end
        local function mount(stall)
            local counter=stall:FindFirstChild("Counter")
            if not counter or not counter:IsA("BasePart") then return end
            table.insert(stations,counter)
		local function piece(props: any): Part
			local p = Instance.new("Part")
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
			p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
			for k, v in props do
				(p :: any)[k] = v
			end
			p.Parent = stall
			return p
		end
		local top = counter.Position + Vector3.new(0, counter.Size.Y / 2, 0)
		local anvil = piece({ Name = "Anvil", Size = Vector3.new(2.6, 1.4, 1.2), Position = top + Vector3.new(-2, 0.7, 0), Color = Color3.fromRGB(58, 60, 66), Material = Enum.Material.Metal })
		anvil:SetAttribute("WorldRole", "anvil")
		local fire = piece({ Name = "ForgeFire", Shape = Enum.PartType.Ball, Size = Vector3.new(1.6, 1.6, 1.6), Position = top + Vector3.new(2.6, 0.8, 0), Color = Color3.fromRGB(255, 130, 40), Material = Enum.Material.Neon })
		local light = Instance.new("PointLight")
		light.Color, light.Brightness, light.Range = Color3.fromRGB(255, 150, 70), 2.5, 16
		light.Parent = fire
		local sign = piece({ Name = "ForgeSign", Size = Vector3.new(8, 2, 0.3), Position = counter.Position + Vector3.new(0, 7, 0), Color = Color3.fromRGB(40, 30, 24), Material = Enum.Material.Wood })
		sign:SetAttribute("WorldRole", "sign_frame")
		for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
			local g = Instance.new("SurfaceGui")
			g.Face = face
			g.CanvasSize = Vector2.new(400, 100)
			local t = Instance.new("TextLabel")
			t.Size = UDim2.fromScale(1, 1)
			t.BackgroundTransparency = 1
			t.Text = "FORGE · STARS & ENCHANTS"
			t.TextScaled = true
			t.Font = Enum.Font.GothamBold
			t.TextColor3 = Color3.fromRGB(255, 196, 120)
			t.Parent = g
			g.Parent = sign
		end
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "ForgePrompt"
		prompt.ActionText = "Forge"
		prompt.ObjectText = "Weaponsmith"
		prompt.HoldDuration = 0.25
		prompt.MaxActivationDistance = 12
		prompt.RequiresLineOfSight = false
		-- (clear of the fight's keys: E is a skill, F the guard, V a duel)
		prompt.KeyboardKeyCode = Enum.KeyCode.J
		prompt.GamepadKeyCode = Enum.KeyCode.DPadRight
		prompt.Triggered:Connect(function(player: Player)
			HunterForge.openFor(player)
		end)
		prompt.Parent = anvil
        end
        for _,stall in world:GetDescendants() do
            if stall.Name=="ForgeStall" or stall.Name=="BranchForge" then mount(stall) end
        end
	end)
end

return HunterForge
