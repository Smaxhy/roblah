--[[
	THE BOSSES' OWN LOOKS (Hunter/BossLooks): every boss wears its own look over the monster kind
	that stands for it, so no two bosses look alike, and no boss looks like the pack it leads.

		local added = BossLooks.apply(model, bossId, { rank = 4 })   -- dress a built Monsters model
		BossLooks.ids()          every boss id it knows (the places' at each rank, the mid-bosses, the
		                         classic and story bosses, the world bosses "wb_<id>")
		BossLooks.info(id)       { kind, name, group, rank }
		BossLooks.recipe(id, rank?)  the look, resolved: its pieces (with the rank's), its palette
		BossLooks.signature(id)  kind | pieces | palette (tests/unique_models_check: no two alike)

	A LOOK IS DATA: a recipe per boss, `{ pal = { c, a, e }, aura, grand, "piece.style@where*n^rank~size", ... }`
	read from its name and lore (the Wind-Up Colossus a wind-up key and tin plates; the Last Train a
	locomotive's front for a head, lamps and a smokestack; Magister Vellcroft books that orbit him).
	Each piece is built by one of the library's builders (PIECES below: crowns, horns, hats, masks,
	halos, eyes, cores, plates, pauldrons, capes, banners, wings, spines, shards, orbits, a signature
	weapon or something in the other hand, packs, lamps, chains, keys, collars, beards, tusks,
	claws, a maw, a drill, a train's front...), sized to the part it sits on, in the recipe's colours.
	  pal   c: the body's colour (every shade of the kind's own body colour becomes the same shade of
	           this), a: its accent, e: its glow (its eyes, its light). Missing: the kind's own.
	  where head, face, back, spine, chest, shoulderR/L, handR/L, hip, above, around, tail
	  asMade true: the body is finished as it came (Hunter/CarnivalPack); no piece goes on it
	THE RANK ADDS GRANDEUR (a place's boss at each rank it opens at): bigger pieces and brighter,
	and the ladder: glowing eyes from D, a light from C, an aura from B, the recipe's grand piece
	from A, a flare at S; pieces marked ^r only from rank r. A mid-boss wears a smaller look.

	Never moves or resizes what the kind built: it adds welded parts, recolours, and may hide the
	weapon in a hand its own replaces. Moving pieces (orbits, the extra wings) hang on Motor6Ds
	named Spin1.. and LookWingR/L, which client/MonsterAnim turns. It claims the model (BossDetail):
	Monsters.bossDetail's kit pieces give way to it, and with the kit its crowns, horns, pauldrons,
	cores and spines take the kit's boss meshes.
	Every piece is a part, under a budget (mid 30, boss 48, world 60).
]]

local BossLooks = {}

local V = Vector3.new
local CF = CFrame.new
local function ANG(x: number?, y: number?, z: number?): CFrame
	return CFrame.Angles(math.rad(x or 0), math.rad(y or 0), math.rad(z or 0))
end
local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
local function shade(c: Color3, f: number): Color3
	return Color3.new(math.clamp(c.R * f, 0, 1), math.clamp(c.G * f, 0, 1), math.clamp(c.B * f, 0, 1))
end
local function mix(a: Color3, b: Color3, t: number): Color3
	return Color3.new(a.R + (b.R - a.R) * t, a.G + (b.G - a.G) * t, a.B + (b.B - a.B) * t)
end

local MAT = Enum.Material
local SMOOTH, FABRIC, METAL, WOODM, SLATE, NEON, ICE, GLASS = MAT.SmoothPlastic, MAT.Fabric, MAT.Metal, MAT.Wood, MAT.Slate, MAT.Neon, MAT.Ice, MAT.Glass
local ROCK, LEAFM, GRASS, CRACKED, SAND, MARBLE, FOIL = MAT.Rock, MAT.LeafyGrass, MAT.Grass, MAT.CrackedLava, MAT.Sand, MAT.Marble, MAT.Foil

local GOLD, SILVER, BONE, IRON, DARK = rgb(220, 180, 80), rgb(210, 214, 224), rgb(226, 218, 196), rgb(96, 98, 106), rgb(30, 26, 32)
local WOOD, BRASS, JADE, AMBER, ICEC = rgb(100, 72, 48), rgb(190, 150, 70), rgb(70, 170, 120), rgb(235, 150, 40), rgb(190, 230, 255)
local OBSID, SALT, CORAL, PEARL, LEAF = rgb(24, 20, 30), rgb(238, 236, 228), rgb(240, 120, 110), rgb(240, 236, 226), rgb(80, 140, 60)
local RED, PAPER, STONE, TIN, LAVA = rgb(170, 40, 40), rgb(236, 230, 210), rgb(130, 128, 122), rgb(190, 196, 204), rgb(255, 110, 30)
local STEEL = rgb(170, 172, 180)

BossLooks.BUDGET = { mid = 30, boss = 48, world = 60 }
local LETTERS = "edcbas"

-- ── the module's neighbours, found when first asked (Hunter is shared by more than one game) ──
local MonstersMod: any = nil
local function monsters(): any
	if MonstersMod == nil then
		local ok, m = pcall(function()
			return require(script.Parent:WaitForChild("Monsters"))
		end)
		MonstersMod = if ok then m else false
	end
	return MonstersMod or nil
end
local MeshLib: any = nil
local function meshLibrary(): any
	if MeshLib == nil then
		local ok, m = pcall(function()
			return require(script.Parent:WaitForChild("MeshLibrary"))
		end)
		MeshLib = if ok then m else false
	end
	return MeshLib or nil
end
local KitMod: any = nil
local function weaponKit(): any
	if KitMod == nil then
		local ok, m = pcall(function()
			return require(script.Parent:WaitForChild("WeaponKit"))
		end)
		KitMod = if ok then m else false
	end
	return KitMod or nil
end
local Data: any = nil
local function bitLeveling(): any
	if Data == nil then
		Data = false
		pcall(function()
			local games = script.Parent.Parent:FindFirstChild("Games")
			local pack = games and games:FindFirstChild("BitLeveling")
			if pack then
				Data = {
					Types = require(pack:FindFirstChild("DungeonTypes")),
					Bosses = require(pack:FindFirstChild("Bosses")),
					Scenes = require(pack:FindFirstChild("BossScenes")),
				}
			end
		end)
	end
	return Data or nil
end

-- ══ THE RECIPES ═══════════════════════════════════════════════════════════════════════
-- (pal: c body, a accent, e glow; aura: the particles from rank B; grand: the piece from rank A)

-- the places' own bosses (tb_<place>_<rank>), one look a place, grander with the rank
local PLACE = {
	cavern = { pal = { c = rgb(104, 112, 124), a = rgb(70, 170, 255), e = rgb(150, 225, 255) }, aura = "motes", grand = "orbit.shards*5",
		"shards.crystal@back", "weapon.stalagmite", "tusks", "spines.crystal^2" },
	mine = { pal = { c = rgb(118, 96, 72), a = rgb(255, 200, 120), e = rgb(255, 214, 140) }, aura = "dust", grand = "orbit.rocks*5",
		"pack.cart@chest", "lamps.lantern", "bulk.rubble", "helm.hard^2" },
	nest = { pal = { c = rgb(70, 60, 120), a = rgb(150, 220, 170), e = rgb(210, 255, 150) }, aura = "motes", grand = "orbit.silk*5",
		"shards.crystal@back~0.8", "halo.web", "eyes.many" },
	fort = { pal = { c = rgb(128, 116, 76), a = rgb(150, 60, 40), e = rgb(255, 170, 90) }, aura = "dust",
		"offhand.ledger", "keys@hip", "pack.crates", "hat.tricorn", "spectacles" },
	crypt = { pal = { c = rgb(80, 86, 92), a = rgb(80, 200, 190), e = rgb(190, 255, 230) }, aura = "mist",
		"pauldrons.skull", "plates.bone", "cape.tattered", "lamps.candle^4" },
	ruin = { pal = { c = rgb(60, 150, 160), a = rgb(240, 130, 110), e = rgb(170, 255, 255) }, aura = "bubbles",
		"crown.coral", "orbit.bubbles*5", "collar.pearls", "weapon.conch^4" },
	grove = { pal = { c = rgb(84, 70, 54), a = rgb(120, 170, 70), e = rgb(255, 220, 120) }, aura = "motes",
		"lamps.lantern~1.2", "mushrooms.glow", "beard.moss", "horns.antler" },
	ice = { pal = { c = rgb(180, 210, 236), a = rgb(110, 190, 255), e = rgb(200, 245, 255) }, aura = "frost",
		"shards.ice@shoulderR", "shards.ice@shoulderL", "crown.ice", "weapon.iceclub", "beard.icicle" },
	forge = { pal = { c = rgb(210, 150, 120), a = rgb(255, 130, 40), e = rgb(255, 190, 90) }, aura = "embers",
		"weapon.runehammer", "orbit.runes*4", "pack.anvil", "plates.iron" },
	hive = { pal = { c = rgb(150, 70, 30), a = rgb(240, 170, 50), e = rgb(255, 220, 120) }, aura = "motes",
		"crown.amber", "wings.insect", "shards.amber@back", "core.gem" },
	throne = { pal = { c = rgb(70, 30, 60), a = rgb(255, 160, 90), e = rgb(255, 120, 80) }, aura = "embers", grand = "orbit.candles*5",
		"keys@hip", "chains", "crown.horned", "cape.royal" },
	ridge = { pal = { c = rgb(70, 70, 96), a = rgb(170, 220, 255), e = rgb(200, 240, 255) }, aura = "sparks", grand = "orbit.sparks*6",
		"crest.storm", "collar.feather", "lamps.storm" },
	lair = { pal = { c = rgb(140, 30, 40), a = rgb(255, 150, 60), e = rgb(255, 230, 120) }, aura = "embers", grand = "orbit.flames*6",
		"horns.great", "cape.ember", "weapon.flamestaff", "collar.high" },
	toybox = { pal = { c = rgb(200, 170, 110), a = rgb(200, 60, 60), e = rgb(255, 240, 150) },
		"windkey", "plates.tin", "eyes.button", "hat.shako" },
	slime = { pal = { c = rgb(120, 90, 230), a = rgb(255, 210, 90), e = rgb(230, 200, 255) }, aura = "bubbles",
		"crown.jelly", "core.gem", "orbit.bubbles*6^2" },
	market = { pal = { c = rgb(120, 140, 70), a = rgb(200, 120, 40), e = rgb(255, 220, 120) },
		"pack.wares", "hat.wide", "offhand.scales", "lamps.paper^2" },
	mushroom = { pal = { c = rgb(220, 200, 180), a = rgb(150, 70, 170), e = rgb(200, 255, 150) }, aura = "spores",
		"hat.mushroom", "mushrooms.glow", "orbit.spores*5^3" },
	den = { pal = { c = rgb(110, 76, 52), a = rgb(200, 170, 120), e = rgb(255, 190, 100) }, aura = "dust",
		"bulk.hump", "claws.great", "collar.bone", "flowers.blossoms^3" },
	subway = { pal = { c = rgb(60, 66, 76), a = rgb(200, 60, 40), e = rgb(255, 230, 150) }, aura = "steam",
		"trainhead", "plates.train", "lamps.rail^2" },
	graveyard = { pal = { c = rgb(50, 60, 90), a = rgb(200, 210, 255), e = rgb(220, 230, 255) }, aura = "mist", grand = "orbit.wisps*5",
		"halo.crescent", "offhand.lantern", "chains", "collar.high" },
	bog = { pal = { c = rgb(80, 100, 56), a = rgb(120, 60, 120), e = rgb(200, 255, 120) }, aura = "spores",
		"hat.witch", "mushrooms.brown", "flowers.lily", "lamps.wisp^3" },
	coral = { pal = { c = rgb(110, 160, 190), a = rgb(250, 140, 130), e = rgb(255, 245, 230) }, aura = "bubbles",
		"crown.pearl", "shell@back", "claws.pincer", "plates.shell^3" },
	bamboo = { pal = { c = rgb(70, 150, 110), a = rgb(230, 210, 140), e = rgb(200, 255, 200) }, aura = "petals",
		"plates.jade", "hat.straw", "spines.jade", "eyes.visor^3" },
	thornmaze = { pal = { c = rgb(76, 60, 50), a = rgb(170, 30, 60), e = rgb(255, 140, 170) }, aura = "petals",
		"crown.thorn", "flowers.roses", "cape.briar", "spines.thorn^3" },
	burrows = { pal = { c = rgb(110, 90, 70), a = rgb(230, 200, 140), e = rgb(255, 150, 60) }, aura = "dust",
		"maw", "drill", "spines.bone^3" },
	tomb = { pal = { c = rgb(190, 170, 120), a = rgb(230, 180, 60), e = rgb(255, 220, 120) }, aura = "sand", grand = "halo.sun",
		"wraps", "crown.sun", "collar.broad", "weapon.crook^3" },
	quarry = { pal = { c = rgb(150, 140, 120), a = rgb(240, 190, 40), e = rgb(255, 220, 120) }, aura = "dust", grand = "orbit.rocks*5",
		"helm.hard", "weapon.pick", "belt.tool", "bulk.shoulders" },
	jungle = { pal = { c = rgb(220, 170, 70), a = rgb(40, 130, 90), e = rgb(255, 240, 120) }, aura = "leaves",
		"crown.feather", "collar.broad", "spots.rosette", "cape.jungle^4" },
	manor = { pal = { c = rgb(90, 60, 90), a = rgb(230, 220, 240), e = rgb(255, 220, 160) }, aura = "mist",
		"collar.ruff", "orbit.candles*5", "keys@hip", "veil" },
	clockwork = { pal = { c = rgb(150, 110, 60), a = rgb(200, 170, 90), e = rgb(140, 230, 255) }, aura = "steam",
		"orbit.gears*5", "core.clock", "pipes", "pendulum^4" },
	roots = { pal = { c = rgb(70, 60, 46), a = rgb(230, 160, 50), e = rgb(255, 200, 90) }, aura = "motes",
		"mask.stone", "orbit.stones*5", "shards.amber@back", "beard.roots^4" },
	warcamp = { pal = { c = rgb(80, 100, 60), a = rgb(150, 40, 30), e = rgb(255, 100, 60) }, aura = "embers",
		"banner.war", "pauldrons.spiked", "helm.great", "weapon.warcleaver" },
	colosseum = { pal = { c = rgb(130, 80, 50), a = rgb(230, 190, 80), e = rgb(255, 210, 120) }, aura = "dust", grand = "cape.royal",
		"crown.laurel", "belt.champion", "offhand.shield", "pauldrons.great^4" },
	drowned = { pal = { c = rgb(60, 90, 100), a = rgb(230, 190, 90), e = rgb(160, 255, 220) }, aura = "bubbles",
		"crown.spiked", "barnacles", "lamps.angler", "orbit.bubbles*4^4" },
	crevasse = { pal = { c = rgb(150, 200, 240), a = rgb(80, 150, 255), e = rgb(220, 250, 255) }, aura = "frost", grand = "orbit.shards*6",
		"core.heart", "crown.ice~1.2", "shards.ice@back" },
	sanctum = { pal = { c = rgb(200, 210, 220), a = rgb(110, 170, 90), e = rgb(220, 240, 255) }, aura = "petals",
		"halo.moon", "wings.leaf", "mask.leaf", "orbit.leaves*5" },
	saltflat = { pal = { c = rgb(220, 214, 196), a = rgb(170, 140, 110), e = rgb(255, 250, 220) }, aura = "sand",
		"spines.salt", "collar.frill", "shards.salt@shoulderR", "eyes.glow" },
	library = { pal = { c = rgb(70, 60, 60), a = rgb(255, 140, 60), e = rgb(255, 180, 90) }, aura = "ash",
		"orbit.pages*6", "offhand.quill", "collar.high", "spectacles^5" },
	citadel = { pal = { c = rgb(210, 226, 240), a = rgb(90, 140, 220), e = rgb(170, 230, 255) }, aura = "frost",
		"crown.silver", "cape.fur", "weapon.icesceptre", "wings.crystal" },
	lavatube = { pal = { c = rgb(74, 50, 44), a = rgb(255, 90, 20), e = rgb(255, 220, 90) }, aura = "embers", grand = "orbit.meteors*5",
		"snout.wyrm", "tail.magma", "spines.lava", "core.rune" },
	cathedral = { pal = { c = rgb(190, 200, 230), a = rgb(255, 140, 200), e = rgb(255, 250, 220) }, aura = "motes",
		"orbit.prisms*6", "halo.rose", "wings.crystal" },
	obsidian = { pal = { c = rgb(40, 34, 44), a = rgb(170, 60, 255), e = rgb(210, 150, 255) }, aura = "void",
		"horns.obsidian", "shards.obsidian@back", "chains", "core.maze" },
	mirror = { pal = { c = rgb(150, 150, 170), a = rgb(220, 224, 236), e = rgb(240, 240, 255) }, aura = "motes",
		"orbit.mirrors*5", "collar.high", "crown.silver", "cape.long" },
	roost = { pal = { c = rgb(150, 90, 60), a = rgb(240, 200, 120), e = rgb(255, 200, 80) }, aura = "leaves",
		"crest.feather", "pack.nest", "collar.feather" },
	skyisle = { pal = { c = rgb(150, 164, 196), a = rgb(255, 210, 80), e = rgb(255, 240, 160) }, aura = "sparks",
		"orbit.clouds*5", "horns.great", "rings" },
	giant = { pal = { c = rgb(190, 150, 120), a = rgb(150, 110, 60), e = rgb(160, 220, 255) }, aura = "dust",
		"crown.iron", "cape.fur", "weapon.pillar", "collar.torc" },
	caldera = { pal = { c = rgb(255, 120, 40), a = rgb(60, 40, 40), e = rgb(255, 240, 180) }, aura = "ash",
		"crown.volcano", "orbit.rocks*6", "bulk.cinder" },
	stormpeak = { pal = { c = rgb(40, 50, 80), a = rgb(150, 210, 255), e = rgb(220, 245, 255) }, aura = "sparks",
		"horns.great", "orbit.sparks*6", "spines.storm" },
	lichtower = { pal = { c = rgb(60, 40, 100), a = rgb(255, 200, 90), e = rgb(160, 230, 255) }, aura = "motes", grand = "halo.ring",
		"orbit.books*6", "hat.wizard", "offhand.orb", "collar.high" },
	bastion = { pal = { c = rgb(120, 50, 40), a = rgb(210, 160, 70), e = rgb(255, 200, 100) }, aura = "embers",
		"plates.brass", "monocle", "wings.brass", "weapon.cane", "crown.coronet" },
	starfall = { pal = { c = rgb(70, 70, 120), a = rgb(255, 230, 140), e = rgb(255, 250, 220) }, aura = "stars",
		"core.star", "orbit.meteors*5", "halo.star" },
	rift = { pal = { c = rgb(30, 20, 40), a = rgb(180, 80, 255), e = rgb(220, 160, 255) }, aura = "void",
		"core.void", "wings.void", "orbit.void*5", "crown.void" },
	celestial = { pal = { c = rgb(186, 180, 160), a = rgb(255, 205, 90), e = rgb(255, 250, 220) }, aura = "stars",
		"wings.seraph", "halo.ring", "rings", "eyes.many" },
	orchard = { pal = { c = rgb(150, 86, 48), a = rgb(206, 58, 48), e = rgb(255, 226, 130) }, aura = "leaves",
		"tusks", "crown.laurel", "flowers.blossoms", "bulk.hump" },
	pantry = { pal = { c = rgb(134, 112, 96), a = rgb(244, 196, 84), e = rgb(255, 236, 170) }, aura = "dust",
		"crown.coronet", "cape.royal", "weapon.ladle", "belt.champion^2" },
	luggage = { pal = { c = rgb(140, 84, 50), a = rgb(200, 156, 84), e = rgb(255, 224, 140) }, aura = "dust",
		"lamps.lantern", "belt.tool", "pack.wares", "chains^2" },
	lilypond = { pal = { c = rgb(96, 140, 84), a = rgb(250, 150, 190), e = rgb(255, 236, 170) }, aura = "bubbles",
		"flowers.lily", "beard.moss", "crown.pearl", "orbit.bubbles*4^2" },
	papergarden = { pal = { c = rgb(236, 226, 204), a = rgb(206, 58, 54), e = rgb(255, 210, 150) }, aura = "petals",
		"orbit.pages*5", "lamps.paper", "collar.ruff" },
	-- (the Night Carnival's come finished, Hunter/CarnivalPack: nothing is put on them, a light and an aura with the rank)
	carnival = { asMade = true, pal = {}, aura = "motes" },
	funfair = { pal = { c = rgb(206, 62, 58), a = rgb(248, 232, 204), e = rgb(255, 224, 140) }, aura = "motes",
		"hat.top", "collar.ruff", "weapon.cane", "lamps.paper" },
	nightschool = { pal = { c = rgb(70, 92, 84), a = rgb(236, 206, 120), e = rgb(255, 240, 200) }, aura = "dust",
		"orbit.books*5", "monocle", "collar.high", "keys@hip" },
	wreck = { pal = { c = rgb(96, 84, 74), a = rgb(206, 160, 84), e = rgb(110, 236, 214) }, aura = "bubbles",
		"barnacles", "lamps.lantern", "chains^2", "beard.moss" },
	opera = { pal = { c = rgb(150, 34, 52), a = rgb(230, 180, 84), e = rgb(255, 226, 170) }, aura = "petals",
		"cape.royal", "mask.porcelain", "crown.coronet", "orbit.pages*4" },
	observatory = { pal = { c = rgb(58, 74, 140), a = rgb(220, 172, 88), e = rgb(170, 214, 255) }, aura = "stars", grand = "orbit.gears*6",
		"halo.ring", "monocle", "core.star", "rings" },
	hourglass = { pal = { c = rgb(196, 160, 110), a = rgb(206, 150, 76), e = rgb(255, 222, 150) }, aura = "dust", grand = "orbit.rocks*6",
		"core.clock", "pendulum", "halo.sun", "chains" },
	leviathan = { pal = { c = rgb(96, 60, 84), a = rgb(222, 206, 180), e = rgb(90, 226, 210) }, aura = "bubbles", grand = "orbit.bubbles*6",
		"core.heart", "spines.bone", "barnacles", "lamps.angler" },
	upturned = { pal = { c = rgb(92, 84, 130), a = rgb(226, 190, 110), e = rgb(255, 224, 160) }, aura = "motes", grand = "orbit.rocks*6",
		"hat.top", "monocle", "keys@hip", "collar.ruff" },
	eclipse = { pal = { c = rgb(60, 44, 52), a = rgb(224, 170, 80), e = rgb(255, 210, 120) }, aura = "embers", grand = "orbit.gears*6",
		"halo.sun", "core.clock", "crown.sun" },
	glasswood = { pal = { c = rgb(130, 180, 196), a = rgb(220, 246, 250), e = rgb(196, 160, 255) }, aura = "sparks", grand = "orbit.shards*6",
		"crest.lightning", "shards.crystal@back", "collar.frill" },
	worldspine = { pal = { c = rgb(222, 208, 180), a = rgb(150, 110, 90), e = rgb(255, 90, 66) }, aura = "dust", grand = "orbit.rocks*6",
		"horns.great", "spines.bone", "chains", "core.void" },
	glasssea = { pal = { c = rgb(66, 80, 130), a = rgb(206, 224, 255), e = rgb(226, 238, 255) }, aura = "stars", grand = "orbit.wisps*6",
		"halo.crescent", "crown.pearl", "weapon.anchor" },
	choir = { pal = { c = rgb(220, 212, 196), a = rgb(226, 178, 84), e = rgb(255, 236, 180) }, aura = "motes", grand = "orbit.pages*6",
		"mask.porcelain", "halo.rose", "cape.long", "crown.coronet" },
	dyingstar = { pal = { c = rgb(255, 170, 80), a = rgb(80, 60, 62), e = rgb(255, 246, 214) }, aura = "embers", grand = "orbit.meteors*6",
		"core.star", "crown.volcano", "bulk.cinder", "halo.flare" },
	kingsroad = { pal = { c = rgb(74, 58, 92), a = rgb(206, 168, 90), e = rgb(200, 130, 255) }, aura = "void", grand = "orbit.candles*6",
		"crown.iron", "cape.royal", "collar.torc", "orbit.wisps*4" },
	firstgate = { pal = { c = rgb(150, 160, 184), a = rgb(80, 160, 255), e = rgb(206, 232, 255) }, aura = "void", grand = "orbit.runes*6",
		"rings", "core.void", "shards.star@back", "horns.great" },
}

-- the mid-bosses (mid_<place>): a smaller look of their own
local MID = {
	cavern = { pal = { c = rgb(92, 96, 90), e = rgb(150, 225, 255) }, "beard.stone", "offhand.lantern" },
	mine = { pal = { c = rgb(200, 120, 60), e = rgb(255, 210, 120) }, "offhand.ledger", "belt.tool", "spectacles" },
	nest = { pal = { c = rgb(90, 70, 50), e = rgb(230, 255, 200) }, "pack.cocoons", "eyes.many" },
	fort = { pal = { c = rgb(90, 116, 64), e = rgb(255, 120, 80) }, "scars", "pauldrons.fur", "offhand.horn" },
	crypt = { pal = { c = rgb(76, 78, 90), e = rgb(190, 255, 230) }, "offhand.shield", "crest.plume", "lamps.candle" },
	ruin = { pal = { c = rgb(40, 120, 110), e = rgb(170, 255, 255) }, "helm.fin", "collar.broad" },
	grove = { pal = { c = rgb(110, 108, 110), e = rgb(255, 220, 120) }, "lamps.lantern", "scars" },
	ice = { pal = { c = rgb(220, 236, 250), e = rgb(200, 245, 255) }, "shards.ice@back", "beard.icicle" },
	forge = { pal = { c = rgb(230, 160, 120), e = rgb(255, 150, 60) }, "beard.flame", "plates.iron" },
	hive = { pal = { c = rgb(130, 60, 30), e = rgb(255, 220, 120) }, "plates.amber", "crest.amber" },
	throne = { pal = { c = rgb(90, 20, 40), e = rgb(255, 90, 60) }, "eyes.visor", "wings.bat" },
	snowfield = { pal = { c = rgb(236, 240, 248), e = rgb(140, 230, 255) }, "cape.fur", "mask.porcelain" },
	ridge = { pal = { c = rgb(30, 50, 100), e = rgb(200, 240, 255) }, "crest.lightning", "rings" },
	lair = { pal = { c = rgb(110, 60, 140), e = rgb(255, 160, 60) }, "pauldrons.great", "cape.ember" },
	toybox = { pal = { c = rgb(150, 160, 190), e = rgb(255, 230, 140) }, "hat.shako", "offhand.drum", "pauldrons.brass" },
	slime = { pal = { c = rgb(90, 200, 110), e = rgb(220, 255, 200) }, "bulk.wobble", "eyes.mono" },
	market = { pal = { c = rgb(140, 120, 80), e = rgb(255, 200, 120) }, "lamps.paper", "hat.wide", "pack.rugs" },
	mushroom = { pal = { c = rgb(190, 170, 150), e = rgb(255, 230, 160) }, "beard.moss", "mushrooms.red", "weapon.cane" },
	den = { pal = { c = rgb(90, 70, 60), e = rgb(255, 160, 80) }, "spines.bone", "collar.spiked" },
	subway = { pal = { c = rgb(120, 130, 140), e = rgb(255, 230, 150) }, "hat.cap", "offhand.lantern", "collar.high" },
	graveyard = { pal = { c = rgb(140, 150, 130), e = rgb(200, 255, 200) }, "weapon.shovel", "hat.straw" },
	bog = { pal = { c = rgb(70, 110, 60), e = rgb(200, 255, 120) }, "beard.moss", "lamps.wisp" },
	coral = { pal = { c = rgb(230, 110, 80), e = rgb(255, 250, 230) }, "shell@back", "barnacles" },
	bamboo = { pal = { c = rgb(40, 40, 50), e = rgb(200, 255, 140) }, "spots.stripes", "mask.cloth" },
	thornmaze = { pal = { c = rgb(80, 120, 50), e = rgb(255, 200, 220) }, "hat.straw", "flowers.blossoms" },
	burrows = { pal = { c = rgb(170, 130, 80), e = rgb(255, 120, 60) }, "plates.iron", "eyes.many" },
	tomb = { pal = { c = rgb(170, 150, 110), e = rgb(255, 220, 120) }, "wraps", "mask.sun" },
	quarry = { pal = { c = rgb(140, 136, 128), e = rgb(255, 200, 100) }, "bulk.stone", "weapon.chisel" },
	jungle = { pal = { c = rgb(70, 140, 90), e = rgb(255, 240, 120) }, "cape.feather", "mask.beak" },
	manor = { pal = { c = rgb(170, 170, 180), e = rgb(255, 230, 200) }, "collar.bowtie", "offhand.tray" },
	clockwork = { pal = { c = rgb(140, 120, 90), e = rgb(140, 230, 255) }, "gears", "eyes.mono" },
	roots = { pal = { c = rgb(80, 60, 40), e = rgb(255, 200, 90) }, "plates.bark", "mushrooms.brown" },
	warcamp = { pal = { c = rgb(110, 130, 70), e = rgb(255, 100, 60) }, "hat.cap", "offhand.horn" },
	colosseum = { pal = { c = rgb(150, 100, 70), e = rgb(255, 210, 120) }, "belt.champion", "chains", "scars" },
	drowned = { pal = { c = rgb(60, 100, 80), e = rgb(160, 255, 220) }, "weapon.anchor", "lamps.lantern" },
	crevasse = { pal = { c = rgb(160, 200, 236), e = rgb(120, 200, 255) }, "tusks", "cape.fur" },
	sanctum = { pal = { c = rgb(230, 200, 170), e = rgb(220, 255, 180) }, "pauldrons.bark", "crest.plume" },
	saltflat = { pal = { c = rgb(240, 230, 210), e = rgb(255, 240, 200) }, "halo.sun", "shards.salt@back" },
	library = { pal = { c = rgb(220, 210, 190), e = rgb(255, 180, 90) }, "offhand.tome", "spectacles", "pack.scrolls" },
	citadel = { pal = { c = rgb(200, 220, 240), e = rgb(140, 230, 255) }, "helm.great", "offhand.shield", "shards.ice@shoulderR" },
	lavatube = { pal = { c = rgb(60, 30, 26), e = rgb(255, 150, 40) }, "spines.lava~1.4", "collar.spiked", "eyes.glow" },
	cathedral = { pal = { c = rgb(220, 210, 240), e = rgb(255, 240, 200) }, "offhand.shield", "helm.great" },
	obsidian = { pal = { c = rgb(60, 40, 50), e = rgb(210, 150, 255) }, "horns.great", "offhand.shield" },
	mirror = { pal = { c = rgb(200, 200, 216), e = rgb(240, 240, 255) }, "plates.mirror", "mask.porcelain" },
	roost = { pal = { c = rgb(190, 50, 30), e = rgb(255, 220, 80) }, "crest.fin", "spines.lava" },
	skyisle = { pal = { c = rgb(100, 140, 170), e = rgb(220, 255, 255) }, "orbit.feathers*4", "crest.plume" },
	giant = { pal = { c = rgb(170, 140, 110), e = rgb(255, 160, 90) }, "weapon.ladle", "hat.chef" },
	caldera = { pal = { c = rgb(128, 120, 116), e = rgb(255, 200, 60) }, "beard.flame", "horns.obsidian", "orbit.flames*3" },
	stormpeak = { pal = { c = rgb(180, 190, 220), e = rgb(170, 230, 255) }, "orbit.sparks*4", "crest.lightning" },
	lichtower = { pal = { c = rgb(210, 200, 180), e = rgb(160, 230, 255) }, "hat.wizard", "offhand.orb" },
	bastion = { pal = { c = rgb(140, 40, 30), e = rgb(255, 200, 100) }, "keys@hip", "plates.bone" },
	starfall = { pal = { c = rgb(120, 120, 200), e = rgb(255, 250, 220) }, "core.star", "shards.star@back" },
	rift = { pal = { c = rgb(40, 30, 60), e = rgb(220, 160, 255) }, "orbit.void*3", "eyes.mono" },
	celestial = { pal = { c = rgb(200, 200, 210), e = rgb(255, 250, 220) }, "halo.ring", "offhand.horn", "wings.feather" },
	orchard = { pal = { c = rgb(210, 140, 60), e = rgb(255, 230, 140) }, "hat.straw", "beard.roots" },
	pantry = { pal = { c = rgb(196, 50, 70), e = rgb(255, 200, 200) }, "hat.chef", "bulk.wobble" },
	luggage = { pal = { c = rgb(60, 92, 116), e = rgb(255, 224, 140) }, "hat.cap", "pack.wares" },
	lilypond = { pal = { c = rgb(90, 150, 170), e = rgb(255, 170, 210) }, "crest.plume", "flowers.lily" },
	papergarden = { pal = { c = rgb(246, 238, 216), e = rgb(255, 150, 120) }, "crest.feather", "lamps.paper" },
	funfair = { pal = { c = rgb(60, 150, 156), e = rgb(255, 230, 160) }, "hat.cap", "belt.tool" },
	carnival = { asMade = true, pal = {} },
	lastshow = { asMade = true, pal = {} },
	nightschool = { pal = { c = rgb(60, 84, 76), e = rgb(255, 244, 210) }, "hat.cap", "orbit.pages*3" },
	wreck = { pal = { c = rgb(84, 92, 96), e = rgb(110, 236, 214) }, "barnacles", "offhand.horn" },
	opera = { pal = { c = rgb(60, 50, 90), e = rgb(255, 226, 170) }, "collar.ruff", "orbit.pages*3" },
	observatory = { pal = { c = rgb(110, 130, 190), e = rgb(200, 226, 255) }, "monocle", "halo.ring" },
	hourglass = { pal = { c = rgb(190, 150, 96), e = rgb(255, 222, 150) }, "pendulum", "helm.great" },
	leviathan = { pal = { c = rgb(110, 90, 70), e = rgb(90, 226, 210) }, "lamps.lantern", "barnacles", "offhand.horn" },
	upturned = { pal = { c = rgb(90, 90, 120), e = rgb(255, 214, 140) }, "lamps.lantern", "hat.top" },
	eclipse = { pal = { c = rgb(90, 60, 56), e = rgb(255, 196, 96) }, "pendulum", "halo.sun" },
	glasswood = { pal = { c = rgb(150, 206, 214), e = rgb(220, 246, 250) }, "weapon.warcleaver", "beard.icicle" },
	worldspine = { pal = { c = rgb(180, 120, 90), e = rgb(255, 96, 70) }, "weapon.pick", "helm.hard", "spines.bone" },
	glasssea = { pal = { c = rgb(80, 90, 130), e = rgb(206, 224, 255) }, "barnacles", "crown.pearl" },
	choir = { pal = { c = rgb(226, 220, 206), e = rgb(255, 224, 160) }, "orbit.pages*4", "collar.ruff" },
	dyingstar = { pal = { c = rgb(120, 80, 70), e = rgb(255, 214, 150) }, "beard.flame", "core.clock" },
	kingsroad = { pal = { c = rgb(90, 40, 66), e = rgb(200, 130, 255) }, "crown.spiked", "cape.royal", "chains" },
	firstgate = { pal = { c = rgb(140, 150, 176), e = rgb(120, 190, 255) }, "keys@hip", "helm.great", "rings" },
}

-- the classic bosses and the story's Gate bosses (their own ids in Bosses.luau)
local BOSS = {
	goblin_chief = { pal = { c = rgb(110, 140, 60), a = rgb(190, 60, 40), e = rgb(255, 220, 80) }, "crown.spiked", "pauldrons.fur" },
	bat_matriarch = { pal = { c = rgb(90, 40, 70), a = rgb(170, 110, 160), e = rgb(255, 150, 200) }, "crown.silver", "eyes.many" },
	kobold_tunnel_boss = { pal = { c = rgb(220, 110, 50), a = rgb(120, 90, 60), e = rgb(255, 220, 120) }, "helm.hard", "pack.cart" },
	brood_mother = { pal = { c = rgb(60, 50, 44), a = rgb(240, 236, 220), e = rgb(255, 120, 120) }, "pack.eggs", "spines.bone" },
	hob_captain = { pal = { c = rgb(140, 120, 70), a = rgb(150, 40, 40), e = rgb(255, 170, 60) }, "helm.great", "cape.royal" },
	bone_captain = { pal = { a = rgb(60, 60, 90), e = rgb(140, 220, 255) }, "crest.plume", "cape.tattered" },
	orc_warlord = { pal = { c = rgb(80, 110, 60), a = rgb(150, 40, 30), e = rgb(255, 80, 60) }, "banner.war", "crown.iron" },
	naga_matriarch = { pal = { c = rgb(30, 90, 110), a = rgb(240, 200, 110), e = rgb(255, 240, 160) }, "collar.broad", "spines.coral" },
	elf_huntmaster = { pal = { c = rgb(230, 196, 160), a = rgb(60, 100, 50), e = rgb(190, 255, 150) }, "horns.antler", "cape.leaf" },
	frost_bear = { pal = { c = rgb(220, 236, 250), a = rgb(120, 190, 250), e = rgb(140, 230, 255) }, "crown.ice", "spines.ice" },
	wraith_lord = { pal = { c = rgb(40, 40, 70), a = rgb(170, 140, 255), e = rgb(200, 180, 255) }, "crown.void", "chains" },
	forge_lord = { pal = { c = rgb(220, 150, 120), a = rgb(255, 120, 40), e = rgb(255, 200, 100) }, "pack.anvil", "beard.flame" },
	golem_lord = { pal = { c = rgb(120, 120, 130), a = rgb(255, 190, 80), e = rgb(255, 200, 100) }, "crown.iron", "core.rune" },
	wyvern_queen = { pal = { c = rgb(90, 130, 80), a = rgb(230, 210, 120), e = rgb(255, 230, 100) }, "crown.spiked", "spines.crystal" },
	ice_elf_warchief = { pal = { c = rgb(200, 220, 240), a = rgb(100, 160, 230), e = rgb(140, 230, 255) }, "banner.frost", "pauldrons.great" },
	hive_matron = { pal = { c = rgb(110, 30, 26), a = rgb(240, 180, 60), e = rgb(255, 220, 120) }, "crown.amber", "wings.insect" },
	dark_matriarch = { pal = { c = rgb(90, 70, 120), a = rgb(170, 60, 210), e = rgb(220, 120, 255) }, "halo.web", "collar.high" },
	dragonkin_tyrant = { pal = { c = rgb(50, 30, 70), a = rgb(255, 140, 60), e = rgb(255, 80, 100) }, "crown.horned", "cape.royal" },
	hollow_king = { pal = { a = rgb(255, 210, 90), e = rgb(255, 70, 70) }, "orbit.void*4", "chains" },
	frost_jarl = { pal = { c = rgb(140, 180, 220), a = rgb(230, 236, 244), e = rgb(140, 230, 255) }, "horns.great", "shards.ice@shoulderR", "shards.ice@shoulderL" },
	lich_archivist = { pal = { c = rgb(40, 40, 60), a = rgb(120, 220, 255), e = rgb(120, 220, 255) }, "spectacles", "pack.scrolls" },
	demon_noble = { pal = { c = rgb(100, 20, 30), a = rgb(255, 200, 90), e = rgb(255, 200, 60) }, "wings.bat", "orbit.flames*4" },
	-- (the high levels' new Gate bosses: Games/BitLeveling/Bosses)
	stormwing_lord = { pal = { c = rgb(40, 50, 90), a = rgb(140, 180, 255), e = rgb(220, 235, 255) }, "crown.spiked", "halo.ring" },
	last_furnace = { pal = { c = rgb(60, 20, 10), a = rgb(255, 150, 40), e = rgb(255, 230, 150) }, "crown.volcano", "orbit.rocks*5" },
	-- (the three sealed Gates' keepers, Games/BitLeveling/Bosses_Trials: the doors, the glass, the thrones)
	trial_boss_1 = { pal = { c = rgb(96, 100, 112), a = rgb(210, 170, 90), e = rgb(120, 210, 255) }, aura = "dust", grand = "orbit.runes*5",
		"offhand.door", "weapon.runehammer", "keys@hip", "pauldrons.great" },
	trial_boss_2 = { pal = { c = rgb(200, 214, 230), a = rgb(110, 130, 190), e = rgb(190, 240, 255) }, aura = "motes", grand = "orbit.mirrors*5",
		"mask.porcelain", "plates.mirror", "offhand.scales", "collar.high" },
	trial_boss_3 = { pal = { c = rgb(64, 54, 78), a = rgb(224, 186, 96), e = rgb(255, 200, 120) }, aura = "embers", grand = "orbit.stones*5",
		"cape.royal", "chains", "halo.sun", "weapon.pillar" },
	last_guest = { asMade = true, pal = {}, aura = "embers" },
	-- (the Measure's own: finished bodies, nothing goes on top: Hunter/Monsters, Games/BitLeveling/Bosses_Measure)
	measure_weigher = { asMade = true, pal = {}, aura = "dust" },
	measure_auditor = { asMade = true, pal = {}, aura = "motes" },
	measure_plumb = { asMade = true, pal = {}, aura = "dust" },
	measure_long = { asMade = true, pal = {}, aura = "motes" },
	measure_crown = { asMade = true, pal = {}, aura = "motes" },
	measure_gatewright = { asMade = true, pal = {}, aura = "dust" },
	measure_end = { asMade = true, pal = {}, aura = "motes" },
	-- (THE SYSTEM, the dungeon beneath: Hunter/SystemKin)
	the_system = { asMade = true, pal = {}, aura = "dust" },
	labyrinth_lord = { pal = { c = rgb(90, 60, 40), a = rgb(200, 170, 110), e = rgb(255, 210, 120) }, "horns.great", "pauldrons.great", "chains" },
	-- the story's Gates
	hc_brassjaw = { pal = { c = rgb(100, 120, 70), a = rgb(30, 30, 40), e = rgb(255, 230, 140) }, "eyes.button", "collar.trinkets", "crest.feather" },
	hc_skrit = { pal = { c = rgb(180, 100, 60), a = rgb(120, 200, 255), e = rgb(150, 225, 255) }, "weapon.crystalpick", "shards.crystal@back" },
	hc_silk_widow = { pal = { c = rgb(40, 34, 40), a = rgb(236, 230, 236), e = rgb(220, 200, 255) }, "halo.web", "crown.silver" },
	hc_bell_warden = { pal = { c = rgb(90, 86, 70), a = rgb(200, 160, 70), e = rgb(255, 220, 140) }, "pack.bell", "cape.long" },
	hc_gral = { pal = { c = rgb(100, 100, 60), a = rgb(170, 40, 30), e = rgb(255, 90, 60) }, "pack.stakes", "helm.great" },
	hc_ilvaren = { pal = { c = rgb(210, 190, 160), a = rgb(80, 120, 60), e = rgb(200, 255, 160) }, "horns.antler", "cape.leaf" },
	hc_white_sow = { pal = { c = rgb(250, 250, 252), a = rgb(200, 220, 236), e = rgb(160, 220, 255) }, "cape.fur", "beard.icicle" },
	hc_hrodmar = { pal = { c = rgb(210, 160, 130), a = rgb(140, 110, 60), e = rgb(255, 210, 120) }, "offhand.ledger", "spectacles", "keys@hip" },
	hc_sivhra = { pal = { c = rgb(40, 120, 90), a = rgb(120, 220, 120), e = rgb(190, 255, 190) }, "halo.ring", "orbit.bubbles*4" },
	hc_vathrek = { pal = { c = rgb(90, 30, 40), a = rgb(230, 200, 140), e = rgb(255, 210, 100) }, "offhand.ledger", "spectacles", "collar.high" },
	hc_hrimgar = { pal = { c = rgb(200, 180, 150), a = rgb(120, 90, 60), e = rgb(160, 220, 255) }, "offhand.door", "crown.iron" },
	hc_warden = { pal = { c = rgb(90, 96, 110), a = rgb(230, 190, 90), e = rgb(255, 220, 140) }, "keys@hip", "orbit.keys*4" },
}
-- (the classic ones' elite pairs sit apart from the hc_ story bosses that share a kind: the
-- classic kobold tunnel-boss, the story's Skrit and the mine's foreman are three looks)

-- the world's story bosses (Games/BitLeveling/Bosses_World: ws_<id>_<e..s>, one look each, grander
-- with the rank like a place's own; no eyes in a recipe, so every rank's ladder shows)
local WORLD_STORY = {
	isle_knight = { pal = { c = rgb(150, 210, 220), a = rgb(230, 250, 255), e = rgb(160, 255, 240) }, aura = "sand", "wings.crystal", "crest.fin" },
	isle_queen = { pal = { c = rgb(200, 220, 230), a = rgb(120, 220, 255), e = rgb(200, 255, 255) }, aura = "motes", "crown.silver", "wings.insect", "pack.eggs" },
	herald = { pal = { c = rgb(50, 30, 60), a = rgb(230, 190, 90), e = rgb(255, 120, 200) }, aura = "void", "banner.war", "helm.great", "offhand.horn" },
	tide = { pal = { c = rgb(30, 60, 90), a = rgb(220, 230, 240), e = rgb(120, 220, 255) }, aura = "bubbles", "crown.pearl", "collar.pearls", "orbit.bubbles*4" },
	stone = { pal = { c = rgb(110, 104, 96), a = rgb(200, 170, 90), e = rgb(255, 190, 90) }, aura = "dust", "crown.iron", "bulk.stone", "weapon.runehammer" },
	thorn = { pal = { c = rgb(70, 90, 50), a = rgb(200, 60, 90), e = rgb(255, 220, 120) }, aura = "petals", "crown.thorn", "cape.briar", "flowers.roses" },
	breaker = { pal = { c = rgb(60, 70, 78), a = rgb(190, 150, 80), e = rgb(120, 220, 230) }, aura = "bubbles", "weapon.anchor", "barnacles", "chains", "plates.iron" },
	echo = { pal = { c = rgb(54, 52, 74), a = rgb(220, 200, 140), e = rgb(150, 210, 255) }, aura = "sparks", "core.clock", "orbit.gears*4", "cape.tattered", "halo.ring" },
	far_ash = { pal = { c = rgb(70, 40, 30), a = rgb(255, 140, 50), e = rgb(255, 230, 140) }, aura = "ash", "crown.volcano", "spines.lava", "bulk.cinder" },
	far_flood = { pal = { c = rgb(40, 80, 70), a = rgb(120, 200, 160), e = rgb(200, 255, 220) }, aura = "bubbles", "crest.fin", "spines.coral", "lamps.angler" },
	far_frost = { pal = { c = rgb(220, 235, 250), a = rgb(140, 200, 255), e = rgb(190, 240, 255) }, aura = "frost", "shards.ice@back", "cape.fur", "collar.spiked" },
	far_sand = { pal = { c = rgb(210, 180, 120), a = rgb(150, 90, 40), e = rgb(255, 220, 120) }, aura = "sand", "shards.salt@back", "crest.amber", "claws.pincer" },
	far_silent = { pal = { c = rgb(70, 70, 90), a = rgb(200, 200, 220), e = rgb(170, 230, 255) }, aura = "mist", "offhand.lantern", "cape.tattered", "halo.crescent" },
	["break"] = { pal = { c = rgb(60, 40, 40), a = rgb(255, 80, 60), e = rgb(255, 120, 80) }, aura = "embers", "chains", "pauldrons.spiked", "core.void" },
}
for id, recipe in WORLD_STORY do
	for _, l in { "e", "d", "c", "b", "a", "s" } do
		BOSS["ws_" .. id .. "_" .. l] = recipe
	end
end
BossLooks.WORLD_STORY = WORLD_STORY

-- the world bosses (server/HunterLive/WorldBoss: "wb_" .. its roster id)
local WORLD = {
	rimeheart = { kind = "frost_giant", name = "Rimeheart", pal = { a = rgb(120, 200, 255), e = rgb(200, 245, 255) }, aura = "frost",
		"core.heart", "shards.ice@shoulderR", "shards.ice@shoulderL", "crown.ice" },
	bastion = { kind = "colossus", name = "Bastion", pal = { a = rgb(120, 200, 255), e = rgb(160, 230, 255) }, aura = "motes",
		"rings", "core.rune", "pauldrons.great" },
	oldcairn = { kind = "stone_giant", name = "Old Cairn", pal = { a = rgb(110, 150, 80), e = rgb(255, 200, 100) }, aura = "dust",
		"bulk.cairn", "beard.moss", "flowers.blossoms" },
	cinderjaw = { kind = "magma_golem", name = "Cinderjaw", pal = { a = rgb(255, 120, 30), e = rgb(255, 230, 120) }, aura = "embers",
		"crown.volcano", "orbit.rocks*5", "maw" },
	ashmaw = { kind = "dragonkin", name = "Ashmaw", pal = { c = rgb(60, 40, 40), a = rgb(255, 120, 40), e = rgb(255, 200, 80) }, aura = "ash",
		"horns.great", "spines.lava", "orbit.flames*5" },
	hollowcoil = { kind = "sand_wyrm", name = "Hollowcoil", pal = { c = rgb(170, 140, 100), a = rgb(230, 210, 170), e = rgb(255, 150, 60) }, aura = "sand",
		"spines.bone", "orbit.rocks*5" },
	-- (what came after them; on the great wide ones no crown or horns, only what goes round them)
	vigil = { kind = "hollow_king", name = "Vigil", pal = { c = rgb(34, 32, 46), a = rgb(206, 196, 236), e = rgb(170, 200, 255) }, aura = "void",
		"crown.void", "halo.crescent", "cape.tattered" },
	arcflash = { kind = "storm_wyvern", name = "Arcflash", pal = { c = rgb(44, 44, 54), a = rgb(255, 224, 110), e = rgb(255, 248, 200) }, aura = "sparks",
		"horns.great", "orbit.sparks*5" },
	vesper = { kind = "threehead_hound", name = "Vesper", pal = { c = rgb(46, 32, 32), a = rgb(255, 112, 48), e = rgb(255, 214, 120) }, aura = "embers",
		"spines.lava", "orbit.flames*4" },
	cathedral = { kind = "sunken_citadel", name = "Salt Cathedral", pal = { a = rgb(206, 230, 220), e = rgb(150, 255, 230) }, aura = "bubbles",
		"orbit.candles*4" },
	tessera = { kind = "prism_mother", name = "Tessera", pal = { a = rgb(184, 220, 255), e = rgb(230, 250, 255) }, aura = "frost",
		"orbit.mirrors*5" },
	kiln = { kind = "furnace_train", name = "Kiln", pal = { a = rgb(255, 130, 50), e = rgb(255, 226, 150) }, aura = "embers",
		"orbit.flames*4" },
	lastwinter = { kind = "winter_packlord", name = "Last Winter", pal = { c = rgb(214, 226, 240), a = rgb(140, 190, 240), e = rgb(200, 240, 255) }, aura = "frost",
		"crown.ice", "cape.fur" },
	-- (the high levels' colossi: server/HunterLive/WorldBoss)
	stormcrown = { kind = "storm_wyvern", name = "Stormcrown", pal = { c = rgb(60, 70, 110), a = rgb(150, 190, 255), e = rgb(230, 240, 255) }, aura = "sparks",
		"crown.spiked", "spines.crystal", "halo.ring" },
	winterjarl = { kind = "frost_giant_jarl", name = "Winterjarl", pal = { a = rgb(200, 230, 255), e = rgb(150, 230, 255) }, aura = "frost",
		"crown.iron", "cape.fur", "beard.icicle" },
	deepcoil = { kind = "abyss_serpent", name = "Deepcoil", pal = { c = rgb(20, 60, 80), a = rgb(60, 200, 190), e = rgb(160, 255, 230) }, aura = "bubbles",
		"spines.coral", "orbit.bubbles*5" },
	oldmarrow = { kind = "bone_drake", name = "Old Marrow", pal = { c = rgb(220, 214, 200), a = rgb(120, 120, 130), e = rgb(200, 255, 220) }, aura = "ash",
		"crown.void", "chains", "orbit.void*3" },
}
-- the four Monarchs of the hourly invasion ("inv_" .. its id): each a person in two forms, with a model
-- of its own (tools/blender/mk_fam_invade.py). All four are made to the Demon Noble's size: 16 to 17
-- studs tall at scale 1. The second form is what the model shows once its Phase is 2 (or Enraged is on).
local INVADER = {
	corrow = { kind = "demon_noble", name = "Corrow", pal = { c = rgb(40, 40, 52), a = rgb(230, 182, 88), e = rgb(255, 220, 130) }, aura = "embers",
		"crown.iron", "cape.royal", "pauldrons.great" },
	isaura = { kind = "demon_noble", name = "Isaura", pal = { c = rgb(214, 224, 238), a = rgb(112, 194, 242), e = rgb(196, 242, 255) }, aura = "frost",
		"crown.ice", "wings.crystal", "shards.ice@back" },
	marrowen = { kind = "demon_noble", name = "Marrowen", pal = { c = rgb(74, 48, 48), a = rgb(172, 30, 46), e = rgb(255, 84, 96) }, aura = "embers",
		"crown.thorn", "cape.briar", "spines.thorn" },
	saverne = { kind = "demon_noble", name = "Saverne", pal = { c = rgb(84, 152, 138), a = rgb(206, 164, 88), e = rgb(150, 244, 232) }, aura = "bubbles",
		"crown.coral", "chains", "barnacles" },
}
BossLooks.PLACE, BossLooks.MID, BossLooks.BOSS, BossLooks.WORLD, BossLooks.INVADER = PLACE, MID, BOSS, WORLD, INVADER

-- ══ THE PIECE LIBRARY ══════════════════════════════════════════════════════════════════
-- Each builder: (L, piece) -> nothing. L: the model and its anchors, the palette (L.c, L.a, L.e),
-- the size it may use (L.u, a fifth of the model's height or length) and its grandeur (L.g).
-- piece: { name, style, at, n, s }.

-- the kit's mesh a piece of only its shape is drawn by, by its name: only where the piece has the
-- mesh's proportions (a spike stands taller than it is wide, a crest is thin across, a leaf thin
-- through). A ring on its side (a halo, a collar) is the kit's ring_x.
local AUTO_ROLE: { [string]: string } = {
	CrownPoint = "spike", Thorn = "spike", Flare = "spike", Shard = "crystal_y", Spine = "spine_y", Tooth = "fang",
	Chain = "chain_v", Crest = "hair_crest", HelmCrest = "hair_crest", HelmFin = "fin", Leaf = "petal", Beard = "beard",
	Helm = "helm_great", Horn = "horn_z",
}
local RING_NAMES = { Halo = true, Collar = true, VoidRing = true }
local function autoRole(name: string, shape: string?, s: Vector3): string?
	if shape == "cyl" then
		local round = math.abs(s.Y - s.Z) <= 0.06 * math.max(s.Y, s.Z)
		return if RING_NAMES[name] and round and s.X <= s.Y * 0.4 then "ring_x" else nil
	end
	local r = if shape == nil then AUTO_ROLE[name] else nil
	if not r then
		return nil
	end
	local fits
	if r == "spike" or r == "crystal_y" or r == "fang" or r == "chain_v" or r == "spine_y" then
		fits = s.Y >= math.max(s.X, s.Z) * 1.4
	elseif r == "hair_crest" or r == "fin" then
		fits = s.X <= math.min(s.Y, s.Z) * 0.6
	elseif r == "petal" then
		fits = s.Y <= math.min(s.X, s.Z) * 0.6 and s.Z >= s.X * 0.9
	elseif r == "horn_z" then
		fits = s.Z >= math.max(s.X, s.Y) * 1.8
		if not fits and s.Y >= math.max(s.X, s.Z) * 1.8 then
			-- (one standing up: the kit's upright horn, its tip curling forward)
			return "horn_y"
		end
	elseif r == "beard" then
		fits = s.Z <= math.min(s.X, s.Y) * 0.6 and s.X >= s.Z * 2
	else
		fits = true
	end
	return if fits then r else nil
end
BossLooks.autoRole = autoRole

-- a new part welded to `host`, at `cf` in the host's space (or nothing, past the budget)
local function put(L: any, host: BasePart, name: string, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?, shape: string?, tr: number?, role: string?): BasePart
	if L.added >= L.budget then
		L.over += 1
		return host
	end
	local p: BasePart
	if shape == "wedge" then
		p = Instance.new("WedgePart")
	else
		local part = Instance.new("Part")
		if shape == "ball" then
			part.Shape = Enum.PartType.Ball
		elseif shape == "cyl" then
			part.Shape = Enum.PartType.Cylinder
		end
		p = part
	end
	p.Name = "Look" .. name
	p.Size = V(math.max(size.X, 0.05), math.max(size.Y, 0.05), math.max(size.Z, 0.05))
	p.CFrame = host.CFrame * cf
	p.Color = color
	p.Material = mat or SMOOTH
	p.Transparency = tr or 0
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.Anchored = false
	p.CastShadow = (tr or 0) < 0.3
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p:SetAttribute("BossPiece", true)
	local own = role or autoRole(name, shape, p.Size)
	local by = L.coverBy
	if by and by.Parent then
		-- (it stands in for a kit-only piece's mesh: hidden when that's drawn, else seen as itself)
		p:SetAttribute("CoveredBy", by.Name)
	elseif own then
		-- (the kit's mesh for it: laid on here when this side has the kit, and by each client that
		-- builds one from data when the server hasn't, client/KitDresser: never left a block)
		p:SetAttribute("MeshRole", own)
	else
		-- (drawn as the part: the kit leaves it be)
		p:SetAttribute("Dressed", true)
	end
	local w = Instance.new("WeldConstraint")
	w.Part0 = host
	w.Part1 = p
	w.Parent = p
	p.Parent = L.model
	L.added += 1
	return p
end

-- an unseen piece only the kit draws (its mesh in place of several parts: a pointed hat, a
-- mushroom's cap); the parts that stand in for it without the kit are handed to `cover`
local function kitOnly(L: any, host: BasePart, name: string, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?, role: string): BasePart
	local p = put(L, host, name, size, cf, color, mat, nil, 1, role)
	if p ~= host then
		p:SetAttribute("KitOnly", true)
	end
	return p
end
-- the pieces `fn` puts stand in for a kit-only one (hidden when its mesh is drawn, else seen)
local function covering(L: any, by: BasePart, fn: () -> ())
	local was = L.coverBy
	L.coverBy = if by:GetAttribute("KitOnly") then by else nil
	local ok, err = pcall(fn)
	L.coverBy = was
	if not ok then
		error(err, 0)
	end
end

-- an unseen hub on a Motor6D named Spin<k> (client/MonsterAnim turns it about its own Y): what's
-- welded to it goes round
local function hub(L: any, host: BasePart, cf: CFrame): BasePart?
	if L.spins >= 8 or L.added >= L.budget then
		L.over += 1
		return nil
	end
	L.spins += 1
	local h = Instance.new("Part")
	h.Name = "LookHub"
	h.Size = V(0.2, 0.2, 0.2)
	h.CFrame = host.CFrame * cf
	h.Transparency = 1
	h.CanCollide = false
	h.CanQuery = false
	h.CanTouch = false
	h.Massless = true
	h:SetAttribute("BossPiece", true)
	h:SetAttribute("Dressed", true)
	local m = Instance.new("Motor6D")
	m.Name = "Spin" .. L.spins .. "Joint"
	m.Part0 = host
	m.Part1 = h
	m.C0 = cf
	m.C1 = CFrame.identity
	m:SetAttribute("BossPiece", true)
	m.Parent = host
	h.Parent = L.model
	L.added += 1
	return h
end

-- a wing of its own on a Motor6D LookWingR / LookWingL (MonsterAnim beats it)
local function wingOn(L: any, host: BasePart, hinge: CFrame, sd: number, size: Vector3, color: Color3, mat: Enum.Material?, tr: number?, role: string?): BasePart?
	if L.added >= L.budget then
		L.over += 1
		return nil
	end
	local hang = CF(sd * size.X / 2, 0, 0)
	local p = put(L, host, "Wing", size, hinge * hang, color, mat, nil, tr, role)
	if p == host then
		return nil
	end
	-- (the weld put made gives way to the joint)
	local w = p:FindFirstChildOfClass("WeldConstraint")
	if w then
		w:Destroy()
	end
	local m = Instance.new("Motor6D")
	m.Name = (if sd > 0 then "LookWingR" else "LookWingL") .. "Joint"
	m.Part0 = host
	m.Part1 = p
	m.C0 = hinge
	m.C1 = hang:Inverse()
	m:SetAttribute("BossPiece", true)
	m.Parent = host
	return p
end

-- a colour by name: the palette's c / a / e, or one of the fixed ones
local NAMED = { gold = GOLD, silver = SILVER, bone = BONE, iron = IRON, dark = DARK, wood = WOOD, brass = BRASS, jade = JADE, amber = AMBER, ice = ICEC, obsidian = OBSID, salt = SALT, coral = CORAL, pearl = PEARL, leaf = LEAF, red = RED, paper = PAPER, stone = STONE, tin = TIN, lava = LAVA }
local function col(L: any, x: any): Color3
	if typeof(x) == "Color3" then
		return x
	end
	if x == "c" then
		return L.c
	elseif x == "a" then
		return L.a
	elseif x == "e" then
		return L.e
	end
	return NAMED[x] or L.a
end

-- where a piece sits: the part, the place on it (+Y pointing away from it), and the part's size
local function frame(L: any, where: string?): (BasePart?, CFrame, Vector3)
	local J, main = L.J, L.main
	local ms = main.Size
	where = where or "back"
	if where == "head" then
		local h = L.head
		return h, CF(0, h.Size.Y / 2, 0), h.Size
	elseif where == "face" then
		local h = L.head
		return h, CF(0, 0, -h.Size.Z / 2) * ANG(-90, 0, 0), h.Size
	elseif where == "back" then
		if L.upright then
			-- (up and back, so what it carries shows over its shoulders)
			return main, CF(0, ms.Y * 0.25, ms.Z / 2) * ANG(35, 0, 0), ms
		end
		return main, CF(0, ms.Y / 2, ms.Z * 0.05), ms
	elseif where == "spine" then
		if L.upright then
			return main, CF(0, ms.Y * 0.05, ms.Z / 2), ms
		end
		return main, CF(0, ms.Y / 2, 0), ms
	elseif where == "chest" then
		if L.upright then
			return main, CF(0, ms.Y * 0.15, -ms.Z / 2) * ANG(-90, 0, 0), ms
		end
		return main, CF(0, 0, -ms.Z / 2) * ANG(-90, 0, 0), ms
	elseif where == "shoulderR" or where == "shoulderL" then
		local sd = if where == "shoulderR" then 1 else -1
		if L.upright then
			return main, CF(sd * ms.X / 2, ms.Y / 2, 0), ms
		end
		return main, CF(sd * ms.X * 0.4, ms.Y / 2, -ms.Z * 0.3), ms
	elseif where == "handR" or where == "handL" then
		local arm = if where == "handR" then J.ArmR else J.ArmL
		if arm then
			return arm, CF(0, -arm.Size.Y / 2, 0), arm.Size
		end
		return nil, CF(), ms
	elseif where == "hip" then
		local r = L.root
		if L.upright and L.biped then
			return r, CF(r.Size.X * 0.45, r.Size.Y * 0.2, -r.Size.Z * 0.2), r.Size
		end
		return main, CF(ms.X * 0.45, 0, 0), ms
	elseif where == "above" then
		return L.root, CF(0, L.top + L.u * 0.5, 0), L.root.Size
	elseif where == "around" then
		return L.root, CF(0, L.mid, 0), L.root.Size
	elseif where == "tail" then
		local t = L.tailTip
		if t then
			return t, CF(0, 0, t.Size.Z / 2) * ANG(90, 0, 0), t.Size
		end
		return nil, CF(), ms
	end
	return main, CF(), ms
end

-- points round a circle of radius R in a frame's flat plane, each turned to face out (-Z outward)
local function around(n: number, R: number, arc: number?, from: number?): { CFrame }
	local out = {}
	for i = 1, n do
		local a = if arc then (from or 0) - arc / 2 + arc * (i - 0.5) / n else (from or 0) + (i - 0.5) / n * math.pi * 2
		table.insert(out, CF(math.sin(a) * R, 0, -math.cos(a) * R) * CFrame.Angles(0, -a, 0))
	end
	return out
end

-- hide the weapon (or shield) the kind holds in this arm: its own replaces it
local WEAPON_PARTS = {
	Club = true, ClubHead = true, Haft = true, PickHead = true, Blade = true, AxeHead = true, HammerHead = true, Shaft = true,
	Point = true, Guard = true, Prongs = true, Grip = true, BowGrip = true, BowLimb = true, String = true, Stock = true, Prod = true,
	Bolt = true, Cord = true, Pouch = true, Whip = true, Shield = true, Scythe = true,
}
local function clearHand(L: any, arm: BasePart)
	local seen = {}
	local function hideFrom(p: BasePart)
		if seen[p] then
			return
		end
		seen[p] = true
		if not p:GetAttribute("LookHidden") then
			p:SetAttribute("LookWasT", p.Transparency)
		end
		p.Transparency = 1
		p:SetAttribute("LookHidden", true)
		for _, x in L.model:GetDescendants() do
			if x:IsA("WeldConstraint") and x.Part0 == p and x.Part1 and not x.Part1:GetAttribute("BossPiece") then
				hideFrom(x.Part1)
			end
		end
	end
	for _, x in L.model:GetDescendants() do
		if x:IsA("WeldConstraint") and x.Part0 == arm and x.Part1 and x.Part1:GetAttribute("KitWeapon") then
			-- (the modelled one: nothing is laid on its sockets any more)
			for _, a in { "MeshRole", "MeshId", "KitWeapon" } do
				x.Part1:SetAttribute(a, nil)
			end
		elseif x:IsA("WeldConstraint") and x.Part0 == arm and x.Part1 and WEAPON_PARTS[x.Part1.Name] then
			hideFrom(x.Part1)
		end
	end
end

local PIECES: { [string]: (any, any) -> () } = {}

-- ── on the head ──────────────────────────────────────────────────────────────────────
local CROWN = {
	spiked = { "gold", "spike", 5 }, coral = { "coral", "branch", 5 }, pearl = { "gold", "pearl", 5 }, thorn = { "wood", "thorn", 6 },
	ice = { "ice", "shard", 5 }, horned = { "dark", "horn", 2 }, sun = { "gold", "disc", 1 }, laurel = { "leaf", "leaf", 6 },
	iron = { "iron", "block", 4 }, feather = { "gold", "feather", 7 }, amber = { "amber", "gem", 4 }, silver = { "silver", "spike", 3 },
	void = { "dark", "shard", 5 }, jelly = { "a", "ball", 4 }, coronet = { "gold", "pearl", 3 }, volcano = { "stone", "cone", 1 },
}
PIECES.crown = function(L, p)
	local host, cf, hs = frame(L, p.at or "head")
	if not host then
		return
	end
	local st = CROWN[p.style or "spiked"] or CROWN.spiked
	local g = L.g * p.s
	local R = math.max(hs.X, hs.Z) * 0.5 * 0.92
	local band = col(L, st[1])
	local mat = if st[1] == "ice" then ICE elseif st[1] == "gold" or st[1] == "iron" or st[1] == "silver" or st[1] == "dark" then METAL else SMOOTH
	local kind = st[2]
	if kind == "cone" then
		-- a crown that is a little volcano: a cone of rock, its crater glowing
		put(L, host, "Crown", V(R * 0.5, R * 1.9, R * 1.9) * g, cf * CF(0, R * 0.25 * g, 0) * ANG(0, 0, 90), col(L, "stone"), ROCK, "cyl", nil, "crown_spiked")
		put(L, host, "Crown", V(R * 0.5, R * 1.3, R * 1.3) * g, cf * CF(0, R * 0.7 * g, 0) * ANG(0, 0, 90), shade(col(L, "stone"), 0.8), ROCK, "cyl")
		put(L, host, "Crater", V(0.15, R * 0.9, R * 0.9) * g, cf * CF(0, R * 0.97 * g, 0) * ANG(0, 0, 90), L.e, NEON, "cyl")
		return
	end
	put(L, host, "Crown", V(R * 2.05, R * 0.34, R * 2.05) * g, cf * CF(0, R * 0.12 * g, 0), band, mat, nil, nil, "crown_spiked")
	local n = p.n or st[3]
	local pts = if kind == "horn" then { CF(R * 0.9, 0, 0) * ANG(0, -90, 0), CF(-R * 0.9, 0, 0) * ANG(0, 90, 0) } elseif kind == "feather" then around(n, R * 0.9, math.pi * 1.2, math.pi) elseif kind == "disc" then { CF(0, 0, -R * 0.5) } else around(n, R * 0.95)
	for i, at in pts do
		local base = cf * CF(0, R * 0.25 * g, 0) * at
		if kind == "spike" then
			put(L, host, "CrownPoint", V(0.22, 0.9, 0.22) * R * g, base * CF(0, R * 0.4 * g, 0) * ANG(-8, 0, 0), band, mat)
		elseif kind == "shard" then
			put(L, host, "CrownPoint", V(0.2, 1.1 + (i % 2) * 0.5, 0.2) * R * g, base * CF(0, R * 0.55 * g, 0) * ANG(-14, 0, 0), if st[1] == "ice" then ICEC else L.e, if st[1] == "ice" then ICE else NEON)
		elseif kind == "branch" then
			local b = put(L, host, "CrownPoint", V(0.18, 0.9, 0.18) * R * g, base * CF(0, R * 0.4 * g, 0) * ANG(-15, 0, 10), band)
			if i % 2 == 1 then
				put(L, b, "CrownPoint", V(0.14, 0.5, 0.14) * R * g, CF(R * 0.15 * g, R * 0.2 * g, 0) * ANG(0, 0, -40), band)
			end
		elseif kind == "pearl" then
			put(L, host, "Pearl", V(0.34, 0.34, 0.34) * R * g, base * CF(0, R * 0.32 * g, 0), PEARL, MAT.SmoothPlastic, "ball")
		elseif kind == "thorn" then
			put(L, host, "Thorn", V(0.14, 0.7, 0.14) * R * g, base * CF(0, R * 0.25 * g, 0) * ANG(-35, 0, (i % 2) * 30 - 15), band, WOODM)
		elseif kind == "horn" then
			put(L, host, "CrownHorn", V(0.3, 1.4, 0.3) * R * g, base * CF(0, R * 0.6 * g, 0) * ANG(-25, 0, 0), band, METAL)
		elseif kind == "leaf" then
			put(L, host, "Leaf", V(0.45, 0.12, 0.7) * R * g, base * CF(0, R * 0.15 * g, 0) * ANG(-50, 0, 0), band, LEAFM)
		elseif kind == "block" then
			put(L, host, "CrownPoint", V(0.4, 0.45, 0.3) * R * g, base * CF(0, R * 0.32 * g, 0), band, METAL)
		elseif kind == "feather" then
			put(L, host, "Feather", V(0.25, 1.5, 0.1) * R * g, base * CF(0, R * 0.7 * g, 0) * ANG(-18, 0, 0), if i % 2 == 0 then L.a else L.e, if i % 2 == 0 then FABRIC else NEON)
		elseif kind == "gem" then
			put(L, host, "Gem", V(0.32, 0.5, 0.32) * R * g, base * CF(0, R * 0.38 * g, 0), L.e, NEON)
		elseif kind == "ball" then
			put(L, host, "Gem", V(0.4, 0.4, 0.4) * R * g, base * CF(0, R * 0.38 * g, 0), L.e, GLASS, "ball", 0.2)
		elseif kind == "disc" then
			put(L, host, "SunDisc", V(0.12, 1.5, 1.5) * R * g, base * CF(0, R * 0.8 * g, 0) * ANG(0, 90, 0), L.e, NEON, "cyl")
		end
	end
end

local HORNS = { ram = { "dark", 1.0, 70 }, great = { "bone", 1.5, 40 }, antler = { "wood", 1.3, 20 }, obsidian = { "obsidian", 1.4, 35 }, crystal = { "e", 1.2, 25 } }
PIECES.horns = function(L, p)
	local host, cf, hs = frame(L, p.at or "head")
	if not host then
		return
	end
	local st = HORNS[p.style or "great"] or HORNS.great
	local g = L.g * p.s
	local w = math.max(hs.X, hs.Z) * 0.5
	local c = col(L, st[1])
	local mat = if p.style == "crystal" then NEON elseif p.style == "obsidian" then GLASS elseif p.style == "antler" then WOODM else SLATE
	for _, sd in { 1, -1 } do
		local base = cf * CF(sd * w * 0.7, -hs.Y * 0.1, w * 0.1) * ANG(0, 0, -sd * st[3])
		local h1 = put(L, host, "Horn", V(0.32, 1.1, 0.32) * w * st[2] * g, base * CF(0, w * 0.5 * st[2] * g, 0), c, mat, nil, nil, "horn_ram")
		put(L, h1, "Horn", V(0.22, 0.9, 0.22) * w * st[2] * g, CF(sd * w * 0.12 * g, w * 0.85 * st[2] * g, -w * 0.05) * ANG(-20, 0, sd * st[3] * 0.7), shade(c, 0.9), mat)
		if p.style == "antler" then
			put(L, h1, "Tine", V(0.15, 0.7, 0.15) * w * g, CF(-sd * w * 0.2 * g, w * 0.4 * g, 0) * ANG(0, 0, sd * 50), c, mat)
		end
	end
end

local HATS = {
	wizard = { "c", 2.4, 1.2 }, witch = { "dark", 2.0, 1.4 }, tricorn = { "dark", 0.5, 1.6 }, wide = { "a", 0.6, 2.2 }, top = { "dark", 1.2, 1.1 },
	hard = { "gold", 0.6, 1.15 }, straw = { "paper", 0.5, 2.4 }, shako = { "red", 1.3, 1.05 }, cap = { "dark", 0.45, 1.1 }, chef = { "paper", 1.1, 1.05 },
	mushroom = { "a", 0.8, 3.0 },
}
PIECES.hat = function(L, p)
	local host, cf, hs = frame(L, "head")
	if not host then
		return
	end
	local st = HATS[p.style or "wizard"] or HATS.wizard
	local g = L.g * p.s
	local w = math.max(hs.X, hs.Z)
	local c = col(L, st[1])
	if p.style == "wizard" then
		c = mix(shade(c, 1.35), L.a, 0.15)
	end
	local h, brim = st[2] * w * 0.5 * g, st[3] * w * 0.5 * g
	local style = p.style
	if style == "wizard" or style == "witch" then
		-- (the kit's pointed hat, its brim drooping and its tip bent over; its tiers without it)
		local whole = kitOnly(L, host, "HatPointed", V(brim * 2, h * 1.05, brim * 2), cf * CF(0, h * 0.5, 0), c, FABRIC, "hat_pointed")
		covering(L, whole, function()
			put(L, host, "HatBrim", V(0.12, brim * 2, brim * 2), cf * CF(0, 0.06, 0) * ANG(0, 0, 90), shade(c, 0.85), FABRIC, "cyl")
			local k = 4
			for i = 1, k do
				local f = 1 - (i - 1) / k
				put(L, host, "Hat", V(w * 0.95 * f * g, h / k, w * 0.95 * f * g), cf * CF((i - 1) * w * 0.04 * g, h / k * (i - 0.5), (i - 1) * w * 0.05 * g) * ANG(i * 4, 0, -i * 3), c, FABRIC)
			end
		end)
		put(L, host, "HatBand", V(w * 1.0 * g, h * 0.08, w * 1.0 * g), cf * CF(0, h * 0.1, 0), L.e, NEON)
	elseif style == "mushroom" then
		-- (the kit's cap, its rim rolled under; two discs and their spots without it)
		local whole = kitOnly(L, host, "MushHat", V(brim * 2.05, h * 1.3, brim * 2.05), cf * CF(0, h * 0.62, 0), c, SMOOTH, "cap_fungal")
		covering(L, whole, function()
			put(L, host, "Cap", V(h, brim * 2, brim * 2), cf * CF(0, h * 0.4, 0) * ANG(0, 0, 90), c, SMOOTH, "cyl")
			put(L, host, "Cap", V(h * 0.7, brim * 1.5, brim * 1.5), cf * CF(0, h * 0.9, 0) * ANG(0, 0, 90), c, SMOOTH, "cyl")
			for _, at in around(5, brim * 0.6) do
				put(L, host, "Spot", V(w * 0.25, 0.1, w * 0.25) * g, cf * CF(0, h * 1.26, 0) * at, PAPER)
			end
		end)
	elseif style == "tricorn" then
		for _, at in around(3, w * 0.45 * g, nil, math.pi) do
			put(L, host, "Hat", V(w * 0.95 * g, h, w * 0.3 * g), cf * CF(0, h * 0.6, 0) * at * ANG(-10, 0, 0), c, FABRIC)
		end
		put(L, host, "Hat", V(w * 0.8 * g, h, w * 0.8 * g), cf * CF(0, h * 0.7, 0), c, FABRIC)
		put(L, host, "HatBand", V(w * 0.3 * g, h * 0.4, 0.1), cf * CF(0, h * 0.8, -w * 0.42 * g), GOLD, METAL)
	elseif style == "hard" then
		put(L, host, "Hat", V(w * 1.05 * g, h, w * 1.05 * g), cf * CF(0, h * 0.45, 0), c, SMOOTH)
		put(L, host, "HatBrim", V(w * 1.2 * g, h * 0.18, w * 1.3 * g), cf * CF(0, h * 0.05, -w * 0.06), shade(c, 0.9), SMOOTH)
		put(L, host, "Lamp", V(w * 0.3 * g, h * 0.45, w * 0.12 * g), cf * CF(0, h * 0.45, -w * 0.55 * g), L.e, NEON)
	elseif style == "shako" or style == "top" or style == "chef" then
		put(L, host, "Hat", V(w * 0.85 * g, h, w * 0.85 * g), cf * CF(0, h * 0.5, 0), c, if style == "chef" then FABRIC else SMOOTH)
		if style ~= "chef" then
			put(L, host, "HatBrim", V(w * (if style == "top" then 1.3 else 0.9) * g, h * 0.1, w * (if style == "top" then 1.3 else 1.05) * g), cf * CF(0, h * 0.05, -w * 0.05), DARK)
			put(L, host, "Plume", V(w * 0.2 * g, h * 0.5, w * 0.2 * g), cf * CF(0, h * 1.15, -w * 0.3 * g), if style == "shako" then GOLD else L.e, if style == "shako" then METAL else NEON)
		else
			put(L, host, "Hat", V(w * 1.1 * g, h * 0.5, w * 1.1 * g), cf * CF(0, h * 1.1, 0), c, FABRIC)
		end
	else -- wide, straw, cap
		local brimW = if style == "cap" then w * 1.1 * g else brim * 2
		put(L, host, "HatBrim", V(brimW, h * 0.2, brimW), cf * CF(0, h * 0.1, if style == "cap" then -w * 0.2 * g else 0), shade(c, 0.9), FABRIC)
		put(L, host, "Hat", V(w * 0.85 * g, h, w * 0.85 * g), cf * CF(0, h * 0.55, 0), c, FABRIC)
		if style == "wide" then
			put(L, host, "HatBand", V(w * 0.88 * g, h * 0.25, w * 0.88 * g), cf * CF(0, h * 0.3, 0), L.e, FABRIC)
		elseif style == "cap" then
			put(L, host, "Badge", V(w * 0.2 * g, w * 0.2 * g, 0.1), cf * CF(0, h * 0.6, -w * 0.43 * g), GOLD, METAL)
		end
	end
end

local HELMS = { great = "iron", fin = "a", leaf = "leaf" }
PIECES.helm = function(L, p)
	local style = p.style or "great"
	if style == "hard" then
		PIECES.hat(L, p)
		return
	end
	local host, cf, hs = frame(L, "head")
	if not host then
		return
	end
	local g = L.g * p.s
	local c = col(L, HELMS[style] or "iron")
	if style == "great" then
		put(L, host, "Helm", V(hs.X * 1.12, hs.Y * 0.9, hs.Z * 1.12) * g, cf * CF(0, -hs.Y * 0.38, 0), c, METAL)
		put(L, host, "Visor", V(hs.X * 0.7, hs.Y * 0.08, 0.1) * g, cf * CF(0, -hs.Y * 0.45, -hs.Z * 0.58 * g), L.e, NEON)
		put(L, host, "HelmCrest", V(hs.X * 0.14, hs.Y * 0.4, hs.Z * 1.0) * g, cf * CF(0, hs.Y * 0.1, 0), shade(c, 1.2), METAL)
	else
		put(L, host, "HelmFin", V(hs.X * 0.12, hs.Y * 0.9, hs.Z * 1.1) * g, cf * CF(0, hs.Y * 0.3, hs.Z * 0.1), c, if style == "leaf" then LEAFM else SMOOTH)
		for _, sd in { 1, -1 } do
			put(L, host, "HelmFin", V(hs.X * 0.08, hs.Y * 0.6, hs.Z * 0.7) * g, cf * CF(sd * hs.X * 0.55, -hs.Y * 0.35, 0) * ANG(0, 0, -sd * 30), c, if style == "leaf" then LEAFM else SMOOTH)
		end
	end
end

local MASKS = { stone = "stone", leaf = "leaf", porcelain = "pearl", cloth = "dark", sun = "gold", beak = "gold" }
PIECES.mask = function(L, p)
	local host, cf, hs = frame(L, "face")
	if not host then
		return
	end
	local g = L.g * p.s
	local c = col(L, MASKS[p.style or "stone"] or "stone")
	local mat = if p.style == "stone" then SLATE elseif p.style == "leaf" then LEAFM elseif p.style == "sun" then METAL else SMOOTH
	if p.style == "cloth" then
		put(L, host, "Mask", V(hs.X * 1.04, 0.1, hs.Y * 0.45) * g, cf * CF(0, 0.04, hs.Y * 0.22), c, FABRIC)
		return
	end
	put(L, host, "Mask", V(hs.X * 0.95, 0.14, hs.Y * 0.95) * g, cf * CF(0, 0.07, 0), c, mat)
	for _, sd in { 1, -1 } do
		put(L, host, "MaskEye", V(hs.X * 0.18, 0.1, hs.Y * 0.1) * g, cf * CF(sd * hs.X * 0.2, 0.15, -hs.Y * 0.12), L.e, NEON)
	end
	if p.style == "sun" then
		for _, at in around(6, hs.X * 0.62 * g) do
			put(L, host, "Ray", V(hs.X * 0.12, 0.08, hs.X * 0.35) * g, cf * CF(0, 0.05, 0) * ANG(90, 0, 0) * at * ANG(-90, 0, 0), GOLD, METAL)
		end
	elseif p.style == "beak" then
		put(L, host, "Beak", V(hs.X * 0.3, hs.Y * 0.6, hs.Y * 0.35) * g, cf * CF(0, hs.Y * 0.3, hs.Y * 0.15), GOLD, METAL, "wedge")
	elseif p.style == "leaf" then
		put(L, host, "Leaf", V(hs.X * 0.5, 0.08, hs.Y * 0.7) * g, cf * CF(hs.X * 0.4, 0.1, -hs.Y * 0.45) * ANG(0, 0, 30), shade(c, 0.9), LEAFM)
	end
end

local CRESTS = { storm = { "e", NEON, 5 }, lightning = { "e", NEON, 3 }, plume = { "a", FABRIC, 3 }, feather = { "a", FABRIC, 5 }, fin = { "a", SMOOTH, 1 }, amber = { "amber", GLASS, 3 }, jade = { "jade", MARBLE, 3 } }
PIECES.crest = function(L, p)
	local host, cf, hs = frame(L, "head")
	if not host then
		return
	end
	local st = CRESTS[p.style or "plume"] or CRESTS.plume
	local g = L.g * p.s
	local c = col(L, st[1])
	local w = math.max(hs.X, hs.Z)
	if p.style == "fin" then
		put(L, host, "Crest", V(w * 0.1, w * 0.9, w * 1.3) * g, cf * CF(0, w * 0.35 * g, w * 0.15), c, st[2])
		return
	end
	for i = 1, st[3] do
		local k = i - (st[3] + 1) / 2
		local h = (if p.style == "lightning" then 1.3 else 1.1) - math.abs(k) * 0.15
		local zig = if p.style == "lightning" or p.style == "storm" then ANG(-35, 0, k * 22) * ANG(0, 0, if i % 2 == 0 then 18 else -18) else ANG(-30 - math.abs(k) * 8, 0, k * 20)
		put(L, host, "Crest", V(w * 0.12, w * h, w * 0.3) * g, cf * CF(k * w * 0.12 * g, w * 0.4 * g, w * 0.1) * zig, if i % 2 == 0 and st[2] == FABRIC then L.e else c, if i % 2 == 0 and st[2] == FABRIC then NEON else st[2])
	end
end

local HALOS = { ring = "e", crescent = "a", moon = "e", rose = "a", star = "e", sun = "e", web = "a", flare = "e", leaf = "a" }
-- a ring of n short bars round a circle of radius R in the (Y, Z) plane of `cf` (a halo that is
-- a ring, not a disc)
-- (a whole ring is the kit's ring on its side, ring_x, where a client has the kit: its bars stand
-- in for it, seen as themselves where none is drawn)
local function ringOf(L: any, h: BasePart, cf: CFrame, R: number, n: number, thick: number, c: Color3, mat: Enum.Material?, tr: number?, from: number?, to: number?, name: string?)
	local a0, a1 = from or 0, to or math.pi * 2
	local step = (a1 - a0) / n
	local len = R * math.abs(step) * 1.08
	local function bars()
		for i = 1, n do
			local a = a0 + step * (i - 0.5)
			put(L, h, name or "Halo", V(thick, len, thick * 1.6), cf * CF(0, math.sin(a) * R, math.cos(a) * R) * ANG(-math.deg(a), 0, 0), c, mat or NEON, nil, tr)
		end
	end
	if from == nil and to == nil and L.added + n < L.budget then
		local d = (R + thick * 0.8) * 2
		local ring = kitOnly(L, h, (name or "Halo") .. "Ring", V(thick * 1.4, d, d), cf, c, mat or NEON, "ring_x")
		if ring ~= h then
			covering(L, ring, bars)
			return
		end
	end
	bars()
end

PIECES.halo = function(L, p)
	local style = p.style or "ring"
	local h = L.head
	local hs = h.Size
	local g = L.g * p.s
	local R = math.max(hs.X, hs.Y, hs.Z) * 0.75 * g
	if style == "flare" then
		R = math.max(R * 1.25, L.u * 0.9 * g)
	end
	-- (behind the head, upright, facing forward)
	local cf = CF(0, hs.Y * 0.35, hs.Z / 2 + R * 0.25) * ANG(0, 90, 0)
	local c = col(L, HALOS[style] or "e")
	local th = math.max(0.12, R * 0.12)
	if style == "ring" then
		ringOf(L, h, cf, R, 10, th, c, NEON, 0.1)
	elseif style == "flare" then
		-- (the top rank's mark: rays of light round the head, past any halo it wears)
		for i = 1, 8 do
			local a = (i - 0.5) / 8 * math.pi * 2
			put(L, h, "Flare", V(th * 0.8, R * 0.55, th * 0.8), cf * CF(0.1, math.sin(a) * R * 1.25, math.cos(a) * R * 1.25) * ANG(-math.deg(a) + 90, 0, 0), c, NEON, nil, 0.2)
		end
	elseif style == "crescent" then
		ringOf(L, h, cf, R * 0.85, 7, th * 1.4, c, NEON, 0.05, math.rad(-110), math.rad(110))
	elseif style == "moon" or style == "sun" then
		put(L, h, "Halo", V(0.1 * g, R * 1.5, R * 1.5), cf, c, NEON, "cyl", 0.25)
		if style == "sun" then
			for i = 1, 8 do
				local a = (i - 1) / 8 * math.pi * 2
				put(L, h, "Ray", V(0.08 * g, R * 0.12, R * 0.5), cf * CF(0, math.sin(a) * R * 1.05, math.cos(a) * R * 1.05) * ANG(-math.deg(a), 0, 0), GOLD, NEON, nil, 0.2)
			end
		else
			put(L, h, "Halo", V(0.14 * g, R * 1.2, R * 1.2), cf * CF(0.06, R * 0.25, R * 0.2), DARK, SMOOTH, "cyl")
		end
	elseif style == "rose" then
		ringOf(L, h, cf, R, 8, th, GOLD, METAL)
		for i = 1, 6 do
			local a = (i - 1) / 6 * math.pi * 2
			put(L, h, "Pane", V(0.1 * g, R * 0.5, R * 0.5), cf * CF(0.06, math.sin(a) * R * 0.55, math.cos(a) * R * 0.55), if i % 2 == 0 then L.a else L.e, NEON, "cyl", 0.15)
		end
	elseif style == "star" then
		put(L, h, "Star", V(0.1 * g, R * 2.2, R * 0.35), cf, c, NEON, nil, 0.1)
		put(L, h, "Star", V(0.1 * g, R * 0.35, R * 2.2), cf, c, NEON, nil, 0.1)
		put(L, h, "Star", V(0.1 * g, R * 1.4, R * 0.3), cf * ANG(45, 0, 0), L.a, NEON, nil, 0.2)
		put(L, h, "Star", V(0.1 * g, R * 1.4, R * 0.3), cf * ANG(-45, 0, 0), L.a, NEON, nil, 0.2)
	elseif style == "web" then
		ringOf(L, h, cf, R, 8, th * 0.6, SILVER, NEON, 0.2)
		for i = 1, 4 do
			put(L, h, "Thread", V(0.06 * g, R * 2.0, 0.06 * g), cf * ANG((i - 1) * 45, 0, 0), SILVER, NEON, nil, 0.2)
		end
	elseif style == "leaf" then
		for i = 1, 6 do
			local a = (i - 1) / 6 * math.pi * 2
			put(L, h, "Leaf", V(0.08 * g, R * 0.6, R * 0.3), cf * CF(0, math.sin(a) * R * 0.8, math.cos(a) * R * 0.8) * ANG(-math.deg(a), 0, 0), if i % 2 == 0 then L.a else LEAF, LEAFM)
		end
	end
end

-- eyes: glow (a halo of light over each eye it has), button, many, mono, visor
PIECES.eyes = function(L, p)
	local style = p.style or "glow"
	local h = L.head
	local hs = h.Size
	local g = L.g * p.s
	local face = CF(0, hs.Y * 0.12, -hs.Z / 2)
	if style == "glow" then
		local n = 0
		for _, x in L.model:GetDescendants() do
			if n < 4 and x:IsA("BasePart") and not x:GetAttribute("BossPiece") and x.Material == NEON and x.Transparency < 0.5 and (x.Name == "Eye" or x.Name == "BigEye") then
				local r = math.max(x.Size.X, x.Size.Y) * 1.4
				put(L, x, "EyeGlow", V(r, r, r), CF(), L.e, NEON, "ball", 0.55)
				n += 1
			end
		end
		if n == 0 then
			for _, sd in { 1, -1 } do
				put(L, h, "EyeGlow", V(hs.X * 0.18, hs.X * 0.18, 0.1) * g, face * CF(sd * hs.X * 0.22, 0, -0.06), L.e, NEON)
			end
		end
	elseif style == "button" then
		for _, sd in { 1, -1 } do
			put(L, h, "Button", V(0.12, hs.X * 0.32, hs.X * 0.32) * g, face * CF(sd * hs.X * 0.22, 0, -0.08) * ANG(0, 90, 0), DARK, SMOOTH, "cyl")
			put(L, h, "Button", V(0.06, hs.X * 0.1, hs.X * 0.1) * g, face * CF(sd * hs.X * 0.22, 0, -0.16) * ANG(0, 90, 0), L.e, NEON, "cyl")
		end
	elseif style == "many" then
		for i = 1, 4 do
			local x = (i - 2.5) * hs.X * 0.18
			put(L, h, "Eye", V(hs.X * 0.13, hs.X * 0.13, hs.X * 0.13) * g, face * CF(x, hs.Y * 0.2 + (i % 2) * hs.Y * 0.08, -0.04), L.e, NEON, "ball")
		end
	elseif style == "mono" then
		put(L, h, "Eye", V(0.15, hs.X * 0.45, hs.X * 0.45) * g, face * CF(0, hs.Y * 0.1, -0.06) * ANG(0, 90, 0), DARK, SMOOTH, "cyl")
		put(L, h, "Eye", V(0.1, hs.X * 0.25, hs.X * 0.25) * g, face * CF(0, hs.Y * 0.1, -0.13) * ANG(0, 90, 0), L.e, NEON, "cyl")
	elseif style == "visor" then
		put(L, h, "Visor", V(hs.X * 1.02, hs.Y * 0.14, 0.1) * g, face * CF(0, 0, -0.05), L.e, NEON)
	end
end

PIECES.spectacles = function(L, p)
	local h = L.head
	local hs = h.Size
	local face = CF(0, hs.Y * 0.12, -hs.Z / 2 - 0.06)
	for _, sd in { 1, -1 } do
		put(L, h, "Lens", V(0.06, hs.X * 0.26, hs.X * 0.26), face * CF(sd * hs.X * 0.22, 0, 0) * ANG(0, 90, 0), GOLD, METAL, "cyl")
	end
	put(L, h, "Bridge", V(hs.X * 0.2, 0.06, 0.06), face, GOLD, METAL)
end
PIECES.monocle = function(L, p)
	local h = L.head
	local hs = h.Size
	put(L, h, "Monocle", V(0.06, hs.X * 0.3, hs.X * 0.3), CF(hs.X * 0.22, hs.Y * 0.12, -hs.Z / 2 - 0.06) * ANG(0, 90, 0), GOLD, METAL, "cyl")
	put(L, h, "Chain", V(0.05, hs.Y * 0.6, 0.05), CF(hs.X * 0.32, -hs.Y * 0.2, -hs.Z / 2 - 0.04), GOLD, METAL)
end
PIECES.scars = function(L, p)
	local h = L.head
	local hs = h.Size
	for _, sd in { 1, -1 } do
		put(L, h, "Scar", V(0.07, hs.Y * 0.55, 0.06), CF(sd * hs.X * 0.18, hs.Y * 0.1, -hs.Z / 2 - 0.02) * ANG(0, 0, sd * 30), rgb(230, 200, 190))
	end
end

local BEARDS = { moss = { "leaf", GRASS }, icicle = { "ice", ICE }, flame = { "lava", NEON }, stone = { "stone", SLATE }, roots = { "wood", WOODM } }
PIECES.beard = function(L, p)
	local h = L.head
	local hs = h.Size
	local st = BEARDS[p.style or "moss"] or BEARDS.moss
	local g = L.g * p.s
	local c = col(L, st[1])
	if p.style == "icicle" or p.style == "roots" then
		for i = 1, 5 do
			local x = (i - 3) * hs.X * 0.18
			put(L, h, "Beard", V(hs.X * 0.12, hs.Y * (0.5 + (i % 2) * 0.3), hs.X * 0.12) * g, CF(x, -hs.Y * 0.6 - (i % 2) * hs.Y * 0.12, -hs.Z * 0.42) * ANG(0, 0, (i - 3) * 6), c, st[2], nil, if p.style == "icicle" then 0.1 else 0)
		end
	else
		put(L, h, "Beard", V(hs.X * 0.85, hs.Y * 0.8, hs.Z * 0.3) * g, CF(0, -hs.Y * 0.55, -hs.Z * 0.42), c, st[2], nil, if p.style == "flame" then 0.15 else 0)
		put(L, h, "Beard", V(hs.X * 0.5, hs.Y * 0.5, hs.Z * 0.25) * g, CF(0, -hs.Y * 1.0, -hs.Z * 0.45), shade(c, 0.9), st[2], nil, if p.style == "flame" then 0.2 else 0)
	end
end

PIECES.tusks = function(L, p)
	local h = L.head
	local hs = h.Size
	local g = L.g * p.s
	for _, sd in { 1, -1 } do
		local t = put(L, h, "Tusk", V(hs.X * 0.14, hs.Y * 0.55, hs.X * 0.14) * g, CF(sd * hs.X * 0.3, -hs.Y * 0.35, -hs.Z * 0.48) * ANG(-15, 0, -sd * 12), BONE)
		put(L, t, "Tusk", V(hs.X * 0.1, hs.Y * 0.35, hs.X * 0.1) * g, CF(0, hs.Y * 0.38 * g, -hs.X * 0.05) * ANG(-25, 0, 0), shade(BONE, 0.95))
	end
end

PIECES.maw = function(L, p)
	local h = L.head
	local hs = h.Size
	local g = L.g * p.s
	local R = math.min(hs.X, hs.Y) * 0.55 * g
	local face = CF(0, 0, -hs.Z / 2 - 0.08) * ANG(0, 90, 0)
	put(L, h, "Maw", V(0.12, R * 2, R * 2), face, rgb(50, 16, 20), SMOOTH, "cyl")
	put(L, h, "MawRim", V(0.16, R * 2.3, R * 2.3), face * CF(0.04, 0, 0), shade(L.c, 0.8), SMOOTH, "cyl")
	for i = 1, 8 do
		local a = (i - 1) / 8 * math.pi * 2
		put(L, h, "Tooth", V(0.3 * R, 0.5 * R, 0.16 * R), CF(math.cos(a) * R * 0.8, math.sin(a) * R * 0.8, -hs.Z / 2 - 0.2) * ANG(0, 0, math.deg(a) + 90), BONE, SMOOTH, "wedge")
	end
end

PIECES.drill = function(L, p)
	local h = L.head
	local hs = h.Size
	local g = L.g * p.s
	local w = math.min(hs.X, hs.Y) * 0.9 * g
	for i = 1, 3 do
		local f = 1 - (i - 1) * 0.3
		put(L, h, "Drill", V(w * 0.55, w * f, w * f), CF(0, hs.Y * 0.1, -hs.Z / 2 - w * 0.28 - (i - 1) * w * 0.5) * ANG(0, 90, 0), if i % 2 == 0 then L.a else IRON, METAL, "cyl")
	end
	put(L, h, "DrillTip", V(w * 0.25, w * 0.25, w * 0.6), CF(0, hs.Y * 0.1, -hs.Z / 2 - w * 1.65), L.e, NEON)
end

-- the front of a locomotive for a head: its boiler front, two lamps, a cowcatcher, a smokestack
PIECES.trainhead = function(L, p)
	local h = L.head
	local hs = h.Size
	local g = L.g * p.s
	local w = math.max(hs.X, hs.Y) * 1.25 * g
	local front = put(L, h, "Engine", V(w, w * 0.9, hs.Z * 1.1), CF(0, hs.Y * 0.15, -hs.Z * 0.1), L.c, METAL)
	put(L, h, "Boiler", V(hs.Z * 0.4, w * 0.75, w * 0.75), CF(0, hs.Y * 0.2, -hs.Z * 0.62) * ANG(0, 90, 0), shade(L.c, 0.8), METAL, "cyl")
	for _, sd in { 1, -1 } do
		put(L, h, "Lamp", V(w * 0.22, w * 0.22, 0.12), CF(sd * w * 0.32, hs.Y * 0.15 + w * 0.22, -hs.Z * 0.66), L.e, NEON)
	end
	put(L, h, "Cowcatcher", V(w * 1.0, w * 0.35, w * 0.4), CF(0, hs.Y * 0.15 - w * 0.48, -hs.Z * 0.62) * ANG(0, 180, 0), L.a, METAL, "wedge")
	put(L, h, "Stack", V(w * 0.5, w * 0.22, w * 0.22), CF(0, hs.Y * 0.15 + w * 0.65, -hs.Z * 0.2) * ANG(0, 0, 90), DARK, METAL, "cyl")
	put(L, h, "Stripe", V(w * 1.02, w * 0.1, hs.Z * 1.12), CF(0, hs.Y * 0.15 - w * 0.12, -hs.Z * 0.1), L.a, METAL)
	local _ = front
end

PIECES.snout = function(L, p)
	-- a wyrm's skull over its head: a long snout, a horned brow, a jaw of teeth
	local h = L.head
	local hs = h.Size
	local g = L.g * p.s
	local w = math.max(hs.X, hs.Z) * g
	put(L, h, "Snout", V(w * 0.7, hs.Y * 0.45, w * 0.9), CF(0, -hs.Y * 0.05, -hs.Z / 2 - w * 0.35), L.c, SLATE)
	put(L, h, "Brow", V(w * 1.05, hs.Y * 0.2, w * 0.5), CF(0, hs.Y * 0.32, -hs.Z * 0.35), shade(L.c, 0.8), SLATE)
	for _, sd in { 1, -1 } do
		put(L, h, "Horn", V(w * 0.15, w * 0.8, w * 0.15), CF(sd * w * 0.38, hs.Y * 0.5, hs.Z * 0.1) * ANG(-50, 0, -sd * 15), L.a, NEON, nil, nil, "horn_ram")
		put(L, h, "Tooth", V(w * 0.08, hs.Y * 0.2, w * 0.08), CF(sd * w * 0.22, -hs.Y * 0.3, -hs.Z / 2 - w * 0.65), BONE)
	end
	put(L, h, "Nostril", V(w * 0.5, hs.Y * 0.08, 0.1), CF(0, hs.Y * 0.1, -hs.Z / 2 - w * 0.81), L.e, NEON)
end

-- ── on the body ──────────────────────────────────────────────────────────────────────
local CORES = { rune = "e", heart = "e", clock = "a", star = "e", void = "e", gem = "e", maze = "a" }
PIECES.core = function(L, p)
	local host, cf, hs = frame(L, p.at or "chest")
	if not host then
		return
	end
	local g = L.g * p.s
	local R = math.min(hs.X * 0.32, hs.Y * 0.32, L.u * 0.55) * g
	local style = p.style or "rune"
	local c = col(L, CORES[style] or "e")
	if style == "heart" then
		put(L, host, "Heart", V(R * 1.6, R * 1.6, R * 1.6), cf * CF(0, R * 0.3, 0), c, NEON, "ball", 0.1, "core_rune")
		for _, at in around(5, R * 0.9) do
			put(L, host, "HeartShard", V(R * 0.25, R * 1.0, R * 0.25), cf * CF(0, R * 0.5, 0) * ANG(-90, 0, 0) * at * ANG(-40, 0, 0), ICEC, ICE)
		end
	elseif style == "clock" then
		put(L, host, "ClockFace", V(0.15 * g, R * 2.2, R * 2.2), cf * CF(0, 0.08, 0) * ANG(0, 0, 90), PAPER, SMOOTH, "cyl", nil, "core_rune")
		put(L, host, "ClockRim", V(0.12 * g, R * 2.5, R * 2.5), cf * ANG(0, 0, 90), BRASS, METAL, "cyl")
		put(L, host, "ClockHand", V(R * 0.12, 0.1, R * 0.9), cf * CF(0, 0.2, -R * 0.35), DARK, METAL)
		put(L, host, "ClockHand", V(R * 0.7, 0.1, R * 0.1), cf * CF(R * 0.3, 0.2, 0), DARK, METAL)
	elseif style == "star" then
		put(L, host, "Star", V(R * 2.4, 0.2 * g, R * 0.4), cf * CF(0, 0.1, 0), c, NEON, nil, nil, "core_rune")
		put(L, host, "Star", V(R * 0.4, 0.2 * g, R * 2.4), cf * CF(0, 0.1, 0), c, NEON)
		put(L, host, "Star", V(R * 0.9, 0.25 * g, R * 0.9), cf * CF(0, 0.12, 0) * ANG(0, 45, 0), L.a, NEON)
	elseif style == "void" then
		put(L, host, "Void", V(R * 1.6, R * 1.6, R * 1.6), cf * CF(0, R * 0.2, 0), rgb(6, 4, 10), SMOOTH, "ball", nil, "core_rune")
		put(L, host, "VoidRing", V(0.12 * g, R * 2.2, R * 2.2), cf * CF(0, R * 0.2, 0) * ANG(0, 0, 90), c, NEON, "cyl", 0.3)
	elseif style == "maze" then
		put(L, host, "Sigil", V(R * 2, 0.12 * g, R * 2), cf * CF(0, 0.06, 0), shade(L.c, 0.7), SLATE, nil, nil, "core_rune")
		for i = 1, 3 do
			put(L, host, "Sigil", V(R * (2.1 - i * 0.5), 0.14 * g, 0.12 * g), cf * CF(0, 0.1, (i - 2) * R * 0.45), c, NEON)
		end
	else -- rune, gem
		put(L, host, "Core", V(R * 1.4, 0.2 * g, R * 1.4), cf * CF(0, 0.1, 0) * ANG(0, 45, 0), c, NEON, nil, nil, "core_rune")
		put(L, host, "CoreFrame", V(R * 1.9, 0.12 * g, R * 1.9), cf * CF(0, 0.04, 0) * ANG(0, 45, 0), if style == "gem" then GOLD else shade(L.c, 0.7), METAL)
	end
end

local PLATES = {
	tin = { "tin", METAL }, jade = { "jade", MARBLE }, brass = { "brass", METAL }, bone = { "bone", SMOOTH }, iron = { "iron", METAL },
	shell = { "coral", MARBLE }, amber = { "amber", GLASS }, bark = { "wood", WOODM }, train = { "a", METAL }, mirror = { "silver", FOIL },
}
PIECES.plates = function(L, p)
	local st = PLATES[p.style or "iron"] or PLATES.iron
	local c = col(L, st[1])
	local g = L.g * p.s
	if p.style == "train" then
		-- along a long body: a plate down each segment, a wheel each side of every other
		for k = 1, 12 do
			local seg = L.J["Seg" .. k]
			if not seg then
				break
			end
			local s = seg.Size
			put(L, seg, "Plate", V(s.X * 1.08, s.Y * 0.2, s.Z * 0.92), CF(0, s.Y * 0.45, 0), if k % 2 == 0 then c else shade(L.c, 1.2), METAL)
			if k % 3 == 1 then
				put(L, seg, "Window", V(s.X * 1.1, s.Y * 0.22, s.Z * 0.45), CF(0, s.Y * 0.15, 0), L.e, NEON, nil, 0.1)
			end
		end
		return
	end
	local host, cf, hs = frame(L, "chest")
	if host then
		put(L, host, "Plate", V(hs.X * 0.85, 0.2 * g, hs.Y * 0.55), cf * CF(0, 0.08, 0), c, st[2])
		put(L, host, "Plate", V(hs.X * 0.6, 0.24 * g, hs.Y * 0.12), cf * CF(0, 0.12, -hs.Y * 0.32), shade(c, 0.85), st[2])
	end
	local bh, bcf, bs = frame(L, "back")
	if bh then
		put(L, bh, "Plate", V(bs.X * 0.85, 0.2 * g, if L.upright then bs.Y * 0.6 else bs.Z * 0.6), bcf * CF(0, 0.08, 0), c, st[2])
	end
	for _, nm in { "ArmR", "ArmL" } do
		local arm = L.J[nm]
		if arm then
			local s = arm.Size
			put(L, arm, "Plate", V(s.X * 1.25, s.Y * 0.35, s.Z * 1.25), CF(0, -s.Y * 0.15, 0), shade(c, 0.95), st[2])
		end
	end
	if p.style == "tin" then
		for _, sd in { 1, -1 } do
			put(L, host or L.main, "Rivet", V(0.25, 0.25, 0.25) * g, cf * CF(sd * hs.X * 0.33, 0.2, -hs.Y * 0.2), GOLD, METAL, "ball")
		end
	end
end

local PAULDRONS = { spiked = "iron", skull = "bone", great = "iron", fur = "paper", brass = "brass", bark = "wood" }
PIECES.pauldrons = function(L, p)
	local style = p.style or "spiked"
	local c = col(L, PAULDRONS[style] or "iron")
	local g = L.g * p.s
	for _, sd in { 1, -1 } do
		local arm = L.J[if sd > 0 then "ArmR" else "ArmL"]
		local host, cf, w
		if arm then
			w = math.max(arm.Size.X, arm.Size.Z)
			host, cf = arm, CF(0, arm.Size.Y / 2 - w * 0.1, 0)
		else
			local f, fcf, fs = frame(L, if sd > 0 then "shoulderR" else "shoulderL")
			host, cf, w = f, fcf, math.min(fs.X, fs.Y) * 0.4
		end
		if host then
			if style == "skull" then
				put(L, host, "Pauldron", V(w * 1.5, w * 0.8, w * 1.5) * g, cf * CF(0, w * 0.2, 0), shade(c, 0.9), SMOOTH, nil, nil, "pauldron_boss")
				put(L, host, "Skull", V(w * 1.1, w * 1.1, w * 1.1) * g, cf * CF(sd * w * 0.3, w * 0.75 * g, 0), c, SMOOTH, "ball")
			elseif style == "fur" then
				put(L, host, "Pauldron", V(w * 2.1, w * 2.1, w * 2.1) * g, cf * CF(0, w * 0.2, 0), c, FABRIC, "ball")
			elseif style == "bark" then
				put(L, host, "Pauldron", V(w * 1.9, w * 0.8, w * 1.9) * g, cf * CF(0, w * 0.3, 0) * ANG(0, 0, -sd * 15), c, WOODM, nil, nil, "pauldron_boss")
				put(L, host, "Leaf", V(w * 0.9, w * 0.15, w * 1.4) * g, cf * CF(sd * w * 0.5, w * 0.8 * g, 0) * ANG(0, 0, -sd * 40), LEAF, LEAFM)
			else
				put(L, host, "Pauldron", V(w * 1.5, w * 0.55, w * 1.5) * g, cf * CF(0, w * 0.2, 0), c, METAL, nil, nil, "pauldron_boss")
				put(L, host, "Pauldron", V(w * 1.25, w * 0.45, w * 1.25) * g, cf * CF(sd * w * 0.1, w * 0.5 * g, 0) * ANG(0, 0, -sd * 12), shade(c, 1.15), METAL)
				if style == "spiked" then
					put(L, host, "Spike", V(w * 0.25, w * 1.3, w * 0.25) * g, cf * CF(sd * w * 0.3, w * 1.4 * g, 0) * ANG(0, 0, -sd * 25), shade(c, 0.7), METAL)
				elseif style == "great" or style == "brass" then
					put(L, host, "Trim", V(w * 1.55, w * 0.15, w * 1.55) * g, cf * CF(0, w * 0.0, 0), if style == "brass" then L.e else L.a, if style == "brass" then NEON else METAL)
				end
			end
		end
	end
end

local CAPES = { royal = "a", tattered = "dark", fur = "paper", briar = "leaf", long = "a", ember = "a", jungle = "a", leaf = "leaf", feather = "a" }
PIECES.cape = function(L, p)
	local style = p.style or "royal"
	local c = col(L, CAPES[style] or "a")
	local g = L.g * p.s
	local main = L.main
	local ms = main.Size
	if not L.upright then
		-- (a beast: a caparison draped over its back, down each side)
		put(L, main, "Caparison", V(ms.X * 1.08, 0.15 * g, ms.Z * 0.7), CF(0, ms.Y / 2 + 0.06, 0), c, FABRIC)
		for _, sd in { 1, -1 } do
			put(L, main, "Caparison", V(0.15 * g, ms.Y * 0.7, ms.Z * 0.7), CF(sd * (ms.X / 2 + 0.06), ms.Y * 0.15, 0), shade(c, 0.9), FABRIC)
		end
		put(L, main, "Trim", V(ms.X * 1.12, 0.12 * g, ms.Z * 0.12), CF(0, ms.Y / 2 + 0.12, -ms.Z * 0.3), L.e, NEON)
		return
	end
	-- (from the shoulders, down the back, to near the ground)
	local top = (main.CFrame * CF(0, ms.Y / 2, ms.Z / 2)).Position
	local rootInv = L.root.CFrame:Inverse()
	local y0 = (rootInv * top).Y
	local len = math.max(ms.Y, (y0 - L.bot) * (if style == "long" or style == "royal" then 0.92 else 0.75))
	local w = ms.X * 1.15
	local tr = if style == "tattered" then 0.15 else 0
	put(L, main, "Cape", V(w, len, 0.14 * g), CF(0, ms.Y / 2 - len / 2, ms.Z / 2 + 0.12) * ANG(4, 0, 0), c, FABRIC, nil, tr)
	if style == "tattered" or style == "briar" or style == "feather" or style == "leaf" then
		for i = 1, 3 do
			put(L, main, "Tatter", V(w * 0.22, len * 0.25, 0.12 * g), CF((i - 2) * w * 0.33, ms.Y / 2 - len - len * 0.08 + (i % 2) * len * 0.06, ms.Z / 2 + 0.15 + len * 0.07), shade(c, 0.85), if style == "feather" then FABRIC elseif style == "tattered" then FABRIC else LEAFM)
		end
	end
	if style == "fur" or style == "royal" then
		put(L, main, "Mantle", V(ms.X * 1.25, ms.Y * 0.2, ms.Z * 1.25), CF(0, ms.Y / 2 - ms.Y * 0.05, 0), if style == "royal" then PAPER else rgb(236, 236, 240), FABRIC)
	elseif style == "ember" then
		put(L, main, "CapeGlow", V(w * 1.01, len * 0.12, 0.16 * g), CF(0, ms.Y / 2 - len * 0.95, ms.Z / 2 + 0.14), L.e, NEON)
	elseif style == "briar" then
		for i = 1, 3 do
			put(L, main, "Rose", V(0.5, 0.5, 0.5) * g * L.u * 0.5, CF((i - 2) * w * 0.3, ms.Y / 2 - len * 0.3 * i, ms.Z / 2 + 0.25), RED, SMOOTH, "ball")
		end
	end
end

local BANNERS = { war = "red", royal = "a", frost = "ice", sun = "gold" }
PIECES.banner = function(L, p)
	local host, cf, hs = frame(L, "spine")
	if not host then
		return
	end
	local g = L.g * p.s
	local u = L.u * g
	local pole = put(L, host, "BannerPole", V(u * 0.16, u * 4.2, u * 0.16), cf * CF(hs.X * 0.3, u * 1.6, u * 0.2), WOOD, WOODM)
	local flag = col(L, BANNERS[p.style or "war"] or "red")
	put(L, pole, "Banner", V(u * 1.4, u * 1.8, u * 0.08), CF(-u * 0.72, u * 1.1, 0), flag, FABRIC)
	put(L, pole, "Sigil", V(u * 0.6, u * 0.6, u * 0.1), CF(-u * 0.72, u * 1.2, 0), L.e, NEON)
	put(L, pole, "BannerTip", V(u * 0.3, u * 0.45, u * 0.3), CF(0, u * 2.2, 0), GOLD, METAL)
end

local WINGS = {
	feather = { "c", FABRIC, 0 }, bat = { "a", SMOOTH, 0.1 }, crystal = { "e", GLASS, 0.3 }, leaf = { "leaf", LEAFM, 0 }, brass = { "brass", METAL, 0 },
	insect = { "ice", GLASS, 0.45 }, ragged = { "dark", FABRIC, 0.2 }, seraph = { "a", GLASS, 0.2 }, void = { "a", NEON, 0.4 }, fin = { "a", SMOOTH, 0.2 },
}
-- (the kit's wing for each style, right and left: in the X-Z plane, the root at the body, the
-- leading edge forward, as the part is; its bone and feathers stand in for the mesh's own)
local WING_ROLE = {
	feather = "wing_feather", seraph = "wing_feather", leaf = "wing_feather", bat = "wing", brass = "wing", fin = "wing",
	ragged = "wing_ragged", void = "wing_ragged", insect = "wing_insect", crystal = "wing_insect",
}
PIECES.wings = function(L, p)
	local style = p.style or "feather"
	local st = WINGS[style] or WINGS.feather
	local c = col(L, st[1])
	local g = L.g * p.s
	local main = L.main
	local ms = main.Size
	local span = math.max(ms.X, L.u) * 1.6 * g
	local chord = span * 0.5
	local pairsN = if style == "seraph" then 3 else 1
	for k = 1, pairsN do
		for _, sd in { 1, -1 } do
			local y = if L.upright then ms.Y * (0.32 - (k - 1) * 0.28) else ms.Y * 0.5
			local z = if L.upright then ms.Z / 2 + 0.1 else ms.Z * (0.05 - (k - 1) * 0.2)
			local hinge = CF(sd * ms.X * 0.2, y, z) * ANG(0, sd * -20, sd * (22 - (k - 2) * 25))
			local size = V(span * (1 - (k - 1) * 0.15), 0.14 * g, chord)
			local role = (WING_ROLE[style] or "wing") .. (if sd > 0 then "_r" else "_l")
			local w
			if k == 1 then
				w = wingOn(L, main, hinge, sd, size, c, st[2], st[3], role)
			else
				w = put(L, main, "Wing", size, hinge * CF(sd * size.X / 2, 0, 0), c, st[2], nil, st[3], role)
			end
			if w and w ~= main and style ~= "seraph" then
				local was = L.coverBy
				L.coverBy = w
				local ok, err = pcall(function()
					put(L, w, "WingBone", V(size.X * 1.02, 0.25 * g, 0.25 * g), CF(0, 0.05, -chord * 0.42), if style == "brass" then GOLD else shade(L.c, 0.7), if style == "brass" then METAL else SMOOTH)
					if style == "feather" or style == "leaf" or style == "crystal" then
						put(L, w, "Feather", V(size.X * 0.55, 0.1 * g, chord * 0.4), CF(sd * size.X * 0.15, -0.04, chord * 0.42), if style == "crystal" then L.a else shade(c, 0.85), st[2], nil, st[3])
					end
				end)
				L.coverBy = was
				if not ok then
					error(err, 0)
				end
			end
		end
	end
end

local SPINES = { bone = "bone", crystal = "e", lava = "lava", salt = "salt", obsidian = "obsidian", ice = "ice", jade = "jade", thorn = "wood", storm = "e", coral = "coral" }
PIECES.spines = function(L, p)
	local style = p.style or "bone"
	local c = col(L, SPINES[style] or "bone")
	local mat = if style == "crystal" or style == "lava" or style == "storm" then NEON elseif style == "ice" then ICE elseif style == "obsidian" then GLASS elseif style == "jade" then MARBLE else SMOOTH
	local g = L.g * p.s
	local n = p.n or 5
	local main = L.main
	local ms = main.Size
	local h = math.max(L.u * 0.7, math.min(ms.X, ms.Y) * 0.35) * g
	for i = 1, n do
		local f = (i - 1) / math.max(1, n - 1)
		local tall = h * (0.7 + 0.5 * math.sin(f * math.pi))
		local cf
		if L.upright then
			cf = CF(0, ms.Y * (0.45 - f * 0.8), ms.Z / 2 + tall * 0.3) * ANG(70, 0, 0)
		else
			cf = CF(0, ms.Y / 2 + tall * 0.35, -ms.Z * 0.4 + f * ms.Z * 0.8) * ANG(-25, 0, 0)
		end
		put(L, main, "Spine", V(h * 0.28, tall, h * 0.5), cf, c, mat, nil, nil, if i == 1 then "spine_ridge" else nil)
	end
end

local SHARDS = { crystal = "e", ice = "ice", amber = "amber", salt = "salt", obsidian = "obsidian", star = "e" }
PIECES.shards = function(L, p)
	local host, cf, hs = frame(L, p.at or "back")
	if not host then
		return
	end
	local style = p.style or "crystal"
	local c = col(L, SHARDS[style] or "e")
	local mat = if style == "ice" then ICE elseif style == "amber" then GLASS elseif style == "obsidian" then GLASS elseif style == "salt" then MARBLE else NEON
	local g = L.g * p.s
	local w = math.max(L.u * 0.5, math.min(hs.X, hs.Z) * 0.3) * g
	local n = p.n or 4
	for i = 1, n do
		local a = (i - 1) / n * math.pi * 2
		local tall = w * (1.6 + (i % 2) * 0.9)
		put(L, host, "Shard", V(w * 0.45, tall, w * 0.45), cf * CF(math.cos(a) * w * 0.5, tall * 0.4, math.sin(a) * w * 0.5) * ANG(math.sin(a) * 25, 0, -math.cos(a) * 25), if i == 1 then L.e else c, if i == 1 and mat ~= NEON then NEON else mat, nil, if mat == GLASS then 0.2 else 0)
	end
end

local ORBIT = {
	books = { "a", SMOOTH, V(0.7, 0.9, 0.25) }, flames = { "e", NEON, V(0.6, 0.6, 0.6), "ball" }, bubbles = { "e", GLASS, V(0.6, 0.6, 0.6), "ball", 0.4 },
	runes = { "e", NEON, V(0.5, 0.7, 0.12) }, gears = { "brass", METAL, V(0.2, 0.9, 0.9), "cyl" }, prisms = { "e", GLASS, V(0.4, 1.0, 0.4), nil, 0.2 },
	leaves = { "leaf", LEAFM, V(0.6, 0.08, 0.4) }, mirrors = { "silver", FOIL, V(0.7, 1.0, 0.1) }, rocks = { "stone", ROCK, V(0.7, 0.7, 0.7), "ball" },
	meteors = { "lava", CRACKED, V(0.7, 0.7, 0.7), "ball" }, sparks = { "e", NEON, V(0.12, 0.8, 0.12) }, clouds = { "paper", SMOOTH, V(1.0, 1.0, 1.0), "ball", 0.35 },
	candles = { "paper", SMOOTH, V(0.25, 0.6, 0.25) }, shards = { "e", NEON, V(0.3, 1.0, 0.3) }, void = { "obsidian", SMOOTH, V(0.6, 0.6, 0.6), "ball" },
	pages = { "paper", SMOOTH, V(0.6, 0.8, 0.05) }, keys = { "gold", METAL, V(0.2, 0.9, 0.12) }, stones = { "stone", SLATE, V(0.6, 0.8, 0.3) },
	silk = { "paper", FABRIC, V(0.5, 0.7, 0.5), "ball" }, spores = { "e", NEON, V(0.3, 0.3, 0.3), "ball", 0.3 }, wisps = { "e", NEON, V(0.4, 0.4, 0.4), "ball", 0.4 },
	feathers = { "a", FABRIC, V(0.2, 0.9, 0.3) },
}
local ORBIT_ROLE = { shards = "crystal_y", prisms = "crystal_y", sparks = "spike", stones = "boulder", feathers = "feather_y", leaves = "petal" }
PIECES.orbit = function(L, p)
	local style = p.style or "shards"
	local st = ORBIT[style] or ORBIT.shards
	local host, cf = frame(L, p.at or "around")
	if not host then
		return
	end
	local g = L.g * p.s
	local n = p.n or 5
	-- (round its body, a little past its shoulders)
	local ms = L.main.Size
	local R = math.max(ms.X, ms.Z) * 0.5 + L.u * 1.25
	local h = hub(L, host, cf * CF(0, L.u * 0.4, 0))
	if not h then
		return
	end
	local size = st[3] * L.u * g * 0.75
	for i, at in around(n, R) do
		local tilt = ANG(0, 0, (i % 2) * 14 - 7) * CF(0, ((i % 3) - 1) * L.u * 0.35, 0)
		local c = col(L, st[1])
		if style == "books" then
			c = if i % 3 == 0 then L.e elseif i % 3 == 1 then L.a else shade(L.c, 1.3)
		end
		local item = put(L, h, "Orbit", size, at * tilt, c, st[2], st[4], st[5], ORBIT_ROLE[style])
		if style == "candles" and item ~= h then
			put(L, item, "Flame", V(0.18, 0.3, 0.18) * L.u * g, CF(0, size.Y * 0.6, 0), L.e, NEON, "ball")
		elseif style == "void" and item ~= h then
			put(L, item, "VoidRing", V(0.05 * g, size.Y * 1.4, size.Y * 1.4), CF() * ANG(0, 0, 30), L.e, NEON, "cyl", 0.3)
		end
	end
end

PIECES.rings = function(L, p)
	-- floating rings round the body, tilted (still: the orbits turn)
	local g = L.g * p.s
	local R = (math.max(math.min(L.W, L.u * 5), L.D * 0.8) * 0.5 + L.u * 0.3) * g
	ringOf(L, L.root, CF(0, L.mid + L.u * 0.4, 0) * ANG(16, 0, 0) * ANG(0, 0, 90), R, 10, math.max(0.15, L.u * 0.12), L.e, NEON, 0.2, nil, nil, "Ring")
end

-- the modelled one (tools/blender/wk_each_m.py, "b_..."): unseen sockets on the hand that holds it, `u`
-- studs to a unit of the design; the pieces put since `before` are its plain blocks (Hunter/Monsters
-- held() does the same for an ordinary monster's)
local HANDS = 0
local MATS: { [string]: Enum.Material } = { blade = METAL, dark = METAL, gold = METAL, cap = METAL, trim = METAL, wood = WOODM, stone = ROCK, ice = ICE, red = FABRIC, grip = FABRIC }
local function modelled(L: any, host: BasePart, style: string, at: CFrame, u: number, before: number)
	local WeaponKit = weaponKit()
	local d = WeaponKit and (WeaponKit.design("mob_b_" .. style) or WeaponKit.design("mob_" .. style))
	if not d then
		return
	end
	local slots = {
		blade = STEEL, dark = IRON, wood = WOOD, trim = GOLD, cap = IRON, grip = DARK, glow = L.e,
		-- (a boss's own colours on what it carries)
		red = if style == "shield" or style == "tome" then L.a else RED,
	}
	HANDS = HANDS % 900 + 1
	local hand = "Kit" .. (HANDS + 90) .. "_"
	local blocks = L.model:GetChildren()
	local lead, most = nil, 0
	for _, m in d.meshes do
		local mat = if m.material == "Neon" then NEON else MATS[m.piece] or SMOOTH
		local c = slots[m.piece] or WeaponKit.colourOf({ colors = slots }, m.colour)
		-- (a socket isn't one more thing to see: not counted)
		local added, budget = L.added, L.budget
		L.budget = added + 1
		local p = put(L, host, "Arm", m.size * u, at * CF(m.at[1] * u, m.at[2] * u, m.at[3] * u), c, mat, nil, 1)
		L.added, L.budget = added, budget
		p.CastShadow = mat ~= NEON
		p:SetAttribute("Dressed", nil)
		p:SetAttribute("CoveredBy", nil)
		p:SetAttribute("MeshRole", m.mesh)
		p:SetAttribute("MeshId", hand .. m.mesh)
		p:SetAttribute("KitWeapon", true)
		local big = m.size.X * m.size.Y + m.size.Y * m.size.Z + m.size.X * m.size.Z
		if big > most then
			lead, most = hand .. m.mesh, big
		end
	end
	for i, p in blocks do
		if i > before and p:IsA("BasePart") and p:GetAttribute("BossPiece") then
			p:SetAttribute("Dressed", nil)
			p:SetAttribute("MeshCover", lead)
			p:SetAttribute("KitBlock", true)
		end
	end
end

-- ── in the hands ─────────────────────────────────────────────────────────────────────
-- (the grip at the hand, the weapon forward and a little up, as Monsters' held())
local TILT = ANG(18, 0, 0)
local function along(cf: CFrame, t: number, y: number?, x: number?): CFrame
	return cf * TILT * CF(x or 0, y or 0, -t)
end
PIECES.weapon = function(L, p)
	local host, cf, hs = frame(L, p.at or "handR")
	if not host then
		-- (no hand: it carries its signature on its back)
		host, cf, hs = frame(L, "back")
		if not host then
			return
		end
		-- (slung up its back, aslant)
		cf = CF(cf.Position) * ANG(0, 0, 25) * ANG(72, 0, 0) * CF(0, 0, L.u * 0.8)
		hs = V(L.u, L.u * 2, L.u)
	else
		clearHand(L, host)
	end
	local g = L.g * p.s
	-- (sized to the arm that holds it, as the kind's own weapons are)
	local u = math.max(hs.Y * 0.5, L.u * 0.6) * g
	local style = p.style or "greatsword"
	local before = #L.model:GetChildren()
	local function shaft(len: number, w: number, c: Color3, m: Enum.Material?)
		return put(L, host, "Shaft", V(w, w, len) * u, along(cf, len * u * 0.35), c, m or WOODM)
	end
	if style == "stalagmite" or style == "iceclub" or style == "pillar" then
		local c = if style == "iceclub" then ICEC elseif style == "pillar" then PAPER else STONE
		local m = if style == "iceclub" then ICE elseif style == "pillar" then MARBLE else ROCK
		shaft(1.6, 0.3, WOOD)
		put(L, host, "Club", V(0.7, 0.7, 2.0) * u, along(cf, 1.9 * u), c, m)
		put(L, host, "Club", V(0.45, 0.45, 0.8) * u, along(cf, 3.1 * u), shade(c, 0.9), m)
		if style ~= "pillar" then
			for _, sd in { 1, -1 } do
				put(L, host, "Crystal", V(0.22, 0.7, 0.22) * u, along(cf, 2.2 * u, 0.35 * u, sd * 0.35 * u) * ANG(0, 0, -sd * 30), L.e, if style == "iceclub" then ICE else NEON)
			end
		else
			put(L, host, "Capital", V(0.95, 0.95, 0.3) * u, along(cf, 2.9 * u), PAPER, MARBLE)
		end
	elseif style == "runehammer" or style == "warcleaver" or style == "pick" or style == "crystalpick" or style == "shovel" or style == "chisel" or style == "ladle" then
		shaft(2.4, 0.22, WOOD)
		if style == "runehammer" then
			put(L, host, "HammerHead", V(0.8, 0.8, 1.3) * u, along(cf, 2.3 * u) * ANG(90, 0, 0), IRON, METAL)
			put(L, host, "Rune", V(0.85, 0.85, 0.2) * u, along(cf, 2.3 * u) * ANG(90, 0, 0), L.e, NEON)
		elseif style == "warcleaver" then
			put(L, host, "Cleaver", V(0.14, 1.6, 1.3) * u, along(cf, 2.0 * u, 0.6 * u), STEEL, METAL)
			put(L, host, "Edge", V(0.16, 0.2, 1.3) * u, along(cf, 2.0 * u, 1.35 * u), L.e, NEON)
		elseif style == "pick" or style == "crystalpick" then
			put(L, host, "PickHead", V(0.22, 2.2, 0.3) * u, along(cf, 2.3 * u), if style == "crystalpick" then L.e else IRON, if style == "crystalpick" then NEON else METAL)
		elseif style == "shovel" then
			put(L, host, "Spade", V(0.8, 0.12, 1.0) * u, along(cf, 2.6 * u), IRON, METAL)
		elseif style == "chisel" then
			put(L, host, "Chisel", V(0.35, 0.35, 1.0) * u, along(cf, 2.3 * u), STEEL, METAL)
		else
			put(L, host, "Ladle", V(0.9, 0.5, 0.9) * u, along(cf, 2.5 * u, -0.1 * u), IRON, METAL, "ball")
		end
	elseif style == "trident" or style == "conch" or style == "flamestaff" or style == "icesceptre" or style == "crook" or style == "cane" or style == "anchor" or style == "glaive" then
		local len = if style == "cane" then 2.2 else 3.6
		shaft(len, 0.18, if style == "flamestaff" then DARK elseif style == "crook" or style == "cane" then GOLD else WOOD, if style == "crook" or style == "cane" then METAL else WOODM)
		local tip = along(cf, len * 0.85 * u)
		if style == "trident" then
			put(L, host, "Prongs", V(0.12, 1.1, 0.9) * u, tip * ANG(-90, 0, 0), GOLD, METAL)
		elseif style == "conch" then
			put(L, host, "Conch", V(0.8, 0.8, 0.8) * u, tip, CORAL, MARBLE, "ball")
			put(L, host, "Conch", V(0.5, 0.5, 0.7) * u, tip * CF(0, 0, -0.5 * u), PEARL, MARBLE)
		elseif style == "flamestaff" then
			put(L, host, "Flame", V(0.7, 0.7, 0.7) * u, tip, L.e, NEON, "ball")
			put(L, host, "Cage", V(0.9, 0.3, 0.9) * u, tip * CF(0, 0, 0.35 * u), GOLD, METAL)
		elseif style == "icesceptre" then
			put(L, host, "Crystal", V(0.4, 0.4, 1.2) * u, tip, ICEC, ICE)
			put(L, host, "Glow", V(0.3, 0.3, 0.3) * u, tip, L.e, NEON, "ball")
		elseif style == "crook" then
			put(L, host, "Crook", V(0.18, 0.18, 0.8) * u, tip * CF(0, 0.3 * u, -0.2 * u) * ANG(60, 0, 0), GOLD, METAL)
			put(L, host, "Crook", V(0.18, 0.18, 0.5) * u, tip * CF(0, 0.55 * u, 0.15 * u) * ANG(-30, 0, 0), L.e, NEON)
		elseif style == "cane" then
			put(L, host, "CaneTop", V(0.4, 0.4, 0.4) * u, tip, L.e, NEON, "ball")
		elseif style == "anchor" then
			put(L, host, "Anchor", V(1.6, 0.25, 0.25) * u, tip * CF(0, 0, 0), IRON, METAL)
			for _, sd in { 1, -1 } do
				put(L, host, "Fluke", V(0.25, 0.25, 0.7) * u, tip * CF(sd * 0.75 * u, 0, 0.25 * u) * ANG(0, -sd * 30, 0), IRON, METAL)
			end
		else
			put(L, host, "Blade", V(0.12, 0.45, 1.6) * u, tip * CF(0, 0.15 * u, -0.5 * u), STEEL, METAL)
		end
	else -- greatsword
		put(L, host, "Blade", V(0.12, 0.55, 3.4) * u, along(cf, 2.2 * u), STEEL, METAL)
		put(L, host, "Guard", V(1.3, 0.15, 0.18) * u, along(cf, 0.4 * u), GOLD, METAL)
		put(L, host, "Edge", V(0.14, 0.15, 3.3) * u, along(cf, 2.2 * u, 0.25 * u), L.e, NEON)
	end
	modelled(L, host, style, cf * TILT * ANG(-90, 0, 0), u, before)
end

local OFFHAND = { "ledger", "lantern", "scales", "shield", "tome", "orb", "quill", "horn", "drum", "tray", "door", "bell" }
PIECES.offhand = function(L, p)
	local host, cf, hs = frame(L, p.at or "handL")
	if not host then
		host, cf, hs = frame(L, "hip")
		if not host then
			return
		end
	else
		clearHand(L, host)
	end
	local g = L.g * p.s
	local u = math.max(hs.Y * 0.4, L.u * 0.5) * g
	local style = p.style or "lantern"
	local before = #L.model:GetChildren()
	local at = cf * CF(0, -0.35 * u, -0.25 * u)
	if style == "ledger" or style == "tome" then
		put(L, host, "Book", V(0.25, 1.1, 0.85) * u, at, if style == "tome" then L.a else rgb(90, 50, 40), SMOOTH)
		put(L, host, "Pages", V(0.27, 1.0, 0.78) * u, at * CF(0, 0, 0.03 * u), PAPER, SMOOTH)
		put(L, host, "Clasp", V(0.3, 0.3, 0.1) * u, at * CF(0, 0, -0.45 * u), L.e, NEON)
	elseif style == "lantern" then
		put(L, host, "Handle", V(0.08, 0.5, 0.08) * u, cf * CF(0, -0.25 * u, 0), DARK, METAL)
		put(L, host, "Lantern", V(0.55, 0.7, 0.55) * u, cf * CF(0, -0.8 * u, 0), DARK, METAL)
		put(L, host, "LanternGlow", V(0.45, 0.5, 0.6) * u, cf * CF(0, -0.8 * u, 0), L.e, NEON)
	elseif style == "scales" then
		put(L, host, "Beam", V(1.3, 0.08, 0.08) * u, cf * CF(0, -0.3 * u, -0.2 * u), GOLD, METAL)
		for _, sd in { 1, -1 } do
			put(L, host, "Pan", V(0.1, 0.5, 0.5) * u, cf * CF(sd * 0.6 * u, -0.75 * u, -0.2 * u) * ANG(0, 0, 90), GOLD, METAL, "cyl")
		end
	elseif style == "shield" or style == "door" then
		local sz = if style == "door" then V(0.25, 2.4, 1.3) else V(0.3, 1.8, 1.4)
		put(L, host, "Shield", sz * u, cf * CF(-0.1 * u, 0.2 * u, -0.45 * u), if style == "door" then WOOD else L.a, if style == "door" then WOODM else METAL)
		put(L, host, "ShieldBoss", V(0.35, 0.6, 0.6) * u, cf * CF(-0.3 * u, 0.2 * u, -0.45 * u), if style == "door" then IRON else L.e, if style == "door" then METAL else NEON, if style == "door" then nil else "ball")
	elseif style == "orb" then
		put(L, host, "Orb", V(0.7, 0.7, 0.7) * u, cf * CF(0, -0.45 * u, -0.2 * u), L.e, NEON, "ball", 0.1)
	elseif style == "quill" then
		put(L, host, "Quill", V(0.08, 1.2, 0.3) * u, cf * CF(0, -0.3 * u, -0.3 * u) * ANG(-30, 0, 0), PAPER, FABRIC)
		put(L, host, "Ink", V(0.1, 0.25, 0.1) * u, cf * CF(0, -0.9 * u, -0.05 * u) * ANG(-30, 0, 0), L.e, NEON)
	elseif style == "horn" then
		put(L, host, "Horn", V(0.3, 0.3, 1.1) * u, at * ANG(0, 20, 0), BONE, SMOOTH)
		put(L, host, "Horn", V(0.45, 0.45, 0.2) * u, at * CF(0.15 * u, 0, -0.6 * u), GOLD, METAL, "cyl")
	elseif style == "drum" then
		put(L, host, "Drum", V(0.6, 0.9, 0.9) * u, at * ANG(0, 0, 90), RED, SMOOTH, "cyl")
		put(L, host, "Drum", V(0.62, 0.92, 0.2) * u, at, GOLD, METAL)
	elseif style == "tray" then
		put(L, host, "Tray", V(1.2, 0.08, 0.8) * u, cf * CF(0, 0.2 * u, -0.6 * u), SILVER, METAL)
		put(L, host, "Cloche", V(0.5, 0.5, 0.5) * u, cf * CF(0, 0.45 * u, -0.6 * u), SILVER, METAL, "ball")
	elseif style == "bell" then
		put(L, host, "Bell", V(0.9, 0.9, 0.9) * u, cf * CF(0, -0.8 * u, 0), BRASS, METAL, "ball")
		put(L, host, "BellMouth", V(0.2, 1.1, 1.1) * u, cf * CF(0, -1.1 * u, 0) * ANG(0, 0, 90), BRASS, METAL, "cyl")
	end
	modelled(L, host, if style == "ledger" then "tome" else style, cf, u, before)
end

-- ── on the back, at the hip, hanging ────────────────────────────────────────────────
PIECES.windkey = function(L, p)
	local host, cf, hs = frame(L, "back")
	if not host then
		return
	end
	local g = L.g * p.s
	local u = math.max(L.u, math.min(hs.X, hs.Y) * 0.4) * g
	local ms = host.Size
	local h = hub(L, host, CF(0, ms.Y * 0.38, ms.Z / 2) * ANG(62, 0, 0))
	if not h then
		return
	end
	put(L, h, "KeyStem", V(0.28, 2.0, 0.28) * u, CF(0, 1.0 * u, 0), BRASS, METAL)
	for _, sd in { 1, -1 } do
		put(L, h, "KeyBow", V(0.2, 1.4, 1.4) * u, CF(0, 2.1 * u, sd * 0.75 * u), BRASS, METAL, "cyl")
	end
	put(L, h, "KeyHub", V(0.5, 0.5, 0.5) * u, CF(0, 2.1 * u, 0), GOLD, METAL, "ball")
end

local PACKS = { wares = "wood", crates = "wood", cart = "iron", anvil = "iron", nest = "wood", cocoons = "paper", scrolls = "paper", rugs = "red", eggs = "pearl", bell = "brass", stakes = "wood" }
PIECES.pack = function(L, p)
	local style = p.style or "crates"
	local host, cf, hs = frame(L, p.at or "back")
	if not host then
		return
	end
	local g = L.g * p.s
	local u = math.max(L.u * 0.8, math.min(hs.X, hs.Y) * 0.35) * g
	local c = col(L, PACKS[style] or "wood")
	-- (level, at the spot: +Z away from the body, turned round for one carried in front)
	local base = CF(cf.Position) * (if p.at == "chest" then ANG(0, 180, 0) else CFrame.identity)
	if style == "wares" then
		put(L, host, "Pack", V(1.6, 2.0, 1.1) * u, base * CF(0, 0.6 * u, 0.55 * u), WOOD, WOODM)
		put(L, host, "Pot", V(0.6, 0.6, 0.6) * u, base * CF(0.6 * u, 1.8 * u, 0.6 * u), L.a, SMOOTH, "ball")
		put(L, host, "Pan", V(0.1, 0.8, 0.8) * u, base * CF(-0.9 * u, 0.8 * u, 0.6 * u) * ANG(0, 0, 90), IRON, METAL, "cyl")
		put(L, host, "Roll", V(1.8, 0.4, 0.4) * u, base * CF(0, 1.75 * u, 0.4 * u) * ANG(0, 0, 0), RED, FABRIC, "cyl")
		put(L, host, "Bottle", V(0.25, 0.5, 0.25) * u, base * CF(-0.5 * u, 1.8 * u, 0.7 * u), L.e, GLASS, nil, 0.2)
	elseif style == "crates" then
		put(L, host, "Crate", V(1.3, 1.0, 0.9) * u, base * CF(0, 0.55 * u, 0.5 * u), c, WOODM)
		put(L, host, "Crate", V(1.0, 0.8, 0.8) * u, base * CF(0.15 * u, 1.45 * u, 0.5 * u) * ANG(0, 12, 0), shade(c, 1.15), WOODM)
		put(L, host, "Strap", V(1.35, 0.15, 0.95) * u, base * CF(0, 0.55 * u, 0.5 * u), DARK, FABRIC)
	elseif style == "cart" then
		put(L, host, "Cart", V(1.6, 1.0, 1.1) * u, base * CF(0, 0.55 * u, 0), c, METAL)
		put(L, host, "Ore", V(1.3, 0.4, 0.9) * u, base * CF(0, 1.1 * u, 0), L.e, NEON)
		for _, sd in { 1, -1 } do
			put(L, host, "Wheel", V(0.2, 0.55, 0.55) * u, base * CF(sd * 0.85 * u, 0.15 * u, 0) * ANG(0, 0, 0), DARK, METAL, "cyl")
		end
	elseif style == "anvil" then
		put(L, host, "Anvil", V(1.6, 0.5, 0.7) * u, base * CF(0, 1.0 * u, 0.4 * u), c, METAL)
		put(L, host, "Anvil", V(0.6, 0.6, 0.5) * u, base * CF(0, 0.5 * u, 0.4 * u), shade(c, 0.8), METAL)
		put(L, host, "Ember", V(1.0, 0.1, 0.4) * u, base * CF(0, 1.27 * u, 0.4 * u), L.e, NEON)
	elseif style == "nest" or style == "eggs" or style == "cocoons" then
		put(L, host, "Nest", V(2.0, 0.6, 1.6) * u, base * CF(0, 0.3 * u, 0), if style == "cocoons" then rgb(200, 196, 186) else WOOD, if style == "nest" then WOODM else FABRIC)
		for i = 1, 3 do
			put(L, host, "Egg", V(0.6, 0.85, 0.6) * u, base * CF((i - 2) * 0.55 * u, 0.75 * u, (i % 2) * 0.2 * u), if style == "nest" then PEARL else c, SMOOTH, "ball")
		end
	elseif style == "scrolls" or style == "stakes" or style == "rugs" then
		put(L, host, "Pack", V(1.2, 1.4, 0.6) * u, base * CF(0, 0.7 * u, 0.3 * u), if style == "stakes" then WOOD else rgb(110, 80, 50), FABRIC)
		for i = 1, 3 do
			local sz = if style == "stakes" then V(0.25, 2.4, 0.25) elseif style == "rugs" then V(0.4, 1.8, 0.4) else V(0.3, 1.2, 0.3)
			put(L, host, "Roll", sz * u, base * CF((i - 2) * 0.4 * u, (1.3 + sz.Y * 0.4) * u, 0.35 * u) * ANG(0, 0, (i - 2) * 12), if style == "rugs" and i == 2 then L.a else c, if style == "stakes" then WOODM else FABRIC, if style == "scrolls" then "cyl" else nil)
		end
	elseif style == "bell" then
		put(L, host, "Yoke", V(1.8, 0.25, 0.25) * u, base * CF(0, 2.0 * u, 0.4 * u), WOOD, WOODM)
		put(L, host, "Bell", V(1.3, 1.3, 1.3) * u, base * CF(0, 1.2 * u, 0.4 * u), c, METAL, "ball")
		put(L, host, "BellMouth", V(0.2, 1.6, 1.6) * u, base * CF(0, 0.6 * u, 0.4 * u) * ANG(0, 0, 90), c, METAL, "cyl")
	end
end

local LAMPS = { lantern = "e", candle = "paper", paper = "red", storm = "e", wisp = "e", rail = "e", angler = "e", crystal = "e" }
PIECES.lamps = function(L, p)
	local style = p.style or "lantern"
	local g = L.g * p.s
	local u = L.u * g
	if style == "angler" then
		-- a lure on a stalk over the head
		local h = L.head
		local stalk = put(L, h, "Stalk", V(0.12, 1.8, 0.12) * u, CF(0, h.Size.Y / 2 + 0.8 * u, -h.Size.Z * 0.2) * ANG(-35, 0, 0), shade(L.c, 0.8))
		put(L, stalk, "Lure", V(0.5, 0.5, 0.5) * u, CF(0, 0.95 * u, 0), L.e, NEON, "ball")
		return
	end
	for _, sd in { 1, -1 } do
		local host, cf = frame(L, if sd > 0 then "shoulderR" else "shoulderL")
		if host then
			if style == "candle" then
				put(L, host, "Candle", V(0.25, 0.7, 0.25) * u, cf * CF(0, 0.35 * u, 0), PAPER)
				put(L, host, "Flame", V(0.2, 0.3, 0.2) * u, cf * CF(0, 0.85 * u, 0), L.e, NEON, "ball")
			elseif style == "wisp" or style == "storm" then
				put(L, host, "Wisp", V(0.4, 0.4, 0.4) * u, cf * CF(sd * 0.3 * u, 0.7 * u, 0), L.e, NEON, "ball", 0.3)
				if style == "storm" then
					put(L, host, "Bolt", V(0.1, 0.9, 0.1) * u, cf * CF(sd * 0.4 * u, 0.4 * u, 0) * ANG(0, 0, sd * 20), L.e, NEON)
				end
			else
				local hook = put(L, host, "Hook", V(0.08, 0.6, 0.08) * u, cf * CF(sd * 0.25 * u, 0.3 * u, 0), DARK, METAL)
				put(L, hook, "Lamp", V(0.45, 0.6, 0.45) * u, CF(0, -0.55 * u, -0.1 * u), if style == "paper" then RED else DARK, if style == "paper" then FABRIC else METAL, nil, if style == "paper" then 0.15 else 0)
				put(L, hook, "LampGlow", V(0.35, 0.45, 0.5) * u, CF(0, -0.55 * u, -0.1 * u), L.e, NEON)
			end
		end
	end
end

PIECES.chains = function(L, p)
	local g = L.g * p.s
	local u = L.u * g
	local hosts = {}
	for _, nm in { "ArmR", "ArmL" } do
		if L.J[nm] then
			table.insert(hosts, L.J[nm])
		end
	end
	if #hosts == 0 then
		table.insert(hosts, L.main)
	end
	for i, host in hosts do
		local s = host.Size
		local base = CF(0, -s.Y * 0.25, 0)
		put(L, host, "Shackle", V(0.3 * u, math.max(s.X, s.Z) * 1.4, math.max(s.X, s.Z) * 1.4), base * ANG(0, 0, 90), IRON, METAL, "cyl")
		for k = 1, 3 do
			put(L, host, "Chain", V(0.15, 0.4, 0.25) * u, base * CF(0, -0.35 * u * k, 0.1 * u) * ANG(0, if k % 2 == 0 then 90 else 0, 0), IRON, METAL)
		end
		local _ = i
	end
end

PIECES.keys = function(L, p)
	local host, cf = frame(L, p.at or "hip")
	if not host then
		return
	end
	local u = L.u * L.g * p.s
	put(L, host, "KeyRing", V(0.1, 0.7, 0.7) * u, cf * CF(0, -0.3 * u, 0) * ANG(0, 90, 0), GOLD, METAL, "cyl")
	for i = 1, 3 do
		put(L, host, "Key", V(0.12, 0.8, 0.08) * u, cf * CF((i - 2) * 0.2 * u, -0.9 * u, 0) * ANG(0, 0, (i - 2) * 15), if i == 2 then L.e else GOLD, if i == 2 then NEON else METAL)
	end
end

local MUSH = { glow = { "e", NEON }, brown = { "wood", SMOOTH }, red = { "red", SMOOTH } }
PIECES.mushrooms = function(L, p)
	local st = MUSH[p.style or "brown"] or MUSH.brown
	local g = L.g * p.s
	local u = L.u * g
	local spots = { "shoulderR", "shoulderL", "back" }
	for i, where in spots do
		local host, cf = frame(L, where)
		if host then
			local sz = (0.6 + (i % 2) * 0.35) * u
			put(L, host, "Stem", V(0.2 * u, sz * 0.7, 0.2 * u), cf * CF(0, sz * 0.3, 0), PAPER)
			local cap = kitOnly(L, host, "MushBloom", V(sz, sz * 0.4, sz), cf * CF(0, sz * 0.72, 0), col(L, st[1]), st[2], "cap_fungal")
			covering(L, cap, function()
				put(L, host, "MushCap", V(sz * 0.35, sz, sz), cf * CF(0, sz * 0.7, 0) * ANG(0, 0, 90), col(L, st[1]), st[2], "cyl")
			end)
		end
	end
end

local FLOWERS = { roses = "red", blossoms = rgb(255, 190, 220), lily = "paper" }
PIECES.flowers = function(L, p)
	local g = L.g * p.s
	local u = L.u * g
	local c = col(L, FLOWERS[p.style or "blossoms"] or "red")
	local host, cf = frame(L, "back")
	local host2, cf2 = frame(L, "shoulderR")
	local spots = {}
	if host then
		table.insert(spots, { host, cf * CF(-0.4 * u, 0.1 * u, 0) })
		table.insert(spots, { host, cf * CF(0.45 * u, 0.1 * u, 0.3 * u) })
	end
	if host2 then
		table.insert(spots, { host2, cf2 })
	end
	for _, s in spots do
		if p.style == "lily" then
			put(L, s[1], "Pad", V(0.1 * u, 1.0 * u, 1.0 * u), s[2] * CF(0, 0.05 * u, 0) * ANG(0, 0, 90), LEAF, LEAFM, "cyl")
		else
			put(L, s[1], "Leaf", V(0.7, 0.08, 0.4) * u, s[2] * CF(0, 0.08 * u, 0) * ANG(0, 30, 0), LEAF, LEAFM)
		end
		put(L, s[1], "Bloom", V(0.32, 0.32, 0.32) * u, s[2] * CF(0, 0.22 * u, 0), c, SMOOTH, "ball")
	end
end

PIECES.wraps = function(L, p)
	local main = L.main
	local ms = main.Size
	local c = rgb(230, 220, 190)
	for i = 1, 3 do
		put(L, main, "Wrap", V(ms.X * 1.06, ms.Y * 0.09, ms.Z * 1.06), CF(0, ms.Y * (0.3 - i * 0.22), 0) * ANG(0, 0, (i - 2) * 14), c, FABRIC)
	end
	for _, nm in { "ArmR", "ArmL", "LegR", "LegL" } do
		local x = L.J[nm]
		if x then
			put(L, x, "Wrap", V(x.Size.X * 1.1, x.Size.Y * 0.18, x.Size.Z * 1.1), CF(0, -x.Size.Y * 0.1, 0) * ANG(0, 0, 10), c, FABRIC)
		end
	end
	put(L, main, "WrapTail", V(ms.X * 0.2, ms.Y * 0.7, 0.08), CF(ms.X * 0.2, -ms.Y * 0.3, -ms.Z / 2 - 0.05) * ANG(0, 0, 8), c, FABRIC)
end

local COLLARS = { high = "a", broad = "gold", ruff = "paper", fur = "paper", pearls = "pearl", feather = "a", spiked = "iron", bone = "bone", torc = "gold", frill = "a", bowtie = "dark", trinkets = "gold", ember = "a" }
PIECES.collar = function(L, p)
	local style = p.style or "high"
	local c = col(L, COLLARS[style] or "a")
	local g = L.g * p.s
	local main = L.main
	local ms = main.Size
	local neck = if L.upright then CF(0, ms.Y / 2, 0) else CF(0, ms.Y * 0.15, -ms.Z / 2)
	local nw = math.max(ms.X, if L.upright then ms.Z else ms.Y) * 0.75
	if style == "high" then
		put(L, main, "Collar", V(nw * 1.5, nw * 0.9 * g, 0.15), neck * CF(0, nw * 0.45 * g, ms.Z * 0.35) * ANG(-15, 0, 0), c, FABRIC)
		for _, sd in { 1, -1 } do
			put(L, main, "Collar", V(0.15, nw * 0.8 * g, nw * 0.6), neck * CF(sd * nw * 0.72, nw * 0.4 * g, ms.Z * 0.15) * ANG(0, 0, -sd * 15), shade(c, 0.85), FABRIC)
		end
	elseif style == "broad" or style == "torc" then
		put(L, main, "Collar", V(0.2 * g, nw * 1.7, nw * 1.7), neck * CF(0, -0.05, 0) * ANG(0, 0, 90), c, METAL, "cyl")
		put(L, main, "Collar", V(0.24 * g, nw * 1.2, nw * 1.2), neck * CF(0, 0.02, 0) * ANG(0, 0, 90), if style == "torc" then shade(c, 0.8) else L.a, METAL, "cyl")
		put(L, main, "Gem", V(0.4, 0.4, 0.4) * g * L.u * 0.6, neck * CF(0, 0, -nw * 0.75), L.e, NEON, "ball")
	elseif style == "ruff" or style == "fur" or style == "feather" or style == "frill" then
		local n = if style == "ruff" then 8 else 6
		for _, at in around(n, nw * 0.6) do
			put(L, main, "Ruff", V(nw * 0.45, nw * 0.25 * g, nw * 0.45), neck * at * ANG(-30, 0, 0), c, if style == "frill" then SMOOTH else FABRIC, if style == "fur" then "ball" else nil)
		end
	elseif style == "pearls" or style == "trinkets" or style == "bone" or style == "spiked" then
		for i, at in around(7, nw * 0.62, math.pi * 1.2) do
			local sz = nw * (if style == "spiked" then 0.14 else 0.2) * g
			put(L, main, "Bead", V(sz, if style == "spiked" then sz * 3 else sz, sz), neck * CF(0, -nw * 0.1, 0) * at * (if style == "spiked" then ANG(-60, 0, 0) else CFrame.identity), if style == "trinkets" and i % 2 == 0 then L.e else c, if style == "trinkets" and i % 2 == 0 then NEON elseif style == "spiked" then METAL else SMOOTH, if style == "spiked" then nil else "ball")
		end
	elseif style == "bowtie" then
		for _, sd in { 1, -1 } do
			put(L, main, "Bowtie", V(nw * 0.35, nw * 0.3, 0.1), neck * CF(sd * nw * 0.18, -nw * 0.1, -ms.Z * 0.52) * ANG(0, 0, sd * 10), c, FABRIC, "wedge")
		end
		put(L, main, "Shirt", V(ms.X * 0.35, ms.Y * 0.5, 0.06), CF(0, ms.Y * 0.2, -ms.Z / 2 - 0.03), PAPER, FABRIC)
	end
end

PIECES.belt = function(L, p)
	local r = L.root
	local rs = r.Size
	local g = L.g * p.s
	if p.style == "tool" then
		put(L, r, "Belt", V(rs.X * 1.1, rs.Y * 0.25, rs.Z * 1.12), CF(0, rs.Y * 0.2, 0), rgb(90, 64, 40), FABRIC)
		for _, sd in { 1, -1 } do
			put(L, r, "Tool", V(0.2, 1.0, 0.2) * L.u * g, CF(sd * rs.X * 0.5, -rs.Y * 0.2, -rs.Z * 0.2) * ANG(0, 0, sd * 15), IRON, METAL)
		end
		return
	end
	put(L, r, "Belt", V(rs.X * 1.1, rs.Y * 0.3, rs.Z * 1.12), CF(0, rs.Y * 0.2, 0), L.a, METAL)
	put(L, r, "Buckle", V(rs.X * 0.5, rs.Y * 0.5, 0.15) * g, CF(0, rs.Y * 0.2, -rs.Z * 0.58), GOLD, METAL)
	put(L, r, "BuckleGem", V(rs.X * 0.18, rs.X * 0.18, 0.1) * g, CF(0, rs.Y * 0.2, -rs.Z * 0.62), L.e, NEON)
end

PIECES.shell = function(L, p)
	local host, cf, hs = frame(L, "back")
	if not host then
		return
	end
	local g = L.g * p.s
	local u = math.max(L.u, math.min(hs.X, hs.Y) * 0.4) * g
	local base = CF(cf.Position)
	put(L, host, "Shell", V(1.6, 1.6, 1.6) * u, base * CF(0, 0, 0.75 * u), CORAL, MARBLE, "ball")
	put(L, host, "Shell", V(1.0, 1.0, 1.0) * u, base * CF(0.45 * u, 0.55 * u, 1.05 * u), shade(CORAL, 1.1), MARBLE, "ball")
	put(L, host, "Shell", V(0.55, 0.55, 0.55) * u, base * CF(0.75 * u, 0.95 * u, 1.2 * u), shade(CORAL, 1.2), MARBLE, "ball")
	put(L, host, "ShellLip", V(0.25 * u, 1.2 * u, 1.2 * u), base * CF(-0.72 * u, -0.05 * u, 0.75 * u), PEARL, MARBLE, "cyl")
	put(L, host, "Pearl", V(0.5, 0.5, 0.5) * u, base * CF(-0.85 * u, -0.05 * u, 0.75 * u), L.e, NEON, "ball")
end

PIECES.barnacles = function(L, p)
	local main = L.main
	local ms = main.Size
	local u = L.u * L.g * p.s
	for i = 1, 5 do
		local a = i * 2.1
		put(L, main, "Barnacle", V(0.35, 0.3, 0.35) * u, CF(math.cos(a) * ms.X * 0.45, ms.Y * (0.4 - i * 0.12), math.sin(a) * ms.Z * 0.45), rgb(210, 204, 190), ROCK, "cyl")
	end
end

PIECES.gears = function(L, p)
	local host, cf = frame(L, "back")
	if not host then
		return
	end
	local u = L.u * L.g * p.s
	for i = 1, 3 do
		local sz = (1.4 - (i - 1) * 0.35) * u
		put(L, host, "Gear", V(0.2 * u, sz, sz), cf * CF((i - 2) * 0.55 * u, sz * 0.3, (i % 2) * 0.4 * u), if i == 2 then L.a else BRASS, METAL, "cyl")
	end
end

PIECES.pipes = function(L, p)
	local host, cf = frame(L, "back")
	if not host then
		return
	end
	local u = L.u * L.g * p.s
	local base = CF(cf.Position)
	for i = 1, 3 do
		local h = (1.6 + (i % 2) * 0.8) * u
		put(L, host, "Pipe", V(0.35, h, 0.35) * V(u, 1, u), base * CF((i - 2) * 0.55 * u, h * 0.5, 0.3 * u), BRASS, METAL)
		put(L, host, "Vent", V(0.45 * u, 0.15 * u, 0.45 * u), base * CF((i - 2) * 0.55 * u, h, 0.3 * u), L.e, NEON)
	end
end

PIECES.pendulum = function(L, p)
	local host, cf = frame(L, "chest")
	if not host then
		return
	end
	local u = L.u * L.g * p.s
	put(L, host, "Rod", V(0.12 * u, 0.1, 1.6 * u), cf * CF(0, 0.1, 0.9 * u), BRASS, METAL)
	put(L, host, "Bob", V(0.15 * u, 0.7 * u, 0.7 * u), cf * CF(0, 0.15, 1.8 * u) * ANG(0, 0, 90), GOLD, METAL, "cyl")
end

PIECES.tail = function(L, p)
	-- a tail of its own from the small of its back (a magma golem's wyrm tail)
	local main = L.main
	local ms = main.Size
	local u = L.u * L.g * p.s
	local prev, at = main, CF(0, -ms.Y * 0.35, ms.Z / 2) * ANG(-30, 0, 0)
	for i = 1, 4 do
		local f = 1 - (i - 1) * 0.2
		local seg = put(L, prev, "Tail", V(0.9 * f, 0.8 * f, 1.4) * u, at * CF(0, 0, 0.6 * u), if i % 2 == 0 then L.c else shade(L.c, 1.2), if p.style == "magma" then CRACKED else SLATE)
		if seg == prev then
			break
		end
		prev = seg
		at = CF(0, 0, 0.6 * u) * ANG(12, 0, 0)
	end
	put(L, prev, "TailTip", V(0.5, 0.5, 0.7) * u, CF(0, 0, 0.9 * u), L.e, NEON)
end

PIECES.spots = function(L, p)
	local main = L.main
	local ms = main.Size
	local stripes = p.style == "stripes"
	for i = 1, 6 do
		local sd = if i % 2 == 0 then 1 else -1
		local z = (math.ceil(i / 2) - 2) * ms.Z * 0.28
		if L.upright then
			z = 0
		end
		put(L, main, "Spot", if stripes then V(0.08, ms.Y * 0.6, ms.Z * 0.1) else V(0.08, ms.Y * 0.2, ms.Y * 0.2), CF(sd * (ms.X / 2 + 0.03), (if L.upright then (math.ceil(i / 2) - 2) * ms.Y * 0.25 else ms.Y * 0.1), z), if stripes then DARK else rgb(50, 36, 26), SMOOTH, if stripes then nil else "cyl")
	end
end

PIECES.bulk = function(L, p)
	-- the body's mass changed with bulk: boulder shoulders, a hump, rubble, a second wobble
	local style = p.style or "shoulders"
	local main = L.main
	local ms = main.Size
	local u = L.u * L.g * p.s
	local c = if style == "cinder" then rgb(40, 32, 30) elseif style == "wobble" then L.c else shade(L.c, 0.9)
	local mat = if style == "wobble" then GLASS elseif style == "cinder" then CRACKED elseif style == "hump" then SMOOTH else ROCK
	if style == "hump" then
		put(L, main, "Hump", V(ms.X * 0.85, ms.Y * 0.55, ms.Z * 0.4), CF(0, ms.Y * 0.5, -ms.Z * 0.18), L.c, mat)
		return
	elseif style == "wobble" then
		put(L, main, "Wobble", V(ms.X * 0.6, ms.X * 0.6, ms.X * 0.6), CF(ms.X * 0.15, ms.Y * 0.55, 0), L.c, GLASS, "ball", 0.25)
		return
	end
	for _, sd in { 1, -1 } do
		local host, cf = frame(L, if sd > 0 then "shoulderR" else "shoulderL")
		if host then
			put(L, host, "Bulk", V(1.0, 0.85, 1.0) * u, cf * CF(-sd * 0.15 * u, 0.2 * u, 0), c, mat, if style == "cairn" or style == "rubble" then "ball" else nil)
			if style == "cairn" or style == "stone" then
				put(L, host, "Bulk", V(0.9, 0.7, 0.9) * u, cf * CF(-sd * 0.1 * u, 1.0 * u, 0) * ANG(0, 30, 0), shade(c, 1.1), mat)
			elseif style == "cinder" then
				put(L, host, "Vent", V(0.5, 0.15, 0.5) * u, cf * CF(-sd * 0.15 * u, 0.82 * u, 0), L.e, NEON)
			end
		end
	end
end

PIECES.claws = function(L, p)
	local g = L.g * p.s
	for _, nm in { "ArmR", "ArmL", "LegR1", "LegL1" } do
		local x = L.J[nm]
		if x and (nm == "ArmR" or nm == "ArmL" or not L.J.ArmR) then
			local s = x.Size
			local w = math.max(s.X, s.Z)
			if p.style == "pincer" then
				clearHand(L, x)
				put(L, x, "Pincer", V(w * 1.4, w * 1.0, w * 2.0) * g, CF(0, -s.Y / 2 - w * 0.4, -w * 0.4), CORAL, MARBLE)
				put(L, x, "Pincer", V(w * 0.6, w * 0.5, w * 1.5) * g, CF(0, -s.Y / 2 - w * 1.0, -w * 0.6) * ANG(-15, 0, 0), shade(CORAL, 0.9), MARBLE)
			else
				for k = -1, 1 do
					put(L, x, "Claw", V(w * 0.15, w * 0.15, w * 0.9) * g, CF(k * w * 0.3, -s.Y / 2 + w * 0.1, -s.Z / 2 - w * 0.35), BONE)
				end
			end
		end
	end
end

PIECES.veil = function(L, p)
	local h = L.head
	local hs = h.Size
	put(L, h, "Veil", V(hs.X * 1.15, hs.Y * 1.3, hs.Z * 1.15), CF(0, -hs.Y * 0.1, 0), rgb(20, 16, 24), FABRIC, nil, 0.55)
	put(L, h, "VeilPin", V(hs.X * 0.25, hs.X * 0.25, hs.X * 0.25), CF(hs.X * 0.35, hs.Y * 0.45, -hs.Z * 0.3), L.e, NEON, "ball")
end

-- ══ THE LADDER, THE PALETTE, THE AURA ════════════════════════════════════════════════
local function parse(spec: string): any
	local name = string.match(spec, "^[%a_]+") or spec
	local p = {
		name = name,
		style = string.match(spec, "^[%a_]+%.([%a_]+)"),
		at = string.match(spec, "@([%a_]+)"),
		n = tonumber(string.match(spec, "%*(%d+)")),
		r = tonumber(string.match(spec, "%^(%d)")) or 0,
		s = tonumber(string.match(spec, "~([%d%.]+)")) or 1,
	}
	p.key = name .. (if p.style then "." .. p.style else "") .. (if p.at then "@" .. p.at else "") .. (if p.n then "*" .. p.n else "")
	return p
end

local AURAS = {
	motes = { NumberRange.new(0.3, 0.6), 6, 2.0 }, embers = { NumberRange.new(0.2, 0.5), 14, 1.6 }, frost = { NumberRange.new(0.3, 0.7), 10, 2.2 },
	spores = { NumberRange.new(0.3, 0.6), 10, 3.0 }, sparks = { NumberRange.new(0.15, 0.35), 18, 0.8 }, mist = { NumberRange.new(1.0, 2.0), 5, 3.0 },
	ash = { NumberRange.new(0.3, 0.7), 12, 2.5 }, bubbles = { NumberRange.new(0.3, 0.6), 8, 2.5 }, petals = { NumberRange.new(0.3, 0.5), 8, 3.0 },
	void = { NumberRange.new(0.5, 1.0), 10, 1.8 }, dust = { NumberRange.new(0.5, 1.0), 6, 2.5 }, steam = { NumberRange.new(0.8, 1.5), 8, 2.0 },
	sand = { NumberRange.new(0.3, 0.6), 10, 2.0 }, leaves = { NumberRange.new(0.3, 0.5), 6, 3.0 }, stars = { NumberRange.new(0.2, 0.4), 10, 2.0 },
}

-- what a recipe comes to at a rank: its pieces (the ladder's with them), in order
local function resolve(recipe: any, rank: number, group: string): { any }
	local out = {}
	local has = {}
	for _, spec in ipairs(recipe) do
		if type(spec) == "string" then
			local p = parse(spec)
			if group == "mid" or p.r <= rank then
				table.insert(out, p)
				has[p.name] = true
			end
		end
	end
	if group == "mid" then
		return out
	end
	if rank >= 2 and not has.eyes then
		table.insert(out, parse("eyes.glow"))
	end
	if rank >= 3 then
		table.insert(out, { name = "light", key = "light", r = 3, s = 1 })
	end
	if rank >= 4 then
		table.insert(out, { name = "aura", key = "aura." .. (recipe.aura or "motes"), style = recipe.aura or "motes", r = 4, s = 1 })
	end
	if rank >= 5 then
		local gp = parse(recipe.grand or (if has.orbit then "halo.ring" else "orbit.shards*5"))
		if gp.name == "halo" and has.halo then
			gp = parse("orbit.shards*5")
		end
		table.insert(out, gp)
	end
	if rank >= 6 then
		table.insert(out, parse("halo.flare"))
	end
	return out
end

-- which recipe an id names, and its group
local function lookup(id: string): (any, string, string?)
	local place, letter = string.match(id, "^tb_(.+)_(%a)$")
	if place and PLACE[place] then
		return PLACE[place], "place", letter
	end
	local mid = string.match(id, "^mid_(.+)$")
	if mid and MID[mid] then
		return MID[mid], "mid"
	end
	local wb = string.match(id, "^wb_(.+)$")
	if wb and WORLD[wb] then
		return WORLD[wb], "world"
	end
	local inv = string.match(id, "^inv_(.+)$")
	if inv and INVADER[inv] then
		return INVADER[inv], "world"
	end
	if BOSS[id] then
		return BOSS[id], if string.sub(id, 1, 3) == "hc_" or string.sub(id, 1, 3) == "ws_" then "story" else "classic"
	end
	return nil, "unknown"
end

-- a boss nobody wrote a look for: one made from its id, the same every time
local POOL_A = { "crown.spiked", "horns.ram", "crown.iron", "horns.great", "crown.silver", "hat.top", "helm.great", "crest.plume" }
local POOL_B = { "cape.royal", "pauldrons.spiked", "shards.crystal@back", "spines.bone", "collar.high", "plates.iron", "wings.bat", "core.rune" }
local function made(id: string): any
	local h = 0
	for i = 1, #id do
		h = (h * 31 + string.byte(id, i)) % 2147483647
	end
	local hue = (h % 360) / 360
	return {
		pal = { a = Color3.fromHSV(hue, 0.6, 0.85), e = Color3.fromHSV(hue, 0.35, 1) },
		POOL_A[h % #POOL_A + 1],
		POOL_B[(h // 7) % #POOL_B + 1],
	}
end

-- every shade of `from` (the same colour, lighter or darker) becomes that shade of `to`
local function shadeOf(p: Color3, from: Color3): number?
	local bb = from.R * from.R + from.G * from.G + from.B * from.B
	if bb < 0.01 then
		return nil
	end
	local f = (p.R * from.R + p.G * from.G + p.B * from.B) / bb
	if f < 0.45 or f > 1.45 then
		return nil
	end
	local r = math.max(math.abs(p.R - from.R * f), math.abs(p.G - from.G * f), math.abs(p.B - from.B * f))
	return if r < 0.035 then f else nil
end

-- ══ THE API ═════════════════════════════════════════════════════════════════════════
function BossLooks.info(id: string): any?
	local recipe, group, letter = lookup(id)
	if group == "world" then
		return { kind = recipe.kind, name = recipe.name, group = group, rank = 6 }
	end
	local D = bitLeveling()
	if not D then
		return nil
	end
	if group == "place" then
		local place = string.match(id, "^tb_(.+)_%a$")
		local t = D.Types.byId and D.Types.byId[place]
		local rank = string.find(LETTERS, letter or "e", 1, true) or 1
		if t and t.boss then
			local tb = D.Types.ownBoss(t, rank)
			return { kind = tb.kind, name = tb.name, group = group, rank = rank, place = place }
		end
	elseif group == "mid" then
		local b = D.Bosses[id]
		if b and b.monster then
			return { kind = b.monster, name = b.name, group = group, rank = 4, place = string.sub(id, 5) }
		end
	else
		local scene = D.Scenes.bosses and D.Scenes.bosses[id]
		local b = D.Bosses[id]
		if scene and scene.kind then
			return { kind = scene.kind, name = (b and b.name) or id, group = if group == "unknown" then "classic" else group, rank = scene.rank or 4 }
		end
	end
	return nil
end

-- a boss whose body came finished: its kind, nil for one that wears pieces
function BossLooks.asMade(id: string): string?
	local recipe = lookup(id)
	local i = if recipe and recipe.asMade then BossLooks.info(id) else nil
	return i and i.kind
end

function BossLooks.ids(): { string }
	local out = {}
	for wb in WORLD do
		table.insert(out, "wb_" .. wb)
	end
	for inv in INVADER do
		table.insert(out, "inv_" .. inv)
	end
	local D = bitLeveling()
	if D then
		for id in D.Bosses do
			if string.match(id, "^tb_") or string.match(id, "^mid_") or BOSS[id] then
				if BossLooks.info(id) then
					table.insert(out, id)
				end
			end
		end
		for id, scene in D.Scenes.bosses or {} do
			if not string.match(id, "^tb_") and not table.find(out, id) and type(scene) == "table" and scene.kind then
				table.insert(out, id)
			end
		end
	end
	table.sort(out)
	return out
end

-- the look an id comes to at a rank (its own, or the id's own rank): pieces, palette, group
function BossLooks.recipe(id: string, rank: number?): any
	local recipe, group = lookup(id)
	if not recipe then
		recipe = made(id)
		group = "unknown"
	end
	local info = BossLooks.info(id)
	local r = math.clamp(rank or (info and info.rank) or 4, 1, 6)
	return { pieces = resolve(recipe, r, group), pal = recipe.pal or {}, aura = recipe.aura, group = group, rank = r, recipe = recipe }
end

local function hex(c: Color3?): string
	if not c then
		return "-"
	end
	return string.format("%02x%02x%02x", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end
function BossLooks.signature(id: string, rank: number?): string
	local info = BossLooks.info(id)
	local r = BossLooks.recipe(id, rank)
	local keys = {}
	for _, p in r.pieces do
		table.insert(keys, p.key)
	end
	table.sort(keys)
	return string.format("%s|%s|%s.%s.%s", (info and info.kind) or "?", table.concat(keys, ","), hex(r.pal.c), hex(r.pal.a), hex(r.pal.e))
end

-- take a look off again (and what bossDetail's kit pieces had put on)
local function strip(model: Model)
	model:SetAttribute("MonsterTint", nil)
	local gone = {}
	for _, x in model:GetDescendants() do
		if x:GetAttribute("BossPiece") then
			table.insert(gone, x)
		elseif x:IsA("BasePart") and x:GetAttribute("LookHidden") then
			x.Transparency = tonumber(x:GetAttribute("LookWasT")) or 0
			x:SetAttribute("LookHidden", nil)
			x:SetAttribute("LookWasT", nil)
		end
	end
	for _, x in gone do
		if x.Parent then
			x:Destroy()
		end
	end
	for _, x in model:GetDescendants() do
		if x:IsA("BasePart") then
			local was = x:GetAttribute("LookWas")
			if typeof(was) == "Color3" then
				x.Color = was
				x:SetAttribute("LookWas", nil)
			end
		end
	end
	for _, x in model:GetChildren() do
		if x:IsA("BasePart") and x:GetAttribute("KitOnly") and string.sub(x.Name, 1, 4) == "Boss" then
			local mesh = model:FindFirstChild(x.Name .. "Mesh")
			if mesh then
				mesh:Destroy()
			end
			x:Destroy()
		end
	end
end

-- dress `model` (built by Monsters.build, scaled already) as `bossId`. opts: rank (the Gate's,
-- else the boss's own), mid (a mid-boss's smaller look). Returns the parts it added.
function BossLooks.apply(model: Model, bossId: string, opts: any?): number
	opts = opts or {}
	if model:GetAttribute("BossLook") == bossId and not opts.force then
		return 0
	end
	-- (a boss with a model of its own: Hunter/MonsterKit; the pieces below are for what has none)
	local okK, MonsterKit = pcall(function()
		return require(script.Parent:FindFirstChild("MonsterKit") :: any)
	end)
	local own = if okK and MonsterKit then MonsterKit.forBoss(bossId) else nil
	if own then
		local i = BossLooks.info(bossId)
		local rank = math.clamp(tonumber(opts.rank) or (i and i.rank) or tonumber(model:GetAttribute("Rank")) or 4, 1, 6)
		if MonsterKit.rebody(model, own, rank) then
			model:SetAttribute("BossLook", bossId)
			model:SetAttribute("BossLookParts", 0)
			return 0
		end
	end
	strip(model)
	local root = model.PrimaryPart
	if not root then
		return 0
	end
	if okK and MonsterKit then
		MonsterKit.stand(model) -- (scaled already: on its feet at that size)
	end
	local recipe, group = lookup(bossId)
	if not recipe then
		-- (a story's own kind came finished; only a common kind is dressed from its id)
		local M, k = monsters(), model:GetAttribute("Kind")
		local story = M ~= nil and k ~= nil and table.find(M.STORY or {}, k) ~= nil
		recipe, group = if story then { asMade = true, pal = {}, aura = "motes" } else made(bossId), if opts.mid then "mid" else "unknown"
	end
	if opts.mid then
		group = "mid"
	end
	local info = BossLooks.info(bossId)
	local rank = math.clamp(tonumber(opts.rank) or (info and info.rank) or tonumber(model:GetAttribute("Rank")) or 4, 1, 6)
	local Monsters = monsters()
	local kind = model:GetAttribute("Kind")
	local d = Monsters and Monsters.DEFS[kind or ""]
	local gait = (model:GetAttribute("Gait") :: string?) or (d and d.gait) or "biped"
	-- the joints the kind was built on
	local J = {}
	for _, x in model:GetDescendants() do
		if x:IsA("Motor6D") and x.Part1 and not x:GetAttribute("BossPiece") then
			local n = string.gsub(x.Name, "Joint$", "")
			if J[n] == nil then
				J[n] = x.Part1
			end
		end
	end
	local tailTip = nil
	for k = 8, 1, -1 do
		local t = J[if k == 1 then "Tail" else "Tail" .. k]
		if t then
			tailTip = t
			break
		end
	end
	-- its bounds, in the root's space
	local inv = root.CFrame:Inverse()
	local lo, hi = V(math.huge, math.huge, math.huge), V(-math.huge, -math.huge, -math.huge)
	for _, x in model:GetDescendants() do
		if x:IsA("BasePart") and x ~= root and x.Transparency < 0.95 then
			local h = x.Size / 2
			local cf = inv * x.CFrame
			for _, c in { V(h.X, h.Y, h.Z), V(-h.X, h.Y, h.Z), V(h.X, -h.Y, h.Z), V(h.X, h.Y, -h.Z), V(-h.X, -h.Y, h.Z), V(-h.X, h.Y, -h.Z), V(h.X, -h.Y, -h.Z), V(-h.X, -h.Y, -h.Z) } do
				local w = cf * c
				lo = V(math.min(lo.X, w.X), math.min(lo.Y, w.Y), math.min(lo.Z, w.Z))
				hi = V(math.max(hi.X, w.X), math.max(hi.Y, w.Y), math.max(hi.Z, w.Z))
			end
		end
	end
	if lo.X == math.huge then
		lo, hi = -root.Size / 2, root.Size / 2
	end
	local ext = hi - lo
	local main = J.Torso or J.Body or J.Neck or J.Seg1 or root
	local pal = recipe.pal or {}
	local L = {
		model = model, root = root, J = J, main = main, tailTip = tailTip, gait = gait,
		upright = J.Torso ~= nil or (J.Neck ~= nil and J.Body == nil),
		biped = gait == "biped" or gait == "stomp" or gait == "golem",
		rank = rank, group = group,
		budget = BossLooks.BUDGET[if group == "mid" then "mid" elseif group == "world" then "world" else "boss"],
		added = 0, over = 0, spins = 0,
		c = pal.c or (d and d.c) or rgb(120, 120, 120), a = pal.a or (d and d.a) or GOLD, e = pal.e or (d and d.eye) or rgb(255, 220, 140),
		u = math.max(ext.Y, ext.Z * 0.6, math.min(ext.X, ext.Y * 1.1)) / 5,
		W = ext.X, D = ext.Z, top = hi.Y, bot = lo.Y, mid = (lo.Y + hi.Y) / 2,
		g = (0.88 + 0.06 * rank) * (if group == "mid" then 0.85 elseif group == "world" then 1.1 else 1),
		kit = false,
	}
	local ML = meshLibrary()
	L.kit = ML ~= nil and ML.ready ~= nil and ML.ready()
	-- the palette over the body (each shade of its colours, the same shade of the recipe's)
	if d then
		local maps = {}
		if pal.c then
			table.insert(maps, { d.c, pal.c })
		end
		if pal.a then
			table.insert(maps, { d.a, pal.a })
		end
		if pal.e then
			table.insert(maps, { d.eye, pal.e })
		end
		if #maps > 0 then
			if okK and MonsterKit and model:GetAttribute("MonsterDesign") ~= nil then
				-- (the same over its meshes, which are painted: Hunter/MonsterKit makes them in these)
				local t = {}
				for _, m in maps do
					table.insert(t, string.format("%s>%s", m[1]:ToHex(), m[2]:ToHex()))
				end
				MonsterKit.strip(model)
				model:SetAttribute("MonsterTint", table.concat(t, ","))
			end
			for _, x in model:GetDescendants() do
				if x:IsA("BasePart") and not x:GetAttribute("BossPiece") then
					for _, m in maps do
						local f = shadeOf(x.Color, m[1])
						if f then
							x:SetAttribute("LookWas", x.Color)
							x.Color = shade(m[2], f)
							break
						end
					end
				end
			end
		end
	end
	local light = root:FindFirstChildOfClass("PointLight")
	if light and pal.e then
		light.Color = pal.e
	end
	-- a headless kind (a spider, a slime, a kraken, an elemental): what goes on a head goes on an
	-- unseen stand-in at the top front of its body, a head's size
	L.head = J.Head
	if not L.head then
		local ms = main.Size
		local vh = math.min(ms.X, ms.Y, ms.Z, L.u * 1.4)
		L.head = put(L, main, "Head", V(vh, vh, vh), CF(0, ms.Y / 2 - vh / 2, -ms.Z / 2 + vh / 2), DARK, SMOOTH, nil, 1)
	end
	-- the pieces
	for _, p in resolve(recipe, rank, group) do
		if recipe.asMade and p.name ~= "light" and p.name ~= "aura" then
			continue -- (a body that came finished: its light and its aura, and nothing over it)
		elseif p.name == "light" then
			local l = Instance.new("PointLight")
			l.Name = "LookLight"
			l.Color = L.e
			l.Brightness = 0.8 + rank * 0.3
			l.Range = L.u * (3 + rank * 0.8)
			l.Shadows = false
			l:SetAttribute("BossPiece", true)
			l.Parent = main
		elseif p.name == "aura" then
			local st = AURAS[p.style] or AURAS.motes
			local em = Instance.new("ParticleEmitter")
			em.Name = "LookAura"
			em.Color = ColorSequence.new(L.e, L.a)
			em.LightEmission = 0.6
			em.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, st[1].Min * L.u), NumberSequenceKeypoint.new(1, 0) })
			em.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
			em.Rate = st[2] * (rank - 2)
			em.Lifetime = NumberRange.new(st[3] * 0.7, st[3])
			em.Speed = NumberRange.new(L.u * 0.3, L.u * 0.8)
			em.SpreadAngle = Vector2.new(180, 180)
			em.Acceleration = V(0, L.u * 0.4, 0)
			em:SetAttribute("BossPiece", true)
			em.Parent = main
		else
			local build = PIECES[p.name]
			if build then
				local ok, err = pcall(build, L, p)
				if not ok then
					warn("[BossLooks] " .. bossId .. " " .. p.key .. ": " .. tostring(err))
				end
			end
		end
	end
	model:SetAttribute("BossLook", bossId)
	model:SetAttribute("BossLookParts", L.added)
	-- (it claims the model: Monsters.bossDetail's kit pieces don't come on top of it)
	model:SetAttribute("BossDetail", true)
	if L.kit and ML and ML.dress then
		pcall(ML.dress, model, gait)
	end
	return L.added, L.over
end

return BossLooks
