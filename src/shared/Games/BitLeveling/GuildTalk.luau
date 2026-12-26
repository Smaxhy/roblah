--[[
	WHAT A GUILD'S PEOPLE SAY IN THEIR OWN HALL (BitLeveling, shared data). Guilds.greet asks.

		Talk.lines(def, m, ctx) -> { string }
			ctx = { mine, friends = { def }, rivals = { def }, record = Record.of(...), theme names... }
		Talk.heard(m, news) -> string?   news = { what, place?, rank?, vs?, n } (Guilds.hear): what they
			say to you about the last thing you did for the guild

	Everybody has their own handful: what their guild hunts, how they fight, who the guild likes and
	who it can't stand, how its last Gate went, and a few things anybody would say. Pressing them again
	gives the next one. Short, simple words; nothing promised that the game doesn't do.
]]

local Talk = {}

-- what their guild hunts (Guilds.THEMES)
local HUNT = {
	strange = { "We take the Gates nobody can describe. Afterwards we can't either.", "If a door is there twice, take the second one." },
	demons = { "Demons talk. Don't answer.", "Dark elves aim for the healer. So do we." },
	undead = { "Break the staff first. Then the bones stay down.", "The dead don't get tired. Rest before you go in, not after." },
	frost = { "Ice Gates: keep moving, keep your fingers.", "Snow hides holes. Step where I step." },
	fire = { "Fire Gates smell like a kitchen. Don't let that fool you.", "If the floor glows, it isn't a floor." },
	fliers = { "Things with wings come down to bite. That's when you hit them.", "Look up. Then look up again." },
	water = { "Never stand in water you can't see through.", "Empty your boots before you count your crystals." },
	insects = { "If you see one spider, you've seen forty.", "Cut the legs. The rest is just loud." },
	mines = { "Golems are slow. Being slow never stopped a wall either.", "Watch the walls. The good crystals watch back." },
	vermin = { "Goblins run when they're losing. Then they come back with friends.", "Count your potions before and after. Goblins count too." },
	orcs = { "An orc shouts before the big swing. Thank him, and step left.", "Trolls heal. Hit them until they stop." },
	beasts = { "Never run from a wolf. Walk at it.", "A pack has one that decides. Find that one." },
	elves = { "In the old forests the trees are on their side.", "Elves shoot at noise. Whisper." },
}
-- how they fight
local CLASS = {
	fighter = { "My blade's notched in nine places. I know where each one's from.", "Stand on my left. I swing right." },
	mage = { "Give me three seconds. That's all I ever ask.", "If I say down, get down." },
	assassin = { "You didn't see me come in, did you?", "I hit once. If it's still standing, I hit twice." },
	tanker = { "Get behind the shield and stay there. It's roomy.", "They all hit me first. Somebody has to be good at it." },
	ranger = { "I had the shot. I had it before you saw the monster.", "Arrows are cheap. Healers aren't. Stay back with me." },
	healer = { "Tell me when it starts to hurt, not when it stops.", "I've never left anyone inside. I'm not starting with you." },
}
local PART = {
	recruit = { "I'm new. I still get lost on the way to the kitchen.", "First month. They let me carry the rope." },
	member = { "I get the early shift. The Gates don't care what time it is.", "Been here a while. Long enough to have my own mug." },
	strike = { "Strike team goes in first. We also eat first.", "When we train, we train with the lights off." },
	officer = { "I read the Gate reports so the others can sleep.", "Bring me people who come back. The rest I can teach." },
}
Talk.OURS = {
	"Need a hand in a Gate? Pick me on its card.", "There's soup. Take a bowl before somebody else does.", "I sharpened everything on the rack. Don't touch the rack.",
	"We go in at six. Bring dry socks.", "You did well last time. I told them so.", "If the master asks, I was here all morning.",
	"Count the doors on the way in. It helps on the way out.", "My sister says I should get a desk job. What would I do at a desk?", "Sit down a minute. You look like I feel.",
}
Talk.GUESTS = {
	"You're not one of ours. Yet.", "Look around. The table is for members, the soup is for everybody.", "We take people who come back when they say they will.",
	"You hold a licence? Then talk to the master.", "Mind the step. Everybody trips on it once.", "If you go into one of our Gates, pay the fee and come out alive. Both, please.",
	"The banner is older than I am.", "Quiet day. I like quiet days.",
}

