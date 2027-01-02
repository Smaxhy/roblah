# The GUI: one visual system

What every screen is made of. The code is `client/UI/Theme.luau` (tokens) and `client/UI/Kit.luau`
(parts). A new screen uses these parts and nothing else: no colours of its own, no new button.

Written after rendering every screen of the Skyline build on a computer, a tablet and a phone
(`tools/ui/screens`). What was wrong there: every box was navy with a glowing blue edge and four
bright corner brackets, so nothing was more important than anything else; boxes sat in boxes; each
panel had its own colour (orange Forge, gold Association, blue News, green Residences); the same
tab was called PEOPLE on the bar and BONDS in the panel; skills in a fight were two letters.

## The look in one line

Navy panels, thin light-blue keylines, **one accent: blue**, on every screen and for every class (the
owner, December 27: "make the main gui color blue"). Everything else is a quieter blue-grey; the life's
own pages have a little colour on their small marks (below).

## Colour

| Token (`Theme.colors`) | Value | Used for |
|---|---|---|
| `shade` | 5 9 20 | behind everything, scrims |
| `panelLo` | 9 16 33 | wells: a bar's track, an input, a picture's ground |
| `panel` | 16 27 52 | a panel (a little lighter at its top: `Kit.depth`) |
| `panelHi` | 30 48 86 | a row or a secondary button on a panel |
| `stroke` | 48 74 124 | a keyline |
| `strokeHi` | 128 176 255 | light blue: a selected or focused edge |
| `text` / `sub` / `faint` | 240 / 172 / 128 | what matters / what explains / what can wait |
| `accent` (`Hi`, `Lo`) | 50 123 248 | the one main action, the selected tab, your level. White words on it |
| `good` `bad` `money` | green, red, gold | a change, a danger, won. Never decoration |

**The accent** is the same blue before and after you awaken. Your class's colour stays on what is about
your class: its badge, its name, its page of the skill tree (`Theme.classColor`). Rank colours stay on
rank badges only. Rarity colours stay on the item's own mark and name only. Mana is a lighter, greener
blue of its own (`Theme.tint.mana`), so a bar is never taken for a button.

The look is on from the first picture: `Theme.luau` puts it on as it loads, before the server has said
which game this is.

Never by colour alone: a rank has its letter, a class its icon, a warning its icon and word.

