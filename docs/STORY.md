# The story of a life

What a player meets, year by year; what was wrong with it; and how it works now.
Code: `src/shared/Games/BitLeveling/LifeStory.luau` (chapters, cast, director), `Memory.luau` (what a life
remembers), `Events/Life_*.luau` (the cards). Test: `lune run tests/life_story_check`.
Read a life yourself: `lune run tests/_life - 75 12:c` (seed 12, a C-rank; also `e d b a s civ any`).

## What it was like before (six seeded lives, read card by card)

| Life | Cards | Cards that ask for a Gate (16+) | Cards seen twice or more | Longest goal on screen |
| --- | --- | --- | --- | --- |
| E, lived to 75 | 237 | 43% | 69 | "Journal: Someone at Your Back", 40 years |
| E, lived to 70 | 255 | 40% | 68 | the same, 32 years |
| A, lived to 59 | 201 | 34% | 34 | the same, 21 years |
| said no to the licence, 65 | 201 | 37% | 46 | the same, 32 years |
| C, died at 18 | 58 | 10% | 0 | "Grow up to 13 for Rank Day", 12 years |

- **It drags from 25 on.** The good stories were all used up by thirty. What was left was "a Gate opened, go in?"
  three times a year, with the same four outcomes word for word.
- **It crowds from 12 to 20.** Up to ten cards in one year, from ten stories at once: a compass, a dumpling stall, a
  band, a boat in a lunchbox, a double, a whale, a kidnapping, an island. No year was about anything.
- **Nobody mattered.** The friend, the rival and the mentor were dealt at birth, had one meeting and one errand each
  ("X wants to Y. Promise to help / Wish them luck"), and were never heard of again. Then: "Kiran drifted out of your
  life. You never did get to know them."
- **Every life was the same life.** All six personal mysteries came in every life. Somebody was kidnapped in all of
  them, by thirteen.
- **It contradicted itself.** Gate drills and Hunter sisters four years before the first Gate. "Show your licence" at
  fourteen, two years before the licence. Two different Mins. "Join a guild" for years after founding one. Raw
  `{gRank}` on the Licence Day card. A log that read "I decided to take the photo out of its frame."
- **Nothing came of anything.** Hold a street or walk away from it: a flag, never a person.

What was already good, and is kept: the childhood and act arcs (Granny Oh's stall, the Wet Socks, Haetgol, Mrs Ra),
the question each life is about, Mangil Ryu's yearly lessons, Saltwind and the Old Crowns, the opening mystery.

## How it works now

**Eight chapters** (`LifeStory.CHAPTERS`), tied to age and to the year the orb reads you:

| Chapter | Ages | What it's about | How it ends |
| --- | --- | --- | --- |
| 1 Small Things | 0-11 | home, one friend | a promise |
| 2 The Orb | 12-15 | Rank Day, a rival | the walk home, then the first clash |
| 3 A Door of Your Own | 16-17 | licence or first job, a mentor | somebody trusts you with a door |
| 4 First Through the Door / First Pay | 18-22 | learning it | the rival wants the same thing |
| 5 A Name People Say | 23-30 | guild or job, the Old Crowns | the rival turns: ally, even, or enemy |
| 6 What It Costs | 31-40 | family; the mystery pays off | one of five costs |
| 7 The Long Night | 41-55 | get ready | the Gate opens in your own street |
| 8 What You Leave | 56+ | old scores, a box in the hall | a child asks for the real story |

A life born long before the Gates has its own second chapter, and the rest move. A life with no licence, and a world
that let the Gates go, have their own versions of every turning point. Each chapter has two **steps** (see somebody,
raise the stat you lean on, keep a job, join a guild) shown as NEXT GOAL with a reason. Doing them brings the turning
point sooner. Not doing them never blocks anything.

**What a life is dealt:** one family story of five (by the family it was born into), one rival story of three, one
promise of three, one cost of five, five city scenes of thirteen, one opening mystery of five, two personal mysteries of
six. Recent lives' picks are avoided.

**Cause and effect.** `Memory` keeps up to 40 things: `saved, left, debt, passed, kind, grudge, lost, deed`, each with a
name, a place and an age. Written by choices (`remember`, `person`, `page` in a result) and by every Gate and city
result. They come back
1. as cards about that person (`Events/Life_Echoes.luau`): the bus driver with the onions, the brother of the man you
   walked past, the kid with one shoe who wants a Hunter to sign a form;
2. at a later Gate: "Kenta is already at the tape. You got them out of the riverbank, four years ago." If it goes wrong
   they pull you out;
3. on the long night: the people in your street are the people you helped. Nobody helped, nobody comes.

**The director** (`api.direct`): a year holds three cards (two for a child), the life's own story first. At most one
Gate asked for a year and two in any five. A new side story waits while two are running. What doesn't fit comes next
year. Gates the player goes looking for (DO, the city) are never limited.

**Saltwind is rare.** Islands are for one special event (the owner's rule), so its arc comes to about one life in four
(`WorldStory.ISLE_CHANCE`), never to two of a player's lives running, and never without three signs a year apart: glass
wings in the fishing nets (`ws_salt_1`), a lighthouse on the news (`ws_salt_2`), and your friend taking a job on the ferry
(`ws_salt_3`). Then the call (`ws_isle_dark_h` / `_c`), and the arc as before: its ids and flags are unchanged, and the live
event hooks to them. Every other life hears two lines of news about it. No card that comes by chance opens an island.

## After (`tests/life_story_check`, 18 seeded lives of six kinds, ages 0 to 72)

- A Gate is 10% of the cards a grown year deals (186 of 1,934). Counting the raids a player goes looking for as well, the
  two lives read at the end came to 8% (never took the licence) and 21% (a licensed Hunter).
- Every year has a goal and a reason (1,043 years); 28 of those goals are about a Gate; none stays up longer than six years.
- About seven memories come back in a long life. The long night: a full street 9 times, a few people 3 times. Nobody at
  all has not come up yet in these lives.
- Two lives of the same kind share 34% of their cards on average, 62% at worst.

**Stats, jobs and builds.** Every scene has at least two answers anyone can give, and many have one more that asks for
something: a stat (set at about the top quarter of lives at that age; trained points count for half), a job, or one of the
eighteen named builds (`requires = { build = { "breaker", ... } }`). A quick build can reach both fires in *Two Phones*;
a leader's build readies the whole street before the long night.

## Adding to it

- A city scene: one `card(...)` in `Events/Life_City.luau`, and its id in `CITY` in `LifeStory.luau`. Give it a way
  through that needs a stat or a job, and somebody who remembers.
- Something that comes back: a card in `Events/Life_Echoes.luau`, and its id in `ECHO`. Use `{memWho} {memWhere} {memAgo}`.
- From any card in the game: `result = { remember = { k = "kind", what = "the girl on the piano", where = "the stairs" } }`
  works on the life's own cards; for others call `pack.memory.add(sim, life, {...})`.
- Text: under 330 characters, one picture, no right answer. Nothing hurts anybody under 13.

## The years between the chapters

Three more lives, played year by year before the life side was reworked: a civilian to 71 had 14
years with nothing worth deciding, was at the top of the job at 22 with 49 years to go, and died
with money there had been nothing to do with. Nobody could share a home with anyone. A Hunter's
years were full, and all of one thing.

Now there's one card a year about the life itself (HANDOFF section 19), and at 35, 50 and 65 one
that decides what the life is remembered for (`Events/Loop_Turns.luau`, `LL.TURNS`): the epilogue
starts with what was put first the most, and then with that.
