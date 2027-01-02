--[[
	THE LIVE CITY, CLIENT SIDE (BitLeveling). Draws what the server's live world is doing
	(server/HunterLive) and lets the player walk in it as their own R6 character.

	  Gates       a standing portal per incident, sized by rank: blue, swirling, lit; it turns
	              red if the raid seals it, pulses and cracks the street when it breaks, and
	              collapses when it closes. (Canon: ordinary Gates look blue; there is no colour
	              per rank. Only a Red Gate is named for its colour.)
	  Response    police tape and barricades, police cars with light bars and a siren, the
	              Association's van, Hunters walking in.
	  Fights      slashes, hits, kills and the player's own swings.
	  Walk mode   the life's UI steps aside, the camera follows your character, and the combat
	              HUD comes up (client/UI/CombatHud.luau; docs/GUI_RESEARCH.md): Health and MP,
	              the five moves, attack / heavy / dodge / block / potion / lock-on with their
	              binds, the Gate near you or the dungeon you're in, the boss, the party. It
	              is fed from here: the character's attributes (Mana, Potions, Dodges, Blocking,
	              Combo), the server's `dungeon` messages and its fx (telegraph, dmg, parry...).
	              client/CombatInput.luau is the keys, mouse and controller; the telegraphs,
	              damage numbers and the lock-on marker are parts in the world
	              (client/CombatWorld.luau). In the city: Respond (the incident becomes a card
	              in your life), Help (a frozen bystander; H), Skills (K), Back to my life.
	  Skill bar   five slots, Q E R T and the ultimate on G, each with its move's tier, MP cost
	              and a cooldown sweep. E is a prompt's key while a ProximityPrompt is showing
	              (crystals, caches). The loadout panel lists every move the class can reach
	              for a slot (search, filter by class, school, art or craft); any unlocked one
	              can be equipped (server: hwSkillBar).
	  Moves       every move's effect is client/SkillFx (fx "ability", "abilityTick",
	              "abilityCast" from the server).
	  Dock        NEWS (the Hunter news board), WALK THE CITY, WARDROBE (your look, what you own and the rank sets), and
	              HUNTER LV n: the long game (client/UI/ProgressionPanel.luau; J or a controller's
	              View button while you walk): the level, the constellation, mastery, titles.
	  Long game   the server's { prog } messages (server/HunterLive/Progress.luau): a level up,
	              a title earned and a move awakening are moments across the HUD; a big gain is
	              a toast; the moves on the bar are shown as this Hunter casts them (charted
	              stars, mastery, the title worn: Hunter/Progression.effective).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")
local ProximityPromptService = game:GetService("ProximityPromptService")

