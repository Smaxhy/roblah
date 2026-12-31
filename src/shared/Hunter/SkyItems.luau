--[[
	WHAT YOU BRING HOME FROM THE SHATTERED SKY (BitLeveling, ORIGINAL items, from the owner's own art pack): weapons and
	worn things, each carried by one of the beasts out there; a few of them are given in its story too (Hunter/SkyRules).
	Data only: Hunter/WeaponsGate and Hunter/WearablesGate take the rows in among their own, so a card, a stat line, the
	Forge and a save know them. Their models came finished: tools/blender/sky_items.py.

		LIST, BUFFS, PIECES, LOOKS, DROPS    as Hunter/CarnivalItems has them
		beside(Carnival) -> { DROPS, roll }  both lands' drops in one (server/HunterLive/CarnivalLoot)
]]
local function rgb(r: number, g: number, b: number): { number }
	return { r, g, b }
end
local S = {}
S.PLACE = { "shattered" }

S.LIST = {
	{ id = "reededge", name = "Reed Edge", family = "sword", grade = 1, element = "wind", kit = "reededge", foe = "burrowbud", where = "Downnest, where a Burrowbud digs one up now and then",
		c = { rgb(254, 242, 198), rgb(22, 38, 56), rgb(254, 163, 56), rgb(123, 205, 114) }, p = {}, desc = "It grew by the water when there was water. It still bends with the wind." },
	{ id = "hearthslab", name = "Hearth Slab", family = "greatsword", grade = 2, element = "fire", kit = "hearthslab", foe = "kilnclaw", where = "Clinker Rise, where a Kilnclaw keeps it warm",
		c = { rgb(97, 49, 69), rgb(34, 27, 49), rgb(254, 165, 59), rgb(231, 84, 53) }, p = {}, desc = "The front stone of an old stove. The crack in it glows when you mean it." },
	{ id = "pitthorn", name = "Pip Thorn", family = "daggers", grade = 2, element = "none", kit = "pitthorn", foe = "coalskip", where = "Clinker Rise, where a Coalskip carries a pair",
		c = { rgb(254, 230, 185), rgb(38, 23, 55), rgb(248, 151, 69), rgb(214, 73, 129) }, p = {}, desc = "Two thorns off a fruit nobody has seen yet. It grows further up." },
	{ id = "reeflance", name = "Sluice Fork", family = "spear", grade = 3, element = "frost", kit = "reeflance", foe = "coilfin", where = "Glasswater Reach, where a Coilfin stirs its pool with it",
		c = { rgb(210, 254, 250), rgb(23, 34, 70), rgb(254, 129, 131), rgb(31, 191, 201) }, p = {}, desc = "They opened the water gates with it. It still knows which way water wants to go." },
	{ id = "portguard", name = "Port Guard", family = "shield", grade = 3, element = "frost", kit = "portguard", foe = "prismray", where = "Glasswater Reach, under a Prismray or in the shell of Breakwater",
		c = { rgb(54, 86, 163), rgb(23, 34, 70), rgb(254, 129, 131), rgb(31, 191, 201) }, p = {}, desc = "It hung over the harbor door. Waves broke on it for a hundred years." },
	{ id = "mendbloom", name = "Mending Bloom", family = "scepter", grade = 4, element = "holy", kit = "mendbloom", foe = "nightpome", where = "Vesper Groves, where a Nightpome sleeps on it",
		c = { rgb(254, 230, 185), rgb(38, 23, 55), rgb(248, 151, 69), rgb(184, 254, 159) }, p = {}, desc = "Picked in the evening, and it never closed. It opens a little more when you help somebody." },
	{ id = "crosswind", name = "Crosswind Fan", family = "recurve", grade = 5, element = "wind", kit = "crosswind", foe = "sleetback", where = "Rimewake, off a Sleetback, or from the still side of a fir where Snowquill sews",
		c = { rgb(39, 97, 154), rgb(21, 36, 68), rgb(229, 172, 87), rgb(118, 215, 238) }, p = {}, desc = "Six feathers, and each one knows where the wind will be. You only have to pull." },
	{ id = "dayaxis", name = "Axis of Noon", family = "staff", grade = 6, element = "holy", kit = "dayaxis", foe = "sunvice", where = "the Noon Works, from a Sunvice that weighs the light",
		c = { rgb(241, 182, 75), rgb(24, 34, 58), rgb(255, 241, 202), rgb(207, 64, 80) }, p = {}, desc = "A small sun on a stick, with a wheel round it so it can't roll away. It is always noon in there." },
}
for _, w in S.LIST do
	w.place = S.PLACE
end
S.BUFFS = {
	reededge = { "Tail Wind", "haste" },
	hearthslab = { "Banked Heat", "finisher" },
	pitthorn = { "Down to the Pip", "precision" },
	reeflance = { "Open the Gate", "finisher" },
	portguard = { "Harbor Wall", "ward" },
	mendbloom = { "Evening Bloom", "lifesteal" },
	crosswind = { "Side Wind", "haste" },
	dayaxis = { "High Noon", "finisher" },
}
S.PIECES = {
	{ "leafsplit", "Leafsplit", "cape", 1, "uncommon", "any", { "agi", "hp" }, "Two long leaves off one stem. In the wind they pull a little, the way she runs.", "foe", "x_leafsplit", S.PLACE },
	{ "raindebt", "One Drop Owed", "neck", 3, "rare", "any", { "mana", "hp" }, "The last drop of the old sea, set in coral. Somebody will want it back one day.", "foe", "x_raindebt", S.PLACE },
	{ "windrack", "Pocket Mill", "back", 4, "epic", "any", { "agi", "regen" }, "A small mill for a big wind. It turns when you run.", "foe", "x_windrack", S.PLACE },
	{ "highsail", "High Sail Helm", "head", 5, "epic", "any", { "hp", "agi" }, "The old sail makers wore it on the top mast. The wings are not for flying. They are for hats that would like to.", "foe", "x_highsail", S.PLACE },
}
-- (their own colors, as they came)
S.LOOKS = {
	x_leafsplit = { spot = "back", color = { 24, 104, 95 }, paint = { main = "#18685f", leaf = "#7bcd72", dark = "#172738", gold = "#ffa338", white = "#fff2c6" } },
	x_raindebt = { spot = "neck", color = { 31, 191, 201 }, paint = { main = "#1fbfc9", ring = "#3656a3", band = "#fe8183", white = "#d2fefa", glow = "#fee69d" } },
	x_windrack = { spot = "back", color = { 241, 182, 75 }, paint = { main = "#f1b64b", red = "#cf4050", white = "#fef1ca", dusk = "#533e70", dark = "#17213a", glow = "#75fefe" } },
	x_highsail = { spot = "head", cap = "lid", color = { 118, 215, 238 }, paint = { main = "#76d7ee", deep = "#27619a", gold = "#e5ac57", white = "#ecffff" } },
}
S.DROPS = {
	burrowbud = { item = "reededge", chance = 0.012 },
	millseed = { item = "wr_leafsplit", chance = 0.012 },
	kilnclaw = { item = "hearthslab", chance = 0.010 },
	coalskip = { item = "pitthorn", chance = 0.010 },
	prismray = { item = "portguard", chance = 0.009 },
	coilfin = { item = "reeflance", chance = 0.009 },
	nightpome = { item = "mendbloom", chance = 0.008 },
	sicklestem = { item = "wr_windrack", chance = 0.008 },
	sleetback = { item = "crosswind", chance = 0.007 },
	chimeveil = { item = "wr_highsail", chance = 0.007 },
	sunvice = { item = "dayaxis", chance = 0.006 },
}
function S.beside(C: any): any
	local all = table.clone(C.DROPS)
	for kind, d in S.DROPS do
		all[kind] = d
	end
	return {
		DROPS = all,
		roll = function(kind: any, roll: () -> number, elite: boolean?): string?
			local d = type(kind) == "string" and all[kind]
			return if d and roll() < d.chance * (if elite then C.BIG else 1) then d.item else nil
		end,
	}
end

return S
