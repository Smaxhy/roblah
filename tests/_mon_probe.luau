local Loader = require("./loader")
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local Abilities = Loader.require(shared.Hunter.Abilities)
local Skills = Loader.require(shared.Games.BitLeveling.Skills)
local p = Abilities.problems()
print("moves", #Abilities.list, "problems", #p)
for i = 1, math.min(#p, 20) do
	print("  ", p[i])
end
local n, nm = 0, 0
for id, def in Skills.traits do
	if type(def) == "table" and def.monarch then
		n += 1
	end
end
for _, ab in Abilities.list do
	if ab.monarch then
		nm += 1
		if not Skills.traits[ab.unlock] then
			print("missing unlock", ab.id, ab.unlock)
		end
	end
end
print("authorities", n, "monarch moves", nm)
-- compare top-tier ratings
for _, slot in Abilities.SLOTS do
	local best, mon = 0, {}
	for _, ab in Abilities.list do
		if ab.slot == slot and ab.tier == 6 and not ab.monarch and ab.mult > 0 then
			best = math.max(best, ab.mult)
		end
	end
	for _, ab in Abilities.list do
		if ab.slot == slot and ab.monarch then
			table.insert(mon, string.format("%s t%d x%.1f mp%d cd%.0f", ab.id:sub(5), ab.tier, ab.mult, ab.mana, ab.cd))
		end
	end
	print(slot, "best ordinary S mult", best)
	print("   " .. table.concat(mon, " | "))
end
