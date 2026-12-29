--[[
	THE NIGHT CARNIVAL'S TWO GATES (BitLeveling, ORIGINAL GAME CONTENT; Carnival.luau): the maze of doors and
	the ring where the Last Guest waits. Only a grown Hunter with a licence is ever offered them, and there is
	always another answer on the card. StoryDungeons' shape (the comment at its top); Spec merges `gates` into
	pack.storyDungeons, and CarnivalDeck asks `boss(rank)` for the fight's end boss.

	══ THE LINK WITH THE CARNIVAL DUNGEON TYPE ══ this block, and nothing else:
	when DungeonTypes knows a type with this id, both Gates are walked there, with its own boss at the end, and
	(once its monsters are named in KINDS) its own monsters in the halls. Until then they borrow the Toy Box
	and the Mirror Halls, and the puppets that live there. ]]

local Types = require(script.Parent:WaitForChild("DungeonTypes")) :: any
local TYPE = "carnival"
local KINDS = {
	-- (hall = the kinds that stand in it; boss = the kind that stands for the boss: Monsters.DEFS ids)
	maze = { hall = { "stringed_soldier", "jester_doll" }, boss = "string_witch", theme = "mirror" },
	last = { hall = { "ballet_doll", "doll_archer", "jester_doll" }, boss = "puppet_keeper", theme = "toybox" },
}
-- ══ end of the link ══

local own = Types.byId[TYPE]
local G: any = { TYPE = TYPE, own = own ~= nil }

-- the end boss of a rank's fight there: the type's own, or nil (CarnivalDeck has a list for that)
function G.boss(rank: number): string?
	return if own then Types.bossFor(TYPE, rank) else nil
end

local function gate(at: string, title: string, boss: { any }, hall: string, last: string, b: any): any
	local function say(list: { any }): any
		local out = {}
		for i, l in list do
			out[i] = { who = l[1], line = l[2], tone = if l[1] == "{boss}" then "boss" elseif string.sub(l[1], 1, 5) == "{ally" then "party" else nil }
		end
		return out
	end
	local k = KINDS[at]
	return {
		theme = if own then TYPE else k.theme, title = title, bossName = boss[1], bossTitle = boss[2],
		bossKind = if own and own.boss and at == "last" then own.boss.kind else k.boss, bossScale = boss[3],
		rooms = { { name = hall, kinds = k.hall, count = 7 }, { name = last } },
		beats = {
			enter = say(b.enter), room = { [1] = say(b.room) }, cleared = { [1] = say(b.cleared) }, boss = say(b.boss),
			phase = { [2] = say(b.phase) }, won = say(b.won), lost = say(b.lost), fled = say(b.fled),
		},
	}
end

G.gates = {
	cv_maze = gate("maze", "A Hall Of Almosts", { "The Usher", "It shows everybody to the wrong door", 2.4 }, "The Corridor Of Doors", "The Door With No Handle", {
		enter = { { "Sen", "All the handles are on your side! Remember that when it asks you nicely!" }, { "{ally}", "This one says TIME OFF. This one says TIME OFF, BUT MORE." } },
		room = { { "{ally}", "The coats are walking about. There's nobody in the coats." } },
		cleared = { { "{ally}", "I counted nineteen doors. {you}, there were eighteen." } },
		boss = { { "{boss}", "This way, please. This way, please. This way, please." } },
		phase = { { "{boss}", "*every door in the hall slams, and opens again a little further off*" }, { "{ally}", "It's moving the way out! Stay by the open one!" } },
		won = { { "{ally}", "They're coming out. Look. They're all holding their own coats." } },
		lost = { { "Sen", "I've got your collar. That's right. This door. THIS door." } },
		fled = { { "Sen", "Out! You've seen it now. You can draw it from here." } },
	}),
	cv_last = gate("last", "The Ring", { "The Last Guest", "It has never once been asked to go home", 3 }, "The Empty Seats", "The Ring", {
		enter = { { "{ally}", "Twelve seats. And one behind the curtain that nobody's painted." }, { "{ally}", "There's tea out. It's still warm. I don't like that at all." } },
		room = { { "{ally}", "They're clapping. {you}, they're clapping at US." } },
		cleared = { { "{ally}", "Quiet now. You can hear the lamps." } },
		boss = { { "{boss}", "You came! Everybody goes home. You'll stay, won't you? Say yes." } },
		phase = { { "{boss}", "*the mask splits, and three eyes open behind it*" }, { "{boss}", "Say it. Say it. It's such a little word." } },
		won = { { "{boss}", "...Nobody ever stayed to the end before." }, { "{ally}", "It's bowing. {you}, let it. Let it finish." } },
		lost = { { "{ally}", "Give it something! Anything! Throw it your badge!" } },
		fled = { { "{ally}", "Leave the badge! It wants something to hold. Go, go!" } },
	}),
}

return G
