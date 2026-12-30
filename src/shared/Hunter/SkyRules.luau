--[[
	WHAT THERE IS TO DO IN THE SHATTERED SKY (BitLeveling, shared): every number and every word of play in one place.
	Places are the land's own (Hunter/SkyLand). Money is a share of what a mission of the Hunter's rank pays, XP of what
	an island's crossing gives; the monsters are as strong as their region, never as strong as the Hunter. What pays in
	full once a day pays AGAIN times as much after that.
]]
local Rules = {}

Rules.AGE = 12 -- (nobody younger, and nobody without a badge)
Rules.AGAIN = 0.35
Rules.XP = { 900, 1250, 1800, 2500, 3500, 5000 } -- (by the Hunter's rank, the same as an island's)

-- the beast somebody without one is lent, and a Mage who cannot fly yet (Hunter/Rides.STABLE)
Rules.LENT = { beast = "longwake", level = 249 }

-- THE LEAP: from a stone to the next one, or off an island onto its road. Only on a beast's back.
-- reach: studs from a stone's middle, or from where a road begins, a leap still counts; time: seconds in the air for each
-- 80 studs; turn: how far off the way you look a stone may lie (the cosine)
Rules.LEAP = { reach = 15, edge = 34, time = 0.98, turn = 0.35, again = 0.25, most = 135 }
-- THE FALL: nobody is hurt. The wind sets you down on the lowest island of the region you fell in
Rules.FALL = { keep = 0.75, safe = 5 }

return Rules
