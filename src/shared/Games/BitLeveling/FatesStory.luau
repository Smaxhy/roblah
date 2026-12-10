--[[
	THE STORY'S FATES (ORIGINAL GAME CONTENT): the endings a life earns through its own story
	(Story.luau). Fates.luau adds these to its list, just above "A Life".

	THE QUESTION'S ANSWER (12, priority 42): a life that answered its question the same way at
	three of its four turning points (asked in childhood, tested, pressed, answered late) is
	filed under that answer. The flags are set by Story.luau's director (sp_verdict_*), not by a
	card. They sit just above The Rewritten and The World Line That Stayed: what the life was
	about says more than which sky it ended under.

	THE ARCS' STRONG ENDINGS (24): act 1 at 44, act 2 at 46, act 5 at 47, act 4 at 48, act 3 at
	49 (the climb is what most lives are remembered for). Each flag is set by the arc card where
	the ending is chosen (Events/Arc_*.luau, an ending with `fate = `). All below the sagas (55+):
	a saga is a bigger story than an arc.

	All of them can happen in canon's years; none changes a canon event.
]]

local out = {}
local function fate(id: string, name: string, rarity: number, priority: number, desc: string, epitaph: string, hint: string, flags: { string }?)
	table.insert(out, {
		id = id, name = name, canon = true, rarity = rarity, priority = priority, desc = desc, epitaph = epitaph, hint = hint,
		when = { flags = flags or { id } },
	})
end

-- ── the question's answer ──
local Q = 42
fate("fate_sp_forward", "Scared, and Went Anyway", 2, Q,
	"Your life kept asking if you'd step forward when it was time. On the high board, at the Gate or on the smoky stairs, in the room where nobody else would speak: you were frightened every time, and you stepped.",
	"{first} went first.", "A life that asks about courage: step forward at three of its four turning points.")
fate("fate_sp_steady", "Looked Before Every Leap", 2, Q,
	"Your life kept asking if you'd step forward. You looked first, every time, counted the cost, and then moved. Fewer people got hurt around you than around anyone you knew.",
	"{first} checked the ladder, and then climbed it.", "A life that asks about courage: take the careful way at three of its four turning points.")
fate("fate_sp_stayed", "The One Who Stayed", 2, Q,
	"Your life kept asking who you'd stand by when it cost you. The slow kid in the relay, the corner shop, the friend at the inquiry: you stayed, and paid for it, and never once asked for the money back.",
	"{first} was still there.", "A life that asks about loyalty: stand by your own at three of its four turning points.")
fate("fate_sp_own_road", "A Road of Your Own", 2, Q,
	"Your life kept asking who you'd stand by. You chose the faster team, the better offer, the honest answer at the inquiry. You never lied about it, and you got a long way.",
	"{first} went further, and travelled lighter.", "A life that asks about loyalty: take your own road at three of its four turning points.")
fate("fate_sp_tree", "The Best Tree in the Play", 2, Q,
	"Your life kept asking if you were enough without being the star. You were Tree Number Two, and the one who carried, and the name that wasn't on the wall. It turned out to be plenty.",
	"{first} held the stage up.", "A life that asks about worth: do the quiet part well at three of its four turning points.")
fate("fate_sp_bigger_part", "The Bigger Part", 2, Q,
	"Your life kept asking if you were enough without being the star. You said no, thank you, and asked for the lead. You got it more often than not, and you were good in it.",
	"{first} took the bow.", "A life that asks about worth: ask for the bigger part at three of its four turning points.")
fate("fate_sp_salt", "The Soup Needed Salt", 2, Q,
	"Your life kept asking if you'd tell the truth when a lie was easier. About the birthday soup, the report, the number: you said it plainly every time. People stopped asking you things they didn't want to know.",
	"{first} said so.", "A life that asks about truth: tell it plainly at three of its four turning points.")
fate("fate_sp_kind_word", "A Kind Word First", 2, Q,
	"Your life kept asking if you'd tell the truth when a lie was easier. You chose the kind word, most times, and people left your kitchen feeling better than they'd come in.",
	"{first} said the soup was lovely.", "A life that asks about truth: choose the kind word at three of its four turning points.")
fate("fate_sp_near_home", "Never Far from Home", 2, Q,
	"Your life kept asking whether you'd stay for your own or go where you were needed. You stayed. You turned down the posting and the ticket, and when two sirens went at once, you ran to your own street.",
	"{first} was home by dark.", "A life that asks about home: stay for your own at three of its four turning points.")
