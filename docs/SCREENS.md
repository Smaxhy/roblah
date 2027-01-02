# Every screen, and what it does on a bad day

Every window, page, plate and pop-up of the client: what it asks the server for, and what a player sees while
the answer is on its way, when it is late, when it never comes, when it is a "no", when there is nothing yet, and
when a model, a picture or a font is missing. Worked out from the code. `tests/screens_check` opens the windows of
your life and of the city in these states; `tests/start_steps_check` walks through the start; what neither of them
opens is marked **not in the test**. Keep it up to date: a new screen gets a line here and one in the test's list.

## What they all share

**Time.** No question waits for ever: `client/Net` ends every one after 15 seconds (24 for the first hello and a new
life, 30 for walking out and Gates, 100 for another server) and hands back a "no". It sends at most 7 a second, and
asks again by itself when the server says it is still working on the last one.

| Letter | How it waits |
|---|---|
| **A** | *Asks with `Kit.ask`.* The last good answer of this life is there at once, the new one takes its place. The first time: soft shapes of what is coming; after 6 s "The server is taking its time." with TRY AGAIN; a "no", an error or 20 s without an answer: "This didn't load.", the server's words, TRY AGAIN. With something older on the page: that stays, under "The newest didn't load. This is from before." |
| **F** | *A window that waits, then the page in its place (`Kit.fetch`).* The same three steps in a window of the page's size; the page takes its place without a second entrance. |
| **G** | *Guarded (`Kit.guard`; every `Kit.window`, `Sheets.open` and `HunterUi.modal` has it).* The page asks by itself; as long as it has nothing on it the guard says "Loading..." over soft shapes, then the slow line, then "This didn't load." with TRY AGAIN, which asks or opens it again. A late answer is still shown. |
| **S** | *Static.* Drawn from what the client has already: nothing to wait for. |
| **P** | *Pushed.* It comes up when the server says so, with everything it needs in the message; there is no waiting state because there is no screen before that. |
| **B** | *Only its buttons ask.* The page is there; a press that gets a "no" or no answer says so in one line (`client/Notices`), and the button works again. |

**Missing things.** A *model* that isn't there: the same shape in Roblox's own parts (`Hunter/*Solids`), a person as
a plain body with six limbs (`client/FigureReady`), never a gap. An *item's picture*: its kind's sign (`UI/Emblem`). A
*face*: the first letter of the name in a round frame (`Kit.who`). A *place's picture* is drawn from shapes
(`Stage.diorama`), it isn't loaded. A *font* that didn't load: Roblox shows its own, sizes and places stay.
**Closing.** The X at the top right (40 px), a press beside the window, Backspace, B on a controller: always the top one.

## The start

