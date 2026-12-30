--[[
	THE MONARCHS OF A CLASS, side by side (UI/CrownCards draws them; the class page and the
	"choose your subclass" step show them): what each one is played like, in one sentence.

		Crowns.of(class) -> { { id, name, title, way, plays, ultimate, does, needs, color, node } } (one a subclass)
		Crowns.rows[subclass id] = { way, plays }

	Those of a class never play alike: each holds a thing of its own (Hunter/Reign), and no two
	ask the same of your hands. The words here say which.
]]
local Crowns = {}

local rows: { [string]: { way: string, plays: string } } = {
	-- fighter: place, balance, feed
	blade_master = { way = "Set a trap", plays = "Leave swords standing around a foe, then call them all home through it." },
	iron_breaker = { way = "Hold the heat", plays = "Every blow heats you up: stay hot for hammer blows, and never let it boil over." },
	wildheart = { way = "Stay fed", plays = "Blows feed you until you pounce, and at the top you turn into a beast that must keep eating." },
	-- mage: draw, join, herd, raise
	arcanist = { way = "Draw a shape", plays = "Set stars on the ground, get your foes inside the shape, then close it." },
	tempest_weaver = { way = "Join two charges", plays = "Put a plus on one foe and a minus on another, then let lightning run between them." },
	emberwright = { way = "Herd your fires", plays = "Your fires walk by themselves: let them meet and grow, and don't stand in them." },
	gravecaller = { way = "Raise what you beat", plays = "Every foe you put down gets up and fights for you: fill your army, point it at one of them, and spend your candles." },
	-- assassin: silence, order, patience
	phantom = { way = "Strike, then hush", plays = "Go quiet between blows, and the first one out of the silence cuts twice." },
	venom_dancer = { way = "Mix the vials", plays = "Each string leaves another venom: mix two different ones, and never pour the same one twice." },
	rimeblade = { way = "Save it up", plays = "Freeze a foe, pile your blows up in the ice, and break it before it thaws." },
	-- tanker: build, take, turn
	sentinel = { way = "Build cover", plays = "Raise stones that take blows for you, then kick them into your foes." },
	bulwark = { way = "Take it, pay it back", plays = "Let blows land on your shield, then pay all of it back in one swing." },
	tidewall = { way = "Turn the tide", plays = "The water rises and falls by itself: high throws foes back, low drags them in, and you choose when it turns." },
	-- ranger: stand, run, command
	marksman = { way = "Stand still", plays = "Settle your aim from far away, and a second arrow falls on them out of the sky." },
	pathfinder = { way = "Never stand still", plays = "Running gathers wind, and with enough of it your strings cut everyone behind your foe too." },
	beastcaller = { way = "Lead a company", plays = "Call guards who march with you, keep them standing, and send them all at one foe." },
	-- healer: spend yourself, one place, on the beat
	lifebinder = { way = "Pay in blood", plays = "Your moves cost Health, and the roots under your foes give it back." },
	exorcist = { way = "Hang a sun", plays = "Leave a small sun over the fight: it climbs, burns foes and heals friends." },
	choirwarden = { way = "Keep the beat", plays = "End your strings on the beat to gather voices, then sing them all at once." },
}
Crowns.rows = rows

function Crowns.of(class: string?): { any }
	local Sub = require(script.Parent:WaitForChild("Subclasses")) :: any
	local A = require(script.Parent:WaitForChild("Abilities")) :: any
	local out = {}
	for _, s in Sub.byClass[class or ""] or {} do
		local ult: any = nil
		for _, ab in A.list do
			-- (the one its own thing goes into, before any other of its ultimates)
			if ab.ascendant == s.monarch.id and ab.slot == "G" and (ult == nil or string.sub(tostring(ab.play), 1, 6) == "reign_") then
				ult = ab
			end
		end
		local row = rows[s.id]
		table.insert(out, {
			id = s.id, node = s.node, name = s.name, title = s.monarch.title, color = s.color,
			way = row and row.way, plays = if row then row.plays else s.monarch.blurb,
			ultimate = ult and ult.name, does = ult and ult.desc,
			needs = string.format("the %s subclass, then all three class trials", s.name),
		})
	end
	return out
end

return Crowns
