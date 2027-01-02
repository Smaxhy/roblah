--[[
	THE MESH KIT (BitLeveling): smooth meshes made in Blender (tools/blender) laid over the
	part-built monsters, weapons and gear.

	Everything in the game is built from Parts first (Monsters, WeaponModels, R6Rig), so it
	always works. If the place has the kit, each part with a ROLE (a monster's head, a beast's
	leg, a wing, a blade, a crossguard, a pauldron, a cape...) gets the kit's mesh for that role:
	a MeshPart the part's size, colour and material, welded over it, and the part goes invisible.
	A MeshPart scales its mesh to its Size, so one mesh per role fits every part that plays it.
	A builder can ask for a role with the part's MeshRole attribute. Cloth roles (capes, scarves)
	carry Bones: they're tagged "SmartBone" and swing (client/ClothPhysics, or SmartBone itself).

	R6 CHARACTERS (Hunter/R6Rig): the torso, arms and legs get the kit's body (body_*: their
	Motor6Ds stay, so they animate as ever); the head stays the classic round Roblox head (its
	SpecialMesh Head, with the face drawn on it: no nose, no ears) and there are no hands (the arm
	ends at its bottom). Every piece of clothing and gear gets a mesh by its name and proportions
	(rigRole). Attributes a rig uses:
		KitOnly = true       a part invisible as a part, drawn only by its mesh (the hips, a glove's
		                     cap, a sculpted haircut); with no kit it stays unseen
		CoveredBy = "<name>" a stand-in hidden once that part wears its mesh (a glove's band under
		                     its cap)
		Rides = "<name>", RideAt, RideTurn   moves onto that part once it's drawn
		MeshStyle = "<role>" the mesh this part would rather wear (a layered pauldron, a build's torso,
		                     a sculpted haircut); a kit without it gives the part the mesh its MeshRole
		                     or its name gives (a kit-only part with neither stays unseen)
	Each mesh made carries KitRole = its role.

	Where the kit comes from (the first that's there wins):
	  1. ReplicatedStorage.BitLevelingMeshKit: a Model of MeshParts named by role. The Studio
	     plugin's "Register mesh kit" puts it there after you import tools/blender/out/kit.fbx
	     with Studio's 3D Importer (no API key needed), and it saves with the place.
	  2. MeshAssets.kit, an asset id (tools/blender/upload.py uploads the kit with Open Cloud and
	     writes the id): the server loads it with InsertService and puts it in (1).
	  3. The data the place carries (Hunter/KitPack, from tools/blender/pack_kit.py): with neither
	     of those, each client builds the kit itself with EditableMesh (Hunter/KitFromData) and
	     hands it here (setKit). It is the client's alone, so client/KitDresser dresses what the
	     server built as well as what the client builds (cutscenes, the title, viewports).
	  4. Nothing (EditableMesh not allowed, or it failed): everything stays parts, as before.

		MeshLibrary.roleOf(part, gait?)    -- the role a part plays, or nil (shared with the
		                                      Blender previews: tools/blender/dump_layout.luau)
		MeshLibrary.dress(model)            -- lay the kit over a built model (no kit: nothing)
		MeshLibrary.ready()                 -- is the kit here?
		MeshLibrary.load()                  -- server: fetch the kit by asset id if it isn't
		MeshLibrary.conceal                 -- (client/KitDresser) set while dressing: how a dressed
		                                      part is hidden, fn(part, mesh?), instead of Transparency 1
		MeshLibrary.coming                  -- (Hunter/KitFromData) set while a kit is being built:
		                                      fn(role) -> true if that role's mesh is still to come
		                                      (the part waits for it rather than take a stand-in)
]]

local MeshLibrary = {}

