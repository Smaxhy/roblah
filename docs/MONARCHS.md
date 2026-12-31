# The Monarch classes (non-canon)

Five classes a life can only reach on the world line that **kept its Gates**. All of it is this
game's own, and every card, skill and move says "(non-canon)" where it is shown.

## The rules it keeps

- **Only dead Monarchs.** The five are Monarchs who died in canon:
  - Rakan, Monarch of Fangs (King of Beasts)
  - Sillad, the Frost Monarch (King of the Snow Folk)
  - Querehsha, Monarch of Plagues (Queen of Insects)
  - Legia, Monarch of the Beginning (King of Giants)
  - Tarnak, Monarch of Iron Body (King of the Monstrous Humanoids)

  Their names and titles are canon. Everything they say, teach and do here is the game's.
- **Never** Ashborn (the Shadow Monarch is Sung Jinwoo's, never the player's), Antares, Baran or
  Yogumunt. The player is never Jinwoo and never has the System.
- Nothing says who killed any Monarch or how: a memory always stops before its end.
- A Monarch's kind are followers bound in mana from the Gates, and a vessel's constructs are
  mana given a shape. None of these five raises the dead. (One path of the game's own does, by the
  owner's word: the Mage's Gravecaller and the Monarch of the Restless Grave. See docs/HANDOFF.md,
  "What you beat fights for you". It borrows no name, title or line from anybody.)

## Getting there

1. Stay on the world line where the Gates were kept (`world_line_kept`: the canon ending's card
   offers it, marked non-canon).
2. Be an A- or S-rank Hunter after the war (Gate Year 13 on).
3. A dead Monarch's power looks for a vessel (`Events/Saga_Monarch.luau`): the opener, a
   trial, a temptation, the crown.
4. **Take the crown**, or refuse it (a Willpower clash; lose it and the power takes you).

Taking it gives the Monarch's first authority at once, and the reign begins the year after.

## Authorities (`Games/BitLeveling/MonarchSkills.luau`)

Each Monarch is a class of **18 authorities on three paths of six**, 90 in all:

| Monarch | Paths |
|---|---|
| Rakan | Fang, Pack, Hunt |
| Sillad | Frost, Winter Court, Stillness |
| Querehsha | Swarm, Hive, Plague |
| Legia | Stone, Titan, Beginning |
| Tarnak | Iron, Horde, Unbreakable |

They are claimed on the DO tab ("Claim ...") over the **years of a reign**, never bought:

- **The first** comes with the crown.
- **Each next one** needs the one before it on its path and a year of the reign
  (`Events/Monarch_Clock.luau` counts them: `mr_y1`, `mr_y2`...). The last comes sixteen years in.
- **The second path** opens when the Monarch's kind has gathered to you; **the third** when you
  have faced its memories.
- **Some capstones** want the reign's tests behind you: the Hunters who came for you, the other
  vessel, the year you didn't lose yourself.
- **From the third step on,** enough of the path's stat.

An authority works like a class skill: clash bonuses, coins and base in fights, heads, toughness,
stats, growth. Some cost Composure every year (the power pressing in); the inner paths give it
back; a Monarch's tribute is money a year. Each path has a way to practise it, and each Monarch
has a way to hold the power still.

Giving the crown back takes every authority with it.

## Moves in the live city (`Hunter/MonarchMoves.luau`)

**78 moves**, 15 or 16 a Monarch, on all five slots (Q E R T G), at tiers C to S.

- **Opened by authorities:** each move belongs to one authority, so a Hunter without the crown
  can't use one, and the loadout never offers one. The loadout has a filter for each Monarch.
- **Scale:** they go through the same formula as every move. The top of each class is S tier with
  a power and reach no class move has, at a mana cost to match. Legia's Footfall is the hardest
  single hit in the game; Tarnak's ultimates hit a little less and guard as well.
- **What they are:**
  - Rakan: claws, fangs, a roar, wolves and a great pack of mana
  - Sillad: spears and lances of ice, blizzards, a frozen court
  - Querehsha: stings, swarms of mana, blight, a living hive
  - Legia: fists out of the ground, mountains rising, a titan of stone
  - Tarnak: iron skin, a horde of iron warriors of mana, walls nothing breaks
- **Effects:** 23 signature moves have hand-made effects in `client/SkillFx.luau`, the biggest
  with a crown of the Monarch's colour over the caster. The rest are drawn by their shape and
  element.

## The Arch Monarch: the last form (`Hunter/ArchMonarch.luau`)

The owner: "this is a monarch mode more like the final end game where you gotta be the leveler and incredibly
high level with a secret subclass where you have magic etc together", "the wings one is a mode not justa.
Cosmetic cutscene make it actually fit in the game properly", "Call it the arch monarch". The film it comes from
is `docs/films/SIX_WINGS.txt`.

