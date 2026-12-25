-- MONSTERS ANSWER A STRONG PARTY (Hunter/Scaling.PRESSURE has the numbers). Read once as each
-- one comes in: how far the party's median Hunter is ahead of a typical one of the Gate's rank
-- (server/HunterLive/Power.lead). Their Health grows by a root of that lead and their blows by a
-- smaller one, so better gear is always felt and a perfect build still has a fight on its hands.
-- The size of the party is handled apart (Dungeon.raidScale).
-- RANK ITSELF IS NEVER ANSWERED: a Hunter over the Gate's rank is measured against a typical one of
-- their OWN rank, so an A-rank walks into a B Gate with all of the lead the rank gave them.
-- Except on Extreme (`answers`): there it is answered like any other strength.
return function(sessions, PW, Scaling, rankOf)
	-- kind: "boss" | "elite"; not said: read from the monster itself, else one of the pack (Dungeon
	-- raises some of those later: Scaling.promote). atLeast, atMost: a class trial's own bar: what it
	-- asks for doesn't bend to a weaker build, and a better one than it asks for walks in stronger
	return function(m, players, rank, kind, answers, atLeast, atMost)
		if m.pressure then
			return
		end
		local leads = {}
		for _, p in players do
			local session = sessions[p]
			if session then
				local own = not answers and rankOf and rankOf(session) or rank
				table.insert(leads, PW.lead(session, math.max(rank, own)))
			end
		end
		if #leads == 0 then
			return
		end
		table.sort(leads)
		-- (the first three Gates of a new Hunter alone, or of a party as new: gentler)
		local eldest = 0
		for _, p in players do
			eldest = math.max(eldest, sessions[p] and PW.gatesCleared(sessions[p]) or 0)
		end
		local easyHp, easyDmg = Scaling.first(eldest, rank)
		local lead = (leads[math.ceil(#leads / 2)] + leads[math.floor(#leads / 2) + 1]) / 2
		lead = math.min(math.max(lead, tonumber(atLeast) or 0), tonumber(atMost) or math.huge)
		m.lead = lead
		local hp, dmg = Scaling.pressure(lead, kind or (if m.boss then "boss" elseif m.elite or m.mid then "elite" else nil))
		m.pressure = hp - 1
		hp *= easyHp
		dmg *= easyDmg
		m.def = table.clone(m.def)
		m.def.dmg *= dmg
		-- (B, A and S ranks come at you a little faster, and can answer a long attack with a
		-- marked counter: MonsterAI reads m.veteran)
		if rank >= 4 then
			m.veteran = rank
			m.def.cd = (m.def.cd or 1.5) * (1 - 0.05 * (rank - 2))
		end
		if hp ~= 1 then
			m.hum.MaxHealth *= hp
			m.hum.Health = m.hum.MaxHealth
		end
	end
end
