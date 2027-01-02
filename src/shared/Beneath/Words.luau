--[[
	WHAT IS SAID UNDER THE WORLD (docs/DUNGEON_BENEATH.md). THE SYSTEM never speaks: it writes, in capitals, in its own
	interface (client/Beneath/Panel). The lines in quotes in the owner's text are word for word.
]]
local Words = {}

Words.NAME, Words.TITLE = "THE SYSTEM", "WORLD ADMINISTRATOR"
Words.THREAT = { "THREAT LEVEL:", "UNDEFINED" }
Words.GUARDIANS = {
	sentinel = { "The Sentinel", "It holds the door" },
	judicator = { "The Judicator", "It draws the line" },
	hollow = { "The Hollow", "It was somebody once" },
	architect = { "The Architect", "It moves the walls" },
}
-- the opening film
Words.FOUND = { "UNREGISTERED ENTITY DETECTED.", "COMMENCING ASCENSION TRIAL." }
-- the ending
Words.DOWN = { "ADMINISTRATOR DEFEATED.", "EVALUATING SUCCESSION COMPATIBILITY..." }
Words.NO_HEIR = { "COMPATIBILITY INSUFFICIENT.", "RESTORING ADMINISTRATOR." } -- (why it is there again next time)
-- the inheritance
Words.HEIR = { "SUCCESSOR IDENTIFIED.", "AUTHORITY TRANSFERRED.", "THE SYSTEM NOW ANSWERS TO YOU." }

-- the seven things it does in the second phase: what its panel writes, and how it is answered (one short line, said once)
Words.POWERS = {
	authority = { "AUTHORITY: GRAVITY REVOKED", "You're falling up! Steer onto the slabs that hang there." },
	nullify = { "NULLIFICATION: SKILLS SUSPENDED", "The gray ring shuts your skills off. Get out of it, or fight with plain blows." },
	execution = { "EXECUTION PROTOCOL", "Blades come down on every lit line. Stand between them." },
	fracture = { "SPATIAL FRACTURE", "Cracked slabs fall. Jump to one that isn't cracked." },
	replicate = { "REPLICATION: FAILED ENTRANTS RESTORED", "Copies of Hunters who lost here. Each one misses a move: strike then." },
	correct = { "CORRECTION: ERROR FOUND", "It puts back what was broken. Strike the thread it pulls on and it stops." },
	command = { "ABSOLUTE COMMAND: HOLD", "Everything stops in the air. When it turns to you, it flies. Move!" },
}
-- it has seen a move too often
Words.LEARNED = "PATTERN RECOGNIZED: %s. COUNTERMEASURE ACTIVE."
-- at a fifth of its Health
Words.FAILURE = { "INTEGRITY: 20%", "SYSTEM FAILURE", "CANNOT... CORRECT..." }
Words.SPHERE = { "FINAL DIRECTIVE: DELETE ALL", "It's making one last thing. Break the core before it lets go!" }

-- the hidden quest: what is written in the middle of a Gate, and again as its boss comes
Words.QUEST = { "HIDDEN QUEST RECEIVED", "Bring down this Gate's boss. Then look behind it." }
Words.QUEST_BOSS = { "HIDDEN QUEST: THE LAST STEP", "Bring it down, and the way opens." }
-- the way in
Words.NO_EXIT = "The way out is gone."
Words.GOAL = { "Find the way out", "Something is coming out of the wall", "Go down, or wait for the way out" }
Words.GATE = "Something behind the wall is moving."
Words.BACK = "The stone goes still, and the way out is there again. Like nothing happened."

-- what it leaves
Words.PLAYER_TITLE = "Uncorrected" -- the title, for everybody who brought it down
Words.MATERIAL = "Admin Core Shard"

return Words
