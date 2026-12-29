--!strict
--[[
	WHAT THE LIVE CITY'S NEWS SAYS AT EACH STAGE OF A GATE (server/HunterLive/init: the news
	screen in the plaza, the incident list, the Gate tracker). Each stage has a pool of lines;
	the one said is picked from the lines for any Gate, and (weighted more) those for its rank
	(small, mid or big), its kind of place, the world's mode (High-Danger) and whether a Red Gate
	or a Dungeon Break is in it. The same line never comes twice in a row for a stage.

		Broadcasts.line(stage, ctx, rand?) -> string
		    stage  "appeared" "discovered" "police" "reading" "raid" "red" "break" "relief"
		           "relief_guild" (ctx.guild: whose Gate it was)
		    ctx    { place = label, rank = 1..6, kind = a place kind (street, plaza, station,
		             park, riverside, residential, industrial, construction, parking, rooftop),
		             mode = "normal" | "crisis", red = bool (it has turned red),
		             broke = bool (its break is spreading: the engine's break_spread, zone_lost) }
		Broadcasts.pool(stage, ctx) -> { { text, weight } }   (what it picks from)
		Broadcasts.reset()                                       (forgets the last lines)

	(The life sim's own headlines are Engine/HunterWorld's: the resolved and aftermath stages
	still read those.) Words a young player can read: no gore, nothing grim.
]]

local Broadcasts = {}

local RANKS = { "E", "D", "C", "B", "A", "S" }

-- each stage: any (every Gate), low / mid / high (E-D, C-B, A-S), place[kind], crisis, red, broke
Broadcasts.POOLS = {
	appeared = {
		any = {
			"A Gate has opened at {place}.",
			"A new Gate has torn open at {place}.",
			"Reports of a Gate at {place}. Please keep clear.",
			"A Gate just appeared at {place}. A reading will follow.",
			"Gate alert: a rift has opened at {place}.",
		},
		low = { "A small Gate has opened at {place}. It looks weak, but keep your distance." },
		mid = { "A Gate has opened at {place}. Its glow is steady and strong." },
		high = { "A huge Gate has opened at {place}. The air around it is humming.", "Something big has opened at {place}. Witnesses say the ground is shaking." },
		place = {
			street = { "Traffic is stopping on {place}: a Gate has opened in the road." },
			plaza = { "Crowds are backing away from a Gate at {place}." },
			station = { "Trains are on hold: a Gate has opened at {place}." },
			park = { "Joggers report a Gate at {place}." },
			riverside = { "A Gate has opened by the water at {place}." },
			residential = { "Residents report a Gate at {place}. Please stay indoors." },
			industrial = { "Workers are leaving {place}: a Gate has opened there." },
			construction = { "Work has stopped at {place}: a Gate has opened on site." },
			parking = { "A Gate has opened at {place}. Drivers, leave your cars and walk away." },
			rooftop = { "Look up! A Gate has opened on {place}.", "A Gate is glowing on {place}. A stair is going up for the Hunters." },
		},
		crisis = { "High-Danger alert: another Gate, at {place}.", "Another Gate opens, this time at {place}. The city is stretched thin." },
	},
	discovered = {
		any = {
			"Gate at {place}: police are on their way.",
			"Police are heading to the Gate at {place}.",
			"Sirens near {place}: officers are coming to hold the Gate.",
			"The Gate at {place} is confirmed. Police are on the way.",
		},
		high = { "A big Gate at {place}: every police unit nearby is responding." },
		place = {
			street = { "Police are closing {place} to traffic." },
			station = { "Station staff are clearing {place} while the police arrive." },
			park = { "Park wardens are clearing {place} for the police." },
			residential = { "Police are on their way to {place}. Residents, stay inside for now." },
			rooftop = { "Police are on their way to {place}. Keep off the stairs." },
		},
		crisis = { "Police are stretched across the city, but a car is heading to {place}." },
	},
	police = {
		any = {
			"Cordon up at {place}. The Association's measurement team is coming.",
			"Police tape is up around {place}. The Association is on its way to measure the Gate.",
			"Officers have closed off {place}. Waiting on the Association's reading.",
			"The street around {place} is sealed. The measurement team is close.",
		},
		high = { "A wide cordon goes up at {place}: this Gate is a big one." },
		place = {
			plaza = { "The plaza is cleared and taped off at {place}. Measurement team inbound." },
			riverside = { "The walk is closed at {place}. The measurement team is coming by the bridge." },
		},
		crisis = { "A thin cordon is up at {place}. The Association is sending whoever it can." },
	},
	reading = {
		any = {
			"{Rank} reading at {place}. Raid rights are being assigned.",
			"The Association has measured the Gate at {place}: {rank}.",
			"It's a {rank} Gate at {place}. Guilds are bidding for the raid.",
		},
		low = { "Only {rank} at {place}. A small team will handle it." },
		mid = { "{Rank} at {place}: a proper raid team is being put together." },
		high = { "{Rank} reading at {place}! The top guilds are being called in.", "The meters jumped at {place}: {rank}. Everyone else, stay well back." },
		crisis = { "{Rank} at {place}. In a year like this, the raid can't wait." },
	},
	raid = {
		any = {
			"A raid team is going into the {rank} Gate at {place}.",
			"Hunters are stepping through the Gate at {place}.",
			"The raid at {place} has begun: a {rank} Gate, a full team.",
		},
		low = { "A small team of Hunters walks into the {rank} Gate at {place}." },
		high = { "An elite raid team enters the {rank} Gate at {place}. The city holds its breath." },
		crisis = { "A raid team goes in at {place}, short on Hunters. Good luck to them." },
	},
	red = {
		any = {
			"The Gate at {place} has turned RED. The raid team is sealed inside.",
			"RED GATE at {place}: the way out has closed behind the raid team.",
			"The Gate at {place} glows red. Nobody inside can leave until it's cleared.",
		},
		high = { "A RED {rank} Gate at {place}. The sealed team will need everything they've got." },
		crisis = { "Another Red Gate, at {place}. The raid team inside is on its own." },
		red = { "The Gate at {place} went red the moment the raid stepped in. The door is shut." },
	},
	["break"] = {
		any = {
			"DUNGEON BREAK at {place}: {rank} monsters are in the streets.",
			"DUNGEON BREAK! Monsters are pouring out of the Gate at {place}.",
			"The Gate at {place} has broken. {Rank} monsters are loose: get to a shelter.",
			"Alarm at {place}: the Gate broke before the raid. Monsters in the streets.",
		},
		high = { "DUNGEON BREAK at {place}: {rank} monsters. This is a city-wide emergency." },
		place = {
			street = { "Monsters are spilling onto {place}. Drivers, leave your cars and get clear." },
			park = { "Monsters are loose at {place}. Leave the park now." },
			station = { "DUNGEON BREAK at {place}: the station is being cleared." },
			residential = { "Monsters at {place}! Residents, go to the nearest shelter." },
			plaza = { "DUNGEON BREAK at {place}: the crowd is running for the shelters." },
			rooftop = { "DUNGEON BREAK on {place}: monsters are coming down to the street." },
		},
		crisis = { "DUNGEON BREAK at {place}. The city is stretched thin: every Hunter is needed." },
		broke = { "The break at {place} is spreading past the cordon. Every Hunter is needed.", "Monsters from {place} are moving into the next streets. Shelters are open." },
	},
	relief = {
		any = {
			"Hunters have arrived at the break at {place}.",
			"Association Hunters are holding the line at {place}.",
			"Help is here: Hunters are fighting the monsters at {place}.",
		},
		high = { "A top team of Hunters lands at {place} to hold back the {rank} monsters." },
		crisis = { "Hunters finally reach the break at {place}. They're tired, but they're there." },
		broke = { "Hunters reach {place} at last, but the break has spread. They split up to chase it down." },
	},
	-- (the Gate was a guild's: its own people come. server/HunterLive/GuildFolk)
	relief_guild = {
		any = {
			"{guild} is here. Its own Hunters are fighting at {place}.",
			"The Gate at {place} was {guild}'s. {guild}'s Hunters have come to fight for it.",
		},
	},
}

local last: { [string]: string } = {}

function Broadcasts.reset()
	table.clear(last)
end

local function band(rank: number): string
	return if rank <= 2 then "low" elseif rank <= 4 then "mid" else "high"
end

-- what a stage picks from: { text, weight }
function Broadcasts.pool(stage: string, ctx: any?): { any }
	local P = Broadcasts.POOLS[stage]
	local c = ctx or {}
	local out = {}
	if not P then
		return out
	end
	local function add(list: { string }?, w: number)
		for _, t in list or {} do
			table.insert(out, { text = t, weight = w })
		end
	end
	add(P.any, 1)
	local rank = math.clamp(tonumber(c.rank) or 1, 1, 6)
	add(P[band(rank)], 2)
	add(P.place and P.place[c.kind or ""], 2)
	if c.mode == "crisis" then
		add(P.crisis, 2)
	end
	if c.red then
		add(P.red, 2)
	end
	if c.broke then
		add(P.broke, 2)
	end
	return out
end

local function fill(t: string, c: any): string
	local rank = math.clamp(tonumber(c.rank) or 1, 1, 6)
	local word = RANKS[rank] .. "-rank"
	local s = string.gsub(t, "{place}", function()
		return tostring(c.place or "the city")
	end)
	s = string.gsub(s, "{guild}", function()
		return tostring(c.guild or "A guild")
	end)
	-- ("an E-rank", "an A-rank", "an S-rank": said the way it sounds)
	local an = rank == 1 or rank == 5 or rank == 6
	s = string.gsub(s, "%f[%a]a {rank}", (if an then "an " else "a ") .. word)
	s = string.gsub(s, "{Rank}", word)
	s = string.gsub(s, "{rank}", word)
	return s
end

-- a line for a stage (never the one it said last time)
function Broadcasts.line(stage: string, ctx: any?, rand: (() -> number)?): string
	local c = ctx or {}
	local pool = Broadcasts.pool(stage, c)
	if #pool == 0 then
		return fill("Gate news from {place}.", c)
	end
	local was = last[stage]
	local total = 0
	for _, e in pool do
		if e.text ~= was or #pool == 1 then
			total += e.weight
		end
	end
	local r = (rand or math.random)() * total
	local pick = pool[1]
	for _, e in pool do
		if e.text ~= was or #pool == 1 then
			r -= e.weight
			pick = e
			if r <= 0 then
				break
			end
		end
	end
	last[stage] = pick.text
	return fill(pick.text, c)
end

return Broadcasts