**A little colour in a life** (the owner, December 27: "try a little more color variation in the bitlife
section too, not too much, just a little"). On the life's own pages each stat and each part of a life has
one quiet colour of its own. `Theme.part(id)` has it, for a stat ("strength"), a part ("home", "work",
"friends") or a drawn icon ("act.house"); a thing without one stays silver.

| Colour | What it is about |
|---|---|
| orange | Strength, training, what you do this year |
| red | Vitality, health, the body, danger |
| teal | Agility, people, friends |
| violet | Intelligence, school, what is in your head |
| rose | Charisma, hobbies |
| green | Luck, home, family |
| gold | work, money, goals |
| blue | being a Hunter, your story |

It goes on **small marks only**: an icon (`Emblem.life`), a stat's thin bar, a dot in the report, the word
over a group (`Kit.section(..., part)`), the line under a tab, the dots left this year. A card in DO has the
colour of the stat it raises most, so it matches that stat's bar on the left. The age over each year has a
breath of `Theme.lifeLight`: childhood warm, the working years cooler. Panels, buttons and sentences never
take it, and neither do the city, a fight, a shop or the title.

**What a colour means** (`Theme.tint`, the same on every screen): red danger or loss, gold won and
rare, green a gain, blue links and the rare, violet the strange, orange effort, teal the city. `Theme.dim` is the
same colour as a dark ground, for a band or a plate. How rare a thing is: `Theme.rarity`.

## Type

Titillium Web for names, numbers and buttons. Gotham for sentences.

| Size (`Theme.type`) | px | Used for |
|---|---|---|
| `hero` | 34 | a name at birth, the biggest number on a page |
| `big` | 28 | a number that is the point of a card |
| `title` | 22 | a window's title, your name |
| `head` | 17 | a card's title, the main button |
| `body` | 14 | sentences, a row's title, a button |
| `label` | 13 | tabs, small buttons, section labels |
| `small` | 12 | captions, chips, keys. Nothing is smaller |

`stage` 48, `giant` 72 and `letter` 120 are for a staged moment only. No other size exists.
Capitals only for section labels, buttons and tags. Never a sentence.

## Space and corners

`Theme.space`: 4, 8, 12, 16, 24, 32. Inside a panel 16 (12 on a phone). Between rows 8. Between
sections 24. Button heights 36 small, 44 normal, 56 big, 72 the year. A thing you tap is never under
44 on a phone.

Corners (`Theme.radius`, `Kit.corner`): 3 a thin bar, 5 a tag, 8 a row or a button, 10 a panel, 12 a
window. That says what a thing is; how round it is drawn is said once, in `Theme.sharp` (12 is drawn
as 6), and `Kit.corner` and `Theme.round(n)` read it, so the whole game has the menu's hard lines.
`Kit.round` for a pill or a circle. An outline is 1 px of light blue, almost clear. There are no
drop shadows: what is above something is lighter than it, and what is behind steps back into the dark.

## The two frames

Every page is one of these, in the middle of the screen (`Kit.FRAME`); on a phone it takes the width.

| Frame | Size at most | For | Behind it |
|---|---|---|---|
| page | 980 by 720 | gear, journal, auction, association, legacy book, news, guilds | in a life nearly black, so nothing of it is left round the page; in the city, dim |
| card | 480 by 620 | a short list, a question, settings of one thing | dim |

(`board`, 1320 by 860, is the skill tree's alone.) The title is top left, 22 px; the X is top right,
40 px; tabs sit on the line under the title. On a computer Backspace closes the top one. A page is
made with `Kit.window{ page = true }`, `HunterUi.modal` or `Sheets.open`; each stands on a plate whose
lower right corner is cut (`Kit.pane`), as on the menu; all three read `Kit.FRAME`
and `Kit.back`, so change it there.

**A window is as tall as what is in it** (`Kit.hug`, in all three): never under four tenths of the
screen, never over its frame, and it moves softly when the page changes. The sizes above are the most
it can be. One that has a second part beside its list keeps its frame.

**Each window has its own place in its head**: a picture and a quiet colour (`Kit.PLACE` says which, by
the window's name or the word over a life's page; `Kit.placeLook` has the colour), so you know where you
are at a glance. The picture is drawn on a phone too, standing still; a device set to Low, or one that
can't keep up, gets the place's sign in its colour (`Graphics.pictures`).

**Nothing is cut through the middle at the foot of a page** (`Kit.foot(page)`, in every frame above
and on the lobby): while a page goes on below, its last 34 px sink into the window's ground.

**A press beside a window closes it** (`Kit.tapOut`), but not in the window's first third of a second:
the second press of a quick double press would shut what the first one opened.

## The parts

| Part | Kit | Rule |
|---|---|---|
| Window | `Kit.window{ parent, name, title, sub, page, onClose }` | the only frame with a title. Dims what is behind it. The X is top right. |
| Panel | `Kit.panel` | navy, one keyline, no brackets, no glow |
| Section | `Kit.section(parent, "TITLE", order)` | a label on the panel itself, **not another box** |
| Row | `Kit.row{ parent, icon, title, sub, value, onClick, danger, selected, boxed }` | no box: a hairline under it, lit when you point at it; the one you are on is filled with a bar at its left. `boxed = true` keeps a fill, for a row alone on a page. A chevron only when it opens something |
| Plate | `Kit.plate(panel, { cut, tint?, accent?, tl? })` | puts a panel on a navy plate with two corners cut (`Kit.cut`): the menu's cards, the life screen's panels. Always solid. `Kit.button{ cut = 12 }` is a button cut the same way; the main button always is |
| Light | `Kit.lit(button, { rest?, clear? })` | what a row or a card says back: its ground comes up under the mouse or a pad, brighter while it is held, and its chevron with it. Never a change of size |
| Main button | `Kit.button{ style = "primary" }` | **one on a screen**, filled with the accent, dark words. In a list only what is ready to give you something has it (HAND IN) |
| Normal button | `Kit.button{}` | lighter navy, white words |
| Quiet button | `Kit.button{ style = "ghost" }` | back, not now |
| Danger button | `Kit.button{ style = "danger" }` | red ground, light red words |
| Locked button | `Kit.button{ locked = "Level 20" }` | dark, a small lock and what it needs; a press says no and nothing runs |
| Close | `Kit.closeButton(parent, fn)` | the X of every frame |
| Item | `Kit.itemTile{ item colour, letter, note, warn, onClick }` | a square with the item's own picture (`ItemPreview.lazy`), its grade in the corner, a red ! when your stats are too low |
| Parts of a page | `Kit.segments{ items, at, onPick }` | two to five words on one dark strip, under the tabs. Never a second row of tabs |
| Entry | `HunterUi.entry{ seal, title, sub, foot, value, on, onClick }` | something to earn or find: its picture on a seal (`HunterUi.seal`: a rank, a number, an icon, or the item), its name, one line, what it pays. A list shows what you have and the next eight; `HunterUi.more` shows the rest |
| Cards | `Kit.deals(parent, order, items, { cols, least, even })` | a list of things to do, buy or take: a picture, a title of a few words, one short line, what it pays as chips, one button (or `state`, the few words that say why not). As many side by side as fit. A long line takes a second row: **no card ends in "..."**. What stops you from all of them is said once, on top, and then none has a button |
| Tiles | `Kit.tiles(parent, order, { { icon, value, label } })` | what you have or get, as numbers: a sign, a big word, what it means |
| Tabs | `Kit.tabs` | words on a line; the one you are on is bright with an accent line under it |
| Bar | `Kit.bar{ value, color, height, ghost }` | 5 to 14 px tall; in a fight the pale part is what was just lost |
| Chip | `Kit.chip` | a word in its colour on a tint of it, no edge |
| Empty | `Kit.empty(parent, "Your bids go here.", order, "market")` | one short line that says what goes here, and one button that gets the first: a way (`UI/Ways`: gate, shop, market, guild, party, invite, year, do), `{ "Words", fn }`, or `{ see = "Name" }` for a button already on the page |
| A player | `Kit.who{ id, name, size, ring }` | their Roblox picture, round; the first letter of their name until it is there |
| Someone asks you | `Kit.question{ who, title, sub, yes, no }` | the only card with an accent edge: their face, what they want, yes and no side by side |
| No answer | `Kit.again(parent, "...", order, onClick)` | what didn't load, and TRY AGAIN. A window waiting on the server says "Loading..." at once and is never blank |
| A guild's logo | `GuildLogo.draw(parent, logo, { size, position })` (shared/Hunter/GuildLogo) | wherever a player's guild is named. Five preset ids, checked with `GuildLogo.ok`; never a picture |
| Icons | `UI/Emblem`, `HunterUi.classIcon` | drawn, one colour, 16, 20 or 24 px. No plate behind them |

A box never holds a box with an edge. Inside a panel things are told apart by space, then by fill.

**Nothing of its own.** `lune run tests/theme_check` reads every screen's source (it takes a second)
and fails on a colour, a text size or a corner that isn't in Theme. `-- theme_check -- Name` lists one
file's. What paints the world or a picture is left out; a line that really needs its own colour ends in
`-- art: why`.

## Touch

Every button answers in the same frame, whatever made it (`UI/Motion`; `UiSounds` gives it to a button
that was made without it): it sinks as the finger lands, its edges move 4 px whatever its size, and it
comes back with one small bounce. A light runs out from where it was touched. A phone and a pad also
tap back. Settings, Motion, Reduced: no movement at all, only the colour. `UiPress = "none"` on a
button turns it off (the attack button has its own).

## Sounds

One small family (`client/UiSounds`), by what it means. Made only of Roblox's own interface sounds and
its licensed library; every id is checked in docs/SFX.md.

| Say | When |
|---|---|
| `tap` | a press (every button, by itself) |
| `open` `close` `tab` | a page, a tab |
| `confirm` | the main button |
| `cant` | a press that did nothing, a locked button |
| `year` | a year has passed |
| `money` | won came in |
| `statUp` `loss` | a stat went up; something was lost |
| `unlock` | something new is yours |
| `rankUp` | a rank |

`Motion.sound("money")` plays one. Each is a little different in pitch every time. **Never two at
once**: a tap isn't played over a rank-up, and a rank-up fades a tap out (`UiSounds.WEIGHT`). Their
loudness is Settings, Button and menu sounds.

## Motion

| Token (`Theme.motion`) | Seconds | Used for |
|---|---|---|
| `tap` | 0.08 | a press |
| `quick` | 0.14 | hover, a tab, a colour |
| `panel` | 0.18 | a panel opening. Closing takes 0.12 |
| `bar` | 0.35 | a bar moving |
| `moment` | 1.4 | a staged moment, to its readable hold |

An ordinary panel just opens: it fades and settles from 98%. Only a **moment** is staged, and there
are eight: awakening, Rank Day, a rank up, a class or subclass, loot, a title, birth, death.
All of them use one stage (`UI/Moments.luau`) with one order:

1. **Cue** 0 to 0.35 s: the screen dims, a broken ring gathers in the moment's colour.
2. **Hit** 0.35 to 0.5: a thin bright line crosses the screen, one ring leaves.
3. **Assemble** 0.5 to 1.1: the badge, then the title, then the words, then what you gained.
4. **Settle**: still, readable, waits for a tap (or leaves by itself when it is small).
5. **Exit** 0.2: it closes faster than it opened.

Any tap or key during 1 to 3 jumps to 4. With reduced motion there is only a fade to 4, no line, no
rings, no travel.

## The city and its one menu

The top right corner, level with Roblox's own buttons, has four: **MY LIFE** with the character's own
face and age, then **Map**, **Bag** and **Menu** (N, P, B, M; on a pad LT and right for My life, right
for the menu). In a Gate: My life, Bag, Menu.

**MY LIFE** is one press from the city to the life screen: no menu, no question. In a fight one line says
why not and for how long. Inside a Gate it asks once (LEAVE, AND BACK TO MY LIFE); after a Gate it goes at once. It is on the results page after a Gate and
at your own front door too. ENTER CITY on the life screen puts you back where you were standing.

**The left side is yours alone**: your bars in one block, and under them your party when you are in one
(two thin rows, whoever needs you first, and "+2 more"). Everything that goes on in the city shares ONE
LINE at the top right under the Gate's card (`Kit.cityLine`, placed and chosen by `client/HudSlots.luau`):
a battle you are in, a guild war's score, the job you took, the city's event. One at a time; a new event
has it for its first 12 seconds. Pressed, a job opens the work board, an event opens its card.

Everything else is one press further, in `client/UI/CityMenu.luau`: ten entries, the most used first.

| Entry | What is behind it |
| --- | --- |
| Bag and gear | the Gear page |
| Class and skills | tabs: Class, Skill tree, Moves (U, J, K open them too) |
| Map | the places, and Taxi and ferry, Home and guild, Nearest Gate |
| Friends | tabs: Party, Players here, Invite |
| Hunter work | jobs, the Big Hunt |
| Stories and battles | city stories; street war, defend the city |
| Ride, News, Settings, Main menu | keys and camera are in Settings |

Windows that belong together share a row of tabs (`UI/PageTabs.luau`) instead of a row each in the menu.
To add something, first look for the entry it belongs behind. A new entry needs an old one to go. It is a
row in `CityMenu.PLACES` and `CityMenu.ORDER`, and `place(id, fn)` in `client/HunterLive.luau`.

**In a fight** the same key opens a small version at the side: what to do now, who is with you and how
they stand, potion, gear, moves, keys, settings, and the way out. It dims the fight a little and
takes no input from it. Your next blow, move or dash closes it, and so does a hit of 12% of your
Health or more.

## The life screen

The year's story is the page. Everything else is one line, or one tap away.

- **Behind it: nothing painted.** `UI/Ground`: a dark wall, a floor, one soft light behind your Hunter
  (your rank's colour, faint). The title and the loading screen stand on the same. No drawn city, no
  houses, no sky: the real city is outside, in 3D.
- **Your Hunter stands on the card with your name**, large, its feet on the card's top edge. That edge is
  the light of your rank. The panels are plates with cut corners, as on the menu; their rows have no
  boxes, a thin line parts them.

- **Who you are**: name, class with its mark, rank, age, money. Then `UI/LifeStrip.luau`: **Mood**
  (a tap reads all of it) and **Comes first**, or the one bar that is slipping (opens "Your life").
- **Three stats**: Health and the two your class fights with; before a class, the two that are highest.
  ALL STATS under them shows the rest, FEWER puts them away.
- **The year**: an age header, then what happened as cards. This year's cards say what happened in a
  sentence or two (a tap reads all of it) and what it gave. When the next year starts they fold to
  their titles, quieter.
- **The next goal** is one line over the year, with its reward.
- **Two buttons**: the year (the big one, in the accent) and the way into the city, with what waits
  there under it.
- **A card that matters** (`special` on its event, `client/UI/SpecialCard.luau`) is another kind of card:
  a small roof on its top edge with a crest and one word (YOUR STORY, TURNING POINT, FAMILY, FAREWELL,
  ONCE IN A LIFE, THE CROWN), a second line round it with a light that goes round on it and a glow that
  breathes slowly, its own way in (the light opens first, then the card) and its own sound. A colour a
  kind, from `Theme.tint`: blue, orange, green, silver, gold, violet. All of it stands outside the card,
  so it never lies on a word or a choice; a farewell is pale and slow. `tests/special_card_check`.
- **A card you play** (`play` on its event, `client/UI/PlayedCard.luau`) is drawn inside the card, and says
  in its band what it is: TALK, QUICK, LOOK AROUND, YOUR HANDS or WHO FIRST. The answers stay the rows
  they always are. A clock stands still while something covers the card and can be switched off in
  Settings; "Let it play out" does the hands for you. `tests/played_card_check pc|phone`.
- **In the street** (`client/StreetMark.luau`): a round blue mark with a "!" over somebody who has a story for
  you, for your eyes only. Their card comes up over the walk (`HunterLive.cardLayer`), and what came of it
  is said in the city's own window (`TalkBox.tell`). States `play-street`, `play-street-2`, `play-street-mark`.
- **A card to decide** covers the year until you answer: the picture, the title, what happened, then
  up to four rows with what each may give and its odds.

A new page about the life (Memories, a chapter) is a row in GOALS or MORE, not a button on the screen.

## The Gear page

`UI/GearPage.luau`, five parts on one strip: **Worn, Bag, Sets, Skills, Shops**. Worn: you in the
middle, your name and class over the picture and your stats under it (nothing lies on you), what you wear around you, the piece you picked in full beside it (under it on a phone): its
picture, what it gives, what it needs of your stats and what you have, and one button. Bag: pictures,
sorted by weapons, armor and worn pieces.

Nobody has to come here to put on what they just got: wherever the game hands you a piece of gear there is an
EQUIP on that very screen (`UI/PutOn.luau`), and it says ON YOU once it is. Blue when it beats yours, quiet when
yours is better, not there at all when you can't use it.

## The order of the screen

`client/UI/Layers.luau` owns who has the screen, so two windows are never on it together. Back to front:

| Kind | What | Who hides it |
| --- | --- | --- |
| (none) | bars, the one line, the corner, pills | nothing hides them; they are under everything |
| menu, panel, full | a window: menu, map, bag, class, boards | the newest one; a question, results, a scene, the mod menu |
| card | a decision in your life | results and scenes |
| ask | a question over any of them (leave the Gate?) | results, scenes, the mod menu |
| results | what a Gate gave | scenes |
| scene | a cutscene, Rank Day, YOU FELL | nothing |
| mod | the mod menu, a tool | nothing. Windows step aside for it; a card, results or a scene go on under it |

What is covered is hidden and comes back. `Kit.window`, `HunterUi.modal`, Sheets, Prompt and EventCard
register themselves; a window made by hand calls `Layers.open` or `Layers.toggle`. Backspace and B close
the one on top. An answer to a press is a slim line beside the window, never a second window.
A card that comes while you walk the city waits in your life: MY LIFE has a dot, the mod menu's answer
says so. `tests/layers_check` opens every pair; `tests/press_check` presses every button of every screen.

BACK TO MY LIFE is the one filled button of the walked city: in sight in the city, in a Gate, in a fight
and over every window.

## The first time

One short line, at the thing it speaks of (`UI/FirstTips`): a year, the licence, the city (MY LIFE), a Gate,
a fight, a skill point, the forge. One at a time, never over a window, never while a boss is
awake before you out in the world, gone when you have done it, once an account, off in Settings. HOW TO PLAY (`UI/HowTo`) is six pictures
with one line each; the long pages stay in the Guide.

## Notices: what comes up by itself

One queue decides it, `src/client/Notices.luau`; `UI/Alerts` draws the one small card. No screen
draws a banner, a toast or a pop-up of its own (`tests/notices_check` looks for them).

- Outside a fight: one small card at a time, at the top, with a short gap between two.
- Your life: on a wide screen the card has the strip over the panels; on a phone it has room of its own
  under NEXT GOAL, and the log steps down for as long as it is there (`Hud:roomForAlert`). It never lies
  on your name, your age or your money.
- In a fight: no card. The fight has one line of its own (a phase, a broken guard, "you're down"), the
  most urgent first; a press that did nothing is a small line by the hit counter.
- **What to do about what is in front of you** ("He is open: strike!", "Get behind it.") is level `how`: in a
  fight it is the fight's one line, out of one a plain word. Send it from the server as
  `{ toast = text, toastHow = true }`; a plain `toast` is let go in a fight, so never use that for a hint.
- What you gained is added up and said once: on the results plate, or in one card after the fight. In
  the street, every 20 seconds at most.
- **What a Gate gives you** is seen three times. In there, each pickup is one small line at the left under
  the party (`UI/Pickups`: picture, name, how many; the same thing adds to its line; gone after 3.4 s, no
  sound), with the sum so far in the Gate's corner plate. At the end, the results plate, once GATE CLEARED
  has left the screen, counted again whenever more comes in. Outside, WHAT YOU GOT (`UI/GateCard`):
  however you left (cleared, walked out, lost and lived, straight into the next Gate, out of a group that
  fights on), until you press OK. Only a plate you closed yourself, with nothing new since, is not said
  again. All of it is what your life holds now less what it held going in (`server/HunterLive/ClearHaul`),
  so nothing can be missed and nothing is added up twice. A picture that fails leaves the same facts in
  words.
- **Everything you open says what was in it**, in one and the same pop-up (`UI/ChestPop`, through
  `Notices.opened`): hall chests, the boss's hoard, the rare caches, weapon boxes, a find in a crystal, an
  island's chests and pay-out, first pick after a hunt, event prizes, gift codes, the day's three goals. The
  server counts the bag before and after (`server/Opened`, `shared/Hunter/Opened`) and sends it as the lid
  goes. Safe: near the middle, a bit above, the best of it big on its rank's colour, one line, EQUIP when it
  beats what you wear, the rest and the numbers under it; a press closes it, or 5 to 9 seconds. In a fight, a
  monster within 60 studs, a scene or a plate: one small line high up (`HudSlots.prize`), 2.5 seconds, only
  EQUIP takes a press. The next chest joins the one that is up. The small lines at the side are for what you
  pick off the floor; nothing is said in both. (`tests/chest_popup_check` opens each kind.)
- The city's life (a Gate somewhere, a surge, the news) is never on the screen: it is on the News page
  (city menu, or MORE in a life), and a small dot says there is something new.
- The middle of the screen is for five things: death, a rank-up, a class upgrade, a Gate cleared, and what you put away years ago and waited for (nine birthdays of a life).
- Another player's invitation is a card with Answer and Not now; the question opens when you answer.
- Settings, Notices: All, Important (the default), Quiet (only danger and answers to your presses).

The server sends one table for one happening, on either channel:
`{ notice = { key, level, title, text, tone, ends } }`, and `{ noticeEnd = key }` when it is over.
Levels: `fight`, `important`, `say`, `small`, `news`. The same key is one line with a count.

## Something is happening nearby

The one line at the top right names it, says how far and how long. Pressed, `LiveEvents` opens its card
under it with **how to join** ("follow the light", "hold the crystal with others") until you have a part
in it; then it says your part instead.

## The fight HUD

Middle of the screen empty. Bars are slim lines with nothing on them: the words stand beside the bar.
What a blow took stays pale behind the bar for a moment, then drains. No plate has a box round it unless
you can press it or it is telling you to do something.

- **Top left, you**: your class's mark with your rank on its corner, HP (15 px, 11 on a phone, a notch at each quarter), MP (7 px, 5 on a phone), then dodges
  and potions (on touch those are on their buttons). A Tanker has a guard bar too. The last hit or heal
  shows beside the bar with its sign. Under 30% the bar beats and its number turns red.
- **Under it, the party**, two thin rows and how many more. A Healer's current target has a bright edge and the word HEAL.
- **Top middle**: the target, or the boss (name, bar with its phases marked, what it is doing).
- **In a Red Gate's forest**: two numbers side by side, the time to stay alive and the bosses dead, "or"
  between them. On a phone with a boss up they move into the boss's line.
- **Top right**: where you are and what to do, and in a Gate what you have from it so far, small. In the city, one line: the nearest Gate. The words and
  RESPOND come when you are near it.
- **Bottom middle (keys) or right thumb (touch)**: skills with their icon, key, cost, the light of
  their element up from the foot of the tile, and a sweep
  that empties like a clock with the seconds on it. FOCUS is a row of small diamonds over them.
- **The control hints** over the skills: each goes once you have used it three times. The help key (F1)
  or a changed key brings them back.
- **Quiet**: seven seconds after the last blow, out in the street, the skills and hints step away; on
  touch ATTACK, DASH and RUN stay. Anything to do with a fight brings them back at once. In a Gate
  nothing ever hides.

A fight in turns (a boss that isn't walked, a duel) is the same style on `client/UI/FightView.luau`:
the same bars, the same rows, one bright button for the usual move.

## The four main windows (character, bag, skills, city menu)

- A main window opens with its own place at its head: `Kit.hero` draws the scene from parts behind
  the title (the street for the city menu, the training hall for class and moves, the roofs for the
  skill tree), dark on the side the words are on and sinking into the panel. The scene comes in a
  moment after the window; on the lowest graphics it is a wash of the class's colour.
- Two surfaces and no more: the panel, and cards one step up from it with a fine edge. A card has
  its picture or its mark on a plate, its name, one line, and a number or a key. A card's own colour
  is its rarity, its element or your class, never two of them.
- A move is one row wherever it is (`UI/MoveRow`): its mark, its name, one plain sentence, three words
  at most, and its key. NEXT GOAL is one card: what to do, and a mark for each Gate of "2 of 3".
- What a level gives you to wear or hold is shown as its picture, in the notice and on the Gate's results.
- A weapon's one big number is its power; the buttons stand right under it, over the small print.

## Nothing is ever empty

A brand-new life owns nothing and knows nobody, and opens every window all the same. A page with nothing
on it says **what goes there**, never "Nothing yet", and shows it: the things the list will hold as quiet
cards, each with its picture and how you get it. `UI/Soon.luau` has the cards by name, `Kit.empty(list,
"one line", order, way, "sell")` draws them; two or three with a place behind them come as pictures
(`Kit.pictureCards`). A button is there when it belongs to the window: SEE WHAT'S FOR SALE in the Auction
House, LOOK AT GUILDS under your guild. It knows where you are and how far (`UI/Ways`): with no licence
FIND A GATE is GET MY LICENCE. **+1 YEAR is never a window's button**; it stands on the life's own page.
A window opens on the tab that has something: Guilds on the directory while you have none, the Auction
House on what is for sale, the news of a first year on the world you were born into. A part of a page with nothing in it isn't there at all: no heading over an empty space, no row
of zeros. `tests/empty_ui_check` reads the source for a lone "Nothing yet", then opens every window and
every tab with a life just born, with a licence at twelve, in the city, and with a server that says nothing;
then lays each one out for real and fails when less than half of its height has something in it, or when its words end in "...".

## Never blank, never moving

- A window that asks the server is up at once: `Kit.fetch` (or `Kit.guard` on an old one) says
  Loading, then what came, "nothing here yet" with what to do, or "This didn't load" and TRY AGAIN.
- A frame is measured by Roblox a moment after it is made. Ask `Kit.sizeOf(frame)`, never
  `AbsoluteSize`, when a page chooses its layout as it is built.
- Pointing at a button changes only light: never a size, a place, a scale, an edge's thickness or a
  heavier word, not on the button and not on anything else (a UIScale in a list pushes the
  neighbours). `hover_check` puts the mouse and a pad's focus on every button of the menus and
  measures everything on the screen; `press_check` holds them down.

## The title and main menu

`UI/TitleMenu`, over the picture `UI/TitleArt` draws from frames, over the live place
(`client/TitleStage`) once it stands.
- The picture is there in the first frame: a plain dark ground (`UI/Ground`), one great Gate, and your
  Hunter on a ledge before it, at ease with the weapon in hand (`UI/FigurePose`, which puts the city's own
  poses on a still figure). It fades when the live place is up; if that never comes, it is the title.
- Nobody has lived yet: one dark shape with the Gate's light down its edges, and "Your story starts
  here". A Monarch's Gate has their class's light in it.
- One left edge for the logo, its line, the cards and the list. One big card (`Kit.cut`, corners cut)
  with the one bright end on the screen: CONTINUE, or NEW LIFE. NEW LIFE and MY LIVES under it, then
  the list: an icon and a name, and one bar of light that goes to the word you are on.
- Each card is as high as what is in it. A place with nothing in it yet is a line, not an empty box.
- `Kit.cut(parent, { color, tint?, accent?, cut?, line? })` is the plate.

## The lobby (lives together)

Left: who is in, a row for every open seat (a press asks a friend in; a phone has one line for all of
them), then asking and inviting. Right: what the host decides, two by two or in whole rows, never one
choice alone on the last row. WHERE is ANYWHERE and the countries with their flags; only the picked
country's cities stand under them. Drawing it anew after a choice keeps the place you had scrolled to.
