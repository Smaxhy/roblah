--[[
	THE SCORE (BitLeveling): every track the game plays, where it plays and why it was picked.
	Data only. client/Music plays it, client/MusicWatch says which cue the moment asks for.
	(docs/MUSIC.md is this table in words; tools/sfx/verify_ids.py checks every id on the store and
	writes that table: python3 tools/sfx/verify_ids.py --music)

	The sound of it: a quiet piano or one voice that grows into big drums, strings, a choir, guitars
	and synth. The quiet is as much a part of it as the big part, so walking is soft and often
	silent, and a fight starts where its track is already strong.

	TRACKS, one line each (the checker reads them line by line):
		id, name, by    as the store's own record has them: Roblox's licensed library, free in
		                every experience. Nothing here was uploaded
		len             seconds, by the library
		from            the second it starts at when it comes in (a fight skips a slow intro)
		rise            the second its biggest part begins: a boss's last phase jumps there
		guess           true: `from` isn't in the library's own words, it was reckoned. The seconds
		                without it come from the track's description, or from the length of its
		                "END" version (full length less that is where the big end begins)
		gain            how loud it is set, so that all of them sit at one level (1 = as it is)
		why             why it is here

	CUES: a moment -> its tracks.
		kind    "bed"    under a place: plays through, then leaves quiet for `rest` seconds
		        "fight"  runs on from track to track while the fight does
		        "sting"  once, over nothing else: a win, a loss, a rank
		level   how loud beside the rest
		rest    { least, most } seconds of only the world's own sound between two tracks
		through true: a Gate or an island. The music never stops there: one track runs into the next,
		        and the walk comes back while the fight's track is still fading
		group   beds of one group don't change under you before Config.music.hold is over
		order   true: play them in this order, not by chance
		own     the owner's own upload that wins if its number is set on client/Music
		hold    a sting ends (fading) after this many seconds, whatever its length
		back    the cue to borrow from when none of its own will load
]]

local Score = {}

