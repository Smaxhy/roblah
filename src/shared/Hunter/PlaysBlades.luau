--[[
	PLAYS OF BLADE AND BODY (BitLeveling, ORIGINAL): a pack of Hunter/PlaysMore. What each does is in
	server/HunterLive/PlaysBlades, how it looks in client/PlayFxBlades.
]]
local PLAYS: { [string]: any } = {}

-- a line from where you stood to where you stand: you choose both ends, and when
PLAYS.thread = {
	name = "Wire", like = "wall", dmg = 1.15, timing = "again", ask = "move",
	def = { duration = 4 },
	forms = {
		wire = { def = { range = 46, width = 3.5 }, words = "Fix a wire here. Run, then press: it cuts all between." },
	},
}

return {
	plays = PLAYS,
	short = {
		["thread.wire"] = "Fix a wire here, run, press: it cuts everything between.",
	} :: { [string]: string },
	carry = {} :: { [string]: boolean },
	moves = {} :: { [string]: string },
}