- **Who:** the Leveler, at Hunter Level 700, with a crown at SSS+, after the last act of the Measure. Then six
  bosses of A-rank or more, each brought down while the crown's own form is on. Each one lights a wing. The class
  page shows a Leveler with a crown what is still missing (`UI/LadderPanel`); nobody else ever sees a word of it.
- **What it is:** the form's fourth tier. Z, a full gauge, 60 seconds. Six wings on the back, any class.

| Key | What it holds |
| --- | --- |
| Q | Sandstorm, then Keys of Basalt, then Sandstorm again: a key turns over after every cast |
| E | Field of Spears / The Sea Stands Up |
| R | Caldera / The Great Tree |
| T | Comet: up into the clouds, aim, press again. Harder for each wing that is lit |
| G | the crown's own ultimate; with all six wings lit, **Six Living Lands** |
| a plain blow | a wing strikes with the hand, each time another: 24 studs in front of you, the last of a string all the way round |
| a finished string of blows | a feather of every lit wing goes after the foes near you |

- **It holds** (`Arch.STAND`): half of a blow gets through, 1.5% of full Health comes back a second, and once in each
  form, where they would have fallen, the wings shut round them: 60% Health, 2.2 safe seconds, and a burst of 34 studs.
- **It is about 2 to 2.5 times a crown's form a second** (the owner, December 30: "the arch monarch mode needs to be
  stronger and mor eimpressive"). The numbers are in `docs/BALANCE.md`.
- **The place answers** (`client/ArchFx/Realm.luau`): six lights fall and the ground breaks in six as it comes; a ring
  of six turns at their feet; every step leaves its element; a wheel of six colors stands over them under open sky;
  your own sky leans to dusk (`WorldMoods.wings`: color and light only, the sun and the clock never move).
- **Its light is pale, not the crown's** (`FormFx.SIX`): no crown's fire over the wings. The crown's armor is worn with
  its own wings, tails and wheel left off. In a small room the six draw in, so the view stays free.
- Under the open sky it flies, whatever the class (the one exception to "only Mages fly"; not in a Gate).
- **The first time** it plays as a film (`client/Films`, 18.5 seconds, any key after two ends it), if no foe is
  within 90 studs. After that it takes a second and a half, like every form.
- **Server:** `HunterLive/Arch.luau` (its plays, its quest, the lights), run by `HunterLive/Forms.luau`.
  **Client:** `client/ArchFx` (the wings and the moves, built with the films' kit: `Core` moves them, `Acts` draws
  each blow), body poses in `client/FormFx.luau`, the six lights on the Z slot in `UI/FormSlot.luau`.
- Kept with the life as `life.hlArch = { n }` or `{ open = true, seen }`.
- Mod menu: New > "The Arch Monarch": awake, with its film, all six lit, its quest, five of six.
- Tests: `tests/arch_check [parts] [class]` (the server), `tests/arch_look_check [high|mid|low] [meshes|none]`
  (what is drawn), `tests/form_check`. Pictures of the moves without Studio: `tools/films/shoot.luau -- reel:NAME`.

## The reign (`Events/Monarch_Reign.luau`, `Monarch_Shared.luau`, `Monarch_Clock.luau`)

Each Monarch's reign is a chain of eleven cards over eighteen years, written for each of the
five (55 cards):

| Year | Card |
|---|---|
| 1 | Holding the power |
| 2 | Your kind gathers: take them, bind them to their Gates, or send them back |
| 3 | Measured by the Association |
| 4 | The Monarch's memories |
| 6 | The Hunters come for you |
| 8 | Ruling or protecting |
| 10 | The other vessel |
| 12 | The crown's weight |
| 14 | The last vessel |
| 16 | What the reign was for |
| 18 | The crown at the last |

Beside the chain:
- **24 shared cards** any vessel can draw in the later years: the power slipping in public, the
  people you live with noticing, a guild begging for help, the Association's ultimatum, people
  who want to kneel, an apprentice, a bounty.
- **A line of the reign's chronicle every year** for 24 years, different for each Monarch.

## How a reign ends (`Fates.luau`)

Seven reign fates, all non-canon, on top of the five crowns and the two refusals:

- Consumed by the Crown
- The Crown Given Back
- The King Beyond the Gate
- The Monarch Who Guarded a City
- A Kingdom on This Side
- The King Who Walked Away
- The Last Vessel

## Testing

```
lune run tests/monarch_check 8     # authorities, moves, crown gating, scale, the cards' rules, reigns played out
lune run tests/abilities_check     # every move's effect and its cast on a live server, the Monarchs' included
lune run tests/fates_check 40      # every fate reachable, the reign fates included
```

`monarch_check` plays reigns through the game's own crown card. In 40 reigns the vessels claimed
16.6 of 18 authorities on average over about 21 years, saw every reign card, and reached all
seven reign fates.
