--[[
	MY PLACES (BitLeveling, ORIGINAL GAME CONTENT): everything a life owns that has a door. What a place
	costs, earns and gives is Assets.luau's (homes: Homes.luau); this is what makes it a place:

		its address     one lot in the walked city, the same for everyone (Property.LOTS)
		this year       one decision a year for each place (PLACES[id].plans); it stays until changed
		callers         people who want something: at most MAX_CALLS waiting over all your places.
		                Two answers each. Go there and do it (two steps of real work) for the whole
		                reward, or send word from anywhere for half of it
		trouble         now and then ONE place has something wrong. Its income drops by a quarter until
		                it is put right: free by hand at the place, or paid from anywhere
		a good name     callers served well are remembered: up to +10% income
		staff           named people; family over 16 can work there (they get along better and less
		                goes wrong). Nobody has to: every place is already staffed
		rooms           a home has three rooms that can be added (what the old apartment sold), and
		                they move house with you
		set spots       a few spots for furniture, trophies and your own weapons on a rack

	Nothing here is luck at the player: what a year brings comes from the life's id, its age and the
	place, so it is the same when the save is read again. Nothing pops up: it waits here with a dot.

	Saved on the life:
		life.estate.owned[id] = { tier, shut?, plan?, good?, calls?, trouble?, works?, staff? }
		life.estate.home      = the same, for the home (its tier is the home's own)
		life.estate.decor     = { [place] = { [spot] = "f_rug" | "t_..." | "w_..." } }
		life.estate.trophies  = { [boss kind] = true }
		life.estate.finish    = 0..3, how it is done up   life.estate.look = the colours (Hunter/HomeTouches)
		life.estate.slept     = a night in your own bed, waiting for the next Gate

		Property.placeIds(life)                 what this life owns, homes first
		Property.plan(life, id, key)            Property.hire(life, id, { kin = relation id }?)
		Property.answer(life, id, call, pick, byHand)   Property.fix(life, id, byHand)
		Property.year(sim, life, report)        called by Assets.year
		Property.shift(life, id)                an hour of your own work there, once a year
		Property.waiting(life)                  how many things wait (the dot)
		Property.view(sim, life)                the MY PLACES screen
]]

local Assets = require(script.Parent:WaitForChild("Assets"))
local Crafting = require(script.Parent:WaitForChild("Crafting"))
local HomeDefs = require(script.Parent:WaitForChild("Homes"))

local P = {}
local cash = Assets.cash

P.MAX_CALLS = 6 -- (waiting over all your places)
P.CALL_SHARE = 0.08 -- (of a year's worth, each)
P.AWAY_SHARE = 0.5
P.TROUBLE_CUT = 0.25
P.TROUBLE_CHANCE = 0.3 -- (that one of your places has one, a year)
P.GOOD_MAX = 5
P.GOOD_EACH = 0.02
P.WORKS_SECONDS = 150 -- (how long the scaffolding stands; everything works meanwhile)

-- ── where each place stands ─────────────────────────────────────────────────
-- blocks of lots on a lane (server/HunterLive/CityBlocks.lots): west column 1, 2, 3 from the north,
-- east column 4, 5, 6. The homes have two blocks of their own: the small ones on the South Bank, the
-- big ones on the hill, where a lot is as wide as its house (the third number: how far along the lane)
P.BLOCKS = {
	{ cell = "3_8", street = "Lantern Lane", district = "Market Street" },
	{ cell = "13_6", street = "Pier Lane", district = "Harbor Yards" },
	{ cell = "14_1", street = "Crest Lane", district = "Guild Quarter" },
	{ cell = "3_15", street = "Persimmon Row", district = "South Bank", homes = true },
	{ cell = "3_1", street = "Cedar Hill", district = "Hillside", homes = true },
	-- (one lot, in the court between the flats where every Hunter starts: server/HunterLive/Map)
	{ court = true, street = "Garden Court", district = "Hillside" },
}
P.LOTS = {
	cafe = { 1, 1 }, gear_shop = { 1, 2 }, workshop = { 1, 3 }, crystal_firm = { 1, 4 }, clinic = { 1, 5 }, studio = { 1, 6 },
	warehouse = { 2, 1 }, refinery = { 2, 2 }, private_gate = { 2, 3 }, aircraft = { 2, 4 }, island = { 2, 5 }, guards = { 2, 6 },
	training_hall = { 3, 1 }, lab = { 3, 2 }, academy = { 3, 3 }, guild_tower = { 3, 4 }, holdings = { 3, 5 },
	home_rooftop = { 4, 1 }, home_officetel = { 4, 2 }, home_apartment = { 4, 3 },
	corner_shop = { 6, 1 },
	home_estate = { 5, 1, 0 }, home_townhouse = { 5, 4, -21 }, home_penthouse = { 5, 5, 21 },
}
function P.address(id: string): string
	local l = P.LOTS[id]
	if l then
		local b = P.BLOCKS[l[1]]
		return string.format("%d %s, %s", l[2] * 2 - (if l[2] > 3 then 6 else 1), b.street, b.district)
	end
	return ""
end

-- ── what each place is ──────────────────────────────────────────────────────
-- use: what the thing in the middle of it opens (server/HunterLive/PlaceRooms)
-- steps: the two bits of work a caller takes; plans: { key, name, what it does, effects }
--   effects: pay (share of a year's worth), good, rep, calm (trouble chance x), calls (+n), stat
local function plan(key: string, name: string, line: string, fx: any): any
	return { key = key, name = name, line = line, fx = fx }
end
local function call(who: string, ask: string, a: { any }, b: { any }): any
	return { who = who, ask = ask, a = a, b = b }
end
P.PLACES = {
	home = {
		doing = "Rest, see your family, and hang up what you won.", use = "rest", staff = {}, steps = { "Put the kettle on", "Sit down with them" },
		plans = {
			plan("rest", "Quiet evenings", "You start every year at full Health.", { rest = true }),
			plan("table", "An open table", "Family and friends grow closer. Food costs a little.", { bond = 4, pay = -0.1 }),
			plan("books", "Early mornings", "Less goes wrong at your other places: you plan ahead.", { calmAll = 0.6 }),
		},
		calls = {
			call("Your neighbour, Mrs. Baek", "Her lift is broken again, and she has six bags.", { "Carry them up", "good" }, { "Call a repairman for her", "rep" }),
			call("A young Hunter from downstairs", "He has his first Gate tomorrow and can't sleep.", { "Tell him about yours", "rep" }, { "Lend him a whetstone", "good" }),
			call("Your old teacher", "He was passing by. He wasn't, really.", { "Make him tea", "good" }, { "Show him your trophies", "rep" }),
		},
		trouble = { "The boiler is out", "A window broke in the storm" }, fix = "Fix it",
	},
	workshop = {
		doing = "Forge at your own anvil, and take orders from other Hunters.", use = "forge", staff = { "Head smith Dalia Roon", "Striker Pim", "Polisher Ouen" }, steps = { "Heat the steel", "Strike it" },
		plans = {
			plan("steady", "Steady work", "Nothing fancy. Everything on time.", { calm = 0.7 }),
			plan("orders", "Take more orders", "One more caller a year.", { calls = 1, calm = 1.2 }),
			plan("teach", "Teach an apprentice", "+4 reputation a year. A little less money.", { rep = 4, pay = -0.05 }),
		},
		calls = {
			call("A Tanker with a split shield", "It held for one blow too many.", { "Weld it for a fair price", "pay" }, { "Fix it for nothing", "good" }),
			call("A raid leader in a hurry", "Six blades, dull as spoons, and a Gate at nine.", { "Charge the rush", "pay" }, { "Ask for crystals instead", "crystals" }),
			call("A girl with her father's sword", "She wants to know if it can still be used.", { "Make it sharp again", "good" }, { "Hang it on your wall for a year", "rep" }),
			call("A collector", "He wants a knife nobody else has.", { "Make him one", "pay" }, { "Swap it for ore", "crystals" }),
		},
		trouble = { "The bellows tore", "The hearth cracked" }, fix = "Patch it",
	},
	training_hall = {
		doing = "Train on your own mats and choose what the hall drills.", use = "train", staff = { "Coach Harlan Voss", "Coach Mirel", "Old Tak at the door" }, steps = { "Set up the mats", "Spar a round" },
		plans = {
			plan("best", "Drill what you do best", "The hall's points go to your best stat.", {}),
			plan("strength", "Strength", "They go to Strength.", { stat = "strength" }),
			plan("agility", "Agility", "They go to Agility.", { stat = "agility" }),
			plan("intelligence", "Intelligence", "They go to Intelligence.", { stat = "intelligence" }),
			plan("willpower", "MP", "They go to MP.", { stat = "willpower" }),
		},
		calls = {
			call("Two D-rank brothers", "They want one lesson. They can only pay for one of them.", { "Teach both", "good" }, { "Teach the one who paid", "pay" }),
			call("A guild scout", "She asks to film a sparring day.", { "Let her film", "rep" }, { "Charge for the hall", "pay" }),
			call("A Fighter with a bad knee", "He was good once. He wants to know if he still is.", { "Spar with him gently", "good" }, { "Give him a job on the mats", "rep" }),
		},
		trouble = { "A wall came down in sparring", "The mats are torn" }, fix = "Put it back up",
	},
	refinery = {
		doing = "Turn small crystals into better ones.", use = "craft", staff = { "Foreman Jory Kest", "Sorter Ann", "Night shift Bo" }, steps = { "Load the vat", "Draw off the crystal" },
		plans = {
			plan("clean", "Clean runs", "Less goes wrong.", { calm = 0.6 }),
			plan("extra", "Night shift", "3 more crystals a year. More can go wrong.", { crystals = 3, calm = 1.3 }),
			plan("sell", "Sell the slag", "A little money every year.", { pay = 0.12 }),
		},
		calls = {
			call("Miners at the door", "They have a cart of raw ore and nowhere to put it.", { "Buy it all", "crystals" }, { "Refine it for a fee", "pay" }),
			call("A lab on the hill", "They need one very clean stone.", { "Sell them one", "pay" }, { "Give it for research", "rep" }),
			call("A collector's widow", "A box of dusty crystals, and no idea what they are.", { "Tell her what they're worth", "good" }, { "Buy the box", "crystals" }),
		},
		trouble = { "A vat is leaking", "The filter burned out" }, fix = "Seal it",
	},
	guild_tower = {
		doing = "Your guild's hall: wars, members, and Gate rights.", use = "guild", staff = { "Steward Corvin Hale", "Clerk Suri", "Doorman Bertil" }, steps = { "Open the ledger", "Seal the letter" },
		plans = {
			plan("rights", "Bid for Gate rights", "More money from the guild's Gates.", { pay = 0.08 }),
			plan("open", "Open days", "+6 reputation a year.", { rep = 6 }),
			plan("watch", "Keep watch", "Much less goes wrong.", { calm = 0.5 }),
		},
		calls = {
			call("Another guild's envoy", "Their patch and yours overlap by one Gate.", { "Split it", "rep" }, { "Sell your half", "pay" }),
			call("Five new Hunters", "They want to join. One of them can't pay the fee.", { "Let all five in", "good" }, { "Take the fees", "pay" }),
			call("The Association", "A Gate nobody wants, in the rain, tonight.", { "Send a team", "rep" }, { "Send a team and keep the crystals", "crystals" }),
		},
		trouble = { "The banner fell in the wind", "The lift is stuck" }, fix = "Hang it again",
	},
	clinic = {
		doing = "Heal for less, and look after whoever comes in.", use = "heal", staff = { "Healer Ilse Marrow", "Nurse Danko", "Healer Wren" }, steps = { "Mix the salve", "Change the bandage" },
		plans = {
			plan("open", "Open to the street", "+5 reputation a year. Costs a little.", { rep = 5, pay = -0.1 }),
			plan("hunters", "Hunters only", "Guilds pay for beds.", { pay = 0.15 }),
			plan("calm", "Fewer beds", "Much less goes wrong.", { calm = 0.5 }),
		},
		calls = {
			call("A porter with a crushed hand", "He says he can pay on Friday.", { "Treat him now", "good" }, { "Send the bill to his guild", "pay" }),
			call("A Healer without a job", "Good hands, no licence yet.", { "Let her learn here", "rep" }, { "Pay her to stay a week", "good" }),
			call("A guild master", "He wants a private room, and nobody to know.", { "Take his money", "pay" }, { "Ask for crystals", "crystals" }),
		},
		trouble = { "The cold room failed", "The lights went out" }, fix = "Get it running",
	},
	warehouse = {
		doing = "Room for everything you own.", use = "gear", staff = { "Keeper Osk", "Forklift Mina", "Guard dog Biscuit" }, steps = { "Find the crate", "Load it up" },
		plans = {
			plan("own", "Only your things", "Much less goes wrong.", { calm = 0.5 }),
			plan("rent", "Rent out a corner", "A little money every year.", { pay = 0.2 }),
			plan("relief", "Store relief goods", "+4 reputation a year.", { rep = 4 }),
		},
		calls = {
			call("A ship's captain", "One crate, one night, no questions.", { "Ask one question, then store it", "pay" }, { "Call the harbour office", "rep" }),
			call("A family after a Gate break", "They need somewhere to put what they saved.", { "Give them a corner", "good" }, { "Give them a week for free", "rep" }),
			call("A scrap dealer", "He'll swap ore for your empty shelves.", { "Swap", "crystals" }, { "Sell him the shelves", "pay" }),
		},
		trouble = { "The roof leaks", "Rats found the ropes" }, fix = "Sort it out",
	},
	studio = {
		doing = "Go on air. More people know your name every year.", use = "studio", staff = { "Producer Lune Aster", "Camera Teo", "Sound Fitz" }, steps = { "Check the lights", "Go live" },
		plans = {
			plan("raids", "Raid talk", "+6 reputation a year.", { rep = 6 }),
			plan("ads", "More ads", "More money. People grumble.", { pay = 0.1, good = -1 }),
			plan("calls", "Call-in show", "One more caller a year.", { calls = 1 }),
		},
		calls = {
			call("A cooking show", "They want a Hunter who can hold a knife.", { "Cook, badly", "rep" }, { "Ask for a fee", "pay" }),
			call("A boy with a camera", "He filmed a Gate opening. It's good.", { "Put it on air", "good" }, { "Buy it", "rep" }),
			call("A potion company", "Say it tastes nice.", { "Say it", "pay" }, { "Say the truth", "good" }),
		},
		trouble = { "The transmitter died", "The set fell over" }, fix = "Plug it back in",
	},
	lab = {
		doing = "Rare recipes, and a bench that works anywhere.", use = "craft", staff = { "Doctor Eun Sael", "Assistant Rook", "Assistant Hana" }, steps = { "Set the lens", "Read the rune" },
		plans = {
			plan("careful", "Slow and careful", "Much less goes wrong.", { calm = 0.5 }),
			plan("publish", "Publish everything", "+5 reputation a year.", { rep = 5 }),
			plan("grow", "Grow crystals", "3 crystals a year.", { crystals = 3 }),
		},
		calls = {
			call("A student", "Her thesis is on something you have in a jar.", { "Lend her the jar", "good" }, { "Write it with her", "rep" }),
			call("A guild's buyer", "He wants the notes before anyone else.", { "Sell him a copy", "pay" }, { "Publish them first", "rep" }),
			call("A miner", "It hums. Should it hum?", { "Take it off his hands", "crystals" }, { "Tell him what it is", "good" }),
		},
		trouble = { "A jar is open. It should not be", "The lens cracked" }, fix = "Close it, slowly",
	},
	private_gate = {
		doing = "A Gate of your own. Clear it, and it opens again.", use = "gate", staff = { "Warden Kestrel Moy", "Porter Dun" }, steps = { "Check the seal", "Sign the log" },
		plans = {
			plan("own", "Keep it for yourself", "Much less goes wrong.", { calm = 0.5 }),
			plan("rent", "Let teams train in it", "Money every year.", { pay = 0.12 }),
			plan("mine", "Send a mining crew in", "4 crystals a year.", { crystals = 4, calm = 1.2 }),
		},
		calls = {
			call("A team of four", "Nobody lets them in anywhere. They're ready. Nearly.", { "Let them in, and watch", "good" }, { "Charge the usual", "pay" }),
			call("An Association inspector", "He has a clipboard and a cold.", { "Show him round", "rep" }, { "Give him tea first", "good" }),
			call("A miner", "There's a vein by the third pillar.", { "Dig it together", "crystals" }, { "Sell him the right", "pay" }),
		},
		trouble = { "The seal is flickering", "Something small got out" }, fix = "Deal with it",
	},
	island = {
		doing = "The boat house of your island: a wall, a hall, a harbour.", use = "rest", staff = { "Captain Odell Finn", "Gardener Sun", "Watchman Ivo" }, steps = { "Cast off", "Tie up" },
		plans = {
			plan("quiet", "Nobody lands", "Much less goes wrong anywhere.", { calmAll = 0.6 }),
			plan("guests", "Summer guests", "+8 reputation a year.", { rep = 8 }),
			plan("fish", "Fishing rights", "Money every year.", { pay = 0.1 }),
		},
		calls = {
			call("A fishing crew", "A storm is coming, and yours is the nearest pier.", { "Let them in", "good" }, { "Tow them in yourself", "rep" }),
			call("A hotel man", "He has plans. He has brought them.", { "Rent him one beach", "pay" }, { "Send him home", "good" }),
			call("A diver", "There's something bright under your pier.", { "Dive for it", "crystals" }, { "Let her keep it", "good" }),
		},
		trouble = { "The boat broke loose", "The pier lost a plank" }, fix = "Tie it down",
	},
	corner_shop = {
		doing = "Keep the light on all night. Everybody on the street comes in sooner or later.", use = "till", staff = { "Old Min, who sold it to you", "Night clerk Juno", "Tae with the deliveries" }, steps = { "Fill the fridge", "Stack the noodles" },
		plans = {
			plan("night", "Open all night", "A little more money. More goes wrong at three in the morning.", { pay = 0.15, calm = 1.3 }),
			plan("tab", "Let them pay later", "The street remembers it: a better name every year.", { good = 1, pay = -0.05 }),
			plan("board", "A board for lost Hunters", "+2 reputation a year. Notes from families, pinned by the door.", { rep = 2 }),
		},
		calls = {
			call("A girl counting coins", "She is two short for the noodles.", { "Ring it up as paid", "good" }, { "Let her sweep the step for it", "rep" }),
			call("A crew on the way to a Gate", "They want everything hot you have, now.", { "Empty the hot shelf for them", "pay" }, { "Swap it for a few crystals", "crystals" }),
			call("Your landlord from before", "He says the light keeps him awake.", { "Turn the sign to the street", "good" }, { "Give him free coffee for a month", "rep" }),
			call("A man with a van", "Forty boxes of umbrellas. It has not rained in weeks.", { "Buy them cheap", "pay" }, { "Hand them out when it rains", "good" }),
		},
		trouble = { "The big fridge gave up", "Somebody drove into the crates" }, fix = "Fix it",
	},
	cafe = {
		doing = "Set the prices, know the regulars, keep the queue moving.", use = "till", staff = { "Barista Nell Ako", "Cook Ravi", "Waiter Sam" }, steps = { "Pour the coffee", "Carry it to the table" },
		plans = {
			plan("fair", "Fair prices", "People come back: a better name every year.", { good = 1 }),
			plan("high", "High prices", "More money now. People grumble.", { pay = 0.12, good = -1 }),
			plan("crews", "Feed the night shift", "+3 reputation a year.", { rep = 3, pay = -0.05 }),
		},
		calls = {
			call("Miners, just off shift", "Eleven of them. Nine chairs.", { "Find two more chairs", "good" }, { "Sell them the big breakfast", "pay" }),
			call("A regular, looking for his wallet", "He has sat at that table for a year.", { "It's on the house", "good" }, { "Write it down for later", "pay" }),
			call("A food writer", "She doesn't say she is one. She has a notebook.", { "Serve her like anyone", "good" }, { "Serve her the best thing you have", "rep" }),
			call("A couple", "They met in your queue. They want the place for a day.", { "Give it to them", "rep" }, { "Rent it to them", "pay" }),
		},
		trouble = { "The coffee machine burst", "The sign fell down" }, fix = "Fix it",
	},
	gear_shop = {
		doing = "Straps, potions, whetstones. Every Hunter needs them.", use = "gear", staff = { "Shopkeeper Marla Dene", "Stock boy Yun", "Fitter Greta" }, steps = { "Find it on the shelf", "Wrap it up" },
		plans = {
			plan("fair", "Fair prices", "A better name every year.", { good = 1 }),
			plan("sale", "A big sale", "One more caller a year.", { calls = 1 }),
			plan("best", "Only the best", "More money. Some can't pay it.", { pay = 0.12, good = -1 }),
		},
		calls = {
			call("A Healer with an empty bag", "She used her last potion on someone else.", { "Fill the bag", "good" }, { "Sell her a dozen", "pay" }),
			call("A guild's quartermaster", "Forty straps. Yesterday.", { "Charge the rush", "pay" }, { "Swap for crystals", "crystals" }),
			call("A boy with too-big boots", "They were his brother's.", { "Find his size", "good" }, { "Teach him to lace them", "rep" }),
		},
		trouble = { "Somebody broke the window", "The delivery went to the wrong street" }, fix = "Sort it out",
	},
	crystal_firm = {
		doing = "Buy low, sell high, and weigh it honestly.", use = "exchange", staff = { "Trader Silas Quill", "Weigher Bea", "Runner Tomo" }, steps = { "Weigh the stone", "Stamp the paper" },
		plans = {
			plan("honest", "Honest scales", "A better name every year.", { good = 1 }),
			plan("bold", "Bold trades", "More money. More can go wrong.", { pay = 0.12, calm = 1.4 }),
			plan("stock", "Keep some back", "4 crystals a year.", { crystals = 4 }),
		},
		calls = {
			call("A new Hunter", "It's his first crystal. He won't let go of it.", { "Tell him to keep it", "good" }, { "Pay him well for it", "rep" }),
			call("A jeweller", "Blue ones. All of them.", { "Sell her the lot", "pay" }, { "Swap for better ones", "crystals" }),
			call("A man in a long coat", "These fell off a truck, he says.", { "Call the Association", "rep" }, { "Send him away", "good" }),
		},
		trouble = { "The scales are off", "A buyer didn't pay" }, fix = "Set it right",
	},
	academy = {
		doing = "A school for the newly awakened, with your name on it.", use = "train", staff = { "Headmistress Orla Finch", "Teacher Bram", "Teacher Yui" }, steps = { "Take the class", "Mark the papers" },
		plans = {
			plan("free", "Free places", "+8 reputation a year. Costs a little.", { rep = 8, pay = -0.05 }),
			plan("exam", "Hard exams", "More money from proud parents.", { pay = 0.08 }),
			plan("safe", "Safety first", "Much less goes wrong.", { calm = 0.5 }),
		},
		calls = {
			call("A mother", "Her son awoke last week. He sets fire to things.", { "Take him in today", "good" }, { "Teach him yourself", "rep" }),
			call("The class of last year", "They all passed. They brought a cake.", { "Eat it with them", "good" }, { "Ask them to teach a day", "rep" }),
			call("A rich uncle", "He would like his nephew to pass.", { "Let the nephew try again", "good" }, { "Sell him extra lessons", "pay" }),
		},
		trouble = { "A class set fire to the gym", "A teacher quit" }, fix = "Put it out",
	},
	holdings = {
		doing = "The quiet office that owns a piece of everything.", use = "office", staff = { "Director Vera Lindqvist", "Lawyer Abe", "Analyst Noor" }, steps = { "Read the contract", "Sign it" },
		plans = {
			plan("steady", "Steady hands", "Much less goes wrong at any place.", { calmAll = 0.5 }),
			plan("grow", "Buy and grow", "More money. More can go wrong.", { pay = 0.08, calm = 1.4 }),
			plan("give", "A fund for the injured", "+10 reputation a year.", { rep = 10, pay = -0.03 }),
		},
		calls = {
			call("A rival firm", "They'd like to buy you. Politely.", { "Sell them one small thing", "pay" }, { "Buy something of theirs", "rep" }),
			call("A bakery", "Thirty years, one bad winter.", { "Help them through it", "good" }, { "Buy a share", "pay" }),
			call("The city", "They want a new bridge light. It has your name on it.", { "Pay for it", "rep" }, { "Pay for it, no name", "good" }),
		},
		trouble = { "A contract went missing", "The power is out on every floor" }, fix = "Find it",
	},
	aircraft = {
		doing = "Your own hangar. Fly where you like, for nothing.", use = "travel", staff = { "Pilot Anselm Roe", "Mechanic Dita" }, steps = { "Check the engine", "Clear the pad" },
		plans = {
			plan("own", "Only for you", "Much less goes wrong.", { calm = 0.5 }),
			plan("rescue", "Fly rescue teams", "+8 reputation a year.", { rep = 8 }),
			plan("hire", "Rent it out", "Money every year.", { pay = 0.15 }),
		},
		calls = {
			call("A mountain rescue team", "Fog on the pass, two climbers, one hour.", { "Fly them up", "rep" }, { "Lend them the pilot", "good" }),
			call("A singer", "She's late. Her band is not.", { "Take the fare", "pay" }, { "Take a front row seat", "rep" }),
			call("A Gate team", "The Gate is on an island. They are not.", { "Drop them off", "good" }, { "For a share of the crystals", "crystals" }),
		},
		trouble = { "A rotor is bent", "Birds in the hangar" }, fix = "See to it",
	},
	guards = {
		doing = "Your team's lodge. They come when you call.", use = "guards", staff = { "Captain Tamsin Vale", "Shield Boris", "Scout Ryo" }, steps = { "Read the report", "Walk the round" },
		plans = {
			plan("close", "Stay close", "Less goes wrong at any place.", { calmAll = 0.7 }),
			plan("streets", "Walk the streets", "+6 reputation a year.", { rep = 6 }),
			plan("hire", "Hire them out", "Money every year.", { pay = 0.2 }),
		},
		calls = {
			call("A shop owner", "Someone keeps breaking his window.", { "Post a guard for a week", "good" }, { "Catch who does it", "rep" }),
			call("A nervous banker", "He'd like four of them. Visible.", { "Rent him two", "pay" }, { "Teach his own men", "rep" }),
			call("A lost child", "She has decided the biggest one is her friend.", { "Take her home", "good" }, { "Find her parents on the radio", "rep" }),
		},
		trouble = { "The lodge flooded", "Two of them had a fight" }, fix = "Settle it",
	},
}

-- a home's rooms (the old apartment's three upgrades, at the same prices; they move with you)
P.ROOMS = {
	{ name = "Study", price = 120, gives = "+1 Intelligence each year (up to 100), and 1 Forge crystal for every Gate you clear." },
	{ name = "Workroom", price = 450, gives = "A finer forge at home. 8 million won a year, and a frame for every Gate you clear." },
	{ name = "Rune room", price = 1500, gives = "An enchanting circle at home. 35 million won a year, and a lens for every Gate you clear." },
}
-- how the home is done up (Hunter/HomeTouches draws it): three steps, everywhere in the house, and
-- they move house with you. bond: how much closer the family grows a year for it. rest: more
-- minutes of the head start a night in your own bed gives. rep: reputation a year
P.FINISH = {
	{ name = "Lived in", price = 30, bond = 1, rest = 1, gives = "Pictures, lamps on little tables, vases and carpets in every bare room." },
	{ name = "Well kept", price = 400, bond = 2, rest = 2, gives = "Panelled walls, mouldings, shelves and wall lamps." },
	{ name = "Splendid", price = 6000, bond = 3, rest = 3, rep = 5, gives = "Beams and chandeliers, statues, and long banners with your guild's logo." },
}
P.HOME_ADDRESS = {}
for i, id in (HomeDefs :: any).order do
	P.HOME_ADDRESS[i] = P.address(id)
end
P.RENTED = { name = "Rented Room", desc = "One warm room over the street. The rent is paid by the Association: every Hunter gets one.", tier = 0 }

-- what can stand on a set spot: furniture for a little money, trophies for bosses beaten, and
-- your own weapons
P.DECOR = {
	{ id = "f_plant", name = "Tall plant", price = 2 }, { id = "f_lamp", name = "Paper lamp", price = 3 },
	{ id = "f_books", name = "Bookcase", price = 6 }, { id = "f_tank", name = "Fish tank", price = 12 },
	{ id = "f_clock", name = "Tall clock", price = 15 }, { id = "f_armour", name = "Old armor", price = 40 },
	{ id = "f_piano", name = "Piano", price = 60 }, { id = "f_globe", name = "Gate globe", price = 90 },
	{ id = "f_records", name = "Record player", price = 8 }, { id = "f_cat", name = "Cat on a cushion", price = 20 },
	{ id = "f_telescope", name = "Telescope", price = 25 }, { id = "f_arcade", name = "Arcade machine", price = 30 },
	{ id = "f_drinks", name = "Drinks machine", price = 35 }, { id = "f_crystal", name = "Big Gate crystal", price = 150 },
	{ id = "f_fountain", name = "Small fountain", price = 200 }, { id = "f_throne", name = "Old throne", price = 500 },
	{ id = "f_statue", name = "Your statue", price = 1000 },
}
P.DECOR_BY_ID = {}
for _, d in P.DECOR do
	P.DECOR_BY_ID[d.id] = d
end
function P.spotsIn(id: string, tier: number): number
	return if id == "home" then (if tier <= 1 then 1 elseif tier >= 6 then 7 else 1 + tier) else math.min(3, 1 + math.clamp(tier, 1, 3) // 2 + 1)
end

-- ── reading a life ──────────────────────────────────────────────────────────
local function hash(s: string): number
	local h = 7
	for i = 1, #s do
		h = (h * 31 + string.byte(s, i)) % 2147483647
	end
	return h
end
local function roll(life: any, salt: string): number
	return (hash(tostring(life.id) .. ":" .. tostring(life.age) .. ":" .. salt) % 9973) / 9973
end
local function flags(life: any): any
	return if type(life.flags) == "table" then life.flags else {}
end

-- the home this life has now: { id?, name, tier, rooms, price, upkeep } (a rented room for everyone)
function P.home(life: any): any
	local h = type(life.home) == "table" and (HomeDefs :: any)[life.home.id]
	local rooms = math.clamp(math.floor(tonumber(flags(life).homeTier) or 0), 0, #P.ROOMS)
	if type(h) == "table" and h.tier then
		return { id = life.home.id, name = h.name, desc = h.desc, tier = h.tier, price = h.price, upkeep = h.upkeep, rooms = rooms, address = P.HOME_ADDRESS[h.tier] }
	end
	return { name = P.RENTED.name, desc = P.RENTED.desc, tier = P.RENTED.tier, price = 0, upkeep = 0, rooms = rooms, address = P.HOME_ADDRESS[1] }
end
-- the record of a place this life owns (the home always has one)
function P.record(life: any, id: string): any?
	local e = Assets.state(life)
	if id == "home" then
		if type(e.home) ~= "table" then
			e.home = {}
		end
		return e.home
	end
	local o = e.owned[id]
	return if type(o) == "table" and P.PLACES[id] and Assets.tierOf(life, id) > 0 then o else nil
end
function P.placeIds(life: any): { string }
	local out = { "home" }
	for _, a in Assets.LIST do
		if P.PLACES[a.id] and Assets.tierOf(life, a.id) > 0 then
			table.insert(out, a.id)
		end
	end
	return out
end
function P.tier(life: any, id: string): number
	return if id == "home" then P.home(life).tier else Assets.tierOf(life, id)
end
-- what a year at this place is worth (what a caller's thanks and a repair are counted from)
function P.worth(life: any, id: string): number
	if id == "home" then
		return math.max(25, P.home(life).price * 0.03)
	end
	local a = Assets.BY_ID[id]
	local t = a and a.tiers[Assets.tierOf(life, id)]
	return if not t then 0 elseif t.income > 0 then t.income else math.max(25, t.price * 0.03)
end
P.NONE = { name = "Nothing decided", line = "It runs as it always has.", fx = {} } -- (until you decide)
local function planOf(o: any, id: string): any
	local def = P.PLACES[id]
	for _, q in def.plans do
		if q.key == o.plan then
			return q
		end
	end
	return P.NONE
end
P.planOf = planOf
local function round1(n: number): number
	return if n < 10 then math.max(0.1, math.floor(n * 10 + 0.5) / 10) else math.floor(n + 0.5)
end

-- ── callers ─────────────────────────────────────────────────────────────────
-- what an answer gives, by its kind ("pay" | "rep" | "good" | "crystals")
function P.reward(life: any, id: string, kind: string, byHand: boolean): any
	local share = if byHand then 1 else P.AWAY_SHARE
	local worth = P.worth(life, id) * P.CALL_SHARE
	local tier = P.tier(life, id)
	if kind == "pay" then
		return { money = math.max(1, math.floor(worth * share + 0.5)) }
	elseif kind == "rep" then
		return { money = math.floor(worth * 0.35 * share + 0.5), rep = math.max(1, math.floor((2 + tier) * share + 0.5)) }
	elseif kind == "crystals" then
		local g = math.clamp(tier + (if worth > 100 then 2 elseif worth > 10 then 1 else 0), 1, 5)
		return { crystals = { g, math.max(1, math.floor(4 * share + 0.5)) } }
	end
	return { money = math.floor(worth * 0.5 * share + 0.5), good = if byHand then 1 else 0 }
end
function P.rewardText(r: any): string
	local bits = {}
	if (r.money or 0) > 0 then
		table.insert(bits, cash(r.money))
	end
	if (r.rep or 0) > 0 then
		table.insert(bits, "+" .. r.rep .. " reputation")
	end
	if r.crystals then
		table.insert(bits, string.format("%d %s crystals", r.crystals[2], Crafting.LETTERS[r.crystals[1]]))
	end
	if (r.good or 0) > 0 then
		table.insert(bits, "a better name")
	end
	return if #bits > 0 then table.concat(bits, ", ") else "thanks"
end
local function addRep(life: any, n: number)
	local w = life.work
	if type(w) == "table" then
		w.rep = math.max(0, (tonumber(w.rep) or 0) + n)
	else
		life.work = { rep = math.max(0, n), grade = 0, done = 0, kinds = {} }
	end
end
local function setGood(o: any, n: number)
	local g = math.clamp((tonumber(o.good) or 0) + n, 0, P.GOOD_MAX)
	o.good = if g > 0 then g else nil
end
local function give(life: any, o: any, r: any)
	life.money = (life.money or 0) + (r.money or 0)
	if (r.rep or 0) > 0 then
		addRep(life, r.rep)
	end
	if r.crystals then
		Crafting.gain(life, nil, r.crystals[1], r.crystals[2])
	end
	setGood(o, r.good or 0)
end

function P.answer(life: any, id: any, index: any, pick: any, byHand: boolean?): (string?, string?)
	local o = type(id) == "string" and P.record(life, id)
	local calls = o and type(o.calls) == "table" and o.calls
	local k = calls and calls[math.floor(tonumber(index) or 0)]
	local def = k and P.PLACES[id].calls[k]
	local ans = def and (if pick == "b" then def.b elseif pick == "a" then def.a else nil)
	if not ans then
		return nil, "Nobody is waiting for that any more."
	end
	local r = P.reward(life, id, ans[2], byHand == true)
	table.remove(calls, math.floor(tonumber(index) or 0))
	if #calls == 0 then
		o.calls = nil
	end
	give(life, o, r)
	return string.format("%s. %s: %s.", def.who, ans[1], P.rewardText(r)), nil
end

-- ── a shift of your own ─────────────────────────────────────────────────────
-- some places are for working in: once a year you do an hour there yourself (two steps), for what
-- that kind of place gives: a point in what the hall drills, money from the till, a better known name
P.SHIFTS = { training_hall = "stat", academy = "rep", corner_shop = "pay", cafe = "pay", studio = "rep", holdings = "pay" }
function P.shiftWhy(life: any, id: string): string?
	local o = P.record(life, id)
	if not o or not P.SHIFTS[id] then
		return "There is no shift to work here."
	elseif o.shift == (life.age or 0) then
		return "You did your hour here this year. The day book has the rest."
	end
	return nil
end
function P.shift(life: any, id: any): (string?, string?)
	local o = type(id) == "string" and P.record(life, id)
	local why = if o then P.shiftWhy(life, id) else "You don't own that."
	if why then
		return nil, why
	end
	o.shift = life.age or 0
	local kind = P.SHIFTS[id]
	if kind == "stat" then
		local stat = P.drill(life) or "strength"
		local v = type(life.stats) == "table" and tonumber(life.stats[stat]) or 0
		if v < 100 then
			life.stats[stat] = v + 1
			return string.format("An hour on your own mats. +1 %s.", if stat == "willpower" then "MP" else string.upper(string.sub(stat, 1, 1)) .. string.sub(stat, 2)), nil
		end
		kind = "rep"
	end
	local r = P.reward(life, id, kind, true)
	give(life, o, r)
	return string.format("A shift at the %s, by your own hand: %s.", P.name(life, id), P.rewardText(r)), nil
end

-- ── trouble ─────────────────────────────────────────────────────────────────
function P.fixCost(life: any, id: string): number
	return math.max(1, math.floor(P.worth(life, id) * 0.1 + 0.5))
end
function P.fix(life: any, id: any, byHand: boolean?): (string?, string?)
	local o = type(id) == "string" and P.record(life, id)
	if not o or not o.trouble then
		return nil, "Nothing is wrong there."
	end
	local what = P.PLACES[id].trouble[o.trouble] or "The trouble"
	if byHand then
		o.trouble = nil
		setGood(o, 1)
		return what .. ". You put it right yourself, and people saw it.", nil
	end
	local cost = P.fixCost(life, id)
	if (life.money or 0) < cost then
		return nil, string.format("A repair costs %s (you have %s). Go there and do it yourself for nothing.", cash(cost), cash(math.floor(life.money or 0)))
	end
	life.money -= cost
	o.trouble = nil
	return string.format("%s. Repaired for %s.", what, cash(cost)), nil
end

-- ── the yearly decision, and who works there ────────────────────────────────
function P.plan(life: any, id: any, key: any): (string?, string?)
	local o = type(id) == "string" and P.record(life, id)
	if not o then
		return nil, "You don't own that."
	end
	for _, q in P.PLACES[id].plans do
		if q.key == key then
			o.plan = q.key
			return string.format("%s: %s. %s", P.name(life, id), q.name, q.line), nil
		end
	end
	return nil, "That can't be chosen here."
end
local function relOf(life: any, rel: any): any?
	for _, r in life.relations or {} do
		if r.id == rel and r.alive ~= false and not r.dead then
			return r
		end
	end
	return nil
end
local KIN = { partner = true, child = true, sibling = true, mother = true, father = true, grandparent = true, friend = true }
local function canWork(r: any): boolean
	return KIN[r.kind] == true and (tonumber(r.age) or 0) >= 16
end
-- who of the family could work there
function P.kinFor(life: any): { any }
	local out, busy = {}, {}
	for _, id in P.placeIds(life) do
		local o = P.record(life, id)
		for _, s in (o and o.staff) or {} do
			if s.kin then
				busy[s.kin] = id
			end
		end
	end
	for _, r in life.relations or {} do
		if r.alive ~= false and not r.dead and canWork(r) then
			table.insert(out, { kin = r.id, name = r.name or "Someone", kind = r.kind, at = busy[r.id] })
		end
	end
	return out
end
-- family to work there (one at a time); hire(life, id, nil) lets them go again
function P.hire(life: any, id: any, opts: any?): (string?, string?)
	local o = type(id) == "string" and id ~= "home" and P.record(life, id)
	if not o then
		return nil, "You don't own that."
	end
	local kin = type(opts) == "table" and opts.kin
	if kin == nil then
		local s = o.staff and o.staff[1]
		o.staff = nil
		return (if s then s.name .. " doesn't work there any more." else "The usual staff runs it."), nil
	end
	local r = relOf(life, kin)
	if not r or not canWork(r) then
		return nil, "They can't work there."
	end
	for _, other in P.placeIds(life) do
		local q = P.record(life, other)
		if q and q.staff and q.staff[1] and q.staff[1].kin == kin then
			q.staff = nil
		end
	end
	o.staff = { { name = r.name, kin = kin, since = life.age } }
	return string.format("%s works at the %s now. Less will go wrong there.", r.name, P.name(life, id)), nil
end

function P.name(life: any, id: string): string
	if id == "home" then
		return P.home(life).name
	end
	local a = Assets.BY_ID[id]
	local t = a and a.tiers[Assets.tierOf(life, id)]
	return (t and t.name) or (a and a.name) or id
end

-- ── rooms, trophies and set spots ───────────────────────────────────────────
function P.addRoom(life: any): (string?, string?)
	local f = life.flags
	local n = math.floor(tonumber(f.homeTier) or 0)
	local r = P.ROOMS[n + 1]
	if not r then
		return nil, "Your home has every room."
	end
	if (life.money or 0) < r.price then
		return nil, string.format("The %s costs %s (you have %s).", string.lower(r.name), cash(r.price), cash(math.floor(life.money or 0)))
	end
	life.money -= r.price
	f.homeTier = n + 1
	return string.format("Your home has a %s now. %s", string.lower(r.name), r.gives), nil
end
function P.finishOf(life: any): number
	local e = type(life.estate) == "table" and life.estate
	return math.clamp(math.floor(tonumber(e and e.finish) or 0), 0, #P.FINISH)
end
function P.addFinish(life: any): (string?, string?)
	local n = P.finishOf(life)
	local f = P.FINISH[n + 1]
	if not f then
		return nil, "Your home can't be done up any finer."
	end
	if (life.money or 0) < f.price then
		return nil, string.format("Doing it up costs %s (you have %s).", cash(f.price), cash(math.floor(life.money or 0)))
	end
	life.money -= f.price
	Assets.state(life).finish = n + 1
	return "Your home is " .. string.lower(f.name) .. " now. Go and look.", nil
end
-- its colours: free, as often as you like. Only a name the shared list has
function P.lookOf(life: any): string?
	local e = type(life.estate) == "table" and life.estate
	return if e and type(e.look) == "string" then e.look else nil
end
function P.setLook(life: any, look: any, known: any): (string?, string?)
	if type(look) ~= "string" or not known[look] then
		return nil, "Pick one of the colours."
	end
	Assets.state(life).look = if look == "own" then nil else look
	return known[look].name .. ".", nil
end
function P.trophy(life: any, kind: any)
	if type(kind) ~= "string" or type(life) ~= "table" then
		return
	end
	local e = Assets.state(life)
	e.trophies = if type(e.trophies) == "table" then e.trophies else {}
	e.trophies[string.sub(kind, 1, 40)] = true
end
local function ownsGear(life: any, gear: string): boolean
	for _, v in life.gear or {} do
		if v == gear then
			return true
		end
	end
	return table.find(life.stash or {}, gear) ~= nil or table.find(life.wardrobe or {}, gear) ~= nil
end
P.ownsGear = ownsGear
-- what stands on each spot of a place, only what still is yours
function P.decorOf(life: any, id: string): { [number]: string }
	local out = {}
	local e = type(life.estate) == "table" and life.estate
	local d = e and type(e.decor) == "table" and e.decor[id]
	for spot, item in (if type(d) == "table" then d else {}) :: any do
		local n = tonumber(spot)
		if n and type(item) == "string" then
			local head = string.sub(item, 1, 2)
			if P.DECOR_BY_ID[item] or (head == "t_" and type(e.trophies) == "table" and e.trophies[string.sub(item, 3)]) or (head == "w_" and ownsGear(life, item)) then
				out[n] = item
			end
		end
	end
	return out
end
-- a set spot you left alone shows what is yours anyway: the weapon in your hand on a rack (at home,
-- the smithy and the guild tower), then the trophies of the bosses you beat
local RACKS = { home = true, workshop = true, guild_tower = true }
function P.showing(life: any, id: string): { [number]: string }
	local on = P.decorOf(life, id)
	local used, mine = {}, {}
	for _, item in on do
		used[item] = true
	end
	local hand = type(life.gear) == "table" and life.gear.weapon
	if RACKS[id] and type(hand) == "string" and string.sub(hand, 1, 2) == "w_" and not used[hand] then
		table.insert(mine, hand)
	end
	local e = Assets.state(life)
	local won = {}
	for kind in (if type(e.trophies) == "table" then e.trophies else {}) :: any do
		if not used["t_" .. kind] then
			table.insert(won, "t_" .. kind)
		end
	end
	table.sort(won)
	for _, t in won do
		table.insert(mine, t)
	end
	local out, k = {}, 1
	for n = 1, P.spotsIn(id, P.tier(life, id)) do
		out[n] = on[n]
		if not out[n] and mine[k] then
			out[n], k = mine[k], k + 1
		end
	end
	return out
end
function P.setDecor(life: any, id: any, spot: any, item: any): (string?, string?)
	if type(id) ~= "string" or not P.PLACES[id] or not P.record(life, id) then
		return nil, "You don't own that."
	end
	local n = math.floor(tonumber(spot) or 0)
	if n < 1 or n > P.spotsIn(id, P.tier(life, id)) then
		return nil, "There is no such spot."
	end
	local e = Assets.state(life)
	local all = if type(e.decor) == "table" then e.decor else {}
	local d = if type(all[id]) == "table" then all[id] else {}
	-- (kept by a word, not a number: a save's list with holes comes back wrong)
	local key = tostring(n)
	if item == nil or item == "" then
		d[key] = nil
		all[id] = if next(d) then d else nil
		e.decor = all
		return "The spot is empty again.", nil
	end
	if type(item) ~= "string" then
		return nil, "That can't stand there."
	end
	local head = string.sub(item, 1, 2)
	local said
	local f = P.DECOR_BY_ID[item]
	if f then
		if not (type(e.bought) == "table" and e.bought[item]) then
			if (life.money or 0) < f.price then
				return nil, string.format("It costs %s (you have %s).", cash(f.price), cash(math.floor(life.money or 0)))
			end
			life.money -= f.price
			e.bought = if type(e.bought) == "table" then e.bought else {}
			e.bought[item] = true
			said = string.format("%s, for %s. It's yours for every place you own.", f.name, cash(f.price))
		else
			said = f.name .. "."
		end
	elseif head == "t_" then
		if not (type(e.trophies) == "table" and e.trophies[string.sub(item, 3)]) then
			return nil, "Beat that boss first."
		end
		said = "The trophy hangs where everyone sees it."
	elseif head == "w_" then
		if not ownsGear(life, item) then
			return nil, "You don't have that weapon."
		end
		for k, v in d do
			if v == item then
				d[k] = nil
			end
		end
		said = "It rests on the rack. You can still use it."
	else
		return nil, "That can't stand there."
	end
	d[key] = item
	all[id] = d
	e.decor = all
	return said, nil
end

-- ── living there ────────────────────────────────────────────────────────────
-- a night in your own bed: your next Gate starts well (server/HunterLive reads and spends it)
-- what living somewhere does for you: this life's home and how it is done up, or another home (`id`)
-- and another step of doing it up (`finish`): { dmg, minutes, bond, train, rep, income, storage }
P.RENT = { rest = { 0.05, 3 } }
function P.lives(life: any, id: string?, finish: number?): any
	local d: any = (HomeDefs :: any)[id or P.home(life).id or ""]
	d = if type(d) == "table" and d.tier then d else P.RENT
	local f: any = P.FINISH[finish or P.finishOf(life)] or {}
	return { dmg = 1 + d.rest[1], minutes = d.rest[2] + (f.rest or 0), bond = (d.bond or 0) + (f.bond or 0), train = d.train or 0, rep = f.rep or 0, income = d.income or 0, storage = d.storage or 0, renown = d.renown or 0 }
end
-- the same in words, a line each, for its page: { id, what, now }
function P.living(life: any, id: string?, finish: number?): { any }
	local x = P.lives(life, id, finish)
	local none = "Nothing yet"
	local out = {
		{ id = "rest", what = "Rest", now = string.format("+%d%% damage, %d min", math.floor((x.dmg - 1) * 100 + 0.5), x.minutes), sub = "Sleep before a Gate." },
		{ id = "family", what = "Family", now = if x.bond > 0 then "+" .. x.bond .. " closer a year" else none, sub = "All who like you." },
		{ id = "stats", what = "Training", now = if x.train > 0 then "+" .. x.train .. " a year" else none, sub = "To your best stat." },
		{ id = "money", what = "Money", now = if x.income > 0 then cash(x.income) else none, sub = "A year, from guests." },
		{ id = "bag", what = "Space", now = if x.storage > 0 then "+" .. x.storage .. " things" else none, sub = "Bag and wardrobe." },
	}
	for _, l in out do
		l.none = l.now == none or nil
	end
	if x.rep > 0 then
		table.insert(out, { id = "name", what = "Reputation", now = "+" .. x.rep .. " a year", sub = "People talk about it." })
	end
	return out
end
local function restWords(life: any): string
	local x = P.lives(life)
	return string.format("+%d%% damage for the first %d minutes of your next Gate", math.floor((x.dmg - 1) * 100 + 0.5), x.minutes)
end
function P.sleep(life: any, loops: any?): string
	local e = Assets.state(life)
	-- (once a year it does more than heal: LifeHome.homeRest)
	local long = loops and loops.homeRest(life)
	if long and not e.slept then
		e.slept = true
		return "You sleep till ten in your own bed, and feel better than you have for a while. " .. restWords(life) .. "."
	end
	if e.slept then
		return "You are well rested already: " .. restWords(life) .. "."
	end
	e.slept = true
	return "You sleep like a stone. Full Health, and " .. restWords(life) .. "."
end
function P.wakeInGate(life: any): any?
	local e = type(life.estate) == "table" and life.estate
	if e and e.slept then
		e.slept = nil
		local x = P.lives(life)
		return { dmg = x.dmg, seconds = x.minutes * 60, say = string.format("Well rested: +%d%% damage for %d minutes.", math.floor((x.dmg - 1) * 100 + 0.5), x.minutes) }
	end
	return nil
end
-- who lives with you, or has come by: your partner and children first, then the rest of the family
local AT_HOME = { partner = 1, child = 2, mother = 3, father = 3, sibling = 4, grandparent = 5, friend = 6 }
function P.atHome(life: any, most: number, loops: any?): { any }
	local list = {}
	-- (who lives with you, by the life's own word: LifeHome.homePeople)
	local lives = {}
	if loops then
		for i, r in loops.homePeople(life) do
			lives[r.id] = i
		end
	end
	for _, r in life.relations or {} do
		local n = AT_HOME[r.kind]
		if lives[r.id] then
			table.insert(list, { id = r.id, name = r.name or r.first or "Someone", kind = r.kind, age = tonumber(r.age) or 30, n = lives[r.id] - 10000, lives = true })
		elseif n and r.alive ~= false and not r.dead and (tonumber(r.bond) or 0) >= 35 and (n ~= 2 or (tonumber(r.age) or 0) < 22 or (tonumber(r.bond) or 0) >= 60) then
			table.insert(list, { id = r.id, name = r.name or r.first or "Someone", kind = r.kind, age = tonumber(r.age) or 30, n = n * 1000 - (tonumber(r.bond) or 0) })
		end
	end
	table.sort(list, function(a, b)
		if a.n ~= b.n then
			return a.n < b.n
		end
		return tostring(a.id) < tostring(b.id)
	end)
	for k = #list, most + 1, -1 do
		list[k] = nil
	end
	return list
end
-- an hour with somebody at home: once a year each, and you grow closer
local HOUR = { "%s made too much soup. You eat all of it.", "You and %s fix the tap. It still drips.", "%s wants to hear about the Gate. You leave out the bad part.", "You and %s say nothing for an hour. It is a good hour.", "%s falls asleep on your shoulder.", "%s beats you at cards, again." }
function P.homeTalk(life: any, rel: any, loops: any?, sim: any?): (string?, string?)
	local r = relOf(life, rel)
	if not r then
		return nil, "They went out."
	end
	local o = P.record(life, "home")
	o.talks = if type(o.talks) == "table" and o.talksAge == life.age then o.talks else {}
	o.talksAge = life.age
	local key = tostring(rel)
	if o.talks[key] then
		-- (they still have something to say, by how things are: LifeHome.homeLine)
		return if loops then string.format("%s: %s", tostring(r.first or r.name), loops.homeLine(life, r)) else string.format("%s: \"Go on. I'm fine here.\"", tostring(r.name)), nil
	end
	o.talks[key] = true
	-- (time together, the first in a year: the life's own loop moves the bond and the home)
	if not (loops and sim and loops.homeTalk(sim, life, r.id)) then
		r.bond = math.clamp((tonumber(r.bond) or 50) + 3, 0, 100)
	end
	return string.format(HOUR[math.floor(roll(life, "h" .. key) * #HOUR) + 1], tostring(r.name)) .. " You are closer.", nil
end
-- a party at your place: once a year, for everybody who likes you
P.PARTY = { [0] = 1, 2, 5, 12, 40, 150, 500 }
P.PARTY_BOND, P.PARTY_SECONDS = 4, 180
function P.partyWhy(life: any): string?
	if P.record(life, "home").partied == life.age then
		return "One party a year. The neighbours are still asleep."
	end
	local cost = P.PARTY[P.home(life).tier] or 1
	return if (life.money or 0) < cost then "A party costs " .. cash(cost) .. "." else nil
end
function P.party(life: any): (string?, string?)
	local why = P.partyWhy(life)
	if why then
		return nil, why
	end
	life.money -= P.PARTY[P.home(life).tier] or 1
	P.record(life, "home").partied = life.age
	local n = 0
	for _, r in life.relations or {} do
		if r.alive ~= false and not r.dead and r.kind ~= "rival" and type(r.bond) == "number" and r.bond >= 30 then
			r.bond = math.clamp(r.bond + P.PARTY_BOND, 0, 100)
			n += 1
		end
	end
	return if n > 0 then string.format("Everybody came, and stayed too long. You are closer to %d %s.", n, if n == 1 then "person" else "people") else "A few neighbours come by. Somebody brings a cake.", nil
end
-- what your home could be next: the room to add, and the next house, for the UPGRADE board
function P.nextHome(life: any): any
	local h = P.home(life)
	local out: any = { room = P.ROOMS[h.rooms + 1], roomN = h.rooms + 1 }
	local id = (HomeDefs :: any).order[h.tier + 1]
	local d = id and (HomeDefs :: any)[id]
	if d then
		out.home = { id = id, name = d.name, price = d.price, pay = d.price - (if h.id then math.floor(h.price * 0.5 + 0.5) else 0), adds = d.adds, storage = d.storage, tier = d.tier }
	end
	return out
end

-- ── a year passes (Assets.year calls these) ─────────────────────────────────
-- how much more or less a place earns this year: its plan, its name, its trouble
function P.incomeShare(life: any, id: string, o: any): number
	local fx = planOf(o, id).fx
	return math.max(0, 1 + (fx.pay or 0) + math.min(P.GOOD_MAX, tonumber(o.good) or 0) * P.GOOD_EACH) * (if o.trouble then 1 - P.TROUBLE_CUT else 1)
end
-- what a plan pays (or costs) at a place that has no income of its own
function P.planPay(life: any, id: string, o: any): number
	local a = Assets.BY_ID[id]
	local t = a and a.tiers[Assets.tierOf(life, id)]
	if id ~= "home" and (not t or t.income > 0) then
		return 0
	end
	return math.floor(P.worth(life, id) * (planOf(o, id).fx.pay or 0) + 0.5)
end
-- the stat the training hall drills (nil: the best one)
function P.drill(life: any): string?
	local o = P.record(life, "training_hall")
	return if o then planOf(o, "training_hall").fx.stat else nil
end

-- the plans' own effects, then what the new year brings: callers, and maybe one trouble
function P.year(sim: any, life: any, _report: any?): any
	local e = Assets.state(life)
	local ids = P.placeIds(life)
	local got: any = { rep = 0, crystals = 0, notes = {} }
	local calmAll = 1
	for _, id in ids do
		local o = P.record(life, id)
		if o and not o.shut then
			local fx = planOf(o, id).fx
			calmAll *= fx.calmAll or 1
			got.rep += fx.rep or 0
			setGood(o, fx.good or 0)
			if fx.crystals then
				Crafting.gain(life, nil, math.clamp(P.tier(life, id) + 1, 1, 5), fx.crystals)
				got.crystals += fx.crystals
			end
			if fx.rest and sim and type(life.stats) == "table" and sim.vital then
				life.stats[sim.vital] = math.max(life.stats[sim.vital] or 0, sim:maxHealthOf(life))
			end
			if fx.bond then
				for _, r in life.relations or {} do
					if r.alive ~= false and not r.dead and r.kind ~= "rival" and type(r.bond) == "number" then
						r.bond = math.clamp(r.bond + fx.bond, 0, 100)
					end
				end
			end
			-- (a home people like to be in)
			local f = if id == "home" then P.lives(life) else nil
			if f then
				got.rep += f.rep
				for _, r in life.relations or {} do
					if r.alive ~= false and not r.dead and r.kind ~= "rival" and type(r.bond) == "number" then
						r.bond = math.clamp(r.bond + f.bond, 0, 100)
					end
				end
			end
			-- (family who moved on or died don't work there any more)
			local s = o.staff and o.staff[1]
			if s and s.kin and not relOf(life, s.kin) then
				o.staff = nil
				table.insert(got.notes, s.name .. " doesn't work at the " .. P.name(life, id) .. " any more")
			end
		end
		o.calls = nil
	end
	if got.rep > 0 and flags(life).licensed then
		addRep(life, got.rep)
	end
	if (life.age or 0) < 18 then
		return got
	end
	-- who calls: a place at a time, in an order of the year's own, until enough wait
	local order = table.clone(ids)
	table.sort(order, function(a, b)
		return roll(life, "o" .. a) < roll(life, "o" .. b)
	end)
	local left = P.MAX_CALLS
	for round = 1, 3 do
		for _, id in order do
			local o = P.record(life, id)
			local want = (if id == "home" then 1 elseif P.tier(life, id) >= 2 then 2 else 1) + (planOf(o, id).fx.calls or 0)
			-- (the rented room: nobody calls until you have somewhere of your own)
			local own = id ~= "home" or life.home ~= nil
			if left > 0 and own and not o.shut and round <= want then
				local list = P.PLACES[id].calls
				local k = (math.floor(roll(life, "c" .. id) * #list) + (round - 1)) % #list + 1
				o.calls = o.calls or {}
				table.insert(o.calls, k)
				left -= 1
			end
		end
	end
	-- one trouble at most, and none while another stands
	local sick = false
	for _, id in ids do
		sick = sick or P.record(life, id).trouble ~= nil
	end
	if not sick and #ids > 1 and roll(life, "t") < P.TROUBLE_CHANCE * calmAll then
		local pick, best = nil, 0
		for _, id in ids do
			local o = P.record(life, id)
			if id ~= "home" and not o.shut then
				local w = roll(life, "w" .. id) * (planOf(o, id).fx.calm or 1) * (if o.staff then 0.5 else 1)
				if w > best then
					pick, best = id, w
				end
			end
		end
		-- (a careful plan, or family at the counter, and it doesn't happen at all)
		if pick and best > 0.45 then
			local o = P.record(life, pick)
			o.trouble = 1 + math.floor(roll(life, "k") * #P.PLACES[pick].trouble)
			table.insert(got.notes, P.name(life, pick) .. ": " .. string.lower(string.sub(P.PLACES[pick].trouble[o.trouble], 1, 1)) .. string.sub(P.PLACES[pick].trouble[o.trouble], 2))
		end
	end
	e.waiting = P.waiting(life)
	return got
end

function P.waiting(life: any): number
	local n = 0
	for _, id in P.placeIds(life) do
		local o = P.record(life, id)
		n += #(o.calls or {}) + (if o.trouble then 1 else 0)
	end
	return n
end

-- ── old saves ───────────────────────────────────────────────────────────────
-- The apartment of before was a second home beside the one bought in the shop. Its three upgrades are
-- rooms of your home now, whatever home that is: nothing is lost and nothing is asked twice. Said once.
local function apartment(life: any): string?
	local f = flags(life)
	local rooms = math.floor(tonumber(f.homeTier) or 0)
	if f.places_told or type(life.flags) ~= "table" then
		return nil
	end
	life.flags.places_told = true
	if rooms <= 0 then
		return nil
	end
	local names = {}
	for i = 1, math.min(rooms, #P.ROOMS) do
		table.insert(names, string.lower(P.ROOMS[i].name))
	end
	return string.format("Your apartment and your home are one place now: %s. Everything you paid for came along: %s.", P.home(life).name, table.concat(names, ", "))
end

-- everything an old save had under another name, said once in one line (nil: nothing to say)
function P.migrate(life: any): string?
	Assets.adopt(life)
	local said = apartment(life)
	if flags(life).corner_shop_came then
		life.flags.corner_shop_came = nil
		said = (if said then said .. " " else "") .. "Your corner shop has a door now: go in, upgrade it, decide what it does. It pays what it always paid."
	end
	return said
end

-- ── the MY PLACES screen ────────────────────────────────────────────────────
function P.viewOf(life: any, id: string): any
	local o = P.record(life, id)
	if not o then
		return nil
	end
	local def = P.PLACES[id]
	local q = planOf(o, id)
	local v: any = { id = id, name = P.name(life, id), doing = def.doing, address = P.address(id), plan = q.key, plans = {}, calls = {}, staff = {}, good = o.good, goodMax = P.GOOD_MAX, tier = P.tier(life, id), fixes = def.fix, use = def.use, shift = P.SHIFTS[id] and P.shiftWhy(life, id) == nil or nil }
	for _, x in def.plans do
		table.insert(v.plans, { key = x.key, name = x.name, line = x.line })
	end
	for i, k in o.calls or {} do
		local c = def.calls[k]
		if c then
			table.insert(v.calls, {
				i = i, who = c.who, ask = c.ask, steps = def.steps,
				a = { text = c.a[1], here = P.rewardText(P.reward(life, id, c.a[2], true)), away = P.rewardText(P.reward(life, id, c.a[2], false)) },
				b = { text = c.b[1], here = P.rewardText(P.reward(life, id, c.b[2], true)), away = P.rewardText(P.reward(life, id, c.b[2], false)) },
			})
		end
	end
	if o.trouble then
		v.trouble = { what = def.trouble[o.trouble] or "Something is wrong", cost = P.fixCost(life, id), fix = def.fix }
	end
	for i = 1, math.min(#def.staff, v.tier) do
		table.insert(v.staff, { name = def.staff[i] })
	end
	local s = o.staff and o.staff[1]
	if s then
		table.insert(v.staff, 1, { name = s.name, kin = s.kin, since = s.since })
	end
	-- (its set spots)
	v.spots = {}
	local on = P.decorOf(life, id)
	for n = 1, P.spotsIn(id, v.tier) do
		v.spots[n] = on[n] or ""
	end
	return v
end
function P.view(sim: any, life: any): any
	local out: any = { places = {}, waiting = P.waiting(life), kin = P.kinFor(life), homes = {} }
	for _, id in P.placeIds(life) do
		out.places[id] = P.viewOf(life, id)
	end
	local h = P.home(life)
	local hv = out.places.home
	hv.home = h.id
	hv.address, hv.desc = h.address, h.desc
	hv.rooms, hv.upkeep = h.rooms, h.upkeep
	hv.sellFor = if h.id then math.floor(h.price * 0.5 + 0.5) else nil
	hv.roomList = P.ROOMS
	hv.finish, hv.finishList, hv.look = P.finishOf(life), P.FINISH, P.lookOf(life) or "own"
	hv.living, hv.restWords = P.living(life), restWords(life)
	-- (what the next step of doing it up brings, said the same way)
	hv.finishGives = {}
	for i, f in P.FINISH do
		hv.finishGives[i] = string.format("Your family grows %d closer a year for it, and a night's rest lasts %d minute%s longer%s.", f.bond, f.rest, if f.rest == 1 then "" else "s", if f.rep then ". +" .. f.rep .. " reputation a year" else "")
	end
	hv.next = P.nextHome(life)
	hv.party = { cost = P.PARTY[h.tier] or 1, why = P.partyWhy(life) }
	hv.slept = Assets.state(life).slept
	hv.showing = P.showing(life, "home")
	for i, id in (HomeDefs :: any).order do
		local d = (HomeDefs :: any)[id]
		table.insert(out.homes, { id = id, name = d.name, desc = d.desc, price = d.price, upkeep = d.upkeep, storage = d.storage, adds = d.adds, tier = d.tier, address = P.HOME_ADDRESS[i], living = P.living(life, id), owned = h.id == id or nil })
	end
	out.decor = {}
	local e = Assets.state(life)
	for _, d in P.DECOR do
		table.insert(out.decor, { id = d.id, name = d.name, price = d.price, have = (type(e.bought) == "table" and e.bought[d.id]) or nil })
	end
	out.trophies = {}
	for kind in (if type(e.trophies) == "table" then e.trophies else {}) :: any do
		table.insert(out.trophies, kind)
	end
	table.sort(out.trophies)
	return out
end

-- (Assets.year reads the rules from here: this file knows Assets, so Assets can't ask for it by name)
Assets.places = P
return P