Score.TRACKS = {
	-- ── the title and the way in ──
	destiny = { id = 9043380532, name = "This Is Your Destiny (A)", by = "Epic Score", len = 190, from = 0, rise = 98, gain = 0.85, why = "Small piano and guitar, one woman's voice, then the drums and the whole theme: the game in three minutes" },
	reach = { id = 9042645060, name = "Destiny in Reach", by = "Cezame Trailers", len = 181, from = 0, rise = 112, gain = 0.8, why = "Piano and strings that open into a choir: the title again, prouder" },
	avenger = { id = 9042645063, name = "Avenger Fate", by = "Cezame Trailers", len = 174, from = 0, rise = 100, gain = 0.8, why = "Lone piano, choir at 0:49, the top at 1:40: the opening film rises the same way" },
	magicNight = { id = 9039664650, name = "Magical Night (a)", by = "KPM Trailers", len = 135, from = 0, gain = 1.05, why = "A plain piano figure with something hidden in it: who will you be?" },
	contemplation = { id = 9039363793, name = "Contemplation Alternate", by = "Cezame Trailers", len = 176, from = 0, rise = 108, gain = 0.95, why = "Calm strings and piano that turn hopeful, without drums" },

	-- ── a life ──
	outsideRealm = { id = 9042208507, name = "Outside Realm (a)", by = "KPM Main Series", len = 158, from = 0, gain = 1, why = "Music box and a voice without words: being small" },
	silver = { id = 9040207519, name = "Silver Soundscape (a)", by = "KPM Main Series", len = 119, from = 0, gain = 1.15, why = "Soft piano and woodwind, almost nothing: a slow summer" },
	blossoming = { id = 9042208179, name = "The Blossoming (a)", by = "KPM Main Series", len = 125, from = 0, gain = 1, why = "Light, moving forward: growing up" },
	skyline = { id = 9047527587, name = "Skyline City", by = "The Box", len = 172, from = 0, gain = 0.75, why = "Bright guitars over synth and drums: friends, school, the city in the sun" },
	aerial = { id = 9042207809, name = "Aerial (a)", by = "KPM Main Series", len = 147, from = 0, gain = 1, why = "Warm strings, piano, a far voice: an ordinary day" },
	softScape = { id = 9040207128, name = "Soft Soundscape (a)", by = "KPM Main Series", len = 153, from = 0, gain = 1.15, why = "Piano with room around it: at home" },
	journeyTo = { id = 9042208656, name = "Journey to You (a)", by = "KPM Main Series", len = 130, from = 0, gain = 1, why = "Gentle, on its way somewhere: work, love, years going by" },
	timeTide = { id = 9039664575, name = "Time and Tide (a)", by = "KPM Trailers", len = 165, from = 0, gain = 0.95, why = "A solo violin over moving strings: the years that count" },
	fortune = { id = 9042208447, name = "Fortune (a)", by = "KPM Main Series", len = 204, from = 0, gain = 0.95, why = "Rich and sure of itself: life with money" },
	voyage = { id = 9042208877, name = "On a Voyage (a)", by = "KPM Main Series", len = 208, from = 0, gain = 0.95, why = "Bells and strings on the move: a trip" },

	-- ── the sad ones ──
	sorrow = { id = 9046013411, name = "Unshakable Sorrow", by = "Mpath", len = 212, from = 0, gain = 1.1, why = "Piano and one horn, for somebody who isn't there any more" },
	lostMemories = { id = 9039664287, name = "Lost Memories (a)", by = "KPM Trailers", len = 148, from = 0, gain = 1, why = "A cello that goes from sorrow to hope" },
	fallenEmpire = { id = 9042643024, name = "Fallen Empire", by = "Cezame Trailers", len = 152, from = 0, rise = 76, gain = 0.85, why = "A doomed piano, a choir at 1:16, then the piano alone again: a life ends" },
	makeItRight = { id = 9043380160, name = "I Will Make It Right (A)", by = "Epic Score", len = 134, from = 0, gain = 0.9, why = "Piano, a woman's voice, strings: looking back, and the next life" },
	walkingHome = { id = 9042932387, name = "Walking Home", by = "Justement Music", len = 176, from = 0, gain = 0.9, why = "A voice in the air, big piano chords, guitars: the whole life passes by" },

	-- ── the city ──
	octagon = { id = 9042208526, name = "Octagon (a)", by = "KPM Main Series", len = 218, from = 0, gain = 0.95, why = "Synth and violins in motion: a big city by day" },
	lumen = { id = 9042208198, name = "Lumen (a)", by = "KPM Main Series", len = 178, from = 0, gain = 0.95, why = "Piano, plucked strings, light on glass" },
	dawnChorus = { id = 9042207810, name = "Dawn Chorus (a)", by = "KPM Main Series", len = 149, from = 0, gain = 0.95, why = "Quick piano and strings: morning crowds" },
	highRoad = { id = 9042208741, name = "High Road (a)", by = "KPM Main Series", len = 191, from = 0, gain = 0.95, why = "Warm and open: the wide streets" },
	celestialWaters = { id = 9042208927, name = "Celestial Waters (a)", by = "KPM Main Series", len = 178, from = 0, gain = 0.95, why = "Harp and bright piano: water and quays" },
	atNight = { id = 9044794410, name = "At Night in the City (b)", by = "KPM Main Series", len = 197, from = 0, gain = 0.85, why = "Slow drums, a guitar, neon on wet ground (the version without singing)" },
	bringDown = { id = 9044798003, name = "Bring It On Down (c)", by = "KPM Main Series", len = 160, from = 0, gain = 0.85, why = "Mellow bass and pads: the late hours" },
	azure = { id = 9042208060, name = "Azure Sky (a)", by = "KPM Main Series", len = 250, from = 0, gain = 0.95, why = "A lone violin over the lights" },
	ruler = { id = 9039664094, name = "Hour of the Ruler (a)", by = "KPM Trailers", len = 144, from = 0, rise = 62, gain = 0.95, why = "Violin and cello, then a drive at 1:02: people who mean business" },
	minimalism = { id = 9039663858, name = "Minimalism (a)", by = "KPM Trailers", len = 173, from = 0, gain = 0.95, why = "Strings that never stop working: desks, lists, licenses" },
	bronze = { id = 9045862512, name = "Bronze (b)", by = "KPM Main Series", len = 133, from = 0, gain = 0.9, why = "Wood, strings and a rough synth pulse: hammer and fire" },
	flame = { id = 9045863109, name = "Flame (b)", by = "KPM Main Series", len = 127, from = 0, gain = 0.9, why = "Old, dark, earthy: the smith who has seen it all" },
	ourOwn = { id = 9045516074, name = "We Take Care of Our Own (A)", by = "Epic Score", len = 220, from = 0, gain = 0.85, why = "Starts as a kind word, ends as a vow: a guild" },
	family = { id = 9045516532, name = "For My Family (A)", by = "Epic Score", len = 219, from = 0, gain = 0.85, why = "Gentle piano that grows strong for others" },

	-- ── walking a Gate ──
	fourRuins = { id = 9039579467, name = "Four Ruins (a)", by = "Juice Music", len = 219, from = 0, gain = 0.95, why = "A soft voice, harp and piano among old stones" },
	ancientTemple = { id = 9042165005, name = "Ancient Temple (a)", by = "KPM Main Series", len = 162, from = 0, gain = 1.05, why = "A flute, deep drones: a place that was holy to someone" },
	eternalIce = { id = 9042041460, name = "Eternal Ice (a)", by = "Juice Music", len = 205, from = 0, gain = 1.1, why = "High strings and glassy piano: cold air" },
	simmering = { id = 9040207946, name = "Simmering Menace (a)", by = "KPM Main Series", len = 181, from = 0, gain = 1.05, why = "Low growls that swell and sink: heat under the floor" },
	forestLight = { id = 9039579671, name = "Forest Light (a)", by = "Juice Music", len = 201, from = 0, gain = 0.95, why = "Floating voices and plucked strings under leaves" },
	oaks = { id = 9039579326, name = "Isle of the Oaks (a)", by = "Juice Music", len = 232, from = 0, gain = 0.95, why = "Violin, harp, a far voice: a wood with a memory" },
	abyss = { id = 9040206659, name = "Spatial Abyss (a)", by = "KPM Main Series", len = 146, from = 0, gain = 1.05, why = "Heavy and slow: a long way down" },
	deepest = { id = 9039618747, name = "The Deepest Space (a)", by = "KPM Main Series", len = 178, from = 0, gain = 1.1, why = "Wide, low, still: dark water, caves" },
	adAstra = { id = 9039591498, name = "Ad Astra (a)", by = "KPM Main Series", len = 249, from = 0, gain = 1, why = "A choir under the stars, synth from 1:58: above the clouds" },
	seaOfStars = { id = 9045518985, name = "Sea of Stars (Mus)", by = "Epic Score", len = 160, from = 0, gain = 0.9, why = "The quiet version, without the drums: open sky" },
	paradox = { id = 9041887734, name = "Time Paradox Alternate", by = "Cezame Trailers", len = 187, from = 0, gain = 0.85, why = "A synth line and a small piano hook, no drums: machines still running" },
	adMortem = { id = 9039591829, name = "Ad Mortem (a)", by = "KPM Main Series", len = 240, from = 0, gain = 1, why = "A grave choir and almost nothing else: crypts, and the Double Dungeon's halls" },
	veiled = { id = 9040207318, name = "Veiled Threat (a)", by = "KPM Main Series", len = 144, from = 0, gain = 1, why = "It rises and falls and doesn't tell: something is near" },
	unsettling = { id = 9040207316, name = "Unsettling Atmosphere (a)", by = "KPM Main Series", len = 129, from = 0, gain = 1, why = "A picked guitar that won't settle: the second half of a Gate" },
	increasing = { id = 9040207521, name = "Increasing Danger (a)", by = "KPM Main Series", len = 141, from = 0, gain = 0.95, why = "Strings that tighten: a high rank, close to the boss" },

	-- ── fights ──
	combatReady = { id = 9040158339, name = "Combat Ready", by = "Kosinus Trailers", len = 138, from = 30, rise = 80, gain = 0.78, guess = true, why = "Guitars and drums, brave more than dark: a low Gate's fight" },
	hunting = { id = 9043370114, name = "Hunting the Sorcerer (A)", by = "Epic Score", len = 192, from = 30, rise = 111, gain = 0.8, guess = true, why = "Quick cello, then the orchestra and the choir break in" },
	lunar = { id = 9040071654, name = "Hostile Lunar Takeover (A)", by = "Epic Score", len = 186, from = 0, rise = 105, gain = 0.8, why = "A bass guitar opens, the orchestra joins, the choir ends it" },
	escape = { id = 9043382477, name = "Escape From the Darkness (A)", by = "Epic Score", len = 125, from = 0, rise = 66, gain = 0.82, why = "Tense strings that find hope half way" },
	artifact = { id = 9043371402, name = "Race to the Artifact (A)", by = "Epic Score", len = 190, from = 0, rise = 95, gain = 0.78, why = "Goes at once; a chanting choir, a drop in the middle, one voice over the end" },
	aboutToBeLost = { id = 9044585438, name = "Everything About to Be Lost (A)", by = "Epic Score", len = 147, from = 0, rise = 112, gain = 0.76, why = "Big hits from the first second, strings that keep climbing" },
	hades = { id = 9045953992, name = "Hordes of Hades", by = "Liquid Cinema", len = 162, from = 0, gain = 0.72, why = "Full force at once: too many of them" },
	lastStanding = { id = 9045953483, name = "Last Man Standing", by = "Liquid Cinema", len = 137, from = 0, gain = 0.72, why = "Horns over a racing synth: a high rank's fight" },
	formation = { id = 9044581775, name = "Attack Formation (A)", by = "Epic Score", len = 231, from = 40, rise = 118, gain = 0.78, guess = true, why = "Noble strings turn desperate, the drums win" },
	thirst = { id = 9040159657, name = "Thirst For Power", by = "Kosinus Trailers", len = 151, from = 25, gain = 0.76, guess = true, why = "Metal guitars and a heavy bass: an elite" },
	lurking = { id = 9043279645, name = "The Lurking Danger", by = "Cezame Trailers", len = 128, from = 39, rise = 66, gain = 0.76, why = "Synth and beat, faster at 1:32: an elite that is quicker than you" },
	nightfall = { id = 9042640867, name = "Nightfall", by = "Cezame Trailers", len = 143, from = 52, rise = 83, gain = 0.78, why = "Heavy drums, dead silence at 1:18, then everything: a guardian half way" },

	-- ── bosses ──
	monoliths = { id = 9040070701, name = "Monoliths of Another Age (A)", by = "Epic Score", len = 222, from = 30, rise = 149, gain = 0.78, guess = true, why = "Brass and punching drums, big but clear: an E or D boss" },
	overlord = { id = 9044584201, name = "Evil Overlord (A)", by = "Epic Score", len = 199, from = 0, rise = 160, gain = 0.76, why = "Thumps from the first second, then an orchestra that keeps pounding: a C or B boss" },
	critical = { id = 9045951404, name = "Critical Damage", by = "Liquid Cinema", len = 144, from = 0, gain = 0.74, why = "A deep piano and a wailing synth, then drums and choir: a C or B boss with a story" },
	summon = { id = 9043378693, name = "Summon The Light (A)", by = "Epic Score", len = 144, from = 0, rise = 121, gain = 0.78, why = "Hits hard at once, then one voice soars over the drums: an A boss" },
	evilLightning = { id = 9040027510, name = "Evil Lightning", by = "Cezame Trailers", len = 200, from = 37, rise = 87, gain = 0.76, why = "Piano and a children's choir, a break at 1:07, the storm at 1:27: an S boss" },
	antigenesis = { id = 9040026864, name = "Antigenesis", by = "Cezame Trailers", len = 234, from = 29, rise = 88, gain = 0.76, why = "Choir and orchestra, bigger at 1:28, only strings at 2:09, then the end of the world: above S" },
	unlimited = { id = 9043378464, name = "Unlimited Power (A)", by = "Epic Score", len = 183, from = 0, rise = 104, gain = 0.78, why = "Brass like a wall, then a voice and strings: above S" },
	newEnd = { id = 9045953077, name = "A New End", by = "Liquid Cinema", len = 168, from = 60, gain = 0.72, guess = true, why = "Punching strings that climb to a cry: a boss's last phase" },
	skybreaker = { id = 9039360869, name = "Skybreaker", by = "Cezame Trailers", len = 209, from = 112, rise = 149, gain = 0.76, why = "Starts where the drums do, the choir at 2:29: the last phase you will remember" },
	darkEnd = { id = 9042644853, name = "Dark End", by = "Cezame Trailers", len = 194, from = 92, rise = 121, gain = 0.76, why = "The second build, then choir at 2:01: a last phase that turns your way" },

	-- ── the special places and days ──
	foreverWalk = { id = 9039362908, name = "After Forever Alternate", by = "Cezame Trailers", len = 200, from = 0, gain = 0.85, why = "A dark drone, no drums: a Red Gate has shut behind you" },
	forever = { id = 9039360874, name = "After Forever", by = "Cezame Trailers", len = 200, from = 62, rise = 148, gain = 0.76, why = "The same piece with its drums and alarm: the Red Gate fights" },
	darkness = { id = 9045950824, name = "Darkness Incarnate", by = "Liquid Cinema", len = 150, from = 0, gain = 0.72, why = "Relentless strings and burning brass: the Red Gate again" },
	gameOfPower = { id = 9043369912, name = "Game of Power (A)", by = "Epic Score", len = 199, from = 25, rise = 105, gain = 0.78, guess = true, why = "Low strings and a chanting choir: the Double Dungeon wakes" },
	codeRed = { id = 9038631011, name = "Code Red", by = "Liquid Cinema", len = 165, from = 0, gain = 0.74, why = "A far siren, then a heavy beat: monsters in the streets" },
	wings = { id = 9045519551, name = "Wings of Death", by = "Epic Score", len = 217, from = 0, rise = 137, gain = 0.78, why = "Something huge beats its wings before it attacks: a world boss" },
	fightAsOne = { id = 9045515252, name = "We Fight As One (A)", by = "Epic Score", len = 199, from = 0, rise = 94, gain = 0.78, why = "One string line, then everybody: a war of many" },
	fearless = { id = 9040158701, name = "Fearless Fighter", by = "Kosinus Trailers", len = 184, from = 0, rise = 106, gain = 0.78, why = "Drum fills, bass, guitars: two people and a ring" },
	perilous = { id = 9040159058, name = "Perilous Hour", by = "Kosinus Trailers", len = 146, from = 20, rise = 87, gain = 0.76, guess = true, why = "Metal, faster and meaner: a duel for blood" },
	splendor = { id = 9046470383, name = "Splendor of Nature", by = "Cezame Trailers", len = 197, from = 0, rise = 108, gain = 0.85, why = "A quiet start and a wide view: the islands" },
	chevalry = { id = 9046445519, name = "Ancient Chevalry", by = "Cezame China", len = 176, from = 45, rise = 91, gain = 0.78, guess = true, why = "Strings and flute at a gallop, choir and big drums at 1:31: fights on the islands" },
	lostMountains = { id = 9045383164, name = "Lost Mountains", by = "Cezame Trailers", len = 112, from = 35, rise = 62, gain = 0.78, why = "Only drums and wood: the island pushes back" },
	calmYourMind = { id = 9043381907, name = "You Must Calm Your Mind (A)", by = "Epic Score", len = 204, from = 0, rise = 121, gain = 0.8, why = "A frantic cello that finds its line: a class trial is against yourself" },
	newEra = { id = 9039361176, name = "Dawn of a New Era", by = "Cezame Trailers", len = 180, from = 0, rise = 83, gain = 0.8, why = "Proud and slow, the choir at 1:23: a Monarch is crowned" },
	gift = { id = 9043381075, name = "You Have an Incredible Gift (A)", by = "Epic Score", len = 156, from = 0, rise = 95, gain = 0.88, why = "Piano, cello, then a voice that takes off: your power wakes" },
	becoming = { id = 9043379942, name = "Accept What You've Become (A)", by = "Epic Score", len = 146, from = 0, rise = 65, gain = 0.88, why = "Careful, then certain: it wakes a second time" },
	heroesEnd = { id = 9043368831, name = "Heroes are Coming (END)", by = "Epic Score", len = 92, from = 0, gain = 0.8, why = "The great ending of a longer piece: a new rank" },

	-- ── short endings ──
	wayForward = { id = 9043164626, name = "The Way Forward Sting D", by = "2nd Foundation Music", len = 18, from = 0, gain = 0.9, why = "Proud strings and brass that finish: a Gate is cleared" },
	toPurpose = { id = 9043168183, name = "Awakening to Purpose Sting D", by = "2nd Foundation Music", len = 16, from = 0, gain = 0.9, why = "Horns and strings, serious: cleared, and it cost something" },
	lostTimes = { id = 9043166374, name = "From Lost Times Sting C", by = "2nd Foundation Music", len = 15, from = 0, gain = 0.9, why = "Drums, horns, a strong last note: a duel won" },
	toThePeople = { id = 9043484557, name = "Power To The People", by = "Kosinus Trailers", len = 40, from = 0, gain = 0.8, why = "Forty seconds of a finale: a great boss is down" },
	infinite = { id = 9040070369, name = "Infinite Power (END)", by = "Epic Score", len = 41, from = 0, gain = 0.8, why = "Only the big end of the piece: a great boss is down" },
	reflection = { id = 9043163620, name = "Sorrowful Reflection Sting B", by = "2nd Foundation Music", len = 10, from = 0, gain = 1, why = "A sad piano, ten seconds: you lost" },
	grief = { id = 9044413402, name = "Depths of Grief Sting B", by = "2nd Foundation Music", len = 10, from = 0, gain = 1, why = "Strings and a mournful last note: you lost" },
	sorrowEnd = { id = 9046024212, name = "Unshakable Sorrow - Sting 2", by = "Mpath", len = 23, from = 0, gain = 1.05, why = "The piano and the horn once more: a great loss" },
} :: { [string]: any }

