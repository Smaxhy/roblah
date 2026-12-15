local hooked: any = nil
--[[
	GUILDS ON SCREEN (BitLeveling): the Hunter app (Gate alerts), the crests, the life
	screen's ALERTS and GUILD pills, and what the server pushes about Gates. The guild sheet
	and the directory are UI/GuildSheet; the auction board is UI/AuctionBoard. The rules and
	the words are Games/BitLeveling/Guilds.luau's; server/HunterLive/GateAccess serves them.

		GuildUi.crest(card, size)          a guild's crest from primitives: its shape (shield,
		                                   diamond, round, hex, banner, star, tower, ring, leaf,
		                                   cross) in its colours, its letter
		GuildUi.static(id)                 a guild's own entry in GuildList (its history, motto,
		                                   hall, officers: the long words the view leaves out)
		GuildUi.trend(parent, points, color, size)   its reputation over the years, a column a year
		GuildUi.masterLook(id, master?)    how its master is drawn (their own look, or their
		                                   class's outfit; a face from their name)
		GuildUi.figure(parent, desc, opts) someone standing, head to feet, in a ViewportFrame
		                                   (NpcProfile's portrait, framed to fit)
		GuildUi.attach({ ctx, hud, gui, call, apply, toast })
		                                   the pills beside PARTY, and ctx.actions.openAlerts /
		                                   openGuild / openAuction; a guild's letter (UI/
		                                   GuildInvite) over its card when one scouts you
		GuildUi.onPush(payload)            { gateAlert }, { gateAuction = true }, { guilds }
		GuildUi.openAlerts(gui, call, opts { view?, apply?, toast? })   the Hunter app
		GuildUi.close()

	THE HUNTER APP: every alert newest first, its Gate's badge, what it is ("GATE ALERT ·
	B-rank · Seoul"), its words, and whether you have access and how ("ACCESS · Your guild's
	Gate", or "NO ACCESS · Licensed to Ironvale" and how to get it), with its action: GO IN
	(the raid card), GO TO IT / TAKE ME THERE (a live Gate: its cutscene, then walk in), BID
	(the auction board). SETTINGS turns kinds of alert on and off.
]]

local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local HunterUi = require(script.Parent:WaitForChild("HunterUi"))
local Emblem = require(script.Parent:WaitForChild("Emblem"))
local Tip = require(script.Parent:WaitForChild("Tip"))
local C, F = Theme.colors, Theme.fonts
local new = Kit.new

local GuildUi = {}
-- (what attach() was handed: declared before every function that reads it)
local hooked: any = nil

local WHITE = Color3.new(1, 1, 1)
local GREEN = Color3.fromRGB(122, 214, 150)
local AMBER = Color3.fromRGB(255, 190, 90)
local RED = Color3.fromRGB(255, 110, 110)
local TONES = { good = GREEN, danger = RED, plain = Color3.fromRGB(220, 226, 240), strange = Color3.fromRGB(176, 150, 255) }
GuildUi.TONES = TONES
GuildUi.GREEN, GuildUi.AMBER, GuildUi.RED = GREEN, AMBER, RED

local function rgb(t: any, fallback: Color3): Color3
	if type(t) == "table" and t[1] then
		return Color3.fromRGB(t[1], t[2], t[3])
	end
	return fallback
end
GuildUi.rgb = rgb

-- a guild's colour taken down far enough for white words on it: a pale guild (Ironvale's steel,
-- a white or a gold) goes deeper than a dark one, so its name still reads on its band
function GuildUi.deep(color: Color3): Color3
	local lum = color.R * 0.3 + color.G * 0.59 + color.B * 0.11
	return color:Lerp(Color3.new(0, 0, 0), math.clamp(0.35 + (lum - 0.5) * 0.8, 0.35, 0.62))
end

-- a guild's own entry in Games/BitLeveling/GuildList (shared with the client): the long words
-- (history, motto, hall, officers) the directory's short entries leave out
local staticById: { [string]: any }? = nil
function GuildUi.static(id: string?): any?
	if staticById == nil then
		staticById = {}
		pcall(function()
			local RS = game:GetService("ReplicatedStorage")
			local shared = RS:FindFirstChild("LifeSim")
			local games = shared and shared:FindFirstChild("Games")
			local pack = games and games:FindFirstChild("BitLeveling")
			local m = pack and pack:FindFirstChild("GuildList")
			if m then
				for _, def in require(m :: any) do
					(staticById :: any)[def.id] = def
				end
			end
		end)
	end
	return id and (staticById :: any)[id] or nil
end

