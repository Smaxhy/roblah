--[[
	PLAYS OF SHOT AND SPELL (BitLeveling, ORIGINAL): a pack of Hunter/PlaysMore. What each does is in
	server/HunterLive/PlaysMagic, how it looks in client/PlayFxMagic.
]]
local PLAYS: { [string]: any } = {}

return {
	plays = PLAYS,
	short = {} :: { [string]: string },
	carry = {} :: { [string]: boolean },
	moves = {} :: { [string]: string },
}
