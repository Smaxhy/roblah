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

**What a life is dealt:** one family story of six (by the family it was born into), one rival story of four, one
promise of three, one cost of six, five city scenes of thirteen, one opening mystery of five, two personal mysteries of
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

## What a choice does later (`Ways.luau`, `LifeStreet.luau`)

- **Who you turn out to be.** Kind or hard, bold or careful, straight or crooked. A choice moves
  one of the three by a little (`way = { heart = 1 }` on a result; the older cards' are in
  `WaysData.CARDS`), and so does what you do inside a Gate. From 4 it's a word on the Your life
  page, a small help in a Gate, cards only that person gets (`Events/Ways_Cards`), another price
  in the shops, and the last line of the life. Every end gives something and costs something.
- **Doors.** A choice can open or shut one: a job, a guild, a shop, a district, a person, the
  examiners, a weapon out of the family's cupboard. Whatever asks "may I?" says why: "Because you
  kept the shop open." A shut door leaves another way (dearer, slower or harder) and is forgotten
  in eight years. A door is told of within two years, and in the city on the next visit.
- **Before you press**, a choice of weight says what kind it is ("Somebody will remember this"),
  worked out from its result.
- **In the street.** Somebody out of the life stands near you in the walked city: whoever a door
  brought, then family, friend, rival, mentor, a year at a time. Only you hear them.

`tests/life_choice_check` lives the same seed twice with opposite answers: at least a third of what
is met after 16 must differ, and with the same answers nothing may. It also fails any choice that
looks weighty and does nothing later.

## The main stories (`MainStories.luau`, `MainData_*.luau`, `MainGates.luau`)

A grown life has one long story running at a time: seven beats over about eight years, with a goal,
somebody against you, a turn in the middle and three or four ends. Under them all, from fifteen to
fifty-eight, runs one **knot**: the story that ties your family to your rival. A life has two long
stories and its knot (`MS.MOST`): the first begins somewhere from 22 to 25, the second from 36 to 41, and
which they are is a throw, so no story comes again in a player's next three lives (eight stories, two a life).

- **A beat** is a card. If it has a place, the person stands there in the walked city first, for a
  year, and their words open as a panel (`UI/TalkBox`); a player who doesn't walk gets the same card
  from the year button. Two beats of a story are Gates of its own; somebody without a licence always
  has another way through them.
- **What you did comes back.** An answer sets `f = "x"`; a later one may ask for it (`needs`, the
  fifth field). An end leaves a door, sometimes words on a wall, and a line in the epilogue (`told`).
- **To write one**: copy a story in `MainData_1.luau`, and give its Gates an inside in
  `MainGates.luau`. `lune run tests/main_story_check` says what's missing.
- `cut = { beat, line }` names the one moment of each story worth a film.
- **Why, in one line.** The next card about something you did says so first, with your age
  (`because`, in `MainTurns.luau`), and so does the Gate on the way in; where it helped, blows hurt
  a little less in there. An E or D rank hears another version of one beat, an A or S rank a third
  (`lo`, `hi`), and in one beat of each story your class has an answer nobody else has (`class`).

## The Night Carnival (`Carnival.luau`, `CarnivalData_1..3.luau`, `tests/carnival_story_check`)

One life in four has another long story instead of the main ones: a fair nobody asked for comes to an
empty lot when you are six, and grown-ups come home from it unable to say no. About 47 of its 60 cards
come up in one life, the last at fifty-two to fifty-six, one or two a year, and none of the three lives after one that had it has it again.

- **It never gets lost.** `life.cv.at` is the card it stands at, and that card is asked for every year until
  it is answered. A story that runs late lets a year between go. Years nobody played (straight to Rank
  Day, a long jump) are remembered in two sentences, with the plain answers (`skipTo`).
- **Who you are.** Somebody without a licence reads the same card as seen from the tape (`out`). Its two
  Gates are only offered to a grown Hunter with a licence, and there are always two answers without a fight.
