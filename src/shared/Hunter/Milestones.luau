--[[
	WHAT A HUNTER LEVEL BRINGS (BitLeveling). Every level gives a star point and, to 100, a build
	point (Hunter/Progression, Hunter/Attributes). This is the rest of it: something real every few
	levels, so there is always a next thing close by and no long empty stretch. Every 5 levels to
	300; past that a level is five Gates' work or more, so every one of them brings something.

		PERKS    a change in how a fight goes, for good: { level, id, name, line }
		GIFTS    between them: mana crystals for the Forge, shards, and a core now and then
		GEAR     something to hold or wear: on the first levels that open nothing else, and all the way
		         through C and B (a set of trinkets, then your own class's set, piece by piece)
		UNLOCKS  what other files open at a level, so the road shows all of it in one place

		M.has(level, id) -> boolean       does this level hold a perk?
		M.gift(level) -> { crystals, shards, core }? 
		M.at(level) -> { text }           everything a level brings
		M.next(level) -> { level, text }  the next thing on the road (nil at the top)
		M.road(level, n) -> { ... }       the next n

	The server gives them (server/HunterLive/Progress.grant); the client shows M.next.
]]
local M = {}

M.PERKS = {
	{ level = 10, id = "keep_focus", name = "Steady Hands", line = "Focus lasts half as long again." },
	{ level = 20, id = "dodge_focus", name = "Read the Blow", line = "A perfect dodge gives a point of Focus." },
	{ level = 30, id = "potion", name = "Field Pack", line = "One more potion in every Gate." },
	{ level = 40, id = "opening", name = "First Strike", line = "The first hit on an unhurt foe does 15% more." },
	{ level = 50, id = "mana", name = "Deep Breath", line = "A tenth more MP." },
	{ level = 60, id = "full_focus", name = "Full Focus", line = "You can hold a fifth point of Focus." },
	{ level = 75, id = "combos", name = "Reader of Fights", line = "Every combo does a little more." },
	{ level = 90, id = "respec", name = "Clean Slate", line = "Taking your build points back is free." },
	{ level = 100, id = "body", name = "Veteran's Body", line = "A twentieth more Health." },
	{ level = 150, id = "guard", name = "Iron Habit", line = "A raised guard lets a fifth less through." },
	{ level = 200, id = "dodge", name = "Third Step", line = "One more dodge." },
	{ level = 300, id = "encore", name = "Encore", line = "Combos bring moves back sooner from mastery V." },
	{ level = 400, id = "potion2", name = "Raid Pack", line = "Another potion in every Gate." },
	{ level = 500, id = "last_light", name = "Last Light", line = "Once a Gate, a blow that would end you leaves you standing." },
	{ level = 750, id = "body2", name = "Old Bones", line = "Another twentieth more Health." },
	{ level = 1000, id = "thousand", name = "The Thousandth Level", line = "There is no further. Focus never fades." },
}
M.UNLOCKS = {
	{ level = 3, text = "Your Move slot (E) opens." },
	{ level = 5, text = "Your Power slot (R) opens." },
	{ level = 8, text = "Your Guard slot (T) opens, and B-tier moves." },
	{ level = 12, text = "Your Ultimate (G) opens. With a license you can choose a subclass." },
	{ level = 15, text = "A power to keep for life: pick one of three." },
	{ level = 16, text = "S-tier moves open, for those whose rank allows them." },
	{ level = 20, text = "A beast of your own to ride in the city: press V, or MOUNT on a phone. (A Mage flies instead, from Level 250.)" },
	{ level = 25, text = "A second power to keep for life." },
	{ level = 35, text = "A third power to keep for life." },
	{ level = 45, text = "The last power to keep for life." },
	{ level = 100, text = "The S+ trial can open for you (B-rank and up)." },
	{ level = 250, text = "A Mage can fly over the city; every other class gets its great beast. The SS+ trial can open for you." },
	{ level = 450, text = "The SSS+ trial can open for you: a Monarch's." },
}
-- THE FIRST TEN LEVELS: the ones no slot opens on bring something to hold or wear, so each of them
-- can be seen or used. star: the weapon in hand gets its second star, free. wear: a piece that goes
-- on by itself (Hunter/Wearables): a cape, then the recruit's set, whole at level 9. Once an
-- account, on the life that reached it.
M.GEAR = {
	[2] = { star = 2, text = "Your weapon gets its second star, free." },
	[4] = { wear = "wr_rookie_rain_cape", text = "Rookie's Rain Cape: it's on your back now." },
	[6] = { wear = "wr_recruit_s_utility_belt", text = "Recruit's Utility Belt: more Health. First of a set of three." },
	[7] = { wear = "wr_recruit_s_wristband", text = "Recruit's Wristband: two of the set, so its first bonus is on." },
	[9] = { wear = "wr_recruit_s_steel_band", text = "Recruit's Steel Band: the set is whole. Blows hurt you less." },
	-- THE MIDDLE OF THE ROAD (18 to 55: a C-rank's Gates and a B-rank's first): a set for luck and coin,
	-- then four pieces of the class's own (class = which of them; M.CLASS_SET), then the weapon's last star
	[18] = { wear = "wr_lantern_paper_earring", text = "Lantern-Paper Earring: luck. First of a set of three." },
	[23] = { wear = "wr_lucky_cat_pendant", text = "Lucky Cat Pendant: two of the set, so its first bonus is on." },
	[27] = { wear = "wr_stallkeeper_s_jade_ring", text = "Stallkeeper's Jade Ring: the set is whole. Every Gate pays you more." },
	[32] = { class = 1, text = "The first piece of your class's own set." },
	[37] = { class = 2, text = "Your class's set: two pieces, so its first bonus is on." },
	[42] = { class = 3, text = "Your class's set: three pieces. It starts to change how you fight." },
	[47] = { class = 4, text = "Your class's set: the fourth piece." },
	[55] = { star = 3, text = "Your weapon gets its third star, free." },
}
M.CLASS_SET = {
	fighter = { "wr_ironbound_vambraces", "wr_ironbound_brow_guard", "wr_ironbound_gauntlets", "wr_ironbound_war_belt" },
	mage = { "wr_starlit_circlet", "wr_starlit_signet", "wr_starlit_chart_pendant", "wr_starlit_stole" },
	assassin = { "wr_nightveil_wraps", "wr_nightveil_mask", "wr_nightveil_sash", "wr_nightveil_ring" },
	tanker = { "wr_bastion_shield_bracers", "wr_bastion_oath_gorget", "wr_bastion_grips", "wr_bastion_cloak" },
	ranger = { "wr_wildwind_feathered_band", "wr_wildwind_quiver_belt", "wr_wildwind_cloak", "wr_wildwind_whistle_earring" },
	healer = { "wr_dawnmender_pendant", "wr_dawnmender_bands", "wr_dawnmender_earring", "wr_dawnmender_ring" },
}
-- what a level puts on a Hunter of this class: a wearable's id, or nil (a star, or nothing)
function M.wearFor(gear: any, class: string?): string?
	if not gear then
		return nil
	end
	return gear.wear or (gear.class and (M.CLASS_SET[class or ""] or M.CLASS_SET.fighter)[gear.class]) or nil
end
local perkAt, perkById = {}, {}
for _, p in M.PERKS do
	perkAt[p.level] = p
	perkById[p.id] = p
end
M.byId = perkById

function M.has(level: number?, id: string): boolean
	local p = perkById[id]
	return p ~= nil and (tonumber(level) or 0) >= p.level
end
-- the levels that bring a gift: every 5 to 300, then every one (a level costs 5 S-rank Gates at 300)
function M.gift(level: number): any?
	if level < 5 or level > 1000 or (level <= 300 and level % 5 ~= 0) then
		return nil
	end
	if level % 5 ~= 0 then
		return { crystals = 10 + level // 50, shards = 2, core = false }
	end
	return {
		crystals = if level <= 100 then 5 + level // 5 * 2 elseif level <= 300 then 15 + level // 10 else 40 + level // 10,
		shards = 3 + level // 25,
		core = level % 25 == 0,
	}
end
function M.at(level: number): { string }
	local out = {}
	for _, u in M.UNLOCKS do
		if u.level == level then
			table.insert(out, u.text)
		end
	end
	local w = M.GEAR[level]
	if w then
		table.insert(out, w.text)
	end
	local p = perkAt[level]
	if p then
		table.insert(out, p.name .. ": " .. p.line)
	end
	local g = M.gift(level)
	if g then
		table.insert(out, string.format("%d mana crystals, %d shards%s.", g.crystals, g.shards, if g.core then " and a monster core" else ""))
	end
	return out
end
function M.next(level: number): any?
	for l = math.max(1, math.floor(level)) + 1, 1000 do
		local what = M.at(l)
		if #what > 0 then
			return { level = l, text = what[1], all = what }
		end
	end
	return nil
end
function M.road(level: number, n: number?): { any }
	local out, at = {}, level
	for _ = 1, n or 4 do
		local x = M.next(at)
		if not x then
			break
		end
		table.insert(out, x)
		at = x.level
	end
	return out
end
-- (tests/progression_check) the longest walk with nothing on it
function M.longestGap(upto: number): number
	local worst, last = 0, 1
	for l = 2, upto do
		if #M.at(l) > 0 then
			worst = math.max(worst, l - last)
			last = l
		end
	end
	return worst
end
return M