local Theme = require(script.Parent:WaitForChild("UI"):WaitForChild("Theme"))
local Alerts = require(script.Parent:WaitForChild("UI"):WaitForChild("Alerts"))
local Notices = require(script.Parent:WaitForChild("Notices")) :: any -- (what comes up by itself, in one queue)
-- money in words, the same everywhere (UI/Format.money: Engine/Money)
local Format = require(script.Parent:WaitForChild("UI"):WaitForChild("Format"))
local GateVfx = require(script.Parent:WaitForChild("GateVfx"))
-- (the police scene round a Gate: tape, patrol cars, the van; plain parts, never slivers)
local GateProps = require(script.Parent:WaitForChild("GateProps"))
local MonsterAnim = require(script.Parent:WaitForChild("MonsterAnim"))
local SkillFx = require(script.Parent:WaitForChild("SkillFx"))
local WeaponFx = require(script.Parent:WaitForChild("WeaponFx"))
-- the cutscenes (the server's fx "cine", the duel's count-in, a rank up) and the camera you
-- drive while you walk: client/Cinematics, client/PlayerCamera
local Cinematics = require(script.Parent:WaitForChild("Cinematics"))
local PlayerCamera = require(script.Parent:WaitForChild("PlayerCamera"))
local Dash = require(script.Parent:WaitForChild("Dash")) -- (your own dash, roll, slide and air dash)
local Binds = require(script.Parent:WaitForChild("Binds")) -- (the player's own keys: Settings > Controls)
local ShiftLock = require(script.Parent:WaitForChild("ShiftLock")) -- (the game's own shift lock, on a key the player picks)
local C, F = Theme.colors, Theme.fonts
local GuiKit = require(script.Parent.UI:WaitForChild("Kit"))
local Layers = require(script.Parent.UI:WaitForChild("Layers")) :: any -- (one window at a time)

local HunterLive = {
	walking = false,
	useAbility = nil :: ((string) -> ())?,
	aimNow = nil :: (() -> { number }?)?,
	onBar = nil :: ((any) -> ())?,
	onCombat = nil :: ((any) -> ())?,
	openLoadout = nil :: (() -> ())?,
	newGear = false, -- (a weapon or armor came into the bag and nobody has looked yet: UI/FirstTips)
	openGear = nil :: (() -> ())?, -- (set by App: the life's Gear page, on a layer the walk keeps)
	openProgress = nil :: (() -> ())?,
	onProg = nil :: ((any) -> ())?,
	setWalking = nil :: ((boolean) -> ())?,
	onHome = nil :: (() -> ())?, -- (set by App: back on the life screen)
	call = nil :: any,
	toast = nil :: any,
	nudge = nil :: any,
	openBag = nil :: any,
	openTaxi = nil :: any,
	toMainMenu = nil :: (() -> ())?, -- (set by App: out of the city, back to the title)
	badProps = nil :: any,
}
local started = false

local BLUE = Theme.tint.blue
local RED = Theme.tint.red
local PING = "rbxasset://sounds/electronicpingshort.wav"
local SLASH = "rbxasset://sounds/swordslash.wav"

-- (a Gate's street as a sentence of its own: "the 2nd Ave crossing" -> "At the 2nd Ave crossing. ")
local function whereIs(label: any): string
	local at = tostring(label or "")
	return if at == "" then "" else "At " .. at .. ". "
end
local function v3(t: any): Vector3
	return Vector3.new(t[1], t[2], t[3])
end

-- (the health report, Hunter/Health: what broke here, by name, for Studio's block)
local Health: any = nil
pcall(function()
	Health = require(ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("Health", 5) :: any)
end)
local function healthFail(name: string, err: any)
	if Health then
		pcall(Health.fail, name, err)
	end
end
local function healthOk(name: string, note: string?)
	if Health then
		pcall(Health.ok, name, note)
	end
end

-- one property a real Roblox doesn't take (a name the engine doesn't have, a value of the wrong
-- type) is skipped and reported, not fatal: everything built after it still is
local function setProp(inst: any, k: string, v: any)
	inst[k] = v
end
local badProps: { [string]: boolean } = {}
HunterLive.badProps = badProps
local function make(className: string, props: any, parent: Instance?): any
	local inst = Instance.new(className)
	for k, v in props do
		local ok, err = pcall(setProp, inst, k, v)
		if not ok then
			local key = className .. "." .. tostring(k)
			if not badProps[key] then
				badProps[key] = true
				warn("[BitLeveling] " .. key .. " can't be set: " .. tostring(err))
				healthFail("city ui", key .. ": " .. tostring(err))
			end
		end
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

local function fxPart(props: any, parent: Instance): BasePart
	props.Anchored = true
	props.CanCollide = false
	props.CanQuery = false
	props.CanTouch = false
	props.CastShadow = false
	props.TopSurface = Enum.SurfaceType.Smooth
	props.BottomSurface = Enum.SurfaceType.Smooth
	-- (a glow is light, a solid is a chip or a splinter: client/FxShipped.dress)
	return (require(script.Parent:WaitForChild("FxShipped")) :: any).dress(make("Part", props, parent))
end

function HunterLive.start(opts: any?)
	if started then
		return
	end
	started = true
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")
	task.defer(function() require(script.Parent.RiverTraffic)() end)
	-- (the forges of the streets and of your home: their look is drawn here, near and far)
	task.defer(function() require(script.Parent:WaitForChild("ForgeSets")).start() end)
	task.defer(function() require(script.Parent:WaitForChild("HighView")).start() end)
	task.defer(function() require(script.Parent:WaitForChild("WeaponRacks")).start() end)
	task.defer(function() require(script.Parent:WaitForChild("PlaceSets")).start() end)
	-- (a guild's logo and name over its members' heads)
	task.defer(function() require(script.Parent:WaitForChild("GuildTags")).start() end)
	task.defer(function() require(script.Parent:WaitForChild("StreetMark")).start() end) -- (the "!" over somebody with a story)
	task.defer(function() require(script.Parent.ArcCalendar).start() end) -- (the island arcs' countdown)
	task.defer(function() require(script.Parent:WaitForChild("SmallFriend")).start() end) -- (who walks behind you: the Pebble Ring)
	-- The prompt can replicate after the character, including after a streamed respawn.
	local function hideOwnPrompt(obj)
		if obj:IsA("ProximityPrompt") and obj.Name=="DuelPrompt" then
    local owner=obj:GetAttribute("OwnerUserId")
    obj.Enabled=owner~=nil and owner~=player.UserId and not (player.Character and obj:IsDescendantOf(player.Character))
		end
	end
	game:GetService("ProximityPromptService").PromptShown:Connect(hideOwnPrompt)
	;(require(script.Parent:WaitForChild("Arrivals")) :: any).on({ "ProximityPrompt" }, hideOwnPrompt)
	for _,who in Players:GetPlayers() do
   if who.Character then
    local obj=who.Character:FindFirstChild("DuelPrompt",true)
    if obj then hideOwnPrompt(obj) end
   end
  end
  local Shared = ReplicatedStorage:WaitForChild("LifeSim")
	local Config = require(Shared:WaitForChild("Config"))
	local Remotes = Shared:WaitForChild("Remotes")
	local Request = Remotes:WaitForChild("Request") :: RemoteFunction
	local Event = Remotes:WaitForChild("HunterLive", 30) :: RemoteEvent?
	if not Event then
		return -- not a BitLeveling server
	end
	local Hunter = Shared:WaitForChild("Hunter")
	local R6Rig = require(Hunter:WaitForChild("R6Rig"))
	local Backdrops = (opts and opts.backdrops) or {}
	HunterLive.backdrops = Backdrops -- (client/Childhood rests them too)

	-- (client/Net: a time limit, and asked again when the server was busy with another question)
	local call = (require(script.Parent:WaitForChild("Net")) :: any).caller(Request)
	HunterLive.call = call

	local fxRoot = make("Folder", { Name = "HunterLiveFx" }, Workspace)
	GateVfx.autoStep()
	pcall(function() require(script.Parent:WaitForChild("CityHud")).start(function() return HunterLive.walking == true end) end) -- (the city: district names, its sky)
	pcall(function() require(script.Parent:WaitForChild("AmbientSfx")).start(function() return HunterLive.walking == true end) end) -- (sounds: the beds where you stand, your steps)
	local tint =Lighting:FindFirstChild("HunterLiveTint") or make("ColorCorrectionEffect", { Name = "HunterLiveTint", Enabled = true }, Lighting)

	-- ── the GUI: a dock on the left, the walk HUD, toasts ──
	local gui = make("ScreenGui", { Name = "HunterLiveGui", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 40, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, playerGui)
	-- THE CITY'S MENU (UI/CityMenu): three small buttons in the corner, and one page for the rest.
	-- `dock` is only the word for "out in the street": what shows with it asks its Visible.
	local dock = make("Frame", { Name = "Dock", Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 1, Visible = false }, gui)
	local menuData: any = { who = nil, fight = nil, fighting = nil } -- (filled in below, once they exist)
	local CityMenu = require(script.Parent.UI:WaitForChild("CityMenu"))
	local menu = CityMenu.new(gui, {
		isFighting = function()
			return menuData.fighting ~= nil and menuData.fighting()
		end,
		who = function()
			return menuData.who and menuData.who()
		end,
		fight = function()
			return menuData.fight and menuData.fight()
		end,
		keyOf = function(action: string): string?
			-- (a controller's button while that is what they hold: UI/AllKeys)
			local K = require(script.Parent.UI:WaitForChild("AllKeys")) :: any
			if K.kind() == "pad" then
				return K.label(action, "pad")
			end
			local B = require(script.Parent:WaitForChild("Binds")) :: any
			return if B.keyName(action) == "" then nil else B.label(action)
		end,
		toast = function(text: string)
			Alerts.push(text, { level = "info" })
		end,
		-- (whose life it is: App knows it)
		life = function(): any
			return HunterLive.myLife and HunterLive.myLife()
		end,
	})
	HunterLive.menu = menu
	-- (what each entry is called, its icon, key and page: CityMenu.PLACES)
	local function place(id: string, onClick: () -> (), extra: any?): any
		local item = table.clone(CityMenu.PLACES[id])
		item.id = id
		item.onClick = onClick
		for k, v in extra or {} do
			item[k] = v
		end
		return menu.add(item)
	end

	task.spawn(function()
		while gui.Parent do
			pcall(function()
				local ch = player.Character
				local out = HunterLive.walking == true and not Cinematics.active()
				menu.setCorner(out, ch ~= nil and ch:GetAttribute("Dungeon") ~= nil)
				menu.refresh()
			end)
			task.wait(0.25)
		end
	end)

	-- (one alert look in the city and in a life: UI/Alerts. A colour from an old caller maps to a
	-- level: red a warning, green good, the rest info; or name the level)
	local function toast(text: string, how: any?)
		local opts = if type(how) == "table" then how elseif type(how) == "string" then { level = how } else { level = Alerts.level(how) }
		Alerts.push(text, opts)
	end
	HunterLive.toast = toast
	-- (client/Notices) what counts as a fight: inside a Gate, or a blow given or taken a moment ago
	Notices.fightWhen("city", function()
		local ch = player.Character
		return HunterLive.walking == true and ch ~= nil and (ch:GetAttribute("Dungeon") ~= nil or (tonumber(ch:GetAttribute("CombatUntil")) or 0) > Workspace:GetServerTimeNow())
	end)
	Notices.scene = Cinematics.showing -- (what you opened or won waits for a film, and for the name across the picture)
	Notices.busyWhen("cutscene", function()
		return Cinematics.active() == true
	end)
	Notices.money = Format.money
	-- YOUR FRIENDS: a gold name over each, their dot on the map, and the one line each of them sends
	-- you ("Kai calls you", "Kai is at a Gate"). client/FriendMarks
	pcall(function()
		HunterLive.friendMarks = require(script.Parent:WaitForChild("FriendMarks"))
		HunterLive.friendMarks.start({
			event = Event, call = call, toast = toast,
			walking = function() return HunterLive.walking == true end,
			-- (nor behind a Gate's results)
			busy = function() return Cinematics.active() == true or (HunterLive.hud ~= nil and HunterLive.hud.summaryFrame ~= nil) end,
			gate = function() local ch = player.Character return ch ~= nil and ch:GetAttribute("Dungeon") ~= nil end,
			-- (the results are up, and their NEXT GATE says JOIN KAI already: no card over it)
			plate = function() local h = HunterLive.hud return h ~= nil and h.nextGate ~= nil and h.s.summary ~= nil end,
		})
	end)

	-- (what a beast can do: its gallop's wind, the charge, a seat behind a friend. client/Saddle)
	pcall(function()
		(require(script.Parent:WaitForChild("Saddle")) :: any).start({
			event = Event, call = call, toast = toast,
			list = function() return if HunterLive.friendMarks then HunterLive.friendMarks.list() else {} end,
		})
	end)

	-- ── gates ──
	local gates: { [number]: any } = {}
	local incidents: { any } = {}

	-- (it wails while the cars arrive, then they stand there with their lights: a siren that never ends is an
	-- alarm you can't get away from. Again only when the Gate's trouble gets worse)
	local SIREN = 11
	local function siren(g: any, on: boolean, why: string?)
		if on and not g.siren then
			if g.wailed == (why or "on") then
				return
			end
			g.wailed = why or "on"
			-- (sounds) a real siren's wail, looped on the Gate (client/WorldSfx); its handle takes the
			-- PlaybackSpeed wobble below as a gentle doppler, and :Destroy() stops it
			local okW, W = pcall(require, script.Parent:FindFirstChild("WorldSfx"))
			local s = okW and W and W.city("siren", g.core, { volume = 0.9, fadeIn = 0.6 })
			if not s then
				s = make("Sound", { SoundId = PING, Looped = true, Volume = 0.25, RollOffMaxDistance = 260, RollOffMinDistance = 20 }, g.core)
				s:Play()
			end
			g.siren = s
			task.delay(SIREN, function()
				if g.siren == s then
					g.siren = nil
					pcall(function()
						if s.stop then
							s:stop(2)
						else
							s:Destroy()
						end
					end)
				end
			end)
		elseif not on and g.siren then
			g.siren:Destroy()
			g.siren = nil
		end
	end

	-- (client/GateProps builds the scene with this file's maker: a bad property is reported, not fatal)
	GateProps.make = make

	-- the ground the police work from: the server's scene (Map.gateScene: the tape's posts pulled
	-- in short of the walls, the cars and the van on open street), at a roof Gate its stair's foot
	local function sceneOf(g: any): (Vector3, any)
		local snap = g.snap or {}
		local base = if type(snap.ground) == "table" then v3(snap.ground) else g.pos
		local sc = snap.scene
		if type(sc) == "table" and type(sc.y) == "number" then
			base = Vector3.new(base.X, sc.y, base.Z)
		end
		return base, (if type(sc) == "table" then sc else nil)
	end
	local function cordon(g: any, radius: number)
		if g.cordon then
			return
		end
		local f = make("Folder", { Name = "Cordon" }, g.model)
		g.cordon = f
		local base, sc = sceneOf(g)
		-- the posts, the tape from each to the next (it follows the walls) and the cars
		g.lightbars = GateProps.cordon(f, base, sc, radius)
	end

	local function van(g: any)
		if g.van then
			return
		end
		local ground, sc = sceneOf(g)
		local at, yaw = ground + Vector3.new(-g.size - 14, 0, 8), math.rad(80)
		if sc then
			if type(sc.van) ~= "table" then
				return -- (no open street for it here: the measuring is done from the cars)
			end
			at, yaw = Vector3.new(sc.van[1], ground.Y, sc.van[2]), sc.van[3]
		end
		local f = make("Folder", { Name = "Van" }, g.model)
		g.van = f
		GateProps.van(f, at, yaw, g.core)
	end

	local function cracks(g: any)
		if g.cracks then
			return
		end
		local f = make("Folder", { Name = "Cracks" }, g.model)
		g.cracks = f
		local rng = Random.new(g.id * 31)
		for _ = 1, 8 + g.rank * 2 do
			local a = rng:NextNumber() * math.pi * 2
			local len = rng:NextNumber(8, 14 + g.rank * 6)
			local mid = g.pos + Vector3.new(math.cos(a) * len / 2, 0.08, math.sin(a) * len / 2)
			fxPart({ Size = Vector3.new(rng:NextNumber(0.4, 1.2), 0.06, len), CFrame = CFrame.lookAt(mid, g.pos + Vector3.new(0, 0.08, 0)), Color = Color3.fromRGB(255, 80, 40), Material = Enum.Material.Neon, Transparency = 0.25 }, f)
		end
	end

	-- (sounds) client/WorldSfx plays everything here, placed where it happens. `id` is a WorldSfx
	-- name ("magic.fire.impact", "weapon.katana.swing", "monster.orc.attack", "gate.open",
	-- "fire.burst"...) or an asset id; the client's old rbxasset://sounds/*.wav files (which it no
	-- longer ships) play the bank's sound for what they were used for. docs/SFX.md lists them all.
	local okWorldSfx, WorldSfx = pcall(function()
		return require(script.Parent:WaitForChild("WorldSfx", 5))
	end)
	if not okWorldSfx then
		WorldSfx = nil
	end
	-- (sfx) every move's sound, beat by beat, and the procs', combos' and skill bar's: client/AbilitySfx
	local okAbilitySfx, AbilitySfx = pcall(function()
		return require(script.Parent:WaitForChild("AbilitySfx", 5))
	end)
	if okAbilitySfx and AbilitySfx then
		pcall(AbilitySfx.init, { me = player.UserId })
	else
		AbilitySfx = nil
	end

	local function buildGate(snap: any): any
		local pos = v3(snap.pos)
		local size = 8 + snap.rank * 3 + (if snap.rank >= 6 then 6 else 0)
		local model = make("Model", { Name = "Gate" .. snap.id }, fxRoot)
		local yaw = (snap.id * 1.7) % (math.pi * 2)
		-- the Gate stands on its edge, its face along the street, its bottom just off the ground
		local center = CFrame.new(pos + Vector3.new(0, size / 2 + 1.5, 0)) * CFrame.Angles(0, yaw, 0)
		-- (the kind of place it opens onto tints it, and clings to its rim: DungeonTypes.gateLook)
		local look = nil
		if snap.theme then
			pcall(function()
				local Types = require(ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("DungeonTypes", 5) :: any)
				look = Types.gateLook(snap.theme)
			end)
		end
		local vfx = GateVfx.new(model, center, size / 2, { red = snap.red, rank = snap.rank, look = look })
		vfx:open(1.8)
		local core = vfx.core
		local g: any = { id = snap.id, rank = snap.rank, pos = pos, size = size, model = model, core = core, vfx = vfx, center = center, snap = snap }
		gates[snap.id] = g
		-- a Gate hums from the moment it stands (a client that joins late builds it from the
		-- snapshot, with no "gateOpen" to start it); a red one drones
		if WorldSfx then
			local ok, hum = pcall(WorldSfx.gate, if snap.red then "redDrone" else "hum", core, { rank = snap.rank, fadeIn = 2 })
			if ok and type(hum) == "table" then
				if snap.red then
					g.redHum = hum
				else
					g.hum = hum
				end
			end
		end
		return g
	end

	local function recolor(g: any, snap: any)
		g.vfx:setRed(snap.red == true)
	end

	local function closeGate(g: any)
		gates[g.id] = nil
		siren(g, false)
		for _, key in { "hum", "redHum" } do
			local h = g[key]
			if h then
				pcall(function()
					h:stop(1)
				end)
				g[key] = nil
			end
		end
		if WorldSfx then
			pcall(WorldSfx.gate, "close", g.center.Position, { rank = g.rank })
		end
		g.vfx:close(1.5)
		GateVfx.flash(fxRoot, g.center.Position, if g.snap.red then RED else BLUE, g.size * 1.6, 0.9)
		Debris:AddItem(g.model, 3)
	end

	local function apply(list: any)
		incidents = list or {}
		local seen = {}
		for _, snap in incidents do
			seen[snap.id] = true
			-- (each Gate and each piece of its scene on its own: one that breaks can't stop the rest)
			local okG, g = pcall(function()
				return gates[snap.id] or buildGate(snap)
			end)
			if not okG or not g then
				healthFail("gates", "Gate " .. tostring(snap.id) .. ": " .. tostring(g))
				continue
			end
			g.snap = snap
			local function piece(name: string, fn: () -> ())
				local okP, err = pcall(fn)
				if not okP then
					healthFail("gates", name .. ": " .. tostring(err))
				end
			end
			piece("colour", function()
				recolor(g, snap)
			end)
			if snap.police then
				piece("police tape", function()
					cordon(g, 24)
				end)
			end
			if snap.assoc then
				piece("van", function()
					van(g)
				end)
			end
			if snap.broke or snap.stage == "escalated" then
				piece("cracks", function()
					cracks(g)
				end)
			end
			piece("siren", function()
				siren(g, snap.stage == "discovered" or snap.stage == "response" or snap.stage == "escalated", if snap.stage == "escalated" then "worse" else "on")
			end)
		end
		for id, g in gates do
			if not seen[id] then
				closeGate(g)
			end
		end
	end

	-- one-off effects the server calls for
	local function flash(at: Vector3, color: Color3, size: number, life: number)
		local p = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * size * 0.3, Position = at, Color = color, Material = Enum.Material.Neon, Transparency = 0.1 }, fxRoot)
		make("PointLight", { Color = color, Range = size * 3, Brightness = 4 }, p)
		TweenService:Create(p, TweenInfo.new(life, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.one * size, Transparency = 1 }):Play()
		Debris:AddItem(p, life + 0.1)
	end
	local function arc(a: Vector3, b: Vector3, color: Color3, width: number)
		local mid = (a + b) / 2
		local len = (b - a).Magnitude
		if len < 0.1 then
			return
		end
		local p = fxPart({ Size = Vector3.new(width, 0.2, len), CFrame = CFrame.lookAt(mid, b) * CFrame.Angles(0, 0, math.rad(math.random(-60, 60))), Color = color, Material = Enum.Material.Neon, Transparency = 0.05 }, fxRoot)
		TweenService:Create(p, TweenInfo.new(0.25), { Transparency = 1, Size = Vector3.new(width * 2.5, 0.05, len) }):Play()
		Debris:AddItem(p, 0.3)
	end
	local shake = 0
	local function shakeNear(at: Vector3, amount: number, radius: number)
		local ch = player.Character
		local hrp = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		if hrp and (hrp.Position - at).Magnitude < radius then
			shake = math.max(shake, amount)
		end
	end
	local function sound(id: any, at: any, volume: number?, pitch: number?, opts: any?): boolean
		if WorldSfx then
			local o = if opts then table.clone(opts) else {}
			o.volume = (o.volume or 1) * (volume or 1)
			o.pitch = (o.pitch or 1) * (pitch or 1)
			local ok, played = pcall(WorldSfx.play, id, at, o)
			if ok and played then
				return true
			end
		end
		if type(id) ~= "string" or not string.find(id, "://", 1, true) or typeof(at) ~= "Vector3" then
			return false
		end
		local p = fxPart({ Size = Vector3.one, Position = at, Transparency = 1 }, fxRoot)
		local s = make("Sound", { SoundId = id, Volume = volume or 0.5, PlaybackSpeed = pitch or 1, RollOffMaxDistance = 200 }, p)
		pcall(function()
			s:Play()
		end)
		Debris:AddItem(p, 3)
		return true
	end
	-- a monster's family from what the server says of it (fx "hit"/"kill" may carry `kind`)
	local function monsterFamily(d: any): string
		return if WorldSfx and d.kind then WorldSfx.monsterFamily(d.kind) else "default"
	end

	-- every move's effect (client/SkillFx): drawn here, in this client's effect folder
	SkillFx.init({
		root = fxRoot,
		me = player.UserId,
		shake = shakeNear,
		-- (sfx) AbilitySfx plays every move's sound, so SkillFx's own stay quiet when it's there
		sound = function(...)
			return AbilitySfx ~= nil or sound(...)
		end,
		characterOf = function(userId: number): Model?
			local who = Players:GetPlayerByUserId(userId)
			return (who and who.Character) or (require(script.Parent.NpcPoses) :: any).body(userId) -- (the ones who come with you)
		end,
	})

	-- (vfx) the layers every blow is drawn with, the camera's answer to them (shake, punch,
	-- hit-stop, impact frames), statuses worn on characters and elites' auras: client/CombatFx
	local CombatFx = require(script.Parent:WaitForChild("CombatFx"))
	CombatFx.init({ root = fxRoot, me = player.UserId })
	-- (feel) the blow's own moment: its line, its hit, its hold, its camera (client/HitFeel)
	CombatFx.safe(function()
		local HitFeel = require(script.Parent:WaitForChild("HitFeel")) :: any
		HitFeel.init({ root = fxRoot, me = player.UserId })
		HitFeel.wire(require(script.Parent:WaitForChild("PlayerAnim")) :: any)
		HunterLive.moveFeel = HitFeel.move
	end)
	CombatFx.watchStatuses()
	CombatFx.watchElites()
	-- (chests: how each looks near you, and how it opens on your screen: client/ChestShow)
	local ChestShow = require(script.Parent:WaitForChild("ChestShow")) :: any
	ChestShow.start({ sound = sound })
	Notices.show = ChestShow.take
	-- (sfx) hand an fx event to client/AbilitySfx, if it loaded
	local function abilitySfx(call: string, ...: any)
		if AbilitySfx and AbilitySfx[call] then
			pcall(AbilitySfx[call], ...)
		end
	end
    -- (strings) what you have pressed, what each button does next, and the list: client/UI/StringsHud
    local StringsHud=require(script.Parent:WaitForChild("UI"):WaitForChild("StringsHud")) :: any
    local Steer=require(script.Parent:WaitForChild("BlowSteer")) :: any
    StringsHud.start({gui=gui,hud=function() return HunterLive.hud end,input=function() return (require(script.Parent:WaitForChild("CombatInput")) :: any).kind() end,
        -- (left, left, right: shown until it has been done twice; the account remembers)
        known=function() return player:GetAttribute("StringsKnown")~=false end,
        learn=function() player:SetAttribute("StringsKnown",true) task.spawn(call,"setFlag",{key="stringsKnown",value=true}) end,
        off=function() return HunterLive.newHunter()==1 end})
    -- (1 or 2: they are in their first Gate, or between it and the end of their second: what the server's DungeonFirst.FROM
    -- keeps for a later one isn't on the screen yet, and nil: all of it is)
    function HunterLive.newHunter(): number?
        local ch=player.Character
        return tonumber(ch and ch:GetAttribute("NewHunter"))
    end
    local flowSeen=0
    local function seeFlow(ch:any)
        local n=tonumber(ch and ch:GetAttribute("Flow")) or 0
        if n~=flowSeen then flowSeen=n StringsHud.flow(n) end
        -- (a Gate's three cards are picked first: the lesson would lie over them)
        StringsHud.step((require(script.Parent.UI.SlotOpen) :: any).trying()==nil and not (HunterLive.powers~=nil and HunterLive.powers:asking()==true) and HunterLive.foeNear~=nil and (tonumber(ch and ch:GetAttribute("Rank")) or 0)>0 and HunterLive.foeNear())
    end
    HunterLive.seeFlow=seeFlow
	-- (a full server is 16 Hunters: a blow, a move, a number or a proc far across the city from
	-- you isn't drawn, so the fights you can't see cost your device nothing; yours always are)
	local FAR_FX = {
		play = true, ability = true, abilityTick = true, abilityCast = true, proc = true, dmg = true, hit = true, swing = true,
		slash = true, stagger = true, windup = true, plunge = true, parry = true, dodge = true, dodged = true,
		block = true, kill = true,
	}
	local function tooFar(d: any): boolean
		if not FAR_FX[d.fx] or d.player == player.UserId then
			return false
		end
		local ch = player.Character
		local r = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not r then
			return false
		end
		for _, key in { "at", "to", "from" } do
			local t = d[key]
			if type(t) == "table" and type(t[1]) == "number" and type(t[3]) == "number" then
				return Vector3.new(t[1] - r.Position.X, 0, t[3] - r.Position.Z).Magnitude > 900
			end
		end
		return false
	end
	local function onFx(d: any)
		local kind = d.fx
		if tooFar(d) or (d.npc and (require(script.Parent.NpcPoses) :: any).quiet(d)) then
			return
		end
		if kind == "fell" then
			-- (a fall: YOU DIED, or KNOCKED OUT with the clinic's bill. client/UI/FellScreen)
			local ok, err = pcall(function()
				local FellScreen = require(script.Parent:WaitForChild("UI"):WaitForChild("FellScreen")) :: any
				FellScreen.show(playerGui, d)
			end)
			if not ok then
				warn("[BitLeveling] fell: " .. tostring(err))
				if d.kind == "knockout" then
					toast(if type(d.line) == "string" then d.line else "You blacked out and woke up at the clinic.", { level = "warning", title = "KNOCKED OUT", notice = "important" })
				else
					toast("You died. This life is over.", { level = "danger", title = "YOU DIED", notice = "important" })
				end
			end
			return
		end
        if kind=="drawBlade" then
            local who=Players:GetPlayerByUserId(d.player)
            if who and who.Character then
                local anim=require(script.Parent.PlayerAnim)
                anim.on(d)
            end
            return
        end
		if kind == "play" then
			-- (how moves play, beat by beat: client/PlayFx)
			(require(script.Parent.PlayFx) :: any).on(d)
			if AbilitySfx then
				AbilitySfx.beat(d) -- (and what it sounds like: client/PlayVoices)
			end
			return
		elseif kind == "reign" then
			-- (what a Monarch leaves standing: client/ReignFx)
			(require(script.Parent.ReignFx) :: any).on(d)
			return
		elseif kind == "risen" then
			-- (somebody's fallen gets up, or lies down again: client/Raised)
			(require(script.Parent.Raised) :: any).fx(d)
			return
		elseif kind == "heir" then
			-- (what an heir does, for everybody to see: client/HeirFx)
			(require(script.Parent.HeirFx) :: any).fx(d)
			return
		elseif kind == "again" then
			-- (a move that waits for its key again, or to be let go: CombatHud says so on its slot)
			local h = HunterLive.hud
			if h and h.setAgain then
				h:setAgain(d.slot, d.left or 0, d.word, d.hold == true)
			end
			return
		elseif kind == "againShow" then
			-- (what has gathered in it meanwhile: a gauge, dots, another word)
			local h = HunterLive.hud
			if h and h.showAgain then
				h:showAgain(d.slot, d)
			end
			return
		elseif kind == "playMove" then
			(require(script.Parent.PlayFx) :: any).move(d)
			return
		elseif kind == "power" then
			-- (a Gate's powers: client/PowerFx)
			(require(script.Parent.PowerFx) :: any).play(d)
			return
		elseif kind == "gear" then
			-- (what the Gate arms and the Gate clothes do: client/GearFx)
			(require(script.Parent.GearFx) :: any).play(d)
			return
		elseif kind == "gift" then
			-- (what the four Monarchs left in their weapons)
			(require(script.Parent.Invasion.Gifts) :: any).play(d, sound, fxRoot)
			return
		end
		if kind == "ability" then
			SkillFx.play(d)
			if HunterLive.moveFeel then HunterLive.moveFeel(d) end
			abilitySfx("play", d) -- (sfx)
			if d.player == player.UserId and type(d.steer) == "number" then
				-- (a move you steer: it goes where you aim until it ends, and your body turns with it)
				task.spawn(function()
					local untilT = os.clock() + math.min(d.steer, 6)
					while os.clock() < untilT and player.Character do
						local at = HunterLive.aimNow and HunterLive.aimNow()
						Event:FireServer("skillAim", { aim = at })
						task.wait(0.12)
					end
				end)
			end
			return
		elseif kind == "abilityTick" then
			SkillFx.tick(d)
			if HunterLive.moveFeel then HunterLive.moveFeel(d, true) end
			abilitySfx("tick", d) -- (sfx)
			return
		elseif kind == "abilityCast" then
			SkillFx.cast(d)
			abilitySfx("cast", d) -- (sfx)
			return
		elseif kind == "proc" then
			-- (v-flash) a weapon buff's proc: { kind, element?, at | from/to, rank, player?, combo? }
			-- (burst, chain, slash, mark, heal, shield, execute, echo: client/CombatFx.proc)
			-- (sfx) AbilitySfx sounds it and has CombatFx.proc draw it with its stock sounds hushed
			if not (AbilitySfx and pcall(AbilitySfx.proc, d, CombatFx.proc)) then
				CombatFx.safe("proc", d)
			end
			return
		end
		if kind == "slash" then
			-- (vfx) a Hunter's cut: a crescent across the blow and the hit where it lands
			local from, to = v3(d.from) + Vector3.new(0, 3, 0), v3(d.to) + Vector3.new(0, 3, 0)
			local way = if (to - from).Magnitude > 0.1 then (to - from).Unit else Vector3.new(0, 0, -1)
			CombatFx.safe("slashArc", CFrame.lookAt(to - way * 3, to) * CFrame.Angles(0, 0, math.rad(math.random(-35, 35))), { radius = 3.5, color = Color3.fromRGB(160, 220, 255) })
			CombatFx.safe("impact", to, { color = Color3.fromRGB(160, 220, 255), weight = 1, dir = to - from })
			sound("weapon.sword.swing", v3(d.from), 0.8, nil, { rank = d.rank })
			sound("weapon.sword.hit", v3(d.to), 0.9, nil, { rank = d.rank })
			sound("monster." .. monsterFamily(d) .. ".hurt", v3(d.to), 0.6, nil, { rank = d.rank, delay = 0.1 })
		elseif kind == "hit" then
			-- (vfx) a monster's blow lands: red-hot, and if it's on you, the screen knows
			-- (share: how much of your whole Health it took. Dodged or blocked, 0: that says itself, and nothing goes red)
			if d.share == 0 then
				return
			end
			CombatFx.safe("playerHit", v3(d.to) + Vector3.new(0, 1.5, 0), d.rank, d.player == player.UserId, nil, if d.from then v3(d.from) else nil, d.share)
			sound("monster." .. monsterFamily(d) .. ".attack", v3(d.from), 1, nil, { rank = d.rank })
			if not (CombatFx.safe("hitSound", v3(d.to), { taken = true, weight = if (d.rank or 1) >= 4 then 2 else 1 })) then
				sound(if (d.rank or 1) >= 4 then "weapon.blunt.hit" else "fist.hit", v3(d.to), if d.player == player.UserId then 1.2 else 0.8, nil, { rank = d.rank })
			end
			if d.player == player.UserId then
				-- (a scratch hardly shows, an eighth of your Health does: in a big fight every small blow made it all red)
				local much = CombatFx.hurtK(d.share)
				TweenService:Create(tint, TweenInfo.new(0.06), { TintColor = Color3.new(1, 1, 1):Lerp(Color3.fromRGB(255, 150, 150), much * much) }):Play()
				task.delay(0.15, function()
					TweenService:Create(tint, TweenInfo.new(0.4), { TintColor = Color3.new(1, 1, 1) }):Play()
				end)
			end
		elseif kind == "kill" then
			-- (vfx) the last blow: a burst and the crystal's blue motes (the body dissolves: MonsterAnim)
			CombatFx.safe("kill", v3(d.at) + Vector3.new(0, 2, 0), d.rank)
			sound("monster." .. monsterFamily(d) .. ".death", v3(d.at), 1, nil, { rank = d.rank })
			sound("city.crystal", v3(d.at), 0.8, nil, { delay = 0.35 })
		elseif kind == "swing" then
			-- (feel) what a blow struck. The swing itself, its line, its trail and its sound were drawn as
			-- the weapon came (client/PlayerAnim's "strike", client/HitFeel.strike)
			local ok, err = pcall(function()
				(require(script.Parent:FindFirstChild("HitFeel") :: any) :: any).landed(d)
			end)
			if not ok then
				warn("[BitLeveling] a blow: " .. tostring(err))
			end
		elseif kind == "enter" then
			flash(v3(d.at) + Vector3.new(0, 3, 0), BLUE, 6, 0.4)
			sound("gate.enter", v3(d.at), 1)
			local g = gates[d.id]
			if g then
				g.vfx:surge(1)
			end
		elseif kind == "gateOpen" then
			-- (a scene of it may be right behind this: then it opens when the scene says so, client/CityScenes)
			task.delay(0.15, function()
				local g = gates[d.id]
				if not g then
					return
				end
				local film = Cinematics.current()
				local at = film and film.kind == "gateOpen" and v3(film.data.at)
				if not (at and (at - g.pos).Magnitude < 70) then
					flash(g.core.Position, BLUE, g.size * 1.5, 0.8)
					g.vfx:surge(1.5)
					shakeNear(g.pos, 0.8, 120)
					sound("gate.open", g.core.Position, 1, nil, { rank = g.rank })
				end
				if WorldSfx and not g.hum then
					g.hum = WorldSfx.gate("hum", g.core, { rank = g.rank, fadeIn = 2 })
				end
			end)
		elseif kind == "redGate" then
			local g = gates[d.id]
			if g then
				flash(g.core.Position, RED, g.size * 2, 1)
				shakeNear(g.pos, 1.2, 160)
				sound("gate.red", g.core.Position, 1, nil, { rank = g.rank })
				if WorldSfx and not g.redHum then
					if g.hum then
						g.hum:stop(1.5)
						g.hum = nil
					end
					g.redHum = WorldSfx.gate("redDrone", g.core, { rank = g.rank, fadeIn = 2.5 })
				end
			end
		elseif kind == "break" then
			local g = gates[d.id]
			if g then
				cracks(g)
				-- (vfx) the street heaves: a ring and dust running out from the Gate's foot, rubble
				CombatFx.safe("groundRing", g.pos + Vector3.new(0, 0.2, 0), Color3.fromRGB(255, 110, 60), g.size * 2.2, { dust = true })
				CombatFx.safe("debris", g.pos, 8, Color3.fromRGB(90, 84, 80), g.size, 1.2)
				flash(g.core.Position, Color3.fromRGB(255, 110, 60), g.size * 2.4, 1.1)
				g.vfx:surge(2)
				shakeNear(g.pos, 2 + g.rank * 0.4, 220)
				sound("gate.break", g.core.Position, 1.1, nil, { rank = g.rank })
				sound("city.panic", g.pos + Vector3.new(0, 3, 0), 0.9, nil, { delay = 0.6, duration = 6 })
			end
		elseif kind == "siren" then
			local g = gates[d.id]
			if g then
				if d.on == true and not g.siren then
					sound("city.sirenBlip", g.pos + Vector3.new(26, 4, 0), 1)
					sound("city.radio", g.pos + Vector3.new(-24, 4, 6), 1, nil, { delay = 0.8 })
				end
				siren(g, d.on == true)
			end
		elseif kind == "cordon" then
			local g = gates[d.id]
			if g then
				cordon(g, d.radius or 24)
			end
		end
	end


    local function raidDialog(d)
        local old=gui:FindFirstChild("RaidOptions")
        if old then old:Destroy() end
        local w=GuiKit.window({parent=gui,name="RaidOptions",title="Enter the Gate",size=Vector2.new(420,420),zIndex=90})
        local panel,list=w.frame,w.body
        local function row(title,order,fn)
            if fn then
                GuiKit.button({text=title,plain=true,textSize=14,style=if order==1 then "primary" elseif order==99 then "ghost" else "secondary",size=UDim2.new(1,0,0,46),order=order,zIndex=list.ZIndex+1,parent=list,onClick=fn})
            else GuiKit.note(list,title,order) end
        end
        local function close() w.close() end
        row("Cancel",99,close)
        task.delay(if d.raidInvite then 40 else 35,close)
        if d.readyInvite then
            row(d.readyInvite.." wants to raid with you",0)
            row("Accept and travel to the Gate",1,function()
                close()
                local r=call("raidReady",{host=d.host,serial=d.serial})
                if not r or not r.ok then toast((r and r.error) or "Invitation expired.",C.crimsonHi) end
            end)
            row("Above your rank, rewards are reduced.",2)
            if d.level then row("You'll both play on "..d.level..": the harder of your two.",3) end
        elseif d.raidInvite then
            row(d.raidInvite.." invited you to a raid",0)
            local function join(carried)
                local r=call("battleJoin",{host=d.host,carried=carried})
                if r and r.needCarry and not carried then
                    w.clear()
                    row("Join with reduced rewards",1,function() join(true) end)
                    row("Decline",2,close)
                else
                    close()
                    if not r or not r.ok then toast((r and r.error) or "Raid unavailable",C.crimsonHi) end
                end
            end
            row("Join raid",1,function() join(false) end)
        end
    end
	-- (each step on its own: one that breaks on a message never stops the steps after it)
	local eventErrors: { [string]: boolean } = {}
	local function step(name: string, fn: any, ...: any)
		local ok, err = pcall(fn, ...)
		if not ok and not eventErrors[name] then
			eventErrors[name] = true
			warn("[BitLeveling] the live city's " .. name .. " failed: " .. tostring(err))
			healthFail("city " .. name, err)
		end
	end
    Event.OnClientEvent:Connect(function(d)
        if type(d)=="table" and d.streetWar then
            if HunterLive.walking and (d.streetWar.clear or not (player.Character and player.Character:GetAttribute("Dungeon"))) then
                require(script.Parent.WarDesk).update(gui,fxRoot,call,toast,sound,d.streetWar)
            end
            return
        end
        if type(d)=="table" and d.islandAsh then
            require(script.Parent.ArcCalendar).ash(d.islandAsh)
            if d.islandAsh.state=="warn" then sound("bell.ring",nil,.8,.7) end
            return
        end
        if type(d)=="table" and d.fx=="redForest" then
            require(script.Parent.RedForestView).cue(d,sound)
            return
        end
        if type(d)=="table" and d.dungeon~=nil then
            pcall(require(script.Parent.RedForestView).dungeon,gui,d.dungeon)
        end
        if type(d)=="table" and d.siege then
            require(script.Parent.CrownFront).on(gui,fxRoot,call,toast,sound,d.siege)
            return
        end
        if require(script.Parent.Invasion).take(gui,fxRoot,call,toast,sound,d) then return end -- (the Monarch Invasion)
        if type(d)=="table" and d.crossing then
            require(script.Parent.FerryLights)(gui,fxRoot,d.crossing,sound,toast)
            return
        end
        if type(d)=="table" and (d.raidInvite or d.readyInvite) then
            -- (an invitation is a small card; its answer opens the choices)
            Notices.send({level="important",key="raid|"..tostring(d.host),title="RAID INVITE",icon="tab.crew",hold=20,
                text=tostring(d.raidInvite or d.readyInvite)..(if d.raidInvite then " invited you to a raid." else " wants to raid with you."),
                actions={{text="Answer",onClick=function() raidDialog(d) end},{text="Not now"}}})
            return
        end
        if type(d)=="table" and d.raidChoice then
            -- (the Gate's card: who holds it, the fee, who comes along. UI/EnterGate)
            require(script.Parent.UI.EnterGate).open(gui,d,call,function(t,bad) toast(t,if bad then C.crimsonHi else C.accentHi) end,HunterLive.lifeLends and HunterLive.lifeLends())
            return
        end
        -- (what your lives left on the city: server/HunterLive/LifeMarks)
        if type(d)=="table" and d.lifeMarks then
            require(script.Parent:WaitForChild("LifeMarks")).show(d.lifeMarks)
            return
        end
        -- (somebody of your main story, met in the street: server/HunterLive/LifePeople)
        if type(d)=="table" and d.lifeTalk then
            require(script.Parent.UI:WaitForChild("TalkBox")).show(gui,call,toast,d.lifeTalk)
            return
        end
        if type(d)=="table" and d.pathFx then
            local tween=game:GetService("TweenService")
            local guard=d.pathFx=="Vanguard"
            local arc=d.pathFx=="Arcanist"
            local origin=if arc or not player.Character then d.point else player.Character:GetPivot().Position
            for i=1,6 do
                local a=i*math.pi/3
                local part=Instance.new("Part")
                part.Name=d.pathFx part.Anchored=true part.CanCollide=false part.CanTouch=false part.CanQuery=false part.CastShadow=false
                part.Material=Enum.Material.Neon part.Transparency=.32
                part.Color=if guard then Color3.fromRGB(82,237,172) elseif arc then Color3.fromRGB(181,114,255) else Color3.fromRGB(103,201,255)
                local cf=CFrame.new(origin)*CFrame.Angles(0,a,0)
                part.Size=if guard then Vector3.new(2,.2,.13) elseif arc then Vector3.new(.23,3,.23) else Vector3.new(.09,.09,3)
                part.CFrame=if guard then cf*CFrame.new(0,-2,-2) elseif arc then cf*CFrame.new(0,5,-2)*CFrame.Angles(.45,0,0) else cf
                part.Parent=workspace
                do (require(script.Parent.FxShipped) :: any).dress(part) end
                tween:Create(part,TweenInfo.new(if guard then .55 else .32),{Transparency=1,CFrame=if guard then cf*CFrame.new(0,2,-2) elseif arc then cf else cf*CFrame.new(0,0,-6)}):Play()
                game:GetService("Debris"):AddItem(part,.6)
            end
            return
        end
		if type(d) ~= "table" then
			return
		end
        if d.fx=="rangedShot" then
            local a,b=v3(d.at),v3(d.to)
            local cam=Workspace.CurrentCamera
            if d.player==player.UserId then pcall(function() (require(script.Parent.PlayerAnim) :: any).told(player.Character) end) end
            if not cam or (a-cam.CFrame.Position).Magnitude>190 or (b-a).Magnitude<.1 then return end
            local unit=(b-a).Unit
            -- (v-grips) the bolt leaves the weapon's head (a staff's, a wand's, a crossbow's
            -- front), an arrow the bow in the hand: not the middle of the chest
            local from=nil
            CombatFx.safe(function()
                local shooter=Players:GetPlayerByUserId(d.player)
                local sch=shooter and shooter.Character
                if sch then from=WeaponFx.shotFrom(sch,a) end
            end)
            if from and (b-from).Magnitude>.5 then
                a=from
                unit=(b-a).Unit
            else
                a+=unit*math.min(2,(b-a).Magnitude*.4)
            end
            local tint=({grave=Color3.fromRGB(98,230,190),frost=Color3.fromRGB(142,241,255),wind=Color3.fromRGB(105,249,177),lightning=Color3.fromRGB(246,239,92),fire=Color3.fromRGB(255,154,70),void=Color3.fromRGB(183,124,255),holy=Color3.fromRGB(255,227,144),venom=Color3.fromRGB(149,236,99)})[d.element] or Color3.fromRGB(89,210,255)
            -- (strings) an ending that is fired: the pillar, the well, the rain (client/PurposeFx)
            if d.string then
                local shooter=Players:GetPlayerByUserId(d.player)
                local ok,drew=pcall(function() return (require(script.Parent.PurposeFx) :: any).shot(shooter and shooter.Character,a,b,d) end)
                if not ok then warn("[BitLeveling] a fired string: "..tostring(drew)) end
                if ok and drew then
                    if WorldSfx then pcall(WorldSfx.magic,d.element or "arcane","cast",a,{volume=if d.player==player.UserId then .42 else .2,pitch=.9}) end
                    return
                end
            end
            -- (feel) a heavy shot of a weapon with its own: the star, the orb, the red shaft
            if d.heavy then
                local shooter=Players:GetPlayerByUserId(d.player)
                local ok,drew=pcall(function() return (require(script.Parent.SignatureFx) :: any).shot(shooter and shooter.Character,a,b,d) end)
                if ok and drew then
                    if d.player==player.UserId and WorldSfx then pcall(WorldSfx.magic,d.element or "arcane","cast",a,{volume=.4,pitch=.86}) end
                    return
                end
            end
            local size=if d.heavy then .26 elseif d.finisher then .18 else .11
            local length=(b-a).Magnitude
            if d.arrow then
                local duration=math.clamp(length/300,.05,.22) -- (Hunter/WeaponFeel.flight: the hit waits for it)
                local cf=CFrame.lookAt(a,b)
                for _,spec in {{0,.072,2.4,Color3.fromRGB(209,171,109)},{-1.22,.16,.36,tint},{1,.14,.42,Color3.fromRGB(232,246,255)}} do
                    local shaft=fxPart({Name="ArrowFlight",Size=Vector3.new(spec[2],spec[2],spec[3]),Color=spec[4],Material=Enum.Material.Neon,CFrame=cf*CFrame.new(0,0,spec[1])},fxRoot)
                    game:GetService("TweenService"):Create(shaft,TweenInfo.new(duration,Enum.EasingStyle.Linear),{CFrame=shaft.CFrame+(b-a)}):Play()
                    game:GetService("Debris"):AddItem(shaft,duration)
                end
            else
            -- (mage beams) the beam of this weapon: its family's pattern at its rank, in its
            -- element's (or enchant's) colours (Hunter/MageBeams, client/MageBeamFx)
            local beamParts=0
            CombatFx.safe(function()
                local MageBeamFx=require(script.Parent:WaitForChild("MageBeamFx"))
                local shooter=Players:GetPlayerByUserId(d.player)
                local spec=MageBeamFx.forCharacter(shooter and shooter.Character,d)
                tint=Color3.fromRGB(spec.color[1],spec.color[2],spec.color[3])
                beamParts=MageBeamFx.draw(fxRoot,a,b,spec,SkillFx.QUALITY)
            end)
            if beamParts==0 then
            for i=1,2 do
                local width=if i==1 then size else size*3.2
                local ray=fxPart({Name="SpellTrace",Size=Vector3.new(width,width,length),CFrame=CFrame.lookAt((a+b)*.5,b),Color=if i==1 then Color3.new(1,1,1) else tint,Transparency=if i==1 then .12 else .72,Material=Enum.Material.Neon},fxRoot)
                game:GetService("Debris"):AddItem(ray,.27)
                game:GetService("TweenService"):Create(ray,TweenInfo.new(.21),{Transparency=1,Size=Vector3.new(.02,.02,length)}):Play()
            end
            end
            end
            if d.player==player.UserId and WorldSfx then
                pcall(WorldSfx.magic,d.element or "arcane","cast",a,{volume=.4,pitch=if d.heavy then .86 else 1.06})
            end
            if (d.heavy or d.finisher) and (cam.CFrame.Position-b).Magnitude<115 and require(script.Parent.UI.Kit).effects~=false then
                local anchor=fxPart({Name="SpellDust",Size=Vector3.one*.2,Position=b,Transparency=1},fxRoot)
                local sparks=Instance.new("ParticleEmitter",anchor)
                sparks.Texture="rbxasset://textures/particles/sparkles_main.dds"
                sparks.Rate=0 sparks.Lifetime=NumberRange.new(.2,.48) sparks.Speed=NumberRange.new(8,19)
                sparks.Acceleration=Vector3.new(0,-29,0) sparks.SpreadAngle=Vector2.new(100,100)
                sparks.Size=NumberSequence.new(.38,0) sparks.LightEmission=.85
                sparks.Color=ColorSequence.new(Color3.new(1,1,1),tint)
                require(script.Parent:WaitForChild("FxWatch")).emit(sparks,if d.heavy then 15 else 8)
                Debris:AddItem(anchor,.6)
            end
            local impact=fxPart({Name="SpellBloom",Shape=Enum.PartType.Ball,Size=Vector3.one*.36,Position=b,Color=tint,Material=Enum.Material.Neon},fxRoot)
            game:GetService("Debris"):AddItem(impact,.35)
            game:GetService("TweenService"):Create(impact,TweenInfo.new(.29),{Transparency=1,Size=Vector3.one*(if d.finisher then 4 else 1.8)}):Play()
            return
        end
		if d.incidents then
			step("gates", apply, d.incidents)
		end
		if d.fx then
            if (d.fx=="swing" or d.fx=="drawBlade" or d.fx=="windup") and d.player~=player.UserId and type(d.at)=="table" then
                local root=player.Character and player.Character.PrimaryPart
                if not HunterLive.walking or not root or (root.Position-v3(d.at)).Magnitude>220 then return end
            end
            if d.player~=nil and d.player~=player.UserId or d.fx=="hit" or d.fx=="slash" then
                -- (somebody else's, or a monster's: your own move always finds its room. client/CombatFx.asTheirs)
                CombatFx.asTheirs(onFx,d)
            else
                onFx(d)
            end
            if d.fx=="drawBlade" then return end
		end
        if d.course then toast(d.course,{notice="say",key="course"}) end
		-- (the one shape the server's notices have: client/Notices says what each field is)
		if type(d.notice) == "table" then
			step("a notice", Notices.send, d.notice)
		end
		if d.noticeEnd then
			Notices.finish(d.noticeEnd)
		end
		-- (the Leveler's: what was done just now, all of it in one card. server/HunterLive/Leveler)
		if type(d.levNote) == "table" then
			step("a Leveler's task", Notices.send, { level = "important", tone = "good", key = "lev|" .. tostring(d.levNote.text), title = d.levNote.title, text = tostring(d.levNote.text), color = C.accentHi, icon = "act.star" })
		end
		if d.transit and HunterLive.walking then
    local old=gui:FindFirstChild("CityLine")
    if old then old:Destroy() end
    local w=GuiKit.window({parent=gui,name="CityLine",title="City Line",sub="You are at "..tostring(d.transit),size=Vector2.new(440,520),zIndex=91})
    local frame=w.body
    local descriptions={Saltwind="Relief boat, only while its arc runs",Jeju="Relief boat, or a day boat",Kettlehorn="Relief boat, or a day boat",Busan="Harbor wheel and suspension bridge",Tokyo="Festival lanterns and elevated rail",["New York"]="Brick avenues and rooftop run",Singapore="Sky gardens and solar plaza",Reykjavik="Basalt spires and aurora",Dubai="Sun market and golden arcade",Taipei="Orchid garden and reflecting pool"}
    for i,name in {"Saltwind","Jeju","Kettlehorn","Busan","Tokyo","New York","Singapore","Reykjavik","Dubai","Taipei","Association","Market","Residence","Park","Plaza"} do
     if name==d.transit then continue end
     if i==1 then GuiKit.section(frame,"By sea",0) elseif i==4 then GuiKit.section(frame,"By rail",4) elseif i==11 then GuiKit.section(frame,"In Seoul",11) end
     GuiKit.row({parent=frame,order=i,title=name,sub=descriptions[name],open=true,onClick=function()
      w.close()
      if HunterLive.walking then
       local res=call("hwTrain",{to=name})
       if res and res.ok and HunterLive.route then HunterLive.route(nil) end
       toast(if res and res.ok then (res.toast or "Welcome to "..name) else (res and res.error or "Try again."),C.accentHi)
      end
     end})
    end
   end
   if d.walk ~= nil and HunterLive.setWalking then
			HunterLive.setWalking(d.walk == true)
		end
		-- the powers of this Gate: what you have, and the three to pick from
		if type(d.keptPower) == "table" then
			-- (one to keep, picked: server/HunterLive/KeepPower)
			local k = d.keptPower
			local GP = require(Hunter:WaitForChild("GatePowers")) :: any
			local p = GP.byId[k.id]
			if p then
				Notices.send({
					level = "important", tone = "good", key = "keep|" .. tostring(k.id), title = string.upper(p.name) .. " IS YOURS", color = C.accentHi, icon = "misc.star", sound = "unlock",
					text = GP.words(p, tonumber(k.level) or 1) .. " In every Gate from now on." .. (if tonumber(k.nextAt) then string.format(" The next one: level %d.", k.nextAt) else ""),
				})
			end
		end
		if type(d.power) == "table" and HunterLive.powers then
			step("powers", HunterLive.powers.set, HunterLive.powers, d.power)
			if HunterLive.hud then
				step("powersKept", HunterLive.hud.powers, HunterLive.hud, d.power) -- (the results plate names them)
			end
		end
		-- the skill bar: what's in it, a cooldown the server started, mana, a cast refused
		if HunterLive.onBar then
			step("skill bar", HunterLive.onBar, d)
		end
		-- the dungeon you're in and what happens in it (telegraphs, numbers, phases, the end)
		if HunterLive.onCombat then
			step("dungeon hud", HunterLive.onCombat, d)
		end
		-- the long game: XP, a level, a title, a move's mastery
		if type(d.prog) == "table" and HunterLive.onProg then
			step("hunter level", HunterLive.onProg, d.prog)
		end
		-- what only your Monarch can do: its one small widget
		if d.reign ~= nil then
			step("reign", (require(script.Parent.UI.ReignHud) :: any).set, HunterLive.hud, d.reign)
		end
		-- what has fallen near a Gravecaller, and who walks with them
		if d.echo or d.echoGone or d.echoOdds or d.raised or d.raiseMiss or type(d.risen) == "table" or d.risen == false or d.risenDown or d.risenTired then
			step("raised", (require(script.Parent.Raised) :: any).on, d, HunterLive.hud)
		end
		-- an heir's own: what the Reading shows, a step opened, which of the five the key means
		if type(d.heir) == "table" then
			step("the Authority", (require(script.Parent.Heir) :: any).on, d.heir)
		end
		-- a move, a blow or a potion the server refused, and why
		if d.walk==false or d.dungeon==false or d.surge then
			-- (a move that landed leaves a bonus for the next: said by the count of hits)
			-- (its own message only: a cast carries its bonus as a word, an island's sea its rise under the same name)
			local t=if type(d.surge)=="table" and (d.surge.spent or d.surge.name or d.surge.first) then d.surge else nil
			if HunterLive.hud and (t or d.walk==false or d.dungeon==false) then
				if t and HunterLive.walking and not HunterLive.newHunter() then
					HunterLive.hud:setNote(t.spent or (if t.name then "Bonus: "..t.name elseif HunterLive.hud.touch then "Next move: bonus" else t.first.." landed. Next move: bonus"), t.seconds or 2, if t.first then C.text else Theme.tint.gold)
				else
					HunterLive.hud:setNote(nil)
				end
			end
		end
		if type(d.denied) == "table" and type(d.denied.text) == "string" then
			step("refusals", function(x: any)
				toast(x.text, { level = "warning", key = "denied|" .. tostring(x.key) })
			end, d.denied)
		end
		pcall(function() require(script.Parent:FindFirstChild("LiveEvents") :: any).on(d) end) -- (city events: client/LiveEvents, the events HUD)
		pcall(function() require(script.Parent:FindFirstChild("MusicWatch") :: any).on(d) end) -- (the music: client/MusicWatch)
		pcall(function() require(script.Parent:FindFirstChild("WorkBoards") :: any).on(d, call) end) -- (Hunter work: client/WorkBoards, the boards and the travel menu)
		pcall(function() require(script.Parent:FindFirstChild("PlayerFx") :: any).on(d) end) -- (on the Hunters' own bodies: client/PlayerFx, which hands the moves to client/PlayerAnim)
	end)
	task.spawn(function()
		local res = call("hwLive")
		if res then
			apply(res.incidents)
		end
	end)

	-- the monsters' legs, wings, tails and coils move on this client (client/MonsterAnim)
	MonsterAnim.start()
	pcall(function() require(script.Parent:WaitForChild("HudSlots")).start() end) -- (one slot each for the walking HUD's small pieces, none of them in a Gate: client/HudSlots)
	pcall(function() require(script.Parent:WaitForChild("PlayerAnim")).start() require(script.Parent:WaitForChild("PlayerFx")).start() end) -- (the Hunters' stances, moves and the effects on them: client/PlayerAnim, client/PlayerFx)
	pcall(function() require(script.Parent:WaitForChild("RunFx")).start({ root = fxRoot }) end) -- (v-models) the wind of a sprint and a dash: client/RunFx
	pcall(function() -- (the hooks the art pass fills in for a dash, a slide, a landing: client/MoveFx)
		require(script.Parent:WaitForChild("MoveFx")).start({ root = fxRoot, camera = PlayerCamera, isLocal = function(model)
			return model == player.Character
		end })
	end)

	-- animate: spin the swirls, flash the light bars, wail the sirens, shake, tint near danger
	local clock = 0
	RunService.RenderStepped:Connect(function(dt)
		clock += dt
		local cam = Workspace.CurrentCamera
		local nearRed, nearBreak = false, false
		local ch = player.Character
		local hrp = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		for _, g in gates do
            if not hrp or (hrp.Position-g.pos).Magnitude>380 then continue end
			if g.snap.broke and math.random() < dt * 0.8 then
				g.vfx:surge(0.6) -- a broken Gate keeps heaving
			end
			for k, l in g.lightbars or {} do
				l.Transparency = if (math.floor(clock * 6) + k) % 2 == 0 then 0 else 0.85
			end
			if g.siren then
				g.siren.PlaybackSpeed = 0.75 + (math.sin(clock * 3.2) + 1) * 0.22
			end
			if hrp and (hrp.Position - g.pos).Magnitude < 180 then
				if g.snap.red then
					nearRed = true
				end
				if g.snap.broke then
					nearBreak = true
				end
			end
		end
		local target = if nearRed then Color3.fromRGB(255, 170, 170) elseif nearBreak then Color3.fromRGB(255, 220, 200) else Color3.new(1, 1, 1)
		tint.TintColor = tint.TintColor:Lerp(target, math.min(1, dt * 2))
		tint.Saturation = if nearRed then -0.15 else 0
		if shake > 0.02 and cam then
			-- (vfx) the shake asked for here is client/CombatFx's camera shake now (drift-free, and
			-- it follows the "Screen shake and flashes" setting); only while you walk
			if HunterLive.walking then
				CombatFx.shake(math.min(1, shake * 0.4))
			end
			shake = 0
		elseif ch then
			local hum = ch:FindFirstChildOfClass("Humanoid")
			if hum and hum.CameraOffset.Magnitude > 0 then
				hum.CameraOffset = Vector3.zero
			end
		end
	end)

	-- ── the local R6 character's animations ──
	local function animateCharacter(ch: Model)
		local hum = ch:WaitForChild("Humanoid", 5) :: Humanoid?
		if not hum then
			return
		end
		-- (the Hunters move in code now: client/PlayerAnim and client/Locomotion pose every joint
		-- each frame, so nothing depends on an animation asset loading. The old tracks below play
		-- only if PlayerAnim.PROCEDURAL is switched off.)
		local okAnim, PA = pcall(function()
			return require(script.Parent:WaitForChild("PlayerAnim"))
		end)
		if okAnim and PA and PA.PROCEDURAL ~= false then
			healthOk("animations", "code-driven (client/Locomotion)")
			-- (Studio says it out loud if your body still has joints nobody could find, or a pose fails)
			task.delay(6, function()
				local H = PA.health
				if H and ch.Parent and (H.stiff > 0 or H.errors > 0) then
					healthFail("animations", string.format("%d of %d bodies stiff, %d poses failed %s", H.stiff, H.bodies, H.errors, H.last))
				end
			end)
			return
		end
		local animator = hum:FindFirstChildOfClass("Animator") or make("Animator", {}, hum)
		local tracks = {}
		for id, asset in R6Rig.ANIMS do
			local a = make("Animation", { AnimationId = asset })
			local ok, t = pcall(function()
				return animator:LoadAnimation(a)
			end)
			if ok and t then
				t.Priority = if id=="idle" or id=="idle2" then Enum.AnimationPriority.Idle else Enum.AnimationPriority.Movement
                t.Looped = id ~= "jump"
				tracks[id] = t
			end
		end
		-- (Studio's health block: the idle must have loaded, or the place can't fetch the ids)
		task.delay(4, function()
			local idle = tracks.idle
			if not idle then
				healthFail("animations", "no idle track could be made on your character")
			elseif (idle.Length or 0) <= 0 then
				healthFail("animations", "the idle animation never loaded on your character (" .. tostring(R6Rig.ANIMS.idle) .. ")")
			else
				healthOk("animations")
			end
		end)
		local current = nil
		local function play(id: string, speed: number?)
			local t = tracks[id]
			if not t then
				return
			end
			if current ~= t then
				if current then
					current:Stop(0.15)
				end
				t:Play(0.15)
				current = t
			end
			if speed then
				t:AdjustSpeed(speed)
			end
		end
		play("idle")
		hum.Running:Connect(function(speed)
			if speed > 0.6 then
				play(if speed>19 and tracks.run then "run" else "walk", math.clamp(speed / 14, 0.6, 2))
			else
				play("idle")
			end
		end)
		hum.StateChanged:Connect(function(_, new)
			if new == Enum.HumanoidStateType.Jumping then
				play("jump")
			elseif new == Enum.HumanoidStateType.Freefall then
				play("fall")
			elseif new == Enum.HumanoidStateType.Landed or new == Enum.HumanoidStateType.Running then
                play(if hum.MoveDirection.Magnitude>.05 then "walk" else "idle")
			end
		end)
	end
	-- a Hunter's weapon comes out with a flash (client/WeaponFx), yours and everyone else's
	local function weaponOut(ch: Model)
		task.delay(0.4, function()
			if ch.Parent and ch:GetAttribute("WeaponFamily") then
				pcall(WeaponFx.equip, ch, { parent = fxRoot })
			end
		end)
	end
	local function watchPlayer(p: Player)
		pcall(function()
			p.CharacterAdded:Connect(weaponOut)
		end)
	end
	pcall(function()
		for _, p in Players:GetPlayers() do
			watchPlayer(p)
		end
		Players.PlayerAdded:Connect(watchPlayer)
	end)
	player.CharacterAdded:Connect(function(ch)
		if ch:WaitForChild("Humanoid", 5) and ch:WaitForChild("HumanoidRootPart",5) and ch==player.Character then
			-- (never tripped over: Hunter/Steady. The states are this computer's to set, it moves the body)
			require(Hunter:WaitForChild("Steady")).states(ch:FindFirstChildOfClass("Humanoid"))
			task.spawn(animateCharacter, ch)
			if HunterLive.walking then
				task.defer(function()
					local cam = Workspace.CurrentCamera
					local hum = ch:FindFirstChildOfClass("Humanoid")
					if HunterLive.walking and player.Character == ch and cam and hum then
						cam.CameraType = Enum.CameraType.Custom
						cam.CameraSubject = hum
					end
				end)
			end
		end
	end)

	-- ── walk mode: the combat HUD over the 3D world ──
	-- client/UI/CombatHud.luau draws it from what is handed to it here; client/CombatInput.luau
	-- is the keys, the mouse and the controller; client/CombatWorld.luau draws the telegraphs,
	-- the numbers and the target's marker in the world, from parts. docs/GUI_RESEARCH.md is why
	-- it is laid out the way it is. Every field the server may not send yet is optional.
	local Abilities = require(Hunter:WaitForChild("Abilities"))
	local CombatHud = require(script.Parent:WaitForChild("UI"):WaitForChild("CombatHud"))
	local SlotOpen = require(script.Parent:WaitForChild("UI"):WaitForChild("SlotOpen"))
	local CombatWorld = require(script.Parent:WaitForChild("CombatWorld"))
	local CombatInput = require(script.Parent:WaitForChild("CombatInput"))
	CombatWorld.init({ root = fxRoot })
	-- (inside the safe insets: clear of Roblox's top bar and a phone's cut-outs, and measured from
	-- the same corners as Roblox's own touch controls)
	local combatGui = make("ScreenGui", { Name = "HunterCombatHud", ResetOnSpawn = false, DisplayOrder = 39, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, playerGui)
	local barState: any = { slots = {}, unlocked = {}, locked = {}, class = nil, rank = 0 }
	local readyAt: { [string]: number } = {}
	local manaSeen = { value = 0, max = 0, regen = 0, t = os.clock() }
	local function elColor(element: string?, which: string?, awakened: boolean?): Color3
		local c = Abilities.colorOf(element, which, awakened)
		return Color3.fromRGB(c[1], c[2], c[3])
	end
	local function manaNow(): number
		return math.min(manaSeen.max, manaSeen.value + manaSeen.regen * (os.clock() - manaSeen.t))
	end
	local function seeMana(value: number?, max: number?, regen: number?)
		if type(value) == "number" then
			manaSeen.value = value
			manaSeen.t = os.clock()
		end
		if type(max) == "number" then
			manaSeen.max = max
		end
		if type(regen) == "number" then
			manaSeen.regen = regen
		end
	end
	-- THE LONG GAME's side of a move: the record the server last sent (server/HunterLive/
	-- Progress.luau), and each move as this Hunter casts it (Hunter/Progression.effective: the
	-- charted stars, the move's mastery, the title worn), worked out once a change
	local okProgression, Progression = pcall(function()
		return require(Hunter:WaitForChild("Progression"))
	end)
	local prog: any = nil
	local progMoves: { [string]: any } = {}
	local progBonus: any = nil
	local function progChanged()
		table.clear(progMoves)
		progBonus = nil
	end
	local function effMove(id: string): any
		local ab = Abilities.byId[id]
		if not ab or not okProgression or type(prog) ~= "table" or type(prog.state) ~= "table" then
			return ab
		end
		local hit = progMoves[id]
		if hit then
			return hit
		end
		if not progBonus then
			local st = { xp = prog.xp or 0, alloc = prog.state.alloc or {}, titles = prog.state.titles or {}, title = prog.state.title }
			local okB, B, mods = pcall(Progression.bonuses, st, prog.classKey or "none")
			progBonus = if okB then { B = B, mods = mods } else { B = nil, mods = nil }
		end
		local rank = Progression.masteryRank((prog.state.mastery or {})[id])
		local ch = player.Character
		local okE, v = pcall(Progression.effective, ab, progBonus.B, progBonus.mods, rank, barState.class or (ch and ch:GetAttribute("Class")))
		local move = if okE and v then v else ab
		progMoves[id] = move
		return move
	end
	local function slotMove(slot: string): any
		local ch = player.Character
		local id = barState.slots[slot] or (ch and ch:GetAttribute("AbilityId" .. slot))
		return id and effMove(id)
	end
	-- the bar the HUD shows: the server's own view of it, or what the character carries
	local function barSlots(): any
		local slots = {}
		local ch = player.Character
		for _, slot in Abilities.SLOTS do
			slots[slot] = barState.slots[slot] or (ch and ch:GetAttribute("AbilityId" .. slot))
		end
		return slots
	end

	local nearest: any = nil -- the Gate nearest you in the city
	local dungeon: any = nil -- the server's last dungeon message, while you're in one
	local target: any = nil -- { model, locked }: what your next blow goes at
	local useAbility: (string) -> ()
	local toggleLock: () -> ()
	local hudAction: (string, any?) -> ()
	local hud = CombatHud.new(combatGui, {
		input = "keys",
		moveOf = function(id: string)
			return effMove(id)
		end,
		elementColor = function(element: string?)
			return elColor(element, "core")
		end,
		awakenedColor = function(element: string?)
			return elColor(element, "core", true)
		end,
		onAction = function(action: string, data: any?)
			hudAction(action, data)
		end,
		scene = function(): boolean
			return Cinematics.showing()
		end,
	})
	HunterLive.hud = hud
	-- A GATE'S POWERS (Hunter/GatePowers): the three cards, and what you have (UI/PowerPick)
	HunterLive.powers = (require(script.Parent.UI:WaitForChild("PowerPick")) :: any).new(combatGui, {
		ask = function(i: number)
			return call("hwPower", { pick = i })
		end,
	})
	local function relayout()
		local ok, size = pcall(function()
			return combatGui.AbsoluteSize
		end)
		local screen = if ok and typeof(size) == "Vector2" and size.X > 50 then size else nil
		hud:layout(screen, CombatInput.kind())
		HunterLive.powers:layout(screen, CombatInput.kind())
	end
	-- (every frame: small while something swings at you, gone in a scene, under a Gate's results and
	-- while you're down)
	-- (where to go now, when there is nothing to fight right here: client/WayMark)
	local wayFoe: any = { at = nil, look = 0 }
	function HunterLive.stepWay(dt: number)
		local ch = player.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		local gate = hud.s.dungeon
		wayFoe.look += dt
		if wayFoe.look > 0.3 then
			wayFoe.look = 0
			local left = gate and type(gate.room) == "table" and tonumber(gate.room.left) or 0
			wayFoe.at = if root and left > 0 then HunterLive.farFoe(root.Position, 44) else nil
		end
		(require(script.Parent:WaitForChild("WayMark")) :: any).step(dt, {
			root = root, way = gate and gate.go, foe = wayFoe.at,
			on = gate ~= nil and HunterLive.walking == true and root ~= nil and hud.s.summary == nil and hud.s.lying == nil and not gate.down and not Cinematics.showing(),
		})
		-- (and what of the hall stands between the camera and the two of you is seen through: client/ClearView)
		local foe = target and target.model and target.model.PrimaryPart
		local heads = { root and root.Position + Vector3.new(0, 1.4, 0) or nil }
		if foe then
			table.insert(heads, foe.Position + Vector3.new(0, 1, 0))
		end;
		(require(script.Parent:WaitForChild("ClearView")) :: any).step(dt, { to = heads, on = gate ~= nil and HunterLive.walking == true })
	end
	function HunterLive.stepPowers(dt: number)
		local ch = player.Character
		HunterLive.powers:step(dt, {
			-- (somebody is down: they matter more than the cards, which wait as one small row)
			-- (and a hall with foes still in it is no place to read three cards: between two blows, or just helped up, they
			-- jumped open over all of it. A press on them opens them all the same)
			fight = ch ~= nil and ((tonumber(ch:GetAttribute("CombatUntil")) or 0) > Workspace:GetServerTimeNow() or HunterLive.helpNeeded == true or CombatHud.foesLeft(hud.s.dungeon)),
			show = HunterLive.walking == true and hud.visible ~= false and hud.s.summary == nil and hud.s.lying == nil and not Cinematics.showing() and not (hud.s.dungeon and hud.s.dungeon.down),
			away = type(hud.s.dungeon) == "table" and type(hud.s.dungeon.boss) == "table" and hud.s.dungeon.boss.away ~= nil, -- (GotAway)
			count = function(id: string): number?
				return ch and tonumber(ch:GetAttribute("Pow_" .. id))
			end,
		})
		local PowerFx = require(script.Parent.PowerFx) :: any
		PowerFx.step();
		(require(script.Parent.GearFx) :: any).step()
		HunterLive.stepDown(dt)
		HunterLive.stepWay(dt)
	end
	-- a number keeps clear of a title across the screen
	CombatWorld.titles = function()
		return hud:titles()
	end
	-- a spoken line keeps clear of the cards (UI/CombatHud say)
	hud.sayAt = function()
		return HunterLive.powers:clear()
	end
	do
		local FirstTips = require(script.Parent.UI:WaitForChild("FirstTips")) :: any
		hud.lessonTop, hud.onSay = FirstTips.lessonTop, function()
			task.spawn(pcall, FirstTips.step)
		end
	end
	-- DOWN IN A GATE: who can get to you and how far they are, or that somebody is at it now, a few times
	-- a second (the plate: UI/CombatHud setHelp). Where you lie is the Gate's word: your own body is no guide
	local helping: any = nil -- { name, at, hold }: the prompt over you is being held
	local downLook = 0
	HunterLive.rings = require(script.Parent:WaitForChild("DownRings")) :: any
	pcall(HunterLive.rings.start)
	HunterLive.measure = require(script.Parent:WaitForChild("MeasureLook")) :: any -- (the Measure's own: its marks, its line, its numbers)
	pcall(HunterLive.measure.start)
	HunterLive.lastFight = require(script.Parent:WaitForChild("EndLook")) :: any -- (act 5: the slide, the shout, and no numbers)
	pcall(HunterLive.lastFight.start)
	HunterLive.beneath = require(script.Parent:WaitForChild("Beneath")) :: any -- (the dungeon under everything, and THE SYSTEM)
	pcall(HunterLive.beneath.start, { call = call, bright = function(on: boolean)
		hud:setBright(on)
	end })
	function HunterLive.stepDown(dt: number)
		HunterLive.rings.step(dt)
		HunterLive.measure.step(dt)
		hud:setUncounted(HunterLive.lastFight.step(dt, dungeon ~= nil and hud.s.summary == nil))
		downLook += dt
		if downLook < 0.12 then
			return
		end
		downLook = 0
		local team = dungeon and type(dungeon.team) == "table" and dungeon.team or {}
		local me, best, far = nil, nil, math.huge
		local need = false
		for _, t in team do
			me = if t.me then t else me
			need = need or (t.state == "down" and not t.me and t.at ~= nil)
		end
		HunterLive.helpNeeded = need or HunterLive.rings.needed()
		if hud.s.lying then
			local hold = if helping then math.clamp((os.clock() - helping.at) / helping.hold, 0, 1) else nil
			-- (whoever of the others is nearest: they can see your ring from there)
			local mine = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			for _, p in if hold or not mine or not hud.s.lying.hope then {} else Players:GetPlayers() do
				local root = p ~= player and p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				local h = root and p.Character:FindFirstChildOfClass("Humanoid")
				local d = if h and h.Health > 0 then (root.CFrame.Position - (mine :: BasePart).CFrame.Position).Magnitude else 1e6
				if d < far and d < 220 then
					best, far = p.DisplayName, d
				end
			end
			hud:setHelp(if hold then { name = helping.name, hold = hold } elseif best then { name = best, far = far } else nil)
			return
		end
		if not dungeon or dungeon.down ~= true then
			helping = nil
			hud:setHelp(nil)
			return
		end
		local at = me and type(me.at) == "table" and Vector3.new(me.at[1], me.at[2], me.at[3]) or nil
		for _, t in team do
			local p = if not t.me and t.state == "in" then Players:GetPlayerByUserId(tonumber(t.userId) or 0) else nil
			if p then
				local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				local d = if root and at then (root.CFrame.Position - at).Magnitude else 1e6
				if d < far then
					best, far = tostring(t.name or p.DisplayName), d
				end
			end
		end
		local hold = if helping then math.clamp((os.clock() - helping.at) / helping.hold, 0, 1) else nil
		hud:setHelp(if hold then { name = helping.name, hold = hold } elseif best then { name = best, far = if far < 1e5 then far else nil } elseif dungeon.npcHelp then { name = "Your party" } else nil)
	end
	-- (somebody holds the prompt over you, or has let go: server/HunterLive/Dungeon onDown)
	function HunterLive.onHelping(d: any)
		helping = if d.by then { name = tostring(d.by), at = os.clock(), hold = math.max(0.1, tonumber(d.hold) or 3) } else nil
		downLook = 1
	end
	pcall(function()
		combatGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(relayout)
	end)
	-- FOCUS (Hunter/SkillKit): the points build moves gave, for the next spend move; and a combo
	-- paid off says its name for a moment (SHATTER, WILDFIRE)
	local comboSeen = 0
	function HunterLive.seeFocus(ch: any)
		local count = tonumber(ch and ch:GetAttribute("ComboCount")) or 0
		local name = if count > comboSeen then tostring(ch:GetAttribute("ComboName") or "") else nil
		comboSeen = count
		local new = HunterLive.newHunter()
		hud:setFocus(tonumber(ch and ch:GetAttribute("Focus")) or 0, tonumber(ch and ch:GetAttribute("FocusMax")) or 0, if new == 1 then nil else name)
		if hud.setWay then
			-- (a class's own count, and what gave MP: from the third Gate on)
			hud:setWay(if new then nil else ch and ch:GetAttribute("WayName"), tonumber(ch and ch:GetAttribute("WayStacks")) or 0, tonumber(ch and ch:GetAttribute("WayMost")) or 0, ch and ch:GetAttribute("ManaLow") == true)
		end
	end

	-- where the player is aiming: what they're locked on to; else the mouse; on touch or a
	-- controller, whatever their next blow would go at (or the server aims ahead of them)
	local aimParams = RaycastParams.new()
	aimParams.FilterType = Enum.RaycastFilterType.Exclude
	local function targetRoot(): BasePart?
		local m = target and target.model
		if not m or not m.Parent then
			return nil
		end
		return m.PrimaryPart or m:FindFirstChild("HumanoidRootPart") :: BasePart?
	end
	local function aimPoint(): { number }?
		-- (the mouse is in use: with a controller in hand it lies where it was left)
		local mouse = UserInputService.MouseEnabled and (require(script.Parent:WaitForChild("CombatInput")) :: any).kind() == "keys"
		local troot = targetRoot()
		if troot and (target.locked or not mouse) then
			return { troot.Position.X, troot.Position.Y, troot.Position.Z }
		end
		local cam = Workspace.CurrentCamera
		if not cam or not mouse then
			return nil
		end
		local mp = UserInputService:GetMouseLocation()
		local ray = cam:ViewportPointToRay(mp.X, mp.Y)
		aimParams.FilterDescendantsInstances = { player.Character :: Instance, fxRoot }
		local hit = Workspace:Raycast(ray.Origin, ray.Direction * 500, aimParams)
		local p = if hit then hit.Position else ray.Origin + ray.Direction * 60
		return { p.X, p.Y, p.Z }
	end
	-- (your character turns to where you strike: the server sends the blow that way too, so a
	-- click on a monster beside you lands on it)
	local function faceAim(aim: { number }?)
		local ch = player.Character
		local hrp = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not aim or not hrp then
			return
		end
		local p = hrp.Position
		local to = Vector3.new(aim[1], p.Y, aim[3])
		if (to - p).Magnitude > 1.5 and (to - p).Magnitude < 120 then
			pcall(function()
				hrp.CFrame = CFrame.lookAt(p, to)
			end)
		end
	end
	local lastNoMana = 0
	-- (a key that does nothing reads as a broken game: say why, at most every few seconds)
	local nudged: { [string]: number } = {}
	local function nudge(key: string, text: string)
		if os.clock() - (nudged[key] or -100) < 4 then
			return
		end
		nudged[key] = os.clock()
		toast(text, { level = "warning", key = "nudge|" .. key })
	end
	HunterLive.nudge = nudge
	HunterLive.aimNow = function(): { number }?
		local at = aimPoint()
		faceAim(at)
		return at
	end
	local KEEP = 0.4 -- (seconds a move or a dodge pressed too soon is kept)
	useAbility = function(slot: string)
		local ch = player.Character
		local alive = ch and ch:FindFirstChildOfClass("Humanoid")
		if not ch or not alive or alive.Health <= 0 then
			return -- (down: nothing is drawn in, and no button goes dark)
		end
		if not ch:GetAttribute("Class") then
			if (ch:GetAttribute("Rank") or 0) <= 0 then
				nudge("civilian", "You haven't awakened, so you have no moves. Only Hunters fight monsters.")
			else
				nudge("noclass", "You have no class yet, so your move bar is empty.")
			end
			return
		end
		local ab = slotMove(slot)
		if not ab then
			local opens = hud:opensAt(slot)
			nudge("empty" .. slot, if opens then (if hud.touch then (string.gsub(Abilities.opensLine(slot, opens), " %(%u%)", "")) else Abilities.opensLine(slot, opens)) else (if hud.touch then "No move here yet. Press SKILLS to pick one." else string.format("Nothing on %s yet. Press K to pick a move for it.", slot)))
			return
		end
		-- (its key again while the move waits for one: nothing to pay, nothing to wait for)
		if hud.againOn and hud:againOn(slot) then
			local at = aimPoint()
			faceAim(at)
			Event:FireServer("skill", { slot = slot, aim = at })
			return
		end
		-- (a hair's breadth is now: AttackBuffer fires what has less than a thousandth left)
		if (readyAt[slot] or 0) - os.clock() > 0.004 then
			-- (pressed a moment too soon: kept, and off the instant it is ready. Longer than that, its
			-- button shakes its head: a press is never met with nothing)
			local due = readyAt[slot]
			if due - os.clock() <= KEEP then
				require(script.Parent.AttackBuffer).press({ action = "skill", sure = true, solo = true, ready = function() return (readyAt[slot] or 0) - os.clock() end, fire = function() useAbility(slot) end })
			else
				hud:refuse(slot)
				abilitySfx("notReady", slot)
			end
			return
		end
		-- (a Q goes off hollow with no MP, and a class or a weapon may make a move cheaper: the server
		-- has the last word when it is close)
		local need = Abilities.mpCost(ab, tonumber(player.Character and player.Character:GetAttribute("MoveCost")), manaSeen.max)
		if slot ~= "Q" and manaNow() < need * 0.6 then
			if os.clock() - lastNoMana > 1.5 then
				lastNoMana = os.clock()
				toast(string.format("That needs %d MP. The last blow of a string gives MP.", need), { level = "warning", key = "mp|" .. tostring(ab.name) })
			end
			hud:refuse(slot)
			abilitySfx("noMana", slot) -- (sfx)
			return
		end
		-- (strings) a blow on its way lands first, then the move comes out of it: "left, left, Q" is
		-- both blows and the move, however quickly it is pressed. A slow heavy still drawn back is let go
		do
			local anim = require(script.Parent.PlayerAnim) :: any
			local where, left, quick = anim.phase(ch)
			if where == "strike" or (where == "wind" and quick and left < 0.24) then
				local due = os.clock() + left
				require(script.Parent.AttackBuffer).press({ action = "skill", sure = true, solo = true, ready = function() return due - os.clock() end, fire = function() useAbility(slot) end })
				return
			end
			require(script.Parent.AttackBuffer).clear()
			if where == "wind" then
				anim.stringEvent("drop")
			end
			local path = (anim.stringState() or { path = "" }).path
			local link = anim.stringEvent("skill", slot, ab)
			if link and link.how then
				pcall(StringsHud.cast, path, slot, ab.name, link)
			end
			Steer.stop()
		end
		-- a guess until the server answers with the real cooldown
		local guess = math.max(0.4, ab.cd * 0.5)
		readyAt[slot] = os.clock() + guess
		hud:setCooldown(slot, guess, ab.cd)
		local aim = aimPoint()
		faceAim(aim)
		-- (feel) the body draws in the frame you press; the server's word looses it
		pcall(function()
			local anim = require(script.Parent.PlayerAnim) :: any
			anim.cancel(ch)
			anim.cast(ch, slot, 0.22)
		end)
		SkillFx.press(ch, ab.id)
		abilitySfx("press", slot)
		Event:FireServer("skill", { slot = slot, aim = aim })
	end
	HunterLive.useAbility = useAbility

	-- THE DASH (client/Dash). The server decides whether it counted (two charges, one back every
	-- 2.4 s, a third of a second between two, none with a guard up) and makes you untouchable
	-- for a moment; moving the character is this client's job, so Dash keeps the same rules and
	-- the move starts the instant the button goes down. The Dash key: a burst (a slide at a
	-- sprint); the Dodge key: a roll; either in the air, from Hunter Level 10: an air dash.
	local function alive(model: any): (Humanoid?, BasePart?)
		if not model or not model.Parent or model:GetAttribute("RisenBy") or model:GetAttribute("OnlySeen") then
			return nil, nil -- (a Gravecaller's own, or something that is only there for a film: nobody aims at it)
		end
		local hum = model:FindFirstChildOfClass("Humanoid")
		local rootPart = model.PrimaryPart or model:FindFirstChild("HumanoidRootPart")
		if hum and rootPart and hum.Health > 0 then
			return hum, rootPart :: BasePart
		end
		return nil, nil
	end
	local plungeAt = 0
	-- (you dodge with your eyes on the foe: back and to the side the body stays turned to it, so a flip back is a flip
	-- back. Straight at it, or with nobody near, you go the way you face, as ever)
	local dodgeFoe: any = nil
	local function eyesOn(kind: string, dir: Vector3, ch: Model): Vector3?
		dodgeFoe = nil
		local root = ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not root or (kind ~= "roll" and kind ~= "dash") or not target or not alive(target.model) then
			return nil
		end
		local _, r = alive(target.model)
		local to = if r then Vector3.new(r.Position.X - root.Position.X, 0, r.Position.Z - root.Position.Z) else Vector3.zero
		if to.Magnitude < 2 or to.Magnitude > (if target.locked then 60 else 26) or dir:Dot(to.Unit) > 0.55 then
			return nil
		end
		dodgeFoe = target.model
		return to.Unit
	end
	Dash.start({
		character = function()
			return player.Character
		end,
		fire = function(payload)
			Event:FireServer("dodge", payload)
		end,
		onDash = function(kind: string, dir: Vector3, from: Vector3, ch: Model)
			-- (your own is drawn the instant you press it: the pose, then its effects through
			-- client/MoveFx's hooks, then the camera)
			pcall(function()
				require(script.Parent:FindFirstChild("PlayerAnim") :: any).dodge(ch, dir, kind, eyesOn(kind, dir, ch))
			end)
			PlayerCamera.kick(kind)
		end,
	})
	local function dodgesLeft(): (number, number)
		return Dash.left()
	end
	local function stepDash(dt: number)
		Dash.step(dt)
		require(script.Parent.AttackBuffer).step()
		Steer.step(dt)
	end
	local tryDodge: (string?) -> ()
	function tryDodge(wanted: string?)
		local ch = player.Character
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		if not ch or not hum or hum.Health <= 0 then
			return
		end
		-- (strings) a blow still drawn back is let go of; one that is coming lands first (a tenth of a
		-- second at most), then you are away
		local anim = require(script.Parent.PlayerAnim) :: any
		-- (stunned: the server would not count it, so it isn't shown, and no charge goes)
		if string.find(tostring(ch:GetAttribute("Status") or ""), "stun", 1, true) then
			hud:refuse("dodge")
			abilitySfx("notReady", "dodge")
			return
		end
		local where, left = anim.phase(ch)
		-- (none left, or the last one hardly over: kept if it is nearly back, else its button says no)
		local wait = if where == "strike" then 0 else Dash.wait()
		if wait > 0.004 then
			if wait <= KEEP then
				local due = os.clock() + wait + 0.03 -- (never at the server a hair before it counts)
				require(script.Parent.AttackBuffer).press({ action = "dodge", sure = true, solo = true, ready = function() return due - os.clock() end, fire = function() tryDodge(wanted) end })
			else
				hud:refuse("dodge")
				abilitySfx("notReady", "dodge")
			end
			return
		end
		local function go()
			local kind = Dash.try(wanted or "roll")
			if kind then
				if where == "wind" then
					anim.stringEvent("drop")
				end
				anim.stringEvent(if kind == "roll" then "roll" else "dash")
				Steer.stop()
				if dodgeFoe then
					Steer.face(ch, dodgeFoe, 0.46)
				end
			elseif Dash.wait() > 0 then
				hud:refuse("dodge")
				abilitySfx("notReady", "dodge")
			end
		end
		if where == "strike" then
			local due = os.clock() + left
			require(script.Parent.AttackBuffer).press({ action = "dodge", sure = true, solo = true, ready = function() return due - os.clock() end, fire = go })
		else
			require(script.Parent.AttackBuffer).clear()
			go()
		end
	end

	-- every control, whatever it was pressed with (the HUD's buttons, a key, a controller)
	local gameTapAt = 0
	hudAction = function(action: string, data: any?)
		local ch = player.Character
		local hunter = ch ~= nil and (ch:GetAttribute("Rank") or 0) > 0
		if action == "sprint" then
			-- (held: { on }; a toggle, from the key in toggle mode or the RUN button: { toggle })
			if type(data) == "table" and data.toggle then
				data = { on = not (ch and ch:GetAttribute("Sprinting") == true) }
			end
			Event:FireServer("sprint", data)
			return
		end
		if action == "shiftlock" then
			ShiftLock.toggle()
			return
		end
		if action == "menu" then
			local up = false
			if CombatInput.kind() == "pad" then
				pcall(function()
					up = (require(script.Parent:WaitForChild("Movement")) :: any).isFlying()
				end)
			end
			if up then
				return -- (that button is "up" while you fly)
			end
			menu.toggle()
			return
		end
		if action == "map" then
			menu.press("map")
			return
		end
		if action == "attack" or action == "heavy" or action == "skill" or action == "dash" or action == "dodge" then
			menu.acted()
		end
		-- (a key used three times needs no hint over the moves; the help key brings them all back)
		hud.did[action] = (hud.did[action] or 0) + 1 -- (what your hands know by now: UI/FirstTips)
		if action == "help" then
			hud:teach()
		elseif not (type(data) == "table" and data.on == false) then
			hud:used(action)
		end
		if action == "skill" then
			if type(data) == "table" and type(data.slot) == "string" then
				useAbility(data.slot)
			end
		elseif action == "skillUp" then
			-- (let go: only a held move minds)
			local h = HunterLive.hud
			if type(data) == "table" and h and h.againOn and h:againOn(data.slot, true) then
				Event:FireServer("skillUp", { slot = data.slot, aim = aimPoint() })
			end
		elseif action == "attack" or action == "heavy" then
			if not hunter and ch and (dungeon == nil) then
				nudge("civilian", "You haven't awakened, so you can't fight. Keep away from monsters: Hunters and the police deal with them.")
			end
			if hunter then
				-- struck in mid-air, high enough: a plunge (down hard, the blow lands with you)
				local hum = ch and ch:FindFirstChildOfClass("Humanoid")
				local hrp = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
				local anim=require(script.Parent.PlayerAnim) :: any
				local up=(anim.stringState() or {air=-1}).air>os.clock() -- (strings: a foe hangs there: an air blow, not a plunge)
				if action == "attack" and not up and hum and hrp and hum.FloorMaterial == Enum.Material.Air and os.clock() - (plungeAt or 0) > 1.2 then
					local params = RaycastParams.new()
					params.FilterType = Enum.RaycastFilterType.Exclude
					params.FilterDescendantsInstances = { ch }
					local below = workspace:Raycast(hrp.Position, Vector3.new(0, -60, 0), params)
					if not below or hrp.Position.Y - below.Position.Y > 6 then
						plungeAt = os.clock()
						local v = hrp.AssemblyLinearVelocity
						hrp.AssemblyLinearVelocity = Vector3.new(v.X * 0.25, -95, v.Z * 0.25)
						PlayerCamera.kick("plunge")
						Event:FireServer("attack", { air = true, aim = aimPoint() })
						return
					end
				end
                -- (quick anims) the swing starts now, on this client, with the press: the
                -- server's answer is the same blow, never waited for (client/PlayerAnim)
                -- (feel) pressed while the last blow is still being made: kept, and off the moment
                -- it is over (client/AttackBuffer)
                local heavy=action=="heavy"
                -- (strings) in its window a press waits its turn; before the last blow has landed it
                -- was too soon, and two of those together are mashing: Hunter/ComboStrings
                local how,mash=anim.pressed(heavy)
                if mash then StringsHud.mash() end
                require(script.Parent.AttackBuffer).press({
                    action=action,sure=how~="early",mash=mash,
                    ready=function() return if anim.held(player.Character) then 1 else anim.readyIn(player.Character,heavy) end,
                    fire=function()
                        local body=player.Character
                        if not body then return end
                        local Str=anim.strings()
                        local flail=not heavy and Str~=nil and Str.mashing(anim.stringState(),os.clock())
                        local ok,_,node,move=pcall(anim.predictSwing,body,heavy,{flail=flail,heavy=heavy})
                        local aim=aimPoint()
                        if ok and move then
                            local okS,to=pcall(Steer.blow,body,move,aim,{heavy=heavy or not move.light,locked=if target and target.locked then target.model else nil})
                            if okS and to then aim=to end
                            if move.slam then plungeAt=os.clock() PlayerCamera.kick("plunge") end
                            pcall(StringsHud.blow,node,body:GetAttribute("WeaponFamily"),Str.options(anim.stringState(),body:GetAttribute("WeaponFamily"),os.clock()),move.wait+Str.GAP,(move.last or move.hit)-Str.LEAD)
                        end
                        Event:FireServer(action,{aim=aim,node=if ok then node else nil})
                    end,
                })
			end
		elseif action == "dodge" then
			tryDodge("roll")
		elseif action == "dash" then
			tryDodge("dash")
		elseif action == "block" then
			-- (a guard that is up always comes down; only a Hunter raises one)
			local on = type(data) == "table" and data.on == true
			if hunter or not on then
				if on then
					-- (a guard takes over from a blow that has already landed)
					pcall(function()
						require(script.Parent.AttackBuffer).clear()
						local anim = require(script.Parent.PlayerAnim) :: any
						if anim.phase(player.Character) == "wind" then
							anim.stringEvent("drop")
						end
						anim.cancel(player.Character)
						Steer.stop()
					end)
				end
				Event:FireServer("block", { on = on })
			end
		elseif action == "potion" then
			Event:FireServer("potion")
		elseif action == "gameTap" then
			-- (a boss moment's PUSH: the server counts it, a few a second at most, so taps faster
			-- than it counts aren't sent)
			local t = os.clock()
			if t - (gameTapAt or 0) >= 1 / 12 then
				gameTapAt = t
				Event:FireServer("bossGame")
			end
		elseif action == "lock" then
			toggleLock()
		elseif action == "leave" then
			Event:FireServer("leaveDungeon")
		elseif action == "thank" then
			Event:FireServer("thank")
		elseif action == "giveUp" then
			Event:FireServer("giveUp") -- (down, and you won't wait: server/HunterLive/Downed settle)
		elseif action == "next" then
			-- (NEXT GATE on the results: server/HunterLive/Dungeon goOn)
			Event:FireServer("nextGate", { stay = data and data.stay or nil, join = data and data.join or nil, way = data and data.way or nil })
		elseif action == "respond" then
			if nearest then
				local res = call("hwRespond", { id = nearest.id })
				if res and res.ok == false and res.error then
					toast(res.error, C.crimsonHi)
				end
			end
		elseif action == "form" then
			local form = (require(script.Parent:WaitForChild("Movement")) :: any).form
			if form then
				form()
			end
		elseif action == "raise" then
			(require(script.Parent.Raised) :: any).raise() -- (a Gravecaller's key: what fell here gets up)
		elseif action == "host" then
			(require(script.Parent.Raised) :: any).toggle() -- (and this one calls the lineup, or sends it back)
		elseif action == "barrow" then
			if (require(script.Parent.Raised) :: any).mine() then
				(require(script.Parent.Raised) :: any).open()
			end
		elseif action == "heir" then
			(require(script.Parent.Heir) :: any).key(type(data) ~= "table" or data.on ~= false, aimPoint) -- (who THE SYSTEM chose)
		elseif action == "mount" then
			-- (the Mount key: on the best ride you own, or off it; Hunter/Rides)
			local res = call("hwMount")
			if res and res.shop then
				HunterLive.openStable()
			elseif res and (res.toast or res.error) then
				toast(res.toast or res.error, if res.ok then C.good else C.sub)
			end
		elseif action == "help" then
			-- (the key closes the page it opened)
			local Page = require(script.Parent.UI:WaitForChild("AllKeys")) :: any
			if Page.isOpen() then
				Page.close()
				return
			end
			local res = call("hwHelp")
			-- (its key, and nobody here needs you: every key on one page, but never over a fight)
			if type(data) == "table" and data.key and res and not res.ok and HunterLive.openKeys then
				local room = type(dungeon) == "table" and dungeon.room
				if not Notices.fighting() and not (type(room) == "table" and (tonumber(room.left) or 0) > 0) then
					HunterLive.openKeys()
				end
				return
			end
            if res and not res.ok and HunterLive.nearestGate then HunterLive.nearestGate() return end
			if res and (res.toast or res.error) then
				toast(res.toast or res.error, if res.ok then C.good else C.sub)
			end
		elseif action == "strings" then
			StringsHud.toggle(ch and ch:GetAttribute("WeaponFamily"))
		elseif action == "loadout" then
			if HunterLive.openLoadout then
				HunterLive.openLoadout()
			end
		elseif action == "progress" then
			if HunterLive.openProgress then
				HunterLive.openProgress()
			end
		elseif action == "bag" then
			if HunterLive.openBag then
				HunterLive.openBag()
			end
		elseif action == "life" or action == "back" then
			-- (the key brakes while you fly: client/Movement; the button always works)
			local flying = false
			pcall(function()
				flying = (require(script.Parent:WaitForChild("Movement")) :: any).isFlying() == true
			end)
			if not (flying and type(data) == "table" and data.key) then
				HunterLive.goLife()
			end
		end
	end

	-- MY LIFE: out of the city and back to the life's own screen, in one press. Never in the middle
	-- of a fight (one line says so), and from inside a Gate by its way out first.
	local goingLife = false
	-- out of a Gate, and on to your life by itself
	local function leaveThenLife()
		if goingLife then
			return
		end
		goingLife = true
		hudAction("leave")
		task.spawn(function()
			local t = 0
			while t < 10 do
				t += task.wait(0.1)
				local ch = player.Character
				local hum = ch and ch:FindFirstChildOfClass("Humanoid")
				if not HunterLive.walking or (dungeon == nil and hum and hum.Health > 0 and ch:GetAttribute("Dungeon") == nil) then
					break
				end
			end
			goingLife = false
			if t < 10 and HunterLive.walking then
				HunterLive.goLife()
			elseif t >= 10 and dungeon and not dungeon.exitLocked then
				-- (never a press without an answer)
				Notices.answer("Couldn't leave just now. Press it again.", "warning")
			end
		end)
	end
	local function exitGateFirst(d: any)
		if gui:FindFirstChild("ExitGate") then
			gui.ExitGate:Destroy()
			return
		end
		if d.kind ~= "duel" and (d.state == "won" or d.state == "lost" or d.state == "fled") then
			leaveThenLife() -- (it's over: nothing to ask)
			return
		elseif d.kind == "duel" then
			Notices.answer("Finish the duel first.", "warning")
			return
		elseif d.exitLocked then
			Notices.answer(if d.state == "won" then "There is no way out here any more." else "The way out is shut until the fight here is over.", "warning")
			return
		end
		local w
		w = GuiKit.window({ parent = gui, name = "ExitGate", title = "You're inside a Gate", fit = true, zIndex = 130 })
		GuiKit.note(w.body, "Going back to your life means leaving this Gate now. The others can go on without you.", 1)
		GuiKit.button({ text = "LEAVE, AND BACK TO MY LIFE", style = "primary", size = UDim2.new(1, 0, 0, 48), order = 2, zIndex = w.body.ZIndex + 1, parent = w.body, onClick = function()
			w.close()
			leaveThenLife()
		end })
	end
	function HunterLive.goLife()
		if not HunterLive.walking or goingLife then
			return
		end
		-- (a scene has the camera: wait for its end, then go)
		if Cinematics.active() or Cinematics.returning() then
			goingLife = true
			task.spawn(function()
				local t = 0
				while (Cinematics.active() or Cinematics.returning()) and t < 30 do
					t += task.wait(0.1)
				end
				goingLife = false
				if t < 30 then
					HunterLive.goLife()
				end
			end)
			return
		end
		local ch = player.Character
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		if dungeon and ch and ch:GetAttribute("Dungeon") ~= nil then
			exitGateFirst(dungeon)
			return
		end
		if hum and hum.Health <= 0 then
			-- (the press is kept: a fall that ends the walk takes you home anyway, and one you wake
			-- from in the city, at the clinic, goes home as soon as you're up)
			Notices.answer("You've fallen. You go home once you're up.", "warning")
			goingLife = true
			task.spawn(function()
				local t = 0
				while HunterLive.walking and t < 30 do
					local now = player.Character
					local up = now and now:FindFirstChildOfClass("Humanoid")
					if up and up.Health > 0 then
						break
					end
					t += task.wait(0.2)
				end
				goingLife = false
				if HunterLive.walking and t < 30 then
					task.wait(0.4)
					HunterLive.goLife()
				end
			end)
			return
		end
		local left = math.ceil((tonumber(ch and ch:GetAttribute("CombatUntil")) or 0) - Workspace:GetServerTimeNow())
		if left > 0 then
			Notices.answer(string.format("In combat. Get clear for %d s, then you can go.", left), "warning")
			return
		end
		goingLife = true
		local res = call("hwWalk", { on = false })
		goingLife = false
		if not res or res.ok == false then
			Notices.answer((res and res.error) or "Can't leave right now. Try again.", "warning")
		end
	end
	Event.OnClientEvent:Connect(function(d)
		if type(d) == "table" and d.goLife then
			HunterLive.goLife()
		end
	end)

	-- ── the loadout panel: pick any unlocked move for each slot; search, and filter by group ──
	-- (the look is the other two class pages': its own place at the head, the moves you use as cards,
	-- every move with its mark in its element's colour)
	local panel = make("Frame", { Name = "Loadout", Visible = false, AnchorPoint = Vector2.new(0.5, 0.5), Position = GuiKit.MIDDLE, Size = UDim2.new(1, -16, 1, -116), BackgroundColor3 = C.panel, BorderSizePixel = 0, Active = true, ZIndex = 20 }, gui)
	make("UISizeConstraint", { MaxSize = Vector2.new(860, 700) }, panel)
	make("UICorner", { CornerRadius = Theme.round(12) }, panel)
	GuiKit.pane(panel)
	local movesHead: any = nil -- (its picture is built the first time you look)
	make("TextLabel", { Name = "Title", Position = UDim2.fromOffset(18, 12), Size = UDim2.new(1, -80, 0, 32), BackgroundTransparency = 1, Text = "Your moves", TextColor3 = C.text, FontFace = F.title, TextSize = 28, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 25 }, panel)
	local subtitle = make("TextLabel", { Name = "Sub", Position = UDim2.fromOffset(18, 45), Size = UDim2.new(1, -36, 0, 18), BackgroundTransparency = 1, Text = "", TextColor3 = C.sub, FontFace = F.uiMedium, TextSize = 13, TextTruncate = Enum.TextTruncate.AtEnd, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 25 }, panel)
	GuiKit.closeButton(panel, function()
		panel.Visible = false
	end, 26).Position = UDim2.new(1, -10, 0, 12)
	-- the five slots, as tabs
	local tabs = make("Frame", { Name = "Slots", Position = UDim2.fromOffset(14, 74), Size = UDim2.new(1, -28, 0, 72), BackgroundTransparency = 1, ZIndex = 25 }, panel)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, tabs)
	-- a search box and the group chips
	local thumb = if GuiKit.thumb() == 44 then 10 else 0 -- (a thumb's ten pixels more)
	local search = make("TextBox", { Name = "Search", Position = UDim2.fromOffset(14, 156), Size = UDim2.new(0.34, -14, 0, 34 + thumb), BackgroundColor3 = C.panelLo, Text = "", PlaceholderText = "Search moves...", PlaceholderColor3 = C.faint, TextColor3 = C.text, FontFace = F.uiMedium, TextSize = 13, ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 21 }, panel)
	make("UICorner", { CornerRadius = Theme.round(5) }, search)
	make("UIPadding", { PaddingLeft = UDim.new(0, 8) }, search)
	local chips = make("ScrollingFrame", { Position = UDim2.new(0.34, 8, 0, 156), Size = UDim2.new(0.66, -22, 0, 34 + thumb), BorderSizePixel = 0, BackgroundTransparency = 1, ScrollBarThickness = 0, ScrollingDirection = Enum.ScrollingDirection.X, AutomaticCanvasSize = Enum.AutomaticSize.X, CanvasSize = UDim2.new(), ZIndex = 21 }, panel)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, chips)
	local list = make("ScrollingFrame", { Name = "Moves", Position = UDim2.fromOffset(14, 200 + thumb), Size = UDim2.new(1, -28, 1, -254 - thumb), BorderSizePixel = 0, BackgroundTransparency = 1, ScrollBarImageColor3 = C.strokeHi, ScrollBarThickness = 4, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ZIndex = 21 }, panel)
	make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	make("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 1), PaddingRight = UDim.new(0, 10) }, list)
	local bestBtn = GuiKit.button({ name = "Best", text = "Use the best for this slot", plain = true, style = "secondary", textSize = 14, anchor = Vector2.new(0, 1), position = UDim2.new(0, 14, 1, if GuiKit.thumb() == 44 then -6 else -10), size = UDim2.fromOffset(210, if GuiKit.thumb() == 44 then 44 else 36), zIndex = 22, onClick = function() end })
	bestBtn.Parent = panel
	local footer = make("TextLabel", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -10), Size = UDim2.new(1, -250, 0, 36), BackgroundTransparency = 1, Text = "", TextColor3 = C.faint, FontFace = F.uiMedium, TextSize = 12, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 21 }, panel)

	Layers.toggle(panel, { shade = C.shade, see = 0.34 })
	local pickSlot, pickGroup = "Q", "all"
	local tabUi: { [string]: any } = {}
	local chipUi: { [string]: any } = {}
	local rebuild: () -> ()
	-- (a phone has no Q: there the five places go by their names, as the lines that open them say)
	local keyed = true
	pcall(function()
		local input = game:GetService("UserInputService")
		keyed = input.KeyboardEnabled or not input.TouchEnabled
	end)
	for i, slot in Abilities.SLOTS do
		local t = make("TextButton", { Name = "Slot_" .. slot, LayoutOrder = i, Size = UDim2.new(0.2, -7, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ClipsDescendants = true, Text = "", AutoButtonColor = false, ZIndex = 25 }, tabs)
		make("UICorner", { CornerRadius = Theme.round(8) }, t)
		local light = make("UIGradient", { Rotation = 90, Color = ColorSequence.new(C.panelHi, C.panelHi) }, t)
		local st = make("UIStroke", { Color = C.stroke, Thickness = 1 }, t)
		local mark = make("Frame", { Name = "Mark", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -7, 0, 7), Size = UDim2.fromOffset(26, 26), BackgroundTransparency = 1, ZIndex = 26 }, t)
		local top = make("TextLabel", { Name = "Key", Position = UDim2.fromOffset(9, 5), Size = UDim2.new(1, -40, 0, 28), BackgroundTransparency = 1, Text = if keyed then slot else string.upper(Abilities.SLOT_INFO[slot].name), TextColor3 = C.text, FontFace = F.title, TextSize = 22, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 26 }, t)
		local cur = make("TextLabel", { Name = "Now", Position = UDim2.fromOffset(9, 34), Size = UDim2.new(1, -14, 0, 32), BackgroundTransparency = 1, Text = "", TextColor3 = C.sub, FontFace = F.uiBold, TextSize = 12, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 26 }, t)
		if not keyed then
			mark.Visible = false
			top.FontFace, top.TextSize, top.Position, top.Size = F.display, 12, UDim2.fromOffset(6, 6), UDim2.new(1, -8, 0, 15)
			cur.Position, cur.Size = UDim2.fromOffset(6, 23), UDim2.new(1, -8, 1, -26)
		end
		require(script.Parent.UI.Motion).attach(t)
		t.Activated:Connect(function()
			pickSlot = slot
			rebuild()
		end)
		tabUi[slot] = { button = t, stroke = st, top = top, cur = cur, light = light, mark = mark }
	end
	local function chip(id: string, text: string, order: number)
		local c = make("TextButton", { LayoutOrder = order, Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = C.panelHi, BorderSizePixel = 0, Text = text, TextColor3 = C.sub, FontFace = F.uiBold, TextSize = 13, ZIndex = 22 }, chips)
		make("UICorner", { CornerRadius = Theme.round(8) }, c)
		make("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, c)
		c.Activated:Connect(function()
			pickGroup = id
			rebuild()
		end)
		chipUi[id] = c
	end
	local function refreshChips()
		for _, c in chipUi do
			c:Destroy()
		end
		table.clear(chipUi)
		chip("all", "All", 0)
		chip("unlocked", "Unlocked", 1)
		-- only the groups this class can reach
		local seen = {}
		for _, id in barState.unlocked or {} do
			local ab = Abilities.byId[id]
			if ab then
				seen[ab.group] = true
			end
		end
		for id in barState.locked or {} do
			local ab = Abilities.byId[id]
			if ab then
				seen[ab.group] = true
			end
		end
		for i, g in Abilities.groups() do
			if seen[g.id] then
				chip(g.id, g.name, 1 + i)
			end
		end
		if not chipUi[pickGroup] then
			pickGroup = "all"
		end
	end
	local function equip(slot: string, id: string?)
		local res = call("hwSkillBar", { slot = slot, id = id })
		if res and res.ok and res.bar then
			HunterLive.onBar({ bar = res.bar })
		elseif res and res.error then
			toast(res.error, C.crimsonHi)
		end
	end
	local function statLine(ab: any): string
        local parts={string.format("%d MP",Abilities.mpCost(ab,nil,manaSeen.max)),string.format("%.1fs wait",ab.cd)}
        if (ab.mult or 0)>0 then table.insert(parts,string.format("%.2fx%s",ab.mult,if ab.tick then " / tick" else " power")) end
        if ab.range then table.insert(parts,string.format("%g m",ab.range)) end
        if ab.radius then table.insert(parts,string.format("%g radius",ab.radius)) end
        if ab.buff and ab.buff.speed then table.insert(parts,string.format("+%d%% speed",math.round((ab.buff.speed-1)*100))) end
		if ab.heal then
			table.insert(parts, string.format("heals %d%%", math.floor(ab.heal * 100 + 0.5)))
		end
		if ab.guard then
			table.insert(parts, string.format("-%d%% damage", math.floor((1 - ab.guard) * 100 + 0.5)))
		end
		return table.concat(parts, " · ")
	end
	rebuild = function()
		for _, c in list:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		local cls = barState.class
		local rankLetter = ({ "E", "D", "C", "B", "A", "S" })[barState.rank or 0] or "?"
		subtitle.Text = if cls
			then string.format(if GuiKit.sizeOf(subtitle).X < 430 then "%s-rank %s. %d moves, %d to learn." else "%s-rank %s. %d moves, %d to learn. Pick a key, then its move.", rankLetter, (Theme.classes[string.lower(cls)] or {}).name or cls, #(barState.unlocked or {}), (function()
				local n = 0
				for _ in barState.locked or {} do
					n += 1
				end
				return n
			end)())
			else "Only awakened Hunters have moves."
		for slot, t in tabUi do
			local ab = barState.slots and barState.slots[slot] and Abilities.byId[barState.slots[slot]]
			local on = slot == pickSlot
			local col = if ab then elColor(ab.element, "core") else C.faint
			-- (a place that isn't open yet says what opens it)
			local opens = not ab and barState.opens and barState.opens[slot]
			-- (a phone's place is five letters wide: the two words the fight's own button has. The line under says it whole)
			local at = opens and string.gsub(string.lower(opens), "gate", "Gate")
			t.cur.Text = if ab then ab.name elseif not opens then "Empty" elseif not keyed then string.upper(string.sub(at, 1, 1)) .. string.sub(at, 2) elseif opens == "NEXT GATE" then "Opens in your next Gate" else "Opens at " .. at
			t.cur.TextColor3 = if on then C.text else C.sub
			t.stroke.Color = if on then col:Lerp(C.text, 0.2) else C.strokeHi
			t.stroke.Transparency = if on then 0.1 else 0.84
			t.light.Color = ColorSequence.new(C.panelHi:Lerp(col, if on then 0.16 else 0.02), C.panelHi:Lerp(col, if on then 0.42 else 0.12))
			local key = tostring(ab and ab.id)
			if t.of ~= key then
				t.of = key
				t.mark:ClearAllChildren()
				if ab then
					local m = require(script.Parent.UI.MoveIcon).make(ab.shape, 24, col:Lerp(C.text, 0.35), ab.kind)
					m.Parent = t.mark
					GuiKit.raise(m, 26)
				end
			end
		end
		for id, c in chipUi do
			c.BackgroundColor3 = if id == pickGroup then C.panelHi:Lerp(C.strokeHi, 0.24) else C.panelLo
			c.TextColor3 = if id == pickGroup then C.text else C.sub
		end
		local q = string.lower(search.Text or "")
		local rows = {}
		local function consider(id: string, unlocked: boolean, why: string?)
			local ab = Abilities.byId[id]
			if not ab or ab.slot ~= pickSlot then
				return
			end
			if pickGroup == "unlocked" and not unlocked then
				return
			end
			if pickGroup ~= "all" and pickGroup ~= "unlocked" and ab.group ~= pickGroup then
				return
			end
			if q ~= "" then
				local el = Abilities.ELEMENTS[ab.element]
				local hay = string.lower(ab.name .. " " .. (ab.about or ab.desc) .. " " .. ab.group .. " " .. ab.shape .. " " .. (if el then el.name else ""))
				if not string.find(hay, q, 1, true) then
					return
				end
			end
			table.insert(rows, { ab = ab, unlocked = unlocked, why = why })
		end
		for _, id in barState.unlocked or {} do
			consider(id, true, nil)
		end
		for id, why in barState.locked or {} do
			consider(id, false, why)
		end
		table.sort(rows, function(a, b)
			if a.unlocked ~= b.unlocked then
				return a.unlocked
			end
			if a.ab.tier ~= b.ab.tier then
				return a.ab.tier > b.ab.tier
			end
			return a.ab.name < b.ab.name
		end)
        footer.Text=string.format("%d moves for %s. Compare power, reach and MP.",#rows,if keyed then pickSlot else Abilities.SLOT_INFO[pickSlot].name)
		local shut = barState.opens and barState.opens[pickSlot]
		if shut then
			footer.Text = if keyed then Abilities.opensLine(pickSlot, shut) else (string.gsub(Abilities.opensLine(pickSlot, shut), " %(%u%)", ""))
		end
		-- (never a blank list: on its way, didn't come, or nothing fits)
		if #rows == 0 then
			local any = next(barState.unlocked or {}) ~= nil or next(barState.locked or {}) ~= nil
			if any then
				GuiKit.empty(list, if q ~= "" then "No move is called that." else if keyed then "No moves of this kind for " .. pickSlot .. "." else "No moves of this kind here.", 1, { "Show every move", function()
					pickGroup = "all"
					search.Text = ""
					rebuild()
				end })
			elseif barState.asked == "failed" then
				GuiKit.failed(list, 1, nil, function()
					panel.Visible = false
					HunterLive.openLoadout()
				end)
			elseif barState.asked then
				GuiKit.empty(list, "Your moves go here. You get the first when you awaken.", 1, nil, "moves")
			else
				GuiKit.note(list, "Loading...", 1)
			end
		end
		for i, r in rows do
			if i > 80 then
				break
			end
			local ab = r.ab
			local equipped = barState.slots and barState.slots[pickSlot] == ab.id
			local col = elColor(ab.element, "core")
			require(script.Parent.UI.MoveRow).new({
				parent = list, ab = ab, col = col, unlocked = r.unlocked, equipped = equipped, slot = if keyed then pickSlot else nil, why = r.why, order = i,
				letter = Abilities.TIER_LETTER[ab.tier], numbers = statLine(effMove(ab.id) or ab),
				onUse = function()
					if not equipped then
						equip(pickSlot, ab.id)
					end
				end,
			})
		end
	end
	search:GetPropertyChangedSignal("Text"):Connect(function()
		if panel.Visible then
			rebuild()
		end
	end)
	bestBtn.Activated:Connect(function()
		equip(pickSlot, nil)
	end)
	local function openLoadout()
		if panel.Visible then
			panel.Visible = false
			return
		end
		-- (up at once with the moves you had; then as the server has them)
		refreshChips()
		if not movesHead then
			movesHead = GuiKit.hero({ parent = panel, scene = "hunter_training", seed = 9, color = C.accent, height = 156, zIndex = 21, clear = 0.62 })
		end
		panel.Visible = true
		rebuild()
		local res = call("hwSkillBar")
		barState = if res and res.bar then res.bar else barState
		barState.asked = if res and res.bar then "here" else "failed"
		if panel.Visible then
			refreshChips()
			rebuild()
		end
	end
	HunterLive.openLoadout = openLoadout

	-- what the server says: the bar, a cooldown it started, mana, a cast it refused
	function HunterLive.onBar(d: any)
		if type(d.bar) == "table" then
			barState = d.bar
			barState.slots = barState.slots or {}
			hud:setBar({ slots = barSlots(), opens = barState.opens })
			if panel.Visible then
				refreshChips()
				rebuild()
			end
		end
		if type(d.cooldown) == "table" and type(d.cooldown.slot) == "string" then
			local left = tonumber(d.cooldown.left) or 0
			readyAt[d.cooldown.slot] = os.clock() + left
			hud:setCooldown(d.cooldown.slot, left, math.max(0.1, left))
			if left > 0 then
				SlotOpen.used(d.cooldown.slot) -- (its NEW comes off: it was pressed)
			end
			abilitySfx("cooldown", d.cooldown.slot, left) -- (sfx) its ready blip when it's over
		end
		if type(d.mana) == "table" then
			seeMana(d.mana.cur, d.mana.max, d.mana.regen)
		end
		if type(d.mp) == "table" and type(d.mp.n) == "number" and hud.gainMp and not HunterLive.newHunter() then
			hud:gainMp(d.mp.n, d.mp.why, d.mp.low)
		end
		if type(d.noMana) == "table" then
			local slot = d.noMana.slot
			if type(slot) == "string" then
				readyAt[slot] = 0
				hud:setCooldown(slot, 0, 1)
			end
			seeMana(d.noMana.have, nil, nil)
			abilitySfx("noMana", slot) -- (sfx)
		end
	end

	-- ── THE LONG GAME: the panel (client/UI/ProgressionPanel), and what the server says ──
	local ProgressionPanel = require(script.Parent:WaitForChild("UI"):WaitForChild("ProgressionPanel"))
	local progDock: any = nil
	local GOLD = Theme.tint.gold
	local function paintProgDock()
		if progDock and type(prog) == "table" and prog.level then
			progDock.sub = string.format("Hunter Level %d. Skill tree, moves", prog.level)
		end
	end
	-- (the record changed: the moves on the bar are recosted and renamed)
	local function seeRecord(v: any)
		if type(v) == "table" then
			prog = v
			progChanged()
			hud:setBar({ slots = barSlots(), opens = barState.opens })
			paintProgDock()
		end
	end
	local function openProgress()
		if ProgressionPanel.isOpen() then
			ProgressionPanel.close()
			return
		end
		panel.Visible = false
		ProgressionPanel.open(gui, { call = call, toast = toast, input = CombatInput.kind(), onView = seeRecord, choose = HunterLive.chooseNext })
		HunterLive.chooseNext = nil
	end
	HunterLive.openProgress = openProgress
	-- what the one queue draws with, in the city (client/Notices): the fight's line, the small line
	-- for a press that did nothing, and the results plate for what you found
	Notices.line = function(m: any)
		if HunterLive.walking then
			hud:moment(m)
		end
	end
	Notices.note = function(text: string, tone: string?): boolean
		return hud:tell(text, tone)
	end
	hud.onUnseen = Notices.answer -- (a menu opened over it: the same answer as a card)
	Notices.sink = function(bag: any): boolean
		return hud:found(bag, Notices.words(bag))
	end
	local ceilingSaid = false -- (the level ceiling, said once)
	-- (what is worth a word in the summary; a monster's few XP isn't)
	local WHY = { gate = true, boss = true, fled = true, lost = true, held = true, watch = true, respond = true, help = true, cache = true, crystal = true, practice = true }
	function HunterLive.onProg(msg: any)
		if type(msg.view) == "table" then
			seeRecord(msg.view)
		elseif type(prog) == "table" then
			for _, k in { "level", "xp", "into", "need", "available", "shards" } do
				if msg[k] ~= nil then
					prog[k] = msg[k]
				end
			end
			prog.state = prog.state or {}
			prog.state.xp = msg.xp or prog.state.xp
			if type(msg.mastery) == "table" and type(msg.mastery.id) == "string" then
				prog.state.mastery = prog.state.mastery or {}
				prog.state.mastery[msg.mastery.id] = msg.mastery.pts
			end
			if type(msg.titles) == "table" then
				prog.state.titles = prog.state.titles or {}
				for _, id in msg.titles do
					prog.state.titles[id] = prog.state.titles[id] or 1
				end
				if msg.title then
					prog.state.title = msg.title
				end
			end
			if (type(msg.mastery) == "table" and msg.mastery.up) or msg.titles then
				progChanged()
				hud:setBar({ slots = barSlots(), opens = barState.opens })
			end
			paintProgDock()
		end
		if ProgressionPanel.isOpen() then
			ProgressionPanel.apply(msg)
		end
		local P = if okProgression then Progression else nil
		-- a bounty off the Association's board, paid
		if type(msg.bounty) == "table" then
			Notices.gain({ money = tonumber(msg.bounty.money), shards = tonumber(msg.bounty.shards), text = "Bounty: " .. tostring(msg.bounty.name or "") })
		end
		if type(prog) == "table" and type(msg.bounties) == "table" then
			prog.bounties = msg.bounties
		end
		if msg.levelUp then
			-- (said once, with whatever else the fight brought: client/Notices)
			-- (what a level put on you or did to your weapon is shown, not only said: Hunter/Milestones GEAR)
			local Miles = require(Hunter:WaitForChild("Milestones"))
			local g = Miles.GEAR[msg.levelUp]
			local mine = if g and (g.star or g.class or g.grow) and HunterLive.myLife then HunterLive.myLife() else nil
			Notices.gain({ level = msg.levelUp, points = msg.available or 1, text = if type(msg.brought) == "table" then msg.brought[1] else nil, picture = if g then Miles.wearFor(g, mine and mine.class) or (mine and not g.class and mine.weapon) or nil else nil })
		end
		for _, id in (type(msg.titles) == "table" and msg.titles) or {} do
			local t = P and P.titleById[id]
			if t then
				Notices.send({ level = "important", tone = "good", key = "title|" .. tostring(id), title = "TITLE: " .. string.upper(t.name), text = t.how .. " " .. t.desc, color = C.money, icon = "misc.star", sound = "unlock" })
			end
		end
		local mm = msg.mastery
		if type(mm) == "table" and mm.up and type(mm.id) == "string" then
			local ab = Abilities.byId[mm.id]
			if ab and mm.awakened then
				Notices.send({ level = "important", tone = "good", key = "awake|" .. mm.id, title = string.upper(tostring(mm.name or ab.name)), text = ab.name .. " has awakened: a new mode, far stronger.", color = elColor(ab.element, "core", true), icon = "misc.star" })
			elseif ab then
				Notices.gain({ text = string.format("%s: mastery %s", ab.name, ({ "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X" })[mm.rank] or tostring(mm.rank)) })
			end
		end
		-- (past the life's rank's level ceiling only a tenth of the XP counts: said once a walk)
		if type(msg.ceiling) == "number" and not ceilingSaid then
			ceilingSaid = true
			toast(string.format("Past your rank's ceiling (Level %d): XP counts a tenth. A higher rank lifts it.", msg.ceiling), { level = "warning", key = "xpceiling", notice = "important" })
		end
		if (msg.gain or 0) >= 40 and WHY[msg.why] then
			Notices.gain({ xp = msg.gain })
		end
	end

	-- ── the fight's own messages: the dungeon you're in, and what happens in it ──
	-- (server/HunterLive/init.luau and Dungeon.luau say what each carries)
	local lastPhase = { id = nil :: any, phase = 0, at = 0 }
	local lastClear = 0
	local K = CombatHud.COLORS
	local function mine(d: any): boolean
		return d.player == player.UserId
	end
	-- (every client hears of every blow in the city: one too far off to see isn't drawn)
	local function near(at: any, reach: number?): boolean
		local cam = Workspace.CurrentCamera
		local ch = player.Character
		local hrp = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		local from = if hrp then hrp.Position elseif cam then cam.CFrame.Position else nil
		if not from or type(at) ~= "table" then
			return from == nil
		end
		return (v3(at) - from).Magnitude < (reach or 220)
	end
	local COMBAT_FX: { [string]: (any) -> () } = {}
	-- a line spoken in a story Gate (server/HunterLive/Dungeon: fx "story" { who, line, tone })
	function COMBAT_FX.story(d: any)
		-- (plate: said by the HUD's own plate while it is up. UI/CombatHud paintDown)
		-- (ends: the results plate says it itself, on NEXT GATE)
		if hud and hud.say and not (d.plate and dungeon) and not (d.ends and hud.nextGate and hud.s.summary) then
			hud:say(d)
			-- (a hall made for one of your moves says its key: the button itself lights up too. DungeonLesson)
			local slot = string.match(tostring(d.line), "{([ERTG])}")
			if slot then
				SlotOpen.show(hud, slot, 7, true)
			end
		end
	end
	-- an island's story: the sea round the relief boat, a ring thrown, black for the step ashore
	function COMBAT_FX.isle(d: any)
		local ok, Ride = pcall(function()
			return require(script.Parent:FindFirstChild("SaltwindRide") :: any)
		end)
		if ok then
			Ride.fx(d)
		end
	end
	-- the Hollow Steppe: its land goes up when you come, its wind, what runs in its grass
	function COMBAT_FX.steppe(d: any)
		(require(script.Parent:WaitForChild("SteppeWorld")) :: any).fx(d)
	end
	-- the dungeon under everything: its films, its gravity, its floor (docs/DUNGEON_BENEATH.md)
	function COMBAT_FX.beneath(d: any)
		HunterLive.beneath.on(d)
	end
	-- the Shattered Sky: its islands, its leaps, the whale
	function COMBAT_FX.shattered(d: any)
		local Sky = require(script.Parent:WaitForChild("SkyWorld")) :: any
		Sky.call = call
		Sky.fx(d)
	end
	-- a cutscene: { kind, at, look, title, sub, rank, red, hold, ... } (client/Cinematics)
	function COMBAT_FX.cine(d: any)
		-- (a Gate's way in and a boss are short and can't keep the camera: client/Cinematics.
		-- With cutscenes off, a line of words says the same.)
		local ok, started, why = pcall(Cinematics.play, d)
		if d.kind == "lastBlow" and hud.hush then
			hud:hush() -- (what was still being said about the fight: it's over)
		end
		if not ok then
			warn("[BitLeveling] cutscene: " .. tostring(started))
			pcall(Cinematics.abort)
		end
		if (not ok or (started == false and why == "off")) and (d.kind == "gateEnter" or d.kind == "bossIntro" or d.kind == "midBoss") then
			Notices.fight(if d.kind == "gateEnter" then { title = "In the Gate", sub = "Get ready: enemies are coming.", color = K.gold, rank = 2 } else { title = d.title or "Boss", sub = "Get ready to dodge!", color = K.danger, rank = 3 })
		end
	end
	-- (a Double Dungeon's room of three rules) its bell rings: { at }; a rule broken: { rule, at }
	function COMBAT_FX.bell(d: any)
		local at = typeof(d.at) == "table" and Vector3.new(d.at[1], d.at[2], d.at[3]) or nil
		if at then
			sound("bell.hit", at, 1.6)
			task.delay(0.9, function()
				sound("bell.chime", at, 1.3)
			end)
		end
		shake = math.max(shake, 0.15)
	end
	function COMBAT_FX.ruleBroken(d: any)
		local at = typeof(d.at) == "table" and Vector3.new(d.at[1], d.at[2], d.at[3]) or nil
		if at then
			sound("gate.red", at, 0.8)
		end
		shake = math.max(shake, 0.45)
	end
	-- a blow that is coming, marked on the floor: { id, shape, at, time, source, radius, inner,
	-- length, width, angle, dir }
	-- (a boss's own attack has a look of its own: client/BossRuleFx)
	local function ruleFx(what: string, d: any)
		local ok, err = pcall(function()
			local Own = require(script.Parent.BossRuleFx) :: any
			Own[what](CombatFx, d, sound)
		end)
		if not ok then
			warn("[HunterLive] a boss's own " .. what .. ": " .. tostring(err))
		end
	end
	function COMBAT_FX.telegraph(d: any)
		CombatWorld.telegraph(d)
		if d.motion and near(d.at, 220) then
			ruleFx("tell", d)
		end
	end
	-- a move it has learned glances off: { at, size }. And its last tenth is coming: { at, time, id, size }
	function COMBAT_FX.bossKnows(d: any)
		if near(d.at, 160) then
			ruleFx("knows", d)
		end
	end
	function COMBAT_FX.bossLast(d: any)
		if near(d.at, 220) then
			ruleFx("last", d)
			shake = math.max(shake, 0.4)
		end
	end
	function COMBAT_FX.overture(d)
        if not d.score or not d.at or not near(d.at,210) then return end
        local p=v3(d.at)
        local score=d.score
        local tint=Color3.fromHSV(score.hue,.66,1)
        Notices.fight({ rank = 3,title=score.title,sequence=score.script,hints=score.hints,color=tint,hold=score.speed+1.72})
        local right=if Workspace.CurrentCamera then Workspace.CurrentCamera.CFrame.RightVector else Vector3.xAxis
        local dance=require(script.Parent.BossDance)
        for i=1,3 do
            dance.seal(score.script:sub(i,i),p+Vector3.new(0,9,0)+right*((i-2)*4),right,1.45,tint,function(_,name,...)
                CombatFx[name](...)
            end,function(id,at) if i==1 then sound(id,at,.46) end end)
        end
    end
    local nextAccent=0
    local lastImpact=-1
    function COMBAT_FX.telegraphEnd(d: any)
        local own = d.motion ~= nil and (require(script.Parent.BossRuleFx) :: any).has(d.motion)
        d.own = own or nil
        CombatWorld.telegraphEnd(d)
        if not d.motion or not d.at or not near(d.at,220) then return end
        if own then
            ruleFx("land", d)
            return
        end
        local p=v3(d.at)+Vector3.new(0,.55,0)
        if d.score then
            local tint=Color3.fromHSV(d.score.hue,.72,1)
            local beat=d.beat or "B"
            if d.score.script and os.clock()>=nextAccent then
                local index=string.find(d.score.script,beat,1,true)
                if index and index<=3 and Workspace.CurrentCamera then
                    nextAccent=os.clock()+.17
                    local right=Workspace.CurrentCamera.CFrame.RightVector
                    require(script.Parent.BossDance).accent(d.score.script,index,p,right,math.clamp(d.radius or d.width or 6,4,10),tint,function(_,name,...)
                        CombatFx[name](...)
                    end)
                end
            end
            if d.shape=="cone" then
                local dir=v3(d.dir)
                local side=Vector3.new(-dir.Z,0,dir.X)
                for i=-2,2 do
                    local a=math.rad(d.angle*i/4)
                    local edge=p+(dir*math.cos(a)+side*math.sin(a))*d.radius
                    if beat=="F" or beat=="N" then
                        CombatFx.streak(p+Vector3.new(0,3,0),edge,tint,.84,.28)
                        CombatFx.sparks(edge,tint,3)
                    elseif beat=="J" or beat=="D" then
                        CombatFx.streak(edge+Vector3.new(0,6,0),p,tint,.46,.2)
                    else
                        CombatFx.streak(p,edge,tint,.32,.18)
                        CombatFx.streak(edge,edge+Vector3.new(0,3,0),tint,.26,.24)
                    end
                end
            elseif d.dir and d.length then
                local edge=p+v3(d.dir)*d.length
                if beat=="Z" or beat=="Y" then
                    CombatFx.bolt(p,edge,{color=tint,width=.55,life=.34,jitter=.042})
                elseif beat=="G" or beat=="W" or beat=="C" then
                    for j=1,6 do CombatFx.shards(p:Lerp(edge,j/7),3,tint,3) end
                elseif beat=="H" or beat=="X" then
                    CombatFx.streak(p+Vector3.new(0,8,0),edge,tint,1.12,.33)
                else
                    CombatFx.streak(p,edge,tint,1.18,.26)
                    CombatFx.sparks(edge,tint,7)
                end
                CombatFx.streak(p,edge,Color3.new(1,1,1),.2,.14)
            else
                CombatFx.shockRing(p,tint,d.radius,{r0=d.inner or .4,dur=.23,width=.47})
                if beat=="M" or beat=="T" then
                    CombatFx.bolt(p+Vector3.new(0,22,0),p,{color=tint,width=.38,life=.28})
                elseif beat=="U" or beat=="K" then
                    CombatFx.streak(p,p+Vector3.new(0,9,0),tint,1.4,.35)
                elseif not d.inner then CombatFx.shards(p,d.score.rays,tint,5)
                else
                    for j=1,8 do
                        local a=j*math.pi/4
                        local rim=p+Vector3.new(math.sin(a),0,math.cos(a))*d.radius
                        CombatFx.streak(rim,rim+Vector3.new(0,if beat=="Q" then 5 else 2,0),tint,.26,.23)
                    end
                end
            end
        elseif d.motion=="eclipse" then
            local shade=Color3.fromRGB(180,146,255)
            CombatFx.shockRing(p,shade,d.radius,{r0=d.inner or .7,dur=.21,width=.42,thick=.12})
            sound("gate.red",p,.58)
        elseif d.dir and d.length then
            local edge=p+v3(d.dir)*d.length
            local beam=d.motion=="prism"
            local tint=if beam then Color3.fromRGB(93,217,255) elseif d.motion=="talons" then Color3.fromRGB(253,115,122) else Color3.fromRGB(255,174,75)
            CombatFx.streak(p,edge,tint,if beam then 1.65 else .85,.19)
            CombatFx.streak(p,edge,Color3.new(1,1,1),.22,.14)
            for k=1,4 do
                local pt=p:Lerp(edge,k/5)
                if d.motion=="fault" then CombatFx.shards(pt,4,tint,4)
                else CombatFx.sparks(pt,tint,4) end
            end
            if os.clock()-lastImpact>.15 then
                lastImpact=os.clock()
                sound(if beam then "frost.shatter" elseif d.motion=="fault" then "earth.crack" else "heavy.hit",p,.63)
            end
        end
    end
    function COMBAT_FX.bossOpen(d)
        if d.at and near(d.at,160) and hud and not d.quiet then
            -- (press: a life's first boss stumbles, and one button is the answer. Longer: it is read for the first time)
            if type(d.press) == "string" then
                Notices.fight({ rank = 3,title="It stumbles!",sub=hud:keyed("Now! Press {" .. d.press .. "}!"),color=K.gold,hold=2.4})
            else
                Notices.fight({ rank = 2,title="Strike now!",sub="The boss takes extra damage.",color=K.gold,hold=1.1})
            end
        end
    end
    -- it changes phase: nothing reaches it while its scene runs (a light round its body, its bar dimmed)
	do
		-- (the Weigher's marks are ruled and numbered on top of the floor's own: client/MeasureLook)
		local plain = COMBAT_FX.telegraph
		function COMBAT_FX.telegraph(d: any)
			local ruled = d.own == "weigher" or d.own == "auditor" or HunterLive.measure.kings and HunterLive.measure.kings.mine(d)
			plain(d)
			if ruled then
				HunterLive.measure.mark(d)
			end
		end
	end
	do
		-- (THE SYSTEM's fight draws its own: client/Beneath/FightFx)
		local plain, ends = COMBAT_FX.telegraph, COMBAT_FX.telegraphEnd
		local function fight(): any
			return HunterLive.beneath and HunterLive.beneath.part and HunterLive.beneath.part("FightFx")
		end
		function COMBAT_FX.telegraph(d: any)
			local F = if d.own == "system" then fight() else nil
			if F then
				F.mark(d)
			else
				plain(d)
			end
		end
		function COMBAT_FX.telegraphEnd(d: any)
			local F = if d.id ~= nil then fight() else nil
			if F and F.mine(d.id) then
				F.land(d)
			else
				ends(d)
			end
		end
	end
	-- (the Monarch beside you strikes: client/KingsLook)
	function COMBAT_FX.kingBlow(d: any)
		if HunterLive.measure.kings then
			HunterLive.measure.kings.blow(d)
		end
	end
	-- (one of the four has come because somebody called it)
	function COMBAT_FX.kingCall(d: any)
		if HunterLive.measure.kings then
			HunterLive.measure.kings.call(d)
		end
	end
	-- (what the Auditor has written down of yours: client/LedgerLook)
	function COMBAT_FX.auditPage(d: any)
		if HunterLive.measure.ledger then
			HunterLive.measure.ledger.page(d)
		end
	end
	-- (the one that got away: something heavy, close by, before you see it; and the dust it leaves behind)
	function COMBAT_FX.gaCome(d: any)
		local at = v3(d.at)
		if not near(d.at, 260) then
			return
		end
		local own = { latchkey = "chain.clink", threecount = "heavy.hit", shears = "metal.clang", sayagain = "flier.flap", sevenlights = "bell.ring", raincoat = "water.bubble", nobody = "metal.clang", tumbledown = "plant.creak", nib = "goblin.stutter" }
		for i = 0, 2 do
			task.delay(i * 0.5, function()
				sound(own[d.id] or "heavy.hit", at, 0.9 + i * 0.15)
				CombatFx.safe("shake", 0.12 + i * 0.1)
			end)
		end
	end
	function COMBAT_FX.gaGone(d: any)
		if near(d.at, 200) then
			local at = v3(d.at)
			sound("wind.suck", at, 0.8)
			CombatFx.shockRing(Vector3.new(at.X, CombatFx.floorAt(at) + 0.12, at.Z), Color3.fromRGB(190, 200, 220), 13, { dur = 0.5, width = 0.3 })
		end
	end
    function COMBAT_FX.bossGuard(d)
        local secs = math.clamp(tonumber(d.time) or 0, 0, 6)
        if hud then
            hud:guardBoss(secs)
        end
        local boss = CombatFx.findModel("Boss")
        if boss and secs > 0 then
            CombatFx.safe("bossGuard", boss, secs)
        end
    end
    function COMBAT_FX.bossSummon(d)
        if d.at and near(d.at,210) then
            local at=v3(d.at) -- (its middle: the ring goes out over the floor, not round its belly)
            sound("gate.red",v3(d.at),.7)
            CombatFx.shockRing(Vector3.new(at.X,CombatFx.floorAt(at)+.12,at.Z),Color3.fromRGB(177,134,253),15,{dur=.49,width=.32})
        end
    end
	-- the moments with a sound of their own (client/HitSfx)
	local function hitMoment(name: string, at: Vector3, own: boolean)
		pcall(function()
			(require(script.Parent.HitSfx) :: any).moment(name, at, own)
		end)
	end
	-- how hard a blow landed: on a monster { at, amount, kind = "monster", crit }, on a player
	-- { at, amount, kind = "player", player, saved }
	function COMBAT_FX.dmg(d: any)
		if not near(d.at) then
			return
		end
		if d.kind == "player" then
			if d.saved then
				-- (the blow that would have ended it: a potion was drunk instead)
				CombatWorld.word(d.at, "SAVED", K.heal)
				return
			end
			if mine(d) then
				local ch = player.Character
				local hum = ch and ch:FindFirstChildOfClass("Humanoid")
				hud:hurt((tonumber(d.amount) or 0) / math.max(1, if hum then hum.MaxHealth else 100))
				menu.hit((tonumber(d.amount) or 0) / math.max(1, if hum then hum.MaxHealth else 100))
			end
		end
		CombatWorld.damage({ at = d.at, amount = d.amount, crit = d.crit, kind = d.kind, status = d.status, element = d.element, mine = if d.by then d.by == player.UserId else nil })
		-- (it slept, or had its nose in its food: server/HunterLive/PackMind. Once for a whole sweep of yours)
		if d.caught and d.by == player.UserId and os.clock() - (HunterLive.surprised or -9) > 0.4 then
			HunterLive.surprised = os.clock()
			CombatWorld.word(v3(d.at) + Vector3.new(0, 1.2, 0), "SURPRISE x2", K.gold)
			hitMoment("perfect", v3(d.at), true)
		end
		abilitySfx("dmg", d) -- (sfx) a move's blow on one more foe
	end
	-- a blow of yours that landed counts (the chain's own step is on the character: Combo)
	function COMBAT_FX.swing(d: any)
		if mine(d) then
			pcall(function()
				(require(script.Parent.PlayerAnim) :: any).word(player.Character, d)
				StringsHud.word(d)
			end)
		end
		if mine(d) and type(d.targets) == "table" and #d.targets > 0 then
			hud:hit(#d.targets)
			-- (v-flash) a long chain glows hotter; every tenth hit bursts gold round you
			CombatFx.safe("comboHit", #d.targets, v3(d.targets[1]) + Vector3.new(0, 2, 0))
		end
	end
	-- a heavy blow being wound up: { player, at, time, element }
	-- (strings) a foe that had enough of the clicking: its guard up, its skin hard, a blow back
	for _, name in { "answers", "guarded", "guardSmash" } do
		COMBAT_FX[name] = function(d: any)
			(require(script.Parent.PurposeFx) :: any).answer(d)
		end
	end
	function COMBAT_FX.windup(d: any)
		if d.at and near(d.at) then
			local at = v3(d.at) + Vector3.new(0, 2.5, 0)
			local color = if type(d.element) == "string" and d.element ~= "none" then elColor(d.element, "core") else K.warn
			-- (vfx) motes drawn in, a ring tightening on the floor, a light swelling
			CombatFx.safe("windup", at, color, tonumber(d.time) or 0.45, v3(d.at).Y - 2.9)
		end
	end
	function COMBAT_FX.dodge(d: any)
		if d.at and near(d.at) then
			-- where they were: a pale shape left behind
			local at = v3(d.at)
			-- (vfx) an afterimage of the body where it was, streaks the way it went, dust
			local who = Players:GetPlayerByUserId(d.player or 0)
			local dirV = if type(d.dir) == "table" then v3(d.dir) else Vector3.zero
			-- (drawn by client/MoveFx's hooks, from client/PlayerAnim's dash event, for everyone)
			local _ = who and dirV
			sound("weapon.dagger.swing", at, 0.5, 1.3)
		end
	end
	-- a blow that passed through a dodge: { player, at }
	function COMBAT_FX.dodged(d: any)
		if d.at and near(d.at) then
			if d.counter and mine(d) then
				CombatFx.safe(function()
					(require(script.Parent.PlayerAnim) :: any).stringEvent("counter")
					StringsHud.counter()
					local Show = require(script.Parent.FightShow) :: any
					Show.perfect(v3(d.at))
					hitMoment("perfect", v3(d.at), true)
				end)
			end
			-- (yours alone, by your own shoulder)
			if mine(d) then
				CombatWorld.mine(v3(d.at) + Vector3.new(0, 1, 0), if d.riposte then "COUNTER +35%" elseif d.counter then "DODGED! HIT NOW" else "DODGED", if d.counter then K.gold else C.accentHi)
			end
            if d.riposte then
                CombatFx.safe("emitAt","ring",CFrame.new(v3(d.at)),1,Color3.fromRGB(255,190,85),1.45)
                if d.player==player.UserId then
					sound("bell.chime",nil,.32,1.42)
					local Show = require(script.Parent.FightShow) :: any
					CombatFx.safe(Show.counter, v3(d.at))
				end
            end
			-- (no ring of light on the body for it: a blow you dodged was a flash in your face)
		end
	end
	function COMBAT_FX.block(d: any)
		if d.at and near(d.at) then
			local at = v3(d.at) + Vector3.new(0, 3, 0)
			if mine(d) then
				CombatWorld.mine(at - Vector3.new(0, 2, 0), "BLOCKED", K.guard)
			end
			-- (vfx) sparks spray off the guard, a shield flares
			local who = Players:GetPlayerByUserId(d.player or 0)
			local hrp = who and who.Character and who.Character:FindFirstChild("HumanoidRootPart")
			CombatFx.safe("guard", at - Vector3.new(0, 1, 0), if hrp then hrp.CFrame.LookVector else nil, K.guard, mine(d))
			hitMoment("block", at, mine(d))
		end
	end
	function COMBAT_FX.parry(d: any)
		if d.at and near(d.at) then
			local at = v3(d.at) + Vector3.new(0, 3, 0)
			CombatWorld.word(at, "PARRY", K.gold)
			-- (vfx) a gold flash, a star, two rings; yours: an impact frame and the moment holds
			local who = Players:GetPlayerByUserId(d.player or 0)
			local hrp = who and who.Character and who.Character:FindFirstChild("HumanoidRootPart")
			if mine(d) then
				CombatFx.safe(function()
					(require(script.Parent.PlayerAnim) :: any).stringEvent("counter")
					StringsHud.counter()
				end)
			end
			CombatFx.safe("parry", at - Vector3.new(0, 1, 0), if hrp then hrp.CFrame.LookVector else nil, mine(d))
			hitMoment("parry", at, mine(d))
		end
	end
	function COMBAT_FX.plunge(d: any)
		if d.at and near(d.at) then
			local at = v3(d.at)
			local pal = CombatFx.palette(d.element)
			local color = (pal and pal.core) or Color3.fromRGB(255, 220, 160)
			CombatFx.safe("slam", at, tonumber(d.radius) or 10, color, true)
			CombatFx.safe("impact", at + Vector3.new(0, 1, 0), { element = d.element, weight = 2 })
			if d.player == player.UserId then
				CombatFx.safe("shake", 0.9)
				PlayerCamera.kick("land")
				if d.hit then
					CombatFx.safe("hitstop", 0.07)
				end
			end
			for _, t in d.targets or {} do
				CombatFx.safe("sparks", v3(t), color, 8, Vector3.new(0, 1, 0))
			end
		end
	end
	-- (the dungeon's own moments: a new wave pouring in, an elite's shield, a quiet room, a
	-- Hunter freed from a cage, a room coming down)
	function COMBAT_FX.wave(d: any)
		if d.at and near(d.at, 400) then
			local at = v3(d.at)
			-- (which wave it is: said with the line about it, once. In the air it lay over "JUMP!")
			CombatFx.safe("slam", at, 14, Color3.fromRGB(255, 90, 80), true)
		end
	end
	function COMBAT_FX.shield(d: any)
		if d.at and near(d.at) then
			local at = v3(d.at)
			if d.broke then
				CombatFx.safe("shards", at, 14, Color3.fromRGB(170, 210, 255), 6)
				CombatFx.safe("flash", at, Color3.fromRGB(200, 230, 255), 8)
				CombatWorld.word(at + Vector3.new(0, 5, 0), "SHIELD BROKEN", K.gold)
			else
				CombatFx.safe("sphere", at, Color3.fromRGB(150, 200, 255), 4, 7, 0.45, Enum.Material.ForceField)
			end
		end
	end
	function COMBAT_FX.rest(d: any)
		if d.at and near(d.at, 400) then
			local at = v3(d.at)
			CombatFx.safe("groundRing", at, Color3.fromRGB(110, 230, 150), 12, {})
			CombatFx.safe("light", at + Vector3.new(0, 3, 0), Color3.fromRGB(140, 255, 180), 2, 10, 24, 2.5)
		end
	end
	function COMBAT_FX.rescued(d: any)
		if d.at and near(d.at) then
			local at = v3(d.at)
			CombatFx.safe("flourish", at, "holy", 1.2)
			CombatWorld.word(at + Vector3.new(0, 5, 0), "RESCUED: " .. string.upper(tostring(d.name or "A HUNTER")), K.heal)
		end
	end
	-- (what else goes on in a hall: server/HunterLive/DungeonTurns) { what, at, radius, color }
	-- (the one thing a layout is remembered by: client/DungeonShow)
	function COMBAT_FX.show(d: any)
		if d.at and near(d.at, 420) then
			local ok, DungeonShow = pcall(require, script.Parent:WaitForChild("DungeonShow"))
			if ok then
				DungeonShow.play(d, { root = fxRoot })
			end
		end
	end
	-- (over the edge: a foe knocked in, or somebody put back on their feet: client/DungeonDrops)
	function COMBAT_FX.drop(d: any)
		if d.at and near(d.at, 260) then
			local ok, DungeonDrops = pcall(require, script.Parent:WaitForChild("DungeonDrops"))
			if ok then
				DungeonDrops.play(d, { root = fxRoot })
			end
		end
	end
	-- (the big things only one kind of place does: client/DungeonOwnFx)
	function COMBAT_FX.own(d: any)
		if d.at and near(d.at, 420) then
			local ok, OwnFx = pcall(require, script.Parent:WaitForChild("DungeonOwnFx"))
			if ok then
				OwnFx.play(d, { root = fxRoot })
			end
		end
	end
	-- (a hall that goes somewhere: client/DungeonRide)
	function COMBAT_FX.ride(d: any)
		if d.at and near(d.at, 420) then
			local ok, DungeonRide = pcall(require, script.Parent:WaitForChild("DungeonRide"))
			if ok then
				DungeonRide.play(d, { root = fxRoot })
			end
		end
	end
	-- a Gate has opened one of your slots: { slot, id: the move in it, stone: something to try it on }
	function COMBAT_FX.slotOpen(d: any)
		local slot = tostring(d.slot)
		local ab = Abilities.byId[d.id or ""]
		SlotOpen.show(hud, slot)
		SlotOpen.stand(if d.stone == true then slot else nil)
		-- (one voice at a time: what was said about the fight goes, and every other lesson waits: UI/FirstTips)
		hud:hush(true)
		hud:say({ who = "", tone = "good", keep = true, line = SlotOpen.line(slot, ab and ab.name, d.stone == true) })
		sound("bell.chime", nil, 0.9, 1.2)
	end
	function COMBAT_FX.turn(d: any)
		if not d.at or not near(d.at, 220) then
			return
		end
		local at, c, r = v3(d.at), d.color or { 255, 255, 255 }, tonumber(d.radius) or 8
		local color = Color3.fromRGB(c[1], c[2], c[3])
		local low = at - Vector3.new(0, 1.6, 0)
		if d.what == "catch" then
			pcall(CombatFx.sparks, at, color, 10)
			pcall(CombatFx.flash, at, color, 0.8)
			sound("city.crystal", at, 0.7, 1.25)
		elseif d.what == "kick" then
			pcall(CombatFx.impact, at, { color = color, weight = 2 })
			pcall(CombatFx.dust, low, 1.4, 8)
			sound("weapon.blunt.hit", at, 0.8)
		elseif d.what == "crack" then
			pcall(CombatFx.debris, at, 8, Color3.fromRGB(150, 150, 158), 7, 0.9)
			pcall(CombatFx.dust, low, 1.6, 8)
			sound("weapon.blunt.hit", at, 0.6, 0.8)
		elseif d.what == "gong" then
			pcall(CombatFx.groundRing, at - Vector3.new(0, 4.8, 0), color, r, { dust = true })
			pcall(CombatFx.sphere, at, color, 3, r * 0.6, 0.7, Enum.Material.ForceField, 0.35)
			pcall(CombatFx.shakeAt, at, 0.7, 120)
			sound("bell.hit", at, 1.6, 0.7)
		-- (what only one kind of place does: server/HunterLive/DungeonOwn)
		elseif d.what == "ring" then
			pcall(CombatFx.flash, at, color, 1.6)
			sound("bell.ring", at, 1.3, 1)
		elseif d.what == "pass" then
			pcall(CombatFx.dust, low, 4, 22)
			pcall(CombatFx.shakeAt, at, 1, 160)
			sound("gate.whomp", at, 1.3, 0.8)
			sound("wind.big", at, 1, 0.8)
		elseif d.what == "light" then
			pcall(CombatFx.sparks, at, color, 16)
			pcall(CombatFx.sphere, at, color, 1, r, 0.5, Enum.Material.ForceField, 0.3)
			sound("bell.chime", at, 1, 1.1)
		elseif d.what == "pop" then
			pcall(CombatFx.sphere, at, color, 1.5, r * 0.8, 0.45, Enum.Material.ForceField, 0.3)
			pcall(CombatFx.dust, low, 2.4, 14, color)
			pcall(CombatFx.sparks, at, color, 12)
			sound("ab.proc.burst", at, 1, 1.1)
		elseif d.what == "drop" then
			pcall(CombatFx.debris, at, 14, color, r * 0.7, 1)
			pcall(CombatFx.dust, low, 3, 16)
			pcall(CombatFx.groundRing, low, color, r, { dust = true })
			pcall(CombatFx.shakeAt, at, 0.85, 90)
			sound("ab.slam", at, 1.2, 0.9)
		elseif d.what == "gulp" then
			pcall(CombatFx.debris, at, 12, color, r * 0.6, 1.1)
			pcall(CombatFx.dust, low, 3.4, 16)
			pcall(CombatFx.shakeAt, at, 0.9, 100)
			sound("monster.growl", at, 1.5, 0.6)
		elseif d.what == "gust" then
			pcall(CombatFx.sphere, at, color, r, 3, 1.2, Enum.Material.ForceField, 0.45)
			pcall(CombatFx.groundRing, low, color, r * 0.6, { dust = true })
			pcall(CombatFx.dust, low, 3, 18)
			sound("wind.suck", at, 1.6, 0.9)
		elseif d.what == "echo" then
			pcall(CombatFx.impact, at, { color = color, weight = 1 })
			sound("ab.proc.echo", at, 0.6, 1.2)
		elseif d.what == "rise" then
			pcall(CombatFx.groundRing, low, color, r, { dust = true })
			pcall(CombatFx.sphere, at, color, 1, r * 0.7, 0.6, Enum.Material.ForceField, 0.35)
			pcall(CombatFx.sparks, at, color, 14)
			sound("ab.void.windup", at, 1.1, 1.2)
		elseif d.what == "cheer" then
			pcall(CombatFx.sparks, at, color, 18)
			sound("city.crowd", at, 1.6, 1.1)
			sound("bell.chime", at, 0.9, 1)
		elseif d.what == "beat" then
			pcall(CombatFx.flash, at, color, 3)
			pcall(CombatFx.groundRing, low, color, r, { dust = true })
			pcall(CombatFx.sphere, at, color, 2, r * 0.8, 0.45, Enum.Material.Neon, 0.45)
			pcall(CombatFx.shakeAt, at, 0.6, 70)
			sound("ab.nova", at, 1.2, 0.85)
		else
			pcall(CombatFx.flash, at, color, math.clamp(r / 4, 1.5, 5))
			pcall(CombatFx.sphere, at, color, 1.5, r * 0.8, 0.4, Enum.Material.Neon, 0.35)
			pcall(CombatFx.groundRing, low, color, r, { dust = true })
			pcall(CombatFx.debris, at, 9, color:Lerp(Color3.fromRGB(110, 98, 86), 0.6), r * 0.7, 0.8)
			pcall(CombatFx.shakeAt, at, 0.75, 90)
			sound("weapon.blunt.hit", at, 1.3, 0.7)
		end
	end
	function COMBAT_FX.collapse(d: any)
		if d.at and near(d.at, 400) then
			local at = v3(d.at)
			CombatFx.safe("shakeAt", at, 0.8, 200)
			CombatFx.safe("debris", at + Vector3.new(0, 20, 0), 12, Color3.fromRGB(110, 100, 90), 30, 1.2)
			CombatWorld.word(at + Vector3.new(0, 8, 0), "THE ROOM IS COMING DOWN", K.danger)
		end
	end
	function COMBAT_FX.thrown(d: any)
		if d.at and near(d.at) then
			CombatFx.safe((require(script.Parent.HitFeel) :: any).thrown, d)
		end
	end
	function COMBAT_FX.stagger(d: any)
		if d.at and near(d.at) then
			-- (the word only for what is hard to stagger: on every small monster it was noise)
			local who = CombatFx.nearestModel(v3(d.at))
			if who and (who:GetAttribute("Elite") or who:GetAttribute("Boss") or who:GetAttribute("Mid")) then
				CombatWorld.word(v3(d.at) + Vector3.new(0, 5.6, 0), "STAGGERED", K.gold) -- (over the numbers)
			end
			CombatFx.safe("stagger", v3(d.at), who, 1) -- (vfx) stars over its head
		end
	end
	function COMBAT_FX.door(d: any)
		if d.at then
			CombatFx.safe("door", v3(d.at) + Vector3.new(0, 4, 0)) -- (vfx) light pouring through it
			sound("gate.enter", v3(d.at), 0.8)
		end
	end
	function COMBAT_FX.roomClear(_d: any)
		-- (the dungeon message says it too: one line, whichever comes first)
		if os.clock() - lastClear > 2 then
			lastClear = os.clock()
			hud:hush(true)
			Notices.fight({ rank = 1, title = "ROOM CLEARED", sub = "The way on is open.", color = K.heal, hold = 1.8 })
			-- (vfx) a golden wave out from you
			local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if hrp then
				CombatFx.safe("roomClear", hrp.Position)
			end
		end
	end
	-- the boss changes: { phase, name, line }
	-- (a vein or a heap of ore run into: it flies apart. server/HunterLive/DungeonWays)
	function COMBAT_FX.wayBreak(d: any)
		local at = v3(d.at)
		CombatFx.safe("shards", at + Vector3.yAxis * 1.5, 7, Color3.fromRGB(d.color[1], d.color[2], d.color[3]), 5)
		CombatFx.safe("groundRing", at, Color3.fromRGB(d.color[1], d.color[2], d.color[3]), 5)
		if near(d.at, 40) then
			CombatFx.shake(0.12)
		end
	end
	-- (the school paper's camera, round your neck: Games/BitLeveling/AfterSchool)
	function COMBAT_FX.schoolShot(d: any)
		(require(script.Parent:WaitForChild("SchoolCamera")) :: any).on(d, sound)
	end
	function COMBAT_FX.breakGuard(d)
        local p=v3(d.at)
        Notices.fight({ rank = 2,title="GUARD BROKEN",color=K.heal,hold=1.35}) -- (what it is good for, the line under its bar says)
        hitMoment("guardBreak",p,near(d.at,60))
        local gold=Color3.fromRGB(255,194,91)
        -- (its guard comes apart in plates, the moment holds, and time drags for a beat)
        local root=player.Character and player.Character.PrimaryPart
        local toward=if root then root.Position-p else nil
        do
            local okB,tint,how=pcall((require(script.Parent.HitFeel) :: any).breaks,player.Character)
            pcall((require(script.Parent.BlowFx) :: any).guardBreak,p,toward,if okB then tint else gold,if okB then how else nil)
        end
        CombatFx.safe("groundRing",p-Vector3.yAxis*2,gold,11,{dust=true})
        if near(d.at,60) then
            local who=CombatFx.nearestModel(p)
            CombatFx.hitstop(.13,who)
            CombatFx.slowmo(.22,.35)
            CombatFx.punch(4)
            CombatFx.shake(.3)
        end
    end
    function COMBAT_FX.bossPhase(d: any)
		local phase = tonumber(d.phase) or 0
		if d.enraged or lastPhase.phase ~= phase or os.clock() - lastPhase.at > 2 then
			lastPhase.phase, lastPhase.at = phase, os.clock()
			Notices.fight({ rank = 3, title = if d.enraged then "ENRAGED!" else string.format("PHASE %d", phase), sub = d.line or d.name, color = K.danger, hold = 2 })
			-- (vfx) an impact frame, a red burst and pillar at the boss, a wave across the floor
			local boss = CombatFx.findModel("Boss")
			local broot = boss and (boss :: any).PrimaryPart
			-- (sfx) its own roar, a boom and the floor's answer (WorldSfx.boss, by its kind)
			if broot and WorldSfx then
				-- (a world boss in its own body speaks in its own voice: WorldSfx.BOSS_OF)
				local who = (boss :: any):GetAttribute("Colossus") or (boss :: any):GetAttribute("Kind")
				pcall(WorldSfx.boss, "phase", broot, { voice = who, rank = (boss :: any):GetAttribute("Rank"), far = 400 })
			end
			if broot then
				CombatFx.safe("bossPhase", broot.Position, nil, broot.Position.Y - broot.Size.Y / 2 - 3, (tonumber((boss :: any):GetAttribute("Size")) or 2) * 1.8)
				-- (it throws its head back and roars as it turns: client/MonsterAnim reads Casting)
				local was = (boss :: any):GetAttribute("Casting")
				if was == nil then
					(boss :: any):SetAttribute("Casting", "roar")
					task.delay(1, function()
						if (boss :: any).Parent and (boss :: any):GetAttribute("Casting") == "roar" then
							(boss :: any):SetAttribute("Casting", nil)
						end
					end)
				end
			else
				CombatFx.safe("impactFrame", "black")
				CombatFx.safe("shake", 1)
			end
		end
	end
	-- a boss moment (server/HunterLive/BossGames): { game = view | false, result? = { kind, won,
	-- line }, world? }: the plate under the boss's bar, and a line across the middle at its end
	function COMBAT_FX.bossGame(d: any)
		local was = hud.s and hud.s.game
		if type(d.game) == "table" then
			local g = table.clone(d.game)
			g.world = d.world == true or nil
			hud:setGame(g)
			local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if not was and hrp then
				sound("bell.hit", hrp.Position, 1.2)
			end
		else
			hud:setGame(nil)
			local r = d.result
			if type(r) == "table" then
				Notices.fight({ rank = 2, title = if r.won then "YOU DID IT!" else "IT GOT THROUGH!", sub = r.line, color = if r.won then K.heal else K.danger, hold = 2 })
			end
		end
	end
	-- a lit weak point or a power crystal struck: { at, kind }
	function COMBAT_FX.gameHit(d: any)
		if d.at and near(d.at) then
			local at = v3(d.at)
			CombatWorld.word(at + Vector3.new(0, 3, 0), if d.kind == "crystals" then "SHATTERED" else "WEAK POINT!", K.gold)
			sound("weapon.blunt.hit", at, 1, 1.2)
		end
	end
	-- what a move gave back, a number over each one who got it: { list = { { x, y, z, Health } } }
	-- (server/HunterLive/PlaysMagic4 adds up half a second of it)
	function COMBAT_FX.mended(d: any)
		for _, x in if type(d.list) == "table" then d.list else {} do
			if near(x) then
				CombatWorld.damage({ at = v3(x) + Vector3.new(0, 2.8, 0), amount = x[4], kind = "heal" })
			end
		end
	end
	-- a potion drunk: { player, at, amount, saved }
	function COMBAT_FX.potion(d: any)
		if d.at and near(d.at) then
			local at = v3(d.at) + Vector3.new(0, 3, 0)
			CombatWorld.damage({ at = at, amount = d.amount, kind = "heal" })
			local who = Players:GetPlayerByUserId(d.player or 0)
			CombatFx.safe("potion", at, who and who.Character) -- (vfx) a green swirl rising round you
			sound("city.crystal", at, 0.7, 1.2)
		end
		if d.saved and mine(d) then
			Notices.fight({ rank = 3, title = "A POTION SAVED YOU", sub = "That blow would have been the end.", color = K.heal, hold = 1.6 })
		end
	end
	-- ── GOING IN TOGETHER (server/HunterLive/Dungeon) ──
	-- a fork left open ({ left, name }), or the party split at it ({ split, who })
	function COMBAT_FX.fork(d: any)
		if d.split then
			Notices.fight({ rank = 1, title = "THE PARTY SPLITS", sub = "Each side fights its own. You meet past it.", color = K.gold, hold = 2 })
		else
			Notices.fight({ rank = 2, title = "THE WAY FORKS", sub = string.format("The other side stays open %ds: go that way to split.", tonumber(d.left) or 15), color = K.gold, hold = 2.2 })
		end
	end
	-- what you found, yours alone
	function COMBAT_FX.loot(d: any)
		-- (a word over the thing itself; the sum of it is on the results: client/Notices)
		if d.what ~= "chest" then
			Notices.gain({ money = tonumber(d.pay), potion = if d.potion then 1 else nil })
		end
		local function say()
			if d.at and tonumber(d.pay) and near(d.at) then
				CombatWorld.word(v3(d.at) + Vector3.new(0, 3, 0), "+" .. Format.moneyShort(tonumber(d.pay)), K.gold)
			end
			if d.at and near(d.at) then
				sound("city.crystal", v3(d.at), 0.7, if d.what == "chest" then 0.9 else 1.1)
			end
		end
		if d.what == "chest" and d.at then
			-- (when the lid is up and it leaps out, not before: client/ChestShow)
			task.delay(0.1, function() task.delay(ChestShow.wait(v3(d.at)), say) end)
		else
			say()
		end
	end
	-- a friend beside you found something good: { name, item = { id, name, rank } }
	function COMBAT_FX.mateGot(d: any)
		hud:mateGot(d)
	end
	-- you're carried through this Gate: { line, gap, share }
	function COMBAT_FX.carried(d: any)
		Notices.fight({ rank = 1, title = "YOU'RE BEING CARRIED", sub = string.format("You keep %d%% of what it pays. Stay close to your party.", tonumber(d.share) or 0), color = K.gold, hold = 3 })
	end
	-- someone is down ({ player, name, at }), or helped back up ({ player, by, name, byName })
	-- (Easy has two lives: a fall takes one of them, and the warning says which it is)
	function HunterLive.fallCosts(): string
		return if (tonumber(player:GetAttribute("LivesLeft")) or 1) > 1 then "you lose one of your lives" else "this life ends"
	end
	-- ("Potion (X)": your own key for it, and no key at all on a screen you touch)
	function HunterLive.potionWord(): string
		local touch = game:GetService("UserInputService")
		return if touch.TouchEnabled and not touch.KeyboardEnabled then "Potion" else "Potion (" .. Binds.label("potion") .. ")"
	end
	function COMBAT_FX.down(d: any)
		-- (your own: the plate has it. Somebody else's: a call you can't miss, their red mark, one line)
		if not mine(d) then
			sound("bell.hit", nil, 0.9, 0.8)
		end
	end
	-- (down out in the city, on an island, in an event: { left, total, hope, cost }; nothing: up, or it is over)
	function COMBAT_FX.lying(d: any)
		helping = nil
		hud:setLying(if d.left then d else nil)
	end
	-- (a blow while you helped somebody up: the button lets go, and you hold it again)
	function COMBAT_FX.helpBroken(_d: any)
		HunterLive.rings.broken()
		hud:tell("A blow broke it off. Hold it again.", "danger")
	end
	function COMBAT_FX.helping(d: any)
		HunterLive.onHelping(d)
	end
	function COMBAT_FX.revived(d: any)
		if mine(d) then
			Notices.fight({ rank = 3, title = "BACK ON YOUR FEET", sub = if d.over then "The boss is down. The win is yours too." else string.format("%s helped you up.", tostring(d.byName or "A teammate")), color = K.heal, hold = 2 })
		elseif d.by == player.UserId then
			Notices.fight({ rank = 1, title = "HELPED UP", sub = tostring(d.name or "Your teammate") .. " is back on their feet.", color = K.heal, hold = 1.6 })
		end
		if d.at and near(d.at) then
			CombatFx.safe("potion", v3(d.at) + Vector3.new(0, 3, 0), nil)
		end
	end
	-- something came into your bag: { money, crystals, potions, list, total }
	function COMBAT_FX.got(d: any)
		for _, it in (type(d) == "table" and type(d.list) == "table" and d.list) or {} do
			if type(it) == "table" and it.kind == "item" then
				HunterLive.newGear = true
			end
		end
		hud:got(d)
	end
	-- you're outside: WHAT YOU GOT, however you left (client/UI/GateCard)
	function COMBAT_FX.gotOut(d: any)
		hud.ending = nil
		local s = hud.s.summary
		local GateCard = require(script.Parent.UI.GateCard) :: any
		if d.on and (hud:hadTime(d.id) or GateCard.wasRead(d.id)) then
			hud:closeSummary() -- (straight on: the plate had it all, and time to read it; a hoard opened on the way has its own pop-up)
			return
		end
		if s and s.id == d.id then
			hud:closeSummary() -- (this says all of it)
		end
		local pop = require(script.Parent.UI.ChestPop) :: any
		pop.close() -- (and so is a chest you opened on the way out)
		;(require(script.Parent.UI.GateCard) :: any).show(d)
	end
	-- NEXT GATE didn't take you: why
	function COMBAT_FX.nextNo(d: any)
		hud:nextNo(d.line)
	end
	-- you pulled out and the others fight on: your own results
	function COMBAT_FX.groupResults(d: any)
		hud:groupResults(d)
	end
	-- PERSONAL LOOT, as you see it: a crystal you've taken is gone for you (the others still see
	-- theirs: its TakenBy), a chest you've opened goes dark for you (OpenedBy), and the prompt
	-- where you fell isn't yours to hold (HelpUp's Downed). About twice a second.
	local hiddenFor: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any
	local takenAt = 0
	local function promptsOn(holder: Instance, on: boolean)
		for _, pp in holder:GetDescendants() do
			if pp:IsA("ProximityPrompt") then
				pp.Enabled = on
			end
		end
	end
	local function hideTaken()
		local now = os.clock()
		if now - takenAt < 0.5 then
			return
		end
		takenAt = now
		local tag = "," .. tostring(player.UserId) .. ","
		local function took(x: Instance, attr: string): boolean
			local by = x:GetAttribute(attr)
			return type(by) == "string" and string.find(by, tag, 1, true) ~= nil
		end
		local live = Workspace:FindFirstChild("BitLevelingLive")
		local crystals = live and live:FindFirstChild("Crystals")
		-- (what lies on the floor has its name over it: not once it's yours, its name hung in the air for the rest of
		-- the Gate; and in a boss's fight only what is right by you)
		local body = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local bossUp = type(dungeon) == "table" and dungeon.boss ~= nil and dungeon.state ~= "won"
		for _, c in (crystals and crystals:GetChildren()) or {} do
			local tag_ = c:FindFirstChild("DropLabel")
			if tag_ then
				local far = if body then (c.Position - body.Position).Magnitude else 0
				tag_.Enabled = not hiddenFor[c] and not took(c, "TakenBy") and (not bossUp or far < 7)
			end
			if c:IsA("BasePart") and not hiddenFor[c] and took(c, "TakenBy") then
				hiddenFor[c] = true
				c.LocalTransparencyModifier = 1
				promptsOn(c, false)
				for _, l in c:GetChildren() do
                    if l:IsA("BasePart") then l.LocalTransparencyModifier=1 end
					if l:IsA("Light") or l:IsA("Sparkles") then
						l.Enabled = false
					end
				end
			end
		end
		local dungeons = Workspace:FindFirstChild("Dungeons")
		for _, m in (dungeons and dungeons:GetChildren()) or {} do
			if not hiddenFor[m] then
				if m:GetAttribute("Chest") ~= nil and took(m, "OpenedBy") then
					hiddenFor[m] = true
					promptsOn(m, false)
					local body = m:FindFirstChild("Body")
					local l = body and body:FindFirstChildWhichIsA("Light")
					if l then
						l.Enabled = false
					end
				elseif m:GetAttribute("Downed") == player.UserId then
					hiddenFor[m] = true
					promptsOn(m, false)
				end
			end
		end
	end
	function HunterLive.onCombat(d: any)
		-- a duel fought for real (server/HunterLive/Arena: { arena = ... }) is shown the way a
		-- dungeon is, with the other Hunter as the one to bring down
		if d.arena ~= nil then
			local a = d.arena
			local view: any = false
			if type(a) == "table" then
				Cinematics.duelInfo(a)
				local them = type(a.them) == "table" and a.them or {}
				local letters = { "E", "D", "C", "B", "A", "S" }
				local state = if a.state == "count" then "enter" elseif a.state == "won" or a.state == "lost" then a.state else "fight"
				view = {
					id = 100000 + (tonumber(a.id) or 0),
					kind = "duel",
					state = state,
					title = if a.blood then "Blood duel" else "Duel • Ring control",
					rank = them.rank,
					objective = if a.state == "count" then string.format("Ready... %d", tonumber(a.count) or 0) elseif a.blood then "To the end." else "Hold the teal circle alone for +18% damage.",
					opponent = { name = them.name, title = if them.rank then (letters[math.clamp(tonumber(them.rank) or 1, 1, 6)] .. "-rank Hunter") else nil, hp = them.hp, maxHp = them.max, phase = 1, phases = 1 },
					summary = if type(a.summary) == "table" then { kills = 0, seconds = a.summary.seconds, dealt = a.summary.dealt, taken = a.summary.taken } else nil,
				}
			end
			d = table.clone(d)
			d.arena = nil
			d.dungeon = view
		end
		if d.dungeon ~= nil then
			local was = dungeon
   if d.dungeon and gui:FindFirstChild("Residences") then gui.Residences:Destroy() end
			dungeon = if type(d.dungeon) == "table" then d.dungeon else nil
            if dungeon then require(script.Parent.WarDesk).clear() end
			-- (a room cleared or a new phase is said once: by this message or by its fx,
			-- whichever comes first)
			local silent = false
			if dungeon then
				local now = os.clock()
				local boss, wasBoss = dungeon.boss, was and was.boss
				if dungeon.state == "cleared" and (not was or was.state ~= "cleared") then
					silent = now - lastClear < 2
					lastClear = now
				elseif boss and wasBoss and (boss.phase or 1) > (wasBoss.phase or 1) then
					silent = lastPhase.phase == boss.phase and now - lastPhase.at < 2
					lastPhase.phase, lastPhase.at = boss.phase, now
				end
			end
			dock.Visible = HunterLive.walking and dungeon == nil
            if (dungeon ~= nil) ~= (was ~= nil) then Layers.clear() end -- (in or out: no window comes along)
			hud:setDungeon(dungeon or false, silent)
			if HunterLive.friendMarks then
				HunterLive.friendMarks.downs(dungeon and dungeon.team) -- (who is down in here: a red mark)
			end
			-- (in or out, and when it is over: the last fight's marks don't come along)
			if (dungeon == nil) ~= (was == nil) or (dungeon and dungeon.down == true and not (was and was.down)) or (dungeon and was and dungeon.state ~= was.state and (dungeon.state == "won" or dungeon.state == "lost" or dungeon.state == "fled")) then
				hud:settle()
			end
			if not dungeon then
				CombatWorld.clear()
				if was then
					-- (v-flash) the fight's over: every effect, the camera and time put back
					CombatFx.safe("cleanup")
				end
			end
		end
		local fx = type(d.fx) == "string" and COMBAT_FX[d.fx]
		if fx then
			fx(d)
		end
		-- (the duel's count-in is filmed: between the two of you, until "duelGo")
		if d.fx == "duelCount" then
			Cinematics.duelCount(d)
		elseif d.fx == "duelGo" then
			Cinematics.cut("duel")
		end
		-- (vfx) elites, chests, a boss's summons and openings, sealed Gates, statuses taking hold, a
		-- party member down, the duel's count-in: client/CombatFx draws those itself
		if type(d.fx) == "string" and (d.at == nil or near(d.at)) then
			CombatFx.combat(d)
		end
	end

	-- ── what your next blow goes at, and locking on to it ──
	-- Monsters are Models with a Kind (Hunter/Monsters); in a duel, the other Hunter.
	local monsters: { [any]: boolean } = {}
	local watching = false
	local function watchWorld()
		if watching then
			return
		end
		watching = true
		pcall(function()
			local function add(inst: Instance)
				if inst:IsA("Model") and inst:GetAttribute("Kind") ~= nil then
					monsters[inst] = true
				end
			end
			for _, inst in Workspace:GetDescendants() do
				add(inst)
			end
			;(require(script.Parent:WaitForChild("Arrivals")) :: any).on({ "Model" }, add)
			Workspace.DescendantRemoving:Connect(function(inst)
				if monsters[inst] then
					monsters[inst] = nil
				end
			end)
		end)
	end
	-- (what a chest held is one small line while something that bites is this close: UI/ChestPop)
	;(require(script.Parent.UI.ChestPop) :: any).near = function(studs: number): boolean
		local ch = player.Character
		local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
		for model in if hrp then monsters else {} do
			local _, at = alive(model)
			if at and model ~= ch and model:GetAttribute("Tame") ~= true and (at.Position - hrp.Position).Magnitude < studs then
				return true
			end
		end
		return false
	end
	-- (the nearest foe's place when it is further off than `studs`; nil: one is right here, or there is none)
	function HunterLive.farFoe(from: Vector3, studs: number): Vector3?
		local best, far = nil, 400
		for model in monsters do
			local _, at = alive(model)
			if at and model ~= player.Character and model:GetAttribute("Tame") ~= true then
				local d = (at.Position - from).Magnitude
				if d < far then
					best, far = at.Position, d
				end
			end
		end
		return if far > studs then best else nil
	end
	-- the nearest thing in front of you (`skip`: not this one)
	local function pickTarget(skip: any?): any
		local ch = player.Character
		local hrp = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		local cam = Workspace.CurrentCamera
		if not hrp then
			return nil
		end
		local own = PlayerCamera.look()
		local look = if own then own.LookVector elseif cam then cam.CFrame.LookVector else hrp.CFrame.LookVector
		local best, bestScore = nil, math.huge
		local function consider(model: any)
			-- (one that fights for you, or a tame one, is never your target: the lock and the plate went to it)
			if model == skip or model == ch or model:GetAttribute("Tame") == true then
				return
			end
			local _, rootPart = alive(model)
			if rootPart then
				local to = rootPart.Position - hrp.Position
				local dist = to.Magnitude
				if dist < 70 then
					-- nearer is better; in front of the camera is better still
					local facing = if dist > 0.5 then look:Dot(to.Unit) else 1
					local score = dist - facing * 28
					if score < bestScore then
						best, bestScore = model, score
					end
				end
			end
		end
		for model in monsters do
			consider(model)
		end
		if dungeon and dungeon.kind == "duel" then
			for _, other in Players:GetPlayers() do
				if other ~= player and other.Character then
					consider(other.Character)
				end
			end
		end
		return best
	end
	local function setTarget(model: any, locked: boolean)
		target = if model then { model = model, locked = locked } else nil
		CombatWorld.mark(model, locked)
		pcall(function() require(script.Parent:FindFirstChild("PlayerAnim") :: any).lockOn(model ~= nil and locked) end) -- (your stance while locked on: client/PlayerAnim)
	end
	-- something to hit is close (the lesson of left, left, right comes up)
	function HunterLive.foeNear(): boolean
		local troot = target and targetRoot()
		local ch = player.Character
		local hrp = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		return troot ~= nil and hrp ~= nil and (troot.Position - hrp.Position).Magnitude < 26
	end
	toggleLock = function()
		local cand = pickTarget(nil)
		if target and target.locked then
			-- looking at another one: switch to it; otherwise let go
			local other = pickTarget(target.model)
			if cand and cand ~= target.model then
				setTarget(cand, true)
			elseif other and cand ~= target.model then
				setTarget(other, true)
			else
				setTarget(target.model, false)
			end
		elseif cand then
			setTarget(cand, true)
		end
	end
	local function refreshTarget()
		(require(script.Parent:WaitForChild("GotAwayFight")) :: any).step(hud.s.dungeon, monsters, target, setTarget, CombatInput.kind()) -- (this life's own monster stays in the picture)
		if target and target.locked then
			local _, rootPart = alive(target.model)
			local ch = player.Character
			local hrp = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
			if not rootPart or not hrp or (rootPart.Position - hrp.Position).Magnitude > 110 then
				setTarget(nil, false)
			end
		end
		if not (target and target.locked) then
			local cand = pickTarget(nil)
			if (target and target.model) ~= cand then
				setTarget(cand, false)
			end
		end
		local hum = target and alive(target.model)
		if target and hum then
			local m = target.model
			-- (a boss has its own bar across the top: its plate here is only the lock's mark)
			local isBoss = m:GetAttribute("Boss") == true
			local bossName = m:GetAttribute("BossName")
			local eliteName = m:GetAttribute("EliteName")
			local name = if isBoss and type(bossName) == "string" then bossName elseif type(eliteName) == "string" then eliteName elseif hum.DisplayName ~= "" then hum.DisplayName else m.Name
			if m:GetAttribute("PackLead") and not isBoss then
				name = "Leader: " .. name -- (the one with the crown: client/PackMoves)
			end
			hud:setTarget({ name = name, rank = m:GetAttribute("Rank"), hp = hum.Health, maxHp = hum.MaxHealth, locked = target.locked, boss = isBoss, wideBar = m:GetAttribute("Monarch") ~= nil })
		else
			hud:setTarget(nil)
		end
	end
	-- locked on, you keep facing it while you move
	local turned = false
	local function faceTarget(dt: number)
		local ch = player.Character
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		local hrp = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		local troot = if target and target.locked then targetRoot() else nil
		if hrp and hrp:FindFirstChild("FlightFacing") then turned=false return end
		if hum and hrp and troot then
			local to = Vector3.new(troot.Position.X - hrp.Position.X, 0, troot.Position.Z - hrp.Position.Z)
			if to.Magnitude > 1 then
				hum.AutoRotate = false
				turned = true
				local want = CFrame.new(hrp.Position) * CFrame.Angles(0, math.atan2(-to.X, -to.Z), 0)
				hrp.CFrame = hrp.CFrame:Lerp(want, math.min(1, dt * 12))
			end
		elseif turned and hum then
			turned = false
			hum.AutoRotate = true
		end
	end

	-- (a boss out in the world before you is a fight too, between two blows as well: nothing small comes up over it)
	-- (and one nobody has hit yet, that stands there and looks at you, has the stage as well: HunterLive.stage)
	Notices.fightWhen("boss", function()
		if HunterLive.walking ~= true then
			return false
		end
		local m = target ~= nil and target.model
		if m and m.Parent ~= nil and m:GetAttribute("Boss") == true then
			return true
		end
		local st = HunterLive.stage or { at = 0, up = false }
		HunterLive.stage = st
		if os.clock() - st.at > 0.5 then
			st.at, st.up = os.clock(), false
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			for b in monsters do
				if root and b:GetAttribute("Boss") == true then
					local _, r = alive(b)
					st.up = st.up or (r ~= nil and (r.Position - root.Position).Magnitude < 220)
				end
			end
		end
		return st.up
	end)

	-- (UI/FirstTips) what is going on, for the line that says what to do the first time
	function HunterLive.tipFacts(): any
		local ch = player.Character
		local inside = ch ~= nil and ch:GetAttribute("Dungeon") ~= nil
		local room = type(dungeon) == "table" and dungeon.room
		return {
			gate = inside,
			near = nearest ~= nil,
			fight = inside and type(room) == "table" and (tonumber(room.left) or 0) > 0,
			-- (what the keys of a fight are first useful for)
			hp = (function()
				local hum = ch and ch:FindFirstChildOfClass("Humanoid")
				return if hum and hum.MaxHealth > 0 then hum.Health / hum.MaxHealth else 1
			end)(),
			potions = if type(dungeon) == "table" and dungeon.potions ~= nil then dungeon.potions else tonumber(ch and ch:GetAttribute("Potions")) or 0,
			boss = type(dungeon) == "table" and dungeon.boss ~= nil and dungeon.state ~= "won",
			skill = barState.slots ~= nil and barState.slots.Q ~= nil,
			moves = #(barState.unlocked or {}),
			newGear = HunterLive.newGear == true,
			been = inside == false and next(hud.did) ~= nil and type(prog) == "table" and (tonumber(prog.level) or 0) >= 2, -- (back from a fight at least once)
			did = hud.did, -- (every key pressed since you came in)
			uses = hud.uses, -- (which keys your hands already know)
			red = inside and ch ~= nil and ch:FindFirstChild("HumanoidRootPart") ~= nil and CombatWorld.markNear(ch.HumanoidRootPart.Position),
			points = type(prog) == "table" and tonumber(prog.available) or 0,
			-- (a subclass can be chosen: Hunter Level 12 and 4 points; the UPGRADE pill is up)
			choose = type(prog) == "table" and prog.classKey ~= nil and prog.sub == nil and (tonumber(prog.level) or 0) >= 12 and (tonumber(prog.available) or 0) >= 4,
			trial = (require(script.Parent:WaitForChild("Movement")) :: any).ready == true,
			-- (and out in the world you fight, or a boss is awake: what the menu is for can wait)
			busy = Cinematics.active() == true or ch == nil or (type(dungeon) == "table" and dungeon.down == true) or (not inside and Notices.fighting()),
			-- (somebody or something is speaking; and another lesson has the hall: a new move, three cards to pick from)
			said = hud.spoken ~= nil and hud.spoken.frame.Visible == true,
			taken = SlotOpen.trying() ~= nil or (HunterLive.powers ~= nil and HunterLive.powers:asking() == true and not (type(room) == "table" and (tonumber(room.left) or 0) > 0)),
		}
	end

	-- ── cutscenes and the camera: what they need to know of this client ──
	-- (one of Old Bellows' films begins, or is over, on this screen: he waits for it)
	(require(script.Parent:WaitForChild("LavaKettle")) :: any).say = function(word: string)
		call("hwArcSeen", { film = word })
	end
	Cinematics.configure({
		root = fxRoot,
		-- (a boss's entrance skipped: the server lets it go when most of the party asks)
		vote = function(encounter)
			Event:FireServer("cineSkip", { encounter = encounter })
		end,
		-- (an island's long film is over here: the boat waits for everybody's)
		seen = function(film)
			call("hwArcSeen", { film = film })
		end,
		menu = function()
			return HunterLive.menuOpen ~= nil and HunterLive.menuOpen() == true
		end,
		-- the HUD and the dock step aside while one plays (and come back as they were)
		hud = function()
			Layers.clear()
			local was = { combatGui.Enabled, gui.Enabled }
			combatGui.Enabled = false
			gui.Enabled = false
			CombatWorld.away = true
			CombatWorld.mark(nil)
			return function()
				combatGui.Enabled = was[1]
				gui.Enabled = was[2]
				CombatWorld.away = nil
				if target then
					CombatWorld.mark(target.model, target.locked)
				end
			end
		end,
		walking = function()
			return HunterLive.walking
		end,
		where = function()
			local ch = player.Character
			return if dungeon or (ch and ch:GetAttribute("Dungeon") ~= nil) then "dungeon" else "city"
		end,
		-- in a fight: something alive and close (the city's spectacles leave you to it)
		busy = function(scene)
			local ch = player.Character
			local hrp = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
			if not hrp then
				return false
			end
			for m in monsters do
				local _, r = alive(m)
				if scene and scene.kind=="worldBoss" and (m==scene.body or (not scene.body and m:GetAttribute("WorldBoss"))) then continue end
                if r and (r.Position - hrp.Position).Magnitude < 45 then
					return true
				end
			end
			return false
		end,
		models = function()
			return monsters
		end,
		gateNear = function(at: Vector3)
			local best, bd = nil, 70
			for _, g in gates do
				if (g.pos - at).Magnitude < bd then
					best, bd = g, (g.pos - at).Magnitude
				end
			end
			return best and { core = best.core, size = best.size, vfx = best.vfx, center = best.center, red = best.snap.red == true }
		end,
	})
	-- (the watchdog: whatever happens to a cutscene, the camera and the controls come back)
	pcall(Cinematics.watch)

	-- (what is played, by what goes on around you: client/MusicWatch)
	task.spawn(function()
		(require(script.Parent.MusicWatch) :: any).run(function()
			return { walking = HunterLive.walking, dungeon = dungeon, monsters = monsters }
		end, function()
			return gui.Parent ~= nil
		end)
	end)
    PlayerCamera.start({
		root = fxRoot,
		target = function()
			return if target and target.locked and alive(target.model) then target.model else nil
		end,
		-- (whoever you would hit now, locked on or not)
		foe = function()
			return if target and alive(target.model) then target.model else nil
		end,
		-- the boss near you in a dungeon (looked for twice a second, wherever it was built)
		boss = (function()
			local found, at = nil, -10
			return function()
				if os.clock() - at > 0.5 then
					at = os.clock()
					found = nil
					local ch = player.Character
					local hrp = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
					if hrp then
						-- (out in the open too for one as tall as a house, locked on or not: from sixteen studs behind you Old
						-- Bellows was only a belly)
						for m in monsters do
							local _, r = alive(m)
							if r and m:GetAttribute(if dungeon then "Boss" else "Giant") and (r.Position - hrp.Position).Magnitude < 160 then
								found = m
								break
							end
						end
						found = found or dungeon and CombatFx.findModel("Boss") or nil
					end
				end
				return found
			end
		end)(),
		inDungeon = function()
			local ch = player.Character
			return dungeon ~= nil or (ch ~= nil and ch:GetAttribute("Dungeon") ~= nil)
		end,
		blocked = function()
			return Cinematics.active()
		end,
		input = function()
			return CombatInput.kind()
		end,
		sync = Cinematics.syncPrefs,
	})

	local hidden: { ScreenGui } = {}
	local WorldLight = require(script.Parent:WaitForChild("WorldLight") :: ModuleScript) :: any
	WorldLight.start()
	local playerList: boolean? = nil
	-- the life's screens that stay up while you walk: the alerts (UI/Alerts lives in LifeSimToast,
	-- and every toast in the city goes there: a Gate that won't let you in, not enough MP, what you
	-- picked up). It used to be switched off with the rest, so in a real place nothing the city
	-- said ever showed. While walking it sits over the walk HUD.
	-- LifeSimParty too: the screens the city's own stations open on it (the Forge at the
	-- weaponsmith's anvil, the Auction House's stand, the Gate-rights board at the HQ, a Gate
	-- alert's banner) used to open on a layer switched off for the walk, so pressing J at the
	-- anvil, or the stand's prompt, did nothing anyone could see. They sit over the walk HUD
	-- (40), under the alerts.
	local KEEP_ON = { LifeSimToast = 46, LifeSimParty = 44, LifeSimGear = 45 }
	HunterLive.KEEP_ON = KEEP_ON
	local keptOrder: { [ScreenGui]: number } = {}
	-- your life's own screens, on again. Whatever else goes wrong on the way out of the city, this
	-- runs (setWalking below), so nobody is left between the two with nothing to press.
	function HunterLive.showLife()
		for _, g in hidden do
			pcall(function()
				if g.Parent then
					g.Enabled = true
				end
			end)
		end
		table.clear(hidden)
		for g, order in keptOrder do
			pcall(function()
				g.DisplayOrder = order
			end)
		end
		table.clear(keptOrder)
		local cards = HunterLive.cardOrder and playerGui:FindFirstChild("LifeSimModal")
		if cards then
			cards.DisplayOrder, HunterLive.cardOrder = HunterLive.cardOrder, nil
		end
	end
	-- A STORY THAT STARTED IN THE STREET (server/HunterLive/LifePeople): its card comes up over the walk
	-- (client/App), on the layer cards have at home, lit again for as long as it's there; and what came of
	-- it is said in the same window as everybody else's words out here
	function HunterLive.cardLayer(on: boolean)
		local g = playerGui:FindFirstChild("LifeSimModal")
		if not HunterLive.walking or not g or not g:IsA("ScreenGui") then
			return
		end
		if on then
			HunterLive.cardOrder = HunterLive.cardOrder or g.DisplayOrder
			g.DisplayOrder = 43
		end
		g.Enabled = on -- (UI/Layers counts what's on a layer that's lit: the card has the screen, then the city again)
	end
	function HunterLive.told(title: string, text: string)
		(require(script.Parent.UI:WaitForChild("TalkBox")) :: any).tell(gui, title, text)
	end
	function HunterLive.setWalking(on: boolean)
		local was = HunterLive.walking
		local ok, err = pcall(HunterLive.changeWalking, on)
		if not ok then
			warn("[BitLeveling] walk: " .. tostring(err))
		end
		if was and not HunterLive.walking then
			HunterLive.showLife()
			-- (a heart that beat because you were nearly down, and the dull world round it, stay behind)
			pcall(function()
				(require(script.Parent:WaitForChild("HitSfx")) :: any).near(1, 1)
			end)
			local okL, errL = pcall(WorldLight.finish)
			if not okL then
				warn("[BitLeveling] walk, the light: " .. tostring(errL))
			end
			if HunterLive.onHome then
				task.defer(HunterLive.onHome) -- (App: a card that waits is on the screen at once)
			end
		end
	end
	function HunterLive.changeWalking(on: boolean)
        if not on and gui:FindFirstChild("IslandHunt") then gui.IslandHunt:Destroy() end
        if not on then require(script.Parent.WarDesk).clear() require(script.Parent.CrownFront).clear() require(script.Parent.CityStories).close() require(script.Parent.Invasion).clear() end
		if on == HunterLive.walking and not on then
			return
		end
		if on and HunterLive.walking then
            if Cinematics.active() or Cinematics.returning() then return end
            local ch=player.Character
            local hum=ch and ch:FindFirstChildOfClass("Humanoid")
            if hum and Workspace.CurrentCamera then
                Workspace.CurrentCamera.CameraSubject=hum
                Workspace.CurrentCamera.CameraType=Enum.CameraType.Custom
            end
            dock.Visible = not dungeon and not (ch and ch:GetAttribute("Dungeon"))
            hud:setVisible(true)
            PlayerCamera.setActive(true)
            return
        end
        HunterLive.walking = on
        GuiKit.inCity = on == true
        if not on then hud:closeSummary() menu.setCorner(false) end
        Layers.clear() -- (to your life, or out of it: no window comes along)
  if gui:FindFirstChild("CityLine") then gui.CityLine:Destroy() end
  if not on and gui:FindFirstChild("Residences") then gui.Residences:Destroy() end
        if not on then
            for _,name in {"HomeBrief","RaidOptions","CityBag"} do
                local old=gui:FindFirstChild(name) if old then old:Destroy() end
            end
        end
		dock.Visible = on and not dungeon
		relayout()
		hud:setVisible(on)
		if not on then
			Cinematics.abort()
			PlayerCamera.setActive(false)
			panel.Visible = false
			for _, name in { "Bag", "Taxi" } do
				local p2 = gui:FindFirstChild(name)
				if p2 then
					p2:Destroy()
				end
			end
			setTarget(nil, false)
			hud:settle()
			CombatWorld.clear()
			CombatFx.safe("cleanup")
			-- (the last Gate's state goes with you: walking out again starts clean)
			if dungeon then
				dungeon = nil
				pcall(function()
					hud:setDungeon(false, true)
				end)
			end
		else
			watchWorld()
			PlayerCamera.setActive(true)
			-- (a rank that rose while you were living your life is celebrated as you step out)
			task.delay(1.5, Cinematics.tryPending)
			-- A late menu camera can still be aimed at the distant skyline after loading.
			task.delay(1.1, function()
				local ch = player.Character
				local cam = Workspace.CurrentCamera
				local hum = ch and ch:FindFirstChildOfClass("Humanoid")
				if HunterLive.walking and cam and ch and hum and (cam.CFrame.Position-ch:GetPivot().Position).Magnitude > 500 then
					cam.CameraSubject = hum
					cam.CameraType = Enum.CameraType.Custom
				end
			end)
		end
		-- (the menu's city is taken down while you walk, and built again when you're back)
		for _, b in Backdrops do
			if type(b.setPaused) == "function" then
				local ok, err = pcall(b.setPaused, on)
				if not ok then
					warn("[BitLeveling] backdrop: " .. tostring(err))
					b.paused = on
				end
			else
				b.paused = on
			end
		end
		print(if on then "[BitLeveling] walk: you're in the live city (the server's city streams in around you)" else "[BitLeveling] walk: back to your life")
		-- (Tab is the lock-on key while you walk: Roblox's player list gives it up for that long)
		pcall(function()
			local StarterGui = game:GetService("StarterGui")
			if on then
				playerList = StarterGui:GetCoreGuiEnabled(Enum.CoreGuiType.PlayerList)
				StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
			elseif playerList ~= nil then
				StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, playerList)
			end
		end)
		if on then
			table.clear(hidden)
			for _, g in playerGui:GetChildren() do
				if g:IsA("ScreenGui") and g.Name~="LifeSimQuickBar" and g ~= gui and string.sub(g.Name, 1, 7) == "LifeSim" and g.Enabled then
					-- (the alerts, the stations' screens and the Gear page stay on over the walk
					-- HUD: KEEP_ON above. The merge onto the owner's place had lost this, so in
					-- the city no toast, Auction House or Gear page could be seen.)
					if KEEP_ON[g.Name] then
						keptOrder[g] = g.DisplayOrder
						g.DisplayOrder = KEEP_ON[g.Name]
					else
						g.Enabled = false
						table.insert(hidden, g)
					end
				end
			end
			-- (the light of the world while you walk is client/WorldLight's, all of it)
			WorldLight.begin()
			local cam = Workspace.CurrentCamera
			local ch = player.Character
			local hum = ch and ch:FindFirstChildOfClass("Humanoid")
			if cam then
				cam.CameraType = Enum.CameraType.Custom
				if hum then
					cam.CameraSubject = hum
				end
				cam.FieldOfView = 70
			end
			-- (going into a Gate also starts walking: the dungeon says where you are, a moment later)
			task.delay(0.5, function()
				local ch2 = player.Character
				if HunterLive.walking and not dungeon and not (ch2 and ch2:GetAttribute("Dungeon")) then
					toast("Gates can open anywhere, at any time.", { notice = "place", key = "city", title = "YOU'RE IN THE CITY" })
				end
			end)
		end
	end

	-- every frame: the sweeps and fades, the telegraphs filling, the lock
	RunService.RenderStepped:Connect(function(dt)
		if HunterLive.walking then
			local cam=Workspace.CurrentCamera
   local ch=player.Character
   if cam and ch and cam.CameraType==Enum.CameraType.Scriptable and not Cinematics.active() and not Cinematics.returning() then
    local h=ch:FindFirstChildOfClass("Humanoid")
    if h and h.Health>0 and ch:GetAttribute("HunterLive") then
     cam.CameraSubject=h
     cam.CameraType=Enum.CameraType.Custom
    end
   end
   CombatInput.step(dt)
   hud:step(dt)
			HunterLive.stepPowers(dt)
			CombatWorld.step(dt)
			faceTarget(dt)
		end
		stepDash(dt)
	end)
	-- a bar the character carries (set by the server on spawn) until the server's own view comes
	player.CharacterAdded:Connect(function(ch)
		-- (the duel prompt on your own character is for everyone else: hidden here)
		task.defer(function()
			pcall(function()
				local root = ch:FindFirstChild("HumanoidRootPart")
				local prompt = root and root:FindFirstChild("DuelPrompt")
				if prompt and prompt:IsA("ProximityPrompt") then
					prompt.Enabled = false
				end
			end)
		end)
		hud:settle() -- (a new body: nothing of the last one's fight is on the screen)
		require(script.Parent.AttackBuffer).clear()
		task.delay(0.8, function()
			if player.Character == ch and HunterLive.walking then
				CombatInput.again() -- (the run and the guard, if their keys are still down)
			end
		end)
		local function carried()
			hud:setBar({ slots = barSlots(), opens = barState.opens })
		end
		task.defer(function()
			if ch:GetAttribute("HunterLive") then
				carried()
			end
		end)
		ch:GetAttributeChangedSignal("AbilityIdQ"):Connect(carried)
	end)

	-- the HUD keeps up with you: who you are, your Health and MP, what's near, your target
	local okWeapons, Weapons = pcall(function()
		return require(Hunter:WaitForChild("Weapons"))
	end)
	local lastManaAttr: number? = nil
	local lastIdentity = ""
	-- (the LOW HEALTH warning: under this share, once per dip, at most every 20 seconds)
	local LOW_HP = 0.3
	local lowWarned, lowWarnAt = false, -100
	-- (your own heart when you're nearly down, and quiet again once you stand or leave the walk)
	local heartOn = false
	function HunterLive.heart(ratio: number)
		if ratio >= LOW_HP and not heartOn then
			return
		end
		local okHeart, H = pcall(function()
			return require(script.Parent:WaitForChild("HitSfx")) :: any
		end)
		if okHeart then
			pcall(H.near, ratio, 0.1)
			heartOn = ratio > 0 and ratio < LOW_HP or (require(script.Parent.WorldSfx) :: any).dullness > 0
		end
	end
	-- (one tick of the walk's HUD; a tick that breaks is reported once and the next one runs:
	-- the HUD never freezes for the rest of the session)
	local hudBroke = false
	local function hudTick()
		do
			if HunterLive.walking then
				local ch = player.Character
				local hum = ch and ch:FindFirstChildOfClass("Humanoid")
				local hrp = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
				if HunterLive.handsOff then
					HunterLive.handsOff()
				end
				if hum and hum.Health <= 0 then
					hud:settle() -- (you fell: the fight is over)
				end
				if hum and hrp then
					-- (low Health: say plainly that you can die out here, and what to do; once per dip)
					local ratio = hum.Health / math.max(1, hum.MaxHealth)
					HunterLive.heart(ratio)
					if ratio > 0 and ratio < LOW_HP then
						if not lowWarned and os.clock() - lowWarnAt > 20 then
							lowWarned, lowWarnAt = true, os.clock()
							local inGate = dungeon ~= nil or ch:GetAttribute("Dungeon") ~= nil
							toast(if inGate and dungeon and dungeon.safe
								then "Fall in here and you are pulled out alive, but it counts as lost. " .. HunterLive.potionWord() .. ", back off, or pull out."
								elseif inGate
								then "Fall in here with nobody to help you up, and " .. HunterLive.fallCosts() .. ". " .. HunterLive.potionWord() .. ", back off, or pull out."
								elseif hrp.Position.X > 7000 or hrp.Position.Z < -7500 -- (the Hollow Steppe, the Shattered Sky)
								then "Nobody dies out here, you are only set back. Back off: your Health comes back."
								else "You can die out here, and " .. HunterLive.fallCosts() .. ". Back off: your Health comes back.", { level = "warning", notice = if Notices.fighting() then "fight" else "important", hold = 2.6, title = "LOW HEALTH", key = "lowhp" })
						end
					elseif ratio >= LOW_HP + 0.2 and lowWarned then
						lowWarned = false
						Notices.finish("lowhp") -- (well again: a warning that still waited for its turn has nothing to say any more)
					end
					local rank = ch:GetAttribute("Rank") or 0
					local cls = ch:GetAttribute("Class")
					-- who you are: rank, class, the weapon in your hand
					local base = ch:GetAttribute("WeaponBase")
					local key = string.format("%s|%s|%s|%s", tostring(rank), tostring(cls), tostring(base), tostring(ch:GetAttribute("WeaponStars")))
					if key ~= lastIdentity then
						lastIdentity = key
						-- (a rank that went up is a moment: client/Cinematics)
						Cinematics.seeRank(rank)
						local weapon = nil
						if okWeapons and type(base) == "string" then
							pcall(function()
								local element = ch:GetAttribute("WeaponElement")
								weapon = Weapons.label(base, ch:GetAttribute("WeaponStars") or 1, ch:GetAttribute("WeaponShiny") == true) .. (if type(element) == "string" and element ~= "none" then "  ·  " .. element else "")
							end)
						end
						hud:setIdentity({ rank = rank, class = cls, name = player.DisplayName, weapon = weapon })
						hud:setBar({ slots = barSlots(), opens = barState.opens })
					end
					-- mana: what the server last said, refilling at its rate
					local mv, mm = ch:GetAttribute("Mana"), ch:GetAttribute("ManaMax")
					HunterLive.seeFocus(ch)
					HunterLive.seeFlow(ch)
					if type(mv) == "number" and mv ~= lastManaAttr then
						lastManaAttr = mv
						seeMana(mv, mm, ch:GetAttribute("ManaRegen"))
					elseif type(mm) == "number" then
						seeMana(nil, mm, ch:GetAttribute("ManaRegen"))
					end
					hud:setVitals({
						hp = hum.Health,
						maxHp = math.max(1, hum.MaxHealth),
						mana = if cls and manaSeen.max > 0 then manaNow() else nil,
						manaMax = if cls and manaSeen.max > 0 then manaSeen.max else nil,
						potions = if dungeon and dungeon.potions ~= nil then dungeon.potions else ch:GetAttribute("Potions"),
						dodges = if ch:GetAttribute("DodgeMax") ~= nil then (dodgesLeft()) else nil,
						dodgeMax = ch:GetAttribute("DodgeMax"),
						dashCd = (Dash.cooldown()),
						blocking = ch:GetAttribute("Blocking"),
						guardCut = ch:GetAttribute("GuardCut"),
						guardLeft = if ch:GetAttribute("GuardAt") then math.max(0, (ch:GetAttribute("GuardLeft") or 0) - (workspace:GetServerTimeNow() - ch:GetAttribute("GuardAt"))) else 0,
						guardTime = ch:GetAttribute("GuardLeft"),
						combo = ch:GetAttribute("Combo"),
						status = ch:GetAttribute("Status"),
					})
					-- who is in there with you: the other Hunters whose characters are in this dungeon
					local party = nil
					local inside = ch:GetAttribute("Dungeon")
					if dungeon and inside ~= nil then
						-- (going in together: who of them is down, who is carried; dungeon.team)
						local team = {}
						for _, t in (type(dungeon.team) == "table" and dungeon.team) or {} do
							if type(t) == "table" and t.userId then
								team[t.userId] = t
							end
						end
						for _, other in Players:GetPlayers() do
							local och = if other ~= player then other.Character else nil
							if och and och:GetAttribute("Dungeon") == inside then
								local oh = och:FindFirstChildOfClass("Humanoid")
								local t = team[other.UserId]
								party = party or {}
								table.insert(party, { name = other.DisplayName, rank = och:GetAttribute("Rank"), class = och:GetAttribute("Class"), hp = if oh then oh.Health else 0, maxHp = if oh then oh.MaxHealth else 1, down = oh == nil or oh.Health <= 0 or (t ~= nil and t.state == "down"), left = HunterLive.rings.left(other.UserId), carried = och:GetAttribute("Carried") or (t and t.carried) or nil })
							end
						end
					end
					-- (personal loot: what you've taken is gone for you alone)
					hideTaken()
					-- (and the raid party that came in with you: dungeon.party, from the server)
					if dungeon and type(dungeon.party) == "table" then
						for _, a in dungeon.party do
							party = party or {}
							a.left = if a.down then HunterLive.rings.left(a.name) else nil -- (how long you have to help them up)
							table.insert(party, a)
						end
					end
					hud:setParty(party)
					-- the Gate nearest you, when you're not inside one
					local best, bd = nil, 160
					for _, snap in incidents do
						local d = (v3(snap.pos) - hrp.Position).Magnitude
						if d < bd then
							best, bd = snap, d
						end
					end
					nearest = best
                    local region=if hrp.Position.X<-2750 and hrp.Position.Z>1100 then (if hrp.Position.Z>6500 then "Kettlehorn" elseif hrp.Position.Z>3640 then "Jeju" else "Saltwind") elseif hrp.Position.X>3300 and hrp.Position.Z< -3300 then "Taipei" elseif hrp.Position.X < -3300 and hrp.Position.Z < -3300 then "Reykjavik" elseif hrp.Position.X>3300 and hrp.Position.Z>3300 then "Dubai" elseif hrp.Position.Z< -3300 then "Singapore" elseif hrp.Position.X>3300 then "Busan" elseif hrp.Position.X< -3300 then "Tokyo" elseif hrp.Position.Z>3300 then "New York" else nil
                    if (hrp.Position.X>7000 or hrp.Position.Z< -7600) and not dungeon then
                        hud:setNearby(nil) -- (the Hollow Steppe, Hunter/SteppeLand.ORIGIN, and the Shattered Sky, SkyLand.ORIGIN: their own cards say all there is to say)
                    elseif (region=="Jeju" or region=="Saltwind" or region=="Kettlehorn") and not dungeon then
                        hud:setNearby({far=true,title=if region=="Saltwind" then "Saltwind Island" else region,kind="Island arc",canRespond=false,text="Open Map to mark a way to any task. The relief boat at the pier takes you home."})
                    elseif region and not dungeon then
                        hud:setNearby({far=true,title=region,kind="Sky run and city stamps",canRespond=false,text="Map → Landmark for a stamp. Try the 10-step sky run."})
                    elseif best then
						local letter = ({ "E", "D", "C", "B", "A", "S" })[best.rank] or "?"
						hud:setNearby({
							title = if best.broke then "Dungeon Break" elseif best.red then "Red Gate" else "A Gate near you",
							kind = string.format("%s-RANK  ·  %d m", letter, math.floor(bd)),
							rank = best.rank,
							red = best.red == true,
							danger = best.broke == true or best.red == true,
							canRespond = true,
							-- (where, once, and what to do: the news line names the place again and told a Hunter to keep away)
							text = whereIs(best.label) .. (if best.broke then "Monsters are out in the street." elseif best.red then tostring(best.headline or "") else "Walk up to it to go in."),
						})
					else
						-- none near: the tracker points the way to the nearest one open anywhere in
						-- the city (most Gates open away from you), so there's always somewhere to go
						local far, fd = nil, math.huge
						for _, snap in incidents do
							local d = (v3(snap.pos) - hrp.Position).Magnitude
							if d < fd then
								far, fd = snap, d
							end
						end
						if far then
							local letter = ({ "E", "D", "C", "B", "A", "S" })[far.rank] or "?"
							local to = v3(far.pos) - hrp.Position
							local ways = { "E", "SE", "S", "SW", "W", "NW", "N", "NE" }
							local way = ways[(math.floor((math.atan2(to.Z, to.X) / (math.pi * 2)) * 8 + 0.5) % 8) + 1]
							hud:setNearby({
								far = true,
								title = if far.broke then "Dungeon Break across town" elseif far.red then "Red Gate across town" else "Nearest Gate",
								kind = string.format("%s-RANK  ·  %d m %s", letter, math.floor(fd / 10 + 0.5) * 10, way),
								rank = far.rank,
								red = far.red == true,
								danger = far.broke == true or far.red == true,
								canRespond = false,
								text = string.format("%s: head %s", tostring(far.label or "somewhere in the city"), way),
							})
						else
							hud:setNearby(nil)
						end
					end
					refreshTarget()
				end
			end
		end
	end
	task.spawn(function()
		while true do
			task.wait(0.1)
			local okTick, errTick = pcall(hudTick)
			if not okTick and not hudBroke then
				hudBroke = true
				warn("[BitLeveling] the walk's HUD failed a tick: " .. tostring(errTick))
				healthFail("walk hud", errTick)
			end
		end
	end)

	-- keys, the mouse, a controller (client/CombatInput); the HUD shows the binds of whichever
	-- the player is using
	-- (the prompts showing now, each by itself: a count went wrong when a prompt was destroyed
	-- while it showed, a crystal picked up or a Gate gone, and E never cast again)
	local promptsShown: { [any]: boolean } = {}
	ProximityPromptService.PromptShown:Connect(function(prompt)
		promptsShown[prompt] = true
		-- (the player's own interact key: Settings > Controls)
		pcall(function()
			local code = Binds.keyCode("interact")
			if code and prompt.KeyboardKeyCode ~= code then
				prompt.KeyboardKeyCode = code
			end
		end)
	end)
	ProximityPromptService.PromptHidden:Connect(function(prompt)
		promptsShown[prompt] = nil
	end)
	local function promptOnE(): boolean
		for prompt in promptsShown do
			local ok, live = pcall(function()
				return prompt.Parent ~= nil and prompt.Enabled and prompt:IsDescendantOf(Workspace) and prompt.KeyboardKeyCode == (Binds.keyCode("interact") or Enum.KeyCode.E)
			end)
			if ok and live then
				return true
			end
			if not ok or not prompt.Parent then
				promptsShown[prompt] = nil
			end
		end
		return false
	end
	CombatInput.start({
		active = function()
			-- (the long game's panel has the controls while it's open; a cutscene, while it plays)
			return HunterLive.walking and not ProgressionPanel.isOpen() and not Cinematics.blocking()
		end,
		onAction = function(action: string, data: any?)
			hudAction(action, data)
		end,
		onInput = function()
			relayout()
			menu.repaint() -- (the keys on the corner's buttons: a keyboard's or a controller's)
		end,
		promptOpen = function()
			return promptOnE()
		end,
		-- (a Gate's three cards: 1, 2, 3, or a controller's cross. UI/PowerPick)
		picking = function(): boolean
			return HunterLive.powers:asking() == true
		end,
		onPick = function(i: number): boolean
			return HunterLive.powers:key(i)
		end,
		stringOpen = function() -- (in the middle of a string: client/PlayerAnim keeps it)
			local ok, open = pcall(function()
				local str = (require(script.Parent.PlayerAnim) :: any).stringState()
				return str ~= nil and str.path ~= "" and os.clock() <= str.close
			end)
			return ok and open == true
		end,
		onSwallowed = function(input)
			-- (Studio's health block names a big layer that takes the clicks meant for blows)
			if os.clock() - (HunterLive.swallowCheck or -100) < 10 then
				return
			end
			HunterLive.swallowCheck = os.clock()
			local pos = input.Position
			local screen = combatGui.AbsoluteSize
			for _, o in playerGui:GetGuiObjectsAtPosition(pos.X, pos.Y) do
				local big = o.AbsoluteSize.X > screen.X * 0.5 and o.AbsoluteSize.Y > screen.Y * 0.5
				if big and o.Visible and (o.Active or o:IsA("GuiButton")) then
					healthFail("clicks", "a click on the world was taken by " .. o:GetFullName() .. " (it covers the screen)")
					return
				end
			end
		end,
	})
	relayout()

	-- ── THE PLAYER'S OWN CONTROLS (Settings > Controls; Hunter/Controls, client/Binds) ──
	-- a menu over the walk: the shift lock lets the mouse go while one is up
	local menuAt, menuUp = -10, false
	-- (the fight steps back under a window, and on touch its buttons go; not under the small fight menu)
	function HunterLive.handsOff()
		local top = Layers.top()
		hud:setMenu(HunterLive.menuOpen ~= nil and HunterLive.menuOpen(), top ~= nil and top.name == "FightMenu")
	end
	Layers.onChange(function()
		menuAt = -10 -- (asked anew: at once, not with the next tick)
		if HunterLive.walking then
			HunterLive.handsOff()
		end
	end)
	local function menuOpen(): boolean
		if os.clock() - menuAt < 0.2 then
			return menuUp
		end
		menuAt, menuUp = os.clock(), false
		if panel.Visible or ProgressionPanel.isOpen() or menu.isOpen() or Layers.up() then
			menuUp = true
			return true
		end
		for _, name in { "Bag", "Taxi", "CityMap", "CityBag", "Residences", "GuildMaker", "RaidOptions", "HomeBrief", "ControlsLayer" } do
			local p2 = gui:FindFirstChild(name)
			if p2 and p2:IsA("GuiObject") and p2.Visible then
				menuUp = true
				return true
			end
		end
		local cam = Workspace.CurrentCamera
		local area = if cam then cam.ViewportSize.X * cam.ViewportSize.Y else 1e6
		for _, name in { "LifeSimParty", "LifeSimGear", "MovementGui" } do
			local g = playerGui:FindFirstChild(name)
			if g and g:IsA("ScreenGui") and g.Enabled then
				local seen = 0
				for _, c in g:GetDescendants() do
					seen += 1
					if seen > 400 then
						break
					end
					if c:IsA("GuiObject") and c.Visible and c.BackgroundTransparency < 0.5 and c.AbsoluteSize.X * c.AbsoluteSize.Y > area * 0.15 then
						local up, shown = c.Parent, true
						while up and up ~= g do
							if up:IsA("GuiObject") and not up.Visible then
								shown = false
								break
							end
							up = up.Parent
						end
						if shown then
							menuUp = true
							return true
						end
					end
				end
			end
		end
		return false
	end
	HunterLive.menuOpen = menuOpen
	ShiftLock.start({ menuOpen = menuOpen, away = function(): boolean
		return hud.summaryFrame ~= nil or (hud.downPlate ~= nil and hud.downPlate.Visible) or (require(script.Parent.UI:WaitForChild("ChestPop")) :: any).up()
			or (require(script.Parent:WaitForChild("WorkBoards")) :: any).cardUp()
			-- (a phone held upright: a notice is as wide as the screen and lay across half of the button)
			or (hud.screen ~= nil and hud.screen.X < 700 and Alerts.count() > 0)
	end })
	local function controlsChanged()
		PlayerCamera.fx.fov = Binds.opt("fovFx") ~= false
		PlayerCamera.fx.lag = Binds.opt("camLag") ~= false
		PlayerCamera.fx.landShake = Binds.opt("landShake") ~= false
		local FightCam = require(script.Parent.FightCam) :: any
		FightCam.on = Binds.opt("fightCam") ~= false
		ShiftLock.setEnabled(Binds.opt("shiftLock") ~= false)
		pcall(function()
			UserInputService.MouseDeltaSensitivity = math.clamp(tonumber(Binds.opt("sensitivity")) or 1, 0.2, 3)
		end)
		-- (the HUD's key caps say the player's own keys)
		local keys = CombatHud.BINDS.keys
		keys.dodge, keys.block, keys.potion, keys.lock = Binds.label("dash"), Binds.label("block"), Binds.label("potion"), Binds.label("lock")
		keys.loadout, keys.bag, keys.help = Binds.label("loadout"), Binds.label("bag"), Binds.label("help")
		keys.mount = Binds.label("mount")
		keys.Q, keys.E, keys.R, keys.T, keys.G = Binds.label("skillQ"), Binds.label("skillE"), Binds.label("skillR"), Binds.label("skillT"), Binds.label("skillG")
		hud:teach() -- (the hints again, with the new keys)
		menu.repaint()
		pcall(relayout)
		for prompt in promptsShown do
			pcall(function()
				prompt.KeyboardKeyCode = Binds.keyCode("interact") or Enum.KeyCode.E
			end)
		end
	end
	Binds.onChange(controlsChanged)
	pcall(controlsChanged)
	-- (an open Gate draws the wind toward it: client/Wind, which the cloth leans into)
	pcall(function()
		require(script.Parent:WaitForChild("Wind")).gates = function()
			local out = {}
			for _, snap in incidents do
				if snap.pos and not snap.closing then
					local point = v3(snap.pos)
					if point then
						table.insert(out, point)
					end
				end
			end
			return out
		end
	end)
	HunterLive.controlsChanged = controlsChanged
	healthOk("skills", string.format("input on (%s), %d moves known, bar of %d", CombatInput.kind(), (function()
		local n = 0
		for _ in Abilities.byId do
			n += 1
		end
		return n
	end)(), #Abilities.SLOTS))

	-- ── the dock ──
	local Board = require(script.Parent:WaitForChild("UI"):WaitForChild("HunterBoard"))
	local Creator = require(script.Parent:WaitForChild("UI"):WaitForChild("R6Creator"))
	do
   local target,places,order,index=nil,nil,{"Forge","Market","Station","Association","Home","School","Plaza"},0
   local journal=require(script.Parent.TrailJournal)
   local itinerary=nil
   local storyRoute=nil
   local openStories
   function openStories()
        if dungeon then toast("Finish your Gate first.") return end
        local nextStory=storyRoute
        storyRoute=nil
        require(script.Parent.CityStories).open(gui,call,toast,function(name,wp,id)
            if name then
                local view,why=GuiKit.good(call("hwPlaces",{}))
                if not view then toast(why or "The way there didn't load. Try again.",C.crimsonHi) return end
                if view.city then toast("Use Taxi to return to Seoul first.") return end
                target=name
                places={[name]=wp}
                itinerary=nil
                storyRoute=id
            else target=nil end
        end,nextStory)
   end
   HunterLive.openStories=openStories
   Event.OnClientEvent:Connect(function(data)
       if type(data)=="table" and data.offDuty and HunterLive.walking and not dungeon then
           storyRoute=data.offDuty
           openStories()
       end
       -- (somebody told you where to go: a guild's own Gate, server/HunterLive/GateAccess)
       if type(data)=="table" and type(data.way)=="table" and type(data.way.at)=="table" and data.way.name and HunterLive.walking then -- (an effect has a `way` of its own: that isn't one)
           target=data.way.name
           places={[target]=Vector3.new(data.way.at[1],data.way.at[2],data.way.at[3])}
           itinerary=nil
       end
   end)
   local nav=make("TextLabel",{Name="Directions",Visible=false,Position=UDim2.fromScale(.5,.15),AnchorPoint=Vector2.new(.5,0),Size=UDim2.fromOffset(224,34),BackgroundColor3=C.panel,TextColor3=C.accentHi,TextSize=14,FontFace = F.display},gui)
   make("UICorner",{CornerRadius=Theme.round(8)},nav)
   -- (a guild's page shows the way to its hall, while you are in the city)
   require(script.Parent.UI.GuildUi).route=function() return if HunterLive.walking then HunterLive.route else nil end
   function HunterLive.route(name)
    if not name then target=nil places=nil return end
    local res,why=GuiKit.good(call("hwPlaces",{}))
    if not res then toast(why or "The way there didn't load. Try again.",C.crimsonHi) return end
    places=res.places
    target=places and places[name] and name or nil
    if not target then toast("There is no way there from here.",C.crimsonHi) end
   end
   -- (the map's button is the taxi to one you can go into; no taxi just now: the way there)
   function HunterLive.rideGate()
        local r=call("hwTravel",{to="gate"})
        if r and r.ok then toast(r.toast,C.accentHi) return end
        if r and r.error then toast(r.error,C.sub) end
        HunterLive.nearestGate()
   end
   function HunterLive.nearestGate()
        local root=player.Character and player.Character.PrimaryPart
        local closest,dist=nil,math.huge
        if root then
            for _,snap in incidents do
                if snap.pos and not snap.closing then
                    local point=v3(snap.pos)
                    local gap=(point-root.Position).Magnitude
                    if gap<dist then closest=snap dist=gap end
                end
            end
        end
        if not closest then toast("Every Gate near you is shut right now. The next one shows up on your map.",C.sub) return end
        places=places or {}
        target="Gate "..tostring(closest.id)
        places[target]=v3(closest.pos)
        toast("Follow the arrow to the Gate, then hold its button to choose your party.",C.good)
   end
   function HunterLive.ferryGuide()
    local prev=gui:FindFirstChild("FirstSteps")
    if prev then prev:Destroy() return end
    -- (the window is up at once, and says so if the answer never comes: nothing was seen till then)
    GuiKit.fetch({parent=gui,name="FirstSteps",title="City stamps",size=Vector2.new(440,500),zIndex=95},function()
        local res,why=GuiKit.good(call("hwPlaces",{}))
        if res and not res.places then return nil,"Open this guide when you are outside." end
        return res,why
    end,function(res)
    local done,total=journal.count(if res.city=="Jeju" then journal.island else journal.cities)
    local w=GuiKit.window({parent=gui,name="FirstSteps",title=if res.city=="Jeju" then "Jeju trails" else "City stamps",sub=done.." of "..total.." found",size=Vector2.new(440,500),zIndex=95})
    local frame,list=w.frame,w.body
    local options=if res.city=="Jeju" then {
     {"Village","The camp","The village above the pier. The doctor and the squads are here."},
     {"Orchard","The Orchard Grandfather","East from the village, up through the tangerine terraces."},
     {"Lava tube","The Dragon's Throat","West along the coast, then in at the south mouth. A heartstone lies in the middle."},
     {"Dawn Crown","The Dawn Crown","The ring of cliffs in the east. A heartstone lies in its bowl."},
     {"Falls","The Falls Grandfather","The north cliffs. Steps go down to the sea beside the water."},
     {"Cape light","The cape light","The far west. Keep the lamp lit and the ash is seen sooner."},
     {"Crater","The crater","Up the stair, when the seal breaks."}
    } elseif res.city=="Saltwind Island" then {
        {"Camp","The camp","The town square above the pier. The doctor and the squads are here."},
        {"Glass Gate","The Glass Gate","The mouth of the nest, under the mountain. Shut until enough tasks are done."},
        {"Glasswood","The Glasswood","East: the forest the swarm turned to glass. A brood sits in the middle of it."},
        {"Lighthouse","The lighthouse cape","South-east, along the chalk cliffs. The keeper's house is by the light."},
        {"Salt flats","The salt flats","West, over the rope bridge: eggs between the pans."},
        {"Gull Hill","The radio mast","The hill at the west end of the flats."},
        {"The Marigold","The Marigold","Aground on the sand bar south of the drowned town. Cover her crew."},
        {"Gorge","The gorge","North from the drowned town, along the stream, to the foot of the cliffs."},
        {"Hive cliffs","The hive cliffs","North-west. One ledge goes up the face, over a rope bridge."},
        {"Peak","The rim","All the way round the mountain and up. The old watch left something there."}
    } elseif res.city=="Kettlehorn" then {
        {"Black Sand","The black sand","The camp above the pier. The doctor and the squads are here."},
        {"The Boilover","The Boilover","West of the pier. A wave of lava, turned to stone. Walk under it."},
        {"The Skillet","The Skillet","A crust over the lava. The second step breaks it, so keep moving."},
        {"The Organ","The Organ","Stone columns, tall and short. When the mountain breathes in, get on a tall one."},
        {"The Glasswood","The Glasswood","A forest that burned to glass. The ash hides what walks in it."},
        {"The Whistles","The Whistles","Hot springs. Stand on one when it hisses, and it throws you up."},
        {"The Long Pour","The Long Pour","The river of lava. Ice turns it to rock for a while."},
        {"Lowharbor","Lowharbor","A stone town in the north that lay under the sea."},
        {"The Kettle","The Kettle","The crater, at the end of the way up. There's a drum in it."}
    } elseif res.city then {
     {"Home","Visit your home or guild","Find the banners by the guild entrance and use the door."},
     {"Landmark","Explore "..res.city,"Follow the road past the plaza to collect a city stamp."},
     {"Overlook","Collect a sky stamp","Go east from the plaza. Take the lit stairs on the south side."},
     {"Promenade","Explore the side streets","From the plaza, walk east. Turn left or right at the colored paving."},
     {"Course","Try the sky run","Jump on the lit steps in order. Reach all 10 to finish."},
     {"Forge","Find the forge","Look for the little workshop by the road."}
    } else {
     {"Plaza","Take a first walk","Tap here. Follow the arrow until it says Arrived."},
     {"Ferry","The Ferry Harbor","The board shows when the next island opens. Relief boats leave from here."},
     {"Radio","Tune to channel 30","The radio between the lanterns at the Ferry Harbor. Open the journal beside it to listen.",if res.places.Radio and (res.places.Radio-player.Character:GetPivot().Position).Magnitude<=12 then "listen" else nil},
     {"Crossing","Night crossing  •  1–6","The receiver on the harbor deck. A player who finished Saltwind can start the bell game."},
     {"Forge","Find the forge","Head to the workshop to see what you can make."},
     {"Association","Learn about Hunters","Gates lead to monster fights. Start with E rank when you are ready."},
     {"Market","Explore Market Street","Visit the lanterns and find the stalls."}
    }
    table.insert(options,{"Station","Travel somewhere new","Use the station prompt."})
    local step=res.tide
    if step then
     if step.near and step.key=="Beacon" then
      table.insert(options,1,{step.key,"Green, gold, gold",step.hint,"Green"})
      table.insert(options,1,{step.key,"Gold, green, green",step.hint,"Gold"})
     else
      table.insert(options,1,{step.key,step.title,step.hint,if step.near then "read" else nil})
     end
    end
    local n=0
    for i,row in options do
     if not res.places[row[1]] then continue end
     n+=1
     GuiKit.row({parent=list,order=i,title=row[2],sub=row[3],open=true,onClick=function()
      if row[4] then
       frame:Destroy()
       local reply=call("hwPlaces",{tide=row[1],pattern=row[4]})
       toast(reply and (reply.note or reply.error) or "Try again.")
       return
      end
      places,target=res.places,row[1]
      frame:Destroy()
     end})
    end
    -- (never a page with nothing on it)
    if n==0 then
     GuiKit.empty(list, "The places worth a visit go here. None is marked in this part of the city.", 1, { "Open the map", function() w.close() HunterLive.menu.press("map") end })
    end
    end)
   end
   place("map", function()
    local bag=gui:FindFirstChild("CityBag")
    if bag then bag:Destroy() end
    local old=gui:FindFirstChild("CityMap")
    if old then old:Destroy() return end
    -- (the window is up at once, and says so if the answer never comes: UI/Kit fetch)
    GuiKit.fetch({parent=gui,name="CityMap",title="Map",size=Vector2.new(480,640),zIndex=80},function()
        local r,why=GuiKit.good(call("hwPlaces",{}))
        if not r or not r.places then return nil,why end
        -- (opened while you get back on your feet: it waits for you. It used to be gone without a word)
        local by=os.clock()+6
        local function up() return player.Character and player.Character:FindFirstChild("HumanoidRootPart") end
        while not up() and os.clock()<by do task.wait(.1) end
        if not up() then return nil,"You're getting back on your feet. Try again in a moment." end
        return r
    end,function(res)
    places=res.places
    local order=if res.city=="Saltwind Island" then {"Station","Camp","Glass Gate","Glasswood","Lighthouse","Salt flats","Gull Hill","The Marigold","Gorge","Hive cliffs","Fallen crown","Peak"} elseif res.city=="Jeju" then {"Station","Village","Orchard","Dawn Crown","Crescent beach","Pony pasture","Falls","Lava tube","Cape light","Divers' cave","Crater"} elseif res.city=="Kettlehorn" then {"Station","Black Sand","The Boilover","The Skillet","The Organ","The Glasswood","The Whistles","The Long Pour","Lowharbor","The Kettle"} elseif res.city then {"Station","Landmark","Overlook","Promenade","Forge","Plaza","Course","Finish"} else order
    if target and not places[target] then target=nil end
    local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    if not root or not dock.Visible then return end
    local here=root.Position
    local w=GuiKit.window({parent=gui,name="CityMap",title=res.city or "Seoul",sub="Press a place to follow the way there",size=Vector2.new(480,640),zIndex=80})
    local frame,list,Z=w.frame,w.body,w.body.ZIndex+1
    local plot=make("Frame",{Name="Plot",Size=UDim2.new(1,0,0,216),BackgroundColor3=C.panelLo,BorderSizePixel=0,ClipsDescendants=true,LayoutOrder=1,ZIndex=Z},list)
    GuiKit.corner(8).Parent=plot
    local size=10
    for i=1,7 do
        for _,horizontal in {false,true} do
            make("Frame",{Position=if horizontal then UDim2.fromScale(0,i/8) else UDim2.fromScale(i/8,0),Size=if horizontal then UDim2.new(1,0,0,1) else UDim2.new(0,1,1,0),BorderSizePixel=0,BackgroundColor3=C.panelHi,ZIndex=Z},plot)
        end
    end
    make("TextLabel",{Name="North",Position=UDim2.fromOffset(8,4),Size=UDim2.fromOffset(60,16),BackgroundTransparency=1,Text="NORTH",FontFace=F.displayMed,TextSize=12,TextColor3=C.sub,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=Z+1},plot)
    for _,v in places do size=math.max(size,math.abs(v.X-here.X),math.abs(v.Z-here.Z)) end
    if not res.city then
        for _,snap in incidents do
            if not snap.closing then
                local point=v3(snap.pos)
                size=math.max(size,math.abs(point.X-here.X),math.abs(point.Z-here.Z))
            end
        end
    end
    -- (two places close by don't lie on each other, nor on you: the later one steps aside)
    local set={Vector2.zero}
    local function pin(v,t,color)
     local at=Vector2.new(195*(v.X-here.X)/size,90*(v.Z-here.Z)/size)
     if t~="" then
      for try=0,24 do
       local a,r=try*2.4,try*3.2
       local p=Vector2.new(math.clamp(at.X+math.cos(a)*r,-196,196),math.clamp(at.Y+math.sin(a)*r,-92,92))
       local free=true
       for _,q in set do if (p-q).Magnitude<27 then free=false break end end
       if free or try==24 then at=p table.insert(set,p) break end
      end
     end
     local b=make("TextButton",{Name="Pin",Text=t,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.new(.5,math.floor(at.X),.5,math.floor(at.Y)),Size=UDim2.fromOffset(24,24),BackgroundColor3=color or C.panelHi,FontFace=F.display,TextSize=13,TextColor3=C.text,ZIndex=Z+2},plot)
     make("UICorner",{CornerRadius=UDim.new(1,0)},b)
     return b
    end
    if not res.city then
        for _,snap in incidents do
            if snap.closing then continue end
            local pt=v3(snap.pos)
            local marker=pin(pt,({"E","D","C","B","A","S"})[snap.rank] or "?",if snap.broke then Theme.dim.red else Theme.dim.violet)
            marker.Activated:Connect(function()
                target="Gate "..tostring(snap.id)
                places[target]=pt
                w.close()
            end)
        end
    end
    -- (your friends: gold, with their first letter; pressed, the way to them)
    local mates=if HunterLive.friendMarks then HunterLive.friendMarks.list() else {}
    for _,f in mates do
        if not f.at then continue end
        local dot=pin(f.at,string.upper(utf8.char(utf8.codepoint(f.name,1))),Theme.dim.gold)
        dot.Name,dot.TextColor3,dot.ZIndex="Friend",Theme.tint.gold,Z+3
        make("UIStroke",{Color=Theme.tint.gold,Thickness=1.5},dot)
        dot.Activated:Connect(function()
            target=HunterLive.friendMarks.follow(f.id)
            places[target]=f.at
            w.close()
        end)
    end
    -- (you, in the middle: always over the rest)
    local me=pin(here,"",C.accent)
    me.Size=UDim2.fromOffset(12,12) me.ZIndex=Z+3 me.Active=false me.Interactable=false
    make("UIStroke",{Color=C.text,Thickness=2},me)
    -- the ways to get about, then the places
    local go=make("Frame",{Name="Go",BackgroundTransparency=1,Size=UDim2.new(1,0,0,44),LayoutOrder=2,ZIndex=Z},list)
    for i,e in {{"taxi","Taxi and ferry",function() HunterLive.openTaxi() end},{"home","Home and guild",function() HunterLive.openHome() end},{"gate","Nearest Gate",function() HunterLive.rideGate() end}} do
        GuiKit.button({name="Go_"..e[1],text=e[2],plain=true,style="secondary",textSize=13,size=UDim2.new(1/3,if i==3 then 0 else -6,1,0),position=UDim2.fromScale((i-1)/3,0),zIndex=Z,parent=go,onClick=function()
            w.close()
            e[3]()
        end})
    end
    for i,name in order do
     local point=places[name]
     if not point then continue end
     local function route() target=name w.close() end
     pin(point,tostring(i)).Activated:Connect(route)
     GuiKit.row({parent=list,order=20+i,title=i.."  "..name,value=math.floor((here-point).Magnitude).." m",height=44,selected=target==name,onClick=route})
    end
    for i,f in mates do HunterLive.friendMarks.row(list,2+i,f,w.close) end
    end)
   end)
   dock:GetPropertyChangedSignal("Visible"):Connect(function()
    local map=gui:FindFirstChild("CityMap")
    if map and not dock.Visible then map:Destroy() end
    local guide=gui:FindFirstChild("FirstSteps")
    if guide and not dock.Visible then guide:Destroy() end
    local desk=gui:FindFirstChild("TravelDesk")
    if desk and not dock.Visible then desk:Destroy() end
   end)
   task.spawn(function()
    while gui.Parent do
     task.wait(.12)
     nav.Visible=false
     if not HunterLive.walking or dungeon then target=nil index=0 continue end
     local cam=Workspace.CurrentCamera
     local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
     -- (a friend walks about: the way there goes with them, and ends once you're there)
     if target and places and HunterLive.friendMarks then
      local on,moved=HunterLive.friendMarks.track(target,places)
      if not on then target=nil elseif moved then itinerary=nil end
     end
     if target and places and places[target] and root and cam and not player.Character:GetAttribute("AtHome") then
      if not itinerary or itinerary.goal~=target or itinerary.places~=places then itinerary=journal.route(places,target,root.Position) end
      local pt,via=places[target],false
      if itinerary then pt,via=journal.nextPoint(itinerary,root.Position) end
      local delta=pt-root.Position
      if via then delta*=Vector3.new(1,0,1) end
      local dir=cam.CFrame:VectorToObjectSpace(delta*Vector3.new(1,0,1))
      local oct=math.floor(math.atan2(dir.X,-dir.Z)*4/math.pi+.5)%8+1
      nav.Text=if not via and delta.Magnitude<14 then target.."  •  Arrived" else ({"↑","↑ →","→","↓ →","↓","← ↓","←","← ↑"})[oct].."   "..(if via then "Trail" else target).."   "..math.floor(delta.Magnitude).." studs"
      nav.Visible=true
     end
    end
   end)
  end
   game:GetService("ProximityPromptService").PromptTriggered:Connect(function(prompt,who)
       if who==player and prompt.Name=="MetroRoutes" and HunterLive.walking and not dungeon and HunterLive.openTaxi then
           HunterLive.openTaxi()
       elseif who==player and prompt.Name=="TowerWarBoard" and HunterLive.walking and not dungeon and gui.Parent then
           require(script.Parent.UI.GuildWar).open(gui,call,toast)
       elseif who==player and prompt.Name=="CourtEntrance" and HunterLive.walking and not dungeon and gui.Parent then
           require(script.Parent.UI.Residences)(gui,call,HunterLive.route,toast)
       end
   end)
   HunterLive.openHome=function()
       require(script.Parent.UI.Residences)(gui,call,HunterLive.route,toast)
   end

    place("bag", function()
        -- (v-grips) the one Gear page (MORE, then Gear), in the city and in a Gate
        if HunterLive.openGear then HunterLive.openGear() else require(script.Parent.UI.CityBag).toggle(gui,call) end
    end)
    dock:GetPropertyChangedSignal("Visible"):Connect(function()
        local bag=gui:FindFirstChild("CityBag")
        if bag and not dock.Visible then bag:Destroy() end
        local titles=gui:FindFirstChild("CityTitles")
        if titles and not dock.Visible then titles:Destroy() end
    end)

    -- (the B key and the dock's INVENTORY open the same bag)
    HunterLive.openBag = function()
        HunterLive.newGear = false
        if HunterLive.openGear then HunterLive.openGear() else require(script.Parent.UI.CityBag).toggle(gui,call) end
    end
	-- THE TAXI (server: hwTravel): the city's stops, and home once you have one. A tap takes you
	-- there; not in a Gate, a duel or a fight.
	local taxi: any = nil
	local function closeTaxi()
		if taxi and taxi.frame.Parent then
			taxi.close()
		end
	end
	local function openTaxi()
		if taxi and taxi.frame.Parent then
			closeTaxi()
			return
		end
		local w: any
		w = GuiKit.window({ parent = gui, name = "Taxi", title = "Taxi and ferry", sub = "Free, and it takes you straight there", size = Vector2.new(440, 560), zIndex = 90, onClose = function()
			if taxi == w then
				taxi = nil
			end
		end })
		taxi = w
		local function fill()
			w.guard.loading()
			local res = call("hwTravel", { list = true })
			if taxi ~= w then
				return
			end
			w.clear()
			if type(res) ~= "table" or res.ok == false then
				GuiKit.failed(w.body, 1, (type(res) == "table" and res.error) or "No taxi came.", function()
					task.spawn(fill)
				end)
				return
			end
			local wait = tonumber(res.wait) or 0
			if wait > 0 then
				GuiKit.note(w.body, string.format("The next taxi comes in %d seconds.", wait), 0)
			end
			-- (each place its own sign: twelve rows of words were a list to read, not a map)
			local SIGN = { gate = "act.gate", home = "act.house", hq = "tab.ranks", plaza = "act.tv", market = "act.shop", guild = "act.flag", bridge = "act.run", park = "act.leaf", southbank = "act.house", newtown = "act.tool", ferry = "tab.light", saltwind = "tab.light", jeju = "tab.light", harbor = "tab.work", hillside = "act.house" }
			for i, st in res.stops or {} do
				GuiKit.row({ parent = w.body, icon = SIGN[st.id] or "tab.city", name = "Stop_" .. tostring(st.id), order = i, title = tostring(st.name), sub = tostring(st.line or ""), color = if st.id == "home" then C.good elseif st.closed then C.sub elseif st.island then C.accentHi else nil, value = if st.closed then "Closed" else nil, valueColor = C.sub, open = not st.closed, onClick = function()
					local r = call("hwTravel", { to = st.id })
					if r and r.ok then
						w.close()
						toast(r.toast or ("The taxi drops you off: " .. tostring(st.name) .. "."), C.accentHi)
					else
						toast((r and r.error) or "No taxi right now.", C.crimsonHi)
					end
				end })
			end
			GuiKit.section(w.body, "Story", 100)
			GuiKit.row({ parent = w.body, name = "FerryStory", order = 101, title = "The missing ferry", sub = "Where to look, and what you found so far", open = true, onClick = function()
				w.close()
				HunterLive.ferryGuide()
			end })
		end
		task.spawn(fill)
	end
	HunterLive.openTaxi = openTaxi
	-- STORIES AND BATTLES: who to meet, and the city's battles, which are joined from their own prompt
	-- while one is on (client/WarDesk, client/CrownFront) and started from here
	place("whatson", function()
		local w
		w = GuiKit.window({ parent = gui, name = "CityBattles", title = "Stories and battles", size = Vector2.new(440, 420), zIndex = 90 })
		GuiKit.section(w.body, "Stories", 1)
		GuiKit.row({ parent = w.body, order = 2, title = "City stories", sub = "Someone to meet, and what came of it", open = true, onClick = function()
			w.close()
			HunterLive.openStories()
		end })
		GuiKit.section(w.body, "Battles, for anyone in this city", 3)
		GuiKit.row({ parent = w.body, order = 4, title = "Street war", sub = "Fight rogue Hunters for a district", open = true, onClick = function()
			w.close()
			require(script.Parent.WarDesk).open(gui, call, toast)
		end })
		GuiKit.row({ parent = w.body, order = 5, title = "Defend the city", sub = "The Old Crowns attack three districts", open = true, onClick = function()
			w.close()
			require(script.Parent.CrownFront).on(gui, fxRoot, call, toast, sound, { open = true })
		end })
	end)
	-- (Hunter work: missions, the Big Hunt, travel and friends, crystals: client/WorkBoards)
	-- MAIN MENU: out of the city, back to the title (App sets HunterLive.toMainMenu)
	-- the keys and the camera, from the walk too (UI/Settings' Controls sheet)
	local function changeKeys()
		if gui:FindFirstChild("ControlsLayer") then
			return
		end
		local layer = make("Frame", { Name = "ControlsLayer", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.new(1, -24, 1, 0), BackgroundTransparency = 1, ZIndex = 60 }, gui)
		make("UISizeConstraint", { MaxSize = Vector2.new(520, 4000) }, layer)
		local ok, err = pcall(function()
			local Settings = require(script.Parent:WaitForChild("UI"):WaitForChild("Settings")) :: any
			Settings.openControls(nil, layer, {
				save = function(diff)
					call("setSetting", { key = "controls", value = diff })
				end,
				onClosed = function()
					task.delay(0.4, function()
						layer:Destroy()
					end)
				end,
			})
		end)
		if not ok then
			layer:Destroy()
			warn("[BitLeveling] the controls sheet failed: " .. tostring(err))
		end
	end
	-- (every key on one page, UI/AllKeys: F1, this menu and the fight's)
	HunterLive.openKeys = function()
		(require(script.Parent.UI:WaitForChild("AllKeys")) :: any).toggle(gui, { change = changeKeys })
	end
	place("keys", HunterLive.openKeys)
	place("title", function()
		closeTaxi()
		if HunterLive.toMainMenu then
			HunterLive.toMainMenu()
		else
			call("hwWalk", { on = false })
		end
	end)
	place("life", function()
		HunterLive.goLife()
	end)
	-- the long game: the Hunter Level, the constellation, mastery, titles (client/UI/ProgressionPanel)
    -- (the guilds, and how to make your own: UI/GuildSheet, UI/GuildFound)
    place("guild", function()
        local G=require(script.Parent.UI.GuildUi) :: any
        G.house=HunterLive.openHome
        if G.openGuild then G.openGuild() end
    end)
    place("moves", function() HunterLive.openLoadout() end)
    place("strings", function() (require(script.Parent.UI.StringsHud) :: any).toggle(player.Character and player.Character:GetAttribute("WeaponFamily")) end)
	-- CLASS AND SKILLS: your class and what comes next, the skill tree, your moves: three pages under
	-- one row of tabs (client/UI/PageTabs), each still on its own key
	local PageTabs = require(script.Parent.UI:WaitForChild("PageTabs"))
	function HunterLive.openLeveler(tab: string?)
		(require(script.Parent.UI:WaitForChild("LevelerPanel")) :: any).open(gui, { call = call, toast = toast, tab = tab, onSpend = function()
			ProgressionPanel.open(gui, { call = call, toast = toast, input = CombatInput.kind(), onView = seeRecord, tab = "build" })
		end })
	end
	local classPages = PageTabs.new(gui, { name = "ClassPages", tabs = {
		{ id = "class", title = "Class", name = "LadderPanel", key = "upgrade", open = function()
			local open = (require(script.Parent:WaitForChild("Movement")) :: any).openPanel
			if open then
				open(gui)
			else -- (flight and the rest couldn't start: the page itself still can)
				(require(script.Parent.UI:WaitForChild("LadderPanel")) :: any).open(gui, { call = call, toast = toast, onTrial = HunterLive.goLife })
			end
		end, close = function()
			(require(script.Parent.UI:WaitForChild("LadderPanel")) :: any).close()
		end },
		{ id = "tree", title = "Skill tree", name = "ProgressionPanel", key = "progress", open = openProgress, close = ProgressionPanel.close },
		{ id = "moves", title = "Moves", name = "Loadout", key = "loadout", open = function()
			HunterLive.openLoadout()
		end, close = function()
			panel.Visible = false
		end },
		-- (the Leveler's own page: docs/LEVELER.md)
		{ id = "leveler", title = "Leveler", name = "LevelerPanel", when = function()
			return type(prog) == "table" and (prog.leveler == true or prog.heir == true)
		end, open = function()
			HunterLive.openLeveler()
		end, close = function()
			(require(script.Parent.UI:WaitForChild("LevelerPanel")) :: any).close()
		end },
	} })
	-- (K: whichever of the three is up, the same key closes it)
	HunterLive.openProgress = function()
		if classPages.at() then
			classPages.closed()
		else
			openProgress()
		end
	end
	-- (the class page's own way to the choice of a subclass, and the Monarch it leads to)
	HunterLive.openTree = function()
		HunterLive.chooseNext = true
		classPages.open("tree")
	end
	progDock = place("skills", function()
		classPages.open()
	end, {
		-- (what waits for you there)
		say = function(): string?
			local n = type(prog) == "table" and tonumber(prog.available) or 0
			return if n > 0 then string.format("%d %s to spend", n, if n == 1 then "point" else "points") else nil
		end,
	})
	paintProgDock()

	-- FRIENDS: your party (who's with you, who you could ask, their odds), the players here, and the
	-- friends to bring in
	local friendPages = PageTabs.new(gui, { name = "FriendPages", tabs = {
		{ id = "party", title = "Party", name = "PartySheet", open = function()
			(require(script.Parent.UI:WaitForChild("PartySheet")) :: any).open(gui, call, { toast = toast, currency = "million won" })
		end, close = function()
			(require(script.Parent.UI:WaitForChild("PartySheet")) :: any).close()
		end },
		{ id = "here", title = "Players here", name = "Together", open = function()
			require(script.Parent.UI:WaitForChild("Together")).open(gui, call, toast)
		end, close = function()
			gui.Together:Destroy()
		end },
		{ id = "invite", title = "Invite", name = "TravelDesk", match = function(f)
			return f:GetAttribute("Mode") == "friends"
		end, open = function()
			require(script.Parent.TravelDesk)(gui, make, call, C, player, toast, "friends")
		end, close = function()
			gui.TravelDesk:Destroy()
		end },
	} })
	place("friends", function()
		friendPages.open()
	end)
	-- (opening Gates, dropping weapons and chests to test with: the mod menu's Gates and Gear tabs, UI/AdminMenu)
	-- the rest of the menu: what has a key of its own, and what only the fight menu shows
	-- (every beast and ride there is, bought and called in one window: UI/StableUI)
	function HunterLive.openStable()
		(require(script.Parent.UI:WaitForChild("StableUI")) :: any).open({ gui = gui, call = call, toast = toast })
	end
	place("ride", HunterLive.openStable)
	-- (a Gravecaller's: who walks with them; client/UI/Barrow)
	local Raised = require(script.Parent:WaitForChild("Raised")) :: any
	Raised.wire({ gui = gui, call = call, toast = toast, hud = function()
		return HunterLive.hud
	end })
	;(require(script.Parent:WaitForChild("Heir")) :: any).wire({ call = call, toast = toast, hud = function()
		return HunterLive.hud
	end })
	place("barrow", Raised.open, { showInMenu = Raised.mine, dot = Raised.waiting })
	place("work", function()
		require(script.Parent.WorkBoards).open(call)
	end)
	place("news", function()
		Board.open(gui, call, nil, { tab = if Notices.unread > 0 then "you" else nil })
	end, { dot = function()
		return Notices.unread > 0
	end })
	place("settings", function()
		HunterLive.openSettings()
	end, { showInMenu = function()
		return HunterLive.openSettings ~= nil
	end })
	-- the fight menu's own: a potion, and the way out
	place("potion", function()
		hudAction("potion")
	end, {
		label = function()
			local ch = player.Character
			local n = if dungeon and dungeon.potions ~= nil then dungeon.potions else ch and ch:GetAttribute("Potions")
			return string.format("Potion (%d)", tonumber(n) or 0)
		end,
	})
	-- (a fight in the street: the whole menu is one more press away)
	place("more", menu.open, { fightShow = function(v)
		return v.inGate ~= true
	end })
	local outArmed = -10
	place("pullout", function()
		if (dungeon and dungeon.state == "won") or os.clock() - outArmed < 3 then
			outArmed = -10
			menu.close()
			hudAction("leave")
		else
			outArmed = os.clock()
			menu.refresh(true)
			task.delay(3.1, function()
				menu.refresh(true)
			end)
		end
	end, {
		fightShow = function(v)
			return v.inGate == true and v.duel ~= true and v.exitLocked ~= true
		end,
		fightTone = function(v)
			return if v.cleared then "main" else nil
		end,
		label = function()
			if dungeon and dungeon.state == "won" then
				return "Exit the Gate"
			end
			return if os.clock() - outArmed < 3 then "Press again to pull out" else "Pull out of the Gate"
		end,
	})
	menuData.fighting = function(): boolean
		local ch = player.Character
		return (tonumber(ch and ch:GetAttribute("CombatUntil")) or 0) > Workspace:GetServerTimeNow() or (target ~= nil and target.locked == true)
	end
	menuData.who = function(): any
		local ch = player.Character
		return {
			name = player.DisplayName,
			class = ch and ch:GetAttribute("Class"),
			rank = ch and ch:GetAttribute("Rank"),
			level = type(prog) == "table" and prog.level or nil,
			into = type(prog) == "table" and prog.into or nil,
			need = type(prog) == "table" and prog.need or nil,
			crystals = ch and ch:GetAttribute("Crystals"),
		}
	end
	menuData.fight = function(): any
		local d = dungeon
		local party = hud.s.party or (d and d.party)
		if not d then
			local t = target
			return { title = "In the street", objective = if t and t.locked then "Bring down " .. tostring(t.name or "your target") .. "." else "Fight, or get clear.", party = party }
		end
		local room = d.room
		return {
			inGate = true,
			rank = d.rank,
			kind = d.kind,
			duel = d.kind == "duel",
			exitLocked = d.exitLocked,
			title = tostring(d.title or "The Gate"),
			objective = tostring(d.objective or "Clear the room."),
			left = if room and tonumber(room.left) and room.left > 0 then string.format("%d left", room.left) else nil,
			cleared = d.state == "won",
			party = party,
		}
	end
	-- Restore a raid entered before this client finished loading.
	task.defer(function()
		local ch = player.Character
		if ch and ch:GetAttribute("Dungeon") and not dungeon then
			call("dungeonEnter", {})
		end
	end)
	local _ = Config
end

return HunterLive