- **The six** are in the people list from the day you meet them. Nothing else in the game takes them, or
  wears their bond down, until the story is over (`rel.hold`, then `rel.spared` for some years).
- **What it leaves**: words on a wall, a door, the paper a year later, a fate, and for the next life a line
  at birth, one point of something and a card at ten to thirteen (`CarnivalEnds.luau`).
- **To change a card**: edit its row in `CarnivalData_*.luau` (the shape is at the top of `Carnival.luau`).

## The Shattered Sky (`SkyStory.luau`, `SkyStoryData_1..2.luau`, `tests/sky_story_check`)

The third kind of long story, for the lives without the Carnival and without a main story: at fourteen you sort ropes on the
lowest of sixty islands; you find out why they never stop climbing, and at the end you say what they do with the
wind that is left. 45 cards, about 37 in one life, the last between 52 and 56, two a year at most.

- **Who gets it**: whoever has been to the land of that name by seventeen (`flags.sky_seen`), and about one life in four or five
  besides. Not twice within three lives. While it runs, `MainStories` stays away.
- **It never gets lost**: the same rule as the Carnival's (`life.sy.at`, `skipTo`). Its cards stand in `LifeStory`'s `MUST` list ("sy_"):
  without that they waited for years behind the small ones.
- **What you did in the land counts**: a flag that starts with `@` in the data is one of the game's own (`sky_longwake`, `sky_met_...`).
- **Five ends** (`SkyStoryEnds.luau`): The Seam, Different Weather, A Street That Moves, The Long Walk, and the hidden one, Beyond The Bend.
  The paper says so a year later, and the next life has a card of it as a child.
- **The six** (`SkyStoryPeople.luau`) look the same in the city and in the land (`PersonLooks`, seeds `npc_sy_*`). **Pictures**: `client/UI/SkyScenes.luau`.
- **To change a card**: edit its row in `SkyStoryData_*.luau` (the shape is at the top of `SkyStory.luau`).

## Kettlehorn (`KettlehornStory.luau`, `KettlehornArc.luau`, `Events/Tale_Kettle.luau`)

The story of the third island is one sentence long: somebody very old can't sleep, because nobody remembers his song.

- **Before you.** Fishermen have called a warm patch of open sea the Kettle for three hundred years. Under it lies Lowharbor.
  The Deepwrights built it over something that breathes, and kept it asleep with one slow drum: tap, tap-tap, and the
  last beat left for the mountain itself. The last drummer lost the song in the middle. He still plays. Faster.
- **Korvane, the Waker**, woke it: a huge man of black stone, pale light in his cracks, three broken rings behind his head. He pulled the
  mountain up out of the sea, let it boil over, and closed one hand, and the wave stopped one step from **you**. It still stands on the
  beach: the Boilover. Doctor Crewe's reader says one word about him, SYSTEM. The old song says he wakes things to see who can put them
  back to sleep. When it is quiet again he stands on the rim, nods once, and is gone. Nobody explains more than that here (`docs/DUNGEON_BENEATH.md`).
- **The people**: Captain Holloway, whose jokes get worse as things do; Doctor Crewe, who waited all her life for this and gets no
  numbers; Old Pell, who says good morning to the mountain; Juno, eleven, with two spoons; Sabine Okoro, who was down there when it rose;
  Hank Dorsey and a helicopter that bits come off; Marn, whose boat ended up on a hill.
- **Nobody is killed at the end.** Old Bellows isn't bad. He has just been woken up. Somebody plays him the song, he
  leaves the last beat to nobody but himself, and then he is only a hill.
- **A year later** your kettle taps, on a cold stove, and so does every kettle in the street: he talks in his sleep. Nine years on
  there is a school at his foot, or Old Pell wants to say good morning once more, and his knees say no.

## What comes back

