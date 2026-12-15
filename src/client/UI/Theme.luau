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
--   hunter   BitLeveling: deep navy panels lit from above, mana-blue glow strokes, bold Gotham
--            display type, rounded cards, Hunter rank colors (E grey, D green, C blue, B violet,
--            A orange, S red with gold), and dark "system window" cards instead of paper.
Theme.style = nil :: string?
-- switches a style sets (screens read these rather than the style's name where they can)
--   glow       panels and cards carry a soft accent stroke, brackets become corner ticks
--   darkCards  event cards and the death record are dark panels, not paper
--   sansProse  prose is set in the UI sans, not the serif
Theme.flags = { glow = false, darkCards = false, sansProse = false, system = false }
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
	fighter = { name = "Fighter", color = Color3.fromRGB(232, 142, 70), line = "The front line: cleaves, charges, slams.", stats = "Strength, Vitality" },
	mage = { name = "Mage", color = Color3.fromRGB(120, 170, 255), line = "Mana shaped into magic, from across the street.", stats = "Intelligence, Mana" },
	assassin = { name = "Assassin", color = Color3.fromRGB(170, 90, 220), line = "Speed, venom, one perfect cut.", stats = "Agility, Luck" },
	tanker = { name = "Tanker", color = Color3.fromRGB(150, 160, 176), line = "The wall the raid stands behind.", stats = "Vitality, Mana" },
	ranger = { name = "Ranger", color = Color3.fromRGB(110, 200, 120), line = "Long range, traps, the shot nobody sees.", stats = "Agility, Intelligence, Luck" },
	healer = { name = "Healer", color = Color3.fromRGB(120, 240, 200), line = "The reason the raid comes home.", stats = "Mana, Charisma" },
}
function Theme.classColor(id: string?): Color3
	local c = id and Theme.classes[string.lower(id)]
	return if c then c.color else Theme.colors.accent
end

local function gothamFace(weight: Enum.FontWeight, italic: boolean?): Font
	return Font.new(Font.fromEnum(Enum.Font.Gotham).Family, weight, if italic then Enum.FontStyle.Italic else Enum.FontStyle.Normal)
end

-- (the Hunter look: a holographic status window. Near-black navy glass, electric-blue edges with
-- L-brackets in the corners, crisp sci-fi capitals (Titillium Web), sharp corners, outlined
-- glowing buttons. Rank colours and the class colours stay as they are.)
local function titillium(weight: Enum.FontWeight, italic: boolean?): Font
	return Font.new(Font.fromEnum(Enum.Font.TitilliumWeb).Family, weight, if italic then Enum.FontStyle.Italic else Enum.FontStyle.Normal)
end

local STYLES = {}
STYLES.hunter = {
	colors = {
		shade = { 2, 5, 12 },
		panel = { 7, 13, 27 },
		panelHi = { 15, 27, 52 },
		panelLo = { 4, 8, 18 },
		stroke = { 34, 74, 128 },
		strokeHi = { 86, 172, 255 },
		text = { 236, 244, 255 },
		sub = { 150, 178, 216 },
		faint = { 90, 110, 150 },
		accent = { 62, 168, 255 },
		accentHi = { 156, 216, 255 },
		accentLo = { 16, 52, 110 },
		crimson = { 255, 66, 92 },
		crimsonHi = { 255, 128, 140 },
		crimsonLo = { 84, 14, 30 },
		-- event cards are dark status windows: their "paper" is navy glass, their "ink" is light
		paper = { 9, 17, 34 },
		paperEdge = { 62, 150, 245 },
		paperHi = { 15, 27, 50 },
		ink = { 236, 244, 255 },
		inkSub = { 150, 178, 216 },
		onAccent = { 236, 246, 255 },
		good = { 86, 232, 168 },
		bad = { 255, 90, 104 },
		strange = { 168, 120, 255 },
		money = { 255, 210, 110 },
		coinHeads = { 120, 196, 255 },
		coinTails = { 20, 30, 60 },
	},
	fonts = {
		display = titillium(Enum.FontWeight.Bold),
		displayMed = titillium(Enum.FontWeight.SemiBold),
		title = titillium(Enum.FontWeight.Bold),
		serif = gothamFace(Enum.FontWeight.Regular),
		serifItalic = gothamFace(Enum.FontWeight.Regular, true),
		type = titillium(Enum.FontWeight.Bold),
	},
	sizes = { corner = 3, cornerSmall = 2 },
	flags = { glow = true, darkCards = true, sansProse = true, system = true },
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
	-- how an event card is dressed, by theme (Theme.cardThemes), in the dark
	cardThemes = {
		terminal = { paper = { 12, 26, 26 }, edge = { 60, 170, 130 }, band = { 10, 40, 36 }, accent = { 96, 224, 170 }, word = "Facility record" },
		delve = { paper = { 14, 20, 40 }, edge = { 84, 120, 210 }, band = { 14, 22, 48 }, accent = { 130, 170, 255 }, word = "Inside the Gate" },
		blood = { paper = { 30, 14, 22 }, edge = { 200, 60, 80 }, band = { 60, 12, 24 }, accent = { 255, 96, 110 }, word = "By invitation" },
		library = { paper = { 26, 22, 18 }, edge = { 200, 160, 90 }, band = { 52, 38, 18 }, accent = { 255, 206, 120 }, word = "From the archive" },
		street = { paper = { 22, 22, 30 }, edge = { 170, 140, 110 }, band = { 36, 30, 28 }, accent = { 255, 180, 110 }, word = "On the street" },
		smoke = { paper = { 20, 22, 30 }, edge = { 120, 128, 150 }, band = { 30, 32, 42 }, accent = { 196, 204, 224 }, word = "From before" },
		strange = { paper = { 22, 16, 40 }, edge = { 140, 110, 230 }, band = { 32, 22, 64 }, accent = { 186, 160, 255 }, word = "Unexplained" },
		nest = { paper = { 20, 24, 40 }, edge = { 200, 170, 110 }, band = { 30, 32, 54 }, accent = { 255, 210, 140 }, word = "In good company" },
		lake = { paper = { 12, 26, 34 }, edge = { 70, 170, 190 }, band = { 12, 40, 50 }, accent = { 110, 220, 235 }, word = "By the water" },
		gold = { paper = { 30, 24, 12 }, edge = { 230, 180, 70 }, band = { 60, 44, 12 }, accent = { 255, 214, 110 }, word = "Once in a life" },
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

return Theme