local LIFE, WALK, CITY = { 25, 60 }, { 0, 0 }, { 45, 110 }

Score.CUES = {
	title = { kind = "bed", level = 1, rest = { 2, 4 }, order = true, own = "Threshold", tracks = { "destiny", "reach" }, say = "the title" },
	opening = { kind = "bed", level = 1, rest = { 2, 4 }, tracks = { "avenger" }, say = "the opening film" },
	creator = { kind = "bed", level = 0.85, rest = { 4, 8 }, own = "AfterRain", tracks = { "magicNight", "contemplation" }, say = "making a character" },

	childhood = { kind = "bed", group = "life", level = 0.8, rest = LIFE, own = "AfterRain", tracks = { "outsideRealm", "silver" }, say = "being a child" },
	school = { kind = "bed", group = "life", level = 0.8, rest = LIFE, own = "AfterRain", tracks = { "blossoming", "skyline" }, say = "school years" },
	life = { kind = "bed", group = "life", level = 0.8, rest = LIFE, own = "AfterRain", tracks = { "aerial", "softScape", "journeyTo", "timeTide" }, say = "everyday life" },
	rich = { kind = "bed", group = "life", level = 0.8, rest = LIFE, own = "AfterRain", tracks = { "fortune", "aerial", "timeTide" }, say = "life with money" },
	trip = { kind = "bed", group = "life", level = 0.85, rest = { 10, 20 }, tracks = { "voyage", "highRoad" }, say = "a trip" },
	sad = { kind = "bed", group = "life", level = 0.85, rest = { 12, 25 }, tracks = { "sorrow", "lostMemories" }, say = "a sad time" },
	death = { kind = "bed", level = 0.95, rest = { 3, 6 }, order = true, tracks = { "fallenEmpire", "walkingHome", "makeItRight" }, say = "a life ends, and you look back on it" },

	cityDay = { kind = "bed", group = "city", level = 0.7, rest = CITY, tracks = { "octagon", "lumen", "dawnChorus", "highRoad" }, say = "the city by day" },
	cityNight = { kind = "bed", group = "city", level = 0.7, rest = CITY, tracks = { "atNight", "bringDown", "azure" }, say = "the city by night" },
	harbour = { kind = "bed", group = "city", level = 0.7, rest = CITY, tracks = { "celestialWaters", "highRoad" }, back = "cityDay", say = "the waterside by day" },
	association = { kind = "bed", level = 0.7, rest = { 10, 25 }, tracks = { "ruler", "minimalism" }, say = "the Association's desk" },
	forge = { kind = "bed", level = 0.75, rest = { 8, 20 }, tracks = { "bronze", "flame" }, say = "the forge" },
	guild = { kind = "bed", level = 0.75, rest = { 10, 25 }, tracks = { "ourOwn", "family" }, say = "your guild" },

	walkRuins = { kind = "bed", through = true, level = 0.75, rest = WALK, own = "AfterRain", tracks = { "fourRuins", "ancientTemple" }, say = "a Gate of old stone" },
	walkIce = { kind = "bed", through = true, level = 0.75, rest = WALK, own = "AfterRain", tracks = { "eternalIce" }, back = "walkSky", say = "a Gate of ice" },
	walkFire = { kind = "bed", through = true, level = 0.75, rest = WALK, own = "AfterRain", tracks = { "simmering", "ancientTemple" }, say = "a Gate of fire" },
	walkForest = { kind = "bed", through = true, level = 0.75, rest = WALK, own = "AfterRain", tracks = { "forestLight", "oaks" }, say = "a Gate that grows" },
	walkDeep = { kind = "bed", through = true, level = 0.75, rest = WALK, own = "AfterRain", tracks = { "abyss", "deepest" }, say = "a Gate deep down" },
	walkSky = { kind = "bed", through = true, level = 0.75, rest = WALK, own = "AfterRain", tracks = { "adAstra", "seaOfStars" }, say = "a Gate in the sky" },
	walkMachine = { kind = "bed", through = true, level = 0.75, rest = WALK, own = "AfterRain", tracks = { "paradox", "deepest" }, say = "a Gate of machines" },
	walkDead = { kind = "bed", through = true, level = 0.75, rest = WALK, own = "AfterRain", tracks = { "adMortem", "ancientTemple" }, say = "a Gate of the dead" },
	uneasy = { kind = "bed", through = true, level = 0.75, rest = WALK, tracks = { "veiled", "unsettling", "increasing" }, say = "a Gate, close to its boss" },
	redWalk = { kind = "bed", through = true, level = 0.8, rest = WALK, tracks = { "foreverWalk" }, back = "uneasy", say = "inside a Red Gate" },
	doubleWalk = { kind = "bed", through = true, level = 0.8, rest = WALK, tracks = { "adMortem" }, back = "uneasy", say = "inside a Double Dungeon" },

	fight = { kind = "fight", level = 0.95, own = "Breach", tracks = { "combatReady", "hunting", "lunar", "escape" }, say = "a fight, ranks E to C" },
	fightHigh = { kind = "fight", level = 1, own = "Breach", tracks = { "artifact", "aboutToBeLost", "hades", "lastStanding", "formation" }, back = "fight", say = "a fight, rank B and up" },
	beneathWalk = { kind = "bed", through = true, level = 0.8, rest = WALK, tracks = { "abyss", "adMortem" }, back = "doubleWalk", say = "the dungeon under the world" },
	systemGuards = { kind = "fight", boss = true, level = 1.08, own = "LastLight", tracks = { "darkness" }, back = "bossTop", say = "THE SYSTEM's four guardians" },
	systemBoss = { kind = "fight", boss = true, level = 1.14, own = "LastLight", tracks = { "antigenesis" }, back = "bossTop", say = "THE SYSTEM itself" },
	elite = { kind = "fight", level = 1, own = "Breach", tracks = { "thirst", "lurking", "nightfall" }, back = "fightHigh", say = "an elite or a Gate's guardian" },
	redFight = { kind = "fight", level = 1, own = "Breach", tracks = { "forever", "darkness" }, back = "fightHigh", say = "a fight in a Red Gate" },
	doubleFight = { kind = "fight", level = 1, own = "Breach", tracks = { "gameOfPower" }, back = "fightHigh", say = "a fight in a Double Dungeon" },
	trial = { kind = "fight", level = 1, own = "Breach", tracks = { "calmYourMind" }, back = "fightHigh", say = "a class trial" },
	streetBreak = { kind = "fight", level = 0.95, own = "Breach", tracks = { "codeRed" }, back = "fight", say = "a Dungeon Break in the streets" },
	war = { kind = "fight", level = 0.95, own = "Breach", tracks = { "fightAsOne" }, back = "fightHigh", say = "a guild war or a battle for the city" },
	duel = { kind = "fight", level = 0.95, own = "Breach", tracks = { "fearless", "perilous" }, back = "fight", say = "a duel" },
	islandFight = { kind = "fight", level = 0.95, own = "Breach", tracks = { "chevalry", "lostMountains" }, back = "fight", say = "a fight on an island" },
	island = { kind = "bed", through = true, level = 0.75, rest = WALK, tracks = { "splendor", "celestialWaters" }, say = "an island" },

	bossLow = { kind = "fight", boss = true, level = 1.05, own = "LastLight", tracks = { "monoliths" }, back = "bossMid", say = "a boss, rank E or D" },
	bossMid = { kind = "fight", boss = true, level = 1.05, own = "LastLight", tracks = { "overlord", "critical" }, back = "bossHigh", say = "a boss, rank C or B" },
	bossHigh = { kind = "fight", boss = true, level = 1.08, own = "LastLight", tracks = { "summon" }, back = "bossMid", say = "a boss, rank A" },
	bossS = { kind = "fight", boss = true, level = 1.1, own = "LastLight", tracks = { "evilLightning" }, back = "bossHigh", say = "a boss, rank S" },
	bossTop = { kind = "fight", boss = true, level = 1.12, own = "LastLight", tracks = { "antigenesis", "unlimited" }, back = "bossS", say = "a boss above rank S" },
	worldBoss = { kind = "fight", boss = true, level = 1.05, own = "LastLight", tracks = { "wings" }, back = "bossHigh", say = "a world boss" },
	bossLast = { kind = "fight", boss = true, level = 1.12, own = "LastLight", tracks = { "newEnd", "skybreaker", "darkEnd" }, back = "bossHigh", say = "a boss's last phase" },

	-- (over whatever fight it is, as long as the six wings are open: Music.power)
	archMode = { kind = "fight", over = true, level = 1.12, own = "LastLight", tracks = { "unlimited", "skybreaker" }, back = "bossTop", say = "the Arch Monarch's own mode" },

	win = { kind = "sting", level = 1, after = 14, tracks = { "wayForward", "toPurpose" }, say = "a Gate cleared" },
	winSmall = { kind = "sting", level = 0.9, after = 8, tracks = { "lostTimes" }, say = "a duel won" },
	winBig = { kind = "sting", level = 1.05, after = 20, tracks = { "toThePeople", "infinite" }, back = "win", say = "a great boss is down" },
	lose = { kind = "sting", level = 1, after = 14, tracks = { "reflection", "grief", "sorrowEnd" }, say = "a defeat" },
	crowning = { kind = "sting", level = 1.05, after = 20, hold = 128, tracks = { "newEra" }, say = "a Monarch is crowned" },
	awakening = { kind = "sting", level = 1, after = 20, hold = 150, tracks = { "gift", "becoming" }, order = true, say = "your power wakes" },
	rankUp = { kind = "sting", level = 1, after = 15, hold = 60, tracks = { "heroesEnd" }, say = "a new rank" },
} :: { [string]: any }

