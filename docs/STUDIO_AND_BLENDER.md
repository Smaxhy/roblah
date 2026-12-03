# Studio and Blender: the BitLeveling tools

Three tools for working on BitLeveling outside the code:

- **The BitLeveling Studio plugin**: install the game into any place, preview every monster,
  outfit, weapon and Gate in the editor, check the content, open Gates while play-testing, and
  register the Blender mesh kit.
- **The Blender pipeline**: Blender, driven from scripts, models smooth meshes for the monsters,
  weapons and gear. The game puts them over its part-built models.
- **Connecting an AI or a terminal to Studio**: Studio's own MCP server, or this repo's small
  bridge.

![All 172 monsters with the mesh kit, E to S](images/blender_monsters.jpg)

## The Studio plugin

**Build it** (or use the `BitLevelingStudio.rbxmx` you were sent):

```
bash tools/build_plugin.sh        # needs rojo and lune; writes build/BitLevelingStudio.rbxmx
```

**Install it:** in Studio, open the Plugins tab and click **Plugins Folder**. Copy
`BitLevelingStudio.rbxmx` into that folder and restart Studio. The folder is
`%LOCALAPPDATA%\Roblox\Plugins` on Windows and `~/Documents/Roblox/Plugins` on a Mac. A
**BitLeveling** button appears on the Plugins tab and opens the panel.

The panel has these sections:

| Section | What it does |
|---|---|
| **GAME** | **Install / Update game** puts the whole game (the plugin carries a copy) in `ServerScriptService.LifeSimKit` and sets the place up the way the game expects. Press Play and it runs. Updating replaces it. |
| **MESH KIT** | Shows whether the place has the Blender meshes. **Register selected** turns a model imported from `kit.fbx` into the kit, and **Load by id** loads an uploaded one. **Build from data + publish** builds the meshes from `kit_mesh.json` or `world_mesh.json` (see *Getting the meshes and textures into the game* below). **Effect textures** publishes the PNGs in `tools/vfx/out`. **Remove kit** goes back to parts. |
| **PREVIEW** | Builds galleries in front of the camera, in `Workspace.BitLevelingPreview`, with the mesh kit if the place has it. **Monsters**: every kind, by rank. **Outfits**: all 59 presets, a row per shelf. **Weapons**: all 202, a row per family, grouped by class, with star ratings, Shiny ones and their elements. **Accessories**: all 106, a row per class. **Gates**: every rank and a Red Gate, swirling. **Clear previews** removes them. |
| **CHECKS** | **Validate content** checks every card, id and reference. **Simulate 20 lives** runs headless lives and reports median age, awakenings, fates and crashes. Both run on the game installed in the place, so an edit made in Studio is checked in Studio. |
| **PLAY TEST** | While the game runs (Play or Run, Server view): pick a rank, then open a **Gate**, a **Break** or a **Red Gate** at a free site in the live city. |
| **BRIDGE** | Connects to `tools/studio_bridge/bridge.py` (see below). |
| **LOG** | What happened. |

Every button that changes the place is a single undo step.

The plugin carries the game with all its scripts switched off. A plugin runs every Script inside
it, and the game's installer must only ever run in a game. **Install** switches those scripts back
on in the copy it puts in the place.

## The Blender pipeline (`tools/blender`)

Blender runs here as a Python module (the `bpy` package, Blender 5), with no window. On any
machine with Python 3.11 or newer:

```
tools/blender/run.sh                 # sets up Blender on first run, then does all of the below
```

1. `dump_layout.luau` builds every monster, weapon and outfit with the game's own builders and
   writes each part's size, position, colour and **role** to `out/layout.json`. A role is a
   monster's head, a beast's leg, a wing, a blade, a crossguard, a pauldron, a cape...
   (`Hunter/MeshLibrary.roleOf`).
