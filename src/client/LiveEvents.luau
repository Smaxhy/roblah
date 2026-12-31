--[[
	THE EVENTS HUD (BitLeveling, client): what a Hunter walking the city sees of its live events
	(server/HunterLive/Events.luau and WorldBoss.luau). client/HunterLive.luau hands it every
	message on Remotes.HunterLive (one line); it takes the ones that are its own:

		{ liveEvents = { view } }     every second while something is running (none: clears)
		{ liveEventEnd = { id, kind, title, outcome, text, reward? } }
		{ liveFx = { kind = "crystalFall" | "roar", at, points?, radius? } }

	For each event running, a card on the right of the screen:
		the event's name (and what kind it is), a timer, the line under it, the objective,
		its progress (the waves, the Gates sealed), the people waiting to be led out, the boss's
		Health and phase, the top damage list (a world boss), the Association's bounty, and
		YOUR PART: your place, your points, your damage, who you led out, what you sealed
	and over its place in the city, a BEAM of light up into the sky with its name and how far it
	is (one over each of a Gate storm's open Gates; a green one over the nearest shelter while
	you're leading someone there), so it can be found from anywhere in a big city. A new event
	puts an alert at the top (UI/Alerts) when one starts; one that's over shows what you earned.

		LiveEvents.init(opts?)   opts: gui (the ScreenGui's parent), world (the markers'),
		                         character() -> Model?, me (UserId); left out: the local player's
		LiveEvents.on(message)
	The cutscenes (the "cine" fx: gateOpen, worldBoss, eventStart) are the cinematics' to play.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Theme = require(script.Parent:WaitForChild("UI"):WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("UI"):WaitForChild("Kit")) :: any
local Notices = require(script.Parent:WaitForChild("Notices")) :: any
local Format = require(script.Parent:WaitForChild("UI"):WaitForChild("Format"))
local C, F = Theme.colors, Theme.fonts

local LiveEvents = {}

-- how each kind is named and coloured
LiveEvents.KINDS = {
	["break"] = { word = "DUNGEON BREAK", color = Color3.fromRGB(255, 120, 70) },
	worldBoss = { word = "WORLD BOSS", color = Color3.fromRGB(255, 64, 76) },
	gateStorm = { word = "GATE STORM", color = Color3.fromRGB(90, 160, 255) },
	crystalRain = { word = "MANA SURGE", color = Color3.fromRGB(120, 200, 255) },
	redAlarm = { word = "RED GATE ALARM", color = Color3.fromRGB(255, 40, 40) },
	patrol = { word = "HUNTER'S PATROL", color = Color3.fromRGB(237, 196, 114) },
	-- (Hunter work: server/HunterLive/Hunts and Arcs)
	bigHunt = { word = "BIG HUNT", color = Color3.fromRGB(255, 120, 96) },
	saltwind = { word = "ISLAND ARC", color = Color3.fromRGB(129, 233, 225) },
	jeju = { word = "ISLAND ARC", color = Color3.fromRGB(255, 170, 96) },
	kettlehorn = { word = "ISLAND ARC", color = Color3.fromRGB(255, 138, 70) },
	invasion = { word = "INVASION", color = Color3.fromRGB(196, 150, 255) },
	isleday = { word = "QUIET DAY", color = Color3.fromRGB(150, 206, 255) }, -- (server/HunterLive/IslandDay)
	shattered = { word = "SHATTERED SKY", color = Color3.fromRGB(96, 170, 255) }, -- (server/HunterLive/Sky)
}
-- (yours alone, with no crowd to join: their card says what to do now, once)
local OWN = { isleday = true, shattered = true }
-- HOW TO JOIN, in one line a new player understands (nobody signs up: turning up is joining)
LiveEvents.JOIN = {
	["break"] = "Go there and beat the monsters in the street.",
	worldBoss = "Go there and hit the boss.",
	gateStorm = "Go there and step into any open Gate.",
	crystalRain = "Go there and pick the crystals up.",
	redAlarm = "Go there and lead people to the green light.",
	patrol = "Go there and walk the route.",
	bigHunt = "Go there and hunt with the others.",
	invasion = "Go there and hold the line.",
	isleday = "Race at the two boards by the harbor, or go and find all ten places.",
}
local WAYS = { "E", "SE", "S", "SW", "W", "NW", "N", "NE" }
-- "620 m NE" from here to there; nil when you stand in it
local function wayTo(here: Vector3, at: Vector3): string?
	local dx, dz = at.X - here.X, at.Z - here.Z
	local d = math.sqrt(dx * dx + dz * dz)
	if d < 90 then
		return nil
	end
	return string.format("%d m %s", math.floor(d / 10 + 0.5) * 10, WAYS[(math.floor((math.atan2(dz, dx) / (math.pi * 2)) * 8 + 0.5) % 8) + 1])
end
local SHELTER = Color3.fromRGB(104, 222, 150)
local WHITE = Color3.new(1, 1, 1)

local function make(className: string, props: any, parent: Instance?): any
	local inst = Instance.new(className)
	for k, v in props do
		(inst :: any)[k] = v
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end
local function v3(t: any): Vector3?
	if type(t) == "table" and type(t[1]) == "number" and type(t[2]) == "number" and type(t[3]) == "number" then
		return Vector3.new(t[1], t[2], t[3])
	end
	return nil
end
-- 18200 -> "18,200"
local function commas(n: number): string
	local s = tostring(math.floor(math.abs(n) + 0.5))
	local out = s
	while true do
		local k
		out, k = string.gsub(out, "^(%d+)(%d%d%d)", "%1,%2")
		if k == 0 then
			break
		end
	end
	return (if n < 0 then "-" else "") .. out
end
LiveEvents.commas = commas
local function clock(seconds: number): string
	local s = math.max(0, math.floor(seconds + 0.5))
	return string.format("%d:%02d", math.floor(s / 60), s % 60)
end
LiveEvents.clock = clock

local st: any = nil

local function label(props: any, parent: Instance): TextLabel
	props.BackgroundTransparency = 1
	props.TextColor3 = props.TextColor3 or C.text
	props.FontFace = props.FontFace or F.ui
	props.TextSize = props.TextSize or 13
	props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
	props.TextWrapped = if props.TextWrapped == nil then true else props.TextWrapped
	props.AutomaticSize = props.AutomaticSize or Enum.AutomaticSize.Y
	props.Size = props.Size or UDim2.new(1, 0, 0, 0)
	return make("TextLabel", props, parent)
end

function LiveEvents.init(opts: any?)
	opts = opts or {}
	local lp = Players.LocalPlayer
	local gui = opts.gui or (lp and lp:WaitForChild("PlayerGui"))
	local world = opts.world or Workspace
	-- (one line at the top right, client/HudSlots; the card opens under it, smaller on a phone)
	local screenSize = opts.screen
	if typeof(screenSize) ~= "Vector2" then
		local cam = Workspace.CurrentCamera
		screenSize = if cam then cam.ViewportSize else Vector2.new(1280, 720)
	end
	local compact = screenSize.X < 700
	st = {
		me = opts.me or (lp and lp.UserId) or 0,
		character = opts.character or function(): Model?
			return lp and lp.Character
		end,
		cards = {}, -- [id] = { frame, parts..., view, got }
		markers = {}, -- [key] = { parts, at, label }
		seen = {}, -- event ids a banner was shown for
		fx = {}, -- { part, untilT }
		compact = compact,
		-- (a phone: clear of the Gate tracker on the right)
		width = if compact then math.floor(184 * math.clamp(screenSize.X / 390, 0.78, 1)) else 268,
		open = false, -- (its card, under the line: a press opens and shuts it)
	}
	local screen = make("ScreenGui", { Name = "LiveEvents", ResetOnSpawn = false, IgnoreGuiInset = false, DisplayOrder = 6, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, gui)
	st.screen = screen
	local panel = make("Frame", {
		Name = "Panel",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 236),
		Size = UDim2.fromOffset(st.width, 0),
		AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
	}, screen)
	make("UIListLayout", { Padding = UDim.new(0, if compact then 6 else 8), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Right }, panel)
	st.panel = panel
	st.line = Kit.cityLine({ parent = panel, name = "Line", order = -10, onClick = function()
		LiveEvents.toggle()
	end })
	st.line.frame.Size = UDim2.new(0, st.width, 0, Kit.LINE_H)
	st.line.frame.Visible = false
	local markers = make("Folder", { Name = "LiveEventMarkers" }, world)
	st.world = markers
	-- every frame: the timers count down, the distances change, what is over goes
	st.conn = RunService.RenderStepped:Connect(function()
		LiveEvents.frame()
	end)
	return st
end

-- ── a marker: a beam into the sky over a place, with a name and how far it is ──
local function marker(key: string, id: number, at: Vector3, color: Color3, text: string)
	local mk = st.markers[key]
	if mk and (mk.at - at).Magnitude < 0.5 and mk.text == text then
		mk.alive = true
		return
	end
	if mk then
		for _, p in mk.parts do
			p:Destroy()
		end
	end
	local beam = make("Part", {
		Name = "EventBeam", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
		Material = Enum.Material.Neon, Color = color, Transparency = 0.55, Size = Vector3.new(2.5, 700, 2.5),
		CFrame = CFrame.new(at + Vector3.new(0, 350, 0)),
	}, st.world)
	do (require(script.Parent:WaitForChild("FxShipped")) :: any).dress(beam) end -- (a pillar of light, soft at both ends)
	beam:SetAttribute("EventMarker", id)
	local pin = make("Part", {
		Name = "EventPin", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
		Transparency = 1, Size = Vector3.new(1, 1, 1), CFrame = CFrame.new(at + Vector3.new(0, 26, 0)),
	}, st.world)
	pin:SetAttribute("EventMarker", id)
	local bb = make("BillboardGui", { Name = "Tag", AlwaysOnTop = false, MaxDistance = 165, Size = UDim2.fromOffset(220, 46), LightInfluence = 0, Adornee = pin }, pin)
	local name = label({ Name = "Name", Text = text, FontFace = F.display, TextSize = 17, TextColor3 = color, TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.4 }, bb)
	local far = label({ Name = "Far", Text = "", FontFace = F.uiBold, TextSize = 13, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.4, Position = UDim2.fromOffset(0, 20) }, bb)
	local _ = name
	st.markers[key] = { parts = { beam, pin }, at = at, text = text, far = far, id = id, alive = true }
end

-- ── one event's card ──
local function card(v: any): any
	local c = st.cards[v.id]
	if c then
		return c
	end
	local K = LiveEvents.KINDS[v.kind] or { word = "EVENT", color = C.accent }
	local f = make("Frame", { Name = "Event" .. tostring(v.id), Size = UDim2.fromOffset(st.width, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = C.panel, BackgroundTransparency = 0.1, LayoutOrder = v.id }, st.panel)
	make("UICorner", { CornerRadius = Theme.round(10) }, f)
	make("UIStroke", { Color = C.strokeHi, Thickness = 1, Transparency = 0.8 }, f)
	make("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }, f)
	make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, f)
	local head = make("Frame", { Name = "Head", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 34), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1 }, f)
	local tag = label({ Name = "Kind", Text = K.word, FontFace = F.display, TextSize = 13, TextColor3 = K.color, AutomaticSize = Enum.AutomaticSize.None, Size = UDim2.new(1, -60, 0, 14) }, head)
	-- (a long name wraps to a second line rather than shrinking out of reach or being cut off)
	local title = label({ Name = "Title", Text = "", FontFace = F.title, TextSize = if st.compact then 14 else 17, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, -60, 0, 20), Position = UDim2.fromOffset(0, 14), TextWrapped = true }, head)
	local timer = label({ Name = "Timer", Text = "", FontFace = F.mono, TextSize = 17, TextColor3 = C.accentHi, TextXAlignment = Enum.TextXAlignment.Right, AutomaticSize = Enum.AutomaticSize.None, Size = UDim2.new(0, 60, 0, 34), Position = UDim2.new(1, -60, 0, 0) }, head)
	local _ = tag
	-- (the way there and what to do: the first thing under the name, until you have a part in it)
	local join = make("Frame", { Name = "Join", BackgroundColor3 = K.color, BackgroundTransparency = 0.82, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2 }, f)
	make("UICorner", { CornerRadius = Theme.round(5) }, join)
	make("UIPadding", { PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, join)
	make("UIListLayout", { Padding = UDim.new(0, 1), SortOrder = Enum.SortOrder.LayoutOrder }, join)
	local far = label({ Name = "Far", Text = "", FontFace = F.uiBold, TextSize = if st.compact then 13 else 14, LayoutOrder = 1 }, join)
	label({ Name = "How", Text = LiveEvents.JOIN[v.kind] or "Go there and help. Turning up is joining.", TextSize = if st.compact then 12 else 13, LayoutOrder = 2 }, join)
	local sub = label({ Name = "Sub", Text = "", TextSize = 13, TextColor3 = C.sub, LayoutOrder = 2 }, f)
	local objective = label({ Name = "Objective", Text = "", FontFace = F.uiBold, TextSize = 13, LayoutOrder = 3 }, f)
	local progress = label({ Name = "Progress", Text = "", TextSize = 12, TextColor3 = C.accentHi, LayoutOrder = 4, Visible = false }, f)
	-- (an island arc: its tasks, the nearest first; what each one changes at the end)
	local tasks = label({ Name = "Tasks", Text = "", TextSize = 12, TextColor3 = C.text, LayoutOrder = 5, Visible = false, RichText = true }, f)
	local evac = label({ Name = "Evacuation", Text = "", TextSize = 12, TextColor3 = SHELTER, LayoutOrder = 5, Visible = false }, f)
	-- the boss
	local bossBox = make("Frame", { Name = "Boss", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 34), LayoutOrder = 6, Visible = false }, f)
	local bossName = label({ Name = "BossName", Text = "", FontFace = F.display, TextSize = 13, AutomaticSize = Enum.AutomaticSize.None, Size = UDim2.new(1, 0, 0, 14) }, bossBox)
	local track = make("Frame", { Name = "Track", BackgroundColor3 = C.panelLo, Size = UDim2.new(1, 0, 0, 8), Position = UDim2.fromOffset(0, 16), BorderSizePixel = 0 }, bossBox)
	local fill = make("Frame", { Name = "Fill", BackgroundColor3 = K.color, Size = UDim2.fromScale(1, 1), BorderSizePixel = 0 }, track)
	local bossHp = label({ Name = "BossHealth", Text = "", FontFace = F.mono, TextSize = 12, TextColor3 = C.sub, AutomaticSize = Enum.AutomaticSize.None, Size = UDim2.new(1, 0, 0, 10), Position = UDim2.fromOffset(0, 25) }, bossBox)
	-- the top damage
	local top = make("Frame", { Name = "TopDamage", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 7, Visible = false }, f)
	make("UIPadding", { PaddingTop = UDim.new(0, 4) }, top)
	make("UIListLayout", { Padding = UDim.new(0, 1), SortOrder = Enum.SortOrder.LayoutOrder }, top)
	label({ Name = "Header", Text = "Most damage", FontFace = F.display, TextSize = 12, TextColor3 = C.faint, LayoutOrder = 0 }, top)
	local rows = {}
	for i = 1, (if st.compact then 3 else 5) do
		local row = make("Frame", { Name = "Row" .. i, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 15), LayoutOrder = i, Visible = false }, top)
		local who = label({ Name = "Who", Text = "", TextSize = 12, AutomaticSize = Enum.AutomaticSize.None, Size = UDim2.new(1, -80, 1, 0), TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd }, row)
		local dealt = label({ Name = "Dealt", Text = "", FontFace = F.mono, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Right, AutomaticSize = Enum.AutomaticSize.None, Size = UDim2.new(0, 80, 1, 0), Position = UDim2.new(1, -80, 0, 0) }, row)
		rows[i] = { frame = row, who = who, dealt = dealt }
	end
	local bounty = label({ Name = "Bounty", Text = "", TextSize = 12, TextColor3 = C.money, LayoutOrder = 8, Visible = false }, f)
	local mine = label({ Name = "Mine", Text = "", FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.accentHi, LayoutOrder = 9 }, f)
	c = { frame = f, title = title, timer = timer, sub = sub, objective = objective, progress = progress, tasks = tasks, evac = evac, bossBox = bossBox, bossName = bossName, fill = fill, bossHp = bossHp, top = top, rows = rows, bounty = bounty, mine = mine, far = far, join = join, color = K.color }
	st.cards[v.id] = c
	return c
end

local function paint(c: any, v: any)
	c.view = v
	c.got = os.clock()
	local K = LiveEvents.KINDS[v.kind]
	local plainTitle = K ~= nil and string.upper(tostring(v.title or "")) == K.word
	c.title.Text = if plainTitle and v.sub then tostring(v.sub) else tostring(v.title or "")
	c.sub.Text = if plainTitle then "" else tostring(v.sub or "")
	c.sub.Visible = c.sub.Text ~= ""
	c.objective.Text = tostring(v.objective or "")
	c.timer.Text = if type(v.left) == "number" then clock(v.left) else ""
	local p = v.progress
	c.progress.Visible = type(p) == "table"
	if type(p) == "table" then
		c.progress.Text = string.format("%s %d of %d", tostring(p.label or "Progress"), tonumber(p.have) or 0, tonumber(p.need) or 0)
	end
	local goals = v.goals
	c.tasks.Visible = type(goals) == "table" and #goals > 0
	if c.tasks.Visible then
		local lines, done, left = {}, 0, if st.compact then 2 else 4
		for _, g in goals do
			if g.done then
				done += 1
			elseif left > 0 then
				left -= 1
				table.insert(lines, string.format("%s <b>%s</b>%s%s", if g.busy then "▶" else "○", tostring(g.name), if tonumber(g.far) then string.format("  %dm", tonumber(g.far) :: number) else "", if (tonumber(g.need) or 1) > 1 then string.format("  %d/%d", tonumber(g.have) or 0, tonumber(g.need) or 1) else ""))
				if #lines == 1 and not st.compact and (g.task or "") ~= "" then
					table.insert(lines, "    " .. tostring(g.task))
				end
			end
		end
		if type(v.camp) == "table" and (v.camp.lost or (tonumber(v.camp.hp) or 100) < 100) then
			table.insert(lines, 1, if v.camp.lost then "<b>The camp has fallen</b>" else string.format("Camp under attack: %d%%", v.camp.hp))
		end
		c.tasks.Text = table.concat(lines, "\n")
	end
	if type(v.ash) == "table" then
		c.objective.Text = if v.ash.state == "fall" then (if v.ash.safe then string.format("Ashfall: stay in shelter (%d s)", v.ash.left or 0) else "Ashfall: get under cover!") else string.format("Ash in %d s: find a roof, a cave or a waking grandfather", v.ash.left or 0)
	end
	local e = v.evac
	c.evac.Visible = type(e) == "table"
	if type(e) == "table" then
		c.evac.Text = string.format("Civilians safe: %d · waiting to be led out: %d", tonumber(e.safe) or 0, tonumber(e.waiting) or 0)
	end
	local b = v.boss
	c.bossBox.Visible = type(b) == "table"
	-- (a phone's card is over the fight's buttons soon: the bar says how much is left)
	c.bossHp.Visible = not st.compact
	c.bossBox.Size = UDim2.new(1, 0, 0, if st.compact then 24 else 34)
	if type(b) == "table" then
		local hp, max = tonumber(b.hp) or 0, math.max(1, tonumber(b.maxHp) or 1)
		c.bossName.Text = string.upper(tostring(b.name or "")) .. (if (tonumber(b.phases) or 1) > 1 then string.format("  ·  PHASE %d/%d", tonumber(b.phase) or 1, tonumber(b.phases) or 1) else "") .. (if b.rising then "  ·  RISING" else "")
		c.fill.Size = UDim2.fromScale(math.clamp(hp / max, 0, 1), 1)
		c.bossHp.Text = string.format("%s / %s (%d%%)", commas(hp), commas(max), math.floor(hp / max * 100 + 0.5))
	end
	local top = v.top
	c.top.Visible = type(top) == "table" and #top > 0
	for i, row in c.rows do
		local t = type(top) == "table" and top[i]
		row.frame.Visible = t ~= nil and t ~= false
		if t then
			row.who.Text = string.format("%d. %s", i, tostring(t.name or "?"))
			row.who.TextColor3 = if t.me then C.accentHi else C.text
			row.dealt.Text = commas(tonumber(t.dealt) or 0)
		end
	end
	c.bounty.Visible = type(v.bounty) == "number"
	if type(v.bounty) == "number" then
		c.bounty.Text = string.format("Association bounty: about %s for a fair share", Format.money(v.bounty))
	end
	local m = type(v.mine) == "table" and v.mine or {}
	local bits = {}
	if m.place and m.of then
		table.insert(bits, string.format("#%d of %d", m.place, m.of))
	end
	if (tonumber(m.points) or 0) > 0 then
		table.insert(bits, string.format("%.1f pts", tonumber(m.points) or 0))
	end
	if (tonumber(m.dealt) or 0) > 0 then
		table.insert(bits, commas(tonumber(m.dealt) or 0) .. " dmg")
	end
	if (tonumber(m.escorted) or 0) > 0 then
		table.insert(bits, tostring(m.escorted) .. " led out")
	end
	if (tonumber(m.sealed) or 0) > 0 then
		table.insert(bits, tostring(m.sealed) .. " sealed")
	end
	if (tonumber(m.crystals) or 0) > 0 then
		table.insert(bits, tostring(m.crystals) .. " crystals")
	end
	c.part = #bits > 0
	c.mine.Text = "Your part: " .. table.concat(bits, " · ")
	c.mine.Visible = c.part
	c.join.Visible = not c.part
	-- (in a fight with an island's boss, and anywhere in the Shattered Sky, "race at the two boards" or "go there and
	-- help" is wrong: what counts is what to do this second)
	local now = if OWN[v.kind] and v.how == nil and (type(b) == "table" or not LiveEvents.JOIN[v.kind]) then v.objective else nil
	local how = c.join:FindFirstChild("How")
	if how then
		how.Text = tostring(v.how or now or LiveEvents.JOIN[v.kind] or "Go there and help. Turning up is joining.")
		how.Visible = not c.part
		c.objective.Visible = c.part or how.Text ~= c.objective.Text -- (never the same line twice)
		c.sub.Visible = c.sub.Visible and c.sub.Text ~= c.objective.Text
	end
end

-- when something starts it goes on the News page (client/Notices). What is worth a card the server
-- sends as a notice of its own, to the Hunters it fits (server/HunterLive/CityVoice).
local TONE = { worldBoss = "danger", ["break"] = "danger", redAlarm = "danger", saltwind = "warning", jeju = "warning", kettlehorn = "warning" }
local function bannerFor(v: any)
	if st.seen[v.id] then
		return
	end
	local ch = st.character()
	if not (ch ~= nil and ch:GetAttribute("HunterLive") == true) then
		return -- (only out in the city: in a life, the city's events wait)
	end
	st.seen[v.id] = true
	local K = LiveEvents.KINDS[v.kind] or { word = "EVENT", color = C.accent }
	local plainTitle = string.upper(tostring(v.title or "")) == K.word
	local line = if plainTitle and v.sub then tostring(v.sub) else tostring(v.title or "") .. (if v.sub then ": " .. tostring(v.sub) else "")
	Notices.send({
		level = if type(v.level) == "string" then v.level else "news",
		tone = TONE[v.kind] or "info", title = K.word, text = line, icon = "act.gate", color = K.color, key = "live:" .. tostring(v.id),
	})
end

local function setEvents(list: { any })
	local live, marks = {}, {}
	for _, v in list do
		-- (the Monarch Invasion has the whole top of the screen to itself: client/Invasion)
		if type(v) == "table" and type(v.id) == "number" and v.kind ~= "monarch" then
			live[v.id] = true
			bannerFor(v)
			local c = card(v)
			paint(c, v)
			local K = LiveEvents.KINDS[v.kind] or { color = C.accent, word = "EVENT" }
			-- the beams: one over a storm's every open Gate, else one over the event
			if type(v.marks) == "table" and #v.marks > 0 then
				for i, at in v.marks do
					local p = v3(at)
					if p then
						local key = v.id .. ":" .. i
						marks[key] = true
						marker(key, v.id, p, K.color, tostring((type(v.markNames) == "table" and v.markNames[i]) or v.title or K.word))
					end
				end
			else
				local p = v3(v.at)
				if p then
					local key = tostring(v.id)
					marks[key] = true
					marker(key, v.id, p, K.color, tostring(v.title or K.word))
				end
			end
			-- (leading someone out: the nearest shelter, in green)
			local sh = type(v.mine) == "table" and v3(v.mine.shelter)
			if sh then
				local key = v.id .. ":shelter"
				marks[key] = true
				marker(key, v.id, sh, SHELTER, "SHELTER")
			end
		end
	end
	for id, c in st.cards do
		if not live[id] then
			c.frame:Destroy()
			st.cards[id] = nil
			Notices.finish("live:" .. tostring(id))
		end
	end
	-- (a phone: the column on the left has to stay clear of the touch controls, so the first
	-- event shows in full and any after it just its name, its time, what to do and how far)
	LiveEvents.oneCard(nil)
	if st.compact then
		local first = st.focus or math.huge
		for id, c in st.cards do
			c.sub.Visible = false
			c.mine.Visible = id == first and c.part == true
			-- (how to join says what to do: the task takes its place once you have a part)
			c.objective.Visible = c.objective.Visible and not (id == first and not c.part and not (c.view and c.view.ash))
			if id ~= first then
				for _, part in { c.progress, c.evac, c.bossBox, c.top, c.bounty } do
					part.Visible = false
				end
			end
		end
	end
	for key, mk in st.markers do
		if not marks[key] then
			for _, p in mk.parts do
				p:Destroy()
			end
			st.markers[key] = nil
		end
	end
end

-- a slim card at the head of the column (client/ArcCalendar: the boats' countdown); nil takes it away
function LiveEvents.countdown(text: string?, color: Color3?)
	if not st then
		if not text then
			return
		end
		LiveEvents.init()
	end
	local f = st.note
	if not text then
		if f then
			f:Destroy()
			st.note = nil
		end
		return
	end
	if not f then
		f = make("Frame", { Name = "Countdown", Size = UDim2.fromOffset(st.width, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = C.panel, BackgroundTransparency = 0.1, LayoutOrder = -5 }, st.panel)
		make("UIStroke", { Name = "Edge", Thickness = 1.5, Transparency = 0.2 }, f)
		make("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }, f)
		make("UIListLayout", { Padding = UDim.new(0, 1), SortOrder = Enum.SortOrder.LayoutOrder }, f)
		label({ Name = "Name", FontFace = F.display, TextSize = 14, LayoutOrder = 1 }, f)
		label({ Name = "Line", FontFace = F.uiBold, TextSize = 13, LayoutOrder = 2 }, f)
		st.note = f
	end
	local a, b = string.match(text, "^([^\n]*)\n?(.*)$")
	f.Name = "Countdown"
	f:FindFirstChild("Name").Text = a or text
	f:FindFirstChild("Name").TextColor3 = color or C.accentHi
	f:FindFirstChild("Line").Text = b or ""
	f:FindFirstChild("Edge").Color = color or C.accent
end

-- an event is over: its card and marker go, and what you earned shows for a while
local function ended(e: any)
	local id = e.id
	local c = id and st.cards[id]
	if c then
		c.frame:Destroy()
		st.cards[id] = nil
	end
	for key, mk in st.markers do
		if mk.id == id then
			for _, p in mk.parts do
				p:Destroy()
			end
			st.markers[key] = nil
		end
	end
	local K = LiveEvents.KINDS[e.kind] or { word = "EVENT", color = C.accent }
	Notices.finish("live:" .. tostring(id))
	if e.kind == "monarch" then
		return -- (its own plate says it all: client/Invasion/Plate)
	end
	-- what it brought you, on the one queue; one you had no part in is only news
	local r = e.reward
	if type(r) == "table" then
		local line = string.format("+%s XP  ·  +%s  ·  +%s shards", commas(tonumber(r.xp) or 0), Format.money(tonumber(r.money) or 0), commas(tonumber(r.shards) or 0))
		if r.place and r.of then
			line ..= string.format("  ·  your part: #%d of %d", r.place, r.of)
		end
		Notices.send({ level = "important", tone = "good", key = "over:" .. tostring(id), title = string.format("%s %s", tostring(e.title or K.word), if e.outcome == "won" then "DONE" else "OVER"), text = line, icon = "misc.check", color = if e.outcome == "won" then nil else K.color })
	else
		Notices.send({ level = if c and c.part then "say" else "news", key = "over:" .. tostring(id), title = tostring(e.title or K.word), text = tostring(e.text or "It's over.") })
	end
end

-- a moment of something seen in the world (the client's own parts; they go by themselves)
local function fleeting(part: BasePart, life: number)
	table.insert(st.fx, { part = part, untilT = os.clock() + life })
end
local function crystalFall(d: any)
	for _, t in (type(d.points) == "table" and d.points) or {} do
		local p = v3(t)
		if p then
			local streak = make("Part", {
				Name = "CrystalFall", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
				Material = Enum.Material.Neon, Color = Color3.fromRGB(130, 200, 255), Transparency = 0.2,
				Size = Vector3.new(0.4, 60, 0.4), CFrame = CFrame.new(p + Vector3.new(0, 32, 0)),
			}, st.world)
			do (require(script.Parent:WaitForChild("FxShipped")) :: any).dress(streak) end
			pcall(function()
				TweenService:Create(streak, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1, Size = Vector3.new(0.15, 4, 0.15), CFrame = CFrame.new(p + Vector3.new(0, 2, 0)) }):Play()
			end)
			fleeting(streak, 0.8)
		end
	end
end
local function roarRing(d: any)
	local p = v3(d.at)
	if not p then
		return
	end
	local r = tonumber(d.radius) or 40
	local ring = make("Part", {
		Name = "Roar", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
		Material = Enum.Material.Neon, Color = Color3.fromRGB(255, 210, 170), Transparency = 0.35, Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.4, 6, 6), CFrame = CFrame.new(Vector3.new(p.X, 1, p.Z)) * CFrame.Angles(0, 0, math.rad(90)),
	}, st.world)
	do (require(script.Parent:WaitForChild("FxShipped")) :: any).dress(ring) end
	pcall(function()
		TweenService:Create(ring, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.4, r * 2, r * 2), Transparency = 1 }):Play()
	end)
	fleeting(ring, 1)
end

function LiveEvents.on(d: any)
	if type(d) ~= "table" or (d.liveEvents == nil and d.liveEventEnd == nil and d.liveFx == nil) then
		return
	end
	if not st then
		LiveEvents.init()
	end
	if type(d.liveEvents) == "table" then
		setEvents(d.liveEvents)
	end
	if type(d.liveEventEnd) == "table" then
		ended(d.liveEventEnd)
	end
	if type(d.liveFx) == "table" then
		if d.liveFx.kind == "crystalFall" then
			crystalFall(d.liveFx)
		elseif d.liveFx.kind == "roar" then
			roarRing(d.liveFx)
		end
	end
end

-- ONE CARD AT A TIME. However many events run, one card shows (the one you picked, else the
-- nearest, else the oldest), as ONE LINE at the top right: a press opens its card under it, with a
-- small "+2 more" that shows the next. So a busy city never fills the screen.
function LiveEvents.oneCard(here: Vector3?)
	if not st then
		return
	end
	local ids = {}
	for id in st.cards do
		table.insert(ids, id)
	end
	table.sort(ids)
	local focus = st.focus
	if focus == nil or not st.cards[focus] then
		focus = nil
		local bd = math.huge
		for _, id in ids do
			local v = st.cards[id].view
			local at = v and v3(v.at)
			local d = if here and at then (at - here).Magnitude else 1e6 + id
			if d < bd then
				focus, bd = id, d
			end
		end
		st.focus = focus
	end
	for _, id in ids do
		st.cards[id].frame.Visible = id == focus and st.open
	end
	local more = #ids - 1
	-- the line: what it is, where, how long
	local c = focus and st.cards[focus]
	st.line.frame.Visible = c ~= nil and (st.note == nil or st.open)
	if st.note then
		st.note.Visible = not st.open
	end
	if c then
		local v = c.view or {}
		-- (an event that knows what is next for you says so in its line, and the way there: line, lineAt)
		local at = v3(v.lineAt) or v3(v.at)
		local way = if here and at then wayTo(here, at) else nil
		local left = if type(v.left) == "number" then clock(v.left - (os.clock() - (c.got or os.clock()))) else ""
		-- (a phone's line has no room for a long one: the name then)
		local words = if type(v.line) == "string" and not (st.compact and #v.line > 20) then v.line else c.title.Text
		if st.compact and #words > 18 and type(v.boss) == "table" and v.boss.name then
			words = tostring(v.boss.name) -- (a phone's line has room for a colossus's name, not for its title too)
		end
		-- ("SALTWIND: THE GLASS SWARM" and how far it is don't both fit: the place's name, never half a word)
		if #words > 20 and (left ~= "" or way and not st.compact) then
			words = string.match(words, "^([^:]+):") or words
		end
		local text = words .. (if more > 0 and not st.open then string.format(' <font color="#%s">+%d</font>', C.sub:ToHex(), more) else "")
		st.line.set(text, (if way and not st.compact then way .. "  " else "") .. left, c.color)
	else
		st.open = false
	end
	if not st.open then
		more = 0
	end
	local badge = st.more
	if more <= 0 then
		if badge then
			badge.Visible = false
		end
		return
	end
	if not badge then
		badge = make("TextButton", {
			Name = "More", AutoButtonColor = true, BackgroundColor3 = C.panelHi, BackgroundTransparency = 0.1, BorderSizePixel = 0,
			Size = UDim2.fromOffset(0, 24), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 1e9,
			FontFace = F.uiBold, TextSize = 12, TextColor3 = C.accentHi, Text = "",
		}, st.panel)
		make("UICorner", { CornerRadius = Theme.round(12) }, badge)
		make("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }, badge)
		pcall(function()
			badge.Activated:Connect(function()
				LiveEvents.nextCard()
			end)
			Kit.reach(badge, 24, function()
				LiveEvents.nextCard()
			end)
		end)
		st.more = badge
	end
	badge.Text = "+" .. tostring(more) .. " more  ›"
	badge.Visible = true
end
-- the line pressed: its card, or the line alone again
function LiveEvents.toggle(on: boolean?)
	if st then
		st.open = if on == nil then not st.open else on
		LiveEvents.oneCard(nil)
	end
end
function LiveEvents.nextCard()
	if not st then
		return
	end
	local ids = {}
	for id in st.cards do
		table.insert(ids, id)
	end
	table.sort(ids)
	if #ids == 0 then
		return
	end
	local at = table.find(ids, st.focus) or 0
	st.focus = ids[at % #ids + 1]
	LiveEvents.oneCard(nil)
end
-- (tests) how many cards can be seen
function LiveEvents.visible(): number
	local n = 0
	if st then
		for _, c in st.cards do
			if c.frame.Visible then
				n += 1
			end
		end
	end
	return n
end

-- take it all down (a new init builds it again)
function LiveEvents.reset()
	if not st then
		return
	end
	local old = st
	st = nil
	pcall(function()
		if old.conn then
			old.conn:Disconnect()
		end
	end)
	pcall(function()
		old.world:Destroy()
	end)
	pcall(function()
		old.screen:Destroy()
	end)
end

-- every frame
function LiveEvents.frame()
	if not st then
		return
	end
	local now = os.clock()
	local ch = st.character()
	local walking = ch ~= nil and ch:GetAttribute("HunterLive") == true
	-- (inside a Gate the city's events are put away: the fight has the screen)
	local inGate = ch ~= nil and ch:GetAttribute("Dungeon") ~= nil
	st.panel.Visible = walking and not inGate
	local root = ch and (ch:FindFirstChild("HumanoidRootPart") or ch.PrimaryPart)
	local here = root and root.Position
	LiveEvents.oneCard(here)
	for _, c in st.cards do
		local v = c.view
		if v and type(v.left) == "number" then
			c.timer.Text = clock(v.left - (now - c.got))
		end
		local at = v and (v3(v.lineAt) or v3(v.at))
		if here and at then
			local way = wayTo(here, at)
			c.far.Text = if way then way .. ", follow the light" else "You are here"
			c.far.Visible = way ~= nil or not OWN[v.kind]
			c.join.Visible = not c.part or way ~= nil
		end
	end
	for _, mk in st.markers do
		for _, p in mk.parts do
			p.Transparency = if p.Name == "EventBeam" then (if walking then 0.55 else 1) else 1
		end
		if here and mk.far then
			mk.far.Text = string.format("%s m", commas(Vector3.new(mk.at.X - here.X, 0, mk.at.Z - here.Z).Magnitude))
		end
		local bb = mk.parts[2] and mk.parts[2]:FindFirstChild("Tag")
		if bb then
			bb.Enabled = walking
		end
	end
	for i = #st.fx, 1, -1 do
		local e = st.fx[i]
		if now >= e.untilT then
			e.part:Destroy()
			table.remove(st.fx, i)
		end
	end
end

return LiveEvents
