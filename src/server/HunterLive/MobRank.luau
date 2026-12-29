-- WHAT A MONSTER'S RANK MAKES OF IT beside its Health and blows (which come from Hunter/Monsters and
-- Hunter/Scaling): from B up it comes at you a little sooner, and can answer a long attack with a
-- marked counter (MonsterAI reads m.veteran). Nothing here looks at the Hunter in front of it: a
-- monster is as strong as its Gate, whoever walks in, with whatever gear, stats or level.
return function(m, rank)
	if m.ranked then
		return
	end
	m.ranked = true
	if rank >= 4 then
		m.veteran = rank
		m.def = table.clone(m.def)
		m.def.cd = (m.def.cd or 1.5) * (1 - 0.05 * (rank - 2))
	end
end