2. `kit.py` models **one mesh per role (276)** in the part's own space, fitted to its box. Each
   shape is built from code: rounded boxes bent, tapered and roughened; shapes turned on an axis
   for limbs, horns, tails and crystals; flat outlines for wings, blades, axe heads, shields and
   capes; and **sculpted solids** (`sdf.py`): spheres, ellipsoids, tapered capsules, rounded
   boxes and rings blended smoothly together and carved, skinned by surface nets and decimated
   to the role's triangle budget, for everything organic (heads, torsos, limbs, hands, paws,
   claws, golems, hoods, armour). It writes:
   - `out/kit.fbx`: one object per role, named by role
   - `out/kit.blend`: the same meshes, to open in Blender's own window
   - `out/kit.json`: each role's triangles and vertices, and the R6 boxes (below)
   - `out/kit_mesh.json`: the same meshes as data (below), for Studio to build them itself
3. `preview.py` lays the kit over the real layouts and renders contact sheets with Cycles.
   These are the images in `docs/images/blender_*.jpg`.

![The kit, one mesh per role](images/blender_kit.jpg)

All 59 outfit presets and all 202 weapons, as the game dresses them with the kit:

![The outfit presets with the kit](images/blender_outfits.jpg)

![Every weapon with the kit](images/blender_weapons.jpg)

**The second set: shapes a part asks for.**
A builder can request a mesh by name with the part's `MeshRole` attribute, and the outfits and
weapons do. Those meshes are:
- shields (round, kite, tower, buckler)
- curved and wide blades, a double axe, a leaf spearhead, a trident, a flanged mace, an orb cage,
  a staff crescent, a war fan
- robe skirts and wide sleeves, a cowl, a spiked pauldron, winged and horned helms, a crown, a
  gauntlet, a boot, a belt pouch
- two pieces of cloth with bones

A third set models 31 monster families (elves, dwarves, insects, undead, demons, plants,
elementals), a fourth set models the R6 characters themselves (below), a fifth sculpts every
other part of a monster, and a sixth is a boss's extra detail: 212 meshes in all.

**The fifth set: every monster part.** The humanoid head, torso, arms and legs, a beast's body,
legs, skull and muzzle, the golems, hoods and plate armour are sculpted solids, and every other
part a monster is built from has a mesh: hands (fists), feet, paws, hooves, claws, fangs, spikes,
jaws with teeth, noses, brows, feathers, loincloths, moustaches, crests of hair, wing bones,
beaks, boulders, moss, branches, roots, petals, a flower, a treasure chest and its lid, a tongue,
a spine, a pelvis, wrapped grips. `MeshLibrary` gives them by the part's name
(`CREATURE_NAMES`, a few by gait); a block no name places gets a soft mesh by its shape (the
rig's `byShape`), so only balls (eyes, orbs, knees) are left as parts. Where a kit mesh already
has what a few parts drew (a beast's chest and belly, a hood's top, back and sides), those parts
are `CoveredBy` it.

**The sixth set: a boss's extra detail (`Monsters.bossDetail`).** A boss is an ordinary kind
stood up 10 to 30 studs tall in its own room. When the server marks the model a boss (its `Boss`
attribute, after scaling it), it gets more than the kind wears in a pack: a spiked crown (or
great curled horns on a helm, a drake's or a bat's head), layered spiked pauldrons, a glowing
rune-core on its chest, a ridge of spines down a beast's back, torn wings; a crown or pauldrons
it already wears are given the grander mesh. They are unseen `KitOnly` parts asked for with
`MeshRole`, so ordinary monsters of the kind carry nothing extra, and with no kit nothing is
added at all.

![The 22 bosses with their extra detail](images/blender_bosses.jpg)

**The kit as data (`out/kit_mesh.json`, `out/kit_mesh.json.gz`, `Hunter/MeshData`).** The same
meshes as numbers, for Studio to build each with an `EditableMesh`: per role, `v` positions and
`n` normals (flat arrays, the role's unit box, Roblox axes), `t` triangles (0-based, counter-
clockwise from outside), and bones and weights for the two cloth roles. No UVs: the kit's
meshes take their part's colour and material. `kit.py` writes it plain and gzipped (the bridge
reads the `.gz`). `MeshData.arrays(entry, scale?)` gives plain 1-based arrays,
`MeshData.fill(editableMesh, entry)` builds one (vertices, triangles, corner normals). A
MeshPart made from an in-memory `EditableMesh` is not saved with a place, so each mesh is then
published and the kit remade from the ids: see "Getting the meshes and textures into the game".
`tests/kit_mesh_check` checks every role in the file is in `MeshLibrary.ROLES` (and back), every
triangle index is in range, and the gzipped copy holds the same.

