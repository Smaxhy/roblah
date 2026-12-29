# BitLeveling

A life simulator set in the world of the original **Solo Leveling** manhwa (non-commercial fan
game), built on the LifeSim blueprint kit in this repo. You live one life, year by year: born
before the Gates or under them, maybe awakening, maybe never. You also walk a live 3D city as
your own **R6** character, where Gates open in real time for everyone on the server.

You are never Sung Jinwoo, never the Shadow Monarch's vessel, never chosen. The System is his.
The world has its own story, and it goes on whether you're part of it or not.

- Canon research: [`BITLEVELING_CANON.md`](BITLEVELING_CANON.md). Every fact there has a confidence label, plus a list of popular claims that are **not** canon.
- Studio plugin, Blender pipeline, AI/terminal bridge: [`STUDIO_AND_BLENDER.md`](STUDIO_AND_BLENDER.md)
- Game content: `src/shared/Games/BitLeveling/`
- World simulation: `src/shared/Engine/HunterWorld.luau`
- Live city (server): `src/server/HunterLive/`
- Live city (client): `src/client/HunterLive.luau`, `src/client/UI/HunterBoard.luau`, `src/client/UI/R6Creator.luau`
- R6 rig and looks: `src/shared/Hunter/R6Rig.luau`, `src/shared/Hunter/Looks.luau`

## Canon vs. this game's own

Every lore entry in the in-game Archive is marked **[CANON]** or **[GAME]**.

| Canon (manhwa) | Original game content |
|---|---|
| Gates appear about 10 years before the story; ranks E to S; the Association measures them and sells raid rights | Which Gates open near *your* life, where, when, and what happens to them |
| An uncleared Gate breaks (Dungeon Break); about 7 days is typical, and Tokyo's broke in about 3 | Each Gate's own break clock (a spread around 7 days, shorter in a High-Danger World) |
| Red Gates: turn red once the raid is inside, sealed until the boss dies, readings are wrong | How often they happen, and the odds inside |
| Double Dungeons: extremely rare; the Cartenon Temple is the only canon one | Vanishingly rare, never repeatable anomalies that are **not** the Cartenon Temple and choose no one |
| Rank is fixed at awakening; reawakening is extremely rare | The odds of awakening by age, rank and class weights, and reawakening odds |
| Hunter classes: Fighter, Mage, Assassin, Tanker, Ranger, Healer | Class stat leanings |
| The public timeline: the first Gates, the dragon on the US West Coast and the National Level Hunters, Jeju's fall and the failed raids, Cha Hae-In (9th S-rank), Korea's 10th S-rank, the fourth Jeju raid, the Ahjin Guild, Tokyo's giants, Christopher Reed's death, Go Gunhee's death, the Gate over Seoul, the war, the rewritten world | Your firsthand experience of the parts you're there for (evacuating Jeju, sheltering in Tokyo...) |
| Hunters Association, Surveillance Team, Hunters / White Tiger / Fame / Ahjin guilds, the Hunter Bureau, Scavenger Guild, Draw Sword Guild | The small and mid-size guilds you actually work for, every NPC, every incident |

### How canon and your life coexist

- **Calendar.** Canon gives no calendar years, so years count from the first Gates: *Gate Year 0*. The story begins at Gate Year 10; the other public events sit at their relative years (approximate where canon is: see the brief).
- **News, not cameos.** Canon characters appear the way ordinary people meet them: on the news, when their public events happen. They're never your friends, and never somewhere canon doesn't put them.
- **Secrets stay secret.** The System, the Architect, the Monarchs' plots, what really happened in the Double Dungeon: none of it reaches the news, because nobody in the world could know. (A test checks this.)
- **Firsthand only if you're there.** A life in Jeju when it falls gets the evacuation; a life in Tokyo when the giants come gets that; everyone else reads it. Children never get the dangerous ones.
- **Korea's S-rank count.** Canon says Korea's 10th S-rank was recognised at the story's start, the first since the 9th two years earlier. So a life in Korea can't measure S-rank before Gate Year 11 (it reads A). After that, an S-rank would be Korea's 11th or later.
- **The ending.** Canon ends with time turned back to before the Gates and nobody remembering. When it happens in your life, you choose: **let it happen (canon)**, and your life goes on in a world with no Gates (your years aren't rewound: a simplification, said on the card), or **stay on this world line (non-canon)**, and the game says from then on that you're off the canon story.

## The two worlds

Picked on the start screen (the difficulty picker), for the whole life. They differ in how the
world behaves, not only in numbers:

| | Normal World | High-Danger World |
|---|---|---|
| Gates near you a year | about 6 | about 10, leaning higher-rank |
| Gates opening in streets | fewer | noticeably more (cityShare 0.10 vs 0.24) |
| Break clock | about 4 to 9 days | shorter (instability) |
| Association response | fast, usually enough | slower, stretched, sometimes not enough |
| Share of Gates that break (measured) | about 8% (1% in streets) | about 23% (12% in streets) |
| Red Gates / Double Dungeons | about 0.3% / 0.01% | about 1% / 0.07% |
| Breaks put down before they spread | usually | often not; an S-rank break can take a whole area |
| Wounds, foes | as written | heavier, stronger |
| The live city | a new Gate every few minutes | about twice as often |
| How long lives last (headless) | a careful player: median 75; choosing at random: about 31 | choosing at random: about 22 |

## The world simulation (Engine/HunterWorld.luau)

Every year of a life the world makes its own Gates around it, and runs each through its stages:

1. **Appeared**: a place (the city's own street names), a rank, a kind (ordinary, red, double), an environment and monsters.
2. **Discovered**: at once in a crowded street; days later in a forest; or never, until it breaks.
3. **Response**: the Association measures it (a Red Gate's or Double Dungeon's reading is wrong), and assigns a raid. Higher ranks take longer to field; an S-rank needs the top guilds together.
4. **Active**: the raid goes in. It can fail, and a second team may or may not get there in time.
5. **Resolved or escalated**: cleared, or a **Dungeon Break**: contained, spread, or (S-rank, rarely) an area lost.
6. **Aftermath**: casualties, damage to the city (a damaged city wears on everyone in it, and heals slowly), the news, and your record.

The Association isn't omniscient: response depends on the country's capacity, the city's Hunters,
the world, and how many big incidents it's already handling that year (strain).

**Being there.** A life is only pulled into an incident in its own city, and only when it's
really there: a working Hunter whose rank fits is called to raid it (never more than one rank
above their licence); a break in a busy street might catch you; a Gate might open in front of
you. At most two cards a year (three in High-Danger), most urgent first. Nobody under 13 gets
one, and minors are caught out less (they're in school or at home).

**What you can do depends on who you are.** Civilians get civilian choices (get clear, keep the
crowd moving, film it, call it in; run, shelter, pull someone out). Hunters get their own (hold
the cordon, go in before the Association, fight, hold the line, guide the evacuation, run). The
fight on a card is as strong as the Gate's rank, whoever you are, and the odds preview shows it,
with a warning line when the rank is above yours.

**The news.** Local incidents, the rest of the country, the world, and the canon timeline's public
events. Open **NEWS** on the dock: News, Incidents (what came of each Gate near you, and what you
did), Record (your awakening, raids, breaks, evacuations...), Live.

A Gate's headline comes from a pool for how it ended (`Games/BitLeveling/NewsLines.luau`, 96
headlines in 10 pools and 42 short blurbs to follow them). A line can ask for a rank, a city or
the wilds, a country, the year, a High-Danger World, or a Gate that lost people or none, so the
place and the times show through. A life never reads the same line twice in a row: the picks
come from the life's own news stream, so a replay reads the same news. The lost are "lost",
"missing" or "injured", and nothing is described.

## Getting into a Gate: licences, the roster, the call, and going in

Nobody strolls into a Gate, and nobody picks a "way of fighting" off a list. A Hunter gets in the
way canon has it, and then simply **goes in**.

**Who lets you in** (`Events/Incidents.luau`; which one you get is by who you are):

| You are | Your raid card | How it works |
|---|---|---|
| Unaffiliated (freelance, collection crew, Association, a day job) | **Association Raid** | A Gate nobody bought goes on the Association's roster. You sign, you get a flat share. |
| In a guild (Guild Hunter, Major Guild Strike Team) | **Guild Raid** | Your guild bought the licence and put you on the strike list. Your share is by contribution. |
| A guild master (your own guild) | **Gate Licence** | The card names the fee (1, 2, 8, 30, 150, 1,800 million won, E to S). You pay it win or lose; every crystal is the guild's. Or you buy it and send the team without you. |
| Any Hunter, when a Gate breaks near them | **Emergency Call** | The Association's call goes to every Hunter in range. Answer it, hold the line, guide the evacuation, or don't. |

You don't have to wait to be called. On the DO tab: **Sign the Association's roster**, **Ask for a
place on the strike list**, or **Go to the licence desk** (each also in a "Gate above your rank"
form). Each puts a real Gate's card in front of you at once: it is on the incident board like any
other, and it can still turn red behind you.

**Going in: you walk in and fight it yourself** (`server/HunterLive/Dungeon.luau`). Press GO IN
on a raid card and your own R6 character is put at the entry of a real dungeon, built from parts
far from the city's streets (`server/HunterLive/DungeonBuilder.luau`; a Dungeon Break is a block
of the city's street with the Gate torn open in it). A raid is the Gate's **halls**, then the
**boss room**. The camera shows you the way in, and every boss and mid-boss as its room wakes (the
`cine` sends: see Cutscenes below).

**What's behind the Gate** (`Games/BitLeveling/DungeonTypes.luau`, the catalogue in
`docs/DUNGEONS.md`). Every Gate opens onto one of **54 kinds of place**, picked when it opens by its
rank, whether it is a Red Gate or a Double Dungeon, where it opened and how rare the place is
(`HW.pickDungeon`): at E a toy box, a slime cave, a goblin bazaar or a subway line that never ends;
by C a moonlit graveyard, a mire, a coral grotto, a bamboo forest, a haunted manor or a clockwork
works; at B and A a colosseum, a drowned city, a glacier crevasse, a sunken library, a crystal
cathedral, a wyvern roost or islands in the sky; at S a storm peak, a lich's tower, a void rift or a
celestial palace. Each has its own walls, light, set pieces, monsters, **hazard**, mid-boss and
boss (the place's own at the Gate's rank, or an original boss who lives there), a name and a line
of lore the raid card, a Red Gate's card and the Hunter News carry ("The scouts' sketch of the
inside: The Coral Grotto..."), a codex page that opens when you go in or fight it, and its own
colour and something clinging to the rim of the Gate in the city (snow, flames, gears, pages,
bubbles, stars...).

**How its rooms are laid out** is the place's too (`DungeonBuilder.plan`, one of the layouts it
knows, by the Gate's seed): a **chain** of halls; a **fork** where you choose a side and the other
seals (one side is often a hoard); a **descent**, every hall lower than the last down walled stairs;
a **tower climb** up ramps round the outside, floor over floor; an **arena**, every hall a round on
one floor before the boss comes down into it; a **maze** of small rooms whose right way out is found
by trying, its dead ends some with a chest; a **gauntlet**, where some halls are long blade-slot runs
against a clock; **floating platforms** over nothing, where a fall costs 15% of your Health and puts
you back where you stood; and at A and S a **boss rush**, a champion every other hall. Story and
practice Gates are always walked as written.

**The higher the rank, the bigger, longer and harder** (`DungeonBuilder.plan`, the tables at the
top of `Dungeon.luau`; `tests/dungeon_scale_check` prints them all):

| Rank | Halls (+ the boss room) | A hall | A boss room | First wave + waves | Monsters' Health, blows | Elites in a hall | Boss phases |
|---|---|---|---|---|---|---|---|
| E | 3 | about 155 x 175 | about 200 | 6 + 3 | x1.45, x1.1 | none | 2 |
| D | 4 | 165 x 190 | 220 | 7 + 4 | x1.4, x1.1 | up to 1 | 2 |
| C | 5 | 180 x 205 | 240 | 8 + 4 | x1.5, x1.1 | up to 1 | 3 |
| B | 6, a **mid-boss** half way | 195 x 220 | 260 | 10 + 6 | x1.6, x1.25 | up to 2 | 3 |
| A | 8, a mid-boss | 215 x 245 | 285 | 11 + 6 + 4 | x1.75, x1.35 | up to 2 | 4 |
| S | 10, **two** mid-bosses | 240 x 275 | 320 | 13 + 8 + 6 | x1.75, x1.5 | up to 3, each with **two** affixes | 4 |

These sit on each monster's own numbers for its rank, and answer a party that is stronger than its
rank: `Hunter/Scaling.luau`, with every table and the targets in [`BALANCE.md`](BALANCE.md).

A Red Gate and a Double Dungeon have one hall more, and always an elite. The HUD counts the rooms
as walked (a C-rank Gate is six rooms, whatever its card says). Story and practice Gates are
walked exactly as their chapters wrote them: their rooms, their monsters and counts, no waves.

- **The rooms are places, not boxes**: plain halls (one wide, the next long), long galleries, wide
  caverns with outcrops to fight round, halls of **pillars** with low cover between them, a hall with
  a **raised ledge** down one side (ramps up to it; the archers and casters start up there), halls
  with deep piers that make **alcoves** of both walls, the narrow **trap corridor**, a small **vault**,
  a quiet **rest room**. Monsters steer round pillars and climb the ramps to reach you.
- **Each room wakes when you step into it**; its monsters are the ones that live in that kind of
  place (`DungeonBuilder.monstersFor`), a fighter or two with, from D up, their archers and casters.
  **Half of a wave down and the next pours in** from the far end (a third wave at A and S). Clear
  the last and the door to the next room opens, and you catch your breath (18% of your Health at E,
  30% at S).
- **What happens in a room** (more of it, and worse, the higher the rank; every bit of it marked on
  the floor before it lands):
  - **Ambush**: the way back slams shut and the room's monsters drop in from above.
  - **The place's hazard**: lava cracks erupt in the forge and the lair, ice slicks freeze you in the
    ice halls and on the snowfield, poison pools in the nest and the hive, rocks fall where you stand
    in the mine and the caves, grave-cold in the crypt, void glyphs in the tower, thorns in the grove;
    live rails on the subway, spore clouds in the mycelium wood, prism beams in the cathedral,
    lightning on the storm peak... every kind has its own.
  - **The trap corridor**: blade slots across the floor go off one after another, end to end.
  - **A collapsing hall** (B and up): the way on opens at once and the roof starts coming down. Get
    through before the countdown ends; what's left in there is buried.
  - **A mana surge** (C and up): your mana flows three times as fast in there, and the monsters are
    driven on by it.
  - **A vault** now and then: a hoard and its keepers, every one an elite; chests when they're down.
  - **A quiet room** before the boss (from C, always at S): Health back and a potion for the road.
  - **A caged Hunter** (C and up, sometimes): clear the room and they fight on beside you to the end.
- **A mid-boss** (B and up) holds a room half way down: the place's own named elite (`Bosses.luau`
  `mid_<theme>`: Old Gristle in the caves, Sir Ashlow in the crypt, Brannoc Cinderjaw at the forge...),
  half a boss, with its own short introduction, a bar across the top and a chest when it falls.
- **The boss** is the boss's own monster, big, with **phases** (more of them the higher the rank:
  harder, faster, enraged) and heavy attacks **marked on the floor before they land**. While the
  camera has it (3.5 seconds; a mid-boss 2.5) it and its pack neither move nor can be hurt.
- **Your party** (the friends you raid with) comes in behind you as Hunters of their own. They fight
  beside you, follow you from room to room, and can be brought down.
- Two **potions**: one is drunk for you at the last moment, if a blow would finish you.
- Walking out before it's done is **pulling out**. Falling alone in there is the end of that life;
  with a party, they carry you out.

- **Elites** (from D up, more of them the higher the rank, always in a Red Gate or a Double
  Dungeon): a monster more than the rest, outlined in its colour and named for what it is. *Armored*
  (light blows glance off: a heavy blow, a crit or a skill gets through), *Swift* (faster, less
  warning), *Vampiric* (mends with each blow it lands), *Volatile* (bursts when it falls: get out of
  the ring), *Regenerating* (mends all the time unless you keep hitting it; a heavy blow, a crit or a
  skill stops it longer), *Shielded* (a bubble soaks up blows until it breaks, then it's open for a
  moment; it comes back once, weaker), *Berserk* (the more it's hurt, the faster it moves and strikes)
  and *Summoner* (calls up its kin, a pair at a time, a ring on the floor first). At S, two at once.
- **Monsters fight harder by rank**: they notice you from further off, a pack spreads round you (at
  A and S all the way round), strikes again sooner with company on you, the badly hurt fall back to
  the pack and come again, and archers and casters keep running.
- **Traps**: pressure plates in the halls send spikes up every few seconds, marked on the floor first.
- **Chests** (built from parts): a hall sometimes leaves one (about as many in a long Gate as in a
  short one), a vault leaves its hoard, a mid-boss a chest, the boss always its own. Each Hunter
  opens each once: mana stones' worth of money, sometimes a potion, sometimes a weapon. A long Gate's
  crystals come a little less often per kill, so its haul is about a third more than a short one's.
- **Bosses** gain moves with each phase: a slam, a charge, a sweep, a cross; then a ring, falling
  stones and adds called in from the walls; then a spinning sweep and *find the light* (the room goes
  dark but one circle). A raid's boss at B and up also **chases** you with three slams; at A and S it
  sends **rings outward** one after another and a **lattice** of lines across the room (stand in a
  gap); at S, in its last phase, the **roof comes down** all over the room. After a big move a boss is
  open for two seconds and takes more.
- **A Red Gate** is one open snow forest at night, full of ice elves and ice bears, with no way out:
  live through the clock or kill both of its lords (docs/HANDOFF.md, section 21). A **Double Dungeon**
  closes behind you too (walked into from its card: its halls a rank above the Gate, its keeper two).
- **A walked Double Dungeon** ("The Hollow Below", original, nothing from canon) is two floors
  (`DungeonBuilder` layout `double`, `Games/BitLeveling/DungeonTypes.DOUBLE`):
  - **The quiet hall** first: the place's own look, no monsters, only a black stone door at the far
    end. Pushing it plays the `"cine"` **doorCloses**: the way back slides shut behind the party (a
    straggler is brought through). From then there is no way out until the rules room is solved or
    the party falls.
  - **A long stair down** (about 45-65 studs) into **the Hollow**: its own palette (black stone, silver
    inlay, cold blue light), pillars, chains and lanterns.
  - **The Room of Three Rules**: a board with three short rules and icons (light the lamps in
    order: moon, star, sun; stand still when the bell rings; never strike a watcher). Each Hunter
    can read them again. A broken rule is punished (the lamps go out, the breaker's spot goes
    cold, the wardens wake); lighting all three in order opens the way on.
  - Then the Hollow's halls (one more than the rank's) and its keeper. **The Hollow Cache** by the
    boss gives each Hunter their own: a 3-star-or-better weapon, a much better Shiny chance and four
    times the stones. Each life's record notes the Double Dungeon and the rules it broke itself.
  - 1,000-3,100 parts (E to S), within the Gate's budget. Offline renders: the plan, the section
    and three views (`tests/walked_check.luau` checks the plan, the build, the rules and the walk).
- **High-Danger** (a life in the High-Danger World, `HW.modeOf` "crisis"; `Dungeon.DANGER`):
  monsters have x1.25-1.45 Health and x1.15-1.25 damage by rank, elites come more often (one more,
  two affixes from C-rank), one potion instead of two, 60% of the breath between rooms and a 25%
  rest heal, one more event room and the rest room only at S-rank. The way in, the entry
  cutscene and the HUD say **HIGH-DANGER**. A Normal life's Gate is exactly as before.
- **Story Gates** (`pack.storyDungeons`): a chapter's own dungeon, with its place, its rooms' names
  and monsters, its boss, and what's said in there (your party by name, the boss), shown as subtitles.