| you did | later | file |
| --- | --- | --- |
| carried a child out, and signed their form, sent them to nursing or said no | your apprentice, who comes for you; the nurse on your ward; a stranger who isn't there | `Returns.luau` (`rt_kid_*`) |
| left somebody at a Gate | the clerk at the window you need is theirs, and remembers how you answered | `rt_left_*` |
| lost somebody on your team | their table is laid: go, pay or stay away; ten years on, three different cards | `rt_chair*` |
| took a share of the bad blades, or had them lent | one snaps in a teammate's hand in your next Gate; or theirs hold, from then on | `MainStories.blade` |
| kept a friend, a rival, family or a mentor close, or sent them away | on the long night each does one thing only they can do, and says so in its Gate; or there's an empty place, with a name and your age | `LifeStory.crewOf`, `MainStories.night` |
| ended a story with words | they stand in the walked city, and your next life stops at nine and reads them | `Marks.luau` (`mk_found_*`) |

Each says what you did and when. `tests/main_story_check` (5) and `tests/returns_check` play them both ways.

## What you carry in (`Carry.luau`, `tests/carry_check`)

Your life goes into every Gate with you: one thing of it each time, another the next time.

| how you live | said at the door | in the Gate |
| --- | --- | --- |
| home looked after | "Mina is keeping you a plate. You said seven o'clock. Blows hurt you less." | under 35% Health, once a Gate: "Supper's getting cold. Up." and a quarter of your Health back |
| a child of yours | a drawing in your pocket | the same, for the drawing |
| walked out on them | "You left in the middle of a row." | Mana comes back slower |
| slept, eaten, run / worn out | "Your legs know it." / "Four hours' sleep, on a chair." | healing does more / blows hurt more |
| a known name | a crowd at the tape | Mana, and half of it back near the end |
| trouble / a debt | a man writes down the time / you look twice in every corner | you find less / more |
| somebody died these two years | "This one's for Yuna." | Mana, and they get you up |
| a close friend | a lucky coin they want back | you find more, and it gets you up |

A life you only left alone brings nothing and loses nothing. The line is said when it's new this year;
the one that gets you up is said each time.

And back: a Gate that nearly kept you counts. After three such years somebody at home says "that's three
times" (`rt_close`), and the answer is what you carry from then on: a promise (a help in a Gate of your
rank or under it, a weight in one over it), their names sewn in your coat, or "somebody has to".

What the years cost you (chapter 6) comes from how you lived too: a close friend, many Gates, a home that
came second (`ls_cost_*`, weights in `LifeStory.resolve`).

## Who remembers you, in the Gate (`MemoryGates.luau`, `tests/memory_gates_check`)

What a life did is standing in the Gate, and what the Gate did is on the kitchen table next year. The rules
and every word are in `Games/BitLeveling/MemoryGates.luau`; `server/HunterLive/MemoryGates.luau` stands the
people up. `Dungeon.luau` calls it twice: `D.memory.enters` on the way in, `D.memory.waits` when the exit opens.

- **They're standing inside.** Somebody you got out of a street or a Gate, or who carried you out, stands by the way
  in and says why in one line ("It was my day off when you came for me. It's my day off now."), then where and when it
  was. Nobody walks along that you didn't ask. Talk to them and it's one thing of three: they come with you, they tell
  you what they've seen (the boss's weak point much sooner), or it's a potion. A child you saved is grown first. One
  Gate in six or so for a life with such a person, never two of them, and always when the Gate's own card said they
  were at the tape.
- **They're waiting at the exit.** You walked away from somebody's brother: years on they stand by the light with
  two hired Hunters. Pay (under half of what the Gate paid), fight (two Hunters of your rank; nobody dies: you
  end on 1 Health and they take their price), or walk past and meet them again. If you told them the truth when
  they first asked, there's a third way: say it again. One panel, opened once, only when you walk up or leave.