| Screen | Where | Asks | Waiting, late, never, "no" | Nothing yet | Model or picture missing |
|---|---|---|---|---|---|
| First black screen | `src/first` | nothing | up before anything of the game is there; the loading screen takes over; it lifts by itself after a while if nothing comes | - | words and lines only |
| Loading screen | `UI/LoadingScreen` | `hello` (`client/Boot`) | up from the first moment (`src/first`), one bar for download and start, 2 s at least, 16 s at most; START NOW after 3 s; goes on with what is there | - | the logo is drawn |
| The film | `OpeningCutscene`, `OpeningSet`, `OpeningFilm`, `OpeningFight`, `OpeningMorning`, `Actors` | nothing | starts when its set and its people are there (waits on the loading screen, then 1.5 s more at most); not there: the short film, which needs only you, or straight to the title; SKIP is over in a second | your first time: 35 s; later 8 s, or off in Settings | a person comes on only with six limbs and dressed |
| The logo on the dark | `OpeningCutscene` | nothing | after the film or SKIP until the title is up, 15 s at most | - | drawn |
| "Something didn't load." | `init.client` | nothing | the menu broke twice: why, and TRY AGAIN, which starts it again | - | words only |
| Waiting for your save | `TitleMenu.waiting` | `hello` every 2 s | the logo, what it waits for, TRY AGAIN | - | drawn |
| Title | `UI/TitleMenu`, `TitleStage` | nothing | up as soon as it is drawn; a painted street stands behind it until the real one is ready (40 s at most, else it stays) | no life: PLAY; a life: CONTINUE with who you are | your figure waits behind the plain body (6 s at most) |
| Title: your lives | `TitleMenu` | `characterSlots` | "Getting your lives"; "Your lives didn't come." with TRY AGAIN | an empty place says NEW LIFE | face as a letter |
| Title: friends | `UI/FriendsPlay` | `fsState` every 12 s | A | "Friends who are playing show here." with ASK A ROBLOX FRIEND | face as a letter |
| Title: settings | `UI/Settings` | nothing (saves with `setSetting`) | S; a save that fails is asked again with the next one | - | - |
| Title: character | `UI/R6Creator` | `r6Get` | the stage and the tabs are there, the figure when its look is | your look now | plain body until its clothes are there |
| The creator | `UI/QuickStart`, `UI/BirthSteps` | `familySpin`, `talentSpin`, `surnameRoll`, `newLife` | B: a wheel that gets no answer stops and says so; BE BORN has a wait of its own (24 s) and works again after it | three questions, all optional | figure as above |
| Family name | `UI/SurnameRoll` | `surnames`, `surnameAlbum`, `surnameRoll` | A | "Your album is empty": roll one | - |
| The birth | `UI/BirthReveal` | nothing | S: a tap hurries it | - | drawn |

## Your life

