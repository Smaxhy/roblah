--[[
	THE OPENING FILM'S CINEMA SOUND (client/OpeningFilm puts these beside each shot's own cues): brass, weight, the
	bridge coming down in blocks, and voices. By shot, on the shot's own seconds: { second, sound or cue of
	client/FilmBank, level, pitch, side? }   side: -1 left .. 1 right of the lens, 0 or nothing: everywhere.
]]
local Score = {}
Score.OF = {
	river = { { 0, "film.braam.dark", 0.7, 0.97 }, { 0, "film.boom.far", 0.8, 0.9 }, { 1.6, "film.groan", 0.6, 0.9 } },
	bus = {
		{ 0.14, "film.groan", 0.7, 1.05, -0.5 }, { 0.74, "film.hit.metal", 0.9, 0.9, -0.3 }, { 0.8, "film.rock.chips", 0.7, 1, -0.6 },
		{ 1.42, "film.hit.ring", 0.8, 0.9 }, { 1.42, "film.boom", 0.8, 0.97 }, { 2.36, "film.boom.deep", 1, 0.92 }, { 2.36, "film.quake", 0.7, 1 },
	},
	comes = {
		{ 0.04, "film.small.stone", 0.9, 0.97 }, { 0.76, "film.big.stone", 1, 0.98 }, { 0.8, "film.slam", 1, 0.95 }, { 0.95, "film.rock.crash", 1, 0.92, -0.9 }, { 1.1, "film.rock.crash", 0.9, 0.88, 0.8 },
		{ 1.22, "film.rock.drag", 0.9, 0.95 }, { 1.4, "film.rock.hit", 0.8, 0.9, 0.9 }, { 1.88, "film.collapse", 0.9, 0.98 }, { 2.1, "film.rock.crash", 0.9, 0.9, -1 },
		{ 2.5, "film.hit.metal", 0.7, 0.88, -0.6 }, { 3.5, "film.big.dark", 0.9, 1 },
	},
	drop = {
		{ 0, "film.holy.choir", 0.8, 1 }, { 0.44, "film.fall", 0.8, 1 }, { 2.42, "film.landing", 1, 1, 0 }, { 2.42, "film.braam.horn", 1, 1 }, { 2.44, "film.hit", 1, 1 },
		{ 2.62, "film.rock.chips", 0.7, 1, -0.5 }, { 2.9, "film.drums", 0.8, 1.03 }, { 3.5, "film.boom.deep", 0.8, 0.95 },
	},
	hold = { { 0, "film.rock.drag", 0.9, 1.05 }, { 0.44, "film.big.steel", 1, 1 }, { 0.48, "film.slam", 1, 1 }, { 0.6, "film.rock.crash", 0.9, 0.95, 0.9 }, { 0.92, "film.groan", 0.8, 0.95 } },
	freeze = { { 0, "film.boom.deep", 1, 1 }, { 0.34, "film.hit.ring", 0.9, 1.1 }, { 0.36, "film.rock.crack", 0.9, 1.15, 0.6 }, { 0.62, "film.crackrun", 1, 1.1 }, { 0.62, "film.holy.glow", 0.7, 1 } },
	climb = { { 0, "film.drums", 0.8, 1.06 }, { 0.44, "film.suck", 0.5, 1.2 } },
	arrow = { { 0, "film.holy.glow", 0.7, 1.05 } },
	cut = {
		{ 0.4, "film.end", 1, 1 }, { 0.4, "film.holy.shout", 0.9, 1 }, { 0.42, "film.big.stone", 1, 1 }, { 0.55, "film.rock.crash", 1, 0.92, -1 }, { 0.72, "film.rock.crash", 1, 0.88, 1 }, { 0.95, "film.rock.hit", 0.8, 0.9, -0.6 },
		{ 1.36, "film.boom", 1, 0.95 }, { 1.4, "film.rock.slide", 0.9, 1 }, { 1.44, "film.fall", 0.6, 0.9 },
	},
	promise = { { 0, "film.holy.chorus", 0.7, 1 }, { 2.5, "film.holy.toll", 0.5, 1 } },
	crane = { { 1.3, "film.sky", 1, 1 }, { 1.3, "film.braam", 1, 1 } },
	leap = { { 0.5, "film.drum.big", 0.8, 1 }, { 2.16, "film.light", 1, 1 }, { 2.16, "film.suck", 0.8, 1 } },
	-- (the name: brass, every drum, and the voices that stay)
	name = { { 0.02, "film.end", 1, 1 }, { 0.02, "film.braam", 1, 1 }, { 0.05, "film.heaven", 1, 1 } },
}
-- (to be loaded while the loading screen is up)
function Score.names(): { string }
	local names, have = {}, {}
	for _, list in Score.OF do
		for _, r in list do
			if not have[r[2]] then
				have[r[2]] = true
				table.insert(names, r[2])
			end
		end
	end
	return names
end
-- each shot's cues with these among them, in the order of their seconds (once)
function Score.join(shots: any)
	for id, list in Score.OF do
		local shot = shots[id]
		if shot and not shot.scored then
			shot.scored = true
			local cues = table.clone(shot.cues or {})
			for _, r in list do
				table.insert(cues, { r[1], function(X: any)
					X.film(r[2], r[3], r[4], r[5])
				end })
			end
			local order = {}
			for i, c in cues do
				order[c] = i
			end
			table.sort(cues, function(a, b)
				return if a[1] == b[1] then order[a] < order[b] else a[1] < b[1]
			end)
			shot.cues = cues
		end
	end
end
return Score