-- what everything falls back on when a cue's own tracks and its `back` won't load
Score.SAFE = { bed = "life", fight = "fightHigh", sting = "win" }

-- the older names of a mood (Content's districts, the world's events), as cues
Score.ALIAS = {
	battle = "fight", intense = "fightHigh", angry = "fightHigh", boss = "bossMid", hero = "bossHigh",
	calm = "life", semi = "life", relaxing = "childhood", uplifting = "trip", emotional = "sad", goofy = "school", vocal = "title", scary = "uneasy",
	raidDepths = "uneasy", raidBoss = "bossHigh", ring = "duel", deepForest = "walkForest", bellReef = "island",
}

-- a Gate's theme -> the family its walk belongs to
Score.FAMILY = {}
for family, themes in {
	walkRuins = "fort ruin colosseum throne citadel sanctum library mirror upturned kingsroad giant orchard pantry papergarden toybox market firstgate quarry worldspine opera hourglass examhall ledgerhall stairhall measureroom kw_corrow kw_isaura kw_marrowen kw_saverne",
	walkIce = "ice snowfield crevasse glasssea glasswood",
	walkFire = "forge lavatube obsidian caldera bastion warcamp lair dyingstar eclipse",
	walkForest = "grove jungle bamboo thornmaze roots mushroom bog lilypond nest hive burrows den",
	walkDeep = "cavern mine coral drowned slime leviathan rift wreck",
	walkSky = "skyisle stormpeak ridge roost starfall celestial saltflat choir coast observatory",
	walkMachine = "clockwork subway street luggage funfair carnival lastshow",
	walkDead = "crypt tomb graveyard lichtower manor cathedral nightschool",
} do
	for theme in string.gmatch(themes, "%S+") do
		Score.FAMILY[theme] = family
	end
