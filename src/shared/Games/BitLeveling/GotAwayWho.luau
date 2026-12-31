--[[
	THE ONE THAT GOT AWAY: who they are (BitLeveling, ORIGINAL). Twelve of them; a life has one (GotAway.of).
	Each is a body of the game's own monsters made its own (tools/blender/mk_gotaway.py: Hunter/GotAwayPack),
	with a temper, a voice or none, one thing everybody remembers about it, and its own way of fighting.

	A MOVE is { id, pose, say?, beats, open? }: pose is the body's (client/MonsterAnim: BossMotion), open the seconds
	it stands open afterwards. A BEAT is one mark on the floor, t seconds into the move, that lands `after` later:
		L line   len, w        from it towards you (at = "cross": through you, both ways)
		C cone   r, angle      in front of it
		O circle r             at = "me" | "you" | "lead" (where you're going) | "front" (off studs ahead) | "spot" (off studs from
		                       you, at `turn`) | "each" (one at everybody's feet)
		R ring   r, inner      around it: the middle is safe
	and: turn (degrees), hit (times a blow, 1), go = "run" (it goes down the line) | "leap" (it lands there) | "behind" (it
	is behind you before it marks) | "back" (away from you), rep/every (again and again), same (the same mark once
	more), low (a ring to jump over isn't a thing here: it is a gap to stand in).
	Nothing here knows how strong a Hunter is: a blow is the Gate's own (server/HunterLive/GotAway).

	lines: what it says or, when it has no voice, what you see. {it} its name, {thing} what it took, {you} the Hunter.
]]
local Who = {}

local function mix(a: any, x: any?): any
	for k, v in x or {} do
		a[k] = v
	end
	return a
end
local function L(t: number, len: number, w: number, after: number, x: any?): any
	return mix({ t = t, shape = "line", len = len, w = w, after = after, at = "me" }, x)
end
local function C(t: number, r: number, angle: number, after: number, x: any?): any
	return mix({ t = t, shape = "cone", r = r, angle = angle, after = after, at = "me" }, x)
end
local function O(t: number, at: string, r: number, after: number, x: any?): any
	return mix({ t = t, shape = "circle", at = at, r = r, after = after }, x)
end
local function R(t: number, r: number, inner: number, after: number, x: any?): any
	return mix({ t = t, shape = "ring", at = "me", r = r, inner = inner, after = after }, x)
end
local function M(id: string, pose: string, beats: { any }, x: any?): any
	return mix({ id = id, pose = pose, beats = beats }, x)
end

Who.LIST = {
	-- ── patient, and never a sound but the chain ──
	{
		id = "latchkey", kind = "ga_latchkey", name = "Latchkey", title = "The Wolf at Your Door", size = { 1.75, 1.95, 2.2, 2.7 },
		temper = "Patient", sound = "chain.clink",
		known = "You hear the chain before you see the wolf.",
		child = "A wolf as tall as a bus, with one white eye and a door chain round its neck.", mark = "one white eye",
		c = { 92, 104, 128 }, a = { 232, 186, 70 }, eye = { 240, 244, 250 },
		see = {
			come = "A chain drags over the stone. Something has been waiting for you to finish.",
			dodge = "It lowers its head. It's going to jump: dodge to the side!",
			guard = "The chain swings wide. Guard, and face it!",
			hurt = "Latchkey tilts its head. It didn't expect that.",
			take = "It takes {thing}, and hangs it on its chain.",
			go = "It looks back once, with the white eye. Then only the chain, going away.",
			sign = "Deep marks down the wall, and a long scratch where a chain was dragged.",
			flag = "A guild's flag, torn off low down. Wolf high.",
			left = { "Nurse Obi", "It walked round me for an hour. It was waiting for somebody else." },
			watch = "It sat in that doorway the whole time.", tip = "It runs at you twice. Everybody relaxes after the first one. Don't.",
			strike = "A chain, behind you.",
			away = "Latchkey backs into the dark, one step at a time, never turning round.",
			den = "Every door it ever scratched at is in here. One of them is yours.",
			two = "It drags the red door off its back and stands behind it.",
			three = "The chain comes off. It isn't waiting any more.",
			down = "Latchkey lies down at your feet. The padlock on its neck is rusted shut.",
		},
		third = { text = "Open the padlock", done = "The lock falls off. Under it the fur has never grown. Latchkey leans on you once, hard, and goes out by the door you came in by." },
		dodge = M("lunge", "charge", { L(0, 44, 9, 1.6, { go = "run" }) }, { open = 1.6 }),
		guard = M("chain", "sweep", { C(0, 19, 150, 1.15), C(0.95, 19, 150, 0.95, { hit = 0.8 }) }, { open = 1 }),
		e = {
			M("back", "talons", { O(0, "me", 8, 0.7, { hit = 0.6 }), C(0.8, 16, 100, 1.1, { go = "behind" }) }, { open = 1.2 }),
		},
		d = {
			M("twice", "charge", { L(0, 44, 9, 1.35, { go = "run" }), L(2.1, 44, 9, 1.1, { go = "run" }) }, { open = 1.5 }),
			M("back", "talons", { C(0.3, 17, 110, 1, { go = "behind" }), C(1.6, 17, 110, 0.9, { go = "behind" }) }, { open = 1.3 }),
		},
		den = {
			{ M("lock", "ring", { O(0, "you", 9, 1.2), O(0.9, "you", 9, 1.1), O(1.8, "you", 9, 1) }, { open = 1.2 }) },
			{ M("door", "slam", { R(0, 30, 9, 1.4), O(1.2, "me", 11, 1.1), C(2.4, 24, 120, 1) }, { open = 1.8 }), M("doors", "charge", { L(0, 50, 8, 1.2, { turn = -24 }), L(0.35, 50, 8, 1.2, { turn = 24 }), L(0.9, 50, 9, 1.2, { go = "run" }) }, { open = 1.4 }) },
			{ M("hunt", "charge", { L(0, 46, 9, 1.05, { go = "run" }), L(1.6, 46, 9, 0.95, { go = "run" }), L(3.1, 46, 9, 0.9, { go = "run" }), C(4.5, 20, 160, 1) }, { open = 2.2 }) },
		},
		answers = {
			far = { see = "Latchkey throws its chain. It can reach you there now.", move = M("throw", "stones", { L(0, 78, 6, 1.15), L(1, 78, 6, 1), O(2, "you", 8, 1) }, { open = 1.2 }) },
			dodge = { see = "Latchkey jumps short, and watches which way you go.", move = M("short", "charge", { L(0, 20, 9, 1, { go = "run" }), L(1.25, 40, 11, 0.95, { go = "run" }) }, { open = 1.6 }) },
			guard = { see = "The chain goes round your guard: get out from under it!", move = M("hook", "ring", { O(0, "you", 11, 1.25, { hit = 1.15 }), R(1.6, 26, 8, 1.1) }, { open = 1.4 }) },
			friends = { see = "Latchkey counts you all. One mark for everybody.", move = M("all", "spin", { O(0, "each", 9, 1.25), O(1.2, "each", 9, 1.1), R(2.5, 28, 9, 1.1) }, { open = 1.5 }) },
		},
	},
	-- ── counts out loud, and always goes on three ──
	{
		id = "threecount", kind = "ga_threecount", name = "Old Threecount", title = "Always on Three", size = { 1.25, 1.4, 1.55, 1.9 },
		temper = "Proud", voice = "deep", sound = "boss.growl",
		known = "He counts to three, out loud, every time. On three he comes.",
		child = "A bull standing up like a man, with one horn broken and three white stripes down his face.", mark = "three white stripes",
		c = { 40, 62, 118 }, a = { 214, 168, 78 }, eye = { 255, 190, 80 },
		see = {
			come = "ONE. TWO. THREE.", dodge = "One. Two... (He comes on three. Dodge to the side!)", guard = "Stand! (He swings his flag. Guard, and face him!)",
			hurt = "Hm! Again. From one.", take = "I take one. You took one. That is two.", go = "We are at two, little Hunter. I'll be back for three.",
			sign = "Three marks on the wall, side by side. Somebody has been counting.", flag = "A guild's flag with three stripes painted over the badge.",
			left = { "Porter Gus", "He said one. He said two. Then he looked at me and said, no, not you." },
			watch = "He holds up one finger, and puts it away again.", tip = "He swings on one and on two. On three he hits the floor in front of him. Be behind him by then.",
			strike = "One.", away = "Two! That was two! Three is for my hall.",
			den = "THREE. Come in, then.", two = "He pulls the bell off his back. Now the whole hall counts.", three = "No more counting!",
			down = "Old Threecount is down on one knee. He is whispering: one. two. one. two.",
		},
		third = { text = "Say \"three\" with him", done = "You say it together. He laughs until the bell rings. \"Done,\" he says. \"Nobody ever stayed for three.\" And he walks out, not counting." },
		dodge = M("three", "charge", { O(0, "me", 9, 0.8, { hit = 0.5, say = "One." }), O(0.8, "me", 9, 0.8, { hit = 0.5, say = "Two." }), L(1.2, 52, 11, 1.4, { go = "run", say = "Three!" }) }, { open = 1.8 }),
		guard = M("flag", "sweep", { C(0, 20, 160, 1.2) }, { open = 1.2 }),
		e = { M("stamp", "slam", { O(0, "me", 13, 1.2), R(1.1, 26, 13, 1.1, { hit = 0.8 }) }, { open = 1.4 }) },
		d = {
			M("flags", "cross", { C(0, 20, 160, 1.05, { say = "One!" }), C(0.9, 20, 160, 0.95, { say = "Two!" }), O(1.9, "front", 12, 1.1, { off = 10, hit = 1.2, say = "Three!" }) }, { open = 1.6 }),
			M("three2", "charge", { L(0, 50, 11, 1.2, { go = "run", say = "One!" }), L(1.9, 50, 11, 1.05, { go = "run", say = "Two!" }), L(3.6, 50, 11, 1, { go = "run", say = "Three!" }) }, { open = 2 }),
		},
		den = {
			{ M("stamp3", "slam", { O(0, "me", 13, 1, { say = "One." }), R(0.9, 26, 13, 1, { say = "Two." }), R(1.8, 40, 26, 1, { say = "Three." }) }, { open = 1.6 }) },
			{ M("bell", "nova", { R(0, 42, 28, 1.2), R(0.8, 28, 14, 1.2), O(1.6, "me", 14, 1.2) }, { open = 1.8 }), M("bells", "stones", { O(0, "each", 10, 1.3), O(0.9, "each", 10, 1.2), O(1.8, "each", 10, 1.1) }, { open = 1.2 }) },
			{ M("rush", "charge", { L(0, 54, 12, 1, { go = "run" }), L(1.6, 54, 12, 0.95, { go = "run" }), O(3, "me", 17, 1.05) }, { open = 2.4 }) },
		},
		answers = {
			far = { see = "Too far to count? Then I count while I run.", move = M("run3", "charge", { L(0, 70, 11, 1.1, { go = "run", say = "One-two-three!" }), C(1.8, 20, 150, 0.95) }, { open = 1.6 }) },
			dodge = { see = "You move on three. So I go on TWO.", move = M("two", "charge", { O(0, "me", 9, 0.8, { hit = 0.5, say = "One." }), L(0.8, 52, 13, 1, { go = "run", say = "Two!" }) }, { open = 2 }) },
			guard = { see = "A shield? I hit the floor under it.", move = M("under", "fault", { L(0, 46, 9, 1.2, { hit = 1.15 }), L(0.3, 46, 9, 1.2, { turn = -28 }), L(0.6, 46, 9, 1.2, { turn = 28 }) }, { open = 1.5 }) },
			friends = { see = "One of you. Two of you. I can count friends, too.", move = M("each3", "stones", { O(0, "each", 10, 1.2, { say = "One." }), O(1, "each", 10, 1.1, { say = "Two." }), O(2, "each", 12, 1.1, { say = "Three." }) }, { open = 1.4 }) },
		},
	},
	-- ── terribly polite, and takes everything ──
	{
		id = "thankyou", kind = "ga_thankyou", name = "Mister Thankyou", title = "Never Leaves Empty-Handed", size = { 1.25, 1.4, 1.55, 1.9 },
		temper = "Polite", voice = "soft", sound = "boss.growl",
		known = "He says thank you for things you didn't give him.",
		child = "A troll in a top hat, with a sack over his shoulder. He lifts the hat to you.", mark = "a top hat",
		c = { 96, 58, 104 }, a = { 222, 178, 70 }, eye = { 250, 236, 190 },
		see = {
			come = "Oh! I do beg your pardon. Are you finished with all this?", dodge = "Coming through! Mind yourself! (Dodge to the side!)", guard = "Allow me. (He swings the sack. Guard, and face him!)",
			hurt = "Ouch! Well done. No, really.", take = "Is this for me? {thing}? You shouldn't have.", go = "Thank you. Thank you so much. Until next time!",
			sign = "A neat row of nails in the wall. Everything that hung there is gone.", flag = "Only the corner of a flag is left, folded, with a thank-you note.",
			left = { "Old Marta", "He took my boots. He said thank you. Then he asked my shoe size, for a friend." },
			watch = "He lifts his hat to you. He is carrying a lamp post.", tip = "\"May I?\" is a grab. \"Thank you\" is a slam. Don't stand in front of him for either.",
			strike = "Good evening! Don't get up.", away = "What a lovely visit. I'll see myself out.",
			den = "You came! And you brought more things!", two = "He lifts his hat and takes a street lamp off his back.", three = "I have been VERY polite!",
			down = "Mister Thankyou sits on his sack, holding it shut. \"Please,\" he says. He has never said that one before.",
		},
		third = { text = "Ask for it back, nicely", done = "\"May I have it back, please?\" Nobody ever asked him. He gives you your thing, and then the next one, and the next, and at the bottom of the sack he stops crying. Every owner gets a parcel that week." },
		dodge = M("rush", "charge", { L(0, 46, 11, 1.6, { go = "run" }) }, { open = 1.8 }),
		guard = M("sack", "sweep", { C(0, 20, 170, 1.2) }, { open = 1.2 }),
		e = { M("things", "stones", { O(0, "lead", 8, 1.2, { hit = 0.8 }), O(0.7, "lead", 8, 1.2, { hit = 0.8 }), O(1.4, "you", 8, 1.2, { hit = 0.8 }) }, { open = 1.2 }) },
		d = {
			M("grab", "slam", { C(0, 15, 70, 0.95, { say = "May I?" }), O(1.3, "front", 12, 1.1, { off = 9, say = "Thank you!" }) }, { open = 1.5 }),
			M("things5", "stones", { O(0, "lead", 8, 1.1, { rep = 5, every = 0.5, hit = 0.8 }) }, { open = 1.3 }),
		},
		den = {
			{ M("bow", "slam", { O(0.2, "you", 14, 1.4, { go = "leap", say = "After you!" }), R(1.9, 28, 12, 1) }, { open = 1.8 }) },
			{ M("lamp", "sweep", { C(0, 27, 120, 1.15), C(1, 27, 120, 1), O(2.1, "front", 14, 1.1, { off = 14 }) }, { open = 1.6 }), M("empty", "summon", { O(0, "spot", 8, 1.3, { off = 13, fan = 6 }), O(1.1, "you", 10, 1.1) }, { open = 1.4 }) },
			{ M("rude", "cross", { C(0, 21, 170, 0.9), C(0.8, 21, 170, 0.85), O(1.6, "me", 17, 1), L(2.8, 48, 12, 1, { go = "run" }) }, { open = 2.4 }) },
		},
		answers = {
			far = { see = "Oh, you like to throw things? So do I.", move = M("return", "stones", { O(0, "lead", 9, 1), O(0.45, "you", 9, 1), O(0.9, "lead", 9, 1), L(1.8, 70, 7, 1.05) }, { open = 1.4 }) },
			dodge = { see = "Left, or right? I'll leave something on both.", move = M("both", "stones", { O(0, "spot", 9, 1.1, { off = 12, turn = 90 }), O(0, "spot", 9, 1.1, { off = 12, turn = -90 }), L(0.5, 46, 9, 1.2, { go = "run" }) }, { open = 1.6 }) },
			guard = { see = "What a good shield! I'll take it from above.", move = M("above", "slam", { O(0, "you", 13, 1.3, { go = "leap", hit = 1.15 }), O(1.8, "me", 15, 1) }, { open = 1.8 }) },
			friends = { see = "Guests! There's something for everybody.", move = M("gifts", "stones", { O(0, "each", 9, 1.2), O(0.8, "each", 9, 1.1), C(2, 24, 200, 1.1) }, { open = 1.5 }) },
		},
	},
	-- ── busy, hums while she works, and cuts in straight lines ──
	{
		id = "shears", kind = "ga_shears", name = "Auntie Shears", title = "She Only Wants It to Fit", size = { 1.45, 1.6, 1.8, 2.2 },
		temper = "Fussy", voice = "thin", sound = "metal.clang",
		known = "She hums while she measures you.",
		child = "A pale insect as big as a house, in round glasses, with a tape measure round her neck. She is humming.", mark = "round glasses",
		c = { 226, 224, 208 }, a = { 150, 96, 176 }, eye = { 200, 240, 210 },
		see = {
			come = "Hm-hm-hmm. Stand still, dear. Arms out.", dodge = "One long cut, down the middle! (Dodge to the side!)", guard = "And across the shoulders! (Guard, and face her!)",
			hurt = "Don't fidget!", take = "{thing}. Yes. That will go on the collar.", go = "I have your size now, dear. I'll make you something.",
			sign = "Long clean cuts in the wall, all the same length. Somebody has pinned a paper tape beside them.", flag = "A guild's flag, cut up neatly along a chalk line.",
			left = { "Apprentice Wen", "She measured me and said I was too short. I've never been so happy." },
			watch = "She looks at you along her tape, and writes it down.", tip = "All her cuts cross where you stand. So don't stand there.",
			strike = "Second fitting, dear!", away = "Hm! Let it out at the elbows. I'll be back.",
			den = "There you are. It's nearly finished. Come and try it on.", two = "She opens a second pair of blades. The humming gets faster.", three = "Hold STILL!",
			down = "Auntie Shears's glasses have come off. She feels about for them, humming, very small.",
		},
		third = { text = "Give her glasses back", done = "She puts them on and looks at what she has made: a coat, your size, all the banners in one. \"It was a present,\" she says. She cuts the last thread, puts it round you, and goes." },
		dodge = M("cut", "talons", { L(0, 46, 8, 1.6, { go = "run" }) }, { open = 1.5 }),
		guard = M("across", "cross", { C(0, 19, 140, 1.15), C(0.9, 19, 140, 0.95, { hit = 0.8 }) }, { open = 1 }),
		e = { M("pattern", "prism", { L(0, 44, 6, 1.4, { at = "cross", turn = 45, hit = 0.9 }), L(0, 44, 6, 1.4, { at = "cross", turn = -45, hit = 0.9 }) }, { open = 1.2 }) },
		d = {
			M("pattern2", "prism", { L(0, 48, 6, 1.2, { at = "cross", turn = 45 }), L(0, 48, 6, 1.2, { at = "cross", turn = -45 }), L(1.1, 48, 6, 1.1, { at = "cross" }), L(1.1, 48, 6, 1.1, { at = "cross", turn = 90 }) }, { open = 1.3 }),
			M("needles", "stones", { O(0, "lead", 6, 1, { rep = 6, every = 0.35, hit = 0.7 }) }, { open = 1.2 }),
		},
		den = {
			{ M("seams", "light", { L(0, 60, 7, 1.3, { side = 13 }), L(0, 60, 7, 1.3, { side = -13 }), L(0.9, 60, 7, 1.2) }, { open = 1.3 }) },
			{ M("scissors", "cross", { L(0, 46, 9, 1.15, { turn = 32 }), L(0, 46, 9, 1.15, { turn = -32 }), L(1, 50, 10, 1.05, { go = "run" }), C(2.4, 20, 180, 0.95) }, { open = 1.6 }), M("needles9", "stones", { O(0, "lead", 6, 0.95, { rep = 9, every = 0.3, hit = 0.7 }) }, { open = 1.4 }) },
			{ M("still", "spin", { O(0, "me", 15, 1), R(0.9, 30, 14, 1), L(1.9, 50, 8, 1, { at = "cross", turn = 45 }), L(1.9, 50, 8, 1, { at = "cross", turn = -45 }) }, { open = 2.2 }) },
		},
		answers = {
			far = { see = "Too far for my scissors. Not for my thread.", move = M("thread", "light", { L(0, 80, 5, 1.05), L(0.7, 80, 5, 1, { turn = 8 }), L(1.4, 80, 5, 0.95) }, { open = 1.3 }) },
			dodge = { see = "You always step sideways. So she cuts beside you.", move = M("beside", "prism", { L(0, 56, 7, 1.15, { side = 10 }), L(0, 56, 7, 1.15, { side = -10 }), O(1, "you", 9, 1.05) }, { open = 1.5 }) },
			guard = { see = "She pins the guard, and cuts behind it.", move = M("pin", "talons", { L(0, 30, 6, 0.95, { hit = 0.7 }), C(1.1, 17, 120, 1.05, { go = "behind", hit = 1.15 }) }, { open = 1.5 }) },
			friends = { see = "A whole family to dress! One cut each.", move = M("family", "stones", { O(0, "each", 8, 1.15), O(0.8, "each", 8, 1.05), O(1.6, "each", 8, 1) }, { open = 1.4 }) },
		},
	},
	-- ── repeats you, a little wrong ──
	{
		id = "sayagain", kind = "ga_sayagain", name = "Sayagain", title = "It Heard You the First Time", size = { 1.45, 1.6, 1.8, 2.2 },
		temper = "Curious", voice = "echo", sound = "wing.flap",
		known = "It says the last thing somebody said, in their voice.",
		child = "A black bird as big as a van, one eye tied up with a bandage. It says your name in your mother's voice.", mark = "a bandaged eye",
		c = { 40, 38, 56 }, a = { 214, 160, 62 }, eye = { 255, 214, 90 },
		see = {
			come = "\"Is it over?\" says somebody. It's your voice. You didn't say it.", dodge = "\"Look out!\" says the bird. (It dives. Dodge to the side!)", guard = "\"Look out!\" it says again. (The wings. Guard, and face it!)",
			hurt = "\"Ow,\" says the bird, thinking about it. \"Ow. Ow. Ow.\"", take = "\"Give it back!\" it says, before you can. It has {thing}.", go = "\"Come back here!\" it calls, in your voice, going up and up.",
			sign = "Claw marks round a hole in the wall. Somebody has whispered in it. It whispers back.", flag = "A flag in strips, woven into half a nest.",
			left = { "Guard Pell", "It said my wake-up call, in my sergeant's voice. I stood up. It just wanted to see me do it." },
			watch = "\"What was that?\" it asks you, in your own voice.", tip = "It dives down the same line twice. Step off that line, and stay off.",
			strike = "\"Did you hear that?\" says your own voice, over your head.", away = "\"We won!\" shouts the bird, in your voice, and flies off with it.",
			den = "All the voices it ever took, all at once. Then yours, very quiet: \"Hello?\"", two = "The horns on its back start to play. Everything comes twice now.", three = "It stops talking. That is worse.",
			down = "Sayagain opens its beak and nothing comes. Then, small: \"Sorry?\" You don't know whose voice that was.",
		},
		third = { text = "Teach it a word of its own", done = "\"Hello,\" you say. \"I'm {you}.\" It thinks for a long time. \"Hello,\" it says, in a voice nobody has ever heard before. \"I'm me.\" It says it all the way up into the sky." },
		dodge = M("dive", "charge", { L(0, 56, 9, 1.6, { go = "run" }) }, { open = 1.5 }),
		guard = M("wings", "sweep", { C(0, 21, 150, 1.15), C(1.1, 21, 150, 1, { same = true, hit = 0.8 }) }, { open = 1.1 }),
		e = { M("again", "stones", { O(0, "you", 10, 1.3), O(1.3, "you", 10, 1.2, { same = true }) }, { open = 1.4 }) },
		d = {
			M("dive2", "charge", { L(0, 56, 9, 1.25, { go = "run" }), L(1.6, 56, 9, 1.1, { same = true, hit = 0.9 }) }, { open = 1.5 }),
			M("feathers", "talons", { O(0, "lead", 7, 1.1, { rep = 5, every = 0.4, hit = 0.75 }) }, { open = 1.3 }),
		},
		den = {
			{ M("shout", "light", { C(0, 36, 55, 1.3), C(1.4, 36, 55, 1.05, { same = true }) }, { open = 1.4 }) },
			{ M("record", "spin", { R(0, 30, 11, 1.25), O(1, "me", 12, 1.15), R(2, 30, 11, 1.05), O(3, "me", 12, 1) }, { open = 1.8 }), M("echoes", "stones", { O(0, "each", 9, 1.2), O(0.9, "each", 9, 1.2), O(2.1, "each", 9, 1, { same = true }) }, { open = 1.3 }) },
			{ M("quiet", "charge", { L(0, 58, 10, 1, { go = "run" }), L(1.5, 58, 10, 0.95, { go = "run" }), L(3, 58, 10, 0.9, { go = "run" }), O(4.4, "you", 13, 1.1, { go = "leap" }) }, { open = 2.4 }) },
		},
		answers = {
			far = { see = "\"Over here!\" It has learned to answer from far away.", move = M("reply", "light", { L(0, 82, 8, 1.1), L(1.1, 82, 8, 0.95, { same = true }), L(2, 82, 8, 1) }, { open = 1.3 }) },
			dodge = { see = "It says \"dodge\" before you do. It waits for you to stop.", move = M("wait", "charge", { O(0, "you", 8, 0.9, { hit = 0.6 }), L(1, 56, 11, 1, { go = "run" }), L(2.4, 56, 9, 0.95, { same = true }) }, { open = 1.7 }) },
			guard = { see = "\"Clang!\" it says. It goes over your shield now.", move = M("over", "slam", { O(0, "you", 12, 1.25, { go = "leap", hit = 1.15 }), R(1.7, 26, 10, 1) }, { open = 1.6 }) },
			friends = { see = "It calls every one of you, in every other one's voice.", move = M("names", "stones", { O(0, "each", 9, 1.15), O(1.1, "each", 9, 1, { same = true }), O(2, "each", 9, 1) }, { open = 1.4 }) },
		},
	},
	-- ── slow, silent, somebody is home ──
	{
		id = "doorstep", kind = "ga_doorstep", name = "Doorstep", title = "Somebody Is Home", size = { 1.5, 1.65, 1.85, 2.3 },
		temper = "Stubborn", sound = "boss.debris",
		known = "There is a light on in the house on its back. Nobody has ever seen who lives there.",
		child = "A hill that walks, with a little house on top. The light in the window goes on when you look.", mark = "a house with one lit window",
		c = { 118, 128, 92 }, a = { 178, 74, 58 }, eye = { 255, 214, 120 },
		see = {
			come = "The far wall is walking. There's a house on it, and the light is on.", dodge = "It pulls in its head and slides at you. Dodge to the side!", guard = "It swings its whole front round. Guard, and face it!",
			hurt = "In the little house, somebody closes the shutters.", take = "The door of the house opens. {thing} goes in. The door shuts.", go = "It walks away through the wall. In the window, somebody waves.",
			sign = "A wall pushed flat, and four round holes in the floor, each as big as a table.", flag = "A guild's flag, washed, and hung on a line to dry.",
			left = { "Scout Imre", "It stepped over me. Somebody up there said \"Mind the boy.\"" },
			watch = "A light goes on in the window. Somebody looks out.", tip = "It stamps close by first, then farther out, then farther still. Run IN after the first one.",
			strike = "The hall gets darker. There's a lit window where the ceiling was.", away = "The shutters close. The house goes away, slowly, like a boat.",
			den = "It hasn't moved for years. There's a garden. The light goes on for you.", two = "The house shakes. Roof tiles start to come down.", three = "Smoke pours from the chimney. It stands up all the way.",
			down = "Doorstep puts its chin on the ground. The door of the little house is right in front of you now.",
		},
		third = { text = "Knock on the door", done = "An old woman opens it a finger wide. \"You could have knocked the first time,\" she says, and gives you your thing, and a bun. Doorstep gets up, very gently, so nothing spills." },
		dodge = M("slide", "charge", { L(0, 44, 14, 1.8, { go = "run" }) }, { open = 2 }),
		guard = M("front", "sweep", { C(0, 22, 150, 1.3) }, { open = 1.4 }),
		e = { M("stomp", "slam", { O(0, "me", 15, 1.3), R(1.1, 30, 15, 1.2, { hit = 0.8 }) }, { open = 1.6 }) },
		d = {
			M("stomp3", "slam", { O(0, "me", 15, 1.2), R(1, 29, 15, 1.1), R(2, 43, 29, 1.1) }, { open = 1.7 }),
			M("tiles", "stones", { O(0, "each", 8, 1.2), O(0.6, "lead", 8, 1.2), O(1.2, "lead", 8, 1.2), O(1.8, "you", 8, 1.2) }, { open = 1.3 }),
		},
		den = {
			{ M("shell", "spin", { O(0, "me", 18, 1.3), L(1.4, 50, 14, 1.2, { go = "run" }), O(3.1, "me", 18, 1.1) }, { open = 2 }) },
			{ M("roof", "stones", { O(0, "spot", 8, 1.3, { off = 12, fan = 6 }), O(1.2, "you", 9, 1.1), O(2, "spot", 8, 1.1, { off = 12, fan = 5 }) }, { open = 1.5 }), M("yard", "nova", { R(0, 44, 30, 1.2), R(0.9, 30, 16, 1.2), O(1.8, "me", 16, 1.2) }, { open = 1.9 }) },
			{ M("tall", "slam", { O(0, "you", 17, 1.3, { go = "leap" }), R(1.8, 34, 14, 1.05), O(2.9, "me", 16, 1), C(4, 26, 160, 1) }, { open = 2.6 }) },
		},
		answers = {
			far = { see = "The window opens. Somebody up there throws back.", move = M("window", "stones", { O(0, "you", 9, 1, { rep = 4, every = 0.55 }), L(2.6, 80, 9, 1.1) }, { open = 1.6 }) },
			dodge = { see = "It turns while it slides now.", move = M("turn", "charge", { L(0, 30, 14, 1.3, { go = "run" }), L(1.7, 40, 14, 1.05, { go = "run" }) }, { open = 2.1 }) },
			guard = { see = "It sits down on whoever stands still.", move = M("sit", "slam", { O(0, "you", 16, 1.4, { go = "leap", hit = 1.15 }) }, { open = 2 }) },
			friends = { see = "All the shutters open. There's a tile for everybody.", move = M("street", "stones", { O(0, "each", 9, 1.2), O(0.8, "each", 9, 1.1), O(1.6, "each", 9, 1.1), O(2.6, "me", 17, 1.1) }, { open = 1.7 }) },
		},
	},
	-- ── bows before it kills you ──
	{
		id = "sevenlights", kind = "ga_sevenlights", name = "Sevenlights", title = "The Last Candle", size = { 1.15, 1.25, 1.4, 1.7 },
		temper = "Solemn", sound = "bell.ring",
		known = "Seven candles in its antlers. It bows to you before it starts.",
		child = "A white stag with black antlers and seven candles in them, on a hill. It bows to you.", mark = "seven candles",
		c = { 236, 234, 226 }, a = { 255, 186, 92 }, eye = { 255, 220, 150 },
		see = {
			come = "Every lamp in the hall goes out. Seven small ones come in.", dodge = "It bows. Then it runs. Dodge to the side!", guard = "The antlers come round low. Guard, and face it!",
			hurt = "One candle gutters. It lights it again from another.", take = "It lowers its head, and {thing} hangs in its antlers.", go = "It bows. The lamps come back on, one at a time, and it isn't there.",
			sign = "Two long marks on the wall, and under them seven drops of wax in a row.", flag = "A guild's flag with seven neat holes burned in it.",
			left = { "Old Bram", "It bowed to me. I bowed back. I think that's why I'm alive." },
			watch = "Small flames, as high up as a roof. They don't move.", tip = "Seven lights come down round you, and then one on top of you. Wait in the middle, then jump out.",
			strike = "The lamps go out behind you. One. Two. Three.", away = "It bows, lower than last time, and goes.",
			den = "A hundred candles, one for every Hunter. One is new. It has your mark on it.", two = "It shakes its head and the lights come loose.", three = "All but one candle goes out.",
			down = "Sevenlights is on its knees. One candle is still burning, and there's a wind coming.",
		},
		third = { text = "Shield the last candle", done = "You put your hands round it until the wind is past. It looks at you for a long time. Then it lights your mark's candle from its own, and bows, and you see it isn't a threat. It never was. It was a count of who came home." },
		dodge = M("bow", "charge", { L(0.7, 52, 10, 1.5, { go = "run" }) }, { open = 1.7 }),
		guard = M("antlers", "sweep", { C(0, 20, 150, 1.2) }, { open = 1.2 }),
		e = { M("lights3", "light", { O(0, "spot", 7, 1.3, { off = 9, turn = 0 }), O(0.4, "spot", 7, 1.3, { off = 9, turn = 120, keep = true }), O(0.8, "spot", 7, 1.3, { off = 9, turn = 240, keep = true }) }, { open = 1.2 }) },
		d = {
			M("lights7", "light", { O(0, "spot", 7, 1.2, { off = 12, turn = 0, fan = 7, gap = 0.22 }), O(1.7, "you", 9, 1.1) }, { open = 1.4 }),
			M("bow2", "charge", { L(0.5, 54, 10, 1.15, { go = "run" }), C(2.1, 21, 160, 1) }, { open = 1.6 }),
		},
		den = {
			{ M("dark", "eclipse", { R(0, 38, 10, 1.5, { hit = 1.1 }), O(1.6, "me", 11, 1.1) }, { open = 1.6 }) },
			{ M("loose", "light", { O(0, "lead", 7, 1, { rep = 7, every = 0.35, hit = 0.75 }) }, { open = 1.5 }), M("rows", "prism", { L(0, 56, 7, 1.2, { side = 12 }), L(0, 56, 7, 1.2), L(0, 56, 7, 1.2, { side = -12 }), L(1.1, 56, 6, 1.1, { side = 6 }), L(1.1, 56, 6, 1.1, { side = -6 }) }, { open = 1.5 }) },
			{ M("last", "charge", { L(0, 54, 11, 1, { go = "run" }), L(1.6, 54, 11, 0.95, { go = "run" }), R(3, 38, 10, 1.2, { hit = 1.1 }) }, { open = 2.4 }) },
		},
		answers = {
			far = { see = "It lights a candle where you stand. It can do that now.", move = M("where", "light", { O(0, "you", 8, 1, { rep = 5, every = 0.5 }) }, { open = 1.5 }) },
			dodge = { see = "It bows, and doesn't run. It waits for you to dodge first.", move = M("held", "charge", { O(0.3, "me", 9, 0.8, { hit = 0.5 }), L(1.7, 54, 13, 0.95, { go = "run" }) }, { open = 1.9 }) },
			guard = { see = "The light goes through a shield. Stand close to it instead!", move = M("through", "nova", { R(0, 38, 10, 1.4, { hit = 1.15 }), R(1.3, 38, 10, 1.1) }, { open = 1.6 }) },
			friends = { see = "It bows to each of you. A light for everyone.", move = M("bows", "light", { O(0, "each", 8, 1.2), O(0.8, "each", 8, 1.1), O(1.6, "each", 8, 1), C(2.6, 22, 170, 1) }, { open = 1.6 }) },
		},
	},
	-- ── the rain comes first ──
	{
		id = "raincoat", kind = "ga_raincoat", name = "Raincoat", title = "It's Raining Indoors", size = { 1.6, 1.75, 1.95, 2.4 },
		temper = "Cheerful", voice = "croak", sound = "frog.croak",
		known = "It starts to rain indoors. Then you hear the chuckle.",
		child = "It only rains on one street. In the rain sits a toad as big as a truck, in a yellow raincoat.", mark = "a yellow raincoat",
		c = { 60, 142, 132 }, a = { 246, 200, 60 }, eye = { 255, 226, 110 },
		see = {
			come = "It's raining. Indoors. Something under the rain says \"Heh. Heh. Heh.\"", dodge = "Heh! Splash! (It jumps where you stand. Dodge!)", guard = "Heh! Catch! (The tongue. Guard, and face it!)",
			hurt = "Heh? Heh! Good one!", take = "Gulp! {thing} is under the coat now.", go = "Heh heh. Bring a coat next time!",
			sign = "Wet marks as big as doors, up the wall and over the ceiling. It smells of rain.", flag = "A guild's flag, soaking wet, tied up like an umbrella.",
			left = { "Baker Flo", "It laughed, and it put its umbrella over me. Then it sat on my cart." },
			watch = "It is raining in that doorway, and nowhere else.", tip = "It jumps at you three times, and the third splash is the big one. Keep walking.",
			strike = "A drop on your neck. Then another. Heh.", away = "Heh! Puddle! (It jumps in one, and is gone.)",
			den = "It has been raining in here for years. Heh. You brought no coat!", two = "Heh heh HEH. (It lets go of all its umbrellas.)", three = "It isn't laughing any more. The rain gets loud.",
			down = "Raincoat sits in a puddle with its hood torn off. It pulls the coat over its head, but it doesn't reach.",
		},
		third = { text = "Hold the umbrella over it", done = "You stand there a while, the two of you, under one umbrella. \"Heh,\" it says, quite softly. The rain stops. It hasn't stopped in that Gate for forty years." },
		dodge = M("splash", "slam", { O(0, "you", 11, 1.6, { go = "leap" }) }, { open = 1.6 }),
		guard = M("tongue", "sweep", { C(0, 24, 80, 1.1), C(0.95, 24, 80, 0.95, { hit = 0.8 }) }, { open = 1 }),
		e = { M("hops", "slam", { O(0, "you", 9, 1.3, { go = "leap", hit = 0.8 }), O(1.8, "you", 9, 1.2, { go = "leap", hit = 0.8 }) }, { open = 1.5 }) },
		d = {
			M("hops3", "slam", { O(0, "you", 10, 1.15, { go = "leap" }), O(1.6, "you", 10, 1.05, { go = "leap" }), O(3.1, "you", 13, 1.1, { go = "leap" }) }, { open = 1.8 }),
			M("lick", "charge", { L(0, 60, 6, 0.95), L(0.9, 60, 6, 0.9) }, { open = 1.2 }),
		},
		den = {
			{ M("puddles", "stones", { O(0, "spot", 7, 1.2, { off = 11, fan = 5 }), O(1, "you", 13, 1.2, { go = "leap" }) }, { open = 1.6 }) },
			{ M("umbrellas", "spin", { R(0, 32, 12, 1.25), O(0.9, "lead", 7, 1.1, { rep = 4, every = 0.4, hit = 0.75 }), R(3, 32, 12, 1.1) }, { open = 1.6 }), M("flood", "fault", { L(0, 60, 10, 1.2, { turn = -30 }), L(0.3, 60, 10, 1.2), L(0.6, 60, 10, 1.2, { turn = 30 }) }, { open = 1.3 }) },
			{ M("storm", "slam", { O(0, "you", 12, 1, { go = "leap" }), O(1.4, "you", 12, 0.95, { go = "leap" }), O(2.8, "you", 12, 0.9, { go = "leap" }), O(4.3, "you", 19, 1.3, { go = "leap", hit = 1.15 }) }, { open = 2.6 }) },
		},
		answers = {
			far = { see = "Heh! Its tongue got longer.", move = M("long", "charge", { L(0, 84, 7, 1.05), L(0.8, 84, 7, 0.95), L(1.6, 84, 7, 0.95) }, { open = 1.4 }) },
			dodge = { see = "Heh! It jumps where you're GOING.", move = M("ahead", "slam", { O(0, "lead", 12, 1.1, { go = "leap" }), O(1.5, "lead", 12, 1, { go = "leap" }) }, { open = 1.8 }) },
			guard = { see = "Heh! It sits on shields.", move = M("sit", "slam", { O(0, "you", 15, 1.4, { go = "leap", hit = 1.15 }), R(1.9, 28, 12, 1) }, { open = 1.8 }) },
			friends = { see = "Heh! Puddles for everybody!", move = M("all", "stones", { O(0, "each", 9, 1.15), O(0.8, "each", 9, 1.05), O(1.7, "me", 16, 1.1) }, { open = 1.5 }) },
		},
	},
	-- ── fair, formal, and nobody inside ──
	{
		id = "nobody", kind = "ga_nobody", name = "Sir Nobody", title = "Again.", size = { 1.4, 1.55, 1.75, 2.15 },
		temper = "Fair", voice = "hollow", sound = "metal.clang",
		known = "He waits until you are back on your feet. Then he says: Again.",
		child = "An empty suit of armor by the road. The sword beside it isn't touching anything. It salutes.", mark = "no arms, and a sword that floats",
		c = { 150, 168, 196 }, a = { 92, 214, 232 }, eye = { 120, 230, 250 },
		see = {
			come = "An empty suit of armor walks in, and salutes. \"Hunter. A lesson.\"", dodge = "\"The straight blow: step aside.\" (Dodge to the side!)", guard = "\"The wide blow: raise your guard.\" (Guard, and face him!)",
			hurt = "\"Better.\"", take = "\"The loser leaves something.\" He takes {thing}.", go = "\"You are not ready. I will wait.\"",
			sign = "Sword cuts in the wall, each a hand apart, each a little better than the last.", flag = "A guild's flag, cut once, exactly in half.",
			left = { "Squire Tomas", "He beat me eleven times. He said \"again\" ten times, and then he said \"rest.\"" },
			watch = "He salutes you. He has been waiting for his turn.", tip = "Three cuts, and then one on the floor in front of him. Walk round him. He respects that.",
			strike = "\"Hunter. The second lesson.\"", away = "\"Good. The last lesson is at my house.\"",
			den = "\"You came by yourself. That was the first thing I wanted to see.\"", two = "Four more swords rise off his back. \"Again.\"", three = "\"No more lessons.\"",
			down = "The helmet rolls to your feet. It's empty. \"Is there anybody in there?\" it asks. \"I never could look.\"",
		},
		third = { text = "Salute him", done = "You salute, exactly as he taught you. The armor stands up straight, one last time. \"Yes,\" he says. \"There is somebody.\" And he goes looking for the next one who needs a teacher." },
		dodge = M("thrust", "charge", { L(0, 42, 8, 1.6, { go = "run" }) }, { open = 1.6 }),
		guard = M("wide", "sweep", { C(0, 19, 150, 1.1), C(1, 19, 150, 1, { hit = 0.8 }) }, { open = 1.2 }),
		e = { M("three", "cross", { C(0, 18, 110, 1, { hit = 0.7 }), C(0.9, 18, 110, 0.9, { hit = 0.7 }), L(1.8, 38, 8, 1.2, { go = "run" }) }, { open = 1.6 }) },
		d = {
			M("four", "cross", { C(0, 19, 130, 0.95), C(0.85, 19, 130, 0.85), C(1.7, 19, 130, 0.85), O(2.7, "front", 11, 1.05, { off = 9, hit = 1.15 }) }, { open = 1.8 }),
			M("thrust2", "charge", { L(0, 42, 8, 1.1, { go = "run" }), L(1.6, 42, 8, 1, { go = "run" }) }, { open = 1.5 }),
		},
		den = {
			{ M("sword", "stones", { L(0, 60, 6, 1.1), C(1, 20, 160, 1), L(2, 44, 8, 1, { go = "run" }) }, { open = 1.6 }) },
			{ M("five", "prism", { L(0, 64, 6, 1.2, { turn = -30 }), L(0.2, 64, 6, 1.2, { turn = -15 }), L(0.4, 64, 6, 1.2), L(0.6, 64, 6, 1.2, { turn = 15 }), L(0.8, 64, 6, 1.2, { turn = 30 }) }, { open = 1.4 }), M("rain", "summon", { O(0, "each", 7, 1.1), O(0.55, "each", 7, 1.05), O(1.1, "each", 7, 1), C(2.2, 21, 170, 1) }, { open = 1.5 }) },
			{ M("last", "cross", { C(0, 20, 150, 0.85), C(0.75, 20, 150, 0.8), L(1.6, 46, 9, 0.95, { go = "run" }), C(3, 20, 150, 0.8), O(4, "me", 16, 1.1, { hit = 1.15 }) }, { open = 2.6 }) },
		},
		answers = {
			far = { see = "\"You fight from far. Then so does my sword.\"", move = M("fly", "stones", { L(0, 80, 6, 1.05), L(0.8, 80, 6, 0.95), L(1.6, 80, 6, 0.95) }, { open = 1.5 }) },
			dodge = { see = "\"You step aside. I will wait for the step.\"", move = M("feint", "charge", { L(0, 16, 8, 0.8, { hit = 0.6 }), L(1, 44, 12, 0.95, { go = "run" }) }, { open = 1.8 }) },
			guard = { see = "\"Your guard is good. This one goes over it: move.\"", move = M("over", "slam", { O(0, "you", 11, 1.25, { go = "leap", hit = 1.2 }), C(1.7, 19, 150, 0.95) }, { open = 1.7 }) },
			friends = { see = "\"You brought friends. Good. A sword for each.\"", move = M("each", "summon", { O(0, "each", 8, 1.15), O(0.9, "each", 8, 1.05), O(1.8, "each", 8, 1) }, { open = 1.6 }) },
		},
	},
	-- ── never on the beat ──
	{
		id = "tumbledown", kind = "ga_tumbledown", name = "Tumbledown Tom", title = "Nobody Holds the Strings", size = { 1.45, 1.6, 1.8, 2.2 },
		temper = "Wild", voice = "rhyme", sound = "wood.creak",
		known = "His strings are cut, and he dances anyway. He is never on the beat.",
		child = "A wooden puppet, taller than the trees, dancing on the hill by himself. All his strings are cut.", mark = "a paper crown and a button eye",
		c = { 232, 214, 178 }, a = { 206, 62, 62 }, eye = { 90, 170, 240 },
		see = {
			come = "Tumble up and tumble down! Who's the winner? Where's the crown?", dodge = "Hop, hop... HA! (Dodge to the side!)", guard = "Clap your hands! ...Now! (Guard, and face him!)",
			hurt = "Knock on wood! Knock on Tom!", take = "Finders keepers! {thing} for me!", go = "Down the stair and up the lane, Tom will come and dance again!",
			sign = "Long scratches, up, down, up, like somebody dancing on the wall.", flag = "A guild's flag with a face drawn on it and two buttons for eyes.",
			left = { "Mina from the depot", "He asked me to dance. I said I couldn't. He said neither could he." },
			watch = "He hangs in the doorway like a coat. The coat waves.", tip = "Two swings, and he stops. There's a third! Wait for it, then go in.",
			strike = "Tap. Tap... tap.", away = "Tom's all broken! Tom's all right! Tom will finish it one night!",
			den = "Everybody's on the shelf! Tom has saved a place for yourself!", two = "He picks up the other puppets' hands. All of them clap.", three = "No more rhymes.",
			down = "Tumbledown Tom lies in pieces, still tapping one foot. \"Who's holding me?\" he says. \"Somebody must be.\"",
		},
		third = { text = "Tie one string back on", done = "You tie one string to his wrist, and give him the other end. He looks at it. He lifts his own hand, and puts it down again. \"Oh,\" says Tom. \"It was me.\"" },
		dodge = M("hop", "charge", { O(0, "me", 7, 0.6, { hit = 0.5 }), L(1.1, 46, 9, 1.4, { go = "run" }) }, { open = 1.7 }),
		guard = M("clap", "sweep", { C(0, 19, 140, 1), C(1.5, 19, 140, 1.05, { hit = 0.9 }) }, { open = 1.2 }),
		e = { M("tumble", "spin", { O(0, "me", 12, 1.1, { hit = 0.8 }), O(1.6, "you", 10, 1.2, { go = "leap", hit = 0.8 }) }, { open = 1.5 }) },
		d = {
			M("offbeat", "cross", { C(0, 20, 140, 0.9), C(0.7, 20, 140, 0.85), C(2.1, 20, 140, 0.95), O(3.2, "me", 14, 0.95) }, { open = 1.7 }),
			M("strings", "stones", { O(0, "you", 8, 1.1), O(0.4, "you", 8, 1.1), O(1.6, "you", 8, 1), O(1.9, "lead", 8, 1) }, { open = 1.3 }),
		},
		den = {
			{ M("reel", "spin", { L(0, 34, 10, 1.1, { go = "run" }), L(1.4, 34, 10, 0.95, { go = "run" }), O(3.2, "you", 13, 1.1, { go = "leap" }) }, { open = 1.8 }) },
			{ M("hands", "summon", { O(0, "spot", 8, 1.2, { off = 12, fan = 6 }), O(0.9, "you", 9, 1.05), O(2.4, "each", 10, 1) }, { open = 1.5 }), M("claps", "nova", { R(0, 32, 11, 1.2), O(1.5, "me", 12, 1), R(2.1, 32, 11, 1.1) }, { open = 1.7 }) },
			{ M("fall", "slam", { O(0, "you", 13, 1.1, { go = "leap" }), C(1.9, 20, 180, 0.9), C(2.5, 20, 180, 0.9), L(4, 48, 10, 1, { go = "run" }) }, { open = 2.5 }) },
		},
		answers = {
			far = { see = "Tom throws his own arm at you. It comes back.", move = M("arm", "stones", { L(0, 78, 8, 1.1), L(1.3, 78, 8, 0.95, { same = true }), O(2.4, "you", 8, 1) }, { open = 1.4 }) },
			dodge = { see = "Ready... not yet! Not yet! (He waits for your dodge.)", move = M("notyet", "charge", { O(0, "you", 7, 0.9, { hit = 0.5 }), O(0.5, "you", 7, 0.9, { hit = 0.5 }), L(2.2, 48, 12, 0.95, { go = "run" }) }, { open = 1.9 }) },
			guard = { see = "Knock knock! Tom goes round the back!", move = M("round", "talons", { C(0, 16, 90, 0.9, { hit = 0.7 }), C(1.4, 17, 130, 0.95, { go = "behind", hit = 1.15 }) }, { open = 1.6 }) },
			friends = { see = "Partners, partners! One for each!", move = M("dance", "summon", { O(0, "each", 9, 1.1), O(1.4, "each", 9, 0.95), O(1.9, "each", 9, 0.95) }, { open = 1.6 }) },
		},
	},
	-- ── a very small king ──
	{
		id = "nib", kind = "ga_nib", name = "Nib", title = "King of Everything, Soon", size = { 1.15, 1.7, 2.3, 3.4 },
		temper = "Boastful", voice = "squeak", sound = "goblin.laugh",
		known = "He is bigger every time.",
		child = "A small green goblin with a pot on his head, on top of a hill, shouting that the hill is his. His shadow is enormous.", mark = "a cooking pot for a helmet",
		c = { 104, 158, 74 }, a = { 176, 62, 58 }, eye = { 255, 222, 80 },
		see = {
			come = "STOP! That was MY boss! I was going to beat it! I'm Nib!", dodge = "Nib runs you over! (Dodge to the side!)", guard = "Nib's ladle! Whack! (Guard, and face him!)",
			hurt = "Ow! Doesn't count! I wasn't ready!", take = "{thing}! That makes me a king! Kings have things!", go = "Remember Nib! I'll be BIGGER! You'll see!",
			sign = "NIB WAS HERE, scratched in the wall. The letters are as high as you are.", flag = "A guild's flag with the badge crossed out. It says NIB now.",
			left = { "Carter Joss", "He said he'd let me live if I told everyone he's tall. He's tall." },
			watch = "He waves with both arms, to be sure you saw him.", tip = "He jumps on you, and then he swings the ladle all round. Run when he lands.",
			strike = "Look who's bigger! NIB'S bigger!", away = "I LET you win! I'm growing! I'm still GROWING!",
			den = "Kneel for King Nib! Look how big I am! LOOK!", two = "He puts on his real crown. It used to be a chandelier.", three = "Nib is NOT little! NOT! LITTLE!",
			down = "King Nib sits down hard. The crown slips over his eyes. \"I was the smallest one,\" he says. \"You remembered me, though.\"",
		},
		third = { text = "Bow to King Nib", done = "You bow. Nib goes very quiet. Then he takes the crown off, because it's heavy, and gives you your thing. \"You can go,\" says the king. \"I'm busy.\" He is waving. He waves until you're out of sight." },
		dodge = M("over", "charge", { L(0, 44, 9, 1.6, { go = "run" }) }, { open = 1.9 }),
		guard = M("ladle", "sweep", { C(0, 17, 150, 1.1), C(0.9, 17, 150, 0.95, { hit = 0.8 }) }, { open = 1.2 }),
		e = { M("pots", "stones", { O(0, "you", 7, 1.2, { hit = 0.7 }), O(0.6, "lead", 7, 1.2, { hit = 0.7 }), O(1.2, "you", 7, 1.2, { hit = 0.7 }) }, { open = 1.3 }) },
		d = {
			M("bonk", "slam", { O(0, "you", 11, 1.2, { go = "leap" }), C(1.7, 19, 160, 0.95) }, { open = 1.6 }),
			M("pots5", "stones", { O(0, "lead", 8, 1.05, { rep = 5, every = 0.45, hit = 0.75 }) }, { open = 1.4 }),
		},
		den = {
			{ M("big", "slam", { O(0, "front", 14, 1.2, { off = 12 }), R(1.1, 30, 13, 1.1), L(2.3, 48, 13, 1.1, { go = "run" }) }, { open = 1.9 }) },
			{ M("royal", "nova", { R(0, 40, 26, 1.15), R(0.8, 26, 12, 1.15), O(1.6, "me", 13, 1.15) }, { open = 1.7 }), M("feast", "stones", { O(0, "each", 11, 1.2), O(0.8, "each", 11, 1.1), O(1.6, "each", 11, 1.1) }, { open = 1.4 }) },
			{ M("not", "slam", { O(0, "you", 14, 1.05, { go = "leap" }), O(1.6, "you", 14, 1, { go = "leap" }), O(3.1, "you", 18, 1.2, { go = "leap", hit = 1.15 }) }, { open = 2.7 }) },
		},
		answers = {
			far = { see = "Nib has a BIG pot now. Nib throws it!", move = M("bigpot", "stones", { O(0, "you", 13, 1.2), O(1, "lead", 13, 1.1), L(2.1, 76, 9, 1.05) }, { open = 1.5 }) },
			dodge = { see = "You went LEFT last time! Nib remembers! (Two at once.)", move = M("wide", "charge", { L(0, 48, 9, 1.15, { side = 8 }), L(0, 48, 9, 1.15, { side = -8 }), L(1.3, 48, 11, 1, { go = "run" }) }, { open = 1.9 }) },
			guard = { see = "Nib hits the TOP of the shield! From UP HERE!", move = M("top", "slam", { O(0, "you", 13, 1.3, { go = "leap", hit = 1.15 }), O(1.9, "front", 13, 1, { off = 10 }) }, { open = 1.8 }) },
			friends = { see = "No fair! You have FRIENDS! Then everybody gets a pot!", move = M("everyone", "stones", { O(0, "each", 9, 1.15), O(0.7, "each", 9, 1.05), O(1.4, "each", 9, 1), O(2.4, "me", 16, 1.1) }, { open = 1.6 }) },
		},
	},
	-- ── asleep, mostly ──
	{
		id = "sunday", kind = "ga_sunday", name = "Sunday", title = "Five More Minutes", size = { 1.6, 1.8, 2, 2.5 },
		temper = "Sleepy", voice = "yawn", sound = "bear.yawn",
		known = "It falls asleep in the middle of a fight. Don't be near when it wakes up.",
		child = "A bear the size of a church, asleep across the road, in a striped nightcap. It opens one eye at you, and shuts it.", mark = "a striped nightcap",
		c = { 236, 226, 204 }, a = { 86, 122, 190 }, eye = { 120, 190, 250 },
		see = {
			come = "Yaaawn. Who's making all this noise?", dodge = "Mmf. Move over. (It rolls. Dodge to the side!)", guard = "Go. Away. (A big slow paw. Guard, and face it!)",
			hurt = "Mm. That tickled.", take = "Ooh, soft. {thing} is under its pillow now.", go = "Five more minutes. Then I'll be really cross.",
			sign = "A dent in the wall as big as a cart, and long claw marks where something stretched.", flag = "A guild's flag, dribbled on. It was somebody's blanket.",
			left = { "Miner Hob", "It lay down on the door. I waited nine hours. It snores a tune." },
			watch = "It opens one eye, looks at you, and closes it.", tip = "One paw, the other paw, then both. Be behind it for the last one.",
			strike = "You stepped on a tail. \"Mmmf?\"", away = "Too much noise. I'll sleep somewhere else.",
			den = "Shhh, says a sign on the wall. You already know it won't help.", two = "The alarm clock on its back goes off. It hates that clock.", three = "Now it's awake. All the way.",
			down = "Sunday is lying on its back, blinking. \"I had a dream,\" it says. \"I hadn't had one before.\"",
		},
		third = { text = "Tuck it in", done = "You pull up the quilt and turn the clock to the wall. \"You're all right,\" says Sunday, and is asleep before you reach the door. The Gate closes round it like a curtain. It will sleep a hundred years." },
		dodge = M("roll", "charge", { L(0, 46, 13, 1.8, { go = "run" }) }, { open = 2 }),
		guard = M("paw", "sweep", { C(0, 21, 150, 1.3) }, { open = 1.4 }),
		e = { M("nap", "nova", { O(2.6, "me", 17, 1.3, { say = "...zzz... HM?!" }) }, { open = 1.8, nap = 2.4 }) },
		d = {
			M("paws", "cross", { C(0, 21, 150, 1.1), C(1, 21, 150, 1), O(2.1, "front", 13, 1.1, { off = 9 }) }, { open = 1.7 }),
			M("nap2", "nova", { O(3, "me", 19, 1.15, { say = "WHO WOKE ME?" }), R(4, 34, 18, 1.1) }, { open = 1.9, nap = 2.8 }),
		},
		den = {
			{ M("flop", "slam", { O(0, "you", 16, 1.5, { go = "leap" }), O(1.9, "me", 16, 1) }, { open = 2 }) },
			{ M("alarm", "nova", { R(0, 38, 12, 1.2), O(1, "me", 13, 1.1), R(2, 38, 12, 1), O(3, "me", 13, 1) }, { open = 1.9 }), M("nap3", "nova", { O(3.2, "me", 21, 1.05, { say = "GET! OUT!", hit = 1.15 }), R(4.1, 38, 20, 1) }, { open = 2, nap = 3 }) },
			{ M("awake", "charge", { L(0, 52, 13, 1.05, { go = "run" }), C(1.6, 23, 170, 0.95), L(2.7, 52, 13, 1, { go = "run" }), O(4.2, "me", 19, 1.1) }, { open = 2.7 }) },
		},
		answers = {
			far = { see = "It throws its pillow. It's a very big pillow.", move = M("pillow", "stones", { O(0, "you", 11, 1.15), O(0.9, "lead", 11, 1.05), O(1.8, "you", 11, 1.05) }, { open = 1.5 }) },
			dodge = { see = "It rolls over. And then it rolls back.", move = M("rollback", "charge", { L(0, 46, 13, 1.3, { go = "run" }), L(1.8, 46, 14, 1, { go = "run" }) }, { open = 2.1 }) },
			guard = { see = "It leans on your guard. All of it. Get out from under!", move = M("lean", "slam", { O(0, "you", 15, 1.4, { go = "leap", hit = 1.15 }) }, { open = 2 }) },
			friends = { see = "So many of you. So LOUD.", move = M("loud", "stones", { O(0, "each", 10, 1.2), O(0.9, "each", 10, 1.1), O(2, "me", 19, 1.15) }, { open = 1.8 }) },
		},
	},
}

Who.byId = {}
Who.byKind = {}
for i, w in Who.LIST do
	w.index = i
	Who.byId[w.id] = w
	Who.byKind[w.kind] = w
end

return Who
