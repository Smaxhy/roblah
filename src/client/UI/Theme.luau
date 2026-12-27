--[[
	Visual theme: "the file". Ink-black panels with hard edges and brass
	corner brackets, condensed all-caps headings, crimson for danger, brass
	for money and action, teal for the strange. Tweak here and the whole UI follows.
]]

local Theme = {}

Theme.colors = {
	shade = Color3.fromRGB(5, 6, 8),
	panel = Color3.fromRGB(14, 16, 20),
	panelHi = Color3.fromRGB(24, 27, 33),
	panelLo = Color3.fromRGB(9, 10, 13),
	stroke = Color3.fromRGB(46, 50, 58),
	strokeHi = Color3.fromRGB(80, 85, 95),
	text = Color3.fromRGB(236, 232, 225),
	sub = Color3.fromRGB(168, 170, 176),
	faint = Color3.fromRGB(110, 114, 122),
	accent = Color3.fromRGB(207, 163, 73),
	accentHi = Color3.fromRGB(237, 196, 114),
	accentLo = Color3.fromRGB(122, 92, 36),
	crimson = Color3.fromRGB(196, 50, 42),
	crimsonHi = Color3.fromRGB(226, 86, 76),
	crimsonLo = Color3.fromRGB(96, 24, 20),
	paper = Color3.fromRGB(231, 224, 209),
	paperEdge = Color3.fromRGB(186, 174, 150),
	paperHi = Color3.fromRGB(243, 238, 226),
	light = Color3.fromRGB(243, 238, 226), -- light in every look: numbers, rings and words over a picture (paperHi is navy in the Hunter look)
	ink = Color3.fromRGB(28, 26, 23),
	inkSub = Color3.fromRGB(98, 88, 74),
	good = Color3.fromRGB(122, 194, 140),
	bad = Color3.fromRGB(226, 86, 76),
	strange = Color3.fromRGB(96, 186, 178),
	money = Color3.fromRGB(234, 200, 108),
	coinHeads = Color3.fromRGB(232, 190, 96),
	coinTails = Color3.fromRGB(44, 48, 58),
}

