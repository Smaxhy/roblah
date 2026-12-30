# The music (BitLeveling)

A quiet piano or one voice that grows into huge drums, strings, a choir, guitars and synth: that is the sound of the whole game. It is soft when you walk a Gate, leaves the city and the life room between two tracks, and opens up when you fight.

**Nobody has listened to these tracks yet.** Roblox gives the sound itself only to a signed-in Studio or player, so none could be played or measured while this was built. Every track was picked from the library's own words: its description, tags, album, length, and its other versions. The loudness of each is set by its kind (a trailer piece is turned down, a soft bed is turned up), not by measuring. So the ear's work is still to do: see [What to listen for](#what-to-listen-for).

- **Where they come from.** All of them are APM Music, the licensed library Roblox gives every experience for free (creator `APMOfficial`). Nothing was uploaded or bought, and nothing is by a random user.
- **The table** is `src/shared/Hunter/Score.luau`. **The player** is `src/client/Music.luau`. **What the moment asks for** is `src/client/MusicWatch.luau` in the world and `updateScene` in `src/client/App.luau` on the life's screens.
- **The checks:** `python3 tools/sfx/verify_ids.py --music` (every id, name, artist, length and creator against the store, and the table below) and `lune run tests/music_check` (a walk through the game that checks which track is asked for when).

## Ten to listen to first

Open the Creator Store in Studio (Toolbox, Audio, Music), paste the number in the search box, press play. Or put the number in a Sound's `SoundId` as `rbxassetid://` and the number.

| id | Name | Where it plays | Listen at |
|---|---|---|---|
| 9043380532 | This Is Your Destiny (A) | the title | the start, then 1:38 |
| 9042645063 | Avenger Fate | the opening film | 0:49 and 1:40 |
| 9040027510 | Evil Lightning | a boss, rank S | 0:37, the break at 1:07, 1:27 |
| 9040026864 | Antigenesis | a boss above rank S | 0:29, 1:28, the strings alone at 2:09 |
| 9043378693 | Summon The Light (A) | a boss, rank A | the first second, then the voice |
| 9039360869 | Skybreaker | a boss's last phase | 1:52 and 2:29 |
| 9043371402 | Race to the Artifact (A) | a fight, rank B and up | the start, then 1:35 |
| 9043381075 | You Have an Incredible Gift (A) | your power wakes | the start, then 1:35 |
| 9039361176 | Dawn of a New Era | a Monarch is crowned | 1:23 |
| 9042643024 | Fallen Empire | a life ends | the start, then 1:16 |

## What it does

- **Walking a Gate** is soft, never silent: a track by the kind of place (stone, ice, fire, woods, deep, sky, machines, the dead), one running into the next. In its second half, near the boss, it gets uneasy.
- **A fight** starts with the first enemy that is awake and near you, at the second its track is already strong. The next wave finds the same track still going. It eases out 9 seconds after the last enemy, and the walk comes in under it.
- **An elite or a Gate's guardian** lifts the fight to a heavier track, until that fight is over.
- **A boss** cuts in on its entrance, by its rank. In its last phase the track jumps to its biggest part. If that part has been played already, a stronger track takes over. A boss with one phase does this at 35% Health.
- **The end** is a short piece with a real last note (a win, a great win, a duel, a loss), then the walk again while you pick up the hoard.
- **The city** plays one track, then 45 to 110 seconds of only its own sound. Day, night and the waterside have their own, and so do the forge, the Association's desk, your guild and the islands.
- **No track twice in a row**, and none of the last six while there is another. A Gate or fight with only one track of its own borrows from the next cue the second time.
- **When a track doesn't load:** what was playing goes on. If the store refuses it, the next one of the same kind is asked for at once; if it is only slow, after 5 seconds a second track is asked for too, after 10 a third, and whichever is there first plays. If a cue has nothing left it borrows from its neighbour, then from everyday life, a high fight or a win. A track that failed isn't asked for again for 3 minutes. A win's fanfare that is more than 2.5 seconds late is left out.
- **Loudness.** Each track has a gain and each place a level; the player's slider and the off switch are over all of it. Off means nothing plays and nothing loads. A heavy blow dips the music (blows that fall one on another are one dip, and then it is whole again for as long), and while somebody speaks in a story Gate it is half as loud.
- **It never stops in a Gate, on an island or in a fight** (the cues marked `through`, and every fight). If nothing sounds there for 5 seconds, whatever the reason, a track that has already played on that device starts. `tests/music_check` part 10 walks whole Gates and measures the silence.
- **Settings** shows the name and artist of what is playing. Nothing about it is shown anywhere else.

A mode of yours can have music of its own (`Music.power`): the Arch Monarch's plays over the fight's, and the fight's
goes on where it was. The other crowns' modes jump to the biggest part of the track that plays (`Music.surge`).
A film's music is entered so that its biggest part falls on the film's biggest moment (`Music.build`).

## Your own tracks

If you upload your own, put the number on the script `Client.Music` as an attribute, and it plays instead of the library's:

| Attribute | What it takes over |
|---|---|
| `Threshold` | the title |
| `AfterRain` | making a character, childhood, school, everyday life, walking a Gate |
| `Breach` | every fight that isn't a boss's |
| `LastLight` | every boss, and the last phase |

## What to listen for

1. **Loudness.** Go from the city into a Gate, a fight and a boss. If one track jumps out or can't be heard, change its `gain` in Score.luau by 0.1 at a time.
2. **The seconds with a star** in the table are reckoned, not from the library's words. If a fight starts in a soft place, move its `from`. The starred ones are Combat Ready, Hunting the Sorcerer, Attack Formation, Thirst For Power, Monoliths of Another Age, A New End, Game of Power, Perilous Hour and Ancient Chevalry.
3. **The big part.** Most of these seconds are the library's own. The Epic Score ones are worked out: that library sells the ending on its own, so the whole length less the ending's length is where it begins. They can be a second or two off the beat.
4. **The words.** These have a voice in them, and nobody has checked whether it sings words: This Is Your Destiny, I Will Make It Right, Walking Home, You Have an Incredible Gift, Summon The Light, Race to the Artifact, Unlimited Power, Nightfall. If one sings something that doesn't fit, take its line out of the cue.
5. **The opening film.** The music stops with the giant's roar, its choir comes in as the six Hunters let go of the helicopter, it is silent again while the Gate shuts, and its climax should land on the first shot of you grown up. If they're early or late, change `openingChoir` and `openingRise` in `src/shared/Config.luau`.
6. **The boss's entrance and last phase.** The cut should feel meant. If the jump to the big part sounds rough, raise `out` in `Music.lift` from 0.25.
7. **Skill sounds** should stay clear over a boss's track. If they don't, lower the `level` of the boss cues first.
8. **A real phone** on a slow line: does the fight's track come within a second or two? It is loaded ahead while you walk.

## Every track, by place

A track that plays in two places is listed in both. `*` after the start: reckoned (see 2 above).
| Place | id | Name | Artist | From | Big part | Gain | Why |
|---|---|---|---|---|---|---|---|
| the title | 9043380532 | This Is Your Destiny (A) | Epic Score | 0:00 | 1:38 | 0.85 | Small piano and guitar, one woman's voice, then the drums and the whole theme: the game in three minutes |
| the title | 9042645060 | Destiny in Reach | Cezame Trailers | 0:00 | 1:52 | 0.8 | Piano and strings that open into a choir: the title again, prouder |
| the opening film | 9042645063 | Avenger Fate | Cezame Trailers | 0:00 | 1:40 | 0.8 | Lone piano, choir at 0:49, the top at 1:40: the opening film rises the same way |
| making a character | 9039664650 | Magical Night (a) | KPM Trailers | 0:00 |  | 1.05 | A plain piano figure with something hidden in it: who will you be? |
| making a character | 9039363793 | Contemplation Alternate | Cezame Trailers | 0:00 | 1:48 | 0.95 | Calm strings and piano that turn hopeful, without drums |
| being a child | 9042208507 | Outside Realm (a) | KPM Main Series | 0:00 |  | 1 | Music box and a voice without words: being small |
| being a child | 9040207519 | Silver Soundscape (a) | KPM Main Series | 0:00 |  | 1.15 | Soft piano and woodwind, almost nothing: a slow summer |
| school years | 9042208179 | The Blossoming (a) | KPM Main Series | 0:00 |  | 1 | Light, moving forward: growing up |
| school years | 9047527587 | Skyline City | The Box | 0:00 |  | 0.75 | Bright guitars over synth and drums: friends, school, the city in the sun |
| everyday life | 9042207809 | Aerial (a) | KPM Main Series | 0:00 |  | 1 | Warm strings, piano, a far voice: an ordinary day |
| everyday life | 9040207128 | Soft Soundscape (a) | KPM Main Series | 0:00 |  | 1.15 | Piano with room around it: at home |
| everyday life | 9042208656 | Journey to You (a) | KPM Main Series | 0:00 |  | 1 | Gentle, on its way somewhere: work, love, years going by |
| everyday life | 9039664575 | Time and Tide (a) | KPM Trailers | 0:00 |  | 0.95 | A solo violin over moving strings: the years that count |
| life with money | 9042208447 | Fortune (a) | KPM Main Series | 0:00 |  | 0.95 | Rich and sure of itself: life with money |
| life with money | 9042207809 | Aerial (a) | KPM Main Series | 0:00 |  | 1 | Warm strings, piano, a far voice: an ordinary day |
| life with money | 9039664575 | Time and Tide (a) | KPM Trailers | 0:00 |  | 0.95 | A solo violin over moving strings: the years that count |
| a trip | 9042208877 | On a Voyage (a) | KPM Main Series | 0:00 |  | 0.95 | Bells and strings on the move: a trip |
| a trip | 9042208741 | High Road (a) | KPM Main Series | 0:00 |  | 0.95 | Warm and open: the wide streets |
| a sad time | 9046013411 | Unshakable Sorrow | Mpath | 0:00 |  | 1.1 | Piano and one horn, for somebody who isn't there any more |
| a sad time | 9039664287 | Lost Memories (a) | KPM Trailers | 0:00 |  | 1 | A cello that goes from sorrow to hope |
| a life ends, and you look back on it | 9042643024 | Fallen Empire | Cezame Trailers | 0:00 | 1:16 | 0.85 | A doomed piano, a choir at 1:16, then the piano alone again: a life ends |
| a life ends, and you look back on it | 9042932387 | Walking Home | Justement Music | 0:00 |  | 0.9 | A voice in the air, big piano chords, guitars: the whole life passes by |
| a life ends, and you look back on it | 9043380160 | I Will Make It Right (A) | Epic Score | 0:00 |  | 0.9 | Piano, a woman's voice, strings: looking back, and the next life |
| the city by day | 9042208526 | Octagon (a) | KPM Main Series | 0:00 |  | 0.95 | Synth and violins in motion: a big city by day |
| the city by day | 9042208198 | Lumen (a) | KPM Main Series | 0:00 |  | 0.95 | Piano, plucked strings, light on glass |
| the city by day | 9042207810 | Dawn Chorus (a) | KPM Main Series | 0:00 |  | 0.95 | Quick piano and strings: morning crowds |
| the city by day | 9042208741 | High Road (a) | KPM Main Series | 0:00 |  | 0.95 | Warm and open: the wide streets |
| the city by night | 9044794410 | At Night in the City (b) | KPM Main Series | 0:00 |  | 0.85 | Slow drums, a guitar, neon on wet ground (the version without singing) |
| the city by night | 9044798003 | Bring It On Down (c) | KPM Main Series | 0:00 |  | 0.85 | Mellow bass and pads: the late hours |
| the city by night | 9042208060 | Azure Sky (a) | KPM Main Series | 0:00 |  | 0.95 | A lone violin over the lights |
| the waterside by day | 9042208927 | Celestial Waters (a) | KPM Main Series | 0:00 |  | 0.95 | Harp and bright piano: water and quays |
| the waterside by day | 9042208741 | High Road (a) | KPM Main Series | 0:00 |  | 0.95 | Warm and open: the wide streets |
| the Association's desk | 9039664094 | Hour of the Ruler (a) | KPM Trailers | 0:00 | 1:02 | 0.95 | Violin and cello, then a drive at 1:02: people who mean business |
| the Association's desk | 9039663858 | Minimalism (a) | KPM Trailers | 0:00 |  | 0.95 | Strings that never stop working: desks, lists, licences |
| the forge | 9045862512 | Bronze (b) | KPM Main Series | 0:00 |  | 0.9 | Wood, strings and a rough synth pulse: hammer and fire |
| the forge | 9045863109 | Flame (b) | KPM Main Series | 0:00 |  | 0.9 | Old, dark, earthy: the smith who has seen it all |
| your guild | 9045516074 | We Take Care of Our Own (A) | Epic Score | 0:00 |  | 0.85 | Starts as a kind word, ends as a vow: a guild |
| your guild | 9045516532 | For My Family (A) | Epic Score | 0:00 |  | 0.85 | Gentle piano that grows strong for others |
| a Gate of old stone | 9039579467 | Four Ruins (a) | Juice Music | 0:00 |  | 0.95 | A soft voice, harp and piano among old stones |
| a Gate of old stone | 9042165005 | Ancient Temple (a) | KPM Main Series | 0:00 |  | 1.05 | A flute, deep drones: a place that was holy to someone |
| a Gate of ice | 9042041460 | Eternal Ice (a) | Juice Music | 0:00 |  | 1.1 | High strings and glassy piano: cold air |
| a Gate of fire | 9040207946 | Simmering Menace (a) | KPM Main Series | 0:00 |  | 1.05 | Low growls that swell and sink: heat under the floor |
| a Gate of fire | 9042165005 | Ancient Temple (a) | KPM Main Series | 0:00 |  | 1.05 | A flute, deep drones: a place that was holy to someone |
| a Gate that grows | 9039579671 | Forest Light (a) | Juice Music | 0:00 |  | 0.95 | Floating voices and plucked strings under leaves |
| a Gate that grows | 9039579326 | Isle of the Oaks (a) | Juice Music | 0:00 |  | 0.95 | Violin, harp, a far voice: a wood with a memory |
| a Gate deep down | 9040206659 | Spatial Abyss (a) | KPM Main Series | 0:00 |  | 1.05 | Heavy and slow: a long way down |
| a Gate deep down | 9039618747 | The Deepest Space (a) | KPM Main Series | 0:00 |  | 1.1 | Wide, low, still: dark water, caves |
| a Gate in the sky | 9039591498 | Ad Astra (a) | KPM Main Series | 0:00 |  | 1 | A choir under the stars, synth from 1:58: above the clouds |
| a Gate in the sky | 9045518985 | Sea of Stars (Mus) | Epic Score | 0:00 |  | 0.9 | The quiet version, without the drums: open sky |
| a Gate of machines | 9041887734 | Time Paradox Alternate | Cezame Trailers | 0:00 |  | 0.85 | A synth line and a small piano hook, no drums: machines still running |
| a Gate of machines | 9039618747 | The Deepest Space (a) | KPM Main Series | 0:00 |  | 1.1 | Wide, low, still: dark water, caves |
| a Gate of the dead | 9039591829 | Ad Mortem (a) | KPM Main Series | 0:00 |  | 1 | A grave choir and almost nothing else: crypts, and the Double Dungeon's halls |
| a Gate of the dead | 9042165005 | Ancient Temple (a) | KPM Main Series | 0:00 |  | 1.05 | A flute, deep drones: a place that was holy to someone |
| a Gate, close to its boss | 9040207318 | Veiled Threat (a) | KPM Main Series | 0:00 |  | 1 | It rises and falls and doesn't tell: something is near |
| a Gate, close to its boss | 9040207316 | Unsettling Atmosphere (a) | KPM Main Series | 0:00 |  | 1 | A picked guitar that won't settle: the second half of a Gate |
| a Gate, close to its boss | 9040207521 | Increasing Danger (a) | KPM Main Series | 0:00 |  | 0.95 | Strings that tighten: a high rank, close to the boss |
| inside a Red Gate | 9039362908 | After Forever Alternate | Cezame Trailers | 0:00 |  | 0.85 | A dark drone, no drums: a Red Gate has shut behind you |
| inside a Double Dungeon | 9039591829 | Ad Mortem (a) | KPM Main Series | 0:00 |  | 1 | A grave choir and almost nothing else: crypts, and the Double Dungeon's halls |
| a fight, ranks E to C | 9040158339 | Combat Ready | Kosinus Trailers | 0:30* | 1:20 | 0.78 | Guitars and drums, brave more than dark: a low Gate's fight |
| a fight, ranks E to C | 9043370114 | Hunting the Sorcerer (A) | Epic Score | 0:30* | 1:51 | 0.8 | Quick cello, then the orchestra and the choir break in |
| a fight, ranks E to C | 9040071654 | Hostile Lunar Takeover (A) | Epic Score | 0:00 | 1:45 | 0.8 | A bass guitar opens, the orchestra joins, the choir ends it |
| a fight, ranks E to C | 9043382477 | Escape From the Darkness (A) | Epic Score | 0:00 | 1:06 | 0.82 | Tense strings that find hope half way |
| a fight, rank B and up | 9043371402 | Race to the Artifact (A) | Epic Score | 0:00 | 1:35 | 0.78 | Goes at once; a chanting choir, a drop in the middle, one voice over the end |
| a fight, rank B and up | 9044585438 | Everything About to Be Lost (A) | Epic Score | 0:00 | 1:52 | 0.76 | Big hits from the first second, strings that keep climbing |
| a fight, rank B and up | 9045953992 | Hordes of Hades | Liquid Cinema | 0:00 |  | 0.72 | Full force at once: too many of them |
| a fight, rank B and up | 9045953483 | Last Man Standing | Liquid Cinema | 0:00 |  | 0.72 | Horns over a racing synth: a high rank's fight |
| a fight, rank B and up | 9044581775 | Attack Formation (A) | Epic Score | 0:40* | 1:58 | 0.78 | Noble strings turn desperate, the drums win |
| an elite or a Gate's guardian | 9040159657 | Thirst For Power | Kosinus Trailers | 0:25* |  | 0.76 | Metal guitars and a heavy bass: an elite |
| an elite or a Gate's guardian | 9043279645 | The Lurking Danger | Cezame Trailers | 0:39 | 1:06 | 0.76 | Synth and beat, faster at 1:32: an elite that is quicker than you |
| an elite or a Gate's guardian | 9042640867 | Nightfall | Cezame Trailers | 0:52 | 1:23 | 0.78 | Heavy drums, dead silence at 1:18, then everything: a guardian half way |
| a fight in a Red Gate | 9039360874 | After Forever | Cezame Trailers | 1:02 | 2:28 | 0.76 | The same piece with its drums and alarm: the Red Gate fights |
| a fight in a Red Gate | 9045950824 | Darkness Incarnate | Liquid Cinema | 0:00 |  | 0.72 | Relentless strings and burning brass: the Red Gate again |
| a fight in a Double Dungeon | 9043369912 | Game of Power (A) | Epic Score | 0:25* | 1:45 | 0.78 | Low strings and a chanting choir: the Double Dungeon wakes |
| a class trial | 9043381907 | You Must Calm Your Mind (A) | Epic Score | 0:00 | 2:01 | 0.8 | A frantic cello that finds its line: a class trial is against yourself |
| a Dungeon Break in the streets | 9038631011 | Code Red | Liquid Cinema | 0:00 |  | 0.74 | A far siren, then a heavy beat: monsters in the streets |
| a guild war or a battle for the city | 9045515252 | We Fight As One (A) | Epic Score | 0:00 | 1:34 | 0.78 | One string line, then everybody: a war of many |
| a duel | 9040158701 | Fearless Fighter | Kosinus Trailers | 0:00 | 1:46 | 0.78 | Drum fills, bass, guitars: two people and a ring |
| a duel | 9040159058 | Perilous Hour | Kosinus Trailers | 0:20* | 1:27 | 0.76 | Metal, faster and meaner: a duel for blood |
| a fight on an island | 9046445519 | Ancient Chevalry | Cezame China | 0:45* | 1:31 | 0.78 | Strings and flute at a gallop, choir and big drums at 1:31: fights on the islands |
| a fight on an island | 9045383164 | Lost Mountains | Cezame Trailers | 0:35 | 1:02 | 0.78 | Only drums and wood: the island pushes back |
| an island | 9046470383 | Splendor of Nature | Cezame Trailers | 0:00 | 1:48 | 0.85 | A quiet start and a wide view: the islands |
| an island | 9042208927 | Celestial Waters (a) | KPM Main Series | 0:00 |  | 0.95 | Harp and bright piano: water and quays |
| a boss, rank E or D | 9040070701 | Monoliths of Another Age (A) | Epic Score | 0:30* | 2:29 | 0.78 | Brass and punching drums, big but clear: an E or D boss |
| a boss, rank C or B | 9044584201 | Evil Overlord (A) | Epic Score | 0:00 | 2:40 | 0.76 | Thumps from the first second, then an orchestra that keeps pounding: a C or B boss |
| a boss, rank C or B | 9045951404 | Critical Damage | Liquid Cinema | 0:00 |  | 0.74 | A deep piano and a wailing synth, then drums and choir: a C or B boss with a story |
| a boss, rank A | 9043378693 | Summon The Light (A) | Epic Score | 0:00 | 2:01 | 0.78 | Hits hard at once, then one voice soars over the drums: an A boss |
| a boss, rank S | 9040027510 | Evil Lightning | Cezame Trailers | 0:37 | 1:27 | 0.76 | Piano and a children's choir, a break at 1:07, the storm at 1:27: an S boss |
| a boss above rank S | 9040026864 | Antigenesis | Cezame Trailers | 0:29 | 1:28 | 0.76 | Choir and orchestra, bigger at 1:28, only strings at 2:09, then the end of the world: above S |
| a boss above rank S | 9043378464 | Unlimited Power (A) | Epic Score | 0:00 | 1:44 | 0.78 | Brass like a wall, then a voice and strings: above S |
| a world boss | 9045519551 | Wings of Death | Epic Score | 0:00 | 2:17 | 0.78 | Something huge beats its wings before it attacks: a world boss |
| a boss's last phase | 9045953077 | A New End | Liquid Cinema | 1:00* |  | 0.72 | Punching strings that climb to a cry: a boss's last phase |
| a boss's last phase | 9039360869 | Skybreaker | Cezame Trailers | 1:52 | 2:29 | 0.76 | Starts where the drums do, the choir at 2:29: the last phase you will remember |
| a boss's last phase | 9042644853 | Dark End | Cezame Trailers | 1:32 | 2:01 | 0.76 | The second build, then choir at 2:01: a last phase that turns your way |
| a Gate cleared | 9043164626 | The Way Forward Sting D | 2nd Foundation Music | 0:00 |  | 0.9 | Proud strings and brass that finish: a Gate is cleared |
| a Gate cleared | 9043168183 | Awakening to Purpose Sting D | 2nd Foundation Music | 0:00 |  | 0.9 | Horns and strings, serious: cleared, and it cost something |
| a duel won | 9043166374 | From Lost Times Sting C | 2nd Foundation Music | 0:00 |  | 0.9 | Drums, horns, a strong last note: a duel won |
| a great boss is down | 9043484557 | Power To The People | Kosinus Trailers | 0:00 |  | 0.8 | Forty seconds of a finale: a great boss is down |
| a great boss is down | 9040070369 | Infinite Power (END) | Epic Score | 0:00 |  | 0.8 | Only the big end of the piece: a great boss is down |
| a defeat | 9043163620 | Sorrowful Reflection Sting B | 2nd Foundation Music | 0:00 |  | 1 | A sad piano, ten seconds: you lost |
| a defeat | 9044413402 | Depths of Grief Sting B | 2nd Foundation Music | 0:00 |  | 1 | Strings and a mournful last note: you lost |
| a defeat | 9046024212 | Unshakable Sorrow - Sting 2 | Mpath | 0:00 |  | 1.05 | The piano and the horn once more: a great loss |
| a Monarch is crowned | 9039361176 | Dawn of a New Era | Cezame Trailers | 0:00 | 1:23 | 0.8 | Proud and slow, the choir at 1:23: a Monarch is crowned |
| your power wakes | 9043381075 | You Have an Incredible Gift (A) | Epic Score | 0:00 | 1:35 | 0.88 | Piano, cello, then a voice that takes off: your power wakes |
| your power wakes | 9043379942 | Accept What You've Become (A) | Epic Score | 0:00 | 1:05 | 0.88 | Careful, then certain: it wakes a second time |
| a new rank | 9043368831 | Heroes are Coming (END) | Epic Score | 0:00 |  | 0.8 | The great ending of a longer piece: a new rank |
