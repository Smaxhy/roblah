--[[
	TECHNIQUES in the live city (BitLeveling, ORIGINAL game content). Merged into Hunter/
	Abilities.luau (see the comment there where it merges this file):
		{ groups = { { id, name, kind = "technique" } }, sets = { { base = {...}, rows = { ... } } } }
	Rows are Abilities' own rows ({ id, name, slot, tier, shape, desc, extras }) and go through
	the same formula as every other move.

	A technique is something a long career teaches and no shop sells: a retired Hunter's
	signature move, a guild's secret art, a habit a hundred raids wore into you, something only
	the survivors of a Dungeon Break or a Red Gate carry, a rare monster's way of fighting, an art
	from a school abroad, a thing that depends on the age you awakened. Each is a trait a life
	learns from a card (Games/BitLeveling/Techniques.luau and Events/Technique_*.luau), and each
	opens exactly one move here: unlock = "sk_tq_<slug>", id = "tq_<slug>". Without the trait no
	Hunter can use the move, and the loadout never offers it.

	Eight groups (the loadout's filter), seventy-three moves:
		tq_veteran   Veteran's Craft    the licence's years: what the refresher yard teaches
		tq_age       Awakening Arts     what the age you awakened at left in you
		tq_mentor    Mentor's Arts      three retired Hunters' own moves
		tq_guild     Guild Secrets      what crews, guilds and the Association keep to themselves
		tq_self      Self-Made          the move no book has, because you made it
		tq_survivor  Survivor's Arts    only for people who came through a break, a Red Gate...
		tq_beast     Monster Studies    a rare monster's way of fighting, copied
		tq_abroad    Exchange Arts      five schools abroad (all this game's own)

	Tiers run from E to S like every move's, and a third of them are E- and D-tier on purpose:
	rank is fixed at awakening, so a low-rank Hunter's long career has to be able to teach
	something a low-rank Hunter can use. Two of them are ultimates for ranks that otherwise have
	none (an E-rank's "Everything You've Got", a D-rank's "Signature").

	Every person and school named here is this game's own; none is canon. Nothing here is the
	System's: these are things people teach each other.
]]

local function group(id: string): any
	return { class = "any", group = id, technique = true }
end
local function sk(slug: string): string
	return "sk_tq_" .. slug
end
-- a row: its id and its unlocking trait both come from the slug
local function row(slug: string, name: string, slot: string, tier: number, shape: string, desc: string, extras: any): any
	extras.unlock = sk(slug)
	return { "tq_" .. slug, name, slot, tier, shape, desc, extras }
end

return {
	groups = {
		{ id = "tq_veteran", name = "Veteran's Craft", kind = "technique" },
		{ id = "tq_age", name = "Awakening Arts", kind = "technique" },
		{ id = "tq_mentor", name = "Mentor's Arts", kind = "technique" },
		{ id = "tq_guild", name = "Guild Secrets", kind = "technique" },
		{ id = "tq_self", name = "Self-Made", kind = "technique" },
		{ id = "tq_survivor", name = "Survivor's Arts", kind = "technique" },
		{ id = "tq_beast", name = "Monster Studies", kind = "technique" },
		{ id = "tq_abroad", name = "Exchange Arts", kind = "technique" },
	},
	sets = {
		-- ── VETERAN'S CRAFT: the years on the licence ──
		{
			base = group("tq_veteran"),
			rows = {
				row("breath_count", "Breath Count", "T", 1, "ward", "Four in, four out. Your mana settles over your skin and the next blow lands softer.", { element = "mana", duration = 6 }),
				row("second_wind", "Second Wind", "Q", 1, "motes", "A breath you've learned to take in the middle of a fight: small wounds close on you and on anyone right beside you.", { element = "life", size = 0.4, healMul = 0.8 }),
				row("marked_exit", "Marked Exit", "E", 1, "blink", "You always know where the way out is. Be there, and leave them stumbling where you stood.", { element = "mana", back = true, range = 22, radius = 9, slow = 0.5, slowFor = 2 }),
				row("callout", "Callout", "T", 2, "aura", "Three words, the right ones, loud. Everyone near you fights harder.", { element = "sound", allies = true, radius = 26, duration = 9 }),
				row("measured_strike", "Measured Strike", "Q", 2, "strike", "One blow, placed where years of raids say it should go.", { element = "physical", hits = 1, power = 1.25, stun = 0.4 }),
				row("old_hands_read", "Old Hand's Read", "R", 3, "curse", "You've seen this kind before. You know where it's thin, and now so does everyone.", { element = "mana", center = "target", expose = true }),
				row("economy_of_motion", "Economy of Motion", "T", 3, "haste", "Nothing wasted: you move faster, and blows that should land don't quite.", { element = "wind", guards = true, duration = 7 }),
				row("everything_youve_got", "Everything You've Got", "G", 1, "nova", "Ten years of staying alive, spent all at once in every direction. Rank has nothing to do with it.", { element = "mana", radius = 17, stun = 0.8, knock = 35 }),
				row("veterans_wall", "Veteran's Wall", "T", 4, "dome", "Years of standing where it mattered, made into mana over everyone behind you.", { element = "physical", radius = 20, duration = 8, guardMul = 1.1 }),
				row("the_long_road", "The Long Road", "G", 5, "aura", "Everything a long career taught you, all at once, for everyone near you: harder blows, softer wounds.", { element = "holy", allies = true, guards = true, radius = 34, duration = 12, buffMul = 1.2, guardMul = 0.6 }),
			},
		},
		-- ── AWAKENING ARTS: the age it happened at ──
		{
			base = group("tq_age"),
			rows = {
				row("playground_step", "Playground Step", "E", 1, "dash", "You learned to move with mana before you learned to be afraid of it. It still feels like a game of tag.", { element = "wind", range = 24, width = 5, knock = 30 }),
				row("second_nature", "Second Nature", "T", 1, "aura", "Mana you've carried since you were a child doesn't need calling. It's just there, in every blow.", { element = "mana", duration = 10 }),
				row("cohort_drill", "Cohort Drill", "Q", 1, "strike", "The first drill an academy cohort learns, done ten thousand times: three blows, no thought.", { element = "physical", hits = 3 }),
				row("graduation_piece", "Graduation Piece", "R", 2, "nova", "Every academy graduate builds one move of their own for the last exam. This was yours.", { element = "mana", radius = 16, stun = 0.6 }),
				row("shift_workers_pace", "Shift Worker's Pace", "T", 1, "renew", "You worked long nights for years before any of this. You know how to keep going: wounds close slowly while you do.", { element = "life", size = 0.5, duration = 8 }),
				row("trade_hands", "Trade Hands", "R", 2, "field", "A decade of honest work with your hands, and now mana in them: you build a snare in the middle of a fight.", { element = "earth", range = 36, radius = 9, duration = 6, slow = 0.15, slowFor = 0.8, power = 0.5 }),
				row("late_bloom", "Late Bloom", "Q", 1, "wave", "It came late and it came all at once. You let a little of that first flood out again.", { element = "mana", power = 1.15, manaMul = 0.85 }),
				row("unhurried", "Unhurried", "T", 3, "ward", "You were well past thirty before any of this started. You have never once been in a hurry since.", { element = "earth", duration = 8, guardMul = 1.15 }),
				row("second_dawn", "Second Dawn", "G", 2, "nova", "The second awakening left a mark. For a moment it shows: light outward, wounds closing, monsters burning.", { element = "holy", radius = 22, heals = true, healMul = 0.5, stun = 0.6 }),
			},
		},
		-- ── MENTOR'S ARTS: Jayeon Paeng (a Ranger's thread), Muyeol Eom (a Fighter's weight),
		-- Haesun Bae (a Healer's rule) ──
		{
			base = group("tq_mentor"),
			rows = {
				row("needle_and_thread", "Needle and Thread", "Q", 1, "lance", "A line of mana drawn tight through everything in front of you, the way Auntie Paeng threads a needle: first time, every time.", { element = "mana", size = 0.7, width = 2.5 }),
				row("patchwork_ward", "Patchwork Ward", "T", 1, "dome", "Scraps of mana stitched into a cover for everyone close. It holds better than it looks.", { element = "mana", radius = 13, duration = 6 }),
				row("the_long_stitch", "The Long Stitch", "R", 2, "chain", "One thread through five of them, pulled tight.", { element = "mana", chains = 4, jump = 20, stun = 0.5 }),
				row("dawn_set", "Dawn Set", "Q", 3, "strike", "Four blows, the set Muyeol Eom makes you do at five every morning until your arms know it without you.", { element = "physical", hits = 4, power = 1.1 }),
				row("falling_mountain", "Falling Mountain", "R", 4, "leap", "Eom's own: go up, and come down with everything you weigh and everything you've carried.", { element = "earth", range = 32, radius = 12, stun = 1, power = 1.2 }),
				row("one_knee_down", "One Knee Down", "G", 5, "shockwave", "The move that ended his career and saved eleven people: one knee to the ground, and all of it into the street.", { element = "earth", radius = 26, stun = 1.4, knock = 50, power = 1.25 }),
				row("triage_line", "Triage Line", "Q", 2, "motes", "Worst first. Light on everyone close, the way Haesun Bae walks a row of stretchers.", { element = "holy", radius = 20 }),
				row("field_hospital", "Field Hospital", "R", 3, "field", "A circle on the ground where people stop getting worse.", { element = "holy", center = "self", radius = 20, duration = 6, tick = 1, heals = true, guards = true, hit = false }),
				row("nobody_left_behind", "Nobody Left Behind", "G", 4, "renew", "Her one rule, made into light: everyone near you keeps healing until they can walk out.", { element = "holy", radius = 34, duration = 10 }),
			},
		},
		-- ── GUILD SECRETS: collection crews, guilds, freelancers, the Surveillance Team ──
		{
			base = group("tq_guild"),
			rows = {
				row("porters_brace", "Porter's Brace", "T", 1, "ward", "Carry a hundred kilos of crystal through a cave for a year and you learn how to take a hit standing.", { element = "physical", duration = 6, guardMul = 1.1 }),
				row("miners_strike", "Miner's Strike", "R", 1, "eruption", "You've cracked ten thousand crystal seams. The ground under a monster cracks the same way.", { element = "earth", radius = 10, stun = 0.7 }),
				row("guild_formation", "Guild Formation", "T", 2, "aura", "The first thing a guild teaches that the Association doesn't: where to stand. Everyone near you hits harder for it.", { element = "physical", allies = true, radius = 26, duration = 10 }),
				row("strike_team_breach", "Strike Team Breach", "E", 3, "dash", "First through the door, at a run, and whatever was behind it is on the floor.", { element = "physical", range = 28, width = 6, knock = 60, stun = 0.6 }),
				row("squad_leaders_volley", "Squad Leader's Volley", "R", 4, "volley", "On your word, everything the squad has, at once: five bolts of mana in a fan.", { element = "mana", count = 5, arc = 0.6, speed = 170, power = 1.1 }),
				row("jack_of_all_raids", "Jack of All Raids", "R", 2, "cone", "A piece of every party you ever filled in for, thrown out in front of you at once.", { element = "mana", knock = 25 }),
				row("vault_technique", "Vault Technique", "Q", 4, "lance", "From the sealed manuals in a major guild's vault: a line of force with nothing wasted.", { element = "mana", power = 1.2, width = 4 }),
				row("assault_captains_charge", "Assault Captain's Charge", "G", 5, "dash", "The whole strike team behind you, and nothing in front of you for long.", { element = "physical", range = 44, width = 8, knock = 80, stun = 0.8, power = 1.4, guards = true, duration = 3 }),
				row("surveillance_hold", "Surveillance Hold", "R", 3, "eruption", "The Association's own, built to stop a Hunter who won't stop. It works on monsters too.", { element = "mana", radius = 11, stun = 1.8, launch = false, power = 0.8 }),
			},
		},
		-- ── SELF-MADE: one for every class, one for anyone, and a signature ──
		{
			base = group("tq_self"),
			rows = {
				row("raid_rhythm", "Raid Rhythm", "T", 1, "haste", "The pace of the raid where nobody had to say a word. Everyone near you moves to it.", { element = "sound", allies = true, radius = 24, duration = 7 }),
				row("worn_groove", "Worn Groove", "Q", 1, "slash", "The cut your arm has made so many times it has worn a groove in the air.", { element = "physical", classes = { "fighter" }, power = 1.25, size = 1.15 }),
				row("margin_notes", "Margin Notes", "R", 1, "pillar", "The spell in the margins of your notebook, the one that isn't in any school's book.", { element = "mana", classes = { "mage" }, radius = 10, stun = 0.5, power = 1.15 }),
				row("blind_spot", "Blind Spot", "E", 1, "dash", "After enough raids you know where a thing can't see. You're there.", { element = "void", classes = { "assassin" }, center = "target", range = 36, width = 4, power = 1.35 }),
				row("standing_order", "Standing Order", "T", 1, "taunt", "You've said 'behind me' so many times it has become a wall. Everything near comes to you; everyone behind you takes less.", { element = "physical", classes = { "tanker" }, allies = true, radius = 34, duration = 6, hit = false }),
				row("ranging_shot", "Ranging Shot", "Q", 1, "projectile", "The first arrow tells you everything. This is the second.", { element = "physical", classes = { "ranger" }, speed = 200, splash = 7, stun = 0.5, power = 1.2 }),
				row("rounds", "Rounds", "T", 1, "renew", "You walk the line after every fight. Now the light walks it with you.", { element = "holy", classes = { "healer" }, radius = 22, duration = 8 }),
				row("signature", "Signature", "G", 2, "nova", "Every veteran ends up with one move that is only theirs. This is yours: everything, outward, once.", { element = "mana", radius = 20, stun = 0.8, knock = 40, power = 1.1 }),
			},
		},
		-- ── SURVIVOR'S ARTS: a Dungeon Break, the people you got out, a Red Gate, a Double Dungeon ──
		{
			base = group("tq_survivor"),
			rows = {
				row("street_sense", "Street Sense", "E", 1, "haste", "You've run from a break once. Your legs remember which way is out before you do.", { element = "wind", duration = 6 }),
				row("hold_the_corner", "Hold the Corner", "R", 1, "wall", "What you did at the break without knowing how: a line across the street that nothing crosses easily.", { element = "mana", guards = true, power = 0.6, slow = 0.5, slowFor = 1 }),
				row("breakwater", "Breakwater", "G", 3, "shockwave", "The moment the Gate broke, something in you pushed back. Now you can do it on purpose.", { element = "water", radius = 24, knock = 70, stun = 0.8 }),
				row("carry_out", "Carry Out", "E", 2, "dash", "Someone on your shoulder, mana over you both, and you don't stop until you're past the tape.", { element = "physical", range = 30, width = 5, guards = true, duration = 3, knock = 40 }),
				row("stand_over", "Stand Over", "T", 2, "dome", "You stood over a stranger once until help came. This is that, made of mana.", { element = "holy", radius = 14, duration = 7, heals = true, healMul = 0.5 }),
				row("sealed_calm", "Sealed Calm", "T", 3, "ward", "Inside a Red Gate there is no way out, so you stopped looking for one. The calm stayed.", { element = "void", duration = 8, heals = true, healMul = 0.6, guardMul = 1.1 }),
				row("red_hour", "Red Hour", "R", 4, "aura", "The hour the Gate turned red, you fought like something cornered. You can call that hour back.", { element = "fire", duration = 7, buffMul = 1.5 }),
				row("last_one_out", "Last One Out", "G", 6, "strike", "What you did to the thing on the throne when everyone else was down.", { element = "physical", hits = 5, range = 14, power = 1.35, stun = 1 }),
				row("hollow_echo", "Hollow Echo", "R", 5, "implode", "Something in that second dungeon moved a way nothing should. You've never told anyone you copied it.", { element = "void", radius = 15, power = 1.3, stun = 0.8 }),
			},
		},
		-- ── MONSTER STUDIES: what a rare one does that the rest of its kind doesn't ──
		{
			base = group("tq_beast"),
			rows = {
				row("wolfs_circle", "Wolf's Circle", "E", 1, "dash", "Dire wolves never come straight at you. Neither do you, now.", { element = "physical", center = "target", range = 30, width = 4, slow = 0.6, slowFor = 2, power = 1.1 }),
				row("spiders_line", "Spider's Line", "R", 1, "field", "A broodmother's web isn't glue, it's tension. You lay mana the same way, and whatever walks in stays.", { element = "venom", range = 34, radius = 9, duration = 6, slow = 0.12, slowFor = 0.8, power = 0.5 }),
				row("harpys_dive", "Harpy's Dive", "E", 2, "leap", "Straight up, straight down, the way the harpies over the reservoir Gate did it.", { element = "wind", range = 30, radius = 9, stun = 0.6 }),
				row("mantis_draw", "Mantis Draw", "Q", 3, "slash", "A blade mantis doesn't swing. Its arm is in one place, and then it's in another.", { element = "physical", power = 1.3, arc = 0.25, range = 13 }),
				row("nagas_coil", "Naga's Coil", "R", 3, "orbit", "The sea-serpent fought in circles. You took the circles: water turning around you, cutting what comes close.", { element = "water", radius = 11, duration = 5 }),
				row("golems_patience", "Golem's Patience", "T", 2, "ward", "A crystal golem let forty blows land before it moved once. You learned what it was waiting for.", { element = "earth", duration = 9, guardMul = 1.2 }),
				row("basilisks_stare", "Basilisk's Stare", "T", 4, "curse", "You can't turn anything to stone. You learned what the look does just before the stone.", { element = "earth", weaken = true, slow = 0.35, slowFor = 4 }),
				row("drakes_breath", "Drake's Breath", "R", 4, "cone", "Not fire from the lungs: mana, shaped the way a marsh drake shapes it, low and wide.", { element = "fire", burn = 0.35, size = 1.2 }),
				row("lycans_second_wind", "Lycan's Second Wind", "G", 5, "aura", "The white lycan fought hardest at the end, when it should have been finished. So can you.", { element = "physical", guards = true, duration = 10, buffMul = 1.3, guardMul = 0.6 }),
			},
		},
		-- ── EXCHANGE ARTS: the Kogetsu school (Kanazawa), the Foundry (Pittsburgh), the Nine Bends
		-- lineage (the upper Yangtze), the Monsoon Breath (Pune), the Lantern Order (Bruges) ──
		{
			base = group("tq_abroad"),
			rows = {
				row("kogetsu_ebb", "Kogetsu First Form: Ebb", "Q", 2, "slash", "The Kogetsu school's first form: draw, cut, and the blade is already back. They teach it for a year before the second.", { element = "water", power = 1.2, arc = 0.2 }),
				row("kogetsu_flood_tide", "Kogetsu Final Form: Flood Tide", "G", 6, "wave", "The form the school shows visitors once and never explains: one cut, and the street is under water for as long as it takes.", { element = "water", width = 9, size = 1.8, power = 1.5, knock = 45 }),
				row("foundry_hook", "Foundry Hook", "Q", 1, "strike", "One punch, thrown the Foundry way: with the whole floor behind it.", { element = "physical", hits = 1, power = 1.3, knock = 45 }),
				row("freight_line", "Freight Line", "R", 4, "dash", "The heavy style's answer to everything: straight through it.", { element = "physical", range = 34, width = 7, knock = 80, power = 1.3 }),
				row("nine_bends_palm", "Nine Bends Palm", "R", 2, "cone", "The lineage's opening hand. The push arrives after the palm has already stopped.", { element = "wind", knock = 55, size = 0.8, power = 1.15 }),
				row("river_returns", "River Returns", "T", 4, "ward", "Yield nine times, the lineage says, and the tenth is yours. Blows slide off, and a breath comes back.", { element = "water", duration = 8, heals = true, healMul = 0.5, guardMul = 1.15 }),
				row("monsoon_breath", "Monsoon Breath", "T", 1, "cleanse", "In for the rain, out for the flood. Fear and fatigue leave everyone near you with it.", { element = "water" }),
				row("still_water_form", "Still Water Form", "T", 3, "renew", "Hold the breath at the bottom and the mana pools. Wounds close on everyone standing in it.", { element = "water", radius = 22, duration = 8 }),
				row("lantern_oath", "Lantern Oath", "T", 2, "dome", "The Lantern Order's first vow, spoken aloud: a light held over whoever is behind you.", { element = "holy", radius = 16, duration = 7 }),
				row("vigil_of_the_order", "Vigil of the Order", "G", 5, "taunt", "The Order's knights stand a night's vigil before their first Gate. This is the vigil, all at once: everything comes to you, and nothing gets past.", { element = "holy", allies = true, radius = 50, duration = 8, stun = 0.8, power = 1.2 }),
			},
		},
	},
}