-- (v0.13) how an event card is dressed for what it is (pending.theme, or its episode's):
-- the paper it's printed on, its edge, its band, a word for the band, and a motif drawn over it
--   scan   faint lines, like an old screen       depth  a depth gauge down the right edge
--   gild   gold corner brackets                  drip   a red edge along the top
--   grit   warning stripes in the band           haze   a soft fog from the bottom
Theme.cardThemes = {
	terminal = { paper = Color3.fromRGB(214, 226, 214), edge = Color3.fromRGB(70, 150, 104), band = Color3.fromRGB(18, 48, 34), accent = Color3.fromRGB(96, 214, 140), word = "Facility record", motif = "scan" },
	delve = { paper = Color3.fromRGB(206, 210, 218), edge = Color3.fromRGB(84, 102, 138), band = Color3.fromRGB(20, 26, 42), accent = Color3.fromRGB(130, 160, 230), word = "Going down", motif = "depth" },
	blood = { paper = Color3.fromRGB(230, 212, 210), edge = Color3.fromRGB(150, 40, 54), band = Color3.fromRGB(70, 12, 22), accent = Color3.fromRGB(214, 60, 80), word = "By invitation", motif = "drip" },
	library = { paper = Color3.fromRGB(236, 224, 196), edge = Color3.fromRGB(176, 140, 70), band = Color3.fromRGB(64, 44, 22), accent = Color3.fromRGB(226, 186, 100), word = "From the stacks", motif = "gild" },
	street = { paper = Color3.fromRGB(226, 220, 208), edge = Color3.fromRGB(150, 130, 100), band = Color3.fromRGB(42, 36, 30), accent = Color3.fromRGB(230, 170, 90), word = "The Backstreets", motif = "grit" },
	smoke = { paper = Color3.fromRGB(218, 216, 212), edge = Color3.fromRGB(120, 118, 112), band = Color3.fromRGB(46, 46, 46), accent = Color3.fromRGB(190, 186, 176), word = "From before", motif = "haze" },
	strange = { paper = Color3.fromRGB(222, 218, 232), edge = Color3.fromRGB(120, 100, 170), band = Color3.fromRGB(36, 28, 60), accent = Color3.fromRGB(176, 150, 240), word = "Unexplained", motif = "haze" },
	nest = { paper = Color3.fromRGB(240, 236, 228), edge = Color3.fromRGB(196, 170, 110), band = Color3.fromRGB(40, 40, 52), accent = Color3.fromRGB(230, 200, 130), word = "In good company", motif = "gild" },
	lake = { paper = Color3.fromRGB(208, 224, 226), edge = Color3.fromRGB(70, 130, 140), band = Color3.fromRGB(16, 44, 52), accent = Color3.fromRGB(110, 200, 210), word = "Off the Great Lake", motif = "haze" },
	gold = { paper = Color3.fromRGB(240, 228, 196), edge = Color3.fromRGB(206, 160, 60), band = Color3.fromRGB(60, 42, 12), accent = Color3.fromRGB(250, 206, 100), word = "Once in a life", motif = "gild" },
}

local oswald = Font.fromEnum(Enum.Font.Oswald).Family
local merri = Font.fromEnum(Enum.Font.Merriweather).Family
local gotham = Font.fromEnum(Enum.Font.Gotham).Family

Theme.fonts = {
	-- condensed caps for headings, labels and buttons
	display = Font.new(oswald, Enum.FontWeight.Bold),
	displayMed = Font.new(oswald, Enum.FontWeight.Medium),
	-- prose
	title = Font.new(merri, Enum.FontWeight.Bold),
	serif = Font.new(merri, Enum.FontWeight.Regular),
	serifItalic = Font.new(merri, Enum.FontWeight.Regular, Enum.FontStyle.Italic),
	-- small interface text
	ui = Font.new(gotham, Enum.FontWeight.Regular),
	uiMedium = Font.new(gotham, Enum.FontWeight.Medium),
	uiBold = Font.new(gotham, Enum.FontWeight.Bold),
	-- numbers and file stamps
	mono = Font.fromEnum(Enum.Font.RobotoMono),
	type = Font.fromEnum(Enum.Font.SpecialElite),
}

Theme.sizes = {
	columnWidth = 560,
	corner = 3,
	cornerSmall = 2,
	pad = 12,
}

-- ONE SPACING SCALE (the user: "guis also have bad spacings"). Every padding, gap and margin on
-- the life screen, its hub, the DO tab, the tour and the alerts is one of these:
--   xs 4   inside a chip, between an icon and its word
--   s  8   between rows of a list, between chips
--   m  12  the inner padding of every card, sheet and panel
--   l  16  between sections; a panel's margin from the screen's edge
--   xl 24  between big blocks
--   xxl 32 around a lone message
Theme.space = { xs = 4, s = 8, m = 12, l = 16, xl = 24, xxl = 32 }
-- TYPE SIZES (docs/GUI.md): a hero line, a window's title, a card's title, a sentence, a button's or
-- a tab's words, a caption. big, stage and giant are numbers and letters of a staged moment.
-- Nothing on a screen is another size (tests/theme_check).
Theme.type = { small = 12, label = 13, body = 14, head = 17, title = 22, big = 28, hero = 34, stage = 48, giant = 72, letter = 120 }
-- CORNERS: a thin bar or tick, a tag, a row or a button, a panel, a window. (Round: Kit.round)
Theme.radius = { hair = 3, tag = 5, row = 8, panel = 10, window = 12 }
function Theme.snapRadius(r: number): number
	local best, gap = 8, math.huge
	for _, v in Theme.radius do
		local d = math.abs(v - r)
		if d < gap or (d == gap and v < best) then
			best, gap = v, d
		end
	end
	return best
end
-- (how each of them is drawn: hard lines, like the menu's plates. The numbers above say what a thing
-- is; this is the one place that says how round that is)
Theme.sharp = { [3] = 2, [5] = 3, [8] = 4, [10] = 5, [12] = 6 } :: { [number]: number }
function Theme.round(r: number): UDim
	return UDim.new(0, Theme.sharp[Theme.snapRadius(r)] or r)
end
-- FIXED COLOURS, for what a colour means (docs/GUI.md): the same everywhere, safe to read before
-- the look is chosen. red danger or loss, gold won and rare, green gain, blue links and the rare,
-- mana its own light blue (lighter and greener than the button blue, so a bar is never taken for a
-- button), violet the strange, orange effort, teal the city; the rest are the panels'. dim is the same
-- colour as a ground: a band or a plate that has it.
Theme.tint = {
	blood = Color3.fromRGB(224, 76, 82), -- (Health, and the blow you can only get away from)
	red = Color3.fromRGB(244, 110, 112),
	orange = Color3.fromRGB(240, 142, 76),
	gold = Color3.fromRGB(232, 198, 116),
	green = Color3.fromRGB(112, 210, 152),
	teal = Color3.fromRGB(120, 200, 212),
	blue = Color3.fromRGB(120, 170, 255),
	mana = Color3.fromRGB(74, 196, 255),
	violet = Color3.fromRGB(180, 160, 236),
	rose = Color3.fromRGB(232, 150, 186), -- (Charisma, and what you do for fun: a life's pages only)
	white = Color3.fromRGB(255, 255, 255),
	text = Color3.fromRGB(240, 245, 255),
	silver = Color3.fromRGB(200, 216, 240),
	sub = Color3.fromRGB(172, 188, 216),
	faint = Color3.fromRGB(128, 147, 182),
	stroke = Color3.fromRGB(48, 74, 124),
	panelHi = Color3.fromRGB(30, 48, 86),
	panel = Color3.fromRGB(16, 27, 52),
	panelLo = Color3.fromRGB(9, 16, 33),
	shade = Color3.fromRGB(5, 9, 20),
}
Theme.dim = {}
for k, c in Theme.tint do
	Theme.dim[k] = Theme.tint.panel:Lerp(c, 0.24)
end
--[[
	A LITTLE COLOUR IN A LIFE (the owner: "try a little more color variation in the bitlife section too, not
	too much, just a little"). On the life's own pages each stat and each part of a life has one quiet colour
	of its own, on small marks only: an icon, a stat's thin bar, a dot in the report, the word over a group,
	the line under a tab. Panels, buttons and sentences stay as they are; the city and a fight stay blue.
		Theme.part("strength")    a stat, a part of a life ("home", "work", "people"...) or a drawn icon
		                          ("act.house", "stat.agility", "thread.work") -> its colour; nil: silver, as before
]]
local PARTS = {
	orange = "strength grow training you act.dumbbell act.paw act.coffee tab.do slot.chest",
	red = "vitality health body danger grudge trouble act.heal act.hospital act.stetho act.flag misc.skull",
	teal = "agility people friends social act.run act.bike act.map tab.people tab.friends tab.crew tab.city",
	violet = "intelligence school craft past brink self focus act.book act.pen misc.year",
	rose = "charisma hobby act.music act.mic act.gamepad misc.bell",
	green = "luck home family act.house act.leaf",
	gold = "work money goals age act.shop act.stall act.trophy act.medal act.key act.star misc.star tab.work tab.goals tab.story tab.store cur.ahn",
	mana = "willpower",
	blue = "hunter guild story misc.fight act.gate act.shield act.tv tab.you",
}
local PART_OF: { [string]: string } = {}
for tint, ids in PARTS do
	for id in string.gmatch(ids, "%S+") do
		PART_OF[id] = tint
	end
end
function Theme.part(id: any): Color3?
	if id == nil then
		return nil
	end
	local name = tostring(id)
	local tint = PART_OF[name] or PART_OF[string.match(name, "^stat%.(.+)$") or string.match(name, "^thread%.(.+)$") or ""]
	return if tint then (Theme.tint :: any)[tint]:Lerp(Theme.tint.silver, 0.2) else nil
end
-- how rare a thing is: the item's own mark and name, nowhere else
Theme.rarity = {
	common = Theme.tint.sub,
	uncommon = Theme.tint.green,
	rare = Theme.tint.blue,
	epic = Color3.fromRGB(186, 128, 250),
	legendary = Color3.fromRGB(255, 196, 84),
	unreal = Color3.fromRGB(255, 92, 120),
}
-- HOW LONG THINGS TAKE, in seconds: a press, a hover, a panel opening and closing, a bar moving
Theme.motion = { tap = 0.08, quick = 0.14, panel = 0.18, close = 0.12, bar = 0.35, moment = 1.4 }
-- the height of every button in a row (a row's buttons are always the same height)
Theme.buttonH = { small = 36, normal = 44, big = 56, year = 72 }

function Theme.rgb(t): Color3
	if typeof(t) == "Color3" then
		return t
	end
	return Color3.fromRGB(t[1], t[2], t[3])
end

-- A storyline's tone (grim, tragic, strange, hopeful) as a color.
local TONE_COLORS = {
	grim = Color3.fromRGB(214, 84, 70),
	tragic = Color3.fromRGB(150, 110, 220),
	strange = Color3.fromRGB(70, 196, 186),
	hopeful = Color3.fromRGB(232, 196, 104),
}
function Theme.tone(tone: string?): Color3
	return TONE_COLORS[tone or ""] or TONE_COLORS.grim
end

-- text on an accent-colored surface (a primary button, today's box): the kit's dark ink
Theme.colors.onAccent = Theme.colors.ink

-- ── STYLES: a game's whole look, picked by spec.theme.style ──────────────────
-- A style is a palette, a type family, corner radii and a few switches the screens read
-- (Theme.style is its name; nil is the kit's own look, "the file"). It is applied before
-- spec.theme's own colors, so a game can take a style and still change a color or two.
--   hunter   BitLeveling (docs/GUI.md): navy panels, thin light-blue keylines, one accent (blue, for
--            everybody), Hunter rank colors on rank badges, dark event cards.
Theme.style = nil :: string?
-- switches a style sets (screens read these rather than the style's name where they can)
--   glow       panels and cards carry a soft accent stroke, brackets become corner ticks
--   darkCards  event cards and the death record are dark panels, not paper
--   sansProse  prose is set in the UI sans, not the serif
--   graphite   the Hunter look: keylined plain panels, no brackets, solid accent buttons
Theme.flags = { glow = false, darkCards = false, sansProse = false, system = false, graphite = false }
-- the kit's own words for its metaphors; a style can say them its own way (Theme.word)
Theme.words = {}
function Theme.word(key: string, fallback: string): string
	local w = Theme.words[key]
	return if type(w) == "string" then w else fallback
end

-- Hunter ranks, E (1) to S (6): their colors, and the second color an S-rank badge is trimmed in
Theme.rankLetters = { "E", "D", "C", "B", "A", "S" }
Theme.rankColors = {
	Color3.fromRGB(168, 174, 190), -- E grey
	Color3.fromRGB(96, 214, 136), -- D green
	Color3.fromRGB(92, 164, 255), -- C blue
	Color3.fromRGB(172, 116, 255), -- B violet
	Color3.fromRGB(255, 152, 64), -- A orange
	Color3.fromRGB(255, 72, 84), -- S red
}
Theme.rankTrim = Color3.fromRGB(255, 206, 110) -- S gold
-- a rank as 1-6 from a number, a letter ("C"), a word ("C-rank") or a form id ("hunter_c")
function Theme.rankIndex(r: any): number?
	if type(r) == "number" then
		local n = math.floor(r)
		return if n >= 1 and n <= 6 then n else nil
	end
	if type(r) ~= "string" then
		return nil
	end
	local letter = string.match(r, "^hunter_(%a)$") or string.match(r, "^(%a)%-[Rr]ank") or string.match(r, "^(%a)$")
	if not letter then
		return nil
	end
	return table.find(Theme.rankLetters, string.upper(letter))
end
function Theme.rankColor(r: any): Color3
	local i = Theme.rankIndex(r)
	return if i then Theme.rankColors[i] else Theme.colors.sub
end

-- Hunter classes (canon's six): a color and a short line each, for badges and cards
Theme.classes = {
	fighter = { name = "Fighter", color = Color3.fromRGB(240, 142, 76), line = "The front line: cleaves, charges, slams.", stats = "Strength, Vitality" },
	mage = { name = "Mage", color = Color3.fromRGB(120, 170, 255), line = "Mana shaped into magic, from across the street.", stats = "Intelligence, Mana" },
	assassin = { name = "Assassin", color = Color3.fromRGB(182, 112, 236), line = "Speed, venom, one perfect cut.", stats = "Agility, Luck" },
	tanker = { name = "Tanker", color = Color3.fromRGB(222, 180, 92), line = "The wall the raid stands behind.", stats = "Vitality, Mana" },
	ranger = { name = "Ranger", color = Color3.fromRGB(134, 206, 104), line = "Long range, traps, the shot nobody sees.", stats = "Agility, Intelligence, Luck" },
	healer = { name = "Healer", color = Color3.fromRGB(104, 224, 192), line = "The reason the raid comes home.", stats = "Mana, Charisma" },
}
function Theme.classColor(id: string?): Color3
	local c = id and Theme.classes[string.lower(id)]
	return if c then c.color else Theme.colors.accent
end

-- THE ACCENT IS BLUE, for everybody and on every screen (the owner: "make the main gui color blue").
-- Your class's colour stays on what is about your class: its badge, its page in the skill tree, its
-- name (Theme.classColor). Theme.setClass(id) only says whose life is on the screen.
Theme.classId = nil :: string?
local accentListeners: { (any, any) -> () } = {}
function Theme.onAccent(fn: (any, any) -> ())
	table.insert(accentListeners, fn)
end
function Theme.setClass(id: string?)
	if not Theme.flags.graphite then
		return
	end
	local key = if id and Theme.classes[string.lower(id)] then string.lower(id) else nil
	if key == Theme.classId then
		return
	end
	Theme.classId = key
	local C = Theme.colors
	local now = { accent = C.accent, accentHi = C.accentHi, accentLo = C.accentLo }
	for _, fn in accentListeners do
		task.spawn(fn, now, now)
	end
end

local function gothamFace(weight: Enum.FontWeight, italic: boolean?): Font
	return Font.new(Font.fromEnum(Enum.Font.Gotham).Family, weight, if italic then Enum.FontStyle.Italic else Enum.FontStyle.Normal)
end

-- (the Hunter look, docs/GUI.md: navy, light-blue keylines, crisp Titillium Web for names,
-- numbers and buttons, Gotham for sentences)
local function titillium(weight: Enum.FontWeight, italic: boolean?): Font
	return Font.new(Font.fromEnum(Enum.Font.TitilliumWeb).Family, weight, if italic then Enum.FontStyle.Italic else Enum.FontStyle.Normal)
end

local STYLES = {}
STYLES.hunter = {
	-- (docs/GUI.md) navy and light blue; the one accent is blue
	colors = {
		shade = { 5, 9, 20 },
		panel = { 16, 27, 52 },
		panelHi = { 30, 48, 86 },
		panelLo = { 9, 16, 33 },
		stroke = { 48, 74, 124 },
		strokeHi = { 128, 176, 255 },
		text = { 240, 245, 255 },
		sub = { 172, 188, 216 },
		faint = { 128, 147, 182 },
		accent = { 50, 123, 248 },
		accentHi = { 190, 216, 255 },
		accentLo = { 28, 58, 116 },
		crimson = { 224, 76, 82 },
		crimsonHi = { 246, 128, 128 },
		crimsonLo = { 70, 28, 44 },
		-- event cards are dark: their "paper" is navy, their "ink" is light
		paper = { 16, 27, 52 },
		paperEdge = { 70, 104, 168 },
		paperHi = { 30, 48, 86 },
		light = { 240, 245, 255 },
		ink = { 240, 245, 255 },
		inkSub = { 172, 188, 216 },
		onAccent = { 255, 255, 255 },
		good = { 112, 210, 152 },
		bad = { 244, 110, 112 },
		strange = { 180, 160, 236 },
		money = { 232, 198, 116 },
		coinHeads = { 190, 216, 255 },
		coinTails = { 30, 48, 86 },
	},
	fonts = {
		display = titillium(Enum.FontWeight.Bold),
		displayMed = titillium(Enum.FontWeight.SemiBold),
		title = titillium(Enum.FontWeight.Bold),
		serif = gothamFace(Enum.FontWeight.Regular),
		serifItalic = gothamFace(Enum.FontWeight.Regular),
		type = titillium(Enum.FontWeight.Bold),
		mono = titillium(Enum.FontWeight.SemiBold),
	},
	sizes = { corner = 8, cornerSmall = 5 },
	flags = { darkCards = true, sansProse = true, graphite = true },
	words = {
		file = "Hunter Record",
		fileShort = "Record",
		fileNo = "Record",
		newFile = "A new life",
		closeFile = "Record closed",
		release = "File the record",
		-- the kit's words in the Hunter world's voice: friends who play together are a team
		-- (the party is the NPCs who fight beside you), expeditions are raids
		crew = "team",
		Crew = "Team",
		captain = "leader",
		Captain = "Leader",
		expedition = "raid",
		Expedition = "Raid",
		guide = "Guide",
		archive = "Association Archive",
	},
	-- how an event card is dressed, by theme (Theme.cardThemes): the same navy, one tint each
	cardThemes = {
		terminal = { paper = { 16, 27, 52 }, edge = { 54, 108, 99 }, band = { 26, 49, 65 }, accent = { 96, 196, 150 }, word = "Facility record" },
		delve = { paper = { 16, 27, 52 }, edge = { 72, 93, 135 }, band = { 31, 45, 74 }, accent = { 132, 164, 224 }, word = "Inside the Gate" },
		blood = { paper = { 16, 27, 52 }, edge = { 120, 60, 77 }, band = { 44, 36, 59 }, accent = { 232, 96, 104 }, word = "By invitation" },
		library = { paper = { 16, 27, 52 }, edge = { 117, 104, 85 }, band = { 43, 48, 61 }, accent = { 226, 188, 120 }, word = "From the archive" },
		street = { paper = { 16, 27, 52 }, edge = { 116, 96, 81 }, band = { 43, 46, 60 }, accent = { 224, 170, 112 }, word = "On the street" },
		smoke = { paper = { 16, 27, 52 }, edge = { 97, 105, 124 }, band = { 38, 48, 72 }, accent = { 184, 190, 202 }, word = "From before" },
		strange = { paper = { 16, 27, 52 }, edge = { 95, 91, 140 }, band = { 37, 44, 76 }, accent = { 180, 160, 236 }, word = "Unexplained" },
		nest = { paper = { 16, 27, 52 }, edge = { 117, 106, 92 }, band = { 43, 48, 63 }, accent = { 226, 192, 136 }, word = "In good company" },
		lake = { paper = { 16, 27, 52 }, edge = { 66, 110, 129 }, band = { 30, 49, 73 }, accent = { 120, 200, 212 }, word = "By the water" },
		gold = { paper = { 16, 27, 52 }, edge = { 122, 110, 81 }, band = { 45, 49, 60 }, accent = { 236, 200, 112 }, word = "Once in a life" },
	},
}

-- (blueprint) a game's own colors (spec.theme, sent with hello): any key of Theme.colors as
-- { r, g, b }. `accent` alone also sets accentHi and accentLo (lighter and darker), and
-- `crimson` its Hi and Lo, unless those are given too. `style` picks a whole look first (STYLES
-- above). Called once, before the screens are built; everything drawn after uses the new colors.
-- (Everything here changes the tables in place: modules that keep `local C = Theme.colors`
-- see the new values.)
local function rgb(t: any): Color3?
	if type(t) == "table" and type(t[1]) == "number" and type(t[2]) == "number" and type(t[3]) == "number" then
		return Color3.fromRGB(t[1], t[2], t[3])
	end
	return nil
end
local function applyStyle(name: string)
	local s = STYLES[name]
	if not s then
		return
	end
	Theme.style = name
	for key, value in s.colors do
		local col = rgb(value)
		if col then
			Theme.colors[key] = col
		end
	end
	for key, face in s.fonts do
		Theme.fonts[key] = face
	end
	for key, v in s.sizes do
		Theme.sizes[key] = v
	end
	for key, v in s.flags do
		Theme.flags[key] = v
	end
	for key, v in s.words do
		Theme.words[key] = v
	end
	for id, ct in s.cardThemes or {} do
		local base = Theme.cardThemes[id] or {}
		Theme.cardThemes[id] = {
			paper = rgb(ct.paper) or base.paper,
			edge = rgb(ct.edge) or base.edge,
			band = rgb(ct.band) or base.band,
			accent = rgb(ct.accent) or base.accent,
			word = ct.word or base.word,
			motif = base.motif,
		}
	end
end
-- (BitLeveling's look is on from the very first picture: the loading screen and the title are up
-- before the server has said which game this is, and used to be drawn in the kit's brass)
do
	local ok, pack = pcall(function()
		local shared = game:GetService("ReplicatedStorage"):FindFirstChild("LifeSim")
		local config = shared and shared:FindFirstChild("Config")
		return if config then (require(config) :: any).pack else "BitLeveling"
	end)
	if not ok or pack == "BitLeveling" then
		applyStyle("hunter")
	end
end
function Theme.isHunter(): boolean
	return Theme.style == "hunter"
end
function Theme.apply(theme: any)
	if type(theme) ~= "table" then
		return
	end
	if type(theme.style) == "string" then
		applyStyle(theme.style)
	end
	local c = Theme.colors
	for key, value in theme do
		local col = rgb(value)
		if col and c[key] ~= nil then
			c[key] = col
		end
	end
	local accent = rgb(theme.accent)
	if accent then
		c.accentHi = rgb(theme.accentHi) or accent:Lerp(Color3.new(1, 1, 1), 0.28)
		c.accentLo = rgb(theme.accentLo) or accent:Lerp(Color3.new(0, 0, 0), 0.45)
		c.coinHeads = rgb(theme.coinHeads) or accent:Lerp(Color3.new(1, 1, 1), 0.12)
	end
	local crimson = rgb(theme.crimson)
	if crimson then
		c.crimsonHi = rgb(theme.crimsonHi) or crimson:Lerp(Color3.new(1, 1, 1), 0.25)
		c.crimsonLo = rgb(theme.crimsonLo) or crimson:Lerp(Color3.new(0, 0, 0), 0.5)
	end
	local panel = rgb(theme.panel)
	if panel then
		c.panelHi = rgb(theme.panelHi) or panel:Lerp(Color3.new(1, 1, 1), 0.06)
		c.panelLo = rgb(theme.panelLo) or panel:Lerp(Color3.new(0, 0, 0), 0.3)
	end
	Theme.applied = theme
end

--[[
	THE LIGHT OF A LIFE: the one colour the life screen takes besides your class's. Where you live
	gives most of it, how old you are and the season of the year the rest, so a childhood in Mapo
	and an old age in Gangnam don't look the same. Only for washes and small marks, never for words
	that mean something.
]]
local PLACE_LIGHT = { "blue", "teal", "orange", "violet", "green", "gold" }
local SEASON_LIGHT = { "green", "gold", "orange", "silver" }
function Theme.lifeLight(age: number?, year: number?, place: string?): Color3
	local n = 0
	for i = 1, #(place or "") do
		n += string.byte(place :: string, i) * i
	end
	local home = Theme.tint[PLACE_LIGHT[n % #PLACE_LIGHT + 1]]
	local a = age or 20
	local years = if a < 12 then Theme.tint.gold elseif a < 20 then Theme.tint.teal elseif a < 60 then home else Theme.tint.silver
	local season = Theme.tint[SEASON_LIGHT[math.floor(year or 0) % #SEASON_LIGHT + 1]]
	return home:Lerp(years, 0.45):Lerp(season, 0.2)
end

return Theme