| Screen | Where | Asks | Waiting, late, never, "no" | Nothing yet | Model or picture missing |
|---|---|---|---|---|---|
| The life's own screen | `UI/Hud`, `UI/Feed` | pushed with every answer | +1 YEAR shows it is working; "No answer. Try again." | your first year has a card | drawn |
| A card with a choice | `UI/EventCard`, `UI/PlayedCard`, `UI/SpecialCard` | `choose` | B: the choice lights, a "no" lets you choose again | - | the scene is drawn |
| Side panel: You, Story, People, Do, More | `UI/SidePanel`, `UI/DoTab` | nothing of its own | S | "The story you are in goes here.", "The people you meet go here.", with +1 YEAR | portrait as a plain body |
| Your life (page) | `UI/LifePage` | nothing | S | "Your life is only just starting." | drawn |
| Your family | `UI/FamilyPage` | its presses | S, B | "Start a life to see who you were born to." | plain bodies |
| What your choices did | `UI/ChoicesPage` | nothing | S | "What you choose is written here." | - |
| Goals | `UI/Goals`, `UI/OpeningPanel` | nothing | S | "The first come in a year or two." with what will be there | - |
| Do this year | `UI/Sheets` activities | `activity` | S, B | always something at every age | - |
| Job, Gear, Quests, Past lives, Friends, Guild | `UI/Sheets` life sheet | `jnOpen` (quests), `gdView` (guild), `friends` (friends) | A for friends, quests and guild; S for the others | each says what goes there and how | item signs |
| Somebody you know | `UI/Sheets` person | `interact` | S, B | "What you can do with ... goes here." | portrait as a plain body |
| Shop, Market, Jeweller | `UI/Arsenal`, `UI/Sheets` | `buyGear`, `buyMarket` | S, B | "Each year brings more." | item signs |
| Gear | `UI/GearPage` | `equipGear`, `saveLoadout`, `sellGear`... | S, B | "What you find, buy or take off waits here." with SEE THE SHOPS | the slot's sign |
| Hunter News | `UI/HunterBoard` | `hwBoard` | A, a page each | each of its six pages says what will be there; the first year shows the world you were born into | drawn |
| Hunter App (alerts, map, team) | `UI/GuildUi` | `gdView` | A | "Gates near you and calls from your guild go here." with a way to a Gate | drawn |
| Guilds | `UI/GuildSheet` | `gdView`, `gdPage` | A | "A guild is a team of Hunters. Pick a logo..." | logos are drawn |
| A guild's letter | `UI/GuildInvite` | `gdView` | P; no offer in 3 s: the card in your life has the same choice | - | logo drawn |
| Journal | `UI/Journal` | `jnOpen` | A | "Your story goes here. It fills as you grow." and so on, a page each | - |
| The Legacy Book | `UI/LegacyBook` | `lgOpen` | A | "Your houses go here, one for each surname." | - |
| The Association | `UI/AssociationUI` | `hqView`, `hqDo`, `hwWork` (jobs) | A, the jobs on their own | without a licence: what Hunters get paid for | crystal's sign |
| My places | `UI/PlacesUI` | `asView` | A | "The relics you win go here." | rooms are drawn |
| The Forge | `UI/ForgeUI`, `UI/ForgeStage` | `fgOpen`, `crView` | A | "Bring your own, and it gets better." with the way to the shop | the weapon's sign |
| Auction House | `UI/AuctionUI`, `UI/AuctionBoard` | `mkOpen`, `mkSearch`, `asView` | G, with its own TRY AGAIN | the city's people sell when no player does | item signs |
| Rankings, Store, Duels, Crew, Ambitions | `UI/Social` | `leaderboard`, `store`, `duelTargets`, `crewState` | A | each says what goes there | faces as letters |
| Encyclopedia, How to play | `UI/Guide`, `UI/HowTo` | `guide`, `codex` | A; How to play is S | "Nothing matches that. Try a shorter word." | - |
| Your office | `UI/OfficeSheet` | `officeAct`, `officeName` | S, B: another game of this kit, nothing in this one opens it | - | - |
| Gate licence auction | `UI/AuctionBoard` | `gdView`, `gdBid`, `gdWait` | G | "Big Gates up for auction go here." with a way | - |
| A lobby for a new life together | `UI/Lobby` | `lobbyOpen`, `crewState` | B; the room is drawn from the crew, pushed as it changes | the free seats say INVITE | faces as letters |
| A fight on cards | `UI/BattleView`, `UI/FightView`, `UI/ClashView`, `UI/DuelView` | `battleAct`, `duelAct`... | B: the buttons come back after a "no" | - | plain bodies, solid monsters |
| The end of a life | `UI/DeathScene`, `UI/FellScreen`, end screen in `UI/Screens` | `continueHeir`, `releaseLantern`, `newLife` | S, B | a few words about the life, also about a short one | the bench and the river are plain parts; you appear once you are whole (1.5 s at most); without the place only the words and the fate |
| Rank Day, awakening, rank up, chapter cards | `UI/RankDay`, `UI/Moments`, `UI/ChapterCard` | nothing | P; a tap hurries them, a second one closes them | - | drawn |

## The city