-- the game's named people (Games/BitLeveling/Roster), by id: a master who is one of them
-- (GuildList's master.roster) wears their look
local rosterById: { [string]: any }? = nil
local function rosterPerson(id: string?): any?
	if not id then
		return nil
	end
	if rosterById == nil then
		rosterById = {}
		pcall(function()
			local RS = game:GetService("ReplicatedStorage")
			local shared = RS:FindFirstChild("LifeSim")
			local games = shared and shared:FindFirstChild("Games")
			local pack = games and games:FindFirstChild("BitLeveling")
			local m = pack and pack:FindFirstChild("Roster")
			if m then
				for _, p in require(m :: any) do
					if type(p) == "table" and p.id then
						(rosterById :: any)[p.id] = p
					end
				end
			end
		end)
	end
	return (rosterById :: any)[id]
end

local function seedOf(text: string): number
	local h = 5381
	for i = 1, #text do
		h = (h * 33 + string.byte(text, i)) % 2147483647
	end
	return h
end

-- how a guild's master is drawn, the way every named person is (Engine/Party.lookOf's shape,
-- which UI/NpcProfile's lookFor dresses with Hunter/Looks): their own look where they have one
-- (GuildList's master.look, or their Roster entry's), else their class's outfit for their rank;
-- their face and hair from their name, so they look the same on every screen and in every life.
-- id: the guild's id (or its GuildList entry); master: the view's master, if the entry has none
function GuildUi.masterLook(id: any, master: any?): any
	local def = if type(id) == "table" then id else GuildUi.static(id)
	local m = (def and def.master) or master or {}
	local person = rosterPerson(m.roster)
	local look = m.look or (person and person.look) or nil
	local name = tostring(m.name or (master and master.name) or (def and def.id) or "")
	return {
		preset = look and look.preset or nil,
		overrides = look and look.overrides or nil,
		seed = seedOf(name),
		rank = m.rank or (master and master.rank) or 3,
		class = m.class or (master and master.class) or "fighter",
		-- who they are (a look made for this one person finds them by these): the same id
		-- Party.personId gives them, so the letter, the guild page and a profile draw one person
		person = if type(m.roster) == "string" then m.roster elseif def and def.id and name ~= "" then "guild:" .. def.id .. ":" .. name else nil,
		name = name,
		roster = m.roster,
		guild = def and def.id or nil,
	}
end

-- someone standing, head to feet: their R6 rig built the shared way (UI/NpcProfile's portrait:
-- Hunter/Looks dresses them, Hunter/R6Rig builds them), then the camera set back until all of
-- them is in the frame, with a little room over their head. opts: { size (offsets), position,
-- aspect (the frame's width over its height, when size is in scale), zIndex, cornerRadius,
-- name }
function GuildUi.figure(parent: Instance, desc: any, opts: any?): ViewportFrame?
	opts = opts or {}
	local vp: any = nil
	pcall(function()
		local NpcProfile = require(script.Parent:WaitForChild("NpcProfile") :: any)
		vp = NpcProfile.kit.portrait(parent, desc, { size = opts.size, position = opts.position, full = true, zIndex = opts.zIndex, cornerRadius = opts.cornerRadius or 8 })
	end)
	if not vp then
		return nil
	end
	vp.Name = opts.name or "Figure"
	local aspect = opts.aspect
	if not aspect then
		local s = opts.size
		aspect = if s and s.Y.Offset > 0 and s.X.Scale == 0 and s.Y.Scale == 0 then s.X.Offset / s.Y.Offset else 0.75
	end
	GuildUi.frameWhole(vp, aspect)
	return vp
end

-- set a ViewportFrame's camera back until the whole model in it fits (it faces the camera,
-- down -Z): its height with 7% over the head and 3% under the feet, its width with a margin
function GuildUi.frameWhole(vp: ViewportFrame, aspect: number)
	pcall(function()
		local cam = vp:FindFirstChildOfClass("Camera") :: Camera?
		local model = vp:FindFirstChildOfClass("Model")
		if not cam or not model then
			return
		end
		local lo = Vector3.new(math.huge, math.huge, math.huge)
		local hi = Vector3.new(-math.huge, -math.huge, -math.huge)
		local points = {}
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") and d.Transparency < 0.99 then
				local cf, s = d.CFrame, d.Size / 2
				for _, k in { Vector3.new(-1, -1, -1), Vector3.new(1, -1, -1), Vector3.new(-1, 1, -1), Vector3.new(1, 1, -1), Vector3.new(-1, -1, 1), Vector3.new(1, -1, 1), Vector3.new(-1, 1, 1), Vector3.new(1, 1, 1) } do
					local p = cf * Vector3.new(s.X * k.X, s.Y * k.Y, s.Z * k.Z)
					lo = Vector3.new(math.min(lo.X, p.X), math.min(lo.Y, p.Y), math.min(lo.Z, p.Z))
					hi = Vector3.new(math.max(hi.X, p.X), math.max(hi.Y, p.Y), math.max(hi.Z, p.Z))
					table.insert(points, p)
				end
			end
		end
		if #points == 0 then
			return
		end
		-- (each corner by its own depth: a blade held out in front is nearer, so it looms larger,
		-- but the body behind it isn't pushed back for it)
		local h, w = hi.Y - lo.Y, hi.X - lo.X
		local cx, cy = (lo.X + hi.X) / 2, (lo.Y + hi.Y) / 2 + h * 0.02
		local t = math.tan(math.rad(cam.FieldOfView) / 2)
		local ta = t * math.max(0.2, aspect)
		local camZ = math.huge
		for _, p in points do
			local dy = math.abs(p.Y - cy) + (if p.Y >= cy then h * 0.07 else h * 0.03)
			local dx = math.abs(p.X - cx) + w * 0.04
			camZ = math.min(camZ, p.Z - dy / t, p.Z - dx / ta)
		end
		cam.CFrame = CFrame.new(cx, cy, camZ) * CFrame.Angles(0, math.pi, 0)
	end)
end

-- a guild's reputation over the years: { { year, rep } } as a column a year, the last one lit
-- (all in scale, so it fits whatever frame it's in). opts: { labels = true (the first year, the
-- last number, the rise or fall), z }
function GuildUi.trend(parent: Instance?, points: { any }?, color: Color3, size: UDim2, opts: any?): Frame
	opts = opts or {}
	local z = opts.z or 1
	local f = new("Frame", { Name = "Trend", BackgroundTransparency = 1, Size = size, ZIndex = z })
	local top = if opts.labels then 14 else 0
	local bottom = if opts.labels then 16 else 0
	local plot = new("Frame", { Name = "Plot", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, top), Size = UDim2.new(1, 0, 1, -(top + bottom)), ZIndex = z, Parent = f })
	local pts = points or {}
	local n = #pts
	if n >= 1 then
		local lo, hi = 100, 0
		for _, p in pts do
			lo = math.min(lo, p[2])
			hi = math.max(hi, p[2])
		end
		lo = math.max(0, lo - 10)
		local span = math.max(1, hi - lo)
		-- a faint floor line
		new("Frame", { Name = "Floor", BackgroundColor3 = color, BackgroundTransparency = 0.7, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 1), ZIndex = z, Parent = plot })
		for i, p in pts do
			local last = i == n
			local h = math.clamp((p[2] - lo) / span, 0.08, 1)
			local bar = new("Frame", {
				Name = "Year",
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.new((i - 1) / n, 2, 1, 0),
				Size = UDim2.new(1 / n, -4, h, 0),
				BackgroundColor3 = if last then color:Lerp(WHITE, 0.25) else color,
				BackgroundTransparency = if last then 0 else 0.45,
				BorderSizePixel = 0,
				ZIndex = z + 1,
				Parent = plot,
			}, { new("UICorner", { CornerRadius = UDim.new(0, 3) }) })
			bar:SetAttribute("Year", p[1])
			bar:SetAttribute("Rep", p[2])
		end
		if opts.labels then
			local first, last = pts[1], pts[n]
			local diff = last[2] - first[2]
			local word = if diff > 0 then string.format("up %d", diff) elseif diff < 0 then string.format("down %d", -diff) else "level"
			-- (opts.short, a narrow box: the year it starts from is under the first column anyway)
			local headText = if opts.short then string.format("REPUTATION · %s", string.upper(word)) else string.format("REPUTATION · %s SINCE GATE YEAR %d", string.upper(word), first[1])
			new("TextLabel", { Name = "Head", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 14), Text = headText, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, FontFace = F.display, TextSize = 11, TextColor3 = C.sub, ZIndex = z, Parent = f })
			new("TextLabel", { Name = "From", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(0.5, 0, 0, 14), Text = "GATE YEAR " .. tostring(first[1]), TextXAlignment = Enum.TextXAlignment.Left, FontFace = F.display, TextSize = 11, TextColor3 = C.faint, ZIndex = z, Parent = f })
			new("TextLabel", { Name = "To", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, 0, 1, 0), Size = UDim2.new(0.5, 0, 0, 14), Text = string.format("YEAR %d · %d", last[1], last[2]), TextXAlignment = Enum.TextXAlignment.Right, FontFace = F.display, TextSize = 11, TextColor3 = color:Lerp(WHITE, 0.25), ZIndex = z, Parent = f })
		end
	end
	if parent then
		f.Parent = parent
	end
	return f
