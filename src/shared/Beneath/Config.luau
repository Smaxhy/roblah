--[[
	THE SYSTEM, THE DUNGEON BENEATH (BitLeveling, ORIGINAL GAME CONTENT; docs/DUNGEON_BENEATH.md, the owner's own words:
	docs/films/DUNGEON_BENEATH.txt). Every number of the secret event that somebody may want to change, in one place.
	Plain data: the server and every client read the same file, and no client can change what the server does with it.
]]
local Config = {}

Config.LIVE = true -- false takes the whole event out: no gate, no boss, no way in

-- ══ HOW IT IS FOUND ══ after a Gate that is exceptionally hard, and nobody is ever told that it can happen
Config.FIND = {
	rank = 6, level = 600, -- (who may find it: an S-rank Hunter of this Hunter Level; their party comes with them)
	above = 1 / 8, -- the chance at the end of a Gate above S
	s = 1 / 30, -- and of an ordinary S-rank one
	sure = 25, -- never more such Gates than this without it
	again = 1 / 12, -- once they have been down there, each time
	back = 75, -- seconds the way out stays gone when nobody goes down (then it is there again, nobody is ever locked in)
}

-- ══ THE SECRET INHERITANCE ══ one roll for each Hunter who brought it down. Made by the server, when it falls
Config.INHERIT = {
	chance = 0.0001, -- 0.01%: one in ten thousand
	log = true, -- (every win is written in the server's log: who, and that there was a roll, never what it would have needed)
}

-- ══ WHAT A COMPUTER GETS TO DRAW ══ (the level itself: client/Graphics, its Auto. Nothing in here changes the fight)
Config.DRAW = {
	low = { debris = 40, far = 260, bits = 0.35, lights = 6, statues = 8, rubble = false, bolts = 2 },
	medium = { debris = 110, far = 420, bits = 0.7, lights = 12, statues = 16, rubble = true, bolts = 4 },
	high = { debris = 240, far = 700, bits = 1, lights = 20, statues = 28, rubble = true, bolts = 7 },
}

return Config
