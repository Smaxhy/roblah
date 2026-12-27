--[[
	THE PLACES PLAYERS OWN, IN THE WALKED CITY (BitLeveling, server). What a place is and does is
	Games/BitLeveling/Property; its street side is Hunter/PlaceLook, its inside Hunter/PlaceInside (a
	home's rooms: Homes). This module runs them:

	ON THE STREET  every kind of place has one lot (Map.lots), the same for everybody. Whose building
	               a player sees there: their own; else the finest one anybody on this server has;
	               else a fence with what it costs. The server only says who owns what (the folder
	               ReplicatedStorage.HunterPlaces, a child for each player walking the city); each client
	               draws it (client/PlaceSets). The door follows the same rule, so you always go into
	               the building you are looking at. The six homes have lots of their own on two streets
	               (Hunter/HomeLook); a rented room is in the first of them.
	INSIDE         an inside is built when somebody goes in and taken away when the last one leaves:
	               one for each owner and place, far under the city. The owner's callers stand by the
	               door, the staff at their work, the trophies and weapons on their spots. At home:
	               the family, a bed (a good start in the next Gate), clothes, the stash, a forge, the
	               UPGRADE board, a sign in each room that could be added, and once a year a party.
	WHAT YOU DO    the thing in the middle is what the place is for. A caller, or a shift, takes two
	               bits of work at two spots (the player's attribute PlaceStep says which is next, and
	               their client points at it). Trouble is put right by hand where it is.
	OUT            onto the street in front of that very door, facing the road.

		PlaceRooms.install(L) -> api
			api.enter(player, owner?, id?) -> ok, why      api.leave(player)      api.forget(player)
			api.go(player, id) -> ok, why                  stand in front of its door
			api.at(player) -> { id, owner, mine, tier }?   api.isHome(player)     api.atBench(player)
			api.homeStreet(life) -> CFrame?                api.finest(id) -> Player?, tier
			api.start(player, job) -> ok, why              api.sync(player)       api.atUse(player, use)
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Homes = require(script.Parent:WaitForChild("Homes")) :: any
local Landing = require(script.Parent:WaitForChild("Landing")) :: any
local Hunter = ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Hunter")
local PlaceLook = require(Hunter:WaitForChild("PlaceLook")) :: any
local PlaceInside = require(Hunter:WaitForChild("PlaceInside")) :: any
local HomeLook = require(Hunter:WaitForChild("HomeLook")) :: any

local PlaceRooms = {}

local V = Vector3.new
local function isHomeLot(id: string): boolean
	return string.sub(id, 1, 5) == "home_"
end
-- who knows a lot's street side: a home's Hunter/HomeLook, a business's Hunter/PlaceLook
local function lookOf(id: string): any
	return if isHomeLot(id) then HomeLook else PlaceLook
end
-- a rented room is in the house with the rooftop home
PlaceRooms.RENT = "home_rooftop"
PlaceRooms.STEP_REACH = 12
-- what the thing in the middle says
PlaceRooms.USE = {
	forge = "Forge", gear = "Gear", train = "Train an hour", craft = "Craft", guild = "The guild's book", heal = "Heal", till = "Work a shift",
	exchange = "Exchange", travel = "Fly somewhere", guards = "Call the team", gate = "Open the Gate", studio = "Go on air", office = "Work a morning", rest = "Rest",
}

function PlaceRooms.install(L: any): any
	local S, sim, Map, walking, lifeOf, world = L.S, L.sim, L.Map, L.walking, L.lifeOf, L.world
	local Property = sim.pack.estate.Property
	local Assets = sim.pack.estate.Assets
	local function busy(player: Player): string?
		return L.busy and L.busy(player) or nil
	end
	local function handler(name: string): any
		return S.handlers and S.handlers[name]
	end
	local folder = Instance.new("Folder")
	folder.Name = "Places"
	folder.Parent = world
	local api: any = { inside = {} :: { [Player]: any }, rooms = {} :: { [string]: any }, jobs = {} :: { [Player]: any } }

	local function lifeFor(player: any): any
		local session = player and S.sessions[player]
		local life = session and lifeOf(session)
		return if life and life.alive then life else nil
	end
	local function toast(player: Player, text: string)
		pcall(S.pushTo, player, { toast = text })
	end
	local function nameOf(player: any): string
		return tostring(player.DisplayName or player.Name)
	end

	-- ── who owns what (for the clients) ─────────────────────────────────────
	local pub = ReplicatedStorage:FindFirstChild("HunterPlaces")
	if pub then
		pub:Destroy()
	end
	pub = Instance.new("Folder")
	pub.Name = "HunterPlaces"
	for id, lot in Map.lots or {} do
		pub:SetAttribute("at_" .. id, lot.at)
	end
	pub.Parent = ReplicatedStorage
	local shown: { [Player]: string } = {}
	local function tierAt(player: any, id: string): number
		local life = walking[player] and lifeFor(player)
		if not life then
			return 0
		end
		if isHomeLot(id) then
			local h = Property.home(life)
			return if h.id == id then 1 + h.rooms else 0
		end
		return Assets.tierOf(life, id)
	end
	function api.finest(id: string): (Player?, number)
		local best, bestT = nil, 0
		for player in walking do
			local t = tierAt(player, id)
			if t > bestT or (t == bestT and t > 0 and best and player.UserId < best.UserId) then
				best, bestT = player, t
			end
		end
		return best, bestT
	end
	-- (now: GetServerTimeNow on every client is the same clock)
	local function crestOf(player: any): Color3
		return Color3.fromHSV((player.UserId * 0.137) % 1, 0.55, 0.78)
	end
	local madeOf: (Player, any) -> string
	function api.sync(player: Player)
		local row = pub:FindFirstChild(tostring(player.UserId))
		local life = walking[player] and lifeFor(player)
		if not life then
			if row then
				row:Destroy()
			end
			shown[player] = nil
			return
		end
		local bits = {}
		for id in Map.lots or {} do
			local t = tierAt(player, id)
			if t > 0 then
				local o = Property.record(life, if isHomeLot(id) then "home" else id)
				table.insert(bits, string.format("%s=%d,%d", id, t, tonumber(o and o.works) or 0))
			end
		end
		table.sort(bits)
		local text = table.concat(bits, ";")
		if not row then
			row = Instance.new("Folder")
			row.Name = tostring(player.UserId)
			row:SetAttribute("Owner", nameOf(player))
			row:SetAttribute("Crest", crestOf(player))
		end
		-- (on the banners of their guild tower and their estate: shared/Hunter/PlaceLook)
		row:SetAttribute("Logo", player:GetAttribute("GuildLogo"))
		-- (how their home is done up shows at its door too: shared/Hunter/HomeLook)
		row:SetAttribute("Finish", Property.finishOf(life))
		if Property.home(life).id == nil then
			text ..= ";rent"
		end
		if shown[player] ~= text then
			row:SetAttribute("Owns", text)
			shown[player] = text
		end
		if not row.Parent then
			row.Parent = pub
		end
	end

	-- ── the doors ───────────────────────────────────────────────────────────
	-- where you come out: in front of the door, the street before you
	local function streetOf(life: any, id: string): CFrame?
		local at = if id == "home" then Property.home(life).id or PlaceRooms.RENT else id
		local lot = Map.lots and Map.lots[at]
		return if lot then lookOf(at).street(lot.at, at) else nil
	end
	function api.homeStreet(life: any): CFrame?
		return streetOf(life, "home")
	end
	api.streetOf = streetOf
	do
		local first = Map.lots and Map.lots[PlaceRooms.RENT]
		api.street = if first then HomeLook.street(first.at, PlaceRooms.RENT) else nil
	end

	-- ── the insides ─────────────────────────────────────────────────────────
	local slots: { [number]: string } = {}
	local function slotFor(key: string): number
		local k = 1
		while slots[k] do
			k += 1
		end
		slots[k] = key
		return k
	end
	local function prompt(host: Instance, name: string, action: string, object: string, hold: number?): ProximityPrompt
		local p = Instance.new("ProximityPrompt")
		p.Name, p.ActionText, p.ObjectText = name, action, object
		p.HoldDuration = hold or 0.2
		p.MaxActivationDistance = 10
		p.RequiresLineOfSight = false
		-- (J, clear of the fight's keys)
		p.KeyboardKeyCode, p.GamepadKeyCode = Enum.KeyCode.J, Enum.KeyCode.DPadRight
		p.Parent = host
		if name == "StepPrompt" then
			p:AddTag("PlaceStep")
		end
		return p
	end
	local function stand(parent: Instance, key: string, name: string, cf: CFrame, scale: number?): Model?
		local ok, rig = pcall(function()
			local Looks = require(Hunter:WaitForChild("Looks")) :: any
			local R6Rig = require(Hunter:WaitForChild("R6Rig")) :: any
			local look = Looks.forPerson(key, nil, { mixed = true, civilian = true })
			local m = R6Rig.build(look, { name = name, npc = true, civilian = true, weapon = false })
			m.Name = "Person"
			R6Rig.pose(m, cf * CFrame.new(0, 3, 0))
			for _, p in m:GetDescendants() do
				if p:IsA("BasePart") then
					p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
				end
			end
			local root = m:FindFirstChild("HumanoidRootPart")
			if root then
				root.Anchored = true
			end
			local hum = m:FindFirstChildOfClass("Humanoid")
			if hum then
				hum.DisplayName = name
			end
			m.Parent = parent
			-- (a child: the whole figure smaller, its feet still on the floor)
			if scale then
				pcall(function()
					m:ScaleTo(scale)
					m:PivotTo(cf * CFrame.new(0, 3 * scale, 0))
				end)
			end
			return m
		end)
		if not ok then
			warn("[Places] " .. tostring(rig))
		end
		return if ok then rig else nil
	end
	-- the real weapon, as parts, upright on the rack
	local function onRack(gear: string): any
		return function(model: Model, cf: CFrame)
			local Weapons = require(Hunter:WaitForChild("Weapons")) :: any
			local WeaponModels = require(Hunter:WaitForChild("WeaponModels")) :: any
			local base, stars, shiny = Weapons.parse(gear)
			if not base then
				return
			end
			local arms = Instance.new("Model")
			for _, side in { "Right", "Left" } do
				local a = Instance.new("Part")
				a.Name, a.Anchored, a.Size = side .. " Arm", true, V(1, 2, 1)
				a.CFrame = CFrame.new(if side == "Right" then 1.5 else -1.5, 0, 0)
				a.Parent = arms
			end
			local pieces = WeaponModels.attach(arms, base, stars, shiny)
			local lo, hi = V(math.huge, math.huge, math.huge), V(-math.huge, -math.huge, -math.huge)
			for _, p in pieces do
				local at = p.CFrame.Position
				local r = p.Size.Magnitude / 4
				lo, hi = lo:Min(at - V(r, r, r)), hi:Max(at + V(r, r, r))
			end
			local size, mid = hi - lo, (hi + lo) / 2
			-- (its longest way up)
			local turn = CFrame.new()
			if size.Z >= size.X and size.Z >= size.Y then
				turn = CFrame.Angles(math.pi / 2, 0, 0)
			elseif size.X >= size.Y then
				turn = CFrame.Angles(0, 0, math.pi / 2)
			end
			for _, p in pieces do
				for _, d in p:GetDescendants() do
					if d:IsA("WeldConstraint") or d:IsA("Trail") then
						d:Destroy()
					end
				end
				p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
				p.CFrame = cf * turn * (CFrame.new(-mid) * p.CFrame)
				p.Parent = model
			end
			arms:Destroy()
		end
	end
	local function monsterName(kind: string): string
		local ok, name = pcall(function()
			return (require(Hunter:WaitForChild("Monsters")) :: any).DEFS[kind].name
		end)
		return if ok and type(name) == "string" then name else (string.gsub(kind, "_", " "))
	end
	api.monsterName = monsterName

	local use: (Player, any) -> ()
	local onStep: (Player, any, number) -> ()

	-- a party: guests round the room, paper lanterns, and confetti that falls the whole time
	local GUESTS = { { -3.4, -2.6 }, { 3.6, -2.2 }, { -2.8, 3.4 }, { 3.2, 3.8 } }
	local LANTERNS = { Color3.fromRGB(236, 112, 92), Color3.fromRGB(246, 196, 96), Color3.fromRGB(120, 196, 170), Color3.fromRGB(150, 150, 230) }
	local function feast(live: Instance, room: any)
		local mid = room.plan.family[1]
		if not mid then
			return
		end
		for k, g in GUESTS do
			local at = mid * CFrame.new(g[1], 0, g[2])
			-- (only where there is a floor and nobody's furniture)
			local free = true
			for _, d in room.model:GetDescendants() do
				if d:IsA("BasePart") and d.CanCollide then
					local l, s = d.CFrame:PointToObjectSpace(at.Position + V(0, 2.6, 0)), d.Size / 2
					if math.abs(l.X) < s.X + 1 and math.abs(l.Y) < s.Y + 1.4 and math.abs(l.Z) < s.Z + 1 then
						free = false
						break
					end
				end
			end
			if free then
				stand(live, "guest:" .. room.key .. ":" .. k, "A guest", CFrame.lookAt(at.Position, V(mid.Position.X, at.Position.Y, mid.Position.Z)))
			end
		end
		local b = PlaceInside.pen(live, mid)
		for k, tone in LANTERNS do
			local x = -7.5 + k * 3
			local lamp = b("PartyLantern", x, 8.6 - math.abs(k - 2.5) * 0.3, 0, 1, 1.3, 1, tone, Enum.Material.Neon)
			b("PartyCord", x, 10.4, 0, 0.1, 2.6, 0.1, Color3.fromRGB(62, 66, 74), Enum.Material.Metal)
			local light = Instance.new("PointLight")
			light.Color, light.Range, light.Brightness, light.Shadows = tone, 12, 0.7, false
			light.Parent = lamp
			local rain = Instance.new("ParticleEmitter")
			rain.Color = ColorSequence.new(tone)
			rain.Size = NumberSequence.new(0.22)
			rain.Lifetime = NumberRange.new(2.6, 3.4)
			rain.Rate, rain.Speed = 5, NumberRange.new(0.6, 1.4)
			rain.Acceleration = V(0, -2.2, 0)
			rain.SpreadAngle = Vector2.new(180, 180)
			rain.RotSpeed = NumberRange.new(-160, 160)
			rain.LightEmission = 0.3
			rain.Parent = lamp
		end
	end

	-- a debt: the bank's letters on a little stand beside the front door, where there is room for it
	local function letters(live: Instance, room: any)
		local spawn = room.plan.spawn
		local at: CFrame? = nil
		for _, x in { 5, -5, 7, -7, 9, -9, 11, -11 } do
			for _, z in { 1.5, -1, -3.5 } do
				local cf = spawn * CFrame.new(x, 0, z)
				local free = at == nil
				for _, d in if free then room.model:GetDescendants() else {} do
					if d:IsA("BasePart") and d.Name ~= "Floor" then
						local l, s = d.CFrame:PointToObjectSpace((CFrame.new(room.at) * cf).Position), d.Size / 2
						if math.abs(l.X) < s.X + 1.3 and math.abs(l.Y) < s.Y + 2 and math.abs(l.Z) < s.Z + 1.3 then
							free = false
							break
						end
					end
				end
				if free then
					at = cf
				end
			end
		end
		if not at then
			return
		end
		local b = PlaceInside.pen(live, CFrame.new(room.at) * at * CFrame.new(0, -3, 0))
		b("BankStand", 0, 1.2, 0, 2.2, 2.4, 1.6, Color3.fromRGB(96, 74, 54), Enum.Material.Wood)
		b("BankStandTop", 0, 2.5, 0, 2.6, 0.2, 2, Color3.fromRGB(74, 56, 40), Enum.Material.Wood)
		local tray = nil
		for k, l in { { 0, 0, 236, 230, 214 }, { 0.12, 14, 246, 242, 230 }, { 0.24, -9, 214, 204, 186 } } do
			tray = b("BankLetters", 0, 2.66 + l[1], 0, 1.5, 0.1, 1, Color3.fromRGB(l[3], l[4], l[5]), nil, nil, CFrame.Angles(0, math.rad(l[2]), 0))
			b("BankSeal", 0.4, 2.72 + l[1], 0.2 - k * 0.1, 0.3, 0.06, 0.3, Color3.fromRGB(168, 52, 48))
		end
		prompt(tray, "BankPrompt", "Pay the bank", "Letters").Triggered:Connect(function(who: Player)
			if who ~= room.owner then
				toast(who, "Somebody else's letters.")
				return
			end
			local f = handler("plBank")
			local res = f and f(who, S.sessions[who], {})
			if res and (res.toast or res.error) then
				toast(who, res.toast or res.error)
			end
		end)
	end

	-- what changes while you stand there: the callers, the trouble, what is on the set spots
	local function dress(room: any)
		local life = lifeFor(room.owner)
		local o = life and Property.record(life, room.id)
		if not o then
			return
		end
		local decor = Property.showing(life, room.id)
		local loops = S.sim and S.sim.pack.lifeLoops
		local kin = if room.id == "home" then Property.atHome(life, #room.plan.family, loops) else {}
		local owes = room.id == "home" and type(life.loops) == "table" and (tonumber(life.loops.debt) or 0) > 0
		local party = room.party ~= nil and room.party > os.clock()
		local bits = { table.concat(o.calls or {}, ","), tostring(o.trouble), tostring(Property.home(life).rooms), tostring(owes), o.staff and o.staff[1] and o.staff[1].name or "", tostring(party) }
		for _, r in kin do
			table.insert(bits, tostring(r.id) .. ":" .. r.age)
		end
		for n = 1, #room.plan.spots do
			table.insert(bits, decor[n] or "-")
		end
		local sig = table.concat(bits, "|")
		if room.sig == sig then
			return
		end
		room.sig = sig
		if room.live then
			room.live:Destroy()
		end
		local live = Instance.new("Folder")
		live.Name = "Live"
		room.live = live
		local def = Property.PLACES[room.id]
		for i, k in o.calls or {} do
			local cf = room.plan.wait[i]
			local c = def.calls[k]
			local rig = cf and c and stand(live, "caller:" .. room.id .. ":" .. k, c.who, cf)
			local host = rig and (rig:FindFirstChild("HumanoidRootPart") or rig.PrimaryPart)
			if host then
				prompt(host, "TalkPrompt", "Talk", c.who).Triggered:Connect(function(who: Player)
					if who == room.owner then
						pcall(S.pushTo, who, { openPlaces = { id = room.id, call = i } })
					else
						toast(who, "They are waiting for " .. nameOf(room.owner) .. ".")
					end
				end)
			end
		end
		-- (at home: whoever lives there or came by, each with a word for you once a year)
		for i, r in kin do
			local rig = stand(live, "kin:" .. tostring(r.id), r.name, room.plan.family[i], if r.age < 5 then 0.5 elseif r.age < 13 then 0.7 else nil)
			local host = rig and (rig:FindFirstChild("HumanoidRootPart") or rig.PrimaryPart)
			if host then
				prompt(host, "KinPrompt", "Sit down", r.name).Triggered:Connect(function(who: Player)
					if who ~= room.owner then
						toast(who, r.name .. ": \"Make yourself at home.\"")
						return
					end
					-- (their words and yours, as a panel: server/HunterLive/HomeTable)
					local T = S.HunterLive and S.HunterLive.table
					if T and T.open(who, r.id) then
						return
					end
					local f = handler("plTalk")
					local res = f and f(who, S.sessions[who], { rel = r.id })
					if res and (res.toast or res.error) then
						toast(who, res.toast or res.error)
					end
				end)
			end
		end
		if party then
			feast(live, room)
		end
		if owes then
			letters(live, room)
		end
		if o.trouble then
			local _, host = PlaceInside.broken(live, room.plan.trouble, room.id)
			prompt(host, "FixPrompt", def.fix, def.trouble[o.trouble] or "Trouble", 1.6).Triggered:Connect(function(who: Player)
				if who == room.owner then
					local f = handler("plFix")
					local res = f and f(who, S.sessions[who], { id = room.id })
					if res and not res.ok then
						toast(who, res.error)
					end
				else
					toast(who, "That is " .. nameOf(room.owner) .. "'s to put right.")
				end
			end)
		end
		for n, cf in room.plan.spots do
			local item = decor[n]
			if item then
				local head = string.sub(item, 1, 2)
				PlaceInside.standing(live, cf, item, {
					name = if head == "t_" then monsterName(string.sub(item, 3)) else nil,
					weapon = if head == "w_" then onRack(item) else nil,
				})
			end
		end
		live.Parent = room.model
	end

	local function wire(room: any)
		for _, pp in room.model:GetDescendants() do
			if pp:IsA("ProximityPrompt") then
				(pp :: any).Triggered:Connect(function(who: Player)
					local have = api.inside[who]
					if not have or have.room ~= room then
						return
					end
					if pp.Name == "LeavePrompt" then
						api.leave(who)
					elseif pp.Name == "DeskPrompt" then
						if have.mine then
							pcall(S.pushTo, who, { openPlaces = { id = room.id } })
						else
							toast(who, "The day book of " .. nameOf(room.owner) .. ". Nothing in it for you.")
						end
					elseif pp.Name == "StepPrompt" then
						onStep(who, have, pp:GetAttribute("Step"))
					elseif pp.Name == "ForgePrompt" then
						if S.HunterForge and S.HunterForge.openFor then
							S.HunterForge.openFor(who)
						end
					elseif pp.Name == "GearPrompt" then
						pcall(S.pushTo, who, { openGear = true })
					elseif pp.Name == "RestPrompt" then
						local hum = who.Character and who.Character:FindFirstChildOfClass("Humanoid")
						if hum and hum.Health > 0 then
							hum.Health = hum.MaxHealth
						end
						local life = have.mine and lifeFor(who)
						toast(who, if life then Property.sleep(life, S.sim and S.sim.pack.lifeLoops) else "You rest for a while. You feel fully healed.")
					elseif pp.Name == "LookPrompt" then
						pcall(S.pushTo, who, { openWardrobe = true })
					elseif pp.Name == "StorePrompt" then
						pcall(S.pushTo, who, { openGear = true })
					elseif pp.Name == "BoardPrompt" then
						if have.mine then
							pcall(S.pushTo, who, { openPlaces = { id = "home", part = "building" } })
						else
							toast(who, "What " .. nameOf(room.owner) .. " wants to build next.")
						end
					elseif pp.Name == "RoomPrompt" then
						if not have.mine then
							toast(who, "This is " .. nameOf(room.owner) .. "'s to build.")
							return
						end
						if pp:GetAttribute("Room") ~= room.rooms + 1 then
							toast(who, "Add the " .. string.lower(Property.ROOMS[room.rooms + 1].name) .. " first: it is on the upgrade board.")
							return
						end
						local f = handler("plRoom")
						local res = f and f(who, S.sessions[who], {})
						if res and (res.toast or res.error) then
							toast(who, res.toast or res.error)
						end
						if res and res.ok then
							-- (the same spot, in the finished room)
							local root = who.Character and who.Character:FindFirstChild("HumanoidRootPart")
							local off = root and (root :: BasePart).CFrame.Position - room.at
							local ok = api.enter(who)
							local now = api.inside[who]
							if ok and off and now then
								who.Character:PivotTo(CFrame.new(now.at + off))
							end
						end
					elseif pp.Name == "UsePrompt" then
						use(who, have)
					end
				end)
			end
		end
	end

	-- (what a home's inside is made from: another one, and it is built again)
	function madeOf(owner: Player, life: any): string
		return table.concat({ Property.home(life).rooms, Property.finishOf(life), Property.lookOf(life) or "own", if Property.finishOf(life) >= 3 then tostring(owner:GetAttribute("GuildLogo")) else "" }, "|")
	end
	local function build(owner: Player, life: any, id: string): any
		local key = owner.UserId .. ":" .. id
		local tier = Property.tier(life, id)
		local slot = slotFor(key)
		local at = Homes.slotAt(slot)
		local room: any = { key = key, owner = owner, id = id, tier = tier, slot = slot, at = at }
		local def = Property.PLACES[id]
		if id == "home" then
			-- (the rooms added to a home: a finer forge, a circle on the floor; Property.ROOMS)
			local h = Property.home(life)
			local model, plan = Homes.build(folder, tier, at, h.rooms, {
				ride = life.gear and life.gear.ride, crest = crestOf(owner), owner = nameOf(owner),
				finish = Property.finishOf(life), look = Property.lookOf(life), logo = owner:GetAttribute("GuildLogo"),
			})
			room.model, room.plan, room.rooms, room.made = model, plan, h.rooms, madeOf(owner, life)
			for k, host in plan.steps do
				prompt(host, "StepPrompt", def.steps[k], "Work"):SetAttribute("Step", k)
			end
			if plan.crest then
				PlaceLook.words(plan.crest, Enum.NormalId.Front, nameOf(owner), Color3.fromRGB(40, 46, 56), 60)
			end
			for n, sign in plan.signs do
				local x = Property.ROOMS[n]
				PlaceLook.words(sign, Enum.NormalId.Front, string.upper(x.name) .. "\n" .. Assets.cash(x.price), Color3.fromRGB(236, 230, 218), 60)
				prompt(sign, "RoomPrompt", "Add this room, " .. Assets.cash(x.price), x.name, 0.8):SetAttribute("Room", n)
			end
			-- the UPGRADE board: the next house as a model, its price and what it has more
			if plan.board then
				local nx = Property.nextHome(life)
				if nx.home then
					Homes.dressBoard(plan, { title = nx.home.name, line = Assets.cash(nx.home.pay), adds = nx.home.adds }, nx.home.id)
				else
					Homes.dressBoard(plan, { title = "THE FINEST", line = "HOME THERE IS", adds = if nx.room then "Next: a " .. string.lower(nx.room.name) .. ", " .. Assets.cash(nx.room.price) .. "." else "Every room is built. It is all yours." }, h.id)
				end
			end
		else
			local a = Assets.BY_ID[id]
			local t = a and a.tiers[tier]
			local plan = PlaceInside.build(folder, at, id, tier, { owner = nameOf(owner), crest = crestOf(owner), title = string.upper(nameOf(owner) .. "'s " .. (if a then a.name else "place")) })
			room.model, room.plan = plan.model, plan
			prompt(plan.door, "LeavePrompt", "Go outside", "Front door")
			prompt(plan.desk, "DeskPrompt", "Open the day book", t and t.name or id)
			if def.use == "forge" then
				prompt(plan.use, "ForgePrompt", "Forge", "Your own forge")
			else
				prompt(plan.use, "UsePrompt", PlaceRooms.USE[def.use] or "Use", t and t.name or id)
			end
			for k, host in plan.steps do
				prompt(host, "StepPrompt", def.steps[k], "Work"):SetAttribute("Step", k)
			end
			-- (who works there: the person of the family first, then the staff)
			local o = Property.record(life, id)
			local kin = o and o.staff and o.staff[1]
			local n = 0
			for k = 1, math.min(4, #plan.staff) do
				local name = if k == 1 and kin then kin.name else def.staff[if kin then k - 1 else k]
				if name and n < 1 + math.min(tier, 3) then
					n += 1
					stand(plan.model, "staff:" .. id .. ":" .. name, name, plan.staff[k])
				end
			end
		end
		room.model.Name = "Place_" .. key
		api.rooms[key] = room
		wire(room)
		dress(room)
		return room
	end
	local function drop(room: any)
		api.rooms[room.key] = nil
		slots[room.slot] = nil
		room.model:Destroy()
	end
	local function countIn(room: any): number
		local n = 0
		for _, have in api.inside do
			if have.room == room then
				n += 1
			end
		end
		return n
	end

	-- the same place, built again round whoever is in it: they stay where they stood
	local function again(player: Player, have: any)
		local ch = player.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		local tier, was = have.tier, root and ((root :: BasePart).CFrame - have.at)
		local ok = api.enter(player, have.owner, have.id, true)
		local now = api.inside[player]
		if ok and was and now and now.tier == tier and player.Character == ch then
			(ch :: Model):PivotTo(was + now.at + Vector3.new(0, 0.2, 0))
		end
	end
	function api.refresh(owner: Player)
		local life = lifeFor(owner)
		if not life then
			return
		end
		local made = madeOf(owner, life)
		for player, have in table.clone(api.inside) do
			if have.owner == owner and have.id == "home" and api.inside[player] and api.inside[player].room.made ~= made then
				again(player, api.inside[player])
			end
		end
	end

	function api.forget(player: Player)
		local have = api.inside[player]
		api.inside[player] = nil
		api.jobs[player] = nil
		pcall(function()
			(player :: any):SetAttribute("PlaceStep", nil)
			;(player :: any):SetAttribute("PlaceInside", nil)
		end)
		local ch = player.Character
		if ch then
			ch:SetAttribute("AtHome", nil)
		end
		if have and api.rooms[have.room.key] == have.room and countIn(have.room) == 0 then
			drop(have.room)
		end
	end

	-- in. owner nil: your own place; id nil: your home
	function api.enter(player: Player, owner: Player?, id: string?, quiet: boolean?): (boolean, string?)
		local who, what = owner or player, id or "home"
		if not walking[player] then
			return false, "Walk the city first."
		end
		local why = busy(player)
		if why then
			return false, why
		end
		local life = lifeFor(who)
		if not life or not Property.record(life, what) then
			return false, if who == player then "You don't own that." else "Nobody is there any more."
		end
		if what ~= "home" and Property.record(life, what).shut then
			return false, "SHUT this year: its upkeep wasn't paid. It opens again the year it can be."
		end
		local ch = player.Character
		if not ch or not ch:FindFirstChild("HumanoidRootPart") then
			return false, "Your Hunter isn't in the city."
		end
		local key = who.UserId .. ":" .. what
		local room = api.rooms[key]
		local others: { [Player]: any } = {} -- (whoever else was in it stays in it)
		if room and (room.tier ~= Property.tier(life, what) or (what == "home" and room.made ~= madeOf(who, life)) or not room.model.Parent) then
			for p, have in api.inside do
				if have.room == room then
					if p ~= player then
						others[p] = have
					end
					api.inside[p] = nil
				end
			end
			drop(room)
			room = nil
		end
		if api.inside[player] and api.inside[player].room ~= room then
			api.forget(player)
		end
		room = room or build(who, life, what)
		dress(room)
		for p, was in others do
			local body = p.Character
			local root = body and body:FindFirstChild("HumanoidRootPart")
			if p.Parent and body and root and walking[p] and was.tier == room.tier then
				local at = (root :: BasePart).CFrame - was.at
				api.inside[p] = { room = room, id = what, owner = who, mine = who == p, model = room.model, plan = room.plan, tier = room.tier, at = room.at }
				body:PivotTo(at + room.at + Vector3.new(0, 0.2, 0))
			elseif p.Parent and walking[p] then
				task.defer(api.enter, p, who, what)
			end
		end
		-- (streaming: the inside is there before you are, so you never drop through its floor)
		pcall(function()
			player:RequestStreamAroundAsync(room.at, 3)
		end)
		if player.Character ~= ch or not walking[player] then
			if countIn(room) == 0 then
				drop(room)
			end
			return false, "Try again."
		end
		api.inside[player] = { room = room, id = what, owner = who, mine = who == player, model = room.model, plan = room.plan, tier = room.tier, at = room.at }
		ch:PivotTo(if what == "home" then CFrame.new(room.at) * room.plan.spawn else room.plan.spawn)
		ch:SetAttribute("AtHome", true)
		pcall(function()
			(player :: any):SetAttribute("PlaceInside", what)
		end)
		if quiet then
			return true, nil
		elseif who == player then
			toast(player, Property.name(life, what) .. ". " .. Property.PLACES[what].doing)
		else
			toast(player, string.format("%s: this is %s's.", Property.name(life, what), nameOf(who)))
		end
		return true, nil
	end

	local function put(player: Player, cf: CFrame)
		local ch = player.Character
		if ch then
			pcall(function()
				player:RequestStreamAroundAsync(cf.Position, 3)
			end)
			ch:PivotTo(cf)
			local root = ch:FindFirstChild("HumanoidRootPart")
			if root then
				root.AssemblyLinearVelocity = Vector3.zero
			end
			api.land(player, cf)
		end
	end
	-- (their computer may not have the street yet: Landing)
	function api.land(player: Player, cf: CFrame)
		local ch = player.Character
		if ch then
			Landing.watch(player, ch, cf, function()
				return walking[player] ~= nil and not walking[player].dungeon and api.inside[player] == nil and not ch:GetAttribute("AtHome") and not ch:GetAttribute("Arena") and not ch:GetAttribute("Dungeon")
			end)
		end
	end
	-- out: onto the street in front of that door
	function api.leave(player: Player): boolean
		local have = api.inside[player]
		if not have then
			return false
		end
		local life = lifeFor(have.owner)
		local cf = (life and streetOf(life, have.id)) or (Map.lots[have.id] and lookOf(have.id).street(Map.lots[have.id].at, have.id)) or api.street
		api.forget(player)
		if cf then
			put(player, cf)
		end
		return true
	end
	-- (GO THERE) in front of a place's door
	function api.go(player: Player, id: string): (boolean, string?)
		local life = lifeFor(player)
		local cf = life and streetOf(life, id)
		if not walking[player] then
			return false, "Walk the city first."
		elseif not cf then
			return false, "The taxi doesn't know that address."
		end
		local why = busy(player)
		if why then
			return false, why
		end
		if L.leaveHall then
			pcall(L.leaveHall, player)
		end
		api.forget(player)
		put(player, cf * CFrame.Angles(0, math.pi, 0)) -- (facing the door)
		return true, nil
	end
	function api.isHome(player: Player): boolean
		return api.inside[player] ~= nil
	end
	function api.at(player: Player): any
		local have = api.inside[player]
		return have and { id = have.id, owner = have.owner, mine = have.mine, tier = have.tier }
	end
	function api.atUse(player: Player, what: string): boolean
		local have = api.inside[player]
		return have ~= nil and Property.PLACES[have.id].use == what
	end
	function api.forgeTier(player: Player): number
		local have = api.inside[player]
		return if have then Homes.forgeTier(have.tier, have.room.rooms) else 1
	end
	-- (once a year) a party at home: only from inside it. Their party of Hunters hears of it.
	function api.party(player: Player): (boolean, string?)
		local have = api.inside[player]
		if not have or not have.mine or have.id ~= "home" then
			return false, "Go home first."
		end
		have.room.party = os.clock() + Property.PARTY_SECONDS
		dress(have.room)
		return true, nil
	end
	-- standing at the bench of their own home
	function api.atBench(player: Player): boolean
		local have = api.inside[player]
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		return have ~= nil and have.id == "home" and root ~= nil and ((root :: BasePart).Position - (have.at + have.plan.bench)).Magnitude <= 14
	end

	-- ── work by hand: a caller's wish, or a shift ───────────────────────────
	-- job = { kind = "call", call, pick } | { kind = "shift" }
	function api.start(player: Player, job: any): (string?, string?)
		local have = api.inside[player]
		if not have or not have.mine then
			return nil, "Go there first."
		end
		local def = Property.PLACES[have.id]
		job.id, job.step = have.id, 1
		api.jobs[player] = job
		pcall(function()
			(player :: any):SetAttribute("PlaceStep", 1)
		end)
		return string.format("%s, then %s.", def.steps[1], string.lower(string.sub(def.steps[2], 1, 1)) .. string.sub(def.steps[2], 2)), nil
	end
	onStep = function(player: Player, have: any, n: number)
		local job = api.jobs[player]
		if not have.mine then
			toast(player, "That is their work, not yours.")
		elseif not job or job.id ~= have.id then
			toast(player, "Nothing to do here right now. The day book says who is waiting.")
		elseif job.step ~= n then
			toast(player, "First: " .. string.lower(Property.PLACES[have.id].steps[job.step]) .. ".")
		elseif n == 1 then
			job.step = 2
			pcall(function()
				(player :: any):SetAttribute("PlaceStep", 2)
			end)
		else
			api.jobs[player] = nil
			pcall(function()
				(player :: any):SetAttribute("PlaceStep", nil)
			end)
			if S.placeDone then
				S.placeDone(player, S.sessions[player], job)
			end
			dress(have.room)
		end
	end

	-- the thing in the middle
	use = function(player: Player, have: any)
		local what = Property.PLACES[have.id].use
		local function ask(name: string, payload: any?)
			local f = handler(name)
			local res = f and f(player, S.sessions[player], payload or {})
			if res and (res.toast or res.error) then
				toast(player, res.toast or res.error)
			end
			return res
		end
		if what == "gear" then
			pcall(S.pushTo, player, { openGear = true })
		elseif what == "craft" then
			pcall(S.pushTo, player, { openCraft = true })
		elseif what == "exchange" then
			pcall(S.pushTo, player, { openAssoc = true, assocTab = "exchange" })
		elseif what == "rest" then
			local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if hum and hum.Health > 0 then
				hum.Health = hum.MaxHealth
			end
			toast(player, "You rest for a while. You feel fully healed.")
		elseif not have.mine then
			toast(player, "That is " .. nameOf(have.owner) .. "'s to use.")
		elseif what == "heal" then
			ask("asHeal")
		elseif what == "guild" then
			pcall(S.pushTo, player, { openGuild = true })
		elseif what == "travel" then
			pcall(S.pushTo, player, { openTaxi = true })
		elseif what == "gate" or what == "guards" then
			-- (both happen out in the city: on the street in front of the door)
			api.leave(player)
			ask(if what == "gate" then "asGate" else "asGuards")
		else
			local life = lifeFor(player)
			local why = life and Property.shiftWhy(life, have.id)
			if why then
				toast(player, why)
			else
				local text = api.start(player, { kind = "shift" })
				if text then
					toast(player, text)
				end
			end
		end
	end

	-- ── the doors' prompts ──────────────────────────────────────────────────
	for id, lot in Map.lots or {} do
		local real = if isHomeLot(id) then "home" else id
		local p = prompt(lot.door, "PlacePrompt", "Go in", Property.address(id))
		p:SetAttribute("Place", id)
		p:AddTag("PlaceDoor")
		p.MaxActivationDistance = 12
		p.Triggered:Connect(function(player: Player)
			local owner: Player? = nil
			local life = lifeFor(player)
			if tierAt(player, id) > 0 or (id == PlaceRooms.RENT and life and Property.home(life).id == nil) then
				owner = player
			else
				owner = api.finest(id)
			end
			if owner then
				local ok, why = api.enter(player, owner, real)
				if not ok and why then
					toast(player, why)
				end
			else
				pcall(S.pushTo, player, { openPlaces = { buy = id, home = HomeLook.TIER[id] } })
			end
		end)
	end
	-- ── once a second: who owns what, and what stands in the rooms people are in ──
	function api.tick()
		for player in walking do
			pcall(api.sync, player)
		end
		for player in shown do
			if not walking[player] then
				pcall(api.sync, player)
			end
		end
		for player, have in api.inside do
			local life = lifeFor(have.owner)
			if not player.Parent then
				api.forget(player)
			elseif not walking[have.owner] or not life or not Property.record(life, have.id) or (have.id ~= "home" and Property.record(life, have.id).shut) then
				-- (sold, or its owner went home for the day: everybody is on the street again)
				api.leave(player)
				toast(player, "The door closes behind you.")
			elseif have.room.tier ~= Property.tier(life, have.id) or (have.id == "home" and have.room.made ~= madeOf(have.owner, life)) then
				again(player, have)
			else
				dress(have.room)
			end
		end
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		api.forget(player)
		local row = pub:FindFirstChild(tostring(player.UserId))
		if row then
			row:Destroy()
		end
		shown[player] = nil
	end)
	-- (on the server's own beat, once a second)
	local since = 1
	RunService.Heartbeat:Connect(function(dt: number)
		since += dt
		if since >= 1 and folder.Parent then
			since = 0
			api.tick()
		end
	end)
	-- (the guild's places are made of the same: server/HunterLive/Residences)
	api.stand = stand
	return api
end

return PlaceRooms
