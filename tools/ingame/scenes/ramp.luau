--[[
	THE RAMP TO A TOWER'S BOSS (server/HunterLive/DungeonRamp): the mod menu's own row puts the player at its foot, and
	the player of scenes/early runs up it, out of the red lanes, to the door of the boss.
		RIG_REAL=1 lune run tools/ingame/play ramp OUTDIR      RANK: 1 to 6; PLACE: a kind of place; CLASS: any class
]]
local process = require("@lune/process")
local early = (require("./early") :: any)
return {
	seconds = 22, seed = 11, warm = 0.6, fps = 4,
	hunter = { first = "Remy", class = process.env.CLASS or "assassin", preset = "start", age = 13 },
	place = { setup = function(K: any)
		local r = K.h.admin({ op = "gateIn", layout = "climb", ramp = true, rank = tonumber(process.env.RANK) or 1, dungeon = process.env.PLACE or "nightschool" })
		print("  the ramp:", r and r.ok, r and (r.toast or r.error or r.say))
		K.h.wait(0.6)
	end },
	camera = { zoom = 15, pitch = -14 },
	timeline = {},
	step = early.bot({}),
}
