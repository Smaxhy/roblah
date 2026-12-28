-- the table of plays in docs/BALANCE.md ("How moves play"): every play, its forms, how many moves have each
--   lune run tools/bench/plays_table.luau
local L = require("../../tests/loader")
local shared = L.preload(L.node("src/shared", "LifeSim", nil))
L.require(shared.Config).pack = "BitLeveling"
local A = L.require(shared.Hunter.Abilities)
local fs = require("@lune/fs")
local count: { [string]: number }, plain = {}, 0
for _, ab in A.list do
	if ab.play then
		local k = ab.play .. "." .. ab.form
		count[k] = (count[k] or 0) + 1
	else
		plain += 1
	end
end
-- which file a play stands in
local home: { [string]: string } = {}
for _, name in fs.readDir("src/shared/Hunter") do
	if string.find(name, "^Plays%u%w*%.luau$") then
		for id in string.gmatch("\n" .. fs.readFile("src/shared/Hunter/" .. name), "\nPLAYS%.(%w+) = {") do
			home[id] = string.sub(name, 1, -6)
		end
	end
end
local rows: { [string]: { string } }, forms, plays = {}, 0, 0
for id, p in A.MovePlay.PLAYS do
	local bits = {}
	for form in p.forms do
		local n = count[id .. "." .. form] or 0
		forms += if n > 0 then 1 else 0
		table.insert(bits, form .. " " .. n)
	end
	table.sort(bits)
	plays += 1
	local where = home[id] or "MovePlay"
	rows[where] = rows[where] or {}
	table.insert(rows[where], string.format("| %s | %s | %s |", id, tostring(p.name), table.concat(bits, ", ")))
end
print(string.format("%d plays, %d forms in use, %d moves, %d of them plain", plays, forms, #A.list, plain))
local names = {}
for w in rows do
	table.insert(names, w)
end
table.sort(names)
for _, w in names do
	table.sort(rows[w])
	print("\n`" .. w .. "`\n\n| Play | What it is | Its forms, and how many moves have each |\n|---|---|---|")
	for _, r in rows[w] do
		print(r)
	end
end
