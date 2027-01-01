# The early and middle game: from birth to B-rank

The owner, 30 December: "focuss more on better and more engaging early / mid game because now we have alot of
end game". No new endgame until this is good.

## What is wrong today (measured: `tests/first_hour_check`, 30 December)

| When | What a new player gets | The trouble |
|---|---|---|
| 0 to 7 min | about 44 cards | you read for seven minutes before you move |
| 7 to 15 min | level 1 to 12 in two Gates | every move slot opens almost at once, none of them has a moment of its own |
| 15 to 35 min | a Gate, then a Gate | each has a goal and turns, but nothing ties one to the next |
| 35 to 60 min | level 40 to 47, still C-rank | three stretches of five minutes with nothing or almost nothing new |

There is plenty in it already: exams for D, C and B, twelve main stories, a rival, missions, street scenes. What is
missing is something that comes back for you, something to choose, and something to do early.

## 1. A childhood you play

You move within 90 seconds of being born. Three short walked moments (40 to 90 seconds each) take the place of cards
before twelve; no weapon, no rank, no power, no Gate to enter: only running, hiding, climbing, helping.

| Age | The moment | What your hands learn | What it leaves |
|---|---|---|---|
| 5 | a game in your own street, with the child who becomes your friend | walk, look, jump | the friend |
| 8 | the siren: a Gate breaks two streets away, get to the shelter | sprint, slide out of the way | who you went back for, who came for you |
| 11 | the night before: a race or a dare with the child who becomes your rival | climb, time a jump | the rival, and one look at the One That Got Away |

Each has at least three versions, so the next life isn't the same. A player who has lived before can press READ IT
INSTEAD. Plain cards before twelve: 28 at most.

## 2. The One That Got Away

Every Hunter's life has one monster of its own. It is the first thing you can't beat: at the end of your second or third
Gate it breaks in, marks you, takes something of yours and leaves. From then on it is somewhere out there.

| Rank | What happens |
|---|---|
| E | the first meeting. Hold on for forty seconds; it leaves with your mark on it and its mark on you |
| D | signs of it in your Gates (claw marks, a torn banner, somebody it left). It strikes once in a hall, and goes at half |
| C | it reaches your life: somebody you know. A choice on a card, and a chase through a Gate |
| B | its den. A film, a real boss fight, and an end you choose. A weapon, a trophy for home, a title, a story told |

It remembers: how you beat it back last time is what it has learned to answer. It talks if it can. It is never stronger
because you are; it has its own strength for each meeting. If it beats you, it takes something you can win back.

## 3. After a Gate you choose

A cleared Gate shows two ways on beside EXIT, each with a sign that says what it is and what it pays, for example:
a rich vein, elites with a weapon of your class, somebody trapped in there who knows you, your rival went in two minutes ago, a hall
nobody has mapped. What you pick is a real Gate with that in it. Never the same pair twice in a row.

## 4. A pace where each thing has its moment

Gate 1 opens the Move slot, Gate 2 the Power slot, Gate 4 the Guard slot, Gate 6 the Ultimate, each with one line, one try on something that
stands still, and a hall made for it. About level 32 after an hour. Never more than four minutes with nothing new up to B-rank.

### What each of the first five is remembered by

The one moment a player would tell a friend about. Nothing else in that Gate may be louder. The mod menu starts each
("The first five Gates"); where it is said in the code: `server/HunterLive/DungeonFirst.luau`.

| Gate | The moment | Where it comes from |
|---|---|---|
| 1 | the boss throws off what it was, then stumbles: E on it is one great blow | `BossSet`, `DungeonLesson.STUMBLE` |
| 2 | a whole heap of them asleep, and R takes it at once; the boss is asleep too | `DungeonLesson` R, `First.THEN` |
| 3 | something far too strong breaks in, takes a thing of yours and goes | `GotAway` (`GotAway.FIRST`) |
| 4 | one winds up a blow that would flatten you, and T turns it back on all of them | `DungeonLesson` T |
| 5 | a ride: the hall is a train, a wagon or a barge, and it leaves with you on it | `DungeonRide`, `First.RIDE` |

### What your class gets that no other does

The moves open one a Gate for everybody alike. In the third Gate the first hall is your class's own: it falls to what only that
class does (`server/HunterLive/DungeonMine.luau`), and "The One That Got Away" waits in the hall behind it. It comes again now and then,
four Gates later at the soonest. Left alone it is a fight like any other: nothing stays shut and nobody is punished.

| Class | Its hall | What it asks of you |
|---|---|---|
| Fighter | Shields up: each hides in a shield | the last blow of a string breaks one, and its pieces hit the rest |
| Assassin | Backs turned: they stand watch and haven't seen you | one blow from behind, and nobody hears it |
| Ranger | A long way off: they come slowly | hit one three times from afar, and it bursts into the rest |
| Mage | Three dark stones | each new move lights one; all three lit, the whole hall goes off |
| Tanker | Behind your back: two people hide in there | whoever you strike leaves them alone; the fewer blows they took, the more they give you |
| Healer | Not gone yet: a Hunter lies on the floor | heal them, and they fight beside you to the end of the Gate |
| Gravecaller | An old grave, in the first Gate after you become one | raise what fell there long ago |

`tests/class_hall_check` plays each of them. The mod menu starts any of them (Gates, "What happens in a hall").

## 5. The road from birth to B-rank, ten minutes at a time

Every ten minutes bring something new of at least three kinds: a place, a foe, a move, a choice, a person. (One more Gate
with its own foes is two of them, and not enough.) And in each of them a choice, somebody new, and a thing to want. It is built from what the
game has: no kind of Gate twice, four lands that your own people send you to (the sky, Jeju, the steppe, Kettlehorn), a power to
keep at levels 15, 25, 35 and 45, a beast at 20, and whoever got away, back for somebody of yours soon after C-rank.

## Checks

`tests/mid_road_check` (the road, ten minutes at a time), `tests/road_out_check` (the lands), `tests/first_hour_check` (cards to the license, the slots' Gates, the longest wait), `tests/childhood_check`,
`tests/got_away_check`, `tests/ways_on_check`.