| Screen | Where | Asks | Waiting, late, never, "no" | Nothing yet | Model or picture missing |
|---|---|---|---|---|---|
| The city's own screen: corner, menu, move bar, dock | `HunterLive`, `UI/CityMenu`, `HudSlots`, `UI/CombatHud` | `hwLive`, `hwSkillBar`, `hwProg` | the menu is S; the move bar is there with its keys, the moves when they come | an empty slot says which key it is | move signs drawn |
| Map | `HunterLive` | `hwPlaces` | F; opened while you get up again, it waits for you | always the city's places | drawn |
| Taxi and ferry | `HunterLive` | `hwTravel` | G, "No taxi came." with TRY AGAIN | - | - |
| City Line | `HunterLive` | `hwTrain` when you pick | P, S, B | - | - |
| City stamps and trails | `HunterLive` | `hwPlaces` | A | "The places worth a visit go here." with OPEN THE MAP | - |
| Stories and battles | `HunterLive` | nothing | S | - | - |
| City stories | `CityStories` | `hwStories` | A | always two to pick from, each says how far you are | - |
| Street war | `WarDesk` | `hwStreetWar` | A | pick a chapter to start one | - |
| Defend the city | `CrownFront` | `hwSiege` | A | what an invasion is, and CALL INVASION once your story is that far | - |
| Hunter work: jobs, Big Hunt, travel, friends, crystals | `WorkBoards` | `hwWork`, `hwHunt`, `hwWorldTravel`, `hwFriends` | A, a tab each | each tab says what goes there, with one button | signs |
| Potion shop | `TravelDesk` | `hwApothecary` | A | what a potion costs and where the money comes from | - |
| Friends: party | `UI/PartySheet` | `partyView` | A | "People who'd fight beside you go here." with SEE WHAT YOU CAN DO | plain bodies |
| Friends: players here, trade | `UI/Together` | `spotState` (the whole page in one answer) | A | "The players on this server go here." with INVITE A FRIEND | faces as letters |
| Friends: invite | `TravelDesk`, `UI/FriendsPlay` | `fsState` | A | "Friends who are playing show here." | faces as letters |
| Changing servers | `UI/FriendsPlay` trip | nothing | the cover says where to; the server takes it away; by itself after 150 s | - | words only |
| Somebody's page | `UI/NpcProfile` | `partyProfile` | A | - | plain body |
| Class | `UI/LadderPanel` | `hwLadder` | F | "A class comes with your awakening." | drawn |
| Skill tree, moves of the tree, titles, bounties | `UI/ProgressionPanel` | `hwProg` | F | "Your moves go here. You get the first when you awaken." | drawn |
| Stats and builds | `UI/BuildPanel` | `hwBuild` | A | "Your fighting stats go here." | - |
| Moves | `HunterLive` loadout | `hwSkillBar` | "Your moves didn't come." with TRY AGAIN | "You get the first when you awaken." | drawn |
| Home and guild | `UI/Residences` | `hwGuildHome` | A | "No guild here yet. Yours could be the first." with START A GUILD | logos drawn |
| Found a guild | `UI/GuildMaker` | `hwGuildHome` when you press | S, B | - | logos drawn |
| Guild war | `UI/GuildWar` | `gwState` | G | "You need a guild to go to war." | logos drawn |
| Enter the Gate | `UI/EnterGate` | `raidChoice` when you press | P, B; closes itself after 35 s, when the server stops waiting | "No friends or crew in this server right now." | faces drawn |
| An invitation to a raid | `HunterLive` | `raidReady`, `battleJoin` | P, B | - | **not in the test** |
| Leave the Gate? | `HunterLive` | `hwWalk` | S, B: "Couldn't leave just now. Press it again." | - | **not in the test** |
| Pick a power | `UI/PowerPick` | `hwPower` | P, B | - | drawn |
| The results of a Gate, what you got | `UI/HaulCard`, `UI/GroupResults`, `UI/GateCard`, `UI/ChestPop` | nothing | P; can't be drawn: a plain card says the same in words | a Gate without a find says what it paid | item signs |
| You fell | `UI/FellScreen` | nothing | P, gone after 7 s | - | words only |
| Somebody of your story, in the street | `UI/TalkBox` | `lifeTalk` | P, B: "They've gone." | - | - |
| Controls | `UI/Settings` | nothing | S | - | - |

## Small ones, anywhere

| Screen | Where | Asks | Waiting, late, never, "no" | Nothing yet | Model or picture missing |
|---|---|---|---|---|---|
| Notices, alerts, the kept news | `client/Notices`, `UI/Alerts` | nothing | P: one queue, one at a time | "Prizes, messages and city news are kept here while you play." | signs drawn |
| A question ("Sure?") | `UI/Prompt` | the press | S, B | - | - |
| First tips | `UI/FirstTips` | nothing | S | - | drawn |
| "Models are off" | `UI/MeshNotice` | nothing | S: only in a place that may not build meshes, once | - | this is that |
| Mod menu | `UI/AdminMenu`, `UI/AdminChecks` | `admin` | its own words; owner only | - | **not in the test** |
