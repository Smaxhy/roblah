--[[
	THE GUILD WAR SCREEN AND ITS HUD (BitLeveling, client). Opened from Home / Guild ("Guild
	war"), in the same look as the owner's guild panel (UI/Residences).

	  the screen   your guild, the season and your war record; the war going on (who, the score,
	               the points, time left, GO TO THE BATTLE, peace terms for the leader); an offer
	               from another guild (accept or refuse); the rivals to declare on (the Guild
	               Quarter's six, and this server's other player guilds), each with a confirm tap
	  the HUD      while your guild fights: a bar at the top with both scores, the three points
	               (yours blue, theirs red), the time left, and the master's moment
	  the end      what the war did to your life, in plain words

	Server: server/HunterLive/GuildWars (gwState, gwDeclare, gwRespond, gwPeace, gwGo; pushes
	{ guildWar = view }, { over = outcome }, { guildWarOffer }).

		GuildWar.open(parent, call, toast)
		GuildWar.onPush(parent, call, payload, toast)
]]

local Money = require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Engine"):WaitForChild("Money"))
local GuildLogo = require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("GuildLogo")) :: any
local GuildWar = {}

local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local C = Theme.colors
-- (the two sides of a war keep one colour each: yours blue, theirs red, with the names beside)
local blue = Theme.tint.blue
local red = Theme.tint.red

local function make(class: string, props: any, par: Instance?): any
	local v = Instance.new(class)
	for k, x in props do
		v[k] = x
	end
	v.Parent = par
	return v
end

local LETTER = { "E", "D", "C", "B", "A", "S" }
local function guildDef(id: any): any
	local ok, Guilds = pcall(function()
		return require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("Guilds")) :: any
	end)
	return if ok then Guilds.byId[id] else nil
end
-- who they are, in one line that fits a phone
local function who(r: any): string
	return string.format("%s-rank · %s", LETTER[r.rank or 1] or "E", tostring(r.master or "their master"))
end
-- how your wars with them went, in a word or two (GuildWars.against)
local function pastOf(p: any): (string, Color3)
	if type(p) ~= "table" then
		return "First war", C.sub
	end
	local bits = {}
	for _, k in { { "w", "won" }, { "l", "lost" }, { "d", "even" } } do
		if (p[k[1]] or 0) > 0 then
			table.insert(bits, string.format("%d %s", p[k[1]], k[2]))
		end
	end
	return table.concat(bits, ", "), if p.last == "w" then Theme.tint.green elseif p.last == "l" then red else C.sub
end

local function crestOf(id: any, size: number): any
	local ok, art = pcall(function()
		return (require(script.Parent:WaitForChild("GuildUi")) :: any).crest(guildDef(id), size)
	end)
	return if ok then art else nil
end

-- a side's logo: a player guild's own, or the crest of one of the city's guilds
local function crest(side: any, size: number, parent: Instance, at: UDim2)
	local art: any = nil
	if side.npc then
		pcall(function()
			art = (require(script.Parent:WaitForChild("GuildUi")) :: any).crest(guildDef(side.npc), size)
		end)
	end
	art = art or GuildLogo.draw(nil, side.logo, { size = size })
	art.AnchorPoint, art.Position = Vector2.new(0.5, 0.5), at
	art.Parent = parent
	Kit.raise(art, (parent :: any).ZIndex + 1)
end

