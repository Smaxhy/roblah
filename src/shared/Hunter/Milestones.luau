--[[
	WHAT A HUNTER LEVEL BRINGS (BitLeveling). Every level gives a star point and, to 100, a build
	point (Hunter/Progression, Hunter/Attributes). This is the rest of it: something real every few
	levels, so there is always a next thing close by and no long empty stretch. Every 5 levels to
	300; past that a level is five Gates' work or more, so every one of them brings something.

		PERKS    a change in how a fight goes, for good: { level, id, name, line }
		GIFTS    between them: mana crystals for the Forge, shards, and a core now and then
		GEAR     something to hold or wear: from the first levels all the way to 50, so that no Gate up to
		         a B-rank's first comes back with nothing to look at (tests/first_hour_check)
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
	{ level = 12, text = "With a license you can choose a subclass." },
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
-- THE ROAD TO 70: every level has something to hold, wear or use. (The four slots are not here: your Gates open
-- them, HunterLive/DungeonLesson.) Once an account, on the life that reached it.
--   star: the weapon in hand gets its second (or third) star, free     grow: it gains that many weapon levels
--   wear: a piece that goes on by itself (Hunter/Wearables; over a smaller gift, never over something you chose)
--   class: a piece of your class's own set (M.CLASS_SET)     brew: one more potion in your next Gate
--   weapon: a weapon of your class, of your rank, with two stars or more, in your bag
M.GEAR = {
	[2] = { star = 2, text = "Your weapon gets its second star, free." },
	[3] = { wear = "wr_dockyard_shoulder_pads", text = "Dockyard Shoulder Pads: you hit a little harder." },
	[4] = { wear = "wr_rookie_rain_cape", text = "Rookie's Rain Cape: it's on your back now." },
	[5] = { brew = true, text = "One more potion for your next Gate." },
	[6] = { wear = "wr_recruit_s_utility_belt", text = "Recruit's Utility Belt: more Health. First of a set of three." },
	[7] = { wear = "wr_recruit_s_wristband", text = "Recruit's Wristband: two of the set, so its first bonus is on." },
	[8] = { wear = "wr_dockyard_harness", text = "Dockyard Harness: strapped over your chest." },
	[9] = { wear = "wr_recruit_s_steel_band", text = "Recruit's Steel Band: the set is whole. Blows hurt you less." },
	[11] = { wear = "wr_dockyard_arm_strap", text = "Dockyard Arm Strap: three of the set." },
	[13] = { wear = "wr_dockyard_tool_holster", text = "Dockyard Tool Holster: the whole set is on you." },
	[14] = { grow = 1, text = "Your weapon grows a level, free." },
	[16] = { wear = "wr_gate_runner_s_sprint_shoes", text = "Gate Runner's Sprint Shoes: quicker on your feet." },
	[17] = { weapon = true, text = "A weapon of your class and your rank. It's in your bag." },
	[18] = { wear = "wr_lantern_paper_earring", text = "Lantern-Paper Earring: luck. First of a set of three." },
	[19] = { wear = "wr_gate_runner_s_short_cape", text = "Gate Runner's Short Cape: two of the set." },
	[21] = { wear = "wr_forge_hand_gloves", text = "Forge Hand Gloves: harder hits, and fire hurts less." },
	[22] = { grow = 1, text = "Your weapon grows a level, free." },
	[23] = { wear = "wr_lucky_cat_pendant", text = "Lucky Cat Pendant: two of the set, so its first bonus is on." },
	[24] = { brew = true, text = "One more potion for your next Gate." },
	[26] = { wear = "wr_beekeeper_s_veiled_hat", text = "Beekeeper's Veiled Hat: a lot more Health. First of a set." },
	[27] = { wear = "wr_stallkeeper_s_jade_ring", text = "Stallkeeper's Jade Ring: the set is whole. Every Gate pays you more." },
	[28] = { grow = 1, text = "Your weapon grows a level, free." },
	[29] = { wear = "wr_the_traveling_hive", text = "The Traveling Hive: it's on your back, and it hums. Two of the set." },
	-- (31 to 49: a C-rank's Gates and a B-rank's first. Four of them the class's own, then the weapon's last star)
	[31] = { wear = "wr_night_carrier_s_paper_wings", text = "Night Carrier's Paper Wings: small wings on your boots." },
	[32] = { class = 1, text = "The first piece of your class's own set." },
	[33] = { brew = true, text = "One more potion for your next Gate." },
	[34] = { weapon = true, text = "A weapon of your class and your rank. It's in your bag." },
	[36] = { grow = 1, text = "Your weapon grows a level, free." },
	[37] = { class = 2, text = "Your class's set: two pieces, so its first bonus is on." },
	[38] = { wear = "wr_guildhall_earring", text = "Guildhall Earring: people listen to you." },
	[39] = { wear = "wr_field_officer_cape", text = "Field Officer's Cape: officers wear it on a big raid." },
	[41] = { grow = 1, text = "Your weapon grows a level, free." },
	[42] = { class = 3, text = "Your class's set: three pieces. It starts to change how you fight." },
	[43] = { brew = true, text = "One more potion for your next Gate." },
	[44] = { wear = "wr_branch_signet", text = "Branch Signet: a ring for sharper moves." },
	[46] = { grow = 1, text = "Your weapon grows a level, free." },
	[47] = { class = 4, text = "Your class's set: the fourth piece." },
	[48] = { weapon = true, text = "A weapon of your class and your rank. It's in your bag." },
	[49] = { brew = true, text = "One more potion for your next Gate." },
	-- (a B-rank's first Gates: the rest of the Night Carrier's set, whose wings came at 31)
	[51] = { grow = 1, text = "Your weapon grows a level, free." },
	[52] = { wear = "wr_night_carrier_s_cap", text = "Night Carrier's Cap: it goes with the paper wings. Two of the set." },
	[53] = { brew = true, text = "One more potion for your next Gate." },
	[54] = { wear = "wr_night_carrier_s_letter_bag", text = "Night Carrier's Letter Bag: quick feet, full bag. Three of the set." },
	[55] = { star = 3, text = "Your weapon gets its third star, free." },
	[56] = { grow = 1, text = "Your weapon grows a level, free." },
	[57] = { wear = "wr_night_carrier_s_post_horn", text = "Night Carrier's Post Horn: four of the set. One more to go." },
	[58] = { weapon = true, text = "A weapon of your class and your rank. It's in your bag." },
	[59] = { wear = "wr_night_carrier_s_date_cuff", text = "Night Carrier's Date Cuff: the whole set is on you." },
	-- (whoever is quick is here by their 25th Gate: three things for bad weather, and the weapon goes on growing)
	[61] = { grow = 1, text = "Your weapon grows a level, free." },
	[62] = { wear = "wr_stormchaser_s_oilskin_cape", text = "Stormchaser's Oilskin Cape: rain runs straight off it. First of a set of three." },
	[63] = { brew = true, text = "One more potion for your next Gate." },
	[64] = { wear = "wr_stormchaser_s_road_boots", text = "Stormchaser's Road Boots: two of the set, so its first bonus is on." },
	[65] = { grow = 1, text = "Your weapon grows a level, free." },
	[66] = { brew = true, text = "One more potion for your next Gate." },
	[67] = { wear = "wr_stormchaser_s_compass_ring", text = "Stormchaser's Compass Ring: the needle points at a Gate. The set is whole." },
	[68] = { grow = 1, text = "Your weapon grows a level, free." },
	[69] = { brew = true, text = "One more potion for your next Gate." },
	[70] = { weapon = true, text = "A weapon of your class and your rank. It's in your bag." },
}
M.CLASS_SET = {
	fighter = { "wr_ironbound_vambraces", "wr_ironbound_brow_guard", "wr_ironbound_gauntlets", "wr_ironbound_war_belt" },
	mage = { "wr_starlit_circlet", "wr_starlit_signet", "wr_starlit_chart_pendant", "wr_starlit_stole" },
	assassin = { "wr_nightveil_wraps", "wr_nightveil_mask", "wr_nightveil_sash", "wr_nightveil_ring" },
	tanker = { "wr_bastion_shield_bracers", "wr_bastion_oath_gorget", "wr_bastion_grips", "wr_bastion_cloak" },
	ranger = { "wr_wildwind_feathered_band", "wr_wildwind_quiver_belt", "wr_wildwind_cloak", "wr_wildwind_whistle_earring" },
	healer = { "wr_dawnmender_pendant", "wr_dawnmender_bands", "wr_dawnmender_earring", "wr_dawnmender_ring" },
}
-- SOMETHING TO WANT: the next big thing on the road, in three or four words, for the results plate (HaulCard: there
-- it stands where "1,204 XP to level 12" stood; the bar says that). Said from up to WANT_FROM levels away.
M.WANTS = {
	[6] = "a set to collect", [10] = "Focus lasts longer", [15] = "a power to keep", [17] = "a weapon for you", [20] = "a beast to ride",
	[25] = "a second power", [30] = "one more potion", [32] = "your class's set", [34] = "a weapon for you", [35] = "a third power", [40] = "a harder first hit",
	[42] = "a third set piece", [45] = "the last power", [48] = "a weapon for you", [55] = "a third star", [58] = "a weapon for you", [60] = "a fifth Focus", [70] = "a weapon for you",
	[75] = "stronger combos", [90] = "free build changes", [100] = "more Health", [150] = "a better guard", [200] = "one more dodge", [250] = "a great beast", [300] = "faster combos", [400] = "another potion", [500] = "Last Light",
} :: { [number]: string }
M.WANT_FROM = 10
-- (a Mage has no beast: it flies, at 250)
M.WANTS_MAGE = { [20] = "dodges give Focus", [250] = "wings" } :: { [number]: string }
function M.want(level: number?, class: string?): { level: number, text: string }?
	local at = math.floor(tonumber(level) or 0)
	for l = at + 1, at + M.WANT_FROM do
		local text = (class == "mage" and M.WANTS_MAGE[l]) or M.WANTS[l]
		if text then
			return { level = l, text = text }
		end
	end
	return nil
end
-- what a level puts on a Hunter of this class: a wearable's id, or nil (a star, or nothing)
function M.wearFor(gear: any, class: string?): string?
	if not gear then
		return nil
	end
	return gear.wear or (gear.class and (M.CLASS_SET[class or ""] or M.CLASS_SET.fighter)[gear.class]) or nil
end
-- a gift that landed in the wardrobe goes on if what is in its place is a smaller gift of this road's
-- (nothing you bought, found or chose is ever taken off for it)
function M.over(sim: any, life: any, id: string, Wear: any): boolean
	local w = Wear.find(id)
	if not w or not life.gear or not table.find(life.wardrobe or {}, id) then
		return false
	end
	for slot, on in life.gear do
		local o = type(on) == "string" and slot ~= "weapon" and Wear.isWearable(on) and Wear.find(on) or nil
		if o and o.slot == w.slot and o.grade < w.grade and M.gifts()[on] then
			local ok, done = pcall(Wear.equip, sim, life, id, slot)
			return ok and done == true
		end
	end
	return false
end
local gifts: { [string]: boolean }? = nil
function M.gifts(): { [string]: boolean }
	if not gifts then
		local out: { [string]: boolean } = {}
		for _, g in M.GEAR :: { any } do
			if g.wear then
				out[g.wear] = true
			end
		end
		gifts = out
	end
	return gifts :: any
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
