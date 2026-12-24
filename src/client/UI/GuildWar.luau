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
local GuildWar = {}

local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local C = Theme.colors
-- (the two sides of a war keep one colour each: yours blue, theirs red, with the names beside)
local blue = Color3.fromRGB(104, 172, 244)
local red = Color3.fromRGB(240, 110, 108)

local function make(class: string, props: any, par: Instance?): any
	local v = Instance.new(class)
	for k, x in props do
		v[k] = x
	end
	v.Parent = par
	return v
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
	paint = function()
		local d = call("gwState", {})
		if not panel.Parent then
			return
		end
		w0.clear()
		order = 0
		if not d or not d.ok then
			row((d and d.error) or "Couldn't load the war screen. Try again.")
			return
		end
		local rec = d.record or {}
		head(if d.season and d.season.name then tostring(d.season.name) else "This season", string.format("Your score %d", rec.season or 0))
		local mine = Kit.row({ parent = list, order = nextOrder(), title = d.guild or "No guild", sub = string.format("%d won, %d lost, %d even, %d recruits", rec.wins or 0, rec.losses or 0, rec.draws or 0, rec.recruits or 0) })
		if d.guild then
			Kit.status(mine, if d.leader then "Leader" else "Member", "accent")
		end
		-- (the NPC Hunters won in wars: they walk into your Gates with you)
		if #(d.roster or {}) > 0 then
			head("Hunters you won")
		end
		for i, r in d.roster or {} do
			local class = tostring(r.class or "fighter")
			local line = Kit.row({ parent = list, order = nextOrder(), title = tostring(r.name), sub = string.format("%s-rank %s from %s", ({ "E", "D", "C", "B", "A", "S" })[r.rank or 1] or "E", string.upper(string.sub(class, 1, 1)) .. string.sub(class, 2), tostring(r.from or "a rival guild")) })
			if i <= (d.raidRecruits or 2) then
				Kit.status(line, "Raids with you", "good")
			end
		end
		if not d.guild then
			row("You need a guild to go to war. Make or join one in Home and guild.")
			return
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
			Kit.meter({ parent = list, order = nextOrder(), label = w.a.name, value = w.a.score, max = target, color = if (w.side or "a") == "a" then blue else red })
			Kit.meter({ parent = list, order = nextOrder(), label = w.b.name, value = w.b.score, max = target, color = if (w.side or "a") == "a" then red else blue })
			for _, p in w.points or {} do
				Kit.row({ parent = list, order = nextOrder(), title = p.name, value = if p.owner == "a" then w.a.name elseif p.owner == "b" then w.b.name else "Nobody" })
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
			if not d.leader then
				row("Only your guild leader can declare a war. When your guild fights, it shows here.")
			else
				head("Declare war", "Guild Quarter")
				for _, r in d.rivals or {} do
					if r.busy then
						Kit.status(Kit.row({ parent = list, order = nextOrder(), title = r.short }), "At war", "sub")
					else
						confirm(string.format("%s (%s), %s", r.short or r.name, string.upper(string.sub(r.tier or "", 1, 1)) .. string.sub(r.tier or "", 2), if r.master then "led by " .. tostring(r.master) else "no master yet"), function()
							act("gwDeclare", { rival = r.id }, true)
						end)
					end
				end
				if #(d.guilds or {}) > 0 then
					head("Player guilds here", "They must accept")
					for _, g in d.guilds do
						if not g.busy then
							confirm(tostring(g.name), function()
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
local function hud(parent: Instance): any
	local f = parent:FindFirstChild("GuildWarHud")
	if f then
		return f
	end
	f = make("Frame", { Name = "GuildWarHud", Size = UDim2.new(1, -24, 0, 54), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 64), BackgroundColor3 = C.panel, BackgroundTransparency = 0.12, ZIndex = 60 }, parent)
	make("UISizeConstraint", { MaxSize = Vector2.new(420, 54) }, f)
	make("UICorner", { CornerRadius = UDim.new(0, 10) }, f)
	make("UIStroke", { Color = C.strokeHi, Transparency = Kit.KEYLINE }, f)
	make("TextLabel", { Name = "Score", Size = UDim2.new(1, -12, 0, 26), Position = UDim2.fromOffset(6, 2), BackgroundTransparency = 1, TextColor3 = C.text, FontFace = Theme.fonts.title, TextSize = 16, TextTruncate = Enum.TextTruncate.AtEnd, Text = "", ZIndex = 61 }, f)
	make("TextLabel", { Name = "Points", Size = UDim2.new(1, -12, 0, 24), Position = UDim2.fromOffset(6, 30), BackgroundTransparency = 1, TextColor3 = C.sub, FontFace = Theme.fonts.uiMedium, TextSize = 12, RichText = true, Text = "", ZIndex = 61 }, f)
	return f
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
		toast(tostring(payload.guildWarOffer.from) .. " declared war on your guild. Open Home and guild to answer.", { notice = "important", title = "GUILD WAR", key = "guildwar" })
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
	f.Score.Text = string.format("%s %d : %d %s%s", a.name, a.score, b.score, b.name, if w.left then string.format(" · %d:%02d", math.floor(w.left / 60), w.left % 60) else "")
	local pts = {}
	for _, p in w.points or {} do
		table.insert(pts, string.format('<font color="%s">● %s</font>', colorOf(p.owner), (if p.relay then "2× " else "")..p.name))
	end
	f.Points.Text = table.concat(pts, " ") .. (if w.master == "out" then ' <font color="rgb(255,200,90)">Master out</font>' else "")
	local _ = mine
end

return GuildWar
