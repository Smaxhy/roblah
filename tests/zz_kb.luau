local V = require("./variety_lib")
local ctx = V.boot()
local sim, pack = ctx.sim, ctx.pack
for _, c in { { "street", 1, 1, 12 }, { "street", 2, 1, 12 }, { "siren", 2, 2, 13 }, { "race", 1, 1, 15 } } do
	local life = sim:newLife({ seed = 12, difficulty = "normal" })
	life.age, life.year, life.form = c[4], 9, "hunter_c"
	life.flags.awakened, life.flags.licensed, life.flags.class_fighter = true, true, true
	life.pending, life.queue, life.scheduled = nil, {}, {}
	local kid, age = pack.childhood, life.age
	for _, role in { "pal", "rival" } do
		pack.lifeStory.ensure(sim, life, role)
	end
	life.age = kid.AGES[c[1]]
	life.pending = "ch_" .. c[1] .. "_" .. c[2]
	print("choose", sim:choose(life, c[3]))
	life.age, life.pending, life.queue = age, nil, {}
	local w = pack.lifeStreet.next(sim, life, {})
	print(c[1], w and w.key, w and w.name, life.kid and life.kid.did[c[1]])
	local pal = pack.lifeStory.cast(sim, life, "pal")
	print("pal", pal and pal.first, pal and pal.alive)
end
