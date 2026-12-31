--[[
	THE LONG GAME, DRAWN (BitLeveling): a Hunter's level, the night sky of the constellation,
	mastery of every move, and titles. Hunter/Progression.luau is the data and the rules;
	server/HunterLive/Progress.luau decides everything and keeps it; this only shows it and asks.

		ProgressionPanel.open(gui, {
			call = function(action, payload) -> res,   the Request remote (hwProg, hwProgChart,
			                                             hwProgRelease, hwProgTitle)
			toast = function(text, color)?,
			input = "keys" | "pad" | "touch"?,         what the player is using (the hints follow it)
			tab = "sky" | "mastery" | "titles"?,
			view = <the server's view>?,               (else it asks: hwProg)
			focus = starId?,
			onView = function(view)?,                  the record changed by the player's hand
			                                             (the HUD's moves are recosted)
			onClose = function()?,
		})
		ProgressionPanel.close()
		ProgressionPanel.isOpen() -> boolean
		ProgressionPanel.apply(msg)    a { prog } message from the server while it is open
		ProgressionPanel.demoCall(level?, class?) -> call   a record of its own (the screen rig)

	THE SKY: every constellation where Progression put it, the Gate in the middle and the six
	classes round it. A star you have charted burns in its constellation's colour; one you can
	chart now has a gold ring that breathes; one that touches your chart but needs more points
	is ringed in its colour; the rest are dim. The life's own class and the Gate are bright;
	the other classes' skies are there to look at, faintly. Lines join the stars; charted lines
	are lit.
	  mouse     click a star to read it, click it again (or CHART) to chart it; drag the sky; the
	            wheel zooms
	  touch     tap a star to read it, tap again (or CHART); drag with a finger; pinch to zoom
	  gamepad   the stick or the D-pad moves from star to star (the view follows); A reads it, A
	            again charts it, X charts it; the right stick pans; LB / RB jump between the Gate
	            and your class's constellation; Y changes the tab; B closes
	  keys      J or Backspace closes (Esc is Roblox's own menu)
	The card beside the sky (under it on a phone) says what the star does, what it costs and why
	it can't be charted yet; under it, the constellation's own count and the way to release it
	(mana shards, or the life's money).

	MASTERY: the moves on your bar first, then every move you have used: its rank I to V as five
	marks, how far to the next, and the name it awakens into at V.
	TITLES: every title, the one worn first; WEAR on an earned one, how far along an unearned
	one is (have / need), what each gives.

	The look is the live city's sheets (NpcProfile.kit: navy, a mana rim) and the combat HUD's
	colours. Nothing here is a picture: the stars, the lines and the bars are frames.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Theme = require(script.Parent:WaitForChild("Theme"))
local SharedKit = require(script.Parent:WaitForChild("Kit")) :: any
local NpcProfile = require(script.Parent:WaitForChild("NpcProfile"))
local HunterUi = require(script.Parent:WaitForChild("HunterUi"))
local F = Theme.fonts
local Kit = NpcProfile.kit
local C = Kit.C
local make = Kit.make

local ProgressionPanel = {}

local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local GATE_COLOR = Theme.tint.blue
local ROMAN = { "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X" }
local SLOT_ORDER = { Q = 1, E = 2, R = 3, T = 4, G = 5 }
local KIND_WORD = { small = "STAR", notable = "NOTABLE STAR", keystone = "KEYSTONE" }
-- (a pick this dear, or a subclass, asks "are you sure?" first)
local COSTLY = 3
local TYPE_COLOR = { attack = Theme.tint.red, defence = Theme.tint.blue, movement = Theme.tint.green, ultimate = Theme.tint.gold }
local TYPE_WORD = { attack = "ATTACK", defence = "DEFENSE", movement = "MOVEMENT", ultimate = "ULTIMATE" }
local TIER_MARK = { "S+", "SS+", "SSS+" }
local BASE = 32 -- pixels for one unit of the sky, at zoom 1

local modules: any = nil
local function mods(): any
	if not modules then
		local hunter = ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Hunter")
		modules = {
			Progression = require(hunter:WaitForChild("Progression")),
			Abilities = require(hunter:WaitForChild("Abilities")),
			-- (only what fits this Hunter is drawn: their class, their subclass, their weapon)
			SkillFilter = require(hunter:WaitForChild("SkillFilter")),
			Subclasses = require(hunter:WaitForChild("Subclasses")),
		}
	end
	return modules
end

local current: any = nil

local function treeColor(treeId: string): Color3
	if treeId == "general" then
		return GATE_COLOR
	end
	local c = Theme.classes[treeId]
	return if c then c.color else C.mana
end

local function fmt(n: number): string
	local s = tostring(math.floor(n + 0.5))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if string.sub(out, 1, 1) == "," then
		out = string.sub(out, 2)
	end
	return out
end

function ProgressionPanel.isOpen(): boolean
	return current ~= nil
end

function ProgressionPanel.close()
	if current then
		local c = current
		current = nil
		for _, conn in c.conns do
			pcall(function()
				conn:Disconnect()
			end)
		end
		pcall(function()
			if GuiService.SelectedObject and c.root and GuiService.SelectedObject:IsDescendantOf(c.root) then
				GuiService.SelectedObject = nil
			end
		end)
		c.root:Destroy()
		if c.onClose then
			task.spawn(c.onClose) -- (it may ask the server: closing, and the way to your life, never wait for that)
		end
	end
end

function ProgressionPanel.apply(msg: any)
	if current and type(msg) == "table" then
		current.receive(msg)
	end
end

-- ── a record of its own, for the screen rig and the tests: the server's rules, on this side ──
-- (a Hunter some way in: kills, Gates, moves well used, a few titles, the Gate and the class
-- charted in part). Returns the record and the bar it was made for.
-- (sub: a subclass id of that class, or true for its first: its keystone and some of its tree
-- charted too. Without it no subclass is chosen yet: the "choose your subclass" step shows.)
function ProgressionPanel.demoRecord(level: number?, class: string?, sub: any?): (any, { [string]: string })
	local P = mods().Progression
	local Abilities = mods().Abilities
	local st = P.newState()
	local cls = class or "fighter"
	local key = P.classKey(cls)
	-- (some way into its level, never over into the next one: the levels' lengths can change)
	local lv = level or 24
	st.xp = P.totalFor(lv) + math.floor(math.min(400, math.max(0, P.totalFor(lv + 1) - P.totalFor(lv)) * 0.4))
	st.shards = 37
	-- some kills, some Gates, some moves well used
	st.stats = { kills = 212, k1 = 120, k2 = 61, k3 = 31, crystals = 48, gates = 6, casts = 640, helped = 9 }
	local barIds = {}
	for _, ab in Abilities.forClass(cls) do
		if ab.class == cls and ab.tier <= 4 and not barIds[ab.slot] then
			barIds[ab.slot] = ab.id
		end
	end
	local pts = { Q = 320, E = 150, R = 72, T = 24, G = 8 }
	for slot, id in barIds do
		st.mastery[id] = pts[slot] or 0
	end
	P.earnTitles(st, P.facts(st, key), 1)
	st.title = "kills_100"
	-- a chart along the Gate's ring toward the class, then up the class's own
	local function chart(treeId: string, n: number)
		local tree = P.trees[treeId]
		local queue = { tree.root }
		local seen = { [tree.root] = true }
		local done = 0
		while #queue > 0 and done < n do
			local id = table.remove(queue, 1)
			-- (a subclass is a choice of its own, never charted on the way)
			if not P.nodes[id].subclass and P.allocate(st, key, id) then
				done += 1
				for _, o in P.nodes[id].links do
					if not seen[o] then
						seen[o] = true
						table.insert(queue, o)
					end
				end
			end
		end
	end
	-- (an endgame record, past level 100: more of the sky, and the ascendant climb begun)
	local deep = (level or 24) >= P.ASC_FROM
	-- (a new Hunter: a Gate or two behind them, nothing learned yet, the points still to spend)
	local early = lv < 10
	if early then
		st.shards, st.title, st.titles, st.mastery = 0, nil, {}, {}
		st.stats = { kills = 14, k1 = 14, crystals = 5, gates = 1, casts = 22 }
	else
		chart("general", if deep then 26 else 9)
	end
	if key ~= "none" and not early then
		chart(key, if deep then 24 else 8)
		if sub then
			local Sub = mods().Subclasses
			local s = (type(sub) == "string" and Sub.byId[sub]) or (Sub.byClass[key] and Sub.byClass[key][1])
			if s and s.class == key and P.allocate(st, key, s.node) then
				local prefix = string.match(s.node, "^(%a+)_spec_(%d)$")
				local k = string.match(s.node, "_spec_(%d)$")
				for _, step in { "b1", "b2", "b3", "c1", "d1", "d2" } do
					P.allocate(st, key, string.format("%s_s%s%s", prefix, k, step))
				end
			end
		end
	end
	if deep then
		st.stats.gates, st.stats.bosses, st.stats.kills, st.stats.ults = 140, 61, 9400, 120
		for i, id in P.ASC_ORDER.general do
			if i <= 4 then
				for _ = 1, 4 - i + 1 do
					P.ascend(st, key, id)
				end
			end
		end
		if key ~= "none" then
			P.ascend(st, key, P.ASC_ORDER[key][1])
			P.ascend(st, key, P.ASC_ORDER[key][1])
		end
		for id in st.mastery do
			st.mastery[id] = (st.mastery[id] or 0) * 9
		end
	end
	P.earnTitles(st, P.facts(st, key), 1)
	return st, barIds
end
function ProgressionPanel.demoCall(level: number?, class: string?, sub: any?): (string, any?) -> any
	local P = mods().Progression
	local key = P.classKey(class or "fighter")
	local st, barIds = ProgressionPanel.demoRecord(level, class, sub)
	local function view(): any
		local lv, into, need = P.levelOf(st.xp)
		local spent, respec = {}, {}
		for _, id in P.TREE_ORDER do
			spent[id] = P.spent(st, id)
			if spent[id] > 0 then
				respec[id] = P.respecCost(st, id)
			end
		end
		local early = lv < 10
		local facts = P.facts(st, key)
		facts.lifeRank = if early then 1 else 3
		facts.lifeAge = if early then 12 else 27
		local bar = {}
		for slot, id in barIds do
			-- (a new Hunter has the first two places open)
			if not early or slot == "Q" or slot == "E" then
				bar[slot] = id
			end
		end
		return {
			level = lv, xp = st.xp, into = into, need = need, max = P.MAX_LEVEL, points = P.points(st),
			available = P.available(st, key), shards = st.shards, classKey = key, rank = if early then 1 else 3,
			spent = spent, respec = respec, facts = facts, money = 42, bar = bar,
			sub = P.subOf(st, key), up = (st.up and st.up[key]) or 0,
			state = { xp = st.xp, shards = st.shards, alloc = st.alloc, asc = st.asc, mastery = st.mastery, titles = st.titles, title = st.title, stats = st.stats },
			ceiling = P.ceilingOf(if early then 1 else 3, false),
		}
	end
	return function(action: string, payload: any?): any
		local p = if type(payload) == "table" then payload else {}
		if action == "hwProgChart" then
			local ok, why = P.allocate(st, key, p.star)
			if not ok then
				return { ok = false, error = why }
			end
			return { ok = true, prog = view(), toast = "Charted: " .. P.nodes[p.star].name .. "." }
		elseif action == "hwProgRelease" then
			if P.spent(st, p.tree) <= 0 then
				return { ok = false, error = "Nothing is charted there." }
			end
			P.respec(st, p.tree)
			return { ok = true, prog = view() }
		elseif action == "hwProgAscend" then
			local ok, why = P.ascend(st, key, p.star)
			if not ok then
				return { ok = false, error = why }
			end
			return { ok = true, prog = view(), toast = P.ascendant[p.star].name .. ": rank " .. P.ascRank(st, p.star) .. "." }
		elseif action == "hwProgTitle" then
			if p.id ~= nil and not st.titles[p.id] then
				return { ok = false, error = "You haven't earned that title." }
			end
			st.title = p.id
			return { ok = true, prog = view() }
		end
		return { ok = true, prog = view() }
	end
end

-- ── the first look: how the sky works, in three lines, once ───────────────────
-- (shown the first time the sky opens; closing it sets the account's flag skyHintDone, which
-- App copies onto the player as the attribute SkyHintDone)
local Players = game:GetService("Players")
function ProgressionPanel.hintSeen(): boolean
	local ok, seen = pcall(function()
		return Players.LocalPlayer:GetAttribute("SkyHintDone")
	end)
	return ok and seen == true
end
function ProgressionPanel.showHint(parent: Instance, z: number, input: string, narrow: boolean, call: any)
	local tapWord = if input == "touch" or narrow then "Tap" elseif input == "pad" then "Press A on" else "Click"
	local box = make("Frame", { Name = "SkyHint", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(if narrow then 300 else 380, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = C.panel, BorderSizePixel = 0, ZIndex = z }, parent)
	Kit.corner(box, 10)
	Kit.stroke(box, C.strokeHi, 1, 0.5)
	Kit.padding(box, 16, 16, 16, 16)
	Kit.list(box, 8)
	Kit.label(box, { Name = "HintHead", Text = "HOW TO LEVEL UP", FontFace = F.display, TextSize = 17, TextColor3 = C.accentHi, Size = UDim2.new(1, 0, 0, 20), LayoutOrder = 1, ZIndex = z + 1 })
	local lines = {
		"1. Beat monsters and collect crystals for XP. Level up to earn skill points.",
   "2. "..tapWord.." a blue ring to see its bonus. Choose Learn to spend your points.",
   "3. Move slots open in your first, second, fourth and sixth Gate. Some moves also need a level, a rank or a skill.",
	}
	for i, t in lines do
		Kit.label(box, { Name = "HintLine" .. i, Text = t, FontFace = F.uiMedium, TextSize = 14, TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 18), TextColor3 = C.text, LayoutOrder = 1 + i, ZIndex = z + 1 })
	end
	local ok = make("TextButton", { Name = "HintOk", LayoutOrder = 9, Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = C.mana, AutoButtonColor = true, Text = "GOT IT", TextColor3 = C.ink, FontFace = F.display, TextSize = 14, ZIndex = z + 1 }, box)
	Kit.corner(ok, 6)
	ok.Activated:Connect(function()
		box:Destroy()
		pcall(function()
			Players.LocalPlayer:SetAttribute("SkyHintDone", true)
		end)
		task.spawn(function()
			pcall(call, "setFlag", { key = "skyHintDone", value = true })
		end)
	end)
	return box
end

-- ── the panel ────────────────────────────────────────────────────────────────
function ProgressionPanel.open(gui: Instance, opts: any?): any
	ProgressionPanel.close()
	local o = opts or {}
	local P, Abilities = mods().Progression, mods().Abilities
	local call = o.call or function()
		return nil
	end
	local toast = o.toast or function() end
	-- (the record changed by the player's own hand: the HUD's moves are told too)
	local function changed(v: any)
		if o.onView then
			pcall(o.onView, v)
		end
	end
	if type(o.view) ~= "table" then
		-- (the window is up at once, and says so if the answer never comes: UI/Kit fetch. It used to
		-- show a Hunter Level 1 with nothing on it)
		local wait: any
		wait = SharedKit.fetch({ parent = gui, name = "ProgressionPanel", title = "Skill tree", max = Vector2.new(1320, 860), sheet = true, zIndex = 44, onClose = function()
			ProgressionPanel.close()
		end }, function()
			local res, why = SharedKit.good(call("hwProg"))
			return res and res.prog, why
		end, function(view)
			local with = table.clone(o)
			with.view = view
			current = nil
			ProgressionPanel.open(gui, with)
		end)
		if not wait.closed then
			current = { root = wait.frame, conns = {}, onClose = o.onClose, receive = function() end }
		end
		return nil
	end
	local input = o.input or (if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then "touch" else "keys")
	local narrow = Kit.narrow(gui)
	local Z = 44

	local self: any = nil -- (named before the window: its X closes this)
	local frame, scrim = Kit.modal(gui, "ProgressionPanel", 1320, 860, Z, function()
		ProgressionPanel.close()
	end)
	self = { root = scrim, conns = {}, onClose = o.onClose }
	current = self
	local function connect(sig: any, fn: any)
		local ok, conn = pcall(function()
			return sig:Connect(fn)
		end)
		if ok and conn then
			table.insert(self.conns, conn)
		end
	end

	local view: any = o.view
	if type(view) ~= "table" then
		view = { level = 1, xp = 0, into = 0, need = P.xpFor(1), available = 0, points = 0, shards = 0, classKey = "none", spent = {}, respec = {}, facts = {}, state = P.newState() }
	end
	local tab = o.tab or "sky"
	local focus: string? = o.focus
	local showTree: string = view.classKey ~= "none" and view.classKey or "general"

	-- the record as the rules read it (the server's view of it)
	local function rec(): any
		local s = view.state or {}
		local up = s.up
		if up == nil and view.classKey and view.classKey ~= "none" and (tonumber(view.up) or 0) > 0 then
			up = { [view.classKey] = view.up }
		end
		return { xp = s.xp or view.xp or 0, gift = s.gift, alloc = s.alloc or {}, asc = s.asc or {}, titles = s.titles or {}, title = s.title, mastery = s.mastery or {}, shards = s.shards or 0, stats = s.stats or {}, seen = {}, up = up }
	end
	-- who is looking (Hunter/SkillFilter): their class, the subclass they charted, the weapon in
	-- hand. Only what fits them is drawn; the rest of the sky isn't listed at all.
	local Filter, Sub = mods().SkillFilter, mods().Subclasses
	local function classOfView(): string?
		local key = view.classKey
		return if key and key ~= "none" and P.trees[key] then key else nil
	end
	local function who(): any
		local class = classOfView()
		return Filter.context({ class = class, sub = P.subOf(rec(), class) or view.sub, family = view.family })
	end
	-- the type filter and the search (the sky dims what doesn't match; the moves list hides it)
	local pickType: string? = nil
	local query = ""
	local function esc(t: string): string
		return (string.gsub(string.gsub(string.gsub(t or "", "&", "&amp;"), "<", "&lt;"), ">", "&gt;"))
	end

	-- ── the header: level, the XP to the next, points, shards, the title worn ──
	local M = if narrow then 10 else 20
	local headH = if narrow then 104 else 74
	-- (its head: the roofs of the city under the sky your skills are drawn on, your class's mark in
	-- front of it)
	local myClass = if view.classKey and view.classKey ~= "none" then view.classKey else nil
	local tint = if myClass and Theme.classes[myClass] then Theme.classColor(myClass) else C.manaHi
	SharedKit.hero({ parent = frame, scene = "rooftop", seed = 5, color = tint, height = (if narrow then 8 else 12) + headH + (if narrow then 14 else 40), zIndex = Z + 1, clear = 0.6 })
	local HX = if narrow then 0 else 74
	if not narrow then
		local badge = HunterUi.classBadge(myClass, 58)
		badge.Position = UDim2.fromOffset(M, 15)
		badge.Parent = frame
		SharedKit.raise(badge, Z + 3)
	end
	local header = make("Frame", { Name = "Header", BackgroundTransparency = 1, Position = UDim2.fromOffset(M, if narrow then 8 else 12), Size = UDim2.new(1, -M * 2, 0, headH), ZIndex = Z + 2 }, frame)
	local levelLabel = Kit.label(header, { Name = "Level", Text = "", RichText = true, Position = UDim2.fromOffset(HX, 0), FontFace = F.title, TextSize = if narrow then 22 else 28, Size = UDim2.new(1, if narrow then -190 else -440 - HX, 0, if narrow then 28 else 36), ZIndex = Z + 3 })
	local track = make("Frame", { Name = "XpBar", BackgroundColor3 = C.panelLo, BorderSizePixel = 0, Position = UDim2.fromOffset(HX, if narrow then 33 else 41), Size = UDim2.new(if narrow then 1 else 0.5, -HX, 0, 6), ClipsDescendants = true, ZIndex = Z + 3 }, header)
	Kit.corner(track, 3)
	local fill = make("Frame", { Name = "Fill", BackgroundColor3 = tint, BorderSizePixel = 0, Size = UDim2.fromScale(0, 1), ZIndex = Z + 4 }, track)
	-- (its words under the bar, never on it: they were half on the orange and hard to read)
	local xpText = Kit.label(header, { Name = "Xp", Text = "", FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.sub, Position = UDim2.fromOffset(HX, if narrow then 41 else 50), Size = UDim2.new(if narrow then 1 else 0.5, -HX, 0, 16), ZIndex = Z + 4 })
	-- (what you can spend, as big as your level: the two numbers this window is about)
	local pointsLabel = Kit.label(header, { Name = "Points", Text = "", RichText = true, FontFace = F.title, TextSize = if narrow then 17 else 22, AnchorPoint = if narrow then Vector2.new(1, 0) else Vector2.zero, Position = if narrow then UDim2.new(1, -54, 0, 2) else UDim2.new(0.5, 24, 0, 6), Size = if narrow then UDim2.fromOffset(130, 26) else UDim2.new(0.5, -80, 0, 30), TextXAlignment = if narrow then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left, ZIndex = Z + 4 })
	-- (the rest, quiet: under the points on a desktop, a row of its own on a phone)
	local facts = make("Frame", { Name = "Facts", BackgroundTransparency = 1, Position = if narrow then UDim2.fromOffset(0, 56) else UDim2.new(0.5, 24, 0, 42), Size = if narrow then UDim2.new(1, 0, 0, 22) else UDim2.new(0.5, -24, 0, 24), ZIndex = Z + 3 }, header)
	Kit.list(facts, if narrow then 12 else 18, true)
	local function fact(name: string, color: Color3, order: number): TextLabel
		-- (plain words with the number bright: a row of pills was the loudest thing in the window)
		local l = make("TextLabel", { Name = name, BackgroundTransparency = 1, Size = UDim2.fromOffset(0, if narrow then 22 else 24), AutomaticSize = Enum.AutomaticSize.X, Text = "", RichText = true, TextColor3 = color, FontFace = F.uiMedium, TextSize = 12, LayoutOrder = order, ZIndex = Z + 4 }, facts)
		return l
	end
	local shardsLabel = fact("Shards", C.sub, 2)
	local titleLabel = fact("Worn", C.sub, 3)
	-- (the soft ceiling of the life's rank: past it a tenth of the XP counts; the Leveler has none)
	local ceilLabel = fact("Ceiling", C.sub, 4)
	local closeBtn = Kit.close(header, ProgressionPanel.close, Z + 4)

	-- the tabs
	local tabsY = (if narrow then 8 else 12) + headH + (if narrow then -26 else 2)
	local tabs = make("Frame", { Name = "Tabs", BackgroundTransparency = 1, Position = UDim2.fromOffset(M, tabsY), Size = UDim2.new(1, -M * 2, 0, if narrow then 44 else 36), ZIndex = Z + 2 }, frame)
	Kit.list(tabs, 6, true)
	local tabBtns: { [string]: any } = {}
	local body = make("Frame", { Name = "Body", BackgroundTransparency = 1, Position = UDim2.fromOffset(M, tabsY + (if narrow then 48 else 44)), Size = UDim2.new(1, -M * 2, 1, -(tabsY + (if narrow then 48 else 44)) - M), ZIndex = Z + 2 }, frame)
	local setTab: (string) -> ()
	local page: Instance? = nil
	local allTitles = false
	local TABS = { { "sky", "SKILLS", "SKILLS" }, { "build", "STATS", "STATS" }, { "mastery", "MASTERY", "MASTERY" }, { "titles", "TITLES", "TITLES" }, { "ascend", "ASCEND", "ASCEND" }, { "bounties", "BOUNTIES", "BOUNTY" } }
	for i, t in TABS do
		local b = make("TextButton", { Name = "Tab_" .. t[1], LayoutOrder = i, Size = UDim2.new(1 / #TABS, -5, 1, 0), BackgroundTransparency = 1, AutoButtonColor = false, Text = if narrow then t[3] else t[2], TextColor3 = C.sub, FontFace = F.display, TextSize = if narrow then 13 else 14, ZIndex = Z + 3 }, tabs)
		local line = make("Frame", { Name = "Line", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 0), Size = UDim2.new(0.7, 0, 0, 2), BackgroundColor3 = C.mana, BorderSizePixel = 0, Visible = false, ZIndex = Z + 4 }, b)
		b.Activated:Connect(function()
			setTab(t[1])
		end)
		tabBtns[t[1]] = { button = b, line = line }
	end
	-- (the key that shuts it, beside the X: at the end of the tabs it read as one more tab)
	if input ~= "touch" and not narrow then
		local cap = make("TextLabel", { Name = "Hint", AnchorPoint = Vector2.new(1, 0.5), BackgroundColor3 = C.panelLo, BackgroundTransparency = 0.3, Position = UDim2.new(1, -38, 0, 16), Size = UDim2.fromOffset(26, 22), Text = if input == "pad" then "B" else "J", FontFace = F.display, TextSize = 13, TextColor3 = C.sub, ZIndex = Z + 4 }, header)
		Kit.corner(cap, 5)
		Kit.stroke(cap, C.strokeHi, 1, 0.6)
	end

	local function paintHeader()
		local lv = view.level or 1
		levelLabel.Text = string.format("%s <font color=\"#%s\">%d</font>", if narrow then "Level" else "Hunter level", Kit.hex(tint), lv)
		local need = view.need or 0
		if need > 0 then
			fill.Size = UDim2.fromScale(math.clamp((view.into or 0) / need, 0, 1), 1)
			xpText.Text = string.format("%s / %s XP to level %d", fmt(view.into or 0), fmt(need), lv + 1)
		else
			fill.Size = UDim2.fromScale(1, 1)
			xpText.Text =  "Highest level: " .. tostring(view.max or P.MAX_LEVEL)
		end
		local ceil = tonumber(view.ceiling)
		if view.leveler then
			ceilLabel.Text = "No level limit"
		elseif ceil and ceil < (view.max or P.MAX_LEVEL) and lv >= ceil - 60 then -- (a level 3 Hunter has no use for "150" yet)
			ceilLabel.Text = string.format("%s %d%s", if narrow then "Level limit" else "Full XP to level", ceil, if lv >= ceil then (if narrow then ", 1/10 XP" else ", then a tenth") else "")
		else
			ceilLabel.Text = ""
		end
		ceilLabel.Visible = ceilLabel.Text ~= ""
		local avail = view.available or 0
		pointsLabel.Text = string.format("%d %s", avail, if narrow then (if avail == 1 then "point" else "points") elseif avail == 1 then "skill point" else "skill points")
		pointsLabel.TextColor3 = if avail > 0 then C.accentHi else C.sub
		shardsLabel.Text = string.format("%s %s", fmt(view.shards or (view.state and view.state.shards) or 0), if narrow then "shards" else "mana shards")
		shardsLabel.Visible = string.sub(shardsLabel.Text, 1, 2) ~= "0 " -- (none yet: BOUNTIES tells what they are)
		local t = view.state and view.state.title and P.titleById[view.state.title]
		titleLabel.Text = if t then (if narrow and #t.name > 12 then "" else "Title: ") .. t.name else "" -- ("Century" alone said nothing)
		local earned = 0
		for _ in (view.state and view.state.titles) or {} do
			earned += 1
		end
		tabBtns.titles.button.Text = if narrow then "TITLES" else string.format("TITLES %d/%d", earned, #P.TITLES)
	end

	-- ── THE SKY ──────────────────────────────────────────────────────────────
	local sky: any = {}
	local function buildSky(parent: Instance)
		-- ONLY WHAT FITS THIS HUNTER: the Gate's sky, their class's, and their own subclass's tree
		-- (before a subclass is chosen: its three keystones). Nothing else is drawn.
		local ctx = who()
		local shownList = Filter.stars(P, ctx)
		local shown: { [string]: boolean } = {}
		for _, n in shownList do
			shown[n.id] = true
		end
		sky.shown, sky.ctx = shown, ctx
		local classTree = ctx.class and P.trees[ctx.class] or nil
		local board = classTree and ctx.sub and classTree.boards and classTree.boards[ctx.sub] or nil
		sky.board = board
		local minX, maxX, minY, maxY = math.huge, -math.huge, math.huge, -math.huge
		for _, n in shownList do
			minX, maxX = math.min(minX, n.x), math.max(maxX, n.x)
			minY, maxY = math.min(minY, n.y), math.max(maxY, n.y)
		end
		if board then
			minX, maxX = math.min(minX, board.x - board.w / 2 - 4), math.max(maxX, board.x + board.w / 2 + 4)
			minY, maxY = math.min(minY, board.y - 3), math.max(maxY, board.y + board.h + 2)
		end
		local margin = 5
		local cw = (maxX - minX + margin * 2) * BASE
		local chh = (maxY - minY + margin * 2) * BASE
		local function at(x: number, y: number): (number, number)
			return (x - minX + margin) * BASE, (maxY - y + margin) * BASE
		end
		sky.at = at
		-- the viewport: a window onto the canvas, which is moved and scaled
		local vp = make("Frame", { Name = "Sky", BackgroundColor3 = C.shade, BorderSizePixel = 0, ClipsDescendants = true, Active = true, ZIndex = Z + 3 }, parent)
		Kit.corner(vp, 8)
		Kit.stroke(vp, C.stroke, 1, 0.2)
		make("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Theme.tint.violet), ColorSequenceKeypoint.new(1, C.panelHi) }) }, vp)
		local canvas = make("Frame", { Name = "Canvas", BackgroundTransparency = 1, Size = UDim2.fromOffset(cw, chh), ZIndex = Z + 4 }, vp)
		local scale = make("UIScale", { Scale = 1 }, canvas)
		sky.vp, sky.canvas, sky.scale = vp, canvas, scale
		-- dust: faint stars that are only sky (always in the same places)
		local seed = 17
		local function rnd(): number
			seed = (seed * 48271) % 2147483647
			return seed / 2147483647
		end
		for i = 1, 90 do
			local s = 1 + math.floor(rnd() * 3)
			make("Frame", { Name = "Dust", BackgroundColor3 = WHITE, BackgroundTransparency = 0.55 + rnd() * 0.35, BorderSizePixel = 0, Position = UDim2.fromOffset(rnd() * cw, rnd() * chh), Size = UDim2.fromOffset(s, s), ZIndex = Z + 4, LayoutOrder = i }, canvas)
		end
		-- the names of the constellations that are yours, past their far ends
		for _, treeId in P.TREE_ORDER do
			local tree = P.trees[treeId]
			-- (the Gate's own sits in the middle of all: its name lay across its lines, and its tab says it)
			if treeId == ctx.class and tree.angle then
				local a = math.rad(tree.angle)
				local x, y = at(math.cos(a) * 39.5, math.sin(a) * 39.5)
				local name = string.upper(tree.name) .. (if tree.class then " · " .. string.upper(tree.title) else "")
				make("TextLabel", { Name = "Name_" .. treeId, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(260, 22), BackgroundTransparency = 1, Text = name, TextColor3 = treeColor(treeId), TextTransparency = 0.25, FontFace = F.display, TextSize = 14, TextStrokeTransparency = 0.6, ZIndex = Z + 5 }, canvas)
			end
		end
		-- the subclass's tree: its name, its three branches by name and type, and each tier's mark
		if board and ctx.sub then
			local s = Sub.byId[ctx.sub]
			local sc = Sub.colorOf(ctx.sub, "core")
			local subColor = Color3.fromRGB(sc[1], sc[2], sc[3])
			local bx, by = at(board.x, board.y - 1.5)
			make("TextLabel", { Name = "BoardName", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(bx, by), Size = UDim2.fromOffset(340, 24), BackgroundTransparency = 1, Text = string.upper(s.name) .. " TREE", TextColor3 = subColor:Lerp(WHITE, 0.3), FontFace = F.display, TextSize = 22, TextStrokeTransparency = 0.6, ZIndex = Z + 5 }, canvas)
			for b, br in s.branches do
				local x, y = at(board.columns[b], board.y + 0.35)
				-- (never wider than its column; a phone looks from further off: its name only, and larger)
				local other = at(board.columns[if b == 1 then 2 else b - 1], 0)
				local room = math.min(if narrow then 128 else 118, math.floor(math.abs(x - other)) - (if narrow then 2 else 6))
				local col = TYPE_COLOR[br.role] or C.mana
				local tag = make("TextLabel", { Name = "Branch_" .. b, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(room, if narrow then 34 else 40), BackgroundColor3 = C.panelHi, BackgroundTransparency = 0.1, RichText = true, Text = if narrow then string.upper(br.name) else string.format("<b>%s</b>\n%s", string.upper(br.name), string.lower(TYPE_WORD[br.role] or "")), TextColor3 = col:Lerp(WHITE, 0.35), FontFace = if narrow then F.display else F.uiBold, TextSize = if narrow then 22 else 14, ZIndex = Z + 5 }, canvas)
				Kit.corner(tag, 6)
				Kit.stroke(tag, col, 1, 0.4)
			end
			local held = tonumber(view.up) or 0
			for _, n in shownList do
				if n.crown and n.board == ctx.sub then
					local x, y = at(board.x - board.w / 2 - 2.6, n.y - 2.9)
					local open = n.upTier <= held
					local tag = make("TextLabel", { Name = "Tier_" .. n.upTier, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(120, if narrow then 34 else 44), BackgroundColor3 = C.panelHi, BackgroundTransparency = 0.1, RichText = true, Text = if narrow then (TIER_MARK[n.upTier] or "") .. (if open then "" else " TRIAL") else string.format("<b>%s</b>\n%s", TIER_MARK[n.upTier] or "", if open then "open" else "after its trial"), TextColor3 = if open then C.accentHi else C.sub, FontFace = if narrow then F.display else F.uiBold, TextSize = if narrow then 22 else 14, TextWrapped = true, ZIndex = Z + 5 }, canvas)
					Kit.corner(tag, 6)
					Kit.stroke(tag, C.mana, 1, if open then 0.2 else 0.6)
				end
			end
		end
		-- the lines (never between a subclass's tree and the sky: that one is too long to help)
		sky.lines = {}
		for _, n in shownList do
			for _, otherId in n.links do
				local o = P.nodes[otherId]
				if n.id < otherId and shown[otherId] and o.board == n.board then
					local x1, y1 = at(n.x, n.y)
					local x2, y2 = at(o.x, o.y)
					local dx, dy = x2 - x1, y2 - y1
					local len = math.sqrt(dx * dx + dy * dy)
					local line = make("Frame", {
						Name = "Link",
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.fromOffset((x1 + x2) / 2, (y1 + y2) / 2),
						Size = UDim2.fromOffset(len, 2),
						Rotation = math.deg(math.atan2(dy, dx)),
						BackgroundColor3 = treeColor(n.tree),
						BorderSizePixel = 0,
						ZIndex = Z + 5,
					}, canvas)
					table.insert(sky.lines, { frame = line, a = n.id, b = otherId, tree = n.tree })
				end
			end
		end
		-- the stars: a button bigger than the light it holds (a finger's worth to tap)
		sky.stars = {}
		-- (on a phone as big as the closest two stars leave room for: at the first look 32 was 18 on the glass)
		local hit = if narrow or input == "touch" then 78 else 26
		if hit > 26 then
			local seen = {}
			for _, n in shownList do
				local x, y = at(n.x, n.y)
				for _, o in seen do
					hit = math.min(hit, math.max(math.abs(o[1] - x), math.abs(o[2] - y)))
				end
				table.insert(seen, { x, y })
			end
			hit = math.max(32, math.floor(hit) - 1)
		end
		for _, n in shownList do
			local x, y = at(n.x, n.y)
			local size = if n.kind == "keystone" then 22 elseif n.kind == "notable" then 18 else 12
			local b = make("TextButton", {
				Name = "Star_" .. n.id,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(x, y),
				Size = UDim2.fromOffset(hit, hit),
				BackgroundTransparency = 1,
				Text = "",
				AutoButtonColor = false,
				Selectable = true,
				ZIndex = Z + 7,
			}, canvas)
			local halo = make("Frame", { Name = "Halo", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(size + 12, size + 12), BackgroundColor3 = treeColor(n.tree), BackgroundTransparency = 0.8, BorderSizePixel = 0, Visible = false, ZIndex = Z + 6 }, b)
			Kit.corner(halo, 99)
			local dot = make("Frame", { Name = "Light", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(size, size), Rotation = if n.kind == "keystone" then 45 else 0, BackgroundColor3 = treeColor(n.tree), BorderSizePixel = 0, ZIndex = Z + 8 }, b)
			Kit.corner(dot, if n.kind == "keystone" then 4 else 99)
			local ring = Kit.stroke(dot, treeColor(n.tree), 1.5, 0.3)
			b.Activated:Connect(function()
				sky.press(n.id)
			end)
			connect(b.SelectionGained, function()
				sky.focus(n.id, true)
			end)
			sky.stars[n.id] = { button = b, dot = dot, ring = ring, halo = halo, node = n, type = Filter.starType(n) }
		end
		-- the ring round the star being read
		local mark = make("Frame", { Name = "Focus", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(34, 34), BackgroundTransparency = 1, Visible = false, ZIndex = Z + 9 }, canvas)
		Kit.corner(mark, 99)
		Kit.stroke(mark, C.mana, 2, 0)
		sky.mark = mark
		-- zoom and the way back, in a corner of the sky
		local thumb = if SharedKit.thumb() >= 44 then 44 else 32
		local tools = make("Frame", { Name = "Tools", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 8), Size = UDim2.fromOffset(0, thumb), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, ZIndex = Z + 10 }, vp)
		Kit.list(tools, 4, true)
		Kit.button(tools, "+", C.mana, function()
			sky.zoomBy(1.25)
		end, { name = "ZoomIn", size = UDim2.fromOffset(math.max(34, thumb), thumb), textSize = 17, order = 2, zIndex = Z + 11 })
		Kit.button(tools, "-", C.mana, function()
			sky.zoomBy(0.8)
		end, { name = "ZoomOut", size = UDim2.fromOffset(math.max(34, thumb), thumb), textSize = 17, order = 1, zIndex = Z + 11 })
		Kit.button(tools, "CENTER", C.mana, function()
			sky.home(showTree)
		end, { name = "Center", size = UDim2.fromOffset(74, thumb), order = 3, zIndex = Z + 11 })
		-- (the key to the sky: a second line on a narrow screen rather than an "...")
		local strip = make("Frame", { Name = "LegendStrip", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 24), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = BLACK, BackgroundTransparency = 0.3, BorderSizePixel = 0, ZIndex = Z + 10 }, vp)
		Kit.padding(strip, 5, 10, 5, 10)
		local legend = Kit.label(strip, { Name = "Legend", RichText = true, Size = UDim2.new(1, 0, 0, 14), AutomaticSize = Enum.AutomaticSize.Y, FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.sub, TextWrapped = true, ZIndex = Z + 11 })
		legend.Text = string.format("<font color=\"#%s\">bright</font>: learned  ·  <font color=\"#%s\">blue ring</font>: can learn now  ·  <font color=\"#%s\">blue line</font>: the way to your next keystone  ·  %s%s", Kit.hex(GATE_COLOR), Kit.hex(C.mana), Kit.hex(C.mana), if narrow or input == "pad" then "" else "diamond: keystone  ·  ", if input == "pad" then "A: read, again to learn  ·  RS: pan  ·  LB/RB: trees" elseif input == "touch" or narrow then "tap a star, then LEARN" else "click a star, then LEARN")
		sky.view = { cx = cw / 2, cy = chh / 2, z = if narrow then 0.55 else 0.8 }
		sky.size = Vector2.new(cw, chh)
	end

	local function vpSize(): Vector2
		local ok, s = pcall(function()
			return sky.vp.AbsoluteSize
		end)
		if ok and typeof(s) == "Vector2" and s.X > 10 then
			return s
		end
		return Vector2.new(if narrow then 360 else 860, if narrow then 360 else 560)
	end
	local function place()
		local v = sky.view
		v.z = math.clamp(v.z, 0.4, 2.4)
		local s = vpSize()
		sky.scale.Scale = v.z
		sky.canvas.Position = UDim2.fromOffset(math.floor(s.X / 2 - v.cx * v.z + 0.5), math.floor(s.Y / 2 - v.cy * v.z + 0.5))
	end
	local function lookAt(x: number, y: number)
		sky.view.cx, sky.view.cy = x, y
		place()
	end

	-- the card: the star being read, and the constellation it is in
	local card: any = {}
	local paintSky: () -> ()
	local paintCard: () -> ()
	local openChooser: () -> ()
	local armed: string? = nil -- (a dear pick, pressed once: the next press learns it)
	local function stateOfStar(id: string): (string, string?)
		local r = rec()
		local n = P.nodes[id]
		if P.has(r, id) then
			return "charted", nil
		end
		local ok, why = P.canAllocate(r, view.classKey or "none", id)
		if ok then
			return "open", nil
		end
		if n.tree ~= "general" and n.tree ~= view.classKey then
			return "other", why
		end
		local touching = n.root == true
		for _, o in n.links do
			if P.has(r, o) then
				touching = true
			end
		end
		return if touching then "near" else "far", why
	end
	-- does a star match the type chip and the search box?
	local function matches(n: any, kind: string): boolean
		if pickType and kind ~= pickType then
			return false
		end
		if query ~= "" then
			local hay = string.lower(n.name .. " " .. (n.desc or "") .. " " .. (n.branchName or "") .. " " .. kind)
			if not string.find(hay, query, 1, true) then
				return false
			end
		end
		return true
	end
	paintSky = function()
		local filtering = pickType ~= nil or query ~= ""
		-- the way to the next keystone of your own class (Hunter/SkillFilter.pathTo)
		local ctx = sky.ctx or who()
		local okPath, path = pcall(Filter.pathTo, P, rec(), ctx, ctx.class or "general")
		sky.path = if okPath then path else nil
		local onPath: { [string]: boolean } = {}
		for _, id in (sky.path and sky.path.path) or {} do
			onPath[id] = true
		end
		for id, s in sky.stars do
			local n = s.node
			local col = treeColor(n.tree)
			local state = stateOfStar(id)
			s.state = state
			if state == "charted" then
				s.dot.BackgroundColor3 = col:Lerp(WHITE, 0.45)
				s.dot.BackgroundTransparency = 0
				s.ring.Color = WHITE
				s.ring.Transparency = 0.25
				s.ring.Thickness = 1.5
				s.halo.Visible = true
			elseif state == "open" then
				s.dot.BackgroundColor3 = C.mana:Lerp(BLACK, 0.55)
				s.dot.BackgroundTransparency = 0
				s.ring.Color = C.mana
				s.ring.Transparency = 0
				s.ring.Thickness = 2.5
				s.halo.Visible = false
			elseif state == "near" then
				s.dot.BackgroundColor3 = col:Lerp(BLACK, 0.55)
				s.dot.BackgroundTransparency = 0
				s.ring.Color = col
				s.ring.Transparency = 0.15
				s.ring.Thickness = 1.5
				s.halo.Visible = false
			else
				s.dot.BackgroundColor3 = col:Lerp(BLACK, 0.68)
				s.dot.BackgroundTransparency = 0
				s.ring.Color = col
				s.ring.Transparency = 0.45
				s.ring.Thickness = 1
				s.halo.Visible = false
			end
			-- (on the way to the next keystone: a gold rim, so the path reads at a glance)
			if onPath[id] and state ~= "open" then
				s.ring.Color = C.mana
				s.ring.Transparency = 0.25
				s.ring.Thickness = 2
			end
			-- (the type chip and the search: what doesn't match fades)
			s.match = not filtering or matches(n, s.type)
			if filtering and not s.match then
				s.dot.BackgroundTransparency = 0.8
				s.ring.Transparency = 0.88
				s.halo.Visible = false
			elseif filtering and state ~= "charted" then
				s.halo.Visible = true
				s.halo.BackgroundColor3 = TYPE_COLOR[s.type] or C.mana
				s.halo.BackgroundTransparency = 0.6
			end
		end
		for _, l in sky.lines do
			local a, b = sky.stars[l.a].state, sky.stars[l.b].state
			local col = treeColor(l.tree)
			local lit = (onPath[l.a] and (onPath[l.b] or a == "charted" and b == "charted" or b == "charted")) or (onPath[l.b] and a == "charted")
			if lit then
				-- THE PATH: a thick gold line from what you have to the next keystone
				l.frame.BackgroundColor3 = C.mana
				l.frame.BackgroundTransparency = 0.05
				l.frame.Size = UDim2.fromOffset(l.frame.Size.X.Offset, 4)
			elseif a == "charted" and b == "charted" then
				l.frame.BackgroundColor3 = col:Lerp(WHITE, 0.35)
				l.frame.BackgroundTransparency = 0
				l.frame.Size = UDim2.fromOffset(l.frame.Size.X.Offset, 3)
			elseif a == "charted" or b == "charted" then
				l.frame.BackgroundColor3 = col
				l.frame.BackgroundTransparency = 0.35
				l.frame.Size = UDim2.fromOffset(l.frame.Size.X.Offset, 2)
			else
				l.frame.BackgroundColor3 = col
				l.frame.BackgroundTransparency = 0.7
				l.frame.Size = UDim2.fromOffset(l.frame.Size.X.Offset, 2)
			end
		end
	end

	-- does this pick ask "are you sure?" first (a dear one, or a subclass: that one stays)
	local function costly(n: any): boolean
		return n ~= nil and (n.cost >= COSTLY or n.subclass == true)
	end
	local function chartFocused()
		if not focus then
			return
		end
		local n = P.nodes[focus]
		if not n or stateOfStar(focus) ~= "open" then
			return
		end
		if costly(n) and armed ~= focus then
			armed = focus
			paintCard()
			return
		end
		armed = nil
		local hadSub = who().sub
		local res = call("hwProgChart", { star = focus })
		if res and res.ok and res.prog then
			view = res.prog
			changed(view)
			toast(res.toast or ("Learned: " .. n.name .. "."), C.mana)
			paintHeader()
			if who().sub ~= hadSub and tab == "sky" then
				-- (a subclass chosen: its own tree is drawn now, and the other two keystones go)
				local sub = who().sub
				local tree = classOfView() and P.trees[classOfView() :: string]
				focus = nil
				for _, id in (tree and tree.nodes) or {} do
					local o = P.nodes[id]
					if o.board == sub and o.row == 1 and o.branch == 1 then
						focus = id
					end
				end
				sky.wantBoard = true
				setTab("sky")
				-- (who you are from now on: the one stage, over the panel)
				local s = sub and Sub.byId[sub]
				local gui = page and page:FindFirstAncestorWhichIsA("ScreenGui")
				if s and gui then
					pcall(function()
						local class = classOfView()
						require(script.Parent:WaitForChild("Moments")).play(gui, {
							kind = "subclass", kicker = "Your subclass", title = s.name, sub = s.blurb, color = C.mana, zIndex = Z + 60, sound = "rankUp", hold = 6,
							badge = function(px)
								return require(script.Parent:WaitForChild("HunterUi")).classIcon(class, px, C.mana)
							end,
						})
					end)
				end
				return
			end
			paintSky()
			paintCard()
		elseif res and res.error then
			toast(res.error, C.bad)
		end
	end
	sky.focus = function(id: string, fromSelection: boolean?)
		if not sky.stars or not sky.stars[id] then
			return
		end
		if armed ~= id then
			armed = nil
		end
		focus = id
		local s = sky.stars[id]
		sky.mark.Position = s.button.Position
		sky.mark.Visible = true
		local n = s.node
		if n.tree ~= showTree then
			showTree = n.tree
		end
		-- (a controller's move to a star brings the view with it, if the star is near an edge)
		if fromSelection then
			local x, y = s.button.Position.X.Offset, s.button.Position.Y.Offset
			local vs = vpSize()
			local v = sky.view
			local sx, sy = (x - v.cx) * v.z, (y - v.cy) * v.z
			if math.abs(sx) > vs.X * 0.35 or math.abs(sy) > vs.Y * 0.35 then
				lookAt(x, y)
			end
		end
		paintCard()
	end
	sky.press = function(id: string)
		if not sky.stars then
			return
		end
		if focus == id then
			local state = sky.stars[id].state
			if state == "open" then
				chartFocused()
				return
			end
		end
		sky.focus(id)
	end
	sky.show = function(id: string)
		if sky.stars and sky.stars[id] then
			local b = sky.stars[id].button
			lookAt(b.Position.X.Offset, b.Position.Y.Offset)
			sky.focus(id)
		end
	end
	sky.zoomBy = function(f: number, at: Vector2?)
		local v = sky.view
		local before = v.z
		v.z = math.clamp(v.z * f, 0.4, 2.4)
		if at then
			-- (keep the point under the cursor where it is)
			local vs = vpSize()
			local dx, dy = at.X - vs.X / 2, at.Y - vs.Y / 2
			v.cx += dx / before - dx / v.z
			v.cy += dy / before - dy / v.z
		end
		place()
	end
	sky.home = function(treeId: string)
		local tree = P.trees[treeId]
		local root = tree and P.nodes[tree.root]
		if not root then
			return
		end
		local x, y = sky.at(root.x, root.y)
		if treeId ~= "general" then
			-- (a class's constellation reaches outward: look at its middle)
			local a = math.rad(tree.angle or 90)
			x, y = sky.at(math.cos(a) * 28, math.sin(a) * 28)
		end
		lookAt(x, y)
	end
	-- the subclass's own tree: its lower half (the three branches), in view
	sky.homeBoard = function()
		local b = sky.board
		if not b then
			return
		end
		local x, y = sky.at(b.x, b.y + (if narrow then 4 else 6))
		lookAt(x, y)
	end
	sky.pan = function(dx: number, dy: number)
		local v = sky.view
		v.cx = math.clamp(v.cx - dx / v.z, 0, sky.size.X)
		v.cy = math.clamp(v.cy - dy / v.z, 0, sky.size.Y)
		place()
	end

	-- may a subclass be chosen now? (ok, why not): any of the keystones answers the same
	local function canChoose(): (boolean, string?)
		local class = classOfView()
		if not class then
			return false, "Awaken and get a class first."
		end
		local s = Sub.byClass[class] and Sub.byClass[class][1]
		if not s then
			return false, nil
		end
		local ok, why = P.canAllocate(rec(), class, s.node)
		return ok, why
	end

	-- ── CHOOSE YOUR SUBCLASS: all of them, side by side, with what each one opens ──
	openChooser = function()
		local class = classOfView()
		if not class or not page or tab ~= "sky" or not sky.vp then
			return
		end
		local old = page:FindFirstChild("SubclassChooser")
		if old then
			old:Destroy()
		end
		local box = make("ScrollingFrame", { Name = "SubclassChooser", BackgroundColor3 = C.bg, BackgroundTransparency = 0.04, BorderSizePixel = 0, Position = sky.vp.Position, Size = if narrow then UDim2.fromScale(1, 1) else sky.vp.Size, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 5, ScrollBarImageColor3 = C.strokeHi, Active = true, ZIndex = Z + 14 }, page)
		Kit.corner(box, 8)
		Kit.stroke(box, C.strokeHi, 1, 0.5)
		Kit.padding(box, 12, 14, 12, 14)
		Kit.list(box, 8)
		Kit.label(box, { Name = "ChooseHead", Text = "CHOOSE YOUR SUBCLASS", FontFace = F.display, TextSize = if narrow then 17 else 22, TextColor3 = C.accentHi, Size = UDim2.new(1, 0, 0, 26), LayoutOrder = 1, ZIndex = Z + 15 })
		local okNow, whyNot = canChoose()
		Kit.label(box, { Name = "ChooseAbout", Text = "Pick one of " .. select(2, (require(script.Parent:WaitForChild("CrownCards")) :: any).count(class)) .. ". It gives you new moves, and it decides which Monarch you can become. To pick again, reset your class tree.", FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.text, TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 18), LayoutOrder = 2, ZIndex = Z + 15 })
		if not okNow and whyNot then
			Kit.label(box, { Name = "ChooseWhy", Text = "Not yet: " .. whyNot, FontFace = F.uiBold, TextSize = 13, TextColor3 = C.warn, TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 18), LayoutOrder = 3, ZIndex = Z + 15 })
		end
		-- (what a Monarch asks of this life: Hard or Extreme. The server says which this one is)
		local need = make("Frame", { Name = "Need", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 4, ZIndex = Z + 15 }, box)
		local Cards = require(script.Parent:WaitForChild("CrownCards")) :: any
		local said = Cards.need(need, nil, Z + 15, 1)
		task.spawn(function()
			local ok, res = pcall(call, "hwLadder")
			if ok and type(res) == "table" and type(res.ladder) == "table" and need.Parent then
				said:Destroy()
				Cards.need(need, res.ladder, Z + 15, 1)
			end
		end)
		local pickArmed: string? = nil
		local buttons: { [string]: any } = {}
		local function paintButtons()
			for id, b in buttons do
				b.Text = if not okNow then "NOT YET" elseif pickArmed == id then "TAP AGAIN TO CONFIRM" else "CHOOSE  ·  4 POINTS"
				b.BackgroundColor3 = if not okNow then C.panelHi elseif pickArmed == id then C.good else C.mana
				b.TextColor3 = if okNow then C.ink else C.faint
			end
		end
		local previews: { [string]: any } = {}
		for _, pv in Filter.preview(class, Abilities) do
			previews[pv.id] = pv
		end
		-- (each card: the Monarch it ends in, how it plays, its ultimate, what it needs; then its moves)
		Cards.draw(box, { name = "Choices", prefix = "Sub_", class = class, narrow = narrow, z = Z + 15, order = 5, under = function(cardF: any, crown: any)
			local pv = previews[crown.id]
			local names = {}
			for _, br in pv.branches do
				table.insert(names, string.format("<font color=\"#%s\">%s</font> (%s)", Kit.hex(TYPE_COLOR[br.role] or C.mana), esc(br.name), string.lower(TYPE_WORD[br.role] or "")))
			end
			-- (a phone: three cards of a screen each were a wall of words. What it brings later is a press away)
			local more = make("Frame", { Name = "More", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = if narrow then 17 else 12, Visible = not narrow, ZIndex = Z + 16 }, cardF)
			Kit.list(more, 5)
			Kit.label(more, { Name = "Branches", RichText = true, Text = "<b>Branches:</b> " .. table.concat(names, ", "), FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.sub, TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 16), LayoutOrder = 12, ZIndex = Z + 16 })
			local moveNames = {}
			for k, m in pv.moves do
				if k <= 6 then
					table.insert(moveNames, esc(m.name))
				end
			end
			Kit.label(more, { Name = "Moves", RichText = true, Text = string.format("<b>First moves:</b> %s%s", table.concat(moveNames, ", "), if #pv.moves > 6 then string.format(" and %d more", #pv.moves - 6) else ""), FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.sub, TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 16), LayoutOrder = 13, ZIndex = Z + 16 })
			Kit.label(more, { Name = "Later", RichText = true, Text = string.format("<b>Later:</b> S+ %s, SS+ %s, SSS+ %s. %d more moves on the way.", esc(pv.t1), esc(pv.t2), esc(pv.monarch), pv.later), FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.faint, TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 16), LayoutOrder = 14, ZIndex = Z + 16 })
			local b = make("TextButton", { Name = "Choose_" .. pv.id, LayoutOrder = 15, Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = C.mana, AutoButtonColor = okNow, Text = "", TextColor3 = C.ink, FontFace = F.display, TextSize = 14, ZIndex = Z + 16 }, cardF)
			Kit.corner(b, 6)
			buttons[pv.id] = b
			b.Activated:Connect(function()
				if not okNow then
					toast(whyNot or "Not yet.", C.warn)
					return
				end
				if pickArmed ~= pv.id then
					pickArmed = pv.id
					paintButtons()
					return
				end
				box:Destroy()
				focus = pv.node
				armed = pv.node
				chartFocused()
			end)
			if narrow then
				local open = make("TextButton", { Name = "Its_" .. pv.id, LayoutOrder = 16, Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 1, Text = "WHAT IT BRINGS", TextColor3 = C.manaHi, FontFace = F.display, TextSize = 13, ZIndex = Z + 16 }, cardF)
				open.Activated:Connect(function()
					more.Visible = not more.Visible
					open.Text = if more.Visible then "SHOW LESS" else "WHAT IT BRINGS"
				end)
			end
		end })
		paintButtons()
		local back = make("TextButton", { Name = "ChooseBack", LayoutOrder = 9, Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = C.panelHi, AutoButtonColor = true, Text = "BACK TO THE SKY", TextColor3 = C.manaHi, FontFace = F.display, TextSize = 13, ZIndex = Z + 15 }, box)
		Kit.corner(back, 6)
		Kit.stroke(back, C.stroke, 1, 0.4)
		back.Activated:Connect(function()
			box:Destroy()
		end)
	end

	local function buildCard(parent: Instance)
		local box = make("ScrollingFrame", { Name = "Card", BackgroundColor3 = C.panelLo, BackgroundTransparency = 0.1, BorderSizePixel = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, ScrollBarImageColor3 = C.strokeHi, ZIndex = Z + 3 }, parent)
		Kit.corner(box, 8)
		Kit.stroke(box, C.stroke, 1, 0.2)
		Kit.padding(box, 10, 12, 10, 12)
		Kit.list(box, 6)
		card.box = box
		-- POINTS, BIG: what you can spend right now
		local pointsBox = make("Frame", { Name = "PointsBox", BackgroundColor3 = C.panelHi, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, if narrow then 44 else 58), LayoutOrder = 0, ZIndex = Z + 4 }, box)
		Kit.corner(pointsBox, 8)
		Kit.stroke(pointsBox, C.stroke, 1, 1)
		card.pointsBig = Kit.label(pointsBox, { Name = "PointsBig", Text = "0", FontFace = F.display, TextSize = if narrow then 34 else 48, TextColor3 = C.accentHi, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(6, 0), Size = UDim2.new(0, if narrow then 76 else 96, 1, 0), ZIndex = Z + 5 })
		card.pointsWord = Kit.label(pointsBox, { Name = "PointsWord", Text = "", RichText = true, FontFace = F.uiBold, TextSize = if narrow then 12 else 13, TextColor3 = C.text, TextWrapped = true, Position = UDim2.fromOffset(if narrow then 88 else 108, 0), Size = UDim2.new(1, if narrow then -94 else -114, 1, 0), ZIndex = Z + 5 })
		-- PICK NEXT: the one thing to do now, in words, and a button that does it
		local nextBox = make("Frame", { Name = "NextStep", BackgroundColor3 = C.panelHi, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, ZIndex = Z + 4 }, box)
		Kit.corner(nextBox, 8)
		Kit.stroke(nextBox, C.stroke, 1, 1)
		Kit.padding(nextBox, 10, 12, 10, 12)
		Kit.list(nextBox, 4)
		Kit.label(nextBox, { Name = "NextHead", Text = "PICK NEXT", FontFace = F.display, TextSize = 12, TextColor3 = C.accentHi, Size = UDim2.new(1, 0, 0, 14), LayoutOrder = 1, ZIndex = Z + 5 })
		card.nextLine = Kit.label(nextBox, { Name = "NextLine", Text = "", RichText = true, FontFace = F.uiBold, TextSize = 14, TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 18), TextColor3 = C.text, LayoutOrder = 2, ZIndex = Z + 5 })
		card.pathLine = Kit.label(nextBox, { Name = "PathLine", Text = "", RichText = true, FontFace = F.uiMedium, TextSize = 12, TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 16), TextColor3 = C.sub, LayoutOrder = 3, ZIndex = Z + 5 })
		card.nextGo = make("TextButton", { Name = "ShowNext", LayoutOrder = 4, Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = C.mana, AutoButtonColor = true, Text = "SHOW ME", TextColor3 = C.ink, FontFace = F.display, TextSize = 14, ZIndex = Z + 5 }, nextBox)
		Kit.corner(card.nextGo, 6)
		card.nextGo.Activated:Connect(function()
			if card.step == "choose" then
				openChooser()
				return
			end
			local id = card.best
			if id and focus == id then
				chartFocused()
				return
			end
			if id then
				sky.show(id)
			end
		end)
		-- YOUR TREES: the Gate's, your class's, your subclass's. Nothing of anyone else's.
		local chips = make("Frame", { Name = "Trees", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, if narrow then 44 else 32), LayoutOrder = 2, ZIndex = Z + 4 }, box)
		make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalFlex = Enum.UIFlexAlignment.Fill }, chips)
		card.chips = {}
		local class = classOfView()
		local order = { "general" }
		if class then
			table.insert(order, class)
			table.insert(order, "sub")
		end
		card.order = order
		chips.Visible = #order > 1 -- (one tree alone: nothing to choose, so no button that does nothing)
		for i, id in order do
			local col = if id == "sub" then C.mana else treeColor(id)
			local word = if id == "general" then "GATE" elseif id == "sub" then "SUBCLASS" else string.upper(P.trees[id].title)
			local b = make("TextButton", { Name = "Tree_" .. id, LayoutOrder = i, Size = UDim2.new(1 / #order, -4, 1, 0), BackgroundColor3 = C.panelHi, AutoButtonColor = true, Text = word, TextColor3 = col:Lerp(WHITE, 0.3), FontFace = F.display, TextSize = 12, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = Z + 5 }, chips)
			Kit.corner(b, 6)
			local st = Kit.stroke(b, C.stroke, 1, 0.5)
			b.Activated:Connect(function()
				card.go(id)
			end)
			card.chips[id] = { button = b, stroke = st }
		end
		card.go = function(id: string)
			if id == "sub" then
				local c = classOfView()
				if not c then
					return
				end
				if not who().sub then
					openChooser()
					return
				end
				showTree = c
				card.onBoard = true
				sky.homeBoard()
				-- (the next step of the way if it is on this tree, else a star you can learn, else its first)
				local first = if card.best and P.nodes[card.best].board then card.best else nil
				if not first then
					local fallback = nil
					for sid, s in sky.stars do
						if s.node.board then
							if s.state == "open" and (first == nil or sid < first) then
								first = sid
							elseif s.node.row == 1 and s.node.branch == 1 then
								fallback = sid
							end
						end
					end
					first = first or fallback
				end
				if first then
					sky.focus(first)
				end
				return
			end
			card.onBoard = false
			showTree = id
			sky.home(id)
			sky.focus(P.trees[id].root)
		end
		-- FIND: by type (attack, defence, movement, ultimate) and by a word
		local find = make("Frame", { Name = "Find", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 3, ZIndex = Z + 4 }, box)
		Kit.list(find, 4)
		local types = make("Frame", { Name = "Types", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, if narrow then 44 else 28), LayoutOrder = 1, ZIndex = Z + 4 }, find)
		make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalFlex = Enum.UIFlexAlignment.Fill }, types)
		card.types = {}
		local TYPE_CHIPS = { { "all", "ALL" }, { "attack", "ATTACK" }, { "defence", "DEFENSE" }, { "movement", "MOVE" }, { "ultimate", "ULTI" } }
		for i, t in TYPE_CHIPS do
			local col = TYPE_COLOR[t[1]] or C.mana
			local b = make("TextButton", { Name = "Type_" .. t[1], LayoutOrder = i, Size = UDim2.new(0.2, -3, 1, 0), BackgroundColor3 = C.panelHi, AutoButtonColor = true, Text = t[2], TextColor3 = col:Lerp(WHITE, 0.35), FontFace = F.display, TextSize = 12, ZIndex = Z + 5 }, types)
			Kit.corner(b, 6)
			local st = Kit.stroke(b, C.stroke, 1, 0.5)
			b.Activated:Connect(function()
				pickType = if t[1] == "all" then nil else t[1]
				paintSky()
				paintCard()
			end)
			card.types[t[1]] = { button = b, stroke = st }
		end
		local search = make("TextBox", { Name = "Search", LayoutOrder = 2, Size = UDim2.new(1, 0, 0, if narrow then 44 else 30), BackgroundColor3 = C.panel, Text = query, PlaceholderText = "Search stars (try: speed, guard, fire)", PlaceholderColor3 = C.faint, TextColor3 = C.text, FontFace = F.uiMedium, TextSize = 13, ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = Z + 5 }, find)
		Kit.corner(search, 6)
		Kit.stroke(search, C.stroke, 1, 0.3)
		Kit.padding(search, 0, 8, 0, 8)
		connect(search:GetPropertyChangedSignal("Text"), function()
			local q = string.lower(search.Text or "")
			if q ~= query then
				query = q
				if sky.stars then
					paintSky()
					paintCard()
				end
			end
		end)
		card.found = make("Frame", { Name = "Found", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 3, Visible = false, ZIndex = Z + 4 }, find)
		Kit.list(card.found, 3)
		card.name = Kit.label(box, { Name = "StarName", Text = "", FontFace = F.display, TextSize = if narrow then 17 else 22, TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 22), LayoutOrder = 4, ZIndex = Z + 4 })
		card.kind = Kit.label(box, { Name = "StarKind", Text = "", RichText = true, FontFace = F.uiBold, TextSize = 12, TextColor3 = C.sub, TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 5, ZIndex = Z + 4 })
		card.desc = Kit.label(box, { Name = "StarDoes", Text = "", FontFace = F.uiMedium, TextSize = 13, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 18), TextColor3 = C.text, LayoutOrder = 6, ZIndex = Z + 4 })
		card.status = Kit.label(box, { Name = "StarStatus", Text = "", FontFace = F.uiBold, TextSize = 12, TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 16), TextColor3 = C.sub, LayoutOrder = 7, ZIndex = Z + 4 })
		card.chart = make("TextButton", { Name = "Chart", LayoutOrder = 8, Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = C.mana, AutoButtonColor = true, Text = "LEARN", TextColor3 = C.ink, FontFace = F.display, TextSize = 14, ZIndex = Z + 4 }, box)
		Kit.corner(card.chart, 6)
		card.chart.Activated:Connect(chartFocused)
		-- the constellation shown: its count, and the way to release it
		card.tree = Kit.label(box, { Name = "TreeLine", Text = "", RichText = true, FontFace = F.uiBold, TextSize = 12, TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 16), TextColor3 = C.sub, LayoutOrder = 9, ZIndex = Z + 4 })
		card.blurb = Kit.label(box, { Name = "TreeBlurb", Text = "", FontFace = F.serif, TextSize = 12, TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 16), TextColor3 = C.faint, LayoutOrder = 10, ZIndex = Z + 4 })
		local rel = make("Frame", { Name = "Release", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 34), LayoutOrder = 11, ZIndex = Z + 4 }, box)
		Kit.list(rel, 6, true)
		card.armed = nil
		local function release(pay: string)
			if card.armed ~= pay then
				card.armed = pay
				paintCard()
				return
			end
			card.armed = nil
			local hadSub = who().sub
			local res = call("hwProgRelease", { tree = showTree, pay = pay })
			if res and res.ok and res.prog then
				view = res.prog
				changed(view)
				toast(res.toast or "Reset. Your points are back.", C.mana)
				paintHeader()
				if who().sub ~= hadSub then
					-- (the subclass went back with the class's tree: its own tree isn't drawn now)
					focus = nil
					setTab("sky")
					return
				end
				paintSky()
			elseif res and res.error then
				toast(res.error, C.bad)
			end
			paintCard()
		end
		card.payShards = make("TextButton", { Name = "ReleaseShards", LayoutOrder = 1, Size = UDim2.new(0.5, -3, 1, 0), BackgroundColor3 = C.panelHi, AutoButtonColor = true, Text = "", TextColor3 = C.manaHi, FontFace = F.display, TextSize = 12, TextWrapped = true, ZIndex = Z + 5 }, rel)
		Kit.corner(card.payShards, 6)
		Kit.stroke(card.payShards, C.mana, 1, 0.4)
		card.payMoney = make("TextButton", { Name = "ReleaseMoney", LayoutOrder = 2, Size = UDim2.new(0.5, -3, 1, 0), BackgroundColor3 = C.panelHi, AutoButtonColor = true, Text = "", TextColor3 = C.accentHi, FontFace = F.display, TextSize = 12, TextWrapped = true, ZIndex = Z + 5 }, rel)
		Kit.corner(card.payMoney, 6)
		Kit.stroke(card.payMoney, C.mana, 1, 0.4)
		card.payShards.Activated:Connect(function()
			release("shards")
		end)
		card.payMoney.Activated:Connect(function()
			release("money")
		end)
		card.release = rel
		card.givesHead = Kit.label(box, { Name = "GivesHead", Text = "WHAT YOUR STARS GIVE", FontFace = F.display, TextSize = 12, TextColor3 = C.manaHi, LayoutOrder = 12, ZIndex = Z + 4 })
		card.gives = Kit.label(box, { Name = "Gives", Text = "", FontFace = F.uiMedium, TextSize = 12, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 16), TextColor3 = C.good, LayoutOrder = 13, ZIndex = Z + 4 })
	end
	-- the best star to learn now: the first step of the way to your next keystone if you can
	-- take it, else one you can learn in your class's sky, then the Gate's, the cheapest first
	local function bestStar(): string?
		local first = sky.path and sky.path.path and sky.path.path[1]
		if first and sky.stars and sky.stars[first] and sky.stars[first].state == "open" then
			return first
		end
		local best, bestRank, bestCost = nil, math.huge, math.huge
		for id, s in sky.stars or {} do
			local n = s.node
			if s.state == "open" and not n.subclass then
				local rank = if n.tree == view.classKey then 0 else 1
				if rank < bestRank or (rank == bestRank and n.cost < bestCost) or (rank == bestRank and n.cost == bestCost and best ~= nil and id < best) then
					best, bestRank, bestCost = id, rank, n.cost
				end
			end
		end
		return best
	end
	local function paintNext()
		if not card.nextLine then
			return
		end
		local avail = view.available or 0
		card.pointsBig.Text = tostring(avail)
		card.pointsBig.TextColor3 = if avail > 0 then C.accentHi else C.faint
		card.pointsWord.Text = if avail > 0
			then string.format("<b>POINT%s TO SPEND</b>\nYou get one each Hunter Level.", if avail == 1 then "" else "S")
			else string.format("<b>NO POINTS RIGHT NOW</b>\n%s XP to your next one.", fmt(math.max(0, (view.need or 0) - (view.into or 0))))
		local best = bestStar()
		card.best = best
		card.step = nil
		for id, s in sky.stars or {} do
			if id == best then
				s.halo.Visible = true
				s.halo.BackgroundColor3 = C.mana
				s.halo.BackgroundTransparency = 0.55
			elseif s.state ~= "charted" and not (pickType ~= nil or query ~= "") then
				s.halo.Visible = false
			end
		end
		-- the way to the next keystone, in words
		local path = sky.path
		if path and #path.path > 0 and P.nodes[path.goal] then
			local goal = P.nodes[path.goal]
			card.pathLine.Text = string.format("Blue line: the way to <font color=\"#%s\">%s</font> (keystone). %d star%s, %d point%s.", Kit.hex(C.accentHi), esc(goal.name), #path.path, if #path.path == 1 then "" else "s", path.cost, if path.cost == 1 then "" else "s")
			card.pathLine.Visible = true
		else
			card.pathLine.Text = ""
			card.pathLine.Visible = false
		end
		local class = classOfView()
		local okChoose = false
		if class and not who().sub then
			okChoose = canChoose()
		end
		if okChoose then
			-- THE STEP: choose a subclass (all to look at, one to keep)
			card.step = "choose"
			card.nextLine.Text = string.format("<font color=\"#%s\">Choose your subclass.</font> Look at all of them first. It gives you new moves and a tree of your own.", Kit.hex(C.accentHi))
			card.nextGo.Visible = true
			card.nextGo.Text = "CHOOSE YOUR SUBCLASS"
		elseif best then
			local n = P.nodes[best]
			card.nextLine.Text = string.format("Learn <font color=\"#%s\">%s</font> (%d point%s). %s", Kit.hex(C.accentHi), esc(n.name), n.cost, if n.cost == 1 then "" else "s", esc(n.desc))
			card.nextGo.Visible = true
			card.nextGo.Text = if focus == best then (if armed == best then "TAP AGAIN TO CONFIRM" else string.format("LEARN  ·  %d POINT%s", n.cost, if n.cost == 1 then "" else "S")) else "SHOW ME"
		elseif avail <= 0 then
			local need = math.max(0, (view.need or 0) - (view.into or 0))
			card.nextLine.Text = if need > 0
				then string.format("Earn a point: you get one each Hunter Level. %s XP to the next.", fmt(need))
				else "Earn points from Hunter Levels and titles."
			card.nextGo.Visible = false
		else
			card.nextLine.Text = "Choose the first star near the center, then follow its lines."
			card.nextGo.Visible = false
		end
		if class and not who().sub and not okChoose then
			local lv = view.level or 1
			card.pathLine.Text = (if card.pathLine.Text ~= "" then card.pathLine.Text .. "\n" else "") .. (if lv < 12 then "Your subclass opens at Hunter Level 12. Tap SUBCLASS to look at the three." else "Save 4 points to choose your subclass. Tap SUBCLASS to look at the three.")
			card.pathLine.Visible = true
		end
	end
	-- what the type chip and the search found: up to six, the ones you can learn first
	local function paintFound()
		for _, c in card.found:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		local filtering = pickType ~= nil or query ~= ""
		card.found.Visible = filtering
		if not filtering then
			return
		end
		local rows = {}
		for id, s in sky.stars or {} do
			if s.match and s.state ~= "charted" then
				table.insert(rows, { id = id, s = s })
			end
		end
		local ORDER = { open = 0, near = 1, far = 2, other = 3 }
		table.sort(rows, function(a, b)
			local oa, ob = ORDER[a.s.state] or 3, ORDER[b.s.state] or 3
			if oa ~= ob then
				return oa < ob
			end
			if a.s.node.cost ~= b.s.node.cost then
				return a.s.node.cost < b.s.node.cost
			end
			return a.id < b.id
		end)
		Kit.label(card.found, { Name = "FoundCount", Text = if #rows == 0 then "Nothing left to learn matches that." else string.format("%d to learn match%s. The rest are dimmed.", #rows, if #rows == 1 then "es" else ""), FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.sub, TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 14), LayoutOrder = 0, ZIndex = Z + 5 })
		for i, r in rows do
			if i > 6 then
				break
			end
			local n = r.s.node
			local col = TYPE_COLOR[r.s.type] or C.mana
			local b = make("TextButton", { Name = "Found_" .. r.id, LayoutOrder = i, Size = UDim2.new(1, 0, 0, if narrow then 44 else 30), BackgroundColor3 = C.panelHi, AutoButtonColor = true, RichText = true, Text = string.format("%s  <font color=\"#%s\">%s · %d pt%s</font>", esc(n.name), Kit.hex(col:Lerp(WHITE, 0.3)), string.lower(TYPE_WORD[r.s.type] or ""), n.cost, if r.s.state == "open" then " · can learn" else ""), TextColor3 = C.text, FontFace = F.uiBold, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = Z + 5 }, card.found)
			Kit.corner(b, 6)
			Kit.padding(b, 0, 8, 0, 8)
			b.Activated:Connect(function()
				sky.show(r.id)
			end)
		end
	end
	paintCard = function()
		paintNext()
		paintFound()
		local ctx = who()
		for id, c in card.chips do
			local on = if id == "sub" then (card.onBoard == true and ctx.sub ~= nil) else (id == showTree and not (card.onBoard and ctx.sub))
			c.stroke.Transparency = if on then 0 else 0.5
			c.stroke.Color = if on then C.accent else C.stroke
			c.button.BackgroundColor3 = if on then C.accentLo else C.panelHi
		end
		if card.chips.sub then
			local s = ctx.sub and Sub.byId[ctx.sub]
			card.chips.sub.button.Text = if s then string.upper(s.name) else "SUBCLASS"
		end
		for id, c in card.types do
			local on = (pickType or "all") == id
			c.stroke.Transparency = if on then 0 else 0.6
			c.stroke.Color = if on then C.accent else C.stroke
			c.button.BackgroundColor3 = if on then C.accentLo else C.panelHi
		end
		local id = focus
		local n = id and P.nodes[id]
		if n then
			card.onBoard = n.board ~= nil
			local col = treeColor(n.tree)
			local state, why = stateOfStar(id :: string)
			local kind = Filter.starType(n)
			card.name.Text = n.name
			card.name.TextColor3 = col:Lerp(WHITE, 0.4)
			card.kind.Text = string.format("%s  ·  <font color=\"#%s\">%s</font>  ·  %d POINT%s%s", KIND_WORD[n.kind] or "STAR", Kit.hex(TYPE_COLOR[kind] or C.mana), TYPE_WORD[kind] or "", n.cost, if n.cost == 1 then "" else "S", if n.branchName then "  ·  " .. string.upper(n.branchName) .. " BRANCH" elseif n.crown then "  ·  " .. (TIER_MARK[n.upTier] or "") .. " CROWN" else "")
			card.desc.Text = n.desc
			card.status.Text = if state == "charted" then "Learned"
				elseif state == "open" then (if costly(n) then (if n.subclass then "Ready. A subclass stays until you release this tree." else "Ready. This one costs a lot: tap twice.") else "Ready to learn")
				else (if why and why ~= "" then "Needs: " .. why else "")
			card.status.TextColor3 = if state == "charted" then C.good elseif state == "open" then C.accentHi else C.sub
			-- (the star picked for you: LEARN is on the box above already, one button for one thing)
			card.chart.Visible = state == "open" and not (card.nextGo.Visible and card.step ~= "choose" and id == card.best)
			card.chart.Text = if armed == id then "TAP AGAIN TO CONFIRM  ·  " .. n.cost .. " POINTS" else string.format("LEARN  ·  %d POINT%s", n.cost, if n.cost == 1 then "" else "S")
			card.chart.BackgroundColor3 = if armed == id then C.good else C.mana
		else
			card.name.Text = "Choose a star"
			card.name.TextColor3 = C.text
			card.kind.Text = ""
			card.desc.Text = "Each star makes you stronger. You get one point each Hunter Level, and more from titles. Start at the first star, then follow the lines."
			card.status.Text = ""
			card.chart.Visible = false
		end
		local tree = P.trees[showTree]
		local r = rec()
		local charted = 0
		local mine = 0
		for _, sid in tree.nodes do
			if Filter.starFits(P.nodes[sid], ctx) then
				mine += 1
				if P.has(r, sid) then
					charted += 1
				end
			end
		end
		local spent = P.spent(r, showTree)
		card.tree.Text = string.format("<font color=\"#%s\">%s</font>  ·  %d of %d learned  ·  %d point%s spent", Kit.hex(treeColor(showTree)), string.upper(tree.name), charted, mine, spent, if spent == 1 then "" else "s")
		-- (what the drawing in the sky looks like is there to see; only what is still to come is worth a line)
		card.blurb.Text = if ctx.sub and showTree == ctx.class then "Each class upgrade (the S+, SS+ and SSS+ trials) adds new stars to your subclass." else ""
		card.blurb.Visible = card.blurb.Text ~= ""
		local cost = (view.respec and view.respec[showTree]) or (if spent > 0 then P.respecCost(r, showTree) else nil)
		card.release.Visible = cost ~= nil and spent > 0
		-- everything charted for this life (the Gate and its class) and the title worn, summed
		local okB, B, modsNow = pcall(P.bonuses, r, view.classKey or "none")
		-- (only what is there: a sum of nothing isn't a line)
		local some = {}
		for k, v in (if okB then B else {}) do
			if type(v) == "number" and math.abs(v) > 1e-9 then
				some[k] = v
			elseif type(v) == "table" then
				local t, any = {}, false
				for sub, x in v do
					if type(x) == "number" and math.abs(x) > 1e-9 then
						t[sub], any = x, true
					end
				end
				if any then
					some[k] = t
				end
			end
		end
		local lines = if okB then P.effectLines(some, modsNow) else {}
		card.gives.Text = if #lines > 0 then "· " .. table.concat(lines, "\n· ") else "Nothing yet. Learn a star."
		card.gives.TextColor3 = if #lines > 0 then C.good else C.faint
		if cost then
			card.payShards.Text = if card.armed == "shards" then "PRESS AGAIN TO RESET" else string.format("RESET · %d SHARDS", cost.shards)
			card.payMoney.Text = if card.armed == "money" then "PRESS AGAIN TO RESET" else string.format("RESET · %dM WON", cost.money)
		end
	end

	-- ── MOVES (and their mastery) ────────────────────────────────────────────
	-- Every move that fits this Hunter, and none that doesn't (Hunter/SkillFilter: their class,
	-- their subclass, the weapon in hand, the schools their class casts): the ones on the bar
	-- first, then the ones they've used (with their mastery), then the rest they can use, then
	-- what is still locked and why. A type chip and a search box narrow it.
	local barInfo: any = nil
	local function buildMastery(parent: Instance)
		local ctx = who()
		local r = rec()
		-- (what the server says is unlocked and locked, already filtered; else the same rule here)
		if barInfo == nil then
			barInfo = false
			local okCall, res = pcall(call, "hwSkillBar")
			if okCall and type(res) == "table" and type(res.bar) == "table" and type(res.bar.unlocked) == "table" then
				barInfo = res.bar
			end
		end
		local topH = if narrow then 92 else 34
		local top = make("Frame", { Name = "MoveFind", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, topH), ZIndex = Z + 3 }, parent)
		local types = make("Frame", { Name = "Types", BackgroundTransparency = 1, Size = if narrow then UDim2.new(1, 0, 0, 44) else UDim2.new(0.55, -6, 0, 30), ZIndex = Z + 4 }, top)
		make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalFlex = Enum.UIFlexAlignment.Fill }, types)
		local typeUi: { [string]: any } = {}
		local fill: () -> ()
		for i, t in { { "all", "ALL" }, { "attack", "ATTACK" }, { "defence", "DEFENSE" }, { "movement", if narrow then "MOVE" else "MOVEMENT" }, { "ultimate", if narrow then "ULTI" else "ULTIMATE" } } do
			local col = TYPE_COLOR[t[1]] or C.mana
			local b = make("TextButton", { Name = "Type_" .. t[1], LayoutOrder = i, Size = UDim2.new(0.2, -4, 1, 0), BackgroundColor3 = C.panelHi, AutoButtonColor = true, Text = t[2], TextColor3 = col:Lerp(WHITE, 0.35), FontFace = F.display, TextSize = if narrow then 12 else 12, ZIndex = Z + 5 }, types)
			Kit.corner(b, 6)
			local st = Kit.stroke(b, C.stroke, 1, 0.5)
			b.Activated:Connect(function()
				pickType = if t[1] == "all" then nil else t[1]
				fill()
			end)
			typeUi[t[1]] = st
		end
		local search = make("TextBox", { Name = "Search", Position = if narrow then UDim2.fromOffset(0, 48) else UDim2.new(0.55, 0, 0, 0), Size = if narrow then UDim2.new(1, 0, 0, 44) else UDim2.new(0.45, 0, 0, 30), BackgroundColor3 = C.panel, Text = query, PlaceholderText = "Search moves (try: fire, dash, heal)", PlaceholderColor3 = C.faint, TextColor3 = C.text, FontFace = F.uiMedium, TextSize = 13, ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = Z + 5 }, top)
		Kit.corner(search, 6)
		Kit.stroke(search, C.stroke, 1, 0.3)
		Kit.padding(search, 0, 8, 0, 8)
		local list = make("ScrollingFrame", { Name = "MasteryList", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(0, topH + 4), Size = UDim2.new(1, 0, 1, -(topH + 4)), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 5, ScrollBarImageColor3 = C.strokeHi, ZIndex = Z + 3 }, parent)
		SharedKit.foot(list)
		Kit.list(list, 6)
		Kit.padding(list, 2, 8, 6, 2)
		-- (a move this Hunter has used still shows if it fits them: what was earned counts as held)
		local ctxUsed = { class = ctx.class, sub = ctx.sub, family = ctx.family, has = function(): boolean
			return true
		end }
		local MM = P.MASTERY
		fill = function()
			for _, c in list:GetChildren() do
				if c:IsA("GuiObject") then
					c:Destroy()
				end
			end
			for id, st in typeUi do
				local on = (pickType or "all") == id
				st.Transparency = if on then 0 else 0.6
				st.Thickness = if on then 2 else 1
			end
			local rows, seen = {}, {}
			local onBar: { [string]: string } = {}
			local function add(id: string, state: string, why: string?)
				local ab = Abilities.byId[id]
				if not ab or seen[id] then
					return
				end
				seen[id] = true
				local kind = Filter.typeOf(ab)
				if pickType and kind ~= pickType then
					return
				end
				if query ~= "" then
					local el = Abilities.ELEMENTS[ab.element]
					local hay = string.lower(ab.name .. " " .. (ab.desc or "") .. " " .. tostring(ab.group) .. " " .. ab.shape .. " " .. kind .. " " .. (if el then el.name else ""))
					if not string.find(hay, query, 1, true) then
						return
					end
				end
				table.insert(rows, { id = id, ab = ab, state = state, why = why, kind = kind, pts = r.mastery[id] or 0 })
			end
			for slot, id in view.bar or {} do
				if Abilities.byId[id] then
					onBar[id] = slot
				end
			end
			for id in onBar do
				add(id, "bar")
			end
			for id, pts in r.mastery do
				local ab = Abilities.byId[id]
				if not onBar[id] and ab and pts > 0 and Filter.fits(ab, ctxUsed) then
					add(id, "used")
				end
			end
			if type(barInfo) == "table" then
				for _, id in barInfo.unlocked or {} do
					add(id, "ready")
				end
				for id, why in barInfo.locked or {} do
					add(id, "locked", why)
				end
			elseif ctx.class then
				for _, ab in Filter.list(ctx, Abilities) do
					add(ab.id, "locked", if ab.unlock then "Learn its skill first" else Abilities.TIER_LETTER[ab.tier] .. "-rank")
				end
			end
			local STATE = { bar = 0, used = 1, ready = 2, locked = 3 }
			table.sort(rows, function(a, b)
				if STATE[a.state] ~= STATE[b.state] then
					return STATE[a.state] < STATE[b.state]
				end
				if a.state == "bar" then
					return SLOT_ORDER[onBar[a.id]] < SLOT_ORDER[onBar[b.id]]
				end
				if a.state == "used" and a.pts ~= b.pts then
					return a.pts > b.pts
				end
				if a.ab.tier ~= b.ab.tier then
					if a.state == "locked" then
						return a.ab.tier < b.ab.tier
					end
					return a.ab.tier > b.ab.tier
				end
				return a.id < b.id
			end)
			Kit.label(list, { Name = "About", Text = string.format("Your moves%s. Use one in fights to master it: at III it learns something new, at V it awakens, at VIII combos bring it back sooner.", if ctx.class then " (" .. string.upper(P.trees[ctx.class].title) .. (if ctx.sub and Sub.byId[ctx.sub] then ", " .. string.upper(Sub.byId[ctx.sub].name) else "") .. ")" else ""), FontFace = F.uiMedium, TextSize = if narrow then 12 else 12, TextColor3 = C.sub, TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 0, ZIndex = Z + 4 })
			if #rows == 0 then
				if pickType or query ~= "" then
					SharedKit.empty(list, "No move of yours matches that.", 1, { "Show every move", function()
						pickType, query = nil, ""
						search.Text = ""
						fill()
					end })
				else
					SharedKit.empty(list, "Your moves go here. You get the first when you awaken.", 1, nil, "moves")
				end
			end
			for i, row in rows do
				if i > 80 then
					break
				end
				local id, ab = row.id, row.ab
				local pts = row.pts
				local rank, into, need = P.masteryProgress(pts)
				local awakened = rank >= MM.awaken
				local mastered = rank >= MM.ranks
				local locked = row.state == "locked"
				local c = Abilities.colorOf(ab.element, "core")
				local col = Color3.fromRGB(c[1], c[2], c[3])
				local rowH = if narrow then 106 else 70
				local rowF = make("Frame", { Name = "Move_" .. id, LayoutOrder = i, Size = UDim2.new(1, 0, 0, rowH), BackgroundColor3 = if awakened then C.panelHi:Lerp(C.mana, 0.12) else C.panelHi, BackgroundTransparency = if locked then 0.4 else 0, ZIndex = Z + 4 }, list)
				Kit.corner(rowF, 7)
				Kit.stroke(rowF, C.mana, 1, if awakened then 0.4 else 1)
				make("Frame", { Name = "Element", Size = UDim2.new(0, 4, 1, -10), Position = UDim2.fromOffset(5, 5), BackgroundColor3 = col, BorderSizePixel = 0, ZIndex = Z + 5 }, rowF)
				local name = if awakened then (P.evolvedName(id) or ab.name) else ab.name
				local slot = onBar[id]
				-- (the slot only where it isn't the same word as the kind: ULTIMATE was said twice)
				local kindWord = TYPE_WORD[row.kind] or ""
				local slotWord = string.upper((Abilities.SLOT_INFO[ab.slot] and Abilities.SLOT_INFO[ab.slot].name) or tostring(ab.slot))
				local tag = string.format("%s%s  ·  %s-TIER%s", if slot then (if narrow then "ON YOUR BAR  ·  " else "ON YOUR BAR [" .. slot .. "]  ·  ") else "", kindWord, Abilities.TIER_LETTER[ab.tier] or "?", if slotWord ~= kindWord then "  ·  " .. slotWord else "")
				Kit.label(rowF, { Name = "Name", Text = name, FontFace = F.display, TextSize = if narrow then 14 else 17, TextColor3 = if awakened then C.accentHi elseif locked then C.sub else C.text, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(16, 6), Size = UDim2.new(1, if narrow then -24 else -250, 0, 20), ZIndex = Z + 5 })
				Kit.label(rowF, { Name = "Tag", Text = tag, FontFace = F.uiBold, TextSize = 12, TextColor3 = (TYPE_COLOR[row.kind] or col):Lerp(WHITE, 0.4), TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(16, 26), Size = UDim2.new(1, if narrow then -24 else -250, 0, 15), ZIndex = Z + 5 })
				local next = if locked then "Locked: " .. tostring(row.why or "not yet") .. "."
					elseif mastered then string.format("Mastered: %s at its best. A combo brings it back a third sooner.", ab.name)
					elseif awakened then string.format("Awakened from %s: half again as big, stronger. %s", ab.name, if rank >= Abilities.SkillKit.ENCORE_AT then "A combo brings it back a third sooner." else "At VIII a combo brings it back a third sooner.")
					elseif row.state == "ready" then (if input == "touch" or narrow then "Ready. Put it on your bar in the city, under SKILLS." else "Ready. Put it on your bar in the city: press K.")
					else (function(): string
						-- (what III teaches it: Hunter/SkillKit.TWISTS)
						local t = Abilities.SkillKit.TWISTS[ab.kind]
						local learns = t and not (t.only and ab.shape ~= t.only) and t.line or nil
						local into_ = string.format("Awakens at V into %s.", P.evolvedName(id) or (ab.name .. " Awakened"))
						return if learns then (if rank >= Abilities.SkillKit.TWIST_AT then learns .. " " else "At III: " .. string.lower(string.sub(learns, 1, 1)) .. string.sub(learns, 2) .. " ") .. into_ else into_
					end)()
				Kit.label(rowF, { Name = "Next", Text = next, FontFace = F.serif, TextSize = 12, TextColor3 = if locked then C.warn else C.sub, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(16, 44), Size = UDim2.new(1, if narrow then -24 else -250, 0, if narrow then 30 else 16), ZIndex = Z + 5 })
				-- the five marks and the bar to the next
				local right = make("Frame", { Name = "Rank", BackgroundTransparency = 1, AnchorPoint = if narrow then Vector2.new(0, 1) else Vector2.new(1, 0.5), Position = if narrow then UDim2.new(0, 16, 1, -6) else UDim2.new(1, -12, 0.5, 0), Size = if narrow then UDim2.new(1, -28, 0, 22) else UDim2.fromOffset(220, 46), ZIndex = Z + 5 }, rowF)
				local marks = make("Frame", { Name = "Marks", BackgroundTransparency = 1, Size = if narrow then UDim2.fromOffset(146, 20) else UDim2.new(1, 0, 0, 20), ZIndex = Z + 5 }, right)
				Kit.list(marks, 4, true)
				-- (five marks: I to V, then VI to X once it has awakened)
				local from = if rank > MM.awaken then MM.awaken else 0
				for k = from + 1, from + MM.awaken do
					local lit = k <= rank
					local m = make("TextLabel", { Name = "Mark", LayoutOrder = k, Size = UDim2.fromOffset(if narrow then 26 else 34, 18), BackgroundColor3 = if lit then (if awakened then C.mana else col) else C.panelLo, BackgroundTransparency = if lit then 0.1 else 0.3, Text = ROMAN[k] or "", TextColor3 = if lit then C.ink else C.faint, FontFace = F.display, TextSize = 12, ZIndex = Z + 6 }, marks)
					Kit.corner(m, 4)
				end
				local barBack = make("Frame", { Name = "Progress", BackgroundColor3 = C.panelLo, BorderSizePixel = 0, AnchorPoint = if narrow then Vector2.new(1, 0.5) else Vector2.new(0, 0), Position = if narrow then UDim2.new(1, 0, 0.5, 0) else UDim2.fromOffset(0, 26), Size = if narrow then UDim2.new(1, -154, 0, 16) else UDim2.new(1, 0, 0, 16), ClipsDescendants = true, ZIndex = Z + 5 }, right)
				Kit.corner(barBack, 4)
				make("Frame", { Name = "Fill", BackgroundColor3 = if awakened then C.mana else col, BorderSizePixel = 0, Size = UDim2.fromScale(if mastered then 1 else math.clamp(into / math.max(1, need), 0, 1), 1), ZIndex = Z + 6 }, barBack)
				Kit.label(barBack, { Name = "Text", Text = if mastered then "MASTERED" elseif locked then "LOCKED" elseif rank == MM.awaken and into < 1 then "AWAKENED" else string.format("%s / %s TO %s", fmt(math.floor(into)), fmt(need), ROMAN[rank + 1] or ""), FontFace = F.display, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.4, Size = UDim2.fromScale(1, 1), ZIndex = Z + 7 })
			end
		end
		connect(search:GetPropertyChangedSignal("Text"), function()
			local q = string.lower(search.Text or "")
			if q ~= query then
				query = q
				if tab == "mastery" and list.Parent then
					fill()
				end
			end
		end)
		fill()
		return list
	end

	-- ── TITLES ───────────────────────────────────────────────────────────────
	-- what is on a title's seal: how many it asks for (when that is the point of it), or what it is about
	local ABOUT = { { "kill", "faction.blade" }, { "slay", "faction.blade" }, { "help", "act.heal" }, { "civil", "act.heal" }, { "crystal", "cur.light" }, { "cache", "act.key" }, { "watch", "act.gate" }, { "gate", "act.gate" }, { "break", "act.shield" }, { "boss", "misc.skull" }, { "red_", "act.gate" }, { "respond", "act.run" }, { "event", "act.flag" }, { "life", "act.leaf" }, { "level", "act.star" }, { "duel", "misc.fight" } }
	local function titleSeal(t: any): any
		local need, keys = nil, 0
		for _, v in t.need or {} do
			need, keys = v, keys + 1
		end
		if keys == 1 and type(need) == "number" and need >= 5 then
			return { text = if need >= 1000 then string.format("%gK", math.floor(need / 100) / 10) else tostring(need) }
		end
		for _, a in ABOUT do
			if string.find(t.id, a[1], 1, true) then
				return { icon = a[2] }
			end
		end
		return { icon = "act.medal" }
	end
	local function buildTitles(parent: Instance)
		local list = make("ScrollingFrame", { Name = "TitleList", BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 5, ScrollBarImageColor3 = C.strokeHi, ZIndex = Z + 3 }, parent)
		SharedKit.foot(list)
		Kit.padding(list, 2, 8, 6, 2)
		-- (two beside each other only where both have room for their words)
		local one = narrow or (require(script.Parent:WaitForChild("Kit")) :: any).sizeOf(parent).X < 900
		make("UIGridLayout", { CellSize = if one then UDim2.new(1, 0, 0, 118) else UDim2.new(0.5, -5, 0, 92), CellPadding = UDim2.fromOffset(10, 8), SortOrder = Enum.SortOrder.LayoutOrder }, list)
		local r = rec()
		local factsNow = view.facts or {}
		local rows = {}
		for _, t in P.TITLES do
			local earned = r.titles[t.id] ~= nil
			local have, need = P.titleProgress(t, factsNow)
			table.insert(rows, { t = t, earned = earned, worn = r.title == t.id, share = if earned then 1 else have / math.max(1, need), have = have, need = need })
		end
		table.sort(rows, function(a, b)
			if a.worn ~= b.worn then
				return a.worn
			end
			if a.earned ~= b.earned then
				return a.earned
			end
			if a.share ~= b.share then
				return a.share > b.share
			end
			return a.t.order < b.t.order
		end)
		local count = 0
		for _, row in rows do
			if row.earned then
				count += 1
			end
		end
		-- (the ones you have, then the closest few; the rest when asked)
		local shown = 0
		for i, row in rows do
			local t = row.t
			if not row.earned then
				if shown >= 12 and not allTitles then
					continue
				end
				shown += 1
			end
			local f = HunterUi.entry({
				parent = list, name = "Title_" .. t.id, order = i, on = row.earned, picked = row.worn, size = UDim2.fromScale(1, 1), zIndex = Z + 4, room = 128, tall = if one then 3 else true,
				seal = titleSeal(t), title = t.name, sub = t.how, foot = string.format("%s, +%d point%s", (string.gsub(t.desc, "%.$", "")), t.points, if t.points == 1 then "" else "s"),
			})
			if row.earned then
				local b = make("TextButton", { Name = "Wear", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(106, if narrow then 44 else 34), BackgroundColor3 = if row.worn then C.good else C.panel, AutoButtonColor = true, Text = if row.worn then "WORN" else "WEAR", TextColor3 = if row.worn then C.ink else C.accentHi, FontFace = F.display, TextSize = 13, ZIndex = Z + 6 }, f)
				Kit.corner(b, 6)
				Kit.stroke(b, if row.worn then C.good else C.mana, 1, 0.3)
				b.Activated:Connect(function()
					local res = call("hwProgTitle", { id = if row.worn then nil else t.id })
					if res and res.ok and res.prog then
						view = res.prog
						changed(view)
						paintHeader()
						setTab("titles")
					elseif res and res.error then
						toast(res.error, C.bad)
					end
				end)
			else
				local back = make("Frame", { Name = "Progress", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(106, 18), BackgroundColor3 = BLACK, BackgroundTransparency = 0.4, BorderSizePixel = 0, ClipsDescendants = true, ZIndex = Z + 5 }, f)
				Kit.corner(back, 4)
				make("Frame", { Name = "Fill", BackgroundColor3 = C.mana, BackgroundTransparency = 0.2, BorderSizePixel = 0, Size = UDim2.fromScale(math.clamp(row.share, 0, 1), 1), ZIndex = Z + 6 }, back)
				Kit.label(back, { Name = "Text", Text = string.format("%s / %s", fmt(row.have), fmt(row.need)), FontFace = F.display, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.4, Size = UDim2.fromScale(1, 1), ZIndex = Z + 7 })
			end
		end
		if not allTitles and #rows - count > shown then
			local b = HunterUi.more(list, 100000, #rows - count - shown, "to earn", function()
				allTitles = true
				setTab("titles")
			end)
			b.ZIndex = Z + 4
		end
		return list, count
	end

	-- ── ASCEND: the level ceiling, the moves the next rank opens, the ascendant stars ──
	local function buildAscend(parent: Instance)
		local list = make("ScrollingFrame", { Name = "AscendList", BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 5, ScrollBarImageColor3 = C.strokeHi, ZIndex = Z + 3 }, parent)
		SharedKit.foot(list)
		Kit.padding(list, 4, 8, 6, 2)
		Kit.list(list, 8)
		local r = rec()
		local lv = view.level or 1
		local rank = tonumber(view.rank) or 0
		local order = 0
		local function nextOrder(): number
			order += 1
			return order
		end
		local function note(name: string, text: string, color: Color3, size: number?)
			return Kit.label(list, { Name = name, LayoutOrder = nextOrder(), Text = text, FontFace = F.uiMedium, TextSize = size or (if narrow then 12 else 13), TextColor3 = color, TextWrapped = true, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = Z + 4 })
		end
		local function head(name: string, text: string)
			return Kit.label(list, { Name = name, LayoutOrder = nextOrder(), Text = text, FontFace = F.display, TextSize = if narrow then 13 else 14, TextColor3 = C.accentHi, TextWrapped = true, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = Z + 4 })
		end
		-- the ceiling
		head("CeilingHead", "YOUR LEVEL CEILING")
		local ceil = tonumber(view.ceiling) or P.ceilingOf(rank, view.leveler)
		if view.leveler then
			note("Ceiling", "You are the Leveler. You have no ceiling: every XP counts, all the way to Level " .. fmt(view.max or P.MAX_LEVEL) .. ".", C.good)
		else
			note("Ceiling", string.format("Your rank goes up to level %d. After that you get only a tenth of the XP. By rank: E 150, D 250, C 400, B 550, A 750, S 900.", ceil), if lv >= ceil then C.accentHi else C.sub)
		end
		-- the moves the next rank opens
		local classKey = view.classKey
		if classKey and classKey ~= "none" and rank >= 1 and rank < 6 then
			-- (the ultimates by name, a few of the rest: all of them are on the Moves page)
			local names, ults = {}, {}
			for _, ab in Abilities.list do
				if ab.class == classKey and ab.tier == rank + 1 and ab.unlock == nil then
					table.insert(if ab.slot == "G" then ults else names, ab.name)
				end
			end
			if #names + #ults > 0 then
				head("NextHead", string.format("AT %s-RANK  ·  %d NEW MOVES", Abilities.TIER_LETTER[rank + 1] or "", #names + #ults))
				if #ults > 0 then
					note("NextUlts", (if #ults == 1 then "Ultimate: " else "Ultimates: ") .. table.concat(ults, ", ") .. ".", C.text)
				end
				if #names > 0 then
					note("Next", table.concat(names, ", ", 1, math.min(6, #names)) .. (if #names > 6 then " and " .. (#names - 6) .. " more." else "."), C.sub)
				end
			end
		end
		-- the ascendant stars
		head("AscHead", "ASCENDANT STARS")
		note("AscAbout", string.format("From Level %d you can raise these, ten ranks each (%d points a rank). First learn %d skills of the same tree.", P.ASC_FROM, P.ASC_COST, P.ASC_SKY), C.sub)
		local function section(treeId: string)
			local tree = P.trees[treeId]
			if not tree then
				return
			end
			head("Tree_" .. treeId, string.upper(tree.name) .. (if treeId == "general" then "" else "  ·  YOUR CLASS"))
			for _, id in P.ASC_ORDER[treeId] or {} do
				local star = P.ascendant[id]
				local have = P.ascRank(r, id)
				local ok, why = P.canAscend(r, classKey or "none", id)
				local row = make("Frame", { Name = "Asc_" .. id, LayoutOrder = nextOrder(), Size = UDim2.new(1, 0, 0, if narrow then 76 else 58), BackgroundColor3 = if have > 0 then C.panelHi:Lerp(C.mana, 0.08) else C.panelLo, ZIndex = Z + 4 }, list)
				Kit.corner(row, 7)
				Kit.stroke(row, C.stroke, 1, 1)
				Kit.label(row, { Name = "Name", Text = string.upper(star.name), FontFace = F.display, TextSize = 14, TextColor3 = if have > 0 then C.accentHi else C.text, Position = UDim2.fromOffset(12, 6), Size = UDim2.new(1, -140, 0, 18), TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = Z + 5 })
				Kit.label(row, { Name = "Does", Text = star.desc, FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.sub, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(12, 25), Size = UDim2.new(1, -140, 0, if narrow then 46 else 28), ZIndex = Z + 5 })
				local right = make("Frame", { Name = "Right", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(118, if narrow then 62 else 46), ZIndex = Z + 5 }, row)
				Kit.label(right, { Name = "Rank", Text = string.format("RANK %s", if have > 0 then ROMAN[have] else "-"), FontFace = F.display, TextSize = 12, TextColor3 = if have > 0 then C.accentHi else C.faint, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 0, 16), ZIndex = Z + 6 })
				if have >= star.ranks then
					Kit.label(right, { Name = "Full", Text = "ALL RANKS", FontFace = F.uiBold, TextSize = 12, TextColor3 = C.good, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(0, 20), Size = UDim2.new(1, 0, 0, 22), ZIndex = Z + 6 })
				elseif ok then
					local b = make("TextButton", { Name = "Raise", Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, if narrow then 44 else 28), BackgroundColor3 = C.panel, AutoButtonColor = true, Text = "RAISE", TextColor3 = C.accentHi, FontFace = F.display, TextSize = 13, ZIndex = Z + 6 }, right)
					Kit.corner(b, 6)
					Kit.stroke(b, C.mana, 1, 0.3)
					b.Activated:Connect(function()
						local res = call("hwProgAscend", { star = id })
						if res and res.ok and res.prog then
							view = res.prog
							changed(view)
							paintHeader()
							setTab("ascend")
							if res.toast then
								toast(res.toast, C.good)
							end
						elseif res and res.error then
							toast(res.error, C.bad)
						end
					end)
				else
					Kit.label(right, { Name = "Needs", Text = tostring(why or ""), FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.faint, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 28), ZIndex = Z + 6 })
				end
			end
		end
		section("general")
		if classKey and classKey ~= "none" then
			section(classKey)
		end
		return list
	end

	-- ── THE BOUNTY BOARD: today's three (server/HunterLive/Progress: they pay when done) ──
	local function buildBounties(parent: Instance)
		local list = make("ScrollingFrame", { Name = "BountyList", BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 5, ScrollBarImageColor3 = C.strokeHi, ZIndex = Z + 3 }, parent)
		SharedKit.foot(list)
		Kit.padding(list, 4, 8, 6, 2)
		Kit.list(list, 10)
		-- (each a card: what it is at a glance, how far along, what it pays; then what those are for)
		local SIGN = { kills = { "misc.skull", Theme.tint.red }, elites = { "misc.star", Theme.tint.gold }, boss = { "act.trophy", Theme.tint.gold }, gates = { "act.gate", Theme.tint.blue }, crystals = { "crystal", Theme.tint.blue }, helped = { "act.heal", Theme.tint.green }, chests = { "act.key", Theme.tint.gold }, practice = { "act.dumbbell", Theme.tint.orange } }
		SharedKit.section(list, "Three bounties today", 0, "New ones every morning")
		local rows = view.bounties or {}
		if #rows == 0 then
			SharedKit.empty(list, "Three bounties a day go here. They come up while you walk the city.", 1, "gate", "bounties")
			return list
		end
		local items = {}
		for _, b in rows do
			local sign = SIGN[b.id] or { "act.medal", C.mana }
			local need = math.max(1, b.need or 1)
			table.insert(items, {
				id = b.id, title = tostring(b.name), line = tostring(b.how), icon = sign[1], thing = if sign[1] == "crystal" then { kind = "crystal", grade = 2 } else nil, tint = if b.done then C.good else sign[2], ring = if b.done then C.good else nil,
				tag = if b.done then { "Paid", C.good } else nil,
				bar = { math.clamp((b.have or 0) / need, 0, 1), if b.done then "Done" else string.format("%d of %d", b.have or 0, need), if b.done then C.good else nil },
				facts = { { "+" .. fmt(b.xp or 0) .. " XP", C.accentHi }, { "+" .. (b.shards or 0) .. " shards", Theme.tint.violet }, { "Money", C.gold } },
			})
		end
		SharedKit.deals(list, 1, items, { name = "Bounties", prefix = "Bounty_", cols = if narrow then 1 else math.min(3, #items), pic = 56 })
		SharedKit.section(list, "What they pay", 2)
		SharedKit.later(list, 3, {
			{ title = "XP", line = "Your Hunter level goes up. Every level is a skill point.", icon = "act.medal" },
			{ title = "Mana shards", line = "They take a star back, so you can spend its point again.", thing = { kind = "crystal", grade = 3 } },
			{ title = "Money", line = "The higher your rank, the more they pay.", icon = "act.shop" },
		})
		return list
	end

	-- ── the body, by tab ─────────────────────────────────────────────────────
	setTab = function(id: string)
		tab = id
		for k, t in tabBtns do
			local on = k == id
			t.button.TextColor3 = if on then C.text else C.sub
			t.line.Visible = on
		end
		if page then
			page:Destroy()
			page = nil
		end
		-- (the old page's pieces go; the sky's and the card's ways of working stay)
		sky.stars, sky.lines, sky.vp, sky.canvas = nil, nil, nil, nil
		card.order, card.chips, card.box, card.nextLine = nil, nil, nil, nil
		armed = nil
		local holder = make("Frame", { Name = "Page_" .. id, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = Z + 2 }, body)
		page = holder
		if id == "sky" then
			-- (only a tree that is this Hunter's: the Gate's, or their class's)
			if showTree ~= "general" and showTree ~= classOfView() then
				showTree = classOfView() or "general"
			end
			buildSky(holder)
			buildCard(holder)
			if narrow then
				sky.vp.Size = UDim2.new(1, 0, 0.56, 0)
				card.box.Position = UDim2.new(0, 0, 0.56, 8)
				card.box.Size = UDim2.new(1, 0, 0.44, -8)
			else
				sky.vp.Size = UDim2.new(1, -332, 1, 0)
				card.box.AnchorPoint = Vector2.new(1, 0)
				card.box.Position = UDim2.new(1, 0, 0, 0)
				card.box.Size = UDim2.new(0, 320, 1, 0)
			end
			paintSky()
			if sky.wantBoard and sky.board then
				-- (a subclass just chosen: its own tree, in view)
				sky.wantBoard = nil
				sky.opened = true
				sky.homeBoard()
			elseif not sky.opened then
				-- (first, the Gate's near side and the class's constellation together)
				sky.opened = true
				local tree = P.trees[showTree]
				local a = math.rad(tree.angle or 90)
				local r0 = if tree.angle then (if narrow then 25 else 18) else 0
				local x, y = sky.at(math.cos(a) * r0, math.sin(a) * r0)
				lookAt(x, y)
			else
				sky.home(showTree)
			end
			if focus and sky.stars[focus] then
				sky.focus(focus)
			else
				focus = nil
				-- (the first star you could learn, else the constellation's first)
				local tree = P.trees[showTree]
				for _, sid in tree.nodes do
					if sky.stars[sid] and sky.stars[sid].state == "open" and not P.nodes[sid].subclass then
						focus = sid
						break
					end
				end
				sky.focus(focus or tree.root)
			end
			if not ProgressionPanel.hintSeen() then
				ProgressionPanel.showHint(holder, Z + 20, input, narrow, call)
			end
			if input == "pad" and focus and sky.stars[focus] then
				pcall(function()
					GuiService.SelectedObject = sky.stars[focus :: string].button
				end)
			end
		elseif id == "mastery" then
			buildMastery(holder)
		elseif id == "ascend" then
			buildAscend(holder)
		elseif id == "build" then
			-- (stats, build points, requirements and the three builds: client/UI/BuildPanel)
			require(script.Parent:WaitForChild("BuildPanel")).page(holder, { call = call, toast = toast, narrow = narrow, z = Z + 3 })
		elseif id == "bounties" then
			buildBounties(holder)
		else
			buildTitles(holder)
		end
	end

	-- what the server says while it is open
	self.receive = function(msg: any)
		if type(msg.view) == "table" then
			view = msg.view
			paintHeader()
			setTab(tab)
			return
		end
		if type(msg.bounties) == "table" then
			view.bounties = msg.bounties
			if tab == "bounties" then
				setTab("bounties")
			end
		end
		for _, k in { "level", "xp", "into", "need", "available", "shards", "ceiling" } do
			if msg[k] ~= nil then
				view[k] = msg[k]
			end
		end
		view.state = view.state or {}
		if msg.xp then
			view.state.xp = msg.xp
		end
		if msg.shards then
			view.state.shards = msg.shards
		end
		if type(msg.mastery) == "table" and msg.mastery.id then
			view.state.mastery = view.state.mastery or {}
			view.state.mastery[msg.mastery.id] = msg.mastery.pts
		end
		if type(msg.titles) == "table" then
			view.state.titles = view.state.titles or {}
			for _, id in msg.titles do
				view.state.titles[id] = view.state.titles[id] or 1
			end
			if msg.title then
				view.state.title = msg.title
			end
		end
		paintHeader()
		if tab == "sky" and sky.stars and (msg.levelUp or msg.titles) then
			paintSky()
			paintCard()
		end
	end

	-- ── input: the mouse and a finger drag and zoom the sky; a controller has its own buttons ──
	local drag: any = nil
	local pinchFrom: number? = nil
	local padPan = Vector2.zero
	connect(UserInputService.InputBegan, function(inp: any, processed: boolean)
		if current ~= self then
			return
		end
		local key = inp.KeyCode
		if (key == Enum.KeyCode.Backspace and not processed) or key == Enum.KeyCode.J or key == Enum.KeyCode.ButtonB or key == Enum.KeyCode.ButtonSelect then
			ProgressionPanel.close()
		elseif key == Enum.KeyCode.ButtonX and tab == "sky" then
			chartFocused()
		elseif key == Enum.KeyCode.ButtonY then
			setTab(if tab == "sky" then "build" elseif tab == "build" then "mastery" elseif tab == "mastery" then "titles" elseif tab == "titles" then "ascend" elseif tab == "ascend" then "bounties" else "sky")
		elseif (key == Enum.KeyCode.ButtonL1 or key == Enum.KeyCode.ButtonR1) and tab == "sky" and card.order then
			local at = if card.onBoard and table.find(card.order, "sub") then "sub" else showTree
			local i = table.find(card.order, at) or 1
			i = (i + (if key == Enum.KeyCode.ButtonR1 then 1 else -1) - 1) % #card.order + 1
			card.go(card.order[i])
			pcall(function()
				if focus and sky.stars[focus] then
					GuiService.SelectedObject = sky.stars[focus].button
				end
			end)
		end
		local _ = processed
	end)
	connect(UserInputService.InputChanged, function(inp: any)
		if current ~= self or tab ~= "sky" or not sky.vp then
			return
		end
		local t = inp.UserInputType
		if t == Enum.UserInputType.MouseWheel then
			-- (only over the sky)
			local ok, inside = pcall(function()
				local p, s = sky.vp.AbsolutePosition, sky.vp.AbsoluteSize
				-- (the mouse is counted from the screen's very top, a place on it from under Roblox's bar)
				local m = UserInputService:GetMouseLocation() - game:GetService("GuiService"):GetGuiInset()
				return m.X >= p.X and m.X <= p.X + s.X and m.Y >= p.Y and m.Y <= p.Y + s.Y, m - p
			end)
			if ok and inside then
				sky.zoomBy(if inp.Position.Z > 0 then 1.15 else 1 / 1.15)
			end
		elseif drag and (t == Enum.UserInputType.MouseMovement or t == Enum.UserInputType.Touch) then
			local p = inp.Position
			sky.pan(p.X - drag.X, p.Y - drag.Y)
			drag = Vector2.new(p.X, p.Y)
		elseif inp.KeyCode == Enum.KeyCode.Thumbstick2 then
			local v = inp.Position
			padPan = if math.abs(v.X) + math.abs(v.Y) > 0.2 then Vector2.new(v.X, -v.Y) else Vector2.zero
		end
	end)
	connect(UserInputService.InputEnded, function(inp: any)
		local t = inp.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
			drag = nil
		end
	end)
	pcall(function()
		connect(UserInputService.TouchPinch, function(_touches: any, scale: number, _velocity: number, state: any)
			if current ~= self or tab ~= "sky" or not sky.view then
				return
			end
			if state == Enum.UserInputState.Begin then
				pinchFrom = sky.view.z
			elseif pinchFrom then
				sky.view.z = math.clamp(pinchFrom * scale, 0.4, 2.4)
				place()
				if state == Enum.UserInputState.End then
					pinchFrom = nil
				end
			end
		end)
	end)
	connect(RunService.RenderStepped, function(dt: number)
		if current ~= self or tab ~= "sky" or not sky.stars then
			return
		end
		if padPan.Magnitude > 0 then
			sky.pan(-padPan.X * 600 * dt, -padPan.Y * 600 * dt)
		end
		-- the stars you can chart now breathe
		local a = 0.5 + 0.5 * math.sin(os.clock() * 4)
		for _, s in sky.stars do
			if s.state == "open" then
				s.ring.Transparency = a * 0.6
			end
		end
	end)

	paintHeader()
	setTab(tab)
	-- (dragging the sky starts on the sky itself; a press on a star is the star's)
	local function hookDrag()
		if sky.vp then
			connect(sky.vp.InputBegan, function(inp: any)
				local t = inp.UserInputType
				if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
					drag = Vector2.new(inp.Position.X, inp.Position.Y)
				end
			end)
		end
	end
	hookDrag()
	-- (from the class page: straight to the choice of three)
	if o.choose and tab == "sky" and not who().sub then
		openChooser()
	end
	local setTabBase = setTab
	setTab = function(id: string)
		setTabBase(id)
		if id == "sky" then
			hookDrag()
		end
	end
	local _ = closeBtn
	return self
end

return ProgressionPanel
