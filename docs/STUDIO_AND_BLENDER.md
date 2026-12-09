# Studio and Blender: the BitLeveling tools

Tools for working on BitLeveling outside the code:

- **The BitLeveling Studio plugin**: install the game into any place, preview every monster,
  outfit, weapon and Gate in the editor, check the content, open Gates while play-testing, and
  register the Blender mesh kit.
- **The Blender pipeline**: Blender, driven from scripts, models smooth meshes for the monsters,
  weapons and gear. The game puts them over its part-built models.
- **More tools for the pipeline**: OpenCV render QA and contact sheets, quad remeshing
  (QuadWild), sewn and draped garments (GarmentCode), beauty and dataset renders (BlenderProc),
  installed by `tools/blender/setup_tools.sh`.
- **Connecting an AI or a terminal to Studio**: Studio's own MCP server, or this repo's small
  bridge. Also blender-mcp, for driving Blender's own window.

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
2. `kit.py` models **one mesh per role (282: 276 modelled, 6 draped garments)** in the part's own space, fitted to its box. Each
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

### The characters: smooth R6 bodies, the round head, hair and clothes (the fourth set)

![Before: the characters as parts](images/characters_before.jpg)

![After: the same characters with the kit](images/characters_after.jpg)

![More characters with the kit](images/characters_more.jpg)

Every R6 rig (yours, the party's, the opening's, every civilian in the live city) wears the kit.

**The body (`body_*`).** Each of the six R6 parts gets a mesh welded to it. The parts keep their
Motor6Ds, so the Roblox animations play as they always have.
- **Head:** none. The head is the classic round Roblox head (a `SpecialMesh` of type Head on
  the Head part, with or without the kit), and the kit never dresses it. Hair, helms, hoods,
  hats, masks and the face sit on it. There is no nose and no ear anywhere.
- **The face:** Frames on three `FacePlate`s (a SurfaceGui each: the middle, and an eye on each
  side) turned round the head so the face follows its curve from the front and at 3/4
  (`R6Rig.FACE`). The eyes are big, in the look's eye colour, with a pupil, two highlights,
  lashes and an upper lid line; thin brows; a small mouth for each expression. Glowing eyes go
  on a `Glow` SurfaceGui on each plate. Frames, UICorner and UIStroke only.
- **Torso:** a chest, a slight waist, shoulder blades, and shoulders that slope from the neck.
- **Arms:** the top is a surface of revolution about the shoulder joint (X through y 0.5 of the
  arm), so a swinging arm turns into itself and never opens a gap or pokes out. Below it: a
  deltoid, an elbow at the back, a forearm, and the arm's end, rounded (`arm_cap` over it). R6
  has no hands, so there is no hand mesh.
- **Legs:** a thigh, a knee cap, a calf, an ankle and a trouser hem over the shoe.
- **Shoes and boots:** a sole, a toe box, a heel and a collar (`shoe`, `shoe_low`, `boot`,
  `boot_tall`, `sole`, `toe_cap`).

![The body meshes, still and in stride](images/characters_body.jpg)

**Kit-only parts.** R6Rig adds a few parts that carry the attribute `KitOnly`. They are
invisible as parts, so with no kit the rig looks exactly as before. With the kit, their meshes
show:
- the caps at the arm's end (`arm_cap`): a glove, a skin band below a sleeve, a ring. Their
  stand-ins (a band round the block arm) carry `CoveredBy` = the cap, so with the kit only the
  cap shows, sized to the kit's narrower forearm.
- `Hips` (`body_hips`): the seat of the trousers over the tops of both legs, so a stride never
  shows the hip joints.
- `HairShell` (`hair_shell`, `hair_tied`): a sculpted haircut for block hair, which every NPC
  wears. It has volume, chunky locks, a nape, and a side-swept fringe kept above the brows (or
  a tied-back one for ponytails, buns, braids and slicked hair). The block hair's cap, back and
  fringe stand in for it. Spikes, tails, buns, side locks and long falls get meshes of their own.
  Without the kit the block hair is drawn from parts alone: 28 styles (`R6Rig.BLOCK_STYLES`, one
  for every sculpted cut), a cap and back, a fringe of tapered locks (WedgeParts laid on the round
  head), side locks, tufts, and per style spikes, tails, buns, a crest or curls. Pieces named as the
  kit's features (`HairSpike`, `HairTail`, `HairBun`, ...) are drawn by the kit's meshes; the rest
  carry `CoveredBy` and give way to the sculpted cut. The mohawk and the top knot have their sides
  bare, as their kit cuts do (`bare = true`): standing in for anything but their own cut they get
  no `HairShell` (the plain kit hair would cover the head), and their kit cut tucked under a lid
  leaves the head bare there. Without the kit a dome lid is a ball (the smooth pass), and the fit
  measures it as one.

A ring is a band round the arm's end with its stone in front; claws come out of the bottom of
the arm.

**The weapon at the bottom of the arm.** R6 has no hands: a weapon is held where Roblox holds a
tool (`RightGripAttachment`, the bottom of the arm). WeaponModels stands a staff, a spear, a bow
or a slab a little in front of the arm's end, so `R6Rig.build` slides each arm's pieces back
until the nearest is within reach of the grip point, but never so far that a shaft, a riser or
a bow's limb runs up into the forearm. A shield strapped on the forearm's side stays where it
is, and so do the floating grimoire and the runestones that circle the wrist. Swords, daggers,
greatswords and pairs sit at the arm's end already. `tests/player_look_check` and
`tests/live_build_check` check every weapon with the kit and without.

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

