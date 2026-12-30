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
}
for _, w in S.LIST do
	w.place = S.PLACE
end
S.BUFFS = {
	reededge = { "Tail Wind", "haste" },
	hearthslab = { "Banked Heat", "finisher" },
	pitthorn = { "Down to the Pip", "precision" },
}
S.PIECES = {
	{ "leafsplit", "Leafsplit", "cape", 1, "uncommon", "any", { "agi", "hp" }, "Two long leaves off one stem. In the wind they pull a little, the way she runs.", "foe", "x_leafsplit", S.PLACE },
}
-- (their own colors, as they came)
S.LOOKS = {
	x_leafsplit = { spot = "back", color = { 24, 104, 95 }, paint = { main = "#18685f", leaf = "#7bcd72", dark = "#172738", gold = "#ffa338", white = "#fff2c6" } },
}
S.DROPS = {
	burrowbud = { item = "reededge", chance = 0.012 },
	millseed = { item = "wr_leafsplit", chance = 0.012 },
	kilnclaw = { item = "hearthslab", chance = 0.010 },
	coalskip = { item = "pitthorn", chance = 0.010 },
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
