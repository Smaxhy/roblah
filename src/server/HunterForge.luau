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
		fgBuy      { id }                          a weapon off the shop's shelf (the shop's own
		                                           stock and prices: Sim:shopRow, Sim:buyGear)
		fgSell     { id }                          a weapon from the stash sold to the workshop
		fgSupply   { kind = "crystals", n } | { kind = "core", grade }
		                                           materials bought at the Forge (Forge.buySupply)
	Every step needs you AT a forge (the owner's rule): a forge station in the city (the
	weaponsmith on Market Street, a city's forge stall) or the forge bench in your own home (every size has one).
	The screen can be looked at from anywhere: the view says where you are (`at`) and, away from
	a forge, why every button waits (`away`).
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
	local ForgePlace = require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("ForgePlace") :: ModuleScript) :: any

	local function lifeOf(session: any): any
		local life = session and session.profile.Data.life
		return if life and life.alive then life else nil
	end
	-- (the forge stations in the city: filled in below, once the city is built)
	local stations = {}
	local AWAY = "Walk to a forge to work: the smith on Market Street, a stall in any city, or a forge of your own."
	-- where this player stands: "city" (at a forge station), "home" (at their own anvil), or nil
	local function forgeAt(player: Player?, life: any): string?
		if not player or not life then
			return nil
		end
		if S.atPrivateForge and S.atPrivateForge(player, life) then
			return "home"
		end
		-- (the forge bench in the home you walk into: server/HunterLive/Homes, every size has one)
		local homes = S.HunterLive and S.HunterLive.homes
		if homes and homes.atBench and homes.atBench(player) then
			return "home"
		end
		-- (a workshop of your own, or a travelling smith's scroll: server/HunterEstate)
		if S.estateForge and S.estateForge(player, life) then
			return "own"
		end
		local ch = (player :: any).Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		if root then
			for _, counter in stations do
				if counter.Parent and (root.Position - counter.Position).Magnitude <= 16 then
					return "city"
				end
			end
		end
		return nil
	end
	S.forgeAt = forgeAt
	-- how fine the forge is that they stand at (Hunter/ForgePlace, 1 to 3), and who strikes there:
	-- the smith at a stall, you at your own anvil
	local function placeOf(player: Player?, life: any, at: string?): (number, boolean)
		if at == "home" then
			-- (a room of a better home, a better forge; the apartment's private forge by its own step)
			local homes = S.HunterLive and S.HunterLive.homes
			local have = player and homes and homes.inside and homes.inside[player]
			local tier = if have then math.ceil((tonumber(have.tier) or 1) / 2) else (tonumber(life.flags and life.flags.homeTier) or 2)
			return math.clamp(tier, 1, 3), true
		elseif at == "own" then
			local own = life.estate and life.estate.owned and life.estate.owned.workshop
			if type(own) ~= "table" then
				return 1, false -- (a travelling smith, called by a scroll)
			end
			return math.clamp(tonumber(own.tier) or 1, 1, 3), true
		end
		local ch = player and (player :: any).Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		if root then
			for _, counter in stations do
				if counter.Parent and counter.Parent.Name == "BranchForge" and (root.Position - counter.Position).Magnitude <= 16 then
					return 1, false
				end
			end
		end
		return 2, false
	end
	-- (the BUY tab) the shop's weapons, as the shop lists them, with why one can't be bought
	local Bag = S.Engine.Bag
	local function shopWeapons(life: any): { any }
		local out = {}
		local gear = Content.gear
		local full = life.gear and life.gear.weapon and Bag and #(life.stash or {}) >= Bag.cap(life)
		for _, id in (gear and gear.order) or {} do
			local def = gear[id]
			if def and def.slot == "weapon" then
				local row = sim.shopRow and sim:shopRow(life, id)
				if row then
					local base, stars, shiny = Weapons.parse(id)
					row.stars, row.shiny = stars, shiny
					row.power = if base then math.floor(Weapons.power(base, stars, shiny) * 10 + 0.5) / 10 else nil
					row.family = base and Weapons.byId[base] and Weapons.FAMILIES[Weapons.byId[base].family] and Weapons.FAMILIES[Weapons.byId[base].family].name or nil
					if row.owned then
						row.enabled, row.reason = false, "You already have one."
					elseif row.enabled and full then
						row.enabled, row.reason = false, "Your bag is full. Sell a weapon first."
					end
					table.insert(out, row)
				end
			end
		end
		table.sort(out, function(a, b)
			if (a.rank or 0) ~= (b.rank or 0) then
				return (a.rank or 0) < (b.rank or 0)
			end
			if a.price ~= b.price then
				return a.price < b.price
			end
			return a.name < b.name
		end)
		return out
	end
	-- (the SELL tab) every weapon you own, and what the workshop pays for it
	local function sellWeapons(life: any): { any }
		local out = {}
		local hand = life.gear and life.gear.weapon
		local function add(id: string, inHand: boolean)
			local def = Content.gear[id]
			if not def then
				return
			end
			local _, stars, shiny = Weapons.parse(id)
			local row = { id = id, name = def.name, stars = stars, shiny = shiny, pay = sim:gearValue(id), inHand = inHand, enabled = not inHand and not def.keep, rarity = def.rarity }
			if inHand then
				row.reason = "It's in your hand. Equip another weapon first (INVENTORY), then sell this one."
			elseif def.keep then
				row.reason = "Nobody would buy that."
			end
			table.insert(out, row)
		end
		if type(hand) == "string" then
			add(hand, true)
		end
		for _, id in life.stash or {} do
			if type(id) == "string" and string.sub(id, 1, 2) == "w_" then
				add(id, false)
			end
		end
		return out
	end
	local function forgeView(life: any, player: Player?): any
		local v = Forge.view(life)
		v.armor=Forge.armorView(life,Content.gear)
		v.at = forgeAt(player, life)
		v.away = if v.at then nil else AWAY
		-- (the picture the screen is built round: how fine the place is, who strikes, what was seen)
		local mine
		v.tier, mine = placeOf(player, life, v.at)
		v.mine = mine
		v.look = if mine then life.r6 else nil
		v.seen = { star = life.flags ~= nil and life.flags.seen_forge_star == true, enchant = life.flags ~= nil and life.flags.seen_forge_enchant == true }
		v.shop = shopWeapons(life)
		v.sell = sellWeapons(life)
		v.class = Weapons and life.flags and (function()
			for _, c in Weapons.CLASSES do
				if life.flags["class_" .. c] then
					return c
				end
			end
			return nil
		end)() or nil
		return v
	end
	local function answer(life: any, extra: any?, player: Player?): any
		local out = { ok = true, forge = if life then forgeView(life, player) else { weapons = {}, money = 0, crystals = 0, cores = { 0, 0, 0, 0, 0, 0 }, catalog = Forge.catalog(), shop = {}, sell = {}, away = "You need a living life to use the Forge." } }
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
	local function step(player: Player, session: any, run: (any) -> (string?, string?), what: (string) -> string): any
		local life = lifeOf(session)
		if not life then
			return { ok = false, error = "You need a living life to use the Forge." }
		end
		-- (the owner's rule: you work at a forge, in the city or at your own anvil at home)
		if not forgeAt(player, life) then
			return { ok = false, error = AWAY, forge = forgeView(life, player) }
		end
		-- (a card waiting in the life doesn't stop it: the walked city keeps one waiting most of the
		-- time, and a star on a sword changes no choice on the table. A run's minigame does.)
		if life.run then
			return { ok = false, error = "Not now: finish what's in front of you first.", forge = forgeView(life, player) }
		end
		local before = life.money
		local new, why = run(life)
		if not new then
			return { ok = false, error = why or "The Forge can't do that.", forge = forgeView(life, player) }
		end
		local report = sim.newReport()
		local text = what(new)
		sim:push(life, report, { kind = "log", text = text, deltas = { money = life.money - before } })
		restyle(player, life)
		-- (the life screen behind the Forge keeps up: its money, its log)
		S.pushTo(player, S.lifeResponse(session, report))
		return { ok = true, forge = forgeView(life, player), toast = text, gear = new }
	end
	local function nameOf(gearId: string): string
		local def = Content.gear[gearId]
		return (def and def.name) or gearId
	end

	-- (the last step each one did here, for fgStruck: one answer a step, and only for a moment)
	local struck: { [Player]: any } = {}
	pcall(function()
		game:GetService("Players").PlayerRemoving:Connect(function(p)
			struck[p] = nil
		end)
	end)
	local function did(player: Player, res: any): any
		if res.ok and type(res.gear) == "string" then
			struck[player] = { gear = res.gear, until_ = os.clock() + 20 }
		end
		return res
	end

	local handlers = S.handlers
	-- how the show went: { act = "star" | "enchant", n = strikes in time, 0 to 3 }. The step is
	-- long done; a strike in time is worth a little weapon XP (never anything else), and the next
	-- show is the short one
	HunterForge.STRIKE_XP = 6
	function handlers.fgStruck(player, session, payload)
		local life = lifeOf(session)
		local s = struck[player]
		struck[player] = nil
		if not life or not s or os.clock() > s.until_ or type(payload) ~= "table" then
			return { ok = true }
		end
		life.flags = life.flags or {}
		life.flags[if payload.act == "enchant" then "seen_forge_enchant" else "seen_forge_star"] = true
		local n = if payload.act == "enchant" then 0 else math.clamp(math.floor(tonumber(payload.n) or 0), 0, 3)
		local WL = Forge.Levels
		if n > 0 and n == n and WL then
			WL.add(life, s.gear, n * HunterForge.STRIKE_XP)
		end
		return { ok = true, forge = forgeView(life, player) }
	end
	function handlers.fgOpen(player, session)
		return answer(lifeOf(session), nil, player)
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
        if type(payload)=="table" and payload.ward then
            local res=step(player,session,function(life)
                return Forge.inscribe(life,Content.gear,payload)
            end,function() return "Armour upgraded. Wear it to use the bonus." end)
            res.gear=nil
            return res
        end
		local gear = type(payload) == "table" and payload.gear
		return did(player, step(player, session, function(life)
			return Forge.upgrade(life, gear)
		end, function(new)
			return "The Forge raised it to " .. nameOf(new) .. "."
		end))
	end
	function handlers.fgEnchant(player, session, payload)
		local gear = type(payload) == "table" and payload.gear
		local key = type(payload) == "table" and payload.key
		return did(player, step(player, session, function(life)
			return Forge.addEnchant(life, gear, key, type(payload)=="table" and payload.replaceId or nil)
		end, function(new)
			return "Enchanted: " .. nameOf(new) .. "."
		end))
	end
	function handlers.fgRaise(player, session, payload)
		local gear = type(payload) == "table" and payload.gear
		local id = type(payload) == "table" and payload.enchant
		return did(player, step(player, session, function(life)
			return Forge.raise(life, gear, id)
		end, function(new)
			return "The enchant grew stronger: " .. nameOf(new) .. "."
		end))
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

	-- (the BUY tab) a weapon, at the shop's price, by the shop's own rules (Sim:buyGear)
	local function shopStep(player: Player, session: any, run: (any) -> (any, string?)): any
		local life = lifeOf(session)
		if not life then
			return { ok = false, error = "You need a living life to use the Forge." }
		end
		if not forgeAt(player, life) then
			return { ok = false, error = AWAY, forge = forgeView(life, player) }
		end
		local report, why = run(life)
		if not report then
			return { ok = false, error = why or "The Forge can't do that.", forge = forgeView(life, player) }
		end
		S.pushTo(player, S.lifeResponse(session, report))
		local said = nil
		for _, e in report.events or report.entries or {} do
			if type(e) == "table" and e.kind == "log" and type(e.text) == "string" then
				said = e.text
			end
		end
		return { ok = true, forge = forgeView(life, player), toast = said or "Done." }
	end
	function handlers.fgBuy(player, session, payload)
		local id = type(payload) == "table" and payload.id
		if type(id) ~= "string" or string.sub(id, 1, 2) ~= "w_" then
			return { ok = false, error = "That isn't a weapon." }
		end
		return shopStep(player, session, function(life)
			local row = sim:shopRow(life, id)
			if not row then
				return nil, "The Forge doesn't sell that this year."
			end
			return sim:buyGear(life, id)
		end)
	end
	function handlers.fgSell(player, session, payload)
		local id = type(payload) == "table" and payload.id
		if type(id) ~= "string" or string.sub(id, 1, 2) ~= "w_" then
			return { ok = false, error = "That isn't a weapon." }
		end
		return shopStep(player, session, function(life)
			if life.gear and life.gear.weapon == id and not table.find(life.stash or {}, id) then
				return nil, "It's in your hand. Equip another weapon first (INVENTORY), then sell this one."
			end
			return sim:sellGear(life, id)
		end)
	end
	function handlers.fgSupply(player, session, payload)
		local kind = type(payload) == "table" and payload.kind
		local n = type(payload) == "table" and payload.n
		local grade = type(payload) == "table" and payload.grade
		local said = ""
		local res = step(player, session, function(life)
			local text, why = Forge.buySupply(life, kind, n, grade)
			if not text then
				return nil, why
			end
			said = text
			return "supply"
		end, function()
			return said
		end)
		if res.gear == "supply" then
			res.gear = nil
		end
		return res
	end

	-- a forge station in the city opens the screen for whoever uses it
	function HunterForge.openFor(player: Player)
		local session = S.sessions[player]
		if not session then
			return
		end
		S.pushTo(player, { openForge = true, forge = answer(lifeOf(session), nil, player).forge })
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
		-- (the stall's own cloth, trays and poles go: a smithy stands here now. Its look is drawn by
		-- each client that comes near, client/ForgeSets from Hunter/ForgePlace; what a body can bump
		-- into, the anvil and the prompt are the server's and the same for all)
		for _, ch in stall:GetChildren() do
			if ch ~= counter then
				ch:Destroy()
			end
		end
		local branch = stall.Name == "BranchForge"
		-- which way it opens: to the middle of the market street, or to the square of the branch
		local face = if branch then math.pi else 0
		if not branch then
			local street = stall.Parent and stall.Parent:FindFirstChild("Paving")
			if street and street:IsA("BasePart") and street.Position.Z < counter.Position.Z then
				face = math.pi
			end
		end
		local spot = CFrame.new(counter.Position.X, counter.Position.Y - counter.Size.Y / 2, counter.Position.Z) * CFrame.Angles(0, face, 0)
		local anvil = ForgePlace.solid(stall, spot, counter, { tier = if branch then 1 else 2, smith = not branch })
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "ForgePrompt"
		prompt.ActionText = "Forge"
		prompt.ObjectText = if branch then "Weaponsmith" else "Bex Arroway, weaponsmith"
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
		-- (a stall named after this ran, or a city built later: it gets its anvil too, once)
		pcall(function()
			world.DescendantAdded:Connect(function(d: Instance)
				task.defer(function()
					if (d.Name == "ForgeStall" or d.Name == "BranchForge") and d.Parent and not d:FindFirstChild("Anvil") then
						pcall(mount, d)
					end
				end)
			end)
		end)
	end)
end

return HunterForge
