--[[
	THE HUNTER NEWS BOARD (BitLeveling): what the world around this life is doing.
		NEWS        headlines: the city, the country, the world, and the canon story's public events
		INCIDENTS   the Gates near this life this year and recent years, each with its Gate's rank
		            badge, what came of it, and what you did
		RECORD      what this life has lived through (awakening, raids, breaks, evacuations...)
		LIVE        the incidents happening right now in the live city
		RANKINGS    each country's strongest Hunters and the world's (players and NPC Hunters, by
		            power: server/HunterLive/HunterRanks, hwRanks)
		ENDINGS     every fate a life can end in: the ones found, and a hint for the rest
	Opened from the dock and the title menu; reads server handler hwBoard (Engine/HunterWorld.view)
	and hwFates. Drawn in the Hunter style (UI/HunterUi.modal).
		Board.open(gui, call, liveList?, opts? { tab = "endings" | "ranks" })   Board.close()
]]

local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Notices = require(script.Parent.Parent:WaitForChild("Notices")) :: any
local HunterUi = require(script.Parent:WaitForChild("HunterUi"))
local Emblem = require(script.Parent:WaitForChild("Emblem")) :: any
local GuildLogo = require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("GuildLogo")) :: any
local C, F = Theme.colors, Theme.fonts
local new = Kit.new

local Board = {}

local TONES = {
	danger = Theme.tint.red,
	strange = Theme.tint.violet,
	good = Theme.tint.green,
	plain = Theme.tint.silver,
}
local TAG_WORDS = { ["local"] = "LOCAL", national = "NATIONAL", world = "WORLD", canon = "STORY", live = "LIVE" }
local TAG_COLORS = {
	["local"] = Theme.tint.blue,
	national = Theme.tint.teal,
	world = Theme.tint.sub,
	canon = Theme.tint.violet,
	live = Theme.tint.red,
}
local OUTCOMES = {
	cleared = "Cleared",
	break_contained = "Broke · contained",
	break_spread = "Broke · spread",
	zone_lost = "Area lost",
	red_survivors = "Red Gate · survivors",
	red_lost = "Red Gate · no survivors",
	double_survivors = "Double Dungeon · survivors",
	double_lost = "Double Dungeon · massacre",
}
local ROLES = {
	evacuated = "you got clear", helped = "you helped people out", filmed = "you filmed it", reported = "you called it in",
	held = "you held the line", entered = "you went in", fled = "you ran", sheltered = "you sheltered", fought = "you fought",
	raided = "you raided it", declined = "you turned it down", caught = "you were caught in it",
}
local KIND_WORDS = {
	awakened = "Awakened", reawakened = "Reawakened", city = "A Gate in your street", ["break"] = "Dungeon Break", raid = "Raid",
	red = "Red Gate", double = "Double Dungeon", evacuated = "Evacuated", rewritten = "The world was rewritten",
}
local RANKS = { "E", "D", "C", "B", "A", "S" }

local open: Frame? = nil

-- a small pill: "LOCAL · 12", "AGE 24", "★★★"
local function pill(parent: Instance, text: string, color: Color3, order: number?, width: number?)
	return new("TextLabel", {
		Name = "Pill",
		BackgroundColor3 = color,
		BackgroundTransparency = 0.86,
		Size = UDim2.fromOffset(width or 0, 20),
		AutomaticSize = if width then Enum.AutomaticSize.None else Enum.AutomaticSize.X,
		Text = text,
		TextColor3 = color:Lerp(Color3.new(1, 1, 1), 0.3),
		FontFace = F.display,
		TextSize = 12,
		LayoutOrder = order or 0,
		Parent = parent,
	}, { Kit.corner(5), Kit.padding(0, 8, 0, 8) })
end

