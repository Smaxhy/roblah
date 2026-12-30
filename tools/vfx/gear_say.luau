--[[
	WHAT THE SERVER SAYS FOR EACH OF THE SECOND LOT OF GATE ARMS AND CLOTHES (server/HunterLive/GateGearMore), for
	tools/vfx/gear_sheet and tests/gate_gear_fx_check: how = { its fields..., arm = what is held, t = the moments
	worth a picture, copies = it sends out parts of the thing itself }
]]
return function(V: any, ME: any, FOE: any): { [string]: any }
	local three = { FOE, FOE + V(6, 0, 2), FOE + V(-5.6, 0, 1) }
	return {
		rain = { from = ME, at = V(0, 3, 1), to = V(0, 3, -9), arm = "rainline", t = { 0.16, 0.3, 0.44, 0.6, 0.8 } },
		tally = { at = FOE, n = 3, size = 3, arm = "school_slate", t = { 0.05, 0.12, 0.3, 0.5, 0.75 } },
		shoal = { from = ME, to = V(0, 3, -16), arm = "fishbone_longbow", t = { 0.08, 0.2, 0.34, 0.5, 0.68 } },
		heat = { at = ME, n = 3, arm = "anvil_maul", t = { 0.05, 0.12, 0.22, 0.35, 0.5 } },
		ringout = { at = ME, n = 3, radius = 9, arm = "anvil_maul", t = { 0.05, 0.12, 0.22, 0.4, 0.62 } },
		moth = { from = ME, to = FOE, arm = "moth_daggers", t = { 0.08, 0.18, 0.28, 0.37, 0.5 } },
		pinch = { at = FOE, from = ME, size = 3, left = 1, arm = "stag_katars", t = { 0.05, 0.11, 0.18, 0.5, 0.9 } },
		facets = { at = FOE, ends = { three[2], three[3] }, arm = "kaleidoscope", t = { 0.05, 0.15, 0.24, 0.32, 0.45 } },
		ink = { at = FOE, from = ME, n = 1, arm = "paperknife", t = { 0.08, 0.2, 0.4, 0.7, 1 } },
		fullstop = { at = FOE + V(0, 0, 3), ends = { three[1], three[2], ME }, arm = "paperknife", t = { 0.06, 0.15, 0.25, 0.4, 0.6 } },
		gatefall = { at = FOE, from = ME, left = 1.4, arm = "portcullis", t = { 0.06, 0.13, 0.3, 0.9, 1.3 } },
		puff = { at = ME, n = 5, arm = "boiler_fists", t = { 0.06, 0.15, 0.3, 0.5, 0.8 } },
		steam = { from = ME, to = V(0, 3, -8), n = 5, arm = "boiler_fists", t = { 0.05, 0.12, 0.2, 0.32, 0.5 } },
		bloom = { at = ME, radius = 14, arm = "late_bloomer", t = { 0.08, 0.25, 0.45, 0.7, 0.92 } },
		fall = { from = V(0, 3, -12), to = ME, arm = "leaf_axes", copies = true, t = { 0.08, 0.2, 0.33, 0.46, 0.58 } },
		shutter = { at = V(0, 3, 0), left = 1.3, arm = "night_shutters", t = { 0.08, 0.2, 0.35, 0.8, 1.2 } },
		hands = { at = V(0, 3, 2), ends = three, arm = "night_shutters", t = { 0.06, 0.14, 0.22, 0.32, 0.44 } },
		moonfall = { at = FOE, from = ME, arm = "thin_moon", t = { 0.1, 0.22, 0.33, 0.42, 0.6 } },
		span = { from = ME, to = V(3, 3, -12), on = 2, both = true, arm = "near_bank", t = { 0.08, 0.2, 0.5, 0.8, 1 } },
		hymn = { at = ME, on = 1, arm = "organ_harp", t = { 0.1, 0.35, 0.7, 1.1, 1.5 } },
		chord = { at = FOE, on = 1, n = 3, arm = "organ_harp", t = { 0.06, 0.14, 0.24, 0.36, 0.5 } },
		noon = { at = V(0, 3, 0), radius = 13, left = 3.2, arm = "waiting_noon", t = { 0.2, 0.6, 1.4, 2.4, 3.1 } },
		stop = { at = FOE, left = 2, size = 3, arm = "stopped_hour", t = { 0.1, 0.3, 0.9, 1.6, 1.97 } },
		ticktock = { at = FOE, size = 3, arm = "stopped_hour", t = { 0.05, 0.12, 0.19, 0.26, 0.4 } },
		wave = { from = ME, to = V(0, 3, -9), arm = "tide_and_moon", t = { 0.08, 0.2, 0.32, 0.42, 0.6 } },
		moonpull = { at = FOE, radius = 11, arm = "tide_and_moon", copies = true, t = { 0.08, 0.18, 0.3, 0.42, 0.52 } },
		notch = { at = ME, n = 4, arm = "tally_cleaver", t = { 0.1, 0.3, 0.48, 0.6, 1.2 } },
		notches = { at = FOE, from = ME, n = 6, size = 3, arm = "tally_cleaver", t = { 0.16, 0.24, 0.38, 0.5, 0.64 } },
		bridge = { from = ME + V(0, 0, -2), to = V(0, 3, -12), left = 5, arm = "drawbridge", t = { 0.1, 0.22, 0.32, 1.5, 4.85 } },
		leaf = { from = ME, to = V(5, 3, -2), on = 2, n = 6, arm = "grafted_branch", t = { 0.1, 0.25, 0.45, 0.65, 0.9 } },
		-- (the Night Carnival's: server/HunterLive/CarnivalGear)
		seam = { from = FOE - V(4.5, 0, 0), to = FOE + V(4.5, 0, 0), arm = "paperfang", t = { 0.06, 0.18, 0.4, 0.5, 0.62 } },
		eyeopen = { from = ME, to = V(0, 3, -10), arm = "interval", t = { 0.08, 0.2, 0.28, 0.38, 0.5 } },
		twoskins = { at = FOE, radius = 8, arm = "downbeat", t = { 0.16, 0.26, 0.42, 0.54, 0.7 } },
		threepaths = { from = ME, at = FOE, ends = { three[2], three[3] }, arm = "antlerbow", t = { 0.06, 0.15, 0.25, 0.33, 0.45 } },
		threepipes = { from = ME, at = FOE, arm = "pipeburst", t = { 0.08, 0.17, 0.3, 0.44, 0.55 } },
		tags = { from = FOE + V(-5, 0, -3), to = FOE + V(5, 0, -3), at = FOE, left = 9, arm = "paradehook", t = { 0.08, 0.2, 0.4, 1.2, 4.5 } },
		tagsBack = { ends = { FOE + V(-5, 0, -3), FOE + V(5, 0, -3) }, at = ME, arm = "paradehook", t = { 0.05, 0.13, 0.21, 0.3, 0.4 } },
		bubble = { at = ME, on = 1, left = 4, t = { 0.1, 0.5, 1.4, 2.6, 3.9 } },
		pop = { at = ME, radius = 11, t = { 0.05, 0.12, 0.2, 0.32, 0.45 } },
		garden = { at = ME, radius = 8, left = 6, t = { 0.2, 0.5, 1.2, 3, 5.8 } },
		puppet = { at = V(0, 3, 1), left = 1.2, t = { 0.1, 0.4, 0.9, 1.12, 1.3 } },
		sparks = { at = ME, radius = 11, t = { 0.06, 0.16, 0.26, 0.42, 0.6 } },
		tap = { at = ME, n = 4, radius = 10, t = { 0.05, 0.12, 0.25, 0.42, 0.58 } },
		freeze = { at = FOE, left = 1.3, size = 3, t = { 0.05, 0.15, 0.5, 1.1, 1.32 } },
		starfall = { from = V(0, 11, 0), ends = { FOE, three[2], three[3], FOE, three[2], three[3], FOE }, t = { 0.12, 0.26, 0.38, 0.56, 0.78 } },
	}
end
