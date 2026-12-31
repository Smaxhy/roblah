# Task for ChatGPT: Ten Gates to Remember (early and middle game)

Copy everything below the line into ChatGPT. When it is done, let it upload the folder to the repository `Smaxhy/roblah`,
branch `main`, folder `extras/ten-gates/`, and touch nothing else.

---

You are making a content pack for my Roblox game BitLeveling: a life you play from birth, in a world where Gates open and
Hunters clear the dungeons behind them. I need ten dungeons for new and middle players (E, D and C rank). Each must be a
place people talk about afterwards, because of one thing you DO there. Everything must be original: no names, characters or
looks from any anime, game or film.

**Look:** chunky low poly with clean flat shapes and strong colors, a little toy-like. Players are blocky and 5 studs tall.
Every Gate has its own two main colors and one accent color. No plain boxes, no gray filler, very little glow.

**The ten Gates.** 3 are E-rank, 4 are D-rank, 3 are C-rank. For each one:

1. **One idea you do with your hands** for 60 to 120 seconds, different in all ten. The kind of thing I mean: ride a mine
   cart and switch the rails; carry a light through a hall where the monsters only move in the dark; hold a drawbridge while
   two people cross; turn mirrors to burn a door open; ring bells in the right order while something listens. Make up your own.
   It must be clear without reading, and it can't be lost forever: a mistake costs time or Health.
2. **A great hall** (about 120 by 160 studs) where it happens, with one big landmark you see from the door.
3. **Two monsters** that belong there. Each does one thing no ordinary monster does.
4. **A guardian** (12 to 22 studs tall) with 4 attacks. Every attack shows for at least 0.8 seconds where it will land. One
   attack uses the hall's own idea, so what you learned before helps you win.
5. **One weapon and one thing to wear** that look like the place.
6. **A small story of 5 cards**: how you hear of the Gate, a choice before you go in, what you find there, a choice at the
   end, and what comes of it a year later. The two choices must change the last card.

**Files, all in one folder:**

- `README.md`: a list of everything, and one picture per Gate.
- `gates.json`: per Gate: id, name, rank, colors, the idea in plain steps (what the player presses, what moves, what counts
  as done, what a mistake costs), hall size, positions of the landmark, the doors and every moving thing in studs.
- `monsters.json` and `attacks.json`: Health, speed, size, and per attack: how long it shows, shape (circle, line, cone or
  ring), size in studs, damage as a share of a normal hit, how long the monster is open afterwards.
- `items.json`: the 20 items, with where each sits on the body or in the hand.
- `story.json`: 50 cards. Each has an id, the age it can come at (12 or older), a title of at most 5 words, a text of at
  most 300 characters and 2 or 3 choices of at most 40 characters with what each does. Simple words, American spelling.
  No romance, no gambling, no gore, nobody under 12 near a Gate.
- `scenes.json`: per guardian an entrance of 4 to 6 seconds: camera positions, what it does, when its name comes up.
- `models/`: `.glb` files. 1 unit is 1 stud, +Y is up, the front looks along -Z, the feet stand at 0. Colors are painted on
  the vertices (COLOR_0), no texture files. Every part that moves (jaw, arms, wheels, doors) is its own named node with its
  pivot in the joint. At most 6,000 triangles for a monster, 15,000 for a guardian, 2,500 for an item and 20,000 for all the
  pieces of one hall together.
- `renders/`: one picture of every model from the front and from the side, next to a 5-stud person.

**Before you hand it over:** load every `.glb` again and check its size, its feet at 0, its front, its triangles and its
node names. Read every card aloud: if a ten-year-old wouldn't get it, make it simpler. Check that all ids in the files match.
Then give me a list of what you checked and anything that isn't finished.