### The characters: smooth R6 bodies, fists, hair and clothes (the fourth set)

![Before: the characters as parts](images/characters_before.jpg)

![After: the same characters with the kit](images/characters_after.jpg)

![More characters with the kit](images/characters_more.jpg)

Every R6 rig (yours, the party's, the opening's, every civilian in the live city) wears the kit.

**The body (`body_*`).** Each of the six R6 parts gets a mesh welded to it. The parts keep their
Motor6Ds, so the Roblox animations play as they always have.
- **Head:** a rounded skull, cheeks, a jaw and a chin on a short neck. Its front is flat where
  the face is drawn, and `MeshLibrary` settles the FacePlate just in front of it (`FACE_GAP`).
- **Torso:** a chest, a slight waist, shoulder blades, and shoulders that slope from the neck.
- **Arms:** the top is a surface of revolution about the shoulder joint (X through y 0.5 of the
  arm), so a swinging arm turns into itself and never opens a gap or pokes out. Below it: a
  deltoid, an elbow at the back, a forearm and a wrist.
- **Legs:** a thigh, a knee cap, a calf, an ankle and a trouser hem over the shoe.
- **Shoes and boots:** a sole, a toe box, a heel and a collar (`shoe`, `shoe_low`, `boot`,
  `boot_tall`, `sole`, `toe_cap`).

![The body meshes, still and in stride](images/characters_body.jpg)

**Kit-only parts.** R6Rig adds a few parts that carry the attribute `KitOnly`. They are
invisible as parts, so with no kit the rig looks exactly as before. With the kit, their meshes
show:
- `RightFist` and `LeftFist` (`hand_r`, `hand_l`): closed fists with the fingers together and a
  thumb over them, curled round a grip hole. The parts that stood in for a hand (the skin
  `Hand` below a sleeve, a glove's box, a gauntlet's knuckles) carry `CoveredBy` = the fist,
  and the fist takes the glove's or the gauntlet's colour and material.
- `Hips` (`body_hips`): the seat of the trousers over the tops of both legs, so a stride never
  shows the hip joints.
- `HairShell` (`hair_shell`, `hair_tied`): a sculpted haircut for block hair, which every NPC
  wears. It has volume, chunky locks, a nape, and a side-swept fringe kept above the brows (or
  a tied-back one for ponytails, buns, braids and slicked hair). The block hair's cap, back and
  fringe stand in for it. Spikes, tails, buns, side locks and long falls get meshes of their own.

Rings, claws and a rune on the back of a glove **ride** the fist: the attributes `Rides`,
`RideAt` and `RideTurn` tell `MeshLibrary.dress` where to move them once the fist is drawn.

**The weapon in the fist.** `R6Rig.gripFists` runs after a weapon is attached (call it again
after re-arming a rig some other way). For each hand it finds the rod-like weapon piece whose
axis passes nearest the resting hand: a sword's grip, a spear's shaft, a bow's riser, a
crossbow's stock. It then turns the fist so that piece runs through the hole:
- the back of the hand faces out;
- the wrist goes toward the forearm, bent forward round an upright shaft.

Upright weapons (staffs, spears, polearms, axes, hammers) stand in front of the hand, and bows
are held in front of the left fist with the string turned out. No shaft goes through a forearm
any more. `tests/live_build_check` checks both rules for all 202 weapons.

![Every weapon family in the hand, front and side](images/characters_fit.jpg)

