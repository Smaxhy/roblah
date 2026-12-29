-- A look at a few places, one picture of each (tools/ingame/play writes OUTDIR/1, OUTDIR/2, ...).
local list = {}
for _, id in { "celestial", "cathedral", "throne", "citadel", "colosseum", "bastion", "caldera", "rift" } do
	table.insert(list, { dungeon = id, rank = 6, room = 2 })
end
return { seed = 77, hunter = { first = "Rowan", class = "fighter", monarch = "furnace", tier = 3 }, tour = list }
