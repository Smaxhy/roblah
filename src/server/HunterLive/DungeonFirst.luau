--[[
	THE FIRST GATE (server/HunterLive/Dungeon): the E-rank Gate of a Hunter who has never cleared one,
	and the first dungeon most players see. Short, clear and kind:
	  hall 1  a few monsters, then fewer: how a hall works
	  hall 2  the tame pup (DungeonGoals "pup"): follow it, dig up what it smells, a chest at the end
	  boss    the place's own, two fifths of its Health (a minute, not two or three), two phases, and what red on the floor means
	Always a plain line of rooms, no traps, no twist of the day, no enchanted or raid boss. One line is said as each room wakes.
	Lost, it is offered the same way again; cleared (the life's raids counted), Gates are what they are.

		First.is(HW, life, rank, kind) -> is this one it?
		First.HALLS, .LAYOUT, .GOAL, .PHASES, .BOSS_HP (times TWIST.hp)
		First.TWIST                    the run's one twist: what eases it, said on the way in
		First.waves(room, players)     how many come, and when (nil: as ever)
		First.line(room)               what is said as the room wakes
		First.TASTE                    THE TASTE: with the boss at half, the class's Ultimate wakes, once, long
		                               before its level: the big round button, and what it will be to hold it
]]
local First = {}
First.HALLS, First.LAYOUT, First.GOAL, First.PHASES, First.BOSS_HP = 2, "linear", "pup", 2, 0.6
First.TWIST = { id = "first", name = "Your first Gate", line = "Two halls and a boss. Whatever they drop is yours.", hp = 0.7, dmg = 0.7, chests = 30 }
-- (a move of the first tier each: a Tanker's and a Healer's own hurt nothing, so theirs is the one anybody can learn)
First.TASTE = {
	moves = {
		fighter = "street_breaker", mage = "little_star", assassin = "shadow_frenzy", ranger = "arrow_shower",
		tanker = "tq_everything_youve_got", healer = "tq_everything_youve_got",
	},
	more = 3, secs = 60, first = 9, -- (its hits, times this; how long it waits for the press; how long the boss's moment waits)
	line = "Your ULTIMATE is awake, just this once. Press G, the big round button!",
	after = "At level 12 your Ultimate is yours to keep.",
}
First.LINES = {
	"Empty the hall and the way on opens.",
	"Red on the floor is where it will hit. Step off, then hit back.",
}

function First.is(HW: any, life: any, rank: number, kind: string): boolean
	if rank ~= 1 or kind ~= "raid" then
		return false
	end
	local counts = HW.state(life).counts
	return type(counts) == "table" and (tonumber(counts.raids) or 0) == 0
end
function First.waves(room: any, players: number): { number }?
	local more = math.max(0, players - 1)
	if room.kind == "boss" then
		return { 2 + more }
	elseif room.index == 1 then
		return { 3 + more, 2 + more }
	end
	return nil
end
function First.line(room: any): string?
	-- (the pup's hall has the pup's own line)
	return if room.kind == "boss" then First.LINES[2] elseif room.index == 1 then First.LINES[1] else nil
end
return First
