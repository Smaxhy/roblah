--[[
	SUBCLASSES, CLASS UPGRADES AND THE MONARCH CLASSES (BitLeveling, ORIGINAL game content).
	Plain data, no Roblox globals: the shared modules read it (Hunter/Ladder, Hunter/Progression's
	extension, Hunter/Abilities_Subclass, Hunter/MonarchClasses), the server applies it
	(server/HunterLive/Ladder), the client draws it.

	Every main class has THREE subclasses or more, picked once a Hunter has their licence (and Hunter
	Level 12), on the class's own constellation, beside its first star:

	  fighter   Blade Master (the owner's), Iron Breaker (the owner's), Wildheart
	  mage      Arcanist (the owner's), Tempest Weaver (the owner's), Emberwright, Gravecaller
	  assassin  Phantom (the owner's), Venom Dancer (the owner's), Rimeblade
	  tanker    Sentinel (the owner's), Bulwark (the owner's), Tidewall
	  ranger    Marksman (the owner's), Pathfinder (the owner's), Beastcaller
	  healer    Lifebinder (the owner's), Exorcist (the owner's), Choirwarden

	The owner made the first two of each in Studio (Hunter/Progression: the "_spec_1" and
	"_spec_2" keystones); this file names them and adds the rest ("_spec_3" and on), and for all of
	them: their own moves (Abilities_Subclass), a branch of stars that grows from the
	subclass's keystone, and the three CLASS UPGRADES (Hunter/Ladder). Nothing may count on how many a
	class has: go over Subclasses.byClass.

	  tier 1  the S+ trial's prize: a new class name (t1), every move in its first upgraded form
	  tier 2  the SS+ trial's: a second new name (t2), every move's second form, more moves
	  tier 3  the SSS+ trial's: an ORIGINAL MONARCH of the class and the subclass (monarch)

	THE MONARCHS HERE ARE THE GAME'S OWN. None is a canon Monarch, none takes a canon title
	(never Shadow, Fangs or Beasts, Frost, Plagues, Iron Body, White Flames, Transfiguration,
	the Beginning or Dragons, Destruction), none is Sung Jinwoo's. A Monarch's host is mana given a
	shape; the one who raises the dead is the GRAVECALLER (the owner: "more like necromancy"), and that
	is this game's own too: no soldiers of darkness, but the very monsters you put down, in the pale
	green light of a grave lantern (server/HunterLive/Risen). Every one is marked non-canon where it is
	shown.
]]

local Subclasses = {}

