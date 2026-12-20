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

local ink = Color3.fromRGB(18, 25, 39)
local mint = Color3.fromRGB(119, 232, 210)
local white = Color3.fromRGB(232, 239, 255)
local blue = Color3.fromRGB(90, 200, 255)
local red = Color3.fromRGB(255, 110, 100)
local dim = Color3.fromRGB(35, 47, 67)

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
	local panel = make("Frame", { Name = "GuildWar", Size = UDim2.fromScale(0.88, 0.8), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = ink, ZIndex = 85 }, parent)
	make("UISizeConstraint", { MaxSize = Vector2.new(440, 580) }, panel)
	make("UICorner", { CornerRadius = UDim.new(0, 14) }, panel)
	make("UIStroke", { Color = mint, Transparency = 0.55 }, panel)
	local list = make("ScrollingFrame", { Size = UDim2.new(1, -26, 1, -70), Position = UDim2.fromOffset(14, 56), BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, ZIndex = 86 }, panel)
	local order = 0
	local function row(txt: string, fn: any?, c: Color3?, h: number?): any
		order += 1
		local b = make(if fn then "TextButton" else "TextLabel", { LayoutOrder = order, Size = UDim2.new(1, -6, 0, h or 52), BackgroundTransparency = if fn then 0 else 1, BackgroundColor3 = dim, TextColor3 = c or white, Font = Enum.Font.GothamMedium, TextSize = 15, TextWrapped = true, Text = txt, ZIndex = 87 }, list)
		if fn then
			make("UICorner", { CornerRadius = UDim.new(0, 8) }, b)
			b.Activated:Connect(fn)
		end
		return b
	end
	local function close()
		panel:Destroy()
	end
	local x = row("Close  ×", close, mint)
	x.Parent = panel
	x.Size = UDim2.fromOffset(83, 34)
	x.Position = UDim2.new(1, -96, 0, 11)
	local title = row("GUILD WAR", nil, mint)
	title.Parent = panel
	title.Position = UDim2.fromOffset(10, 8)
	title.Size = UDim2.new(1, -112, 0, 40)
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
	local function confirm(txt: string, fn: any, c: Color3?)
		local armed = false
		local b
		b = row(txt, function()
			if armed then
				fn()
			else
				armed = true
				b.Text = "Tap again: " .. txt
			end
		end, c or mint)
		return b
	end
	paint = function()
		local d = call("gwState", {})
		if not panel.Parent then
			return
		end
		list:ClearAllChildren()
		order = 0
		make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, list)
		if not d or not d.ok then
			row((d and d.error) or "Couldn't load the war screen. Try again.")
			return
		end
		local rec = d.record or {}
		row("Gold outline • Hold that point uncontested for double points. It moves every 25 seconds.",nil,mint,56)
		row(string.format("%s  •  your score %d", tostring(d.season and d.season.name or "This season"), rec.season or 0), nil, mint, 34)
		row(string.format("Wars won %d  •  lost %d  •  even %d  •  recruits %d", rec.wins or 0, rec.losses or 0, rec.draws or 0, rec.recruits or 0), nil, nil, 34)
		-- (the NPC Hunters won in wars: they walk into your Gates with you)
		for i, r in d.roster or {} do
			row(string.format("%s  •  %s-rank %s  •  from %s%s", tostring(r.name), ({ "E", "D", "C", "B", "A", "S" })[r.rank or 1] or "E", string.upper(string.sub(tostring(r.class or "fighter"), 1, 1)) .. string.sub(tostring(r.class or "fighter"), 2), tostring(r.from or "a rival guild"), if i <= (d.raidRecruits or 2) then "  •  raids with you" else ""), nil, nil, 30)
		end
		if not d.guild then
			row("You need a guild to go to war. Make one or join one in Home / Guild.")
			return
		end
		row(d.guild .. "   /   " .. (if d.leader then "Leader" else "Member"), nil, mint, 34)
		local w = d.war
		if w and w.state == "declared" then
			if d.offer then
				row(w.a.name .. " declared war on your guild.", nil, red)
				confirm("Accept the war", function()
					act("gwRespond", { accept = true })
				end, red)
				row("Refuse", function()
					act("gwRespond", { accept = false })
				end)
			else
				row("Waiting for " .. w.b.name .. " to answer...", nil, mint)
			end
		elseif w and w.state == "live" then
			row(string.format("%s %d   vs   %d %s", w.a.name, w.a.score, w.b.score, w.b.name), nil, white, 40)
			local held = {}
			for _, p in w.points or {} do
				table.insert(held, p.name .. ": " .. (if p.owner == "a" then w.a.name elseif p.owner == "b" then w.b.name else "nobody"))
			end
			row(table.concat(held, "\n"), nil, nil, 64)
			row(string.format("First to %d, or the most when time runs out (%ss left).%s", w.target or 300, tostring(w.left or "?"), if w.master == "out" then " Their guild master is fighting!" else ""), nil, nil, 44)
			row("Go to the battle", function()
				act("gwGo", {}, true)
			end, mint)
			row("Stand on a glowing point to take it. Hold points to score. Beat their Hunters and their guild master.", nil, nil, 56)
			if d.leader then
				row("Offer peace:", nil, mint, 28)
				for _, t in d.terms or {} do
					confirm(t.name .. "  •  " .. t.text, function()
						act("gwPeace", { term = t.id })
					end, Color3.fromRGB(255, 200, 150))
				end
			end
		else
			if not d.leader then
				row("Only your guild leader can declare a war. When your guild fights, it shows here.")
			else
				row("Declare war on a guild of the Guild Quarter:", nil, mint, 30)
				for _, r in d.rivals or {} do
					if r.busy then
						row(r.short .. "  •  already at war")
					else
						confirm(string.format("%s  •  %s  •  master %s", r.short or r.name, string.upper(string.sub(r.tier or "", 1, 1)) .. string.sub(r.tier or "", 2), tostring(r.master or "?")), function()
							act("gwDeclare", { rival = r.id }, true)
						end, red)
					end
				end
				if #(d.guilds or {}) > 0 then
					row("Or another player guild in this server (they must accept):", nil, mint, 30)
					for _, g in d.guilds do
						if not g.busy then
							confirm(tostring(g.name), function()
								act("gwDeclare", { guild = g.id })
							end, red)
						end
					end
				end
				row("Win: money, your guild's standing, and that district's Gate rights for the season. Nobody dies in a guild war: a Hunter who goes down is carried off the field.", nil, nil, 72)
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
	f = make("Frame", { Name = "GuildWarHud", Size = UDim2.fromOffset(320, 58), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 64), BackgroundColor3 = ink, BackgroundTransparency = 0.15, ZIndex = 60 }, parent)
	make("UICorner", { CornerRadius = UDim.new(0, 10) }, f)
	make("UIStroke", { Color = mint, Transparency = 0.6 }, f)
	make("TextLabel", { Name = "Score", Size = UDim2.new(1, -12, 0, 26), Position = UDim2.fromOffset(6, 2), BackgroundTransparency = 1, TextColor3 = white, Font = Enum.Font.GothamBold, TextSize = 15, Text = "", ZIndex = 61 }, f)
	make("TextLabel", { Name = "Points", Size = UDim2.new(1, -12, 0, 24), Position = UDim2.fromOffset(6, 30), BackgroundTransparency = 1, TextColor3 = white, Font = Enum.Font.Gotham, TextSize = 13, RichText = true, Text = "", ZIndex = 61 }, f)
	return f
