--[[
	YOUR OWN GUILD (BitLeveling, client): the two ways to have one, what each asks for, how far you are, and the button
	that does it. A tab of the guild page (UI/GuildSheet), and the line that leads there from everywhere else. The owner:
	"make it also easier to see or how to create ur own guild".

		GuildFound.draw(body, order, own, o)    own: the server's view.own (server/HunterLive/GateAccess)
			o = { call, apply, toast, gui, close, inCity, goCity?, done? }
		GuildFound.line(own) -> string          how far you are, in a few words ("2 more years", "Ready: get the form")
		GuildFound.ready(own) -> boolean

	1. IN THIS LIFE: a registered guild, with its own story and its own license desk (Events/Saga_Guild). Three steps: the
	   Association's form, who pays, and the first Gate a year later.
	2. WITH FRIENDS: a name and a logo for the players you go in with (UI/GuildMaker, server/HunterLive/Residences). Free.
]]
local Players = game:GetService("Players")
local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local C = Theme.colors
local T = Theme.tint

local GuildFound = {}

local function missing(own: any): any?
	for _, n in (own and own.needs) or {} do
		if not n.ok and not n.soft then
			return n
		end
	end
	return nil
end
function GuildFound.ready(own: any): boolean
	return own ~= nil and not own.on and missing(own) == nil
end
function GuildFound.line(own: any): string
	if not own then
		return "Start a life first."
	elseif own.on then
		return "It is yours. Its story goes on as the years pass."
	end
	local n = missing(own)
	if n and n.id == "age" then
		local left = (n.of or 20) - (n.have or 0)
		return string.format("From %d: %d more %s.", n.of or 20, left, if left == 1 then "year" else "years")
	elseif n then
		return tostring(n.why)
	end
	return "You have all it takes. Get the form."
end

function GuildFound.draw(body: Instance, order: number, own: any, o: any)
	local at = order
	local function nextOrder(): number
		at += 1
		return at
	end
	local mine = Players.LocalPlayer and Players.LocalPlayer:GetAttribute("GuildName")
	-- ── in this life ──
	Kit.section(body, "In this life", nextOrder())
	if own and own.on then
		Kit.deals(body, nextOrder(), { { id = "OwnOn", icon = "act.flag", tint = C.good, ring = C.good, title = "Your guild", line = "It is yours. Buy Gate licenses for it under DO, Guild. Its story goes on as the years pass.", tag = { "Yours", C.good } } }, { cols = 1 })
	else
		Kit.note(body, "A registered guild with your name on it. You buy the right to a Gate, and you pick who goes in.", nextOrder())
		for _, n in (own and own.needs) or {} do
			local value = nil
			if not n.ok and n.of then
				value = string.format("%d / %d", n.have or 0, n.of)
			end
			local row = Kit.row({
				parent = body, order = nextOrder(), height = 48, icon = if n.ok then "misc.check" elseif n.soft then "act.star" else "misc.lock",
				title = n.text, value = if n.ok then nil else value,
				sub = if n.ok then nil elseif n.soft then "Short of it? Pick the investor on the form." else n.why,
			})
			row.Name = "Need_" .. tostring(n.id)
			if n.ok then
				Kit.status(row, "Done", "good")
			end
		end
		local ready = GuildFound.ready(own) and not own.busy
		local sending = false
		local b = Kit.button({
			name = "GetForm", text = if GuildFound.ready(own) then (if own.busy then "Answer your card first" else "Get the form") else "Not yet", style = if ready then "primary" else "secondary",
			size = UDim2.new(1, 0, 0, 48), order = nextOrder(), parent = body, onClick = function()
				if not ready or sending then
					if o.toast and not ready then
						o.toast(if own and own.busy then "There is a card waiting for you. Answer it first." else GuildFound.line(own))
					end
					return
				end
				sending = true
				task.spawn(function()
					local ok, res = pcall(o.call, "gdFound")
					sending = false
					if not ok or not res or not res.ok then
						if o.toast then
							o.toast((ok and res and res.error) or "That didn't work. Try again.")
						end
						return
					end
					-- (the form is a card: this page steps aside for it)
					o.close()
					o.apply(res)
				end)
			end,
		})
		b.Name = "GetForm"
		Kit.note(body, "1  Get the form.   2  Say who pays.   3  Lead your first Gate next year.", nextOrder())
	end
	-- ── with friends ──
	Kit.section(body, "With friends", nextOrder())
	Kit.deals(body, nextOrder(), { {
		id = "Friends", icon = "tab.friends", tint = T.blue, ring = if mine then C.good else nil,
		title = if mine then tostring(mine) else "A guild with other players",
		line = if mine then "Your houses are at Garden Court. Call everyone, fight wars, level it up together."
			elseif o.inCity then "Pick a name and a logo. Free, at any age you can walk the city. Others ask to join, and you go in together."
			else "Pick a name and a logo. Free. It is done in the city, in this same window.",
		tag = if mine then { "Yours", C.good } else { "Free", C.good },
		buttons = { if mine then { "Open it", function()
			o.close()
			if o.house then
				o.house()
			elseif o.goCity then
				o.goCity()
			end
		end, nil, name = "House" } elseif o.inCity then { "Name it", function()
			o.close();
			(require(script.Parent:WaitForChild("GuildMaker")) :: any).open(o.gui, o.call, o.toast or function() end, { done = o.done })
		end, "primary", name = "NameIt" } elseif o.goCity then { "Go to the city", function()
			o.close()
			o.goCity()
		end, nil, name = "GoCity" } else nil },
	} }, { cols = 1 })
end

return GuildFound