end

-- ── a crest ────────────────────────────────────────────────────────────────
-- (where the letter sits on each shape: a shield's and a banner's a little high, a tower's low)
local function markShift(shape: string): number
	if shape == "shield" or shape == "banner" then
		return -0.04
	elseif shape == "tower" then
		return 0.08
	end
	return 0
end

function GuildUi.crest(card: any, size: number?): Frame
	local s = size or 40
	local c1 = rgb(card and card.color, C.accent)
	local c2 = rgb(card and card.color2, C.panelLo)
	local shape = (card and card.crest and card.crest.shape) or "shield"
	local mark = (card and card.crest and card.crest.mark) or "?"
	local holder = new("Frame", { Name = "Crest", BackgroundTransparency = 1, Size = UDim2.fromOffset(s, s) })
	local function piece(color: Color3, w: number, h: number, x: number, y: number, rot: number?, radius: number?, z: number?): Frame
		local f = new("Frame", {
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(math.floor(x + 0.5), math.floor(y + 0.5)),
			Size = UDim2.fromOffset(math.max(1, math.floor(w + 0.5)), math.max(1, math.floor(h + 0.5))),
			Rotation = rot or 0,
			ZIndex = z or 1,
			Parent = holder,
		})
		if radius then
			new("UICorner", { CornerRadius = if radius >= 1 then UDim.new(1, 0) else UDim.new(0, math.floor(s * radius)), Parent = f })
		end
		return f
	end
	-- the silhouette in the guild's colour, the field inside it in its second colour
	local function draw(color: Color3, k: number, z: number)
		local cx, cy = s / 2, s / 2
		if shape == "round" then
			piece(color, s * 0.92 * k, s * 0.92 * k, cx, cy, 0, 1, z)
		elseif shape == "diamond" then
			piece(color, s * 0.66 * k, s * 0.66 * k, cx, cy, 45, 0.08, z)
		elseif shape == "hex" then
			local w = s * 0.86 * k
			for _, rot in { 0, 60, 120 } do
				piece(color, w, w * 0.577, cx, cy, rot, nil, z)
			end
		elseif shape == "banner" then
			piece(color, s * 0.62 * k, s * 0.62 * k, cx, cy - s * 0.1, 0, 0.06, z)
			piece(color, s * 0.44 * k, s * 0.44 * k, cx, cy + s * 0.16, 45, nil, z)
		elseif shape == "star" then
			-- eight points: two squares, one turned
			piece(color, s * 0.64 * k, s * 0.64 * k, cx, cy, 0, 0.04, z)
			piece(color, s * 0.64 * k, s * 0.64 * k, cx, cy, 45, 0.04, z)
		elseif shape == "tower" then
			-- a keep with three battlements
			piece(color, s * 0.62 * k, s * 0.64 * k, cx, cy + s * 0.1, 0, 0.06, z)
			for _, dx in { -0.22, 0, 0.22 } do
				piece(color, s * 0.15 * k, s * 0.2 * k, cx + s * dx * k, cy - s * 0.26 * k, 0, nil, z)
			end
		elseif shape == "ring" then
			-- a round with four studs on its rim
			piece(color, s * 0.84 * k, s * 0.84 * k, cx, cy, 0, 1, z)
			if z == 1 then
				for i = 0, 3 do
					local a = math.rad(i * 90 + 45)
					piece(color, s * 0.16, s * 0.16, cx + math.cos(a) * s * 0.4, cy + math.sin(a) * s * 0.4, 45, nil, z)
				end
			end
		elseif shape == "leaf" then
			piece(color, s * 0.5 * k, s * 0.92 * k, cx, cy, 35, 1, z)
		elseif shape == "cross" then
			piece(color, s * 0.36 * k, s * 0.9 * k, cx, cy, 0, 0.06, z)
			piece(color, s * 0.9 * k, s * 0.36 * k, cx, cy, 0, 0.06, z)
		else -- shield
			piece(color, s * 0.8 * k, s * 0.56 * k, cx, cy - s * 0.12, 0, 0.12, z)
			piece(color, s * 0.57 * k, s * 0.57 * k, cx, cy + s * 0.1, 45, 0.04, z)
		end
	end
	draw(c1, 1, 1)
	draw(c2, 0.8, 2)
	new("TextLabel", {
		Name = "Mark",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(math.floor(s / 2), math.floor(s / 2 + markShift(shape) * s)),
		Size = UDim2.fromOffset(s, math.floor(s * 0.46)),
		Text = mark,
		TextColor3 = c1:Lerp(WHITE, 0.2),
		FontFace = F.display,
		TextScaled = true,
		ZIndex = 3,
		Parent = holder,
	})
	return holder
end

-- a small pill ("STRIKE TEAM", "KEEN")
function GuildUi.pill(parent: Instance, text: string, color: Color3, order: number?): TextLabel
	return new("TextLabel", {
		Name = "Pill",
		BackgroundColor3 = color,
		BackgroundTransparency = 0.82,
		Size = UDim2.fromOffset(0, 20),
		AutomaticSize = Enum.AutomaticSize.X,
		Text = string.upper(text),
		TextColor3 = color:Lerp(WHITE, 0.3),
		FontFace = F.display,
		TextSize = 11,
		LayoutOrder = order or 0,
		Parent = parent,
	}, { Kit.round(), Kit.padding(0, 8, 0, 8), Kit.stroke(color, 1, 0.45) })
end

-- a small button for a row
function GuildUi.button(parent: Instance, text: string, style: string, order: number, onClick: () -> (), enabled: boolean?): TextButton
	local btn = Kit.button({
		name = "Btn_" .. string.gsub(string.lower(text), "%W", ""),
		text = text,
		style = style,
		size = UDim2.fromOffset(0, 30),
		autoSize = Enum.AutomaticSize.X,
		textSize = 12,
		order = order,
		enabled = enabled ~= false,
		onClick = onClick,
		parent = parent,
	})
	Kit.padding(0, 12, 0, 12).Parent = btn
	return btn
end

-- a row of buttons that wraps on a narrow screen
function GuildUi.buttonRow(parent: Instance, order: number): Frame
	local row = new("Frame", { Name = "Buttons", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order, Parent = parent })
	local list = Kit.list(6, Enum.FillDirection.Horizontal, nil, Enum.VerticalAlignment.Center)
	pcall(function()
		(list :: any).Wraps = true
	end)
	list.Parent = row
	return row
end

-- a row with a mark on the left and words on the right (the Hunter style's list rows)
function GuildUi.entry(body: Instance, order: number, edge: Color3?, markSize: number, markFn: (Frame) -> ()): (Frame, Frame)
	local row = HunterUi.row(body, order, edge)
	Kit.padding(10, 12, 10, 12).Parent = row
	local slot = new("Frame", { Name = "Mark", BackgroundTransparency = 1, Size = UDim2.fromOffset(markSize, markSize), Parent = row })
	markFn(slot)
	local words = new("Frame", {
		Name = "Words",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(markSize + 12, 0),
		Size = UDim2.new(1, -(markSize + 12), 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Parent = row,
	}, { Kit.list(4) })
	return row, words
end

function GuildUi.line(parent: Instance, text: string, font: any, size: number, color: Color3, order: number): TextLabel
	return Kit.text({ Name = "Line" .. order, Text = text, FontFace = font, TextSize = size, TextColor3 = color, LayoutOrder = order, Parent = parent })
end

-- the access line: ACCESS · how / NO ACCESS · what it'd take
function GuildUi.accessLine(parent: Instance, acc: any?, order: number)
	if not acc then
		return
	end
	local color = if acc.ok then GREEN else AMBER
	local head = if acc.ok then ("ACCESS · " .. string.upper(acc.label or "")) else ("NO ACCESS · " .. string.upper(acc.label or ""))
	Kit.text({ Name = "Access", Text = head, FontFace = F.display, TextSize = 11, TextColor3 = color, LayoutOrder = order, Parent = parent })
	if acc.how and acc.how ~= "" then
		Kit.text({ Name = "How", Text = acc.how, FontFace = F.ui, TextSize = 12, TextColor3 = if acc.ok then C.sub else color:Lerp(C.sub, 0.4), LayoutOrder = order + 1, Parent = parent })
	end
end

-- ── the Hunter app ─────────────────────────────────────────────────────────
local open: Frame? = nil
local refreshOpen: ((any) -> ())? = nil

function GuildUi.close()
	if open then
		open:Destroy()
		open = nil
		refreshOpen = nil
	end
end

function GuildUi.isOpen(): boolean
	return open ~= nil
end

function GuildUi.openAlerts(gui: Instance, call: (string, any?) -> any, opts: any?)
	GuildUi.close()
	opts = opts or {}
	local m = HunterUi.modal(gui, { name = "HunterApp", title = "HUNTER APP", color = C.accent, zIndex = 20, onClose = GuildUi.close })
	local frame, sub, body = m.frame, m.sub, m.body
	open = frame
	sub.Text = "Loading your alerts..."
	local view: any = opts.view
	local current: () -> () = function() end

	local function clear()
		for _, c in body:GetChildren() do
			if not (c:IsA("UIListLayout") or c:IsA("UIPadding")) then
				c:Destroy()
			end
		end
	end
	local function note(text: string, order: number?)
		Kit.text({ Name = "Note", Text = text, FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.sub, LayoutOrder = order or 1, Parent = body })
	end
	local function header()
		if not view then
			sub.Text = "Start a life to get Gate alerts."
			return
		end
		local bits = {}
		table.insert(bits, if (view.unread or 0) > 0 then string.format("<b>%d new</b>", view.unread) else "No new alerts")
		if view.guild then
			table.insert(bits, string.format('<font color="#%s">%s</font> · %s', rgb(view.guild.color, C.accent):ToHex(), view.guild.short, view.guild.rankName))
		else
			table.insert(bits, "no guild")
		end
		if view.rank then
			table.insert(bits, string.format('<font color="#%s"><b>%s-rank Hunter</b></font>', Theme.rankColor(view.rank):ToHex(), view.rank))
		elseif not view.licensed then
			table.insert(bits, "civilian alerts only")
		end
		sub.Text = table.concat(bits, " · ")
	end
	local function apply(res: any)
		if not res then
			return
		end
		if opts.apply then
			opts.apply(res)
		end
		if res.guilds then
			view = res.guilds
			header()
		end
	end
	local function showAlerts()
		clear()
		if not view or #view.alerts == 0 then
			note("No Gate alerts yet. They come when a Gate opens near you: your guild's, the Association roster's, a contract, an auction, a Red Gate warning.")
			return
		end
		for i, a in view.alerts do
			local tone = TONES[a.tone or "plain"] or TONES.plain
			local edge = if not a.read then C.accent elseif a.tone == "danger" then RED else nil
			local _, words = GuildUi.entry(body, i, edge, 38, function(slot)
				local kind = if a.gateKind == "red" or a.gateKind == "double" then a.gateKind else nil
				if a.rank then
					HunterUi.gateBadge(a.rank, kind, 38).Parent = slot
				else
					local b = HunterUi.gateBadge(1, nil, 38)
					b.Parent = slot
				end
			end)
			Kit.text({ Name = "Title", Text = (if not a.read then "NEW: " else "") .. (a.title or "ALERT"), FontFace = F.display, TextSize = 12, TextColor3 = tone, LayoutOrder = 1, Parent = words })
			Kit.text({ Name = "Text", Text = a.text or "", FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.text, LayoutOrder = 2, Parent = words })
			if a.access and a.kind ~= "red" and a.kind ~= "break" and a.kind ~= "lost" then
				GuildUi.accessLine(words, a.access, 3)
			end
			local buttons = GuildUi.buttonRow(words, 6)
			local function act(bring: boolean?)
				task.spawn(function()
					local res = call("gdAct", { id = a.id, bring = bring == true })
					if res then
						apply(res)
						if res.toast and opts.toast then
							opts.toast(res.toast)
						end
						-- the raid card is up: the app steps aside for it
						if res.life and res.life.pending then
							GuildUi.close()
							return
						end
						current()
					end
				end)
			end
			if a.done then
				GuildUi.pill(buttons, "Answered", C.faint, 1)
			elseif a.expired then
				GuildUi.pill(buttons, "Closed", C.faint, 1)
			elseif a.action == "raid" then
				GuildUi.button(buttons, "Go in", "danger", 1, function()
					act(false)
				end)
			elseif a.action == "go" then
				GuildUi.button(buttons, "Go to it", "primary", 1, function()
					act(false)
				end)
				GuildUi.button(buttons, "Take me there", "secondary", 2, function()
					act(true)
				end)
			elseif a.action == "bid" then
				GuildUi.button(buttons, "Auction board", "primary", 1, function()
					GuildUi.close()
					if GuildUi.openAuction then
						GuildUi.openAuction(if a.live then "live" else "city")
					end
				end)
			end
			-- a Gate you hold the licence to (or your guild's): ask the crew in on it
			local crew = hooked and hooked.ctx and hooked.ctx.state and hooked.ctx.state.crew
			local acc = a.access
			if crew and not a.done and not a.expired and acc and acc.ok and (acc.route == "licence" or acc.route == "guild" or acc.route == "contract") then
				GuildUi.button(buttons, "Ask my " .. Theme.word("crew", "crew"), "secondary", 5, function()
					task.spawn(function()
						local res = call("gdInvite", { alert = a.id })
						if res and res.toast and opts.toast then
							opts.toast(res.toast)
						end
					end)
				end)
			end
			if a.live then
				GuildUi.pill(buttons, "Live city", RED, 9)
			end
		end
	end
	local function showSettings()
		clear()
		if not view then
			return
		end
		note("Which Gate alerts reach you. Your own licences and " .. Theme.word("crew", "crew") .. " invites always do.", 0)
		for i, s in view.settings do
			local row = HunterUi.row(body, i, nil, 48)
			Kit.padding(0, 12, 0, 12).Parent = row
			new("TextLabel", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, -110, 1, 0),
				Text = s.name,
				TextXAlignment = Enum.TextXAlignment.Left,
				FontFace = F.uiMedium,
				TextSize = 14,
				TextColor3 = if s.on then C.text else C.faint,
				Parent = row,
			})
			local btn = Kit.button({
				name = "Toggle_" .. s.id,
				text = if s.on then "On" else "Off",
				style = if s.on then "primary" else "secondary",
				size = UDim2.fromOffset(90, 30),
				anchor = Vector2.new(1, 0.5),
				position = UDim2.new(1, 0, 0.5, 0),
				textSize = 12,
				onClick = function()
					task.spawn(function()
						local res = call("gdSet", { key = s.id, on = not s.on })
						if res then
							apply(res)
							showSettings()
						end
					end)
				end,
			})
			btn.Parent = row
		end
	end
	current = showAlerts
	m.tab("alerts", "ALERTS", function()
		current = showAlerts
		current()
	end)
	m.tab("settings", "SETTINGS", function()
		current = showSettings
		current()
	end)
	if GuildUi.openGuild then
		local b = m.tab("guild", "GUILD", function()
			GuildUi.close()
			GuildUi.openGuild()
		end)
		b.LayoutOrder = 8
	end
	if GuildUi.openAuction then
		local b = m.tab("auction", "AUCTION", function()
			GuildUi.close()
			GuildUi.openAuction("city")
		end)
		b.LayoutOrder = 9
	end
	m.setTab("alerts")
	refreshOpen = function(v: any)
		view = v
		header()
		current()
	end
	task.spawn(function()
		local res = if view then { guilds = view } else call("gdView")
		if not open then
			return
		end
		view = res and res.guilds
		header()
		current()
		-- read now that they're seen
		if view and (view.unread or 0) > 0 then
			local r2 = call("gdRead")
			if r2 and r2.guilds and opts.apply then
				opts.apply(r2)
			end
		end
	end)
end

-- ── on the life screen: ALERTS and GUILD beside PARTY ──────────────────────


function GuildUi.attach(o: any)
	hooked = o
	local hud = o.hud
	local ctx = o.ctx
	local acts = ctx and ctx.actions or {}
	local GuildSheet = nil
	local AuctionBoard = nil
	pcall(function()
		GuildSheet = require(script.Parent:WaitForChild("GuildSheet", 2) :: any)
	end)
	pcall(function()
		AuctionBoard = require(script.Parent:WaitForChild("AuctionBoard", 2) :: any)
	end)
	local function apply(res: any)
		if res and o.apply and (res.life or res.entries) then
			o.apply(res)
		end
	end
	function GuildUi.openGuild(tab: string?)
		if GuildSheet then
			GuildUi.close()
			GuildSheet.open(o.gui, o.call, { tab = tab, apply = apply, toast = o.toast, openAlerts = acts.openAlerts, openAuction = GuildUi.openAuction, crest = GuildUi.crest })
		end
	end
	function GuildUi.openAuction(tab: string?)
		if AuctionBoard then
			GuildUi.close()
			AuctionBoard.open(o.gui, o.call, { tab = tab, apply = apply, toast = o.toast })
		end
	end
	acts.openAlerts = function()
		if AuctionBoard then
			AuctionBoard.close()
		end
		if GuildSheet then
			GuildSheet.close()
		end
		GuildUi.openAlerts(o.gui, o.call, { apply = apply, toast = o.toast })
	end
	acts.openGuild = GuildUi.openGuild
	acts.openAuction = GuildUi.openAuction
	if not hud or not hud.yearStrip then
		return
	end
	local function pill(name: string, text: string, color: Color3, order: number, onClick: () -> ()): TextButton
		local p = new("TextButton", {
			Name = name,
			AutoButtonColor = true,
			BackgroundColor3 = Color3.fromRGB(14, 24, 52),
			Size = UDim2.new(0, 0, 1, 0),
			AutomaticSize = Enum.AutomaticSize.X,
			Text = text,
			RichText = true,
			FontFace = F.display,
			TextSize = 12,
			TextColor3 = color,
			LayoutOrder = order,
			Visible = false,
			Parent = hud.yearStrip,
		}, { Kit.corner(3), Kit.stroke(color, 1, 0.25), Kit.padding(0, 10, 0, 10) })
		p.Activated:Connect(onClick)
		return p
	end
	-- GUILD beside PARTY (where the strip has room: a phone's is full, and the Hunter app has a
	-- GUILD tab)
	local guildPill = pill("Guild", "GUILD", Color3.fromRGB(200, 232, 255), 5, function()
		GuildUi.openGuild()
	end)
	-- ALERTS at the top right, beside STORE (client/App's quick bar), on every screen of a life
	local alertsPill: TextButton? = nil
	local alertsSmall = false
	local ALERT_COLOR = Color3.fromRGB(255, 206, 110)
	local shown, count = false, 0
	local function paint()
		if alertsPill then
			alertsPill.Visible = shown
			alertsPill.Text = if alertsSmall then (if count > 0 then string.format('<font color="#FF6E6E">%d</font>', count) else "")
				elseif count > 0 then string.format('ALERTS <font color="#FF6E6E">%d</font>', count)
				else "ALERTS"
		end
	end
	task.spawn(function()
		-- (the app builds its quick bar a moment after this: look for it a few times)
		local pg = o.gui and o.gui.Parent
		local bar = nil
		for _ = 1, 40 do
			local quick = pg and pg:FindFirstChild("LifeSimQuickBar")
			bar = quick and quick:FindFirstChild("QuickBar")
			if bar then
				break
			end
			task.wait(0.25)
		end
		if not bar then
			return
		end
		-- (a phone's top bar is shared with the game's own buttons on the left: a smaller pill
		-- leaves them their corner)
		local small = false
		pcall(function()
			local w = (bar.Parent :: any).AbsoluteSize.X
			small = w > 1 and w < 700
		end)
		local b = new("TextButton", {
			Name = "QuickAlerts",
			AutoButtonColor = true,
			BackgroundColor3 = Color3.fromRGB(14, 12, 16),
			BackgroundTransparency = 0.1,
			BorderSizePixel = 0,
			Size = UDim2.new(0, 0, 1, 0),
			AutomaticSize = Enum.AutomaticSize.X,
			Text = "ALERTS",
			RichText = true,
			FontFace = F.display,
			TextSize = 14,
			TextColor3 = ALERT_COLOR,
			LayoutOrder = 0,
			Visible = false,
			Parent = bar,
		}, { Kit.corner(17), Kit.stroke(ALERT_COLOR, 1.5, 0.15), Kit.padding(0, 14, 0, 14) })
		if small then
			-- (on a phone: a bell and the count)
			Emblem.iconPill(b, "misc.bell", ALERT_COLOR)
			Tip.attach(b, "Gate alerts")
			alertsSmall = true
		end
		b.Activated:Connect(function()
			acts.openAlerts()
		end)
		alertsPill = b
		paint()
	end)
	local function roomy(): boolean
		return hud.yearStrip.AbsoluteSize.X >= 560
	end
	local lastShow = false
	hud.yearStrip:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		guildPill.Visible = lastShow and roomy()
	end)
	local GuildInvite = nil
	pcall(function()
		GuildInvite = require(script.Parent:WaitForChild("GuildInvite", 2) :: any)
	end)
	local lettered: string? = nil
	local baseSetLife = hud.setLife
	hud.setLife = function(self: any, life: any)
		baseSetLife(self, life)
		-- a guild's letter: the card it comes with is answered from the letter
		local pend = life and life.pending
		local pid = pend and pend.id
		if GuildInvite and (pid == "gd_recruit" or pid == "gd_poach") then
			local key = tostring(pid) .. ":" .. tostring(life.year) .. ":" .. tostring(life.age)
			if lettered ~= key then
				lettered = key
				task.spawn(function()
					GuildInvite.show(o.gui and o.gui.Parent or o.gui, o.call, { pending = pend, answer = acts.answerCard, apply = apply, toast = o.toast, crest = GuildUi.crest })
				end)
			end
		elseif GuildInvite and lettered and not pid then
			lettered = nil
			GuildInvite.close()
		end
		local hw = life and life.hw
		local show = hw ~= nil and life.alive == true and (life.age or 0) >= 13 and not hw.beforeGates and not hw.rewritten
		shown = show
		count = if show then (hw.alerts or 0) else 0
		paint()
		lastShow = show and (life.age or 0) >= 16
		guildPill.Visible = lastShow and roomy()
		if show then
			guildPill.Text = if hw.guild then string.upper(hw.guild) else "GUILDS"
		end
	end
end

-- what the server pushes: a Gate alert (a toast that opens the app), the auction board, a view
function GuildUi.onPush(payload: any)
	if type(payload) ~= "table" or not hooked then
		return
	end
	if payload.guilds and refreshOpen then
		refreshOpen(payload.guilds)
	end
	if payload.gateAuction then
		GuildUi.openAuction("live")
	end
	local a = payload.gateAlert
	if type(a) == "table" and hooked.toast then
		hooked.toast(tostring(a.title or "GATE ALERT") .. ": " .. tostring(a.text or ""))
		-- a banner with the way in, under the toasts
		local gui = hooked.gui
		if gui then
			local old = gui:FindFirstChild("GateAlertBanner")
			if old then
				old:Destroy()
			end
			local tone = TONES[a.tone or "plain"] or TONES.plain
			local banner = new("TextButton", {
				Name = "GateAlertBanner",
				AutoButtonColor = true,
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, 64),
				Size = UDim2.new(0.9, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundColor3 = C.panel,
				Text = "",
				ZIndex = 40,
				Parent = gui,
			}, {
				new("UISizeConstraint", { MaxSize = Vector2.new(520, 200) }),
				Kit.corner(10),
				Kit.stroke(tone, 1.5, 0.2),
				Kit.padding(10, 14, 10, 14),
				Kit.list(2),
			})
			Kit.text({ Text = tostring(a.title or "GATE ALERT"), FontFace = F.display, TextSize = 13, TextColor3 = tone, LayoutOrder = 1, ZIndex = 41, Parent = banner })
			Kit.text({ Text = tostring(a.text or ""), FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.text, LayoutOrder = 2, ZIndex = 41, Parent = banner })
			Kit.text({ Text = "TAP FOR THE HUNTER APP", FontFace = F.display, TextSize = 11, TextColor3 = C.sub, LayoutOrder = 3, ZIndex = 41, Parent = banner })
			banner.Activated:Connect(function()
				banner:Destroy()
				local acts = hooked.ctx and hooked.ctx.actions
				if acts and acts.openAlerts then
					acts.openAlerts()
				end
			end)
			task.delay(7, function()
				if banner.Parent then
					Kit.tween(banner, 0.3, { BackgroundTransparency = 1 })
					task.wait(0.3)
					banner:Destroy()
				end
			end)
		end
	end
end

return GuildUi