end

function Score.cue(name: string?): (any, string?)
	if not name then
		return nil, nil
	end
	local key = if Score.CUES[name] then name else Score.ALIAS[name]
	return key and Score.CUES[key], key
end

-- the walk of a Gate: by its family, and uneasy in its second half
function Score.walk(theme: string?, kind: string?, room: any?): string
	if theme == "beneath" then
		return "beneathWalk"
	elseif kind == "red" then
		return "redWalk"
	elseif kind == "double" then
		return "doubleWalk"
	end
	local at, of = room and tonumber(room.index) or 1, room and tonumber(room.count) or 1
	if of >= 3 and at > of / 2 then
		return "uneasy"
	end
	return Score.FAMILY[theme or ""] or "walkRuins"
end

function Score.fight(rank: number?, kind: string?, trial: boolean?): string
	if kind == "red" then
		return "redFight"
	elseif kind == "double" then
		return "doubleFight"
	elseif kind == "break" then
		return "streetBreak"
	elseif kind == "duel" then
		return "duel"
	elseif trial then
		return "trial"
	end
	return if (rank or 1) >= 4 then "fightHigh" else "fight"
end

-- a boss by the Gate's rank (1 = E .. 6 = S; `mark` is a Gate above S)
function Score.boss(rank: number?, mark: any?): string
	local r = rank or 1
	if mark then
		return "bossTop"
	end
	return if r >= 6 then "bossS" elseif r >= 5 then "bossHigh" elseif r >= 3 then "bossMid" else "bossLow"
end

return Score
