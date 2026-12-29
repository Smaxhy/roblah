--!strict
--[[
	WHERE AN EMPTY WINDOW SENDS YOU. A window with nothing in it says what goes there and has one
	button that gets the first one: Kit.empty(list, "words", order, "gate"). What the button is called
	and does depends on where you are (in your life, in the city, inside a Gate) and how far you are.

		Ways.start({ at = () -> "life" | "city" | "gate", life = () -> life, acts = ctx.actions, city = HunterLive })
		Ways.of(id) -> { text, go }?      nil: nothing you could do from here
	gate     the nearest Gate (no licence yet: the licence; too young: the next year)
	shop     the weapon shop      buy      the shop, or nothing      market   the Auction House
	invite   Roblox's own invite  guild    the guilds      party   who you could ask
	year     the next year of your life     do       what you can do this year
]]
local Ways = {}
local Layers = require(script.Parent:WaitForChild("Layers"))

type Way = { text: string, go: () -> () }
local on: any = nil

function Ways.start(o: any)
	on = o
end

local function hw(): any
	local life = on.life()
	return (life and life.hw) or {}, life
end
local function act(name: string, ...: any): any
	local fn, args = on.acts[name], { ... }
	return fn and function()
		fn(table.unpack(args))
	end or nil
end

local FIND: { [string]: (string) -> (string?, (() -> ())?) } = {}
function FIND.year(at)
	if at == "life" then
		local _, life = hw()
		if not life or not life.alive then
			return nil, nil
		end
		return if life.pending then "Answer your card" else "+1 year", act("ageUp")
	elseif at == "city" then
		return "Back to my life", function()
			on.city().goLife()
		end
	end
	return nil, nil
end
FIND["do"] = function(at)
	if at == "life" then
		local _, life = hw()
		if life and life.alive and not life.pending then
			return "See what you can do", act("openActivities")
		end
	end
	return FIND.year(at)
end
function FIND.gate(at)
	if at == "city" then
		return "Show me a Gate", function()
			on.city().nearestGate()
		end
	elseif at == "life" then
		local h = hw()
		if h.canLicence then
			return "Get my licence", act("getLicence")
		elseif h.licensed and h.rank then
			return "Go to the city", act("walkCity")
		end
	end
	return FIND["do"](at)
end
function FIND.shop(at)
	local h = hw()
	if at == "gate" then
		return nil, nil
	elseif h.licensed then
		return "Go to the shop", act("openShop")
	end
	return FIND.gate(at)
end
-- (the shop or nothing: where "see what you can do" has no place, as in the Auction House)
function FIND.buy(at)
	if at ~= "gate" and hw().licensed then
		return FIND.shop(at)
	end
	return nil, nil
end
function FIND.market(at)
	if at == "gate" then
		return nil, nil
	end
	return "Open the Auction House", act("openAuctionHouse")
end
function FIND.guild(at)
	local h = hw()
	if at == "gate" then
		return nil, nil
	elseif h.licensed and on.acts.openGuild then
		return "Find a guild", act("openGuild", "directory")
	elseif on.acts.openGuild then
		return "Look at guilds", act("openGuild", "directory") -- (nobody is too young to look)
	end
	return FIND.gate(at)
end
function FIND.party(at)
	if at == "gate" then
		return nil, nil
	end
	return "Ask someone along", act("openParty")
end
function FIND.invite()
	return "Invite a friend", act("inviteFriends")
end

function Ways.of(id: string): Way?
	local find = FIND[id]
	if not on or not find then
		return nil
	end
	local ok, text, go = pcall(find, on.at())
	if not ok then
		warn("[Ways] " .. id .. ": " .. tostring(text))
		return nil
	elseif not text or not go then
		return nil
	end
	return {
		text = text,
		go = function()
			-- (Roblox's invite comes over the window; the others take its place)
			if id == "invite" then
				go()
				return
			end
			Layers.clear()
			task.spawn(go)
		end,
	}
end

return Ways
