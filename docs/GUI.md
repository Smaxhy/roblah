# The GUI: one visual system

What every screen is made of. The code is `client/UI/Theme.luau` (tokens) and `client/UI/Kit.luau`
(parts). A new screen uses these parts and nothing else: no colours of its own, no new button.

Written after rendering every screen of the Skyline build on a computer, a tablet and a phone
(`tools/ui/screens`). What was wrong there: every box was navy with a glowing blue edge and four
bright corner brackets, so nothing was more important than anything else; boxes sat in boxes; each
panel had its own colour (orange Forge, gold Association, blue News, green Residences); the same
tab was called PEOPLE on the bar and BONDS in the panel; skills in a fight were two letters.

## The look in one line

Graphite panels, thin silver keylines, **one accent**: your class's colour. Everything else is grey.

## Colour

| Token (`Theme.colors`) | Value | Used for |
|---|---|---|
| `shade` | 8 9 11 | behind everything, scrims |
| `panelLo` | 16 18 21 | wells: a bar's track, an input, a picture's ground |
| `panel` | 23 25 29 | a panel |
| `panelHi` | 35 38 44 | a row or a secondary button on a panel |
| `stroke` | 66 71 80 | a keyline |
| `strokeHi` | 176 184 196 | silver: a selected or focused edge |
| `text` / `sub` / `faint` | 242 / 178 / 128 | what matters / what explains / what can wait |
| `accent` (`Hi`, `Lo`) | your class | the one main action, the selected tab, your level |
| `good` `bad` `money` | green, red, gold | a change, a danger, won. Never decoration |

**The accent.** Before you awaken it is silver. When you get a class the interface takes its colour:
Fighter orange, Mage blue, Assassin violet, Tanker gold, Ranger green, Healer mint
(`Theme.setClass`, which retints what is already on screen). Rank colours stay on rank badges only.
Rarity colours stay on the item's own mark and name only.

Never by colour alone: a rank has its letter, a class its icon, a warning its icon and word.

## Type

Titillium Web for names, numbers and buttons. Gotham for sentences.

| Size (`Theme.type`) | px | Used for |
|---|---|---|
| `hero` | 34 | a name at birth, a rank on Rank Day |
| `title` | 22 | a window's title, your name |
| `head` | 17 | a card's title, a button |
| `body` | 14 | sentences, a row's title |
| `small` | 12 | captions, section labels, chips. Nothing is smaller. In a fight on a computer it is 13 |

Capitals only for section labels, buttons and tags. Never a sentence.

## Space

`Theme.space`: 4, 8, 12, 16, 24, 32. Inside a panel 16 (12 on a phone). Between rows 8. Between
sections 24. Radius 10 for a panel, 8 for a row or a button, full for a pill or a bar.
Button heights 36 small, 44 normal, 56 big, 72 the year. A thing you tap is never under 44 on a phone.

## The parts

| Part | Kit | Rule |
|---|---|---|
| Window | `Kit.window{ parent, name, title, sub, onClose }` | the only frame with a title. Dims what is behind it. The X is top right. |
| Panel | `Kit.panel` | graphite, one keyline, no brackets, no glow |
| Section | `Kit.section(parent, "TITLE", order)` | a label on the panel itself, **not another box** |
| Row | `Kit.row{ parent, icon, title, sub, value, onClick, danger }` | one fill, no edge. A chevron only when it opens something |
| Button | `Kit.button{ style = "primary" / "secondary" / "ghost" / "danger" }` | **one primary on a screen**, filled with the accent, dark words |
| Item | `Kit.itemTile{ item colour, letter, note, warn, onClick }` | a square with the item's own picture (`ItemPreview.lazy`), its grade in the corner, a red ! when your stats are too low |
| Parts of a page | `Kit.segments{ items, at, onPick }` | two to five words on one dark strip, under the tabs. Never a second row of tabs |
| Tabs | `Kit.tabs` | words on a line; the one you are on is bright with an accent line under it |
| Bar | `Kit.bar{ value, color, height, ghost }` | 5 to 14 px tall; in a fight the pale part is what was just lost |
| Chip | `Kit.chip` | a word in its colour on a tint of it, no edge |
| Empty | `Kit.empty(parent, "...")` | one grey line that says how to fill it |
| Icons | `UI/Emblem`, `HunterUi.classIcon` | drawn, one colour, 16, 20 or 24 px. No plate behind them |

A box never holds a box with an edge. Inside a panel things are told apart by space, then by fill.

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