-- a row with a mark on the left (a badge, a pill), its words, and an optional second line
local function entry(body: Instance, order: number, edge: Color3?, markFn: ((Frame) -> number)?, text: string, color: Color3?, second: string?, secondColor: Color3?)
	local row = HunterUi.row(body, order, edge)
	Kit.padding(8, 12, 8, 12).Parent = row
	local x = 0
	if markFn then
		local slot = new("Frame", { Name = "Mark", BackgroundTransparency = 1, Size = UDim2.fromOffset(0, 0), Parent = row })
		x = markFn(slot)
		slot.Size = UDim2.fromOffset(x, 34)
		x += 10
	end
	local words = new("Frame", {
		Name = "Words",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(x, 0),
		Size = UDim2.new(1, -x, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Parent = row,
	}, { Kit.list(2) })
	if markFn then
		-- (one line stands in the middle of its row, beside the mark, not up against the top)
		(words:FindFirstChildOfClass("UIListLayout") :: any).VerticalAlignment = Enum.VerticalAlignment.Center
		new("UISizeConstraint", { MinSize = Vector2.new(0, 34), Parent = words })
	end
	Kit.text({ Name = "Text", Text = text, FontFace = F.uiMedium, TextSize = 13, TextColor3 = color or C.text, LayoutOrder = 1, Parent = words })
	if second and second ~= "" then
		Kit.text({ Name = "Second", Text = second, FontFace = F.ui, TextSize = 12, TextColor3 = secondColor or C.sub, LayoutOrder = 2, Parent = words })
	end
	return row
end

-- (the places behind the world's own stories on the first page)
local WORLD_SCENES = { "gate_street", "hunter_plaza", "street" }

function Board.close()
	if open then
		open:Destroy()
		open = nil
	end
end

function Board.open(gui: Instance, call: (string, any?) -> any, liveList: { any }?, opts: any?)
	Board.close()
	local m = HunterUi.modal(gui, { name = "HunterBoard", title = "Hunter News", color = C.accent, zIndex = 20, onClose = Board.close })
	local frame, sub, body = m.frame, m.sub, m.body
	open = frame
	local across = Kit.sizeOf(gui).X
	local narrow = across > 1 and across < 700

	local board: any = nil
	local current: any = nil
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
	-- (a part asks for its own page, and draws itself when it is here: UI/Kit, Kit.ask)
	local function fetch(mine: () -> (), get: () -> (any, string?), take: (any) -> ())
		Kit.ask({ parent = body, shape = "rows", clear = clear, closed = function()
			return open ~= frame or current ~= mine
		end, ask = get, show = function(res)
			take(res)
			mine()
		end })
	end
	-- (the paper itself: four of the parts are pages of it)
	local function fetchBoard(mine: () -> ())
		fetch(mine, function()
			-- (the city's own code gets a "no" as it is said: that isn't an empty paper)
			return Kit.good(call("hwBoard"))
		end, function(res)
			board = res.board
			if board then
				local yearText = if board.beforeGates then string.format("%d years before the Gates", -board.gateYear) else string.format("Gate Year %d", board.gateYear)
				local rankText = if board.rank then string.format('<font color="#%s"><b>%s-rank Hunter</b></font>', Theme.rankColor(board.rank):ToHex(), board.rank) else "unawakened"
				sub.Text = string.format("%s%s · %s, %s · %s%s", if narrow then "" else (board.modeName or "") .. " · ", yearText, board.city or "?", board.country or "", rankText, if board.rewritten then " · the world was rewritten" else "")
			else
				-- (a life in its very first year: nothing has been written about it, and each page says so)
				board = { news = {}, recent = {}, history = {}, counts = {}, world = res.world }
				sub.Text = "Your first year brings the first news."
			end
		end)
	end
	local function showNews()
		clear()
		if not board then
			fetchBoard(current)
			return
		end
		-- (a life with little news yet: what the papers say about the world it was born into)
		local world = {}
		for i, w in if #board.news < 4 then board.world or {} else {} do
			table.insert(world, { title = tostring(w.name), line = tostring(w.text), scene = WORLD_SCENES[(i - 1) % #WORLD_SCENES + 1] })
		end
		if #world > 0 then
			Kit.caps({ Name = "Section", Text = "The world you were born into", TextSize = 12, FontFace = F.display, TextColor3 = C.sub, LayoutOrder = -3, Size = UDim2.new(1, 0, 0, 20), Parent = body })
			Kit.pictureCards(body, -2, world)
			if #board.news > 0 then
				Kit.caps({ Name = "Section", Text = "This year and before", TextSize = 12, FontFace = F.display, TextColor3 = C.sub, LayoutOrder = -1, Size = UDim2.new(1, 0, 0, 20), Parent = body })
			end
		end
		-- how the city is, since which Gate: and the way to the page of what you did about it
		local s = board.streets
		if type(s) == "table" then
			local color = if s.level == 2 then C.crimsonHi elseif s.level == 1 then Theme.tint.orange else C.good
			Kit.row({
				name = "Streets", parent = body, order = 0, icon = Emblem.make("tab.city", 22, color, color),
				title = tostring(board.city or "Your city") .. (if s.level == 2 then " is in chaos" elseif s.level == 1 then " is uneasy" else " is calm"),
				sub = (if s.level > 0 and s.why then "Since " .. tostring(s.why) .. " broke. " else "") .. tostring(s.line or ""),
				open = opts ~= nil and opts.choices ~= nil or nil,
				onClick = if opts and opts.choices then function()
					Board.close()
					opts.choices()
				end else nil,
			})
		end
		if #board.news == 0 then
			Kit.empty(body, if board.beforeGates then "Each year's news goes here. There are no Gates yet." else "Each year's news goes here.", 1, nil, "incidents")
			return
		end
		for i, n in board.news do
			local tagColor = TAG_COLORS[n.tag or ""] or C.accent
			local tag = (TAG_WORDS[n.tag] or "NEWS") .. " · " .. tostring(n.year)
			local item = entry(body, i, if n.tag == "live" then C.crimson else nil, if narrow then nil else function(slot)
				pill(slot, tag, tagColor, 1, 96).Position = UDim2.fromOffset(0, 7)
				return 96
			end, n.text, TONES[n.tone or "plain"], n.you)
			-- (a phone: the tag stands over the words; beside them it left half the width for eight short lines)
			if narrow then
				pill((item :: any).Words, tag, tagColor, 0)
			end
		end
	end
	local function showIncidents()
		clear()
		if not board then
			fetchBoard(current)
			return
		elseif #board.recent == 0 then
			Kit.empty(body, "Gates near you go here, year by year.", 1, nil, "incidents")
			return
		end
		-- (the year is said once, over its Gates: on every line it was the most of what you read)
		local year, at = nil, 0
		for _, r in board.recent do
			at += 1
			if r.year ~= year then
				year = r.year
				Kit.section(body, "Gate Year " .. tostring(year), at)
				at += 1
			end
			local you = if r.player and r.player.role then ((ROLES[r.player.role] or r.player.role) .. (if r.player.won == true then " (it went well)" elseif r.player.won == false then " (it went badly)" else "")) else nil
			local outcome = OUTCOMES[r.outcome or ""] or tostring(r.outcome)
			local danger = r.broke or r.kind == "red" or r.kind == "double"
			local kindWord = if r.kind == "red" then "Red Gate" elseif r.kind == "double" then "Double Dungeon" else ((RANKS[r.rank] or "?") .. "-rank Gate")
			-- (guilds) who held the license, when it was a guild
			if r.ownerName then
				kindWord ..= " · held by " .. tostring(r.ownerName)
			end
			entry(body, at, if danger then C.crimson else nil, function(slot)
				local badge = HunterUi.gateBadge(r.rank or 1, if r.kind == "red" or r.kind == "double" then r.kind else nil, 34)
				badge.Parent = slot
				return 34
			end, (string.gsub(string.format("%s, %s", r.place or "?", r.city or ""), "^%l", string.upper)), C.text,
				string.format("%s · %s%s%s", kindWord, outcome, if (r.dead or 0) > 0 then string.format(" · %d dead", r.dead) else "", if you then " · " .. you else ""),
				if danger then TONES.danger else C.sub)
		end
	end
	local function showRecord()
		clear()
		if not board then
			fetchBoard(current)
			return
		end
		local c = board.counts or {}
		-- (nine zeros are nothing to look at)
		local any = #(board.history or {}) > 0
		for _, n in c do
			any = any or (tonumber(n) or 0) > 0
		end
		if not any then
			Kit.empty(body, "What you live through goes here: Gates near you, raids, the people you save.", 1, "gate", "record")
			return
		end
		-- the totals as tiles
		local tiles = new("Frame", { Name = "Totals", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 0, Parent = body }, {
			new("UIGridLayout", { CellSize = UDim2.new(1 / 3, -6, 0, 62), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
		})
		for i, t in { { "Lived through", c.witnessed }, { "Survived", c.survived }, { "Raids", c.raids }, { "Red Gates", c.red }, { "Double Dungeons", c.double }, { "People saved", c.saved } } do
			local tile = HunterUi.row(tiles, i, nil, 62)
			new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -20, 0, 22), Text = tostring(t[2] or 0), TextXAlignment = Enum.TextXAlignment.Left, FontFace = F.title, TextSize = 22, TextColor3 = if (tonumber(t[2]) or 0) == 0 then C.faint elseif i == 4 or i == 5 then TONES.danger else C.text, Parent = tile })
			-- (its name at a size you can read: two lines when it needs them, never cut)
			Kit.caps({ Text = t[1], Position = UDim2.fromOffset(10, 30), Size = UDim2.new(1, -20, 0, 26), TextSize = 12, TextColor3 = C.sub, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Parent = tile })
		end
		for i, h in board.history do
			local what = KIND_WORDS[h.kind] or h.kind
			local detail = {}
			if h.rank then
				table.insert(detail, (RANKS[h.rank] or "?") .. "-rank")
			end
			if h.place then
				table.insert(detail, tostring(h.place))
			end
			if h.role then
				table.insert(detail, if h.with and h.carried then h.with .. " carried you" elseif h.with then "you went in with " .. h.with else ROLES[h.role] or h.role)
			end
			if h.class then
				table.insert(detail, string.upper(string.sub(h.class, 1, 1)) .. string.sub(h.class, 2))
			end
			local awakening = h.kind == "awakened" or h.kind == "reawakened"
			entry(body, i, nil, function(slot)
				if awakening and h.rank then
					local badge = HunterUi.rankBadge(h.rank, 34)
					badge.Parent = slot
				elseif h.rank and (h.kind == "break" or h.kind == "raid" or h.kind == "red" or h.kind == "double" or h.kind == "city") then
					HunterUi.gateBadge(h.rank, if h.kind == "red" or h.kind == "double" then h.kind else nil, 34).Parent = slot
				else
					pill(slot, "AGE " .. tostring(h.age or "?"), C.accent, 1, 60).Position = UDim2.fromOffset(0, 7)
					return 60
				end
				return 34
			end, what .. "  ·  age " .. tostring(h.age or "?"), if awakening then C.accentHi else C.text, table.concat(detail, " · "))
		end
	end
	local function showLive()
		clear()
		local list = liveList or {}
		if #list == 0 then
			Kit.empty(body, "Gates open in the city right now go here. It is quiet at the moment.", 1, "gate", "live")
			return
		end
		for i, s in list do
			local danger = s.broke or s.red
			entry(body, i, if danger then C.crimson else nil, function(slot)
				HunterUi.gateBadge(s.rank or 1, if s.red then "red" else nil, 34).Parent = slot
				return 34
			end, string.format("%s-rank reading at %s", RANKS[s.rank] or "?", s.label or "?"), C.text, string.upper(s.stage or "?") .. "  ·  " .. (s.headline or "")
				-- (guilds) who holds its licence (server/HunterLive/GateAccess)
				.. (if s.ownerName then "  ·  licensed to " .. tostring(s.ownerName) elseif s.auction then "  ·  license at auction" else ""), if danger then TONES.danger else C.sub)
		end
	end
	-- every fate a life can end in: found ones in full, locked ones as a hint
	local fates: any = nil
	local FATE_WORDS = { "Common", "Uncommon", "Rare", "Very rare", "One in a lifetime" } -- (as on a life's last page)
	local STAR_COLORS = { Theme.rankColors[1], Theme.rankColors[2], Theme.rankColors[3], Theme.rankColors[4], Theme.rankTrim }
	local function showEndings()
		clear()
		if not fates then
			fetch(current, function()
				local res, why = Kit.good(call("hwFates"))
				return res and res.fates, why
			end, function(list)
				fates = list
			end)
			return
		end
		-- how many you've found, as a meter
		local head = HunterUi.row(body, 0, C.accent)
		Kit.padding(10, 12, 10, 12).Parent = head
		Kit.list(6).Parent = head
		Kit.text({ Text = string.format("<b>%d</b> of %d endings found", fates.found, fates.total), FontFace = F.uiMedium, TextSize = 14, TextColor3 = C.text, LayoutOrder = 1, Parent = head })
		HunterUi.bar(head, { value = if fates.total > 0 then fates.found / fates.total else 0, color = C.accent, height = 6, order = 2 })
		Kit.text({ Text = "Every life ends one way. A new ending gives 1 Mana.", FontFace = F.ui, TextSize = 13, TextColor3 = C.sub, LayoutOrder = 3, Parent = head })
		-- the ones you have, then the ones to find: how rare, and how to get there. The last ones
		-- need a world whose Gates stayed open
		local have, find, other = {}, {}, {}
		for _, f in fates.list do
			local rare = math.clamp(f.rarity or 1, 1, 5)
			local color = STAR_COLORS[rare]
			if f.count > 0 then
				table.insert(have, { id = f.id, title = f.name, line = f.desc, icon = "misc.star", tint = color, tag = { FATE_WORDS[rare], color }, facts = if f.count > 1 then { { "Lived " .. f.count .. " times" } } else nil })
			else
				local hint = string.gsub(tostring(f.hint or "Keep living."), "%s*%(Non%-canon%.?%)", "")
				table.insert(if f.canon then find else other, { id = f.id, title = hint, line = FATE_WORDS[rare], lineColor = color:Lerp(C.sub, 0.35), icon = "misc.lock", tint = color, dim = true })
			end
		end
		for i, g in { { "Yours", have, nil }, { "Still to find", find, tostring(#find) .. " left" }, { "In a world that kept its Gates", other, tostring(#other) .. " left" } } do
			if #g[2] > 0 then
				Kit.section(body, g[1], i * 2, g[3])
				Kit.deals(body, i * 2 + 1, g[2], { name = "Endings" .. i, prefix = "Ending_", pic = 40, cols = if i == 1 then 1 else nil })
			end
		end
	end
	-- THE RANKINGS: each country's strongest Hunters and the world's, players and NPC Hunters,
	-- by power (server/HunterLive/HunterRanks: hwRanks { country })
	local ranks: any = nil
	local ranksBoard: string? = nil
	local function showRanks()
		clear()
		if not ranks or (ranksBoard ~= nil and ranks.country ~= ranksBoard) then
			fetch(current, function()
				local res, why = Kit.good(call("hwRanks", if ranksBoard then { country = ranksBoard } else nil))
				return res and res.ranks, why
			end, function(list)
				ranks, ranksBoard = list, list.country
			end)
			return
		end
		local thumb = Kit.thumb() >= 44 -- (a phone: the countries are a thumb high)
		local bar = new("ScrollingFrame", {
			Name = "Countries",
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 0, if thumb then 50 else 34),
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.X,
			ScrollingDirection = Enum.ScrollingDirection.X,
			ScrollBarThickness = 3,
			LayoutOrder = 0,
			Parent = body,
		}, { new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }) })
		for i, c in ranks.countries or {} do
			local on = c.id == ranks.country
			local b = new("TextButton", {
				Name = "Country_" .. tostring(c.id),
				AutoButtonColor = true,
				BackgroundColor3 = if on then C.accent else C.panel,
				BackgroundTransparency = if on then 0.25 else 0.1,
				Size = UDim2.fromOffset(0, if thumb then 44 else 26),
				AutomaticSize = Enum.AutomaticSize.X,
				Text = string.upper(tostring(c.name)),
				TextColor3 = if on then C.text else C.sub,
				FontFace = F.display,
				TextSize = 12,
				LayoutOrder = i,
				Parent = bar,
			}, { Kit.round(), Kit.padding(0, 10, 0, 10) })
			b.Activated:Connect(function()
				if c.id ~= ranks.country then
					ranksBoard = c.id
					showRanks()
				end
			end)
		end
		local y = ranks.you
		if y then
			note(string.format("You: %s-rank%s  ·  Level %d  ·  Power %d%s", tostring(y.letter or "-"), if y.mark then " " .. y.mark else "", y.level or 1, y.power or 0, if y.place then string.format("  ·  #%d here", y.place) else "  ·  not in the top 50 here"), 1)
		else
			if #(ranks.entries or {}) > 0 then
				note("Awaken and get a rank to be on the boards.", 1)
			end
		end
		if #(ranks.entries or {}) == 0 then
			Kit.empty(body, "The best Hunters go here. The first place is still free.", 2, "gate", "ranks")
			return
		end
		for i, e in ranks.entries do
			local who = tostring(e.name) .. (if e.hunter and e.hunter ~= e.name then " (" .. tostring(e.hunter) .. ")" else "")
			local bits = { "Level " .. tostring(e.level or 1), tostring(e.letter or "-") .. "-rank" }
			if e.mark then
				table.insert(bits, e.mark)
			end
			if e.title then
				table.insert(bits, e.title)
			end
			table.insert(bits, "Power " .. tostring(e.power or 0))
			if ranks.country == "world" and e.countryName then
				table.insert(bits, e.countryName)
			end
			if e.npc then
				table.insert(bits, "NPC")
			end
			entry(body, 10 + i, if e.you then C.accent elseif (e.tier or 0) >= 3 then Theme.rankTrim else nil, function(slot)
				pill(slot, "#" .. tostring(e.place or i), if e.you then C.accent else C.sub, 1, 44).Position = UDim2.fromOffset(0, 7)
				-- (their guild's logo)
				if e.logo and GuildLogo.read(e.logo) then
					GuildLogo.draw(slot, e.logo, { size = 30, position = UDim2.fromOffset(50, 2) })
					return 80
				end
				return 44
			end, who, if e.you then C.accentHi else C.text, table.concat(bits, " · "))
		end
	end
	-- WHAT YOU MISSED: everything the one queue (client/Notices) said or kept to itself, newest first
	local function showYou()
		clear()
		if #Notices.log == 0 then
			Kit.empty(body, "What happens around you is kept here.", 1, nil, "kept")
			return
		end
		local tones = { good = C.good, warning = TONES.danger, danger = TONES.danger }
		for i, e in Notices.log do
			local ago = math.floor((os.clock() - e.at) / 60)
			entry(body, i, if e.new then C.accent else nil, function(slot)
				pill(slot, if ago < 1 then "now" else ago .. " min", if e.new then C.accentHi else C.sub, 1, 64).Position = UDim2.fromOffset(0, 1)
				return 64
			end, (if e.title then e.title .. ". " else "") .. e.text .. (if e.count > 1 then "  x" .. e.count else ""), tones[e.tone] or C.text)
		end
		if #Notices.log < 4 then
			-- (a line or two in a tall window: what else comes here, and the way to the next one)
			Kit.empty(body, "Prizes, messages and city news are kept here while you play.", #Notices.log + 1, nil, "kept")
		end
		Notices.read()
	end
	current = showNews
	local tabs = { { "you", "FOR YOU", showYou }, { "news", "NEWS", showNews }, { "incidents", "INCIDENTS", showIncidents }, { "record", "RECORD", showRecord }, { "live", "LIVE", showLive }, { "ranks", "RANKINGS", showRanks }, { "endings", "ENDINGS", showEndings } }
	for _, t in tabs do
		m.tab(t[1], t[2], function()
			current = t[3]
			current()
		end)
	end
	if opts and opts.tab == "you" then
		current = showYou
		m.setTab("you")
	elseif opts and opts.tab == "endings" then
		current = showEndings
		m.setTab("endings")
	elseif opts and opts.tab == "ranks" then
		current = showRanks
		m.setTab("ranks")
	else
		m.setTab("news")
	end
	current()
end

return Board