- **Practice Gates** (`Games/BitLeveling/PracticeGates.luau`, on the DO tab once you're licensed):
  the Association's training halls, one per rank from E to S, held by its constructs (golems) with
  Proctor Ha talking you through it. Fall in there and you're pulled out, not killed: a place to
  learn the chain, the parry and a boss's marks before they cost a life.
- **Your crew comes through after you.** When you go into a raid, every crewmate who's free is
  asked "Go in with them?"; saying yes puts their own character through the same Gate (`server/Battles.luau`).

What happened in there goes back to your life (`Battle.finish`): the haul, the wounds, the party's.
The life's raid follows you room by room (each walked room stands for a stage of the card), so it
records where you were: the boss's name when it falls, the halls' cause if you fall in them. Inside a
Gate only its boss, its mid-bosses and its elites each go on the life's record; the Gate itself goes
on once.
The old headless raid (stages and checkpoints, `Engine/Battle.luau`'s raid mode) is only a fallback
for when the live city isn't running.

**How you fight** (the same in the street, in a Gate and in a duel):

| | Keyboard / mouse | Controller | Touch |
|---|---|---|---|
| **The chain**: four blows in quick succession, each harder, the last staggers | left click | RB | ATTACK |
| **Heavy blow**: winds up, lands far harder and wider, staggers | right click, or hold left click | RT | hold ATTACK |
| **Plunge**: attack in mid-air (jump first) and you drive down; the blow lands all round where you come down, a shockwave in your weapon's colour | Space, then left click | A, then RB | JUMP, then ATTACK |
| **Dodge**: a dash; for a moment nothing can touch you; two charges | Shift | B | DODGE |
| **Guard**: a third of a blow from the front; raised just as it lands, it **turns** the blow and the monster reels, open | hold F | hold LB | BLOCK |
| **Skills**, paid from **MP** | Q E R T G | hold LT + a face button | the skill buttons |
| **Lock on** | Tab or middle click | R3 | LOCK |
| **Potion** | X | D-pad up | the potion button |

Monsters draw their blows back before they land (a lean you can read), so you can step out, dodge
through it, guard, or parry; stagger one mid-wind-up and its blow never comes. They fight like what
they are (`server/HunterLive/MonsterAI.luau`): one that finds your guard up circles round to your
side, a swarm darts in, strikes and darts out, and a hurt beast, swarm or flier backs off to lick its
wounds before it comes again. Their specials
leave **statuses** on you: burning, poisoned, bleeding (Health again every moment, never the last
point), chilled or webbed (slower), stunned (no moving, striking or dodging for a moment), weakened
(softer blows). Crits come from your Luck and your perks.

**Duels are fought for real too** (`server/HunterLive/Arena.luau`). Accept a challenge and both of
you are put in an Association sparring hall built from parts, across a painted ring; after a
three-count you have it out with everything above. A friendly duel ends at first real blood (40% of
the Health you came in with); a blood duel (both on rough play) goes to the end, and the life
brought down is over. Walking out is yielding. What it cost goes back to both lives.
You don't need a menu to start one either: walk up to any Hunter in the city and hold **V** (Y on a
controller, or the prompt on touch) to call them out, friends or not. (Not inside a Gate.)

**The bounty board** (`server/HunterLive/Progress.luau`, the BOUNTIES tab of the progression panel):
the Association posts three bounties a day for you (kill so many, fell an elite, clear a Gate,
bring crystals in, open chests, finish a practice hall...), each paid in Hunter XP, shards and
money the moment it's done.

**How it looks** (`client/CombatFx.luau` and the `client/*Fx` modules): every blow is layered,
with a white-hot core, a glow in the weapon's element, streaks and sparks, and a camera kick
scaled to how hard it hit; a parry rings, statuses tint the body, an elite glows in its colour,
floor marks fill before they land. The textures are drawn by `tools/vfx/make_textures.py`
(`tools/vfx/out`); until they're on Roblox (`VfxAssets.luau`) the effects use Roblox's own.
`tools/vfx/fx_sheet.luau` plays moments through the real client code for a picture.

There are no coins and no "heads" anywhere. Small fights on a card (a schoolyard scuffle, a
standoff at a cordon) are settled with a short result card in plain numbers.

`tests/abilities_check.luau` walks a Hunter through a whole dungeon and a whole duel on a stubbed
live server: rooms, doors, the boss's marked blows and phases, the chain, heavy blows, dodges,
guards and parries, wind-ups, statuses, potions, the party, winning, falling and pulling out.
`tests/dungeon_build_check.luau` builds every place at every rank, and the walked raids of ranks 2, 4
and 6. `tests/dungeon_scale_check.luau` holds the walk by rank, the waves, the mid-bosses, the held
introductions and their camera sends, every affix and room event, story Gates as written, and prints
the scaling. `tests/raidmode_check.luau` still holds the cards: licences, the roster, the call.

## Guilds, alerts and the Gate auction

It's still a BitLife: you live a year at a time through the menus and the cards. The guilds sit
on top of that. They buy most Gates before the public hears of them, and you join them through
menus and cards. Your phone tells you when a Gate opens, and whether you're allowed in. The big
Gates' licences go to auction. All of it is this game's own, built on canon's rules: the
Association measures a Gate and sells the right to raid it, guilds buy those rights, Gates
nobody bought go on its roster, and a break is everyone's.

The rules are pure Luau in `Games/BitLeveling/Guilds.luau` (the guilds themselves are in
`GuildList.luau`). The engine reads them through `pack.hunterWorld.guilds`: Engine/HunterWorld
calls `claim`, `sought`, `year`, `after`, `op` and `ownerLine`. A life's guild decisions run on
an RNG stream of their own (`life.gd.rng`), so the life's own dice are never shifted.
`server/HunterLive/GateAccess.luau` serves the rules to players, in the menus and in the live city.

### The guilds

There are **120**, all original, and they stand as a pyramid: a handful at the top, many at the
bottom.

| Tier | Guilds | S-rank Hunters |
|---|---|---|
| top | 6 | in 4 of them, all abroad: Brightwater (New York, 2), Western Hills (Beijing, 1), Kurogane (Tokyo, 1), Vajra (Mumbai, 1) |
| major | 14 | none |
| mid | 30 | none |
| small | 70 | none |

Korea's S-ranks are canon's to count, so no Korean guild has one. A guild's **grade** is its
strongest Hunter's rank (`Guilds.gradeOf`): S only for the four above; every other guild's is
its master's or best officer's rank, A at most, and lower the further down the pyramid. Every
guild city (Seoul's three districts, Incheon, Busan,
Gwangju, Daegu, Jeju, Tokyo, Los Angeles, New York, Beijing, Mumbai) has small guilds of its own.

22 are written by hand (the table below). The six guilds of the live city's Guild Quarter are
Seoul's, with the same names, colours and towers (`Map.marks.guild_<id>`); the others are the
guilds Roster.luau's people already belong to, the Hunter's Chapters' Kestrel Guild, and a few
abroad. The other 98 are rows in `GuildList.luau` (an id, a short name, a tier, a home, two
specialties, a founding year, a colour, a kind of outfit and where it came from: a dock crew, a
rescue team, a family, scholars...), filled out the same way every time from a hash of the id:
the master and officers (names that don't repeat), the hall, the motto, the history, the crest
(shield, diamond, round, hex, banner, star, tower, ring, leaf or cross), the entry, the rivals
(guilds of its city, a tier either side). `tests/guilds_check` holds the pyramid and scans every
generated line for words a Roblox game can't carry.

| Guild | Tier | Home | Good at | Master |
|---|---|---|---|---|
| Skyforge | top | Gangnam | mines, golems, dwarves; fire | Taegyun Seok (A Tanker) |
| Ironvale | top | Gangnam | orcs, trolls, giants; beasts | Seungwoo Baek (A Fighter) |
| Azure Tide | major | Mapo | water; ice | Jiah Pyeon (A Mage) |
| Silver Lynx | major | Gangnam | beasts; elves and forests | Narae Gu (A Assassin) |
| Crimson Kite | major | Guro | fliers; strange places | Junseo Tak (A Ranger) |
| Morning Star | mid | Mapo | undead; demons | Eunbi Ha (B Healer) |
| Gold Thread | mid | Gangnam | elves; fliers (streamed raids) | Mina Cheon (B Mage) |
| Lantern Row | small | Mapo | goblins and vermin; insects | Okja Bong (roster) |
| Red Kite Collection | small | Guro | mines; insects (collection crews) | Gyeongsu Han |
| Kestrel | small | Mapo | insects; strange (story only) | Hyeongjun Seonu (chapters) |
| Saltgrass | mid | Incheon | water; insects | Gayoung Pi |
| Harbour Crane | mid | Busan | water; mines | Kiho Dong (roster) |
| Granite Bell | mid | Gwangju | mines; orcs | Sungmin Gwak |
| Nine Wells | small | Daegu | beasts; orcs | Sujin Ko (roster) |
| Tangerine | small | Jeju (Busan in exile) | water; elves | Haeun Bu |
| Kawasemi | major | Tokyo | water; ice | Daichi Hayashi (roster) |
| Tsubame Line | mid | Tokyo | insects; strange (subway Gates) | Haruka Kise |
| Pacific Salvage | major | Los Angeles | water; fliers | Renata Cole |
| Hudson Line | major | New York | undead; insects | Celeste Marlow |
| Brightwater Company | top | New York, LA | demons; fire | August Hale |
| Western Hills Brigade | top | Beijing | orcs; demons | Wei Jiang |
| Monsoon | major | Mumbai | water; beasts | Kavya Iyer |

Each guild has:
- a tier, members, reputation and wealth (0 to 100);
- a specialty (`Guilds.THEMES`: a Gate's theme comes from its monsters, then its place);
- colours and a crest (a shape and a letter) and a grade (its strongest Hunter's rank);
- a headquarters, a motto and a history;
- a master and officers, who can meet you (a relation in your life) and appear in its cards;
- entry requirements: a rank, sometimes a stat, and a test Gate or an interview;
- rivals.

### Who holds a Gate's licence

Every Gate the world makes near a life (and every one in the national and world headlines) is
claimed in `Guilds.claim`:
- A guild buys it before the public hears, with this chance by rank: E 50%, D 62%, C 72%, B
  80%, A 86%, S 95%.
- Only guilds that work that city can buy it. A top guild also buys B and up anywhere in its
  country.
- A tier buys only its own ranks:

  | Tier | Ranks it buys |
  |---|---|
  | small | E to C |
  | mid | E to B |
  | major | D to A |
  | top | C to S |

- Which guild buys it is weighted by its wealth and its tier's appetite. Its own specialty
  counts 2.2 times, and its top two ranks 1.4 times.
- A Gate nobody saw (it was found only when it broke) is nobody's.
- The big and the odd ones go to auction instead. The chance is A 38%, S 60% and C/B a few
  percent. An odd reading (a Double Dungeon the instruments half-see) adds 85%, and a rare
  theme at C or above adds 20%.
- Nobody's Gate is the Association's roster's ("Association roster (unclaimed)").

**Where the owner shows:**
- The news names the original guild that raided each Gate, never a canon one.
- Hunter News' INCIDENTS tab says who held each licence (a guild, the auction, or the roster).
- Every raid card ends with its licence line (`Guilds.ownerLine`, at the end of `{gWarn}`, so a
  card saved before the guilds keeps its own words): "Licensed to the Ironvale Guild. Raid in 2
  days." The Hunter News LIVE tab says who holds each live Gate too.
- A raid you're called to (or go looking for) matches who you are. A guild member's raid is
  their guild's Gate, and its lines name the rival it outbid. A freelancer's raid is the
  roster's.

**In the live city:**
- Each Gate is one of the six city guilds', or the roster's (`Guilds.claimLive`). Big ones
  (B and up, or odd) go to the live auction about half the time.
- A banner stands beside the Gate in its owner's colours, with its crest letter and "LICENSED
  TO SKYFORGE", "ASSOCIATION ROSTER" or "LICENCE AT AUCTION".
- The incident's snapshot carries `owner`, `ownerName` and `auction`.
- The guild's NPC raid team walks in wearing the guild's name.

### Getting in: access

`Guilds.access(sim, life, inc)` returns `{ ok, route, label, how }`:

| Route | You're in when... | The card |
|---|---|---|
| emergency | it broke: the Association's emergency call | `hw_break_<L>_h` |
| licence | you hold its licence (won at auction, or your own guild bought it at the desk) | `hw_raid_<L>_lic` (`_own` for your own guild) |
| contract | a guild that holds it hired you: a fee to go in, and a share | `hw_raid_<L>_contract` |
| crew | a crewmate with access asked you in (`gdInvite`, or a live licence's winner's crew) | `hw_raid_<L>_crew` |
| guild | it's your guild's Gate and you're on its strike list (Strike Team and up, or a Member with favour 40+ for a Gate their rank fits) | `hw_raid_<L>_guild` |
| roster | nobody bought it, and it reads at most one rank above your licence | `hw_raid_<L>` |

Without access, the answer says how to get it:
- a civilian: keep clear;
- unregistered: register;
- not on the strike list: reach Strike Team, or earn favour;
- another guild's Gate: join it, take one of its contracts, or win the next one at auction;
- at auction: bid;
- too far above your licence for the roster: a guild or the auction.

A Red Gate or a Double Dungeon goes in by its own card.

### The Hunter app: Gate alerts

The life screen has **ALERTS** (with the unread count) and **GUILD** beside PARTY. Each year's
Gates near you make alerts (`Guilds.year`). Each alert says what it is, where, who holds the
licence, and whether you have access and how.

**The kinds of alert:**
- your guild's Gate ("GATE ALERT · B-rank · Seoul... licensed to Skyforge (your guild): the
  strike team musters in 2 days");
- a roster Gate you can sign;
- another guild's Gate;
- your licence;
- a contract;
- an auction;
- a Red Gate warning, or a Dungeon Break;
- a crew invite;
- won or lost at auction;
- a civilian's "Gate near you" (warnings only).

**They never spam:**
- At most 4 Gate alerts a year, the most urgent first: your licence, invites, your guild,
  warnings, contracts, the roster, auctions, others.
- The app keeps 12.
- The live city sends at most one alert every 40 seconds to each Hunter.
- SETTINGS turns each kind off: your guild's Gates, roster Gates, contracts, auctions, Red Gates
  and breaks, other guilds' Gates. Other guilds' Gates are off by default. Your licences and
  crew invites always come.
- An alert can be acted on in its own year only.

**Acting on an alert:**
- **GO IN** (an alert with access) puts the Gate's raid card up. Its GO IN walks your
  character into the dungeon, or plays the headless raid where there's no live city.
- A live Gate's alert has **GO TO IT** and **TAKE ME THERE**. Both play the `gateOpen`
  cutscene at the Gate, and TAKE ME THERE also walks you to the banner. Walking up to the banner
  (its prompt **Enter the Gate**) checks your access and takes GO IN at once, so the dungeon's
  entry plays `gateEnter`. Without access, a toast says how to get in.
- **AUCTION BOARD** opens the board.

### Joining a guild

**The directory** (GUILD, then DIRECTORY, `client/UI/GuildSheet.luau`) is a wall of crests,
built as the pyramid: TOP GUILDS, MAJOR, MID-SIZE, SMALL, each a grid. Each crest carries its
grade badge, its tier's colour, an S tag where it keeps S-rank Hunters, YOURS, and how many of its
people you know. Filters by tier and by where (your city, the country, abroad). A crest opens the
guild's **page**: its crest large, tier, grade, city, members, motto and founding year; its master
as their R6 figure and its officers; its reputation over the years (`Guilds.repTrend`, a column a
year); the people you know there; its Gates you've seen in the last two years; its rivals (their
crests open their pages); its story, hall and specialties; what it takes, and **APPLY**. The
server sends each guild as a short entry (`Guilds.brief`, about 70 KB for all 120 in `gdView`);
the long words (history, motto, hall, officers) the client reads from `GuildList` itself
(`GuildUi.static`).

**A scout's letter.** Now and then a guild comes looking for a licensed adult Hunter who isn't in
one (`Guilds.scoutYear`, at most every two years, about 10% plus 3% a rank, half that with a job):
one that works your district (or a top guild of your country) and takes your rank and stats,
weighted to bigger guilds for stronger Hunters, never one you left or said no to in the last two
years. Its card (`gd_recruit`) comes with the **letter** (`client/UI/GuildInvite.luau`, its own
layer over the card): the crest pressed in the wax, the guild's name, tier, grade and city, its
master standing there, head to feet (`GuildUi.figure`: their R6 rig built the way every named
person's is, from `GuildUi.masterLook`: their own look where GuildList or their Roster entry gives
one, else their class's outfit for their rank, a face from their name), the letter's words and
motto, and **THE OFFER**: your
role and title, the salary against what you earn now, the Gates you'd go into ("C to A-rank Gates
in Seoul · Gangnam..."), the perks, what it's known for, its reputation over the years and its
hall. **SIGN** joins it (favour 30), **SAY NO, FOR NOW** declines (it won't write again for two
years), **ASK FOR MORE** is a charisma check for a signing bonus (won: the bonus and you sign;
lost: the place goes to someone else). A poach (`gd_poach`) comes as the same letter. READ AS A
CARD puts the letter aside; the card is still there. The offer is `Guilds.offerView` (in
`gdView`'s `offer`), and it carries the card's words already rendered (`Sim:render` with
`Guilds.offerTokens`: the guild asking, yours for a poach, and the tokens the card was queued
with), so the letter never shows a `{token}`, however the card came up. A card forced from the mod
menu (`Sim:forceEvent`) gets its tokens the way a queued one does (`HunterWorld.onShow`).
`tests/guilds_check` and the screen rig's `guild-invite` state check that no word in the card or
the letter keeps one.

**Applying** uses an action and puts up a card:
- the guild's test Gate (`gd_trial_<tier>`: a fight, or the group test), or
- an interview with its master (`gd_interview_<tier>`).

Both get harder with the guild's tier. Accepted, you join it. Refused, you can try again next
year. Kestrel takes only people it knows, so its door opens in the chapters.

**Your rank is your career's.** Small and mid guilds put you on Guild Hunter; major and top
guilds put a B-rank or higher on Major Guild Strike Team. Their ladders read as the guild's
ranks:

| Guild rank | Guild Hunter | Major Guild Strike Team |
|---|---|---|
| Recruit | Trainee | |
| Member | Member | |
| Strike Team | Strike Team, Squad Leader | Strike Member, Strike Lead |
| Officer | Guild Officer | Assault Captain, Executive |
| Vice Master | (the guild's own card) | Vice Guild Master |

A B-rank joining a small guild starts on its strike team. You also meet one of its officers.

**Inside a guild:**
- Favour grows each year and with its raids. It drops if you ask off its strike list.
- Loyalty grows with the years and drops with rivals' contracts.
- Its cards come up (`Events/Guild_Life.luau`): a good quarter's bonus, the strike board's
  promotion, the vice master's chair, the training camp, its rival outbidding it, supper with the
  master, an officer who read your report, a longer contract, the open day.
- A strong Hunter gets poached now and then: sign with them (you keep your rank), stay, or use
  the offer.
- **LEAVE** (pressed twice) ends the guild and its career.

**The existing careers agree with this:**
- A Guild Hunter or Major Guild Strike Team job taken from the jobs list, or a life saved before
  guilds were people, is given one of its city's guilds of the right tier.
- A life with the Hunter's Chapters' Kestrel contract is Kestrel's.
- A life that leaves the career leaves the guild.
- `life.gd` is made the first time it's needed, so old saves load as they are.

### The Gate-rights auction

The Association auctions the licences of the big Gates (A and S), the odd readings and the
strange ones. Each lot on the board (`client/UI/AuctionBoard.luau`) is a card with a little 3D
diorama of the Gate (its portal in the reading's rank colour, the ground of what's inside), its
badge, a countdown, the risk as five pips, a bid bar (the reserve, the top bid and the likely
yield along one line) and the bidding guilds as their crests. Each lot shows:
- the Gate's rank, theme and place;
- its likely yield: a raid party's pay times 2.8, the whole Gate's crystals and drops (an odd
  reading's is two ranks up, times 3.4);
- its risk, Low to Extreme (by rank, a rare theme, an odd reading);
- the top bid and who holds it;
- the NPC guilds bidding: keen when it's their specialty, out when it's past what they'd pay,
  and against their rival;
- the last bids and the time left.

| Rank | Licence fee | Reserve (2 x fee) | Likely yield (million won) |
|---|---|---|---|
| E | 1 | 2 | 2 to 8 |
| D | 2 | 4 | 8 to 25 |
| C | 8 | 16 | 28 to 84 |
| B | 30 | 60 | 112 to 336 |
| A | 150 | 300 | 560 to 1,680 |
| S | 1,800 | 3,600 | 5,600 to 22,400 |

**How the guilds bid:**
- Each NPC guild values a lot at 34 to 62% of its likely yield, times 0.85 + wealth/400.
- Its specialty adds 30%, and bidding against its rival adds 12%.
- It never goes past its purse: 60, 420, 2,600 or 16,000 million won (small, mid, major, top),
  times its wealth/100.
- A raise is at least 6% (and at least 1 million won). A keen guild well under its limit
  sometimes jumps 18%.
- At the close, every guild that would still pay more gets a last call.

In practice an A-rank Gate goes for a few hundred million won, a B-rank for 100 to 200, and an
S-rank costs thousands.

**Your bid:**
- Only licensed adult Hunters bid.
- The whole bid is held as a deposit, and it comes back the moment you're outbid.
- If you win, the deposit is the price. You hold the licence, and a LICENCE WON alert's GO IN
  raids it with your crew.
- If an NPC guild wins, its team raids it, and the news says who won, for how much, and how the
  raid went.
- If nobody meets the reserve, the Gate goes to the roster.

**The life's own board (YOUR CITY):**
- At most 3 lots a year, each running 3 to 5 days of the life's auction clock.
- The guilds bid as the days pass; **WAIT A DAY** moves the clock.
- Whatever is still open closes at the next year.

**The live city's board (LIVE):**
- The same for everyone on the server, on a real clock: 90 seconds.
- A bid in the last 15 seconds buys 15 more.
- The guilds bid every 5 to 12 seconds.
- It opens from the GATE-RIGHTS AUCTION board's prompt at the Association HQ (`Map.marks.hq_entrance`).
- The Gate's NPC raid waits for the auction. A player's licence holds the Gate for four minutes
  before the Association sends its own team.
- A live deposit is kept in `life.gd.escrow`. If you leave the server mid-auction, it comes back
  the next time your life is seen.
- Cross-server auctions are not part of this.

### Screens and handlers

**The screens:**
- `client/UI/GuildUi` (the Hunter app, crests, the pills, what the server pushes);
- `client/UI/GuildSheet` (MY GUILD, DIRECTORY);
- `client/UI/AuctionBoard` (YOUR CITY, LIVE).

**The handlers:** `gdView`, `gdApply`, `gdLeave`, `gdAct { id, bring? }`, `gdRead`,
`gdSet { key, on }`, `gdBid { lot, amount }`, `gdWait`, `gdInvite { userId, alert }`.

**The pushes:** `{ gateAlert }`, `{ gateAuction = true }`, `{ guilds }`.

**The renders:** `tools/ui/states.luau` has guild-alerts, guild-alerts-settings, guild-sheet,
guild-directory, auction, auction-live, gate-card-owner and board-owner, at pc and phone.

**The tests:** `tests/guilds_check.luau` holds all of it:
- the guilds load and are original;
- Gates get owners by the rules;
- access by every route, and the refusals;
- alerts with the right access, capped, with settings;
- an auction start to finish (NPC bids, a held bid, refunds, the winner's licence and its card,
  an NPC winner's raid in the news, an unsold lot);
- joining, ranks, poaching and leaving;
- lives saved before guilds;
- 40 headless lives, with how often each route happens.

## Health and MP

A Hunter has **Health** (Vitality) and **MP** (mana), and nothing else to watch: there is no
Willpower and no Sanity meter in this game. The stat that feeds the pool is **Mana**
(`Games/BitLeveling/Mana.luau`); your MP is your rank's pool, grown by Intelligence and Mana, plus
what your skills, talents, house and gear add (`HunterWorld.mana`). Every perk that used to steady
your nerve now gives max MP or MP back faster, and says so. `tests/mana_check.luau` holds it.

## No flat pictures

Nothing in this game is drawn as a flat picture. A card's place (a classroom, a street with a Gate
in it, a gym, the docks) is built from real parts in a frame (`client/UI/Stage.diorama`, the same
part-built sets the fight scenes use), with your own R6 figure standing in it. The combat HUD's
floor telegraphs, damage numbers and lock-on marker are parts in the world. `docs/GUI_RESEARCH.md`
is what the HUD was designed from.

The places are BitLeveling's own (`Games/BitLeveling/Places.luau`): a city street at dusk (shop
signs, a convenience store's awning, a bus stop, delivery scooters), a covered night market (stalls
under striped awnings, paper lanterns, a stall of little mana-crystal charms), a back alley, an
apartment's living room with the city in the window, a guild office after hours (desks, screens, a
mana-crystal case), a Hunter training hall (mats, dummies, the mana-measuring pillar, a rank board),
a rooftop with a water tank and laundry, the riverside park at dusk with a lit bridge, a subway
platform, a Gate site behind a cordon (scaffolding, a crane, floodlights) and the Association's
plaza (white stone, a fountain, flags, a big screen). Each `replaces` some of the 27 stock sets the
kit made for the City (its Nest, a Wing's facility, the Great Lake...), so anything that names one,
a card, a vignette, a boss's arena or a street fight, builds BitLeveling's place instead. A scuffle
in the street is dealt among the eight open-air ones (`fights = "street"`).
`lune run tools/backdrop/scene -- --places all --pack BitLeveling --device banner` renders them.

## The city behind the menus (client/BackdropSkyline)

Behind the life-sim screens and the intro stands a live 3D city of BitLeveling's own: a modern,
Seoul-like Hunter city, original (no real logos), built far from the origin on the client only.
`Spec.backdrop = "skyline"`; `Config.backdrop = false` turns it off. The kit's other packs keep
their own backdrops (the City pack's `client/BackdropCity`), which BitLeveling never loads.

**Layers, near to far:** a street with shops, signs, lamps and cars; mid blocks of apartments and
offices with lit windows, rooftop tanks, antennas and billboards (Korean and English lines of the
world's own); downtown's towers, the Hunter Association tower (a lit crest, a beacon, searchlights)
and the Guild Quarter's six towers crowned in their guilds' colours with their crests
(BitLeveling's own: Skyforge, Ironvale, Silver Lynx, Azure Tide, Crimson Kite, Morning Star, each
lit from the Gate Year it was founded); the river with three bridges (one cable-stayed, one a lit
arch), traffic streaming across, a train, reflections; mountains and a far haze. In the air:
Gates hanging over the city (`client/GateVfx` whirlpools, with cheap stand-ins further off),
mana-crystal glows, birds, drones and helicopters. The camera drifts slowly, and each layer drifts
at its own pace.

**It follows the life** (`App.luau` passes the life's district, age, year and world to
`setArea`): the hour (dawn, day, dusk, night), the weather (rain, snow), the era (before the Gates
an ordinary city with ordinary billboards; the Gate Storm Years with Gates across the sky), the
world's twists (Red Gate Season tints it red, a quiet decade calms it, a festival lights lanterns
by the river), and the life's moments: a Dungeon Break that spread (smoke, emergency lights, a
broken street, a police car), a Red Gate (a red sky), a world boss (a huge shape on the horizon,
its core and eyes lit), an S-rank Gate (a giant Gate over the river). Behind a busy screen (a
sheet, the creator, the lobby) it goes calmer and darker, so the words stay readable.

**Shots** (`build`, `setArea`, `cinematic`, `shot`, `shake`, as the City's backdrop had): the
title, the menus' wide skyline, the intro's five lines (the sky opened over the river, a Gate in a
cordoned street, rooftops before dawn, the Association tower from its plaza, the city at dawn from
the hill), the guild towers, the bridge, an aerial, a life in Gangnam, Mapo or Guro, and a birth.
18 shots in all (`Plan.SHOTS`, with the older names the City's intro used as aliases); `lune run tools/backdrop/scene -- --list` lists the 28 offline takes.

**Cost:** PC about 5,200 parts (5,300 instances) for the calm city, up to 6,100 with a Dungeon
Break in the street; a phone gets the lite version, about 2,200 to 2,700 parts (783 lit windows
instead of 2,136, 224 lamps instead of 446, 46 cars instead of 132, fewer reflections, lighter
Gates, half-rate animation). The City pack's old skyline was about 1,300. Far towers are simple
blocks; the street, plaza and rooftop sets are built only when a shot needs them (a few at a
time over frames) and dropped after the camera leaves (two kept on a phone, three on PC); while
you walk the live city it takes itself out of Workspace (`init.client.luau` pauses it). Its props
carry the same `WorldRole` attributes the walkable city's do (`server/HunterLive/Map.luau`) under a
`ClientScene` folder, so `client/KitDresser` dresses them with the Blender world kit when
EditableMesh is on; without it they stay good-looking parts.

## Nothing from the old game

The kit BitLeveling grew from shipped another game (the City pack: Districts, Nests, Wings, the
Backstreets, Fingers, E.G.O) and Undermere. None of it reaches a BitLeveling session:
- the City's skyline and Undermere's crater are never loaded (the backdrop is picked by
  `Spec.backdrop`);
- every stock 3D set is replaced by a place of BitLeveling's own (above);
- every creature foe is drawn as a Gate monster of its family (`shape = "hunter:<family>"`:
  Engine/Creatures builds it from `Hunter/Monsters`, the live city's own monsters), not the City's
  Sweepers, Distortions or Abnormalities;
- the avatar catalog leaves out the City's looks (`cityLooks = false`: its uniforms, Nest suits,
  E.G.O coats, Bloodfiend reds, `city = true` in `Base/Cosmetics`);
- no flat pictures, no City emblems, cutscene palettes or world-event music;
- every sound and music id is Roblox's own, Pro Sound Effects, the client's engine files or APM
  music, each named (`python3 tools/sfx/verify_ids.py` checks them on the Creator Store).

`lune run tools/audit/old_models` lists all of it, file:line, with what keeps each out (35 found
before this pass, 0 now). `lune run tests/no_old_models_check` runs that audit and then drives a
real session through 125 screens: no old module is required, no creature is built in a City
shape, no flat picture is drawn, and no instance carries an asset id from an unknown source.

## The live city (server/HunterLive)

A walkable city built on the server (so everyone shares it), big enough to get lost in: a grid of
17 by 17 blocks, about 2,550 studs across (more than ten times the five-block city it replaced),
built by `server/HunterLive/Map.luau`. It has nine districts:

| District | What's there |
|---|---|
| **Downtown** | Dense glass towers round the big plaza with its fountain and the news screen. The Hunter Association HQ fronts the plaza. Players spawn here. |
| **Guild Quarter** | Six guild towers (Skyforge, Azure Tide, Ironvale, Silver Lynx, Morning Star, Crimson Kite: this game's own guilds, none from canon), each with a lit crown, its crest and banners. |
| **Hillside** | Apartment slabs, brick walk-ups on little lanes, a playground and a station. |
| **Market Street** | A pedestrian street of stalls and awnings under strings of banners, through rows of shops, with a gate at the downtown end. |
| **Harbor Yards** | Warehouses, a container yard with gantry cranes, and quay cranes over the river. |
| **Riverside** | The river across the city, three bridges (the cable-stayed **Grand Bridge** is a landmark) and the embankment walk down by the water, with stairs from the street. |
| **South Bank** | Homes, a school with its sports field, a playground and quiet streets. |
| **Grand Park** | Lawns, paths, a pond and the **TV tower** on its mound (the tallest thing in the city). |
| **New Town** | A big construction site (a tower frame going up, two tower cranes) and new apartment towers. |

An **expressway** runs over the city on pillars east to west, with a spur north through the Guild
Quarter. Subway entrances stand in five districts, and signposts name each district where you walk
into it. Beyond the city's (invisible) wall stands a skyline of distant towers.

**Gate sites** (`Map.sites`): about ninety, in every district, each `{ id, kind, pos, label,
district }`. Most new Gates open near someone walking the city (`Map.pickSite`). The other
modules can ask the city where things are:
- `Map.districts`: each district's name, centre and size.
- `Map.landmarks`: a name you can read in a headline ("the TV tower", "the Grand Bridge", "the
  Skyforge tower") to open ground by that landmark, where a crowd gathers or a world boss rises.
  There are 23, and every district has at least one.
- `Map.marks`: an id (`tv_tower`, `tv_tower_top`, `hq`, `news_screen`, `grand_bridge`,
  `expressway_junction`, `guild_<id>`, `subway_<district>`...) to the landmark itself, for
  cameras.
- `Map.districtAt(pos)`, `Map.sitesIn(id)` and `Map.waypointsIn(id)`.

**The city lives** (`server/HunterLive/CityLife.luau`):
- **Day and night:** a slow day (`Config.hunterLive.cityLife.dayMinutes`, 24 real minutes). At
  dusk the street lamps, the signs and the towers' crowns come on. Gates glow brighter at night.
- **Weather:** now and then it rains, or the fog comes in.
- **Traffic:** cars drive the streets in their lanes. They stop at red lights (the signals turn,
  north-south then east-west) and for people on the crossing. More cars run the expressway.
  The budget is `Config.hunterLive.traffic` (`cars`, `highway`); `traffic = false` turns it off.
- **People:** civilians walk the city's walking graph: round the blocks' sidewalks, over the
  crosswalks, along the river walk and over the bridges. There are 72 of them
  (`Config.hunterLive.civilians`, at most 120), more downtown and in the market. Someone nobody
  is near stands still. When a Gate opens they run down the streets away from it.

**On your screen** (`client/CityHud.luau`): the district you walk into is named across the top of
the screen, and the sky follows the city's clock and weather. The server publishes the
districts, the landmarks, the clock and the weather in `ReplicatedStorage.BitLevelingCity`.

**Streaming.** The place streams (Workspace `StreamingEnabled`, a 1,024-stud target radius and a
160-stud minimum, in `games/BitLeveling.project.json` and `tools/newgame.luau`'s template).
Every client always has the landmarks: the HQ, the guild towers, the TV tower, the Grand Bridge
and the skyline are `Persistent` models. Tall buildings ask for a streaming mesh, so they still
stand on the skyline when they're streamed out. Every NPC and monster rig streams whole
(`Atomic`). Before the server moves a character far (into a dungeon, the sparring hall, or back),
it asks for the world there first (`RequestStreamAroundAsync`). The city is about 27,000 parts on
the server; the world kit lays about 38,000 meshes over them. `tests/city_scale_check.luau`
checks all of this.

Every few minutes on average (about 1.7 times as often if anyone on the server is living a
High-Danger life, and more often later in the canon timeline), a Gate opens, running the same
engine on a clock. **Pacing and placement** (`server/HunterLive/Pacing.luau`,
`Config.hunterLive.pacing`):
- **Burstier, not a metronome**: quiet spells (gamma-shaped, 0.4-1.8x the mean), and about a third
  of the time a second Gate 25-60 s after the first. Over a simulated hour: Normal 15.7 Gates (was
  15.4), gaps 25-544 s (was 150-320 s), a quarter under 75 s and a quarter over 6 minutes; the
  mean stays about 230 s (High-Danger about 139 s).
- **Not beside you**: about 35% open near a walking player (was 80%); the rest are picked away
  from every player.
- **By district and time of day**: downtown and the market by day, the harbour and New Town at
  night (`Pacing.DISTRICT`, `Pacing.PLACE`).
- **Anywhere open**: about a third open on open ground the map's spot finder accepts
  (`Map.findSpot`): a street ("5th St in Hillside"), a park path, or a low rooftop (with a ramp
  up to it, `Map.roofStair`), besides the 88 fixed sites.
- **Always somewhere to go**: the toast says how far and which way ("820 m north-east of you"), and when no
  Gate is near the Gate tracker points at the nearest one anywhere.

What happens at a Gate:

- the portal opens (blue; there is no colour per rank in canon) and people react, each by temperament: most flee, some freeze, some help others, some shelter in doorways, some stand and film;
- police arrive and tape it off, with light bars and a siren; the Association's van arrives and measures it (the reading goes up on the news screen);
- a raid team walks in. It's cleared and the Gate closes, or it turns **red** and seals (the street goes red around it), or it **breaks**: monsters of its rank come out and chase whoever is nearest, civilians are knocked down (no gore: you can help them up; if nobody does they fade and are carried off), and the Association sends Hunters to contain it;
- monsters drop **mana crystals** you can collect and sell.
- **Whoever goes down falls limp and can be helped up** (`server/HunterLive/Downed`, `client/Ragdoll`,
  `client/DownRings`): a ring with the seconds over them, and a button to hold beside them (a blow breaks it
  off). Players: 40 s in a Gate, 30 s in the street, on an island or in an event, 3 s when nobody is near who could
  come, and GIVE UP skips the wait. NPC Hunters 30 s, the street's own people 25 s. Nobody comes: what always
  happened happens (a life, the clinic, the medics, the paramedics). Helping somebody up in the street counts
  among the lives you saved, once in ten minutes for each of them. Tests: `ragdoll_check`, `revive_check`,
  `revive_city_check`.
- **Shops pull their shutters down** near a Gate that's been found (110 studs; 200 for a break) and
  roll them up when it closes (`Map.closeShops`/`openShops`, at most 14 a Gate, one part each).
- Some people stay **calm** and walk away, and some **guide** others to a shelter, waving the
  frozen and the filming along (`Npcs.TEMPERS`: flee 46, shelter 14, help 9, film 9, freeze 8,
  calm 8, guide 6).
- **A break leaves damage** (`Events.wreck`): rubble piles, scorch marks, a broken lamp post or
  two, a wrecked car with smoke and barrier tape, about 34 non-colliding parts, at most 2 streets
  at once. When the Gate closes an Association **repair crew** walks in after 12 s and clears it a
  piece at a time (the tape last) over about two minutes.
- **The broadcasts vary** (`server/HunterLive/Broadcasts.luau`): each stage (opened, found,
  police, reading, raid, red, break, relief) has a pool of lines by rank, place, world mode and
  whether it's red or a spreading break, never the same line twice in a row.

**Walk the city** (dock) puts you in it as your R6 character. Your rank sets your health and speed;
civilians can only run, hide and help. **RESPOND** turns the nearest incident into a card in your
life. **HELP [H]** gets a frozen bystander moving. Hunters can **ATTACK [F / click]**:
- The weapon in your hand swings its own way: a slash, a smash, a thrust, a shot, a throw, a
  spell, a gust, a halo, a punch, a lash or a shield wall.
- It strikes with its element: fire, frost, lightning and so on (`client/WeaponFx`).
- Above that is the **skill bar** (Q E R T G) with a mana bar, and **SKILLS** opens the loadout.

If a monster brings you down, your life takes the injury, and it can kill you.

Admins (and anyone in Studio) get **TEST GATE**, **TEST BREAK** and **TEST RED GATE** buttons on
the dock, which open one at the site nearest them.

## Going in together

Hunters who walk one Gate together each keep their own way through it. The rules are in
`shared/Engine/Carry.luau` and the `GOING IN TOGETHER` part of `server/HunterLive/Dungeon.luau`;
`tests/group_dungeon_check` walks four Hunters through a B-rank Gate to check them.

**Getting in.** The Hunter who takes the raid invites their party or crew. Whoever accepts walks
into the same Gate. A Hunter under the Gate's rank sees **Go in carried?** and the terms (below)
before they go in; they have to say yes to it. If nobody in the party holds the Gate's rank, they
can't go in ("Nobody can carry you in").

**Each Hunter keeps their own:**
- **The fight:** their class, skill bar, loadout, target lock, potions and cooldowns. Nothing in
  the Gate touches another Hunter's. A Healer's heals and a Tanker's Provoke still reach whoever is
  near.
- **The screen:** the HUD's tracker, the party list (with who is down and who is carried), the
  loot popups and the end results are drawn for each Hunter from what the server tells them alone.
- **The loot:** each Hunter opens each chest for themselves. A crystal or a weapon cache that falls
  is there for every Hunter in the party to pick up once. Nobody's find is taken from anyone
  else. Once you've taken a drop it disappears from your screen and stays on the others'.

**A fork.** When the way forks, the other side stays open for **15 seconds** once someone walks
into one side. Whoever walks into the other side in that time takes it: the party splits, each side
fights what's in its own room (filled for how many went that way), and both meet in the hall past
it. The tracker says **PARTY SPLIT** and how many are left on the other side. The fork's room is
done when both sides are, or when nobody has stood on the other side for **8 seconds**. If nobody
takes the other side, it's sealed, as it is for one Hunter.

**Down, and help up.** A Hunter who falls in a party Gate is **down**, not out. A **Help up**
prompt stands where they fell, and a teammate holds it for **3 seconds** to get them back on their
feet with **35%** of their Health. The fallen Hunter sees **YOU'RE DOWN** and can wait for a hand or
pull out with what they got. If nobody is left standing, the raid is lost.

**Leaving.** Anyone can **PULL OUT** on their own and keeps what they found. The others are told,
and fight on. The Hunter who left gets their results right away (their own, and everyone's so
far). The run ends when the boss falls, or when nobody is left standing in it.

**Being carried** (`Engine/Carry`). A Hunter under the Gate's rank, in a party where someone else
holds it, is carried for the whole run. The share depends on the gap between the two ranks:

| Ranks over you | 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|
| Share of Hunter XP (and of the life's raid pay) | 50% | 35% | 25% | 20% | 15% |
| What your own blows are worth | 85% | 70% | 60% | 50% | 40% |

- **Protection:** no single blow takes more than **30%** of a carried Hunter's Health, and
  monsters look past them (they count as **1.6×** further away when a monster picks who to chase).
- **Loot:** chests, crystals and caches pay what they would at **your own rank, times 0.75**.
- **XP:** the share above, up to a daily cap by your own rank (E 500, D 700, C 1,000, B 1,400, A and
  S 2,000 Hunter XP a UTC day). Being carried never takes you up a Hunter Level: it fills the bar
  to just under the next level and stops there.
- **The record:** a carried Hunter's Gates, Dungeon Breaks, Red Gates, bosses, elites and kill
  rank don't count on their Hunter Record.
- **The screen:** the tracker shows **CARRIED · YOU KEEP 50% · NO LEVEL UP** (on a phone,
  **CARRIED · 50%**), and teammates see **CARRIED** in gold beside your name.

**The carry bonus.** When a Gate is cleared, every Hunter who holds its rank and stayed to the end
gets a bonus for each carried Hunter who stayed too (up to **3**):
- **Money:** a token from the Association, by the Gate's rank: E 1, D 2, C 4, B 8, A 16, S 40
  million won for each carried Hunter.
- **XP:** **10%** of the Gate's Hunter XP for each carried Hunter.
- **The record:** a line on their Hunter Record (`carries`).

**The results** (`client/UI/GroupResults`). At the end of the run, everyone sees every Hunter's
own line, most damage first: kills, damage, what they found, Hunter XP, and the carry bonus. Each
line is tagged **YOU**, **CARRIED 25%**, **PULLED OUT**, **DOWN** or **LEFT** where it applies.

The screens are in `tools/ui/states.luau`: `combat-group`, `combat-group-fork`,
`combat-group-down`, `combat-group-results` and `combat-group-left`.

## Cutscenes and the camera

Two client modules film the live city and its dungeons. `client/Cinematics.luau` plays the
cutscenes, and `client/PlayerCamera.luau` is the camera you drive the rest of the time. Neither
sends anything to the server, so a cutscene pauses nothing there.

### The contract

The server sends this on the HunterLive remote:

```
{ fx = "cine", kind, at = {x,y,z}?, look = {x,y,z}?, title?, sub?, rank = 1..6?, red?, hold?, ... }
```

`client/HunterLive` hands it to `Cinematics.play` (its `COMBAT_FX.cine`). The dungeons send
`gateEnter`, `bossIntro`, `midBoss`, `gateCleared` and `gateFailed`. The city's events send
`gateOpen`, `worldBoss` and `eventStart`. Any other kind gets a generic shot: the camera flies
to `at` and a title card shows `title` and `sub`. The client also plays two of its own:
- **rankUp**, when the life's Hunter rank goes up (an awakening or a re-awakening).
  `Cinematics.seeRank` hears every rank the client learns: client/App's life after each turn,
  and the walking character's `Rank`. The scene plays the next time your character stands in
  the city.
- **duel**, from the arena's first `duelCount`. The arena's `duelGo` cuts it.

### The cutscenes

Lengths are the first time you see one. **A scene is for the first time**: the same one again in the
session is shorter, or its words alone (`Cinematics.metBefore`). Short (below) is quicker still.
In a Gate only a boss's own scenes are longer than 3 seconds, and the server holds the fight for
those: nothing moves and nobody can be hurt. The first hit you take ends any of them.

| Kind | First time | After | What it is |
|---|---|---|---|
| gateEnter | 2.3 s | 1.5 s | Words only, the camera never taken. Black, a slit of light standing in it (the one in the game's logo) in the rank's colour, the Gate's name under it; the dark parts on the entrance like a door. |
| bossIntro | 5 to 6.2 s | its name alone, 1.5 s | Its own way in. There are 23 that bosses share, by kind and room (a throne, the snow, the ceiling, a heap of bones, through the wall, a statue, the dark, the sky, chains, fire, water, the dead, its ranks, a first shot, a bloom, under the floor, lightning, an anvil, a thread, mirrors, too big to see, poured, a whiteout), and 12 more that belong to one boss each. `client/BossStagings`, `client/BossStagingsOwn`; the table is `shared/Games/BitLeveling/BossEntrances`. |
| midBoss | 3.6 s | its name alone | The same ways, quicker. |
| bossPhase | 2.6 s | its roar and its words | It changes, and what changed stays on it: its armour comes off, it grows horns, it burns the room, it pulls a blade out of the floor, or (its last) every light goes out but its eyes. `client/BossPhases`. |
| lastBlow | 3.1 s | whose it was | How the boss goes down: whoever landed it, seen by the whole party. One strike for each class, one more for each of the 18 Monarchs on top of it, and ten ways of falling by what the boss is made of. A double strikes; nobody is moved. `client/LastBlow`. |
| doorCloses | 3 s | 2 s | The way back, a slab of black stone coming down over it, the thud and the dark, then round to the room and its rules. |
| gateCleared | 2.4 s | its words, 1.9 s | A beat of slow motion, then the camera part of the way round you as gold rises. |
| gateFailed | 2.6 s | 2 s | The colour drains, a slow draw back, "RAID FAILED", black. |
| gateOpen | 2.75 s | a line on the news page | The first rift you see tear open in the street, people running from it. |
| worldBoss | about 6.5 s | its name alone from more than 260 studs away | It comes up through the street by the same rule on the server and on every screen (`BossEntrances.rise`): the road heaves, its head and shoulders burst through and stop there, it climbs out. A boss that walked in (Big Hunt, siege) gets a guardian's three looks. The two island bosses have their own, 5 s: out of glass overhead, and up through the crater lake |
| crownRise | 3.2 s | a line on the news page | A colossus rises in the city. |
| eventStart | none | none | A city event never takes the camera; `client/LiveEvents` announces it. |
| rankUp | 3.4 s | whole | A low orbit as a pillar of light in the rank's colour rises round you, and the new rank's badge forms on the right. It waits until no fight is near. |
| classUp | 2.6 s | whole | Low in front of you as it gathers and goes, in the class's element. Words alone in a fight. |
| crowning | 3, 4 or 5 s by the step | whole | The class trials: `{ kind = "crowning", tier = 1..3, title, sub?, class?, subclass?, element?, color?, face?, seconds? }`. Filmed where you stand. Step 2 opens behind you with the light already rising; step 3 on your weapon hand, your back, your face, then holds on you. Scenes off: its title card. |
| duel | 2.6 s (inside the 3 s count) | the same | Between the two Hunters, low, on them, with their name plate. A whip pan to you and your plate. Out to both side-on, and VS. |
| generic | 2.8 s | It flies to `at` and orbits it, with a title card from `title` and `sub`. |

![Ten ways a boss comes in, two new phases, a last blow, and the crowning](images/cutscenes_sheet.jpg)

### How they play

- **A shot system.** A cutscene is a plan: shots on a timeline, each a camera move eased over its
  length. The moves are `Cinematics.MOVES`: dolly, orbit, crane, push in or out, a whip pan
  that swings round rather than through the eye, and hold. The easing curves are in
  `Cinematics.EASE`. Cues fire at set times (effects, sounds, the card), and the plan says which
  way the camera hands back.
- **What's on the screen.**
  - Letterbox bars (thinner on a phone).
  - The title card in the Hunter look: the Gate's or rank's badge, the kicker in the rank's
    colour, the title slamming in from twice its size with a white hit and a jolt, a rule drawn
    under it, and the sub. Other card styles: a soft fade, a banner, a forming badge, and the
    duel's name plates.
  - A flash, a vignette, and the skip hint ("any key", "B or Start", "tap").
- **The lens.** Depth of field on the subject, the field of view per shot, ColorCorrection
  grading, and a blur on whip pans. `CombatFx`'s shake still lands on top and follows its setting.
- **No walls.** Every shot's camera is checked with a ray from its subject and pulled in front of
  anything in the way.
- **One at a time.** Another one waits its turn, the fight's beats first, and plays straight on:
  the camera and HUD aren't handed back in between. If the same one arrives twice, it plays once.
  A boss's intro cuts in on anything lesser. One that had to wait is cut to what's left of its
  hold, or dropped if too little is left. A city one that waited 8 s is dropped.
- **The city's spectacles** (a Gate opening, a world boss, an event) play nothing inside a Gate.
  If something hostile is within 45 studs, they show only a quiet card at the top. Nothing plays
  unless you're walking: the life's own screens keep their camera.
- **A party skips together.** A boss's own scene is everybody's: your skip is a vote, the hint counts
  them, and more than half ends it for all (`Dungeon.skipIntro`). Alone it ends at once.
- **Nothing over a menu.** With a menu open, a boss's scene is only its name.
- **Skip.** Any key, a click, a tap, or a controller's B or Start skips (A doesn't, and neither
  does typing in chat). Nothing skips in the first 0.35 s, so a held attack doesn't. The key that
  skipped does nothing else, because the fight's controls are held while a cutscene plays and for
  a moment after (`Cinematics.blocking`, read by `CombatInput`'s `active`).
- **Everything comes back.** The combat HUD and the dock (hidden through HunterLive's hook), the
  controls (the PlayerModule's, disabled while it plays), and the camera. The camera becomes
  Roblox's Custom camera on your Humanoid, facing what the cutscene was about, with the field of
  view it had. It eases there from where the shot ended. If your character respawns, a cutscene
  about you ends. An error anywhere puts everything back at once, and so does walking out
  (`Cinematics.abort`).

### The settings

- **Cutscenes** (saved): All; Fights only (the Gates' and the duel's beats, not the city's
  spectacles or a rank up); Off.
- **Cutscene length**: Full or Short.
- **Camera shake**: Full, Gentle (0.45) or Off. It scales every `CombatFx.shake`.

The last two live on `Kit` for the session. They're offered to the server as `cineLength` and
`camShake` (quietly, nothing shows if refused), and are read back from `meta.settings` if the
server keeps them. Today `setSetting` only knows `cutscenes`.

### The camera you drive (client/PlayerCamera)

Roblox's own third-person camera does the driving and its popper keeps it out of walls. This
module adds to it, after it, and never takes the camera from you:
- **Zoom by place.** The city lets you pull out to 42 studs. A dungeon room is measured with eight
  rays round you and one up, and the limit follows it: 12 studs in a tight room, 30 in a big
  hall, less under a low ceiling. A lowered limit draws a far camera in at walking pace. You
  can't zoom nearer than 4.5 studs while you walk.
- **Locked on.** The camera slides over your right shoulder (1.7 studs, 1 on a phone). When you
  aren't turning it yourself (the mouse while dragging, a right stick, a drag on a phone, the
  wheel), it turns gently to keep the target in view, and lets go the moment you touch it.
- **Big bosses.** Near a boss taller than 10 studs, the view tilts up (up to 12°) and draws back
  (up to 10 studs), so its head and its blows stay in frame. The draw back is checked against
  walls.
- **Kicks.** The field of view widens on a dodge (-6°) and a plunge (-8°), and punches in (+5°)
  as the plunge lands.

The shoulder, the tilt and the draw back are put on after Roblox's camera each frame and taken
off before its next update, so your own heading and zoom are untouched. Only the lock's assist
turns the heading. The order round `Enum.RenderPriority.Camera`:

| Priority | Before Roblox's camera | After Roblox's camera |
|---|---|---|
| ±1 | PlayerCamera's framing off (-1) | PlayerCamera's framing on (+1) |
| ±2 | Cinematics' ease back off (-2) | Cinematics, a cutscene or its ease back (+2) |
| ±3 | CombatFx's shake off (-3) | CombatFx's shake on (+3) |

Roblox's camera runs at 0.

### Checks

- `tests/cinematics_check` plays every kind on a stubbed client, on a fake clock, round a
  stand-in for Roblox's camera. It checks:
  - the letterbox, the card's words, the HUD hidden, the controls held, and the camera moving;
  - that each lasts 2 to 6 s;
  - that everything is back afterwards, facing the right way;
  - skipping;
  - the settings;
  - queueing, merging, cutting in and stale bosses;
  - the city's spectacles;
  - errors and respawns;
  - the rank;
  - the player camera;
  - HunterLive taking `{ fx = "cine" }` off its remote.
- `tools/vfx/cine_sheet.luau` and `render_cine.py` render keyframes of a cutscene through the
  real client code (a choice of them: `docs/images/cutscenes_sheet.jpg`).

## The opening, the title and the menu

**The opening** (`client/OpeningCutscene.luau`, about 37 seconds, skipped at once by the button, Space,
Enter, Escape or a pad's A, B or Start) plays the first time you join. One idea: **you were the child
they saved, and you still wear the red scarf.** Night and rain: a great bridge is broken in the middle,
a Gate stands in the river, a bus hangs over the edge, and a child of six holds on to the rail beside
it. A hand comes up over the road, and then a face. Six Hunters let go of a helicopter. The Tank holds
the bus, the Mage freezes the wave, the Assassin runs up the arm, the Ranger shoots at the eye, the
Fighter cuts it off the edge. The Tank kneels: "One day, that's you."; cut from the child's face to
yours, twelve years later, the same scarf, the same place, first light; you walk out between the people
who came to see you off, a Gate opens in the sky, and you run and jump. The game's name comes up out of
its light. After the first time it is the morning alone (8 seconds), or none (Settings > Intro).

It stands on a set of its own (`client/OpeningSet`), far from anything else; the city behind the title
leaves the world for it (`Skyline.film`) and comes back. What happens is `client/OpeningFilm` (its
`SHOTS` and `ORDER`; the fight is `OpeningFight`, the promise and the morning `OpeningMorning`), and
`client/FilmActing` is how everybody in it moves: keys on a shot's own seconds, looks, hands that find
what they hold, breath. It ends on your own Hunter once your save has one.
**The title** (`UI/TitleMenu`, `client/TitleStage`) stands your own character in the city: a rooftop
at dawn, a playground if you are a child, the Gate pad at night from A-rank up, with your partner and
children beside you if you have them. One lit button, the rest quiet. The logo glides from where the
opening left it.

`tests/cutscene_check` plays the whole thing on a fake clock and stops it at every moment;
`tests/opening_scene_check` measures it frame by frame; `tools/front/opening.luau` with
`tools/front/film.py` draws a strip of it in seconds.

**The title** (`client/UI/TitleMenu.luau`) is live 3D: the Gate swirling behind six Hunters in
their class gear, mana drifting, the camera turning. Press PLAY (or any key) to open **the main
menu**:

| Entry | What it does |
|---|---|
| CONTINUE | Back into the life you're living. |
| NEW LIFE | Pick the world (the Normal World at the manhwa's pace, or the High-Danger World with Gates everywhere), solo or with friends, then BEGIN. |
| CHARACTER | Your Hunter's look for the live city, and your life's talent and class leanings. |
| SPINS | The talent spin and the family name spin. |
| CITY | Straight into the live city. |
| NEWS, ENDINGS, MARKET, FORGE, LEGACY, GUIDE, SETTINGS | The rest, as a row of small icon buttons. |

NEW LIFE, CHARACTER, SPINS and CITY are four big tiles, each an icon and one word. EDIT LOOK is
a small chip by your Hunter.

Your Hunter turns on a podium on the right. The kit's own intro and mode select still work for
packs without the live city (`Config.hunterLive.titleMenu = false` brings them back here too).

![The title](images/title_screen.jpg)
![The main menu](images/main_menu.jpg)

**Gates** in the live city are drawn by `client/GateVfx.luau` as canon draws them: a **standing
whirlpool**. It's a vertical disc of spiral arms turning around a dark eye, with a bright rim, an
inner horizon, mana drawn in from around it, and a light. It swirls faster as a break nears,
surges and cracks the street when it breaks, turns red when a raid is sealed in, and collapses
when it closes.

## Weapons, rarities and the market

`Hunter/Weapons.luau` has **373 weapons in 90 families: fifteen for every class**, graded E to S,
each with its own 3D model (`Hunter/WeaponModels.luau`). Every family has a weapon at every grade
or the one next to it, so a Gate of any rank can drop any family. The families, by class (the
ones added in v0.20 after the semicolon):
- **Fighter:** swords, katanas, odachi, twin swords, greatswords, cleavers, scythes, spears,
  tridents, axes, twin axes, greataxes, warhammers, gauntlets; falchions
- **Tanker:** shields, bucklers, tower shields, maces, hammers, flails, halberds, glaives, lances;
  war picks, bardiches, spiked arm-shields (and a push dagger), round shields and axes, war
  clubs, shield and spear
- **Assassin:** daggers, twin daggers, rapiers, sai, katars, claws, whips, chain-blades,
  kusarigama; tanto, karambits, hook swords, twin sickles, shuriken, blade tonfas
- **Ranger:** bows, longbows, crossbows, arbalests, javelins, throwing knives, chakrams; recurve
  bows, compound bows, paired crossbows, slings, boomerangs, throwing axes, blowguns, bolas
- **Mage:** staffs, wands, focus orbs, caged crystals, grimoires, floating grimoires, rune
  tablets, war fans; spellblades, twin orbs, prisms, hourglasses, rune quills, rune gauntlets,
  runestones
- **Healer:** lanterns, thuribles, handbells, rods, scepters, crescent staffs; lotus staves, sun
  discs, mending beads, light vessels, dew wands, healing harps, feather fans, moon mirrors,
  parasols

Each weapon has an **element**: none, fire, frost, lightning, venom, void, holy, wind or earth.
- **On the rig:** the element gives the weapon its glow, its particles and the colour of its
  swing trail.
- **In the live city:** `client/WeaponFx` draws each family's swing (a slash arc, a smash
  shockwave, a thrust streak, a bolt, a thrown kunai or chakram, a rune circle, a gust, a halo, a
  shock ring with claw marks, a lash, a shield wall) and each element's impact (a fireball, ice
  shards, bolts from above, a venom splash, a void implosion, a light pillar, a swirl of wind,
  flying rocks).
- **Names:** every weapon name is the game's own; none is a canon item.

Every weapon that drops is rolled for **stars**: ★ (70%), ★★ (24%, x1.35 power, glowing edges),
★★★ (6%, x1.8, a light of its own). On top of that, 1 in 60 is **Shiny** (x1.45 more, +6% hit chance
in every fight, gold trim and sparkles). Raids, breaks, Red Gates and Double Dungeons drop them;
harder places drop better ones. A better weapon goes in your hand, the rest to your stash. These
odds are shown in game (the Auction House's BROWSE tab); nothing changes them.

### The Forge: stars and enchants (v0.20)

**FORGE** (the dock in the city, the title menu next to MARKET, the gear page's weapon tile and a
"Visit the Forge" button under the stash) opens `client/UI/ForgeUI`. The server does every check
and takes every cost (`server/HunterForge.luau`); the numbers live in `Hunter/Forge.luau`.
**Nothing at the Forge is left to chance**: the cost is shown before the button, and paying it is
the result, every time. No failures, no breaks, nothing sold for Robux.
- **Forging a star:** ★ to ★★, ★★ to ★★★ (★★★ is the top). A Shiny weapon costs half as much again.
- **Enchant slots:** ★ 1, ★★ 2, ★★★ 3, Shiny +1. One of each enchant a weapon; levels I to V.
- **Removing an enchant** costs (twice a level-I enchant of that grade) and nothing comes back.
- **Materials** (`life.mats`): **mana crystals** (a shard of every crystal picked up in the city,
  every chest in a walked Gate, every cleared Gate, every raid's spoils) and **monster cores**
  graded E to S (a walked Gate's boss, a raid's boss room). A step on a grade-g weapon takes cores
  of grade g or better, the lowest first.
- **The look:** an enchanted weapon glows and throws motes in its strongest enchant's colour, carries
  a glowing rune for each enchant, and its swing leaves a streak in that colour
  (`WeaponModels.enchant`, `client/WeaponFx`). An Infusion turns the weapon's element: its glow,
  particles, trail, light and swings all follow.
- **Where they live:** a weapon's enchants are in its gear id (`w_<base>_<stars>[_s]+keen3+infuse_fire1`),
  so they go wherever the weapon goes: the hand, the stash, the market's escrow, an heir, a save.
  `Forge.installGear` gives the pack's gear table an `__index` that builds an enchanted weapon's
  gear def on demand (a copy of the plain one with the enchants' clash effects added).

The enchants (`Hunter/Enchants.luau`), each a real effect in both fights:

| Enchant | In the live city, a level | In a life-sim clash, a level |
|---|---|---|
| Keen | +6% damage | +1 Attack (the weapon's stat) |
| Swift | blows 4% quicker | +3 speed (strike first) |
| Leech | 2% of damage dealt back as Health (at most 2% of max Health a blow) | Drink (potency = level) |
| Precision | +2.4% crit chance | +2% hit chance |
| Ruin | crits 10% harder | +1 power per strike every 2 levels |
| Bulwark | 3% less damage taken | the same |
| Mana Flow | MP back 8% faster | the same |
| Vigor | +4% max Health | +5 max Health |
| Executioner | +8% damage to foes under 35% Health | Crush |
| Gatebreaker | +8% damage to bosses and elites | Pierce (level) |
| Bane of (a group) | +10% damage to one of 9 monster groups | Rupture |
| Fortune | crystals pay 6% more, and keep an extra shard | +3 Luck |
| Thorns | 6% of a monster's blow goes back to it | Riposte |
| Momentum | each blow of a chain +3% more than the last | Charge |
| (Element) Infusion | the element; +3% damage; the last blow of a chain carries it (fire and venom burn, frost slows, lightning and earth stun, void exposes, holy heals, wind throws back) | the element's status |

### The economy (v0.20): pricey at the top, reachable at the bottom

All prices in million won (`Forge.ECONOMY`):
- **Worth** of a ★ weapon by grade E..S: 3, 12, 45, 180, 800, 4000; x3.5 at ★★, x12 at ★★★, x4 Shiny.
  It's the Market's suggested price (enchants add 60% of what they cost).
- **Workshops** sell only the plain E..C weapons, at ★ and ★★, at their worth (an E ★ is 3), and buy
  any weapon back for 35% of its worth and a quarter of what its enchants cost.
- **The Auction House keeps 10% of every sale** (a money sink); the seller is paid the rest and
  told so. A listing's deposit (1% of the item's worth a 12 hours) is kept when it doesn't sell.
- **Forging** by grade (★→★★ / ★★→★★★): E 10 / 35, D 40 / 140, C 150 / 520, B 600 / 2,100,
  A 2,500 / 9,000, S 12,000 / 45,000, plus crystals and cores.
- **Enchanting** by grade (level I): E 5, D 20, C 75, B 300, A 1,250, S 6,000; each level costs
  more: I x1, II x2, III x4, IV x9, V x20, plus crystals (and cores from level III).

What `tests/enchant_check` prints: each step's cost against an hour of good play (half the walked
city: 40 crystals, 3 Gates, 2 events, 2 bounties; half the life's raids: 4 at the rank's pay):

| Rank | Income / h | Enchant I | ★→★★ | ★★→★★★ | I→V, one enchant | Top build* | Hours for the top build |
|---|---|---|---|---|---|---|---|
| E | 39 | 5 | 10 | 35 | 180 | 585 | 15 |
| D | 84 | 20 | 40 | 140 | 720 | 2,340 | 28 |
| C | 190 | 75 | 150 | 520 | 2,700 | 8,770 | 46 |
| B | 492 | 300 | 600 | 2,100 | 10,800 | 35,100 | 71 |
| A | 1,533 | 1,250 | 2,500 | 9,000 | 45,000 | 146,500 | 96 |
| S | 12,070 | 6,000 | 12,000 | 45,000 | 216,000 | 705,000 | 58 |

*Top build: a weapon of that grade forged from ★ to ★★★ with three enchants raised to V. A Shiny
one with four costs about a third more again. A first enchant takes well under an hour at any
rank; an S-grade ★★★ with high enchants is weeks of good play, and a status symbol.

**MARKET** on the dock (and in the title menu) opens the Auction House, below: weapons and
materials bought and sold on every server. An enchanted weapon is listed with its enchants (chips
in their colours, on every weapon card: the Auction House, the Forge, the gear page).

## Auction house

The Hunters' Market grew into a **worldwide Auction House** (`server/AuctionHouse/`: `init`
the rules and the handlers, `Ledger` the records and their transforms, `Stores` Roblox's services,
`Items` what's traded, `Stand` the city's stand; `client/UI/AuctionUI.luau` the screen, which
`MarketUI` still opens). It's a plain auction and buyout for the life's own money: no chance in
it, nothing for Robux, no Robux traded. (This is the house for items. The Gate-rights auction for
dungeon licences is the guilds' own: see "The Gate-rights auction" above.)

**Ways in:** the MARKET button on the dock, MARKET in the title menu, and, in the walked city, the
**AUCTION HOUSE stand** just outside Market Street's red gate (a notice board reading AUCTION
HOUSE / EVERY SERVER, and a lectern with the prompt: **B**, or the d-pad's left). The weaponsmith's
Forge is the stall nearest that gate.

**Selling (SELL):** a weapon (any stars, Shiny, enchants: they're all in its gear id, so they
travel with it) or materials (mana crystals; monster cores by grade). Either a **FIXED PRICE**, or
an **AUCTION**: a starting bid, an optional buyout, and **12, 24 or 48 hours**. Before you list you
see the suggested price (the item's worth from `Hunter/Forge`, enchants and all, and what the same
weapon or material sold for lately, once there are three sales to go on), the **deposit**, the
**10% fee** and what you'd get. Listing takes the item out of the life into escrow and takes the
deposit. **TAKE BACK** while nobody has bid (the deposit is kept).
(Builds) **Wearables** sell too, as the kind `accessory` (`Items.luau`: out of the wardrobe or off
the body, into the buyer's wardrobe; a search by class finds pieces cut for it and pieces for any
class). SELL lists them in a WEARABLES section between the weapons and the materials, the
wardrobe's first, then what you wear: a worn piece says **WORN · selling it takes it off**, and
its confirmation says it comes off.

**Bidding (BROWSE, MY BIDS):** the next bid beats the high bid by **5%** (at least 1); the box
starts at the least you can bid. Your bid's money is held; when someone beats it, it comes straight
back (to your life, or to your wallet if that life is over), and MY BIDS shows it as OUTBID with
RAISE while the auction runs. A bid in an auction's last minute moves its end to a minute later.
**BUY** buys out a fixed price or an auction's buyout, at once.

**The end:** the high bidder gets the item; the seller gets the price less the 10% fee, and their
deposit back. No bids: the item goes back to the seller. Whoever is offline is settled the next
time they play, on any server. Items that can't go into the life yet (no life, a full stash, or
that exact weapon already in hand) wait in the **auction locker** (MY LISTINGS, CLAIM).

**Search:** what it is (weapons, wearables, crystals, cores), class, family, grade, stars, Shiny, an enchant,
an element (an Infusion counts), a price range; sorted by ending soon, price either way, or newest;
20 a page (on a phone the filters fold under FILTERS). MY LISTINGS, MY BIDS and HISTORY (won,
sold, outbid, unsold, taken back) are yours.

**The storefront.** BROWSE is a shop window. Category tabs with their marks (EVERYTHING, WEAPONS,
WEARABLES, CRYSTALS, CORES) and, for weapons and wearables, the six classes with their icons; then the filters and GRID or
LIST. On the first page with nothing filtered, three rows catch the eye: HOT (the most bids),
ENDING SOON (under six hours) and THE BEST ON SALE (no listing twice). Every listing is a card: the
item itself as a live, turning 3D model (`client/UI/ItemPreview.luau`: a weapon is
`Hunter/WeaponModels`' own model at its stars, shine and enchants; crystals a cluster, cores a
glowing orb, in their grade's colour; a wearable is its own piece of the look, taken from the
rig's own path (`R6Rig.build` with that accessory on, less a bare rig: the same parts a Hunter
wears), on its own on a little round stand whose rim glows in its rarity's colour, and a piece
the rig can't draw shows its slot's mark instead) in its rarity's frame (★ steel blue, ★★ violet, ★★★
amber, Shiny gold), its name, grade, stars, enchants as chips, its price or high bid, its bids and
timer, and a ribbon (YOURS, YOU LEAD, ENDING). LIST shows the same as rows with a small model. A card
opens its **detail**: the item large (drag it to turn it), every number, **compared with the weapon
in your hand** (power, grade, stars, enchants, element, worth; green better, red worse, and a line
that says so), its enchants explained, the seller, the clock, its last 8 bids as a chart against
its start (`Ledger.BID_HISTORY`; the index's summary carries them), and its worth against its
price ("31% under its worth"). A **wearable's** detail shows its slot, grade, rarity (in the
rarity's colour) and class, what it gives, its set and its build synergy ("STARCALLER SYNERGY ·
worn by the Starcaller build: ..."), every number **compared with what you wear in that slot**
(of two rings or earrings, the weaker: the one it would take the place of), and its set's
bonuses with which pieces you wear or own. PLACE BID and BUY NOW open a **confirmation** that shows what you
get (the model, the name, its enchants) and what you pay, large, with your money after and the fee
explained (the 10% is the seller's; the buyer pays the price). A buy, or a win that came in while
the screen is open, is a **moment**: the item turns large in a burst of its colour, then flies
into the STASH (a wearable, into the WARDROBE). SELL shows what you're putting up large too, with the deposit, the fee and what
you'd get as a little receipt. Nothing here is left to chance: what a card shows is exactly what
you get. Buttons move with `UI/Motion` (no double submit, a spinner while the server answers);
the Forge shows the chosen weapon the same way.

| The numbers | |
|---|---|
| Fee | 10% of the final price (`Forge.ECONOMY.marketFee`), a money sink |
| Deposit | 1% of the item's worth a 12 hours: 1% (12h), 2% (24h), 4% (48h); back on a sale |
| Durations | auctions 12 / 24 / 48 hours (24 by default); a fixed price 48 hours by default |
| Bids | +5% over the high bid (at least 1); a bid in the last minute adds a minute |
| Limits | 8 listings and 20 bids a player at once; 1..10,000,000 million won; 200 bids a listing; a write every 2 seconds and 12 a minute a player |
| Materials' worth | a mana crystal about 2 (an hour of C-rank play over the crystals it brings); a core of grade g about an hour of rank-g play over the 4 cores it brings: E 10, D 21, C 48, B 123, A 383, S 3,018 |

### How a sale stays whole

The **truth** is a DataStore (`BitLeveling_AuctionHouse_v1`, `CONFIG.storeName`): `L_<id>` is a
listing (its state, item, high bid, every bid it has seen, and the deliveries it owes), `U_<userId>`
an inbox (deliveries waiting, and the ids already taken out). Both are only ever changed by
UpdateAsync with one of `Ledger`'s pure, idempotent transforms, so a call that errored after it
wrote can safely be made again. The player's profile holds their side: every escrow they have in
the house (`data.auction.out`), the deliveries already taken in (`applied`), the locker, the
history.

A listing: **listed, (bids), then sold / expired / cancelled, then settled** (and `void`, a
tombstone where a listing was never made). Every move between a profile and the DataStore is
two-phase, and its first phase is a **saved profile**: the item or money leaves the life into a
pending escrow, ProfileStore saves, and only once `OnAfterSave` shows the save holding that
escrow's id does the listing change. Then:
- a **crash before the listing took it** leaves a pending escrow: the player's next join asks the
  listing (UpdateAsync) whether it went in, and if not, makes sure it never will (a tombstone, or
  the bid marked void) and gives it back;
- a **crash after** leaves the listing owing deliveries, written in it: whoever touches it next (the
  buyer's or seller's next visit, any server's expiry sweep) delivers them into the inboxes, once,
  by their fixed ids;
- a **claim** applies an inbox to the profile, saves, and only then clears the inbox; `applied` and
  the inbox's own memory of what it gave out keep anything from being taken twice.

**Two servers buying the same listing**: UpdateAsync takes the two bids one after the other; the
second finds it sold, writes nothing, and its money goes straight back. **Expiry has no owner**:
every server sweeps ended listings every 30 seconds or so from the durable schedule (an
OrderedDataStore of end times) and the index, each under a short MemoryStore lease, each with the
same UpdateAsync (whoever is first ends it; the rest see it ended).

The **index** is a copy: a MemoryStore SortedMap (one short summary a listing, by end time) that
each server reads into a cache while someone there is browsing, plus recent sale prices and the
sweep leases.
MessagingService only says "something waits for player X" or "the index changed"; every server
also looks in its players' inboxes every two minutes, so a lost message only delays. Nothing trusts
the index or the messages.

**Old escrow:** the per-server market's escrow (`data.marketEscrow`) goes into the player's locker
on their first join (one profile, one save) and from there into the life; `data.marketWallet` is
still the wallet a sale pays into when no life is alive.

**Without the stores** (Studio without API access, the tests, the screen rig) the same API is kept
in the server's memory and the screen says **THIS SERVER ONLY**; a live server never does that (its
profiles are real): there the house says it's **closed for a moment** and opens when the DataStore
answers. In Studio, turn on *Enable Studio Access to API Services* to try it worldwide (it then
uses the real stores, as ProfileStore does).

`tests/auction_check` runs several simulated servers on fake DataStore, OrderedDataStore,
MemoryStore and MessagingService (Roblox's semantics: UpdateAsync re-runs on a conflict, JSON-only
values, errors before and after a write, budgets, TTLs, a memory quota, dropped messages) and a fake
ProfileStore (a crash loses what wasn't saved): every step above, two servers buying at once, a
crash between every pair of steps, search, migration, and a fuzz of random lists, bids, buyouts,
cancels, time jumps, players moving between servers, crashes and store faults (6 seeds of 1,000
operations by default; `FUZZ=1500 SEEDS=40` held too). After it, every weapon exists exactly once,
every crystal and core is there, and the money is what it was less the fees and the kept deposits.

## Classes, skills and talents

Every awakened Hunter has a class (canon's six: Fighter, Mage, Assassin, Tanker, Ranger, Healer),
leaned by your stats and birth talents (`Games/BitLeveling/Skills.luau`). Skills are learned on
the DO tab; each needs a rank, enough of its main stat, and the skill before it.
- **Class skills:** each class has **12 skills on two paths**: Fighter Blade and Vanguard, Mage
  Elements and Arcane, Assassin Edge and Night, and so on for the others. That makes 72 in all.
- **Magic schools:** there are **12 schools** of four spells each: fire, frost, lightning, wind,
  earth, water, holy, void, venom, life, arcane and sound.
  - The Mage learns nine of them all the way through, the Healer holy and life, the Assassin
    venom.
  - Once a class has its own third skill, it can learn the first two spells of the schools that
    suit it. A Fighter can learn fire, earth and sound, for example.
- **Hunter craft:** six skills any class can learn: Mana Sensing, Field Medicine, Mana Armour,
  Mana Breathing, Blink, Gate Instinct.
- **Talents:** at birth you get one of **70 talents**, by rarity, from Ordinary to One in the
  World.

**In the live city:** those skills open **251 moves** (`Hunter/Abilities.luau`), and the Monarch
classes add 78 more ([`MONARCHS.md`](MONARCHS.md)).
- **Where they come from:**
  - each class's own signature moves
  - 10 or 11 per magic school
  - the physical arts (sword, spear, fist, archery, shield, assassination)
  - Hunter craft
- **Unlocking:** a move unlocks when you learn its skill and reach its rank, E to S. A Hunter
  keeps unlocking new ones for a whole career.
- **Scaling:** every move's damage, mana cost, cast time, reach and heal come from one table by
  rank, so an S-rank move does 3.5 times an E-rank one in the same slot.
- **The skill bar:** five slots.
  - **Q** quick, **E** move, **R** power, **T** guard or support, **G** ultimate.
  - By default each slot takes the best move you have.
  - **SKILLS** (or **K**) opens the loadout: search, filter by class, school, art or craft, and
    see why a locked move is locked.
- **MP:** your pool grows from 100 at E-rank to 680 at S, plus Intelligence and Mana, and
  refills over time.
- **Effects:** every move has its own effect (`client/SkillFx.luau`): 81 made by hand, the rest
  composed from 34 shapes (projectiles, novas, beams, meteors, pillars, walls, domes, chains,
  storms, constructs of mana...) in the element's colours.
- **On the server:** every hit is decided there, from your rank, weapon, main stat and buffs.

## Builds and wearables

Every life has a **build**: some stats are dominant and one is weak, so two Hunters of the same
class can play very differently. On top of the build sits an **archetype**, and on top of both
sits what the Hunter **wears**. The data is `Hunter/Builds.luau` and `Hunter/Wearables.luau`;
`Wearables.install(pack)` (in `Games/BitLeveling/init.luau`, before the Forge) puts both into the
pack as `pack.builds` and `pack.wearables`.

### The build (the profile)

- **At birth** a life is dealt a **primary** stat, usually a **secondary** one (75%) and a
  **weak** one. The YOU tab shows it as, for example, "Primary: Agility (×1.4 growth) ·
  Secondary: Luck · Weak: Vitality".
- **What tilts the draw:** the talent (most), the other traits, the classes the creator leaned
  to, and the family. 15% of births are a **surprise**, drawn from flat weights: a bookish
  family's child who turns out to be all legs. The weak stat leans the other way, to what the
  life leans to least; across everyone each stat is about as likely to be weak (13–16%) as it
  is to be primary, so no stat is the usual weak one.
- **Its own dice:** the profile is dealt from a hash of the life's id, so the life's own dice
  roll exactly as they would without it, and an old save gets the same profile when it loads.
- **What it does:**

  | Role | Nudge at birth | Growth (every gain: training, raids, events, childhood) | Vitality: heal / max |
  |---|---|---|---|
  | Primary | +6 | ×1.4 | ×1.25 / +12% |
  | Primary with no secondary | +8 | ×1.5 | ×1.3 / +15% |
  | Secondary | +3 | ×1.2 | ×1.1 / +6% |
  | Weak | −3 | ×0.75 | ×0.9 / −5% |

  A child also grows into it with no dice: the primary +1 at every even age from 6, the
  secondary +1 every fourth year. The growth applies after a talent's, with its fraction landing
  by chance (`Engine/Effects.statDelta`), so a gain of 1 feels it too: on average +1.4 to the
  primary, +0.75 to the weak stat. A Training lesson grows by it as well (`Engine/Training`).
  What isn't a gain (an awakening's class stats, a trait's or a relic's flat stats, the yearly
  drift) isn't scaled.
- **At awakening** the class leans to the build: a class whose main stat is the primary is
  twice as likely, and a body weak in the class's own stat seldom wakes into it. Then the build
  leans to the class: 65% it stays, 15% the class's main stat takes over as primary (the old
  primary comes second), 20% the mana reshapes it, leaning to the class's stats. The awakening
  card reads the result ("The reading also showed the shape of your mana. Primary: Strength
  (×1.5 growth) · Weak: Charisma. Archetype: Berserker.").
- **How far it goes:** in 40 headless lives played to 30 (`tests/builds_check`), the primary
  ends at about 80 and the other stats about 60, with the weak one 18 points under the primary;
  the same lives with builds turned off end with those stats 5 points apart (primary 68, weak
  64). The weak stat's own pull is the smaller one (61 against 64): about half of a stat's growth
  by 30 is from things that aren't scaled, and the stats that are often weak are ones every life
  trains.

### Archetypes

Class × build gives one of **24 archetypes**, four for each class: three keyed to a stat and one
default for everything else. The class's archetype for the primary wins; otherwise the one for
the secondary; otherwise the default. Each archetype is a trait ("Archetype: Berserker"), so its
clash numbers count everywhere a trait's do. Its **city** part is applied by
`server/HunterLive/init.luau` (`buildLive`), and its **party** part is what an NPC Hunter of that
archetype adds beside you.

| Class | Archetype · perk | In fights (life sim) | In the city |
|---|---|---|---|
| Fighter | **Berserker** · Red Rage (STR) | +2 Attack with STR | up to 30% more damage as your Health falls |
| | **Duelist** · Riposte Rhythm (AGI) | +1 power per strike with AGI, +3% hit | +6% crit, blows 8% faster |
| | **Warlord** · Banner Voice (CHA) | +2 Attack with CHA, +1 Attack in fights | +6% damage, +5% Health |
| | **Vanguard** · Front Rank (default) | +1 Attack in fights, 5% less damage taken | +5% damage, +8% Health |
| Mage | **Arcanist** · Deep Formulae (INT) | +2 Attack, +1 power per strike with INT | +12% skill damage |
| | **Wellspring** · Bottomless Well (MP) | +2 Attack with MP, +30 max MP, MP comes back 20% faster | cooldowns 5% shorter |
| | **Battlemage** · Spell-Edged Blows (STR) | +1 Attack with STR and INT | +15% to plain blows |
| | **Starcaller** · Quick Sigils (default) | +3% hit | cooldowns 10% shorter, +3% crit |
| Assassin | **Fortune's Edge** · Lucky Opening (LCK) | +2 Attack with LCK, +6% hit | +8% crit, crits 25% harder |
| | **Shadowstep** · Between Heartbeats (AGI) | +2 Attack with AGI, +2% hit | blows 10% faster, +1 dodge, +6% speed |
| | **Reaper** · Last Cut (STR) | +1 power per strike with STR | 35% more damage to a monster under 30% Health |
| | **Nightblade** · Venom Habit (default) | +3% hit, +1 Attack in fights | +4% crit, +4% damage |
| Tanker | **Bulwark** · Unmoving (VIT) | 12% less damage taken, +15 max Vitality | +15% Health |
| | **Siegebreaker** · Shield Bash (STR) | +2 Attack with STR, 5% less damage taken | +8% damage, 10% of a blow taken goes back |
| | **Aegis** · Mana Shell (MP) | +1 Attack with MP, 8% less damage taken, MP comes back 15% faster | +5% Health |
| | **Stalwart** · Hold the Line (default) | 6% less damage taken, +10 max Vitality | +8% Health |
| Ranger | **Hawkeye** · Long Sight (AGI) | +1 Attack with AGI, +4% hit | +6% crit, +6% skill damage |
| | **Tactician** · Snare Craft (INT) | +2 Attack with INT | cooldowns 10% shorter, +6% skill damage |
| | **Wayfinder** · Found Paths (LCK) | +2 Attack with LCK, +2% hit | +15% crystals from pickups and chests, +3% crit |
| | **Pathfinder** · Light Feet (default) | +2% hit, +1 Attack in fights | +8% speed, blows 5% faster |
| Healer | **Lifewarden** · Deep Mending (MP) | +2 Attack with MP, MP comes back 10% faster | heals 20% stronger |
| | **Beacon** · Rallying Light (CHA) | +2 Attack with CHA | heals 10% stronger, +5% damage |
| | **Oracle** · Foresight (INT) | +1 Attack with INT, +3% hit, MP comes back 10% faster | cooldowns 10% shorter |
| | **Mender** · Steady Hands (default) | +1 Attack with MP, 5% less damage taken | heals 10% stronger |

- **Spread** (3,000 forced awakenings): every archetype turns up, the most common
  (Berserker) at about 15%, the rarest (Oracle) at about 1%. Fighters are 30% of awakenings,
  as the class weights in `Spec.luau` say.
- **NPC Hunters** get a build and an archetype from who they are (`Builds.forNpc`): a roster
  Hunter is the same in every life, and anyone else is the same throughout one life. Their
  profile shows it ("ARCHETYPE · Perk", the build, what they add beside you), and
  `Engine/Party` adds their archetype's party part to their help in a fight. The live city's
  responders roll one too and carry it as the `Archetype` attribute.
- **Old saves:** a life saved before builds gets its profile when it's first looked at
  (`ensure`); an awakened one gets its class's archetype.

### Wearables

**209 wearables** in eleven slots: head, face, neck, two ears, wrists, hands, waist, back and two
rings. They are gear slots in the life sim (`ear`/`ear2` and `ring`/`ring2` are pairs), so they
pass to an heir as heirlooms. What you own but don't wear is your **wardrobe** (`life.wardrobe`,
up to 60).

- **A piece:** an id (`wr_...`; the Journal's own are `jr_...`), a name, a slot, a grade (E to S), a rarity (Common to
  Legendary), the class it's cut for (or any), maybe a set, maybe a **synergy** (an archetype it
  was cut for), and a visual: an accessory id from `Hunter/Accessories.luau` that the R6 rig
  draws, picked by body spot (`Wearables.VISUAL_SLOTS`: a ring shows as a `hand` ring, which the
  rig puts at the arm block's lower end; gloves as `gloves`; a pin or a medal on the chest). Every
  piece has one. The city draws the look's own accessories first, then what's worn, as many as
  `Accessories.fit` lets the rig draw together.
- **Its stats** come from a budget set by grade and rarity (`BUDGET × RARITY_BUDGET`), spent on
  its mix: +1 to a stat per point (Strength, Agility, Intelligence, Mana, Charisma, Luck), +3 max
  Vitality, +4 max Vitality and +1.5% Health in the city, +5 max MP, MP comes back 3% faster, crits 3%
  harder; +1% hit chance and 2% less damage taken cost 3 points each; 3% less damage from an
  element (fire, frost, lightning, venom, void) costs 1, and every 5 points also weaken that
  element's status in a clash.
- **Caps on what's worn together:** +15% hit chance, 30% less damage taken, 60% of one element.
  In the city each effect has its own cap (`Wearables.LIVE_CAP`).
- **Examples:** Recruit's Wristband (E Common): +1 Strength, +6 max Vitality. Redfang Choker
  (A Legendary): +17 Strength, +1% hit chance, crits 30% harder, and for a Berserker +7 Strength
  and +7% damage. Frostbound Mantle (B Epic): +28 max Vitality, 33% less Frost damage, +11%
  Health in the city.
- **Sets:** 17 sets of 3 to 5 pieces (67 pieces in all), with bonuses at 2, 3 and (five-piece
  sets) 4 or 5 pieces.
  - Starters: Association Recruit, Night Market Charms.
  - One for each class: Ironbound Vanguard, Starlit Scholar, Nightveil, Bastion Oath, Wildwind
    Tracker, Dawnmender.
  - Dungeon sets, which drop more in Gates of their kind (`DungeonTypes`): Frostbound (ice,
    snowfield, crevasse, citadel), Emberforged (forge, lair, lava tubes, caldera, obsidian,
    bastion, library), Mirefang (ruin, grove, hive, nest, bog, jungle, mushroom, thorn maze,
    roots, slime, bamboo, drowned), Stormcrown (ridge, throne, storm peak, sky islands, roost,
    celestial, starfall), Cryptwarden (crypt, mine, cavern, graveyard, tomb, lich spire, manor,
    mirror, rift).
  - Boss sets (B to S): Ogre Chieftain's Trophies, Minotaur Warchief's Harness, Hollow Lich's
    Regalia, Dragon-kin Matriarch's Hoard.
  - The rest are 108 material pieces (a material in all nine kinds, from copper and knotted cord
    at E to abyssal shell and colossus stone at S), 16 named pieces (8 of them quest rewards)
    and the Hunter's Journal's 18 (`jr_*`, `Wearables.JOURNAL`).
- **The engine:** a piece's own stats are gear fields. Set bonuses and synergies are
  `activeSets` rows. What's worn counts in a clash (`Sim:clashSides`), in toughness, max
  Vitality and MP. The city reads all of it through `Wearables.hooks.liveOf` (resists against a
  monster's element, the stats in skill and blow damage, the archetype). The rig draws the
  visuals, and the character carries a `Wearables` attribute ("head=wr_...,ear=wr_...").

### Where wearables come from (the odds are on the gear page)

| Source | Chance | What |
|---|---|---|
| A Gate's spoils (life sim and walked) | 10% | a piece of the Gate's grade (25% of the time one lower) |
| A boss room | 25% | the same; 40% of the time from that grade's boss set |
| A chest in a walked Gate | 8% | the same; in a Gate of a set's kind, 35% of them are that set |
| The Jeweller | 10 pieces a year | Common to Epic, never Legendary, a boss's or a quest's; at most one grade over yours; 1.6× worth |
| Quests | by id | `Wearables.QUEST`: a story reward gives one with `result.gear = "wr_assoc_lanyard"` |
| The Journal | by id | `Wearables.JOURNAL`: the Hunter's Journey's 18 `jr_*` pieces, under its own ids, names and slots; claimed, one goes on (or into the wardrobe) through `pack.wearables.give`. Never dropped, never stocked by the Jeweller, outside every drop pool's odds; they trade on the Auction House like any piece |
| The Auction House | any | item kind `accessory` (`{ k = "a", g = id }`, code `a:<id>`) |

- **Rarity within a grade:** each piece weighs by its rarity (Common 50, Uncommon 28, Rare 14,
  Epic 6.5, Legendary 1.5). So a grade drops what it has, and the gear page gives each grade's
  odds as shares (E: Common 88%, Uncommon 12% ... S: Rare 42%, Epic 49%, Legendary 9.0%).
- **The dice:** the life sim's drops use dice of their own (a hash of the life and a counter);
  a walked Gate's use the server's `Random`. Nothing is sold for Robux, and nothing changes the
  odds.
- **A full wardrobe:** a piece found then is sold to a broker at its buy-back price.

### Worth and prices (million won)

Fitted to the Forge's economy (`Hunter/Forge.ECONOMY`): `WORTH[grade] × RARITY_WORTH`. A
Common is under a ★ weapon of its grade, and a Legendary is over it but under four hours of
that rank's income.

| Grade | Income an hour | ★ weapon | Common | Uncommon | Rare | Epic | Legendary | Jeweller |
|---|---|---|---|---|---|---|---|---|
| E | 39 | 3 | 2 | 3 | 5 | 9 | 16 | 3–14 |
| D | 84 | 12 | 8 | 13 | 21 | 36 | 64 | 13–58 |
| C | 190 | 45 | 30 | 48 | 78 | 135 | 240 | 48–216 |
| B | 492 | 180 | 120 | 192 | 312 | 540 | 960 | 192–864 |
| A | 1,533 | 800 | 520 | 832 | 1,352 | 2,340 | 4,160 | 832–3,744 |
| S | 12,070 | 4,000 | 2,600 | 4,160 | 6,760 | 11,700 | 20,800 | 4,160–18,720 |

The Jeweller sells at 1.6× worth (less what a life's discounts take off) and buys back at 35%,
so buying and selling back never pays. The Auction House keeps its usual 10% fee.

### Screens and handlers

- **YOU tab** (`client/UI/SidePanel.luau`, `drawBuild`): the archetype ("BERSERKER · RED
  RAGE"), its line and what it does, then the primary, secondary and weak stats with their
  growth, max Vitality, the build at birth and how the awakening changed it. Before an awakening
  it shows the archetypes the build points at, one for each class.
- **The gear page** (`client/UI/Arsenal.luau`, `Arsenal.wearing`): WEARING (the eleven slots,
  each with Take off, and the totals), the archetype's synergies, the wearable sets with each
  tier lit when it's on, the wardrobe (Wear, Sell), the Jeweller (`Arsenal.jeweller`: ten
  pieces and Buy) and the odds.
- **The awakening card** (`Events/Awakening.luau`): the build and the archetype, from the
  `{gBuild}` and `{gArch}` tokens.
- **An NPC's profile** (`client/UI/NpcProfile.luau`): their archetype and build.
- **The server** (`server/init.luau`): `wearEquip { id, slot? }`, `wearRemove { slot }`,
  `wearBuy { id }` and `wearSell { id }` go through `Wearables.hooks.act`. `info.wearSlots`
  names the slots.
- **The Auction House** (`client/UI/AuctionUI.luau`): a WEARABLES category, the pieces as cards
  (each turning on a stand in its rarity's colour: `UI/ItemPreview.wearable`), a detail with the
  slot, set, synergy and a compare with what you wear in that slot, and a WEARABLES section on
  SELL (a worn piece says that selling it takes it off). See "Auction house".
- **UI states** (`tools/ui/states.luau`): `build-you`, `build-gear`, `build-sets`,
  `build-jeweller`, `build-awaken`; in the Auction House `market-wearables`,
  `market-wearable-detail`, `market-wearable-detail-more`, `market-wearable-bought`,
  `market-sell-wearables`, `market-sell-wearable`, `market-sell-wearable-confirm`.

## The long game: Hunter Level, the sky, mastery, titles

What keeps growing over many hours belongs to the **player**, not to one life
(`profile.Data.hlProg`), and goes on from life to life. `Hunter/Progression.luau` is the data
and the rules, `server/HunterLive/Progress.luau` alone grants and keeps it, and
`client/UI/ProgressionPanel.luau` draws it (the **HUNTER LV** dock button, or **J** / a
controller's View button while you walk).
- **Hunter Level** 1 to 100 (about 131,000 XP): monsters put down, by rank (a boss three times,
  an elite twice), Gates cleared from the inside (pulled out of, or lost: a share), Gates stood
  by to the end, Dungeon Breaks held, crystals, caches, bystanders helped, incidents answered,
  and moves used in a fight.
- **The constellation**: 269 stars in seven constellations drawn as a night sky. The Gate (52)
  is everyone's; each class has its own (the Greatsword, the Staff, the Twin Fangs, the Kite
  Shield, the Drawn Bow, the Lantern). A point a level and one or two a title; a star is charted
  from its constellation's first or beside one already charted; the Gate is shared, a class's
  chart counts only in a life of that class. Releasing one costs mana shards (from crystals) or
  the life's money.
- **Mastery**: every move gains it when used in a fight, I to V, each rank a little stronger
  and quicker; at V it **awakens** into a form of its own (Cleave becomes Sundering Cleave).
- **Titles**: 67, one worn under the Hunter's name for a small bonus.
- **In the fight**: `Progression.effective` is the one place a move meets all of it; the server
  casts that, never the bare move. A player with nothing charted casts every move exactly as
  written.

## Live events

The big shared moments of the live city, run by an **event director**
(`server/HunterLive/Events.luau`, the world boss in `WorldBoss.luau`) on the city's own clock.
It starts one every 4 to 7 minutes (sooner the more Hunters are walking, never before the city's
first Gate is due), picks it by how many are walking and how strong they are (a rank under D
rarely gets a Red Gate), and sizes it to the crowd's middle rank. Every event is announced with
a toast, a LIVE line in each walking life's news, a line on the plaza screen and the `"cine"`
**eventStart** for the cinematics; one at a time is the director's own, while breaks and red
Gates from the street run alongside. The numbers are `Config.hunterLive.events` (anything left
out takes `Events.DEFAULTS`).

| Event | How it starts | How it plays | How it ends |
|---|---|---|---|
| **Dungeon Break** | Every Gate that breaks in the street; or an *unstable Gate* the director opens, which breaks after 14 s | Its monsters pour out in **waves** (3-6 by rank, one more with 4+ Hunters; a wave when the street is nearly clear or every 28 s, up to 14 alive), the Gate's own family through `Npcs.spawnMonster` and `MonsterAI`. Then its **keeper** comes out: the family's leader, scaled 1.35x, 7x its Health (more per Hunter), a boss. Civilians flee; up to 5 near it **cower** and can be led to a shelter (hold E, *Lead to safety*) for a bonus | The keeper falls (won). Nobody landing a blow for 50 s: it **escalates** (twice at most): one more wave, bigger waves, and a second street it pours into. After 5 minutes the Association contains it |
| **World boss** | Every 20-30 minutes (the first after 8), at a landmark (`Map.landmarks`, else the plaza, park, lot, yard or site) | See below | It falls (won), or after 10 minutes it sinks back under the street |
| **Gate storm** | The director | 3-5 Gates tear open across the city a second apart. Stand within 30 studs of one to **seal** it: 6 + 2 x its rank seconds, faster with more Hunters and for one of its rank or higher | After 100 s the least-sealed one **breaks** (a Dungeon Break). After 170 s the Association closes the rest. Won if Hunters sealed half |
| **Mana surge** | The director | Crystals fall over a district (`Map.districts`, else round a landmark) on its sidewalks: 2 every 3 s, up to 24 lying there, at the crowd's rank (sometimes one higher). They are the city's own crystals: pick them up as usual | After 150 s; what's left fades |
| **Red Gate alarm** | A Gate in the street turns red (the director can open one that will) | The Association calls every Hunter to it. Monsters force their way out every 14 s (2-4, up to 8) while the raid is sealed inside | The Gate opens again |
| **Hunter's patrol** | The director | The Association posts 4 checkpoints across the city; each Hunter walks them in order (their beam shows the next one), and something waits at the third. The first patrol a Hunter finishes each day (UTC) pays a bonus | After 4 minutes, or when everyone walking it is done |

**The world boss.** An original colossus of the kit's monsters, scaled to 30-60 studs:
Rimeheart the Frost Giant, Bastion the Rock Colossus, Old Cairn the Mountain That Walks, Cinderjaw
the Cinder Colossus, Ashmaw the Ember Wyrm, Hollowcoil the Wyrm Under the Street. Everyone in the
city gets the `"cine"` **worldBoss**; for its hold (4 s) it climbs out of the street and is
inert: it isn't among the city's monsters, so nothing touches it. Then its Health is set by who
is there (700 x each Hunter's rank blow, summed: a C-rank alone 35,000, a C and an E 44,800, an
S-rank 266,000) and grows for every Hunter who joins late (at the same share). Hunters hit it
through a stand-in at the street under it that carries its Humanoid, so every blow, move, curse,
burn, parry and kill credit works unchanged; a parry exposes it. Its blows are all marked on
the floor first (fx `telegraph`, drawn like a dungeon boss's): a **stomp** where you stand, a
**sweep** in front of it, a **quake** down a line, **falling rock**, a **shockwave** that leaves
the middle safe, and in the last phase a **cataclysm**. What one takes is a share of the Health
*of the Hunter it lands on* (a fifth to a third, a little more in later phases, before guard and
toughness), so an
E-rank crowd is never one-shot and an S-rank still feels it. At two thirds and one third it
**roars** (everyone near is staggered) and its **kin** come (its own family at the crowd's rank).

**Contribution and rewards.** Every blow on an event's monsters counts (20 blows of your own
rank's weight is a point, so an E-rank's effort counts as much as an S-rank's), and so does
being there, every civilian led out (2 points), every Gate sealed (3) and every crystal (0.5).
Everyone with half a point is paid when it ends, by their share of the average:
XP by the event's rank, money in the life by their own rank, mana shards, the record's counts
(`events`, `escorted`, `sealed`, `worldBosses`, `wbossTop`, and a world boss counts for the
bounty board's **Boss bounty**), all through `server/HunterLive/Progress` (`grant`). An event
the Association had to finish pays a third. The world boss's titles: **Colossus Breaker** (one
down), **Skyline Guardian** (ten), **Tip of the Spear** (the most damage on one); and **Answered
the Call**, **Always There**, **Safe Passage** (ten led out), **Stormbreaker** (ten sealed),
**On the Beat** (ten patrols).

**The events HUD** (`client/LiveEvents.luau`, fed by one line in `client/HunterLive.luau`): a card
per event on the right (its name and kind, a timer, the line under it, the objective, the waves or
Gates sealed, the people waiting to be led out, the boss's Health and phase, the **top damage**
list and the Association's bounty for a world boss, and **your part**), a banner when one starts,
what you earned when it's over, and a **beam** of light into the sky over its place with its name
and distance (one per open Gate in a storm; a green one over the nearest shelter while you're
leading someone there). The server sends `{ liveEvents }` every second to each Hunter in the city,
`{ liveEventEnd }` and `{ liveFx }` (crystals falling, a roar).

**The cutscenes** (`{ fx = "cine", kind, ... }` on `Remotes.HunterLive`, played by the
cinematics): **gateOpen** (`at, rank, red, title, sub`) to the Hunters within 250 studs who are in
the city (not in a Gate or a duel) whenever a Gate opens, breaks or turns red (one a Hunter every
6 s unless it's red or a break); **worldBoss** (`at, look, title, sub, rank, hold, scale`; the model carries `Boss` and `Kind`) to everyone in
the city when one rises (instead of eventStart); **eventStart** (`at, title, sub, rank, kind2` =
the event's id, `red`) to everyone in the city when any other event starts.

Admins can start one with the `hwEventStart { kind }` handler (`break`, `worldBoss`,
`gateStorm`, `crystalRain`, `redAlarm`, `patrol`); `hwEvents` lists what's running. When an event ends,
everything it made goes with it: its monsters, the boss and its stand-in, its crystals, the
escort prompts (the crystals its fallen monsters dropped stay as loot, and fade as usual).

## Monsters and bosses

The bestiary has **254 kinds of monster in 44 families**, E to S (`Hunter/Monsters.luau` builds
them, `Hunter/Bestiary.luau` describes them).
- **The families:**
  - goblins, kobolds, orcs, high orcs, ogres, trolls, giants and minotaurs
  - ice, forest and dark elves, and dwarves
  - lizardfolk and naga
  - ants, beetles, mantises, centipedes, scorpions and spiders
  - wolves, bears, boars, great cats, lycans and hounds
  - harpies, drakes and dragon-kin
  - golems, constructs, slimes and elementals
  - undead, demons and plants
  - sea monsters, centaurs, basilisks and vermin
  - four families built from parts alone: sporefolk (walking mushrooms), giant wasps, shellbacks
    (giant tortoises) and gremlins
- **Canon or original:** 79 kinds are canon types (goblins, orcs, giants, ice elves, naga, ants,
  wyverns, golems, demons...), with no canon individual among them. The other 175 are the game's
  own, and the codex says which is which.
- **Packs:** a Gate lets out one family as a pack, made of fighters, a support, a leader and weaker
  kin.

**How they move.** Each kind is built from parts with jointed limbs on one of 17 gaits: biped,
four-legged, crawler, spider, flyer, floating, serpent, blob, golem, stomp, centaur, six-legged,
slither, swim, orbit, hop, tentacled. `client/MonsterAnim.luau` animates them on each player's
machine:
- legs by speed, idle breathing, wingbeats, tails and coils
- eleven attack styles: swing, slam, claw, bite, lunge, shoot, cast, sting, whip, peck, horn (a horn thrust)
- wind-ups, flinches, and a fall when they die

**How they fight** (`server/HunterLive/MonsterAI.luau`):
- **Ten behaviours:**
  - melee and brutes
  - swarms that fan out around you
  - ranged kinds that keep their distance
  - casters and fliers
  - burrowers that come up under you
  - healers and summoners
  - leaders that hang back and drive the pack
- **47 special attacks:** arrows, javelins, firebolts, breath, quakes, meteors, novas, charges,
  leaps, dives, burrows, blinks, webs, war cries, heals, wards, shields, summons, splitting,
  enraging and more.
- **Dodging:** each special winds up where you can see it, so you can get out of the way.

**In a life,** the foes you meet in Gates come from the same families (52 foes). The codex has a
**Bestiary** page for each family.

The renders, by rank: `docs/images/bestiary_e.png` through `bestiary_s.png`
(`tools/vfx/monster_sheet.luau`).

![The S-rank bestiary](images/bestiary_s.png)

In a life, raids end in a **boss room** and Red Gates in a throne: **32 bosses**
(`Games/BitLeveling/Bosses.luau`, several a rank), with phases and their own moves, reached
through the Gate's halls (see "Getting into a Gate"), and friends on the server able to join. A
Red Gate's boss is a rank above the reading, so pull out if you must.

### A boss fight in a life, turn by turn

A raid's boss (and a duel, below) is fought by hand on one screen, `client/UI/FightView.luau`
(the rules: `Engine/FightTurns.luau`; the fight: `Engine/Battle.luau`'s turns mode, served by
`server/Battles.luau`):
- **What you see:** the boss on the 3D stage with its Gate badge, name and Health bar (its phases
  marked), your party's cards (you with Health and MP, then each ally), the last few lines of
  the fight and one line for this turn.
- **INCOMING:** what the boss does next, a turn ahead, and what helps: a heavy blow (guard it,
  or tap when it lands), a charge (a skill that breaks it, or a big hit, stops it), a blow on
  everyone (guard, or heal first), a plain attack.
- **Your moves:** ATTACK; SKILL (your class's skills, each with its MP cost and a short line);
  GUARD; POTION; ORDERS when you have a party (your call, all out, protect me, heal me); PULL OUT.
  Keys 1-9 on a keyboard, Space for taps, a pad moves between them, big buttons on a phone.
- **Quick moments** (never a lock: with nothing pressed, the normal result plays):
  - the **timing bar** on an attack or a skill: tap while the marker is in the bright zone for a
    stronger hit, dead centre for a critical;
  - the **brace ring** when a heavy blow lands on you: tap as it closes to cut the damage;
  - a **boss minigame** at each phase change of an end boss, two or three per family, picked to
    fit it (`FightTurns.GAMES`): WEAK POINT (tap the glowing spot before it moves), WEAPONS
    LOCKED (tap fast, or hold, to push its blade back), RUNE SEAL (watch the runes, repeat the
    order), POWER CRYSTALS (break the crystals feeding it). Won (by half the party or more): a
    big hit on it, and it staggers. Failed or timed out: it hits back, grows angrier, shields
    itself or mends a little;
  - the **finishing move** when it falls: three quick rings, then the camera pushes in on the
    stage with a flash (gentler with Reduced motion). For show: the fight is already won.
- **Fair:** the screen sends only your choice and what it measured (a number from 0 to 1, a
  game's hits or order); the server clamps it, so a tap never counts for more than a perfect
  one, and rolls everything itself.

| Family | Its moments, phase by phase |
|---|---|
| brute (orcs, goblins, kobolds) | weapons locked, weak point |
| giant (giants, trolls, ogres, colossi) | weapons locked, weak point, power crystals |
| beast (bears, wolves, great cats) | weak point, weapons locked |
| insect (ants, spiders, mantises) | power crystals, weak point |
| drake (dragons, wyverns, basilisks) | weak point, weapons locked, rune seal |
| undead (bone, wraiths, liches) | rune seal, power crystals |
| construct (golems, forges, clockwork) | weak point, rune seal, power crystals |
| caster (elves, shamans, witches) | rune seal, power crystals |
| aquatic (naga, krakens, crabs) | weak point, rune seal |
| demon | rune seal, weapons locked, power crystals |
| growth (treants, slimes, spores) | power crystals, weak point |

A boss's family comes from the words in its name (from their start: a giant is never an ant),
then the place it holds, then how it fights.

**Balance** (`tools/fight_balance.luau`, 40 fights a cell): a Hunter of the Gate's rank with
middling stats and average hands clears about as often as the old fight that played itself.
Its bosses hit a little harder or softer by rank in turns (`Battle.TURNS_RANK_POWER`, E..S:
1, 1, 0.9, 1.15, 0.75, 1) to keep it so (and `tests/raidmode_check` still holds for a fight
pushed through without taps):

| Clear % (even rank) | E | D | C | B | A | S |
|---|---|---|---|---|---|---|
| Normal world: the old fight | 100 | 100 | 80 | 62 | 95 | 22 |
| Normal world: in turns, average hands | 100 | 100 | 85 | 65 | 90 | 30 |
| Normal world: no taps at all | 98 | 98 | 60 | 35 | 62 | 8 |
| Normal world: every tap perfect | 100 | 100 | 92 | 95 | 100 | 72 |
| High-Danger: the old fight | 100 | 100 | 75 | 55 | 90 | 12 |
| High-Danger: in turns, average hands | 100 | 98 | 72 | 57 | 88 | 25 |

A strong Hunter (70% of the rank's caps) clears almost always either way; good hands are worth
it, and a Hunter who never taps still clears most low Gates.

**Duels** (`Engine/Pvp.luau`, `server/Duels.luau`) use the same screen and moves (no orders;
GIVE UP for PULL OUT): both sides choose, then the turn resolves at once on the server; the
timing taps are the player's own; INCOMING shows what you can see of the other side.

### Boss moments in walked fights

In a walked Gate, an end boss's phase change (and a world boss's) brings one **boss moment** for
everyone in the fight, 1 to 4 Hunters (`server/HunterLive/BossGames.luau`, from `Dungeon.luau`
and `WorldBoss.luau`), picked from the same family table:
- **WEAPONS LOCKED:** it locks blades and holds still; everyone attacks fast (or taps the PUSH
  plate on a phone) to fill the meter in 6 seconds. Won: it staggers for 4 s and takes more.
- **WEAK POINTS:** glowing points stand out round its body (a colossus's at a Hunter's reach
  round its feet) and light up one at a time: hit the lit one from its side before it moves on.
  One miss is allowed.
- **RUNE CIRCLE:** runes on the floor light up in an order while its shield goes up; step on
  them in the same order (anyone in the party can take the next one); a wrong rune starts again.
  Won: the shield breaks.
- **POWER CRYSTALS:** crystals rise round the room and mend it while any stands; break them all.
  Won: they burst on it.

More Hunters, a little more to do (more pushes, a round, a rune or a crystal more). Won: it
staggers and takes half again as much for 8 seconds. Lost: everyone in it loses a share of
Health, or it mends, or its blows grow; the fight goes on either way, and every moment ends by
its own time. The server counts it all: at most 12 pushes a second each, a blow only from the
point's side and within reach, a step only on the pad. The HUD shows a BOSS MOMENT plate under
the boss's bar (title, what to do, the meter or pips, the seconds left, the attack key on a
keyboard or pad).

### Unique bosses

**Every boss has a model of its own** (`Hunter/BossLooks.luau`). A boss still stands on a monster
kind (its moves, gait and size come from it), but it wears a look written for it, so no boss looks
like another boss, or like the pack it leads. That makes 208 bosses:
- 114 place bosses: each of the 53 places' bosses, at every rank it opens at
- 54 mid-bosses, each with a smaller look
- 22 classic bosses and the story's 12 Gate bosses
- 6 world bosses

**A look is data:** a short recipe of pieces, read from the boss's name and lore. Some examples:
- The Wind-Up Colossus: a wind-up key that turns in its back, tin plates, button eyes and a shako.
- The Last Train: a locomotive's front for a head, lamps, and plated cars with lit windows.
- Magister Vellcroft: books that circle him, and a wizard's hat.
- The Pearl Tyrant: a coral shell on its back, a pearl crown and pincers.

Each piece comes from a library of 49 builders, each with its own styles:
- On the head: crowns, horns, hats, helms, masks, crests, halos, eyes and beards.
- On the body: cores, plates, pauldrons, capes, banners, wings, spines and shards.
- In the hands: a signature weapon or something in the other hand.
- On the back: packs, wind-up keys, gears, pipes and shells.
- Around it: orbits that circle the body.

Every piece is sized to the body it sits on and drawn in the boss's own colours. Each shade of the
kind's body, accent and glow becomes the same shade of the boss's.

**Two bosses on the same kind still look different.** For example:
- The Old Wood and the Briar Queen are both treants. One has antlers, lanterns and a moss beard; the
  other has a thorn crown, roses and a briar cape.
- Foreman Skrit the mid-boss carries a ledger and spectacles. Skrit the story boss swings a crystal
  pick.

**Rank adds grandeur.** A place's boss is bigger and brighter at each higher rank:
- D: glowing eyes
- C: a light
- B: an aura
- A: the recipe's grand piece
- S: a flare of light round its head

Some pieces only appear from a given rank. Mid-bosses wear a smaller look.

**Part budgets:** 30 for a mid-boss, 48 for a boss and 60 for a world boss. The heaviest of each:
- place boss: the Seraph Engine at S, 44 of 48
- classic boss: the Hollow King, 37 of 48
- world boss: Cinderjaw, 39 of 60
- mid-boss: the Herald, 18 of 30

**Moving pieces:** what circles a boss, and wings of its own, hang on joints that
`client/MonsterAnim` turns.

**The mesh kit:** with the kit, a look's crowns, horns, pauldrons, cores and spines take the kit's
boss meshes, and `Monsters.bossDetail` leaves a dressed boss alone.

**Where looks are applied:** the Dungeon dresses each boss and mid-boss as it is stood up, and
`WorldBoss` dresses each world boss.

![Every place's boss at its top rank, 1 of 2](images/boss_looks_places_1.jpg)
![Every place's boss at its top rank, 2 of 2](images/boss_looks_places_2.jpg)
![Every mid-boss, 1 of 2](images/boss_looks_mids_1.jpg)
![Every mid-boss, 2 of 2](images/boss_looks_mids_2.jpg)
![Ten bosses: the kind they stand on, plain, then in their own look](images/boss_looks_before_after.jpg)

**No family of recolours.** The kinds within a family used to be one body in other colours. Now
each kind has features of its own. Some examples:
- Kobolds carry a sack, a candle, goggles or a rope.
- Mantises carry long steel blades or scythes, or have a reaper's hood or a ghostly body.
- Wolves have a ruff, a frost mane or trophies.
- Spiders are furry, many-eyed or carry a silk bundle.
- Beetles have a sun disc, armour plates, a nozzle or a second horn, each in its own proportions.
- Scorpions grow ridge spikes and big pincers, or a crest and twin stings.

`tools/vfx/family_audit.luau` compares every pair of kinds in a family by the pieces they're
made of and where those pieces sit:
- Before: 15 pairs were the same pieces in the same places (an overlap of 0.8 or more).
- Now: none are. The closest pair made of the same pieces is two hounds, at 0.57.

![Mantises, before and after](images/family_mantises_before_after.jpg)
![Scorpions, before and after](images/family_scorpions_before_after.jpg)
![Wolves, before and after](images/family_wolves_before_after.jpg)
![Spiders, before and after](images/family_spiders_before_after.jpg)
![Beetles, before and after](images/family_beetles_before_after.jpg)

`lune run tests/unique_models_check` checks all of this:
- every boss has a recipe
- no two bosses share a signature (kind, pieces and palette)
- no two bosses on the same kind share the same pieces
- each rank adds to a look
- every look stays within its budget at S
- every kind takes a look and keeps its joints
- MonsterAnim turns a look's moving pieces
- the Dungeon and WorldBoss hooks are in place
- the family audit is clean

## Bonds and your party

Everyone a life meets can be bonded with: incident survivors, raid teammates, guild colleagues,
Association staff, neighbours, the saga cast, and the game's roster of original Hunters
(`Engine/Party.luau`, `Games/BitLeveling/Interactions.luau`).

- **Who they are:** each person has a rank (or none), a class, two to four traits, likes,
  dislikes, a backstory, and a history with you.
  - **The roster:** its people bring their own (`Games/BitLeveling/Roster.luau`).
  - **The saga cast:** 24 people the stories bring in, written by hand.
  - **Everyone else:** their profile is generated, and comes out the same every time.
- **What you can do:** talk, train together, spar, share a meal, ask about their past (the
  backstory opens a line at a time as the bond grows), give a gift (they have likes and dislikes),
  raid together, ask them to join your party, or part ways.
- **Asking someone to join:** you see the odds and their reasons before you ask, and then they
  **accept or refuse** in their own words. What moves the odds:
  - your bond, your Charisma and your reputation
  - the rank gap: a strong Hunter won't follow a weak one; a weaker one may jump at it
  - their personality: the greedy want a fee, the cautious avoid dangerous lives, the honest refuse a rogue
  - how full your party already is
- **The party (up to four):** members help in Gate fights. A Tanker takes hits, a Healer cuts
  what you take, and the others add damage. All of it shows in the odds.
  - **Raids:** they go in with you and act in every exchange: strike, guard, heal.
  - **Risks:** they can be hurt or killed, more in Red Gates and Gates above their rank.
  - **Pay and loyalty:** they take a share. Loyalty rises with shared wins and gifts and falls
    with losses and unpaid shares.
  - **Leaving:** at low loyalty they leave, and a scheming one may betray you once.
  - **Over the years:** they age, improve, and sometimes leave for reasons of their own.
- **Where to find it:** **PARTY** on the life screen (and on the live city's dock) opens the
  party sheet, with R6 portraits, rank, class, loyalty and bond, the candidates and their odds.
  Tapping a person opens their profile. On a phone the members are a strip you swipe.

![The party sheet on desktop and phone, and a person's profile](images/ui_party.png)
- **Canon figures** can only be public figures in the news. They never join a party.

`lune run tests/party_check` checks it:
- odds rise with bond and fall with the rank gap
- people both accept and refuse
- members help in fights and act in boss rooms
- hurt, death, leaving and betrayal happen at sensible rates
- lives with parties save

## Sound

Every button clicks and every swing, spell, monster, Gate and street sounds like itself.
- **The recordings:** they're Roblox's own and ProSoundEffects' (Roblox's licensed partner), and
  the music is from Roblox's licensed libraries. `python3 tools/sfx/verify_ids.py` checks every id
  against the Creator Store: published, the right creator, nothing filed as gore.
- **The modules:**
  - `client/Sfx` is the mix and the volume setting.
  - `client/UiSounds` gives every button its click and hover tick.
  - `client/WorldSfx` places sounds in the 3D world: each weapon family's swing and hit, each
    element and spell shape, each monster family's growl, attack, hurt and death, Gates
    humming, opening, surging and breaking, sirens and crowds.
- **The rest:** [`SFX.md`](SFX.md) has the sources, the API and the full table of ids.

## Stories and endings

Beyond the Gate incidents and canon headlines, a life can fall into one of **15 story arcs**
(`Events/Saga_*.luau`, about 130 cards), each running over several years with branches and ways to
fail: founding your own guild (a rival guild, a guild war, a collapse); rising in the Association
(a crime ring that under-reads Gates; Surveillance Team or Branch Director); turning rogue (prison,
testimony, or on the run); the Healer's Oath; the Wall (a Tanker holding a line); four for people
without a rank (a reporter and a buried story, a shelter network, a crystal tycoon, a researcher's
early-warning box); surviving a Red Gate and then a second one; the Hollow Door (a double dungeon
of the game's own, not Cartenon); passing your weapon to a child who awakens.

On the **non-canon world line** (choose to keep the Gates when canon rewrites the world) more open
up, and every card says it's non-canon:
- **Five Monarch paths:** the power of a Monarch who died in canon (Rakan, Sillad, Querehsha,
  Legia, Tarnak) looks for a vessel. Take the crown, refuse it at the last moment, or be consumed.
  Ashborn, Antares, Baran and Yogumunt are never offered.
- **A reign:** taking a crown makes you that Monarch's class. You claim its 18 authorities over
  the years, use its moves in the live city, and live through the reign's own cards.
  [`MONARCHS.md`](MONARCHS.md) covers all of it.
- **Other paths:** becoming a National Level Hunter, lending your body to a Ruler, the
  Association's chair.

Every life ends in one of **83 fates** (`Games/BitLeveling/Fates.luau`, and the story's 36 in
`FatesStory.luau`: see "The story of a life" below), rarity 1 to 5. Seven of them are the ways a
reign can end.
- The death scene ends on the fate: its name in its rarity's colour, stars, a CANON or NON-CANON
  mark, and the epitaph.
- The life's record is titled with it, and your profile collects them. A new one pays 1 Mana,
  and rare ones make the server's news.
- The **ENDINGS** tab on the news board lists the ones you've found and a hint for each one you
  haven't.

## The story of a life (Story.luau)

An audit came first (`tools/story_audit`, 36 lives read from birth to the end). A life then was
139 cards with nothing joining them: no through-line, peak and legacy years of unrelated
vignettes, an ending decided by one choice (31 of 36 lives ended in one of four general fates),
no epilogue, and about thirty main-path cards of one flat line. So every life now has a story.

**The spine: one question.** Each life is dealt one of six questions at birth
(`Events/Spine_Cards.luau`). Each has two honest answers, and neither is the wrong one.

| Question | | The two answers (fates) |
|---|---|---|
| Courage | When it's time to step forward, do you? | Scared, and Went Anyway / Looked Before Every Leap |
| Loyalty | Who do you stand by when it costs you? | The One Who Stayed / A Road of Your Own |
| Worth | Are you enough without being the star? | The Best Tree in the Play / The Bigger Part |
| Truth | Will you tell the truth when a lie is easier? | The Soup Needed Salt / A Kind Word First |
| Home | Do you stay for your own, or go where you're needed? | Never Far from Home / Where the Need Was |
| A Promise | Do you keep your word after it stops being easy? | A Word You Could Build On / An Honest Maybe |

It is **asked** in childhood (8-11), **tested** at the awakening (a year after the licence) or
at not awakening (17-20: a life with no rank gets its own card and a real story), **pressed** in
mid-career (29-38) and **answered** late (57-63). Each stage names what this life chose at the
stages before it ("Long ago you held a smaller kid's hand and jumped together"). Three stages
answered the same way are a verdict and its fate; anything else is a mixed life, and says so.

**Five acts by age**, each with its own arcs. The director (`pack.story.year`) deals a life
**one arc an act** that fits who the life has become (a Hunter, someone who never awakened, a
world with no Gates), leaning away from arcs this player met in recent lives. At most two run
at once.

| Act | Ages | Arcs (cards; who; endings) |
|---|---|---|
| Childhood | 0-12 | **Granny Oh's Stall** (7; a dumpling cart and its secret; 3), **The Rooftop Club** (6; four kids and a biscuit tin; 3), **The Dog Under the Stairs** (6; 2), **The Yellow Bike** (6; 2), **The Vacant Lot** (6; 3) |
| The Awakening Years | 13-21 | **The Other One** (7; a rival who ends as a brother or sister-in-arms, a lasting enemy, or someone you respect), **Letters to Sol** (6; 3), **The One Who Woke** (7; no rank: your sibling awakens and you don't; 4), **The Closed Gate** (6; a Gate took someone, and the search for answers; 4), **The Last Raid** (7; Hunter: a mentor's last raid; 4), **The Wet Socks** (6; 3), **Notes in the Margin** (6; 3) |
| The Climb | 22-35 | **Five on One Licence** (7; Hunter: a small guild's rise, and the offer to sell it; 5), **The Only Hunter in Town** (7; Hunter: a town you protect; 4), **Ward Nine** (6; no rank: a nurse on the Gate ward; 3), **Ironmonger's Row** (6; no rank: a smith; 4), **Counter Seven** (6; no rank: an Association clerk and a stamp; 4), **The Local Page** (6; no rank: a reporter; 3), **Room 3-B** (6; no rank: a teacher; 3) |
| The Peak | 36-55 | **The Call List** (6; Hunter: a top rank's burden, carried alone or shared; 4), **The Signature** (6; Hunter: who you vouch for; 4), **The Flat Next Door** (6; 2), **The Pigeons** (6; 2) |
| The Legacy | 56 on | **The Kid on the Wall** (6; 2), **Everyone Who's Left** (6; 2) |

That is **25 arcs, 156 cards** (`Events/Arc_Childhood`, `Arc_Early`, `Arc_Awakening`, `Arc_Climb`,
`Arc_Peak`, built with `Events/Arc_Kit.luau`). Every arc branches on what you choose and ends
more than one way, and every arc's later cards name the earlier choice (a callback token that
only reads flags the same arc set). Arcs with no Gates in their words play in every world,
including canon's rewritten one; arcs that need the Gates say (non-canon) after Gate Year 12.
No arc uses a canon person, guild or event.

**Endings that are earned.** 36 story fates (`FatesStory.luau`) join the 47: 12 for the spine's
answers and 24 for the arcs' strong endings (Rivals for Life, The Kettle Five, Haetgol's Hunter,
Ward Nine, The Stamp Not Given, Half the List, A Thousand Dinners...). Each one's hint in the
ENDINGS tab says how it is reached. The general fates (a quiet life, the world rewritten, the
other line) now rank below a story a life actually finished. A life is shown one fate, and the
other fates it earned are counted in the collection too (`pack.story.alsoEarned`).

**The epilogue.** The death screen's record now ends with what the life was about: its question
and what it chose at each stage, how each of its arcs ended, the people it grew close to and
the ones it lost (`pack.story.epilogue`, shown by `Engine/Report`).

**The main path, rewritten.** The audit lists the 150 cards most lives see. 31 of the weakest
were rewritten: 20 of the game's own (`Adult`, `Life`, `Act_Family`) and 11 shared base cards,
which keep their general words for other games and get BitLeveling's in `Rewrites.luau`.

**Hooks (small).** `Engine/Sim`'s year calls `pack.story.year`; `Sim:kill` calls
`pack.story.atDeath` before the fate is read; `Engine/Report`'s death record calls
`pack.story.epilogue`. Nothing else in the engine changed.

Measured over 36 played lives (`tools/story_audit`, a casual player at the keys; before -> after):

| | Before | After |
|---|---|---|
| Lives with a question asked | 0 | 36 of 36 |
| Lives whose question was tested / pressed / answered | 0 | 36 / 31 / 26 |
| Lives that opened an arc in childhood / the awakening years / the climb / the peak / the legacy | 0 | 36 / 36 / 33 / 30 / 26 |
| Arcs finished in a life | 0 | 4.2 on average |
| Lives ending in a story fate | 0 | 24 of 36 (21 different fates in all; 6 before) |
| Lives ending in one of the four general fates (the world rewritten, the other line, a Dungeon Break, a life) | 31 of 36 | 5 of 36 |
| Lives with an epilogue | 0 | 36 of 36 |

`tests/arcs_check` plays every arc down every choice (it must start, branch and reach each of
its endings), checks that every callback names a flag its own arc sets, and plays whole lives
to see the spine asked, tested, pressed and answered. `tests/fates_check` reaches all 83 fates.

## The Hunter's Chapters

A campaign for your own Hunter, from the probation raid every new licence starts with to an
S-rank Gate (`Events/Chapter_*.luau`, built by `Events/Chapter_Kit.luau`): twelve chapters, two
to a Gate rank, with a mystery of the game's own running through them. In the second year of
the Gates, the Wren Team, seven Hunters of the small Kestrel Guild, went into a C-rank Gate.
An hour later it closed, so its boss was dead, but nobody came out. Years on, a rookie finds a
brass pin under a goblin's hoard, and then a bird and seven marks scratched into a kobold seam.

| # | Rank | Chapter | Its Gate | Boss |
|---|---|---|---|---|
| 1 | E | The Probation Gate: the instructor at the mouth, a partner for the halls, a brass pin | cavern | Brassjaw |
| 2 | E | Seven Marks: a kobold seam under a car park, a spear prodigy who doesn't wait | mine | Foreman Skrit |
| 3 | D | The Silk Rooms: four porters in a web, a letter that shouldn't be dry, Kestrel's offer | nest | The Silk Widow |
| 4 | D | Still Walking: a bell under a night market, words cut into a wall, the truth about a wrist | crypt | The Bell-Warden |
| 5 | C | The Red Palisade: your rival pinned in the second yard, a map drawn on hide | fort | Gral Red-Palisade |
| 6 | C | The Quiet Wood: an elf who remembers seven walkers (talk first, if you practised) | grove | Ilvaren |
| 7 | B | The Frozen Camp: seven sleeping bags round a dead stove, the team's notebook | ice | The White Sow |
| 8 | B | Accounts: the guild master asks you to stop; dwarves who sold the seven a key | forge | Hrodmar Ashbeard |
| 9 | A | The Sunken Stair: Jiwon's sword, and a door that only opens from the other side | ruin | Sivhra |
| 10 | A | The Ember Steward: the Warden's own steward asks to talk | lair | Vathrek |
| 11 | S | The Outer Door: an S-rank Gate where the team went in, and a knock behind it | snowfield | Hrimgar |
| 12 | S | The Long Hall: everything the closing Gates leave behind, and a cage of keys | throne | The Warden |

- **Who plays how far.** Rank is fixed at awakening (canon), and the Association never sends a
  Hunter more than one rank above their licence, so a Hunter plays every chapter up to one rank
  above their own: an E-rank four, a D six, a C eight, a B ten, an A or an S all twelve. Where a
  rank stops, a coda (`Chapter_Coda.luau`) brings the news of how it ended, years later.
- **When.** Chapter 1 comes to a licensed Hunter of 17 or more in a Korean city (Kestrel is a
  Korean guild), from Gate Year 3; each chapter after comes by itself a year or two after the
  one before, at its rank and an age. On canon's line they run in Gate Years 3 to 11 (12 is the
  war); on the kept world line from Gate Year 13, every card a twin that says (non-canon).
  Nothing comes in the rewritten world but one card, the Wren Club.
- **A chapter** is a setup (who asks, why this Gate matters, and how you go about it), the raid
  card, and what came of it: won, lost, pulled out, or there another way (the collection team,
  the door, the stair). The raid's GO IN walks the chapter's own Gate (`StoryDungeons.luau`, in
  the pack as `storyDungeons`; `server/HunterLive/Dungeon.luau` reads it): its place, its
  rooms and their monsters, its boss, and what's said in there, a line at a time: your party by
  name, the chapter's people, and the bosses that would talk (the crypt's warden, the orc, the
  elf, the dwarf, the naga, the steward, the giant, the Warden; beasts only make their noises).
  Each boss is in `Bosses.luau` (and `BossScenes.luau`) for the fight without the live city.
- **The people** are all original, in `Interactions.luau`'s cast (`npc_sg_hc_*`): anyone you can
  bond with and ask into your party. Doyeon Maeng, the probation instructor, was the Wren Team's
  eighth and stayed outside that day; Ujin Seong is a rookie Tanker from your probation raid;
  Taeri Dokgo, the spear prodigy, is your rival; Areum and Hyeongjun Seonu run the Kestrel
  Guild; Jiwon Seonu led the Wren Team. Your own mother and father come in when the life has them.
- **What carries.** Signing with Kestrel makes you a Guild Hunter. The pin kept or given, Taeri
  got out or the warchief taken, the elf's greeting practised, the lodestone worn or given away,
  the promise to the guild master kept or not: each opens or closes choices later, to the last card.
- The Archive gets an entry a chapter (`LoreExtra.luau`, `lx_hc_*`).

## The Hunter's Journey

A quest log for a whole life, and a legacy that carries across lives, so there is always a next
goal: the Journal (`Games/BitLeveling/Journey.luau`, quests in `JourneyQuests.luau`), the
Legacy (`Legacy.luau`), the collection book (`Collection.luau`), the national crises
(`Events/Journey_Crisis.luau`) and two screens (`client/UI/Journal.luau`,
`client/UI/LegacyBook.luau`). Everything in it is the game's own. Canon events stay in the news,
and no canon person or guild is a party member, rival or boss here.

### The Journal

**187 quests: 66 main and 121 side**, in 24 arcs and 8 bands (where a quest sits in the life):

| | Youth | E | D | C | B | A | S | Twilight |
|---|---|---|---|---|---|---|---|---|
| Main | 9 | 9 | 8 | 11 | 7 | 9 | 7 | 6 |
| Side | 0 | 11 | 36 | 27 | 27 | 15 | 5 | 0 |

Youth runs from the first page at four to the measuring room; Twilight is teaching the young,
hanging up the blade and raising the house banner. In between, a quest's band is the Gate rank
it asks for.

- **Main arcs:** Growing Up, The Licence, Gate Trials (three a rank: First Light, Proven,
  Mastery), The Second Measure (re-awakening), Guild Ranks, A Name of Your Own (national fame),
  National Crises, Without a Licence (for a life that never awakens) and Twilight.
- **Side arcs:** Your Class (three quests a class), Gate Lore (two a Gate theme), People,
  Places, The Archive, Arms and Spoils, Strange Gates, Boss Rooms, Rivals and Auctions, The
  Forge, Fortune, The Live City, The Hunter's Chapters, Training and The Deep Atlas (clear 3, 8,
  15, 25 and 40 of the dungeon kinds in `DungeonTypes.luau`).
- **How a quest runs.** It is locked until its `open` holds (age, Gate rank, licence, class,
  guild, an earlier quest, a flag, a Gate Year), then active (the Journal shows its goals'
  progress), then ready (a line in the feed, and CLAIM lights up), then claimed. A ready quest
  nobody claims is claimed for you two years later (its first choice), and at death. A quest
  with a closing age lapses if it isn't done by then.
- **What it reads:** the life (age, rank, stats, money, bonds, codex, gear, Forge materials,
  flags), every Gate it lived through (Engine/HunterWorld's history: the counters keep counting
  past the history's cap), its guild, the boss fights (a clean clear is one won with no potion
  drunk) and the live city's records: what the server's records grew by since this life began
  (`server/HunterJourney.luau`). A Gate walked in the live city adds its dungeon kind; a Hunter
  carried through a group Gate doesn't get it.
- **Trials count harder Gates too:** a D-rank's E-rank trial takes clears of E-rank Gates or
  above, so a Hunter isn't stuck waiting for Gates below their rank.

### Rewards

They grow with the life: youth and E-rank give a stat point, some won, an Archive page, a title;
the middle ranks give choices; A and S give the showpieces. Each kind of reward, how many times
it is given (by quests, crises, the book's milestones and the records) and how many different
ones there are:

| Reward | Times given | Different |
|---|---|---|
| Titles (worn on the Journal) | 65 | 64 |
| Money (million won) | 64 | |
| Stats | 56 | |
| House renown | 55 | |
| Forge materials (crystals, cores) | 32 | |
| Relics (each is a trait with an effect) | 34 | 32 |
| Starting perks for later lives | 27 | 13 |
| Guild favour (by theme: 26, the guild: 7) | 33 | |
| Wearables | 20 | 18 |
| Legendary arms | 17 | 20 |
| Archive pages | 9 | |
| A choice of rewards | 3 | |

- **Legendary arms** are never in an ordinary loot roll (`Hunter/Weapons.luau`, the `jr_*`
  uniques): a quest, a crisis bonus, a choice, or an heirloom. A class's arm (`"@class"`) goes to
  whatever class the life has.
- **Wearables** are given by id. The 18 `jr_*` ids are in the wearables catalog
  (`Hunter/Wearables.luau`, `Wearables.JOURNAL`; "Builds and wearables" above), so claiming one
  gives the real piece: worn if its slot is free, else in the wardrobe. They are modest for
  their quest's band: the band's grade (the twilight keepsakes D, so anyone can wear them), Rare
  or Epic, never Legendary. An id the catalog didn't hold would show SOON and "(catalog
  pending)"; none does now (`tests/journey_check` lists 0 pending).

### The national crises

Six of the game's own Gate disasters, one a Gate Year from Year 4, each after the one before: the
Seven-Bridge Freeze, the Iron Tide and the Tidewall Flood (A-rank, for B-rank Hunters and up),
then the Lamplight Siege, the Glasswood Bloom and the Hollow Court (S-rank, for A-rank and up).
Each is a Journal quest with its own call card, its own boss, an Archive page, a relic, and a
legendary arm as the bonus for winning the boss room. Answering at all is enough for the quest.
Staying out brings a second call two years later; staying out of that too lets the crisis pass,
and the quest lapses. The player is one of the many Hunters who answered, never the one who
changed canon.

### The legacy

Kept in the profile (`data.legacy`), across every life.

- **Houses.** A house is a surname. Each life earns its house renown: the Journal's houseRep, its
  peak rank (0 to 40), a point for every three quests, a point for every fifteen years, and the
  Hunter Records. Keeping one surname builds one house; rolling another starts a new one.
- **Tiers** open the next life's starting options:

| Tier | Renown | Opens |
|---|---|---|
| Unknown | 0 | nothing yet |
| Noted | 30 | one starting perk |
| Respected | 90 | choose the birthplace (a district) |
| Renowned | 200 | an heirloom from the vault, handed down on licence day |
| Storied | 400 | a second perk |
| Legendary | 800 | a third perk, and the house banner from birth |

- **Heirlooms.** Every legendary arm a life holds when it ends goes into its house's vault (the
  best stars of each, 20 at most).
- **Perks** (13) are unlocked by quests, records and the book, for every later life: stats at
  birth, savings, a relic, Forge crystals, an Archive page. The player picks which to take, up to
  the tier's number.
- **Hunter Records** (30): achievements across lives (lives finished, ranks reached, re-measured,
  quests done, crises answered, a billion won, three houses, a clean S-rank clear...), each paying
  renown and some a perk.

### The collection book

554 entries across every life, in ten sections: legendary arms 20, weapon families 90, wearables
18, relics 32, kinds of Gate 17 (the 13 themes, and Red, Double, Break and City), dungeon kinds
55, bosses 214, fates 47, titles 55 and crises 6. Each section pays at 25, 50, 75 and 100 percent,
once: renown, perks, the house banner, and at 100 percent a title of its own. No one life can
fill it.

### The screens

- **JOURNAL** opens from the life screen (a pill on the year strip, or the quick bar on a phone),
  with the number ready to claim. Tabs MAIN, SIDE and LEGACY; arc filters; quests grouped ready,
  in progress, coming up, done and lapsed. A card shows its band, arc, goals as bars, the reward
  chips and the item it gives, and why a coming quest is locked. Claiming plays the claim moment:
  the item, the reward chips and a CLAIMED stamp.
- **LEGACY** (on the title menu, and from the Journal): the house and its tiers, the perks to
  take, the heirloom vault, the birthplace, the collection book by section, the Hunter Records,
  and every house the player has raised.
- Both open on the party layer, so the year keys stay quiet while they're open
  (`actions.overlayOpen`). Their buttons use Motion.
- Handlers (`server/HunterJourney.luau`): `jnOpen`, `jnSeen`, `jnClaim` (a quest, and its choice),
  `lgOpen`, `lgChoose` (perks, heirloom, birthplace).
- UI states: `journal`, `journal-claim`, `journal-side`, `journal-legacy`, `legacy-book`,
  `legacy-collection`, `legacy-section`, `legacy-records`.

### Pacing

`tests/journey_check` lives whole lives headless (Hunters awaken by the card at 16, register, and
go into Gates from 19, resting between). Two lives a Hunter route, six ordinary:

| Route | Quests a life (main / side) | Longest dry spell |
|---|---|---|
| Ordinary (most never awaken) | 24 (12 / 11) | 9 years |
| E-rank Hunter | 39 (16 / 23) | 8 years |
| D-rank Hunter | 27 (15 / 12) | 8 years |
| C-rank Hunter | 78 (26 / 52) | 8 years |
| B-rank Hunter | 81 (32 / 49) | 9 years |
| A-rank Hunter | 60 (30 / 30) | 8 years |
| S-rank Hunter | 86 (42 / 44) | 8 years |

A long Hunter life finishes 60 to 90 quests and still leaves 100 for the next lives, the other
classes, the other houses and the crises it was too young or too low for.

## People, their stories and the world's events

A life is not the same cards twice (`Games/BitLeveling/Roster.luau`, `Events/Npc_*.luau`,
`Events/World_*.luau`, `LoreExtra.luau`).

- **213 original people** in the roster (128 in `Roster.luau`, 85 more in `Roster2.luau` from
  `RosterNew_A/B/C.luau`): Hunters of every rank and class, guild members, Association staff,
  healers, collection crews, reporters, shopkeepers, researchers, retired and rogue Hunters, late
  awakeners. The 85 new ones widen the cast: 55 who never awakened (teachers, shopkeepers,
  reporters, doctors, smiths, drivers, Association clerks, family friends), 10 children and
  classmates, 12 elders, rivals and comic relief, and 24 from abroad (each keeps a home district
  and carries an `abroad` tag such as `lagos`, `dublin` or `hanoi` for a city list to map). Each
  new person also has a **want** and a **flaw**. Each has a voice of their own (their own lines for greeting,
  accepting, refusing, fighting, being hurt, parting and gifts), likes and dislikes, and four or
  five lines of backstory that open as the bond grows. None is a canon character.
- **Meeting them:** every one has a card that brings them in where a life would really meet them:
  the day after an incident you both came through, a raid, a guild, the Association, school,
  work, the street you live on, a saga. Anyone you meet can be bonded with and asked into your
  party.
- **77 personal stories** (45, and 32 for the new people in `Events/Npc_Story_New_A/B/C.luau`):
  four or five beats each over the years, branching on what you choose and on how close you
  are. In the 32 new ones the last beat **remembers**: one of its choices is only there because
  of something you chose earlier in that story, and says so. A story starts once you've met its person, however you met them.
  Getting close or falling out in the story moves the real bond, and the bond moves the story.
- **The people around you** (`Events/Ambient_People.luau`): twelve small recurring people who
  are not on the roster: three classmates (Bada who borrows everything, Chorong the class
  monitor, Ujin who is picked last), three co-workers (Mansik and the microwave, Ahyoung the new
  starter, Pilho and his "quick word"), three neighbours (Mrs. Sookja's broom, Garam's recorder,
  Dokyun the delivery rider) and three guildmates (Sebin who names the bags, Hyobin who makes
  everyone stretch, Noeul the tank who fears spiders). Each has three moments years apart, and
  the third remembers what you chose in the first.
- **232 world and life events:** most come once in a life, and 31 have variants so they read
  differently from one life to the next.
  - Many are tied to what the life has been through: chains that leave a mark and come back years
    later, echoes of your class, postcards from people who went abroad.
  - 32 are ordinary life after the canon ending, for lives that let the world be rewritten.
- **52 more Archive entries:** world history, the Association's departments, guild economics and
  raid rights, Gate science as the public knows it, Hunter culture and law, the world abroad,
  ordinary life. Each is marked canon or the game's own.

In 60 simulated lives, a life met five roster people on average and repeated 7% of its cards. Two
lives shared 14% of their cards.

### Every life new (Variety.luau)

Each life is dealt its own start and its own world (`Games/BitLeveling/Variety.luau`,
`VarietyData.luau`, `Events/Var_*.luau`):

- **A beginning:** one of 30 (the bakery, the twelfth floor, the laundromat, the night bus, the
  allotment...), two cards by age 7. Some only come in certain cities or after the Gates.
- **Moments:** an inciting moment (16), a teen moment (14), a first moment (10), early cards (24),
  each at a dealt age; many echo years later.
- **Three world twists** (25 in six slots, one per slot): Gate storm years, quiet years, Red
  Gate season, hidden rooms; a booming or calm city, a new train line; a guild feud, a guild
  rising or falling, Guild Sports Day; an Association reform, the Hunter Festival, the Gate
  Museum, Hunter TV, power cuts; a mana-stone boom, an awakening wave, few awakenings, blue mana
  lamps; snowy winters, hot summers, rainy years. They change the Gate odds, the awakening rate,
  the news around canon and the guilds' pull. Canon headlines stay where they are.
- **The cast:** three made people (of a friend, a rival, a mentor and a neighbour) with a name, a look,
  traits and a goal with a small arc, plus which roster people are this life's mentor, rival and
  friend (leaning toward people with a story of their own). 3 in 10 of the roster people
  without a story don't appear in a life at all; people with a story always do, and once you
  meet one, their story comes up twice as often (less often if you had it lately).
- **Sagas:** some saga openers are closed this life and some are likelier.
- **Retellings:** 35 everyday activity scenes have two to four other tellings; one met in
  the last 3 lives is rare.
- **Where and who:** a birth city the player wasn't born in lately (unless the player or the
  house picks one), and a rolled family that isn't the last life's.

The birth reveal shows the BEGINNING and THIS WORLD in short lines.

Across lives the profile (`legacy.novelty`) keeps the last 3 lives as short codes: up to 200 cards
and 24 people each, the deals, the sagas, the era and year, plus a small bloom of every card seen.
It stays under 4 KB. The next life leans away from what was seen and towards what wasn't. Chapter
beats, canon cards, always-cards and Gate cards are never weighted.

## The look

BitLeveling has its own look on every screen: deep navy panels, mana-blue strokes, rank colours
(E grey, D green, C blue, B violet, A orange, S red and gold) and rounded cards. The kit's other
games keep theirs: the style is switched on by `theme = { style = "hunter" }` in `Spec.luau`
(`client/UI/Theme.luau`, `client/UI/HunterUi.luau`).

- **Boss battles:** a boss frame with a Health bar split into tenths and a mark at each phase, a
  telegraph card for the incoming move, your party labelled ALLY with class and rank badges, and
  moves as cards with their damage and odds.
- **Incidents:** Gate cards carry the Gate's rank badge. Breaks, Red Gates and Double Dungeons
  get warning tape.
- **The death scene** ends on the life's fate.
- **Simple screens** (for younger players too): icons first, then one to three words; one big
  action per screen; the rest behind a tap. Main text is 14 px or more on a phone, every button
  at least 44 px, no "..." cut-offs, no double spaces.
  - **Life screen:** the header is face, name, age and money. Tabs are an icon with a word. Each
    story card is its title and chips; its words open on a tap. A year's news, Gate alerts,
    someone you met and a Journal goal are chips (NEWS 2, 3 ALERTS, MET AOI, GOAL DONE). Stats
    are icon, short name and number. DO and LIFE carry icons; +1 YEAR is the big one.
  - **Event card:** the title, one short line and the picture. Each choice is a big icon, its
    words and one result chip, with the odds as a meter. Only fights show what winning (a tick)
    and losing (a cross) bring.
  - **Death:** the ending, its stars, your rank badge, your age, the cause and up to three short
    moments. The rest is under READ. BEGIN A NEW LIFE is the big button.
  - **Birth:** each card is its word and its answer (BORN INTO, CITY, PART OF THE CITY,
    TALENT), with nothing under it but the talent's tier.
  - **Life creator** (`client/UI/QuickStart.luau`): five numbered steps that fit a phone: LOOK
    (body, skin, hair, eyes, mark), CLOTHES, GEAR, WHEN and CLASS. Clothes are picked a piece at
    a time (a top, bottoms and shoes, each with a colour row), never a whole outfit in one tap.
    The pieces are `Games/BitLeveling/Clothes.luau`. `Engine/Avatar` puts them together
    (`Avatar.pieces`) and `Engine/Validate` checks them. People in the world still wear the
    pack's outfits.
  - **DO tab** (`client/UI/DoTab.luau`): one section per heading (School, Training, Hunter
    Life, Guild, Work, Friends & Helping, Family & Home, Hobbies, Out & About, Health), only
    the ones with something in them. Each section has the heading's icon, a count of what you
    can still do there and a fold, and the first one starts open. Each entry has its own icon
    (an activity's `icon` when `Emblem` draws it, else its `emblem`), with NEW on what came in
    this year, then the rest of what you can do. A phone shows one entry a row and four before
    "Show all".
  - **Top bar:** the quick bar (JOURNAL, ALERTS, STORE, MOD) starts right of Roblox's own
    buttons in the top-left corner. On a phone each pill is an icon (a book, a bell, a bag, a
    lock) and a count, with its name as a tip.
  - `lune run tools/ui/screens -- --png --states creator-clothes` draws the clothes step.
- **On a computer** the same screens use the wide screen and the keys:
  - **Layout:** the life screen is three panes (you, the story, the tabs). The life creator is
    the figure beside the steps. Birth puts its cards two by two. The menu's NEW LIFE page is
    only as tall as what is on it, its top level with the tiles.
  - **Keys** (`client/UI/Keys.luau`, shown only with a keyboard and a pointer): SPACE is
    +1 YEAR. 1, 2, 3... take an event card's choices, with the number on each choice's icon.
    BACKSPACE closes the sheet on top, then the drawer (as a pad's B does), with a BKSP cap
    beside the sheet's X (never while typing). Esc is left to Roblox's own menu, which a game
    can't stop opening; the progress screen closes with J or Backspace.
  - **Hover and press:** every button lifts on hover and gives under a press (`UI/Motion`).
    This covers the menu's tiles and pages, the creator's steps, the DO entries and the story
    cards. Sheets slide up, cards and toasts pop, and a DO section's entries fade in as it
    opens. Under Reduced motion all of this lands at once.
  - **Depth:** a Hunter panel is lit from above with a faint inner edge inside its mana outline
    (`Kit.inner`).
- **Phone and desktop:** `lune run tools/ui/screens -- --png` draws every screen at both sizes,
  and `docs/images/ui_*.png` are before-and-after pairs. On a phone the title menu is one
  column, and the party sheet, a person's profile, the character creator and the market stack
  what they put side by side on a desktop.
- **The Family Name spin** (SPINS on the menu): five tiers of family names with the odds shown,
  from Common to Storied. The rarer ones carry a small trait, a name within ten rolls is always
  an Old House or better, and rolls are earned by playing. Your name goes on every new life.
- **Buttons** (`client/UI/Motion.luau`, one module for all of them, on one shared clock):
  - every button lifts and brightens under the pointer, sinks when pressed with a ripple from
    where it was pressed, and lifts with a gamepad's or a key's focus (a ring is drawn round it)
  - a disabled one says no; one whose answer takes a while spins and drops further presses, so
    nothing is sent twice
  - sounds by kind: confirm, back, danger
  - a card's choices come in one after another, their odds and threat bars fill, GO IN glows in
    the threat's colour, and the choice you take stays lit while the others step back
  - the dock's light slides to the tab you pick, and its tabs and the top pills pulse with
    something new
  - sheets, prompts, toasts and banners open and close with a quick scale and fade
- **The year button** (`client/UI/Hud.luau`) breathes when idle and glows warm with DECIDE when
  a card waits (DECIDE puts the card back up). Resting the pointer on it says what's next
  ("Age 25 next · 2 alerts").
  - **Tap** for a year. **Hold** and a fill runs past 2 to 5 years. Let go and the years pass
    one at a time, each a real +1 YEAR, and the run stops the moment a card (or a fight, a
    sheet, a scene) needs you. Tap to stop it sooner.
  - **Keys:** Space, Enter (when no button is selected) or a pad's X, from the life screen and
    never while typing. Held, they hold. Esc lets go.
  - **A year passing:** the age and the year roll like an odometer, a light sweeps the life
    column and the report comes in line by line. Eighteen, every new decade and a rank-up get a
    banner.
- **Reduced motion** (Settings → Motion): no idle loops, ripples, sweeps, rolls or shakes, and
  changes land at once. Lite effects shorten everything.
- **Films:** `lune run tools/ui/frames -- --device pc --seq age-tap,age-hold,card,dock` records
  an interaction frame by frame. `node tools/ui/render_frames.js <dir>` draws the frames and
  `python3 tools/ui/frames_gif.py <dir> <out.gif>` makes the GIF.

![A boss battle, before and after](images/ui_battle_turn.png)

## R6 character customization

`R6 LOOK` on the dock opens the creator (`client/UI/R6Creator.luau`). **No presets:** clothes
are picked a piece at a time (top, bottom, shoes, gloves, outerwear, armour pieces, hair,
accessories, each with its colours). Nothing puts a whole outfit or a class's gear set on in one
click; the presets stay in `Looks` only as where NPC looks start.
- **The stage:** a large lit stage with a curved backdrop and a dais whose ring glows in your trim
  colour. Drag to orbit, scroll or pinch to zoom, BODY / FACE / BACK, a slow turntable.
  - **RANK E D C B A S:** preview any rank's presence (a ring of light and motes in your class's
    colour, more of them the higher the rank). The clothes don't change.
  - **STANCE:** the weapon in hand, held in its fighting stance (`client/PlayerAnim`).
- **Bottom bar:** UNDO, RANDOM (a new face and a simple mix of clothes: a `Wardrobe` basic for
  your class, or a civilian's before you awaken), SAVE, CLOSE.
- **A new character** starts in a random `Wardrobe.basicFor(class or "civilian")` mix
  (`server/HunterLive` firstLook). An old save whose look wore "my class's gear at my rank" is
  dressed in that set's pieces when it loads, and can change them one by one.
- **The life creator** (`client/UI/QuickStart.luau`) has no premade characters and no whole
  outfits in the Hunter style either: its LOOKS and CLOTHES tabs are off, and it opens on BODY.

![The creator on a desktop (the offline UI renderer's stage)](images/ui_r6_creator_pc.jpg)
![The creator on a phone](images/ui_r6_creator_phone.jpg)

The tabs (`Looks.TABS`):

- **Body & Face** (the creator opens here; `Looks.TABS`' Presets tab isn't offered): 12 skin tones, **5 builds** (slim, regular, athletic, broad, heavy: with the
  kit each has its own torso, and broad and heavy thicker arms), **10 expressions**, 8 eye
  colours, eye glow, 6 brows, 15 scars and marks, 30 face and neck extras.
  - **The head** is the classic round Roblox head, and R6 has no hands, noses or ears. The face
    is drawn in the game's own anime style: big eyes in the eye colour with a pupil, two
    highlights, lashes and an upper lid line; thin brows; a small mouth for each expression.
    Weapons are held at the bottom of the arm, where Roblox holds a tool.
- **Hair:** **24 sculpted haircuts** (wolf cut, undercut, pompadour, curtain bangs, long straight
  and wavy, sharp bob, pixie, hero spikes, messy, buzz, mohawk, high and low ponytails, twin
  buns, a long braid, hime, afro, locs, top knot, slicked back, twin tails, side-swept, shaggy;
  they never fail to load), 47 Roblox hairs, 14 dyes, **48 headwear pieces**.
- **Outfit:** **67 tops** (new: long coats with a skirt to the knee or the shin, robes with a
  train), 24 bottoms, **16 shoes**, **16 gloves**, 34 colours for each piece and a trim colour.
- **Gear by Class:** single pieces only: **57 armours** (the 21 old ones and the 36 tier
  recipes), **37 back items**, the weapon, the **rank presence** and the aura. (The gear tier and
  the grid of whole sets are gone.)
- **Colours:** every colour on one page.
- **Accessories:** **167** pieces in **eight slots** (below), up to **six at once**: chips for
  each slot (how many are on, of how many it holds), every class's pieces or one class's, each
  card with its grade, its colours and what it does in a life. Picking a head, face or ear piece
  turns the stage to the face.

![The Accessories tab: worn, slots, made for, the slot's pieces](images/ui_r6_creator_accessories_pc.jpg)
![The Accessories tab on a phone](images/ui_r6_creator_accessories_phone.jpg)

**What a Hunter wears (`Hunter/Accessories`).** Every accessory has a stable id (`acc_<slug>`:
saves, a life's charm and the items that carry its stats point at it), a class ("any" for the
general set), a grade E..S, a **slot** and a **spot** on the body:

| Slot (`Accessories.SLOTS`) | At once | Pieces |
|---|---|---|
| `head` | 1 | circlets, diadems, hairpins, laurels, a halo |
| `face` | 1 | masks, eye masks, goggles, visors, glasses, veils |
| `neck` | 2 | pendants, amulets, chains, torcs, chokers, lockets, talismans; brooches and badges on the chest |
| `ears` | 1 | **hair jewels** (there are no ears): studs, rings, drops, cuffs and feathers pinned in the hair at the sides of the head, a pair |
| `wrists` | 2 | bracers, vambraces, bracelets, beads, wraps (right, then left) |
| `hands` | 2 | rings and signets (right, then left), gloves |
| `waist` | 2 | belts, chain belts, sashes, knife belts; pouches, charms, books, quivers, vials, daggers, lanterns, censers, a licence at the hip |
| `back` | 2 | capes, cloaks, wings, shields and quivers carried on the back; mantles, stoles and spaulders on the shoulder; crystals, orbs, runes and blades floating |

- `Accessories.fit(ids)` keeps what can be worn together (a slot up to its max, a spot up to its
  cap, six in all, first come first kept); `Accessories.toggle` puts one on and makes room;
  `Accessories.inSlot(slot)`, `Accessories.slot(id)`. `Looks.clean` and `R6Rig` use them.
- **Wardrobe pieces** (`wear`): gloves, masks, capes, cloaks, wings and things on the back are
  whole pieces of the look; wearing one puts that piece on in place of the look's own (R6Rig draws
  it with the piece's own shapes and kit meshes). The gear sets keep the first wave's pieces, so
  their looks don't change.
- **Drawn:** a ring is a band round the arm's end with its stone in front, a second ring or
  bracer goes on the left; hair jewels come in pairs; necklaces hang on
  two cords to the pendant; torcs and chokers are rings round the neck; eye masks ring the eyes;
  goggles have glass lenses; a halo floats as beads of light. Every piece asks for a kit mesh (the
  kit's eighth set), and without the kit is drawn round.
- **Draped cloth** (with the kit: GarmentCode patterns sewn and draped in Blender, the kit's ninth
  set): long robes hang from the shoulders, a robe's sleeves hang loose, knee coats have a draped
  skirt, the travelling robe's cloak is gathered at the shoulders, and the **Wayfarer's Hood-Up
  Cloak** (a new back item; the Wanderer's Hooded Cloak puts it on) puts its hood up over the hair.

![Five pieces in each slot, head to back, with the kit](images/player_accessories_by_slot.jpg)
![Each class in six accessories at once, with the kit](images/player_accessories_sets.jpg)
![Each class in six accessories at once, without the kit](images/player_accessories_sets_nokit.jpg)
![Draped cloth with the kit: robes with loose sleeves, a robe's cloak, a knee coat, the hood-up cloak](images/player_garments.jpg)

**The gear tiers (`Looks.GEAR_SETS`).** Every class has a whole set at every rank, E to S (36):
- **E** is a rookie's practical kit, **D** adds leather and a first pauldron, **C** steel and a
  helm, **B** sculpted plate and layered pauldrons, **A** glowing rune inlays, trims and a long
  cape, **S** is legendary: winged pauldrons, a burning core, a crown or a great helm, a layered
  cape. Each class keeps its own silhouette (the fighter's crimson warplate, the mage's robes,
  circlets and crown of stars, the assassin's hood, mask and shadow wings, the tanker's great
  helms and tower shield, the ranger's leaf-plate and feather cloak, the healer's mitre and
  dawn crown).
- Each set's armour is its class's tier recipe (`Looks.ARMOR` `<class>_<rank>_armor`, drawn
  piece by piece by `R6Rig` tierArmor: chest, shoulders, gorget, tassets, greaves, belt, runes,
  trims, a core).
- **Who wears them:** NPC Hunters, their class's set at a rank most of the time
  (`Looks.random`). A player wears a set's pieces only by picking them one at a time.

**Nothing of the games before it.** BitLeveling is built on a kit that grew out of other games
(the City pack, Undermere, Emberhold). Their words stay in the kit for the packs that use them,
and BitLeveling says its own (`tests/no_trace_check`):
- **Its own words** (client `Theme` hunter `words`, server and engine `pack.kitWords` through
  `Sim:say`): friends who play together are a **team** with a **leader** (the party is the NPCs
  beside you), expeditions are **raids**, the guidebook is the **Guide**, the Light is **Mana**,
  the ledger of past lives is **Records**, the store sells **Crystals**.
- **Gated off:** the creator's premade looks and whole outfits, the Fixers ranking, the mod
  menu's Sanity row, Sanity chips and lines, the guide's Mastery entry and its empty tabs.
- **Reworded:** the City's lines (Today in the City, the City decides, the City deals...), the
  Project Moon fan line (`meta.fanNote`), the guide's tabs and intros (`spec.guide.sections`),
  the tour, the store, the crew sheet, the shops (no Workshops), the birth reel (CITY).
- **The check** reads every visible label, button and text box in every BitLeveling state
  (`tools/ui/states`), at desktop and phone size, and the whole guide, against a word list
  (crew, captain, expedition, episode, sanity, willpower, archive, guidebook, sins, virtues,
  lunacy, workshop, fixer, the old pack names, presets, the City...). BitLeveling's own phrases
  are allowed: the Association Archive ("the Archive"), the Collection Crew, guild names and
  officer titles.

**Everyone named is their own person (`Looks.forPerson`, `Hunter/PersonLooks`).** The roster's
128 share 48 presets between them, so a preset is only where a person's look starts:
- **From their id alone** (`Looks.forPerson(id, base, opts)`), never from dice: skin (by where
  they're from), expression (by their first trait, mostly), eyes, brows, haircut and its colour,
  build, now and then a scar or freckles, the outfit's colours (a uniform keeps its own), and one
  **signature piece**: an accessory of their class and rank, a cape or cloak, or for a civilian
  glasses, a scarf, a cap, hair pins. The preset's clothes stay. The same person looks the same on
  every screen and in every life.
- **Who they are:** a roster person by their roster id, a guild's master or officer by guild and
  name (`guild:<id>:<name>`), anyone else a life meets by the life and the relation
  (`Party.personId`). `Party.lookOf` sends it, and `NpcProfile`'s `Kit.lookFor` draws it: the
  profile, the party sheet and an invitation's answer show the same person.
- **Hand-set** (`Hunter/PersonLooks`, keyed by the same id): 47 people have some of it chosen:
  the roster's best known, people from abroad (their own skin and hair), and the Guild Quarter's
  six masters. None wears a canon character's look.
- **The rule** (`tests/people_look_check`): no two named people share a signature (hair, hair
  colour, expression, top, top colour, signature piece): the roster, the saga's cast, every
  guild's master and officers, and the rivals and acquaintances generated in 24 lives.
- **The crowd** (`server/HunterLive/Npcs`): civilians, police, Association staff and Hunters in
  the city are seeded per server and never look identical while they're about (police and staff
  keep the uniform). The presets themselves are untouched, and old saves load.
- **Side characters wear the named people's clothes, mixed** (`Hunter/Wardrobe`). The pool is
  every named person's resolved look (the roster, the saga's cast, every guild's master and
  officers), cut into pieces: a top with its colour and trim, bottoms, shoes, gloves, armour,
  headwear, something on the back, a face or neck extra, a weapon, each accessory. Each piece is
  tagged civilian or Hunter (with the Hunter's class) and with a rank band (E-D, C-B, A-S). A
  uniform (the Association's, a school's, a kitchen's) goes in whole, as its preset has it.
  - A civilian draws only civilians' pieces (never armour or a weapon); a Hunter draws pieces
    Hunters of their class wear at their band or below.
  - Who they are (face, eyes, brows, hair, skin, build, marks) is `Looks.forPerson`'s own.
  - None of them shows a named person's signature or whole outfit, and the crowd's set keeps
    them different from each other.
  - Dressed this way: the street's civilians (one in seven a student in a whole school
    uniform), the Association's staff (a whole Association uniform), passing and responding
    Hunters, the rivals and acquaintances a life makes up (`Party.lookOf` marks them `mixed`;
    someone with a job named in their role keeps that job's outfit), and the people in the
    opening's crowd and the runners in a Gate break. Police keep their uniform.

![The roster's 128, each their own, with the kit](images/people_roster.jpg)
![The roster without the kit (as parts)](images/people_roster_nokit.jpg)
![The guilds' masters](images/people_guilds.jpg)

**The rank shows (`R6Rig.presence`, `client/PlayerFx`).** Unless the look's presence is "plain":
mana motes at the feet from a faint few at E to a storm at S, in the class's colour tinted by the
weapon's element; wisps and a light from B; sparks at S; the eyes glow from B; mana trails the
feet of an A or S running. The 3D effects setting turns them down (Lite) or off.

**Effects on a Hunter's body (`client/PlayerFx`):** a charge gathering in the hands (a cast, a
heavy wind-up), runes circling a move, afterimages of the body along a dodge, dust at each step
and splashes on water, a flinch flash when hit, your body pulsing red under 30% Health, a
level-up column of gold, a guard's shimmer while blocking, an awakening when the rank rises.

**Moves layered over Roblox's animations (`client/PlayerAnim`):** idle breathing, a run lean, a
stance per weapon kind in a fight (one-handed blade, two-handed, dual, spear, bow, staff, shield,
fists), a guard while blocking, a pose for each blow in the weapon's style (slash, smash, thrust,
punch, bash, lash, shot, throw, spell, gust, heal; backhands on alternate steps), a heavy
wind-up, a dodge roll, a recoil, a victory pose. It only ever sets each joint's C0 to its built
C0 times a small turn (the Animator owns Transform), and puts every joint back.

**Without the kit (what every player sees until the kit is published).** Every client has Ball,
Cylinder and Wedge parts and SpecialMesh spheres, and the rig uses only those (`R6Rig`
smoothPass):
- **The body:** round limbs with a ball at the shoulder and a mitten of a hand, a torso with
  rounded sides and sloped shoulders, and the classic round head.
- **The face is built from parts:** eyes with a white, an iris, a pupil and a catchlight, a
  lash line angled by the mood, brows in the hair's colour, a nose and a mouth whose corners
  turn. Scars and the eye glow stay drawn on the face plate.
- **Hair:** a dome over the skull, a rounded back, soft locks and a fringe of them.
- **Clothes:** cuffs, sleeves, belts, robes and cuirasses wrap round (cylinders, or a block
  between two cylinders); pauldrons, helms, hoods and hats are domes; shoes have round toes;
  capes taper from the shoulders to the hem.
- **The kit still replaces all of it:** each shaped piece keeps its name, size and kit role
  and becomes kit-only, and its shapes carry `CoveredBy`, so a published kit draws exactly what
  it did.
- **Parts drawn per character with no kit:** at most about 120 (the heaviest gear set, healer S,
  118).

![No kit: the fighter, E to S, after (rounded parts)](images/player_nokit_lineup_fighter.jpg)

Randomize and save work as before; the server checks every field (`Looks.clean`,
with `gear` and `presence` defaulting to "none" and "grow" for old saves).

**With the kit (`Hunter/MeshLibrary`, `tools/blender/kit.py`).** Every rig turns into a smooth
R6 avatar: the body (one torso per build), the arms rounded at their ends (no hands), on the
classic round Roblox head (which the kit leaves as it is), the 24 haircuts, and every piece of
clothing and gear (the seventh set of the kit: 55
roles for the player's model; the eighth: 8 for what it wears; the ninth: 6 draped garments). See [`STUDIO_AND_BLENDER.md`](STUDIO_AND_BLENDER.md).

![The fighter, E to S, with the kit](images/player_lineup_fighter.jpg)
![The mage, E to S, with the kit](images/player_lineup_mage.jpg)
![The ranger, E to S, with the kit](images/player_lineup_ranger.jpg)

`tools/avatar/r6_sheet.luau` builds contact sheets on real Roblox instance types, and
`tools/blender/preview.py lineups | close:<class> | faces` renders the gear tiers and the heads
(`BL_NOKIT=1`: as parts, from `NOKIT=1 lune run tools/blender/dump_layout.luau -- looks`).

## Testing

```
lune run tools/checkgame BitLeveling            # validate, lint, headless lives
lune run tests/hunterworld_check 100            # the world simulation's behaviour (see below)
lune run tests/fates_check 60                   # all 83 endings reachable, every life ends in one
lune run tests/arcs_check                       # the story: every arc starts, branches and ends each way; callbacks name a real earlier choice; the spine is asked, tested, pressed, answered; the epilogue
lune run tests/people_new_check                 # the 85 new people: who they are, meeting cards, looks, every story played down every choice, the last beat's callback; the people around you; the rewritten main-path cards
lune run tools/story_audit -- --lives 36 --out /tmp/audit   # read lives as stories: the spine, arcs by act, fates, the 150 most-seen cards
lune run tests/party_check 60                   # bonds, asking, accept/refuse odds, party help, risks, saves
lune run tests/group_dungeon_check              # four Hunters in one Gate: own loadouts, the fork split, personal loot, help up, leaving, being carried, the results
lune run tests/lore_check 60                    # the roster, meetings, stories, world events, the codex; how often cards repeat
lune run tests/variety_check                    # every life new: deals, made people, two lives share <30%, 70%+ new over a player's lives, the profile record stays small
lune run tools/life_variety -- --out /tmp/variety   # the full measurement (about 5 min): two players, one player's 10 lives, the first ages, the top 50 cards
lune run tests/monarch_check 8                  # the Monarch classes: authorities, moves, crown gating, reigns played out
lune run tests/ui_check                         # every screen builds at desktop and phone size
lune run tests/buttons_check                    # every button's hover, press, focus, disabled and loading; no double submit; the year button's tap, hold, keys; reduced motion
lune run tests/ui_art_check                     # UI art (tools/ui/art): the list, the sheet splitter, publishing; off or unpublished, the screens are unchanged
lune run tests/raidmode_check 40                # licences, the roster, the call; the headless fallback raid; how hard each rank is
lune run tests/fight_turns_check                # fights in turns: every move, clamped taps, the boss minigames won/failed/timed out, pulling out, giving up, fair duels; always ends
lune run tests/boss_games_check                 # walked boss moments: every kind won, failed and timed out, alone and in fours; two Gates' end bosses played
lune run tools/fight_balance -- --per 40        # clear rates by rank: the old fight against no, average and perfect hands
lune run tests/ui_check -- --device pc --states battle,duel   # only those screens checked (the states before them still run)
lune run tests/dungeon_build_check              # every dungeon place builds at every rank: rooms, doors, spawns, bosses that fit
lune run tests/mana_check                       # MP instead of Willpower and Sanity, everywhere a player can see or feel it
lune run tests/progression_check                # the long game: levels, the sky's rules, mastery, titles; XP granted on a live server
lune run tests/rankday_check                    # Rank Day at 12, the odds, the S-rank news, the Leveler, earned re-assessment, the limit break
lune run tests/events_check                     # every live event start to end on a live server: waves, the world boss, storms, surges, red alarms, the cines, the events HUD
lune run tests/chapters_check 16                # the Hunter's Chapters: every Gate whole, every line said, world lines, words; lives meet them in order
lune run tests/journey_check                    # the Hunter's Journey: 187 quests resolve, gating, the crises, the legacy, the book; whole lives' pacing (N lives a route)
lune run tests/surnames_check                   # the Family Name spin: tiers, odds, pity, the name and trait on a new life
lune run tests/houses_check                     # the houses behind the names: every one its own seat, words, crest, history, perk and story
lune run tests/sfx_check                        # every button, weapon, spell, monster and Gate sound resolves; missing audio stays quiet
python3 tools/sfx/verify_ids.py                 # every sound and music id against the Creator Store
lune run tests/abilities_check                  # all 329 moves on a live server; a whole dungeon and a whole duel, fought for real
lune run tests/weapons_check                    # weapons, stars, Shiny, drops, the market's value
lune run tests/weaponfx_check                   # every weapon at every rarity builds; every swing and hit draws
lune run tests/enchant_check                    # 15 families a class, the Forge, enchants in both fights, the market fee, the economy table
lune run tests/builds_check                     # builds and the 24 archetypes: profiles, growth, old saves, the awakening spread, lives to 30, NPC builds
lune run tests/wearables_check                  # 209 wearables (18 the Journal's) and 17 sets: budgets, odds, the economy table, wearing and the Jeweller, saves, the auction kind, the city
lune run tests/auction_check                    # the Auction House across simulated servers: crashes, races, the fuzz (FUZZ=n SEEDS=n)
lune run tests/live_build_check                 # the live city, every look option, every monster (built and animated)
lune run tests/news_check                       # the news's headlines: every pool, every line fits its Gate, never twice in a row, replays the same
lune run tests/monsters_check                   # 254 kinds: builds, rank scaling, packs, gaits, every special, packs fighting
lune run tests/live_ui_check                    # the news board, the R6 creator, the Auction House and the Forge build
lune run tests/cinematics_check                 # every cutscene plays, skips, queues and gives everything back; the player camera
lune run tools/vfx/cine_sheet.luau && python3 tools/vfx/render_cine.py   # keyframes of every cutscene (tools/vfx/shots/cine_sheet.png)
lune run tests/outfits_check                    # every outfit option, preset and accessory builds; old saves load; the creator offers no presets
lune run tests/no_trace_check                   # BitLeveling shows nothing of the games before it (pc and phone)
lune run tests/no_old_models_check              # nothing built or played from the old games: the audit, then a real session through 125 screens
lune run tools/audit/old_models                 # the audit's whole list, file:line (-- --bad: only what isn't kept out)
lune run tools/backdrop/scene -- --takes all --out /tmp/sky   # the city behind the menus, every take (then node tools/gui_render/shoot.js --scene /tmp/sky)
lune run tests/player_look_check                # the gear tiers, the kit's player roles, the rank's presence, the effects on a body, the stances, accessories in eight slots
lune run tests/plugin_check                     # the Studio plugin (after bash tools/build_plugin.sh)
python3 tests/bridge_check.py                   # the Studio bridge
tools/blender/run.sh                            # the Blender mesh kit and its previews
lune run tests/compile_check                    # every .luau file parses
lune run tools/avatar/r6_sheet.luau             # R6 looks on real Roblox types (then shoot.js for a PNG)
python3 tests/safety_scan.py src/shared/Games/BitLeveling
bash tools/build_game.sh BitLeveling --no-test  # build/BitLeveling.rbxlx and build/BitLevelingKit.rbxmx
```

`hunterworld_check` checks: every Gate runs through its stages in order and ends; the
High-Danger World breaks more, kills more, answers later and opens more Gates in streets; Red
Gates are rare and Double Dungeons rarer; canon headlines land in their years; no secret canon
reaches the news; Jeju falls, its residents are evacuated, and it's restored after the fourth
raid; Korea has no S-rank before its canon 10th; lives are only pulled into incidents in their
own city; every life saves; raids and Red Gates are recorded when they end.

What can't be tested here is the live game itself (Roblox Studio isn't available in this
environment): the Roblox-side code is syntax-checked, type-checked against Roblox's API
definitions, and the city, rigs and monsters are built on real Roblox instance types, but the
first real run is in Studio. Open `build/BitLeveling.rbxlx`, press Play, and use the TEST
buttons on the dock.

## Known limits

- The canon brief was gathered from search summaries, not by reading chapters; items marked LIKELY or lower should be checked against the chapter.
- The rewritten world doesn't turn your years back.
- The story's director deals an act's arc as soon as one fits, so a first-time player meets the
  arcs that open youngest most often (in 36 audit lives: Granny Oh's Stall 16 and The Vacant Lot
  14 of the five childhood arcs; The Kid on the Wall 19 against Everyone Who's Left 7). A
  returning player's lives rotate, because an arc dealt in their last lives waits while a fresh
  one fits. Arcs that open later in their act, or that need a licensed Hunter at the right age,
  are rarer in casual play: The One Who Woke, The Last Raid and The Call List did not come up
  in those 36 lives (`arcs_check` plays each of them through directly). Dealing by lot at the act's start and
  then waiting for that arc's window would even this out.
- The live city is one shared city: it's "your city" for whoever walks it, whatever their life's city is.
- NPC monsters and Hunters use simple chase-and-strike AI (no pathfinding around buildings); dungeon rooms are open floors, so it holds there.
- The Robux store is off (`fanWork = true`): Solo Leveling is someone else's IP.
- Walked Gates and the sparring hall are built at Y = -1600. The place needs
  `Workspace.FallenPartsDestroyHeight` at -5000 (Roblox's default, -500, would remove a
  character walking in). `build/BitLeveling.rbxlx` and the plugin's install set it; scripts
  can't, so a place set up by hand must set it in Studio, and the server warns if it's wrong.
- The sheet renderer doesn't draw particles, lights or SurfaceGuis on parts, so auras and glows
  are checked structurally and the faces are rendered flat.
- The Auction House's browse reads up to 500 listings (the ones ending soonest) into a server's
  cache, only while someone there has it open, at most every 30 seconds: a MemoryStore range read
  costs a request unit for each entry, out of the experience's 1,000 + 100 a player a minute.
  Past 500 live listings, search sees the 500 ending soonest; growing past that means an index
  split by kind and grade (one range read per filter). The MemoryStore's memory (64 KB + 1 KB a
  player online) holds roughly a thousand listing summaries; a listing the index can't hold is
  still real (it settles on time, and the seller's next join puts it back in the index).
