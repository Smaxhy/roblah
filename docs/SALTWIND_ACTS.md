# Saltwind in four acts: the plan (work in progress)

State on 27 December 2026: nothing of this is in the game yet. Written so far: the people, the boat ride's lines
and the first choice as data (`src/shared/Games/BitLeveling/IslandStory.luau`; nothing loads it). Delete this
file when the acts are in and section 17 of HANDOFF.md says how they work.

## Who
Captain Ros (the relief boat Tern; her son Birk is on the Marigold), Miss Maud (the teacher who rowed for help;
she rings the school bell at nine), Tilda (her grandpa, Old Hollis, keeps the lighthouse; three flashes, then
nothing), Doctor Corin (forty beds), Min on the radio (the girl on the school roof, already in Events/WS_Island).
All names are free in the rosters.

## Hooks (few lines each)
- `IslandOps.new`: `ops.acts = require(IslandActs).install({ L, R, run, ops, def, Kit, E, tools, near, ashore, alive, thing, ring })`
  beside IslandHard's install. An island without a story gets a stub: `berth` gives back what it was given, the rest nil.
- `ops.start()`: `A.open()` (boat and people; with `Land.builder(run.root, run.origin)` WITHOUT a pacer, or the first
  `put` yields). `begin(n)`: `A.begin(st.id)`. `step`: `if A.hush(now, dt) then return end` (a film: all clocks wait).
  Call phase: `left = A.sail(now) or` the old sum; before `begin(1)`: `A.land(now)`. `skip` in the call ends the ride.
  Landing: no wave while `A.early(now)`; `+ A.extra(d.wave)`. `view` in the call: `A.view`. `arrived`: `A.sofar()` first,
  and it must keep the stage's name in it (a test reads it). `finish`: `A.finish(outcome)`. `clear`: `A.clear()`.
- `IslandArcs.luau`: in `R.board`, `spot, look = run.ops.acts.berth(player, spot, run.camp)`; in `R.step` the two
  `place(p, run.entry, …)` become `run.deck or run.entry`.
- `IslandHard.luau` X.guard: no damage while `run.hushUntil > os.clock()` (nobody hits a frozen monster by skipping);
  X.lose: `g.def.gone` (one sentence) in its LOST line, instead of a new notice.
- A run with `run.call` under 20 s (tests, by hand) has no ride: the old tests keep their timing. island_arcs_check
  says "she lands on the pier" right after joining: it becomes "she stands on the deck", then the pier.

## Act one, the crossing (74 s, warm late daylight; light stage `crossing`)
The Tern is `SaltwindRegions.ship` (37 temporary parts) lying still at local (60, -5, 1560), deck 11.2 above her
keel: inside `R.on`, so nobody slides; the client gives her a wake, spray, gulls and boats alongside. Over the side:
back on deck. Lines over heads (`NpcTalk.bubble`), film at 34 s, two boards at the bow (pier left, cape right, as the
island lies). Most votes win, a draw or silence is the pier. Everyone chosen: film, then she lands at once.
PIER: four people wait and are saved if the landing holds; wave one +4, wave two -4 (the same in all).
CAPE (906, 838): quiet, nobody at your back, 890 studs to walk; the first wave waits up to 70 s; the pier is empty
when you pass it (a suitcase, a lamp). Late boats always go to the pier.

## Act two, the tide
Saved by a task, gone when lost or left at the end: people = Min's class; relay = the cape light; knights = the
school's bell (upper town, -100, 384); wreck = Birk and the Marigold. Say it in the tasks' own `effect` words. The world
shows it: lamp lit or dark, bell ringing or fallen. At two tasks done, or seven minutes: storm light, film, and
`SaltwindIsland.drain` (nothing calls it today) in steps through the film: the old town under the bay lies dry.

## Act three, the wings
Film when the Glass Gate breaks (not at the hall: the queen's own entrance is there). Dusk. Miss Maud is in the glass
by the comb (about 20, -568). When the nest is clear the stage waits 20 s: BREAK HER OUT (a pack wakes, 18 s to hold)
or GO ON (she is lost). If Min's class was lost, Min is beside her.

## Act four, the queen
One small visible help each, worth about what the choices cost: the Marigold's charges scatter the guard; the light
comes down the vent and blinds her for 3 s; the bell pulls some drones away; the class brings lamps and the doctor;
Maud cracks her glass (6 s open). Prove the balance with the helps and prices as data in island_hard_check's model.
Ends: who stands at the harbour (`IslandHarbor.after`), one sentence in the news, flags on each life that took part,
a card (see Work_Cards `wk_saltwind`, Tales, Matters).

## The films (`client/SaltwindFilm.luau`, Cinematics kind `islandFilm`, prio 7, not `city`, MAX 8; like CityScenes)
crossing: over the crew's shoulders at the bow, haze thins / the boats from the side, the swarm a turning ring over
the mountain / the ring parts, three flashes, then nothing. tide: water runs off the quay / down the old street to
the church with the stopped clock, glass cells row on row / something moves in one. wings: from the gate up at the
crater at dusk, two wings of glass panes and lit veins open, the crew small under them.
Every film: everyone ashore safe for its length + 1.5 s, all of the swarm held.

## Pictures and checks
`tools/front/film.luau` doesn't exist: use `tools/front/cine.luau` (add the island there), then `film.py` with a python
that has bpy; it needs a GARB_PKL made from `src/shared/Hunter/GarbPack` with KitCodec.
Before any change here island_hard_check (12 prepared 45%, typical 0%), island_arcs_check and device_budget_check
were green. Still to write: tests/island_acts_check.luau. Mod menu: one line for acts, one for films (Latest.luau).
Then Jeju, the same way.
