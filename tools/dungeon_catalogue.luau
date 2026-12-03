--[[
	THE CATALOGUE OF DUNGEONS, for docs/DUNGEONS.md: every kind of place (Games/BitLeveling/
	DungeonTypes) with what the builder makes of it (server/HunterLive/DungeonBuilder and Themes/),
	as Markdown on stdout.
		lune run tools/dungeon_catalogue.luau > /tmp/catalogue.md
]]
local roblox = require("@lune/roblox")
local Loader = require("../tests/loader")
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
Loader.globals = {
	Instance = roblox.Instance, Vector2 = roblox.Vector2, Vector3 = roblox.Vector3, CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum,
	game = { GetService = function(_, name)
		return { WaitForChild = function()
			return shared
		end }
	end },
	warn = print,
}
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local DB = Loader.require(server.HunterLive.DungeonBuilder)
local Types = Loader.require(shared.Games.BitLeveling.DungeonTypes)
local Bosses = Loader.require(shared.Games.BitLeveling.Bosses)
local BossScenes = Loader.require(shared.Games.BitLeveling.BossScenes)
local Monsters = Loader.require(shared.Hunter.Monsters)
local L = { "E", "D", "C", "B", "A", "S" }

local out = {}
local function w(s: string)
	table.insert(out, s)
end
w("| Kind | Ranks | Layouts | Monsters | Hazard | Mid-boss | Boss |")
w("|---|---|---|---|---|---|---|")
for _, t in Types.list do
	if t.breakOnly then
		continue
	end
	local ranks = {}
	for _, r in t.ranks do
		table.insert(ranks, L[r])
	end
	local bosses, seen = {}, {}
	for _, r in t.ranks do
		local id = Types.bossFor(t.id, r, false)
		local b = id and Bosses[id]
		if b and not seen[b.name] then
			seen[b.name] = true
			table.insert(bosses, b.name)
		end
	end
	for r, id in t.redBosses or {} do
		local b = Bosses[id]
		if b and not seen[b.name] then
			seen[b.name] = true
			table.insert(bosses, b.name .. " (Red Gate, " .. L[r] .. ")")
		end
	end
	local mid = Bosses["mid_" .. t.id]
	local hz = DB.HAZARDS[t.id]
	local kinds = {}
	for _, r in t.ranks do
		for _, k in DB.monstersFor(t.id, r) do
			local name = Monsters.DEFS[k].name
			if not table.find(kinds, name) and #kinds < 5 then
				table.insert(kinds, name)
			end
		end
	end
	w(string.format("| **%s** `%s` | %s | %s | %s | %s | %s | %s |", t.name, t.id, table.concat(ranks, " "), table.concat(t.layouts, ", "), table.concat(kinds, ", "), hz and hz.name or "", mid and mid.name or "", table.concat(bosses, "; ")))
end
w("")
for _, t in Types.list do
	if t.breakOnly then
		continue
	end
	local d = DB.describe(t.id)
	local S = d.names
	local rare = if (t.rarity or 1) < 0.6 then " Rare." elseif (t.rarity or 1) > 1.05 then " Common." else ""
	local where = {}
	for p, v in t.places or {} do
		if v >= 2 then
			table.insert(where, p)
		end
	end
	table.sort(where)
	local fits = {}
	if t.red then
		table.insert(fits, "Red Gates")
	end
	if t.double then
		table.insert(fits, "Double Dungeons")
	end
	w(string.format("**%s** (`%s`). %s Rooms: %s; the boss room, %s.%s%s%s%s", t.name, t.id, t.lore, table.concat(S.halls, ", "), S.boss, rare,
		if #where > 0 then " Likeliest near: " .. table.concat(where, ", ") .. "." else "",
		if t.urban then " Only in the city." elseif t.wild then " Never in the city." else "",
		if #fits > 0 then " Can be one of " .. table.concat(fits, " and ") .. "." else ""))
	w("")
end
print(table.concat(out, "\n"))
local _ = BossScenes
