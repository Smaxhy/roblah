--[[
	MORE WAYS FOR A MOVE TO PLAY (BitLeveling, ORIGINAL). Hunter/MovePlay holds the first plays;
	these come in packs, one file each, so a pack can grow without touching the others:

		Hunter/PlaysBlades     hands, blades, shields, the whole body
		Hunter/PlaysMagic      shots, spells, what mends, what is set down

	A pack gives
		plays  = { [play] = { name, like, dmg, timing, ask, instant?, def?, forms } }   as MovePlay.PLAYS
		short  = { ["play.form"] = "its line on a slot, twelve words at most" }
		carry  = { [play] = true }      a step, stance or guard: a string of blows goes on after it
		moves  = { [move id] = "play form touch" }                                      as MovePlays
	and has a file of the same name on the server (server/HunterLive/PlaysBlades: what it does) and on
	the client (client/PlayFxBlades: what it looks like).

		PlaysMore.join(MovePlay, MovePlays)      Hunter/Abilities calls it before the moves are made
]]
local PlaysMore = {}

PlaysMore.PACKS = {
	blades = require(script.Parent:WaitForChild("PlaysBlades")) :: any,
	magic = require(script.Parent:WaitForChild("PlaysMagic")) :: any,
}
-- (in this order: where two packs name one move, the later one has it)
PlaysMore.ORDER = { "blades", "magic" }

function PlaysMore.join(MovePlay: any, MovePlays: any)
	for _, name in PlaysMore.ORDER do
		local pack = PlaysMore.PACKS[name]
		for id, play in pack.plays do
			assert(MovePlay.PLAYS[id] == nil, "two plays called " .. id)
			play.pack = name
			MovePlay.PLAYS[id] = play
		end
		for key, words in pack.short or {} do
			MovePlay.SHORT[key] = words
		end
		for id in pack.carry or {} do
			MovePlay.CARRY[id] = true
		end
		for id, spec in pack.moves or {} do
			MovePlays[id] = spec
		end
	end
end

return PlaysMore
