# The lava arc: Kettlehorn, "The Mountain That Breathes"

The third island arc, beside Saltwind and Jeju, and an island anybody can go to on a quiet day. All of it is this game's own.
Id `kettlehorn`. How it is built and where everything lives: `docs/HANDOFF.md`, section 17.

**The story.** Fishermen have called a warm patch of open sea *the Kettle* for three hundred years. Under it lay
Lowharbor, a stone town built round the heat by the Deepwrights, who kept what sleeps down there asleep with one
slow drum: the Long Beat. The last drummer burned at his drum, and he still plays. Faster. Then Korvane, the Waker, a
huge man out of THE SYSTEM, pulls the mountain up (`client/Films/Waker`): he wakes old things to see who can put them to sleep.

**The land** (`server/HunterLive/Kettlehorn`, as big as Jeju, the rim 330 high)

| Place | Look | Its own rule |
|---|---|---|
| Black Sand (south) | black beach, the relief camp | the camp is above every breath |
| The Boilover (southwest of it) | the frozen wave the great film ends on | walk through under it; it stays warm |
| The Skillet | a plain of thin crust over lava | first step cracks a plate, the second breaks it |
| The Organ (east) | basalt columns like pipes | the high ground: lava runs between the pipes |
| The Whistles (northeast) | white terraces, blue pools | a jet whistles, then throws you up a cliff |
| Lowharbor (north) | a drowned stone town, dripping | under water until the sea draws back |
| The Long Pour (west) | a river and falls of lava | cold makes a path over it for a while |
| The Glasswood (southwest) | a forest burned to glass and ash | ash clouds hide what hunts in them |
| The Kettle | the crater | where it ends |

**The rules** (`Games/BitLeveling/LavaRules`, one table for server and client)
1. *The mountain breathes.* Every 60 seconds it draws in (8 s: the lava sinks, a low drum, the gauge fills), then lava
   stands 6 studs higher in every basin for 10 s. Basins never cover a way for more than 60 studs without high ground.
2. *Bombs.* A round mark, 2.4 s, then the rock. Never two on one person at once.
3. *Crust.* A plate glows after one step, breaks 1.6 s later or at the second, skins over again after 9 s.
4. *Cold.* Any ice or water move, or a sea cask from the camp, turns lava to walkable rock for 20 s.
5. *Jets.* A whistle of 1.4 s, then up. Marked by a white ring that never moves.
6. *Ash clouds.* Foes inside aren't drawn until you are close. Wind, water or a lamp clears one.
7. *The eruption.* Before the last climb: the old stair is gone, cooled lava is the new way up.

**Monsters**, the kettlekin (`Hunter/LavaKin`, `tools/blender/mk_fam_lava.py`): Crustback (crab; its shell is soft after it
strikes), Cinder Eel (leaps from lava to lava), Candlewing (moth, burns out in a flash), Pane Knight (turns blows from the
front), Slaghulk (splits in two Slaglings), Slagling, Tub Thumper (three beats, then bombs: stop him), Tumbler (rides a rock down on you), Whistlepot
(boils, whistles, steams), Ashcoat (hunts in the cloud), Hookhand (Lowharbor's diver, pulls you in), Lamplighter (mends the
others). Guardians: **Rivermaw** (the river's eel mother), **the Glazier** (warden of the Glasswood). Bosses: **Thrum,
the last drummer** (strikes on the beat you hear) and **Old Bellows** (tower tall: he breathes in and his ribs open; he
breathes out and the lava rises).

**The acts**
1. *It rises.* A relief boat on warm fog; the mountain is born (`Films.play("volcano")`: Korvane does it, you watch). Beach or shelf?
2. *The breath.* Eight tasks in any order, seven people with names. After two, the sea draws back from Lowharbor: Thrum.
   Break his drum (no more bombs) or take it along (Old Bellows' ribs stay open longer).
3. *The eruption.* The stair falls, new ways open; the two guardians stand on them.
4. *Old Bellows.* Four breaths. Whoever was saved helps. At the end the Long Beat is played once more, and he sits down
   and is a mountain.

**Old Bellows, blow by blow** (`HunterLive/IslandBellows`; numbers in `KettlehornStory.bellows`). One breath is about 25 seconds: *in* (ribs open:
hit him, his fists come down on marks), *hold* (the stones that will stand glow), *out* (the lake is up, his breath sweeps the stones), *rest* (his arm
sweeps the floor; close in, under it, is safe). Three open valves, all shut in time: he gasps for nine seconds.
1. He sits. Five high stones. 2. Six stones sink for good, rocks fall. 3. He stands up: whatever you stand on too long cracks, and two of the high
stones burn. 4. He climbs out over the rim, the lake comes up 40 studs after him, and there are four stones left to stand on.
He never heals to full, nothing hits without a mark, and no single blow takes all of a full Health.

**A quiet day**: the first visit begins with the film. Then packs by place, black glass, the breath at half its pace, and the drum: hold E, see who is
there, and he wakes for you alone or for everybody near.

**What stays**: a black island in the news and on the map, a card a year later (*The Kettle*), a page in the Archive, the title *Lullaby*, the
Lowharbor Black Glass set (five pieces; every twelfth blow plays the Long Beat round you), six weapons, one for each class (they stand in the
Collection with the legendary arms), three finds, the Lid Ring with a small kettle that follows you, and `kettle glass` for crafting.