- **Each trade does one thing you can see** (`MemoryGates.TRADES`, and on each job's own description): paramedic, the
  first one down gets straight up; police, people in the street listen and get clear; construction, the hollow
  floor is marked; office, the overtime on page nine; Association staff, one more potion; reporter, your picture
  is sold and your name grows; researcher, the boss's weak point much sooner; shop, a hot lunch for everybody
  once; collection crew, two crystals more. The line is said three times in a life, then you only see it. Home
  and trade both lend their small share now (`LifeLoops.edgeOf`), not one or the other.
- **And back** (`Events/Gate_Cards.luau`, dealt by `Returns`, one card in two years at most): the one who got hurt
  for you is in the ward, and grapes instead of a visit is a grudge at an exit three years on; the one who came
  won't go home, and can join your team; whoever you let out of a cage writes, and the letter can go into Gates
  with you; a parent rings at ten past six; the head has you up at assembly; your child draws an empty door.

## What a bond gives (`Bonds.luau`, `Events/Bond_Cards.luau`, `tests/bonds_check`)

One number per person, as before (0 to 100), read as five steps. Their page says what every step gives
before you have it; the PEOPLE tab says who, which step, what they give now, what's next, and has one
button: the best thing to do together this year.

| step | from | what it gives |
| --- | --- | --- |
| Stranger | 0 | nothing yet |
| Friend | 30 | their gift, 5% (by class: blows, blows taken, Mana, healing, crits, speed; by trade: prices, pay, training, Health, what you find). A Hunter comes into a Gate when you ask |
| Close | 55 | the gift, 7 to 10%. A Hunter: one move together, on your ultimate, once a Gate. Anybody grown: stands by you in one hard fight a year |
| Trusted | 75 | the gift, 9 to 15%, and their door: a move of their class on your bar, a job, an exam, a better price, a weapon, money once when there's none |
| Bound | 90 | the gift, 10 to 20%. Saves your life once; a Hunter at your side steps in front of the last blow, once a Gate, and goes down. What they leave is yours |

- Two people with the same gift don't add up: the closer one counts.
- Nobody comes into a Gate unasked. `pack.bonds.canBring(life, rank)` is the list for the Gate card's
  "Bring" (`GuildPeople.bonded`). Somebody hurt beside you stays at home for the year; left down, they can
  be lost for good.
- Leave somebody alone for two years and the bond falls 3 a year, to 25 (family 40).
- News only at a step, one line. The first Hunter who is Close: that line says to pick them under BRING on a
  Gate's card and use your ultimate next to them; the first of anybody else says to look under PEOPLE. Five cards: two of four in a life, and the day a Bound person dies (keep
  what they left and half their gift stays; give it away; or leave it with them).
- The most it adds in a fight, every gift at Bound at once (six people, each of another kind): for a trained
  Hunter +33% damage at E, +23% at S (+36% for somebody with no training), +14% to +11% Health, and with
  fewer hurts you last a quarter longer. It is per player, so a party's is the same. Two are picked under
  BRING at most, by whoever opens the Gate.
- These cards give way (`LifeStory.direct`): they take the room that's left once what was due has had its
  turn, and none in a year with a card in line that can open or shut a door. The day a Bound person dies
  waits for nothing.
- The next life gets one Bound person's thing in a parcel: 5% of their gift.

## No dull years (`tests/dull_years_check`)

What +1 YEAR gives, over seeded lives: years that ask nothing, the same card twice, words to read
before each answer. Seeded lives, before and after:

| | before | after |
| --- | --- | --- |
| years that ask nothing | 1.9% (only at 1 and 2 years old) | the same |
| cards a year | 3.1 | 2.9 |
| years with five cards or more | 12.4% | 7.6% |
| cards over 330 letters | 9.3% | 4.7%, then shorter again |
| a Gate's card | about 700 letters | about 300 |
| the same card dealt twice in a life | not measured apart | 0.2% |

Nothing was dull because a year was empty; it was the reading. A Gate's card now says who called, the
one warning that matters, and the name of the place inside.