-- { id, class, name, node (the keystone's star id), element (its moves' colours), color =
--   { core, glow, dark } (the aura and the upgrade's light), blurb, t1, t2 (upgrade names),
--   monarch = { id, title, short, blurb }, keystone (a new keystone's effect: the owner's two
--   keep theirs), branch = { { name, effect } x5 }, rings = { [1] = { 4 names }, ... } }
Subclasses.list = {
	-- ══ FIGHTER ══
	{
		id = "blade_master", class = "fighter", name = "Blade Master", node = "ft_spec_1", element = "physical",
		color = { core = { 205, 222, 255 }, glow = { 255, 255, 255 }, dark = { 54, 70, 118 } },
		blurb = "One blade, perfect cuts. Fast slashes that reach far.",
		t1 = "Sword Saint", t2 = "Edge Sovereign",
		monarch = { id = "edges", title = "Monarch of the Thousand Edges", short = "Edge Monarch", blurb = "Every blade in the world leans toward this Hunter. A cut from them splits the street end to end." },
		branch = { { "Keen Line", { dmgKind = { aoe = 0.04 } } }, { "Clean Draw", { cdSlot = { Q = 0.03 } } }, { "Blade Sense", { crit = 0.03 } }, { "Long Edge", { attack = 0.05 } }, { "One Perfect Cut", { dmgSlot = { G = 0.08 }, attack = 0.04 } } },
		rings = {
			{ "Saint's Edge", "Saint's Footwork", "Saint's Focus", "Saint's Verdict" },
			{ "Sovereign Steel", "Sovereign Reach", "Sovereign Pace", "Sovereign Decree" },
			{ "Edge Crown", "Edge Throne", "Edge Tide", "Edge Eternal" },
		},
	},
	{
		id = "iron_breaker", class = "fighter", name = "Iron Breaker", node = "ft_spec_2", element = "earth",
		color = { core = { 255, 150, 64 }, glow = { 255, 222, 166 }, dark = { 72, 50, 40 } },
		blurb = "Heavy blows and a body like an anvil. Break armor, break walls.",
		t1 = "Anvil Knight", t2 = "Forgeheart Lord",
		monarch = { id = "anvil", title = "Monarch of the Unbending Anvil", short = "Anvil Monarch", blurb = "A body that rings like struck steel. Every blow that lands on them makes them hit harder." },
		branch = { { "Heavy Hands", { dmgKind = { strike = 0.04 } } }, { "Thick Hide", { tough = 0.02 } }, { "Breaker's Swing", { attack = 0.04 } }, { "Iron Lungs", { health = 0.04 } }, { "Anvil Heart", { tough = 0.04, dmgKind = { strike = 0.06 } } } },
		rings = {
			{ "Anvil Plate", "Anvil Grip", "Anvil Stance", "Anvil Oath" },
			{ "Forgeheart Weight", "Forgeheart Ember", "Forgeheart Wall", "Forgeheart Blow" },
			{ "Unbending Will", "Unbending Hide", "Unbending Fist", "Unbending Crown" },
		},
	},
	{
		id = "wildheart", class = "fighter", name = "Wildheart", node = "ft_spec_3", element = "physical",
		color = { core = { 255, 186, 72 }, glow = { 255, 240, 196 }, dark = { 108, 58, 20 } },
		blurb = "Fight like a wild animal: pounce, claw and roar.",
		t1 = "Feral Champion", t2 = "Primal Lord",
		keystone = { dmgKind = { strike = 0.14, dash = 0.1 }, speed = 0.03 },
		monarch = { id = "wilds", title = "Monarch of the Roaring Wilds", short = "Wild Monarch", blurb = "Their roar empties a district. Great beasts of mana run beside them." },
		branch = { { "Pounce", { dmgKind = { dash = 0.04 } } }, { "Claw Rhythm", { cdSlot = { Q = 0.03 } } }, { "Pack Sense", { speed = 0.02 } }, { "Thick Mane", { health = 0.04 } }, { "Heart of the Wild", { dmgKind = { strike = 0.06, dash = 0.06 } } } },
		rings = {
			{ "Feral Stride", "Feral Bite", "Feral Howl", "Feral Crown" },
			{ "Primal Sinew", "Primal Roar", "Primal Hunt", "Primal Throne" },
			{ "Wild Tide", "Wild Crown", "Wild Storm", "Wild Eternal" },
		},
	},
	-- ══ MAGE ══
	{
		id = "arcanist", class = "mage", name = "Arcanist", node = "mg_spec_1", element = "mana",
		color = { core = { 120, 142, 255 }, glow = { 222, 230, 255 }, dark = { 38, 28, 118 } },
		blurb = "Pure mana, drawn in perfect lines. Bolts and beams that never miss.",
		t1 = "Star Scholar", t2 = "Archsage of Stars",
		monarch = { id = "codex", title = "Monarch of the Starlit Codex", short = "Codex Monarch", blurb = "They write spells across the sky, and the stars do what the page says." },
		branch = { { "Clean Formula", { dmgKind = { beam = 0.04 } } }, { "Deep Well", { mana = 0.05 } }, { "Quick Script", { cd = 0.02 } }, { "Starlight Ink", { dmgKind = { projectile = 0.05 } } }, { "The Open Codex", { dmgElement = { mana = 0.1 }, mana = 0.05 } } },
		rings = {
			{ "Scholar's Lens", "Scholar's Ink", "Scholar's Page", "Scholar's Star" },
			{ "Archsage's Chart", "Archsage's Orbit", "Archsage's Well", "Archsage's Law" },
			{ "Codex Crown", "Codex Sky", "Codex Tide", "Codex Eternal" },
		},
	},
	{
		id = "tempest_weaver", class = "mage", name = "Tempest Weaver", node = "mg_spec_2", element = "lightning",
		color = { core = { 140, 200, 255 }, glow = { 245, 250, 255 }, dark = { 40, 60, 190 } },
		blurb = "Weave storms out of mana. Lightning that jumps, thunder that stuns.",
		t1 = "Storm Caller", t2 = "Thunder Sovereign",
		monarch = { id = "storm", title = "Monarch of the Ninefold Storm", short = "Storm Monarch", blurb = "Nine storms answer to them. When they look up, the sky over the whole city goes dark." },
		branch = { { "Static Hands", { dmgKind = { chain = 0.05 } } }, { "Charged Air", { regen = 0.04 } }, { "Fork Bolt", { dmgElement = { lightning = 0.05 } } }, { "Eye of the Storm", { dmgKind = { zone = 0.04 } } }, { "Storm Loom", { dmgElement = { lightning = 0.08 }, cd = 0.02 } } },
		rings = {
			{ "Caller's Spark", "Caller's Cloud", "Caller's Clap", "Caller's Crown" },
			{ "Thunder Mantle", "Thunder Step", "Thunder Well", "Thunder Law" },
			{ "Storm Throne", "Storm Tide", "Storm Ring", "Storm Eternal" },
		},
	},
	{
		id = "emberwright", class = "mage", name = "Emberwright", node = "mg_spec_3", element = "fire",
		color = { core = { 255, 92, 40 }, glow = { 255, 212, 124 }, dark = { 120, 22, 10 } },
		blurb = "Shape fire like a smith shapes iron. Burns that spread and explode.",
		t1 = "Flame Artisan", t2 = "Furnace Lord",
		keystone = { dmgElement = { fire = 0.18 }, dmgKind = { aoe = 0.08 } },
		monarch = { id = "furnace", title = "Monarch of the Crimson Furnace", short = "Furnace Monarch", blurb = "The air around them shimmers. They can light a whole district like a forge." },
		branch = { { "Kindling", { burn = 0.06 } }, { "Bellows", { regen = 0.04 } }, { "Forge Heat", { dmgElement = { fire = 0.05 } } }, { "Ash Cloak", { tough = 0.02 } }, { "Living Furnace", { dmgElement = { fire = 0.08 }, burn = 0.08 } } },
		rings = {
			{ "Artisan's Spark", "Artisan's Coal", "Artisan's Bellows", "Artisan's Crown" },
			{ "Furnace Door", "Furnace Heart", "Furnace Draft", "Furnace Law" },
			{ "Crimson Tide", "Crimson Crown", "Crimson Sky", "Crimson Eternal" },
		},
	},
	{
		id = "gravecaller", class = "mage", name = "Gravecaller", node = "mg_spec_4", element = "grave",
		color = { core = { 62, 222, 176 }, glow = { 226, 255, 240 }, dark = { 14, 58, 58 } },
		blurb = "What you beat gets up again and fights for you. Even bosses.",
		t1 = "Tomb Shepherd", t2 = "Barrow Sovereign",
		keystone = { dmgElement = { grave = 0.12 }, mana = 0.06, health = 0.04 },
		monarch = { id = "grave", title = "Monarch of the Restless Grave", short = "Grave Monarch", blurb = "Nothing they have beaten ever really lies down. When they lift their lantern, a whole field of it stands up." },
		branch = { { "Cold Fingers", { dmgElement = { grave = 0.04 } } }, { "Lantern Oil", { mana = 0.05 } }, { "Long Memory", { buff = 0.06 } }, { "Grave Dirt", { dmgKind = { zone = 0.05 } } }, { "The Lit Lantern", { dmgElement = { grave = 0.08 }, cd = 0.02 } } },
		rings = {
			{ "Shepherd's Crook", "Shepherd's Cloak", "Shepherd's Bell", "Shepherd's Flock" },
			{ "Barrow Gate", "Barrow Stone", "Barrow Wind", "Barrow Law" },
			{ "Restless Hand", "Restless Bones", "Restless Night", "Restless Eternal" },
		},
	},
	-- ══ ASSASSIN ══
	{
		id = "phantom", class = "assassin", name = "Phantom", node = "as_spec_1", element = "void",
		color = { core = { 172, 112, 255 }, glow = { 236, 216, 255 }, dark = { 30, 10, 52 } },
		blurb = "Vanish, appear behind them, vanish again.",
		t1 = "Veil Walker", t2 = "Hushed Sovereign",
		monarch = { id = "veil", title = "Monarch of the Silent Veil", short = "Veil Monarch", blurb = "Nobody sees them come. A whole street of monsters falls before the first one turns round." },
		branch = { { "Soft Step", { speed = 0.02 } }, { "Quick Vanish", { cdKind = { blink = 0.04 } } }, { "Unseen Edge", { crit = 0.03 } }, { "Second Step", { cdSlot = { E = 0.04 } } }, { "Behind You", { dmgKind = { dash = 0.08 }, crit = 0.02 } } },
		rings = {
			{ "Walker's Hush", "Walker's Fade", "Walker's Knife", "Walker's Crown" },
			{ "Hushed Step", "Hushed Edge", "Hushed Night", "Hushed Law" },
			{ "Veil Crown", "Veil Tide", "Veil Hour", "Veil Eternal" },
		},
	},
	{
		id = "venom_dancer", class = "assassin", name = "Venom Dancer", node = "as_spec_2", element = "venom",
		color = { core = { 140, 240, 82 }, glow = { 222, 255, 172 }, dark = { 30, 80, 20 } },
		blurb = "Dance through a crowd and leave poison in every cut.",
		t1 = "Viper Saint", t2 = "Venom Sovereign",
		monarch = { id = "venoms", title = "Monarch of the Thousand Venoms", short = "Venom Monarch", blurb = "A thousand poisons, each one their own. Monsters wilt where they walk." },
		branch = { { "Coated Blades", { burn = 0.06 } }, { "Light Feet", { speed = 0.02 } }, { "Sick Air", { dmgKind = { zone = 0.05 } } }, { "Antidote Blood", { tough = 0.02 } }, { "The Last Dance", { dmgElement = { venom = 0.1 }, burn = 0.06 } } },
		rings = {
			{ "Viper's Coil", "Viper's Kiss", "Viper's Step", "Viper's Crown" },
			{ "Venom Mantle", "Venom Bloom", "Venom Well", "Venom Law" },
			{ "Thousand Stings", "Thousand Mists", "Thousand Crowns", "Thousand Eternal" },
		},
	},
	{
		id = "rimeblade", class = "assassin", name = "Rimeblade", node = "as_spec_3", element = "frost",
		color = { core = { 150, 222, 255 }, glow = { 240, 252, 255 }, dark = { 40, 90, 172 } },
		blurb = "Cold knives. Freeze them still, then shatter them.",
		t1 = "Rime Reaper", t2 = "Winter Sovereign",
		keystone = { dmgElement = { frost = 0.16 }, crit = 0.03 },
		monarch = { id = "winter", title = "Monarch of the Pale Winter", short = "Winter Monarch", blurb = "Snow falls where they stand, even in summer. Whole streets freeze in one breath." },
		branch = { { "Cold Edge", { dmgElement = { frost = 0.04 } } }, { "Thin Ice", { speed = 0.02 } }, { "Shatter Point", { crit = 0.03 } }, { "Frost Breath", { regen = 0.04 } }, { "Heart of Rime", { dmgElement = { frost = 0.08 }, crit = 0.02 } } },
		rings = {
			{ "Reaper's Chill", "Reaper's Shard", "Reaper's Step", "Reaper's Crown" },
			{ "Winter Mantle", "Winter Fang", "Winter Well", "Winter Law" },
			{ "Pale Crown", "Pale Tide", "Pale Sky", "Pale Eternal" },
		},
	},
	-- ══ TANKER ══
	{
		id = "sentinel", class = "tanker", name = "Sentinel", node = "tk_spec_1", element = "earth",
		color = { core = { 206, 162, 112 }, glow = { 255, 222, 164 }, dark = { 70, 50, 36 } },
		blurb = "Stand like a mountain. Stone walls, stone skin, the ground on your side.",
		t1 = "Stone Warden", t2 = "Mountain Lord",
		monarch = { id = "mountain", title = "Monarch of the Mountain Throne", short = "Mountain Monarch", blurb = "The ground itself guards them. They raise cliffs to close a whole street." },
		branch = { { "Rooted", { guard = 0.04 } }, { "Granite Skin", { tough = 0.02 } }, { "Earth Call", { dmgElement = { earth = 0.05 } } }, { "Long Watch", { guardTime = 0.05 } }, { "Living Mountain", { guard = 0.06, health = 0.05 } } },
		rings = {
			{ "Warden's Stone", "Warden's Root", "Warden's Wall", "Warden's Crown" },
			{ "Mountain Mantle", "Mountain Step", "Mountain Well", "Mountain Law" },
			{ "Throne Stone", "Throne Peak", "Throne Tide", "Throne Eternal" },
		},
	},
	{
		id = "bulwark", class = "tanker", name = "Bulwark", node = "tk_spec_2", element = "holy",
		color = { core = { 255, 214, 120 }, glow = { 255, 248, 222 }, dark = { 140, 100, 40 } },
		blurb = "A shield of light for everyone behind you.",
		t1 = "Bastion Knight", t2 = "Rampart Sovereign",
		monarch = { id = "bastion", title = "Monarch of the Last Bastion", short = "Bastion Monarch", blurb = "Their barrier can cover a whole district. Nothing behind it gets hurt." },
		branch = { { "Wide Shield", { guard = 0.04 } }, { "Steady Arms", { health = 0.04 } }, { "Shield Bash", { dmgKind = { taunt = 0.06 } } }, { "Hold Together", { cdKind = { shield = 0.04 } } }, { "The Last Wall", { guard = 0.06, tough = 0.03 } } },
		rings = {
			{ "Bastion Plate", "Bastion Light", "Bastion Gate", "Bastion Crown" },
			{ "Rampart Mantle", "Rampart Step", "Rampart Well", "Rampart Law" },
			{ "Last Light", "Last Gate", "Last Crown", "Last Eternal" },
		},
	},
	{
		id = "tidewall", class = "tanker", name = "Tidewall", node = "tk_spec_3", element = "water",
		color = { core = { 62, 170, 255 }, glow = { 202, 240, 255 }, dark = { 10, 50, 130 } },
		blurb = "A wall of water: it takes the blow and pushes back.",
		t1 = "Tide Guardian", t2 = "Deepwater Lord",
		keystone = { guard = 0.08, heal = 0.08, tough = 0.04 },
		monarch = { id = "tide", title = "Monarch of the Deep Tide", short = "Tide Monarch", blurb = "A sea of mana rises when they call it. The flood washes monsters out of the city." },
		branch = { { "Flowing Guard", { guard = 0.04 } }, { "Undertow", { dmgElement = { water = 0.05 } } }, { "Cool Head", { regen = 0.04 } }, { "Riptide", { dmgKind = { aoe = 0.05 } } }, { "High Tide", { guard = 0.05, heal = 0.06 } } },
		rings = {
			{ "Guardian's Swell", "Guardian's Wave", "Guardian's Reef", "Guardian's Crown" },
			{ "Deepwater Mantle", "Deepwater Pull", "Deepwater Well", "Deepwater Law" },
			{ "Deep Crown", "Deep Flood", "Deep Sky", "Deep Eternal" },
		},
	},
	-- ══ RANGER ══
	{
		id = "marksman", class = "ranger", name = "Marksman", node = "rg_spec_1", element = "physical",
		color = { core = { 255, 230, 152 }, glow = { 255, 255, 232 }, dark = { 120, 90, 30 } },
		blurb = "One arrow, one target, from very far away.",
		t1 = "Star Archer", t2 = "Horizon Sovereign",
		monarch = { id = "horizon", title = "Monarch of the Far Horizon", short = "Horizon Monarch", blurb = "Their arrows fall from past the edge of sight, on every monster in the district." },
		branch = { { "Steady Aim", { crit = 0.03 } }, { "Long Draw", { dmgKind = { projectile = 0.05 } } }, { "Eagle Eye", { dmgKind = { lance = 0.05, beam = 0.03 } } }, { "Quick Nock", { cdSlot = { Q = 0.03 } } }, { "Perfect Shot", { crit = 0.03, dmgKind = { projectile = 0.06 } } } },
		rings = {
			{ "Archer's Sight", "Archer's Draw", "Archer's Wind", "Archer's Crown" },
			{ "Horizon Mantle", "Horizon Line", "Horizon Well", "Horizon Law" },
			{ "Far Crown", "Far Tide", "Far Sky", "Far Eternal" },
		},
	},
	{
		id = "pathfinder", class = "ranger", name = "Pathfinder", node = "rg_spec_2", element = "wind",
		color = { core = { 152, 255, 216 }, glow = { 236, 255, 246 }, dark = { 40, 130, 110 } },
		blurb = "Run with the wind. Traps, gusts and arrows on the move.",
		t1 = "Wind Strider", t2 = "Sky Sovereign",
		monarch = { id = "sky", title = "Monarch of the Endless Sky", short = "Sky Monarch", blurb = "The wind carries them anywhere. A storm of blades and air follows them over the rooftops." },
		branch = { { "Tailwind", { speed = 0.02 } }, { "Gust Arrow", { dmgElement = { wind = 0.05 } } }, { "Snare Craft", { dmgKind = { zone = 0.05 } } }, { "Open Road", { cd = 0.02 } }, { "Wind's Path", { speed = 0.03, dmgElement = { wind = 0.08 } } } },
		rings = {
			{ "Strider's Gale", "Strider's Leap", "Strider's Snare", "Strider's Crown" },
			{ "Sky Mantle", "Sky Step", "Sky Well", "Sky Law" },
			{ "Endless Gale", "Endless Crown", "Endless Tide", "Endless Eternal" },
		},
	},
	{
		id = "beastcaller", class = "ranger", name = "Beastcaller", node = "rg_spec_3", element = "mana",
		color = { core = { 255, 200, 92 }, glow = { 255, 246, 210 }, dark = { 120, 80, 20 } },
		blurb = "A summoner: call beasts and knights of mana that fight beside you.",
		t1 = "Host Caller", t2 = "Legion Lord",
		keystone = { dmgKind = { construct = 0.25 }, cd = 0.04 },
		monarch = { id = "host", title = "Monarch of the Marching Host", short = "Host Monarch", blurb = "An army of mana-made beasts and knights marches with them, and it grows every year." },
		branch = { { "Calling Whistle", { dmgKind = { construct = 0.06 } } }, { "Bond of Mana", { mana = 0.05 } }, { "Pack Leader", { dmgKind = { construct = 0.06 } } }, { "Quick Call", { cdKind = { construct = 0.05 } } }, { "Lord of the Pack", { dmgKind = { construct = 0.1 }, regen = 0.04 } } },
		rings = {
			{ "Herald's Horn", "Herald's Banner", "Herald's Bond", "Herald's Crown" },
			{ "Legion Mantle", "Legion March", "Legion Well", "Legion Law" },
			{ "Host Crown", "Host Tide", "Host Banner", "Host Eternal" },
		},
	},
	-- ══ HEALER ══
	{
		id = "lifebinder", class = "healer", name = "Lifebinder", node = "hl_spec_1", element = "life",
		color = { core = { 128, 240, 122 }, glow = { 240, 255, 212 }, dark = { 40, 110, 40 } },
		blurb = "Bind life to your friends: heals that grow and keep growing.",
		t1 = "Bloom Saint", t2 = "Grove Sovereign",
		monarch = { id = "bloom", title = "Monarch of the Evergreen Bloom", short = "Bloom Monarch", blurb = "Flowers open where they walk. Nobody near them stays down for long." },
		branch = { { "Green Thumb", { heal = 0.04 } }, { "Deep Roots", { health = 0.04 } }, { "Sap Flow", { regen = 0.05 } }, { "Blossom", { cdKind = { heal = 0.04 } } }, { "Tree of Life", { heal = 0.08, regen = 0.04 } } },
		rings = {
			{ "Saint's Seed", "Saint's Root", "Saint's Leaf", "Saint's Bloom" },
			{ "Grove Mantle", "Grove Spring", "Grove Well", "Grove Law" },
			{ "Evergreen Crown", "Evergreen Tide", "Evergreen Sky", "Evergreen Eternal" },
		},
	},
	{
		id = "exorcist", class = "healer", name = "Exorcist", node = "hl_spec_2", element = "holy",
		color = { core = { 255, 240, 170 }, glow = { 255, 255, 240 }, dark = { 200, 150, 60 } },
		blurb = "Light that heals friends and burns monsters.",
		t1 = "Dawn Saint", t2 = "Radiant Sovereign",
		monarch = { id = "dawn", title = "Monarch of the Radiant Dawn", short = "Dawn Monarch", blurb = "They bring morning with them. A whole district of monsters burns in their light." },
		branch = { { "Bright Word", { dmgElement = { holy = 0.05 } } }, { "Holy Ground", { dmgKind = { zone = 0.05 } } }, { "Morning Prayer", { heal = 0.04 } }, { "Clear Light", { cdKind = { beam = 0.04 } } }, { "First Light", { dmgElement = { holy = 0.08 }, heal = 0.04 } } },
		rings = {
			{ "Dawn Ray", "Dawn Hymn", "Dawn Gate", "Dawn Crown" },
			{ "Radiant Mantle", "Radiant Step", "Radiant Well", "Radiant Law" },
			{ "Sunrise Crown", "Sunrise Tide", "Sunrise Sky", "Sunrise Eternal" },
		},
	},
	{
		id = "choirwarden", class = "healer", name = "Choirwarden", node = "hl_spec_3", element = "sound",
		color = { core = { 202, 172, 255 }, glow = { 250, 240, 255 }, dark = { 90, 70, 150 } },
		blurb = "Sing, and your team fights harder. Shout, and monsters shake apart.",
		t1 = "Song Keeper", t2 = "Chorus Sovereign",
		keystone = { buff = 0.12, regen = 0.08 },
		monarch = { id = "choir", title = "Monarch of the Resounding Choir", short = "Choir Monarch", blurb = "Their song carries across the city. Every Hunter who hears it fights like an S-rank." },
		branch = { { "Clear Voice", { buff = 0.04 } }, { "Steady Breath", { regen = 0.04 } }, { "Echo", { dmgElement = { sound = 0.05 } } }, { "Harmony", { heal = 0.04 } }, { "Grand Chorus", { buff = 0.06, dmgElement = { sound = 0.06 } } } },
		rings = {
			{ "Keeper's Note", "Keeper's Chord", "Keeper's Hymn", "Keeper's Crown" },
			{ "Chorus Mantle", "Chorus Echo", "Chorus Well", "Chorus Law" },
			{ "Resounding Crown", "Resounding Tide", "Resounding Sky", "Resounding Eternal" },
		},
	},
}

-- the costs of a subclass's branch (five stars) and of each upgrade's ring (four stars a tier)
Subclasses.BRANCH_COST = { 1, 1, 2, 1, 3 }
Subclasses.BRANCH_KIND = { "small", "small", "notable", "small", "keystone" }
Subclasses.RING_COST = { { 2, 2, 2, 3 }, { 2, 3, 3, 3 }, { 3, 3, 3, 4 } }
Subclasses.RING_KIND = { "notable", "notable", "notable", "keystone" }
-- what an upgrade's ring stars give, by tier (on top of the buffed constellation)
Subclasses.RING_EFFECT = {
	{ { dmg = 0.04 }, { health = 0.05 }, { mana = 0.06 }, { dmgSlot = { G = 0.1 }, dmg = 0.04 } },
	{ { dmg = 0.06 }, { health = 0.07, tough = 0.02 }, { regen = 0.08, mana = 0.06 }, { dmgSlot = { G = 0.14 }, dmg = 0.06 } },
	{ { dmg = 0.09 }, { health = 0.1, tough = 0.03 }, { regen = 0.1, mana = 0.1 }, { dmgSlot = { G = 0.2 }, dmg = 0.1 } },
}

--[[ THE THREE BRANCHES of every subclass's tree (the owner: "sub class skill trees and much
	more", "bigger and easier to manage"). Each subclass has one ATTACK branch, one DEFENCE
	branch and one MOVEMENT branch (speed, cooldowns and mana), five stars each, the fifth a
	keystone. The first row of each entry is the branch the subclass always had (its stars are
	the subclass's `branch` above); the other two are new.

	  { branch name, role, the word for its second upgrade star, { { star, effect } x5 }? }

	After the branches come the three upgrade tiers (S+, SS+, SSS+): two more stars on each
	branch a tier, and the three meet in that tier's crown (a keystone). Hunter/ProgressionMore
	lays them out; Hunter/Ladder asks for one whole branch (any) and each crown held. ]]
Subclasses.BRANCHES = {
	blade_master = {
		{ "Edge", "attack", "Line" },
		{ "Parry", "defence", "Poise", { { "Turned Blade", { guard = 0.04 } }, { "Steady Wrist", { tough = 0.02 } }, { "Answering Cut", { guardTime = 0.06, crit = 0.02 } }, { "Calm Breath", { health = 0.04 } }, { "The Still Blade", { guard = 0.06, tough = 0.03 } } } },
		{ "Footwork", "movement", "Stride", { { "Light Sole", { speed = 0.02 } }, { "Quick Sheath", { cdSlot = { E = 0.04 } } }, { "Drawn Breath", { regen = 0.05, cd = 0.01 } }, { "Short Rest", { cost = 0.03 } }, { "Seven Steps", { speed = 0.03, cdSlot = { E = 0.05 } } } } },
	},
	iron_breaker = {
		{ "Anvil", "attack", "Strike" },
		{ "Plate", "defence", "Rivet", { { "Riveted Skin", { tough = 0.02 } }, { "Deep Chest", { health = 0.04 } }, { "Tempered Bones", { toughLow = 0.06, health = 0.03 } }, { "Braced Knees", { guard = 0.04 } }, { "The Standing Anvil", { tough = 0.04, health = 0.06 } } } },
		{ "Charge", "movement", "Rush", { { "Heavy Start", { speed = 0.02 } }, { "Rolling Weight", { cdSlot = { E = 0.04 } } }, { "Hot Blood", { regen = 0.05, cdKind = { dash = 0.04 } } }, { "Second Wind", { cost = 0.03 } }, { "The Avalanche", { cdSlot = { E = 0.06 }, speed = 0.03 } } } },
	},
	wildheart = {
		{ "Hunt", "attack", "Claw" },
		{ "Hide", "defence", "Pelt", { { "Scarred Pelt", { tough = 0.02 } }, { "Big Lungs", { health = 0.04 } }, { "Cornered Fury", { toughLow = 0.08, health = 0.02 } }, { "Lick the Wound", { heal = 0.05 } }, { "The Old Bear", { health = 0.07, tough = 0.03 } } } },
		{ "Stride", "movement", "Lope", { { "Long Lope", { speed = 0.02 } }, { "Restless Paws", { cdSlot = { E = 0.04 } } }, { "Scent on the Wind", { speed = 0.02, regen = 0.04 } }, { "Lean Winter", { cost = 0.03 } }, { "The Running Pack", { speed = 0.04, cd = 0.02 } } } },
	},
	arcanist = {
		{ "Formula", "attack", "Cipher" },
		{ "Ward", "defence", "Seal", { { "Chalk Circle", { guard = 0.04 } }, { "Written Skin", { tough = 0.02 } }, { "Mirror Script", { guardTime = 0.06, guard = 0.02 } }, { "Margin Notes", { health = 0.04 } }, { "The Sealed Page", { guard = 0.07, tough = 0.02 } } } },
		{ "Flow", "movement", "Current", { { "Even Hand", { cost = 0.02 } }, { "Turned Page", { cd = 0.015 } }, { "Second Draft", { cdSlot = { Q = 0.04 }, regen = 0.03 } }, { "Full Inkwell", { mana = 0.05 } }, { "The Endless Margin", { regen = 0.08, cost = 0.03 } } } },
	},
	tempest_weaver = {
		{ "Storm", "attack", "Bolt" },
		{ "Veil", "defence", "Shroud", { { "Grounded", { tough = 0.02 } }, { "Cloud Cloak", { guard = 0.04 } }, { "Lightning Rod", { toughLow = 0.06, health = 0.02 } }, { "Rain Skin", { health = 0.04 } }, { "The Calm Eye", { tough = 0.03, guard = 0.06 } } } },
		{ "Gale", "movement", "Gust", { { "Rising Wind", { speed = 0.02 } }, { "Quick Charge", { regen = 0.05 } }, { "Thunder Pace", { cdSlot = { E = 0.05 }, speed = 0.01 } }, { "Thin Air", { cost = 0.02 } }, { "The Racing Front", { cd = 0.03, speed = 0.03 } } } },
	},
	emberwright = {
		{ "Forge", "attack", "Blaze" },
		{ "Ash", "defence", "Cinder", { { "Banked Coals", { tough = 0.02 } }, { "Kiln Skin", { health = 0.04 } }, { "Smoke Screen", { guard = 0.05, guardTime = 0.04 } }, { "Warm Hearth", { heal = 0.05 } }, { "The Ashen Mantle", { tough = 0.03, health = 0.06 } } } },
		{ "Draft", "movement", "Flue", { { "Open Flue", { regen = 0.05 } }, { "Dry Tinder", { cost = 0.02 } }, { "Quick Spark", { cdSlot = { Q = 0.04 }, cd = 0.01 } }, { "Deep Coalbed", { mana = 0.05 } }, { "The Roaring Draft", { cd = 0.03, regen = 0.06 } } } },
	},
	gravecaller = {
		{ "Lantern", "attack", "Flame" },
		{ "Barrow", "defence", "Mound", { { "Packed Earth", { tough = 0.02 } }, { "Coffin Wood", { health = 0.04 } }, { "Borrowed Bones", { guard = 0.05 } }, { "Slow Pulse", { toughLow = 0.06, health = 0.02 } }, { "The Shut Lid", { tough = 0.03, guard = 0.06 } } } },
		{ "Procession", "movement", "Trail", { { "Light Tread", { speed = 0.02 } }, { "Borrowed Breath", { regen = 0.05 } }, { "Quick Digging", { cdSlot = { E = 0.05 }, speed = 0.01 } }, { "Small Candle", { cost = 0.02 } }, { "The Long Procession", { cd = 0.03, speed = 0.03 } } } },
	},
	phantom = {
		{ "Vanish", "movement", "Slip" },
		{ "Knife", "attack", "Point", { { "Thin Blade", { dmgKind = { strike = 0.04 } } }, { "Back Turned", { crit = 0.03 } }, { "Marked Throat", { dmgSlot = { R = 0.06 } } }, { "Dark Edge", { dmgElement = { void = 0.05 } } }, { "The Quiet Ending", { crit = 0.04, dmgKind = { strike = 0.06 } } } } },
		{ "Shade", "defence", "Mist", { { "Not Quite There", { tough = 0.02 } }, { "Slip Away", { guardTime = 0.05 } }, { "Borrowed Dark", { toughLow = 0.08 } }, { "Thin Shadow", { health = 0.03 } }, { "The Empty Cloak", { tough = 0.04, guard = 0.05 } } } },
	},
	venom_dancer = {
		{ "Venom", "attack", "Bite" },
		{ "Antidote", "defence", "Remedy", { { "Bitter Root", { tough = 0.02 } }, { "Thick Blood", { health = 0.04 } }, { "Slow Poison", { toughLow = 0.06, heal = 0.04 } }, { "Old Scars", { guard = 0.04 } }, { "The Immune", { tough = 0.04, health = 0.05 } } } },
		{ "Dance", "movement", "Sway", { { "First Step", { speed = 0.02 } }, { "Turning Heel", { cdSlot = { E = 0.04 } } }, { "Whirl", { cdKind = { dash = 0.05 }, speed = 0.01 } }, { "Light Breath", { cost = 0.03 } }, { "The Endless Reel", { speed = 0.03, cd = 0.025 } } } },
	},
	rimeblade = {
		{ "Rime", "attack", "Icicle" },
		{ "Ice Skin", "defence", "Glaze", { { "Hoarfrost", { tough = 0.02 } }, { "Cold Blood", { health = 0.04 } }, { "Frozen Nerve", { toughLow = 0.08 } }, { "Snow Mantle", { guard = 0.04 } }, { "The Glacier Heart", { tough = 0.03, health = 0.06 } } } },
		{ "Glide", "movement", "Drift", { { "Black Ice", { speed = 0.02 } }, { "Clean Slide", { cdSlot = { E = 0.04 } } }, { "North Wind", { speed = 0.02, regen = 0.03 } }, { "Still Lake", { cost = 0.03 } }, { "The White Road", { speed = 0.03, cdKind = { dash = 0.06 } } } } },
	},
	sentinel = {
		{ "Stone", "defence", "Bedrock" },
		{ "Quake", "attack", "Tremor", { { "Stone Fist", { attack = 0.04 } }, { "Falling Rock", { dmgKind = { aoe = 0.04 } } }, { "Fault Line", { dmgElement = { earth = 0.06 } } }, { "Heavy Heel", { dmgSlot = { R = 0.05 } } }, { "The Landslide", { dmgKind = { aoe = 0.07 }, dmgElement = { earth = 0.05 } } } } },
		{ "March", "movement", "Tread", { { "Sure Foot", { speed = 0.015 } }, { "Short Halt", { cdSlot = { T = 0.04 } } }, { "Road Legs", { speed = 0.02, cd = 0.01 } }, { "Slow Breath", { regen = 0.05 } }, { "The Walking Wall", { cdKind = { shield = 0.06 }, speed = 0.02 } } } },
	},
	bulwark = {
		{ "Shield", "defence", "Ward" },
		{ "Bash", "attack", "Rim", { { "Shield Edge", { attack = 0.04 } }, { "Bright Rim", { dmgElement = { holy = 0.05 } } }, { "Ringing Blow", { dmgKind = { taunt = 0.06 }, crit = 0.02 } }, { "Driven Boss", { dmgSlot = { Q = 0.05 } } }, { "The Hammered Light", { attack = 0.06, dmgElement = { holy = 0.06 } } } } },
		{ "Rally", "movement", "Banner", { { "Marching Order", { speed = 0.015 } }, { "Ready Arm", { cdSlot = { T = 0.04 } } }, { "Second Rank", { cdKind = { shield = 0.05 }, regen = 0.03 } }, { "Lamp Oil", { mana = 0.05 } }, { "The Raised Standard", { cd = 0.025, regen = 0.06 } } } },
	},
	tidewall = {
		{ "Tide", "defence", "Shoal" },
		{ "Wave", "attack", "Breaker", { { "Cold Spray", { dmgElement = { water = 0.05 } } }, { "Crashing Foam", { dmgKind = { aoe = 0.04 } } }, { "Rogue Wave", { dmgSlot = { R = 0.06 } } }, { "Narrow Jet", { dmgKind = { beam = 0.04 } } }, { "The Tall Wave", { dmgElement = { water = 0.07 }, dmgKind = { aoe = 0.05 } } } } },
		{ "Current", "movement", "Eddy", { { "Slack Water", { cost = 0.03 } }, { "Swift Channel", { speed = 0.015 } }, { "Spring Tide", { regen = 0.06, mana = 0.03 } }, { "Smooth Stone", { cdSlot = { T = 0.04 } } }, { "The Long Current", { cd = 0.025, regen = 0.05 } } } },
	},
	marksman = {
		{ "Aim", "attack", "Mark" },
		{ "Cover", "defence", "Blind", { { "Low Profile", { tough = 0.02 } }, { "Field Dressing", { heal = 0.05 } }, { "Chosen Ground", { toughLow = 0.06, guard = 0.03 } }, { "Lean Pack", { health = 0.04 } }, { "The Hidden Perch", { tough = 0.04, health = 0.04 } } } },
		{ "Reload", "movement", "Quiver", { { "Loose Wrist", { cdSlot = { Q = 0.03 } } }, { "Full Quiver", { mana = 0.05 } }, { "Smooth Release", { cd = 0.02, cost = 0.02 } }, { "Calm Pulse", { regen = 0.05 } }, { "The Second Arrow", { cdSlot = { Q = 0.05, R = 0.05 } } } } },
	},
	pathfinder = {
		{ "Wind", "movement", "Trail" },
		{ "Arrow", "attack", "Barb", { { "Wind-Fletched", { dmgKind = { projectile = 0.04 } } }, { "Cross Breeze", { dmgElement = { wind = 0.05 } } }, { "Split the Reed", { crit = 0.03, dmgKind = { beam = 0.03 } } }, { "Baited Ground", { dmgKind = { zone = 0.05 } } }, { "The Howling Shaft", { dmgElement = { wind = 0.07 }, dmgKind = { projectile = 0.05 } } } } },
		{ "Camp", "defence", "Shelter", { { "Dry Boots", { health = 0.04 } }, { "Windbreak", { tough = 0.02 } }, { "Trail Rations", { heal = 0.05, health = 0.02 } }, { "Watchfire", { guard = 0.04 } }, { "The Safe Hollow", { toughLow = 0.08, health = 0.05 } } } },
	},
	beastcaller = {
		{ "Pack", "attack", "Howl" },
		{ "Bond", "defence", "Tether", { { "Shared Hide", { tough = 0.02 } }, { "Warm Den", { health = 0.04 } }, { "Guarding Circle", { guard = 0.05, toughLow = 0.04 } }, { "Licked Clean", { heal = 0.05 } }, { "The Unbroken Bond", { health = 0.06, tough = 0.03 } } } },
		{ "Call", "movement", "Whistle", { { "Short Whistle", { cdKind = { construct = 0.05 } } }, { "Long Leash", { mana = 0.05 } }, { "Fresh Tracks", { speed = 0.02, regen = 0.03 } }, { "Easy Rein", { cost = 0.03 } }, { "The Answered Call", { cdKind = { construct = 0.08 }, regen = 0.05 } } } },
	},
	lifebinder = {
		{ "Bloom", "defence", "Petal" },
		{ "Thorn", "attack", "Bramble", { { "Briar Touch", { dmgElement = { life = 0.05 } } }, { "Seed Shot", { dmgKind = { projectile = 0.04 } } }, { "Strangling Vine", { dmgKind = { zone = 0.05 }, curse = 0.04 } }, { "Sharp Leaf", { crit = 0.03 } }, { "The Wild Garden", { dmgElement = { life = 0.08 }, dmgKind = { zone = 0.05 } } } } },
		{ "Spring", "movement", "Brook", { { "Morning Dew", { regen = 0.05 } }, { "Quick Sprout", { cdKind = { heal = 0.04 } } }, { "Running Water", { cd = 0.02, speed = 0.015 } }, { "Rich Soil", { mana = 0.05 } }, { "The Turning Season", { cdKind = { heal = 0.06 }, cost = 0.04 } } } },
	},
	exorcist = {
		{ "Light", "attack", "Flare" },
		{ "Blessing", "defence", "Grace", { { "Warded Robe", { tough = 0.02 } }, { "Kind Word", { heal = 0.04 } }, { "Halo", { guard = 0.05, guardTime = 0.04 } }, { "Candle Flame", { health = 0.04 } }, { "The Kept Vow", { heal = 0.06, tough = 0.03 } } } },
		{ "Vigil", "movement", "Watch", { { "Lit Lamp", { regen = 0.05 } }, { "Short Prayer", { cdSlot = { Q = 0.04 } } }, { "Night Watch", { cd = 0.02, mana = 0.03 } }, { "Plain Bread", { cost = 0.03 } }, { "The Sleepless Eye", { cdKind = { beam = 0.06 }, regen = 0.06 } } } },
	},
	choirwarden = {
		{ "Chorus", "attack", "Verse" },
		{ "Hymn", "defence", "Refrain", { { "Soft Verse", { heal = 0.04 } }, { "Held Note", { guardTime = 0.06 } }, { "Shielding Chord", { guard = 0.05, tough = 0.015 } }, { "Full Lungs", { health = 0.04 } }, { "The Closing Hymn", { heal = 0.07, guard = 0.04 } } } },
		{ "Tempo", "movement", "Beat", { { "Quick Step Tune", { speed = 0.015 } }, { "Counted Bar", { cd = 0.015 } }, { "Rising Scale", { cdSlot = { T = 0.05 }, regen = 0.03 } }, { "Even Breath", { cost = 0.03 } }, { "The Racing Measure", { cd = 0.03, speed = 0.025 } } } },
	},
}
Subclasses.ROLES = { "attack", "defence", "movement" }
-- an upgrade tier on a branch: two stars (the first is the tier's old ring star for that role,
-- the second this), by the branch's role and the tier
Subclasses.RING_ROLE = { attack = 1, defence = 2, movement = 3 }
Subclasses.RING2_EFFECT = {
	attack = { { dmgOwn = 0.05 }, { dmgOwn = 0.07 }, { dmgOwn = 0.1 } },
	defence = { { tough = 0.02 }, { tough = 0.03 }, { tough = 0.04 } },
	movement = { { regen = 0.06, cd = 0.01 }, { regen = 0.08, cd = 0.015 }, { regen = 0.1, cd = 0.02 } },
}
Subclasses.RING_STAR_COST = 2
-- how big a subclass's tree is: its keystone, three branches of five, and three tiers of
-- (two stars a branch and a crown)
Subclasses.TREE_SIZE = 1 + 3 * 5 + 3 * (3 * 2 + 1)

Subclasses.byId = {} :: { [string]: any }
Subclasses.byNode = {} :: { [string]: any }
Subclasses.byClass = {} :: { [string]: { any } }
Subclasses.byMonarch = {} :: { [string]: any }
for i, s in Subclasses.list do
	s.order = i
	Subclasses.byId[s.id] = s
	Subclasses.byNode[s.node] = s
	Subclasses.byClass[s.class] = Subclasses.byClass[s.class] or {}
	table.insert(Subclasses.byClass[s.class], s)
	s.monarch.subclass = s.id
	s.monarch.class = s.class
	Subclasses.byMonarch[s.monarch.id] = s
	-- the three branches: { name, role, noun, stars = { { name, effect } x5 } }
	s.branches = {}
	for k, row in Subclasses.BRANCHES[s.id] or {} do
		table.insert(s.branches, { name = row[1], role = row[2], noun = row[3], stars = if k == 1 then s.branch else row[4] })
	end
	-- the word each tier's stars go by ("Saint's", "Sovereign", "Edge": the ring names' first word)
	s.tierWord = {}
	for t = 1, 3 do
		s.tierWord[t] = string.match(s.rings[t][1], "^(.-)%s+%S+$") or s.rings[t][1]
	end
end

-- a colour as { r, g, b }, for any subclass id (falls back to the class's first)
function Subclasses.colorOf(id: string?, which: string?): { number }
	local s = id and Subclasses.byId[id]
	if not s then
		return { 140, 180, 255 }
	end
	return s.color[which or "core"] or s.color.core
end

-- the names a Hunter of this subclass goes by at each upgrade tier (0: the plain class)
local CLASS_NAME = { fighter = "Fighter", mage = "Mage", assassin = "Assassin", tanker = "Tanker", ranger = "Ranger", healer = "Healer" }
Subclasses.CLASS_NAME = CLASS_NAME
function Subclasses.titleAt(id: string?, tier: number?, class: string?): string
	local s = id and Subclasses.byId[id]
	local t = math.clamp(math.floor(tonumber(tier) or 0), 0, 3)
	if not s then
		return CLASS_NAME[class or ""] or "Hunter"
	end
	if t == 0 then
		return s.name
	elseif t == 1 then
		return s.t1
	elseif t == 2 then
		return s.t2
	end
	return s.monarch.title
end

-- words a canon Monarch is called by: none of ours may use one (tests/ladder_check)
Subclasses.CANON_WORDS = { "shadow", "fang", "beast", "frost", "plague", "iron body", "white flame", "transfiguration", "beginning", "dragon", "destruction", "arise" }

function Subclasses.problems(): { string }
	local out = {}
	local names, monarchs = {}, {}
	local treeNames: { [string]: boolean } = {}
	local per: { [string]: number } = {}
	for _, s in Subclasses.list do
		per[s.class] = (per[s.class] or 0) + 1
		for _, n in { s.name, s.t1, s.t2, s.monarch.title } do
			local low = string.lower(n)
			if names[low] then
				table.insert(out, s.id .. ": the name '" .. n .. "' is used twice")
			end
			names[low] = true
		end
		if monarchs[s.monarch.id] then
			table.insert(out, s.id .. ": repeated Monarch id " .. s.monarch.id)
		end
		monarchs[s.monarch.id] = true
		local title = string.lower(s.monarch.title .. " " .. s.monarch.short)
		for _, w in Subclasses.CANON_WORDS do
			if string.find(title, w, 1, true) then
				table.insert(out, s.id .. ": its Monarch uses a canon word (" .. w .. ")")
			end
		end
		if #s.branch ~= 5 then
			table.insert(out, s.id .. ": a branch has five stars")
		end
		-- three branches of five: one attack, one defence, one movement; no name used twice
		local roles, starNames = {}, {}
		if #(s.branches or {}) ~= 3 then
			table.insert(out, s.id .. ": a subclass has three branches")
		end
		for _, br in s.branches or {} do
			roles[br.role] = (roles[br.role] or 0) + 1
			if type(br.stars) ~= "table" or #br.stars ~= 5 then
				table.insert(out, s.id .. ": the " .. tostring(br.name) .. " branch has five stars")
			end
			for _, st in br.stars or {} do
				local low = string.lower(st[1])
				if starNames[low] or treeNames[low] then
					table.insert(out, s.id .. ": the star name '" .. st[1] .. "' is used twice")
				end
				starNames[low] = true
				treeNames[low] = true
			end
			for t = 1, 3 do
				local low = string.lower(s.tierWord[t] .. " " .. br.noun)
				if starNames[low] or treeNames[low] then
					table.insert(out, s.id .. ": the star name '" .. s.tierWord[t] .. " " .. br.noun .. "' is used twice")
				end
				starNames[low] = true
				treeNames[low] = true
			end
		end
		for t = 1, 3 do
			for _, n in s.rings[t] or {} do
				local low = string.lower(n)
				if starNames[low] or treeNames[low] then
					table.insert(out, s.id .. ": the star name '" .. n .. "' is used twice")
				end
				starNames[low] = true
				treeNames[low] = true
			end
		end
		for _, role in Subclasses.ROLES do
			if roles[role] ~= 1 then
				table.insert(out, s.id .. ": one " .. role .. " branch")
			end
		end
		for k = 1, 3 do
			if not s.rings[k] or #s.rings[k] ~= 4 then
				table.insert(out, s.id .. ": ring " .. k .. " has four stars")
			end
		end
	end
	for _, c in { "fighter", "mage", "assassin", "tanker", "ranger", "healer" } do
		if (per[c] or 0) < 3 then
			table.insert(out, c .. ": three subclasses or more")
		end
	end
	return out
end

return Subclasses
