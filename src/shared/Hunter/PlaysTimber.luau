--[[
	WHAT FALLS AND WHAT WALKS (BitLeveling, ORIGINAL): a great tree you fell the way you look, and a fortress
	that goes where you go. Joined by Hunter/PlaysMagic4; what each does is in server/HunterLive/PlaysTimber,
	how it looks in client/PlayFxTimber.
]]
local PLAYS: { [string]: any } = {}

PLAYS.timber = {
	name = "Timber", like = "wave", dmg = 1.1, timing = "lasts", ask = "fell it",
	def = {},
	forms = {
		fall = { def = { duration = 5, range = 19, width = 3.4, radius = 4.6, count = 3 }, words = "A great tree stands up in front of you. Chop it: each press is a chop, and so is every blow you land. After three it falls the way you aim, on everything in its way." },
	},
}

return {
	plays = PLAYS,
	forms = {
		["dome.fortress"] = { like = "dome", timing = "lasts", ask = "walk it into them", def = { shelter = true, guards = true, allies = true, duration = 8, radius = 6.4, count = 6 }, words = "Walls and towers stand up round you and walk where you walk. They push foes ahead of them and take blows for everyone inside. Press: the walls fly outward, harder for every blow they took." },
	} :: { [string]: any },
	short = {
		["timber.fall"] = "A great tree. Chop it three times: it falls where you aim.",
		["dome.fortress"] = "Walls walk with you and push foes. Press: they fly outward.",
	} :: { [string]: string },
	moves = {} :: { [string]: string },
}
