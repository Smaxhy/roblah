--[[
	THE FIRST GATE (server/HunterLive/Dungeon): the E-rank Gate of a Hunter who has never cleared one,
	and the first dungeon most players see. Short, clear and kind:
	  hall 1  a few monsters, three times: how a hall works. They have seen you, stand near the way in and come at a run
	          (asleep at the far end of a big hall, the first blow of a life took nine seconds of walking)
	  hall 2  the tame pup (DungeonGoals "pup"): follow it, dig up what it smells, a chest at the end
	  boss    the place's own, two fifths of its Health (a minute, not two or three), two phases, and what red on the floor means
	Always a plain line of rooms, no traps, no twist of the day, no enchanted or raid boss. One line is said as each room wakes.
	Lost, it is offered the same way again; cleared (the life's raids counted), Gates are what they are.

		First.is(HW, life, rank, kind) -> is this one it?
		First.HALLS, .LAYOUT, .GOAL, .PHASES, .BOSS_HP (times TWIST.hp)
		First.TWIST                    the run's one twist: what eases it, said on the way in
		First.waves(room, players)     how many come, and when (nil: as ever)
		First.near(room, count, here)  where they stand in hall 1: { Vector3 }, nil: as ever
		First.line(room)               what is said as the room wakes
		First.after(inst, counts)      the second and third (First.THEN): which turn one of its halls has, and
		                               how the boss is found (returned); every one after that is dealt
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
	more = 5, secs = 60, first = 9, -- (its hits, times this: about a quarter of the boss in one press; how long it waits for the press; how long the boss's moment waits)
	line = "Your ULTIMATE is awake, just this once. Press G, the big round button!",
	after = "Your sixth Gate makes your Ultimate yours to keep.",
}
First.LINES = {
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
		return { 3 + more, 3 + more, 3 + more } -- (they come at a run: two lots were gone in three seconds)
	end
	return nil
end
First.NEAR = 30 -- (studs from you to where they stand: seen at once, and there in two seconds)
function First.near(room: any, count: number, here: { Vector3 }): { Vector3 }?
	local spawns = room.layout and room.layout.spawns
	if room.index ~= 1 or room.kind == "boss" or type(spawns) ~= "table" or #spawns < count then
		return nil
	end
	local from = here[1] or room.layout.near
	if not from then
		return nil
	end
	local list = table.clone(spawns)
	local function off(p: Vector3): number
		local d = (Vector3.new(p.X, from.Y, p.Z) - from).Magnitude
		return if d < 18 then 200 - d else math.abs(d - First.NEAR) -- (never on top of you)
	end
	table.sort(list, function(a: Vector3, b: Vector3): boolean
		return off(a) < off(b)
	end)
	local out = {}
	for i = 1, count do
		out[i] = list[i]
	end
	return out
end
function First.line(room: any): string?
	-- (the first hall has your hands' own lesson, client UI/FirstTips; the pup's hall the pup's own line)
	return if room.kind == "boss" then First.LINES[1] else nil
end
-- THE TWO AFTER IT, by the Gates cleared before: a hall that pays (DungeonTurns), and a boss found at a
-- disadvantage. The best sights come first, while a Hunter is still deciding whether this is fun
First.THEN = {
	{ turn = "runaways", mood = "asleep" }, -- (lights to catch; the first blows are free)
	{ turn = "gilded", mood = "hurt" }, -- (one that bleeds crystals; somebody got here first)
}
function First.after(inst: any, counts: any): string?
	local plan = inst.rank == 1 and type(counts) == "table" and First.THEN[tonumber(counts.raids) or 0]
	if not plan then
		return nil
	end
	local free = nil
	for _, room in inst.rooms do
		if room.turn and not room.turn.boss and not room.turn.slot then
			if room.turn.id == plan.turn then
				return plan.mood
			end
			free = free or room
		end
	end
	if free then
		local k = table.find(inst.turns, free.turn.id)
		free.turn.id = plan.turn
		if k then
			inst.turns[k] = plan.turn
		end
	end
	return plan.mood
end
return First
