--[[
	THE LIVE WORLD (BitLeveling): Gates that open in a real 3D city on the server, in real
	time, for everyone on it at once. Players walk that city as their own R6 character.

	The same Engine/HunterWorld code that runs a life's years runs these incidents, on a clock:
	a Gate appears at one of the city's sites, people notice it (or don't), police tape it off,
	the Association's measurement team arrives, a raid goes in, and it's cleared or it breaks.
	A break lets real monsters out into the streets; civilians flee, freeze, shelter or film;
	Hunters fight. A player who is there can respond: that puts the incident into their life as
	a card. A player whose character is brought down by a monster takes the injury in their life.

	Multiple incidents can run at once (Config.hunterLive.maxIncidents). Everything is decided
	on the server; clients only draw it (client/HunterLive.luau) and ask (handlers below).

	Handlers (Request remote): hwLive, hwBoard, hwWalk, hwRespond, hwHelp, hwPickup,
	                           hwSkillBar, r6Get, r6Save, r6Hair; and the long game's (Hunter
	                           Level, the constellation, mastery, titles: server/HunterLive/
	                           Progress.luau) hwProg, hwProgChart, hwProgRelease, hwProgTitle
	Remote event Remotes.HunterLive: server -> client { incidents }, { fx }, { walk }, { bar },
	                                                  { cooldown = { slot, left, id }, mana = { cur, max, regen } },
	                                                  { noMana = { slot, need, have } },
	                                                  { prog = { level, xp, gain, levelUp, titles, mastery, view } }
	                                 client -> server "attack", "skill" { slot, aim? = { x, y, z } },
	                                                  "bossGame" (a boss moment's PUSH tap: server/
	                                                  HunterLive/BossGames; while blades are locked an
	                                                  "attack" is a tap too, and a blow can strike a
	                                                  lit weak point or a power crystal)
	A walking Hunter's character carries Mana, ManaMax, ManaRegen (refreshed every second) and
	Ability<slot>, AbilityId<slot>, Cooldown<slot>, Element<slot> for each slot.

	MOVES (Hunter/Abilities.luau, over 700 of them): a skill bar of five slots (Q E R T, G the
	ultimate). The server checks the class, the unlocking skill, the rank against the move's
	tier, the cooldown and the mana (a pool by rank), waits out the cast time (everyone sees it
	gather), then resolves the move by its kind, clamping every reach, and tells everyone to draw it:
		{ fx = "abilityCast", ability, element, tier, slot, player, at, cast, floor }
		{ fx = "ability", ability, element, kind, shape, tier, slot, player (UserId), rank, at, dir, floor,
		  radius?, range?, duration?, to?, from?, target?, targets? (points the effect lands on:
		  the monsters hit, or each projectile's end), healed? / allies? (players it reached),
		  hits, style? (a construct's look) }
		{ fx = "abilityTick", ability, player, at, to?, hit?, targets?, done? }  (constructs
		  moving and striking, a thunderstorm's bolts)
	client/SkillFx draws them. A blow that lands on a monster:
		{ fx = "dmg", at, amount, kind = "monster", crit?, element? (the blow's: the weapon's, the
		  move's, a burn's; never "none"), targetId (the struck monster's model carries the same
		  number as its MonsterId attribute) }
	A weapon buff going off (Hunter/WeaponBuffs; the combos between moves draw this way too):
		{ fx = "proc", kind (burst, chain, slash, mark, heal, shield, execute, echo), element?,
		  at = { x, y, z } | from = { x, y, z }, to = { x, y, z }, rank (1..6), player (UserId),
		  combo? (aerial, shatter, spread: a combo between moves, drawn as that proc) }
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local InsertService = game:GetService("InsertService")
local Workspace = game:GetService("Workspace")

local Map = require(script:WaitForChild("Map"))
local Npcs = require(script:WaitForChild("Npcs"))
local MonsterAI = require(script:WaitForChild("MonsterAI"))
-- dungeons a Hunter walks into and fights through (a raid is not a menu)
local Dungeon = require(script:WaitForChild("Dungeon"))
local Arena = require(script:WaitForChild("Arena"))
-- the long game: XP and Hunter Level, the constellation, mastery, titles (it alone grants them)
local Progress = require(script:WaitForChild("Progress"))
-- (city events: breaks in waves, world bosses, Gate storms, mana surges, Red Gate alarms)
local Events = require(script:WaitForChild("Events"))
-- when and where the next Gate opens: quiet spells and bursts, a third near someone walking
local Pacing = require(script:WaitForChild("Pacing"))
-- what the city's news says at each stage of a Gate (pools by rank, place, mode, red, break)
local Broadcasts = require(script:WaitForChild("Broadcasts"))
-- the life's own home, walked into from its front door on the South Bank (bigger at every tier)
local PlaceRooms = require(script:WaitForChild("PlaceRooms"))
-- the taxi: the quick way between the city's stops (and home)
local Travel = require(script:WaitForChild("Travel"))
-- (NPC teammates that fight like Hunters: server/HunterLive/Allies)
local AlliesLib = require(script:WaitForChild("Allies"))
local NpcHuntersLib = require(script:WaitForChild("NpcHunters"))
local GuildWarsLib = require(script:WaitForChild("GuildWars"))
local KillersLib = require(script:WaitForChild("Killers"))

local HunterLive = {}

local DAY = 9 -- seconds of real time for a day of a Gate's life
-- (the one damage model: Hunter/Scaling. Up here, not in install: install has no room for more locals)
local Scaling = require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("Scaling")) :: any
local RANK_HP = { [0] = 100, 160, 260, 420, 700, 1100, 2000 } -- (Hunter/Scaling.RANK_HP)
local RANK_SPEED = { [0] = 16, 18, 19, 20, 22, 24, 28 }
local RANK_DMG = { 14, 26, 50, 95, 170, 380 }
local CRYSTAL_PAY = { 1, 2, 4, 9, 20, 60 } -- million won a crystal, by the monster's rank

-- (constants of install's, out here because one function can hold only 200 locals)
-- a compass word for a way across the city (north is -Z)
local COMPASS = { "east", "south-east", "south", "south-west", "west", "north-west", "north", "north-east" }
-- (admins, Studio) A GOOD CHEST at your feet: a chest of a grade, only you can open it, with
-- money, a weapon of two stars or more and the Forge's spoils (HW.chestResult). It goes after
-- two minutes if nobody opens it.
local CHEST_COLORS = { Color3.fromRGB(196, 214, 230), Color3.fromRGB(120, 220, 150), Color3.fromRGB(110, 180, 255), Color3.fromRGB(170, 120, 255), Color3.fromRGB(255, 190, 80), Color3.fromRGB(255, 96, 96) }
-- COMBOS BETWEEN MOVES (for moves and weapon blows alike; never on another Hunter):
--   launch, then aerial   a launcher (Hunter/Abilities launch) throws a foe up for COMBO.air
--                         seconds; an aerial finisher (aerial) or a plunge on it lands at
--                         COMBO.aerial, once per launch
--   frozen + lightning    frost that slows or holds leaves a foe frozen; lightning on it
--                         shatters the ice (COMBO.shatter, once per COMBO.shatterCd seconds)
--   burning + wind        wind on a burning foe fans the fire to up to COMBO.spread others
--                         within COMBO.spreadRadius (once per COMBO.spreadCd seconds)
local COMBO = { air = 1.4, aerial = 1.5, frozen = 3, soaked = 5, shatter = 1.35, shatterCd = 2, spread = 3, spreadRadius = 12, spreadCd = 2, near = 9, again = 2 }
-- CLASS ROLES IN THE FIGHT (each class leans on what it's for; the numbers are small):
--   fighter   burst: a chain's last blow and a heavy one hit harder (finisher)
--   tanker    guard: a wider window to turn a blow (tankerParry), less through a guard (tankerBlock)
--   healer    support: every heal a little stronger (heal)
--   ranger    kite: a move that lands from far off hits harder (far, from farFrom studs)
--   assassin  crit and backstab: a blow or move from behind hits far harder and crits more
--   mage      area: blasts and fields hit harder (area)
local ROLE = { finisher = 1.15, tankerParry = 0.36, tankerBlock = 0.22, heal = 1.15, far = 1.15, farFrom = 20, backstab = 1.6, backstabForm = 1.3, backstabCrit = 0.1, area = 1.1 }
-- STATUSES a monster's special leaves on a Hunter (MonsterAI.STATUS): burning, poisoned and
-- bleeding take a share of the hit again every second for a while (never the last point of
-- Health: they wear you down, they don't finish you); chilled and webbed slow you; a stun
-- (petrified, knocked flat) stops you moving, striking, casting and dodging for a moment; a
-- weakening curse takes a quarter off your blows; a hush keeps your moves from you for a moment
-- (you run, strike, block and dodge as ever). The same kind again only renews it.
local STATUS = {
	burn = { dur = 3, dot = 0.16, name = "Burning" },
	poison = { dur = 5, dot = 0.08, name = "Poisoned" },
	bleed = { dur = 4, dot = 0.1, name = "Bleeding" },
	chill = { dur = 3, slow = 0.6, name = "Chilled" },
	root = { dur = 2.2, slow = 0.15, name = "Webbed" },
	blind = { dur = 3, slow = 0.85, name = "Blinded" },
	stun = { dur = 0.9, stun = true, name = "Stunned" },
	weaken = { dur = 5, weak = 0.75, name = "Weakened" },
	hush = { dur = 2.4, hush = true, name = "Hushed" },
}
-- FALLING IN A FIGHT ENDS THE LIFE (one life is one life). Who last hurt each Hunter, and
-- when (strikePlayer keeps it): a character that drops within FELL_WINDOW seconds of a blow
-- fell in a fight; anything else (a reset, a fall out of the world) is a knock-out: back on
-- your feet, with a clinic bill (Engine/HunterWorld.knockedOut).
-- `fell` (set further down, once stopWalking exists) shows the fall, takes the Hunter out of
-- the city and plays the life's end on its own screen.
local FELL_WINDOW = 12
local KNOCKOUT_HOLD = 4

function HunterLive.install(S)
	-- (the count of what a chest held: always there before the first chest is)
	if not S.opened then
		pcall(function()
			(require(script.Parent:WaitForChild("Opened")) :: any).install(S)
		end)
	end
	local Content = S.Content
	if not Content.hunterWorld then
		return
	end
	-- (guilds) the Hunter app, joining a guild, getting into a Gate and the licence auction
	-- (server/HunterLive/GateAccess): the menus' part runs with or without the live city
	local GateAccess = require(script:WaitForChild("GateAccess"))
	local GA = GateAccess.install(S)
	local sim = S.sim
	local HW = S.Engine.HunterWorld
	local cfg = HW.config(Content)
	local liveCfg = (S.Config and S.Config.hunterLive) or {}
	if liveCfg.enabled == false then
		return
	end
	local Shared = (_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim"))
	-- walked Gates and the sparring hall sit at Y = -1600 (deeper with descents and platform
	-- falls). Roblox removes unanchored parts, characters included, below the place's
	-- FallenPartsDestroyHeight (-500 by default). The place file and the plugin's install set
	-- it to -5000; a place set up any other way gets a loud warning (scripts can't change it).
	pcall(function()
		local ws = game:GetService("Workspace")
		if ws.FallenPartsDestroyHeight > -2500 then
			local okSet = pcall(function()
				ws.FallenPartsDestroyHeight = -5000
			end)
			if not okSet or ws.FallenPartsDestroyHeight > -2500 then
				warn("[BitLeveling] Workspace.FallenPartsDestroyHeight is " .. tostring(ws.FallenPartsDestroyHeight) .. ": set it to -5000 in Studio (Workspace properties), or players die on entering a Gate (dungeons are built at Y = -1600)")
			end
		end
	end)
	-- streaming: the city is about 2,500 studs across; a client holding 1024 studs round it holds
	-- most of it (the place file and the plugin's install set 512; scripts can't change it)
	pcall(function()
		local ws = game:GetService("Workspace")
		if not ws.StreamingEnabled then
			-- (a line, not a warning: the offline tests' Workspace has it off)
			print("[BitLeveling] streaming: OFF, so every client holds the whole city (27,000 parts). Turn Workspace.StreamingEnabled on in Studio, with StreamingTargetRadius 512")
		elseif ws.StreamingTargetRadius > 640 then
			warn("[BitLeveling] Workspace.StreamingTargetRadius is " .. tostring(ws.StreamingTargetRadius) .. ": set it to 512 in Studio (Workspace properties), or each client holds most of the city")
		else
			print("[BitLeveling] streaming: each client holds the city within " .. tostring(ws.StreamingTargetRadius) .. " studs of it")
		end
	end)
	-- the Blender mesh kit: in the place already, or fetched by its asset id (Hunter/MeshLibrary)
	task.spawn(function()
		-- (published from Studio by the plugin's MeshImport: made from their ids, Hunter/KitFromIds)
		local okIds, KitFromIds = pcall(require, Shared:WaitForChild("Hunter"):WaitForChild("KitFromIds"))
		if okIds then
			task.spawn(KitFromIds.ensure, "world")
			KitFromIds.ensure("kit")
		end
		local okLib, MeshLibrary = pcall(require, Shared:WaitForChild("Hunter"):WaitForChild("MeshLibrary"))
		if okLib then
			local loaded = MeshLibrary.load()
			print(if loaded then "[BitLeveling] mesh kit ready: monsters, weapons and gear use the Blender meshes" else "[BitLeveling] no mesh kit: monsters, weapons and gear are built from parts")
		end
		-- the world kit (the city, dungeons, the sparring hall: Hunter/WorldKit), now or when it arrives
		local okWorld, WorldKit = pcall(require, Shared:WaitForChild("Hunter"):WaitForChild("WorldKit"))
		if okWorld then
			local ready = WorldKit.load()
			print(if ready then "[BitLeveling] world kit ready: the city and the dungeons use the Blender meshes" else "[BitLeveling] no world kit yet: the places are parts until one arrives")
		end
		-- (v-models) each group of 3D models as the server draws them (Studio's health block)
		pcall(function()
			local hf = Shared:WaitForChild("Hunter")
			require(hf:WaitForChild("ModelHealth")).run(require(hf:WaitForChild("Health")), hf, "server")
		end)
	end)
	local hunter = Shared:WaitForChild("Hunter")
	local Looks = require(hunter:WaitForChild("Looks"))
	local R6Rig = require(hunter:WaitForChild("R6Rig"))
	local Accessories = require(hunter:WaitForChild("Accessories"))
	local OneLook = require(hunter:WaitForChild("OneLook"))
	local Unlocks = require(hunter:WaitForChild("Unlocks"))
	-- (v0.20) ENCHANTS IN THE FIGHT (Hunter/Enchants, Hunter/Forge): what the weapon in hand's
	-- enchants do here. Grouped: enchantsOf below; Power and combatOf (damage, speed, crits);
	-- hurt (Executioner, Gatebreaker, Bane, Leech); strikePlayer (Thorns); the attack (Momentum, an
	-- Infusion's element and its last blow); spawnCharacter (Vigor, the enchanted look); pickUp,
	-- onChest and onFinish (Fortune, and materials for the Forge)
	local Forge = require(hunter:WaitForChild("Forge"))
	local Enchants = Forge.Enchants
	local WeaponModels = require(hunter:WaitForChild("WeaponModels"))
	-- (v-grips) how each family is held, carried and swung: the M1's reach and width, which
	-- families shoot, which heal (Hunter/WeaponGrips)
	local WeaponGrips = require(hunter:WaitForChild("WeaponGrips"))
	-- (feel) how heavy each family is: its tempo, when its blows land, how hard they push
	local WeaponFeel = require(hunter:WaitForChild("WeaponFeel"))
	local Strings = require(hunter:WaitForChild("ComboStrings"))
	-- (buffs) A WEAPON'S OWN BUFF (Hunter/WeaponBuffs, Hunter/Weapons.buffOf) and its ARTS
	-- (Hunter/Abilities_Weapons: moves only the family in hand can use). Grouped: familyOf and
	-- buffOf below; barOf, barView, castAbility and hwSkillBar (the arts need their family in
	-- hand); manaOf (a mana buff); strikePlayer (a ward on a perfect dodge); the weapon-buff
	-- block after addBuff (procs, synergies, class roles); the attack (passives and procs)
	local WeaponBuffs = require(hunter:WaitForChild("WeaponBuffs"))
	local ClassWays = require(hunter:WaitForChild("ClassWays")) :: any
	local NO_ENCHANTS = Enchants.live({})
	local function enchantsOf(life: any): any
		local id = life and life.gear and life.gear.weapon
		if type(id) ~= "string" then
			return NO_ENCHANTS
		end
		local at = string.find(id, "+", 1, true)
		return if at then Enchants.liveOf(string.sub(id, at)) else NO_ENCHANTS
	end
	-- the weapon family in hand ("sword", "staff", ...; nil bare-handed) and the weapon's buff
	local function familyOf(life: any): string?
		local Weapons = HW.weapons()
		local id = type(life) == "table" and type(life.gear) == "table" and life.gear.weapon or nil
		local base = Weapons and Weapons.parse(id)
		local w = base and Weapons.byId[base]
		return if w then w.family else nil
	end
	-- (one damage model: server/HunterLive/Power gathers what a Hunter brings, Hunter/Scaling is
	-- the maths, Hunter/Attributes the stats, requirements and named builds; installed below)
	local PW: any = {}
	local function buffOf(life: any): any?
		if PW.meets and not PW.meets(life) then
			return nil -- (short of what the weapon asks: its special effect sleeps)
		end
		local Weapons = HW.weapons()
		local id = type(life) == "table" and type(life.gear) == "table" and life.gear.weapon or nil
		return if Weapons and type(id) == "string" then Weapons.buffFor(id) else nil
	end
	-- (builds) BUILDS AND WEARABLES IN THE FIGHT (Hunter/Builds, Hunter/Wearables): the
	-- archetype's live part and everything worn (pieces, sets, synergies). Grouped: buildLive and
	-- wearFound below; combatOf (crits, haste, damage taken); server/HunterLive/Power (damage, Health);
	-- spawnCharacter (Health, pace, dodges, the worn look, the "Wearables" and "Archetype"
	-- attributes); strikePlayer (a worn resist against the monster's element, reflect); hurt
	-- (execute, rage); castAbility (skill damage, heals, cooldowns, the class stat worn); the
	-- plain blow (Strength worn); pickUp and onChest (fortune, a chest's wearable); onFinish (a
	-- boss room's wearable); stepResponders (the NPC Hunters' archetypes); Progress (hpMult,
	-- speedMult)
	local Wear = Content.wearables
	local BuildsMod = Content.builds and Content.builds.Builds
	local NO_BUILD = { resist = {}, stats = {}, guard = 1 }
	local buildCache: any = setmetatable({}, { __mode = "k" })
	local function buildLive(life: any): any
		-- (no life: somebody whose life just ended in the Gate. Power's table has no `worn`, so
		-- asking it was an error, and that player got no XP for the Gate)
		if type(life) ~= "table" then
			return NO_BUILD
		end
		return if PW.live then PW.live(life) else PW.worn(life)
	end
	function PW.worn(life: any): any
		if not Wear or type(life) ~= "table" then
			return NO_BUILD
		end
		local now = os.clock()
		local hit = buildCache[life]
		if hit and now - hit.at < 1 then
			return hit.v
		end
		local ok, v = pcall(Wear.liveOf, sim, life)
		v = if ok and type(v) == "table" then v else NO_BUILD
		buildCache[life] = { at = now, v = v }
		return v
	end
	-- a wearable found in a walked Gate (kind "chest" or "boss"; the odds are on the gear page)
	local wearRng = Random.new()
	-- (into: a chest's own report. Its pop-up names the piece, so no line of its own)
	local function wearFound(player: Player, session: any, life: any, kind: string, inst: any, into: any?)
		if not Wear or type(life) ~= "table" or not life.alive then
			return
		end
		local rank = math.clamp(math.floor(tonumber(inst and inst.rank) or 1), 1, 6)
		local id = nil
		for _ = 1, sim:lootRolls(life, function() -- (the difficulty's loot)
			return wearRng:NextNumber()
		end) do
			id = id or Wear.Wearables.rollDrop(function(): number
				return wearRng:NextNumber()
			end, rank, kind, inst and inst.theme)
		end
		if not id then
			return
		end
		local extra = {}
		sim:giveGear(life, id, extra)
		buildCache[life] = nil
		local line = extra[1] and extra[1].text
		if into then
			table.insert(into.entries, extra[1])
		elseif line then
			S.pushTo(player, { toast = line })
		end
	end

	local remotes = ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Remotes")
	local event = Instance.new("RemoteEvent")
	event.Name = "HunterLive"
	event.Parent = remotes

	-- the city and its people
	local world = Instance.new("Folder")
	world.Name = "BitLevelingLive"
	world.Parent = Workspace
	Map.give = (require(Shared.Pause) :: any).give
	Map.build(world)
	Map.give = nil
	Npcs.init(world)
	Npcs.spawnCivilians(liveCfg.civilians or 24, Map.waypoints)
	pcall(function() require(script:WaitForChild("CityLife")).start(world, Map, liveCfg) end) -- (the city's clock, weather, lights and traffic)
	-- (the cars wait for the civilians on a crossing too, not only for players: they drove
	-- through the people crossing)
	pcall(function()
		require(script:WaitForChild("CityLife")).walkers = function(): { Vector3 }
			local out = {}
			for _, c in Npcs.civilians do
				local root = c.model and c.model.PrimaryPart
				if root and c.model.Parent and c.state ~= "down" then
					table.insert(out, root.Position)
				end
			end
			return out
		end
	end)
	local hairCache = ReplicatedStorage:FindFirstChild("HunterHairCache") or Instance.new("Folder")
	hairCache.Name = "HunterHairCache"
	hairCache.Parent = ReplicatedStorage
	local crystals = Instance.new("Folder")
	crystals.Name = "Crystals"
	crystals.Parent = world

	-- a mana crystal where something fell (canon: monsters carry them); now and then a weapon
	-- (group: dungeonId, the Gate it fell in, makes it everyone's own there: Dungeon.claimDrop)
	-- (big: "boss", "mid", "elite", or true: it glows. How often the crystal is of the monster's own
	-- rank, and how often a weapon lies beside it: Hunter/Drops)
	local function dropCrystal(pos: Vector3, rank: number, floorY: number?, dungeonId: number?, big: any?, forceCase: boolean?)
		local y = floorY or 0
		local Drops = require(Shared.Hunter.Drops) :: any -- (in here: install is near its limit of locals)
		local enchanted = big and true or false
		local from = if type(big) == "string" then big elseif big then "boss" else nil
		local whole = rank
		rank = Drops.grade(rank, math.random(), from)
		local r = math.clamp(math.floor(tonumber(rank) or 1), 1, 6)
		-- (how both look, and how they lie there: HunterLive/ChestStand and Hunter/ChestLooks)
		local Stand = require(script.ChestStand) :: any
		local c = Stand.crystal(r, Vector3.new(pos.X, y, pos.Z), enchanted, nil) :: BasePart
		if enchanted then
			local spark = Instance.new("Sparkles")
			spark.SparkleColor = c.Color
			spark.Parent = c
		end
		c:SetAttribute("Rank", rank)
		c:SetAttribute("Expires", os.clock() + 90)
		c:SetAttribute("Dungeon", dungeonId) -- (group)
		if enchanted or r >= 5 then
			local glow = Instance.new("PointLight")
			glow.Color = c.Color
			glow.Range = 6 + r * 1.5
			glow.Brightness = 0.8 + r * 0.15
			glow.Parent = c
		end
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Collect"
		prompt.ObjectText = HW.rankLetter(math.clamp(rank,1,6)).." • Mana crystal"
        prompt.RequiresLineOfSight=false
		prompt.HoldDuration = 0.15
		prompt.MaxActivationDistance = 8
		prompt.Parent = c
		c.Parent = crystals
        if forceCase or math.random() < Drops.cache(whole, from) then
			local box = Stand.case(math.clamp(math.floor(tonumber(whole) or 1), 1, 6), Vector3.new(pos.X + 2.6, y, pos.Z), nil) :: BasePart
			box:SetAttribute("Rank", whole)
			box:SetAttribute("Weapon", true)
			box:SetAttribute("Expires", os.clock() + 120)
			box:SetAttribute("Dungeon", dungeonId) -- (group)
			if whole >= 5 then
				local glow = Instance.new("PointLight")
				glow.Color = box.Color
				glow.Range = 10
				glow.Parent = box
			end
			local pp = Instance.new("ProximityPrompt")
			pp.ActionText = "Open"
            pp.KeyboardKeyCode=Enum.KeyCode.F
            pp.GamepadKeyCode=Enum.KeyCode.ButtonY
            pp.Exclusivity=Enum.ProximityPromptExclusivity.OnePerButton
            pp.UIOffset=Vector2.new(0,-75)
			pp.ObjectText = HW.rankLetter(r) .. " • Weapon cache"
			pp.HoldDuration = 0.8
			pp.MaxActivationDistance = 8
			pp.Parent = box
            pp.RequiresLineOfSight=false
			box.Parent = crystals
		end
		return c
	end

	-- ── hair accessories (Roblox's own, loaded once, kept for previews) ──
	local loading = {}
    local failedHair={}
    local function ensureHair(_id: any): Instance?
        -- R6Rig resolves saved catalog ids to sculpted styles locally.
        return nil
    end

	-- ── the player's R6 look (saved with their profile) ──
	-- (a new character starts in a basic outfit, Hunter/Wardrobe: a simple mix for their class, or
	-- a civilian's before they awaken; the creator changes it a piece at a time)
	local firstLook: (session: any) -> any = function()
		return Looks.clean(nil)
	end
	local function lookOf(session: any): any
		local data = session.profile.Data
		if type(data.r6) ~= "table" then
			data.r6 = firstLook(session)
		end
		return data.r6
	end
	local function lifeOf(session: any): any
		local life = session and session.profile.Data.life
		return if life and life.alive then life else nil
	end
	local function rankOf(session: any): number
		local life = lifeOf(session)
		return if life then HW.playerRank(sim, life) else 0
	end

	-- the world everyone shares is as dangerous as the most dangerous life on it
	local function worldMode(): (string, any)
		for _, session in S.sessions do
			local life = lifeOf(session)
			if life and HW.modeOf(sim, life) == "crisis" then
				return "crisis", cfg.modes.crisis
			end
		end
		return "normal", cfg.modes.normal
	end

	-- ── class abilities in the city: a skill bar of five slots, Q E R T and G (Hunter/Abilities) ──
	-- A class's abilities are unlocked by the life's skills (Skills.luau: class trees, magic
	-- schools, Hunter craft); a few basics need nothing. Their power grows with rank, the weapon
	-- in hand (the same scaling the attack uses), the class's main stat, and how many of the
	-- class's (and the school's) skills the life has learned. The server decides every hit.
	local Abilities = require(hunter:WaitForChild("Abilities"))
	local function classOf(life: any): string?
		for _, id in Abilities.CLASSES do
			if life and life.flags["class_" .. id] then
				return id
			end
		end
		return nil
	end
	do
		local okW, Wardrobe = pcall(function()
			return require(hunter:WaitForChild("Wardrobe", 5) :: any)
		end)
		if okW and Wardrobe and Wardrobe.basicFor then
			firstLook = function(session: any): any
				local base = Looks.clean(nil)
				local ok, look = pcall(function()
					return Wardrobe.applyBasic(base, Wardrobe.basicFor(classOf(lifeOf(session)) or "civilian", math.random(1, 1000000)))
				end)
				return if ok and look then look else base
			end
		end
	end

	-- ── what the player owns for their character (Hunter/Unlocks) ──
	-- (kept in data.cosmetics, across lives. A player who had a look before the unlocks came keeps
	-- every piece of it; a new one starts with the starter set)
	local function ownedOf(session: any): any
		local data = session.profile.Data
		data.cosmetics = data.cosmetics or {}
		if not data.r6unlocks then
			data.r6unlocks = 1
			if type(data.r6) == "table" then
				Unlocks.grandfather(data.cosmetics, data.r6)
			end
			local life = data.life
			if type(life) == "table" and type(life.r6) == "table" then
				Unlocks.grandfather(data.cosmetics, life.r6)
			end
		end
		return data.cosmetics
	end
	-- what a life has done that unlocks pieces: its rank and class, age, job, Journal quests, the
	-- accessories it bought
	local function unlockInfo(life: any): any
		if type(life) ~= "table" then
			return { rank = 0 }
		end
		local quests = {}
		local jr = life.jr
		if type(jr) == "table" and type(jr.st) == "table" then
			for id, st in jr.st do
				if st == "c" or st == "r" then
					quests[id] = true
				end
			end
		end
		local bought = {}
		local charm = life.gear and life.gear.charm
		if type(charm) == "string" then
			table.insert(bought, charm)
		end
		for _, id in life.stash or {} do
			if type(id) == "string" and Accessories.find(id) then
				table.insert(bought, id)
			end
		end
		return {
			rank = if life.alive then HW.playerRank(sim, life) else 0,
			class = classOf(life),
			age = life.age,
			career = life.career and life.career.id,
			quests = quests,
			bought = bought,
		}
	end
	-- what the life has earned now -> the new pieces and rank sets (for the moment that says so)
	-- (the class upgrades: server/HunterLive/Upgrades, installed with the long game below)
	local Up: any = nil
	local function grantUnlocks(session: any): ({ any }, { any })
		local owned = ownedOf(session)
		local info = unlockInfo(lifeOf(session))
		if Up and Up.wear and type(info) == "table" then
			info.crown = Up.wear.held(session) -- (the Monarch's crown held now: server/HunterLive/CrownWear)
		end
		local ok, pieces, sets = pcall(Unlocks.grant, owned, info)
		if not ok then
			warn("[BitLeveling] unlocks: " .. tostring(pieces))
			return {}, {}
		end
		return pieces, sets
	end
	-- (the same between life actions: said at once, the way a life action says it)
	local function grantNow(player: Player, session: any)
		local pieces, sets = grantUnlocks(session)
		if (#pieces > 0 or #sets > 0) and S.pushTo then
			pcall(function()
				S.pushTo(player, { unlocked = { pieces = pieces, sets = sets }, meta = S.metaView and S.metaView(session.profile.Data) or nil })
			end)
		end
	end
	do
		local dealt = firstLook
		firstLook = function(session: any): any
			local look = dealt(session)
			return (Unlocks.restrict(look, ownedOf(session)))
		end
	end
	-- (the seventh day in a row: a piece of clothing they don't have yet. All of them? Three names to roll)
	if S.dailyPrize then
		S.dailyPrize.give = function(session: any): any
			local owned = ownedOf(session)
			local piece = Unlocks.gift(owned, Random.new())
			if not piece then
				session.profile.Data.rolls = (session.profile.Data.rolls or 0) + 3
				return { name = "3 family name rolls", rolls = 3 }
			end
			owned[piece.key] = true
			return { name = piece.name, field = piece.field, id = piece.id }
		end
	end
	-- (after every life action: what it unlocked, for the client's moment: res.unlocked)
	table.insert(S.responseHooks or {}, function(session: any, res: any)
		local pieces, sets = grantUnlocks(session)
		if #pieces > 0 or #sets > 0 then
			res.unlocked = { pieces = pieces, sets = sets }
			res.meta = S.metaView(session.profile.Data)
		end
	end)
	local function skillCount(life: any, class: string): number
		local n = 0
		for _, t in life.traits or {} do
			local def = Content.traits and Content.traits[t]
			if def and def.class == class then
				n += 1
			end
		end
		return n
	end
	local function schoolCount(life: any, school: string): number
		local n = 0
		for _, t in life.traits or {} do
			local def = Content.traits and Content.traits[t]
			if def and def.school == school then
				n += 1
			end
		end
		return n
	end
	local Progression=require(hunter:WaitForChild("Progression"))
	-- (what a Hunter sees and may use: Hunter/SkillFilter, shared with the client's lists)
	local SkillFilter = require(hunter:WaitForChild("SkillFilter")) :: any
	local Rides = require(hunter:WaitForChild("Rides")) :: any
 local function traitSet(life: any,session:any): { [string]: boolean }
  local set = {["@levelGate"]=true}
  local st=session.profile.Data.hlProg
  local level=Progression.levelOf(st and st.xp or 0)
  -- A new life keeps account XP, but grows into the later slots: the levels it came with wait for
  -- its years; the ones it earns itself open on the spot (a licence comes at 12, and "your Move slot
  -- opens" has to mean now).
  local age=tonumber(life and life.age) or 0
  local grown=if age<13 then 1 elseif age<14 then 3 elseif age<15 then 5 elseif age<16 then 8 else 99
  local came=level
  local gw=if life then HW.state(life) else {}
  local first=gw.lv0==nil
  if life then
   gw.lv0=tonumber(gw.lv0) or level
   came=gw.lv0
  end
  set["@age"..age]=true
  set["@grow"]=grown<99 and came>1
  for _,n in {1,3,5,8,12,16} do set["@level"..n],set["@reached"..n]=level>=n and (grown>=n or n>came),level>=n end
  -- THE SLOTS open in Gates (HunterLive/DungeonLesson): the record has which (`open`; one that has never been through
  -- Progression.clean goes by its level, as they all did). gw.op0: those this life was born with, which wait for its years
  local had,due={},false
  for slot,was in Abilities.slotWas do had[slot]=if st and st.open then st.open[slot]==true or level>=Abilities.slotLevel[slot] else level>=was end
  if type(gw.op0)~="table" then
   gw.op0={}
   for slot,was in Abilities.slotWas do gw.op0[slot]=(if first then had[slot] else came>=was) or nil end
  end
  set["@slotGate"]=true
  for _,slot in Abilities.LESSONS do
   local was=Abilities.slotWas[slot]
   set["@had"..slot]=had[slot]
   set["@slot"..slot]=had[slot] and (grown>=was or not gw.op0[slot])
   if not had[slot] and not due then
    due=true
    set["@due"..slot]=math.max(tonumber(gw.counts and gw.counts.raids) or 0,tonumber(st and st.stats and st.stats.gates) or 0)+1>=Abilities.slotGate[slot]
   end
  end
  -- (weapon techniques, Hunter/Abilities_Techniques) the level of the weapon in hand
  set["@wlvGate"]=true
  local okWL,wl=pcall(function() return Forge.Levels and life and life.gear and life.gear.weapon and Forge.Levels.level(life,life.gear.weapon) or 1 end)
  for n=1,20 do set["@wlv"..n]=okWL and (tonumber(wl) or 1)>=n or false end
		for _, t in (life and life.traits) or {} do
			set[t] = true
		end
		-- (moves taught by somebody close: Games/BitLeveling/Bonds)
		if life and type(life.bn) == "table" and type(life.bn.moves) == "table" then
			for id in life.bn.moves do
				set["@taught_" .. id] = true
			end
		end
		-- (what a fallen Monarch left behind, held or worn: "@reg_<id>" opens its three moves)
		for lord in (require(hunter:WaitForChild("Invasion"):WaitForChild("Regalia")) :: any).holds(life and life.gear) do
			set["@reg_" .. lord] = true
		end
		-- (the subclass charted, and the class upgrades held: "@sub_<id>", "@up<tier>")
		if Up then
			Up.traits(set, session, life)
		end
		return set
	end
	-- the bar: what the player picked (saved with the profile), or the best unlocked per slot
	local function barOf(session: any, life: any, class: string?): { [string]: string }
		local saved = session and type(session.profile.Data.hlBar) == "table" and session.profile.Data.hlBar or nil
		if Up and Up.crowns then saved=Up.crowns.bar(session,life) or saved end
        return Abilities.resolveBar(class, saved, traitSet(life, session), rankOf(session), familyOf(life))
	end
	-- may this class ever see a move (its own; an art of its class; a school or craft move whose skill it can learn)?
	local function visibleTo(ab: any, class: string, set: { [string]: boolean }): boolean
		if ab.class == class or set["@taught_" .. ab.id] or (ab.ascendant and ab.subclass and set["@crown_"..ab.subclass]) then
			return true
		end
		if ab.class ~= "any" or (ab.classes and not table.find(ab.classes, class)) or (ab.regalia and not set["@reg_" .. ab.regalia]) then
			return false
		end
		if ab.unlock == nil or set[ab.unlock] then
			return true
		end
		local def = Content.traits and Content.traits[ab.unlock]
		return def ~= nil and (def.craft == true or (type(def.classes) == "table" and table.find(def.classes, class) ~= nil))
	end
	local function skillName(id: string): string?
		local def = Content.traits and Content.traits[id]
		return def and def.name
	end
	-- what the HUD and the loadout panel show. The client has Hunter/Abilities for every move's
	-- numbers and looks; this says which are in the slots, which are unlocked, and why the
	-- others aren't. { class, rank, slots = { [slot] = id }, unlocked = { id }, locked = { [id] = reason }, mana }
	local function barView(session: any): any
		local life = lifeOf(session)
		local class = classOf(life)
		local rank = rankOf(session)
		if not life or not class or rank <= 0 then
			return { class = nil, rank = rank, slots = {}, unlocked = {}, locked = {} }
		end
		local set = traitSet(life, session)
		local family = familyOf(life)
		local unlocked, locked = {}, {}
		local bar, onBar = barOf(session, life, class), {}
		for _, id in bar do
			onBar[id] = true
		end
		-- (only what fits this Hunter: their class, their subclass, the weapon in hand, the schools
		-- their class casts. Nothing else is listed, not even greyed: Hunter/SkillFilter)
		local seen, usable = Abilities.visible(class, set, family), {}
		for _, ab in seen do
			if Abilities.usable(ab, class, set, rank, family) then
				table.insert(usable, ab)
			end
		end
		local earlier = Abilities.SkillKit.earlier(usable)
		for _, ab in seen do
			-- (an earlier form of a move this Hunter can already use leaves the list, unless it is on
			-- the bar: Hunter/SkillKit.earlier)
			if earlier[ab.id] and not onBar[ab.id] then
				continue
			end
			if visibleTo(ab, class, set) then
				local why = Abilities.lockReason(ab, class, set, rank, skillName, family)
				if why then
					locked[ab.id] = why
				else
					table.insert(unlocked, ab.id)
				end
			end
		end
		local opens = {}
		for _, slot in Abilities.SLOTS do
			opens[slot] = Abilities.slotOpens(slot, set)
		end
		return { class = class, rank = rank, slots = bar, opens = opens, unlocked = unlocked, locked = locked, learned = skillCount(life, class), sub = SkillFilter.subOf(set, class), family = family }
	end
	-- the bar on the character too (attributes: Ability<slot>, AbilityId<slot>, Cooldown<slot>, Element<slot>)
	local function setBarAttributes(model: Instance?, session: any, life: any, class: string?)
		if not model then
			return
		end
		local bar = if class then barOf(session, life, class) else {}
		for _, slot in Abilities.SLOTS do
			local ab = bar[slot] and Abilities.byId[bar[slot]]
			model:SetAttribute("Ability" .. slot, if ab then (if Up then Up.nameOf(session, ab) else ab.name) else nil)
			model:SetAttribute("AbilityId" .. slot, if ab then ab.id else nil)
			model:SetAttribute("Cooldown" .. slot, if ab then ab.cd else nil)
			model:SetAttribute("Element" .. slot, if ab then ab.element else nil)
		end
	end
	-- guards (damage taken x for a while: shields, braces), buffs, cooldowns and mana (per
	-- player, so stepping out of the city and back never resets them), and who a monster must chase
	local guardUntil: { [Player]: number } = {}
	local guardMult: { [Player]: number } = {}
	local buffs: { [Player]: any } = {}
	local cools: { [Player]: { [string]: number } } = {}
	local manas: { [Player]: { cur: number, max: number, regen: number, t: number } } = {}
	-- (a Tanker's taunt: a player's, or an NPC Tanker's: { responder, untilT }, server/HunterLive/Allies)
	local provoked: { [any]: { player: Player?, responder: any?, untilT: number } } = setmetatable({}, { __mode = "k" }) :: any
	local AlliesMod: any = nil -- (installed once hurt and the heals exist, below)
	local function guardOf(player: Player): number
		return if (guardUntil[player] or 0) > os.clock() then (guardMult[player] or 0.45) else 1
	end
	local function addGuard(player: Player, mult: number, seconds: number)
		local now = os.clock()
		local active = (guardUntil[player] or 0) > now
		local old = guardMult[player] or 1
		-- a stronger guard already up stays; a weaker or expired one is replaced
		if not active or mult < old then
			guardMult[player] = mult
			guardUntil[player] = now + seconds
		elseif mult == old then
			guardUntil[player] = math.max(guardUntil[player] or 0, now + seconds)
		end
		-- (shown by the fight HUD's guard meter: how much a guard takes, how long it has left)
		local ch = player.Character
		if ch then
			ch:SetAttribute("GuardCut", math.floor((1 - (guardMult[player] or 1)) * 100 + 0.5))
			ch:SetAttribute("GuardLeft", math.max(0, (guardUntil[player] or 0) - now))
			ch:SetAttribute("GuardAt", workspace:GetServerTimeNow())
		end
	end
	-- (the long game, server/HunterLive/Progress.luau: installed below, asked by the fight)
	local Prog: any = nil
	local deny: (Player, string, string) -> () = function() end -- (below: a refusal, said)
	-- a Hunter's mana: the pool grows with rank (and Intelligence and Mana), and refills
	local function manaOf(player: Player, session: any): any
		local life = lifeOf(session)
		-- (rank, Intelligence, Mana, and what the life's skills, talents, house and gear add)
		local max, regen = Abilities.manaPool(math.max(1, rankOf(session)), 0, 0)
		local faster, earn = 0, 0
		if life then
			-- (the pool by rank and by the stats as they are in a Gate, worn and dealt points and all;
			-- then what is flat and every share of more, added up: Hunter/Scaling.soft)
			local pool, sh = HW.mana(sim, life), PW.sheet(life)
			max = Abilities.manaPool(math.max(1, rankOf(session)), sh.stats.willpower, sh.class)
			earn = sh.effects.earn or 0 -- (Intelligence: MP from every hit)
			local more = pool.flat / math.max(1, max) + (sh.effects.pool or 0) + (sh.live.mana or 0) + (if life.flags.raidPath == "Arcanist" then 0.08 else 0)
			faster = pool.faster + (sh.effects.regen or 0)
			if Prog then
				local a, b = Prog.mana(session, 10000, 1)
				more += a / 10000 - 1
				faster += b - 1
			end
			more += if PW.perk(session, "mana") then 0.1 else 0 -- (Deep Breath: Hunter/Milestones)
			faster += WeaponBuffs.passive(buffOf(life)).manaRegen - 1 -- (a weapon whose buff brings MP back)
			-- (a class upgrade's deeper pool is on top of all of that: it pays for its dearer moves, Hunter/Ladder)
			max = math.max(20, math.floor(max * (1 + Scaling.soft(more, 0.2, 0.7)) * (if Up then Up.body(session).pool else 1) + 0.5))
			faster = if faster > 0 then Scaling.soft(faster, 0.3, 0.35) else faster
		end
		-- (slower while casting: server/HunterLive/Ways)
		regen = if PW.ways then PW.ways.pool(player, max, Abilities.MANA.regen, faster) else max * Abilities.MANA.regen
		-- (a mana surge in a Gate's room: server/HunterLive/Dungeon marks the character)
		local surge = player.Character and player.Character:GetAttribute("ManaSurge")
		if type(surge) == "number" and surge > 1 then
			regen *= surge
		end
		-- (a Gravecaller's raised live on it: server/HunterLive/Risen)
		if PW.risen then
			regen -= max * PW.risen.drain(player)
		end
		local m = manas[player]
		local now = os.clock()
		if not m then
			m = { cur = max, max = max, regen = regen, t = now }
			manas[player] = m
		end
		m.cur = math.clamp(m.cur + (now - m.t) * m.regen, math.min(0, m.cur), max)
		if S.testing and S.testing.mana(player) then
			m.cur = max -- (the mod menu: server/AdminTools/Fight)
		end
		m.max, m.regen, m.t, m.faster, m.earn = max, regen, now, faster, earn
		return m
	end
	local function showMana(player: Player, session: any)
		local ch = player.Character
		if ch and ch:GetAttribute("HunterLive") then
			local m = manaOf(player, session)
			ch:SetAttribute("Mana", math.floor(m.cur))
			ch:SetAttribute("ManaMax", m.max)
			ch:SetAttribute("MoveCost", 1 + enchantsOf(lifeOf(session)).moveCost) -- (Hollow Well)
			ch:SetAttribute("ManaRegen", math.floor(m.regen * 10) / 10)
			ch:SetAttribute("ManaLow", m.cur < m.max * ClassWays.LOW)
		end
	end
	-- (a weakening curse, set by applyStatus below: { untilT, mult })
	local weakened: any = {}
	-- (how much of a Hunter's own blow is left under it)
	function weakened.of(player: Player): number
		local wk = weakened[player]
		return if wk and wk.untilT > os.clock() then wk.mult else 1
	end
	local function dmgBuffOf(player: Player): number
		local b = buffs[player]
		return if b and (b.dmgUntil or 0) > os.clock() then (b.dmg or 1) else 1
	end
	-- WHAT A LIFE BRINGS TO A FIGHT IT FIGHTS ITSELF. The numbers its skills, talents, house and
	-- gear give for a fight (Attack, strikes, power per strike, hit chance, toughness) become:
	--   training a share of every blow's damage (Attack and power per strike), for Scaling's group
	--   chain    how long the chain of blows runs (four, and one more for every extra strike)
	--   crit     the chance of a telling blow (hit chance bonuses, and Luck), and how telling
	--   haste    how quickly blows follow each other (Agility)
	--   tough    how much of a blow gets through (toughness)
	local function combatOf(life: any): any
		local out: any = { training = 0, chain = 4, crit = 0.05, critMult = 1.6, critSum = 0.05, critMore = 0, haste = 1, tough = 1 }
		if not life then
			return out
		end
		local base, coins, power, heads = 0, 0, 0, 0
		local function add(def: any)
			if type(def) ~= "table" then
				return
			end
			if type(def.fight) == "table" then
				base += def.fight.base or 0
				coins += def.fight.coins or 0
				power += def.fight.coinPower or 0
			end
			heads += def.heads or 0
			if type(def.toughness) == "number" then
				out.tough *= def.toughness
			end
		end
		for _, id in life.traits or {} do
			add(sim:traitDef(id))
		end
		for slot, id in life.gear or {} do
			local def = type(id) == "string" and Content.gear and Content.gear[id] or nil
			local ar = slot == "armor" and PW.sheet(life).armour
			if def and ar and ar.short > 0 then
				-- (armour that asks for more than this Hunter has: part of it does nothing)
				def = { toughness = if def.toughness then 1 - (1 - def.toughness) * (1 - Scaling.lost(ar.short)) else nil }
			end
			add(def)
		end
		-- (the sums; Hunter/Scaling's groups keep them in hand: training, crits, armour points)
		local st = PW.sheet(life)
		out.training = 0.02 * base + 0.035 * power
		out.chain = math.clamp(4 + coins, 4, 6)
		local crit = 0.05 + heads * 0.012 + st.effects.crit
		local critMore = 0.03 * power + (st.effects.critMore or 0)
		out.haste = 1 - st.effects.haste
		-- (enchants: Swift, Ruin; Precision and Bulwark came in through the gear def above)
		local en = enchantsOf(life)
		out.haste *= en.haste
		out.haste *= 1-.02*Forge.ward(life,"light")
		crit += .01*Forge.ward(life,"eye")
        local keepsakes=life.flags or {}
        if keepsakes.ws_compass then out.haste*=.94 end
        if keepsakes.ws_jacket then out.tough*=.94 end
        if keepsakes.ws_dial then out.training+=.07 end
        if keepsakes.ws_second then crit+=.05 end
		critMore += en.critMult
		-- (builds) the archetype, what's worn, the named build and the load
		local bl = buildLive(life)
		crit += bl.crit or 0
		critMore += bl.critMult or 0
		out.haste = Scaling.haste(1 - out.haste * (1 - math.min(0.3, bl.haste or 0)))
		out.tough *= bl.guard or 1
		out.critSum, out.critMore = crit, critMore
		out.crit, out.critMult = Scaling.critChance(crit), Scaling.critMult(critMore)
		return out
	end
	PW = require(script:WaitForChild("Power")).install({
		S = S, sim = sim, HW = HW, lifeOf = lifeOf, rankOf = rankOf, classOf = classOf,
		live = PW.worn, caps = Wear and Wear.Wearables.LIVE_CAP, enchants = enchantsOf, skills = skillCount,
		combat = function(life: any): any
			return combatOf(life)
		end,
		prog = function(): any
			return Prog
		end,
		up = function(): any
			return Up
		end,
		pool = function(session: any): number
			return if session.player then manaOf(session.player, session).max else 0
		end,
		changed = function(player: Player, session: any)
			local life = lifeOf(session)
			buildCache[life] = nil
			if Prog then
				Prog.after(player, session)
			end
		end,
	})
	-- (every life action: the points spent stay on the life that is being lived)
	table.insert(S.responseHooks or {}, function(session: any)
		pcall(PW.sync, session)
	end)

	-- ── incidents ──
	local incidents: { any } = {}
	local serial = 0
	-- (city events: server/HunterLive/Events.luau, installed further down; the hooks it needs are
	-- marked "(city events)": a Gate opening, a break beginning and ending, a blow, the screen)
	local Ev: any = nil
	local live = { rng = S.Engine.Rng.seed(os.time()) }
	local cityDistrict = { name = liveCfg.cityName or "the city", city = liveCfg.cityName or "the city", country = liveCfg.country or "korea", population = 1, hunters = 1, places = {} }

	local function snapshot(inc: any): any
		return {
			id = inc.id, rank = inc.readRank, trueRank = inc.rank, kind = if inc.kind=="double" or (inc.kind=="red" and not inc.red) then "raid" else inc.kind, stage = inc.stage,
			pos = { inc.pos.X, inc.pos.Y, inc.pos.Z }, label = inc.label, red = inc.red == true, theme = inc.dungeon,
			broke = inc.breakOut == true, closing = inc.closing == true, sealed = inc.sealed == true,
			monsters = inc.monstersLeft or 0, startedAt = inc.wallStart, outcome = inc.outcome,
			police = inc.police == true, assoc = inc.assoc == true, raid = inc.raidSent == true, inside = inc.inside == true,
			headline = inc.headline,
			-- (the ground the police work from: a roof Gate's stair foot; the tape's posts, the two
			-- cars and the van, placed on open ground by Map.gateScene: x, z and a yaw each)
			ground = if inc.ground then { inc.ground.X, inc.ground.Y, inc.ground.Z } else nil,
			scene = inc.sceneWire,
			-- (guilds) who holds the licence: a city guild's id, "player", or nil (the roster); at auction
			owner = inc.owner, ownerName = inc.ownerShort or inc.ownerName, auction = inc.auction == true,
		}
	end
	local function broadcast()
		local list = {}
		for _, inc in incidents do
			table.insert(list, snapshot(inc))
		end
		event:FireAllClients({ incidents = list })
	end
	local function fx(kind: string, data: any)
		data.fx = kind
		event:FireAllClients(data)
	end

	local function newsToScreen()
		if not Map.screen then
			return
		end
		local lines = {}
		for i = #incidents, math.max(1, #incidents - 3), -1 do
			local inc = incidents[i]
			table.insert(lines, "• " .. (inc.headline or ("A " .. HW.rankWord(inc.readRank) .. " Gate at " .. inc.label .. ".")))
		end
		if Ev then
			Ev.screenLines(lines) -- (city events)
		end
		Map.screen.Text = if #lines > 0 then table.concat(lines, "\n") else "No incidents reported. Gate alerts are on."
	end

	local function stage(inc: any, name: string, text: string?)
		inc.stage = name
		if text then
			inc.headline = text
		end
		broadcast()
		newsToScreen()
	end
	-- the news line for a stage of this Gate (Broadcasts: never the same line twice running)
	local function says(inc: any, key: string): string
		local trueRank = key == "break" or key == "relief"
		return Broadcasts.line(key, {
			place = inc.label,
			rank = if trueRank then inc.rank else inc.readRank,
			kind = inc.spot or inc.place,
			mode = inc.mode,
			red = inc.red == true,
			broke = inc.outcome == "break_spread" or inc.outcome == "zone_lost",
		})
	end

	-- (the live city's Gate clock and where the next one opens: Pacing)
	local pacer = Pacing.new(liveCfg.pacing and table.clone(liveCfg.pacing) or nil)
	if liveCfg.every then
		pacer.cfg.every = liveCfg.every
	end
	local function walkers(): { [Player]: Vector3 }
		local out = {}
		for _, player in Players:GetPlayers() do
			local ch = player.Character
			local root = ch and ch:GetAttribute("HunterLive") and ch:GetAttribute("Dungeon") == nil and ch:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") and root.Position.Y > -200 then
				out[player] = root.Position
			end
		end
		return out
	end
	local function cityHour(): number
		local h = 12
		pcall(function()
			h = require(script:WaitForChild("CityLife")).clock or 12
		end)
		return h
	end
	-- (the era the walking lives are in: its Gate rate shapes the city's too)
	local function eraRate(): number
		local m = 0
		for _, session in S.sessions do
			local life = lifeOf(session)
			if life then
				local ok, e = pcall(HW.eraOf, cfg, life.year or 0)
				if ok and type(e) == "table" then
					m = math.max(m, tonumber(e.mult) or 1)
				end
			end
		end
		return if m > 0 then m else 1
	end
	local function compass(from: Vector3, to: Vector3): string
		local a = math.atan2(to.Z - from.Z, to.X - from.X)
		local i = math.floor((a / (math.pi * 2)) * 8 + 0.5) % 8
		return COMPASS[i + 1]
	end

    local recentWorlds={}
	local function spawnIncident(force: any?)
		local modeId, mode = worldMode()
		local site = force and force.site
		if not site then
			local players, avoid = {}, {}
			for _, p in walkers() do
				table.insert(players, p)
			end
			for _, other in incidents do
				table.insert(avoid, other.pos)
			end
			site = Pacing.pickSite(pacer, Map, { players = players, hour = cityHour(), avoid = avoid })
			if not site then
				return nil
			end
		end
		-- no two Gates on one spot
		for _, other in incidents do
			if other.site == site or Vector3.new(other.pos.X - site.pos.X, 0, other.pos.Z - site.pos.Z).Magnitude < 40 then
				return nil
			end
		end
		-- (the rank mix leans low, fitted a little to who is walking the city: HW.liveRankWeights)
		local walkerRanks = {}
		for p in walkers() do
			local okR, r = pcall(rankOf, S.sessions[p])
			table.insert(walkerRanks, if okR and r then r else 0)
		end
		-- (a kind of place none of the last few city Gates of any rank were, nor the last ones anybody
		-- walking the city was in; past S only while somebody here has the class for it)
		-- (one opened for one Hunter, NextGate: none of all that they still have in mind)
		local avoid, cap = table.clone(recentWorlds), 0
		if force and force.new then
			for _, id in HW.kindsOf(force.new) do
				table.insert(avoid, id)
			end
		end
		for p in walkers() do
			local session = S.sessions[p]
			local l = session and lifeOf(session)
			if l then
				pcall(function()
					local list = HW.kindsOf(l)
					for i = math.max(1, #list - HW.KINDS_LAST + 1), #list do
						table.insert(avoid, list[i])
					end
					cap = math.max(cap, HW.plusCap(sim, l))
				end)
			end
		end
		local plus = if force and force.kind then nil else HW.plusFor(cfg, cap, avoid, math.random(), math.random())
		local inc = HW.spawn(live, { cfg = cfg, mode = mode, year = 10, district = cityDistrict, districtId = "live", place = site.kind, rank = force and force.rank, kind = force and force.kind, rankWeights = if HW.liveRankWeights then HW.liveRankWeights(mode, walkerRanks) else nil, avoid = avoid, plus = plus })
		if (force == nil or force.clock) and Pacing.standsIn(pacer, inc.rank, inc.kind) then
			return nil
		end
		inc.placeName = site.label
		-- (a posted Gate: what the board says is what it is, and it waits for a Hunter)
		inc.posted = force ~= nil and force.posted or nil
		if inc.posted then
			inc.readRank, inc.unseen, inc.late = inc.rank, nil, nil
		end
		if inc.dungeon then
			table.insert(recentWorlds, inc.dungeon)
			if #recentWorlds > 8 then
				table.remove(recentWorlds, 1)
			end
		end
		HW.lifecycle(live, inc, { mode = mode, breakDays = cfg.breakDays, capacity = HW.capacityFor(cfg, mode, cityDistrict, #incidents * 2) })
		if inc.posted then
			inc.broke, inc.outcome = false, "cleared"
		end
		serial += 1
		inc.id = serial
		inc.site = site
		inc.pos = site.pos
		inc.label = site.label
		inc.mode = modeId
		inc.spot = site.spot
		-- (a Gate on a roof: a stair goes up the building's street face, and the police, the
		-- staff and the raid team gather at its foot)
		if site.roof then
			local okS, stair, foot = pcall(Map.roofStair, site, world)
			if okS and stair then
				inc.stair = stair
				inc.ground = foot
			end
		end
		-- (the ground round it: where the tape, the cars and the people stand; and a ring the
		-- city's walkers keep out of, and never run through)
		do
			local base = inc.ground or inc.pos
			local size = 8 + (inc.readRank or 1) * 3
			local okS, scene = pcall(Map.gateScene, base, 24, size)
			if okS and scene then
				inc.scene = scene
				local wire = { y = base.Y, posts = {}, cars = {} }
				for _, p in scene.posts do
					table.insert(wire.posts, { math.floor(p.X * 10) / 10, math.floor(p.Z * 10) / 10 })
				end
				for _, c in scene.cars do
					table.insert(wire.cars, { c.pos.X, c.pos.Z, c.yaw })
				end
				if scene.van then
					wire.van = { scene.van.pos.X, scene.van.pos.Z, scene.van.yaw }
				end
				inc.sceneWire = wire
			end
			Npcs.addDanger(inc.id, base, Npcs.CLEAR)
		end
		inc.t0 = os.clock()
		inc.wallStart = os.time()
		inc.responded = {}
		inc.helped = {}
		inc.responders = {}
		inc.monsters = {}
		inc.monstersLeft = 0
		inc.stage = "appeared"
		-- the clock, from the engine's days (compressed for watching)
		local found = math.min((inc.foundDay or 0) * DAY, 25)
		inc.at = {
			discovered = if inc.unseen then nil else found + 2,
			police = if inc.unseen then nil else found + 10,
			assoc = if inc.unseen then nil else found + 18,
			raid = if inc.raidDay and not inc.late then found + 80 else nil,
			breakAt = if inc.broke then 54 + math.min(85, (inc.breakDays or 7) * DAY) + (if inc.unseen then 0 else found) else nil,
		}
		if inc.posted then
			inc.at.raid, inc.at.breakAt = pacer.cfg.posted.hold, nil
		end
		table.insert(incidents, inc)
		local rw = HW.rankWord(inc.readRank)
		stage(inc, "appeared", says(inc, "appeared"))
		fx("gateOpen", { id = inc.id })
		if Ev then
			Ev.gateOpened(inc) -- (city events: the Hunters near it see it open)
		end
		Npcs.react(inc.ground or inc.pos, if inc.urban then 140 else 90, Map.shelters, Map.waypoints)
		-- (who is near hears it's beside them; who is far off is told the way: the HUD's tracker
		-- points at the nearest Gate too, when none is near)
		-- (only a Gate that fits them and stands near them; every other one is on the tracker and in the news)
		if S.HunterLive.voice and not inc.posted then
			for player, at in walkers() do
				local d = Vector3.new(inc.pos.X - at.X, 0, inc.pos.Z - at.Z).Magnitude
				S.HunterLive.voice.tell({ players = { player }, key = "gate:" .. tostring(inc.id), title = "A GATE NEAR YOU", rank = inc.readRank, at = inc.pos, tone = "warning", text = string.format("%s, %d m %s of you. It looks %s.", inc.label, math.floor(d / 10 + 0.5) * 10, compass(at, inc.pos), rw) })
			end
		end
		return inc
	end

	-- a life hears about it (the walking players are there: it's in their news)
	local function lifeNews(inc: any, text: string, tone: string?)
		for player, session in S.sessions do
			local life = lifeOf(session)
			local ch = player.Character
			if life and ch and ch:GetAttribute("HunterLive") then
				HW.addNews(life, "live", text, tone or "plain")
			end
		end
	end

	local function endIncident(inc: any)
		-- (who stood by it to the end, who held its break: the long game's XP)
		if Prog then
			pcall(Prog.incidentEnd, inc)
		end
		if inc.left and S.HunterLive.order then
			pcall(S.HunterLive.order.gone, inc) -- (whoever left it to others hears how it ended)
		end
		for _, r in inc.responders do
			Npcs.removeResponder(r)
		end
		for _, m in table.clone(inc.monsters) do
			Npcs.removeMonster(m)
		end
		local i = table.find(incidents, inc)
		if i then
			table.remove(incidents, i)
		end
		Npcs.removeDanger(inc.id)
		fx("gateClose", { id = inc.id })
		-- (the shops round it open their shutters again; its broken street's repair crew comes)
		pcall(Map.openShops, inc.id)
		if Ev and Ev.repair then
			pcall(Ev.repair, inc.id)
		end
		if inc.stair then
			pcall(function()
				inc.stair:Destroy()
			end)
			inc.stair = nil
		end
		broadcast()
		newsToScreen()
		Npcs.calm()
	end

	-- (a spot round it on open ground, with a clear line to it: never in a wall or a shop)
	local function ring(inc: any, radius: number, n: number, k: number): Vector3
		local a = (k / n) * math.pi * 2
		local base = inc.ground or inc.pos
		local ok, at = pcall(Map.standSpot, base, radius, a)
		if ok and typeof(at) == "Vector3" then
			return at + Vector3.new(0, 0.7, 0)
		end
		return base + Vector3.new(math.cos(a) * radius, 0.7, math.sin(a) * radius)
	end
	-- (a responder's spot: one of ring's, spread out: never on another responder at this Gate,
	-- nor in the portal itself, where ring's search ends up when it finds no open ground)
	local function spotFor(inc: any, radius: number, n: number, k: number): Vector3
		local taken = {}
		for _, r in inc.responders or {} do
			local rr = r.model and r.model.PrimaryPart
			if rr and r.model.Parent then
				table.insert(taken, rr.Position)
			end
		end
		return Npcs.spreadSpot(inc.ground or inc.pos, radius, n, k, taken, function(rad: number, kk: number): Vector3
			return ring(inc, rad, n, kk)
		end)
	end

	local function tick(inc: any, now: number)
		local t = now - inc.t0
		local A = inc.at
		if A.discovered and t >= A.discovered and inc.stage == "appeared" then
			stage(inc, "discovered", says(inc, "discovered"))
			fx("siren", { id = inc.id, on = true })
			-- (the shops nearest it pull their shutters down)
			pcall(Map.closeShops, inc.id, inc.ground or inc.pos, 110)
		end
		if A.police and t >= A.police and not inc.police then
			inc.police = true
			for k = 1, 3 do
				local r = Npcs.responder("police", spotFor(inc, 26, 3, k), inc.pos)
				table.insert(inc.responders, r)
				-- (on the street, held at the tape: no sliding, tipping or piling up)
				pcall(Npcs.plant, r, inc.pos, (inc.ground or inc.pos).Y)
			end
			fx("cordon", { id = inc.id, radius = 24 })
			stage(inc, "response", says(inc, "police"))
		end
		if A.assoc and t >= A.assoc and not inc.assoc then
			inc.assoc = true
			for k = 1, 2 do
				local r = Npcs.responder("staff", spotFor(inc, 18, 4, k + 0.5), inc.pos)
				table.insert(inc.responders, r)
				pcall(Npcs.plant, r, inc.pos, (inc.ground or inc.pos).Y)
			end
			stage(inc, "response", says(inc, "reading"))
			lifeNews(inc, string.format("LIVE: %s Gate at %s.", HW.rankWord(inc.readRank), inc.label), if inc.readRank >= 4 then "danger" else "plain")
		end
		if A.raid and t >= A.raid and not inc.raidSent then
			inc.raidSent = true
			local n = math.clamp(3 + math.floor(inc.readRank / 2), 3, 6)
			inc.raiders = {}
			-- (a held Gate's team is its guild's own people: server/HunterLive/GateAccess)
			local team = GA and GA.team and GA.team(inc, n)
			for k = 1, n do
				local who = team and team[k]
				local r = Npcs.responder("hunter", spotFor(inc, 40, n, k), inc.pos, who and who.look)
				if who then
					pcall(GA.sign, r, who.m, who.def)
				end
				r.falls = { name = who and who.name or "the raid Hunter" }
				table.insert(inc.responders, r)
				table.insert(inc.raiders, r)
				r.hum:MoveTo(inc.pos)
			end
			stage(inc, "active", says(inc, "raid"))
			inc.enterAt = t + 8
		end
		-- the raid goes in: the Hunters vanish into the Gate
		if inc.enterAt and t >= inc.enterAt and not inc.inside then
			inc.inside = true
			for _, r in inc.raiders or {} do
				fx("enter", { id = inc.id, at = { r.model.PrimaryPart.Position.X, r.model.PrimaryPart.Position.Y, r.model.PrimaryPart.Position.Z } })
				r.model.Parent = nil
			end
            -- NPC dispatch does not reveal the player's Gate type.
			inc.resolveAt = t + (if inc.kind == "red" then 70 elseif inc.kind == "double" then 55 else 62)
		end
		-- inside: cleared (or the red/double story ends)
		if inc.resolveAt and t >= inc.resolveAt and not inc.resolved and not inc.broke then
			inc.resolved = true
			local back = #(inc.raiders or {})
			if inc.outcome == "red_lost" or inc.outcome == "double_lost" then
				back = 0
			elseif inc.outcome == "red_survivors" or inc.outcome == "double_survivors" then
				back = math.max(1, math.floor(back / 2))
			end
			for k, r in inc.raiders or {} do
				if k <= back then
					r.model.Parent = Npcs.folder
					r.model:PivotTo(CFrame.new(inc.pos + Vector3.new(k * 3 - 6, 3, 6)))
				end
			end
			inc.red = false
			inc.sealed = false
			inc.closing = true
			inc.closeAt = t + 14
			local text = HW.headline(inc, cfg)
			stage(inc, "resolved", text)
			lifeNews(inc, "LIVE: " .. text, if back == 0 then "strange" else "good")
		end
		-- the break (a Monarch in the city, or nearly: the Gate holds on until it has gone. One that was announced
		-- already, a storm's, or one somebody opened by hand breaks when it was told to)
		if A.breakAt and t >= A.breakAt and not inc.broken and not (inc.storm or inc.unstable or inc.byHand) and S.HunterLive.events and S.HunterLive.events.breakWait then
			local hold = S.HunterLive.events.breakWait()
			A.breakAt = if hold > 0 then t + hold else A.breakAt
		end
		if A.breakAt and t >= A.breakAt and not inc.broken then
			inc.broken = true
			inc.breakOut = true -- what the street sees (inc.broke is the engine's plan)
			local count = ({ 7, 6, 5, 4, 3, 2 })[inc.rank]
			if inc.outcome == "break_spread" then
				count += 2
			elseif inc.outcome == "zone_lost" then
				count += 4
			end
			-- one family comes out of a Gate (its own dungeon's): fighters, a support, a leader and
			-- weaker kin (Hunter/Monsters.packFor, via Npcs.spawnPack)
			for _, m in Npcs.spawnPack(inc.rank, inc.pos, inc.id, count) do
				Npcs.holdLine(m)
				table.insert(inc.monsters, m)
			end
			inc.monstersLeft = count
            inc.collapseAt=t+26
			stage(inc, "escalated", says(inc, "break"))
			fx("break", { id = inc.id })
			fx("siren", { id = inc.id, on = true })
			pcall(Map.closeShops, inc.id, inc.ground or inc.pos, 200)
			-- (a break: the ring nobody walks into grows, and everyone near runs)
			Npcs.addDanger(inc.id, inc.ground or inc.pos, Npcs.CLEAR + 12)
			Npcs.react(inc.ground or inc.pos, 220, Map.shelters, Map.waypoints)
			if S.HunterLive.voice then
				S.HunterLive.voice.tell({ key = "gate:" .. tostring(inc.id), title = "DUNGEON BREAK", anyRank = true, at = inc.pos, reach = 420, tone = "danger", text = string.format("%s: monsters are in the street. Fight, or get to a shelter.", inc.label) })
			end
			lifeNews(inc, string.format("LIVE: Dungeon Break at %s (%s).", inc.label, HW.rankWord(inc.rank)), "danger")
			-- the Association sends Hunters to contain it (later, in a stretched world)
			local _, mode = worldMode()
			inc.reliefAt = t + 18 / math.max(0.3, mode.capacity or 1)
			inc.breakEnd = t + (if inc.outcome == "zone_lost" then 200 elseif inc.outcome == "break_spread" then 140 else 95)
			if Ev then
				Ev.breakBegan(inc) -- (city events: waves, the keeper, the evacuation)
			end
		end
		if inc.reliefAt and t >= inc.reliefAt and not inc.relief then
			inc.relief = true
			local n = math.clamp(2 + inc.rank, 3, 7)
			-- (a guild's own Gate: its people come first, the Association fills up: GateAccess.relief)
			local team, said = {}, nil
			if GA and GA.relief then
				team, said = GA.relief(inc, n)
			end
			for k = 1, n do
				local who, class = team[k], NpcHuntersLib.ROTATION[(k - 1) % #NpcHuntersLib.ROTATION + 1]
				class = if who then who.class else class
				local r = Npcs.responder("hunter", spotFor(inc, 70, n, k), inc.pos, who and who.look, class)
				if who then
					pcall(GA.sign, r, who.m, who.def)
				end
				r.fighter = true
				r.falls = { name = who and who.name or "the " .. class } -- (knocked down first, and can be helped up: Allies, Downed)
				-- (the Association sends Hunters of the break's own rank, a tank and a healer first,
				-- each with its class's real moves: server/HunterLive/Allies, NpcHunters)
				r.rank = inc.rank
				local cls = Npcs.dressAlly and Npcs.dressAlly(r, inc.rank, class)
				r.hum.MaxHealth = math.floor(NpcHuntersLib.ALLY_HP[math.clamp(inc.rank, 1, 6)] * ((cls and cls.hp) or 1))
				r.hum.Health = r.hum.MaxHealth
				r.model:SetAttribute("Rank", inc.rank)
				table.insert(inc.responders, r)
			end
			stage(inc, "escalated", said or says(inc, "relief"))
		end
		if inc.broken then
			local alive = 0
			for _, m in table.clone(inc.monsters) do
				if m.hum.Health <= 0 or not m.model.Parent then
					local i = table.find(inc.monsters, m)
					if i then
						table.remove(inc.monsters, i)
					end
					local pos = m.model.PrimaryPart and m.model.PrimaryPart.Position
					if pos then
						fx("kill", { at = { pos.X, pos.Y, pos.Z }, rank = m.rank, kind = m.kind })
                        if math.random()<.1 then dropCrystal(pos,m.rank) end
					end
					task.delay(0.6, function()
						Npcs.removeMonster(m)
					end)
				else
					alive += 1
				end
			end
			inc.monstersLeft = alive
            if inc.collapseAt and t>=inc.collapseAt and alive>=2 then
                local severe=inc.outcome=="zone_lost" or inc.outcome=="break_spread" or inc.rank>=5 or alive>=5
                if severe and (inc.ruins or 0)<(if inc.outcome=="zone_lost" then 3 else 1) then
                    inc.collapseAt=t+32
                    if Map.collapseNear(inc.ground or inc.pos,90+inc.rank*20) then
                        inc.ruins=(inc.ruins or 0)+1
                        lifeNews(inc,"LIVE: A building fell near "..tostring(inc.label)..". Repairs are underway.","danger")
                    end
                end
            end
			-- (city events: an event's break is over when the event says so)
			if ((alive == 0 and inc.relief) or t >= (inc.breakEnd or math.huge)) and not (Ev and Ev.holdsBreak(inc, t)) then
				for _, m in table.clone(inc.monsters) do
					Npcs.removeMonster(m)
				end
				inc.monsters = {}
				inc.monstersLeft = 0
				inc.closing = true
				inc.closeAt = t + 10
				inc.broken = false
				inc.at.breakAt = nil
				local text = HW.headline(inc, cfg)
				stage(inc, "aftermath", text)
				lifeNews(inc, "LIVE: " .. text, "danger")
				fx("siren", { id = inc.id, on = false })
			end
		end
		if inc.closeAt and t >= inc.closeAt then
			fx("siren", { id = inc.id, on = false })
			endIncident(inc)
		end
		-- a Gate nobody ever finds and that never breaks (shouldn't happen) still ends
		if t > 420 then
			endIncident(inc)
		end
	end

	Npcs.provoked = provoked
	-- (builds) an NPC Hunter's archetype: dealt when they first fight, shown on them, and it
	-- moves how hard and how often they hit
	local function responderArch(r: any): any
		if r.arch == nil then
			local list = BuildsMod and BuildsMod.ARCHETYPES
			local a = list and list[math.random(1, #list)]
			local L = (a and a.live) or {}
			r.arch = {
				name = a and a.name,
				dmg = 1 + (L.dmg or 0) + (L.attack or 0) + 0.5 * (L.skill or 0) + 0.3 * (L.execute or 0) + 0.3 * (L.rage or 0) + (L.crit or 0),
				cd = 1 - math.min(0.3, (L.haste or 0) + 0.5 * (L.cool or 0)),
			}
			if a and r.model then
				r.model:SetAttribute("Archetype", a.name)
			end
		end
		return r.arch
	end
	-- Hunters (NPC) fight the monsters out in the street (and a raid's party in its Gate): each as
	-- its class (server/HunterLive/Allies); the plain swipe below only if that didn't load
	-- (guild wars: server/HunterLive/GuildWars, installed with the handlers)
	local GuildWarsMod: any = nil
	local function stepResponders(now: number)
		-- (the hostile NPC Hunters who fell: server/HunterLive/NpcHunters; the guild wars' battles)
		pcall(NpcHuntersLib.step, now)
		if GuildWarsMod then
			pcall(GuildWarsMod.step, now)
		end
		pcall(KillersLib.step, now) -- (Hunter-killers fought in the street)
		for _, r in Npcs.responders do
			if AlliesMod and r.kind == "hunter" and r.fighter and r.model.Parent then
				if r.hum.Health > 0 then
					responderArch(r)
					local ok, err = pcall(AlliesMod.step, r, now)
					if not ok and not r.warned then
						r.warned = true
						warn("[HunterLive] an NPC Hunter's turn failed: " .. tostring(err))
					end
				end
			elseif r.kind == "hunter" and r.fighter and r.model.Parent and r.hum.Health > 0 then
				local root = r.model.PrimaryPart
				-- (a raid ally fights the monsters of its own dungeon, close by; a Hunter in the
				-- street, anything within a block)
				local best, bd = nil, if r.dungeon then 70 else 160
				for _, m in Npcs.monsters do
					local mr = m.model.PrimaryPart
					if mr and m.hum.Health > 0 and not m.watcher and (r.dungeon == nil or m.dungeon == r.dungeon) then
						local d = (mr.Position - root.Position).Magnitude
						if d < bd then
							best, bd = m, d
						end
					end
				end
				if best then
					r.hum:MoveTo(best.model.PrimaryPart.Position)
					if bd < 8 + (best.def.size or 1) * 2 and now > r.cool then
						local am = responderArch(r)
						r.cool = now + 0.9 * am.cd
						-- (an ally hits as hard as its own rank; a passing Hunter, as hard as the monster's)
						best.hum:TakeDamage(RANK_DMG[math.clamp(r.rank or best.rank, 1, 6)] * 0.8 * am.dmg * Scaling.SOFT_HP[math.clamp(best.rank or 1, 1, 6)])
						local a, b = root.Position, best.model.PrimaryPart.Position
						fx("slash", { from = { a.X, a.Y, a.Z }, to = { b.X, b.Y, b.Z }, rank = best.rank, kind = best.kind })
					end
				elseif r.follow then
					r.hum:MoveTo(r.follow)
				end
			end
		end
	end

	-- ── players in the city ──
	local walking: { [Player]: any } = {}
	pcall(function() -- (the map is loaded ahead of whoever flies, gallops or sails)
		require(script:WaitForChild("FarSight")).start(walking)
	end)
	-- (weapon levels) the weapon in hand grows with use; a new level says so
	local function weaponGrow(life: any, n: number, who: Player?)
		local WL = Forge.Levels
		local id = life and life.gear and life.gear.weapon
		if not WL or type(id) ~= "string" or n <= 0 then
			return
		end
		local up = WL.add(life, id, n)
		if up then
			local player = who
			if not player then
				for p in walking do
					local session = S.sessions[p]
					if session and lifeOf(session) == life then
						player = p
						break
					end
				end
			end
			if player then
				local def = sim.pack.gear and sim.pack.gear[id]
				S.pushTo(player, { toast = string.format("%s reached level %d: +%d%% weapon power.", (def and def.name) or "Your weapon", up, math.floor(WL.PER_LEVEL * (up - 1) * 100 + 0.5)) })
			end
		end
	end
	-- the dungeons (server/HunterLive/Dungeon.luau), set up further down
	local D: any = nil
	-- (duels, fought for real: server/HunterLive/Arena.luau; installed below)
	local Ar: any = nil
	-- (who is casting right now: heals and buffs never land on the caster's duel opponent)
	local casterNow: Player? = nil
	-- (how long YOU DIED stays over the city before the life's own end plays; how long KNOCKED
	-- OUT stays before you're back on your feet at the clinic: client/UI/FellScreen)
	local FELL_HOLD = 7
	local lastHurt: { [Player]: any } = {}
	-- (out of the fight in the city: after CITY_REST seconds, CITY_REGEN of Health a second)
	local CITY_REST, CITY_REGEN = 8, 0.03
	-- (v-grips) out of the fight in the city this long (no blow, no move, not hurt): the weapon
	-- goes to its carry slot on the back or the hip; a blow or DRAW WEAPON brings it back
	local CALM_SHEATHE, CALM_CLEAR = 15, 60
	local fell: any = nil
	-- (the life's home: its front door and the inside you walk into; set once the city is up)
	local HomesApi: any = nil

	-- (a weapon swapped mid-walk: what's in hand, the class and the rank the skill bar was last
	-- told; checked every second, refreshGear below)
	local gearKey: { [Player]: string } = {}
	local function gearKeyOf(session: any): string
		local life = lifeOf(session)
		local gear = life and life.gear
		return table.concat({ tostring(gear and gear.weapon), tostring(classOf(life)), tostring(rankOf(session)), tostring(life and life.age), tostring(Progression.levelOf((session.profile.Data.hlProg or {}).xp or 0)), Abilities.openKey((session.profile.Data.hlProg or {}).open) }, "|")
	end
	-- (a ride: how much faster the life's bike, car or helicopter takes it round the walked city,
	-- Games/BitLeveling/Gear citySpeed; never in a Gate or the sparring hall)
	local function rideSpeedOf(life: any): (number, string?)
		local id = life and life.gear and life.gear.ride
		local def = id and sim.pack.gear and sim.pack.gear[id]
		local k = def and tonumber(def.citySpeed)
		if not k then
			return 1, nil
		end
		return math.clamp(k, 1, 2), def.name
	end
	-- THE ONE RULE for how fast a Hunter's own legs go: the rank's pace, what's worn, their Agility, the
	-- class upgrade, a Scout's path, the stars on the tree. Whoever sets it asks here (a body just made, a
	-- change of gear, out of a Gate, on and off a ride), or one of them forgets the Agility
	function PW.legs(session: any, life: any): number
		local n = (1 + (buildLive(life).speed or 0) + PW.run(life)) * (if Up then Up.body(session).speed else 1)
		if life and life.flags and life.flags.raidPath == "Scout" then
			n *= 1.08 + math.clamp(life.stats and life.stats.agility or 0, 0, 100) / 1000
		end
		return n
	end
	-- how hard they push off the ground: the rank's, or their beast's leap
	function PW.jump(session: any): number
		local beast = if Up and Up.beast then Up.beast(session) else nil
		return (50 + rankOf(session) * 6) * (if beast then beast.leap else 1)
	end
	function PW.pace(session: any, life: any): number
		return (RANK_SPEED[rankOf(session)] or 16) * PW.legs(session, life) * (if Prog and Prog.pace then Prog.pace(session) else 1)
	end
	-- the walking speed out in the city: their own, or the ride's (its legs, not theirs; never slower than on foot)
	local function citySpeedOf(session: any, life: any, inGate: boolean): number
		local own = PW.pace(session, life)
		-- (on their class's own beast, Upgrades.callBeast: their pace, times the beast's)
		local beast = if not inGate and Up and Up.beast then Up.beast(session) else nil
		if beast then
			return math.max(own * 1.15, math.min(own * beast.speed, 64))
		end
		local ride = if inGate then 1 else (rideSpeedOf(life))
		if ride <= 1 then
			return own
		end
		return math.max(own, RANK_SPEED[rankOf(session)] * (1 + (buildLive(life).speed or 0)) * ride * (if Up then Up.body(session).speed else 1))
	end
	-- ONE CHARACTER: the life's own look (life.r6: what the life screens draw), and what it earned on
	-- top of it, built as every viewport builds it (Hunter/OneLook) -> the look, the options, what's
	-- worn by slot (an attribute)
	local function figureOf(session: any): (any, any, string)
		local life = lifeOf(session)
		local look = if life and type(life.r6) == "table" then life.r6 else lookOf(session)
		-- (builds) what's worn (Hunter/Wearables): the accessories the rig draws for it
		local wornIds, wornAttr = nil, ""
		if Wear and life then
			local ok, ids, attr = pcall(Wear.visuals, sim, life)
			if ok then
				wornIds = ids
				wornAttr = attr or ""
			end
		end
		local o = OneLook.opts({ r6 = look, rank = rankOf(session), class = classOf(life), gear = if life and Wear and Wear.shownGear then Wear.shownGear(life) else life and life.gear, worn = wornIds,
			crown = if Up and Up.wear then Up.wear.worn(session) else nil })
		return look, o, wornAttr
	end
	PW.figureOf = figureOf -- (the star of the Monarch Invasion's scene, for a screen without their body)
	-- (how many dodges in a row this body has: the build's, a level's)
	function PW.dodgesOf(session: any, bl: any): number
		return math.max(1, 2 + math.floor(bl.dodge or 0) + (if PW.perk(session, "dodge") then 1 else 0))
	end
	--[[ WHAT YOU PUT ON SHOWS AT ONCE. Whenever this body should look other than it does (an armor, boots or a
		jewel put on, taken off, hidden or sold, a loadout, a crown, a rank, new clothes), only the pieces that
		differ change hands, on the body that is walking (R6Rig.redress): in the street, at home and in a Gate,
		with no trip to MY LIFE and back. What is worn counts from that moment too: Health, pace, dodges.
			PW.dressKey(session, figureOf(session)) -> string      two bodies with the same one look the same
			PW.redress(player, session) -> did anything change?    (refreshGear: at every change of gear, and
			                                                       every second for whatever came another way) ]]
	function PW.dressKey(session: any, look: any, o: any, worn: string): string
		-- (the look is a big table that hardly ever changes: read again only when it is another one)
		if session.lookWas ~= look then
			local function flat(v: any): string
				if type(v) ~= "table" then
					return tostring(v)
				end
				local list = {}
				for k, x in v do
					table.insert(list, tostring(k) .. "=" .. flat(x))
				end
				table.sort(list)
				return "{" .. table.concat(list, ",") .. "}"
			end
			session.lookWas, session.lookKey = look, flat(look)
		end
		local gear = {}
		local life = lifeOf(session)
		for slot, id in (life and life.gear) or {} do
			if slot ~= "weapon" and slot ~= "ride" then
				table.insert(gear, slot .. "=" .. tostring(id))
			end
		end
		table.sort(gear)
		return table.concat({ session.lookKey, tostring(o.rank), tostring(o.class), tostring(o.element), tostring(o.armorGear), tostring(o.bootsGear),
			tostring(o.crown), table.concat(o.accessories or {}, ","), worn, table.concat(gear, ",") }, "#")
	end
	function PW.redress(player: Player, session: any): boolean
		local w, ch, life = walking[player], player.Character, lifeOf(session)
		if not w or not ch or not life or not ch:GetAttribute("HunterLive") then
			return false
		end
		local look, o, worn = figureOf(session)
		local key = PW.dressKey(session, look, o, worn)
		if w.dress == key then
			return false
		end
		w.dress = key -- (once for every change, also when it goes wrong: never again every second)
		local ok, err = pcall(R6Rig.redress, ch, look, o)
		if not ok then
			warn("[BitLeveling] new clothes couldn't be put on: " .. tostring(err))
		end
		ch:SetAttribute("Wearables", worn)
		if w.sheathed then
			pcall(WeaponModels.sheathe, ch, true) -- (a weapon put away sits over what is worn now)
		end
		-- and what it gives
		buildCache[life] = nil
		PW.sync(session)
		local bl = buildLive(life)
		ch:SetAttribute("Archetype", bl.archetypeName)
		local most = PW.dodgesOf(session, bl)
		if most ~= w.dodgeMax then
			-- (one more fills up by itself: putting boots on and off is no way to dodge for ever)
			w.dodgeMax, w.dodges = most, math.min(w.dodges or most, most)
			ch:SetAttribute("DodgeMax", most)
			ch:SetAttribute("Dodges", w.dodges)
		end
		local prank = rankOf(session)
		if ch:GetAttribute("Rank") ~= prank then
			ch:SetAttribute("Rank", prank)
			local hum = ch:FindFirstChildOfClass("Humanoid")
			if hum then
				hum.JumpPower = PW.jump(session)
			end
		end
		if Prog then
			Prog.after(player, session)
		end
		return true
	end
	-- (lying in the street: nothing else takes them away from there, and nothing they press makes them whole)
	function PW.isDown(player: any): boolean
		local o = PW.downed and PW.downed.out[player]
		return o ~= nil and o.model == player.Character
	end
	-- DOWN OUT HERE (HunterLive/Downed): on their feet again where they lie, a third of their Health
	function PW.lies(player: Player, session: any, life: any, model: any, rest: (boolean?) -> (), more: any): boolean
		local Downed = PW.downed
		return Downed.outside({
			player = player, name = life.first or player.DisplayName, model = model, parent = Workspace:FindFirstChild("BitLevelingLive") or Workspace, total = more.total,
			noGive = more.noGive, cost = more.cost or (if sim:livesOf(life).left > 1 then "you lose one of your lives" else "this life ends"),
			hope = function(): boolean
				return PW.someoneNear(player, model:GetPivot().Position)
			end,
			can = function(helper: any): boolean
				return walking[helper] ~= nil and PW.outHere(helper)
			end,
			up = function(where: CFrame, share: number): boolean
				if player.Character ~= model or not walking[player] or life ~= lifeOf(session) or not life.alive then
					return false
				end
				local ch = PW.spawn(player, session, where)
				local h = ch and ch:FindFirstChildOfClass("Humanoid")
				local w = walking[player]
				if not h or not w then
					return false
				end
				h.Health = h.MaxHealth * share
				local up = (require(hunter:WaitForChild("Limp")) :: any).RISE
				w.invulnUntil, w.stunUntil = os.clock() + up + 2, os.clock() + up
				return true
			end,
			rest = function()
				rest(false)
			end,
			gone = function()
				rest(true)
			end,
			thanks = function(helper: any)
				if helper then
					PW.helpedUp(helper, player, nil, true)
				end
			end,
		})
	end
	local function spawnCharacter(player: Player, session: any, at: CFrame?)
		if not session.openingFinished then return nil end
		if PW.isDown(player) then return nil end -- (they lie there: only a hand, or the end of the time, brings a new body)
		local old = player.Character
		local life = lifeOf(session)
        if life and life.alive and life.flags.licensed and not life.flags.classKitIssued then
            local base=({fighter="jr_licence_blade",mage="apprentice_wand",assassin="alley_twins",ranger="hunting_bow",tanker="riot_shield",healer="field_lantern"})[classOf(life)]
            if base then
                local id=HW.weapons().gearId(base,1,false)
                if life.gear and life.gear.weapon then life.flags.classKitIssued=true
                elseif sim.pack.gear[id] and sim:giveGear(life,id,{}) then life.flags.classKitIssued=true end
            end
        end
		Forge.finish(life) -- (one of THE SYSTEM's weapons from before they came finished)
		local look, o, wornAttr = figureOf(session)
		local dress = PW.dressKey(session, look, o, wornAttr)
		local hair = nil
		local tpl = ensureHair(look.hair)
		if tpl then
			hair = tpl:Clone()
		end
		local bl = buildLive(life)
		local prank = rankOf(session)
		local item = if type(o.weapon) == "table" then o.weapon else nil
		o.name = player.Name
		o.hair = hair
		local model = R6Rig.build(look, o)
		-- (enchants: the weapon glows in the enchant's colour, an Infusion recolours it)
		if item and item.enchants and #item.enchants > 0 then
			pcall(WeaponModels.enchant, model, item.enchants)
		end
		local hum = model:FindFirstChildOfClass("Humanoid") :: Humanoid
		-- (what bumps into the world is an upright box: a roll no longer turns the torso through the floor)
		require(hunter:WaitForChild("Steady")).body(model)
		PW.downed = PW.downed or require(script:WaitForChild("Downed")) -- (whoever goes down goes limp, and can be helped up)
		PW.downed.event = event
		PW.downed.onHelped = PW.helpedUp
		PW.downed.ready(hum)
		PW.sync(session)
		hum.MaxHealth = PW.health(session) -- (rank, Vitality, stars, what's worn, the upgrade: Hunter/Scaling)
        local ratio=math.clamp((life.stats[sim.vital] or sim:maxHealthOf(life))/math.max(1,sim:maxHealthOf(life)),.01,1)
        local priorHum=old and old:FindFirstChildOfClass("Humanoid")
        if walking[player] and priorHum and priorHum.Health>0 then ratio=math.min(ratio,priorHum.Health/math.max(1,priorHum.MaxHealth)) end
        hum.Health=math.max(1,hum.MaxHealth*ratio)
		hum.WalkSpeed = PW.pace(session, life)
		hum.JumpPower = 50 + prank * 6
		hum.DisplayName = player.DisplayName .. (if prank > 0 then " [" .. HW.rankLetter(prank) .. "-rank]" else "")
		model:SetAttribute("HunterLive", true)
		pcall(function()
			player:SetAttribute("LivesLeft", sim:livesOf(life).left) -- (Easy has two: the warnings say so)
		end)
		model:SetAttribute("Rank", prank)
        -- A pair of illuminated service pins follows the torso through outfits.
        local torso=model:FindFirstChild("Torso") or model:FindFirstChild("UpperTorso")
        if torso then
            for _,pin in {{"ws_isle_end","ws_isle_sealed",-.56,Color3.fromRGB(93,242,222)},
                    {"ws_crown_end","ws_crown_sealed",.56,Color3.fromRGB(222,151,255)}} do
                if life.flags[pin[1]] then
                    local medal=Instance.new("Part")
                    medal.Name="RescueBadge"
                    medal.Size=Vector3.new(.25,.25,.075)
                    medal.CFrame=torso.CFrame*CFrame.new(pin[3],.55,-torso.Size.Z/2-.14)*CFrame.Angles(0,0,math.pi/4)
                    medal.Material=if life.flags[pin[2]] then Enum.Material.Neon else Enum.Material.Metal
                    medal.Color=if life.flags[pin[2]] then pin[4] else Color3.fromRGB(176,126,84)
                    medal.Massless=true medal.CanTouch=false medal.CanQuery=false medal.CanCollide=false
                    local join=Instance.new("WeldConstraint")
                    join.Part0=torso join.Part1=medal join.Parent=medal
                    medal.Parent=model
                end
            end
        end
		-- (builds) what's worn, by slot ("head=wr_...,ear=wr_..."), and the archetype
		model:SetAttribute("Wearables", wornAttr)
		model:SetAttribute("Archetype", bl.archetypeName)
		local cls = classOf(life)
		if cls and prank > 0 then
			model:SetAttribute("Class", cls)
			model:SetAttribute("Ride", select(2, rideSpeedOf(life))) -- (what they own to drive is there from the first step)
			model:SetAttribute("RideId", life.gear and life.gear.ride) -- (which one: client/RideModels)
			setBarAttributes(model, session, life, cls)
		end
		if at then
			-- (into a dungeon: where its way in is, facing in)
			model:PivotTo(at)
		else
            -- (MY LIFE and back: where they last stood, else home)
            local back=session.backAt
            local spot=if back then back.Position else Map.home or Map.spawns[1] or Vector3.new(0,4,0)
            if Workspace.StreamingEnabled then pcall(player.RequestStreamAroundAsync,player,spot,if back then 1 else 2) end
            local p=spot+Vector3.new(0,.35,(player.UserId%3-1)*1.6)
            model:PivotTo(if back then back else CFrame.lookAt(p,p+Vector3.xAxis))
        end
        if life ~= lifeOf(session) or not player.Parent then model:Destroy() return nil end
        PW.downed.born(player, model) -- (helped up: they get up from where they lay)
        model.Parent = Workspace
        player.Character = model
        if old and old~=model then old:Destroy() end
		pcall(function()
			(model.PrimaryPart :: BasePart):SetNetworkOwner(player)
		end)
        -- (put down in the street before their computer has it: never left to fall, Landing)
        if not at then
            require(script.Landing).watch(player,model,model:GetPivot(),function()
                return walking[player]~=nil and not walking[player].dungeon and not model:GetAttribute("AtHome") and not model:GetAttribute("Arena") and not model:GetAttribute("Dungeon")
            end)
        end
		hum.Died:Connect(function()
            if player.Character~=model or not walking[player] or life~=lifeOf(session) or not life.alive then return end
            PW.downed.lay(model, player.UserId)
			if D and D.onDown(player) then
				return
			end
			-- (the sparring hall says how its own duels end)
            if Ar and Ar.onDown(player) then return end
			if player.Character ~= model or not walking[player] or life ~= lifeOf(session) or not life.alive then return end
            local hurt = lastHurt[player]
            lastHurt[player] = nil
            local byBlow = hurt ~= nil and os.clock() - hurt.t <= FELL_WINDOW -- (looked at now: they may lie there for a while)
            local isle = S.HunterLive.arcs and S.HunterLive.arcs.islandAt and S.HunterLive.arcs.islandAt(model:GetPivot().Position)
            -- (in a Monarch Invasion the medics bring you back, a few seconds later, at the edge of the fight)
            local sky, wait = false, nil
            if not isle and S.HunterLive.monarch then
                sky, wait = S.HunterLive.monarch.down(player,model,function(spot) if walking[player] and player.Parent and player.Character==model then PW.downed.settle(player,"time") spawnCharacter(player,session,spot) end end)
            end
            -- WHAT IT COSTS when nobody helps them up. left: their connection went while they lay there, so only
            -- what is written down (they would get out of it by leaving)
            local function rest(left: boolean?)
			if not left and (player.Character ~= model or not walking[player]) or life ~= lifeOf(session) or not life.alive then return end
            if sky then return end -- (the Invasion's own clock has them)
            -- (on an arc island the medics bring you back: it is never the end of a life)
            if isle then
                if left then return end
                local home=Map.harbour and CFrame.new(Map.harbour.pos+Vector3.new(0,4,12)) or nil
                spawnCharacter(player,session,home)
                S.pushTo(player,{toast="You went down on the island. The medics brought you back to the city."})
                return
            end
            local report = sim.newReport()
            -- (no blow did it: a reset, a fall out of the world. Not a death, but not free: you black
            -- out and wake at a clinic, and pay its bill. KNOCKED OUT says so: client/UI/FellScreen)
            if not byBlow and HW and HW.knockedOut then
                local okKo, bill, line = pcall(HW.knockedOut, sim, life, report)
                if left then return end
                if okKo then
                    S.pushTo(player, S.lifeResponse(session, report))
                else
                    warn("[HunterLive] the clinic: " .. tostring(bill))
                end
                event:FireClient(player, { fx = "fell", kind = "knockout", hold = KNOCKOUT_HOLD, where = "city", bill = if okKo then bill else 0, line = if okKo then line else nil, name = life.first, age = life.age })
                task.delay(KNOCKOUT_HOLD, function()
                    if walking[player] and player.Parent and player.Character == model then
                        spawnCharacter(player, session)
                    end
                end)
                return
            end
            -- (the record says how it happened out here, and what it costs: Engine/HunterWorld)
            local where = tostring(model:GetAttribute("LastHitAt") or "the street")
            if HW and HW.fellInFight then
                pcall(HW.fellInFight, sim, life, report, { where = where, rank = hurt and hurt.rank })
            end
            if life.alive then sim:kill(life,report,"Fell in the city at age "..tostring(life.age)) end
            if Prog then pcall(Prog.down,player) end
            if left then return end
            if life.alive then
                -- (another life to spend: Easy. Back on the street, whole)
                spawnCharacter(player,session,nil)
                local res=S.lifeResponse(session,report)
                res.toast="You got back up. This was one of your lives."
                S.pushTo(player,res)
                return
            end
            -- (YOU DIED on screen, then out of the city and the life's own end: `fell` above)
            if fell then
                fell(player, session, report, "city")
                return
            end
            walking[player], gearKey[player] = nil,nil
            event:FireClient(player,{walk=false})
            local response = S.lifeResponse(session,report)
            response.applyAll = true
            response.toast = "Life ended • Start a new life."
            S.pushTo(player,response)
            task.delay(2,function()
                if player.Character == model then player.Character=nil model:Destroy() end
            end)
            end
            -- THEY LIE DOWN FIRST: anybody near can help them up, and nobody lies about for nobody (HunterLive/Downed)
            if not PW.lies(player, session, life, model, rest, {
                total = wait, noGive = sky, cost = if sky then "the medics carry you to the edge of the fight" elseif isle then "the medics take you back to the city" elseif not byBlow then "you wake up at the clinic" else nil,
            }) then
                rest()
            end
		end)
		-- (the stars' Health and pace, the life's titles, the record to the client)
		if Prog then
			Prog.joined(player, session, model)
		end
		-- (the class upgrade: the trial's prompt, flight, a mount, longer dashes)
		if Up then
			pcall(Up.sync, player, session)
		end
		-- (a challenge, face to face: anyone else walking the city can hold this to call them out to
		-- the sparring hall; they're asked, and it's theirs to accept. The owner's own client hides it.)
		do
			local root0 = model:FindFirstChild("HumanoidRootPart")
			-- (put down somewhere: a Gate and the sparring hall lie far under the city and need none,
			-- but whoever comes back out of one stands in the street like anyone else)
			if root0 and (not at or at.Position.Y > -900) then
				local prompt = Instance.new("ProximityPrompt")
				prompt.Name = "DuelPrompt"
				prompt.Enabled = false
				prompt:SetAttribute("OwnerUserId", player.UserId)
				prompt.ActionText = "Challenge to a duel"
				prompt.ObjectText = player.DisplayName
				prompt.HoldDuration = 0.8
				prompt.MaxActivationDistance = 7
				prompt.RequiresLineOfSight = true
				prompt.KeyboardKeyCode = Enum.KeyCode.V
				prompt.GamepadKeyCode = Enum.KeyCode.ButtonY
				prompt.Parent = root0
				prompt.Triggered:Connect(function(from: Player)
					local other=from.Character and from.Character:FindFirstChild("HumanoidRootPart")
     if not other or (other.Position-root0.Position).Magnitude>9 then return end
     if from == player or not walking[from] or not walking[player] or not S.Duels then
						return
					end
					-- (not from inside a Gate or the hall)
					if (D and (D.of(from) or D.of(player))) or (Ar and (Ar.of(from) or Ar.of(player))) then
						return
					end
					local res = S.Duels.challengeInWorld(from, player)
					if type(res) == "table" then
						S.pushTo(from, { toast = res.toast or res.error })
					end
				end)
			end
		end
		-- (what a Hunter carries from one body to the next: their dodges and the dungeon they are in)
		model:GetAttributeChangedSignal("HunterLevel"):Connect(function()
   if player.Character==model then setBarAttributes(model,session,life,classOf(life)) end
  end)
  local before = walking[player]
		local dodgeMax = PW.dodgesOf(session, bl)
		walking[player] = { at = os.clock(), invulnUntil = os.clock()+5, lastAttack = 0, picked = 0, combo = 0, dodges = dodgeMax, dodgeMax = dodgeMax, dodgeAt = 0, potions = before and before.potions, dungeon = before and before.dungeon, baseSpeed = PW.pace(session, life),
			dress = dress } -- (what it wears: PW.redress)
		model:SetAttribute("Dodges", dodgeMax)
		model:SetAttribute("DodgeMax", dodgeMax)
		;(require(script.DungeonFirst) :: any).mark(HW, life, rankOf(session), model) -- (their first Gates: a screen with less on it)
		-- (a class upgrade: a faster sprint)
		if Up then
			walking[player].sprintMul = 1.48 + 0.08 * Up.tierOf(session)
		end
		model:SetAttribute("Combo", 0)
		-- the skill bar for the HUD (and the loadout panel)
		event:FireClient(player, { bar = barView(session) })
		gearKey[player] = gearKeyOf(session)
		showMana(player, session)
		return model
	end
	-- a weapon swapped while walking (the inventory, the forge, the auction house: anything that
	-- changes life.gear.weapon): the weapon in hand changes, and the skill bar follows it (the
	-- arts need their family in hand), on the character and in the HUD. And what is worn, all of it
	local function refreshGear(player: Player, session: any): boolean
		local dressed = PW.redress(player, session)
		local key = gearKeyOf(session)
		local was = gearKey[player]
		gearKey[player] = key
		if was == nil or was == key then
			return dressed
		end
		-- (a rank or a class that came from anywhere, the mod menu or the Leveler too: its set is theirs now)
		grantNow(player, session)
		local ch = player.Character
		local life = lifeOf(session)
		if ch and life and ch:GetAttribute("HunterLive") then
			-- (lighter or heavier armor, and a new ride out in the city: the new speed at once, in a Gate too)
			local w = walking[player]
			local hum = ch:FindFirstChildOfClass("Humanoid")
			if w and hum and not (Ar and Ar.of and Ar.of(player)) then
				w.baseSpeed = citySpeedOf(session, life, w.dungeon ~= nil)
				if PW.respeed then
					PW.respeed(player) -- (a run, a raised guard, a slow: they go on)
				else
					hum.WalkSpeed = w.baseSpeed
				end
				if not w.dungeon then
					ch:SetAttribute("Ride", select(2, rideSpeedOf(life)))
					ch:SetAttribute("RideId", life.gear and life.gear.ride) -- (which one: client/RideModels)
				end
			end
			local cls = classOf(life)
			if cls and rankOf(session) > 0 then
				ch:SetAttribute("Class", cls)
				setBarAttributes(ch, session, life, cls)
			end
			local Weapons = HW.weapons()
   pcall(function()
    if string.split(was,"|")[1]==string.split(key,"|")[1] then return end
    -- (v-grips) a new weapon shows at once, in the city or a Gate: put on where the old one was
    -- (in the hand, or put away on the back or the hip)
    local base, stars, shiny, list = Weapons.parse(life.gear and life.gear.weapon)
				if base then
					WeaponModels.attach(ch, base, stars, shiny)
					if list and #list > 0 then
						WeaponModels.enchant(ch, list)
					end
					if walking[player] and walking[player].sheathed then
						WeaponModels.sheathe(ch, true)
					end
					-- (with the models in the place, the server dresses its own: the new weapon too)
					local okML, ML = pcall(require, hunter:WaitForChild("MeshLibrary"))
					if okML and ML.ready() then
						ML.dress(ch)
					end
				else
					WeaponModels.detach(ch)
				end
			end)
		end
		event:FireClient(player, { bar = barView(session) })
		return true
	end

	-- WHERE YOU STOOD in the city, kept while you live a year of your life (session.citySpot): the
	-- same life, out of doors, on the ground under you. Anywhere else (a home, a Gate, an arc
	-- island) means home, as always.
	local function rememberSpot(player: Player, session: any)
		session.citySpot = nil
		local ch = player.Character
		local root = ch and ch.PrimaryPart
		if not root or ch:GetAttribute("Arena") or ch:GetAttribute("Dungeon") then
			return
		end
		local pos = root.Position
		if (pos - Map.ORIGIN).Magnitude > 2500 and not Map.destination(pos) then
			return
		end
		local arcs = S.HunterLive and S.HunterLive.arcs
		if arcs and arcs.islandAt and arcs.islandAt(pos) then
			return
		end
		-- (the rooms of a home and of a guild hall are built out of the city's sight)
		local home = S.handlers.hwGuildHome and S.handlers.hwGuildHome(player, session, {})
		if (home and home.inside) or (HomesApi and HomesApi.inside and HomesApi.inside[player]) then
			return
		end
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { ch }
		local floor = Workspace:Raycast(pos + Vector3.new(0, 1, 0), Vector3.new(0, -400, 0), params)
		if not floor or floor.Normal.Y < 0.6 then
			return
		end
		local at = floor.Position + Vector3.new(0, 3.2, 0)
		local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
		session.citySpot = { life = lifeOf(session), at = CFrame.lookAt(at, at + (if look.Magnitude > 0.1 then look.Unit else Vector3.xAxis)) }
	end

	local function stopWalking(player: Player)
		if PW.downed then
			PW.downed.settle(player, "gone") -- (nobody gets out of it by going home: HunterLive/Downed)
		end
		if HomesApi then
			pcall(HomesApi.forget, player)
		end
		walking[player] = nil
		gearKey[player] = nil
		if PW.plays then
			PW.plays.clear(player)
		end
		local ch = player.Character
		if ch and ch:GetAttribute("HunterLive") then
			ch:Destroy()
		end
		player.Character = nil
		-- (home again: the card that waited for you comes up)
		task.defer(function()
			local session = S.sessions[player]
			local life = session and lifeOf(session)
			if not walking[player] and life and life.alive and not life.pending and #(life.queue or {}) > 0 and S.pushTo and S.lifeResponse then
				local report = sim.newReport()
				sim:advance(life, report)
				if life.pending or #(report.entries or {}) > 0 then
					S.pushTo(player, S.lifeResponse(session, report))
				end
			end
		end)
	end
	-- CARDS WAIT AT HOME: while you walk the city or a Gate the life's screens are away, so a card
	-- that came up there could not be seen, and "finish what's in front of you" would shut every
	-- door on you. (RESPOND and GO IN bring theirs up on purpose: Sim:advance's `now`.)
	sim.cardsWait = function(life: any): boolean
		for p in walking do
			local session = S.sessions[p]
			if session and lifeOf(session) == life then
				return true
			end
		end
		return false
	end

	-- (somebody who walks the city itself: not in a Gate, a duel or their own four walls)
	PW.spawn = spawnCharacter
	function PW.outHere(player: any): boolean
		local ch = player.Character
		local h = ch and ch:FindFirstChildOfClass("Humanoid")
		return h ~= nil and h.Health > 0 and not (D and D.of(player)) and not (Ar and Ar.of(player)) and not ch:GetAttribute("AtHome")
	end
	-- is anybody near who could come to them: another player, or an NPC Hunter on their feet
	function PW.someoneNear(player: any, at: Vector3): boolean
		for p in walking do
			if p ~= player and PW.outHere(p) and (p.Character:GetPivot().Position - at).Magnitude <= 220 then
				return true
			end
		end
		for _, r in Npcs.responders do
			local root = r.model and r.model.Parent and r.model.PrimaryPart
			if root and AlliesMod and r.kind == "hunter" and r.fighter and not r.dungeon and not r.knocked and r.hum.Health > 0 and (root.CFrame.Position - at).Magnitude <= 85 then
				return true
			end
		end
		return false
	end
	-- SOMEBODY HELPED UP OUT HERE counts among the lives you saved (Fallout, the Hunter's own counts, XP): each of
	-- them once in ten minutes, however often they go down. whom: a civilian, an NPC Hunter or a player
	function PW.helpedUp(helper: any, whom: any, _name: string?, aPlayer: boolean?)
		local session, w = S.sessions[helper], walking[helper]
		local life = session and lifeOf(session)
		if not session or not life or not w then
			return
		end
		if not aPlayer and whom.model then
			local Talk = require(script.NpcTalk) :: any
			if not whom.hum or whom.state then -- (a civilian: an NPC Hunter has said it already, Allies)
				event:FireClient(helper, { fx = "revived", by = helper.UserId, name = whom.name or "A passer-by" })
				Talk.bubble(whom.model, string.format(if math.random() < 0.5 then "Thank you, %s!" else "You saved me, %s. Thank you.", tostring(life.first or helper.DisplayName)))
			else
				event:FireClient(helper, { fx = "revived", by = helper.UserId, name = _name })
			end
		end
		session.helpedUp = session.helpedUp or setmetatable({}, { __mode = "k" })
		local now = os.clock()
		if now - (session.helpedUp[whom] or -1e9) < 600 then
			return
		end
		session.helpedUp[whom] = now
		if Prog then
			Prog.help(helper, session)
		end
		local okS, st = pcall(HW.state, life)
		if okS and type(st) == "table" and type(st.counts) == "table" then
			st.counts.saved = (st.counts.saved or 0) + 1
		end
		if sim.pack.fallout and sim.pack.fallout.helped then
			pcall(sim.pack.fallout.helped, life)
		end
		if sim.pack.ways then
			pcall(sim.pack.ways.deed, life, "helped")
		end
	end

	-- A LIFE THAT ENDED OUT HERE (the city, or a Gate walked into): the life is already over
	-- (Sim:kill, on `report`). The record is filed now; on screen, YOU DIED says what happened
	-- and what it means, then the Hunter is taken out of the city and the life's own end plays
	-- (its last scene, its fate, the record, BEGIN A NEW LIFE).
	fell = function(player: Player, session: any, report: any, where: string, res: any?)
		-- (the life that just ended: lifeOf only hands out a living one)
		local life = session and session.profile and session.profile.Data and session.profile.Data.life
		local out = res or S.lifeResponse(session, report)
		event:FireClient(player, {
			fx = "fell",
			hold = FELL_HOLD,
			where = where,
			cause = life and life.cause or nil,
			name = life and life.first or nil,
			age = life and life.age or nil,
		})
		lastHurt[player] = nil
		task.delay(FELL_HOLD, function()
			-- (gone, or a new life already begun: nothing of this one is left to show)
			if not player.Parent or (session.profile and session.profile.Data and session.profile.Data.life) ~= life then
				return
			end
			if D and D.of and D.of(player) then
				pcall(D.forget, player)
			end
			stopWalking(player)
			event:FireClient(player, { walk = false, dungeon = false })
			out.applyAll = true
			out.fell = true
			S.pushTo(player, out)
		end)
	end

	-- A BLOW ON A PLAYER (a monster's, or a boss's marked ground). A Hunter in the middle of a
	-- dodge isn't there; one with their guard up takes a third of it, from the front; a guard
	-- raised in the last quarter second TURNS the blow, and the monster reels. Returns what it took.
	local PARRY = 0.28
	-- how fast a Hunter can move right now: their pace, a guard, a slow, a stun
	local function refreshSpeed(player: Player)
		local w = walking[player]
		local ch = player.Character
		local h = ch and ch:FindFirstChildOfClass("Humanoid")
		if not w or not h then
			return
		end
		local now = os.clock()
		local f = 1
		for kind, st in w.status or {} do
			local def = STATUS[kind]
			if def and st.untilT > now then
				if def.stun then
					f = 0
				elseif def.slow then
					f = math.min(f, def.slow)
				end
			end
		end
		if w.blocking then
			f = math.min(f, 0.45)
		end
		if w.wade then
			f = math.min(f, w.wade) -- (deep grass, on foot: HunterLive/Steppe)
		end
		w.baseSpeed = w.baseSpeed or h.WalkSpeed
        -- (on a beast its own gallop, spurred on by the sprint key: server/HunterLive/Saddle)
        local ride = PW.saddle and PW.saddle.pace(player)
        h.WalkSpeed=w.baseSpeed*f*(if ride then (if f==1 then ride else 1) elseif w.sprinting and f==1 then (w.sprintMul or 1.48) else 1)*math.max(if (w.boostEnd or 0)>os.clock() then w.boost else 1, if (w.rushEnd or 0) > now then w.rush else 1)
	end
	PW.respeed = refreshSpeed
	local function showStatus(player: Player)
		local w = walking[player]
		local ch = player.Character
		if not w or not ch then
			return
		end
		local now = os.clock()
		local list = {}
		for kind, st in w.status or {} do
			if st.untilT > now then
				table.insert(list, kind)
			end
		end
		table.sort(list)
		ch:SetAttribute("Status", if #list > 0 then table.concat(list, ",") else nil)
	end
    local function combat(p)
        local w=walking[p]
        if w and p.Character then
            w.lastDamage=os.clock()
            p.Character:SetAttribute("CombatUntil",workspace:GetServerTimeNow()+8)
        end
    end
	local function applyStatus(player: Player, kind: string?, hit: number)
		local def = kind and STATUS[kind]
		local w = walking[player]
		if not def or not w then
			return
		end
		local now = os.clock()
		-- (Vitality: it wears off sooner, Hunter/Attributes)
		local dur = def.dur * (1 - math.min(0.65, PW.sheet(lifeOf(S.sessions[player])).effects.resist or 0))
		w.status = w.status or {}
		local st = w.status[kind :: string]
		local dps = if def.dot then hit * def.dot else 0
		if st and st.untilT > now then
			st.untilT = now + dur
			st.dps = math.max(st.dps, dps)
		else
			w.status[kind :: string] = { untilT = now + dur, dps = dps, acc = 0, shown = 0 }
		end
		if def.stun then
			w.stunUntil = math.max(w.stunUntil or 0, now + dur)
		end
		if def.weak then
			weakened[player] = { untilT = now + dur, mult = def.weak }
		end
		if def.hush then
			w.hushUntil = math.max(w.hushUntil or 0, now + dur)
		end
		refreshSpeed(player)
		showStatus(player)
		local ch = player.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			fx("status", { player = player.UserId, kind = kind, name = def.name, dur = dur, at = { root.Position.X, root.Position.Y, root.Position.Z } })
		end
	end
	local function stepStatuses(now: number)
		for player, w in walking do
			if w.status then
				local ch = player.Character
				local h = ch and ch:FindFirstChildOfClass("Humanoid")
				local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
				local changed = false
				for kind, st in w.status do
					if now >= st.untilT then
						w.status[kind] = nil
						changed = true
					elseif st.dps > 0 and h and h.Health > 1 then
						local d = math.min(st.dps * 0.25, h.Health - 1)
                        combat(player)
						h:TakeDamage(d)
						if D then
							D.took(player, d)
						end
						st.acc += d
						if root and now - st.shown >= 1 and st.acc >= 1 then
							st.shown = now
							fx("dmg", { at = { root.Position.X, root.Position.Y + 3, root.Position.Z }, amount = math.floor(st.acc + 0.5), kind = "player", player = player.UserId, status = kind })
							st.acc = 0
						end
					end
				end
				if changed then
					refreshSpeed(player)
					showStatus(player)
				end
				if next(w.status) == nil then
					w.status = nil
				end
			end
		end
	end
	local function canMove(player: Player): boolean
		local w = walking[player]
		return not (w and (w.stunUntil or 0) > os.clock())
	end

	-- (enchants: Thorns hits back through hurt, which is defined further down)
	local thornsBack: ((any, number, any) -> ())? = nil
	-- (buffs: a ward on a perfect dodge, set up with the weapon buffs further down)
	local onPerfectDodge: ((Player, number) -> ())? = nil
	local Str: any = {} -- (strings: what a string does to a foe and to its Hunter, filled in further down)
	local function strikePlayer(m: any, victim: Player, amount: number): number
		if not S.sessions[victim] or not S.sessions[victim].openingFinished then return 0 end
		-- (whoever fights only those it was sent against: its wide blows pass over everybody else too)
		if m and m.only and not m.only("player",victim) then return 0 end
		local ch = victim.Character
		local h = ch and ch:FindFirstChildOfClass("Humanoid")
		local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		local w = walking[victim]
		if not ch or not h or not root or h.Health <= 0 then
			return 0
		end
		local now = os.clock()
		local hp = root.Position
		if w and (w.invulnUntil or 0) > now then
			local counter=w.dungeon and m and m.dungeon==w.dungeon and not m.rival and (w.dodgeUntil or 0)>now and w.counterDodge~=w.lastDodge
            if counter then
                w.counterDodge=w.lastDodge
                w.counterUntil=now+1.6
                w.counterRoom=w.dungeon
            end
            if m and (w.dodgeUntil or 0)>now and Str.openCounter then
                Str.openCounter(victim)
                counter=true
                -- (it goes stumbling past you, open for as long as the answer takes: HunterLive/Thrown)
                if PW.stumble then PW.stumble(m,hp) end
            end
            fx("dodged", { player = victim.UserId, counter=counter==true, at = { hp.X, hp.Y, hp.Z } })
			-- (a blow slipped in a dodge's own window, not a grace period after a respawn)
			if (w.dodgeUntil or 0) > now and onPerfectDodge then
				onPerfectDodge(victim, now)
			end
			return 0
		end
		local mroot = m and m.model and m.model.PrimaryPart
		local blocked = false
		-- (a Tanker's guard: a wider window to turn a blow, and less through the guard)
		local vlife0 = S.sessions[victim] and lifeOf(S.sessions[victim])
		local tanker = classOf(vlife0) == "tanker"
		if w and w.blocking and mroot then
			local to = Vector3.new(mroot.Position.X - hp.X, 0, mroot.Position.Z - hp.Z)
			local facing = to.Magnitude < 1 or root.CFrame.LookVector:Dot(to.Unit) > 0.1
			if facing then
				w.turnedAt = now -- (server/HunterLive/ClassTrial)
				if now - (w.blockSince or 0) <= (if tanker then ROLE.tankerParry else PARRY) then
					m.interruptAt = now
					m.busyUntil = math.max(m.busyUntil or 0, now + 1.6)
					m.cool = math.max(m.cool or 0, now + 1.6)
					m.exposedUntil, m.exposeMult = now + 2.2, math.max(m.exposeMult or 1, 1.5)
					MonsterAI.hold(m, 0, 1.6, now)
					fx("parry", { player = victim.UserId, at = { hp.X, hp.Y, hp.Z } })
					if PW.traits and vlife0 then
						PW.traits.parried(victim, vlife0)
					end
					if Str.openCounter then
						Str.openCounter(victim)
					end
					fx("stagger", { at = { mroot.Position.X, mroot.Position.Y, mroot.Position.Z } })
					return 0
				end
				local through = if tanker then ROLE.tankerBlock else 0.3
				if PW.ways and vlife0 then
					PW.ways.blocked(victim, vlife0, m, amount * (1 - through) * 0.6)
				end
				amount *= through
				blocked = true
				fx("block", { player = victim.UserId, at = { hp.X, hp.Y, hp.Z } })
			end
		end
		local vs = S.sessions[victim]
		-- (armour is points that add, Hunter/Scaling: skills, armour, stars, seals and resists
		-- together let 1 / (1 + points) of a blow through, never less than a quarter; a guard
		-- raised or cast is on top)
		local open = guardOf(victim) * (if vs and Prog then Prog.blocked(vs, blocked) else 1) * (if blocked and PW.perk(vs, "guard") then 0.8 else 1)
		if vs then
			local wearer=lifeOf(vs)
			local parts = { combatOf(wearer).tough, if Prog then Prog.taken(victim, vs) else 1 }
			if m and not m.rival then
				local reduction=.02*Forge.ward(wearer,"shell")+.015*(Forge.armorStars(wearer)-1)
				if h.Health<h.MaxHealth*.35 then reduction+=.04*Forge.ward(wearer,"last") end
				if m.boss or m.worldBoss or m.raidBoss then reduction+=.03*Forge.ward(wearer,"ward") end
				if blocked or guardOf(victim)<1 then reduction+=.04*Forge.ward(wearer,"brace") end
				table.insert(parts, 1-math.min(.32,reduction))
				-- (builds) a worn resist against the monster's element
				local el = Wear and m.def and Wear.Wearables.elementOfMonster(m.def)
				local r = el and buildLive(wearer).resist[el]
				if r and r > 0 then
					table.insert(parts, 1 - r)
				end
			end
			local through = PW.taken(wearer, parts)
			if m and m.pierce then -- (Extreme: a boss's blows go through part of what is worn)
				through += (1 - through) * m.pierce
			end
			amount *= if open < 1 then math.max(Scaling.GUARD_FLOOR, through * open) else through
		else
			amount *= open
		end
		local soft = Scaling.bossBite(m) -- (a boss of any kind, by whatever it strikes with)
		amount *= soft
		-- (group) a carried Hunter in a Gate over their rank: no one blow takes more than a share
		if D and D.shieldCarried then
			amount = D.shieldCarried(victim, amount, h.MaxHealth)
		end
		-- Leave time to react even when a whole room swings together.
        if w and m and not m.player then
            if now - (w.lastMonsterHit or -10) < 0.48 then return 0 end
            if amount > 0 then w.lastMonsterHit = now end
            -- (nobody at full Health falls to one; a guard up takes its share off a killing string's bite too)
            local bite = m.bite and m.bite * (if blocked then (if tanker then 0.35 else 0.5) else 1) * math.max(0.5, guardOf(victim))
            amount = math.min(amount, math.ceil(h.MaxHealth * soft * (bite or Scaling.oneBlow(m.rank, m.ease))))
            if h.Health >= h.MaxHealth * 0.97 then w.fullAt = now end
        end
		-- (a floor turned over: what hits you there comes off its bar, server/HunterLive/Measure/Rules)
		-- (its own word for it: m.turned is what a Gate's turn made of a monster, "gilded" or "mimic")
		if m and m.struckInTurned and amount > 0 then
			amount = m.struckInTurned(victim, amount)
			if amount <= 0 then
				return 0
			end
		end
		-- (a counter, a shell, a plate: server/HunterLive/Plays)
		if PW.plays and m and amount > 0 then
			amount = PW.plays.struck(victim, m, amount)
			if amount <= 0 then
				return 0
			end
		end
		-- (the weapon in hand: Iron Root, a barrier, what a Ledger writes down)
		if PW.traits and vlife0 and amount > 0 then
			amount = PW.traits.struck(victim, vlife0, m, amount)
			if amount <= 0 or (amount >= h.Health and PW.traits.lethal(victim, vlife0, h)) then
				return 0
			end
		end
		-- (a Tanker's guard beside them; a Healer who won't have it)
		if PW.ways and m and amount > 0 then
			amount = PW.ways.cover(victim, m, amount)
			if amount >= h.Health and not m.rival and PW.ways.saved(victim, h) then
				return 0
			end
		end
        -- (nobody goes from full to nothing in a moment: Scaling.FULL_FOR; not on Extreme)
        if w and m and m.ease and amount >= h.Health and now - (w.fullAt or -99) < Scaling.FULL_FOR then
            amount = math.max(0, h.Health - math.max(1, h.MaxHealth * 0.02))
        end
        if S.testing then amount = S.testing.struck(victim, amount, h) end -- (the mod menu: never die)
        -- a blow that would end it: an NPC Hunter that doesn't kill (a Hunter-killer standing over
        -- you, a guild war's Hunter: server/HunterLive/Killers, GuildWars) has its say first
		if amount >= h.Health and m and m.onLethal then
			local okL, saved = pcall(m.onLethal, m, victim, h)
			if okL and saved then
				return 0
			end
		end
        -- a blow that would end it: inside a dungeon, a potion left in the pack is drunk for them
		if amount >= h.Health and D and D.lethal(victim, amount) then
			fx("dmg", { at = { hp.X, hp.Y + 3, hp.Z }, amount = 0, kind = "player", player = victim.UserId, saved = true })
			return 0
		end
        if amount>0 then
            combat(victim)
            lastHurt[victim] = { t = now, rank = m and tonumber(m.rank) or nil, name = m and m.model and m.model.Name or nil }
        end
        if PW.downed then PW.downed.struck(h.Parent, m and m.model and m.model.PrimaryPart and m.model.PrimaryPart.CFrame.Position, amount / math.max(1, h.MaxHealth)) end
        h:TakeDamage(amount)
		if D then
			D.took(victim, amount)
		end
		if vs and m and not m.rival and thornsBack and amount > 0 then
			local vlife = lifeOf(vs)
			local en = enchantsOf(vlife)
			if en.thorns > 0 then
				thornsBack(m, amount * en.thorns, vlife)
			end
			-- (builds) a Siegebreaker's, or a set's, share of the blow goes back
			local rf = buildLive(vlife).reflect or 0
			if rf > 0 then
				thornsBack(m, amount * rf, vlife)
			end
		end
		fx("dmg", { at = { hp.X, hp.Y + 3, hp.Z }, amount = math.floor(amount + 0.5), kind = "player", player = victim.UserId })
		return amount
	end

	-- what a monster's hit does
	local function onHit(m: any, kind: string, victim: any)
		-- (a hostile NPC Hunter fights only those it was sent against: server/HunterLive/NpcHunters)
		if m.only and not m.only(kind, victim) then
			return
		end
		local pos = m.model.PrimaryPart.Position
		m.model:SetAttribute("Attacking", (m.model:GetAttribute("Attacking") or 0) + 1) -- the client swings the limb (client/MonsterAnim)
		if kind == "player" then
			local ch = victim.Character
			local h = ch and ch:FindFirstChildOfClass("Humanoid")
			if h then
				local inc = nil
				for _, i in incidents do
					if i.id == m.incident then
						inc = i
					end
				end
				ch:SetAttribute("LastHitRank", m.rank)
				ch:SetAttribute("LastHitAt", inc and inc.label or "the street")
				local took = strikePlayer(m, victim, m.def.dmg * (if (m.weakUntil or 0) > os.clock() then (m.weakMult or 1) else 1))
				-- (a special that landed leaves what it leaves: a burn, poison, a chill, a stun...)
				if took > 0 and m.hitWith then
					applyStatus(victim, MonsterAI.STATUS[m.hitWith], took)
				end
				-- (a vampiric elite mends itself with every blow that lands)
				if took > 0 and m.vampiric and m.hum.Health > 0 then
					MonsterAI.mend(m, m.vampiric, true)
				end
				local hp = (ch.HumanoidRootPart :: BasePart).Position
				fx("hit", { from = { pos.X, pos.Y, pos.Z }, to = { hp.X, hp.Y, hp.Z }, rank = m.rank, player = victim.UserId, kind = m.kind, share = took / math.max(1, h.MaxHealth) })
			end
		elseif kind == "responder" then
			-- (a guard on an NPC Hunter: a Tanker's dome, a Healer's ward, its own brace; a raid's
			-- party member is knocked down, not killed: server/HunterLive/Allies)
			local raw = m.def.dmg * (if (m.weakUntil or 0) > os.clock() then (m.weakMult or 1) else 1)
			if victim.risen then
				Npcs.risen.struck(victim, raw, m)
			elseif AlliesMod then
				AlliesMod.hurt(victim, raw, m)
			else
				local g = if (victim.guardUntil or 0) > os.clock() then (victim.guardMult or 1) else 1
				victim.hum:TakeDamage(raw * (victim.takes or 0.5) * g)
			end
			local rp = victim.model.PrimaryPart.Position
			fx("hit", { from = { pos.X, pos.Y, pos.Z }, to = { rp.X, rp.Y, rp.Z }, rank = m.rank, kind = m.kind })
		elseif kind == "civilian" then
			Npcs.knockDown(victim)
			local cp = victim.model.PrimaryPart.Position
			fx("hit", { from = { pos.X, pos.Y, pos.Z }, to = { cp.X, cp.Y, cp.Z }, rank = m.rank, kind = m.kind })
		end
	end

	-- ── abilities, resolved on the server (Hunter/Abilities.KINDS says what each kind does) ──
	local function v3t(v: Vector3): { number }
		return { math.floor(v.X * 100 + 0.5) / 100, math.floor(v.Y * 100 + 0.5) / 100, math.floor(v.Z * 100 + 0.5) / 100 }
	end
	local function flat(v: Vector3): Vector3
		local f = Vector3.new(v.X, 0, v.Z)
		return if f.Magnitude > 1e-3 then f.Unit else Vector3.new(0, 0, -1)
	end
	local function monsterPos(m: any): Vector3?
		-- (one that's down, or whose body is already cleared away, is nowhere: a blow still on its way finds nobody)
		if m.removed or not (m.hum and m.hum.Health > 0) then
			return nil
		end
		local mr = m.model and m.model.PrimaryPart
		return if mr then mr.Position else nil
	end
	-- monsters within a radius of a point (flat distance, with some height for flyers)
	-- everything a blow or a skill can land on: the monsters, and (in a duel) the Hunter across
	-- the ring (Arena.rivals: stand-ins with the same fields a monster has)
	local function hittable(): { any }
		if not Ar or #Ar.rivals == 0 then
			return Npcs.monsters
		end
		local out = table.clone(Npcs.monsters)
		for _, r in Ar.rivals do
			table.insert(out, r)
		end
		return out
	end
	local FoeBody = require(hunter:WaitForChild("FoeBody")) -- (a big body is hit where it is, not only at its middle)
	local function monstersIn(center: Vector3, radius: number): { any }
		if S.testing then
			S.testing.area("circle", center, radius)
		end
		local out = {}
		for _, m in hittable() do
			local mp = monsterPos(m)
			if mp then
				local off = mp - center
				local gap, over = FoeBody.off(m, center)
				if (Vector3.new(off.X, 0, off.Z).Magnitude < radius + m.def.size * 2 or gap < radius + 1) and over < radius + 8 then
					table.insert(out, m)
				end
			end
		end
		return out
	end
	-- the nearest monster ahead (within a cone), or nil
	local function nearestAhead(pos: Vector3, look: Vector3, range: number, dot: number, skip: { [any]: boolean }?): any
		local best, bd = nil, math.huge
		for _, m in hittable() do
			local mp = monsterPos(m)
			if mp and not (skip and skip[m]) then
				local off = mp - pos
				local d = off.Magnitude
				local gap, over = FoeBody.off(m, pos)
				if d >= range + m.def.size * 2 and over < range then
					d = gap + over -- (its middle is out of reach and its body isn't)
				end
				if d < range + m.def.size * 2 and d < bd and (d < 4 or look:Dot(flat(off)) > dot) then
					best, bd = m, d
				end
			end
		end
		return best
	end
	-- monsters along a line from pos (within width of it)
	local function along(pos: Vector3, dir: Vector3, length: number, width: number): { any }
		if S.testing then
			S.testing.area("line", pos, dir, length, width)
		end
		local out = {}
		for _, m in hittable() do
			local mp = monsterPos(m)
			if mp then
				local rel = Vector3.new(mp.X - pos.X, 0, mp.Z - pos.Z)
				local t = rel:Dot(dir)
				local deep, wide = FoeBody.across(m, dir), FoeBody.across(m, Vector3.new(-dir.Z, 0, dir.X))
				if t > -2 - deep and t < length + math.max(m.def.size * 2, deep) and (rel - dir * t).Magnitude < width + math.max(m.def.size * 1.5, wide) then
					table.insert(out, m)
				end
			end
		end
		return out
	end
	-- walking players (alive) within a radius: { player, hum, root }
	local function playersIn(center: Vector3, radius: number): { any }
		local out = {}
		local foe = Ar and casterNow and Ar.foeOf(casterNow)
		for _, other in Players:GetPlayers() do
			if other == foe then
				continue
			end
			local och = other.Character
			local oh = och and och:FindFirstChildOfClass("Humanoid")
			local orp = och and och:FindFirstChild("HumanoidRootPart") :: BasePart?
			if oh and orp and oh.Health > 0 and och:GetAttribute("HunterLive") and (orp.Position - center).Magnitude < radius then
				table.insert(out, { player = other, hum = oh, root = orp })
			end
		end
		return out
	end
	local function aimPoint(aim: any, pos: Vector3, look: Vector3, range: number): Vector3
		local p: Vector3? = nil
		if type(aim) == "table" and type(aim[1]) == "number" and type(aim[2]) == "number" and type(aim[3]) == "number" then
			local x, y, z = aim[1], aim[2], aim[3]
			if x == x and y == y and z == z and math.abs(x) < 1e5 and math.abs(y) < 1e5 and math.abs(z) < 1e5 then
				p = Vector3.new(x, y, z)
			end
		end
		local off = if p then Vector3.new(p.X - pos.X, 0, p.Z - pos.Z) else look * (range * 0.6)
		if off.Magnitude > range then
			off = off.Unit * range
		end
		return Vector3.new(pos.X + off.X, pos.Y, pos.Z + off.Z)
	end
	-- WHICH WAY A BLOW OR A MOVE GOES. A Roblox character faces the way it walks, not the way
	-- the player clicks, so a blow went where the back of the head pointed. Now: toward the
	-- player's aim (the foe they're locked on, the point under the mouse) when they sent one;
	-- and if no foe is in front that way but one is within reach, toward that one (a click with
	-- a monster beside you lands on it). Returns a flat unit vector.
	local function faceDir(root: BasePart, aim: any, reach: number, player: Player?): Vector3
		local pos = root.Position
		local look = flat(root.CFrame.LookVector)
		if type(aim) == "table" and type(aim[1]) == "number" and type(aim[3]) == "number" then
			local x, z = aim[1], aim[3]
			if x == x and z == z and math.abs(x) < 1e5 and math.abs(z) < 1e5 then
				local off = Vector3.new(x - pos.X, 0, z - pos.Z)
				if off.Magnitude > 1.5 then
					look = off.Unit
				end
			end
		end
		local front, near, nd = false, nil, math.huge
		for _, m in hittable() do
			local mp = monsterPos(m)
			if mp and not (m.rival and m.player == player) then
				local off = Vector3.new(mp.X - pos.X, 0, mp.Z - pos.Z)
				local d = off.Magnitude
				local r = reach + (m.def and m.def.size or 1) * 2
				if d < r and math.abs(mp.Y - pos.Y) < 14 then
					if d < 3 or look:Dot(off.Unit) > 0.35 then
						front = true
						break
					end
					if d < nd then
						near, nd = off, d
					end
				end
			end
		end
		if not front and near and near.Magnitude > 0.1 then
			look = near.Unit
		end
		return look
	end

	-- how far a dash or blink can go before a wall
	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	local function clearDistance(from: Vector3, dir: Vector3, dist: number, targetModel: Model?): number
		local skip: { Instance } = { crystals }
        if targetModel then table.insert(skip,targetModel) end
		if Npcs.folder then
			table.insert(skip, Npcs.folder)
		end
		for _, other in Players:GetPlayers() do
			if other.Character then
				table.insert(skip, other.Character)
			end
		end
		rayParams.FilterDescendantsInstances = skip
		local r = Workspace:Raycast(from, dir * dist, rayParams)
		return if r then math.max(0, (r.Position - from).Magnitude - 2.5) else dist
	end

	-- the hit itself, and the kill on the life's record (once a monster)
	-- (proc: a weapon buff's own blow; between Hunters it lands at Arena.PROC, capped. element:
	-- what the blow was made of, for the "dmg" event's colour)
	local hitSerial = 0
	-- (edge: what the caller knows of the moment, as a sum of shares: a finisher, a backstab, a
	-- combo; what is known of the foe is added to it here, and Scaling.target keeps the sum in
	-- hand. by: an NPC Hunter's blow, their rank: the kill is the host's, the bonuses are not. weight: the share of the ceiling this kind of blow has: Scaling.WEIGHT.
	-- exact: so much and no less, whoever did it: a share of the foe's own Health, not a blow of theirs: DungeonTurns)
	local function hurt(m: any, amount: number, life: any, crit: boolean?, proc: boolean?, element: string?, edge: number?, by: number?, weight: number?, exact: boolean?): boolean
		if m.rival then
			return Ar ~= nil and Ar.hit(m, amount, life, crit, proc)
		end
		if m.reefHunt and not m.hurtBy(life) then return false end
		if m.hum.Health <= 0 or amount <= 0 then
			return false
		end
        local target = edge or 0
        if m.lineNineBoss and life and life.flags.lineNinePath=="hunter" then target+=.14 end
        if m.breakUntil and os.clock()<m.breakUntil then target+=.25 end
        if m.siegeUntil and m.siegeUntil>os.clock() and life and life.flags.channelChoice=="strike" then target+=.2 end
        if (m.exposedUntil or 0) > os.clock() then
			target += (m.exposeMult or 1) - 1
		end
		if m.heirRead and life and not by and PW.heir then
			target += PW.heir.edge(m, life) -- (an heir has read it: its weak side, HunterLive/AuthorityArts)
		end
		-- (an armored elite: a light blow glances off; a crit, a heavy blow or a skill gets through)
		if m.armor and not crit and not m.armorOpen then
			amount *= m.armor
		end
		-- (enchants: Executioner, Gatebreaker, Bane)
		local en = if by then NO_ENCHANTS else enchantsOf(life)
		local share = m.hum.Health / math.max(1, m.hum.MaxHealth)
		if en ~= NO_ENCHANTS then
			local at = os.clock()
			target += Enchants.against(en, m.def and m.def.family, share, m.boss or m.elite ~= nil, {
				crit = crit == true, slowed = (m.slowUntil or 0) > at, burning = m.burning ~= nil and m.burning.untilT > at,
			}) - 1
		end
		-- (builds) Last Cut on the nearly beaten; Red Rage as the striker's own Health falls
		local bl = if by then NO_BUILD else buildLive(life)
		if life and not by and share >= 0.999 and PW.perk(PW.sessionOf(life), "opening") then
			target += 0.15 -- (First Strike: Hunter/Milestones)
		end
		if (bl.execute or 0) > 0 and share < 0.3 then
			target += bl.execute
		end
		-- (rage; and Last Ember, a great enchant: all of it, once they are under 35%)
		if ((bl.rage or 0) > 0 or en.lowEdge > 0) and life then
			for player in walking do
				local session = S.sessions[player]
				if session and lifeOf(session) == life then
					local ph = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
					if ph and ph.MaxHealth > 0 then
						target += (bl.rage or 0) * math.clamp(1 - ph.Health / ph.MaxHealth, 0, 1)
						if ph.Health < ph.MaxHealth * 0.35 then
							target += en.lowEdge
						end
					end
					break
				end
			end
		end
		-- (group) a carried Hunter's own blows bite less in a Gate over their rank (Engine/Carry.DMG)
		if D and m.dungeon and D.carryDmgOf then
			amount *= D.carryDmgOf(life, m)
		end
		if (m.inertUntil or 0) > os.clock() then
			return false -- (still being introduced: nothing is spent on it)
		end
        local striker=nil -- (whose blow: a client draws its own numbers over everyone else's)
        if life and not by then
            for p,w in walking do
                if S.sessions[p] and lifeOf(S.sessions[p])==life then
                    combat(p)
                    striker=p.UserId
                    if not proc and m.model and m.model.PrimaryPart then
                        local id=life.gear and life.gear.weapon
                        if w.starWeapon~=id then w.starWeapon=id w.starHits=0 end
                        if id and HW.weapons() then
                            local _,stars,_,list=HW.weapons().parse(id)
                            if stars==5 and PW.meets(life) then
                                w.starHits=(w.starHits or 0)+1
                                if w.starHits>=5 then
                                    w.starHits=0
                                    local levels=math.min(20,Enchants.total(list))
                                    target+=.5+.03*levels
                                    event:FireClient(p,{siege={star=m.model.PrimaryPart.Position}} )
                                end
                            end
                        end
                    end
                    local path=life.flags.raidPath
                    if path and not proc and os.clock()>=(w.nextPath or 0) and m.model and m.model.PrimaryPart then
                        local mastery=math.min(5,math.floor((life.flags["wins"..path] or 0)/3))
                        w.nextPath=os.clock()+9-mastery*.6
                        local hum=p.Character and p.Character:FindFirstChildOfClass("Humanoid")
                        if path=="Vanguard" and hum then hum.Health=math.min(hum.MaxHealth,hum.Health+hum.MaxHealth*.05)
                        elseif path=="Scout" then w.dodges=math.min(w.dodgeMax,w.dodges+1) p.Character:SetAttribute("Dodges",w.dodges)
                        elseif path=="Arcanist" then target+=.4 end
                        event:FireClient(p,{pathFx=path,point=m.model.PrimaryPart.Position})
                    end
                    break
                end
            end
        end
		-- (together you hit harder: Scaling.TOGETHER)
		if striker and m.dungeon and not exact and D and D.others then
			amount *= Scaling.together(D.others(striker))
		end
		-- (found asleep, or with its nose in its food: the first blow counts double. HunterLive/PackMind)
		local open = if exact then 1 else Npcs.MonsterAI.open(m, os.clock(), life ~= nil and not by and not proc)
		-- (every bonus against this foe, added; then the ceiling one blow has, by rank)
		if not exact then
			amount *= Scaling.target(target)
			if by or life then
				local cr, cu, room = by or 1, 0, 1
				if not by then
					cr, cu = PW.ceiling(life)
					room = PW.room(life)
				end
				amount = Scaling.landed(amount, cr, cu, (weight or Scaling.WEIGHT.blow) * room)
				local had = PW.castOf -- (a move's hit: what the whole cast has landed on each so far. Read once: it is this blow's)
				if had then
					PW.castOf = nil
					amount = Scaling.whole(had, m, amount, cr, cu, PW.castLight, PW.castShare)
				end
			end
			amount *= open
		end
		-- (a Gate's own say, server/HunterLive/Dungeon: a boss being introduced takes nothing, a
		-- shielded elite's bubble soaks the blow up)
		if m.guard then
			-- (whose blow it is: a Double Dungeon's watcher must know who struck it)
			m.byMove = casterNow ~= nil and not (weight == nil and edge ~= nil) -- (a move's, or a basic blow's: ClassTrial)
			m.byBlow = weight == nil and edge ~= nil and life ~= nil and not proc and not by -- (a blow of the weapon itself: BossRules)
			local through, soaked = m.guard(m, amount, crit, life)
			amount = through
			if amount <= 0 then
				return soaked == true
			end
		end
		m.hum:TakeDamage(amount)
		if S.testing then
			S.testing.dealt(m, amount, striker, crit)
		end
		-- (stances, marks and webs hear of it: server/HunterLive/Plays. A basic blow has no move's weight)
		if PW.plays and life and striker and not proc then
			PW.plays.onHurt(Players:GetPlayerByUserId(striker), m, amount, weight == nil and edge ~= nil)
		end
		-- (enchants: Leech, a little Health back for the one who struck, at most 2% of theirs a blow)
		-- (and Last Meal, the pair: a kill gives back a share of it)
		local meal = if en.killHeal > 0 and m.hum.Health <= 0 and not m.credited then en.killHeal else 0
		if (en.leech > 0 or meal > 0) and life then
			for player in walking do
				local session = S.sessions[player]
				if session and lifeOf(session) == life then
					local ph = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
					if ph and ph.Health > 0 then
						ph.Health = math.min(ph.MaxHealth, ph.Health + math.min(amount * en.leech, ph.MaxHealth * 0.02) + ph.MaxHealth * meal)
					end
					break
				end
			end
		end
		local mr = m.model.PrimaryPart
		if mr then
			-- (the struck monster by id, so a client needn't guess it from where the number is: its
			-- model carries the same MonsterId attribute; and the blow's element, for its colour)
			if not m.hitId then
				hitSerial += 1
				m.hitId = hitSerial
				m.model:SetAttribute("MonsterId", hitSerial)
			end
			fx("dmg", {
				at = FoeBody.number(m, striker),
				amount = math.floor((m.shown or amount) + 0.5), -- (shown: more was struck than one breath of it can lose, IslandBellows)
				kind = "monster",
				crit = crit or nil,
				element = if element and element ~= "none" then element else nil,
				targetId = m.hitId,
				by = striker,
				caught = open >= 2 or nil, -- (it was asleep)
			})
		end
		if D and life then
			for player in walking do
				local session = S.sessions[player]
				if session and lifeOf(session) == life then
					D.dealt(player, amount, m.hum.Health <= 0, m)
					break
				end
			end
		end
		if Prog and life then
			Prog.hurt(m, amount, life)
		end
		if Ev and life then
			Ev.hurt(m, amount, life) -- (city events: who did what)
		end
		-- (weapon levels) a blow that landed, and a monster finished, grow the weapon in hand
		if life and not proc then
			local WL = Forge.Levels
			local gain = if WL then WL.GAIN.hit else 0
			if WL and m.hum.Health <= 0 and not m.credited then
				local r = math.clamp(math.floor(tonumber(m.rank) or 1), 1, 6)
				gain += r * (if m.boss then WL.GAIN.boss elseif m.elite or m.mid then WL.GAIN.elite else WL.GAIN.kill)
			end
			weaponGrow(life, gain)
		end
		if m.hum.Health <= 0 and life and not m.credited then
			m.credited = true
			if striker and PW.traits then
				PW.traits.killed(Players:GetPlayerByUserId(striker), life, m)
			end
			-- (inside a Gate the Gate itself goes on the record, once: only its boss and its elites
			-- each get a line of their own, or a long raid would push out everything else the life did)
			if not m.dungeon or m.boss or m.mid or m.elite then
				HW.addHistory(life, { kind = "break", rank = m.rank, role = "fought", won = true, live = true, alive = true })
			end
			if Prog then
				Prog.kill(m, life)
			end
			-- (Hunter work: a bounty's count, an exam's)
			for _, fn in (S.HunterLive and S.HunterLive.killHooks) or {} do
				pcall(fn, m, life)
			end
		end
		return true
	end
	-- (Red Tithe, a great enchant: a swing or a move that lands costs the one who struck a share of
	-- their Health; it stops at the last tenth, so it never ends anybody)
	local function tithe(h: Humanoid, life: any)
		local n = enchantsOf(life).tithe
		if n > 0 and h.Health > h.MaxHealth * 0.1 then
			h.Health = math.max(h.MaxHealth * 0.1, h.Health - h.MaxHealth * n)
		end
	end
	thornsBack = function(m: any, amount: number, life: any)
		hurt(m, amount, life)
	end
	local function slowMonster(m: any, factor: number, seconds: number)
		local now = os.clock()
		m.slowUntil = math.max(m.slowUntil or 0, now + seconds)
		MonsterAI.hold(m, factor, seconds, now)
	end
	-- (what it was drawing back is over, and is seen to be: the arm comes down now, not when it would
	-- have landed)
	local function unwind(m: any)
		m.interruptAt = os.clock()
		if m.model:GetAttribute("Charging") == "blow" then
			m.model:SetAttribute("Charging", nil)
		end
	end
	local function stunMonster(m: any, seconds: number)
		slowMonster(m, 0, seconds)
		m.cool = math.max(m.cool or 0, os.clock() + seconds) -- a stunned monster can't hit either
		m.heldUntil = math.max(m.heldUntil or 0, os.clock() + math.max(1, seconds)) -- (Held: Hunter/SkillKit)
		unwind(m) -- (and a blow it was drawing back never lands: MonsterAI.blow)
		MonsterAI.breakMend(m) -- (nor is anybody mended)
	end
	-- (far: a strong arm throws further, Strength)
	local function push(m: any, from: Vector3, ab: any, far: number?)
		local mr = m.model.PrimaryPart
		if not mr then
			return
		end
		local dir = flat(mr.Position - from)
		local v = if ab.pull
			then -dir * 34 + Vector3.new(0, 6, 0)
			else dir * (ab.knock or 0) * (1 + (far or 0)) + Vector3.new(0, if ab.launch then 48 elseif ab.knock then 14 else 0, 0)
		-- (an ordinary foe goes off its feet, farther the stronger you are: server/HunterLive/Thrown)
		if not ab.pull and not ab.launch and ab.knock and PW.throw and PW.throw(m, dir, ab.knock * (1 + (far or 0)), ab.keep) then
			return
		end
		mr.AssemblyLinearVelocity = v
	end
	do
		local Thrown = require(script:WaitForChild("Thrown"))
		local env = {
			clear = function(from: Vector3, way: Vector3, studs: number): number
				return clearDistance(from, way, studs)
			end,
			near = monstersIn, stun = stunMonster, fx = fx,
			floor = function(at: Vector3, deep: number?): boolean
				local down = (deep or 9) + 1
				return clearDistance(at + Vector3.new(0, 1, 0), Vector3.new(0, -1, 0), down) < down
			end,
		}
		-- keep: what is left of a shot's own range: it is never thrown out of the next one's reach
		function PW.throw(m: any, way: Vector3, knock: number, keep: number?): boolean
			local ok, went = pcall(Thrown.go, m, way, knock, env, keep)
			return ok and went == true
		end
		function PW.stumble(m: any, past: Vector3)
			pcall(Thrown.stumble, m, past, env)
		end
	end

	-- things that keep working: zones, burns, heals over time, constructs (stepped every 0.25 s)
	local active: { any } = {}
	local function stepActive(now: number)
		for i = #active, 1, -1 do
			local e = active[i]
			if now >= e.untilT or not e.owner.Parent or walking[e.owner] == nil or (e.m and e.m.hum.Health <= 0) then
				table.remove(active, i)
				if e.done then
					e.done(e)
				end
			elseif now >= e.nextT then
				e.nextT = now + e.tick
				casterNow = e.owner
				local ok, err = pcall(e.step, e, now)
				casterNow = nil
				if not ok then
					warn("[BitLeveling] ability " .. tostring(e.id) .. " failed: " .. tostring(err))
					table.remove(active, i)
				end
			end
		end
	end
	-- (how moves play: held, pressed again, set down, thrown and caught: server/HunterLive/Plays)
	PW.playHelpers = {
		active = active, flat = flat, monsterPos = monsterPos, monstersIn = monstersIn, nearestAhead = nearestAhead, along = along,
		clearDistance = clearDistance, aimPoint = aimPoint, playersIn = playersIn, addGuard = addGuard, slow = slowMonster, stun = stunMonster, push = push,
		fx = fx, walking = walking, MovePlay = Abilities.MovePlay,
		tell = function(player: Player, msg: any)
			event:FireClient(player, msg)
		end,
		-- (cast: what this cast has landed so far, when it is a move's own doing. Whatever it heals from here on
		-- is that cast's, and so is the light of it: healPlayer, Ways)
		as = function(player: Player, fn: any, ...: any): any
			local HP = PW.playHelpers
			local was, of = casterNow, HP.healOf
			casterNow, HP.healOf, HP.nextOf = player, HP.nextOf, nil
			local ok, out = pcall(fn, ...)
			casterNow, HP.healOf = was, of
			if not ok then
				warn("[Plays] " .. tostring(out))
				return nil
			end
			return out
		end,
		-- how far down the floor is
		under = function(from: Vector3): number?
			rayParams.FilterDescendantsInstances = { crystals, Npcs.folder }
			for _, p in Players:GetPlayers() do
				if p.Character then
					rayParams:AddToFilter(p.Character)
				end
			end
			local r = Workspace:Raycast(from, Vector3.new(0, -80, 0), rayParams)
			return r and (from - r.Position).Magnitude or nil
		end,
		lure = function(m: any, at: Vector3, seconds: number)
			m.lureAt, m.lureUntil = at, os.clock() + seconds
		end,
	}
	local function burnMonster(m: any, perSecond: number, owner: Player, life: any, element: string?)
		if m.burning and m.burning.untilT > os.clock() then
			m.burning.untilT = os.clock() + 3 * PW.statusOf(life)
			m.burning.dps = math.max(m.burning.dps, perSecond)
			return
		end
		local e = { id = "burn", owner = owner, m = m, dps = perSecond, untilT = os.clock() + 3 * PW.statusOf(life), nextT = os.clock() + 0.5, tick = 0.5, element = element or "fire" }
		e.step = function(self: any)
			hurt(self.m, self.dps * self.tick, life, nil, nil, self.element)
		end
		m.burning = e
		table.insert(active, e)
	end
	-- a Healer's light, thrown by what a cast healed too much: a blow like any other, but the cast's own lid holds it
	-- (Scaling.whole). false: there is nothing left under it
	function PW.playHelpers.lightOf(cast: any, m: any, amount: number, life: any, element: string?): boolean
		if not Scaling.lightLeft(cast, m, PW.ceiling(life)) then
			return false
		end
		PW.castOf, PW.castLight = cast, true
		local hit = hurt(m, amount, life, false, true, element)
		PW.castOf, PW.castLight = nil, nil
		return hit
	end
	local function healPlayer(p: any, share: number)
		-- (whose cast this is, if it is one: told to the Ways, and to nothing that heals on hearing of it)
		local HP = PW.playHelpers
		local cast, told = HP.healOf, HP.healedOf
		HP.healOf = nil
		local lost = 0
		-- (whoever is casting is healing them: their weapon's passive hears of it)
		local healer = casterNow
		if healer and walking[healer] then
			walking[healer].gaveAt = os.clock() -- (server/HunterLive/ClassTrial)
		end
		local life = healer and PW.traits and lifeOf(S.sessions[healer])
		if life then
			local more, less = PW.traits.healMore(healer, life, p, share)
			share *= more
			lost = share * (1 - (less or 1)) -- (what they can't take in so soon: a Healer's light)
			share -= lost
		end
		local over = p.hum.Health / math.max(1, p.hum.MaxHealth) + share - 1
		p.hum.Health = math.min(p.hum.MaxHealth, p.hum.Health + p.hum.MaxHealth * share)
		if life then
			HP.healedOf = cast
			PW.traits.healed(healer, life, p, math.max(0, over) + lost)
			HP.healedOf = told
			if S.HunterLive.monarch then S.HunterLive.monarch.healed(healer, p, share - math.max(0, over)) end
		end
		HP.healOf = cast
	end
	-- a heal a move gives by itself (no play of Hunter/MovePlays runs it). paid: the cast's own table
	function PW.healBy(paid: any, p: any, share: number)
		local HP = PW.playHelpers
		local was = HP.healOf
		HP.healOf = paid.landed
		healPlayer(p, share)
		HP.healOf = was
	end
	-- (the party) the NPC Hunters fighting beside the players (a raid's party in a Gate, the
	-- Association's relief in the street): a player's heal, guard or aura reaches them too
	local function npcAlliesIn(center: Vector3, radius: number): { any }
		local out = {}
		for _, r in Npcs.responders do
			local rr = r.model and r.model.PrimaryPart
			if r.kind == "hunter" and r.fighter and rr and r.hum.Health > 0 and (rr.Position - center).Magnitude < radius then
				table.insert(out, r)
			end
		end
		if D and D.classTrial and D.classTrial.beds then
			D.classTrial.beds(center, radius, out) -- (the people in a Healer's trial)
		end
		return out
	end
	local function healNpc(r: any, share: number)
		r.hum.Health = math.min(r.hum.MaxHealth, r.hum.Health + r.hum.MaxHealth * share)
	end
	local function guardNpc(r: any, guard: number, seconds: number)
		local now = os.clock()
		r.guardMult = if (r.guardUntil or 0) > now then math.min(r.guardMult or 1, guard) else guard
		r.guardUntil = math.max(r.guardUntil or 0, now + seconds)
	end
	local function buffNpc(r: any, buff: any, seconds: number)
		if type(buff) == "table" and type(buff.dmg) == "number" then
			r.buffMult, r.buffUntil = buff.dmg, os.clock() + seconds
		end
	end
	Npcs.healNpc, Npcs.guardNpc, Npcs.buffNpc = healNpc, guardNpc, buffNpc
	-- the NPC Hunters' own fighting (server/HunterLive/Allies): installed here, where the
	-- blows (hurt), the heals and the party's helpers are known
	do
		local ok, mod = pcall(AlliesLib.install, {
			Npcs = Npcs, fx = fx, RANK_DMG = Scaling.allyDamage(), Abilities = Abilities, hurt = hurt, provoked = provoked,
			hostUnit = function(life: any): (number, number)
				return PW.unit(life, "attack"), math.max(1, PW.sheet(life).rank)
			end,
			-- (Charisma, and some builds: the Hunters beside this one hit harder)
			allyOf = function(life: any): number
				-- (and someone known for being hard: they do as they're told. pack.ways)
				local hard = life ~= nil and sim.pack.ways ~= nil and (sim.pack.ways.side(life, "heart")) < 0
				return if life then 1 + PW.sheet(life).effects.ally + (buildLive(life).ally or 0) + (if hard then 0.05 else 0) else 1
			end,
			-- (how long it takes them to get this one back up: less for somebody kind)
			liftTime = function(player: any): number
				local session = S.sessions[player]
				local life = session and lifeOf(session)
				local side = if life and sim.pack.ways then (sim.pack.ways.side(life, "heart")) else 0
				return if side > 0 then 0.75 elseif side < 0 then 1.15 else 1
			end,
			healPlayer = healPlayer, plays = function() return PW.playHelpers end, -- (AllyMoves)
			playersNear = function(pos: Vector3, radius: number): { any }
				return playersIn(pos, radius)
			end,
			D = function(): any
				return D
			end,
		})
		if ok then
			AlliesMod = mod
			Npcs.reviveAllies = function(pos: Vector3, radius: number, share: number?): number
				return mod.reviveNear(pos, radius, share)
			end
			Npcs.hurtAlly = function(r: any, amount: number, by: any?): any
				-- (one a Gravecaller raised is no Hunter: server/HunterLive/Risen)
				if r.risen then
					return Npcs.risen.struck(r, amount, by)
				end
				return mod.hurt(r, amount, by)
			end
			Npcs.loses = mod.lose
			Npcs.jointAlly = mod.joint
			Npcs.dressAlly = mod.dress
			-- (NPC Hunters on both sides, made from their real movesets: server/HunterLive/NpcHunters)
			Npcs.hunters = NpcHuntersLib.install({ Npcs = Npcs, MonsterAI = Npcs.MonsterAI, fx = fx })
		else
			warn("[HunterLive] Allies didn't install: " .. tostring(mod))
		end
	end
	local function calmCivilians(center: Vector3, radius: number)
		for _, c in Npcs.civilians do
			local cr = c.model.PrimaryPart
			if cr and (cr.Position - center).Magnitude < radius then
				Npcs.unfreeze(c)
			end
		end
	end
	local function addBuff(player: Player, buff: any, seconds: number, baseSpeed: number)
		local b = buffs[player] or {}
		buffs[player] = b
		local now = os.clock()
		if buff.dmg then
			b.dmg = math.max(if (b.dmgUntil or 0) > now then (b.dmg or 1) else 1, buff.dmg)
			b.dmgUntil = now + seconds
		end
		local ch = player.Character
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		if buff.speed and hum then
            hum:SetAttribute("SpeedBuff",buff.speed)
			b.speedUntil = now + seconds
            local active=walking[player]
            if active then active.boost=math.max(buff.speed,if (active.boostEnd or 0)>now then active.boost or 1 else 1)  active.boostEnd=b.speedUntil refreshSpeed(player) else hum.WalkSpeed=baseSpeed*buff.speed end
			task.delay(seconds, function()
				if hum.Parent and os.clock() >= (b.speedUntil or 0) - 0.05 then
                    hum:SetAttribute("SpeedBuff",nil)
                    if walking[player] then walking[player].boostEnd=0 refreshSpeed(player) else hum.WalkSpeed=baseSpeed end
				end
			end)
		end
	end

	do
		local H = PW.playHelpers
		H.healPlayer, H.npcAlliesIn, H.healNpc, H.guardNpc, H.buffNpc = healPlayer, npcAlliesIn, healNpc, guardNpc, buffNpc
		H.addBuff = function(player: Player, buff: any, seconds: number)
			addBuff(player, buff, seconds, RANK_SPEED[rankOf(S.sessions[player])] or 16)
		end
		-- (what mends does more than Health: server/HunterLive/PlaysMagic4) nothing weighs on them any more
		H.steady = function(p: any)
			addGuard(p.player, 0.8, 2)
			local w = walking[p.player]
			if w and w.status then
				for bad in w.status do
					w.status[bad] = nil
				end
				w.stunUntil = 0
				weakened[p.player] = nil
				refreshSpeed(p.player)
				showStatus(p.player)
			end
		end
		-- whoever is down near a point gets up again, Hunters in a Gate and the ones who fight beside them
		H.raise = function(player: Player, at: Vector3, radius: number): number
			local n = 0
			local inst = D and D.of and D.of(player)
			if inst and D.downedNear and D.reviveBy then
				for _, x in D.downedNear(inst, at, radius) do
					if D.reviveBy(x.player, player.Name, 0.5, player) then
						n += 1
					end
				end
			elseif not inst and PW.outHere(player) then
				for _, x in PW.downed.near(at, radius) do
					if x.player ~= player and PW.downed.helped(x.player, player.DisplayName, player, 0.5) then
						n += 1
					end
				end
			end
			return n + (if Npcs.reviveAllies then Npcs.reviveAllies(at, radius, 0.5) else 0)
		end
		PW.plays = require(script.Plays).install(H)
		-- (the passives of A and S weapons: server/HunterLive/Traits; its procFx is set further down)
		H.hurt, H.burn, H.cools, H.sheetOf = hurt, burnMonster, cools, PW.sheet
		H.unit = function(life: any): number
			return (PW.unit(life, "attack"))
		end
		H.mana = function(player: Player): any
			local session = S.sessions[player]
			return session and manaOf(player, session)
		end
		H.showMana = function(player: Player)
			showMana(player, S.sessions[player])
		end
		PW.traits = require(script.Traits).install(H)
		-- (each class's own way, and the MP a fight earns: it stands in front of the passives)
		H.lifeOf = function(player: Player): any
			local session = S.sessions[player]
			return session and lifeOf(session)
		end
		H.provoke = function(m: any, player: Player, seconds: number)
			provoked[m] = { player = player, untilT = os.clock() + seconds }
		end
		-- (which player has it now, and for how much longer)
		H.provokedBy = function(m: any): (any, number)
			local pv = provoked[m]
			local left = pv and pv.player and pv.untilT - os.clock() or 0
			return if left > 0 then pv.player else nil, left
		end
		-- over the city's own streets (the Gates' rooms, the halls and the islands are all somewhere else)
		H.cityAt = function(p: Vector3): boolean
			return math.abs(p.X) < Map.HALF + 40 and math.abs(p.Z) < Map.HALF + 40 and p.Y > -60 and p.Y < 600
		end
		-- walking them: not in a Gate, not in a duel, not out on an island
		H.inStreets = function(player: any): boolean
			local w, ch = walking[player], player.Character
			local root = ch and ch:FindFirstChild("HumanoidRootPart")
			if not w or w.dungeon or not root or (D and D.of and D.of(player)) or (Ar and Ar.of(player)) or (Ev and Ev.away and Ev.away(player)) then
				return false
			end
			return H.cityAt(root.Position)
		end
		H.foeOf = function(player: any): any -- (what the Gate they are in asks: Spec's `foe`)
			local inst = D and D.of and D.of(player)
			return type(inst) == "table" and inst.foe or nil
		end
		H.did = function(player: any, what: string, m: any) -- (what only their class does: the Gate has a hall for it, DungeonMine)
			if D and D.noteWay then
				D.noteWay(player, what, m)
			end
		end
		PW.ways = require(script.Ways).install(H, PW.traits)
		-- (the powers each Hunter picks for the Gate they're in: in front of both; and the ones they
		-- keep in every Gate, one each at levels 15, 25, 35 and 45)
		PW.keep = require(script.KeepPower).install({
			sessions = S.sessions, lifeOf = lifeOf, classOf = classOf, tell = H.tell,
			free = function(player: any): boolean
				local ch = player.Character
				local hum = ch and ch:FindFirstChildOfClass("Humanoid")
				return hum ~= nil and hum.Health > 0 and H.inStreets(player)
					and (tonumber(ch:GetAttribute("CombatUntil")) or 0) < workspace:GetServerTimeNow()
					and not (S.HunterLive.monarch and S.HunterLive.monarch.ev) -- (three cards never cover a Monarch's next blow)
			end,
			-- (in a Gate the row belongs to that Gate's own powers)
			clear = function(player: any): boolean
				return PW.powers == nil or PW.powers.view(player) == nil
			end,
		})
		PW.powers = require(script.GatePowers).install(H, PW.traits, {
			slots = function(player: Player): any
				local session = S.sessions[player]
				local life = session and lifeOf(session)
				return if life then barOf(session, life, classOf(life)) else nil
			end,
			kept = PW.keep.kept,
		})
		-- (the arms and the clothes that come out of the Gates themselves: in front of all of it)
		-- (what the Hunter's record counts: a cleaver that keeps a tally reads it)
		H.record = function(player: Player, key: string): number
			local session = S.sessions[player]
			local ok, st = pcall(function()
				return if session and Prog and Prog.stateOf then Prog.stateOf(session) else nil
			end)
			return if ok and st and st.stats then tonumber(st.stats[key]) or 0 else 0
		end
		PW.gear = require(script.GateGear).install(H, PW.traits)
		;(require(script.Invasion.Gifts) :: any).install(H, PW.traits) -- (what the four Monarchs left in their weapons)
		-- (what each Monarch alone can do, from the first class upgrade on)
		PW.reigns = require(script.Reigns).install(PW, H, {
			hurt = hurt, sessions = S.sessions, lifeOf = lifeOf, rankOf = rankOf,
			up = function(): any
				return Up
			end,
			street = function(): any
				return S.HunterLive.crownStreet
			end,
			notice = function(p: Player, n: any)
				pcall(S.pushTo, p, { notice = n })
			end,
			arena = function(): any
				return Ar
			end,
			-- (a film has the room they are in, and the fight waits for it: a form's time waits with it)
			waits = function(p: Player): boolean
				local inst = D and D.of(p)
				if not inst then
					return false
				elseif inst.bnFilm and os.clock() < (inst.bnFilm.untilT or 0) then
					return true -- (never longer than the film may take: somebody whose computer says nothing holds no form open)
				end
				local room = inst.rooms and inst.rooms[inst.at]
				return room ~= nil and (room.holdUntil or 0) > os.clock()
			end,
			prog = function(): any
				return Prog
			end,
		})
	end

	-- ── (buffs) A WEAPON'S OWN BUFF IN THE FIGHT (Hunter/WeaponBuffs; Hunter/Weapons.buffOf) ──
	-- Each player keeps a running state: blows counted, each kind's cooldown, marks, and the
	-- cap's window (at most WeaponBuffs.CAP.perWindow procs in WeaponBuffs.CAP.window seconds).
	-- A weapon blow that lands asks WeaponBuffs.onBlow (the attack, further down); a blow slipped
	-- in a dodge's own window asks WeaponBuffs.onDodge (strikePlayer). A proc's damage is a share
	-- of the blow that set it off (never its crit), and goes through hurt as a proc: it never sets
	-- off another, and between Hunters Arena.hit scales it down (Arena.PROC, Arena.PROC_CAP).
	-- Everyone is told
	--   { fx = "proc", kind, element?, at = { x, y, z } | from = { x, y, z }, to = { x, y, z }, rank, player }
	-- with kind one of WeaponBuffs.PROCS (the combos below draw through it too).
	local procStates: { [Player]: any } = setmetatable({}, { __mode = "k" }) :: any
	local function procStateOf(player: Player): any
		local st = procStates[player]
		if not st then
			st = WeaponBuffs.state(player.UserId)
			procStates[player] = st
		end
		return st
	end
	local function procFx(kind: string, element: string?, prank: number, player: Player, at: Vector3, to: Vector3?, comboName: string?)
		local data: any = {
			kind = kind,
			element = if element and element ~= "none" and element ~= "physical" then element else nil,
			rank = math.clamp(math.floor(prank), 1, 6),
			player = player.UserId,
			combo = comboName, -- (a combo between moves drawn this way: aerial, shatter, spread)
		}
		if to then
			data.from, data.to = v3t(at), v3t(to)
		else
			data.at = v3t(at)
		end
		fx("proc", data)
	end
	PW.playHelpers.procFx = procFx
	local function weaponElementOf(life: any): string
		local Weapons = HW.weapons()
		if not Weapons then
			return "none"
		end
		local base, _, _, list = Weapons.parse(life and life.gear and life.gear.weapon)
		return if base then Weapons.elementFor(base, list) or "none" else "none"
	end
	-- (one's own stand-in in a duel is never a target)
	local function ownRivals(player: Player): { [any]: boolean }
		local skip = {}
		for _, r in (if Ar then Ar.rivals else {}) do
			if r.player == player then
				skip[r] = true
			end
		end
		return skip
	end
	-- carry out a proc. at: { m (the foe it went off on), blow (the blow's damage, no crit),
	-- element, prank, pos (the wielder), look }
	local function runProc(player: Player, life: any, p: any, at: any)
		local CAP = WeaponBuffs.CAP
		local m = at.m
		local mp = monsterPos(m) or at.pos
		local skip = ownRivals(player)
		if p.kind == "mark" then
			procFx("mark", at.element, at.prank, player, mp)
		elseif p.kind == "burst" then
			-- a nova: everything round the target; a mark's pop: the target, and a splash round it
			local n = 0
			if p.pop then
				hurt(m, at.blow * p.share, life, false, true, at.element)
				n = 1
			end
			for _, o in monstersIn(mp, p.radius or 8) do
				if n >= CAP.targets then
					break
				end
				if not skip[o] and not (p.pop and o == m) then
					hurt(o, at.blow * p.share * (if p.pop then p.splash or 0.5 else 1), life, false, true, at.element)
					n += 1
				end
			end
			procFx("burst", at.element, at.prank, player, mp)
		elseif p.kind == "chain" then
			skip[m] = true
			local from = mp
			for i = 1, math.min(p.arcs or 1, CAP.arcs) do
				local o = nearestAhead(from, at.look, p.jump or 16, -2, skip)
				local op = o and monsterPos(o)
				if not o or not op then
					break
				end
				skip[o] = true
				hurt(o, at.blow * p.share * 0.85 ^ (i - 1), life, false, true, at.element)
				procFx("chain", at.element, at.prank, player, from, op)
				from = op
			end
		elseif p.kind == "heal" then
			local ch = player.Character
			local hum = ch and ch:FindFirstChildOfClass("Humanoid")
			local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
			if hum and root and hum.Health > 0 then
				hum.Health = math.min(hum.MaxHealth, hum.Health + hum.MaxHealth * math.min(p.heal or 0, CAP.heal))
				procFx("heal", at.element, at.prank, player, root.Position)
			end
		elseif p.kind == "echo" then
			task.delay(p.delay or 0.25, function()
				if m.hum.Health > 0 and walking[player] ~= nil then
					hurt(m, at.blow * p.share, life, false, true, at.element)
					procFx("echo", at.element, at.prank, player, monsterPos(m) or mp)
				end
			end)
		elseif p.kind == "execute" then
			hurt(m, at.blow * p.share, life, false, true, at.element)
			procFx("execute", at.element, at.prank, player, mp)
		elseif p.kind == "slash" then
			local range = p.range or 18
			local n = 0
			for _, o in along(at.pos, at.look, range, p.width or 5) do
				if n >= CAP.targets then
					break
				end
				if not skip[o] then
					hurt(o, at.blow * p.share, life, false, true, at.element)
					n += 1
				end
			end
			procFx("slash", at.element, at.prank, player, at.pos, at.pos + at.look * range)
		end
	end
	-- a ward: a blow slipped in a dodge raises a shield (p.guard: the share of each blow it takes)
	onPerfectDodge = function(victim: Player, now: number)
		if PW.perk(S.sessions[victim], "dodge_focus") and PW.focus then
			PW.focus(victim, 1)
		end
		local vs = S.sessions[victim]
		local vlife = vs and lifeOf(vs)
		if vlife then
			PW.traits.slipped(victim, vlife)
		end
		local buff = buffOf(vlife)
		local p = buff and WeaponBuffs.onDodge(procStateOf(victim), buff, now)
		if not p then
			return
		end
		addGuard(victim, 1 - p.guard, p.dur)
		local r = victim.Character and victim.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if r then
			procFx("shield", weaponElementOf(vlife), rankOf(vs), victim, r.Position)
		end
	end

	-- (returns what it adds, as a share: 0.5 is half again. The caller adds it to the rest of what
	-- it knows and hurt's TARGET group holds the sum)
	-- hit: { element, job, heavy, aerial } (Hunter/SkillKit.hitOf for a move); paid: told which combo
	-- it was. Every state and every combo is a row of SkillKit's; this carries one out.
	local function combo(m: any, hit: any, player: Player, life: any, prank: number, unit: number, paid: any?): number
		if m.rival or m.hum.Health <= 0 then
			return 0
		end
		local now = os.clock()
		local burning = m.burning and m.burning.untilT > now
		local venom = burning and m.burning.element == "venom"
		local c = Abilities.SkillKit.payoff({
			marked = (m.exposedUntil or 0) > now, frozen = (m.frozenUntil or 0) > now, burning = burning and not venom, venomed = venom,
			soaked = (m.soakedUntil or 0) > now, aloft = (m.airUntil or 0) > now, held = (m.heldUntil or 0) > now, broken = (m.breakUntil or 0) > now,
		}, hit)
		m.comboAt = m.comboAt or {}
		if not c or (m.comboAt[c.id] or 0) > now then
			return 0
		end
		m.comboAt[c.id] = now + COMBO.again
		if paid then
			paid.combo = c
		end
		-- (its name, for the HUD: the character's ComboName, and ComboCount so the same one twice shows)
		local who = player.Character
		if who then
			who:SetAttribute("ComboName", c.name)
			who:SetAttribute("ComboCount", (tonumber(who:GetAttribute("ComboCount")) or 0) + 1)
		end
		local mp = monsterPos(m)
		if c.needs == "frozen" then
			m.frozenUntil = 0
		elseif c.needs == "aloft" then
			m.airUntil = 0
		elseif c.needs == "soaked" then
			m.soakedUntil = 0
		end
		if mp then
			-- (drawn by the weapon procs' own effects: client/CombatFx)
			procFx(if c.id == "aerial" then "slash" elseif c.id == "conduct" then "chain" else "burst", if c.id == "shatter" or c.id == "crack" then "frost" elseif c.id == "aerial" then hit.element else hit.element, prank, player, mp, nil, c.id)
		end
		if c.pop and m.burning then
			-- (all the venom left, at once)
			local rest = m.burning.dps * math.max(0, m.burning.untilT - now)
			m.burning.untilT = 0
			hurt(m, rest, life, nil, true, "venom")
		end
		if c.stun and not m.boss then
			m.interruptAt = now
			m.cool = math.max(m.cool or 0, now + c.stun)
		end
		if c.heal then
			local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if h and h.Health > 0 then
				h.Health = math.min(h.MaxHealth, h.Health + h.MaxHealth * c.heal)
			end
		end
		if mp and (c.burst or c.chain or c.spread) then
			local n = 0
			for _, o in monstersIn(mp, if c.burst then COMBO.near else COMBO.spreadRadius) do
				if n >= (c.chain or c.spread or 5) then
					break
				end
				local op = monsterPos(o)
				if o ~= m and op and not o.rival then
					if c.spread then
						if not (o.burning and o.burning.untilT > now) then
							burnMonster(o, m.burning.dps, player, life, "fire")
							procFx("chain", "fire", prank, player, mp, op, "spread")
							n += 1
						end
					else
						hurt(o, unit * (c.burst or 0.8), life, nil, true, hit.element)
						if c.chain then
							procFx("chain", hit.element, prank, player, mp, op, "conduct")
						end
						n += 1
					end
				end
			end
		end
		return c.more + (if PW.perk(S.sessions[player], "combos") then 0.08 else 0)
	end
	-- FOCUS (Hunter/SkillKit.FOCUS): a point for a build move that lands and for a chain's last blow;
	-- a spend move takes them all. On the character as attributes (Focus, FocusMax) for the HUD.
	function PW.focus(player: Player, add: number?): number
		local w = walking[player]
		if not w then
			return 0
		end
		local now = os.clock()
		local have = if (w.focusUntil or 0) > now then (w.focus or 0) else 0
		local own = S.sessions[player]
		local most = Abilities.SkillKit.focusMost(PW.perk(own, "full_focus"))
		local was = have
		have = if add then math.min(most, have + add) else 0
		w.focus, w.focusUntil = have, now + Abilities.SkillKit.FOCUS.holds * (if PW.perk(own, "thousand") then 1e6 elseif PW.perk(own, "keep_focus") then 1.5 else 1)
		local ch = player.Character
		if ch then
			ch:SetAttribute("Focus", have)
			ch:SetAttribute("FocusMax", most)
			ch:SetAttribute("FocusUntil", w.focusUntil)
			-- (unspent, it fades by itself: the screen shows the attribute, so it has to go to 0 here)
			local till = w.focusUntil
			if have > 0 and till - now < 600 then
				task.delay(till - now, function()
					if ch.Parent and ch:GetAttribute("FocusUntil") == till then
						ch:SetAttribute("Focus", 0)
					end
				end)
			end
		end
		return was
	end
	-- frost that slows or holds a foe leaves it frozen for a moment
	local function chill(m: any, element: string?, seconds: number?)
		if element == "frost" and not m.rival then
			m.frozenUntil = math.max(m.frozenUntil or 0, os.clock() + math.max(seconds or 0, COMBO.frozen))
		end
	end
	-- (class roles) struck from behind the foe (an Assassin's backstab)
	local function behind(m: any, from: Vector3): boolean
		local mr = m.model and m.model.PrimaryPart
		if not mr then
			return false
		end
		local off = Vector3.new(from.X - mr.Position.X, 0, from.Z - mr.Position.Z)
		return off.Magnitude > 0.5 and flat(mr.CFrame.LookVector):Dot(off.Unit) < -0.3
	end

	-- a move, a blow or a potion that can't happen says why (at most once every few seconds a
	-- reason), on the player's own screen
	local denied: { [Player]: { [string]: number } } = setmetatable({}, { __mode = "k" }) :: any
	deny = function(player: Player, key: string, text: string)
		local mine = denied[player] or {}
		denied[player] = mine
		local now = os.clock()
		if now - (mine[key] or -100) < 4 then
			return
		end
		mine[key] = now
		event:FireClient(player, { denied = { key = key, text = text } })
	end
	-- (A PRESS IS NEVER LOST. The body has already drawn back when the key's word gets here, so a move that
	-- can't start this instant, because another is still being cast or you reel, waits its turn and goes
	-- off the moment you are free. When it can't at all, its button is given back at once)
	local Held = { KEEP = 1.3, next = {} :: { [Player]: any }, cast = nil :: any, since = nil :: number? }
	function Held.back(player: Player, slot: string, left: number?)
		event:FireClient(player, { cooldown = { slot = slot, left = math.max(0, left or 0) } })
	end
	function Held.press(player: Player, slot: string, aim: any, free: number)
		local now = os.clock()
		local was = Held.next[player]
		if was and was.slot ~= slot then
			Held.back(player, was.slot)
		end
		local since = Held.since or now -- (a press that has waited already goes on waiting, not from the start)
		if free - since > Held.KEEP or now - since > Held.KEEP then
			Held.next[player] = nil
			Held.back(player, slot)
			return
		end
		local mine = { slot = slot, aim = aim, since = since }
		Held.next[player] = mine
		task.delay(math.max(0, free - now) + 0.02, function()
			if Held.next[player] ~= mine then
				return -- (another was pressed since)
			end
			Held.next[player] = nil
			local session = S.sessions[player]
			if not session or not walking[player] or not player.Parent then
				return
			end
			casterNow, Held.since = player, mine.since
			local ok, err = pcall(Held.cast, player, session, slot, aim)
			casterNow, Held.since = nil, nil
			if not ok then
				warn("[HunterLive] a held move: " .. tostring(err))
				Held.back(player, slot)
			end
		end)
	end
	local function castAbility(player: Player, session: any, slot: string, aim: any)
		local life = lifeOf(session)
		local class = classOf(life)
		local prank = rankOf(session)
		local ch = player.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		local h = ch and ch:FindFirstChildOfClass("Humanoid")
		if not life or not class or prank <= 0 or not ch or not root or not h or h.Health <= 0 then
			-- (said, not swallowed: a key that does nothing reads as a broken game)
			if life and h and h.Health > 0 then
				deny(player, "noclass", if prank <= 0 then "You haven't awakened, so you have no moves. Only Hunters fight monsters." else "You have no class yet, so your move bar is empty.")
			end
			return
		end
		if Ar and not Ar.canAct(player) then
			Held.back(player, slot)
			return -- (the count isn't done, the duel is over, or they're reeling from a parry)
		end
		if not canMove(player) then
			Held.press(player, slot, aim, (walking[player] and walking[player].stunUntil or 0)) -- (stunned)
			return
		end
		if walking[player] and (walking[player].hushUntil or 0) > os.clock() then
			Held.press(player, slot, aim, walking[player].hushUntil) -- (hushed: it comes when your voice does)
			return
		end
		-- off cooldown (checked first: it's cheap), not spammed, then the move in that slot, if
		-- this Hunter can use it (class, skill, rank), with the mana for it
		local now0 = os.clock()
		local cool = cools[player] or {}
		cools[player] = cool
		-- (and one cast at a time: nothing else starts while a cast is still gathering)
		-- (its key again while the move waits for one: server/HunterLive/Plays)
		if PW.plays and PW.plays.again(player, slot, aim) then
			return
		end
		if (cool[slot] or 0) > now0 + 0.12 then
			Held.back(player, slot, cool[slot] - now0) -- (its real time left, whatever the screen guessed)
			return
		end
		local free = math.max(cool[slot] or 0, (cool._last or 0) + 0.15, cool._castUntil or 0)
		if free > now0 then
			Held.press(player, slot, aim, free)
			return
		end
		-- (the Clerk of the Ledger Halls holds this one: server/HunterLive/Measure/Ledger)
		local clerk = walking[player]
		if clerk and clerk.measureHeld and clerk.measureHeld.slot == slot then
			Held.back(player, slot, 600)
			deny(player, "held" .. slot, clerk.measureHeld.say or string.format("The Clerk has %s. Finish this hall and it's yours again.", clerk.measureHeld.name))
			return
		end
		cool._last = now0
		local set = traitSet(life, session)
		local equipped=barOf(session,life,class)
		local id=equipped[slot]
		local tried = S.testing and S.testing.try(player) -- (the mod menu: any move, once)
		local ab = tried or id and Abilities.byId[id]
		-- (buffs) a weapon art needs its family in hand
		if not ab then
			Held.back(player, slot)
			local opens = Abilities.slotOpens(slot, set)
			deny(player, "empty" .. slot, if opens then Abilities.opensLine(slot, opens) else "No move there yet. Pick one under SKILLS in the city.")
			return
		end
		if not tried and not Abilities.usable(ab, class, set, prank, familyOf(life)) then
			local why = Abilities.lockReason(ab, class, set, prank, nil, familyOf(life)) or "locked"
			Held.back(player, slot)
			deny(player, "locked" .. slot, string.format("You can't use %s yet (%s). Pick another move under SKILLS.", tostring(ab.name), why))
			return
		end
		-- (the move as this Hunter casts it: charted stars, its mastery, the title worn)
		if Prog then
			ab = Prog.moveFor(player, session, ab, class)
		end
		-- (the class upgrade: its name and its much bigger numbers; a move at mastery X unbound)
		if Up then
			ab = Up.move(session, ab)
		end
		-- (builds) the archetype and what's worn: heals, skill damage, cooldowns, the stat worn;
		-- (class roles) a Healer's heals a little stronger
		local bl = buildLive(life)
		local sh = PW.sheet(life)
		-- (Intelligence: a wider move; it is drawn as wide as it is)
		local size = 1 + (sh.effects.size or 0)
		if math.abs(size - 1) > 0.004 and (ab.radius or 0) > 0 then
			ab = table.clone(ab)
			ab.radius = math.floor(ab.radius * size * 10 + 0.5) / 10
		end
		local healMul = (1 + Scaling.soft((bl.heal or 0) + sh.effects.heal + (if class == "healer" then ROLE.heal - 1 else 0), 0.4, 0.5))
		if healMul ~= 1 and ab.heal then
			ab = table.clone(ab)
			ab.heal *= healMul
		end
		local mana = manaOf(player, session)
		-- (the weapon's passive: a move it makes free, or dearer in Health)
		local passMoment, passSooner = 0, 0
		do
			local cost, more, sooner = PW.traits.cost(player, life, ab, slot)
			passMoment, passSooner = more, sooner
			if cost ~= ab.mana then
				ab = table.clone(ab)
				ab.mana = cost
			end
		end
		-- (Hollow Well, a great enchant: every move costs more MP; a free one stays free)
		local well = enchantsOf(life)
		if well.moveCost > 0 then
			ab = table.clone(ab)
			ab.mana = math.floor((ab.mana or 0) * (1 + well.moveCost) + 0.5)
		end
		-- (what the Clerk had to give back hits harder till the Gate is over)
		if clerk and clerk.measureStrong and clerk.measureStrong[slot] then
			ab = table.clone(ab)
			for _, key in { "mult", "raw", "burn", "rawBurn", "heal" } do
				if type(ab[key]) == "number" then
					ab[key] *= clerk.measureStrong[slot]
				end
			end
		end
		-- (a full bar always casts it, however dear: nothing asks more than most of a bar)
		if ab.mana > mana.max * Abilities.MANA.bar then
			ab = table.clone(ab)
			ab.mana = math.floor(mana.max * Abilities.MANA.bar)
		end
		if mana.cur < ab.mana or (slot == "Q" and ((ab.mult or 0) > 0 or ab.heal) and ClassWays.hollow(mana.cur, mana.max, ab.mana)) then
			if slot == "Q" and ((ab.mult or 0) > 0 or ab.heal) then
				-- (HOLLOW: a Q always goes off. With the bar low, for half and for nothing: Hunter/ClassWays)
				ab = table.clone(ab)
				ab.mana, ab.hollow = 0, true
				for _, key in { "mult", "raw", "burn", "rawBurn", "heal" } do
					if type(ab[key]) == "number" then
						ab[key] *= ClassWays.HOLLOW
					end
				end
			else
				event:FireClient(player, { noMana = { slot = slot, need = ab.mana, have = math.floor(mana.cur) } })
				-- (one short line: it is read between two blows. How a class earns its MP is on its own page)
				deny(player, "mp", string.format("That needs %d MP. The last blow of a string gives MP.", ab.mana))
				return
			end
		end
		mana.cur -= ab.mana
		showMana(player, session)
		-- (the move is on its way: only now is a blow still being drawn back let go of. A key that is
		-- resting, or a move they can't pay for, leaves the swing alone)
		if walking[player] then
			Str.feint(walking[player], now0)
		end
		local learned = skillCount(life, class)
		local school = if ab.school then schoolCount(life, ab.school) else 0
		local cast = ab.cast or 0
		local cd = ab.cd * (1 - math.min(0.3, learned * 0.02 + school * 0.03)) * (1 - (bl.cool or 0) - sh.effects.cool) * (1 - passSooner)
		if S.testing then
			cd = S.testing.cd(player, cd)
		end
		PW.traits.cast(player, life, ab, slot, aim)
		cool[slot] = now0 + cd + cast
		cool._castUntil = now0 + cast
		event:FireClient(player, { cooldown = { slot = slot, left = cd + cast, id = ab.id }, mana = { cur = math.floor(mana.cur), max = mana.max, regen = mana.regen } })
		if Prog then
			Prog.used(player, session, ab)
		end
		-- (a Gate's boss sees heals and ultimates cast at it: server/HunterLive/BossMind)
		if D and D.noteCast then
			pcall(D.noteCast, player, ab)
		end
		-- (strings) what this move is to the string it came out of: { how = "end" | "carry" | nil, n, path,
		-- air, flow, edge } (Hunter/ComboStrings.cast). Everything below may ask it
		local strung = walking[player]
		local link = Strings.cast(strung and strung.strings, "skill" .. slot, ab, now0, { grace = Strings.GRACE })
		if link.how == "end" then
			ch:SetAttribute("Flow", link.flow)
		end

		-- the Hunter's unit of damage (server/HunterLive/Power, Hunter/Scaling): rank, the stats it
		-- goes through, the weapon, what was learned and charted, what was risen to, and what is true
		-- for the moment (an aura, a form, low Health, a full pool); the move's own multiplier
		-- (Hunter/Abilities) carries its slot and tier
		local base = PW.unit(life, "skill", {
			rank = prank,
			training = school * 0.04 + (ab.train or 0) + well.moves,
			rise = (ab.mast or 0) + (ab.tierUp or 0),
			moment = link.edge + (dmgBuffOf(player) - 1) + (if Prog then Prog.edge(player, session, (mana.cur + ab.mana) / math.max(1, mana.max)) - 1 else 0) + (if Up then (Up.formOf(session) or 1) - 1 else 0) + passMoment + PW.traits.moment(player, life),
		}) * weakened.of(player)
		local castWalk=walking[player]
		local castRoom=castWalk and castWalk.dungeon
		local castDuel=Ar and Ar.of(player)
		local castCharacter=player.Character
        local castCrown=life.flags.crownPath
		local function perform()
            if ab.ascendant and life.flags.crownPath~=castCrown then return end
			if not castWalk or walking[player]~=castWalk or castWalk.dungeon~=castRoom or player.Character~=castCharacter then return end
			local ch = player.Character
			local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
			local h = ch and ch:FindFirstChildOfClass("Humanoid")
			if not ch or not root or not h or h.Health <= 0 or walking[player] == nil then
				return
			end
			local now = os.clock()
			-- (class roles) a Mage's blasts and fields hit harder
			local dmg = base * Scaling.perHit(ab, Abilities.byId[ab.id]) * (if class == "mage" and (ab.kind == "aoe" or ab.kind == "zone") then ROLE.area else 1)
			local pos = root.Position
			local look = faceDir(root, aim, math.clamp(ab.range or ab.radius or 12, 8, 40), player)
			local leg = ch:FindFirstChild("Left Leg") -- (an R6 body stands on its legs, its HipHeight is 0: without them every mark on the ground hangs two studs up)
			local floorY = pos.Y - (h.HipHeight + root.Size.Y / 2 + (if leg and leg:IsA("BasePart") then leg.Size.Y else 0))
			local walk=walking[player]
			-- (just off a beast: they are still coming down from its back, the ground is where it is)
			if walk and os.clock() - (walk.offAt or -9) < 1.2 then
				local under = RaycastParams.new()
				under.FilterType, under.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, { ch }
				local hit = Workspace:Raycast(pos, Vector3.new(0, -14, 0), under)
				floorY = if hit then hit.Position.Y else floorY
			end
			local Surge=require(script.Surge) -- cached ModuleScript
			local function valid()
				return walking[player]==walk and walk.dungeon==castRoom and player.Character==ch and h.Health>0 and not (Ar and Ar.of(player))
			end
			local surge=if slot=="G" and valid() then Surge.step(walk,class,slot,now,false) else nil
			local earned=false
			local runes=enchantsOf(life)
			local refunded,taken=false,false
			local function earn()
				if earned or not equipped.G or not valid() then return end
				earned=true
				local _,update=Surge.step(walk,class,slot,os.clock(),true)
				if update then event:FireClient(player,{surge=update}) end
			end
			if slot=="T" then earn() end
			if surge then
				event:FireClient(player,{surge={spent=surge}})
				if class=="healer" or class=="tanker" then
					for _,p in playersIn(pos,26) do
						if not walking[p.player] or walking[p.player].dungeon~=castRoom or (Ar and Ar.of(p.player)) then continue end
						if class=="healer" then healPlayer(p,.09) else addGuard(p.player,.72,4) end
					end
				elseif class=="assassin" then
					walk.dodges=math.min(walk.dodgeMax,walk.dodges+1)
				end
			end
			local hits = 0
			local msg: any = {
				surge=surge, ability = ab.id, casterClass=class, element = ab.element, kind = ab.kind, shape = ab.shape, tier = ab.tier, slot = slot, player = player.UserId, rank = prank,
				at = v3t(pos), dir = v3t(look), floor = math.floor(floorY * 100) / 100,
				radius = ab.radius, range = ab.range, duration = ab.duration,
				-- (its awakened mode, mastery V: drawn bigger, in its other colours)
				awakened = if ab.evolved then true else nil,
				-- (a class upgrade's form of it: 1..3, Unbound past mastery X, the upgraded form on)
				up = ab.up, unbound = ab.unbound, inForm = ab.inForm,
				link = link.how, linkN = if link.how then link.n else nil, -- (it ended a string of linkN blows, or carried it)
			}
			local payoff=0
			-- (the move's job: Hunter/SkillKit. A spend move takes all the Focus there is; a build one
			-- gives a point when it lands; what it paid off is kept for its encore)
			local kitHit, paid = Abilities.SkillKit.hitOf(ab), { landed = {}, id = ab.id }
			local spent, built = 0, false
			if kitHit.job == "spend" and (ab.mult or 0) > 0 then
				local points = PW.focus(player)
				paid.focus = points
				spent = points * Abilities.SkillKit.FOCUS.each
				if points >= (ch:GetAttribute("FocusMax") or 4) then
					mana.cur = math.min(mana.max, mana.cur + ab.mana * 0.5)
					showMana(player, session)
				end
			end
			local moveCrit = combatOf(life)
			local moveRank = PW.ceiling(life)
			local lasts, reels, throw = PW.statusOf(life), PW.staggerOf(life), PW.sheet(life).effects.knock or 0
            local function apply(m: any, amount: number, from: Vector3, share: number?, light: boolean?)
                local airborne=ab.id=="anvil_run" and (m.airUntil or 0)>now
                local pinned=ab.id=="far_quarry" and (from-pos).Magnitude>28
                local edge=if pinned and not m.rival then .25 else 0
				if m.reefHunt and not m.hurtBy(life) then return end
				if amount > 0 then
					-- (combos: an aerial finisher on a launched foe, lightning on a frozen one,
					-- wind on a burning one)
					edge += combo(m, kitHit, player, life, prank, base, paid) + spent
					do
						local mp = monsterPos(m)
						local gap = mp and (mp - pos).Magnitude
						edge += PW.traits.edge(player, life, m, gap) + PW.traits.hitEdge(player, life, m, { move = true, dist = gap, back = class == "assassin" and behind(m, pos) })
					end
					-- (class roles) an Assassin's move from behind; a Ranger's from far off
					if class == "assassin" and behind(m, pos) then
						edge += (if ab.inForm then ROLE.backstabForm else ROLE.backstab) - 1 -- (a form's own come from all sides)
					elseif class == "ranger" then
						local mp = monsterPos(m)
						if mp and (mp - pos).Magnitude >= ROLE.farFrom then
							edge += ROLE.far - 1 + (bl.far or 0)
						end
					end
				end
				-- (a skill gets through an armored elite's plating)
				m.armorOpen = true
				if surge and not m.rival and amount>0 then
					if class=="fighter" then edge+=.14
					elseif class=="mage" then edge+=.1
					elseif class=="ranger" then slowMonster(m,.68,3)
					elseif class=="assassin" and behind(m,pos) then edge+=.18 end
				end
				-- (a move can land true, as a blow can: by the same chance, for a little less. The hits of a
				-- field that keeps working don't: there are too many of them)
				local crit = ab.kind ~= "zone" and amount > 0 and not m.rival and math.random() < moveCrit.crit
				PW.castOf, PW.castShare = paid.landed, share
				m.byCast = paid -- (which move, and which casting of it: server/HunterLive/BossRules)
				-- (what a passive or a weapon gives back for the blow is its own heal, not this cast's)
				local HP = PW.playHelpers
				local healOf = HP.healOf
				HP.healOf = nil
				local hit = hurt(m, amount * (if crit then 1 + (moveCrit.critMult - 1) * 0.6 else 1), life, crit or nil, nil, ab.element, edge, nil, Scaling.hitWeight(ab, slot, moveRank, share))
				PW.castOf, PW.castShare = nil, nil
				m.byCast = nil
				if hit and not m.rival and amount>0 then
					PW.traits.moved(player, life, m, { ab = ab, pos = pos, amount = amount })
				end
				HP.healOf = healOf
				if hit and not m.rival and amount>0 then
					if kitHit.job == "build" and not built then
						built = true
						PW.focus(player, 1)
					end
					-- (mastery VIII: a combo paid off brings the move back a third sooner; an ultimate always rests its whole time)
					if slot ~= "G" and paid.combo and not paid.encore and (ab.rank or 1) >= (if PW.perk(session, "encore") then 5 else Abilities.SkillKit.ENCORE_AT) then
						paid.encore = true
						local left = math.max(0, (cool[slot] or 0) - now) * (1 - Abilities.SkillKit.ENCORE)
						cool[slot] = now + left
						event:FireClient(player, { cooldown = { slot = slot, left = left, id = ab.id } })
					end
					if ab.element == "water" then
						m.soakedUntil = now + COMBO.soaked
					end
                    if airborne or pinned then
                        stunMonster(m,if airborne then .85 else .55)
                    elseif ab.id=="silk_noose" and (m.exposedUntil or 0)>now and payoff==0 and valid() then
                        payoff=1
                        walk.dodges=math.min(walk.dodgeMax or 2,(walk.dodges or 0)+1)
                        ch:SetAttribute("Dodges",walk.dodges)
                        ch:SetAttribute("DodgeRefund",(ch:GetAttribute("DodgeRefund") or 0)+1)
                    elseif ab.id=="citadel_turn" and provoked[m] and provoked[m].player==player and provoked[m].untilT>now then
                        payoff=math.min(6,payoff+1)
                    elseif ab.id=="haven_lights" and (m.weakUntil or 0)>now then
                        payoff=1
                    end
					earn()
					if not taken and valid() then
						taken=true
						tithe(h,life)
					end
					local back=if slot=="R" then runes.reprise elseif slot=="E" then runes.repriseE else nil
					if back and not refunded and valid() then
						refunded=true
						mana.cur=math.min(mana.max,mana.cur+back)
						showMana(player,session)
					elseif slot=="G" and runes.undertow and not ab.slow then
						slowMonster(m,.78,runes.undertow)
					end
				end
				if hit and surge and class=="mage" and not m.rival and amount>0 then
					if (m.exposedUntil or 0)<=now then
						m.exposeMult,m.exposedUntil=1.08,now+4
					end
				end
				m.armorOpen = nil
				if hit then
					hits += 1
				end
				-- (one of a play's many hits: the first of them left its mark)
				if light then
					return
				end
				if ab.slow then
					slowMonster(m, ab.slow, (ab.slowFor or 3) * lasts)
					chill(m, ab.element, (ab.slowFor or 3) * lasts)
				end
				if ab.stun then
					stunMonster(m, ab.stun * reels)
					chill(m, ab.element, ab.stun)
				elseif hit and amount > 0 then
					Str.reel(m, WeaponFeel.REEL.move, now)
				end
				if ab.launch and not m.rival then
					m.airUntil = now + COMBO.air
				end
				if ab.burn then
					burnMonster(m, base * (ab.rawBurn or ab.burn), player, life, if ab.element == "venom" then "venom" else "fire")
				end
				if ab.knock or ab.launch or ab.pull then
					push(m, from, ab, throw)
				end
				if ab.taunt then
					provoked[m] = { player = player, untilT = now + ab.taunt }
				end
				-- curses: a weakened monster hits softer, an exposed one takes more
				if ab.weaken then
					m.weakMult, m.weakUntil = math.max(0.35, 1 - (1 - ab.weaken) * (1 + (bl.curse or 0))), now + (ab.duration or 5) * lasts
				end
				if ab.expose then
					m.exposeMult, m.exposedUntil = 1 + (ab.expose - 1) * (1 + (bl.curse or 0)), now + (ab.duration or 5) * lasts
				end
			end
			local function points(list: { any }): { any }
				local out = {}
				for i = 1, math.min(8, #list) do
					local mp = monsterPos(list[i])
					if mp then
						table.insert(out, v3t(mp))
					end
				end
				return out
			end
			local function allies(radius: number?): { any }
				if ab.allies or radius then
					return playersIn(pos, radius or ab.radius or 0)
				end
				return { { player = player, hum = h, root = root } }
			end
			-- a spell that lands where it's aimed lands ON a foe: when nothing is under the aim
			-- (a phone with no lock-on sends none; a mouse on the sky or the floor beside them),
			-- it goes to the nearest foe ahead in reach
			local function smartAim(range: number, radius: number): Vector3
				local p = aimPoint(aim, pos, look, range)
				local best, bd = nil, math.huge
				for _, m in hittable() do
					local mp = monsterPos(m)
					if mp and not (m.rival and m.player == player) then
						local near = Vector3.new(mp.X - p.X, 0, mp.Z - p.Z).Magnitude
						if near < math.max(4, radius * 0.8) then
							return p
						end
						local off = Vector3.new(mp.X - pos.X, 0, mp.Z - pos.Z)
						local d = off.Magnitude
						if d <= range + 4 and (d < 4 or look:Dot(off.Unit) > 0.2) and near < bd then
							best, bd = mp, near
						end
					end
				end
				return if best then Vector3.new(best.X, pos.Y, best.Z) else p
			end
			local function centerOf(): Vector3
				if ab.center == "aim" then
					return smartAim(ab.range or 40, ab.radius or 10)
				elseif ab.center == "front" then
					return pos + look * (ab.range or 8)
				elseif ab.center == "target" then
					local m = nearestAhead(pos, look, ab.range or 40, 0.3)
					local mp = m and monsterPos(m)
					return mp or (pos + look * math.min(ab.range or 30, 30))
				end
				return pos
			end
			local kind = ab.kind

			if ab.play and PW.plays and PW.plays.run({
				player = player, ch = ch, h = h, root = root, life = life, ab = ab, slot = slot, class = class, pos = pos, look = look, aim = aim, link = link,
				floorY = msg.floor, dmg = dmg, base = base, msg = msg, apply = apply, smartAim = smartAim, focus = paid.focus or PW.focus(player), landed = paid.landed,
				fine = function(): boolean
					return walking[player] == castWalk and castWalk.dungeon == castRoom and player.Character == ch and h.Health > 0 and (Ar and Ar.of(player)) == castDuel
				end,
			}) then
				hits += 0 -- (it runs itself from here)
			elseif kind == "aoe" then
				local center = centerOf()
				msg.to = v3t(center)
				if ab.id=="undertow_bell" and valid() then
					for _,m in monstersIn(center,ab.radius) do
						if not m.rival and not m.def.boss and m.model and m.model.PrimaryPart then
							local delta=center-m.model.PrimaryPart.Position
							m.model.PrimaryPart.AssemblyLinearVelocity=Vector3.new(delta.X*2,5,delta.Z*2)
						end
					end
				end
				local function resolve()
					if ab.id=="undertow_bell" and (walking[player]~=walk or walk.dungeon~=castRoom or player.Character~=ch or h.Health<=0 or (Ar and Ar.of(player))~=castDuel) then return end
					local list: { any }
					if ab.arc then
						list = {}
						for _, m in monstersIn(pos, ab.range or 10) do
							local mp = monsterPos(m) :: Vector3
							if (mp - pos).Magnitude < 4 or look:Dot(flat(mp - pos)) > ab.arc then
								table.insert(list, m)
							end
						end
					else
						list = monstersIn(center, ab.radius or ab.range or 10)
					end
					msg.targets = points(list)
					for _, m in list do
						apply(m, dmg, center)
					end
					if ab.id=="citadel_turn" and payoff>0 then addGuard(player,.60,payoff) end
                    msg.payoff=payoff
                    if ab.heal then
						local healed = {}
						local weakest,ratio=nil,1
						for _, p in playersIn(center, ab.radius or 10) do
							if ab.id=="haven_lights" and payoff>0 and p.hum.Health<p.hum.MaxHealth then addGuard(p.player,.65,4) end
                            if ab.id=="lantern_fleet" and p.hum.Health/p.hum.MaxHealth<ratio then
								weakest,ratio=p,p.hum.Health/p.hum.MaxHealth
							end
							PW.healBy(paid, p, ab.heal)
							table.insert(healed, v3t(p.root.Position))
						end
						for _, r in npcAlliesIn(center, ab.radius or 10) do
							healNpc(r, ab.heal)
							table.insert(healed, v3t(r.model.PrimaryPart.Position))
						end
						if weakest then PW.healBy(paid, weakest,.16) end
						msg.healed = healed
					end
					if ab.element == "holy" then
						calmCivilians(center, ab.radius or 12)
					end
				end
				if ab.delay then
					task.delay(ab.delay, resolve)
				else
					resolve()
				end
			elseif kind == "beam" then
				local list = along(pos, look, ab.range, ab.width or 4)
				if ab.id=="gull_wing" then
					local seen={}
					for _,m in list do seen[m]=true end
					for s=-1,1,2 do
						local wing=CFrame.Angles(0,s*.23,0):VectorToWorldSpace(look)
						for _,m in along(pos,wing,ab.range,ab.width) do
							if not seen[m] then table.insert(list,m) seen[m]=true end
						end
					end
				end
				msg.to = v3t(pos + look * ab.range)
				msg.targets = points(list)
				for _, m in list do
					if ab.id=="breakers_edge" then
						local mp=monsterPos(m)
						local distance=mp and (mp-pos).Magnitude
						if distance and distance>=18 and distance<=32 then
							stunMonster(m,.75)
							apply(m,dmg*1.38,pos)
							continue
						end
					end
					apply(m, dmg, pos)
				end
			elseif kind == "projectile" then
				local count = ab.count or 1
				local targets = {}
				if count == 1 then
					local m = nearestAhead(pos, look, ab.range, 0.5)
					if m then
						table.insert(targets, m)
					end
				else
					-- a fan: the nearest monsters inside the arc, one projectile each
					local cand = {}
					for _, m in monstersIn(pos, ab.range) do
						local mp = monsterPos(m) :: Vector3
						if look:Dot(flat(mp - pos)) > (ab.arc or 0.6) then
							table.insert(cand, { m = m, d = (mp - pos).Magnitude })
						end
					end
					table.sort(cand, function(a, b)
						return a.d < b.d
					end)
					for i = 1, math.min(count, #cand) do
						table.insert(targets, cand[i].m)
					end
				end
				-- where each projectile lands: on its monster, the rest fanned out at full range
				local ends = {}
				for _, m in targets do
					table.insert(ends, monsterPos(m) :: Vector3)
				end
				local spread = math.acos(math.clamp(ab.arc or 0.6, -1, 1))
				for i = #ends + 1, count do
					local a = if count == 1 then 0 else (i - 1) / (count - 1) * 2 - 1
					local dir = (CFrame.fromAxisAngle(Vector3.yAxis, a * spread) :: any):VectorToWorldSpace(look)
					table.insert(ends, pos + dir * ab.range)
				end
				local toList = {}
				for _, e in ends do
					table.insert(toList, v3t(e))
				end
				msg.to = toList[1]
				msg.targets = toList
				-- the damage lands when the projectile does
				local far = 0
				for _, e in ends do
					far = math.max(far, (e - pos).Magnitude)
				end
				local travel = math.min(1.2, far / (ab.speed or 120)) + (ab.delay or 0)
				task.delay(travel, function()
					for i, m in targets do
						apply(m, dmg, pos)
						if ab.splash then
							for _, other in monstersIn(ends[i], ab.splash) do
								if other ~= m then
									apply(other, dmg * 0.6, ends[i])
								end
							end
						end
					end
					if ab.splash and #targets == 0 then
						for _, other in monstersIn(ends[1], ab.splash) do
							apply(other, dmg * 0.6, ends[1])
						end
					end
				end)
			elseif kind == "strike" then
				local m = nearestAhead(pos, look, ab.range, 0.2)
				local mp = m and monsterPos(m)
				msg.to = v3t(mp or (pos + look * 5))
				msg.hits = ab.hits
				if ab.id=="last_passenger" and mp and #monstersIn(mp,15)==1 then dmg*=1.34 end
				if m then
					if ab.delay then
						task.delay(ab.delay, function()
							apply(m, dmg, pos)
						end)
					else
						apply(m, dmg, pos)
					end
				end
			elseif kind == "chain" then
				local chain, skip = {}, {}
				local m = nearestAhead(pos, look, ab.range, 0.35)
				while m and #chain < 1 + (ab.chains or 0) do
					table.insert(chain, m)
					skip[m] = true
					m = nearestAhead(monsterPos(m) :: Vector3, look, ab.jump or 20, -2, skip)
				end
				msg.targets = points(chain)
				msg.to = msg.targets[1] or v3t(pos + look * math.min(ab.range, 30))
				for i, c in chain do
					apply(c, dmg * 0.85 ^ (i - 1), pos)
				end
			elseif kind == "dash" or kind == "blink" then
				local dir = if ab.back then -look else look
				local dest: Vector3
				local target = nil
				if ab.center == "target" then
					target = nearestAhead(pos, look, ab.range, 0.35)
					local tp = target and monsterPos(target)
					if tp then
						local off = flat(tp - pos)
						dest = Vector3.new(tp.X, pos.Y, tp.Z) + off * (3 + target.def.size * 2)
						dir = off
					else
						dest = pos + dir * ab.range * 0.6
					end
				elseif ab.center == "aim" then
					dest = aimPoint(aim, pos, look, ab.range)
					dir = flat(dest - pos)
				else
					-- (past whoever it runs down by a few steps, not by a street: Plays, P.through)
					dest = pos + dir * (if ab.back then ab.range else PW.plays.through(pos, dir, ab.range, ab.width))
				end
				-- never through a wall
				local want = Vector3.new(dest.X - pos.X, 0, dest.Z - pos.Z)
				local dist = clearDistance(pos, flat(want), want.Magnitude)
				dest = pos + flat(want) * dist
				local face = if ab.back then look else dir
				ch:PivotTo(CFrame.lookAt(dest, dest + face))
				msg.to = v3t(dest)
				msg.from = msg.at
				if kind == "dash" then
					local list: { any }
					if target then
						list = { target }
						msg.target = v3t(monsterPos(target) or dest)
					elseif ab.back then
						-- jump back, then shoot whatever is in front
						local m = nearestAhead(dest, look, 70, 0.5)
						list = if m then { m } else {}
						if m then
							msg.target = v3t(monsterPos(m) :: Vector3)
						end
					else
						list = along(pos, flat(want), dist, ab.width or 4)
					end
					if ab.radius then
						for _, m in monstersIn(dest, ab.radius) do
							if not table.find(list, m) then
								table.insert(list, m)
							end
						end
					end
					msg.targets = points(list)
					for _, m in list do
						apply(m, dmg, if ab.radius then dest else pos)
					end
					if ab.guard then
						addGuard(player, ab.guard, ab.duration or 2)
					end
				else
					-- a blink: a burst where you land, or a cloud where you stood
					if ab.radius then
						local center = if ab.back then pos else dest
						local list = monstersIn(center, ab.radius)
						msg.targets = points(list)
						for _, m in list do
							apply(m, dmg, center)
						end
					end
				end
			elseif kind == "zone" then
				local center = centerOf()
				msg.to = v3t(center)
				local e: any = { id = ab.id, owner = player, untilT = now + ab.duration, nextT = now, tick = ab.tick, center = center }
				e.step = function(self: any)
					local c = self.center
					if ab.follow then
						local ch2 = player.Character
						local r2 = ch2 and ch2:FindFirstChild("HumanoidRootPart") :: BasePart?
						if r2 then
							c = r2.Position
							self.center = c
						end
					end
					local list = monstersIn(c, ab.radius)
					if ab.shape == "storm" then
						-- bolts fall on up to three things under the storm
						while #list > 3 do
							table.remove(list, math.random(1, #list))
						end
						fx("abilityTick", { ability = ab.id, player = player.UserId, at = v3t(c), targets = points(list), floor = msg.floor })
					end
					for _, m in list do
						apply(m, dmg, c)
					end
					if ab.heal or ab.guard then
						for _, p in playersIn(c, ab.radius) do
							if ab.heal then
								PW.healBy(paid, p, ab.heal)
							end
							if ab.guard then
								addGuard(p.player, ab.guard, ab.tick + 0.4)
							end
						end
						for _, r in npcAlliesIn(c, ab.radius) do
							if ab.heal then
								healNpc(r, ab.heal)
							end
							if ab.guard then
								guardNpc(r, ab.guard, ab.tick + 0.4)
							end
						end
					end
					if ab.element == "holy" then
						calmCivilians(c, ab.radius)
					end
				end
				table.insert(active, e)
			elseif kind == "buff" then
				-- (a summoner's mount: ridden, much faster, for the move's duration; not in a Gate)
				if ab.mount and Up then
					local ride = Up.mount(player, session, ab)
					if ride then
						ab = table.clone(ab)
						ab.buff = { speed = ride }
						msg.mount = ab.mount
					end
				end
				local list = allies()
				local spots = {}
				for _, p in list do
					if ab.buff then
						addBuff(p.player, if ab.buff.dmg then { dmg = 1 + (ab.buff.dmg - 1) * (1 + sh.effects.ally + (bl.ally or 0)), speed = ab.buff.speed } else ab.buff, ab.duration, RANK_SPEED[rankOf(S.sessions[p.player])] or 16)
					end
					if ab.guard then
						addGuard(p.player, ab.guard, ab.duration)
					end
					table.insert(spots, v3t(p.root.Position))
				end
				if ab.allies then
					for _, r in npcAlliesIn(pos, ab.radius or 24) do
						buffNpc(r, ab.buff, ab.duration)
						if ab.guard then
							guardNpc(r, ab.guard, ab.duration)
						end
						table.insert(spots, v3t(r.model.PrimaryPart.Position))
					end
				end
				msg.allies = spots
			elseif kind == "heal" or kind == "shield" then
				local list = if kind == "heal" then playersIn(pos, ab.radius) else allies()
				if ab.id=="harbour_oath" then
					for _,p in list do
						for _,m in monstersIn(p.root.Position,12) do
							if not m.rival then provoked[m]={player=player,untilT=now+4} end
						end
					end
				end
				local spots = {}
				for _, p in list do
					if ab.heal and not (kind == "heal" and ab.duration and not ab.guard) then
						PW.healBy(paid, p, ab.heal)
					end
					if ab.guard then
						addGuard(p.player, ab.guard, ab.duration or 4)
					end
					table.insert(spots, v3t(p.root.Position))
				end
				-- (and the party's NPC Hunters in reach: a heal or a dome covers them too)
				if kind == "heal" or ab.allies then
					for _, r in npcAlliesIn(pos, ab.radius or 16) do
						if ab.heal and not (kind == "heal" and ab.duration and not ab.guard) then
							healNpc(r, ab.heal)
						end
						if ab.guard then
							guardNpc(r, ab.guard, ab.duration or 4)
						end
						table.insert(spots, v3t(r.model.PrimaryPart.Position))
					end
				end
				-- (a move that lifts the fallen: Hunters down in a Gate get up, and the party's)
				if ab.revive then
					local raise = PW.playHelpers and PW.playHelpers.raise -- (in a Gate and out of it: whoever is down near by)
					local revived = if raise then raise(player, pos, ab.radius or 30) else 0
					msg.revived = if revived > 0 then revived else nil
				end
				msg.healed = if kind == "heal" then spots else nil
				msg.allies = spots
				if kind == "heal" then
					calmCivilians(pos, ab.radius)
					-- a cleanse: steadied, a moment's guard, and nothing slowing you
					if ab.cleanse then
						for _, p in list do
							addGuard(p.player, 0.8, 2)
							local pw = walking[p.player]
							if pw and pw.status then
								for bad in pw.status do
									pw.status[bad] = nil
								end
								pw.stunUntil = 0
								weakened[p.player] = nil
								refreshSpeed(p.player)
								showStatus(p.player)
							end
						end
						calmCivilians(pos, ab.radius * 1.5)
					end
					-- some keep healing (motes, regeneration)
					if ab.duration and not ab.guard then
						table.insert(active, {
							id = ab.id, owner = player, untilT = now + ab.duration, nextT = now, tick = ab.tick or 1,
							step = function()
								local r2 = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
								local at2 = if r2 then r2.Position else pos
								for _, p in playersIn(at2, ab.radius) do
									PW.healBy(paid, p, ab.heal)
								end
								for _, r in npcAlliesIn(at2, ab.radius) do
									healNpc(r, ab.heal)
								end
							end,
						})
					end
					-- and one burns every monster in the light
					if dmg > 0 then
						local list2 = monstersIn(pos, ab.radius)
						msg.targets = points(list2)
						for _, m in list2 do
							apply(m, dmg, pos)
						end
					end
				end
			elseif kind == "taunt" then
				local list = monstersIn(pos, ab.radius)
				for _, m in list do
					provoked[m] = { player = player, untilT = now + ab.duration }
					if dmg > 0 then
						apply(m, dmg, pos)
					else
						hits += 1
					end
					if dmg <= 0 and ab.weaken then
						m.weakMult, m.weakUntil = ab.weaken, now + ab.duration
					end
					if dmg <= 0 and (ab.slow or ab.stun) then
						if ab.slow then
							slowMonster(m, ab.slow, ab.slowFor or 3)
						end
						if ab.stun then
							stunMonster(m, ab.stun)
						end
					end
				end
				msg.targets = points(list)
				if ab.guard then
					addGuard(player, ab.guard, ab.duration)
					-- (and everyone behind you)
					if ab.allies then
						local spots = {}
						for _, p in playersIn(pos, ab.radius * 0.5) do
							addGuard(p.player, ab.guard, ab.duration)
							table.insert(spots, v3t(p.root.Position))
						end
						msg.allies = spots
					end
				end
			elseif kind == "construct" then
				-- a construct of mana (never a soul): it walks to the nearest monster and strikes
				local cfg = ab.construct or {}
				local spawnAt = if ab.center == "front" then pos + look * (ab.range or 6) else pos
				spawnAt = Vector3.new(spawnAt.X, pos.Y, spawnAt.Z)
				msg.to = v3t(spawnAt)
				msg.style = cfg.style
				-- (a host: several units at once, side by side, each with its share of the blow;
				-- the client draws each by its unit number)
				local army = math.clamp(math.floor(tonumber(ab.army) or 1), 1, 16)
                local claim={}
                local path=life.flags.crownPath
				msg.army = if army > 1 then army else nil
				local share = if army > 1 then 0.6 else 1
				local side = flat(look:Cross(Vector3.yAxis))
				for unit = 1, army do
					local unitTag = if army > 1 then unit else nil
					local col=(unit-1)%4
                    local row=math.floor((unit-1)/4)
                    local lateral=(col-(math.min(army-row*4,4)-1)/2)*4
                    local unitAt=spawnAt+side*lateral-look*row*4
					local e: any = { id = ab.id, owner = player, untilT = now + ab.duration, nextT = now + 0.5, tick = ab.tick or 0.5, pos = unitAt, swingT = 0 }
					e.step = function(self: any, t: number)
						if walking[player]~=castWalk or castWalk.dungeon~=castRoom or (Ar and Ar.of(player))~=castDuel or player.Character~=castCharacter or h.Health<=0 or life.flags.crownPath~=path then
                            self.untilT=t
                            return
                        end
                        local target,td,best=nil,80,math.huge
                        local anchor=root.Position
                        if (anchor-self.pos).Magnitude>110 then self.pos=anchor end
                        for _, m in Npcs.monsters do
                            local mp=not m.watcher and not m.rival and m.dungeon==castRoom and monsterPos(m)
                            if mp and (mp-anchor).Magnitude<90 then
                                local d=(mp-self.pos).Magnitude
                                local score=d+(claim[m] or 0)*(if m.boss then 2 else 14)-(if m==self.focus then 7 else 0)
                                if d<80 and score<best then
                                    target,td,best=m,d,score
								end
							end
						end
						if self.focus~=target then
                            if self.focus then claim[self.focus]=math.max(0,(claim[self.focus] or 1)-1) end
                            self.focus=target
                            if target then claim[target]=(claim[target] or 0)+1 end
                        end
                        local hit = nil
                        local moved = false
                        if target then
							local mp = monsterPos(target) :: Vector3
							local reach = (cfg.reach or 7) + target.def.size * 2
							if td > reach * 0.8 then
								local step = math.min((cfg.speed or 16) * self.tick, td - reach * 0.8)
								self.pos += flat(mp - self.pos) * step
								moved = true
							end
							if td <= reach + 1 and t >= self.swingT and (td<.1 or clearDistance(self.pos,(mp-self.pos).Unit,td,target.model)>=td-.1) then
								self.swingT = t + 0.9
								hurt(target, dmg * share, life, nil, true, ab.element, nil, nil, Scaling.hitWeight(ab, slot, moveRank))
								hit = v3t(mp)
								if ab.slow then
									slowMonster(target, ab.slow, ab.slowFor or 2)
								end
							end
						else
							-- nothing to fight: stay by the one who made it
							local r2 = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
							local home=anchor+root.CFrame.RightVector*lateral-root.CFrame.LookVector*(6+row*5)
                            if r2 and (home-self.pos).Magnitude>2 then
                                self.pos=self.pos:Lerp(home,math.min(1,(cfg.speed or 16)*self.tick/(home-self.pos).Magnitude))
								moved = true
							end
						end
						if ab.heal then
							for _, p in playersIn(self.pos, ab.radius or 16) do
								PW.healBy(paid, p, ab.heal)
							end
							for _, r in npcAlliesIn(self.pos, ab.radius or 16) do
								healNpc(r, ab.heal)
							end
						end
						if moved or hit then
							fx("abilityTick", { ability = ab.id, player = player.UserId, at = v3t(self.pos), to = hit, hit = hit ~= nil, floor = msg.floor, style = cfg.style, unit = unitTag })
						end
					end
					e.done = function()
						fx("abilityTick", { ability = ab.id, player = player.UserId, done = true, unit = unitTag })
					end
					table.insert(active, e)
				end
			end
			msg.hits = msg.hits or hits
			fx("ability", msg)
			if S.HunterLive.touched then
				pcall(S.HunterLive.touched, player, msg) -- (where it touched the ground: Kettlehorn's lava freezes, IslandLava)
			end
		end
		-- a cast time: everyone sees it gather, then it goes off
		if cast > 0 then
			local r0 = (ch :: Model):FindFirstChild("HumanoidRootPart") :: BasePart?
			local p0 = if r0 then r0.Position else Vector3.zero
			fx("abilityCast", { ability = ab.id, casterClass=class, element = ab.element, tier = ab.tier, slot = slot, player = player.UserId, at = v3t(p0), cast = cast, floor = math.floor((p0.Y - 3) * 100) / 100 })
			task.delay(cast, function()
				casterNow = player
				perform()
				casterNow = nil
			end)
		else
			perform()
		end
	end
	Held.cast = castAbility

	-- ── DUNGEONS (server/HunterLive/Dungeon.luau): a raid is walked into and fought ──
	if liveCfg.dungeons ~= false then
		local ok_, err_ = pcall(function()
			local Haul = require(script.ClearHaul)({ S = S, lifeOf = lifeOf, classOf = classOf, Forge = Forge, gear = function(id: string): any
				return sim.pack.gear and sim.pack.gear[id]
			end, xpOf = function(session: any): number
				return if Prog and Prog.xpOf then Prog.xpOf(session) else 0
			end })
			D = Dungeon.install({
				haul = Haul,
				powers = PW.powers, -- (three to pick from, on the way in and between halls: HunterLive/GatePowers)
                tuneMob=require(script.MobRank),
				-- (what a Hunter Level gave for good: Hunter/Milestones)
				perk = function(player: Player, id: string): boolean
					return PW.perk(S.sessions[player], id)
				end,
				S = S,
				sim = sim,
				HW = HW,
				Npcs = Npcs,
				event = event,
				walking = walking,
				lifeOf = lifeOf,
				rankOf = rankOf,
				classOf = classOf,
				barOf = barOf, -- (which of your moves the Clerk can hold: HunterLive/Measure/Ledger)
				spawnCharacter = spawnCharacter,
				stopWalking = stopWalking,
				strikePlayer = strikePlayer,
				manaOf = manaOf, -- (what your life brings in can give Mana back: pack.carry)
				dropCrystal = dropCrystal,
				hurt = hurt, -- (DungeonTurns: a keg's burst is a blow of whoever kicked it)
				fx = fx,
				-- (a Gravecaller's own hall, DungeonMine: is this life one, and their raising)
				risen = function(): any
					return PW.risen
				end,
				graveOf = function(life: any): boolean
					for player, session in S.sessions do
						if PW.risen and lifeOf(session) == life then
							return (PW.risen.able(player)) ~= nil
						end
					end
					return false
				end,
				-- (a Gate opens a slot: DungeonLesson. due(life): which one this Hunter's next Gate opens)
				lesson = {
					due = function(life: any): string?
						for _, session in S.sessions do
							if lifeOf(session) == life and Prog then
								return Prog.slotDue(session)
							end
						end
						return nil
					end,
					open = function(player: Player, _want: string?): string?
						local session = S.sessions[player]
						local slot = session and Prog and Prog.slotDue(session)
						return if slot and Prog.openSlot(player, session, slot) then slot else nil
					end,
					move = function(player: Player, slot: string): string?
						local session = S.sessions[player]
						local life = session and lifeOf(session)
						return life and barOf(session, life, classOf(life))[slot]
					end,
					-- (the first press was a try: the move and its MP are back for the hall that is next)
					fresh = function(player: Player, slot: string)
						local session, cool = S.sessions[player], cools[player]
						if session and cool and cool[slot] then
							cool[slot] = 0
							local mana = manaOf(player, session)
							mana.cur = mana.max
							showMana(player, session)
							event:FireClient(player, { cooldown = { slot = slot, left = 0 } })
						end
					end,
				},
				-- (a hall is cleared: a quicker run to the next, over as something wakes: 0 seconds)
				rush = function(player: Player, mult: number, secs: number)
					local w = walking[player]
					if not w then
						return
					end
					w.rush, w.rushEnd = mult, os.clock() + secs
					refreshSpeed(player)
					if secs > 0 then
						task.delay(secs + 0.05, function()
							if walking[player] == w and (w.rushEnd or 0) <= os.clock() then
								refreshSpeed(player)
							end
						end)
					end
				end,
				-- (a night in their own bed: a little more damage for the first minutes of the next Gate)
				entered = function(player: Player)
					local life = S.sessions[player] and lifeOf(S.sessions[player])
					local P = sim.pack.estate and sim.pack.estate.Property
					local rest = life and P and P.wakeInGate(life)
					if rest and PW.playHelpers.addBuff then
						PW.playHelpers.addBuff(player, { dmg = rest.dmg }, rest.seconds)
						S.pushTo(player, { toast = rest.say })
					end
				end,
				-- (a life that ended in there: YOU DIED, then the life's own end)
				fell = function(...)
					return fell(...)
				end,
				-- (something the long game counts happened in a Gate: an enchanted or a raid boss put
				-- down, a Double Dungeon's floor boss, a Hunter helped up)
				progCount = function(player: Player, key: string, n: number?)
					local session = S.sessions[player]
					if Prog and Prog.count and session then
						pcall(Prog.count, player, session, key, n)
					end
				end,
			-- (a Gate cleared, pulled out of or lost: the long game's XP)
			onFinish = function(inst: any, outcome: string)
				-- (a posted Gate somebody cleared closes behind them; the next opens soon after)
				for _, inc in incidents do
					if outcome == "won" and (inc.posted or inc.owner) and inc.key ~= nil and inc.key == inst.gateKey and not inc.closing and not inc.inside then
						inc.closing, inc.resolved, inc.clearedBy = true, true, inst.host
						inc.closeAt = os.clock() - inc.t0 + 8
					end
				end
				if Prog then
					Prog.gateEnd(inst, outcome)
				end
				-- (Hunter work: a Big Hunt's Gate, a mission's, an arc's)
				for _, fn in (S.HunterLive and S.HunterLive.gateEndHooks) or {} do
					pcall(fn, inst, outcome)
				end
				-- (a class trial's sealed Gate cleared: the class upgrades)
				if Up then
					local okU, errU = pcall(Up.gateEnd, inst, outcome)
					if not okU then
						warn("[Upgrades] gateEnd: " .. tostring(errU))
					end
				end
				-- (enchants and the Forge: a Gate cleared leaves its crystals and its boss's core)
				if outcome == "lost" then
					for who in inst.players or {} do
						local plife = S.sessions[who] and lifeOf(S.sessions[who])
						if plife then
							Haul.lost(plife)
						end
					end
				end
				if outcome == "won" then
					local r = math.clamp(math.floor(tonumber(inst.rank) or 1), 1, 6)
					for who, st in inst.players or {} do
						local ps = S.sessions[who]
						local plife = ps and lifeOf(ps)
						if plife and st ~= "fled" then
                            local f=plife.flags
                            f.raidWins=(tonumber(f.raidWins) or 0)+1
                            local path=f.raidPath
                            if path and st=="in" then
                                local key="wins"..path
                                f[key]=(f[key] or 0)+1
                                if f[key]%3==0 and f[key]<=15 then
                                    S.pushTo(who,{toast=path.." mastery "..(f[key]/3).." • Faster hit bonus"})
                                end
                            end
                            if r>=5 then f.eliteWins=(tonumber(f.eliteWins) or 0)+1 end
                            local bonus=if f.raidWins==1 then 5 elseif r>=5 and f.eliteWins%3==0 then 12 else 0
                            local homeTier=f.homeTier or 0
                            local crystalsEarned=sim:lootCount(plife,Forge.GAIN.clear[r])+bonus+(if homeTier>=1 then 1 else 0)
							do -- (a good clear, a run of them, the first of its rank)
								local okH, more = pcall(Haul.won, inst, who, plife, r, crystalsEarned)
								if okH then
									crystalsEarned += more
								else
									warn("[BitLeveling] clear bonus: " .. tostring(more))
								end
							end
                            Forge.gain(plife,crystalsEarned,r,1)
                            if homeTier>=2 then plife.mats.frames=(plife.mats.frames or 0)+1 end
                            if homeTier>=3 then plife.mats.lenses=(plife.mats.lenses or 0)+1 end
                            -- Milestone parts are separate from home rewards.
                            if bonus>0 then
                                plife.mats.frames=(plife.mats.frames or 0)+3
                                plife.mats.lenses=(plife.mats.lenses or 0)+3
                            end
							if bonus>0 then S.pushTo(who,{toast="+3 frames and lenses"}) end -- (the rest is on the results plate)
							-- (weapon levels) the weapon in hand grows with the Gate it cleared
							if Forge.Levels then
								weaponGrow(plife, Forge.Levels.GAIN.clear * r, who)
							end
							-- (builds) the boss room's own chance of a wearable
							wearFound(who, ps, plife, "boss", inst)
						end
					end
				end
			end,
				-- (a chest opened in a Gate: the bounty board counts it; the Forge gets its crystals)
				onChest = function(player: Player, session: any, report: any?)
					if Prog and Prog.chest then
						Prog.chest(player, session)
					end
					local inst = D and D.of(player)
					local clife = lifeOf(session)
					if inst and clife then
						local r = math.clamp(math.floor(tonumber(inst.rank) or 1), 1, 6)
						-- (every 3rd chest also holds a core of the Gate's rank: Forge.luckyCore)
						local core = Forge.luckyCore ~= nil and Forge.luckyCore(clife, "chest")
						Forge.gain(clife, sim:lootCount(clife, Forge.GAIN.chest[r]) + (if enchantsOf(clife).fortune > 0 then 1 else 0) + (if (buildLive(clife).fortune or 0) > 0 then 1 else 0), r, if core then 1 else 0)
						-- (builds) and maybe a wearable
						wearFound(player, session, clife, "chest", inst, report)
					end
				end,
			})
		end)
		if S.Health then
			if ok_ then
				S.Health.ok("dungeon entry")
			else
				S.Health.fail("dungeon entry", err_)
				warn("[BitLeveling] dungeon entry failed to start: " .. tostring(err_))
			end
		end
	end

	-- ── DUELS (server/HunterLive/Arena.luau): fought for real, in a sparring hall ──
	if liveCfg.duels ~= false then
		local ok_, err_ = pcall(function()
			Ar = Arena.install({
				S = S,
				sim = sim,
				event = event,
				walking = walking,
				lifeOf = lifeOf,
				rankOf = rankOf,
				spawnCharacter = spawnCharacter,
				stopWalking = stopWalking,
				strikePlayer = strikePlayer,
				fx = fx,
				RANK_DMG = Scaling.units(),
			})
		end)
		if S.Health then
			if ok_ then
				S.Health.ok("duels hall")
			else
				S.Health.fail("duels hall", err_)
				warn("[BitLeveling] duels hall failed to start: " .. tostring(err_))
			end
		end
	end

	-- ── THE LONG GAME (server/HunterLive/Progress.luau): XP, Hunter Level, the constellation,
	-- mastery and titles; the fight above asks it what this Hunter's moves and blows are worth ──
	if liveCfg.progression ~= false then
		local ok_, err_ = pcall(function()
			Prog = Progress.install({
				S = S,
				sim = sim,
				HW = HW,
				event = event,
				Npcs = Npcs,
				walking = walking,
				lifeOf = lifeOf,
				rankOf = rankOf,
				classOf = classOf,
				barOf = barOf,
				familyOf = familyOf,
				barNow = refreshGear, -- (a slot has opened: the bar, on the character and on the screen, now)
				manaOf = manaOf,
				RANK_HP = RANK_HP,
				RANK_SPEED = RANK_SPEED,
				gift = function(life: any, crystals: number, r: number, cores: number)
					Forge.gain(life, crystals, r, cores)
				end,
				-- (what a level brings, Hunter/Milestones GEAR: a star or a level on the weapon in hand, a piece that
				-- goes on, a weapon of the class, a potion packed. What can't be used is paid in crystals)
				gear = function(_player: Player, session: any, g: any)
					local life = lifeOf(session)
					if not life or not life.alive then
						return
					end
					local done = false
					local Miles = require(hunter:WaitForChild("Milestones")) :: any
					local held = life.gear and life.gear.weapon
					if g.star then
						local base, stars, shiny, list = HW.weapons().parse(held)
						if base and (stars or 1) < g.star and not shiny then
							done = Forge.replace(life, held, HW.weapons().gearId(base, g.star, false, list))
						end
					elseif g.grow then
						local WL = Forge.Levels
						for _ = 1, if held and WL then g.grow else 0 do
							local lv, into, need = WL.levelOf(WL.xp(life, held))
							done = lv < WL.MAX and WL.add(life, held, need - into) ~= nil or done
						end
					elseif g.brew then
						done = not life.flags.raidBrew
						life.flags.raidBrew = true -- (Dungeon.place: one more in the next one)
					elseif g.weapon then
						local n = #(life.stash or {})
						pcall(HW.loot, sim, life, { rank = math.clamp(rankOf(session), 1, 6), chance = 1, minStars = 2, class = classOf(life), exact = true, bare = true, noMats = true }, {})
						done = #(life.stash or {}) > n
					elseif Wear then
						-- (a piece of your class's own set is your class's: Milestones.CLASS_SET)
						local piece = Miles.wearFor(g, classOf(life))
						done = piece ~= nil and Wear.isWearable(piece) and sim:giveGear(life, piece, {})
						if done then
							pcall(Miles.over, sim, life, piece, Wear)
						end
					end
					if not done then
						Forge.gain(life, 5, 1, 0)
					end
					buildCache[life] = nil
				end,
				-- (a body's Health: rank, Vitality, the stars, Vigor, what's worn, the upgrade)
				bodyHealth = function(session: any): number
					return PW.health(session)
				end,
				-- (builds: a Shadowstep's or a set's pace)
				speedMult = function(session: any): number
					return PW.legs(session, lifeOf(session))
				end,
				-- (the class upgrade the rank lets count: Hunter/Ladder)
				upCap = function(session: any): number?
					return if Up then Up.cap(session) else nil
				end,
				Progression = require(hunter:WaitForChild("Progression")),
				inDuel = function(p: Player): boolean
					return Ar ~= nil and Ar.of(p) ~= nil
				end,
			})
		end)
		if S.Health then
			if ok_ then
				S.Health.ok("hunter level")
			else
				S.Health.fail("hunter level", err_)
				warn("[BitLeveling] hunter level failed to start: " .. tostring(err_))
			end
		end
	end

	-- ── THE CLASS UPGRADES (server/HunterLive/Upgrades): subclasses, the S+ / SS+ / SSS+ trials,
	-- the upgraded moves and body, flight, mounts and longer dashes ──
	do
		local ok_, err_ = pcall(function()
			Up = require(script:WaitForChild("Upgrades")).install({
                Abilities=Abilities,
                unsafe=function(p)
                    local ch=p.Character
                    local hit=lastHurt[p]
                    return (Ar and Ar.of(p)) or (hit and os.clock()-hit.t<8) or (ch and (ch:GetAttribute("CombatUntil") or 0)>workspace:GetServerTimeNow())
                end,
                redress=function(p,s) return PW.redress(p,s) end, -- (CrownWear: this body as it should look now)
                unlocks=function(s) return grantUnlocks(s) end,
                refresh=function(p,s)
                    local life=lifeOf(s)
                    setBarAttributes(p.Character,s,life,classOf(life))
                    event:FireClient(p,{bar=barView(s)})
                end,
				S = S,
				sim = sim,
				event = event,
				lifeOf = lifeOf,
				rankOf = rankOf,
				classOf = classOf,
				Prog = Prog,
				fx = fx,
				Progression = require(hunter:WaitForChild("Progression")),
				inGate = function(p: Player): boolean
					return D ~= nil and D.of ~= nil and D.of(p) ~= nil
				end,
			})
		end)
		if not ok_ then
			Up = nil
			warn("[BitLeveling] class upgrades failed to start: " .. tostring(err_))
		end
		if S.Health then
			if ok_ then
				S.Health.ok("class upgrades")
			else
				S.Health.fail("class upgrades", err_)
			end
		end
	end
	-- the Hunter rankings: each country's strongest and the world's, players and NPC Hunters
	-- (server/HunterLive/HunterRanks; a board at the Association HQ)
	do
		local ok_, err_ = pcall(function()
			require(script:WaitForChild("HunterRanks")).install({
				S = S,
				sim = sim,
				lifeOf = lifeOf,
				rankOf = rankOf,
				classOf = classOf,
				Up = Up,
				Prog = Prog,
				Map = Map,
			})
		end)
		if not ok_ then
			warn("[BitLeveling] the Hunter rankings failed to start: " .. tostring(err_))
		end
		if S.Health then
			if ok_ then
				S.Health.ok("hunter rankings")
			else
				S.Health.fail("hunter rankings", err_)
			end
		end
	end

	-- (strings) a dodge, a guard or a move out of a blow still being drawn back: that blow never comes
	-- (once it has started to come it lands, whatever the body does next)
	function Str.feint(w: any, now: number)
		if w.blowAt and now >= w.blowAt then
			w.cutId = w.blowId -- (a string of cuts left halfway: the ones still to come don't)
		end
		if w.blowAt and now < w.blowAt then
			w.blowId = (w.blowId or 0) + 1
			w.blowAt = nil
			local st = w.strings
			if st then
				Strings.freed(st, now, 0.12)
				Strings.reset(st)
			end
		end
	end
	-- a counter string opened: a perfect dodge or a parry
	function Str.openCounter(player: Player)
		local w = walking[player]
		if w then
			w.counterStr = os.clock() + Strings.COUNTER
		end
	end
	-- (feel) every blow and every move that lands throws an ordinary monster off what it was doing, for
	-- a moment. Not for ever: after a few in a row it sets its teeth and strikes through them
	-- (WeaponFeel.REEL). An elite, a boss and another Hunter don't flinch at a light blow
	function Str.reel(m: any, seconds: number, now: number)
		local R = WeaponFeel.REEL
		if m.boss or m.mid or m.elite or m.rival or m.npcHunter or m.hum.Health <= 0 or now < (m.braceUntil or 0) then
			return
		end
		m.reeled = (if now - (m.reelAt or -9) > R.within then 0 else m.reeled or 0) + 1
		m.reelAt = now
		if m.reeled > R.most then
			m.reeled, m.braceUntil = 0, now + R.brace
			return
		end
		slowMonster(m, 0, seconds)
		m.cool = math.max(m.cool or 0, now + seconds)
		unwind(m)
	end
	-- (strings) WHAT A FOE MAKES OF BEING CLICKED AT. Every mashed blow, and an ender it has had
	-- twice, is a mark against it; anything else wipes them. An elite puts its guard up (light blows
	-- glance off until it drops or is broken); a boss hardens (its guard can't be worn down for a
	-- moment); anything smaller strikes back at once.
	function Str.nagged(m: any, n: number, now: number)
		if m.rival then
			return
		end
		m.nag = if n < 0 then 0 else (m.nag or 0) + n
		local most = if m.boss then 5 elseif m.elite or m.mid then 4 else 3
		if m.nag < most or (m.nagAt or -20) + (if m.boss then 7 else 5) > now then
			return
		end
		m.nag, m.nagAt = 0, now
		if m.boss then
			m.hardUntil = now + 3
			m.model:SetAttribute("Hardened", true)
			task.delay(3, function()
				if m.model.Parent then
					m.model:SetAttribute("Hardened", nil)
				end
			end)
		elseif m.elite or m.mid then
			m.guardUp = now + 1.9
			m.model:SetAttribute("Guarding", true)
			task.delay(1.9, function()
				if m.model.Parent and (m.guardUp or 0) <= os.clock() + 0.02 then
					m.model:SetAttribute("Guarding", nil)
				end
			end)
		end
		-- (and it answers: its next blow is due now)
		if (m.heldUntil or 0) <= now then
			m.cool = math.min(m.cool or 0, now + 0.15)
		end
		local mp = m.model.PrimaryPart
		if mp then
			fx("answers", { at = { mp.Position.X, mp.Position.Y, mp.Position.Z }, id = m.hitId or 0, what = if m.boss then "hard" elseif m.elite or m.mid then "guard" else "strike" })
		end
	end
	-- a foe thrown up and hung there while the air blows last
	function Str.hang(m: any, up: number, seconds: number)
		local mr = m.model.PrimaryPart
		if not mr then
			return
		end
		m.airUntil = math.max(m.airUntil or 0, os.clock() + seconds)
		local v = mr.AssemblyLinearVelocity
		mr.AssemblyLinearVelocity = Vector3.new(v.X * 0.2, up, v.Z * 0.2)
		m.hangId = (m.hangId or 0) + 1
		local id = m.hangId
		m.model:SetAttribute("Aloft", true) -- (client/MonsterAnim: thrown back, its limbs loose)
		task.delay(seconds, function()
			if m.hangId == id and m.model.Parent then
				m.model:SetAttribute("Aloft", nil)
			end
		end)
		pcall(function()
			-- (most of its weight taken off it once it is near the top; given back at the end)
			local force = mr:FindFirstChild("Aloft")
			if not force then
				local at = mr:FindFirstChild("AloftAt") or Instance.new("Attachment")
				at.Name = "AloftAt"
				at.Parent = mr
				force = Instance.new("VectorForce")
				force.Name = "Aloft"
				force.Attachment0 = at
				force.RelativeTo = Enum.ActuatorRelativeTo.World
				force.ApplyAtCenterOfMass = true
				force.Force = Vector3.zero
				force.Parent = mr
			end
			task.delay(math.max(0.05, up / Workspace.Gravity * 0.8), function()
				if m.hangId == id and mr.Parent and m.hum.Health > 0 then
					local now = mr.AssemblyLinearVelocity
					mr.AssemblyLinearVelocity = Vector3.new(now.X * 0.3, math.min(now.Y, 3), now.Z * 0.3)
					force.Force = Vector3.new(0, mr.AssemblyMass * Workspace.Gravity * 0.94, 0)
				end
			end)
			task.delay(seconds, function()
				if m.hangId == id and force.Parent then
					force:Destroy()
				end
			end)
		end)
	end
	function Str.unhang(m: any)
		m.hangId = (m.hangId or 0) + 1
		m.model:SetAttribute("Aloft", nil)
		local mr = m.model.PrimaryPart
		local force = mr and mr:FindFirstChild("Aloft")
		if force then
			force:Destroy()
		end
	end

	-- a Hunter player's attack and abilities (client asks; server decides)
	function Str.act(player: Player, action: any, data: any)
		local w = walking[player]
		local session = S.sessions[player]
		if not w or not session then
			return
		end
		if action=="weaponToggle" or ((action=="attack" or action=="heavy" or action=="skill") and w.sheathed) then
            local ch=player.Character
            local life=lifeOf(session)
            local id=life and life.gear and life.gear.weapon
            if not ch or not id or not canMove(player) then return end
            if action=="weaponToggle" and os.clock()<(w.toggleAt or 0) then return end
            w.toggleAt=os.clock()+.55
            -- (v-grips) put away, the weapon goes to its carry slot (the back, the hip) instead
            -- of vanishing; drawn, it comes back to the hand (WeaponModels.sheathe)
            local base,stars,shiny,list=HW.weapons().parse(id)
            if not base then return end
            if w.sheathed then
                if ch:GetAttribute("WeaponBase")~=base then
                    WeaponModels.attach(ch,base,stars,shiny)
                    if list and #list>0 then WeaponModels.enchant(ch,list) end
                    local okML,ML=pcall(require,hunter:WaitForChild("MeshLibrary"))
                    if okML and ML.ready() then ML.dress(ch) end
                end
                WeaponModels.sheathe(ch,false)
                w.sheathed=false
            else
                if ch:GetAttribute("WeaponBase")~=base then
                    WeaponModels.attach(ch,base,stars,shiny)
                    if list and #list>0 then WeaponModels.enchant(ch,list) end
                end
                WeaponModels.sheathe(ch,true)
                w.sheathed=true
            end
            w.calmSince=nil
            ch:SetAttribute("Sheathed",w.sheathed)
            if action=="weaponToggle" then return end
        end
        if action=="attack" or action=="heavy" or action=="skill" then
            w.calmSince=nil -- (v-grips) a blow or a move: not calm, the weapon stays out
        end
		-- (nobody fights from the saddle: a blow, a move or a raised guard puts them on their feet)
		if Up and Up.beast and Up.beast(session) and (action == "skill" or action == "attack" or action == "heavy" or (action == "block" and type(data) == "table" and data.on == true)) then
			-- (at a run the beast goes on through what is ahead of it: Saddle.charge)
			if PW.saddle and (action == "attack" or action == "heavy" or action == "skill") then
				PW.saddle.charge(player, session)
			end
			Up.getOff(player, session)
			w.offAt = os.clock()
		end
		if PW.saddle and PW.saddle.riderOf(player) and (action == "skill" or action == "attack" or action == "heavy" or action == "dodge" or action == "dash") then
			PW.saddle.letDown(player) -- (from behind somebody, too)
		end
        if action == "skill" then
			local slot = type(data) == "table" and data.slot
			if type(slot) == "string" and Abilities.SLOT_INFO[slot] then
				local tNow = os.clock()
				casterNow = player
				castAbility(player, session, slot, type(data) == "table" and data.aim or nil)
				casterNow = nil
			end
			return
		elseif action == "skillAim" then
			-- (a move being steered: where they aim now)
			if type(data) == "table" and PW.plays then
				PW.plays.steer(player, data.aim)
			end
			return
		elseif action == "skillUp" then
			-- (a held move let go)
			if type(data) == "table" and type(data.slot) == "string" and PW.plays then
				PW.plays.letGo(player, data.slot, data.aim)
			end
			return
		end
		local now = os.clock()
        if action=="sprint" then
            local on=type(data)=="table" and data.on==true
            if on~= (w.sprinting==true) and (not on or now >= (w.runReady or 0)) then
                w.runReady=now+.16
                w.sprinting=on
                refreshSpeed(player)
                if player.Character then player.Character:SetAttribute("Sprinting",on) end
            end
            return
        end
		if action == "cineSkip" then
			-- (a boss's entrance: over when most of the party asks)
			if D and D.skipIntro and w.dungeon then
				D.skipIntro(player, type(data) == "table" and data.encounter or nil)
			end
			return
		end
		if action == "giveUp" then
			-- (down, and they won't wait for a hand)
			if not PW.downed.settle(player, "giveUp") and D and D.giveUp then
				D.giveUp(player)
			end
			return
		end
		if action == "leaveDungeon" then
			if D then
				D.leave(player)
			end
			return
		end
		if action == "thank" then
			if D and D.thank then
				D.thank(player)
			end
			return
		end
		if action == "nextGate" then
			-- (NEXT GATE on the results plate; stay: not after all; join: it said JOIN MINA)
			if D and D.goOn then
				D.goOn(player, type(data) == "table" and data.stay == true, type(data) == "table" and data.join == true, type(data) == "table" and data.way or nil)
			end
			return
		end
		if action == "leaveDuel" then
			-- (walking out of the hall before it's done is yielding)
			if Ar then
				Ar.leave(player)
			end
			return
		end
		if action == "potion" then
			local session = S.sessions[player]
			local mp = session and manaOf(player, session)
			local drank = D ~= nil and D.potion(player, mp ~= nil and mp.cur < mp.max * 0.6)
			if drank then
				PW.ways.earn(player, "potion")
			end
			if not drank then
				local inGate = D ~= nil and D.of(player) ~= nil
				local ch0 = player.Character
				local h0 = ch0 and ch0:FindFirstChildOfClass("Humanoid")
				local left = (w.potions or 0)
				deny(player, "potion", if not inGate then "Potions are for Gates: you get them as you go in. Out here, step out of the fight and your Health comes back."
					elseif left <= 0 then "No potions left."
                    elseif (w.potionReady or 0)>os.clock() then string.format("Drink again in %d seconds.",math.ceil(w.potionReady-os.clock()))
					elseif h0 and h0.Health >= h0.MaxHealth then "Your Health is full."
					else "You can't drink one now.")
			end
			return
		end
		if action == "block" then
			-- a guard: a third of what comes from the front; raised just in time, it turns the blow
			local on = type(data) == "table" and data.on == true
			local ch0 = player.Character
			local h0 = ch0 and ch0:FindFirstChildOfClass("Humanoid")
			-- (the key is down but the guard can't come up yet, stunned or raised again at once: it comes
			-- up the moment it can, if the key is still down)
			local want = if on then {} else nil
			w.wantBlock = want
			local wait = math.max(w.blockReady or 0, w.stunUntil or 0) - now
			if on and not w.blocking and wait > 0 then
				task.delay(wait + 0.02, function()
					if walking[player] == w and w.wantBlock == want then
						Str.act(player, "block", { on = true })
					end
				end)
			end
			if on and not w.blocking and now >= (w.blockReady or 0) and canMove(player) then
				Str.feint(w, now)
				w.blocking = true
				w.blockSince = now
				refreshSpeed(player)
			elseif not on and w.blocking then
				w.blocking = false
				w.blockReady = now + 0.35 -- (no tapping it every frame for a free parry)
				refreshSpeed(player)
			end
			local _ = h0
			if ch0 then
				ch0:SetAttribute("Blocking", w.blocking == true)
			end
			return
		end
		-- (a boss moment: WEAPONS LOCKED takes a locked Hunter's attacks, and the HUD's PUSH, as
		-- taps; server/HunterLive/BossGames limits how many count)
		if action == "bossGame" or action == "attack" or action == "heavy" then
			local took = (D and D.gameTap and D.gameTap(player, now)) or (Ev and Ev.gameTap and Ev.gameTap(player, now))
			if took or action == "bossGame" then
				return
			end
		end
		if (action == "dodge" or action == "attack" or action == "heavy") and not canMove(player) then
			return -- (stunned: petrified, knocked flat)
		end
		if action == "dodge" then
			-- a dash (the client moves its own character); for a moment nothing can touch them
			local charges = w.dodges or 0
			local dodgeCap = w.dodgeMax or 2
			-- (charges come back one at a time)
			if charges < dodgeCap and now - (w.dodgeAt or 0) >= 2.4 then
				charges = math.min(dodgeCap, charges + math.floor((now - (w.dodgeAt or 0)) / 2.4))
			end
			if charges <= 0 or now - (w.lastDodge or 0) < 0.35 or w.blocking then
				return
			end
			if charges == dodgeCap then
				w.dodgeAt = now
			end
			w.dodges = charges - 1
			w.lastDodge = now
			if PW.plays then
				PW.plays.heard(player, "dodge")
			end
			-- (strings) out of a blow being drawn back it never comes; a roll keeps the string, a dash
			-- sets up the dash attack
			do
				Str.feint(w, now)
				local kind = type(data) == "table" and data.kind
				if kind == "roll" then
					if w.strings then
						Strings.rolled(w.strings, now)
					end
				else
					w.lastDash = now
					PW.traits.dashed(player, lifeOf(session))
					if w.strings then
						Strings.freed(w.strings, now, 0.12)
					end
				end
			end
			w.invulnUntil = math.max(w.invulnUntil or 0, now + 0.42)
			w.dodgeUntil = now + 0.42 -- (a blow slipped in here is a perfect dodge: a ward buff's cue)
			local ch0 = player.Character
			local r0 = ch0 and ch0:FindFirstChild("HumanoidRootPart") :: BasePart?
			if ch0 then
				ch0:SetAttribute("Dodges", w.dodges)
			end
			if r0 then
				local dir = r0.CFrame.LookVector
				if type(data) == "table" and type(data.dir) == "table" then
					local v = Vector3.new(tonumber(data.dir.x or data.dir[1]) or 0, 0, tonumber(data.dir.z or data.dir[3]) or 0)
					if v.Magnitude > 0.1 then
						dir = v.Unit
					end
				end
				-- (which move it was is only how it looks: client/PlayerAnim poses it for the others)
				local kind = type(data) == "table" and data.kind
				if kind ~= "dash" and kind ~= "roll" and kind ~= "slide" and kind ~= "airdash" then
					kind = nil
				end
				fx("dodge", { player = player.UserId, at = { r0.Position.X, r0.Position.Y, r0.Position.Z }, dir = { dir.X, 0, dir.Z }, kind = kind })
			end
			-- (Agility: they come back sooner)
			task.delay(2.4 * (1 - (PW.sheet(lifeOf(S.sessions[player])).effects.dodge or 0)), function()
				local w2 = walking[player]
				local ch2 = player.Character
				if w2 == w and ch2 then
					w.dodges = math.min(w.dodgeMax or 2, (w.dodges or 0) + 1)
					w.dodgeAt = os.clock()
					ch2:SetAttribute("Dodges", w.dodges)
				end
			end)
			return
		end
		if action ~= "attack" and action ~= "heavy" then
			return
		end
		local prank = rankOf(session)
		local dueling = Ar ~= nil and Ar.of(player) ~= nil
		if dueling then
			if not Ar.canAct(player) then
				return
			end
			-- (two people who never awakened can still have it out: with their fists)
			prank = math.max(1, prank)
		end
		if prank <= 0 or w.blocking then
			if prank <= 0 then
				deny(player, "civilian", "You haven't awakened, so you can't fight. Keep away from monsters: Hunters and the police deal with them.")
			end
			return
		end
		local ch = player.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		local h = ch and ch:FindFirstChildOfClass("Humanoid")
		if not root or not h or h.Health <= 0 then
			return
		end
		local life = lifeOf(session)
		local cs = combatOf(life)
		if Prog then
			cs = Prog.combat(player, session, cs)
		end
		-- (buffs) the weapon's buff: a passive changes the numbers now (fury and precision by how
		-- much Health is left); the rest go off on the blows below
		local wbuff = buffOf(life)
		local pas = WeaponBuffs.passive(wbuff, h.Health / math.max(1, h.MaxHealth))
		if pas ~= WeaponBuffs.NONE then
			cs = table.clone(cs)
			cs.haste *= pas.haste
			cs.crit = Scaling.critChance(cs.critSum + pas.crit)
			cs.critMult = Scaling.critMult(cs.critMore + pas.critMult)
		end
		local class = classOf(life)
		-- (a class's own way: an Assassin's rush)
		local rush = PW.ways.haste(player, life)
		if rush > 0 then
			cs = table.clone(cs)
			cs.haste *= 1 - rush
		end
		local heavy = action == "heavy"
		local ask = if type(data) == "table" then data else {}
		-- (strings) every blow is a step of a string: Hunter/ComboStrings says which, the client's own
		-- idea of it counts when it could be true
		local st = w.strings
		if not st then
			st = Strings.new()
			w.strings = st
		end
		-- A PLUNGE: struck from the air, the Hunter drives down and the blow lands with them, all
		-- round where they come down (the client pulls them down; the body must be off the ground)
		local plunge = not heavy and ask.air == true and h.FloorMaterial == Enum.Material.Air and now > st.air + Strings.GRACE
        -- (feel) each weapon at its own tempo (Hunter/WeaponFeel): a knife quick, a great hammer slow
        -- and as much harder, so the damage over time is the same; the client keeps the same numbers.
		local feelFamily = ch:GetAttribute("WeaponFamily") :: string?
		local feel = WeaponFeel.of(feelFamily)
		if ch:GetAttribute("AttackHaste") ~= cs.haste then
			ch:SetAttribute("AttackHaste", cs.haste)
		end
		local input = if heavy then "H" else "L"
		local weaponBase = ch:GetAttribute("WeaponBase") :: string?
		local how = {
			grace = Strings.GRACE, claim = if type(ask.node) == "string" then ask.node else nil, flail = ask.node == "F",
			dash = now - (w.lastDash or -10) < Strings.DASH + 0.15, counter = (w.counterStr or 0) > now and not (heavy and st.path == ""),
		}
		if how.counter and (string.sub(st.path, 1, 1) == "C" and now <= st.close) then
			how.counter = false -- (already in it)
		end
		-- (a press a blink too soon, a held one arriving early over the network, is never lost: it is
		-- drawn from when it was due, so nobody gains by it)
		local ready = if plunge then math.max(st.ready, st.last + 0.3 * cs.haste) else Strings.readyAt(st, feelFamily, input, cs.haste, weaponBase, how)
		if now < ready - WeaponFeel.EARLY or (plunge and now - (w.lastPlunge or 0) < 1.2) then
			local late = ready - now
			if not plunge and not ask.held and late < 0.3 then
				ask.held = true
				w.heldPress = (w.heldPress or 0) + 1
				local mine = w.heldPress
				task.delay(late, function()
					if w.heldPress == mine and walking[player] == w then
						Str.act(player, action, ask)
					end
				end)
			end
			return
		end
		w.heldPress = (w.heldPress or 0) + 1
		now = math.max(now, ready)
		-- the blow this is
		local move
		if plunge then
			w.lastPlunge = now
			move = Strings.at(feelFamily, "^H", cs.haste, weaponBase)
			Strings.reset(st)
			st.last, st.ready = now, now + 0.45
		else
			move = Strings.next(st, feelFamily, input, now, cs.haste, weaponBase, how)
			if move.path == "C" then
				w.counterStr = nil
			end
			if move.path == "D" then
				w.lastDash = nil
			end
		end
		local step = move.light or (if plunge then 1 else 4)
		local ender = not plunge and move.fin and not move.heavy and not move.light
		heavy = heavy or (not plunge and not move.light and not move.air and move.does ~= "dash") -- (what a heavy blow gets through, a string's end does)
		w.combo = if plunge or not move.light or move.flail then 0 else step
		w.blowEnd = if plunge then "heavy" elseif not move.fin then nil elseif string.sub(move.path or "", -1) == "H" then "heavy" else "light" -- (server/HunterLive/Reigns)
		w.lastAttack = now
		w.recover = st.ready
		w.blowId = (w.blowId or 0) + 1
		local blowId = w.blowId
		w.blowAt = now + math.max(0.02, move.hit - Strings.COMMIT) -- (until then it can be let go of: Str.feint)
		-- (the weapon's passive, for this blow)
		local pass = PW.traits.swing(player, life, { heavy = heavy, wind = move.hit }) or {}
		ch:SetAttribute("Combo", w.combo)
		ch:SetAttribute("String", move.path)
		-- one share of damage for this Hunter's weapon (server/HunterLive/Power, Hunter/Scaling):
		-- rank, the stats the weapon scales on, the weapon itself, training, the class upgrade, and
		-- what is true for the moment (a War Cry, a form, low Health, the weapon's own fury)
		local base = PW.unit(life, "attack", {
			rank = prank,
			training = cs.training,
			rise = if Up then Up.rise(session) else 0,
			moment = (dmgBuffOf(player) - 1) + (pas.dmg - 1) + (cs.moment or 0) + (if Up then (Up.formOf(session) or 1) - 1 else 0) + Strings.flow(st, now) * Strings.FLOW.each + (pass.moment or 0) + PW.traits.moment(player, life),
		}) * weakened.of(player)
		w.blowBase = base -- (what one of their plain blows is worth right now: HunterLive/Arch's wings)
		local mult = if plunge then 2.2 else move.mult * (if move.path == "LLLL" then 1+.08*math.max(0,cs.chain-4) else 1)
		-- the weapon's element and power colour and size its swing and its impacts (client/WeaponFx)
        local ranged,arrow=false,false
		local element, power = "none", 1
		local mends = false -- (a healing weapon: a Lantern, a Rod, a Scepter, a Bell...)
		-- (v-grips) the family's own M1: how far it reaches, how wide, whether it flies
		local grip, gripFamily = WeaponGrips.BARE, nil
		local Weapons = HW.weapons()
		if life and Weapons then
			local wbase, stars, shiny, list = Weapons.parse(life.gear and life.gear.weapon)
			if wbase then
                local item=Weapons.byId[wbase]
                gripFamily=item and item.family
                grip=WeaponGrips.of(gripFamily)
                ranged=not plunge and item and (table.find({"wand","staff","orb","tome","codex","bow","longbow","recurve","crossbow","arbalest","crystal","rod","scepter"},item.family)~=nil or grip.ranged~=nil)
                arrow=item and (table.find({"bow","longbow","recurve","crossbow","arbalest"},item.family)~=nil or grip.ranged=="arrow" or grip.ranged=="throw")
				element = Weapons.elementFor(wbase, list) or "none"
                if ranged and not arrow and (element=="none" or element=="physical") then
                    local elements={"fire","frost","lightning","wind","holy","void"}
                    local index=0
                    for i=1,#wbase do index=(index*31+string.byte(wbase,i))%#elements end
                    element=elements[index+1]
                end
				power = Weapons.power(wbase, stars, shiny)
				local wd = Weapons.byId[wbase]
				local fam = wd and Weapons.FAMILIES[wd.family]
				mends = (fam ~= nil and fam.fx == "heal") or grip.heal == true
			end
		end
		-- (strings) a shot fired point blank strikes what stands in front, not what it is aimed at
		local close = move.near == true
		local hbReach = move.reach or (WeaponGrips.hitbox(gripFamily, heavy) + (move.more or 0))
		if heavy and not plunge and move.hit > 0.12 then
			Npcs.MonsterAI.brace(Npcs.monsters, root.Position, root.CFrame.LookVector, if ranged and not close then 50 else hbReach + 5, now + move.hit, now)
		end
		-- (enchants: Momentum builds along a chain; an Infusion's element rides the last blow)
		local en = enchantsOf(life)
		if move.light and not move.flail and not plunge and en.momentum > 0 then
			mult *= 1 + en.momentum * (math.min(step, 6) - 1) + (if step >= 3 then en.chainEdge else 0)
		end
		local function infuse(m: any, dealt: number)
			local el, lv = en.element, en.elementLv
			if not PW.meets(life) then
				return -- (short of what the weapon asks: its element sleeps)
			end
			if not el or lv <= 0 or m.hum.Health <= 0 or m.rival then
				return
			end
			if el == "fire" or el == "venom" then
				burnMonster(m, dealt * 0.02 * lv, player, life, el)
			elseif el == "frost" then
				slowMonster(m, 0.6, 1 + 0.2 * lv)
				chill(m, el, 1 + 0.2 * lv)
			elseif el == "lightning" or el == "earth" then
				if not m.boss then
					stunMonster(m, 0.15 + 0.05 * lv)
				end
			elseif el == "void" then
				m.exposeMult, m.exposedUntil = math.max(if (m.exposedUntil or 0) > os.clock() then (m.exposeMult or 1) else 1, 1 + 0.04 * lv), os.clock() + 3
			elseif el == "holy" then
				h.Health = math.min(h.MaxHealth, h.Health + h.MaxHealth * 0.005 * lv)
			elseif el == "wind" then
				push(m, root.Position, { knock = 10 + 4 * lv })
			end
		end
		local beat = 0 -- (which of a move's blows this is)
		local first, again = nil, 0 -- (buffs: the first foe the blow landed on, and its Health before; strings: how often it has had this one)
		local launched = false
		local landedAny = false
		local function land(share: number?)
            if walking[player]~=w or player.Character~=ch or not root.Parent or h.Health<=0 or not canMove(player) then
				return
			end
			-- (dodged, guarded or cast out of while it was being drawn back)
			if (w.blowId ~= blowId and beat == 0 or w.cutId == blowId) and not plunge then
				return
			end
			beat += 1
			local closing = beat >= #move.hits -- (its last)
			local at = os.clock()
			local look = faceDir(root, ask.aim, if plunge then 10 else hbReach, player)
			local mult = mult * (share or 1) -- (a pair of jabs: each its share of the blow)
			local hitAny = false
			local critAny = nil
			local struck = {}
			-- (feel) beside them, which monster each is (its MonsterId; 0: none) and what the blow was
			-- to it: "crit", "kill", "critkill" or ""
			local struckId, struckAs = {}, {}
			local last = plunge or ((move.fin or step >= math.min(4, cs.chain)) and closing and not move.flail)
			-- (class roles) a Fighter's finisher: a chain's last blow, a heavy one, a plunge
			local roleEdge = (if class == "fighter" and (plunge or (move.fin and not move.flail)) then ROLE.finisher - 1 else 0)
			local far = buildLive(life).far or 0
			local reel, throw = PW.staggerOf(life), PW.sheet(life).effects.knock or 0
			local gatherTo = root.Position + look * 5
            local rangedTarget
            if ranged and not close then
                local distance=if class=="mage" then (if heavy then 146 else 118) else (if heavy then 106 else 86)
                if grip.range and class~="mage" then
                    distance=grip.range*(if heavy then 1.2 else 1)
                end
                local point=aimPoint(type(data)=="table" and data.aim,root.Position,flat(look),distance)
                local dir=if (point-root.Position).Magnitude>.05 then flat(point-root.Position) else flat(look)
                local score=math.huge
                for _,candidate in hittable() do
                    local pos=monsterPos(candidate)
                    if not pos or candidate.player==player or candidate.hum.Health<=0 then continue end
                    local off=pos-root.Position
                    local gap=off.Magnitude
                    if gap>distance then continue end
                    -- (its body counts, not only its middle: right up against something big, that is off to
                    -- one side, above you, or where you stand)
                    local touch,over=FoeBody.off(candidate,root.Position)
                    local wide=candidate.bulk or candidate.def and candidate.def.size or 1
                    local side=Vector3.new(off.X,0,off.Z).Magnitude -- (its middle straight over or under you has no side to it)
                    local dot=if side<1.5 then 1 else dir:Dot(flat(off))
                    local least=if touch<1.5 and over<4 then 0.1 else math.min(.9,side/math.sqrt(side*side+wide*wide))
                    local cost=(1-dot)*250+gap*.025
                    if dot>least and cost<score and (side<1.5 or clearDistance(root.Position,off.Unit,gap,candidate.model)>=gap-.1) then
                        rangedTarget=candidate score=cost
                    end
                end
                local endpoint=if rangedTarget then monsterPos(rangedTarget) else root.Position+dir*clearDistance(root.Position,dir,distance)
                fx("rangedShot",{player=player.UserId,at=v3t(root.Position),to=v3t(endpoint),element=element,arrow=arrow,heavy=heavy,finisher=last,shot=grip.ranged,heal=mends or nil,string=if move.light or move.heavy then nil else move.id,beat=beat})
                gatherTo = endpoint
            end
			local lineTo = gatherTo
			if beat == 1 and PW.plays then
				PW.plays.heard(player, "swing", look, if ranged and not close then math.max(20, (gatherTo - root.Position).Magnitude) else hbReach, heavy)
			end
			for _, m in hittable() do
				local mr = m.model.PrimaryPart
				if mr and m.hum.Health > 0 and not (m.rival and m.player == player) then
					local off = mr.Position - root.Position
					-- (v-grips) each family's own reach and arc: a spear or a lance long and narrow
					-- (a line as wide as its width), a mace short and wide, a plunge all round
					-- (strings) an ender has its own: all round, a splash where the shot lands, a line
					local reaches
					local bodyGap, bodyOver = FoeBody.off(m, root.Position)
					if plunge then
						reaches = off.Magnitude < 10 + m.def.size * 2
					elseif ranged and not close then
						local gapTo = Vector3.new(mr.Position.X - lineTo.X, 0, mr.Position.Z - lineTo.Z)
						reaches = m == rangedTarget
						if not reaches and move.splash then
							reaches = gapTo.Magnitude < move.splash + m.def.size and math.abs(mr.Position.Y - lineTo.Y) < 14
						elseif not reaches and move.line then
							local run = Vector3.new(lineTo.X - root.Position.X, 0, lineTo.Z - root.Position.Z)
							if run.Magnitude > 1 then
								local t = Vector3.new(off.X, 0, off.Z):Dot(run.Unit)
								reaches = t > 0 and t < run.Magnitude + 6 and (Vector3.new(off.X, 0, off.Z) - run.Unit * t).Magnitude < move.line + m.def.size
							end
						end
					elseif move.light then
						reaches = WeaponGrips.inReach(gripFamily, false, off, look, m.bulk or m.def.size)
					elseif move.all then
						reaches = off.Magnitude < hbReach + 1 + (m.bulk or m.def.size) * 2
					elseif move.reach or move.arc then
						reaches = off.Magnitude < hbReach + (m.bulk or m.def.size) * 2 and (off.Magnitude < 3 + m.def.size or look:Dot(flat(off)) > (move.arc or 0.2))
					else
						reaches = WeaponGrips.inReach(gripFamily, true, off, look, m.bulk or m.def.size)
					end
					-- (right up against its side, facing it: its middle may be far off and to one side)
					if not reaches and (not ranged or close) and not plunge then
						reaches = bodyGap < hbReach and bodyOver < 4 and (bodyGap < 1.5 or look:Dot(flat(FoeBody.toward(m, root.Position))) > 0.35)
					end
					-- (an air blow only finds what is up there, or right in front)
					if reaches then
						-- (class roles) an Assassin's blow from behind: harder, and more often telling
						local back = class == "assassin" and (pass.behind or behind(m, root.Position))
						local crit = pass.sure or math.random() < cs.crit + (if back then ROLE.backstabCrit + (pass.backCrit or 0) else 0)
						local rawHealth=m.hum.Health
                        local hpBefore = rawHealth / math.max(1, m.hum.MaxHealth)
						-- (combos: a plunge on a launched foe; the weapon's element on a frozen or burning one)
						local edge = roleEdge + (if back then ROLE.backstab - 1 else 0) + combo(m, { element = element, heavy = heavy or plunge or nil, aerial = plunge or nil }, player, life, prank, base)
						if far > 0 and off.Magnitude >= ROLE.farFrom then
							edge += far
						end
						edge += (pass.edge or 0) + PW.traits.edge(player, life, m, off.Magnitude) + PW.traits.hitEdge(player, life, m, { last = last and not move.flail, dist = off.Magnitude, back = back })
						-- (a heavy blow breaks through an armored elite's plating)
						local counter=w.counterRoom and w.counterRoom==m.dungeon and w.dungeon==m.dungeon and not m.rival and (w.counterUntil or 0)>os.clock()
                        if counter then edge+=.35 end
                        m.armorOpen = heavy or counter or nil
						-- (strings) an elite's guard: light blows glance off it, a guard breaker smashes it
						local guarding = (m.guardUp or 0) > at
						local smash = move.does == "break" or move.path == "CH" or counter
						local turned = guarding and not smash
						-- (one of a hall's shield-bearers: half from the front; a heavy blow knocks the shield aside)
						local shield = not guarding and Npcs.MonsterAI.wall(m, root.Position, heavy or smash, at) or nil
						if (guarding and smash) or shield == "down" then
							m.guardUp = 0
							m.model:SetAttribute("Guarding", nil)
							fx("guardSmash", { at = { mr.Position.X, mr.Position.Y, mr.Position.Z }, id = m.hitId or 0, player = player.UserId })
						end
						-- (how often this foe has had this ender lately: it staggers less each time)
						local fresh, times = 1, 1
						if not move.light and not move.air and not m.rival then
							if beat == 1 or not m.lastStale then
								m.seen = m.seen or {}
								fresh, times = Strings.stale(m.seen, move.path, at)
								m.lastStale = { fresh, times }
							else
								fresh, times = m.lastStale[1], m.lastStale[2]
							end
							again = math.max(again, times)
						end
						local landed = hurt(m, base * mult * (if crit then cs.critMult else 1) * (if turned then (if heavy then 0.6 else 0.25) elseif shield == 0.5 then 0.5 else 1), life, crit, nil, element, edge)
						m.armorOpen = nil
						if (turned or shield == 0.5) and landed then
							fx("guarded", { at = { mr.Position.X, mr.Position.Y, mr.Position.Z }, id = m.hitId or 0, player = player.UserId, from = { root.Position.X, root.Position.Y, root.Position.Z } })
						end
						if landed then
							if move.flail then
								Str.nagged(m, 1, at)
							elseif not move.light and beat == 1 then
								Str.nagged(m, if times >= 3 then 2 else -1, at)
							end
						end
						if last and landed and not m.rival and #struck == 0 then
							PW.focus(player, 1)
						end
						if (last or counter) and (m.boss or m.mid) and landed and m.hum.Health<rawHealth and D and D.pressGuard and (m.hardUntil or 0) < at then
                            if D.pressGuard(player,m,(if counter then 4 elseif plunge then 2 else move.guard or 1)*reel*fresh) then
								PW.ways.guardBroken(player, m)
							end
                        end
                        if counter and landed and m.hum.Health<rawHealth then
                            w.counterUntil=0
                            fx("dodged",{player=player.UserId,riposte=true,at=v3t(mr.Position)})
                        end
                        if landed then
							PW.traits.landed(player, life, m, { last = last, heavy = heavy or plunge, crit = crit, element = element, first = not first, amount = base * mult, light = move.light, flail = move.flail, fresh = fresh, back = back, dist = off.Magnitude })
						end
                        if landed and not first then
							first = { m = m, hp = hpBefore }
						end
						if landed then
							Npcs.MonsterAI.round(m, root.Position, at)
						end
						if landed and last then
							infuse(m, base * mult)
						end
						hitAny = hitAny or landed or not m.rival
						if landed and crit then
							critAny = true
						end
						landedAny = landedAny or landed
						if (last or (move.pull and landed)) and m.hum.Health > 0 and not m.boss and (landed or not m.rival) and not turned then
							-- the last blow of a string, and any heavy one, staggers what it lands on
							-- (a Hunter, less: they're quicker on their feet than a monster)
							local lift = move.does == "launch" and not m.mid and not m.rival and not (m.elite and times > 1)
							local stun = (if plunge then 0.8 else move.stun or 0.5) * fresh * (if m.rival then 0.6 else reel)
							if lift then
								-- (up, and hung there for the air blows)
								stunMonster(m, Strings.AIR * 0.9)
								Str.hang(m, 46, Strings.AIR)
								launched = true
							elseif move.slam or (plunge and (m.airUntil or 0) > at) then
								Str.unhang(m)
								stunMonster(m, stun)
								mr.AssemblyLinearVelocity = Vector3.new(0, -90, 0)
							elseif move.pull then
								stunMonster(m, stun)
								local to = Vector3.new(gatherTo.X - mr.Position.X, 0, gatherTo.Z - mr.Position.Z)
								local gapTo = math.max(0, to.Magnitude - m.def.size - 1.5)
								if gapTo > 0.5 then
									mr.AssemblyLinearVelocity = to.Unit * math.min(62, gapTo * 5.2) + Vector3.new(0, 9, 0)
								end
							else
								if stun > 0.12 then
									stunMonster(m, stun)
								end
								push(m, if move.all or move.splash then gatherTo - look * 5 else root.Position, { knock = if plunge then 26 else (move.knock or WeaponFeel.pick(feel.knock, 4, move.heavy)) * (0.4 + 0.6 * fresh), keep = if ranged and not close then (grip.range or 86) - 4 - (mr.Position - root.Position).Magnitude else nil }, throw)
							end
							if fresh > 0.5 then
								fx("stagger", { at = { mr.Position.X, mr.Position.Y, mr.Position.Z } })
							end
						elseif move.air and landed and m.hum.Health > 0 and (m.airUntil or 0) > at then
							-- (held up there a little longer by each blow)
							stunMonster(m, 0.9)
							Str.hang(m, 10, 1)
						elseif landed and m.hum.Health > 0 and not m.boss and not m.mid and not m.rival and feel.knock[1] > 0 and not move.flail then
							-- (feel) every blow of a weapon with weight moves what it lands on a little
							local flatV = flat(mr.Position - root.Position) * feel.knock[1]
							mr.AssemblyLinearVelocity = Vector3.new(flatV.X, mr.AssemblyLinearVelocity.Y, flatV.Z)
						end
						if landed and not last and not move.flail and not turned and not move.air then
							Str.reel(m, feel.reel, at)
						end
						if #struck < 6 then
							table.insert(struck, { mr.Position.X, mr.Position.Y, mr.Position.Z })
							table.insert(struckId, m.hitId or 0)
							table.insert(struckAs, (if landed and crit then "crit" else "") .. (if m.hum.Health <= 0 then "kill" else ""))
						end
					end
				end
			end
			-- (a boss moment: the blow on a lit weak point, or on a power crystal near you)
			if (D and D.gameHit and D.gameHit(player, root.Position, heavy or plunge, os.clock())) or (Ev and Ev.gameHit and Ev.gameHit(player, root.Position, heavy or plunge, os.clock())) then
				hitAny = true
			end
			-- (v-models) a healing weapon's blow mends: (v-grips) every blow heals you and the
			-- Hunters near you a little (more when it lands), the last of a chain more (a
			-- Healer's, a little more still)
			if mends then
				local share = WeaponGrips.healShare(last, hitAny, if class == "healer" then ROLE.heal else 1) * (if closing then move.heal or 1 else 0.4)
				casterNow = player -- (never the duel's other side)
				local near = playersIn(root.Position, WeaponGrips.HEAL_RADIUS)
				for _, p in near do
					healPlayer(p, share)
				end
				casterNow = nil
				procFx("heal", element, prank, player, root.Position)
			end
			-- (buffs) the weapon's buff, once a blow, on the first foe it landed on
			if wbuff and first and beat == 1 then
				local ctx = { now = os.clock(), target = first.m, hp = first.hp, boss = first.m.boss == true or first.m.elite ~= nil, finisher = last }
				local p = WeaponBuffs.onBlow(procStateOf(player), wbuff, ctx)
				if p then
					runProc(player, life, p, { m = first.m, blow = base * mult, element = element, prank = prank, pos = root.Position, look = flat(look) })
				end
			end
			if plunge then
				local g = root.Position - Vector3.new(0, 3, 0)
				fx("plunge", { at = { g.X, g.Y, g.Z }, radius = 10, rank = prank, hit = hitAny, player = player.UserId, element = element, power = power, targets = struck })
				return
			end
			local miss = 0
			if closing then
				-- (strings) it came down on something, or on nothing: Flow, the air, a miss's recovery
				w.blowAt = nil
				local whole = landedAny or hitAny
				if landedAny then
					tithe(h, life)
				end
				local flow = Strings.flow(st, at)
				if whole and move.fin and landedAny then
					if not move.air or move.slam then
						flow = Strings.varied(st, move.path, at)
					end
				end
				if st.path == move.path then
					miss = Strings.landed(st, move, at, whole, launched) or 0
				end
				if whole and move.path ~= "F" then
					flow = Strings.flow(st, at)
				end
				if ch:GetAttribute("Flow") ~= flow then
					ch:SetAttribute("Flow", flow)
				end
			end
			local a = root.Position + look * 4
			fx("swing", { node = move.path, move = if move.light or move.heavy then nil else move.id, beat = beat, closing = closing, launched = launched or nil, miss = if miss > 0 then miss else nil, again = if again > 1 then again else nil,
				staged=not move.heavy, at = { a.X, a.Y, a.Z }, dir = { look.X, look.Y, look.Z }, rank = prank, hit = hitAny, player = player.UserId, element = element, power = power * (if heavy then 1.6 else 1), targets = struck, combo = if move.light then step else nil, heavy = heavy or nil, crit = critAny, ids = struckId, marks = struckAs })
		end
		if move.heavy then
			-- (everyone sees it wind up; then it lands)
			local a = root.Position
			fx("windup", { player = player.UserId, at = { a.X, a.Y, a.Z }, time = move.hit, total = move.total, move = move.sig, node = "H", element = element })
			for _, hit in move.hits do
				task.delay(hit[1], land, hit[2])
			end
		elseif plunge then
			-- (it lands when they do: on the ground, or after a moment whatever happens)
			local function down(t: number)
				if t >= 1.2 or not h.Parent or h.FloorMaterial ~= Enum.Material.Air then
					land()
				else
					task.delay(0.05, down, t + 0.05)
				end
			end
			down(0)
		else
			local a = root.Position
			fx("drawBlade", { player = player.UserId, node = move.path, combo = if move.light then step else nil, duration = move.total, contact = move.hit, element = element, power = power, at = { a.X, a.Y, a.Z } })
			for _, hit in move.hits do
				task.delay(hit[1], land, hit[2])
			end
		end
	end
	event.OnServerEvent:Connect(function(player: Player, action: any, data: any)
		if type(data) == "table" then
			data.held = nil -- (the server's own mark on a press it kept)
		end
		Str.act(player, action, data)
	end)


	-- picking up a mana crystal
	local function pickUp(player: Player, c: BasePart?)
		local session = S.sessions[player]
		local life = lifeOf(session)
		if not c or c.Parent~=crystals or not life or not walking[player] then
			return
		end
		local ch = player.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		local h=ch and ch:FindFirstChildOfClass("Humanoid")
        if not h or h.Health<=0 or not root or (root.Position - c.Position).Magnitude > 12 then
			return
		end
		local rank = c:GetAttribute("Rank") or 1
		local isWeapon = c:GetAttribute("Weapon") == true
		local inGate=c:GetAttribute("Dungeon")~=nil
		local trophy, trophyPay = c:GetAttribute("Trophy"), tonumber(c:GetAttribute("TrophyPay")) or 1
		-- (group) in a Gate, a drop is everyone's own (it stays till each has had theirs), and a
		-- carried Hunter's is worth their own rank's: Dungeon.claimDrop
		local keep, mult = false, 1
		if D and D.claimDrop then
			local ok, k, r2, m2 = D.claimDrop(player, c)
			if not ok then
				return
			end
			keep, rank, mult = k == true, r2 or rank, m2 or 1
		end
		local case = isWeapon and (require(script.ChestStand) :: any).card(c) or nil
		if not keep then
			c:Destroy()
		end
		local report = sim.newReport and sim.newReport() or { entries = {} }
		local inside = if D then D.of(player) else nil
		if inside and (isWeapon or inGate) then
			D.haulNews(inside, player) -- (what came before this keeps its own small line)
		end
		local had = S.opened.have(life)
		if isWeapon then
			local shine = if Prog then Prog.cache(player, session, rank) else 0
			if D and D.gained then
				D.gained(player, "weapon", nil, rank) -- (group)
			end
			sim:applyResult(life, { loot = { rank = rank, chance = 1 }, log = "You pried open a weapon cache the monster had been carrying." }, report)
			local res = S.lifeResponse(session, report)
			S.opened.tell(player, life, had, { title = "WEAPON BOX", what = "box", rank = rank, report = report, shards = shine, case = case })
			if inside then
				D.haulNews(inside, player, true)
			end
			S.pushTo(player, res)
			return
		end
		-- (a collector's eye on the chart sells it for more)
		local fortune = enchantsOf(life).fortune + (buildLive(life).fortune or 0) -- (builds)
		local pay = math.max(1, math.floor((CRYSTAL_PAY[rank] or 1) * (if Prog then Prog.crystal(player, session, rank) else 1) * (1 + fortune + PW.sheet(life).effects.fortune) * mult * trophyPay * sim:lootMult(life) + 0.5))
		if D and D.gained then
			D.gained(player, "crystal", pay, rank) -- (group)
		end
		-- (a shard of it is kept for the Forge; the Fortune enchant finds one more, and so does a build that has it)
		local shards = sim:lootCount(life, Forge.GAIN.pickup[math.clamp(rank, 1, 6)] or 1) + (if enchantsOf(life).fortune > 0 then 1 else 0) + (if (buildLive(life).fortune or 0) > 0 then 1 else 0)
		Forge.gain(life, shards)
		local found=nil
		if inGate and math.random()<.035 then
			local id="vault_"..(if math.random(2)==1 then "shell" else "mantle")..math.clamp(rank,1,6)
			local armor=Content.gear[id]
			life.stash=life.stash or {}
			if armor and (not life.gear or life.gear.armor~=id) and not table.find(life.stash,id) and #life.stash<require(Shared.Engine.Bag).cap(life) then
				table.insert(life.stash,id)
				found=armor.name
				sim:push(life,report,{kind="log",text=found.." found! Open Gear to equip it."})
			end
		end
		sim:applyResult(life, { money = pay, log = string.format("You picked up a mana crystal (%s) and sold it to the collection team.", HW.rankWord(rank)) }, report)
		local res = S.lifeResponse(session, report)
		if found then
			-- (a piece of armour in the crystal: that is opened, not picked up)
			S.opened.tell(player, life, had, { title = "SOMETHING IN THE CRYSTAL", what = "crystal", rank = rank, report = report })
			if inside then
				D.haulNews(inside, player, true)
			end
		elseif not inside then
			res.toast = string.format("+%dM won   •   %d crystals in your forge",pay,life.mats.crystals)
		end
		S.pushTo(player, res)
		-- (Hunter work: the HUD's crystal count, a collection job, a sponsor's extra crystal)
		for _, fn in (S.HunterLive and S.HunterLive.pickHooks) or {} do
			pcall(fn, player, life, rank, pay)
		end
	end
	crystals.DescendantAdded:Connect(function(d)
		if d:IsA("ProximityPrompt") then
			d.Triggered:Connect(function(player: Player)
				pickUp(player, d.Parent :: BasePart)
			end)
		end
	end)

	-- ── handlers ──
	local handlers = S.handlers
	require(script.Residences)(S,Map,world,walking,function(p)
   return not walking[p].dungeon and not (D and D.of(p)) and not (Ar and Ar.of(p))
  end)
	-- (guild wars, live: server/HunterLive/GuildWars on the owner's player guilds above)
	do
		local ok, mod = pcall(GuildWarsLib.install, {
			S = S, Npcs = Npcs, NpcHunters = Npcs.hunters, Map = Map, walking = walking, lifeOf = lifeOf, rankOf = rankOf,
			folder = world, progress = Prog,
			addNews = function(life: any, text: string)
				HW.addNews(life, "live", text, "plain")
			end,
			newsAll = function(text: string)
				for player, session in S.sessions do
					local life = lifeOf(session)
					if life and player.Character and player.Character:GetAttribute("HunterLive") then
						HW.addNews(life, "live", text, "plain")
					end
				end
			end,
		})
		if ok then
			GuildWarsMod = mod
		else
			warn("[HunterLive] guild wars didn't install: " .. tostring(mod))
		end
		-- (Hunter-killers fought in the street: server/HunterLive/Killers)
		pcall(KillersLib.install, { S = S, sim = sim, NpcHunters = Npcs.hunters, rankOf = rankOf, lifeOf = lifeOf, walking = walking })
	end
  do
   local function eligible(p)
    local w=walking[p]
    return w and not w.dungeon and not (Ar and Ar.of(p)) and not (D and D.of(p)) and p.Character and p.Character.PrimaryPart
   end
   local stories=require(script.OffDuty)
   stories.install(S,sim,Map,lifeOf,eligible,Forge)
   local built,err=pcall(stories.build,Map,world,event)
   if not built then warn("[City stories]",err) end
   local nextCheck=0
   RunService.Heartbeat:Connect(function()
    local now=os.clock()
    if now<nextCheck then return end
    nextCheck=now+.06
    for p,w in walking do
      local root=eligible(p)
      if not root then continue end
      local city=Map.destination(root.Position)
      if not city then continue end
      local i=math.round((112-(root.Position.Z-city.center.Z))/10)
      local step=city.course[i]
      if not step then w.onPad=nil continue end
      local delta=root.Position-step.Position
      if math.abs(delta.X)>4 or math.abs(delta.Z)>3.6 or delta.Y<2.1 or delta.Y>4.1 then w.onPad=nil continue end
      if w.onPad==step then continue end
      w.onPad=step
      if i==1 then
       w.runStart=now w.route=city.name w.checkpoint=1
       event:FireClient(p,{course="Sky run   •   1 / 10"})
      elseif w.route==city.name and w.checkpoint==i-1 and w.runStart then
       w.checkpoint=i
       if i==10 then
        local elapsed=now-w.runStart
        w.best=w.best or {}
        w.best[city.name]=math.min(w.best[city.name] or math.huge,elapsed)
        w.runStart=nil
        event:FireClient(p,{course=string.format("%s   %.2fs   •   Best %.2fs",city.name,elapsed,w.best[city.name])})
       else
        event:FireClient(p,{course="Sky run   •   "..i.." / 10"})
       end
      end
    end
   end)
   for name,stop in Map.stops do
    local prompt=Instance.new("ProximityPrompt")
    prompt.ActionText="Choose destination" prompt.ObjectText=name.." • City Line"
    prompt.RequiresLineOfSight=false prompt.MaxActivationDistance=13 prompt.HoldDuration=.25
    prompt.Parent=stop.host
    prompt.Triggered:Connect(function(p)
     local root=eligible(p)
     if root and (root.Position-stop.pos).Magnitude<15 then event:FireClient(p,{transit=name}) end
    end)
   end
   function handlers.hwTrain(p,s,a)
    local root=eligible(p)
    local to=type(a)=="table" and Map.stops[a.to]
    -- (the arc islands: only the relief boats go there, and only while an arc takes crews)
    if type(a)=="table" and (a.to=="Jeju" or a.to=="Saltwind" or a.to=="Kettlehorn") and S.HunterLive.arcs and S.HunterLive.arcs.board then
        if not root then return {ok=false,error="Unavailable."} end
        return S.HunterLive.arcs.board(p,string.lower(a.to))
    end
    if not root or not to then return {ok=false,error="Unavailable."} end
    local w=walking[p]
    if os.clock()-(w.trip or -20)<3 or (w.lastAttack>0 and os.clock()-w.lastAttack<5) then return {ok=false,error="Wait a few seconds."} end
    for _,stop in Map.stops do
     if (root.Position-stop.pos).Magnitude<=15 then
      w.trip=os.clock()
      if Workspace.StreamingEnabled then pcall(p.RequestStreamAroundAsync,p,to.pos,2) end
      if walking[p]~=w or not eligible(p) or (root.Position-stop.pos).Magnitude>15 then return {ok=false,error="Trip canceled."} end
      w.runStart=nil
      root.AssemblyLinearVelocity=Vector3.zero
      p.Character:PivotTo(CFrame.new(to.pos))
      return {ok=true}
     end
    end
    return {ok=false,error="Stand inside a City Line stop."}
   end
  end
  function handlers.hwPlaces(player,session,payload)
  if not walking[player] or walking[player].dungeon then return {ok=false,error="Return to the city to view its map."} end
  local root=player.Character and player.Character.PrimaryPart
  local city=root and Map.destination(root.Position)
  local life=lifeOf(session)
  local Tide=require(script.Tide)
  local step=life and root and Tide.view(life,city,root.Position,Map.harbour and Map.harbour.places)
  if type(payload)=="table" and payload.tide then
    local hum=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
    if not life or not life.alive or not hum or hum.Health<=0 or life.pending or life.battle or life.run or life.duel or (Ar and Ar.of(player)) then
        return {ok=false,error="Finish your activity first."}
    end
    local note,err
    if payload.tide=="Radio" then
        local radio=Map.harbour and Map.harbour.places.Radio
        if not root or not radio or (root.Position-radio).Magnitude>12 then
            return {ok=false,error="Stand beside the radio between the lanterns."}
        end
        local f=life.flags
        if not f.ws_isle_end then return {ok=false,error="Static. Return after the Saltwind story."} end
        local key=if f.ws_crown_end then "ws_last_message" else "ws_ferry_message"
        if f[key] then return {ok=false,error="No new transmissions today."} end
        local amount=if f.ws_crown_end then 15 else 10
        if f.ws_crown_end then
            note=if f.ws_crown_sealed then "‘It’s us. All thirty on the line. Thanks for picking up.’" else "‘No phones? We built a radio network. You’re our first call.’"
        else
            note=if f.ws_isle_sealed then "‘Captain, we saved you a seat. Never forget our channel. Thirty.’" else "‘The pier is gone. Channel thirty is still ours.’"
        end
        f[key]=true
        Forge.gain(life,amount)
        note=note.."  +"..amount.." crystals"
    else
        note,err=Tide.act(life,step,payload.tide,payload.pattern)
    end
    if not note then return {ok=false,error=err} end
    local report=sim.newReport()
    sim:push(life,report,{kind="log",text=note})
    S.pushTo(player,S.lifeResponse(session,report))
    return {ok=true,note=note}
  end
  if city then return {ok=true,tide=step,city=city.name,places=city.places} end
  local m=Map.marks
  local hb=Map.harbour and Map.harbour.places or {}
  local out={ok=true,tide=step,places={Ferry=hb.Ferry,Radio=hb.Radio,Parcels=hb.Parcels,Beacon=hb.Beacon,Crossing=hb.Crossing,Forge=m.forge,Market=m.market_gate,Home=(life and HomesApi and HomesApi.homeStreet(life) or CFrame.new(Map.home or Vector3.zero)).Position,Guildhouse=Map.home,Station=Map.stops.Association and Map.stops.Association.pos,Plaza=m.plaza,Association=m.hq_entrance,School=m.school}}
  for name,at in S.guildHallPlaces or {} do out.places[name]=at end -- (the guilds' halls: GuildDoors)
  return out
 end
 function handlers.hwLive(_player)
		local list = {}
		for _, inc in incidents do
			table.insert(list, snapshot(inc))
		end
		return { ok = true, incidents = list, walking = walking[_player] ~= nil }
	end
	function handlers.hwBoard(_player, session)
		local life = lifeOf(session) or session.profile.Data.life
		if not life then
			return { ok = true, board = nil }
		end
		local board = HW.view(sim, life)
		-- (this life's world, in its own words: what the first year's page shows. In the very first year
		-- there is no board yet, only this)
		local world = nil
		if sim.pack.variety then
			pcall(function()
				world = sim.pack.variety.revealView(sim, life).twists
			end)
		end
		if board then
			board.world = world
		end
		return { ok = true, board = board, world = if board then nil else world }
	end
	-- the endings this player's lives have found, and the ones still locked (with a hint)
	function handlers.hwFates(_player, session)
		return { ok = true, fates = HW.fateList(sim.pack, session.profile.Data.fates) }
	end
	-- the skill bar: what's in each slot and what could be (payload { slot, id }: put an unlocked
	-- ability in its slot; { slot } alone: back to the best one). Swapping never skips a cooldown.
	function handlers.hwSkillBar(player, session, payload)
		local life = lifeOf(session)
		local class = classOf(life)
		if not life or not class or rankOf(session) <= 0 then
			return { ok = true, bar = barView(session) }
		end
		if type(payload) == "table" and payload.slot ~= nil then
			local slot = payload.slot
			if type(slot) ~= "string" or not Abilities.SLOT_INFO[slot] then
				return { ok = false, error = "No such slot." }
			end
			local ab = if type(payload.id) == "string" then Abilities.byId[payload.id] else nil
			if payload.id ~= nil and (not ab or ab.slot ~= slot or not Abilities.usable(ab, class, traitSet(life, session), rankOf(session), familyOf(life))) then
				local need = ab and ab.family ~= nil and ab.family ~= familyOf(life) and Abilities.usable(ab, class, traitSet(life, session), rankOf(session), ab.family)
				-- (a move that doesn't fit this Hunter at all: another class's, another subclass's,
				-- another weapon's, a school the class doesn't cast)
				local fits, whyNot = true, nil
				if ab and not need then
					fits, whyNot = SkillFilter.fits(ab, SkillFilter.context({ class = class, has = traitSet(life, session), family = familyOf(life) }))
				end
				return { ok = false, error = if need then "Equip " .. (ab.familyName or ab.family) .. " to use that one." elseif not fits then "That move isn't for you: " .. string.lower(whyNot or "it doesn't fit your class") .. "." else "You haven't learned that one yet." }
			end
			local data = session.profile.Data
			data.hlBar = if type(data.hlBar) == "table" then data.hlBar else {}
			local current=(Up and Up.crowns and Up.crowns.ownBar(session,life)) or data.hlBar
            current[slot] = if ab then ab.id else nil
			local cool = cools[player] or {}
			cools[player] = cool
			cool[slot] = math.max(cool[slot] or 0, os.clock() + 1.5)
			setBarAttributes(player.Character, session, life, class)
		end
		return { ok = true, bar = barView(session) }
	end
	function handlers.hwApothecary(player,session,payload)
        local life=lifeOf(session)
        local w=walking[player]
        if not life or not life.alive or not w or w.dungeon or life.pending or life.battle or life.battleWith or life.run or life.duel then
            return {ok=false,error="Finish your activity and return to town."}
        end
        local choice=type(payload)=="table" and payload.buy
        local report
        if choice then
            if life.flags.raidBrew then return {ok=false,error="You already packed one."} end
            if choice=="won" then
                if (life.money or 0)<2 then return {ok=false,error="You need 2 million won."} end
                life.money-=2
            elseif choice=="crystals" then
                if not life.mats or (life.mats.crystals or 0)<4 then return {ok=false,error="You need 4 crystals."} end
                life.mats.crystals-=4
            else return {ok=false,error="Choose a price."} end
            life.flags.raidBrew=true
            report=sim.newReport()
            sim:push(life,report,{kind="log",text="Packed one extra potion for the next raid."})
            S.pushTo(player,S.lifeResponse(session,report))
        end
        return {ok=true,money=life.money or 0,crystals=life.mats and life.mats.crystals or 0,packed=life.flags.raidBrew==true}
    end
    function handlers.meetFriend(player,session,payload)
        local uid = type(payload)=="table" and tonumber(payload.uid)
        local other = uid and Players:GetPlayerByUserId(uid)
        local life = lifeOf(session)
        if (walking[player] and walking[player].dungeon) or PW.isDown(player) or not other or other==player or not life or not life.alive or life.age<12 or not life.flags.licensed or rankOf(session)<1 or life.pending or life.battle or life.battleWith or life.run or life.duel then return {ok=false,error="Finish your event and select an available friend."} end
        local ok,friend = pcall(function() return (S.HunterLive.friends and S.HunterLive.friends.may(player,other)) or player:IsFriendsWithAsync(uid) end) -- (or of your party)
        local target = other.Character
        if not ok or not friend or not walking[other] or walking[other].dungeon or not target or target:GetAttribute("Dungeon") or target:GetAttribute("Arena") then return {ok=false,error="Your Roblox friend needs to be walking in this server."} end
        local pos=target:GetPivot()
        local isle=S.HunterLive.arcs and S.HunterLive.arcs.islandAt and S.HunterLive.arcs.islandAt(pos.Position)
        if isle then
            -- (a friend on an arc island: the same relief boat as everybody, and only while they sail)
            if not walking[player] then return {ok=false,error="Your friend is on an island. Walk out into the city, then take the relief boat."} end
            return S.HunterLive.arcs.board(player,isle)
        end
        if (pos.Position - Map.ORIGIN).Magnitude > 2500 and not Map.destination(pos.Position) then return {ok=false,error="Friend is outside the city."} end
        if Workspace.StreamingEnabled then pcall(player.RequestStreamAroundAsync,player,pos.Position,2) end
        if other.Character~=target or not walking[other] or walking[other].dungeon or target:GetAttribute("Arena") or (target:GetPivot().Position-pos.Position).Magnitude>25 then return {ok=false,error="Friend moved. Try again."} end
        if life ~= lifeOf(session) or not life.alive or life.battle or life.battleWith or life.pending or life.run or life.duel or (walking[player] and walking[player].dungeon) then return {ok=false,error="Life changed."} end
        if walking[player] and player.Character then player.Character:PivotTo(pos*CFrame.new(4,1,0))
        else spawnCharacter(player,session,pos*CFrame.new(4,1,0)) end
        event:FireClient(player,{walk=true})
        return {ok=true}
    end
    function handlers.hwBag(player,session)
        local life=lifeOf(session)
        if not life or not life.alive then return {ok=false,error="No active life."} end
        local rows={}
        local function row(id,equipped,wearable)
            local def=sim.pack.gear[id] or (wearable and sim.pack.wearables and sim.pack.wearables.Wearables.find(id))
            if not def then return end
            local item=def.weapon
            table.insert(rows,{id=id,wearable=wearable or (sim.pack.wearables and sim.pack.wearables.Wearables.find(id)~=nil),name=def.name or id,slot=def.slot,rarity=def.rarity,equipped=equipped,stars=item and item.stars,power=item and item.power,
                -- (weapon levels) how far it has grown with use
                level=if item and Forge.Levels then Forge.Levels.level(life,id) else nil})
        end
        for _,id in life.gear or {} do row(id,true) end
        for _,id in life.stash or {} do row(id,false) end
        for _,id in life.wardrobe or {} do row(id,false,true) end
        return {ok=true,rows=rows,frames=life.mats and life.mats.frames or 0,lenses=life.mats and life.mats.lenses or 0,crystals=life.mats and life.mats.crystals or 0,cores=life.mats and life.mats.cores or {},money=life.money}
    end

    function handlers.hwWalk(player, session, payload)
		local on = type(payload) == "table" and payload.on == true
        if walking[player] and walking[player].dungeon then
            return {ok=false,error="Use the dungeon exit to leave the raid."}
        end
        if on then
			-- (the city is walked in a life: none started yet, or it's over, and it stays closed)
			local life = lifeOf(session)
			if not (life and life.alive) then
                return {ok=false,error="Start a life first. The city opens at 12."}
			end
			local closed=S.Engine.HunterWorld.cityClosed(sim,life)
			if closed then return {ok=false,error=closed} end
            if life.pending or life.battle or life.battleWith or life.run or life.duel then return {ok=false,error="Finish the current activity first."} end
            local destination
            if not (walking[player] and player.Character and player.Character.Parent) then
                if session.enteringCity then return {ok=false,error="Arriving home…"} end
                session.enteringCity=true
                -- (back from your life: where you stood when you left)
                local spot=session.citySpot
                session.citySpot=nil
                session.backAt=if spot and spot.life==life then spot.at else nil
                -- (NEXT GOAL's Gate, one press from your life: put down in front of it, HunterLive/NextGate)
                local N=payload.to=="gate" and S.HunterLive.gates and S.HunterLive.gates.next
                if N then
                    destination=N.find(player,session.backAt and session.backAt.Position,true,nil,true)
                    if not destination then
                        session.citySpot,session.backAt,session.enteringCity=spot,nil,nil
                        return {ok=false,error="No Gate is open. Try NEXT GOAL again in a moment."}
                    end
                    session.backAt=N.mouth(destination)
                end
                local ok,ch=pcall(spawnCharacter,player,session)
                local back=session.backAt~=nil
                session.enteringCity,session.backAt=nil,nil
                if not ok or not ch then return {ok=false,error="City still loading. Try again."} end
                -- (you wake up at home, server/HunterLive/PlaceRooms; back from your life you stand where you stood)
                if HomesApi then pcall(HomesApi.sync,player) if not back then pcall(HomesApi.enter,player) end end
            end
            -- (their guild opens, or takes them in: server/HunterLive/Residences. Every time they walk,
            -- so nobody in the city is left without theirs; it does nothing for whoever has it)
            if S.guildArrive then task.spawn(S.guildArrive,player) end
            event:FireClient(player, { walk = true })
            if payload.to=="gate" then
                local N=S.HunterLive.gates and S.HunterLive.gates.next
                return {ok=true,walking=true,toast=if N then N.here(player,destination) else nil}
            end
            -- (NEXT GOAL is a job for the Association: its board comes up as they stand there)
            if payload.to=="jobs" then
                task.delay(1.2,function()
                    if walking[player] and not walking[player].dungeon then pcall(S.pushTo,player,{openAssoc=true,assocTab="jobs"}) end
                end)
            end
            -- (NEXT GOAL is a land somebody told them about: on to it, HunterLive/RoadOut)
            if payload.to=="road" and S.HunterLive.roads then
                local r=S.HunterLive.roads.go(player)
                return {ok=true,walking=true,toast=if r.ok then r.toast else r.error}
            end
		else
            local h=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
            local w=walking[player]
            if w and h then
                local left=math.ceil(8-(os.clock()-(w.lastDamage or -100)))
                if h.Health<=0 or left>0 then
                    return {ok=false,error=if h.Health<=0 then "You have fallen." else "In combat • "..left.."s remaining"}
                end
                local life=lifeOf(session)
                if life and life.alive then life.stats[sim.vital]=math.max(1,math.floor(sim:maxHealthOf(life)*h.Health/h.MaxHealth+.00001)) end
            end
            if session.enteringCity then return {ok=false,error="Wait until you arrive."} end
            local okSpot,why=pcall(rememberSpot,player,session)
            if not okSpot then warn("[BitLeveling] your spot in the city wasn't kept: "..tostring(why)) end
			stopWalking(player)
			event:FireClient(player, { walk = false })
		end
		return { ok = true, walking = on }
	end
	-- the player steps in: the incident becomes a card in their life
	function handlers.hwRespond(player, session, payload)
		local id = type(payload) == "table" and tonumber(payload.id) or nil
		local inc = nil
		for _, i in incidents do
			if i.id == id then
				inc = i
			end
		end
		local life = lifeOf(session)
		if not inc or not life then
			return { ok = false, error = "That incident is over." }
		end
		if life.pending or life.run or life.battle then
			return { ok = false, error = "Finish what's in front of you first." }
		end
		if inc.responded[player.UserId] then
			return { ok = false, error = "You already answered this one." }
		end
		if PW.isDown(player) then
			return { ok = false, error = "You are down. Somebody has to help you up first." }
		end
		local ch = player.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not root or (root.Position - inc.pos).Magnitude > 160 then
			return { ok = false, error = "You're too far away to do anything about it." }
		end
		if not inc.broken and GA and GA.showParty and walking[player] then
            return GA.showParty(player,inc)
        end
        if life.age < (cfg.minCardAge or 13) then
			return { ok = false, error = "You're too young. Get to an adult and a shelter." }
		end
		local prank = HW.playerRank(sim, life)
		-- (outside a Red Gate you see a sealed Gate in the street: the inside card is for the raid)
		local prefix = if inc.broken then cfg.cards.breakOut else cfg.cards.cityGate
		local rank = if inc.broken then inc.rank else inc.readRank
		local eventId = prefix .. HW.rankLetter(rank)
		if prank > 0 and sim.eventsById[eventId .. "_h"] then
			eventId ..= "_h"
		end
		if not sim.eventsById[eventId] then
			return { ok = false, error = "Nothing to do here." }
		end
		inc.responded[player.UserId] = true
		local d = sim:districtDef(life)
		local copy = table.clone(inc)
		copy.city = d.city or d.name or "the city"
		copy.district = life.district
		copy.country = d.country or "home"
		HW.queueCard(sim, life, eventId, copy, if prank > 0 then "hunter" else "civilian")
		if Prog then
			Prog.respond(player, session)
		end
		local report = sim.newReport and sim.newReport() or { entries = {} }
		sim:advance(life, report, true)
		stopWalking(player)
		event:FireClient(player, { walk = false })
		return S.lifeResponse and S.lifeResponse(session, report) or { ok = true, life = sim:view(life), entries = report.entries }
	end
	-- snap a frozen bystander out of it
	-- THE MOUNT KEY (Hunter/Controls "mount", H; Hunter/Rides): on the best ride the life owns,
	-- or off it again. Out in the city only: never in a Gate or the sparring hall.
	-- one of the three powers they were shown (client/UI/PowerPick)
	function handlers.hwPower(player, _session, payload)
		local i = type(payload) == "table" and tonumber(payload.pick) or 0
		local from = if PW.powers.view(player) == nil and PW.keep.asking(player) then PW.keep else PW.powers
		local ok, why = from.pick(player, math.floor(i :: number))
		return { ok = ok, error = why }
	end
	-- (on or off their class's own beast: the pace and the leap that come with it, now)
	if Up then
		function Up.onBeast(player: Player, session: any)
			local w, ch, life = walking[player], player.Character, lifeOf(session)
			local hum = ch and ch:FindFirstChildOfClass("Humanoid")
			if not (w and hum and life) or (Ar and Ar.of and Ar.of(player)) then
				return
			end
			w.baseSpeed = citySpeedOf(session, life, w.dungeon ~= nil)
			hum.JumpPower = PW.jump(session)
			PW.respeed(player)
		end
	end
	-- V, for every class but the Mage (client/Movement): call your class's own beast, or get off it
	function handlers.hwBeast(player, session)
		local w = walking[player]
		if not lifeOf(session) or not w or not player.Character or not (Up and Up.callBeast) then
			return { ok = false, error = "Walk the city first." }
		end
		if PW.saddle and PW.saddle.riderOf(player) then -- (off the back of a friend's)
			PW.saddle.letDown(player)
			return { ok = true, riding = false }
		end
		if w.dungeon or (Ar and Ar.of and Ar.of(player)) then
			local mage = Up.classKey(session) == Up.FLY_CLASS
			return { ok = false, error = if mage then "You can't fly in here. Out in the city you can." else "No room for it in here. Call it out in the city." }
		end
		if os.clock() - (w.mountAt or 0) < 0.6 then
			return { ok = false }
		end
		w.mountAt = os.clock()
		local life = lifeOf(session)
		-- (the bike or the car goes home first: nobody sits on two things)
		if not Up.beast(session) and Up.beastOf(session) and Up.noBeast(player) == nil and life.gear and life.gear.ride then
			Rides.putAway(life)
			player.Character:SetAttribute("Ride", nil)
			player.Character:SetAttribute("RideId", nil)
		end
		return Up.callBeast(player, session)
	end
	function handlers.hwMount(player, session)
		local life = lifeOf(session)
		local w = walking[player]
		local ch = player.Character
		if not life or not w or not ch then
			return { ok = false, error = "Walk the city first." }
		end
		if w.dungeon or (Ar and Ar.of and Ar.of(player)) then
			return { ok = false, error = "No rides in here. Use it out in the city." }
		end
		if os.clock() - (w.mountAt or 0) < 0.6 then
			return { ok = false }
		end
		w.mountAt = os.clock()
		-- (one key for whatever they ride: off it; or on the kind they called last, a beast or wheels)
		if Up and Up.getOff and Up.getOff(player, session) then
			return { ok = true, riding = false }
		end
		local held = life.gear and life.gear.ride
		if not held and Up and Up.beastOf and Up.beastOf(session) and ((life.flags and life.flags.rideKind) ~= "ride" or #Rides.owned(sim, life) == 0) then
			return Up.callBeast(player, session)
		end
		local res = Rides.toggle(sim, life)
		if res.ok then
			PW.rideNow(player, session)
			pcall(function()
				S.saveSoon(player)
			end)
		else
			res.shop = life.alive -- (nothing to ride yet: the window that sells it opens, client/UI/StableUI)
		end
		return res
	end
	-- (what they hold to drive is under them now: its speed, and what every client shows)
	function PW.rideNow(player: Player, session: any)
		local life, w, ch = lifeOf(session), walking[player], player.Character
		if not (life and w and ch) or w.dungeon then
			return
		end
		local hum = ch:FindFirstChildOfClass("Humanoid")
		w.baseSpeed = citySpeedOf(session, life, false)
		if hum then
			hum.WalkSpeed = w.baseSpeed
		end
		ch:SetAttribute("Ride", select(2, rideSpeedOf(life)))
		ch:SetAttribute("RideId", life.gear and life.gear.ride) -- (which one: client/RideModels)
	end
	-- every beast and ride in one window: bought, and called on the spot (client/UI/StableUI)
	PW.stable = (require(script.Stable) :: any)({
		Rides = Rides, S = S, sim = sim, Up = Up, walking = walking, lifeOf = lifeOf, rideNow = PW.rideNow,
		levelOf = function(session: any): number
			return if Up and Up.levelOf then Up.levelOf(session) else 0
		end,
		inArena = function(player: Player): boolean
			return Ar ~= nil and Ar.of ~= nil and Ar.of(player) ~= nil
		end,
	})
	-- what a beast can do under its rider: the long gallop, the charge, a friend behind (server/HunterLive/Saddle)
	if Up and Up.beast then
		local HP = PW.playHelpers
		PW.saddle = (require(script.Saddle) :: any).install({
			Rides = Rides, Up = Up, walking = walking, lifeOf = lifeOf, rankOf = rankOf, respeed = PW.respeed,
			sessionOf = function(player: any): any
				return S.sessions[player]
			end,
			along = HP.along, hurt = HP.hurt, unit = HP.unit, push = HP.push, stun = HP.stun, fx = HP.fx,
			players = function(): { any }
				return Players:GetPlayers()
			end,
			-- (friends and the party: server/HunterLive/WithFriends)
			may = function(a: any, b: any): boolean
				local F = S.HunterLive.friends
				return F ~= nil and F.may ~= nil and F.may(a, b) == true
			end,
			busy = function(player: any): boolean
				local w, ch = walking[player], player.Character
				return w == nil or w.dungeon ~= nil or (Ar ~= nil and Ar.of ~= nil and Ar.of(player) ~= nil)
					or player:GetAttribute("PlaceInside") ~= nil or (ch ~= nil and (ch:GetAttribute("AtHome") ~= nil or ch:GetAttribute("Downed") ~= nil))
			end,
		})
	end
	function handlers.hwBehind(player, session, payload)
		if not PW.saddle or not lifeOf(session) then
			return { ok = false }
		end
		return PW.saddle.ask(player, session, payload)
	end
	function handlers.hwStable(player, session, payload)
		return PW.stable.ask(player, session, payload)
	end
	function handlers.hwHelp(player, session)
		local life = lifeOf(session)
		local ch = player.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not life or not root then
			return { ok = false, error = "Nobody to help." }
		end
		for _, c in Npcs.civilians do
			local cr = c.model.PrimaryPart
			if cr and c.state == "freeze" and (cr.Position - root.Position).Magnitude < 10 then
				if Npcs.unfreeze(c) then
					if Prog then
						Prog.help(player, session)
					end
					local report = sim.newReport and sim.newReport() or { entries = {} }
					sim:applyResult(life, { charisma = 1, sanity = 1, log = "You took a frozen stranger by the arm and got them moving, away from the Gate." }, report)
					local res = S.lifeResponse(session, report)
					res.toast = "You got someone moving. They're running now."
					return res
				end
			end
		end
		return { ok = false, error = "Nobody near you needs help right now." }
	end
	function handlers.r6Get(_player, session)
		-- (the rank and class: the creator's rank badge, its RANDOM's outfit; what's owned and the
		-- Mana and won to buy more: the wardrobe's locks)
		local pieces, sets = grantUnlocks(session)
		local data = session.profile.Data
		local life = lifeOf(session)
		-- (what the life carries and wears on top of the look: the wardrobe builds you as the city does)
		local worn = nil
		if Wear and life then
			local ok, ids = pcall(Wear.visuals, sim, life)
			worn = if ok then ids else nil
		end
		local wear = Up and Up.wear
		local held = wear and wear.held(session)
		return {
			-- (the Monarch's crown held, and whether its outfit is on)
			crown = if held then { id = held, on = wear.worn(session) ~= nil } else nil,
			ok = true, look = if life and type(life.r6) == "table" then life.r6 else lookOf(session), rank = rankOf(session), class = classOf(life),
			gear = if life and type(life.gear) == "table" then { weapon = life.gear.weapon, charm = life.gear.charm, armor = life.gear.armor, feet = if Wear and Wear.hidden and Wear.hidden(life, "feet") then nil else life.gear.feet } else nil, worn = worn,
			owned = ownedOf(session), mana = data.glow or 0, won = if life then life.money else nil,
			unlocked = if #pieces > 0 or #sets > 0 then { pieces = pieces, sets = sets } else nil,
		}
	end
	-- buy a piece: { field, id } or { acc = id }, paid with Mana (pay = "mana") or the life's won
	function handlers.r6Unlock(_player, session, payload)
		if type(payload) ~= "table" then
			return { ok = false, error = "Bad request." }
		end
		local owned = ownedOf(session)
		local data = session.profile.Data
		local rule, key
		if type(payload.acc) == "string" and Accessories.find(payload.acc) then
			rule, key = Unlocks.accRule(payload.acc), Unlocks.accKey(payload.acc)
		elseif type(payload.field) == "string" and Unlocks.GATED[payload.field] and payload.id ~= nil then
			local listName = Looks.FIELDS[payload.field]
			local found = nil
			for _, d in (listName and Looks[listName]) or {} do
				if tostring(d.id) == tostring(payload.id) then
					found = d.id
				end
			end
			if found == nil then
				return { ok = false, error = "Unknown piece." }
			end
			rule, key = Unlocks.rule(payload.field, found), Unlocks.key(payload.field, found)
		else
			return { ok = false, error = "Unknown piece." }
		end
		if rule.free or owned[key] then
			return { ok = true, owned = owned, mana = data.glow or 0 }
		end
		if not rule.mana then
			return { ok = false, error = Unlocks.why(rule) .. " to get it." }
		end
		local life = lifeOf(session)
		if payload.pay == "won" then
			if not life then
				return { ok = false, error = "Start a life first." }
			end
			if life.pending then
				return { ok = false, error = "Decide first." }
			end
			if (life.money or 0) < rule.won then
				return { ok = false, error = "Needs " .. (if S.Engine.Money then S.Engine.Money.say(rule.won) else tostring(rule.won) .. " million won") .. "." }
			end
			life.money -= rule.won
		else
			if (data.glow or 0) < rule.mana then
				return { ok = false, error = "Not enough Mana." }
			end
			data.glow -= rule.mana
		end
		owned[key] = true
		return { ok = true, owned = owned, mana = data.glow or 0, won = if life then life.money else nil, meta = S.metaView(data), life = if life then sim:view(life) else nil }
	end
	function handlers.r6Save(player, session, payload)
		local look = Looks.clean(type(payload) == "table" and payload.look or nil)
		-- (what the rank, the class and the crown have earned by this very moment, however they came: the
		-- mod menu or the Leveler too. Nobody who has the rank ever loses its set to a save)
		grantNow(player, session)
		-- (only what's owned: a locked piece tried on goes back to a starter one)
		look = Unlocks.restrict(look, ownedOf(session))
		session.profile.Data.r6 = look
		-- (the life's screens draw the same character: Engine/Sim appearance.r6)
		local life = session.profile.Data.life
		if type(life) == "table" then
			life.r6 = look
		end
		task.spawn(ensureHair, look.hair)
		-- (a Monarch's outfit over it, or the clothes just picked: payload.crown)
		if type(life) == "table" and type(life.flags) == "table" and type(payload) == "table" and type(payload.crown) == "boolean" then
			life.flags.ownClothes = if payload.crown then nil else true
		end
		if Up and Up.wear then
			pcall(Up.wear.sync, player, session)
		end
		-- walking? the new look goes on straight away
		if walking[player] and not walking[player].dungeon and player.Character then
            local cf=player.Character:GetPivot()
            local w=walking[player]
            local ch=spawnCharacter(player, session,cf)
            if ch then
                if S.updateResidence then S.updateResidence(player,ch) end
                walking[player].lastDamage=w.lastDamage
                if w.lastDamage then ch:SetAttribute('CombatUntil',workspace:GetServerTimeNow()+8-(os.clock()-w.lastDamage)) end
            end
		end
		return { ok = true, look = look, owned = ownedOf(session) }
	end
	-- ONE CHARACTER: the look picked in the NEW LIFE creator (payload.r6) is the look walked in, and
	-- the life's screens draw it too (life.r6, Engine/Sim appearance.r6: client/UI/RigView)
	table.insert(S.lifeStartHooks or {}, function(player: Player, session: any, life: any, payload: any)
		local data = session.profile.Data
		if type(payload) == "table" and type(payload.r6) == "table" then
			data.r6 = (Unlocks.restrict(Looks.clean(payload.r6), ownedOf(session)))
		end
		life.r6 = lookOf(session)
		task.spawn(ensureHair, life.r6.hair)
		if walking[player] then
            stopWalking(player)
            event:FireClient(player,{walk=false,dungeon=false})
        end
        buffs[player],cools[player],manas[player]=nil,nil,nil
        if S.raidOffers then S.raidOffers[player]=nil end
    end)
    -- (a life begun before this: it takes the look the player walks in)
	table.insert(S.helloHooks or {}, function(_player: Player, session: any)
		local life = session.profile.Data.life
		if type(life) == "table" and type(life.r6) ~= "table" then
			life.r6 = lookOf(session)
		end
		if type(life) == "table" and type(life.r6) == "table" then
			task.spawn(ensureHair, life.r6.hair)
		end
	end)
	function handlers.r6Hair(_player, _session, payload)
		local id = type(payload) == "table" and tonumber(payload.id) or nil
		if not id then
			return { ok = false }
		end
		local acc = ensureHair(id)
		return {ok=true,available=acc~=nil,fallback=acc==nil}
	end
	-- (admins, and anyone in Studio) start a Gate now, to test: { rank = 1..6, kind = "gate" | "red" | "double", breaks = true }
	local Admin = require(script.Parent:WaitForChild("Admin"))
	-- open a Gate on demand (the admin buttons, and the Studio plugin's play test)
	local function adminOpen(payload: any, site: any?, who: string): any
		local rank = math.clamp(math.floor(tonumber(payload.rank) or math.random(1, 6)), 1, 6)
		local kind = if payload.kind == "red" or payload.kind == "double" then payload.kind else nil
		local inc = spawnIncident({ rank = rank, kind = kind, site = site })
		if not inc then
			return { ok = false, error = "Couldn't open one there." }
		end
		if payload.breaks then
			inc.at.breakAt = 20
			inc.byHand = true
			inc.at.raid = nil
			inc.broke = true
			inc.outcome = "break_contained"
		end
		print(string.format("[BitLeveling admin] %s opened a %s Gate (%s) at %s", who, HW.rankWord(rank), tostring(kind or "gate"), inc.label))
		return { ok = true, toast = string.format("Opened a %s Gate at %s.", HW.rankWord(rank), inc.label) }
	end
	local function adminChest(player: Player, grade: number): any
		local ch = player.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not root then
			return { ok = false, error = "Walk the city (or a Gate) first." }
		end
		local g = math.clamp(math.floor(tonumber(grade) or 3), 1, 6)
		local look = root.CFrame.LookVector
		local flat = Vector3.new(look.X, 0, look.Z)
		flat = if flat.Magnitude > 0.01 then flat.Unit else Vector3.new(0, 0, -1)
		local at = root.Position + flat * 6
		local hit = Workspace:Raycast(at + Vector3.new(0, 4, 0), Vector3.new(0, -20, 0))
		local floorY = if hit then hit.Position.Y else root.Position.Y - 3
		-- (its front to you: HunterLive/ChestStand)
		local base = CFrame.new(at.X, floorY, at.Z) * CFrame.Angles(0, math.atan2(-flat.X, -flat.Z), 0)
		local model, body = (require(script:WaitForChild("ChestStand")) :: any).plain(g, base, world)
		local pp = Instance.new("ProximityPrompt")
		pp.ActionText = "Open"
		pp.ObjectText = HW.rankLetter(g) .. "-rank chest"
		pp.HoldDuration = 0.5
		pp.MaxActivationDistance = 10
		pp.RequiresLineOfSight = false
		pp.KeyboardKeyCode = Enum.KeyCode.J
		pp.Parent = body
		local opened = false
		pp.Triggered:Connect(function(who: Player)
			if who ~= player or opened then
				return
			end
			local session = S.sessions[player]
			local life = session and lifeOf(session)
			if not life then
				return
			end
			opened = true
			local report, had = sim.newReport(), S.opened.have(life)
			sim:applyResult(life, HW.chestResult(g), report)
			S.opened.tell(player, life, had, { title = "CHEST OPENED", rank = g, report = report, chest = model:GetAttribute("ChestId") })
			S.pushTo(player, S.lifeResponse(session, report))
			-- (it opens on your screen, stands there empty a while, and goes)
			pp.Enabled = false
			model:SetAttribute("OpenedBy", "," .. player.UserId .. ",")
			task.delay(8, function()
				model:Destroy()
			end)
		end)
		task.delay(120, function()
			if model.Parent then
				model:Destroy()
			end
		end)
		return { ok = true, toast = string.format("A %s-rank chest is in front of you. Hold its button to open it.", HW.rankLetter(g)) }
	end
	function handlers.hwAdminSpawn(player, session, payload)
		if not (Admin.isAdmin and Admin.isAdmin(player)) then
			return { ok = false, error = "Not allowed." }
		end
		payload = if type(payload) == "table" then payload else {}
		-- (a weapon of a grade, for yourself: the mod menu's own action, server/Admin)
		if payload.weapon then
			return handlers.admin(player, session, { op = "weapon", target = player.UserId, grade = payload.weapon, stars = payload.stars or 3, shiny = payload.shiny == true })
		end
		if payload.chest then
			return adminChest(player, payload.chest)
		end
		-- the site nearest the admin's character, if they're walking
		local site = nil
		local ch = player.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			local bd = math.huge
			for _, sd in Map.sites do
				local d = (sd.pos - root.Position).Magnitude
				local taken = false
				for _, other in incidents do
					if other.site == sd then
						taken = true
					end
				end
				if d < bd and not taken and d > 30 then
					site, bd = sd, d
				end
			end
		end
		return adminOpen(payload, site, player.Name)
	end

	-- going into a Gate: the life's raid becomes a dungeon the player is standing in. False when
	-- there is nothing to walk into (then the raid plays out the old way: Engine/Battle).
	local function enterDungeon(player: Player, session: any): boolean
		if not D or PW.isDown(player) then
			return false
		end
		local ok, res = pcall(D.enter, player, session)
		if not ok then
			warn("[HunterLive] the dungeon couldn't be entered: " .. tostring(res))
			return false
		end
		return res == true
	end
	function handlers.dungeonEnter(player, session)
		local life = lifeOf(session)
		if not life or not (life.battle or life.battleWith) then
			return { ok = false, error = "There's no Gate to go into." }
		end
		if enterDungeon(player, session) then
			return { ok = true, dungeon = true }
		end
		return { ok = false, error = "The Gate won't open." }
	end

	-- (v-grips) the gear may change in a Gate between blows, never in the middle of one
	local function midSwing(player: Player): boolean
		local w = walking[player]
		return w ~= nil and os.clock() < (w.recover or 0)
	end
	S.HunterLive = { power = PW, combatOf = combatOf, mana = manaOf, npcs = Npcs, killers = KillersLib, guildWars = GuildWarsMod, npcHunters = Npcs.hunters, midSwing = midSwing, FELL_HOLD = FELL_HOLD, fell = function(...) return fell(...) end, lastHurt = lastHurt, spawn = spawnIncident, incidents = incidents, sites = Map.sites, enterDungeon = enterDungeon, dungeons = D, arena = Ar, status = { apply = applyStatus, step = stepStatuses, defs = STATUS }, progress = Prog, crystals = { drop = dropCrystal, pickUp = pickUp, folder = crystals }, refreshGear = refreshGear }
	-- (the mod menu, server/Admin: a Gate opened, a chest dropped, a move's effect on one screen)
	S.HunterLive.admin = { open = adminOpen, chest = adminChest, cast = castAbility, up = Up, fire = function(p: Player, msg: any) event:FireClient(p, msg) end }
	-- (buffs) the weapon buffs' running states, and the numbers the combos and class roles use
	S.HunterLive.upgrades = Up
	S.HunterLive.hurt = hurt -- (Measure/KingCall)
	S.HunterLive.arenaOf = function(p: Player): any
		return Ar and Ar.of(p)
	end
	S.HunterLive.buffs = { states = procStates, stateOf = procStateOf, WeaponBuffs = WeaponBuffs, familyOf = familyOf, buffOf = buffOf, COMBO = COMBO, ROLE = ROLE, strikePlayer = strikePlayer, guardOf = guardOf }

	-- (what the city puts on a Hunter's screen, and how often: CityVoice)
	S.HunterLive.voice = require(script:WaitForChild("CityVoice")).install({
		S = S, walking = walking, rankOf = rankOf,
		hurtAt = function(p: Player): number
			return if lastHurt[p] then lastHurt[p].t else -1e9
		end,
		inGate = function(p: Player): boolean
			return (D and D.of(p) ~= nil) or (Ar ~= nil and Ar.of ~= nil and Ar.of(p) ~= nil)
		end,
	})

	-- ── CITY EVENTS (server/HunterLive/Events.luau): the director, and what it needs of the city ──
	if liveCfg.events ~= false and not (type(liveCfg.events) == "table" and liveCfg.events.enabled == false) then
		local okEv, resEv = pcall(Events.install, {
			S = S, sim = sim, HW = HW, Npcs = Npcs, Map = Map, event = event, walking = walking,
			lifeOf = lifeOf, rankOf = rankOf, fx = fx, lifeNews = lifeNews, newsToScreen = newsToScreen,
			incidents = incidents, spawnIncident = spawnIncident, endIncident = endIncident,
			dropCrystal = dropCrystal, crystals = S.HunterLive.crystals, strikePlayer = strikePlayer,
			applyStatus = applyStatus, dungeons = D, arena = Ar, progress = Prog, RANK_DMG = Scaling.units(),
			worldMode = worldMode, voice = S.HunterLive.voice,
		})
		if okEv then
			Ev = resEv
		else
			warn("[HunterLive] city events: " .. tostring(resEv))
		end
		S.HunterLive.events = Ev
	end

	-- (what players own) the life's home and every place it has bought: a door in the street, and an
	-- inside that grows with it (server/HunterLive/PlaceRooms)
	-- (why a Hunter can't step away right now: in a Gate, the sparring hall, or a fight)
	local function busyWhy(player: Player): string?
		local w = walking[player]
		local hurt = lastHurt[player]
		if w and w.dungeon then
			return "Not in a Gate. Clear it or walk out first."
		elseif Ar and Ar.of(player) then
			return "Not in the middle of a duel."
		elseif PW.isDown(player) then
			return "You are down. Somebody has to help you up first."
		elseif hurt and os.clock() - hurt.t < Travel.REST then
			return "Not in the middle of a fight. Get clear first."
		end
		return nil
	end
	do
		local okH, resH = pcall(PlaceRooms.install, {
			S = S, sim = sim, Map = Map, walking = walking, lifeOf = lifeOf, world = world, busy = busyWhy,
			leaveHall = function(player: Player)
				if S.leaveResidence then
					S.leaveResidence(player)
				end
			end,
		})
		if okH then
			HomesApi = resH
		else
			warn("[HunterLive] homes: " .. tostring(resH))
		end
		S.HunterLive.homes = HomesApi
	end
	-- (the taxi) the dock's TAXI: the city's stops, and home once you have one
	do
		local okT, errT = pcall(Travel.install, {
			handlers = handlers, Map = Map, walking = walking, busy = busyWhy,
			arcs = function(): any
				return S.HunterLive.arcs
			end,
			gate = function(player: Player): any
				local N = S.HunterLive.gates and S.HunterLive.gates.next
				return if N then N.ride(player) else { ok = false, error = "No Gate is open for you right now." }
			end,
			home = function(player: Player): CFrame?
				local session = S.sessions[player]
				local life = session and lifeOf(session)
				return if life and HomesApi then HomesApi.homeStreet(life) else nil
			end,
			leaveHome = function(player: Player)
				if HomesApi then
					HomesApi.forget(player)
				end
			end,
		})
		if not okT then
			warn("[HunterLive] taxi: " .. tostring(errT))
		end
	end

	-- (guilds) the live city's Gates get their owners, banners, alerts, walk-in prompts and the
	-- live licence auction (server/HunterLive/GateAccess.luau)
	if GA then
		local okGA, errGA = pcall(GateAccess.live, GA, {
			S = S, sim = sim, HW = HW, Map = Map, event = event, walking = walking, incidents = incidents,
			lifeNews = lifeNews, world = world, Npcs = Npcs,
		})
		if not okGA then
			warn("[HunterLive] guilds: " .. tostring(errGA))
		end
		S.HunterLive.gates = GA
	end

	-- ── HUNTER WORK (server/HunterLive/Hunts, WorldTravel, Missions, Arcs): Red Gates and the Big
	-- Hunt, travel between cities, the Association's missions, and the open-world arcs ──
	S.HunterLive.gateEndHooks, S.HunterLive.killHooks, S.HunterLive.pickHooks = {}, {}, {}
	-- (a boss beaten is a trophy you can stand on a set spot of a place you own)
	if sim.pack.estate and sim.pack.estate.Property then
		table.insert(S.HunterLive.killHooks, function(m: any, life: any)
			if m.boss and not m.summoned and life then
				sim.pack.estate.Property.trophy(life, m.kind)
			end
		end)
	end
	local workSteps: { any } = {}
	if liveCfg.work ~= false then
		local WL = {
            tuneMob=require(script.MobRank),classOf=classOf,
			S = S, sim = sim, HW = HW, Npcs = Npcs, Map = Map, event = event, walking = walking, world = world,
			lifeOf = lifeOf, rankOf = rankOf, fx = fx, lifeNews = lifeNews, newsToScreen = newsToScreen,
			incidents = incidents, spawnIncident = spawnIncident, endIncident = endIncident,
			dropCrystal = dropCrystal, crystals = S.HunterLive.crystals, strikePlayer = strikePlayer,
			dungeons = D, arena = Ar, progress = Prog, events = Ev, gates = GA, RANK_DMG = Scaling.units(),
			worldMode = worldMode, busy = busyWhy, Forge = Forge, stopWalking = stopWalking, refreshSpeed = refreshSpeed,
			leaveHome = function(player: Player)
				if S.leaveResidence then
					pcall(S.leaveResidence, player)
				end
				if HomesApi then
					HomesApi.forget(player)
				end
			end,
		}
		for _, spec in { { "Hunts", "hunts", true }, { "WorldTravel", "travel", false }, { "Missions", "work", false }, { "Arcs", "arcs", true }, { "Invasion", "monarch", true }, { "Association", "assoc", false }, { "StreetScenes", "scenes", false }, { "CrownStreet", "crownStreet", false }, { "CityOrder", "order", false }, { "StreetLife", "streetLife", false }, { "LifePeople", "people", false }, { "RoadOut", "roads", false }, { "HomeTable", "table", false }, { "LifeMarks", "marks", false }, { "WithFriends", "friends", false }, { "CarnivalLoot", "carnivalLoot", false }, { "Leveler", "leveler", false }, { "Authority", "authority", false } } do
			local mod = script:FindFirstChild(spec[1])
			if mod and (Ev or not spec[3]) then
				local okW, resW = pcall(function()
					return require(mod).install(WL)
				end)
				if okW and type(resW) == "table" then
					S.HunterLive[spec[2]] = resW
					WL[spec[2]] = resW
					if type(resW.gateEnd) == "function" then
						table.insert(S.HunterLive.gateEndHooks, resW.gateEnd)
					end
					if type(resW.kill) == "function" then
						table.insert(S.HunterLive.killHooks, resW.kill)
					end
					if type(resW.picked) == "function" then
						table.insert(S.HunterLive.pickHooks, resW.picked)
					end
					if type(resW.step) == "function" then
						table.insert(workSteps, { spec[1], resW.step })
					end
				else
					warn("[HunterLive] " .. spec[1] .. ": " .. tostring(resW))
					if S.Health then
						pcall(S.Health.fail, "city " .. spec[1], resW)
					end
				end
			end
		end
	end

	-- (at the ferry harbour, which the arcs built: the bells of the Night Crossing; and on Jeju,
	-- once in each of its arcs, the rogue at the cape light)
	do
		local okN, stepN = pcall(function()
			return require(script.NightCrossing)({
				S = S, Map = Map, walking = walking, arena = Ar, world = world, event = event, sim = sim, lifeOf = lifeOf, Forge = Forge,
			})
		end)
		if okN and stepN then
			table.insert(workSteps, { "Night crossing", stepN })
		else
			warn("[HunterLive] night crossing: " .. tostring(stepN))
		end
		if Npcs.hunters then
			table.insert(workSteps, { "Cape light hunt", require(script.RogueHunt)({
				S = S, walking = walking, arena = Ar, lifeOf = lifeOf, rankOf = rankOf, Forge = Forge, sim = sim,
				npc = Npcs.hunters, world = world, Map = Map,
				-- (for whoever is out on the island: nobody else can come)
				toast = function(text: string)
					local isles = S.HunterLive.arcs and S.HunterLive.arcs.islands
					if isles then
						S.HunterLive.voice.inside(isles.players("jeju"), text, "warning", "THE CAPE LIGHT", "rogue")
					end
				end,
				run = function()
					local isles = S.HunterLive.arcs and S.HunterLive.arcs.islands
					return isles and isles.run
				end,
			}) })
		end
	end

	-- in Studio only: the BitLeveling Studio plugin's PLAY TEST buttons call this (server view)
	if RunService:IsStudio() then
		local hook = Instance.new("BindableFunction")
		hook.Name = "BitLevelingStudio"
		hook.OnInvoke = function(action: string, payload: any)
			if action == "spawn" then
				return adminOpen(if type(payload) == "table" then payload else {}, nil, "Studio")
			elseif action == "status" then
				return { ok = true, incidents = #incidents, players = #Players:GetPlayers() }
			elseif action == "event" then
				-- (the plugin's PLAY TEST: start a city event now: break, worldBoss, gateStorm, crystalRain, redAlarm, patrol)
				if not Ev then
					return { ok = false, error = "the city events aren't running" }
				end
				local kind = type(payload) == "table" and payload.kind or nil
				local opts = {}
				for k, v in (if type(payload) == "table" then payload else {}) do
					if k ~= "kind" then
						opts[k] = v
					end
				end
				local ok, a, b = pcall(Ev.start, tostring(kind), opts)
				if not ok then
					return { ok = false, error = tostring(a) }
				end
				return { ok = a ~= nil or b ~= nil, toast = "Event started: " .. tostring(kind), error = if a == nil and b == nil then "couldn't start " .. tostring(kind) else nil }
			end
			return { ok = false, error = "unknown action " .. tostring(action) }
		end
		hook.Parent = game:GetService("ServerStorage")
	end

	-- (whichever hears it first, this or the save's own: a Gate is left while the save is still open)
	S.leaving = S.leaving or {}
	table.insert(S.leaving, function(player: Player)
		if PW.downed then
			PW.downed.settle(player, "gone")
		end
		if D then
			D.left(player)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		if HomesApi then
			pcall(HomesApi.forget, player)
		end
		if D then
			D.left(player)
		end
		if Ar then
			Ar.left(player)
		end
		walking[player] = nil
		gearKey[player] = nil
		guardUntil[player] = nil
		guardMult[player] = nil
		buffs[player] = nil
		if PW.plays then
			PW.plays.clear(player)
		end
		PW.traits.clear(player)
		Held.next[player] = nil
		cools[player] = nil
		manas[player] = nil
	end)

	-- ── the clock ──
	local nextAt = os.clock() + (liveCfg.firstDelay or 45)
	-- there is always a Gate to walk into: a posted one opens near whoever has none (Pacing)
	local postAt = nextAt - 15
	local noneFor: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any
	local function posted(now: number)
		local c = pacer.cfg.posted
		if type(c) ~= "table" or now < postAt then
			return
		end
		postAt = now + 3
		local out, open = {}, {}
		for player, at in walkers() do
			local okR, r = pcall(rankOf, S.sessions[player])
			if okR and r and r > 0 then
				local l = lifeOf(S.sessions[player])
				-- (never cleared one: theirs is an E, and the short one, DungeonFirst)
				local new = l ~= nil and r == 1 and ((HW.state(l).counts or {}).raids or 0) == 0
				table.insert(out, { at = at, rank = r, player = player, new = new, skip = now < (noneFor[player] or 0) })
			end
		end
		for _, inc in incidents do
			local free = not inc.auction and inc.owner ~= "player" and not inc.sealed and not inc.closing and not inc.unseen
			if free and not inc.inside then
				table.insert(open, { at = inc.pos, rank = inc.readRank or 1, posted = inc.posted })
			end
			-- (nobody near it any more: the Association sends its own team, and the next opens elsewhere)
			if inc.posted and not inc.raidSent then
				local near = false
				for _, inst in (S.HunterLive.dungeons and S.HunterLive.dungeons.instances) or {} do
					near = near or inst.gateKey ~= nil and inst.gateKey == inc.key and not inst.done
				end
				if near then
					inc.at.raid = math.max(inc.at.raid or 0, now - inc.t0 + 60) -- (a Hunter is inside: nobody else is sent)
				end
				for _, w in out do
					near = near or Vector3.new(w.at.X - inc.pos.X, 0, w.at.Z - inc.pos.Z).Magnitude <= c.far
				end
				inc.lonely = if near then nil else (inc.lonely or now)
				if inc.lonely and now - inc.lonely >= c.lonely then
					inc.at.raid = math.min(inc.at.raid or math.huge, now - inc.t0)
				end
			end
		end
		local w = Pacing.wantsPosted(pacer, out, open)
		if not w then
			pacer.wantedAt = nil
			return
		end
		pacer.wantedAt = pacer.wantedAt or now
		local held = false
		for _, g in open do
			held = held or g.posted == true
		end
		if now - pacer.wantedAt < c.after or held and now - (pacer.postedAt or -1e9) < c.next then
			return
		end
		pacer.wantedAt = nil
		local avoid = {}
		for _, other in incidents do
			table.insert(avoid, other.pos)
		end
		local site = Pacing.pickSite(pacer, Map, { by = w.at, hour = cityHour(), avoid = avoid })
		if site and spawnIncident({ site = site, rank = if w.new then 1 else Pacing.postedRank(pacer, w.rank), kind = "gate", posted = true }) then
			pacer.credit = math.min(3, (pacer.credit or 0) + c.instead)
			pacer.postedAt = now
		elseif not site then
			noneFor[w.player] = now + 30 -- (nowhere to put one by them: whoever else has none goes first)
		end
	end
	local acc, accNpc = 0, 0
	-- (each part of the city's step on its own: one that breaks in a real server says so once,
	-- in the Output and in Studio's health block, and the rest, the dungeons too, keep going)
	local stepSaid: { [string]: boolean } = {}
	local function guarded(name: string, fn: (...any) -> (), ...: any)
		local ok, err = pcall(fn, ...)
		if not ok and not stepSaid[name] then
			stepSaid[name] = true
			warn("[HunterLive] " .. name .. ": " .. tostring(err))
			if S.Health then
				pcall(S.Health.fail, "city " .. name, err)
			end
		end
	end
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		accNpc += dt
		local now = os.clock()
		if PW.plays then
			guarded("plays", PW.plays.step, now)
		end
		if PW.keep then
			guarded("kept powers", PW.keep.step, now)
		end
		if PW.gear then
			guarded("gate gear", PW.gear.step, now)
		end
		if PW.saddle then
			guarded("riding", PW.saddle.step, now)
		end
		if PW.downed then
			guarded("helping up", PW.downed.step, now)
		end
		if accNpc >= 0.25 then
			accNpc = 0
			guarded("civilians", Npcs.stepCivilians, Map.waypoints)
			guarded("monsters", Npcs.stepMonsters, onHit)
			guarded("responders", stepResponders, now)
			guarded("zones", stepActive, now) -- zones, burns, heals over time, constructs
			guarded("statuses", stepStatuses, now) -- what monsters' specials left on Hunters
			if D then
				local okD, errD = pcall(D.step, now)
				if not okD then
					warn("[HunterLive] dungeons: " .. tostring(errD))
				end
			end
			if Ar then
				local okA, errA = pcall(Ar.step, now)
				if not okA then
					warn("[HunterLive] duels: " .. tostring(errA))
				end
			end
			if Ev then
				local okE, errE = pcall(Ev.step, now) -- (city events)
				if not okE then
					warn("[HunterLive] city events: " .. tostring(errE))
				end
			end
			for _, ws in workSteps do
				guarded(ws[1], ws[2], now) -- (Hunter work)
			end
		end
		if acc < 1 then return end
		acc = 0
		-- Drops live for 90 seconds. Expiry only needs one scan per second.
		do
			for _, c in crystals:GetChildren() do
				local e = c:GetAttribute("Expires")
				if e and now > e then
					c:Destroy()
				end
			end
		end
		local nearbyTargets=nil
		-- mana refills; the HUD reads it off the character
		for player, w in walking do
			local session = S.sessions[player]
			if session then
				showMana(player, session)
				pcall(refreshGear, player, session)
				-- (a home to come back to: Health and Mana come back faster out here, Games/BitLeveling/Family)
				local rested = if not w.dungeon and sim.pack.family then sim.pack.family.rest(lifeOf(session)) else 0
				local pool = rested > 0 and manas[player]
				if pool then
					pool.cur = math.min(pool.max, pool.cur + math.max(0, pool.regen) * rested)
				end
				-- (out in the city and out of the fight a while: Health comes back slowly, so
				-- backing off is a real way out. Not in a Gate or the sparring hall.)
				local hurt = lastHurt[player]
				-- (v-grips) calm a while in the city: the weapon is put away on the back or hip
				if not w.sheathed and not w.dungeon and not (Ar and Ar.of and Ar.of(player)) then
					w.calmSince = w.calmSince or now
					local ch = player.Character
					local calm = math.max(w.calmSince, w.recover or 0, if hurt then hurt.t else 0)
					-- (out of the fight: no monster within CALM_CLEAR studs either)
					local root = ch and ch:FindFirstChild("HumanoidRootPart")
					local near = false
					if root and ch:GetAttribute("WeaponBase") then
						nearbyTargets=nearbyTargets or hittable()
						for _, m in nearbyTargets do
							local mr = m.model and m.model.PrimaryPart
							if mr and m.hum and m.hum.Health > 0 and (mr.Position - root.Position).Magnitude < CALM_CLEAR then
								near = true
								break
							end
						end
					end
					if near then
						w.calmSince = now
					end
					if ch and not near and ch:GetAttribute("WeaponBase") and now - calm >= CALM_SHEATHE and canMove(player) then
						local okS, moved = pcall(WeaponModels.sheathe, ch, true)
						if okS and moved then
							w.sheathed = true
							ch:SetAttribute("Sheathed", true)
						else
							-- (no carry slot on this rig: it stays in the hand, as it was)
							ch:SetAttribute("Sheathed", nil)
							w.calmSince = now
						end
					end
				end
				if not w.dungeon and not (Ar and Ar.of and Ar.of(player)) and (not hurt or now - hurt.t >= CITY_REST) and not (S.HunterLive.arcs and S.HunterLive.arcs.noRest and S.HunterLive.arcs.noRest(player)) then
					local ch = player.Character
					local h = ch and ch:FindFirstChildOfClass("Humanoid")
					if h and h.Health > 0 and h.Health < h.MaxHealth then
						h.Health = math.min(h.MaxHealth, h.Health + h.MaxHealth * CITY_REGEN * (1 + rested))
					end
				end
			end
		end
		for _, inc in table.clone(incidents) do
			guarded("Gates", tick, inc, now)
		end
		guarded("Posted Gates", posted, now)
		-- a new Gate, now and then: quiet spells, then two close together (Pacing; more often
		-- in a High-Danger World and in the later eras)
		if now >= nextAt then
			local modeId = worldMode()
			-- (a city that already holds all the Gates it can: this one waits for a free slot)
			local held = 0
			for _, inc in incidents do
				held += if inc.posted then 0 else 1 -- (posted ones have their own number)
			end
			local full = held >= (liveCfg.maxIncidents or 2)
			local gap = Pacing.nextGap(pacer, { mode = modeId, era = eraRate(), full = full })
			nextAt = now + gap
			if not full and #Players:GetPlayers() > 0 then
                local rookie=false
                for _,session in S.sessions do
                    local rank=rankOf(session)
                    if rank==1 or rank==2 then rookie=true break end
                end
                for _,inc in incidents do if inc.rank==1 and not inc.posted then rookie=false break end end
                -- (the live city's own Red Gates and Double Dungeons: server/HunterLive/Hunts, H.rare)
                local rarePick = nil
                if not rookie and S.HunterLive.hunts then
                    local okR, pick = pcall(S.HunterLive.hunts.rare.pick)
                    rarePick = if okR and type(pick) == "table" then pick else nil
                end
                spawnIncident(if rookie then {rank=1,kind="gate",clock=true} else rarePick)
			end
		end
	end)
end

return HunterLive
