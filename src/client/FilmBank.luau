--[[
	THE CINEMA (BitLeveling, client): what cutscenes are made of when they have to sound like a film. Brass that
	shakes the room, weight you feel more than hear, rock that comes down, voices that sing.

		client/WorldSfx takes this in as part of its bank; everything here plays on its "film" bus (a big hall).
		client/MovieSfx decides what goes where.

	Recordings of Roblox's two licensed audio partners, free in every experience, nothing uploaded:
	  PSE   ProSoundEffects (user 7462895450)
	  APM   APM Music (user 7462718749, "APMOfficial"): its trailer tools and a few choirs
	Each is { id, "its name in the Creator Store" }, checked by tools/sfx/verify_ids.py.
	It hands back what a scene plays for a chime, a sparkle or a beep of the ordinary bank: never that.
	Names: film.<what>.  film.stop.* end on their own last moment: only SceneSfx.rise plays those right.
]]
return function(S: (string, any) -> (), C: (string, any) -> ()): any
-- ·· the trailer's own: brass, weight, what ends in nothing ··
S("film.braam", { vol = 0.8, pitch = { 0.97, 1.0 }, range = 600, min = 60, max = 2, prio = 3, life = 12.5, v = { -- (low brass, all of it at once)
	{ 1837831737, "BRAAAMS-Low Brass Braaam 01" }, -- APM, 9 s
	{ 1837831744, "BRAAAMS-Low Brass Braaam 02" }, -- APM, 7 s
	{ 1837831763, "BRAAAMS-Low Brass Braaam 03" }, -- APM, 7 s
	{ 1837831956, "BRAAAMS-Low Brass Braaam 04" }, -- APM, 6 s
	{ 131557850414701, "Juggernaut Braam" }, -- APM, 11 s
	{ 140437543928805, "Heavy Industry Braam" }, -- APM, 9 s
} })
S("film.braam.dark", { vol = 0.75, pitch = { 0.95, 1.0 }, range = 600, min = 60, max = 2, prio = 3, life = 12.1, v = { -- (the same gone wrong)
	{ 1837831813, "BRAAAMS-Dissonant Boom 01" }, -- APM, 6 s
	{ 1837831828, "BRAAAMS-Dissonant Boom 02" }, -- APM, 10 s
	{ 1837831782, "BRAAAMS-Resonant Boom" }, -- APM, 8 s
	{ 140528689236462, "Cosmic Dust Braam" }, -- APM, 9 s
} })
S("film.braam.horn", { vol = 0.7, pitch = { 0.95, 1.0 }, range = 600, min = 60, max = 2, prio = 3, life = 11.2, cut = 9, v = { -- (a horn that means it)
	{ 1837832133, "BRAAAMS-Crazed Horn" }, -- APM, 14 s
	{ 1837831811, "BRAAAMS-Nasal Horn" }, -- APM, 16 s
	{ 1837831799, "BRAAAMS-Resonant Call" }, -- APM, 12 s
} })
S("film.braam.magma", { vol = 0.75, pitch = { 0.94, 1.0 }, range = 600, min = 60, max = 2, prio = 3, life = 9.0, v = { -- (hot)
	{ 9039690185, "Magma Braam" }, -- APM, 7 s
	{ 1837831700, "BRAAAMS-Electrified Air" }, -- APM, 6 s
	{ 1837832188, "BRAAAMS-Grind Blaster" }, -- APM, 5 s
} })
S("film.boom", { vol = 0.95, pitch = { 0.95, 1.02 }, range = 600, min = 60, max = 3, prio = 3, life = 11.0, v = { -- (under everything: felt more than heard)
	{ 1837830075, "BOOM-Sub Boom 04" }, -- APM, 9 s
	{ 1837830087, "BOOM-Sub Boom 06" }, -- APM, 7 s
	{ 1837830108, "BOOM-Sub Boom 07" }, -- APM, 7 s
	{ 1837830157, "BOOM-Sub Boom 11" }, -- APM, 8 s
} })
S("film.boom.deep", { vol = 0.9, pitch = { 0.93, 1.03 }, range = 600, min = 60, max = 4, prio = 3, life = 8.5, v = {
	{ 1837830231, "BOOM-Deep Boom 07" }, -- APM, 5 s
	{ 1837830221, "BOOM-Deep Boom 05" }, -- APM, 4 s
	{ 1837830236, "BOOM-Deep Boom 08" }, -- APM, 4 s
	{ 1837830248, "BOOM-Deep Boom 09" }, -- APM, 4 s
	{ 1837830267, "BOOM-Deep Boom 10" }, -- APM, 4 s
	{ 1843025542, "Deep Impact" }, -- APM, 7 s
	{ 1843023670, "Rumble Slam" }, -- APM, 7 s
} })
S("film.boom.far", { vol = 0.7, pitch = { 0.95, 1.02 }, range = 600, min = 60, max = 2, prio = 3, life = 12.1, v = { -- (with air round it)
	{ 1837829891, "BOOM-Air Boom 01" }, -- APM, 9 s
	{ 1837829899, "BOOM-Air Boom 02" }, -- APM, 10 s
	{ 1837830030, "BOOM-Air Boom 03" }, -- APM, 7 s
} })
S("film.slam", { vol = 0.85, pitch = { 0.9, 1.0 }, range = 600, min = 60, max = 2, prio = 3, life = 10.5, v = { -- (one blow, as films have them)
	{ 9117876720, "Power Explosions Big Heavy Searing Boom 1 (SFX)" }, -- PSE, 8 s
	{ 9117876706, "Power Explosions Big Heavy Searing Boom 2 (SFX)" }, -- PSE, 5 s
} })
S("film.hit", { vol = 0.8, pitch = { 0.92, 1.02 }, range = 600, min = 60, max = 4, prio = 3, life = 8.1, v = {
	{ 1837829355, "HIT-Power Hit 01" }, -- APM, 6 s
	{ 1837829395, "HIT-Power Hit 06" }, -- APM, 6 s
	{ 1837829574, "HIT-Hard Hit 02" }, -- APM, 4 s
	{ 1837829576, "HIT-Hard Hit 03" }, -- APM, 4 s
	{ 1837829604, "HIT-Hard Hit 05" }, -- APM, 4 s
} })
S("film.hit.metal", { vol = 0.75, pitch = { 0.9, 1.0 }, range = 600, min = 60, max = 4, prio = 3, life = 9.4, v = {
	{ 1837829140, "HIT-Metal Hit 02" }, -- APM, 7 s
	{ 1837829133, "HIT-Metal Hit 03" }, -- APM, 6 s
	{ 1837829144, "HIT-Metal Hit 04" }, -- APM, 6 s
	{ 1837829196, "HIT-Metal Hit 10" }, -- APM, 7 s
} })
S("film.hit.ring", { vol = 0.6, pitch = { 0.93, 1.03 }, range = 600, min = 60, max = 4, prio = 3, life = 12.3, v = { -- (steel that goes on ringing)
	{ 1837829449, "HIT-Metallic Ring Hit 01" }, -- APM, 7 s
	{ 1837829443, "HIT-Metallic Ring Hit 02" }, -- APM, 7 s
	{ 1837829481, "HIT-Metallic Ring Hit 10" }, -- APM, 7 s
	{ 1837829496, "HIT-Metallic Ring Hit 12" }, -- APM, 7 s
	{ 1837829551, "HIT-Metallic Ring Hit 16" }, -- APM, 10 s
} })
S("film.hit.door", { vol = 0.9, pitch = { 0.85, 0.95 }, range = 600, min = 60, max = 2, prio = 3, life = 8.7, v = {
	{ 1837829564, "HIT-Door Slam 01" }, -- APM, 6 s
	{ 1837829565, "HIT-Door Slam 02" }, -- APM, 4 s
} })
S("film.hits.end", { vol = 0.7, pitch = { 1, 1 }, range = 600, min = 60, max = 1, prio = 3, life = 10.7, cut = 9, v = { -- (a whole orchestra, once: D, G sharp, C)
	{ 1837833184, "Orchestral End Hits - D" }, -- APM, 20 s
	{ 1837833263, "Orchestral End Hits - G#" }, -- APM, 20 s
	{ 1837833139, "Orchestral End Hits - C" }, -- APM, 20 s
} })
S("film.orch", { vol = 0.7, pitch = { 1, 1 }, range = 600, min = 60, max = 2, prio = 3, life = 11.5, v = { -- (a whole orchestra, once)
	{ 1843054136, "Orchestra Hit C (No Choir)" }, -- APM, 9 s
	{ 1843054270, "Orchestra Hit D (No Choir)" }, -- APM, 10 s
	{ 1843054324, "Orchestra Hit E (No Choir)" }, -- APM, 10 s
	{ 1843054400, "Orchestra Hit F (No Choir)" }, -- APM, 10 s
	{ 1843054460, "Orchestra Hit G (No Choir)" }, -- APM, 9 s
} })
S("film.perc", { vol = 0.75, pitch = { 0.97, 1.0 }, range = 600, min = 60, max = 1, prio = 3, life = 10.3, cut = 7, v = { -- (a film's drums)
	{ 1841318049, "Cinematic Percussion Hits 1" }, -- APM, 13 s
	{ 1841318074, "Cinematic Percussion Hits 2" }, -- APM, 14 s
	{ 1841318097, "Cinematic Percussion Hits 4" }, -- APM, 18 s
} })
S("film.drum", { vol = 0.75, pitch = { 0.9, 1.0 }, range = 600, min = 60, max = 4, prio = 3, life = 11.6, v = { -- (a low kettledrum)
	{ 9120032750, "Tibetan Instrument 1 (SFX)" }, -- PSE, 9 s
	{ 9120032667, "Tibetan Instrument 2 (SFX)" }, -- PSE, 7 s
	{ 9120033014, "Tibetan Instrument 3 (SFX)" }, -- PSE, 8 s
	{ 9120032991, "Tibetan Instrument 4 (SFX)" }, -- PSE, 7 s
	{ 9120033190, "Tibetan Instrument 5 (SFX)" }, -- PSE, 8 s
} })
S("film.drum.big", { vol = 0.8, pitch = { 0.9, 1.0 }, range = 600, min = 60, max = 4, prio = 3, life = 10.5, v = {
	{ 9113343298, "Bass Drum Various Hits 2 (SFX)" }, -- PSE, 8 s
	{ 9113343212, "Bass Drum Various Hits 1 (SFX)" }, -- PSE, 5 s
} })
S("film.sonic", { vol = 0.7, pitch = { 0.92, 1.02 }, range = 600, min = 60, max = 2, prio = 3, life = 10.3, v = {
	{ 9119382258, "Sonic Boom 1 (SFX)" }, -- PSE, 5 s
	{ 9119382493, "Sonic Boom 1 (SFX)" }, -- PSE, 8 s
	{ 9119382515, "Sonic Boom 2 (SFX)" }, -- PSE, 7 s
	{ 9119382752, "Sonic Boom 3 (SFX)" }, -- PSE, 6 s
} })
S("film.horn", { vol = 0.8, pitch = { 0.52, 0.6 }, range = 600, min = 60, max = 2, prio = 3, life = 12.0, v = { -- (a ship's horn, far too low)
	{ 9119077417, "Ship Horn Uss Constellation 1 (SFX)" }, -- PSE, 5 s
	{ 9119077419, "Ship Horn Uss Constellation 2 (SFX)" }, -- PSE, 5 s
} })
S("film.tear", { vol = 0.7, pitch = { 0.95, 1.02 }, range = 600, min = 60, max = 2, prio = 3, life = 11.0, v = { -- (the sky, from end to end)
	{ 1837835093, "ONESHOT FX-Tear The Sky" }, -- APM, 9 s
} })
S("film.groan", { vol = 0.6, pitch = { 0.75, 0.9 }, range = 600, min = 60, max = 3, prio = 3, life = 12.5, v = { -- (iron under a weight)
	{ 9116636433, "Metal Groans 1 (SFX)" }, -- PSE, 8 s
	{ 9116636731, "Metal Groans 2 (SFX)" }, -- PSE, 8 s
	{ 9116637654, "Metal Groans 8 (SFX)" }, -- PSE, 5 s
	{ 9116637795, "Metal Groans 9 (SFX)" }, -- PSE, 7 s
} })

-- ·· before the blow: each of these ends on its own last moment (SceneSfx.rise enters them so) ··
S("film.stop", { vol = 0.7, pitch = { 1, 1 }, range = 600, min = 60, max = 2, prio = 3, life = 5.5, v = {
	{ 1837834244, "REVERSE HARD STOP-Noise Build 02" }, -- APM, 4 s
	{ 1837834264, "REVERSE HARD STOP-Noise Build 03" }, -- APM, 4 s
	{ 1837834271, "REVERSE HARD STOP-Noise Build 04" }, -- APM, 4 s
	{ 1837834298, "REVERSE HARD STOP-Noise Build 07" }, -- APM, 4 s
	{ 1837834330, "REVERSE HARD STOP-Noise Build 10" }, -- APM, 4 s
} })
S("film.stop.metal", { vol = 0.7, pitch = { 1, 1 }, range = 600, min = 60, max = 2, prio = 3, life = 5.5, v = {
	{ 1837834355, "REVERSE HARD STOP-Metal Build 01" }, -- APM, 4 s
	{ 1837834352, "REVERSE HARD STOP-Metal Build 02" }, -- APM, 4 s
} })
S("film.stop.grit", { vol = 0.7, pitch = { 1, 1 }, range = 600, min = 60, max = 2, prio = 3, life = 6.5, v = {
	{ 1837834368, "REVERSE HARD STOP-Gritty Build 01" }, -- APM, 5 s
	{ 1837834373, "REVERSE HARD STOP-Gritty Build 02" }, -- APM, 4 s
	{ 1837834390, "REVERSE HARD STOP-Gritty Build 03" }, -- APM, 4 s
} })
S("film.stop.holy", { vol = 0.7, pitch = { 1, 1 }, range = 600, min = 60, max = 2, prio = 3, life = 7.5, v = { -- (light drawn together)
	{ 9125626498, "Light Cone Suck Synth And Reverse Cymbal Bui (SFX)" }, -- PSE, 6 s
	{ 9125626578, "Light Cone Suck Synth And Reverse Cymbal Bui (SFX)" }, -- PSE, 6 s
	{ 9125626779, "Light Cone Suck Synth And Reverse Cymbal Bui (SFX)" }, -- PSE, 6 s
	{ 9125626784, "Light Cone Suck Synth And Reverse Cymbal Bui (SFX)" }, -- PSE, 6 s
} })
S("film.stop.choir", { vol = 0.65, pitch = { 1, 1 }, range = 600, min = 60, max = 1, prio = 3, life = 19.5, v = { -- (voices that climb to a shout)
	{ 9040286410, "Sacred Ground" }, -- APM, 18 s
} })
S("film.riser", { vol = 0.55, pitch = { 1, 1 }, range = 600, min = 60, max = 1, prio = 3, life = 14.5, v = { -- (13 s)
	{ 1837834530, "RISER-High Pulse Riser" }, -- APM, 13 s
	{ 1837834536, "RISER-Peristent Riser" }, -- APM, 13 s
} })
S("film.fall", { vol = 0.6, pitch = { 0.95, 1.0 }, range = 600, min = 60, max = 1, prio = 3, life = 6, cut = 3.4, v = { -- (down, and further down)
	{ 1837832370, "LONG TRANSITIONS-Fall Into Abyss" }, -- APM, 13 s
} })
S("film.suck", { vol = 0.7, pitch = { 0.95, 1.05 }, range = 600, min = 60, max = 2, prio = 3, life = 7.9, v = { -- (air drawn past you)
	{ 9120698917, "Whoosh By Reverse Thick Airy Swoosh In 1 (SFX)" }, -- PSE, 6 s
	{ 9120699643, "Whoosh By Reverse Thick Airy Swoosh In 2 (SFX)" }, -- PSE, 6 s
	{ 9120698965, "Whoosh By Reverse Thick Airy Swoosh In 3 (SFX)" }, -- PSE, 6 s
	{ 9120699211, "Whoosh By Reverse Thick Airy Swoosh In 4 (SFX)" }, -- PSE, 6 s
} })

-- ·· stone ··
S("film.rock.crash", { vol = 0.95, pitch = { 0.84, 1.0 }, range = 600, min = 60, max = 5, prio = 3, life = 6.5, v = { -- (one that lands)
	{ 9113216642, "Avalanche Crashing 1 (SFX)" }, -- PSE, 4 s
	{ 9113216640, "Avalanche Crashing 2 (SFX)" }, -- PSE, 3 s
	{ 9113217346, "Avalanche Crashing 4 (SFX)" }, -- PSE, 3 s
	{ 9113219393, "Avalanche Rock Debris Crashing 1 (SFX)" }, -- PSE, 3 s
	{ 9113219402, "Avalanche Rock Debris Crashing 2 (SFX)" }, -- PSE, 2 s
	{ 9125366799, "Avalanche Crashing 5 (SFX)" }, -- PSE, 3 s
} })
S("film.rock.big", { vol = 0.9, pitch = { 0.88, 1.0 }, range = 600, min = 60, max = 3, prio = 3, life = 9.6, cut = 7, v = { -- (one that takes others along)
	{ 9113215872, "Avalanche Crashing 1 (SFX)" }, -- PSE, 6 s
	{ 9113224030, "Avalanche Rumbling 2 (SFX)" }, -- PSE, 6 s
	{ 9113224141, "Avalanche Rumbling 4 (SFX)" }, -- PSE, 7 s
	{ 9114219864, "Earthquake Cracking 3 (SFX)" }, -- PSE, 5 s
} })
S("film.rock.slide", { vol = 0.85, pitch = { 0.88, 1.0 }, range = 600, min = 60, max = 2, prio = 3, life = 12.1, cut = 9, v = { -- (a wall of it coming down)
	{ 9113224527, "Avalanche Very Deep Crumbling 3 (SFX)" }, -- PSE, 17 s
	{ 9113224606, "Avalanche Very Deep Crumbling 4 (SFX)" }, -- PSE, 17 s
	{ 9113224719, "Avalanche Very Deep Crumbling 5 (SFX)" }, -- PSE, 17 s
	{ 9113218937, "Avalanche Deep Crumbling 3 (SFX)" }, -- PSE, 16 s
	{ 9113219268, "Avalanche Deep Crumbling 9 (SFX)" }, -- PSE, 16 s
} })
S("film.rock.hit", { vol = 0.85, pitch = { 0.8, 1.0 }, range = 600, min = 60, max = 6, prio = 3, life = 5.5, v = { -- (a block meets the floor)
	{ 9118610078, "Rock Impact 10 (SFX)" }, -- PSE, 2 s
	{ 9118613208, "Rock Impact 11 (SFX)" }, -- PSE, 2 s
	{ 9118613444, "Rock Impact 15 (SFX)" }, -- PSE, 2 s
	{ 9118613457, "Rock Impact 16 (SFX)" }, -- PSE, 3 s
	{ 9118613697, "Rock Impact 18 (SFX)" }, -- PSE, 2 s
	{ 9118614718, "Rock Impact 1 (SFX)" }, -- PSE, 3 s
	{ 9118616096, "Rock Impact 11 (SFX)" }, -- PSE, 2 s
} })
S("film.rock.drop", { vol = 0.8, pitch = { 0.85, 1.0 }, range = 600, min = 60, max = 4, prio = 3, life = 8.7, v = { -- (in a big closed room)
	{ 9125392275, "Big Rocks Drop Interior Muffled Some Debris  (SFX)" }, -- PSE, 5 s
	{ 9125392392, "Big Rocks Drop Interior Muffled Some Debris  (SFX)" }, -- PSE, 5 s
	{ 9125392421, "Big Rocks Drop Interior Muffled Some Debris  (SFX)" }, -- PSE, 5 s
	{ 9125392439, "Big Rocks Drop Interior Muffled Some Debris  (SFX)" }, -- PSE, 6 s
} })
S("film.rock.crack", { vol = 0.85, pitch = { 0.78, 0.95 }, range = 600, min = 60, max = 4, prio = 3, life = 5.6, v = {
	{ 9118584956, "Rock Cracks Big Boulder Hits 1 (SFX)" }, -- PSE, 3 s
	{ 9118585294, "Rock Cracks Big Boulder Hits 5 (SFX)" }, -- PSE, 2 s
	{ 9118615857, "Rock Impact 10 (SFX)" }, -- PSE, 2 s
	{ 9118613688, "Rock Impact 17 (SFX)" }, -- PSE, 2 s
} })
S("film.rock.break", { vol = 0.85, pitch = { 0.85, 1.0 }, range = 600, min = 60, max = 3, prio = 3, life = 9.9, v = {
	{ 9114221862, "Earthquake Debris Rock Bursts Scattering 1 (SFX)" }, -- PSE, 5 s
	{ 9114221908, "Earthquake Debris Rock Bursts Scattering 2 (SFX)" }, -- PSE, 6 s
	{ 9114222038, "Earthquake Debris Rock Bursts Scattering 3 (SFX)" }, -- PSE, 5 s
	{ 9114222042, "Earthquake Debris Rock Bursts Scattering 4 (SFX)" }, -- PSE, 7 s
} })
S("film.rock.shower", { vol = 0.6, pitch = { 0.9, 1.05 }, range = 600, min = 60, max = 2, prio = 3, life = 8.5, cut = 6, v = { -- (small stone, for a long time)
	{ 9113218105, "Avalanche Debris 1 (SFX)" }, -- PSE, 10 s
} })
S("film.rock.chips", { vol = 0.5, pitch = { 0.9, 1.1 }, range = 600, min = 60, max = 4, prio = 3, life = 4.9, v = {
	{ 9118582938, "Rock Crack Crackling Debris Splattering 1 (SFX)" }, -- PSE, 2 s
	{ 9118582917, "Rock Crack Crackling Debris Splattering 2 (SFX)" }, -- PSE, 2 s
	{ 9118582978, "Rock Crack Crackling Debris Splattering 3 (SFX)" }, -- PSE, 3 s
	{ 9118583402, "Rock Crack Crackling Debris Splattering 7 (SFX)" }, -- PSE, 3 s
} })
S("film.rock.tomb", { vol = 0.95, pitch = { 0.8, 0.92 }, range = 600, min = 60, max = 2, prio = 3, life = 9.2, v = { -- (a tomb opens)
	{ 9118582585, "Rock Crack 2 (SFX)" }, -- PSE, 6 s
	{ 9118582680, "Rock Crack 4 (SFX)" }, -- PSE, 5 s
	{ 9113219397, "Avalanche Rock Cracks 2 (SFX)" }, -- PSE, 4 s
} })
S("film.rock.drag", { vol = 0.9, pitch = { 0.8, 0.95 }, range = 600, min = 60, max = 3, prio = 3, life = 13.0, v = { -- (a weight that doesn't want to move)
	{ 9125883248, "Rock Scrape Huge Boulder Movement Across Dir (SFX)" }, -- PSE, 9 s
	{ 9125883255, "Rock Scrape Huge Boulder Movement Across Dir (SFX)" }, -- PSE, 6 s
	{ 9125883506, "Rock Scrape Huge Boulder Movement Across Dir (SFX)" }, -- PSE, 7 s
	{ 9125883521, "Rock Scrape Huge Boulder Movement Across Dir (SFX)" }, -- PSE, 6 s
} })
S("film.rock.slab", { vol = 0.75, pitch = { 0.8, 0.98 }, range = 600, min = 60, max = 4, prio = 3, life = 6.8, v = {
	{ 9125878961, "Rock Scrape Deep Clunky Slides Rumbling Thun (SFX)" }, -- PSE, 4 s
	{ 9125880551, "Rock Scrape Deep Clunky Slides Rumbling Thun (SFX)" }, -- PSE, 4 s
	{ 9125880790, "Rock Scrape Deep Clunky Slides Rumbling Thun (SFX)" }, -- PSE, 4 s
	{ 9125878391, "Rock Scrape Deep Clunky Slides Rumbling Thun (SFX)" }, -- PSE, 3 s
} })
S("film.rock.tumble", { vol = 0.7, pitch = { 0.85, 1.0 }, range = 600, min = 60, max = 3, prio = 3, life = 8.7, v = {
	{ 9118694978, "Rock Tumble Ravine Crack Over Boulder 8 (SFX)" }, -- PSE, 4 s
	{ 9118694686, "Rock Tumble Ravine Crack Over Boulder 7 (SFX)" }, -- PSE, 6 s
} })
S("film.quake", { vol = 0.9, pitch = { 0.95, 1.0 }, range = 600, min = 60, max = 1, prio = 3, life = 12.3, cut = 10, v = { -- (from under everything)
	{ 9114222747, "Earthquake Deep Subterranean Booms 3 (SFX)" }, -- PSE, 46 s
	{ 9114223844, "Earthquake Deep Subterranean Booms 3 (SFX)" }, -- PSE, 40 s
} })
S("film.rock.split", { vol = 0.8, pitch = { 0.88, 1.0 }, range = 600, min = 60, max = 2, prio = 3, life = 13.0, v = { -- (a crack that runs)
	{ 9114219690, "Earthquake Cracking 1 (SFX)" }, -- PSE, 8 s
	{ 9114219688, "Earthquake Cracking 2 (SFX)" }, -- PSE, 7 s
	{ 9114220331, "Earthquake Cracking 3 (SFX)" }, -- PSE, 8 s
	{ 9114220333, "Earthquake Cracking 4 (SFX)" }, -- PSE, 10 s
} })

-- ·· holy ··
S("film.holy.chorus", { vol = 0.8, pitch = { 0.95, 1.0 }, range = 600, min = 60, max = 2, prio = 3, life = 10.4, cut = 7, v = { -- (real voices, all together)
	{ 1846114947, "Conflicts Of Opinion D" }, -- APM, 8 s
	{ 1848098909, "Cloudy Skies M" }, -- APM, 13 s
	{ 1846114039, "Senseweaves B" }, -- APM, 15 s
	{ 1848124042, "Broken Syntax" }, -- APM, 14 s
} })
S("film.holy.choir", { vol = 0.8, pitch = { 0.92, 1.0 }, range = 600, min = 60, max = 2, prio = 3, life = 11.6, cut = 9, v = { -- (the same, deep and full)
	{ 9114791989, "Heavenly Presence Thick Melodic Choir Pad 1 (SFX)" }, -- PSE, 36 s
	{ 9114791988, "Heavenly Presence Thick Melodic Choir Pad 2 (SFX)" }, -- PSE, 36 s
	{ 9114792002, "Heavenly Presence Thick Melodic Choir Pad 3 (SFX)" }, -- PSE, 36 s
} })
S("film.holy.shout", { vol = 0.75, pitch = { 0.94, 1.0 }, range = 600, min = 60, max = 2, prio = 3, life = 12.1, v = { -- (one chord, sung)
	{ 9039598193, "Ad Mortem (sting a)" }, -- APM, 7 s
	{ 1841323713, "Angelic Ah Sting" }, -- APM, 8 s
	{ 1836704972, "Soul Hunter" }, -- APM, 10 s
	{ 1836246033, "Dark Avenger" }, -- APM, 9 s
	{ 1846902441, "Drama Sting 7" }, -- APM, 7 s
} })
S("film.holy.wrath", { vol = 0.7, pitch = { 1, 1 }, range = 600, min = 60, max = 1, prio = 3, life = 10.0, cut = 7, v = { -- (a whole choir and its orchestra)
	{ 1842438785, "Days of Wrath (a edit 1)" }, -- APM, 28 s
	{ 1836222451, "Requiem, Dies Irae - Theme 2 To End" }, -- APM, 33 s
} })
S("film.holy.chant", { vol = 0.7, pitch = { 0.92, 1.0 }, range = 600, min = 60, max = 1, prio = 3, life = 12.9, cut = 9, v = { -- (monks, in a stone room)
	{ 9043351479, "GREGORIAN 01" }, -- APM, 36 s
	{ 9043351784, "GREGORIAN 02" }, -- APM, 34 s
	{ 9043351765, "GREGORIAN 03" }, -- APM, 17 s
	{ 9043351958, "GREGORIAN 06" }, -- APM, 15 s
} })
S("film.holy.arrive", { vol = 0.7, pitch = { 1, 1 }, range = 600, min = 60, max = 1, prio = 3, life = 12.7, cut = 11, v = { -- (choir, trumpets and kettledrums)
	{ 1836222453, "Requiem, Sanctus" }, -- APM, 15 s
} })
S("film.holy.burst", { vol = 0.75, pitch = { 0.94, 1.0 }, range = 600, min = 60, max = 2, prio = 3, life = 11.1, v = { -- (light, as it arrives: sung, never a chime)
	{ 9039598670, "Only Light (sting)" }, -- APM, 7 s
	{ 1836246033, "Dark Avenger" }, -- APM, 9 s
} })
S("film.holy.power", { vol = 0.65, pitch = { 0.95, 1.0 }, range = 600, min = 60, max = 1, prio = 3, life = 13.1, v = { -- (an orchestra that swells)
	{ 9046341885, "Black Dawn Orch Swell" }, -- APM, 11 s
} })
S("film.holy.bell", { vol = 0.85, pitch = { 0.9, 1.0 }, range = 600, min = 60, max = 2, prio = 3, life = 15.2, cut = 12, v = { -- (a great bell, far down)
	{ 9126005605, "Sting Rumble Deep Church Bell Ringing Hummin (SFX)" }, -- PSE, 22 s
	{ 9126005610, "Sting Rumble Deep Church Bell Ringing Hummin (SFX)" }, -- PSE, 23 s
	{ 9126005637, "Sting Rumble Deep Church Bell Ringing Hummin (SFX)" }, -- PSE, 22 s
	{ 9126005781, "Sting Rumble Deep Church Bell Ringing Hummin (SFX)" }, -- PSE, 22 s
} })
S("film.holy.toll", { vol = 0.7, pitch = { 0.7, 0.85 }, range = 600, min = 60, max = 2, prio = 3, life = 19.1, v = {
	{ 9113803913, "Church Bell Single Hits Double At Head 1 (SFX)" }, -- PSE, 12 s
	{ 9113804175, "Church Bell Single Hits Double At Head 2 (SFX)" }, -- PSE, 9 s
	{ 9113804189, "Church Bell Single Hits Double At Head 3 (SFX)" }, -- PSE, 8 s
} })
S("film.holy.wail", { vol = 0.6, pitch = { 0.85, 0.95 }, range = 600, min = 60, max = 1, prio = 3, life = 11.3, cut = 8, v = { -- (the ones who fell)
	{ 9120358057, "Unhappy Angels Discordant Choral Wail Airy 1 (SFX)" }, -- PSE, 18 s
	{ 9120358061, "Unhappy Angels Discordant Choral Wail Airy 2 (SFX)" }, -- PSE, 26 s
} })
S("film.holy.glow", { vol = 0.5, pitch = { 0.95, 1.02 }, range = 600, min = 60, max = 2, prio = 3, life = 6.8, cut = 3.5, v = { -- (a breath of voices; what other games do with a chime)
	{ 1846114466, "Secret Hopes B" }, -- APM, 13 s
	{ 1846115298, "A Human Touch B" }, -- APM, 19 s
	{ 9113802577, "Choral Wind Group Ahs Eerie Whisper Like 1 (SFX)" }, -- PSE, 18 s
	{ 9113802588, "Choral Wind Group Ahs Eerie Whisper Like 2 (SFX)" }, -- PSE, 18 s
} })

-- ·· what lies under it (beds) ··
S("film.bed.dread", { vol = 0.34, pitch = { 1, 1 }, bed = true, v = {
	{ 1837835491, "DRONE-Dark Waters" }, -- APM, 48 s
	{ 1837835575, "DRONE-Hidden Evil Thoughts" }, -- APM, 54 s
} })
S("film.bed.machine", { vol = 0.34, pitch = { 1, 1 }, bed = true, v = {
	{ 1837835371, "DRONE-Groaning Ghost Machine" }, -- APM, 29 s
	{ 9114353374, "Evil Drone Deep Unsetting Rumbly Keening 3 (SFX)" }, -- PSE, 74 s
} })
S("film.bed.chorus", { vol = 0.36, pitch = { 0.97, 1.0 }, bed = true, v = { -- (a choir that hums)
	{ 1846114196, "Floating Beauty B" }, -- APM, 38 s
	{ 1846115972, "Without Walls" }, -- APM, 34 s
} })
S("film.bed.choir", { vol = 0.36, pitch = { 0.95, 1.0 }, bed = true, v = {
	{ 9114792221, "Heavenly Presence Thick Melodic Choir Pad 4 (SFX)" }, -- PSE, 52 s
	{ 9114791989, "Heavenly Presence Thick Melodic Choir Pad 1 (SFX)" }, -- PSE, 36 s
} })
S("film.bed.dark", { vol = 0.36, pitch = { 0.9, 0.95 }, bed = true, v = {
	{ 9125604611, "Heavenly Presence Lower Pitch Choral Drone E (SFX)" }, -- PSE, 36 s
	{ 9043351784, "GREGORIAN 02" }, -- APM, 34 s
} })
S("film.bed.quake", { vol = 0.5, pitch = { 0.9, 1.0 }, bed = true, v = {
	{ 9112775181, "Earthquake Rumble 2 (SFX)" }, -- PSE, 49 s
	{ 9112775165, "Earthquake Rumble 1 (SFX)" }, -- PSE, 36 s
} })

-- ══ blows, layered ══ { sound, level, pitch, seconds after, chance }
-- (one cue for one thing that happens; what it is made of decides what it is)
C("film.big", { { "film.braam", 1, 1 }, { "film.boom", 1, 1 }, { "film.orch", 0.9, 1, 0.01 }, { "film.hit", 0.8, 0.95 } })
C("film.big.dark", { { "film.braam.dark", 1, 1 }, { "film.horn", 0.8, 1, 0.02 }, { "film.boom", 0.9, 0.95 }, { "film.hit.metal", 0.7, 0.9 } })
C("film.big.hot", { { "film.braam.magma", 1, 1 }, { "film.boom.deep", 1, 0.9 }, { "film.slam", 0.9, 1 }, { "film.rock.shower", 0.5, 1, 0.35 } })
C("film.big.stone", { { "film.braam", 0.9, 0.97 }, { "film.boom.deep", 1, 0.95 }, { "film.rock.crash", 1, 0.95 }, { "film.rock.shower", 0.6, 1, 0.3 } })
C("film.big.steel", { { "film.braam", 0.8, 1 }, { "film.hit.metal", 1, 1 }, { "film.hit.ring", 0.8, 1, 0.03 }, { "film.boom", 0.8, 1 } })
C("film.big.holy", { { "film.holy.shout", 1, 1 }, { "film.holy.bell", 0.9, 1 }, { "film.boom", 0.9, 1 }, { "film.orch", 0.7, 1, 0.01 } })
-- (a lower rank's: no brass yet)
C("film.small", { { "film.hit", 0.9, 1 }, { "film.boom.deep", 0.8, 1 } })
C("film.small.dark", { { "film.hit.metal", 0.8, 0.9 }, { "film.boom.deep", 0.8, 0.95 } })
C("film.small.hot", { { "film.hit", 0.9, 0.92 }, { "film.boom.deep", 0.8, 0.9 }, { "film.rock.chips", 0.6, 1, 0.1 } })
C("film.small.stone", { { "film.rock.hit", 1, 0.95 }, { "film.boom.deep", 0.8, 1 }, { "film.rock.chips", 0.7, 1, 0.12 } })
C("film.small.steel", { { "film.hit.ring", 0.8, 1 }, { "film.boom.deep", 0.7, 1 } })
C("film.small.holy", { { "film.holy.burst", 0.9, 1 }, { "film.holy.toll", 0.8, 1 }, { "film.boom.far", 0.7, 1 } })
-- (the one everything was leading to)
C("film.end", { { "film.hits.end", 1, 1 }, { "film.boom", 1, 0.95 }, { "film.slam", 0.9, 0.95 } })

-- ══ stone ══
C("film.rockfall", { { "film.rock.crack", 0.8, 0.9 }, { "film.rock.big", 1, 0.95, 0.1 }, { "film.rock.hit", 0.9, 0.9, 0.5 }, { "film.rock.drop", 0.8, 1, 0.85 },
	{ "film.rock.hit", 0.7, 0.8, 1.25 }, { "film.rock.shower", 0.7, 1, 0.4 } })
C("film.collapse", { { "film.rock.slide", 1, 0.95 }, { "film.boom.deep", 1, 0.9 }, { "film.rock.crash", 1, 0.9, 0.2 }, { "film.rock.crash", 0.9, 0.84, 0.75 }, { "film.rock.big", 0.9, 0.9, 1.2 },
	{ "film.rock.shower", 0.8, 1, 0.9 } })
C("film.step", { { "film.boom.deep", 0.9, 0.95 }, { "film.rock.hit", 0.8, 0.85 }, { "film.rock.chips", 0.6, 1, 0.08 } })
C("film.landing", { { "film.slam", 1, 0.95 }, { "film.boom.deep", 1, 0.92 }, { "film.rock.break", 0.9, 0.92, 0.02 }, { "film.rock.chips", 0.7, 0.95, 0.35 }, { "film.rock.shower", 0.5, 1, 0.5 } })
C("film.door.open", { { "film.rock.tomb", 1, 0.95 }, { "film.rock.drag", 1, 0.95, 0.15 }, { "film.groan", 0.7, 0.9, 0.4 }, { "film.boom.far", 0.7, 0.9, 0.1 } })
C("film.door.shut", { { "film.hit.door", 1, 0.9 }, { "film.boom", 1, 0.95 }, { "film.rock.slab", 0.9, 0.9, 0.05 }, { "film.rock.shower", 0.5, 1, 0.3 } })
C("film.crackrun", { { "film.rock.split", 1, 1 }, { "film.rock.crack", 0.8, 0.9 }, { "film.boom.deep", 0.6, 0.9, 0.05 } })

-- ══ holy ══
C("film.light", { { "film.holy.burst", 1, 1 }, { "film.holy.chorus", 0.9, 1, 0.05 }, { "film.boom.far", 0.8, 1 } })
C("film.heaven", { { "film.holy.arrive", 1, 1 }, { "film.holy.choir", 0.8, 1, 0.1 }, { "film.holy.bell", 0.8, 1 }, { "film.boom", 0.8, 1 } })
C("film.judge", { { "film.holy.wrath", 1, 1 }, { "film.holy.bell", 1, 0.92 }, { "film.horn", 0.6, 1, 0.05 }, { "film.boom", 0.9, 0.95 } })

-- ══ air and sky ══
C("film.sky", { { "film.tear", 1, 1 }, { "film.boom.far", 0.9, 0.95 }, { "film.sonic", 0.7, 0.9, 0.05 } })
C("film.break", { { "film.sonic", 0.9, 1 }, { "film.boom.deep", 0.8, 1 } })

-- ══ drums ══ (somebody is coming)
C("film.drums", { { "film.perc", 1, 1 }, { "film.drum", 1, 1 }, { "film.drum.big", 0.7, 1 }, { "film.drum", 0.8, 1, 0.62 }, { "film.drum", 1, 0.96, 1.24 }, { "film.drum.big", 0.8, 0.96, 1.24 } })

-- ══ no chime in a scene ══
-- What the game otherwise plays with a chime, a sparkle, a beep or a synth, as a cutscene and a great power play
-- it: { film sound, level, pitch, seconds before it is heard again }; false: not at all. Asked by client/WorldSfx
-- while a scene is on (WorldSfx.film) or for a sound that says so (opts.cast).
local VOICES, TOLL, BELL = { "film.holy.glow", 1, 1, 1.1 }, { "film.holy.toll", 0.7, 1, 1.6 }, { "film.holy.bell", 0.8, 1, 2.5 }
local SUCK, FAR, HIT = { "film.suck", 0.6, 1, 0.9 }, { "film.boom.far", 0.8, 1, 0.5 }, { "film.hit", 0.6, 1, 0.3 }
local ONCE = { "film.sonic", 0.5, 1, 0.5 }
return {
	["holy.chime"] = VOICES, ["holy.ding"] = VOICES, ["cine.shimmer"] = VOICES, ["heal.sparkle"] = VOICES, ["heal.fall"] = VOICES, ["heal.aura"] = VOICES,
	["ab.heal"] = VOICES, ["ab.buff"] = { "film.holy.chorus", 0.7, 1, 3 }, ["holy.rise"] = { "film.holy.chorus", 0.9, 1, 2 }, ["ab.life.windup"] = VOICES,
	["bell.chime"] = TOLL, ["ab.flourish.bell"] = TOLL, ["bell.hit"] = BELL,
	["arcane.shimmer"] = FAR, ["arcane.rise"] = SUCK, ["arcane.morph"] = { "film.groan", 0.7, 1, 1.2 }, ["arcane.burst"] = ONCE, ["arcane.beam"] = FAR,
	["spell.whoosh"] = FAR, ["spell.hit"] = HIT, ["magic.poof"] = HIT,
	["cine.whomp"] = { "film.boom", 0.9, 1, 0.5 }, ["gate.whomp"] = FAR,
	["ab.charge"] = SUCK, ["ab.arcane.windup"] = SUCK, ["ab.sonic.windup"] = SUCK, ["ab.void.windup"] = SUCK, ["ab.frost.windup"] = SUCK,
	["ab.shield"] = { "film.hit.ring", 0.7, 0.92, 0.5 }, ["ab.teleport"] = ONCE, ["ab.whoosh"] = FAR, ["ab.flourish.magic"] = FAR, ["ab.beam.start"] = ONCE,
	["ab.proc.mark"] = HIT, ["ab.proc.mark.set"] = false, ["ab.proc.echo"] = false, ["ab.proc.burst"] = HIT, ["volt.zap"] = { "film.sonic", 0.4, 1, 0.6 },
	["ab.beam.holy"] = { "film.holy.chorus", 0.8, 1, 2 }, ["ab.beam.arcane"] = FAR, ["ab.beam.frost"] = FAR, ["ab.beam.void"] = { "film.groan", 0.6, 0.9, 1.5 }, ["equip.gear"] = { "film.hit.ring", 0.35, 0.9, 0.5 },
	["city.beep"] = false, ["ab.ui.ready"] = false, ["ab.ui.ready.chime"] = false, ["ab.ui.fizzle"] = false, ["ab.ui.nomana"] = false,
	-- (what lies under it)
	loop = {
		["ab.beam.holy"] = { "film.bed.choir", 1, 1 }, ["ab.beam.arcane"] = { "film.bed.dark", 1, 1 }, ["ab.beam.frost"] = { "film.bed.dark", 0.9, 1 },
		["ab.beam.void"] = { "film.bed.dark", 1, 0.95 }, ["ab.beam.energy"] = { "film.bed.dread", 1, 1 }, ["ab.ward.loop"] = { "film.bed.chorus", 0.9, 1 },
	},
	-- (client/UiSounds: what a window plays, when a scene asks for it)
	ui = {
		shimmer = { "film.holy.glow", 0.9, 1 }, unlock = { "film.light", 0.8, 1 }, rankUp = { "film.holy.choir", 0.9, 1 }, ending = { "film.judge", 0.9, 1 }, slam = { "film.end", 0.9, 1 },
		whoosh = { "film.boom.far", 0.5, 1 }, card = { "film.boom.far", 0.5, 1 }, tick = { "film.hit", 0.25, 1 }, letter = { "film.hit", 0.3, 0.95 },
		toast = false, notify = false, notifyLow = false, alertInfo = false, alertGood = false, tile = false, hover = false, pickup = false, pop = false, year = false, yearTick = false,
	},
}
end