**Every piece of clothing (`MeshLibrary.rigRole`).** A piece's name says what it is
(`RIG_NAMES`: a Cuff, a Lapel, a ChestPocket...). Its proportions must agree with that mesh
(`SHAPE_OF`: a long thin Strap is no button), or the part's shape decides. That gives 40-odd
kinds of mesh:
- **Swept round the body:** bands, cords, wide bands, flared hems, rolls, tubes, plated and
  laced tubes, flared trouser legs, short and long sleeves domed over the shoulder, collars,
  mantles, pleated skirts, the torso shell, and straps that loop round the chest. Each is a
  profile swept round the limb's own rounded-square section, so it hugs any limb at any size.
- **Flat:** panels with a hem, plates with a rolled rim, pockets with a flap, strips, badges.
  Most come in a twin that is thin along X instead of Z.
- **Small:** studs, cut gems, buckles, knots.
- **Lines:** seams, creases and zips.
- **On the head:** domes and brims for hats.
- **Anything left:** a soft-bevelled box, or a soft disc for a cylinder part.

Balls are round already and keep their shape. `tests/live_build_check` builds every option of
every look field, every accessory and every preset (688 looks), and checks that no hard box is
left.

**The cost** (`tests/live_build_check` prints it):

| | Average | Worst |
|---|---|---|
| Parts, dressed | 56 | 144 |
| Parts, without the kit | 32 | |
| Dressed against undressed | 1.8x | 2.0x |
| Mesh triangles per character | ~13,000 | 28,200 |