**Keeping R6Rig in step with the meshes.** R6Rig places the hair shells from boxes that must
match the meshes (`R6Rig.HAIR`). `kit.py` writes them into `out/kit.json` and prints them as
Luau. `tests/live_build_check` fails if R6Rig's copy differs. After changing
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
- **24 sculpted haircuts** (`hair_wolf` ... `hair_shaggy`): modelled in `tools/blender/hair.py`,
  in the head's space, the way stylised anime hair is: out of clumps. Each lock is a lens swept
  along a smooth path that swells and tapers to a point: a fringe breaking the forehead line (its
  tips above the brows, which R6Rig draws in the hair's colour), side locks framing the face,
  volume on top from the crown's whorl, layered tufts at the back and the nape, and what the cut
  is (falls, tails, buns, a braid, spikes, locs, a crest), laid over a thin cap that tucks its
  edge into the skin. Hair combed toward one point (slicked back, pulled back to a braid's tie,
  drawn up to a knot, or out from a buzz cut's whorl) is a `pole_cap`: its grid and grooves run
  along great circles through that point, so the comb's lines read front to back, not round the
  head. Clipped and shaved hair is thin and fades out in a ragged hairline (the mohawk's strip
  on bare skin), and below the buzz cut's and the top knot's, `stubble`: short flecks flat on
  the skin that thin out. The afro is a cloud of round curls (`puff`: one low dome each, set on a
  jostled spiral) over a smooth under-layer that fills the gaps. Each lock and curl keeps its
  own vertices, so the shading breaks between clumps and one dye colour still reads as strands;
  nothing is decimated (about 1,600 to 3,500 triangles a cut; `pack_kit.py` keeps them whole up
  to `KIT_CAP_HAIR`). The front hairlines stay above the brows and nothing lies on the face's
  plates. R6Rig places the kit-only `HairShell` with each one's own box, `R6Rig.HAIR[role]`,
  which `kit.py` prints and writes to `out/kit.json` (`tests/player_look_check` checks they
  agree, and works out `R6Rig.HAIR_FIT` from the meshes).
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

**The ninth set: draped garments (6 roles, from `garments.py`).** `robe_long`, `cloak_hooded`,
`coat_skirt_draped` (GarmentCode's `coat_skirt`: the kit already has its own `coat_skirt` for the
long coats), `cape_draped` (GarmentCode's `cape`), `sleeve_loose_r` and `sleeve_loose_l`. `kit.py`
takes them from `out/garments.json` as they are (already in their unit boxes) into `kit_mesh.json`
(and the `.gz`), `kit.json` and `kit.fbx`; `kit.py garments` puts a new `garments.json` into the
data files alone, without modelling the kit again (`kit.fbx` gets it on the next full run). Each
one's box on its part is `R6Rig.GARMENT[role]` (`kit.py` prints it and writes it to `kit.json`'s
`r6.garment`; `tests/player_look_check` 10 checks they agree). R6Rig puts one on with
`garmentOn`: a kit-only part on the garment's R6 part (a torso garment widened in X and Z for the
build's pad), with the part-built pieces it replaces marked `CoveredBy` it, so with no kit, or a
kit that hasn't got it, the parts show as before. Where they are worn:
- **Long robes** (`robe = "long"`, no plate over them): `robe_long` over the skirt, its hem, panel
  and runes. Plate over a robe keeps the part-built skirt (the drape would hide the cuirass).
- **A robe's sleeves** (bell, layered, wide): `sleeve_loose_r` / `_l` from the shoulder.
- **A knee-length coat** (`coatSkirt = "knee"`): `coat_skirt_draped` over the back, sides and hem.
  The long coats keep the kit's `coat_skirt`.
- **A robe's cloak** (`cloak = true`, the travelling robe): `cape_draped`, gathered at the shoulders.
- **The hood-up cloak** (`back = "hood_cloak"`, new; the Wanderer's Hooded Cloak accessory wears
  it): `cloak_hooded`, its hood up. With the kit the haircut goes under the hood (the block hair
  that stood in for it stands in for the cloak). Under a hat or a helm it's the hooded cloak with
  its hood down.

They're static drapes on their part: a long robe or the cloak can be cut by the legs or arms in
a stride or a swing. Each adds triangles (a robe with both sleeves is about 4,300); the heaviest
dressed character stays under 30k (`tests/live_build_check`).

![The draped garments on the player's model](images/player_garments.jpg)

**The triangle budget.** The heaviest dressed character is now a gear set (ranger S, about
28,600 triangles, under the 30k budget; six accessories on the healer's S set, about 28,200); the bands every rig wears many of are lighter (224
triangles, from 440).

![The fighter, E to S, with the kit](images/player_lineup_fighter.jpg)
![Faces and the sculpted haircuts](images/player_faces.jpg)

**Contact sheets of every named person.** `lune run tools/blender/dump_layout.luau -- people`
(`NOKIT=1` as parts) writes `out/people.json` (each roster person and each guild's master, built
from `Looks.forPerson` as the game draws them), then `preview.py people` (or `people:roster`,
`people:guilds`; `BL_NOKIT=1`) renders `out/people_roster.png` and `out/people_guilds.png`.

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
  `BL_BY_SLOT=5` (with `ACC_IDS` five per slot, head to back) lays the pieces out a slot to a
  row and names each one's slot.
- **draped garments:** `preview.py lineups:garments` (the robes, the knee coat and the hood-up
  cloak; `out/lineup_garments.png`).
- **hats over the hair:** `lune run tools/blender/dump_layout.luau -- hatfit` (`NOKIT=1` the block
  styles, `HATFIT_CUTS=a,b` the cuts, `HATFIT_HATS=a,b` the pieces) then `BL_HATFIT=out/hatfit.json
  preview.py hatfit` (`BL_NOKIT=1`; `BL_VIEWS=0,40,90,180`, `BL_COLS`, `BL_PX`, `BL_WIDTH`, `BL_LIFT`).
  `HATFIT_HATS=none` gives every cut bare-headed.
- **catalog hair:** `lune run tools/blender/dump_layout.luau -- catfit` writes `out/catfit.json`:
  stand-ins made as catalog hair is (a Handle with its HairAttachment or HatAttachment, a SpecialMesh
  or a MeshPart, for the classic head), worn through `R6Rig.wearHair` undyed and dyed, each drawn by
  the kit cut whose box it holds; then `BL_HATFIT=out/catfit.json preview.py hatfit`.

![Accessories, each where it's worn, without the kit](images/player_accessories_nokit.jpg)
![Five pieces in each slot, without the kit](images/player_accessories_by_slot_nokit.jpg)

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

**0. With no upload at all: each client builds the meshes itself.** This needs no token and
no Studio import, and it is how the game runs until the meshes are published.

- **What ships in the place.** `tools/blender/run.sh pack_kit.py` packs `out/kit_mesh.json` and
  `out/world_mesh.json.gz` into `src/shared/Hunter/KitPack`: 14 generated Luau modules, 2.57 MB
  for 723 meshes. Each mesh stores:
  - positions at 16 bits, normals at 8;
  - the world's UVs, worked out again from world.py's tile rule, or stored where they can't be;
  - the cloth's bone weights;
  - indices, deflated and written as text.

  Meshes over their tier's triangle cap are decimated. These are the totals (`--report` lists
  every mesh):

  | Tier | What | Meshes | Triangles | Packed |
  |---|---|---|---|---|
  | 1 | body, shoes, hair | 53 | 89,618 | 0.39 MB |
  | 2 | clothes, gear, weapons | 76 | 40,610 (from 50,434) | 0.18 MB |
  | 3 | creatures, bosses | 148 | 106,256 (from 129,392) | 0.83 MB |
  | 4 | the world kit | 446 | 141,218 (from 147,766) | 1.11 MB |

  `Hunter/KitCodec` unpacks them.
- **Building.** `Hunter/KitFromData` runs on every client at start. For each mesh it calls
  `AssetService:CreateEditableMesh()`, fills it with the batch calls (or one call at a time,
  where those are missing), then turns it into a template MeshPart with
  `AssetService:CreateMeshPartAsync(Content.fromObject(mesh))`.
  - It works for 4 ms a frame, in tier order, so bodies and hair come first, then clothes and
    weapons, creatures, and the world.
  - In Lune, the character kit takes about 1 s of script over about 150 frames, and the world
    kit about 1.5 s over about 200 frames. Nobody has timed this on a real device.
  - The character kit goes to `Hunter/MeshLibrary` after its first tier. The world kit goes to
    `Hunter/WorldKit` when it is whole.
  - A published kit wins. If one is already in `ReplicatedStorage` (`BitLevelingMeshKit` or
    `BitLevelingWorldKit`), nothing is built. If `Hunter/MeshIds` or `MeshAssets` list ids, the
    client first waits up to 12 s for the server to make that kit. If a published kit arrives
    later, it takes over and the build stops.
- **Dressing.** A mesh made this way doesn't replicate. Roblox puts an unusable checkerboard
  placeholder in place of an Object in a `Content` property. So the server keeps building parts
  as before, and `client/KitDresser` lays the meshes over what this client sees. For the
  server's models (Hunters, NPCs, monsters, bosses, weapons, the city, dungeons):
  - Each covered part keeps its Transparency, which the server owns. It is hidden on this
    client only, with `LocalTransparencyModifier`.
  - Its mesh follows it: fades, hit flashes, colour, material and size changes, and the camera
    fading your own character. When the part goes, its mesh goes with it.

  The client's own scenes are hidden the plain way: the opening, the title and podium, the
  cutscene extras and every ViewportFrame. A folder marked `ClientScene` counts as one of these
  scenes. Whatever was built before a tier arrived is dressed when it arrives.
- **When it stays parts.** It falls back to parts, and nothing errors, in these cases:
  - EditableMesh isn't allowed;
  - `CreateEditableMesh` returns nil because the device's editable-memory budget is spent;
  - the first three MeshParts can't be made;
  - the data is missing.

  `KitFromData.why()` says why. Meshes already built stay in use.
- **The setting.** EditableMesh fails in a published game until the owner turns it on, in one
  of two places:
  - Creator Dashboard: the game > **Configure > Settings** > **Enable Mesh / Image APIs**.
  - Studio: **Experience Settings > Security** > **Allow Mesh / Image APIs**.

  Roblox's docs say only that it fails by default in published games, so Studio play-testing
  should work without it.
- **Limits.** Boss look pieces that the server built without a kit stay parts (`BossLooks`
  decides at build time); their bodies are dressed. Every client spends its own memory and
  start-up time on this. A published kit costs neither.

`tests/kit_runtime_check` covers all of this with a stand-in EditableMesh. To draw before and
after pictures of the opening, title, a boss's intro and every monster family:
`KIT_SCENES=out lune run tests/kit_runtime_check`, then `node tools/gui_render/kit_scenes.js out`.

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

## More tools: render QA, remeshing, garments, beauty shots

Five outside projects add to the Blender pipeline:
- **OpenCV**: checks renders and finishes the effect textures.
- **QRemeshify/QuadWild**: quad remeshing.
- **GarmentCode**: sewing patterns draped as cloth.
- **BlenderProc**: dataset-style renders.
- **blender-mcp**: an AI tool driving Blender's window. Its guide is under
  [Connecting an AI tool](#connecting-an-ai-tool-or-a-terminal-to-studio).

None of their code is in this repo. One idempotent script fetches each at a pinned commit or
version into `tools/blender/.tools/`, which git ignores. It installs Python packages as wheels
only, so no downloaded `setup.py` runs.

```
tools/blender/run.sh kit.py           # first: the bpy venv and the kit (if you have not already)
tools/blender/setup_tools.sh          # everything below; again later only checks
tools/blender/setup_tools.sh check    # what is installed; changes nothing
tools/blender/setup_tools.sh pip      # or one step: pip, garmentcode, quadwild, blenderproc, mcp
python3 tests/blender_tools_check.py  # runs every tool on small inputs (about 10 s)
```

A first full run downloads and builds everything:
- about 15 minutes on 3 cores, 12 of them for the QuadWild build
- about 2.5 GB, 2 GB of it the BlenderProc venv

A second run only checks, in a few seconds.

Settings, through environment variables:
- `BLENDER_VENV`: the bpy venv. Default `tools/blender/.venv`, the one `run.sh` makes.
- `BL_TOOLS`: where the tools go. Default `tools/blender/.tools`.
- `BPROC_PYTHON`: the Python 3.11 for BlenderProc.
- `JOBS`: compile jobs.

Every tool still runs without the optional parts:
- `remesh.py` falls back to Blender's QuadriFlow when QuadWild is not built.
- `garments.py` says to run the script when GarmentCode is missing.

### What it installs (the dependency list)

| What | Where | Version (tested) | Needed by |
|---|---|---|---|
| `bpy` (Blender as a module) and Pillow | bpy venv | bpy 5.3.0, Pillow 13.0.0, Python 3.13 (3.11+ works) | everything; `run.sh` installs them |
| `opencv-python-headless` | bpy venv | 5.1.0.95 (script asks >= 4.10) | `render_qa`, `contact_sheet`, `make_textures --cv`, `beauty` |
| `scipy`, `svgpathtools`, `svgwrite`, `PyYAML`, `psutil`, `matplotlib` | bpy venv | 1.18.1, 1.8.0, 1.4.3, 6.0.4, 7.2.2, 3.11.2 | GarmentCode's `pygarment` |
| `cairosvg` (optional) | bpy venv | 2.9.1 | not needed: `garments.py` stands in for it (we never draw pattern SVGs) |
| QRemeshify add-on (Python package, loaded into bpy, not installed in a Blender window) | `.tools/QRemeshify` | ksami/QRemeshify `e5e5679` | `remesh.py` |
| QuadWild Bi-MDF native libraries `liblib_quadwild.so`, `liblib_quadpatches.so` | `.tools/QRemeshify/lib` | ksami/quadwild-bimdf `feature/lib` `b2f985b`, built from source | `remesh.py` |
| CoMISo (source, for the build) | `.tools/src/quadwild` | nicopietroni/quadwild `9d1f27a` (its vendored `libs/CoMISo`) | the QuadWild build |
| OpenMesh (source, for the build) | `.tools/src/dl` | PyPI `openmesh-1.2.1.tar.gz`, sha256 checked, unpacked only | the QuadWild build |
| GarmentCode (`pygarment`, `assets/garment_programs`) | `.tools/GarmentCode` | maria-korosteleva/GarmentCode `d449629` | `garments.py` |
| BlenderProc | `.tools/BlenderProc`, on the BlenderProc venv's path | DLR-RM/BlenderProc `76bd8b8` (2.8 with external bpy) | `bproc_dataset.py` |
| BlenderProc venv | `.tools/bproc-venv` | Python 3.11, `bpy==4.2.0`, `numpy==2.2.6`, `imageio==2.34.1`, `opencv-python-headless==4.10.0.84`, `h5py==3.16.0`, `trimesh==5.2.2`, `scikit-image==0.26.0`, `scikit-learn==1.9.1`, `scipy==1.17.1`, `matplotlib==3.11.2`, `pillow==13.0.0`, `PyYAML==6.0.4`, `requests==2.34.2`, `pypng==0.20220715.0`, `rich==15.0.0`, `python-dateutil==4.0.0`, `pytz==2026.6`, `GitPython==3.2.1` | `bproc_dataset.py` |
| uv / `uvx` | already on PATH, or `.tools/uv-venv` linked into `~/.local/bin` | uv 0.11.32 | blender-mcp |
| MCP for Blender add-on | desktop Blender's user add-ons (on the computer with Blender's window) | `mcp-for-blender` 2.4.1, via `uvx mcp-for-blender@2.4.1 install-addon` | blender-mcp |
| `.mcp.json` (repo root) | committed | `uvx mcp-for-blender@2.4.1`, telemetry off, safe mode on | blender-mcp |

System packages:
- **Always:** `git`, `curl`, `tar` and `python3` (3.11+) with `venv`.
- **For bpy:** its X libraries `libxi6`, `libxrender1`, `libxkbcommon0`, `libsm6` and `libgl1`, even
  headless.
- **For QuadWild:** `cmake` 3.16+ (tested 3.28), `make`, and a C++20 compiler (tested g++ 13.3).
  The build needs no BLAS, LAPACK, Boost or Qt. It takes several minutes.
- **For BlenderProc:** `python3.11` with `python3.11-venv`.

On Debian or Ubuntu:

```
sudo apt-get install -y git curl cmake make g++ python3-venv python3.11 python3.11-venv \
    libxi6 libxrender1 libxkbcommon0 libsm6 libgl1
```

**How QuadWild is built.** QRemeshify ships no libraries, and QuadWild's own release assets and its
RWTH GitLab submodules (CoMISo, OpenMesh) are often unreachable. The script builds the fork's two
library targets itself:
- It fetches the reachable submodules: vcglib, xfield_tracer, satsuma, lemon, json, libigl,
  timekeeper and eigen.
- It takes CoMISo from the original QuadWild repo. A small CMake shim builds only the solvers
  libigl's `comiso::nrosy` uses: GMM and Eigen, with `INCLUDE_TEMPLATES`, and
  `GMM_USES_LAPACK` turned off.
- It takes OpenMesh from its PyPI source release, which is only unpacked, never run.
- It configures with:
  - `-DSATSUMA_ENABLE_BLOSSOM5=OFF`
  - `-DCMAKE_POSITION_INDEPENDENT_CODE=ON`
  - `-DFETCHCONTENT_FULLY_DISCONNECTED=ON`
  - `-Wl,--no-undefined`
- It copies the two `.so` files into the add-on.

### The tools

**`tools/blender/render_qa.py`: is every render worth looking at?** (OpenCV)

```
tools/blender/.venv/bin/python tools/blender/render_qa.py tools/blender/out -r
tools/blender/.venv/bin/python tools/blender/render_qa.py shots/ --sheet flagged.jpg --json qa.json
```

It prints a table: size, mean, 1st-99th percentile range, subject share, edge share, noise and
flags. It exits 1 when a frame fails.

Failures:
- **BLACK:** the 99th percentile is under 24.
- **BLANK:** one flat colour with no subject or edges, or a fully transparent frame.
- **WASHED:** a mean over 235, or over 60% clipped.
- **FLAT:** a range under 40.
- **DUP:** a near-duplicate of another frame in the same folder. The perceptual hash and a pixel
  check must both agree. `--dups-across` also compares across folders, and `--warn-dups` makes
  duplicates only a warning.

Warnings: noisy (Immerkaer's noise estimate), fireflies, a small subject, clipped.

`--sheet` draws the flagged frames with their flags.

It found the black expressway frame in the city renders, and 66 of 112 gallery captures stuck on
one screen.

**`tools/blender/contact_sheet.py`: sheets under a size budget** (OpenCV)

```
tools/blender/.venv/bin/python tools/blender/contact_sheet.py sheet.jpg a.png b.png --labels A,B --max-kb 400
tools/blender/.venv/bin/python tools/blender/contact_sheet.py pairs.jpg --pairs before/ after/ --cols 2
```

It makes a labelled grid, or before/after pairs, which it matches by name: `_before`/`_after`,
`_old`/`_new` and `_orig`/`_fixed`. Transparent images go over a checker. With `--max-kb`, the
JPEG quality steps down to 50, then the sheet shrinks, until it fits.

**`tools/vfx/make_textures.py --cv`: finishing the effect textures** (OpenCV)

```
python3 tools/vfx/make_textures.py --cv              # the textures in tools/vfx/out, plus out/normals/
python3 tools/vfx/make_textures.py --cv --compare    # the before/after table and tools/vfx/shots/cv_before_after.jpg
```

Without `--cv` the output is byte-for-byte what it was. With it:
- Faint tails are dithered, not rounded. Glows and flares no longer show rings once bloom
  brightens them. The longest run of one grey level drops:
  - glow: 14 px to 8 px
  - flare: 18 px to 9 px
  - rays: 22 px to 10 px
  - beam_energy: 44 px to 10 px
  - slash_trail: 109 px to 13 px
- Flipbook cells fade to zero alpha at their borders, so no cell's edge draws as a line. Fire
  went from 121 to 2, lightning from 255 to 5, and explosion and magic_circle to 0.
- Textures that tile along U are checked for a seam and blended if they have one. beam_energy
  was already seamless, at 0.85.
- Six decals get a tangent-space normal map from their alpha (Sobel, OpenGL Y+). The decals are
  crack, scorch, magic_circle, glyph_ring, hex and web.

The textures in `tools/vfx/out` are now the `--cv` ones. They have to be uploaded again before the
game shows them. The normal maps are new files, and nothing uses them yet.

**`tools/blender/remesh.py`: quad remeshing to a triangle budget** (QRemeshify + QuadWild Bi-MDF, or
Blender's QuadriFlow)

```
tools/blender/.venv/bin/python tools/blender/remesh.py                       # the organic roles, auto method
tools/blender/.venv/bin/python tools/blender/remesh.py --roles head_biped --source kit --render
tools/blender/.venv/bin/python tools/blender/remesh.py --method blender --budget 0.8
```

It reads roles from `out/kit_mesh.json.gz` and never writes it. It rebuilds each role as clean
quads with QuadWild, symmetric in X. With `--source kit`, creases sharper than 30° become lines the
quads follow, which keeps the brows and the mouth.
Then it triangulates to the role's own triangle count, which is a hard ceiling.

Creases: with `--source json` the default is no creases at all. Every edge of a decimated mesh
reads as a crease, so creases there only make slivers. When creases hold QuadWild over budget, it
retries at 50°, then with no creases.

The method that ran is in the output and in `report.json`:
- QuadWild runs when it is built.
- Otherwise QuadriFlow runs, then a voxel remesh.

`--source kit` takes the role from `kit.py`'s sculpt before decimation, which is a much better
input. `kit.py` is imported read-only.

It writes, under `--out`, default `tools/blender/out/remesh/`:
- `remeshed_roles.json`, in kit_mesh format
- `report.json`, with triangles, time, method, and quality against the full-resolution sculpt:
  mean and 95th-percentile distance, normal error, sliver share and valence
- with `--render`, one before/after picture per role, with its wireframe

From Python:
- `remesh.retopo(verts, faces, tris, symmetry="x")` returns `(verts, triangles, info)`.
- `remesh.remesh_entry(entry, ...)` takes a kit_mesh entry and returns one.

How each organic role came out, from the full sculpt, at about the role's own triangle count:
- **distance:** the mean distance to the sculpt, in % of the box diagonal
- **slivers:** the share of triangles whose smallest angle is under 20°

| Role (budget) | Kit now: distance / slivers | QuadWild (crease angle that ran) | QuadriFlow |
|---|---|---|---|
| body_head (1150) | 0.06 / 13.1% | 0.17 / 0.0% (off) | 0.21 / 8.6% (voxel fallback) |
| head_biped (1400) | 0.04 / 10.6% | 0.12 / 0.8% (30°) | 0.10 / 0.0% |
| torso_biped (1500) | 0.07 / 9.3% | 0.16 / 10.3% (30°) | 0.18 / 3.7% (voxel fallback) |
| body_quad (1500) | 0.07 / 8.9% | 0.11 / 0.8% (30°) | 0.17 / 0.0% |
| hood_open (1300) | 0.08 / 9.6% | 0.21 / 10.1% (off) | 0.59 / 6.5% (voxel fallback) |
| head_beast (1100) | 0.07 / 6.5% | 0.10 / 1.6% (50°) | 0.10 / 0.0% |

Run times:
- QuadWild from the sculpt: 5-78 s per role, including retries with a relaxed crease angle.
- QuadWild from the shipped mesh: under 1 s, but it lands at 0.20-0.47%.
- QuadriFlow: under 1 s.

Neither remesher beats the kit on accuracy per triangle. Collapse decimation puts triangles where
the surface curves, while a remesher spreads them evenly. At the same count, remeshed roles sit
1.5-3x further from the sculpt, and the normal error is 1-1.5° higher. What remeshing does improve
is triangle shape: on four of the six roles, slivers drop from 7-13% to under 2%, and the edges
run in clean loops (see the pictures).

So keep the decimated roles for static MeshParts. Remesh where topology matters: meshes that bend
(the skinned cape and scarf, the garments) and anything that gets painted or unwrapped.

QuadriFlow is about as good on closed meshes and needs no build. QuadWild also handles the open or
non-manifold ones (hood_open, body_head), where QuadriFlow falls back to a voxel remesh.

**`tools/blender/garments.py`: sewn garments draped on an R6 body** (GarmentCode + Blender cloth)

```
tools/blender/.venv/bin/python tools/blender/garments.py                   # all five, with pictures
tools/blender/.venv/bin/python tools/blender/garments.py cape sleeve_loose --no-render
tools/blender/.venv/bin/python tools/blender/garments.py --compare          # the sheet against the kit's roles
```

There are five garments, each a GarmentCode pattern of panels and stitches:
- **long robe:** front and back panels.
- **hooded cloak:** back, two fronts and a two-panel hood. The cloak drapes first, then the hood.
- **coat skirt:** a circle skirt.
- **cape:** a panel gathered into a shoulder band.
- **loose sleeve:** a bell sleeve, plus its mirror.

Each panel is triangulated and sewn with springs on the stitches. Then Blender's cloth solver
drapes it on an R6 body made of collision boxes, with gravity ramped in. After that, the seams are
welded and splinters dropped, and the cloth is relaxed, decimated and given a thickness, all within
the garment's triangle budget.

It writes `tools/blender/out/garments.json` in the kit's unit-box format. Each role adds:
- `part`: the R6 part it hangs from
- `box`: its size and centre in that part's space, in studs

GarmentCode's own simulator, NvidiaWarp-GarmentCode, needs a CUDA/LLVM build with no wheel. So the
drape is always Blender's cloth, and `report.json` says so.

The five garments, as drawn by `garments.py` (all `GARMENT[...]["budget"]`, all in `garments.json`):

| Garment | Panels, seams | Cloth vertices | Drape | Triangles (budget) | Box in studs, on |
|---|---|---|---|---|---|
| robe_long | 2, 6 | 3567 | 17.6 s, 110 frames | 2548 (2600) | 2.62 x 4.28 x 1.88, Torso |
| cloak_hooded | 5, 6 | 5556 | 40.3 s, 120 frames, cloak then hood | 3340 (3400) | 4.86 x 5.24 x 2.40, Torso |
| coat_skirt | 1, 0 | 1404 | 5.2 s, 90 frames | 1772 (1800) | 2.85 x 1.79 x 1.81, Torso |
| cape | 2, 1 | 1518 | 2.7 s, 100 frames | 1772 (1800) | 2.77 x 3.95 x 0.66, Torso |
| sleeve_loose_r / _l | 1, 1 | 1461 | 2.2 s, 80 frames | 888 each (900) | 1.99 x 2.01 x 1.83, each arm |

How they compare with the kit (`--compare` draws them side by side on the R6 body):
- **Robe:** the kit's `robe_skirt` is a round bell, 360 triangles. In R6Rig's box it mostly sinks
  into blocky legs, and it only reads as a skirt over the kit's rounded legs. The draped robe hangs
  from the shoulders and folds over the body.
- **Cape:** the kit's `cape_skinned` is a flat slab with a cut hem. The new cape falls from a
  gathered shoulder band.
- **Sleeves:** `robe_sleeve` is a small bell at the forearm, 160 triangles. The loose sleeve hangs
  from the shoulder.

The new garments are heavier, so lower their budgets for crowds.

**`tools/blender/beauty.py`: presentation renders**

```
tools/blender/.venv/bin/python tools/blender/beauty.py heroes monsters bosses
tools/blender/.venv/bin/python tools/blender/beauty.py city dungeon        # --world PATH: another world_layout.json
tools/blender/.venv/bin/python tools/blender/beauty.py heroes --orbit 12       # a turntable sheet and GIF
```

For figures:
- a sky-gradient world with a sun glow, or `--hdri file.hdr`
- three-point area lights and a cyclorama floor
- a long lens framed to the subject, with depth of field focused on it
- Cycles with OIDN denoising and AgX

For the city block and dungeon hall, it lays them out with `world_preview`, read-only, and lights
them by the sun or by the place's own lamps. It runs `render_qa` on what it made.

The subjects:
- `heroes`: four outfits
- `monsters`: the top rank of each family
- `bosses`: the tallest
- `city`: a street view
- `dungeon`: the crypt hall

**`tools/blender/bproc_dataset.py`: a BlenderProc dataset showcase** (BlenderProc, in its own venv)

```
USE_EXTERNAL_BPY_MODULE=1 tools/blender/.tools/bproc-venv/bin/python tools/blender/bproc_dataset.py --views 4
```

BlenderProc 2.8 is built for Blender 4.2, so it runs in its own Python 3.11 venv with pip's
`bpy==4.2.0`. It does not download Blender.

What it does:
- It drops kit roles in random colours at random poses, using uniform SO(3) rotations.
- Rigid-body physics settles them.
- It samples cameras on a shell around the pile.
- For each view it writes colour, depth and instance segmentation, the kind of frames used as
  training data.

It took 251 s for 4 views on 4 CPU cores.

### Licences

| Tool | Licence | Here |
|---|---|---|
| OpenCV (`opencv-python-headless`) | Apache-2.0 (the wheel's packaging MIT) | pip, at setup |
| QRemeshify | GPL-3.0 | fetched at setup, not committed |
| QuadWild Bi-MDF (ksami fork) | GPL-3.0; inside it vcglib GPL-3.0, libigl MPL-2.0, Eigen MPL-2.0 | built at setup, not committed |
| CoMISo | GPL-3.0 | built at setup, not committed |
| OpenMesh | BSD-3-Clause | built at setup, not committed |
| GarmentCode | MIT | fetched at setup, not committed |
| BlenderProc | GPL-3.0 | fetched at setup, not committed |
| blender-mcp (`mcp-for-blender`) | GPL-3.0-or-later from 2.4.0, MIT up to 2.3.4; also its Terms of Use (telemetry) | run by `uvx`; only `.mcp.json` is committed |

The GPL tools are run, not copied. Our scripts call them at run time on your machine, and the
meshes and images they make are ours to ship. Never paste their source into this repo; keep it in
`.tools/`.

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

### Blender's window from an AI tool: blender-mcp

[blender-mcp](https://github.com/ahujasid/blender-mcp), now published as `mcp-for-blender`, lets an AI
tool such as Claude Code drive the desktop Blender you have open. It can run Python in your scene,
look through the viewport or camera, and read the scene. It has two halves:
- an **add-on** inside Blender, which listens on `localhost:9876`
- an **MCP server** your AI tool starts with `uvx`

Use it for looking and hand-tuning, such as opening `out/kit.blend` and asking for a better pose or
light. The pipeline itself stays the headless scripts in `tools/blender`.

1. **Install uv and the add-on:**
   - `tools/blender/setup_tools.sh mcp` does both. It installs uv if `uvx` is missing, then runs
     `uvx mcp-for-blender@2.4.1 install-addon` when it finds a desktop Blender.
   - Or by hand: `uvx mcp-for-blender@2.4.1 install-addon`. Or, in Blender, use
     **Edit > Preferences > Add-ons > Install from Disk** and pick the repo's `addon.py`.
2. **Enable the add-on:** in Blender, **Edit > Preferences > Add-ons**, enable **Interface: MCP for
   Blender**.
3. **Start the server in Blender:** in the 3D viewport, press `N`, open the **MCP for Blender**
   tab and click **Start MCP Server** (or **Connect**). Leave every integration checkbox off; see
   below.
4. **Approve the MCP server:** this repo's `.mcp.json` registers it as `blender`:

   ```json
   { "mcpServers": { "blender": { "command": "uvx", "args": ["mcp-for-blender@2.4.1"],
       "env": { "DISABLE_TELEMETRY": "true", "BLENDER_MCP_SAFE_MODE": "1" } } } }
   ```

   Claude Code asks once whether to use a project's MCP servers. Approve `blender`, or check it
   with `/mcp`. Other clients take the same `command` and `args`. If a client started from the
   Dock or Start menu cannot find `uvx`, put its full path (`which uvx`) in `command`.

Only one MCP server should talk to one Blender at a time.

The older name, `uvx blender-mcp`, still starts the same server. The pin keeps everyone on the
version these steps describe; to move it, update both `.mcp.json` and `MCP_PACKAGE` in
`setup_tools.sh`.

**Settings we keep:**
- **Telemetry is off.** By default it sends an anonymous usage record: tool names, versions, OS,
  timings. Opting in also sends prompts, code, screenshots and scene data.
  `DISABLE_TELEMETRY=true` stops all of it. Don't tick the add-on's telemetry consent box.
- **Safe mode is on.** `BLENDER_MCP_SAFE_MODE=1` checks each script before Blender runs it. It
  blocks reading or writing files directly, running programs, network access, and code that keeps
  running. Modelling, materials, rendering, saving and import/export still work. Turn it off only
  for a session that needs more, and watch what it runs.

**Integrations to leave off.** Enable none of them by default:
- **Asset sites:** Poly Haven, Sketchfab and Poly Pizza (`search_assets`, `import_asset`). They
  pull third-party models and textures, each with its own licence, into the scene. Our meshes are
  made from code, and kit roles must stay ours.
- **AI model generation:** Meshy, Tripo, Hyper3D Rodin and Hunyuan3D (`generate_3d`).
- **Other generators:** World Labs Gaussian worlds, fal.ai images and video (Nano Banana, H3), and
  the paid "Premium" generators.

These need accounts or API keys and send your scene or prompts to outside services. Their output's
licence and quality are outside our control.

**Not tested here:** a cloud or headless session has no Blender window, so the add-on and server
can't be run here. `tests/blender_tools_check.py` checks only that `.mcp.json` is valid and has
telemetry off.

**Licence:** GPL-3.0-or-later from 2.4.0 (MIT up to 2.3.4), plus the project's Terms of Use for
telemetry. Nothing from it is committed here.

## Testing

```
lune run tests/plugin_check          # needs build/BitLevelingStudio.rbxmx (bash tools/build_plugin.sh)
lune run tests/cloth_check           # the cloth physics and skinned kit meshes
python3 tests/bridge_check.py
lune run tests/live_build_check      # includes the mesh kit dressing every monster, weapon and outfit
lune run tests/kit_runtime_check     # the kits packed in the place, built on the client, dressing everything
python3 tests/blender_tools_check.py # the extra Blender tools on small inputs (needs the bpy venv)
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
- **blender_tools_check**: runs the extra tools on small inputs.
  - **render_qa:** six synthetic frames (black, blank, washed-out, low-contrast, a copy and a good
    one). Each gets exactly its flag, and the CLI exits 1.
  - **contact_sheet:** the sheet stays under its size budget, and before/after pairs match.
  - **make_textures --cv:** less banding, faded cell edges, a seamless beam and a normal map. The
    plain build is unchanged.
  - **remesh:** a lumpy sphere comes out within its triangle budget, with QuadWild when it is
    built and with QuadriFlow.
  - **garments:** a sleeve drapes into a valid unit-box entry within its budget.
  - **setup_tools.sh** parses and `check` runs; **.mcp.json** is valid with telemetry off.

  Without the venv it says SKIP.

What none of this can do is run Studio itself (Studio runs only on Windows and macOS). The first
real run of the plugin is in your Studio.