-- what they heard of you, last ({place} {rank} {vs})
local HEARD = {
	cleared = { "{place}. That was you? Good. Very good.", "The {rank}-rank at {place} is shut. I owe you a drink.", "I read the report on {place}. You can stand next to me any day.", "You did {place}! The recruits won't stop talking about it." },
	tried = { "{place} was a bad one. You came back. That's what counts.", "Everybody has one like {place}. Mine was worse.", "Sit down. We'll get the next one." },
	won = { "We beat {vs}! I've told everyone twice.", "{vs} took the long way home today. I waved.", "That was a fight. {vs} will want another one.", "My arm hurts. Worth it. We beat {vs}!" },
	beaten = { "{vs} got us today. We'll get them back.", "Forget {vs}. Eat something.", "You stood your ground. I saw it." },
	stayed = { "{vs} called us out and nobody went. I'd have gone.", "{vs} is telling everyone we stayed home.", "Next time {vs} asks, I'm coming with you." },
}
-- who the guild likes, and who it can't stand ({who})
local FRIENDS = { "If you're ever stuck, ask {who}. They're friends of ours.", "{who} lent us a healer once. We don't forget that.", "The people at {who} are all right. Loud, but all right.", "If you see {who} at a Gate, wave. They wave back." }
local RIVALS = { "{who}? Don't say that name so loud in here.", "{who} still owes us a Gate. They know which one.", "I'd sooner share a tent with a troll than with {who}.", "{who} will come for us one day. I sleep in my boots." }

local function hashOf(text: string): number
	local h = 5381
	for i = 1, #text do
		h = (h * 33 + string.byte(text, i)) % 2147483647
	end
	return h
end

function Talk.heard(m: any, news: any): string?
	local list = HEARD[news.what]
	if not list then
		return nil
	end
	-- (the next of them says the next one: nobody repeats the one before)
	local text = list[(hashOf(tostring(news.place or news.vs)) + (news.n or 0)) % #list + 1]
	local fill = { place = news.place or "that Gate", rank = ({ "E", "D", "C", "B", "A", "S" })[news.rank or 1], vs = news.vs or "they" }
	return (string.gsub((string.gsub(text, "{(%w+)}", fill)), "^%l", string.upper))
end

function Talk.lines(def: any, m: any, ctx: any): { string }
	local seed = hashOf(tostring(m.name))
	local own = {}
	local function one(list: { string }?, k: number)
		if list and #list > 0 then
			table.insert(own, list[(seed // k) % #list + 1])
		end
	end
	-- (each of them knows one of the things the guild hunts best)
	local themes = def.specialty or {}
	if #themes > 0 then
		one(HUNT[themes[seed % #themes + 1]], 7)
	end
	one(CLASS[m.class or ""], 11)
	one(PART[m.part or ""], 13)
	local rec = ctx.record
	local last = rec and rec.log and rec.log[1]
	if last and last.place then
		table.insert(own, if last.what == "lost" then string.format("We lost the one at %s. We don't bring it up at dinner.", last.place) else string.format("The one at %s? Cleared. Clean, too.", last.place))
	elseif rec and (rec.cleared or 0) > 1 then
		table.insert(own, string.format("%d Gates cleared. The board by the door keeps count.", rec.cleared))
	end
	local rival, friend = ctx.rivals and ctx.rivals[1], ctx.friends and ctx.friends[seed % math.max(1, #(ctx.friends or {})) + 1]
	if rival and seed % 2 == 0 then
		table.insert(own, (string.gsub(RIVALS[(seed // 5) % #RIVALS + 1], "{who}", rival.short)))
	elseif friend then
		table.insert(own, (string.gsub(FRIENDS[(seed // 5) % #FRIENDS + 1], "{who}", friend.short)))
	end
	if def.master and m.part ~= "master" and seed % 3 == 0 then
		table.insert(own, string.format("%s knows everybody's name here. Everybody's.", def.master.name))
	end
	-- (their own first, in an order of their own; then what anybody would say)
	local out = {}
	for i = 1, #own do
		out[i] = own[(seed + i) % #own + 1]
	end
	local general = if ctx.mine then Talk.OURS else Talk.GUESTS
	for i = 1, 3 do
		table.insert(out, general[(seed + i * 5) % #general + 1])
	end
	return out
end

return Talk