The parts count includes the invisible part under each mesh. The roles are low-poly: a few
hundred triangles each, with about 1,150 for the sculpted head and 1,100 for the torso (a
jacket's shell, cut from the same solid with its placket, seams, folds and hem, 1,150). The
live city's civilians use the same rigs. Roblox lowers a MeshPart's detail with distance on its
own.

**Keeping R6Rig in step with the meshes.** R6Rig places the fists and the hair shells from boxes
that must match the meshes: `R6Rig.FIST` (the fist's box and where its grip hole is) and
`R6Rig.HAIR`. `kit.py` writes them into `out/kit.json` and prints them as Luau.
`tests/live_build_check` fails if R6Rig's copy differs. After changing `hand()` or
`hair_shell_mesh()` in `kit.py`, paste the printed lines into R6Rig.

**Getting the new meshes into a place.** Re-import `tools/blender/out/kit.fbx` (Home > Import 3D),
select the model, and press **BitLeveling panel > MESH KIT > Register selected**. The panel lists
any role the place's kit is missing. An older kit still works: a part whose role isn't in it
stays a part, and so does a kit-only part (which stays unseen). With no kit at all, every
character falls back to parts.

**Previews for the characters** (`tools/blender/run.sh preview.py <mode>`):
- `closeup`: the close-ups above, front and back, weapon in hand.
- `body`: the body alone, from four sides and in stride.
- `fit`: every weapon family in the hand, front and side (`fit:sword,staff` for a few).
- `walk`: characters mid-stride, to check the shoulders and hips.
- `closeup-parts`: the same close-ups with no kit.

These modes draw the face from the FacePlate's frames, settle it as the game does, and move
riders onto the fists. `BL_KIT=<kit.py> BL_LAYOUT=<layout.json>` renders with another kit and
layout, which is how the "before" picture was made.

`lune run tools/blender/dump_layout.luau -- census` lists every part any look can make, with its
sizes, shapes, limbs and role (`out/census.json`).

![The R6 walk with the kit](images/characters_walk.jpg)

**The seventh set: the player's model (55 roles, `MeshLibrary.PLAYER_ROLES`).** A part asks for
one of these with its `MeshStyle` attribute; a kit without it gives the part the mesh its
`MeshRole` or its name gives (a kit-only part with neither stays unseen), so an older kit still
works.
- **The gear tiers:** a sculpted and an ornate cuirass, round, layered and winged pauldrons
  (the layered and winged are the right arm's; R6Rig turns the left one round), a gorget,
  tassets, greaves, an ornate belt, a crested and a great helm, a peaked hood, a half mask, an
  ornate circlet, a mitre, a pointed hat, a long coat's skirt, a halo ring.
- **The accessories:** a mana crystal pendant, a guild badge, a licence card.
- **The body:** a torso for each build (`body_torso_slim`, `_athletic`, `_broad`, `_heavy`),
  thicker arms for broad and heavy (`body_arm_r_thick`, `_l_thick`), open hands at rest
  (`hand_rest_r`, `_l`: the fist's box, so the same kit-only part places either), a nose
  (`face_nose`, on the flat of the face).
- **24 sculpted haircuts** (`hair_wolf` ... `hair_shaggy`): each sculpted in the head's space
  from a cap that stands off the skull by a thickness that changes round the head, cut along a
  hairline, with locks, falls, tails, buns and braids blended in. R6Rig places the kit-only
  `HairShell` with each one's own box, `R6Rig.HAIR[role]`, which `kit.py` prints and writes to
  `out/kit.json` (`tests/player_look_check` checks they agree).
- Thin shells resist one decimation pass: `squeeze` decimates again to the role's budget.

**The eighth set: what a Hunter wears (8 roles, also in `MeshLibrary.PLAYER_ROLES`).** Small, a
few hundred triangles each: `ring_band` (a ring's band and bezel, riding the fist round the index
finger), `pendant_drop` (a teardrop for crystal drops and earrings), `medallion` (a round piece
with a rim and a boss: lockets, holy suns, coins, medals, brooches, charms), `chain_v` (a
necklace's chain, high at the back and dipping to a point at the front), `torc` (a twisted neck
ring open at the front, its ends knobbed), `goggles` (two lens cups and a bridge), `mask_domino`
(an eye mask curved round the face, two eye holes, swept to points at the temples) and
`visor_band` (a band wrapped across the eyes). The other accessories wear the gear's meshes
(`circlet_ornate`, `leaf_crown`, `halo_ring`, `crystal_pendant`, `guild_badge`, `licence_card`,
`pauldron_round`, `loop_x` for hoops and ear cuffs) or what their names give (bracers, belts,
pouches, quivers). Without the kit every piece is drawn round: balls, discs, rings round the neck
and head, ellipsoids (`tests/player_look_check` 9 checks no accessory is left a box).

**The triangle budget.** The heaviest dressed character is now a gear set (ranger S, about
28,600 triangles, under the 30k budget; six accessories on the healer's S set, about 28,200); the bands every rig wears many of are lighter (224
triangles, from 440).

![The fighter, E to S, with the kit](images/player_lineup_fighter.jpg)
![Faces and the sculpted haircuts](images/player_faces.jpg)

**Previews of the gear tiers.** `lune run tools/blender/dump_layout.luau -- looks` writes
`out/looks.json` (every class's set at each rank, weapon in hand, the rank's aura as its emitters
and lights; heads with every expression and haircut), then:
- `preview.py lineups` (or `lineups:fighter,mage`): one picture per class, E to S; the aura is
  drawn as glowing motes and lights where the game emits it
- `preview.py close:<class>`: the six sets front and back, close
- `preview.py faces` (or `faces:Wolf,Hime`; `BL_FACEW=1.6` for the face alone)
- **without the kit:** `NOKIT=1 lune run tools/blender/dump_layout.luau -- looks` and
  `BL_NOKIT=1 preview.py lineups`: the characters as parts, as a place with no kit shows them.
  The dump records each part's SpecialMesh and the previews draw it (a sphere, the classic head).
- **accessories:** `lune run tools/blender/dump_layout.luau -- accessories` (`NOKIT=1` as parts,
  `ACC_IDS=a,b` some pieces) then `preview.py accessories` (`BL_NOKIT=1`): each piece close on
  where it's worn (`out/acc_pieces.png`) and each class in six at once (`out/acc_sets.png`).

![Accessories, each where it's worn, without the kit](images/player_accessories_nokit.jpg)

**Effects on a Hunter's body.** `lune run tools/vfx/player_fx_sheet.luau && python3
tools/vfx/render_fx.py player` draws client/PlayerFx's effects (`tools/vfx/shots/player_fx_sheet.png`).

![Effects on a Hunter's body](images/player_fx_sheet.jpg)

**Cloth that swings (SmartBone).**
- **The meshes.** The cape and the scarf in the kit are skinned in Blender: an armature (the cape
  has 3 chains of 4 bones, the scarf 1 chain of 4), with weights painted across the cloth and
  exported with the FBX. Studio's importer turns them into MeshParts with Bones.
- **In the game.** Hanging capes, banners, veils, robe tails and scarves wear them.
  `Hunter/MeshLibrary` moves the bones when a cape is resized and tags the cloth the way
  [SmartBone](https://devforum.roblox.com/t/smartbone-2-simulated-physics-and-collision-solution-for-bones/2728928)
  expects (the CollectionService tag `SmartBone` and a `Roots` attribute).
- **The physics.** `client/ClothPhysics.luau` runs it: each bone chain is a little rope that
  keeps its momentum, so the cape trails behind a running Hunter. It falls under gravity, is blown
  by a gentle wind, springs back toward its shape, and stays out of the body.
- **The real SmartBone.** If you install SmartBone 2 in the game (as `ReplicatedStorage.SmartBone`),
  ClothPhysics stands aside and SmartBone drives the same cloth.

`tests/cloth_check` checks that the cloth hangs, trails, settles, and that its bones scale and
get tagged.

**Animated.** The monsters wear the kit and still move: their meshes ride on the jointed parts
that `client/MonsterAnim` animates. `tools/blender/run.sh preview.py anim` renders them walking,
trotting, crawling, flying and coiling in Blender with the game's own gaits.

![The monsters walking, rendered in Blender](images/blender_monsters_walk.gif)

**How the game uses it.** Every part with a role gets the kit's mesh for that role (a MeshPart
the part's size, colour and material, welded over it), and the part goes invisible. A MeshPart
stretches its mesh to its Size, so one mesh fits every part that plays the role. A goblin's head
and an ogre's are the same mesh at different sizes and colours, and animation keeps working
because the joints are untouched. With no kit, everything stays parts.

**Getting the kit into the game.** Either way, the game finds it on its own.

- **No API key (recommended):** in Studio, **Home > Import 3D** and choose
  `tools/blender/out/kit.fbx`. Studio uploads the meshes to your account as part of importing.
  Select the model it made, then **BitLeveling panel > MESH KIT > Register selected**. The kit is
  saved in the place (`ReplicatedStorage.BitLevelingMeshKit`). You can delete the imported model
  afterwards.
- **Open Cloud:** create an API key with the Assets API's write permission
  (create.roblox.com > Open Cloud > API Keys), then:
  ```
  ROBLOX_API_KEY=... python3 tools/blender/upload.py --user <your user id>    # or --group <id>
  ```
  This uploads `kit.fbx` as a Model and writes its id into `src/shared/Hunter/MeshAssets.luau`.
  The server then loads it with InsertService. That works for assets owned by the game's
  owner, so upload as the user (or group) that owns the game.

**Editing a mesh by hand:**
1. Open `out/kit.blend` in Blender and change any object. Keep its name, and keep it filling
   its box: the game stretches the mesh's bounding box to the part.
2. Export with **File > Export > FBX** and **Apply Transform** ticked.
3. Re-import, then **Register selected** again.

To change a shape in code instead, edit its function in `kit.py`.

## The world kit: the city, the dungeons, the sparring hall

The places are built from parts on the server (`server/HunterLive/Map`, `DungeonBuilder`,
`Arena.build`), and the parts are the game until a kit is in. Each part a mesh can draw carries
attributes its builder sets:

| Attribute | Means |
|---|---|
| `WorldRole` | what it is: `facade_brick`, `windows_office`, `lamp_street`, `car_suv`, `arch_stone`, `brazier`, `rock_mass`... (179 roles, listed in `Hunter/WorldKit.ROLES`) |
| `WorldTurn` | degrees about the part's Y: a facade's windows look out of their face, a car runs along the part's X |
| `WorldCover` | a part only there for the parts-built look (a car's cabin, a lamp's arm, a brazier's bowl, an arch's jambs): the mesh of the role around it draws it, and it's hidden |

```
lune run tools/blender/world_layout.luau        # every part of every place, with its role -> out/world_layout.json
tools/blender/run.sh world.py                   # the meshes -> out/world.fbx, out/world_mesh.json(.gz), out/world.json,
                                                #   src/shared/Hunter/WorldKitMeshes.luau (the piece table)
tools/blender/run.sh preview.py world all       # before and after, from the same cameras -> out/world/
tools/blender/run.sh preview.py world sheet     # every mesh on its own -> out/world/sheet_*.png
```

`world.py` (shapes in `world_geo.py`, roles in `world_city.py` and `world_dungeon.py`) models each
role in studs, in the part's own space, at the size the builders make it. A role is one or more
**pieces**, each a mesh with a **look** (the part's own colour and material, a shade of it, its
building's, or a fixed one: glass, iron, a lit lens) and a box in the part's size, so a lamp's arm
or a car's roof can reach outside the part. Window rows and a few other roles come in variants
picked by the part's width (as many bays as fit) or by where it stands (rocks, rooftop units).
`Hunter/WorldKit` lays the pieces as MeshParts under each part (anchored, no collision, no query),
hides the part and keeps its collision; a dungeon door's meshes go when the door does. Every place
built is watched, so a kit that arrives later (Studio's import, `Hunter/KitFromIds` at start) dresses
the city and every dungeon still standing when it comes. `tests/world_kit_check` holds all of this.

![The places as parts, and with the world kit, from the same cameras](images/world_kit.jpg)

## Getting the meshes and textures into the game

The meshes and effect textures are made here, in the repo. Roblox has to host them before a game
can use them: every mesh and picture is an asset on a Roblox account. You don't need an Open Cloud
key. Studio publishes them as you, the person signed in to Studio, through
`AssetService:CreateAssetAsync` (`src/plugin/Lib/MeshImport.luau`).

| What | Made by | Becomes | The game finds it in |
|---|---|---|---|
| Characters, monsters, weapons, gear (214 meshes) | `tools/blender/kit.py` -> `out/kit_mesh.json` | MeshParts in `ReplicatedStorage.BitLevelingMeshKit` | `Hunter/MeshLibrary` |
| City, dungeons, sparring hall (413 meshes) | `tools/blender/world.py` -> `out/world_mesh.json` | MeshParts in `ReplicatedStorage.BitLevelingWorldKit` | `Hunter/WorldKit` |
| Effect textures (35) | `tools/vfx/make_textures.py` -> `tools/vfx/out/*.png` | Image ids in `Hunter/VfxAssets.luau` | `client/CombatFx` and the other effects modules |

Each published mesh's id is also written to `src/shared/Hunter/MeshIds.luau`. When a place
doesn't already have a kit, the server makes its MeshParts again from those ids at start
(`Hunter/KitFromIds`). So once the ids are committed, a place built fresh from the repo with Rojo
has every mesh, with no import. Every route picks up where it left off, and nothing is published
twice.

**1. With the plugin** (nothing else running):
- **MESH KIT > Build from data + publish**, then pick `tools/blender/out/kit_mesh.json`. Do it
  again with `world_mesh.json` (the repo keeps it gzipped: unzip `world_mesh.json.gz` first;
  any archive tool opens a `.gz`). This takes a while; the LOG shows progress.
- **Ids -> MeshIds** writes `ServerStorage.MeshIds`. Copy it over
  `src/shared/Hunter/MeshIds.luau`.
- **Effect textures (pick the PNGs)**: select everything in `tools/vfx/out`. The game in the
  place uses them at once. Copy `ServerStorage.VfxAssets` over
  `src/shared/Hunter/VfxAssets.luau`.
- **Preview from data** builds the meshes for this Studio session only, without publishing,
  for a quick look.

**2. With the bridge** (writes the id files in the repo for you):

```
python3 tools/studio_bridge/bridge.py serve      # leave running; Studio: BRIDGE > Connect
python3 tools/studio_bridge/bridge.py import all # kit, world, then vfx
```

**3. From an AI tool's "run code" in Studio, or the Command Bar** (no plugin): with `serve` running,
`python3 tools/studio_bridge/bridge.py chunk kit|world|vfx` prints one self-contained chunk of
Luau. Run it until it reports 0 left. It fetches the data from the bridge on `127.0.0.1`, so if
Studio says HTTP requests are off, turn on **Game Settings > Security > Allow HTTP Requests**.

The two cloth meshes, `cape_skinned` and `scarf_skinned`, swing on Bones, and Bones only come in
through `kit.fbx`. For those two, use Studio's **Import 3D** with **Register selected**. Until then,
hanging capes and scarves stay as parts.

## Connecting an AI tool or a terminal to Studio

**Studio's built-in MCP server** is the standard way to connect AI tools, Claude Code included.
In Studio: **Assistant > Manage MCP Servers**, turn on Studio as an MCP server, and use **Quick
Connect** for your client (see Roblox's
[Connect to the Roblox Studio MCP server](https://create.roblox.com/docs/studio/mcp)). A Claude
Code session on the same computer, opened in this repo, can then run Luau in your open place and
read its output. Roblox's older open-source server
([Roblox/studio-rust-mcp-server](https://github.com/Roblox/studio-rust-mcp-server)) now points to
the built-in one.

**This repo's bridge** works without any of that, from any terminal or script on the computer:

```
python3 tools/studio_bridge/bridge.py serve            # leave it running
# Studio: BitLeveling panel > BRIDGE > Connect
python3 tools/studio_bridge/bridge.py run "print(#workspace:GetChildren())"
python3 tools/studio_bridge/bridge.py run --file tools/studio_bridge/smoke.luau
```

`smoke.luau` checks the installed game inside Studio:
- the content validates
- every outfit and monster builds, with the kit if the place has it
- during a play test, a Gate opens in the live city

Only programs on your own computer can reach the bridge. It refuses requests from web pages,
and it only runs code while you have **Connect** switched on.

**Blender's window (optional):** to drive Blender's window from an AI tool (rather than headless
scripts like `tools/blender`), there is
[ahujasid/blender-mcp](https://github.com/ahujasid/blender-mcp), now published as
`mcp-for-blender`: a Blender add-on plus an MCP server.

## Testing

```
lune run tests/plugin_check          # needs build/BitLevelingStudio.rbxmx (bash tools/build_plugin.sh)
lune run tests/cloth_check           # the cloth physics and skinned kit meshes
python3 tests/bridge_check.py
lune run tests/live_build_check      # includes the mesh kit dressing every monster, weapon and outfit
```

What these cover:
- **plugin_check**, on real Roblox instance types:
  - the built plugin runs nothing of the game's
  - Install and Update work
  - the kit registers from an imported model (importer suffixes, nesting)
  - all five galleries build, one model for everything the game has, standing on the floor
  - Validate and Simulate run on the game's modules
  - the panel builds, and its Install button installs
- **bridge_check**: the round trip, errors, refusing web pages and requests without the bridge's
  header, and the timeout.
- **live_build_check**, for the characters:
  - with the kit, no hard box is left on any of 688 looks
  - the kit-only parts are drawn, and stay unseen with no kit
  - the face settles onto the kit's head
  - R6Rig's fist and hair boxes match `out/kit.json`
  - every weapon's grip runs through the fist that holds it, and no shaft, grip or riser goes
    through a forearm
  - it prints parts and triangles per character
- **outfits_check**: every option builds, part budgets, faces stay visible, and every MeshRole
  (the kit-only roles included) is on a part shaped for it.

What none of this can do is run Studio itself (Studio runs only on Windows and macOS). The first
real run of the plugin is in your Studio.
