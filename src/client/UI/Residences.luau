-- HOME AND GUILD (BitLeveling, client): the way home, the city's guild homes, and this server's
-- player guilds. Drawn with the one window of the game (UI/Kit, docs/GUI.md).
--	Home     go home; into the guild's hall, lodge and tower; what is for sale at Garden Court
--	Guild    your guild: its level, meet up, ready, travel, war
--	Members  who is in it and who asks to join; the guilds of this server when you have none
local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local Emblem = require(script.Parent.Emblem)
local GuildLogo = require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("GuildLogo")) :: any
local C = Theme.colors
local Residences: any = nil

Residences = function(parent, call, route, toast, first: string?)
	local old = parent:FindFirstChild("Residences")
	if old then
		old:Destroy()
		local shade = parent:FindFirstChild("ResidencesScrim")
		if shade then
			shade:Destroy()
		end
		return
	end
	local w = Kit.window({ parent = parent, name = "Residences", title = "Home and guild", size = Vector2.new(500, 620), zIndex = 85 })
	local list = w.body
	local page = first or "Home"
	local order = 0
	local function nextOrder(): number
		order += 1
		return order
	end
	local function note(text: string, color: Color3?)
		return Kit.note(list, text, nextOrder(), color)
	end
	local function section(text: string, right: string?)
		return Kit.section(list, text, nextOrder(), right)
	end
	local function row(o: any)
		o.parent = list
		o.order = nextOrder()
		return Kit.row(o)
	end
	local function button(text: string, style: string, fn: () -> ())
		return (Kit.button({ text = text, style = style, size = UDim2.new(1, 0, 0, 44), order = nextOrder(), zIndex = list.ZIndex + 1, parent = list, onClick = fn }))
	end
	-- a buy, or a goodbye: the first press asks, the second does it
	local function sure(text: string, again: string, style: string, fn: () -> ())
		local armed = false
		local b
		b = button(text, style, function()
			if armed then
				fn()
			else
				armed = true
				b.Text = string.upper(again)
			end
		end)
		return b
	end
	local setTab: (string) -> ()
	local asking: any = nil
	local draw: (any) -> ()
	-- what you do here: the server's answer is the page as it is now (a "no" is one line at the edge)
	local LEAVES = { flat = true, hall = true, ["return"] = true, shop = true } -- (you walk off: the window goes)
	local going = false
	local function act(op: string, id: any?, uid: any?, part: any?)
		if going then
			return
		end
		going = true
		local ok, d, why = pcall(function(): (any, any)
			return Kit.good(call("hwGuildHome", { op = op, id = id, uid = uid, part = part }))
		end)
		going = false
		if not w.frame.Parent then
			return
		end
		if not ok or not d then
			toast(if ok and type(why) == "string" then why else "No answer. Try again.")
			return
		end
		if LEAVES[op] then
			w.close()
			return
		end
		if d.said then
			toast(d.said)
		end
		if op == "leave" then
			page = "Roster"
			setTab(page)
		end
		asking.set(d)
	end
	-- the maker is a window of its own; this one is back on the guild's page after it
	local function maker(d: any?)
		w.close()
		require(script.Parent:WaitForChild("GuildMaker") :: any).open(parent, call, toast, {
			edit = d ~= nil, name = d and d.name, logo = d and d.logo, nameWait = d and d.nameWait,
			done = function()
				Residences(parent, call, route, toast, "Guild")
			end,
		})
	end
	draw = function(d: any)
		-- (with no guild of your own, the last tab lists the ones you could join)
		local last = w.frame:FindFirstChild("Tab_Roster", true)
		if last then
			last.Text = if d.name then "MEMBERS" else "GUILDS"
		end
		w.clear()
		order = 0
		if page == "Home" then
			if d.inside then
				note(if d.inHall == "tower" then "You are up in the watchtower. The war table is in the middle, the stairs lead to the open deck." elseif d.inHall == "lodge" then "You are in the guild lodge. The still is under the gallery, the garden behind the glass." elseif d.inHall then "You are in the guild hall. The board by the door says how far your guild is." else "You are in a place of your own. The day book on the desk has what waits there.")
				button("Return to street", "primary", function()
					act("return")
				end)
			else
				button("Go home", "primary", function()
					act("flat")
				end)
			end
			if not d.inside and d.near then
				section("The guild houses")
				if d.name then
					local houses = {}
					for _, v in { { "hall", "Visit the guild hall", "Your guild's board and its level.", "hall", true }, { "lodge", "Enter the guild lodge", "Turn crystals into raid potions.", "home", d.refinery }, { "tower", "Climb the watchtower", "The war table, and the whole city.", "rooftop", d.refinery and d.tower } } do
						if v[5] then
							table.insert(houses, { name = "House_" .. (v[1] :: string), title = v[2], line = v[3], scene = v[4], go = function()
								act("hall", nil, nil, v[1] :: string)
							end })
						end
					end
					Kit.pictureCards(list, nextOrder(), houses, false)
				end
				section("Property", "You have " .. tostring(d.balance) .. " million won")
				-- (a place with a door of its own, over there in the court: its page in My places)
				row({ icon = Emblem.make("act.shop", 22, C.money, C.text), title = "Corner shop", sub = if d.shop then "Yours. Its door is across the court" else "15 million. The first place you can own, from 12", value = if d.shop then "Open" else "For sale", valueColor = if d.shop then C.good else nil, open = true, onClick = function()
					act("shop")
				end })
				if d.lodge then
					Kit.status(row({ icon = Emblem.make("act.house", 22, C.accentHi, C.text), title = "Guild lodge", sub = "Earns 5 million each year" }), "Yours", "good")
				elseif d.leader then
					sure("Guild lodge, 45 million", "Buy the lodge for 45 million?", "secondary", function()
						act("base")
					end)
					note("It earns the guild 5 million every year.")
				end
				if d.leader and d.lodge and not d.tower then
					sure("Watchtower, 120 million", "Build the tower for 120 million?", "secondary", function()
						act("tower")
					end)
					note("A lookout over the city for your guild.")
				end
			elseif not d.inside then
				note("The guild houses are at Garden Court in Seoul. Every rail city has a guild entrance too.")
				button("Show me the way", "secondary", function()
					w.close()
					route("Guildhouse")
				end)
			end
			return
		end
		if page == "Guild" and not d.name then
			note("A guild is a team for raids and wars. Found your own, with its name and its logo, or ask to join one here.")
			button("Found your own guild", "primary", function()
				maker(nil)
			end).Name = "FoundGuild"
		end
		if page == "Guild" and d.name then
			row({ icon = GuildLogo.draw(nil, d.logo, { size = 56 }), height = 76, title = d.name, sub = if d.leader then "You lead it. It opens wherever you walk the city" else "You are in it. Together whenever its leader is here" })
			-- (what everybody in it has done together: the houses grow with it)
			do
				local deeds, level = d.deeds or 0, d.level or 1
				row({
					title = "Guild level " .. level,
					sub = if d.nextAt then string.format("%d more %s to level %d. Every Gate and war counts", d.nextAt - deeds, if d.nextAt - deeds == 1 then "deed" else "deeds", level + 1) else "As high as it goes. Your houses are finished",
					value = if d.nextAt then deeds .. " / " .. d.nextAt else tostring(deeds),
				})
			end
			if d.leader then
				if d.given then
					note("Your guild has no name of its own yet. Pick one, and a logo: the first change is free of any wait.", C.accentHi)
				end
				button("Change its name or logo", if d.given then "primary" else "secondary", function()
					maker(d)
				end)
			end
			if not d.inside then
				if d.rally then
					local count, total = 0, 0
					for _, v in d.rows do
						if not v.pending then
							total += 1
							if v.ready then
								count += 1
							end
						end
					end
					section("Meeting at " .. d.rally, d.seconds .. " s left")
					row({ title = count .. " of " .. total .. " ready" })
					button(if d.ready then "Not ready" else "I'm ready", if d.ready then "secondary" else "primary", function()
						act("ready")
					end)
					if not d.leader then
						button("Ride to " .. d.rally, "secondary", function()
							act("travel")
						end)
					end
				end
				if d.leader then
					button("Call everyone to my station", "secondary", function()
						act("rally")
					end)
				end
			end
			row({ title = "Guild war", sub = "Fight another guild for its district", open = true, onClick = function()
				w.close()
				require(script.Parent.GuildWar).open(parent, call, toast)
			end })
			if d.refinery then
				note("At the lodge's refinery, 4 crystals make one extra raid potion.")
			end
			return
		end
		-- the members, or the guilds of this server
		if d.name then
			section("Members of " .. d.name)
		else
			section("Guilds of this server")
		end
		local shown = 0
		for _, v in d.rows do
			shown += 1
			if v.id then
				local art = GuildLogo.draw(nil, v.logo, { size = 40 })
				local people = string.format("Led by %s. %d here", tostring(v.leader), v.people or 1)
				if v.pending then
					row({ icon = art, title = v.name, sub = people, value = "Asked", valueColor = C.sub })
				else
					row({ icon = art, title = v.name, sub = people .. ". Tap to ask to join", open = true, onClick = function()
						act("join", v.id)
					end })
				end
			elseif v.pending then
				Kit.question({ parent = list, name = "Asks_" .. tostring(v.uid), order = nextOrder(), who = { id = v.uid, name = v.name }, title = v.name .. " asks to join", sub = "They fight beside you, and share the guild's houses", yes = { "Let them in", function()
					act("accept", nil, v.uid)
				end }, no = { "Not now", function()
					act("deny", nil, v.uid)
				end } })
			elseif d.leader and not v.owner then
				-- (the first press asks, the second does it)
				local armed, r = false, nil :: any
				r = row({ icon = Kit.who({ name = v.name, id = v.uid, size = 36 }), title = v.name, sub = if v.ready then "Ready" else "Member", value = "Remove", valueColor = C.sub, onClick = function()
					if armed then
						act("remove", nil, v.uid)
						return
					end
					armed = true
					local value = r:FindFirstChild("Value")
					if value then
						value.Text, value.TextColor3 = "Sure?", C.crimsonHi
					end
				end })
			else
				Kit.status(row({ icon = Kit.who({ name = v.name, id = v.uid, size = 36 }), title = v.name }), if v.owner then "Leader" elseif v.ready then "Ready" else "Member", if v.owner then "accent" elseif v.ready then "good" else "sub")
			end
		end
		if shown == 0 and page == "Guild" then
			Kit.empty(list, "No guild here yet. Yours could be the first.", nextOrder(), { see = "FoundGuild" })
		elseif shown == 0 then
			Kit.empty(list, if d.name then "Your guild's members go here." else "No guild here yet. Yours could be the first.", nextOrder(), if d.name then "invite" else { "Start a guild", function() setTab("Guild") end })
		end
		button("Look again", "ghost", function()
			asking.go()
		end)
		if d.name then
			sure(if d.leader then "Close the guild for good" else "Leave the guild", if d.leader then "Tap again: its name is free again" else "Tap again to leave", "danger", function()
				act("leave")
			end)
		end
	end
	-- (UI/Kit ask: soft shapes while it comes, a line when it is slow, TRY AGAIN when it doesn't. A tab shows
	-- what is known at once, and asks for the newest behind it)
	asking = Kit.ask({ parent = list, shape = "rows", count = 5, go = false, closed = function()
		return not w.frame.Parent
	end, ask = function()
		return Kit.good(call("hwGuildHome", {}))
	end, show = draw })
	setTab = w.tabs({ { id = "Home", text = "HOME" }, { id = "Guild", text = "GUILD" }, { id = "Roster", text = "MEMBERS" } }, function(id)
		page = id
		if asking.shown then
			draw(asking.data)
		end
		asking.go()
	end, page)
	asking.go()
end
return Residences