function GuildWar.open(parent: Instance, call: any, toast: any)
	local old = parent:FindFirstChild("GuildWar")
	if old then
		old:Destroy()
		return
	end
	local w0 = Kit.window({ parent = parent, name = "GuildWar", title = "Guild war", size = Vector2.new(480, 620), zIndex = 85 })
	local panel, list = w0.frame, w0.body
	local order = 0
	local function nextOrder(): number
		order += 1
		return order
	end
	-- a line of the page: words, or with `fn` a button; "danger" for what starts or ends a war
	local function row(txt: string, fn: any?, style: string?): any
		if fn then
			return (Kit.button({ text = txt, plain = true, style = style or "secondary", size = UDim2.new(1, 0, 0, 44), textSize = 14, order = nextOrder(), zIndex = list.ZIndex + 1, parent = list, onClick = fn }))
		end
		return Kit.note(list, txt, nextOrder())
	end
	local function head(txt: string, right: string?)
		return Kit.section(list, txt, nextOrder(), right)
	end
	local function close()
		w0.close()
	end
	local busy = false
	local picked: string? = nil -- (the rival you're looking at: its button is under it)
	local paint
	local function act(name: string, payload: any?, closeAfter: boolean?)
		if busy then
			return
		end
		busy = true
		local d = call(name, payload or {})
		busy = false
		if not panel.Parent then
			return
		end
		if not d or not d.ok then
			toast(d and d.error or "Try again.")
		elseif closeAfter then
			close()
			return
		end
		paint()
	end
	-- a button that asks for a second tap
	local function confirm(txt: string, fn: any, style: string?)
		local armed = false
		local b
		b = row(txt, function()
			if armed then
				fn()
			else
				armed = true
				b.Text = "Tap again: " .. txt
			end
		end, style)
		return b
	end
	paint = function(had: any?)
		local d = had or call("gwState", {})
		if not panel.Parent then
			return
		end
		w0.clear()
		order = 0
		if not d or not d.ok then
			Kit.failed(list, nextOrder(), d and d.error, function()
				task.spawn(paint)
			end)
			return
		end
		local rec = d.record or {}
		head(if d.season and d.season.name then tostring(d.season.name) else "This season", string.format("Your score %d", rec.season or 0))
		Kit.row({ parent = list, order = nextOrder(), icon = if d.guild then GuildLogo.draw(nil, d.logo, { size = 40 }) else nil, title = d.guild or "No guild", sub = string.format("%d won, %d lost, %d even, %d recruits", rec.wins or 0, rec.losses or 0, rec.draws or 0, rec.recruits or 0), value = if d.guild then (if d.leader then "Leader" else "Member") else nil, valueColor = C.accentHi })
		-- (the Hunters won in wars: you can ask them along on a Gate's card)
		if #(d.roster or {}) > 0 then
			head("Hunters you won")
		end
		for i, r in d.roster or {} do
			local class = tostring(r.class or "fighter")
			local line = Kit.row({ parent = list, order = nextOrder(), title = tostring(r.name), sub = string.format("%s-rank %s from %s", ({ "E", "D", "C", "B", "A", "S" })[r.rank or 1] or "E", string.upper(string.sub(class, 1, 1)) .. string.sub(class, 2), tostring(r.from or "a rival guild")) })
			if table.find(d.bring or {}, "won:" .. tostring(r.id)) then
				Kit.status(line, "Comes with you", "good")
			end
		end
		-- (every server's guilds this week: server/Worldwide)
		local board = d.board and d.board.rows or {}
		if #board > 0 then
			head("Best guilds this week", if d.board.here then "This server" else "Every server")
		end
		for i, g in board do
			if i <= 5 then
				Kit.row({ parent = list, name = "Guild_" .. i, order = nextOrder(), title = string.format("%d.  %s", g.place, tostring(g.name)), sub = string.format("%s%d won, %d lost", if g.by then "Led by " .. g.by .. ", " else "", g.wins or 0, g.losses or 0), value = tostring(g.points) })
			end
		end
		if not d.guild then
			row("You need a guild to go to war. Make or join one: Map, then Home and guild.")
			return
		end
		-- (somebody picked a fight with you: yes or no)
		local ch = d.challenge
		if ch and not d.war then
			head(tostring(ch.name) .. " wants a war", string.format("%d min to answer", math.max(1, math.ceil((ch.left or 60) / 60))))
			Kit.row({ parent = list, order = nextOrder(), icon = crestOf(ch.id, 44), title = tostring(ch.name), sub = "Win: " .. Money.say(ch.money or 0) .. " and their Gates" })
			row("Fight them", function()
				act("gwAnswer", { accept = true }, true)
			end, "danger")
			row("No", function()
				act("gwAnswer", { accept = false })
			end)
		end
		local w = d.war
		if w and w.state == "declared" then
			if d.offer then
				head(w.a.name .. " declared war on your guild")
				confirm("Accept the war", function()
					act("gwRespond", { accept = true })
				end, "danger")
				row("Refuse", function()
					act("gwRespond", { accept = false })
				end)
			else
				row("Waiting for " .. w.b.name .. " to answer.")
			end
		elseif w and w.state == "live" then
			head("The war", if w.left then tostring(w.left) .. " s left" else nil)
			local target = math.max(1, w.target or 300)
			-- (whose war it is: the two logos face each other)
			local face = make("Frame", { Name = "Faces", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 64), LayoutOrder = nextOrder(), ZIndex = list.ZIndex + 1 }, list)
			for i, s in { w.a, w.b } do
				crest(s, 60, face, UDim2.fromScale(if i == 1 then 0.28 else 0.72, 0.5))
			end
			Kit.text({ Name = "Versus", Text = "against", FontFace = Theme.fonts.uiMedium, TextSize = 13, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Center, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(70, 18), ZIndex = list.ZIndex + 2, Parent = face })
			Kit.meter({ parent = list, order = nextOrder(), label = w.a.name, value = w.a.score, max = target, color = if (w.side or "a") == "a" then blue else red })
			Kit.meter({ parent = list, order = nextOrder(), label = w.b.name, value = w.b.score, max = target, color = if (w.side or "a") == "a" then red else blue })
			for _, p in w.points or {} do
				Kit.row({ parent = list, order = nextOrder(), title = p.name, value = (string.gsub(if p.owner == "a" then w.a.name elseif p.owner == "b" then w.b.name else "Nobody", "^%l", string.upper)) })
			end
			row(string.format("First to %d wins, or the most when time runs out.%s", target, if w.master == "out" then " Their guild master is fighting." else ""))
			row("Go to the battle", function()
				act("gwGo", {}, true)
			end, "primary")
			row("Stand on a glowing point to take it. A point with a gold outline gives double and moves every 25 seconds. Beat their Hunters and their guild master.")
			if d.leader then
				head("Offer peace")
				for _, t in d.terms or {} do
					confirm(t.name .. ": " .. t.text, function()
						act("gwPeace", { term = t.id })
					end)
				end
			end
		else
			if d.house then
				if not ch then
					row(string.format("%s's master decides its wars. When a rival wants one, it's in your Alerts, and here. You fight beside your guild's own people.", tostring(d.house)))
				end
				head("The Guild Quarter")
				for _, r in d.rivals or {} do
					local past, tone = pastOf(r.past)
					if r.short == d.house then
						past, tone = "Your guild", Theme.tint.blue
					elseif r.busy then
						past, tone = "At war", red
					end
					Kit.row({ parent = list, order = nextOrder(), icon = crestOf(r.id, 44), title = tostring(r.short), sub = who(r), value = past, valueColor = tone, valueWidth = 88 })
				end
			elseif not d.leader then
				row("Only your guild leader can declare a war. When your guild fights, it shows here.")
			else
				head("Declare war", "Win: money and their Gates")
				for _, r in d.rivals or {} do
					-- (who they are, what they'd send, what beating them gives, how it went before)
					local name = tostring(r.short or r.name)
					local art = crestOf(r.id, 44)
					local past, tone = pastOf(r.past)
					if r.busy then
						past, tone = "At war", red
					end
					local open_ = picked == r.id and not r.busy
					Kit.row({
						parent = list, name = "Rival_" .. tostring(r.id), order = nextOrder(), icon = art, title = name, height = 72, selected = open_,
						sub = who(r) .. (if r.money then "\nWin: " .. Money.say(r.money) else ""),
						value = past, valueColor = tone, valueWidth = 88,
						onClick = if r.busy then nil else function()
							local at = list.CanvasPosition
							picked = if open_ then nil else r.id
							paint(d)
							list.CanvasPosition = at -- (the page stays where it was)
						end,
					})
					if open_ then
						local b = row("Declare war on " .. name, function()
							act("gwDeclare", { rival = r.id }, true)
						end, "danger")
						-- (one at the foot of the screen: its button comes into view, once the page is laid out)
						task.delay(0.06, function()
							if b.Parent then
								local over = b.AbsolutePosition.Y + b.AbsoluteSize.Y + 12 - (list.AbsolutePosition.Y + list.AbsoluteSize.Y)
								if over > 0 then
									list.CanvasPosition += Vector2.new(0, over)
								end
							end
						end)
					end
				end
				if #(d.guilds or {}) > 0 then
					head("Player guilds here", "They must accept")
					for _, g in d.guilds do
						Kit.row({ parent = list, order = nextOrder(), icon = GuildLogo.draw(nil, g.logo, { size = 40 }), title = tostring(g.name), sub = if g.busy then "At war" else "Free to fight" })
						if not g.busy then
							confirm("Declare war on " .. tostring(g.name), function()
								act("gwDeclare", { guild = g.id })
							end)
						end
					end
				end
				row("Win: money, your guild's standing, and that district's Gate rights for the season. Nobody dies in a guild war: a Hunter who goes down is carried off the field.")
			end
		end
	end
	paint()
end

-- ── the HUD ──
-- (one line at the top right, client/HudSlots: the score, a mark a point in its holder's colour,
-- and the time left)
local line: any = nil
local function hud(parent: Instance): any
	local f = parent:FindFirstChild("GuildWarHud")
	if f and line and line.frame == f then
		return line
	end
	line = Kit.cityLine({ parent = parent, name = "GuildWarHud", zIndex = 60 })
	return line
end

local function colorOf(side: string?): string
	if side == "a" then
		return string.format("rgb(%d,%d,%d)", blue.R * 255, blue.G * 255, blue.B * 255)
	elseif side == "b" then
		return string.format("rgb(%d,%d,%d)", red.R * 255, red.G * 255, red.B * 255)
	end
	return "rgb(178,184,194)"
end

function GuildWar.onPush(parent: Instance, _call: any, payload: any, toast: any)
	local w = payload.guildWar
	if payload.guildWarOffer and not payload.toast then
		toast(tostring(payload.guildWarOffer.from) .. " declared war on your guild. Open the map, then Home and guild, to answer.", { notice = "important", title = "GUILD WAR", key = "guildwar" })
	end
	if type(w) ~= "table" then
		return
	end
	if w.state ~= "live" or payload.over then
		local f = parent:FindFirstChild("GuildWarHud")
		if f then
			f:Destroy()
		end
		if type(payload.over) == "table" then
			local o = payload.over
			local bits = { o.line or "The war is over." }
			if o.money and o.money ~= 0 then
				table.insert(bits, (if o.money > 0 then "+" else "-") .. Money.say(math.abs(o.money)))
			end
			if o.share == "away" and o.won then
				table.insert(bits, "a quarter of the prize: you weren't at the war")
			end
			if o.favour and o.favour ~= 0 then
				table.insert(bits, string.format("%+d favour", o.favour))
			end
			if o.gateRights then
				table.insert(bits, "Gate rights in their district this season")
			end
			if o.gained then
				table.insert(bits, o.gained)
			end
			if o.lost then
				table.insert(bits, o.lost)
			end
			toast(table.concat(bits, "  ·  "), { notice = "important", title = "THE WAR IS OVER", key = "guildwar" })
		end
		return
	end
	local f = hud(parent)
	local mine = w.side or "a"
	local a, b = w.a, w.b
	local pts = {}
	for _, p in w.points or {} do
		table.insert(pts, string.format('<font color="%s">%s</font>', colorOf(p.owner), if p.relay then "◆" else "●"))
	end
	f.set(string.format("%s %d : %d %s", a.name, a.score, b.score, b.name), table.concat(pts, " ") .. (if w.left then string.format("  %d:%02d", math.floor(w.left / 60), w.left % 60) else ""), if w.master == "out" then Theme.tint.gold elseif mine == "b" then red else blue) -- (gold: a guild master is out there)
end

return GuildWar
