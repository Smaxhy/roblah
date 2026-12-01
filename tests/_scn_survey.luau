-- (scratch) survey of BitLeveling's cards: explicit art vs keyword art
local process = require("@lune/process")
local fs = require("@lune/fs")
local Loader = require("./loader")
process.env.LIFESIM_PACK = "BitLeveling"
local root = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local gameNode = root.Games.BitLeveling
-- explicit art per event from the raw modules (before Base assigns)
local explicit = {}
local function scan(list)
	for _, e in list do
		if type(e) == "table" and e.id then
			explicit[e.id] = e.art or false
		end
	end
end
for _, m in gameNode.Events:GetChildren() do
	scan(Loader.require(m))
end
local pack = Loader.pack(root)
local byArt = {}
local n, nExplicit = 0, 0
local lines = {}
for _, e in pack.events do
	n += 1
	local ex = explicit[e.id]
	if ex then
		nExplicit += 1
	end
	byArt[e.art] = (byArt[e.art] or 0) + 1
	local function plain(t)
		return if type(t) == "table" then tostring(t[1] or "") else tostring(t or "")
	end
	table.insert(lines, string.format("%s\t%s\t%s\t%s\t%s\t%s", e.source or "?", e.id, tostring(e.art), if ex then "explicit" elseif ex == false then "kw" else "other", plain(e.title), string.sub(string.gsub(plain(e.text), "\n", " "), 1, 400)))
end
print("events", n, "explicit art", nExplicit)
local arts = {}
for a, c in byArt do
	table.insert(arts, { a, c })
end
table.sort(arts, function(a, b)
	return a[2] > b[2]
end)
for _, a in arts do
	print(string.format("%-16s %d", a[1], a[2]))
end
fs.writeFile(process.args[1], table.concat(lines, "\n"))
print("scenes:", table.concat(pack.scenes, " "))