end

local function colorOf(side: string?): string
	if side == "a" then
		return string.format("rgb(%d,%d,%d)", blue.R * 255, blue.G * 255, blue.B * 255)
	elseif side == "b" then
		return string.format("rgb(%d,%d,%d)", red.R * 255, red.G * 255, red.B * 255)
	end
	return "rgb(200,200,210)"
end

function GuildWar.onPush(parent: Instance, _call: any, payload: any, toast: any)
	local w = payload.guildWar
	if payload.guildWarOffer and not payload.toast then
		toast(tostring(payload.guildWarOffer.from) .. " declared war on your guild. Open Home / Guild / Guild war to answer.")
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
			toast(table.concat(bits, "  •  "))
		end
		return
	end
	local f = hud(parent)
	local mine = w.side or "a"
	local a, b = w.a, w.b
	f.Score.Text = string.format("%s %d  —  %d %s%s", a.name, a.score, b.score, b.name, if w.left then string.format("   %d:%02d", math.floor(w.left / 60), w.left % 60) else "")
	local pts = {}
	for _, p in w.points or {} do
		table.insert(pts, string.format('<font color="%s">● %s</font>', colorOf(p.owner), (if p.relay then "2× " else "")..p.name))
	end
	f.Points.Text = table.concat(pts, "   ") .. (if w.master == "out" then '   <font color="rgb(255,200,90)">MASTER</font>' else "")
	local _ = mine
end

return GuildWar