Walking the city shows three small buttons in the top right corner, level with Roblox's own: **Map**,
**Bag**, **Menu** (P, B, M; right on a pad's D-pad for the menu), and **Party** while you are in one.
Everything else is one press further, in `client/UI/CityMenu.luau`:

| Page | What is on it |
| --- | --- |
| Hunter | bag and gear, moves, skill tree, class, ride |
| City | map, taxi and ferry, home and guild, hunter work, city stories, city battles, help someone |
| Friends | party, trade and team up, invite friends |
| System | settings, keys and camera, leave the city, main menu |

To add something, give it a row in `CityMenu.PLACES` and `CityMenu.ORDER` and call `place(id, fn)` in
`client/HunterLive.luau`. Do not add a button to the screen. A battle that is on now (a street war, a
siege) is one prompt under the top bar, placed by `client/HudSlots.luau`.

**In a fight** the same key opens a small version at the side: what to do now, who is with you and how
they stand, potion, gear, moves, keys, settings, and the way out. It dims the fight a little and
takes no input from it. Your next blow, move or dash closes it, and so does a hit of 12% of your
Health or more.

## The life screen

The year's story is the page. Everything else is one line, or one tap away.

- **Who you are**: name, class with its mark, rank, money. Then `UI/LifeStrip.luau`: **Job, Home,
  Family, Mood**, four facts read from the life. Each opens its page; Mood reads itself out. On a phone
  they are one row under your name.
- **The year**: an age header, then what happened as cards. This year's cards say what happened in a
  sentence or two (a tap reads all of it) and what it gave. When the next year starts they fold to
  their titles, quieter.
- **The next goal** is one line over the year, with its reward.
- **Two buttons**: the year (the big one, in the accent) and the way into the city, with what waits
  there under it.
- **A card to decide** covers the year until you answer: the picture, the title, what happened, then
  up to four rows with what each may give and its odds.

A new page about the life (Memories, a chapter) is a row in GOALS or MORE, not a button on the screen.

## The Gear page

`UI/GearPage.luau`, five parts on one strip: **Worn, Bag, Sets, Skills, Shops**. Worn: you in the
middle, what you wear around you, the piece you picked in full beside it (under it on a phone): its
picture, what it gives, what it needs of your stats and what you have, and one button. Bag: pictures,
sorted by weapons, armour and worn pieces.

## Notices: what comes up by itself

One queue decides it, `src/client/Notices.luau`; `UI/Alerts` draws the one small card. No screen
draws a banner, a toast or a pop-up of its own (`tests/notices_check` looks for them).

- Outside a fight: one small card at a time, at the top, with a short gap between two.
- In a fight: no card. The fight has one line of its own (a phase, a broken guard, "you're down"), the
  most urgent first; a press that did nothing is a small line by the hit counter.
- What you gained is added up and said once: on the results plate, or in one card after the fight. In
  the street, every 20 seconds at most.
- The city's life (a Gate somewhere, a surge, the news) is never on the screen: it is on the News page
  (city menu, or MORE in a life), and a small dot says there is something new.
- The middle of the screen is for four things: death, a rank-up, a class upgrade, a Gate cleared.
- Another player's invitation is a card with Answer and Not now; the question opens when you answer.
- Settings, Notices: All, Important (the default), Quiet (only danger and answers to your presses).

The server sends one table for one happening, on either channel:
`{ notice = { key, level, title, text, tone, ends } }`, and `{ noticeEnd = key }` when it is over.
Levels: `fight`, `important`, `say`, `small`, `news`. The same key is one line with a count.

## Something is happening nearby

The top right line in the city names it and says how far. `LiveEvents` then shows one card with **how
to join** ("follow the light", "hold the crystal with others") until you have a part in it; then it
says your part instead.

## The fight HUD

Middle of the screen empty. Bars are slim lines with nothing on them: the words stand beside the bar.
What a blow took stays pale behind the bar for a moment, then drains. No plate has a box round it unless
you can press it or it is telling you to do something.

- **Top left, you**: your class's mark with your rank on its corner, HP (13 px, 10 on a phone), MP (7 px, 5 on a phone), then dodges
  and potions (on touch those are on their buttons). A Tanker has a guard bar too. The last hit or heal
  shows beside the bar with its sign. Under 30% the bar beats and its number turns red.
- **Under it, the party**. A Healer's current target has a bright edge and the word HEAL.
- **Top middle**: the target, or the boss (name, bar with its phases marked, what it is doing).
- **Top right**: where you are and what to do. In the city, one line: the nearest Gate. The words and
  RESPOND come when you are near it.
- **Bottom middle (keys) or right thumb (touch)**: skills with their icon, key, cost, and a sweep
  that empties like a clock with the seconds on it. FOCUS is a row of small diamonds over them.
- **The control hints** over the skills show for the first 40 seconds of fighting, and again when a key
  changes.
- **Quiet**: seven seconds after the last blow, out in the street, the skills and hints step away; on
  touch ATTACK, DASH and RUN stay. Anything to do with a fight brings them back at once. In a Gate
  nothing ever hides.

A fight in turns (a boss that isn't walked, a duel) is the same style on `client/UI/FightView.luau`:
the same bars, the same rows, one bright button for the usual move.
