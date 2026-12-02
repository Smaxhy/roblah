# GUI research: the combat HUD, the stat menu and the event card

BitLeveling became a real-time action game inside a life-sim: a raid card's GO IN puts your own
R6 character in a dungeon built from parts, and you fight it yourself. This is what was read
before the HUD was rebuilt, what each source does well, and the decisions that follow. The last
section maps every piece of the shipped HUD back to a decision.

## How this was researched, and its limits

- Done with web search on 2026-12-02. The session's network only let search results through:
  opening the pages themselves was refused for every host tried (create.roblox.com,
  devforum.roblox.com, developer.apple.com, learn.microsoft.com, gamedeveloper.com,
  gameaccessibilityguidelines.com, superjumpmagazine.com). So every source below was read as
  the extract the search returned, not as the full page. Where a number matters and could not
  be confirmed that way, it says so.
- Layouts of the commercial games are described from those extracts plus how the games are
  widely known to look. Nothing here was measured from a screenshot.
- Nothing could be tried in Roblox Studio or on a device in this environment. Sizes that depend
  on Roblox's own touch controls come from the documented behaviour and are kept in one table
  in `client/UI/CombatHud.luau` so they are easy to correct after a first real run.

## What was read

### Roblox's own guidance

| Source | What it says | What we take from it |
|---|---|---|
| [ScreenInsets](https://create.roblox.com/docs/reference/engine/enums/ScreenInsets), [ScreenGui](https://create.roblox.com/docs/reference/engine/classes/ScreenGui), [On-screen containers](https://create.roblox.com/docs/ui/on-screen-containers) | `CoreUISafeInsets` (the default) keeps a ScreenGui's contents clear of the top bar buttons and of device cut-outs; `DeviceSafeInsets` avoids cut-outs only; `None` ignores both and is for backgrounds. | The HUD's controls live in a `CoreUISafeInsets` ScreenGui. Only full-screen washes (the hurt vignette, the moment banners' shade) ignore insets. |
| [Position and size UI objects](https://create.roblox.com/docs/ui/position-and-size) | On mobile the default controls take the bottom-left and bottom-right corners: don't put important info or virtual buttons there. Most mobile players use two thumbs, one on the thumbstick and one on the jump button. A button 40% down a tablet is hard to reach. | No move pad of our own. Our buttons are placed round the jump button, inside the right thumb's arc, and nothing interactive sits in the thumbstick's corner. |
| [Wireframe your layouts](https://create.roblox.com/docs/tutorials/curriculums/user-interface-design/wireframe-your-layouts) | Block the layout in with Roblox's core and touch controls drawn first; put interactive elements near where thumbs rest; order elements by importance (visual hierarchy). | The layout was drawn as zones first (see "The zones"), with Roblox's own controls as fixed obstacles. |
| [UI and UX design](https://create.roblox.com/docs/production/game-design/ui-ux-design) | Show the most significant information first; a consistent visual language tells the player an element's purpose and state at a glance; even slight motion makes an element stand out among static ones. | One colour per meaning across every screen; motion is spent only on what changed (a bar that lost Health, a move that came back, a blow about to land). |
| [Mobile input](https://create.roblox.com/docs/scripting/input/mobile-input), [ContextActionService](https://create.roblox.com/docs/reference/engine/classes/ContextActionService) | Bind an action when the player enters a context and unbind it when they leave; one handler can serve a key, a gamepad button and a touch button. Over half of Roblox sessions are on mobile. | One action table (`attack`, `heavy`, `dodge`, `block`, `potion`, `lock`, the five moves) with a key, a gamepad button and a touch button each; bound only while walking. Phone first. |
| [Input](https://create.roblox.com/docs/input), [PreferredInput announcement](https://devforum.roblox.com/t/full-release-introducing-preferredinput-and-improved-touch-capabilities/3750890) | `UserInputService.PreferredInput` reports the kind of input the player last used (touch, keyboard and mouse, gamepad), so UI can adapt without guessing from the device. | The HUD switches its bind labels and its touch buttons on the input in use, not on the device: a phone with a controller gets the controller's glyphs and no thumb buttons. |
| [Console guidelines](https://create.roblox.com/docs/production/publishing/console-guidelines) | Keep key UI inside the TV-safe area; show button icons that match the player's device (`UserInputService:GetImageForKeyCode`, `InputActionLabel`); directional selection and the virtual cursor are built in. | Bind labels are drawn as text glyphs ("RB", "LT+X") so nothing depends on an image; the HUD keeps a margin from every edge. |
| [Size modifiers and constraints](https://create.roblox.com/docs/ui/size-modifiers), [Designing UI: tips](https://devforum.roblox.com/t/3074034) | Scale for position, constraints for shape; `UIStroke` thickness is always in pixels. | Panels are anchored to screen edges by Scale and sized in pixels under one `UIScale`, so text stays a readable size on every screen and nothing drifts. |
| DevForum: [thumbstick covers the left of the screen](https://devforum.roblox.com/t/mobile-navigation-thumbstick-covers-important-game-uis/205611), [moving the default buttons](https://devforum.roblox.com/t/how-do-i-reposition-default-mobile-buttons/823065), [ability buttons](https://devforum.roblox.com/t/ability-buttons/3473321), [GetGuiInset is zero on the first frame](https://devforum.roblox.com/t/guiservicegetguiinset-returns-0-0-0-0-for-the-first-frame-of-the-game-with-new-topbar-ui/2973508) | The dynamic thumbstick takes roughly the left 20-25% (and more) of the screen; the default buttons can't reliably be moved, so custom UI works round them; ability buttons go round the jump button; the inset can read zero at first. | Confirms the layout above. The HUD never reads the inset: the safe-inset ScreenGui does it. |

### Platform and accessibility guidance

| Source | What it says | What we take from it |
|---|---|---|
| [Apple HIG: game controls](https://developer.apple.com/design/human-interface-guidelines/game-controls) | Put frequently used buttons near the thumb; keep them out of the regions where players expect movement and camera input; put secondary controls such as menus at the top; let a thumbstick appear where the thumb lands. | The same split: fight buttons under the right thumb, the tracker and the way out at the top, movement left to Roblox's thumbstick. |
| Touch target sizes ([Apple's 44 pt, Google's 48 dp with 8 dp between](https://developer.apple.com/design/human-interface-guidelines/game-controls), and an [ARPG interaction study](https://arxiv.org/pdf/2110.08753) citing 11 mm for one thumb) | 44 to 48 logical pixels is a floor, not a target; spacing matters as much as size. | No touch button is smaller than 48 px, the ones pressed in a panic (attack, dodge) are 62 to 84, and neighbours never touch. |
| [Game Accessibility Guidelines](https://gameaccessibilityguidelines.com/), [Unity: accessibility basics](https://unity.com/blog/video-game-accessibility-basics) | No essential information by colour alone; contrast of at least 4.5:1 for standard text and 3:1 for large text; a readable default text size. | Every colour-coded thing also has a shape, a word or a position (see decision 6). Text on the HUD is white or near-white on near-black plates. |
| [Xbox Accessibility Guidelines 101 (text) and 102 (contrast)](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/101) | Minimum default text sizes are set per platform (the exact figures could not be opened here); 4.5:1 and 3:1 contrast apply during play too, not only in menus. | Nothing on the HUD is set below 11 px, numbers the player reads mid-fight are 13 px or more, and the whole HUD scales with the game's text-size setting. |

### How other action games lay it out

| Game | What it does well | Taken | Not taken |
|---|---|---|---|
| **Solo Leveling: Arise** ([key list](https://support.bluestacks.com/hc/en-us/articles/26704695204493-Key-controls-for-Solo-Leveling-Arise-on-BlueStacks-5), [controls](https://www.destructoid.com/complete-solo-leveling-arise-overdrive-controls-for-pc-and-controller), [review](https://www.siliconera.com/review-solo-leveling-arise-presentation-impresses/)) | A small fixed set: basic attack, evade, two basic skills, two weapon skills, an ultimate, a QTE that only appears when it can be used. Timed attacks with a short window pay off hugely. With a controller the virtual stick disappears and the face buttons take over the icons. | The System-window look is this world's own. One attack, one evade, a few moves, an ultimate set apart. A timed block (the parry) is shown only as a result, not as a prompt to chase. | Auto-play, per-teammate ultimates. |
| **Zenless Zone Zero** ([perfect dodge](https://www.oneesports.gg/zenless-zone-zero/perfect-dodge-zzz-guide/), [the flashes](https://www.oneesports.gg/zenless-zone-zero/orange-flashes-red-flashes/), [the ultimate's number](https://game8.co/games/Zenless-Zone-Zero/archives/435747), [controller UI](https://game8.co/games/Zenless-Zone-Zero/archives/460393)) | One cue for "react now": a gold flash on the enemy just before a blow that can be answered, a red one for a blow that can't. Dodge has two charges before a short cooldown. The ultimate button lights up when its gauge is full. The combat UI rearranges itself for a controller. | Two colours of warning with two meanings (orange: dodge or block it; red: it can't be blocked). Dodge charges drawn as pips. The ultimate slot looks different and glows when ready. | Team swapping, chain attacks. |
| **Genshin Impact** ([UI staples](https://uxdesign.cc/5-videogame-ui-staples-and-how-to-use-them-2646ab3f9d09), [mobile UI review](https://pixune.com/blog/best-examples-mobile-game-ui-design/)) | Damage numbers are coloured by element, so the player learns what hit without reading. A complex RPG stays uncluttered in the field: the fight keeps a handful of buttons bottom-right and the party down the right edge. | Damage numbers take the colour of what dealt them (the weapon's element, a move's element), crits are bigger, damage to you is a different colour and place. Party frames at a screen edge. | Element reactions text. |
| **Wuthering Waves** ([the gauges](https://primagames.com/gaming/wuthering-waves-energy-types-explained-concerto-resonance-liberation-special), [Concerto](https://dotesports.com/wuthering-waves/news/wuthering-waves-what-is-concerto-energy-explained)) | Every resource a character spends sits right above their Health, in one stack, so one glance reads all of it. | Health, MP, dodge charges and potions are one stack in one place. | Three separate energies. |
| **Elden Ring** ([UX and UI](https://uxdesign.cc/the-ux-and-ui-of-elden-ring-42036ad0e24c), [Kotaku](https://kotaku.com/elden-ring-ui-ux-user-experience-interface-fromsoftware-1848637410), [its HUD](https://eldenring.wiki.gg/wiki/HUD), [lock-on](https://uxdesign.cc/improving-elden-rings-lock-on-experience-3207035bea28)) | The HUD shows only what a fight needs and hides the rest when nothing is happening; the boss's name and bar arrive with the boss and leave with it. Its weaknesses are as instructive: vague status icons, and a lock-on that picks targets the player didn't mean. | Pieces appear when they mean something (the boss bar, the target plate, the tracker, the combo count) and leave when they don't. Lock-on says plainly what it has locked: a marker on the target and its name and Health on a plate. | Hiding the player's own Health out of combat. |
| **Monster Hunter** ([Rise's HUD](https://www.gamepressure.com/monster-hunter-rise/user-interface/z7e9cf), [on Health bars](https://www.gfinityesports.com/article/monster-hunter-visible-health-bars-future-titles)) | Health and stamina top-left as long thin bars that never cover the monster; damage numbers on every hit; no Health bar on the monster at all, so players read its body. | Long thin bars in a corner; numbers on hits. Small monsters get no bar unless locked on or just hit. | Hiding the boss's Health: this game's bosses have phases a player plans round. |
| **Hades** ([responsive feedback](https://medium.com/@Nat.Rowley/how-hades-creates-a-responsive-underworld-915715a7c2a), [UX](https://medium.com/@isaperucho/the-ux-of-hades-e60cfe489265)) | Every hit answers at once in several ways (flash, number, sound, a bar that moves); the HUD reads like an instrument panel that belongs to its world. | A lost chunk of Health lingers as a pale ghost before it drains, on your bar, the boss's and the target's. | Boon icon rows. |

### Telegraphs, lock-on, numbers, diegesis

| Source | What it says | What we take from it |
|---|---|---|
| [Enemy attacks and telegraphing](https://gamedeveloper.com/design/enemy-attacks-and-telegraphing) (Game Developer) | If the player has to dodge or block, the player must first know the damage is coming. | Every blow the server announces is drawn before it lands; none is only a number afterwards. |
| [Readability in ARPGs](https://www.gamedeveloper.com/game-platforms/designing-for-difficulty-readability-in-arpgs) (Death's Gambit post-mortem) | Readability is telegraphing (before) plus expectations (after): one visual language, kept consistent. | One language for all four shapes: an outline that says where, a fill that says when. |
| [FFXIV: area attacks](https://consolegameswiki.com/wiki/AoE), [Guild Wars 2: indicators](https://en-forum.guildwars2.com/discussion/83116/qol-visual-indicators), an [Ashes of Creation thread](https://forums.ashesofcreation.com/discussion/60690) | Nearly every attack marks the ground where it will land, and it counts when the marker goes; the clearest markers show when as well as where (an inner shape growing to fill the outline); markers must not be hidden by uneven ground; too many at once turn the whole floor red. | The fill grows from the source and meets the outline at the moment of the blow. Markers sit just above the floor, never under it. Monsters' markers are thinner and fainter than a boss's, so a crowded room still reads. |
| [Lock-on styles](https://critpoints.net/2015/05/24/what-is-your-ideal-form-of-lock-on-in-action-games/), [implementing lock-on](https://bugnet.io/blog/how-to-implement-a-lock-on-targeting-system) | Soft lock (the game faces you at whatever is nearest) keeps movement free but doesn't say what you'll hit; hard lock says it but narrows movement; switching target must be one easy input. | Both: a soft target is always marked faintly, so the player knows what the next blow goes at; one press hardens it; the same press again lets go; a flick or a second press switches. |
| [Beyond the HUD](https://publications.lib.chalmers.se/records/fulltext/111921.pdf) (Fagerholt and Lorentzon), [UI design in video games](https://gamedeveloper.com/design/user-interface-design-in-video-games) | UI is diegetic (in the world and its fiction), spatial (in the world, not its fiction), meta, or non-diegetic (an overlay). The same meter can be any of them. | What is about a place is drawn at that place (telegraphs on the floor, numbers where the blow landed, the marker on the target). What is about you is an overlay. The System window is the one overlay this fiction already has. |

## Decisions

### What is on screen, and where

1. **Vitals top-left, one stack.** Rank badge and class, Health, MP, then dodge charges and
   potions on one line under them. It is the corner thumbs never cover, the convention Monster
   Hunter, Elden Ring and Zenless Zone Zero share, and it leaves the bottom of a phone to the
   buttons. (Roblox's top bar is above it: the safe inset moves it down.)
2. **The boss top-centre, only while there is one.** Name, title, a long Health bar with a tick
   where each phase begins, and a pip per phase. Bosses here change at phase lines, so the
   lines are on the bar.
3. **The dungeon tracker top-right.** The Gate's rank badge and kind, the room (pips: cleared,
   this one, ahead), monsters left, the objective in one line, and the way out. Secondary
   controls go at the top (Apple's guidance), away from the fight.
4. **The party down the left edge under the vitals**, small: a name, a class mark, a Health
   bar, and a plain "DOWN" when someone falls.
5. **The moves bottom-centre on a keyboard or controller, in the right thumb's arc on touch.**
   Five slots; the ultimate (G) is larger, round and set apart, and glows when it is ready.
6. **Nothing by colour alone.**
   - Health is red *and* the top, thickest bar *and* labelled HP; MP is blue, under it, thinner, labelled MP.
   - A move you can't afford dims *and* its cost turns red *and* its number stays readable; a
     move on cooldown is covered by a sweep *and* shows the seconds.
   - A blow that can be blocked is orange with a solid outline; one that can't is red with a
     broken outline.
   - Damage you deal floats up from the target in white (or its element's colour); damage you
     take is red, larger, prefixed with a minus and also shakes your Health bar; healing is
     green with a plus.
   - Ranks are a colour *and* a letter everywhere (the game's existing badges).
7. **Things arrive when they matter and leave when they don't.** The boss bar, the target
   plate, the combo count, the tracker and the party frames are not there in an empty street.
   Out of a dungeon the top-right says what the nearest Gate is instead.

### What it says about a fight

8. **Health shows what was just lost.** The lost part stays pale for a moment and then drains.
   Yours, the boss's and the target's all do it.
9. **MP shows what a move would cost.** The numbers are on every slot; a slot whose cost is more
   than you have says so before you press it.
10. **Cooldowns are a sweep plus a number**, and a slot flashes once when it comes back.
11. **Dodge is charges, drawn as pips** (Zenless Zone Zero's two-then-wait). An empty pip
    refills visibly, so "can I dodge" is answered without reading.
12. **The combo counter is two things.** The light chain's step (1 to 4) is four pips on the
    attack control, because the fourth blow is different. The running count of hits sits
    mid-right, grows with each hit, and fades two seconds after the last.
13. **Blocks and parries are told apart.** Holding block lights the control; a parry answers
    with a word ("PARRY") at the point of contact. No prompt begs for one.
14. **Telegraphs are drawn on the floor, in the world**: an outline for where, a fill that
    grows from the source and meets the outline when the blow lands. Circle, cone, line, ring.
    A boss's are heavier than a monster's. They are parts, not pictures.
15. **Damage numbers are where the blow landed**, small for ordinary hits, larger and marked
    for crits, never stacked exactly on each other, gone in under a second.
16. **Lock-on always tells you its target.** A faint marker on what your next blow will go at;
    a hard lock is a brighter, closed marker, and the target's name, rank and Health come up
    under the boss bar's place.
17. **Moments are short and get out of the way.** Entering, ROOM CLEARED, a boss's new phase
    and the end each take the middle of the screen for a second or two, never over the
    buttons, and the end (GATE CLEARED, fallen, pulled out) stays until it is answered because
    it has numbers worth reading.

### Controls

18. **One action table, three ways in.**

    | Action | Keyboard and mouse | Controller | Touch |
    |---|---|---|---|
    | Attack | Left click | RB | The big button |
    | Heavy blow | Right click (a click, not a drag), or hold left | RT | Hold the big button |
    | Dodge (in the direction you're moving) | Left Shift | B | Dodge button |
    | Block (hold; timed just before a blow, a parry) | F | LB | Block button |
    | Potion | X | D-pad up | Potion button |
    | Lock on / let go | Tab, or middle click | R3 | Tap the target's plate, or the lock button |
    | Moves | Q E R T, and G | LT + X Y B RB, and LT + RT | The five slots |
    | Jump, move, camera | Roblox's own | Roblox's own | Roblox's own |

19. **Roblox's controls are left alone.** No move pad of ours; Space stays jump; the camera stays
    the player's. Right click is a heavy blow only when it is a click: held and dragged it is
    still the camera.
20. **Every control shows its bind**, in the input the player is using right now, and the
    labels change when they pick up a controller or touch the screen.
21. **Touch targets:** attack 84, dodge 62, block 58, moves 54, the ultimate 60, potion and lock
    48, with at least 8 px between any two. All of them sit right of the thumbstick's zone and
    round (never under) Roblox's jump button.
22. **Holding is never the only way.** Heavy has its own button on a keyboard and a controller;
    block is hold on every input, because a held guard is the point of it.

### How it is built

23. **One module draws it from plain data** (`client/UI/CombatHud.luau`): it is handed vitals,
    a bar, a dungeon message, and knows nothing about remotes. So it can be drawn in the test
    rig from a small fake of the server, at a desktop's size and a phone's.
24. **Every field is optional.** A server that sends no `Dodges`, no `Potions`, no `dungeon`
    gets a HUD without those pieces, not an error.
25. **Sized in pixels under one scale**, anchored to edges by Scale, clear of the safe insets,
    and readable at 390 px wide: the phone layout is the first one drawn, the desktop one is
    the same pieces with more room.
26. **The System-window look**: navy plates, a mana-blue edge, bold Gotham capitals, the rank
    colours the rest of the game uses, crimson only for danger.

### The stat menu and the event card

27. **Seven stats, each with what it does in a fight now.** Health and MP as bars (they are
    pools), then Strength, Agility, Intelligence, Charisma, Luck as numbers with one line each
    about a real fight. Rank, class and weapon at the top, with what the weapon adds. No
    Willpower, no Sanity, no HEADS.
28. **A fight on a card shows how dangerous it is, not odds.** A five-step threat rating (Low,
    Even, High, Deadly, Suicide) as a word, a colour and a row of five marks. You fight it
    yourself now: a percentage would be a lie.
29. **A way into a Gate is one button that says so**: GO IN, and under it that you will be
    fighting it yourself, with the stages it leads through.
30. **A plain check keeps a chance bar**, because nothing is fought: the bar, the percentage,
    and the stat it tests.
31. **No picture at the top of a card.** The card is a System window; the place is the 3D world
    behind it.

## The zones

```
 phone (390 wide)                          desktop
 ┌──────────────────────────────┐          ┌──────────────────────────────────────────────────┐
 │ Roblox top bar               │          │ Roblox top bar                                   │
 │ [vitals]          [tracker]  │          │ [vitals]        [ boss bar ]           [tracker] │
 │ [party]                      │          │ [party]         [target plate]                   │
 │ [    boss bar / target    ]  │          │                                                  │
 │                              │          │                    world              [combo]    │
 │            world     [combo] │          │                                                  │
 │                              │          │                                                  │
 │                    [pot][lk] │          │                                                  │
 │ thumbstick       [moves arc] │          │        [binds]  [ Q  E  R  T  (G) ]  [binds]     │
 │ (Roblox)    [blk][dodge]     │          └──────────────────────────────────────────────────┘
 │             [ATTACK] [jump]  │
 └──────────────────────────────┘
```

## What the shipped HUD is, piece by piece

| Piece | Where it is | Decision |
|---|---|---|
| Vitals (rank, class, HP, MP, dodge pips, potions) | `CombatHud`: `Vitals` | 1, 6, 8, 9, 11 |
| Boss bar with phase ticks and pips | `CombatHud`: `Boss` | 2, 8 |
| Target plate | `CombatHud`: `Target` | 7, 16 |
| Dungeon tracker and the way out | `CombatHud`: `Tracker` | 3, 7 |
| Party frames | `CombatHud`: `Party` | 4 |
| Skill bar (five slots, sweep, cost, bind) | `CombatHud`: `SkillBar` | 5, 6, 9, 10 |
| Attack, heavy, dodge, block, potion, lock controls and their binds | `CombatHud`: `Actions` (a strip on desktop, the thumb cluster on touch) | 18 to 22 |
| Combo count and chain pips | `CombatHud`: `Combo` | 12 |
| Entrance, ROOM CLEARED, phase and end-of-dungeon moments | `CombatHud`: `Moment`, `Summary` | 17 |
| Floor telegraphs, damage numbers, the lock-on marker | `client/CombatWorld.luau` (parts and billboards in the world) | 13 to 16 |
| Keys, mouse, controller, touch holds | `client/CombatInput.luau` | 18 to 22 |
| The fake server the rig feeds it | `client/CombatDemo.luau` | 23, 24 |
| The stat menu | `client/UI/StatSheet.luau`, and the life screen's panel in `Hud.luau` | 27 |
| The event card | `client/UI/EventCard.luau` | 28 to 31 |