MeshLibrary.KIT_NAME = "BitLevelingMeshKit"
-- (set from outside while dressing, or while a kit is built: see the header)
MeshLibrary.conceal = nil :: ((BasePart, BasePart?) -> ())?
MeshLibrary.coming = nil :: ((string) -> boolean)?
-- (Hunter/KitFromData, a client's) the weapon meshes built so far, and the call that builds one more
MeshLibrary.arms = nil :: Instance?
MeshLibrary.arm = nil :: ((string, boolean?) -> ())?
-- (Hunter/SolidKit, a client's) set where the place may not build meshes at all: a weapon's pieces are
-- laid as Roblox's own shapes, and MeshLibrary.dress works without a kit
MeshLibrary.solids = nil :: any
-- how much of a weapon to draw (client/KitDresser sets it as it dresses): "full" (yours, a menu's),
-- "lite" (someone else's: a very fine piece's lighter mesh), "none" (far off: its plain blocks)
MeshLibrary.armLevel = "full"
MeshLibrary.joinArms = false -- (someone else's, out in the world: its weapon as one or two meshes, Hunter/ArmJoin)
-- "lite": a monster dressed now wears its far version ("<role>_lite", tools/blender/pack_kit.py)
MeshLibrary.bodyLevel = "full"
MeshLibrary.missed = false -- (a dress asked for a weapon's mesh that isn't built yet)
MeshLibrary.worn = {} :: { [string]: number } -- a weapon's mesh -> how many are drawn with it now
MeshLibrary.wornAt = {} :: { [string]: number }

-- every role the Blender kit makes (tools/blender/kit.py builds one mesh per entry)
MeshLibrary.ROLES = {
	-- creatures
	"head_biped", "head_beast", "head_serpent", "head_golem", "snout", "ear", "horn_x", "horn_y", "horn_z",
	"torso_biped", "torso_golem", "body_quad", "body_flyer", "carapace", "cephalothorax", "abdomen", "slime",
	"arm", "leg", "arm_golem", "leg_golem", "leg_quad", "leg_insect", "sleeve",
	"tail", "wing_r", "wing_l", "segment", "neck", "robe", "hood_open", "crystal_x", "crystal_y", "crystal_z",
	"core_gem", "armor_plate", "club_head", "axe_head", "scythe_blade", "spear_point",
	-- weapons
	"blade", "blade_tip", "guard", "rod_x", "rod_y", "rod_z", "hammer_head", "shield_x", "shield_z",
	-- gear on the R6 rig
	"cloth_x", "cloth_z", "pauldron", "cuirass", "helm",
	-- the second set, asked for by a part's MeshRole attribute (weapons and outfits set it)
	"shield_round", "shield_kite", "shield_tower", "shield_buckler", "blade_curved", "blade_wide", "axe_double",
	"spear_leaf", "trident_head", "mace_flanged", "orb_cage", "staff_crescent", "fan_blade",
	"robe_skirt", "robe_sleeve", "hood_cowl", "pauldron_spiked", "crown",
	"gauntlet",
	-- cloth with bones: it swings (client/ClothPhysics, SmartBone-compatible)
	"cape_skinned", "scarf_skinned",
	-- the third set: monster families (Hunter/Monsters asks for them with MeshRole)
	"head_elf", "beard", "head_insect", "mandible", "antenna", "thorax_insect", "abdomen_insect",
	"pincer", "stinger", "skull", "ribcage", "bone_limb", "tentacle", "shell_dome",
	"wing_feather_r", "wing_feather_l", "wing_insect_r", "wing_insect_l", "fin", "maw", "mane", "hoof_leg",
	"claw_hand", "trunk_bark", "leaf_crown", "root_leg", "flame_core", "crystal_cluster", "head_demon", "head_beast_maned",
	-- (the newer families' own: a sporefolk's cap and the gills under it, a wasp's wings, sting and
	-- banded gaster, a shellback's shell, a gremlin's ears and grin, a dwarf's braid; and a ring on
	-- its side, a boss's halo or collar: Hunter/BossLooks)
	"cap_fungal", "gills_fungal", "wing_wasp_r", "wing_wasp_l", "sting_wasp", "abdomen_wasp", "shell_tortoise",
	"ear_gremlin_r", "ear_gremlin_l", "teeth_gremlin", "braid_dwarf", "ring_x",
	-- the fourth set: shoes and boots (the R6 body itself is Hunter/Garb's: its old meshes are gone)
	"shoe", "sole", "toe_cap",
	-- the clothes (rigRole: by the piece's name and its proportions)
	"band", "band_cord", "band_wide", "band_flare", "band_roll", "tube", "tube_plate", "bracer", "tube_flare", "sleeve_cap", "sleeve_long",
	"torso_shell", "mantle", "collar", "hood_down", "skirt_pleat", "panel", "panel_x", "plate", "plate_x", "pocket", "pocket_x",
	"strip", "plaque", "stud", "gem", "buckle", "knot", "seam", "loop_x",
	"hair_cap", "hair_back", "hair_fringe", "hair_side", "hair_fall", "hair_spike", "hair_lock", "hair_puff",
	"dome", "brim", "soft_box", "soft_disc",
	-- the fifth set: sculpted creature parts (a monster's hands, feet, paws, claws, jaws... by name:
	-- creatureRole below)
	"hand_beast", "foot_beast", "paw", "hoof", "claw", "fang", "spike", "feather_y", "feather_x", "jaw_beast", "nose", "brow",
	"loincloth", "boulder", "moss", "fist_golem", "hood_flare", "beak", "bone_x", "bone_z", "hair_crest", "moustache",
	"grip_x", "grip_y", "grip_z", "pick_head", "bow_limb", "branch", "root_z", "petal", "bloom", "chest_box", "chest_lid", "tongue", "spine_z", "spine_y", "pelvis",
	-- a boss's extra detail (Hunter/Monsters.bossDetail: unseen parts the kit draws, and the richer
	-- meshes for the pieces a boss has already)
	"crown_spiked", "pauldron_boss", "core_rune", "spine_ridge", "wing_ragged_r", "wing_ragged_l", "horn_ram",
	-- (and the trail of mist under a floating wraith, a lizard's scaled belly)
	"wisp", "belly_scales",
	-- the seventh set: a great helm, a mitre and a pointed hat (the bosses')
	"helm_great", "mitre", "hat_pointed",
	-- a chain, a torc and goggles (bosses wear them too). What people wear is Hunter/Garb's own
	-- pieces (tools/blender/garb), not roles of this kit
	"chain_v", "torc", "goggles",
}
-- the seventh and eighth sets' roles (the player's model and what it wears): tests/player_look_check
-- checks each has a mesh
MeshLibrary.PLAYER_ROLES = {}
do
	local from = table.find(MeshLibrary.ROLES, "helm_great") :: number
	for i = from, #MeshLibrary.ROLES do
		table.insert(MeshLibrary.PLAYER_ROLES, MeshLibrary.ROLES[i])
	end
end
-- a newer role's stand-in in an older kit that hasn't got it (the part keeps the mesh it had)
MeshLibrary.FALLBACK = { grip_x = "rod_x", grip_y = "rod_y", grip_z = "rod_z" }
-- (a garment is a kit-only part: with a kit that hasn't got it, it stays unseen and the parts that
-- stand in for it show; R6Rig marks them CoveredBy the garment)
-- the roles whose meshes carry Bones (cloth): tagged for physics when they're laid on
MeshLibrary.SKINNED = { cape_skinned = true, scarf_skinned = true }
MeshLibrary.PHYSICS_TAG = "SmartBone" -- the tag SmartBone uses, so either it or ours can drive them
local ROLE_SET = {}
for _, r in MeshLibrary.ROLES do
	ROLE_SET[r] = true
end

local function longest(v: Vector3): string
	if v.X >= v.Y and v.X >= v.Z then
		return "x"
	elseif v.Y >= v.Z then
		return "y"
	end
	return "z"
end
local function thinnest(v: Vector3): string
	if v.X <= v.Y and v.X <= v.Z then
		return "x"
	elseif v.Y <= v.Z then
		return "y"
	end
	return "z"
end

-- the role a part plays. `gait` is the monster's (nil on a rig). Weapon parts are "Weapon<Name>".
local roleByName
local creatureRole

--[[ AN R6 RIG'S CLOTHES AND GEAR: every piece gets a smooth mesh. A piece's name says what it
	is (RIG_NAMES); its proportions must agree with that mesh (SHAPE_OF: a "Strap" that is long
	and thin is no button) or its shape alone decides (byShape). Bands, cuffs, sleeves, collars
	and mantles are swept round the limb's own rounded-square section, so they hug it at any
	size; flat things (panels, plates, pockets, strips, badges) are soft-edged slabs; small things
	are studs, gems, buckles and knots; anything left is a soft-bevelled box. ]]
local RIG_NAMES: { [string]: string } = {}
local function names(role: string, list: string)
	for n in string.gmatch(list, "[^,%s]+") do
		RIG_NAMES[n] = role
	end
end
names("band", "Cuff, ArmWrap, LegWrap, ThighStrap, Belt, Bracelet, WrapBand, TabiWrap, WristWrap, Armband, AnkleTie, Ankle, HolsterStrap, Choker, Band, Bandana, Circlet, Tiara, VeilBand, GoggleStrap, MaskStrap, PatchStrap, BrowBand, HelmRim, HarnessBelt, MailBelt, PlateStrap, TassetBelt, SkirtBelt, HipBelt, KnifeBelt, GrimoireBelt, HakamaBand, ApronTie, Crown, PauldronStrap")
names("band_cord", "Cord, Lace, Quilt, CollarStripe, BlockLine, ArmbandStripe, BracerRune, ArmGuardTrim, KusazuriLace, Chain, NeckChain, BeadCord, ScarfStripe, LeatherBand, MailHem, StoleTrim, VeilTrim")
names("band_wide", "Lamella, SashBand, Fauld, ScaleRow, Block, HipSash")
names("band_flare", "RobeHem, BellTrim, OuterTrim, WideCuff, GloveCuff, BootCuff, ShortHem, GauntletCuff, MantleTrim, PauldronTrim")
names("band_roll", "Roll, FurCuff, BeanieFold, Puff, FurBand, PuffBand")
names("sleeve_cap", "Sleeve, CapeShoulder, CloakShoulder, MantleShoulder")
names("sleeve_long", "MailSleeve")
names("tube", "Short, Sock, GloveSleeve")
names("tube_plate", "Vambrace, Cuisse, Tasset")
names("bracer", "Bracer, ArmGuard")
names("tube_flare", "Wide, Hakama")
names("torso_shell", "Body, Vest, MailShirt, Brigandine")
names("mantle", "Mantle, FurMantle, FurStole, CowlDrape")
names("collar", "Collar, HighNeck, Gaiter, Coif, Gorget, VestCollar, BrigandineCollar, FurCollar, Scarf, StoleBand")
names("hood_down", "HoodDown")
names("skirt_pleat", "Skirt, MailSkirt")
names("panel", "Shirt, Tabard, TabardBack, TabardPanel, Apron, VestFront, VestBack, Waistcoat, WaistcoatBack, SailorBack, CloakFront, RobePanel, RobeSlit, WrapUnder, Kusazuri, CoatFront, VeilBack, VeilDrape, Veil, WrapFace, WrapBack, Mask, Medical, CollarBack, WingUpper, WingLower")
names("panel_x", "CoatSide, CollarSide, Stripe, HatFlap, WrapSide, Feather, JewelFeather, Wing, SpiritFeather")
names("plate", "Greave, Knee, Kneepad, BootKnee, ChestGuard, HalfMask, DemonMask, HelmetBack, Visor, PlateTrim, ShieldRim, Shikoro")
names("plate_x", "HelmetSide, CheekGuard, Fukigaeshi, FestivalMask")
names("pocket", "ChestPocket, Pocket, ApronPocket, Pouch, PackPocket")
names("pocket_x", "CargoPocket, ThighPouch, SkirtPouch, Holster")
names("strip", "Lapel, SailorFront, HanbokCollar, WrapEdge, FurLapel, CoatEdge, Tie, BandanaTail, RibbonTail, BandTail, WrapTail, MedalRibbon, PackStrap, QuiverStrap, Lanyard, LaceGap, ShieldBand, HelmBar, GreatBlade, FloatBlade, Leaf, SpearHead")
names("plaque", "Emblem, EmblemCore, Patch, Badge, Crest, Letter, LetterCore, Print, IdCard, IdStripe, Tag, Talisman, TalismanMark, Brooch, BannerMark, GrimoireSigil, RuneMark, RuneHalo, PackCrossH, PackCrossV, CrossH, CrossV, SunRays, Bandage, Rip, Rip2, FaceTape, CapBadge, SignetFace, Monocle, Lens, Goggle, MaskPaint, ShieldBoss")
names("stud", "Button, Rivet, TassetRivet, BadgeStar, CrestStar, JewelCuff, JewelStud, JewelPin, TiaraPeak")
names("gem", "Gem, RingGem, CircletGem, ChokerGem, TiaraGem, CrownGem, BroochGem, PendantGem, Rune, CommLight, BracerGem, GloveRune, Lamp, PackLight, CenserGlow, JewelDrop, JewelCrystal, JewelGem, SashGlow, FangGlow")
names("buckle", "Buckle, HipBuckle, Clasp, CapeClasp, CloakClasp, StrapRing, PendantRim, Ring, Pendant")
names("knot", "SashKnot, TieKnot, GoreumKnot, RibbonKnot, RibbonLoop, Neckerchief, RopeKnot, TasselKnot")
names("seam", "Crease, Seam, Zip, LaceSeam, Pleat, SkirtPleat, QuiltSeam, RuneLine, String, CharmCord, GatString, HatString, MonocleChain, MonocleRim, GrimoireChain, CenserChain, FeatherQuill, SpiritQuill, Arrow, Bridge, MicBoom, MaskLoop, CapCord, CapeCord, LanternHook, Ridge, Sternum, Rib, BowString, Breath, MaskLine, Slit, VisorRidge, VisorStrip, KeyShaft, LeafStem, Halo, WingEdge, CapeHem, TabardHem, WaistClothHem, SailorStripe, GreatFuller, FloatBladeEdge, CowlShade, HeadsetBand, PhoneBand, Knife, RuneRing, StoleTrim, PackZip")
names("loop_x", "StrapA, StrapB, BoneStrap, GuardStrap, SheathBelt, Kesa")
names("horn_y", "Spike, Claw, CrownPoint, Fang")
names("rod_y", "Hilt, BowLimb, LanternPole")
names("hair_cap", "HairCap, HairSwoop")
names("hair_back", "HairBack")
names("hair_fringe", "HairFringe")
names("hair_side", "HairSideL, HairSideR")
names("hair_fall", "HairFall")
names("hair_spike", "HairSpike")
names("hair_lock", "HairTail, HairTwin, SpearTassel")
names("hair_puff", "HairBun, HairTie, HairBraid, HairCurl, FurPuff")
names("dome", "Cap, Beanie, HardHat, BucketCrown, FurCrown, CapCrown, HelmetTop, WrapTop, VeilTop")
names("brim", "Brim, HardBrim, CapBrim, HelmetBrim, CapVisor")
names("hood_cowl", "Hood")
names("skull", "Skull")
names("toe_cap", "ToeCap, CurlToe")
names("sole", "Sole")
names("shoe", "Shoe")
names("soft_box", "Pack, PackFlap, CaseBody, CaseNeck, CaseHandle, Crate, Grimoire, GrimoirePages, Lantern, CommUnit, HeadsetCup, PhoneCup, VisorMount, Respirator, SheathTip, StaffClaw, HipBook, HipBookSigil, Vial, BowGrip, Guard, GuardPlate, LoaferBand, Strap, WaistCloth")
names("pauldron", "Sode")
names("brim", "Epaulette")
names("helm", "HelmShell")
names("crystal_y", "Shard, FloatShard, FloatCrystal, Hairpin")
RIG_NAMES.PhoneRing = "band_roll"
RIG_NAMES.RingBand = "band"
MeshLibrary.RIG_NAMES = RIG_NAMES
-- (a name's mesh whose box turned out thin the other way: its twin)
local TWIN = { panel = "panel_x", panel_x = "panel", plate = "plate_x", plate_x = "plate", pocket = "pocket_x", pocket_x = "pocket", tube_plate = "plate" }

-- the proportions each kind of mesh needs (a part's size, in its own axes)
local function ringLike(s: Vector3): boolean
	return s.Y <= math.min(s.X, s.Z) * 0.6 and math.min(s.X, s.Z) >= 0.45
end
local function tubeLike(s: Vector3): boolean
	return math.min(s.X, s.Z) >= 0.7 and math.abs(s.X - s.Z) <= 0.3 * math.max(s.X, s.Z)
end
local function thinZ(s: Vector3): boolean
	return s.Z <= math.min(s.X, s.Y) * 0.62
end
local function thinX(s: Vector3): boolean
	return s.X <= math.min(s.Y, s.Z) * 0.62
end
local function thinY(s: Vector3): boolean
	return s.Y <= math.min(s.X, s.Z) * 0.62
end
local function biggest(s: Vector3): number
	return math.max(s.X, s.Y, s.Z)
end
local function elongated(s: Vector3, k: number): boolean
	local a, b, c = s.X, s.Y, s.Z
	local hi = math.max(a, b, c)
	local mid = a + b + c - hi - math.min(a, b, c)
	return hi >= mid * k
end
local SHAPE_OF: { [string]: (Vector3) -> boolean } = {
	band = ringLike, band_cord = ringLike, band_wide = ringLike, band_flare = ringLike, band_roll = ringLike,
	tube = tubeLike, tube_plate = tubeLike, bracer = tubeLike, tube_flare = tubeLike,
	-- (a sleeve's dome is drawn for its box: a short sleeve's is most of it, a long one's half)
	sleeve_cap = function(s)
		return tubeLike(s) and s.Y <= s.Z * 0.85
	end,
	sleeve_long = function(s)
		return tubeLike(s) and s.Y > s.Z * 0.7
	end,
	torso_shell = function(s)
		return s.X >= 1.8 and s.Y >= 1.2 and s.Z >= 0.9
	end,
	mantle = function(s)
		return s.X >= 1.6 and s.Z >= 0.9 and s.Y <= 0.8
	end,
	collar = function(s)
		return s.X >= 0.8 and s.Z >= 0.7 and s.Y <= 0.62
	end,
	skirt_pleat = function(s)
		return s.X >= 1.6 and s.Z >= 0.9
	end,
	panel = thinZ, plate = thinZ, pocket = thinZ, plaque = thinZ,
	panel_x = thinX, plate_x = thinX, pocket_x = thinX,
	strip = function(s)
		return (thinZ(s) or thinX(s)) and elongated(s, 2.2)
	end,
	stud = function(s)
		return biggest(s) <= 0.42
	end,
	gem = function(s)
		return biggest(s) <= 0.45
	end,
	buckle = function(s)
		return biggest(s) <= 0.5 and thinZ(s)
	end,
	knot = function(s)
		return biggest(s) <= 0.5
	end,
	seam = function(s)
		return elongated(s, 2.6)
	end,
	loop_x = function(s)
		return s.X <= math.min(s.Y, s.Z) * 0.6 and s.Z >= 0.8 and s.Y >= 1.2
	end,
	horn_y = function(s)
		return s.Y >= math.max(s.X, s.Z) * 1.5
	end,
	rod_y = function(s)
		return s.Y >= math.max(s.X, s.Z) * 3
	end,
	dome = function(s)
		return s.X >= 0.9 and s.Z >= 0.9 and s.Y <= math.min(s.X, s.Z) * 0.9
	end,
	brim = thinY,
	sole = thinY,
}

-- a piece the name doesn't place: its shape decides
local NEON, GLASS = Enum.Material.Neon, Enum.Material.Glass
local function byShape(part: BasePart, s: Vector3): string?
	if part:IsA("Part") then
		local shape = (part :: Part).Shape
		if shape == Enum.PartType.Ball then
			return nil -- (a ball is drawn round already)
		elseif shape == Enum.PartType.Cylinder then
			return if math.abs(s.Y - s.Z) <= 0.06 * math.max(s.Y, s.Z) then "soft_disc" else nil
		elseif shape ~= Enum.PartType.Block then
			return nil
		end
	elseif not part:IsA("Part") then
		return nil
	end
	local glow = part.Material == NEON or part.Material == GLASS
	if biggest(s) <= 0.3 then
		return if glow then "gem" elseif elongated(s, 2.6) then "seam" else "stud"
	end
	if ringLike(s) then
		return if s.Y <= 0.07 then "band_cord" elseif s.Y <= 0.26 then "band" else "band_wide"
	end
	if tubeLike(s) and s.Y >= 0.3 then
		return "tube"
	end
	if thinZ(s) and s.Z <= 0.2 then
		return if elongated(s, 3.0) then "strip" elseif biggest(s) <= 0.6 then "plaque" else "panel"
	end
	if thinX(s) and s.X <= 0.2 then
		return if elongated(s, 3.0) then "seam" else "panel_x"
	end
	if elongated(s, 3.5) then
		return "seam"
	end
	if thinY(s) and s.Y <= 0.15 then
		return "brim"
	end
	return "soft_box"
end

-- an R6 rig's clothes and gear (gait nil): its name if its shape agrees, else its shape
local function rigRole(part: BasePart, raw: string): string?
	local s = part.Size
	-- (numbered copies: Pouch-1, HairSpike2, Rip2)
	local n = if RIG_NAMES[raw] then raw else string.gsub(raw, "[%-%d]+$", "")
	local named = RIG_NAMES[n]
	if n == "Block" and tubeLike(s) and s.X < 1.5 then
		return "sleeve_cap" -- (a colour block over the arm's top: a short sleeve)
	end
	-- (a cylinder part is round already: only its own mesh, a soft disc, fits it)
	local cylinder = part:IsA("Part") and (part :: Part).Shape == Enum.PartType.Cylinder
	if named and cylinder then
		return byShape(part, s)
	end
	if named then
		local fits = SHAPE_OF[named]
		if fits == nil or fits(s) then
			return named
		end
		-- (a sleeve's dome must match its box: a tall sleeve is a long one; a colour block on the
		-- arm's top is a short sleeve)
		if named == "sleeve_cap" and tubeLike(s) then
			return "sleeve_long"
		end
		local twin = TWIN[named]
		if twin == "plate" and thinX(s) then
			twin = "plate_x"
		end
		if twin and SHAPE_OF[twin](s) then
			return twin
		end
	end
	return byShape(part, s)
end
MeshLibrary.rigRole = rigRole

-- a part the kit draws: not a mesh already, and seen (or kit-only: R6Rig's hips and gloves' caps
-- are invisible as parts and exist only for the kit to draw)
local function drawable(part: BasePart): boolean
	if part:IsA("MeshPart") then
		return false
	end
	if part:GetAttribute("KitBlock") then
		return false -- (a weapon's plain block: its own meshes take its place, nothing else does)
	end
	return part.Transparency < 0.95 or part:GetAttribute("KitOnly") == true or type(part:GetAttribute("MeshId"))=="string"
end

function MeshLibrary.roleOf(part: BasePart, gait: string?): string?
	if not drawable(part) then
		return nil
	end
	-- the face is drawn already (R6Rig's FaceBit: flat ovals on the round head). Dressed by its
	-- shape it became a "stud" or a "seam" mesh and the piece was hidden: no eyes, no mouth, with
	-- the kit in (the play-test: "faces don't show in the character creator")
	if part.Name == "FaceBit" or part:GetAttribute("FaceKind") ~= nil then
		return nil
	end
	-- the mesh a part would rather wear (R6Rig: a gear tier's piece, a build's body, a haircut)
	local style = part:GetAttribute("MeshStyle")
	if type(style) == "string" and ROLE_SET[style] then
		return style
	end
	-- a builder can ask for a mesh by name (WeaponModels and R6Rig set MeshRole on a part)
	local asked = part:GetAttribute("MeshRole")
	if type(asked) == "string" and part:GetAttribute("KitWeapon") then
		return asked -- (a weapon's own mesh, Hunter/WeaponPack)
	end
	if type(asked) == "string" and ROLE_SET[asked] then
		return asked
	end
	return roleByName(part, gait)
end

-- the role a part's name and shape give it (what an older kit, without the asked-for mesh, uses)
function roleByName(part: BasePart, gait: string?): string?
	local raw = part.Name
	if not drawable(part) then
		return nil
	end
	local size = part.Size
	-- a weapon's pieces
	if string.sub(raw, 1, 6) == "Weapon" then
		local n = string.gsub(string.sub(raw, 7), "[%d%-]+$", "")
		if n == "Blade" then
			return "blade"
		elseif n == "Point" then
			return "blade_tip"
		elseif n == "Guard" or n == "Tsuba" then
			return if n == "Guard" then "guard" else nil
		elseif n == "Grip" then
			return "grip_" .. longest(size)
		elseif n == "Shaft" or n == "Haft" or n == "Handle" or n == "Wand" or n == "Baton" or n == "Limb" then
			return "rod_" .. longest(size)
		elseif n == "Head" then
			return "hammer_head"
		elseif n == "Shield" then
			local t = thinnest(size)
			return if t == "x" or t == "z" then "shield_" .. t else nil
		elseif n == "Bit" then
			return "axe_head"
		elseif n == "Crescent" then
			return "scythe_blade"
		end
		-- (any other piece: a soft mesh by its shape, a wrap, a rivet, a rib, a flange)
		return byShape(part, size)
	end
	local n = string.gsub(raw, "%d+$", "")
	if gait == nil then
		-- the R6 rig's own six parts: Hunter/Garb's body goes over them, nothing of this kit
		if raw == "Head" or raw == "Torso" or raw == "Left Arm" or raw == "Right Arm" or raw == "Left Leg" or raw == "Right Leg" then
			return nil
		end
		-- the R6 rig's gear
		if n == "Cape" or n == "Tatter" or n == "Banner" or n == "VeilBack" or n == "WrapTail" or n == "RobeTail" then
			local t = thinnest(size)
			-- a cape that hangs (thin front to back, taller than thick) swings: the cloth with bones
			if t == "z" and size.Y > size.Z * 4 then
				return "cape_skinned"
			end
			return if t == "x" or t == "z" then "cloth_" .. t else rigRole(part, raw)
		elseif n == "Scarf" or n == "Sash" then
			return if size.Y > size.X and size.Y > size.Z then "scarf_skinned" else rigRole(part, raw)
		elseif n == "Pauldron" then
			return "pauldron"
		elseif n == "Cuirass" then
			return "cuirass"
		elseif n == "Helm" then
			return "helm"
		elseif n == "Horn" or n == "HornTip" then
			return "horn_" .. longest(size)
		elseif n == "Shield" then
			local t = thinnest(size)
			return if t == "x" or t == "z" then "shield_" .. t else rigRole(part, raw)
		elseif n == "Sheath" or n == "Staff" or n == "BannerPole" or n == "Quiver" then
			return "rod_" .. longest(size)
		elseif n == "Crystal" then
			return "crystal_" .. longest(size)
		end
		return rigRole(part, raw)
	end
	-- a monster's
	if n == "Head" then
		if gait == "biped" or gait == "float" then
			return "head_biped"
		elseif gait == "golem" then
			return "head_golem"
		elseif gait == "serpent" then
			return if size.Z > size.Y * 1.4 then "head_serpent" else "head_biped"
		end
		return "head_beast"
	elseif n == "Torso" then
		return if gait == "golem" then "torso_golem" else "torso_biped"
	elseif n == "Body" then
		if gait == "quad" or gait == "centaur" then
			return "body_quad"
		elseif gait == "crawler" then
			return "carapace"
		elseif gait == "spider" then
			return "cephalothorax"
		elseif gait == "flyer" then
			return "body_flyer"
		elseif gait == "blob" then
			return "slime"
		end
		return creatureRole(part, n, size, gait)
	elseif n == "Snout" then
		return "snout"
	elseif n == "Ear" then
		return "ear"
	elseif n == "Horn" or n == "Tusk" then
		return "horn_" .. longest(size)
	elseif n == "ArmR" or n == "ArmL" then
		if gait == "golem" then
			return "arm_golem"
		elseif gait == "float" then
			return "sleeve"
		end
		return "arm"
	elseif n == "LegR" or n == "LegL" then
		if string.match(raw, "%d$") then
			return if gait=="quad" or gait=="centaur" then "leg_quad" elseif gait=="biped" or gait=="float" then "leg" elseif gait=="golem" then "leg_golem" else "leg_insect"
		end
		return if gait == "golem" then "leg_golem" else "leg"
	elseif n == "Tail" then
		return "tail"
	elseif n == "WingR" then
		return "wing_r"
	elseif n == "WingL" then
		return "wing_l"
	elseif n == "Seg" then
		return "segment"
	elseif n == "Neck" then
		return "neck"
	elseif n == "Abdomen" then
		return "abdomen"
	elseif n == "Robe" then
		return "robe"
	elseif n == "Hood" then
		return "hood_open"
	elseif n == "Crystal" or n == "Frost" then
		return "crystal_" .. longest(size)
	elseif n == "Core" then
		return "core_gem"
	elseif n == "Plate" then
		return "armor_plate"
	elseif n == "Cape" then
		return "cape_skinned"
	elseif n == "ClubHead" then
		return "club_head"
	elseif n == "Club" or n == "Haft" or n == "Shaft" then
		return "rod_" .. longest(size)
	elseif n == "Blade" then
		return if size.Z > size.Y then "scythe_blade" else "axe_head"
	elseif n == "Point" then
		return "spear_point"
	end
	return creatureRole(part, n, size, gait)
end

--[[ A MONSTER'S OTHER PARTS: hands, feet, paws, hooves, claws, fangs, spikes, jaws, noses,
	feathers, belts, bracers, hair, the gear in its hands... by name (CREATURE_NAMES: a role, or a
	function of the part's size and shape), and whatever no name places, by its shape alone (a soft
	slab, strip, band, stud: the rig's byShape), so no hard box is left on a dressed monster. A
	ball stays a ball (eyes, knees, orbs are round already). ]]
local function isBall(part: BasePart): boolean
	return part:IsA("Part") and (part :: Part).Shape == Enum.PartType.Ball
end
local function longAxis(role: string, size: Vector3): string
	return role .. "_" .. longest(size)
end
local CREATURE_NAMES: { [string]: string | (BasePart, Vector3, string) -> string? } = {
	Hand = "hand_beast", Fist = "fist_golem", Foot = "foot_beast", Paw = "paw", Talon = "paw", Hoof = "hoof",
	Claw = "claw", Fang = "fang", Tooth = "fang", Spike = "spike", Thorn = "spike", Spark = function(_, s)
		return if s.Y >= math.max(s.X, s.Z) * 2 then "spike" else nil
	end,
	Jaw = "jaw_beast", Brow = "brow", Loin = "loincloth", Moustache = "moustache", Beak = "beak",
	Nose = function(part)
		return if isBall(part) then nil else "nose"
	end,
	Feather = function(_, s)
		return if s.X >= s.Y and s.X >= s.Z then "feather_x" elseif s.Y >= s.Z then "feather_y" else nil
	end,
	Finger = function(_, s)
		local l = longest(s)
		return if l == "x" then "bone_x" elseif l == "z" and s.Z >= math.max(s.X, s.Y) * 4 then "bone_z" else nil
	end,
	WingBone = function(_, s)
		return if longest(s) == "x" then "bone_x" elseif longest(s) == "z" then "bone_z" else nil
	end,
	Hair = function(part, s)
		if isBall(part) then
			return "hair_puff"
		elseif thinX(s) and s.Z > s.Y then
			return "hair_crest"
		elseif thinZ(s) then
			return "hair_fall"
		elseif thinY(s) then
			return "hair_cap"
		end
		return "hair_puff"
	end,
	Crest = function(_, s)
		return if thinX(s) then "fin" else nil
	end,
	Comb = "fin", Flare = "hood_flare", BirdHead = "head_beast", BatHead = "head_beast", ToadHead = "head_beast",
	Grip = function(_, s)
		return longAxis("grip", s)
	end,
	BowGrip = function(_, s)
		return longAxis("rod", s)
	end,
	Guard = function(part, s)
		return if not part:IsA("Part") or (part :: Part).Shape ~= Enum.PartType.Cylinder then (if longest(s) == "x" then "guard" else nil) else nil
	end,
	BowLimb = "bow_limb", Whip = "tentacle", Quiver = "rod_y", Prod = "rod_x", Bolt = "rod_z", PickHead = "pick_head",
	StaffSkull = "skull", Leaves = "leaf_crown", Boulder = "boulder", Lump = "boulder", Moss = "moss", RootMat = "moss",
	Rootlet = "root_z", Twig = "branch", Sprout = "branch", Petal = "petal", Bloom = "bloom",
	Spine = function(_, s)
		return if longest(s) == "z" then "spine_z" elseif longest(s) == "y" then "spine_y" else nil
	end,
	Pelvis = "pelvis", SegLeg = "leg_insect", Shin = "leg_insect", TalonLeg = "leg_insect", BatLeg = "leg_insect",
	DrakeLeg = "leg_quad", HindLeg = "leg_quad", FrontLeg = "leg_quad", RiderLeg = "leg", Waist = "segment",
	Pronotum = "shell_dome", Barding = "armor_plate", Wisp = "wisp",
	-- (a dwarf's braids, hanging: plaited)
	Braid = function(_, s)
		return if longest(s) == "y" then "braid_dwarf" else nil
	end,
	-- what it wears (the rig's clothes' meshes, where the piece has their shape)
	Bracer = "bracer", Greave = "tube_plate", FurBoot = "tube", Tasset = "plate", Gorget = "collar", Kilt = "skirt_pleat",
	Hem = "band_flare", Mantle = "mantle", Rib = "band_cord", Belt = "band", Necklace = "band_cord", Beads = "band_cord",
	Band = "band", Circlet = "band", HelmRim = "band", Sash = "band_wide",
}
MeshLibrary.CREATURE_NAMES = CREATURE_NAMES
-- (a mimic's chest and its lid; a toad's or a cockatrice's body; a fire elemental's tongues)
local GAIT_NAMES: { [string]: { [string]: string } } = {
	hop = { Chest = "chest_box", Lid = "chest_lid", Tongue = "tongue", Body = "body_quad" },
	biped = { Body = "torso_biped" },
	orbit = { Tongue = "flame_core", Trail = "flame_core" },
	centaur = { Body = "body_quad" },
}
function creatureRole(part: BasePart, n: string, size: Vector3, gait: string?): string?
	local g = GAIT_NAMES[gait or ""]
	if g and g[n] then
		return g[n]
	end
	local named = CREATURE_NAMES[n]
	local role: string? = nil
	if type(named) == "function" then
		role = named(part, size, n)
	elseif type(named) == "string" then
		role = named
	end
	if role then
		-- (a worn piece only where it has the shape its mesh needs: a belt that is a ring...)
		local fits = SHAPE_OF[role]
		if fits == nil or fits(size) then
			return role
		end
	end
	if isBall(part) then
		return nil
	end
	return byShape(part, size)
end
MeshLibrary.creatureRole = function(part: BasePart, gait: string?): string?
	return creatureRole(part, string.gsub(part.Name, "%d+$", ""), part.Size, gait)
end

-- ── the kit ──────────────────────────────────────────────────────────────────
local kitCache: Model? = nil
local templates: { [string]: MeshPart } = {}
local function services()
	local ok, rs = pcall(function()
		return game:GetService("ReplicatedStorage")
	end)
	return if ok then rs else nil
end

local handed: Model? = nil
function MeshLibrary.kit(): Model?
	if handed then
		return handed
	end
	if kitCache and kitCache.Parent then
		return kitCache
	end
	local rs = services()
	local ok, k = pcall(function()
		return rs and rs:FindFirstChild(MeshLibrary.KIT_NAME)
	end)
	kitCache = if ok and k and k:IsA("Model") then k else nil
	return kitCache
end

-- use this kit (the Studio plugin's previews, the tests); nil goes back to the place's own
function MeshLibrary.setKit(kit: Model?)
	handed = kit
	table.clear(templates)
end

function MeshLibrary.ready(): boolean
	return MeshLibrary.kit() ~= nil
end

-- the kit's MeshPart for a role (the importer may nest meshes in Models: search descendants)
local function template(role: string): MeshPart?
	local kit = MeshLibrary.kit()
	if not kit then
		return nil
	end
	local t = templates[role]
	if t and t.Parent then
		return t
	end
	-- (a weapon's own meshes, built as they're seen: Hunter/KitFromData.arm)
	local arms = MeshLibrary.arms
	local own = arms and arms:FindFirstChild(role)
	if own and own:IsA("MeshPart") then
		templates[role] = own
		return own
	end
	for _, d in kit:GetDescendants() do
		if d:IsA("MeshPart") and d.Name == role then
			templates[role] = d
			return d
		end
	end
	return nil
end

-- a role's far version (nil: it has none, it is light enough), and its mesh for a level
local function liteOf(role: string): MeshPart?
	local kit = MeshLibrary.kit()
	local t = kit and kit:FindFirstChild(role .. "_lite")
	return if t and t:IsA("MeshPart") then t else nil
end
MeshLibrary.liteOf = liteOf
function MeshLibrary.meshFor(role: string, level: string): MeshPart?
	return if level == "lite" then liteOf(role) or template(role) else template(role)
end

-- (a weapon's mesh no one wears, let go: Hunter/KitFromData.armsTrim)
function MeshLibrary.forget(role: string)
	templates[role] = nil
	local own = MeshLibrary.arms and MeshLibrary.arms:FindFirstChild(role)
	if own then
		own:Destroy()
	end
end
local function wear(role: string, m: BasePart)
	MeshLibrary.worn[role] = (MeshLibrary.worn[role] or 0) + 1
	MeshLibrary.wornAt[role] = os.clock()
	pcall(function()
		m.Destroying:Once(function()
			MeshLibrary.worn[role] -= 1
		end)
	end)
end

-- server: fetch the kit by asset id (MeshAssets.kit) if the place doesn't have it
function MeshLibrary.load(): boolean
	if MeshLibrary.ready() then
		return true
	end
	local okIds, ids = pcall(function()
		return require(script.Parent:WaitForChild("MeshAssets", 2) :: ModuleScript)
	end)
	local id = okIds and type(ids) == "table" and tonumber(ids.kit) or 0
	if not id or id <= 0 then
		return false
	end
	local ok, asset = pcall(function()
		return game:GetService("InsertService"):LoadAsset(id)
	end)
	if not ok or not asset then
		warn("[BitLeveling] the mesh kit (asset " .. tostring(id) .. ") didn't load; parts are used instead: " .. tostring(asset))
		return false
	end
	local kit = Instance.new("Model")
	kit.Name = MeshLibrary.KIT_NAME
	for _, d in asset:GetDescendants() do
		if d:IsA("MeshPart") and ROLE_SET[d.Name] then
			d.Anchored = true
			d.Parent = kit
		end
	end
	asset:Destroy()
	local rs = services()
	if rs then
		kit.Parent = rs
	end
	kitCache = kit
	return true
end

-- a skinned mesh resized: its Bones move with the geometry (a MeshPart scales its mesh to its
-- Size, but not the Bones in it). Each bone keeps its turn; its place relative to the part scales.
function MeshLibrary.fitBones(m: BasePart, fromSize: Vector3, toSize: Vector3)
	local scale = Vector3.new(toSize.X / math.max(fromSize.X, 1e-4), toSize.Y / math.max(fromSize.Y, 1e-4), toSize.Z / math.max(fromSize.Z, 1e-4))
	local function walk(parent: Instance, oldRel: CFrame, newRel: CFrame)
		for _, b in parent:GetChildren() do
			if b:IsA("Bone") then
				local relOld = oldRel * b.CFrame
				local relNew = CFrame.new(relOld.Position * scale) * relOld.Rotation
				b.CFrame = newRel:Inverse() * relNew
				walk(b, relOld, relNew)
			end
		end
	end
	walk(m, CFrame.identity, CFrame.identity)
end

-- cloth: tagged for bone physics, the way SmartBone expects (its tag, and "Roots": the root bones)
function MeshLibrary.tagCloth(m: BasePart)
	local roots = {}
	for _, b in m:GetChildren() do
		if b:IsA("Bone") then
			table.insert(roots, b.Name)
		end
	end
	if #roots == 0 then
		return
	end
	m:SetAttribute("Roots", table.concat(roots, ","))
	pcall(function()
		m:AddTag(MeshLibrary.PHYSICS_TAG)
	end)
end

-- lay the kit over a built model: every part with a role gets its mesh
function MeshLibrary.dress(model: Instance, gait: string?): number
	-- (a boss in its kind's own model: what it wears over that, Hunter/BossLooks, is the kit's)
	local own, pieces = 0, false
	if model:GetAttribute("MonsterDesign") ~= nil then
		-- (a monster with a model of its own: Hunter/MonsterKit; its far version is its blocks)
		if MeshLibrary.bodyLevel == "lite" then
			return 0
		end
		local ok, n = pcall(function()
			return require(script.Parent:FindFirstChild("MonsterKit") :: any).dress(model)
		end)
		own = if ok then n else 0
		pieces = (tonumber(model:GetAttribute("BossLookParts")) or 0) > 0
		if not pieces then
			return own
		end
	end
	local solids = MeshLibrary.solids
	if not MeshLibrary.ready() and not solids then
		return own
	end
	gait = gait or (model:GetAttribute("Gait") :: string?)
	local done = 0
	-- a socket (a part with MeshId, WeaponModels) is one mesh drawn, until the kit has it, by
	-- the parts that carry MeshCover = its id: dress the sockets first, then hide what they cover
	local parts = {}
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and not p:IsA("MeshPart") and not p:GetAttribute("Dressed") and (not pieces or p:GetAttribute("BossPiece")) then
			table.insert(parts, p)
		end
	end
	-- (and a rig's part with CoveredBy = "<name>" stands in for detail that part's mesh has: R6Rig)
	local function order(p: Instance): number
		return if p:GetAttribute("KitWeapon") then -1 elseif p:GetAttribute("MeshId") ~= nil then 0 elseif p:GetAttribute("CoveredBy") ~= nil or p:GetAttribute("MeshCover") ~= nil then 2 else 1
	end
	table.sort(parts, function(a, b)
		return order(a) < order(b)
	end)
	-- (how a part drawn by a mesh, or by another's, goes unseen: a client dressing what the server
	-- built hides it only on that client, client/KitDresser)
	local conceal = MeshLibrary.conceal
	local coming = MeshLibrary.coming
	local function hide(p: BasePart, m: BasePart?)
		if conceal then
			conceal(p, m)
		else
			p.Transparency = 1
		end
	end
	-- (someone else's weapon: put together, or waiting for that with its blocks on)
	local waits: { [string]: boolean } = {}
	local joins = MeshLibrary.joinArms and MeshLibrary.armJoin and not solids and MeshLibrary.armLevel ~= "full"
	if joins then
		local laid, w, missed = (require(script.Parent:WaitForChild("ArmJoin")) :: any).lay(model, if MeshLibrary.armLevel == "none" then "box" else "lite", {
			template = template, ask = MeshLibrary.armJoin, failed = MeshLibrary.joinFailed, wear = wear, hide = hide,
		})
		done += laid
		waits = w
		MeshLibrary.missed = MeshLibrary.missed or missed
	end
	local covered: { [string]: boolean } = {}
	local dressedNames: { [string]: boolean } = {}
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and p:GetAttribute("Dressed") and p.Parent and (p:GetAttribute("ArmJoined") or p.Parent:FindFirstChild(p.Name .. "Mesh")) then
			dressedNames[p.Name] = true
			local id = p:GetAttribute("MeshId")
			if type(id) == "string" then
				covered[id] = true
			end
		end
	end
	-- (a weapon's blocks go only once every big piece of it is drawn: a blade without its grip, or half
	-- a bow, is worse than plain blocks. "Kit1_w2389": the first hand's)
	local short: { [string]: boolean }? = nil
	local function whole(cover: string): boolean
		local hand = string.match(cover, "^Kit%d+_")
		if not hand then
			return true
		end
		if not short then
			local s: { [string]: boolean } = {}
			for _, q in model:GetDescendants() do
				if q:IsA("BasePart") and q:GetAttribute("KitWeapon") and not q:GetAttribute("Dressed") and not q:GetAttribute("MeshFine") then
					local h = string.match(q:GetAttribute("MeshId") or "", "^Kit%d+_")
					if h then s[h] = true end
				end
			end
			short = s
		end
		return not (short :: any)[hand]
	end
	for _, p in parts do
		if p:GetAttribute("Dressed") or waits[p:GetAttribute("MeshId") or ""] then
			continue
		end
		local cover = p:GetAttribute("MeshCover")
		local by = p:GetAttribute("CoveredBy")
		if (type(cover) == "string" and covered[cover] and whole(cover)) or (type(by) == "string" and dressedNames[by]) then
			hide(p, nil)
			p:SetAttribute("Dressed", true)
			continue
		end
		if p:GetAttribute("KitBlock") then
			continue
		end
		local role = MeshLibrary.roleOf(p, gait)
		local weapon = p:GetAttribute("KitWeapon")
		if weapon then
			if MeshLibrary.armLevel == "none" then
				continue
			end
			local lite = MeshLibrary.armLevel == "lite" and p:GetAttribute("MeshLite")
			if type(lite) == "string" then
				role = lite
			end
		end
		local t = role and template(role)
		if role and not t and weapon and solids then
			local m, known = solids.arm(p, MeshLibrary.armLevel)
			if known then
				if m then
					m.Name = p.Name .. "Mesh"
					m:SetAttribute("KitRole", role)
					m.Parent = p.Parent
					done += 1
				end
				p:SetAttribute("Dressed", true)
				dressedNames[p.Name] = true
				local id = p:GetAttribute("MeshId")
				if type(id) == "string" then
					covered[id] = true
				end
				hide(p, m)
			end
			continue
		end
		if role and not t and weapon then
			-- (a weapon's piece: only its own mesh will do. Asked for; its blocks show until it comes)
			if MeshLibrary.arm then
				MeshLibrary.missed = true
				MeshLibrary.arm(role, MeshLibrary.armLevel == "full" or MeshLibrary.armFirst == true)
			end
			continue
		end
		if role and not t and coming and coming(role) then
			-- (its mesh is still being made: it waits for it, rather than take another)
			continue
		end
		if role and not t and p:GetAttribute("MeshStyle") ~= nil then
			-- a kit without the style: the mesh the part's MeshRole or name gives (a kit-only part
			-- with no MeshRole has no other mesh: it stays unseen)
			local asked = p:GetAttribute("MeshRole")
			if type(asked) == "string" and ROLE_SET[asked] then
				role = asked
			elseif p:GetAttribute("KitOnly") then
				role = nil
			else
				role = roleByName(p, gait)
			end
			t = role and template(role :: string)
		end
		if role and not t and p:GetAttribute("MeshRole") ~= nil then
			-- an older kit without the asked-for mesh: the part's name still finds one
			role = roleByName(p, gait)
			t = role and template(role)
		end
		if role and not t and MeshLibrary.FALLBACK[role] then
			role = MeshLibrary.FALLBACK[role]
			t = template(role :: string)
		end
		if t then
			if MeshLibrary.bodyLevel == "lite" and not weapon then
				t = liteOf(role :: string) or t
			end
			local m = t:Clone()
			local fromSize = m.Size
			m.Name = p.Name .. "Mesh"
			m:SetAttribute("KitRole", role)
			if weapon then
				wear(role :: string, m)
			end
			m.Anchored = false
			m.CanCollide = false
			m.CanTouch = false
			m.CanQuery = false
			m.Massless = true
			m.Size = p.Size
			m.CFrame = p.CFrame
			m.Color = p.Color
			m.Material = p.Material
			m.Reflectance = p.Reflectance
			m.Transparency = p.Transparency
			m.CastShadow = p.CastShadow
            -- (the generated knit texture made every outfit look messy: off, clean colours instead)
			local w = Instance.new("WeldConstraint")
			w.Part0 = p
			w.Part1 = m
			w.Parent = m
			if MeshLibrary.SKINNED[role] then
				MeshLibrary.fitBones(m, fromSize, p.Size)
				MeshLibrary.tagCloth(m)
			end
			m.Parent = p.Parent
			p:SetAttribute("Dressed", true)
			dressedNames[p.Name] = true
			local id = p:GetAttribute("MeshId")
			if type(id) == "string" then
				covered[id] = true
				-- (a socket is drawn tiny by its FallbackShape; its mesh shows it whole)
				m.Transparency = 0
			end
			if p:GetAttribute("KitOnly") then
				-- (a kit-only part is unseen as a part: its mesh is what shows)
				m.Transparency = 0
			end
			hide(p, m)
			done += 1
		end
	end
	if joins and MeshLibrary.armLevel == "lite" then
		-- (come near: its far blocks, put together, go in the frame all of its meshes are there)
		local far, bare = {}, false
		for _, m in model:GetChildren() do
			if m:GetAttribute("ArmJoin") == "box" then
				table.insert(far, m)
			elseif m:GetAttribute("KitWeapon") and not m:GetAttribute("Dressed") and not m:GetAttribute("MeshFine") then
				bare = true
			end
		end
		for _, m in if bare then {} else far do
			local w = m:FindFirstChildOfClass("WeldConstraint")
			if w and w.Part0 then
				hide(w.Part0, nil)
			end
			m:Destroy()
		end
	end
	-- what rides a kit-only part moves onto its mesh, at the
	-- place the rig asked for (attributes Rides = the part's name, RideAt, RideTurn in its space)
	for _, p in model:GetDescendants() do
		local host = p:IsA("BasePart") and p:GetAttribute("Rides")
		if type(host) == "string" and dressedNames[host] and not p:GetAttribute("Ridden") then
			local target = (p.Parent :: Instance):FindFirstChild(host)
			if target and target:IsA("BasePart") then
				local at = p:GetAttribute("RideAt")
				local turn = p:GetAttribute("RideTurn")
				local cf = target.CFrame * CFrame.new(if typeof(at) == "Vector3" then at else Vector3.zero)
				if typeof(turn) == "Vector3" then
					cf *= CFrame.Angles(math.rad(turn.X), math.rad(turn.Y), math.rad(turn.Z))
				end
				for _, w in p:GetChildren() do
					if w:IsA("WeldConstraint") then
						w:Destroy()
					end
				end
				p.CFrame = cf
				local mesh = (p.Parent :: Instance):FindFirstChild(p.Name .. "Mesh")
				if mesh and mesh:IsA("BasePart") then
					mesh.CFrame = cf
				end
				local w = Instance.new("WeldConstraint")
				w.Part0 = target
				w.Part1 = p
				w.Parent = p
				p:SetAttribute("Ridden", true)
			end
		end
	end
	return done + own
end

return MeshLibrary
