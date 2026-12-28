--[[
	YOUR OWN ANIMATIONS, SOUNDS, PICTURES AND PARTICLES FOR THE MONARCH INVASION (BitLeveling).

	This is the only file you need to touch. Every line is empty (nil), and an empty line uses the
	game's own. Put a number between the quotes and that one is used instead, everywhere, for everybody:

		clash1 = "rbxassetid://1234567890",

	  sounds and pictures   an id you uploaded or are allowed to use: "rbxassetid://..."
	  animations            made for an R6 body (Head, Torso, two arms, two legs), looped or not
	  particles             the NAME of something you put in ReplicatedStorage > InvasionFx in Studio: a
	                        ParticleEmitter, a Beam, or an Attachment full of them. It is copied each time
	  on                    a function of your own, called at that moment. It never stops the event: if it
	                        breaks, the game says so once in the output and goes on

	A wrong id never breaks anything: every screen asks for all of them as the warning starts, a minute before
	they are needed, says once in the output which one didn't come, and plays the game's own in its place. The shots of the scene and their times: docs/MONARCH_INVASION.md, "The scene".
]]

return {
	-- ── PICTURES IN THE SKY ──
	sky = {
		crack = nil, -- the tear itself: a wide picture with clear edges
		glitch = nil, -- the flicker laid over it now and then
		letters = nil, -- the great letters: a picture with your words, in place of the game's own
	},

	-- ── SOUNDS ──
	sounds = {
		warning = nil, -- the sky cracks
		tear = nil, -- it goes on humming until the Monarch is gone (looped)
		gate = nil, -- a Gate opens in the sky
		drop = nil, -- something heavy lands
		arrival = nil, -- the Monarch lands
		hit = nil, -- your blow on it
		bigHit = nil, -- your heavy blow on it
		walk = nil, -- the scene: footsteps of two
		vanish = nil, -- the scene: both are gone in a step
		clash = nil, -- the scene: weapons meet
		secondForm = nil, -- the scene: what was under the armor
		fall = nil, -- it is beaten
		music1 = nil, -- under the first form (looped)
		music2 = nil, -- under the second form (looped)
	},

	-- ── ANIMATIONS of the player in the scene (R6) ──
	anims = {
		walkIn = nil, -- walking toward the Monarch, weapon low
		blitz = nil, -- the step nobody can follow
		clash1 = nil, -- the first blow
		clash2 = nil, -- the second
		clash3 = nil, -- the last: the weapons lock
		thrown = nil, -- thrown back, landing on their feet
		roar = nil, -- the player's own power breaks out
	},

	-- ── PARTICLES (names in ReplicatedStorage > InvasionFx) ──
	particles = {
		aura1 = nil, -- round the Monarch, first form
		aura2 = nil, -- round the Monarch, second form
		playerAura = nil, -- round the player in the scene
		impact = nil, -- where a blow lands on the Monarch
		clash = nil, -- where the weapons meet
		landing = nil, -- under the Monarch as it lands
		smoke = nil, -- over a ruin
	},

	-- ── YOUR OWN FUNCTIONS ──
	on = {
		-- state(name, info): "warning", "waves", "hush", "arrival", "stage1", "scene", "stage2", "ending", "idle"
		-- on the server info is the event; on a screen it is what the server sent
		state = nil,
		-- sceneShot(name, seconds, rig): each shot of the scene as it starts. rig = { lead = Model, monarch = Model }
		sceneShot = nil,
		-- hit(at, share, mine): a blow on the Monarch; share: how much of its Health it took
		hit = nil,
	},
}