fate("fate_sp_far_road", "Where the Need Was", 2, Q,
	"Your life kept asking whether you'd stay for your own or go where you were needed. You went. You missed birthdays. A lot of strangers are alive, and one shell jar is very full.",
	"{first} rang home every Sunday.", "A life that asks about home: go where you're needed at three of its four turning points.")
fate("fate_sp_word", "A Word You Could Build On", 2, Q,
	"Your life kept asking if you'd keep your word after it stopped being easy. A goldfish, ten Gates, every Saturday, a favour owed for thirty years: you kept all of it.",
	"{first} said they would, so they did.", "A life that asks about promises: keep your word at three of its four turning points.")
fate("fate_sp_honest_maybe", "An Honest Maybe", 2, Q,
	"Your life kept asking if you'd keep your word after it stopped being easy. You learned to promise less and say 'I'll try' instead, and nobody ever waited at a window for you in vain.",
	"{first} never said 'always' and didn't mean it.", "A life that asks about promises: give the honest 'maybe' at three of its four turning points.")

-- ── act 1: childhood ──
fate("fate_stall", "The Squeaky Wheel", 2, 44,
	"You were a child folding dumplings under a railway bridge. Thirty years on the cart was yours, the queue went round the corner, and you never did oil the wheel.",
	"{first} knew the secret. It was ginger, and waiting.", "Help at Granny Oh's stall as a child, take the cart, and show her the queue.")
fate("fate_club", "Rule Number One", 2, 44,
	"Four children on a roof buried a biscuit tin. Thirty years later you dug it up, and started the club again for children who had never seen the roof.",
	"{first} wrote rule one, and kept it.", "Join the Rooftop Club, bury the tin, and start the club again when the building comes down.")
fate("fate_stray", "One Ear Up", 2, 44,
	"A wet dog under the stairs, when you were small. You were never without a dog again, and every one of them was called Button.",
	"{first} was waited for at four o'clock.", "Take in the dog under the stairs, and years later, find a blanket for another.")

-- ── act 2: the awakening years ──
fate("fate_rival_arms", "Rivals for Life", 3, 46,
	"Maru was one mark ahead of you for ten years. You spoke up when it cost you, and Maru came to your door with running shoes. You raced every year after. The score is a secret.",
	"{first} and Maru are still arguing about who won.", "Have a rival at school, speak up for them when it costs you, and take the rematch.")
fate("fate_rival_enemy", "The Empty Lane", 2, 46,
	"Maru was one mark ahead of you for ten years. When Maru needed one word from you, you kept your friend instead. Neither of you ever crossed the room.",
	"{first} knew every one of Maru's scores by heart.", "Have a rival at school, stay out of their trouble, and never cross the room.")
fate("fate_letters", "Letters About Nothing", 2, 46,
	"Sol moved six hours away when you were twelve. You wrote about bus drivers' hats for fifty years, to Sol, and then to Sol's family, and every letter was kept.",
	"{first} always had a stamp.", "Promise to write to Sol, keep writing, and answer the child's letter.")
fate("fate_sibling", "The One Who Packed the Bag", 3, 46,
	"Your cousin Nari lit the stone and you didn't. You packed the kit bag, sat in the hospital chair and waited at the tape. Nari made A-rank, and says it was the bag.",
	"{first} never had a drop of mana, and half an A-rank's wins.", "Never awaken, stand by your cousin Nari through the first raids, and tell Nari to come home often.")
fate("fate_lost", "One More", 3, 46,
	"A Gate closed with the caretaker inside it. You found out why he went back, and then you picked up his keys: the bins, the bulbs, the small ones walked to school.",
	"{first} counted everyone, and then counted again.", "When the Gate behind your building closes, take Mr Eom's keys, find the fourth name, and keep the rounds.")
fate("fate_mentor", "Sweep Angrily", 3, 46,
	"Old Bae gave you a broom before he gave you a shield, and made you count the exits out loud. You taught the same way after him, and never lost a rookie.",
	"{first} always knew where the exits were.", "As a young Hunter, learn from old Bae, see him to his last Gate, and hand a rookie the broom.")

-- ── act 3: the climb ──
fate("fate_crew", "The Kettle Five", 3, 49,
	"Five of you on one licence, in a room with a kettle that tripped the fuse. Someone sold the team out once. It held anyway, and cleared its biggest Gate with you at the front.",
	"{first} never did throw out the old kettle.", "Found a team of five, don't take the scout's way out, and lead them into the big one.")
fate("fate_crew_sold", "The Brass Nameplate", 3, 49,
	"When the Kettle Five was at its lowest, you took out a top guild's card and signed. You have a locker with heating now, and one window you don't look out of.",
	"{first}'s name is on a very shiny plate, by itself.", "Found a team of five, keep the scout's card, use it, and don't look back.")
fate("fate_town", "Haetgol's Hunter", 3, 49,
	"Four hundred people, one bus, a Gate by the lighthouse every spring. You took the posting nobody wanted, and stayed when the city rang. The coat has one arm too long.",
	"{first} counted the squid boats out, and counted them back in.", "As an E, D or C-rank, take the posting to Haetgol, wear the coat, and stay for good.")
fate("fate_ward", "Ward Nine", 3, 49,
	"You never awakened. You took the night job on the ward where Hunters are mended, sorted forty hurt people on the night of the break, and ended up with the keys.",
	"{first} always had a bucket ready for Bed Four.", "Never awaken, take the night job on Ward Nine, and take Sister Ahn's keys.")
fate("fate_forge", "Ryu & Apprentice", 3, 49,
	"Your first blade was bent like a banana. You stayed on Ironmonger's Row until your name was on the sign, and Hunters you'll never meet came home because of your welds.",
	"{first} looked up, and stayed humble.", "Never awaken, learn the forge from old Ryu, and hang the first sword over the door.")
fate("fate_counter", "The Stamp Not Given", 3, 49,
	"Thirty-one years at Counter Seven, with a cactus. One day a file came with the wrong rank on it, and you would not stamp it. There is a rule now because of that.",
	"{first} always had a spare form 87.", "Never awaken, work Counter Seven, and stay there after the file with the wrong rank.")
fate("fate_desk", "The Local Page", 2, 49,
	"Lost cats, school fairs, and the price of cabbage. You ran the local page for thirty years. It was wrong four times, and said so four times, on the front.",
	"{first} only wrote down what was true.", "Write for the Daily Record, open the caretaker's shoebox, and sit in Ms Tak's chair.")
fate("fate_class", "Room 3-B", 2, 49,
	"Thirty-one children, one hamster, and a boy asleep at the back with every answer right. He teaches in that room now. He lets them sleep till ten.",
	"{first} wrote 'present' next to every name.", "Teach Room 3-B, and when Geon comes back with his shoes in his hand, give him a class.")

-- ── act 4: the peak ──
fate("fate_weight", "Half the List", 4, 48,
	"You were first on the call list for every red Gate, and you chose between two of them once. Then you trained someone to take half your calls, and half your name.",
	"{first} ate the cake at birthdays, in the end.", "As a B-rank or higher, be first on the call list, train someone to share it, and tell the kid with the notebook.")
fate("fate_weight_alone", "First on the List", 4, 48,
	"You were first on the call list for every red Gate, and you never let anyone carry half of it. The phone rang, and you went, every time, until it stopped ringing.",
	"{first} always left before the cake.", "As a B-rank or higher, be first on the call list, carry it alone, and answer the phone.")
fate("fate_vouch", "Vouched For", 3, 48,
	"You signed for a rookie with a record. You doubted, said sorry, and gave the word at the right moment. Pil signed for eleven more. Your name is under all of them.",
	"{first} signed, and it held.", "As a Hunter, sign for Pil, keep Pil on the team, and sign under Pil when the time comes.")
fate("fate_return", "A Thousand Dinners", 2, 48,
	"Mrs Ra from the flat next door fed you when you were small. You were there for her last years, and afterwards you cooked from her cards for every child on the stairs with a key on a string.",
	"{first} used too much salt, exactly as written.", "Look after Mrs Ra from the flat next door, keep her recipe cards, and ask the child on the stairs if they're hungry.")
fate("fate_bench", "The Pigeons", 2, 48,
	"The under-elevens nobody wanted, who once lost 19-0. You took the whistle and never gave it back. They have still never won the league. There's a waiting list.",
	"{first} was carried off the pitch, and dropped.", "Coach the Pigeons, and stay.")

-- ── act 5: the legacy ──
fate("fate_pupil", "Somebody's Neighbour", 2, 47,
	"A kid called Rin sat on your wall and asked 'why' about everything. You answered, for six years. Rin answers other people's now.",
	"{first} was asked 'why', and took it seriously.", "Late in life, answer the kid on the wall, every time, until the kid leaves home.")
fate("fate_reunion", "The Last Saturday of the Month", 3, 47,
	"You wanted everyone in one room, once. It became every month, and then it became a choir, a football team and one very bad band. The urn is always on.",
	"{first} booked the hall.", "Late in life, get everyone into one hall, keep doing it, and hand someone the list.")

return out
